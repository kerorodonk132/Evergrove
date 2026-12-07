class_name Weather
extends Node2D
## Light particles drifting over a biome (snow, embers, spores...). They are
## drawn only around the camera, so the cost is the same on any map size.

const COUNT := 46

var kind := "motes"
var _pts: Array = []
var _t := 0.0


func _ready() -> void:
	z_index = 40
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	for i in COUNT:
		_pts.append([rng.randf(), rng.randf(), rng.randf_range(0.6, 1.4), rng.randf() * TAU])


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var view: Rect2 = Fx.view_rect
	if view.size == Vector2.ZERO:
		return
	var area := view.grow(40.0)
	for p in _pts:
		var fx: float = p[0]
		var fy: float = p[1]
		var sc: float = p[2]
		var ph: float = p[3]
		var v := _velocity(sc)
		var x := fposmod(fx * area.size.x + v.x * _t + sin(_t * 0.9 + ph) * 14.0, area.size.x)
		var y := fposmod(fy * area.size.y + v.y * _t, area.size.y)
		var pos := area.position + Vector2(x, y)
		_draw_one(pos, sc, ph)


func _velocity(sc: float) -> Vector2:
	match kind:
		"snow":
			return Vector2(-8.0, 40.0) * sc
		"embers", "sparks":
			return Vector2(6.0, -45.0) * sc
		"bubbles":
			return Vector2(0.0, -30.0) * sc
		"rain":
			return Vector2(-60.0, 420.0) * sc
		"leaves":
			return Vector2(22.0, 26.0) * sc
		"dust", "ash":
			return Vector2(28.0, 6.0) * sc
		"spores":
			return Vector2(4.0, -12.0) * sc
	return Vector2(3.0, -8.0) * sc


func _draw_one(pos: Vector2, sc: float, ph: float) -> void:
	var tw := 0.5 + 0.5 * sin(_t * 2.0 + ph * 3.0)
	match kind:
		"snow":
			draw_circle(pos, 2.2 * sc, Color(1.0, 1.0, 1.0, 0.85))
		"embers":
			draw_circle(pos, 2.0 * sc, Color(1.0, 0.6, 0.2, 0.5 + 0.4 * tw))
		"sparks":
			draw_line(pos, pos + Vector2(2.0, 4.0) * sc, Color(1.0, 0.85, 0.4, 0.4 + 0.5 * tw), 1.5)
		"bubbles":
			draw_arc(pos, 3.0 * sc, 0.0, TAU, 10, Color(0.8, 0.95, 1.0, 0.6), 1.2)
		"rain":
			draw_line(pos, pos + Vector2(-2.0, 14.0) * sc, Color(0.75, 0.85, 1.0, 0.45), 1.2)
		"leaves":
			var a := _t * 2.0 + ph
			draw_line(pos - Vector2.from_angle(a) * 3.0 * sc, pos + Vector2.from_angle(a) * 3.0 * sc, Color(0.55, 0.75, 0.35, 0.8), 2.5)
		"dust":
			draw_circle(pos, 1.6 * sc, Color(0.95, 0.85, 0.6, 0.35))
		"ash":
			draw_circle(pos, 1.8 * sc, Color(0.7, 0.68, 0.7, 0.45))
		"spores":
			draw_circle(pos, 2.4 * sc, Color(0.8, 0.95, 0.5, 0.25 + 0.35 * tw))
		"sparkles":
			var s := 3.0 * sc * tw
			var c := Color(1.0, 0.95, 0.75, 0.8 * tw)
			draw_line(pos - Vector2(s, 0.0), pos + Vector2(s, 0.0), c, 1.5)
			draw_line(pos - Vector2(0.0, s), pos + Vector2(0.0, s), c, 1.5)
		"stars":
			draw_circle(pos, 1.5 * sc, Color(1.0, 1.0, 0.85, 0.3 + 0.6 * tw))
		_:
			draw_circle(pos, 2.0 * sc, Color(0.85, 0.75, 1.0, 0.2 + 0.35 * tw))
