extends RefCounted
## Playback only. Turning and settling never slow the player's actual movement.
var sheet: Dictionary
var hunter: bool
var angle: float
var phase:=0.0
var weight:=0.0
var fast:=false
var direction:=0
var special:=-1.0

func _init(layout: Dictionary, enemy: bool, facing: Vector2) -> void:
    sheet=layout
    hunter=enemy
    angle=facing.angle()
    direction=roundi(angle*sheet.directions/TAU)

func advance(dt:float, motion:Vector2, running:bool, stairs:float, action:float, aim:Vector2) -> void:
    var target:=motion
    special=action
    if special>=0:
        target=aim
        weight=0
    elif stairs>=0:
        target=aim if not aim.is_zero_approx() else Vector2.LEFT
        weight=1
        fast=false
        phase=stairs
    elif motion.length_squared()>.000001:
        fast=running
        var stride:float=sheet.strides[(2 if hunter else 0)+(1 if fast else 0)]
        # Leave rest on the planted foot. Carry the same phase across speed changes.
        if weight==0: phase=roundf(phase*2)*.5
        weight=move_toward(weight,1,dt*14)
        phase=fposmod(phase+motion.length()/stride,1)
    else:
        weight=move_toward(weight,0,dt*8)
    if target.is_zero_approx(): return
    angle=rotate_toward(angle,target.angle(),dt*(10.8 if hunter else 15.0))
    # A small dead band keeps pathfinding corrections from flickering between views.
    var step:float=TAU/sheet.directions
    if absf(angle_difference(direction*step,angle))>step*.57:
        direction=roundi(angle/step)

func pose(clock:float) -> int:
    var count:=int(sheet.cycle)
    var action_base:=int(sheet.idle)+count*2
    var frame:=0
    if special>=0:
        frame=action_base+mini(int(special*sheet.special),int(sheet.special)-1)
    elif weight>=1:
        frame=int(sheet.idle)+(count if fast else 0)+int(phase*count)%count
    elif weight>0:
        var foot:=posmod(roundi(phase*2),2)
        frame=action_base+int(sheet.special)+foot*int(sheet.settle)+int((1-weight)*sheet.settle)
    else:
        frame=int(clock*(3.4 if hunter else 4.0))%int(sheet.idle)
    var side:=posmod(direction,int(sheet.directions))
    return (side+(int(sheet.directions) if hunter else 0))*int(sheet.poses)+frame
