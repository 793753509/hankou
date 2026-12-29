extends Node
## Device probes feed the MAIN viewport at physics boundaries. The player still
## goes through touch(), the normal stick, collision, pursuit and scene camera.
var stage
var g
var mode:=""
var folder:=""
var route:="startup"
var checks:=0
var failures:=0
var control_events:=0
var route_failed:=false
var stayed_visible:=true
var hunter_up:=false
var hunter_down:=false
var hunter_seen:=false
var last_hunter:=Vector2.ZERO
var last_z:=0
var worst_jump:=0.0
var watch_hunter:=false

# Implemented by the recorder. This base also works in a headless test.
func event(_kind:String,_details:Dictionary={}) -> void:
    pass

func check(ok:bool,what:String,detail:Dictionary={}) -> bool:
    checks+=1
    if not ok:
        failures+=1
        route_failed=true
        print("FIELD FAIL ",route," ",what," pos ",g.player," floor ",g.level," ",g.action())
    detail["what"]=what
    detail["ok"]=ok
    event("check",detail)
    return ok

func finger(id:int,p:Vector2,down:bool) -> void:
    var e:=InputEventScreenTouch.new()
    e.index=id
    e.position=p
    e.pressed=down
    stage.get_viewport().push_input(e,true)
    control_events+=1

func tap(p:Vector2) -> void:
    finger(1,p,true)
    finger(1,p,false)
    event("tap",{"touch_x":p.x,"touch_y":p.y})

func aim(dest:Vector2,radius:=70.0) -> void:
    var e:=InputEventScreenDrag.new()
    e.index=0
    e.position=stage.pad()+g.project(dest-g.player).normalized()*radius
    stage.get_viewport().push_input(e,true)
    control_events+=1

func tick() -> void:
    await get_tree().physics_frame
    if tracking:track_districts()
    if watch_hunter:
        hunter_seen=hunter_seen or bool(g.lead.spotted)
        hunter_up=hunter_up or g.lead.z==1
        hunter_down=hunter_down or (hunter_up and g.lead.z==0)
        stayed_visible=stayed_visible and g.walkable(g.lead.pos,g.lead.z)
        if last_z==g.lead.z:worst_jump=maxf(worst_jump,last_hunter.distance_to(g.lead.pos))
        last_hunter=g.lead.pos
        last_z=g.lead.z

func wait_steps(n:int) -> void:
    for i in n:await tick()

# Street routes use the same push button and stick as a player. Aim for an
# open shoulder before contact, keeping the actual waypoint unchanged.
func street_aim(dest:Vector2) -> Vector2:
    var here:Vector2=g.player
    var dir:=here.direction_to(dest)
    var threat=null
    var gap:=minf(1.18,here.distance_to(dest)+.53)
    for e in g.enemies:
        if e.hp<=0 or e.z!=g.level or e.climbing>0:continue
        var offset:Vector2=e.pos-here
        if offset.length_squared()>gap*gap or dir.dot(offset)<0 or absf(offset.cross(dir))>.62:continue
        if not g.plan.clear(here,e.pos,g.level,g.opened):continue
        threat=e
        gap=offset.length()
    if threat==null:return dest
    if g.attack_cd<=0 and g.pack.stamina>=8 and threat.hurt<=0:
        tap(stage.push_button())
    var best:=dest
    var score:=.01
    for turn:float in [.72,-.72,1.34,-1.34]:
        var direction:=dir.rotated(turn)
        var shift:Vector2=g.slide(here,direction*.65,g.level)-here
        var value:=dir.dot(shift)+shift.length()*.5+.58*shift.dot(threat.pos.direction_to(here))
        if value>score:
            best=here+direction
            score=value
    return best

func walk_to(dest:Vector2,hold:=false,collect:="") -> bool:
    if route_failed or stop_travel:return false
    var deaths:int=g.homes.deaths
    if stage.stick_id<0:finger(0,stage.pad(),true)
    var budget:=maxi(160,ceili(g.player.distance_to(dest)*42.0))
    # During the endurance run a real encirclement can last several seconds
    # until the next shove or a respawn. The overall test clock still runs.
    if endurance_active:budget+=60*15
    var frozen:=0
    for i in budget:
        if not collect.is_empty() and g.pack.nearby(g)==collect:
            finger(0,stage.pad(),false)
            return check(g.action()=="拾取","within reach of the dropped bag")
        if g.player.distance_to(dest)<.07 or stage.ended():break
        if stage.stick_id<0 and not stage.inactive:finger(0,stage.pad(),true)
        var at:Vector2=g.player
        var rest:bool=tracking and g.pack.stamina<48 and g.closest(3.8)==null
        aim(street_aim(dest) if tracking else dest,48.0 if rest else 70.0)
        await tick()
        if stop_travel:return false
        if endurance_active and g.homes.deaths>deaths:
            event("respawn",{"deaths":g.homes.deaths})
            caught=true
            finger(0,stage.pad(),false)
            return false
        frozen=frozen+1 if at.distance_to(g.player)<.001 else 0
        if frozen>50 and (not endurance_active or g.closest(1.5)==null):break
    if not hold:finger(0,stage.pad(),false)
    if g.trial and g.phase==g.Phase.ESCAPED:return true
    return check(g.player.distance_to(dest)<.08,"reach",{"target":str(dest)})

func walk(x:float,y:float,hold:=false) -> bool:
    return await walk_to(Vector2(x,y),hold)

func use(action:String) -> bool:
    if g.interaction_cd>0 and stage.stick_id==0:aim(g.player)
    for i in 32:
        if g.interaction_cd<=0:break
        await tick()
    if route_failed or not check(g.action()==action,"interaction "+action,{"actual":g.action()}):return false
    tap(stage.use_button())
    await tick()
    return true

func fresh(label_:String,trial:=false) -> void:
    tracking=false
    if g.plan.road.has_area():g.plan.clear_road()
    route=label_
    route_failed=false
    watch_hunter=false
    # Every case is an independent new game in the isolated field slot.
    g.checkpoint=folder+"temporary.save"
    g.trial=trial
    stage.retry(false)
    event("new_game",{"trial":trial,"enemies":g.enemies.size()})
    check(g.enemies.size()==(1 if trial else 7+g.map.get("patrols",[]).size()),"enemy census")
    await wait_steps(8)

func stairs(hold:=false) -> void:
    if route_failed:return
    var z:int=g.level
    if stage.stick_id<0:finger(0,stage.pad(),true)
    aim(g.STAIRS)
    for i in 54:
        await tick()
        if g.on_stairs or stage.ended():break
    check(g.on_stairs and g.action()=="" and stage.stick_id==0,"automatic stairs")
    if hold:aim(g.player)
    else:finger(0,stage.pad(),false)
    await wait_steps(36)
    check(g.level!=z and g.visited and not g.on_stairs,"stair landing")

func back_door(hold:=false) -> void:
    await walk(6,.82,hold)
    if not await use("开门"):return
    check(g.opened[1],"rear opens")
    await walk(6,-.82,hold)
    if not await use("关门"):return
    check(not g.opened[1],"rear closes")
    await walk(6,-3.16,hold)
    check(g.used_back,"rear crossed")

func escape(label_:String,up:bool,window:bool) -> void:
    await fresh(label_,true)
    watch_hunter=true
    last_z=g.lead.z
    last_hunter=g.lead.pos
    hunter_up=false
    hunter_down=false
    hunter_seen=false
    stayed_visible=true
    worst_jump=0
    await walk(3.02,7.15,true)
    await walk(3.03,5.19,true)
    check(g.crossed and hunter_seen,"hunter sees entry")
    if label_=="rear":
        await use("关门")
        aim(g.player)
        await wait_steps(155)
        check(g.lead.pounding==0 and not g.opened[0],"front door holds")
    if up:
        await walk(3.09,2.63,true)
        await stairs(true)
        await walk(3.56,1.69,true)
        aim(g.player)
        for i in 360:
            if hunter_up or stage.ended():break
            await tick()
        check(hunter_up,"pursuer climbs")
        await walk(4.17,2.9,true)
        await walk(3.15,3.42,true)
        await walk(1.96,2.88,true)
        await walk(2.54,1.78,true)
        await stairs(true)
    await walk(3.37,1.73,true)
    if window:
        await walk(7.35,1.7,true)
        await use("翻窗")
        aim(g.player)
        await wait_steps(24)
        check(g.vaulted and g.player.x>8.5,"window vault")
    else:
        await walk(6.03,1.74,true)
        await back_door(true)
    await walk(9.4,-3.16)
    await wait_steps(25)
    check(g.phase==g.Phase.ESCAPED,"escape")
    if up:check(hunter_down,"pursuer descends")
    check(stayed_visible and worst_jump<.041,"pursuit stays in bounds",{"max_step":worst_jump})
    watch_hunter=false
    event("escape",{"window":g.vaulted,"rear":g.used_back,"up":hunter_up,"down":hunter_down,"passed":not route_failed})

func trials() -> void:
    await escape("rear",false,false)
    await escape("window",false,true)
    await escape("stairs-rear",true,false)
    await escape("stairs-rear-repeat",true,false)

func enter() -> void:
    await walk(3.04,7.15)
    await walk(3.05,5.18)
    await use("关门")
    check(not g.opened[0],"close behind")
    await walk(3.18,2.55)

func leave() -> void:
    await walk(3.38,1.77)
    await walk(6,1.73)
    await back_door()
    check(g.pack.hp>0 and g.phase==g.Phase.RUNNING,"exploration continues")

func melee() -> void:
    await fresh("melee")
    await walk(1.45,7.45)
    if not await use("拾取"):return
    check(g.pack.current()=="bar","iron bar auto equip")
    for i in 190:
        if g.closest(1.24)!=null:break
        await tick()
    tap(stage.push_button())
    await wait_steps(6)
    check(g.lead.hurt>0 and g.lead.hp==90,"push")
    finger(2,stage.attack_button(),true)
    await walk(2.85,7.64)
    for i in 210:
        if g.lead.hp==0:break
        await tick()
    finger(2,stage.attack_button(),false)
    check(g.lead.hp==0 and g.opened[0] and g.pack.bag.size()==1,"backward melee")
    await wait_steps(18)
    await enter()
    await leave()

func shot() -> void:
    await fresh("pistol")
    await enter()
    await stairs()
    await walk(3.67,2.92)
    await walk(6.62,3.5)
    await walk(6.91,3.96)
    if not await use("拾取"):return
    await wait_steps(25)
    if not await use("拾取"):return
    check(g.pack.bag.size()==2 and g.pack.ammo()==4,"collect gun and ammo")
    tap(stage.bag_button())
    await wait_steps(26)
    tap(stage.slot(0).get_center())
    tap(stage.screen*.5+Vector2(182,166))
    check(g.pack.current()=="gun" and not stage.inventory,"equip")
    await walk(6.57,3.06)
    await walk(3.35,2.92)
    await walk(2.63,1.69)
    await stairs()
    await walk(3.19,2.3)
    var listener=g.enemies[1]
    var before:Vector2=listener.pos
    check(not listener.spotted and listener.memory<=0,"listener outside sight")
    tap(stage.attack_button())
    await wait_steps(26)
    check(g.pack.ammo()==3 and listener.memory>0 and listener.pos.distance_to(before)>.48,"shot heard",{"before":str(before),"after":str(listener.pos),"remaining":g.pack.ammo()})
    await leave()
    check(listener.pos.distance_to(before)>3,"listener approaches")

func food() -> void:
    await fresh("food")
    await enter()
    await walk(3.44,1.72)
    if not await use("拾取"):return
    check(g.pack.bag.size()==1,"meal found")
    await leave()
    check(g.lead.hp==90 and g.pack.hp==100,"unhurt without a fight")
    var before:float=g.pack.food
    tap(stage.bag_button())
    await wait_steps(25)
    tap(stage.screen*.5+Vector2(182,166))
    check(g.pack.food>before and g.pack.bag.is_empty(),"meal eaten",{"before":before,"after":g.pack.food})
    tap(stage.map_button())
    check(stage.mapping and stage.inventory,"map")
    await wait_steps(32)
    tap(stage.screen*.5)
    check(not stage.inventory,"back to street")

# Planner for the test driver's thumb only. Never edit the game's nav grid
# to choose a shortcut. Keep a little extra margin at parked vehicles.
var street_grid:AStarGrid2D
var barrier:=Rect2()
var tracking:=false
var enemy_zones:={}
var last_zone:=-1
var crossings:=0
var districts:={}
var visited_areas:={}

func track_districts() -> void:
    var zone:int=g.guide.zone(g.player)
    if zone!=last_zone:
        districts[zone]=true
        visited_areas[zone]=true
        event("district",{"zone":zone,"source":last_zone,"blocked":g.plan.road.has_area()})
        last_zone=zone
    for i in g.enemies.size():
        var e=g.enemies[i]
        var at:int=g.guide.zone(e.pos)
        if enemy_zones.has(i) and enemy_zones[i]!=at and e.hp>0 and e.memory>0:
            crossings+=1
            event("pursuit",{"actor":i,"position":str(e.pos),"from":enemy_zones[i],"to":at,"memory":e.memory})
        enemy_zones[i]=at

func street_graph() -> AStarGrid2D:
    var plan=g.plan
    if street_grid and barrier==plan.road:return street_grid
    barrier=plan.road
    var graph:=AStarGrid2D.new()
    graph.region=plan.routes[0].region
    graph.cell_size=plan.routes[0].cell_size
    graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    graph.update()
    graph.fill_solid_region(graph.region,true)
    graph.fill_solid_region(plan.cells(plan.block.grow(-.5)),false)
    for r:Rect2 in plan.solids[0]:graph.fill_solid_region(plan.cells(r.grow(.11)),true)
    for r:Rect2 in plan.lots:graph.fill_solid_region(plan.cells(r.grow(.65)),true)
    if barrier.has_area():graph.fill_solid_region(plan.cells(barrier.grow(.5)),true)
    street_grid=graph
    return graph

func street_cell(grid:AStarGrid2D,p:Vector2) -> Vector2i:
    var c:=Vector2i((p/grid.cell_size).round())
    var best:=c
    var gap:=INF
    for i in range(-3,4):
        for j in range(-3,4):
            var trial:=c+Vector2i(i,j)
            if not grid.is_in_boundsv(trial) or grid.is_point_solid(trial):continue
            var d:float=(Vector2(trial)*grid.cell_size).distance_squared_to(p)
            if d<gap:gap=d;best=trial
    return best

func outside(target:Vector2) -> bool:
    if route_failed:return false
    var grid:=street_graph()
    var points:=grid.get_point_path(street_cell(grid,g.player),street_cell(grid,target))
    if not check(not points.is_empty(),"street path",{"to":str(target),"nodes":points.size()}):return false
    for i in range(1,points.size()-1):
        if (points[i]-points[i-1])!=(points[i+1]-points[i]):
            if not await walk_to(points[i],true):return false
    if not await walk_to(points[-1],true):return false
    if g.walkable(target,0):return await walk_to(target)
    finger(0,stage.pad(),false)
    return check(g.player.distance_to(target)<.85,"arrive near landmark")

func house_panel(key:String) -> bool:
    if route_failed:return false
    tap(stage.home_button())
    if not check(stage.inventory,"open shelter menu"):return false
    await wait_steps(18)
    tap(stage.home_action(key))
    var ok:bool=stage.inventory==(key in ["move","storage"])
    event("home_action",{"command":key,"message":g.message})
    return check(ok,"shelter command "+key)

func found_home(lot:int) -> bool:
    if not await house_panel("claim"):return false
    return check(g.homes.claimed.has(lot),"claim "+str(lot),{"sites":str(g.homes.claimed.keys()),"rank":g.homes.rank})

func through(index:int,into:bool,shut:=true) -> bool:
    if route_failed:return false
    var entry:Vector2=g.plan.doors[index]
    var dir:=Vector2.UP if index%2==0 else Vector2.DOWN
    if not into:dir=-dir
    if not await walk_to(entry-dir*.84):return false
    if not g.opened[index]:
        if not await use("开门"):return false
    if not await walk_to(entry+dir*.91):return false
    if shut and not g.broken[index] and g.opened[index]:
        if not await use("关门"):return false
        if not check(not g.opened[index],"door closed "+str(index)):return false
    return check(g.plan.at(g.player)==((index>>1) if into else -1),"door crossed "+str(index))

func start_court(label_:String,health:float) -> bool:
    await fresh(label_)
    if not check(g.map.addresses.size()>14 and g.map.addresses[9].id=="court" and g.map.addresses[14].id=="ferry","landmarks present"):return false
    var pos:=Vector2(-40,8.2)
    if not check(g.walkable(pos,0),"court staging point"):return false
    g.player=pos
    g.pack.hp=health
    stage.camera=g.project(pos)+Vector2(0,-36)
    event("fixture",{"reason":"old quarter start","enemies":g.enemies.size(),"health":health})
    if g.guide.enabled:tap(stage.guide_button())
    if not check(not g.guide.enabled,"guide disabled"):return false
    await wait_steps(24)
    if label_=="first-night":tap(stage.hush_button())
    if not await through(18,true):return false
    if stage.quiet:tap(stage.hush_button())
    return await found_home(9)

func city() -> void:
    if not await start_court("main-street",100):return
    tracking=true
    districts.clear()
    crossings=0
    last_zone=-1
    enemy_zones.clear()
    if not await through(18,false):return
    await outside(Vector2(-20,10.25))
    await outside(Vector2(1.45,7.45))
    if not await use("拾取"):return
    await wait_steps(24)
    if not await use("拾取"):return
    if not check(g.pack.bag.size()==2 and g.pack.kind(g.pack.bag[1])=="water","supply collected"):return
    var inventory:Array=g.pack.bag.duplicate()
    if not await outside(Vector2(29.5,10.25)):return
    if not await outside(Vector2(53,8.2)):return
    if not await through(28,true):return
    if not await found_home(14):return
    route="alley"
    g.plan.block_road(Rect2(30.0,5,1,10))
    event("fixture",{"reason":"main road blocked","barrier":str(g.plan.road)})
    if not await through(28,false):return
    await outside(Vector2(46,-3.25))
    await outside(Vector2(4,-3.1))
    await outside(Vector2(-37.95,-1.25))
    if not await through(19,true):return
    check(g.homes.claimed.has_all([9,14]) and inventory==g.pack.bag,"return with supplies")
    check(districts.size()==3 and g.homes.deaths==0,"three districts without respawn")
    check(not g.guide.enabled,"no guidance needed")
    route="reverse"
    if not await through(19,false):return
    await outside(Vector2(4,-3.1))
    await outside(Vector2(55,-1.25))
    if not await through(29,true):return
    g.plan.clear_road()
    event("fixture",{"reason":"main road reopened"})
    if not await through(29,false):return
    await outside(Vector2(46,10.25))
    await outside(Vector2(3.5,8.5))
    await outside(Vector2(-40,8.2))
    if not await through(18,true):return
    check(g.homes.claimed.has_all([9,14]) and inventory==g.pack.bag,"reverse circuit retained world")
    var killed:=0
    for e in g.enemies:
        if e.hp<=0:killed+=1
    check(killed==0 and g.homes.deaths==0,"circuit without kills or death",{"kills":killed,"deaths":g.homes.deaths})
    check(crossings>0,"continuous district pursuit",{"crossings":crossings})
    tracking=false

const WATER:="noodle05:0"
func water_status() -> Dictionary:
    var owners:Array=[]
    for key in g.pack.containers:
        var c:Array=g.pack.containers[key]
        for uid in c[2]:
            if uid==WATER:owners.append([key,c[1]+1,str(c[0].get_center())])
    if WATER in g.pack.bag:owners.append(["player",g.level+1,str(g.player)])
    return {"uid":WATER,"owner":owners,"rank":g.homes.rank,"deaths":g.homes.deaths,
        "sites":str(g.homes.claimed.keys()),"broken":g.broken.slice(0,2),"day":g.homes.day,
        "stock":g.pack.containers.noodle05[2].size(),"last_bag":g.homes.last_bag}

func bag_above() -> bool:
    var s:=water_status()
    return check(s.owner.size()==1 and s.owner[0][0]==s.last_bag and s.owner[0][1]==2 and s.stock==0 and g.pack.bag.is_empty(),"only one water, inside second-floor bag",s)

func change_home() -> void:
    await walk(7.25,1.92)
    if not await house_panel("fortify"):return
    check(g.homes.window_strong.has(0),"window strengthened")
    await walk(5.6,2.18)
    if not await house_panel("move"):return
    tap(stage.refuge.arrow(stage,3))
    await wait_steps(22)
    tap(stage.screen*.5)
    check(g.homes.moved.has("noodle03"),"moved cabinet",{"state":g.message})
    await walk(3.44,1.72)
    if not await use("拾取"):return
    if not check(g.pack.bag.size()==1,"meal for storage"):return
    var meal:String=g.pack.bag[0]
    if not await house_panel("storage"):return
    tap(stage.refuge.stack_cell(stage,0,0).get_center())
    await wait_steps(17)
    var index:int=g.homes.stock(g).find(meal)
    if not check(index>=0 and g.pack.bag.is_empty(),"deposit meal",{"uid":meal}):return
    tap(stage.refuge.stack_cell(stage,1,index).get_center())
    await wait_steps(17)
    tap(stage.screen*.5+Vector2(398,-200))
    check(g.pack.bag==[meal] and not meal in g.homes.stock(g),"withdraw same meal")
    tap(stage.bag_button())
    await wait_steps(14)
    tap(stage.screen*.5+Vector2(182,166))
    check(g.pack.bag.is_empty(),"use retrieved meal")

func travel_from_court() -> bool:
    if not await through(18,false):return false
    if not await outside(Vector2(-35,-3.25)):return false
    if not await outside(Vector2(6,-1.2)):return false
    return await through(1,true)

func to_water() -> bool:
    if not await walk(6,1.73):return false
    if not await walk(3.18,2.55):return false
    await stairs()
    if not await walk(3.29,2.80):return false
    return await walk_to(Vector2(2.06,3.47),false,g.homes.last_bag if mode=="resume" else "")

func home() -> void:
    if not await start_court("first-night",40):return
    tracking=true
    var dawn:int=g.homes.day+1
    if not await house_panel("sleep"):return
    check(g.homes.sleeping,"sleep started")
    for n in 225:
        if not g.homes.sleeping:break
        await tick()
    if not check(g.homes.day==dawn and g.pack.hp>40 and not g.homes.sleeping,"dawn and health",{"time":g.homes.clock(),"day":g.homes.day}):return
    route="furnish"
    if not await travel_from_court():return
    if not await found_home(0):return
    await change_home()
    if route_failed:return
    route="second-floor"
    if not await to_water():return
    if not await use("拾取"):return
    check(g.pack.bag==[WATER],"last water collected",water_status())
    var rank:int=g.homes.rank
    for i in 930:
        if g.homes.deaths>0:break
        await tick()
    if not check(g.homes.deaths==1 and g.homes.last_spawn==9 and g.plan.at(g.player)==9,"skip occupied home",water_status()):return
    check(g.homes.rank==rank and g.homes.claimed.has_all([0,9]),"progress retained")
    await wait_steps(65)
    if not bag_above():return
    g.checkpoint=folder+"after.save"
    g.save_game()
    check(FileAccess.file_exists(g.checkpoint),"isolated relaunch checkpoint",{"generation":g.journal.generation})
    tracking=false

func recover_bag() -> void:
    route="reload"
    g.checkpoint=folder+"after.save"
    if not check(g.resume_game(),"load after restart"):return
    stage.reset_actors()
    stage.camera=g.project(g.player)+Vector2(0,-32)
    g.checkpoint=folder+"restored.save"
    check(g.homes.claimed.has_all([0,9]) and g.plan.at(g.player)==9,"same two homes and survivor",water_status())
    check(g.homes.window_strong.has(0) and g.homes.moved.has("noodle03"),"layout survives restart")
    if not bag_above():return
    await wait_steps(60)
    route="recover"
    tracking=true
    if not await travel_from_court():return
    if not await to_water():return
    if not await use("拾取"):return
    var s:=water_status()
    check(s.owner.size()==1 and s.owner[0][0]=="player" and s.stock==0 and g.homes.deaths==1,"recovered once",s)
    await wait_steps(26)
    check(g.action()!="拾取","no duplicate pickup")
    g.save_game()
    await wait_steps(32)

func upgrade() -> void:
    route="upgrade"
    g.checkpoint=folder+"upgrade.save"
    var old:Variant=g.journal.read_record(g.checkpoint)
    if not check(old is Array and old.size()==13 and old[0]==2,"legacy fixture"):return
    if not check(g.resume_game() and g.journal.migrated,"migration"):return
    stage.reset_actors()
    g.checkpoint=folder+"converted.save"
    check(g.player==old[1] and g.level==old[2] and g.pack.bag==old[4][2],"old position and bag")
    check(g.opened.slice(0,18)==old[5] and g.broken.slice(0,18)==old[6],"old doors")
    var same:=true
    for id in old[4][1]:
        if not g.pack.containers.has(id) or g.pack.containers[id][2]!=old[4][1][id][2]:same=false
    check(same,"old stocks",{"containers":old[4][1].size()})
    g.save_game()
    check(g.resume_game() and not g.journal.migrated and g.pack.bag==old[4][2],"reload current schema")
    stage.reset_actors()

# One uninterrupted sandbox session. Start by retrieving a pistol, shoot on
# the ground floor and get out. Then alternate both sides of two shelters.
# A normal death invalidates the current walking target, not the whole session.
var endurance_active:=false
var stop_travel:=false
var caught:=false
var leg_count:=0

func journey(lot:int,front:bool) -> bool:
    route=("main" if front else "alley")+"-"+str(lot)
    var start:int=g.plan.at(g.player)
    var current:=start
    var index:=lot*2+(0 if front else 1)
    if current>=0:
        var side:=current*2
        if g.player.distance_to(g.plan.doors[side+1])<g.player.distance_to(g.plan.doors[side]):side+=1
        if not await through(side,false,false):return false
    if front:
        if not await outside(Vector2(3.5,8.5)):return false
    else:
        if not await outside(Vector2(4,-3.1)):return false
    var goal:Vector2=g.plan.doors[index]+Vector2(0,1.25 if front else -1.25)
    if not await outside(goal):return false
    if not await through(index,true,false):return false
    leg_count+=1
    event("arrival",{"leg":leg_count,"actor_deaths":g.homes.deaths,"day":g.homes.day,
        "stamina":g.pack.stamina,"food":g.pack.food})
    if not g.homes.claimed.has(lot) and g.homes.occupied(g,lot)<0:
        if not await found_home(lot):return false
    if leg_count%3==1:
        tap(stage.map_button())
        await wait_steps(32)
        tap(stage.screen*.5)
    if (g.homes.hours>=18 or g.homes.hours<6) and leg_count%2==0 and g.homes.status(g,lot)=="安全" and g.pack.hp<90:
        if not await house_panel("sleep"):return false
        for i in 255:
            if not g.homes.sleeping:break
            await tick()
    return true

func endurance() -> void:
    await shot()
    tracking=true
    endurance_active=true
    var leg:=0
    var streak:=0
    while not stop_travel:
        caught=false
        route_failed=false
        var lot:=9 if leg%2==0 else 14
        if g.plan.at(g.player)==lot:
            leg+=1
            lot=9 if leg%2==0 else 14
        var passed:=await journey(lot,leg%4 in [1,2])
        if stop_travel:break
        if not passed and not caught:
            streak+=1
            if streak>=3:
                check(false,"navigation stalled")
                break
        else:streak=0
        finger(0,stage.pad(),false)
        await wait_steps(25)
        leg+=1
    finger(0,stage.pad(),false)
    endurance_active=false
    tracking=false
    check(visited_areas.size()==3 and leg_count>=8,"regular round trips",{"legs":leg_count,"areas":visited_areas.keys(),"deaths":g.homes.deaths})
    check(crossings>0,"pursuit across borders",{"times":crossings})
