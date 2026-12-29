extends SceneTree
## Capture from both sides, including the threshold. Fixed scale and camera for comparisons.
class View extends "res://street.gd":
    func _draw() -> void:
        draw_scene()

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    root.content_scale_size=Vector2i(640,400)
    var stage:=View.new()
    root.add_child(stage)
    stage.set_process(false)
    stage.set_physics_process(false)
    for n in 4:await process_frame
    var g:=stage.chase
    stage.scale_world=3
    var dir:=OS.get_environment("SHOT_DIR")
    var sheets:={}
    for e in g.enemies:e.z=3
    for i in g.plan.doors.size():
        var door:=g.plan.doors[i]
        var side:=1.0 if i%2==0 else -1.0
        var name_:String=g.map.addresses[i>>1].id+("_front" if i%2==0 else "_rear")
        stage.camera=g.project(door)+Vector2(0,-31)
        for test in [["open",1.65,true],["shut",1.65,false],["enter",.04,true],["exit",-.04,true],
                ["inside",-1.22,false],["through",-1.22,true],["broken",1.65,true]]:
            g.player=door+Vector2(0,side*test[1])
            g.opened[i]=test[2]
            g.broken[i]=test[0]=="broken"
            stage.queue_redraw()
            await RenderingServer.frame_post_draw
            var path:=dir+"/"+name_+"_"+str(test[0])+".png"
            var frame:=root.get_texture().get_image()
            if i%2==0 and test[0] in ["shut","open"]:
                var key:="Doors" if test[0]=="shut" else "Open"
                var size:=frame.get_size()
                if not sheets.has(key):
                    sheets[key]=Image.create_empty(size.x*3+8,(size.y+4)*ceili(g.plan.lots.size()/3.0)-4,false,frame.get_format())
                    sheets[key].fill(Color("172329"))
                var cell:=Vector2i((i>>1)%3,floori(i/6.0))
                sheets[key].blit_rect(frame,Rect2i(Vector2i.ZERO,size),cell*(size+Vector2i(4,4)))
            if frame.save_png(path)!=OK:
                push_error(path)
                quit(1)
                return
        g.broken[i]=false
        g.opened[i]=i%2==0
    for key in sheets:
        if sheets[key].save_png(dir+"/"+key+".png")!=OK:
            quit(1)
            return
    stage.queue_free()
    for n in 8:await process_frame
    print("DOOR VIEWS ",g.plan.doors.size()*7)
    quit()
