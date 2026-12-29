extends SceneTree
## Close-up movie. Drive the normal movement, animation and interaction code.
## The camera stays fixed on each entrance. No combatants or UI in this view.
class View extends "res://street.gd":
    func _draw() -> void:
        draw_scene()

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    root.content_scale_size=Vector2i(960,540)
    var stage:=View.new()
    root.add_child(stage)
    stage.set_process(false)
    stage.set_physics_process(false)
    var g:=stage.chase
    g.phase=g.Phase.RUNNING
    for e in g.enemies:
        e.hp=0
        e.z=3
    for i:int in [0,4,10,7]:
        var door:=g.plan.doors[i]
        var out_dir:=Vector2.DOWN if i%2==0 else Vector2.UP
        var start:=door+out_dir*1.16
        g.player=start
        g.facing=-out_dir
        g.opened[i]=false
        stage.reset_actors()
        stage.camera=g.project(door)+Vector2(0,-26)
        for frame in 264:
            stage.paused=false
            stage.inactive=false
            stage.stick_id=0
            var heading:=0.0
            if frame>=44 and frame<100:heading=-.61
            if frame>=162 and frame<218:heading=.61
            stage.stick=g.project(out_dir).normalized()*heading
            stage.pressed=frame in [28,111,148,231]
            stage._physics_process(1.0/60)
            stage.scale_world=3
            stage.clock+=1.0/60
            stage.queue_redraw()
            await RenderingServer.frame_post_draw
            if frame==120 and (g.opened[i] or g.plan.at(g.player)!=i>>1):
                push_error("Failed to enter and shut door "+str(i))
                quit(1)
                return
        if g.opened[i] or g.player.distance_to(start)>.02:
            push_error("Failed to return and shut door "+str(i))
            quit(1)
            return
        print("CROSS ",i," in, close, out, close")
    stage.queue_free()
    for i in 3:await process_frame
    quit()
