extends RefCounted
## The terrain uses the same coordinates as the physics simulation. The tall
## bridge is a second surface; its piers and the road below stay on ground 0.
const ORIGINAL:=29
static var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/metro.json"))
var shore:Dictionary={}
var piers:Array[Rect2]=[]
var trees:Dictionary={}
var dry:Dictionary={}
var obstacles:Array[Rect2]=[]
var hills:Array=data.hills

func _init() -> void:
    for strip in data.water:
        var r:=Rect2(strip[0],strip[1],strip[2],strip[3])
        var row:=roundi(r.position.y*2)
        if not shore.has(row):shore[row]=[]
        shore[row].append(r)
        obstacles.append(r)
    for x in data.bridge.piers:
        var r:=Rect2(x-.48,data.deck[2]-.85,.96,1.7)
        piers.append(r)
        obstacles.append(r)
    for t in data.trees:
        var p:=Vector2(t[0],t[1])
        var key:=Vector2i((p/12).floor())
        if not trees.has(key):trees[key]=[]
        trees[key].append([p,data.types[int(t[2])]])
        obstacles.append(Rect2(p-Vector2(.03,.03),Vector2(.48,.48)))
    for t in data.get("sites",[]):
        var p:=Vector2(t[0],t[1])
        var key:=Vector2i((p/12).floor())
        if not trees.has(key):trees[key]=[]
        trees[key].append([p,t[2]])
        obstacles.append(Rect2(p,Vector2(t[3],t[4])))
    for r in obstacles:
        for x in range(floori(r.position.x/8),floori(r.end.x/8)+1):
            for y in range(floori(r.position.y/8),floori(r.end.y/8)+1):
                var cell:=Vector2i(x,y)
                if not dry.has(cell):dry[cell]=[]
                dry[cell].append(r)

func hazard(p:Vector2) -> bool:
    for r:Rect2 in dry.get(Vector2i((p/8).floor()),[]):
        if r.has_point(p):return true
    return false

func vehicle_clear(car) -> bool:
    for x in range(floori(car.bounds.position.x/8),floori(car.bounds.end.x/8)+1):
        for y in range(floori(car.bounds.position.y/8),floori(car.bounds.end.y/8)+1):
            for r:Rect2 in dry.get(Vector2i(x,y),[]):
                if car.overlaps(r):return false
    return true

func altitude(p:Vector2) -> float:
    var z:=0.0
    for h in hills:
        if absf(p.x-h[0])>=h[2] or absf(p.y-h[1])>=h[3]:continue
        var distance:=Vector2((p.x-h[0])/h[2],(p.y-h[1])/h[3]).length()
        if distance<1:z+=h[4]*.5*(1+cos(distance*PI))
    return z

static func deck_height(x:float) -> float:
    return 4.35*clampf((156-absf(x))/32.0,0,1)

static func district(p:Vector2) -> String:
    if p.x>82:return "蛇山" if p.y>100 else "武昌"
    if p.y>124:return "龟山" if p.x< -130 else "汉阳"
    if p.x< -70 and p.y< -45:return "西北湖"
    if p.y< -78:return "江岸"
    if p.x< -73:return "硚口"
    if p.y>72:return "汉口江滩" if p.x>26 else "汉口南岸"
    return "汉口"

static func project(p:Vector2) -> Vector2:
    return Vector2((p.x-p.y)*24,(p.x+p.y)*12)
