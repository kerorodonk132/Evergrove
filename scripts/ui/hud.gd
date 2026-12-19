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
## The status and party panels fade when a monster is behind them.
var _fade := 1.0
var _alpha := 1.0
var map_name := ""
var map_name_time := 0.0
var hint_time := 0.0
var quest_text := ""
## Guided start text (empty = hidden) and "Tutorial 2/7".
var tutorial_text := ""
var tutorial_label := ""


func _ready() -> void:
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


func show_map_name(n: String) -> void:
	map_name = n
	map_name_time = 2.8


func show_controls_hint() -> void:
	hint_time = 22.0


func _process(delta: float) -> void:
	# Messages go a little faster while others wait.
	var speed := 1.0 if _waiting.is_empty() else 1.6
	for t in toasts:
		t[2] = float(t[2]) - delta * speed
	toasts = toasts.filter(func(t) -> bool: return float(t[2]) > 0.0)
	_show_waiting()
	_fade = move_toward(_fade, 0.35 if _monster_behind_panels() else 1.0, delta * 4.0)
	map_name_time = maxf(0.0, map_name_time - delta)
	hint_time = maxf(0.0, hint_time - delta)
	queue_redraw()


## Whether a monster is behind the status or party panel (on screen).
func _monster_behind_panels() -> bool:
	var vp := get_viewport()
	if vp == null or Game.main == null or Game.main.player == null:
		return false
	var xf := vp.get_canvas_transform()
	var rects: Array[Rect2] = [_status_rect().grow(16.0)]
	var party := _party_rect()
	if party.size.y > 0.0:
		rects.append(party.grow(16.0))
	if quest_text != "":
		rects.append(_quest_rect().grow(16.0))
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Node2D
		if e == null or not e.visible:
			continue
		var p: Vector2 = xf * e.global_position
		for r in rects:
			if r.has_point(p):
				return true
	return false


func _quest_rect() -> Rect2:
	return Rect2(size.x - 346.0, 14.0, 330.0, 54.0)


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
	var f := _font()
	txt = Lang.t(txt)
	var a := color.a * _alpha
	draw_string_outline(f, pos, txt, align, width, fsize, 4, Color(0.0, 0.0, 0.0, 0.7 * a))
	draw_string(f, pos, txt, align, width, fsize, Color(color.r, color.g, color.b, a))


func _bar(rect: Rect2, value: float, max_value: float, color: Color, label: String) -> void:
	draw_rect(rect.grow(2.0), Color(0.0, 0.0, 0.0, 0.55 * _alpha))
	draw_rect(rect, Color(0.18, 0.18, 0.22, _alpha))
	var frac := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * frac, rect.size.y)), Color(color.r, color.g, color.b, color.a * _alpha))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * frac, rect.size.y * 0.35)), Color(1.0, 1.0, 1.0, 0.18 * _alpha))
	if label != "":
		_text(rect.position + Vector2(6.0, rect.size.y - 3.0), label, 13, Color.WHITE)


func _panel(rect: Rect2) -> void:
	draw_rect(rect, Color(0.08, 0.09, 0.12, 0.72 * _alpha))
	draw_rect(rect, Color(0.95, 0.85, 0.55, 0.35 * _alpha), false, 2.0)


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
		var tw := minf(640.0, size.x - 80.0)
		var box := Rect2((size.x - tw) * 0.5, 54.0, tw, 62.0)
		draw_rect(box, Color(0.08, 0.06, 0.14, 0.82))
		draw_rect(box, Color(1.0, 0.85, 0.35, 0.9), false, 2.0)
		_text(box.position + Vector2(12.0, 20.0), tutorial_label, 13, Color(1.0, 0.85, 0.35))
		_text(box.position + Vector2(12.0, 46.0), tutorial_text, 16, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT, tw - 24.0)
	if Settings.show_fps:
		_text(Vector2(0.0, size.y - 8.0), "FPS %d" % Engine.get_frames_per_second(), 14, Color(0.7, 1.0, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 12.0)
	if map_name_time > 0.0:
		var a := clampf(map_name_time / 0.8, 0.0, 1.0)
		_text(Vector2(0.0, size.y * 0.32), map_name, 40, Color(1.0, 0.95, 0.8, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if hint_time > 0.0:
		var a2 := clampf(hint_time / 2.0, 0.0, 1.0)
		var hint := "Move: WASD   Attack: J / click   Roll: Space   Skills: U, I   Potion: Q   Talk: E   Menu: Tab"
		if Game.pad_active:
			hint = "Move: %s   Attack: %s   Roll: %s   Skills: %s, %s   Potion: %s   Talk: %s   Menu: %s" % [Game.glyph("move"), Game.glyph("attack"), Game.glyph("dodge"), Game.glyph("skill_1"), Game.glyph("skill_2"), Game.glyph("potion"), Game.glyph("interact"), Game.glyph("menu")]
		elif Game.use_touch:
			hint = "Left side: move.  Buttons: attack, roll, skills, potion, talk.  MENU for stats and cards."
		_text(Vector2(0.0, size.y - 24.0), hint, 15, Color(1.0, 1.0, 1.0, a2), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _draw_status(player) -> void:
	var sr := _status_rect()
	var x := sr.position.x
	var y := sr.position.y
	_panel(sr)
	_text(Vector2(x + 14.0, y + 26.0), "Lv %d  %s  ·  Job %d" % [Game.level, Game.job_name(), Game.job_level()], 18, Ui.ACCENT)
	_text(Vector2(x + 14.0, y + 26.0), "%d g" % Game.gold, 17, Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 292.0)
	var hp: float = player.hp
	var mhp: float = player.max_hp
	var sp: float = player.sp
	var msp: float = player.max_sp
	var st: float = player.stamina
	var mst: float = player.max_stamina
	_bar(Rect2(x + 14.0, y + 38.0, 292.0, 18.0), hp, mhp, Color(0.9, 0.3, 0.32), "HP %s / %s" % [CombatMath.fmt_short(hp), CombatMath.fmt_short(mhp)])
	_bar(Rect2(x + 14.0, y + 62.0, 292.0, 14.0), sp, msp, Color(0.35, 0.6, 1.0), "SP %d / %d" % [int(sp), int(msp)])
	_bar(Rect2(x + 14.0, y + 82.0, 292.0, 8.0), st, mst, Color(0.95, 0.85, 0.35), "")
	var need := float(Game.xp_to_next())
	var xp_label := "MAX LEVEL" if Game.level >= Game.MAX_LEVEL else "XP %s / %s" % [CombatMath.fmt_short(float(Game.xp)), CombatMath.fmt_short(need)]
	_bar(Rect2(x + 14.0, y + 98.0, 292.0, 12.0), float(Game.xp), need, Color(0.7, 0.5, 0.95), xp_label)
	var jneed := float(Game.job_xp_to_next())
	var jxp := float(Game.job_xp.get(Game.job, 0))
	var jlabel := "JOB MAX" if Game.job_level() >= Game.MAX_JOB_LEVEL else "Job %d / %d" % [int(jxp), int(jneed)]
	_bar(Rect2(x + 14.0, y + 116.0, 292.0, 12.0), jxp, jneed, Color(0.4, 0.8, 0.95), jlabel)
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
	_alpha = _fade
	_panel(qr)
	_text(Vector2(x + 12.0, 34.0), "Quest", 13, Ui.ACCENT)
	_text(Vector2(x + 12.0, 56.0), quest_text, 14, Ui.TEXT)
	_alpha = 1.0


func _draw_toasts() -> void:
	var y := 96.0
	if Game.boss_ref != null and is_instance_valid(Game.boss_ref):
		y = 120.0
	elif Game.field_boss_ref != null and is_instance_valid(Game.field_boss_ref) and Game.field_boss_ref.target != null:
		y = 120.0
	elif not Game.rivals.is_empty():
		y = 128.0
	for t in toasts:
		var a := clampf(float(t[2]) / 0.6, 0.0, 1.0)
		var c: Color = t[1]
		var txt := Lang.t(str(t[0]))
		if int(t[3]) > 1:
			txt += "  x%d" % int(t[3])
		_text(Vector2(0.0, y), txt, 18, Color(c.r, c.g, c.b, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		y += 26.0
