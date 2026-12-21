class_name ActionIcon
## Drawn icons for the touch buttons: attack, roll, potion, talk, menu and
## each active skill (see TouchControls). [param k] scales them (1.0 fits a
## button of radius about 40).

const SKILLS := {
	"bash": "sword", "whirl": "spin", "guard": "shield",
	"fire_bolt": "flame", "frost_nova": "snow", "thunderstorm": "bolt",
	"double_shot": "arrows", "arrow_rain": "rain", "charge_arrow": "bow",
	"heal": "cross", "holy_light": "sun", "blessing": "wings",
	"envenom": "drop", "cloak": "hood", "backstab": "dagger",
}


static func for_action(action: String, skill_id: String) -> String:
	match action:
		"attack":
			return "sword"
		"dodge":
			return "roll"
		"potion":
			return "potion"
		"interact":
			return "talk"
		"menu":
			return "book"
	return str(SKILLS.get(skill_id, "star"))


static func draw(ci: CanvasItem, kind: String, c: Vector2, k: float, col: Color) -> void:
	match kind:
		"sword":
			_sword(ci, c, k, col, 1.0)
		"dagger":
			_sword(ci, c, k * 0.75, col, 0.7)
		"roll":
			ci.draw_arc(c, 14.0 * k, -PI * 0.15, PI * 1.35, 20, col, 4.0 * k, true)
			var tip := c + Vector2(cos(PI * 1.35), sin(PI * 1.35)) * 14.0 * k
			_arrowhead(ci, tip, Vector2(1.0, -0.6).normalized(), k, col)
			ci.draw_line(c + Vector2(-20.0, 18.0) * k, c + Vector2(-8.0, 18.0) * k, Color(col, col.a * 0.6), 2.5 * k, true)
			ci.draw_line(c + Vector2(-24.0, 12.0) * k, c + Vector2(-14.0, 12.0) * k, Color(col, col.a * 0.4), 2.5 * k, true)
		"potion":
			var body := PackedVector2Array()
			for i in 17:
				var a := -PI * 0.1 + PI * 1.2 * float(i) / 16.0
				body.append(c + Vector2(cos(a), sin(a) * 0.95) * 12.0 * k + Vector2(0.0, 5.0) * k)
			body.append(c + Vector2(-5.0, -8.0) * k)
			body.append(c + Vector2(5.0, -8.0) * k)
			ci.draw_colored_polygon(body, Color(0.92, 0.3, 0.32, col.a))
			ci.draw_rect(Rect2(c + Vector2(-5.0, -15.0) * k, Vector2(10.0, 8.0) * k), col)
			ci.draw_rect(Rect2(c + Vector2(-6.0, -18.0) * k, Vector2(12.0, 4.0) * k), Color(0.7, 0.5, 0.3, col.a))
			ci.draw_circle(c + Vector2(-4.0, 3.0) * k, 2.5 * k, Color(1.0, 1.0, 1.0, 0.6 * col.a))
		"talk":
			var bubble := StyleBoxFlat.new()
			bubble.bg_color = col
			bubble.set_corner_radius_all(int(8.0 * k))
			ci.draw_style_box(bubble, Rect2(c + Vector2(-15.0, -13.0) * k, Vector2(30.0, 21.0) * k))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-8.0, 6.0) * k, c + Vector2(-12.0, 15.0) * k, c + Vector2(0.0, 7.0) * k]), col)
			for i in 3:
				ci.draw_circle(c + Vector2(-7.0 + float(i) * 7.0, -2.5) * k, 2.0 * k, Color(0.25, 0.16, 0.08, col.a))
		"book":
			ci.draw_rect(Rect2(c + Vector2(-13.0, -10.0) * k, Vector2(12.0, 20.0) * k), col)
			ci.draw_rect(Rect2(c + Vector2(1.0, -10.0) * k, Vector2(12.0, 20.0) * k), col)
			ci.draw_line(c + Vector2(0.0, -11.0) * k, c + Vector2(0.0, 11.0) * k, Color(0.25, 0.16, 0.08, col.a), 2.0 * k)
			for i in 3:
				var y := -5.0 + float(i) * 5.0
				ci.draw_line(c + Vector2(-10.0, y) * k, c + Vector2(-4.0, y) * k, Color(0.25, 0.16, 0.08, 0.6 * col.a), 1.0)
				ci.draw_line(c + Vector2(4.0, y) * k, c + Vector2(10.0, y) * k, Color(0.25, 0.16, 0.08, 0.6 * col.a), 1.0)
		"spin":
			for i in 3:
				var a0 := TAU * float(i) / 3.0
				ci.draw_arc(c, 14.0 * k, a0, a0 + 1.5, 10, col, 3.5 * k, true)
				var tip := c + Vector2(cos(a0 + 1.5), sin(a0 + 1.5)) * 14.0 * k
				_arrowhead(ci, tip, Vector2(cos(a0 + 1.5 + PI * 0.5), sin(a0 + 1.5 + PI * 0.5)), k * 0.8, col)
			_sword(ci, c, k * 0.45, col, 1.0)
		"shield":
			var sh := PackedVector2Array([c + Vector2(-13.0, -14.0) * k, c + Vector2(13.0, -14.0) * k, c + Vector2(13.0, 0.0) * k, c + Vector2(0.0, 16.0) * k, c + Vector2(-13.0, 0.0) * k])
			ci.draw_colored_polygon(sh, col)
			ci.draw_line(c + Vector2(0.0, -11.0) * k, c + Vector2(0.0, 11.0) * k, Color(0.45, 0.28, 0.14, col.a), 2.5 * k)
			ci.draw_line(c + Vector2(-10.0, -4.0) * k, c + Vector2(10.0, -4.0) * k, Color(0.45, 0.28, 0.14, col.a), 2.5 * k)
		"flame":
			_flame(ci, c + Vector2(0.0, 2.0) * k, 1.0 * k, Color(1.0, 0.55, 0.2, col.a))
			_flame(ci, c + Vector2(0.0, 6.0) * k, 0.55 * k, Color(1.0, 0.9, 0.45, col.a))
		"snow":
			for i in 3:
				var a := PI * float(i) / 3.0
				var d := Vector2(cos(a), sin(a)) * 15.0 * k
				ci.draw_line(c - d, c + d, Color(0.75, 0.92, 1.0, col.a), 3.0 * k, true)
				for s in [-1.0, 1.0]:
					var p: Vector2 = c + d * 0.6 * s
					var n := d.normalized().orthogonal() * 5.0 * k
					ci.draw_line(p, p + d.normalized() * 4.0 * k * s + n, Color(0.75, 0.92, 1.0, col.a), 2.0 * k, true)
					ci.draw_line(p, p + d.normalized() * 4.0 * k * s - n, Color(0.75, 0.92, 1.0, col.a), 2.0 * k, true)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(3.0, -17.0) * k, c + Vector2(-9.0, 2.0) * k, c + Vector2(-1.0, 2.0) * k, c + Vector2(-4.0, 17.0) * k, c + Vector2(9.0, -3.0) * k, c + Vector2(1.0, -3.0) * k]), Color(1.0, 0.9, 0.35, col.a))
		"arrows":
			for off in [-6.0, 6.0]:
				var a := c + Vector2(-14.0, 10.0 + off) * k
				var b := c + Vector2(12.0, -12.0 + off) * k
				ci.draw_line(a, b, col, 2.5 * k, true)
				_arrowhead(ci, b, (b - a).normalized(), k * 0.8, col)
		"rain":
			for i in 4:
				var x := -12.0 + float(i) * 8.0
				var top := c + Vector2(x, -15.0 + float(i % 2) * 5.0) * k
				var bot := top + Vector2(0.0, 20.0) * k
				ci.draw_line(top, bot, col, 2.0 * k, true)
				_arrowhead(ci, bot, Vector2.DOWN, k * 0.6, col)
		"bow":
			ci.draw_arc(c + Vector2(-4.0, 0.0) * k, 16.0 * k, -PI * 0.42, PI * 0.42, 16, col, 3.0 * k, true)
			var t1 := c + Vector2(-4.0, 0.0) * k + Vector2(cos(-PI * 0.42), sin(-PI * 0.42)) * 16.0 * k
			var t2 := c + Vector2(-4.0, 0.0) * k + Vector2(cos(PI * 0.42), sin(PI * 0.42)) * 16.0 * k
			ci.draw_line(t1, c + Vector2(-10.0, 0.0) * k, Color(col, 0.7 * col.a), 1.5, true)
			ci.draw_line(t2, c + Vector2(-10.0, 0.0) * k, Color(col, 0.7 * col.a), 1.5, true)
			ci.draw_line(c + Vector2(-10.0, 0.0) * k, c + Vector2(16.0, 0.0) * k, col, 2.0 * k, true)
			_arrowhead(ci, c + Vector2(16.0, 0.0) * k, Vector2.RIGHT, k * 0.8, col)
		"cross":
			var g := Color(0.55, 1.0, 0.6, col.a)
			ci.draw_rect(Rect2(c + Vector2(-4.5, -14.0) * k, Vector2(9.0, 28.0) * k), g)
			ci.draw_rect(Rect2(c + Vector2(-14.0, -4.5) * k, Vector2(28.0, 9.0) * k), g)
		"sun":
			var y := Color(1.0, 0.95, 0.6, col.a)
			ci.draw_circle(c, 7.0 * k, y)
			for i in 8:
				var a := TAU * float(i) / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 10.0 * k, c + Vector2(cos(a), sin(a)) * 16.0 * k, y, 2.5 * k, true)
		"wings":
			for s in [-1.0, 1.0]:
				var w := PackedVector2Array([c + Vector2(2.0 * s, 2.0) * k, c + Vector2(16.0 * s, -12.0) * k, c + Vector2(13.0 * s, -2.0) * k, c + Vector2(17.0 * s, 0.0) * k, c + Vector2(11.0 * s, 6.0) * k, c + Vector2(13.0 * s, 9.0) * k, c + Vector2(4.0 * s, 8.0) * k])
				ci.draw_colored_polygon(w, col)
			ci.draw_circle(c + Vector2(0.0, 3.0) * k, 3.5 * k, Color(1.0, 0.9, 0.5, col.a))
		"drop":
			var dp := PackedVector2Array()
			for i in 15:
				var a := -PI * 0.1 + PI * 1.2 * float(i) / 14.0
				dp.append(c + Vector2(cos(a), sin(a)) * 10.0 * k + Vector2(0.0, 5.0) * k)
			dp.append(c + Vector2(0.0, -16.0) * k)
			ci.draw_colored_polygon(dp, Color(0.55, 0.9, 0.35, col.a))
			ci.draw_circle(c + Vector2(-3.0, 5.0) * k, 2.0 * k, Color(1.0, 1.0, 1.0, 0.5 * col.a))
		"hood":
			var hd := PackedVector2Array()
			for i in 13:
				var a := PI * 0.85 + PI * 1.3 * float(i) / 12.0
				hd.append(c + Vector2(cos(a) * 14.0, sin(a) * 14.0 + 2.0) * k)
			ci.draw_colored_polygon(hd, col)
			DrawUtil.ellipse(ci, c + Vector2(0.0, 4.0) * k, 8.0 * k, 7.0 * k, Color(0.08, 0.06, 0.1, col.a))
			ci.draw_circle(c + Vector2(-3.0, 4.0) * k, 1.4 * k, Color(0.7, 0.9, 1.0, col.a))
			ci.draw_circle(c + Vector2(3.0, 4.0) * k, 1.4 * k, Color(0.7, 0.9, 1.0, col.a))
		_:
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + TAU * float(i) / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (14.0 if i % 2 == 0 else 6.0) * k)
			ci.draw_colored_polygon(pts, col)


static func _sword(ci: CanvasItem, c: Vector2, k: float, col: Color, blade: float) -> void:
	var d := Vector2(1.0, -1.0).normalized()
	var n := d.orthogonal()
	var hilt := c - d * 6.0 * k
	var tip := c + d * 17.0 * k * blade
	ci.draw_colored_polygon(PackedVector2Array([hilt + n * 3.0 * k, tip, hilt - n * 3.0 * k]), col)
	ci.draw_line(hilt + n * 8.0 * k, hilt - n * 8.0 * k, Color(0.85, 0.65, 0.3, col.a), 3.0 * k, true)
	ci.draw_line(hilt, hilt - d * 9.0 * k, Color(0.55, 0.35, 0.18, col.a), 3.5 * k, true)
	ci.draw_circle(hilt - d * 10.0 * k, 2.5 * k, Color(0.85, 0.65, 0.3, col.a))


static func _arrowhead(ci: CanvasItem, tip: Vector2, dir: Vector2, k: float, col: Color) -> void:
	var n := dir.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([tip + dir * 5.0 * k, tip - dir * 4.0 * k + n * 5.0 * k, tip - dir * 4.0 * k - n * 5.0 * k]), col)


static func _flame(ci: CanvasItem, c: Vector2, k: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * float(i) / 12.0
		pts.append(c + Vector2(cos(a) * 10.0, sin(a) * 9.0) * k)
	pts.append(c + Vector2(-8.0, -8.0) * k)
	pts.append(c + Vector2(-3.0, -12.0) * k)
	pts.append(c + Vector2(0.0, -22.0) * k)
	pts.append(c + Vector2(4.0, -11.0) * k)
	pts.append(c + Vector2(9.0, -6.0) * k)
	ci.draw_colored_polygon(pts, col)
