class_name Rival
extends Monster
## The Ashen Banner: a rival adventuring party that guards every 10th floor of
## the Nether Tower instead of a single boss. The same people come back every
## 10 floors, stronger and smarter:
##   floor 10   Garrick (swordsman), Wren (mage), Ilse (priest)
##   floor 20+  Vey (assassin) joins
##   floor 30+  Dorran (paladin) joins
##   floor 50+  they use skill remodels (Cleave, Meteor, Sanctuary, Envenom, Rally)
##   floor 200  Marshal Corvin, their leader, fights with them at the top
## Their teamwork follows the tower's tactics tiers (see Squad):
##   1  everyone fights on their own; Ilse heals
##   2  Dorran guards Ilse
##   3  Garrick and Vey go for your weakest companion; Wren freezes you when you drink a potion
##   4  Dorran taunts your companions while Vey goes after your healer
## Every move has a tell: Ilse's heal winds up (hit her hard, stun or pin her to
## stop it), Dorran's shield only blocks from the front, Vey flashes before he dives.

const GUILD := "Ashen Banner"
const SKIN := Color(1.0, 0.86, 0.72)
const HAIR := Color(0.62, 0.6, 0.62)
const BOOTS := Color(0.22, 0.2, 0.22)
const CRIMSON := Color(0.78, 0.16, 0.2)
const HEAL_WIND := 1.4
## Their cooldowns run out 20% sooner than written (they tick 1.25x as fast).
## Wind-ups (the warnings) stay the same.
const CD_SPEED := 1.25
## They notice your area warnings (Meteor, Arrow Rain, Thunderstorm...) after
## this long and step out, unless they're busy attacking, casting or healing.
const REACT := 0.25
## They wear the planned gear for their floor (GearPlan); the team's base HP
## is trimmed so the extra toughness doesn't make fights drag.
const GEAR_HP_TRIM := 0.8
## Chance a Banner win drops a keepsake you don't own yet.
const KEEPSAKE_CHANCE := 0.3
## Share of the floor's boss HP, attack style and looks for each member.
const ROLES := {
	"swordsman": {"name": "Garrick", "title": "Swordsman", "hp": 0.22, "def": 1.0, "speed": 125.0, "color": Color(0.48, 0.46, 0.5)},
	"mage": {"name": "Wren", "title": "Mage", "hp": 0.18, "def": 0.7, "speed": 105.0, "color": Color(0.32, 0.26, 0.4)},
	"priest": {"name": "Ilse", "title": "Priest", "hp": 0.14, "def": 0.7, "speed": 110.0, "color": Color(0.9, 0.88, 0.84)},
	"assassin": {"name": "Vey", "title": "Assassin", "hp": 0.18, "def": 0.9, "speed": 150.0, "color": Color(0.24, 0.22, 0.26)},
	"paladin": {"name": "Dorran", "title": "Paladin", "hp": 0.28, "def": 1.5, "speed": 100.0, "color": Color(0.7, 0.72, 0.76)},
	"leader": {"name": "Marshal Corvin", "title": "Leader", "hp": 0.3, "def": 1.2, "speed": 115.0, "color": Color(0.3, 0.3, 0.34)},
}

## The sprite look: each member's animation sheet (rows idle 3, run 2,
## attack 4, knocked down 1; feet at BANNER_ANCHOR in each cell).
const BANNER_SHEETS := {
	"swordsman": "res://assets/sprites/banner_swordsman.png", "mage": "res://assets/sprites/banner_mage.png",
	"priest": "res://assets/sprites/banner_priest.png", "assassin": "res://assets/sprites/banner_assassin.png",
	"paladin": "res://assets/sprites/banner_paladin.png", "leader": "res://assets/sprites/banner_leader.png",
}
const BANNER_CELL := Vector2(180.0, 130.0)
const BANNER_ANCHOR := Vector2(90.0, 126.0)
const BANNER_ROWS := {"idle": [0, 3], "run": [1, 2], "attack": [2, 4], "down": [3, 1]}
const BANNER_SCALE := 0.45
static var _banner_sheets := {}

var role := "swordsman"
var rfloor := 10
var face := Vector2.DOWN
## The side the sprite faces (1 right, -1 left), kept through straight up or
## down moves.
var _sheet_side := 1.0
var walk_phase := 0.0
var swing_t := 0.0
var wind_len := 0.5
var wind_kind := ""
var combo := 0
var ability_cd := 3.0
var ability2_cd := 6.0
var remodeled := false
var stabs_left := 0
var dive_dir := Vector2.ZERO
var dive_hit := false
var heal_target: Rival = null
var heal_taken := 0.0
var cry_stage := 0
var _dodge_time := 0.0
var _dodge_dir := Vector2.ZERO
var _los_cd := 0.0
var _can_see := true
var _peek_side := 1.0
var _peek_time := 0.0
static var _last_scatter_ms := -100000
var potion_cd := 0.0
var _block_text_cd := 0.0
## Share of damage their armor (and Dorran's Charm) stops.
var gear_cut := 0.0
var crit_bonus := 0.0
## Counted for the boss-fight simulation (BannerSim).
static var heals_done := 0
## Hits a Thief evaded during Banner fights (for the simulator).
static var misses := 0
static var blocks := 0
static var dodges := 0
static var blind_time := 0.0
## Damage this member took and healing it got (for the simulation).
var taken := 0.0
var healed := 0.0


## Which members guard a floor (10, 20, ... 200).
static func team_for_floor(f: int) -> Array:
	var team: Array = ["swordsman", "mage", "priest"]
	if f >= 20:
		team.append("assassin")
	if f >= 30:
		team.append("paladin")
	if f >= GameMap.TOWER_TOP_FLOOR:
		team.append("leader")
	return team


static func share_total(team: Array) -> float:
	var t := 0.0
	for r in team:
		t += float(ROLES[str(r)]["hp"])
	return t


## The message shown when the Banner appears: new members come with a tip.
static func intro_text(f: int) -> String:
	if f >= GameMap.TOWER_TOP_FLOOR:
		return "Marshal Corvin leads the Ashen Banner himself. This is the last fight of the tower!"
	match f:
		10:
			return "The Ashen Banner blocks the way! Tip: hit Ilse hard, stun or pin her while she's healing."
		20:
			return "Vey the assassin joins the Ashen Banner. Tip: he flashes red just before he dives. Roll!"
		30:
			return "Dorran the paladin joins. Tip: his shield blocks hits from the front. Get around him."
		50:
			return "The Ashen Banner has learned skill remodels: watch for Meteor and Sanctuary."
	return "The Ashen Banner is back, stronger than before."


func setup_rival(role_id: String, pos: Vector2, lvl: int, floor_no: int, total_share: float) -> void:
	# Start from the tower boss's numbers at this level, then split them.
	setup("king_mochi", pos, lvl)
	avoids_hazards = true
	role = role_id
	rfloor = floor_no
	var rd: Dictionary = ROLES[role]
	info = info.duplicate()
	info["size"] = 18.0 if role == "leader" else 15.0
	info["assist"] = false
	info["cast_sensor"] = false
	kind = "rival_" + role
	ai = "custom"
	display_name = str(rd["name"])
	race = "human"
	element = "neutral"
	body_color = rd["color"]
	var share := float(rd["hp"]) / total_share
	max_hp *= (10.0 + float(floor_no) / 12.0) * share
	hp = max_hp
	# Five attackers share the pressure of one boss (sim/banner.py): about
	# King Mochi's damage per second, a little more once 4 can attack at once.
	atk *= (4.0 + float(floor_no) / 100.0) * (0.55 if floor_no >= 120 else 0.62)
	def_value *= float(rd["def"])
	speed = float(rd["speed"])
	xp_reward = maxi(1, int(float(xp_reward) * share))
	gold_scale *= share
	remodeled = floor_no >= 50
	respawns = false
	aggressive = true
	provoked = true
	leash = 999999.0
	stun_resist = 0.75 if role == "leader" else 0.5
	ability_cd = randf_range(2.0, 4.0)
	attack_cd = randf_range(0.8, 1.6)
	_wear_gear(floor_no)
	apply_power(GameMap.banner_power(floor_no))


## They're adventurers too: the gear you're expected to have on this floor
## (not the gear you actually wear), plus each member's own keepsake.
func _wear_gear(f: int) -> void:
	var slot := GearPlan.slot_bonus(f)
	max_hp *= (1.0 + slot) * GEAR_HP_TRIM
	atk *= (1.0 + slot) * (1.0 + GearPlan.mastery(f))
	gear_cut = slot
	speed *= 1.0 + slot
	match role:
		"swordsman":
			max_hp *= 1.10  # Garrick's Signet
		"mage":
			atk *= 1.12  # Wren's Prism
		"assassin":
			crit_bonus = 0.05  # Vey's Fang
		"paladin":
			gear_cut = 1.0 - (1.0 - gear_cut) * 0.92  # Dorran's Charm
		"leader":
			atk *= 1.10  # Corvin's Seal
	hp = max_hp


func _ready() -> void:
	super()
	add_to_group("rival")
	Game.rivals.append(self)


func _sight() -> float:
	return 5000.0


func _hit(mult: float) -> float:
	return atk * mult * out_mult()


# ---------------------------------------------------------------- targets

func _pick_target() -> void:
	if taunt_time > 0.0 and taunt_by != null and is_instance_valid(taunt_by) and not taunt_by.is_dead:
		target = taunt_by
		return
	var t := _tactics()
	var pick: Entity = null
	if (role == "assassin" or role == "swordsman" or role == "leader") and t >= 3:
		if role == "assassin" and t >= 4:
			pick = _companion_with_role("healer")
		if pick == null:
			pick = _weakest_companion()
	if pick == null:
		pick = _nearest_foe()
	target = pick


func _nearest_foe() -> Entity:
	var best: Entity = null
	var best_d := 99999.0
	for n in foes():
		var e := n as Entity
		if e == null or e.is_dead or e.stealth > 0.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _weakest_companion() -> Entity:
	var best: Entity = null
	var best_frac := 2.0
	for n in get_tree().get_nodes_in_group("companion"):
		var c := n as Entity
		if c == null or c.is_dead or c.stealth > 0.0:
			continue
		var frac := c.hp / maxf(1.0, c.max_hp)
		if frac < best_frac:
			best_frac = frac
			best = c
	return best


func _companion_with_role(r: String) -> Entity:
	for n in get_tree().get_nodes_in_group("companion"):
		var c := n as Companion
		if c != null and not c.is_dead and c.stealth <= 0.0 and c.role == r:
			return c
	return null


static func _alive_members(tree: SceneTree) -> Array:
	var out: Array = []
	for n in tree.get_nodes_in_group("rival"):
		var r := n as Rival
		if r != null and not r.is_dead:
			out.append(r)
	return out


func _member(r: String) -> Rival:
	for m in _alive_members(get_tree()):
		if (m as Rival).role == r:
			return m
	return null


# ---------------------------------------------------------------- being hit

## Dorran's shield: hits from the front (pushing him backwards) do a quarter.
func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	raw *= 1.0 - gear_cut
	if role == "paladin" and not is_dead and stun <= 0.0:
		var dir := knock.normalized()
		if dir == Vector2.ZERO:
			var p := get_tree().get_first_node_in_group("player") as Node2D
			if p != null:
				dir = (global_position - p.global_position).normalized()
		if dir.dot(face) < -0.5:
			blocks += 1
			raw *= 0.25
			knock *= 0.2
			if _block_text_cd <= 0.0:
				_block_text_cd = 0.8
				Fx.text(global_position + Vector2(0.0, -44.0), "Blocked!", Color(0.8, 0.85, 1.0), 14)
	elif role == "leader":
		knock *= 0.3
	var dealt := super(raw, attack_element, crit_chance, knock, crit_mult)
	taken += dealt
	if role == "priest" and state == "heal" and not is_dead:
		heal_taken += dealt
		if heal_taken >= max_hp * 0.08 or knock.length() >= 200.0:
			interrupt()
	return dealt


func apply_stun(seconds: float) -> void:
	super(seconds)
	if role == "priest" and state == "heal" and stun > 0.0:
		interrupt()


func apply_slow(seconds: float, mult: float) -> void:
	super(seconds, mult)
	if role == "priest" and state == "heal" and mult <= 0.0:
		interrupt()


func interrupt() -> void:
	heal_target = null
	ability_cd = 4.0
	_enter("recover")
	wait_time = 0.5
	Fx.text(global_position + Vector2(0.0, -50.0), "Interrupted!", Color(1.0, 0.85, 0.4), 16)
	Fx.burst(global_position, Color(1.0, 0.9, 0.5), 30.0, 0.3)
	Game.heals_interrupted += 1
	Game.check_achievements()


func _on_hurt(_amount: float, _crit: bool) -> void:
	provoked = true


## Tactics tier 3+: Wren answers a potion with a freezing circle.
func on_potion(drinker: Entity) -> void:
	if role != "mage" or is_dead or potion_cd > 0.0 or stun > 0.0:
		return
	potion_cd = 6.0
	var t := Fx.telegraph_circle(drinker.global_position, 80.0, 0.8, _hit(0.45), "water", "player_side", self)
	if t != null:
		t.color = Color(0.55, 0.85, 1.0)
		t.stun_secs = 0.8
	Fx.text(global_position + Vector2(0.0, -48.0), "Not so fast!", Color(0.7, 0.9, 1.0), 15)


# ---------------------------------------------------------------- behaviour

func _ai_custom(delta: float) -> void:
	velocity = Vector2.ZERO
	ability_cd = maxf(0.0, ability_cd - delta * CD_SPEED)
	ability2_cd = maxf(0.0, ability2_cd - delta * CD_SPEED)
	potion_cd = maxf(0.0, potion_cd - delta * CD_SPEED)
	# Monster already counts attack_cd down at normal speed; add the rest.
	attack_cd = maxf(0.0, attack_cd - delta * (CD_SPEED - 1.0))
	_block_text_cd = maxf(0.0, _block_text_cd - delta)
	swing_t = maxf(0.0, swing_t - delta)
	if target != null and state != "dive":
		var to: Vector2 = target.global_position - global_position
		if to.length() > 1.0:
			face = to.normalized()
	if _dodge_area(delta):
		walk_phase += delta * 10.0
		return
	match role:
		"swordsman", "leader":
			_ai_fighter()
		"mage":
			_ai_mage()
		"priest":
			_ai_priest()
		"assassin":
			_ai_assassin()
		"paladin":
			_ai_paladin()
	if velocity.length() > 20.0:
		walk_phase += delta * 10.0
	if role == "assassin":
		# Half-hidden while stalking; fully visible once he commits.
		self_modulate.a = 0.5 if state == "idle" and target != null else 1.0


## Step out of a player's area warning (not while committed to a move).
func _dodge_area(delta: float) -> bool:
	if _dodge_time > 0.0:
		_dodge_time -= delta
		velocity = _dodge_dir * speed * 1.3
		return true
	if state != "idle" and state != "recover" and state != "retreat":
		return false
	if Fx.ground_fx == null or not is_instance_valid(Fx.ground_fx):
		return false
	for n in Fx.ground_fx.get_children():
		var esc := Vector2.ZERO
		var tg := n as Telegraph
		if tg != null:
			if tg.target_group != "enemies" or not tg.deals_damage or tg.elapsed < REACT:
				continue
			if tg.duration - tg.elapsed < 0.05 or not tg.contains(global_position, radius * 0.6):
				continue
			if tg.shape == "circle":
				esc = (global_position - tg.global_position).normalized()
			else:
				var local := global_position - tg.global_position
				var perp := local - tg.dir * local.dot(tg.dir)
				esc = perp.normalized() if perp.length() > 1.0 else tg.dir.orthogonal()
		else:
			var zone := n as SkillZone
			if zone == null or zone.kind != "rain" or zone.target_group != "enemies" or zone.elapsed < REACT:
				continue
			if zone.global_position.distance_to(global_position) > zone.radius + radius * 0.6:
				continue
			esc = (global_position - zone.global_position).normalized()
		if esc == Vector2.ZERO:
			esc = Vector2.from_angle(randf() * TAU)
		_dodge_dir = esc
		_dodge_time = 0.35
		dodges += 1
		velocity = esc * speed * 1.3
		var now := Time.get_ticks_msec()
		if now - _last_scatter_ms > 6000:
			_last_scatter_ms = now
			Fx.text(global_position + Vector2(0.0, -50.0), "Scatter!", Color(1.0, 0.75, 0.55), 15)
		return true
	return false


## Can this member see the spot (no rock, tree or wall in between)?
func _sees(at: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -8.0), at, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _walk_toward(point: Vector2, spd: float) -> void:
	var to := point - global_position
	if to.length() > 10.0:
		velocity = to.normalized() * minf(spd, to.length() * 4.0)


## Melee approach: take a spot around the target, or circle while waiting.
func _close_in(spd: float) -> void:
	if target == null:
		return
	if waiting:
		velocity = _hold_off_velocity(spd)
	else:
		_walk_toward(_engage_point(), spd)


func _reach() -> float:
	if target == null:
		return 0.0
	return radius + float(target.radius) + 30.0


func _common_states() -> bool:
	match state:
		"windup":
			if state_time >= wind_len:
				if wind_kind == "lunge":
					knock_velocity += face * 520.0
				swing_t = 0.25
				_enter("recover")
				wait_time = 0.45
			return true
		"cast":
			if state_time >= wind_len:
				_finish_cast()
				_enter("recover")
				wait_time = 0.35
			return true
		"recover":
			if state_time >= wait_time:
				_enter("idle")
			return true
	return false


func _ai_fighter() -> void:
	if _common_states() or target == null:
		return
	if role == "leader":
		_leader_extras()
		if state != "idle":
			return
	_close_in(speed)
	if _dist_to_target() < _reach() + 18.0 and _try_attack(1.2):
		combo += 1
		if combo % 3 == 0:
			wind_kind = "lunge"
			wind_len = 0.6
			var t := Fx.telegraph_line(global_position, face, 150.0, 40.0, wind_len, _hit(0.8), "neutral", "player_side", self)
			t.knock = 300.0
		else:
			wind_kind = "slash"
			wind_len = 0.45
			var r := 72.0 if remodeled else 50.0
			Fx.telegraph_circle(global_position + face * 34.0, r, wind_len, _hit(0.55), "neutral", "player_side", self)
		attack_cd = 1.4
		_enter("windup")


## Marshal Corvin: a long shockwave every 9 s and a war cry at 2/3 and 1/3 HP.
func _leader_extras() -> void:
	var stage := 0
	if hp < max_hp * 0.33:
		stage = 2
	elif hp < max_hp * 0.66:
		stage = 1
	if stage > cry_stage:
		cry_stage = stage
		for m in _alive_members(get_tree()):
			var r := m as Rival
			r.buff_time = 8.0
			r.buff_dmg = 0.2
			Fx.burst(r.global_position, CRIMSON, 40.0, 0.4)
		Fx.text(global_position + Vector2(0.0, -70.0), "Banner, rally!", Color(1.0, 0.5, 0.45), 20)
		Fx.shake(6.0)
	if ability_cd <= 0.0 and _dist_to_target() < 420.0 and _try_attack(1.2):
		ability_cd = 9.0
		wind_kind = "lunge"
		wind_len = 0.8
		var t := Fx.telegraph_line(global_position, face, 380.0, 46.0, wind_len, _hit(0.9), "neutral", "player_side", self)
		t.knock = 360.0
		t.color = Color(1.0, 0.35, 0.3)
		_enter("windup")


func _ai_mage() -> void:
	if _common_states() or target == null:
		return
	var dist := _dist_to_target()
	var to: Vector2 = target.global_position - global_position
	_los_cd -= get_physics_process_delta_time()
	if _los_cd <= 0.0:
		_los_cd = 0.2
		_can_see = _sees(target.global_position)
		if not _can_see:
			# Someone else in sight? Wren takes what she can get.
			for n in foes():
				var e := n as Entity
				if e != null and not e.is_dead and e.stealth <= 0.0 and e.global_position.distance_to(global_position) < 460.0 and _sees(e.global_position):
					target = e
					_can_see = true
					return
	if not _can_see:
		# Hidden behind cover: walk around it to get a clear shot.
		blind_time += get_physics_process_delta_time()
		_peek_time -= get_physics_process_delta_time()
		if _peek_time <= 0.0:
			_peek_time = 2.0
			_peek_side = -_peek_side
			Fx.text(global_position + Vector2(0.0, -48.0), "Where did you go?", Color(0.8, 0.75, 1.0), 13)
		velocity = (to.normalized().orthogonal() * _peek_side + to.normalized() * 0.4).normalized() * speed
		return
	if dist < 220.0:
		velocity = -to.normalized() * speed
	elif dist > 340.0:
		velocity = to.normalized() * speed
	else:
		var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
		velocity = to.normalized().orthogonal() * speed * 0.35 * side
	if ability_cd <= 0.0 and dist < 440.0 and _try_attack(1.4):
		combo += 1
		var spot := _aim_point(1.0, 0.0)
		ability_cd = 7.0
		if remodeled and combo % 2 == 0:
			var m := Fx.telegraph_circle(spot, 110.0, 1.3, _hit(0.9), "fire", "player_side", self)
			m.color = Color(1.0, 0.5, 0.2)
			m.label = "METEOR"
		else:
			var f := Fx.telegraph_circle(spot, 80.0, 1.0, _hit(0.45), "water", "player_side", self)
			f.color = Color(0.55, 0.85, 1.0)
			f.stun_secs = 0.8
		wind_kind = "spell"
		wind_len = 0.5
		_enter("cast")
	elif attack_cd <= 0.0 and dist < 460.0 and _try_attack(0.8):
		attack_cd = 2.4
		wind_kind = "bolt"
		wind_len = 0.35
		_enter("cast")


func _ai_priest() -> void:
	if state == "heal":
		if heal_target == null or not is_instance_valid(heal_target) or heal_target.is_dead:
			_enter("recover")
			wait_time = 0.3
			return
		if state_time >= HEAL_WIND:
			_finish_heal()
		return
	if _common_states() or target == null:
		return
	# Stay behind the team: on the far side of Dorran (or the group) from you.
	var anchor := global_position
	var pal := _member("paladin")
	if pal != null:
		anchor = pal.global_position
	else:
		var others := _alive_members(get_tree())
		if others.size() > 1:
			var sum := Vector2.ZERO
			for m in others:
				sum += (m as Node2D).global_position
			anchor = sum / float(others.size())
	var away: Vector2 = (anchor - target.global_position).normalized()
	var spot := anchor + away * 110.0
	if target.global_position.distance_to(spot) < 230.0:
		spot = target.global_position + away * 230.0
	_walk_toward(spot, speed)
	if ability_cd <= 0.0:
		var hurt := _most_hurt()
		if hurt != null:
			heal_target = hurt
			heal_taken = 0.0
			ability_cd = 9.0 if _tactics() <= 1 else 7.0
			Fx.text(global_position + Vector2(0.0, -50.0), "Healing light...", Color(1.0, 0.92, 0.55), 15)
			_enter("heal")
			return
	if attack_cd <= 0.0 and _dist_to_target() < 420.0 and _try_attack(0.6):
		attack_cd = 3.0
		wind_kind = "holy"
		wind_len = 0.3
		_enter("cast")


func _most_hurt() -> Rival:
	var best: Rival = null
	var best_frac := 0.8
	for m in _alive_members(get_tree()):
		var r := m as Rival
		var frac := r.hp / maxf(1.0, r.max_hp)
		if frac < best_frac:
			best_frac = frac
			best = r
	return best


func _finish_heal() -> void:
	if remodeled:
		# Sanctuary: a smaller heal for everyone nearby.
		for m in _alive_members(get_tree()):
			var r := m as Rival
			if r.global_position.distance_to(global_position) < 220.0 or r == heal_target:
				r.healed += minf(r.max_hp * 0.09, r.max_hp - r.hp)
				r.heal(r.max_hp * 0.09)
				Fx.burst(r.global_position, Color(1.0, 0.95, 0.6), 30.0, 0.4)
	elif heal_target != null:
		heal_target.healed += minf(heal_target.max_hp * 0.15, heal_target.max_hp - heal_target.hp)
		heal_target.heal(heal_target.max_hp * 0.15)
		Fx.burst(heal_target.global_position, Color(1.0, 0.95, 0.6), 34.0, 0.4)
	Sfx.play("heal", 0.05, -4.0)
	heals_done += 1
	heal_target = null
	_enter("recover")
	wait_time = 0.4


func _ai_assassin() -> void:
	match state:
		"flash":
			if state_time >= 0.55:
				if target != null:
					dive_dir = (target.global_position - global_position).normalized()
				else:
					dive_dir = face
				dive_hit = false
				_enter("dive")
			return
		"dive":
			velocity = dive_dir * 620.0
			if not dive_hit:
				for n in foes():
					var e := n as Entity
					if e == null or e.is_dead or e.invuln > 0.0:
						continue
					if e.global_position.distance_to(global_position) < radius + e.radius + 4.0:
						e.receive_hit(_hit(0.7), "neutral", crit_bonus, dive_dir * 260.0)
						if remodeled:
							e.apply_poison(_hit(0.06), 5)
						dive_hit = true
						break
			if dive_hit or state_time >= 0.4:
				stabs_left = 2
				_enter("stab")
			return
		"stab":
			if state_time >= 0.32 and stabs_left > 0:
				stabs_left -= 1
				state_time = 0.0
				swing_t = 0.2
				Fx.telegraph_circle(global_position + face * 26.0, 38.0, 0.3, _hit(0.35), "neutral", "player_side", self)
			elif stabs_left <= 0 and state_time >= 0.35:
				attack_cd = 3.5
				_enter("retreat")
			return
		"retreat":
			if target != null:
				velocity = (global_position - target.global_position).normalized() * speed * 1.2
			if state_time >= 0.8:
				_enter("idle")
			return
	if _common_states() or target == null:
		return
	# Stalk: circle the target out of reach, then strike.
	var to: Vector2 = target.global_position - global_position
	var dist := to.length()
	var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
	velocity = to.normalized() * clampf((dist - 190.0) * 2.0, -speed, speed) + to.normalized().orthogonal() * speed * 0.6 * side
	if attack_cd <= 0.0 and dist < 320.0 and _try_attack(2.0):
		Fx.text(global_position + Vector2(0.0, -48.0), "!", Color(1.0, 0.3, 0.3), 26)
		combo += 1
		_enter("flash")


func _ai_paladin() -> void:
	if _common_states() or target == null:
		return
	var t := _tactics()
	var priest := _member("priest")
	if t >= 2 and priest != null:
		var guard_spot: Vector2 = priest.global_position + (target.global_position - priest.global_position).normalized() * 90.0
		_walk_toward(guard_spot, speed)
	else:
		_close_in(speed)
	if t >= 4 and ability2_cd <= 0.0:
		var pulled := 0
		for n in get_tree().get_nodes_in_group("companion"):
			var c := n as Companion
			if c != null and not c.is_dead and c.global_position.distance_to(global_position) < 320.0:
				c.force_target(self, 4.0)
				pulled += 1
		if pulled > 0:
			ability2_cd = 12.0
			Fx.text(global_position + Vector2(0.0, -50.0), "Face me!", Color(1.0, 0.75, 0.5), 17)
			Fx.burst(global_position, Color(1.0, 0.75, 0.5), 70.0, 0.35)
	if remodeled and ability_cd <= 0.0:
		ability_cd = 15.0
		var zone := SkillZone.new()
		zone.kind = "rally"
		zone.radius = 170.0
		zone.duration = 4.0
		zone.tick = 0.5
		zone.amount = 0.3
		zone.target_group = "rival"
		zone.position = global_position
		Fx.add_ground(zone)
		Fx.text(global_position + Vector2(0.0, -50.0), "Hold the line!", Color(1.0, 0.85, 0.45), 16)
	if _dist_to_target() < _reach() + 16.0 and _try_attack(1.0):
		wind_kind = "bash"
		wind_len = 0.55
		var b := Fx.telegraph_circle(global_position + face * 30.0, 48.0, wind_len, _hit(0.5), "neutral", "player_side", self)
		b.knock = 300.0
		attack_cd = 2.2
		_enter("windup")


func _finish_cast() -> void:
	if target == null or not is_instance_valid(target):
		return
	match wind_kind:
		"bolt":
			_shoot_at(_aim_point(0.0, 380.0), 380.0, _hit(0.45), "fire", Color(1.0, 0.55, 0.25), 8.0)
		"holy":
			_shoot_at(target.global_position, 360.0, _hit(0.25), "holy", Color(1.0, 0.95, 0.6), 6.0)


func _shoot_at(at: Vector2, spd: float, dmg: float, el: String, col: Color, size: float) -> void:
	var dir := (at - global_position).normalized()
	var p := Projectile.new()
	p.position = global_position + dir * 18.0 + Vector2(0.0, -8.0)
	p.vel = dir * spd
	p.blocked_by_walls = role == "mage"
	p.life = 1.6
	p.radius = size
	p.damage = dmg
	p.element = el
	p.color = col
	p.style = "orb"
	Fx.add_entity(p)
	swing_t = 0.2


# ---------------------------------------------------------------- defeat

func _on_death() -> void:
	Sfx.play("pop", 0.05)
	if Fx.squad != null:
		Fx.squad.forget(self)
	Game.kills += 1
	Game.gain_xp(maxi(1, int(float(xp_reward) * xp_bonus)))
	for i in 2:
		LootDrop.spawn(global_position, "gold", "", maxi(1, int(80.0 * gold_scale)))
	Fx.text(global_position + Vector2(0.0, -50.0), "%s is down!" % display_name, Color(1.0, 0.7, 0.6), 16)
	Fx.burst(global_position, CRIMSON, 50.0, 0.5)
	# Knocked out, not killed: they lie there until you leave the floor.
	remove_from_group("enemies")
	remove_from_group("rival")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	self_modulate.a = 1.0
	if _alive_members(get_tree()).is_empty():
		_team_defeated()
	queue_redraw()


func _team_defeated() -> void:
	Game.rival_wins += 1
	if not Game.potion_in_boss_fight:
		Game.unlock("brave_belly")
	for i in 3:
		LootDrop.spawn(global_position, "item", "ore", 1)
	for i in 2:
		LootDrop.spawn(global_position, "item", "red_potion", 1)
	_drop_keepsake()
	var line := "The Ashen Banner falls back... for now."
	if rfloor >= GameMap.TOWER_TOP_FLOOR:
		line = "Marshal Corvin yields. The Ashen Banner salutes you!"
	Game.toast.emit(line, Color(1.0, 0.75, 0.5))
	if Game.main != null:
		Game.main.on_banner_beaten(rfloor)
	# A meal lasts until your next Banner fight ends.
	Cooking.end_meal()
	Fx.shake(10.0)
	Fx.hitstop(0.12)
	Game.check_achievements()


## A keepsake from one of the members you beat (one you don't own yet).
## Corvin's Seal always drops the first time you beat floor 200.
func _drop_keepsake() -> void:
	if rfloor >= GameMap.TOWER_TOP_FLOOR and not Game.owns("corvins_seal"):
		LootDrop.spawn(global_position + Vector2(0.0, -20.0), "item", "corvins_seal", 1)
		Game.toast.emit("Marshal Corvin hands you his seal!", Color(1.0, 0.85, 0.4))
	if randf() >= KEEPSAKE_CHANCE:
		return
	var choices: Array = []
	for r in Game.rivals:
		if not is_instance_valid(r):
			continue
		var k := Data.keepsake_for((r as Rival).role)
		if k != "" and k != "corvins_seal" and not Game.owns(k) and not choices.has(k):
			choices.append(k)
	if choices.is_empty():
		for i in 3:
			LootDrop.spawn(global_position, "item", "ore", 1)
		return
	var pick := str(choices[randi() % choices.size()])
	LootDrop.spawn(global_position + Vector2(0.0, 20.0), "item", pick, 1)
	Game.toast.emit("A keepsake fell: %s!" % Data.item_name(pick), Color(1.0, 0.85, 0.4))


# ---------------------------------------------------------------- drawing

static func banner_sheet(for_role: String) -> Texture2D:
	if not BANNER_SHEETS.has(for_role):
		return null
	if not _banner_sheets.has(for_role):
		_banner_sheets[for_role] = load(str(BANNER_SHEETS[for_role]))
	return _banner_sheets[for_role] as Texture2D


func _draw() -> void:
	if PropSprites.on() and Rival.banner_sheet(role) != null:
		_draw_sheet()
		return
	var c := DrawUtil.tint(body_color, flash)
	var sc := 1.2 if role == "leader" else 1.0
	DrawUtil.shadow(self, Vector2(0.0, 13.0 * sc), 13.0 * sc)
	if is_dead:
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 6.0), 16.0 * sc, 7.0 * sc, c)
		DrawUtil.circle_outlined(self, Vector2(-15.0 * sc, 4.0), 8.0 * sc, SKIN)
		DrawUtil.label(self, Vector2(0.0, -16.0), "x x", 13, Color(1.0, 0.8, 0.7))
		return
	if role == "priest" and state == "heal":
		var hp_t := clampf(state_time / HEAL_WIND, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 30.0 + 20.0 * hp_t, Color(1.0, 0.92, 0.5, 0.18 + 0.2 * hp_t))
		draw_arc(Vector2.ZERO, 30.0 + 20.0 * hp_t, -PI * 0.5, -PI * 0.5 + TAU * hp_t, 32, Color(1.0, 0.9, 0.4, 0.95), 3.0, true)
		if heal_target != null and is_instance_valid(heal_target):
			draw_line(Vector2(0.0, -10.0), heal_target.global_position - global_position + Vector2(0.0, -10.0), Color(1.0, 0.92, 0.5, 0.5), 2.0, true)
	if buff_time > 0.0:
		draw_arc(Vector2(0.0, 8.0), 20.0 * sc, 0.0, TAU, 24, Color(1.0, 0.35, 0.3, 0.6), 2.0, true)
	if ward_time > 0.0:
		draw_arc(Vector2(0.0, -12.0), 24.0 * sc, 0.0, TAU, 24, Color(1.0, 0.85, 0.4, 0.6), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
	var side := 1.0 if face.x >= 0.0 else -1.0
	var moving := velocity.length() > 20.0
	var y := -absf(sin(walk_phase)) * 2.0 if moving else 0.0
	var step := sin(walk_phase) * 3.0 if moving else 0.0
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0 + step * 0.3), 4.0, 3.0, BOOTS, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0 - step * 0.3), 4.0, 3.0, BOOTS, DrawUtil.OUTLINE, 1.5)
	if role == "leader":
		# A crimson cape behind him.
		var cape := PackedVector2Array([Vector2(-9.0, -6.0 + y), Vector2(9.0, -6.0 + y), Vector2(13.0, 13.0), Vector2(-13.0, 13.0)])
		draw_colored_polygon(cape, CRIMSON.darkened(0.2))
	if role == "mage" or role == "priest":
		var robe := PackedVector2Array([Vector2(-8.0, -6.0 + y), Vector2(8.0, -6.0 + y), Vector2(12.0, 11.0), Vector2(-12.0, 11.0)])
		draw_colored_polygon(robe, c)
		robe.append(robe[0])
		draw_polyline(robe, DrawUtil.OUTLINE, 2.0, true)
		draw_line(Vector2(0.0, -5.0 + y), Vector2(0.0, 10.0), CRIMSON if role == "mage" else Color(1.0, 0.82, 0.35), 2.0)
	else:
		var bw := 12.5 if role == "paladin" else 10.5
		DrawUtil.ellipse_outlined(self, Vector2(0.0, 2.0 + y), bw, 10.0, c)
		draw_line(Vector2(-bw + 1.5, 5.0 + y), Vector2(bw - 1.5, 5.0 + y), CRIMSON, 3.0)
	var head := Vector2(0.0, -12.0 + y)
	DrawUtil.circle_outlined(self, head, 9.5, DrawUtil.tint(SKIN, flash))
	_draw_hair(head)
	var ex := face.x * 2.5
	DrawUtil.ellipse(self, head + Vector2(-3.4 + ex, 1.0), 1.5, 2.3, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, head + Vector2(3.4 + ex, 1.0), 1.5, 2.3, DrawUtil.OUTLINE)
	draw_line(head + Vector2(-5.5 + ex, -2.5), head + Vector2(-1.5 + ex, -1.5), DrawUtil.OUTLINE, 1.5)
	draw_line(head + Vector2(5.5 + ex, -2.5), head + Vector2(1.5 + ex, -1.5), DrawUtil.OUTLINE, 1.5)
	_draw_headgear(head)
	_draw_weapon(side, y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_status_effects()
	if role == "assassin" and state == "flash":
		var g := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.05)
		var at := Vector2(10.0, -22.0)
		draw_line(at + Vector2(-9.0, 0.0), at + Vector2(9.0, 0.0), Color(1.0, 0.3, 0.3, 0.6 + 0.4 * g), 3.0, true)
		draw_line(at + Vector2(0.0, -9.0), at + Vector2(0.0, 9.0), Color(1.0, 0.3, 0.3, 0.6 + 0.4 * g), 3.0, true)
		draw_circle(at, 4.0, Color(1.0, 0.85, 0.85, 0.9))
	var top := -radius * 2.0 - 14.0
	DrawUtil.label(self, Vector2(0.0, top - 4.0), display_name, 12, Color(1.0, 0.72, 0.62))
	var w := 40.0 * sc
	var r := Rect2(-w * 0.5, top, w, 5.0)
	draw_rect(r.grow(1.0), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(r.position, Vector2(w * clampf(hp / max_hp, 0.0, 1.0), 5.0)), Color(0.95, 0.3, 0.3))


func _draw_hair(head: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(head + Vector2(cos(a), sin(a)) * 10.3)
	pts.append(head + Vector2(4.0, -3.0))
	pts.append(head + Vector2(-2.0, -1.0))
	draw_colored_polygon(pts, DrawUtil.tint(HAIR, flash))
	draw_arc(head, 10.3, PI, TAU, 16, DrawUtil.OUTLINE, 2.0, true)


func _draw_headgear(head: Vector2) -> void:
	match role:
		"swordsman":
			draw_line(head + Vector2(-10.0, -5.0), head + Vector2(10.0, -5.0), CRIMSON, 4.0)
			draw_line(head + Vector2(9.0, -5.0), head + Vector2(15.0, 0.0), CRIMSON, 3.0, true)
		"mage":
			var hat := PackedVector2Array([head + Vector2(-13.0, -5.0), head + Vector2(13.0, -5.0), head + Vector2(-3.0, -28.0)])
			draw_colored_polygon(hat, Color(0.2, 0.17, 0.24))
			hat.append(hat[0])
			draw_polyline(hat, DrawUtil.OUTLINE, 2.0, true)
			draw_line(head + Vector2(-12.0, -6.0), head + Vector2(12.0, -6.0), CRIMSON, 2.5)
		"priest":
			draw_arc(head + Vector2(0.0, -1.0), 11.5, PI * 1.05, PI * 1.95, 14, Color(0.95, 0.94, 0.9), 4.0, true)
			draw_arc(head + Vector2(0.0, -16.0), 7.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.35, 0.85), 1.5, true)
		"assassin":
			draw_line(head + Vector2(-9.0, 4.5), head + Vector2(9.0, 4.5), Color(0.12, 0.12, 0.14, 0.95), 4.0)
			draw_line(head + Vector2(-10.0, -5.0), head + Vector2(10.0, -5.0), CRIMSON, 3.0)
		"paladin", "leader":
			draw_arc(head + Vector2(0.0, -1.0), 10.5, PI, TAU, 16, Color(0.72, 0.74, 0.8), 5.0, true)
			var plume_col := CRIMSON if role == "paladin" else Color(1.0, 0.82, 0.3)
			draw_line(head + Vector2(0.0, -11.0), head + Vector2(-4.0, -21.0), plume_col, 4.0, true)


func _draw_weapon(side: float, y: float) -> void:
	var hand := Vector2(side * 10.0, 3.0 + y)
	var ang := Vector2(side * 0.5, 1.0).angle()
	if swing_t > 0.0 or state == "windup" or state == "cast":
		ang = face.angle() - 0.6 + 1.2 * (1.0 - swing_t / 0.25)
	var d := Vector2.from_angle(ang)
	match role:
		"mage", "priest":
			var top := hand + Vector2(0.0, -24.0)
			if state == "cast" or swing_t > 0.0:
				top = hand + face * 24.0
			draw_line(hand + (hand - top).normalized() * 5.0, top, Color(0.3, 0.22, 0.16), 4.0, true)
			var orb := CRIMSON if role == "mage" else Color(1.0, 0.92, 0.55)
			if state == "cast":
				draw_circle(top, 9.0, Color(orb.r, orb.g, orb.b, 0.35))
			DrawUtil.circle_outlined(self, top, 4.5, orb, DrawUtil.OUTLINE, 1.5)
		"assassin":
			for k in 2:
				var hnd := hand if k == 0 else Vector2(-side * 10.0, 3.0 + y)
				var tip := hnd + d.rotated(0.3 * float(k)) * 13.0
				draw_line(hnd, tip, DrawUtil.OUTLINE, 5.0, true)
				draw_line(hnd, tip, Color(0.85, 0.85, 0.9), 3.0, true)
		"paladin":
			var shield_c := Vector2(0.0, 2.0 + y) + face * 13.0
			DrawUtil.ellipse_outlined(self, shield_c, 8.0, 11.0, Color(0.75, 0.76, 0.82), DrawUtil.OUTLINE, 2.0)
			draw_line(shield_c + Vector2(0.0, -7.0), shield_c + Vector2(0.0, 7.0), CRIMSON, 2.5)
			draw_line(shield_c + Vector2(-5.0, -1.0), shield_c + Vector2(5.0, -1.0), CRIMSON, 2.5)
			var mace_tip := hand + d * 16.0
			draw_line(hand, mace_tip, Color(0.4, 0.3, 0.2), 4.0, true)
			DrawUtil.circle_outlined(self, mace_tip, 5.0, Color(0.7, 0.72, 0.78), DrawUtil.OUTLINE, 1.5)
		_:
			var length := 30.0 if role == "leader" else 24.0
			var tip2 := hand + d * length
			draw_line(hand, tip2, DrawUtil.OUTLINE, 6.0, true)
			draw_line(hand, tip2, Color(0.82, 0.84, 0.9), 3.5, true)
			var guard := d.orthogonal() * 5.0
			draw_line(hand + d * 4.0 - guard, hand + d * 4.0 + guard, CRIMSON, 3.0, true)


## The sprite look: standing, running, winding up and striking (or casting
## and healing), and knocked down, from the member's sheet.
func _draw_sheet() -> void:
	var sheet := Rival.banner_sheet(role)
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 17.0 if role == "leader" else 14.0)
	var tint := Color.WHITE.lerp(Color(1.0, 0.45, 0.45), clampf(flash, 0.0, 1.0))
	if is_dead:
		_banner_frame(sheet, "down", 0, _sheet_side, Color(0.82, 0.8, 0.86))
		DrawUtil.label(self, Vector2(0.0, -16.0), "x x", 13, Color(1.0, 0.8, 0.7))
		return
	if role == "priest" and state == "heal":
		var hp_t := clampf(state_time / HEAL_WIND, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 30.0 + 20.0 * hp_t, Color(1.0, 0.92, 0.5, 0.18 + 0.2 * hp_t))
		draw_arc(Vector2.ZERO, 30.0 + 20.0 * hp_t, -PI * 0.5, -PI * 0.5 + TAU * hp_t, 32, Color(1.0, 0.9, 0.4, 0.95), 3.0, true)
		if heal_target != null and is_instance_valid(heal_target):
			draw_line(Vector2(0.0, -10.0), heal_target.global_position - global_position + Vector2(0.0, -10.0), Color(1.0, 0.92, 0.5, 0.5), 2.0, true)
	if buff_time > 0.0:
		draw_arc(Vector2(0.0, 8.0), 20.0, 0.0, TAU, 24, Color(1.0, 0.35, 0.3, 0.6), 2.0, true)
	if ward_time > 0.0:
		draw_arc(Vector2(0.0, -12.0), 24.0, 0.0, TAU, 24, Color(1.0, 0.85, 0.4, 0.6), 2.0, true)
	if absf(face.x) > 0.3:
		_sheet_side = signf(face.x)
	var anim := "idle"
	var frame := int(float(Time.get_ticks_msec()) * 0.004 + float(get_instance_id() % 7)) % 3
	if swing_t > 0.0:
		anim = "attack"
		frame = 2 + clampi(int((1.0 - swing_t / 0.25) * 2.0), 0, 1)
	elif state in ["windup", "cast", "heal", "flash"]:
		anim = "attack"
		frame = clampi(int(state_time * 3.0), 0, 1)
	elif state == "stab":
		anim = "attack"
		frame = 3
	elif state == "dive":
		anim = "run"
		frame = 1
	elif velocity.length() > 20.0:
		anim = "run"
		frame = int(fposmod(walk_phase, TAU) / TAU * 2.0) % 2
	_banner_frame(sheet, anim, frame, _sheet_side, tint)
	draw_status_effects()
	if role == "assassin" and state == "flash":
		var g := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.05)
		var at := Vector2(10.0, -22.0)
		draw_line(at + Vector2(-9.0, 0.0), at + Vector2(9.0, 0.0), Color(1.0, 0.3, 0.3, 0.6 + 0.4 * g), 3.0, true)
		draw_line(at + Vector2(0.0, -9.0), at + Vector2(0.0, 9.0), Color(1.0, 0.3, 0.3, 0.6 + 0.4 * g), 3.0, true)
		draw_circle(at, 4.0, Color(1.0, 0.85, 0.85, 0.9))
	var top := -56.0 if role == "leader" else -46.0
	DrawUtil.label(self, Vector2(0.0, top - 4.0), display_name, 12, Color(1.0, 0.72, 0.62))
	var w := 44.0 if role == "leader" else 40.0
	var r := Rect2(-w * 0.5, top, w, 5.0)
	draw_rect(r.grow(1.0), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(r.position, Vector2(w * clampf(hp / max_hp, 0.0, 1.0), 5.0)), Color(0.95, 0.3, 0.3))


## One frame of a Banner sheet, feet on the ground; [param side] < 0 mirrors it.
func _banner_frame(sheet: Texture2D, anim: String, frame: int, side: float, tint: Color) -> void:
	var row: Array = BANNER_ROWS[anim]
	var region := Rect2(Vector2(float(clampi(frame, 0, int(row[1]) - 1)), float(row[0])) * BANNER_CELL, BANNER_CELL)
	draw_set_transform(Vector2(0.0, 14.0), 0.0, Vector2(BANNER_SCALE * side, BANNER_SCALE))
	draw_texture_rect_region(sheet, Rect2(-BANNER_ANCHOR, BANNER_CELL), region, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
