extends SceneTree
const Sim=preload("res://chase.gd")
const DT=1.0/60
var checks:=0
var failures:=0
var floors:=0
var bins:=0

func check(ok:bool,what:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        print("FAIL ",what)

func walk(g:Sim,target:Vector2) -> bool:
    var grid:=g.plan.routes[g.level]
    var path:=grid.get_point_path(g.plan.cell(g.player,g.level),g.plan.cell(target,g.level))
    if path.is_empty():return false
    for p in path.slice(1):
        # Even the slower exhausted walk must cover a diagonal half-metre cell.
        for n in 24:
            if g.player.distance_to(p)<.058:break
            g.advance(DT,Sim.project(p-g.player).normalized(),false,false)
            if g.on_stairs:return false
    # Finish the last half-cell in world coordinates, including oblique exits.
    for n in 11:
        if g.player.distance_to(target)<.079:break
        g.advance(DT,Sim.project(target-g.player).normalized(),false,false)
        if g.on_stairs:return false
    return g.player.distance_to(target)<.21

func climb(g:Sim,run:int,up:bool,lot:int) -> bool:
    var start:=g.level
    var tread:=g.plan.stair(lot,run)
    if not walk(g,tread+Vector2(.87,0)):return false
    for n in 14:
        g.advance(DT,Sim.project(Vector2.LEFT).normalized(),false,false)
        if g.on_stairs:break
    for n in 38:g.advance(DT,Vector2.ZERO,false,false)
    return g.level==start+(1 if up else -1) and g.walkable(g.player,g.level)

func buildings(g:Sim) -> void:
    var plan:=g.plan
    var spawn:=g.player
    for e in g.enemies:
        check(g.walkable(e.pos,e.z),"enemy spawn "+str(e.pos))
        e.hp=0
    for i in plan.lots.size():
        var label:String=g.map.addresses[i].name
        var front:=plan.doors[2*i]
        var rear:=plan.doors[2*i+1]
        var axis:=plan.front_axis[i]
        var street:=front+axis*.87
        var alley:=rear-axis*.87
        var grid:=plan.routes[0]
        for d in [street,alley]:
            check(g.walkable(d,0) and not grid.get_point_path(plan.cell(spawn,0),plan.cell(d,0)).is_empty(),label+" connected "+str(d))
        g.on_stairs=false
        g.player=street
        g.level=0
        g.stair_latched=false
        for n in 29:g.advance(DT,Sim.project(-axis).normalized(),false,false)
        check(plan.at(g.player)==i,label+" front entrance")
        var top:=plan.count(i)-1
        for z in range(top):
            check(climb(g,z,true,i),label+" up "+str(z)+" "+str(g.player))
        check(g.level==top,label+" highest floor")
        for z in range(top-1,-1,-1):
            check(climb(g,z,false,i),label+" down "+str(z)+" "+str(g.player))
        check(walk(g,rear+axis*.8),label+" approach back door "+str(g.player))
        g.interaction_cd=0
        g.interact()
        for n in 29:g.advance(DT,Sim.project(-axis).normalized(),false,false)
        check(plan.at(g.player)==-1 and (g.player-rear).dot(axis)<0,label+" out back")
        floors+=top+1
        print("VISIT ",label," ",top+1,"F return ",g.player)
    for key in g.pack.containers:
        var c:Array=g.pack.containers[key]
        var box:Rect2=c[0]
        g.level=c[1]
        var start:=spawn if g.level==0 else plan.stair(c[3],g.level-1)+Vector2(.58,0)
        var grid:=plan.routes[g.level]
        var ok:=false
        for x in range(-6,7):
            for y in range(-6,7):
                var p:=box.get_center()+Vector2(x,y)*.25
                if not g.walkable(p,g.level):continue
                g.player=p
                if g.action()!="拾取" or g.pack.nearby(g)!=key:continue
                if not grid.get_point_path(plan.cell(start,g.level),plan.cell(p,g.level)).is_empty():
                    ok=true
                    break
            if ok:break
        check(ok,"reachable and selectable "+key)
        bins+=1

func loot(g:Sim) -> void:
    g.reset()
    var pack:=g.pack
    var key:="market/0/fridge/1"
    var c:Array=pack.containers[key]
    var uid:String=c[2][0]
    check(not pack.take(pack.PLAYER,key,uid,g),"distance guard")
    g.player=c[0].get_center()+Vector2(0,.84)
    g.level=1
    check(not pack.take(pack.PLAYER,key,uid,g),"floor guard")
    g.level=0
    check(not pack.take("other",key,uid,g),"player guard")
    print("WATER before bag=",pack.bag.size()," stock=",c[2].size())
    var wins:=0
    for i in 2:
        if pack.take(pack.PLAYER,key,uid,g):wins+=1
    print("WATER after bag=",pack.bag.size()," stock=",c[2].size()," wins=",wins)
    check(wins==1 and c[2].is_empty() and pack.bag==[uid],"single ownership")
    pack.drop(uid,g)
    check(pack.bag.is_empty() and pack.nearby(g)=="drop/1","drop owner")
    check(pack.take(pack.PLAYER,"drop/1",uid,g),"recover item")
    pack.food=0
    pack.stamina=0
    pack.tick(1,false,false)
    var slow:=pack.stamina
    pack.use(uid)
    pack.stamina=0
    pack.tick(1,false,false)
    check(pack.stamina>slow and pack.food>0 and not pack.items.has(uid),"water improves recovery")
    for i in pack.CAPACITY:pack.bag.append("fixture"+str(i))
    key="market/0/fridge/2"
    c=pack.containers[key]
    g.player=c[0].get_center()+Vector2(0,.82)
    check(pack.in_range(key,g) and not pack.take(pack.PLAYER,key,c[2][0],g) and c[2].size()==1,"full inventory leaves stock")
    print("FULL slots=",pack.bag.size()," stock=",c[2].size())

func fight(g:Sim) -> void:
    g.reset()
    g.phase=Sim.Phase.RUNNING
    var e:=g.lead
    e.pos=Vector2(4.65,8.16)
    for n in 62:g.advance(DT,Vector2.ZERO,false,false)
    check(g.pack.hp==82,"single bite")
    e.hp=0
    for n in 480:g.advance(DT,Vector2.ZERO,false,false)
    check(g.pack.hp==82,"no infection or bleed")
    var key:="pharmacy/0/meds/1"
    g.player=g.pack.containers[key][0].get_center()+Vector2(0,.8)
    g.interact()
    if not g.pack.bag.is_empty():g.pack.use(g.pack.bag[0])
    check(g.pack.hp==100,"medicine")
    g.reset()
    g.phase=Sim.Phase.RUNNING
    g.player=Vector2(3,5.45)
    e=g.lead
    e.pos=Vector2(3,6.55)
    g.opened[0]=false
    check(g.closest(7)==null,"wall blocks attack")
    g.opened[0]=true
    check(g.closest(1.3)==e,"open door")
    e.z=1
    e.pos=Vector2(3,5.35)
    check(g.closest(8)==null,"floor blocks attack")
    e.z=0
    e.pos=Vector2(3,6.55)
    g.attack(true)
    for n in 28:g.advance(DT,Vector2.ZERO,false,false)
    check(e.pos.y>7.45 and e.hp==90,"push and retreat")
    g.player=Vector2(7.62,2)
    e.pos=Vector2(8.39,2)
    check(g.closest(5)==null,"window blocks attack")
    g.reset()
    g.player=Vector2(3.85,3.28)
    e=g.enemies[1]
    check(not g.plan.clear(e.pos,g.player,0,g.opened,true) and e.memory<=0,"outside sentry hidden")
    var crate:Array=g.pack.containers.noodle07
    g.level=1
    g.player=Vector2(6.67,4)
    for n in 2:
        if not crate[2].is_empty():g.pack.take(g.pack.PLAYER,"noodle07",crate[2][0],g)
    check(g.pack.ammo()==4 and g.pack.bag.size()==2,"rare pistol and four rounds")
    if g.pack.bag.size()!=2:return
    g.pack.use(g.pack.bag[0])
    g.level=0
    g.player=Vector2(3.85,3.28)
    var start:=e.pos
    g.attack(false)
    check(g.pack.ammo()==3 and e.memory>0,"shot heard")
    for n in 100:g.advance(DT,Vector2.ZERO,false,false)
    check(e.pos.distance_to(start)>2.6,"sentry approaches")
    for n in 3:
        g.attack_cd=0
        g.attack(false)
    check(g.pack.current()=="" and g.pack.ammo()==0,"empty gun switches to fists")
    g.attack_cd=0
    g.lead.hp=90
    g.lead.pos=g.player+Vector2(.58,0)
    g.attack(false)
    check(g.lead.hp==90,"no damage during wind-up")
    for frame in 12:g.advance(DT,Vector2.ZERO,false,false)
    check(g.lead.hp<90,"unarmed fallback")
    g.reset()
    g.pack.food=0
    g.pack.stamina=0
    g.exhausted=true
    start=g.player
    for n in 30:g.advance(DT,Vector2.RIGHT,false,false)
    check(g.player.distance_to(start)>1 and g.pack.stamina>0 and g.pack.hp==100,"starving can walk")
    g.reset()
    g.phase=Sim.Phase.RUNNING
    for n in 900:g.advance(DT,Vector2.ZERO,false,false)
    check(g.homes.deaths>=1 and g.phase==Sim.Phase.RUNNING and g.pack.hp>0,"repeated bites lethal, auto respawn")

func pursuit(g:Sim) -> void:
    g.reset()
    g.phase=Sim.Phase.RUNNING
    var lot:=4
    var p:=g.plan.lots[lot].position
    var e:=g.lead
    for i in range(1,g.enemies.size()):g.enemies[i].hp=0
    e.pos=p+Vector2(3.25,1.42)
    g.player=p+Vector2(3.42,3.47)
    g.level=3
    e.chase(g.player,3,18.0)
    var reached:=[0]
    var safe:=true
    for n in 570:
        g.advance(DT,Vector2.ZERO,false,false)
        if reached.back()!=e.z:reached.append(e.z)
        if not g.walkable(e.pos,e.z) or g.pack.hp<100:safe=false
        if e.z==3:break
    check(reached==[0,1,2,3] and safe,"pursuit up "+str(reached)+" "+str(e.pos))
    g.level=0
    g.player=p+Vector2(4.34,6.91)
    e.chase(g.player,0,18.0)
    for n in 650:
        g.advance(DT,Vector2.ZERO,false,false)
        if reached.back()!=e.z:reached.append(e.z)
        if not g.walkable(e.pos,e.z) or g.pack.hp<100:safe=false
        if e.z==0 and e.pos.distance_to(g.player)<1.5:break
    check(reached==[0,1,2,3,2,1,0] and safe and e.pos.distance_to(g.player)<1.5,"pursuit down "+str(reached)+" "+str(e.pos))
    print("CHASE ",reached)
    g.reset()
    g.level=1
    g.player=Vector2(3.25,2.5)
    g.lead.z=1
    g.lead.pos=p+Vector2(3.25,2.5)
    check(not g.visible(g.player,g.lead.pos) and g.closest(45)==null,"same height, separate buildings")

func saves(g:Sim) -> void:
    g.reset()
    g.checkpoint=OS.get_environment("TEST_SAVE")
    g.phase=Sim.Phase.RUNNING
    g.player=Vector2(6.67,4)
    g.level=1
    g.interact()
    g.pack.hp=62
    g.opened[3]=true
    g.enemies[2].hp=0
    g.save_game()
    var other:=Sim.new()
    other.checkpoint=g.checkpoint
    check(other.resume_game() and other.pack.hp==62 and other.opened[3] and other.enemies[2].hp==0,"cold load")
    check(other.player==g.player and other.level==1 and other.pack.bag.size()==1 and other.pack.containers.noodle07[2].size()==1,"persist both sides")
    other.pack.drop(other.pack.bag[0],other)
    other.save_game()
    check(g.resume_game() and g.pack.bag.is_empty() and g.pack.containers.has("drop/1"),"replace save")

func _initialize() -> void:
    var g:=Sim.new()
    buildings(g)
    loot(g)
    fight(g)
    pursuit(g)
    saves(g)
    print("DISTRICT ",checks," checks, ",failures," failures, floors=",floors," containers=",bins)
    quit(1 if failures else 0)
