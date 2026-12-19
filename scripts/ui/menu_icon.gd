class_name MenuIcon
## The menu rail's little drawn icons, one per tab (see GameMenu.RailTab).


static func draw_icon(ci: CanvasItem, id: String, c: Vector2, col: Color, accent: Color) -> void:
	match id:
		"status":
			_bust(ci, c, 1.0, col)
			_star(ci, c + Vector2(12.0, -10.0), 5.0, accent)
		"skills":
			_star(ci, c, 13.0, accent)
			_star(ci, c + Vector2(-12.0, 9.0), 4.0, col)
			_star(ci, c + Vector2(12.0, -10.0), 3.5, col)
		"party":
			_bust(ci, c + Vector2(-8.0, 1.0), 0.8, col)
			_bust(ci, c + Vector2(8.0, -1.0), 0.8, accent)
		"equip", "items":
			_bag(ci, c, col, accent)
		"cards":
			_card(ci, c + Vector2(-5.0, 1.0), -0.25, col, col)
			_card(ci, c + Vector2(5.0, -1.0), 0.18, col, accent)
		"settings":
			_gear(ci, c, col, accent)
		_:
			ci.draw_circle(c, 13.0, accent)
			ci.draw_arc(c, 13.0, 0.0, TAU, 24, col, 2.0, true)
			var font := ThemeDB.fallback_font
			ci.draw_string(font, c + Vector2(-13.0, 7.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 26.0, 20, col)


static func _bust(ci: CanvasItem, c: Vector2, k: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(0.0, -7.0) * k, 6.5 * k, col)
	var body := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		body.append(c + Vector2(cos(a) * 12.0, 13.0 + sin(a) * 11.0) * k)
	ci.draw_colored_polygon(body, col)


static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := PI * 0.5 * float(i) * 0.5 - PI * 0.5
		var rr := r if i % 2 == 0 else r * 0.38
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)


static func _bag(ci: CanvasItem, c: Vector2, col: Color, accent: Color) -> void:
	ci.draw_arc(c + Vector2(0.0, -6.0), 9.0, PI, TAU, 12, col, 3.0, true)
	var body := StyleBoxFlat.new()
	body.bg_color = col
	body.set_corner_radius_all(5)
	ci.draw_style_box(body, Rect2(c + Vector2(-13.0, -6.0), Vector2(26.0, 20.0)))
	var flap := StyleBoxFlat.new()
	flap.bg_color = col.darkened(0.25)
	flap.corner_radius_top_left = 5
	flap.corner_radius_top_right = 5
	flap.corner_radius_bottom_left = 8
	flap.corner_radius_bottom_right = 8
	ci.draw_style_box(flap, Rect2(c + Vector2(-13.0, -6.0), Vector2(26.0, 10.0)))
	ci.draw_rect(Rect2(c + Vector2(-3.0, 1.0), Vector2(6.0, 6.0)), accent)


static func _card(ci: CanvasItem, c: Vector2, angle: float, col: Color, mark: Color) -> void:
	var xf := Transform2D(angle, c)
	var r := PackedVector2Array([xf * Vector2(-8.0, -12.0), xf * Vector2(8.0, -12.0), xf * Vector2(8.0, 12.0), xf * Vector2(-8.0, 12.0)])
	ci.draw_colored_polygon(r, col.darkened(0.15))
	var edge := r.duplicate()
	edge.append(r[0])
	ci.draw_polyline(edge, col, 2.0, true)
	ci.draw_circle(xf * Vector2.ZERO, 4.0, mark)


static func _gear(ci: CanvasItem, c: Vector2, col: Color, accent: Color) -> void:
	for i in 8:
		var a := TAU * float(i) / 8.0
		var d := Vector2(cos(a), sin(a))
		var tooth := PackedVector2Array([
			c + d * 9.0 + d.orthogonal() * 3.5, c + d * 15.0 + d.orthogonal() * 3.0,
			c + d * 15.0 - d.orthogonal() * 3.0, c + d * 9.0 - d.orthogonal() * 3.5,
		])
		ci.draw_colored_polygon(tooth, col)
	ci.draw_circle(c, 11.0, col)
	ci.draw_circle(c, 4.5, accent)
