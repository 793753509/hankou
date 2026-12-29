extends SceneTree
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var scene = load("res://street.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    var game = scene.chase
    var index:=0
    for pos in [game.player,Vector2(3.3,3.83),Vector2(2.56,1.37),Vector2(6,-2.15),Vector2(9.1,-3.4),Vector2(.3,7.47),Vector2(3.78,7.7)]:
        game.player=pos
        if index>0:
            game.phase=1
            game.crossed=true
            game.level=1 if index==2 else 0
            game.lead.z=0
            game.lead.pos=Vector2(3.1,6.92) if index==1 else Vector2(6,.92)
            if index>=5:
                game.crossed=false
                game.lead.pos=Vector2(1.92,9.38)
            game.lead.spotted=game.visible(pos,game.lead.pos)
        for j in 56:
            # Capture the street even when the desktop preview loses focus.
            scene.inactive=false
            scene.paused=false
            await process_frame
        await RenderingServer.frame_post_draw
        var file:=OS.get_environment("SHOT_DIR")+"/shot"+str(index)+".png"
        print("Shot ",file," ",root.get_texture().get_image().save_png(file))
        index+=1
    scene.queue_free()
    for j in 10: await process_frame
    quit()
