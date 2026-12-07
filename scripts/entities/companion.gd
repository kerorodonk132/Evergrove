class_name Companion
extends Entity
## A party member: Brann (tank), Sena (healer) or Kit (archer). Up to 2 can
## travel with you. Their HP, attack and defense follow your own stats, so
## they stay useful at every level. They follow the party order:
##   attack - go for whatever you're fighting
##   defend - stay close and hit only what comes near you
##   back   - keep out of the fight (healer heals, archer shoots from far)
## If one falls, they get back up after a short while.

const DOWN_TIME := 12.0

var comp_id := "brann"
var info: Dictionary = {}
var role := "tank"
var atk := 10.0
var attack_cd := 0.0
var ability_cd := 3.0
var target = null
var down_left := 0.0
var waiting_for_fight := false
var facing := Vector2.RIGHT
var swing_time := 0.0
var walk_phase := 0.0
var regen_pause := 0.0
var slot := 0
## A rival Paladin's "Face me!": this companion must fight him for a while.
var forced_by: Entity = null
var forced_time := 0.0


func setup(id: String, party_slot: int) -> void:
	comp_id = id
	slot = party_slot
	info = Data.COMPANIONS[id]
	role = str(info["role"])


func _ready() -> void:
	display_name = str(info.get("name", "Brann"))
	number_color = Color(1.0, 0.65, 0.55)
	setup_body(14.0, 2, 1)
	add_to_group("player_side")
	add_to_group("companion")
	refresh()
	hp = max_hp
	Game.leveled_up.connect(_on_player_level)
	Game.changed.connect(refresh)


func _on_player_level(_l: int) -> void:
	refresh()


## Stats copy a share of the player's: tanks get more HP, the archer more attack.
func refresh() -> void:
	var d := Game.derived()
	level = Game.level
	max_hp = float(d["max_hp"]) * float(info["hp_mult"])
	def_value = float(d["def"]) * float(info.get("def_mult", 1.0))
	atk = float(d["atk"]) * float(info["atk_mult"])
	hp = minf(hp, max_hp)


func _physics_process(delta: float) -> void:
	tick_common(delta)
	if is_dead:
		velocity = Vector2.ZERO
		# Test rule: in a boss fight a downed companion stays down until it ends.
		if Game.boss_fight_active():
			down_left = maxf(down_left, 1.0)
		else:
			down_left = minf(down_left, 1.0) if waiting_for_fight else down_left
			down_left -= delta
		if down_left <= 0.0:
			waiting_for_fight = false
			is_dead = false
			hp = max_hp * 0.5
			add_to_group("player_side")
			Fx.text(global_position + Vector2(0.0, -44.0), "Back on my feet!", Color(0.9, 0.9, 1.0), 15)
		queue_redraw()
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	ability_cd = maxf(0.0, ability_cd - delta)
	swing_time = maxf(0.0, swing_time - delta)
	regen_pause = maxf(0.0, regen_pause - delta)
	forced_time = maxf(0.0, forced_time - delta)
	if regen_pause <= 0.0:
		hp = minf(max_hp, hp + max_hp * 0.03 * delta)
	var p := get_tree().get_first_node_in_group("player") as Entity
	if p == null:
		queue_redraw()
		return
	if stun > 0.0:
		velocity = Vector2.ZERO
		move_with_knockback(delta)
		queue_redraw()
		return
	if global_position.distance_to(p.global_position) > 650.0:
		position = p.global_position + _follow_offset(p)
	_use_ability(p)
	_pick_target(p)
	var order := Game.party_order
	if target != null:
		var to: Vector2 = target.global_position - global_position
		facing = to.normalized()
		var ranged := role != "tank"
		var reach: float = float(info.get("range", 0.0)) if ranged else radius + float(target.radius) + 16.0
		if ranged:
			# Ranged companions keep their distance and back off if a monster gets close.
			var keep := 150.0 if order != "back" else 230.0
			if to.length() > reach:
				velocity = to.normalized() * 150.0
			elif to.length() < keep * 0.6:
				velocity = -to.normalized() * 140.0
			else:
				velocity = Vector2.ZERO
			if to.length() <= reach and attack_cd <= 0.0:
				_shoot_at(target)
		else:
			if to.length() > reach:
				velocity = to.normalized() * 155.0
			else:
				velocity = Vector2.ZERO
				if attack_cd <= 0.0:
					attack_cd = float(info["attack_cd"])
					swing_time = 0.22
					stealth = 0.0
					target.receive_hit(atk * out_mult(), "neutral", 0.05, facing * 120.0)
					regen_pause = 4.0
	else:
		var goal := p.global_position + _follow_offset(p)
		var to2 := goal - global_position
		if to2.length() > 26.0:
			velocity = to2.normalized() * minf(210.0, to2.length() * 3.0)
			facing = to2.normalized()
		else:
			velocity = Vector2.ZERO
	velocity += _keep_apart()
	move_with_knockback(delta)
	if velocity.length() > 20.0:
		walk_phase += delta * 11.0
	queue_redraw()


func _follow_offset(p: Entity) -> Vector2:
	var back := -1.0 if p.global_position.x >= global_position.x else 1.0
	var spread := -22.0 if slot == 0 else 26.0
	var dist := 70.0 if Game.party_order == "back" else 40.0
	return Vector2(back * dist, spread)


func _keep_apart() -> Vector2:
	var push := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("companion"):
		if n == self:
			continue
		var c := n as Node2D
		var d := global_position - c.global_position
		if d.length() < 28.0 and d.length() > 0.01:
			push += d.normalized() * (28.0 - d.length()) * 4.0
	return push


## Taunted by a rival Paladin: go for him whatever the orders say.
func force_target(by: Entity, seconds: float) -> void:
	forced_by = by
	forced_time = seconds
	target = by
	Fx.text(global_position + Vector2(0.0, -46.0), "Grr!", Color(1.0, 0.6, 0.5), 13)


func _pick_target(p: Entity) -> void:
	if forced_time > 0.0 and forced_by != null and is_instance_valid(forced_by) and not forced_by.is_dead:
		target = forced_by
		return
	if target != null and (not is_instance_valid(target) or target.is_dead):
		target = null
	var order := Game.party_order
	# How far from the player a monster may be before this companion goes for it.
	var leash := 300.0
	if order == "defend":
		leash = 170.0
	elif order == "back":
		leash = 90.0 if role == "tank" else (float(info.get("range", 0.0)) if role == "archer" else 0.0)
	if role == "healer" and order == "back":
		target = null
		return
	var best = null
	var best_d := 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var from_player := e.global_position.distance_to(p.global_position)
		if from_player > leash:
			continue
		# "Attack": everyone focuses what's closest to you; otherwise closest to them.
		var d := from_player if order == "attack" else e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	target = best


func _shoot_at(t: Entity, spread: float = 0.0) -> void:
	attack_cd = float(info["attack_cd"])
	swing_time = 0.2
	var p := Projectile.new()
	p.position = global_position + Vector2(0.0, -8.0)
	p.vel = (t.global_position - global_position).normalized().rotated(spread) * 560.0
	p.life = float(info.get("range", 300.0)) / 560.0 + 0.15
	stealth = 0.0
	p.damage = atk * out_mult()
	p.element = "holy" if role == "healer" else "neutral"
	p.target_group = "enemies"
	p.color = Color(1.0, 0.95, 0.6) if role == "healer" else Color(0.95, 0.9, 0.7)
	p.style = "orb" if role == "healer" else "arrow"
	p.radius = 6.0
	p.knock = 60.0
	Fx.add_entity(p)


## Role skills on a timer: Brann taunts, Sena heals, Kit fires a volley.
func _use_ability(p: Entity) -> void:
	if ability_cd > 0.0:
		return
	match role:
		"tank":
			var pulled := 0
			for n in get_tree().get_nodes_in_group("enemies"):
				var m := n as Monster
				if m != null and not m.is_dead and m.global_position.distance_to(global_position) < 170.0:
					m.taunt(self, 3.0)
					pulled += 1
			if pulled > 0:
				ability_cd = 8.0
				Fx.text(global_position + Vector2(0.0, -46.0), "Over here!", Color(1.0, 0.8, 0.6), 14)
				Fx.burst(global_position, Color(1.0, 0.75, 0.5), 60.0, 0.35)
		"healer":
			var worst: Entity = null
			var worst_frac := 0.7
			for n in get_tree().get_nodes_in_group("player_side"):
				var ally := n as Entity
				if ally == null or ally.is_dead or ally.global_position.distance_to(global_position) > 260.0:
					continue
				var frac := ally.hp / maxf(1.0, ally.max_hp)
				if frac < worst_frac:
					worst_frac = frac
					worst = ally
			if worst != null:
				# 20% of the patient's max HP: steady help, not a full refill.
				worst.heal(worst.max_hp * 0.2)
				Fx.burst(worst.global_position, Color(1.0, 0.95, 0.6), 34.0, 0.4)
				Sfx.play("heal", 0.05, -6.0)
				ability_cd = 5.0
		"archer":
			if target != null and is_instance_valid(target) and global_position.distance_to(target.global_position) <= float(info.get("range", 300.0)):
				for i in 3:
					var t := target as Entity
					_shoot_at(t, -0.12 + 0.12 * float(i))
				Fx.text(global_position + Vector2(0.0, -46.0), "Volley!", Color(1.0, 0.9, 0.6), 14)
				ability_cd = 10.0


func _on_hurt(_amount: float, _crit: bool) -> void:
	regen_pause = 4.0


func _on_death() -> void:
	down_left = DOWN_TIME
	remove_from_group("player_side")
	target = null
	if Game.boss_fight_active():
		waiting_for_fight = true
		Game.toast.emit("%s is down until the fight ends!" % display_name, Color(1.0, 0.7, 0.5))
	else:
		Game.toast.emit("%s is down! Back in %d seconds." % [display_name, int(DOWN_TIME)], Color(1.0, 0.7, 0.5))


func _draw() -> void:
	var col: Color = info.get("color", Color(0.72, 0.75, 0.82))
	var acc: Color = info.get("accent", Color(0.3, 0.45, 0.85))
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 14.0)
	if is_dead:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 6.0), 17.0, 8.0, col)
		DrawUtil.circle_outlined(self, Vector2(-16.0, 4.0), 8.0, col.darkened(0.1))
		DrawUtil.label(self, Vector2(0.0, -20.0), "z z", 14, Color(0.85, 0.85, 1.0))
		return
	self_modulate.a = 0.4 if stealth > 0.0 else 1.0
	draw_status_effects()
	if ward_time > 0.0:
		draw_arc(Vector2(0.0, -14.0), 25.0, 0.0, TAU, 28, Color(0.6, 0.8, 1.0, 0.6), 2.5, true)
	if buff_time > 0.0:
		draw_arc(Vector2(0.0, 8.0), 20.0, 0.0, TAU, 24, Color(1.0, 0.9, 0.5, 0.6), 2.0, true)
	var side := 1.0 if facing.x >= 0.0 else -1.0
	var bob := absf(sin(walk_phase)) * 2.0 if velocity.length() > 20.0 else 0.0
	var y := -bob
	var c := DrawUtil.tint(col, flash)
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0), 4.5, 3.0, Color(0.3, 0.3, 0.35), DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0), 4.5, 3.0, Color(0.3, 0.3, 0.35), DrawUtil.OUTLINE, 1.5)
	if role == "healer":
		# Long robe.
		var robe := PackedVector2Array([Vector2(-9.0, -6.0 + y), Vector2(9.0, -6.0 + y), Vector2(13.0, 12.0), Vector2(-13.0, 12.0)])
		draw_colored_polygon(robe, c)
		robe.append(robe[0])
		draw_polyline(robe, DrawUtil.OUTLINE, 2.0, true)
		draw_line(Vector2(0.0, -4.0 + y), Vector2(0.0, 10.0), acc, 2.5)
	else:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 2.0 + y), 12.0, 10.5, c)
		draw_line(Vector2(-10.0, 5.0 + y), Vector2(10.0, 5.0 + y), Color(0.5, 0.3, 0.2), 3.0)
	var head := Vector2(0.0, -12.0 + y)
	var skin := Color(0.95, 0.78, 0.62)
	match role:
		"tank":
			DrawUtil.circle_outlined(self, head, 10.0, c)
			draw_rect(Rect2(head.x - 6.0 + side * 1.5, head.y - 1.5, 12.0, 3.0), DrawUtil.OUTLINE)
			draw_line(head + Vector2(0.0, -10.0), head + Vector2(side * -6.0, -17.0), Color(0.85, 0.25, 0.3), 3.0, true)
		"healer":
			DrawUtil.circle_outlined(self, head, 9.0, skin)
			DrawUtil.ellipse_outlined(self, head + Vector2(0.0, -4.0), 10.5, 6.0, acc)
			draw_circle(head + Vector2(side * 3.0 - 2.5, 1.0), 1.3, DrawUtil.OUTLINE)
			draw_circle(head + Vector2(side * 3.0 + 2.5, 1.0), 1.3, DrawUtil.OUTLINE)
		"archer":
			DrawUtil.circle_outlined(self, head, 9.0, skin)
			var hood := PackedVector2Array([head + Vector2(-10.0, 2.0), head + Vector2(-6.0, -10.0), head + Vector2(side * 4.0, -14.0), head + Vector2(10.0, -6.0), head + Vector2(10.0, 2.0)])
			draw_colored_polygon(hood, c.darkened(0.15))
			draw_circle(head + Vector2(side * 3.0 - 2.5, 1.0), 1.3, DrawUtil.OUTLINE)
			draw_circle(head + Vector2(side * 3.0 + 2.5, 1.0), 1.3, DrawUtil.OUTLINE)
	var hand := Vector2(side * 11.0, 3.0 + y)
	match role:
		"tank":
			var ang := Vector2(side * 0.5, 1.0).angle()
			if swing_time > 0.0:
				ang = facing.angle() - 1.0 + 2.0 * (1.0 - swing_time / 0.22)
			var tip := hand + Vector2.from_angle(ang) * 22.0
			draw_line(hand, tip, DrawUtil.OUTLINE, 6.0, true)
			draw_line(hand, tip, Color(0.85, 0.88, 0.95), 3.5, true)
			var sh := Vector2(-side * 11.0, 4.0 + y)
			DrawUtil.ellipse_outlined(self, sh, 6.5, 9.0, acc)
			draw_circle(sh, 2.5, Color(1.0, 0.85, 0.35))
		"healer":
			draw_line(hand + Vector2(0.0, 10.0), hand + Vector2(0.0, -20.0), Color(0.55, 0.38, 0.22), 3.0, true)
			var glow := 1.0 if swing_time > 0.0 else 0.6
			draw_circle(hand + Vector2(0.0, -22.0), 4.5, Color(1.0, 0.95, 0.6, glow))
		"archer":
			var aim := facing.angle()
			var bow_c := hand + Vector2.from_angle(aim) * 4.0
			draw_arc(bow_c, 11.0, aim - 1.2, aim + 1.2, 12, Color(0.55, 0.36, 0.2), 3.0, true)
			var a1 := bow_c + Vector2.from_angle(aim - 1.2) * 11.0
			var a2 := bow_c + Vector2.from_angle(aim + 1.2) * 11.0
			draw_line(a1, a2, Color(0.9, 0.9, 0.9, 0.8), 1.0)
	draw_hp_bar(-36.0, 30.0)
	DrawUtil.label(self, Vector2(0.0, -40.0), display_name, 11, Color(0.85, 0.9, 1.0))
