extends RefCounted
## Optional, unordered field notes. No reward requires harming a pursuer.
const AREAS:=["汉口老城","江汉路","江汉关 · 江滩"]
var enabled:=true
var food:=false
var escaped:=false
var home:=false
var approached:=false
var start:=Vector2.ZERO
var last_death:=0
var quiet:=0.0

static func zone(p:Vector2) -> int:
    return 0 if p.x< -19 else (2 if p.x>=31 else 1)

func tick(g,dt:float) -> void:
    if not home and not g.homes.claimed.is_empty():home=true
    if not food:
        for uid in g.pack.bag:
            if g.pack.kind(uid) in g.pack.FOOD:
                food=true
                break
    if escaped:return
    if last_death!=g.homes.deaths:
        last_death=g.homes.deaths
        approached=false
        quiet=0
    var close:=false
    var chasing:=false
    for e in g.enemies:
        if e.hp<=0:continue
        var d:float=e.pos.distance_to(g.player)
        if e.z==g.level and d<6.6:close=true
        if (e.spotted or e.memory>0) and d<11:chasing=true
    if not approached and close:
        approached=true
        start=g.player
    if not approached:return
    if chasing or close:quiet=0
    else:quiet+=dt
    if quiet>1.25 and g.player.distance_to(start)>4.0:escaped=true

func note(g) -> String:
    if not food:return "靠近闪光货架，点拾取找吃的"
    if not escaped:return "绕过街口或甩开追兵，轻步远离"
    if not home:return "清理各层后，打开住所登记"
    return "三项已完成，去住所休息或继续探索"

func save_data() -> Dictionary:
    return {"enabled":enabled,"food":food,"home":home,"escaped":escaped,
        "approached":approached,"start":start,"last_death":last_death}

func restore(data:Dictionary) -> void:
    enabled=data.get("enabled",true)
    food=data.get("food",false)
    home=data.get("home",false)
    escaped=data.get("escaped",false)
    approached=data.get("approached",false)
    start=data.get("start",Vector2.ZERO)
    last_death=data.get("last_death",0)
