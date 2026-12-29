extends SceneTree
## Render a side-by-side inspection plate from the actual textures. Only the
## preview uses archived files. No preview is imported by the iPhone app.
class Look extends Node2D:
    var old:Dictionary={}
    var new_art:Dictionary={}
    var font:=SystemFont.new()
    var source:=OS.get_environment("ORIGINAL_ART")
    var motion:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
    var previous:Dictionary
    var seconds:=0.0
    var animate:=OS.has_environment("ANIMATE_PLATE")
    const gold:=Color("ffca74")
    const mint:=Color("79e7ca")
    const pale:=Color("e2edf0")
    func _ready() -> void:
        texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
        font.font_names=PackedStringArray(["PingFang SC","Hiragino Sans GB","Noto Sans CJK SC"])
        font.font_weight=600
        previous=JSON.parse_string(FileAccess.get_file_as_string(source+"/motion.json"))
        for name_ in ["p8","p10","walk"]:
            old[name_]=ImageTexture.create_from_image(Image.load_from_file(source+"/"+name_+".png"))
            new_art[name_]=load("res://art/"+name_+".png")

    func txt(x:float,y:float,text_:String,sz:int,col:Color,center:=true) -> void:
        if center: x-=font.get_string_size(text_,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2
        draw_string(font,Vector2(round(x),round(y)),text_,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

    func character(pos:Vector2,enemy:bool,newer:bool) -> void:
        var who:=1 if enemy else 0
        var side:=posmod(int(seconds*.95),8) if animate else 0
        var tex:Texture2D=new_art.walk if newer else old.walk
        var ratio:=4.0 if newer else 4.0*.46
        var inset:=14+int(seconds*15)%10 if animate else (15 if enemy else 0)
        var f:Array
        if newer:
            var facing:=posmod(int(seconds*1.9),int(motion.directions)) if animate else 0
            var jog:=int(motion.idle+motion.cycle)
            inset=jog+int(seconds*30)%int(motion.cycle) if animate else (jog+2 if enemy else 0)
            f=motion.frames[(who*int(motion.directions)+facing)*int(motion.poses)+inset]
        else:
            f=previous.frames[(who*8+side)*32+inset]
        var region:=Rect2(f[0],f[1],f[2],f[3])
        var offset:=Vector2(f[4],f[5])
        draw_set_transform(pos,0,Vector2(1,.32))
        draw_circle(Vector2.ZERO,51,Color("09101c88"))
        draw_set_transform(Vector2.ZERO)
        draw_texture_rect_region(tex,Rect2((pos+offset*ratio).round(),region.size*ratio),region)

    func _draw() -> void:
        draw_rect(Rect2(0,0,1620,850),Color("111d28"))
        var xx:=[419,877,1164,1456]
        var words:=["街边轿车","电动车","丧尸","幸存者"]
        draw_rect(Rect2(35,30,6,39),gold)
        txt(59,62,"江城夜行   /   汉口",34,pale,false)
        txt(1415,60,"同机位素材对照",22,gold,false)
        draw_line(Vector2(32,99),Vector2(1588,99),Color("415058"),1)
        for i in 4:txt(xx[i],149,words[i],25,pale)
        for j in 2:
            var y:=174+j*328
            var shade:=Color("233943")
            draw_rect(Rect2(30,y,1560,308),shade)
            for x in [134,707,1020,1313]:
                draw_line(Vector2(x,y+24),Vector2(x,y+284),Color("b0dce21c"),1)
            var accent:=gold if j==0 else mint
            draw_rect(Rect2(30,y,4,308),accent)
            txt(83,y+160,"上一版" if j==0 else "这一版",23,accent)
            for k in 2:
                var key:="p8" if k==0 else "p10"
                var tex:Texture2D=old[key] if j==0 else new_art[key]
                var ratio:= (3.0 if k==0 else 4.0)*(.5 if j==0 else 1.0)
                var center:=Vector2(xx[k],y+153)
                var pivot:=Vector2(94,86) if k==0 else Vector2(49,60)
                draw_texture_rect(tex,Rect2(center-pivot*ratio*(2 if j==0 else 1),tex.get_size()*ratio),false)
            character(Vector2(xx[2],y+246),true,j==1)
            character(Vector2(xx[3],y+246),false,j==1)

func _initialize() -> void:
    call_deferred("render")

func render() -> void:
    root.content_scale_size=Vector2i(1620,850)
    var layer:=Look.new()
    root.add_child(layer)
    if layer.animate:
        for i in 254:
            layer.seconds=i/30.0
            layer.queue_redraw()
            await RenderingServer.frame_post_draw
            var file:=OS.get_environment("PLATE")+"/pose%03d.png"%i
            if root.get_texture().get_image().save_png(file)!=OK:
                quit(1)
                return
    else:
        for i in 6: await process_frame
        await RenderingServer.frame_post_draw
        var err:=root.get_texture().get_image().save_png(OS.get_environment("PLATE"))
        print("plate ",err)
    quit()
