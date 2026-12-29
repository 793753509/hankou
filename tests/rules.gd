extends SceneTree
## Focused fixed-step cases around walls, light, sound and recovery.
const Sim=preload("res://chase.gd")
const DT=1.0/60
var passed:=0
var failed:=0

func expect(test: bool, desc: String) -> void:
    if test:
        passed+=1
    else:
        failed+=1
        print("FAIL ",desc)

func at(p: Vector2,h: Vector2):
    var g:=Sim.new()
    g.trial=true
    g.reset()
    g.phase=Sim.Phase.RUNNING
    g.player=p
    g.lead.pos=h
    g.lead.seen=p
    return g

func stairs() -> void:
    var into:=Sim.project(Vector2.LEFT).normalized()
    var away:=Sim.project(Vector2.RIGHT).normalized()
    var past:=Sim.project(Vector2.UP).normalized()
    for floor_id in 2:
        var g=at(Vector2(2.42,2.72),Vector2(10,10))
        g.level=floor_id
        for i in 32: g.advance(DT,past,false,false)
        expect(not g.on_stairs and g.level==floor_id and not g.visited,"walk past landing")
        g.player=Vector2(2.14,1.38)
        for i in 42: g.advance(DT,Vector2.ZERO,true,false)
        expect(not g.on_stairs and g.action()=="" and g.level==floor_id,"no stair button or idle trigger")
        for i in 10: g.advance(DT,away,false,false)
        expect(not g.on_stairs,"walk away without triggering")
        for i in 110: g.advance(DT,into,false,true)
        expect(g.level!=floor_id and not g.on_stairs and g.walkable(g.player,g.level),"held quiet step changes floors only once")
        for i in 22: g.advance(DT,away,false,false)
        for i in 56: g.advance(DT,into,false,false)
        expect(g.level==floor_id and not g.on_stairs,"return after clearing the landing")
        g.reset()
        expect(not g.on_stairs and not g.stair_latched and not g.visited,"reset stair latch")
    var direct=at(Vector2(Sim.STAIRS.x,2.8),Vector2(10,10))
    for i in 18: direct.advance(DT,past,false,false)
    expect(direct.on_stairs,"walking straight into the centre tread")
    var h=at(Vector2(2.42,1.34),Vector2(10,10))
    for i in 6: h.advance(DT,into,false,false)
    expect(h.on_stairs,"started crossing")
    for i in 64: h.advance(DT,Vector2.ZERO,false,false)
    expect(h.level==1 and h.player==Sim.LANDING,"release midflight completes single crossing")
    for i in 46: h.advance(DT,into,false,false)
    expect(h.level==0 and not h.on_stairs,"fresh press to walk back down")

func movement_poses() -> void:
    var sheet:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
    for actor in 2:
        var anim=preload("res://actor_motion.gd").new(sheet,actor==1,Vector2.RIGHT)
        var distance:float=sheet.strides[actor*2+1]
        var sides:={}
        var frames:={}
        var last:=0.0
        var smooth:=true
        for i in 80:
            var delta:=Vector2.RIGHT.rotated(i*TAU/80)*distance/40
            anim.advance(DT,delta,true,-1,-1,Vector2.ZERO)
            var index:int=anim.pose(0)-actor*int(sheet.directions*sheet.poses)
            sides[int(index/sheet.poses)]=true
            if i>=40: frames[index%int(sheet.poses)]=true
            smooth=smooth and absf(angle_difference(last,anim.angle))<.26
            last=anim.angle
        expect(sides.size()==16 and smooth,"turning through intermediate directions")
        expect(frames.size()==20,"complete running cycle per stride")
        var foot:float=anim.phase
        anim.advance(DT,Vector2.ZERO,false,-1,-1,Vector2.ZERO)
        expect(anim.weight>0 and anim.weight<1 and anim.phase==foot,"stop over planted foot")
        for i in 10: anim.advance(DT,Vector2.ZERO,false,-1,-1,Vector2.ZERO)
        expect(anim.weight==0 and anim.pose(0)%int(sheet.poses)<sheet.idle,"settled into idle")

func _initialize() -> void:
    stairs()
    movement_poses()
    var g=at(Vector2(3,5.32),Vector2(3,7.2))
    expect(g.visible(g.player,g.lead.pos),"clear doorway")
    g.advance(DT,Vector2.ZERO,true,false)
    expect(not g.opened[0] and not g.visible(g.player,g.lead.pos),"closed front door breaks sight")
    for i in 120: g.advance(DT,Vector2.ZERO,false,false)
    expect(g.lead.pounding==0 and g.lead.pos.y>6.35 and g.lead.contact==0,"door holds and zombie pounds")
    for i in 80: g.advance(DT,Vector2.ZERO,false,false)
    expect(g.broken[0] and g.opened[0] and g.action()=="","broken door stays open")
    g=at(Vector2(3,5.1),Vector2(3,6.05))
    g.advance(DT,Vector2.ZERO,true,false)
    expect(g.opened[0] and g.message_time>0,"no closing through hunter")
    g=at(Vector2(3,5.96),Vector2(3,8.45))
    g.advance(DT,Vector2.ZERO,true,false)
    expect(not g.opened[0] and g.walkable(g.player,0) and g.player.y<6,"step clear of closing door")
    g=at(Vector2(7.62,2),Vector2(8.39,2))
    expect(g.visible(g.lead.pos,g.player),"sight through window")
    g.advance(DT,Vector2.ZERO,false,false)
    expect(g.lead.contact==0,"no grabbing through window")
    for i in 40: g.advance(DT,Sim.project(Vector2.RIGHT).normalized(),false,false)
    expect(g.player.x<8,"ordinary walk can't vault")
    g=at(Vector2(8.91,2),Vector2(2,8))
    g.advance(DT,Vector2.ZERO,true,false)
    for i in 30: g.advance(DT,Vector2.ZERO,false,false)
    expect(g.crossed and g.player.x<8 and g.walkable(g.player,0),"vault inward")
    g=at(Vector2(6.83,1.5),Vector2(1,7.5))
    g.opened[1]=true
    for i in 36: g.advance(DT,Sim.project(Vector2.UP).normalized(),false,false)
    expect(g.player.y<0 and g.used_back,"slightly off-center rear door")
    g=at(Vector2(3.95,7.18),Vector2(9,9))
    for i in 30: g.advance(DT,Sim.project(Vector2.UP).normalized(),false,false)
    expect(g.crossed,"slightly off-center front door")
    g=at(Vector2(4.88,7.18),Vector2(9,9))
    for i in 30: g.advance(DT,Sim.project(Vector2.UP).normalized(),false,false)
    expect(not g.crossed and g.player.y>6.35,"wall stops player")
    g=at(Vector2(3.6,4),Vector2(3.5,7.3))
    g.opened[0]=false
    g.lead.memory=0
    g.noise(1.2)
    expect(g.lead.memory==0,"soft steps out of earshot")
    g.noise(5.2)
    expect(g.lead.memory>0 and g.lead.seen==g.player and not g.visible(g.lead.pos,g.player),"heard through closed door")
    g=at(Vector2(4,2),Vector2(4,2))
    g.level=1
    for i in 90: g.advance(DT,Vector2.ZERO,false,false)
    expect(g.phase==Sim.Phase.RUNNING and not g.lead.spotted,"floor separation")
    g=at(Sim.EXIT,Vector2(7.5,-3.16))
    for i in 12: g.advance(DT,Vector2.ZERO,false,false)
    expect(g.phase==Sim.Phase.RUNNING,"no shortcut around block")
    g.crossed=true
    for i in 12: g.advance(DT,Vector2.ZERO,false,false)
    expect(g.phase==Sim.Phase.RUNNING and g.message_time>0,"unsafe exit is not a win")
    print("RULES ",passed+failed," checks, ",failed," failures")
    quit(1 if failed else 0)
