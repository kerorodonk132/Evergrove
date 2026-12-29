class_name Companion
extends Entity
## A party member: Brann (tank), Sena (healer) or Kit (archer). Up to 2 can
## travel with you. Their HP, attack and defense follow your own stats, so
## they stay useful at every level. They choose their own tactics (see _think):
##   Brann - pulls enemies off whoever they're hurting, the weakest ally first
##   Sena  - stays behind you, out of reach, and heals
##   Kit   - hunts healers and casters, finishes the weak, stops enemy heals
## Anyone badly hurt falls back behind you. If one falls, they get back up
## after a short while, except in a boss fight: then not until it ends.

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
## Companions choose their own tactics (no orders): what they decided is shown
## on the HUD. They rethink a few times a second.
var tactic := "Following"
var _think_cd := 0.0
var _goal := Vector2.ZERO
var _threat: Entity = null
var _stop_heal: Entity = null
## For the crash trail: note the first update and first drawing once.
var _noted_tick := false
var _noted_draw := false
## The side the sprite faces (1 right, -1 left), kept through straight up or
## down moves and attacks.
var _sheet_side := 1.0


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
	steer_around = true
	steer_max = 230.0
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
	if not _noted_tick:
		_noted_tick = true
		CrashTrail.note("%s: first update" % display_name)
	tick_common(delta)
	if is_dead:
		velocity = Vector2.ZERO
		# In a boss fight a downed companion stays down until the fight ends.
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
	_think_cd -= delta
	if _think_cd <= 0.0:
		_think_cd = 0.3
		_think(p)
	_use_ability(p)
	_act(p)
	velocity += _keep_apart()
	# Out of tower hazards, and slowed in deep water like everyone else.
	velocity += Hazard.steer(get_tree(), global_position, radius) * 190.0
	velocity *= move_mult()
	move_with_knockback(delta)
	if velocity.length() > 20.0:
		walk_phase += delta * 11.0
	queue_redraw()


func _follow_offset(p: Entity) -> Vector2:
	var back := -1.0 if p.global_position.x >= global_position.x else 1.0
	var spread := -22.0 if slot == 0 else 26.0
	return Vector2(back * 40.0, spread)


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


## Taunted by a rival Paladin: go for him whatever they'd planned.
func force_target(by: Entity, seconds: float) -> void:
	forced_by = by
	forced_time = seconds
	target = by
	Fx.text(global_position + Vector2(0.0, -46.0), "Grr!", Color(1.0, 0.6, 0.5), 13)


# ---------------------------------------------------------------- tactics

## Look at the fight and decide what to do (target, where to stand, label).
func _think(p: Entity) -> void:
	_stop_heal = null
	if forced_time > 0.0 and forced_by != null and is_instance_valid(forced_by) and not forced_by.is_dead:
		target = forced_by
		tactic = "Taunted by %s" % _name_of(forced_by)
		_goal = Vector2.ZERO
		return
	var foes := _foes_near(p.global_position, 460.0)
	_threat = _closest(foes, global_position)
	if foes.is_empty():
		target = null
		tactic = "Following"
		_goal = p.global_position + _follow_offset(p)
		return
	# Hurt and something is on top of me: get behind the player first.
	if hp < max_hp * 0.3 and _threat != null and _threat.global_position.distance_to(global_position) < 150.0:
		_goal = p.global_position + (p.global_position - _threat.global_position).normalized() * 90.0
		target = _threat if role != "tank" else null
		tactic = "Falling back"
		return
	match role:
		"tank":
			_think_tank(p, foes)
		"healer":
			_think_healer(p, foes)
		_:
			_think_archer(p, foes)


## Brann: peel enemies off whoever they're hurting, the weakest ally first.
func _think_tank(p: Entity, foes: Array) -> void:
	var best: Entity = null
	var best_score := -1.0
	for e in foes:
		var victim := _victim_of(e)
		if victim == null or victim == self:
			continue
		var score := 1.0 - victim.hp / maxf(1.0, victim.max_hp)
		if victim is Companion:
			score += 0.3
		if score > best_score:
			best_score = score
			best = e
	_goal = Vector2.ZERO
	if best != null:
		target = best
		tactic = "Protecting %s" % _name_of(_victim_of(best))
	else:
		target = _closest(foes, p.global_position)
		tactic = "Holding the line"


## Sena: stay behind the player, away from enemies, and keep everyone alive.
func _think_healer(p: Entity, foes: Array) -> void:
	var center := Vector2.ZERO
	for e in foes:
		center += (e as Entity).global_position
	center /= float(foes.size())
	var away := (p.global_position - center).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	_goal = p.global_position + away * 120.0 + away.orthogonal() * (30.0 if slot == 0 else -30.0)
	if _threat != null and _threat.global_position.distance_to(global_position) < 130.0:
		_goal = global_position + (global_position - _threat.global_position).normalized() * 120.0
		tactic = "Staying safe"
	elif _most_hurt(0.7) != null:
		tactic = "Healing"
	else:
		tactic = "Supporting you"
	target = _closest(foes, p.global_position)


## Kit: stop healers, then casters, then finish off the weak, else help the player.
func _think_archer(p: Entity, foes: Array) -> void:
	var rng := float(info.get("range", 300.0))
	_goal = Vector2.ZERO
	var pick: Entity = null
	var why := ""
	for e in foes:
		var r := e as Rival
		if r != null and r.role == "priest" and r.state == "heal" and r.global_position.distance_to(global_position) < rng + 80.0:
			pick = r
			why = "Stopping %s's heal" % r.display_name
			_stop_heal = r
			break
	if pick == null:
		var best_score := 1.0e9
		for e in foes:
			var ent := e as Entity
			var d := ent.global_position.distance_to(global_position)
			var score := d
			var rv := ent as Rival
			if rv != null and (rv.role == "priest" or rv.role == "mage"):
				score -= 300.0
			if ent.hp < ent.max_hp * 0.3:
				score -= 200.0
			if score < best_score:
				best_score = score
				pick = ent
		if pick != null:
			var rp := pick as Rival
			if rp != null and (rp.role == "priest" or rp.role == "mage"):
				why = "Hunting %s" % rp.display_name
			elif pick.hp < pick.max_hp * 0.3:
				why = "Finishing %s" % _name_of(pick)
			else:
				why = "Covering you"
	target = pick
	tactic = why


func route_goal() -> Vector2:
	if target != null and is_instance_valid(target):
		return (target as Node2D).global_position
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p.global_position if p != null else Vector2.INF


## Move and attack according to the plan.
func _act(p: Entity) -> void:
	if target != null and (not is_instance_valid(target) or target.is_dead):
		target = null
	var fleeing := tactic == "Falling back" or tactic == "Staying safe"
	if target == null or (fleeing and role == "tank"):
		var goal := _goal if _goal != Vector2.ZERO else p.global_position + _follow_offset(p)
		_walk_to(goal, 210.0)
		return
	var to: Vector2 = target.global_position - global_position
	facing = to.normalized()
	if role == "tank":
		var reach := radius + float(target.radius) + 16.0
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
		return
	var rng := float(info.get("range", 300.0))
	if role == "healer" or fleeing:
		_walk_to(_goal, 180.0)
	elif to.length() > rng:
		velocity = to.normalized() * 150.0
	elif _threat != null and _threat.global_position.distance_to(global_position) < 110.0:
		velocity = (global_position - _threat.global_position).normalized() * 150.0
	else:
		velocity = Vector2.ZERO
	if to.length() <= rng and attack_cd <= 0.0:
		_shoot_at(target)


func _walk_to(goal: Vector2, spd: float) -> void:
	var to := goal - global_position
	if to.length() > 20.0:
		velocity = to.normalized() * minf(spd, to.length() * 3.0)
		facing = to.normalized()
	else:
		velocity = Vector2.ZERO


func _foes_near(at: Vector2, r: float) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e != null and not e.is_dead and e.global_position.distance_to(at) <= r:
			out.append(e)
	return out


func _closest(list: Array, at: Vector2) -> Entity:
	var best: Entity = null
	var best_d := 1.0e9
	for e in list:
		var ent := e as Entity
		var d := ent.global_position.distance_to(at)
		if d < best_d:
			best_d = d
			best = ent
	return best


## Who this enemy is going after (monsters and rivals keep a target).
func _victim_of(e: Entity) -> Entity:
	var m := e as Monster
	if m == null or m.target == null or not is_instance_valid(m.target):
		return null
	var v := m.target as Entity
	if v == null or v.is_dead:
		return null
	return v


func _name_of(e: Entity) -> String:
	if e == null:
		return "?"
	if e is Player:
		return "you"
	if e is Companion or e is Monster:
		return str(e.get("display_name"))
	return "?"


func _most_hurt(below: float) -> Entity:
	var worst: Entity = null
	var worst_frac := below
	for n in get_tree().get_nodes_in_group("player_side"):
		var ally := n as Entity
		if ally == null or ally.is_dead or ally.global_position.distance_to(global_position) > 260.0:
			continue
		var frac := ally.hp / maxf(1.0, ally.max_hp)
		if frac < worst_frac:
			worst_frac = frac
			worst = ally
	return worst


## heavy: Kit's heal-stopping shot (hits harder and knocks hard enough to
## break a spell).
func _shoot_at(t: Entity, spread: float = 0.0, heavy: bool = false) -> void:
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
	if heavy:
		p.damage *= 1.5
		p.knock = 240.0
		p.radius = 8.0
		p.color = Color(1.0, 0.8, 0.4)
	Fx.add_entity(p)


## Role skills on a timer: Brann taunts, Sena heals, Kit fires a volley.
func _use_ability(p: Entity) -> void:
	if ability_cd > 0.0:
		return
	match role:
		"tank":
			# Taunt when it helps: something nearby is after someone else,
			# or three or more are close.
			var near: Array = []
			var peel := false
			for n in get_tree().get_nodes_in_group("enemies"):
				var m := n as Monster
				if m != null and not m.is_dead and m.global_position.distance_to(global_position) < 170.0:
					near.append(m)
					var v := _victim_of(m)
					if v != null and v != self:
						peel = true
			if peel or near.size() >= 3:
				for m2 in near:
					(m2 as Monster).taunt(self, 3.0)
			if (peel or near.size() >= 3) and not near.is_empty():
				ability_cd = 8.0
				Fx.text(global_position + Vector2(0.0, -46.0), "Over here!", Color(1.0, 0.8, 0.6), 14)
				Fx.burst(global_position, Color(1.0, 0.75, 0.5), 60.0, 0.35)
		"healer":
			var worst := _most_hurt(0.7)
			if worst != null:
				# 20% of the patient's max HP: steady help, not a full refill.
				worst.heal(worst.max_hp * 0.2)
				Fx.burst(worst.global_position, Color(1.0, 0.95, 0.6), 34.0, 0.4)
				Sfx.play("heal", 0.05, -6.0)
				ability_cd = 5.0
		"archer":
			if _stop_heal != null and is_instance_valid(_stop_heal) and not _stop_heal.is_dead and global_position.distance_to(_stop_heal.global_position) <= float(info.get("range", 300.0)) + 40.0:
				# A heavy shot that knocks the healer out of her spell.
				_shoot_at(_stop_heal, 0.0, true)
				ability_cd = 9.0
				Fx.text(global_position + Vector2(0.0, -46.0), "Stop that!", Color(1.0, 0.85, 0.5), 14)
				return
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
	if not _noted_draw:
		_noted_draw = true
		CrashTrail.note("%s: first drawing" % display_name)
	if FolkSprites.on() and Player.companion_sheet(comp_id) != null:
		_draw_sheet()
		return
	if FolkSprites.on() and FolkSprites.has(comp_id):
		_draw_sprite()
		return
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


## The sprite look: their hand-drawn picture, bobbing as they walk. Brann leans
## into a swing with a slash, Sena's staff glows when she casts, Kit rocks back
## on a shot; knocked out, they lie down until they get back up.
func _draw_sprite() -> void:
	var side := 1.0 if facing.x >= 0.0 else -1.0
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 14.0)
	if is_dead:
		FolkSprites.draw(self, comp_id, Vector2(16.0 * side, 10.0), FolkSprites.SCALE, side, -PI * 0.5 * side, Color(0.8, 0.8, 0.88))
		DrawUtil.label(self, Vector2(0.0, -20.0), "z z", 14, Color(0.85, 0.85, 1.0))
		return
	self_modulate.a = 0.4 if stealth > 0.0 else 1.0
	draw_status_effects()
	if ward_time > 0.0:
		draw_arc(Vector2(0.0, -14.0), 25.0, 0.0, TAU, 28, Color(0.6, 0.8, 1.0, 0.6), 2.5, true)
	if buff_time > 0.0:
		draw_arc(Vector2(0.0, 8.0), 20.0, 0.0, TAU, 24, Color(1.0, 0.9, 0.5, 0.6), 2.0, true)
	var moving := velocity.length() > 20.0
	var bob := absf(sin(walk_phase)) * 2.0 if moving else 0.0
	var lean := sin(walk_phase) * 0.06 if moving else 0.0
	if swing_time > 0.0:
		var st := 1.0 - swing_time / 0.22
		lean = side * 0.28 * sin(clampf(st, 0.0, 1.0) * PI) if role == "tank" else -side * 0.12
	var tint := Color.WHITE.lerp(Color(1.0, 0.45, 0.45), clampf(flash, 0.0, 1.0))
	FolkSprites.draw(self, comp_id, Vector2(0.0, 14.0 - bob), FolkSprites.SCALE, side, lean, tint)
	if role == "tank" and swing_time > 0.0:
		var sw := clampf(1.0 - swing_time / 0.22, 0.0, 1.0)
		var ang := facing.angle()
		draw_arc(Vector2(side * 8.0, -6.0), 24.0, ang - 1.2 + sw * 0.5, ang - 1.2 + sw * 2.4, 12, Color(1.0, 1.0, 1.0, 0.85 * (1.0 - sw)), 3.0, true)
	if role == "healer" and swing_time > 0.0:
		draw_circle(Vector2(8.0 * side, -20.0 - bob), 6.0, Color(1.0, 0.95, 0.6, 0.55))
	draw_hp_bar(-40.0, 30.0)
	DrawUtil.label(self, Vector2(0.0, -46.0), display_name, 11, Color(0.85, 0.9, 1.0))


## The sprite look with their animation sheet (laid out like the classes'):
## standing, running, walking away, attacking, hurt, and lying down when out.
func _draw_sheet() -> void:
	var sheet := Player.companion_sheet(comp_id)
	var side := 1.0 if facing.x >= 0.0 else -1.0
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 14.0)
	var tint := Color.WHITE.lerp(Color(1.0, 0.45, 0.45), clampf(flash, 0.0, 1.0))
	if is_dead:
		Player.draw_sheet_frame(self, sheet, "down", 3, side, 0.0, Color(0.85, 0.85, 0.92), Vector2(0.0, 14.0))
		DrawUtil.label(self, Vector2(0.0, -20.0), "z z", 14, Color(0.85, 0.85, 1.0))
		return
	self_modulate.a = 0.4 if stealth > 0.0 else 1.0
	draw_status_effects()
	if ward_time > 0.0:
		draw_arc(Vector2(0.0, -14.0), 25.0, 0.0, TAU, 28, Color(0.6, 0.8, 1.0, 0.6), 2.5, true)
	if buff_time > 0.0:
		draw_arc(Vector2(0.0, 8.0), 20.0, 0.0, TAU, 24, Color(1.0, 0.9, 0.5, 0.6), 2.0, true)
	var anim := "idle"
	var frame := int(float(Time.get_ticks_msec()) * 0.004 + float(slot)) % Player.sprite_frames("idle")
	var back_view := facing.y < -0.6 and absf(facing.x) < 0.5
	# Turn left or right only on a clear sideways move or aim (no flicking
	# when the target is straight above or below).
	if absf(facing.x) > 0.3:
		_sheet_side = signf(facing.x)
	side = _sheet_side
	var lift := 0.0
	if swing_time > 0.0:
		var prog := clampf(1.0 - swing_time / 0.22, 0.0, 1.0)
		var steep := absf(facing.y) > absf(facing.x) * 1.2
		if steep and facing.y < 0.0:
			# Attacking upward: seen from behind, thrusting up.
			anim = "back"
			frame = 0
			lift = -sin(prog * PI) * 5.0
		else:
			anim = "attack"
			var n := Player.sprite_frames("attack")
			frame = clampi(int(prog * float(n)), 0, n - 1)
			if steep:
				lift = sin(prog * PI) * 3.0
	elif flash > 0.35:
		anim = "down"
		frame = 0
	elif velocity.length() > 20.0:
		anim = "back" if back_view else "run"
		frame = int(fposmod(walk_phase, TAU) / TAU * float(Player.sprite_frames(anim))) % Player.sprite_frames(anim)
	elif back_view:
		anim = "back"
		frame = 0
	Player.draw_sheet_frame(self, sheet, anim, frame, side, 0.0, tint, Vector2(0.0, 14.0 + lift))
	draw_hp_bar(-36.0, 30.0)
	DrawUtil.label(self, Vector2(0.0, -42.0), display_name, 11, Color(0.85, 0.9, 1.0))
