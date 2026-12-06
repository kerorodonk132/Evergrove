class_name Companion
extends Entity
## Brann, the hireable shield knight. He follows you, fights nearby
## monsters and draws their attention. If he falls, he gets back up.

const DOWN_TIME := 12.0
const ARMOR := Color(0.72, 0.75, 0.82)
const SKIN := Color(0.95, 0.78, 0.62)

var atk := 10.0
var attack_cd := 0.0
var target = null
var down_left := 0.0
var facing := Vector2.RIGHT
var swing_time := 0.0
var walk_phase := 0.0
var regen_pause := 0.0


func _ready() -> void:
	display_name = "Brann"
	number_color = Color(1.0, 0.65, 0.55)
	setup_body(14.0, 2, 1)
	add_to_group("player_side")
	add_to_group("companion")
	refresh()
	hp = max_hp
	Game.leveled_up.connect(func(_l: int) -> void: refresh())


func refresh() -> void:
	level = Game.level
	var g := CombatMath.growth(Game.level)
	max_hp = (220.0 + float(Game.level) * 30.0) * g
	def_value = 12.0 + float(Game.level) * 2.0
	atk = (10.0 + float(Game.level) * 3.0) * g
	hp = minf(hp, max_hp)


func _physics_process(delta: float) -> void:
	tick_common(delta)
	if is_dead:
		velocity = Vector2.ZERO
		down_left -= delta
		if down_left <= 0.0:
			is_dead = false
			hp = max_hp * 0.5
			add_to_group("player_side")
			Fx.text(global_position + Vector2(0.0, -44.0), "Back on my feet!", Color(0.9, 0.9, 1.0), 15)
		queue_redraw()
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	swing_time = maxf(0.0, swing_time - delta)
	regen_pause = maxf(0.0, regen_pause - delta)
	if regen_pause <= 0.0:
		hp = minf(max_hp, hp + max_hp * 0.03 * delta)
	var p := get_tree().get_first_node_in_group("player") as Entity
	if p == null:
		queue_redraw()
		return
	if global_position.distance_to(p.global_position) > 650.0:
		position = p.global_position + Vector2(-36.0, 18.0)
	_pick_target(p)
	if target != null:
		var to: Vector2 = target.global_position - global_position
		var reach: float = radius + float(target.radius) + 16.0
		facing = to.normalized()
		if to.length() > reach:
			velocity = to.normalized() * 155.0
		else:
			velocity = Vector2.ZERO
			if attack_cd <= 0.0:
				attack_cd = 1.0
				swing_time = 0.22
				target.receive_hit(atk, "neutral", 0.05, facing * 120.0)
				regen_pause = 4.0
	else:
		var goal := p.global_position + Vector2(-38.0 if p.global_position.x >= global_position.x else 38.0, 20.0)
		var to2 := goal - global_position
		if to2.length() > 26.0:
			velocity = to2.normalized() * minf(200.0, to2.length() * 3.0)
			facing = to2.normalized()
		else:
			velocity = Vector2.ZERO
	move_with_knockback(delta)
	if velocity.length() > 20.0:
		walk_phase += delta * 11.0
	queue_redraw()


func _pick_target(p: Entity) -> void:
	if target != null and (not is_instance_valid(target) or target.is_dead):
		target = null
	var best = null
	var best_d := 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		if e.global_position.distance_to(p.global_position) > 240.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	target = best


func _on_hurt(_amount: float, _crit: bool) -> void:
	regen_pause = 4.0


func _on_death() -> void:
	down_left = DOWN_TIME
	remove_from_group("player_side")
	target = null
	Game.toast.emit("Brann is down! He'll be back in %d seconds." % int(DOWN_TIME), Color(1.0, 0.7, 0.5))


func _draw() -> void:
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 14.0)
	if is_dead:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 6.0), 17.0, 8.0, ARMOR)
		DrawUtil.circle_outlined(self, Vector2(-16.0, 4.0), 8.0, ARMOR.darkened(0.1))
		DrawUtil.label(self, Vector2(0.0, -20.0), "z z", 14, Color(0.85, 0.85, 1.0))
		return
	var side := 1.0 if facing.x >= 0.0 else -1.0
	var bob := absf(sin(walk_phase)) * 2.0 if velocity.length() > 20.0 else 0.0
	var y := -bob
	var c := DrawUtil.tint(ARMOR, flash)
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0), 4.5, 3.0, Color(0.3, 0.3, 0.35), DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0), 4.5, 3.0, Color(0.3, 0.3, 0.35), DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(0.0, 2.0 + y), 12.0, 10.5, c)
	draw_line(Vector2(-10.0, 5.0 + y), Vector2(10.0, 5.0 + y), Color(0.5, 0.3, 0.2), 3.0)
	var head := Vector2(0.0, -12.0 + y)
	DrawUtil.circle_outlined(self, head, 10.0, c)
	draw_rect(Rect2(head.x - 6.0 + side * 1.5, head.y - 1.5, 12.0, 3.0), DrawUtil.OUTLINE)
	draw_line(head + Vector2(0.0, -10.0), head + Vector2(side * -6.0, -17.0), Color(0.85, 0.25, 0.3), 3.0, true)
	# sword
	var hand := Vector2(side * 11.0, 3.0 + y)
	var ang := Vector2(side * 0.5, 1.0).angle()
	if swing_time > 0.0:
		ang = facing.angle() - 1.0 + 2.0 * (1.0 - swing_time / 0.22)
	var tip := hand + Vector2.from_angle(ang) * 22.0
	draw_line(hand, tip, DrawUtil.OUTLINE, 6.0, true)
	draw_line(hand, tip, Color(0.85, 0.88, 0.95), 3.5, true)
	# shield on the other side
	var sh := Vector2(-side * 11.0, 4.0 + y)
	DrawUtil.ellipse_outlined(self, sh, 6.5, 9.0, Color(0.3, 0.45, 0.85))
	draw_circle(sh, 2.5, Color(1.0, 0.85, 0.35))
	draw_hp_bar(-36.0, 30.0)
	DrawUtil.label(self, Vector2(0.0, -40.0), "Brann", 11, Color(0.85, 0.9, 1.0))
