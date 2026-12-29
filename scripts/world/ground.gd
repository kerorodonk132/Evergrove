class_name Ground
extends Node2D
## Draws the floor of a map: base colour, paths, plazas and small decorations.
## The hundreds of grass tufts, flowers and patches are baked into BakedMesh
## chunks, so each chunk is one draw call and chunks off screen are skipped.
## Paths and plazas are baked too (one draw call for all of them).

## Size of one decoration chunk, in pixels.
const CHUNK := 512.0

var bounds := Rect2(0.0, 0.0, 1000.0, 1000.0)
var base_color := Color(0.42, 0.68, 0.36)
## Each path: [PackedVector2Array points, float width, Color]
var paths: Array = []
## Each plaza: [Vector2 center, float radius, Color]
var plazas: Array = []
## Each deco: [String kind, Vector2 pos, float size, Color]
var decos: Array = []
## A painted pixel-art floor for this map (the town has one). In the sprite
## look it is shown instead of the drawn paths, plazas and flowers.
var pixel_texture: Texture2D = null
var _pixel: Sprite2D = null
## Tiled pixel-art floor (the tower's areas): ground and plaza tiles, and
## which area (for its decorations). Shown in the sprite look.
var tile_ground: Texture2D = null
var tile_plaza: Texture2D = null
var tile_area := 0
var _floor: PixelFloor = null
## Solid blocks cut out of a tower room (see RoomShape): drawn dark like the
## ground outside the room.
var holes: Array = []


func _ready() -> void:
	z_index = -20
	_bake()


func _bake() -> void:
	# Layers, bottom to top: grass (-2), grass patches (-1), paths and plazas
	# (this node, 0), tufts and flowers (+1).
	var base := BakedMesh.new()
	base.name = "Grass"
	base.z_index = -2
	base.add_rect(bounds.grow(400.0), base_color.darkened(0.35))
	base.add_rect(bounds, base_color)
	add_child(base)
	_bake_roads()
	var under := {}
	var over := {}
	for d in decos:
		var kind := str(d[0])
		var pos: Vector2 = d[1]
		var sz: float = d[2]
		var col: Color = d[3]
		var key := Vector2i(floori(pos.x / CHUNK), floori(pos.y / CHUNK))
		if kind == "patch":
			_chunk(under, key, -1).add_ellipse(pos, sz, sz * 0.6, col, 20)
		elif kind == "tuft":
			var t := _chunk(over, key, 1)
			t.add_line(pos, pos + Vector2(-3.0, -6.0) * sz, 2.0, col)
			t.add_line(pos, pos + Vector2(0.0, -8.0) * sz, 2.0, col)
			t.add_line(pos, pos + Vector2(3.0, -6.0) * sz, 2.0, col)
		elif kind == "flower":
			var f := _chunk(over, key, 1)
			for i in 5:
				var a := TAU * float(i) / 5.0
				f.add_ellipse(pos + Vector2.from_angle(a) * 2.6 * sz, 2.0 * sz, 2.0 * sz, col, 8)
			f.add_ellipse(pos, 1.6 * sz, 1.6 * sz, Color(1.0, 0.92, 0.4), 8)
	if not holes.is_empty():
		var hm := BakedMesh.new()
		hm.name = "Holes"
		hm.z_index = 1
		for h in holes:
			var hr: Rect2 = h
			hm.add_rect(hr.grow(4.0), base_color.darkened(0.55))
			hm.add_rect(hr, base_color.darkened(0.35))
		add_child(hm)
	if pixel_texture != null:
		_pixel = Sprite2D.new()
		_pixel.name = "Painted"
		_pixel.texture = pixel_texture
		_pixel.centered = false
		_pixel.position = bounds.position
		_pixel.scale = Vector2(PropSprites.SCALE, PropSprites.SCALE)
		_pixel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_pixel.z_index = 1
		add_child(_pixel)
	if tile_ground != null:
		_floor = PixelFloor.new()
		_floor.name = "PixelFloor"
		_floor.ground_tile = tile_ground
		_floor.plaza_tile = tile_plaza if tile_plaza != null else tile_ground
		_floor.area = tile_area
		_floor.bounds = bounds
		_floor.plazas = plazas
		_floor.paths = paths
		_floor.decos = decos
		_floor.holes = holes
		_floor.z_index = 1
		add_child(_floor)
	refresh_look()


## Shows the painted floor in the sprite look, the drawn one otherwise (the
## dark grass beyond the map's edge stays either way).
func refresh_look() -> void:
	if _pixel == null and _floor == null:
		return
	var painted := PropSprites.on()
	for c in get_children():
		if c == _pixel or c == _floor:
			(c as CanvasItem).visible = painted
		elif c.name != "Grass" and c is CanvasItem:
			(c as CanvasItem).visible = not painted


## Paths (a darker edge, then the path, round at every bend) and plazas
## (a rim, the stone, three faint rings), all in one mesh.
func _bake_roads() -> void:
	if paths.is_empty() and plazas.is_empty():
		return
	var m := BakedMesh.new()
	m.name = "Roads"
	m.z_index = 0
	for p in paths:
		var pts: PackedVector2Array = p[0]
		var w: float = p[1]
		var c: Color = p[2]
		for layer in [[w + 8.0, c.darkened(0.12)], [w, c]]:
			var lw: float = layer[0]
			var lc: Color = layer[1]
			for i in range(pts.size() - 1):
				m.add_line(pts[i], pts[i + 1], lw, lc)
			for pt in pts:
				m.add_ellipse(pt, lw * 0.5, lw * 0.5, lc, 24)
	for pl in plazas:
		var center: Vector2 = pl[0]
		var r: float = pl[1]
		var pc: Color = pl[2]
		m.add_ellipse(center, r + 6.0, r + 6.0, pc.darkened(0.15), 72)
		m.add_ellipse(center, r, r, pc, 72)
		for i in 3:
			m.add_ring(center, r * (0.35 + 0.22 * float(i)), 2.0, pc.darkened(0.07), 64)
	add_child(m)


func _chunk(layer: Dictionary, key: Vector2i, z: int) -> BakedMesh:
	if layer.has(key):
		return layer[key]
	var m := BakedMesh.new()
	m.z_index = z
	layer[key] = m
	add_child(m)
	return m


func add_path(points: PackedVector2Array, width: float, color: Color) -> void:
	paths.append([points, width, color])


func add_plaza(center: Vector2, r: float, color: Color) -> void:
	plazas.append([center, r, color])


func scatter_decor(rng: RandomNumberGenerator, count: int, flower_colors: Array) -> void:
	for i in count:
		var pos := Vector2(
			rng.randf_range(bounds.position.x, bounds.end.x),
			rng.randf_range(bounds.position.y, bounds.end.y))
		var roll := rng.randf()
		if roll < 0.55:
			decos.append(["tuft", pos, rng.randf_range(0.8, 1.3), base_color.darkened(0.18)])
		elif roll < 0.85:
			var fc: Color = flower_colors[rng.randi_range(0, flower_colors.size() - 1)]
			decos.append(["flower", pos, rng.randf_range(0.8, 1.2), fc])
		else:
			decos.append(["patch", pos, rng.randf_range(20.0, 60.0), base_color.lightened(0.06)])
