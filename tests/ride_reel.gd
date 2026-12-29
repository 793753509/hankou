extends SceneTree
## Short gameplay reel, no private save involved. Each cut resets the isolated
## world and arranges only the starting location, vehicle and opponent.
const Stage=preload("res://street.gd")
var s:Stage
var g:Stage.Chase
func _initialize():call_deferred("run")
func frames(n:int,show_map:=false):
    for i in n:
        s.inactive=false
        s.paused=false
        if show_map and not s.inventory:s.open_panel(true)
        for tick in 2:s._physics_process(1./60)
        s._process(1./30)
        await process_frame
func cut(p:Vector2):
    s.stop_input()
    g.reset()
    s.reset_actors()
    g.phase=1
    g.player=p
    s.camera=s.map_anchor(p)+Vector2(5,-27)
    s.fade=0
    s.inventory=false
    s.mapping=false
    s.destination=-1
    s.itinerary.clear()
    s.paused=false
    s.inactive=false
    s.update_audio()
    for e in g.enemies:e.hp=0
func steer(dir:Vector2):
    s.touch(1,s.pad(),false)
    if dir.is_zero_approx():return
    s.touch(1,s.pad(),true)
    s.drag(1,s.pad()+g.project(dir).normalized()*71)
func tap(at:Vector2):
    s.touch(3,at,true)
    s.touch(3,at,false)
func run():
    s=Stage.new()
    root.add_child(s)
    s.set_process(false)
    s.set_physics_process(false)
    g=s.chase
    assert(g.checkpoint=="")
    cut(Vector2(4,8.16))
    s.open_panel(true)
    await frames(41,true)
    s.destination=137
    await frames(39,true)
    if s.inventory:s.open_panel(false)
    cut(Vector2(-100.4,-121.3))
    steer(Vector2(.52,.85))
    await frames(47)
    cut(Vector2(-192,166))
    steer(Vector2(-.99,-.13))
    await frames(37)
    cut(Vector2(4,8.16))
    steer(Vector2(-1,.48))
    for tick in 25:
        if g.action()=="上车":break
        await frames(1)
    steer(Vector2.ZERO)
    await frames(9)
    tap(s.use_button())
    await frames(9)
    steer(Vector2.RIGHT)
    await frames(49)
    print("old street drive ",g.player)
    cut(Vector2(-181,77.37))
    var taxi=g.fleet.vehicles[0]
    taxi.place(Vector2(-181,76),Vector2.RIGHT)
    g.lead.hp=90
    g.lead.pos=Vector2(-167,76)
    tap(s.use_button())
    await frames(3)
    steer(Vector2.RIGHT)
    await frames(114)
    print("impact ",g.fleet.bumps," ramp ",g.fleet.elevated," ",g.player)
    cut(Vector2(46,77.27))
    taxi=g.fleet.vehicles[0]
    taxi.place(Vector2(46,77.27),Vector2.RIGHT)
    taxi.deck=true
    g.fleet.driver=taxi
    g.fleet.elevated=true
    g.fleet.speed=11
    g.facing=Vector2.RIGHT
    s.camera=s.map_anchor(g.player,true)+g.project(Vector2(3,0))-Vector2(0,18)
    steer(Vector2.RIGHT)
    await frames(86)
    steer(Vector2.ZERO)
    s.touch(2,s.attack_button(),true)
    await frames(17)
    s.touch(2,s.attack_button(),false)
    tap(s.use_button())
    await frames(20)
    print("parked ",g.fleet.last_parked," ",g.player)
    cut(Vector2(6.4,7.7))
    var bike=g.fleet.vehicles[1]
    g.player=bike.pos+bike.side*(bike.half.y+.43)
    tap(s.use_button())
    await frames(9)
    steer(Vector2(1,.65))
    await frames(37)
    steer(Vector2.RIGHT)
    await frames(62)
    print("ride ",g.player)
    cut(Vector2(4,8.16))
    g.lead.hp=90
    g.lead.pos=g.player+Vector2(.82,0)
    s.touch(2,s.attack_button(),true)
    await frames(62)
    s.touch(2,s.attack_button(),false)
    await frames(7)
    print("melee reward ",g.lead.hp)
    s.stop_audio()
    quit()
