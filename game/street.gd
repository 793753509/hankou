extends Node2D

const FieldTest=preload("res://field_test.gd")
var roads:=preload("res://road_view.gd").new()
const Terrain=preload("res://terrain.gd")
const Chase = preload("res://chase.gd")
const ActorMotion = preload("res://actor_motion.gd")
const Walk = preload("res://art/walk.png")
const Doors=preload("res://art/doors.png")
const Refuge=preload("res://refuge_ui.gd")
var refuge:=Refuge.new()
const Variants=preload("res://variants.gd")
var variants:=Variants.new()
var manual:=preload("res://expedition_ui.gd").new()
var pinned:=""
var streaming:={}
var requested:={}
var released:=0
const FontSC = preload("res://art/han.ttf")
const Combat=preload("res://art/combat.png")
var swings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/melee.json"))
var melee_sheets:=[preload("res://art/melee0.png"),preload("res://art/melee1.png"),preload("res://art/melee2.png")]
var motions:Array[ActorMotion]=[]
var mapping:=false
var inventory:=false
var selected:=0
var hit:=false
var firing:=-1
var shove:=false
const GOLD := Color("ffcd74")
const MINT := Color("7fe8c5")
const RED := Color("ff705b")
const PAPER := Color("fff5dd")
const DARK := Color("101e27")
const GLASS := Color("091924de")
const WORLD_CENTER := Vector2(-66,78)

var chase := Chase.new()
var motion: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
var survivor := ActorMotion.new(motion,false,chase.facing)
var pursuer := ActorMotion.new(motion,true,chase.lead.heading)
var art := {}
var clip := {}
var voices: Array[AudioStreamPlayer] = []
var rain := AudioStreamPlayer.new()
var muted := false
var paused := false
var closing := false
var inactive := false
var clock := 0.0
var camera := WORLD_CENTER
var screen := Vector2(1360,630)
var inset := Vector2(42,20)
var scale_world := 2.1
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var pressed := false
var pulse := 0.0
var quiet := false
var best := 0.0
var fade := 1.0
var fog: GradientTexture2D
var halo: GradientTexture2D
var typeface := FontVariation.new()
var hint_obstacles:Array[Rect2]=[]

func radial(inner: Color, outer: Color) -> GradientTexture2D:
    var g := GradientTexture2D.new()
    g.gradient = Gradient.new()
    g.gradient.colors = PackedColorArray([inner,outer])
    g.width=256
    g.height=256
    g.fill=GradientTexture2D.FILL_RADIAL
    g.fill_from=Vector2(0.5,0.5)
    g.fill_to=Vector2(0.5,0)
    return g

func _ready() -> void:
    var qa:=FieldTest.request()
    if get_tree().current_scene==self and qa.is_empty():
        chase.checkpoint="user://hankou-2.save"
        if chase.resume_game():
            paused=chase.phase==Chase.Phase.RUNNING
            camera=Chase.project(chase.player)
            fade=0
    reset_actors()
    typeface.base_font=FontSC
    typeface.variation_embolden=0.52
    fog=radial(Color.TRANSPARENT,Color("06101997"))
    fog.gradient.offsets=PackedFloat32Array([.39,1.0])
    halo=radial(Color.WHITE,Color(1,1,1,0))
    for key:String in chase.map.offsets:
        # Props shared across all three districts use the same resource.
        if key.begins_with("p") or not chase.map.has("sizes"):
            art[key]=load("res://art/"+key+".png")
    add_child(roads.engine)
    roads.engine.stream=load("res://art/motor.wav")
    if DisplayServer.get_name()!="headless":
        roads.engine.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
        roads.engine.stream.loop_end=int(roads.engine.stream.get_length()*roads.engine.stream.mix_rate)
    for name_ in ["horn","ignition","crash","signal","scrap","rattle","step","alert","vault","door","knock","caught","safe","impact","shot","pick","swing"]:
        clip[name_]=load("res://art/"+name_+".wav")
        var v:=AudioStreamPlayer.new()
        add_child(v)
        voices.append(v)
    add_child(rain)
    rain.stream=preload("res://art/rain.wav")
    rain.volume_db=-11
    if DisplayServer.get_name() != "headless":
        rain.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
        rain.stream.loop_end=int(rain.stream.get_length()*rain.stream.mix_rate)
        rain.play()
    chase.sound.connect(play_sound)
    var keys:={"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],
        "use":[KEY_E,KEY_SPACE],"stealth":[KEY_SHIFT],"restart":[KEY_R],"pause_game":[KEY_ESCAPE,KEY_P],"audio":[KEY_M]}
    for k in keys:
        InputMap.add_action(k)
        for code in keys[k]:
            var ev:=InputEventKey.new()
            ev.physical_keycode=code
            InputMap.action_add_event(k,ev)
    get_viewport().size_changed.connect(layout)
    if not OS.has_feature("ios") and DisplayServer.get_name()!="headless":
        get_tree().auto_accept_quit=false
        get_window().close_requested.connect(close_preview)
    layout()
    update_audio()
    if get_tree().current_scene==self and not qa.is_empty():add_child(FieldTest.new())

func layout() -> void:
    screen=get_viewport_rect().size
    inset=Vector2(45,23)
    if OS.has_feature("ios"):
        var safe:=DisplayServer.get_display_safe_area()
        var win:=Vector2(DisplayServer.window_get_size())
        if safe.has_area() and win.x>0 and win.y>0:
            var gap:=Vector2(safe.position).max(win-Vector2(safe.end))*screen/win
            inset=gap.max(inset)
    scale_world=screen.y/chase.jobs.view
    stick_origin=pad()
    stop_input()

func pad() -> Vector2:
    return Vector2(inset.x+104,screen.y-inset.y-103)

func use_button() -> Vector2:
    return screen-inset-Vector2(93,100)

func hush_button() -> Vector2:
    return use_button()+Vector2(-145,23)

func pause_button() -> Vector2:
    return Vector2(screen.x-inset.x-32, inset.y+32)

func audio_button() -> Vector2:
    return pause_button()-Vector2(77,0)

func play_sound(s: String) -> void:
    if muted or paused or DisplayServer.get_name()=="headless":
        return
    var v:=voices.pop_back() as AudioStreamPlayer
    voices.push_front(v)
    v.stream=clip[s]
    v.volume_db= -15 if s=="step" else -8
    v.pitch_scale=1.0+sin(clock*17)*.12 if s=="step" else 1.0
    v.play()

func stop_input() -> void:
    map_finger=-1
    roads.brake_id=-1
    roads.reverse_id=-1
    chase.fleet.brake=false
    chase.fleet.reverse=false
    stick_id=-1
    stick=Vector2.ZERO
    pressed=false
    pulse=0
    chase.buffer=0
    firing=-1
    hit=false
    shove=false

func retry(fresh:=true) -> void:
    refuge.section=""
    inventory=false
    stop_input()
    paused=false
    quiet=false
    camera=WORLD_CENTER
    destination=-1
    itinerary.clear()
    fade=1.0
    pinned=""
    var view:=chase.jobs.view
    chase.reset()
    chase.jobs.view=view
    reset_actors()
    if fresh:chase.save_game()
    update_audio()

func toggle_pause() -> void:
    stop_input()
    paused=not paused
    if paused:chase.save_game()
    update_audio()

func update_audio() -> void:
    var suspended:=muted or paused or inactive or inventory
    rain.stream_paused=suspended
    roads.engine.stream_paused=suspended
    for voice in voices:
        voice.stream_paused=suspended

func close_preview() -> void:
    if closing: return
    chase.save_game()
    closing=true
    set_physics_process(false)
    set_process_input(false)
    stop_audio()
    # Allow the mixer to retire the loop before tearing down the preview.
    await get_tree().create_timer(.12).timeout
    get_tree().quit()

func ended() -> bool:
    return chase.phase>=Chase.Phase.ESCAPED

func _notification(what: int) -> void:
    if not is_node_ready() or closing: return
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
        chase.save_game()
        inventory=false
        refuge.section=""
        inactive=true
        stop_input()
        if chase.phase==Chase.Phase.RUNNING:
            paused=true
        update_audio()
    elif what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_APPLICATION_RESUMED:
        inactive=false
        update_audio()

func _input(e: InputEvent) -> void:
    if inactive: return
    if e is InputEventKey and e.pressed and not e.echo:
        if inventory:
            if e.keycode in [KEY_ESCAPE,KEY_B,KEY_TAB,KEY_H,KEY_C]:open_panel(false)
            elif refuge.section!="":return
            elif not mapping and e.keycode>=KEY_1 and e.keycode<=KEY_8:manage(slot(e.keycode-KEY_1).get_center())
            elif not mapping and e.keycode==KEY_ENTER:manage(screen*.5+Vector2(186,162))
            return
        if not ended() and not paused and not chase.trial and not chase.on_stairs and chase.vault_left<=0:
            if chase.fleet.driver and e.keycode in [KEY_B,KEY_C,KEY_H,KEY_G,KEY_J,KEY_K]:
                if e.keycode==KEY_H:chase.fleet.horn(chase)
                return
            if e.keycode in [KEY_B,KEY_TAB]:open_panel(e.keycode==KEY_TAB)
            if e.keycode==KEY_H:refuge.show(self)
            if e.keycode==KEY_C:manual.show(self)
            if e.keycode==KEY_G:toggle_guide()
            if e.keycode==KEY_K:shove=true
            if e.keycode==KEY_J:hit=true
        if e.is_action_pressed("restart"):
            retry()
        elif e.is_action_pressed("pause_game") and not ended():
            toggle_pause()
        elif e.is_action_pressed("audio"):
            muted=not muted
            update_audio()
        elif e.is_action_pressed("use"):
            if paused: toggle_pause()
            elif ended(): retry()
            else: pressed=true
        elif e.is_action_pressed("stealth"):
            quiet=not quiet
    elif e is InputEventScreenTouch:
        touch(e.index,e.position,e.pressed and not e.canceled)
    elif e is InputEventScreenDrag:
        drag(e.index,e.position)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        touch(100,e.position,e.pressed)
    elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
        drag(100,e.position)

func touch(id: int,p: Vector2,down: bool) -> void:
    if inventory and mapping and refuge.section=="":
        if down and map_finger<0:
            map_finger=id
            map_start=p
            map_held=map_camera
            map_moved=false
        elif not down and id==map_finger:
            map_finger=-1
            if not map_moved and p.distance_to(map_start)<15:inspect_map(p)
        return
    if not down:
        if id==roads.brake_id:roads.brake_id=-1
        if id==roads.reverse_id:roads.reverse_id=-1
        if id==firing:firing=-1
        if id==stick_id:
            stick_id=-1
            stick=Vector2.ZERO
        return
    if inventory:
        if refuge.section=="jobs":manual.press(self,p)
        elif refuge.section!="":refuge.press(self,p)
        else:manage(p)
        return
    if ended() or paused:
        if paused:
            for i in 3:
                if zoom_button(i).has_point(p):
                    chase.jobs.view=[300,390,465][i]
                    layout()
                    chase.save_game()
                    return
        if paused and mode_button().has_point(p):
            switch_mode()
        elif overlay_button().has_point(p):
            if paused: toggle_pause()
            else: retry()
        elif paused and Rect2(screen*.5+Vector2(-160,119),Vector2(320,66)).has_point(p):
            retry()
        return
    if p.distance_to(pause_button())<43:
        toggle_pause()
    elif p.distance_to(audio_button())<42:
        muted=not muted
        update_audio()
    elif not chase.trial and chase.homes.sleeping:
        chase.homes.wake(chase)
        stop_input()
    elif chase.fleet.driver:
        if p.distance_to(map_button())<60:open_panel(true)
        elif not roads.control(self,id,p) and stick_id<0 and p.y>screen.y*.33:
            stick_id=id
            stick_origin=pad() if p.distance_to(pad())<97 else p
            drag(id,p)
    elif not chase.trial and Rect2(guide_button()-Vector2(142,36),Vector2(284,72)).has_point(p):
        toggle_guide()
    elif not chase.trial and not chase.on_stairs and chase.vault_left<=0 and manual.button(self).has_point(p):
        manual.show(self)
    elif not chase.trial and not chase.on_stairs and chase.vault_left<=0 and Rect2(home_button()-Vector2(59,36),Vector2(118,72)).has_point(p):
        refuge.show(self)
    elif not chase.trial and p.distance_to(bag_button())<59 and not chase.on_stairs and chase.vault_left<=0:
        open_panel(false)
    elif not chase.trial and p.distance_to(map_button())<60:
        open_panel(true)
    elif not chase.trial and manual.quick_action(self,p):
        return
    elif not chase.trial and p.distance_to(attack_button())<71:
        hit=true
        firing=id
    elif not chase.trial and p.distance_to(push_button())<57:
        shove=true
    elif p.distance_to(use_button())<82:
        pressed=true
    elif p.distance_to(hush_button())<62:
        quiet=not quiet
        chase.notify_player("放轻脚步" if quiet else "恢复跑动")
    elif stick_id<0 and p.x<screen.x*.46 and p.y>screen.y*.33:
        stick_id=id
        stick_origin=pad() if p.distance_to(pad())<97 else p
        drag(id,p)

func drag(id: int,p: Vector2) -> void:
    if mapping and inventory and id==map_finger:
        if p.distance_to(map_start)>12:map_moved=true
        if map_moved:
            focus_zone=-2
            var t:Vector2=map_held-(p-map_start)/map_factor
            var world:=Vector2(t.x/48+t.y/24,t.y/24-t.x/48)
            map_camera=Chase.project(world.clamp(chase.plan.block.position,chase.plan.block.end))
        return
    if stick_id==id:
        var m:=(p-stick_origin)/68.0
        stick=m.normalized()*clampf((m.length()-.11)/.89,0,1)

func _physics_process(dt:float) -> void:
    if inactive or paused or ended() or inventory:return
    var direction:=stick if stick_id!=-1 else Input.get_vector("left","right","up","down")
    if pressed:pulse=.32
    pulse=maxf(0,pulse-dt)
    var start:=chase.player
    var deaths:=chase.homes.deaths
    var old_floor:=chase.level
    var was_up:=chase.climbing_to>old_floor
    var origins:Array[Vector2]=[]
    for e in chase.enemies:origins.append(e.pos)
    if shove or firing>=0 or hit or Input.is_key_pressed(KEY_J):chase.attack(shove)
    hit=false
    shove=false
    var was_driving:=chase.fleet.driver!=null
    chase.fleet.brake=roads.brake_id>=0 or Input.is_key_pressed(KEY_J)
    chase.fleet.reverse=roads.reverse_id>=0 or Input.is_key_pressed(KEY_K)
    chase.advance(dt,direction,pressed,quiet)
    if was_driving!=(chase.fleet.driver!=null):
        if chase.fleet.driver and itinerary.stop==chase.fleet.driver.pos:itinerary.clear()
        stop_input()
        quiet=false
    if deaths!=chase.homes.deaths:
        camera=Chase.project(chase.player)+Vector2(0,-27)
        fade=.6
        stop_input()
        reset_actors()
        return
    if old_floor!=chase.level:
        camera+=Chase.project(chase.player)-stair_feet(start,chase.tread,was_up,1)
    var walk:=start.direction_to(chase.player)*chase.stride
    var vault:=1-chase.vault_left/.36 if chase.vault_left>0 else -1.0
    var reach:=chase.vault_to-chase.vault_from if vault>=0 else Vector2.ZERO
    survivor.advance(dt,walk,chase.running,stair_progress(false),vault,reach)
    if chase.strike>0:
        survivor.angle=chase.attack_dir.angle()
        survivor.direction=roundi(survivor.angle*16/TAU)
    for i in chase.enemies.size():
        var e:=chase.enemies[i]
        var knock:=-1.0
        var aim:=Vector2.ZERO
        if e.hurt>0:
            aim=e.heading
            knock=clampf(e.hurt/.67,0,.43)
        elif e.pounding>=0:
            knock=fposmod(chase.pressure[e.pounding]*2.8+.5,1)
            aim=chase.plan.doors[e.pounding]-e.pos
        elif e.swing>0:
            knock=1-e.swing/.4
            aim=chase.player-e.pos
        elif e.z!=chase.level and stair_progress(true,i)>.42:
            aim=e.seen-e.waypoint
        motions[i].advance(dt,e.pos-origins[i],e.memory>0,stair_progress(true,i),knock,aim)
    if chase.phase==Chase.Phase.ESCAPED and (best==0 or best>chase.elapsed):best=chase.elapsed
    pressed=false

func _process(dt:float) -> void:
    if not paused and not ended() and not inactive and not inventory:clock+=dt
    if not chase.trial and chase.jobs.tracking:
        if itinerary.stop.is_finite():itinerary.clear()
        destination=chase.jobs.destination(chase)
        pinned=chase.jobs.target(chase)
    elif pinned!="" and chase.jobs.salvaged.get(pinned,0)==chase.homes.day:
        pinned=""
        destination=-1
    if chase.fleet.driver and DisplayServer.get_name()!="headless":
        roads.engine.volume_db= -22+minf(7,absf(chase.fleet.speed)*.68)
        roads.engine.pitch_scale=(1.5 if chase.fleet.driver.two else .94)+minf(1.5,absf(chase.fleet.speed)*.113)
        if not roads.engine.playing and not (inactive or paused or muted or inventory):roads.engine.play()
    elif roads.engine.playing:roads.engine.stop()
    var pc:=Chase.project(chase.player)
    var target:=pc+Vector2(8,-27)
    var lot:=chase.plan.at(chase.player)
    if lot>=0:
        var center:=Chase.project(chase.plan.lots[lot].get_center())
        target=(center+Vector2(0,-37 if chase.level>0 else -27)).lerp(pc,.43)
    elif chase.player.y>=6 and not chase.crossed and chase.player.distance_to(Vector2(4,8))<4:
        target=WORLD_CENTER.lerp(pc+Vector2(20,-48),.55)
    if chase.on_stairs:
        target+=stair_feet(chase.player,chase.tread,chase.climbing_to>chase.level,stair_progress(false))-pc
    if chase.fleet.driver:
        target=pc+Chase.project(chase.facing*chase.fleet.speed*.28)-Vector2(0,18)
    target.y-=roads.elevation(self,chase.player,chase.fleet.elevated)
    if chase.phase==Chase.Phase.READY:target=WORLD_CENTER
    if not paused or fade>0:
        var distance:=maxf(455,chase.jobs.view) if chase.fleet.driver else float(chase.jobs.view)
        if chase.fleet.driver and chase.fleet.elevated:
            # Reveal the portals gradually while keeping the road ahead in view.
            var x:=chase.player.x
            var span:=smoothstep(Terrain.data.bridge.anchors[0]-24, Terrain.data.bridge.towers[0]-22, x)
            span*=1.0-smoothstep(Terrain.data.bridge.towers[1]+6,Terrain.data.deck[1],x)
            distance=lerpf(distance,636,span)
            target.y-=84*span
        scale_world=lerpf(scale_world,screen.y/distance,1-exp(-dt*5))
        camera=camera.lerp(target,1-exp(-dt*(9 if chase.fleet.driver else 6)))
        fade=move_toward(fade,0,dt*2.7)
    queue_redraw()

func world_pos(at: Vector2) -> Vector2:
    return (screen*.5-camera*scale_world).round()+(Chase.project(at)-Vector2(0,roads.elevation(self,at,at==chase.player and chase.fleet.elevated))).round()*scale_world

# Geometry and AI stay in world space. Hold only visible ground tiles,
# facades and the current interior in the scene's working set.
func picture(key:String) -> Texture2D:
    if not art.has(key):
        art[key]=load("res://art/"+key+".png")
        streaming[key]=true
    if streaming.has(key):requested[key]=true
    return art[key]

func draw_ground(view:Rect2) -> void:
    requested.clear()
    var visible_area:=view.grow(18)
    for cell in Terrain.data.ground:
        var area:=Rect2(cell[1],cell[2],cell[3],cell[4])
        if area.intersects(visible_area):draw_texture(picture(cell[0]),area.position)

func release_offscreen() -> void:
    for key in streaming.keys():
        if requested.has(key):continue
        art.erase(key)
        streaming.erase(key)
        released+=1

func decal(key: String,at: Vector2,alpha:=1.0) -> void:
    draw_texture_rect(picture(key),decal_bounds(key,at),false,Color(1,1,1,alpha))

func decal_bounds(key:String,at:Vector2) -> Rect2:
    var v:Array=chase.map.offsets[key]
    var dims:Array=chase.map.get("sizes",{}).get(key,[])
    var size:=Vector2(dims[0],dims[1]) if dims.size()==2 else picture(key).get_size()
    return Rect2(Chase.project(at).round()+Vector2(v[0],v[1]-roundf(roads.elevation(self,at))),size)

func stair_progress(enemy:bool,i:=0) -> float:
    if enemy:
        var e:=chase.enemies[i]
        return e.climbing/Chase.HUNTER_STAIR_TIME if e.climbing>0 else -1.0
    return 1-chase.climbing/Chase.STAIR_TIME if chase.on_stairs else -1.0

func stair_feet(p:Vector2,tread:Vector2,up:bool,t:float) -> Vector2:
    return Chase.project(p.lerp(tread+Vector2(-.89,0),t))+Vector2(0,(-24 if up else 15)*t)

func pose_index(enemy:bool) -> int:
    return (pursuer if enemy else survivor).pose(clock)

func actor(i:int) -> void:
    var enemy:=i>=0
    var e:=chase.enemies[i] if enemy else chase.lead
    var p:=e.pos if enemy else chase.player
    var xy:=Chase.project(p).round()
    if enemy and e.crossing_window>=0:
        var through:=clampf(1-e.vault_left/.55,0,1)
        var landing:=e.vault_to
        xy=Chase.project(p.lerp(landing,through)).round()-Vector2(0,roundf(14*sin(through*PI)))
    if not enemy and chase.vault_left>0:xy.y-=roundf(17*sin(chase.vault_left*PI/.36))
    var progress:=stair_progress(enemy,i)
    if progress>=0:
        var tread:=e.waypoint if enemy else chase.tread
        var up:=e.z<e.last_floor if enemy else chase.climbing_to>chase.level
        xy=stair_feet(p,tread,up,progress).round()
    xy.y-=roundf(roads.elevation(self,p,not enemy and chase.fleet.elevated))
    var texture:Texture2D=Walk
    var f:Array
    if enemy:
        var look:=posmod(i,Variants.COUNT)
        texture=variants.texture(look)
        if e.hp>0:
            f=variants.pose(look,motions[i].pose(clock))
        else:
            var side:=posmod(roundi(e.heading.angle()*16/TAU),16)
            f=variants.fall(look,side,clampi(int(e.fallen/.44*10),0,9))
    elif chase.strike>0:
        var side:=posmod(roundi(chase.attack_dir.angle()*16/TAU),16)
        var time:=clampf(1.0-chase.strike/chase.strike_span,0,1)
        if chase.attack_kind=="gun":
            f=motion.combat[(16+side)*10+mini(int(time*10),9)]
            texture=Combat
        else:
            var style:int=swings.styles.find(chase.attack_kind)
            f=swings.turns[chase.strike_move][(style*16+side)*16+roundi(time*15)]
            texture=melee_sheets[chase.strike_move]
    else:f=motion.frames[survivor.pose(clock)]
    var region:=Rect2(f[0],f[1],f[2],f[3])
    var foot:=Vector2(f[4],f[5])
    var world_offset:=(screen*.5-camera*scale_world).round()
    var outside:=chase.plan.at(p)<0
    var cast:=Vector2(.39,-.18) if outside else Vector2(.24,-.12)
    draw_set_transform_matrix(Transform2D(Vector2.RIGHT*scale_world,cast*scale_world,world_offset+xy*scale_world))
    draw_texture_rect_region(texture,Rect2(foot,region.size),region,Color("05101a69") if outside else Color("34191a46"))
    draw_set_transform(world_offset,0,Vector2.ONE*scale_world)
    draw_texture_rect(halo,Rect2(xy-Vector2(20,8),Vector2(40,16)),false,Color("00030cdf"))
    var tint:=Color.WHITE
    if enemy:
        if e.hp<=0:tint=Color("838d94")
        elif e.hurt>.18:tint=Color("ffb498")
    draw_texture_rect_region(texture,Rect2(xy+foot,region.size),region,tint)
    # Use the projected animation frame, including vaults and stair movement.
    if not enemy or e.hp>0:
        hint_obstacles.append(Rect2(world_offset+(xy+foot)*scale_world,region.size*scale_world).grow(5))
    if not enemy and chase.attack_kind=="gun" and chase.strike>.18:
        var muzzle:=xy+Chase.project(chase.attack_dir*.96)-Vector2(0,37)
        draw_texture_rect(halo,Rect2(muzzle-Vector2.ONE*23,Vector2.ONE*46),false,Color("ffd883ae"))
        draw_line(muzzle,muzzle+Chase.project(chase.attack_dir*.57),PAPER,2)

# A row is the same stable door index used by collisions, line of sight and saves.
# Full elevations face the camera. The far side uses a knee-high cutaway.
func door_region(index:int,cut:bool) -> Rect2:
    var state:=2 if chase.broken[index] else (0 if chase.opened[index] else 1)
    var col:=state+(3 if cut else 0)
    var data:Dictionary=chase.map.door_atlas
    var size:=Vector2(data.cell[0],data.cell[1])
    return Rect2(Vector2(col,index)*size,size)

func draw_door(index:int,cut:bool) -> void:
    var src:=door_region(index,cut)
    var anchor:Array=chase.map.door_atlas.pivot
    var foot:=Chase.project(chase.plan.doors[index]).round()
    draw_texture_rect_region(Doors,Rect2(foot-Vector2(anchor[0],anchor[1]),src.size),src)
    if not chase.trial and not chase.broken[index] and chase.homes.reinforced.has(index):
        if cut or chase.opened[index]:
            for side in [-18,18]:
                draw_rect(Rect2(foot+Vector2(side-2,side*.5-9),Vector2(4,5)),Color("ffda84"))
        else:
            for h in [13,32]:
                var u:=foot-Vector2(19,h+10)
                draw_line(u,u+Vector2(38,19),Color("452d25"),6)
                draw_line(u,u+Vector2(38,19),Color("b4814d"),4)
                for j in [3,34]:draw_rect(Rect2(u+Vector2(j,j*.5-1),Vector2(2,2)),Color("f3d6a0"))

func glass_state(lot:int,inside:bool) -> void:
    if chase.trial:return
    var foot:=Chase.project(chase.plan.windows[lot]).round()
    if inside:
        for side in [-1,1]:
            var q:=foot+Vector2(17*side,-8*side)
            draw_line(q,q-Vector2(0,11),Color("427965"),3)
            draw_line(q-Vector2(1,11),q+Vector2(2,-11),MINT,2)
    if chase.homes.window_broken.has(lot):
        var offset:=5 if inside else 14
        for i in 6:
            var x:=i*5-14
            var pos:=foot+Vector2(x,-x*.5-offset)
            draw_line(pos,pos+Vector2(2,-3-i%3),Color("b7e5da"),2)
            if not inside:
                draw_line(pos+Vector2(0,-3),pos+Vector2(0,-17),Color("162532"),5)
    elif chase.homes.window_strong.has(lot):
        for h in ([6] if inside else [16,29]):
            var u:=foot+Vector2(-18,9-h)
            draw_line(u,u+Vector2(36,-18),Color("503821"),6)
            draw_line(u,u+Vector2(36,-18),Color("d79a5a"),4)
            for j in [3,31]:draw_rect(Rect2(u+Vector2(j,-j*.5-1),Vector2(2,2)),Color("ffdf9c"))

func cut_wall(a:Vector2,b:Vector2,side:bool) -> void:
    var u:=Chase.project(a).round()
    var v:=Chase.project(b).round()
    var top:=Vector2(0,-10)
    draw_colored_polygon(PackedVector2Array([u,v,v+top,u+top]),Color("494349") if side else Color("70564b"))
    draw_line(u+top,v+top,Color("b39a76"),2)
    draw_line(u,v,Color("322d33"),2)

func exterior(index:int,key:String,cut:bool) -> void:
    var r:=chase.plan.lots[index]
    if not cut:
        decal(key,r.position)
        draw_door(index*2,false)
        glass_state(index,false)
        return
    # A building between the camera and the alley is cut down to its
    # footprint. Split the wall at the real jambs, including when broken.
    var rear:=index*2+1
    var back:=chase.plan.doors[rear]
    var edge:=Vector2(chase.plan.half,0)
    var left:=Vector2(r.position.x,r.end.y)
    var right:=Vector2(r.end.x,r.position.y)
    decal("shadow_"+chase.map.addresses[index].id,r.position)
    cut_wall(r.position,left,true)
    cut_wall(r.position,back-edge,false)
    cut_wall(back+edge,right,false)
    draw_door(rear,true)
    cut_wall(right,r.end,true)
    var front:=chase.plan.doors[rear-1]
    cut_wall(left,front-edge,false)
    cut_wall(front+edge,r.end,false)
    draw_door(rear-1,true)
    glass_state(index,true)

func draw_scene() -> void:
    hint_obstacles.clear()
    var plan:=chase.plan
    var lot:=plan.at(chase.player)
    var inside:=lot>=0
    var z:=chase.level
    var feet:=Chase.project(chase.player)
    feet.y-=roads.elevation(self,chase.player,chase.fleet.elevated)
    var body:=Rect2(feet-Vector2(12,52),Vector2(24,52))
    if chase.fleet.driver:body=Rect2(feet-Vector2(51,58),Vector2(102,72))
    var view:=Rect2(camera-screen*.5/scale_world,screen/scale_world)
    draw_set_transform((screen*.5-camera*scale_world).round(),0,Vector2.ONE*scale_world)
    draw_ground(view)
    if plan.road.has_area():
        for i in ceili(plan.road.size.y):
            var a:=Chase.project(plan.road.position+Vector2(.4,i))
            draw_line(a+Vector2(0,-5),a+Vector2(-24,7),Color("402d25"),9)
            for j in 4:draw_line(a+Vector2(-6*j,-9+j*3),a+Vector2(-6*j-5,-1+j*3),Color("e7b05f") if j%2==0 else Color("292f2e"),5)
    var stack:Array=[]
    var interior:Array=[]
    roads.add_scenery(self,stack,view,body)
    for i in plan.lots.size():
        if i==lot:continue
        var r:=plan.lots[i]
        if i>=Terrain.ORIGINAL:
            var data:Dictionary=plan.data.addresses[i]
            var center:=r.get_center()
            var ext:Array=data.ext
            var bounds:=Rect2(Chase.project(center)+Vector2(ext[0],ext[1]),Vector2(ext[2],ext[3]))
            if not view.intersects(bounds):continue
            var obscures:=bounds.intersects(body) and Chase.project(center).y>feet.y
            stack.append([center.x+center.y,"@house",i,obscures])
            continue
        var key:String="house" if i==0 else "ext_"+chase.map.addresses[i].id
        var bounds:=decal_bounds(key,r.position)
        if not bounds.intersects(view):continue
        var obscures:=bounds.intersects(body.grow(12)) and (chase.player.x<r.position.x or chase.player.y<r.position.y)
        var center:=r.get_center()
        # The facade and its door are one draw operation. Nothing can be
        # inserted between them by a depth sort near a shop corner.
        stack.append([center.x+center.y,key,i,obscures])
    for prop in plan.props:
        if prop[0]>=0 and (prop[0]!=lot or prop[1]!=z):continue
        var r:Rect2=prop[3]
        var center:=r.get_center()
        var at:=r.position
        var key:String=prop[2]
        var bounds:=decal_bounds(key,at)
        if not view.intersects(bounds):continue
        var opacity:=.41 if body.intersects(bounds) and Chase.project(center).y>feet.y else 1.0
        var group:=stack if prop[0]==-1 else interior
        group.append([center.x+center.y,key,at,opacity])
    for i in range(-1,chase.enemies.size()):
        if i<0 and (chase.fleet.driver or chase.fleet.elevated):continue
        var p:=chase.player
        var where:=lot
        if i>=0:
            var e:=chase.enemies[i]
            if e.z!=z:continue
            p=e.pos
            if not view.grow(105).has_point(Chase.project(p)-Vector2(0,roads.elevation(self,p))):continue
            where=plan.at(p)
            if where!=lot:
                if where>=0 or not plan.clear(chase.player,p,z,chase.opened,true):continue

        var group:=interior if where>=0 else stack
        var depth:=p.x+p.y
        if where==-1:
            # A character near either visible face must stand in front of the wall.
            for r in plan.lots:
                if r.grow(1.7).has_point(p) and (p.x>=r.end.x or p.y>=r.end.y):
                    var c:=r.get_center()
                    depth=maxf(depth,c.x+c.y+.08)
        group.append([depth,"",i,1.0])
    draw_stack(stack,body)
    roads.bridge(self,view,body)
    if lot>=Terrain.ORIGINAL:
        draw_rect(view.grow(3),Color(.014,.03,.06,.63))
        roads.block_texture(self,lot,true)
        draw_stack(interior)
    elif inside:
        draw_rect(view.grow(3),Color(.014,.03,.06,.77 if z>0 else .53))
        var r:=plan.lots[lot]
        var key:String="inside"+str(z) if lot==0 else "room_"+chase.map.addresses[lot].id+str(z)
        decal(key,r.position)
        if z==0:
            glass_state(lot,true)
            draw_door(lot*2+1,false)
            if chase.opened[lot*2]:draw_door(lot*2,true)
        draw_stack(interior)
        if lot==0:decal("upstairs" if z>0 else "sill",r.position,.53 if chase.player.x>7 or chase.player.y>5 else 1.0)
        if z==0 and not chase.opened[lot*2]:draw_door(lot*2,true)
    if not chase.trial:
        for key in chase.pack.containers:
            var spot:Array=chase.pack.containers[key]
            if spot[3]!=lot or spot[1]!=z or spot[2].is_empty():continue
            var loc:Vector2=Chase.project(spot[0].get_center())-Vector2(0,roads.elevation(self,spot[0].get_center()))
            if key.begins_with("drop/"):
                draw_rect(Rect2(loc-Vector2(6,7),Vector2(12,7)),Color("614632"))
                draw_rect(Rect2(loc-Vector2(5,7),Vector2(10,3)),GOLD)
            elif key.begins_with("pocket/"):
                if feet.distance_to(loc)<160 and chase.enemies[key.get_slice("/",1).to_int()].fallen>=.44:
                    draw_line(loc+Vector2(-2,-8),loc+Vector2(2,-8),GOLD)
                    draw_line(loc+Vector2(0,-10),loc+Vector2(0,-6),PAPER)
            elif feet.distance_to(loc)<197:
                loc.y-=23
                draw_texture_rect(halo,Rect2(loc-Vector2.ONE*8,Vector2.ONE*16),false,Color("ffd27799"))
                draw_line(loc-Vector2(0,3),loc+Vector2(0,3),GOLD)
                draw_line(loc-Vector2(3,0),loc+Vector2(3,0),PAPER)
    if not inside:
        for p in [Vector2(-1.1,7.95),Vector2(9.85,-1.24)]:
            draw_texture_rect(halo,Rect2(Chase.project(p)-Vector2(36,109),Vector2(72,72)),false,Color("ffdb763f"))
        if chase.player.y>=0 and chase.player.x>=0:
            for x in [2.05,4.85,7.4]:
                draw_texture_rect(halo,Rect2(Chase.project(Vector2(x,6.5))-Vector2(23,68),Vector2(46,46)),false,Color(1,.33,.03,.17+sin(clock*2.5)*.03))
    if z==0 and chase.crossed and chase.trial:
        var goal:=Chase.project(Chase.EXIT)
        draw_texture_rect(halo,Rect2(goal-Vector2(52,24),Vector2(104,48)),false,Color("42ffd485"))
        for j in range(3):
            var point:=goal+Vector2(j*8-10,0)
            draw_polyline(PackedVector2Array([point+Vector2(-5,-4),point,point+Vector2(-5,4)]),MINT,2)
    release_offscreen()
    draw_set_transform(Vector2.ZERO)
    if not chase.trial:
        var hour:=chase.homes.hours
        var daylight:=minf(smoothstep(4.75,7,hour),1-smoothstep(16,20,hour))
        var tint:=Color("080f37").lerp(Color("ffc678"),daylight)
        tint.a=lerpf(.26 if not inside else .18,.055,daylight)
        draw_rect(Rect2(Vector2.ZERO,screen),tint)
    if not inside:
        for i in 112:
            var pt:=Vector2(fposmod(i*147.4-clock*134,screen.x),fposmod(i*i*11.14+clock*(413+i%6*60),screen.y))
            draw_line(pt,pt+Vector2(-2,8+i%9),Color(.76,.91,1,.11),1.2)
    draw_texture_rect(fog,Rect2(Vector2.ZERO,screen),false)
    var warning:=chase.wounded*2
    for e in chase.enemies:warning=maxf(warning,e.contact*.52)
    if warning>0:draw_rect(Rect2(Vector2.ZERO,screen),Color(1,.08,.03,warning*.24))

func draw_tree(key:String,at:Vector2,body:Rect2,in_front:bool) -> void:
    var bounds:=decal_bounds(key,at)
    var fade:=36.0 if in_front and not chase.fleet.elevated else 0.0
    roads.draw_occluder(self,picture(key),bounds,body,fade)
    # One occasional leaf in the rain. Spawn on the outer foliage, in world
    # coordinates, so panning, unloading and pausing cannot reset its path.
    var leaf:Array=Terrain.data.foliage[key]
    if leaf.is_empty():return
    var phase:=fposmod(at.x*2.71+at.y*6.37,13.0)
    var t:=fposmod(clock+phase,9.+phase*.35)/2.7
    if t>=1.:return
    var p:=bounds.position+Vector2(leaf[0],leaf[1])
    p.x+=t*(-36+13*sin(11*t+phase))
    p.y+=t*(bounds.end.y-p.y-3)+3*sin(18*t)*t
    if in_front and body.grow(3).has_point(p):return
    var color:=Color(leaf[2])
    color.a=.75*smoothstep(0.,.14,t)*(1.-smoothstep(.77,1.,t))
    var axis:=Vector2(1.9,0).rotated(.8*sin(12*t+phase))
    draw_line(p-axis,p+axis,color,1.5)

func draw_stack(entries:Array,body:=Rect2()) -> void:
    entries.sort_custom(func(a,b):return a[0]<b[0])
    for e in entries:
        if e[1]=="":actor(e[2])
        elif e[1]=="@car":roads.vehicle(self,e[2])
        elif e[1]=="@pier":roads.pillar(self,e[2])
        elif e[1]=="@house":roads.block_texture(self,e[2],false,e[3])
        elif e[2] is int:exterior(e[2],e[1],e[3])
        elif Terrain.data.foliage.has(e[1]):
            draw_tree(e[1],e[2],body,e[0]>chase.player.x+chase.player.y)
        else:decal(e[1],e[2],e[3])

func panel(r: Rect2,fill: Color,border:=Color.TRANSPARENT,radius:=15) -> void:
    var style:=StyleBoxFlat.new()
    style.bg_color=fill
    style.set_corner_radius_all(radius)
    style.set_border_width_all(1)
    style.border_color=border
    draw_style_box(style,r)

func label(at: Vector2,s: String,size: int,col:=PAPER,center:=false,shadow:=false) -> void:
    var p:=at+Vector2(0,size*.37)
    if center: p.x-=typeface.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
    if shadow:
        draw_string_outline(typeface,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color("10151ef0"))
    draw_string(typeface,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func circle_button(p: Vector2,r: float,col: Color,bg: Color) -> void:
    draw_circle(p,r+3,Color("0a162861"),true,-1,true)
    draw_circle(p,r,bg,true,-1,true)
    draw_circle(p,r,col,false,2,true)

# All world labels share screen space. First reserve the interaction, then
# place secondary directions. Keep the arrow inside the reserved rectangle.
func place_hint(preferred:Vector2, size:Vector2) -> Rect2:
    var half:=size*.5
    var origin:=preferred.clamp(inset+half+Vector2(6,82),screen-inset-half-Vector2(6,12))
    var step:=size+Vector2(10,8)
    for offset in [Vector2.ZERO,Vector2.UP,Vector2.LEFT,Vector2.RIGHT,
            Vector2(-1,-1),Vector2(1,-1),Vector2(0,-2),Vector2.DOWN,
            Vector2(-1,1),Vector2(1,1),Vector2(-2,0),Vector2(2,0)]:
        var box:=Rect2((origin+step*offset-half).round(),size)
        if box.position.y<inset.y+80 or box.end.y>screen.y-inset.y-6:continue
        if box.position.x<inset.x+4 or box.end.x>screen.x-inset.x-4:continue
        var clear:=true
        for occupied in hint_obstacles:
            if box.intersects(occupied):
                clear=false
                break
        if clear:
            hint_obstacles.append(box.grow(6))
            return box
    return Rect2()

func mark(where: Vector2,txt: String,col: Color,offset:=Vector2(0,-56)) -> void:
    var anchor:=world_pos(where)
    var w:=typeface.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+30
    var area:=place_hint(anchor+offset-Vector2(0,14),Vector2(w,54))
    if not area.has_area():return
    var box:=Rect2(area.position,Vector2(w,33))
    panel(box,Color("0d1a22ea"),Color(col,.65),9)
    label(box.get_center(),txt,19,col,true)
    var tip:=Vector2(clampf(anchor.x,box.position.x+12,box.end.x-12),box.end.y+14+2*sin(clock*3))
    draw_polyline(PackedVector2Array([tip-Vector2(9,7),tip,tip+Vector2(9,-7)]),col,4,true)

func attack_button() -> Vector2:
    return use_button()+Vector2(-48,-147)

func push_button() -> Vector2:
    return use_button()+Vector2(-178,-99)

func bag_button() -> Vector2:
    return audio_button()-Vector2(108,0)

func map_button() -> Vector2:
    return bag_button()-Vector2(124,0)

func home_button() -> Vector2:
    return map_button()-Vector2(123,0)

func guide_button() -> Vector2:
    return inset+Vector2(146,132)

func home_action(key:String) -> Vector2:
    var points:={"claim":Vector2(-208,-24),"sleep":Vector2(0,-24),"fortify":Vector2(208,-24),
        "move":Vector2(-155,88),"storage":Vector2(155,88),"close":Vector2(294,-186)}
    return screen*.5+points[key]

func mode_button() -> Rect2:
    return Rect2(screen*.5+Vector2(-158,190),Vector2(316,61))

func reset_actors() -> void:
    survivor=ActorMotion.new(motion,false,chase.facing)
    motions.clear()
    for e in chase.enemies:motions.append(ActorMotion.new(motion,true,e.heading))
    pursuer=motions[0]

func switch_mode() -> void:
    chase.save_game()
    chase.trial=not chase.trial
    retry(false)
    if not chase.trial and chase.resume_game():
        reset_actors()
        layout()
        camera=Chase.project(chase.player)

func toggle_guide() -> void:
    chase.guide.enabled=not chase.guide.enabled
    chase.save_game()

func open_panel(show_map:bool) -> void:
    refuge.section=""
    stop_input()
    inventory=not inventory
    mapping=show_map
    if inventory and mapping:focus_map(-1)
    else:map_page=null
    selected=0
    update_audio()

func slot(i:int) -> Rect2:
    return Rect2(screen*.5+Vector2(-293+(i%4)*149,-109+floori(i/4.0)*100),Vector2(137,89))

func manage(p:Vector2) -> void:
    var mid:=screen*.5
    var pack:=chase.pack
    if mapping:
        inspect_map(p)
        return
    if not Rect2(mid-Vector2(325,229),Vector2(650,458)).has_point(p) or p.distance_to(mid+Vector2(275,-176))<44:
        open_panel(false)
        return
    for i in pack.bag.size():
        if slot(i).has_point(p):
            selected=i
            return
    if selected>=pack.bag.size():return
    var uid:String=pack.bag[selected]
    if Rect2(mid+Vector2(78,126),Vector2(216,73)).has_point(p):
        if pack.kind(uid) in ["wire","parts","cloth"]:
            manual.show(self)
            return
        if pack.kind(uid)=="lure":
            if not chase.jobs.deploy(chase,uid):
                chase.notify_player("响罐还在响" if chase.jobs.ringing>0 else "前方有遮挡，转身再投")
        else:chase.notify_player(pack.use(uid))
    elif Rect2(mid+Vector2(-83,126),Vector2(140,73)).has_point(p):
        chase.pack.drop(uid,chase)
        chase.notify_player("物品已放在脚边")
    else:return
    chase.save_game()
    open_panel(false)

var focus_zone:=-1
var destination:=-1
var itinerary:=preload("res://itinerary.gd").new()
const RAMPS:=[Vector2(-156,76),Vector2(156,76)]
const GATES:=["西引桥","东引桥"]
var map_page:Texture2D
var map_camera:=Vector2.ZERO
var map_factor:=1.0
var map_finger:=-1
var map_start:=Vector2.ZERO
var map_held:=Vector2.ZERO
var map_moved:=false
const MAP_ZONES:=[Vector2(-36,4),Vector2(5,5),Vector2(46,4),Vector2(-138,-94),Vector2(-111,159),Vector2(136,45)]
const ZONE_NAMES:=["全图","老里分","江汉路","江汉关","西北湖","汉阳","武昌"]

func map_box() -> Rect2:
    return Rect2(Vector2(0,inset.y+58),Vector2(screen.x,screen.y-2*inset.y-110))

func map_base() -> float:
    return minf((screen.x-2*inset.x-88)/20800.0,(map_box().size.y-7)/10390.0)

func map_anchor(where:Vector2,deck:=false) -> Vector2:
    return Chase.project(where)-Vector2(0,roads.elevation(self,where,deck))

func map_pos(point:Vector2,deck:=false) -> Vector2:
    return map_box().get_center()+(map_anchor(point,deck)-map_camera)*map_factor

func focus_map(index:int) -> void:
    focus_zone=index
    if index<0:
        map_camera=Chase.project(chase.plan.block.get_center())
        map_factor=map_base()
    elif index<3:
        # Fit the neighbourhood's actual projected doors and house labels.
        # Keep room for the iPhone safe area and the zoom buttons on the right.
        var extent:=Rect2(map_anchor(MAP_ZONES[index]),Vector2.ZERO)
        for i in Terrain.ORIGINAL:
            var centre:=chase.plan.lots[i].get_center()
            if Chase.Trail.zone(centre)!=index:continue
            extent=extent.expand(map_anchor(centre)-Vector2(0,84))
            extent=extent.expand(map_anchor(chase.plan.doors[i*2]))
            extent=extent.expand(map_anchor(chase.plan.doors[i*2+1]))
        map_camera=extent.get_center()
        var available:=map_box().size-Vector2(2*inset.x+272,54)
        map_factor=minf(available.x/maxf(1,extent.size.x),available.y/maxf(1520,extent.size.y))
    else:
        map_camera=map_anchor(MAP_ZONES[index])
        map_factor=map_base()*2.35

func zone_button(index:int) -> Rect2:
    var width:=minf(111,(screen.x-inset.x*2-273)/7)
    return Rect2(screen.x*.5-3.5*width+(index+1)*width,inset.y,width-6,49)

func map_tool(i:int) -> Rect2:
    return Rect2(screen.x-inset.x-68,map_box().get_center().y-104+72*i,64,62)

func inspect_map(p:Vector2) -> void:
    for i in range(-1,6):
        if zone_button(i).has_point(p):
            focus_map(i)
            return
    for i in 3:
        if not map_tool(i).has_point(p):continue
        focus_zone=-2
        if i==2:
            map_camera=map_anchor(chase.player,chase.fleet.elevated)
            map_factor=.32
        else:
            map_factor=clampf(map_factor*(1.68 if i==0 else 1/1.68),map_base(),.64)
            if map_factor<=map_base()+.0001:focus_map(-1)
        return
    if not map_box().has_point(p):
        if p.x>screen.x-inset.x-122 and p.y<map_box().position.y:open_panel(false)
        return
    var nearest:=-1
    var distance:=clampf(158*map_factor,15,49)
    for i in chase.plan.lots.size():
        var pt:=map_pos(chase.plan.lots[i].get_center())
        var d:=minf(pt.distance_to(p),(pt-Vector2(0,map_factor*84)).distance_to(p)+1)
        if d<distance:
            distance=d
            nearest=i
    if distance>4:
        for i in 2:
            var ramp_at:=map_pos(RAMPS[i])
            var text_at:=ramp_at+(Vector2(24,15) if i==1 else Vector2(0,-14))
            if p.distance_to(ramp_at)<14 or (map_factor<.39 and p.distance_to(text_at)<21):
                choose_waypoint(RAMPS[i],GATES[i])
                return
        var last:=chase.fleet.last_parked
        if last>=0:
            var v=chase.fleet.vehicles[last]
            if v!=chase.fleet.driver and p.distance_to(map_pos(v.pos,v.deck))<24:
                choose_waypoint(v.pos,v.name,v.deck)
                return
    if nearest<0:return
    itinerary.clear()
    chase.jobs.tracking=false
    pinned=""
    destination=-1 if destination==nearest else nearest
    chase.notify_player("已取消标记" if destination<0 else "已标记 · "+str(chase.map.addresses[destination].name),2.2)
    open_panel(false)

func choose_waypoint(where:Vector2,title:String,deck:=false) -> void:
    destination=-1
    chase.jobs.tracking=false
    pinned=""
    itinerary.choose(where,title,deck)
    chase.notify_player("已标记 · "+title if itinerary.stop.is_finite() else "已取消标记",2.2)
    open_panel(false)

func draw_map() -> void:
    var box:=map_box()
    draw_rect(Rect2(Vector2.ZERO,screen),Color("101d23"))
    draw_rect(box,Color("14272f"))
    var graphic:="res://art/panorama.png" if map_factor<.06 else "res://art/metromap.png"
    if map_page==null or map_page.resource_path!=graphic:map_page=load(graphic)
    var origin:=box.get_center()-(Vector2(12288,6336)+map_camera)*map_factor
    var extent:=Vector2(22528,12288)*map_factor
    var clip_area:=box.intersection(Rect2(origin,extent))
    if clip_area.has_area():
        var uv:=map_page.get_size()/extent
        draw_texture_rect_region(map_page,clip_area,Rect2((clip_area.position-origin)*uv,clip_area.size*uv))
    var detail:=map_factor>.16
    if detail:
        for v in chase.fleet.vehicles:
            var at:=map_pos(v.pos,v.deck)
            if not box.grow(-18).has_point(at):continue
            var f:=roads.frame(v,false)
            var sprite:=picture("fleet"+str(int(roads.Fleet.catalog.models[v.kind].sheet)))
            var size:=Vector2(f[2],f[3])
            draw_texture_rect_region(sprite,Rect2(at+Vector2(f[4],f[5])*map_factor,size*map_factor),Rect2(Vector2(f[0],f[1]),size))
    else:
        for entry in [[-145,-92,"西 北 湖"],[-181,164,"龟山"],[-65,182,"月湖"],[132,156,"蛇山"],[169,-2,"东湖"],[88,-36,"长 江"],[-144,112,"汉 水"],[-25,-4,"汉 口"],[125,20,"武 昌"],[-112,151,"汉 阳"],[-180,2,"硚口"],[-24,76,"长江悬索桥"]]:
            var dot:=map_pos(Vector2(entry[0],entry[1]))
            if box.grow(-17).has_point(dot):label(dot,entry[2],17,PAPER,true,true)
    if map_factor<.39:
        for i in 2:
            var loc:=map_pos(RAMPS[i])
            if not box.grow(-22).has_point(loc):continue
            draw_circle(loc,5,DARK)
            draw_circle(loc,3,MINT)
            label(loc+Vector2(24,15) if i==1 else loc-Vector2(0,14),GATES[i],16,MINT,true,true)
    if chase.fleet.last_parked>=0:
        var parked=chase.fleet.vehicles[chase.fleet.last_parked]
        var pos:=map_pos(parked.pos,parked.deck)
        if parked!=chase.fleet.driver and box.grow(-14).has_point(pos):
            panel(Rect2(pos-Vector2(13,14),Vector2(26,28)),Color("1d5374"),PAPER,6)
            label(pos,"P",20,PAPER,true)
    var here:=map_pos(chase.player,chase.fleet.elevated)
    var tip:="拖动查看街区    点建筑标记方向"
    if destination>=0 or itinerary.stop.is_finite():
        var goal:=chase.plan.doors[destination*2] if destination>=0 else itinerary.stop
        var text:String=chase.map.addresses[destination].name if destination>=0 else itinerary.goal_name
        itinerary.survey(self,goal,destination<0 and itinerary.stop_on_deck)
        tip="前往  ·  "+(chase.jobs.place(chase,pinned) if pinned!="" else text)+"   约 %d 米"%roundi(itinerary.distance)
    var occupied:Array[Rect2]=[]
    for i in chase.plan.lots.size():
        var at:=map_pos(chase.plan.lots[i].get_center())
        if not box.grow(-14).has_point(at) or (at.x>screen.x-inset.x-115 and absf(at.y-box.get_center().y)<142):continue
        if chase.homes.claimed.has(i):house_pin(at,MINT if chase.homes.status(chase,i)=="安全" else RED)
        if not detail:continue
        var caption:String=chase.map.addresses[i].name
        var pos:=at-Vector2(0,82*map_factor)
        var size:=Vector2(16*caption.length()+8,22)
        var tag:=Rect2(pos-size*.5,size)
        var can_show:=box.encloses(tag)
        for other in occupied:
            if other.intersects(tag):can_show=false
        if can_show:
            label(pos,caption,16,GOLD if i==destination else PAPER,true,true)
            occupied.append(tag)
        if map_factor>.29:
            for j in [i*2,i*2+1]:draw_circle(map_pos(chase.plan.doors[j]),2.3,MINT)
    var key:=chase.homes.last_bag
    if key!="" and chase.pack.containers.has(key):
        var bag:Array=chase.pack.containers[key]
        if not bag[2].is_empty():
            var pt:=map_pos(bag[0].get_center())
            if box.has_point(pt):label(pt,"背包",18,GOLD,true,true)
            tip="遗落背包  ·  "+str(chase.map.addresses[bag[3]].name if bag[3]>=0 else Terrain.district(bag[0].get_center()))+"  %d 楼"%(bag[1]+1)
    if box.has_point(here):
        draw_circle(here,9,DARK)
        draw_circle(here,6,GOLD)
        draw_arc(here,12,0,TAU,28,GOLD,1.8,true)
    draw_rect(Rect2(0,0,screen.x,box.position.y),DARK)
    draw_rect(Rect2(0,box.end.y,screen.x,screen.y-box.end.y),DARK)
    label(inset+Vector2(10,24),"江城舆图",23,GOLD)
    for i in range(-1,6):
        var b:=zone_button(i)
        panel(b,GOLD if i==focus_zone else Color("1d353c"),Color("465a5a"),10)
        label(b.get_center(),ZONE_NAMES[i+1],19,DARK if i==focus_zone else PAPER,true)
    label(Vector2(screen.x-inset.x-46,inset.y+24),"返回",21,PAPER,true)
    for i in 3:
        var b:=map_tool(i)
        panel(b,Color("10212bed"),Color("657878"),13)
        label(b.get_center(),["+","−","定位"][i],30 if i<2 else 18,PAPER,true)
    var foot:=Vector2(inset.x+12,box.end.y+26)
    label(foot,tip,18,GOLD)
    foot.x=screen.x-inset.x-356
    house_pin(foot,MINT)
    label(foot+Vector2(18,0),"安全屋",17,MINT)
    house_pin(foot+Vector2(108,0),RED)
    label(foot+Vector2(126,0),"受威胁",17,RED)
    label(foot+Vector2(242,0),"缩放  %.1f×"%(map_factor/map_base()),17,PAPER)

func house_pin(pt:Vector2,color:Color) -> void:
    draw_circle(pt,12,DARK)
    draw_polyline(PackedVector2Array([pt+Vector2(-8,1),pt+Vector2(0,-6),pt+Vector2(8,1)]),color,3,true)
    draw_rect(Rect2(pt-Vector2(5,1),Vector2(10,7)),color)
    draw_rect(Rect2(pt+Vector2(-1,2),Vector2(3,4)),DARK)

func draw_bag() -> void:
    var mid:=screen*.5
    var pack:=chase.pack
    panel(Rect2(mid-Vector2(325,229),Vector2(650,458)),Color("10212bf8"),Color("6a7f80"),22)
    label(mid+Vector2(-291,-171),"随身背包    %d / 8"%pack.bag.size(),28,GOLD)
    label(mid+Vector2(274,-176),"×",37,PAPER,true)
    for i in 8:
        var r:=slot(i)
        var active:=i==selected and i<pack.bag.size()
        panel(r,Color("3e3a31") if active else Color("192f39"),GOLD if active else Color("47606a"),10)
        if i>=pack.bag.size():
            label(r.get_center(),"·",27,Color("57717e"),true)
            continue
        var uid:String=pack.bag[i]
        var k:=pack.kind(uid)
        label(r.get_center()-Vector2(0,10),pack.NAMES[k],22,GOLD if active else PAPER,true)
        var hint:="已装备" if pack.weapon==uid else ("近战" if k in pack.DAMAGE else "使用")
        if k=="ammo":hint=str(pack.items[uid][1])+" 发"
        if k=="gun":hint=("已装备 " if pack.weapon==uid else "")+str(pack.ammo())+" 发"
        if k in pack.FOOD:hint="饱腹 +"+str(pack.FOOD[k])
        if k=="med":hint="生命 +40"
        if k=="bandage":hint="生命 +25"
        if k in ["wire","parts","cloth"]:hint="制作材料"
        if k=="lure":hint="向前投掷"
        label(r.get_center()+Vector2(0,19),hint,16,MINT,true)
    if pack.bag.is_empty():
        label(mid+Vector2(0,159),"靠近闪光的货架或木箱，点拾取",21,MINT,true)
        return
    var chosen:String=pack.bag[selected]
    label(mid+Vector2(-288,162),"手枪弹药  %d"%pack.ammo(),19,PAPER)
    panel(Rect2(mid+Vector2(-83,126),Vector2(140,73)),DARK,Color("697e86"))
    label(mid+Vector2(-13,162),"丢弃",22,PAPER,true)
    panel(Rect2(mid+Vector2(78,126),Vector2(216,73)),GOLD)
    var equip:=pack.kind(chosen) in pack.DAMAGE or pack.kind(chosen)=="gun"
    var verb:="使用"
    if equip:verb="收起" if chosen==pack.weapon else "装备"
    if pack.kind(chosen) in ["wire","parts","cloth"]:verb="制作"
    if pack.kind(chosen)=="lure":verb="向前投掷"
    label(mid+Vector2(186,162),verb,23,DARK,true)

func hints() -> void:
    if chase.on_stairs:return
    var plan:=chase.plan
    var lot:=plan.at(chase.player)
    var stick_at:=stick_origin if stick_id!=-1 else pad()
    hint_obstacles.append(Rect2(stick_at-Vector2(95,95),Vector2(190,190)))
    hint_obstacles.append(Rect2(inset,Vector2(298,265 if not chase.trial else 91)))
    for button in [use_button()] if chase.trial else [use_button(),push_button(),attack_button(),hush_button()]:
        hint_obstacles.append(Rect2(button-Vector2(75,75),Vector2(150,150)))
    if not chase.trial and not chase.fleet.driver and not chase.fleet.elevated:manual.scene(self,lot)
    var nearby:=chase.action()
    if nearby in ["骑车","上车"]:
        var car:=chase.fleet.nearby(chase)
        if car:mark(car.pos,car.name,GOLD,Vector2(0,-87))
    if nearby in ["拾取","搜身"]:
        var key:=chase.pack.nearby(chase)
        var spot:Array=chase.pack.containers[key]
        var uid:String=spot[2][0]
        var item:String=chase.pack.NAMES[chase.pack.kind(uid)]
        mark(spot[0].get_center(),("搜身 · " if key.begins_with("pocket/") else "")+item,MINT,Vector2(0,-67))
    if lot>=0:
        for run in plan.flights(lot,chase.level):
            var goal:=run+2 if run==chase.level else run+1
            var pos:=plan.stair(lot,run)
            var marker:=world_pos(pos)+Vector2(-69,-82 if run==chase.level else -51)
            if plan.flights(lot,chase.level).size()==2:
                marker.x+=50 if run%2==0 else -39
            var text:=("上 " if run==chase.level else "下 ")+str(goal)+" 楼"
            var box:=place_hint(marker,Vector2(78,34))
            if not box.has_area():continue
            panel(box,GLASS,Color("d8ab60aa"),8)
            label(box.get_center(),text,18,GOLD,true)
        if chase.level==0 and lot!=0 and chase.homes.window_near(chase)==lot:
            mark(plan.windows[lot],"翻窗",MINT,Vector2(36,-56))
        if chase.level==0 and lot==0:
            mark(Chase.DOORS[1],"后门" if chase.opened[1] else "开后门",MINT,Vector2(0,-106))
            mark(Chase.WINDOW,"翻窗",MINT,Vector2(50,-50))
    elif chase.trial and chase.crossed:mark(Chase.EXIT,"巷口",MINT)
    elif not chase.fleet.driver and chase.player.distance_to(Chase.DOORS[0])<4.8 and not chase.crossed:
        var point:=world_pos(Chase.DOORS[0]+Vector2(0,.28))+Vector2(0,3*sin(clock*4))
        for j in 2:
            var tip:=point+Vector2(-13,7)*j
            draw_polyline(PackedVector2Array([tip+Vector2(-17,-3),tip,tip+Vector2(-4,12)]),GOLD,4,true)
    if itinerary.stop.is_finite() and chase.player.distance_to(itinerary.stop)<2.75 and itinerary.stop_on_deck==chase.fleet.elevated:
        itinerary.clear()
    if not chase.trial and ((destination>=0 and destination!=lot) or itinerary.stop.is_finite()):
        var target:=plan.doors[destination*2] if destination>=0 else itinerary.stop
        if chase.fleet.driver:
            itinerary.route(chase.player,chase.fleet.elevated,target,destination<0 and itinerary.stop_on_deck)
            target=itinerary.turn
        var direction:=Chase.project(target-chase.player).normalized()
        var pos:=screen*.5+direction*Vector2(338,154)
        var tip:=pos+direction*22
        var name_:String=chase.map.addresses[destination].name if destination>=0 else itinerary.goal_name
        if pinned!="":name_=chase.jobs.place(chase,pinned)
        if chase.fleet.driver:name_+="  %d米"%roundi(itinerary.distance)
        # Keep the route away from the right-hand controls.
        pos.x=minf(pos.x,push_button().x-145)
        if pos.y<inset.y+258:pos.x=maxf(pos.x,inset.x+406)
        var w:=typeface.get_string_size(name_,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+34
        var bounds:=Rect2(pos-Vector2(w*.5,18),Vector2(w,36))
        hint_obstacles.append(bounds.grow(6))
        panel(bounds,GLASS,Color("9d804c"),12)
        label(pos,name_,18,GOLD,true)
        tip=pos+direction*(absf(direction.x)*w*.5+29)
        draw_polyline(PackedVector2Array([tip-direction*11+direction.orthogonal()*8,tip,tip-direction*11-direction.orthogonal()*8]),GOLD,4,true)
    if destination==lot and pinned!="" and not chase.trial:
        var floor_id:int=chase.pack.containers[pinned][1]
        if floor_id!=chase.level:
            var step:=chase.level if floor_id>chase.level else chase.level-1
            mark(plan.stair(lot,step),"目标 %d 楼"%(floor_id+1),MINT,Vector2(40,-107))
    for e in chase.enemies:
        if (e.pounding<0 and e.window_hit<0) or chase.level!=0:continue
        var hit:=e.window_hit
        var amount:float
        var p:Vector2
        if hit>=0:
            p=world_pos(plan.windows[hit])
            amount=chase.homes.window_pressure.get(hit,0.0)/chase.homes.window_strength(hit)
        else:
            p=world_pos(plan.doors[e.pounding])
            amount=chase.pressure[e.pounding]/chase.homes.strength(e.pounding)
        p+=Vector2(-46,18)
        draw_rect(Rect2(p,Vector2(92,8)),DARK)
        draw_rect(Rect2(p,Vector2(92*clampf(1-amount,0,1),8)),RED)

func draw_status() -> void:
    var here:=inset+Vector2(4,1)
    var lot:=chase.plan.at(chase.player)
    var location:String=["汉口老城","江汉路","江滩"][Chase.Trail.zone(chase.player)]
    var street:="后巷" if chase.player.y<0 else ("南街" if chase.player.y>13 else "沿街")
    if chase.player.y< -19:street="北街"
    if chase.player.y>28:street="南埠"
    location+="  /  "+street
    var district:=Terrain.district(chase.player)
    if district!="汉口":location=district
    if lot<0:
        var road_name:=chase.fleet.road_name(chase.player)
        if road_name!="":location=road_name
    if chase.fleet.elevated:location="长江悬索桥  /  桥面"
    elif absf(chase.player.y-76)<3.6 and absf(chase.player.x)<140:location="长江悬索桥  /  桥下"
    if lot>=0:
        var entry:Dictionary=chase.map.addresses[lot]
        location=entry.name+"  /  "+str(chase.level+1)+" 楼"
    panel(Rect2(here,Vector2(284,90)),GLASS,Color("98aaae47"))
    draw_line(here+Vector2(2,15),here+Vector2(2,75),GOLD,4)
    label(here+Vector2(17,25),location,17 if location.length()>8 else 21,GOLD)
    if chase.trial:
        var task:="抵达绿色巷口" if chase.crossed else "穿过面馆，逃往后巷"
        if lot>=0:task="沿楼梯下楼" if chase.level>0 else "走后门或翻窗撤离"
        label(here+Vector2(17,61),task,20,PAPER)
    else:
        var pack:=chase.pack
        var names:=["生命","体力","饱腹"]
        var values:=[pack.hp,pack.stamina,pack.food]
        var colors:=[RED,MINT,GOLD]
        for i in 3:
            var pt:=here+Vector2(17+i*88,54)
            label(pt,names[i],15,PAPER)
            label(pt+Vector2(39,0),str(ceili(values[i])),15,colors[i])
            draw_rect(Rect2(pt+Vector2(0,15),Vector2(70,5)),Color("364854"))
            draw_rect(Rect2(pt+Vector2(0,15),Vector2(.7*values[i],5)),colors[i])
        label(here+Vector2(267,25)-Vector2(41,0),chase.homes.clock(),18,MINT,true)
        if not chase.fleet.driver:
            var note:=guide_button()
            var guide:=chase.guide
            var box:=Rect2(note-Vector2(142,33),Vector2(284,66))
            panel(box,GLASS,Color("597577ba"),14)
            var n:=int(guide.home)+int(guide.escaped)+int(guide.food)
            label(note+Vector2(-124,-12 if guide.enabled else 0),("生存引导  %d / 3"%n) if guide.enabled else "生存引导",17,MINT)
            label(note+Vector2(100,-12 if guide.enabled else 0),"关闭" if guide.enabled else "开启",17,GOLD,true)
            if guide.enabled:label(note+Vector2(-124,13),guide.note(chase),16,PAPER)
            manual.hud(self)
        for item in [[home_button(),"住所"],[bag_button(),"背包 "+str(pack.bag.size())],[map_button(),"地图"]]:
            if chase.fleet.driver and item[0]!=map_button():continue
            panel(Rect2(item[0]-Vector2(56,29),Vector2(112,58)),GLASS,Color("90afad80"),18)
            label(item[0],item[1],20,PAPER,true)
    var center:=Vector2(screen.x*.5-75,inset.y+28)
    var danger:=false
    var banging:=false
    for e in chase.enemies:
        danger=danger or (chase.phase==Chase.Phase.RUNNING and e.spotted)
        banging=banging or ((e.pounding>=0 or e.window_hit>=0) and e.z==chase.level and e.pos.distance_to(chase.player)<10)
    if chase.message_time>0 or danger or banging or quiet or lot>=0:
        var status:="轻步行走" if quiet else ""
        if lot>=0 and not quiet:status=chase.map.addresses[lot].floors[chase.level].title
        if danger:status="被发现了"
        if banging:status="门窗受袭"
        if chase.message_time>0:status=chase.message
        var color:=RED if (danger or banging) and chase.message_time<=0 else MINT
        var width:=typeface.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+55
        if not chase.trial:
            var right:=home_button().x-69
            var left:=inset.x+301
            center.x=(left+right)*.5
            if width>right-left:center=Vector2(screen.x*.5,inset.y+99)
        panel(Rect2(center-Vector2(width*.5,22),Vector2(width,44)),GLASS,Color(color,.6),21)
        draw_circle(center+Vector2(-width*.5+21,1),5,color)
        label(center+Vector2(7,0),status,20,color,true)
    var m:=pause_button()
    circle_button(m,30,Color("c7d6d580"),GLASS)
    for i in [-8,3]:draw_rect(Rect2(m+Vector2(i,-10),Vector2(5,20)),PAPER)
    m=audio_button()
    circle_button(m,30,Color("c7d6d580"),GLASS)
    draw_colored_polygon(PackedVector2Array([m+Vector2(-13,-5),m+Vector2(-8,-5),m+Vector2(0,-11),m+Vector2(0,11),m+Vector2(-8,5),m+Vector2(-13,5)]),PAPER)
    if muted:
        draw_line(m+Vector2(4,-6),m+Vector2(14,6),PAPER,3,true)
        draw_line(m+Vector2(14,-6),m+Vector2(4,6),PAPER,3,true)
    else:
        for r in [8,14]:draw_arc(m,r,-.8,.8,16,PAPER,2.5,true)

func draw_pads() -> void:
    var p:=stick_origin if stick_id!=-1 else pad()
    var edge:=Color("d2e3e778")
    circle_button(p,84,edge,Color("0c1d2965"))
    draw_circle(p,62,Color("ccdee339"),false,1,true)
    for i in 4:
        var a:=Vector2.UP.rotated(PI*i/2)
        var s:=a.orthogonal()*6
        var b:=p+a*70
        draw_polyline(PackedVector2Array([b+s,b+a*5,b-s]),edge,3,true)
    var knob:=p+stick*59
    draw_circle(knob,35,Color("bfdde57a"),true,-1,true)
    draw_circle(knob,34,Color("f9ffffe3"),false,2,true)
    if chase.fleet.driver:
        roads.hud(self)
        return
    var c:=hush_button()
    circle_button(c,47,MINT if quiet else edge,GLASS)
    for i in [-1,1]:
        var foot:=c+Vector2(i*7,-11-i*4)
        draw_set_transform(foot,i*.23,Vector2.ONE)
        draw_circle(Vector2.ZERO,5,MINT if quiet else PAPER)
        draw_circle(Vector2.DOWN*10,3.7,MINT if quiet else PAPER)
    draw_set_transform(Vector2.ZERO)
    label(c+Vector2(0,19),"轻步" if not quiet else "慢行中",17,MINT if quiet else PAPER,true)
    p=use_button()
    var a:=chase.action()
    var tint:=GOLD if a else Color("dbebeeae")
    var bg:=Color("352813d8") if a else GLASS
    circle_button(p,66,tint,bg)
    if pulse>0:
        draw_circle(p,68+(.32-pulse)*59,Color(GOLD,pulse*2.8),false,4,true)
    if a:
        draw_arc(p,72,-1.2,3.9,42,Color(GOLD,.7),3,true)
    var u:=p+Vector2(0,-13)
    if a in ["上车","骑车"]:
        for x in [-12,12]:draw_circle(u+Vector2(x,7),6,tint,false,2)
        draw_polyline(PackedVector2Array([u+Vector2(-15,0),u+Vector2(-7,-9),u+Vector2(7,-9),u+Vector2(15,0),u+Vector2(-15,0)]),tint,2,true)
    elif a in ["拾取","搜身"]:
        draw_rect(Rect2(u-Vector2(16,5),Vector2(32,21)),tint,false,2)
        draw_line(u-Vector2(0,17),u+Vector2(0,4),tint,3)
        draw_polyline(PackedVector2Array([u-Vector2(7,3),u+Vector2(0,5),u+Vector2(7,-3)]),tint,3)
    elif a=="翻窗":
        draw_rect(Rect2(u-Vector2(16,13),Vector2(32,26)),tint,false,3)
        draw_line(u-Vector2(0,13),u+Vector2(0,13),tint,2)
        draw_line(u-Vector2(16,0),u+Vector2(16,0),tint,2)
    elif a in ["拆取","修复","进行中","取件"]:
        manual.radio(self,u,tint)
    elif a:
        draw_rect(Rect2(u-Vector2(11,15),Vector2(22,30)),tint,false,3)
        draw_circle(u+Vector2(5,1),2.6,tint)
        draw_line(u+Vector2(-17,15),u+Vector2(17,15),tint,3)
    else:
        for i in 4:
            var direction:=Vector2.UP.rotated(PI*i*.5)
            var point:=u+direction*17
            draw_polyline(PackedVector2Array([point+direction.orthogonal()*8-direction*6,point,point-direction.orthogonal()*8-direction*6]),tint,3,true)
        draw_circle(u,4,tint)
    label(p+Vector2(0,25),a if a else "互动",23,tint,true)
    if not chase.trial:
        var pack:=chase.pack
        var weapon:=pack.current()
        var point:=attack_button()
        var gun:=weapon=="gun"
        var ready:=chase.closest(8.5 if gun else (1.73 if weapon in ["bar","wrench","club"] else 1.31))!=null
        var stroke:=Color("ff9d77") if ready else edge
        circle_button(point,61,stroke,Color("512f29ea") if ready else GLASS)
        if chase.attack_cd>0:draw_arc(point,66,-PI/2,-PI/2+TAU*chase.attack_cd/.57,42,GOLD,3,true)
        label(point-Vector2(0,11),"开枪" if gun else "攻击",24,PAPER,true)
        label(point+Vector2(0,19),("剩 %d 发"%pack.ammo()) if gun else pack.NAMES.get(weapon,"空手"),17,GOLD,true)
        point=push_button()
        circle_button(point,47,edge,GLASS)
        label(point,"推开",21,PAPER,true)
    if chase.phase==Chase.Phase.READY:
        var start:=Vector2(screen.x*.5,screen.y-inset.y-36)
        panel(Rect2(start-Vector2(207,26),Vector2(414,52)),GLASS,Color("f8d3a040"),26)
        label(start,"拖动左摇杆出发  ·  靠近门窗点互动" if chase.trial else "面馆门口有铁棍  ·  长按攻击可连击",20,PAPER,true)

func zoom_button(i:int) -> Rect2:
    return Rect2(screen*.5+Vector2(-192+132*i,-66),Vector2(120,56))

func overlay_button() -> Rect2:
    return Rect2(screen*.5+Vector2(-159,46),Vector2(318,62))

func overlay() -> void:
    var won:=chase.phase==Chase.Phase.ESCAPED
    var accent:=GOLD if paused else (MINT if won else RED)
    var mid:=screen*.5
    draw_rect(Rect2(Vector2.ZERO,screen),Color("071119b0"))
    panel(Rect2(mid-Vector2(274,211 if paused else 197),Vector2(548,478 if paused else 394)),Color("0f1e27f7"),Color(accent,.66),24)
    if not paused:label(mid+Vector2(0,-148),"江 城 夜 行     /     汉 口",22,accent,true)
    if paused:
        for i in 3:
            var chosen:bool=chase.jobs.view==[300,390,465][i]
            panel(zoom_button(i),GOLD if chosen else GLASS,Color("99774e"),13)
            label(zoom_button(i).get_center(),["近景","街景","远景"][i],20,DARK if chosen else PAPER,true)
        panel(mode_button(),GLASS,MINT,16)
        label(mode_button().get_center(),"返回街区探索" if chase.trial else "切换到计时追逐",21,MINT,true)
    label(mid+Vector2(0,-132 if paused else -82),"暂时停下" if paused else ("成功脱身" if won else "被追上了"),47,PAPER,true)
    var line:="沿楼梯走可上下楼，右手开门或翻窗" if chase.trial else "街区探索  ·  重新开始会重置本次进度"
    if won:
        var route:="后厨翻窗" if chase.vaulted else ("后门撤离" if chase.used_back else "绕楼脱身")
        line=("%s  ·  " % route)+("途经二楼  ·  " if chase.visited else "")+("%.1f 秒" % chase.elapsed)
    elif not paused:
        line="拉开距离，关门或绕过拐角再轻步离开"
    label(mid+Vector2(0,16 if paused else -11),line,19,Color("c6d2d5"),true)
    panel(overlay_button(),accent,Color.TRANSPARENT,15)
    label(overlay_button().get_center(),"继续赶路" if paused else "再走一次",25,DARK,true)
    var footer:="重新开始" if paused else ("本次最快  %.1f 秒" % best if won else "推远摇杆可以快跑")
    label(mid+Vector2(0,148),footer,19,Color("b7c6cb"),true)

func _draw() -> void:
    if inventory and mapping and refuge.section=="":
        draw_map()
        return
    draw_scene()
    if inventory:
        if refuge.section!="move":draw_rect(Rect2(Vector2.ZERO,screen),Color("04111a98"))
        if refuge.section=="jobs":manual.draw(self)
        elif refuge.section!="":refuge.draw(self)
        else:draw_bag()
    elif chase.homes.sleeping and not paused:
        draw_rect(Rect2(Vector2.ZERO,screen),Color("04111a8a"))
        panel(Rect2(screen*.5-Vector2(206,70),Vector2(412,140)),GLASS,MINT)
        label(screen*.5-Vector2(0,22),"第 %d 天    %s"%[chase.homes.day,chase.homes.clock()],29,GOLD,true)
        label(screen*.5+Vector2(0,23),"正在休息，轻触提前醒来",20,PAPER,true)
    elif not ended() and not paused:
        hints()
        draw_status()
        draw_pads()
    else:
        overlay()
    if fade>0:
        draw_rect(Rect2(Vector2.ZERO,screen),Color(DARK,fade))

func stop_audio() -> void:
    roads.engine.stop()
    rain.stop()
    for v in voices:
        v.stop()

func _exit_tree() -> void:
    stop_audio()
