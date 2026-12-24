class_name Hud
extends Control
## Health, SP, stamina, XP, gold, skills, the boss bar and short messages.

## Messages on screen: [text, color, seconds left, times said]. At most
## SHOWN at once; the rest wait their turn in _waiting, and a message said
## again while it's showing or waiting just counts up ("x2").
var toasts: Array = []
var _waiting: Array = []
const SHOWN := 2
const TOAST_TIME := 3.5
const MAX_WAITING := 6
## The status, party and quest panels fade when a monster, or a townsperson
## and their name, is behind them.
var _fade := 1.0
var _quest_fade := 1.0
var _alpha := 1.0
var map_name := ""
var map_name_time := 0.0
var hint_time := 0.0
var quest_text := ""
## Guided start text (empty = hidden) and "Tutorial 2/7".
var tutorial_text := ""
var tutorial_label := ""


var _frame := StyleBoxFlat.new()
var _trough := StyleBoxFlat.new()
var _fill := StyleBoxFlat.new()


func _ready() -> void:
	_frame.set_corner_radius_all(12)
	_frame.set_border_width_all(3)
	_trough.set_border_width_all(1)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func add_toast(text: String, color: Color) -> void:
	for t in toasts:
		if str(t[0]) == text:
			t[3] = int(t[3]) + 1
			t[2] = TOAST_TIME
			return
	for w in _waiting:
		if str(w[0]) == text:
			w[3] = int(w[3]) + 1
			return
	_waiting.append([text, color, TOAST_TIME, 1])
	while _waiting.size() > MAX_WAITING:
		_waiting.pop_front()
	_show_waiting()


func _show_waiting() -> void:
	while toasts.size() < SHOWN and not _waiting.is_empty():
		toasts.append(_waiting.pop_front())


## Every message, showing or waiting (for tests).
func all_toasts() -> Array:
	return toasts + _waiting


const MAP_NAME_TIME := 2.8


func show_map_name(n: String) -> void:
	map_name = n
	map_name_time = MAP_NAME_TIME


func show_controls_hint() -> void:
	hint_time = 22.0


func _process(delta: float) -> void:
	# Messages go a little faster while others wait.
	var speed := 1.0 if _waiting.is_empty() else 1.6
	for t in toasts:
		t[2] = float(t[2]) - delta * speed
	toasts = toasts.filter(func(t) -> bool: return float(t[2]) > 0.0)
	_show_waiting()
	_update_fades(delta)
	map_name_time = maxf(0.0, map_name_time - delta)
	hint_time = maxf(0.0, hint_time - delta)
	queue_redraw()


## Fades the status and party panels, and the quest box, on their own when
## a monster or a townsperson's name is behind them.
func _update_fades(delta: float) -> void:
	var pts := _things_behind()
	var left: Array[Rect2] = [_status_rect().grow(16.0)]
	var party := _party_rect()
	if party.size.y > 0.0:
		left.append(party.grow(16.0))
	var quest: Array[Rect2] = []
	if quest_text != "":
		quest.append(_quest_rect().grow(16.0))
	_fade = move_toward(_fade, 0.35 if _any_inside(pts, left) else 1.0, delta * 4.0)
	_quest_fade = move_toward(_quest_fade, 0.35 if _any_inside(pts, quest) else 1.0, delta * 4.0)


## On-screen points that panels shouldn't hide: monsters, and townsfolk whose
## name is showing (their body and both ends of the name).
func _things_behind() -> PackedVector2Array:
	var pts := PackedVector2Array()
	var vp := get_viewport()
	if vp == null or Game.main == null or Game.main.player == null:
		return pts
	var xf := vp.get_canvas_transform()
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e != null and e.visible:
			pts.append(xf * e.global_position)
	for n in get_tree().get_nodes_in_group("interactable"):
		var npc := n as Npc
		# Only while their name is showing (when you're near them).
		if npc == null or not npc.visible or not (npc.highlight or npc._player_near()):
			continue
		var name_y := -96.0 if npc.hide_body else -30.0
		for off: Vector2 in [Vector2.ZERO, Vector2(-50.0, name_y), Vector2(50.0, name_y)]:
			pts.append(xf * (npc.global_position + off))
	return pts


func _any_inside(pts: PackedVector2Array, rects: Array[Rect2]) -> bool:
	for r in rects:
		for p in pts:
			if r.has_point(p):
				return true
	return false


const QUEST_W := 330.0
## Quest text size and line height (grow with Settings > Text size).
func _quest_px() -> int:
	return Settings.text_px(14)


func _quest_line() -> float:
	return float(_quest_px()) + 6.0
var _quest_key := ""
var _quest_lines := PackedStringArray()


func _quest_rect() -> Rect2:
	var n := maxi(1, _quest_wrapped().size())
	return Rect2(size.x - QUEST_W - 16.0, 14.0, QUEST_W, 54.0 + float(_quest_px() - 14) + _quest_line() * float(n - 1))


## The quest text, translated and broken into lines that fit the box.
func _quest_wrapped() -> PackedStringArray:
	var key := quest_text + "|" + Lang.code + "|" + str(Settings.text_size)
	if key != _quest_key:
		_quest_key = key
		_quest_lines = _wrap(Lang.t(quest_text), QUEST_W - 24.0, _quest_px())
	return _quest_lines


## Breaks text into lines no wider than max_w (whole words only).
func _wrap(txt: String, max_w: float, fsize: int) -> PackedStringArray:
	var f := _font()
	var lines := PackedStringArray()
	var line := ""
	for word: String in txt.split(" ", false):
		var longer: String = word if line == "" else line + " " + word
		if line != "" and f.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize).x > max_w:
			lines.append(line)
			line = word
		else:
			line = longer
	if line != "":
		lines.append(line)
	return lines


func _status_rect() -> Rect2:
	return Rect2(16.0, 14.0, 320.0, 140.0)


func _party_rect() -> Rect2:
	var comps: Array = Game.main.companions if Game.main != null else []
	if comps.is_empty():
		return Rect2()
	var y := 178.0
	if Game.use_touch:
		# Below the touch MENU button.
		y = 200.0 + 30.0 * Settings.touch_scale + 14.0
	elif Game.stat_points > 0:
		y = 196.0
	return Rect2(16.0, y, 230.0, 8.0 + 38.0 * float(comps.size()))


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(pos: Vector2, txt: String, fsize: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	_text_raw(pos, Lang.t(txt), fsize, color, align, width)


## Like _text, for text that is already translated.
func _text_raw(pos: Vector2, txt: String, fsize: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f := _font()
	var a := color.a * _alpha
	draw_string_outline(f, pos, txt, align, width, fsize, 4, Color(0.0, 0.0, 0.0, 0.7 * a))
	draw_string(f, pos, txt, align, width, fsize, Color(color.r, color.g, color.b, a))


## A rounded bar in a dark wooden groove, with a shine on top.
func _bar(rect: Rect2, value: float, max_value: float, color: Color, label: String) -> void:
	var rad := int(minf(6.0, rect.size.y * 0.5))
	_trough.set_corner_radius_all(rad)
	_trough.bg_color = Color(0.07, 0.04, 0.03, 0.85 * _alpha)
	_trough.border_color = Color(0.55, 0.4, 0.22, 0.9 * _alpha)
	draw_style_box(_trough, rect.grow(1.5))
	var frac := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	if frac > 0.0:
		var fw := maxf(float(rad) * 2.0, rect.size.x * frac)
		_fill.set_corner_radius_all(rad)
		_fill.bg_color = Color(color.r, color.g, color.b, color.a * _alpha)
		draw_style_box(_fill, Rect2(rect.position, Vector2(fw, rect.size.y)))
		_fill.bg_color = Color(1.0, 1.0, 1.0, 0.22 * _alpha)
		draw_style_box(_fill, Rect2(rect.position + Vector2(2.0, 1.0), Vector2(maxf(0.0, fw - 4.0), rect.size.y * 0.38)))
	if label != "":
		_text(rect.position + Vector2(8.0, rect.size.y - 3.0), label, 13, Color.WHITE)


## A dark wooden panel with a gold inlay and studs at the corners: readable
## over the world, matching the storybook menu.
func _panel(rect: Rect2) -> void:
	_frame.bg_color = Color(0.12, 0.075, 0.045, 0.8 * _alpha)
	_frame.border_color = Color(0.48, 0.3, 0.15, 0.95 * _alpha)
	draw_style_box(_frame, rect)
	var gold := Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, 0.5 * _alpha)
	draw_rect(rect.grow(-6.0), gold, false, 1.0)
	for c in [rect.position + Vector2(6.0, 6.0), Vector2(rect.end.x - 6.0, rect.position.y + 6.0), rect.end - Vector2(6.0, 6.0), Vector2(rect.position.x + 6.0, rect.end.y - 6.0)]:
		draw_circle(c, 3.0, Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, _alpha))


## Text written in ink, for parchment ribbons (no dark outline).
func _ink(pos: Vector2, txt: String, fsize: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(_font(), pos, Lang.t(txt), align, width, fsize, color)


func _draw() -> void:
	var player = null
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		player = Game.main.player
	if player != null:
		_alpha = _fade
		_draw_status(player)
		_draw_party()
		_alpha = 1.0
		if not Game.use_touch:
			_draw_skills(player)
	_draw_boss()
	_draw_quest()
	_draw_toasts()
	if tutorial_text != "":
		var box := _tutorial_box()
		var paper := Ui.page_style()
		paper.shadow_size = 6
		draw_style_box(paper, box)
		var fs := Settings.text_px(16)
		_ink(box.position + Vector2(14.0, 21.0), tutorial_label, Settings.text_px(13), Color(0.6, 0.32, 0.06))
		var lines := _wrap(Lang.t(tutorial_text), box.size.x - 28.0, fs)
		for i in lines.size():
			draw_string(_font(), box.position + Vector2(14.0, 47.0 + float(fs - 16) + (float(fs) + 6.0) * float(i)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 28.0, fs, Ui.INK)
	if Settings.show_fps:
		_text(Vector2(0.0, size.y - 8.0), "FPS %d" % Engine.get_frames_per_second(), 14, Color(0.7, 1.0, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 12.0)
	if map_name_time > 0.0:
		_draw_area_banner()
	if hint_time > 0.0:
		var a2 := clampf(hint_time / 2.0, 0.0, 1.0)
		var hint := "Move: WASD   Attack: J / click   Roll: Space   Skills: U, I   Potion: Q   Talk: E   Menu: Tab"
		if Game.pad_active:
			hint = "Move: %s   Attack: %s   Roll: %s   Skills: %s, %s   Potion: %s   Talk: %s   Menu: %s" % [Game.glyph("move"), Game.glyph("attack"), Game.glyph("dodge"), Game.glyph("skill_1"), Game.glyph("skill_2"), Game.glyph("potion"), Game.glyph("interact"), Game.glyph("menu")]
		elif Game.use_touch:
			hint = "Left side: move.  Buttons: attack, roll, skills, potion, talk.  MENU for stats and cards."
		_text(Vector2(0.0, size.y - 24.0), hint, 15, Color(1.0, 1.0, 1.0, a2), HORIZONTAL_ALIGNMENT_CENTER, size.x)


## The tutorial's parchment box: taller for long steps or bigger text.
func _tutorial_box() -> Rect2:
	var tw := minf(640.0, size.x - 80.0)
	var fs := Settings.text_px(16)
	var n := maxi(1, _wrap(Lang.t(tutorial_text), tw - 28.0, fs).size())
	return Rect2((size.x - tw) * 0.5, 54.0, tw, 62.0 + float(fs - 16) + (float(fs) + 6.0) * float(n - 1))


## Entering an area: its name on a big storybook ribbon that drops in,
## then fades.
func _draw_area_banner() -> void:
	var shown := MAP_NAME_TIME - map_name_time
	var a := clampf(map_name_time / 0.8, 0.0, 1.0) * clampf(shown / 0.25, 0.0, 1.0)
	var drop := (1.0 - clampf(shown / 0.3, 0.0, 1.0)) * -24.0
	var font := _font()
	var txt := Lang.t(map_name)
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 34).x
	var rw := tw + 120.0
	var y := size.y * 0.26 + drop
	var r := Rect2((size.x - rw) * 0.5, y - 36.0, rw, 52.0)
	Ui.draw_ribbon(self, r, 0.96 * a)
	for side in [-1.0, 1.0]:
		var d := Vector2(size.x * 0.5 + side * (tw * 0.5 + 30.0), y - 10.0)
		draw_colored_polygon(PackedVector2Array([d + Vector2(0.0, -7.0), d + Vector2(7.0, 0.0), d + Vector2(0.0, 7.0), d + Vector2(-7.0, 0.0)]), Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, a))
	draw_string(font, Vector2(r.position.x, y), txt, HORIZONTAL_ALIGNMENT_CENTER, rw, 34, Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, a))


func _draw_status(player) -> void:
	var sr := _status_rect()
	var x := sr.position.x
	var y := sr.position.y
	_panel(sr)
	# Your level on a medallion; your job and gold beside it.
	var med := Vector2(x + 44.0, y + 48.0)
	draw_circle(med + Vector2(0.0, 2.0), 30.0, Color(0.0, 0.0, 0.0, 0.3 * _alpha))
	draw_circle(med, 30.0, Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, _alpha))
	draw_circle(med, 25.0, Color(0.5, 0.17, 0.12, _alpha))
	draw_arc(med, 21.5, 0.0, TAU, 32, Color(0.9, 0.65, 0.35, 0.5 * _alpha), 1.0, true)
	_text(med + Vector2(-30.0, -6.0), "Lv", 11, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	_text(med + Vector2(-30.0, 15.0), str(Game.level), 20 if Game.level < 1000 else 15, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	_text(Vector2(x + 84.0, y + 28.0), "%s  ·  Job %d" % [Game.job_name(), Game.job_level()], 16, Ui.ACCENT)
	var coin := Vector2(x + 300.0, y + 22.0)
	draw_circle(coin, 7.0, Color(1.0, 0.82, 0.3, _alpha))
	draw_arc(coin, 7.0, 0.0, TAU, 16, Color(0.6, 0.4, 0.1, _alpha), 1.5, true)
	_text(Vector2(x + 84.0, y + 28.0), CombatMath.fmt_short(float(Game.gold)), 15, Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 206.0)
	var hp: float = player.hp
	var mhp: float = player.max_hp
	var sp: float = player.sp
	var msp: float = player.max_sp
	var st: float = player.stamina
	var mst: float = player.max_stamina
	_bar(Rect2(x + 84.0, y + 36.0, 222.0, 20.0), hp, mhp, Color(0.88, 0.27, 0.3), "HP %s / %s" % [CombatMath.fmt_short(hp), CombatMath.fmt_short(mhp)])
	_bar(Rect2(x + 84.0, y + 61.0, 222.0, 15.0), sp, msp, Color(0.32, 0.56, 0.98), "SP %d / %d" % [int(sp), int(msp)])
	_bar(Rect2(x + 84.0, y + 81.0, 222.0, 7.0), st, mst, Color(0.98, 0.84, 0.32), "")
	var need := float(Game.xp_to_next())
	var xp_label := "MAX LEVEL" if Game.level >= Game.MAX_LEVEL else "XP %s / %s" % [CombatMath.fmt_short(float(Game.xp)), CombatMath.fmt_short(need)]
	_bar(Rect2(x + 14.0, y + 96.0, 292.0, 13.0), float(Game.xp), need, Color(0.68, 0.48, 0.95), xp_label)
	var jneed := float(Game.job_xp_to_next())
	var jxp := float(Game.job_xp.get(Game.job, 0))
	var jlabel := "JOB MAX" if Game.job_level() >= Game.MAX_JOB_LEVEL else "Job %d / %d" % [int(jxp), int(jneed)]
	_bar(Rect2(x + 14.0, y + 115.0, 292.0, 13.0), jxp, jneed, Color(0.36, 0.78, 0.92), jlabel)
	# On touch screens the MENU button shows the count instead (TouchControls).
	if Game.stat_points > 0 and not Game.use_touch:
		_text(Vector2(x + 14.0, y + 162.0), "%d stat points to spend (Menu)" % Game.stat_points, 15, Ui.ACCENT)


func _draw_skills(player) -> void:
	var ids: Array = player.skill_ids()
	var slots := [
		[Game.glyph("attack"), "Attack", ""],
		[Game.glyph("dodge"), "Roll", ""],
	]
	var keys := [Game.glyph("skill_1"), Game.glyph("skill_2")]
	for i in mini(2, ids.size()):
		var sid := str(ids[i])
		if sid == "" or not Data.SKILLS.has(sid):
			slots.append([keys[i], "(empty)", ""])
		else:
			slots.append([keys[i], Game.skill_label(sid), sid])
	slots.append([Game.glyph("potion"), "Potion x%d" % Game.item_count("red_potion"), ""])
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
	var title := ""
	if b != null and is_instance_valid(b) and not b.is_dead:
		title = "KING MOCHI  Lv %d" % int(b.level)
	else:
		# A field boss shows its bar once it's fighting you.
		b = Game.field_boss_ref
		if b == null or not is_instance_valid(b) or b.is_dead or (b.target == null and b.hp >= b.max_hp):
			return
		title = "%s  Lv %d" % [Lang.t(str(b.display_name)), int(b.level)]
	var w := minf(560.0, size.x - 120.0)
	var r := Rect2((size.x - w) * 0.5, 22.0, w, 18.0)
	_text(Vector2(0.0, 16.0), title, 16, Color(1.0, 0.75, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)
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
	var w := minf(150.0, (size.x - 140.0) / float(maxi(1, n)) - 8.0)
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
		_text(Vector2(x, 40.0), r.display_name, 12, Ui.MUTED if down else Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, w)
		var rect := Rect2(x, 46.0, w, 12.0)
		if down:
			_bar(rect, 0.0, 1.0, Color(0.95, 0.35, 0.3), "DOWN")
		else:
			_bar(rect, r.hp, r.max_hp, Color(1.0, 0.85, 0.35) if note != "" else Color(0.95, 0.35, 0.3), note)


func _draw_party() -> void:
	var comps: Array = Game.main.companions if Game.main != null else []
	if comps.is_empty():
		return
	var pr := _party_rect()
	var x := pr.position.x
	var y := pr.position.y
	_panel(pr)
	for i in comps.size():
		var c := comps[i] as Companion
		if c == null or not is_instance_valid(c):
			continue
		var ry := y + 6.0 + 38.0 * float(i)
		_text(Vector2(x + 10.0, ry + 13.0), c.display_name, 13, Ui.TEXT if not c.is_dead else Ui.MUTED)
		_bar(Rect2(x + 64.0, ry + 3.0, 154.0, 12.0), 0.0 if c.is_dead else c.hp, c.max_hp, Color(0.9, 0.3, 0.32), "DOWN" if c.is_dead else "")
		# What they decided to do on their own.
		_text(Vector2(x + 64.0, ry + 31.0), "" if c.is_dead else c.tactic, 12, Color(0.6, 0.9, 1.0))


func _draw_quest() -> void:
	if quest_text == "":
		return
	var qr := _quest_rect()
	var x := qr.position.x
	_alpha = _quest_fade
	_panel(qr)
	_text(Vector2(x + 12.0, 34.0), "Quest", Settings.text_px(13), Ui.ACCENT)
	var lines := _quest_wrapped()
	var first := 56.0 + float(_quest_px() - 14)
	for i in lines.size():
		_text_raw(Vector2(x + 12.0, first + _quest_line() * float(i)), lines[i], _quest_px(), Ui.TEXT)
	_alpha = 1.0


func _draw_toasts() -> void:
	var y := 96.0
	if Game.boss_ref != null and is_instance_valid(Game.boss_ref):
		y = 120.0
	elif Game.field_boss_ref != null and is_instance_valid(Game.field_boss_ref) and Game.field_boss_ref.target != null:
		y = 120.0
	elif not Game.rivals.is_empty():
		y = 128.0
	# Below the tutorial box while it shows.
	if tutorial_text != "":
		y = maxf(y, _tutorial_box().end.y + 30.0)
	# Each message on a parchment ribbon, written in ink of its colour; long
	# ones (and bigger text) wrap onto more lines.
	var font := _font()
	var fs := Settings.text_px(16)
	var line := float(fs) + 6.0
	var widest := size.x - 160.0
	for t in toasts:
		var a := clampf(float(t[2]) / 0.6, 0.0, 1.0)
		var c: Color = Ui.ink(t[1])
		var txt := Lang.t(str(t[0]))
		if int(t[3]) > 1:
			txt += "  x%d" % int(t[3])
		var lines := _wrap(txt, widest - 40.0, fs)
		var tw := 0.0
		for l in lines:
			tw = maxf(tw, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x)
		var rw := minf(tw + 40.0, widest)
		var r := Rect2((size.x - rw) * 0.5, y - float(fs) - 4.0, rw, float(fs) + 12.0 + line * float(lines.size() - 1))
		Ui.draw_ribbon(self, r, 0.94 * a)
		for i in lines.size():
			draw_string(font, Vector2(r.position.x, y + line * float(i)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, rw, fs, Color(c.r, c.g, c.b, a))
		y += r.size.y + 8.0
