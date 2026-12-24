class_name TouchControls
extends Control
## On-screen joystick and buttons for phones and tablets.
## Left half of the screen: drag to move. Right side: action buttons.
## Settings can swap the sides (left-handed) and move or resize any button
## and the joystick (the layout editor: start_editing()).

signal editing_done

const STICK_R := 70.0
## Every button (and the joystick) can be resized this far.
const SIZE_MIN := 0.6
const SIZE_MAX := 1.8

var stick_index := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var button_touches := {}
## The tutorial sets this to an action to make its button pulse.
var highlight := ""
## The layout editor: which button is picked, and the finger dragging it.
var editing := false
var selected := ""
var _drag_index := -1
var _drag_off := Vector2.ZERO
var _bar: PanelContainer
var _bar_text: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _layout() -> Array:
	# Button size comes from Settings (70%-150%); the layout grows from the
	# bottom-right corner (bottom-left when left-handed).
	var k := Settings.touch_scale
	var br := size - Vector2(110.0, 110.0) * k
	var out: Array = [
		["attack", "ATK", br, 58.0 * k],
		["dodge", "ROLL", br + Vector2(-128.0, 34.0) * k, 40.0 * k],
		["skill_1", "SKILL", br + Vector2(-104.0, -96.0) * k, 38.0 * k],
		["skill_2", "SKILL", br + Vector2(-6.0, -142.0) * k, 38.0 * k],
		["potion", "POT", br + Vector2(-226.0, 44.0) * k, 32.0 * k],
		["interact", "TALK", br + Vector2(-212.0, -60.0) * k, 34.0 * k],
		["menu", "MENU", Vector2(60.0, 200.0), 30.0 * k],
	]
	for b in out:
		var action := str(b[0])
		var at: Vector2 = b[2]
		if Settings.touch_left and action != "menu":
			b[2] = Vector2(size.x - at.x, at.y)
		var own := _own(action)
		if not own.is_empty():
			b[2] = Vector2(float(own[0]) * size.x, float(own[1]) * size.y)
			b[3] = float(b[3]) * float(own[2])
	return out


## A button you moved or resized yourself: [x share, y share, size], or [].
func _own(action: String) -> Array:
	var v: Variant = Settings.touch_layout.get(action, [])
	if v is Array and (v as Array).size() == 3:
		return v as Array
	return []


func _stick_r() -> float:
	var own := _own("stick")
	return STICK_R * Settings.touch_scale * (float(own[2]) if not own.is_empty() else 1.0)


## Where the joystick rests (it follows your thumb while you move).
func _stick_home() -> Vector2:
	var own := _own("stick")
	if not own.is_empty():
		return Vector2(float(own[0]) * size.x, float(own[1]) * size.y)
	return Vector2(size.x - 150.0 if Settings.touch_left else 150.0, size.y - 150.0)


## The half of the screen where touching moves you: the joystick's side.
func _stick_side(p: Vector2) -> bool:
	return (p.x < size.x * 0.5) == (_stick_home().x < size.x * 0.5)


func release_all() -> void:
	for idx in button_touches.keys():
		Input.action_release(str(button_touches[idx]))
	button_touches.clear()
	stick_index = -1
	Game.touch_move = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if editing:
		_edit_input(event)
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
			if _stick_side(st.position) and stick_index == -1:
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
			var v := (stick_pos - stick_origin) / _stick_r()
			Game.touch_move = v.limit_length(1.0)
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var op := Settings.touch_opacity
	var sr := _stick_r()
	if editing:
		# Dim the game behind, so the buttons stand out.
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.02, 0.45))
	var base := stick_origin if stick_index != -1 else _stick_home()
	var knob := stick_pos if stick_index != -1 else base
	if knob.distance_to(base) > sr:
		knob = base + (knob - base).normalized() * sr
	draw_circle(base, sr, Color(1.0, 1.0, 1.0, minf(1.0, 0.08 * op)))
	draw_arc(base, sr, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, minf(1.0, 0.35 * op)), 3.0, true)
	draw_circle(knob, 30.0 * Settings.touch_scale * (sr / (STICK_R * Settings.touch_scale)), Color(1.0, 1.0, 1.0, minf(1.0, 0.3 * op)))
	if editing:
		_edit_mark(base, sr, "stick", "MOVE")

	var player = null
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		player = Game.main.player
	for b in _layout():
		var action := str(b[0])
		var center: Vector2 = b[2]
		var r := float(b[3])
		var pressed := button_touches.values().has(action)
		var alpha := minf(0.95, (0.55 if pressed else 0.3) * op)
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
		# A wooden disc with a gold rim, like the menu's buttons.
		var wood := Ui.WOOD_DARK.lerp(Ui.WOOD, 0.55 if pressed else 0.25)
		draw_circle(center, r, Color(wood.r, wood.g, wood.b, (alpha + 0.15) if not dimmed else 0.18))
		draw_arc(center, r - 4.0, 0.0, TAU, 40, Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, minf(1.0, 0.35 * op) if not dimmed else 0.12), 1.5, true)
		draw_arc(center, r, 0.0, TAU, 40, Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, minf(1.0, 0.8 * op) if not dimmed else 0.25), 3.0, true)
		if action == highlight:
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)
			draw_arc(center, r + 8.0 + 4.0 * pulse, 0.0, TAU, 40, Color(1.0, 0.85, 0.3, 0.6 + 0.4 * pulse), 4.0, true)
		if sid != "":
			var cd: float = float(player.skill_cd.get(sid, 0.0))
			if cd > 0.0:
				var full := Game.skill_cooldown(sid, float(player.s.get("cd_mult", 1.0)))
				var frac := clampf(cd / maxf(0.1, full), 0.0, 1.0)
				draw_arc(center, r - 5.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, Color(0.0, 0.0, 0.0, 0.6), 8.0, true)
		# A drawn icon; skills also show their short name, the potion its count.
		var ic := Color(Ui.CREAM.r, Ui.CREAM.g, Ui.CREAM.b, minf(1.0, 0.95 * maxf(op, 0.6)) if not dimmed else 0.35)
		var k := r / 40.0
		var icon_at := center + (Vector2(0.0, -6.0) * k if sid != "" else Vector2.ZERO)
		ActionIcon.draw(self, ActionIcon.for_action(action, sid), icon_at, k * (1.15 if sid != "" else 1.4), ic)
		if sid != "":
			draw_string(font, center + Vector2(-r, r * 0.62), Lang.t(Game.skill_label(sid, true)), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(11.0 * clampf(Settings.touch_scale, 0.9, 1.3)), ic)
		if action == "potion":
			var pc := center + Vector2(r * 0.72, r * 0.62)
			draw_circle(pc, 10.0, Color(0.15, 0.09, 0.05, 0.9))
			draw_arc(pc, 10.0, 0.0, TAU, 16, Ui.GOLD, 1.5, true)
			draw_string(font, pc + Vector2(-12.0, 5.0), str(Game.item_count("red_potion")), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 13, Ui.CREAM)
		if action == "attack" and player != null and float(player.perfect_crit) > 0.0:
			# A perfect dodge's sure crit is ready.
			var pulse := 0.6 + 0.4 * sin(float(Time.get_ticks_msec()) * 0.012)
			draw_arc(center, r + 6.0, 0.0, TAU, 40, Color(0.6, 0.9, 1.0, pulse), 4.0, true)
		if editing:
			_edit_mark(center, r, action, "")
		if action == "menu" and Game.stat_points > 0:
			# Stat points to spend: a gold badge on MENU.
			var badge := center + Vector2(r * 0.8, -r * 0.8)
			var count := str(Game.stat_points) if Game.stat_points < 1000 else "999+"
			var br2 := maxf(12.0, 6.0 + 4.0 * float(count.length()))
			draw_circle(badge, br2, Color(1.0, 0.8, 0.3))
			draw_arc(badge, br2, 0.0, TAU, 24, DrawUtil.OUTLINE, 2.0, true)
			draw_string(font, badge + Vector2(-br2, 5.0), count, HORIZONTAL_ALIGNMENT_CENTER, br2 * 2.0, 13, Color(0.15, 0.1, 0.05))



# ---------------------------------------------------------------- layout editor

## Opens the layout editor: drag any button (or the joystick) to move it, and
## make the picked one smaller or bigger. The game waits meanwhile.
func start_editing() -> void:
	editing = true
	selected = ""
	_drag_index = -1
	release_all()
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	if _bar == null:
		_build_bar()
	_bar.visible = true
	_update_bar()


func stop_editing() -> void:
	editing = false
	selected = ""
	_drag_index = -1
	if _bar != null:
		_bar.visible = false
	process_mode = Node.PROCESS_MODE_INHERIT
	Settings.save_settings()
	editing_done.emit()


func _build_bar() -> void:
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", Ui.page_style())
	_bar.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_bar.add_child(v)
	_bar_text = Ui.label("", 16, Ui.INK, true)
	_bar_text.custom_minimum_size = Vector2(520.0, 0.0)
	_bar_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_bar_text)
	var h := Ui.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	h.add_child(Ui.button("Smaller", _resize.bind(-0.1), 110.0, 15))
	h.add_child(Ui.button("Bigger", _resize.bind(0.1), 110.0, 15))
	h.add_child(Ui.button("Reset all", _reset_layout, 120.0, 15))
	h.add_child(Ui.button("Done", stop_editing, 110.0, 15))


func _update_bar() -> void:
	if _bar == null:
		return
	if selected == "":
		_bar_text.text = Lang.t("Drag a button (or the joystick) to move it. Tap one, then Smaller or Bigger.")
	else:
		_bar_text.text = Lang.t("Picked: %s. Drag to move it; Smaller or Bigger to resize.") % Lang.t(_edit_name(selected))
	_bar.reset_size()
	_bar.position = Vector2((size.x - _bar.size.x) * 0.5, 12.0)


func _edit_name(action: String) -> String:
	match action:
		"stick":
			return "Joystick"
		"attack":
			return "Attack"
		"dodge":
			return "Roll"
		"skill_1":
			return "Skill 1"
		"skill_2":
			return "Skill 2"
		"potion":
			return "Potion"
		"interact":
			return "Talk"
		"menu":
			return "Menu"
	return action


func _edit_input(event: InputEvent) -> void:
	var pos := Vector2.INF
	var idx := 0
	var down := false
	var up := false
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pos = st.position
		idx = st.index
		down = st.pressed
		up = not st.pressed
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		pos = sd.position
		idx = sd.index
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		pos = mb.position
		down = mb.pressed
		up = not mb.pressed
	elif event is InputEventMouseMotion and _drag_index == 0:
		pos = (event as InputEventMouseMotion).position
	else:
		return
	if _bar != null and _bar.visible and _bar.get_global_rect().has_point(pos) and _drag_index == -1:
		# The editor's own buttons.
		return
	if down:
		var pick := _pick(pos)
		if pick != "":
			selected = pick
			_drag_index = idx
			_drag_off = _item_center(pick) - pos
			_update_bar()
		get_viewport().set_input_as_handled()
	elif up:
		if idx == _drag_index:
			_drag_index = -1
			Settings.save_settings()
		get_viewport().set_input_as_handled()
	elif idx == _drag_index and selected != "":
		place(selected, pos + _drag_off)
		get_viewport().set_input_as_handled()


## The button (or "stick") under [param p], or "".
func _pick(p: Vector2) -> String:
	for b in _layout():
		if p.distance_to(b[2]) <= float(b[3]) + 14.0:
			return str(b[0])
	if p.distance_to(_stick_home()) <= _stick_r() + 14.0:
		return "stick"
	return ""


func _item_center(action: String) -> Vector2:
	if action == "stick":
		return _stick_home()
	for b in _layout():
		if str(b[0]) == action:
			return b[2]
	return size * 0.5


func _item_r(action: String) -> float:
	if action == "stick":
		return _stick_r()
	for b in _layout():
		if str(b[0]) == action:
			return float(b[3])
	return 40.0


## Moves [param action]'s button (or "stick") to [param p], kept on screen.
func place(action: String, p: Vector2) -> void:
	var r := _item_r(action)
	var at := Vector2(clampf(p.x, r, size.x - r), clampf(p.y, r, size.y - r))
	var own := _own(action)
	var k := float(own[2]) if not own.is_empty() else 1.0
	Settings.touch_layout[action] = [at.x / maxf(1.0, size.x), at.y / maxf(1.0, size.y), k]
	queue_redraw()


func _resize(step: float) -> void:
	if selected == "":
		return
	var at := _item_center(selected)
	var own := _own(selected)
	var k := clampf((float(own[2]) if not own.is_empty() else 1.0) + step, SIZE_MIN, SIZE_MAX)
	Settings.touch_layout[selected] = [at.x / maxf(1.0, size.x), at.y / maxf(1.0, size.y), k]
	Settings.save_settings()
	queue_redraw()


func _reset_layout() -> void:
	Settings.touch_layout = {}
	selected = ""
	Settings.save_settings()
	_update_bar()
	queue_redraw()


## In the editor: a ring round each thing you can move; gold for the picked one.
func _edit_mark(center: Vector2, r: float, action: String, text: String) -> void:
	var picked := action == selected
	var c := Color(1.0, 0.85, 0.3, 0.95) if picked else Color(1.0, 1.0, 1.0, 0.45)
	var n := 24
	for i in n:
		if i % 2 == 0:
			var a0 := TAU * float(i) / float(n) + float(Time.get_ticks_msec()) * 0.0006
			draw_arc(center, r + 7.0, a0, a0 + TAU / float(n), 4, c, 3.0 if picked else 2.0, true)
	if text != "":
		draw_string(ThemeDB.fallback_font, center + Vector2(-r, 6.0), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 16, Color(1.0, 1.0, 1.0, 0.9))
