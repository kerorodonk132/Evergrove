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
var hp_bar_timer := 0.0
var number_color := Color.WHITE
# Status effects
var stealth := 0.0
var stun := 0.0
var stun_resist := 0.0
var poison_left := 0
var poison_damage := 0.0
var poison_timer := 0.0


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
	var amount := raw * CombatMath.element_mult(attack_element, element)
	var crit := randf() < crit_chance
	if crit:
		# Critical hits ignore defense, like the classics.
		amount *= crit_mult
	else:
		amount = CombatMath.mitigate(amount, def_value, level)
	amount = maxf(1.0, roundf(amount * randf_range(0.92, 1.08)))
	hp -= amount
	flash = 0.12
	hp_bar_timer = 3.0
	knock_velocity += knock
	Fx.number(global_position + Vector2(0.0, -radius - 18.0), amount, crit, number_color)
	if is_in_group("player"):
		Sfx.play("hurt", 0.06)
	elif is_in_group("enemies"):
		Sfx.play("crit" if crit else "hit", 0.1)
		Game.note_hit(amount)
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
		Fx.text(global_position + Vector2(0.0, -radius - 18.0), "+" + CombatMath.fmt_full(gained), Color(0.45, 1.0, 0.5), 17)


func die() -> void:
	if is_dead:
		return
	is_dead = true
	died.emit(self)
	_on_death()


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
	Fx.text(global_position + Vector2(0.0, -radius - 18.0), CombatMath.fmt_full(amount), color, 15)
	if hp <= 0.0:
		hp = 0.0
		die()


func draw_status_effects() -> void:
	if stun > 0.0:
		draw_circle(Vector2(0.0, -radius * 0.5), radius * 1.3, Color(0.6, 0.85, 1.0, 0.35))
		draw_arc(Vector2(0.0, -radius * 0.5), radius * 1.3, 0.0, TAU, 24, Color(0.85, 0.95, 1.0, 0.8), 2.0, true)
	if poison_left > 0:
		var t := float(Time.get_ticks_msec()) * 0.004
		for i in 3:
			var p := Vector2(sin(t + float(i) * 2.1) * radius * 0.6, -radius * 1.6 - fposmod(t * 8.0 + float(i) * 6.0, 18.0))
			draw_circle(p, 2.5, Color(0.55, 1.0, 0.35, 0.8))


func move_with_knockback(delta: float) -> void:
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
