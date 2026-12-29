extends RefCounted
## Feet live in the walkable floor plan, independent of sprite size and camera.
## The map already expands walls and fixtures by one body radius.
const Plan = preload("res://district.gd")
const DIAMETER := 2.0 * Plan.RAD
const GAP := DIAMETER + .0007
const STEP := .12

# While a vault is animated, reserve its short path at both sides of the wall.
# Sampling a chord every .05 costs at most .00058 of the clearance above.
static func reserve(feet:PackedVector2Array,a:Vector2,b:Vector2) -> void:
    var count:=maxi(1,ceili(a.distance_to(b)/.05))
    for i in count+1:
        feet.append(a.lerp(b,float(i)/count))

static func obstacles(g,z:int,actor=null) -> PackedVector2Array:
    var feet:=PackedVector2Array()
    if actor!=null and g.level==z and not g.fleet.elevated:
        if g.vault_left>0:reserve(feet,g.vault_from,g.vault_to)
        else:feet.append(g.player)
    for e in g.enemies:
        if e==actor or e.z!=z or e.hp<=0:continue
        if e.crossing_window>=0:reserve(feet,e.pos,e.vault_to)
        else:feet.append(e.pos)
    return feet

static func free_at(p:Vector2,feet:PackedVector2Array) -> bool:
    for center in feet:
        if p.distance_squared_to(center)<DIAMETER*DIAMETER:return false
    return true

# Ray vs expanded circles. Squared distances alone miss a fast crossing and a
# shallow chord that starts and ends clear on the same frame.
static func first_hit(p:Vector2,v:Vector2,feet:PackedVector2Array) -> Vector2:
    var length:=v.length()
    if length<.000001:return Vector2.INF
    var aim:=v/length
    var best:=length
    var obstacle:=Vector2.INF
    for center in feet:
        var offset:Vector2=center-p
        var ahead:=offset.dot(aim)
        if ahead<=0 or ahead>best+GAP:continue
        var cross:=offset.cross(aim)
        var chord:=GAP*GAP-cross*cross
        if chord<=0:continue
        var distance:=ahead-sqrt(chord)
        if distance<best:
            best=maxf(0,distance)
            obstacle=center
    return obstacle

static func to_contact(p:Vector2,v:Vector2,center:Vector2) -> Vector2:
    var aim:=v.normalized()
    var offset:=center-p
    var cross:=offset.cross(aim)
    var distance:=offset.dot(aim)-sqrt(maxf(0,GAP*GAP-cross*cross))
    return aim*clampf(distance,0,v.length())

static func world_step(g,p:Vector2,motion:Vector2,z:int) -> Vector2:
    var to:=p+motion
    if g.walkable(to,z):return motion
    if motion.x!=0 and g.walkable(Vector2(to.x,p.y),z):return Vector2(motion.x,0)
    if motion.y!=0 and g.walkable(Vector2(p.x,to.y),z):return Vector2(0,motion.y)
    return Vector2.ZERO

static func move(g,p:Vector2,motion:Vector2,z:int,actor=null,steer:=false) -> Vector2:
    var feet:=obstacles(g,z,actor)
    var steps:=maxi(1,ceili(motion.length()/STEP))
    for i in steps:
        var v:=motion/steps
        for pass_id in 3:
            v=world_step(g,p,v,z)
            if v.is_zero_approx():break
            var other:=first_hit(p,v,feet)
            if not other.is_finite():
                p+=v
                break
            var travel:=to_contact(p,v,other)
            if travel.length_squared()>0 and g.walkable(p+travel,z):p+=travel
            var normal:=other.direction_to(p)
            var remaining:=v-travel
            v=remaining.slide(normal)
            # A hunter stuck behind a pack mate chooses a flank. Never add
            # sideways motion to the player, knockback or direct bite contact.
            if steer and pass_id==0 and (g.level!=z or other!=g.player) and (
                    p.distance_squared_to(actor.waypoint)>.7):
                # The next grid cell is often just behind the obstruction.
                # Following its tangent changes sides every other frame.
                var tangent:=normal.orthogonal()
                if tangent.dot(actor.waypoint-p)<-.0001:tangent=-tangent
                v=tangent*maxf(v.length(),remaining.length()*.78)
                if not g.walkable(p+v,z):v=-v
    return p

# A crowded sill can give a shorter landing, but cannot let a body pass
# another, reverse sides in the same aperture or stop halfway inside the wall.
static func window_exit(g,from:Vector2,target:Vector2,actor=null) -> Vector2:
    var v:=target-from
    var other:=first_hit(from,v,obstacles(g,0,actor))
    var exit:=target if not other.is_finite() else from+to_contact(from,v,other)
    if g.plan.at(exit)!=g.plan.at(target) or not g.walkable(exit,0):return Vector2.INF
    return exit

# Choose the nearest clear standing space at the top/bottom of this flight.
# On load only, search further to unstack a crowd from an older save.
static func landing(g,point:Vector2,z:int,actor=null,rings:=6) -> Vector2:
    var feet:=obstacles(g,z,actor)
    if free_at(point,feet) and g.walkable(point,z):return point
    var lot:int=g.plan.at(point)
    for ring in range(1,rings+1):
        var count:=maxi(8,ring*4)
        for i in count:
            var candidate:=point+Vector2.from_angle(TAU*i/count)*(.125*ring)
            if not free_at(candidate,feet) or g.plan.at(candidate)!=lot:continue
            if g.walkable(candidate,z) and g.plan.clear(point,candidate,z,g.opened):
                return candidate
    return Vector2.INF

static func repair(g) -> bool:
    # The player keeps the exact saved location. Existing unobstructed actors
    # stay put, and dead actors are already on the ground.
    for e in g.enemies:
        if e.hp<=0 or free_at(e.pos,obstacles(g,e.z,e)):continue
        var point:=landing(g,e.pos,e.z,e,28)
        if not point.is_finite():return false
        e.pos=point
        e.route.clear()
        e.replan=0
        e.contact=0
    return true
