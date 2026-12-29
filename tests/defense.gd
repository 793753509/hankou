extends SceneTree
## Continuous sandbox defense using the same two-thumb input path as a player.
## Only initial condition changed: a radio repaired on the previous trip.
const Stage=preload("res://street.gd")

class Route extends "res://field_routes.gd":
    func mission() -> void:
        route="night-watch"
        g.jobs.fixed=true
        await wait_steps(50)
        await walk(1.45,7.45)
        if not await use("拾取"):return
        check(g.pack.current()=="bar","equipped")
        for i in 190:
            if g.closest(1.24)!=null:break
            await tick()
        tap(stage.push_button())
        await wait_steps(6)
        finger(2,stage.attack_button(),true)
        await walk(2.85,7.64)
        for i in 210:
            if g.lead.hp==0:break
            await tick()
        finger(2,stage.attack_button(),false)
        check(g.lead.hp==0,"first encounter")
        await wait_steps(39)
        await walk_to(g.lead.pos)
        if not await use("搜身"):return
        check(g.jobs.owned(g,"parts")!="","pocket item")
        await wait_steps(38)
        await enter()
        if not await found_home(0):return
        await walk(3.03,4.93)
        if not await house_panel("fortify"):return
        check(g.homes.reinforced.has(0),"prepared")
        await walk(3.01,3.82)
        tap(stage.manual.button(stage).get_center())
        await wait_steps(72)
        tap(stage.screen*.5+stage.manual.USE.get_center())
        check(g.jobs.defending==0,"called from home")
        var incoming:=0
        for e in g.enemies:
            if e.hp>0 and e.memory>0 and e.seen==g.player:incoming+=1
        check(incoming>=2,"several residents heard signal")
        var breached:=false
        var strikes:=0
        for t in 1360:
            if g.jobs.crate!="" or g.homes.deaths>0:break
            if g.closest(1.68)!=null and g.attack_cd<=0:
                tap(stage.attack_button())
                strikes+=1
            if g.broken[0] or g.broken[1] or g.homes.window_broken.has(0):breached=true
            await tick()
        var down:=0
        for e in g.enemies:
            if e.hp<=0:down+=1
        check(breached and strikes>0,"breach and melee")
        check(g.jobs.crate==g.jobs.DELIVERIES[0] and g.homes.deaths==0,"earned first delivery alive")
        print("SIEGE respondents=",incoming," hits=",strikes," down=",down," health=",g.pack.hp," reward=",g.jobs.crate)
        await wait_steps(83)
        tap(stage.map_button())
        await wait_steps(108)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var s:=Stage.new()
    root.add_child(s)
    var driver:=Route.new()
    s.add_child(driver)
    driver.stage=s
    driver.g=s.chase
    driver.check(s.chase.checkpoint.is_empty(),"no player files")
    await driver.mission()
    driver.check(s.chase.jobs.trip==0 and s.chase.jobs.crate!="","no automatic pickup")
    print("DEFENSE ",driver.checks," checks, ",driver.failures," failures")
    var failures:=driver.failures
    s.stop_audio()
    s.queue_free()
    for i in 5:await process_frame
    quit(1 if failures else 0)
