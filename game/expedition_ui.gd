extends RefCounted
const DARK:=Color("0d2029")
const EDGE:=Color("45616a")
const DIM:=Color("b4c6c4")
const TILE:=Color("192f39")
const BOUNDS:=Rect2(-475,-254,950,508)
const TRACK:=Rect2(-441,145,185,72)
const USE:=Rect2(-243,145,202,72)
const MATERIALS:=["parts","wire","cloth"]
const OUTPUT:=["bandage","lure","club"]
const NOTES:=["恢复 25 点生命","向前投掷，响 9 秒","近战伤害 95，自动装备"]
var note:=""

func button(s) -> Rect2:
    return Rect2(s.inset+Vector2(4,173),Vector2(284,64))

func recipe(i:int) -> Rect2:
    return Rect2(22,-57+i*94,421,85)

func material(i:int) -> Rect2:
    return Rect2(22+i*144,-128,133,58)

func show(s) -> void:
    if not s.inventory:s.open_panel(false)
    s.refuge.section="jobs"
    note=""

func nearby(g) -> String:
    var j=g.jobs
    var act:String=j.action(g)
    if act=="进行中":return ""
    if act=="拆取":return "拆取"+g.pack.NAMES[j.sources[j.station(g)]]
    if act=="修复":return "接通电台"
    if act=="取件":return "拆开补给"
    if j.can_call(g) and g.homes.claimed.has(g.plan.at(g.player)):return "发报求援"
    return ""

func pin(s,key:String) -> void:
    var g=s.chase
    if key=="":
        note="今天已经拆完，明天再来"
        return
    g.jobs.tracking=false
    s.itinerary.clear()
    s.destination=g.pack.containers[key][3]
    s.pinned=key
    g.notify_player("已标记 "+g.jobs.place(g,key),2)
    g.save_game()
    s.open_panel(false)

func press(s,p:Vector2) -> void:
    var g=s.chase
    var j=g.jobs
    var q:Vector2=p-s.screen*.5
    if not BOUNDS.has_point(q) or q.distance_to(Vector2(417,-207))<42:
        s.open_panel(false)
        return
    if TRACK.has_point(q):
        s.destination=-1
        s.pinned=""
        j.tracking=not j.tracking
        g.save_game()
        s.open_panel(false)
        return
    if USE.has_point(q):
        var act:=nearby(g)
        if act=="发报求援":j.call_for_help(g)
        elif act!="":j.operate(g)
        else:
            note="靠近标记的家具，或回已登记的住所发报"
            return
        s.open_panel(false)
        return
    for i in 3:
        if material(i).has_point(q):
            pin(s,j.nearest(g,MATERIALS[i]))
            return
        if recipe(i).has_point(q):
            var k:String=OUTPUT[i]
            var missing:String=j.needs(g,j.RECIPES[k])
            if missing!="":
                if missing=="bar":note="还缺铁棍，在修车铺或货栈找一找"
                else:note="缺"+g.pack.NAMES[missing]+"，点上方材料标记最近的拆取点"
            elif j.craft(g,k):s.open_panel(false)
            return

func radio(s,c:Vector2,col:Color) -> void:
    s.draw_rect(Rect2(c+Vector2(-13,-7),Vector2(26,18)),col,false,2)
    s.draw_line(c+Vector2(-10,-7),c+Vector2(7,-16),col,2,true)
    s.draw_circle(c+Vector2(-5,2),4,col)
    for y in [-1,4]:s.draw_line(c+Vector2(2,y),c+Vector2(9,y),col,2)

func hud(s) -> void:
    var g=s.chase
    var j=g.jobs
    var box:=button(s)
    var at:=box.position
    var act:=nearby(g)
    var col:Color=s.GOLD if act!="" else s.MINT
    if j.defending>=0:col=s.RED
    s.panel(box,s.GLASS,Color(col,.54),13)
    radio(s,at+Vector2(27,30),col)
    s.label(at+Vector2(51,19),"行动手册" if j.defending<0 else "正在发报",17,col)
    s.label(at+Vector2(231,19),"制作" if act=="" else act,17,s.GOLD,true)
    s.label(at+Vector2(51,43),j.goal(g),16,s.PAPER)
    if j.defending>=0 or j.work!="":
        var progress:float=1-j.remaining/j.DURATION if j.defending>=0 else 1-j.left/j.WORK_TIME
        s.draw_rect(Rect2(at+Vector2(8,60),Vector2(268*progress,3)),col)

# Pickup uses the right thumb. A second, separate hit area is attached to
# the furniture for dismantling it, without taking its stored supplies.
func work_button(s,key:String) -> Rect2:
    var spot:Array=s.chase.pack.containers[key]
    var p:Vector2=s.world_pos(spot[0].get_center())
    var player:Vector2=s.world_pos(s.chase.player)
    var center:=p+Vector2(-97 if p.x<player.x else 97,42)
    center.x=clampf(center.x,s.inset.x+315,s.push_button().x-134)
    center.y=clampf(center.y,s.inset.y+126,s.screen.y-s.inset.y-103)
    return Rect2(center-Vector2(65,25),Vector2(130,50))

func quick_action(s,p:Vector2) -> bool:
    var g=s.chase
    var action:String=g.jobs.action(g)
    if action=="" or action=="进行中":return false
    if not work_button(s,g.jobs.station(g)).grow(6).has_point(p):return false
    g.jobs.operate(g)
    return true

func scene(s,lot:int) -> void:
    var g=s.chase
    var j=g.jobs
    if j.ringing>0 and g.level==j.lure_z and g.plan.at(j.lure)==lot:
        var can:Vector2=s.world_pos(j.lure)
        s.draw_rect(Rect2(can-Vector2(6,13),Vector2(12,14)),s.GOLD)
        for sign_ in [-1,1]:
            for d in [10,16]:
                var angle:=0.0 if sign_==1 else PI
                s.draw_arc(can-Vector2(0,6),d+sin(s.clock*9)*3,angle-.51,angle+.51,9,s.GOLD,2,true)
    var key:String=j.station(g)
    if j.crate!="":
        var box:Array=g.pack.containers[j.crate]
        if box[3]==lot and box[1]==g.level:key=j.crate
    if key=="" or lot<0:return
    var spot:Array=g.pack.containers[key]
    var pt:Vector2=spot[0].get_center()
    var loc:Vector2=s.world_pos(pt)-Vector2(0,34*s.scale_world)
    var text:String="补给" if key==j.crate else ("电台" if key==j.RADIO else g.pack.NAMES[j.sources[key]])
    var use:bool=g.pack.in_range(key,g)
    var col:Color=s.GOLD if use else s.MINT
    if use:
        var b:=work_button(s,key)
        s.hint_obstacles.append(b.grow(6))
        var tip:Vector2=s.world_pos(pt)-Vector2(0,14*s.scale_world)
        s.draw_line(b.get_center(),tip,col,1.5,true)
        s.draw_circle(tip,3,col)
        s.panel(b,Color("352813ef"),col,11)
        var act:String=nearby(g)
        if act=="":act="进行中"
        s.label(b.get_center(),act,20,col,true)
        return
    var w:=text.length()*17.0+24
    var label_box:Rect2=s.place_hint(loc+Vector2(0,-14),Vector2(w,30))
    if not label_box.has_area():return
    var center:=label_box.get_center()
    s.draw_line(center,loc+Vector2(0,29),col,1.8,true)
    s.draw_circle(loc+Vector2(0,29),4,col)
    s.panel(label_box,DARK,col,7)
    s.label(center,text,17,col,true)

func draw(s) -> void:
    var g=s.chase
    var j=g.jobs
    var mid:Vector2=s.screen*.5
    s.panel(Rect2(mid+BOUNDS.position,BOUNDS.size),Color("0b1d27fc"),EDGE,22)
    radio(s,mid+Vector2(-423,-205),s.GOLD)
    s.label(mid+Vector2(-390,-206),"江城电台",27,s.GOLD)
    s.label(mid+Vector2(-244,-204),"第 %d 天    %s"%[g.homes.day,g.homes.clock()],18,DIM)
    s.label(mid+Vector2(22,-205),"随身制作",26,s.PAPER)
    s.label(mid+Vector2(417,-207),"×",35,s.PAPER,true)
    s.draw_line(mid+Vector2(-441,-166),mid+Vector2(441,-166),EDGE,1)
    s.draw_line(mid+Vector2(-6,-140),mid+Vector2(-6,214),EDGE,1)
    s.label(mid+Vector2(-441,-127),j.goal(g),24,s.MINT)
    var status:=0
    if j.fixed:status=2
    elif j.needs(g,["parts","wire"])=="":status=1
    if j.crate!="":status=3
    if j.fixed and j.delivered_day==g.homes.day:status=4
    var tasks:=["找零件和电线，各一份","去江滩信号站 3 楼修电台","在住所发报，守住 22 秒","按回电地址取补给"]
    for i in 4:
        var at:=mid+Vector2(-425,-74+42*i)
        var tint:Color=s.MINT if i<status else (s.GOLD if i==status else EDGE)
        s.draw_circle(at,12,tint)
        s.label(at,str(i+1),15,DARK if i<=status else s.PAPER,true)
        s.label(at+Vector2(28,0),tasks[i],20,s.PAPER if i==status else DIM)
    var hint:="靠近目标家具，点金色按钮拆取"
    if status==1:hint="修复会消耗零件和电线"
    if status==2:hint="信号会引来丧尸，离开住所将中断"
    if status==3:hint="取件后，物资会留在脚边"
    if status==4:hint="已收到 %d 次补给，下一次地点会变化"%j.trip
    s.label(mid+Vector2(-441,108),note if note!="" else hint,17,s.GOLD if note!="" else DIM)
    var act:=nearby(g)
    for row in [[TRACK,"停止追踪" if j.tracking else "追踪行动",true],[USE,act if act!="" else "暂无互动",act!=""]]:
        var rect:Rect2=row[0]
        var primary:bool=rect==USE and row[2]
        s.panel(Rect2(mid+rect.position,rect.size),s.GOLD if primary else TILE,s.GOLD if row[2] else EDGE,12)
        s.label(mid+rect.get_center(),row[1],21,DARK if primary else (s.GOLD if row[2] else DIM),true)
    s.label(mid+Vector2(22,-147),"点击材料，定位最近的拆取点",16,DIM)
    for i in 3:
        var k:String=MATERIALS[i]
        var count:=0
        for uid in g.pack.bag:
            if g.pack.kind(uid)==k:count+=1
        var pill:=material(i)
        s.panel(Rect2(mid+pill.position,pill.size),TILE,s.MINT if count else EDGE,10)
        s.label(mid+pill.get_center(),"%s  %d"%[g.pack.NAMES[k],count],19,s.MINT if count else s.PAPER,true)
        k=OUTPUT[i]
        var body:=recipe(i)
        var at:=mid+body.position
        var ok:bool=j.needs(g,j.RECIPES[k])==""
        var ingredients:=PackedStringArray()
        for kind in j.RECIPES[k]:ingredients.append(g.pack.NAMES[kind])
        s.panel(Rect2(at,body.size),TILE,s.GOLD if ok else EDGE,12)
        s.label(at+Vector2(16,24),g.pack.NAMES[k],21,s.GOLD if ok else s.PAPER)
        s.label(at+Vector2(125,24)," + ".join(ingredients),16,DIM)
        s.label(at+Vector2(16,58),NOTES[i],17,DIM)
        s.label(at+Vector2(369,42),"制作" if ok else "缺材料",18,s.GOLD if ok else DIM,true)
