extends RefCounted
## One plan drives the artwork, collision, navigation and searchable fixtures.
const RAD := .27
var fleet:=preload("res://fleet.gd").new()
const GRID := 2.0
const Terrain=preload("res://terrain.gd")
var land:=Terrain.new()
var lots_by_cell:Dictionary={}
var floor_index:Dictionary={}
var nearby_doors:Dictionary={}
var nearby_walls:Dictionary={}
var nearby_props:Dictionary={}
var edges:Dictionary={}
var normals:Array[Vector2]=[]
var front_axis:Array[Vector2]=[]
const STAIR := Vector2(1.85,1.32)
const WIN := Vector2(8,2)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/scenery.json"))
var half:float=data.door_atlas.half
var block: Rect2
var lots: Array[Rect2] = []
var doors: Array[Vector2] = []
var windows: Array[Vector2] = []
var road:=Rect2()
var fixture_slot:Array[int]=[]
var fixture_ids:={}
var original:={}
var walls: Array[Rect2] = []
var solids: Array = [[],[],[],[]]
var routes: Array[AStarGrid2D] = []
var props: Array = []
var supplies := {}

func rect(a: Array, i:=0) -> Rect2:
    return Rect2(a[i],a[i+1],a[i+2],a[i+3])

func _init() -> void:
    block=rect(land.data.bounds)
    data.bounds=land.data.bounds
    data.addresses.append_array(land.data.addresses)
    data.patrols.append_array(land.data.patrols)
    for i in data.objects.size():
        var item:Array=data.objects[i]
        if item[1] in ["car","bike"]:continue
        var z:=maxi(0,int(item[0])-1)
        var loot:Array=[]
        if i<8 and data.supplies.has(item[1]) and i in [2,3,7]:
            loot=Array(String(data.supplies[item[1]]).split(" "))
        if i==5: loot=["water"]
        if i==11: loot=["bar","water"]
        add_prop(0 if i<8 else -1,z,"p"+str(i),rect(item,2),loot,"noodle%02d"%i)
    for p in data.street:
        if p[0] in ["p8","p14","p10","p19"]:continue
        add_prop(-1,0,p[0],rect(p,1),[],"")
    for entry in data.addresses:
        var i:=lots.size()
        var lot:=rect(entry.rect)
        lots.append(lot)
        for cell in sectors(lot):
            if not lots_by_cell.has(cell):lots_by_cell[cell]=[]
            lots_by_cell[cell].append(i)
        var aperture:Array=entry.get("window",[])
        if aperture.size()==2:
            windows.append(Vector2(aperture[0],aperture[1]))
        else:
            var offset:float=[2,4,5,2,4,4,3.8,4.95,3.25][i] if i<9 else lot.size.y-1.8
            windows.append(Vector2(lot.end.x,lot.position.y+offset))
        for d in entry.doors:doors.append(Vector2(d[0],d[1]))
        normals.append(lot.get_center().direction_to(windows.back()) if i>=Terrain.ORIGINAL else Vector2.RIGHT)
        front_axis.append(lot.get_center().direction_to(doors[i*2]) if i>=Terrain.ORIGINAL else Vector2.DOWN)
        if i>=Terrain.ORIGINAL:
            var c:=lot.get_center()
            var width:float=entry.half[0]
            var length:float=entry.half[1]
            var tangent:=normals[i]
            var depth:=front_axis[i]
            for sign_ in [-1,1]:
                var corner:Vector2=c+tangent*width*sign_
                fence(corner-depth*length,corner+depth*length)
                var mid:Vector2=c+depth*length*sign_
                for side in [-1,1]:
                    fence(mid+tangent*side*half,mid+tangent*side*width)
        else:
            for d in entry.doors:
                var door:=Vector2(d[0],d[1])
                wall(Rect2(lot.position.x,door.y-.09,door.x-half-lot.position.x,.18))
                wall(Rect2(door.x+half,door.y-.09,lot.end.x-door.x-half,.18))
            for x in [lot.position.x,lot.end.x]:
                wall(Rect2(x-.09,lot.position.y-.09,.18,lot.size.y+.18))
        for z in entry.floors.size():
            for run in flights(i,z):
                solids[z].append(Rect2(stair(i,run)-Vector2(1.5,.82),Vector2(1.02,1.43)).grow(RAD))
            var kinds:={}
            for p in entry.floors[z].props:
                kinds[p[0]]=kinds.get(p[0],0)+1
                var uid:="%s/%s/%s/%s"%[entry.id,z,p[0],kinds[p[0]]]
                add_prop(i,z,"obj_"+p[0],rect(p,1),p[5],uid)
    # The traffic island has a low planted kerb.
    solids[0].append(Rect2(fleet.ISLAND-Vector2.ONE*1.43,Vector2.ONE*2.86))
    for r in land.obstacles:solids[0].append(r.grow(RAD))
    for i in doors.size():
        for k in sectors(Rect2(doors[i]-Vector2.ONE*2,Vector2.ONE*4)):
            if not nearby_doors.has(k):nearby_doors[k]=[]
            nearby_doors[k].append(i)
    for wall_rect in walls:
        for k in sectors(wall_rect):
            if not nearby_walls.has(k):nearby_walls[k]=[]
            nearby_walls[k].append(wall_rect)
    index_floor()
    for z in solids.size():
        var graph:=AStarGrid2D.new()
        var limits:=block
        if z>0:
            # The upstairs navigation grid follows the actual buildings.
            limits=Rect2()
            for i in lots.size():
                if count(i)>z:limits=limits.merge(lots[i]) if limits.has_area() else lots[i]
            limits=limits.grow(1)
        graph.region=Rect2i(limits.position*GRID,limits.size*GRID+Vector2.ONE)
        graph.cell_size=Vector2.ONE/GRID
        graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
        graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
        graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
        graph.update()
        graph.fill_solid_region(graph.region,true)
        if z==0:
            graph.fill_solid_region(cells(block.grow(-RAD)),false)
        else:
            for i in lots.size():
                if count(i)>z:
                    graph.fill_solid_region(cells(lots[i].grow(-RAD)),false)
        for s: Rect2 in solids[z]:
            graph.fill_solid_region(cells(s),true)
        routes.append(graph)
    fleet.reset(self)

func add_prop(lot:int,z:int,key:String,r:Rect2,loot:Array,uid:String) -> void:
    if lot>=0:
        fixture_ids[uid]=props.size()
        original[uid]=r
    fixture_slot.append(solids[z].size())
    solids[z].append(r.grow(RAD))
    props.append([lot,z,key,r,uid])
    if not loot.is_empty():
        supplies[uid]={"at":r,"lot":lot,"z":z,"stock":loot}

func cells(r: Rect2) -> Rect2i:
    var start:=Vector2i((r.position*GRID).ceil())
    return Rect2i(start,Vector2i((r.end*GRID).ceil())-start)

func wall(r: Rect2) -> void:
    walls.append(r)
    solids[0].append(r.grow(RAD))

func sectors(r:Rect2) -> Array[Vector2i]:
    var result:Array[Vector2i]=[]
    for x in range(floori(r.position.x/8),floori(r.end.x/8)+1):
        for y in range(floori(r.position.y/8),floori(r.end.y/8)+1):
            result.append(Vector2i(x,y))
    return result

func index_floor() -> void:
    nearby_props.clear()
    for item in props:
        for k in sectors(item[3]):
            if not nearby_props.has(k):nearby_props[k]=[]
            nearby_props[k].append(item)
    floor_index.clear()
    for r:Rect2 in solids[0]:
        for k in sectors(r):
            if not floor_index.has(k):floor_index[k]=[]
            floor_index[k].append(r)

func fence(a:Vector2,b:Vector2) -> void:
    # Short ribs follow an oblique wall. Its line of sight stays an exact segment.
    var count_:=ceili(a.distance_to(b)/.27)
    var box:=Rect2(a,Vector2.ZERO).expand(b).grow(.15)
    for k in sectors(box):
        if not edges.has(k):edges[k]=[]
        edges[k].append([a,b])
    for j in count_:
        var p:=a.lerp(b,(j+.5)/count_)
        solids[0].append(Rect2(p-Vector2.ONE*.36,Vector2.ONE*.72))

func contains(i:int,p:Vector2,pad:=0.0) -> bool:
    if i<Terrain.ORIGINAL:return lots[i].grow(-pad).has_point(p)
    var delta:=p-lots[i].get_center()
    var ext:Array=data.addresses[i].half
    return absf(normals[i].dot(delta))<ext[0]-pad and absf(front_axis[i].dot(delta))<ext[1]-pad

func at(p:Vector2) -> int:
    for i:int in lots_by_cell.get(Vector2i((p/8).floor()),[]):
        if contains(i,p):return i
    return -1

func count(i:int) -> int:
    return data.addresses[i].floors.size() if i>=0 else 0

func stair(i:int,run:int) -> Vector2:
    return lots[i].position+STAIR+Vector2(0,2.22*(run%2))

func flights(i:int,z:int) -> Array[int]:
    var runs:Array[int]=[]
    if i>=0:
        if z>0:runs.append(z-1)
        if z+1<count(i):runs.append(z)
    return runs

func door_at(p:Vector2,margin:=RAD) -> int:
    for i:int in nearby_doors.get(Vector2i((p/8).floor()),[]):
        var off:=p-doors[i]
        if off.length_squared()>4:continue
        var f:=front_axis[i>>1]
        if absf(off.cross(f))<=half+margin and absf(off.dot(f))<margin+.09:return i
    return -1

func free_floor(p:Vector2,z:int) -> bool:
    if z==0:
        if not block.grow(-RAD).has_point(p) or fleet.blocked(p):return false
        if road.has_area() and road.grow(RAD).has_point(p):return false
    else:
        var i:=at(p)
        if count(i)<=z or not lots[i].grow(-RAD).has_point(p):return false
    for r:Rect2 in (floor_index.get(Vector2i((p/8).floor()),[]) if z==0 else solids[z]):
        if r.has_point(p):return false
    return true

func clear(a:Vector2,b:Vector2,z:int,opened:Array,sight:=false) -> bool:
    if z>0 and at(a)!=at(b):return false
    if z==0:
        if road.has_area() and intersects(road,a,b):return false
        if not sight and fleet.across(self,a,b):return false
    for k in sectors(Rect2(a,Vector2.ZERO).expand(b)):
        if z==0:
            for span in edges.get(k,[]):
                if Geometry2D.segment_intersects_segment(a,b,span[0],span[1])!=null:return false
            for rect_:Rect2 in nearby_walls.get(k,[]):
                if not intersects(rect_,a,b):continue
                if sight and is_equal_approx(rect_.position.x,7.91) and not is_equal_approx(a.x,b.x):
                    if absf(lerpf(a.y,b.y,(8-a.x)/(b.x-a.x))-WIN.y)<.74:continue
                return false
            for i:int in nearby_doors.get(k,[]):
                if opened[i]:continue
                if i<2*Terrain.ORIGINAL:
                    if intersects(Rect2(doors[i]-Vector2(half,.09),Vector2(2*half,.18)),a,b):return false
                else:
                    var span:=front_axis[i>>1].orthogonal()*half
                    if Geometry2D.segment_intersects_segment(a,b,doors[i]-span,doors[i]+span)!=null:return false
        for p in nearby_props.get(k,[]):
            if p[1]!=z:continue
            if sight and p[2] not in ["obj_wardrobe","obj_divider","obj_screen","obj_fridge","obj_meds","obj_clock"]:continue
            if intersects(p[3],a,b):return false
    return true

func cell(p:Vector2,z:int) -> Vector2i:
    var id:=Vector2i((p*GRID).round())
    var grid:=routes[z]
    if grid.is_in_boundsv(id) and not grid.is_point_solid(id):return id
    var nearest:=id
    var dist:=INF
    for x in range(-2,3):
        for y in range(-2,3):
            var test:=id+Vector2i(x,y)
            if grid.is_in_boundsv(test) and not grid.is_point_solid(test):
                var gap:=(Vector2(test)/GRID).distance_squared_to(p)
                if gap<dist:
                    dist=gap
                    nearest=test
    return nearest

# Clip the segment against the two axis-aligned slabs, including parallel rays.
static func intersects(r:Rect2,a:Vector2,b:Vector2) -> bool:
    var lower:=0.0
    var upper:=1.0
    for axis in 2:
        var d:=b[axis]-a[axis]
        if is_zero_approx(d):
            if a[axis]<r.position[axis] or a[axis]>r.end[axis]:return false
        else:
            var t:float=(r.position[axis]-a[axis])/d
            var u:float=(r.end[axis]-a[axis])/d
            lower=maxf(lower,minf(t,u))
            upper=minf(upper,maxf(t,u))
            if upper<lower:return false
    return true


# Update just the cells touched by the old and new footprints. Any overlapping
# wall or furniture still owns its cells when the other object moves away.
func refresh_cells(z:int,changed:Rect2) -> void:
    var grid:=routes[z]
    var area:=cells(changed).intersection(grid.region)
    if not area.has_area():return
    grid.fill_solid_region(area,true)
    if z==0:
        grid.fill_solid_region(area.intersection(cells(block.grow(-RAD))),false)
    else:
        for i in lots.size():
            if count(i)<=z:continue
            var inside:=area.intersection(cells(lots[i].grow(-RAD)))
            if inside.has_area():grid.fill_solid_region(inside,false)
    for r:Rect2 in solids[z]:
        if not changed.intersects(r):continue
        var covered:=area.intersection(cells(r))
        if covered.has_area():grid.fill_solid_region(covered,true)
    if z==0:fleet.mark_cells(grid,area)
    if z==0 and road.has_area():
        var barrier:=area.intersection(cells(road.grow(RAD)))
        if barrier.has_area():grid.fill_solid_region(barrier,true)

func position_fixture(index:int,r:Rect2) -> void:
    var prop:Array=props[index]
    var z:int=prop[1]
    var old:Rect2=prop[3]
    prop[3]=r
    solids[z][fixture_slot[index]]=r.grow(RAD)
    index_floor()
    if supplies.has(prop[4]):supplies[prop[4]].at=r
    refresh_cells(z,old.merge(r).grow(RAD))

func block_road(rectangle:Rect2) -> void:
    var old:=road
    road=rectangle
    if old.has_area():refresh_cells(0,old.grow(RAD))
    if road.has_area():refresh_cells(0,road.grow(RAD))

func clear_road() -> void:
    block_road(Rect2())
