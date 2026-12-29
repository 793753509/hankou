extends RefCounted
## One owner per item. Commands reference a player, a container and an instance.
const PLAYER := "local/1"
const CAPACITY := 8
const NAMES := {"water":"净水","tea":"凉茶","bread":"面包","rice":"饭团","med":"药品","bar":"铁棍","wrench":"扳手","scissors":"剪刀","gun":"手枪","ammo":"弹药",
    "parts":"零件","cloth":"布料","wire":"电线","lure":"响罐","club":"加固铁棍","bandage":"绷带"}
const FOOD := {"water":16,"tea":24,"bread":32,"rice":42}
const DAMAGE := {"":22,"bar":50,"wrench":57,"scissors":35,"club":95}
var items:Dictionary={}
var containers:Dictionary={}
var bag:Array=[]
var weapon:=""
var hp:=100.0
var stamina:=100.0
var food:=68.0
var next_drop:=0

func _init(plan) -> void:
    for key in plan.supplies:
        var spot:Dictionary=plan.supplies[key]
        var ids:=[]
        for kind in spot.stock:
            var uid:="%s:%d"%[key,ids.size()]
            items[uid]=[kind,4 if kind=="ammo" else 1]
            ids.append(uid)
        containers[key]=[spot.at,spot.z,ids,spot.lot]

func kind(uid:String) -> String:
    return items[uid][0] if items.has(uid) else ""

func current() -> String:
    return kind(weapon)

func ammo() -> int:
    var total:=0
    for uid in bag:
        if kind(uid)=="ammo":total+=int(items[uid][1])
    return total

func spend_round() -> bool:
    for uid in bag:
        if kind(uid)=="ammo":
            items[uid][1]-=1
            if items[uid][1]==0:
                bag.erase(uid)
                items.erase(uid)
            return true
    return false

func in_range(key:String,g) -> bool:
    if not containers.has(key):return false
    var c:Array=containers[key]
    if c[1]!=g.level or g.plan.at(g.player)!=c[3]:return false
    if key.begins_with("pocket/"):
        var id:=key.get_slice("/",1).to_int()
        if id<0 or id>=g.enemies.size() or g.enemies[id].hp>0 or g.enemies[id].fallen<.44:return false
    var box:Rect2=c[0]
    var nearest:Vector2=g.player.clamp(box.position,box.end)
    var reach:=1.62 if key.begins_with("drop/") else 1.03
    if g.player.distance_to(nearest)>reach:return false
    return g.plan.clear(g.player,nearest.move_toward(g.player,.04),g.level,g.opened)

func nearby(g) -> String:
    var distance:=INF
    var result:=""
    var lot:int=g.plan.at(g.player)
    for key in containers:
        var c:Array=containers[key]
        if c[1]!=g.level or c[3]!=lot or c[2].is_empty() or not in_range(key,g):continue
        var d:float=c[0].get_center().distance_to(g.player)
        if key.begins_with("drop/"):d-=2.0
        if d<distance:
            distance=d
            result=key
    return result

func take(actor:String,key:String,uid:String,g) -> bool:
    if actor!=PLAYER or bag.size()>=CAPACITY or not in_range(key,g):return false
    var stock:Array=containers[key][2]
    if not uid in stock or uid in bag:return false
    stock.erase(uid)
    bag.append(uid)
    if (key.begins_with("drop/") or key.begins_with("pocket/")) and stock.is_empty():
        containers.erase(key)
        if g.homes.last_bag==key:g.homes.last_bag=""
    if kind(uid) in DAMAGE and current()=="":weapon=uid
    return true

func deposit(actor:String,key:String,uid:String,g) -> bool:
    if key.begins_with("pocket/") or actor!=PLAYER or uid not in bag or not in_range(key,g):return false
    var stock:Array=containers[key][2]
    if uid in stock or stock.size()>=CAPACITY:return false
    stock.append(uid)
    bag.erase(uid)
    if weapon==uid:weapon=""
    return true

func drop_bag(g) -> String:
    if bag.is_empty():return ""
    next_drop+=1
    var key:="drop/%d"%next_drop
    var at:Vector2=g.vault_from if g.vault_left>0 else g.player
    containers[key]=[Rect2(at-Vector2(.19,.19),Vector2(.38,.38)),g.level,bag.duplicate(),g.plan.at(at)]
    bag.clear()
    weapon=""
    return key

func drop(uid:String,g) -> void:
    if not uid in bag:return
    bag.erase(uid)
    if weapon==uid:weapon=""
    next_drop+=1
    containers["drop/%d"%next_drop]=[Rect2(g.player-Vector2(.13,.13),Vector2(.26,.26)),g.level,[uid],g.plan.at(g.player)]

func use(uid:String) -> String:
    if not uid in bag:return ""
    var k:=kind(uid)
    if k=="ammo":return "装备手枪后自动装填"
    if k in DAMAGE or k=="gun":
        weapon="" if weapon==uid else uid
        return "收起武器" if weapon.is_empty() else "装备"+NAMES[k]
    if k in ["parts","cloth","wire","lure"]:return "打开行动手册使用"
    if k in ["med","bandage"]:
        if hp>=100:return "生命已满"
        hp=minf(100,hp+(40 if k=="med" else 25))
    elif k in FOOD:
        if food>=100 and stamina>=100:return "已经吃饱了"
        food=minf(100,food+FOOD[k])
        stamina=minf(100,stamina+20)
    bag.erase(uid)
    items.erase(uid)
    return "使用了"+NAMES[k]

func tick(dt:float,sprint:bool,busy:bool) -> void:
    food=maxf(0,food-dt*.19)
    if sprint:stamina=maxf(0,stamina-dt*5.4)
    elif not busy:stamina=minf(100,stamina+dt*(3.2 if food<=0 else 13.0))

func save_data() -> Array:
    return [items,containers,bag,weapon,hp,stamina,food,next_drop]

func restore(values:Array) -> void:
    items=values[0]
    containers=values[1]
    bag=values[2]
    weapon=values[3]
    hp=values[4]
    stamina=values[5]
    food=values[6]
    next_drop=values[7]
