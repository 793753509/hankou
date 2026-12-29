extends SceneTree
## Capture the three districts with the normal scene renderer. No save, no UI.
class View extends "res://street.gd":
    func _draw() -> void:
        draw_scene()

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var folder:=OS.get_environment("SHOT_DIR")
    if folder.is_empty():
        push_error("Set SHOT_DIR to an output folder")
        quit(1)
        return
    root.content_scale_size=Vector2i(1360,760)
    var stage:=View.new()
    root.add_child(stage)
    stage.set_physics_process(false)
    stage.set_process(false)
    for n in 5:await process_frame
    var g:=stage.chase
    var shots:=[
        ["OldTown",-34.2,9.9,0,1.2,-5,-88],
        ["Jianghan",4,8.1,0,1.15,0,-98],
        ["Bund",44.6,9.77,0,.97,26,-161],
        ["Clock",38,8.48,0,1.3,38,-236],
        ["Ferry",55.23,8.8,0,1.65,64,-47],
        ["Wharf",58.77,10.11,0,1.78,88,-16],
        ["Classroom",-41.6,-9.75,0,2.22,5,-66],
        ["Waiting",53,5.6,0,2.2,0,-57],
        ["Chimes",39.77,3.21,3,2.12,0,-40],
        ["North",-5.8,-27,0,1.25,0,-127],
        ["Radio",50,-27,0,1.38,0,-142],
        ["Studio",-28,-28,0,1.13,0,-144],
        ["Press",23.2,-28.6,0,1.15,0,-153],
        ["Bath",-44,47.1,0,1.14,0,-157],
        ["South",-6,48,0,1.22,0,-146],
        ["Cinema",8,51,0,1.12,0,-178],
        ["Pier",51,51,0,1.45,0,-147],
        ["Courtyard",-40.18,5.24,0,2.3,0,-49],
    ]
    var failed:=false
    for shot in shots:
        g.level=shot[3]
        g.player=Vector2(shot[1],shot[2])
        if not g.walkable(g.player,g.level):
            push_error("non-playable capture "+shot[0])
            failed=true
        stage.scale_world=shot[4]
        stage.camera=g.project(g.player)+Vector2(shot[5],shot[6])
        stage.queue_redraw()
        await RenderingServer.frame_post_draw
        if root.get_texture().get_image().save_png(folder+"/"+shot[0]+".png")!=OK:
            push_error("capture failed "+shot[0])
            failed=true
    stage.queue_free()
    for n in 6:await process_frame
    print("CITY VIEWS ",shots.size())
    quit(1 if failed else 0)
