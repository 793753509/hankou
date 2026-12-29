extends RefCounted
## Furniture IDs follow the furniture when the player moves it. Salvage is
## independent of shelf inventory. Never regenerate the player's stored items.
# Match the six silhouettes in variants.gd. Checking possessions is optional.
const POCKETS:=["parts","bandage","wire","rice","cloth","ammo"]
const RADIO:="signal/2/radio/1"
const SOURCES:={
    "parts":["garage/0/tools/1","press/0/tools/1","wharf/0/cargo/1","kiln/0/bench/1","yard/0/tools/1","cinema/1/tools/1"],
    "wire":["clock/1/bench/1","market/0/till/1","studio/1/desk/1","customs/3/bench/1","ferry/0/tickets/1","grocer/0/till/1"],
    "cloth":["river/0/fabric/2","pharmacy/1/cot/1","barber/0/sofa/1","opera/1/costume/1","bath/0/locker/1","clinic/1/cot/3"]}
const DELIVERIES:=["post/0/mail/1","yard/0/bench/1","opera/2/desk/1","clinic/0/meds/1"]
const RECIPES:={"bandage":["cloth"],"lure":["wire","parts"],"club":["bar","parts","wire"]}
const DURATION:=22.0
const WORK_TIME:=1.25
var salvaged:={}
var fixed:=false
var serial:=0
var trip:=0
var delivered_day:=0
var crate:=""
var defending:=-1
var remaining:=0.0
var work:=""
var left:=0.0
var lure:=Vector2.ZERO
var lure_z:=0
var ringing:=0.0
var tracking:=false
var view:=390
var sources:={}
var by_floor:={}

func _init(plan) -> void:
    for kind in SOURCES:
        for key in SOURCES[kind]:sources[key]=kind
    for key in sources.keys()+[RADIO]:
        if plan.supplies.has(key):
            var spot:Dictionary=plan.supplies[key]
            by_floor[Vector2i(spot.lot,spot.z)]=key

func owned(g,kind:String) -> String:
    for uid in g.pack.bag:
        if g.pack.kind(uid)==kind:return uid
    return ""

func needs(g,recipe:Array) -> String:
    for kind in recipe:
        if owned(g,kind)=="":return kind
    return ""

func spend(g,recipe:Array) -> void:
    for kind in recipe:
        var uid:=owned(g,kind)
        if g.pack.weapon==uid:g.pack.weapon=""
        g.pack.bag.erase(uid)
        g.pack.items.erase(uid)

func create(g,kind:String,count:=1) -> String:
    serial+=1
    var uid:="field/%d"%serial
    g.pack.items[uid]=[kind,count]
    return uid

func pockets(g,index:int) -> void:
    var body=g.enemies[index]
    var key:="pocket/%d"%index
    if body.hp>0 or g.pack.containers.has(key):return
    var kind:String=POCKETS[index%POCKETS.size()]
    var box:=Rect2(body.pos-Vector2(.18,.18),Vector2(.36,.36))
    var uid:=create(g,kind,2 if kind=="ammo" else 1)
    g.pack.containers[key]=[box,body.z,[uid],g.plan.at(body.pos)]

func finish(g,note:String,clip:="pick") -> void:
    g.sound.emit(clip)
    g.notify_player(note,2.6)
    g.save_game()

func craft(g,kind:String) -> bool:
    if g.trial or work!="" or not RECIPES.has(kind) or needs(g,RECIPES[kind])!="":return false
    spend(g,RECIPES[kind])
    var uid:=create(g,kind)
    g.pack.bag.append(uid)
    if kind=="club":g.pack.weapon=uid
    finish(g,("已装备" if kind=="club" else "制成了")+g.pack.NAMES[kind])
    return true

func deploy(g,uid:String) -> bool:
    if g.trial or uid not in g.pack.bag or g.pack.kind(uid)!="lure" or ringing>0:return false
    var at:Vector2=g.player
    for i in range(1,26):
        var p:Vector2=g.player+g.facing.normalized()*(i*.25)
        if not g.walkable(p,g.level) or not g.plan.clear(at,p,g.level,g.opened):break
        at=p
    if at.distance_to(g.player)<1.5:return false
    lure=at
    lure_z=g.level
    ringing=9
    g.phase=g.Phase.RUNNING
    g.pack.bag.erase(uid)
    g.pack.items.erase(uid)
    ping(g)
    finish(g,"响罐已投出，趁机绕开追兵","swing")
    return true

func ping(g) -> void:
    for e in g.enemies:
        if e.hp>0 and not e.spotted and e.z==lure_z and e.pos.distance_to(lure)<14:
            e.chase(lure,lure_z,3.8)
    if g.level==lure_z and g.player.distance_to(lure)<12:g.sound.emit("rattle")

func station(g) -> String:
    if crate!="" and g.pack.in_range(crate,g):return crate
    var key:String=by_floor.get(Vector2i(g.plan.at(g.player),g.level),"")
    if key==RADIO and fixed:return ""
    if salvaged.get(key,0)==g.homes.day:return ""
    return key

func action(g) -> String:
    if g.on_stairs or g.vault_left>0 or g.trial or g.homes.sleeping:return ""
    var key:=station(g)
    if key=="" or not g.pack.in_range(key,g):return ""
    if key==crate:return "取件"
    if work!="":return "进行中"
    return "修复" if key==RADIO else "拆取"

func operate(g) -> void:
    var act:=action(g)
    if act=="" or act=="进行中":return
    var key:=station(g)
    if act=="取件":
        # Put the sealed parcel on the ground. The normal pickup path handles
        # partial pickups and a full bag. Remaining items stay in the world.
        var box:Array=[]
        for kind in ["med","ammo","rice","gun" if trip==0 else "parts"]:
            box.append(create(g,kind,8 if kind=="ammo" else 1))
        g.pack.next_drop+=1
        g.pack.containers["drop/%d"%g.pack.next_drop]=[Rect2(g.player-Vector2(.2,.2),Vector2(.4,.4)),g.level,box,g.plan.at(g.player)]
        trip+=1
        delivered_day=g.homes.day
        crate=""
        tracking=false
        finish(g,"补给已拆封，在脚边拾取","safe")
        return
    var missing:=needs(g,["wire","parts"])
    if key==RADIO and missing!="":
        g.notify_player("还缺"+g.pack.NAMES[missing]+"，打开行动手册定位",2.4)
        return
    if key!=RADIO and g.pack.bag.size()>=g.pack.CAPACITY:
        g.notify_player("背包已满，请先腾出一格")
        return
    g.phase=g.Phase.RUNNING
    g.noise(11)
    g.sound.emit("scrap")
    work=key
    left=WORK_TIME

func can_call(g) -> bool:
    return fixed and work=="" and not g.trial and crate=="" and defending<0 and delivered_day<g.homes.day and not g.homes.sleeping

func call_for_help(g) -> bool:
    var lot:int=g.plan.at(g.player)
    if not can_call(g) or not g.homes.claimed.has(lot) or g.on_stairs or g.vault_left>0:return false
    defending=lot
    remaining=DURATION
    g.phase=g.Phase.RUNNING
    tracking=true
    g.noise(28)
    finish(g,"正在发报，守住这栋楼 22 秒","signal")
    return true

func abort(g) -> void:
    work=""
    left=0
    if defending>=0:
        defending=-1
        remaining=0
        g.notify_player("信号中断，可回住所重新发报",2.5)

func tick(g,dt:float) -> void:
    if ringing>0:
        var t:=ceili(ringing)
        ringing=maxf(0,ringing-dt)
        if ringing>0 and ceili(ringing)!=t:ping(g)
    if work!="":
        left-=dt
        if g.on_stairs or g.vault_left>0 or g.wounded>0 or not g.pack.in_range(work,g):
            work=""
            g.notify_player("操作中断")
        elif left<=0:
            var key:=work
            work=""
            if key==RADIO:
                if needs(g,["parts","wire"])!="":return
                spend(g,["parts","wire"])
                fixed=true
                finish(g,"电台修好了，回任一住所发报","safe")
            elif salvaged.get(key,0)!=g.homes.day and g.pack.bag.size()<g.pack.CAPACITY:
                salvaged[key]=g.homes.day
                g.pack.bag.append(create(g,sources[key]))
                finish(g,"拆得"+g.pack.NAMES[sources[key]])
    if defending<0:return
    if g.plan.at(g.player)!=defending or not g.homes.claimed.has(defending):
        abort(g)
        g.save_game()
        return
    var prev:=ceili(remaining/3.0)
    remaining=maxf(0,remaining-dt)
    if remaining<=0:
        defending=-1
        crate=DELIVERIES[trip%DELIVERIES.size()]
        finish(g,"收到回电，前往"+place(g,crate)+"取件","safe")
    elif ceili(remaining/3.0)!=prev:
        g.noise(28)
        g.sound.emit("signal")

func nearest(g,kind:String) -> String:
    var best:=""
    var distance:=INF
    for key in SOURCES[kind]:
        if salvaged.get(key,0)==g.homes.day or not g.pack.containers.has(key):continue
        var spot:Array=g.pack.containers[key]
        var d:float=g.player.distance_to(spot[0].get_center())+absf(g.level-spot[1])*3.0
        if d<distance:
            distance=d
            best=key
    return best

func target(g) -> String:
    if crate!="":return crate
    if fixed:return ""
    var missing:=needs(g,["parts","wire"])
    return RADIO if missing=="" else nearest(g,missing)

func destination(g) -> int:
    var key:=target(g)
    if key!="":return g.pack.containers[key][3]
    if defending>=0:return defending
    if not can_call(g):return -1
    var best:=-1
    var distance:=INF
    for lot in g.homes.claimed:
        var d:float=g.player.distance_to(g.plan.lots[lot].get_center())
        if d<distance:
            distance=d
            best=lot
    return best

func place(g,key:String) -> String:
    if key=="":return "明天再来拆取"
    var spot:Array=g.pack.containers[key]
    return "%s %d楼"%[g.map.addresses[spot[3]].name,spot[1]+1]

func goal(g) -> String:
    if crate!="":return "去"+place(g,crate)+"取件"
    if defending>=0:return "坚守住所  %d 秒"%ceili(remaining)
    if fixed:
        if not can_call(g):return "今天已取件，明天可再发报"
        return "先登记一处住所" if g.homes.claimed.is_empty() else "在住所打开手册发报"
    var key:=target(g)
    if key=="":return "材料已拆完，明天再来"
    if key==RADIO:return "修复"+place(g,key)+"电台"
    return place(g,key)+" · 拆"+g.pack.NAMES[sources[key]]

func save_data() -> Dictionary:
    return {"salvaged":salvaged,"fixed":fixed,"serial":serial,"trip":trip,"delivered_day":delivered_day,
        "crate":crate,"defending":defending,"remaining":remaining,"lure":lure,"lure_z":lure_z,
        "ringing":ringing,"tracking":tracking,"view":view}

func restore(g,s:Dictionary) -> bool:
    for key in save_data():
        if not s.has(key) or typeof(s[key])!=typeof(get(key)):return false
    if s.view not in [300,390,465] or s.serial<0 or s.trip<0 or s.delivered_day<0 or s.delivered_day>g.homes.day:return false
    for key in s.salvaged:
        if not sources.has(key) or not s.salvaged[key] is int or s.salvaged[key]<1 or s.salvaged[key]>g.homes.day:return false
    if not s.lure.is_finite() or not is_finite(s.ringing) or s.ringing<0 or s.ringing>9 or s.lure_z<0 or s.lure_z>=g.plan.routes.size():return false
    if not is_finite(s.remaining) or s.remaining<0 or s.remaining>DURATION or s.defending< -1:return false
    if (s.defending>=0)!=(s.remaining>0):return false
    if s.defending>=0 and (not s.fixed or s.crate!="" or not g.homes.claimed.has(s.defending)):return false
    if s.crate!="" and (not s.fixed or s.crate!=DELIVERIES[s.trip%DELIVERIES.size()] or not g.pack.containers.has(s.crate)):return false
    for key in save_data():set(key,s[key])
    return true
