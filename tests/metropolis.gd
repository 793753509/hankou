extends SceneTree
## Measure one connected outdoor component in square metres, excluding all lots,
## the water, trees and parked positions. The reference is the entire old rectangle.
const Sim=preload("res://chase.gd")
var failed:=0
var checks:=0
func check(ok:bool,what:String) -> void:
    checks+=1
    if not ok:
        print("FAIL ",what)
        failed+=1
func _initialize() -> void:
    var g:=Sim.new()
    var plan:=g.plan
    var start:=plan.cell(g.player,0)
    var grid:=plan.routes[0]
    var dirs:={}
    for v in g.fleet.vehicles:check(g.fleet.fits(plan,v),"free spawn "+v.name)
    for enemy in g.enemies:check(g.walkable(enemy.pos,enemy.z),"resident "+str(enemy.pos))
    for i in plan.lots.size():
        if i>=29:
            dirs[roundi(plan.data.addresses[i].axis[0]*100)+1000*roundi(plan.data.addresses[i].axis[1]*100)]=true
            var c:=plan.lots[i].get_center()
            for j in [0,1]:
                var point:=plan.doors[2*i+j]
                var outward:=c.direction_to(point)
                g.opened[2*i+j]=true
                g.player=point+.82*outward
                for t in 19:g.player=g.slide(g.player,-outward*.096,0)
                check(plan.at(g.player)==i,"walk through "+str(i)+" door "+str(j))
        var footprint:=plan.cells(plan.lots[i])
        for ix in range(footprint.position.x,footprint.end.x):
            for iy in range(footprint.position.y,footprint.end.y):
                if plan.contains(i,Vector2(ix,iy)/plan.GRID):grid.set_point_solid(Vector2i(ix,iy))
    var box:=grid.region
    var area:=box.size.x*box.size.y
    var flags:=PackedByteArray()
    flags.resize(area)
    for y in box.size.y:
        for x in box.size.x:
            if grid.is_point_solid(box.position+Vector2i(x,y)):flags[y*box.size.x+x]=1
    var stack:=PackedInt32Array()
    start-=box.position
    stack.append(start.y*box.size.x+start.x)
    var head:=0
    flags[stack[0]]=2
    var w:=box.size.x
    var ways:=[-1,1,-w,w]
    while head<stack.size():
        var pos:=stack[head]
        head+=1
        for delta:int in ways:
            var at:=pos+delta
            if at>=0 and at<area and flags[at]==0:
                stack.append(at)
                flags[at]=2
    var m2:=stack.size()/(plan.GRID*plan.GRID)
    print("AREA exterior=",m2," m2 old rectangle=11536 ratio=",m2/11536," lots=",plan.lots.size()," headings=",dirs.size()," traffic=",g.fleet.vehicles.size())
    check(m2>=115360,"ten times old gross area")
    check(dirs.size()>=10,"many frontages")
    for i in plan.lots.size():
        var door:=plan.doors[i*2]
        var cell:=Vector2i(((door+plan.front_axis[i]*1.4)*plan.GRID).round())-box.position
        var found:=false
        for x in range(-4,5):
            for y in range(-4,5):
                var n:=(cell.y+y)*w+cell.x+x
                if n>0 and n<area and flags[n]==2:found=true
        check(found,"street access lot "+str(i))
    print("METRO ",checks," checks, ",failed," failures")
    quit(1 if failed else 0)
