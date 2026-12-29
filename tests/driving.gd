extends SceneTree
## Touch controls use the real street. The bridge run starts at the west ramp
## with a clear test lane; no user save or operating-system input is involved.
const Stage=preload("res://street.gd")
const DT=1./60
var s:Stage
var g:Stage.Chase
var fails:=0
var checks:=0
func check(ok:bool,what:String) -> void:
    checks+=1
    if not ok:
        print("FAIL ",what," ",g.player," action=",g.action()," speed=",g.fleet.speed)
        fails+=1
func _initialize() -> void:call_deferred("run")
func tick(n:int):
    for i in n:s._physics_process(DT)
func tap(at:Vector2):
    s.touch(8,at,true)
    s.touch(8,at,false)
    tick(1)
func stick(dir:Vector2):
    s.touch(1,s.pad(),false)
    if dir.is_zero_approx():return
    s.touch(1,s.pad(),true)
    s.drag(1,s.pad()+g.project(dir).normalized()*76)
func run() -> void:
    s=Stage.new()
    root.add_child(s)
    s.set_process(false)
    s.set_physics_process(false)
    s.paused=false
    s.inactive=false
    g=s.chase
    g.phase=1
    var f:=g.fleet
    var cars:={}
    var bikes:={}
    for v in f.vehicles:
        if v.two:bikes[v.kind]=true
        else:cars[v.kind]=true
    check(cars.size()>=10 and bikes.size()>=10,"distinct cars and bikes")
    s.itinerary.route(Vector2(-178,76),false,Vector2(178,76),false)
    check(s.itinerary.used_deck and s.itinerary.distance<370,"the suspension bridge is a valid through-route")
    s.itinerary.route(Vector2(-35,65),false,Vector2(-35,92),false)
    check(not s.itinerary.used_deck,"underpass stays at ground level")
    var span:Dictionary=Stage.Terrain.data.bridge
    var land=g.plan.land
    var tx:=[span.towers[0],span.towers[1]]
    var center_y:float=Stage.Terrain.data.deck[2]
    check(tx[0]<tx[1] and land.hazard(Vector2((tx[0]+tx[1])*.5,center_y)),"towers straddle river")
    var piers:Array=land.piers.map(func(r:Rect2):return r.get_center().x)
    check(tx[0] in piers and tx[1] in piers,"both towers have supports")
    check(not piers.any(func(x):return x>tx[0] and x<tx[1]),"clear central span")
    for lot in g.plan.lots.size():
        var door=g.plan.doors[lot*2]
        s.itinerary.route(g.player,false,door,false)
        check(g.player.distance_to(door)<11 or not s.itinerary.path.is_empty(),"road route "+str(lot))
    var taxi=f.vehicles[0]
    var bike=f.vehicles[1]
    for e in g.enemies:e.hp=0
    # Reach the first taxi on foot from the real spawn.
    stick(Vector2(-1,.48))
    for i in 50:
        if g.action()=="上车":break
        tick(1)
    stick(Vector2.ZERO)
    check(g.action()=="上车","walk to parked car")
    tap(s.use_button())
    check(f.driver==taxi,"board from use button")
    tap(s.hush_button())
    check(f.horn_cd>0,"horn")
    stick(Vector2.RIGHT)
    tick(38)
    check(f.speed>4 and g.player.x>1.4,"accelerate")
    s.touch(2,s.attack_button(),true)
    tick(22)
    check(f.speed==0,"brake")
    stick(Vector2.ZERO)
    s.touch(2,s.attack_button(),false)
    s.touch(3,s.push_button(),true)
    tick(24)
    check(f.speed<0,"reverse")
    s.touch(3,s.push_button(),false)
    tap(s.use_button())
    check(not f.driver and f.last_parked==0 and g.walkable(g.player,0) and not taxi.touches(g.player,.27),"park and step out")
    var park:Vector2=taxi.pos
    var saved:=g.journal.snapshot(g)
    var other:=Stage.Chase.new()
    check(other.journal.apply(other,saved) and other.fleet.vehicles[0].pos==park and not other.fleet.driver,"parked car survives reload")
    g.player=bike.pos+bike.side*(bike.half.y+.43)
    g.interaction_cd=0
    tap(s.use_button())
    check(f.driver==bike and bike.two,"ride scooter")
    stick(bike.axis)
    var origin:Vector2=bike.pos
    tick(24)
    check(bike.pos.distance_to(origin)>.37,"bike moves")
    stick(Vector2.ZERO)
    tap(s.use_button())
    check(not f.driver and g.walkable(g.player,0),"get off bike")
    # Controlled collision and through-drive on the long ramp and river deck.
    g.reset()
    for e in g.enemies:e.hp=0
    taxi=f.vehicles[0]
    taxi.place(Vector2(-181,76),Vector2.RIGHT)
    check(f.fits(g.plan,taxi),"approach clear")
    g.player=taxi.pos+Vector2(0,1.37)
    tap(s.use_button())
    check(f.driver==taxi,"west ramp")
    g.lead.pos=Vector2(-167,76)
    g.lead.hp=90
    g.lead.hurt=.0
    stick(Vector2.RIGHT)
    for i in 300:
        tick(1)
        if f.elevated:break
    check(g.lead.hp<=0 and f.bumps>0 and g.pack.containers.has("pocket/0"),"speed-dependent impact and dropped loot")
    check(f.elevated and taxi.deck,"automatic on ramp")
    for i in 900:
        if g.player.x> -18 or f.speed==0:break
        tick(1)
    var riding:=g.journal.snapshot(g)
    var restored:=Stage.Chase.new()
    check(restored.journal.apply(restored,riding) and restored.fleet.driver!=null and restored.fleet.elevated and restored.fleet.speed==0,"restore bridge drive at rest")
    stick(Vector2.ZERO)
    tap(s.use_button())
    check(f.elevated and taxi.deck and not f.driver and g.action()=="上车","park on bridge")
    tick(23)
    tap(s.use_button())
    stick(Vector2.RIGHT)
    var crossed_center:=false
    for i in 1300:
        if g.player.x>159:break
        tick(1)
        s._process(DT)
        if not crossed_center and g.player.x>(tx[0]+tx[1])*.5:
            crossed_center=true
            check(taxi.deck and s.screen.y/s.scale_world>600,"driving view opens over the main span")
    check(g.player.x>159 and not f.elevated and not taxi.deck,"drive across and down east exit")
    stick(Vector2.ZERO)
    for frame in 60:s._process(DT)
    check(crossed_center and s.screen.y/s.scale_world<470,"city view restored after leaving the bridge")
    var at:Vector2=taxi.pos
    check(not f.sweep(g,Vector2(-144,-94),Vector2.RIGHT) and taxi.pos==at,"lake rejects vehicle")
    check(not f.sweep(g,Vector2(3,3),Vector2.RIGHT) and taxi.pos==at,"shop rejects vehicle")
    g.reset()
    for e in g.enemies:e.hp=0
    g.lead.hp=90
    g.lead.pos=g.player+Vector2(.75,0)
    g.attack(false)
    g.lead.pos=g.player+Vector2(4,0)
    tick(23)
    check(g.lead.hp==90,"can dodge a wind-up")
    var forms:={}
    for t in 3:
        g.lead.pos=g.player+Vector2(.8,0)
        g.attack(false)
        forms[g.strike_move]=true
        tick(35)
    check(forms.size()==3 and g.lead.hp==24,"three different strikes land once each")
    print("DRIVING ",checks," checks, ",fails," failures, models=",cars.size(),"+",bikes.size())
    s.queue_free()
    await process_frame
    quit(1 if fails else 0)
