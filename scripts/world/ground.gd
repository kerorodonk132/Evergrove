class_name Ground
extends Node2D
## Draws the floor of a map once: base colour, paths, plazas and small decorations.

var bounds := Rect2(0.0, 0.0, 1000.0, 1000.0)
var base_color := Color(0.42, 0.68, 0.36)
## Each path: [PackedVector2Array points, float width, Color]
var paths: Array = []
## Each plaza: [Vector2 center, float radius, Color]
var plazas: Array = []
## Each deco: [String kind, Vector2 pos, float size, Color]
var decos: Array = []


func _ready() -> void:
	z_index = -20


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


func _draw() -> void:
	draw_rect(bounds.grow(400.0), base_color.darkened(0.35))
	draw_rect(bounds, base_color)
	for d in decos:
		if str(d[0]) == "patch":
			DrawUtil.ellipse(self, d[1], float(d[2]), float(d[2]) * 0.6, d[3])
	for p in paths:
		var pts: PackedVector2Array = p[0]
		var w: float = p[1]
		var c: Color = p[2]
		draw_polyline(pts, c.darkened(0.12), w + 8.0, true)
		for pt in pts:
			draw_circle(pt, (w + 8.0) * 0.5, c.darkened(0.12))
		draw_polyline(pts, c, w, true)
		for pt in pts:
			draw_circle(pt, w * 0.5, c)
	for pl in plazas:
		var center: Vector2 = pl[0]
		var r: float = pl[1]
		var pc: Color = pl[2]
		draw_circle(center, r + 6.0, pc.darkened(0.15))
		draw_circle(center, r, pc)
		for i in 3:
			draw_arc(center, r * (0.35 + 0.22 * float(i)), 0.0, TAU, 48, pc.darkened(0.07), 2.0, true)
	for d in decos:
		var kind := str(d[0])
		var pos: Vector2 = d[1]
		var sz: float = d[2]
		var col: Color = d[3]
		if kind == "tuft":
			draw_line(pos, pos + Vector2(-3.0, -6.0) * sz, col, 2.0, true)
			draw_line(pos, pos + Vector2(0.0, -8.0) * sz, col, 2.0, true)
			draw_line(pos, pos + Vector2(3.0, -6.0) * sz, col, 2.0, true)
		elif kind == "flower":
			for i in 5:
				var a := TAU * float(i) / 5.0
				draw_circle(pos + Vector2.from_angle(a) * 2.6 * sz, 2.0 * sz, col)
			draw_circle(pos, 1.6 * sz, Color(1.0, 0.92, 0.4))
