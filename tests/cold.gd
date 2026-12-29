extends SceneTree
## Start the actual main scene with an isolated macOS home, without QA flags.
## The same driver works with the previously installed 0.2.1 data pack.
var stage
var g
var failures:=0
var checks:=0
var slot:="user://hankou-2.save"

func _initialize() -> void:
    var home:=OS.get_environment("HOME").simplify_path()
    if not home.begins_with("/private/tmp/hankou-field-") or not OS.get_user_data_dir().simplify_path().begins_with(home+"/"):
        print("Refusing to use a regular profile.")
        quit(2)
        return
    call_deferred("run")

func expect(ok:bool,key:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        print("COLD FAIL ",key)

func finger(i:int,p:Vector2,down:bool) -> void:
    var e:=InputEventScreenTouch.new()
    e.index=i
    e.position=p
    e.pressed=down
    root.push_input(e,true)

func tap(p:Vector2) -> void:
    finger(1,p,true)
    finger(1,p,false)

func walk(p:Vector2) -> void:
    finger(0,stage.pad(),true)
    for i in 120:
        if g.player.distance_to(p)<.08:break
        var e:=InputEventScreenDrag.new()
        e.index=0
        e.position=stage.pad()+g.project(p-g.player).normalized()*70
        root.push_input(e,true)
        await physics_frame
    finger(0,stage.pad(),false)
    expect(g.player.distance_to(p)<.09,"walk")

func state() -> Array:
    var stocks:={}
    for name_ in g.pack.containers:stocks[name_]=g.pack.containers[name_][2].duplicate()
    return [g.player,g.level,g.pack.bag.duplicate(),g.opened.duplicate(),g.broken.duplicate(),stocks]

func run() -> void:
    var mode:=OS.get_environment("HANKOU_COLD")
    if mode not in ["new","upgrade","resume"]:
        quit(2)
        return
    expect(FileAccess.file_exists(slot)==(mode!="new"),"entry profile")
    if failures or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
        quit(2)
        return
    await scene_changed
    stage=current_scene
    g=stage.chase
    expect(g.checkpoint==slot and not g.trial,"normal checkpoint")
    if mode=="new":
        expect(not stage.paused and g.pack.bag.is_empty(),"fresh main screen")
        await walk(Vector2(3.04,7.15))
        await walk(Vector2(3.05,5.18))
        expect(g.action()=="关门","front door")
        tap(stage.use_button())
        await physics_frame
        await walk(Vector2(3.18,2.55))
        await walk(Vector2(3.44,1.72))
        expect(g.action()=="拾取","food shelf")
        tap(stage.use_button())
        await physics_frame
        expect(g.pack.bag.size()==1 and not g.opened[0],"hold item and door state")
        var reference:=FileAccess.open("user://reference.bin",FileAccess.WRITE)
        reference.store_var(state())
        reference.close()
    else:
        var f:=FileAccess.open("user://reference.bin",FileAccess.READ)
        var ref:Array=f.get_var()
        f.close()
        expect(stage.paused and not stage.inactive,"return paused")
        expect(g.journal.migrated==(mode=="upgrade"),"profile version")
        expect(g.player==ref[0] and g.level==ref[1] and g.pack.bag==ref[2],"position and inventory")
        expect(g.opened.slice(0,ref[3].size())==ref[3] and g.broken.slice(0,ref[4].size())==ref[4],"all old door states")
        var same:=true
        for k in ref[5]:
            if not g.pack.containers.has(k) or ref[5][k]!=g.pack.containers[k][2]:same=false
        expect(same,"all old stock")
        tap(stage.overlay_button().get_center())
        expect(not stage.paused,"continue")
    var at:Vector2=g.player
    var clock:float=g.elapsed
    stage._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    for i in 60:await physics_frame
    expect(stage.inactive and stage.paused and clock==g.elapsed and at==g.player,"frozen on pause")
    expect(FileAccess.file_exists(slot),"primary written")
    stage._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    expect(not stage.inactive and stage.paused,"explicit resume")
    tap(stage.overlay_button().get_center())
    await physics_frame
    expect(not stage.paused and g.elapsed>clock,"play continues")
    print("COLD ",mode," checks=",checks," failures=",failures," bag=",g.pack.bag," containers=",g.pack.containers.size()," doors=",g.opened.size()," pos=",g.player)
    quit(1 if failures else 0)
