class_name TouchControls
extends Control
## On-screen joystick and buttons for phones and tablets.
## Left half of the screen: drag to move. Right side: action buttons.

const STICK_R := 70.0

var stick_index := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var button_touches := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _layout() -> Array:
	var br := size - Vector2(110.0, 110.0)
	return [
		["attack", "ATK", br, 58.0],
		["dodge", "ROLL", br + Vector2(-128.0, 34.0), 40.0],
		["skill_1", "SKILL", br + Vector2(-104.0, -96.0), 38.0],
		["skill_2", "SKILL", br + Vector2(-6.0, -142.0), 38.0],
		["potion", "POT", br + Vector2(-226.0, 44.0), 32.0],
		["interact", "TALK", br + Vector2(-212.0, -60.0), 34.0],
		["menu", "MENU", Vector2(60.0, 200.0), 30.0],
	]


func release_all() -> void:
	for idx in button_touches.keys():
		Input.action_release(str(button_touches[idx]))
	button_touches.clear()
	stick_index = -1
	Game.touch_move = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			for b in _layout():
				var center: Vector2 = b[2]
				if st.position.distance_to(center) <= float(b[3]) + 10.0:
					button_touches[st.index] = str(b[0])
					Input.action_press(str(b[0]))
					get_viewport().set_input_as_handled()
					return
			if st.position.x < size.x * 0.5 and stick_index == -1:
				stick_index = st.index
				stick_origin = st.position
				stick_pos = st.position
				get_viewport().set_input_as_handled()
		else:
			if button_touches.has(st.index):
				Input.action_release(str(button_touches[st.index]))
				button_touches.erase(st.index)
			if st.index == stick_index:
				stick_index = -1
				Game.touch_move = Vector2.ZERO
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == stick_index:
			stick_pos = sd.position
			var v := (stick_pos - stick_origin) / STICK_R
			Game.touch_move = v.limit_length(1.0)
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var base := stick_origin if stick_index != -1 else Vector2(150.0, size.y - 150.0)
	var knob := stick_pos if stick_index != -1 else base
	if knob.distance_to(base) > STICK_R:
		knob = base + (knob - base).normalized() * STICK_R
	draw_circle(base, STICK_R, Color(1.0, 1.0, 1.0, 0.08))
	draw_arc(base, STICK_R, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.35), 3.0, true)
	draw_circle(knob, 30.0, Color(1.0, 1.0, 1.0, 0.3))

	var player = null
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		player = Game.main.player
	for b in _layout():
		var action := str(b[0])
		var center: Vector2 = b[2]
		var r := float(b[3])
		var pressed := button_touches.values().has(action)
		var alpha := 0.55 if pressed else 0.3
		var dimmed := false
		if action == "interact":
			dimmed = player == null or player.interact_target == null
		var sid := ""
		if player != null and (action == "skill_1" or action == "skill_2"):
			var ids: Array = player.skill_ids()
			var idx := 0 if action == "skill_1" else 1
			if idx < ids.size():
				sid = str(ids[idx])
				dimmed = not Game.skill_unlocked(sid)
		draw_circle(center, r, Color(0.1, 0.1, 0.15, alpha if not dimmed else 0.15))
		draw_arc(center, r, 0.0, TAU, 40, Color(1.0, 0.9, 0.6, 0.7 if not dimmed else 0.25), 3.0, true)
		if sid != "":
			var cd: float = float(player.skill_cd.get(sid, 0.0))
			if cd > 0.0:
				var full := float(Data.SKILLS[sid]["cd"]) * float(player.s.get("cd_mult", 1.0))
				var frac := clampf(cd / maxf(0.1, full), 0.0, 1.0)
				draw_arc(center, r - 5.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, Color(0.0, 0.0, 0.0, 0.6), 8.0, true)
		var label := str(b[1])
		if sid != "":
			label = str(Data.SKILLS[sid]["short"])
		if action == "potion":
			label = "POT %d" % Game.item_count("red_potion")
		var tc := Color(1.0, 1.0, 1.0, 0.9 if not dimmed else 0.35)
		draw_string(font, center + Vector2(-r, 6.0), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 15, tc)
