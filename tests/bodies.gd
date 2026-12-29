extends SceneTree
## Headless physics and journal regressions. No file or device access.
const Sim = preload("res://chase.gd")
const DT := 1.0/60
const CENTER := Vector2(15,11)
const WIDTH := Sim.Plan.RAD*2
var checks := 0
var failures := 0

func check(ok:bool,label_:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        print("FAIL bodies ",label_)

func scene(count:int) -> Sim:
    var g:=Sim.new()
    g.phase=Sim.Phase.RUNNING
    g.player=CENTER
    for i in g.enemies.size():
        var e:=g.enemies[i]
        e.hp=90 if i<count else 0
        e.z=0
        e.memory=0
        e.pos=CENTER+Vector2.RIGHT
    return g

func separated(g:Sim) -> bool:
    for i in g.enemies.size():
        var a:=g.enemies[i]
        if a.hp<=0:continue
        if not g.walkable(a.pos,a.z):return false
        if a.z==g.level and a.pos.distance_to(g.player)<WIDTH:return false
        for j in i:
            var b:=g.enemies[j]
            if b.hp>0 and a.z==b.z and a.pos.distance_to(b.pos)<WIDTH:return false
    return true

func swept() -> bool:
    var g:=scene(1)
    var e:=g.lead
    var stop:=g.slide(g.player,Vector2(2.7,0),0)
    check(stop.x>g.player.x and absf(e.pos.x-stop.x-WIDTH)<.002,"fast player stops at contact")
    var end:=g.slide(e.pos,Vector2(-2.7,0),0,e)
    check(absf(end.x-g.player.x-WIDTH)<.002,"fast hunter stops on the same side")
    var graze:=e.pos+Vector2(-.059,-.538)
    var sweep:=g.slide(graze,Vector2(.118,0),0)
    check(graze.distance_to(e.pos)>WIDTH and (graze+Vector2(.118,0)).distance_to(e.pos)>WIDTH and (
        sweep.y<graze.y and sweep.distance_to(e.pos)>=WIDTH),"short chord hits even with both endpoints clear")
    e.z=1
    check(g.slide(g.player,Vector2(2,0),0).is_equal_approx(CENTER+Vector2(2,0)),"separate floor")
    e.z=0
    e.hp=0
    check(g.slide(g.player,Vector2(2,0),0).is_equal_approx(CENTER+Vector2(2,0)),"fallen body is passable")
    e.hp=90
    e.pos+=Vector2(0,.28)
    e.hurt=4
    var good:=true
    for n in 39:
        g.advance(DT,Sim.project(Vector2.RIGHT).normalized(),false,false)
        if not separated(g):good=false
    check(good and g.player.x>e.pos.x+.9 and g.player.y<CENTER.y-.2,"glancing run slides around flank")
    g.player=CENTER
    e.pos=CENTER+Vector2(1,0)
    g.advance(.6,Sim.project(Vector2.RIGHT).normalized(),false,false)
    check(separated(g) and g.player.x<e.pos.x,"large movement tick cannot swap sides")
    return true

func pressure() -> bool:
    var g:=scene(4)
    for i in 4:g.enemies[i].pos=CENTER+Vector2(.62+i*.63,0)
    var clear:=true
    var flank:=false
    for n in 136:
        g.advance(DT,Vector2.ZERO,false,false)
        if not separated(g):clear=false
        for i in range(1,4):
            if absf(g.enemies[i].pos.y-CENTER.y)>.31:flank=true
    check(clear and flank,"single file splits and approaches without stacking")
    check(g.pack.hp<100,"contact still deals damage")
    g=scene(6)
    for i in 6:g.enemies[i].pos=CENTER+Vector2.from_angle(TAU*i/6)*.59
    for n in 24:g.advance(DT,Sim.project(Vector2.RIGHT).normalized(),false,false)
    check(separated(g) and g.player.distance_to(CENTER)<.09,"surrounded survivor cannot sprint through ring")
    g.attack(true)
    for n in 16:g.advance(DT,Vector2.ZERO,false,false)
    check(g.lead.hurt>0 and g.lead.hp==90 and g.lead.pos.distance_to(g.player)>1.3,"shove opens a gap")
    g=scene(2)
    g.lead.pos=CENTER+Vector2(.56,0)
    g.enemies[1].pos=CENTER+Vector2(1.29,0)
    g.enemies[1].hurt=2
    g.attack(true)
    for n in 25:g.advance(DT,Vector2.ZERO,false,false)
    check(separated(g) and g.lead.pos.x<g.enemies[1].pos.x,"knockback cannot pass a pack mate")
    g.attack_cd=0
    g.attack(false)
    check(g.lead.hp==90,"no damage during wind-up")
    for frame in 12:g.advance(DT,Vector2.ZERO,false,false)
    check(g.lead.hp<90 and g.enemies[1].hp==90,"melee reaches closest living hunter")
    g=scene(12)
    for i in 12:g.enemies[i].pos=CENTER+Vector2.from_angle(TAU*i/12)*2.4
    clear=true
    for n in 240:
        if n%60==50:g.attack(true)
        g.advance(DT,Sim.project(Vector2.from_angle(.04*n)).normalized(),false,false)
        if not separated(g):clear=false
    check(clear,"moving in a dense pack remains overlap free")
    return true

func boundaries() -> bool:
    var g:=scene(1)
    var e:=g.lead
    g.player=Vector2(3,5.96)
    e.pos=Vector2(3,5.39)
    g.interact()
    check(g.opened[0] and g.player==Vector2(3,5.96),"closing a door cannot place player inside pursuer")
    e.hp=0
    g.interaction_cd=0
    g.interact()
    check(not g.opened[0] and g.walkable(g.player,0),"fallen hunter does not block door")
    check(g.slide(g.player,Vector2(0,2),0).y<6,"closed door stops long step")
    var queue:=scene(4)
    queue.player=Vector2(3,4.8)
    var clear:=true
    for i in 4:queue.enemies[i].pos=Vector2(3,7.1+.66*i)
    for n in 160:
        queue.advance(DT,Vector2.ZERO,false,false)
        if not separated(queue):clear=false
    check(clear and queue.lead.pos.y<6 and queue.pack.hp<100,"group can pursue through open doorway")
    e.hp=90
    e.pos=Vector2(8.62,2)
    g.player=Vector2(7.16,2)
    check(not g.homes.start_vault(g,0),"occupied outside sill")
    e.pos=Vector2(9.5,2)
    check(g.homes.start_vault(g,0),"clear sill")
    e.pos=g.slide(e.pos,Vector2(-1,0),0,e)
    check(e.pos.x>=g.vault_to.x+WIDTH,"enemy cannot occupy an in-flight landing")
    for n in 28:g.advance(DT,Vector2.ZERO,false,false)
    check(g.player.x>8 and separated(g),"clear window landing")
    g=scene(1)
    e=g.lead
    g.player=Vector2(2.42,1.34)
    e.z=1
    e.pos=Sim.LANDING
    e.hurt=2
    for n in 6:g.advance(DT,Sim.project(Vector2.LEFT).normalized(),false,false)
    for n in 37:g.advance(DT,Vector2.ZERO,false,false)
    check(g.level==1 and separated(g) and g.walkable(g.player,1),"player uses free side of crowded stairs")
    g.player=Sim.STAIRS
    e.z=0
    e.hurt=0
    e.pos=Sim.STAIRS
    e.chase(g.player,1,4)
    for n in 40:g.advance(DT,Vector2.ZERO,false,false)
    check(e.z==1 and separated(g),"pursuer arrives clear of player on stair")
    return true

func restore() -> bool:
    var g:=scene(12)
    for e in g.enemies:e.pos=CENTER
    var old:=g.journal.snapshot(g)
    var restored:=Sim.new()
    check(restored.journal.valid(restored,old) and restored.journal.apply(restored,old),"load overlapping actors")
    check(restored.player==CENTER and separated(restored),"all living actors separated with player in place")
    check(restored.enemies[12].pos==CENTER,"no corpse displacement")
    var previous:=restored.journal.snapshot(restored)
    check(restored.repair_body_overlaps() and restored.journal.snapshot(restored)==previous,"no drift after repair")
    restored.pack.hp=1
    restored.bite()
    check(restored.homes.deaths==1 and separated(restored) and restored.walkable(restored.player,0),"respawn clear of crowd")
    return true

func _initialize() -> void:
    for label_:String in ["swept","pressure","boundaries","restore"]:
        if call(label_)!=true:check(false,label_+" aborted")
    print("BODIES ",checks," checks, ",failures," failures")
    quit(1 if failures else 0)
