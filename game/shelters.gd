extends RefCounted
## Shelter and survival rules. References into the plan use immutable address,
## door and furniture IDs. No Nodes or viewport positions enter a checkpoint.
const HOUR_SECONDS:=25.0
const DAWN:=6.0
const SLEEP_RATE:=6.0
const BASIC_DOOR:=2.5
const STRONG_DOOR:=6.5
const BASIC_WINDOW:=1.85
const STRONG_WINDOW:=5.85
const REACH:=1.5
const STORAGE:=["kitchen","shelf","crate","fridge","meds","wardrobe","files","books","box","case","aisle","till","counter","tools","desk","radio","stove","bench",
    "pantry","tickets","luggage","cargo","ice","locker","stamp"]
const NAMES:={"table":"桌子","shelf":"木柜","kitchen":"橱柜","bed":"床","crate":"木箱","meds":"药柜",
    "cot":"诊疗床","fridge":"冰柜","till":"收银台","aisle":"货架","chair":"椅子","bench":"工作台",
    "tools":"工具柜","sofa":"沙发","wardrobe":"衣柜","plant":"盆栽","fabric":"布架","clock":"座钟",
    "case":"展柜","books":"书柜","desk":"书桌","radio":"收音机","bunk":"双层床","box":"纸箱",
    "files":"档案柜","screen":"屏风","loom":"缝纫机","piano":"钢琴","tea":"茶几","counter":"柜台",
    "rice":"米缸","wheels":"轮胎","tubs":"木桶","stove":"灶台","divider":"隔断","mirror":"镜台",
    "oil":"油架","sacks":"米袋","scale":"磅秤","basin":"洗头椅","lift":"举升架","sink":"水槽","map":"地图桌",
    "pupil":"课桌","board":"黑板","gramophone":"留声机","games":"麻将桌","pantry":"零食柜","tickets":"售票台",
    "seats":"长椅","luggage":"行李箱","reel":"缆盘","catch":"鱼摊","ice":"冰箱","cargo":"货箱",
    "gears":"钟机","stamp":"报关桌","bell":"铜钟","locker":"铁皮柜",
    "clay":"陶坯台","pastry":"点心柜","type":"铅字台","costume":"戏服架","mail":"分信桌","velvet":"影院座椅",
    "drum":"戏鼓","boat":"木船","orchids":"花架","press":"印刷机","oven":"烤炉","beacon":"航标灯",
    "stretcher":"担架床","slots":"信格柜","camera":"相机","pool":"浴池","backdrop":"幕布","projector":"放映机"}
var claimed:={}
var reinforced:={}
var window_broken:={}
var window_strong:={}
var window_pressure:={}
var moved:={}
var alarms:={}
var day:=1
var hours:=18.5
var rank:=1
var deaths:=0
var last_bag:=""
var protection:=0.0
var sleeping:=false
var last_spawn:=-1
var slept:=0.0

func clock() -> String:
    return "%02d:%02d"%[floori(hours),floori(hours*60.0)%60]

func reject(g,reason:String) -> bool:
    g.notify_player(reason,2.3)
    return false

func finish(g,message:String,sound:="safe") -> bool:
    g.guide.tick(g,0)
    g.notify_player(message,2.4)
    g.sound.emit(sound)
    g.save_game()
    return true

func occupied(g,lot:int) -> int:
    for enemy in g.enemies:
        if enemy.hp>0 and g.plan.at(enemy.pos)==lot:return enemy.z
    return -1

func status(g,lot:int) -> String:
    if not claimed.has(lot):return "未登记"
    if occupied(g,lot)>=0:return "失守"
    if alarms.has(lot):return "围攻"
    for e in g.enemies:
        if e.hp<=0 or e.z!=0:continue
        if (e.pounding>>1)==lot or e.window_hit==lot:return "围攻"
        if e.memory<=0 or g.plan.at(e.seen)!=lot:continue
        var shell:Rect2=g.plan.lots[lot]
        if e.pos.distance_to(e.pos.clamp(shell.position,shell.end))<2.25:return "围攻"
    return "安全"

func ready(g,lot:int) -> bool:
    return not g.trial and lot>=0 and not sleeping and not g.on_stairs and g.vault_left<=0 and g.pack.hp>0

func claim(g) -> bool:
    var lot:int=g.plan.at(g.player)
    if not ready(g,lot):return reject(g,"请先进入一栋建筑")
    var floor_id:=occupied(g,lot)
    if floor_id>=0:return reject(g,"%d 楼还有动静，先清理整栋楼"%(floor_id+1))
    if claimed.has(lot):return reject(g,"这里已经登记过了")
    # Keep a ground-floor return point even when the player registers upstairs.
    var dest:=home_point(g,lot,g.player if g.level==0 else g.plan.lots[lot].get_center(),false)
    if not dest.is_finite():return reject(g,"请给一楼留出通道")
    claimed[lot]=dest
    rank=mini(6,rank+1)
    g.phase=g.Phase.RUNNING
    return finish(g,"已安家 · "+str(g.map.addresses[lot].name))

func window(g,i:int) -> Vector2:
    return g.plan.windows[i]

func window_near(g) -> int:
    if g.level!=0 or g.on_stairs or g.vault_left>0:return -1
    for i in g.plan.windows.size():
        if g.player.distance_to(window(g,i))<1.34:return i
    return -1

func can_vault(g,i:int) -> bool:
    if i<0 or i!=window_near(g):return false
    var w:=window(g,i)
    var side:float=1.0 if (g.player-w).dot(g.plan.normals[i])<0 else -1.0
    var origin:Vector2=w-g.plan.normals[i]*(side*.84)
    var landing:Vector2=w+g.plan.normals[i]*(side*.84)
    return g.walkable(landing,0) and g.plan.clear(g.player,origin,0,g.opened) and (
        g.Bodies.window_exit(g,g.player,landing).is_finite())

func start_vault(g,i:int) -> bool:
    if not can_vault(g,i):return reject(g,"窗边被挡住了")
    var w:=window(g,i)
    g.vault_from=g.player
    g.vault_to=g.Bodies.window_exit(g,g.player,w+g.plan.normals[i]*(.84 if (g.player-w).dot(g.plan.normals[i])<0 else -.84))
    g.vault_left=.36
    g.vaulted=true
    g.sound.emit("vault")
    g.noise(6.4)
    return true

func strength(door:int) -> float:
    return STRONG_DOOR if reinforced.has(door) else BASIC_DOOR

func window_strength(lot:int) -> float:
    return STRONG_WINDOW if window_strong.has(lot) else BASIC_WINDOW

func fortify(g) -> bool:
    var lot:int=g.plan.at(g.player)
    if not ready(g,lot) or not claimed.has(lot):return reject(g,"先把这里登记为安全屋")
    if g.level!=0:return reject(g,"请到一楼门窗旁")
    var d:=lot*2
    if g.player.distance_to(g.plan.doors[d+1])<g.player.distance_to(g.plan.doors[d]):d+=1
    var glass:float=g.player.distance_to(window(g,lot))
    var door:float=g.player.distance_to(g.plan.doors[d])
    if minf(door,glass)>2.05:return reject(g,"请再靠近门或窗")
    if glass<door:
        if window_strong.has(lot) and window_pressure.get(lot,0.0)==0:return reject(g,"这扇窗已加固")
        for e in g.enemies:
            if e.hp>0 and (e.window_hit==lot or e.crossing_window==lot):return reject(g,"窗外有动静，暂时无法加固")
        window_strong[lot]=true
        window_broken.erase(lot)
        window_pressure.erase(lot)
        return finish(g,"窗闩已加固 · 仍可翻窗","door")
    if reinforced.has(d) and not g.broken[d] and g.pressure[d]==0:return reject(g,"这扇门已加固")
    if g.plan.door_at(g.player)==d:return reject(g,"请离开门槛再加固")
    for e in g.enemies:
        if e.hp>0 and e.z==0 and (e.pounding==d or g.plan.door_at(e.pos)==d):return reject(g,"门口被挡住了")
    reinforced[d]=true
    g.broken[d]=false
    g.pressure[d]=0.0
    g.opened[d]=false
    return finish(g,"门闩已加固 · 可照常开关","door")

func alarm(g,lot:int) -> void:
    var first:=not alarms.has(lot)
    alarms[lot]=3.5
    if lot==g.plan.at(g.player) and (first or sleeping):
        sleeping=false
        g.notify_player("有撞击声！留意一楼门窗",2.5)

func knock(g,door:int) -> void:
    alarm(g,door>>1)

func hit_window(g,lot:int,dt:float) -> void:
    var pressure:float=window_pressure.get(lot,0.0)
    if pressure==0 or int(pressure*2.8)!=int((pressure+dt)*2.8):g.sound.emit("knock")
    window_pressure[lot]=pressure+dt
    alarm(g,lot)
    if window_pressure[lot]<window_strength(lot):return
    window_broken[lot]=true
    window_strong.erase(lot)
    g.sound.emit("door")
    if g.plan.at(g.player)==lot:g.notify_player("窗被砸开了，快离开",2.0)
    g.save_game()

func sleep(g) -> bool:
    if g.jobs.defending>=0 or g.jobs.work!="":return reject(g,"先完成手头的行动")
    if g.jobs.ringing>0:return reject(g,"响罐还在响")
    var lot:int=g.plan.at(g.player)
    if not ready(g,lot) or not claimed.has(lot):return reject(g,"先找一处登记过的住处")
    if DAWN<=hours and hours<18.0:return reject(g,"天还亮着，18 点后可以睡觉")
    if occupied(g,lot)>=0:return reject(g,"屋内有丧尸，无法睡觉")
    if alarms.has(lot):return reject(g,"等门窗外安静下来再睡")
    sleeping=true
    slept=0
    g.phase=g.Phase.RUNNING
    g.buffer=0
    g.stride=0
    return finish(g,"休息至清晨")

func wake(g) -> bool:
    if not sleeping:return false
    sleeping=false
    return finish(g,"提前醒来","step")

func advance_time(delta:float) -> void:
    hours+=delta
    if hours>=24:
        hours-=24
        day+=1
        rank=mini(6,rank+1)

func tick(g,dt:float) -> bool:
    protection=maxf(0,protection-dt)
    if not alarms.is_empty():
        for lot in alarms.keys():
            alarms[lot]-=dt
            if alarms[lot]<=0:alarms.erase(lot)
    if not sleeping:
        advance_time(dt/HOUR_SECONDS)
        if not g.running and g.attack_cd<=0 and g.pack.food>0:
            g.pack.stamina=minf(100,g.pack.stamina+(rank-1)*dt)
        return false
    # Night advances quickly. Hunters still approach in collision-safe
    # increments so the very first knock ends sleep before the breach.
    var here:int=g.plan.at(g.player)
    g.stride=0
    g.running=false
    g.strike=0
    var step_count:=maxi(1,ceili(dt*480))
    for n in step_count:
        var step:=8.0*dt/step_count
        for e in g.enemies:
            if e.hp<=0:continue
            e.tick(g,step)
            if not sleeping or (g.plan.at(e.pos)==here and e.hp>0):
                alarm(g,here)
                g.save_game()
                return true
    var until:=DAWN-hours
    if until<=0:until+=24
    var delta:=minf(until,dt*SLEEP_RATE)
    advance_time(delta)
    slept+=delta
    if until<=delta:
        hours=DAWN
        sleeping=false
        g.pack.hp=minf(100,g.pack.hp+60)
        g.pack.stamina=100
        g.exhausted=false
        g.pack.food=maxf(0,g.pack.food-minf(30,slept*2))
        finish(g,"天亮了 · 已恢复生命和体力")
    return true

func fixture_kind(g,index:int) -> String:
    var item:Array=g.plan.props[index]
    if item[0]==0 and index<8:return g.map.objects[index][1]
    return str(item[2]).trim_prefix("obj_")

func furniture_name(g,index:int) -> String:
    if index<0 or index>=g.plan.props.size():return "靠近家具"
    return NAMES.get(fixture_kind(g,index),"家具")

func reach(g,index:int) -> float:
    var prop:Array=g.plan.props[index]
    var r:Rect2=prop[3]
    var p:Vector2=g.player.clamp(r.position,r.end)
    var gap:float=g.player.distance_to(p)
    if gap>REACH or not g.plan.clear(g.player,p.move_toward(g.player,.04),g.level,g.opened):return INF
    return gap

func closest_fixture(g,storage:bool) -> int:
    var lot:int=g.plan.at(g.player)
    if lot<0:return -1
    var found:=-1
    var best:=1.031 if storage else REACH+.01
    for i in g.plan.props.size():
        var prop:Array=g.plan.props[i]
        if prop[0]!=lot or prop[1]!=g.level:continue
        if storage and not g.pack.containers.has(prop[4]) and not fixture_kind(g,i) in STORAGE:continue
        var gap:=reach(g,i)
        if gap<best:
            found=i
            best=gap
    return found

func furniture(g) -> int:
    return closest_fixture(g,false)

func cabinet(g) -> String:
    var index:=closest_fixture(g,true)
    return "" if index<0 else g.plan.props[index][4]

func stock(g) -> Array:
    var key:=cabinet(g)
    return g.pack.containers[key][2].duplicate() if g.pack.containers.has(key) else []

func store(g,uid:String) -> bool:
    var lot:int=g.plan.at(g.player)
    if not ready(g,lot) or not claimed.has(lot):return reject(g,"请先登记住所")
    var key:=cabinet(g)
    if key.is_empty():return reject(g,"请靠近柜子或货架")
    if not uid in g.pack.bag:return reject(g,"先选择背包里的物品")
    if not g.pack.containers.has(key):
        var p:Array=g.plan.props[g.plan.fixture_ids[key]]
        g.pack.containers[key]=[p[3],p[1],[],p[0]]
    if not g.pack.deposit(g.pack.PLAYER,key,uid,g):return reject(g,"柜子已满或不在身边")
    return finish(g,"已存入"+str(g.pack.NAMES[g.pack.kind(uid)]),"pick")

func withdraw(g,uid:String) -> bool:
    var lot:int=g.plan.at(g.player)
    if not ready(g,lot) or not claimed.has(lot):return reject(g,"请先登记住所")
    var key:=cabinet(g)
    if not uid in stock(g):return reject(g,"这件物品不在柜内")
    if not g.pack.take(g.pack.PLAYER,key,uid,g):return reject(g,"背包已满")
    return finish(g,"已取出"+str(g.pack.NAMES[g.pack.kind(uid)]),"pick")

func placement_ok(g,index:int,rect:Rect2) -> bool:
    var prop:Array=g.plan.props[index]
    var lot:int=prop[0]
    var z:int=prop[1]
    var bounds:Rect2=g.plan.lots[lot]
    var clearance:=rect.grow(g.plan.RAD)
    for corner in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]:
        if not g.plan.contains(lot,corner,.14):return false
    if not bounds.grow(-.09).encloses(rect) or clearance.has_point(g.player):return false
    for other in g.plan.props:
        if other[0]!=lot or other[1]!=z or other[4]==prop[4]:continue
        if rect.grow(.02).intersects(other[3]):return false
    for e in g.enemies:
        if e.hp>0 and e.z==z and clearance.has_point(e.pos):return false
    for key:String in g.pack.containers:
        if not key.begins_with("drop/"):continue
        var c:Array=g.pack.containers[key]
        if c[1]==z and not c[2].is_empty() and clearance.intersects(c[0]):return false
    if z==0:
        for d in [lot*2,lot*2+1]:
            if rect.intersects(Rect2(g.plan.doors[d]-Vector2(.85,1.2),Vector2(1.7,2.4))):return false
        if rect.intersects(Rect2(window(g,lot)-Vector2(1.25,.56),Vector2(1.25,1.12))):return false
    for flight in g.plan.flights(lot,z):
        var stair:Vector2=g.plan.stair(lot,flight)
        if rect.intersects(Rect2(stair-Vector2(1.5,.82),Vector2(2.35,1.63))):return false
    return true

# Test the actual navigation cells after a proposed move. A route outside and
# back in via another door must not disguise a barricade across a narrow room.
func connected(g,lot:int,z:int) -> bool:
    var grid:AStarGrid2D=g.plan.routes[z]
    var area:Rect2i=g.plan.cells(g.plan.lots[lot].grow(-.28))
    var seed:Vector2i=g.plan.cell(g.player,z)
    var stack:Array[Vector2i]=[seed]
    var seen:={seed:true}
    while not stack.is_empty():
        var pos:Vector2i=stack.pop_back()
        for step:Vector2i in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
            var next:=pos+step
            if seen.has(next) or not area.has_point(next) or grid.is_point_solid(next):continue
            if not g.plan.contains(lot,Vector2(next)/g.plan.GRID,.1):continue
            seen[next]=true
            stack.append(next)
    var points:Array[Vector2]=[]
    if z==0:
        points.append(g.plan.doors[lot*2]-g.plan.front_axis[lot]*.84)
        points.append(g.plan.doors[lot*2+1]+g.plan.front_axis[lot]*.84)
        points.append(window(g,lot)-g.plan.normals[lot]*.84)
    for flight in g.plan.flights(lot,z):
        var stair:Vector2=g.plan.stair(lot,flight)
        points.append(stair)
        points.append(stair+Vector2(.51,0))
    for p in points:
        if not g.plan.free_floor(p,z) or not seen.has(g.plan.cell(p,z)):return false
    for c in g.pack.containers.values():
        if c[3]!=lot or c[1]!=z:continue
        var box:Rect2=c[0]
        var around:Rect2i=g.plan.cells(box.grow(1.03))
        var reachable:=false
        for x in range(around.position.x,around.end.x):
            for y in range(around.position.y,around.end.y):
                var cell:=Vector2i(x,y)
                if not seen.has(cell):continue
                var point:Vector2=Vector2(cell)/g.plan.GRID
                var near:=point.clamp(box.position,box.end)
                if point.distance_to(near)<=1.03 and g.plan.clear(point,near.move_toward(point,.04),z,g.opened):
                    reachable=true
                    break
            if reachable:break
        if not reachable:return false
    return true

func move(g,dir:Vector2,index:=-1) -> bool:
    var lot:int=g.plan.at(g.player)
    if not ready(g,lot) or not claimed.has(lot):return reject(g,"先把这里登记为安全屋")
    if index==-1:index=furniture(g)
    if index<0 or index>=g.plan.props.size():return reject(g,"请靠近要搬的家具")
    var p:Array=g.plan.props[index]
    if p[0]!=lot or p[1]!=g.level or not is_finite(reach(g,index)):return reject(g,"离家具太远了")
    if not dir.is_finite() or dir.is_zero_approx():return false
    var delta:=Vector2(signf(dir.x),0) if absf(dir.x)>absf(dir.y) else Vector2(0,signf(dir.y))
    var before:Rect2=p[3]
    var after:=Rect2(before.position+delta*.5,before.size)
    if not placement_ok(g,index,after):return reject(g,"位置被占用，或挡住了出入口")
    var key:String=p[4]
    g.plan.position_fixture(index,after)
    if g.pack.containers.has(key):g.pack.containers[key][0]=after
    if not connected(g,lot,g.level):
        g.plan.position_fixture(index,before)
        if g.pack.containers.has(key):g.pack.containers[key][0]=before
        return reject(g,"请给出入口、楼梯和柜子留一条路")
    for e in g.enemies:e.replan=0
    if after.is_equal_approx(g.plan.original[key]):moved.erase(key)
    else:moved[key]=after
    g.noise(5.8)
    return finish(g,"已搬动"+furniture_name(g,index),"step")

# Pick exact floor-plan standing points. Closing an ordinary door does not
# disconnect the graph because a returning survivor can unlatch either face.
func home_point(g,lot:int,preferred:Vector2,safe:bool) -> Vector2:
    var r:Rect2=g.plan.lots[lot]
    var best:=Vector2.INF
    var gap:=INF
    for i in range(2,ceili(r.size.x*2)-1):
        for j in range(2,ceili(r.size.y*2)-1):
            var p:Vector2=r.position+Vector2(i,j)*.5
            var d:=p.distance_squared_to(preferred)
            if d>=gap or not g.plan.contains(lot,p,.35) or not g.walkable(p,0):continue
            if g.plan.count(lot)>1 and p.distance_to(g.plan.stair(lot,0))<1.18:continue
            if safe and not safe_distance(g,p,3.5):continue
            gap=d
            best=p
    return best

func safe_distance(g,p:Vector2,radius:float) -> bool:
    for e in g.enemies:
        if e.hp>0 and e.z==0 and p.distance_squared_to(e.pos)<radius*radius:return false
    return true

func route_cost(g,a:Vector2,b:Vector2,z:int) -> float:
    var grid:AStarGrid2D=g.plan.routes[z]
    var start:Vector2i=g.plan.cell(a,z)
    var end:Vector2i=g.plan.cell(b,z)
    if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(end):return INF
    var path:=grid.get_point_path(start,end)
    if path.is_empty():return INF
    var distance:=a.distance_to(path[0])+b.distance_to(path[-1])
    for j in range(1,path.size()):distance+=path[j-1].distance_to(path[j])
    return distance

func nearest_home(g,from:Vector2,floor_id:int) -> int:
    # Every route up to the lost bag uses the same stair flights. Reject
    # inaccessible landings before comparing door-to-door routes at ground level.
    var cost:=0.0
    if floor_id>0:
        var lot:int=g.plan.at(from)
        if lot<0 or floor_id>=g.plan.count(lot):return -1
        for z in range(floor_id,0,-1):
            var end:Vector2=g.plan.stair(lot,z-1)
            cost+=route_cost(g,from,end,z)+1.4
            from=end+Vector2(.51,0)
    var best:=-1
    var shortest:=INF
    for k:int in claimed:
        if status(g,k)!="安全":continue
        var spawn:=home_point(g,k,claimed[k],true)
        if not spawn.is_finite():continue
        var distance:=cost+route_cost(g,from,spawn,0)
        if distance<shortest:
            shortest=distance
            best=k
    return best

func fallback(g,from:Vector2) -> Vector2:
    # Rings first favor a nearby unseen street with two clear ways out.
    # Do not move crowds or silently mend a broken door to make a spawn.
    var last_resort:=Vector2.INF
    for radius in range(2,ceili(g.plan.block.size.length())+1,2):
        var samples:=radius*5
        for n in samples:
            var p:Vector2=(from+Vector2.from_angle(TAU*n/samples)*radius).snapped(Vector2(.25,.25))
            if g.plan.at(p)>=0 or not g.walkable(p,0) or not safe_distance(g,p,6.0):continue
            var exits:=0
            for dir:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
                var q:=p+dir*1.45
                if g.walkable(q,0) and g.plan.clear(p,q,0,g.opened):exits+=1
            if exits<2:continue
            if not last_resort.is_finite():last_resort=p
            if safe_distance(g,p,9.5) and is_finite(route_cost(g,from,p,0)):return p
        if radius>=24 and last_resort.is_finite():break
    return last_resort if last_resort.is_finite() else g.restored_position(Vector2(4,8.16),0)

func respawn(g) -> void:
    if g.fleet.driver:g.fleet.leave(g,true)
    g.jobs.abort(g)
    deaths+=1
    sleeping=false
    var at:Vector2=g.vault_from if g.vault_left>0 else g.player
    var level:int=g.level
    var dropped:String=g.pack.drop_bag(g)
    if not dropped.is_empty():last_bag=dropped
    last_spawn=nearest_home(g,at,level)
    var where:="巷口临时落脚点"
    if last_spawn>=0:
        g.player=home_point(g,last_spawn,claimed[last_spawn],true)
        where=g.map.addresses[last_spawn].name
    else:
        g.player=fallback(g,at)
    g.level=0
    g.fleet.elevated=false
    g.pack.hp=100
    g.pack.stamina=100
    g.pack.food=maxf(g.pack.food,30)
    g.phase=g.Phase.RUNNING
    g.on_stairs=false
    g.stair_latched=false
    g.vault_left=0
    g.climbing=0
    g.exhausted=false
    g.wounded=0
    g.running=false
    g.stride=0
    g.buffer=0
    g.strike=0
    g.attack_cd=0
    g.interaction_cd=.35
    protection=5
    g.repair_body_overlaps()
    g.notify_player("在%s复活"%where+(" · 背包留在%d楼"%(level+1) if not dropped.is_empty() else ""),5)
    g.save_game()

func clear_layout(g) -> void:
    for key in moved:
        if g.plan.fixture_ids.has(key):
            g.plan.position_fixture(g.plan.fixture_ids[key],g.plan.original[key])
    g.plan.clear_road()

func save_data() -> Dictionary:
    return {"claimed":claimed,"reinforced":reinforced,"window_broken":window_broken,
        "window_strong":window_strong,"window_pressure":window_pressure,"moved":moved,
        "alarms":alarms,"day":day,"hours":hours,"rank":rank,"deaths":deaths,
        "last_bag":last_bag,"protection":protection,"sleeping":sleeping,"slept":slept,
        "last_spawn":last_spawn}

func restore(g,data:Dictionary) -> bool:
    if data.is_empty():return true
    var expected:=save_data()
    for key in expected:
        if not data.has(key) or typeof(data[key])!=typeof(expected[key]):return false
    if data.day<1 or not is_finite(data.hours) or data.hours<0 or data.hours>=24:return false
    if data.rank<1 or data.rank>6 or data.deaths<0 or not is_finite(data.protection):return false
    for key in ["claimed","reinforced","window_broken","window_strong","window_pressure","alarms"]:
        var limit:int=g.plan.doors.size() if key=="reinforced" else g.plan.lots.size()
        for k in data[key]:
            if not k is int or k<0 or k>=limit:return false
            var value:Variant=data[key][k]
            if key=="claimed":
                if not value is Vector2 or not g.plan.contains(k,value):return false
            elif key=="window_pressure" or key=="alarms":
                if not value is float or not is_finite(value) or value<0:return false
            elif not value is bool:return false
    for uid in data.moved:
        if not g.plan.fixture_ids.has(uid):return false
        var p:Array=g.plan.props[g.plan.fixture_ids[uid]]
        var rect:Variant=data.moved[uid]
        if not rect is Rect2 or rect.size!=g.plan.original[uid].size:return false
        if not g.plan.lots[p[0]].encloses(rect):return false
    clear_layout(g)
    for key in expected:set(key,data[key])
    for uid in moved:
        g.plan.position_fixture(g.plan.fixture_ids[uid],moved[uid])
        if g.pack.containers.has(uid):g.pack.containers[uid][0]=moved[uid]
    return true
