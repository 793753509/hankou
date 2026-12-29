extends RefCounted
## Simulation in floor-plan units, independent of camera and input devices.
const Homes=preload("res://shelters.gd")
const Journal=preload("res://journal.gd")
const Trail=preload("res://trail.gd")
const Expedition=preload("res://expedition.gd")
const FRESH_ENEMIES:=109
const Plan=preload("res://district.gd")
const Enemy=preload("res://pursuer.gd")
const Bodies=preload("res://bodies.gd")
const Pack=preload("res://supplies.gd")
const HOUSE:=Rect2(0,0,8,6)
const STAIRS:=Plan.STAIR
const LANDING:=Vector2(2.36,1.32)
const STAIR_TIME:=.56
const HUNTER_STAIR_TIME:=.58
const WINDOW:=Plan.WIN
const EXIT:=Vector2(9.4,-3.16)
const DOORS:=[Vector2(3,6),Vector2(6,0)]
const BREAK_TIME:=2.5
const TOUCH_TIME:=.95
enum Phase { READY, RUNNING, ESCAPED, CAUGHT }
signal sound(clip: String)
var jobs:Expedition
var homes:Homes
var guide:Trail
var journal:=Journal.new()
var plan:=Plan.new()
var map:=plan.data
var fleet:=plan.fleet
var player:Vector2
var facing:Vector2
var level:int
var phase:Phase
var opened:Array=[]
var broken:Array=[]
var pressure:Array=[]
var elapsed:float
var climbing:float
var on_stairs:bool
var stair_latched:bool
var climbing_to:int
var tread:Vector2
var crossed:bool
var visited:bool
var vaulted:bool
var used_back:bool
var vault_left:float
var vault_from:Vector2
var vault_to:Vector2
var stride:float
var running:bool
var creeping:bool
var alert_cd:float
var step_timer:float
var exit_time:float
var message:=""
var message_time:=0.0
var interaction_cd:=0.0
var buffer:=0.0
var trial:=false
var pack:Pack
var enemies:Array[Enemy]=[]
var attack_cd:=0.0
var strike:=0.0
var strike_span:=.28
var strike_move:=-1
var strike_reach:=0.0
var contact_pending:=false
var contact_pause:=0.0
var followup:=0.0
var attack_dir:=Vector2.RIGHT
var attack_kind:=""
var attack_end:Vector2
var wounded:=0.0
var exhausted:=false
var escaped:=false
var checkpoint:=""
var autosave:=0.0
var lead:Enemy:
    get:return enemies[0]

func _init() -> void:
    reset()

func reset() -> void:
    if homes:
        homes.clear_layout(self)
        fleet.reset(plan)
    jobs=Expedition.new(plan)
    homes=Homes.new()
    guide=Trail.new()
    player=Vector2(4.0,8.16)
    facing=Vector2(-.25,-1)
    level=0
    phase=Phase.READY
    opened.clear()
    broken.clear()
    pressure.clear()
    for i in plan.doors.size():
        opened.append(i%2==0)
        broken.append(false)
        pressure.append(0.0)
    pack=Pack.new(plan)
    enemies=[Enemy.new(Vector2(.43,11.02))]
    lead.chase(player,0,5)
    if not trial:
        for pos in [Vector2(13.45,-5.4),Vector2(-9.4,-1.25),Vector2(20.1,10),Vector2(-9,17),Vector2(9.6,19.1)]:
            enemies.append(Enemy.new(pos))
        enemies.append(Enemy.new(Vector2(21.9,2.4),1))
        for patrol in map.get("patrols",[]):
            var resident:=Enemy.new(Vector2(patrol[0],patrol[1]))
            if patrol[1]< -19 or patrol[1]>28:resident.street_origin=resident.pos
            enemies.append(resident)
    elapsed=0
    climbing=0
    on_stairs=false
    stair_latched=false
    crossed=false
    visited=false
    vaulted=false
    used_back=false
    vault_left=0
    stride=0
    running=false
    creeping=false
    alert_cd=0
    step_timer=0
    exit_time=0
    message_time=0
    interaction_cd=0
    buffer=0
    attack_cd=0
    strike=0
    strike_move=-1
    contact_pending=false
    contact_pause=0
    followup=0
    wounded=0
    exhausted=false
    escaped=false
    autosave=0

static func project(p:Vector2) -> Vector2:
    return Vector2((p.x-p.y)*24,(p.x+p.y)*12)

static func unproject(p:Vector2) -> Vector2:
    return Vector2(p.y+p.x*.5,p.y-p.x*.5)

func walkable(p:Vector2,z:int) -> bool:
    if not plan.free_floor(p,z):return false
    if z!=0:return true
    var i:=plan.door_at(p)
    return i<0 or opened[i]

func slide(p:Vector2,motion:Vector2,z:int,actor:Enemy=null,steer:=false) -> Vector2:
    return Bodies.move(self,p,motion,z,actor,steer)

func repair_body_overlaps() -> bool:
    return Bodies.repair(self)

func guide_doorway(direction:Vector2) -> Vector2:
    if level!=0:return direction
    for i:int in plan.nearby_doors.get(Vector2i((player/8).floor()),[]):
        if not opened[i]:continue
        var axis:=plan.front_axis[i>>1]
        var along:=direction.dot(axis)
        var diff:=plan.doors[i]-player
        var ahead:=diff.dot(axis)
        if absf(along)<.81 or ahead*along<=0 or absf(ahead)>1.4:continue
        var lateral:=diff-axis*ahead
        if lateral.length()>.35 and lateral.length()<1.08:
            return (lateral.normalized()*.67+axis*signf(along)).normalized()
    return direction

func visible(a:Vector2,b:Vector2) -> bool:
    return level==lead.z and plan.clear(a,b,level,opened,true)

func enter_stairs(prev:Vector2) -> void:
    var i:=plan.at(player)
    if stair_latched and not Rect2(tread-Vector2(.49,1.03),Vector2(1.2,1.91)).has_point(player):
        stair_latched=false
    if stair_latched:return
    for run in plan.flights(i,level):
        var center:=plan.stair(i,run)
        if not Rect2(center-Vector2(.21,.75),Vector2(.64,1.35)).has_point(player):continue
        var forward:=facing.x<-.28 and player.x<prev.x
        var centered:=absf(player.x-center.x)<.19 and absf(facing.y)>.85
        if not (forward or centered) or player.distance_squared_to(center)>=prev.distance_squared_to(center):continue
        stair_latched=true
        tread=center
        climbing_to=level+1 if run==level else level-1
        on_stairs=true
        climbing=STAIR_TIME
        buffer=0
        sound.emit("step")
        return

func near_door() -> int:
    if level==0:
        for i:int in plan.nearby_doors.get(Vector2i((player/8).floor()),[]):
            if not broken[i] and player.distance_to(plan.doors[i])<1.42:return i
    return -1

func action() -> String:
    if fleet.driver:return "下车"
    if on_stairs or vault_left>0:return ""
    if fleet.elevated:
        var machine:=fleet.nearby(self)
        return ("骑车" if machine.two else "上车") if machine else ""
    if trial and level==0 and player.distance_to(WINDOW)<1.34:return "翻窗"
    var i:=near_door()
    if i>=0:return "关门" if opened[i] else "开门"
    if not trial and level==0:
        var win:=homes.window_near(self)
        if win>=0 and homes.can_vault(self,win):return "翻窗"
    if trial:return ""
    var key:=pack.nearby(self)
    if key!="":return "搜身" if key.begins_with("pocket/") else "拾取"
    var vehicle:=fleet.nearby(self)
    if vehicle:return "骑车" if vehicle.two else "上车"
    return jobs.action(self)

func notify_player(s:String,duration:=1.25) -> void:
    message=s
    message_time=duration

func interact() -> void:
    var act:=action()
    if act.is_empty() or interaction_cd>0:return
    buffer=0
    interaction_cd=.33
    match act:
        "上车","骑车":fleet.enter(self)
        "下车":fleet.leave(self)
        "修复","拆取","取件","进行中":
            jobs.operate(self)
        "拾取","搜身":
            var key:=pack.nearby(self)
            var uid:String=pack.containers[key][2][0]
            if pack.take(Pack.PLAYER,key,uid,self):
                notify_player("获得"+Pack.NAMES[pack.kind(uid)])
                sound.emit("pick")
                guide.tick(self,0)
                save_game()
            else:notify_player("背包已满")
        "翻窗":
            if not trial:
                homes.start_vault(self,homes.window_near(self))
                return
            vault_to=Bodies.window_exit(self,player,WINDOW+Vector2(.84 if player.x<8 else -.84,0))
            if not vault_to.is_finite():
                notify_player("窗边被挡住了")
                return
            vault_from=player
            vault_left=.36
            vaulted=true
            sound.emit("vault")
            noise(6.4)
        _:
            var i:=near_door()
            var entry:=plan.doors[i]
            if opened[i]:
                for e in enemies:
                    if e.hp>0 and e.z==0 and plan.door_at(e.pos)==i:
                        notify_player("门口被挡住了")
                        return
                if plan.door_at(player)==i:
                    var normal:Vector2=plan.front_axis[i>>1]
                    var side:=signf((player-entry).dot(normal))
                    if side==0:side=1 if facing.dot(normal)>=0 else -1
                    var clear_pos:=entry+normal*side*.45
                    if not walkable(clear_pos,level) or not Bodies.free_at(clear_pos,Bodies.obstacles(self,level)):
                        notify_player("门口被挡住了")
                        return
                    player=clear_pos
            opened[i]=not opened[i]
            sound.emit("door")
            noise(4.7)
            for e in enemies:e.replan=0
            save_game()

func bash(door:int,dt:float) -> void:
    if broken[door]:return
    if not trial:homes.knock(self,door)
    var old:=float(pressure[door])
    pressure[door]+=dt
    if old==0 or int(old*2.8)!=int(pressure[door]*2.8):sound.emit("knock")
    if pressure[door]>=(BREAK_TIME if trial else homes.strength(door)):
        opened[door]=true
        broken[door]=true
        homes.reinforced.erase(door)
        notify_player("门被撞开了")
        sound.emit("door")
        save_game()

func noise(radius:float) -> void:
    if fleet.elevated:return
    for e in enemies:
        if e.hp<=0:continue
        var gap:=e.pos.distance_to(player)+absi(e.z-level)*4.0
        if (e.z==level or radius>10) and gap<radius:
            e.chase(player,level,12.0 if radius>10 else 3.8)

func bite() -> void:
    if phase!=Phase.RUNNING:return
    if not trial:
        if homes.protection>0:return
        homes.protection=1.0
    pack.hp=maxf(0,pack.hp-18)
    wounded=.32
    sound.emit("impact")
    if trial:
        phase=Phase.CAUGHT
        sound.emit("caught")
    elif pack.hp<=0:
        sound.emit("caught")
        homes.respawn(self)

func closest(reach:float,arc:=Vector2.ZERO) -> Enemy:
    var result:Enemy=null
    for e in enemies:
        var dist:=player.distance_to(e.pos)
        if e.hp<=0 or e.z!=level or e.climbing>0 or dist>reach:continue
        if not arc.is_zero_approx() and arc.dot(player.direction_to(e.pos))<.54:continue
        if not plan.clear(player,e.pos,level,opened):continue
        result=e
        reach=dist
    return result

func attack(push:bool) -> void:
    if fleet.elevated or fleet.driver or trial or attack_cd>0 or on_stairs or vault_left>0 or phase>=Phase.ESCAPED:return
    phase=Phase.RUNNING
    var weapon:=pack.current()
    if weapon=="gun" and not push and pack.ammo()==0:
        pack.weapon=""
        weapon=""
        notify_player("子弹用完，改用近战")
    var shoot:=not push and weapon=="gun"
    var cost:=2.0 if shoot else (8.0 if push else 6.0)
    if pack.stamina<cost and not shoot:
        notify_player("体力不足，慢走恢复",.5)
        return
    var reach:=8.5 if shoot else (1.73 if weapon in ["bar","wrench","club"] and not push else 1.31)
    var target:=closest(reach)
    attack_dir=player.direction_to(target.pos) if target else facing
    if attack_dir.is_zero_approx():attack_dir=facing
    attack_end=target.pos if target else player+attack_dir*reach
    attack_kind="push" if push else weapon
    pack.stamina=maxf(0,pack.stamina-cost)
    facing=attack_dir
    strike_reach=reach
    contact_pause=0
    if shoot:
        attack_cd=.43
        strike_span=.28
        strike=strike_span
        contact_pending=false
        pack.spend_round()
        noise(24)
        sound.emit("shot")
        if target:
            target.hit(120,attack_dir*2.65)
            if target.hp<=0:jobs.pockets(self,enemies.find(target))
        if pack.ammo()==0:
            pack.weapon=""
            notify_player("子弹用完，改用近战")
        save_game()
        return
    # Thumb held down chains a quick opener, a hook and a heavier finish.
    # Re-aim at contact only inside the visible sweep. Stepping away dodges it.
    strike_move=(strike_move+1)%3
    if followup<=0 and target and target.pos.distance_to(player)<.72 and strike_move==0:
        strike_move=1
    var duration:float={"":.326,"bar":.407,"club":.47,"wrench":.397,"scissors":.31,"push":.283}[attack_kind]
    strike_span=duration*[.96,1.04,1.22][strike_move]
    strike=strike_span
    attack_cd=.54 if push else strike_span+.024
    followup=attack_cd+.32
    contact_pending=true
    noise(3.0 if push else 4.5)
    sound.emit("swing")

func hit_frame() -> void:
    contact_pending=false
    if fleet.driver or fleet.elevated or vault_left>0 or on_stairs or homes.sleeping:return
    var e:=closest(strike_reach,attack_dir)
    if not e:return
    attack_end=e.pos
    var dir:=player.direction_to(e.pos)
    var push:=attack_kind=="push"
    var impulse:=6.4 if push else (3.65 if strike_move==2 else 2.65)
    var lateral:=.0 if push else (.19 if strike_move==1 else -.075)
    e.hit(0 if push else Pack.DAMAGE[attack_kind],dir.rotated(lateral)*impulse)
    e.heading=-dir
    sound.emit("impact")
    contact_pause=.042 if strike_move==2 else .023
    if e.hp<=0:
        jobs.pockets(self,enemies.find(e))
        save_game()

func tick_attack(dt:float) -> void:
    if strike<=0:contact_pending=false
    var step:=maxf(0,dt-contact_pause)
    contact_pause=maxf(0,contact_pause-dt)
    attack_cd=maxf(0,attack_cd-step)
    followup=maxf(0,followup-step)
    strike=maxf(0,strike-step)
    if contact_pending and strike<=strike_span*.615:hit_frame()

func advance(dt:float,intent:Vector2,pressed:bool,quiet:bool) -> void:
    if phase==Phase.READY:
        if intent.length()<.1 and (not pressed or action().is_empty()):return
        phase=Phase.RUNNING
    if phase!=Phase.RUNNING:return
    elapsed+=dt
    message_time-=dt
    alert_cd-=dt
    interaction_cd-=dt
    tick_attack(dt)
    wounded=maxf(0,wounded-dt)
    if not trial and homes.tick(self,dt):return
    buffer=.18 if pressed else buffer-dt
    creeping=quiet
    running=false
    stride=0
    var prev:=player
    if fleet.driver:
        creeping=false
        if buffer>0 and interaction_cd<=0:interact()
        else:fleet.tick(self,dt,intent)
    elif vault_left>0:
        vault_left=maxf(0,vault_left-dt)
        player=vault_from.lerp(vault_to,1.0-vault_left/.36)
    elif on_stairs:
        var before:=climbing
        climbing=maxf(0,climbing-dt)
        if before>STAIR_TIME*.5 and climbing<=STAIR_TIME*.5:sound.emit("step")
        if climbing<=0:
            on_stairs=false
            var exit:=Bodies.landing(self,tread-STAIRS+LANDING,climbing_to)
            if not exit.is_finite():
                notify_player("楼梯口被堵住了")
                return
            level=climbing_to
            player=exit
            visited=true
            for e in enemies:
                if e.hp>0 and (e.spotted or (e.memory>0 and e.pos.distance_to(tread)<5.7)):
                    e.chase(player,level,8)
            notify_player(str(level+1)+" 楼 · "+map.addresses[plan.at(player)].floors[level].title,.85)
    else:
        if intent.length()>.08:
            facing=guide_doorway(unproject(intent).normalized())
            running=not creeping and intent.length()>.74 and not exhausted
            var pace:=3.84 if running else (1.63 if creeping else 2.48)
            if strike>0:pace*=.56 if contact_pending else .8
            if level==0:
                pace*=clampf(1-(plan.land.altitude(player+facing)-plan.land.altitude(player))*.77,.63,1.06)
                player=fleet.bridge_walk(self,facing*pace*dt)
            else:player=slide(player,facing*pace*dt,level)
            stride=player.distance_to(prev)
            if stride>.0001:
                step_timer-=dt
                if step_timer<=0:
                    step_timer=.235 if running else .38
                    sound.emit("step")
                    noise(5.2 if running else (1.2 if creeping else 2.65))
                enter_stairs(prev)
        else:stair_latched=false
        if not on_stairs and buffer>0:interact()
    if level==0:
        if HOUSE.grow(-.25).has_point(player):crossed=true
        if prev.y>=0 and player.y<0 and absf(player.x-6)<1:used_back=true
    if not trial:
        pack.tick(dt,running and stride>0,attack_cd>0)
        if pack.stamina<1:exhausted=true
        elif pack.stamina>16:exhausted=false
    for e in enemies:
        # Idle distant agents keep permanent state only. Live chases cross seams.
        if not trial and e.memory<=0 and not e.spotted and e.hurt<=0 and e.pounding<0 and e.window_hit<0 and e.pos.distance_squared_to(player)>900:
            if not e.route.is_empty():e.route.clear()
            continue
        e.tick(self,dt)
    if not trial:
        jobs.tick(self,dt)
        guide.tick(self,dt)
    if not fleet.driver and crossed and level==0 and not escaped and player.distance_to(EXIT)<1.24 and phase==Phase.RUNNING:
        if lead.z==1 or lead.hp<=0 or lead.pos.distance_to(player)>3.2:
            exit_time+=dt
            if exit_time>.08:
                escaped=true
                if trial:phase=Phase.ESCAPED
                else:notify_player("穿过后巷，继续探索")
                sound.emit("safe")
        else:notify_player("追兵太近，先拉开距离",.45)
    else:exit_time=0
    autosave+=dt
    if autosave>=4:save_game()

func save_game() -> void:
    autosave=0
    journal.save(self)

# A parked vehicle or shop fixture may have moved since the last save.
# Keep valid positions exactly. Search only the same room or street and floor.
func restored_position(p:Vector2,z:int) -> Vector2:
    if walkable(p,z):return p
    var lot:=plan.at(p)
    for step in range(1,17):
        for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,
                Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
            var q:Vector2=p+dir*(step*.125)
            if plan.at(q)==lot and walkable(q,z):return q
    return p

func resume_game() -> bool:
    return journal.resume(self)
