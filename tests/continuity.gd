extends SceneTree
## Cross the former joins using the actual tyre, body, nav and save systems.
const Simulation=preload("res://chase.gd")
const Itinerary=preload("res://itinerary.gd")
var failed:=0
var checked:=0

func check(ok:bool,what:String) -> void:
    checked+=1
    if not ok:
        print("FAIL seam ",what)
        failed+=1

func crossing(g:Simulation,guide:Itinerary,start:Vector2,finish:Vector2) -> void:
    var f:=g.fleet
    var car:=f.vehicles[0]
    var axis:=start.direction_to(finish)
    var length:=finish.distance_to(start)
    var n:=ceili(length/.09)
    f.driver=car
    car.place(start,axis)
    g.player=start
    f.elevated=false
    f.index_vehicles()
    for step in range(1,n+1):
        var p:=start.lerp(finish,float(step)/n)
        if not f.paved(p) or not f.sweep(g,p,axis):break
    check(car.pos.distance_to(finish)<.001,"car stopped at "+str(car.pos)+" toward "+str(finish))
    guide.route(start,false,finish,false)
    check(not guide.path.is_empty() and guide.distance<length+7,"continuous surface route "+str(start))

func run() -> bool:
    var g:=Simulation.new()
    var guide:=Itinerary.new()
    for enemy in g.enemies:enemy.hp=0
    crossing(g,guide,Vector2(-58,10.2),Vector2(-32,10.2))
    crossing(g,guide,Vector2(-58,10.2),Vector2(120,10.2))
    crossing(g,guide,Vector2(14.5,-65),Vector2(14.5,-32))
    crossing(g,guide,Vector2(-34.5,37),Vector2(-34.5,83))
    crossing(g,guide,Vector2(49,10.2),Vector2(81,10.2))
    crossing(g,guide,Vector2(30,-61),Vector2(30,-32))
    crossing(g,guide,Vector2(59.71,33),Vector2(59.71,65))
    for lane in g.plan.land.data.roads:
        var clear:=true
        for p in lane.points:
            if g.plan.at(Vector2(p[0],p[1]))>=0:clear=false
        check(clear,lane.name+" centreline outside all buildings")
    var cells:={}
    for tile in g.plan.land.data.ground:
        var origin:=Vector2i(tile[1],tile[2])
        var texture=load("res://art/"+tile[0]+".png")
        check(texture.get_size()==Vector2(tile[3],tile[4]) and not cells.has(origin),tile[0]+" native resolution")
        cells[origin]=true
    # This independent v5 save was recorded upstairs in the old signal tower.
    var test_path:=OS.get_environment("TEST_SAVE")
    var path:=test_path.get_base_dir().get_base_dir().path_join("tests/fixtures/v5.save")
    g.checkpoint=test_path+".city"
    var file:=FileAccess.open(g.checkpoint,FileAccess.WRITE)
    file.store_buffer(FileAccess.get_file_as_bytes(path))
    file.close()
    check(g.resume_game() and g.journal.migrated,"read former city")
    check(g.fleet.vehicles[15].pos.is_equal_approx(Vector2(-44.3,12.88)),"unmoved street car now at curb")
    check(g.plan.at(g.player)==22 and g.level==2 and g.walkable(g.player,2),"signal station upstairs")
    check(g.player.is_equal_approx(g.plan.stair(22,1)+Vector2(.75,0)),"same landing")
    check(g.homes.claimed.get(22)==g.plan.doors[44]-Vector2.DOWN and g.opened[44],"claimed house and door")
    check(g.pack.containers["drop/28"][0].get_center().is_equal_approx(g.player),"dropped bag")
    check(g.pack.containers.size()==383 and g.opened.size()==300,"new fixtures and doors")
    for car in g.fleet.vehicles:check(g.fleet.fits(g.plan,car),"parked car "+str(car.id))
    var current:=g.player
    g.save_game()
    check(g.resume_game() and not g.journal.migrated and g.player==current,"translate once only")
    # Restore an old occupied vehicle safely, even if its old lot became a shop.
    var old:Dictionary=g.journal.read_record(path)
    var parked:=Vector2(24,10.2)
    old.world.fleet.parked[0]=true
    old.world.fleet.states[0][1]=parked
    old.world.fleet.driver=1
    old.world.fleet.states[1][1]=Vector2(20,61)
    old.actors[g.pack.PLAYER].pos=Vector2(20,61)
    old.actors[g.pack.PLAYER].level=0
    g.reset()
    var state:=g.journal.extend_five(g,old)
    g.journal.migrated=true
    check(g.journal.valid(g,state) and g.journal.apply(g,state),"occupied vehicle recovery")
    check(g.fleet.driver!=null and g.fleet.driver.id==1 and g.player==g.fleet.driver.pos and g.plan.at(g.player)==-1,"driver follows cleared vehicle")
    check(g.fleet.vehicles[0].pos==parked,"custom parking retained")
    return true

func _initialize() -> void:
    if run()!=true:failed+=1
    print("CONTINUITY ",checked," checks, ",failed," failures")
    quit(1 if failed else 0)
