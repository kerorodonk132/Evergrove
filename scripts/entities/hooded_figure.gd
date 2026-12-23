class_name HoodedFigure
extends Rival
## The hooded figure: you, many lives from now (see Story.PAGES). Once he has
## marked you on floor 50, he turns up on random tower floors, alone, and
## fights everything there: the floor's monsters, the Ashen Banner and you.
## They all fight him back.
##
## He has been reading your Journal. He's you, so he knows every habit you
## have (Journal.answers), and answers each one as strongly as it shows: a
## habit that only just shows gets a light answer, a strong one the full
## answer. The more predictable you are, the harder he is. He tells you
## what he knows when he first comes for you, without numbers.
##   element  takes less damage from the element you use most
##   far      you fight from afar: he's faster and dives at you more often
##   close    you fight up close: he keeps his distance and throws knives
##   rolls    you roll a lot: when you roll, he strikes where you'll land
##   potions  you drink a lot: when you drink, he strikes at once
##   area     you cast a lot of area spells: he steps out of them at once
## Without any answers he still sidesteps some of your arrows and bolts, and
## throws knives when you keep your distance.
##
## He has mastered every job, and fights with a skill from each, always with
## a warning on the ground first: Whirl Strike (Swordsman) when you're close,
## Thunderstorm (Mage), Arrow Rain (Archer), Holy Light (Acolyte), and Cloak
## into a Backstab (Thief). He picks his moments (_pick_skill): a beam when
## his ice has frozen you or you're mid-swing, area skills when you've no
## stamina left to roll, Cloak round your guard or when he's losing the
## exchange, and your path cut off when you run. He saves those skills for
## you; monsters only get his Whirl Strike.
##
## Nothing knocks him back, and every one of his blows knocks you back.
##
## Before floor 201 he can't be beaten for good: at FLEE_AT of his HP he
## vanishes ("Not yet.") and leaves XP and maybe the biome's rare card. If his
## blow would knock you out, he leaves you at 1 HP instead and takes some of
## your gold. From floor 201 (past the tower's top) he fights to the end, and
## losing to him is a real fall.
##
## While he's on a floor, the way up stays shut: clearing the floor (the
## Banner too) opens only the exit, and the next-floor portals open once he's
## gone (GameMap.on_hooded_gone). He stays STAY_TIME at most from when he
## appears, then teleports away with nothing left behind.

const FINAL_FROM := 201
const STAY_TIME := 150.0
const FLEE_AT := 0.25
const GOLD_TAKEN := 0.25
const CARD_CHANCE := 0.3
## His share of a whole Ashen Banner's HP at his floor, and how hard he hits
## compared with one Banner member (tuned with the "hooded" simulation).
const HP_SHARE := 0.85
const ATK_SCALE := 1.4
static var hp_share := HP_SHARE
static var atk_scale := ATK_SCALE
## The "element" answer, fully strong: damage from your element is cut to
## this share (a light answer cuts less).
const RESIST := 0.7
## You look nearer to him than you are, so he comes for you once the
## monsters around him are dealt with (or before, if you're close).
const PLAYER_PULL := 0.4
## Spawning: the first meeting comes soon after floor 50; after that he's
## rare at first and more common higher up, never on two floors in a row.
const FIRST_CHANCE := 0.3
const WAIT_FLOORS := 2
const CLOAK := Color(0.17, 0.16, 0.2)
const EYES := Color(0.72, 0.86, 1.0)

## The one on this floor, if any (the journal weighs fights with him more).
static var active: HoodedFigure = null

## Habit -> how strongly he answers it (0.4 light .. 1 full).
var answers := {}
var resist_el := ""
var final := false
var _retarget := 0.0
var _greeted := false
var _hints: Array = []
var _hint_cd := 0.0
var _roll_cd := 0.0
var _knife_cd := 1.5
var _left := false
## Your shots he has already decided about (sidestep or not), and how long
## until he can sidestep again.
var _shots_seen := {}
## His skills: a short gap between any two, and each one's own cooldown.
var _skill_gap := 2.0
var _cds := {"whirl": 0.0, "storm": 3.0, "rain": 5.0, "holy": 1.0, "cloak": 6.0}
const SKILL_CD := {"whirl": 6.0, "storm": 8.0, "rain": 9.0, "holy": 4.5, "cloak": 11.0}
const SKILL_GAP := 1.6
const SKILL_COLOR := Color(0.8, 0.7, 1.0)
var _back_spot := Vector2.ZERO
var _stay: SceneTreeTimer = null
## Damage he's taken lately (fades over a couple of seconds): when it's a lot,
## he's losing the exchange and slips away behind you.
var _recent_dmg := 0.0
var _sidestep_cd := 0.0
const SIDESTEP_CHANCE := 0.35


static func chance(f: int) -> float:
	if int(Game.hooded.get("met", 0)) == 0:
		return FIRST_CHANCE
	return clampf(0.06 + float(f - GameMap.POWER_FROM) * 0.0008, 0.06, 0.2)


## Whether he turns up on this floor (called once per floor visit). Only
## after he has marked you, never on floor 200 (Marshal Corvin's) or where
## your past self waits.
static func may_appear(f: int) -> bool:
	if not Game.rebirth_active or f <= GameMap.POWER_FROM or f == GameMap.TOWER_TOP_FLOOR:
		return false
	if not Game.ghost.is_empty() and int(Game.ghost.get("floor", -1)) == f:
		return false
	var wait := int(Game.hooded.get("wait", 0))
	if wait > 0:
		Game.hooded["wait"] = wait - 1
		return false
	return randf() < chance(f)


func setup_hooded(pos: Vector2, floor_no: int, lvl: int) -> void:
	setup_rival("assassin", pos, lvl, floor_no, float(ROLES["assassin"]["hp"]) / hp_share)
	atk *= atk_scale
	kind = "hooded"
	display_name = "Hooded figure"
	body_color = CLOAK
	final = floor_no >= FINAL_FROM
	stun_resist = 0.6
	answers = Journal.answers()
	if knows("element") > 0.0:
		resist_el = Journal.main_element()
	speed *= 1.0 + 0.2 * knows("far")
	for c in answers.keys():
		_hints.append(Journal.hint(str(c)))
	Game.hooded["met"] = int(Game.hooded.get("met", 0)) + 1
	Game.hooded["wait"] = WAIT_FLOORS


func _ready() -> void:
	super()
	# Not part of the Ashen Banner: no team, no boss bar, no Banner rules.
	remove_from_group("rival")
	Game.rivals.erase(self)
	add_to_group("hooded")
	active = self
	# The clock stops while the game is paused (menus, story pages).
	_stay = get_tree().create_timer(STAY_TIME, false)
	_stay.timeout.connect(_time_up)


## Whether he's on the floor right now (not driven off, beaten or gone).
static func present() -> bool:
	return active != null and is_instance_valid(active) and not active._left and not active.is_dead


## Seconds until he teleports away.
func time_left() -> float:
	return _stay.time_left if _stay != null and not _left else 0.0


## His time is up: he teleports away, leaving nothing.
func _time_up() -> void:
	if _left or is_dead or not is_inside_tree():
		return
	_speak("Another time.")
	Game.hooded["timed_out"] = int(Game.hooded.get("timed_out", 0)) + 1
	Game.toast.emit("The hooded figure teleports away.", Color(0.78, 0.75, 0.95))
	_vanish()


func _exit_tree() -> void:
	if active == self:
		active = null


# ---------------------------------------------------------------- who he fights

## Everyone: you and your side, the monsters and the Ashen Banner.
func foes() -> Array:
	var list: Array = get_tree().get_nodes_in_group("player_side")
	for n in get_tree().get_nodes_in_group("enemies"):
		if n != self:
			list.append(n)
	return list


func _pick_target() -> void:
	if taunt_time > 0.0 and taunt_by != null and is_instance_valid(taunt_by) and not taunt_by.is_dead:
		target = taunt_by
		return
	_retarget -= get_physics_process_delta_time()
	var keep: bool = target != null and is_instance_valid(target) and not target.is_dead and target.stealth <= 0.0
	if keep and _retarget > 0.0:
		return
	_retarget = 1.2
	var best: Entity = null
	var best_d := 1.0e9
	for n in foes():
		var e := n as Entity
		if e == null or e.is_dead or e.stealth > 0.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if e is Player:
			d *= PLAYER_PULL
		if d < best_d:
			best_d = d
			best = e
	target = best


## He doesn't wait for the floor's attack turns: he isn't one of them.
func _try_attack(_seconds: float) -> bool:
	return target != null and attack_cd <= 0.0


## How strongly he answers a habit (0 if he doesn't).
func knows(habit: String) -> float:
	return float(answers.get(habit, 0.0))


func _player_target() -> bool:
	return target != null and target is Player


# ---------------------------------------------------------------- being hit

func receive_hit(raw: float, attack_element: String, crit_chance: float, knock: Vector2, crit_mult: float = 1.4) -> float:
	if resist_el != "" and attack_element == resist_el:
		raw *= lerpf(1.0, RESIST, knows("element"))
	# Nothing pushes him around.
	return super(raw, attack_element, crit_chance, Vector2.ZERO, crit_mult)


func _on_hurt(_amount: float, _crit: bool) -> void:
	provoked = true
	if not final and not _left and hp > 0.0 and hp <= max_hp * FLEE_AT:
		_driven_off()
		return
	_recent_dmg += _amount


func _on_death() -> void:
	if not final:
		_driven_off()
		return
	_beaten()


# ---------------------------------------------------------------- answers

## The "potions" answer: you drink, he strikes.
func on_potion(drinker: Entity) -> void:
	if knows("potions") <= 0.0 or is_dead or _left or potion_cd > 0.0 or stun > 0.0:
		return
	if not (drinker is Player) or drinker.global_position.distance_to(global_position) > 520.0:
		return
	potion_cd = lerpf(9.0, 5.0, knows("potions"))
	var t := _kb(Fx.telegraph_circle(drinker.global_position, 70.0, 0.55, _hit(0.6), "shadow", "player_side", self))
	if t != null:
		t.color = Color(0.6, 0.45, 0.95)
		t.stun_secs = 0.3
	_speak("I was waiting for that.")


## The "rolls" answer: he strikes where your roll ends, just after it.
func on_player_roll(p: Player, land: Vector2) -> void:
	if knows("rolls") <= 0.0 or is_dead or _left or _roll_cd > 0.0 or stun > 0.0:
		return
	if target != p or p.global_position.distance_to(global_position) > 480.0:
		return
	_roll_cd = lerpf(8.0, 4.5, knows("rolls"))
	var t := _kb(Fx.telegraph_circle(land, 56.0, Player.ROLL_TIME + 0.32, _hit(0.5), "shadow", "player_side", self))
	if t != null:
		t.color = Color(0.6, 0.45, 0.95)
	if randf() < 0.35:
		_speak("Predictable.")


## Every one of his blows knocks back whoever it hits (the heavy ones more).
const KNOCK := 300.0


func _kb(t: Telegraph) -> Telegraph:
	if t != null:
		t.knock = maxf(t.knock, KNOCK)
	return t


func _speak(text: String) -> void:
	Fx.text(global_position + Vector2(0.0, -56.0), text, Color(0.78, 0.82, 1.0), 15)


## The first time he comes for you: what he's learned, one hint at a time.
func _greet_tick(delta: float) -> void:
	_hint_cd = maxf(0.0, _hint_cd - delta)
	if not _greeted:
		if not _player_target() or _dist_to_target() > 520.0:
			return
		_greeted = true
		_speak("You again.")
		if _hints.is_empty():
			Game.toast.emit("The hooded figure is watching how you fight.", Color(0.78, 0.75, 0.95))
		_hint_cd = 0.8
		return
	if not _hints.is_empty() and _hint_cd <= 0.0:
		Game.toast.emit(str(_hints.pop_front()), Color(0.78, 0.75, 0.95))
		_hint_cd = 2.0


# ---------------------------------------------------------------- behaviour

func _ai_custom(delta: float) -> void:
	velocity = Vector2.ZERO
	ability_cd = maxf(0.0, ability_cd - delta)
	ability2_cd = maxf(0.0, ability2_cd - delta)
	potion_cd = maxf(0.0, potion_cd - delta)
	_roll_cd = maxf(0.0, _roll_cd - delta)
	_knife_cd = maxf(0.0, _knife_cd - delta)
	_sidestep_cd = maxf(0.0, _sidestep_cd - delta)
	_skill_gap = maxf(0.0, _skill_gap - delta)
	_recent_dmg = maxf(0.0, _recent_dmg - max_hp * 0.06 * delta)
	for k in _cds.keys():
		_cds[k] = maxf(0.0, float(_cds[k]) - delta)
	modulate.a = 0.22 if stealth > 0.0 else 1.0
	swing_t = maxf(0.0, swing_t - delta)
	_greet_tick(delta)
	if target != null and state != "dive":
		var to: Vector2 = target.global_position - global_position
		if to.length() > 1.0:
			face = to.normalized()
	if state != "cloak" and _dodge(delta):
		walk_phase += delta * 10.0
		return
	_act()
	if velocity.length() > 20.0:
		walk_phase += delta * 10.0


## He steps out of any warning that would hit him: yours, the monsters' and
## the Banner's. With the "area" answer he does it at once.
func _dodge(delta: float) -> bool:
	if _dodge_time > 0.0:
		_dodge_time -= delta
		velocity = _dodge_dir * speed * 1.4
		return true
	if state != "idle" and state != "recover" and state != "retreat":
		return false
	if _sidestep():
		return true
	if Fx.ground_fx == null or not is_instance_valid(Fx.ground_fx):
		return false
	var react := lerpf(0.3, 0.04, knows("area"))
	for n in Fx.ground_fx.get_children():
		var esc := Vector2.ZERO
		var tg := n as Telegraph
		if tg != null:
			if tg.source == self or not tg.deals_damage or tg.elapsed < react:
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
			if zone == null or (zone.kind != "rain" and zone.kind != "cloud") or zone.target_group != "enemies" or zone.elapsed < react:
				continue
			if zone.global_position.distance_to(global_position) > zone.radius + radius * 0.6:
				continue
			esc = (global_position - zone.global_position).normalized()
		if esc == Vector2.ZERO:
			esc = Vector2.from_angle(randf() * TAU)
		_dodge_dir = esc
		_dodge_time = 0.32
		dodges += 1
		velocity = esc * speed * 1.4
		return true
	return false


## Some of your arrows and bolts: he sees them coming and steps aside.
func _sidestep() -> bool:
	if _sidestep_cd > 0.0:
		return false
	for n in get_tree().get_nodes_in_group("player_shots"):
		var p := n as Projectile
		if p == null:
			continue
		var to_me := global_position - p.global_position
		if to_me.length() > 150.0 or p.vel.dot(to_me) <= 0.0:
			continue
		var id := p.get_instance_id()
		if _shots_seen.has(id):
			continue
		_shots_seen[id] = true
		if _shots_seen.size() > 64:
			_shots_seen.clear()
		# Only shots that would actually hit him.
		var along := p.vel.normalized()
		var miss := (to_me - along * to_me.dot(along)).length()
		if miss > radius + p.radius + 6.0 or randf() >= SIDESTEP_CHANCE:
			continue
		_sidestep_cd = 0.8
		var side := along.orthogonal()
		if side.dot(to_me) < 0.0:
			side = -side
		_dodge_dir = side
		_dodge_time = 0.22
		dodges += 1
		velocity = side * speed * 1.4
		return true
	return false


## Keeps his distance when you like fighting up close (the "close" answer).
func _keeps_away() -> bool:
	return knows("close") > 0.0 and _player_target()


func _act() -> void:
	match state:
		"windup":
			if state_time >= wind_len:
				if wind_kind == "lunge":
					knock_velocity += face * 560.0
				swing_t = 0.25
				_enter("recover")
				wait_time = 0.28
			return
		"flash":
			# The dive's warning line is already on the ground; then he goes.
			if state_time >= wind_len:
				dive_hit = false
				_enter("dive")
			return
		"dive":
			velocity = dive_dir * 700.0
			if state_time >= 0.32:
				stabs_left = 2
				_enter("stab")
			return
		"stab":
			if state_time >= 0.3 and stabs_left > 0:
				stabs_left -= 1
				state_time = 0.0
				swing_t = 0.2
				_kb(Fx.telegraph_circle(global_position + face * 26.0, 40.0, 0.3, _hit(0.35), "neutral", "player_side", self))
			elif stabs_left <= 0 and state_time >= 0.35:
				attack_cd = 1.0
				_enter("recover")
				wait_time = 0.3
			return
		"cast", "recover":
			if state_time >= wait_time:
				_enter("idle")
			return
		"cloak":
			_cloak_step()
			return
	if target == null:
		return
	var to: Vector2 = target.global_position - global_position
	var dist := to.length()
	var dir := to.normalized() if dist > 1.0 else face
	if _keeps_away():
		# Backing away is slower than chasing, so you can still catch him; the
		# stronger your habit, the better he is at it.
		if dist < 230.0:
			velocity = -dir * speed * lerpf(0.55, 0.75, knows("close"))
		elif dist > 310.0:
			velocity = dir * speed
		else:
			var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
			velocity = dir.orthogonal() * speed * 0.45 * side
	else:
		_walk_toward(target.global_position - dir * (_reach() - 6.0), speed)
	if attack_cd > 0.0:
		return
	if _use_skill(dist, dir):
		return
	# Up close: a slash, every third one a lunge. Pushes you away if he'd
	# rather keep his distance.
	if dist < _reach() + 18.0:
		combo += 1
		if _keeps_away():
			wind_kind = "slash"
			wind_len = 0.4
			var push := _kb(Fx.telegraph_circle(global_position + face * 30.0, 62.0, wind_len, _hit(0.5), "neutral", "player_side", self))
			push.knock = 480.0
		elif combo % 3 == 0:
			wind_kind = "lunge"
			wind_len = 0.55
			var t := _kb(Fx.telegraph_line(global_position, face, 160.0, 40.0, wind_len, _hit(0.8), "neutral", "player_side", self))
			t.knock = 380.0
		else:
			wind_kind = "slash"
			wind_len = 0.45
			_kb(Fx.telegraph_circle(global_position + face * 34.0, 58.0, wind_len, _hit(0.55), "neutral", "player_side", self))
		attack_cd = 1.05
		_enter("windup")
		return
	# Middle distance: the dive (a warning line, then he's through it).
	if not _keeps_away() and ability_cd <= 0.0 and dist > 140.0 and dist < 440.0:
		ability_cd = lerpf(3.5, 2.5, knows("far")) if _player_target() else 3.5
		dive_dir = dir
		wind_len = 0.5
		var line := _kb(Fx.telegraph_line(global_position, dive_dir, minf(dist + 70.0, 300.0), 44.0, wind_len + 0.12, _hit(0.75), "neutral", "player_side", self))
		line.color = Color(0.6, 0.45, 0.95)
		line.knock = 340.0
		attack_cd = 0.8
		_enter("flash")
		return
	# Further away: a freezing circle where you're heading.
	if ability2_cd <= 0.0 and dist >= 160.0 and dist < 480.0:
		ability2_cd = 4.0 if _keeps_away() else 5.5
		var f := _kb(Fx.telegraph_circle(_aim_point(1.0, 0.0), 80.0, 1.0, _hit(0.45), "water", "player_side", self))
		f.color = Color(0.55, 0.85, 1.0)
		f.stun_secs = 0.8
		attack_cd = 0.9
		wait_time = 0.35
		_enter("cast")
		return
	# Knives (a quick line): often when he's keeping his distance, now and
	# then when you're keeping yours.
	if _knife_cd <= 0.0 and dist < 460.0 and (_keeps_away() or dist > 200.0):
		_knife_cd = 2.0 if _keeps_away() else 2.4
		var k := _kb(Fx.telegraph_line(global_position, dir, 420.0, 20.0, 0.6, _hit(0.4), "neutral", "player_side", self))
		k.color = Color(0.6, 0.45, 0.95)
		attack_cd = 0.7
		wait_time = 0.3
		_enter("cast")


# ---------------------------------------------------------------- skills

## One skill from each job, used when it counts. Returns true if used.
func _use_skill(dist: float, dir: Vector2) -> bool:
	var pick := _pick_skill(dist)
	if pick == "":
		return false
	_cds[pick] = float(SKILL_CD[pick])
	_skill_gap = SKILL_GAP
	match pick:
		"whirl":
			_call_out("Whirl Strike!")
			wind_kind = "whirl"
			wind_len = 0.5
			var w := _kb(Fx.telegraph_circle(global_position, 95.0, wind_len, _hit(0.75), "neutral", "player_side", self))
			w.knock = 420.0
			attack_cd = 0.9
			_enter("windup")
		"storm":
			_call_out("Thunderstorm!")
			var at := _aim_point(0.9, 0.0)
			var spots := [at, at + dir.orthogonal() * 70.0, at - dir.orthogonal() * 70.0]
			if target.velocity.length() > 60.0:
				# You're on the move: the strikes land along your path.
				spots = [_aim_point(0.6, 0.0), _aim_point(1.0, 0.0), _aim_point(1.4, 0.0)]
			for i in spots.size():
				var s := _kb(Fx.telegraph_circle(spots[i], 58.0, 0.8 + 0.2 * float(i), _hit(0.45), "wind", "player_side", self))
				s.color = Color(0.75, 0.9, 1.0)
			attack_cd = 0.8
			wait_time = 0.45
			_enter("cast")
		"rain":
			_call_out("Arrow Rain!")
			var r := _kb(Fx.telegraph_circle(_aim_point(1.1, 0.0), 115.0, 1.1, _hit(0.7), "neutral", "player_side", self))
			r.color = Color(0.95, 0.85, 0.55)
			attack_cd = 0.8
			wait_time = 0.4
			_enter("cast")
		"holy":
			_call_out("Holy Light!")
			var h := _kb(Fx.telegraph_line(global_position, dir, 440.0, 28.0, 0.5, _hit(0.65), "holy", "player_side", self))
			h.color = Color(1.0, 0.95, 0.6)
			attack_cd = 0.6
			wait_time = 0.3
			_enter("cast")
		"cloak":
			_call_out("Cloak!")
			stealth = 1.2
			attack_cd = 1.2
			_enter("cloak")
	return true


## Which skill, if any, and when. Some moments are worth breaking the usual
## gap between skills for; otherwise he waits for it.
func _pick_skill(dist: float) -> String:
	var gap_ok := _skill_gap <= 0.0
	if _ready_skill("whirl") and gap_ok and (_foes_near(110.0) >= 2 or (dist < 110.0 and _player_target())):
		return "whirl"
	if not _player_target():
		return ""
	var p := target as Player
	# His ice has frozen you: a beam before you thaw.
	if p.stun > 0.35 and dist < 440.0 and _ready_skill("holy"):
		_maybe_speak("Hold still.")
		return "holy"
	# No stamina left to roll: rain on you (you can still walk out).
	if p.stamina < float(p.s.get("dodge_cost", 25.0)) and dist < 480.0:
		for k in ["rain", "storm"]:
			if _ready_skill(k):
				_maybe_speak("Out of breath?")
				return k
	if not gap_ok:
		return ""
	# Guarding: around it. Losing the exchange: away, and back from behind.
	if _ready_skill("cloak") and dist < 520.0 and (p.guard_time > 0.0 or _recent_dmg > max_hp * 0.12):
		return "cloak"
	# Mid-swing, charging or healing: a quick beam to punish it.
	if (p.swing_time > 0.08 or p.charge_time > 0.0 or p.heal_time > 0.0) and dist > 110.0 and dist < 440.0 and _ready_skill("holy"):
		return "holy"
	# Running or keeping away: cut off your path.
	var away := p.velocity.length() > 60.0 and p.velocity.dot(p.global_position - global_position) > 0.0
	if away and dist > 160.0 and dist < 480.0:
		for k in ["rain", "storm"]:
			if _ready_skill(k):
				_maybe_speak("Running?")
				return k
		if dist > 300.0 and _ready_skill("cloak"):
			return "cloak"
	# Otherwise, keep up the pressure.
	if dist > 120.0 and dist < 480.0 and _ready_skill("storm"):
		return "storm"
	if dist > 120.0 and dist < 440.0 and _ready_skill("holy"):
		return "holy"
	return ""


func _foes_near(r: float) -> int:
	var n := 0
	for f in foes():
		var e := f as Entity
		if e != null and not e.is_dead and e.global_position.distance_to(global_position) < r:
			n += 1
	return n


func _maybe_speak(text: String) -> void:
	if randf() < 0.4:
		_speak(text)


func _ready_skill(id: String) -> bool:
	return float(_cds.get(id, 1.0)) <= 0.0


func _call_out(text: String) -> void:
	Fx.text(global_position + Vector2(0.0, -64.0), text, SKILL_COLOR, 16)


## Cloak: he fades (nobody can target him), slips round behind his target,
## and a Backstab warning appears under them.
func _cloak_step() -> void:
	if target == null or not is_instance_valid(target) or target.is_dead:
		stealth = 0.0
		_enter("idle")
		return
	var back := Vector2.ZERO
	if target is Player:
		back = -(target as Player).facing
	else:
		back = (global_position - target.global_position).normalized()
	_back_spot = target.global_position + back * (float(target.radius) + radius + 14.0)
	if state_time < 0.35:
		return
	var to := _back_spot - global_position
	if to.length() > 20.0 and state_time < 0.9:
		velocity = to.normalized() * 900.0
		return
	stealth = 0.0
	face = (target.global_position - global_position).normalized()
	_call_out("Backstab!")
	_speak("Behind you.")
	var t := _kb(Fx.telegraph_circle(target.global_position, 50.0, 0.45, _hit(0.95), "shadow", "player_side", self))
	t.color = Color(0.6, 0.45, 0.95)
	wind_kind = "stab"
	wind_len = 0.45
	_enter("windup")


# ---------------------------------------------------------------- endings

func _vanish() -> void:
	_left = true
	is_dead = true
	active = null if active == self else active
	if Fx.squad != null:
		Fx.squad.forget(self)
	# He no longer bars the way up.
	var m: Node = Game.main.map if Game.main != null else null
	if m != null and is_instance_valid(m) and m.has_method("on_hooded_gone"):
		m.on_hooded_gone.call_deferred()
	Fx.burst(global_position, Color(0.3, 0.26, 0.4), 70.0, 0.7)
	Fx.burst(global_position, Color(0.72, 0.86, 1.0), 30.0, 0.4)
	queue_free()


## Down to FLEE_AT of his HP (before floor 201): he leaves, and you're paid.
func _driven_off() -> void:
	if _left:
		return
	_speak("Not yet.")
	Sfx.play("fanfare")
	Game.gain_xp(maxi(1, int(float(xp_reward) * xp_bonus)))
	if randf() < CARD_CHANCE:
		_drop_rare_card()
	Game.hooded["driven"] = int(Game.hooded.get("driven", 0)) + 1
	Game.toast.emit("The hooded figure vanishes in smoke. \"Not yet.\"", Color(0.78, 0.75, 0.95))
	Game.unlock("not_yet")
	Game.save_game()
	Game.changed.emit()
	_vanish()


## Past the tower's top, beaten for real.
func _beaten() -> void:
	if _left:
		return
	Sfx.play("fanfare")
	Game.kills += 1
	Game.gain_xp(maxi(1, int(float(xp_reward) * xp_bonus * 2.0)))
	_drop_rare_card()
	Game.hooded["beaten"] = int(Game.hooded.get("beaten", 0)) + 1
	Game.toast.emit("The hooded figure falls. For a moment, the face under the hood is yours.", Color(0.78, 0.75, 0.95))
	Game.save_game()
	Game.changed.emit()
	_vanish()


## His blow would have knocked you out: he takes some gold and leaves you
## standing (before floor 201). Returns false when it's a real fall.
func spare(p: Player) -> bool:
	if final or _left or is_dead:
		return false
	var taken := int(float(Game.gold) * GOLD_TAKEN)
	Game.gold -= taken
	p.hp = 1.0
	Game.hp = 1.0
	p.invuln = 3.0
	Game.hooded["spared"] = int(Game.hooded.get("spared", 0)) + 1
	_speak("Not yet. Climb.")
	Game.toast.emit("The hooded figure takes %d gold and leaves you standing." % taken, Color(1.0, 0.6, 0.55))
	Game.save_game()
	Game.changed.emit()
	_vanish()
	return true


func _drop_rare_card() -> void:
	var rare := Bestiary.rare_id(Biomes.index_for_floor(rfloor))
	var card := str(Data.monster(rare).get("card", ""))
	if card != "":
		LootDrop.spawn(global_position, "card", card, 1)


# ---------------------------------------------------------------- looks

func _draw() -> void:
	var c := DrawUtil.tint(CLOAK, flash)
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 13.0)
	var moving := velocity.length() > 20.0
	var y := -absf(sin(walk_phase)) * 2.0 if moving else 0.0
	var step := sin(walk_phase) * 3.0 if moving else 0.0
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0 + step * 0.3), 4.0, 3.0, BOOTS, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0 - step * 0.3), 4.0, 3.0, BOOTS, DrawUtil.OUTLINE, 1.5)
	# A long cloak, ragged at the hem.
	var sway := sin(walk_phase * 0.5) * 2.0 if moving else 0.0
	var cloak := PackedVector2Array([
		Vector2(-9.0, -8.0 + y), Vector2(9.0, -8.0 + y), Vector2(13.0 + sway, 12.0),
		Vector2(7.0, 9.5), Vector2(2.0, 13.0), Vector2(-3.0, 9.5), Vector2(-8.0, 13.0), Vector2(-13.0 + sway, 12.0),
	])
	draw_colored_polygon(cloak, c)
	var edge := cloak.duplicate()
	edge.append(cloak[0])
	draw_polyline(edge, DrawUtil.OUTLINE, 2.0, true)
	_draw_blade(y)
	# The hood: a deep shadow where the face should be, and pale eyes.
	var head := Vector2(0.0, -13.0 + y)
	var hood := PackedVector2Array()
	for i in 17:
		var a := PI * 0.85 + PI * 1.3 * float(i) / 16.0
		# Rounded, with a slight point at the top.
		var peak := 3.5 * pow(maxf(0.0, -sin(a)), 8.0)
		hood.append(head + Vector2(cos(a) * 11.5, sin(a) * 12.5 - peak))
	draw_colored_polygon(hood, c.lightened(0.06))
	var hood_edge := hood.duplicate()
	hood_edge.append(hood[0])
	draw_polyline(hood_edge, DrawUtil.OUTLINE, 2.0, true)
	DrawUtil.ellipse(self, head + Vector2(face.x * 1.5, 2.0), 7.0, 6.5, Color(0.04, 0.04, 0.06))
	var glow := 0.75 + 0.25 * sin(float(Time.get_ticks_msec()) * 0.004)
	var eye := Color(EYES.r, EYES.g, EYES.b, glow)
	var ex := face.x * 2.2
	DrawUtil.ellipse(self, head + Vector2(-2.6 + ex, 2.0), 1.3, 1.0, eye)
	DrawUtil.ellipse(self, head + Vector2(2.6 + ex, 2.0), 1.3, 1.0, eye)
	draw_status_effects()
	if state == "flash":
		var g := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.05)
		draw_circle(Vector2(0.0, -2.0), 22.0, Color(0.6, 0.45, 0.95, 0.15 + 0.15 * g))
	var top := -radius * 2.0 - 14.0
	DrawUtil.label(self, Vector2(0.0, top - 4.0), display_name, 12, Color(0.8, 0.78, 1.0))
	var w := 44.0
	var r := Rect2(-w * 0.5, top, w, 5.0)
	draw_rect(r.grow(1.0), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(r.position, Vector2(w * clampf(hp / max_hp, 0.0, 1.0), 5.0)), Color(0.62, 0.5, 0.95))
	if not final:
		# Where he'll leave: a notch at FLEE_AT.
		var nx := r.position.x + w * FLEE_AT
		draw_line(Vector2(nx, top - 1.0), Vector2(nx, top + 6.0), Color(1.0, 1.0, 1.0, 0.7), 1.0)


func _draw_blade(y: float) -> void:
	var side := 1.0 if face.x >= 0.0 else -1.0
	var hand := Vector2(10.0 * side, 3.0 + y)
	var dir := Vector2(side, -0.35).normalized()
	if swing_t > 0.0:
		dir = face.rotated(-0.6 * side + 1.2 * side * (1.0 - swing_t / 0.25))
	draw_line(hand, hand + dir * 20.0, Color(0.78, 0.82, 0.9), 3.0, true)
	draw_line(hand, hand + dir * 20.0, DrawUtil.OUTLINE, 1.0, true)
	draw_line(hand - dir.orthogonal() * 4.0, hand + dir.orthogonal() * 4.0, Color(0.3, 0.28, 0.34), 2.5, true)
