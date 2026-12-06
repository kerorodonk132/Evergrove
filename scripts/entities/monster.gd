class_name Monster
extends Entity
## Field monsters. Three behaviours:
##   hopper  - hops toward you, then slams the ground around itself
##   shooter - stands still, aims a line, then fires a thorn
##   charger - circles you, aims a line, then dashes through it

var kind := "mochi"
var info := {}
var ai := "hopper"
var home := Vector2.ZERO
var atk := 5.0
var speed := 60.0
var xp_reward := 10
var aggressive := false
var provoked := false
var body_color := Color.WHITE
var target = null
var state := "idle"
var state_time := 0.0
var wait_time := 1.0
var attack_cd := 1.0
var move_dir := Vector2.ZERO
var aim_dir := Vector2.RIGHT
var hop_t := 0.0
var anim := 0.0
var alert_time := 0.0
var dash_hit := false
var respawns := true
var drop_scale := 1.0
var leash := 520.0


func setup(kind_id: String, pos: Vector2) -> void:
	kind = kind_id
	info = Data.monster(kind_id)
	ai = str(info["ai"])
	display_name = str(info["name"])
	max_hp = float(info["hp"])
	hp = max_hp
	atk = float(info["atk"])
	def_value = float(info["def"])
	speed = float(info["speed"])
	xp_reward = int(info["xp"])
	element = str(info["element"])
	race = str(info["race"])
	body_color = info["color"]
	aggressive = bool(info["aggressive"])
	position = pos
	home = pos
	attack_cd = randf_range(0.6, 1.6)
	wait_time = randf_range(0.5, 2.0)
	anim = randf() * TAU


func _ready() -> void:
	setup_body(float(info.get("size", 13.0)), 4, 1)
	add_to_group("enemies")


func _physics_process(delta: float) -> void:
	tick_common(delta)
	if is_dead:
		return
	anim += delta
	state_time += delta
	alert_time = maxf(0.0, alert_time - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	if stun > 0.0:
		velocity = Vector2.ZERO
		move_with_knockback(delta)
		queue_redraw()
		return
	_pick_target()
	match ai:
		"hopper":
			_ai_hopper(delta)
		"shooter":
			_ai_shooter(delta)
		"charger":
			_ai_charger(delta)
		_:
			_ai_custom(delta)
	velocity += _separation()
	move_with_knockback(delta)
	queue_redraw()


func _enter(new_state: String) -> void:
	state = new_state
	state_time = 0.0


func _sight() -> float:
	if provoked:
		return 520.0
	if aggressive:
		return 230.0
	return 60.0


func _pick_target() -> void:
	if target != null and (not is_instance_valid(target) or target.is_dead or target.stealth > 0.0):
		target = null
	var sight := _sight()
	var best = null
	var best_d := sight
	for n in get_tree().get_nodes_in_group("player_side"):
		var e := n as Entity
		if e == null or e.is_dead or e.stealth > 0.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		if target == null:
			alert_time = 0.7
		target = best
	elif target != null and target.global_position.distance_to(global_position) > sight * 1.5:
		target = null
	if global_position.distance_to(home) > leash:
		target = null
		provoked = false


func _dist_to_target() -> float:
	if target == null:
		return 99999.0
	return target.global_position.distance_to(global_position)


func _on_hurt(_amount: float, _crit: bool) -> void:
	provoked = true


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self:
			continue
		var e := n as Entity
		if e == null:
			continue
		var d := global_position - e.global_position
		var min_d := radius + e.radius
		var l := d.length()
		if l > 0.01 and l < min_d:
			push += d / l * (min_d - l) * 6.0
	return push


# ---------------------------------------------------------------- behaviours

func _ai_hopper(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			if target != null and attack_cd <= 0.0 and _dist_to_target() < 50.0 + radius:
				Fx.telegraph_circle(global_position, 40.0 + radius, 0.65, atk, element, "player_side", self)
				_enter("windup")
				return
			if state_time >= wait_time:
				if target != null:
					move_dir = (target.global_position - global_position).normalized()
				elif global_position.distance_to(home) > 150.0:
					move_dir = (home - global_position).normalized()
				else:
					move_dir = Vector2.from_angle(randf() * TAU)
				_enter("hop")
		"hop":
			var hop_len := 0.42
			hop_t = clampf(state_time / hop_len, 0.0, 1.0)
			var spd := speed * (1.7 if target != null else 0.9)
			velocity = move_dir * spd * sin(hop_t * PI) * 1.6
			if state_time >= hop_len:
				hop_t = 0.0
				_enter("idle")
				wait_time = randf_range(0.15, 0.4) if target != null else randf_range(1.0, 2.4)
		"windup":
			if state_time >= 0.65:
				Fx.shake(1.5)
				attack_cd = 1.9
				_enter("recover")
		"recover":
			if state_time >= 0.35:
				_enter("idle")
				wait_time = 0.2


func _ai_shooter(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			if target != null and attack_cd <= 0.0 and _dist_to_target() < 330.0:
				aim_dir = (target.global_position - global_position).normalized()
				var t := Fx.telegraph_line(global_position, aim_dir, 330.0, 16.0, 0.7, 0.0, element, "player_side", self)
				t.deals_damage = false
				_enter("windup")
		"windup":
			if state_time >= 0.7:
				var p := Projectile.new()
				p.position = global_position + aim_dir * radius
				p.vel = aim_dir * 430.0
				p.life = 0.85
				p.damage = atk * 1.2
				p.element = element
				p.color = Color(0.5, 0.85, 0.35)
				Fx.add_entity(p)
				attack_cd = 2.3
				_enter("recover")
		"recover":
			if state_time >= 0.45:
				_enter("idle")


func _ai_charger(_delta: float) -> void:
	match state:
		"idle":
			if target == null:
				if state_time >= wait_time:
					move_dir = (home - global_position).normalized() if global_position.distance_to(home) > 120.0 else Vector2.from_angle(randf() * TAU)
					_enter("idle")
					wait_time = randf_range(1.0, 2.0)
				velocity = move_dir * speed * 0.45
				return
			var to: Vector2 = target.global_position - global_position
			var dist := to.length()
			var radial := to.normalized() * (dist - 120.0) * 2.0
			var orbit := to.normalized().orthogonal() * speed * 0.7
			velocity = (radial + orbit).limit_length(speed * 1.2)
			if attack_cd <= 0.0 and dist < 260.0:
				aim_dir = to.normalized()
				var t := Fx.telegraph_line(global_position, aim_dir, 240.0, 26.0, 0.55, 0.0, element, "player_side", self)
				t.deals_damage = false
				_enter("windup")
		"windup":
			velocity = -aim_dir * 20.0
			if state_time >= 0.55:
				dash_hit = false
				_enter("dash")
		"dash":
			velocity = aim_dir * 520.0
			if not dash_hit:
				for n in get_tree().get_nodes_in_group("player_side"):
					var e := n as Entity
					if e == null or e.is_dead or e.invuln > 0.0:
						continue
					if e.global_position.distance_to(global_position) < radius + e.radius + 4.0:
						e.receive_hit(atk * 1.2, element, 0.0, aim_dir * 240.0)
						dash_hit = true
						break
			if state_time >= 0.42:
				attack_cd = 2.2
				_enter("recover")
		"recover":
			velocity = Vector2.ZERO
			if state_time >= 0.5:
				_enter("idle")


func _ai_custom(_delta: float) -> void:
	velocity = Vector2.ZERO


# ---------------------------------------------------------------- death

func _on_death() -> void:
	Game.kills += 1
	Game.gain_xp(maxi(1, int(float(xp_reward) * drop_scale)))
	var g: Array = info["gold"]
	var gold_amt := int(float(randi_range(int(g[0]), int(g[1]))) * drop_scale)
	if gold_amt > 0:
		LootDrop.spawn(global_position, "gold", "", gold_amt)
	for entry in info["loot"]:
		if randf() < float(entry[1]) * drop_scale:
			LootDrop.spawn(global_position, "item", str(entry[0]), 1)
	Game.add_fragment(kind)
	Fx.text(global_position + Vector2(0.0, -52.0), "+1 %s fragment" % display_name, Color(0.82, 0.72, 1.0), 13)
	if randf() < 0.02:
		LootDrop.spawn(global_position, "card", str(info["card"]), 1)
	Fx.burst(global_position, body_color, radius * 2.4, 0.4)
	queue_free()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var c := DrawUtil.tint(body_color, flash)
	match kind:
		"thornling":
			_draw_thornling(c)
		"buzzbee":
			_draw_bee(c)
		_:
			_draw_mochi_default(c)
	draw_status_effects()
	if alert_time > 0.0:
		DrawUtil.label(self, Vector2(0.0, -radius * 2.0 - 16.0), "!", 20, Color(1.0, 0.85, 0.3))
	draw_hp_bar(-radius * 2.0 - 8.0)


func _draw_mochi_default(c: Color) -> void:
	var lift := 0.0
	var sx := 1.0 + sin(anim * 3.0) * 0.04
	var sy := 1.0 - sin(anim * 3.0) * 0.04
	var angry := false
	if state == "hop":
		lift = sin(hop_t * PI) * 10.0
		sx = 0.9
		sy = 1.12
	elif state == "windup":
		var p := clampf(state_time / 0.65, 0.0, 1.0)
		sx = 1.0 + 0.3 * p
		sy = 1.0 - 0.28 * p
		angry = true
	elif state == "recover" and state_time < 0.15:
		lift = 8.0
		sx = 0.85
		sy = 1.2
	draw_mochi(radius, lift, sx, sy, 0.0, c, angry, false)
	if kind == "fire_mochi":
		var f := sin(anim * 14.0) * 1.5
		var top := Vector2(0.0, -radius * 1.25 - lift)
		var flame := PackedVector2Array([
			top + Vector2(-5.0, 2.0), top + Vector2(0.0, -12.0 + f), top + Vector2(5.0, 2.0),
		])
		draw_colored_polygon(flame, Color(1.0, 0.75, 0.2))
		var inner := PackedVector2Array([
			top + Vector2(-2.5, 1.0), top + Vector2(0.0, -6.0 + f), top + Vector2(2.5, 1.0),
		])
		draw_colored_polygon(inner, Color(1.0, 0.95, 0.6))


## A mochi body: a soft dome with a face. Used by mochis and the King.
func draw_mochi(r: float, lift: float, sx: float, sy: float, rot: float, c: Color, angry: bool, crown: bool) -> void:
	DrawUtil.shadow(self, Vector2(0.0, r * 0.75), r * maxf(0.5, 1.0 - lift * 0.012))
	draw_set_transform(Vector2(0.0, -lift), rot, Vector2(sx, sy))
	var pts := PackedVector2Array()
	for i in 21:
		var a := PI + PI * float(i) / 20.0
		pts.append(Vector2(cos(a) * r * 1.15, sin(a) * r * 1.25 + r * 0.55))
	for i in range(1, 8):
		var a2 := PI * float(i) / 8.0
		pts.append(Vector2(cos(a2) * r * 1.15, r * 0.55 + sin(a2) * r * 0.25))
	draw_colored_polygon(pts, c)
	pts.append(pts[0])
	draw_polyline(pts, DrawUtil.OUTLINE, 2.0, true)
	DrawUtil.ellipse(self, Vector2(-r * 0.45, -r * 0.35), r * 0.22, r * 0.14, Color(1.0, 1.0, 1.0, 0.55))
	var eye_y := r * 0.05
	DrawUtil.ellipse(self, Vector2(-r * 0.35, eye_y), r * 0.11, r * 0.17, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(r * 0.35, eye_y), r * 0.11, r * 0.17, DrawUtil.OUTLINE)
	if angry:
		draw_line(Vector2(-r * 0.55, eye_y - r * 0.32), Vector2(-r * 0.15, eye_y - r * 0.2), DrawUtil.OUTLINE, maxf(1.5, r * 0.08))
		draw_line(Vector2(r * 0.55, eye_y - r * 0.32), Vector2(r * 0.15, eye_y - r * 0.2), DrawUtil.OUTLINE, maxf(1.5, r * 0.08))
	DrawUtil.ellipse(self, Vector2(-r * 0.62, r * 0.32), r * 0.16, r * 0.08, Color(1.0, 0.55, 0.65, 0.7))
	DrawUtil.ellipse(self, Vector2(r * 0.62, r * 0.32), r * 0.16, r * 0.08, Color(1.0, 0.55, 0.65, 0.7))
	draw_arc(Vector2(0.0, r * 0.3), r * 0.12, 0.2, PI - 0.2, 8, DrawUtil.OUTLINE, maxf(1.2, r * 0.06), true)
	if crown:
		var top := Vector2(0.0, -r * 0.7)
		var cw := r * 0.55
		var crown_pts := PackedVector2Array([
			top + Vector2(-cw, 0.0), top + Vector2(-cw, -cw * 0.9), top + Vector2(-cw * 0.5, -cw * 0.45),
			top + Vector2(0.0, -cw * 1.2), top + Vector2(cw * 0.5, -cw * 0.45), top + Vector2(cw, -cw * 0.9),
			top + Vector2(cw, 0.0),
		])
		draw_colored_polygon(crown_pts, Color(1.0, 0.82, 0.25))
		crown_pts.append(crown_pts[0])
		draw_polyline(crown_pts, Color(0.5, 0.36, 0.05), 2.5, true)
		draw_circle(top + Vector2(0.0, -cw * 0.4), cw * 0.16, Color(0.9, 0.25, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_thornling(c: Color) -> void:
	var sway := sin(anim * 2.0) * 0.08
	DrawUtil.shadow(self, Vector2(0.0, radius * 0.8), radius)
	for i in 3:
		var a := -PI * 0.5 + (float(i) - 1.0) * 1.1
		var leaf_c := Vector2.from_angle(a + PI) * radius * 0.2 + Vector2(cos(a + PI * 0.5) * radius * 1.0, radius * 0.6)
		DrawUtil.ellipse_outlined(self, leaf_c, radius * 0.6, radius * 0.28, c.darkened(0.25), DrawUtil.OUTLINE, 1.5)
	draw_set_transform(Vector2(0.0, -radius * 0.3), sway, Vector2.ONE)
	DrawUtil.ellipse_outlined(self, Vector2.ZERO, radius * 0.9, radius * 1.1, c)
	for i in 4:
		var a2 := -PI * 0.5 + (float(i) - 1.5) * 0.45
		var base := Vector2.from_angle(a2) * radius
		var thorn := PackedVector2Array([
			base + Vector2.from_angle(a2 + 1.4) * 3.0, base + Vector2.from_angle(a2) * 7.0,
			base + Vector2.from_angle(a2 - 1.4) * 3.0,
		])
		draw_colored_polygon(thorn, Color(0.95, 0.9, 0.7))
	var open := 0.15
	if state == "windup":
		open = 0.15 + 0.35 * clampf(state_time / 0.7, 0.0, 1.0)
	DrawUtil.ellipse(self, Vector2(0.0, radius * 0.25), radius * 0.4, radius * open + 1.0, Color(0.35, 0.1, 0.15))
	DrawUtil.ellipse(self, Vector2(-radius * 0.35, -radius * 0.25), radius * 0.1, radius * 0.16, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(radius * 0.35, -radius * 0.25), radius * 0.1, radius * 0.16, DrawUtil.OUTLINE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bee(c: Color) -> void:
	var lift := 12.0 + sin(anim * 6.0) * 3.0
	DrawUtil.shadow(self, Vector2(0.0, radius * 0.8), radius * 0.8)
	var side := 1.0 if (target == null or target.global_position.x >= global_position.x) else -1.0
	if state == "dash" or state == "windup":
		side = 1.0 if aim_dir.x >= 0.0 else -1.0
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2(side, 1.0))
	var flap := absf(sin(anim * 40.0))
	DrawUtil.ellipse_outlined(self, Vector2(-3.0, -radius * 0.9), radius * 0.45, radius * (0.25 + 0.4 * flap), Color(1.0, 1.0, 1.0, 0.7), DrawUtil.OUTLINE, 1.2)
	DrawUtil.ellipse_outlined(self, Vector2(4.0, -radius * 0.85), radius * 0.4, radius * (0.2 + 0.35 * flap), Color(1.0, 1.0, 1.0, 0.7), DrawUtil.OUTLINE, 1.2)
	DrawUtil.ellipse_outlined(self, Vector2.ZERO, radius * 1.15, radius * 0.85, c)
	draw_line(Vector2(-radius * 0.2, -radius * 0.78), Vector2(-radius * 0.2, radius * 0.78), DrawUtil.OUTLINE, 4.0)
	draw_line(Vector2(-radius * 0.65, -radius * 0.6), Vector2(-radius * 0.65, radius * 0.6), DrawUtil.OUTLINE, 4.0)
	var sting := PackedVector2Array([
		Vector2(-radius * 1.1, -3.0), Vector2(-radius * 1.6, 0.0), Vector2(-radius * 1.1, 3.0),
	])
	draw_colored_polygon(sting, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(radius * 0.55, -radius * 0.15), radius * 0.13, radius * 0.2, DrawUtil.OUTLINE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
