extends SceneTree
## Deterministic endurance regression. Counts physics steps, not wall time or FPS.
const Stage=preload("res://street.gd")
const STEPS=72000

class Circuit extends "res://field_routes.gd":
    var steps:=0
    func tick() -> void:
        await super.tick()
        steps+=1
        if steps>=STEPS:stop_travel=true

    func event(kind:String,details:Dictionary={}) -> void:
        if kind=="arrival":
            check(g.journal.valid(g,g.journal.snapshot(g)),"unique item owners on arrival")
            print("ARRIVAL ",route," step=",steps," day=",details.day," deaths=",details.actor_deaths)
        if kind=="respawn":print("DEATH ",steps," recovered in ",g.plan.at(g.player))

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var folder:=OS.get_environment("HANKOU_FIELD_OUT").simplify_path()
    if not folder.begins_with("/private/tmp/hankou-field-") or not DirAccess.dir_exists_absolute(folder):
        print("Provide a temporary HANKOU_FIELD_OUT directory.")
        quit(2)
        return
    root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
    var stage:=Stage.new()
    stage.visible=false
    root.add_child(stage)
    var probe:=Circuit.new()
    probe.stage=stage
    probe.g=stage.chase
    probe.folder=folder+"/"
    stage.add_child(probe)
    await probe.endurance()
    probe.check(probe.steps>=STEPS,"step count")
    var g=stage.chase
    var copy:=Stage.Chase.new()
    g.save_game()
    copy.checkpoint=g.checkpoint
    probe.check(copy.resume_game(),"load long running world")
    probe.check(copy.homes.claimed==g.homes.claimed and copy.homes.deaths==g.homes.deaths and copy.homes.day==g.homes.day,"shelters after restart")
    probe.check(copy.pack.containers==g.pack.containers and copy.pack.bag==g.pack.bag and copy.pack.items==g.pack.items,"items after restart")
    print("LONG steps=",probe.steps," arrivals=",probe.leg_count," borders=",probe.crossings," deaths=",g.homes.deaths,
          " inputs=",probe.control_events," checks=",probe.checks," failures=",probe.failures)
    var failed:=probe.failures
    stage.queue_free()
    for i in 4:await process_frame
    quit(1 if failed else 0)
