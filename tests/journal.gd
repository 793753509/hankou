extends SceneTree
const Sim=preload("res://chase.gd")
var n:=0
var errors:=0

func assert_ok(value:bool,what:String) -> void:
    n+=1
    if not value:
        errors+=1
        print("FAIL ",what)

func _initialize() -> void:
    var game:=Sim.new()
    var base:=OS.get_environment("TEST_SAVE")+".write"
    var old:=OS.get_environment("TEST_SAVE").get_base_dir().get_base_dir().path_join("tests/fixtures/legacy.save")
    var bytes:=FileAccess.get_file_as_bytes(old)
    var f:=FileAccess.open(base,FileAccess.WRITE)
    f.store_buffer(bytes)
    f.close()
    game.checkpoint=base
    var saved:Array=game.journal.read_record(base)
    assert_ok(game.resume_game() and game.journal.migrated,"read actual old checkpoint")
    assert_ok(game.player==saved[1] and game.level==saved[2] and game.pack.bag==saved[4][2],"old actor")
    assert_ok(game.opened.slice(0,18)==saved[5] and game.broken.slice(0,18)==saved[6],"old door states")
    var ok:=true
    for key in saved[4][1]:
        if not game.pack.containers.has(key) or game.pack.containers[key][2]!=saved[4][1][key][2]:ok=false
    assert_ok(ok,"old stocks exactly match")
    assert_ok(game.pack.containers.has("noodle05") and game.pack.containers.noodle05[2].size()==1,"new stock")
    game.pack.hp=61
    game.guide.enabled=false
    game.save_game()
    assert_ok(FileAccess.get_file_as_bytes(base+".bak")==bytes,"old backup preserved")
    game.pack.hp=87
    game.save_game()
    var checkpoint:Dictionary=game.journal.read_record(base)
    assert_ok(checkpoint.has("actors") and checkpoint.has("world") and not checkpoint.world.has("bag"),"separate records")
    var next:=Sim.new()
    next.checkpoint=base
    assert_ok(next.resume_game() and next.pack.hp==87 and not next.guide.enabled,"complete write")
    var current:=FileAccess.get_file_as_bytes(base)
    var copy:=FileAccess.get_file_as_bytes(base+".bak")
    f=FileAccess.open(base+".tmp",FileAccess.WRITE)
    f.store_buffer(current.slice(0,41))
    f.close()
    assert_ok(next.resume_game() and next.pack.hp==87,"partial temporary ignored")
    f=FileAccess.open(base,FileAccess.WRITE)
    f.store_buffer(current.slice(0,47))
    f.close()
    assert_ok(next.resume_game() and next.journal.recovered and next.pack.hp==61 and next.message.contains("备份"),"recover interrupted primary")
    next.save_game()
    assert_ok(FileAccess.get_file_as_bytes(base+".bak")==copy and next.resume_game() and next.pack.hp==61,"good backup survives repair")
    current[37]^=1
    f=FileAccess.open(base,FileAccess.WRITE)
    f.store_buffer(current)
    f.close()
    assert_ok(next.resume_game() and next.journal.recovered,"bit error fallback")
    checkpoint.version=990
    f=FileAccess.open(base,FileAccess.WRITE)
    f.store_var(checkpoint)
    f.close()
    var future:=FileAccess.get_file_as_bytes(base)
    assert_ok(not next.resume_game() and next.journal.blocked,"newer save protected")
    next.save_game()
    assert_ok(FileAccess.get_file_as_bytes(base)==future,"future version retained")
    print("JOURNAL ",n," checks, ",errors," failures, old stock locations ",saved[4][1].size()," preserved, interrupted write recovered")
    quit(1 if errors else 0)
