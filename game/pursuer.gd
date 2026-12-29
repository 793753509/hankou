extends RefCounted
var pos:Vector2
var heading:=Vector2(1,-.3)
var z:=0
var hp:=90.0
var climbing:=0.0
var spotted:=false
var seen:Vector2
var last_floor:=0
var memory:=0.0
var contact:=0.0
var pounding:=-1
var window_hit:=-1
var crossing_window:=-1
var vault_left:=0.0
var vault_to:=Vector2.ZERO
var waypoint:Vector2
var replan:=0.0
var route:=PackedVector2Array()
var hurt:=0.0
var repel:=Vector2.ZERO
var fallen:=0.0
var swing:=0.0
var street_origin:=Vector2.INF
var stroll_time:=0.0
var stroll_step:=0

# Unalerted residents in the outer districts wander on the public streets.
# Idle movement never targets the player or opens a door. Seeing/hearing
# something immediately hands control back to pursuit.
func wander(g,dt:float) -> void:
    if not street_origin.is_finite() or z!=0 or g.plan.at(pos)>=0:return
    stroll_time-=dt
    if stroll_time<=0:
        stroll_step+=1
        stroll_time=6.0+fposmod(absf(street_origin.x),3.0)
        var road_y:=-24.0 if street_origin.y<0 else 32.0
        var bias:=sin(street_origin.x+stroll_step*2.3)
        var goal:=Vector2(clampf(street_origin.x+10*bias,-47,57),road_y+1.2*bias)
        if pos.distance_to(goal)>24:goal=pos+Vector2(4*bias,2)
        route=g.plan.routes[0].get_point_path(g.plan.cell(pos,0),g.plan.cell(goal,0),true)
    while route.size()>0 and pos.distance_to(route[0])<.17:route.remove_at(0)
    if route.is_empty() or g.plan.at(route[0])>=0 or g.plan.door_at(route[0])>=0:return
    waypoint=route[0]
    heading=pos.direction_to(waypoint)
    var pace:=.91 if g.homes.hours>=19 or g.homes.hours<6 else .58
    pos=g.slide(pos,heading*pace*dt,z,self,true)

func _init(p:Vector2,floor_id:=0) -> void:
    pos=p
    z=floor_id
    seen=p
    last_floor=z
    waypoint=p

func chase(target:Vector2,floor_id:int,duration:float) -> void:
    if stroll_time>0:
        stroll_time=0
        route.clear()
        replan=0
    if last_floor!=floor_id:replan=0
    seen=target
    last_floor=floor_id
    memory=maxf(memory,duration)

func hit(power:float,force:Vector2) -> void:
    hp=maxf(0,hp-power)
    hurt=.29 if power>0 else .67
    repel=force
    swing=0
    replan=0
    contact=0
    climbing=0
    pounding=-1
    window_hit=-1
    crossing_window=-1
    vault_left=0
    spotted=false

func tick(g,dt:float) -> void:
    if hp<=0:
        fallen+=dt
        return
    window_hit=-1
    if crossing_window>=0:
        vault_left-=dt
        if vault_left<=0:
            if g.walkable(vault_to,0):pos=vault_to
            crossing_window=-1
            route.clear()
            replan=0
        return
    swing=maxf(0,swing-dt)
    if hurt>0:
        hurt=maxf(0,hurt-dt)
        pos=g.slide(pos,repel*dt,z,self)
        repel=repel.move_toward(Vector2.ZERO,dt*13)
        return
    var dist:=pos.distance_to(g.player)
    var sees:bool=not g.fleet.elevated and dist<(6.0 if g.creeping else 8.9) and z==g.level and g.plan.clear(pos,g.player,z,g.opened,true)
    if sees:
        if not spotted and g.alert_cd<=0:
            g.sound.emit("alert")
            g.alert_cd=3
        chase(g.player,z,4.1)
    spotted=sees
    memory-=dt
    pounding=-1
    var here:int=g.plan.at(pos)
    var target:int=g.plan.at(seen)
    var crossing:=false
    var up:=false
    if memory>0:
        if z==0 and not g.trial and here<0 and target>=0 and approach_window(g,target,dt):return
        if z>0 and (target!=here or z>last_floor):
            crossing=true
            waypoint=g.plan.stair(here,z-1)
        elif z<last_floor:
            crossing=true
            up=true
            waypoint=g.plan.stair(target,z)
        else:waypoint=seen
    elif g.trial:
        waypoint=Vector2(4.2,7.3) if z==0 else g.STAIRS
    else:
        contact=0
        climbing=0
        wander(g,dt)
        return
    if crossing and pos.distance_to(waypoint)<.42:
        if climbing==0:g.sound.emit("step")
        climbing+=dt
        contact=0
        if climbing>=g.HUNTER_STAIR_TIME:
            var next_floor:=z+(1 if up else -1)
            var exit:Vector2=g.Bodies.landing(g,waypoint,next_floor,self)
            if exit.is_finite():
                z=next_floor
                pos=exit
            replan=0
            route.clear()
            climbing=0
        return
    climbing=0
    replan-=dt
    if replan<=0:
        replan=.16
        route=g.plan.routes[z].get_point_path(g.plan.cell(pos,z),g.plan.cell(waypoint,z),true)
    while route.size() and pos.distance_to(route[0])<.17:
        route.remove_at(0)
    var aim:=route[0] if route.size() else waypoint
    var move:=pos.direction_to(aim)
    var speed:=2.28 if memory>0 else 1.1
    var next:=pos+move*speed*dt
    var door:int=g.plan.door_at(next) if z==0 else -1
    if door>=0 and not g.opened[door]:
        pounding=door
        if not g.trial:memory=maxf(memory,.85)
        g.bash(door,dt)
    elif pos.distance_to(aim)>.055 and (not sees or dist>g.Bodies.GAP+.002):
        var prev:=pos
        pos=g.slide(pos,move*speed*dt,z,self,true)
        if pos.distance_squared_to(prev)<.00001 and route.size()>0:
            var pivot:Vector2=Vector2(g.plan.cell(pos,z))/g.plan.GRID
            pos=g.slide(pos,pos.direction_to(pivot)*speed*dt,z,self,true)
        heading=move
    var contact_range:bool=dist<.85
    if g.fleet.driver and z==0:
        contact_range=g.fleet.driver.touches(pos,.4) and absf(g.fleet.speed)<1.3
    if sees and contact_range and not g.on_stairs and g.vault_left<=0 and g.plan.clear(pos,g.player,z,g.opened):
        contact+=dt
    else:
        contact=maxf(0.0,contact-dt*1.65)
    if contact>=g.TOUCH_TIME:
        contact=0
        swing=.4
        g.bite()

# Target the opening only if directly approaching its outside face and the
# previous sound or sight actually led inside. Never acquire a new target here.
func approach_window(g,lot:int,dt:float) -> bool:
    var w:Vector2=g.plan.windows[lot]
    var normal:Vector2=g.plan.normals[lot]
    if (pos-w).dot(normal)<0 or (pos-w).dot(normal)>1.65 or absf((pos-w).cross(normal))>.93:return false
    var sill:=w+normal*.62
    if not g.plan.clear(pos,sill,0,g.opened):return false
    if not g.walkable(w-normal*.84,0):return false
    heading=pos.direction_to(w)
    contact=0
    if pos.distance_to(sill)>.17:
        pos=g.slide(pos,pos.direction_to(sill)*2.28*dt,0,self,true)
        return true
    memory=maxf(memory,1.5)
    if not g.homes.window_broken.has(lot):
        window_hit=lot
        g.homes.hit_window(g,lot,dt)
        return true
    vault_to=g.Bodies.window_exit(g,pos,w-normal*.84,self)
    if not vault_to.is_finite():return false
    crossing_window=lot
    vault_left=.55
    g.sound.emit("vault")
    return true
