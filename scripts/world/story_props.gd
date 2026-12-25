class_name StoryProps
## Small things drawn for story scenes (see Main._cold_open, Main._prologue):
## Pim's potion cart, Mira's lantern and the tower's light around you.


## Pim's cart: a wooden box on two wheels, full of potions. tip() knocks it
## over and spills them.
class Cart:
	extends Node2D

	var tipped := 0.0

	func _ready() -> void:
		z_index = 1

	func tip() -> void:
		var tw := create_tween()
		tw.tween_property(self, "tipped", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(self, "rotation", 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.finished.connect(queue_redraw)
		Fx.burst(global_position + Vector2(10.0, 4.0), Color(1.0, 0.4, 0.55), 34.0, 0.45)
		Fx.burst(global_position + Vector2(-6.0, 8.0), Color(0.45, 0.65, 1.0), 26.0, 0.4)

	func _process(_delta: float) -> void:
		if tipped > 0.0 and tipped < 1.0:
			queue_redraw()

	func _draw() -> void:
		var wood := Color(0.55, 0.36, 0.2)
		DrawUtil.shadow(self, Vector2(0.0, 14.0), 26.0)
		# Wheels, then the box with its handles.
		for x in [-14.0, 14.0]:
			draw_circle(Vector2(x, 10.0), 7.0, DrawUtil.OUTLINE)
			draw_circle(Vector2(x, 10.0), 5.0, Color(0.38, 0.25, 0.14))
		var box := Rect2(-22.0, -12.0, 44.0, 20.0)
		draw_rect(box, wood)
		draw_rect(box, DrawUtil.OUTLINE, false, 2.0)
		draw_line(Vector2(22.0, -6.0), Vector2(36.0, -10.0), DrawUtil.OUTLINE, 3.0)
		# Potions standing in the box (gone once it's tipped over).
		if tipped < 0.5:
			var cols := [Color(1.0, 0.4, 0.55), Color(0.45, 0.65, 1.0), Color(1.0, 0.4, 0.55), Color(0.5, 0.9, 0.5)]
			for i in cols.size():
				var p := Vector2(-15.0 + 10.0 * float(i), -16.0)
				draw_circle(p, 4.0, DrawUtil.OUTLINE)
				draw_circle(p, 3.0, cols[i])
				draw_rect(Rect2(p.x - 1.5, p.y - 7.0, 3.0, 4.0), Color(0.8, 0.75, 0.65))
		else:
			for i in 5:
				var q := Vector2(-20.0 + 9.0 * float(i), 18.0 + 3.0 * float(i % 2))
				draw_circle(q, 2.5, Color(1.0, 0.45, 0.6) if i % 2 == 0 else Color(0.5, 0.7, 1.0))


## Mira's lantern, with a warm light around it (a 2D light: the night scene
## darkens everything else).
class Lantern:
	extends Node2D

	var age := 0.0
	var light: PointLight2D

	func _ready() -> void:
		z_index = 2
		light = PointLight2D.new()
		light.texture = StoryProps.glow_texture()
		light.texture_scale = 1.9
		light.color = Color(1.0, 0.78, 0.45)
		light.energy = 1.2
		add_child(light)

	func _process(delta: float) -> void:
		age += delta
		light.energy = 1.15 + 0.08 * sin(age * 7.0)
		queue_redraw()

	func _draw() -> void:
		draw_line(Vector2(0.0, -14.0), Vector2(0.0, -8.0), DrawUtil.OUTLINE, 1.5)
		draw_rect(Rect2(-5.0, -8.0, 10.0, 12.0), DrawUtil.OUTLINE)
		draw_rect(Rect2(-3.5, -6.5, 7.0, 9.0), Color(1.0, 0.85 + 0.1 * sin(age * 9.0), 0.45))


## A violet shield flaring up around you: the tower catching part of a
## spell (Wren's, from your left, in the opening).
class Shield:
	extends Node2D

	const LIFE := 0.75
	var age := 0.0

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		age += delta
		if age >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := age / LIFE
		var a := 1.0 - t
		var c := Vector2(0.0, -8.0)
		var r := 26.0 + 7.0 * t
		DrawUtil.ellipse(self, c, r, r * 0.95, Color(0.62, 0.42, 1.0, 0.3 * a))
		draw_arc(c, r, 0.0, TAU, 48, Color(0.86, 0.74, 1.0, a), 3.0, true)
		# Cracks where the spell struck.
		for i in 5:
			var ang := PI * 0.8 + float(i) * 0.16
			var d := Vector2(cos(ang), sin(ang))
			draw_line(c + d * r, c + d * (r - 8.0 - 3.0 * float(i % 2)), Color(1.0, 0.95, 1.0, a), 2.0, true)


## The tower's violet light, flickering around you for a moment.
class Glow:
	extends Node2D

	const LIFE := 1.6
	var age := 0.0

	func _ready() -> void:
		z_index = 3

	func _process(delta: float) -> void:
		age += delta
		if age >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := age / LIFE
		var flicker := 0.55 + 0.45 * absf(sin(age * 23.0))
		var a := (1.0 - t) * flicker
		DrawUtil.ellipse(self, Vector2(0.0, -6.0), 30.0 + 10.0 * t, 26.0 + 8.0 * t, Color(0.62, 0.42, 1.0, 0.22 * a))
		draw_arc(Vector2(0.0, -6.0), 24.0 + 16.0 * t, 0.0, TAU, 40, Color(0.78, 0.6, 1.0, 0.8 * a), 2.0, true)


static var _glow_tex: GradientTexture2D = null


## A soft round light, shared by the story lights.
static func glow_texture() -> GradientTexture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 128
		_glow_tex.height = 128
	return _glow_tex
