extends SceneTree
## Compare actual navigation cells, not map texture dimensions. The original
## footprint still contains the same public streets and building footprints.
const Sim=preload("res://chase.gd")
const Plan=preload("res://district.gd")
const ORIGINAL=Rect2(-50,-19,112,47)
const LEGACY=["noodle","rice","garage","market","river","pharmacy","barber",
    "clock","home","court","grocer","school","attic","customs","ferry","fish","wharf"]
const DESTINATIONS=["opera/2/desk/1","signal/2/radio/1","post/0/mail/1","clinic/0/meds/1","yard/0/bench/1"]
var checks:=0
var failures:=0

func check(ok:bool,label:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        print("FAIL expansion ",label)

func linked(plan:Plan,a:Vector2,b:Vector2,z:=0) -> bool:
    var grid:=plan.routes[z]
    return not grid.get_point_path(plan.cell(a,z),plan.cell(b,z)).is_empty()

func accessible(g:Sim,key:String) -> bool:
    if not g.pack.containers.has(key):return false
    var chest:Array=g.pack.containers[key]
    if chest[2].is_empty():return false
    var lot:int=chest[3]
    var r:Rect2=chest[0]
    g.level=chest[1]
    var from:=g.plan.doors[lot*2]-Vector2.DOWN if g.level==0 else g.plan.stair(lot,g.level-1)+Vector2(.78,0)
    var cells:=g.plan.cells(r.grow(1))
    for y in range(cells.position.y,cells.end.y):
        for x in range(cells.position.x,cells.end.x):
            var at:=Vector2(x,y)/Plan.GRID
            if not g.walkable(at,g.level) or g.plan.at(at)!=lot:continue
            g.player=at
            if g.pack.nearby(g)==key and linked(g.plan,from,at,g.level):return true
    return false

func compare_area(plan:Plan) -> void:
    var old:=0
    var full:=0
    var grid:=plan.routes[0]
    var old_cells:=plan.cells(ORIGINAL.grow(-Plan.RAD))
    for y in range(grid.region.position.y,grid.region.end.y):
        for x in range(grid.region.position.x,grid.region.end.x):
            var cell:=Vector2i(x,y)
            if grid.is_point_solid(cell):continue
            full+=1
            if old_cells.has_point(cell):old+=1
    check(old>0 and full>=old*2,"double walkable area")
    print("NAV ",old," -> ",full," cells on floor 0, ratio=",snappedf(float(full)/maxi(old,1),.001))

func streets(plan:Plan) -> void:
    # Close every building. Walk through every side street without cutting
    # through a shop or passing through an area behind a locked door.
    var grid:=plan.routes[0]
    for lot in plan.lots:grid.fill_solid_region(plan.cells(lot),true)
    compare_area(plan)
    for i in range(17,Plan.Terrain.ORIGINAL):
        var front:=plan.doors[i*2]+Vector2.DOWN
        var back:=plan.doors[i*2+1]+Vector2.UP
        var street_y:=-24 if i<23 else 32
        check(linked(plan,Vector2(3,8.1),front),"front route "+str(i))
        check(linked(plan,front,back),"walk around "+str(i))
        check(linked(plan,back,Vector2(45,street_y)),"rear route "+str(i))
    for y in [-45,-24,32,53]:
        check(linked(plan,Vector2(-49,y),Vector2(61,y)),"cross-town street route y="+str(y))
    # Losing one of the two main streets must not separate any districts.
    for y in [-26.7,29.45]:
        grid.fill_solid_region(plan.cells(Rect2(-20,y,51,5.55)),true)
        var row:=-28 if y<0 else 36
        check(linked(plan,Vector2(-34,row),Vector2(47,row)),"bypass barricade at "+str(y))

func _initialize() -> void:
    var g:=Sim.new()
    var plan:=g.plan
    check(plan.block==Rect2(-273,-183,469,393),"world extent")
    check(plan.lots.size()==150 and plan.doors.size()==300,"150 buildings with two doors")
    check(g.enemies.size()==109,"25 core plus 84 outer patrols")
    for i in LEGACY.size():check(plan.data.addresses[i].id==LEGACY[i],"legacy ID "+LEGACY[i])
    for enemy in g.enemies:check(g.walkable(enemy.pos,enemy.z),"spawn "+str(enemy.pos))
    compare_area(plan)
    var floors:=0
    for i in Plan.Terrain.ORIGINAL:
        floors+=plan.count(i)
        if i<17:continue
        var label:String=plan.data.addresses[i].id
        for j in i:check(not plan.lots[j].intersects(plan.lots[i]),label+" occupies a separate lot")
        var window:=plan.windows[i]
        var inside:=window-Vector2(.84,0)
        var outside:=window+Vector2(.84,0)
        check(g.walkable(inside,0) and g.walkable(outside,0),label+" window clear")
        check(linked(plan,plan.doors[i*2]-Vector2.DOWN,inside),label+" indoor window path")
        check(linked(plan,outside,Vector2(3,8.1)),label+" outdoor window path")
        for z in plan.count(i):
            var entry:=plan.doors[i*2]-Vector2.DOWN if z==0 else plan.stair(i,z-1)+Vector2(.77,0)
            if z+1<plan.count(i):
                check(linked(plan,entry,plan.stair(i,z)+Vector2(.77,0),z),label+" stairs "+str(z))
            var stocked:=false
            for uid:String in g.pack.containers:
                var c:Array=g.pack.containers[uid]
                if c[3]==i and c[1]==z and accessible(g,uid):
                    stocked=true
                    break
            check(stocked,label+" loot on "+str(z))
    check(floors==59,"59 floors")
    for key in DESTINATIONS:check(accessible(g,key),"reachable task "+key)
    g.trial=true
    g.reset()
    check(g.enemies.size()==1 and g.player==Vector2(4,8.16),"trial start")
    streets(plan)
    print("EXPANSION ",checks," checks, ",failures," failures, floors=",floors)
    quit(1 if failures else 0)
