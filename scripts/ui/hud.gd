class_name Hud
extends Control
## Health, SP, stamina, XP, gold, skills, the boss bar and short messages.

## Messages on screen now: [text, color, time left, added (ms), keep]. At
## most MAX_TOASTS. "keep" marks held news that survives a map change.
var toasts: Array = []
## Messages waiting for a free spot (never dropped).
var waiting: Array = []
## News held while you fight (achievements, job level-ups): [text, color].
var held: Array = []
## Levels gained while fighting, shown as one message afterwards.
var held_levels := 0
## Seconds since the last fight (or map change); held news waits for a calm moment.
var calm_time := 0.0
var map_name := ""
var map_name_time := 0.0
var hint_time := 0.0
var quest_text := ""
## Guided start text (empty = hidden) and "Tutorial 2/7".
var tutorial_text := ""
var tutorial_label := ""


const MAX_TOASTS := 3
const TOAST_TIME := 4.5
## Space kept free on each side of the top centre: the status panel on the
## left, the quest panel and the touch MENU button on the right.
const SIDE := 360.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func add_toast(text: String, color: Color) -> void:
	for t in toasts + waiting:
		if str(t[0]) == text:
			return
	waiting.append([text, color, TOAST_TIME, Time.get_ticks_msec(), false])


## News that can wait: shown after the fight (see Game.notice).
func add_notice(text: String, color: Color) -> void:
	for t in held + toasts + waiting:
		if str(t[0]) == text:
			return
	held.append([text, color])


func add_levels(count: int) -> void:
	held_levels += count


## Fighting = a boss or the Ashen Banner is up, or you hit or were hit in the
## last few seconds.
func _in_combat() -> bool:
	if Game.boss_fight_active():
		return true
	var b = Game.boss_ref
	if b != null and is_instance_valid(b) and not b.is_dead:
		return true
	if Game.main == null or Game.main.player == null or not is_instance_valid(Game.main.player):
		return false
	return float(Game.main.player.combat_timer) > 0.0


func _release_held() -> void:
	if held_levels > 0:
		var pts := held_levels * Game.POINTS_PER_LEVEL
		if held_levels == 1:
			waiting.append(["Level up! You are level %d. +%d stat points (open the menu)." % [Game.level, pts], Color(1.0, 0.88, 0.35), TOAST_TIME, Time.get_ticks_msec(), true])
		else:
			waiting.append(["+%d levels! You are level %d. +%d stat points (open the menu)." % [held_levels, Game.level, pts], Color(1.0, 0.88, 0.35), TOAST_TIME, Time.get_ticks_msec(), true])
		held_levels = 0
	for h in held:
		waiting.append([h[0], h[1], TOAST_TIME, Time.get_ticks_msec(), true])
	held.clear()


## The width of the message column in the top centre.
func _toast_width() -> float:
	return maxf(420.0, size.x - 2.0 * SIDE)


func show_map_name(n: String) -> void:
	map_name = n
	map_name_time = 2.8
	# Messages about the old map are stale on the new one; held news stays.
	# (Messages from building this map are only a moment old.)
	var cutoff := Time.get_ticks_msec() - 2500
	var fresh := func(t) -> bool: return bool(t[4]) or int(t[3]) >= cutoff
	waiting = waiting.filter(fresh)
	# Anything already on screen for a second has been seen.
	toasts = toasts.filter(func(t) -> bool: return float(t[2]) > TOAST_TIME - 1.0)


func show_controls_hint() -> void:
	hint_time = 22.0


func _process(delta: float) -> void:
	var busy: bool = _in_combat() or (Game.main != null and bool(Game.main.changing)) or map_name_time > 0.0
	calm_time = 0.0 if busy else calm_time + delta
	if busy:
		# News that hasn't been shown yet goes back to wait for the fight to end.
		for t in waiting:
			if bool(t[4]):
				held.append([t[0], t[1]])
		waiting = waiting.filter(func(t) -> bool: return not bool(t[4]))
	if (not held.is_empty() or held_levels > 0) and calm_time >= 1.0:
		_release_held()
	# The big place name gets the screen to itself; messages wait for it.
	if map_name_time <= 0.0:
		for t in toasts:
			t[2] = float(t[2]) - delta
		toasts = toasts.filter(func(t) -> bool: return float(t[2]) > 0.0)
		while toasts.size() < MAX_TOASTS and not waiting.is_empty():
			toasts.append(waiting.pop_front())
	map_name_time = maxf(0.0, map_name_time - delta)
	hint_time = maxf(0.0, hint_time - delta)
	queue_redraw()


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(pos: Vector2, txt: String, fsize: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f := _font()
	txt = Lang.t(txt)
	draw_string_outline(f, pos, txt, align, width, fsize, 4, Color(0.0, 0.0, 0.0, 0.7 * color.a))
	draw_string(f, pos, txt, align, width, fsize, color)


func _bar(rect: Rect2, value: float, max_value: float, color: Color, label: String, label_size: int = 13) -> void:
	draw_rect(rect.grow(2.0), Color(0.0, 0.0, 0.0, 0.55))
	draw_rect(rect, Color(0.18, 0.18, 0.22))
	var frac := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * frac, rect.size.y)), color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * frac, rect.size.y * 0.35)), Color(1.0, 1.0, 1.0, 0.18))
	if label != "":
		_text(rect.position + Vector2(6.0, rect.size.y - maxf(2.0, (rect.size.y - float(label_size)) * 0.5 + 2.0)), label, label_size, Color.WHITE)


func _panel(rect: Rect2) -> void:
	draw_rect(rect, Color(0.08, 0.09, 0.12, 0.72))
	draw_rect(rect, Color(0.95, 0.85, 0.55, 0.35), false, 2.0)


func _draw() -> void:
	var player = null
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		player = Game.main.player
	if player != null:
		_draw_status(player)
		_draw_party()
		if not Game.use_touch:
			_draw_skills(player)
	_draw_boss()
	_draw_quest()
	_draw_toasts()
	if tutorial_text != "":
		var tw := minf(640.0, _toast_width())
		var box := Rect2((size.x - tw) * 0.5, 54.0, tw, 62.0)
		draw_rect(box, Color(0.08, 0.06, 0.14, 0.82))
		draw_rect(box, Color(1.0, 0.85, 0.35, 0.9), false, 2.0)
		_text(box.position + Vector2(12.0, 20.0), tutorial_label, 13, Color(1.0, 0.85, 0.35))
		_text(box.position + Vector2(12.0, 46.0), tutorial_text, 16, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT, tw - 24.0)
	if Settings.show_fps:
		_text(Vector2(0.0, size.y - 8.0), "FPS %d" % Engine.get_frames_per_second(), 14, Color(0.7, 1.0, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 12.0)
	if map_name_time > 0.0:
		var a := clampf(map_name_time / 0.8, 0.0, 1.0)
		# Shrinks to fit the centre column, clear of the side panels.
		var fs := 40
		while fs > 24 and _font().get_string_size(Lang.t(map_name), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > _toast_width():
			fs -= 2
		_text(Vector2(0.0, size.y * 0.32), map_name, fs, Color(1.0, 0.95, 0.8, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if hint_time > 0.0:
		var a2 := clampf(hint_time / 2.0, 0.0, 1.0)
		var hint := "Move: WASD   Attack: J / click   Roll: Space   Skills: U, I   Potion: Q   Talk: E   Menu: Tab"
		if Game.use_touch:
			hint = "Left side: move.  Buttons: attack, roll, skills, potion, talk.  MENU for stats and cards."
		_text(Vector2(0.0, size.y - 24.0), hint, 15, Color(1.0, 1.0, 1.0, a2), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _draw_status(player) -> void:
	var x := 16.0
	var y := 14.0
	var w := 320.0
	_panel(Rect2(x, y, w, 146.0))
	# Gold on the right, level and job on the left, never on top of each other.
	var gold_text := "%s g" % CombatMath.fmt_short(float(Game.gold))
	var gold_w := _font().get_string_size(gold_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var title := "Lv %d  %s" % [Game.level, Game.job_name()]
	var title_size := 19
	while title_size > 13 and _font().get_string_size(Lang.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > w - 28.0 - gold_w - 14.0:
		title_size -= 1
	_text(Vector2(x + 14.0, y + 26.0), title, title_size, Ui.ACCENT)
	_text(Vector2(x + 14.0, y + 26.0), gold_text, 17, Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, w - 28.0)
	var hp: float = player.hp
	var mhp: float = player.max_hp
	var sp: float = player.sp
	var msp: float = player.max_sp
	var st: float = player.stamina
	var mst: float = player.max_stamina
	var bw := w - 28.0
	_bar(Rect2(x + 14.0, y + 36.0, bw, 21.0), hp, mhp, Color(0.9, 0.3, 0.32), "HP %s / %s" % [CombatMath.fmt_short(hp), CombatMath.fmt_short(mhp)], 15)
	_bar(Rect2(x + 14.0, y + 62.0, bw, 17.0), sp, msp, Color(0.35, 0.6, 1.0), "SP %d / %d" % [int(sp), int(msp)], 14)
	_bar(Rect2(x + 14.0, y + 84.0, bw, 7.0), st, mst, Color(0.95, 0.85, 0.35), "")
	var need := float(Game.xp_to_next())
	var xp_label := "MAX LEVEL" if Game.level >= Game.MAX_LEVEL else "XP %s / %s" % [CombatMath.fmt_short(float(Game.xp)), CombatMath.fmt_short(need)]
	_bar(Rect2(x + 14.0, y + 97.0, bw, 16.0), float(Game.xp), need, Color(0.7, 0.5, 0.95), xp_label, 14)
	var jneed := float(Game.job_xp_to_next())
	var jxp := float(Game.job_xp.get(Game.job, 0))
	var jlabel := "Job Lv %d  ·  MAX" % Game.job_level() if Game.job_level() >= Game.MAX_JOB_LEVEL else "Job Lv %d  ·  %d / %d" % [Game.job_level(), int(jxp), int(jneed)]
	_bar(Rect2(x + 14.0, y + 119.0, bw, 16.0), jxp, jneed, Color(0.4, 0.8, 0.95), jlabel, 14)
	if Game.stat_points > 0:
		_text(Vector2(x + 14.0, y + 170.0), "%d stat points to spend (Menu)" % Game.stat_points, 16, Ui.ACCENT)


func _draw_skills(player) -> void:
	var ids: Array = player.skill_ids()
	var slots := [
		["J", "Attack", ""],
		["Space", "Roll", ""],
	]
	var keys := ["U", "I"]
	for i in mini(2, ids.size()):
		var sid := str(ids[i])
		if sid == "" or not Data.SKILLS.has(sid):
			slots.append([keys[i], "(empty)", ""])
		else:
			slots.append([keys[i], Game.skill_label(sid), sid])
	slots.append(["Q", "Potion x%d" % Game.item_count("red_potion"), ""])
	var w := 104.0
	var h := 58.0
	var gap := 8.0
	var total := float(slots.size()) * (w + gap) - gap
	var x0 := size.x - total - 16.0
	var y0 := size.y - h - 16.0
	for i in slots.size():
		var sl: Array = slots[i]
		var r := Rect2(x0 + float(i) * (w + gap), y0, w, h)
		_panel(r)
		var skill_id := str(sl[2])
		var locked := false
		if skill_id != "":
			locked = not Game.skill_unlocked(skill_id)
			var cd: float = float(player.skill_cd.get(skill_id, 0.0))
			var full := Game.skill_cooldown(skill_id, float(player.s.get("cd_mult", 1.0)))
			if cd > 0.0 and full > 0.0:
				var frac := clampf(cd / full, 0.0, 1.0)
				draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * frac)), Color(0.0, 0.0, 0.0, 0.55))
		var empty := str(sl[1]) == "(empty)"
		var col := Ui.MUTED if locked or empty else Ui.TEXT
		_text(r.position + Vector2(0.0, 24.0), str(sl[1]), 15, col, HORIZONTAL_ALIGNMENT_CENTER, w)
		var key := str(sl[0])
		if locked:
			key = "Locked"
		elif empty:
			key = "Menu > Skills"
		_text(r.position + Vector2(0.0, 46.0), key, 13, Ui.ACCENT if not locked else Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, w)


func _draw_boss() -> void:
	if not Game.rivals.is_empty():
		_draw_rivals()
		return
	var b = Game.boss_ref
	if b == null or not is_instance_valid(b) or b.is_dead:
		return
	var w := minf(560.0, _toast_width())
	var r := Rect2((size.x - w) * 0.5, 22.0, w, 18.0)
	_text(Vector2(0.0, 16.0), "KING MOCHI  Lv %d" % int(b.level), 16, Color(1.0, 0.75, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var bhp: float = b.hp
	var bmax: float = b.max_hp
	_bar(r, bhp, bmax, Color(0.95, 0.35, 0.3), "")


## The Ashen Banner: one small bar per member, "DOWN" once they fall.
func _draw_rivals() -> void:
	var n := Game.rivals.size()
	var floor_no := Game.tower_floor
	if Game.main != null and Game.main.map != null:
		floor_no = int(Game.main.map.tower_floor)
	_text(Vector2(0.0, 16.0), "ASHEN BANNER  ·  Floor %d" % floor_no, 16, Color(1.0, 0.72, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var w := minf(150.0, _toast_width() / float(maxi(1, n)) - 8.0)
	var total := float(n) * (w + 8.0) - 8.0
	var x0 := (size.x - total) * 0.5
	for i in n:
		var r := Game.rivals[i] as Rival
		if r == null or not is_instance_valid(r):
			continue
		var x := x0 + float(i) * (w + 8.0)
		var down := r.is_dead
		var note := ""
		if not down and r.role == "priest" and r.state == "heal":
			note = "HEALING"
		_text(Vector2(x, 40.0), r.display_name, 13, Ui.MUTED if down else Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, w)
		var rect := Rect2(x, 46.0, w, 12.0)
		if down:
			_bar(rect, 0.0, 1.0, Color(0.95, 0.35, 0.3), "DOWN")
		else:
			_bar(rect, r.hp, r.max_hp, Color(1.0, 0.85, 0.35) if note != "" else Color(0.95, 0.35, 0.3), note)


func _draw_party() -> void:
	var comps: Array = Game.main.companions if Game.main != null else []
	if comps.is_empty():
		return
	var x := 16.0
	var y := 170.0 if Game.stat_points <= 0 else 196.0
	var row := 42.0
	var h := 8.0 + row * float(comps.size())
	_panel(Rect2(x, y, 250.0, h))
	for i in comps.size():
		var c := comps[i] as Companion
		if c == null or not is_instance_valid(c):
			continue
		var ry := y + 6.0 + row * float(i)
		_text(Vector2(x + 10.0, ry + 14.0), c.display_name, 14, Ui.TEXT if not c.is_dead else Ui.MUTED)
		_bar(Rect2(x + 70.0, ry + 3.0, 166.0, 13.0), 0.0 if c.is_dead else c.hp, c.max_hp, Color(0.9, 0.3, 0.32), "DOWN" if c.is_dead else "")
		# What they decided to do on their own.
		_text(Vector2(x + 70.0, ry + 33.0), "" if c.is_dead else c.tactic, 13, Color(0.6, 0.9, 1.0))


func _draw_quest() -> void:
	if quest_text == "":
		return
	var w := 330.0
	var x := size.x - w - 16.0
	_panel(Rect2(x, 14.0, w, 56.0))
	_text(Vector2(x + 12.0, 34.0), "Quest", 14, Ui.ACCENT)
	_text(Vector2(x + 12.0, 58.0), quest_text, 15, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0)


func _draw_toasts() -> void:
	if map_name_time > 0.0:
		return
	var y := 96.0
	if Game.boss_ref != null and is_instance_valid(Game.boss_ref):
		y = 120.0
	elif not Game.rivals.is_empty():
		y = 128.0
	if tutorial_text != "":
		y = maxf(y, 140.0)
	var w := _toast_width()
	var x0 := (size.x - w) * 0.5
	var f := _font()
	for t in toasts:
		var a := clampf(float(t[2]) / 0.6, 0.0, 1.0)
		var c: Color = t[1]
		var txt := Lang.t(str(t[0]))
		var h := f.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, w, 18).y
		draw_multiline_string_outline(f, Vector2(x0, y), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 18, -1, 4, Color(0.0, 0.0, 0.0, 0.7 * a))
		draw_multiline_string(f, Vector2(x0, y), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 18, -1, Color(c.r, c.g, c.b, a))
		y += h + 6.0
