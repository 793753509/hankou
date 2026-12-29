extends RefCounted
const Terrain=preload("res://terrain.gd")
const Fleet=preload("res://fleet.gd")
const Paint=Color("e5bc72")
var brake_id:=-1
var reverse_id:=-1
var engine:=AudioStreamPlayer.new()
var bridge_bounds:=Rect2()

func _init() -> void:
    for layer in [Terrain.data.bridge.rear,Terrain.data.bridge.front]:
        for tile in layer:
            var area:=Rect2(tile[1],tile[2],tile[3],tile[4])
            bridge_bounds=bridge_bounds.merge(area) if bridge_bounds.has_area() else area

func elevation(s,p:Vector2,deck:=false) -> float:
    if deck:return Terrain.deck_height(p.x)*29.394
    return s.chase.plan.land.altitude(p)*29.394

func add_scenery(s,stack:Array,view:Rect2,body:Rect2) -> void:
    var g=s.chase
    var land=g.plan.land
    var center:=view.get_center()
    var pos:=Vector2(center.x/48+center.y/24,center.y/24-center.x/48)
    var chunk:=Vector2i((pos/12).floor())
    for x in range(chunk.x-3,chunk.x+4):
        for y in range(chunk.y-3,chunk.y+4):
            for tree in land.trees.get(Vector2i(x,y),[]):
                var p:Vector2=tree[0]
                var coords:Rect2=s.decal_bounds(tree[1],p)
                if not view.intersects(coords):continue
                var depth:=p.x+p.y+(.42 if Terrain.data.foliage.has(tree[1]) else 0.)
                var shade:=.34 if body.intersects(coords) and depth>g.player.x+g.player.y else 1.0
                stack.append([depth,tree[1],p,shade])
    for car in g.fleet.vehicles:
        if car.deck or not view.grow(118).has_point(Terrain.project(car.pos)):continue
        stack.append([car.pos.x+car.pos.y,"@car",car,1.0])
    if absf(pos.y-76)>39:return
    for r in land.piers:
        var p:Vector2=r.get_center()
        if view.grow(166).has_point(Terrain.project(p)):
            stack.append([p.x+p.y,"@pier",p,1.0])

func frame(car,rider:bool) -> Array:
    var count_:=int(Fleet.catalog.steps)
    var d:=posmod(roundi(car.axis.angle()*count_/TAU),count_)
    return Fleet.catalog.models[car.kind].frames[d+(count_ if rider and car.two else 0)]

func vehicle(s,car) -> void:
    var ride:bool=s.chase.fleet.driver==car
    var f:=frame(car,ride)
    var at:=Terrain.project(car.pos)-Vector2(0,elevation(s,car.pos,car.deck))
    var rect:=Rect2(at.round()+Vector2(f[4],f[5]),Vector2(f[2],f[3]))
    var sheet:Texture2D=s.picture("fleet"+str(int(Fleet.catalog.models[car.kind].sheet)))
    var player:=Terrain.project(s.chase.player)-Vector2(0,elevation(s,s.chase.player,s.chase.fleet.elevated)+28)
    var obscure:=not ride and rect.has_point(player) and at.y>player.y+25
    s.draw_texture_rect_region(sheet,rect,Rect2(Vector2(f[0],f[1]),rect.size),Color(1,1,1,.5 if obscure else 1))
    if ride:
        var fwd:Vector2=car.axis*car.half.x
        var from:=Terrain.project(car.pos+fwd)-Vector2(0,elevation(s,car.pos,car.deck)+12)
        var light:=from+Terrain.project(car.axis*.65)
        s.draw_texture_rect(s.halo,Rect2(light-Vector2(26,18),Vector2(52,36)),false,Color("ffe39785"))
        if s.chase.fleet.brake:
            var rear:=at-Terrain.project(fwd)-Vector2(0,15)
            s.draw_texture_rect(s.halo,Rect2(rear-Vector2(19,12),Vector2(38,24)),false,Color("ff5438d2"))

func pillar(s,p:Vector2) -> void:
    var span:Dictionary=Terrain.data.bridge
    var tile:Array=span.base[1 if p.x in span.towers else 0]
    s.draw_texture(s.picture(tile[0]),Terrain.project(p)+Vector2(tile[1],tile[2]))

# Only dissolve foliage or steel in front of the player. Subdivide the affected
# tiles on common world-space lines so the fade is continuous across seams.
func draw_occluder(s,texture:Texture2D,area:Rect2,body:Rect2,fade:float) -> void:
    if fade==0 or not area.intersects(body.grow(fade)):
        s.draw_texture(texture,area.position)
        return
    var xs:PackedFloat32Array=[area.position.x]
    var ys:PackedFloat32Array=[area.position.y]
    for edge in [body.position.x-fade,body.position.x-fade*.5,body.position.x,body.end.x,body.end.x+fade*.5,body.end.x+fade]:
        if edge>area.position.x and edge<area.end.x:xs.append(edge)
    for edge in [body.position.y-fade,body.position.y-fade*.5,body.position.y,body.end.y,body.end.y+fade*.5,body.end.y+fade]:
        if edge>area.position.y and edge<area.end.y:ys.append(edge)
    xs.append(area.end.x)
    ys.append(area.end.y)
    for i in xs.size()-1:
        for j in ys.size()-1:
            var corners:=PackedVector2Array([Vector2(xs[i],ys[j]),Vector2(xs[i+1],ys[j]),
                    Vector2(xs[i+1],ys[j+1]),Vector2(xs[i],ys[j+1])])
            var uv:=PackedVector2Array()
            var colors:=PackedColorArray()
            for p in corners:
                var gap:Vector2=(p-body.get_center()).abs()-body.size*.5
                var a:=smoothstep(0,fade,gap.max(Vector2.ZERO).length())
                colors.append(Color(1,1,1,lerpf(.13,1,a)))
                uv.append((p-area.position)/area.size)
            s.draw_polygon(corners,colors,uv,texture)

func bridge_layer(s,tiles:Array,view:Rect2,body:Rect2,fade:float) -> void:
    for tile in tiles:
        var area:=Rect2(tile[1],tile[2],tile[3],tile[4])
        if area.intersects(view):
            draw_occluder(s,s.picture(tile[0]),area,body,fade)

func bridge(s,view:Rect2,body:Rect2) -> void:
    if not bridge_bounds.intersects(view):return
    var fleet=s.chase.fleet
    var span:Dictionary=Terrain.data.bridge
    var occlusion:=body.grow(7 if fleet.driver else 3)
    bridge_layer(s,span.rear,view,occlusion,0 if fleet.elevated else 118)
    for car in fleet.vehicles:
        if car.deck and view.grow(134).has_point(Terrain.project(car.pos)-Vector2(0,elevation(s,car.pos,true))):
            vehicle(s,car)
    if fleet.elevated and not fleet.driver:s.actor(-1)
    bridge_layer(s,span.front,view,occlusion,46 if fleet.elevated else 118)

func block_texture(s,i:int,room:bool,cut:=false) -> void:
    var info:Dictionary=s.chase.map.addresses[i]
    var region:Array=info.room if room or cut else info.ext
    var tex:Texture2D=s.picture(("suite" if room or cut else "block")+"%03d"%(i-29))
    var at:=Terrain.project(Vector2(info.center[0],info.center[1])).round()
    s.draw_texture(tex,at+Vector2(region[0],region[1]),Color(1,1,1,.8 if cut else 1))
    var kind:=int(info.style)
    var windows:Array=s.chase.plan.windows
    var sill:=Terrain.project(windows[i])
    var tangent:=Terrain.project(s.chase.plan.normals[i].orthogonal()*.71)
    var low:=room or cut
    var frame_height:=Vector2(0,24 if low else 46)
    var trim:=Vector2(0,14)
    if low:
        s.draw_line(sill-tangent-trim,sill+tangent-trim,Color("b0d9ce"),2)
    if s.chase.homes.window_broken.has(i) or s.chase.homes.window_strong.has(i):
        s.draw_colored_polygon(PackedVector2Array([sill-tangent-trim,sill+tangent-trim,sill+tangent-frame_height,sill-tangent-frame_height]),Color("21323a"))
        if s.chase.homes.window_strong.has(i):
            for h in ([16,23] if low else [19,31,42]):
                s.draw_line(sill-tangent-Vector2(0,h+1),sill+tangent-Vector2(0,h-1),Color("a87445"),4)
        else:
            for u in [-.82,-.21,.14,.57]:
                var shard:Vector2=sill+tangent*float(u)-trim
                s.draw_line(shard,shard+Vector2(3,-4),Color("c4f5fb"),1.6)
    for j in [0,1]:
        if j==1 and not low:continue
        var door:=2*i+int(j)
        var p:=Terrain.project(s.chase.plan.doors[door])
        var edge:=Terrain.project(s.chase.plan.front_axis[i].orthogonal()*.85)
        var h:=Vector2(0,13 if low else 49)
        var color:Color=[Color("754231"),Color("386268"),Color("676a68"),Color("375364"),Color("457573"),Color("603828"),Color("873c23"),Color("625038")][kind]
        if s.chase.broken[door]:
            for q in range(-3,4,2):
                var p0:=p+edge*q*.24
                s.draw_line(p0,p0+Vector2(q,-3-(q+3)%5),Color("b4895f"),3)
        elif s.chase.opened[door]:
            s.draw_line(p-edge,p+edge,Paint,2)
            if not low and kind in [2,3]:
                for t in [41,45,49]:
                    s.draw_line(p-edge-Vector2(0,t),p+edge-Vector2(0,t),color.lightened(.24),3)
            elif not low:
                # Recess the folded leaf within the opening on its own wall.
                var left:=p-edge*.94
                s.draw_colored_polygon(PackedVector2Array([left,left+edge*.18,left+edge*.18-h,left-h]),color)
            if not low:
                s.draw_texture_rect(s.halo,Rect2(p-Vector2(43,42),Vector2(86,71)),false,Color(1,.65,.21,.21))
        else:
            s.draw_colored_polygon(PackedVector2Array([p-edge,p+edge,p+edge-h,p-edge-h]),color)
            if kind in [2,3]:
                for t in range(1,int(h.y),5):
                    s.draw_line(p-edge-Vector2(0,t),p+edge-Vector2(0,t),color.darkened(.42),2)
            else:
                if kind in [1,4,7] and not low:
                    for direction in [-1,1]:
                        var a:Vector2=p+edge*.07*direction
                        var b:Vector2=p+edge*.88*direction
                        s.draw_colored_polygon(PackedVector2Array([a-h*.28,b-h*.28,b-h*.91,a-h*.91]),Color("8baaa3"))
                        s.draw_line(a-h*.45,b-h*.68,Color("b8d5c5"),2)
                for q in [-.85,0,.85]:
                    var at_:Vector2=p+edge*float(q)
                    s.draw_line(at_,at_-h,color.darkened(.5),2)
                s.draw_circle(p+edge*.15-h*.42,2.4,Paint)
            if s.chase.homes.reinforced.has(door):
                for t in [.28,.64]:
                    s.draw_line(p-edge-h*float(t),p+edge-h*float(t),Color("be905d"),4)

func control(s,id:int,p:Vector2) -> bool:
    var fleet=s.chase.fleet
    if p.distance_to(s.use_button())<79:s.pressed=true
    elif p.distance_to(s.attack_button())<71:brake_id=id
    elif p.distance_to(s.push_button())<59:reverse_id=id
    elif p.distance_to(s.hush_button())<56:fleet.horn(s.chase)
    else:return p.x>s.screen.x*.46
    return true

func hud(s) -> void:
    var f=s.chase.fleet
    var car=f.driver
    var at:Vector2=s.inset+Vector2(145,141)
    s.panel(Rect2(at-Vector2(141,35),Vector2(282,70)),s.GLASS,Color("4e746e"),14)
    s.label(at-Vector2(123,9),car.name,21,s.PAPER)
    s.label(at+Vector2(68,-9),"%02d km/h"%roundi(absf(f.speed)*3.6),22,s.GOLD,true)
    s.draw_rect(Rect2(at+Vector2(-122,17),Vector2(244,5)),Color("3a4d50"))
    s.draw_rect(Rect2(at+Vector2(-122,17),Vector2(244*clampf(absf(f.speed)/car.limit,0,1),5)),s.MINT)
    var b:Vector2=s.attack_button()
    s.circle_button(b,61,s.GOLD if f.brake else s.PAPER,Color("aa542a") if f.brake else s.GLASS)
    s.label(b,"刹车",23,s.PAPER,true)
    b=s.push_button()
    s.circle_button(b,47,s.GOLD if f.reverse else s.PAPER,s.GLASS)
    s.label(b,"倒车",20,s.PAPER,true)
    b=s.hush_button()
    s.circle_button(b,47,s.MINT,s.GLASS)
    s.label(b,"鸣笛",20,s.MINT,true)
    b=s.use_button()
    s.circle_button(b,66,s.GOLD,Color("352813de"))
    s.label(b-Vector2(0,12),"下车",24,s.GOLD,true)
    s.label(b+Vector2(0,16),"原地停靠",16,s.PAPER,true)
