class_name TouchControls
extends Control
## On-screen joystick and buttons for phones and tablets.
## Left half of the screen: drag to move. Right side: action buttons.

const STICK_R := 70.0

var stick_index := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var button_touches := {}
## The tutorial sets this to an action to make its button pulse.
var highlight := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _layout() -> Array:
	# Button size comes from Settings (70%-150%); the layout grows from the bottom-right corner.
	var k := Settings.touch_scale
	var br := size - Vector2(110.0, 110.0) * k
	return [
		["attack", "ATK", br, 58.0 * k],
		["dodge", "ROLL", br + Vector2(-128.0, 34.0) * k, 40.0 * k],
		["skill_1", "SKILL", br + Vector2(-104.0, -96.0) * k, 38.0 * k],
		["skill_2", "SKILL", br + Vector2(-6.0, -142.0) * k, 38.0 * k],
		["potion", "POT", br + Vector2(-226.0, 44.0) * k, 32.0 * k],
		["interact", "TALK", br + Vector2(-212.0, -60.0) * k, 34.0 * k],
		["menu", "MENU", Vector2(60.0, 200.0), 30.0 * k],
	]


func _stick_r() -> float:
	return STICK_R * Settings.touch_scale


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
	var base := stick_origin if stick_index != -1 else Vector2(150.0, size.y - 150.0)
	var knob := stick_pos if stick_index != -1 else base
	if knob.distance_to(base) > sr:
		knob = base + (knob - base).normalized() * sr
	draw_circle(base, sr, Color(1.0, 1.0, 1.0, minf(1.0, 0.08 * op)))
	draw_arc(base, sr, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, minf(1.0, 0.35 * op)), 3.0, true)
	draw_circle(knob, 30.0 * Settings.touch_scale, Color(1.0, 1.0, 1.0, minf(1.0, 0.3 * op)))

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
		ActionIcon.draw(self, ActionIcon.for_action(action, sid), icon_at, k * (0.85 if sid != "" else 1.0), ic)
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
		if action == "menu" and Game.stat_points > 0:
			# Stat points to spend: a gold badge on MENU.
			var badge := center + Vector2(r * 0.8, -r * 0.8)
			var count := str(Game.stat_points) if Game.stat_points < 1000 else "999+"
			var br2 := maxf(12.0, 6.0 + 4.0 * float(count.length()))
			draw_circle(badge, br2, Color(1.0, 0.8, 0.3))
			draw_arc(badge, br2, 0.0, TAU, 24, DrawUtil.OUTLINE, 2.0, true)
			draw_string(font, badge + Vector2(-br2, 5.0), count, HORIZONTAL_ALIGNMENT_CENTER, br2 * 2.0, 13, Color(0.15, 0.1, 0.05))
