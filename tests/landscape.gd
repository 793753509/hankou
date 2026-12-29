extends SceneTree
const Stage=preload("res://street.gd")
var stage
var checks:=0
var failures:=0
func _initialize() -> void:
    call_deferred("run")

func check(ok:bool,note:String) -> void:
    checks+=1
    if not ok:
        if failures<5:print("FAIL ",note)
        failures+=1

func finger(id:int,p:Vector2,down:bool) -> void:
    var touch:=InputEventScreenTouch.new()
    touch.index=id
    touch.position=p
    touch.pressed=down
    root.push_input(touch,true)

func tap(p:Vector2) -> void:
    finger(1,p,true)
    finger(1,p,false)

func run() -> void:
    stage=Stage.new()
    root.add_child(stage)
    stage.set_process(false)
    stage.set_physics_process(false)
    var g=stage.chase
    for i in 5:await process_frame
    stage.inactive=false
    stage.paused=false
    stage.fade=0
    var scale:=630.0/440
    stage.screen=Vector2(956,440)*scale
    for margin in [Vector2(62,21),Vector2(68,24)]:
        stage.inset=margin*scale
        stage.stick_origin=stage.pad()
        var safe:=Rect2(stage.inset,stage.screen-2.0*stage.inset)
        print("DISPLAY scaled=",stage.screen," test padding in pt=",margin)
        var controls:=[stage.use_button(),stage.hush_button(),stage.attack_button(),stage.push_button(),stage.pad(),stage.guide_button(),stage.home_button(),stage.map_button(),stage.bag_button(),stage.pause_button(),stage.audio_button(),stage.manual.button(stage).get_center()]
        var extents:=[Vector2(66,66),Vector2(47,47),Vector2(61,61),Vector2(47,47),Vector2(84,84),Vector2(142,33),Vector2(56,29),Vector2(56,29),Vector2(56,29),Vector2(30,30),Vector2(30,30),Vector2(142,32)]
        for i in controls.size():
            var box:=Rect2(controls[i]-extents[i],2.0*extents[i])
            check(safe.encloses(box),"control bounds "+str(i))
            for j in i:
                var other:=Rect2(controls[j]-extents[j],2.0*extents[j])
                check(not box.intersects(other),"bounds "+str(i)+" / "+str(j))
        for size in [Vector2(1054,554),Vector2(890,496),Vector2(690,470),Vector2(650,458),Vector2(950,508)]:
            check(safe.encloses(Rect2((stage.screen-size)*.5,size)),"modal "+str(size))
        for i in range(4):
            var pos:Vector2=stage.refuge.arrow(stage,i)
            check(safe.encloses(Rect2(pos-Vector2(40,40),Vector2(80,80))),"move arrow")
        for i in range(9):
            var drift:=Vector2.ZERO if i==8 else Vector2.RIGHT.rotated(i*PI/4.0)*scale*16
            for action in ["attack","push","interact","quiet"]:
                stage.stop_input()
                stage.quiet=false
                finger(0,stage.pad()+Vector2(40,40),true)
                match action:
                    "attack":tap(stage.attack_button()+drift)
                    "push":tap(stage.push_button()+drift)
                    "interact":tap(stage.use_button()+drift)
                    "quiet":tap(stage.hush_button()+drift)
                check(stage.stick_id==0 and stage.stick.length()>.1,"kept moving "+action)
                check(stage.hit==(action=="attack") and stage.shove==(action=="push") and stage.pressed==(action=="interact") and stage.quiet==(action=="quiet"),"isolated "+action)
                finger(0,stage.pad(),false)
            stage.stop_input()
            tap(stage.manual.button(stage).get_center()+drift)
            check(stage.inventory and stage.refuge.section=="jobs","manual")
            tap(stage.screen*.5+Vector2(417,-207))
            tap(stage.home_button()+drift)
            check(stage.inventory and stage.refuge.section=="house","home")
            tap(stage.home_action("close"))
            tap(stage.bag_button()+drift)
            check(stage.inventory and not stage.mapping and stage.refuge.section=="","bag")
            tap(stage.screen*.5+Vector2(275,-176))
            tap(stage.pause_button()+drift)
            check(stage.paused,"pause")
            tap(stage.overlay_button().get_center())
            check(not stage.paused,"resume")
        var plan=g.plan
        for i in plan.lots.size():
            for detail in [false,true]:
                stage.destination=-1
                tap(stage.map_button())
                check(stage.mapping and stage.inventory,"map")
                var center:Vector2=plan.lots[i].get_center()
                if detail and i<29:tap(stage.zone_button(g.guide.zone(center)).get_center())
                elif detail:
                    tap(stage.map_tool(2).get_center())
                    var start:Vector2=stage.map_box().get_center()
                    var to:Vector2=2*start-stage.map_pos(center)
                    stage.touch(12,start,true)
                    stage.drag(12,to)
                    stage.touch(12,to,false)
                var marker:Vector2=stage.map_pos(center)
                check(safe.has_point(marker),"map marker "+str(i))
                tap(marker)
                check(not stage.inventory and stage.destination==i,"landmark "+str(i)+" "+str(detail))
        check(g.checkpoint.is_empty(),"disposable")
    stage.queue_free()
    for i in 6:await process_frame
    print("LANDSCAPE ",checks," checks, ",failures," failures")
    quit(1 if failures else 0)
