extends SceneTree
## Exercise every pose with the same offsets used by the in-game actor renderer.
const Residents = preload("res://variants.gd")
const Motion = preload("res://actor_motion.gd")
var checks:=0
var failures:=0

func check(ok:bool, label:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        if failures<10:push_error("FAIL "+label)

func bounds(sheet:Texture2D, f:Array) -> bool:
    return (f.size()==6 and f[0]>0 and f[1]>0 and f[2]>0 and f[3]>0
        and f[0]+f[2]<sheet.get_width() and f[1]+f[3]<sheet.get_height()
        and absf(f[4])<56 and absf(f[5])<78)

func verify() -> bool:
    var cast:=Residents.new()
    var copy:=Residents.new()
    var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
    check(cast.COUNT>=6 and cast.SHEETS.size()==cast.COUNT and cast.layout.frames.size()==cast.COUNT,"cast count")
    check(layout.directions==16 and cast.layout.directions==16 and layout.poses==cast.layout.poses,"actor layout")
    var bytes:=0
    var textures:={}
    for look in cast.COUNT:
        var sheet:=cast.texture(look)
        textures[sheet]=true
        bytes+=sheet.get_width()*sheet.get_height()*4
        check(copy.texture(look)==sheet and copy.layout.frames[look]==cast.layout.frames[look],"stable reload")
        check(cast.layout.frames[look].size()==cast.stride+16*cast.FALL_FRAMES,"all clips present")
        for side in 16:
            var motion:=Motion.new(layout,true,Vector2.from_angle(TAU*side/16.0))
            var start:=motion.pose(0)
            check(start==cast.stride+side*int(layout.poses),"heading offset")
            for frame in int(layout.poses):
                var f:=cast.pose(look,start+frame)
                check(bounds(sheet,f) and f[5]<-23 and f[5]+f[3]>=-4,"pose %d/%d/%d" % [look,side,frame])
            for frame in cast.FALL_FRAMES:
                var f:=cast.fall(look,side,frame)
                check(bounds(sheet,f),"fall %d/%d/%d" % [look,side,frame])
                if frame==0:
                    var upright:=cast.pose(look,start)
                    check(f.slice(2)==upright.slice(2),"fall starts on same feet")
    check(textures.size()==cast.COUNT,"unique sheets")
    check(bytes<=50*1048576,"resident texture budget")
    print("RESIDENTS %d roles, %d poses, %.2f MiB RGBA8" % [cast.COUNT,cast.COUNT*(cast.stride+160),bytes/1048576.0])
    return true

func _initialize() -> void:
    check(call("verify")==true,"completed all clips")
    print("VARIANTS %d checks, %d failures" % [checks,failures])
    quit(1 if failures else 0)
