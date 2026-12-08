class_name MonsterLook
extends RefCounted
## Draws the tower's new monsters from parts (a body, eyes and extras like
## wings, horns or legs), so 220 monsters can each look different without a
## hand-written drawing function each. Called from Monster._draw.
##
## Bodies: slime, round, oval, tall, shell, spiky, square, ghost, cap, long, bird
## Eyes:   dot, big, huge, angry, sleepy, one, stalk, visor
## Extras: wings2, wings2small, wings4, tail, tail_bushy, mane, shell_spiral,
##         aura, legs2, legs4, legs6, horns, horn, ears, antennae, fangs, beak,
##         tusks, crest, petals, spots, tentacles, fists, plume, mouth, crown

const O := DrawUtil.OUTLINE


static func draw(m: Monster, c: Color, p: Dictionary) -> void:
	var r := m.radius
	var t := m.anim
	var ex: Array = p.get("extras", [])
	var accent: Color = DrawUtil.tint(p.get("accent", c.lightened(0.35)), m.flash)
	var dark := c.darkened(0.35)
	var body := str(p.get("body", "round"))
	var flying := ex.has("wings2") or ex.has("wings4") or body == "ghost" or str(p.get("eye", "")) == "one"
	var lift := 0.0
	var sx := 1.0 + sin(t * 3.0) * 0.04
	var sy := 1.0 - sin(t * 3.0) * 0.04
	if m.state == "hop":
		lift = sin(m.hop_t * PI) * 10.0
		sx = 0.9
		sy = 1.12
	elif m.state == "windup":
		var k := clampf(m.state_time / 0.6, 0.0, 1.0)
		sx = 1.0 + 0.2 * k
		sy = 1.0 - 0.18 * k
	if flying:
		lift += 8.0 + sin(t * 4.0) * 3.0
	var side := -1.0 if m.velocity.x < -5.0 else 1.0
	var cen := Vector2(0.0, -r * 0.6 - lift)
	if m.rare:
		_rare_glow(m, cen, r, t)
	DrawUtil.shadow(m, Vector2(0.0, r * 0.25), r * (0.7 if flying else 1.0))
	_back(m, ex, cen, r, c, accent, dark, t, side, sx, sy)
	_body(m, body, cen, r, c, accent, dark, t, sx, sy, side)
	_front(m, ex, body, cen, r, c, accent, dark, t, side, sx, sy)
	_eyes(m, str(p.get("eye", "dot")), int(p.get("eyes", 2)), cen, r, sx, sy, side, accent)
	if m.rare or ex.has("crown"):
		_crown(m, cen + Vector2(0.0, -r * 0.95 * sy), r)


static func _rare_glow(m: Monster, cen: Vector2, r: float, t: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	m.draw_circle(cen, r * (1.9 + 0.15 * pulse), Color(1.0, 0.85, 0.3, 0.12 + 0.08 * pulse))
	for i in 4:
		var a := t * 1.5 + TAU * float(i) / 4.0
		var sp := cen + Vector2.from_angle(a) * r * 1.6
		var s := 3.0 + 1.5 * sin(t * 6.0 + float(i))
		m.draw_line(sp - Vector2(s, 0.0), sp + Vector2(s, 0.0), Color(1.0, 0.95, 0.6, 0.9), 1.5)
		m.draw_line(sp - Vector2(0.0, s), sp + Vector2(0.0, s), Color(1.0, 0.95, 0.6, 0.9), 1.5)


static func _back(m: Monster, ex: Array, cen: Vector2, r: float, c: Color, accent: Color, dark: Color, t: float, side: float, sx: float, sy: float) -> void:
	var flap := sin(t * 14.0)
	if ex.has("aura"):
		m.draw_circle(cen, r * 1.5, Color(accent.r, accent.g, accent.b, 0.15 + 0.08 * sin(t * 2.0)))
	if ex.has("wings4"):
		for s in [-1.0, 1.0]:
			var up := cen + Vector2(s * r * 0.9, -r * 0.35)
			DrawUtil.ellipse_outlined(m, up + Vector2(s * r * 0.35, -r * 0.2 * flap), r * 0.75, r * (0.45 + 0.2 * flap), accent, O, 1.5)
			DrawUtil.ellipse_outlined(m, up + Vector2(s * r * 0.25, r * 0.45), r * 0.5, r * 0.32, accent.darkened(0.15), O, 1.5)
	if ex.has("wings2") or ex.has("wings2small"):
		var big := 1.0 if ex.has("wings2") else 0.6
		for s in [-1.0, 1.0]:
			var root := cen + Vector2(s * r * 0.6, -r * 0.1)
			var tip := root + Vector2(s * r * 1.4 * big, -r * (0.7 + 0.5 * flap) * big)
			var low := root + Vector2(s * r * 1.0 * big, r * 0.45 * big)
			var wing := PackedVector2Array([root, tip, low])
			m.draw_colored_polygon(wing, dark)
			wing.append(wing[0])
			m.draw_polyline(wing, O, 1.5, true)
	if ex.has("tail") or ex.has("tail_bushy"):
		var base := cen + Vector2(-side * r * 0.9 * sx, r * 0.3)
		var tip2 := base + Vector2(-side * r * 0.9, -r * 0.6 + sin(t * 5.0) * 3.0)
		if ex.has("tail_bushy"):
			DrawUtil.ellipse_outlined(m, base.lerp(tip2, 0.6), r * 0.5, r * 0.32, c.lightened(0.1), O, 1.5)
			m.draw_circle(tip2, r * 0.2, Color(1.0, 1.0, 1.0, 0.9))
		else:
			m.draw_line(base, tip2, O, 5.0, true)
			m.draw_line(base, tip2, c, 3.0, true)
	if ex.has("mane"):
		for i in 7:
			var a := PI + PI * float(i) / 6.0
			m.draw_circle(cen + Vector2(cos(a) * r * 0.95 * sx, sin(a) * r * 0.8 * sy), r * 0.32, dark)
	if ex.has("shell_spiral"):
		var sc := cen + Vector2(-side * r * 0.25, -r * 0.45)
		DrawUtil.circle_outlined(m, sc, r * 0.8, accent, O, 2.0)
		var pts := PackedVector2Array()
		for i in 18:
			var a2 := float(i) * 0.6
			pts.append(sc + Vector2.from_angle(a2) * r * 0.7 * (1.0 - float(i) / 20.0))
		m.draw_polyline(pts, dark, 2.0, true)


static func _body(m: Monster, body: String, cen: Vector2, r: float, c: Color, accent: Color, dark: Color, t: float, sx: float, sy: float, side: float) -> void:
	match body:
		"slime":
			DrawUtil.ellipse_outlined(m, cen + Vector2(0.0, r * 0.15), r * 1.1 * sx, r * 0.85 * sy, c)
			DrawUtil.ellipse(m, cen + Vector2(-r * 0.4, -r * 0.25), r * 0.28, r * 0.16, Color(1.0, 1.0, 1.0, 0.45))
		"round", "bird":
			DrawUtil.circle_outlined(m, cen, r * sx, c)
			if body == "bird":
				DrawUtil.ellipse(m, cen + Vector2(0.0, r * 0.35), r * 0.6, r * 0.45, accent)
		"oval":
			DrawUtil.ellipse_outlined(m, cen, r * 1.25 * sx, r * 0.8 * sy, c)
		"tall":
			DrawUtil.ellipse_outlined(m, cen + Vector2(0.0, -r * 0.2), r * 0.78 * sx, r * 1.12 * sy, c)
		"shell":
			DrawUtil.ellipse_outlined(m, cen, r * 1.15 * sx, r * 0.85 * sy, c)
			m.draw_line(cen + Vector2(0.0, -r * 0.8 * sy), cen + Vector2(0.0, r * 0.75 * sy), dark, 2.0)
			m.draw_arc(cen, r * 0.75, PI * 1.15, PI * 1.85, 12, accent, 2.0, true)
		"spiky":
			for i in 10:
				var a := TAU * float(i) / 10.0 + t * 0.2
				var b := cen + Vector2.from_angle(a) * r * 0.9
				var spike := PackedVector2Array([b + Vector2.from_angle(a + 1.5) * 4.0, b + Vector2.from_angle(a) * r * 0.5, b + Vector2.from_angle(a - 1.5) * 4.0])
				m.draw_colored_polygon(spike, accent)
			DrawUtil.circle_outlined(m, cen, r * sx, c)
		"square":
			var rr := Rect2(cen + Vector2(-r * 1.0 * sx, -r * 0.95 * sy), Vector2(r * 2.0 * sx, r * 1.9 * sy))
			m.draw_rect(rr, c)
			m.draw_rect(rr, O, false, 2.0)
			m.draw_line(cen + Vector2(-r * 0.6, -r * 0.4), cen + Vector2(-r * 0.2, r * 0.1), dark, 2.0)
			m.draw_line(cen + Vector2(r * 0.5, r * 0.2), cen + Vector2(r * 0.8, r * 0.6), dark, 2.0)
		"ghost":
			var pts := PackedVector2Array()
			for i in 13:
				var a3 := PI + PI * float(i) / 12.0
				pts.append(cen + Vector2(cos(a3) * r * sx, sin(a3) * r * sy))
			for i in 7:
				var x := r * sx - (2.0 * r * sx) * float(i) / 6.0
				pts.append(cen + Vector2(x, r * 0.8 + (4.0 if i % 2 == 0 else -2.0) + sin(t * 6.0 + float(i)) * 2.0))
			m.draw_colored_polygon(pts, Color(c.r, c.g, c.b, 0.9))
			pts.append(pts[0])
			m.draw_polyline(pts, O, 2.0, true)
		"cap":
			var stem := Rect2(cen + Vector2(-r * 0.45, -r * 0.1), Vector2(r * 0.9, r * 1.0))
			m.draw_rect(stem, Color(0.95, 0.92, 0.85))
			m.draw_rect(stem, O, false, 2.0)
			DrawUtil.ellipse_outlined(m, cen + Vector2(0.0, -r * 0.3), r * 1.25 * sx, r * 0.75 * sy, c)
		"long":
			for i in range(3, 0, -1):
				var seg := cen + Vector2(-side * r * 0.75 * float(i), r * 0.25 + sin(t * 6.0 + float(i)) * 3.0)
				DrawUtil.circle_outlined(m, seg, r * (0.8 - 0.12 * float(i)), c if i % 2 == 1 else c.darkened(0.12), O, 1.5)
			DrawUtil.circle_outlined(m, cen, r * 0.85 * sx, c)
		_:
			DrawUtil.circle_outlined(m, cen, r, c)


static func _front(m: Monster, ex: Array, body: String, cen: Vector2, r: float, c: Color, accent: Color, dark: Color, t: float, side: float, sx: float, sy: float) -> void:
	var step := sin(t * 10.0) * 2.0 if m.velocity.length() > 10.0 else 0.0
	var foot_y := cen.y + r * 0.85 * sy
	if ex.has("legs2"):
		for s in [-1.0, 1.0]:
			DrawUtil.ellipse_outlined(m, Vector2(s * r * 0.6, foot_y + s * step * 0.5), r * 0.45, r * 0.25, dark, O, 1.5)
	if ex.has("legs4") or ex.has("legs6"):
		var n := 3 if ex.has("legs6") else 2
		for s in [-1.0, 1.0]:
			for i in n:
				var x: float = s * r * (0.35 + 0.35 * float(i))
				m.draw_line(Vector2(x, foot_y - r * 0.4), Vector2(x + s * 3.0, foot_y + (step if i % 2 == 0 else -step) * 0.5), O, 4.0, true)
				m.draw_line(Vector2(x, foot_y - r * 0.4), Vector2(x + s * 3.0, foot_y + (step if i % 2 == 0 else -step) * 0.5), dark, 2.0, true)
	var top := cen + Vector2(0.0, -r * 0.9 * sy)
	if body == "square":
		top = cen + Vector2(0.0, -r * 0.95 * sy)
	if ex.has("horns"):
		for s in [-1.0, 1.0]:
			var hb := top + Vector2(s * r * 0.45, r * 0.2)
			var horn := PackedVector2Array([hb + Vector2(-3.0, 0.0), hb + Vector2(s * 4.0, -r * 0.6), hb + Vector2(3.0, 0.0)])
			m.draw_colored_polygon(horn, Color(0.95, 0.9, 0.8))
			horn.append(horn[0])
			m.draw_polyline(horn, O, 1.5, true)
	if ex.has("horn"):
		var hb2 := cen + Vector2(side * r * 0.8, -r * 0.3)
		var horn2 := PackedVector2Array([hb2 + Vector2(0.0, -4.0), hb2 + Vector2(side * r * 0.7, -r * 0.6), hb2 + Vector2(0.0, 4.0)])
		m.draw_colored_polygon(horn2, accent)
		horn2.append(horn2[0])
		m.draw_polyline(horn2, O, 1.5, true)
	if ex.has("ears"):
		for s in [-1.0, 1.0]:
			var eb := top + Vector2(s * r * 0.5, r * 0.25)
			var ear := PackedVector2Array([eb + Vector2(-s * 5.0, 2.0), eb + Vector2(s * 3.0, -r * 0.55), eb + Vector2(s * 7.0, 3.0)])
			m.draw_colored_polygon(ear, c)
			ear.append(ear[0])
			m.draw_polyline(ear, O, 1.5, true)
	if ex.has("antennae"):
		for s in [-1.0, 1.0]:
			var tip := top + Vector2(s * r * 0.6, -r * 0.6 + sin(t * 5.0 + s) * 2.0)
			m.draw_line(top + Vector2(s * r * 0.2, r * 0.15), tip, O, 1.5, true)
			m.draw_circle(tip, 2.5, accent)
	if ex.has("crest"):
		for i in 4:
			var cb := cen + Vector2(-side * r * 0.4 * float(i), -r * 0.8 * sy + float(i) * 1.5)
			var spike := PackedVector2Array([cb + Vector2(-3.0, 2.0), cb + Vector2(0.0, -7.0), cb + Vector2(3.0, 2.0)])
			m.draw_colored_polygon(spike, accent)
	if ex.has("petals"):
		for i in 6:
			var a := TAU * float(i) / 6.0 + t * 0.4
			DrawUtil.ellipse_outlined(m, top + Vector2(0.0, -r * 0.15) + Vector2.from_angle(a) * r * 0.45, r * 0.3, r * 0.2, accent, O, 1.2)
	if ex.has("spots"):
		for i in 3:
			m.draw_circle(cen + Vector2(-r * 0.6 + r * 0.6 * float(i), -r * 0.55 + r * 0.1 * float(i % 2)), r * 0.16, Color(1.0, 1.0, 1.0, 0.85))
	if ex.has("plume"):
		var pb := top
		m.draw_line(pb, pb + Vector2(-side * 6.0, -r * 0.7), Color(0.78, 0.16, 0.2), 5.0, true)
	if ex.has("fists"):
		for s in [-1.0, 1.0]:
			DrawUtil.circle_outlined(m, cen + Vector2(s * r * 1.25, r * 0.35 + (sin(t * 4.0) * 2.0 if s > 0 else 0.0)), r * 0.4, c.darkened(0.1), O, 1.5)
	if ex.has("tentacles"):
		for i in 4:
			var x2 := -r * 0.6 + r * 0.4 * float(i)
			var st := cen + Vector2(x2, r * 0.6)
			var pts := PackedVector2Array([st, st + Vector2(sin(t * 5.0 + float(i)) * 4.0, r * 0.5), st + Vector2(sin(t * 5.0 + float(i) + 1.0) * 5.0, r * 0.95)])
			m.draw_polyline(pts, c.darkened(0.15), 3.0, true)
	var mouth := cen + Vector2(side * r * 0.15, r * 0.3 * sy)
	if ex.has("beak"):
		var bk := PackedVector2Array([mouth + Vector2(-4.0, -3.0), mouth + Vector2(side * 2.0, 5.0), mouth + Vector2(4.0, -3.0)])
		m.draw_colored_polygon(bk, Color(1.0, 0.7, 0.25))
	if ex.has("fangs"):
		for s in [-1.0, 1.0]:
			var fb := mouth + Vector2(s * 3.0, 0.0)
			m.draw_colored_polygon(PackedVector2Array([fb + Vector2(-1.5, 0.0), fb + Vector2(0.0, 4.0), fb + Vector2(1.5, 0.0)]), Color(1.0, 1.0, 1.0))
	if ex.has("tusks"):
		for s in [-1.0, 1.0]:
			m.draw_arc(mouth + Vector2(s * 5.0, -2.0), 5.0, 0.0 if s > 0 else PI * 0.5, PI * 0.5 if s > 0 else PI, 6, Color(0.98, 0.95, 0.85), 2.5, true)
	if ex.has("mouth"):
		m.draw_arc(mouth + Vector2(0.0, -2.0), r * 0.35, 0.2, PI - 0.2, 10, O, 2.0, true)


static func _eyes(m: Monster, style: String, count: int, cen: Vector2, r: float, sx: float, sy: float, side: float, accent: Color) -> void:
	var at := cen + Vector2(side * r * 0.18, -r * 0.15 * sy)
	match style:
		"one":
			DrawUtil.circle_outlined(m, at, r * 0.55, Color(1.0, 1.0, 1.0))
			m.draw_circle(at + Vector2(side * 2.0, 0.0), r * 0.25, accent.darkened(0.3))
			m.draw_circle(at + Vector2(side * 2.0, 0.0), r * 0.11, O)
		"visor":
			m.draw_rect(Rect2(at + Vector2(-r * 0.6, -3.0), Vector2(r * 1.2, 6.0)), O)
			m.draw_circle(at + Vector2(-r * 0.25, 0.0), 2.0, Color(1.0, 0.85, 0.4))
			m.draw_circle(at + Vector2(r * 0.25, 0.0), 2.0, Color(1.0, 0.85, 0.4))
		"stalk":
			for s in [-1.0, 1.0]:
				var tip := at + Vector2(s * r * 0.35, -r * 0.75)
				m.draw_line(at + Vector2(s * r * 0.2, 0.0), tip, O, 2.0, true)
				DrawUtil.circle_outlined(m, tip, 3.5, Color(1.0, 1.0, 1.0), O, 1.2)
				m.draw_circle(tip, 1.5, O)
		_:
			var n := maxi(1, count)
			var gap := r * (0.42 if style == "huge" else 0.36)
			for i in n:
				var off := 0.0 if n == 1 else -gap + 2.0 * gap * float(i) / float(n - 1)
				var e := at + Vector2(off, 0.0)
				match style:
					"big", "huge":
						var er := r * (0.3 if style == "huge" else 0.22)
						DrawUtil.circle_outlined(m, e, er, Color(1.0, 1.0, 1.0), O, 1.2)
						m.draw_circle(e + Vector2(side * 1.0, 0.5), er * 0.55, O)
						m.draw_circle(e + Vector2(side * 1.0 - 1.0, -0.5), er * 0.2, Color(1.0, 1.0, 1.0))
					"angry":
						DrawUtil.ellipse(m, e, 1.8, 2.6, O)
						var s2 := -1.0 if off < 0.0 else 1.0
						m.draw_line(e + Vector2(-s2 * 4.0, -5.0), e + Vector2(s2 * 1.5, -3.0), O, 1.8, true)
					"sleepy":
						m.draw_arc(e, 3.0, 0.2, PI - 0.2, 8, O, 1.8, true)
					_:
						DrawUtil.ellipse(m, e, 1.6, 2.4, O)


static func _crown(m: Monster, at: Vector2, r: float) -> void:
	var w := maxf(8.0, r * 0.7)
	var crown := PackedVector2Array([at + Vector2(-w, 2.0), at + Vector2(-w, -6.0), at + Vector2(-w * 0.5, -1.0),
		at + Vector2(0.0, -9.0), at + Vector2(w * 0.5, -1.0), at + Vector2(w, -6.0), at + Vector2(w, 2.0)])
	m.draw_colored_polygon(crown, Color(1.0, 0.82, 0.25))
	crown.append(crown[0])
	m.draw_polyline(crown, O, 1.5, true)
	m.draw_circle(at + Vector2(0.0, -3.0), 1.8, Color(0.9, 0.2, 0.3))
