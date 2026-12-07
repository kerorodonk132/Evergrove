class_name Player
extends Entity
## The character you control. Five jobs share one body:
## Swordsman, Mage, Archer, Acolyte and Thief. Each has its own basic attack,
## two skills, outfit and weapon. Switch jobs at the Job Guild in town.

## Heal restores at most this share of each target's max HP.
const HEAL_CAP := 0.4
const SKILL_SOUNDS := {
	"bash": "swing", "whirl": "swing", "envenom": "swing", "cloak": "dodge",
	"fire_bolt": "magic", "frost_nova": "magic", "holy_light": "magic", "heal": "heal",
	"double_shot": "bow", "arrow_rain": "bow", "charge_arrow": "bow",
	"guard": "swing", "thunderstorm": "magic", "blessing": "heal", "backstab": "dodge",
}
const ATTACK_SOUNDS := {"bolt": "magic", "arrow": "bow"}
const ROLL_TIME := 0.26
const SWING_TIME := 0.2
const SKIN := Color(1.0, 0.86, 0.72)
const HAIR := Color(0.45, 0.28, 0.18)
const BOOTS := Color(0.32, 0.22, 0.16)

var sp := 30.0
var max_sp := 30.0
var stamina := 100.0
var max_stamina := 100.0
var s := {}
var job := "swordsman"
var jinfo := {}
var facing := Vector2.RIGHT
var attack_cd := 0.0
var skill_cd := {}
var potion_cd := 0.0
var roll_time := 0.0
var roll_dir := Vector2.RIGHT
var swing_time := 0.0
var swing_total := 0.2
var swing_kind := ""
var swing_dir := Vector2.RIGHT
var whirl_time := 0.0
var nova_time := 0.0
var heal_time := 0.0
var walk_phase := 0.0
var combat_timer := 0.0
var ambush := false
## Skill effects with timers: Guard, Blessing, Riposte and Cloak's ambush strength.
var guard_time := 0.0
var guard_cut := 0.5
var bless_time := 0.0
var bless_amount := 0.15
var riposte_time := 0.0
var riposte_active := false
var ambush_mult := 1.5
var camera: Camera2D
var interact_target = null


func _ready() -> void:
	display_name = "You"
	number_color = Color(1.0, 0.42, 0.42)
	setup_body(14.0, 2, 1)
	add_to_group("player")
	add_to_group("player_side")
	for sid in Data.SKILLS.keys():
		skill_cd[str(sid)] = 0.0
	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	add_child(camera)
	camera.make_current()
	refresh_stats()
	hp = clampf(Game.hp, 1.0, max_hp)
	sp = clampf(Game.sp, 0.0, max_sp)
	Game.changed.connect(refresh_stats)
	Game.leveled_up.connect(_on_level_up)
	Game.job_changed.connect(_on_job_changed)


func set_camera_limits(rect: Rect2) -> void:
	camera.limit_left = int(rect.position.x)
	camera.limit_top = int(rect.position.y)
	camera.limit_right = int(rect.end.x)
	camera.limit_bottom = int(rect.end.y)
	camera.reset_smoothing()


func refresh_stats() -> void:
	s = Game.derived()
	level = Game.level
	job = Game.job
	jinfo = Data.job(job)
	max_hp = s["max_hp"]
	max_sp = s["max_sp"]
	def_value = s["def"]
	hp = minf(hp, max_hp)
	sp = minf(sp, max_sp)


## The 2 skills in your slots for the current job ("" = empty slot).
func skill_ids() -> Array:
	return Game.loadout()


func _on_level_up(_lvl: int) -> void:
	refresh_stats()
	sp = max_sp
	Fx.burst(global_position, Color(1.0, 0.85, 0.3), 70.0, 0.6)
	if Game.boss_fight_active():
		Fx.text(global_position + Vector2(0.0, -56.0), "LEVEL UP! (no heal in boss fights)", Color(1.0, 0.85, 0.3), 20)
		return
	hp = max_hp
	Fx.text(global_position + Vector2(0.0, -56.0), "LEVEL UP!", Color(1.0, 0.85, 0.3), 24)


func _on_job_changed(_id: String) -> void:
	refresh_stats()
	Fx.burst(global_position, jinfo["color"], 60.0, 0.5)
	Fx.text(global_position + Vector2(0.0, -56.0), str(jinfo["name"]).to_upper(), Color(1.0, 0.95, 0.75), 22)


# ---------------------------------------------------------------- update

func _physics_process(delta: float) -> void:
	tick_common(delta)
	if is_dead:
		velocity = Vector2.ZERO
		queue_redraw()
		return
	_tick_timers(delta)
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Game.touch_move.length() > 0.15:
		move = Game.touch_move
	if roll_time > 0.0:
		roll_time -= delta
		velocity = roll_dir * float(s["move_speed"]) * 2.7
	else:
		var speed := float(s["move_speed"])
		if swing_time > 0.0 and str(jinfo["attack"]) == "melee":
			speed *= 0.45
		elif swing_time > 0.0:
			speed *= 0.7
		velocity = move * speed
		if move.length() > 0.2:
			facing = move.normalized()
		_handle_actions(move)
	move_with_knockback(delta)
	if velocity.length() > 20.0:
		walk_phase += delta * 12.0
	_update_interact()
	if camera != null:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * Fx.shake_strength
	if stealth > 0.0:
		self_modulate.a = 0.35
	elif invuln > 0.0 and roll_time <= 0.0:
		self_modulate.a = 0.5 if int(invuln * 20.0) % 2 == 0 else 1.0
	else:
		self_modulate.a = 1.0
	Game.hp = hp
	Game.sp = sp
	queue_redraw()


func _tick_timers(delta: float) -> void:
	attack_cd = maxf(0.0, attack_cd - delta)
	potion_cd = maxf(0.0, potion_cd - delta)
	swing_time = maxf(0.0, swing_time - delta)
	whirl_time = maxf(0.0, whirl_time - delta)
	nova_time = maxf(0.0, nova_time - delta)
	heal_time = maxf(0.0, heal_time - delta)
	combat_timer = maxf(0.0, combat_timer - delta)
	for k in skill_cd.keys():
		skill_cd[k] = maxf(0.0, float(skill_cd[k]) - delta)
	guard_time = maxf(0.0, guard_time - delta)
	bless_time = maxf(0.0, bless_time - delta)
	riposte_time = maxf(0.0, riposte_time - delta)
	stamina = minf(max_stamina, stamina + float(s["stamina_regen"]) * delta)
	sp = minf(max_sp, sp + float(s["sp_regen"]) * delta)
	if combat_timer <= 0.0:
		hp = minf(max_hp, hp + max_hp * 0.02 * delta)


func _handle_actions(move: Vector2) -> void:
	if Input.is_action_just_pressed("dodge"):
		_try_roll(move)
		return
	var ids := skill_ids()
	if Input.is_action_just_pressed("skill_1") and ids.size() > 0 and str(ids[0]) != "":
		use_skill(str(ids[0]))
	elif Input.is_action_just_pressed("skill_2") and ids.size() > 1 and str(ids[1]) != "":
		use_skill(str(ids[1]))
	elif Input.is_action_pressed("attack") and attack_cd <= 0.0 and swing_time <= 0.0:
		_basic_attack()
	if Input.is_action_just_pressed("potion"):
		drink_potion()
	if Input.is_action_just_pressed("interact"):
		if interact_target != null and is_instance_valid(interact_target) and Game.main != null:
			Game.main.interact(interact_target)


# ---------------------------------------------------------------- combat helpers

func _aim_dir(range_px: float) -> Vector2:
	var best: Entity = null
	var best_d := range_px
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		return (best.global_position - global_position).normalized()
	return facing


func _nearest_enemy(range_px: float) -> Entity:
	var best: Entity = null
	var best_d := range_px
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## Start of any attack: leaving stealth turns this hit into an ambush.
func _begin_attack() -> void:
	ambush = stealth > 0.0
	stealth = 0.0
	combat_timer = 4.0
	riposte_active = riposte_time > 0.0
	riposte_time = 0.0


func _raw(mult: float, is_skill: bool) -> float:
	var raw := float(s["atk"]) * mult * float(s["dmg_mult"])
	if is_skill:
		raw *= float(s["skill_power"])
	if ambush:
		raw *= ambush_mult
	if riposte_active:
		raw *= 1.0 + float(s.get("riposte", 0.0))
	if bless_time > 0.0:
		raw *= 1.0 + bless_amount
	return raw


## Guard, Blessing and defensive passives reduce damage before defense.
func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	var m := float(s.get("dmg_taken_mult", 1.0))
	if guard_time > 0.0:
		m *= 1.0 - guard_cut
		knock *= 0.2
	if bless_time > 0.0:
		m *= 1.0 - bless_amount
	var dealt := super(raw * m, attack_element, crit_chance, knock, crit_mult)
	if dealt > 0.0:
		Settings.buzz(35)
	return dealt


func _crit() -> float:
	return 1.0 if ambush else float(s["crit"])


func _hit_arc(dir: Vector2, reach: float, arc: float, mult: float, knock_force: float, is_skill: bool) -> Array:
	var hits: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var to := e.global_position - global_position
		if to.length() > reach + e.radius:
			continue
		if to.length() > 8.0 and absf(dir.angle_to(to)) > arc * 0.5:
			continue
		_deal(e, mult, to.normalized() * knock_force, is_skill, "")
		hits.append(e)
	_hit_feel(hits.size(), is_skill)
	return hits


func _hit_circle(r: float, mult: float, knock_force: float, element_override: String) -> Array:
	var hits: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var to := e.global_position - global_position
		if to.length() > r + e.radius:
			continue
		_deal(e, mult, to.normalized() * knock_force, true, element_override)
		hits.append(e)
	_hit_feel(hits.size(), true)
	return hits


func _hit_feel(hits: int, is_skill: bool) -> void:
	if hits <= 0:
		return
	if is_skill:
		Fx.hitstop(0.08)
		Fx.shake(5.0)
	else:
		Fx.hitstop(0.04)
		Fx.shake(2.5)


func _deal(target: Entity, mult: float, knock: Vector2, is_skill: bool, element_override: String) -> void:
	var raw := _raw(mult, is_skill)
	var rb: Dictionary = s["race_bonus"]
	raw *= 1.0 + float(rb.get(target.race, 0.0))
	var el := element_override if element_override != "" else str(s["element"])
	target.receive_hit(raw, el, _crit(), knock, float(s["crit_dmg"]))
	var spark: Color = Data.ELEMENT_COLORS.get(el, Color.WHITE)
	Fx.burst(target.global_position, spark, 18.0, 0.18)


func _shoot(dir: Vector2, mult: float, speed: float, life: float, size: float,
		el: String, color: Color, style: String, is_skill: bool) -> Projectile:
	var p := Projectile.new()
	p.position = global_position + dir * 16.0 + Vector2(0.0, -8.0)
	p.vel = dir * speed
	p.life = life
	p.radius = size
	p.damage = _raw(mult, is_skill)
	p.crit_chance = _crit()
	p.crit_mult = float(s["crit_dmg"])
	p.race_bonus = s["race_bonus"]
	p.element = el
	p.color = color
	p.style = style
	p.target_group = "enemies"
	p.knock = 120.0
	Fx.add_entity(p)
	return p


# ---------------------------------------------------------------- basic attack

func _basic_attack() -> void:
	_begin_attack()
	attack_cd = float(jinfo["atk_cd"]) / float(s["aspd"])
	var kind := str(jinfo["attack"])
	var reach := float(jinfo["reach"])
	var el := str(s["element"])
	swing_time = SWING_TIME
	swing_total = SWING_TIME
	Sfx.play(str(ATTACK_SOUNDS.get(kind, "swing")), 0.1, -7.0)
	match kind:
		"bolt":
			swing_dir = _aim_dir(reach)
			swing_kind = "cast"
			_shoot(swing_dir, 1.0, 520.0, 0.66, 6.0, el, Color(0.78, 0.62, 1.0), "orb", false)
		"arrow":
			swing_dir = _aim_dir(reach)
			swing_kind = "shoot"
			_shoot(swing_dir, 1.0, 720.0, 0.55, 5.0, el, Color(0.95, 0.9, 0.7), "arrow", false)
		_:
			swing_dir = _aim_dir(150.0)
			swing_kind = "slash"
			_hit_arc(swing_dir, reach, deg_to_rad(float(jinfo["arc"])), 1.0, 150.0, false)
	# Double Attack (Thief passive): sometimes the same attack lands twice.
	if randf() < float(s.get("double_attack", 0.0)):
		Fx.text(global_position + Vector2(0.0, -50.0), "Double!", Color(1.0, 0.85, 0.5), 13)
		match kind:
			"bolt":
				_shoot(swing_dir.rotated(0.06), 1.0, 520.0, 0.66, 6.0, el, Color(0.78, 0.62, 1.0), "orb", false)
			"arrow":
				_shoot(swing_dir.rotated(0.06), 1.0, 720.0, 0.55, 5.0, el, Color(0.95, 0.9, 0.7), "arrow", false)
			_:
				_hit_arc(swing_dir, reach, deg_to_rad(float(jinfo["arc"])), 1.0, 60.0, false)
	facing = swing_dir
	ambush = false
	riposte_active = false


# ---------------------------------------------------------------- skills

func use_skill(id: String) -> void:
	if is_dead or not Data.SKILLS.has(id):
		return
	var sk: Dictionary = Data.SKILLS[id]
	if not Game.skill_unlocked(id):
		Game.toast.emit("%s isn't learned for this job. Open the menu > Skills." % str(sk["name"]), Color(0.85, 0.85, 0.85))
		return
	if float(skill_cd.get(id, 0.0)) > 0.0 or roll_time > 0.0:
		return
	# Backstab needs someone to stab: check before spending SP.
	var stab_target: Entity = null
	if id == "backstab":
		stab_target = _nearest_enemy(240.0)
		if stab_target == null:
			Fx.text(global_position + Vector2(0.0, -46.0), "No target", Color(0.85, 0.85, 0.85), 14)
			return
	var cost := float(sk["sp"])
	if sp < cost:
		Fx.text(global_position + Vector2(0.0, -46.0), "Not enough SP", Color(0.6, 0.8, 1.0), 14)
		return
	sp -= cost
	skill_cd[id] = float(sk["cd"]) * float(s["cd_mult"])
	Monster.sense_cast(self)
	Sfx.play(str(SKILL_SOUNDS.get(id, "magic")), 0.05)
	if id != "heal" and id != "cloak" and id != "guard" and id != "blessing":
		_begin_attack()
	# Each rank above 1 makes the skill stronger (see "per_rank" in Data.SKILLS).
	var rank := maxi(1, Game.skill_rank(id))
	var rk := 1.0 + float(sk.get("per_rank", 0.0)) * float(rank - 1)
	match id:
		"bash":
			swing_dir = _aim_dir(170.0)
			swing_time = 0.26
			swing_total = 0.26
			swing_kind = "bash"
			knock_velocity += swing_dir * 300.0
			var bashed := _hit_arc(swing_dir, 72.0, deg_to_rad(95.0), 2.2 * rk, 380.0, true)
			if rank >= 3:
				for e in bashed:
					var be := e as Entity
					if be != null and not be.is_dead:
						be.apply_stun(1.0)
		"whirl":
			var r := float(s["whirl_radius"]) * (1.25 if rank >= 3 else 1.0)
			whirl_time = 0.35
			swing_time = 0.3
			swing_total = 0.3
			swing_kind = "whirl"
			_hit_circle(r, 1.6 * rk, 280.0, "")
			Fx.burst(global_position, Color(0.7, 0.92, 1.0), r, 0.3)
		"guard":
			guard_time = 3.0 + float(rank - 1)
			guard_cut = 0.5 + 0.1 * float(rank - 1)
			Fx.burst(global_position, Color(0.6, 0.8, 1.0), 40.0, 0.4)
			Fx.text(global_position + Vector2(0.0, -46.0), "Guard!", Color(0.7, 0.85, 1.0), 15)
		"fire_bolt":
			swing_dir = _aim_dir(380.0)
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "cast"
			_shoot(swing_dir, 2.0 * rk, 560.0, 0.7, 9.0, "fire", Color(1.0, 0.55, 0.25), "orb", true)
		"frost_nova":
			nova_time = 0.4
			swing_time = 0.3
			swing_total = 0.3
			swing_kind = "cast"
			var frozen := _hit_circle(110.0, 1.1 * rk, 60.0, "water")
			for e in frozen:
				var ent := e as Entity
				if ent != null and not ent.is_dead:
					ent.apply_stun(2.0 + 0.5 * float(rank - 1))
			Fx.burst(global_position, Color(0.6, 0.88, 1.0), 110.0, 0.45)
		"thunderstorm":
			var storm_target := _nearest_enemy(420.0)
			var center := global_position + facing * 160.0
			if storm_target != null:
				center = storm_target.global_position
			swing_dir = (center - global_position).normalized()
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "cast"
			var strikes := 5 if rank >= 3 else 3
			for i in strikes:
				var spot := center
				if i > 0:
					spot += Vector2.from_angle(TAU * float(i) / float(strikes - 1) + randf() * 0.4) * 60.0
				var tg := Fx.telegraph_circle(spot, 52.0, 0.35 + 0.12 * float(i), _raw(1.2 * rk, true), "wind", "enemies", null)
				if tg != null:
					tg.color = Color(0.75, 0.9, 1.0)
					tg.knock = 60.0
					tg.cancel_with_source = false
		"double_shot":
			swing_dir = _aim_dir(400.0)
			swing_time = 0.22
			swing_total = 0.22
			swing_kind = "shoot"
			for off in [-0.08, 0.08]:
				_shoot(swing_dir.rotated(float(off)), 1.3 * rk, 760.0, 0.56, 5.0, str(s["element"]), Color(1.0, 0.85, 0.4), "arrow", true)
		"arrow_rain":
			var t_enemy := _nearest_enemy(420.0)
			var spot := global_position + facing * 160.0
			if t_enemy != null:
				spot = t_enemy.global_position
			swing_dir = (spot - global_position).normalized()
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "shoot"
			var tg := Fx.telegraph_circle(spot, 90.0, 0.45, _raw(2.6 * rk, true), str(s["element"]), "enemies", null)
			if tg != null:
				tg.color = Color(0.45, 0.75, 1.0)
				tg.knock = 80.0
				tg.cancel_with_source = false
		"charge_arrow":
			swing_dir = _aim_dir(400.0)
			swing_time = 0.3
			swing_total = 0.3
			swing_kind = "shoot"
			var arrow := _shoot(swing_dir, 3.0 * rk, 680.0, 0.6, 7.0, str(s["element"]), Color(1.0, 0.7, 0.35), "arrow", true)
			arrow.knock = 460.0
		"heal":
			heal_time = 0.5
			var amount := float(s["heal_power"]) * rk
			var cap := HEAL_CAP + 0.05 * float(rank - 1)
			for n in get_tree().get_nodes_in_group("player_side"):
				var ally := n as Entity
				if ally != null and not ally.is_dead and ally.global_position.distance_to(global_position) < 180.0:
					# Capped so the Acolyte stays a strong survivor, not an unkillable one.
					ally.heal(minf(amount, ally.max_hp * cap))
					Fx.burst(ally.global_position, Color(1.0, 0.95, 0.6), 34.0, 0.4)
		"holy_light":
			swing_dir = _aim_dir(380.0)
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "cast"
			_shoot(swing_dir, 3.0 * rk, 520.0, 0.75, 9.0, "holy", Color(1.0, 0.95, 0.6), "orb", true)
		"blessing":
			bless_time = 12.0
			bless_amount = 0.15 + 0.05 * float(rank - 1)
			heal_time = 0.5
			Fx.burst(global_position, Color(1.0, 0.9, 0.5), 60.0, 0.5)
			Fx.text(global_position + Vector2(0.0, -46.0), "Blessed!", Color(1.0, 0.92, 0.6), 15)
		"envenom":
			swing_dir = _aim_dir(150.0)
			swing_time = 0.22
			swing_total = 0.22
			swing_kind = "bash"
			var hit := _hit_arc(swing_dir, 60.0, deg_to_rad(80.0), 1.5 * rk, 160.0, true)
			for e in hit:
				var ent2 := e as Entity
				if ent2 != null and not ent2.is_dead:
					ent2.apply_poison(float(s["atk"]) * 0.3 * rk, 5)
		"cloak":
			stealth = 4.0 + float(rank - 1)
			ambush_mult = 1.5 + 0.25 * float(rank - 1)
			Fx.burst(global_position, Color(0.4, 0.4, 0.55), 40.0, 0.4)
			Fx.text(global_position + Vector2(0.0, -46.0), "Hidden", Color(0.75, 0.75, 0.9), 15)
		"backstab":
			var start_pos := global_position
			var behind := (stab_target.global_position - global_position).normalized()
			if behind == Vector2.ZERO:
				behind = facing
			global_position = stab_target.global_position + behind * (stab_target.radius + radius + 6.0)
			Fx.burst(start_pos, Color(0.4, 0.4, 0.55), 30.0, 0.3)
			swing_dir = -behind
			swing_time = 0.22
			swing_total = 0.22
			swing_kind = "bash"
			_hit_arc(swing_dir, 70.0, deg_to_rad(100.0), 2.5 * rk, 200.0, true)
	facing = swing_dir if swing_time > 0.0 else facing
	ambush = false
	riposte_active = false


func _try_roll(move: Vector2) -> void:
	if roll_time > 0.0:
		return
	var cost := float(s["dodge_cost"])
	if stamina < cost:
		Fx.text(global_position + Vector2(0.0, -46.0), "Too tired!", Color(1.0, 0.9, 0.5), 14)
		return
	stamina -= cost
	Sfx.play("dodge", 0.08)
	roll_dir = move.normalized() if move.length() > 0.2 else facing
	roll_time = ROLL_TIME
	invuln = ROLL_TIME + 0.06 + float(s.get("roll_bonus", 0.0))
	if float(s.get("riposte", 0.0)) > 0.0:
		riposte_time = ROLL_TIME + 1.5
	swing_time = 0.0


func drink_potion() -> void:
	if is_dead or potion_cd > 0.0:
		return
	if Game.item_count("red_potion") <= 0:
		Fx.text(global_position + Vector2(0.0, -46.0), "No potions!", Color(1.0, 0.6, 0.6), 14)
		return
	if hp >= max_hp:
		Fx.text(global_position + Vector2(0.0, -46.0), "HP is full", Color(0.8, 0.8, 0.8), 14)
		return
	Game.remove_item("red_potion", 1)
	potion_cd = 0.8
	Sfx.play("potion")
	if Game.boss_fight_active():
		Game.potion_in_boss_fight = true
	Monster.sense_potion(self)
	# 10% of max HP, but never less than the old flat 70 (so early levels don't lose out).
	var pinfo: Dictionary = Data.item("red_potion")
	heal(maxf(float(pinfo.get("heal", 70)), max_hp * float(pinfo.get("heal_pct", 0.0))))
	Fx.burst(global_position, Color(1.0, 0.45, 0.55), 26.0, 0.3)


func _on_hurt(_amount: float, _crit: bool) -> void:
	invuln = 0.55
	combat_timer = 5.0
	stealth = 0.0
	Fx.shake(6.0)


func _on_death() -> void:
	velocity = Vector2.ZERO
	Sfx.play("down")
	Game.hp = 0.0
	Fx.shake(10.0)
	if Game.main != null:
		Game.main.on_player_died()


func _update_interact() -> void:
	var best = null
	var best_d := 64.0
	for n in get_tree().get_nodes_in_group("interactable"):
		var nd := n as Node2D
		if nd == null:
			continue
		var d := nd.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = nd
	if best != interact_target:
		if interact_target != null and is_instance_valid(interact_target):
			interact_target.set("highlight", false)
		interact_target = best
		if best != null:
			best.set("highlight", true)


# ---------------------------------------------------------------- drawing

func _outfit() -> Color:
	var c: Color = jinfo.get("color", Color(0.3, 0.5, 0.95))
	return DrawUtil.tint(c, flash)


func _draw() -> void:
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 13.0)
	var outfit := _outfit()
	if is_dead:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 6.0), 17.0, 8.0, outfit)
		DrawUtil.circle_outlined(self, Vector2(-16.0, 4.0), 8.0, SKIN)
		return
	var side := 1.0 if facing.x >= 0.0 else -1.0
	if roll_time > 0.0:
		var spin := (1.0 - roll_time / ROLL_TIME) * TAU * side
		draw_set_transform(Vector2(0.0, -4.0), spin, Vector2.ONE)
		DrawUtil.circle_outlined(self, Vector2.ZERO, 12.0, outfit)
		DrawUtil.circle_outlined(self, Vector2(0.0, -7.0), 7.0, DrawUtil.tint(SKIN, flash))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var bob := 0.0
	if velocity.length() > 20.0:
		bob = absf(sin(walk_phase)) * 2.5
	var y := -bob
	var back_view := facing.y < -0.6 and absf(facing.x) < 0.5

	if whirl_time > 0.0:
		var wr := float(s.get("whirl_radius", 84.0))
		var wp := 1.0 - whirl_time / 0.35
		draw_arc(Vector2.ZERO, wr * (0.5 + 0.5 * wp), 0.0, TAU, 48, Color(0.7, 0.92, 1.0, 0.8 * (1.0 - wp)), 6.0, true)
	if nova_time > 0.0:
		var np := 1.0 - nova_time / 0.4
		draw_circle(Vector2.ZERO, 110.0 * np, Color(0.6, 0.88, 1.0, 0.25 * (1.0 - np)))
		draw_arc(Vector2.ZERO, 110.0 * np, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.9 * (1.0 - np)), 4.0, true)
	if heal_time > 0.0:
		var hp_t := 1.0 - heal_time / 0.5
		draw_arc(Vector2(0.0, 6.0), 180.0 * hp_t, 0.0, TAU, 48, Color(1.0, 0.95, 0.6, 0.7 * (1.0 - hp_t)), 3.0, true)

	if back_view:
		_draw_weapon(side, y)

	var step := sin(walk_phase) * 3.0 if velocity.length() > 20.0 else 0.0
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0 + step * 0.3), 4.0, 3.0, BOOTS, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0 - step * 0.3), 4.0, 3.0, BOOTS, DrawUtil.OUTLINE, 1.5)
	_draw_body(outfit, y)
	var head := Vector2(0.0, -12.0 + y)
	DrawUtil.circle_outlined(self, head, 9.5, DrawUtil.tint(SKIN, flash))
	_draw_hair(head, back_view)
	if not back_view:
		var ex := facing.x * 2.5
		DrawUtil.ellipse(self, head + Vector2(-3.4 + ex, 1.0), 1.5, 2.3, DrawUtil.OUTLINE)
		DrawUtil.ellipse(self, head + Vector2(3.4 + ex, 1.0), 1.5, 2.3, DrawUtil.OUTLINE)
		DrawUtil.ellipse(self, head + Vector2(-6.0 + ex, 4.0), 2.2, 1.2, Color(1.0, 0.6, 0.65, 0.6))
		DrawUtil.ellipse(self, head + Vector2(6.0 + ex, 4.0), 2.2, 1.2, Color(1.0, 0.6, 0.65, 0.6))
	if str(Game.equipment.get("head", "")) != "":
		_draw_headgear(head)
	else:
		_draw_job_hat(head, back_view)

	if not back_view:
		_draw_weapon(side, y)
	draw_status_effects()
	if Game.title != "":
		DrawUtil.label(self, Vector2(0.0, 30.0), Game.title, 11, Color(1.0, 0.85, 0.4))
	if guard_time > 0.0:
		draw_arc(Vector2(0.0, -14.0), 26.0, 0.0, TAU, 32, Color(0.6, 0.8, 1.0, 0.75), 3.0, true)
	if bless_time > 0.0:
		var glow := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
		draw_arc(Vector2(0.0, 8.0), 20.0, 0.0, TAU, 28, Color(1.0, 0.9, 0.5, 0.35 + 0.3 * glow), 2.0, true)

	if swing_time > 0.0 and (swing_kind == "slash" or swing_kind == "bash"):
		var p := 1.0 - swing_time / swing_total
		var spread := 1.2 if swing_kind == "slash" else 0.8
		var a := swing_dir.angle()
		var col := Color(1.0, 1.0, 1.0, 0.85 * (1.0 - p))
		var width := 5.0
		var reach := 46.0
		if job == "thief":
			reach = 38.0
			col = Color(0.85, 0.85, 1.0, 0.85 * (1.0 - p))
		if swing_kind == "bash":
			col = Color(1.0, 0.85, 0.4, 0.9 * (1.0 - p))
			if job == "thief":
				col = Color(0.6, 1.0, 0.4, 0.9 * (1.0 - p))
			width = 8.0
		draw_arc(Vector2(0.0, -2.0), reach, a - spread, a - spread + spread * 2.0 * minf(1.0, p * 1.6), 20, col, width, true)


func _draw_body(outfit: Color, y: float) -> void:
	match job:
		"mage", "acolyte":
			# A robe: wider at the bottom.
			var robe := PackedVector2Array([
				Vector2(-8.0, -6.0 + y), Vector2(8.0, -6.0 + y), Vector2(12.0, 11.0), Vector2(-12.0, 11.0),
			])
			draw_colored_polygon(robe, outfit)
			robe.append(robe[0])
			draw_polyline(robe, DrawUtil.OUTLINE, 2.0, true)
			var trim := Color(1.0, 0.82, 0.35) if job == "acolyte" else Color(0.95, 0.85, 0.4)
			draw_line(Vector2(0.0, -5.0 + y), Vector2(0.0, 10.0), trim, 2.0)
		_:
			DrawUtil.ellipse_outlined(self, Vector2(0.0, 2.0 + y), 10.5, 10.0, outfit)
			var belt := Color(0.55, 0.36, 0.2)
			if job == "thief":
				belt = Color(0.75, 0.2, 0.25)
			draw_line(Vector2(-9.0, 5.0 + y), Vector2(9.0, 5.0 + y), belt, 3.0)


func _draw_hair(head: Vector2, back_view: bool) -> void:
	var pts := PackedVector2Array()
	var steps := 12
	for i in steps + 1:
		var a := PI + PI * float(i) / float(steps)
		pts.append(head + Vector2(cos(a), sin(a)) * 10.3)
	if back_view:
		pts.append(head + Vector2(9.0, 5.0))
		pts.append(head + Vector2(-9.0, 5.0))
	else:
		pts.append(head + Vector2(4.0, -3.0))
		pts.append(head + Vector2(-2.0, -1.0))
	draw_colored_polygon(pts, DrawUtil.tint(HAIR, flash))
	draw_arc(head, 10.3, PI, TAU, 16, DrawUtil.OUTLINE, 2.0, true)


func _draw_job_hat(head: Vector2, back_view: bool) -> void:
	match job:
		"mage":
			var hat := PackedVector2Array([
				head + Vector2(-13.0, -5.0), head + Vector2(13.0, -5.0), head + Vector2(4.0, -28.0),
			])
			draw_colored_polygon(hat, Color(0.42, 0.26, 0.7))
			hat.append(hat[0])
			draw_polyline(hat, DrawUtil.OUTLINE, 2.0, true)
			draw_line(head + Vector2(-12.0, -6.0), head + Vector2(12.0, -6.0), Color(1.0, 0.85, 0.35), 2.5)
		"archer":
			DrawUtil.ellipse_outlined(self, head + Vector2(0.0, -8.0), 10.5, 5.0, Color(0.25, 0.5, 0.3), DrawUtil.OUTLINE, 1.5)
			draw_line(head + Vector2(5.0, -10.0), head + Vector2(14.0, -20.0), Color(0.95, 0.35, 0.3), 3.0, true)
		"acolyte":
			draw_arc(head + Vector2(0.0, -3.0), 11.0, PI * 1.1, PI * 1.9, 12, Color(1.0, 0.85, 0.35), 2.5, true)
		"thief":
			draw_line(head + Vector2(-10.0, -4.0), head + Vector2(10.0, -4.0), Color(0.75, 0.2, 0.25), 4.0)
			if not back_view:
				draw_line(head + Vector2(-9.0, 4.5), head + Vector2(9.0, 4.5), Color(0.2, 0.2, 0.25, 0.9), 4.0)
			else:
				draw_line(head + Vector2(-2.0, -4.0), head + Vector2(-9.0, 4.0), Color(0.75, 0.2, 0.25), 3.0)


func _draw_weapon(side: float, y: float) -> void:
	var hand := Vector2(side * 10.0, 3.0 + y)
	var ang := Vector2(side * 0.5, 1.0).angle()
	var aiming := swing_time > 0.0
	if aiming and (swing_kind == "slash" or swing_kind == "bash"):
		var p := 1.0 - swing_time / swing_total
		ang = swing_dir.angle() - 1.1 + 2.2 * minf(1.0, p * 1.6)
	elif aiming and swing_kind == "whirl":
		ang = (1.0 - swing_time / swing_total) * TAU * 2.0
	elif aiming:
		ang = swing_dir.angle()
	var d := Vector2.from_angle(ang)
	match str(jinfo.get("wtype", "sword")):
		"staff":
			var top := hand + Vector2(0.0, -26.0)
			if aiming:
				top = hand + d * 26.0
			draw_line(hand + (hand - top).normalized() * 6.0, top, Color(0.55, 0.36, 0.2), 4.0, true)
			var glow := 0.5 if not aiming else 1.0
			draw_circle(top, 7.0, Color(0.78, 0.6, 1.0, 0.3 * glow))
			DrawUtil.circle_outlined(self, top, 4.5, Color(0.8, 0.65, 1.0), DrawUtil.OUTLINE, 1.5)
		"bow":
			var aim := swing_dir if aiming else Vector2(side, 0.2).normalized()
			var c := hand + aim * 6.0
			draw_arc(c, 14.0, aim.angle() - 1.2, aim.angle() + 1.2, 14, Color(0.55, 0.36, 0.2), 3.0, true)
			var pull := 6.0 if aiming else 0.0
			var tip_a := c + Vector2.from_angle(aim.angle() - 1.2) * 14.0
			var tip_b := c + Vector2.from_angle(aim.angle() + 1.2) * 14.0
			var mid := c + aim * (5.0 - pull)
			draw_line(tip_a, mid, Color(0.95, 0.95, 0.9), 1.2, true)
			draw_line(tip_b, mid, Color(0.95, 0.95, 0.9), 1.2, true)
		"mace":
			var head_pos := hand + d * 18.0
			draw_line(hand, head_pos, Color(0.55, 0.36, 0.2), 4.0, true)
			DrawUtil.circle_outlined(self, head_pos, 6.0, Color(0.7, 0.72, 0.78), DrawUtil.OUTLINE, 1.5)
		"dagger":
			var tip := hand + d * 13.0
			draw_line(hand, tip, DrawUtil.OUTLINE, 5.0, true)
			draw_line(hand, tip, Color(0.85, 0.9, 0.98), 3.0, true)
			var off_hand := Vector2(-side * 10.0, 3.0 + y)
			var tip2 := off_hand + Vector2(-side * 0.4, 1.0).normalized() * 11.0
			draw_line(off_hand, tip2, DrawUtil.OUTLINE, 5.0, true)
			draw_line(off_hand, tip2, Color(0.85, 0.9, 0.98), 3.0, true)
		_:
			var tip3 := hand + d * 24.0
			draw_line(hand, tip3, DrawUtil.OUTLINE, 6.0, true)
			draw_line(hand, tip3, Color(0.85, 0.9, 0.98), 3.5, true)
			var guard := d.orthogonal() * 5.0
			draw_line(hand + d * 4.0 - guard, hand + d * 4.0 + guard, Color(0.75, 0.55, 0.2), 3.0, true)


func _draw_headgear(head: Vector2) -> void:
	var gear := str(Game.equipment.get("head", ""))
	if gear == "mochi_crown":
		var c := head + Vector2(0.0, -10.0)
		var pts := PackedVector2Array([
			c + Vector2(-9.0, 2.0), c + Vector2(-9.0, -6.0), c + Vector2(-4.5, -2.0),
			c + Vector2(0.0, -9.0), c + Vector2(4.5, -2.0), c + Vector2(9.0, -6.0), c + Vector2(9.0, 2.0),
		])
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.25))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.55, 0.4, 0.05), 1.5, true)
		draw_circle(c + Vector2(0.0, -2.0), 1.8, Color(0.9, 0.3, 0.4))
	elif gear == "flower_hat":
		var c2 := head + Vector2(0.0, -8.0)
		DrawUtil.ellipse_outlined(self, c2 + Vector2(0.0, 2.0), 13.0, 3.5, Color(0.95, 0.85, 0.55), DrawUtil.OUTLINE, 1.5)
		DrawUtil.ellipse_outlined(self, c2 + Vector2(0.0, -2.0), 7.5, 5.0, Color(0.95, 0.85, 0.55), DrawUtil.OUTLINE, 1.5)
		for i in 5:
			var a := TAU * float(i) / 5.0
			draw_circle(c2 + Vector2(6.0, -3.0) + Vector2.from_angle(a) * 2.6, 2.0, Color(1.0, 0.55, 0.7))
		draw_circle(c2 + Vector2(6.0, -3.0), 1.6, Color(1.0, 0.9, 0.3))
