extends SceneTree
## Touch-driven interactions. Position each fixture independently of the
## continuous walking/door/stair tests in district.gd.
const Stage=preload("res://street.gd")
var s:Stage
var g:Stage.Chase
var checks:=0
var errors:=0
var output:=OS.get_environment("SHOT_DIR")

func _initialize() -> void:
    call_deferred("run")

func check(ok:bool,msg:String) -> void:
    checks+=1
    if ok:return
    errors+=1
    print("FAIL expedition ",msg," ",g.message," ",g.player)

func tap(p:Vector2) -> void:
    for down in [true,false]:
        var touch:=InputEventScreenTouch.new()
        touch.index=1
        touch.position=p
        touch.pressed=down
        root.push_input(touch,true)

func manual() -> void:
    tap(s.manual.button(s).get_center())
    check(s.inventory and s.refuge.section=="jobs","open manual")

func use() -> void:
    manual()
    tap(s.screen*.5+s.manual.USE.get_center())
    check(not s.inventory,"operate")

func ticks(n:int) -> void:
    for i in n:s._physics_process(1.0/60)

func snap(name_:String) -> void:
    if output.is_empty():return
    s.inactive=false
    s.queue_redraw()
    await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(output+"/"+name_+".png")==OK,"shot "+name_)

func visit(key:String) -> bool:
    if not g.pack.containers.has(key):return false
    var spot:Array=g.pack.containers[key]
    g.level=spot[1]
    g.phase=g.Phase.RUNNING
    for n in range(3,10):
        for side in 24:
            g.player=spot[0].get_center()+Vector2.from_angle(TAU/24*side)*(.2*n)
            if not g.walkable(g.player,g.level) or not g.pack.in_range(key,g):continue
            if g.jobs.station(g)!=key:continue
            s._process(2)
            return true
    return false

func old_world() -> void:
    var base:=OS.get_environment("TEST_SAVE").get_base_dir().get_base_dir()
    var path:=base.path_join("tests/fixtures/v3.save")
    var bytes:=FileAccess.get_file_as_bytes(path)
    var f:=FileAccess.open(g.checkpoint,FileAccess.WRITE)
    f.store_buffer(bytes)
    f.close()
    var old:Dictionary=g.journal.read_record(g.checkpoint)
    check(old.version==3 and g.resume_game() and g.journal.migrated,"v3 migrate")
    var a:Dictionary=old.actors[g.pack.PLAYER]
    check(g.player==a.pos and a.bag==g.pack.bag and g.level==a.level,"same survivor")
    check(g.enemies.size()==109 and g.opened.size()==300 and g.opened.slice(0,34)==old.world.opened,"expand doors and population")
    check(g.homes.claimed==old.world.homes.claimed and g.homes.moved==old.world.homes.moved,"same shelters")
    for key in old.world.containers:
        check(g.pack.containers[key][2]==old.world.containers[key][2],"old stock "+key)
    check(g.pack.containers.has(g.jobs.RADIO),"radio available to old save")
    g.save_game()
    check(FileAccess.get_file_as_bytes(g.checkpoint+".bak")==bytes,"unmodified old backup")
    check(g.resume_game() and not g.journal.migrated,"v6 restart")
    g.reset()

func make(kind:String) -> void:
    manual()
    tap(s.screen*.5+s.manual.recipe(s.manual.OUTPUT.find(kind)).get_center())
    check(not s.inventory and g.jobs.owned(g,kind)!="","make "+kind)

func run() -> void:
    s=Stage.new()
    root.add_child(s)
    s.set_process(false)
    s.set_physics_process(false)
    g=s.chase
    for i in 5:await process_frame
    s.inactive=false
    s.paused=false
    s.fade=0
    g.checkpoint=OS.get_environment("TEST_SAVE")+".radio"
    old_world()
    s.reset_actors()
    check(is_equal_approx(s.scale_world,s.screen.y/390),"street zoom")
    await snap("Start")
    tap(s.pause_button())
    await snap("Zoom")
    for i in [0,2,1]:
        tap(s.zoom_button(i).get_center())
        check(g.jobs.view==[300,390,465][i],"zoom")
    tap(s.overlay_button().get_center())
    manual()
    await snap("Manual")
    tap(s.screen*.5+s.manual.TRACK.get_center())
    s._process(1)
    check(g.jobs.tracking and s.destination==2 and not s.inventory,"track nearby salvage")
    await snap("Track")
    # Pose a group in a separate screenshot only. No extra residents in play.
    if output!="":
        for i in 6:
            g.enemies[i].pos=[Vector2(2.8,11.4),Vector2(3.34,10.1),Vector2(2.1,8.1),Vector2(6.55,9.72),Vector2(5.58,10.6),Vector2(6.85,7.63)][i]
            check(g.walkable(g.enemies[i].pos,0),"walkable preview location "+str(i))
            s.motions[i].advance(.35,g.enemies[i].pos.direction_to(g.player),false,-1,-1,Vector2.ZERO)
        g.jobs.tracking=false
        s.destination=-1
        s.pinned=""
        g.phase=g.Phase.RUNNING
        await snap("Crowd")
        g.reset()
        s.reset_actors()
        g.jobs.tracking=true
    for e in g.enemies:e.hp=0
    for key in g.jobs.sources:check(visit(key),"in reach "+key)
    check(visit("garage/0/tools/1"),"garage")
    await snap("Parts")
    tap(s.manual.work_button(s,g.jobs.station(g)).get_center())
    check(g.jobs.work=="garage/0/tools/1","quick button works before shelf pickup")
    g.player=Vector2(4,8)
    ticks(90)
    check(g.pack.bag.is_empty() and g.jobs.work=="","cancel away from furniture")
    for key in ["garage/0/tools/1","market/0/till/1","river/0/fabric/2"]:
        check(visit(key),"source "+key)
        use()
        ticks(80)
        check(g.jobs.owned(g,g.jobs.sources[key])!="" and g.jobs.station(g)=="","daily collection")
    check(g.pack.bag.size()==3 and g.jobs.target(g)==g.jobs.RADIO,"needs met")
    var wire:=g.jobs.owned(g,"wire")
    g.pack.use(wire)
    check(g.pack.bag.size()==3,"raw materials not swallowed")
    g.pack.hp=55
    make("bandage")
    g.pack.use(g.jobs.owned(g,"bandage"))
    check(g.pack.hp==80,"bandage effect")
    check(visit(g.jobs.RADIO),"radio")
    await snap("Signal")
    use()
    ticks(80)
    check(g.jobs.fixed and g.pack.bag.is_empty(),"repair consumed both")
    check(not g.jobs.call_for_help(g),"no transmitter outside a home")
    g.level=0
    g.player=Vector2(3,4)
    check(g.homes.claim(g),"claim")
    g.lead.hp=90
    g.lead.pos=Vector2(3,12)
    g.lead.memory=0
    g.opened[0]=false
    use()
    check(g.jobs.defending==0 and g.lead.memory>0 and g.lead.seen==g.player,"signal draws residents")
    check(not g.homes.sleep(g),"no sleep skip")
    g.player=Vector2(4,7)
    ticks(1)
    check(g.jobs.defending==-1 and g.jobs.crate=="","leave cancels")
    g.player=Vector2(3,4)
    use()
    g.pack.hp=1
    g.bite()
    check(g.homes.deaths==1 and g.jobs.remaining==0 and g.jobs.crate=="","death cancels")
    g.lead.hp=0
    use()
    ticks(120)
    var time:=g.jobs.remaining
    check(time>19 and time<21,"defending")
    manual()
    ticks(120)
    check(g.jobs.remaining==time,"no timer in manual")
    tap(s.screen*.5+Vector2(417,-207))
    g.save_game()
    check(g.resume_game() and is_equal_approx(g.jobs.remaining,time),"restored remaining")
    s._process(1)
    await snap("Call")
    ticks(1202)
    check(g.jobs.crate==g.jobs.DELIVERIES[0],"receive pickup")
    check(visit(g.jobs.crate),"post office")
    await snap("Parcel")
    for i in 8:g.pack.bag.append(g.jobs.create(g,"bread"))
    use()
    var drop:="drop/%d"%g.pack.next_drop
    check(g.pack.containers[drop][2].size()==4 and g.jobs.trip==1 and g.jobs.crate=="","unpack with full bag")
    g.interact()
    check(g.pack.containers[drop][2].size()==4 and not g.jobs.can_call(g),"no loss or duplicate")
    g.pack.food=0
    g.pack.use(g.pack.bag[0])
    ticks(23)
    g.interact()
    check(g.pack.containers[drop][2].size()==3 and g.jobs.owned(g,"med")!="","pick up delivery")
    g.homes.advance_time(24)
    check(g.jobs.can_call(g) and visit("garage/0/tools/1"),"daily renewal")
    g.save_game()
    check(g.resume_game() and g.jobs.trip==1 and g.pack.containers[drop][2].size()==3,"persist partial loot")
    g.reset()
    for e in g.enemies:e.hp=0
    for kind in ["parts","wire","bar","parts","wire"]:g.pack.bag.append(g.jobs.create(g,kind))
    make("club")
    check(g.pack.current()=="club","auto equip")
    make("lure")
    g.lead.hp=90
    g.lead.pos=Vector2(11,10)
    g.lead.spotted=false
    g.facing=Vector2.RIGHT
    tap(s.bag_button())
    tap(s.slot(g.pack.bag.find(g.jobs.owned(g,"lure"))).get_center())
    tap(s.screen*.5+Vector2(186,162))
    check(g.jobs.ringing>0 and g.lead.seen==g.jobs.lure and g.jobs.owned(g,"lure")=="","tin distracts")
    g.save_game()
    check(g.resume_game() and g.jobs.ringing>0 and g.pack.current()=="club","lure persists")
    g.lead.pos=g.player+Vector2(.87,0)
    g.attack(false)
    check(g.lead.hp==90,"no damage during wind-up")
    ticks(15)
    check(g.lead.hp<=0,"enhanced melee")
    check(g.action()!="搜身","wait until resident has fallen")
    ticks(31)
    check(g.action()=="搜身","pockets in range")
    g.save_game()
    check(g.resume_game() and g.action()=="搜身","pockets after restart")
    tap(s.use_button())
    ticks(30)
    check(g.jobs.owned(g,"parts")!="" and g.action()!="搜身","recover dockworker parts once")
    ticks(520)
    check(g.jobs.ringing==0,"noise ends")
    g.reset()
    var e:=g.enemies[15]
    var origin:=e.pos
    g.player=Vector2(-1,-24)
    g.phase=g.Phase.RUNNING
    for other in g.enemies:
        if other!=e:other.hp=0
    ticks(180)
    check(e.pos.distance_to(origin)>.7 and not e.spotted and e.memory<=0,"unalerted street patrol")
    g.noise(25)
    check(e.stroll_time==0.0 and e.seen==g.player and e.memory>0,"noise interrupts patrol")
    s.queue_free()
    for i in 4:await process_frame
    print("EXPEDITION ",checks," checks, ",errors," failures")
    quit(1 if errors else 0)
