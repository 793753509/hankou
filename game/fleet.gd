extends RefCounted
## Unit-space vehicles. Heading +X matches the offline meshes. Only parked cars
## own navigation cells. The live car is swept against scenery and living bodies.
const GRID:=2.0
const Terrain=preload("res://terrain.gd")
var elevated:=false
const PERSON:=.27
const ISLAND:=Vector2(30.03,-23.37)
static var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/fleet.json"))
static var spawns:Array=JSON.parse_string(FileAccess.get_file_as_string("res://art/parking.json"))
static var tarmac:Dictionary={}
static var street_names:Array[String]=[]
var roadblocks:Dictionary={}
var vehicles:Array[Vehicle]=[]
var driver:Vehicle
var speed:=0.0
var brake:=false
var reverse:=false
var engine_cd:=0.0
var impact_cd:=0.0
var horn_cd:=0.0
var bumps:=0
var last_parked:=-1
var immovable:Array[Rect2]=[]
var buildings:Array[Vehicle]=[]
var parked:Dictionary={}

class Vehicle:
    var id:int
    var kind:int
    var deck:=false
    var name:String
    var two:bool
    var limit:float
    var half:Vector2
    var pos:Vector2
    var axis:Vector2
    var side:Vector2
    var bounds:Rect2
    func _init(index:int,model:int,meta:Dictionary,p:Vector2,a:float) -> void:
        id=index
        kind=model
        name=meta.name
        two=meta.two
        half=Vector2(meta.half[0],meta.half[1])
        limit=meta.limit
        place(p,Vector2.from_angle(a))
    func place(p:Vector2,forward:Vector2) -> void:
        pos=p
        axis=forward
        side=Vector2(-forward.y,forward.x)
        var ext:=axis.abs()*half.x+side.abs()*half.y
        bounds=Rect2(p-ext,2*ext)
    func local(p:Vector2) -> Vector2:
        var v:=p-pos
        return Vector2(v.dot(axis),v.dot(side))
    func nearest(p:Vector2) -> Vector2:
        var t:=local(p).clamp(-half,half)
        return pos+t.x*axis+t.y*side
    func touches(p:Vector2,r:float) -> bool:
        if not bounds.grow(r).has_point(p):return false
        return (local(p).abs()-half).max(Vector2.ZERO).length_squared()<r*r
    func overlaps(r:Rect2) -> bool:
        if not bounds.intersects(r):return false
        var offset:=local(r.get_center()).abs()-half
        return offset.x<axis.abs().dot(r.size)*.5 and offset.y<side.abs().dot(r.size)*.5
    func separated(other:Vehicle) -> bool:
        var d:=local(other.pos).abs()-half
        var c:=absf(axis.dot(other.axis))
        var s:=absf(axis.dot(other.side))
        return d.x>=other.half.dot(Vector2(c,s)) or d.y>=other.half.dot(Vector2(s,c))
    func collides(v:Vehicle) -> bool:
        return bounds.intersects(v.bounds) and not separated(v) and not v.separated(self)

func _init() -> void:
    if not tarmac.is_empty():return
    # Bucket the sampled curves. Turns and junctions share the artwork's real width.
    spawns.append_array(Terrain.data.cars)
    for lane in Terrain.data.roads:
        var label_id:=street_names.size()
        street_names.append(lane.name)
        for pt in lane.points:
            var radius:float=pt[2]*.5
            var p:=Vector2(pt[0],pt[1])
            var lo:=Vector2i(((p-Vector2.ONE*radius)/5).floor())
            var hi:=Vector2i(((p+Vector2.ONE*radius)/5).floor())
            for x in range(lo.x,hi.x+1):
                for y in range(lo.y,hi.y+1):
                    var key:=Vector2i(x,y)
                    if not tarmac.has(key):tarmac[key]=[]
                    tarmac[key].append(Vector4(p.x,p.y,radius*radius,label_id))

func paved(p:Vector2) -> bool:
    for sample:Vector4 in tarmac.get(Vector2i((p/5).floor()),[]):
        if p.distance_squared_to(Vector2(sample.x,sample.y))<=sample.z:return true
    return false

func road_name(p:Vector2) -> String:
    var best:=INF
    var name_ := ""
    for sample:Vector4 in tarmac.get(Vector2i((p/5).floor()),[]):
        var d:=p.distance_squared_to(Vector2(sample.x,sample.y))
        if d<best and d<=sample.z:
            name_=street_names[int(sample.w)]
            best=d
    return name_

func index_vehicles() -> void:
    roadblocks.clear()
    for car in vehicles:
        if car.deck or car==driver:continue
        var box:=car.bounds.grow(PERSON+.04)
        for x in range(floori(box.position.x/8),floori(box.end.x/8)+1):
            for y in range(floori(box.position.y/8),floori(box.end.y/8)+1):
                var cell:=Vector2i(x,y)
                if not roadblocks.has(cell):roadblocks[cell]=[]
                roadblocks[cell].append(car)

func reset(plan) -> void:
    if immovable.is_empty():
        for i in Terrain.ORIGINAL:immovable.append(plan.lots[i])
        for house in Terrain.data.addresses:
            var v:=Vehicle.new(-1,-1,{"name":house.name,"two":false,"half":house.half,"limit":0},Vector2(house.center[0],house.center[1]),atan2(house.axis[1],house.axis[0]))
            v.half+=Vector2(.11,.11)
            v.place(v.pos,v.axis)
            buildings.append(v)
        for item in plan.props:
            if item[0]<0:immovable.append(item[3])
    driver=null
    elevated=false
    speed=0
    engine_cd=0
    horn_cd=0
    impact_cd=0
    brake=false
    reverse=false
    bumps=0
    last_parked=-1
    vehicles.clear()
    parked.clear()
    for i in spawns.size():
        var s:Array=spawns[i]
        vehicles.append(Vehicle.new(i,int(s[0]),catalog.models[int(s[0])],Vector2(s[1],s[2]),deg_to_rad(s[3])))
    index_vehicles()
    plan.refresh_cells(0,plan.block)

func mark_cells(grid:AStarGrid2D,region:Rect2i) -> void:
    for car in vehicles:
        if car==driver or car.deck:continue
        var rect:=car.bounds.grow(PERSON+.025)
        var area:=Rect2i(Vector2i((rect.position*GRID).floor()),Vector2i((rect.size*GRID).ceil())+Vector2i.ONE).intersection(region)
        if not area.has_area():continue
        for y in range(area.position.y,area.end.y):
            for x in range(area.position.x,area.end.x):
                if car.touches(Vector2(x,y)/GRID,PERSON):grid.set_point_solid(Vector2i(x,y))

func blocked(p:Vector2) -> bool:
    if driver and not driver.deck and driver.touches(p,PERSON):return true
    for car in roadblocks.get(Vector2i((p/8).floor()),[]):
        if car.touches(p,PERSON):return true
    return false

func across(plan,a:Vector2,b:Vector2,ignore:Vehicle=null) -> bool:
    for k in plan.sectors(Rect2(a,Vector2.ZERO).expand(b)):
        for v:Vehicle in roadblocks.get(k,[]):
            if v==ignore or not plan.intersects(v.bounds,a,b):continue
            if plan.intersects(Rect2(-v.half,2*v.half),v.local(a),v.local(b)):return true
    return false

func nearby(g) -> Vehicle:
    if driver or g.trial or g.level!=0 or g.plan.at(g.player)>=0:return null
    var best:Vehicle
    var dist:=1.42
    for car in vehicles:
        if elevated!=car.deck:continue
        if not car.bounds.grow(dist).has_point(g.player):continue
        var edge:=car.nearest(g.player)
        var gap:float=g.player.distance_to(edge)
        if gap>=dist:continue
        if not elevated and not g.plan.clear(g.player,edge.move_toward(g.player,.05),0,g.opened):continue
        dist=gap
        best=car
    return best

func enter(g) -> void:
    var car:=nearby(g)
    if not car:return
    driver=car
    speed=0
    brake=false
    reverse=false
    g.phase=g.Phase.RUNNING
    index_vehicles()
    g.plan.refresh_cells(0,car.bounds.grow(PERSON+.06))
    g.player=car.pos
    g.facing=car.axis
    g.running=false
    g.creeping=false
    g.strike=0
    g.notify_player(car.name+" · 推摇杆行驶，松手减速",2.6)
    g.sound.emit("ignition")
    g.noise(5 if car.two else 9)
    g.save_game()

func departure(g,urgent:=false) -> Vector2:
    var car:=driver
    var people:PackedVector2Array=g.Bodies.obstacles(g,0)
    # Try both doors, then walk the perimeter. Do not let a wall become a shortcut.
    for v in [0.0,.5,-.5,.95,-.95]:
        for axis:Vector2 in [car.side,-car.side,car.axis,-car.axis]:
            var lateral:bool=absf(axis.dot(car.side))>.5
            var edge:=car.pos+axis*(car.half.y if lateral else car.half.x)
            edge+=axis.orthogonal()*float(v)*(car.half.x if lateral else car.half.y)
            var dest:=edge+axis*.56
            if elevated:
                if deck_free(dest):return dest
                continue
            if not g.walkable(dest,0) or g.plan.at(dest)>=0:continue
            if not urgent and not g.Bodies.free_at(dest,people):continue
            if g.plan.clear(edge,dest,0,g.opened):return dest
    return Vector2.INF

func leave(g,urgent:=false) -> void:
    if not driver:return
    speed=0
    brake=false
    reverse=false
    var exit:=departure(g,urgent)
    if not exit.is_finite() and not urgent:
        g.notify_player("车门被挡，换个位置下车")
        return
    var car:=driver
    driver=null
    last_parked=car.id
    parked[car.id]=true
    index_vehicles()
    g.plan.refresh_cells(0,car.bounds.grow(PERSON+.06))
    if exit.is_finite():g.player=exit
    if not urgent:
        g.notify_player("已停好 · "+car.name)
        g.sound.emit("door")
        g.save_game()

func fits(plan,car:Vehicle) -> bool:
    if not plan.block.grow(-.04).encloses(car.bounds):return false
    if not car.deck and plan.road.has_area() and car.overlaps(plan.road):return false
    for other in vehicles:
        if car!=other and car.deck==other.deck and car.collides(other):return false
    if car.deck:return car.bounds.position.y>72.48 and car.bounds.end.y<79.52
    if not plan.land.vehicle_clear(car):return false
    for v in buildings:
        if car.collides(v):return false
    for rect in immovable:
        if car.overlaps(rect):return false
    return not car.touches(ISLAND,1.7)

func horn(g) -> void:
    if not driver or horn_cd>0:return
    horn_cd=.85
    g.noise(25)
    g.sound.emit("horn")

func bump(g) -> void:
    if impact_cd<=0 and absf(speed)>1.9:
        g.sound.emit("crash")
        impact_cd=.32
        g.noise(15)

func sweep(g,p:Vector2,dir:Vector2) -> bool:
    var car:=driver
    var old:=car.pos
    var axis:=car.axis
    car.place(p,dir)
    car.deck=on_ramp(old,p)
    if not fits(g.plan,car):
        car.place(old,axis)
        car.deck=elevated
        bump(g)
        speed=0
        return false
    if car.deck:
        elevated=true
        return true
    var keep_moving:=true
    var impact_speed:=absf(speed)
    for i in g.enemies.size():
        var e=g.enemies[i]
        if e.hp<=0 or e.z!=0:continue
        var near:bool=car.touches(e.pos,PERSON)
        if not near and e.crossing_window>=0 and car.touches(e.vault_to,PERSON):
            keep_moving=false
            continue
        if not near:continue
        var n:=car.nearest(e.pos).direction_to(e.pos)
        var movement:=dir*signf(speed)
        var impact:=impact_speed*maxf(.34,n.dot(movement))
        if impact<1.15 or e.hurt>0:
            keep_moving=false
            continue
        var power:=impact*(9.3 if car.two else 18.5)
        e.hit(power,(movement+n*.64).normalized()*minf(7.2,impact*.86))
        e.heading=-movement
        bumps+=1
        bump(g)
        if e.hp<=0:
            g.jobs.pockets(g,i)
            speed*=.64 if car.two else .84
        else:keep_moving=false
        if car.two and impact>4.5:
            g.pack.stamina=maxf(0,g.pack.stamina-12)
            g.wounded=.13
    if not keep_moving:
        car.place(old,axis)
        car.deck=elevated
        speed=0
        return false
    elevated=car.deck
    return true

func tick(g,dt:float,stick:Vector2) -> void:
    var car:=driver
    engine_cd-=dt
    horn_cd-=dt
    impact_cd=maxf(0,impact_cd-dt)
    var moving:=stick.length()>.09
    var dir:=car.axis
    var max_speed:=car.limit*(1.0 if paved(car.pos) else (.71 if car.two else .47))
    if absf(car.pos.y-76)<3.6 and absf(car.pos.x)<157:max_speed=car.limit*1.12
    var slope:float=g.plan.land.altitude(car.pos+car.axis)-g.plan.land.altitude(car.pos)
    max_speed*=clampf(1.0-slope*1.35,.47,1.16)
    var target:=0.0
    if moving or reverse:
        var desired:Vector2=g.unproject(stick).normalized() if moving else -dir
        if reverse:desired=-desired
        var turn:=angle_difference(dir.angle(),desired.angle())
        var steer:float=(4.6 if car.two else 3.15)/(1+absf(speed)*.077)
        dir=dir.rotated(clampf(turn,-steer*dt,steer*dt)).normalized()
        target=(-3.9 if reverse else max_speed)*maxf(.0,cos(turn))*clampf(stick.length() if moving else 1.0,.23,1)
    var accel:=12.0 if car.two else 8.6
    if not moving and not reverse:accel=11.6
    if brake:
        accel=31
        target=0
        dir=car.axis
    speed=move_toward(speed,target,accel*dt)
    var travel:=absf(speed)*dt+car.axis.distance_to(dir)*car.half.length()
    var steps:=maxi(1,ceili(travel/.095))
    var old:=car.axis
    if travel>.000001:
        for i in steps:
            var forward:=old.slerp(dir,float(i+1)/steps).normalized()
            if not sweep(g,car.pos+forward*speed*dt/steps,forward):break
    g.player=car.pos
    g.facing=car.axis
    if engine_cd<=0 and absf(speed)>1.4:
        engine_cd=.41
        g.noise((4.3 if car.two else 7.7)+absf(speed)*.62)

func save_data() -> Dictionary:
    var states:=[]
    for v in vehicles:states.append([v.kind,v.pos,v.axis,v.deck])
    return {"elevated":elevated,"states":states,"driver":driver.id if driver else -1,"last":last_parked,"parked":parked.duplicate()}

# A parked car can end up beneath a relocated building on upgrade. Try the
# nearest free bay first, retaining its heading and the identity of its driver.
func repark(plan,car:Vehicle) -> bool:
    if car.deck:return false
    var origin:=car.pos
    var spawn:Array=spawns[car.id]
    var bay:=Vector2(spawn[1],spawn[2])
    for step in range(1,45):
        for j in 24:
            var at:=origin+Vector2.from_angle(j*TAU/24)*(.4*step)
            car.place(at,car.axis)
            if not fits(plan,car):continue
            var clear_bay:=true
            for i in plan.doors.size():
                var p:Vector2=plan.doors[i]+plan.front_axis[i>>1]*(1 if i%2==0 else -1)
                if car.touches(p,.56):
                    clear_bay=false
                    break
            if clear_bay:
                for i in plan.windows.size():
                    if car.touches(plan.windows[i]+plan.normals[i]*.84,.52):
                        clear_bay=false
                        break
            if clear_bay:return true
    car.place(bay,Vector2.from_angle(deg_to_rad(spawn[3])))
    return fits(plan,car)

func restore(plan,data:Dictionary,actor:Dictionary,relocated:=false) -> bool:
    if not data.has_all(["states","driver","last","parked"]) or not data.states is Array:return false
    if data.states.size()!=vehicles.size() or not data.parked is Dictionary:return false
    for idx in [data.driver,data.last]:
        if not idx is int or idx< -1 or idx>=vehicles.size():return false
    for i in vehicles.size():
        var a=data.states[i]
        if not a is Array or a.size()!=4 or not a[3] is bool or a[0]!=vehicles[i].kind:return false
        if not a[1] is Vector2 or not a[1].is_finite() or not a[2] is Vector2 or not a[2].is_normalized():return false
        # Untouched street vehicles follow their revised parking bays. Preserve
        # the actual position of every vehicle the player parked or is driving.
        if relocated and data.driver!=i and not data.parked.has(i) and not a[3]:continue
        vehicles[i].place(a[1],a[2])
        vehicles[i].deck=a[3]
        if a[3] and absf(a[1].x)>156:return false
    elevated=data.get("elevated",false)
    if elevated and (absf(actor.pos.y-76)>3.6 or absf(actor.pos.x)>156 or actor.level!=0):return false
    if data.driver>=0:
        driver=vehicles[data.driver]
        if actor.level!=0 or actor.pos!=driver.pos or elevated!=driver.deck:return false
    for v in vehicles:
        if fits(plan,v):continue
        if not relocated or not repark(plan,v):return false
    last_parked=data.last
    parked=data.parked.duplicate()
    index_vehicles()
    plan.refresh_cells(0,plan.block)
    return true

func on_ramp(old:Vector2,p:Vector2) -> bool:
    if elevated:return absf(p.x)<156
    return absf(old.x)>=156 and absf(p.x)<156 and absf(p.y-76)<3.27

func deck_free(p:Vector2) -> bool:
    if absf(p.y-76)>3.28:return false
    for v in vehicles:
        if v.deck and v.touches(p,PERSON):return false
    return true

func bridge_walk(g,delta:Vector2) -> Vector2:
    var to:Vector2=g.player+delta
    if not on_ramp(g.player,to):
        if elevated and (not g.walkable(to,0) or not g.Bodies.free_at(to,g.Bodies.obstacles(g,0))):return g.player
        elevated=false
        return g.slide(g.player,delta,0)
    if not deck_free(to):return g.player
    elevated=true
    return to
