extends SceneTree
## Exercise the actual interaction and sprite selection for every entrance.
const Stage=preload("res://street.gd")
const Sim=preload("res://chase.gd")
var passed:=0
var failed:=0

func expect(ok:bool,door:int,what:String) -> void:
    if ok:passed+=1
    else:
        failed+=1
        print("FAIL door ",door," ",what)

func _initialize() -> void:
    call_deferred("run")

func use_door(g:Sim) -> void:
    g.interaction_cd=0
    g.interact()

func run() -> void:
    var stage:=Stage.new()
    root.add_child(stage)
    stage.set_process(false)
    stage.set_physics_process(false)
    var g:=stage.chase
    g.phase=Sim.Phase.RUNNING
    g.checkpoint=OS.get_environment("TEST_SAVE")+".doors"
    for e in g.enemies:e.hp=0
    var atlas:Dictionary=g.map.door_atlas
    var all_cells:={}
    var bounds:=Rect2(Vector2.ZERO,stage.Doors.get_size())
    for i in g.plan.doors.size():
        var p:=g.plan.doors[i]
        var out_dir:=g.plan.front_axis[i>>1]*(1 if i%2==0 else -1)
        var tangent:=out_dir.orthogonal()
        var core:bool=i<atlas.rows.size()*2
        var a:=p+out_dir*.55
        var b:=p-out_dir*.55
        expect((not core or atlas.rows[i>>1]==g.map.addresses[i>>1].id) and g.plan.at(a)==-1 and g.plan.at(b)==i>>1,i,"address and sides")
        g.player=a
        g.opened[i]=false
        expect(not g.walkable(p,0) and not g.plan.clear(a,b,0,g.opened,true) and g.action()=="开门",i,"shut")
        if core:
            for cut in [false,true]:all_cells[stage.door_region(i,cut)]=true
        use_door(g)
        expect(g.opened[i] and g.walkable(p,0) and g.plan.clear(a,b,0,g.opened,true) and g.action()=="关门",i,"opened")
        if core:
            for cut in [false,true]:all_cells[stage.door_region(i,cut)]=true
        for side in [-1,1]:
            var offset:Vector2=tangent*(side*.45)
            var pos:=a+offset+out_dir*1.3
            for step in 24:pos=g.slide(pos,-out_dir*.1,0)
            expect(pos.distance_to(b+offset)<.01 and not g.walkable(p+tangent*side*.89,0),i,"walk between jambs")
        g.lead.hp=90
        g.lead.pos=p
        g.lead.z=0
        use_door(g)
        expect(g.opened[i] and g.message=="门口被挡住了",i,"occupied")
        g.lead.hp=0
        for side in [1,-1]:
            g.opened[i]=true
            g.player=p+out_dir*(side*.03)
            use_door(g)
            expect(not g.opened[i] and g.walkable(g.player,0) and (g.player-p).dot(out_dir)*side>.36,i,"close on same side")
        g.bash(i,Sim.BREAK_TIME+.1)
        expect(g.broken[i] and g.opened[i] and g.walkable(p,0) and g.near_door()==-1 and g.plan.clear(a,b,0,g.opened,true),i,"broken")
        if core:
            for cut in [false,true]:all_cells[stage.door_region(i,cut)]=true
    expect(all_cells.size()==12*atlas.rows.size(),-1,"unique full and low sprites")
    var valid:=true
    for cell:Rect2 in all_cells:valid=valid and bounds.encloses(cell)
    expect(valid,-1,"atlas bounds")
    for i in g.plan.doors.size():
        g.broken[i]=i%3==2
        g.opened[i]=i%3!=1
    g.save_game()
    g.reset()
    expect(g.resume_game(),-1,"restore")
    for i in g.plan.doors.size():
        var col:float=stage.door_region(i,false).position.x/atlas.cell[0] if i<atlas.rows.size()*2 else (2 if g.broken[i] else (0 if g.opened[i] else 1))
        expect(col==i%3 and g.walkable(g.plan.doors[i],0)==(i%3!=1),i,"restored sprite and collision")
    # These locations were clear outside the barber and pharmacy in 0.2.0.
    g.player=g.fleet.vehicles[4].pos
    g.lead.pos=g.fleet.vehicles[8].pos
    var fridge:="market/0/fridge/2"
    g.pack.containers[fridge][0]=Rect2(25.45,-14.76,1.28,.76)
    g.pack.containers[fridge][2].clear()
    expect(not g.walkable(g.player,0) and not g.walkable(g.lead.pos,0),-1,"parked cars moved")
    g.save_game()
    g.reset()
    expect(g.resume_game() and g.walkable(g.player,0) and g.plan.at(g.player)==-1,-1,"old street save")
    expect(g.walkable(g.lead.pos,0) and g.plan.at(g.lead.pos)==-1,-1,"old pursuer position")
    expect(g.pack.containers[fridge][0]==g.plan.supplies[fridge].at and g.pack.containers[fridge][2].is_empty(),-1,"moved fixture keeps its stock")
    stage.queue_free()
    await process_frame
    print("DOORS ",passed+failed," checks, ",failed," failures")
    quit(1 if failed else 0)
