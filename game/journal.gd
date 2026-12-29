extends RefCounted
## One atomic checkpoint per world. A numbered actor owns the bag, not its contents'
## world copies. Retain the previous readable generation even after recovery.
const VERSION:=6
const HEADER:=0x484b3301
const LIMIT:=8388608
const PERSONAL:=["rank","deaths","protection","last_bag"]
var recovered:=false
var blocked:=false
var migrated:=false
var generation:=0

func snapshot(g) -> Dictionary:
    var records:=[]
    for e in g.enemies:
        records.append([e.pos,e.z,e.hp,e.seen,e.last_floor,e.memory,e.heading,e.contact,e.pounding,e.window_hit])
    var home:Dictionary=g.homes.save_data()
    var actor:={"pos":g.vault_from if g.vault_left>0 else g.player,"level":g.level,
        "facing":g.facing,"bag":g.pack.bag,"weapon":g.pack.weapon,"hp":g.pack.hp,
        "stamina":g.pack.stamina,"food":g.pack.food,"guide":g.guide.save_data()}
    for key in PERSONAL:
        if home.has(key):actor[key]=home[key];home.erase(key)
    var world:={"fleet":g.fleet.save_data(),"items":g.pack.items,"containers":g.pack.containers,"next_drop":g.pack.next_drop,
        "opened":g.opened,"broken":g.broken,"pressure":g.pressure,"enemies":records,
        "elapsed":g.elapsed,"homes":home,"expedition":g.jobs.save_data(),"phase":g.phase,"crossed":g.crossed,"escaped":g.escaped}
    return {"version":VERSION,"generation":generation+1,"actors":{g.pack.PLAYER:actor},"world":world}

func save(g) -> void:
    var path:String=g.checkpoint
    if g.trial or path.is_empty() or blocked:return
    var state:=snapshot(g)
    var payload:=var_to_bytes(state)
    var tmp:=path+".tmp"
    var f:=FileAccess.open(tmp,FileAccess.WRITE)
    if not f:
        g.notify_player("存档失败，请检查可用空间")
        return
    f.store_32(HEADER)
    f.store_32(payload.size())
    f.store_32(hash(payload))
    f.store_buffer(payload)
    f.flush()
    var err:=f.get_error()
    f.close()
    if err==OK and FileAccess.get_file_as_bytes(tmp).size()!=payload.size()+12:err=ERR_FILE_CORRUPT
    if err==OK and not recovered and FileAccess.file_exists(path):
        err=DirAccess.rename_absolute(path,path+".bak")
    if err==OK:err=DirAccess.rename_absolute(tmp,path)
    if err!=OK:
        g.notify_player("未写入新进度，已保留上次存档")
        return
    generation=state.generation
    recovered=false

func read_record(path:String) -> Variant:
    if not FileAccess.file_exists(path):return null
    var f:=FileAccess.open(path,FileAccess.READ)
    if not f or f.get_length()<8 or f.get_length()>LIMIT:return null
    var header:=f.get_32()
    if header==HEADER:
        if f.get_length()<13:return null
        var size:=f.get_32()
        var check:=f.get_32()
        if size!=f.get_length()-12:return null
        var bytes:=f.get_buffer(size)
        if hash(bytes)!=check:return null
        return bytes_to_var(bytes)
    # 0.2.x used FileAccess.store_var without a header.
    if header!=f.get_length()-4:return null
    return bytes_to_var(f.get_buffer(header))

func upgrade(g,s:Array) -> Dictionary:
    if s.size()!=13 or s[0]!=2 or not s[4] is Array or s[4].size()!=8:return {}
    var p:Array=s[4]
    if not (p[0] is Dictionary and p[1] is Dictionary and p[2] is Array):return {}
    if not (s[5] is Array and s[6] is Array and s[7] is Array and s[8] is Array):return {}
    if s[5].size()!=18 or s[6].size()!=18 or s[7].size()!=18 or s[8].size()!=7:return {}
    # Only NEW fixture ids get starter stock. An existing empty shelf stays empty.
    var initial:=snapshot(g)
    var w:Dictionary=initial.world
    var a:Dictionary=initial.actors[g.pack.PLAYER]
    a.merge({"pos":s[1],"level":s[2],"facing":s[3],"bag":p[2],"weapon":p[3],
        "hp":p[4],"stamina":p[5],"food":p[6]},true)
    for key in w.containers:
        if not p[1].has(key):
            p[1][key]=w.containers[key]
            for uid in w.containers[key][2]:p[0][uid]=w.items[uid]
    w.merge({"items":p[0],"containers":p[1],"next_drop":p[7],"elapsed":s[9],
        "crossed":s[10],"escaped":s[11],"phase":s[12]},true)
    w.opened=s[5]+w.opened.slice(18)
    w.broken=s[6]+w.broken.slice(18)
    w.pressure=s[7]+w.pressure.slice(18)
    w.enemies=s[8]+w.enemies.slice(7)
    return initial

# v3 had 17 addresses, 34 doors and 13 residents. Only append new lots.
func expand(g,s:Dictionary) -> Dictionary:
    if not s.get("world") is Dictionary:return {}
    var w:Dictionary=s.world
    if not w.get("items") is Dictionary or not w.get("containers") is Dictionary:return {}
    var baseline:Dictionary=snapshot(g).world
    for field in ["enemies","opened","broken","pressure"]:
        var count:=13 if field=="enemies" else 34
        if not w.get(field) is Array or w[field].size()!=count:return {}
        w[field].append_array(baseline[field].slice(count))
    for key in baseline.containers:
        var spot:Array=baseline.containers[key]
        if spot[3]<17 or w.containers.has(key):continue
        w.containers[key]=spot
        for uid in spot[2]:w.items[uid]=baseline.items[uid]
    w.expedition=baseline.expedition
    w.fleet=baseline.fleet
    s.version=VERSION
    return s

func valid(g,s:Dictionary) -> bool:
    if s.get("version")!=VERSION or not s.get("world") is Dictionary or not s.get("actors") is Dictionary:return false
    if not s.actors.get(g.pack.PLAYER) is Dictionary:return false
    var a:Dictionary=s.actors[g.pack.PLAYER]
    var w:Dictionary=s.world
    if not a.has_all(["pos","level","facing","bag","weapon","hp","food","stamina","guide"]):return false
    if not w.has_all(["items","containers","next_drop","opened","broken","pressure","enemies","elapsed","homes","phase","crossed","escaped"]):return false
    if not (a.pos is Vector2 and a.pos.is_finite() and a.facing is Vector2 and a.level is int and a.guide is Dictionary):return false
    if not g.plan.block.has_point(a.pos) or a.level<0 or (a.level>0 and a.level>=g.plan.count(g.plan.at(a.pos))):return false
    if not w.get("expedition") is Dictionary or not w.get("fleet") is Dictionary:return false
    if not (w.homes is Dictionary and w.enemies is Array and w.enemies.size()==g.enemies.size()):return false
    for e in w.enemies:
        if not e is Array or e.size()<7 or not e[0] is Vector2 or not e[3] is Vector2 or not e[6] is Vector2:return false
        if e[1]<0 or e[1]>=g.plan.routes.size():return false
    for entries in [w.opened,w.broken,w.pressure]:
        if not entries is Array or entries.size()!=g.plan.doors.size():return false
    if not (w.items is Dictionary and w.containers is Dictionary and a.bag is Array):return false
    if a.bag.size()>g.pack.CAPACITY or (a.weapon!="" and not a.weapon in a.bag):return false
    var seen:={}
    var sets:=[a.bag]
    for c in w.containers.values():
        if not c is Array or c.size()!=4 or not c[0] is Rect2 or not c[2] is Array:return false
        sets.append(c[2])
    for ids in sets:
        for uid in ids:
            if seen.has(uid) or not w.items.has(uid):return false
            var item:Variant=w.items[uid]
            if not item is Array or item.size()!=2 or not g.pack.NAMES.has(item[0]):return false
            seen[uid]=true
    return true

func apply(g,s:Dictionary) -> bool:
    var a:Dictionary=s.actors[g.pack.PLAYER]
    var w:Dictionary=s.world
    g.player=a.pos
    g.level=a.level
    g.facing=a.facing
    g.pack.restore([w.items,w.containers,a.bag,a.weapon,a.hp,a.stamina,a.food,w.next_drop])
    for key in g.plan.supplies:
        if g.pack.containers.has(key):g.pack.containers[key][0]=g.plan.supplies[key].at
    g.opened=w.opened
    g.broken=w.broken
    g.pressure=w.pressure
    for key in PERSONAL:
        if a.has(key):w.homes[key]=a[key]
    if not g.homes.restore(g,w.homes):return false
    if not g.jobs.restore(g,w.expedition):return false
    g.guide.restore(a.guide)
    if not g.fleet.restore(g.plan,w.fleet,a,migrated):return false
    if g.fleet.driver:g.player=g.fleet.driver.pos
    if not g.fleet.driver and not g.fleet.elevated:g.player=g.restored_position(g.player,g.level)
    for i in g.enemies.size():
        var e=g.enemies[i]
        var r:Array=w.enemies[i]
        e.z=r[1]
        e.pos=g.restored_position(r[0],e.z)
        e.hp=r[2]
        e.seen=r[3]
        e.last_floor=r[4]
        e.memory=r[5]
        e.heading=r[6]
        if r.size()>=10:
            e.contact=r[7]
            e.pounding=r[8]
            e.window_hit=r[9]
        if e.hp==0:e.fallen=1
    if not g.repair_body_overlaps():return false
    g.elapsed=w.elapsed
    g.crossed=w.crossed
    g.escaped=w.escaped
    g.phase=w.phase
    generation=s.get("generation",0)
    if g.phase==g.Phase.CAUGHT or g.pack.hp<=0:g.homes.respawn(g)
    return true

func resume(g) -> bool:
    if g.checkpoint.is_empty() or g.trial:return false
    blocked=false
    recovered=false
    migrated=false
    var found:=false
    for suffix in ["",".bak"]:
        var path:String=g.checkpoint+suffix
        if not FileAccess.file_exists(path):continue
        found=true
        var s:Variant=read_record(path)
        if s is Dictionary and s.get("version",0)>VERSION:
            blocked=true
            g.notify_player("存档版本较新，已暂停写入",9)
            return false
        g.reset()
        migrated=s is Array
        if migrated:s=upgrade(g,s)
        elif s is Dictionary and s.get("version")==3:
            migrated=true
            s=expand(g,s)
        elif s is Dictionary and s.get("version")==4 and s.get("world") is Dictionary:
            migrated=true
            s=extend_four(g,s)
        elif s is Dictionary and s.get("version")==5:
            migrated=true
            s=extend_five(g,s)
        recovered=suffix==".bak"
        if s is Dictionary and valid(g,s) and apply(g,s):
            if recovered:g.notify_player("已从上次完整备份恢复进度",5)
            elif migrated:g.notify_player("已接续旧存档，街区和路网已更新",4)
            return true
    if found:
        g.reset()
        blocked=true
        g.notify_player("无法恢复存档，原文件已保留",8)
    return false

func extend_four(g,s:Dictionary) -> Dictionary:
    var w:Dictionary=s.world
    if not w.get("containers") is Dictionary or not w.get("items") is Dictionary:return {}
    var baseline:Dictionary=snapshot(g).world
    for key in ["enemies","opened","broken","pressure"]:
        var length:=25 if key=="enemies" else 58
        if not w.get(key) is Array or w[key].size()!=length:return {}
        w[key].append_array(baseline[key].slice(length))
    for key in baseline.containers:
        var spot:Array=baseline.containers[key]
        if spot[3]<29 or w.containers.has(key):continue
        w.containers[key]=spot
        for uid in spot[2]:w.items[uid]=baseline.items[uid]
    w.fleet=baseline.fleet
    return relocate(g,s)

# Only the nine new addresses receive new inventory. Existing empty shelves,
# door damage and player-owned objects are not regenerated.
func extend_five(g,s:Dictionary) -> Dictionary:
    if not s.get("world") is Dictionary:return {}
    var w:Dictionary=s.world
    if not w.get("containers") is Dictionary or not w.get("items") is Dictionary:return {}
    var baseline:Dictionary=snapshot(g).world
    for field in ["opened","broken","pressure"]:
        if not w.get(field) is Array or w[field].size()!=282:return {}
        w[field].append_array(baseline[field].slice(282))
    for key in baseline.containers:
        var spot:Array=baseline.containers[key]
        if spot[3]<141 or w.containers.has(key):continue
        w.containers[key]=spot
        for uid in spot[2]:w.items[uid]=baseline.items[uid]
    return relocate(g,s)

# Translate room contents by the owner's address. When new construction
# occupies an old street, keep outdoor actors and dropped items outdoors.
func map_address(g,p:Vector2,offsets:Dictionary,owner:=-2) -> Vector2:
    if owner>=0:return p+offsets.get(owner,Vector2.ZERO)
    if owner==-2:
        for i:int in offsets:
            var delta:Vector2=offsets[i]
            if g.plan.contains(i,p+delta):return p+delta
    var lot:int=g.plan.at(p)
    if lot>=0 and lot<141 and not offsets.has(lot):return p
    if lot<0 and g.walkable(p,0):return p
    for step in range(1,33):
        for j in 24:
            var q:=p+Vector2.from_angle(j*TAU/24)*(.35*step)
            if g.plan.at(q)<0 and g.walkable(q,0):return q
    return p

func relocate(g,s:Dictionary) -> Dictionary:
    if not s.get("actors") is Dictionary or not s.actors.get(g.pack.PLAYER) is Dictionary:return {}
    var actor:Dictionary=s.actors[g.pack.PLAYER]
    var w:Dictionary=s.world
    if not actor.get("pos") is Vector2 or not actor.pos.is_finite() or not g.plan.block.has_point(actor.pos):return {}
    if not w.get("homes") is Dictionary or not w.get("enemies") is Array:return {}
    if not w.get("fleet") is Dictionary or not w.get("expedition") is Dictionary:return {}
    var offsets:={}
    for i in g.plan.Terrain.ORIGINAL:
        var old:Array=g.plan.data.previous.get(g.plan.data.addresses[i].id,[])
        if not old.is_empty():offsets[i]=g.plan.lots[i].position-Vector2(old[0],old[1])
    if not w.fleet.get("driver") is int or not w.expedition.get("ringing") is float:return {}
    for key in ["claimed","moved"]:
        if w.homes.has(key) and not w.homes[key] is Dictionary:return {}
    if w.fleet.driver<0 and not w.fleet.get("elevated",false):
        actor.pos=map_address(g,actor.pos,offsets)
    for row in w.enemies:
        if not row is Array or row.size()<7 or not row[0] is Vector2 or not row[3] is Vector2:return {}
        if not row[0].is_finite():return {}
        row[0]=map_address(g,row[0],offsets)
        if row[3].is_finite():row[3]=map_address(g,row[3],offsets)
    if w.expedition.get("lure") is Vector2 and w.expedition.get("ringing",0)>0:
        w.expedition.lure=map_address(g,w.expedition.lure,offsets)
    for k in w.homes.get("claimed",{}):
        if not k is int or not w.homes.claimed[k] is Vector2:return {}
        w.homes.claimed[k]=map_address(g,w.homes.claimed[k],offsets,k)
    for uid in w.homes.get("moved",{}):
        if not g.plan.fixture_ids.has(uid) or not w.homes.moved[uid] is Rect2:return {}
        var lot:int=g.plan.props[g.plan.fixture_ids[uid]][0]
        w.homes.moved[uid].position+=offsets.get(lot,Vector2.ZERO)
    for key in w.containers:
        if g.plan.supplies.has(key):continue
        var box=w.containers[key]
        if not box is Array or box.size()!=4 or not box[0] is Rect2 or not box[3] is int:return {}
        var at:Vector2=box[0].get_center()
        box[0].position+=map_address(g,at,offsets,box[3])-at
    s.version=VERSION
    return s
