class_name PropSprites
## How objects look: hand-made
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
	"house_red": [1352, 0, 492, 448],
	"house_blue": [0, 452, 492, 448],
	"stall_pim": [496, 452, 232, 196],
	"stall_fruit": [732, 452, 232, 196],
	"fountain_base": [968, 452, 304, 200],
	"fountain_top": [1276, 452, 112, 148],
	"forge": [1392, 452, 472, 428],
	"guildhall": [0, 904, 600, 472],
	"kitchen": [604, 904, 444, 356],
	"rack": [1052, 904, 132, 176],
	"board": [1188, 904, 284, 236],
	"anvil": [1476, 904, 200, 100],
	"statue": [1680, 904, 156, 252],
	"dummy": [1840, 904, 112, 164],
	"fence": [0, 1380, 148, 60],
	"woodpile": [152, 1380, 128, 80],
	"bench": [284, 1380, 136, 60],
	"hay": [424, 1380, 104, 72],
	"lavarock": [532, 1380, 96, 60],
	"ice": [632, 1380, 96, 92],
	"sandstone": [732, 1380, 92, 84],
	"thornbush": [828, 1380, 104, 92],
	"cog": [936, 1380, 92, 100],
	"cog_b": [1032, 1380, 92, 100],
	"shelf": [1128, 1380, 132, 124],
	"cloud": [1264, 1380, 116, 68],
	"coral": [1384, 1380, 92, 80],
	"banner": [1480, 1380, 80, 196],
	"banner_b": [1564, 1380, 80, 196],
	"deadtree": [1648, 1380, 140, 216],
}
## Atlas pixels to world pixels (the same as the hero's sheet).
const SCALE := 0.45
## Prop kinds drawn from the sheet, and the picture each uses.
const FOR_KIND := {
	"tree": "tree", "pine": "pine", "rock": "rock", "sign": "sign", "crates": "crates", "barrel": "barrel",
	"mushroom": "mushroom", "crystal": "crystal", "bones": "bones", "pillar": "pillar",
	"lavarock": "lavarock", "ice": "ice", "sandstone": "sandstone", "thornbush": "thornbush", "cog": "cog",
	"shelf": "shelf", "cloud": "cloud", "coral": "coral", "banner": "banner", "deadtree": "deadtree",
	"fence": "fence", "woodpile": "woodpile", "bench": "bench", "hay": "hay",
}
static var _tex: Texture2D = null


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
