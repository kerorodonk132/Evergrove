class_name FolkSprites
extends RefCounted
## Townsfolk and town animals from the sprite sheet, for the sprite look.
## One picture each: walking is a bob and a little sway, turning is a flip.

const REGIONS := {
	"elder": [0, 0, 40, 56],
	"merchant": [44, 0, 44, 62],
	"smith": [92, 0, 52, 60],
	"guild": [148, 0, 40, 65],
	"bounty": [192, 0, 34, 61],
	"cook": [230, 0, 48, 60],
	"keeper": [282, 0, 40, 62],
	"farmer": [326, 0, 43, 60],
	"girl": [373, 0, 34, 58],
	"oldman": [411, 0, 33, 58],
	"capman": [448, 0, 34, 60],
	"kid": [0, 69, 32, 55],
	"chicken": [36, 69, 38, 46],
	"cat": [78, 69, 44, 42],
	"bird": [126, 69, 40, 36],
	"butterfly": [170, 69, 38, 35],
	"brann": [212, 69, 48, 64],
	"sena": [264, 69, 48, 64],
	"kit": [316, 69, 48, 64],
	"cat_grey": [368, 69, 44, 42],
	"butterfly_yellow": [416, 69, 38, 35],
	"butterfly_blue": [458, 69, 38, 35],
	"butterfly_pink": [0, 137, 38, 35],
	"butterfly_white": [42, 137, 38, 35],
	"cat_sleep": [84, 137, 48, 34],
	"cat_grey_sleep": [136, 137, 48, 34],
}
## Sheet texels to world pixels for townsfolk (about the hero's height).
const SCALE := 0.72
## Which way each picture faces in the sheet (1 = right, -1 = left).
const FACE := {"elder": -1.0, "guild": -1.0, "oldman": -1.0, "chicken": -1.0}
## The picture each named townsperson uses.
const NPC_PIC := {
	"elder": "elder", "merchant": "merchant", "smith": "smith", "guild": "guild",
	"bounty": "bounty", "cook": "cook", "keeper": "keeper",
	"brann": "brann", "sena": "sena", "kit": "kit",
}
static var _tex: Texture2D = null


static func on() -> bool:
	return PropSprites.on()


static func has(pic: String) -> bool:
	return REGIONS.has(pic)


## Draws [param pic] with its feet (bottom middle) at [param feet], turned to
## [param face] (1 right, -1 left), tipped by [param rot] around the feet and
## squashed by [param stretch] (wing flaps).
static func draw(ci: CanvasItem, pic: String, feet: Vector2, scale: float, face: float = 1.0, rot: float = 0.0, tint: Color = Color.WHITE, stretch: Vector2 = Vector2.ONE) -> bool:
	if not REGIONS.has(pic):
		return false
	if _tex == null:
		_tex = load("res://assets/sprites/folk.png") as Texture2D
		if _tex == null:
			return false
	var r: Array = REGIONS[pic]
	var region := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var native: float = float(FACE.get(pic, 1.0))
	var flip := face * native < 0.0
	ci.draw_set_transform(feet, rot, Vector2((-scale if flip else scale) * stretch.x, scale * stretch.y))
	ci.draw_texture_rect_region(_tex, Rect2(Vector2(-region.size.x * 0.5, -region.size.y), region.size), region, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
