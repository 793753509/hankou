extends SceneTree
## Independent read-only check for the record -> resume device tests.
const Game=preload("res://chase.gd")

func _initialize() -> void:
    var paths:=OS.get_cmdline_user_args()
    if paths.size()!=2:
        quit(2)
        return
    var g:=Game.new()
    var older:Variant=g.journal.read_record(paths[0])
    var newer:Variant=g.journal.read_record(paths[1])
    for s in [older,newer]:
        if not s is Dictionary or not s.get("generation") is int or not g.journal.valid(g,s):
            quit(1)
            return
    if older.generation<1 or newer.generation<=older.generation:
        quit(1)
        return
    newer.generation=older.generation
    if var_to_bytes(older)!=var_to_bytes(newer):
        quit(1)
        return
    print("SAME_PAUSED_WORLD")
    quit(0)
