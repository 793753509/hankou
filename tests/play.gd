extends SceneTree
## Second-stage recordings drive the same input path as two thumbs.
var stage
var game
var checks:=0
var failures:=0
var route:=""
var demo:=false

func _initialize() -> void:
    call_deferred("run")

func check(ok:bool,note:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        print("FAIL ",route," ",note," at ",game.player," floor ",game.level," hp ",game.pack.hp," act ",game.action()," lead ",game.lead.pos," z ",game.lead.z," t=",game.elapsed)

func finger(i:int,p:Vector2,down:bool) -> void:
    var event:=InputEventScreenTouch.new()
    event.index=i
    event.position=p
    event.pressed=down
    root.push_input(event,true)

func tap(p:Vector2) -> void:
    finger(1,p,true)
    finger(1,p,false)

func wait_frames(n:int) -> void:
    for i in n:await physics_frame

func move(p:Vector2) -> void:
    var ev:=InputEventScreenDrag.new()
    ev.index=0
    ev.position=stage.pad()+game.project(p-game.player).normalized()*70
    root.push_input(ev,true)

func walk(x:float,y:float) -> void:
    var dest:=Vector2(x,y)
    finger(0,stage.pad(),true)
    for n in 190:
        if game.player.distance_to(dest)<.08 or stage.ended():break
        move(dest)
        await physics_frame
    finger(0,stage.pad(),false)
    check(game.player.distance_to(dest)<.09,"walk to "+str(dest))

func interact(expected:String) -> void:
    check(game.action()==expected,"want "+expected)
    tap(stage.use_button())
    await physics_frame

func stairs() -> void:
    var z:int=game.level
    finger(0,stage.pad(),true)
    move(game.STAIRS)
    for n in 50:
        if game.on_stairs:break
        await physics_frame
    finger(0,stage.pad(),false)
    await wait_frames(40)
    check(game.level!=z,"stair flight")

func enter() -> void:
    await walk(3.04,7.15)
    await walk(3.05,5.18)
    await interact("关门")
    check(not game.opened[0],"close behind")
    await walk(3.18,2.55)

func leave() -> void:
    await walk(3.38,1.77)
    await walk(6,1.73)
    await walk(6,.82)
    await interact("开门")
    await walk(6,-.86)
    await interact("关门")
    await walk(6,-3.16)
    check(game.used_back and game.pack.hp>0 and game.phase==game.Phase.RUNNING,"escape via alley and keep playing")

func start(label_:String) -> void:
    route=label_
    if game.elapsed>0:
        tap(stage.pause_button())
        tap(stage.screen*.5+Vector2(0,148))
    check(game.player==Vector2(4,8.16) and game.pack.bag.is_empty() and game.enemies.size()==7+game.map.get("patrols",[]).size(),"same fresh start")
    await wait_frames(56 if demo else 4)
    print("BEGIN ",route," ",Engine.get_physics_frames())

func melee() -> void:
    await start("melee")
    await walk(1.45,7.45)
    await interact("拾取")
    check(game.pack.current()=="bar","bar auto equipped")
    for n in 190:
        if game.closest(1.24)!=null:break
        await physics_frame
    tap(stage.push_button())
    await wait_frames(11)
    check(game.lead.hurt>0 and game.lead.hp==90,"shove")
    finger(2,stage.attack_button(),true)
    await walk(2.85,7.64)
    for n in 210:
        if game.lead.hp==0:break
        await physics_frame
    finger(2,stage.attack_button(),false)
    check(game.lead.hp==0 and game.opened[0] and game.pack.bag.size()==1,"melee while backing away")
    await wait_frames(40)
    await enter()
    await leave()
    print("MELEE health=",game.pack.hp," bag=",game.pack.bag," hp_target=",game.lead.hp)
    await wait_frames(50)

func ranged() -> void:
    await start("pistol")
    await enter()
    await stairs()
    await walk(3.67,2.92)
    await walk(6.62,3.5)
    await walk(6.91,3.96)
    await interact("拾取")
    await wait_frames(25)
    await interact("拾取")
    check(game.pack.bag.size()==2 and game.pack.ammo()==4,"found gun and rounds")
    tap(stage.bag_button())
    check(stage.inventory,"bag")
    await wait_frames(48)
    tap(stage.slot(0).get_center())
    tap(stage.screen*.5+Vector2(182,166))
    check(game.pack.current()=="gun" and not stage.inventory,"equip gun")
    await walk(6.57,3.06)
    await walk(3.35,2.92)
    await walk(2.63,1.69)
    await stairs()
    await walk(3.19,2.3)
    var listener=game.enemies[1]
    var start_pos:Vector2=listener.pos
    check(not listener.spotted and listener.memory<=0,"unseen listener")
    tap(stage.attack_button())
    await wait_frames(26)
    check(game.pack.ammo()==3 and listener.memory>0 and listener.pos.distance_to(start_pos)>.48,"one shot brings listener")
    print("SHOT rounds=4->",game.pack.ammo()," listener=",start_pos," -> ",listener.pos," alert=",listener.memory)
    await leave()
    check(listener.pos.distance_to(start_pos)>3,"street pursuit")
    await wait_frames(54)

func peaceful() -> void:
    await start("food")
    await enter()
    await walk(3.44,1.72)
    await interact("拾取")
    check(game.pack.bag.size()==1,"find food")
    await leave()
    check(game.lead.hp==90 and game.pack.hp==100,"no fight, no bites")
    var before:float=game.pack.food
    tap(stage.bag_button())
    await wait_frames(44)
    tap(stage.screen*.5+Vector2(182,166))
    check(game.pack.food>before and game.pack.bag.is_empty(),"use food")
    tap(stage.map_button())
    check(stage.mapping and stage.inventory,"map")
    await wait_frames(54)
    tap(Vector2(stage.screen.x-stage.inset.x-46,stage.inset.y+24))
    print("FOOD ",before," -> ",game.pack.food)
    await wait_frames(12)

func flight(n:int,up:bool) -> void:
    var point:Vector2=game.plan.stair(4,n)
    await walk(point.x+(.64 if game.level==3 else .83),point.y)
    var z:int=game.level
    finger(0,stage.pad(),true)
    move(point)
    for j in 24:
        if game.on_stairs:break
        await physics_frame
    finger(0,stage.pad(),false)
    await wait_frames(56 if demo else 40)
    check(game.level==z+(1 if up else -1),"flight "+str(n))

func tower() -> void:
    await start("shops")
    await walk(1.48,7.43)
    await interact("拾取")
    await walk(3.91,8.17)
    await walk(11.26,8.15)
    finger(2,stage.attack_button(),true)
    await walk(17.9,8.11)
    await walk(21.45,8.07)
    await walk(21.45,6.22)
    finger(2,stage.attack_button(),false)
    await interact("关门")
    await walk(21.28,3.43)
    check(game.plan.at(game.player)==4,"enter department store")
    await walk(21.23,1.16)
    await flight(0,true)
    finger(2,stage.attack_button(),true)
    await walk(19.77,1.71)
    for n in 143:
        if game.enemies[6].hp==0:break
        await physics_frame
    finger(2,stage.attack_button(),false)
    check(game.enemies[6].hp==0,"clear tailor shop")
    await flight(1,true)
    await walk(20.04,2.49)
    await flight(2,true)
    await walk(19.53,1.71)
    await walk(21.33,2.72)
    await wait_frames(87 if demo else 7)
    check(game.level==3 and game.plan.at(game.player)==4,"piano room")
    await walk(19.5,1.76)
    await flight(2,false)
    await flight(1,false)
    await flight(0,false)
    await walk(20.8,.98)
    await walk(23.55,.79)
    await walk(23.55,-.23)
    await interact("开门")
    await walk(23.55,-2.15)
    check(game.plan.at(game.player)==-1 and game.level==0 and not stage.ended(),"returned to street")
    print("TOUR street to piano room and back, hp=",game.pack.hp," time=",game.elapsed)
    await wait_frames(56)

func run() -> void:
    demo="--demo" in OS.get_cmdline_user_args()
    stage=load("res://street.tscn").instantiate()
    root.add_child(stage)
    game=stage.chase
    await physics_frame
    if not "--tour" in OS.get_cmdline_user_args():
        await melee()
        await ranged()
        await peaceful()
    if not demo or "--tour" in OS.get_cmdline_user_args():await tower()
    print("STREET ",checks," checks, ",failures," failures")
    stage.queue_free()
    for i in 10:await process_frame
    quit(1 if failures else 0)
