extends RefCounted
## Sample actual lane centrelines once. At-grade junctions join nearby lanes.
## The elevated deck is joined only at its two ramps, never through the river.
const Terrain=preload("res://terrain.gd")
var graph:=AStar2D.new()
var buckets:Dictionary={}
var deck_start:=-1
var deck_end:=-1
var next:=0
var stop:=Vector2.INF
var goal_name:=""
var stop_on_deck:=false
var path:=PackedInt64Array()
var previous:=Vector2.INF
var upper:=false
var last_target:=Vector2.INF
var distance:=0.0
var turn:=Vector2.INF
var used_deck:=false

func clear() -> void:
    stop=Vector2.INF
    goal_name=""
    stop_on_deck=false
    previous=Vector2.INF
    last_target=Vector2.INF
    path.clear()

func choose(p:Vector2,title:String,on_deck:=false) -> void:
    var off:=p==stop and title==goal_name
    clear()
    if not off:
        stop=p
        goal_name=title
        stop_on_deck=on_deck

func add_road(points:Array) -> void:
    var start:=next
    var last:=Vector2.INF
    for j in points.size():
        var p:=Vector2(points[j][0],points[j][1])
        if j<points.size()-1 and last.distance_squared_to(p)<2.89:continue
        if last.distance_squared_to(p)<.01:continue
        var key:=Vector2i((p/3).floor())
        graph.add_point(next,p)
        if next>start:graph.connect_points(next-1,next)
        for x in range(key.x-1,key.x+2):
            for y in range(key.y-1,key.y+2):
                for other:int in buckets.get(Vector2i(x,y),[]):
                    if other>=start and not (j==points.size()-1 and other==start):continue
                    if graph.get_point_position(other).distance_squared_to(p)<5.76:
                        graph.connect_points(other,next)
        if not buckets.has(key):buckets[key]=[]
        buckets[key].append(next)
        next+=1
        last=p

func build() -> void:
    if next>0:return
    for street in Terrain.data.roads:add_road(street.points)
    var west:=graph.get_closest_point(Vector2(-156,76))
    var east:=graph.get_closest_point(Vector2(156,76))
    deck_start=next
    for x in range(-154,155,2):
        graph.add_point(next,Vector2(x,76))
        graph.connect_points(west if next==deck_start else next-1,next)
        next+=1
    deck_end=next-1
    graph.connect_points(deck_end,east)
    buckets.clear()

func nearest(p:Vector2,deck:bool) -> int:
    if deck:return clampi(deck_start+roundi((p.x+154)/2),deck_start,deck_end)
    var j:=graph.get_closest_point(p)
    if j<deck_start:return j
    var d:=INF
    for i in deck_start:
        var ds:=graph.get_point_position(i).distance_squared_to(p)
        if ds<d:
            j=i
            d=ds
    return j

func route(from:Vector2,on_deck:bool,target:Vector2,to_deck:bool) -> void:
    if target==last_target and upper==on_deck and from.distance_squared_to(previous)<6.25:return
    build()
    previous=from
    upper=on_deck
    last_target=target
    path=graph.get_id_path(nearest(from,on_deck),nearest(target,to_deck))
    turn=target
    distance=0
    var a:=from
    var found:=false
    used_deck=false
    for id in path:
        var p:=graph.get_point_position(id)
        if id>=deck_start:used_deck=true
        distance+=p.distance_to(a)
        if not found and p.distance_to(from)>8:
            turn=p
            found=true
        a=p
    distance+=target.distance_to(a)
    if from.distance_to(target)<11:
        distance=from.distance_to(target)
        turn=target
        path.clear()

func survey(s,goal:Vector2,to_deck:bool) -> void:
    var g=s.chase
    route(g.player,g.fleet.elevated,goal,to_deck)
    var points:=PackedVector2Array([s.map_pos(g.player,g.fleet.elevated)])
    for id in path:
        points.append(s.map_pos(graph.get_point_position(id),id>=deck_start))
    points.append(s.map_pos(goal,to_deck))
    if points[0].distance_to(points[-1])<3:return
    if path.is_empty():
        s.draw_dashed_line(points[0],points[-1],s.GOLD,2,6)
    else:
        s.draw_polyline(points,Color("102431"),5,true)
        s.draw_polyline(points,s.GOLD,2.5,true)
    s.draw_arc(points[-1],11,0,TAU,28,s.GOLD,3,true)
