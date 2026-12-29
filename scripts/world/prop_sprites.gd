class_name PropSprites
## The sprite look for objects (Settings.hero_style "sprites"): hand-made
## pixel art in res://assets/sprites/props.png, at the same pixel size as the
## hero's sheet. Each picture is drawn with its bottom middle on the base.

const REGIONS := {
	"barrel": [0, 0, 78, 96],
	"barrel_explosive": [82, 0, 78, 96],
	"barrel_explosive_flash": [164, 0, 78, 96],
	"crates": [246, 0, 88, 104],
	"rock": [338, 0, 92, 68],
	"rock_big": [434, 0, 112, 80],
	"sign": [550, 0, 80, 88],
	"tree": [634, 0, 148, 176],
	"pine": [786, 0, 114, 184],
	"bush": [904, 0, 104, 72],
	"mushroom": [1012, 0, 88, 96],
	"crystal": [1104, 0, 72, 96],
	"bones": [1180, 0, 104, 62],
	"pillar": [1288, 0, 60, 122],
	"house_red": [1352, 0, 488, 412],
	"house_blue": [0, 416, 488, 412],
	"stall_pim": [492, 416, 228, 192],
	"stall_fruit": [724, 416, 228, 192],
	"fountain_base": [956, 416, 304, 200],
	"fountain_top": [1264, 416, 112, 148],
	"forge": [1380, 416, 268, 344],
	"guildhall": [0, 832, 600, 440],
	"kitchen": [604, 832, 424, 316],
	"rack": [1032, 832, 132, 176],
	"board": [1168, 832, 284, 232],
	"anvil": [1456, 832, 200, 96],
	"statue": [1660, 832, 152, 248],
	"dummy": [1816, 832, 112, 160],
	"lavarock": [1932, 832, 96, 60],
	"ice": [0, 1276, 96, 92],
	"sandstone": [100, 1276, 92, 84],
	"thornbush": [196, 1276, 104, 92],
	"cog": [304, 1276, 92, 100],
	"cog_b": [400, 1276, 92, 100],
	"shelf": [496, 1276, 132, 124],
	"cloud": [632, 1276, 116, 68],
	"coral": [752, 1276, 92, 80],
	"banner": [848, 1276, 80, 196],
	"banner_b": [932, 1276, 80, 196],
	"deadtree": [1016, 1276, 140, 216],
}
## Atlas pixels to world pixels (the same as the hero's sheet).
const SCALE := 0.45
## Prop kinds drawn from the sheet, and the picture each uses.
const FOR_KIND := {
	"tree": "tree", "pine": "pine", "rock": "rock", "sign": "sign", "crates": "crates", "barrel": "barrel",
	"mushroom": "mushroom", "crystal": "crystal", "bones": "bones", "pillar": "pillar",
	"lavarock": "lavarock", "ice": "ice", "sandstone": "sandstone", "thornbush": "thornbush", "cog": "cog",
	"shelf": "shelf", "cloud": "cloud", "coral": "coral", "banner": "banner", "deadtree": "deadtree",
}
static var _tex: Texture2D = null


static func on() -> bool:
	return Settings.hero_style == "sprites"


static func has(pic: String) -> bool:
	return REGIONS.has(pic)


## How tall [param pic] is in the world at size 1.
static func height(pic: String) -> float:
	if not REGIONS.has(pic):
		return 1.0
	return float((REGIONS[pic] as Array)[3]) * SCALE


## Draws [param pic] on [param ci] with its bottom middle at [param base],
## turned by [param rot] around that point.
static func draw(ci: CanvasItem, pic: String, base: Vector2, mult: float = 1.0, flip: bool = false, tint: Color = Color.WHITE, rot: float = 0.0) -> bool:
	if not REGIONS.has(pic):
		return false
	if _tex == null:
		_tex = load("res://assets/sprites/props.png") as Texture2D
		if _tex == null:
			return false
	var r: Array = REGIONS[pic]
	var region := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var s := SCALE * mult
	ci.draw_set_transform(base, rot, Vector2(-s if flip else s, s))
	ci.draw_texture_rect_region(_tex, Rect2(Vector2(-region.size.x * 0.5, -region.size.y), region.size), region, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
