extends SceneTree
## Exercise the desktop developer preview's normal window-close signal.
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var scene=load("res://street.tscn").instantiate()
    root.add_child(scene)
    for i in 24: await process_frame
    if not scene.rain.playing:
        push_error("no rain before closing")
        quit(1)
        return
    scene.play_sound("door")
    await process_frame
    root.close_requested.emit()
    await create_timer(1.0).timeout
    push_error("window did not close")
    quit(1)
