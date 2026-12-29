extends RefCounted
## Touch overlays for shelter actions. Commands run through the simulation.
const INK:=Color("0a1b24")
const DEEP:=Color("10242ffb")
const EDGE:=Color("48656a")
const DIM:=Color("a2bbbd")
const TILE:=Color("19353d")
const DIRECTIONS:=[Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT]
var section:=""
var fixture:=-1
var page:=0
var notice:=""

func show(s) -> void:
    s.stop_input()
    s.inventory=true
    s.mapping=false
    s.update_audio()
    section="house"
    notice=""
    page=0
    fixture=-1

func exit(s) -> void:
    s.open_panel(false)
    section=""

func current(s) -> int:
    return s.chase.plan.at(s.chase.player)

func stack_cell(s,side:int,i:int) -> Rect2:
    return Rect2(s.screen*.5+Vector2(-419+side*432+205*(i%2),-90+70*floori(i*.5)),Vector2(193,61))

func arrow(s,i:int) -> Vector2:
    return Vector2(s.screen.x-s.inset.x-151,s.screen.y-s.inset.y-148)+Vector2(125,100)*Vector2(DIRECTIONS[i].x-DIRECTIONS[i].y,DIRECTIONS[i].x+DIRECTIONS[i].y)*.59

func press(s,p:Vector2) -> void:
    var g=s.chase
    var h=g.homes
    var mid:Vector2=s.screen*.5
    if section=="move":
        for i in 4:
            if p.distance_to(arrow(s,i))<53:
                h.move(g,DIRECTIONS[i],fixture)
                notice=g.message
                return
        exit(s)
        return
    if section=="storage":
        var stock:Array=h.stock(g)
        if p.distance_to(mid+Vector2(325,-132))<37:
            page=maxi(0,page-1)
            return
        if p.distance_to(mid+Vector2(385,-132))<37:
            page=mini(page+1,maxi(0,floori((stock.size()-1)/8.0)))
            return
        for i in 8:
            if stack_cell(s,0,i).has_point(p):
                if i<g.pack.bag.size():
                    h.store(g,g.pack.bag[i])
                    notice=g.message
                return
            if stack_cell(s,1,i).has_point(p):
                if i+page*8<stock.size():
                    h.withdraw(g,stock[i+page*8])
                    notice=g.message
                    page=mini(page,maxi(0,floori((stock.size()-1)/8.0)))
                return
        if not Rect2(mid-Vector2(445,248),Vector2(890,496)).has_point(p) or p.distance_to(mid+Vector2(398,-200))<43:exit(s)
        return
    if p.distance_to(s.home_action("close"))<47 or not Rect2(mid-Vector2(345,235),Vector2(690,470)).has_point(p):
        exit(s)
        return
    for key in ["claim","sleep","fortify","move","storage"]:
        var extent:=Vector2(148,43) if key in ["move","storage"] else Vector2(99,54)
        if not Rect2(s.home_action(key)-extent,extent*2).has_point(p):continue
        match key:
            "claim":
                if h.claim(g):g.guide.home=true
            "sleep":h.sleep(g)
            "fortify":h.fortify(g)
            "move":
                fixture=h.furniture(g)
                if fixture>=0 and h.claimed.has(current(s)):
                    section=key
                    return
                g.notify_player("登记住所后，站到家具旁再搬动",2.5)
            "storage":
                if h.cabinet(g)!="" and h.claimed.has(current(s)):
                    section=key
                    return
                g.notify_player("登记住所后，靠近柜子或货架",2.5)
        g.save_game()
        exit(s)
        return

func house(s) -> void:
    var mid:Vector2=s.screen*.5
    var g=s.chase
    var h=g.homes
    var lot:=current(s)
    s.panel(Rect2(mid-Vector2(345,235),Vector2(690,470)),DEEP,EDGE,22)
    var title:String=g.map.addresses[lot].name if lot>=0 else "我的住所"
    s.label(mid+Vector2(-303,-185),title,30,s.PAPER)
    s.label(mid+Vector2(-303,-138),"第 %d 天  ·  %s     生存等级 %d     已登记 %d 处"%[h.day,h.clock(),h.rank,h.claimed.size()],18,DIM)
    s.label(s.home_action("close"),"×",36,s.PAPER,true)
    var status:String=h.status(g,lot)
    if lot>=0:s.label(mid+Vector2(169,-184),status,21,s.MINT if status=="安全" else s.GOLD,true)
    var can_claim:bool=lot>=0 and not h.claimed.has(lot)
    for item in [["claim","登记住所","先清理整栋楼"],["sleep","睡到清晨","恢复生命和体力" if h.hours>=18 or h.hours<6 else "18 点后可休息"],["fortify","加固门窗","靠近一楼门窗"],
            ["move","搬动家具",""],["storage","存取物资",""]]:
        var small:bool=item[2]==""
        var pos:Vector2=s.home_action(item[0])
        var size:=Vector2(297,80) if small else Vector2(194,103)
        var primary:bool=(item[0]=="claim" and can_claim) or (item[0]=="sleep" and status=="安全")
        s.panel(Rect2(pos-size*.5,size),s.GOLD if primary else TILE,Color.TRANSPARENT if primary else EDGE,13)
        s.label(pos-Vector2(0,0 if small else 15),item[1],23,INK if primary else s.PAPER,true)
        if not small:s.label(pos+Vector2(0,19),item[2],16,Color("5d442a") if primary else DIM,true)
    var advice:="进屋后可自由登记，打开地图查看所有住所"
    if lot>=0:advice="清空所有楼层后即可安家，无需建材" if can_claim else "靠近柜子可存取物资，住所被围时会改在别处复活"
    s.label(mid+Vector2(0,180),advice,19,s.MINT,true)

func storage(s) -> void:
    var g=s.chase
    var h=g.homes
    var mid:Vector2=s.screen*.5
    var stock:Array=h.stock(g)
    s.panel(Rect2(mid-Vector2(445,248),Vector2(890,496)),DEEP,EDGE,22)
    s.label(mid+Vector2(-416,-198),"住所储物",28,s.GOLD)
    s.label(mid+Vector2(398,-200),"×",37,s.PAPER,true)
    s.label(mid+Vector2(-415,-130),"背包   %d / 8"%g.pack.bag.size(),21,s.MINT)
    s.label(mid+Vector2(16,-130),"储物柜   %d 件"%stock.size(),21,s.GOLD)
    if stock.size()>8:
        for i in 2:
            var a:=mid+Vector2(325+60*i,-132)
            s.panel(Rect2(a-Vector2(26,23),Vector2(52,46)),TILE,EDGE,9)
            s.label(a,"<" if i==0 else ">",22,s.PAPER,true)
    for side in 2:
        var contents:Array=g.pack.bag if side==0 else stock
        for i in 8:
            var r:=stack_cell(s,side,i)
            var index:=i+side*page*8
            var filled:=index<contents.size()
            s.panel(r,TILE if filled else INK,EDGE if filled else Color("233944"),9)
            if filled:
                var key:String=g.pack.kind(contents[index])
                var hint:String="  %d 发"%g.pack.items[contents[index]][1] if key=="ammo" else ""
                s.label(r.get_center(),g.pack.NAMES[key]+hint,21,s.PAPER,true)
            else:s.label(r.get_center(),"·",20,EDGE,true)
    s.label(mid+Vector2(0,210),notice if notice else "轻点左边存入，轻点右边取回",19,s.MINT,true)

func moving(s) -> void:
    var g=s.chase
    var r:Rect2=g.plan.props[fixture][3]
    var pts:=PackedVector2Array()
    for v in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position]:
        pts.append(s.world_pos(v))
    s.draw_polyline(pts,s.GOLD,3,true)
    var pos:=Vector2(s.screen.x*.5,s.inset.y+41)
    s.panel(Rect2(pos-Vector2(295,34),Vector2(590,68)),DEEP,EDGE,15)
    s.label(pos,g.homes.furniture_name(g,fixture)+"    /    "+(notice if notice else "点箭头移动半格，轻触空处完成"),20,s.PAPER,true)
    for i in 4:
        var a:=arrow(s,i)
        s.circle_button(a,45,s.GOLD,INK)
        var dir:Vector2=g.project(DIRECTIONS[i]).normalized()
        var tip:=a+dir*17
        s.draw_line(a-dir*17,tip,s.GOLD,4,true)
        s.draw_polyline(PackedVector2Array([tip-dir*13+dir.orthogonal()*12,tip,tip-dir*13-dir.orthogonal()*12]),s.GOLD,4,true)

func draw(s) -> void:
    if section=="move":moving(s)
    elif section=="storage":storage(s)
    else:house(s)
