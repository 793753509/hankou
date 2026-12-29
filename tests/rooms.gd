extends SceneTree
## Render at the actual phone camera scale, with normal floor visibility and UI.
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var stage=load("res://street.tscn").instantiate()
    root.add_child(stage)
    stage.set_physics_process(false)
    stage.set_process(false)
    var g=stage.chase
    for n in 4:await process_frame
    stage.fade=0
    await capture(stage,"Hankou")
    stage.open_panel(true)
    await capture(stage,"Map")
    stage.open_panel(false)
    g.phase=1
    for i in g.plan.lots.size():
        var r:Rect2=g.plan.lots[i]
        for z in g.plan.count(i):
            g.level=z
            g.player=r.position+Vector2(3.51,3.15)
            if not g.walkable(g.player,z):g.player=r.position+Vector2(2.68,2.36)
            if not g.walkable(g.player,z):
                g.player=Vector2(g.plan.cell(r.get_center(),z))/g.plan.GRID
            if not g.walkable(g.player,z) or g.plan.at(g.player)!=i:push_error("blocked shot "+str(i)+" "+str(z))
            stage.camera=(g.project(r.get_center())+Vector2(0,-32)).lerp(g.project(g.player),.43)
            await capture(stage,g.map.addresses[i].id+str(z))
        g.level=0
        g.player=g.plan.doors[i*2]+Vector2(0,1.37)
        stage.camera=g.project(g.player)+Vector2(16,-45)
        await capture(stage,"front"+str(i))
    g.player=Vector2(6,-2.45)
    stage.camera=g.project(g.player)+Vector2(8,-27)
    await capture(stage,"Alley")
    stage.queue_free()
    for j in 9:await process_frame
    quit()

func capture(stage,key:String) -> void:
    stage.inactive=false
    stage.paused=false
    stage.queue_redraw()
    await RenderingServer.frame_post_draw
    var err:=root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR")+"/"+key+".png")
    if err!=OK:push_error(key)
