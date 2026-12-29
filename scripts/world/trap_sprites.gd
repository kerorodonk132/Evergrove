class_name TrapSprites
extends RefCounted
## Tower trap pictures for the sprite look (assets/sprites/traps.png, made
## by props/traps.py): one art pixel is 0.9 world pixels, like the scenery.

const SCALE := 0.45
const REGIONS := {
	"bomb": [0, 702, 64, 68],
	"book": [432, 702, 64, 48],
	"bramble_a": [0, 0, 280, 192],
	"bramble_b": [0, 194, 280, 192],
	"crystals": [182, 620, 72, 80],
	"crystals_lit": [256, 620, 72, 80],
	"ember": [374, 702, 56, 52],
	"flame_a": [66, 702, 44, 64],
	"flame_b": [112, 702, 44, 64],
	"geyser": [0, 522, 148, 96],
	"grave": [326, 522, 76, 92],
	"icicle": [374, 388, 36, 116],
	"lens_base": [256, 388, 116, 116],
	"lens_glass": [250, 702, 60, 60],
	"lens_glass_lit": [312, 702, 60, 60],
	"meteor": [150, 522, 108, 96],
	"mushroom": [404, 522, 84, 84],
	"pipe": [116, 620, 64, 80],
	"plate": [282, 194, 132, 132],
	"plate_bone": [0, 388, 132, 132],
	"puff_a": [0, 772, 56, 44],
	"puff_b": [58, 772, 56, 44],
	"puffball": [260, 522, 64, 92],
	"rail": [162, 772, 32, 28],
	"rail_end": [116, 772, 44, 44],
	"rock": [330, 620, 84, 72],
	"rubble_0": [196, 772, 22, 20],
	"rubble_1": [220, 772, 22, 20],
	"rubble_2": [244, 772, 22, 20],
	"saw": [134, 388, 120, 120],
	"shard": [412, 388, 48, 104],
	"spike": [416, 620, 28, 68],
	"spike_bone": [446, 620, 28, 68],
	"vent": [0, 620, 56, 80],
	"vent_hot": [58, 620, 56, 80],
	"void_a": [158, 702, 44, 64],
	"void_b": [204, 702, 44, 64],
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
