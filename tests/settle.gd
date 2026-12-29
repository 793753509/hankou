extends SceneTree
## Controller-level interaction and visual checks. No player saves are read.
const Stage=preload("res://street.gd")
var stage:Stage
var checks:=0
var failed:=0
var output:=OS.get_environment("SHOT_DIR")

func _initialize() -> void:
    call_deferred("run")

func check(ok:bool,label_:String) -> void:
    checks+=1
    if ok:return
    failed+=1
    print("FAIL control ",label_)

func tap(p:Vector2) -> void:
    for down in [true,false]:
        var finger:=InputEventScreenTouch.new()
        finger.index=1
        finger.position=p
        finger.pressed=down
        root.push_input(finger,true)

func capture(key:String) -> void:
    if output.is_empty():return
    stage.paused=false
    stage.inactive=false
    stage.fade=0
    stage.queue_redraw()
    await RenderingServer.frame_post_draw
    var err:=root.get_texture().get_image().save_png(output+"/"+key+".png")
    check(err==OK,"capture "+key)

func run() -> void:
    stage=Stage.new()
    root.add_child(stage)
    stage.set_process(false)
    stage.set_physics_process(false)
    var g:=stage.chase
    for i in 6:await process_frame
    stage.inactive=false
    stage.paused=false
    stage.fade=0
    await capture("Start")
    tap(stage.guide_button())
    check(not g.guide.enabled and stage.stick_id==-1,"guide optional")
    tap(stage.guide_button())
    check(g.guide.enabled,"guide on")
    g.phase=g.Phase.RUNNING
    g.checkpoint=OS.get_environment("TEST_SAVE")+".settle"
    for e in g.enemies:e.hp=0
    g.player=Vector2(4,2.03)
    stage.camera=Stage.Chase.project(Vector2(4,3))+Vector2(0,-28)
    tap(stage.home_button())
    check(stage.inventory and stage.refuge.section=="house","house sheet")
    await capture("Home")
    tap(stage.home_action("claim"))
    check(g.homes.claimed.has(0) and not stage.inventory,"claim first shelter")
    tap(stage.home_button())
    tap(stage.home_action("storage"))
    check(stage.refuge.section=="storage","storage sheet")
    var uid:String=g.homes.stock(g)[0]
    tap(stage.refuge.stack_cell(stage,1,0).get_center())
    check(uid in g.pack.bag,"exact withdrawal")
    await capture("Locker")
    tap(stage.refuge.stack_cell(stage,0,0).get_center())
    check(g.homes.stock(g).has(uid) and not uid in g.pack.bag,"exact deposit")
    tap(stage.screen*.5+Vector2(398,-200))
    tap(stage.home_button())
    tap(stage.home_action("move"))
    check(stage.refuge.section=="move" and stage.refuge.fixture==2,"furniture controls")
    var prior:Rect2=g.plan.props[2][3]
    tap(stage.refuge.arrow(stage,2))
    check(g.plan.props[2][3].position==prior.position+Vector2.DOWN*.5,"move cabinet down")
    await capture("Move")
    tap(stage.screen*.5)
    check(not stage.inventory,"return after move")
    tap(stage.home_button())
    tap(stage.home_action("storage"))
    tap(stage.refuge.stack_cell(stage,1,g.homes.stock(g).find(uid)).get_center())
    check(uid in g.pack.bag,"retrieve from relocated cabinet")
    tap(stage.screen*.5+Vector2(398,-200))
    g.player=Vector2(3,5.1)
    tap(stage.home_button())
    tap(stage.home_action("fortify"))
    check(g.homes.reinforced.has(0) and not g.opened[0],"strong front")
    g.player=Vector2(7.16,2)
    tap(stage.home_button())
    tap(stage.home_action("fortify"))
    check(g.homes.window_strong.has(0),"strong window")
    g.pack.hp=42
    g.homes.hours=23.1
    g.message_time=0
    await capture("Defend")
    tap(stage.home_button())
    tap(stage.home_action("sleep"))
    check(g.homes.sleeping and not stage.inventory,"sleep via touch")
    await capture("Night")
    for i in 160:stage._physics_process(1.0/60)
    check(not g.homes.sleeping and g.homes.day==2 and g.pack.hp==100,"dawn")
    check(g.guide.food and g.guide.home,"unordered goals")
    await capture("Day")
    if g.map.has("regions"):
        var address:=14 # Jiangtan ferry, retained when new blocks are added
        g.player=g.plan.doors[address*2]-Vector2.DOWN
        stage.camera=g.project(g.player)
        tap(stage.home_button())
        tap(stage.home_action("claim"))
        check(g.homes.claimed.has(address),"second shelter")
        g.player=Vector2(2,3)
        g.level=1
        g.homes.alarms[0]=3.5
        g.bash(1,10)
        g.pack.hp=1
        g.bite()
        check(g.homes.deaths==1 and g.plan.at(g.player)==address,"nearest viable home")
        stage.camera=g.project(g.player)-Vector2(0,20)
        await capture("Respawn")
        tap(stage.map_button())
        await capture("Map")
        for zone in 3:
            tap(stage.zone_button(zone).get_center())
            check(stage.focus_zone==zone and stage.mapping,"zoom area")
            await capture("Area"+str(zone))
        tap(stage.zone_button(1).get_center())
        tap(stage.map_pos(g.plan.lots[0].get_center()))
        check(not stage.inventory and stage.destination==0,"set destination")
        await capture("Return")
        g.save_game()
        stage._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
        var before:Vector2=g.player
        for i in 60:stage._physics_process(1.0/60)
        check(stage.inactive and stage.paused and g.player==before,"background freeze")
        stage._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
        check(not stage.inactive and stage.paused,"explicit resume")
        tap(stage.overlay_button().get_center())
        check(not stage.paused,"touch resume")
        var copy:=Stage.Chase.new()
        copy.checkpoint=g.checkpoint
        check(copy.resume_game() and copy.player==g.player and copy.homes.deaths==1 and copy.broken[1],"replicated after restart")
        check(copy.pack.containers[copy.homes.last_bag][1]==1 and uid in copy.pack.containers[copy.homes.last_bag][2],"water or food retained")
        if not output.is_empty():
            check(stage.art.has("room_ferry0") and not stage.art.has("inside0") and stage.released>0,"independent room loading")
            g.player=Vector2(3,3)
            stage.camera=g.project(g.player)
            await capture("Back")
            check(stage.art.has("inside0") and not stage.art.has("room_ferry0"),"return evicts pier assets")
            print("STREAM released=",stage.released," resident=",stage.streaming.size())
    stage.queue_free()
    for i in 5:await process_frame
    print("SETTLE ",checks," checks, ",failed," failures")
    quit(1 if failed else 0)
