extends SceneTree
## Real simulation events, two addresses, no changes to the player's save.
const Sim=preload("res://chase.gd")
const DT:=1.0/60
var count:=0
var failed:=0
var path:String

func check(ok:bool,note:String) -> void:
    count+=1
    if not ok:
        failed+=1
        print("FAIL ",note)

func quiet() -> Sim:
    var g:=Sim.new()
    g.phase=Sim.Phase.RUNNING
    for e in g.enemies:e.hp=0
    g.player=Vector2(3,3)
    return g

func pair(g:Sim) -> void:
    g.player=Vector2(3,3)
    check(g.homes.claim(g),"register noodle shop")
    g.player=Vector2(5,21)
    check(g.homes.claim(g),"register residence")
    check(g.homes.claimed.size()==2,"two independent homes")

func inventory_count(g:Sim,uid:String) -> int:
    var owners:=g.pack.bag.count(uid)
    for c in g.pack.containers.values():owners+=c[2].count(uid)
    return owners

func register_and_vault() -> bool:
    var g:=quiet()
    var h:=g.homes
    g.lead.hp=90
    g.lead.pos=Vector2(3.15,3.1)
    g.lead.z=1
    check(not h.claim(g) and h.claimed.is_empty() and "2 楼" in g.message,"upstairs occupant prevents registration")
    g.lead.hp=0
    pair(g)
    check(h.reinforced.is_empty() and h.window_strong.is_empty(),"no materials needed")
    check(not h.claim(g) and h.rank==3,"registration cannot duplicate growth")
    for lot in g.plan.lots.size():
        var w:=h.window(g,lot)
        g.player=w-g.plan.normals[lot]*.84
        if not h.claimed.has(lot):check(h.claim(g),"register address %d"%lot)
        check(g.walkable(g.player,0) and h.window_near(g)==lot and g.action()=="翻窗","window access %d"%lot)
        for outside in [true,false]:
            g.interaction_cd=0
            g.interact()
            for n in 24:g.advance(DT,Vector2.ZERO,false,false)
            check(g.plan.at(g.player)==(-1 if outside else lot) and g.walkable(g.player,0),"vault %d outside %s"%[lot,outside])
    check(h.claimed.size()==g.plan.lots.size(),"free choice of all addresses")
    return true

func furnishing() -> bool:
    var g:=quiet()
    var h:=g.homes
    g.player=Vector2(4,2.03)
    check(h.claim(g),"claim near kitchen")
    var key:=h.cabinet(g)
    check(key=="noodle02" and h.furniture(g)==2,"kitchen selection")
    var uid:String=h.stock(g)[0]
    check(h.withdraw(g,uid) and not h.withdraw(g,uid) and inventory_count(g,uid)==1,"single withdrawal")
    check(h.store(g,uid) and not h.store(g,uid) and inventory_count(g,uid)==1,"single deposit")
    var before:Rect2=g.plan.props[2][3]
    check(not h.move(g,Vector2.RIGHT,2) and g.plan.props[2][3]==before,"reject blocking rear exit")
    check(not h.move(g,Vector2.UP,2) and g.plan.props[2][3]==before,"reject wall overlap")
    check(not h.move(g,Vector2.DOWN,5),"cannot move upstairs furniture")
    check(h.move(g,Vector2.DOWN,2),"move cupboard safely "+g.message)
    var after:Rect2=g.plan.props[2][3]
    check(is_equal_approx(after.position.y,before.position.y+.5) and g.pack.containers[key][0]==after and g.plan.supplies[key].at==after,"cabinet follows physical position")
    check(g.plan.routes[0].is_point_solid(Vector2i(16,7)) and not g.walkable(Vector2(4,1.75),0),"collision and pathfinding changed together")
    check(h.withdraw(g,uid) and g.pack.bag==[uid] and inventory_count(g,uid)==1,"retrieve exact food")
    g.player=Vector2(4,1.98)
    check(not h.move(g,Vector2.DOWN,2) and g.plan.props[2][3]==after,"no crushing player")
    g.player=Vector2(7.16,2)
    check(h.fortify(g) and h.window_strong.has(0),"brace glass")
    check(not h.fortify(g),"cannot stack braces")
    g.player=Vector2(3,5)
    check(h.fortify(g) and h.strength(0)>g.BREAK_TIME and not g.opened[0],"brace closed entry")
    g.checkpoint=path
    g.save_game()
    var copy:=Sim.new()
    copy.checkpoint=path
    check(copy.resume_game(),"restore furnished building")
    check(copy.plan.props[2][3]==after and copy.pack.containers[key][0]==after and not copy.walkable(Vector2(4,1.75),0),"restored cupboard geometry")
    check(copy.homes.reinforced.has(0) and copy.homes.window_strong.has(0) and copy.pack.bag==[uid],"fortifications and supplies intact")
    check(copy.homes.rank==h.rank,"progress kept")
    copy.reset()
    check(copy.plan.props[2][3]==before and copy.pack.containers[key][0]==before and copy.walkable(Vector2(4,1.75),0),"fresh game resets geometry")
    return true

func sleep_and_alarm() -> bool:
    var g:=quiet()
    var h:=g.homes
    check(not h.sleep(g),"cannot sleep outside claimed house")
    check(h.claim(g),"register before sleeping")
    g.pack.hp=32
    h.hours=22
    check(h.sleep(g),"begin sleep")
    for n in 180:
        g.advance(DT,Vector2.ZERO,false,false)
        if not h.sleeping:break
    check(not h.sleeping and h.day==2 and h.clock()=="06:00" and g.pack.hp==92,"sleep until morning, heal")
    check(not h.sleep(g) and h.day==2 and not h.sleeping,"no consecutive sleep at dawn")
    var dawn_day:=h.day
    h.hours=23.99
    for n in 120:g.advance(DT,Vector2.ZERO,false,false)
    check(h.day==dawn_day+1 and g.pack.hp==92 and h.alarms.is_empty(),"can stay up with no scheduled attack")
    h.hours=19
    check(h.sleep(g) and h.wake(g) and not h.sleeping,"cancel rest")
    g.player=Vector2(3,5.14)
    check(h.fortify(g),"brace front")
    g.lead.hp=90
    g.lead.pos=Vector2(3,7.8)
    g.lead.chase(g.player,0,9)
    check(h.sleep(g),"begin rest before impact")
    for n in 60:
        g.advance(DT,Vector2.ZERO,false,false)
        if not h.sleeping:break
    check(not h.sleeping and h.hours<22 and g.pressure[0]>0 and g.pressure[0]<.12 and not g.broken[0] and g.pack.hp==92,"first impact wakes before damage")
    check(h.status(g,0)=="围攻" and not h.sleep(g),"active siege blocks sleep")
    for n in 175:g.advance(DT,Vector2.ZERO,false,false)
    check(not g.broken[0] and g.pressure[0]>g.BREAK_TIME,"extra time to escape")
    for n in 275:g.advance(DT,Vector2.ZERO,false,false)
    check(g.broken[0] and g.opened[0] and g.plan.at(g.lead.pos)==0 and h.status(g,0)=="失守","pursuer broke through")
    print("ALARM door pressure=",g.pressure[0]," breached=",g.broken[0]," status=",h.status(g,0))
    return true

func broken_window() -> bool:
    var g:=quiet()
    var h:=g.homes
    g.player=Vector2(7,2)
    check(h.claim(g) and h.fortify(g),"window preparation")
    g.lead.pos=Vector2(8.8,2)
    g.lead.hp=90
    g.lead.memory=0
    check(h.sleep(g),"sleep by window")
    for n in 12:g.advance(DT,Vector2.ZERO,false,false)
    check(not h.sleeping and g.lead.window_hit==0 and h.status(g,0)=="围攻" and g.pack.hp==100,"wake to window impact")
    for n in 125:g.advance(DT,Vector2.ZERO,false,false)
    check(h.window_pressure.get(0,0)>h.BASIC_WINDOW and not h.window_broken.has(0) and g.lead.pos.x>8,"braced glass delays entry")
    for n in 300:g.advance(DT,Vector2.ZERO,false,false)
    check(h.window_broken.has(0) and not h.window_strong.has(0) and g.lead.pos.x<8 and g.walkable(g.lead.pos,0),"enter through broken opening")
    print("ALARM window damage=",h.window_pressure.get(0,0)," entered=",g.lead.pos)
    return true

func nearest_and_fallback() -> bool:
    var g:=quiet()
    var h:=g.homes
    pair(g)
    g.player=Vector2(3,8)
    check(h.nearest_home(g,g.player,0)==0,"nearest reachable address")
    g.plan.block_road(Rect2(-7,6.03,21,.42))
    check(not g.walkable(Vector2(3,6.25),0) and not g.plan.clear(Vector2(3,6.5),Vector2(3,6),0,g.opened),"temporary roadblock")
    check(h.nearest_home(g,g.player,0)==8,"walking cost beats straight-line distance")
    g.plan.clear_road()
    check(g.walkable(Vector2(3,6.25),0) and h.nearest_home(g,g.player,0)==0,"open street restores shortest path")
    g.bite()
    g.bite()
    check(g.pack.hp==82 and h.protection>0,"no chained hits in first second")
    h.protection=0
    g.pack.hp=18
    g.bite()
    check(h.last_spawn==0 and g.plan.at(g.player)==0 and h.deaths==1,"automatic nearest respawn")
    g.lead.hp=90
    g.lead.pos=Vector2(4,2)
    g.lead.z=1
    g.player=Vector2(3,8)
    h.protection=0
    g.pack.hp=18
    g.bite()
    check(h.last_spawn==8 and g.plan.at(g.player)==8 and h.deaths==2,"occupied upper floor excluded")
    g.enemies[1].hp=90
    g.enemies[1].pos=Vector2(5,21)
    g.player=Vector2(3,8)
    h.protection=0
    g.pack.hp=18
    g.bite()
    check(h.last_spawn==-1 and h.deaths==3 and g.walkable(g.player,0) and g.plan.at(g.player)==-1 and h.safe_distance(g,g.player,6),"temporary street respawn")
    for n in 240:g.advance(DT,Vector2.ZERO,false,false)
    check(h.deaths==3 and g.pack.hp==100 and g.lead.hp==90 and g.enemies[1].hp==90,"safe fallback retains crowd")
    return true

func lost_bag() -> bool:
    var g:=quiet()
    var h:=g.homes
    pair(g)
    g.checkpoint=path
    var rank_before:=h.rank
    g.player=Vector2(2,3.5)
    g.level=1
    var key:="noodle05"
    var uid:String=g.pack.containers[key][2][0]
    check(g.pack.kind(uid)=="water" and g.pack.nearby(g)==key,"last upstairs water")
    g.interact()
    check(g.pack.bag==[uid] and g.pack.containers[key][2].is_empty(),"last water taken")
    g.bash(1,3.2)
    h.hit_window(g,0,2.2)
    check(h.status(g,0)=="围攻" and h.window_broken.has(0) and g.broken[1],"house under attack")
    g.pack.hp=18
    g.bite()
    var lost:=h.last_bag
    check(h.deaths==1 and h.last_spawn==8 and g.plan.at(g.player)==8 and g.level==0 and g.pack.bag.is_empty(),"besieged home excluded")
    check(g.pack.containers.has(lost) and g.pack.containers[lost][1]==1 and inventory_count(g,uid)==1,"one bag upstairs")
    check(not g.pack.take(g.pack.PLAYER,lost,uid,g),"remote pickup rejected")
    print("RETURN before restart ",lost," floor=",g.pack.containers[lost][1]," water=",inventory_count(g,uid)," shelf=",g.pack.containers[key][2]," home=",h.last_spawn)
    var loaded:=Sim.new()
    loaded.checkpoint=path
    check(loaded.resume_game(),"load death checkpoint")
    check(loaded.homes.claimed.size()==2 and loaded.homes.rank==rank_before and loaded.homes.deaths==1,"character and homes intact")
    check(loaded.broken[1] and loaded.homes.window_broken.has(0) and loaded.homes.last_bag==lost,"damaged door and window persist")
    check(loaded.pack.containers.has(lost) and loaded.pack.containers[lost][2]==[uid] and loaded.pack.containers[key][2].is_empty() and inventory_count(loaded,uid)==1,"one water after load")
    loaded.player=Vector2(2,3.5)
    check(not loaded.pack.take(loaded.pack.PLAYER,lost,uid,loaded),"wrong floor rejected")
    loaded.level=1
    loaded.interact()
    check(loaded.pack.bag==[uid] and not loaded.pack.containers.has(lost) and loaded.homes.last_bag=="","take back the exact water")
    check(not loaded.pack.take(loaded.pack.PLAYER,lost,uid,loaded) and inventory_count(loaded,uid)==1,"second attempt rejected")
    check(g.resume_game() and g.pack.bag==[uid] and inventory_count(g,uid)==1 and g.pack.containers[key][2].is_empty(),"no duplicate after returning")
    print("RETURN after pickup ",lost," remaining=",g.pack.containers.has(lost)," backpack=",g.pack.bag," water=",inventory_count(g,uid)," shelf=",g.pack.containers[key][2])
    return true

func blocked_actions() -> bool:
    var g:=quiet()
    var h:=g.homes
    check(h.claim(g),"register before blocked actions")
    var front:=g.plan.doors[0]
    g.player=front-Vector2(0,.7)
    g.lead.hp=90
    g.lead.pos=front+Vector2(0,.13)
    check(not h.fortify(g) and g.opened[0] and not h.reinforced.has(0),"no brace over an enemy")
    g.lead.hp=0
    g.player=front-Vector2(0,.08)
    check(not h.fortify(g) and g.opened[0],"no brace over self")
    g.player=Vector2(7.16,2)
    check(h.fortify(g) and h.can_vault(g,0),"window reinforcement does not trap player")
    g.interact()
    for n in 24:g.advance(DT,Vector2.ZERO,false,false)
    check(g.plan.at(g.player)<0 and g.walkable(g.player,0),"exit through a braced window")
    check(not h.store(g,"noodle05:0") and not h.withdraw(g,"noodle05:0"),"outside cannot reach home goods")
    g.pack.hp=18
    g.bite()
    check(h.deaths==1 and h.last_bag=="" and g.pack.next_drop==0 and not "背包" in g.message,"empty bag produces no false marker")
    g.player=Vector2(7.16,2)
    g.lead.pos=Vector2(8.62,2)
    g.lead.hp=90
    g.lead.tick(g,DT)
    check(g.lead.window_hit==0 and not h.fortify(g),"no repairs while an enemy strikes glass")
    return true

func steps_to(g:Sim,dest:Vector2) -> bool:
    for step in 160:
        if g.player.distance_to(dest)<.075:return true
        var input:=Sim.project(dest-g.player).normalized()
        g.advance(DT,input,false,false)
        if g.on_stairs:return false
    return false

func floors_and_ownership() -> bool:
    var g:=quiet()
    var h:=g.homes
    check(h.claim(g),"register before upper-floor move")
    g.player=Vector2(2,3.5)
    g.level=1
    var key:="noodle05"
    var water:String=h.stock(g)[0]
    check(h.cabinet(g)==key and h.furniture(g)==5,"select upstairs cabinet")
    check(h.move(g,Vector2.RIGHT,5),"move upstairs cabinet")
    var here:Rect2=g.plan.props[5][3]
    var wins:=0
    for n in 2:
        if g.pack.take(g.pack.PLAYER,key,water,g):wins+=1
    check(wins==1 and inventory_count(g,water)==1,"simultaneous claims have one winner")
    check(not g.pack.deposit("other",key,water,g) and h.store(g,water),"only local owner can deposit")
    g.level=0
    check(not g.pack.take(g.pack.PLAYER,key,water,g) and not h.move(g,Vector2.DOWN,5),"cannot reach upper cabinet from below")
    g.level=1
    g.checkpoint=path
    g.save_game()
    check(g.resume_game() and g.level==1 and g.pack.containers[key][0]==here and g.homes.withdraw(g,water),"upstairs pickup after restart")
    check(steps_to(g,Vector2(3.2,2.5)) and steps_to(g,Vector2(2.72,1.32)),"walk from moved cabinet to stairs")
    for n in 17:
        g.advance(DT,Sim.project(Vector2.LEFT).normalized(),false,false)
        if g.on_stairs:break
    check(g.on_stairs and not g.homes.move(g,Vector2.LEFT,5),"cannot redecorate mid-flight")
    for n in 39:g.advance(DT,Vector2.ZERO,false,false)
    check(g.level==0 and g.walkable(g.player,0),"downstairs landing remains open")
    check(steps_to(g,Vector2(3.11,2.6)) and steps_to(g,Vector2(3,6.82)) and g.plan.at(g.player)<0,"walk back out after relocation")
    check(inventory_count(g,water)==1 and g.pack.bag==[water],"no item loss on return")
    print("RETURN moved shelf ",here," reached street ",g.player," water=",inventory_count(g,water))
    return true

func partial_recovery() -> bool:
    var g:=quiet()
    var h:=g.homes
    check(h.claim(g),"register before death")
    g.player=Vector2(6.67,4)
    g.level=1
    for i in 2:
        g.interaction_cd=0
        g.interact()
    var items:=g.pack.bag.duplicate()
    check(items.size()==2 and g.pack.ammo()==4,"pistol and ammunition")
    g.pack.use(items[0])
    g.pack.hp=18
    g.bite()
    var key:=h.last_bag
    check(not key.is_empty() and g.pack.weapon=="" and g.pack.bag.is_empty() and g.pack.containers[key][2]==items,"one dropped pack with full contents")
    g.player=Vector2(6.67,4)
    g.level=1
    g.interaction_cd=0
    g.interact()
    check(g.pack.bag==[items[0]] and g.pack.containers[key][2]==[items[1]],"partial pickup leaves rest")
    g.checkpoint=path
    g.save_game()
    check(g.resume_game() and g.homes.last_bag==key and inventory_count(g,items[0])==1 and inventory_count(g,items[1])==1,"partial pickup survives restart")
    g.interact()
    check(g.pack.ammo()==4 and g.pack.bag==items and not g.pack.containers.has(key),"last pickup clears bag and keeps ammo")
    return true

func tap(at:Vector2) -> void:
    for pressed in [true,false]:
        var event:=InputEventScreenTouch.new()
        event.index=1
        event.position=at
        event.pressed=pressed
        root.push_input(event,true)

func suspend_window() -> bool:
    var stage:=preload("res://street.gd").new()
    root.add_child(stage)
    stage.set_process(false)
    stage.set_physics_process(false)
    var g:=stage.chase
    g.checkpoint=path
    g.phase=Sim.Phase.RUNNING
    for e in g.enemies:e.hp=0
    var origin:=Vector2(7.16,2)
    g.player=origin
    g.homes.hit_window(g,0,2.2)
    g.lead.pos=Vector2(8.62,2)
    g.lead.hp=90
    check(not g.homes.can_vault(g,0),"opposite survivor cannot vault through a body")
    g.lead.chase(origin,0,4)
    g.lead.tick(g,DT)
    check(g.lead.crossing_window<0 and g.lead.pos.x>8,"pursuer also waits for an open landing")
    g.lead.hp=0
    tap(stage.use_button())
    for n in 9:stage._physics_process(DT)
    check(g.vault_left>0,"player can vault past a fallen body")
    stage.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    var paused_at:=g.player
    for n in 6:stage._physics_process(DT)
    check(stage.inactive and stage.paused and g.player==paused_at,"suspended movement stays frozen")
    stage.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    check(not stage.inactive and stage.paused,"resume waits for player")
    tap(stage.overlay_button().get_center())
    for n in 30:stage._physics_process(DT)
    check(g.walkable(g.player,0) and g.player.x>8,"player completes vault")
    var resumed:=Sim.new()
    resumed.checkpoint=path
    check(resumed.resume_game() and resumed.homes.window_broken.has(0),"cold load during vault")
    check(resumed.player.is_equal_approx(origin) and resumed.walkable(resumed.player,0) and resumed.walkable(resumed.lead.pos,0),"cold load returns to safe side of window")
    g.player=Vector2(7,2)
    g.lead.pos=Vector2(8.62,2)
    g.lead.hp=90
    for n in 9:stage._physics_process(DT)
    check(g.lead.crossing_window==0 and not g.homes.can_vault(g,0),"pursuer reserves free section of window")
    stage.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    check(resumed.resume_game() and resumed.lead.pos.x>8 and resumed.lead.crossing_window<0,"cold load leaves pursuer at sill")
    for n in 40:resumed.advance(DT,Vector2.ZERO,false,false)
    check(resumed.lead.pos.x<8 and resumed.walkable(resumed.lead.pos,0) and (
        resumed.lead.pos.distance_to(resumed.player)>=Sim.Bodies.DIAMETER),"pursuer enters without crossing player")
    stage.queue_free()
    print("RETURN interrupted vault on both sides, safe landing")
    return true

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    path=OS.get_environment("TEST_SAVE")+".shelter"
    if path==".shelter":path="user://automated-shelter.save"
    for name_:String in ["register_and_vault","furnishing","sleep_and_alarm","broken_window","nearest_and_fallback","lost_bag",
            "blocked_actions","floors_and_ownership","partial_recovery","suspend_window"]:
        if call(name_)!=true:check(false,name_+" did not finish")
    await process_frame
    print("SHELTERS ",count," checks, ",failed," failures")
    quit(1 if failed else 0)
