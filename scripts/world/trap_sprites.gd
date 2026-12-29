class_name TrapSprites
extends RefCounted
## Tower trap pictures for the sprite look (assets/sprites/traps.png, made
## by props/traps.py): one art pixel is 0.9 world pixels, like the scenery.

const SCALE := 0.45
const REGIONS := {
	"bomb": [60, 338, 64, 68],
	"book": [210, 408, 64, 48],
	"bramble_a": [0, 408, 68, 52],
	"bramble_b": [70, 408, 68, 52],
	"bramble_c": [140, 408, 68, 52],
	"crystals": [268, 252, 68, 76],
	"crystals_lit": [338, 252, 68, 76],
	"ember": [434, 338, 56, 52],
	"flame_a": [126, 338, 44, 64],
	"flame_b": [172, 338, 44, 64],
	"geyser": [88, 134, 148, 96],
	"grave": [414, 134, 76, 92],
	"icicle": [0, 134, 36, 116],
	"lens_base": [390, 0, 116, 116],
	"lens_glass": [310, 338, 60, 60],
	"lens_glass_lit": [372, 338, 60, 60],
	"meteor": [238, 134, 108, 96],
	"mushroom": [0, 252, 84, 84],
	"pipe": [202, 252, 64, 80],
	"plate": [0, 0, 132, 132],
	"plate_bone": [134, 0, 132, 132],
	"puff_a": [276, 408, 56, 44],
	"puff_b": [334, 408, 56, 44],
	"puffball": [348, 134, 64, 92],
	"rail": [438, 408, 32, 28],
	"rail_end": [392, 408, 44, 44],
	"rock": [408, 252, 84, 72],
	"rubble_0": [472, 408, 22, 20],
	"rubble_1": [0, 462, 22, 20],
	"rubble_2": [24, 462, 22, 20],
	"saw": [268, 0, 120, 120],
	"shard": [38, 134, 48, 104],
	"spike": [0, 338, 28, 68],
	"spike_bone": [30, 338, 28, 68],
	"vent": [86, 252, 56, 80],
	"vent_hot": [144, 252, 56, 80],
	"void_a": [218, 338, 44, 64],
	"void_b": [264, 338, 44, 64],
}
static var _tex: Texture2D = null


static func texture() -> Texture2D:
	if _tex == null:
		_tex = load("res://assets/sprites/traps.png") as Texture2D
	return _tex


## Size in world pixels at [param mult].
static func size(pic: String, mult: float = 1.0) -> Vector2:
	var r: Array = REGIONS.get(pic, [0, 0, 0, 0])
	return Vector2(float(r[2]), float(r[3])) * SCALE * mult


## Draws [param pic] on [param ci]: by its bottom middle at [param at], or
## by its middle when [param centered]. [param sy] squashes it upward
## (spikes rising).
static func draw(ci: CanvasItem, pic: String, at: Vector2, mult: float = 1.0, flip: bool = false, tint: Color = Color.WHITE, rot: float = 0.0, centered: bool = false, sy: float = 1.0) -> bool:
	if not REGIONS.has(pic):
		return false
	var tex := texture()
	if tex == null:
		return false
	var r: Array = REGIONS[pic]
	var region := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var s := SCALE * mult
	ci.draw_set_transform(at, rot, Vector2(-s if flip else s, s * sy))
	var off := -region.size * 0.5 if centered else Vector2(-region.size.x * 0.5, -region.size.y)
	ci.draw_texture_rect_region(tex, Rect2(off, region.size), region, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
