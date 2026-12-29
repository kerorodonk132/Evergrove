class_name Entity
extends CharacterBody2D
## Shared base for the player, companions and monsters:
## health, defense, element, being hit, knockback and death.

signal died(entity)

var display_name := ""
var level := 1
var max_hp := 100.0
var hp := 100.0
var def_value := 0.0
var element := "neutral"
var race := "none"
var radius := 14.0
var is_dead := false
var flash := 0.0
var invuln := 0.0
var knock_velocity := Vector2.ZERO
## Walking round walls and objects (see Steer): on for monsters and allies.
## Faster moves than [member steer_max] (dashes, charges) stay straight.
var steer_around := false
var steer_max := 0.0
var _steer_memo := {}
var hp_bar_timer := 0.0
var number_color := Color.WHITE
# Status effects
var stealth := 0.0
var stun := 0.0
var stun_resist := 0.0
var poison_left := 0
var poison_damage := 0.0
var poison_timer := 0.0
## Short-lived effects from skills (Rally, Party Blessing, Shatter, slows, Plague).
var ward_time := 0.0
var ward_cut := 0.0
var buff_time := 0.0
var buff_dmg := 0.0
var vuln_time := 0.0
var vuln_mult := 1.0
var slow_time := 0.0
var slow_mult := 1.0
## Plague (Envenom remodel): poison per tick that spreads if this dies while poisoned.
var plague_dmg := 0.0


func setup_body(r: float, layer: int, mask: int) -> void:
	radius = r
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = layer
	collision_mask = mask
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = r * 0.75
	cs.shape = shape
	add_child(cs)


## raw: attack power after skill multipliers. Returns the damage dealt.
func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	if is_dead or invuln > 0.0:
		return 0.0
	if ward_time > 0.0:
		raw *= 1.0 - ward_cut
	var amount := raw * CombatMath.element_mult(attack_element, element)
	var crit := randf() < crit_chance
	if crit:
		# Critical hits ignore defense, like the classics.
		amount *= crit_mult
	else:
		amount = CombatMath.mitigate(amount, def_value, level)
	if vuln_time > 0.0:
		amount *= vuln_mult
	amount = maxf(1.0, roundf(amount * randf_range(0.92, 1.08)))
	hp -= amount
	flash = 0.12
	hp_bar_timer = 3.0
	knock_velocity += knock
	Fx.number(global_position + Vector2(0.0, -radius - 18.0), amount, crit, number_color, self)
	if is_in_group("player"):
		Sfx.play("hurt", 0.06)
	elif is_in_group("enemies"):
		Sfx.play("crit" if crit else "hit", 0.1)
		Game.note_hit(amount)
		if crit:
			Fx.crit_feel()
	_on_hurt(amount, crit)
	if hp <= 0.0:
		hp = 0.0
		die()
	return amount


func heal(amount: float) -> void:
	if is_dead:
		return
	var before := hp
	hp = minf(max_hp, hp + amount)
	var gained := hp - before
	if gained >= 1.0:
		Fx.text(global_position + Vector2(0.0, -radius - 18.0), "+" + CombatMath.fmt_short(gained), Color(0.45, 1.0, 0.5), 17)


func die() -> void:
	if is_dead:
		return
	is_dead = true
	if plague_dmg > 0.0 and poison_left > 0:
		_spread_plague()
	died.emit(self)
	_on_death()


## Plague: the poison jumps to the 2 nearest enemies at half strength (once).
func _spread_plague() -> void:
	if not is_inside_tree() or not is_in_group("enemies"):
		return
	var near: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e == self or e.is_dead:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < 150.0:
			near.append([d, e])
	near.sort_custom(_closer_first)
	for i in mini(2, near.size()):
		var e2 := near[i][1] as Entity
		e2.apply_poison(plague_dmg * 0.5, 5)
		Fx.burst(e2.global_position, Color(0.55, 1.0, 0.35), 24.0, 0.3)
	if not near.is_empty():
		Fx.text(global_position + Vector2(0.0, -40.0), "Plague!", Color(0.6, 1.0, 0.4), 14)


static func _closer_first(a: Array, b: Array) -> bool:
	return float(a[0]) < float(b[0])


## How much harder this hits right now (Party Blessing, War Cry).
func out_mult() -> float:
	return 1.0 + buff_dmg if buff_time > 0.0 else 1.0


func _on_hurt(_amount: float, _crit: bool) -> void:
	pass


func _on_death() -> void:
	queue_free()


func tick_common(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	invuln = maxf(0.0, invuln - delta)
	hp_bar_timer = maxf(0.0, hp_bar_timer - delta)
	stealth = maxf(0.0, stealth - delta)
	stun = maxf(0.0, stun - delta)
	ward_time = maxf(0.0, ward_time - delta)
	buff_time = maxf(0.0, buff_time - delta)
	vuln_time = maxf(0.0, vuln_time - delta)
	slow_time = maxf(0.0, slow_time - delta)
	if poison_left > 0 and not is_dead:
		poison_timer -= delta
		if poison_timer <= 0.0:
			poison_timer = 1.0
			poison_left -= 1
			true_damage(poison_damage, Color(0.6, 1.0, 0.4))


## Freeze or stun: the target can't act for a while (bosses resist it).
func apply_stun(seconds: float) -> void:
	if is_dead:
		return
	stun = maxf(stun, seconds * (1.0 - stun_resist))


## Slows movement to [param mult] of normal speed (0 = rooted in place).
func apply_slow(seconds: float, mult: float) -> void:
	if is_dead:
		return
	slow_time = maxf(slow_time, seconds * (1.0 - stun_resist * 0.5))
	slow_mult = mult


func move_mult() -> float:
	return slow_mult if slow_time > 0.0 else 1.0


func apply_poison(damage_per_tick: float, ticks: int) -> void:
	if is_dead:
		return
	poison_damage = maxf(1.0, roundf(damage_per_tick))
	poison_left = ticks
	poison_timer = 1.0


## Damage that skips defense and elements (poison).
func true_damage(amount: float, color: Color) -> void:
	if is_dead:
		return
	hp -= amount
	hp_bar_timer = 3.0
	Fx.number(global_position + Vector2(0.0, -radius - 18.0), amount, false, color, self)
	if hp <= 0.0:
		hp = 0.0
		die()


func draw_status_effects() -> void:
	if stun > 0.0:
		draw_circle(Vector2(0.0, -radius * 0.5), radius * 1.3, Color(0.6, 0.85, 1.0, 0.35))
		draw_arc(Vector2(0.0, -radius * 0.5), radius * 1.3, 0.0, TAU, 24, Color(0.85, 0.95, 1.0, 0.8), 2.0, true)
	if slow_time > 0.0:
		var ring := Color(0.55, 0.75, 1.0, 0.7) if slow_mult > 0.0 else Color(0.85, 0.7, 0.4, 0.85)
		draw_arc(Vector2(0.0, radius * 0.7), radius * 0.9, 0.0, TAU, 20, ring, 2.0, true)
	if vuln_time > 0.0:
		draw_arc(Vector2(0.0, -radius * 0.5), radius * 1.45, 0.0, TAU, 6, Color(0.7, 0.95, 1.0, 0.9), 2.0, true)
	if poison_left > 0:
		var t := float(Time.get_ticks_msec()) * 0.004
		for i in 3:
			var p := Vector2(sin(t + float(i) * 2.1) * radius * 0.6, -radius * 1.6 - fposmod(t * 8.0 + float(i) * 6.0, 18.0))
			draw_circle(p, 2.5, Color(0.55, 1.0, 0.35, 0.8))


## Where this one is trying to get to (for finding the way round a tower
## room's holes), or Vector2.INF for nowhere in particular.
func route_goal() -> Vector2:
	return Vector2.INF


func move_with_knockback(delta: float) -> void:
	if not RoomShape.holes.is_empty() and velocity.length() > 8.0:
		velocity = RoomShape.reroute(global_position, velocity, route_goal(), radius)
	if steer_around and velocity.length() > 8.0 and (steer_max <= 0.0 or velocity.length() <= steer_max):
		velocity = Steer.around(self, velocity, radius, _steer_memo)
	velocity += knock_velocity
	move_and_slide()
	knock_velocity = knock_velocity.move_toward(Vector2.ZERO, 1100.0 * delta)


func draw_hp_bar(y: float, width: float = 34.0) -> void:
	if hp_bar_timer <= 0.0 or is_dead:
		return
	var w := width
	var r := Rect2(-w * 0.5, y, w, 5.0)
	draw_rect(r.grow(1.0), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(r.position, Vector2(w * clampf(hp / max_hp, 0.0, 1.0), 5.0)), Color(0.95, 0.3, 0.3))
