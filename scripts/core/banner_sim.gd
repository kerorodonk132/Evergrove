class_name BannerSim
extends Node
## Plays Ashen Banner boss floors with a bot and prints one line per fight.
## Run with:  godot --headless --path . --fixed-fps 60 -- --banner-sim <job> [focus|climb]
## (--fixed-fps makes the game run as fast as the computer can, 1/60 s a frame.)
##
## For each job: floors 30, 60, 100 and 140 (one per tactics tier, 5 members),
## alone and with 2 companions, 5 fights each = 40 fights.
## The character is a typical one for the floor: level = monster level,
## 60% of points in the main stat, 25% VIT, 15% a second stat, the planned
## gear for the floor (GearPlan: tier, slots +3, mastery), both skills rank 3, 30 potions.
## Two player styles take turns:
##   casual - hits whatever is nearest, dodges about half the attacks
##   good   - focuses Ilse/Wren/Vey, interrupts heals, walks behind Dorran's
##            shield, dodges most attacks

const FLOORS := [30, 60, 100, 140, 200]
const REPEATS := 4
## Gold carried into each fight, to see the knock-out penalty at work.
const GOLD := 10000
const TIME_CAP := 150.0
## A regular floor (12 monsters spread over the map) takes longer to clear.
const FLOOR_TIME_CAP := 300.0
## A Banner fight's time limit (cap=... for slow fights, e.g. a healer).
## The bot's way round objects (see Steer).
var _steer_memo := {}
var time_cap := TIME_CAP
const POTIONS := 30
const CLIMB_REPEATS := 6
## "climb100": full climbs from floor 1 to 200, repeated.
const FULL_CLIMBS := 100
## A climb that keeps losing stops after this many resets (counted as stuck).
const MAX_RESETS := 30
const PROFILES := [["good", "solo"], ["good", "party"], ["casual", "solo"], ["casual", "party"]]
const SKILLS := {
	"swordsman": [["bash", "whirl"], ["sword_mastery", "toughness"]],
	"mage": [["fire_bolt", "thunderstorm"], ["spell_mastery", "mana_flow"]],
	"archer": [["double_shot", "arrow_rain"], ["steady_aim", "sharp_eye"]],
	"acolyte": [["holy_light", "heal"], ["divine_protection", "mace_mastery"]],
	"thief": [["envenom", "backstab"], ["dagger_mastery", "double_attack"]],
}
const SECOND_STAT := {"swordsman": "agi", "mage": "dex", "archer": "agi", "acolyte": "dex", "thief": "dex"}

var main: Node = null
var rng := RandomNumberGenerator.new()
var style := "good"
var _plans := {}
var _target: Entity = null
var _retarget := 0.0
## Steer around portals, and how long the bot spent right next to one.
var avoid_exit := true
var near_exit := 0.0
## Seconds the bot tried to walk but didn't get anywhere (blocked by rocks).
var stuck := 0.0
var push_time := 0.0
var push_from := Vector2.ZERO
## The last fight's result and line (for the full-climb experiment).
var last_result := ""
var last_line := {}
var climb_no := -1


## "focus" experiment: the same fights twice, once going for Ilse first and
## once hitting whatever is nearest (both dodge like a good player).
func run_focus(jobs: Array) -> void:
	for j in jobs:
		for f in FLOORS:
			for mode in ["solo", "party"]:
				for rep in 2:
					for strat in ["healer", "nearest"]:
						style = strat
						rng.seed = hash([str(j), int(f), mode, rep])
						await _fight(str(j), int(f), mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


## "climb" experiment: every Banner floor from 10 to 200 with the planned
## percentage gear, 12 fights a floor (alone and with 2 companions, good and
## casual players). The results feed a climb model (sim/climb.py).
func run_climb(jobs: Array) -> void:
	for j in jobs:
		for f in range(10, 201, 10):
			for mode in ["solo", "party"]:
				for rep in CLIMB_REPEATS:
					style = "good" if rep % 2 == 0 else "casual"
					rng.seed = hash([str(j), int(f), mode, rep, "climb"])
					await _fight(str(j), int(f), mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


## "climb100": real climbs from floor 1 to 200, one character type per climb
## (good or casual, alone or with 2 companions, in turn). Each Banner floor is
## fought in order. A loss sends you back down (the game now sends you to the
## floor after the last Banner you beat; the sim still counts the climb from
## floor 1): the floors you already beat are re-cleared far over your level
## (counted, not fought again), then
## you try the floor that beat you again. A fight that runs past the time cap
## (the bot stuck, or still fighting) counts as a win for the climb, since a
## player would keep going. shard/shards split the 100 climbs over jobs.
func run_full_climbs(jobs: Array, shard: int, shards: int) -> void:
	var per := int(ceil(float(FULL_CLIMBS) / float(shards)))
	for j in jobs:
		for i in range(shard * per, mini(FULL_CLIMBS, (shard + 1) * per)):
			climb_no = i
			var prof: Array = PROFILES[i % PROFILES.size()]
			style = str(prof[0])
			var mode := str(prof[1])
			var resets := 0
			var refights := 0
			var lost_at: Array = []
			var fights := 0
			var slow := 0
			var potions := 0
			var fight_time := 0.0
			var f := 10
			var attempt := 0
			while f <= 200:
				rng.seed = hash([str(j), i, f, attempt, "climb100"])
				await _fight(str(j), f, mode)
				fights += 1
				potions += int(last_line.get("potions", 0))
				fight_time += float(last_line.get("time", 0.0))
				if last_result == "lost":
					resets += 1
					lost_at.append(f)
					refights += f / 10 - 1
					attempt += 1
					if resets >= MAX_RESETS:
						break
					continue
				if last_result == "left":
					attempt += 1
					continue
				if last_result == "timeout":
					slow += 1
				f += 10
				attempt = 0
			var summary := {
				"job": str(j), "climb": i, "style": style, "mode": mode,
				"finished": f > 200, "resets": resets, "lost_at": lost_at,
				"refights": refights, "fights": fights, "slow": slow,
				"potions": potions, "fight_time": snappedf(fight_time, 0.1),
			}
			print("CLIMB ", JSON.stringify(summary))
	print("BANNERSIM DONE")
	get_tree().quit(0)


## "wall": where a well-played first run stops. On each floor from..to (every
## 5th: Ashen Banner floors and the regular floors between them), a good
## player fights `count` times, alone and with 2 companions in turn. A loss
## here would be a death (and, with rebirth, a new life).
func run_wall(jobs: Array, from: int, to: int, count: int, step: int = 5) -> void:
	for j in jobs:
		for f in range(from, to + 1, step):
			for i in count:
				var mode := "solo" if i % 2 == 0 else "party"
				style = "good"
				rng.seed = hash([str(j), f, i, "wall"])
				await _fight(str(j), f, mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


## "ghost": a good player against the ghost of a character just like them
## (same job, level and floor), on the floors from..to, `count` fights each,
## alone and with 2 companions in turn. The ghost should be beatable, barely.
var ghost_test := false
var _ghost: Ghost = null


func run_ghost(jobs: Array, from: int, to: int, count: int, step: int = 10) -> void:
	ghost_test = true
	for j in jobs:
		for f in range(from, to + 1, step):
			for i in count:
				var mode := "solo" if i % 2 == 0 else "party"
				style = "good"
				rng.seed = hash([str(j), f, i, "ghost"])
				await _fight(str(j), f, mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


## "hooded": a good player against the hooded figure on floors from..to,
## `count` fights each, alone and with 2 companions in turn. Each job keeps
## its journal from fight to fight (only the character is reset), so the
## first fights meet him with no answers and later ones with the answers that
## job's habits earn, as a real climb would.
var hooded_test := false
var _hooded: HoodedFigure = null
var _spared0 := 0


func run_hooded(jobs: Array, from: int, to: int, count: int, step: int = 25) -> void:
	hooded_test = true
	for j in jobs:
		var journal := {}
		for f in range(from, to + 1, step):
			for i in count:
				var mode := "solo" if i % 2 == 0 else "party"
				style = "good"
				rng.seed = hash([str(j), f, i, "hooded"])
				_keep_journal = journal
				await _fight(str(j), f, mode)
				journal = Game.journal.duplicate(true)
	print("BANNERSIM DONE")
	get_tree().quit(0)


var _keep_journal := {}
## Recording the journey video (JourneyVideo): stories play and dialogs stay
## open for the video to read, the clock stops while they're open, a fixed
## party, a shorter clip for regular floors and a safety net on HP.
var journey := false
var fixed_party: Array = []
var floor_cap := FLOOR_TIME_CAP
var hp_floor := 0.0
## Stats carried over from past lives (Game.rebirth_bonus), as a share of
## the character's own stats: what rebirths would have built up by then.
var rebirth_boost := 0.0
## Filming: he stands between you and the exit, so kiting doesn't take you
## out of the floor.
var show_mode := false
## Filming a Banner floor with him on it too: all three sides fight.
var three_way := false


## For the hooded figure's video (.github/workflows/hooded-video.yml): one
## fight per entry {job, floor}, a caption on screen, and a journal of the
## habits that job usually shows by then.
func run_hooded_show(fights: Array, caption: Label) -> void:
	hooded_test = true
	show_mode = true
	# Filming: going down ends the clip instead of starting a rebirth.
	Player.film_no_death = true
	time_cap = 160.0
	for fd in fights:
		var job := str(fd["job"])
		var f := int(fd["floor"])
		style = "good"
		rng.seed = hash([job, f, "show"])
		_keep_journal = _usual_habits(job)
		var driven0 := int(Game.hooded.get("driven", 0))
		var spared0 := int(Game.hooded.get("spared", 0))
		three_way = bool(fd.get("banner", false))
		if three_way:
			time_cap = 200.0
			caption.text = "Floor %d  -  %s  vs  the Ashen Banner  vs  the hooded figure" % [f, str(Data.job(job)["name"])]
			await _fight(job, f, "solo")
			var lines: Array = []
			if last_result == "lost":
				lines.append("you go down")
			elif Game.rivals_alive() == 0:
				lines.append("the Banner is beaten")
			else:
				lines.append("the Banner still stands")
			if int(Game.hooded.get("driven", 0)) > driven0:
				lines.append("he's driven off")
			elif int(Game.hooded.get("spared", 0)) > spared0:
				lines.append("he beat you and left you standing")
			elif _hooded == null or not is_instance_valid(_hooded):
				lines.append("he's gone")
			else:
				lines.append("he's still there")
			caption.text = "Floor %d: %s." % [f, ", ".join(lines)]
			if main.player != null and is_instance_valid(main.player):
				main.player.invuln = 99999.0
			await get_tree().create_timer(3.0).timeout
			continue
		time_cap = 160.0
		caption.text = "Floor %d  -  %s  vs  the hooded figure" % [f, str(Data.job(job)["name"])]
		await _fight(job, f, "solo")
		if int(Game.hooded.get("driven", 0)) > driven0:
			caption.text = "Floor %d: driven off. \"Not yet.\"" % f
		elif int(Game.hooded.get("spared", 0)) > spared0:
			caption.text = "Floor %d: he wins, takes some gold and leaves you standing." % f
		else:
			caption.text = "Floor %d: still fighting when the clip ends." % f
		if main.player != null and is_instance_valid(main.player):
			main.player.invuln = 99999.0
		await get_tree().create_timer(3.0).timeout
	print("HOODED VIDEO DONE")
	get_tree().quit(0)


## A journal like the one each job ends up with in the "hooded" simulation.
func _usual_habits(job: String) -> Dictionary:
	Game.journal = {}
	var ranged := str(Data.job(job)["attack"]) != "melee"
	var dist := 185.0 if ranged else 65.0
	for i in 90:
		Journal.note_action(dist)
	var hits := {"mage": ["fire", "fire", "wind", "neutral"], "archer": ["neutral"], "acolyte": ["holy", "neutral"]}
	var mix: Array = hits.get(job, ["neutral"])
	for i in 90:
		Journal.note_hit(str(mix[i % mix.size()]))
	if job == "mage":
		for i in 22:
			Journal.note_area()
	Journal.note_fight(300.0)
	for i in 60:
		Journal.note_roll()
	for i in (9 if not ranged or job == "archer" else 3):
		Journal.note_potion()
	return Game.journal.duplicate(true)
var _answers := {}


## "fieldboss": a typical character for each floor in FB_FLOORS (its level
## and planned gear) against each field boss, `count` fights per boss: good and
## casual players, alone and with 2 companions, in turn. The field's other
## monsters are cleared so only the boss counts.
const FB_FLOORS := [1, 10, 30, 60, 100, 150, 200]
const FB_TIME_CAP := 300.0
var field_test := ""
var _boss: Monster = null
var _boss_hp := 0.0


func run_fieldboss(jobs: Array, count: int) -> void:
	for j in jobs:
		for f in FB_FLOORS:
			for map_id in FieldBosses.BOSSES.keys():
				for i in count:
					var mode := "solo" if i % 2 == 0 else "party"
					style = "good" if (i / 2) % 2 == 0 else "casual"
					field_test = str(map_id)
					rng.seed = hash([str(j), int(f), str(map_id), i, "fieldboss"])
					await _fight(str(j), int(f), mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


## "floor": `count` fights on one Banner floor, taking turns between good
## and casual players, alone and with 2 companions.
## "normal": one ordinary floor in each of the tower's 20 areas (5, 15 ... 195),
## cleared of all its monsters, `count` times each: good and casual, alone and
## with 2 companions. (Add old_styles to fight the tower as it was before its
## own fighting styles; the seeds are the same, so the two compare directly.)
func run_normal(jobs: Array, count: int) -> void:
	for j in jobs:
		for f in range(5, 200, 10):
			for i in count:
				var mode := "solo" if i % 2 == 0 else "party"
				style = "good" if (i / 2) % 2 == 0 else "casual"
				rng.seed = hash([str(j), f, i, "normal"])
				seed(hash([str(j), f, i, "normal-world"]))
				await _fight(str(j), f, mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


func run_floor(jobs: Array, at: int, count: int) -> void:
	for j in jobs:
		for i in count:
			var mode := "solo" if i % 2 == 0 else "party"
			style = "good" if (i / 2) % 2 == 0 else "casual"
			rng.seed = hash([str(j), at, i, "floor"])
			await _fight(str(j), at, mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


func run(jobs: Array) -> void:
	for j in jobs:
		for f in FLOORS:
			for mode in ["solo", "party"]:
				for rep in REPEATS:
					style = "good" if rep % 2 == 0 else "casual"
					rng.seed = hash([str(j), int(f), mode, rep])
					await _fight(str(j), int(f), mode)
	print("BANNERSIM DONE")
	get_tree().quit(0)


func _setup(job: String, f: int, mode: String) -> void:
	Game.new_game()
	Game.tutorial_step = 99
	Game.seen_intro = true
	Game.demo_end_shown = true
	Game.boss_kills = 1
	Game.quest_done = true
	Game.change_job(job)
	var lvl := GameMap.floor_level(f)
	Game.level = lvl
	Game.xp = 0
	var ji: Dictionary = Data.job(job)
	var main_key := str(ji["atk_stat"])
	Game.stats = {"str": 1, "agi": 1, "vit": 1, "int": 1, "dex": 1, "luk": 1}
	Game.stats[main_key] = int(CombatMath.expected_stat(lvl, 0.6))
	Game.stats["vit"] = int(CombatMath.expected_stat(lvl, 0.25))
	Game.stats[str(SECOND_STAT[job])] = int(CombatMath.expected_stat(lvl, 0.15))
	Game.stat_points = 0
	Game.job_levels[job] = Game.MAX_JOB_LEVEL
	# The planned gear for this floor (GearPlan): tier, slots at +3, mastery.
	var kit := GearPlan.items_for(job, f)
	for slot in kit:
		var item_id := str(kit[slot])
		if item_id != "":
			Game.owned[item_id] = true
		Game.equipment[slot] = item_id
	for slot in Data.REFINE_SLOTS:
		Game.refine[slot] = GearPlan.PLAN_REFINE
	Game.mastery[job] = mini(Game.MAX_WEAPON_LEVEL, f)
	var sk: Array = SKILLS[job]
	Game.skill_ranks = {}
	for sid in sk[0]:
		Game.skill_ranks[str(sid)] = 3
	Game.skill_ranks[str(sk[1][0])] = 3
	Game.skill_ranks[str(sk[1][1])] = 1
	Game.loadouts[job] = [str(sk[0][0]), str(sk[0][1])]
	Game.remodels = {}
	Game.items["red_potion"] = POTIONS
	Game.gold = GOLD
	Game.party = []
	if mode == "party" and not fixed_party.is_empty():
		Game.party = fixed_party.duplicate()
	elif mode == "party":
		var pool: Array = ["brann", "sena", "kit"]
		pool.remove_at(rng.randi_range(0, 2))
		Game.party = pool
	if journey:
		# Past floor 50 the tower has marked you (rebirth, the hooded figure).
		Game.prologue_seen = true
		Game.rebirth_active = f > GameMap.DEMO_TOP_FLOOR
		Game.rebirth_bonus = {}
		if rebirth_boost > 0.0:
			for k in Game.REBIRTH_STATS:
				Game.rebirth_bonus[k] = float(Game.stats.get(k, 1)) * rebirth_boost
	Game.tower_floor = f
	Game.tower_route = 1
	if hooded_test:
		Game.journal = _keep_journal.duplicate(true)
		Game.rebirth_active = true
	var d := Game.derived()
	Game.hp = d["max_hp"]
	Game.sp = d["max_sp"]
	Game.changed.emit()


func _fight(job: String, f: int, mode: String) -> void:
	while main.changing:
		await get_tree().physics_frame
	# The last fight's character stays on screen during the fade: keep it safe
	# from leftover hits while the next character is set up.
	if main.player != null and is_instance_valid(main.player):
		main.player.invuln = 99999.0
	_setup(job, f, mode)
	if field_test != "":
		await main.change_map(field_test, "default")
	else:
		await main.change_map("tower", "start")
	if not journey:
		main.dialog.close()
	if field_test != "":
		for n in get_tree().get_nodes_in_group("enemies"):
			(n as Node).queue_free()
		await get_tree().physics_frame
		Game.field_boss_next = {}
		for n in get_tree().get_nodes_in_group("enemies"):
			(n as Node).queue_free()
		await get_tree().physics_frame
		_boss = FieldBosses.spawn_on(main.map)
		_boss_hp = _boss.max_hp if _boss != null else 0.0
	if ghost_test:
		# Only the ghost: clear the floor, then raise a ghost of this character.
		for n in get_tree().get_nodes_in_group("enemies"):
			(n as Node).queue_free()
		Game.rivals.clear()
		main.map.cleared = true
		await get_tree().physics_frame
		_ghost = main.map.spawn_ghost({"life": 1, "floor": f, "job": job, "level": Game.level, "gold": 0})
	if hooded_test and three_way:
		# A Banner floor as it is, and he turns up beside the Banner.
		_hooded = main.map.spawn_hooded()
		_spared0 = int(Game.hooded.get("spared", 0))
		_answers = _hooded.answers.duplicate()
	elif hooded_test:
		# Only him: clear the floor, then he turns up a little way off.
		for n in get_tree().get_nodes_in_group("enemies"):
			(n as Node).queue_free()
		Game.rivals.clear()
		main.map.cleared = true
		await get_tree().physics_frame
		# In the middle of the floor, away from the exit (where you come in).
		main.player.global_position = main.map.bounds.get_center() + Vector2(0.0, 120.0)
		_hooded = main.map.spawn_hooded()
		_hooded.global_position = main.player.global_position + Vector2(0.0, -340.0)
		if show_mode:
			main.player.global_position = main.map.bounds.get_center() + Vector2(0.0, -80.0)
			_hooded.global_position = main.player.global_position + Vector2(0.0, 300.0)
		_spared0 = int(Game.hooded.get("spared", 0))
		_answers = _hooded.answers.duplicate()
	var p: Player = main.player
	p.film_down = false
	p.hp = p.max_hp
	p.sp = p.max_sp
	_plans.clear()
	_target = null
	near_exit = 0.0
	stuck = 0.0
	push_time = 0.0
	push_from = Vector2.ZERO
	Rival.heals_done = 0
	Rival.misses = 0
	Rival.blocks = 0
	Rival.dodges = 0
	Rival.blind_time = 0.0
	var interrupts0 := Game.heals_interrupted
	var order: Array = []
	var start_ms := Time.get_ticks_msec()
	var t := 0.0
	var min_hp := 1.0
	var big_hit := 0.0
	var freezes := 0
	var rolls := 0
	var comp_downs := 0
	var was_frozen := false
	var comp_dead := {}
	var alone_time := 0.0
	var ilse_down := -1.0
	var tactic_time := {}
	var last_hp: float = p.hp
	var team_hp := _team_hp()
	var last_progress := 0.0
	var longest_stall := 0.0
	var result := "timeout"
	var boss_first := -1.0
	var dt := 1.0 / 60.0
	var rivals: Array = Game.rivals.duplicate()
	var banner := f % 10 == 0
	var fight_map: Node = main.map
	while true:
		await get_tree().physics_frame
		if journey and get_tree().paused:
			# A story page is open: the fight hasn't started (or waits).
			continue
		t += dt
		if main.map != fight_map or p == null or not is_instance_valid(p):
			# Stepped on the exit portal: the fight is over without a result.
			result = "left"
			break
		var before := p.global_position
		if hp_floor > 0.0 and p.hp < p.max_hp * hp_floor:
			p.hp = p.max_hp * hp_floor
		rolls += _bot_step(p, dt)
		if Game.touch_move.length() > 0.5:
			push_time += dt
			if push_time >= 1.0:
				if p.global_position.distance_to(push_from) < 25.0:
					stuck += 1.0
				push_time = 0.0
				push_from = p.global_position
		else:
			push_time = 0.0
			push_from = before
		# Bookkeeping.
		if p.hp < last_hp:
			big_hit = maxf(big_hit, (last_hp - p.hp) / p.max_hp)
		last_hp = p.hp
		min_hp = minf(min_hp, p.hp / p.max_hp)
		var frozen := p.stun > 0.0
		if frozen and not was_frozen:
			freezes += 1
		was_frozen = frozen
		var up := 0
		for c in main.companions:
			if c != null and is_instance_valid(c) and not c.is_dead:
				up += 1
				var tk: String = c.display_name + ": " + str(c.tactic).split(" ")[0]
				tactic_time[tk] = float(tactic_time.get(tk, 0.0)) + dt
		if mode == "party" and up == 0:
			alone_time += dt
		for c in main.companions:
			if c == null or not is_instance_valid(c):
				continue
			var cid: int = c.get_instance_id()
			if c.is_dead and not comp_dead.get(cid, false):
				comp_downs += 1
			comp_dead[cid] = c.is_dead
		for r in rivals:
			if not is_instance_valid(r):
				continue
			var rv := r as Rival
			if rv.is_dead and not order.has(rv.role):
				order.append(rv.role)
				if rv.role == "priest":
					ilse_down = t
		var now_hp := _team_hp()
		if now_hp < team_hp - 0.5:
			last_progress = t
		team_hp = now_hp
		longest_stall = maxf(longest_stall, t - last_progress)
		if p.is_dead or p.film_down:
			result = "lost"
			break
		if field_test != "":
			if boss_first < 0.0 and _boss != null and is_instance_valid(_boss) and _boss.hp < _boss_hp:
				boss_first = t
			if _boss == null or not is_instance_valid(_boss) or _boss.is_dead:
				result = "won"
				break
		elif ghost_test:
			if _ghost == null or not is_instance_valid(_ghost) or _ghost.is_dead:
				result = "won"
				break
		elif hooded_test and three_way:
			# Over when the Banner is beaten and he's gone (driven off, or he
			# beat you and left).
			var he_gone := _hooded == null or not is_instance_valid(_hooded) or _hooded.is_dead
			if Game.rivals_alive() == 0 and he_gone:
				result = "won"
				break
		elif hooded_test:
			if int(Game.hooded.get("spared", 0)) > _spared0:
				result = "spared"
				break
			if _hooded == null or not is_instance_valid(_hooded) or _hooded.is_dead:
				result = "won"
				break
		elif banner and Game.rivals_alive() == 0 or not banner and main.map.cleared:
			result = "won"
			break
		if t >= (FB_TIME_CAP if field_test != "" else time_cap if banner or ghost_test or hooded_test else floor_cap):
			break
	Game.touch_move = Vector2.ZERO
	var spots := {}
	for r in rivals:
		if is_instance_valid(r) and not (r as Rival).is_dead:
			var rp: Vector2 = (r as Rival).global_position
			spots[(r as Rival).role] = [int(rp.x), int(rp.y)]
	if is_instance_valid(p):
		spots["you"] = [int(p.global_position.x), int(p.global_position.y)]
	var per_role := {}
	for r in rivals:
		if is_instance_valid(r):
			var rr := r as Rival
			per_role[rr.role] = [snappedf(rr.taken / rr.max_hp, 0.01), snappedf(rr.healed / rr.max_hp, 0.01)]
	var alive_roles: Array = []
	for r in rivals:
		if not is_instance_valid(r):
			continue
		var rv2 := r as Rival
		if not rv2.is_dead:
			alive_roles.append("%s %d%%" % [rv2.role, int(100.0 * rv2.hp / rv2.max_hp)])
	var exits := 0
	if result == "left":
		exits = 1
	var ghost_left := 0.0
	if ghost_test and _ghost != null and is_instance_valid(_ghost) and not _ghost.is_dead:
		ghost_left = snappedf(_ghost.hp / _ghost.max_hp, 0.01)
	var hooded_info := {}
	if hooded_test:
		var sc := Journal.scores()
		for k in sc.keys():
			sc[k] = snappedf(float(sc[k]), 0.01)
		var jn := Game.journal
		hooded_info = {"answers": _answers, "scores": sc,
			"range": int(float(jn.get("range_sum", 0.0)) / maxf(0.01, float(jn.get("range_n", 0.0)))),
			"left_hp": snappedf(_hooded.hp / _hooded.max_hp, 0.01) if _hooded != null and is_instance_valid(_hooded) and not _hooded.is_dead else 0.0,
			"he_dodged": Rival.dodges}
		if _hooded != null and is_instance_valid(_hooded):
			_hooded.queue_free()
	var boss_left := 0.0
	var boss_hp := _boss_hp
	if field_test != "" and _boss != null and is_instance_valid(_boss):
		if not _boss.is_dead:
			boss_left = snappedf(_boss.hp / _boss.max_hp, 0.01)
	var line := {
		"ghost_left": ghost_left, "hooded": hooded_info, "boss": field_test, "boss_left": boss_left, "boss_first": snappedf(boss_first, 0.1), "boss_hp": int(boss_hp), "player_hp": int(p.max_hp) if is_instance_valid(p) else 0,
		"ilse_down": snappedf(ilse_down, 0.1), "dodges": Rival.dodges, "wren_blind": snappedf(Rival.blind_time, 0.1),
		"alone": snappedf(alone_time, 0.1), "tactics": tactic_time, "exits": exits, "change": main.last_change, "roles": per_role, "spots": spots, "stuck": stuck,
		"job": job, "floor": f, "mode": mode, "style": style, "result": result, "gear": "items",
		"time": snappedf(t, 0.1), "potions": POTIONS - Game.item_count("red_potion"),
		"min_hp": snappedf(min_hp, 0.01), "big_hit": snappedf(big_hit, 0.01),
		"freezes": freezes, "rolls": rolls, "comp_downs": comp_downs,
		"order": order, "left": alive_roles, "heals": Rival.heals_done,
		"interrupts": Game.heals_interrupted - interrupts0, "blocks": Rival.blocks, "misses": Rival.misses,
		"stall": snappedf(longest_stall, 0.1), "level_end": Game.level,
		"real_ms": Time.get_ticks_msec() - start_ms, "near_exit": snappedf(near_exit, 0.1),
	}
	if result == "lost" or result == "left":
		# The game sends you back to town after a knock-out; let that finish.
		var waited := 0.0
		while waited < 4.0:
			await get_tree().physics_frame
			waited += dt
	# What a knock-out cost (half the gold, all potions, some floors).
	line["gold_after"] = Game.gold
	line["potions_after"] = Game.item_count("red_potion")
	line["floor_after"] = Game.tower_floor
	line["climb"] = climb_no
	last_result = result
	last_line = line
	print("BANNERSIM ", JSON.stringify(line))


func _team_hp() -> float:
	var sum := 0.0
	for r in Game.rivals:
		var rv := r as Rival
		if rv != null and is_instance_valid(rv) and not rv.is_dead:
			sum += rv.hp
	return sum


## One frame of play. Returns 1 if it rolled.
func _bot_step(p: Player, dt: float) -> int:
	var good := style != "casual"
	var rolled := 0
	_retarget -= dt
	if _retarget <= 0.0 or _target == null or not is_instance_valid(_target) or _target.is_dead:
		_target = _pick(p, good)
		_retarget = 0.4
	var move := Vector2.ZERO
	# Dodging: decide once per warning whether this player reacts to it.
	var danger := _danger(p)
	if not danger.is_empty():
		var key: int = danger["id"]
		if not _plans.has(key):
			_plans[key] = [rng.randf() < (0.8 if good else 0.45), rng.randf() < (0.6 if good else 0.3)]
		var plan: Array = _plans[key]
		var esc: Vector2 = danger["escape"]
		if bool(plan[0]) and float(danger["left"]) < 0.22 and p.stamina >= float(p.s["dodge_cost"]) and p.roll_time <= 0.0:
			p._try_roll(esc)
			rolled = 1
		elif bool(plan[1]) and float(danger["left"]) > 0.15:
			move = esc
	# Vey's dive: roll sideways as he comes in.
	for r in Game.rivals:
		var rv := r as Rival
		if rv == null or not is_instance_valid(rv) or rv.is_dead or rv.role != "assassin":
			continue
		if rv.state == "dive" and rv.state_time < 0.12 and rv.target == p and rv.global_position.distance_to(p.global_position) < 260.0:
			var key2 := rv.get_instance_id() * 7 + int(rv.combo)
			if not _plans.has(key2):
				_plans[key2] = [rng.randf() < (0.7 if good else 0.3)]
			if bool(_plans[key2][0]) and p.roll_time <= 0.0 and p.stamina >= float(p.s["dodge_cost"]):
				p._try_roll(rv.dive_dir.orthogonal())
				rolled = 1
	if p.hp < p.max_hp * (0.45 if good else 0.35):
		p.drink_potion()
	var ids: Array = p.skill_ids()
	if ids.has("heal") and p.hp < p.max_hp * 0.65 and float(p.skill_cd.get("heal", 0.0)) <= 0.0:
		p.use_skill("heal")
	if _target != null and is_instance_valid(_target):
		var to := _target.global_position - p.global_position
		var dist := to.length()
		var ranged := str(p.jinfo["attack"]) != "melee"
		var goal := _target.global_position
		if good and _target is Rival and (_target as Rival).role == "paladin":
			# Walk around to his back: his shield only covers the front.
			goal = _target.global_position - (_target as Rival).face * 46.0
		if move == Vector2.ZERO:
			if ranged:
				if dist < 170.0:
					# Back off, but towards the middle of the room rather than into a wall.
					var mid: Vector2 = main.map.bounds.get_center() - p.global_position
					move = (-to.normalized() + mid.normalized() * 0.8).normalized()
				elif dist > 290.0:
					move = to.normalized()
			else:
				var gap := goal - p.global_position
				if gap.length() > 30.0:
					move = gap.normalized()
		var reach := 300.0 if ranged else float(p.jinfo["reach"]) + _target.radius + 12.0
		if dist < reach + 20.0 and p.roll_time <= 0.0 and p.stun <= 0.0:
			var used := false
			for sid in ids:
				var id := str(sid)
				if id == "" or id == "heal":
					continue
				if float(p.skill_cd.get(id, 0.0)) <= 0.0 and p.sp >= Game.skill_sp_cost(id):
					p.use_skill(id)
					used = true
					break
			if not used and p.attack_cd <= 0.0 and p.swing_time <= 0.0:
				p._basic_attack()
	# Keep clear of portals (the exit would end the fight). Players learn
	# where the exit is; this bot just steers around it.
	if avoid_exit and main.map != null:
		for n in main.map.ground_fx.get_children():
			var portal := n as Portal
			if portal == null:
				continue
			var off := p.global_position - portal.global_position
			if off.length() < 110.0:
				near_exit += dt
				var away := off.normalized() if off.length() > 1.0 else Vector2.UP
				move = (move + away * 1.5).normalized()
	# Go round walls and objects instead of pushing into them (as allies do).
	if move.length() > 0.05:
		move = Steer.around(p, move, p.radius, _steer_memo)
	Game.touch_move = move
	return rolled


func _pick(p: Player, good: bool) -> Entity:
	var best: Entity = null
	var best_score := 1.0e12
	if Game.rivals_alive() == 0:
		# A regular floor: the nearest monster.
		for n in get_tree().get_nodes_in_group("enemies"):
			var m := n as Monster
			if m == null or not is_instance_valid(m) or m.is_dead:
				continue
			var dm := m.global_position.distance_to(p.global_position)
			if dm < best_score:
				best_score = dm
				best = m
		return best
	for r in Game.rivals:
		var rv := r as Rival
		if rv == null or not is_instance_valid(rv) or rv.is_dead:
			continue
		var d := rv.global_position.distance_to(p.global_position)
		var score := d
		if style == "healer":
			if rv.role == "priest":
				score -= 5000.0
		elif style == "nearest":
			pass
		elif good:
			if rv.role == "priest" and rv.state == "heal":
				score -= 2000.0
			elif rv.role == "priest" or rv.role == "mage" or rv.role == "assassin":
				score -= 250.0
			elif rv.role == "paladin":
				score += 300.0
		if score < best_score:
			best_score = score
			best = rv
	return best


## The warning the player stands in that lands soonest: {id, left, escape}.
func _danger(p: Player) -> Dictionary:
	var out := {}
	if Fx.ground_fx == null or not is_instance_valid(Fx.ground_fx):
		return out
	var soonest := 99.0
	for n in Fx.ground_fx.get_children():
		var tg := n as Telegraph
		if tg == null or tg.target_group != "player_side":
			continue
		# Lines that only warn (a field boss's dash or a fan of shots) are
		# just as worth dodging as ones that deal damage themselves.
		if not tg.deals_damage and not (is_instance_valid(tg.source) and tg.source is FieldBoss):
			continue
		if not tg.contains(p.global_position, p.radius * 0.6):
			continue
		var left := tg.duration - tg.elapsed
		if left < soonest:
			soonest = left
			var esc := Vector2.ZERO
			if tg.shape == "circle":
				esc = (p.global_position - tg.global_position).normalized()
			else:
				var local := p.global_position - tg.global_position
				var perp := local - tg.dir * local.dot(tg.dir)
				esc = perp.normalized() if perp.length() > 1.0 else tg.dir.orthogonal()
			if esc == Vector2.ZERO:
				esc = Vector2.from_angle(rng.randf() * TAU)
			out = {"id": tg.get_instance_id(), "left": left, "escape": esc}
	return out
