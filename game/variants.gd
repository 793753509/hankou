extends RefCounted
## Original residents. Lookups use the persistent enemy index and ActorMotion
## pose, never the order of the visible draw list or a random number.
const SHEETS = [
    preload("res://art/undead0.png"), preload("res://art/undead1.png"),
    preload("res://art/undead2.png"), preload("res://art/undead3.png"),
    preload("res://art/undead4.png"), preload("res://art/undead5.png")
]
const COUNT = 6
const FALL_FRAMES = 10

var layout:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/undead.json"))
var stride := int(layout.directions) * int(layout.poses)

func texture(look:int) -> Texture2D:
    return SHEETS[look]

func pose(look:int, frame:int) -> Array:
    # ActorMotion indexes enemy clips directly after the player's block.
    return layout.frames[look][frame - stride]

func fall(look:int, side:int, frame:int) -> Array:
    return layout.frames[look][stride + side * FALL_FRAMES + frame]
