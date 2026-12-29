extends SceneTree
## Run the main scene using viewport-local touch events. No player warps or
## writes to simulation state. The same inputs can drive a real Godot movie.
const Sim = preload("res://chase.gd")
var stage
var game
var demo := false
var failures := 0
var assertions := 0
var route_name := ""
var seen := false
var upstairs := false
var switched := false
var outside_wall := false
var max_jump := 0.0
var previous := Vector2.ZERO
var previous_floor := 0
var frames_seen: Array = [{},{}]

func _initialize() -> void:
    demo = "--demo" in OS.get_cmdline_user_args()
    call_deferred("run")

func check(ok: bool, what: String) -> void:
    assertions+=1
    if not ok:
        failures+=1
        print("FAIL ",route_name," ",what," t=",snappedf(game.elapsed,.01),
            " player=",game.player," hunter=",game.lead.pos," floor=",game.lead.z,
            " memory=",game.lead.memory," goal=",game.lead.waypoint," phase=",game.phase)

func finger(id: int, p: Vector2, down: bool) -> void:
    var ev:=InputEventScreenTouch.new()
    ev.position=p
    ev.pressed=down
    ev.index=id
    root.push_input(ev,true)

func tap(point: Vector2) -> void:
    finger(1,point,true)
    finger(1,point,false)

func aim(target: Vector2) -> void:
    var ev:=InputEventScreenDrag.new()
    ev.index=0
    ev.position=stage.pad()+Sim.project(target-game.player).normalized()*70
    root.push_input(ev,true)

func hold() -> void:
    finger(0,stage.pad(),true)

func release() -> void:
    finger(0,stage.pad(),false)

func tick() -> void:
    await physics_frame
    for actor in 2:
        frames_seen[actor][stage.pose_index(actor==1)%int(stage.motion.poses)]=true
    seen = seen or game.lead.spotted
    upstairs = upstairs or game.lead.z==1
    switched = switched or (upstairs and game.lead.z==0)
    outside_wall = outside_wall or not game.walkable(game.lead.pos,game.lead.z)
    if previous_floor==game.lead.z:
        max_jump=maxf(max_jump,game.lead.pos.distance_to(previous))
    previous_floor=game.lead.z
    previous=game.lead.pos

func verify_motion() -> void:
    var atlas:=Rect2(Vector2.ZERO,stage.Walk.get_size())
    var frames:Array=stage.motion.frames
    var spec:Dictionary=stage.motion
    check(spec.directions==16 and spec.cycle==20 and frames.size()==2*spec.directions*spec.poses,"directional gait layout")
    check(atlas.size.x<=2048 and atlas.size.y<=2048,"atlas exceeds 16 MiB")
    var valid:=true
    for cell in frames:
        var cut:=Rect2(cell[0],cell[1],cell[2],cell[3])
        var pose:=Rect2(Vector2(cell[4]+40,cell[5]+60),cut.size)
        valid=valid and atlas.encloses(cut.grow(1)) and cut.has_area() and cell[5]<0 and Rect2(0,0,80,80).encloses(pose)
    check(valid,"sprite frame outside atlas")
    for actor in 2:
        var jog:=int(spec.idle+spec.cycle)
        var special:=jog+int(spec.cycle)
        for block in [Vector2i(jog,special),Vector2i(special,special+int(spec.special))]:
            var complete:=true
            for index in range(block.x,block.y):
                complete=complete and frames_seen[actor].has(index)
            check(complete,"missing pose in actor %d animation %d" % [actor,block.x])
        var settle_base:=special+int(spec.special)
        var found_settle:=false
        for index in range(settle_base,int(spec.poses)):
            found_settle=found_settle or frames_seen[actor].has(index)
        check(found_settle,"missing weight transfer for actor %d" % actor)
    for key in ["p8","p14","p10","p19"]:
        var car:bool=key in ["p8","p14"]
        var footprint:Rect2=stage.decal_bounds(key,Vector2.ZERO)
        check(footprint.size==(Vector2(176,140) if car else Vector2(108,100)),"vehicle scale "+key)
        check(footprint.size==stage.art[key].get_size(),"vehicle rendered off pixel grid "+key)

func wait_frames(n: int) -> void:
    for i in n: await tick()

func walk(x: float,y: float) -> void:
    var target:=Vector2(x,y)
    for i in 160:
        if game.player.distance_to(target)<.07 or stage.ended(): return
        aim(target)
        await tick()
    check(false,"blocked on route to "+str(target))

func interact(action: String) -> void:
    check(game.action()==action,"expected "+action+", got "+game.action())
    tap(stage.use_button())
    check(stage.stick_id==0,"interacting interrupted joystick")
    await tick()

func settle(n: int) -> void:
    aim(game.player)
    await wait_frames(n)

func take_stairs() -> void:
    var start:int=game.level
    aim(Sim.STAIRS)
    for i in 54:
        await tick()
        if game.on_stairs or stage.ended(): break
    check(game.on_stairs and game.action()=="" and stage.stick_id==0,"enter stairs by joystick alone")
    check(stage.stick.length()>.95 and not stage.pressed,"no interaction input on stairs")
    await settle(36)
    check(game.level!=start and game.visited and not game.on_stairs,"automatic stair landing")
    check(game.action()=="" and stage.stick_id==0,"landing keeps the joystick active")

func upstairs_loop() -> void:
    await walk(3.09,2.63)
    await take_stairs()
    await walk(3.56,1.69)
    aim(game.player)
    for i in 360:
        if upstairs or stage.ended(): break
        await tick()
    check(upstairs,"pursuer never followed upstairs")
    var towards:float=game.lead.pos.direction_to(game.player).angle()
    check(absf(angle_difference(stage.pursuer.angle,towards))<PI*.25,"pursuer emerges facing the chase")
    # Bait the pursuer away from the landing, then circle past the shelves.
    await walk(4.17,2.9)
    await walk(3.15,3.42)
    await walk(1.96,2.88)
    await walk(2.54,1.78)
    await take_stairs()

func back_door() -> void:
    await walk(6.03,1.74)
    await walk(6,.82)
    await interact("开门")
    check(game.opened[1],"back door still shut")
    await walk(6,-.82)
    await interact("关门")
    check(not game.opened[1],"back door still open")
    await walk(6,-3.16)
    check(game.used_back,"did not use rear exit")

func window() -> void:
    await walk(7.35,1.7)
    await interact("翻窗")
    await settle(24)
    check(game.player.x>8.5 and game.vaulted,"window landing")

func attempt(name_: String, via_stairs: bool, via_window: bool) -> void:
    route_name=name_
    if stage.ended(): tap(stage.overlay_button().get_center())
    check(game.phase==Sim.Phase.READY and game.level==0,"fresh run")
    seen=false
    upstairs=false
    switched=false
    outside_wall=false
    max_jump=0
    previous=game.lead.pos
    previous_floor=0
    await wait_frames(62 if demo else 2)
    hold()
    await walk(3.02,7.15)
    await walk(3.03,5.19)
    check(game.crossed and seen,"not seen or did not enter")
    if name_=="rear":
        await interact("关门")
        await settle(155)
        check(game.lead.pounding==0 and not game.opened[0],"failed to hold front entrance")
    if via_stairs:
        await upstairs_loop()
    await walk(3.37,1.73)
    if via_window: await window()
    else: await back_door()
    await walk(9.4,-3.16)
    release()
    await wait_frames(80 if demo else 8)
    check(game.phase==Sim.Phase.ESCAPED,"no escape")
    check(not outside_wall and max_jump<=.04,"hunter cut a corner, warped or entered obstacle")
    if via_stairs: check(switched,"pursuer stayed upstairs")
    print("ROUTE ",route_name," end=",game.phase," time=",snappedf(game.elapsed,.01),
        "s sight=",seen," enemy_up=",upstairs," enemy_back=",switched,
        " rear=",game.used_back," vault=",game.vaulted," max_step=",snappedf(max_jump,.001))

func controls() -> void:
    route_name="controls"
    tap(stage.overlay_button().get_center())
    tap(stage.hush_button())
    check(stage.quiet,"quiet toggle")
    tap(stage.hush_button())
    tap(stage.audio_button())
    check(stage.muted and not stage.quiet,"mute")
    tap(stage.audio_button())
    tap(stage.use_button())
    await wait_frames(5)
    check(game.phase==Sim.Phase.READY and not stage.muted,"idle at start")
    hold()
    aim(Vector2(3,7))
    await wait_frames(12)
    tap(stage.pause_button())
    var frozen:float=game.elapsed
    await wait_frames(20)
    check(stage.paused and stage.stick_id==-1 and game.elapsed==frozen,"pause clears touches")
    tap(stage.overlay_button().get_center())
    await wait_frames(240)
    check(game.phase==Sim.Phase.CAUGHT and not stage.paused,"standing still must risk capture")
    tap(stage.overlay_button().get_center())
    check(game.phase==Sim.Phase.READY and game.elapsed==0 and game.opened.slice(0,2)==[true,false],"retry")
    # Approximate thumb directions, starting over the rim of the virtual pad.
    finger(0,stage.pad()+Vector2(19,-67),true)
    await wait_frames(62)
    release()
    check(game.crossed and stage.stick_id==-1,"unassisted entrance with coarse drag")
    hold()
    aim(Vector2(3,3))
    await wait_frames(4)
    stage.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(stage.paused and stage.stick_id==-1,"focus loss stops movement")
    stage.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    check(stage.paused and not stage.inactive,"resume waits for player")
    tap(stage.screen*.5+Vector2(0,148))
    check(not stage.paused and game.phase==Sim.Phase.READY,"restart via pause")

func run() -> void:
    stage=load("res://street.tscn").instantiate()
    root.add_child(stage)
    game=stage.chase
    tap(stage.pause_button())
    tap(stage.mode_button().get_center())
    await physics_frame
    check(DisplayServer.SCREEN_SENSOR_LANDSCAPE==ProjectSettings.get_setting("display/window/handheld/orientation"),"landscape both sides")
    check(FileAccess.file_exists("res://art/font-license.txt"),"font license")
    await attempt("rear",false,false)
    await attempt("window",false,true)
    await attempt("stairs-rear",true,false)
    await attempt("stairs-window",true,true)
    verify_motion()
    if not demo:
        await attempt("stairs-rear-repeat",true,false)
        await controls()
    if "--failure-probe" in OS.get_cmdline_user_args(): check(false,"forced failure")
    print("TOUCH ",assertions," checks, ",failures," failures")
    stage.queue_free()
    for i in 12: await process_frame
    quit(0 if failures==0 else 1)
