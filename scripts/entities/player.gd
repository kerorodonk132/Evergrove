class_name Player
extends Entity
## The character you control. Five jobs share one body:
## Swordsman, Mage, Archer, Acolyte and Thief. Each has its own basic attack,
## two skills, outfit and weapon. Switch jobs at the Job Guild in town.

## Heal restores at most this share of each target's max HP.
const HEAL_CAP := 0.4
## How much of Heal reaches the Acolyte themself (allies get it all): a
## healer, not an unkillable tank. Simulations try values with self_heal=...
## Envenom's poison per second is at least this share of the target's max HP
## (times the skill's rank bonus), so it keeps up with tough enemies. 1.2%
## (with Thief HP x1.05) puts the Thief's wall near floor 100 like the other
## jobs; the "wall" simulation, Dec 2026.
const POISON_MAX_HP := 0.012
static var poison_max_hp := POISON_MAX_HP
const SELF_HEAL_SHARE := 0.25
static var self_heal_share := SELF_HEAL_SHARE
const SKILL_SOUNDS := {
	"bash": "swing", "whirl": "swing", "envenom": "swing", "cloak": "dodge",
	"fire_bolt": "magic", "frost_nova": "magic", "holy_light": "magic", "heal": "heal",
	"double_shot": "bow", "arrow_rain": "bow", "charge_arrow": "bow",
	"guard": "swing", "thunderstorm": "magic", "blessing": "heal", "backstab": "dodge",
}
const ATTACK_SOUNDS := {"bolt": "magic", "arrow": "bow"}
const ROLL_TIME := 0.26
## Perfect dodge: a hit that lands within this long of starting a roll (so
## you rolled at the last moment) slows time for a moment, refunds the roll's
## stamina, and makes your next attack within PERFECT_CRIT_TIME a sure crit.
const PERFECT_WINDOW := 0.18
const PERFECT_SLOW := 0.5
const PERFECT_CRIT_TIME := 2.0
## Chance that a hit misses a Thief completely (evasion).
const THIEF_EVADE := 0.15
const SWING_TIME := 0.2
const SKIN := Color(1.0, 0.86, 0.72)
const HAIR := Color(0.45, 0.28, 0.18)
const BOOTS := Color(0.32, 0.22, 0.16)

## Recording videos only: going down ends the clip (film_down) instead of a
## death and a rebirth.
static var film_no_death := false
var film_down := false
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
var bless_cut := 0.15
var riposte_time := 0.0
## Seconds left on a perfect dodge's sure crit (see dodged).
var perfect_crit := 0.0
var _perfect_used := false
var _last_perfect := -100000
## Perfect dodges this session (for tests).
static var perfect_dodges := 0
var riposte_active := false
var ambush_mult := 1.5
## Remodel state: Guard's form, Smoke Bomb (no ambush), Cyclone and Snipe.
var guard_form := ""
var guard_rk := 1.0
var counter_cd := 0.0
var ambush_ok := true
var cyclone_time := 0.0
var cyclone_hits := 0
var cyclone_next := 0.0
var cyclone_mult := 0.45
var cyclone_radius := 84.0
var charge_id := ""
var charge_action := ""
var charge_time := 0.0
var charge_rk := 1.0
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
	if stun > 0.0:
		# Frozen (the Ashen Banner's Wren): no moving or acting until it thaws.
		velocity = Vector2.ZERO
		move_with_knockback(delta)
		Game.hp = hp
		Game.sp = sp
		queue_redraw()
		return
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Game.touch_move.length() > 0.15:
		move = Game.touch_move
	if roll_time > 0.0:
		roll_time -= delta
		velocity = roll_dir * float(s["move_speed"]) * 2.7
	else:
		var speed := float(s["move_speed"])
		if charge_id != "":
			speed *= 0.4
		elif cyclone_time > 0.0:
			speed *= 0.85
		elif swing_time > 0.0 and str(jinfo["attack"]) == "melee":
			speed *= 0.45
		elif swing_time > 0.0:
			speed *= 0.7
		speed *= move_mult()
		velocity = move * speed
		if move.length() > 0.2:
			facing = move.normalized()
		_handle_actions(move)
		velocity = body_push(velocity)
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
	if combat_timer > 0.0:
		Journal.note_fight(delta)
	for k in skill_cd.keys():
		skill_cd[k] = maxf(0.0, float(skill_cd[k]) - delta)
	guard_time = maxf(0.0, guard_time - delta)
	bless_time = maxf(0.0, bless_time - delta)
	riposte_time = maxf(0.0, riposte_time - delta)
	# The sure crit is spent by the first attack that uses it (every target
	# that one swing hits).
	if _perfect_used:
		perfect_crit = 0.0
		_perfect_used = false
	perfect_crit = maxf(0.0, perfect_crit - delta)
	counter_cd = maxf(0.0, counter_cd - delta)
	_tick_cyclone(delta)
	_tick_charge(delta)
	stamina = minf(max_stamina, stamina + float(s["stamina_regen"]) * delta)
	sp = minf(max_sp, sp + float(s["sp_regen"]) * delta)
	if combat_timer <= 0.0:
		hp = minf(max_hp, hp + max_hp * 0.02 * delta)


func _handle_actions(move: Vector2) -> void:
	# The press that just closed a menu or dialog (A or B on a controller)
	# isn't also a roll, an attack or a chat.
	if Game.main != null and Game.main.ui_just_closed():
		return
	if Input.is_action_just_pressed("dodge"):
		_try_roll(move)
		return
	var ids := skill_ids()
	if Input.is_action_just_pressed("skill_1") and ids.size() > 0 and str(ids[0]) != "":
		use_skill(str(ids[0]), "skill_1")
	elif Input.is_action_just_pressed("skill_2") and ids.size() > 1 and str(ids[1]) != "":
		use_skill(str(ids[1]), "skill_2")
	elif Input.is_action_pressed("attack") and attack_cd <= 0.0 and swing_time <= 0.0 and charge_id == "":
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


## The enemy you're fighting: the one you hit most recently (within the last
## few seconds). Backstab jumps behind it rather than whoever is nearest.
var _struck: Entity = null
var _struck_at := -100.0
var _struck_frame := -1


func _mark_struck(e: Entity) -> void:
	_struck = e
	_struck_at = Time.get_ticks_msec() / 1000.0
	_struck_frame = Engine.get_process_frames()


func _struck_target(range_px: float) -> Entity:
	if _struck == null or not is_instance_valid(_struck) or _struck.is_dead or not _struck.is_in_group("enemies"):
		return null
	if Time.get_ticks_msec() / 1000.0 - _struck_at > 4.0:
		return null
	if _struck.global_position.distance_to(global_position) > range_px:
		return null
	return _struck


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
	ambush = stealth > 0.0 and ambush_ok
	stealth = 0.0
	ambush_ok = true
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
	if invuln > 0.0 and not is_dead:
		dodged()
	# Thief: nimble enough that some hits miss outright.
	if job == "thief" and not is_dead and invuln <= 0.0 and randf() < THIEF_EVADE:
		Fx.text(global_position + Vector2(0.0, -46.0), "Miss", Color(0.85, 0.95, 1.0), 15)
		if Game.boss_fight_active():
			Rival.misses += 1
		return 0.0
	var m := float(s.get("dmg_taken_mult", 1.0))
	if guard_time > 0.0:
		m *= 1.0 - guard_cut
		knock *= 0.2
	if bless_time > 0.0:
		m *= 1.0 - bless_cut
	var dealt := super(raw * m, attack_element, crit_chance, knock, crit_mult)
	if dealt > 0.0:
		Settings.buzz(35)
		if guard_time > 0.0 and guard_form == "a" and counter_cd <= 0.0 and not is_dead:
			# Counter Guard: strike back at whatever is right next to you.
			counter_cd = 0.3
			_begin_attack()
			_hit_circle(80.0, 1.2 * guard_rk, 200.0, "")
			ambush = false
			riposte_active = false
	return dealt


func _crit() -> float:
	if perfect_crit > 0.0:
		_perfect_used = true
		return 1.0
	return 1.0 if ambush else float(s["crit"])


## Something would have hit you, but you were rolling (invulnerable). If the
## roll started only a moment ago, it's a perfect dodge.
func dodged() -> void:
	if is_dead or roll_time <= 0.0 or ROLL_TIME - roll_time > PERFECT_WINDOW:
		return
	var now := Time.get_ticks_msec()
	if now - _last_perfect < 800:
		return
	_last_perfect = now
	perfect_dodges += 1
	perfect_crit = PERFECT_CRIT_TIME
	_perfect_used = false
	stamina = minf(max_stamina, stamina + float(s["dodge_cost"]))
	Fx.slowmo(PERFECT_SLOW)
	Fx.burst(global_position, Color(0.6, 0.9, 1.0), 70.0, 0.35)
	Fx.text(global_position + Vector2(0.0, -52.0), "Perfect!", Color(0.65, 0.92, 1.0), 20)
	Sfx.play("magic", 0.0, -2.0, 1.7)
	Settings.buzz(20)
	if not Game.tips_seen.has("perfect_dodge"):
		Game.tips_seen["perfect_dodge"] = true
		Game.toast.emit("Perfect dodge! Roll just as a hit lands: time slows, and your next attack is a sure critical hit.", Color(0.65, 0.92, 1.0))


func _hit_arc(dir: Vector2, reach: float, arc: float, mult: float, knock_force: float, is_skill: bool) -> Array:
	var hits: Array = []
	for n in Fx.player_targets(get_tree()):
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
	# The one you were aiming at counts as the enemy you're fighting.
	var aimed: Entity = null
	var best_angle := INF
	for e in hits:
		var ent := e as Entity
		if ent == null or not is_instance_valid(ent):
			continue
		var ang := absf(dir.angle_to(ent.global_position - global_position))
		if ang < best_angle:
			best_angle = ang
			aimed = ent
	if aimed != null:
		_mark_struck(aimed)
	_hit_feel(hits.size(), is_skill)
	return hits


func _hit_circle(r: float, mult: float, knock_force: float, element_override: String) -> Array:
	var hits: Array = []
	for n in Fx.player_targets(get_tree()):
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


## Monsters don't block you (so you never get stuck in a crowd), but you
## can't stand inside one either: the deeper you are in a monster's body,
## the harder it pushes you out, and you can't walk into a big one (a boss)
## at all. Rolling goes straight through (this isn't called mid-roll).
const BODY_PUSH := 640.0
## Monsters at least this big are solid to walk into.
const SOLID_RADIUS := 24.0


## [param vel] with the pushes added (and, for big monsters, without the
## part that walks into them).
func body_push(vel: Vector2) -> Vector2:
	var push := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e == null or e.is_dead or e.collision_layer == 0 or e.stealth > 0.0:
			continue
		var gap := e.radius * 1.15 + radius * 0.6
		var off := global_position - e.global_position
		var d2 := off.length_squared()
		if d2 >= gap * gap:
			continue
		var d := sqrt(d2)
		var dir := off / d if d > 0.5 else -facing
		if e.radius >= SOLID_RADIUS:
			var inward := -vel.dot(dir)
			if inward > 0.0:
				vel += dir * inward
		push += dir * (1.0 - d / gap) * BODY_PUSH
	return vel + push


func _hit_feel(hits: int, is_skill: bool) -> void:
	if hits <= 0:
		return
	# Basic hits only freeze for a blink (no shake: it tires the eyes on a
	# phone); skills shake a little; critical hits add their own (Fx.crit_feel).
	if is_skill:
		Fx.hitstop(0.07)
		Fx.shake(3.5)
	else:
		Fx.hitstop(0.035)


func _deal(target: Entity, mult: float, knock: Vector2, is_skill: bool, element_override: String) -> void:
	# Hits from anything else (arrows, spells) also mark who you're fighting;
	# a swing marks the enemy it was aimed at (see _hit_arc).
	if Engine.get_process_frames() != _struck_frame:
		_mark_struck(target)
	var raw := _raw(mult, is_skill)
	var rb: Dictionary = s["race_bonus"]
	raw *= 1.0 + float(rb.get(target.race, 0.0))
	var el := element_override if element_override != "" else str(s["element"])
	Journal.note_hit(el)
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
	p.from_player = true
	p.knock = 120.0
	Fx.add_entity(p)
	return p


## For the hooded figure's journal: how far away the nearest enemy is when
## you attack (or -1 if nothing's near).
func _note_action() -> void:
	var e := _nearest_enemy(700.0)
	Journal.note_action(e.global_position.distance_to(global_position) if e != null else -1.0)


# ---------------------------------------------------------------- basic attack

func _basic_attack() -> void:
	_begin_attack()
	_note_action()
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

func use_skill(id: String, from_action: String = "") -> void:
	if is_dead or not Data.SKILLS.has(id):
		return
	var sk: Dictionary = Data.SKILLS[id]
	if not Game.skill_unlocked(id):
		Game.toast.emit("%s isn't learned for this job. Open the menu > Skills." % str(sk["name"]), Color(0.85, 0.85, 0.85))
		return
	if float(skill_cd.get(id, 0.0)) > 0.0 or roll_time > 0.0 or charge_id != "":
		return
	# Remodels ("a"/"b") change how a skill works; "" is the base skill.
	var form := Game.remodel_of(id)
	# Backstab needs someone to stab: check before spending SP.
	var stab_target: Entity = null
	if id == "backstab":
		var stab_range := 480.0 if form == "a" else 240.0
		stab_target = _struck_target(stab_range)
		if stab_target == null:
			stab_target = _nearest_enemy(stab_range)
		if stab_target == null:
			Fx.text(global_position + Vector2(0.0, -46.0), "No target", Color(0.85, 0.85, 0.85), 14)
			return
	var cost := Game.skill_sp_cost(id)
	if sp < cost:
		Fx.text(global_position + Vector2(0.0, -46.0), "Not enough SP", Color(0.6, 0.8, 1.0), 14)
		return
	sp -= cost
	skill_cd[id] = Game.skill_cooldown(id, float(s["cd_mult"]))
	Monster.sense_cast(self)
	_note_action()
	Sfx.play(str(SKILL_SOUNDS.get(id, "magic")), 0.05)
	if id != "heal" and id != "cloak" and id != "guard" and id != "blessing":
		_begin_attack()
	# Each rank above 1 makes the skill stronger (see "per_rank" in Data.SKILLS).
	var rank := maxi(1, Game.skill_rank(id))
	var rk := 1.0 + float(sk.get("per_rank", 0.0)) * float(rank - 1)
	if form != "":
		Fx.text(global_position + Vector2(0.0, -62.0), Game.skill_label(id), Color(0.75, 0.9, 1.0), 13)
	match id:
		"bash":
			swing_dir = _aim_dir(170.0)
			swing_time = 0.26
			swing_total = 0.26
			swing_kind = "bash"
			if form == "a":
				knock_velocity += swing_dir * 200.0
				_hit_arc(swing_dir, 88.0, deg_to_rad(170.0), 1.45 * rk, 220.0, true)
			else:
				knock_velocity += swing_dir * (150.0 if form == "b" else 300.0)
				var mult := 1.2 if form == "b" else 2.2
				var bashed := _hit_arc(swing_dir, 72.0, deg_to_rad(95.0), mult * rk, 120.0 if form == "b" else 380.0, true)
				var stun_s := 2.5 if form == "b" else (1.0 if rank >= 3 else 0.0)
				if stun_s > 0.0:
					for e in bashed:
						var be := e as Entity
						if be != null and not be.is_dead:
							be.apply_stun(stun_s)
		"whirl":
			var r := float(s["whirl_radius"]) * (1.25 if rank >= 3 else 1.0)
			whirl_time = 0.35
			swing_time = 0.3
			swing_total = 0.3
			swing_kind = "whirl"
			if form == "a":
				cyclone_time = 2.0
				cyclone_hits = 4
				cyclone_next = 0.0
				cyclone_mult = 0.45 * rk
				cyclone_radius = r * 0.85
				swing_time = 0.0
			elif form == "b":
				var pulled := _hit_circle(r, 0.8 * rk, 200.0, "")
				for e in pulled:
					var m := e as Monster
					if m != null and not m.is_dead:
						m.taunt(self, 4.0)
				Fx.text(global_position + Vector2(0.0, -46.0), "Come at me!", Color(1.0, 0.8, 0.5), 15)
				Fx.burst(global_position, Color(1.0, 0.7, 0.4), r, 0.35)
			else:
				_hit_circle(r, 1.6 * rk, 280.0, "")
				Fx.burst(global_position, Color(0.7, 0.92, 1.0), r, 0.3)
		"guard":
			guard_form = form
			guard_rk = rk
			guard_time = 2.0 if form == "a" else 3.0 + float(rank - 1)
			guard_cut = 0.4 if form == "b" else 0.5 + 0.1 * float(rank - 1)
			if form == "b":
				for c in _companions_near(220.0):
					c.ward_time = guard_time
					c.ward_cut = guard_cut
					Fx.burst(c.global_position, Color(0.6, 0.8, 1.0), 30.0, 0.4)
			Fx.burst(global_position, Color(0.6, 0.8, 1.0), 40.0, 0.4)
			Fx.text(global_position + Vector2(0.0, -46.0), "Counter!" if form == "a" else ("Rally!" if form == "b" else "Guard!"), Color(0.7, 0.85, 1.0), 15)
		"fire_bolt":
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "cast"
			if form == "a":
				var meteor_target := _nearest_enemy(420.0)
				var spot := global_position + facing * 180.0
				if meteor_target != null:
					spot = meteor_target.global_position
				swing_dir = (spot - global_position).normalized()
				var tg := Fx.telegraph_circle(spot, 100.0, 1.0, _raw(0.9 * rk, true), "fire", "enemies", null)
				if tg != null:
					tg.color = Color(1.0, 0.5, 0.2)
					tg.knock = 120.0
					tg.cancel_with_source = false
					tg.label = "METEOR"
			else:
				swing_dir = _aim_dir(380.0)
				var bolt := _shoot(swing_dir, (0.75 if form == "b" else 2.0) * rk, 560.0, 0.7, 9.0, "fire", Color(1.0, 0.55, 0.25), "orb", true)
				if form == "b":
					bolt.chain_left = 2
		"frost_nova":
			swing_time = 0.3
			swing_total = 0.3
			swing_kind = "cast"
			if form == "a":
				_frost_wall(_aim_dir(300.0), rk)
			else:
				nova_time = 0.4
				var frozen := _hit_circle(110.0, 1.1 * rk, 60.0, "water")
				var freeze := 2.0 + 0.5 * float(rank - 1)
				if form == "b":
					freeze *= 0.5
				for e in frozen:
					var ent := e as Entity
					if ent != null and not ent.is_dead:
						ent.apply_stun(freeze)
						if form == "b":
							ent.vuln_time = maxf(ent.stun, 0.6)
							ent.vuln_mult = 1.3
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
			if form == "a":
				var spear := Fx.telegraph_circle(center, 44.0, 0.35, _raw(3.0 * rk, true), "wind", "enemies", null)
				if spear != null:
					spear.color = Color(0.85, 0.95, 1.0)
					spear.knock = 120.0
					spear.cancel_with_source = false
			elif form == "b":
				var cloud := SkillZone.new()
				cloud.kind = "cloud"
				cloud.duration = 6.05
				cloud.tick = 1.0
				cloud.amount = _raw(0.3 * rk, true)
				cloud.element = "wind"
				cloud.crit_chance = float(s["crit"])
				cloud.crit_mult = float(s["crit_dmg"])
				cloud.race_bonus = s["race_bonus"]
				cloud.follow = self
				cloud.position = global_position + Vector2(0.0, -70.0)
				Fx.add_top(cloud)
			else:
				var strikes := 5 if rank >= 3 else 3
				for i in strikes:
					var spot2 := center
					if i > 0:
						spot2 += Vector2.from_angle(TAU * float(i) / float(strikes - 1) + randf() * 0.4) * 60.0
					var tg2 := Fx.telegraph_circle(spot2, 52.0, 0.35 + 0.12 * float(i), _raw(1.2 * rk, true), "wind", "enemies", null)
					if tg2 != null:
						tg2.color = Color(0.75, 0.9, 1.0)
						tg2.knock = 60.0
						tg2.cancel_with_source = false
		"double_shot":
			swing_dir = _aim_dir(400.0)
			swing_time = 0.22
			swing_total = 0.22
			swing_kind = "shoot"
			var el := str(s["element"])
			if form == "a":
				for off in [-0.36, -0.18, 0.0, 0.18, 0.36]:
					_shoot(swing_dir.rotated(float(off)), 0.7 * rk, 740.0, 0.5, 5.0, el, Color(1.0, 0.85, 0.4), "arrow", true)
			elif form == "b":
				var pierce_arrow := _shoot(swing_dir, 1.6 * rk, 860.0, 0.65, 6.0, el, Color(0.6, 0.9, 1.0), "arrow", true)
				pierce_arrow.pierce = true
			else:
				for off in [-0.08, 0.08]:
					_shoot(swing_dir.rotated(float(off)), 1.3 * rk, 760.0, 0.56, 5.0, el, Color(1.0, 0.85, 0.4), "arrow", true)
		"arrow_rain":
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "shoot"
			if form == "b":
				swing_dir = facing
				_hit_circle(110.0, 1.8 * rk, 420.0, "")
				Fx.burst(global_position, Color(1.0, 0.9, 0.6), 110.0, 0.35)
			else:
				var t_enemy := _nearest_enemy(420.0)
				var spot3 := global_position + facing * 160.0
				if t_enemy != null:
					spot3 = t_enemy.global_position
				swing_dir = (spot3 - global_position).normalized()
				var tg3 := Fx.telegraph_circle(spot3, 90.0, 0.45, _raw((1.3 if form == "a" else 2.6) * rk, true), str(s["element"]), "enemies", null)
				if tg3 != null:
					tg3.color = Color(0.45, 0.75, 1.0)
					tg3.knock = 80.0
					tg3.cancel_with_source = false
				if form == "a":
					var rain := SkillZone.new()
					rain.kind = "rain"
					rain.radius = 90.0
					rain.duration = 3.05
					rain.amount = _raw(0.5 * rk, true)
					rain.element = str(s["element"])
					rain.crit_chance = float(s["crit"])
					rain.crit_mult = float(s["crit_dmg"])
					rain.race_bonus = s["race_bonus"]
					rain.position = spot3
					Fx.add_ground(rain)
		"charge_arrow":
			swing_dir = _aim_dir(400.0)
			if form == "a":
				# Snipe: draw while the button is held, fire on release (max 2 s).
				charge_id = id
				charge_action = from_action
				charge_time = 0.0
				charge_rk = rk
				swing_kind = "shoot"
			else:
				swing_time = 0.3
				swing_total = 0.3
				swing_kind = "shoot"
				var arrow := _shoot(swing_dir, (2.7 if form == "b" else 3.0) * rk, 680.0, 0.6, 7.0, str(s["element"]), Color(1.0, 0.7, 0.35), "arrow", true)
				if form == "b":
					arrow.knock = 40.0
					arrow.root_secs = 2.0
				else:
					arrow.knock = 460.0
		"heal":
			heal_time = 0.5
			var amount := float(s["heal_power"]) * rk
			var cap := HEAL_CAP + 0.05 * float(rank - 1)
			if form == "a":
				var sanct := SkillZone.new()
				sanct.kind = "sanctuary"
				sanct.radius = 150.0
				sanct.duration = 6.05
				sanct.amount = amount * 0.25
				sanct.cap_share = cap * 0.25
				sanct.position = global_position
				Fx.add_ground(sanct)
			else:
				if form == "b":
					amount *= 0.5
					cap *= 0.5
				for n in get_tree().get_nodes_in_group("player_side"):
					var ally := n as Entity
					if ally != null and not ally.is_dead and ally.global_position.distance_to(global_position) < 180.0:
						# Capped so the Acolyte stays a strong survivor, not an unkillable one.
						var share := self_heal_share if ally == self else 1.0
						ally.heal(minf(amount * share, ally.max_hp * cap * share))
						Fx.burst(ally.global_position, Color(1.0, 0.95, 0.6), 34.0, 0.4)
		"holy_light":
			swing_time = 0.25
			swing_total = 0.25
			swing_kind = "cast"
			if form == "b":
				var cross_target := _nearest_enemy(400.0)
				var c_spot := global_position + facing * 160.0
				if cross_target != null:
					c_spot = cross_target.global_position
				swing_dir = (c_spot - global_position).normalized()
				for d in [Vector2.RIGHT, Vector2.DOWN]:
					var dv: Vector2 = d
					var beam := Fx.telegraph_line(c_spot - dv * 100.0, dv, 200.0, 34.0, 0.3, _raw(0.95 * rk, true), "holy", "enemies", null)
					if beam != null:
						beam.color = Color(1.0, 0.92, 0.5)
						beam.knock = 60.0
						beam.cancel_with_source = false
			else:
				swing_dir = _aim_dir(380.0)
				var holy := _shoot(swing_dir, (2.7 if form == "a" else 3.0) * rk, 520.0, 0.75, 9.0, "holy", Color(1.0, 0.95, 0.6), "orb", true)
				if form == "a":
					var unholy := 345.0 / 270.0
					holy.race_mult = {"undead": unholy, "demon": unholy, "spirit": unholy}
		"blessing":
			var b := 0.15 + 0.05 * float(rank - 1)
			heal_time = 0.5
			if form == "a":
				bless_time = 8.0
				bless_amount = b
				bless_cut = b
				for c in _companions_near(240.0):
					c.buff_time = 8.0
					c.buff_dmg = b
					c.ward_time = 8.0
					c.ward_cut = b
					Fx.burst(c.global_position, Color(1.0, 0.9, 0.5), 34.0, 0.4)
			elif form == "b":
				bless_time = 12.0
				bless_amount = b + 0.15
				bless_cut = 0.0
			else:
				bless_time = 12.0
				bless_amount = b
				bless_cut = b
			Fx.burst(global_position, Color(1.0, 0.9, 0.5), 60.0, 0.5)
			Fx.text(global_position + Vector2(0.0, -46.0), "Blessed!", Color(1.0, 0.92, 0.6), 15)
		"envenom":
			swing_dir = _aim_dir(150.0)
			swing_time = 0.22
			swing_total = 0.22
			swing_kind = "bash"
			var hit := _hit_arc(swing_dir, 60.0, deg_to_rad(80.0), (1.2 if form != "" else 1.5) * rk, 160.0, true)
			var per_tick := float(s["atk"]) * 0.3 * rk
			for e in hit:
				var ent2 := e as Entity
				if ent2 == null or ent2.is_dead:
					continue
				if form == "b" and ent2.poison_left > 0:
					var left := ent2.poison_damage * float(ent2.poison_left)
					ent2.poison_left = 0
					Fx.text(ent2.global_position + Vector2(0.0, -40.0), "Burst!", Color(0.6, 1.0, 0.4), 14)
					ent2.true_damage(left, Color(0.6, 1.0, 0.4))
					if ent2.is_dead:
						continue
				var tick := maxf(per_tick, ent2.max_hp * poison_max_hp * rk)
				ent2.apply_poison(tick, 5)
				if form == "a":
					ent2.plague_dmg = tick
		"cloak":
			if form == "a":
				stealth = 3.0
				ambush_ok = false
				for c in _companions_near(240.0):
					c.stealth = 3.0
				for n in get_tree().get_nodes_in_group("enemies"):
					var m2 := n as Monster
					if m2 != null and not m2.is_dead and m2.global_position.distance_to(global_position) < 320.0:
						m2.target = null
						m2.waiting = false
				var smoke := SkillZone.new()
				smoke.kind = "smoke"
				smoke.radius = 110.0
				smoke.duration = 1.5
				smoke.position = global_position
				Fx.add_ground(smoke)
			else:
				ambush_ok = true
				stealth = 2.0 if form == "b" else 4.0 + float(rank - 1)
				ambush_mult = 1.5 if form == "b" else 1.5 + 0.25 * float(rank - 1)
			Fx.burst(global_position, Color(0.4, 0.4, 0.55), 40.0, 0.4)
			Fx.text(global_position + Vector2(0.0, -46.0), "Hidden", Color(0.75, 0.75, 0.9), 15)
		"backstab":
			var start_pos := global_position
			var behind := (stab_target.global_position - global_position).normalized()
			if behind == Vector2.ZERO:
				behind = facing
			var behind_at: Vector2 = stab_target.global_position + behind * (stab_target.radius + radius + 6.0)
			# Never into the walls round a tower room's holes.
			if not RoomShape.blocked(behind_at, radius):
				global_position = behind_at
			Fx.burst(start_pos, Color(0.4, 0.4, 0.55), 30.0, 0.3)
			swing_dir = -behind
			swing_time = 0.22
			swing_total = 0.22
			swing_kind = "bash"
			var mult2 := 2.0 if form == "a" else (1.7 if form == "b" else 2.5)
			var stabbed := _hit_arc(swing_dir, 70.0, deg_to_rad(100.0), mult2 * rk, 200.0, true)
			# A stab in the back breaks a healer's spell (Ilse).
			for e in stabbed:
				var rv := e as Rival
				if rv != null and not rv.is_dead and rv.role == "priest" and rv.state == "heal":
					rv.interrupt()
			if form == "b":
				for e in stabbed:
					var se := e as Entity
					if se != null and not se.is_dead:
						se.apply_stun(1.5)
			elif form == "a":
				# Hit and run: blink straight back to where you started.
				Fx.burst(global_position, Color(0.4, 0.4, 0.55), 30.0, 0.3)
				global_position = start_pos
	facing = swing_dir if swing_time > 0.0 else facing
	ambush = false
	riposte_active = false


func _companions_near(r: float) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("companion"):
		var c := n as Entity
		if c != null and not c.is_dead and c.global_position.distance_to(global_position) <= r:
			out.append(c)
	return out


## Frost Wall: ice across your aim; monsters on the line are hit and frozen.
func _frost_wall(aim: Vector2, rk: float) -> void:
	var center := global_position + aim * 80.0
	var along := aim.orthogonal()
	var wall := IceWall.new()
	wall.dir = along
	wall.length = 220.0
	wall.position = center
	Fx.add_ground(wall)
	var hits := 0
	for n in Fx.player_targets(get_tree()):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var local := e.global_position - center
		var t := clampf(local.dot(along), -110.0, 110.0)
		if (local - along * t).length() <= 26.0 + e.radius:
			_deal(e, 0.8 * rk, aim * 160.0, true, "water")
			e.apply_stun(1.0)
			hits += 1
	_hit_feel(hits, true)
	Fx.burst(center, Color(0.7, 0.9, 1.0), 60.0, 0.35)


## Cyclone (Whirl remodel): hits around you every 0.5 s while you keep moving.
func _tick_cyclone(delta: float) -> void:
	if cyclone_time <= 0.0:
		return
	cyclone_time -= delta
	cyclone_next -= delta
	if cyclone_next <= 0.0 and cyclone_hits > 0:
		cyclone_hits -= 1
		cyclone_next = 0.5
		whirl_time = 0.35
		_begin_attack()
		_hit_circle(cyclone_radius, cyclone_mult, 120.0, "")
		ambush = false
		riposte_active = false
		Sfx.play("swing", 0.1, -6.0)


## Snipe (Charge Arrow remodel): longer draw = stronger shot, up to 2 s.
func _tick_charge(delta: float) -> void:
	if charge_id == "":
		return
	charge_time += delta
	swing_dir = _aim_dir(420.0)
	facing = swing_dir
	var held := charge_action != "" and Input.is_action_pressed(charge_action)
	if charge_time >= 2.0 or not held:
		_release_snipe()


func _release_snipe() -> void:
	if charge_id == "":
		return
	var power := clampf(charge_time / 2.0, 0.0, 1.0)
	charge_id = ""
	_begin_attack()
	swing_time = 0.3
	swing_total = 0.3
	swing_kind = "shoot"
	var arrow := _shoot(swing_dir, (2.5 + 2.5 * power) * charge_rk, 900.0, 0.6, 7.0, str(s["element"]), Color(1.0, 0.95, 0.5), "arrow", true)
	arrow.knock = 0.0
	if power >= 0.99:
		Fx.text(global_position + Vector2(0.0, -46.0), "Full draw!", Color(1.0, 0.95, 0.5), 14)
	Sfx.play("bow", 0.05)
	ambush = false
	riposte_active = false


func _try_roll(move: Vector2) -> void:
	if roll_time > 0.0:
		return
	if Hazard.in_water(get_tree(), global_position):
		Fx.text(global_position + Vector2(0.0, -46.0), "Too deep to roll!", Color(0.7, 0.88, 1.0), 14)
		return
	var cost := float(s["dodge_cost"])
	if stamina < cost:
		Fx.text(global_position + Vector2(0.0, -46.0), "Too tired!", Color(1.0, 0.9, 0.5), 14)
		return
	if charge_id != "":
		_release_snipe()
	stamina -= cost
	Sfx.play("dodge", 0.08)
	roll_dir = move.normalized() if move.length() > 0.2 else facing
	roll_time = ROLL_TIME
	invuln = ROLL_TIME + 0.06 + float(s.get("roll_bonus", 0.0))
	if combat_timer > 0.0:
		Journal.note_roll()
	if HoodedFigure.active != null:
		HoodedFigure.active.on_player_roll(self, global_position + roll_dir * float(s["move_speed"]) * 2.7 * ROLL_TIME)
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
	potion_cd = 1.0
	Sfx.play("potion")
	if Game.boss_fight_active():
		Game.potion_in_boss_fight = true
	Monster.sense_potion(self)
	if combat_timer > 0.0:
		Journal.note_potion()
	if HoodedFigure.active != null:
		HoodedFigure.active.on_potion(self)
	# 10% of max HP, but never less than the old flat 70 (so early levels don't lose out).
	var pinfo: Dictionary = Data.item("red_potion")
	var boost := float(Game.derived().get("potion_heal", 1.0))
	heal(maxf(float(pinfo.get("heal", 70)), max_hp * float(pinfo.get("heal_pct", 0.0))) * boost)
	Fx.burst(global_position, Color(1.0, 0.45, 0.55), 26.0, 0.3)


func _on_hurt(_amount: float, _crit: bool) -> void:
	invuln = 0.55
	combat_timer = 5.0
	stealth = 0.0
	Fx.shake(6.0)


## The hooded figure's blow would knock you out: before the tower's top, he
## leaves you standing instead (see HoodedFigure.spare).
func die() -> void:
	var h := HoodedFigure.active
	if h != null and not h.is_dead and Fx.hitter == h and h.spare(self):
		return
	if film_no_death:
		# Only for recording videos (BannerSim.run_hooded_show).
		hp = 1.0
		Game.hp = 1.0
		invuln = 99999.0
		film_down = true
		return
	super()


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


## The floating-hands look (Settings.hero_style): gloves and boots float
## beside the body. Where the hands are this frame (set in _draw).
const GLOVE := Color(0.97, 0.94, 0.86)
var _hand_main := Vector2.ZERO
var _hand_off := Vector2.ZERO


## The sprite look (Settings.hero_style "sprites"): each class is drawn from
## its animation sheet. Each cell has the feet at SPRITE_ANCHOR; rows are idle,
## run, attack, down (hurt, roll, getting up, lying) and back (walking away).
## Brann, Sena and Kit use sheets laid out the same way.
const SPRITE_SHEETS := {
	"swordsman": "res://assets/sprites/hero_swordsman.png", "mage": "res://assets/sprites/hero_mage.png",
	"archer": "res://assets/sprites/hero_archer.png", "acolyte": "res://assets/sprites/hero_acolyte.png",
	"thief": "res://assets/sprites/hero_thief.png",
}
const COMPANION_SHEETS := {
	"brann": "res://assets/sprites/comp_brann.png", "sena": "res://assets/sprites/comp_sena.png",
	"kit": "res://assets/sprites/comp_kit.png",
}
const SPRITE_CELL := Vector2(160.0, 120.0)
const SPRITE_ANCHOR := Vector2(80.0, 116.0)
const SPRITE_ROWS := {"idle": [0, 3], "run": [1, 5], "attack": [2, 4], "down": [3, 4], "back": [4, 4]}
const SPRITE_SCALE := 0.45
## How far above the feet the curled-up roll frame's middle is (sheet pixels).
const SPRITE_ROLL_MID := 36.0
static var _sheets := {}
## The side the sprite faces (1 right, -1 left), kept through straight up or
## down moves and attacks.
var _sprite_side := 1.0


static func sprite_sheet(for_job: String) -> Texture2D:
	return _sheet_from(SPRITE_SHEETS, for_job)


static func companion_sheet(id: String) -> Texture2D:
	return _sheet_from(COMPANION_SHEETS, id)


static func _sheet_from(table: Dictionary, key: String) -> Texture2D:
	if not table.has(key):
		return null
	if not _sheets.has(key):
		_sheets[key] = load(str(table[key]))
	return _sheets[key] as Texture2D


## How many frames [param anim] has on a sheet.
static func sprite_frames(anim: String) -> int:
	return int((SPRITE_ROWS[anim] as Array)[1])


## Draws one frame of a sheet on [param ci], feet at [param at] (or, spun, the
## middle of the roll frame); [param face] < 0 mirrors it.
static func draw_sheet_frame(ci: CanvasItem, sheet: Texture2D, anim: String, frame: int, face: float, spin: float, tint: Color, at: Vector2) -> void:
	var row: Array = SPRITE_ROWS[anim]
	var region := Rect2(Vector2(float(clampi(frame, 0, int(row[1]) - 1)), float(row[0])) * SPRITE_CELL, SPRITE_CELL)
	var sx := SPRITE_SCALE if face >= 0.0 else -SPRITE_SCALE
	ci.draw_set_transform(at, spin, Vector2(sx, SPRITE_SCALE))
	var offset := -SPRITE_ANCHOR if spin == 0.0 else -SPRITE_ANCHOR + Vector2(0.0, SPRITE_ROLL_MID)
	ci.draw_texture_rect_region(sheet, Rect2(offset, SPRITE_CELL), region, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var floaty := Settings.hero_style == "floating"
	var sheet: Texture2D = Player.sprite_sheet(job) if Settings.hero_style == "sprites" else null
	DrawUtil.shadow(self, Vector2(0.0, 13.0 if not floaty else 19.0), 13.0)
	var outfit := _outfit()
	if is_dead and sheet != null:
		_draw_sprite(sheet, "down", 3, 1.0, 0.0)
		return
	if is_dead:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 6.0), 17.0, 8.0, outfit)
		DrawUtil.circle_outlined(self, Vector2(-16.0, 4.0), 8.0, SKIN)
		return
	var side := 1.0 if facing.x >= 0.0 else -1.0
	if perfect_crit > 0.0:
		# A sure crit is ready: a pale blue glow at your feet.
		var glow := 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.012)
		draw_arc(Vector2(0.0, 10.0), 19.0, 0.0, TAU, 32, Color(0.6, 0.9, 1.0, 0.8 * glow), 3.0, true)
	if roll_time > 0.0 and sheet != null:
		# Tumbling: curled up, spun round.
		_draw_sprite(sheet, "down", 1, side, (1.0 - roll_time / ROLL_TIME) * TAU * side)
		return
	if roll_time > 0.0:
		var spin := (1.0 - roll_time / ROLL_TIME) * TAU * side
		draw_set_transform(Vector2(0.0, -4.0), spin, Vector2.ONE)
		DrawUtil.circle_outlined(self, Vector2.ZERO, 12.0, outfit)
		DrawUtil.circle_outlined(self, Vector2(0.0, -7.0), 7.0, DrawUtil.tint(SKIN, flash))
		if floaty:
			# Hands and feet tumble round the ball.
			for k in 4:
				var a := TAU * float(k) / 4.0 + 0.4
				var col := GLOVE if k % 2 == 0 else BOOTS
				DrawUtil.circle_outlined(self, Vector2.from_angle(a) * 17.0, 3.6, col, DrawUtil.OUTLINE, 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var bob := 0.0
	if velocity.length() > 20.0:
		bob = absf(sin(walk_phase)) * 2.5
	var y := -bob
	if floaty:
		y -= 2.0
	var back_view := facing.y < -0.6 and absf(facing.x) < 0.5
	_place_hands(side, y, floaty)

	if whirl_time > 0.0:
		var wr := float(s.get("whirl_radius", 84.0))
		var wp := 1.0 - whirl_time / 0.35
		draw_arc(Vector2.ZERO, wr * (0.5 + 0.5 * wp), 0.0, TAU, 48, Color(0.7, 0.92, 1.0, 0.8 * (1.0 - wp)), 6.0, true)
	if nova_time > 0.0:
		var np := 1.0 - nova_time / 0.4
		draw_circle(Vector2.ZERO, 110.0 * np, Color(0.6, 0.88, 1.0, 0.25 * (1.0 - np)))
		draw_arc(Vector2.ZERO, 110.0 * np, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.9 * (1.0 - np)), 4.0, true)
	if charge_id != "":
		var cp := clampf(charge_time / 2.0, 0.0, 1.0)
		var tip := swing_dir * 34.0
		draw_arc(tip, 16.0 - 8.0 * cp, 0.0, TAU, 24, Color(1.0, 0.95, 0.5, 0.4 + 0.5 * cp), 2.0 + 2.0 * cp, true)
		draw_arc(Vector2(0.0, -30.0), 14.0, -PI * 0.5, -PI * 0.5 + TAU * cp, 24, Color(1.0, 0.9, 0.4, 0.9), 3.0, true)
	if cyclone_time > 0.0:
		var spin := float(Time.get_ticks_msec()) * 0.02
		for k in 3:
			var a0 := spin + TAU * float(k) / 3.0
			draw_arc(Vector2.ZERO, cyclone_radius * 0.8, a0, a0 + 1.2, 12, Color(0.7, 0.92, 1.0, 0.6), 4.0, true)
	if heal_time > 0.0:
		var hp_t := 1.0 - heal_time / 0.5
		draw_arc(Vector2(0.0, 6.0), 180.0 * hp_t, 0.0, TAU, 48, Color(1.0, 0.95, 0.6, 0.7 * (1.0 - hp_t)), 3.0, true)

	if sheet != null:
		_draw_sprite_pose(sheet, side, back_view)
		draw_status_effects()
		if Game.title != "":
			DrawUtil.label(self, Vector2(0.0, 30.0), Game.title, 11, Color(1.0, 0.85, 0.4))
		if guard_time > 0.0:
			draw_arc(Vector2(0.0, -14.0), 26.0, 0.0, TAU, 32, Color(0.6, 0.8, 1.0, 0.75), 3.0, true)
		if bless_time > 0.0:
			var glow2 := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
			draw_arc(Vector2(0.0, 8.0), 20.0, 0.0, TAU, 28, Color(1.0, 0.9, 0.5, 0.35 + 0.3 * glow2), 2.0, true)
		return
	if back_view:
		_draw_weapon(side, y)
		if floaty:
			_draw_gloves()

	var step := sin(walk_phase) * 3.0 if velocity.length() > 20.0 else 0.0
	# A garment hangs behind the body; shoes colour the boots.
	var garment := str(Game.equipment.get("garment", ""))
	if garment != "":
		var cape_col: Color = ItemIcon.tier_palette(int(Data.item(garment).get("tier", 2)))["cloth"]
		var sway := sin(walk_phase) * 1.2 if velocity.length() > 20.0 else 0.0
		var cape := PackedVector2Array([Vector2(-8.0, -7.0 + y), Vector2(8.0, -7.0 + y), Vector2(13.0 + sway, 12.0), Vector2(-13.0 + sway, 12.0)])
		draw_colored_polygon(cape, cape_col.darkened(0.1))
		cape.append(cape[0])
		draw_polyline(cape, DrawUtil.OUTLINE, 1.5, true)
	var boots := BOOTS
	var shoes := str(Game.equipment.get("shoes", ""))
	if shoes != "":
		var shoe_col: Color = ItemIcon.tier_palette(int(Data.item(shoes).get("tier", 2)))["cloth"]
		boots = shoe_col.darkened(0.15)
	if floaty:
		# Boots float under the body, a gap between; each lifts in turn.
		var lift_l := maxf(0.0, sin(walk_phase)) * 3.5 if velocity.length() > 20.0 else 0.0
		var lift_r := maxf(0.0, -sin(walk_phase)) * 3.5 if velocity.length() > 20.0 else 0.0
		DrawUtil.ellipse_outlined(self, Vector2(-7.5 + step * 0.5, 16.5 - lift_l), 5.0, 3.6, boots, DrawUtil.OUTLINE, 1.5)
		DrawUtil.ellipse_outlined(self, Vector2(7.5 - step * 0.5, 16.5 - lift_r), 5.0, 3.6, boots, DrawUtil.OUTLINE, 1.5)
	else:
		DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0 + step * 0.3), 4.0, 3.0, boots, DrawUtil.OUTLINE, 1.5)
		DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0 - step * 0.3), 4.0, 3.0, boots, DrawUtil.OUTLINE, 1.5)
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
		if floaty:
			_draw_gloves()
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


## Picks the sheet's frame for what you're doing: attacking, hurt, running
## (or walking away), or standing.
func _draw_sprite_pose(sheet: Texture2D, _side: float, back_view: bool) -> void:
	# Turn left or right only on a clear sideways move or aim, so going or
	# attacking straight up or down doesn't flick between the two.
	if absf(facing.x) > 0.3:
		_sprite_side = signf(facing.x)
	var anim := "idle"
	var frame := int(float(Time.get_ticks_msec()) * 0.004) % sprite_frames("idle")
	var face := _sprite_side
	var lift := 0.0
	if swing_time > 0.0 or charge_id != "" or cyclone_time > 0.0:
		var prog := clampf(1.0 - swing_time / maxf(0.01, swing_total), 0.0, 1.0)
		if charge_id != "":
			prog = 0.0
		var steep := absf(swing_dir.y) > absf(swing_dir.x) * 1.2
		if steep and swing_dir.y < 0.0:
			# Attacking upward: seen from behind, thrusting up.
			anim = "back"
			frame = 0
			lift = -sin(prog * PI) * 5.0
		else:
			anim = "attack"
			var n := sprite_frames("attack")
			frame = clampi(int(prog * float(n)), 0, n - 1)
			if steep:
				# Attacking downward: keep facing the same side, lean into it.
				lift = sin(prog * PI) * 3.0
			elif absf(swing_dir.x) > 0.1:
				face = signf(swing_dir.x)
				_sprite_side = face
	elif flash > 0.35:
		anim = "down"
		frame = 0
	elif velocity.length() > 20.0:
		if back_view:
			anim = "back"
		else:
			anim = "run"
		frame = int(fposmod(walk_phase, TAU) / TAU * float(sprite_frames(anim))) % sprite_frames(anim)
	elif back_view:
		anim = "back"
		frame = 0
	_draw_sprite(sheet, anim, frame, face, 0.0, lift)


## One frame of the sheet, feet on the ground (raised by [param lift]);
## [param face] < 0 mirrors it.
func _draw_sprite(sheet: Texture2D, anim: String, frame: int, face: float, spin: float, lift: float = 0.0) -> void:
	var tint := Color.WHITE.lerp(Color(1.0, 0.55, 0.55), clampf(flash, 0.0, 1.0))
	Player.draw_sheet_frame(self, sheet, anim, frame, face, spin, tint, Vector2(0.0, 14.0 + lift) if spin == 0.0 else Vector2(0.0, -6.0))


## Where the hands are: at your sides (classic), or floating out, bobbing,
## swinging as you walk and reaching out with each attack (floating).
func _place_hands(side: float, y: float, floaty: bool) -> void:
	_hand_main = Vector2(side * 10.0, 3.0 + y)
	_hand_off = Vector2(-side * 10.0, 3.0 + y)
	if not floaty:
		return
	var t := float(Time.get_ticks_msec()) * 0.001
	var walk := sin(walk_phase) * 2.5 if velocity.length() > 20.0 else 0.0
	_hand_main = Vector2(side * 16.0, 3.0 + y + sin(t * 3.0) * 1.4 + walk)
	_hand_off = Vector2(-side * 15.0, 4.0 + y + sin(t * 3.0 + 1.6) * 1.4 - walk)
	var aiming := swing_time > 0.0 or charge_id != ""
	if cyclone_time > 0.0:
		_hand_main = Vector2(0.0, -2.0) + Vector2.from_angle(float(Time.get_ticks_msec()) * 0.025) * 17.0
	elif aiming and (swing_kind == "slash" or swing_kind == "bash"):
		var p := 1.0 - swing_time / swing_total
		var ang := swing_dir.angle() - 1.1 + 2.2 * minf(1.0, p * 1.6)
		_hand_main = Vector2(0.0, -2.0) + Vector2.from_angle(ang) * 17.0
		_hand_off = Vector2(0.0, 2.0) - swing_dir * 9.0 + Vector2(-side * 8.0, 0.0)
	elif aiming and swing_kind == "whirl":
		_hand_main = Vector2(0.0, -2.0) + Vector2.from_angle((1.0 - swing_time / swing_total) * TAU * 2.0) * 17.0
	elif aiming:
		# Casting or shooting: the hand thrusts out; for a bow the other
		# hand draws the string back.
		_hand_main = Vector2(0.0, -2.0) + swing_dir * 18.0
		if str(jinfo.get("wtype", "")) == "bow":
			_hand_off = Vector2(0.0, -2.0) + swing_dir * 5.0
		else:
			_hand_off = Vector2(0.0, 3.0) - swing_dir * 8.0


func _draw_gloves() -> void:
	DrawUtil.circle_outlined(self, _hand_off, 3.6, DrawUtil.tint(GLOVE, flash), DrawUtil.OUTLINE, 1.5)
	DrawUtil.circle_outlined(self, _hand_main, 3.9, DrawUtil.tint(GLOVE, flash), DrawUtil.OUTLINE, 1.5)


func _draw_weapon(side: float, y: float) -> void:
	var hand := _hand_main
	var ang := Vector2(side * 0.5, 1.0).angle()
	var aiming := swing_time > 0.0 or charge_id != ""
	if cyclone_time > 0.0:
		ang = float(Time.get_ticks_msec()) * 0.025
	elif aiming and (swing_kind == "slash" or swing_kind == "bash"):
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
			var off_hand := _hand_off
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
