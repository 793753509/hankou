extends "res://field_routes.gd"
## Only explicitly requested device runs enter here. All files and the
## checkpoint are kept apart from the user's game and previous backup.
const PREFIX:="--hankou-qa="
const TRIGGER:="user://hankou-qa.txt"
const MODES:=["smoke","record","soak","resume","upgrade","home","city","routes"]
const FIELD:="user://hankou-field/"

static func request() -> String:
    for arg:String in OS.get_cmdline_user_args()+OS.get_cmdline_args():
        if arg.begins_with(PREFIX) and arg.trim_prefix(PREFIX) in MODES:
            return arg.trim_prefix(PREFIX)
    if FileAccess.file_exists(TRIGGER) and FileAccess.get_size(TRIGGER)<=64:
        var mode:=FileAccess.get_file_as_string(TRIGGER).strip_edges().trim_prefix(PREFIX)
        if mode in MODES:return mode
    return ""

const SOAK_SECONDS:=1200
const CAPTURE_US:=100000
var log_file:FileAccess
var movie:FileAccess
var pictures:=0
var last_picture:=0
var start_us:=0
var previous_us:=0
var longest_us:=0
var worst_position:=Vector2.ZERO
var worst_route:=""
var stats:Array[int]=[]
var previous_frame:=0
var second:=0
var reached:=0
var frame_count:=0
var memory_peak:=0
var finished:=false
var suspensions:=0

func _ready() -> void:
    stage=get_parent()
    g=stage.chase
    mode=request()
    if mode.is_empty():return
    if FileAccess.file_exists(TRIGGER):
        if DirAccess.remove_absolute(ProjectSettings.globalize_path(TRIGGER))!=OK:
            push_error("Could not consume the one-shot field marker")
            return
    folder=FIELD
    # Test-only command line runner in the editor. Never honour arbitrary
    # destination paths in an exported game.
    var scratch:=OS.get_environment("HANKOU_FIELD_OUT").simplify_path()
    if OS.has_feature("editor") and scratch.begins_with("/private/tmp/hankou-field-"):
        folder=scratch.trim_suffix("/")+"/"
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:
        push_error("Cannot open field directory.")
        return
    log_file=FileAccess.open(folder+mode+".jsonl",FileAccess.WRITE)
    if not log_file:
        push_error("Cannot write field evidence.")
        return
    g.checkpoint=folder+"temporary.save"
    if mode in ["routes","record","home","city","resume"] and DisplayServer.get_name()!="headless":
        movie=FileAccess.open(folder+mode+".mjpg",FileAccess.WRITE)
        if movie:RenderingServer.frame_post_draw.connect(capture)
        else:check(false,"open capture")
    start_us=Time.get_ticks_usec()
    previous_us=start_us
    previous_frame=Engine.get_frames_drawn()
    event("start",{"mode":mode,"model":OS.get_model_name(),"system":OS.get_name(),"version":OS.get_version(),
        "render":DisplayServer.get_name(),"viewport":str(stage.screen),"safe":str(stage.inset),
        "physics_rate":Engine.physics_ticks_per_second,"unix":Time.get_unix_time_from_system()})
    print("FIELD BEGIN ",mode," ",ProjectSettings.globalize_path(folder))
    call_deferred("run")

func event(kind:String,details:Dictionary={}) -> void:
    if not log_file:return
    var data:Dictionary={"event":kind,"ms":int((Time.get_ticks_usec()-start_us)/1000.0),"route":route,
        "frame":Engine.get_physics_frames(),"shot":pictures,"x":snappedf(g.player.x,.01),"y":snappedf(g.player.y,.01),
        "lot":g.plan.at(g.player),"floor":g.level+1,"hp":g.pack.hp,"input":control_events}
    data.merge(details,true)
    log_file.store_line(JSON.stringify(data))
    if kind!="picture":log_file.flush()

func _notification(what:int) -> void:
    if not log_file or not is_node_ready():return
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,
            NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
        if what==NOTIFICATION_APPLICATION_PAUSED:suspensions+=1
        event("lifecycle",{"what":what,"paused":stage.paused,"inactive":stage.inactive,
            "elapsed":g.elapsed,"bag":g.pack.bag.duplicate(),"unix":Time.get_unix_time_from_system()})

func capture() -> void:
    var now:=Time.get_ticks_usec()
    if not movie or finished or stage.inactive or now-last_picture<CAPTURE_US-2200:return
    var shot:Image=stage.get_viewport().get_texture().get_image()
    if not shot or shot.is_empty():return
    if last_picture==0:last_picture=now-CAPTURE_US
    last_picture=maxi(last_picture+CAPTURE_US,now-CAPTURE_US)
    var target:=960
    if shot.get_width()>target:
        var h:=roundi(float(shot.get_height())*target/shot.get_width()*.5)*2
        shot.resize(target,h,Image.INTERPOLATE_BILINEAR)
    if shot.get_format()!=Image.FORMAT_RGB8:shot.convert(Image.FORMAT_RGB8)
    var jpg:PackedByteArray=shot.save_jpg_to_buffer(.78)
    if jpg.is_empty():return
    movie.store_buffer(jpg)
    pictures+=1
    if pictures%10==0:movie.flush()
    event("picture",{"number":pictures,"at":movie.get_position()})

func _process(_delta:float) -> void:
    if finished or not log_file:return
    var now:=Time.get_ticks_usec()
    var delta:=now-previous_us
    previous_us=now
    if delta>longest_us:
        longest_us=delta
        worst_position=g.player
        worst_route=route
    stats.append(delta)
    var drawn:=Engine.get_frames_drawn()
    # Use fixed one-second wall-clock buckets. A multi-second stall must
    # contribute empty buckets, rather than being counted as one good second.
    while now>=start_us+(second+1)*1000000:
        second+=1
        if mode=="soak" and second>=SOAK_SECONDS:stop_travel=true
        var frames:=frame_count
        if frames>=30:reached+=1
        stats.sort()
        var p95:=stats[mini(stats.size()-1,floori(stats.size()*.95))] if stats.size() else 0
        var mem:=OS.get_static_memory_usage()
        memory_peak=maxi(memory_peak,mem)
        event("second",{"second":second,"frames":frames,"p95_ms":p95/1000.0,"max_ms":longest_us/1000.0,
            "slow_at":str(worst_position),"slow_route":worst_route,"engine_bytes":mem,
            "inputs":control_events,"inactive":stage.inactive,"paused":stage.paused})
        stats.clear()
        longest_us=0
        frame_count=0
    frame_count+=maxi(0,drawn-previous_frame)
    previous_frame=drawn

func run() -> void:
    # A scene can receive its first physics ticks before iOS makes it active.
    # Don't lose the first finger-down or count launch focus as a game gesture.
    await wait_steps(64)
    while stage.inactive:await tick()
    match mode:
        "smoke":
            await escape("rear",false,false)
            await food()
        "routes":await trials()
        "city":await city()
        "home":await home()
        "resume":await recover_bag()
        "upgrade":await upgrade()
        "record":
            await trials()
            await melee()
            await shot()
            await food()
            await home()
        "soak":
            await endurance()
            check(suspensions==0 and second>=SOAK_SECONDS,"uninterrupted run")
            check(reached>=second*.95,"30 fps in at least 95 percent of seconds")
        _:check(false,"pending field case")
    finish()

func finish() -> void:
    if finished:return
    if movie:
        RenderingServer.frame_post_draw.disconnect(capture)
        movie.flush()
        check(pictures>0 and movie.get_error()==OK,"save game frames")
        movie.close()
    if not stage.ended() and not stage.paused and not stage.inventory:tap(stage.pause_button())
    finished=true
    var summary:Dictionary={"mode":mode,"seconds":second,"samples_at_30":reached,"engine_peak_bytes":memory_peak,
        "checks":checks,"failures":failures,"pictures":pictures,"screen_events":control_events,"pauses":suspensions}
    event("done",summary)
    var receipt:=FileAccess.open(folder+mode+"-done.txt",FileAccess.WRITE)
    if receipt:
        receipt.store_line(JSON.stringify(summary))
        receipt.close()
    print("FIELD END ",JSON.stringify(summary))
    if OS.has_feature("editor"):
        get_tree().quit(0 if failures==0 else 1)
