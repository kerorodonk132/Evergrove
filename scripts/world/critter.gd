class_name Critter
extends Node2D
## Town animals, just for life: they don't block you and can't be hit.
##   chicken   - pecks about; scatters (clucking) when you run at it
##   cat       - naps, wakes when you come close, wanders off now and then
##   bird      - hops and pecks on the plaza; flies off when you come near,
##               lands again somewhere else a while later
##   butterfly - flutters around its patch of flowers

var kind := "chicken"
var area := Rect2()
var state := "idle"
var t := 0.0
var anim := 0.0
var face := 1.0
var height := 0.0
var color := Color.WHITE
var _goal := Vector2.ZERO
var _vel := Vector2.ZERO
var _home := Vector2.ZERO
var _cluck_cd := 0.0
## Which of the four butterfly colours (yellow, blue, pink, white).
var _variant := 0
static var _flutter_cd := 0.0


func _ready() -> void:
	anim = randf() * 10.0
	_home = position
	t = randf_range(0.0, 3.0)
	if kind == "butterfly":
		_variant = randi() % 4
		color = [Color(1.0, 0.8, 0.35), Color(0.65, 0.8, 1.0), Color(1.0, 0.6, 0.8), Color(0.95, 0.95, 1.0)][_variant]
	if kind == "cat":
		state = "sleep"
		t = randf_range(6.0, 12.0)
		color = Color(0.95, 0.65, 0.3) if randf() < 0.5 else Color(0.35, 0.33, 0.36)


func _player_dist() -> float:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return 99999.0
	return p.global_position.distance_to(global_position)


func _player_pos() -> Vector2:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p.global_position if p != null else global_position + Vector2(9999.0, 0.0)


func _random_in_area() -> Vector2:
	return Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	anim += delta
	t -= delta
	_cluck_cd -= delta
	match kind:
		"chicken":
			_chicken(delta)
		"cat":
			_cat(delta)
		"bird":
			_bird(delta)
		"butterfly":
			position = _home + Vector2(sin(anim * 0.7) * 46.0 + sin(anim * 1.9) * 12.0, cos(anim * 0.5) * 22.0)
			height = 24.0 + sin(anim * 2.3) * 8.0
			face = signf(cos(anim * 0.7)) if absf(cos(anim * 0.7)) > 0.05 else face
	if Fx.near_view(global_position, 60.0):
		queue_redraw()


func _walk_to(goal: Vector2, spd: float, delta: float) -> bool:
	var to := goal - position
	if to.length() < 3.0:
		return true
	position += to.normalized() * minf(spd * delta, to.length())
	if absf(to.x) > 0.5:
		face = signf(to.x)
	return false


func _chicken(delta: float) -> void:
	if state != "flee" and _player_dist() < 60.0:
		state = "flee"
		t = 0.8
		_vel = (global_position - _player_pos()).normalized() * 130.0
		face = signf(_vel.x) if absf(_vel.x) > 0.5 else face
		if _cluck_cd <= 0.0 and Fx.near_view(global_position, 0.0):
			Sfx.play("cluck", 0.15, -12.0)
			_cluck_cd = 2.0
	match state:
		"flee":
			position += _vel * delta
			position = position.clamp(area.position - Vector2(40.0, 40.0), area.end + Vector2(40.0, 40.0))
			if t <= 0.0:
				state = "idle"
				t = randf_range(0.5, 1.5)
		"walk":
			if _walk_to(_goal, 28.0, delta) or t <= 0.0:
				state = "peck"
				t = randf_range(0.8, 2.5)
		"peck", "idle":
			if t <= 0.0:
				state = "walk"
				_goal = _random_in_area()
				t = 4.0


func _cat(delta: float) -> void:
	var near := _player_dist() < 55.0
	match state:
		"sleep":
			if near:
				state = "sit"
				t = randf_range(3.0, 5.0)
			elif t <= 0.0:
				state = "walk"
				_goal = _random_in_area()
				t = 10.0
		"sit":
			face = signf(_player_pos().x - global_position.x) if absf(_player_pos().x - global_position.x) > 2.0 else face
			if t <= 0.0 and not near:
				state = "sleep"
				t = randf_range(8.0, 16.0)
		"walk":
			if _walk_to(_goal, 30.0, delta) or t <= 0.0:
				state = "sleep"
				t = randf_range(10.0, 20.0)


func _bird(delta: float) -> void:
	match state:
		"idle", "hop":
			height = 0.0
			if _player_dist() < 90.0:
				state = "fly"
				t = 2.2
				var away := (global_position - _player_pos()).normalized()
				_vel = (away + Vector2(randf_range(-0.4, 0.4), -0.6)).normalized() * randf_range(160.0, 220.0)
				face = signf(_vel.x) if absf(_vel.x) > 0.5 else face
				if _flutter_cd <= 0.0 and Fx.near_view(global_position, 0.0):
					Sfx.play("flutter", 0.1, -10.0)
					_flutter_cd = 0.8
				return
			if state == "hop":
				if _walk_to(_goal, 40.0, delta):
					state = "idle"
					t = randf_range(0.5, 2.0)
				height = absf(sin(anim * 14.0)) * 3.0
			elif t <= 0.0:
				state = "hop"
				_goal = (position + Vector2(randf_range(-30.0, 30.0), randf_range(-14.0, 14.0))).clamp(area.position, area.end)
		"fly":
			position += _vel * delta
			height += 90.0 * delta
			if t <= 0.0:
				# Off somewhere; back in a while.
				state = "away"
				t = randf_range(8.0, 14.0)
				visible = false
		"away":
			if t <= 0.0:
				_goal = _random_in_area()
				position = _goal + Vector2(randf_range(-160.0, 160.0), -40.0)
				height = 140.0
				visible = true
				state = "land"
		"land":
			var done := _walk_to(_goal, 150.0, delta)
			height = maxf(0.0, height - 110.0 * delta)
			if done and height <= 0.0:
				state = "idle"
				t = randf_range(0.5, 2.0)
	_flutter_cd = maxf(0.0, _flutter_cd - delta * 0.25)


func _draw() -> void:
	if FolkSprites.on() and _draw_sprite():
		return
	var o := DrawUtil.OUTLINE
	match kind:
		"chicken":
			var peck := state == "peck" and fmod(anim, 0.8) < 0.25
			var run := state == "flee" or state == "walk"
			DrawUtil.shadow(self, Vector2(0.0, 6.0), 8.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(face, 1.0))
			if run:
				var st := sin(anim * (22.0 if state == "flee" else 12.0)) * 2.5
				draw_line(Vector2(-2.0, 2.0), Vector2(-2.0 + st, 6.0), Color(0.95, 0.65, 0.2), 1.5)
				draw_line(Vector2(2.0, 2.0), Vector2(2.0 - st, 6.0), Color(0.95, 0.65, 0.2), 1.5)
			else:
				draw_line(Vector2(-2.0, 2.0), Vector2(-2.0, 6.0), Color(0.95, 0.65, 0.2), 1.5)
				draw_line(Vector2(2.0, 2.0), Vector2(2.0, 6.0), Color(0.95, 0.65, 0.2), 1.5)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -3.0), 8.0, 6.0, Color(1.0, 0.98, 0.94))
			var hp := Vector2(6.0, -9.0) if not peck else Vector2(9.0, -1.0)
			DrawUtil.circle_outlined(self, hp, 4.0, Color(1.0, 0.98, 0.94))
			draw_colored_polygon(PackedVector2Array([hp + Vector2(3.0, -1.0), hp + Vector2(7.0, 0.5), hp + Vector2(3.0, 2.0)]), Color(0.95, 0.65, 0.2))
			draw_circle(hp + Vector2(0.0, -4.5), 2.2, Color(0.9, 0.25, 0.25))
			draw_circle(hp + Vector2(1.5, -0.5), 0.9, o)
			draw_colored_polygon(PackedVector2Array([Vector2(-7.0, -5.0), Vector2(-12.0, -11.0), Vector2(-5.0, -8.0)]), Color(1.0, 0.98, 0.94))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"cat":
			DrawUtil.shadow(self, Vector2(0.0, 5.0), 11.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(face, 1.0))
			if state == "sleep":
				DrawUtil.ellipse_outlined(self, Vector2(0.0, -2.0), 11.0, 6.5 + sin(anim * 2.0) * 0.5, color)
				DrawUtil.circle_outlined(self, Vector2(8.0, -3.0), 5.0, color)
				draw_arc(Vector2(-9.0, 1.0), 6.0, -0.3, 2.4, 8, o, 2.0, true)
				draw_line(Vector2(6.5, -3.5), Vector2(9.0, -3.5), o, 1.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var z := fposmod(anim * 0.6, 1.0)
				DrawUtil.label(self, Vector2(10.0 + z * 6.0, -14.0 - z * 14.0), "z", 10, Color(1.0, 1.0, 1.0, 1.0 - z))
				return
			var step := sin(anim * 10.0) * 2.0 if state == "walk" else 0.0
			for lx in [-6.0, -2.0, 4.0, 8.0]:
				draw_line(Vector2(float(lx), 0.0), Vector2(float(lx) + step * (1.0 if int(lx) % 2 == 0 else -1.0), 5.0), o, 2.0)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -3.0), 10.0, 5.5, color)
			var head := Vector2(10.0, -10.0) if state == "walk" else Vector2(6.0, -14.0)
			DrawUtil.circle_outlined(self, head, 5.5, color)
			draw_colored_polygon(PackedVector2Array([head + Vector2(-4.5, -3.0), head + Vector2(-3.0, -9.0), head + Vector2(-0.5, -4.5)]), color)
			draw_colored_polygon(PackedVector2Array([head + Vector2(0.5, -4.5), head + Vector2(3.0, -9.0), head + Vector2(4.5, -3.0)]), color)
			draw_circle(head + Vector2(2.0, -0.5), 1.0, o)
			var tail := sin(anim * 3.0) * 3.0
			draw_line(Vector2(-9.0, -4.0), Vector2(-15.0, -12.0 + tail), o, 3.5)
			draw_line(Vector2(-9.0, -4.0), Vector2(-15.0, -12.0 + tail), color, 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"bird":
			if state != "fly" and state != "land":
				DrawUtil.shadow(self, Vector2(0.0, 3.0), 5.0)
			else:
				DrawUtil.shadow(self, Vector2(0.0, 3.0), maxf(1.0, 5.0 - height * 0.03))
			draw_set_transform(Vector2(0.0, -height), 0.0, Vector2(face, 1.0))
			var body := Color(0.5, 0.4, 0.35)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -3.0), 5.5, 4.0, body)
			DrawUtil.circle_outlined(self, Vector2(4.5, -6.0), 3.0, body)
			draw_colored_polygon(PackedVector2Array([Vector2(7.0, -6.5), Vector2(10.0, -5.5), Vector2(7.0, -4.5)]), Color(0.95, 0.75, 0.3))
			draw_circle(Vector2(5.0, -6.5), 0.8, o)
			if state == "fly" or state == "land":
				var flap := sin(anim * 30.0) * 6.0
				draw_colored_polygon(PackedVector2Array([Vector2(-2.0, -5.0), Vector2(-6.0, -10.0 - flap), Vector2(2.0, -6.0)]), body.lightened(0.2))
			else:
				DrawUtil.ellipse(self, Vector2(-1.0, -3.5), 3.5, 2.0, body.lightened(0.15))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"butterfly":
			var flap := absf(sin(anim * 16.0))
			var c := Vector2(0.0, -height)
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(-6.0 * flap, -5.0), c + Vector2(-5.0 * flap, 2.0)]), color)
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(6.0 * flap, -5.0), c + Vector2(5.0 * flap, 2.0)]), color)
			draw_line(c + Vector2(0.0, -2.0), c + Vector2(0.0, 2.0), o, 1.5)


## The sprite look: each animal's picture from the sheet, with the same moves
## (pecking, hopping, napping, flapping) done as tips, bobs and squashes.
func _draw_sprite() -> bool:
	match kind:
		"chicken":
			var peck := state == "peck" and fmod(anim, 0.8) < 0.25
			var run := state == "flee" or state == "walk"
			var hop := absf(sin(anim * (22.0 if state == "flee" else 12.0))) * 1.5 if run else 0.0
			DrawUtil.shadow(self, Vector2(0.0, 6.0), 8.0)
			FolkSprites.draw(self, "chicken", Vector2(0.0, 7.0 - hop), 0.4, face, 0.45 * face if peck else 0.0)
		"cat":
			var grey := color.r < 0.5
			DrawUtil.shadow(self, Vector2(0.0, 5.0), 11.0)
			if state == "sleep":
				FolkSprites.draw(self, "cat_grey_sleep" if grey else "cat_sleep", Vector2(0.0, 6.0), 0.46, face, 0.0, Color.WHITE, Vector2(1.0, 1.0 + sin(anim * 2.0) * 0.04))
				var z := fposmod(anim * 0.6, 1.0)
				DrawUtil.label(self, Vector2(10.0 + z * 6.0, -14.0 - z * 14.0), "z", 10, Color(1.0, 1.0, 1.0, 1.0 - z))
			else:
				var step := absf(sin(anim * 10.0)) * 1.2 if state == "walk" else 0.0
				FolkSprites.draw(self, "cat_grey" if grey else "cat", Vector2(0.0, 6.0 - step), 0.52, face)
		"bird":
			var flying := state == "fly" or state == "land"
			DrawUtil.shadow(self, Vector2(0.0, 3.0), maxf(1.0, 5.0 - height * 0.03) if flying else 5.0)
			var flap := 0.75 + 0.25 * sin(anim * 30.0) if flying else 1.0
			FolkSprites.draw(self, "bird", Vector2(0.0, 4.0 - height), 0.34, face, -0.2 * face if flying else 0.0, Color.WHITE, Vector2(1.0, flap))
		"butterfly":
			var pics := ["butterfly_yellow", "butterfly_blue", "butterfly_pink", "butterfly_white"]
			var wing := maxf(0.15, absf(sin(anim * 16.0)))
			FolkSprites.draw(self, str(pics[_variant]), Vector2(0.0, 5.0 - height), 0.3, 1.0, 0.0, Color.WHITE, Vector2(wing, 1.0))
		_:
			return false
	return true
