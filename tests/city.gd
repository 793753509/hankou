extends SceneTree
## Validate map topology against the same collisions and path grid used in play.
## This isolated graph test does not replace the real cross-district walk.
const Plan=preload("res://district.gd")
var count:=0
var failures:=0

func check(ok:bool,what:String) -> void:
    count+=1
    if not ok:
        print("FAIL city ",what)
        failures+=1

func connected(plan:Plan,a:Vector2,b:Vector2) -> bool:
    var grid:=plan.routes[0]
    return not grid.get_point_path(plan.cell(a,0),plan.cell(b,0)).is_empty()

func _initialize() -> void:
    var plan:=Plan.new()
    var data:=plan.data
    check(plan.lots.size()==150 and plan.doors.size()==300,"all addresses loaded")
    var sectors:=[0,0,0]
    for i in Plan.Terrain.ORIGINAL:
        var entry:Dictionary=data.addresses[i]
        var bounds:=plan.lots[i]
        var start:=plan.doors[i*2]-Vector2(0,.76)
        var window:=Vector2(entry.window[0],entry.window[1])
        var inside:=window-Vector2(.84,0)
        var landing:=window+Vector2(.84,0)
        check(plan.at(inside)==i and plan.at(landing)==-1 and is_equal_approx(window.x,bounds.end.x),entry.id+" window in return wall")
        check(plan.free_floor(inside,0) and plan.free_floor(landing,0),entry.id+" both window landings free")
        check(connected(plan,start,inside) and connected(plan,landing,Vector2(3,8.1)),entry.id+" window linked to city")
        for j in i:check(not bounds.intersects(plan.lots[j]),entry.id+" no overlap")
        for j in data.regions.size():
            var region:Array=data.regions[j]
            if region[1]<=bounds.position.x and region[2]>=bounds.end.x:sectors[j]+=1
    check(sectors==[8,15,6],"building counts per region")
    for point in data.patrols:check(plan.free_floor(Vector2(point[0],point[1]),0),"free patrol "+str(point))
    # Seal every building, then seal all main-street crossings in the central
    # district. The return alley must still connect the two far addresses.
    var grid:=plan.routes[0]
    for r in plan.lots:grid.fill_solid_region(plan.cells(r),true)
    var home:=plan.doors[18]+Vector2.DOWN
    var pier:=plan.doors[28]+Vector2.DOWN
    check(connected(plan,home,pier),"west-east street only")
    check(connected(plan,pier,home),"east-west street only")
    grid.fill_solid_region(plan.cells(Rect2(-18.9,7.8,49.8,5.1)),true)
    var rear_home:=plan.doors[19]+Vector2.UP
    var rear_pier:=plan.doors[29]+Vector2.UP
    for point in [Vector2(-18,-3),Vector2(6,-3),Vector2(32,-3)]:
        check(connected(plan,point,rear_home) and connected(plan,rear_pier,point),"back lane open "+str(point))
    check(connected(plan,home,pier) and connected(plan,pier,home),"return without central street or interior shortcuts")
    print("LOOP ",sectors," homes ",home," to ",pier," bypass ",rear_pier," to ",rear_home)
    print("CITY ",count," checks, ",failures," failures")
    quit(1 if failures else 0)
