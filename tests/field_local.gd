extends SceneTree
## Run only the on-device probes with the normal main scene and a throwaway slot.
## HANKOU_FIELD_OUT=/private/tmp/hankou-field-test ./tools/godot --headless \
##     --fixed-fps 60 --script "$PWD/tests/field_local.gd" -- --hankou-qa=smoke
const Field=preload("res://field_test.gd")
class LocalField extends Field:
    func finish() -> void:
        # The app stays open on iOS. For a movie, let the desktop mixer
        # release its voices before the editor process exits.
        if DisplayServer.get_name()!="headless":
            stage.set_physics_process(false)
            stage.stop_audio()
            for i in 15:await get_tree().process_frame
        super.finish()
func _initialize() -> void:
    if Field.request().is_empty() or not OS.get_environment("HANKOU_FIELD_OUT").begins_with("/private/tmp/hankou-field-"):
        print("Field probe needs a mode and isolated folder.")
        quit(2)
        return
    call_deferred("run")

func run() -> void:
    root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
    var stage=load("res://street.tscn").instantiate()
    if "--geometry-only" in OS.get_cmdline_user_args():stage.visible=false
    root.add_child(stage)
    if not stage.chase.checkpoint.is_empty():
        push_error("Unexpected real checkpoint in test scene.")
        quit(2)
        return
    stage.add_child(LocalField.new())
