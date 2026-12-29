class_name JourneyVideo
extends Node
## Records the whole game for a video, in chapters that can be filmed side by
## side ("--journey-video chapter=N", see .github/workflows/journey-video.yml):
##   0: the title screen, New Game, the opening scene, picking a first job, the
##      tutorial, Elder Mira, Brann, Mochi Meadow, King Mochi and Vex.
##   1-5: forty tower floors each, every floor in turn, up to floor 200.
## A bot plays (BannerSim's), with the gear planned for each floor, and it
## can't go below a share of its HP. Story pages and other windows are read
## for a few seconds and then answered, as a player would.

const CHAPTERS := [[0, 0], [1, 40], [41, 80], [81, 120], [121, 160], [161, 200]]
const JOBS := ["swordsman", "swordsman", "mage", "archer", "acolyte", "thief"]
## Seconds of play on each regular floor (the floor is cut there if it isn't
## cleared yet), and Ashen Banner fights: faster, and cut after this much.
const FLOOR_CLIP := 6.0
const BANNER_SPEED := 1.5
const BANNER_CAP := 150.0
## Past floor 80 the character carries stats from past lives (rebirth), up to
## this share of its own stats by floor 200. A first run walls around floor
## 100 by design; this stands in for the lives it takes to get further.
const BOOST_TOP := 1.0
## Answers picked in windows, in this order of preference (else the first).
const PREFER := ["Swordsman", "I'm on it", "Join me", "Start at floor 1", "To the tower", "Thank you", "Keep it", "Climb again"]
## Under a window with this title, the caption says what it is.
const DIALOG_CAPTIONS := {
	"Guild Master Lio": "Creating your character: pick a first job (you can switch any time)",
}

var main: Node
var sim: BannerSim
var _layer: CanvasLayer
var _caption: Label
var _card: PanelContainer
var _card_text: Label
var _read := 0.0
var _seen := ""
var _cap_before := ""


func run(chapter: int) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	sim = BannerSim.new()
	sim.main = main
	add_child(sim)
	main.story_in_tests = true
	Game.demo = false
	Settings.hints = true
	await _wait(1.0)
	var calib := -1.0
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("calib="):
			calib = float(str(a).substr(6))
	if calib >= 0.0:
		await _calibrate(calib)
	elif chapter <= 0:
		await _chapter_start()
	else:
		await _chapter_tower(chapter)
	print("JOURNEY DONE chapter %d, %s long" % [chapter, _clock()])
	get_tree().quit(0)


# ---------------------------------------------------------------- story preview

## The name typed in the story preview.
const PREVIEW_NAME := "Rowan"
var _steering := false
var _type_t := 0.0


var _was_walking := false


## The story preview (--story-preview, .github/workflows/story-preview.yml):
## the new opening from New Game, then the hooded figure's scenes in the
## tower on floors 10, 15, 30, 40 and 50, each set up directly.
func preview_story() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	sim = BannerSim.new()
	sim.main = main
	add_child(sim)
	main.story_in_tests = true
	Game.demo = false
	Settings.hints = true
	Game.delete_save()
	await _wait(1.0)
	main._start(false)
	await _until_quiet(3.0, 420.0)
	print("JOURNEY opening done at %s, name %s" % [_clock(), Game.hero_name])
	if "part=opening" in OS.get_cmdline_user_args():
		await _wait(2.0)
		print("JOURNEY DONE story preview (opening), %s long" % _clock())
		get_tree().quit(0)
		return
	# Strong enough that the tower floors are about the scenes.
	Player.film_no_death = true
	Game.boss_kills = maxi(1, Game.boss_kills)
	Game.demo_end_shown = true
	Game.quest_done = true
	Game.tutorial_step = 99
	Game.level = maxi(Game.level, 90)
	# On your own, so the monsters come to you (floor 15).
	Game.party = []
	Game.hp = float(Game.derived()["max_hp"])
	# He has seen you roll a lot (floor 40's line).
	Game.journal = {"fight": 420.0, "actions": 120.0, "rolls": 66.0}
	for f in [10, 15, 30, 40, 50]:
		var fl: int = f
		_say(PREVIEW_CAPTIONS[fl])
		Game.tower_floor = fl
		Game.tower_best = maxi(Game.tower_best, fl - 1)
		await main.change_map("tower", "start")
		# A few steps in, clear of the exit portal.
		var p: Player = main.player
		if p != null and is_instance_valid(p):
			p.global_position = p.global_position.move_toward(main.map.bounds.get_center(), 150.0)
			p.camera.reset_smoothing()
			Game.hp = float(Game.derived()["max_hp"])
			p.hp = Game.hp
			Game.changed.emit()
		await _wait(0.5)
		await _until_quiet(1.5, 90.0)
		if fl == 15:
			# Stand still: the first monster to come close meets him.
			var t := 0.0
			while not Game.story.has("trail_15") and t < 60.0:
				await _wait(0.25)
				t += 0.25
				# Walk towards the nearest monster, like a player would.
				Game.touch_move = _towards_nearest() if not Game.story.has("trail_15") else Vector2.ZERO
				if int(t * 4.0) % 12 == 0:
					print("JOURNEY f15 t %.1f map %s cleared %s enemies %d nearest %.0f player %s hp %.0f cut %s" % [t, main.map.map_id, main.map.cleared, get_tree().get_nodes_in_group("enemies").size(), _nearest_enemy(), str(main.player.global_position) if is_instance_valid(main.player) else "-", Game.hp, main.cutscene])
			Game.touch_move = Vector2.ZERO
			await _wait(5.0)
		else:
			await _wait(1.5)
			_clear_floor()
			await _wait(1.0)
			await _until_quiet(4.0, 240.0)
		print("JOURNEY floor %d scene done at %s, seen %s, finale %s, map %s" % [fl, _clock(), str(Game.story.keys().filter(func(k) -> bool: return str(k).begins_with("trail"))), Game.finale_seen, main.map.map_id if main.map != null else "?"])
	_say("")
	await _wait(2.0)
	print("JOURNEY DONE story preview, %s long" % _clock())
	get_tree().quit(0)


const PREVIEW_CAPTIONS := {
	10: "Floor 10: after the first Banner fight",
	15: "Floor 15: a monster gets too close",
	30: "Floor 30: Dorran has seen him too",
	40: "Floor 40: he knows your habits",
	50: "Floor 50: the strike, and the mark",
}


func _towards_nearest() -> Vector2:
	var p: Player = main.player
	if p == null or not is_instance_valid(p) or main.cutscene or get_tree().paused:
		return Vector2.ZERO
	var best: Node2D = null
	var bd := 99999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e != null and e.global_position.distance_to(p.global_position) < bd:
			bd = e.global_position.distance_to(p.global_position)
			best = e
	if best == null or bd < 100.0:
		return Vector2.ZERO
	return (best.global_position - p.global_position).normalized()


func _nearest_enemy() -> float:
	var best := 99999.0
	if not is_instance_valid(main.player):
		return best
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e != null:
			best = minf(best, e.global_position.distance_to(main.player.global_position))
	return best


## The hero-style test (--style-test): the Swordsman in the classic look,
## then in floating hands, then the Mage and Archer, walking, attacking,
## rolling and standing still, close up in town.
func style_test() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	Game.delete_save()
	Settings.hints = false
	await _wait(1.0)
	main._start(false)
	await _until_quiet(2.0, 60.0)
	Player.film_no_death = true
	Game.tutorial_step = 99
	if "look=monsters" in OS.get_cmdline_user_args():
		await _monster_show()
		return
	if "look=props" in OS.get_cmdline_user_args():
		await _props_show()
		return
	if "look=tower" in OS.get_cmdline_user_args():
		await _tower_show(TOWER_PLAN)
		return
	if "look=lineup" in OS.get_cmdline_user_args():
		await _tower_lineup()
		return
	if "look=floors" in OS.get_cmdline_user_args():
		await _floors_show()
		return
	if "look=shapes" in OS.get_cmdline_user_args():
		await _shapes_show()
		return
	if "look=banner" in OS.get_cmdline_user_args():
		await _tower_show(BANNER_PLAN)
		return
	if "look=jobs" in OS.get_cmdline_user_args():
		await _jobs_show()
		return
	if "look=town" in OS.get_cmdline_user_args():
		await _town_show()
		return
	var runs := [["swordsman", "classic", 2.4], ["swordsman", "sprites", 2.4], ["swordsman", "sprites", 0.0]]
	if "look=floating" in OS.get_cmdline_user_args():
		runs = [["swordsman", "classic", 2.4], ["swordsman", "floating", 2.4], ["mage", "floating", 2.4], ["archer", "floating", 2.4]]
	var zoom_was := Vector2.ONE
	for r in runs:
		var run: Array = r
		Settings.hero_style = str(run[1])
		Game.change_job(str(run[0]))
		Game.changed.emit()
		await _wait(0.3)
		var p: Player = main.player
		if zoom_was == Vector2.ONE:
			zoom_was = p.camera.zoom
		p.global_position = main.map.get_spawn("start") + Vector2(120.0, 0.0)
		p.camera.zoom = Vector2(float(run[2]), float(run[2])) if float(run[2]) > 0.0 else zoom_was
		p.camera.reset_smoothing()
		var look_name := {"classic": "Current look", "floating": "Floating hands", "sprites": "Sprites"}
		_say("%s: %s%s" % [look_name[str(run[1])], str(Data.job(str(run[0]))["name"]), " (normal distance)" if float(run[2]) <= 0.0 else ""])
		await _style_moves(p)
		print("JOURNEY style %s %s done at %s" % [run[0], run[1], _clock()])
	_say("")
	await _wait(1.0)
	print("JOURNEY DONE style test, %s long" % _clock())
	get_tree().quit(0)


## The monsters in the sprite look: a line-up of all sixteen (the camera
## walks past them, close up), then the Swordsman sprite fighting a few, at
## normal distance.
## Each tower area's monsters standing in a line on their own floor (the
## sprite look): recoloured sprites, and the species still drawn.
func _tower_lineup() -> void:
	Settings.hero_style = "sprites"
	Game.demo = false
	Game.change_job("swordsman")
	Game.level = maxi(Game.level, 30)
	Game.changed.emit()
	Player.film_no_death = true
	for b in Biomes.LIST.size():
		Game.tower_floor = b * 10 + 2
		await main.change_map("tower", "start")
		await _wait(0.3)
		for n in get_tree().get_nodes_in_group("enemies"):
			(n as Node).queue_free()
		await _wait(0.2)
		var p: Player = main.player
		var c: Vector2 = main.map.bounds.get_center()
		var ids: Array = []
		for e in Bestiary.NEW[b]:
			ids.append(Bestiary.id_for(b, str((e as Array)[0])))
		ids.append(Bestiary.rare_id(b))
		for i in ids.size():
			var front := i < 6
			var col := float(i if front else i - 6)
			var at: Vector2 = c + Vector2(-150.0 + 60.0 * col + (0.0 if front else 30.0), 60.0 if front else 118.0)
			var m: Monster = main._smoke_spawn(str(ids[i]), at)
			m.on_show = true
			m.provoked = false
		# You stand above the line-up, so both rows sit clear of the hints at the top.
		p.global_position = c + Vector2(0.0, -10.0)
		p.facing = Vector2.DOWN
		p.camera.zoom = Vector2(1.8, 1.8)
		p.camera.reset_smoothing()
		_say("Floors %d-%d: %s" % [b * 10 + 1, b * 10 + 10, str(Biomes.LIST[b]["name"])])
		await _wait(3.4)
	_say("")
	await _wait(0.5)
	print("JOURNEY DONE tower line-up, %s long" % _clock())
	get_tree().quit(0)


## The tower's room shapes: each one from above with the monsters coming
## for you round its walls (you at the start, then at the far end), then up
## close at its edge.
func _shapes_show() -> void:
	Settings.hero_style = "sprites"
	main.hooded_in_tests = false
	main.story_in_tests = false
	main.shapes_in_tests = true
	Game.demo = false
	Game.change_job("swordsman")
	Game.level = maxi(Game.level, 30)
	Game.changed.emit()
	Player.film_no_death = true
	var plan := [["rectangle", false, 3], ["square", false, 14], ["L", false, 24], ["L", true, 36],
		["U", false, 47], ["U", true, 113], ["S", false, 63], ["S", true, 74], ["O", false, 85], ["O", true, 136]]
	var names := {"rectangle": "Rectangle", "square": "Square", "L": "L-shaped", "U": "U-shaped", "S": "S-shaped", "O": "O-shaped (a loop)"}
	for entry in plan:
		var e: Array = entry
		MapBuilder.force_shape = str(e[0])
		MapBuilder.force_mirror = bool(e[1])
		Game.tower_floor = int(e[2])
		await main.change_map("tower", "start")
		await _wait(0.3)
		var p: Player = main.player
		p.invuln = 99999.0
		var view := get_viewport().get_visible_rect().size / 0.7
		var c: Vector2 = main.map.bounds.get_center()
		_say("%s room  ·  %s" % [str(names[str(e[0])]), str(main.map.biome["name"])])
		# The far end: the monster spot furthest from the start.
		var far: Vector2 = main.map.get_spawn("start")
		var best := -1.0
		for sp in main.map.tower_spots:
			var d := (sp as Vector2).distance_to(main.map.get_spawn("start"))
			if d > best:
				best = d
				far = sp
		for at in [main.map.get_spawn("start"), far]:
			p.global_position = at
			p.set_camera_limits(Rect2(c - view * 0.5, view))
			p.camera.zoom = Vector2(0.7, 0.7)
			p.camera.reset_smoothing()
			if at == far:
				# Every monster comes for you: watch them find the way round.
				for n in get_tree().get_nodes_in_group("enemies"):
					var mon := n as Monster
					if mon != null and not mon.is_dead:
						mon.taunt(p, 8.0)
				await _wait(5.5)
			else:
				await _wait(2.5)
			p.hp = p.max_hp
		# Close up by a hole's edge (or the far end in the plain rectangle).
		var near := far
		if not main.map.room_holes.is_empty():
			var h: Rect2 = main.map.room_holes[0]
			near = main.map.open_point(Vector2(clampf(c.x, h.position.x, h.end.x), h.end.y + 90.0), 40.0)
		p.global_position = near
		p.set_camera_limits(main.map.bounds)
		p.camera.zoom = Vector2(1.6, 1.6)
		p.camera.reset_smoothing()
		await _wait(2.6)
		print("JOURNEY shape %s done at %s" % [str(e[0]), _clock()])
	MapBuilder.force_shape = ""
	_say("")
	await _wait(0.5)
	print("JOURNEY DONE room shapes, %s long" % _clock())
	get_tree().quit(0)


## Every tower area's floor and traps in the sprite look: no monsters, you
## standing in the middle, then near the bottom, while the traps go off.
func _floors_show() -> void:
	Settings.hero_style = "sprites"
	main.hooded_in_tests = false
	main.story_in_tests = false
	Game.demo = false
	Game.change_job("swordsman")
	Game.level = maxi(Game.level, 30)
	Game.changed.emit()
	Player.film_no_death = true
	for b in Biomes.LIST.size():
		Game.tower_floor = b * 10 + 8
		await main.change_map("tower", "start")
		await _wait(0.3)
		for n in get_tree().get_nodes_in_group("enemies"):
			(n as Node).queue_free()
		var p: Player = main.player
		_say("Floors %d-%d: %s" % [b * 10 + 1, b * 10 + 10, str(Biomes.LIST[b]["name"])])
		# The whole floor, then close by two different kinds of trap.
		var spots: Array = [[Vector2(650.0, 470.0), 1.05]]
		var seen := {}
		for n in get_tree().get_nodes_in_group(Hazard.GROUP):
			var hz := n as Hazard
			if hz.kind == "gust" or seen.has(hz.kind) or spots.size() >= 3:
				continue
			seen[hz.kind] = true
			var at: Vector2 = hz.global_position
			if hz.kind == "firejet" or hz.kind == "saw" or hz.kind == "lava":
				at += hz.dir * minf(140.0, hz.length * 0.5)
			var toward := (Vector2(650.0, 480.0) - at).normalized()
			spots.append([at + toward * 90.0 + Vector2(0.0, 40.0), 1.8])
		if spots.size() < 3:
			spots.append([Vector2(430.0, 600.0), 1.8])
		for spot in spots:
			var sp: Array = spot
			p.global_position = sp[0]
			p.camera.zoom = Vector2(float(sp[1]), float(sp[1]))
			p.facing = Vector2.DOWN
			p.camera.reset_smoothing()
			await _wait(2.8)
			p.hp = p.max_hp
		print("JOURNEY floors %s done at %s" % [str(Biomes.LIST[b]["name"]), _clock()])
	_say("")
	await _wait(0.5)
	print("JOURNEY DONE tower floors, %s long" % _clock())
	get_tree().quit(0)


func _monster_show() -> void:
	Settings.hero_style = "sprites"
	Game.change_job("swordsman")
	Game.level = maxi(Game.level, 30)
	Game.changed.emit()
	Game.tower_floor = 3
	await main.change_map("tower", "start")
	await _wait(0.5)
	for n in get_tree().get_nodes_in_group("enemies"):
		(n as Node).queue_free()
	await _wait(0.3)
	var p: Player = main.player
	var zoom_was := p.camera.zoom
	var c: Vector2 = main.map.bounds.get_center()
	var kinds := ["mochi", "twin_mochi", "mochi_bit", "fire_mochi", "thornling", "buzzbee", "hopkin", "shroomp",
		"pebblet", "cactling", "clackle", "wisp", "nightwing", "skelly_pup", "ember_imp"]
	var lineup: Array = []
	# Two rows in front of you, King Mochi behind them.
	for i in kinds.size():
		var front := i < 8
		var col := float(i if front else i - 8)
		var at: Vector2 = c + Vector2(-175.0 + 50.0 * col + (0.0 if front else 25.0), 60.0 if front else 10.0)
		var m: Monster = main._smoke_spawn(str(kinds[i]), at)
		m.on_show = true
		m.provoked = false
		lineup.append(m)
	var king: Monster = main._smoke_spawn("king_mochi", c + Vector2(0.0, -95.0))
	king.on_show = true
	king.provoked = false
	lineup.append(king)
	p.global_position = c + Vector2(0.0, 105.0)
	p.facing = Vector2.UP
	p.camera.zoom = Vector2(1.7, 1.7)
	p.camera.reset_smoothing()
	_say("Sprites: all the monsters")
	await _wait(4.5)
	# Close up, left to right.
	p.camera.zoom = Vector2(2.7, 2.7)
	for x in [-125.0, 25.0, 160.0]:
		p.global_position = c + Vector2(float(x), 92.0)
		p.camera.reset_smoothing()
		await _wait(3.2)
	# King Mochi up close, crown and all.
	p.camera.zoom = Vector2(2.1, 2.1)
	p.global_position = c + Vector2(-70.0, -55.0)
	p.camera.reset_smoothing()
	_say("Sprites: King Mochi")
	await _wait(3.0)
	# A fight, at normal distance.
	p.camera.zoom = zoom_was
	p.global_position = c + Vector2(0.0, 150.0)
	p.camera.reset_smoothing()
	_say("Sprites: a fight")
	Player.film_no_death = true
	for m in lineup:
		if is_instance_valid(m):
			var mm: Monster = m
			if mm.kind == "king_mochi" or mm.kind in ["mochi", "hopkin", "buzzbee", "skelly_pup", "fire_mochi", "shroomp"]:
				mm.on_show = false
				mm.provoked = true
			else:
				mm.queue_free()
	var t := 0.0
	while t < 16.0:
		var near: Node2D = null
		var bd := 99999.0
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Monster
			if e != null and not e.is_dead and e.global_position.distance_to(p.global_position) < bd:
				bd = e.global_position.distance_to(p.global_position)
				near = e
		if near == null:
			break
		var dir := (near.global_position - p.global_position).normalized()
		if bd > 55.0:
			Game.touch_move = dir
		else:
			Game.touch_move = Vector2.ZERO
			p.facing = dir
			p.attack_cd = 0.0
			p._basic_attack()
		await _wait(0.35)
		t += 0.35
	Game.touch_move = Vector2.ZERO
	_say("")
	await _wait(1.0)
	print("JOURNEY DONE monster show, %s long" % _clock())
	get_tree().quit(0)


## Objects in the sprite look: the town's trees, crates, barrels and signs;
## tower scenery; and explosive barrels going off in a chain.
## A tower run in the sprite look: a few floors with each class, Brann and
## Sena along (Kit instead of Sena for the Acolyte), through the biomes with
## each kind of tower object.
## The camera zoom held during the sprite-look tower run (0 = the game's own).
var _hold_zoom := 0.0
const TOWER_PLAN := [["swordsman", [3, 6]], ["mage", [33, 45]], ["archer", [55, 65, 75]],
	["acolyte", [115, 125]], ["thief", [135, 155, 165]]]
## The Ashen Banner in the sprite look: floor 10 (Garrick, Wren, Ilse), floor
## 30 (Vey and Dorran too) and floor 200, where Marshal Corvin joins them.
const BANNER_PLAN := [["swordsman", [10]], ["archer", [30]], ["thief", [200]]]


func _tower_show(plan: Array) -> void:
	main.story_in_tests = false
	Game.demo = false
	sim = BannerSim.new()
	sim.main = main
	add_child(sim)
	_setup_tower_bot()
	main.hooded_in_tests = false
	Settings.hero_style = "sprites"
	_hold_zoom = 1.7
	for leg in plan:
		var parts: Array = leg
		var job := str(parts[0])
		var floors: Array = parts[1]
		sim.fixed_party = ["brann", "kit"] if job == "acolyte" else ["brann", "sena"]
		var card := "%s, with %s" % [str(Data.job(job)["name"]), " and ".join(_party_names())]
		_card_soon(card, 1.0)
		for fv in floors:
			var f := int(fv)
			var banner := f % 10 == 0
			sim.rng.seed = hash(["sprites", f])
			sim.rebirth_boost = boost_for(f, BOOST_TOP)
			sim.time_cap = 40.0 if banner else BANNER_CAP
			Fx.base_scale = BANNER_SPEED if banner else 1.0
			_say("Floor %d: the Ashen Banner (1.5x speed)" % f if banner else "Floor %d" % f)
			await sim._fight(job, f, "party")
			Fx.base_scale = 1.0
			Engine.time_scale = 1.0
			print("JOURNEY floor %d %s %s %.1fs, video at %s" % [f, job, sim.last_result, float(sim.last_line.get("time", 0.0)), _clock()])
			await _wait(1.0)
			await _until_quiet(1.0, 30.0)
	_say("")
	await _wait(0.5)
	print("JOURNEY DONE tower show, %s long" % _clock())
	get_tree().quit(0)


## The five classes from their animation sheets (standing, running, walking
## away, attacking, rolling, getting hit), then Brann, Sena and Kit.
func _jobs_show() -> void:
	Game.level = maxi(Game.level, 30)
	Game.tutorial_step = 99
	Game.party = []
	Settings.hero_style = "sprites"
	Player.film_no_death = true
	for j in ["swordsman", "mage", "archer", "acolyte", "thief"]:
		var job_id := str(j)
		Game.change_job(job_id)
		Game.changed.emit()
		await main.change_map("town", "start")
		await _wait(0.4)
		var p: Player = main.player
		p.camera.zoom = Vector2(2.6, 2.6)
		p.global_position = Vector2(700.0, 640.0)
		p.facing = Vector2.RIGHT
		p.camera.reset_smoothing()
		var nm := str(Data.JOBS[job_id]["name"])
		_say("%s: standing" % nm)
		await _wait(1.4)
		_say("%s: running" % nm)
		for mv in [Vector2.RIGHT, Vector2.LEFT]:
			Game.touch_move = (mv as Vector2) * 0.9
			await _wait(0.9)
		_say("%s: walking away" % nm)
		Game.touch_move = Vector2.UP * 0.6
		await _wait(0.9)
		Game.touch_move = Vector2.DOWN * 0.6
		await _wait(0.5)
		Game.touch_move = Vector2.ZERO
		p.facing = Vector2.RIGHT
		_say("%s: attacking" % nm)
		for k in 3:
			p.attack_cd = 0.0
			p._basic_attack()
			await _wait(0.5)
		_say("%s: rolling, then getting hit" % nm)
		p.sp = 999.0
		p._try_roll(Vector2.RIGHT)
		await _wait(0.8)
		p.flash = 1.0
		await _wait(0.9)
	# Brann, Sena and Kit in town, then fighting two at a time.
	Game.change_job("swordsman")
	Game.changed.emit()
	await main.change_map("town", "start")
	await _wait(0.4)
	var hero: Player = main.player
	var spots := [[Vector2(525.0, 400.0), Vector2.LEFT, "Brann, the shield knight"],
		[Vector2(705.0, 350.0), Vector2.RIGHT, "Sena, the wandering cleric"],
		[Vector2(825.0, 575.0), Vector2.RIGHT, "Kit, the forest scout"]]
	for spot in spots:
		var sp: Array = spot
		hero.camera.zoom = Vector2(2.4, 2.4)
		hero.global_position = sp[0]
		hero.facing = sp[1]
		hero.camera.reset_smoothing()
		_say(str(sp[2]))
		await _wait(2.6)
	sim = BannerSim.new()
	sim.main = main
	add_child(sim)
	for pair in [["brann", "sena"], ["kit", "brann"]]:
		var two: Array = pair
		Game.party = two.duplicate()
		await main.change_map("field", "west")
		await _wait(0.8)
		var fighter: Player = main.player
		fighter.camera.zoom = Vector2(1.8, 1.8)
		_say("%s and %s in a fight" % [str(Data.COMPANIONS[str(two[0])]["name"]), str(Data.COMPANIONS[str(two[1])]["name"])])
		await _fight_here(10.0, false)
	_say("")
	await _wait(0.5)
	print("JOURNEY DONE jobs show, %s long" % _clock())
	get_tree().quit(0)


func _town_show() -> void:
	Game.change_job("swordsman")
	Game.level = maxi(Game.level, 30)
	Game.tutorial_step = 99
	Game.changed.emit()
	Player.film_no_death = true
	# Before: the town square drawn in code.
	Settings.hero_style = "classic"
	await main.change_map("town", "start")
	await _wait(0.5)
	var p: Player = main.player
	p.camera.zoom = Vector2(1.6, 1.6)
	# Before and after: the top of the square, then the bottom.
	for half in [Vector2(640.0, 330.0), Vector2(540.0, 640.0)]:
		for look in ["classic", "sprites"]:
			Settings.hero_style = str(look)
			_redraw_map()
			p.global_position = half
			p.facing = Vector2.RIGHT
			p.camera.reset_smoothing()
			_say("Before: drawn in code" if look == "classic" else "After: pixel art, townsfolk and animals too")
			await _wait(1.6)
			Game.touch_move = Vector2.RIGHT * 0.6
			await _wait(1.6)
			Game.touch_move = Vector2.ZERO
			await _wait(0.6)
	# Brann, Sena and Kit in town, waiting to be asked along.
	var spots := [[Vector2(525.0, 400.0), Vector2.LEFT, "Brann, the shield knight", 2.2],
		[Vector2(705.0, 350.0), Vector2.RIGHT, "Sena, the wandering cleric", 2.2],
		[Vector2(825.0, 575.0), Vector2.RIGHT, "Kit, the forest scout", 2.2]]
	for spot in spots:
		var sp: Array = spot
		p.camera.zoom = Vector2.ONE * float(sp[3])
		p.global_position = sp[0]
		p.facing = sp[1]
		p.camera.reset_smoothing()
		_say(str(sp[2]))
		await _wait(3.0)
	# Then in a fight in Mochi Meadow, two at a time (the party holds two).
	sim = BannerSim.new()
	sim.main = main
	add_child(sim)
	for pair in [["brann", "sena"], ["kit", "brann"]]:
		var two: Array = pair
		Game.party = two.duplicate()
		await main.change_map("field", "west")
		await _wait(0.8)
		var hero: Player = main.player
		hero.camera.zoom = Vector2(1.5, 1.5)
		_say("%s and %s in a fight" % [str(Data.COMPANIONS[str(two[0])]["name"]), str(Data.COMPANIONS[str(two[1])]["name"])])
		await _fight_here(10.0, false)
	_say("")
	await _wait(0.5)
	print("JOURNEY DONE town show, %s long" % _clock())
	get_tree().quit(0)


func _redraw_map() -> void:
	# Objects draw once: redraw them after the look changes.
	var ents: Node = main.map.entities
	for c in ents.get_children():
		if c is CanvasItem:
			(c as CanvasItem).queue_redraw()
	main.map.ground.refresh_look()


func _props_show() -> void:
	Settings.hero_style = "sprites"
	Game.change_job("swordsman")
	Game.level = maxi(Game.level, 30)
	Game.tutorial_step = 99
	Game.changed.emit()
	Player.film_no_death = true
	# The town again, now built in the sprite look.
	await main.change_map("town", "start")
	await _wait(0.5)
	var p: Player = main.player
	var zoom_was := p.camera.zoom
	p.camera.zoom = Vector2(1.9, 1.9)
	var spots := [[Vector2(700.0, 300.0), "Sprites: trees"], [Vector2(560.0, 760.0), "Sprites: crates and barrels"],
		[Vector2(1040.0, 470.0), "Sprites: a sign"], [Vector2(230.0, 330.0), "Sprites: trees"]]
	for sp in spots:
		var spot: Array = sp
		p.global_position = spot[0]
		p.camera.reset_smoothing()
		_say(str(spot[1]))
		await _wait(1.2)
		Game.touch_move = Vector2.RIGHT * 0.6
		await _wait(1.0)
		Game.touch_move = Vector2.LEFT * 0.6
		await _wait(1.0)
		Game.touch_move = Vector2.ZERO
		await _wait(0.6)
	# Tower scenery, in a row.
	Game.tower_floor = 3
	await main.change_map("tower", "start")
	await _wait(0.5)
	for n in get_tree().get_nodes_in_group("enemies"):
		(n as Node).queue_free()
	# A new map means a new hero node.
	p = main.player
	p.camera.zoom = Vector2(1.9, 1.9)
	var c: Vector2 = main.map.bounds.get_center()
	var row := [["mushroom", 1.0], ["crystal", 1.0], ["bones", 1.0], ["pillar", 1.0], ["rock", 1.0]]
	for i in row.size():
		var it: Array = row[i]
		main.map.add_prop(str(it[0]), c + Vector2(-140.0 + 70.0 * float(i), 20.0), float(it[1]))
	# The scenery still drawn the old way, at hero height too.
	var old := ["lavarock", "ice", "sandstone", "thornbush", "cog", "cloud", "coral"]
	for i in old.size():
		main.map.add_prop(str(old[i]), c + Vector2(-210.0 + 70.0 * float(i), -70.0))
	p.global_position = c + Vector2(0.0, 90.0)
	p.facing = Vector2.UP
	p.camera.reset_smoothing()
	_say("Tower objects, as tall as the hero")
	await _wait(5.0)
	# Explosive barrels: hit one, step back, and they go off in a chain.
	var b0: Vector2 = c + Vector2(0.0, 230.0)
	for off in [Vector2.ZERO, Vector2(80.0, -10.0), Vector2(160.0, 5.0)]:
		var b := Barrel.new()
		b.setup_barrel(b0 + off)
		main.map.entities.add_child(b)
	for off in [Vector2(70.0, 50.0), Vector2(140.0, -60.0), Vector2(200.0, 60.0)]:
		var m: Monster = main._smoke_spawn("mochi", b0 + off)
		m.on_show = true
	p.global_position = b0 + Vector2(-40.0, 0.0)
	p.facing = Vector2.RIGHT
	p.camera.reset_smoothing()
	_say("Sprites: explosive barrels")
	await _wait(2.0)
	p.attack_cd = 0.0
	p._basic_attack()
	await _wait(0.3)
	Game.touch_move = Vector2.LEFT
	await _wait(0.9)
	Game.touch_move = Vector2.ZERO
	await _wait(3.0)
	p.camera.zoom = zoom_was
	_say("")
	await _wait(1.0)
	print("JOURNEY DONE props show, %s long" % _clock())
	get_tree().quit(0)


func _style_moves(p: Player) -> void:
	# Standing: the hands bob.
	await _wait(1.4)
	# Walk a square.
	for d in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		Game.touch_move = d
		await _wait(0.9)
	Game.touch_move = Vector2.ZERO
	await _wait(0.4)
	# Attack to the right, then down-left.
	for dir in [Vector2.RIGHT, Vector2.RIGHT, Vector2.RIGHT, Vector2(-0.7, 0.7)]:
		if not is_instance_valid(p):
			return
		p.facing = dir
		p.attack_cd = 0.0
		p._basic_attack()
		await _wait(0.5)
	# Roll there and back.
	p.sp = 999.0
	p._try_roll(Vector2.RIGHT)
	await _wait(0.7)
	p._try_roll(Vector2.LEFT)
	await _wait(0.9)
	# Taking a hit.
	p.flash = 1.0
	await _wait(0.8)


## Defeats everyone on the floor (Banner included), as if you had won.
func _clear_floor() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e != null and is_instance_valid(e) and not e.is_dead:
			e.hp = 0.0
			e.die()


# ---------------------------------------------------------------- soak runs

var _soak_start := 0
var _errors_printed := {}


## Long test runs (Soak.HOURS on Android emulators): plays the start and the
## tower chapters over and over, with the menus, saving, the title screen and
## Continue in between, and prints how the game is holding up every minute.
func soak(hours: float) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	sim = BannerSim.new()
	sim.main = main
	add_child(sim)
	main.story_in_tests = true
	Game.demo = false
	Settings.hints = true
	_soak_start = Time.get_ticks_msec()
	var beat := Timer.new()
	beat.wait_time = 60.0
	beat.process_mode = Node.PROCESS_MODE_ALWAYS
	beat.timeout.connect(_soak_status)
	add_child(beat)
	beat.start()
	await _wait(2.0)
	_soak_status()
	var end := _soak_start + int(hours * 3600000.0)
	var lap := 0
	while Time.get_ticks_msec() < end:
		var chapter := lap % CHAPTERS.size()
		lap += 1
		print("SOAK lap %d at %s: %s" % [lap, _soak_clock(), "the start" if chapter == 0 else "floors %d-%d" % [int(CHAPTERS[chapter][0]), int(CHAPTERS[chapter][1])]])
		if chapter == 0:
			await _chapter_start()
		else:
			await _chapter_tower(chapter)
		Fx.base_scale = 1.0
		Engine.time_scale = 1.0
		await _soak_extras()
	_soak_status()
	print("SOAK DONE after %d laps, %s" % [lap, _soak_clock()])
	get_tree().quit(0)


## Between laps: every menu tab, then save, back to the title, and Continue.
func _soak_extras() -> void:
	await _until_quiet(1.0, 60.0)
	main.open_menu()
	for t in ["status", "skills", "bag", "album", "settings", "help"]:
		if Game.feature_open(t):
			main.menu._set_tab(t)
			await _wait(0.6)
			main.menu._scroll.scroll_vertical = 400
			await _wait(0.4)
	main.close_menu()
	await _wait(0.5)
	Game.save_game()
	main._back_to_title()
	await _wait(2.5)
	main._start(true)
	await _until_quiet(1.5, 60.0)
	print("SOAK extras done at %s: menus, save, title, continue" % _soak_clock())


func _soak_clock() -> String:
	var s := (Time.get_ticks_msec() - _soak_start) / 1000
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


## Every minute: where the game is, frame rate, nodes, memory; and any error
## it noticed since the last time.
func _soak_status() -> void:
	var where := str(main.where_now()) if main.has_method("where_now") else "?"
	print("SOAK status %s | %s" % [_soak_clock(), CrashTrail.status(where)])
	ErrorLog.flush()
	for e in ErrorLog.entries:
		var d: Dictionary = e
		var key := str(d.get("key", ""))
		var n := int(d.get("count", 1))
		if int(_errors_printed.get(key, 0)) != n:
			_errors_printed[key] = n
			print("SOAK error: " + ErrorLog.describe(d, true).replace("\n", " | "))


# ---------------------------------------------------------------- reading windows

func _process(delta: float) -> void:
	var real := delta / maxf(0.01, Engine.time_scale)
	# The tower run in the sprite look: hold the camera closer.
	if _hold_zoom > 0.0 and is_instance_valid(main.player):
		main.player.camera.zoom = Vector2(_hold_zoom, _hold_zoom)
	# The opening: walk to Mira's lantern, only while the game asks for it.
	if not _steering:
		Game.touch_move = (main.opening_walk_target - main.player.global_position).normalized() if main.opening_walk_target != Vector2.ZERO and is_instance_valid(main.player) else Game.touch_move
	if main.opening_walk_target == Vector2.ZERO and _was_walking:
		Game.touch_move = Vector2.ZERO
	_was_walking = main.opening_walk_target != Vector2.ZERO
	var d: DialogBox = main.dialog
	# The name in the opening, typed a letter at a time.
	if d != null and d.is_open and d.entry.visible and _read > 0.9 and d.entry.text.length() < PREVIEW_NAME.length():
		_type_t += real
		if _type_t >= 0.13:
			_type_t = 0.0
			d.entry.text = PREVIEW_NAME.substr(0, d.entry.text.length() + 1)
	if d == null or not d.is_open:
		_read = 0.0
		if _seen != "":
			_seen = ""
			if _caption.text != _cap_before and DIALOG_CAPTIONS.values().has(_caption.text):
				_caption.text = _cap_before
		return
	var key := d.title_lbl.text + "|" + d.body_lbl.text
	if key != _seen:
		_seen = key
		_read = 0.0
		if DIALOG_CAPTIONS.has(d.title_lbl.text):
			_cap_before = _caption.text
			_caption.text = str(DIALOG_CAPTIONS[d.title_lbl.text])
	_read += real
	if _read >= _read_time(d):
		_read = 0.0
		_seen = ""
		_answer(d)


## Long enough to read: a couple of seconds, plus time for the words.
func _read_time(d: DialogBox) -> float:
	var n := d.body_lbl.text.length()
	if d.entry.visible:
		return 3.6
	if d.title_lbl.text == "Guild Master Lio":
		return 9.0
	return clampf(1.8 + float(n) / 30.0, 2.5, 9.0)


func _answer(d: DialogBox) -> void:
	var buttons: Array = []
	for b in d.options_box.get_children():
		if b is Button and not (b as Button).disabled:
			buttons.append(b)
	if buttons.is_empty():
		d.close()
		return
	var pick: Button = _preferred(buttons)
	print("JOURNEY window \"%s\": %s" % [d.title_lbl.text, pick.text])
	pick.pressed.emit()


func _preferred(buttons: Array) -> Button:
	for want in PREFER:
		for b in buttons:
			if str((b as Button).text).find(str(want)) >= 0:
				return b as Button
	return buttons[0] as Button


# ---------------------------------------------------------------- chapter 0

func _chapter_start() -> void:
	Game.delete_save()
	_say("The title screen  (full game, v%s)" % str(ProjectSettings.get_setting("application/config/version")))
	await _wait(5.0)
	_say("")
	main._start(false)
	# The opening scene, then picking a first job.
	await _until_quiet(2.0, 240.0)
	_say("The tutorial")
	await _walk_to(Vector2(720.0, 520.0))
	await _walk_to(Vector2(600.0, 440.0))
	await _until_step(1, 3.0)
	var p: Player = main.player
	p._basic_attack()
	await _until_step(2, 2.0)
	p._try_roll(Vector2.RIGHT)
	await _until_step(3, 2.0)
	if Game.tutorial_step == 3:
		_use_first_skill()
		await _until_step(4, 1.5)
		if Game.tutorial_step == 3:
			# No skill yet: learn the job's first one, then use it.
			Game.learn_skill(str(BannerSim.SKILLS[Game.job][0][0]))
			await _wait(0.3)
			_use_first_skill()
	await _until_step(4, 2.0)
	await _wait(0.8)
	main.open_menu()
	await _wait(1.5)
	_say("Spending stat points, then learning a skill")
	await _spend_points(0.25)
	await _wait(1.0)
	main.menu._set_tab("skills")
	await _wait(1.2)
	var first := str(BannerSim.SKILLS[Game.job][0][0])
	if Game.skill_rank(first) < 1:
		Game.learn_skill(first)
	await _wait(2.0)
	main.close_menu()
	await _until_step(6, 2.0)
	_say("Elder Mira gives the first quest")
	await _talk("elder")
	_say("Brann joins the party")
	await _talk("brann")
	_say("Off to Mochi Meadow")
	await _walk_to(Vector2(1195.0, 470.0), 16.0)
	await _until_map("field", 6.0)
	if main.map == null or main.map.map_id != "field":
		await main.change_map("field", "west")
	await _until_quiet(1.0, 20.0)
	_say("Mochi Meadow")
	await _fight_here(50.0, false)
	_say("Fast-forward: a few more minutes in the Meadow, up to level 6")
	await _wait(1.5)
	while Game.level < 6:
		Game.gain_xp(Game.xp_to_next() - Game.xp)
		await _wait(0.6)
	await _spend_points(0.05)
	await _wait(2.0)
	_say("The Grove of the King")
	await main.change_map("grove", "south")
	await _until_quiet(1.0, 20.0)
	_say("King Mochi, with Brann")
	await _fight_here(300.0, true)
	_say("")
	# The hooded figure watches, then "Chapter 1 complete!" opens.
	if main.player != null and is_instance_valid(main.player):
		main.player.invuln = 30.0
	await _wait(HoodedWatcher.STAY + 2.0)
	await _until_quiet(2.0, 60.0)
	_say("Back to Tansybrook: Elder Mira's reward, then Vex opens the tower")
	await main.change_map("town", "east")
	await _until_quiet(1.0, 20.0)
	await _talk("elder")
	await _talk("keeper")
	_say("Into the Nether Tower")
	await _walk_to(Vector2(140.0, 470.0), 16.0)
	await _until_map("tower", 6.0)
	await _wait(3.0)


# ---------------------------------------------------------------- chapters 1-5

func _chapter_tower(n: int) -> void:
	var from := int(CHAPTERS[n][0])
	var to := int(CHAPTERS[n][1])
	var job := str(JOBS[n])
	_setup_tower_bot()
	# An acolyte heals, so she brings Kit to hit things.
	sim.fixed_party = ["brann", "kit"] if job == "acolyte" else ["brann", "sena"]
	var job_name := str(Data.job(job)["name"])
	var card := "Floors %d to %d\nas a %s, with %s" % [from, to, job_name, " and ".join(_party_names())]
	if to > 80:
		card += "\ncarrying stats from past lives (rebirth)"
	for f in range(from, to + 1):
		var banner := f % 10 == 0
		sim.rng.seed = hash(["journey", f])
		sim.rebirth_boost = boost_for(f, BOOST_TOP)
		Fx.base_scale = BANNER_SPEED if banner else 1.0
		_say("Ashen Banner, floor %d  (1.5x speed)" % f if banner else "")
		if f == from:
			_card_soon(card, 1.2)
		await sim._fight(job, f, "party")
		Fx.base_scale = 1.0
		Engine.time_scale = 1.0
		print("JOURNEY floor %d %s %.1fs, video at %s" % [f, sim.last_result, float(sim.last_line.get("time", 0.0)), _clock()])
		if sim.last_result == "won":
			_say("")
			await _wait(3.0 if banner else 1.2)
		elif banner:
			_say("Cut: this Banner fight ran long, so the video moves on")
			await _wait(2.5)
			_say("")
		else:
			_say("")
		# Story pages, the floor 50 scene and trips to town.
		await _until_quiet(1.0, 120.0)
	if to >= GameMap.TOWER_TOP_FLOOR:
		_card_soon("Floor 200: the top of the Nether Tower", 0.0)
		await _wait(6.0)


## The rebirth bonus for floor [param f] when it reaches [param top] by
## floor 200: nothing up to floor 80, then growing steadily.
static func boost_for(f: int, top: float) -> float:
	return top * clampf(float(f - 80) / 120.0, 0.0, 1.0)


## Tries every Banner floor from 90 to 200 with a rebirth bonus that reaches
## [param top] at floor 200, to choose the video's bonus.
func _calibrate(top: float) -> void:
	_setup_tower_bot()
	for f in range(90, 201, 10):
		var n := clampi((f - 1) / 40 + 1, 1, 5)
		var job := str(JOBS[n])
		sim.fixed_party = ["brann", "kit"] if job == "acolyte" else ["brann", "sena"]
		sim.rebirth_boost = boost_for(f, top)
		sim.rng.seed = hash(["journey", f])
		await sim._fight(job, f, "party")
		print("JOURNEY calib top %.1f floor %d %s boost %.2f %s %.1fs" % [top, f, job, sim.rebirth_boost, sim.last_result, float(sim.last_line.get("time", 0.0))])
		await _until_quiet(1.0, 120.0)


func _setup_tower_bot() -> void:
	main.hooded_in_tests = true
	Player.film_no_death = true
	sim.journey = true
	sim.style = "good"
	sim.hp_floor = 0.3
	sim.floor_cap = FLOOR_CLIP
	sim.time_cap = BANNER_CAP
	main.title.visible = false
	main.on_title = false
	Game.in_game = true


func _party_names() -> Array:
	var names: Array = []
	for cid in sim.fixed_party:
		names.append(str(Data.COMPANIONS[str(cid)]["name"]))
	return names


# ---------------------------------------------------------------- helpers

func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


## Waits until no window, scene or map change has been going on for [param quiet] seconds.
func _until_quiet(quiet: float, cap: float) -> void:
	var calm := 0.0
	var t := 0.0
	while calm < quiet and t < cap:
		await get_tree().process_frame
		var dt := get_process_delta_time() / maxf(0.01, Engine.time_scale)
		t += dt
		if main.dialog.is_open or main.cutscene or main.changing or main.menu.is_open or main.opening:
			calm = 0.0
		else:
			calm += dt


func _until_step(step: int, cap: float) -> void:
	var t := 0.0
	while Game.tutorial_step < step and t < cap:
		await get_tree().process_frame
		t += get_process_delta_time()


func _until_map(id: String, cap: float) -> void:
	var t := 0.0
	while t < cap:
		if not main.changing and main.map != null and is_instance_valid(main.map) and main.map.map_id == id:
			return
		await get_tree().process_frame
		t += get_process_delta_time()


func _walk_to(to: Vector2, cap: float = 12.0) -> void:
	var t := 0.0
	var still := 0.0
	var last := Vector2.ZERO
	while t < cap:
		await get_tree().physics_frame
		if get_tree().paused:
			continue
		var p: Player = main.player
		if p == null or not is_instance_valid(p) or main.changing:
			break
		if p.global_position.distance_to(to) <= 16.0:
			break
		Game.touch_move = (to - p.global_position).normalized()
		t += 1.0 / 60.0
		still += 1.0 / 60.0
		if still >= 1.0:
			if p.global_position.distance_to(last) < 10.0:
				# Stuck on something: hop a little closer.
				p.global_position += (to - p.global_position).normalized() * 24.0
			last = p.global_position
			still = 0.0
	Game.touch_move = Vector2.ZERO


## Walks up to someone in town and talks to them; waits for the talk to end.
func _talk(npc_id: String) -> void:
	var npc: Npc = main._find_npc(npc_id)
	if npc == null:
		return
	await _walk_to(npc.global_position + Vector2(0.0, 44.0))
	await _wait(0.3)
	main.interact(npc)
	await _until_quiet(1.2, 60.0)


func _use_first_skill() -> void:
	var p: Player = main.player
	if p == null or not is_instance_valid(p):
		return
	var ids := p.skill_ids()
	if ids.size() > 0 and str(ids[0]) != "":
		p.use_skill(str(ids[0]), "skill_1")


## Spends stat points like the bot's characters: mostly the job's main stat,
## then VIT, then a second stat.
func _spend_points(gap: float) -> void:
	var main_key := str(Data.job(Game.job)["atk_stat"])
	var second := str(BannerSim.SECOND_STAT.get(Game.job, "agi"))
	var i := 0
	while Game.stat_points > 0 and i < 400:
		var key := main_key
		if i % 4 == 2:
			key = "vit"
		elif i % 4 == 3:
			key = second
		Game.raise_stat(key, 1)
		i += 1
		if gap > 0.0:
			await _wait(gap)


## Fights whatever is near with BannerSim's bot, for [param seconds] or (with
## [param until_boss]) until King Mochi is beaten.
func _fight_here(seconds: float, until_boss: bool) -> void:
	sim._plans.clear()
	sim._target = null
	sim.avoid_exit = true
	var t := 0.0
	while t < seconds:
		await get_tree().physics_frame
		if get_tree().paused:
			continue
		var p: Player = main.player
		if p == null or not is_instance_valid(p) or main.changing:
			break
		t += 1.0 / 60.0
		if p.hp < p.max_hp * 0.4:
			p.hp = p.max_hp * 0.4
		sim._bot_step(p, 1.0 / 60.0)
		if until_boss and Game.boss_kills > 0:
			break
	Game.touch_move = Vector2.ZERO


# ---------------------------------------------------------------- captions

func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 50
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	_caption = Label.new()
	_caption.position = Vector2(24.0, 668.0)
	_caption.add_theme_font_size_override("font_size", 24)
	_caption.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override("outline_size", 8)
	_layer.add_child(_caption)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Ui.page_style())
	_card.visible = false
	_layer.add_child(_card)
	_card_text = Label.new()
	_card_text.add_theme_font_size_override("font_size", 30)
	_card_text.add_theme_color_override("font_color", Ui.INK)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_card_text)


func _say(text: String) -> void:
	_caption.text = text
	if text != "":
		print("JOURNEY at %s: %s" % [_clock(), text])


## Where the video is now (it's filmed at 30 frames a second).
func _clock() -> String:
	var s := int(float(Engine.get_process_frames()) / 30.0)
	return "%d:%02d" % [s / 60, s % 60]


## A parchment title card in the middle of the screen for a few seconds.
func _card_soon(text: String, delay: float) -> void:
	await _wait(delay)
	_card_text.text = text
	_card.visible = true
	_card.reset_size()
	var vp := _layer.get_viewport().get_visible_rect().size
	_card.position = Vector2((vp.x - _card.size.x) * 0.5, vp.y * 0.36 - _card.size.y * 0.5)
	_card.modulate.a = 0.0
	var tw := _card.create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.4)
	tw.tween_interval(3.6)
	tw.tween_property(_card, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_card.hide)
