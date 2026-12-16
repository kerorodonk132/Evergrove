class_name FieldBoss
extends Monster
## A field boss (see FieldBosses): a giant of a local monster with its own
## readable attacks.
## Below half HP it goes berserk (Monster.go_berserk): +20% Defense, speed and
## damage, attacks come faster, plus:
##   Gloop, the Great Mochi - leaps onto a red circle, rolls along a line,
##                            calls mochis; goo ring on every landing (phase 2)
##   The Nightmother        - dives along a line, fans of shadow bolts,
##                            calls nightwings; dives twice in a row (phase 2)
##   Old Thornback          - can't move: roots burst under you, thorn volleys,
##                            a bramble ring around itself, calls saplings

const PATTERNS := {
	"mochi": ["slam", "roll", "slam", "summon", "roll", "slam"],
	"nightwing": ["dive", "bolts", "dive", "summon", "bolts", "dive"],
	"thornling": ["roots", "volley", "bramble", "roots", "summon", "volley"],
}
const MAX_MINIONS := 4

var map_id := ""
var phase := 1
var pattern: Array = []
var pattern_index := 0
var jump_from := Vector2.ZERO
var jump_to := Vector2.ZERO
var jump_time := 1.0
var dash_dir := Vector2.RIGHT
var dash_speed := 560.0
var dives_left := 0
var arena := Rect2()


func setup_boss(map: String, kind_id: String, pos: Vector2, lvl: int) -> void:
	map_id = map
	setup(kind_id, pos, lvl)
	ai = "custom"
	pattern = PATTERNS.get(kind_id, PATTERNS["mochi"])


func _ready() -> void:
	super()
	respawns = false
	aggressive = true
	stun_resist = 0.75
	leash = 900.0
	Game.field_boss_ref = self


func _sight() -> float:
	return 700.0 if provoked else 320.0


func _separation() -> Vector2:
	return Vector2.ZERO


func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	provoked = true
	return super(raw, attack_element, crit_chance, knock * 0.08, crit_mult)


func _tempo() -> float:
	return 1.0 if phase == 1 else 0.75


func _ai_custom(delta: float) -> void:
	velocity = Vector2.ZERO
	if phase == 1 and hp < max_hp * 0.5:
		phase = 2
		Game.toast.emit("%s goes berserk! Faster, tougher and hitting harder." % display_name, Color(1.0, 0.5, 0.4))
		go_berserk()
	match state:
		"idle":
			if target == null:
				# Nobody to fight: drift back to its spot.
				if speed > 0.0 and global_position.distance_to(home) > 40.0:
					velocity = (home - global_position).normalized() * speed * 0.6
				return
			var to: Vector2 = target.global_position - global_position
			if speed > 0.0 and to.length() > 160.0:
				velocity = to.normalized() * speed * 0.75
			if state_time >= wait_time:
				_start_attack(str(pattern[pattern_index % pattern.size()]))
				pattern_index += 1
		"slam":
			var p := clampf(state_time / jump_time, 0.0, 1.0)
			position = jump_from.lerp(jump_to, p)
			hop_t = p
			invuln = 0.05 if p > 0.15 and p < 0.85 else 0.0
			if state_time >= jump_time:
				hop_t = 0.0
				invuln = 0.0
				Fx.shake(7.0)
				if phase == 2:
					_ring(8, Color(0.6, 0.9, 0.5), 0.7)
				_recover(0.9)
		"windup":
			if state_time >= 0.8 * _tempo():
				dash_hit = false
				_enter("dash")
		"dash":
			velocity = dash_dir * dash_speed * berserk_speed()
			if not dash_hit:
				for n in get_tree().get_nodes_in_group("player_side"):
					var e := n as Entity
					if e == null or e.is_dead or e.invuln > 0.0:
						continue
					if e.global_position.distance_to(global_position) < radius + e.radius:
						e.receive_hit(atk * 1.5, element, 0.0, dash_dir * 380.0)
						dash_hit = true
						break
			if state_time >= 0.9 or (state_time > 0.2 and get_slide_collision_count() > 0):
				if dives_left > 0 and target != null:
					dives_left -= 1
					_aim_dash(0.55)
				else:
					_recover(1.0)
		"cast":
			if state_time >= wait_time:
				_recover(0.8)
		"summon":
			if state_time >= 0.9:
				_summon(2 if phase == 1 else 3)
				_recover(0.8)
		"recover":
			if state_time >= wait_time:
				_enter("idle")
				wait_time = randf_range(0.5, 1.0) * _tempo()


func _recover(t: float) -> void:
	_enter("recover")
	wait_time = t * _tempo()


func _start_attack(a: String) -> void:
	if a == "summon" and get_tree().get_nodes_in_group("field_minion").size() >= MAX_MINIONS:
		a = str(pattern[0])
	var tp: Vector2 = target.global_position
	match a:
		"slam":
			jump_from = global_position
			jump_to = tp
			jump_time = 1.0 * _tempo()
			Fx.telegraph_circle(jump_to, 100.0, jump_time, atk * 1.6, element, "player_side", self)
			_enter("slam")
		"roll", "dive":
			dash_speed = 560.0 if a == "roll" else 650.0
			dives_left = 1 if a == "dive" and phase == 2 else 0
			_aim_dash(0.8)
		"bolts", "volley":
			# A fan of shots aimed at you: step between them or roll through.
			var n := 5 if a == "bolts" else 7
			var spread := 0.9 if a == "bolts" else 1.2
			var base := (tp - global_position).angle()
			var col := Color(0.6, 0.4, 0.9) if a == "bolts" else Color(0.5, 0.8, 0.35)
			for i in n:
				var ang := base + spread * (float(i) / float(n - 1) - 0.5)
				var dir := Vector2.from_angle(ang)
				var t := Fx.telegraph_line(global_position, dir, 420.0, 14.0, 0.55 * _tempo(), 0.0, element, "player_side", self)
				t.deals_damage = false
			get_tree().create_timer(0.55 * _tempo()).timeout.connect(_fan.bind(base, n, spread, col))
			_enter("cast")
			wait_time = 0.7 * _tempo()
		"roots":
			# Roots burst under you and around you, one after another.
			for i in (3 if phase == 1 else 4):
				var off := Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(70.0, 150.0)
				Fx.telegraph_circle(tp + off, 75.0, (0.9 + 0.25 * float(i)) * _tempo(), atk * 1.4, element, "player_side", self)
			_enter("cast")
			wait_time = 1.2 * _tempo()
		"bramble":
			# Everything close gets thorned: get out of the ring.
			Fx.telegraph_circle(global_position, 190.0, 1.1 * _tempo(), atk * 1.8, element, "player_side", self)
			_enter("cast")
			wait_time = 1.2 * _tempo()
		_:
			Fx.text(global_position + Vector2(0.0, -radius * 2.0 - 30.0), "Come to me!", Color(1.0, 0.8, 0.6), 18)
			_enter("summon")


func _aim_dash(windup: float) -> void:
	if target == null or not is_instance_valid(target):
		_recover(0.8)
		return
	dash_dir = (target.global_position - global_position).normalized()
	var t := Fx.telegraph_line(global_position, dash_dir, dash_speed * berserk_speed() * 0.9, radius * 2.0, windup * _tempo(), 0.0, element, "player_side", self)
	t.deals_damage = false
	_enter("windup")


func _fan(base: float, n: int, spread: float, col: Color) -> void:
	if is_dead or not is_instance_valid(self):
		return
	for i in n:
		var dir := Vector2.from_angle(base + spread * (float(i) / float(n - 1) - 0.5))
		_shot(dir, 380.0, atk * 0.9, col)


func _ring(count: int, col: Color, mult: float) -> void:
	for i in count:
		_shot(Vector2.from_angle(TAU * float(i) / float(count) + randf() * 0.2), 230.0, atk * mult, col)


func _shot(dir: Vector2, spd: float, dmg: float, col: Color) -> void:
	var p := Projectile.new()
	p.position = global_position + dir * radius
	p.vel = dir * spd
	p.life = 1.6
	p.radius = 9.0
	p.damage = dmg
	p.element = element
	p.color = col
	Fx.add_entity(p)


func _summon(count: int) -> void:
	for i in count:
		var m := Monster.new()
		var off := Vector2.from_angle(TAU * float(i) / float(count) + randf()) * (radius + 60.0)
		m.setup(kind, global_position + off, maxi(1, level - 4))
		m.apply_power(power * 0.6)
		m.aggressive = true
		m.provoked = true
		m.respawns = false
		m.drop_scale = 0.3
		m.add_to_group("field_minion")
		Fx.add_entity(m)
		Fx.burst(m.position, body_color, 30.0, 0.3)


func _on_death() -> void:
	if Game.field_boss_ref == self:
		Game.field_boss_ref = null
	for n in get_tree().get_nodes_in_group("field_minion"):
		var m := n as Monster
		if m != null and not m.is_dead:
			Fx.burst(m.global_position, m.body_color, 30.0, 0.3)
			m.queue_free()
	Fx.shake(10.0)
	Fx.hitstop(0.12)
	super()


func _exit_tree() -> void:
	if Game.field_boss_ref == self:
		Game.field_boss_ref = null
