class_name PixelFloor
extends Node2D
## A pixel floor (the tower's areas and the fields outside): the ground,
## plaza and path tiles (seamless pixel art from assets/sprites/tiles), its
## plazas and paths, and the small decorations (tufts, pebbles, flowers and
## the like) in pixel art.

## Texels to world: the tiles are saved 2x, so one art pixel is 0.9 world
## pixels, the same as the scenery (PropSprites.SCALE).
const TILE_SCALE := 0.45
## Decorations in tiles/decor.png: [x, y, w, h].
const DECOR := {
	"tuft_a": [0, 0, 16, 12],
	"tuft_b": [18, 0, 14, 10],
	"pebble_a": [34, 0, 12, 8],
	"pebble_b": [48, 0, 14, 10],
	"flower": [64, 0, 14, 14],
	"flower_c": [80, 0, 14, 14],
	"flower_stem": [96, 0, 6, 8],
	"bone": [0, 16, 26, 12],
	"shell": [28, 16, 14, 12],
	"gear": [44, 16, 18, 18],
	"gem": [64, 16, 10, 14],
	"paper": [76, 16, 16, 14],
	"sprout": [94, 16, 18, 12],
	"star": [114, 16, 10, 10],
	"snow": [0, 36, 16, 10],
	"ember": [18, 36, 10, 8],
	"reed": [30, 36, 16, 12],
}
## Per area (Biomes.LIST order): what the drawn tufts become and their tint
## (white = as drawn), then what the drawn flowers become.
const AREA_DECOR := [
	["pebble", Color(0.85, 0.78, 1.0), "gem"],       # Violet Halls
	["tuft", Color(0.45, 0.7, 0.35), "flower"],      # Mossy Cellars
	["sprout", Color.WHITE, "flower"],               # Mushroom Grotto
	["tuft", Color(0.4, 0.72, 0.6), "flower"],       # Sunken Garden
	["pebble", Color(0.55, 0.42, 0.38), "ember"],    # Ember Forge
	["snow", Color.WHITE, "gem"],                    # Frost Hollow
	["pebble", Color(0.95, 0.85, 0.65), "flower"],   # Sandstone Ruins
	["tuft", Color(0.42, 0.62, 0.3), "flower"],      # Thorn Maze
	["pebble", Color(0.6, 0.65, 0.9), "gem"],        # Crystal Caverns
	["pebble", Color(0.62, 0.6, 0.58), "bone"],      # Bone Catacombs
	["pebble", Color(0.8, 0.82, 0.88), "flower"],    # Storm Ramparts
	["gear", Color.WHITE, "gear"],                   # Clockwork Workshop
	["paper", Color.WHITE, "paper"],                 # Shadow Library
	["tuft", Color(0.6, 0.85, 0.45), "flower"],      # Floating Isles
	["shell", Color.WHITE, "shell"],                 # Coral Depths
	["pebble", Color(0.75, 0.72, 0.72), "flower"],   # Ashen Barracks
	["reed", Color.WHITE, "flower"],                 # Poison Bog
	["pebble", Color(0.45, 0.35, 0.33), "ember"],    # Molten Core
	["star", Color.WHITE, "gem"],                    # Starlit Observatory
	["pebble", Color(0.95, 0.92, 0.9), "flower"],    # The Summit
]
static var _decor_tex: Texture2D = null

var ground_tile: Texture2D
var plaza_tile: Texture2D
## Paths (the plaza tile when there's none).
var path_tile: Texture2D = null
var area := 0
## What the tufts and flowers become, like a row of AREA_DECOR (for the
## fields); empty = the tower area's row.
var decor_cfg: Array = []
var bounds := Rect2()
## Shared with Ground: [center, radius, colour], [points, width, colour],
## [kind, pos, size, colour].
var plazas: Array = []
var paths: Array = []
var decos: Array = []


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	# Beyond the walls a little darker, then the floor itself.
	_fill(_rect(bounds.grow(400.0)), ground_tile, Color(0.6, 0.6, 0.66))
	_fill(_rect(bounds), ground_tile, Color.WHITE)
	for p in paths:
		_draw_path(p)
	for pl in plazas:
		_draw_plaza(pl)
	_draw_decor()


## A polygon filled with [param tex], lined up with the world so every fill
## of the same tile meets seamlessly.
func _fill(pts: PackedVector2Array, tex: Texture2D, mod: Color) -> void:
	if tex == null or pts.size() < 3:
		return
	var span := tex.get_size() * TILE_SCALE
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / span)
	draw_colored_polygon(pts, mod, uvs, tex)


func _rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _circle(c: Vector2, r: float, n: int = 72) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(c + Vector2.from_angle(TAU * float(i) / float(n)) * r)
	return pts


## A plaza: a darker kerb of the same stone, the plaza, a dark rim line.
func _draw_plaza(pl: Array) -> void:
	var c: Vector2 = pl[0]
	var r: float = pl[1]
	var n := 72
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		_fill(PackedVector2Array([c + Vector2.from_angle(a0) * (r - 1.0), c + Vector2.from_angle(a1) * (r - 1.0),
			c + Vector2.from_angle(a1) * (r + 10.0), c + Vector2.from_angle(a0) * (r + 10.0)]), plaza_tile, Color(0.66, 0.64, 0.7))
	_fill(_circle(c, r, n), plaza_tile, Color.WHITE)
	draw_arc(c, r + 10.0, 0.0, TAU, n, Color(0.08, 0.05, 0.08, 0.5), 2.5)
	draw_arc(c, r - 1.0, 0.0, TAU, n, Color(0.05, 0.03, 0.06, 0.35), 2.0)


## A path: a darker edge, then the path itself, round at every bend.
func _draw_path(p: Array) -> void:
	var pts: PackedVector2Array = p[0]
	var w: float = p[1]
	var tile := path_tile if path_tile != null else plaza_tile
	var edge := 20.0 if path_tile == null else 12.0
	for layer in [[w + edge, Color(0.66, 0.64, 0.7)], [w, Color.WHITE]]:
		var lw: float = layer[0]
		var mod: Color = layer[1]
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var side := (b - a).orthogonal().normalized() * lw * 0.5
			_fill(PackedVector2Array([a + side, b + side, b - side, a - side]), tile, mod)
		for i in range(1, pts.size() - 1):
			_fill(_circle(pts[i], lw * 0.5, 24), tile, mod)


func _draw_decor() -> void:
	if _decor_tex == null:
		_decor_tex = load("res://assets/sprites/tiles/decor.png") as Texture2D
		if _decor_tex == null:
			return
	var cfg: Array = decor_cfg if not decor_cfg.is_empty() else AREA_DECOR[clampi(area, 0, AREA_DECOR.size() - 1)]
	for d in decos:
		var kind := str(d[0])
		var pos: Vector2 = d[1]
		var col: Color = d[3]
		var pick := int(absf(pos.x * 7.0 + pos.y * 13.0)) % 2
		if kind == "tuft":
			_decor_one(str(cfg[0]), pos, cfg[1], pick)
		elif kind == "flower":
			var fk := str(cfg[2])
			if fk == "flower":
				_decor_at("flower_stem", pos + Vector2(0.0, 4.0), Color.WHITE)
				_decor_at("flower", pos, col.lightened(0.15))
				_decor_at("flower_c", pos, Color.WHITE)
			elif fk == "gem" or fk == "shell" or fk == "gear":
				_decor_at(fk, pos, col.lightened(0.35))
			elif fk == "bone":
				# Only some: a floor of bones everywhere is too busy.
				if pick == 0:
					_decor_at("bone", pos, Color.WHITE)
			else:
				_decor_one(fk, pos, Color.WHITE, pick)


## Tufts and pebbles come in two shapes.
func _decor_one(kind: String, pos: Vector2, tint: Color, pick: int) -> void:
	if kind == "tuft" or kind == "pebble":
		kind += "_a" if pick == 0 else "_b"
	_decor_at(kind, pos, tint)


## One decoration standing at [param pos] (its bottom middle).
func _decor_at(kind: String, pos: Vector2, tint: Color) -> void:
	if not DECOR.has(kind):
		return
	var r: Array = DECOR[kind]
	var size := Vector2(float(r[2]), float(r[3])) * TILE_SCALE
	draw_texture_rect_region(_decor_tex, Rect2(pos - Vector2(size.x * 0.5, size.y), size), Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), tint)
