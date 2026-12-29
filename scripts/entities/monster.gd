class_name Monster
extends Entity
## Field monsters. Behaviours:
##   hopper  - hops toward you, then slams the ground around itself
##   shooter - aims a line (or a fan of 3), then fires; "mobile" ones keep their distance
##   charger - circles you, aims a line, then dashes through it
##   spore   - waddles up and puffs a poison cloud around itself
##   brute   - walks up and smashes a wide strip in front of it
##   caster  - keeps away and drops blasts on the spot where you stand

## Emitted for each smaller monster a splitting monster leaves behind.
signal split_spawned(bit)

var kind := "mochi"
var info := {}
var ai := "hopper"
var home := Vector2.ZERO
var atk := 5.0
var speed := 60.0
var xp_reward := 10
var aggressive := false
## Steps out of tower hazards (the Ashen Banner, the hooded figure). Normal
## monsters blunder into them: lure them in.
var avoids_hazards := false
var provoked := false
var body_color := Color.WHITE
var target = null
var state := "idle"
var state_time := 0.0
var wait_time := 1.0
var attack_cd := 1.0
var move_dir := Vector2.ZERO
var aim_dir := Vector2.RIGHT
var hop_t := 0.0
var anim := 0.0
var alert_time := 0.0
var dash_hit := false
var respawns := true
var drop_scale := 1.0
var xp_bonus := 1.0
var gold_scale := 1.0
var leash := 520.0
## Tactics (see Squad): waiting for an attack turn, already fled once,
## and a cooldown on calling friends for help.
var waiting := false
var fled := false
var help_cd := 0.0
## Brann's "Over here!": this monster sticks to him for a few seconds.
var taunt_by = null
var taunt_time := 0.0


## lvl = 0 keeps the monster at its normal (story) level.
## A higher level scales HP, attack, defense, XP and gold on the growth curve.
func setup(kind_id: String, pos: Vector2, lvl: int = 0) -> void:
	kind = kind_id
	info = Data.monster(kind_id)
	rare = bool(info.get("rare", false))
	if rare:
		stun_resist = maxf(stun_resist, 0.5)
	ai = str(info["ai"])
	display_name = str(info["name"])
	var base_lv := int(info.get("level", 1))
	level = base_lv if lvl <= 0 else lvl
	var hp_mult := CombatMath.monster_hp_scale(level) / CombatMath.monster_hp_scale(base_lv)
	var atk_mult := CombatMath.monster_atk_scale(level) / CombatMath.monster_atk_scale(base_lv)
	var def_mult := CombatMath.def_k(level) / CombatMath.def_k(base_lv)
	var xp_mult := CombatMath.xp_scale(level) / CombatMath.xp_scale(base_lv)
	gold_scale = pow(float(level) / float(base_lv), 0.8)
	max_hp = float(info["hp"]) * hp_mult
	hp = max_hp
	atk = float(info["atk"]) * atk_mult
	def_value = float(info["def"]) * def_mult
	speed = float(info["speed"])
	xp_reward = int(float(info["xp"]) * xp_mult)
	element = str(info["element"])
	race = str(info["race"])
	body_color = info["color"]
	aggressive = bool(info["aggressive"])
	position = pos
	home = pos
	attack_cd = randf_range(0.6, 1.6)
	wait_time = randf_range(0.5, 2.0)
	anim = randf() * TAU


## A tower biome's version of this monster: new name, colour and element
## (its moves, stats and drops stay the same).
var variant := {}
## A rare tower monster (5% of spawns): golden glow, crown, big rewards.
var rare := false
## Extra toughness from the tower floor (GameMap.tower_power); passed on to
## the halves of a monster that splits.
var power := 1.0
## Bosses go berserk below half HP (King Mochi, field bosses): attacks come
## faster, and Defense, move speed and damage all rise by BERSERK_BOOST.
const BERSERK_BOOST := 0.2
var berserk := false

## The tower's newer fighting styles (see the "styles" section).
const STYLE_HINTS := {
	"burrower": "Burrowers dig under you: when the red circle shows up, step out of it.",
	"shaman": "Shamans heal the monsters around them. Hit one while it chants to stop the heal.",
	"shield": "Shield-bearers block hits from the front. Roll behind them, or strike right after their bash.",
	"bomber": "Bombers blow up! Back off when the fuse is lit, and don't stand next to one when it falls.",
	"summoner": "Summoners call familiars. Take the summoner down and its familiars vanish.",
	"sniper": "Snipers aim a long red line first: step sideways before they fire.",
}
## Front hits on a raised shield do this much damage.
const SHIELD_BLOCK := 0.25
const SHAMAN_RANGE := 280.0
const SHAMAN_HEAL := 0.2
const MAX_FAMILIARS := 3
var buried := false
var _buried_layer := 0
var shield_dir := Vector2.RIGHT
var heal_cd := 3.0
var summon_cd := 2.0
var familiars: Array = []
var exploded := false
var _say_cd := 0.0


func apply_power(p: float) -> void:
	power = p
	max_hp *= p
	hp = max_hp
	atk *= p


func apply_variant(v: Dictionary) -> void:
	variant = v
	if v.has("name"):
		display_name = str(v["name"])
	if v.has("color"):
		body_color = v["color"]
	if v.has("element"):
		element = str(v["element"])


func _ready() -> void:
	# Mask 1 = walls and props, 8 = Frost Wall (only monsters bump into it).
	setup_body(float(info.get("size", 13.0)), 4, 1 | 8)
	add_to_group("enemies")
	steer_around = true


func _physics_process(delta: float) -> void:
	tick_common(delta)
	if is_dead:
		return
	# Walking, hopping and circling go round objects; dashes stay straight.
	steer_max = speed * 1.7
	help_cd = maxf(0.0, help_cd - delta)
	taunt_time = maxf(0.0, taunt_time - delta)
	_say_cd = maxf(0.0, _say_cd - delta)
	if not _awake():
		# Far off screen and not fighting: rest until the camera comes near.
		velocity = Vector2.ZERO
		return
	anim += delta
	if on_show:
		# Standing in a line-up (the sprite test video): alive, not fighting.
		velocity = Vector2.ZERO
		queue_redraw()
		return
	state_time += delta
	alert_time = maxf(0.0, alert_time - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	if stun > 0.0:
		velocity = Vector2.ZERO
		if buried:
			invuln = 0.2
		move_with_knockback(delta)
		_redraw_if_seen()
		return
	_pick_target()
	if state == "flee":
		_flee(delta)
		return
	match ai:
		"hopper":
			_ai_hopper(delta)
		"shooter":
			_ai_shooter(delta)
		"charger":
			_ai_charger(delta)
		"spore":
			_ai_spore(delta)
		"brute":
			_ai_brute(delta)
		"caster":
			_ai_caster(delta)
		"burrower":
			_ai_burrower(delta)
		"shaman":
			_ai_shaman(delta)
		"shield":
			_ai_shield(delta)
		"bomber":
			_ai_bomber(delta)
		"summoner":
			_ai_summoner(delta)
		"sniper":
			_ai_sniper(delta)
		_:
			_ai_custom(delta)
	# Waiting for a turn: as soon as someone's turn ends, come back in. (Before,
	# a waiting monster only asked again once you walked right up to it.)
	if waiting and attack_cd <= 0.0 and Fx.squad != null and Fx.squad.has_free_turn():
		waiting = false
	velocity += _separation()
	if avoids_hazards:
		velocity += Hazard.steer(get_tree(), global_position, radius) * maxf(speed, 120.0) * 1.3
	velocity *= move_mult()
	move_with_knockback(delta)
	_redraw_if_seen()


## Monsters that aren't chasing anyone and are well away from the camera
## skip their AI and movement entirely.
func _awake() -> bool:
	if target != null or provoked or aggressive:
		return true
	return Fx.near_view(global_position, 450.0)


## Redraws only when the camera can see this monster. Off screen, the last
## drawing just stays where it was and Godot doesn't render it.
func _redraw_if_seen() -> void:
	if Fx.near_view(global_position, 220.0):
		queue_redraw()


func _enter(new_state: String) -> void:
	state = new_state
	state_time = 0.0
	if (new_state == "recover" or new_state == "flee") and Fx.squad != null:
		Fx.squad.end_turn(self)


func _sight() -> float:
	if provoked:
		return 520.0
	if aggressive:
		return 230.0
	return 60.0


func taunt(by: Entity, seconds: float) -> void:
	taunt_by = by
	taunt_time = seconds
	provoked = true
	target = by
	alert_time = 0.5


## Everything this monster fights: you and your side, and the hooded figure
## when he's on the floor (he fights everyone, and everyone fights him).
func foes() -> Array:
	var list: Array = get_tree().get_nodes_in_group("player_side")
	if HoodedFigure.active != null and HoodedFigure.active != self and not HoodedFigure.active.is_dead:
		list.append(HoodedFigure.active)
	return list


func _pick_target() -> void:
	if taunt_time > 0.0 and taunt_by != null and is_instance_valid(taunt_by) and not taunt_by.is_dead:
		target = taunt_by
		return
	if target != null and (not is_instance_valid(target) or target.is_dead or target.stealth > 0.0):
		target = null
	var sight := _sight()
	var best = null
	var best_d := sight
	for n in foes():
		var e := n as Entity
		if e == null or e.is_dead or e.stealth > 0.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d and not provoked and RoomShape.wall_between(global_position, e.global_position):
			# Not through a wall in a shaped tower room (unless provoked).
			continue
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		if target == null:
			alert_time = 0.7
			_style_hint()
		target = best
	elif target != null and target.global_position.distance_to(global_position) > sight * 1.5:
		target = null
	if global_position.distance_to(home) > leash:
		target = null
		provoked = false
	if target == null:
		waiting = false


func _dist_to_target() -> float:
	if target == null:
		return 99999.0
	return target.global_position.distance_to(global_position)


func _on_hurt(_amount: float, _crit: bool) -> void:
	provoked = true
	_call_for_help()
	if _tactics() >= 1 and not fled and ai != "custom" and ai != "bomber" and not buried and speed > 0.0 and hp < max_hp * 0.3 and hp > 0.0:
		fled = true
		_enter("flee")


# ---------------------------------------------------------------- tactics

func _tactics() -> int:
	return Fx.squad.tactics if Fx.squad != null else 0


## Asks the squad for an attack turn lasting [param seconds]. Without one the
## monster keeps its distance and tries again shortly.
func _try_attack(seconds: float) -> bool:
	if target == null or attack_cd > 0.0:
		return false
	if _tactics() >= 2 and target is Player and (target as Player).roll_time > 0.0:
		# Wait out the dodge roll, then strike the moment it ends.
		attack_cd = 0.05
		alert_time = maxf(alert_time, 0.25)
		return false
	if Fx.squad != null and not Fx.squad.request_turn(self, seconds):
		waiting = true
		attack_cd = randf_range(0.25, 0.5)
		return false
	waiting = false
	return true


## Where a melee monster should stand: its own spot around the target
## (flanking, tactics 1+), or straight at the target in the Meadow.
func _engage_point() -> Vector2:
	var tp: Vector2 = target.global_position
	if _tactics() < 1 or Fx.squad == null:
		return tp
	var a := Fx.squad.spot_angle(self, tp)
	return tp + Vector2.from_angle(a) * (radius + float(target.radius) + 18.0)


## Circle the target just outside reach while waiting for a turn.
func _hold_off_velocity(spd: float) -> Vector2:
	var to: Vector2 = target.global_position - global_position
	var dist := to.length()
	var want := radius + float(target.radius) + 70.0
	var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
	var radial := to.normalized() * clampf((dist - want) * 2.0, -spd, spd)
	return radial + to.normalized().orthogonal() * spd * 0.55 * side


## Where to aim a shot or blast. From tactics 1, half of all shots (three in
## four from tactics 3) aim where you'll be if you keep running straight.
func _aim_point(windup: float, shot_speed: float) -> Vector2:
	var tp: Vector2 = target.global_position
	var t := _tactics()
	var chance := 0.75 if t >= 3 else (0.5 if t >= 1 else 0.0)
	if randf() < chance:
		var travel := windup
		if shot_speed > 0.0:
			travel += tp.distance_to(global_position) / shot_speed
		var v: Vector2 = target.velocity
		tp += (v * travel).limit_length(170.0)
	return tp


func _flee(delta: float) -> void:
	var away := (home - global_position).normalized()
	if target != null and is_instance_valid(target):
		away = (global_position - target.global_position).normalized()
	velocity = away * speed * 1.3 + _separation()
	move_with_knockback(delta)
	_redraw_if_seen()
	if state_time >= 1.8:
		_enter("idle")


## Pack monsters ("assist" in the data) bring nearby friends of the same kind.
func _call_for_help() -> void:
	if not bool(info.get("assist", false)) or help_cd > 0.0:
		return
	help_cd = 3.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m == null or m == self or m.is_dead or m.kind != kind or m.provoked:
			continue
		if m.global_position.distance_to(global_position) < 320.0:
			m.provoked = true
			m.alert_time = 0.7


## Called when the player uses a skill: "cast sensor" monsters nearby notice.
static func sense_cast(caster: Node2D) -> void:
	for n in caster.get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m == null or m.is_dead or not bool(m.info.get("cast_sensor", false)):
			continue
		if m.global_position.distance_to(caster.global_position) < 420.0 and not m.provoked:
			m.provoked = true
			m.alert_time = 0.7


## Called when the player drinks a potion: from tactics 3, monsters already
## fighting them get ready to strike at once.
static func sense_potion(drinker: Node2D) -> void:
	if Fx.squad == null or Fx.squad.tactics < 3:
		return
	for n in drinker.get_tree().get_nodes_in_group("rival"):
		var r := n as Rival
		if r != null and drinker is Entity:
			r.on_potion(drinker as Entity)
	for n in drinker.get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m == null or m.is_dead or m.target != drinker:
			continue
		if m.global_position.distance_to(drinker.global_position) < 320.0:
			m.attack_cd = 0.0
			m.alert_time = 0.5


## Every monster pushes away from the others each physics frame, so the list
## of monsters is looked up once per frame and shared.
static var _crowd: Array = []
static var _crowd_frame := -1


func _separation() -> Vector2:
	var frame := Engine.get_physics_frames()
	if frame != _crowd_frame:
		_crowd = get_tree().get_nodes_in_group("enemies")
		_crowd_frame = frame
	var push := Vector2.ZERO
	for n in _crowd:
		if n == self or not is_instance_valid(n):
			continue
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var d := global_position - e.global_position
		var min_d := radius + e.radius
		var l := d.length()
		if l > 0.01 and l < min_d:
			push += d / l * (min_d - l) * 6.0
	return push


# ---------------------------------------------------------------- behaviours

func _ai_hopper(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			if target != null and _dist_to_target() < 50.0 + radius and _try_attack(1.0):
				Fx.telegraph_circle(global_position, 40.0 + radius, 0.65, atk, element, "player_side", self)
				_enter("windup")
				return
			if state_time >= wait_time:
				if target != null and waiting:
					move_dir = _hold_off_velocity(1.0).normalized()
				elif target != null:
					move_dir = (_engage_point() - global_position).normalized()
				elif global_position.distance_to(home) > 150.0:
					move_dir = (home - global_position).normalized()
				else:
					move_dir = Vector2.from_angle(randf() * TAU)
				_enter("hop")
		"hop":
			var hop_len := 0.42
			hop_t = clampf(state_time / hop_len, 0.0, 1.0)
			var spd := speed * (1.7 if target != null else 0.9)
			velocity = move_dir * spd * sin(hop_t * PI) * 1.6
			if state_time >= hop_len:
				hop_t = 0.0
				_enter("idle")
				wait_time = randf_range(0.15, 0.4) if target != null else randf_range(1.0, 2.4)
		"windup":
			if state_time >= 0.65:
				Fx.shake(1.5)
				attack_cd = 1.9
				_enter("recover")
		"recover":
			if state_time >= 0.35:
				_enter("idle")
				wait_time = 0.2


func _shot_dirs() -> Array:
	var n := int(info.get("spread", 1))
	var out: Array = []
	for i in n:
		var off := (float(i) - float(n - 1) * 0.5) * 0.28
		out.append(aim_dir.rotated(off))
	return out


func _ai_shooter(_delta: float) -> void:
	velocity = Vector2.ZERO
	var mobile := bool(info.get("mobile", false))
	match state:
		"idle":
			if mobile and target != null:
				var to: Vector2 = target.global_position - global_position
				var want := (to.length() - 200.0)
				velocity = to.normalized() * clampf(want * 2.0, -speed, speed) + to.normalized().orthogonal() * speed * 0.3
			if target != null and _dist_to_target() < 330.0 and _try_attack(1.1):
				aim_dir = (_aim_point(0.7, 430.0) - global_position).normalized()
				for d in _shot_dirs():
					var t := Fx.telegraph_line(global_position, d, 330.0, 14.0, 0.7, 0.0, element, "player_side", self)
					t.deals_damage = false
				_enter("windup")
		"windup":
			if state_time >= 0.7:
				for d in _shot_dirs():
					var dir: Vector2 = d
					var p := Projectile.new()
					p.position = global_position + dir * radius
					p.vel = dir * 430.0
					p.life = 0.85
					p.damage = atk * 1.2
					p.element = element
					p.color = Color(1.0, 0.55, 0.25) if element == "fire" else Color(0.5, 0.85, 0.35)
					if element == "fire":
						p.style = "orb"
					Fx.add_entity(p)
				attack_cd = 2.3
				_enter("recover")
		"recover":
			if state_time >= 0.45:
				_enter("idle")


func _ai_charger(_delta: float) -> void:
	match state:
		"idle":
			if target == null:
				if state_time >= wait_time:
					move_dir = (home - global_position).normalized() if global_position.distance_to(home) > 120.0 else Vector2.from_angle(randf() * TAU)
					_enter("idle")
					wait_time = randf_range(1.0, 2.0)
				velocity = move_dir * speed * 0.45
				return
			var to: Vector2 = target.global_position - global_position
			var dist := to.length()
			var radial := to.normalized() * (dist - 120.0) * 2.0
			var orbit := to.normalized().orthogonal() * speed * 0.7
			velocity = (radial + orbit).limit_length(speed * 1.2)
			# Tactics 1+: circle round to your back before charging.
			var behind := true
			if _tactics() >= 1 and target is Player:
				var back: Vector2 = -(target as Player).facing
				var spot: Vector2 = target.global_position + back * 130.0
				velocity = ((spot - global_position).normalized() * speed * 1.2 + orbit * 0.4).limit_length(speed * 1.3)
				behind = (-to).normalized().dot(back) > 0.25 or state_time > 2.5
			if behind and dist < 260.0 and _try_attack(1.1):
				aim_dir = to.normalized()
				var t := Fx.telegraph_line(global_position, aim_dir, 240.0, 26.0, 0.55, 0.0, element, "player_side", self)
				t.deals_damage = false
				_enter("windup")
		"windup":
			velocity = -aim_dir * 20.0
			if state_time >= 0.55:
				dash_hit = false
				_enter("dash")
		"dash":
			velocity = aim_dir * 520.0
			if not dash_hit:
				for n in foes():
					var e := n as Entity
					if e == null or e.is_dead or e.invuln > 0.0:
						continue
					if e.global_position.distance_to(global_position) < radius + e.radius + 4.0:
						e.receive_hit(atk * 1.2, element, 0.0, aim_dir * 240.0)
						dash_hit = true
						break
			if state_time >= 0.42:
				attack_cd = 2.2
				_enter("recover")
		"recover":
			velocity = Vector2.ZERO
			if state_time >= 0.5:
				_enter("idle")


func _walk_to_target(spd: float) -> void:
	if target == null:
		if global_position.distance_to(home) > 60.0:
			velocity = (home - global_position).normalized() * spd * 0.6
		return
	if waiting:
		velocity = _hold_off_velocity(spd)
		return
	var to := _engage_point() - global_position
	if to.length() > 6.0:
		velocity = to.normalized() * spd


func _ai_spore(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			_walk_to_target(speed)
			if target != null and _dist_to_target() < 60.0 + radius and _try_attack(1.0):
				var t := Fx.telegraph_circle(global_position, 70.0, 0.8, atk, element, "player_side", self)
				t.poison_ticks = 4
				t.color = Color(0.7, 0.4, 0.9)
				_enter("windup")
		"windup":
			if state_time >= 0.8:
				Fx.burst(global_position, Color(0.75, 0.55, 0.95), 70.0, 0.5)
				attack_cd = 3.0
				_enter("recover")
		"recover":
			if state_time >= 0.5:
				_enter("idle")


func _ai_brute(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			_walk_to_target(speed)
			if target != null and _dist_to_target() < 70.0 + radius and _try_attack(1.0):
				aim_dir = (target.global_position - global_position).normalized()
				Fx.telegraph_line(global_position - aim_dir * 10.0, aim_dir, 120.0, 64.0, 0.75, atk * 1.6, element, "player_side", self)
				_enter("windup")
		"windup":
			if state_time >= 0.75:
				Fx.shake(2.5)
				attack_cd = 2.0
				_enter("recover")
		"recover":
			if state_time >= 0.5:
				_enter("idle")


func _ai_caster(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			if target != null:
				var to: Vector2 = target.global_position - global_position
				var want := to.length() - 220.0
				velocity = to.normalized() * clampf(want * 2.0, -speed, speed) + to.normalized().orthogonal() * speed * 0.4
				if to.length() < 340.0 and _try_attack(1.1):
					Fx.telegraph_circle(_aim_point(0.9, 0.0), 55.0, 0.9, atk * 1.3, element, "player_side", self)
					_enter("windup")
			else:
				_walk_to_target(speed)
		"windup":
			if state_time >= 0.9:
				attack_cd = 2.6
				_enter("recover")
		"recover":
			if state_time >= 0.4:
				_enter("idle")


func _ai_custom(_delta: float) -> void:
	velocity = Vector2.ZERO


# ---------------------------------------------------------------- styles
# The tower's newer fighting styles, given to some of its monsters (see
# Bestiary.SPECIES). Each has a tell and a way to beat it (STYLE_HINTS).

## The first time you meet a style, a hint says how to beat it.
func _style_hint() -> void:
	if not STYLE_HINTS.has(ai) or Game.styles_seen.has(ai):
		return
	Game.styles_seen[ai] = true
	Game.toast.emit(str(STYLE_HINTS[ai]), Color(1.0, 0.85, 0.45))


func _say(text: String, col: Color) -> void:
	if _say_cd > 0.0:
		return
	_say_cd = 0.5
	Fx.text(global_position + Vector2(0.0, -radius * 2.0 - 24.0), text, col, 14)


## Shield-bearers block hits from the front; a chanting shaman is interrupted.
func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	if not is_dead and invuln <= 0.0:
		if ai == "shield" and state != "recover":
			var from := Vector2.ZERO
			if knock.length() > 1.0:
				from = -knock.normalized()
			elif target != null and is_instance_valid(target):
				from = (target.global_position - global_position).normalized()
			if from.dot(shield_dir) > 0.4:
				raw *= SHIELD_BLOCK
				_say("Blocked!", Color(0.75, 0.85, 1.0))
				Fx.burst(global_position + shield_dir * (radius + 6.0), Color(0.85, 0.9, 1.0), 14.0, 0.2)
		elif ai == "shaman" and state == "channel":
			_say("Interrupted!", Color(1.0, 0.85, 0.45))
			heal_cd = 4.0
			_enter("recover")
	return super(raw, attack_element, crit_chance, knock, crit_mult)


## Burrower: digs in, tunnels under you (can't be hit), and bursts out of a
## red circle.
func _ai_burrower(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			_walk_to_target(speed * 0.8)
			if target != null and _dist_to_target() > 70.0 and _try_attack(2.6):
				_enter("dig")
		"dig":
			if state_time >= 0.35:
				buried = true
				invuln = 0.2
				_buried_layer = collision_layer
				collision_layer = 0
				Fx.burst(global_position, Color(0.55, 0.42, 0.3), 26.0, 0.3)
				_enter("under")
		"under":
			invuln = 0.2
			if target != null and is_instance_valid(target):
				var to: Vector2 = target.global_position - global_position
				if to.length() > 12.0:
					velocity = to.normalized() * speed * 2.0
			if state_time >= 1.4 or target == null or _dist_to_target() < 16.0:
				Fx.telegraph_circle(global_position, 62.0, 0.6, atk * 1.5, element, "player_side", self)
				_enter("rise")
		"rise":
			invuln = 0.2
			if state_time >= 0.6:
				_surface()
				attack_cd = 2.8
				_enter("recover")
		"recover":
			if buried:
				_surface()
			if state_time >= 1.2:
				_enter("idle")
		_:
			if buried:
				_surface()


func _surface() -> void:
	buried = false
	invuln = 0.0
	collision_layer = _buried_layer if _buried_layer != 0 else 4
	Fx.shake(2.0)
	Fx.burst(global_position, Color(0.55, 0.42, 0.3), 46.0, 0.35)


## Shaman: keeps back, chants to heal every hurt monster nearby, and throws
## small blasts in between. Hitting it mid-chant stops the heal.
func _ai_shaman(delta: float) -> void:
	velocity = Vector2.ZERO
	heal_cd -= delta
	match state:
		"idle":
			if target == null:
				_walk_to_target(speed)
				return
			_keep_distance(240.0, 0.4)
			if heal_cd <= 0.0 and _hurt_ally_near():
				heal_cd = 6.0
				_enter("channel")
				return
			if _dist_to_target() < 340.0 and _try_attack(1.0):
				Fx.telegraph_circle(_aim_point(0.9, 0.0), 50.0, 0.9, atk, element, "player_side", self)
				_enter("windup")
		"channel":
			if state_time >= 1.1:
				for n in get_tree().get_nodes_in_group("enemies"):
					var m := n as Monster
					if m == null or m.is_dead or m is Rival or m.global_position.distance_to(global_position) > SHAMAN_RANGE:
						continue
					var amount := m.max_hp * SHAMAN_HEAL * (0.5 if m == self else 1.0)
					amount = minf(amount, m.max_hp - m.hp)
					if amount >= 1.0:
						m.hp += amount
						Fx.text(m.global_position + Vector2(0.0, -m.radius * 2.0 - 14.0), "+%d" % int(amount), Color(0.5, 1.0, 0.55), 13)
						Fx.burst(m.global_position, Color(0.5, 1.0, 0.55), 22.0, 0.3)
				_enter("recover")
		"windup":
			if state_time >= 0.9:
				attack_cd = 2.8
				_enter("recover")
		"recover":
			if state_time >= 0.5:
				_enter("idle")


func _hurt_ally_near() -> bool:
	for n in get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m == null or m.is_dead or m is Rival:
			continue
		if m.hp < m.max_hp * 0.75 and m.global_position.distance_to(global_position) <= SHAMAN_RANGE:
			return true
	return false


## For ranged styles: hold about `want` px from the target, drifting sideways.
func _keep_distance(want: float, drift: float) -> void:
	var to: Vector2 = target.global_position - global_position
	var gap := to.length() - want
	velocity = to.normalized() * clampf(gap * 2.0, -speed * 1.1, speed) + to.normalized().orthogonal() * speed * drift


## Shield-bearer: turns its shield to face you (slowly, so you can get round
## it) and bashes. The shield is down for a moment after each bash.
func _ai_shield(delta: float) -> void:
	velocity = Vector2.ZERO
	if target != null and is_instance_valid(target) and state != "recover":
		var want: Vector2 = (target.global_position - global_position).normalized()
		shield_dir = shield_dir.rotated(clampf(shield_dir.angle_to(want), -2.2 * delta, 2.2 * delta))
	match state:
		"idle":
			_walk_to_target(speed * 0.85)
			if target != null and _dist_to_target() < 62.0 + radius and _try_attack(1.0):
				aim_dir = shield_dir
				Fx.telegraph_line(global_position - aim_dir * 8.0, aim_dir, 95.0, 56.0, 0.7, atk * 1.4, element, "player_side", self)
				_enter("windup")
		"windup":
			if state_time >= 0.7:
				Fx.shake(2.0)
				attack_cd = 2.2
				_enter("recover")
		"recover":
			if state_time >= 0.9:
				_enter("idle")


## Bomber: rushes in and lights its fuse (a big red circle), then blows up.
## Killed early, it still bursts (a smaller circle where it fell).
func _ai_bomber(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			if target == null:
				_walk_to_target(speed)
				return
			if waiting:
				velocity = _hold_off_velocity(speed)
			else:
				velocity = (target.global_position - global_position).normalized() * speed * 1.15
			if _dist_to_target() < 52.0 + radius and _try_attack(1.2):
				var t := Fx.telegraph_circle(global_position, 88.0, 0.9, atk * 2.2, element, "player_side", null)
				t.cancel_with_source = false
				_enter("fuse")
		"fuse":
			if state_time >= 0.9:
				exploded = true
				Fx.shake(4.0)
				Fx.burst(global_position, Color(1.0, 0.6, 0.25), 90.0, 0.45)
				hp = 0.0
				die()


## Summoner: keeps back and calls familiars (up to 3 at a time). They vanish
## when it falls.
func _ai_summoner(delta: float) -> void:
	velocity = Vector2.ZERO
	summon_cd -= delta
	familiars = familiars.filter(func(f): return is_instance_valid(f) and not (f as Monster).is_dead)
	match state:
		"idle":
			if target == null:
				_walk_to_target(speed)
				return
			_keep_distance(260.0, 0.35)
			if summon_cd <= 0.0 and familiars.size() < MAX_FAMILIARS:
				summon_cd = 7.0
				_enter("channel")
				return
			if _dist_to_target() < 340.0 and _try_attack(1.0):
				Fx.telegraph_circle(_aim_point(0.9, 0.0), 48.0, 0.9, atk * 0.9, element, "player_side", self)
				_enter("windup")
		"channel":
			if state_time >= 1.0:
				for i in mini(2, MAX_FAMILIARS - familiars.size()):
					_summon_familiar(i)
				_enter("recover")
		"windup":
			if state_time >= 0.9:
				attack_cd = 3.0
				_enter("recover")
		"recover":
			if state_time >= 0.5:
				_enter("idle")


func _summon_familiar(i: int) -> void:
	var f := Monster.new()
	var off := Vector2.from_angle(randf() * TAU + float(i) * PI) * (radius + 34.0)
	f.setup("mochi_bit", global_position + off, maxi(1, level - 2))
	if power != 1.0:
		f.apply_power(power)
	f.max_hp *= 0.6
	f.hp = f.max_hp
	f.apply_variant({"name": "Familiar", "color": body_color.lightened(0.25), "element": element})
	f.respawns = false
	f.provoked = true
	f.aggressive = true
	f.drop_scale = 0.15
	f.xp_bonus = 0.3
	f.set_meta("summoned", true)
	Fx.add_entity(f)
	Fx.burst(f.position, body_color.lightened(0.3), 26.0, 0.3)
	familiars.append(f)


## Sniper: keeps far away, shows a long red aiming line, then fires one fast,
## hard shot along it. Backs off when you get close.
func _ai_sniper(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"idle":
			if target == null:
				_walk_to_target(speed)
				return
			_keep_distance(360.0, 0.25)
			var d := _dist_to_target()
			if d < 520.0 and d > 120.0 and _try_attack(1.5):
				aim_dir = (_aim_point(1.1, 900.0) - global_position).normalized()
				var t := Fx.telegraph_line(global_position, aim_dir, 560.0, 8.0, 1.1, 0.0, element, "player_side", self)
				t.deals_damage = false
				t.color = Color(1.0, 0.15, 0.15)
				_enter("windup")
		"windup":
			if state_time >= 1.1:
				var p := Projectile.new()
				p.position = global_position + aim_dir * radius
				p.vel = aim_dir * 900.0
				p.life = 0.65
				p.radius = 6.0
				p.damage = atk * 2.0
				p.element = element
				p.color = Color(1.0, 0.35, 0.3)
				Fx.add_entity(p)
				attack_cd = 3.2
				_enter("recover")
		"recover":
			if state_time >= 0.6:
				_enter("idle")


## What the styles add to a monster's drawing.
func _draw_style() -> void:
	match ai:
		"shield":
			var a := shield_dir.angle()
			var down := state == "recover"
			var col := Color(0.78, 0.82, 0.9, 0.55 if down else 1.0)
			var r := radius + 7.0
			draw_arc(Vector2(0.0, -radius * 0.6), r, a - 0.85, a + 0.85, 14, Color(0.15, 0.15, 0.2, col.a), 8.0, true)
			draw_arc(Vector2(0.0, -radius * 0.6), r, a - 0.8, a + 0.8, 14, col, 5.0, true)
		"shaman":
			if state == "channel":
				var p := clampf(state_time / 1.1, 0.0, 1.0)
				draw_arc(Vector2(0.0, -radius * 0.6), radius + 10.0 + 8.0 * sin(anim * 10.0), 0.0, TAU, 28, Color(0.5, 1.0, 0.55, 0.8), 3.0, true)
				draw_arc(Vector2.ZERO, SHAMAN_RANGE * p, 0.0, TAU, 48, Color(0.5, 1.0, 0.55, 0.35 * (1.0 - p) + 0.1), 2.0, true)
		"summoner":
			if state == "channel":
				var spin := anim * 4.0
				for k in 3:
					draw_arc(Vector2(0.0, 6.0), radius + 14.0, spin + k * TAU / 3.0, spin + k * TAU / 3.0 + 1.2, 10, Color(0.75, 0.5, 1.0, 0.85), 3.0, true)
		"bomber":
			if state == "fuse":
				var blink := 0.5 + 0.5 * sin(state_time * 40.0)
				draw_circle(Vector2(0.0, -radius * 0.6), radius * 1.05, Hazard.warn_color(Color(1.0, 0.25, 0.15, 0.25 + 0.35 * blink)))
				Hazard.hatch_circle(self, Vector2(0.0, -radius * 0.6), radius * 1.05)
				draw_circle(Vector2(0.0, -radius * 2.0 - 4.0), 3.5, Color(1.0, 0.9, 0.4, blink))
		"sniper":
			if state == "windup":
				draw_circle(aim_dir * (radius + 4.0) + Vector2(0.0, -radius * 0.6), 4.0 if Settings.cb_warnings else 3.0, Hazard.warn_color(Color(1.0, 0.2, 0.2, 0.9)))


# ---------------------------------------------------------------- death

func _on_death() -> void:
	Sfx.play("pop", 0.12)
	if Fx.squad != null:
		Fx.squad.forget(self)
	Game.kills += 1
	Game.gain_xp(maxi(1, int(float(xp_reward) * drop_scale * xp_bonus)))
	var g: Array = info["gold"]
	var gold_amt := int(float(randi_range(int(g[0]), int(g[1]))) * drop_scale * gold_scale)
	if gold_amt > 0:
		LootDrop.spawn(global_position, "gold", "", gold_amt)
	for entry in info["loot"]:
		if randf() < float(entry[1]) * drop_scale:
			LootDrop.spawn(global_position, "item", str(entry[0]), 1)
	# A bomber that falls before its fuse runs out still bursts.
	if ai == "bomber" and not exploded and state != "fuse":
		var t := Fx.telegraph_circle(global_position, 60.0, 0.5, atk * 1.2, element, "player_side", null)
		t.cancel_with_source = false
	# A summoner's familiars go with it.
	for f in familiars:
		if is_instance_valid(f) and not (f as Monster).is_dead:
			Fx.burst((f as Monster).global_position, (f as Monster).body_color, 24.0, 0.3)
			(f as Monster).queue_free()
	var frag := str(info.get("fragment", kind))
	# Familiars give no fragments (or summoners would be endless farms).
	if not has_meta("summoned"):
		Game.add_fragment(frag)
		Fx.text(global_position + Vector2(0.0, -52.0), "+1 %s fragment" % str(Data.monster(frag).get("name", display_name)), Color(0.82, 0.72, 1.0), 13)
	var split := str(info.get("splits_into", ""))
	if split != "":
		for i in 2:
			var bit := Monster.new()
			bit.setup(split, global_position + Vector2(-14.0 + 28.0 * float(i), 0.0), maxi(1, level - 1))
			bit.respawns = false
			bit.provoked = true
			bit.xp_bonus = xp_bonus
			if power != 1.0:
				bit.apply_power(power)
			bit.knock_velocity = Vector2(-120.0 + 240.0 * float(i), -40.0)
			if not variant.is_empty():
				var v := variant.duplicate()
				v.erase("name")
				bit.apply_variant(v)
			split_spawned.emit(bit)
			Fx.add_entity(bit)
	if randf() < (0.25 if rare else 0.02):
		LootDrop.spawn(global_position, "card", str(info["card"]), 1)
	if rare:
		Game.rare_kills += 1
		Game.toast.emit("You defeated the rare %s!" % display_name, Color(1.0, 0.85, 0.35))
		Sfx.play("levelup", 0.0, -4.0)
		Game.check_achievements()
	# Life outside the tower: bounties count it, it may drop an ingredient,
	# and a field boss leaves its loot.
	Bounties.on_kill(self)
	Cooking.roll_drop(self)
	if has_meta("field_boss"):
		FieldBosses.on_boss_died(self, str(get_meta("field_boss")))
	Fx.burst(global_position, body_color, radius * 2.4, 0.4)
	queue_free()


# ---------------------------------------------------------------- drawing

## Defense, speed and damage up by BERSERK_BOOST (see `berserk`).
func go_berserk() -> void:
	if berserk:
		return
	berserk = true
	var k := 1.0 + BERSERK_BOOST
	def_value *= k
	speed *= k
	atk *= k
	Fx.text(global_position + Vector2(0.0, -radius * 2.0 - 40.0), "BERSERK!", Color(1.0, 0.35, 0.3), 22)
	Fx.shake(8.0)
	Fx.burst(global_position, Color(1.0, 0.4, 0.3), 110.0, 0.5)


## Dashes and rolls speed up with the boss when it's berserk.
func berserk_speed() -> float:
	return 1.0 + BERSERK_BOOST if berserk else 1.0


## A red, pulsing ring while berserk.
func draw_berserk_aura() -> void:
	if not berserk:
		return
	var pulse := 0.5 + 0.5 * sin(anim * 6.0)
	draw_arc(Vector2(0.0, -radius * 0.6), radius * (1.6 + 0.15 * pulse), 0.0, TAU, 40, Color(1.0, 0.3, 0.25, 0.35 + 0.3 * pulse), 3.0, true)


func _draw() -> void:
	if buried:
		# Just a moving mound of earth while it tunnels.
		var w := radius * 1.3 + sin(anim * 14.0) * 1.5
		DrawUtil.ellipse(self, Vector2(0.0, 6.0), w, radius * 0.55, Color(0.42, 0.32, 0.22))
		DrawUtil.ellipse(self, Vector2(-3.0, 3.0), w * 0.5, radius * 0.25, Color(0.55, 0.43, 0.3))
		return
	var c := DrawUtil.tint(body_color, flash)
	if berserk:
		c = DrawUtil.tint(body_color.lerp(Color(1.0, 0.4, 0.35), 0.35), flash)
	draw_berserk_aura()
	if not _draw_sprite_look():
		if info.has("parts"):
			MonsterLook.draw(self, c, info["parts"])
		else:
			_draw_by_kind(c)
	_draw_style()
	draw_status_effects()
	if alert_time > 0.0:
		DrawUtil.label(self, Vector2(0.0, -radius * 2.0 - 16.0), "!", 20, Color(1.0, 0.85, 0.3))
	draw_hp_bar(-radius * 2.0 - 8.0)
	if rare:
		DrawUtil.label(self, Vector2(0.0, -radius * 2.0 - 26.0), "★ " + display_name, 12, Color(1.0, 0.85, 0.35))
	if hp_bar_timer > 0.0:
		DrawUtil.label(self, Vector2(0.0, -radius * 2.0 - 12.0), "Lv %d" % level, 11, Color(0.9, 0.9, 1.0))


## The sprite look (Settings.hero_style "sprites"): the base monsters drawn
## from the sprite sheet (res://assets/sprites/monsters.png, cut from Jack's
## sheet), brought to life here: jellies squash and hop, flyers hover and
## flap, walkers waddle. King Mochi is a big mochi with a crown.
const SPRITE_REGIONS := {
	"mochi": [0, 0, 91, 69],
	"king_mochi": [95, 0, 91, 69],
	"fire_mochi": [190, 0, 88, 94],
	"twin_mochi": [282, 0, 87, 91],
	"mochi_bit": [373, 0, 68, 63],
	"thornling": [445, 0, 87, 98],
	"buzzbee": [536, 0, 86, 86],
	"hopkin": [626, 0, 77, 99],
	"shroomp": [707, 0, 87, 90],
	"pebblet": [798, 0, 97, 88],
	"cactling": [899, 0, 76, 108],
	"clackle": [0, 112, 104, 75],
	"wisp": [108, 112, 62, 115],
	"nightwing": [174, 112, 114, 83],
	"skelly_pup": [292, 112, 100, 92],
	"ember_imp": [396, 112, 94, 114],
}
const SPRITE_ANIM := {
	"mochi": "jelly", "fire_mochi": "jelly", "twin_mochi": "jelly", "mochi_bit": "jelly",
	"buzzbee": "flyer", "nightwing": "flyer", "wisp": "flyer", "hopkin": "hopper",
	# Hand-drawn tower species (see TowerSprites).
	"toad": "hopper", "eye": "flyer", "snail": "jelly",
}
## Which way a sprite looks on the sheet (1 right, -1 left); others face you.
const SPRITE_FACE := {"buzzbee": 1.0, "skelly_pup": 1.0, "hopkin": -1.0, "ember_imp": 1.0,
	"fox": 1.0, "boar": 1.0, "lizard": 1.0, "serpent": 1.0, "snail": 1.0}
static var _sprite_tex: Texture2D = null
var _face_x := 1.0
## In a line-up for the sprite test video: animates, but doesn't move or fight.
var on_show := false


func route_goal() -> Vector2:
	if target != null and is_instance_valid(target):
		return (target as Node2D).global_position
	return Vector2.INF


func _draw_sprite_look() -> bool:
	if Settings.hero_style != "sprites":
		return false
	if SPRITE_REGIONS.has(kind):
		if _sprite_tex == null:
			_sprite_tex = load("res://assets/sprites/monsters.png") as Texture2D
			if _sprite_tex == null:
				return false
		var reg: Array = SPRITE_REGIONS[kind]
		_draw_sprite_from(_sprite_tex, Rect2(float(reg[0]), float(reg[1]), float(reg[2]), float(reg[3])), kind)
		return true
	# The tower's own monsters: a base sprite recoloured (see TowerSprites).
	if TowerSprites.REGIONS.has(kind):
		var tt := TowerSprites.texture()
		if tt == null:
			return false
		_draw_sprite_from(tt, TowerSprites.region(kind), str(TowerSprites.BASE[kind]))
		return true
	return false


## Draws a monster picture with its feet on the ground, brought to life the
## way [param key] (a base monster) moves: squashing, hovering, hopping or
## waddling.
func _draw_sprite_from(tex: Texture2D, region: Rect2, key: String) -> void:
	# Big monsters use a full-size picture with sharp pixel edges; small ones
	# are smoothed.
	var big := radius > 30.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if big else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	var size := region.size
	var s := radius * 2.6 / maxf(size.x, size.y)
	if absf(velocity.x) > 10.0:
		_face_x = signf(velocity.x)
	var flip := float(SPRITE_FACE[key]) * _face_x if SPRITE_FACE.has(key) else 1.0
	if big:
		s = roundf(s * 2.0) / 2.0
	var lift := 0.0
	var sx := 1.0
	var sy := 1.0
	var rot := 0.0
	var moving := velocity.length() > 15.0
	match str(SPRITE_ANIM.get("mochi" if key == "king_mochi" else key, "walker")):
		"jelly":
			sx = 1.0 + sin(anim * 3.0) * 0.05
			sy = 1.0 - sin(anim * 3.0) * 0.05
			if state == "hop":
				lift = sin(hop_t * PI) * 10.0
				sx = 0.88
				sy = 1.14
			elif state == "windup":
				var p := clampf(state_time / 0.65, 0.0, 1.0)
				sx = 1.0 + 0.3 * p
				sy = 1.0 - 0.28 * p
			elif moving:
				var b := absf(sin(anim * 9.0))
				lift = b * 4.0
				sy = 1.0 + b * 0.08
				sx = 2.0 - sy
		"flyer":
			lift = 8.0 + sin(anim * 4.0) * 3.0
			sy = 1.0 + sin(anim * 22.0) * 0.06
		"hopper":
			if moving or state == "hop":
				lift = absf(sin(anim * 8.0)) * 7.0
			else:
				sy = 1.0 + sin(anim * 2.5) * 0.03
		_:
			sy = 1.0 + sin(anim * 2.5) * 0.03
			if moving:
				rot = sin(anim * 10.0) * 0.1
				lift = absf(sin(anim * 10.0)) * 1.5
	var ground := radius * 0.75
	DrawUtil.shadow(self, Vector2(0.0, ground), radius * maxf(0.5, 1.0 - lift * 0.02))
	var tint := Color.WHITE.lerp(Color(1.0, 0.55, 0.55), clampf(flash, 0.0, 1.0))
	if berserk:
		tint = tint.lerp(Color(1.0, 0.6, 0.55), 0.35)
	draw_set_transform(Vector2(0.0, ground - lift), rot, Vector2(s * sx * flip, s * sy))
	draw_texture_rect_region(tex, Rect2(Vector2(-size.x * 0.5, -size.y), size), region, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if kind == "king_mochi":
		var top := ground - lift - size.y * s * sy + radius * 0.25
		var cw := radius * 0.55
		var crown := PackedVector2Array([
			Vector2(-cw, top), Vector2(-cw, top - cw * 0.7), Vector2(-cw * 0.5, top - cw * 0.35),
			Vector2(0.0, top - cw * 0.9), Vector2(cw * 0.5, top - cw * 0.35), Vector2(cw, top - cw * 0.7), Vector2(cw, top)])
		draw_colored_polygon(crown, Color(1.0, 0.82, 0.25))
		crown.append(crown[0])
		draw_polyline(crown, DrawUtil.OUTLINE, 2.0, true)
	return


func _draw_by_kind(c: Color) -> void:
	match kind:
		"thornling":
			_draw_thornling(c)
		"buzzbee":
			_draw_bee(c)
		"hopkin":
			_draw_hopkin(c)
		"shroomp":
			_draw_shroomp(c)
		"pebblet":
			_draw_pebblet(c)
		"cactling":
			_draw_cactling(c)
		"clackle":
			_draw_clackle(c)
		"wisp":
			_draw_wisp(c)
		"nightwing":
			_draw_nightwing(c)
		"skelly_pup":
			_draw_skelly(c)
		"ember_imp":
			_draw_imp(c)
		_:
			_draw_mochi_default(c)


func _draw_mochi_default(c: Color) -> void:
	var lift := 0.0
	var sx := 1.0 + sin(anim * 3.0) * 0.04
	var sy := 1.0 - sin(anim * 3.0) * 0.04
	var angry := false
	if state == "hop":
		lift = sin(hop_t * PI) * 10.0
		sx = 0.9
		sy = 1.12
	elif state == "windup":
		var p := clampf(state_time / 0.65, 0.0, 1.0)
		sx = 1.0 + 0.3 * p
		sy = 1.0 - 0.28 * p
		angry = true
	elif state == "recover" and state_time < 0.15:
		lift = 8.0
		sx = 0.85
		sy = 1.2
	draw_mochi(radius, lift, sx, sy, 0.0, c, angry, false)
	if kind == "twin_mochi":
		var top := Vector2(radius * 0.55, -radius * 1.35 - lift)
		DrawUtil.ellipse_outlined(self, top, radius * 0.45, radius * 0.38, c.lightened(0.1), DrawUtil.OUTLINE, 1.5)
		DrawUtil.ellipse(self, top + Vector2(-radius * 0.15, 0.0), 1.2, 1.8, DrawUtil.OUTLINE)
		DrawUtil.ellipse(self, top + Vector2(radius * 0.15, 0.0), 1.2, 1.8, DrawUtil.OUTLINE)
	if kind == "fire_mochi":
		var f := sin(anim * 14.0) * 1.5
		var top := Vector2(0.0, -radius * 1.25 - lift)
		var flame := PackedVector2Array([
			top + Vector2(-5.0, 2.0), top + Vector2(0.0, -12.0 + f), top + Vector2(5.0, 2.0),
		])
		draw_colored_polygon(flame, Color(1.0, 0.75, 0.2))
		var inner := PackedVector2Array([
			top + Vector2(-2.5, 1.0), top + Vector2(0.0, -6.0 + f), top + Vector2(2.5, 1.0),
		])
		draw_colored_polygon(inner, Color(1.0, 0.95, 0.6))


## A mochi body: a soft dome with a face. Used by mochis and the King.
func draw_mochi(r: float, lift: float, sx: float, sy: float, rot: float, c: Color, angry: bool, crown: bool) -> void:
	DrawUtil.shadow(self, Vector2(0.0, r * 0.75), r * maxf(0.5, 1.0 - lift * 0.012))
	draw_set_transform(Vector2(0.0, -lift), rot, Vector2(sx, sy))
	var pts := PackedVector2Array()
	for i in 21:
		var a := PI + PI * float(i) / 20.0
		pts.append(Vector2(cos(a) * r * 1.15, sin(a) * r * 1.25 + r * 0.55))
	for i in range(1, 8):
		var a2 := PI * float(i) / 8.0
		pts.append(Vector2(cos(a2) * r * 1.15, r * 0.55 + sin(a2) * r * 0.25))
	draw_colored_polygon(pts, c)
	pts.append(pts[0])
	draw_polyline(pts, DrawUtil.OUTLINE, 2.0, true)
	DrawUtil.ellipse(self, Vector2(-r * 0.45, -r * 0.35), r * 0.22, r * 0.14, Color(1.0, 1.0, 1.0, 0.55))
	var eye_y := r * 0.05
	DrawUtil.ellipse(self, Vector2(-r * 0.35, eye_y), r * 0.11, r * 0.17, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(r * 0.35, eye_y), r * 0.11, r * 0.17, DrawUtil.OUTLINE)
	if angry:
		draw_line(Vector2(-r * 0.55, eye_y - r * 0.32), Vector2(-r * 0.15, eye_y - r * 0.2), DrawUtil.OUTLINE, maxf(1.5, r * 0.08))
		draw_line(Vector2(r * 0.55, eye_y - r * 0.32), Vector2(r * 0.15, eye_y - r * 0.2), DrawUtil.OUTLINE, maxf(1.5, r * 0.08))
	DrawUtil.ellipse(self, Vector2(-r * 0.62, r * 0.32), r * 0.16, r * 0.08, Color(1.0, 0.55, 0.65, 0.7))
	DrawUtil.ellipse(self, Vector2(r * 0.62, r * 0.32), r * 0.16, r * 0.08, Color(1.0, 0.55, 0.65, 0.7))
	draw_arc(Vector2(0.0, r * 0.3), r * 0.12, 0.2, PI - 0.2, 8, DrawUtil.OUTLINE, maxf(1.2, r * 0.06), true)
	if crown:
		var top := Vector2(0.0, -r * 0.7)
		var cw := r * 0.55
		var crown_pts := PackedVector2Array([
			top + Vector2(-cw, 0.0), top + Vector2(-cw, -cw * 0.9), top + Vector2(-cw * 0.5, -cw * 0.45),
			top + Vector2(0.0, -cw * 1.2), top + Vector2(cw * 0.5, -cw * 0.45), top + Vector2(cw, -cw * 0.9),
			top + Vector2(cw, 0.0),
		])
		draw_colored_polygon(crown_pts, Color(1.0, 0.82, 0.25))
		crown_pts.append(crown_pts[0])
		draw_polyline(crown_pts, Color(0.5, 0.36, 0.05), 2.5, true)
		draw_circle(top + Vector2(0.0, -cw * 0.4), cw * 0.16, Color(0.9, 0.25, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_thornling(c: Color) -> void:
	var sway := sin(anim * 2.0) * 0.08
	DrawUtil.shadow(self, Vector2(0.0, radius * 0.8), radius)
	for i in 3:
		var a := -PI * 0.5 + (float(i) - 1.0) * 1.1
		var leaf_c := Vector2.from_angle(a + PI) * radius * 0.2 + Vector2(cos(a + PI * 0.5) * radius * 1.0, radius * 0.6)
		DrawUtil.ellipse_outlined(self, leaf_c, radius * 0.6, radius * 0.28, c.darkened(0.25), DrawUtil.OUTLINE, 1.5)
	draw_set_transform(Vector2(0.0, -radius * 0.3), sway, Vector2.ONE)
	DrawUtil.ellipse_outlined(self, Vector2.ZERO, radius * 0.9, radius * 1.1, c)
	for i in 4:
		var a2 := -PI * 0.5 + (float(i) - 1.5) * 0.45
		var base := Vector2.from_angle(a2) * radius
		var thorn := PackedVector2Array([
			base + Vector2.from_angle(a2 + 1.4) * 3.0, base + Vector2.from_angle(a2) * 7.0,
			base + Vector2.from_angle(a2 - 1.4) * 3.0,
		])
		draw_colored_polygon(thorn, Color(0.95, 0.9, 0.7))
	var open := 0.15
	if state == "windup":
		open = 0.15 + 0.35 * clampf(state_time / 0.7, 0.0, 1.0)
	DrawUtil.ellipse(self, Vector2(0.0, radius * 0.25), radius * 0.4, radius * open + 1.0, Color(0.35, 0.1, 0.15))
	DrawUtil.ellipse(self, Vector2(-radius * 0.35, -radius * 0.25), radius * 0.1, radius * 0.16, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(radius * 0.35, -radius * 0.25), radius * 0.1, radius * 0.16, DrawUtil.OUTLINE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bee(c: Color) -> void:
	var lift := 12.0 + sin(anim * 6.0) * 3.0
	DrawUtil.shadow(self, Vector2(0.0, radius * 0.8), radius * 0.8)
	var side := 1.0 if (target == null or target.global_position.x >= global_position.x) else -1.0
	if state == "dash" or state == "windup":
		side = 1.0 if aim_dir.x >= 0.0 else -1.0
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2(side, 1.0))
	var flap := absf(sin(anim * 40.0))
	DrawUtil.ellipse_outlined(self, Vector2(-3.0, -radius * 0.9), radius * 0.45, radius * (0.25 + 0.4 * flap), Color(1.0, 1.0, 1.0, 0.7), DrawUtil.OUTLINE, 1.2)
	DrawUtil.ellipse_outlined(self, Vector2(4.0, -radius * 0.85), radius * 0.4, radius * (0.2 + 0.35 * flap), Color(1.0, 1.0, 1.0, 0.7), DrawUtil.OUTLINE, 1.2)
	DrawUtil.ellipse_outlined(self, Vector2.ZERO, radius * 1.15, radius * 0.85, c)
	draw_line(Vector2(-radius * 0.2, -radius * 0.78), Vector2(-radius * 0.2, radius * 0.78), DrawUtil.OUTLINE, 4.0)
	draw_line(Vector2(-radius * 0.65, -radius * 0.6), Vector2(-radius * 0.65, radius * 0.6), DrawUtil.OUTLINE, 4.0)
	var sting := PackedVector2Array([
		Vector2(-radius * 1.1, -3.0), Vector2(-radius * 1.6, 0.0), Vector2(-radius * 1.1, 3.0),
	])
	draw_colored_polygon(sting, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(radius * 0.55, -radius * 0.15), radius * 0.13, radius * 0.2, DrawUtil.OUTLINE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



# ---------------------------------------------------------------- new monster art

func _face_side() -> float:
	if target != null and is_instance_valid(target):
		return 1.0 if target.global_position.x >= global_position.x else -1.0
	return 1.0 if move_dir.x >= 0.0 else -1.0


func _walk_bob() -> float:
	if velocity.length() > 5.0:
		return absf(sin(anim * 9.0)) * 2.0
	return 0.0


func _draw_hopkin(c: Color) -> void:
	var r := radius
	var lift := 0.0
	if state == "hop":
		lift = sin(hop_t * PI) * 12.0
	var y := -lift
	var side := _face_side()
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r)
	DrawUtil.ellipse_outlined(self, Vector2(side * r * 0.2, -r * 1.75 + y), r * 0.3, r * 0.8, c, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(side * r * 0.75, -r * 1.65 + y), r * 0.3, r * 0.8, c, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse(self, Vector2(side * r * 0.2, -r * 1.7 + y), r * 0.13, r * 0.55, Color(1.0, 0.7, 0.78))
	DrawUtil.ellipse(self, Vector2(side * r * 0.75, -r * 1.6 + y), r * 0.13, r * 0.55, Color(1.0, 0.7, 0.78))
	DrawUtil.circle_outlined(self, Vector2(-side * r * 1.05, y), r * 0.3, Color.WHITE, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(0.0, y), r * 1.1, r * 0.85, c)
	var head := Vector2(side * r * 0.55, -r * 0.65 + y)
	DrawUtil.circle_outlined(self, head, r * 0.65, c)
	DrawUtil.ellipse(self, head + Vector2(side * r * 0.25, -r * 0.05), r * 0.1, r * 0.17, DrawUtil.OUTLINE)
	draw_circle(head + Vector2(side * r * 0.55, r * 0.12), r * 0.1, Color(1.0, 0.55, 0.65))


func _draw_shroomp(c: Color) -> void:
	var r := radius
	var bob := _walk_bob()
	var puff := 1.0
	if state == "windup":
		puff = 1.0 + 0.3 * clampf(state_time / 0.8, 0.0, 1.0)
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r)
	var stem := Rect2(-r * 0.55, -r * 0.6 - bob, r * 1.1, r * 1.3)
	draw_rect(stem, Color(0.98, 0.92, 0.8))
	draw_rect(stem, DrawUtil.OUTLINE, false, 2.0)
	DrawUtil.ellipse(self, Vector2(-r * 0.22, -r * 0.05 - bob), r * 0.09, r * 0.15, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(r * 0.22, -r * 0.05 - bob), r * 0.09, r * 0.15, DrawUtil.OUTLINE)
	var center := Vector2(0.0, -r * 0.55 - bob)
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * float(i) / 16.0
		cap.append(center + Vector2(cos(a) * r * 1.4 * puff, sin(a) * r * 1.05 * puff))
	draw_colored_polygon(cap, c)
	cap.append(cap[0])
	draw_polyline(cap, DrawUtil.OUTLINE, 2.0, true)
	draw_circle(center + Vector2(-r * 0.6, -r * 0.4) * puff, r * 0.2, Color(1.0, 0.97, 0.92))
	draw_circle(center + Vector2(r * 0.15, -r * 0.75) * puff, r * 0.24, Color(1.0, 0.97, 0.92))
	draw_circle(center + Vector2(r * 0.75, -r * 0.3) * puff, r * 0.16, Color(1.0, 0.97, 0.92))


func _draw_pebblet(c: Color) -> void:
	var r := radius
	var bob := _walk_bob()
	var side := _face_side()
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r * 1.15)
	var center := Vector2(0.0, -r * 0.55 - bob)
	var radii := [1.0, 0.86, 1.05, 0.9, 1.0, 0.88, 1.03, 0.92]
	var rock := PackedVector2Array()
	for i in radii.size():
		var a := TAU * float(i) / float(radii.size()) + 0.2
		rock.append(center + Vector2(cos(a), sin(a) * 0.9) * r * 1.1 * float(radii[i]))
	var arm_y := -r * 0.25
	var arm_x := side * r * 1.25
	if state == "windup":
		arm_y = -r * 1.4
		arm_x = side * r * 0.9
	DrawUtil.circle_outlined(self, Vector2(-side * r * 1.2, -r * 0.25 - bob), r * 0.42, c.darkened(0.1))
	draw_colored_polygon(rock, c)
	rock.append(rock[0])
	draw_polyline(rock, DrawUtil.OUTLINE, 2.0, true)
	DrawUtil.ellipse(self, center + Vector2(-r * 0.2, -r * 0.85), r * 0.5, r * 0.18, Color(0.45, 0.7, 0.4))
	draw_circle(center + Vector2(side * r * 0.15 - r * 0.25, -r * 0.1), r * 0.13, Color(1.0, 0.9, 0.4))
	draw_circle(center + Vector2(side * r * 0.15 + r * 0.25, -r * 0.1), r * 0.13, Color(1.0, 0.9, 0.4))
	DrawUtil.circle_outlined(self, Vector2(arm_x, arm_y - bob), r * 0.45, c.darkened(0.05))


func _draw_cactling(c: Color) -> void:
	var r := radius
	var sway := sin(anim * 2.0) * 0.06
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r * 0.9)
	draw_set_transform(Vector2.ZERO, sway, Vector2.ONE)
	DrawUtil.ellipse_outlined(self, Vector2(-r * 0.85, -r * 0.9), r * 0.25, r * 0.45, c.darkened(0.1))
	DrawUtil.ellipse_outlined(self, Vector2(r * 0.85, -r * 1.15), r * 0.25, r * 0.45, c.darkened(0.1))
	DrawUtil.ellipse_outlined(self, Vector2(0.0, -r * 0.8), r * 0.65, r * 1.15, c)
	for i in 6:
		var p := Vector2(-r * 0.4 + r * 0.8 * float(i % 2), -r * 1.5 + r * 0.45 * float(i / 2))
		draw_line(p, p + Vector2(-3.0 if i % 2 == 0 else 3.0, -2.0), Color(1.0, 0.98, 0.85), 1.5)
	var top := Vector2(0.0, -r * 1.95)
	for i in 5:
		draw_circle(top + Vector2.from_angle(TAU * float(i) / 5.0) * 3.0, 2.6, Color(1.0, 0.55, 0.75))
	draw_circle(top, 2.0, Color(1.0, 0.9, 0.35))
	DrawUtil.ellipse(self, Vector2(-r * 0.25, -r * 0.9), r * 0.09, r * 0.15, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(r * 0.25, -r * 0.9), r * 0.09, r * 0.15, DrawUtil.OUTLINE)
	var open := 0.05
	if state == "windup":
		open = 0.05 + 0.2 * clampf(state_time / 0.7, 0.0, 1.0)
	DrawUtil.ellipse(self, Vector2(0.0, -r * 0.55), r * 0.2, r * open + 1.0, Color(0.35, 0.12, 0.15))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_clackle(c: Color) -> void:
	var r := radius
	var side := _face_side()
	var bob := _walk_bob()
	DrawUtil.shadow(self, Vector2(0.0, r * 0.7), r * 1.3)
	for i in 3:
		var lx := -r * 0.6 + r * 0.6 * float(i)
		var wig := sin(anim * 14.0 + float(i)) * 2.0
		draw_line(Vector2(lx - r * 0.3, -r * 0.2 - bob), Vector2(lx - r * 0.75, r * 0.5 + wig), DrawUtil.OUTLINE, 2.0)
		draw_line(Vector2(lx + r * 0.3, -r * 0.2 - bob), Vector2(lx + r * 0.75, r * 0.5 - wig), DrawUtil.OUTLINE, 2.0)
	DrawUtil.ellipse_outlined(self, Vector2(0.0, -r * 0.4 - bob), r * 1.2, r * 0.72, c)
	var snap := 0.0
	if state == "windup" or state == "dash":
		snap = absf(sin(anim * 20.0)) * 0.5
	for sgn in [-1.0, 1.0]:
		var cp := Vector2(float(sgn) * r * 1.4, -r * 0.85 - bob)
		DrawUtil.circle_outlined(self, cp, r * 0.5, c.lightened(0.05))
		draw_line(cp, cp + Vector2(float(sgn) * r * 0.5, -r * (0.15 + snap)), DrawUtil.OUTLINE, 2.0)
	draw_line(Vector2(-r * 0.3, -r * 0.9 - bob), Vector2(-r * 0.35, -r * 1.45 - bob), DrawUtil.OUTLINE, 2.0)
	draw_line(Vector2(r * 0.3, -r * 0.9 - bob), Vector2(r * 0.35, -r * 1.45 - bob), DrawUtil.OUTLINE, 2.0)
	DrawUtil.circle_outlined(self, Vector2(-r * 0.35 + side * 1.5, -r * 1.55 - bob), r * 0.18, Color.WHITE, DrawUtil.OUTLINE, 1.5)
	DrawUtil.circle_outlined(self, Vector2(r * 0.35 + side * 1.5, -r * 1.55 - bob), r * 0.18, Color.WHITE, DrawUtil.OUTLINE, 1.5)


func _draw_wisp(c: Color) -> void:
	var r := radius
	var lift := 14.0 + sin(anim * 4.0) * 4.0
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r * 0.8)
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, r * 1.8, Color(c.r, c.g, c.b, 0.18))
	var body := PackedVector2Array()
	for i in 13:
		var a := PI * float(i) / 12.0
		body.append(Vector2(cos(a) * r, sin(a) * r))
	body.append(Vector2(sin(anim * 9.0) * 3.0, -r * 2.1))
	draw_colored_polygon(body, c)
	var inner := PackedVector2Array()
	for i in 13:
		var a2 := PI * float(i) / 12.0
		inner.append(Vector2(cos(a2) * r * 0.55, sin(a2) * r * 0.55 + r * 0.15))
	inner.append(Vector2(sin(anim * 11.0) * 2.0, -r * 1.1))
	draw_colored_polygon(inner, Color(0.92, 0.97, 1.0, 0.85))
	DrawUtil.ellipse(self, Vector2(-r * 0.3, r * 0.1), r * 0.1, r * 0.16, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, Vector2(r * 0.3, r * 0.1), r * 0.1, r * 0.16, DrawUtil.OUTLINE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_nightwing(c: Color) -> void:
	var r := radius
	var lift := 16.0 + sin(anim * 7.0) * 3.0
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r * 0.9)
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2.ONE)
	var f := sin(anim * 18.0) * r * 0.45
	for sgn in [-1.0, 1.0]:
		var sx: float = sgn
		# Two triangles, so the flapping tip can never fold the shape over itself.
		var a := Vector2(sx * r * 0.4, -r * 0.1)
		var tip := Vector2(sx * r * 2.2, -r * 0.9 - f)
		var low := Vector2(sx * r * 1.5, r * 0.4)
		var inner := Vector2(sx * r * 0.9, r * 0.45)
		var notch := Vector2(sx * r * 1.15, r * 0.15)
		draw_colored_polygon(PackedVector2Array([a, tip, low]), c.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([a, low, inner]), c.darkened(0.2))
		draw_polyline(PackedVector2Array([a, tip, low, notch, inner, a]), DrawUtil.OUTLINE, 1.5, true)
	DrawUtil.circle_outlined(self, Vector2.ZERO, r * 0.8, c)
	var ear_l := PackedVector2Array([Vector2(-r * 0.55, -r * 0.4), Vector2(-r * 0.35, -r * 1.05), Vector2(-r * 0.1, -r * 0.6)])
	var ear_r := PackedVector2Array([Vector2(r * 0.55, -r * 0.4), Vector2(r * 0.35, -r * 1.05), Vector2(r * 0.1, -r * 0.6)])
	draw_colored_polygon(ear_l, c)
	draw_colored_polygon(ear_r, c)
	draw_circle(Vector2(-r * 0.28, -r * 0.1), r * 0.13, Color(1.0, 0.3, 0.35))
	draw_circle(Vector2(r * 0.28, -r * 0.1), r * 0.13, Color(1.0, 0.3, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.2, r * 0.3), Vector2(-r * 0.12, r * 0.55), Vector2(-r * 0.04, r * 0.3)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(r * 0.04, r * 0.3), Vector2(r * 0.12, r * 0.55), Vector2(r * 0.2, r * 0.3)]), Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_skelly(c: Color) -> void:
	var r := radius
	var side := _face_side()
	var bob := _walk_bob()
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r * 1.2)
	for i in 4:
		var lx := -r * 0.8 + r * 0.53 * float(i)
		var step := sin(anim * 12.0 + float(i) * 1.6) * 2.5 if velocity.length() > 5.0 else 0.0
		draw_line(Vector2(lx, -r * 0.3 - bob), Vector2(lx + step, r * 0.6), DrawUtil.OUTLINE, 4.0)
		draw_line(Vector2(lx, -r * 0.3 - bob), Vector2(lx + step, r * 0.6), c, 2.0)
	draw_line(Vector2(-side * r * 1.0, -r * 0.5 - bob), Vector2(-side * r * 1.6, -r * 1.0 - bob), c, 3.0, true)
	DrawUtil.ellipse_outlined(self, Vector2(0.0, -r * 0.45 - bob), r * 1.0, r * 0.5, Color(c.r, c.g, c.b, 0.35))
	for i in 3:
		var rx := -r * 0.5 + r * 0.5 * float(i)
		draw_line(Vector2(rx, -r * 0.85 - bob), Vector2(rx, -r * 0.05 - bob), c, 2.5)
	var head := Vector2(side * r * 1.05, -r * 0.95 - bob)
	if state == "windup":
		head += Vector2(side * 3.0, -2.0)
	DrawUtil.ellipse_outlined(self, head, r * 0.6, r * 0.48, c)
	DrawUtil.ellipse_outlined(self, head + Vector2(side * r * 0.5, r * 0.15), r * 0.3, r * 0.22, c, DrawUtil.OUTLINE, 1.5)
	draw_circle(head + Vector2(side * r * 0.1 - r * 0.15, -r * 0.05), r * 0.13, Color(0.2, 0.15, 0.3))
	draw_circle(head + Vector2(side * r * 0.1 + r * 0.15, -r * 0.05), r * 0.13, Color(0.2, 0.15, 0.3))
	var ear := PackedVector2Array([head + Vector2(-side * r * 0.4, -r * 0.3), head + Vector2(-side * r * 0.55, -r * 0.85), head + Vector2(-side * r * 0.1, -r * 0.4)])
	draw_colored_polygon(ear, c)


func _draw_imp(c: Color) -> void:
	var r := radius
	var lift := 6.0 + sin(anim * 5.0) * 2.0
	var side := _face_side()
	DrawUtil.shadow(self, Vector2(0.0, r * 0.8), r * 0.9)
	draw_set_transform(Vector2(0.0, -lift), 0.0, Vector2.ONE)
	var f := sin(anim * 16.0) * r * 0.3
	for sgn in [-1.0, 1.0]:
		var sx: float = sgn
		var wing := PackedVector2Array([Vector2(sx * r * 0.6, -r * 0.3), Vector2(sx * r * 1.5, -r * 1.0 - f), Vector2(sx * r * 1.2, 0.0)])
		draw_colored_polygon(wing, c.darkened(0.35))
	draw_line(Vector2(-side * r * 0.7, r * 0.4), Vector2(-side * r * 1.4, r * 0.1), c.darkened(0.2), 2.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-side * r * 1.4, r * 0.1) + Vector2(0.0, -4.0), Vector2(-side * r * 1.4, r * 0.1) + Vector2(-side * 6.0, 0.0), Vector2(-side * r * 1.4, r * 0.1) + Vector2(0.0, 4.0)]), c.darkened(0.2))
	DrawUtil.circle_outlined(self, Vector2.ZERO, r, c)
	var horn_l := PackedVector2Array([Vector2(-r * 0.65, -r * 0.55), Vector2(-r * 0.8, -r * 1.35), Vector2(-r * 0.3, -r * 0.8)])
	var horn_r := PackedVector2Array([Vector2(r * 0.65, -r * 0.55), Vector2(r * 0.8, -r * 1.35), Vector2(r * 0.3, -r * 0.8)])
	draw_colored_polygon(horn_l, Color(1.0, 0.9, 0.6))
	draw_colored_polygon(horn_r, Color(1.0, 0.9, 0.6))
	draw_circle(Vector2(side * r * 0.15 - r * 0.3, -r * 0.15), r * 0.14, Color(1.0, 0.92, 0.3))
	draw_circle(Vector2(side * r * 0.15 + r * 0.3, -r * 0.15), r * 0.14, Color(1.0, 0.92, 0.3))
	draw_arc(Vector2(side * r * 0.15, r * 0.2), r * 0.35, 0.3, PI - 0.3, 10, DrawUtil.OUTLINE, 2.0, true)
	if state == "windup":
		var glow := clampf(state_time / 0.7, 0.0, 1.0)
		draw_circle(Vector2(side * r * 1.1, 0.0), r * 0.5 * glow, Color(1.0, 0.6, 0.2, 0.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
