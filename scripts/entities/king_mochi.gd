class_name KingMochi
extends Monster
## The demo's boss. Three readable attacks, faster below half health:
##   Slam   - leaps and lands on a red circle (roll out of it)
##   Roll   - aims a wide line, then rolls along it
##   Summon - calls little mochis to help
## Phase 2 adds a ring of goo shots on every landing.

var phase := 1
var pattern := ["slam", "roll", "slam", "summon", "roll", "slam", "roll"]
var pattern_index := 0
var jump_from := Vector2.ZERO
var jump_to := Vector2.ZERO
var jump_time := 1.0
var roll_dir := Vector2.RIGHT
var roll_angle := 0.0
var rolled_hit := false
var arena := Rect2(0.0, 0.0, 1400.0, 1200.0)


func _ready() -> void:
	super()
	respawns = false
	provoked = true
	stun_resist = 0.75
	leash = 999999.0
	state = "intro"
	Game.boss_ref = self


func _sight() -> float:
	return 5000.0


func _separation() -> Vector2:
	return Vector2.ZERO


func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	return super(raw, attack_element, crit_chance, knock * 0.06, crit_mult)


func _tempo() -> float:
	return 1.0 if phase == 1 else 0.75


func _ai_custom(delta: float) -> void:
	velocity = Vector2.ZERO
	if phase == 1 and hp < max_hp * 0.5:
		phase = 2
		Game.toast.emit("King Mochi is furious! Attacks come faster.", Color(1.0, 0.5, 0.4))
		Fx.shake(10.0)
		Fx.burst(global_position, Color(1.0, 0.4, 0.3), 120.0, 0.6)
	match state:
		"intro":
			if target != null and (_dist_to_target() < 430.0 or state_time > 3.0):
				Game.toast.emit("The King Mochi awakens!", Color(1.0, 0.55, 0.45))
				Fx.shake(8.0)
				_enter("recover")
				wait_time = 1.2
		"idle":
			if target != null:
				var to: Vector2 = target.global_position - global_position
				if to.length() > 150.0:
					velocity = to.normalized() * speed * 0.7
			if state_time >= wait_time and target != null:
				_start_attack(str(pattern[pattern_index % pattern.size()]))
				pattern_index += 1
		"slam":
			var p := clampf(state_time / jump_time, 0.0, 1.0)
			position = jump_from.lerp(jump_to, p)
			hop_t = p
			invuln = 0.05 if p > 0.12 and p < 0.88 else 0.0
			if state_time >= jump_time:
				hop_t = 0.0
				invuln = 0.0
				Fx.shake(9.0)
				Fx.hitstop(0.06)
				if phase == 2:
					_goo_ring(8)
				_enter("recover")
				wait_time = 0.9 * _tempo()
		"roll_windup":
			roll_angle = sin(state_time * 30.0) * 0.08
			if state_time >= 0.8 * _tempo():
				rolled_hit = false
				_enter("roll")
		"roll":
			velocity = roll_dir * 560.0
			roll_angle += delta * 14.0 * (1.0 if roll_dir.x >= 0.0 else -1.0)
			if not rolled_hit:
				for n in get_tree().get_nodes_in_group("player_side"):
					var e := n as Entity
					if e == null or e.is_dead or e.invuln > 0.0:
						continue
					if e.global_position.distance_to(global_position) < radius + e.radius:
						e.receive_hit(atk * 1.5, element, 0.0, roll_dir * 420.0)
						rolled_hit = true
						break
			if state_time >= 1.0 or (state_time > 0.2 and get_slide_collision_count() > 0):
				Fx.shake(5.0)
				roll_angle = 0.0
				_enter("recover")
				wait_time = 1.1 * _tempo()
		"summon":
			if state_time >= 0.9:
				_summon(3)
				_enter("recover")
				wait_time = 0.8
		"recover":
			if state_time >= wait_time:
				_enter("idle")
				wait_time = randf_range(0.6, 1.1) * _tempo()


func _start_attack(a: String) -> void:
	if a == "summon" and get_tree().get_nodes_in_group("boss_minion").size() >= 5:
		a = "slam"
	match a:
		"slam":
			jump_from = global_position
			jump_to = target.global_position
			# Stay inside the clearing so he never lands in the trees.
			var center := arena.get_center()
			var off := jump_to - center
			if off.length() > 340.0:
				jump_to = center + off.normalized() * 340.0
			jump_time = 1.0 * _tempo()
			Fx.telegraph_circle(jump_to, 95.0, jump_time, atk * 1.6, element, "player_side", self)
			_enter("slam")
		"roll":
			roll_dir = (target.global_position - global_position).normalized()
			var t := Fx.telegraph_line(global_position, roll_dir, 560.0, radius * 2.0, 0.8 * _tempo(), 0.0, element, "player_side", self)
			t.deals_damage = false
			_enter("roll_windup")
		_:
			Fx.text(global_position + Vector2(0.0, -110.0), "Come, my children!", Color(1.0, 0.8, 0.6), 18)
			_enter("summon")


func _goo_ring(count: int) -> void:
	for i in count:
		var dir := Vector2.from_angle(TAU * float(i) / float(count) + randf() * 0.2)
		var p := Projectile.new()
		p.position = global_position + dir * radius
		p.vel = dir * 230.0
		p.life = 2.0
		p.radius = 9.0
		p.damage = atk * 0.8
		p.element = element
		p.color = Color(0.6, 0.9, 0.5)
		Fx.add_entity(p)


func _summon(count: int) -> void:
	for i in count:
		var m := Monster.new()
		var off := Vector2.from_angle(TAU * float(i) / float(count) + randf()) * (radius + 50.0)
		m.setup("mochi", global_position + off, maxi(1, level - 6))
		m.aggressive = true
		m.provoked = true
		m.respawns = false
		m.drop_scale = 0.3
		m.add_to_group("boss_minion")
		Fx.add_entity(m)
		Fx.burst(m.position, Color(0.6, 0.9, 0.5), 30.0, 0.3)


func _on_death() -> void:
	if Game.current_map == "tower" and not Game.potion_in_boss_fight:
		Game.unlock("brave_belly")
	Game.boss_ref = null
	Game.kills += 1
	Game.boss_kills += 1
	var first := Game.boss_kills == 1
	Game.gain_xp(xp_reward)
	for i in 6:
		LootDrop.spawn(global_position, "gold", "", int(float(randi_range(20, 32)) * gold_scale))
	for i in 3:
		LootDrop.spawn(global_position, "item", "ore", 1)
	LootDrop.spawn(global_position, "item", "red_potion", 1)
	LootDrop.spawn(global_position, "item", "red_potion", 1)
	if first or randf() < 0.3:
		LootDrop.spawn(global_position, "card", "king_mochi_card", 1)
	if not Game.owns("mochi_crown"):
		LootDrop.spawn(global_position, "item", "mochi_crown", 1)
	for i in 5:
		Game.add_fragment(kind)
	for n in get_tree().get_nodes_in_group("boss_minion"):
		var m := n as Monster
		if m != null and not m.is_dead:
			Fx.burst(m.global_position, m.body_color, 30.0, 0.3)
			m.queue_free()
	Fx.burst(global_position, Color(1.0, 0.9, 0.5), 160.0, 0.8)
	Fx.shake(12.0)
	Fx.hitstop(0.15)
	if Game.main != null:
		Game.main.on_boss_defeated()
	queue_free()


func _draw() -> void:
	var c := DrawUtil.tint(body_color, flash)
	if phase == 2:
		c = DrawUtil.tint(body_color.lerp(Color(1.0, 0.55, 0.45), 0.35), flash)
	var lift := 0.0
	var sx := 1.0 + sin(anim * 2.0) * 0.03
	var sy := 1.0 - sin(anim * 2.0) * 0.03
	if state == "slam":
		lift = sin(hop_t * PI) * 90.0
		sx = 0.9
		sy = 1.1
	elif state == "roll_windup":
		sx = 1.1
		sy = 0.9
	elif state == "summon":
		var w := sin(state_time * 20.0) * 0.06
		sx = 1.0 + w
		sy = 1.0 - w
	draw_mochi(radius, lift, sx, sy, roll_angle, c, phase == 2 or state != "idle", true)
	draw_status_effects()
	DrawUtil.label(self, Vector2(0.0, -radius * 2.3 - 10.0), "Lv %d" % level, 13, Color(1.0, 0.85, 0.75))
	if state == "intro":
		DrawUtil.label(self, Vector2(0.0, -radius * 2.2), "z z z", 18, Color(0.9, 0.9, 1.0))
