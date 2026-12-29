extends SceneTree
## Wider fixed camera for inspecting the roofline. Uses the in-game scene and
## z-order at the native pixel scale. It never changes the gameplay camera.
class View extends "res://street.gd":
    func _draw() -> void:
        draw_scene()

func _initialize() -> void:
    call_deferred("capture")

func capture() -> void:
    root.content_scale_size=Vector2i(1760,960)
    var view:=View.new()
    root.add_child(view)
    view.set_process(false)
    view.set_physics_process(false)
    for n in 5: await process_frame
    view.camera=Vector2(42,0)
    view.scale_world=1
    view.queue_redraw()
    await RenderingServer.frame_post_draw
    var file:=OS.get_environment("SHOT_DIR")+"/Block.png"
    var err:=root.get_texture().get_image().save_png(file)
    print("Street view ",file," ",err)
    view.queue_free()
    for n in 8: await process_frame
    quit(err)
