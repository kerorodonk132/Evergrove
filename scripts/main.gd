extends Node
## Runs the game: title screen, map changes, UI, NPC conversations, death and the demo ending.

var world_root: Node2D
var map: GameMap = null
## Where the last map change went (shown by the boss-fight simulation).
var last_change := ""
## The tower floor you were last on (to announce a new biome).
var _last_tower_floor := 0
var player: Player = null
var companions: Array = []
var ui_layer: CanvasLayer
var hud: Hud
var touch: TouchControls
var dialog: DialogBox
var menu: GameMenu
var title: TitleScreen
var fade: ColorRect
var changing := false
var on_title := true
## Set when the last session ended without closing normally (see _check_last_session).
var closed_unexpectedly := false
var last_log_tail := ""
## The last steps the game wrote down before it closed (see CrashTrail).
var last_trail_tail := ""
var last_trail_full := ""
## Why Android says the game closed last time (CrashTrail.android_exits).
var last_exit_info := ""
var autosave_time := 0.0
## Started with command-line arguments (smoke test, benchmark, simulation):
## story scenes stay out of the way unless a test asks for them.
var testing := false
## Errors: gathered into ErrorLog every couple of seconds; the first new one
## of a session gets one quiet note.
var _error_flush := 0.0
var _told_errors := false
var story_in_tests := false
## A test or video that wants the hooded figure's random visits.
var hooded_in_tests := false
## Tests keep every tower floor the whole rectangle unless they set this.
var shapes_in_tests := false
## A story scene is playing: the player can't move or open the menu.
var cutscene := false
const AUTOSAVE_EVERY := 90.0
const RUN_FLAG := "user://running.flag"
## Guided start for new characters: [keyboard text, touch text, touch button to highlight].
const TUTORIAL := [
	["Move with WASD or the arrow keys.", "Drag on the left half of the screen to move.", ""],
	["Attack: press J or left click.", "Tap ATK to attack.", "attack"],
	["Dodge roll: Space. You can't be hurt mid-roll, so roll through red shapes!", "Tap ROLL. You can't be hurt mid-roll, so roll through red shapes!", "dodge"],
	["Use your skill: press U or right click.", "Tap your skill button.", "skill_1"],
	["Open the menu: press Tab or Esc.", "Tap MENU.", "menu"],
	["Spend points in the Status and Skills tabs, then close the menu.", "Spend points in the Status and Skills tabs, then close the menu.", ""],
	["Talk to Elder Mira (the ! above her): walk up and press E.", "Walk up to Elder Mira (the ! above her) and tap TALK.", "interact"],
]
var _tut_last_pos := Vector2.ZERO
var _tut_moved := 0.0


func _ready() -> void:
	add_to_group("main")
	Game.main = self
	# The project is named "Thistlewake Demo" (which also names the save
	# folder, so it stays); the full game's window just says "Thistlewake".
	if Edition.FULL:
		get_window().title = "Thistlewake"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection)
	randomize()

	world_root = Node2D.new()
	world_root.name = "World"
	world_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world_root)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	hud = Hud.new()
	ui_layer.add_child(hud)
	touch = TouchControls.new()
	ui_layer.add_child(touch)
	dialog = DialogBox.new()
	ui_layer.add_child(dialog)
	menu = GameMenu.new()
	ui_layer.add_child(menu)
	title = TitleScreen.new()
	ui_layer.add_child(title)
	fade = ColorRect.new()
	fade.color = Color(0.0, 0.0, 0.0, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(fade)

	Game.toast.connect(hud.add_toast)
	dialog.closed.connect(_on_dialog_closed)
	menu.resume_pressed.connect(close_menu)
	menu.title_pressed.connect(_back_to_title)
	menu.edit_controls_pressed.connect(_edit_controls)
	touch.editing_done.connect(_on_controls_edited)
	title.new_game_pressed.connect(_start.bind(false))
	title.continue_pressed.connect(_start.bind(true))
	title.about_pressed.connect(show_about)
	var test_run := OS.get_cmdline_user_args().size() > 0 or Soak.HOURS > 0.0
	testing = test_run
	CrashTrail.begin(CrashTrail.device_header(Updater.read_local_build()))
	OS.add_logger(ErrorCatcher.new())
	var beat := Timer.new()
	beat.wait_time = CrashTrail.HEARTBEAT
	beat.process_mode = Node.PROCESS_MODE_ALWAYS
	beat.timeout.connect(_heartbeat)
	add_child(beat)
	beat.start()
	if not test_run:
		_check_last_session()
	show_title()
	if not test_run:
		var updater := Updater.new()
		add_child(updater)
		title.updater = updater
		updater.update_found.connect(title.show_update)
		updater.check()
	if Soak.HOURS > 0.0:
		# An Android soak build: the bot plays for hours.
		var jv := JourneyVideo.new()
		jv.main = self
		add_child(jv)
		jv.soak(Soak.HOURS)
		return
	if "--update-selftest" in OS.get_cmdline_user_args():
		_update_selftest()
		return
	if "--edition-check" in OS.get_cmdline_user_args():
		# Used by the build to make sure each export is the version it should be.
		print("EDITION %s top floor %d" % ["demo" if Game.demo else "full", GameMap.top_floor()])
		get_tree().quit(0)
		return
	if "--audio-check" in OS.get_cmdline_user_args():
		# Used by the build to make sure the exported game really contains the audio files.
		var loaded := 0
		for n in Sfx.SOUNDS + Sfx.TRACKS:
			if Sfx._streams.get(n) != null:
				loaded += 1
		print("AUDIO CHECK %d/%d" % [loaded, Sfx.SOUNDS.size() + Sfx.TRACKS.size()])
		get_tree().quit(0)
		return
	if "--smoke-test" in OS.get_cmdline_user_args():
		_smoke_test()
	elif "--bench" in OS.get_cmdline_user_args():
		_bench()
	elif "--town-tour" in OS.get_cmdline_user_args():
		_town_tour()
	elif "--hooded-video" in OS.get_cmdline_user_args():
		_hooded_video()
	elif "--soak" in OS.get_cmdline_user_args():
		_soak()
	elif "--label-shot" in OS.get_cmdline_user_args():
		_label_shot()
	elif "--review-shots" in OS.get_cmdline_user_args():
		_review_shots()
	elif "--hazard-shots" in OS.get_cmdline_user_args():
		_hazard_shots()
	elif "--menu-shots" in OS.get_cmdline_user_args():
		_menu_shots()
	elif "--dialog-shots" in OS.get_cmdline_user_args():
		_dialog_shots()
	elif "--looks-shots" in OS.get_cmdline_user_args():
		_looks_shots()
	elif "--fix-shots" in OS.get_cmdline_user_args():
		_fix_shots()
	elif "--bar-shots" in OS.get_cmdline_user_args():
		_bar_shots()
	elif "--deep-shots" in OS.get_cmdline_user_args():
		_deep_shots()
	elif "--journey-video" in OS.get_cmdline_user_args():
		_journey_video()
	elif "--style-test" in OS.get_cmdline_user_args():
		var sv := JourneyVideo.new()
		sv.main = self
		add_child(sv)
		sv.style_test()
	elif "--story-preview" in OS.get_cmdline_user_args():
		var jv := JourneyVideo.new()
		jv.main = self
		add_child(jv)
		jv.preview_story()
	elif "--banner-sim" in OS.get_cmdline_user_args():
		_banner_sim()


func _process(delta: float) -> void:
	_error_flush += delta
	if _error_flush >= 2.0:
		_error_flush = 0.0
		_flush_errors()
	if on_title or touch.editing:
		return
	_update_tutorial()
	# Save every 90 s of play, so an Android task kill or crash loses very little.
	autosave_time += delta
	if autosave_time >= AUTOSAVE_EVERY and not changing and player != null and not player.is_dead:
		autosave_time = 0.0
		Game.save_game()
	if Input.is_action_just_pressed("toggle_fps"):
		Settings.show_fps = not Settings.show_fps
		Settings.save_settings()
	if Input.is_action_just_pressed("toggle_touch"):
		Game.use_touch = not Game.use_touch
		touch.visible = Game.use_touch and not get_tree().paused and not Game.pad_active
	if Input.is_action_just_pressed("menu"):
		if dialog.is_open:
			dialog.close()
		elif menu.is_open:
			close_menu()
		elif not changing and not cutscene:
			open_menu()
	if not get_tree().paused and not changing and player != null and not player.is_dead:
		Cooking.tick(delta)
		Pets.tick(delta)
	_update_quest()


# ---------------------------------------------------------------- flow

# ---------------------------------------------------------------- guided start

func _update_tutorial() -> void:
	var step := Game.tutorial_step
	if not Settings.hints or step >= TUTORIAL.size() or player == null or not is_instance_valid(player):
		hud.tutorial_text = ""
		touch.highlight = ""
		return
	var done := false
	match step:
		0:
			if not changing:
				_tut_moved += player.global_position.distance_to(_tut_last_pos) if _tut_last_pos != Vector2.ZERO else 0.0
			_tut_last_pos = player.global_position
			done = _tut_moved >= 220.0
		1:
			done = player.swing_time > 0.0
		2:
			done = player.roll_time > 0.0
		3:
			for v in player.skill_cd.values():
				if float(v) > 0.0:
					done = true
		4:
			done = menu.is_open
		5:
			done = not menu.is_open
		6:
			done = dialog.is_open
	if done:
		Game.tutorial_step = step + 1
		Sfx.play("pickup")
		if Game.tutorial_step >= TUTORIAL.size():
			Game.tutorial_step = 99
			Game.check_achievements()
			hud.tutorial_text = ""
			touch.highlight = ""
			Game.toast.emit("Tutorial done! You can replay it or turn hints off in Menu > Settings.", Ui.ACCENT)
			return
		step = Game.tutorial_step
	var t: Array = TUTORIAL[step]
	hud.tutorial_label = "Tutorial %d/%d" % [step + 1, TUTORIAL.size()]
	hud.tutorial_text = _pad_tutorial(step) if Game.pad_active else (str(t[1]) if Game.use_touch and not Game.pad_active else str(t[0]))
	touch.highlight = str(t[2])


# ---------------------------------------------------------------- phone life cycle

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_APPLICATION_PAUSED:
			# Phone home button / app switcher: save, and pause behind the menu.
			CrashTrail.note("app paused")
			_save_if_playing()
			_clear_run_flag()
			if not on_title and not menu.is_open and not dialog.is_open:
				open_menu()
		NOTIFICATION_APPLICATION_RESUMED:
			CrashTrail.note("app resumed")
			_set_run_flag()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_save_if_playing()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save_if_playing()
			_clear_run_flag()


## Where you are, for the crash trail's status lines.
func where_now() -> String:
	if on_title:
		return "title"
	if map == null:
		return "loading"
	if map.map_id == "tower":
		return "tower floor %d" % Game.tower_floor
	return str(map.map_id)


func _heartbeat() -> void:
	CrashTrail.note(CrashTrail.status(where_now()))


## Android back button or back swipe: never quits mid-game, it opens or
## closes the menu instead. On the title screen it leaves the game.
func _on_back() -> void:
	if on_title:
		_clear_run_flag()
		get_tree().quit()
	elif dialog.is_open:
		dialog.close()
	elif menu.is_open:
		close_menu()
	elif not changing:
		open_menu()


func _save_if_playing() -> void:
	if not on_title and Game.in_game and not changing and player != null and not player.is_dead:
		Game.save_game()


func _set_run_flag() -> void:
	var f := FileAccess.open(RUN_FLAG, FileAccess.WRITE)
	if f != null:
		f.store_string(Time.get_datetime_string_from_system())
		f.close()


func _clear_run_flag() -> void:
	if FileAccess.file_exists(RUN_FLAG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_FLAG))


## Errors the game ran into and kept going: saved (ErrorLog). The first new
## one of a session gets one quiet note pointing at Settings > Error log.
func _flush_errors() -> void:
	var fresh := ErrorLog.flush()
	if fresh > 0 and not _told_errors and not on_title and not testing:
		_told_errors = true
		Game.toast.emit("The game hit a snag (it kept going). It's noted in Menu > Settings > Error log, if you'd like to send it.", Color(1.0, 0.8, 0.5))


## If the game didn't close normally last time, keep the end of that session's
## log so the player can show it (and we can see what went wrong).
func _check_last_session() -> void:
	closed_unexpectedly = FileAccess.file_exists(RUN_FLAG)
	if closed_unexpectedly:
		var newest := ""
		var dir := DirAccess.open("user://logs")
		if dir != null:
			for fname in dir.get_files():
				var n := str(fname)
				if n.begins_with("godot") and n.ends_with(".log") and n != "godot.log" and n > newest:
					newest = n
		if newest != "":
			var lines := FileAccess.get_file_as_string("user://logs/" + newest).strip_edges().split("\n")
			var start := maxi(0, lines.size() - 12)
			var tail: Array = []
			for i in range(start, lines.size()):
				tail.append(lines[i].strip_edges().left(110))
			last_log_tail = "\n".join(tail)
		last_trail_tail = CrashTrail.previous_tail(5)
		last_trail_full = CrashTrail.previous_tail(20)
	_set_run_flag()
	if closed_unexpectedly:
		# Asked after the run flag is set, so nothing here can stop the game
		# from starting.
		last_exit_info = CrashTrail.android_exits(2)


func _show_unexpected_close() -> void:
	closed_unexpectedly = false
	var body := "The game closed unexpectedly last time. Your progress is saved every 90 seconds and on every map change.\n\nTap Send crash report to open a ready-made report on GitHub, then press Create there. Or take a screenshot of this."
	if last_exit_info != "":
		body += "\n\n" + last_exit_info.get_slice("\n", 0)
	if last_trail_tail != "":
		body += "\n\nLast steps:\n" + last_trail_tail
	elif last_log_tail != "":
		body += "\n\nEnd of the last log:\n" + last_log_tail
	# The title screen sits above the dialog box; lift the dialog over it (fade stays on top).
	ui_layer.move_child(dialog, ui_layer.get_child_count() - 1)
	ui_layer.move_child(fade, ui_layer.get_child_count() - 1)
	open_dialog("Sorry about that", body, [
		{"text": "Send crash report", "action": _send_crash_report},
		{"text": "OK"},
	])


func _send_crash_report() -> void:
	OS.shell_open(Settings.crash_report_link(last_trail_full, last_log_tail, last_exit_info))


func show_title() -> void:
	on_title = true
	Sfx.play_music("town")
	Game.in_game = false
	get_tree().paused = false
	_clear_world()
	hud.visible = false
	touch.visible = false
	menu.close()
	dialog.visible = false
	dialog.is_open = false
	title.visible = true
	title.refresh()
	if closed_unexpectedly:
		_show_unexpected_close.call_deferred()


func _start(load_save: bool) -> void:
	CrashTrail.note("title: %s" % ("continue" if load_save else "new game"))
	if load_save:
		if not Game.load_game():
			Game.new_game()
		elif Game.loaded_backup != "":
			_toast_later.call_deferred("Your last save was damaged, so your backup was loaded instead. You may have lost a few minutes.", Color(1.0, 0.8, 0.4))
	else:
		Game.new_game()
	title.visible = false
	on_title = false
	Game.in_game = true
	var target_map := Game.current_map
	var spawn := "default"
	if not load_save:
		target_map = "town"
		spawn = "start"
	change_map(target_map, spawn)


func _back_to_title() -> void:
	Game.save_game()
	close_menu()
	show_title()


func _clear_world() -> void:
	Fx.clear_layers()
	Game.boss_ref = null
	Game.rivals.clear()
	for c in world_root.get_children():
		world_root.remove_child(c)
		c.queue_free()
	map = null
	player = null
	companions = []


func change_map(map_id: String, spawn_id: String) -> void:
	if changing:
		return
	changing = true
	last_change = "%s:%s" % [map_id, spawn_id]
	if map_id == "tower_next":
		map_id = "tower"
	elif map_id == "tower_goto":
		# Route portal: spawn_id is "floor:route".
		var parts := spawn_id.split(":")
		Game.tower_floor = clampi(int(parts[0]), 1, GameMap.top_floor())
		if parts.size() > 1:
			Game.tower_route = int(parts[1])
		map_id = "tower"
		spawn_id = "start"
	CrashTrail.note("map -> %s (%s)" % [map_id, spawn_id])
	touch.release_all()
	Sfx.play("portal")
	await _fade_to(1.0)
	# Leaving the floor ends any scene on it.
	var cine := _find_cinema()
	if cine != null:
		cine.skipped = true
	_clear_world()
	map = MapBuilder.build(map_id)
	Sfx.play_music(Sfx.track_for_map(map_id))
	Sfx.set_music_pitch(float(map.biome.get("pitch", 1.0)))
	world_root.add_child(map)
	Fx.set_layers(map.entities, map.ground_fx, map.top_fx)
	Fx.squad = map.squad
	player = Player.new()
	player.position = map.get_spawn(spawn_id)
	map.entities.add_child(player)
	player.set_camera_limits(map.bounds)
	_spawn_party()
	map.spawn_all()
	Game.current_map = map_id
	Game.save_game()
	hud.visible = true
	touch.visible = Game.use_touch and not Game.pad_active
	hud.show_map_name(map.display_name)
	spawn_pet()
	if _story_on():
		FieldBosses.spawn_on(map)
	var first_visit := map_id == "town" and not Game.seen_intro
	if first_visit:
		Game.seen_intro = true
		if Game.tutorial_step >= TUTORIAL.size() or not Settings.hints:
			hud.show_controls_hint()
		if Game.prologue_seen or not _story_on():
			Game.toast.emit("Welcome to Tansybrook! Talk to Elder Mira (the ! above her head).", Ui.ACCENT)
	if map_id == "tower":
		var bname := str(map.biome.get("name", ""))
		var el := str(map.biome.get("element", "neutral"))
		if (map.tower_floor - 1) % 10 == 0 or Biomes.index_for_floor(map.tower_floor) != Biomes.index_for_floor(_last_tower_floor):
			Game.toast.emit("You enter the %s!%s" % [bname, "" if el == "neutral" else " Most monsters here are %s." % el], Color(1.0, 0.85, 0.55))
		_last_tower_floor = map.tower_floor
		Game.toast.emit("Nether Tower floor %d: monsters are level %d. Defeat them all to go up." % [map.tower_floor, map.tower_level], Color(0.8, 0.65, 1.0))
		if map.tower_floor == 1 or Squad.tier_for_floor(map.tower_floor) != Squad.tier_for_floor(map.tower_floor - 1):
			Game.toast.emit(str(Squad.TIER_NAMES[map.squad.tactics]), Color(1.0, 0.75, 0.55))
	if map_id == "hollow":
		Game.toast.emit(str(Squad.TIER_NAMES[1]), Color(1.0, 0.75, 0.55))
	if map_id == "hollow" and Game.level < 6:
		Game.toast.emit("Hollow Woods monsters are level 6-7. Bring potions!", Color(0.6, 0.85, 1.0))
	if map_id == "grove" and Game.level < 5:
		Game.toast.emit("The King is strong. Level 6 and Brann's help are recommended.", Color(1.0, 0.7, 0.5))
	var opening_now := first_visit and not Game.prologue_seen and _story_on()
	if not opening_now:
		await _fade_to(0.0)
	changing = false
	CrashTrail.note("map ready: %s, party %s" % [map.map_id if map != null else "?", str(Game.party)])
	if first_visit:
		if opening_now:
			_cold_open()
		else:
			_job_dialog(true)
	elif map_id == "tower" and map.has_rivals() and _story_on():
		var key := "before_%d" % map.tower_floor
		if Story.BANNER_BEFORE.has(map.tower_floor) and not Game.story.has(key):
			Game.story[key] = true
			_story(Story.BANNER_BEFORE[map.tower_floor])
	if map_id == "tower" and not first_visit and _story_on() and map.tower_floor < 50:
		if map.tower_floor >= 15 and map.tower_floor <= 19 and not Game.story.has("trail_15"):
			_rescue_watch()
		elif map.tower_floor > 10 and map.tower_floor % 10 != 0 and randf() < SIGHTING_CHANCE:
			_sighting()


func _fade_to(alpha: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, 0.35)
	await tw.finished


# ---------------------------------------------------------------- party

func _spawn_party() -> void:
	companions = []
	if map == null or player == null:
		return
	for i in Game.party.size():
		_spawn_companion(str(Game.party[i]), i)


func _spawn_companion(cid: String, party_slot: int) -> void:
	CrashTrail.note("spawn %s (slot %d)" % [cid, party_slot])
	var c := Companion.new()
	c.setup(cid, party_slot)
	c.position = player.position + Vector2(-40.0, -20.0 + 40.0 * float(party_slot))
	map.entities.add_child(c)
	companions.append(c)


## Add a companion to the party (max 2). They leave their spot in town.
func recruit(cid: String) -> void:
	if Game.party.has(cid) or not Data.COMPANIONS.has(cid):
		return
	if Game.party.size() >= Game.MAX_PARTY:
		Game.toast.emit("Your party is full (%d/%d). Send someone back first." % [Game.party.size(), Game.MAX_PARTY], Ui.MUTED)
		return
	CrashTrail.note("recruit %s: start, party %s" % [cid, str(Game.party)])
	# Take the townsperson away first, so the new companion never appears
	# inside their body and the Talk button can't point at someone leaving.
	_remove_town_npc(cid)
	Game.party.append(cid)
	if map != null and is_instance_valid(map) and player != null and is_instance_valid(player):
		_spawn_companion(cid, Game.party.size() - 1)
	Game.toast.emit("%s joined your party!" % str(Data.COMPANIONS[cid]["name"]), Ui.ACCENT)
	Sfx.play("fanfare", 0.0, -4.0)
	CrashTrail.note("recruit %s: stats" % cid)
	Game.changed.emit()
	CrashTrail.note("recruit %s: saving" % cid)
	Game.save_game()
	CrashTrail.note("recruit %s: done" % cid)
	_note_frames_after("recruit " + cid)


## A dialog choice: change the party on the next frame, once the tap that
## chose it has been fully handled, not in the middle of the button's input.
func _recruit_from_dialog(cid: String) -> void:
	CrashTrail.note("recruit %s: chosen in dialog" % cid)
	recruit.call_deferred(cid)


func _swap_from_dialog(out_id: String, in_id: String) -> void:
	CrashTrail.note("swap %s -> %s: chosen in dialog" % [out_id, in_id])
	_swap_companion.call_deferred(out_id, in_id)


## The companion's townsperson leaves: no longer talkable, solid or drawn,
## and freed at the end of the frame.
func _remove_town_npc(cid: String) -> void:
	for n in get_tree().get_nodes_in_group("interactable"):
		var npc := n as Npc
		if npc == null or npc.npc_id != cid:
			continue
		if player != null and is_instance_valid(player) and player.interact_target == npc:
			player.interact_target = null
		npc.remove_from_group("interactable")
		npc.visible = false
		npc.collision_layer = 0
		npc.process_mode = Node.PROCESS_MODE_DISABLED
		npc.queue_free()


## Writes down when the next frames after a change have been drawn, so a
## crash in the graphics driver shows up in the trail as "drawn 0 frames".
func _note_frames_after(what: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	CrashTrail.note("%s: 3 frames drawn" % what)
	for i in 57:
		await RenderingServer.frame_post_draw
	CrashTrail.note("%s: 60 frames drawn" % what)


## Send a companion back to their spot in town.
func dismiss(cid: String) -> void:
	if not Game.party.has(cid):
		return
	CrashTrail.note("dismiss %s" % cid)
	Game.party.erase(cid)
	for c in companions.duplicate():
		var comp := c as Companion
		if comp != null and is_instance_valid(comp) and comp.comp_id == cid:
			comp.queue_free()
			companions.erase(c)
	# Keep the remaining companions' formation slots tidy.
	for i in companions.size():
		var comp2 := companions[i] as Companion
		if comp2 != null and is_instance_valid(comp2):
			comp2.slot = i
	if map != null and map.map_id == "town":
		var ci: Dictionary = Data.COMPANIONS[cid]
		map.add_npc(cid, str(ci["name"]), ci["npc_pos"], ci["color"], ci["hair"])
	Game.toast.emit("%s heads back to town. Recruit them again there any time." % str(Data.COMPANIONS[cid]["name"]), Ui.MUTED)
	Game.changed.emit()
	Game.save_game()


func on_player_died() -> void:
	if Game.current_map == "tower" and Game.rebirth_active and Game.tower_floor > GameMap.POWER_FROM:
		_rebirth_death()
		return
	if Game.current_map == "tower" and Game.boss_fight_active():
		# Losing to the Ashen Banner costs half your gold, every potion you
		# carry, and this stretch of the tower: back to the floor after the
		# last Banner you beat (floor 21 if they beat you on floor 30).
		var lost := Game.gold / 2
		Game.gold -= lost
		for item_id in Game.items.keys():
			if Data.ITEMS.has(item_id) and Data.ITEMS[item_id].has("heal"):
				Game.items[item_id] = 0
		var lost_on := int(map.tower_floor) if map != null else Game.tower_floor
		Game.tower_floor = GameMap.banner_retry_floor(lost_on)
		Game.tower_route = 1
		Game.toast.emit("The Ashen Banner beat you! Lost %d gold and all your potions. Back to floor %d." % [lost, Game.tower_floor], Ui.BAD)
		Cooking.end_meal()
		Game.save_game()
	else:
		Game.toast.emit("You were knocked out! Back to town. No EXP lost.", Ui.BAD)
	await get_tree().create_timer(1.6, false).timeout
	if on_title:
		return
	var d := Game.derived()
	Game.hp = d["max_hp"]
	Game.sp = d["max_sp"]
	change_map("town", "respawn")


# ---------------------------------------------------------------- story

func _story_on() -> bool:
	return not testing or story_in_tests


## Shows story pages one after another ([speaker, text, button]).
func _story(pages: Array) -> void:
	for p in pages:
		var page: Array = p
		var button := str(page[2]) if page.size() > 2 else "Next"
		open_dialog(Story.named(str(page[0])), Story.named(str(page[1])), [{"text": Story.named(button)}])
		await dialog.closed
		if on_title:
			return


## The opening scene: the Ashen Banner passes through Tansybrook on its way
## to the Nether Tower, and knocks you flat. Shows what you're climbing toward.
## [param fade_in]: the screen is black (the opening): set the scene first,
## then fade in, so nothing pops into place.
func _prologue(fade_in: bool = false) -> void:
	Game.prologue_seen = true
	cutscene = true
	touch.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var roles := ["leader", "swordsman", "mage", "priest"]
	# They walk in from the tower gate and stop around you.
	var start: Vector2 = map.spawns.get("start", Vector2(620.0, 590.0))
	var marks := [start + Vector2(-190.0, -20.0), start + Vector2(-135.0, -70.0), start + Vector2(-230.0, 45.0), start + Vector2(-280.0, -40.0)]
	var gate: Vector2 = map.spawns.get("gate", Vector2(60.0, 470.0))
	var total := Rival.share_total(roles)
	# Pim and his cart, in the Banner's road.
	var cart := StoryProps.Cart.new()
	cart.position = start + Vector2(-82.0, -36.0)
	map.entities.add_child(cart)
	var pim := _find_npc("merchant")
	var pim_home := pim.position if pim != null else Vector2.ZERO
	if pim != null:
		pim.position = start + Vector2(-64.0, 24.0)
	var actors: Array = []
	for i in roles.size():
		var r := Rival.new()
		r.setup_rival(str(roles[i]), gate + Vector2(-50.0 * float(i), 24.0 * float(i % 2)), 99, GameMap.TOWER_TOP_FLOOR, total)
		map.entities.add_child(r)
		# Actors, not enemies: no AI, can't be hit, not a boss fight.
		r.process_mode = Node.PROCESS_MODE_DISABLED
		r.remove_from_group("enemies")
		r.remove_from_group("rival")
		Game.rivals.erase(r)
		actors.append(r)
	if fade_in:
		await _fade_to(0.0)
		await _wait(0.6)
	await _move_actors(actors, marks, 2.6)
	await _story(Story.PROLOGUE_ARRIVE)
	if on_title or not is_instance_valid(player):
		return
	# Garrick kicks the cart over.
	Sfx.play("hit")
	Fx.shake(6.0)
	cart.tip()
	await _wait(0.9)
	await _story(Story.PROLOGUE_CART)
	# Wren's "spark": you end up flat on your back.
	if on_title or not is_instance_valid(player):
		return
	Sfx.play("magic")
	Fx.burst(player.global_position + Vector2(0.0, -10.0), Color(1.0, 0.5, 0.2), 70.0, 0.6)
	# The tower's shield catches part of it...
	var shield := StoryProps.Shield.new()
	shield.position = player.position
	map.entities.add_child(shield)
	Fx.shake(14.0)
	await _wait(0.25)
	# ...but not all of it.
	Sfx.play("down")
	_fall(player, true)
	Game.hp = 1.0
	Game.changed.emit()
	await _wait(0.6)
	# For a moment the tower's violet light flickers around you.
	var glow := StoryProps.Glow.new()
	glow.position = player.position
	map.entities.add_child(glow)
	Sfx.play("portal")
	await _wait(StoryProps.Glow.LIFE)
	await _story(Story.PROLOGUE_KNOCKED)
	if on_title or not is_instance_valid(player):
		return
	var exits: Array = []
	for a in actors:
		(a as Rival).face = Vector2.LEFT
		(a as Rival).queue_redraw()
		exits.append(gate + Vector2(-60.0, 0.0))
	await _move_actors(actors, exits, 2.4)
	for a in actors:
		if is_instance_valid(a):
			(a as Node).queue_free()
	await _fall(player, false, 0.45)
	await _story(Story.PROLOGUE_MIRA)
	if is_instance_valid(cart):
		cart.queue_free()
	if pim != null and is_instance_valid(pim):
		pim.position = pim_home
	if on_title or not is_instance_valid(player):
		return
	Game.hp = float(Game.derived()["max_hp"])
	Game.changed.emit()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	cutscene = false
	touch.visible = Game.use_touch and not Game.pad_active
	Game.save_game()
	_job_dialog(true)


## Story actors walk to their marks: legs moving, facing the way they go
## (their own processing is off during a scene, so it's done here).
func _move_actors(actors: Array, to: Array, seconds: float) -> void:
	var tw := create_tween().set_parallel(true)
	for i in actors.size():
		if not is_instance_valid(actors[i]):
			continue
		tw.tween_property(actors[i], "position", to[i], seconds).set_trans(Tween.TRANS_SINE)
		var r := actors[i] as Rival
		if r != null:
			var dir: Vector2 = to[i] - r.position
			r.velocity = dir.normalized() * 100.0
			if absf(dir.x) > 1.0:
				r.face = Vector2(signf(dir.x), 0.0)
	tw.tween_method(_step_actors.bind(actors), 0.0, seconds * 10.0, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished
	for a in actors:
		var r := a as Rival
		if r != null and is_instance_valid(r):
			r.velocity = Vector2.ZERO
			r.queue_redraw()


func _step_actors(phase: float, actors: Array) -> void:
	for a in actors:
		var r := a as Rival
		if r != null and is_instance_valid(r):
			r.walk_phase = phase
			r.queue_redraw()


## Falling over (knocked a little back) or getting up, rather than snapping.
func _fall(who: Node2D, down: bool, secs: float = 0.22) -> void:
	if who == null or not is_instance_valid(who):
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(who, "rotation", PI * 0.5 if down else 0.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if down:
		tw.tween_property(who, "position", who.position + Vector2(18.0, 0.0), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished


## Called by the Ashen Banner when you beat them: their reaction, the first time.
func on_banner_beaten(f: int) -> void:
	var key := "after_%d" % f
	if not _story_on() or Game.story.has(key) or not Story.BANNER_AFTER.has(f):
		return
	if Game.demo and f >= GameMap.top_floor():
		return  # the finale covers the last floor
	Game.story[key] = true
	await get_tree().create_timer(2.0, false).timeout
	if on_title or map == null or not map.is_tower:
		return
	await _story(Story.BANNER_AFTER[f])
	if Story.TRAIL.has(f) and not on_title:
		await _wait(0.5)
		await _hooded_scene(f)


# ---------------------------------------------------------------- the opening

## True from New Game until the Ashen Banner scene is over (for the bots).
var opening := false
## Where the opening wants you to walk (Mira's lantern); ZERO otherwise.
var opening_walk_target := Vector2.ZERO


## The very start: night on the tower road. A voice in the dark, then you
## wake with no memory while a hooded shape watches; you walk to Mira's
## lantern and choose a name. Then "One season later..." and the Ashen
## Banner (_prologue).
func _cold_open() -> void:
	opening = true
	cutscene = true
	hud.visible = false
	touch.release_all()
	touch.visible = false
	fade.color.a = 1.0
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var words := _black_caption(Story.COLD_OPEN_VOICE)
	await _wait(2.6)
	if on_title or not is_instance_valid(player):
		opening = false
		return
	# The tower road at night: dark, with Mira's lantern in the distance.
	var night := CanvasModulate.new()
	night.color = Color(0.2, 0.23, 0.42)
	map.add_child(night)
	var wake := Vector2(110.0, 470.0)
	player.position = wake
	player.rotation = PI * 0.5
	player.camera.reset_smoothing()
	var own := PointLight2D.new()
	own.texture = StoryProps.glow_texture()
	own.texture_scale = 1.3
	own.color = Color(0.62, 0.64, 1.0)
	own.energy = 0.5
	player.add_child(own)
	var lamp := Vector2(470.0, 470.0)
	var mira := _find_npc("elder")
	var mira_home := mira.position if mira != null else Vector2.ZERO
	if mira != null:
		mira.position = lamp
	# The town is asleep: nobody else about.
	var asleep: Array = []
	for n in map.entities.get_children():
		var ci := n as CanvasItem
		if ci == null or n == player or n == mira or not ci.visible:
			continue
		asleep.append([n, n.process_mode])
		ci.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	var lantern := StoryProps.Lantern.new()
	lantern.position = lamp + Vector2(15.0, -6.0)
	map.entities.add_child(lantern)
	var hood := HoodedWatcher.new()
	hood.line = ""
	hood.stay = 60.0
	hood.position = wake + Vector2(-64.0, -46.0)
	map.entities.add_child(hood)
	_drop_caption(words)
	await _fade_to(0.0)
	await _wait(1.2)
	await _fall(player, false, 0.6)
	await _wait(0.4)
	# You walk to the light; behind you, the hooded shape is gone.
	player.process_mode = Node.PROCESS_MODE_INHERIT
	cutscene = false
	touch.visible = Game.use_touch and not Game.pad_active
	var hint := _hint_caption("Walk towards the light.")
	opening_walk_target = lamp + Vector2(-44.0, 0.0)
	var t := 0.0
	while t < 45.0:
		await get_tree().physics_frame
		if on_title or not is_instance_valid(player):
			opening = false
			opening_walk_target = Vector2.ZERO
			return
		var dt := get_physics_process_delta_time()
		t += dt
		# Tests with no one at the controls: walk over by itself.
		if testing and t > 1.5:
			Game.touch_move = (lamp - player.global_position).normalized()
		if is_instance_valid(hood) and player.global_position.distance_to(wake) > 150.0:
			hood.vanish()
		if player.global_position.distance_to(lamp) < 84.0:
			break
	opening_walk_target = Vector2.ZERO
	if testing:
		Game.touch_move = Vector2.ZERO
	_drop_caption(hint)
	if is_instance_valid(hood):
		hood.vanish()
	cutscene = true
	hud.visible = false
	touch.release_all()
	touch.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _story(Story.COLD_OPEN_MIRA)
	if on_title:
		opening = false
		return
	get_tree().paused = true
	Game.hero_name = await dialog.ask("Elder Mira", Story.NAME_ASK, "Your name", "That's my name", "Ash")
	CrashTrail.note("name chosen")
	await _story(Story.COLD_OPEN_NAMED)
	if on_title or not is_instance_valid(player):
		opening = false
		return
	# One season later: a sunny day in Tansybrook.
	await _fade_to(1.0)
	night.queue_free()
	lantern.queue_free()
	own.queue_free()
	if mira != null and is_instance_valid(mira):
		mira.position = mira_home
	for a in asleep:
		var pair: Array = a
		var node := pair[0] as Node
		if is_instance_valid(node):
			(node as CanvasItem).visible = true
			node.process_mode = pair[1]
	player.position = map.get_spawn("start")
	player.camera.reset_smoothing()
	words = _black_caption(Story.SEASON_LATER)
	await _wait(2.6)
	_drop_caption(words)
	hud.visible = true
	await _prologue(true)
	opening = false


## Words in the middle of the (black) screen.
func _black_caption(text: String) -> Label:
	var l := Ui.label(text, 28, Color(0.86, 0.86, 0.96))
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	fade.add_child(l)
	create_tween().tween_property(l, "modulate:a", 1.0, 0.9)
	return l


## A short line low on the screen (the opening's "walk to the light").
func _hint_caption(text: String) -> Label:
	var l := Ui.label(text, 22, Color(1.0, 0.88, 0.62))
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.anchor_right = 1.0
	l.offset_top = -170.0
	l.offset_bottom = -130.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	ui_layer.add_child(l)
	create_tween().tween_property(l, "modulate:a", 1.0, 0.6)
	return l


func _drop_caption(l: Label) -> void:
	if l == null or not is_instance_valid(l):
		return
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- the hooded trail

## On floors 11-49 (not the Banner's or 15): the chance he's standing in the
## distance when you arrive. He fades away if you walk towards him.
const SIGHTING_CHANCE := 0.12


## Floors 10 and 40, after the Banner (Story.TRAIL): black bars, the camera
## turns to him at the far side of the room, a few words, and he's gone.
## Once per save; a tap skips it.
func _hooded_scene(f: int) -> void:
	var key := "trail_%d" % f
	if not _story_on() or Game.story.has(key) or not Story.TRAIL.has(f):
		return
	if on_title or map == null or not map.is_tower or not is_instance_valid(player):
		return
	Game.story[key] = true
	var w := HoodedWatcher.new()
	w.line = ""
	w.stay = 60.0
	w.position = _far_spot(270.0)
	if not Fx.add_entity(w):
		return
	CrashTrail.note("hooded scene %d" % f)
	cutscene = true
	hud.visible = false
	touch.release_all()
	touch.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var lines: Array = (Story.TRAIL[f] as Array).duplicate(true)
	if f == 40:
		lines.append(["???", Story.habit_line()])
	await _wait(0.7)
	var c := Cinema.new()
	add_child(c)
	await c.run(player, w.global_position, lines)
	if is_instance_valid(w):
		w.vanish()
	if is_instance_valid(player):
		player.process_mode = Node.PROCESS_MODE_INHERIT
	cutscene = false
	hud.visible = true
	touch.visible = Game.use_touch and not Game.pad_active and not get_tree().paused
	Game.save_game()


## Floor 15 (or the next floors up to 19, until it happens): the first time
## a monster gets close to you, he cuts it down from behind; the fight holds
## still while he speaks, then he's gone.
func _rescue_watch() -> void:
	if Game.story.has("trail_15"):
		return
	CrashTrail.note("rescue watch on floor %d" % map.tower_floor)
	if testing:
		print("JOURNEY rescue watch starts on floor %d" % map.tower_floor)
	var here := map
	var t := 0.0
	while t < 240.0:
		await get_tree().create_timer(0.2, false).timeout
		t += 0.2
		if on_title or map != here or not is_instance_valid(player) or here.cleared:
			return
		if cutscene or dialog.is_open or menu.is_open:
			continue
		# A monster about to reach you.
		for n in get_tree().get_nodes_in_group("enemies"):
			var m := n as Monster
			if m == null or m.is_dead:
				continue
			if m.global_position.distance_to(player.global_position) < 140.0:
				await _hooded_rescue(m)
				return


func _hooded_rescue(m: Monster) -> void:
	Game.story["trail_15"] = true
	CrashTrail.note("hooded rescue")
	var dir := (m.global_position - player.global_position).normalized()
	var w := HoodedWatcher.new()
	w.line = ""
	w.stay = 60.0
	w.position = m.global_position + dir * 36.0
	if not Fx.add_entity(w):
		return
	Fx.slowmo(0.8)
	await get_tree().create_timer(0.35, false).timeout
	if is_instance_valid(m) and not m.is_dead:
		Fx.burst(m.global_position, Color(0.62, 0.42, 1.0), 46.0, 0.4)
		Sfx.play("magic")
		m.hp = 0.0
		m.die()
	await get_tree().create_timer(0.4, false).timeout
	if on_title or not is_instance_valid(w) or not is_instance_valid(player):
		return
	# The fight holds still while he speaks.
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	hud.visible = false
	var c := Cinema.new()
	add_child(c)
	await c.run(player, w.global_position, Story.TRAIL[15])
	if is_instance_valid(w):
		w.vanish()
	hud.visible = true
	if not dialog.is_open and not menu.is_open:
		get_tree().paused = false
	touch.visible = Game.use_touch and not Game.pad_active and not get_tree().paused


## A silent sighting: he stands in the distance, and fades if you come close.
func _sighting() -> void:
	await get_tree().create_timer(1.5, false).timeout
	if on_title or map == null or not map.is_tower or not is_instance_valid(player) or cutscene:
		return
	var w := HoodedWatcher.new()
	w.line = ""
	w.stay = 7.0
	w.vanish_near = 210.0
	w.position = _far_spot(330.0)
	Fx.add_entity(w)


## A spot about [param dist] away from you, towards the middle of the room.
func _far_spot(dist: float) -> Vector2:
	var p: Vector2 = player.global_position
	var b: Rect2 = map.bounds.grow(-70.0)
	var dir := b.get_center() - p
	if dir.length() < 40.0:
		dir = Vector2.RIGHT
	var spot := p + dir.normalized() * dist
	return Vector2(clampf(spot.x, b.position.x, b.end.x), clampf(spot.y, b.position.y, b.end.y))


## Floor 50, the first time you clear it: Corvin's farewell, then a hooded
## figure strikes you down and you wake in Tansybrook, marked by the tower:
## from now on, falling above floor 50 means rebirth. In the demo this is the
## end of the demo.
func floor_50_story() -> void:
	Game.rebirth_active = true
	if Game.finale_seen or not _story_on():
		if Game.demo:
			Game.toast.emit("You reached the top of the demo's Nether Tower!", Ui.ACCENT)
		return
	Game.finale_seen = true
	Game.save_game()
	await get_tree().create_timer(2.5, false).timeout
	if on_title:
		return
	await _story(Story.FINALE)
	if on_title:
		return
	var hood := HoodedWatcher.new()
	hood.line = ""
	hood.stay = 120.0
	# Beside the talk window, and fading in while it holds the game still.
	hood.process_mode = Node.PROCESS_MODE_ALWAYS
	hood.position = player.global_position + Vector2(260.0, 40.0)
	Fx.add_entity(hood)
	await _story(Story.HOODED)
	if on_title or not is_instance_valid(player):
		return
	# The strike: he's at your side in a blink, you fall, and wake in town.
	if is_instance_valid(hood):
		Fx.burst(hood.global_position, Color(0.3, 0.26, 0.4), 40.0, 0.3)
		hood.position = player.global_position + Vector2(26.0, -4.0)
	cutscene = true
	Sfx.play("magic")
	Fx.burst(player.global_position + Vector2(0.0, -10.0), Color(0.55, 0.3, 0.8), 80.0, 0.7)
	Fx.shake(16.0)
	Sfx.play("down")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_fall(player, true)
	await _wait(0.9)
	if is_instance_valid(hood):
		hood.vanish()
	await _wait(0.5)
	if on_title:
		return
	var d := Game.derived()
	Game.hp = d["max_hp"]
	Game.sp = d["max_sp"]
	await change_map("town", "start")
	cutscene = false
	if is_instance_valid(player):
		player.rotation = 0.0
		player.process_mode = Node.PROCESS_MODE_INHERIT
	await _story(Story.MARKED)
	if on_title:
		return
	Game.save_game()
	if not Game.demo:
		Game.toast.emit("The Nether Tower waits for you: floor %d." % Game.tower_floor, Ui.ACCENT)
		return
	var mins := int(Game.play_time / 60.0)
	var body := "Thank you for playing Thistlewake!\n\nYou reached floor %d in %d minutes at level %d, defeating %d monsters.\n\nThe full game climbs to floor %d, with Marshal Corvin at the top, new gear at floors 100 and 160, and smarter Banner tactics. It stays free, and nothing that helps you win will ever be sold.\n\nYou can keep playing: replay any floor up to %d, collect cards, refine your gear and master every job." % [GameMap.top_floor(), mins, Game.level, Game.kills, GameMap.TOWER_TOP_FLOOR, GameMap.top_floor()]
	open_dialog("Demo complete!", body, [
		{"text": "Keep playing"},
		{"text": "Back to title", "action": _back_to_title},
	])


## A torn page of the hooded figure's journal (Story.PAGES): when picked up
## in the tower, and again from Album > Torn pages.
func read_page(n: int, found: bool = false) -> void:
	if n < 1 or n > Story.PAGES.size():
		return
	var title := "A torn page · %d of %d" % [n, Story.PAGES.size()]
	open_dialog(title, str(Story.PAGES[n - 1]), [{"text": "Keep it" if found else "Close"}])
	if found:
		await dialog.closed
		Game.toast.emit("Saved to Album › Torn pages.", Color(0.85, 0.8, 0.65))


## Falling above floor 50 after the tower has marked you: rebirth.
func _rebirth_death() -> void:
	var info := Game.rebirth(Game.tower_floor)
	Game.toast.emit("You fell on floor %d..." % int(info["fell_on"]), Ui.BAD)
	await get_tree().create_timer(1.6, false).timeout
	if on_title:
		return
	await change_map("town", "start")
	if _story_on():
		open_dialog("Reborn", Story.reborn_text(int(info["life"]), int(info["fell_on"]), int(info["start"])), [{"text": "Climb again"}])
	else:
		Game.toast.emit("Life %d begins at floor %d." % [int(info["life"]), int(info["start"])], Ui.ACCENT)


func on_boss_defeated() -> void:
	Sfx.play("fanfare")
	Game.toast.emit("King Mochi defeated!", Ui.ACCENT)
	Game.save_game()
	var first := not Game.demo_end_shown
	if first:
		# The first time: someone in a hood was watching (HoodedWatcher).
		await get_tree().create_timer(0.8, false).timeout
		show_watcher()
		await get_tree().create_timer(HoodedWatcher.STAY + 0.4, false).timeout
	else:
		await get_tree().create_timer(3.0, false).timeout
	if on_title or Game.demo_end_shown:
		return
	Game.demo_end_shown = true
	Game.save_game()
	var mins := int(Game.play_time / 60.0)
	# The demo stops partway up the tower; the full game goes to its top.
	var reach := "the demo goes all the way up to floor %d." if Game.demo else "the tower goes all the way up to floor %d."
	var body := ("You beat the King Mochi in %d minutes at level %d.\n\nThe Nether Tower is now open west of town: talk to Vex. The Ashen Banner is waiting for you on floor 10, and " + reach + "\n\nDon't forget your reward from Elder Mira!") % [mins, Game.level, GameMap.top_floor()]
	open_dialog("Chapter 1 complete!", body, [
		{"text": "To the tower!"},
		{"text": "Back to title", "action": _back_to_title},
	])


## The hooded figure watches from a little way off, then vanishes.
func show_watcher() -> HoodedWatcher:
	if player == null or not is_instance_valid(player):
		return null
	var w := HoodedWatcher.new()
	# Level with you, to one side: clear of the HUD panels at the top.
	var side := 1.0 if randf() < 0.5 else -1.0
	w.position = player.global_position + Vector2(240.0 * side, 30.0)
	if not Fx.add_entity(w):
		return null
	Game.toast.emit("Someone in a hood was watching the fight.", Color(0.78, 0.75, 0.95))
	return w


# ---------------------------------------------------------------- controller

## The tutorial's steps with the controller's buttons (see TUTORIAL).
func _pad_tutorial(step: int) -> String:
	match step:
		0:
			return Lang.t("Move with the left stick or the D-pad.")
		1:
			return Lang.t("Attack: press %s.") % Game.glyph("attack")
		2:
			return Lang.t("Dodge roll: %s. You can't be hurt mid-roll, so roll through red shapes!") % Game.glyph("dodge")
		3:
			return Lang.t("Use your skill: press %s.") % Game.glyph("skill_1")
		4:
			return Lang.t("Open the menu: press %s.") % Game.glyph("menu")
		5:
			return Lang.t("Spend points in the Status and Skills tabs (%s / %s switch tabs), then press %s to close the menu.") % [Game.glyph("potion"), Game.glyph("skill_2"), Game.glyph("back")]
		6:
			return Lang.t("Talk to Elder Mira (the ! above her): walk up and press %s.") % Game.glyph("interact")
	return ""


## The physics frame a menu or dialog last closed: the button press that
## closed it shouldn't also roll, attack or talk (see ui_just_closed).
var _ui_closed_frame := -100


func ui_just_closed() -> bool:
	return Engine.get_physics_frames() - _ui_closed_frame <= 2


## Notices whether a controller, the keyboard and mouse, or the touch screen
## is in use (for the button hints and the touch buttons), and gives the
## controller its menu buttons: B goes back, LB / RB switch menu tabs.
func _input(event: InputEvent) -> void:
	var pad := false
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		pad = true
	if pad:
		if not Game.pad_active:
			Game.pad_style_from(event.device)
			_set_pad_active(true)
	elif Game.pad_active and (event is InputEventKey or event is InputEventScreenTouch or (event is InputEventMouseButton and not Game.use_touch)):
		if event.is_pressed():
			_set_pad_active(false)
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var b := (event as InputEventJoypadButton).button_index
		if b == JOY_BUTTON_B and _pad_back():
			get_viewport().set_input_as_handled()
		elif menu.is_open and not dialog.is_open and (b == JOY_BUTTON_LEFT_SHOULDER or b == JOY_BUTTON_RIGHT_SHOULDER):
			menu.cycle_tab(-1 if b == JOY_BUTTON_LEFT_SHOULDER else 1)
			get_viewport().set_input_as_handled()


func _set_pad_active(on: bool) -> void:
	Game.pad_active = on
	if on:
		touch.release_all()
		touch.visible = false
	else:
		touch.visible = Game.use_touch and not on_title and not cutscene and not get_tree().paused
	touch.queue_redraw()
	hud.queue_redraw()


## B on a controller: back out of whatever is open. Returns true if it did.
func _pad_back() -> bool:
	if dialog.is_open:
		# Only a dialog with a single choice (OK, Close, Next...) closes on B;
		# choices that matter need A.
		return dialog.press_only_choice()
	if menu.is_open:
		if not menu.back():
			close_menu()
		return true
	return false


## A controller unplugged (or its battery died) mid-game: pause on the menu.
func _on_joy_connection(_device: int, connected: bool) -> void:
	if not connected and Game.pad_active and not on_title and not menu.is_open and not dialog.is_open and not cutscene and not changing:
		open_menu()
		Game.toast.emit("Controller disconnected. The game is paused.", Ui.BAD)


# ---------------------------------------------------------------- menus

func open_menu() -> void:
	if on_title:
		return
	CrashTrail.note("menu open")
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	menu.open()


## Settings > "Move & resize buttons": the menu steps aside (the game stays
## paused) for the touch layout editor; Done comes back to Settings.
func _edit_controls() -> void:
	menu.close()
	touch.start_editing()


func _on_controls_edited() -> void:
	touch.visible = false
	open_menu()


func close_menu() -> void:
	menu.close()
	_ui_closed_frame = Engine.get_physics_frames()
	if not dialog.is_open:
		get_tree().paused = false
		touch.visible = Game.use_touch and not on_title and not Game.pad_active


func open_dialog(title_text: String, body: String, options: Array) -> void:
	CrashTrail.note("dialog: %s" % title_text)
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	dialog.open(title_text, body, options)


func _on_dialog_closed() -> void:
	_ui_closed_frame = Engine.get_physics_frames()
	if not menu.is_open:
		get_tree().paused = false
		touch.visible = Game.use_touch and not on_title and not cutscene and not Game.pad_active


func _update_quest() -> void:
	if map != null and is_instance_valid(map) and map.is_tower:
		if map.cleared and map.tower_floor >= GameMap.top_floor():
			hud.quest_text = "Floor %d cleared! You're at the top: take the exit back to town." % map.tower_floor
		elif map.cleared and map.routes_waiting and HoodedFigure.present():
			var left := int(ceilf(HoodedFigure.active.time_left()))
			hud.quest_text = "Floor %d cleared. The hooded figure bars the way up: drive him off, or he leaves in %d:%02d. The exit is open." % [map.tower_floor, left / 60, left % 60]
		elif map.cleared:
			hud.quest_text = "Floor %d cleared! Pick a portal: next floor or jump ahead." % map.tower_floor
		else:
			hud.quest_text = "Tower floor %d · Lv %d · %d left" % [map.tower_floor, map.tower_level, map.alive]
		return
	if Game.boss_kills > 0:
		if not Game.quest_done:
			hud.quest_text = "Return to Elder Mira for your reward."
		elif Game.finale_seen and Game.demo:
			hud.quest_text = "Demo complete! Collect cards, refine, master every job."
		elif Game.finale_seen:
			hud.quest_text = "Climb the Nether Tower to floor %d. Collect cards, refine, master every job." % GameMap.top_floor()
		elif Game.tower_best <= 0:
			hud.quest_text = "Enter the Nether Tower: talk to Vex (west of town)"
		else:
			hud.quest_text = "Climb the tower: the Ashen Banner waits on floor %d" % mini((Game.tower_best / 10 + 1) * 10, GameMap.top_floor())
	elif Game.level < 6:
		hud.quest_text = "Grow stronger in Mochi Meadow (Lv %d/6)" % Game.level
	else:
		hud.quest_text = "Defeat King Mochi in the Grove (east)"


# ---------------------------------------------------------------- NPCs

func interact(target) -> void:
	var npc := target as Npc
	if npc == null or dialog.is_open or menu.is_open:
		return
	match npc.npc_id:
		"elder":
			_talk_elder(npc)
		"merchant":
			_talk_merchant()
		"smith":
			_talk_smith()
		"statue":
			_talk_statue()
		"brann", "sena", "kit":
			_talk_companion(npc.npc_id)
		"guild":
			_job_dialog(false)
		"keeper":
			_talk_keeper()
		"bounty":
			_talk_bounty()
		"cook":
			_talk_cook()


# ---------------------------------------------------------------- pets

## Your pet trots after you on every map (see Pets, Pet).
func spawn_pet() -> void:
	if map == null or player == null:
		return
	for n in map.entities.get_children():
		if n is Pet:
			n.queue_free()
	if Game.pet == "":
		return
	var p := Pet.new()
	p.setup_pet(Game.pet, player.global_position + Vector2(-46.0, 14.0))
	map.entities.add_child(p)


# ---------------------------------------------------------------- bounty board

func _talk_bounty() -> void:
	Bounties.refresh()
	var lines: Array = []
	lines.append("Marks: %d   ·   This week: %d / %d bounties (a chest at %d)" % [Game.marks, mini(Game.bounty_week_done, Bounties.WEEKLY), Bounties.WEEKLY, Bounties.WEEKLY])
	if Game.bounties.is_empty():
		lines.append("You have no bounties. Take up to %d from today's board." % Bounties.MAX_TAKEN)
	else:
		lines.append("Your bounties:")
		for b in Game.bounties:
			lines.append("  %s   %s" % [Bounties.label(b), Bounties.progress(b)])
	var options: Array = []
	for i in Game.bounty_offers.size():
		var o: Dictionary = Game.bounty_offers[i]
		if o.is_empty():
			continue
		options.append({"text": "Take: %s [%s]" % [Bounties.label(o), str(Bounties.TIER_NAMES[int(o["tier"])])], "action": _bounty_take.bind(i), "disabled": Game.bounties.size() >= Bounties.MAX_TAKEN})
	for i in Game.bounties.size():
		if Bounties.can_turn_in(Game.bounties[i]):
			options.append({"text": "Hand in: %s" % Bounties.label(Game.bounties[i]), "action": _bounty_turn_in.bind(i)})
	if Game.bounty_rerolls > 0 and not _offers_empty():
		options.append({"text": "Swap an offer for another (%d left today)" % Game.bounty_rerolls, "action": _bounty_reroll_menu})
	if not Game.bounties.is_empty():
		options.append({"text": "Drop a bounty", "action": _bounty_drop_menu})
	options.append({"text": "Marks shop", "action": _bounty_shop})
	options.append({"text": "Bye"})
	open_dialog("Bounty Clerk Odo", "\n".join(lines), options)


func _offers_empty() -> bool:
	for o in Game.bounty_offers:
		if not (o as Dictionary).is_empty():
			return false
	return true


func _bounty_take(i: int) -> void:
	if Bounties.take(i):
		Game.toast.emit("Bounty taken.", Ui.GOOD)
	_talk_bounty.call_deferred()


func _bounty_turn_in(i: int) -> void:
	Bounties.turn_in(i)
	_talk_bounty.call_deferred()


func _bounty_reroll_menu() -> void:
	var options: Array = []
	for i in Game.bounty_offers.size():
		var o: Dictionary = Game.bounty_offers[i]
		if not o.is_empty():
			options.append({"text": "Swap: %s" % Bounties.label(o), "action": _bounty_reroll.bind(i)})
	options.append({"text": "Back", "action": _talk_bounty})
	open_dialog.call_deferred("Bounty Clerk Odo", "Which offer should I swap?", options)


func _bounty_reroll(i: int) -> void:
	Bounties.reroll(i)
	_talk_bounty.call_deferred()


func _bounty_drop_menu() -> void:
	var options: Array = []
	for i in Game.bounties.size():
		options.append({"text": "Drop: %s" % Bounties.label(Game.bounties[i]), "action": _bounty_drop.bind(i)})
	options.append({"text": "Back", "action": _talk_bounty})
	open_dialog.call_deferred("Bounty Clerk Odo", "Dropping a bounty is free. Which one?", options)


func _bounty_drop(i: int) -> void:
	Bounties.drop(i)
	_talk_bounty.call_deferred()


func _bounty_shop() -> void:
	var options: Array = []
	for s in Bounties.SHOP:
		options.append({"text": "%s (%d Marks)" % [str(s["name"]), int(s["cost"])], "action": _bounty_buy.bind(str(s["id"])), "disabled": Game.marks < int(s["cost"])})
	options.append({"text": "Back", "action": _talk_bounty})
	open_dialog.call_deferred("Bounty Clerk Odo", "Marks buy supplies, never strength. You have %d Marks." % Game.marks, options)


func _bounty_buy(id: String) -> void:
	if Bounties.buy(id):
		Sfx.play("coin")
		Game.toast.emit("Bought with Marks.", Ui.GOOD)
	_bounty_shop()


# ---------------------------------------------------------------- cooking

func _talk_cook() -> void:
	var lines: Array = []
	lines.append("Bring me ingredients from the fields and the tower, and I'll cook. A meal lasts about ten minutes, or until your next fight with the Ashen Banner ends.")
	if not Game.meal.is_empty():
		lines.append("You're eating: %s (%d min left)." % [Data.item_name(str(Game.meal["id"])), maxi(1, int(ceil(float(Game.meal["left"]) / 60.0)))])
	lines.append("Recipes you know:")
	for dish in Cooking.RECIPES:
		if Game.recipes.has(dish):
			lines.append("  %s: %s. %s" % [Data.item_name(str(dish)), Cooking.needs_text(str(dish)), str(Data.item(str(dish)).get("desc", ""))])
	var unknown := Cooking.RECIPES.size() - Game.recipes.size()
	if unknown > 0:
		lines.append("%d more recipes to find (recipe scrolls from the bounty board)." % unknown)
	var options: Array = []
	for dish in Cooking.RECIPES:
		if Game.recipes.has(dish):
			options.append({"text": "Cook %s" % Data.item_name(str(dish)), "action": _cook.bind(str(dish)), "disabled": not Cooking.can_cook(str(dish))})
	for dish in Cooking.RECIPES:
		if Game.item_count(str(dish)) > 0:
			options.append({"text": "Eat %s (×%d)" % [Data.item_name(str(dish)), Game.item_count(str(dish))], "action": _eat.bind(str(dish))})
	options.append({"text": "Bye"})
	open_dialog("Hana the Cook", "\n".join(lines), options)


func _cook(dish: String) -> void:
	if Cooking.cook(dish):
		Sfx.play("pickup")
		Game.toast.emit("Hana cooked %s. It's in your Bag." % Data.item_name(dish), Ui.GOOD)
	_talk_cook.call_deferred()


func _eat(dish: String) -> void:
	Cooking.eat(dish)


func _talk_elder(npc: Npc) -> void:
	if Game.boss_kills > 0 and not Game.quest_done:
		Game.quest_done = true
		npc.has_news = false
		Game.add_gold(200)
		Game.add_item("red_potion", 3)
		Game.save_game()
		open_dialog("Elder Mira", "You did it! The King Mochi is napping again and our gardens are safe.\n\nTake this: 200 gold and 3 Red Potions. Tansybrook is proud of you.", [{"text": "Thank you!"}])
		return
	if Game.quest_done:
		if await _play_slip("elder"):
			return
		open_dialog("Elder Mira", Story.mira_line(), [{"text": "Bye"}])
		return
	var body := "Welcome, young %s. The King Mochi has woken in the Grove east of Mochi Meadow, and his children are squashing our gardens.\n\nGrow strong in the Meadow, then defeat the King. Level 6 is wise, and Brann by the fountain is looking for work. Guild Master Lio can teach you other jobs.\n\nBeat the King, and Vex will let you into the Nether Tower, after the Ashen Banner." % Game.job_name()
	open_dialog("Elder Mira", body, [
		{"text": "How do cards work?", "action": _explain_cards},
		{"text": "How do I fight well?", "action": _explain_combat},
		{"text": "I'm on it."},
	])


func _explain_cards() -> void:
	open_dialog("Elder Mira", "Every monster you defeat leaves a fragment of its card. Collect 20 and craft the card in your menu (Album tab).\n\nInsert a card into your weapon or armor in the Bag tab: tap the card, then Insert. Try the Fire Mochi Card: it makes your sword Fire, and Fire beats Earth monsters like the King!", [{"text": "Got it"}])


## A memory slipping (Story.SLIPS), if one is due with [param who]. True if
## one played.
func _play_slip(who: String) -> bool:
	if not _story_on():
		return false
	var slip := Story.slip_for(who)
	if slip.is_empty():
		return false
	Game.story["slip_%d" % int(slip[0])] = true
	await _story(slip[1])
	Game.save_game()
	return true


func _explain_combat() -> void:
	open_dialog("Elder Mira", "Watch the ground. Red circles and lines show where an attack will land. Roll through them: while rolling, nothing can touch you.\n\nSpend your stat points in the menu. STR hits harder, VIT keeps you standing, AGI makes you quick.", [{"text": "Got it"}])


func _talk_merchant() -> void:
	await _play_slip("merchant")
	if dialog.is_open:
		return
	var goo := Game.item_count("mochi_goo")
	var options: Array = []
	options.append({"text": "Buy Red Potion (25 g)", "action": _buy.bind("red_potion", 1, 25), "disabled": Game.gold < 25})
	options.append({"text": "Buy 5 Red Potions (115 g)", "action": _buy.bind("red_potion", 5, 115), "disabled": Game.gold < 115})
	var treat := int(Data.item("pet_treat").get("price", 40))
	options.append({"text": "Buy a Pet Treat (%d g)" % treat, "action": _buy.bind("pet_treat", 1, treat), "disabled": Game.gold < treat})
	for id in [str(Data.job(Game.job)["upgrade"]), "leather_vest", "travelers_cape", "sturdy_boots", "flower_hat"]:
		var item_id := str(id)
		if not Game.owns(item_id):
			var price := int(Data.item(item_id).get("price", 0))
			options.append({"text": "Buy %s (%d g)" % [Data.item_name(item_id), price], "action": _buy.bind(item_id, 1, price), "disabled": Game.gold < price})
	if goo > 0:
		options.append({"text": "Sell %d Mochi Goo (+%d g)" % [goo, goo * 4], "action": _sell_goo})
	options.append({"text": "Bye"})
	open_dialog("Pim the Merchant", Story.pim_line() + "\n\nYou have %d gold." % Game.gold, options)


func _buy(item_id: String, count: int, price: int) -> void:
	if Game.spend_gold(price):
		Game.add_item(item_id, count)
		if Data.is_gear(item_id):
			Game.unlock_feature("equip")
			Game.toast.emit("Bought %s. Wear it from the menu (Bag tab)." % Data.item_name(item_id), Ui.GOOD)
		else:
			Game.toast.emit("Bought %d %s." % [count, Data.item_name(item_id)], Ui.GOOD)
	_talk_merchant()


func _sell_goo() -> void:
	var goo := Game.item_count("mochi_goo")
	if goo > 0:
		Game.remove_item("mochi_goo", goo)
		Game.add_gold(goo * 4)
		Game.toast.emit("Sold %d Mochi Goo for %d gold." % [goo, goo * 4], Ui.GOOD)
	_talk_merchant()


func _talk_smith() -> void:
	var options: Array = []
	var lines := "I refine gear slots, not single items: whatever you wear in a refined slot gets the bonus, +1%% a level. A failed refine never breaks anything, and each failure makes the next try more likely.\n\nYou have %d ore and %s gold." % [Game.item_count("ore"), CombatMath.fmt_full(float(Game.gold))]
	options.append({"text": "Craft new gear", "action": _talk_smith_craft})
	for slot in Data.REFINE_SLOTS:
		var sl := str(slot)
		var lvl := Game.refine_slot(sl)
		var slot_name := sl.capitalize()
		if lvl >= Game.MAX_REFINE:
			options.append({"text": "%s slot is at +%d (max)" % [slot_name, lvl], "disabled": true})
			continue
		var ore := Game.refine_cost_ore(sl)
		var gold := Game.refine_cost_gold(sl)
		var can := Game.item_count("ore") >= ore and Game.gold >= gold
		options.append({
			"text": "Refine %s slot +%d → +%d  (%d%%, %d ore, %d g)" % [slot_name, lvl, lvl + 1, Game.refine_chance(sl), ore, gold],
			"action": _refine.bind(sl),
			"disabled": not can,
		})
	options.append({"text": "Bye"})
	open_dialog("Gaspar the Smith", lines, options)


## The best gear Gaspar can make for each slot right now (one line per slot).
func _talk_smith_craft() -> void:
	var options: Array = []
	var best := {}
	for id in Game.craftable():
		var info: Dictionary = Data.item(str(id))
		if not Game.craft_unlocked(str(id)):
			continue
		var t := str(info["type"])
		if not best.has(t) or int(info["tier"]) > int(Data.item(str(best[t])).get("tier", 0)):
			best[t] = str(id)
	for t in ["weapon", "armor", "garment", "shoes"]:
		if not best.has(t):
			continue
		var id := str(best[t])
		var cost: Array = Data.item(id)["craft"]
		var can := Game.gold >= int(cost[0]) and Game.item_count("ore") >= int(cost[1])
		options.append({
			"text": "%s (+%d%%)  %s g, %d ore" % [Data.item_name(id), roundi(float(Data.item(id)["pct"]) * 100.0), CombatMath.fmt_full(float(cost[0])), int(cost[1])],
			"action": _craft.bind(id),
			"disabled": not can,
		})
	var next_floor := 0
	for f in [40, 100, 160]:
		if Game.tower_best < int(f):
			next_floor = int(f)
			break
	var lines := "Tell me what you need."
	if options.is_empty():
		lines = "Nothing new to make for you yet."
	if next_floor > 0:
		lines += "\n\nClear floor %d of the Nether Tower and I can forge the next tier." % next_floor
	options.append({"text": "Back", "action": _talk_smith})
	open_dialog("Gaspar the Smith", lines, options)


func _craft(id: String) -> void:
	match Game.craft(id):
		"ok":
			Sfx.play("fanfare")
			Game.toast.emit("Gaspar made you %s! Wear it from the Bag tab." % Data.item_name(id), Ui.GOOD)
			if player != null:
				Fx.burst(player.global_position, Color(1.0, 0.85, 0.3), 60.0, 0.5)
		"cost":
			Game.toast.emit("Not enough gold or ore.", Ui.BAD)
		_:
			Game.toast.emit("Gaspar can't make that yet.", Ui.BAD)
	_talk_smith_craft()


func _refine(slot: String) -> void:
	var result := Game.try_refine(slot)
	match result:
		"success":
			Game.toast.emit("Success! Your %s slot is now +%d." % [slot.capitalize(), Game.refine_slot(slot)], Ui.GOOD)
			if player != null:
				Fx.burst(player.global_position, Color(1.0, 0.85, 0.3), 60.0, 0.5)
		"fail":
			Game.toast.emit("It didn't take. Nothing was lost, and the next try is %d%% likely." % Game.refine_chance(slot), Color(1.0, 0.75, 0.5))
		"cost":
			Game.toast.emit("Not enough ore or gold.", Ui.BAD)
	_talk_smith()


func _talk_statue() -> void:
	var spent := 0
	for k in Game.STAT_KEYS:
		spent += int(Game.stats.get(str(k), 1)) - 1
	open_dialog("Statue of Beginnings", "A calm voice: \"Every path can be walked again.\"\n\nReset all %d spent stat points? It's free." % spent, [
		{"text": "Reset my stats", "action": _reset_stats, "disabled": spent == 0},
		{"text": "Not now"},
	])


func _reset_stats() -> void:
	Game.reset_stats()
	Game.toast.emit("Stats reset. Spend your points in the menu.", Ui.GOOD)


func _job_dialog(first_time: bool) -> void:
	var options: Array = []
	for j in Data.JOB_ORDER:
		var jid := str(j)
		var ji: Dictionary = Data.job(jid)
		var tag := "  (current)" if jid == Game.job else ""
		var text := "%s [%s], Job Lv %d: %s%s" % [str(ji["name"]), str(ji["difficulty"]), Game.job_level(jid), str(ji["role"]), tag]
		options.append({"text": text, "action": _pick_job.bind(jid), "disabled": jid == Game.job and not first_time})
	if not first_time:
		options.append({"text": "Not now"})
	var body := "Every job keeps its own job level and earns a skill point each job level: learn and rank up 3 actives and 3 passives in the menu's Skills tab. A job at Job Lv 10 is mastered and lends its skills to your other jobs. Your base level, stats and armor come with you. Switching is free, any time.\n\nEasy: Swordsman (tough melee), Archer (longest range).  Normal: Mage (ranged magic, freezing), Acolyte (heals you and Brann).  Hard: Thief (fast crits, poison and stealth; hits hardest)."
	if first_time:
		body = "Welcome to the Job Guild! Pick your first job. You can switch any time by talking to me.\n\n" + body
	open_dialog("Guild Master Lio", body, options)


func _pick_job(jid: String) -> void:
	if jid != Game.job:
		Game.change_job(jid)
		var ji: Dictionary = Data.job(jid)
		Game.toast.emit("You are now a %s. %s" % [str(ji["name"]), str(ji["desc"])], Color(0.6, 0.9, 1.0))
		Game.save_game()


func _talk_keeper() -> void:
	if Game.boss_kills <= 0:
		open_dialog("Nether Keeper Vex", Story.vex_locked(), [{"text": "I'll be back"}])
		return
	var options: Array = []
	options.append({"text": "Start at floor 1  (Lv %d)" % GameMap.floor_level(1), "action": _set_tower_floor.bind(1, 1)})
	if Game.tower_best > 0:
		# Risk you choose: jump ahead for more XP. Skipped floors still count
		# towards weapon mastery once you clear the floor you jumped to.
		var seen := {}
		for r in GameMap.ROUTES:
			var step := int(r)
			var to := GameMap.jump_target(Game.tower_best, step)
			if seen.has(to) or to <= Game.tower_best:
				continue
			seen[to] = true
			var text := "Continue at floor %d  (Lv %d)" % [to, GameMap.floor_level(to)]
			if step > 1 and to - Game.tower_best > 1:
				text = "Take the %s to floor %d  (Lv %d)" % [str(GameMap.ROUTE_NAMES[step]), to, GameMap.floor_level(to)]
			options.append({"text": text, "action": _set_tower_floor.bind(to, step)})
		if Game.tower_best >= GameMap.top_floor():
			options.append({"text": "Return to the top floor %d" % GameMap.top_floor(), "action": _set_tower_floor.bind(GameMap.top_floor(), 1)})
	options.append({"text": "Bye"})
	var body := (("In this demo you can climb to floor %d." if Game.demo else "The tower goes all the way up to floor %d.") + " Each floor's monsters are a few levels higher than the last, and every 10 floors the tower changes into a new biome with its own monsters. Every 10th floor is guarded by the Ashen Banner, a rival party that grows stronger each time you meet them: a real fight where level-ups don't heal you, so bring potions. Careful: if they beat you, you lose half your gold and all your potions, and go back to the floor after the last Banner you beat. At floor 40 the monsters (and the Banner) learn a new trick. The Banner wears the gear you're expected to have by then, so visit Gaspar: he forges new gear after floor 40.\n\nFeeling strong? Take a risky route and jump 5 or 10 floors at a time: tougher monsters, much more XP, and you still get the weapon mastery for floors you skip. Routes stop at the next Ashen Banner floor. After each floor you can switch routes right there in the tower.\n\nYou are level %d (cap %d). Best floor: %d. The gate west of here leads to floor %d (%s).") % [GameMap.top_floor(), Game.level, Game.MAX_LEVEL, Game.tower_best, Game.tower_floor, str(GameMap.ROUTE_NAMES[Game.tower_route])]
	open_dialog("Nether Keeper Vex", body, options)


func _set_tower_floor(f: int, route: int = 1) -> void:
	Game.tower_floor = f
	Game.tower_route = route
	Game.save_game()
	Game.toast.emit("The gate now leads to floor %d. It's west of Vex." % f, Color(0.8, 0.65, 1.0))
	if map != null and map.map_id == "town":
		for n in map.ground_fx.get_children():
			var p := n as Portal
			if p != null and p.target_map == "tower":
				p.label = "Nether Tower  (Floor %d)" % f


func _talk_companion(cid: String) -> void:
	var ci: Dictionary = Data.COMPANIONS[cid]
	var lines := {
		"brann": "Name's Brann. Shield knight, between jobs. I'll keep the monsters busy while you do the hitting.",
		"sena": "I'm Sena. I travel where people get hurt. Let me keep you on your feet out there.",
		"kit": "Kit. Scout. I hit things from far away and I don't miss much. Want a second pair of eyes?",
	}
	var body := "%s\n\n%s: %s\nNo charge. Just share the snacks.\n\nParty: %d/%d" % [str(lines.get(cid, "")), str(ci["title"]), str(ci["desc"]), Game.party.size(), Game.MAX_PARTY]
	var options: Array = []
	if Game.party.size() < Game.MAX_PARTY:
		options.append({"text": "Join me, %s!" % str(ci["name"]), "action": _recruit_from_dialog.bind(cid)})
	else:
		for other in Game.party:
			options.append({"text": "Swap: send %s back, take %s" % [str(Data.COMPANIONS[str(other)]["name"]), str(ci["name"])], "action": _swap_from_dialog.bind(str(other), cid)})
	options.append({"text": "Maybe later"})
	open_dialog(str(ci["name"]), body, options)


func _swap_companion(out_id: String, in_id: String) -> void:
	dismiss(out_id)
	recruit(in_id)


# ---------------------------------------------------------------- automatic test
# Run with:  godot --headless --path . -- --smoke-test
# Plays through every NPC, menu tab, job, skill, map and the boss, then quits.
# Any "SCRIPT ERROR" in the output means something is broken.

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _find_npc(id: String) -> Npc:
	for n in get_tree().get_nodes_in_group("interactable"):
		var npc := n as Npc
		if npc != null and npc.npc_id == id:
			return npc
	return null


# Run with:  godot --headless --path . --fixed-fps 60 -- --banner-sim [job ...]
# A bot fights the Ashen Banner 40 times per job and prints the results.
func _banner_sim() -> void:
	Game.demo = false
	var jobs: Array = []
	for a in OS.get_cmdline_user_args():
		if Data.JOBS.has(str(a)):
			jobs.append(str(a))
	if jobs.is_empty():
		jobs = Data.JOB_ORDER.duplicate()
	Game.delete_save()
	Game.new_game()
	title.visible = false
	on_title = false
	Game.in_game = true
	var sim := BannerSim.new()
	sim.main = self
	add_child(sim)
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("power="):
			GameMap.power_step = float(str(a).substr(6))
		elif str(a).begins_with("banner_power="):
			GameMap.banner_power_scale = float(str(a).substr(13))
		elif str(a).begins_with("self_heal="):
			Player.self_heal_share = float(str(a).substr(10))
		elif str(a).begins_with("poison_pct="):
			Player.poison_max_hp = float(str(a).substr(11))
		elif str(a).begins_with("acolyte_hp="):
			Data.JOBS["acolyte"]["hp_mult"] = float(str(a).substr(11))
		elif str(a).begins_with("ghost_hp="):
			Ghost.hp_share = float(str(a).substr(9))
		elif str(a).begins_with("ghost_atk="):
			Ghost.atk_scale = float(str(a).substr(10))
		elif str(a).begins_with("hooded_hp="):
			HoodedFigure.hp_share = float(str(a).substr(10))
		elif str(a).begins_with("hooded_atk="):
			HoodedFigure.atk_scale = float(str(a).substr(11))
		elif str(a).begins_with("thief_hp="):
			Data.JOBS["thief"]["hp_mult"] = float(str(a).substr(9))
		elif str(a).begins_with("fb_hp="):
			FieldBosses.hp_mult = float(str(a).substr(6))
		elif str(a).begins_with("fb_atk="):
			FieldBosses.atk_mult = float(str(a).substr(7))
		elif str(a).begins_with("cap="):
			sim.time_cap = float(str(a).substr(4))
		elif str(a) == "old_styles":
			# The tower as it was before its own fighting styles (to compare).
			Bestiary.use_styles = false
			Bestiary.register(Data.MONSTERS)
	if "wall" in OS.get_cmdline_user_args() or "ghost" in OS.get_cmdline_user_args() or "hooded" in OS.get_cmdline_user_args():
		var from := 55
		var to := 150
		var count := 4
		var step := 5
		for a in OS.get_cmdline_user_args():
			var arg := str(a)
			if arg.begins_with("step="):
				step = int(arg.substr(5))
			elif arg.begins_with("from="):
				from = int(arg.substr(5))
			elif arg.begins_with("to="):
				to = int(arg.substr(3))
			elif arg.begins_with("count="):
				count = int(arg.substr(6))
		if "hooded" in OS.get_cmdline_user_args():
			sim.run_hooded(jobs, from, to, count, step)
		elif "ghost" in OS.get_cmdline_user_args():
			sim.run_ghost(jobs, from, to, count, step)
		else:
			sim.run_wall(jobs, from, to, count, step)
	elif "normal" in OS.get_cmdline_user_args():
		var n_count := 4
		for a in OS.get_cmdline_user_args():
			if str(a).begins_with("count="):
				n_count = int(str(a).substr(6))
		sim.run_normal(jobs, n_count)
	elif "fieldboss" in OS.get_cmdline_user_args():
		var fb_count := 4
		for a in OS.get_cmdline_user_args():
			if str(a).begins_with("count="):
				fb_count = int(str(a).substr(6))
		sim.run_fieldboss(jobs, fb_count)
	elif "focus" in OS.get_cmdline_user_args():
		sim.run_focus(jobs)
	elif "climb" in OS.get_cmdline_user_args():
		sim.run_climb(jobs)
	elif "floor" in OS.get_cmdline_user_args():
		var at := 200
		var count := 10
		for a in OS.get_cmdline_user_args():
			var arg := str(a)
			if arg.begins_with("at="):
				at = int(arg.substr(3))
			elif arg.begins_with("count="):
				count = int(arg.substr(6))
		sim.run_floor(jobs, at, count)
	elif "climb100" in OS.get_cmdline_user_args():
		var shard := 0
		var shards := 1
		for a in OS.get_cmdline_user_args():
			var arg := str(a)
			if arg.begins_with("shard="):
				var parts := arg.substr(6).split("/")
				shard = int(parts[0])
				shards = maxi(1, int(parts[1]) if parts.size() > 1 else 1)
		sim.run_full_climbs(jobs, shard, shards)
	else:
		sim.run(jobs)


# Run with:  godot --path . -- --bench
# Stands in each busy map for a few seconds and prints frame times.
## A controller: hints switch to its buttons, B backs out of menus and
## single-choice dialogs, LB / RB switch tabs, and a key press switches back.
func _smoke_controller() -> void:
	if on_title:
		await _start(false)
	await get_tree().process_frame
	_smoke_pad(JOY_BUTTON_DPAD_UP)
	await get_tree().process_frame
	var pad_on := Game.pad_active
	var touch_hidden := not touch.visible
	var talk := Game.glyph("interact")
	open_menu()
	await get_tree().process_frame
	var tab0 := menu.tab
	_smoke_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await get_tree().process_frame
	var tab1 := menu.tab
	_smoke_pad(JOY_BUTTON_B)
	await get_tree().process_frame
	var menu_closed := not menu.is_open and not get_tree().paused
	var guarded := ui_just_closed()
	open_dialog("Test", "One choice.", [{"text": "OK"}])
	_smoke_pad(JOY_BUTTON_B)
	await get_tree().process_frame
	var one_closed := not dialog.is_open
	open_dialog("Test", "Two choices.", [{"text": "Yes"}, {"text": "No"}])
	_smoke_pad(JOY_BUTTON_B)
	await get_tree().process_frame
	var two_kept := dialog.is_open
	dialog.close()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await get_tree().process_frame
	print("SMOKE: controller on ", pad_on, " touch hidden ", touch_hidden, " talk button ", talk, " tabs ", tab0, "->", tab1, " B closed menu ", menu_closed, " guard ", guarded, " B closed OK ", one_closed, " B kept a real choice ", two_kept, " keys back ", not Game.pad_active, " ", Game.glyph("interact"))


func _smoke_pad(button: int) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventJoypadButton
	up.pressed = false
	Input.parse_input_event(up)


func _smoke_about() -> void:
	var t := About.text()
	var longest := 0
	for pg in About.pages():
		longest = maxi(longest, str(pg).length())
	print("SMOKE: about owner ", t.contains(About.OWNER), " godot ", t.contains("Godot Engine contributors"), " freetype ", t.contains("FreeType"), " length ", t.length(), " pages ", About.pages().size(), " longest page ", longest)
	# Opening and closing it gives the memory back.
	var mem0 := Performance.get_monitor(Performance.MEMORY_STATIC)
	for pg in About.pages().size():
		show_about(pg)
		await get_tree().process_frame
		await get_tree().process_frame
	dialog.close()
	await get_tree().process_frame
	await get_tree().process_frame
	print("SMOKE: about memory kept after closing %.1f MB" % ((Performance.get_monitor(Performance.MEMORY_STATIC) - mem0) / 1048576.0))


## The build's end-to-end test of self-updating (Linux): download the zip at
## url=..., unpack it, then hand over and restart the new game with
## --edition-check (its output goes to user://update/restart.log).
func _update_selftest() -> void:
	var upd := Updater.new()
	add_child(upd)
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("url="):
			upd.download_url = str(a).substr(4)
	upd.latest_build = 1
	upd.restart_args = PackedStringArray(["--headless", "--", "--edition-check"])
	print("UPDATE SELFTEST can update itself ", Updater.can_self_update(), " from ", upd.download_url)
	upd.start_download()
	var res: Array = await upd.download_finished
	print("UPDATE SELFTEST download ", res[0], " ", res[1])
	if bool(res[0]):
		upd.install_and_restart()
	else:
		get_tree().quit(1)


## Who owns the game, and the licences of the engine it's made with.
func show_about(page: int = 0) -> void:
	CrashTrail.note("about page %d" % (page + 1))
	# The title screen sits above the dialog: bring the dialog forward.
	dialog.move_to_front()
	var pages := About.pages()
	page = clampi(page, 0, pages.size() - 1)
	var opts: Array = []
	if page < pages.size() - 1:
		opts.append({"text": Lang.t("Next page (%d of %d)") % [page + 2, pages.size()], "action": show_about.bind(page + 1)})
	opts.append({"text": Lang.t("Close")})
	dialog.open(Lang.t("About & licenses"), str(pages[page]), opts)


## A screenshot of text in the world (level labels, names, damage numbers),
## for checking it's sharp: see .github/workflows/label-shot.yml. Saves to
## the path after shot= (a PNG).
## Screenshots of the places the v0.19.7 review looked at (title, town,
## fights, King Mochi, the Status tab, the tower), played by a simple bot:
## "--review-shots dir=<folder>".
func _review_shots() -> void:
	_rv_dir = "/tmp/review"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.5)
	await _rv_shot("01_title")
	Game.delete_save()
	Game.new_game()
	Game.use_touch = true
	touch.visible = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.change_job("swordsman")
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "start")
	dialog.close()
	await _wait(1.0)
	await _rv_shot("02_town")
	Game.level = 4
	Game.stat_points = 6
	await change_map("field", "default")
	dialog.close()
	await _wait(1.0)
	await _rv_fight(2.5, 1.2)
	await _rv_shot("05_meadow_fight")
	await _rv_fight(1.3, 0.5)
	await _rv_shot("06_meadow_fight2")
	Game.stat_points = 0
	Game.level = 8
	Game.change_job("mage")
	await change_map("grove", "default")
	dialog.close()
	await _wait(1.0)
	# Walk into King Mochi and keep casting: he should push you out.
	await _rv_fight(4.0, 0.8, 0.0)
	await _rv_shot("08_boss")
	show_watcher()
	await _wait(1.4)
	await _rv_shot("08_boss_watcher")
	open_menu()
	menu._set_tab("status")
	await _wait(0.4)
	await _rv_shot("09_menu_status")
	close_menu()
	Game.quest_done = true
	Game.boss_kills = 1
	Game.demo_end_shown = true
	Game.change_job("archer")
	for f in [3, 45]:
		Game.level = int(13 + f * 2.4)
		_set_tower_floor(f)
		await change_map("tower", "start")
		dialog.close()
		await _wait(1.0)
		await _rv_fight(3.0, 1.0)
		await _rv_shot("10_tower_%03d" % f)
	print("REVIEW DONE")
	get_tree().quit(0)


var _rv_dir := "/tmp/review"


func _rv_shot(shot_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_rv_dir, shot_name])
	print("REVIEW SHOT ", shot_name)


## Fight the nearest monster for a while: walk up to it (to within
## [param keep] pixels), hold attack and use the first skill now and then.
func _rv_fight(seconds: float, skill_every: float, keep: float = 70.0) -> void:
	var t := 0.0
	var st := 0.0
	Input.action_press("attack")
	while t < seconds:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		st += 1.0 / 60.0
		if player == null or not is_instance_valid(player):
			break
		player.hp = player.max_hp
		var best: Node2D = null
		var bd := 99999.0
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Entity
			if e == null or e.is_dead:
				continue
			var d := player.global_position.distance_to(e.global_position)
			if d < bd:
				bd = d
				best = e
		if best != null and bd > keep:
			Game.touch_move = (best.global_position - player.global_position).normalized()
		else:
			Game.touch_move = Vector2.ZERO
		if st >= skill_every and best != null and bd < 260.0:
			st = 0.0
			var ids := player.skill_ids()
			if ids.size() > 0 and str(ids[0]) != "":
				player.use_skill(str(ids[0]), "skill_1")
	Input.action_release("attack")
	Game.touch_move = Vector2.ZERO


func _label_shot() -> void:
	var out := "/tmp/label_shot.png"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("shot="):
			out = str(a).substr(5)
	Game.delete_save()
	Game.new_game()
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.level = 8
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("field", "default")
	dialog.close()
	player.invuln = 99999.0
	var at: Vector2 = player.global_position
	for n in get_tree().get_nodes_in_group("enemies"):
		(n as Node).queue_free()
	await get_tree().physics_frame
	var big := _smoke_spawn("mochi", at + Vector2(-60.0, -40.0))
	big.level = 8
	var crab := _smoke_spawn("mochi", at + Vector2(120.0, -20.0))
	crab.level = 3
	for m in [big, crab]:
		(m as Monster).hp_bar_timer = 9999.0
	for i in 20:
		await get_tree().process_frame
	# Hold still for the picture.
	for m in [big, crab]:
		(m as Monster).process_mode = Node.PROCESS_MODE_DISABLED
	Fx.number(at + Vector2(-60.0, -70.0), 86.0, false, Color(1.0, 0.4, 0.4))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("LABEL SHOT saved ", out, " ", img.get_size())
	get_tree().quit(0)


## A long play session (see .github/workflows/soak.yml), looking for anything
## that piles up over minutes: the title screen (with About & licenses opened
## and closed), wandering the town, then tower floors, a Banner floor with the
## hooded figure on it, and back. A status line every 15 seconds.
func _soak() -> void:
	var start := Time.get_ticks_msec()
	var beat := Timer.new()
	beat.wait_time = 15.0
	beat.process_mode = Node.PROCESS_MODE_ALWAYS
	beat.timeout.connect(func(): print("SOAK t=%d  %s" % [(Time.get_ticks_msec() - start) / 1000, CrashTrail.status(where_now())]))
	add_child(beat)
	beat.start()
	Game.delete_save()
	Game.new_game()
	Game.save_game()
	show_title()
	if "town" in OS.get_cmdline_user_args():
		await _soak_town(start)
		return
	await get_tree().create_timer(60.0).timeout
	show_about()
	await get_tree().create_timer(3.0).timeout
	dialog.close()
	await get_tree().create_timer(90.0).timeout
	print("SOAK phase town")
	Game.new_game()
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.quest_done = true
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "start")
	dialog.close()
	Game.tutorial_step = 99
	var walk := 0.0
	var until := Time.get_ticks_msec() + 180000
	while Time.get_ticks_msec() < until:
		await get_tree().physics_frame
		if dialog.is_open:
			dialog.close()
		walk -= get_physics_process_delta_time()
		if walk <= 0.0:
			walk = 2.0
			Game.touch_move = Vector2.from_angle(randf() * TAU)
	Game.touch_move = Vector2.ZERO
	print("SOAK phase tower")
	Game.demo = false
	var sim := BannerSim.new()
	sim.main = self
	add_child(sim)
	until = Time.get_ticks_msec() + 300000
	var f := 61
	while Time.get_ticks_msec() < until:
		await sim._fight("swordsman", f, "solo")
		f = 61 + (f - 60) % 9
	print("SOAK phase banner and hooded figure")
	sim.hooded_test = true
	sim.three_way = true
	sim.time_cap = 150.0
	await sim._fight("thief", 80, "solo")
	sim.hooded_test = false
	sim.three_way = false
	print("SOAK phase back to town")
	await change_map("town", "default")
	await get_tree().create_timer(60.0).timeout
	print("SOAK phase title")
	show_title()
	await get_tree().create_timer(45.0).timeout
	print("SOAK t=%d  %s" % [(Time.get_ticks_msec() - start) / 1000, CrashTrail.status(where_now())])
	print("SOAK DONE")
	get_tree().quit(0)


## The places phones crashed: 3 minutes on the title screen, then 10 walking
## around town (both play the town music), with sound on.
func _soak_town(start: int) -> void:
	print("SOAK audio driver ", AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name") else "?", " mix rate ", AudioServer.get_mix_rate())
	await get_tree().create_timer(180.0).timeout
	print("SOAK phase town")
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.quest_done = true
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "start")
	var walk := 0.0
	var until := Time.get_ticks_msec() + 600000
	while Time.get_ticks_msec() < until:
		await get_tree().physics_frame
		if dialog.is_open:
			dialog.close()
		walk -= get_physics_process_delta_time()
		if walk <= 0.0:
			walk = 2.0
			Game.touch_move = Vector2.from_angle(randf() * TAU)
	print("SOAK t=%d  %s" % [(Time.get_ticks_msec() - start) / 1000, CrashTrail.status(where_now())])
	print("SOAK DONE")
	get_tree().quit(0)


## Records fights with the hooded figure (see .github/workflows/hooded-video.yml).
func _hooded_video() -> void:
	Game.demo = false
	Game.delete_save()
	Game.new_game()
	title.visible = false
	on_title = false
	Game.in_game = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var cap := Label.new()
	cap.position = Vector2(24.0, 672.0)
	cap.add_theme_font_size_override("font_size", 24)
	cap.add_theme_color_override("font_outline_color", Color.BLACK)
	cap.add_theme_constant_override("outline_size", 8)
	layer.add_child(cap)
	# The bot plays through the touch controls: keep them off the picture.
	touch.modulate.a = 0.0
	var sim := BannerSim.new()
	sim.main = self
	add_child(sim)
	if "banner" in OS.get_cmdline_user_args():
		# Banner floors with him on them too: all three sides fight.
		sim.run_hooded_show([
			{"job": "archer", "floor": 80, "banner": true},
			{"job": "thief", "floor": 90, "banner": true},
			{"job": "swordsman", "floor": 100, "banner": true},
		], cap)
		return
	sim.run_hooded_show([
		{"job": "swordsman", "floor": 100},
		{"job": "mage", "floor": 125},
		{"job": "archer", "floor": 150},
	], cap)


## Records the whole game in chapters (see JourneyVideo and
## .github/workflows/journey-video.yml): "--journey-video chapter=<0-5>".
func _journey_video() -> void:
	var ch := 0
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("chapter="):
			ch = int(str(a).substr(8))
	var jv := JourneyVideo.new()
	jv.main = self
	add_child(jv)
	jv.run(ch)


## Records the town (see .github/workflows/town-tour.yml): the whole map from
## above, then a walk past every place in GameMap.tour at normal zoom.
func _town_tour() -> void:
	Game.delete_save()
	Game.new_game()
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.demo_end_shown = true
	Game.quest_done = true
	Game.boss_kills = 1
	Game.change_job("swordsman")
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "start")
	dialog.close()
	hud.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var cap := Label.new()
	cap.position = Vector2(24.0, 660.0)
	cap.add_theme_font_size_override("font_size", 28)
	cap.add_theme_color_override("font_outline_color", Color.BLACK)
	cap.add_theme_constant_override("outline_size", 8)
	layer.add_child(cap)
	# The whole town from above.
	var cam: Camera2D = player.camera
	var rect: Rect2 = map.bounds
	var z := minf(1280.0 / rect.size.x, 720.0 / rect.size.y) * 0.98
	cam.position_smoothing_enabled = false
	cam.limit_left = -100000
	cam.limit_top = -100000
	cam.limit_right = 100000
	cam.limit_bottom = 100000
	cam.zoom = Vector2(z, z)
	cam.position = rect.get_center() - player.global_position
	cap.text = "%s from above  (%d x %d)" % [map.display_name, int(rect.size.x), int(rect.size.y)]
	await _wait(5.0)
	cam.position = Vector2.ZERO
	cam.zoom = Vector2(1.6, 1.6)
	player.set_camera_limits(rect)
	cam.position_smoothing_enabled = true
	# A walk past every place, pausing at each.
	for stop in map.tour:
		var to: Vector2 = stop[0]
		if str(stop[1]) != "":
			cap.text = str(stop[1])
		var last: Vector2 = player.global_position
		var still := 0.0
		var t := 0.0
		while player.global_position.distance_to(to) > 14.0 and t < 14.0:
			Game.touch_move = (to - player.global_position).normalized()
			await get_tree().physics_frame
			t += 1.0 / 60.0
			still += 1.0 / 60.0
			if still >= 1.0:
				if player.global_position.distance_to(last) < 10.0:
					# Stuck on something: hop a little closer.
					player.global_position += (to - player.global_position).normalized() * 24.0
				last = player.global_position
				still = 0.0
		Game.touch_move = Vector2.ZERO
		# Pause to look around at each named place (not at turning points).
		if str(stop[1]) != "":
			await _wait(2.2)
	print("TOWN TOUR DONE")
	get_tree().quit(0)


func _bench() -> void:
	Game.demo = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Game.delete_save()
	Game.new_game()
	title.visible = false
	on_title = false
	Game.in_game = true
	Game.seen_intro = true
	for spot in [["town", "start", Vector2.ZERO], ["field", "west", Vector2(1400.0, 900.0)], ["field", "west", Vector2(500.0, 900.0)], ["hollow", "south", Vector2(1100.0, 800.0)]]:
		await change_map(str(spot[0]), str(spot[1]))
		dialog.close()
		player.invuln = 99999.0
		var at: Vector2 = spot[2]
		if at != Vector2.ZERO:
			player.position = at
		await _wait(2.0)
		await _bench_sample("%s @ %d,%d" % [spot[0], int(at.x), int(at.y)])
		if str(spot[0]) == "town":
			await _bench_town_breakdown()
	# The heaviest scenes: a busy tower floor (weather, 12 monsters, biome
	# props) and an Ashen Banner fight at the top, with companions.
	Game.level = 480
	Game.party = ["brann", "sena"]
	for f in [125, 175, 200]:
		Game.tower_floor = f
		Game.tower_route = 1
		await change_map("tower", "start")
		dialog.close()
		player.invuln = 99999.0
		await _wait(2.0)
		await _bench_sample("tower floor %d (%s)" % [f, map.biome.get("name", "?")])
		if f == 125:
			await _bench_breakdown()
	print("BENCH done")
	get_tree().quit(0)


## Measures the same scene again with one part switched off at a time; the
## drop in process time is roughly what that part costs per frame.
func _bench_breakdown() -> void:
	var parts := {"weather": [], "monsters": [], "props": [], "hud": [hud], "companions": []}
	for n in map.top_fx.get_children():
		if n is Weather:
			parts["weather"].append(n)
	for n in get_tree().get_nodes_in_group("enemies"):
		parts["monsters"].append(n)
	for n in get_tree().get_nodes_in_group("companion"):
		parts["companions"].append(n)
	for n in map.entities.get_children():
		if n is Prop:
			parts["props"].append(n)
	for part in parts:
		var nodes: Array = (parts[part] as Array).filter(func(x) -> bool: return is_instance_valid(x))
		for n in nodes:
			(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
			(n as CanvasItem).visible = false
		await _wait(0.5)
		await _bench_sample("  without %s (%d)" % [part, nodes.size()], 3.0)
		for n in nodes:
			if is_instance_valid(n):
				(n as Node).process_mode = Node.PROCESS_MODE_INHERIT
				(n as CanvasItem).visible = true
		await _wait(0.5)


## The town's cost, part by part (as _bench_breakdown).
func _bench_town_breakdown() -> void:
	var parts := {"townsfolk": [], "animals": [], "npcs": [], "animated props": [], "still props": [], "ground": [map.ground], "hud": [hud]}
	for n in map.entities.get_children():
		if n is Villager:
			parts["townsfolk"].append(n)
		elif n is Critter:
			parts["animals"].append(n)
		elif n is Npc:
			parts["npcs"].append(n)
		elif n is Prop:
			parts["animated props" if (n as Prop).is_processing() else "still props"].append(n)
	for part in parts:
		var nodes: Array = (parts[part] as Array).filter(func(x) -> bool: return is_instance_valid(x))
		for n in nodes:
			(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
			(n as CanvasItem).visible = false
		await _wait(0.5)
		await _bench_sample("  town without %s (%d)" % [part, nodes.size()], 3.0)
		for n in nodes:
			if is_instance_valid(n):
				(n as Node).process_mode = Node.PROCESS_MODE_INHERIT
				(n as CanvasItem).visible = true
		await _wait(0.5)


func _bench_sample(label: String, seconds: float = 5.0) -> void:
	var frames := 0
	var proc := 0.0
	var phys := 0.0
	var draws := 0.0
	var prims := 0.0
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		await get_tree().process_frame
		player.invuln = 99999.0
		frames += 1
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var secs := float(Time.get_ticks_usec() - start) / 1000000.0
	var n := float(maxi(1, frames))
	print("BENCH %s | fps %.1f | process %.2f ms | physics %.2f ms | draw calls %d | primitives %d | enemies %d" % [
		label, float(frames) / secs, proc / n * 1000.0, phys / n * 1000.0, int(draws / n), int(prims / n),
		get_tree().get_nodes_in_group("enemies").size()])


var _smoke_found := [0, ""]


func _smoke_update_found(build: int, url: String, _notes: String) -> void:
	_smoke_found = [build, url]


func _smoke_exit_sealed() -> bool:
	for n in map.ground_fx.get_children():
		var p := n as Portal
		if p != null and p.target_map == "town":
			return p.is_sealed()
	return false


## Gaspar: crafting unlocks with tower floors, and refine belongs to the slot.
func _smoke_smith() -> void:
	var best := Game.tower_best
	Game.tower_best = 0
	var locked := Game.craft("tidesteel_sword")
	Game.tower_best = 200
	Game.gold += 200000
	Game.add_item("ore", 200)
	var job_before := Game.job
	Game.change_job("swordsman")
	var made: Array = []
	for id in ["tidesteel_sword", "bannerbreaker", "ashen_banner_coat", "ashen_mantle", "ashen_greaves"]:
		if Game.craft(str(id)) == "ok":
			made.append(id)
	_talk_smith()
	await _wait(0.05)
	_talk_smith_craft()
	await _wait(0.05)
	dialog.close()
	var atk_before := float(Game.derived()["atk"])
	Game.equip("bannerbreaker")
	var atk_after := float(Game.derived()["atk"])
	Game.refine["weapon"] = 0
	for i in 12:
		Game.try_refine("weapon")
	var slot_lv := Game.refine_slot("weapon")
	Game.equip("iron_sword")
	var kept := Game.refine_slot("weapon") == slot_lv
	print("SMOKE: smith locked ", locked, " made ", made.size(), "/5, bannerbreaker atk x", snappedf(atk_after / atk_before, 0.01), " weapon slot +", slot_lv, " kept after swap ", kept, " craftable now ", Game.craftable().size())
	Game.tower_best = best
	Game.change_job(job_before)


## Rebirth (full game): clearing floor 50 marks you; falling above floor 50
## makes you level 1 again with your gear, cards and a little strength, and
## your past self waits on the floor where you fell.
func _smoke_rebirth() -> void:
	story_in_tests = true
	Game.demo = false
	Game.delete_save()
	Game.new_game()
	Game.prologue_seen = true
	Game.seen_intro = true
	Game.tutorial_step = 99
	Game.boss_kills = 1
	Game.quest_done = true
	Game.level = 140
	Game.stats["str"] = 300
	Game.stats["vit"] = 120
	Game.tower_best = 49
	_set_tower_floor(50)
	await change_map("tower", "start")
	await _smoke_pages("Dorran", 5.0)
	dialog.close()
	player.invuln = 9999.0
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	var pages := await _smoke_pages("Marked by the tower", 20.0)
	dialog.close()
	print("SMOKE: floor 50 story ", pages, " marked ", Game.rebirth_active, " in town ", Game.current_map == "town", " next floor ", Game.tower_floor)
	# Fall on floor 61.
	Game.gold = 5000
	Game.items["red_potion"] = 12
	Game.job_levels[Game.job] = 10
	Game.mastery[Game.job] = 60
	var card_id := str(Data.CARDS.keys()[0])
	var weapon := str(Game.equipment["weapon"])
	Game.slotted[weapon] = card_id
	Game.tower_floor = 61
	await change_map("tower", "start")
	dialog.close()
	player.invuln = 0.0
	player.receive_hit(1.0e18, "neutral", 0.0, Vector2.ZERO)
	var reborn := await _smoke_pages("Reborn", 10.0)
	dialog.close()
	print("SMOKE: reborn ", reborn.has("Reborn"), " life ", Game.rebirths + 1, " level ", Game.level, " stats reset ", Game.stats["str"] == 1, " bonus kept ", Game.stat_total("str") > 1.0, " gold ", Game.gold, " potions ", Game.item_count("red_potion"), " weapon kept ", Game.equipment["weapon"] == weapon, " card back ", Game.cards.has(card_id) and Game.slotted.is_empty(), " job lv ", Game.job_levels[Game.job], " mastery ", Game.mastery.size(), " start floor ", Game.tower_floor, " ghost on ", Game.ghost.get("floor", -1), " achievement ", Game.has_achievement("reborn"))
	# Your past self waits on floor 61, once the floor is clear.
	Game.level = 150
	Game.tower_floor = 61
	await change_map("tower", "start")
	dialog.close()
	player.invuln = 9999.0
	var saw_ghost := false
	for i in 6:
		for n in map.entities.get_children():
			if n is Ghost:
				saw_ghost = true
		_smoke_kill_all()
		await _wait(0.5)
	print("SMOKE: ghost seen ", saw_ghost, " laid to rest ", Game.ghost.is_empty(), " achievement ", Game.has_achievement("laid_to_rest"))
	# A torn page: the 100th floor climbed drops page 1 of the journal.
	Game.floors_climbed = 99
	Game.pages_found = 0
	Game.tower_floor = 62
	await change_map("tower", "start")
	dialog.close()
	player.invuln = 9999.0
	for i in 3:
		_smoke_kill_all()
		await _wait(0.4)
	var page_drop: LootDrop = null
	for n in map.entities.get_children():
		if n is LootDrop and (n as LootDrop).kind == "page":
			page_drop = n
	if page_drop != null:
		player.global_position = page_drop.global_position
	var page_titles := await _smoke_pages("A torn page · 1 of 10", 6.0)
	dialog.close()
	menu.open()
	menu._set_tab("cards")
	close_menu()
	print("SMOKE: torn page picked up ", Game.pages_found == 1, " (still lying there: ", page_drop != null, ") read ", page_titles.has("A torn page · 1 of 10"), " found ", Game.pages_found, " climbed ", Game.floors_climbed)
	story_in_tests = false


## The town: every NPC and both gates can be walked to from the start, and
## the townsfolk and animals are about and react to you.
func _smoke_town_layout() -> void:
	Game.boss_kills = maxi(1, Game.boss_kills)
	await change_map("town", "start")
	dialog.close()
	await get_tree().physics_frame
	var space := map.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = 10.5
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = 1
	var step := 12.0
	var rect: Rect2 = map.bounds
	var cols := int(rect.size.x / step)
	var rows := int(rect.size.y / step)
	var start: Vector2 = map.spawns["start"]
	var seen := {}
	var todo: Array = [Vector2i(int(start.x / step), int(start.y / step))]
	seen[todo[0]] = true
	var reach: Array = []
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		reach.append(Vector2(float(c.x) * step, float(c.y) * step))
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 1 or n.y < 1 or n.x >= cols or n.y >= rows or seen.has(n):
				continue
			seen[n] = true
			q.transform = Transform2D(0.0, Vector2(float(n.x) * step, float(n.y) * step))
			if space.intersect_shape(q, 1).is_empty():
				todo.append(n)
	var npc_ok := 0
	var npc_n := 0
	var stuck: Array = []
	for n in get_tree().get_nodes_in_group("interactable"):
		var nd := n as Node2D
		if nd == null:
			continue
		npc_n += 1
		if _smoke_near(reach, nd.global_position, 52.0):
			npc_ok += 1
		else:
			stuck.append(str(nd.get("npc_id")))
	var gates_ok := 0
	var gates_n := 0
	for n in map.ground_fx.get_children():
		if n is Portal:
			gates_n += 1
			if _smoke_near(reach, (n as Portal).global_position, 30.0):
				gates_ok += 1
	var folk := 0
	var animals := 0
	for n in map.entities.get_children():
		if n is Villager:
			folk += 1
		elif n is Critter:
			animals += 1
	print("SMOKE: town ", int(rect.size.x), "x", int(rect.size.y), " reachable ", reach.size(), " cells, npcs ", npc_ok, "/", npc_n, " gates ", gates_ok, "/", gates_n, " cut off ", stuck, " townsfolk ", folk, " animals ", animals)
	# Walk up to a bird and a chicken.
	var bird: Critter = null
	var hen: Critter = null
	for n in map.entities.get_children():
		var cr := n as Critter
		if cr != null and cr.kind == "bird" and bird == null:
			bird = cr
		if cr != null and cr.kind == "chicken" and hen == null:
			hen = cr
	player.global_position = bird.global_position + Vector2(40.0, 30.0)
	await _wait(0.3)
	var flew := bird.state == "fly"
	player.global_position = hen.global_position + Vector2(30.0, 0.0)
	await _wait(0.2)
	print("SMOKE: town life bird flew ", flew, " chicken ran ", hen.state == "flee")


func _smoke_near(points: Array, at: Vector2, within: float) -> bool:
	for p in points:
		if (p as Vector2).distance_to(at) <= within:
			return true
	return false


## The tower's fighting styles, one monster at a time against the hero.
func _smoke_styles() -> void:
	story_in_tests = false
	Game.demo = false
	Game.delete_save()
	Game.new_game()
	Game.prologue_seen = true
	Game.seen_intro = true
	Game.tutorial_step = 99
	Game.boss_kills = 1
	Game.level = 60
	_set_tower_floor(23)
	await change_map("tower", "start")
	dialog.close()
	player.invuln = 99999.0
	var at: Vector2 = player.global_position
	var found := {}
	for id in Data.MONSTERS.keys():
		var inf: Dictionary = Data.MONSTERS[id]
		var st := str(inf.get("ai", ""))
		if Monster.STYLE_HINTS.has(st) and not found.has(st) and not bool(inf.get("rare", false)):
			found[st] = str(id)
	var count := {}
	for id in Data.MONSTERS.keys():
		var st: String = str((Data.MONSTERS[id] as Dictionary).get("ai", ""))
		if Monster.STYLE_HINTS.has(st):
			count[st] = int(count.get(st, 0)) + 1
	print("SMOKE: styles in the tower ", count)
	# Burrower: goes under, can't be hit there, comes back up.
	_smoke_clear_enemies()
	var b := _smoke_spawn(str(found["burrower"]), at + Vector2(240.0, 0.0))
	var went_under := false
	var hit_under := -1.0
	var came_up := false
	for i in 480:
		await get_tree().physics_frame
		if not is_instance_valid(b):
			break
		if b.buried and not went_under:
			went_under = true
			hit_under = b.receive_hit(9999.0, "neutral", 0.0, Vector2.ZERO)
		if went_under and not b.buried:
			came_up = true
			break
	print("SMOKE: burrower ", found["burrower"], " under ", went_under, " hit while under ", hit_under, " came up ", came_up)
	# Shaman: heals a hurt friend; hitting it mid-chant stops the heal.
	_smoke_clear_enemies()
	var sh := _smoke_spawn(str(found["shaman"]), at + Vector2(220.0, 0.0))
	var friend := _smoke_spawn("mochi", at + Vector2(200.0, 80.0))
	friend.hp = friend.max_hp * 0.4
	var hp0 := friend.hp
	var healed := false
	for i in 600:
		await get_tree().physics_frame
		if is_instance_valid(friend) and friend.hp > hp0 + 1.0:
			healed = true
			break
	var interrupted := false
	if is_instance_valid(sh):
		sh._enter("channel")
		sh.receive_hit(1.0, "neutral", 0.0, Vector2.ZERO)
		interrupted = sh.state == "recover"
	print("SMOKE: shaman ", found["shaman"], " healed ", healed, " interrupted ", interrupted)
	# Shield-bearer: a quarter of the damage from the front.
	_smoke_clear_enemies()
	var kn := _smoke_spawn(str(found["shield"]), at + Vector2(70.0, 0.0))
	await get_tree().physics_frame
	kn.target = player
	kn.state = "idle"
	kn.shield_dir = (player.global_position - kn.global_position).normalized()
	kn.max_hp = 1.0e9
	kn.hp = 1.0e9
	var front := 0.0
	var back := 0.0
	var away := (kn.global_position - player.global_position).normalized()
	for i in 6:
		front += kn.receive_hit(20000.0, "neutral", 0.0, away * 50.0)
		back += kn.receive_hit(20000.0, "neutral", 0.0, -away * 50.0)
	print("SMOKE: shield ", found["shield"], " front/back damage ", snappedf(front / maxf(1.0, back), 0.01))
	# Bomber: rushes in and blows itself up.
	_smoke_clear_enemies()
	var bo := _smoke_spawn(str(found["bomber"]), at + Vector2(160.0, 0.0))
	var boom := {}
	bo.died.connect(func(m): boom["exploded"] = (m as Monster).exploded)
	for i in 600:
		await get_tree().physics_frame
		if boom.has("exploded"):
			break
	var blew := bool(boom.get("exploded", false))
	print("SMOKE: bomber ", found["bomber"], " exploded ", blew)
	# Summoner: calls familiars, which vanish when it falls.
	_smoke_clear_enemies()
	var su := _smoke_spawn(str(found["summoner"]), at + Vector2(260.0, 0.0))
	var most := 0
	for i in 480:
		await get_tree().physics_frame
		if not is_instance_valid(su):
			break
		most = maxi(most, su.familiars.size())
		if most >= 2:
			break
	var before := get_tree().get_nodes_in_group("enemies").size()
	if is_instance_valid(su):
		su.receive_hit(1.0e12, "neutral", 0.0, Vector2.ZERO)
	await _wait(0.3)
	var left := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		if (n as Node).has_meta("summoned") and not (n as Monster).is_dead:
			left += 1
	print("SMOKE: summoner ", found["summoner"], " familiars ", most, " enemies before ", before, " familiars left after ", left, " fragments from familiars ", Game.fragments.get("twin_mochi", 0))
	# Sniper: aims, then fires.
	_smoke_clear_enemies()
	var sn := _smoke_spawn(str(found["sniper"]), at + Vector2(380.0, 0.0))
	var aimed := false
	var fired := false
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(sn):
			break
		if sn.state == "windup":
			aimed = true
		if aimed and sn.state == "recover":
			fired = true
			break
	print("SMOKE: sniper ", found["sniper"], " aimed ", aimed, " fired ", fired)
	_smoke_clear_enemies()


## The hooded figure: he reads the journal, fights the floor's monsters (and
## they fight him), answers your potions and rolls, leaves you standing when
## his blow would knock you out, and vanishes when driven down.
func _smoke_hooded() -> void:
	story_in_tests = false
	Game.demo = false
	Game.delete_save()
	Game.new_game()
	Game.prologue_seen = true
	Game.seen_intro = true
	Game.tutorial_step = 99
	Game.boss_kills = 1
	Game.level = 70
	Game.rebirth_active = true
	Game.gold = 1000
	_set_tower_floor(63)
	await change_map("tower", "start")
	dialog.close()
	# The journal: a fire mage who keeps away and drinks a lot.
	Game.journal = {}
	for i in 60:
		Journal.note_action(330.0)
		Journal.note_hit("fire")
	Journal.note_fight(120.0)
	for i in 4:
		Journal.note_potion()
	print("SMOKE: journal answers ", Journal.answers(), " element ", Journal.main_element(), " hint ", Journal.hint("element"))
	Journal.fade()
	print("SMOKE: journal faded actions ", snappedf(float(Game.journal.get("actions", 0.0)), 0.1))
	# When he may turn up.
	Game.hooded = {"met": 1, "wait": 1}
	var waited := not HoodedFigure.may_appear(63) and int(Game.hooded["wait"]) == 0
	Game.rebirth_active = false
	var unmarked := not HoodedFigure.may_appear(63)
	Game.rebirth_active = true
	print("SMOKE: hooded waits ", waited, " not before marked ", unmarked, " never on 200 ", not HoodedFigure.may_appear(200), " chance 60/150 ", snappedf(HoodedFigure.chance(60), 0.01), "/", snappedf(HoodedFigure.chance(150), 0.01))
	# Three-way: a monster next to him goes for him, and he for it.
	_smoke_clear_enemies()
	await get_tree().physics_frame
	player.invuln = 99999.0
	var at: Vector2 = player.global_position
	var h := map.spawn_hooded()
	h.global_position = at + Vector2(0.0, -420.0)
	var m := _smoke_spawn("mochi", h.global_position + Vector2(90.0, 0.0))
	m.max_hp = 999999.0
	m.hp = m.max_hp
	var m_hit := false
	var h_hit := false
	var h_hp := h.hp
	for i in 360:
		await get_tree().physics_frame
		if not is_instance_valid(h) or not is_instance_valid(m):
			break
		if m.hp < m.max_hp:
			m_hit = true
		if h.hp < h_hp:
			h_hit = true
		if m_hit and h_hit:
			break
	print("SMOKE: hooded answers ", h.answers, " resists ", h.resist_el, " met ", Game.hooded.get("met"), " monster targets him ", is_instance_valid(m) and m.target == h, " he hits it ", m_hit, " it hits him ", h_hit)
	var before := h.hp
	h.receive_hit(100.0, "fire", 0.0, Vector2.ZERO)
	var fire_cut := before - h.hp
	before = h.hp
	h.receive_hit(100.0, "neutral", 0.0, Vector2.ZERO)
	print("SMOKE: hooded fire resisted ", fire_cut < before - h.hp)
	var kv := h.knock_velocity
	h.receive_hit(10.0, "neutral", 0.0, Vector2(600.0, 0.0))
	print("SMOKE: hooded not knocked back ", h.knock_velocity == kv)
	if is_instance_valid(m):
		m.queue_free()
	# He comes for you, says what he's learned, answers a potion.
	h.global_position = at + Vector2(0.0, -200.0)
	Game.items["red_potion"] = 5
	player.hp = player.max_hp * 0.5
	var greeted := false
	for i in 120:
		await get_tree().physics_frame
		if h._greeted:
			greeted = true
			break
	var answered := false
	h.potion_cd = 0.0
	player.potion_cd = 0.0
	player.drink_potion()
	for n in map.ground_fx.get_children():
		var tg := n as Telegraph
		if tg != null and tg.source == h and tg.global_position.distance_to(player.global_position) < 10.0:
			answered = true
	print("SMOKE: hooded greets ", greeted, " target is you ", h.target == player, " answers a potion ", answered)
	# His job skills: from a distance he reaches for one of them.
	var used := []
	h.global_position = player.global_position + Vector2(0.0, -260.0)
	for k in h._cds.keys():
		h._cds[k] = 0.0
	h._skill_gap = 0.0
	h.attack_cd = 0.0
	for i in 300:
		await get_tree().physics_frame
		for k in h._cds.keys():
			if float(h._cds[k]) > float(HoodedFigure.SKILL_CD[k]) - 0.05 and not used.has(k):
				used.append(k)
		if used.size() >= 2 or not is_instance_valid(h):
			break
	print("SMOKE: hooded skills used ", used)
	# Out of stamina: he rains on you, even straight after another skill.
	h._cds["rain"] = 0.0
	h._skill_gap = 1.0
	h.attack_cd = 0.0
	h._enter("idle")
	player.stamina = 0.0
	var rained := false
	for i in 30:
		await get_tree().physics_frame
		player.stamina = 0.0
		if float(h._cds["rain"]) > 0.0 or float(h._cds["storm"]) > float(HoodedFigure.SKILL_CD["storm"]) - 0.05:
			rained = true
			break
	player.stamina = player.max_stamina
	print("SMOKE: hooded punishes no stamina ", rained)
	# His blow would knock you out: 1 HP, gold taken, he's gone.
	player.invuln = 0.0
	player.hp = 5.0
	Fx.hitter = h
	player.receive_hit(99999.0, "neutral", 0.0, Vector2.ZERO)
	Fx.hitter = null
	print("SMOKE: hooded spares you ", not player.is_dead and player.hp == 1.0, " gold left ", Game.gold, " gone ", HoodedFigure.active == null, " spared ", Game.hooded.get("spared"))
	await get_tree().physics_frame
	# Driven off: below a quarter of his HP he vanishes and pays out.
	player.invuln = 99999.0
	var h2 := map.spawn_hooded()
	h2.global_position = at + Vector2(0.0, -300.0)
	await get_tree().physics_frame
	var xp0 := Game.xp
	var lvl0 := Game.level
	# A critical hit ignores defense: from 27% down to about 23%.
	h2.hp = h2.max_hp * 0.27
	h2.receive_hit(h2.max_hp * 0.04 / (1.4 * maxf(0.01, 1.0 - h2.gear_cut)), "neutral", 1.0, Vector2.ZERO)
	await get_tree().physics_frame
	print("SMOKE: hooded driven off ", not is_instance_valid(h2) or h2.is_dead, " xp gained ", Game.xp != xp0 or Game.level != lvl0, " driven ", Game.hooded.get("driven"), " achievement ", Game.has_achievement("not_yet"))
	# He bars the way up: clearing the floor while he's here opens only the
	# exit, and the next-floor portals open once he's gone (here: his time
	# runs out, 2.5 minutes after he appeared).
	_smoke_clear_enemies()
	await get_tree().physics_frame
	var h3 := map.spawn_hooded()
	h3.global_position = at + Vector2(0.0, -420.0)
	await get_tree().physics_frame
	var clock_ok := absf(h3.time_left() - HoodedFigure.STAY_TIME) < 2.0
	map.alive = 1
	map.cleared = false
	map._on_tower_monster_died(null)
	await get_tree().physics_frame
	var shut := map.cleared and map.routes_waiting and _smoke_route_portals() == 0
	h3._time_up()
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("SMOKE: hooded bars the way up ", shut, " clock ", clock_ok, " gone ", HoodedFigure.active == null, " way up open ", not map.routes_waiting and _smoke_route_portals() > 0, " timed out ", Game.hooded.get("timed_out"))
	_smoke_clear_enemies()
	await get_tree().physics_frame


func _smoke_route_portals() -> int:
	var n := 0
	for c in map.ground_fx.get_children():
		var p := c as Portal
		if p != null and p.target_map == "tower_goto":
			n += 1
	return n


## Phone stability helpers: the frame-rate setting cycles 60 -> 30 -> max and
## takes effect at once; Android exit reasons are empty off Android; crash
## reports carry them.
func _smoke_stability() -> void:
	var was := Settings.frame_rate
	var seen: Array = []
	for i in 3:
		Settings.next_frame_rate()
		seen.append([Settings.frame_rate, Engine.max_fps])
	Settings.frame_rate = was
	Settings.apply_frame_rate()
	Settings.save_settings()
	# Errors and warnings go into the crash trail as they happen (a warning
	# here, as the smoke test fails on any error); music restarts itself.
	var calls0 := ErrorCatcher.calls
	push_warning("smoke check warning")
	var direct := ErrorCatcher.new()
	direct._log_error("f", "res://smoke.gd", 1, "", "smoke check direct", false, Logger.ERROR_TYPE_SCRIPT, [])
	# The error log: kept with its call chain, repeats counted, shown in Settings.
	var entries0 := ErrorLog.entries.size()
	direct._log_error("g", "res://smoke.gd", 2, "", "smoke check logged", false, Logger.ERROR_TYPE_SCRIPT, Engine.capture_script_backtraces())
	direct._log_error("g", "res://smoke.gd", 2, "", "smoke check logged", false, Logger.ERROR_TYPE_SCRIPT, Engine.capture_script_backtraces())
	ErrorLog.flush()
	var newest: Dictionary = ErrorLog.entries[ErrorLog.entries.size() - 1] if not ErrorLog.entries.is_empty() else {}
	var stack_ok := (newest.get("stack", []) as Array).size() > 0 and str((newest.get("stack", []) as Array)[0]).contains("main.gd")
	open_menu()
	menu._set_tab("settings")
	menu._show_errors()
	await _wait(0.1)
	var shown := dialog.is_open and dialog.body_lbl.text.contains("smoke check logged")
	dialog.close()
	print("SMOKE: error log kept %s, call chain %s, repeats counted %s, shown %s, link %s" % [ErrorLog.entries.size() > entries0, stack_ok, int(newest.get("count", 0)) == 2, shown, ErrorLog.report_link().contains("smoke%20check%20logged")])
	Sfx.play_music("town")
	Sfx._music.finished.emit()
	var trail := FileAccess.get_file_as_string(CrashTrail.PATH)
	print("SMOKE: catcher called by Godot ", ErrorCatcher.calls - calls0, " warning in trail ", trail.contains("smoke check warning"), " direct in trail ", trail.contains("smoke check direct"), " music restarts ", trail.contains("music: town from the top") and Sfx._music.playing)
	var link := Settings.crash_report_link("trail", "log", "Android: crash (native code) [5]")
	print("SMOKE: frame rates ", seen, " android exits off android '", CrashTrail.android_exits(), "' report has reason ", link.uri_decode().contains("crash (native code)"))


## Tower hazards (TowerHazards): each demo biome has its own; they hurt by a
## share of max HP, rolling gets you through, deep water slows you and stops
## rolls, barrels blow up the monsters next to them, and the Banner steps out
## of danger.
func _smoke_hazards() -> void:
	Game.delete_save()
	Game.new_game()
	Game.prologue_seen = true
	Game.seen_intro = true
	Game.tutorial_step = 99
	Game.quest_done = true
	Game.boss_kills = 1
	Game.demo_end_shown = true
	Game.level = 80
	var counts := {}
	for f in [5, 15, 25, 35, 48]:
		_set_tower_floor(f)
		await change_map("tower", "start")
		dialog.close()
		var kinds := {}
		for n in get_tree().get_nodes_in_group(Hazard.GROUP):
			var k := str((n as Hazard).kind)
			kinds[k] = int(kinds.get(k, 0)) + 1
		var barrels := get_tree().get_nodes_in_group("breakables").size()
		if barrels > 0:
			kinds["barrel"] = barrels
		counts[f] = kinds
	print("SMOKE: hazards by floor ", counts, " hints ", Game.hazards_seen.size())
	# Test each one on its own: no monsters, no other hazards.
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group(Hazard.GROUP):
		n.queue_free()
	await _wait(0.1)
	map.cleared = true
	var here := Vector2(650.0, 600.0)
	player.global_position = here
	player.hp = player.max_hp
	player.invuln = 0.0
	var rock := Hazard.new()
	rock.kind = "strike"
	rock.position = here
	Fx.add_ground(rock)
	await get_tree().process_frame
	var steer := Hazard.steer(get_tree(), here + Vector2(12.0, 0.0), 12.0)
	await _wait(1.3)
	var took := 1.0 - player.hp / player.max_hp
	player.hp = player.max_hp
	player.global_position = here
	player.knock_velocity = Vector2.ZERO
	var rock2 := Hazard.new()
	rock2.kind = "strike"
	rock2.position = here
	Fx.add_ground(rock2)
	await _wait(0.7)
	player.invuln = 1.0
	await _wait(0.6)
	print("SMOKE: hazard rock took ", snappedf(took, 0.01), " rolled through ", is_equal_approx(player.hp, player.max_hp), " banner steps away ", steer.x > 0.0)
	# Lava: erupts along the crack.
	player.global_position = here
	player.knock_velocity = Vector2.ZERO
	player.invuln = 0.0
	player.hp = player.max_hp
	var lava := Hazard.new()
	lava.kind = "lava"
	lava.length = 200.0
	lava.share_you = 0.16
	lava.position = here - Vector2(100.0, 0.0)
	Fx.add_ground(lava)
	await get_tree().process_frame
	lava._next("warn", 0.1)
	await _wait(0.6)
	print("SMOKE: hazard lava took ", snappedf(1.0 - player.hp / player.max_hp, 0.01))
	lava.queue_free()
	# Deep water: slower, and no rolling.
	player.global_position = here
	player.knock_velocity = Vector2.ZERO
	player.hp = player.max_hp
	var pool := Hazard.new()
	pool.kind = "water"
	pool.radius = 120.0
	pool.position = here
	Fx.add_ground(pool)
	await _wait(0.2)
	var slowed := player.move_mult()
	player.stamina = 999.0
	player._try_roll(Vector2.RIGHT)
	print("SMOKE: hazard water slows ", slowed < 1.0, " in water ", Hazard.in_water(get_tree(), here), " no roll ", player.roll_time <= 0.0)
	pool.queue_free()
	await _wait(0.2)
	# A barrel next to a monster: you hit it, it blows up the monster.
	var mon := _smoke_spawn("mochi", here + Vector2(260.0, 0.0))
	mon.stun = 5.0
	var barrel := Barrel.new()
	barrel.setup_barrel(here + Vector2(300.0, 0.0))
	Fx.add_entity(barrel)
	await get_tree().process_frame
	var targeted := Fx.player_targets(get_tree()).has(barrel)
	var mon_hp := mon.hp
	barrel.receive_hit(1.0, "neutral", 0.0, Vector2.ZERO)
	await _wait(Barrel.FUSE + 0.3)
	var mon_took := 1.0 if not is_instance_valid(mon) or mon.is_dead else 1.0 - mon.hp / mon_hp
	print("SMOKE: hazard barrel your target ", targeted, " blew up ", not is_instance_valid(barrel), " monster took ", snappedf(mon_took, 0.01), " you safe ", is_equal_approx(player.hp, player.max_hp))
	map.cleared = false


## Floors 51-200: every biome's hazards are there, and each one runs
## through all its phases (sped up) without errors, hurting and pushing.
func _smoke_deep_hazards() -> void:
	Game.demo = false
	Game.level = 200
	# Hazards hurt by a share of max HP: don't let a pile-up end the test.
	Player.film_no_death = true
	var report: Array = []
	var looks_seen := {}
	var hurt_any := false
	var pushed := false
	for f in range(55, 200, 10):
		while changing:
			await _wait(0.1)
		_set_tower_floor(f)
		await change_map("tower", "start")
		dialog.close()
		if map.map_id != "tower":
			report.append("%d: not a tower floor (%s)" % [f, map.map_id])
			continue
		var kinds := {}
		for n in get_tree().get_nodes_in_group(Hazard.GROUP):
			var h := n as Hazard
			var k := h.kind + ("/" + h.look if h.look != "" else "")
			kinds[k] = int(kinds.get(k, 0)) + 1
			looks_seen[k] = true
		var barrels := get_tree().get_nodes_in_group("breakables").size()
		if barrels > 0:
			kinds["barrels"] = barrels
		report.append("%d %s %s" % [f, str(map.biome.get("name", "?")), str(kinds)])
		# Run them fast: every fifth of a second, skip each one's wait.
		var hp0: float = player.max_hp
		for i in 6:
			if changing or map.map_id != "tower":
				break
			# Stay in the middle (a shove mustn't carry you into a portal).
			player.global_position = Vector2(650.0, 600.0)
			for n in get_tree().get_nodes_in_group(Hazard.GROUP):
				var h := n as Hazard
				h.t = h.wait
				# Put yourself in a few of them.
				if i == 3 and (h.kind == "spikes" or h.kind == "geyser" or h.kind == "saw"):
					player.global_position = h.global_position + (h._blade() if h.kind == "saw" else Vector2.ZERO)
			if player.knock_velocity.length() > 60.0:
				pushed = true
			await _wait(0.2)
			if player.hp < hp0:
				hurt_any = true
			player.hp = player.max_hp
			player.invuln = 0.0
	for r in report:
		print("SMOKE: deep hazards ", r)
	print("SMOKE: deep hazards %d kinds, hurt you %s, pushed you %s" % [looks_seen.size(), hurt_any, pushed])
	Player.film_no_death = false
	# Back on a demo floor before the demo rules return (floor 195 in the
	# demo would end it).
	while changing:
		await _wait(0.1)
	_set_tower_floor(48)
	await change_map("tower", "start")
	dialog.close()
	Game.demo = not Edition.FULL


## Accessibility: screen shake off, bigger text, colour-blind-safe warnings,
## and the touch layout (left-handed, moved and resized buttons).
## The new opening's pieces and the hooded figure's trail in the tower.
func _smoke_trail() -> void:
	var was := story_in_tests
	story_in_tests = true
	get_tree().paused = false
	var name_ok := Story.named("Hi %s!") == "Hi %s!" % Game.hero()
	var journal_was: Dictionary = Game.journal.duplicate(true)
	Game.journal = {"fight": 420.0, "actions": 120.0, "rolls": 66.0}
	var habit_ok := Story.habit_line() == str(Story.HABITS["rolls"])
	Game.journal = {}
	var habit_none := Story.habit_line() == Story.HABIT_NONE
	Game.journal = journal_was
	# Typing a name, and leaving it empty.
	_smoke_ask()
	await _wait(0.2)
	dialog.entry.text = "Tess"
	dialog.close()
	await _wait(0.1)
	var ask_ok := _smoke_name == "Tess"
	_smoke_ask()
	await _wait(0.2)
	dialog.close()
	await _wait(0.1)
	var fallback_ok := _smoke_name == "Ash" and not dialog.entry.visible
	get_tree().paused = false
	_set_tower_floor(12)
	await change_map("tower", "start")
	player.invuln = 9999.0
	# A few steps in, clear of the exit portal.
	player.global_position = player.global_position.move_toward(map.bounds.get_center(), 150.0)
	var here := map
	# The opening's props, night and captions.
	var at: Vector2 = player.global_position
	var cart := StoryProps.Cart.new()
	cart.position = at + Vector2(70.0, 0.0)
	map.entities.add_child(cart)
	cart.tip()
	var lantern := StoryProps.Lantern.new()
	lantern.position = at + Vector2(-70.0, 0.0)
	map.entities.add_child(lantern)
	var glow := StoryProps.Glow.new()
	glow.position = at
	map.entities.add_child(glow)
	var night := CanvasModulate.new()
	night.color = Color(0.28, 0.32, 0.56)
	map.add_child(night)
	var cap := _black_caption(Story.COLD_OPEN_VOICE)
	await _wait(0.6)
	_drop_caption(cap)
	for n in [cart, lantern, night]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	await _wait(1.4)
	var props_ok := not is_instance_valid(glow) and not is_instance_valid(cap)
	# Floor 10's scene, skipped with a tap.
	Game.story.erase("trail_10")
	_hooded_scene(10)
	await _wait(0.95)
	var cine := _find_cinema()
	var shown := cutscene and cine != null
	if cine != null:
		cine.skipped = true
	var t := 0.0
	while cutscene and t < 6.0:
		await _wait(0.1)
		t += 0.1
	var scene_ok := shown and not cutscene and Game.story.has("trail_10") and player.process_mode == Node.PROCESS_MODE_INHERIT and _find_cinema() == null and hud.visible
	# Floor 15's rescue: the nearest monster is cut down.
	var rescue_ok := true
	var target: Monster = null
	for n in get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m != null and not m.is_dead:
			target = m
			break
	if target != null:
		Game.story.erase("trail_15")
		target.global_position = player.global_position + Vector2(50.0, 0.0)
		await _hooded_rescue(target)
		rescue_ok = (not is_instance_valid(target) or target.is_dead) and Game.story.has("trail_15") and _find_cinema() == null
	# Memory slips: which one is due, by life and by who you talk to.
	var reb_was := Game.rebirths
	var story_was: Dictionary = Game.story.duplicate(true)
	for k in ["slip_2", "slip_10", "slip_25"]:
		Game.story.erase(k)
	Game.rebirths = 0
	var none_yet := Story.slip_for("elder").is_empty() and Story.slip_for("merchant").is_empty()
	Game.rebirths = 1
	var s2 := Story.slip_for("elder")
	var pim_early := Story.slip_for("merchant").is_empty()
	Game.rebirths = 29
	var first_owed := not s2.is_empty() and int(Story.slip_for("elder")[0]) == 2
	Game.story["slip_2"] = true
	var s25 := Story.slip_for("elder")
	var s10 := Story.slip_for("merchant")
	var slips_ok := none_yet and not s2.is_empty() and int(s2[0]) == 2 and pim_early and first_owed and not s25.is_empty() and int(s25[0]) == 25 and not s10.is_empty() and int(s10[0]) == 10
	Game.rebirths = reb_was
	Game.story = story_was
	var shield := StoryProps.Shield.new()
	shield.position = player.global_position
	map.entities.add_child(shield)
	await _wait(StoryProps.Shield.LIFE + 0.3)
	var shield_ok := not is_instance_valid(shield)
	print("SMOKE: story slips %s, shield %s" % [slips_ok, shield_ok])
	# The floating-hands look: drawn standing, attacking and rolling.
	var style_was := Settings.hero_style
	Settings.hero_style = "floating"
	player.invuln = 9999.0
	player.attack_cd = 0.0
	player._basic_attack()
	await _wait(0.3)
	player.sp = 999.0
	player._try_roll(Vector2.RIGHT)
	await _wait(0.6)
	player.queue_redraw()
	await _wait(0.2)
	# The sprite look: every class's sheet and the companions' load, and are drawn.
	Settings.hero_style = "sprites"
	var sheet_ok := true
	for sheet_job in ["swordsman", "mage", "archer", "acolyte", "thief"]:
		sheet_ok = sheet_ok and Player.sprite_sheet(str(sheet_job)) != null
	for sheet_comp in ["brann", "sena", "kit"]:
		sheet_ok = sheet_ok and Player.companion_sheet(str(sheet_comp)) != null
	for sheet_role in ["swordsman", "mage", "priest", "assassin", "paladin", "leader"]:
		sheet_ok = sheet_ok and Rival.banner_sheet(str(sheet_role)) != null
	player.attack_cd = 0.0
	player._basic_attack()
	await _wait(0.3)
	player._try_roll(Vector2.LEFT)
	await _wait(0.6)
	player.queue_redraw()
	# Monsters in the sprite look, King Mochi with his crown.
	var parade: Array = []
	for k in ["mochi", "buzzbee", "hopkin", "skelly_pup", "king_mochi"]:
		var sm := _smoke_spawn(str(k), player.global_position + Vector2(120.0 + 40.0 * float(parade.size()), 0.0))
		sm.on_show = true
		parade.append(sm)
	await _wait(0.4)
	var mon_ok := true
	for sm in parade:
		var smm: Monster = sm
		mon_ok = mon_ok and is_instance_valid(smm) and smm.SPRITE_REGIONS.has(smm.kind)
		smm.queue_free()
	await _wait(0.2)
	# Objects in the sprite look: a few props and an explosive barrel, drawn.
	var objs: Array = []
	for k in ["tree", "crates", "barrel", "mushroom", "pillar"]:
		objs.append(map.add_prop(str(k), player.global_position + Vector2(-150.0 - 50.0 * float(objs.size()), 60.0)))
	var sb := Barrel.new()
	sb.setup_barrel(player.global_position + Vector2(-160.0, -80.0))
	map.entities.add_child(sb)
	objs.append(sb)
	await _wait(0.3)
	var objs_ok := PropSprites.has("barrel_explosive") and PropSprites.has("house_red") and PropSprites.has("house_blue") and PropSprites.has("fountain_base") and PropSprites.has("forge") and PropSprites.has("guildhall") and PropSprites.has("kitchen") and PropSprites.has("rack") and PropSprites.has("board") and PropSprites.has("anvil") and PropSprites.has("statue") and PropSprites.has("dummy") and ResourceLoader.exists("res://assets/sprites/town_ground.png") and ResourceLoader.exists("res://assets/sprites/folk.png") and TowerSprites.texture() != null and TowerSprites.REGIONS.size() >= 220 and TrapSprites.texture() != null and load("res://assets/sprites/tiles/the_summit_plaza.png") != null and load("res://assets/sprites/tiles/pool_bog.png") != null and FolkSprites.has("cat_sleep") and FolkSprites.has("keeper") and PropSprites.has(str(PropSprites.FOR_KIND["tree"]))
	for o in objs:
		if is_instance_valid(o):
			(o as Node).queue_free()
	Settings.hero_style = style_was
	print("SMOKE: floating hero drawn, sprite sheet %s, monster sprites %s, objects %s" % [sheet_ok, mon_ok, objs_ok])
	if map != here:
		print("SMOKE: story trail left floor 12 early, map ", map.map_id if map != null else "?")
	print("SMOKE: story name %s, ask %s, fallback %s, habit %s/%s, props %s, scene %s, rescue %s" % [name_ok, ask_ok, fallback_ok, habit_ok, habit_none, props_ok, scene_ok, rescue_ok])
	story_in_tests = was


var _smoke_name := ""


func _smoke_ask() -> void:
	_smoke_name = await dialog.ask("Elder Mira", Story.NAME_ASK, "Your name", "That's my name", "Ash")


func _find_cinema() -> Cinema:
	for c in get_children():
		if c is Cinema and not (c as Node).is_queued_for_deletion():
			return c as Cinema
	return null


func _smoke_access() -> void:
	Settings.screen_shake = false
	Fx.shake_strength = 0.0
	Fx.shake(6.0)
	var no_shake := Fx.shake_strength == 0.0
	Settings.screen_shake = true
	Settings.text_size = 2
	var big := Ui.label("Test", 20)
	var big_px := big.get_theme_font_size("font_size")
	big.free()
	Settings.text_size = 0
	Settings.cb_warnings = true
	var amber := Hazard.warn_color(Color(1.0, 0.2, 0.2, 0.5)).is_equal_approx(Color(Hazard.CB_WARN.r, Hazard.CB_WARN.g, Hazard.CB_WARN.b, 0.5))
	await _wait(0.2)
	Settings.cb_warnings = false
	var plain := Hazard.warn_color(Color(1.0, 0.2, 0.2, 0.5)).is_equal_approx(Color(1.0, 0.2, 0.2, 0.5))
	var atk0: Vector2 = touch._item_center("attack")
	Settings.touch_left = true
	var atk_left: Vector2 = touch._item_center("attack")
	var mirrored := absf(atk_left.x - (touch.size.x - atk0.x)) < 1.0 and touch._stick_home().x > touch.size.x * 0.5
	Settings.touch_left = false
	touch.start_editing()
	var paused_ok := touch.process_mode == Node.PROCESS_MODE_ALWAYS
	touch.place("attack", Vector2(300.0, 300.0))
	touch.selected = "attack"
	touch._resize(0.3)
	var moved: Vector2 = touch._item_center("attack")
	var grown := touch._item_r("attack")
	touch._reset_layout()
	touch.stop_editing()
	# Done goes back to the menu; close it for the next test.
	await _wait(0.1)
	close_menu()
	var back: Vector2 = touch._item_center("attack")
	print("SMOKE: access no shake %s, text %d px, colour-blind amber %s plain %s, left-handed %s, editor %s moved %s grown %s reset %s" % [no_shake, big_px, amber, plain, mirrored, paused_ok, moved.distance_to(Vector2(300.0, 300.0)) < 1.0, grown > 58.0 * Settings.touch_scale * 1.2, back.distance_to(atk0) < 1.0])
	Settings.load_settings()


## Perfect dodge: rolling just as a hit lands slows time, gives the roll's
## stamina back and makes your next attack a sure crit; rolling too early
## only dodges. Works on monsters' attacks and on hazards.
## The full game updates from the newest published "full-build-" release, the
## demo from "build-" ones; drafts don't count.
func _smoke_full_updates() -> void:
	var list := [
		{"tag_name": "build-120", "draft": false},
		{"tag_name": "full-build-118", "draft": false},
		{"tag_name": "full-build-121", "draft": true},
		{"tag_name": "full-build-119", "draft": false},
	]
	var full = Updater.newest_release(list, "full-build-")
	var demo = Updater.newest_release(list, "build-")
	print("SMOKE: updates full picks ", full["tag_name"] if full != null else "none", " demo picks ", demo["tag_name"] if demo != null else "none")


func _smoke_perfect() -> void:
	print("SMOKE: perfect setup paused %s dialog %s menu %s map %s floor %d" % [get_tree().paused, dialog.is_open, menu.is_open, map.map_id, map.tower_floor])
	# Only the test's own hits: clear the floor's hazards (lava erupting
	# nearby would muddle "unhurt").
	for n in get_tree().get_nodes_in_group(Hazard.GROUP) + get_tree().get_nodes_in_group("breakables"):
		n.queue_free()
	_smoke_clear_enemies()
	await get_tree().physics_frame
	var here := Vector2(650.0, 600.0)
	player.global_position = here
	player.knock_velocity = Vector2.ZERO
	player.hp = player.max_hp
	player.perfect_crit = 0.0
	player._last_perfect = -100000
	var before := Player.perfect_dodges
	player.stamina = player.max_stamina * 0.5
	var stamina_before: float = player.stamina
	# A monster's attack lands 0.1 s after you start rolling.
	Fx.telegraph_circle(here, 130.0, 0.1, 50.0, "neutral", "player_side", null)
	player._try_roll(Vector2.RIGHT)
	await _wait(0.15)
	var perfect := Player.perfect_dodges == before + 1
	var slowed := Engine.time_scale < 1.0
	var refunded := player.stamina >= stamina_before - 1.0
	var sure := player._crit() == 1.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var spent := is_zero_approx(player.perfect_crit)
	await _wait(0.8)
	print("SMOKE: perfect dodge ", perfect, " slow ", slowed, " back to speed ", is_equal_approx(Engine.time_scale, 1.0), " stamina back ", refunded, " sure crit ", sure, " spent ", spent, " unhurt ", is_equal_approx(player.hp, player.max_hp), " tip ", Game.tips_seen.has("perfect_dodge"))
	# Too early: the hit lands near the end of the roll. Dodged, not perfect.
	player.global_position = here
	player._last_perfect = -100000
	player.stamina = player.max_stamina
	before = Player.perfect_dodges
	Fx.telegraph_circle(here, 130.0, 0.23, 50.0, "neutral", "player_side", null)
	player._try_roll(Vector2.RIGHT)
	await _wait(0.4)
	print("SMOKE: perfect early roll not perfect ", Player.perfect_dodges == before, " unhurt ", is_equal_approx(player.hp, player.max_hp))
	# A falling rock, rolled through at the last moment.
	player.global_position = here
	player._last_perfect = -100000
	player.stamina = player.max_stamina
	before = Player.perfect_dodges
	var rock := Hazard.new()
	rock.kind = "strike"
	rock.radius = 130.0
	rock.position = here
	Fx.add_ground(rock)
	while is_instance_valid(rock) and rock.t < rock.wait - 0.08:
		await get_tree().physics_frame
	player._try_roll(Vector2.RIGHT)
	await _wait(0.3)
	print("SMOKE: perfect dodge on a hazard ", Player.perfect_dodges == before + 1, " unhurt ", is_equal_approx(player.hp, player.max_hp))
	await _wait(0.8)


## Screenshots of the title screen, the HUD with messages and the area
## banner, the tutorial box, and every job's touch buttons:
## "--looks-shots dir=<folder>".
func _looks_shots() -> void:
	_rv_dir = "/tmp/looks"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(2.0)
	await _rv_shot("looks_title")
	Game.delete_save()
	Game.new_game()
	Game.use_touch = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.change_job("swordsman")
	Game.level = 12
	Game.gold = 1250
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("field", "default")
	dialog.close()
	await _wait(0.5)
	await _rv_shot("looks_area_banner")
	await _wait(2.5)
	Game.toast.emit("Achievement: First Steps! New title: Rookie (Menu > Album)", Ui.ACCENT)
	Game.toast.emit("Lost 120 gold.", Ui.BAD)
	await _rv_fight(1.5, 0.8)
	await _rv_shot("looks_fight")
	Game.tutorial_step = 2
	await _wait(0.3)
	await _rv_shot("looks_tutorial")
	Game.tutorial_step = 99
	for j in ["swordsman", "mage", "archer", "acolyte", "thief"]:
		Game.change_job(j)
		Game.job_levels[j] = 10
		await _wait(0.3)
		await _rv_shot("looks_buttons_%s" % j)
	Settings.language = "id"
	Lang.apply("id")
	await change_map("town", "start")
	dialog.close()
	await _wait(0.6)
	await _rv_shot("looks_area_banner_id")
	print("REVIEW DONE")
	get_tree().quit(0)


## The fixes from Jack's 15-minute phone test: a long quest that wraps, the
## status panel fading over Vex's name, the tower sign clear of the edge and
## the MENU button, tabs that open at the top, and Return to title moved into
## Settings with a Yes/No: "--fix-shots dir=<folder>".
func _fix_shots() -> void:
	_rv_dir = "/tmp/fixes"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.0)
	Game.delete_save()
	Game.new_game()
	Game.use_touch = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.quest_done = true
	Game.boss_kills = 1
	Game.tower_best = 0
	Game.change_job("thief")
	Game.level = 7
	Game.stat_points = 8
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "west")
	dialog.close()
	touch.visible = true
	# Vex behind the status panel, then the tower sign level with MENU.
	for spot in [["fix_town_vex", Vector2(300.0, 570.0)], ["fix_town_sign", Vector2(300.0, 526.0)]]:
		player.global_position = spot[1]
		player.camera.reset_smoothing()
		await _wait(3.2)
		await _rv_shot(str(spot[0]))
	print("REVIEW quest lines %d, status fade %.2f, quest fade %.2f" % [hud._quest_wrapped().size(), hud._fade, hud._quest_fade])
	Settings.language = "id"
	Lang.apply("id")
	await _wait(0.4)
	await _rv_shot("fix_town_id")
	Settings.language = "en"
	Lang.apply("en")
	open_menu()
	await _wait(0.6)
	menu._scroll.scroll_vertical = 500
	await _wait(0.3)
	await _rv_shot("fix_menu_status_scrolled")
	menu._set_tab("skills")
	await _wait(0.5)
	print("REVIEW skills tab opens at %d" % menu._scroll.scroll_vertical)
	await _rv_shot("fix_menu_skills_top")
	menu._set_tab("settings")
	await _wait(0.5)
	menu._scroll.scroll_vertical = 100000
	await _wait(0.3)
	await _rv_shot("fix_menu_settings")
	menu._ask_title_first()
	await _wait(0.3)
	await _rv_shot("fix_menu_settings_ask")
	menu._cancel_title()
	await _wait(0.2)
	close_menu()
	await _wait(0.3)
	open_menu()
	await _wait(0.5)
	print("REVIEW menu reopens at %d on %s" % [menu._scroll.scroll_vertical, menu.tab])
	menu._set_tab("settings")
	menu._ask_title_first()
	await _wait(0.2)
	menu._on_title()
	await _wait(1.0)
	print("REVIEW Yes goes to title: %s" % on_title)
	await _rv_shot("fix_title_after_yes")
	print("REVIEW DONE")
	get_tree().quit(0)


## Floors 51-200: each biome's hazards caught mid-warning and mid-blast,
## colour-blind-safe warnings, bigger text, and the touch layout editor:
## "--deep-shots dir=<folder>".
func _deep_shots() -> void:
	_rv_dir = "/tmp/deep"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.0)
	Game.delete_save()
	Game.new_game()
	Game.demo = false
	Game.use_touch = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.quest_done = true
	Game.boss_kills = 1
	Game.demo_end_shown = true
	Game.change_job("swordsman")
	Game.level = 200
	title.visible = false
	on_title = false
	Game.in_game = true
	Player.film_no_death = true
	for f in range(55, 200, 10):
		for cb in ([false, true] if f == 65 or f == 185 else [false]):
			Settings.cb_warnings = cb
			_set_tower_floor(f)
			await change_map("tower", "start")
			dialog.close()
			touch.visible = true
			player.invuln = 99999.0
			player.global_position = Vector2(650.0, 640.0)
			player.camera.reset_smoothing()
			await _wait(1.0)
			# Wake every hazard into its warning.
			for n in get_tree().get_nodes_in_group(Hazard.GROUP):
				var h := n as Hazard
				if h.phase in ["idle", "rest", "calm"] and h.kind != "rockfall":
					h.t = h.wait
			await _wait(0.5)
			var tag := "deep_%d%s" % [f, "_cb" if cb else ""]
			await _rv_shot(tag + "_warn")
			if not cb:
				await _wait(0.75)
				await _rv_shot(tag + "_hit")
	Settings.cb_warnings = false
	# Bigger text: the HUD's messages and quest, then the Settings page.
	Settings.text_size = 2
	_set_tower_floor(57)
	await change_map("tower", "start")
	dialog.close()
	touch.visible = true
	Game.toast.emit("Snowstorm! Arrows show which way the next gust blows, then it shoves everyone that way. Brace for it, or let it carry you clear.", Color(1.0, 0.78, 0.45))
	Game.toast.emit("Level up! You are level 201.", Ui.ACCENT)
	await _wait(0.6)
	await _rv_shot("access_hud_larger")
	open_menu()
	menu._set_tab("settings")
	await _wait(0.6)
	menu._scroll.scroll_vertical = 330
	await _wait(0.3)
	await _rv_shot("access_settings_larger")
	Settings.text_size = 0
	menu._next_text_size()
	menu._next_text_size()
	menu._next_text_size()
	await _wait(0.3)
	menu._scroll.scroll_vertical = 330
	await _wait(0.3)
	await _rv_shot("access_settings_normal")
	# The touch layout editor, and left-handed.
	menu._edit_controls()
	await _wait(0.6)
	await _rv_shot("controls_editor")
	touch.selected = "attack"
	touch.place("attack", Vector2(touch.size.x - 300.0, touch.size.y - 200.0))
	touch._resize(0.3)
	touch._update_bar()
	await _wait(0.3)
	await _rv_shot("controls_editor_moved")
	touch._reset_layout()
	touch.stop_editing()
	await _wait(0.4)
	close_menu()
	Settings.touch_left = true
	touch.visible = true
	await _wait(0.4)
	await _rv_shot("controls_left_handed")
	Settings.touch_left = false
	Settings.save_settings()
	# The error log, with an error and its call chain.
	var catcher := ErrorCatcher.new()
	catcher._log_error("_tick_saw", "res://scripts/world/hazard.gd", 512, "", "Invalid access to property or key 'radius' on a base object of type 'Nil'.", false, Logger.ERROR_TYPE_SCRIPT, Engine.capture_script_backtraces())
	ErrorLog.flush()
	open_menu()
	menu._set_tab("settings")
	await _wait(0.3)
	menu._scroll.scroll_vertical = 100000
	await _wait(0.3)
	await _rv_shot("error_settings_row")
	menu._show_errors()
	await _wait(0.8)
	await _rv_shot("error_log")
	dialog.close()
	print("REVIEW DONE")
	get_tree().quit(0)


## The hooded figure barring the way up after the Banner falls, then the way
## opening when his time runs out: "--bar-shots dir=<folder>".
func _bar_shots() -> void:
	_rv_dir = "/tmp/bar"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.0)
	Game.delete_save()
	Game.new_game()
	Game.demo = false
	Game.use_touch = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.quest_done = true
	Game.boss_kills = 1
	Game.rebirth_active = true
	Game.change_job("swordsman")
	Game.level = 160
	title.visible = false
	on_title = false
	Game.in_game = true
	_set_tower_floor(60)
	await change_map("tower", "start")
	dialog.close()
	touch.visible = true
	player.invuln = 99999.0
	player.global_position = map.bounds.get_center() + Vector2(0.0, 150.0)
	player.camera.reset_smoothing()
	var h := map.spawn_hooded()
	h.global_position = player.global_position + Vector2(300.0, -200.0)
	await _wait(1.0)
	for i in 4:
		for r in Game.rivals.duplicate():
			var e := r as Entity
			if e != null and is_instance_valid(e) and not e.is_dead:
				e.invuln = 0.0
				e.receive_hit(1.0e18, "neutral", 0.0, Vector2.ZERO)
		await _wait(0.5)
	await _wait(1.0)
	print("REVIEW banner down: cleared %s, waiting %s, route portals %d, he leaves in %.0f s" % [map.cleared, map.routes_waiting, _smoke_route_portals(), h.time_left()])
	await _rv_shot("bar_banner_down")
	Settings.language = "id"
	Lang.apply("id")
	await _wait(0.4)
	await _rv_shot("bar_banner_down_id")
	Settings.language = "en"
	Lang.apply("en")
	h._time_up()
	await _wait(1.2)
	print("REVIEW time up: waiting %s, route portals %d" % [map.routes_waiting, _smoke_route_portals()])
	await _rv_shot("bar_way_open")
	print("REVIEW DONE")
	get_tree().quit(0)


## Screenshots of the talk windows: the elder, the shop, Gaspar's forge, the
## Job Guild, the statue and the About pages: "--dialog-shots dir=<folder>".
func _dialog_shots() -> void:
	_rv_dir = "/tmp/dialogs"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.0)
	Game.delete_save()
	Game.new_game()
	Game.use_touch = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.change_job("swordsman")
	Game.gold = 2400
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "start")
	dialog.close()
	await _wait(1.0)
	for id in ["elder", "merchant", "smith", "guild", "statue"]:
		var npc := _find_npc(id)
		if npc == null:
			continue
		interact(npc)
		await _wait(1.0)
		await _rv_shot("dialog_%s" % id)
		dialog.close()
		await _wait(0.3)
	show_about(0)
	await _wait(1.0)
	await _rv_shot("dialog_about")
	dialog.close()
	print("REVIEW DONE")
	get_tree().quit(0)


## Screenshots of every menu tab (and the Status tab in Bahasa Indonesia,
## and mid-way through opening): "--menu-shots dir=<folder>".
func _menu_shots() -> void:
	_rv_dir = "/tmp/menu"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.0)
	Game.delete_save()
	Game.new_game()
	Game.use_touch = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.change_job("mage")
	title.visible = false
	on_title = false
	Game.in_game = true
	Game.level = 34
	Game.stat_points = 12
	Game.gold = 4820
	for f in Game.FEATURES.keys():
		Game.features[f] = f == "party"
	await change_map("town", "start")
	dialog.close()
	recruit("brann")
	recruit("sena")
	await _wait(1.0)
	open_menu()
	await get_tree().process_frame
	await _rv_shot("menu_00_opening")
	await _wait(0.6)
	for t in ["status", "skills", "party", "equip", "cards", "settings", "help"]:
		menu._set_tab(t)
		await _wait(0.5)
		await _rv_shot("menu_%s" % t)
	menu._set_tab("status")
	Game.raise_stat("int", 10)
	await _wait(0.12)
	await _rv_shot("menu_status_raised")
	close_menu()
	Settings.language = "id"
	Lang.apply("id")
	open_menu()
	await _wait(0.7)
	await _rv_shot("menu_status_id")
	print("REVIEW DONE")
	get_tree().quit(0)


## Screenshots of each demo biome's hazards: "--hazard-shots dir=<folder>".
func _hazard_shots() -> void:
	_rv_dir = "/tmp/hazards"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("dir="):
			_rv_dir = str(a).substr(4)
	DirAccess.make_dir_recursive_absolute(_rv_dir)
	await _wait(1.0)
	Game.delete_save()
	Game.new_game()
	Game.use_touch = true
	touch.visible = true
	Game.seen_intro = true
	Game.prologue_seen = true
	Game.tutorial_step = 99
	Game.quest_done = true
	Game.boss_kills = 1
	Game.demo_end_shown = true
	Game.change_job("swordsman")
	title.visible = false
	on_title = false
	Game.in_game = true
	for f in [5, 15, 25, 35, 45, 49]:
		Game.level = int(13 + f * 2.4)
		_set_tower_floor(f)
		await change_map("tower", "start")
		dialog.close()
		await _wait(0.8)
		await _rv_fight(2.5, 1.0)
		# Show every hazard's warning, then what it does.
		for n in get_tree().get_nodes_in_group(Hazard.GROUP):
			var h := n as Hazard
			match h.kind:
				"spores":
					h._next("swell", 0.9)
				"lava", "firejet":
					h._next("warn", 0.8)
				"water":
					h._next("rising", 1.6)
		var lit := false
		for n in get_tree().get_nodes_in_group("breakables"):
			if not lit:
				(n as Barrel).light(1.1)
				lit = true
		await _wait(0.5)
		await _rv_shot("floor_%03d_warn" % f)
		await _wait(0.75)
		await _rv_shot("floor_%03d_hit" % f)
	print("REVIEW DONE")
	get_tree().quit(0)


## The fixes from the v0.19.7 review: fewer messages at once, damage numbers
## that add up, no formulas in the Status tab, a push out of monsters, the
## softer Banner loss and the hooded figure's early look.
func _smoke_review() -> void:
	Game.demo = true
	Game.delete_save()
	Game.new_game()
	Game.prologue_seen = true
	Game.seen_intro = true
	Game.tutorial_step = 99
	Game.level = 20
	await change_map("field", "default")
	dialog.close()
	hud.toasts.clear()
	hud._waiting.clear()
	for i in 4:
		Game.toast.emit("Same message", Ui.TEXT)
	for i in 5:
		Game.toast.emit("Message %d" % i, Ui.TEXT)
	var same_count := 0
	for t in hud.all_toasts():
		if str(t[0]) == "Same message":
			same_count = int(t[3])
	print("SMOKE: review toasts shown ", hud.toasts.size(), " waiting ", hud._waiting.size(), " repeats counted ", same_count)
	var emitted: Array = []
	var count_toast := func(text: String, _c: Color) -> void: emitted.append(text)
	Game.toast.connect(count_toast)
	Game._gain_job_xp(Game.job_xp_to_next() * 6)
	Game.toast.disconnect(count_toast)
	print("SMOKE: review job level-ups one message ", emitted.size() == 1, " '", emitted[0] if not emitted.is_empty() else "", "'")
	# Damage numbers: quick hits on one target add up; at most MAX_NUMBERS.
	var target := _smoke_spawn("mochi", player.global_position + Vector2(300.0, 0.0))
	for i in 3:
		Fx.number(target.global_position, 100.0, false, Color.WHITE, target)
	var merged: Array = []
	for n in Fx.top_fx.get_children():
		var ft := n as FloatText
		if ft != null and ft.is_number and not ft.is_queued_for_deletion() and ft.owner_id == target.get_instance_id():
			merged.append(ft.text)
	for i in 30:
		Fx.number(player.global_position + Vector2(float(i), 0.0), 12345678.0, i % 2 == 0, Color.WHITE)
	var live := 0
	for n in Fx.top_fx.get_children():
		var ft2 := n as FloatText
		if ft2 != null and ft2.is_number and not ft2.is_queued_for_deletion():
			live += 1
	print("SMOKE: review numbers merged ", merged, " on screen ", live, " max ", Fx.MAX_NUMBERS, " short ", Fx._number_text(12345678.0, true))
	# No formulas or percentages in the Status tab or the +10 previews.
	open_menu()
	menu._set_tab("status")
	await get_tree().process_frame
	var bad: Array = []
	for l in menu.content.find_children("*", "Label", true, false):
		var txt := str((l as Label).text)
		if txt.contains("%") or txt.contains("1.003") or txt.contains("compound"):
			bad.append(txt.left(60))
	close_menu()
	for k in Game.STAT_KEYS:
		var pv := Game.stat_preview(str(k), 10)
		if pv.contains("%"):
			bad.append(pv)
	print("SMOKE: review status formulas ", bad)
	# Standing inside a monster pushes you out.
	target.global_position = player.global_position + Vector2(3.0, 0.0)
	var push := player.body_push(Vector2.ZERO)
	print("SMOKE: review body push ", snappedf(push.length(), 1.0), " away ", push.x < 0.0)
	target.queue_free()
	print("SMOKE: review banner retry ", [GameMap.banner_retry_floor(10), GameMap.banner_retry_floor(30), GameMap.banner_retry_floor(200)])
	var w := show_watcher()
	await _wait(0.2)
	print("SMOKE: review watcher shows ", w != null and is_instance_valid(w))
	await _wait(HoodedWatcher.STAY + 0.3)
	print("SMOKE: review watcher gone ", not is_instance_valid(w))


## In the full game, nothing calls it a demo: the chapter 1 message, Vex's
## talk about the tower, the title screen and the quest line.
func _smoke_full_texts() -> void:
	var was := Game.demo
	Game.demo = false
	var found: Array = []
	Game.demo_end_shown = false
	Game.boss_kills = 1
	await on_boss_defeated()
	await get_tree().process_frame
	if not dialog.is_open:
		found.append("chapter 1 didn't open")
	if dialog.body_lbl.text.to_lower().contains("demo"):
		found.append("chapter 1")
	dialog.close()
	_talk_keeper()
	await get_tree().process_frame
	if dialog.body_lbl.text.to_lower().contains("demo"):
		found.append("Vex")
	dialog.close()
	var t := TitleScreen.new()
	add_child(t)
	for n in t.find_children("*", "Label", true, false):
		# (The version label drops "Demo" when Edition.FULL is built in.)
		var txt := (n as Label).text
		if txt.to_lower().contains("demo") and not txt.begins_with("Demo  ·  v"):
			found.append("title: " + txt)
	t.queue_free()
	Game.finale_seen = true
	Game.quest_done = true
	_update_quest()
	if hud.quest_text.to_lower().contains("demo"):
		found.append("quest")
	print("SMOKE: full game says demo in ", found)
	Game.demo = was


func _smoke_clear_enemies() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		(n as Node).queue_free()


func _smoke_spawn(id: String, pos: Vector2) -> Monster:
	var m := Monster.new()
	m.setup(id, pos, Game.level)
	m.respawns = false
	m.provoked = true
	Fx.add_entity(m)
	return m


## Life outside the tower: the bounty board, a field boss, cooking, a pet and
## an album set, and what of it survives a rebirth.
func _smoke_town_life() -> void:
	story_in_tests = true
	Game.demo = false
	Game.delete_save()
	Game.new_game()
	Game.prologue_seen = true
	Game.seen_intro = true
	Game.tutorial_step = 99
	Game.boss_kills = 1
	Game.quest_done = true
	Game.level = 40
	Game.record_floor = 25
	Game.play_time = 5000.0
	# Bounty board: today's offers, a hunt that finishes itself, a gathering
	# job handed in, and the Marks shop.
	Bounties.refresh()
	var offers := Game.bounty_offers.size()
	var took := Bounties.take(0) and Bounties.take(1) and Bounties.take(2) and not Bounties.take(0)
	Game.bounties = [{"type": "hunt", "tier": 0, "target": "mochi", "need": 2, "have": 0}, {"type": "gather", "tier": 1, "target": "mochi_goo", "need": 3, "have": 0}]
	var marks0 := Game.marks
	await change_map("field", "default")
	dialog.close()
	player.invuln = 99999.0
	var killed := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m != null and m.kind == "mochi" and not m.has_meta("field_boss") and killed < 2:
			m.receive_hit(1.0e12, "neutral", 0.0, Vector2.ZERO)
			killed += 1
	await _wait(0.4)
	var hunt_done := Game.marks == marks0 + 1
	Game.add_item("mochi_goo", 3)
	var handed := Bounties.turn_in(0)
	Game.marks = 10
	var bought := Bounties.buy("treats") and Game.item_count("pet_treat") >= 3 and Game.marks == 8
	print("SMOKE: bounties offers ", offers, " took 3 ", took, " hunt done ", hunt_done, " gather handed in ", handed, " shop ", bought, " done ", Game.bounties_done, " label ", Bounties.label({"type": "hunt", "tier": 0, "target": "mochi", "need": 15, "have": 0}))
	# Field boss: Gloop roams the Meadow once the King has fallen.
	var boss: Monster = null
	for n in map.entities.get_children():
		if n is Monster and (n as Monster).has_meta("field_boss"):
			boss = n
	var boss_hp := boss.max_hp if boss != null else 0.0
	if boss != null:
		boss.receive_hit(1.0e15, "neutral", 0.0, Vector2.ZERO)
	await _wait(0.4)
	print("SMOKE: field boss ", boss_hp > 0.0, " hp ", int(boss_hp), " beaten ", Game.field_bosses_beaten, " back later ", float(Game.field_boss_next.get("field", 0.0)) > Game.play_time, " achievement ", Game.has_achievement("field_boss"))
	# Cooking: Mochi Daifuku, then eat it for +10% Max HP.
	Game.add_item("mochi_goo", 2)
	Game.add_item("meadow_herb", 1)
	var hp0 := float(Game.derived()["max_hp"])
	var cooked := Cooking.cook("mochi_daifuku")
	var ate := Cooking.eat("mochi_daifuku")
	var hp1 := float(Game.derived()["max_hp"])
	print("SMOKE: cooking cooked ", cooked, " ate ", ate, " max hp x", snappedf(hp1 / hp0, 0.01), " meal ", Game.meal.get("id", ""))
	Cooking.end_meal()
	# A pet: weaken a Mochi, then treats until it's tamed.
	Game.add_item("pet_treat", 20)
	var tamed := false
	for attempt in 20:
		if Game.pets.has("mochi"):
			tamed = true
			break
		var target: Monster = null
		for n in get_tree().get_nodes_in_group("enemies"):
			var mm := n as Monster
			if mm != null and mm.kind == "mochi" and not mm.is_dead:
				target = mm
		if target == null:
			break
		target.global_position = player.global_position + Vector2(40.0, 0.0)
		target.hp = target.max_hp * 0.05
		Pets.try_tame(player)
		await get_tree().physics_frame
	var pet_node := false
	await _wait(0.2)
	for n in map.entities.get_children():
		if n is Pet:
			pet_node = true
	var hp_pet := float(Game.derived()["max_hp"])
	Pets.feed()
	print("SMOKE: pet tamed ", Game.pets.has("mochi"), " out ", Game.pet, " follows ", pet_node, " max hp x", snappedf(hp_pet / hp0, 0.01), " bond ", int(Game.pets.get("mochi", {}).get("bond", 0)))
	# Album set: every Mochi Family card found.
	var before_set := float(Game.derived()["max_hp"])
	for c in ["mochi_card", "fire_mochi_card", "twin_mochi_card", "king_mochi_card"]:
		Game.add_card(str(c))
	var after_set := float(Game.derived()["max_hp"])
	print("SMOKE: album set complete ", AlbumSets.complete(AlbumSets.SETS[0]), " max hp x", snappedf(after_set / before_set, 0.01))
	# Through a rebirth: Marks, pets, recipes and found cards stay.
	Game.add_item("ember_pepper", 4)
	Game.meal = {"id": "ember_ramen", "left": 100.0}
	Game.rebirth(70)
	print("SMOKE: after rebirth marks ", Game.marks, " pets ", Game.pets.keys(), " recipes ", Game.recipes.size(), " set kept ", AlbumSets.complete(AlbumSets.SETS[0]), " meal gone ", Game.meal.is_empty(), " peppers gone ", Game.item_count("ember_pepper") == 0)
	story_in_tests = false


## Bahasa Indonesia: finished sentences (numbers and names included) come
## out translated, labels translate themselves, and English comes back.
func _smoke_language() -> void:
	var before := Lang.code
	Lang.apply("id")
	var checks := [
		["Bag", "Tas"],
		["Floor 12 cleared! Swordsman weapon mastery Lv 30.", "Lantai 12 selesai! Weapon mastery Swordsman Lv 30."],
		["You have 3 ore and 1,200 gold.", "Kamu punya 3 ore dan 1,200 gold."],
		["You have 40 gold.", "Kamu punya 40 gold."],
		["Refine Weapon slot +2 → +3  (80%, 3 ore, 500 g)", "Refine slot Senjata +2 → +3  (80%, 3 ore, 500 g)"],
		["Fifty floors.\n\nWhen I knocked you down in Tansybrook, I didn't think you'd reach floor five.", "Lima puluh lantai.\n\nWaktu aku menjatuhkanmu di Tansybrook, kukira kamu tak akan sampai lantai lima."],
		["Garrick", "Garrick"],
		["1,234", "1,234"],
	]
	var ok := 0
	for c in checks:
		var got := Lang.t(str(c[0]))
		if got == str(c[1]):
			ok += 1
		else:
			print("SMOKE: language mismatch ", c[0], " -> ", got)
	var label_ok := menu.tr("Settings") == "Pengaturan"
	var title_text := Story.mira_line()
	var mira := Lang.t(title_text) != title_text
	Lang.apply("en")
	var back := Lang.t("Bag") == "Bag" and menu.tr("Settings") == "Settings"
	Lang.apply(before)
	print("SMOKE: language id ", ok, "/", checks.size(), " labels ", label_ok, " story ", mira, " english again ", back)


## Closes story dialogs until one with [param stop_title] opens (or time runs
## out). Returns the titles seen, in order.
func _smoke_pages(stop_title: String, seconds: float) -> Array:
	var seen: Array = []
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(seconds * 1000.0):
		await get_tree().process_frame
		if dialog.is_open:
			var t := dialog.title_lbl.text
			seen.append(t)
			if t == stop_title:
				break
			dialog.close()
	return seen


## The demo's story: the opening scene, menu tabs unlocking, the Banner's
## lines, the floor cap and the floor-50 finale.
func _smoke_story() -> void:
	story_in_tests = true
	Game.demo = true
	Game.delete_save()
	Game.new_game()
	await change_map("town", "start")
	var pages := await _smoke_pages("Guild Master Lio", 75.0)
	var actors := 0
	for n in map.entities.get_children():
		if n is Rival:
			actors += 1
	print("SMOKE: prologue pages ", pages, " banner left ", actors == 0, " player back ", player.rotation == 0.0 and player.process_mode == Node.PROCESS_MODE_INHERIT, " seen ", Game.prologue_seen, " hp full ", Game.hp >= float(Game.derived()["max_hp"]))
	dialog.close()
	# Menu tabs open up as you play.
	var locked := not Game.feature_open("equip") and not Game.feature_open("cards") and not Game.feature_open("party")
	Game.level = 2
	Game.changed.emit()
	menu.open()
	var shown: Array = []
	for b in menu.tabs_row.get_children():
		if (b as Control).visible:
			shown.append(str(b.get_meta("tab", "")))
	menu._set_tab("equip")
	var seen_after := not Game.feature_new("equip")
	close_menu()
	print("SMOKE: tabs locked at start ", locked, ", after level 2 ", shown, ", bag seen ", seen_after)
	# Demo cap.
	print("SMOKE: demo top floor ", GameMap.top_floor(), " jump from 45 -> ", GameMap.jump_target(45, 10))
	# The Banner talks before the fight on floor 10, and after.
	Game.boss_kills = 1
	Game.quest_done = true
	Game.level = 60
	Game.tower_best = 9
	_set_tower_floor(10)
	await change_map("tower", "start")
	var before := await _smoke_pages("Ilse", 5.0)
	dialog.close()
	player.invuln = 9999.0
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	var after := await _smoke_pages("Ilse", 5.0)
	dialog.close()
	print("SMOKE: banner story before ", before, " after ", after, " floor cleared ", map.cleared)
	# Floor 50: the finale.
	Game.tower_best = 49
	_set_tower_floor(50)
	await change_map("tower", "start")
	await _smoke_pages("Dorran", 5.0)
	dialog.close()
	player.invuln = 9999.0
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	var finale := await _smoke_pages("Demo complete!", 20.0)
	dialog.close()
	print("SMOKE: finale ", finale, " seen ", Game.finale_seen, " quest ", hud.quest_text)
	story_in_tests = false


## A damaged save: loading falls back to the last backup.
func _smoke_backup() -> void:
	Game.gold = 4321
	Game.save_game()
	Game.gold = 9999
	Game.save_game()
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{\"level\": 5, broken")
	f.close()
	var ok := Game.load_game()
	print("SMOKE: damaged save ok ", ok, " from backup ", Game.loaded_backup.get_file(), " gold ", Game.gold, " (expected 4321)")
	Game.save_game()


func _toast_later(text: String, color: Color) -> void:
	await get_tree().create_timer(1.5).timeout
	Game.toast.emit(text, color)


## A save from before v0.11: weapon levels per weapon and refine per item
## become job mastery and slot refine.
func _smoke_old_save() -> void:
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	data["version"] = 1
	data.erase("mastery")
	data["weapon_levels"] = {"iron_sword": 37, "oak_staff": 12}
	data["refine"] = {"iron_sword": 4, "leather_vest": 2}
	data["equipment"] = {"weapon": "iron_sword", "armor": "leather_vest", "head": ""}
	f = FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var ok := Game.load_game()
	print("SMOKE: old save ok ", ok, " mastery sword ", Game.mastery_level("swordsman"), " staff ", Game.mastery_level("mage"), " refine weapon +", Game.refine_slot("weapon"), " armor +", Game.refine_slot("armor"), " slots ", Game.equipment.size())


func _gear_screen() -> GearScreen:
	for c in menu.content.get_children():
		if c is GearScreen:
			return c as GearScreen
	return null


## Taps through the Bag screen: each bag tab, each slot, and each action.
func _smoke_bag() -> void:
	Game.add_item("iron_sword")
	Game.add_item("flower_hat")
	Game.add_item("hunter_bow")
	Game.add_card("fire_mochi_card")
	Game.add_card("pebblet_card")
	for gear_id in ["travelers_cape", "sturdy_boots", "garricks_signet", "wrens_prism", "veys_fang"]:
		Game.add_item(gear_id)
	await _wait(0.05)
	if _gear_screen() == null:
		print("SMOKE: bag screen missing")
		return
	for t in ["gear", "cards", "items"]:
		_gear_screen()._set_bag_tab(str(t))
		await _wait(0.03)
	for s in ["head", "weapon", "weapon_card", "garment", "acc1", "armor", "armor_card", "shoes", "acc2", "title"]:
		_gear_screen()._on_slot(str(s))
		await _wait(0.03)
	# New slots: a cape, boots, and accessories (the third one swaps a slot).
	var hp_before := float(Game.derived()["max_hp"])
	for gear_id in ["travelers_cape", "sturdy_boots", "garricks_signet", "wrens_prism"]:
		_gear_screen()._set_bag_tab("gear")
		_gear_screen()._pick("item", gear_id)
		await _wait(0.03)
		_gear_screen()._equip(gear_id)
		await _wait(0.03)
	_gear_screen()._pick("item", "veys_fang")
	await _wait(0.03)
	_gear_screen()._equip_to("veys_fang", "acc1")
	await _wait(0.03)
	var hp_gain := float(Game.derived()["max_hp"]) / hp_before
	var accs := [str(Game.equipment["acc1"]), str(Game.equipment["acc2"])]
	_gear_screen()._take_off("garment")
	await _wait(0.03)
	print("SMOKE: new slots cape+boots hp x", snappedf(hp_gain, 0.01), " accessories ", accs, " garment off ", Game.equipment["garment"] == "", " shoes ", Game.equipment["shoes"])
	_gear_screen()._set_bag_tab("gear")
	_gear_screen()._pick("item", "hunter_bow")
	await _wait(0.03)
	_gear_screen()._pick("item", "flower_hat")
	await _wait(0.03)
	_gear_screen()._equip("flower_hat")
	await _wait(0.03)
	var hat := str(Game.equipment.get("head", ""))
	_gear_screen()._pick("item", "iron_sword")
	await _wait(0.03)
	_gear_screen()._equip("iron_sword")
	await _wait(0.03)
	var weapon := str(Game.equipment.get("weapon", ""))
	_gear_screen()._set_bag_tab("cards")
	_gear_screen()._pick("card", "fire_mochi_card")
	await _wait(0.03)
	_gear_screen()._insert(weapon, "fire_mochi_card")
	await _wait(0.03)
	var element := str(Game.derived()["element"])
	var socket := GearScreen.sel_kind
	_gear_screen()._remove_card(weapon, "fire_mochi_card")
	await _wait(0.03)
	var back := int(Game.cards.get("fire_mochi_card", 0))
	_gear_screen()._show_bag("gear", "weapon")
	await _wait(0.03)
	_gear_screen()._clear_filter()
	_gear_screen()._set_bag_tab("items")
	_gear_screen()._pick("item", "red_potion")
	await _wait(0.03)
	_gear_screen()._drink()
	_gear_screen()._pick("title", "title")
	await _wait(0.03)
	_gear_screen()._next_title()
	await _wait(0.03)
	_gear_screen()._hide_title()
	await _wait(0.03)
	_gear_screen()._close_detail()
	Game.unequip_head()
	await _wait(0.03)
	print("SMOKE: bag hat ", hat, " weapon ", weapon, " card element ", element, " ", socket, " card back ", back, " compare ", Game.gear_compare("training_sword").size())


func _smoke_kill_all() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Entity
		if e != null and is_instance_valid(e) and not e.is_dead:
			e.invuln = 0.0
			e.receive_hit(1.0e18, "neutral", 0.0, Vector2.ZERO)


func _smoke_test() -> void:
	print("SMOKE: start")
	# Most checks climb the whole tower; _smoke_story() checks the demo.
	Game.demo = false
	Game.delete_save()
	Game.new_game()
	title.visible = false
	on_title = false
	Game.in_game = true
	await change_map("town", "start")
	await _wait(0.5)
	dialog.close()
	print("SMOKE: town")

	for npc_id in ["elder", "merchant", "smith", "statue", "brann", "sena", "kit", "guild"]:
		var npc := _find_npc(npc_id)
		if npc == null:
			print("SMOKE: missing npc ", npc_id)
			continue
		interact(npc)
		await _wait(0.1)
		dialog.close()
	_buy("red_potion", 1, 25)
	dialog.close()
	print("SMOKE: npcs")

	open_menu()
	for t in ["status", "skills", "party", "equip", "cards", "settings", "help"]:
		menu._set_tab(t)
		await _wait(0.05)
	Game.add_card("mochi_card")
	Game.slot_card(str(Game.equipment["armor"]), "mochi_card")
	menu._set_tab("equip")
	await _wait(0.05)
	await _smoke_bag()
	close_menu()
	print("SMOKE: menu")

	# Remodels are changed in town: the first pick is free, later changes cost gold.
	Game.skill_ranks["bash"] = Game.MAX_SKILL_RANK
	var gold_before := Game.gold
	var first_ok := Game.set_remodel("bash", "a")
	var first_free := Game.gold == gold_before
	var change_cost := Game.remodel_cost("bash")
	Game.add_gold(change_cost)
	var second_ok := Game.set_remodel("bash", "b")
	open_menu()
	menu._set_tab("skills")
	await _wait(0.05)
	close_menu()
	print("SMOKE: remodel first ", first_ok, " free ", first_free, " change cost ", change_cost, " ok ", second_ok, " now ", Game.skill_label("bash"), " gold back ", Game.gold == gold_before)
	Game.remodels.erase("bash")
	Game.skill_ranks["bash"] = 1

	Game.use_touch = true
	touch.visible = true
	await _wait(0.2)
	touch.visible = false
	Game.use_touch = false

	# Recruit Brann the way a player does: talk to him and pick the first choice.
	interact(_find_npc("brann"))
	await _wait(0.05)
	(dialog.options_box.get_child(0) as Button).pressed.emit()
	await _wait(0.2)
	print("SMOKE: recruited by dialog ", Game.party, " npc gone ", _find_npc("brann") == null, " spawned ", companions.size())
	recruit("sena")
	var trail := FileAccess.get_file_as_string(CrashTrail.PATH)
	print("SMOKE: crash trail ", trail.count("\n"), " lines, recruit noted ", trail.contains("recruit brann: done"))
	await change_map("field", "west")
	player.invuln = 9999.0
	Game.gain_xp(1500)
	await _wait(0.3)
	print("SMOKE: field, remodel blocked outside town ", Game.remodel_block("bash", "a") != "")

	for j in Data.JOB_ORDER:
		var jid := str(j)
		Game.change_job(jid)
		Game.job_levels[jid] = Game.MAX_JOB_LEVEL
		var jd: Dictionary = Data.job(jid)
		# Spend all 10 points: every active and passive once, then rank 3 on the first two actives.
		for sid in jd["skills"] + jd["passives"]:
			Game.learn_skill(str(sid))
		for sid in [jd["skills"][0], jd["skills"][0], jd["skills"][1], jd["skills"][1]]:
			Game.learn_skill(str(sid))
		if Game.skill_points_free(jid) != 0:
			print("SMOKE: unspent skill points ", jid, " ", Game.skill_points_free(jid))
		player.refresh_stats()
		await _wait(0.1)
		var e := player._nearest_enemy(99999.0)
		if e != null:
			player.position = e.global_position + Vector2(40.0, 0.0)
			await _wait(0.1)
		player._basic_attack()
		player._try_roll(Vector2.RIGHT)
		player.invuln = 9999.0
		await _wait(0.4)
		player._basic_attack()
		await _wait(0.3)
		for sid in jd["skills"]:
			Game.equip_skill(0, str(sid))
			player.skill_cd[str(sid)] = 0.0
			player.sp = player.max_sp
			var near := player._nearest_enemy(99999.0)
			if near != null:
				player.position = near.global_position + Vector2(60.0, 0.0)
			player.use_skill(str(sid))
			await _wait(0.5)
		print("SMOKE: job ", jid, " skills ", Game.loadout(jid))
		# Every active in both of its remodels.
		for sid in jd["skills"]:
			var rid := str(sid)
			var keep_rank := Game.skill_rank(rid)
			Game.skill_ranks[rid] = Game.MAX_SKILL_RANK
			for form in ["a", "b"]:
				Game.remodels[rid] = form
				Game.equip_skill(0, rid)
				player.skill_cd[rid] = 0.0
				player.sp = player.max_sp
				var near2 := player._nearest_enemy(99999.0)
				if near2 != null:
					player.position = near2.global_position + Vector2(60.0, 0.0)
				player.use_skill(rid)
				await _wait(0.7)
				if Game.remodel_of(rid) != form:
					print("SMOKE: remodel not active ", rid, " ", form)
			Game.remodels.erase(rid)
			Game.skill_ranks[rid] = keep_rank
		print("SMOKE: remodels ", jid)

	# Mastered jobs lend their skills: a Thief with Heal and Bash.
	Game.change_job("thief")
	Game.equip_skill(0, "heal")
	Game.equip_skill(1, "bash")
	player.sp = player.max_sp
	player.skill_cd.clear()
	player.use_skill("heal")
	player.use_skill("bash")
	print("SMOKE: borrowed skills ", Game.loadout("thief"), " usable ", Game.skill_unlocked("heal"))
	open_menu()
	menu._set_tab("skills")
	await _wait(0.05)
	Game.reset_skills("thief")
	await _wait(0.05)
	Game.learn_skill("envenom")
	close_menu()

	for i in 12:
		var target := player._nearest_enemy(99999.0)
		if target == null:
			break
		player.position = target.global_position + Vector2(30.0, 0.0)
		await _wait(0.6)
		if is_instance_valid(target) and not target.is_dead:
			target.receive_hit(99999.0, "neutral", 0.0, Vector2.ZERO)
		await _wait(0.2)
	await _wait(2.0)
	print("SMOKE: fights")

	# Every new enemy: spawn it next to the (invulnerable) player, let it attack, then defeat it.
	for k in ["hopkin", "twin_mochi", "shroomp", "pebblet", "cactling", "clackle", "wisp", "nightwing", "skelly_pup", "ember_imp"]:
		var kind := str(k)
		var mon := Monster.new()
		mon.setup(kind, player.global_position + Vector2(120.0, 0.0))
		mon.provoked = true
		Fx.add_entity(mon)
		await _wait(2.4)
		if is_instance_valid(mon) and not mon.is_dead:
			mon.receive_hit(999999.0, "neutral", 0.0, Vector2.ZERO)
		await _wait(0.3)
		_smoke_kill_all()
		await _wait(0.2)
		print("SMOKE: monster ", kind)

	await change_map("hollow", "south")
	player.invuln = 9999.0
	await _wait(1.0)
	for i in 4:
		var foe := player._nearest_enemy(99999.0)
		if foe == null:
			break
		player.position = foe.global_position + Vector2(40.0, 0.0)
		await _wait(0.8)
		player._basic_attack()
		await _wait(0.3)
	# Tactics: a badly hurt monster backs off; wisps notice skills.
	var hurt := player._nearest_enemy(99999.0)
	if hurt != null:
		hurt.hp = hurt.max_hp * 0.25
		hurt.receive_hit(1.0, "neutral", 0.0, Vector2.ZERO)
		if hurt.state != "flee":
			print("SMOKE: hurt monster did not flee")
	player.sp = player.max_sp
	player.skill_cd.clear()
	player.use_skill("bash")
	await _wait(2.2)
	await change_map("field", "north")
	if map.map_id != "field":
		print("SMOKE: hollow return failed")
	print("SMOKE: hollow")

	Game.change_job("swordsman")
	await change_map("grove", "south")
	player.invuln = 9999.0
	await _wait(4.0)
	var boss = Game.boss_ref
	if boss != null and is_instance_valid(boss):
		boss.hp = boss.max_hp * 0.4
		await _wait(4.0)
		boss.receive_hit(999999.0, "neutral", 0.0, Vector2.ZERO)
	else:
		print("SMOKE: boss missing")
	await _wait(3.6)
	dialog.close()
	print("SMOKE: boss")

	await change_map("town", "respawn")
	var elder := _find_npc("elder")
	if elder != null:
		interact(elder)
		await _wait(0.1)
		dialog.close()

	# Nether Tower: floor 1, its next-floor portal, then an Ashen Banner floor.
	var keeper := _find_npc("keeper")
	if keeper != null:
		interact(keeper)
		await _wait(0.1)
		dialog.close()
	else:
		print("SMOKE: missing npc keeper")
	_set_tower_floor(1)
	await change_map("tower", "start")
	player.invuln = 9999.0
	await _wait(1.0)
	_smoke_kill_all()
	await _wait(0.5)
	_smoke_kill_all()
	await _wait(0.5)
	if not map.cleared:
		print("SMOKE: tower floor 1 not cleared, left ", map.alive)
	await change_map("tower_next", "start")
	print("SMOKE: tower floor ", map.tower_floor)
	# Invisible walls in front of the border trees; everything important inside.
	var outside := 0
	for spot in map.tower_spots + [map.boss_spawn, map.get_spawn("start")]:
		if not map.walk_area.has_point(spot as Vector2):
			outside += 1
	for off in GameMap.RIVAL_SPOTS.values():
		if not map.walk_area.has_point(map.boss_spawn + (off as Vector2)):
			outside += 1
	print("SMOKE: tower walls ", map.has_node("InnerWalls"), " walk area ", map.walk_area, " spots outside ", outside)
	_set_tower_floor(10)
	await change_map("tower", "start")
	player.invuln = 9999.0
	await _wait(1.5)
	var roles: Array = []
	var ilse: Rival = null
	for r in Game.rivals:
		var rv := r as Rival
		roles.append(rv.role)
		if rv.role == "priest":
			ilse = rv
	print("SMOKE: banner floor 10 ", roles, " fight active ", Game.boss_fight_active(), " exit sealed ", _smoke_exit_sealed())
	# Ilse heals a hurt friend; a stun stops it.
	if ilse != null:
		var garrick := Game.rivals[0] as Rival
		garrick.hp = garrick.max_hp * 0.5
		ilse.ability_cd = 0.0
		for i in 15:
			if ilse.state == "heal":
				break
			await _wait(0.1)
		var healing := ilse.state == "heal"
		ilse.apply_stun(1.0)
		print("SMOKE: ilse healing ", healing, " interrupted ", Game.heals_interrupted)
	await _wait(3.0)
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	if not map.cleared:
		print("SMOKE: tower floor 10 not cleared, left ", map.alive)
	print("SMOKE: banner beaten ", Game.rival_wins, " fight active ", Game.boss_fight_active(), " exit sealed ", _smoke_exit_sealed())
	await _wait(3.2)
	dialog.close()
	print("SMOKE: tower")

	# Jumping 10 floors ahead at Vex: clearing it pays the skipped mastery.
	await change_map("town", "respawn")
	var vex := _find_npc("keeper")
	if vex != null:
		interact(vex)
		await _wait(0.1)
		# Vex's long text scrolls: every choice stays on screen.
		var bottom := dialog.opts_scroll.get_global_rect().end.y
		print("SMOKE: vex dialog fits ", bottom <= dialog.get_viewport_rect().size.y, " (bottom ", int(bottom), " of ", int(dialog.get_viewport_rect().size.y), ", text box ", int(dialog.body_scroll.size.y), ")")
		dialog.close()
	var wl_before := Game.mastery_level()
	var jump_to := Game.tower_best + 10
	_set_tower_floor(jump_to)
	await change_map("tower", "start")
	player.invuln = 9999.0
	await _wait(1.0)
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	await _wait(3.2)
	dialog.close()
	print("SMOKE: jumped to floor ", jump_to, " cleared ", map.cleared, " mastery +", Game.mastery_level() - wl_before)

	# Route portals after a cleared floor, then stay on the risky route without leaving.
	var routes := 0
	for n in map.ground_fx.get_children():
		if n is Portal and (n as Portal).target_map == "tower_goto":
			routes += 1
	print("SMOKE: route portals ", routes)
	await change_map("tower_goto", "%d:5" % (jump_to + 5))
	player.invuln = 9999.0
	await _wait(1.0)
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	print("SMOKE: risky route floor ", map.tower_floor, " -> next ", Game.tower_floor, " route ", Game.tower_route)
	# Boss floor: level-ups don't heal while the King is alive.
	await change_map("tower_goto", "%d:5" % Game.tower_floor)
	player.invuln = 9999.0
	await _wait(1.0)
	print("SMOKE: boss floor ", map.tower_floor, " boss fight active ", Game.boss_fight_active())
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	await _wait(3.2)
	dialog.close()

	# Every biome: its look, layout and monsters, with nothing standing where
	# you start or where monsters appear.
	var biome_report: Array = []
	var blocked := 0
	for bi in Biomes.LIST.size():
		_set_tower_floor(bi * 10 + 1)
		await change_map("tower", "start")
		await _wait(0.3)
		var props := 0
		for n in map.entities.get_children():
			if n is Prop:
				props += 1
		var space := map.get_world_2d().direct_space_state
		for spot in [map.get_spawn("start")] + map.tower_spots:
			var q := PhysicsPointQueryParameters2D.new()
			q.position = spot
			q.collision_mask = 1
			if not space.intersect_point(q).is_empty():
				blocked += 1
		var names: Array = []
		for n2 in map.entities.get_children():
			var mon := n2 as Monster
			if mon != null and not names.has(mon.display_name):
				names.append(mon.display_name)
		biome_report.append("%s(%s,%d props,%d kinds)" % [str(map.biome["name"]), str(map.biome["layout"]), props, names.size()])
	print("SMOKE: biomes ", biome_report.size(), " blocked spots ", blocked)

	# Room shapes (RoomShape): each one, mirrored or not, keeps the start, the
	# hub, the way up and twelve monster spots on open floor, walls its holes,
	# and there's a way round them from the start to every monster spot.
	shapes_in_tests = true
	var shape_bad := 0
	var shape_lost := 0
	var shape_report: Array = []
	var chase_report: Array = []
	for si in RoomShape.SHAPES.size():
		MapBuilder.force_shape = str(RoomShape.SHAPES[si])
		MapBuilder.force_mirror = si % 2 == 1
		_set_tower_floor(21 + si * 10)
		await change_map("tower", "start")
		await _wait(0.2)
		var sp2 := map.get_world_2d().direct_space_state
		var pts: Array = [map.get_spawn("start"), map.hub_point()] + map.route_spots + map.tower_spots
		for pt in pts:
			var q2 := PhysicsPointQueryParameters2D.new()
			q2.position = pt
			q2.collision_mask = 1
			if RoomShape.blocked(pt as Vector2, 10.0) or not map.walk_area.has_point(pt as Vector2) or not sp2.intersect_point(q2).is_empty():
				shape_bad += 1
		for goal in map.tower_spots:
			var at: Vector2 = map.get_spawn("start")
			for step in 12:
				at = RoomShape.waypoint(at, goal as Vector2, 14.0)
				if at == goal:
					break
			if at != goal:
				shape_lost += 1
		shape_report.append("%s:%d holes,%d spots,%s" % [map.room_shape, map.room_holes.size(), map.tower_spots.size(), str(map.has_node("RoomWalls") or map.room_holes.is_empty())])
		# A monster that's after you finds its way round: from one arm of the
		# U to the other, from the bottom lane of the S to the top, from the
		# bottom of the O to the top.
		var ends := {"U": [Vector2(1030.0, 230.0), Vector2(260.0, 230.0)], "S": [Vector2(200.0, 150.0), Vector2(1100.0, 830.0)], "O": [Vector2(650.0, 150.0), Vector2(650.0, 780.0)]}
		if ends.has(map.room_shape):
			_smoke_clear_enemies()
			for hz in get_tree().get_nodes_in_group(Hazard.GROUP):
				hz.queue_free()
			var pair: Array = ends[map.room_shape]
			player.global_position = pair[0]
			var chaser := Monster.new()
			chaser.setup("mochi", pair[1], 20)
			Fx.add_entity(chaser)
			await get_tree().physics_frame
			chaser.speed = 300.0
			chaser.taunt(player, 30.0)
			var t_chase := Time.get_ticks_msec()
			var chase_trail: Array = []
			var got := false
			while Time.get_ticks_msec() - t_chase < 15000 and is_instance_valid(chaser):
				if chaser.global_position.distance_to(player.global_position) <= 120.0:
					got = true
					break
				await _wait(0.25)
				player.global_position = pair[0]
				if is_instance_valid(chaser) and chaser.global_position.distance_to(player.global_position) <= 200.0:
					# Close enough to fight (it may fall to you before the next look).
					got = true
				if is_instance_valid(chaser) and chase_trail.size() < 60 and (Time.get_ticks_msec() - t_chase) % 1500 < 260:
					chase_trail.append("%s %s" % [str(chaser.global_position.round()), chaser.state])
			chase_report.append("%s %s" % [map.room_shape, ("%.1fs" % (float(Time.get_ticks_msec() - t_chase) / 1000.0)) if got else ("lost " + str(chase_trail) if is_instance_valid(chaser) else "died " + str(chase_trail))])
			if is_instance_valid(chaser):
				chaser.queue_free()
	MapBuilder.force_shape = ""
	MapBuilder.force_mirror = false
	shapes_in_tests = false
	print("SMOKE: room shapes ", shape_report, " bad spots ", shape_bad, " no way round ", shape_lost, " chases ", chase_report)

	# The tower's own monsters: every one of the 220 spawns, moves and draws.
	player.invuln = 9999.0
	var made := 0
	for bi2 in Biomes.LIST.size():
		var batch: Array = []
		for id in Bestiary.ids_for_biome(bi2) + [Bestiary.rare_id(bi2)]:
			var mm := Monster.new()
			mm.setup(str(id), player.global_position + Vector2(randf_range(-260.0, 260.0), randf_range(-220.0, -60.0)), 20)
			Fx.add_entity(mm)
			batch.append(mm)
			made += 1
		await _wait(0.15)
		for mm in batch:
			if is_instance_valid(mm):
				mm.queue_free()
	print("SMOKE: bestiary ", made, " monsters spawned")
	var rare_m := Monster.new()
	rare_m.setup(Bestiary.rare_id(4), player.global_position + Vector2(120.0, 0.0), 30)
	Fx.add_entity(rare_m)
	await _wait(0.1)
	var rare_name := rare_m.display_name
	var rare_hp := rare_m.max_hp
	rare_m.receive_hit(1.0e12, "neutral", 0.0, Vector2.ZERO)
	await _wait(0.3)
	print("SMOKE: rare ", rare_name, " hp ", int(rare_hp), " kills ", Game.rare_kills, " lucky ", Game.achievements.has("lucky_find"))
	print("SMOKE: ", ", ".join(biome_report))

	# The top floor: the full Banner with Marshal Corvin, remodels and tier 4 teamwork.
	_set_tower_floor(GameMap.TOWER_TOP_FLOOR)
	await change_map("tower", "start")
	player.invuln = 9999.0
	await _wait(5.0)
	var roles_top: Array = []
	for r in Game.rivals:
		roles_top.append((r as Rival).role)
	player.invuln = 0.0
	player.hp = player.max_hp * 0.5
	Game.add_item("red_potion", 1)
	player.drink_potion()
	player.invuln = 9999.0
	await _wait(1.5)
	print("SMOKE: banner floor ", map.tower_floor, " ", map.biome["name"], " ", roles_top, " tier ", map.squad.tactics, " potion noted ", Game.potion_in_boss_fight)
	for i in 4:
		_smoke_kill_all()
		await _wait(0.5)
	print("SMOKE: banner wins ", Game.rival_wins, " floor cleared ", map.cleared, " corvin's seal ", Game.owns("corvins_seal"))
	await _wait(3.2)
	dialog.close()

	# Sound: every sound and track loaded, music switches, toggles work.
	var missing := 0
	for n in Sfx.SOUNDS + Sfx.TRACKS:
		if Sfx._streams.get(n) == null:
			missing += 1
			print("SMOKE: missing audio ", n)
	open_menu()
	menu._set_tab("help")
	await _wait(0.05)
	menu._toggle_music()
	menu._toggle_sounds()
	await _wait(0.05)
	menu._toggle_music()
	menu._toggle_sounds()
	close_menu()
	print("SMOKE: audio ", Sfx.SOUNDS.size() + Sfx.TRACKS.size() - missing, " loaded, music ", Sfx.current_track)
	# Music is fed by the game as an endless stream, going round seamlessly.
	Sfx.play_music("town")
	var fed_before: int = Sfx._pos
	Sfx._pos = Sfx._track_bytes.size() - 64
	var loops_before: int = Sfx.music_loops
	await _wait(1.0)
	print("SMOKE: music stream fed ", Sfx._feed != null, " playing ", Sfx._music.playing, " moved ", Sfx._pos != fed_before, " went round ", Sfx.music_loops > loops_before)

	# Android back gesture opens/closes the menu instead of quitting; app pause saves.
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var opened := menu.is_open
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_notification(NOTIFICATION_APPLICATION_PAUSED)
	var paused_menu := menu.is_open
	close_menu()
	_notification(NOTIFICATION_APPLICATION_RESUMED)
	print("SMOKE: back opens menu ", opened, ", closes ", not menu.is_open, ", pause opens menu ", paused_menu)

	# Updater: feed it a fake "latest release" answer and check it picks this platform's file.
	var upd := Updater.new()
	add_child(upd)
	upd.local_build = 5
	upd.update_found.connect(_smoke_update_found)
	var fake := {"tag_name": "build-7", "body": "Test notes", "html_url": "https://example.com/release",
		"assets": [{"name": Updater.platform_asset(), "browser_download_url": "https://example.com/file"}]}
	upd._on_done(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify(fake).to_utf8_buffer())
	title.show_update(7, "https://example.com/file", "Test notes")
	print("SMOKE: updater found build ", _smoke_found[0], " url ", _smoke_found[1])
	upd.queue_free()
	_show_unexpected_close()
	await _wait(0.05)
	dialog.close()

	# Level 500 and huge stats.
	for i in 30:
		Game.gain_xp(2000000000)
	print("SMOKE: level ", Game.level, " atk ", CombatMath.fmt_full(float(Game.derived()["atk"])))
	if Game.level != Game.MAX_LEVEL:
		print("SMOKE: level cap not reached")
	open_menu()
	menu._set_tab("status")
	await _wait(0.05)
	Game.raise_stat("str", 100)
	Game.raise_stat("agi", 100)
	Game.raise_stat("dex", 100)
	menu._set_tab("status")
	await _wait(0.05)
	menu._set_tab("equip")
	await _wait(0.05)
	close_menu()
	_set_tower_floor(GameMap.TOWER_TOP_FLOOR)
	await change_map("tower", "start")
	player.invuln = 9999.0
	await _wait(1.0)
	var big := player._nearest_enemy(99999.0)
	if big != null:
		player.position = big.global_position + Vector2(40.0, 0.0)
		await _wait(0.2)
		player._basic_attack()
		await _wait(0.5)
	# Tactics tier 4: roll, drink a potion and use a skill in the middle of a fight.
	print("SMOKE: tower tactics ", map.squad.tactics)
	Game.add_item("red_potion", 2)
	player.hp = player.max_hp * 0.5
	player._try_roll(Vector2.RIGHT)
	player.invuln = 9999.0
	await _wait(0.6)
	player.drink_potion()
	player.sp = player.max_sp
	player.skill_cd.clear()
	player.use_skill("bash")
	await _wait(3.0)
	await change_map("town", "respawn")
	print("SMOKE: level 500")

	# Party: swapping a companion, then fighting together on their own tactics.
	_swap_companion("sena", "kit")
	await change_map("field", "west")
	player.invuln = 9999.0
	for c in companions:
		(c as Companion).invuln = 9999.0
	await _wait(0.5)
	var buddy := player._nearest_enemy(99999.0)
	if buddy != null:
		player.position = buddy.global_position + Vector2(60.0, 0.0)
	await _wait(3.0)
	var tactics: Array = []
	for c in companions:
		tactics.append((c as Companion).tactic)
	print("SMOKE: party ", Game.party, " tactics ", tactics, " spawned ", companions.size())
	await change_map("town", "respawn")
	if _find_npc("sena") == null:
		print("SMOKE: sena missing from town after swap")

	# Settings: sliders, toggles, feedback link (not opened in tests).
	open_menu()
	menu._set_tab("settings")
	await _wait(0.05)
	menu._on_touch_scale(1.3)
	menu._on_touch_opacity(1.5)
	menu._on_music_volume(0.5)
	menu._on_sfx_volume(0.7)
	menu._toggle_hints()
	menu._toggle_hints()
	menu._toggle_fps()
	menu._toggle_fps()
	menu._set_tab("cards")
	await _wait(0.05)
	menu._next_title()
	close_menu()
	print("SMOKE: settings ok, feedback link ", Settings.feedback_link().length(), " chars")
	print("SMOKE: tutorial step ", Game.tutorial_step, ", achievements ", Game.achievements.size(), "/", Data.ACHIEVEMENTS.size(), ", title ", Game.title, ", cards found ", Game.cards_found.size())
	await _smoke_smith()
	Game.save_game()
	if not Game.load_game():
		print("SMOKE: load failed")
	_smoke_backup()
	_smoke_old_save()
	await _smoke_story()
	_smoke_language()
	await _smoke_rebirth()
	await _smoke_about()
	await _smoke_controller()
	await _smoke_town_layout()
	await _smoke_town_life()
	await _smoke_styles()
	await _smoke_hooded()
	await _smoke_full_texts()
	_smoke_stability()
	await _smoke_review()
	await _smoke_hazards()
	await _smoke_deep_hazards()
	await _smoke_access()
	await _smoke_trail()
	await _smoke_perfect()
	_smoke_full_updates()
	print("SMOKE TEST OK")
	get_tree().quit(0)
