class_name PaperDoll
extends Control
## The hero drawn big in the middle of the Bag screen, wearing the current
## gear. Idles with a little bob and blinks. Set `preview_head` to try a hat on.
## (A copy of the Player's look, drawn without its combat poses.)

const O := DrawUtil.OUTLINE
const SKIN := Color(1.0, 0.86, 0.72)
const HAIR := Color(0.45, 0.28, 0.18)
const BOOTS := Color(0.32, 0.22, 0.16)
## How big the hero is drawn (the Bag screen uses 3.6).
var doll_scale := 4.2

## A head item to show instead of the worn one ("" = what's worn, "-" = bare).
var preview_head := ""
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var ji: Dictionary = Data.job(Game.job)
	var foot := Vector2(size.x * 0.5, size.y - 46.0)
	# Pedestal with a soft glow.
	var pk := doll_scale / 4.2
	for i in 4:
		var k := float(4 - i)
		DrawUtil.ellipse(self, foot + Vector2(0.0, 6.0), (70.0 + k * 9.0) * pk, (18.0 + k * 3.0) * pk, Color(1.0, 0.85, 0.45, 0.04))
	DrawUtil.ellipse(self, foot + Vector2(0.0, 6.0), 72.0 * pk, 18.0 * pk, Color(0.2, 0.2, 0.28))
	draw_arc(foot + Vector2(0.0, 6.0), 72.0 * pk, 0.0, TAU, 48, Color(1.0, 0.85, 0.45, 0.35), 2.0, true)
	DrawUtil.ellipse(self, foot + Vector2(0.0, 4.0), 46.0 * pk, 11.0 * pk, Color(0.0, 0.0, 0.0, 0.3))
	var bob := sin(_t * 2.2) * 0.8
	# Nudged left a little so a held bow stays inside the doll's area.
	draw_set_transform(foot + Vector2(-3.0 * doll_scale, -11.0 * doll_scale), 0.0, Vector2(doll_scale, doll_scale))
	_draw_chibi(ji, bob)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_chibi(ji: Dictionary, bob: float) -> void:
	var job := Game.job
	var outfit: Color = ji.get("color", Color(0.3, 0.5, 0.95))
	var y := bob
	# A garment hangs behind the body; shoes colour the boots.
	var garment := str(Game.equipment.get("garment", ""))
	if garment != "":
		var cape_col: Color = ItemIcon.tier_palette(int(Data.item(garment).get("tier", 2)))["cloth"]
		var cape := PackedVector2Array([Vector2(-8.0, -7.0 + y), Vector2(8.0, -7.0 + y), Vector2(13.0, 12.0), Vector2(-13.0, 12.0)])
		draw_colored_polygon(cape, cape_col.darkened(0.1))
		cape.append(cape[0])
		draw_polyline(cape, O, 0.6, true)
	var boots := BOOTS
	var shoes := str(Game.equipment.get("shoes", ""))
	if shoes != "":
		var shoe_col: Color = ItemIcon.tier_palette(int(Data.item(shoes).get("tier", 2)))["cloth"]
		boots = shoe_col.darkened(0.15)
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0), 4.0, 3.0, boots, O, 0.6)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0), 4.0, 3.0, boots, O, 0.6)
	if job == "mage" or job == "acolyte":
		var robe := PackedVector2Array([Vector2(-8.0, -6.0 + y), Vector2(8.0, -6.0 + y), Vector2(12.0, 11.0), Vector2(-12.0, 11.0)])
		draw_colored_polygon(robe, outfit)
		robe.append(robe[0])
		draw_polyline(robe, O, 0.7, true)
		var trim := Color(1.0, 0.82, 0.35) if job == "acolyte" else Color(0.95, 0.85, 0.4)
		draw_line(Vector2(0.0, -5.0 + y), Vector2(0.0, 10.0), trim, 0.9)
	else:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 2.0 + y), 10.5, 10.0, outfit, O, 0.7)
		var belt := Color(0.75, 0.2, 0.25) if job == "thief" else Color(0.55, 0.36, 0.2)
		draw_line(Vector2(-9.0, 5.0 + y), Vector2(9.0, 5.0 + y), belt, 1.4)
	# Armor trim: a leather vest shows straps.
	if str(Game.equipment.get("armor", "")) == "leather_vest":
		draw_line(Vector2(-6.0, -4.0 + y), Vector2(4.0, 8.0 + y), Color(0.5, 0.32, 0.18), 1.4)
		draw_circle(Vector2(-3.0, 0.0 + y), 0.9, Color(0.95, 0.85, 0.5))
	var head := Vector2(0.0, -12.0 + y)
	DrawUtil.circle_outlined(self, head, 9.5, SKIN, O, 0.7)
	# Hair.
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(head + Vector2(cos(a), sin(a)) * 10.3)
	pts.append(head + Vector2(4.0, -3.0))
	pts.append(head + Vector2(-2.0, -1.0))
	draw_colored_polygon(pts, HAIR)
	draw_arc(head, 10.3, PI, TAU, 16, O, 0.7, true)
	# Eyes (with a blink every few seconds) and blush.
	var blink := fmod(_t, 3.7) < 0.12
	for sx in [-3.4, 3.4]:
		var ex := float(sx)
		if blink:
			draw_line(head + Vector2(ex - 1.5, 1.0), head + Vector2(ex + 1.5, 1.0), O, 0.6)
		else:
			DrawUtil.ellipse(self, head + Vector2(ex, 1.0), 1.5, 2.3, O)
			draw_circle(head + Vector2(ex + 0.5, 0.2), 0.5, Color.WHITE)
		DrawUtil.ellipse(self, head + Vector2(ex * 1.76, 4.0), 2.2, 1.2, Color(1.0, 0.6, 0.65, 0.6))
	var hat := preview_head if preview_head != "" else str(Game.equipment.get("head", ""))
	if hat == "-":
		hat = ""
	if hat != "":
		_draw_headgear(head, hat)
	else:
		_draw_job_hat(head, job)
	_draw_weapon(str(ji.get("wtype", "sword")), y)


func _draw_job_hat(head: Vector2, job: String) -> void:
	match job:
		"mage":
			var hat := PackedVector2Array([head + Vector2(-13.0, -5.0), head + Vector2(13.0, -5.0), head + Vector2(4.0, -28.0)])
			draw_colored_polygon(hat, Color(0.42, 0.26, 0.7))
			hat.append(hat[0])
			draw_polyline(hat, O, 0.7, true)
			draw_line(head + Vector2(-12.0, -6.0), head + Vector2(12.0, -6.0), Color(1.0, 0.85, 0.35), 1.0)
		"archer":
			DrawUtil.ellipse_outlined(self, head + Vector2(0.0, -8.0), 10.5, 5.0, Color(0.25, 0.5, 0.3), O, 0.6)
			draw_line(head + Vector2(5.0, -10.0), head + Vector2(14.0, -20.0), Color(0.95, 0.35, 0.3), 1.2, true)
		"acolyte":
			draw_arc(head + Vector2(0.0, -3.0), 11.0, PI * 1.1, PI * 1.9, 12, Color(1.0, 0.85, 0.35), 1.0, true)
		"thief":
			draw_line(head + Vector2(-10.0, -4.0), head + Vector2(10.0, -4.0), Color(0.75, 0.2, 0.25), 1.6)
			draw_line(head + Vector2(-9.0, 4.5), head + Vector2(9.0, 4.5), Color(0.2, 0.2, 0.25, 0.9), 1.6)


func _draw_headgear(head: Vector2, gear: String) -> void:
	if gear == "mochi_crown":
		var c := head + Vector2(0.0, -10.0)
		var pts := PackedVector2Array([c + Vector2(-9.0, 2.0), c + Vector2(-9.0, -6.0), c + Vector2(-4.5, -2.0), c + Vector2(0.0, -9.0), c + Vector2(4.5, -2.0), c + Vector2(9.0, -6.0), c + Vector2(9.0, 2.0)])
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.25))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.55, 0.4, 0.05), 0.6, true)
		draw_circle(c + Vector2(0.0, -2.0), 1.8, Color(0.9, 0.3, 0.4))
		var shine := 0.5 + 0.5 * sin(_t * 3.0)
		draw_circle(c + Vector2(-5.0, -3.0), 0.7, Color(1.0, 1.0, 1.0, shine))
	elif gear == "flower_hat":
		var c2 := head + Vector2(0.0, -8.0)
		DrawUtil.ellipse_outlined(self, c2 + Vector2(0.0, 2.0), 13.0, 3.5, Color(0.95, 0.85, 0.55), O, 0.6)
		DrawUtil.ellipse_outlined(self, c2 + Vector2(0.0, -2.0), 7.5, 5.0, Color(0.95, 0.85, 0.55), O, 0.6)
		for i in 5:
			draw_circle(c2 + Vector2(6.0, -3.0) + Vector2.from_angle(TAU * float(i) / 5.0) * 2.6, 2.0, Color(1.0, 0.55, 0.7))
		draw_circle(c2 + Vector2(6.0, -3.0), 1.6, Color(1.0, 0.9, 0.3))


func _draw_weapon(wtype: String, y: float) -> void:
	var hand := Vector2(10.0, 3.0 + y)
	var d := Vector2(0.5, 1.0).normalized()
	var wid := str(Game.equipment.get("weapon", ""))
	var ref := Game.refine_slot("weapon")
	var metal: Color = ItemIcon.tier_palette(int(Data.item(wid).get("tier", 2)))["metal"]
	match wtype:
		"staff":
			var top := hand + Vector2(0.0, -26.0)
			draw_line(hand + Vector2(0.0, 6.0), top, Color(0.55, 0.36, 0.2), 1.8, true)
			var glow := 0.6 + 0.4 * sin(_t * 3.0)
			draw_circle(top, 7.0, Color(0.78, 0.6, 1.0, 0.3 * glow))
			DrawUtil.circle_outlined(self, top, 4.5, Color(0.8, 0.65, 1.0), O, 0.6)
		"bow":
			var aim := Vector2(1.0, 0.2).normalized()
			var c := hand + aim * 6.0
			draw_arc(c, 14.0, aim.angle() - 1.2, aim.angle() + 1.2, 14, Color(0.55, 0.36, 0.2), 1.3, true)
			var tip_a := c + Vector2.from_angle(aim.angle() - 1.2) * 14.0
			var tip_b := c + Vector2.from_angle(aim.angle() + 1.2) * 14.0
			draw_line(tip_a, c + aim * 5.0, Color(0.95, 0.95, 0.9), 0.5, true)
			draw_line(tip_b, c + aim * 5.0, Color(0.95, 0.95, 0.9), 0.5, true)
		"mace":
			var head_pos := hand + d * 18.0
			draw_line(hand, head_pos, Color(0.55, 0.36, 0.2), 1.8, true)
			DrawUtil.circle_outlined(self, head_pos, 6.0, Color(0.7, 0.72, 0.78), O, 0.6)
		"dagger":
			var tip := hand + d * 13.0
			draw_line(hand, tip, O, 2.2, true)
			draw_line(hand, tip, metal, 1.3, true)
			var off_hand := Vector2(-10.0, 3.0 + y)
			var tip2 := off_hand + Vector2(-0.4, 1.0).normalized() * 11.0
			draw_line(off_hand, tip2, O, 2.2, true)
			draw_line(off_hand, tip2, metal, 1.3, true)
		_:
			var tip3 := hand + d * 24.0
			draw_line(hand, tip3, O, 2.6, true)
			draw_line(hand, tip3, metal, 1.5, true)
			var guard := d.orthogonal() * 5.0
			draw_line(hand + d * 4.0 - guard, hand + d * 4.0 + guard, Color(0.75, 0.55, 0.2), 1.3, true)
	# Refined weapons sparkle.
	if ref > 0:
		for i in ref:
			var a := _t * 1.6 + TAU * float(i) / float(ref)
			var p := hand + d * 12.0 + Vector2(cos(a) * 9.0, sin(a) * 5.0)
			draw_circle(p, 0.8, Color(1.0, 0.92, 0.5, 0.5 + 0.5 * sin(_t * 4.0 + float(i))))
