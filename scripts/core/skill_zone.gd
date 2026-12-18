class_name SkillZone
extends Node2D
## An area that lasts a few seconds and does something every tick:
##   "rain"      Lingering Rain: damages and slows enemies inside
##   "sanctuary" Sanctuary: heals allies inside
##   "cloud"     Storm Cloud: follows its owner and zaps the nearest enemy
##   "smoke"     Smoke Bomb: just a cloud to look at
##   "rally"     rival Paladin's Rally: shields rivals inside

var kind := "rain"
var radius := 90.0
var duration := 3.0
var tick := 1.0
var amount := 0.0
var element := "neutral"
var target_group := "enemies"
var crit_chance := 0.0
var crit_mult := 1.4
var race_bonus := {}
## Sanctuary: heal per tick is capped at this share of each ally's max HP.
var cap_share := 0.1
var follow: Node2D = null
var elapsed := 0.0
var _next_tick := 0.0
var _zap_from := Vector2.ZERO
var _zap_to := Vector2.ZERO
var _zap_time := 0.0


func _ready() -> void:
	if (kind == "rain" or kind == "cloud") and target_group == "enemies":
		Journal.note_area()
	z_index = -4 if kind != "cloud" else 30
	_next_tick = tick


func _process(delta: float) -> void:
	elapsed += delta
	_zap_time = maxf(0.0, _zap_time - delta)
	if follow != null:
		if is_instance_valid(follow):
			global_position = follow.global_position + Vector2(0.0, -70.0)
		else:
			follow = null
	if elapsed >= _next_tick and elapsed <= duration + 0.01:
		_next_tick += tick
		_do_tick()
	if elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _do_tick() -> void:
	match kind:
		"rain":
			for n in get_tree().get_nodes_in_group(target_group):
				var e := n as Entity
				if e == null or e.is_dead or e.global_position.distance_to(global_position) > radius + e.radius * 0.6:
					continue
				e.receive_hit(amount * (1.0 + float(race_bonus.get(e.race, 0.0))), element, crit_chance, Vector2.ZERO, crit_mult)
				e.apply_slow(1.2, 0.5)
		"sanctuary":
			for n in get_tree().get_nodes_in_group("player_side"):
				var a := n as Entity
				if a == null or a.is_dead or a.global_position.distance_to(global_position) > radius:
					continue
				var share := Player.self_heal_share if a is Player else 1.0
				a.heal(minf(amount * share, a.max_hp * cap_share * share))
		"cloud":
			var ground := global_position + Vector2(0.0, 70.0)
			var best: Entity = null
			var best_d := 260.0
			for n in get_tree().get_nodes_in_group(target_group):
				var e2 := n as Entity
				if e2 == null or e2.is_dead:
					continue
				var d := e2.global_position.distance_to(ground)
				if d < best_d:
					best_d = d
					best = e2
			if best != null:
				best.receive_hit(amount * (1.0 + float(race_bonus.get(best.race, 0.0))), element, crit_chance, Vector2.ZERO, crit_mult)
				_zap_from = Vector2.ZERO
				_zap_to = best.global_position - global_position
				_zap_time = 0.15
				Fx.burst(best.global_position, Color(0.75, 0.9, 1.0), 20.0, 0.2)
		"rally":
			for n in get_tree().get_nodes_in_group(target_group):
				var r := n as Entity
				if r == null or r.is_dead or r.global_position.distance_to(global_position) > radius:
					continue
				r.ward_time = maxf(r.ward_time, tick + 0.1)
				r.ward_cut = maxf(r.ward_cut, amount)


func _draw() -> void:
	var fade := clampf((duration - elapsed) / 0.5, 0.0, 1.0)
	var t := float(Time.get_ticks_msec()) * 0.001
	match kind:
		"rain":
			draw_circle(Vector2.ZERO, radius, Color(0.45, 0.75, 1.0, 0.12 * fade))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0.45, 0.75, 1.0, 0.6 * fade), 2.0, true)
			for i in 9:
				var a := float(i) * 2.4
				var rr := radius * fmod(0.2 + float(i) * 0.37, 1.0)
				var fall := fmod(t * 3.0 + float(i) * 0.31, 1.0)
				var p := Vector2.from_angle(a) * rr + Vector2(0.0, -30.0 + 30.0 * fall)
				draw_line(p + Vector2(-3.0, -12.0), p, Color(0.9, 0.9, 0.8, 0.8 * fade), 2.0, true)
		"sanctuary":
			var pulse := 0.5 + 0.5 * sin(t * 4.0)
			draw_circle(Vector2.ZERO, radius, Color(1.0, 0.95, 0.6, (0.10 + 0.06 * pulse) * fade))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, 0.75 * fade), 3.0, true)
			draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 32, Color(1.0, 0.95, 0.7, 0.4 * fade), 2.0, true)
		"cloud":
			for i in 4:
				var off := Vector2(-24.0 + 16.0 * float(i), sin(t * 2.0 + float(i)) * 3.0)
				draw_circle(off, 16.0 - absf(float(i) - 1.5) * 2.0, Color(0.35, 0.38, 0.5, 0.9 * fade))
			if _zap_time > 0.0:
				var mid := (_zap_from + _zap_to) * 0.5 + Vector2(randf_range(-12.0, 12.0), 0.0)
				draw_polyline(PackedVector2Array([_zap_from, mid, _zap_to]), Color(0.85, 0.95, 1.0), 3.0, true)
		"smoke":
			for i in 7:
				var a2 := TAU * float(i) / 7.0 + t * 0.4
				draw_circle(Vector2.from_angle(a2) * radius * 0.45, radius * 0.45, Color(0.45, 0.45, 0.5, 0.35 * fade))
		"rally":
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.85, 0.4, 0.5 * fade), 3.0, true)
