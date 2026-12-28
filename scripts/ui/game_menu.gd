class_name GameMenu
extends Control
## The pause menu: stats, skills, party, the Bag (gear, cards, items), the
## card album, settings and help.

signal resume_pressed
signal title_pressed
## Settings > "Move & resize buttons": main opens the touch layout editor.
signal edit_controls_pressed

var tab := "status"
var content: VBoxContainer
var tabs_row: VBoxContainer
var is_open := false
var _rebuild_queued := false

## Shown once, at the top of a tab the first time you open it.
const FEATURE_HELP := {
	"equip": "Your Bag holds your gear and potions. Tap a slot to see what you can wear there, and tap an item to equip it. Cards go into the weapon and armor card slots.",
	"cards": "Every monster you defeat leaves a fragment of its card. Collect 20 to craft the card here, then socket it in the Bag. Achievements are listed here too, and each one gives a title.",
	"party": "Up to two companions can travel with you. They pick their own tactics, and their HP and attack follow your stats. Send one back to town here to swap them for someone else.",
}


const TABS := [["status", "Status"], ["skills", "Skills"], ["party", "Party"], ["equip", "Bag"], ["cards", "Album"], ["settings", "Settings"], ["help", "Help"]]

var _dim: ColorRect
var _book: BookFrame
var _scroll: ScrollContainer
var _title: Label
var _leather: Panel
var _bottom: HBoxContainer
var _close: CloseSeal
var _tween: Tween
## Numbers count up when a tab opens, not on every refresh.
var _animate := false
var _last_stats := {}
## Settings is asking "Return to the title screen?".
var _ask_title := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.03, 0.02, 0.6)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_book = BookFrame.new()
	center.add_child(_book)
	# The page's dark leather inset, shown behind the Bag (its own dark tiles).
	_leather = Panel.new()
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.2, 0.13, 0.08)
	lsb.set_corner_radius_all(12)
	lsb.set_border_width_all(2)
	lsb.border_color = Color(0.6, 0.45, 0.22)
	_leather.add_theme_stylebox_override("panel", lsb)
	_leather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(_leather)
	tabs_row = VBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	_book.add_child(tabs_row)
	for t in TABS:
		var tb := RailTab.new()
		tb.tab_id = str(t[0])
		tb.caption = str(t[1])
		tb.set_meta("tab", str(t[0]))
		tb.pressed.connect(_set_tab.bind(str(t[0])))
		tabs_row.add_child(tb)
	_title = Ui.label("", 30, Ui.INK)
	_book.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_book.add_child(_scroll)
	content = Ui.vbox(10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(content)
	_bottom = Ui.hbox(10)
	_bottom.add_child(Ui.button("Save", _on_save, 110.0, 17))
	_bottom.add_child(Ui.button("Resume", _on_resume, 130.0, 17))
	_book.add_child(_bottom)
	_close = CloseSeal.new()
	_close.pressed.connect(_on_resume)
	_book.add_child(_close)
	Game.changed.connect(_on_changed)


## Sizes the book to the screen and lays out the rail, page and buttons.
func _layout() -> void:
	var vp := get_viewport_rect().size
	var w := minf(1180.0, vp.x - 36.0)
	var h := minf(660.0, vp.y - 20.0)
	_book.custom_minimum_size = Vector2(w, h)
	_book.size = Vector2(w, h)
	_book.page = Rect2(136.0, 16.0, w - 152.0, h - 32.0)
	var page := _book.page
	tabs_row.position = Vector2(16.0, 26.0)
	tabs_row.size = Vector2(112.0, h - 52.0)
	_title.position = page.position + Vector2(30.0, 12.0)
	_scroll.position = page.position + Vector2(24.0, 70.0)
	_scroll.size = Vector2(page.size.x - 48.0, page.size.y - 70.0 - 64.0)
	_leather.position = _scroll.position - Vector2(8.0, 8.0)
	_leather.size = _scroll.size + Vector2(16.0, 16.0)
	_bottom.reset_size()
	_bottom.position = Vector2(page.end.x - 24.0 - _bottom.get_combined_minimum_size().x, page.end.y - 56.0)
	_close.position = Vector2(w - 40.0, -10.0)
	_book.pivot_offset = _book.size * 0.5
	_book.queue_redraw()


func open() -> void:
	is_open = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not Game.feature_open(tab):
		tab = "status"
	_layout()
	_animate = true
	_last_stats = {}
	_ask_title = false
	rebuild()
	_scroll.scroll_vertical = 0
	# The book pops open.
	if _tween != null:
		_tween.kill()
	_dim.modulate.a = 0.0
	_book.modulate.a = 0.0
	_book.scale = Vector2(0.92, 0.92)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_dim, "modulate:a", 1.0, 0.15)
	_tween.tween_property(_book, "modulate:a", 1.0, 0.14)
	_tween.tween_property(_book, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var first := tabs_row.get_child(0) as Button
	if first != null:
		first.grab_focus.call_deferred()


func close() -> void:
	is_open = false
	# Let taps through at once; the book fades out.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_dim, "modulate:a", 0.0, 0.1)
	_tween.tween_property(_book, "modulate:a", 0.0, 0.1)
	_tween.tween_property(_book, "scale", Vector2(0.96, 0.96), 0.1)
	_tween.chain().tween_callback(_hide_if_closed)


func _hide_if_closed() -> void:
	if not is_open:
		visible = false


func _on_title() -> void:
	_ask_title = false
	title_pressed.emit()


func _ask_title_first() -> void:
	_ask_title = true
	rebuild()


func _cancel_title() -> void:
	_ask_title = false
	rebuild()


func _on_resume() -> void:
	resume_pressed.emit()


func _toggle_auto_update() -> void:
	Settings.auto_update = not Settings.auto_update
	Settings.save_settings()
	rebuild()


func _set_tab(t: String) -> void:
	var changed := t != tab
	tab = t
	if changed:
		_animate = true
		_ask_title = false
	rebuild()
	if changed:
		# Every page opens at the top.
		_scroll.scroll_vertical = 0
		# The new page slides in.
		var base := _book.page.position + Vector2(24.0, 70.0)
		_scroll.position = base + Vector2(26.0, 0.0)
		_scroll.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_scroll, "position", base, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_scroll, "modulate:a", 1.0, 0.15)
		for b in tabs_row.get_children():
			if str(b.get_meta("tab", "")) == t:
				Ui.squash(b as Control, false)


## LB / RB on a controller: the tab to the left or right (skipping locked ones).
func cycle_tab(dir: int) -> void:
	var shown: Array = []
	for b in tabs_row.get_children():
		if (b as Control).visible:
			shown.append(b)
	if shown.is_empty():
		return
	var at := 0
	for i in shown.size():
		if str((shown[i] as Node).get_meta("tab", "")) == tab:
			at = i
	var next: Button = shown[posmod(at + dir, shown.size())]
	_set_tab(str(next.get_meta("tab", "")))
	next.grab_focus.call_deferred()


## B on a controller inside the menu: close an open item card first.
## Returns false when there's nothing to back out of (the menu then closes).
func back() -> bool:
	for c in content.get_children():
		if c is GearScreen and (c as GearScreen).back():
			return true
	return false


func _on_save() -> void:
	Game.save_game()
	Game.toast.emit("Game saved.", Ui.GOOD)


func _on_changed() -> void:
	if is_open and not _rebuild_queued:
		_rebuild_queued = true
		rebuild.call_deferred()


## Locked tabs are hidden; newly unlocked ones get a red dot until opened.
func _refresh_tabs() -> void:
	for b in tabs_row.get_children():
		var rt := b as RailTab
		var id := rt.tab_id
		rt.visible = Game.feature_open(id)
		rt.is_new = Game.feature_new(id) and id != tab
		rt.selected = id == tab
		rt.queue_redraw()


func rebuild() -> void:
	_rebuild_queued = false
	Ui.clear(content)
	var fresh := Game.feature_new(tab)
	Game.feature_seen(tab)
	_refresh_tabs()
	for t in TABS:
		if str(t[0]) == tab or (tab == "items" and str(t[0]) == "equip"):
			_title.text = str(t[1])
	_leather.visible = tab == "equip" or tab == "items"
	if fresh:
		var note := PanelContainer.new()
		note.add_theme_stylebox_override("panel", Ui.card_style(true))
		note.add_child(Ui.label("New: " + str(FEATURE_HELP.get(tab, "")), 15, Color(1.0, 0.85, 0.4), true))
		# Ink even on the Bag's leather page (the note itself is parchment).
		Ui.ink_all(note)
		note.set_meta("keep_colors", true)
		content.add_child(note)
	match tab:
		"status":
			_build_status()
		"skills":
			_build_skills()
		"party":
			_build_party()
		"settings":
			_build_settings()
		"equip", "items":
			content.add_child(GearScreen.new())
		"cards":
			_build_cards()
		_:
			_build_help()
	# Written in ink on the parchment (the Bag keeps its own look on leather).
	if not _leather.visible:
		Ui.ink_all(content)
	_animate = false


func _row() -> HBoxContainer:
	var h := Ui.hbox(12)
	content.add_child(h)
	return h


func _fixed(text: String, width: float, font_size: int = 17, color: Color = Ui.TEXT) -> Label:
	var l := Ui.label(text, font_size, color)
	l.custom_minimum_size = Vector2(width, 0.0)
	return l


# ---------------------------------------------------------------- status

func _build_status() -> void:
	var ji: Dictionary = Data.job(Game.job)
	var main_key := str(ji["atk_stat"])
	# Who you are: a level badge, your job, and the bar to the next level.
	var head := Ui.hbox(18)
	content.add_child(head)
	var badge := LevelBadge.new()
	badge.level = Game.level
	head.add_child(badge)
	if _animate:
		badge.count_from(maxi(1, Game.level - 10))
	var who := Ui.vbox(4)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	who.add_child(Ui.label("%s, Job Lv %d" % [Game.job_name(), Game.job_level()], 24, Ui.TEXT))
	who.add_child(Ui.label(str(ji["role"]), 15, Ui.MUTED))
	var bar := PageBar.new()
	bar.custom_minimum_size = Vector2(0.0, 22.0)
	if Game.level >= Game.MAX_LEVEL:
		bar.frac = 1.0
		bar.text = "Level %d / %d" % [Game.level, Game.MAX_LEVEL]
	else:
		bar.frac = float(Game.xp) / maxf(1.0, float(Game.xp_to_next()))
		bar.text = "XP %s / %s" % [CombatMath.fmt_full(float(Game.xp)), CombatMath.fmt_full(float(Game.xp_to_next()))]
	who.add_child(bar)
	if _animate:
		bar.grow()
	var pts := Ui.vbox(0)
	pts.alignment = BoxContainer.ALIGNMENT_CENTER
	pts.custom_minimum_size = Vector2(150.0, 0.0)
	var pts_cap := Ui.label("Stat points", 14, Ui.MUTED)
	pts_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pts.add_child(pts_cap)
	var pts_num := Ui.label(str(Game.stat_points), 34, Ui.ACCENT if Game.stat_points > 0 else Ui.MUTED)
	pts_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pts.add_child(pts_num)
	head.add_child(pts)
	content.add_child(Ui.label("Your main stat is %s: it adds the most Attack, and it gets stronger the higher it goes. Green = what the next +10 does." % str(Game.STAT_NAMES[main_key]), 14, Ui.MUTED, true))
	# One card per stat.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)
	for k in Game.STAT_KEYS:
		grid.add_child(_stat_card(str(k), str(k) == main_key))
	# What your stats add up to.
	var d := Game.derived()
	var chips := GridContainer.new()
	chips.columns = 5
	chips.add_theme_constant_override("h_separation", 10)
	chips.add_theme_constant_override("v_separation", 10)
	content.add_child(chips)
	for c in [
		["Max HP", float(d["max_hp"])], ["Max SP", float(d["max_sp"])], ["Attack", float(d["atk"])],
		["Defense", float(d["def"])], ["Crit", roundf(float(d["crit"]) * 100.0)],
		["Crit damage", roundf(float(d["crit_dmg"]) * 100.0)], ["Attack speed", roundf(float(d["aspd"]) * 100.0)],
		["Skill power", roundf(float(d["skill_power"]) * 100.0)],
	]:
		chips.add_child(_chip(str(c[0]), float(c[1])))
	var el := PanelContainer.new()
	el.add_theme_stylebox_override("panel", Ui.card_style())
	var elv := Ui.vbox(0)
	el.add_child(elv)
	elv.add_child(Ui.label("Element", 13, Ui.MUTED))
	elv.add_child(Ui.label(str(d["element"]).capitalize(), 19, Ui.TEXT))
	chips.add_child(el)
	# The small print.
	var names: Array = []
	for sid in Game.loadout():
		if str(sid) != "" and Data.SKILLS.has(str(sid)):
			names.append(str(Data.SKILLS[str(sid)]["name"]))
	content.add_child(Ui.label("Equipped skills: %s.  Skill points to spend: %d (Skills tab)." % [", ".join(names) if not names.is_empty() else "none", Game.skill_points_free()], 14, Ui.MUTED, true))
	content.add_child(Ui.label("Change job any time at the Job Guild in Tansybrook.", 14, Ui.MUTED))
	content.add_child(Ui.label("Respec any time for free at the Statue of Beginnings in town.", 14, Ui.MUTED))
	content.add_child(Ui.label("Monsters defeated: %d     Play time: %d min" % [Game.kills, int(Game.play_time / 60.0)], 14, Ui.MUTED))
	if Game.rebirths > 0:
		content.add_child(Ui.label("Life %d. Every past life makes your stats a little stronger. Deepest floor in any life: %d." % [Game.rebirths + 1, Game.record_floor], 15, Ui.MUTED, true))


## A stat's card: a coloured badge, its value, what it does, what the next
## +10 does, and the +1 / +10 / +100 buttons.
func _stat_card(key: String, main: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.card_style(main))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := Ui.hbox(10)
	card.add_child(h)
	var badge := StatBadge.new()
	badge.key = key
	badge.main = main
	h.add_child(badge)
	var mid := Ui.vbox(1)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	var value := int(Game.stats.get(key, 1))
	var top := Ui.hbox(8)
	mid.add_child(top)
	var num := Ui.label(str(value), 24, Ui.TEXT)
	top.add_child(num)
	if main:
		top.add_child(Ui.label("Main stat", 13, Ui.ACCENT))
	var help := Ui.label(str(Game.STAT_HELP[key]), 13, Ui.MUTED, true)
	help.custom_minimum_size = Vector2(250.0, 0.0)
	mid.add_child(help)
	var preview := Ui.label("+10: " + Game.stat_preview(key, 10), 13, Color(0.6, 1.0, 0.6), true)
	preview.custom_minimum_size = Vector2(250.0, 0.0)
	mid.add_child(preview)
	var btns := Ui.vbox(4)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(btns)
	var full := Game.stat_points <= 0 or value >= Game.MAX_STAT
	for amt in [1, 10, 100]:
		var b := Ui.button("+%d" % int(amt), Game.raise_stat.bind(key, int(amt)), 62.0, 14)
		b.custom_minimum_size.y = 30.0
		b.disabled = full
		btns.add_child(b)
	# A stat you just raised pops.
	if _last_stats.has(key) and int(_last_stats[key]) != value:
		(func() -> void: Ui.pop(num)).call_deferred()
	_last_stats[key] = value
	return card


## One of the derived numbers (Max HP, Attack...), counting up as the tab opens.
func _chip(caption: String, value: float) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Ui.card_style())
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Ui.vbox(0)
	chip.add_child(v)
	v.add_child(Ui.label(caption, 13, Ui.MUTED))
	var num := Ui.label(CombatMath.fmt_full(value), 19, Ui.TEXT)
	v.add_child(num)
	if _animate and value > 0.0:
		num.text = "0"
		num.tree_entered.connect(func() -> void: _count_up(num, value), CONNECT_ONE_SHOT)
	return chip


func _count_up(l: Label, value: float) -> void:
	var tw := l.create_tween()
	tw.tween_method(func(x: float) -> void: l.text = CombatMath.fmt_full(roundf(x)), 0.0, value, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- skills

func _build_skills() -> void:
	var ji: Dictionary = Data.job(Game.job)
	var free := Game.skill_points_free()
	content.add_child(Ui.label("%s skills  ·  Job Lv %d / %d  ·  %d skill point%s to spend" % [Game.job_name(), Game.job_level(), Game.MAX_JOB_LEVEL, free, "" if free == 1 else "s"], 19, Ui.ACCENT if free > 0 else Ui.TEXT))
	content.add_child(Ui.label("Every job level gives 1 skill point. Learn a skill or raise its rank (max %d). Put 2 active skills in your slots (U and I). Passives work on their own while you're this job. Reach Job Lv %d to master a job: its learned actives can then be equipped by your other jobs. Resetting is free. At rank %d an active skill can be remodeled into one of two other versions (in town: the first pick is free, changing later costs a little gold)." % [Game.MAX_SKILL_RANK, Game.MAX_JOB_LEVEL, Game.MAX_SKILL_RANK], 14, Ui.MUTED, true))
	var lo: Array = Game.loadout()
	var slot_names: Array = []
	for i in 2:
		var sid := str(lo[i])
		slot_names.append("%s: %s" % [["U", "I"][i], str(Data.SKILLS[sid]["name"]) if Data.SKILLS.has(sid) else "(empty)"])
	content.add_child(Ui.label("Slots   " + "     ".join(slot_names), 17, Color(0.6, 0.9, 1.0)))
	content.add_child(Ui.label("Active skills", 16, Ui.ACCENT))
	for sid in ji["skills"]:
		_skill_row(str(sid), true)
		_remodel_row(str(sid))
	content.add_child(Ui.label("Passive skills", 16, Ui.ACCENT))
	for sid in ji["passives"]:
		_skill_row(str(sid), false)
	var borrowed := false
	for j in Data.JOB_ORDER:
		var jid := str(j)
		if jid == Game.job or not Game.job_mastered(jid):
			continue
		for sid in Data.job(jid)["skills"]:
			if Game.skill_rank(str(sid)) > 0:
				if not borrowed:
					content.add_child(Ui.label("Skills from your mastered jobs", 16, Ui.ACCENT))
					borrowed = true
				_skill_row(str(sid), true, true)
	var h := _row()
	h.add_child(Ui.button("Reset %s skills (free)" % Game.job_name(), Game.reset_skills.bind(Game.job), 300.0, 15))


func _skill_row(sid: String, active: bool, borrowed: bool = false) -> void:
	var sk: Dictionary = Data.SKILLS[sid]
	var rank := Game.skill_rank(sid)
	var h := _row()
	var title := "%s  %s" % [str(sk["name"]), "(not learned)" if rank == 0 else "Rank %d/%d" % [rank, Game.MAX_SKILL_RANK]]
	if borrowed:
		title += "  · %s" % Game.job_name(str(sk["job"]))
	h.add_child(_fixed(title, 200.0, 16, Ui.TEXT if rank > 0 else Ui.MUTED))
	var info := Ui.vbox(0)
	info.custom_minimum_size = Vector2(310.0, 0.0)
	var desc := str(sk["desc"])
	if active:
		desc += "  (%d SP, %.1f s)" % [int(sk["sp"]), float(sk["cd"])]
	var d1 := Ui.label(desc, 13, Ui.TEXT, true)
	d1.custom_minimum_size = Vector2(310.0, 0.0)
	info.add_child(d1)
	if sk.has("ranks"):
		var d2 := Ui.label(str(sk["ranks"]), 13, Color(0.6, 1.0, 0.6), true)
		d2.custom_minimum_size = Vector2(310.0, 0.0)
		info.add_child(d2)
	h.add_child(info)
	if not borrowed:
		var label := "Learn" if rank == 0 else ("Max" if rank >= Game.MAX_SKILL_RANK else "Rank up")
		var b := Ui.button(label, Game.learn_skill.bind(sid), 90.0, 14)
		b.disabled = not Game.can_learn(sid)
		h.add_child(b)
	if active:
		var lo: Array = Game.loadout()
		for i in 2:
			var key := "U" if i == 0 else "I"
			var eb := Ui.button("In %s" % key if str(lo[i]) == sid else "Put in %s" % key, Game.equip_skill.bind(i, sid), 82.0, 14)
			eb.disabled = str(lo[i]) == sid or not Game.skill_unlocked(sid)
			h.add_child(eb)


## Base / A / B buttons under an active skill, with what each version does.
func _remodel_row(sid: String) -> void:
	if not Data.REMODELS.has(sid):
		return
	var rm: Dictionary = Data.REMODELS[sid]
	var rank := Game.skill_rank(sid)
	if rank < Game.MAX_SKILL_RANK:
		var hint := Ui.label("    Remodels at rank %d: %s or %s." % [Game.MAX_SKILL_RANK, str(rm["a"]["name"]), str(rm["b"]["name"])], 13, Ui.MUTED, true)
		content.add_child(hint)
		return
	var current := str(Game.remodels.get(sid, ""))
	var cost := Game.remodel_cost(sid)
	var h := _row()
	var price := "first pick free" if cost == 0 else "change: %d gold" % cost
	if Game.current_map != "town":
		price += " · in town only"
	h.add_child(_fixed("    Remodel (%s)" % price, 270.0, 14, Color(0.6, 0.9, 1.0)))
	for form in ["", "a", "b"]:
		var label := str(Data.SKILLS[sid]["name"]) if form == "" else str(rm[form]["name"])
		if form == current:
			label = "[ " + label + " ]"
		var b := Ui.button(label, _pick_remodel.bind(sid, form), 150.0, 14)
		b.disabled = form == current or Game.remodel_block(sid, form) != ""
		h.add_child(b)
	for form in ["a", "b"]:
		var d := Ui.label("    %s: %s" % [str(rm[form]["name"]), str(rm[form]["desc"])], 13, Ui.TEXT if form == current else Ui.MUTED, true)
		content.add_child(d)


func _pick_remodel(sid: String, form: String) -> void:
	Game.set_remodel(sid, form)


# ---------------------------------------------------------------- party

func _build_party() -> void:
	content.add_child(Ui.label("Party  %d / %d" % [Game.party.size(), Game.MAX_PARTY], 19, Ui.ACCENT))
	content.add_child(Ui.label("Recruit companions by talking to them in Tansybrook. Up to %d travel with you; their HP and attack follow your own stats. In a boss fight, one who falls stays down until the fight ends." % Game.MAX_PARTY, 14, Ui.MUTED, true))
	content.add_child(Ui.label("They choose their own tactics: Brann goes after whatever is hurting the weakest of you and taunts it away; Sena stays behind you, out of reach, and heals; Kit hunts healers and casters, finishes off the weak, and shoots to stop an enemy's heal. Anyone badly hurt falls back behind you. You can see what each one is doing under their HP bar.", 13, Ui.MUTED, true))
	for cid in Data.COMPANION_ORDER:
		var ci: Dictionary = Data.COMPANIONS[cid]
		var h := _row()
		var in_party := Game.party.has(cid)
		h.add_child(_fixed("%s  (%s)" % [str(ci["name"]), str(ci["title"])], 240.0, 16, Ui.TEXT if in_party else Ui.MUTED))
		var d := Ui.label(str(ci["desc"]), 13, Ui.TEXT, true)
		d.custom_minimum_size = Vector2(380.0, 0.0)
		h.add_child(d)
		if in_party:
			h.add_child(Ui.button("Send back to town", _dismiss.bind(str(cid)), 170.0, 14))
		else:
			h.add_child(_fixed("In town", 170.0, 14, Ui.MUTED))


func _dismiss(cid: String) -> void:
	if Game.main != null:
		Game.main.dismiss(cid)


# ---------------------------------------------------------------- cards

func _build_cards() -> void:
	# ---- titles and achievements first
	var done := 0
	var list := Game.achievement_list()
	for a in list:
		if Game.has_achievement(str(a["id"])):
			done += 1
	content.add_child(Ui.label("Achievements  %d / %d" % [done, list.size()], 19, Ui.ACCENT))
	var tr := _row()
	tr.add_child(_fixed("Title: %s" % (Game.title if Game.title != "" else "none"), 300.0, 16, Color(1.0, 0.85, 0.4)))
	var titles := Game.unlocked_titles()
	var tb := Ui.button("Change title", _next_title, 170.0, 15)
	tb.disabled = titles.is_empty()
	tr.add_child(tb)
	tr.add_child(Ui.button("Hide title", _clear_title, 140.0, 15))
	for a in list:
		var got := Game.has_achievement(str(a["id"]))
		var h := _row()
		h.add_child(_fixed(("Done   " if got else "         ") + str(a["name"]), 230.0, 15, Ui.TEXT if got else Ui.MUTED))
		h.add_child(_fixed(str(a["desc"]), 400.0, 13, Ui.TEXT if got else Ui.MUTED))
		h.add_child(_fixed("Title: " + str(a["title"]), 170.0, 13, Color(1.0, 0.85, 0.4) if got else Ui.MUTED))
	# ---- the hooded figure's torn pages (once you've been marked on floor 50)
	if Game.rebirth_active or Game.pages_found > 0:
		content.add_child(Ui.label(" ", 6))
		content.add_child(Ui.label("Torn pages  %d / %d" % [Game.pages_found, Story.PAGES.size()], 19, Ui.ACCENT))
		var pr := _row()
		for i in Story.PAGES.size():
			if i < Game.pages_found:
				pr.add_child(Ui.button("Page %d" % (i + 1), _read_page.bind(i + 1), 84.0, 14))
			else:
				pr.add_child(_fixed("???", 84.0, 14, Ui.MUTED))
			if i == 4:
				pr = _row()
	# ---- pets
	content.add_child(Ui.label(" ", 6))
	content.add_child(Ui.label("Pets  %d / %d" % [Game.pets.size(), Pets.PETS.size()], 19, Ui.ACCENT))
	if Game.pets.is_empty():
		content.add_child(Ui.label("Weaken a monster below a third of its HP, then use a Pet Treat near it (Bag) to try to tame it. Pim sells treats.", 14, Ui.MUTED, true))
	for kind in Game.pets:
		var prow := _row()
		var out := str(kind) == Game.pet
		prow.add_child(_fixed(str(Data.monster(str(kind)).get("name", kind)), 150.0, 15, Ui.ACCENT if out else Ui.TEXT))
		prow.add_child(_fixed(Pets.describe(str(kind)), 330.0, 13, Ui.MUTED))
		if out:
			var fb := Ui.button("Feed (%d treats)" % Game.item_count("pet_treat"), _feed_pet, 150.0, 13)
			fb.disabled = Game.item_count("pet_treat") <= 0
			prow.add_child(fb)
			prow.add_child(Ui.button("Send home", _set_pet.bind(""), 110.0, 13))
		else:
			prow.add_child(Ui.button("Take along", _set_pet.bind(str(kind)), 110.0, 13))
	# ---- card album
	content.add_child(Ui.label(" ", 6))
	content.add_child(Ui.label("Card album  %d / %d found" % [Game.cards_found.size(), Data.CARDS.size()], 19, Ui.ACCENT))
	content.add_child(Ui.label("Album sets: find every card of a set for a bonus that lasts through every rebirth.", 14, Ui.MUTED, true))
	for st in AlbumSets.SETS:
		var srow := _row()
		var done_set := AlbumSets.complete(st)
		srow.add_child(_fixed(str(st["name"]), 170.0, 15, Color(0.85, 0.7, 1.0) if done_set else Ui.TEXT))
		srow.add_child(_fixed("%d / %d" % [AlbumSets.found(st), (st["cards"] as Array).size()], 60.0, 14, Ui.MUTED))
		srow.add_child(_fixed(("%s  ·  complete" % Lang.t(str(st["text"]))) if done_set else str(st["text"]), 200.0, 14, Color(0.85, 0.7, 1.0) if done_set else Ui.MUTED))
	content.add_child(Ui.label("Every monster you defeat gives 1 fragment of its card. %d fragments craft the card. Cards can also drop on their own." % Game.FRAGMENTS_PER_CARD, 15, Ui.MUTED, true))
	for cid in Data.CARDS.keys():
		var card_id := str(cid)
		var info: Dictionary = Data.CARDS[cid]
		var mid := str(info["monster"])
		var frags := int(Game.fragments.get(mid, 0))
		var owned := int(Game.cards.get(card_id, 0))
		var h := _row()
		var vb := Ui.vbox(2)
		vb.custom_minimum_size = Vector2(560.0, 0.0)
		var found := Game.cards_found.has(card_id)
		vb.add_child(Ui.label("%s  (%s)%s" % [str(info["name"]), str(info["slot"]), "" if found else "   not found yet"], 18, Color(0.88, 0.76, 1.0) if found else Ui.MUTED))
		vb.add_child(Ui.label(str(info["desc"]), 14, Ui.TEXT, true))
		vb.add_child(Ui.label("Fragments %d / %d     In bag: %d" % [frags, Game.FRAGMENTS_PER_CARD, owned], 14, Ui.MUTED))
		h.add_child(vb)
		var b := Ui.button("Craft", Game.craft_card.bind(mid), 110.0)
		b.disabled = not Game.can_craft(mid)
		h.add_child(b)


func _next_title() -> void:
	var titles := Game.unlocked_titles()
	if titles.is_empty():
		return
	var i := titles.find(Game.title)
	Game.title = str(titles[(i + 1) % titles.size()])
	Game.changed.emit()


func _clear_title() -> void:
	Game.title = ""
	Game.changed.emit()


# ---------------------------------------------------------------- help

func _build_help() -> void:
	var lines := [
		["Keyboard", "Move WASD or arrows · Attack J or left click · Roll Space · Skill 1 U or right click · Skill 2 I · Potion Q · Talk E · Menu Tab"],
		["Controller", "Move: left stick or D-pad · Attack X · Roll A · Skill 1 Y · Skill 2 RB · Potion LB · Talk B · Menu Start (PlayStation: Square, Cross, Triangle, R1, L1, Circle, Options)"],
		["Controller menus", "D-pad or left stick: move between buttons · A: choose · B: back (or close the menu) · LB / RB: switch tabs. If the controller disconnects, the game pauses."],
		["Touch", "Drag on the left half to move. Buttons on the right for attack, roll, skills, potion and talk."],
		["Jobs", "Swordsman, Mage, Archer, Acolyte and Thief. Each job levels up on its own and earns a skill point every job level (Skills tab). Base level and stats are shared."],
		["Dodging", "Red circles and lines show where an attack will land. Roll through them: rolling makes you briefly immune."],
		["Elements", "Fire beats Earth, Earth beats Wind, Wind beats Water, Water beats Fire. A Fire Mochi Card makes your sword Fire."],
		["Refining", "Gaspar the Smith refines gear with Bright Ore. A failed refine never breaks gear and makes the next try more likely."],
		["Fair play", "This game will never sell power. Everything that helps you win is earned by playing."],
	]
	for l in lines:
		var h := _row()
		h.add_child(_fixed(str(l[0]), 110.0, 16, Ui.ACCENT))
		var body := Ui.label(str(l[1]), 15, Ui.TEXT, true)
		body.custom_minimum_size = Vector2(690.0, 0.0)
		h.add_child(body)


# ---------------------------------------------------------------- settings

func _build_settings() -> void:
	content.add_child(Ui.label("Sound", 17, Ui.ACCENT))
	_slider_row("Music volume", Settings.music_volume, 0.0, 1.0, _on_music_volume, Ui.button("Music: %s" % ("On" if Settings.music_on else "Off"), _toggle_music, 140.0, 15))
	_slider_row("Sound volume", Settings.sfx_volume, 0.0, 1.0, _on_sfx_volume, Ui.button("Sounds: %s" % ("On" if Settings.sounds_on else "Off"), _toggle_sounds, 140.0, 15))
	content.add_child(Ui.label("Touch controls (phones and tablets)", 17, Ui.ACCENT))
	_slider_row("Button size", Settings.touch_scale, 0.7, 1.5, _on_touch_scale, null)
	_slider_row("Button opacity", Settings.touch_opacity, 0.4, 2.0, _on_touch_opacity, null)
	var t := _row()
	t.add_child(_fixed("", 170.0, 15))
	t.add_child(Ui.button("Touch buttons: %s" % ("On" if Game.use_touch else "Off"), _toggle_touch, 210.0, 15))
	t.add_child(Ui.button("Vibration: %s" % ("On" if Settings.vibration else "Off"), _toggle_vibration, 170.0, 15))
	var t2 := _row()
	t2.add_child(_fixed("", 170.0, 15))
	t2.add_child(Ui.button("Left-handed: %s" % ("On" if Settings.touch_left else "Off"), _toggle_left, 210.0, 15))
	t2.add_child(Ui.button("Move & resize buttons", _edit_controls, 250.0, 15))
	content.add_child(Ui.label("Accessibility", 17, Ui.ACCENT))
	var ac := _row()
	ac.add_child(_fixed("", 170.0, 15))
	ac.add_child(Ui.button("Screen shake: %s" % ("On" if Settings.screen_shake else "Off"), _toggle_shake, 210.0, 15))
	ac.add_child(Ui.button("Text size: %s" % Lang.t(str(Settings.TEXT_NAMES[Settings.text_size])), _next_text_size, 210.0, 15))
	var cb := _row()
	cb.add_child(_fixed("", 170.0, 15))
	cb.add_child(Ui.button("Colour-blind warnings: %s" % ("On" if Settings.cb_warnings else "Off"), _toggle_cb, 300.0, 15))
	var cbl := Ui.label("Danger zones turn amber with dark stripes, so they don't rely on red.", 13, Ui.MUTED, true)
	cbl.custom_minimum_size = Vector2(260.0, 0.0)
	cbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cb.add_child(cbl)
	content.add_child(Ui.label("Look", 17, Ui.ACCENT))
	var lk := _row()
	lk.add_child(_fixed("", 170.0, 15))
	lk.add_child(Ui.button("Hero style: %s" % str(HERO_STYLES.get(Settings.hero_style, "Classic")), _toggle_hero_style, 300.0, 15))
	content.add_child(Ui.label("Game", 17, Ui.ACCENT))
	var g := _row()
	g.add_child(_fixed("", 170.0, 15))
	g.add_child(Ui.button("Tutorial hints: %s" % ("On" if Settings.hints else "Off"), _toggle_hints, 210.0, 15))
	g.add_child(Ui.button("Replay tutorial", _replay_tutorial, 170.0, 15))
	g.add_child(Ui.button("FPS: %s" % ("On" if Settings.show_fps else "Off"), _toggle_fps, 120.0, 15))
	var fr := _row()
	fr.add_child(_fixed("", 170.0, 15))
	fr.add_child(Ui.button("Frame rate: %s" % (str(Settings.frame_rate) if Settings.frame_rate > 0 else Lang.t("Max")), _next_frame_rate, 210.0, 15))
	var frl := Ui.label("Lower keeps phones cooler and saves battery.", 13, Ui.MUTED, true)
	frl.custom_minimum_size = Vector2(300.0, 0.0)
	frl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fr.add_child(frl)
	if Updater.can_self_update() and not OS.has_feature("android"):
		var au := _row()
		au.add_child(_fixed("", 170.0, 15))
		au.add_child(Ui.button("Auto-update: %s" % ("On" if Settings.auto_update else "Off"), _toggle_auto_update, 210.0, 15))
		var aul := Ui.label("New versions download by themselves and install when you restart.", 13, Ui.MUTED, true)
		aul.custom_minimum_size = Vector2(300.0, 0.0)
		aul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		au.add_child(aul)
	var lg := _row()
	lg.add_child(_fixed("", 170.0, 15))
	lg.add_child(Ui.button("Language: %s" % str(Lang.NAMES[Lang.code]), _next_language, 300.0, 15))
	_title_row()
	content.add_child(Ui.label("Feedback", 17, Ui.ACCENT))
	var f := _row()
	var fl := Ui.label("Found a bug or have an idea? This opens a form in your browser with your build number filled in.", 14, Ui.MUTED, true)
	fl.custom_minimum_size = Vector2(420.0, 0.0)
	f.add_child(fl)
	f.add_child(Ui.button("Send feedback", _send_feedback, 200.0, 16))
	var el := _row()
	var n := ErrorLog.entries.size()
	var ell := Ui.label("Errors the game noticed (and kept going): %d" % n if n > 0 else "No errors noticed so far.", 14, Ui.MUTED, true)
	ell.custom_minimum_size = Vector2(420.0, 0.0)
	el.add_child(ell)
	el.add_child(Ui.button("Error log", _show_errors, 200.0, 16))
	if OS.has_feature("android"):
		var c := _row()
		var cl := Ui.label("Did the game close by itself? Android keeps a record of why; this shows it and can send it to the developer.", 14, Ui.MUTED, true)
		cl.custom_minimum_size = Vector2(420.0, 0.0)
		c.add_child(cl)
		c.add_child(Ui.button("Why did it close?", _show_closes, 200.0, 16))
	content.add_child(Ui.label("Build %d" % Updater.read_local_build() if Updater.read_local_build() > 0 else "Build: made on this PC", 13, Ui.MUTED))


## "Return to title", which asks first (it used to sit next to Resume and
## was easy to tap by accident).
func _title_row() -> void:
	var r := _row()
	r.add_child(_fixed("", 170.0, 15))
	if not _ask_title:
		r.add_child(Ui.button("Return to title", _ask_title_first, 210.0, 15))
		var note := Ui.label("Your game is saved first.", 13, Ui.MUTED, true)
		note.custom_minimum_size = Vector2(300.0, 0.0)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.add_child(note)
		return
	var q := Ui.label("Return to the title screen?", 16, Ui.TEXT, true)
	q.custom_minimum_size = Vector2(210.0, 0.0)
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(q)
	r.add_child(Ui.button("Yes", _on_title, 100.0, 15))
	var no := Ui.button("No", _cancel_title, 100.0, 15)
	r.add_child(no)
	no.grab_focus.call_deferred()


func _toggle_left() -> void:
	Settings.touch_left = not Settings.touch_left
	Settings.save_settings()
	rebuild()


func _edit_controls() -> void:
	edit_controls_pressed.emit()


func _toggle_shake() -> void:
	Settings.screen_shake = not Settings.screen_shake
	if not Settings.screen_shake:
		Fx.shake_strength = 0.0
	Settings.save_settings()
	rebuild()


## The hero looks to try (Settings.hero_style); "sprites" only changes jobs
## that have a sprite sheet (the Swordsman, for now).
const HERO_STYLES := {"classic": "Classic", "floating": "Floating hands", "sprites": "Sprites (test)"}


func _toggle_hero_style() -> void:
	var keys := HERO_STYLES.keys()
	var i := keys.find(Settings.hero_style)
	Settings.hero_style = str(keys[(i + 1) % keys.size()])
	Settings.save_settings()
	# Objects draw once: redraw what's on the map in the new look.
	if Game.main != null and Game.main.map != null:
		for c in Game.main.map.entities.get_children():
			if c is CanvasItem:
				(c as CanvasItem).queue_redraw()
		Game.main.map.ground.refresh_look()
	rebuild()


func _toggle_cb() -> void:
	Settings.cb_warnings = not Settings.cb_warnings
	Settings.save_settings()
	rebuild()


func _next_text_size() -> void:
	Settings.text_size = (Settings.text_size + 1) % Settings.TEXT_SCALES.size()
	Settings.save_settings()
	# Text made once (the page title and the bottom buttons) grows too.
	_title.add_theme_font_size_override("font_size", Settings.text_px(30))
	for b in _bottom.get_children():
		if b is Button:
			(b as Button).add_theme_font_size_override("font_size", Settings.text_px(17))
	rebuild()


func _slider_row(label: String, value: float, lo: float, hi: float, cb: Callable, extra: Button) -> void:
	var h := _row()
	h.add_child(_fixed(label, 170.0, 16))
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = value
	sl.custom_minimum_size = Vector2(300.0, 28.0)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := _fixed("%d%%" % int(roundf(value * 100.0)), 70.0, 15, Ui.MUTED)
	sl.value_changed.connect(_on_slider.bind(cb, pct))
	h.add_child(sl)
	h.add_child(pct)
	if extra != null:
		h.add_child(extra)


func _on_slider(v: float, cb: Callable, pct: Control) -> void:
	cb.call(v)
	var l := pct as Label
	if l == null and pct.get_child_count() > 0:
		l = pct.get_child(0) as Label
	if l != null:
		l.text = "%d%%" % int(roundf(v * 100.0))
	Settings.save_settings()


func _on_music_volume(v: float) -> void:
	Settings.music_volume = v
	Sfx.apply_volumes()


func _on_sfx_volume(v: float) -> void:
	Settings.sfx_volume = v
	Sfx.play("click")


func _on_touch_scale(v: float) -> void:
	Settings.touch_scale = v


func _on_touch_opacity(v: float) -> void:
	Settings.touch_opacity = v


func _toggle_music() -> void:
	Sfx.set_music_on(not Settings.music_on)
	rebuild()


func _toggle_sounds() -> void:
	Sfx.set_sounds_on(not Settings.sounds_on)
	rebuild()


func _toggle_touch() -> void:
	Game.use_touch = not Game.use_touch
	rebuild()


func _toggle_vibration() -> void:
	Settings.vibration = not Settings.vibration
	Settings.save_settings()
	Settings.buzz(80)
	rebuild()


func _toggle_hints() -> void:
	Settings.hints = not Settings.hints
	Settings.save_settings()
	rebuild()


func _replay_tutorial() -> void:
	Game.tutorial_step = 0
	Settings.hints = true
	Settings.save_settings()
	Game.toast.emit("Tutorial restarted. Close the menu to begin.", Ui.ACCENT)
	rebuild()


func _feed_pet() -> void:
	Pets.feed()
	rebuild()


func _set_pet(kind: String) -> void:
	Game.pet = kind
	if Game.main != null:
		Game.main.spawn_pet()
	Game.save_game()
	Game.changed.emit()
	rebuild()


func _read_page(n: int) -> void:
	if Game.main != null:
		Game.main.close_menu()
		Game.main.read_page(n)


func _next_language() -> void:
	Settings.next_language()
	rebuild()


func _next_frame_rate() -> void:
	Settings.next_frame_rate()
	rebuild()


func _toggle_fps() -> void:
	Settings.show_fps = not Settings.show_fps
	Settings.save_settings()
	rebuild()


func _show_closes() -> void:
	var info := CrashTrail.android_exits(5)
	if Game.main == null:
		return
	Game.main.close_menu()
	Game.main.open_dialog("Why the game closed", info if info != "" else Lang.t("Android has no record of the game closing."), [
		{"text": "Send to the developer", "action": func(): OS.shell_open(Settings.crash_report_link(CrashTrail.previous_tail(20), "", info))},
		{"text": "Close"},
	])


## The errors the game noticed (ErrorLog), newest first, with their call
## chains; Send report opens a ready-made GitHub issue.
func _show_errors() -> void:
	if Game.main == null:
		return
	ErrorLog.flush()
	var has := not ErrorLog.entries.is_empty()
	var body := ErrorLog.summary(ErrorLog.MAX_ENTRIES, true) if has else Lang.t("No errors so far. If something looks wrong, use Send feedback.")
	Game.main.close_menu()
	var options: Array = []
	if has:
		options.append({"text": "Send report", "action": func() -> void: OS.shell_open(ErrorLog.report_link())})
		options.append({"text": "Copy", "action": _copy_errors})
		options.append({"text": "Clear", "action": _clear_errors})
	options.append({"text": "Close"})
	Game.main.open_dialog("Error log", body, options)


func _copy_errors() -> void:
	DisplayServer.clipboard_set(ErrorLog.summary(ErrorLog.MAX_ENTRIES, true))
	Game.toast.emit("Copied the error log.", Ui.ACCENT)


func _clear_errors() -> void:
	ErrorLog.clear()
	Game.toast.emit("Error log cleared.", Ui.ACCENT)


func _send_feedback() -> void:
	OS.shell_open(Settings.feedback_link())


# ---------------------------------------------------------------- drawn parts

## The book: a wooden cover with gold trim and corner studs, and the
## parchment page the tabs are written on.
class BookFrame extends Control:
	var page := Rect2(136.0, 16.0, 1000.0, 600.0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var cover := StyleBoxFlat.new()
		cover.bg_color = Ui.WOOD
		cover.set_corner_radius_all(18)
		cover.set_border_width_all(3)
		cover.border_color = Ui.WOOD_DARK
		cover.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		cover.shadow_size = 14
		cover.shadow_offset = Vector2(0.0, 6.0)
		draw_style_box(cover, r)
		# Wood grain.
		for i in 9:
			var y := 12.0 + float(i) * (size.y - 24.0) / 8.0
			draw_line(Vector2(14.0, y), Vector2(page.position.x - 8.0, y + 3.0), Color(0.3, 0.18, 0.09, 0.35), 1.0)
		# Gold trim and studs.
		var trim := r.grow(-7.0)
		draw_rect(trim, Ui.GOLD.darkened(0.15), false, 2.0)
		for c in [trim.position, Vector2(trim.end.x, trim.position.y), trim.end, Vector2(trim.position.x, trim.end.y)]:
			draw_circle(c, 6.0, Ui.GOLD)
			draw_circle(c, 2.5, Ui.WOOD_DARK)
		# The page, with darker edges like old paper.
		var paper := StyleBoxFlat.new()
		paper.bg_color = Ui.PAGE
		paper.set_corner_radius_all(10)
		paper.set_border_width_all(2)
		paper.border_color = Color(0.62, 0.48, 0.3)
		draw_style_box(paper, page)
		for i in 6:
			var g := page.grow(-2.0 - float(i) * 3.0)
			draw_rect(g, Color(0.55, 0.38, 0.18, 0.06), false, 3.0)
		# A flourish under the page title.
		var y2 := page.position.y + 58.0
		var x0 := page.position.x + 30.0
		var x1 := page.end.x - 30.0
		draw_line(Vector2(x0, y2), Vector2(x1, y2), Color(0.55, 0.4, 0.22, 0.7), 2.0)
		var mid := Vector2((x0 + x1) * 0.5, y2)
		var dia := PackedVector2Array([mid + Vector2(0.0, -6.0), mid + Vector2(8.0, 0.0), mid + Vector2(0.0, 6.0), mid + Vector2(-8.0, 0.0)])
		draw_colored_polygon(dia, Ui.GOLD)
		var dia_edge := dia.duplicate()
		dia_edge.append(dia[0])
		draw_polyline(dia_edge, Color(0.45, 0.3, 0.12), 1.5)


## A tab on the left rail: a drawn icon and its name. The open tab is a
## parchment bookmark joined to the page.
class RailTab extends Button:
	var tab_id := ""
	var caption := ""
	var selected := false
	var is_new := false

	func _ready() -> void:
		custom_minimum_size = Vector2(112.0, 74.0)
		focus_mode = Control.FOCUS_ALL
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		button_down.connect(func() -> void: Ui.squash(self, true))
		button_up.connect(func() -> void: Ui.squash(self, false))
		pressed.connect(Sfx.play.bind("click"))
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2(4.0, 2.0), size - Vector2(4.0, 4.0))
		var sb := StyleBoxFlat.new()
		if selected:
			# Reaches across to the page, like a bookmark.
			r = Rect2(Vector2(0.0, 0.0), size + Vector2(14.0, 0.0))
			sb.bg_color = Ui.PAGE
			sb.border_color = Color(0.62, 0.48, 0.3)
			sb.set_border_width_all(2)
			sb.border_width_right = 0
			sb.corner_radius_top_left = 12
			sb.corner_radius_bottom_left = 12
		else:
			sb.bg_color = Ui.WOOD_DARK.lerp(Ui.WOOD, 0.35 if is_hovered() or has_focus() else 0.0)
			sb.border_color = Color(0.7, 0.53, 0.27, 0.8)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(12)
		draw_style_box(sb, r)
		if has_focus() and not selected:
			draw_rect(r.grow(-3.0), Color(1.0, 0.85, 0.45, 0.7), false, 2.0)
		var col := Ui.INK if selected else Ui.CREAM
		var accent := Color(0.62, 0.2, 0.12) if selected else Ui.GOLD
		MenuIcon.draw_icon(self, tab_id, Vector2(size.x * 0.5, 30.0), col, accent)
		var font := get_theme_default_font()
		draw_string(font, Vector2(0.0, size.y - 10.0), Lang.t(caption), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, col)
		if is_new:
			draw_circle(Vector2(size.x - 16.0, 14.0), 6.0, Color(0.85, 0.2, 0.15))
			draw_arc(Vector2(size.x - 16.0, 14.0), 6.0, 0.0, TAU, 16, Ui.CREAM, 1.5, true)


## The close button: a red wax seal with an X, on the book's corner.
class CloseSeal extends Button:
	func _ready() -> void:
		custom_minimum_size = Vector2(50.0, 50.0)
		size = custom_minimum_size
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		button_down.connect(func() -> void: Ui.squash(self, true))
		button_up.connect(func() -> void: Ui.squash(self, false))
		pressed.connect(Sfx.play.bind("click"))
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := size * 0.5
		var wax := Color(0.72, 0.16, 0.12).lightened(0.12 if is_hovered() else 0.0)
		for i in 10:
			var a := TAU * float(i) / 10.0
			draw_circle(c + Vector2(cos(a), sin(a)) * 17.0, 7.0, wax)
		draw_circle(c, 18.0, wax)
		draw_arc(c, 13.0, 0.0, TAU, 24, wax.darkened(0.3), 2.0, true)
		draw_line(c + Vector2(-6.0, -6.0), c + Vector2(6.0, 6.0), Ui.CREAM, 3.0, true)
		draw_line(c + Vector2(6.0, -6.0), c + Vector2(-6.0, 6.0), Ui.CREAM, 3.0, true)


## Your level in a gold-rimmed medallion; it counts up when the tab opens.
class LevelBadge extends Control:
	var level := 1
	var shown := 1.0
	var _from := -1

	func _ready() -> void:
		custom_minimum_size = Vector2(88.0, 88.0)
		shown = float(level)
		if _from >= 0:
			shown = float(_from)
			create_tween().tween_property(self, "shown", float(level), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func count_from(v: int) -> void:
		_from = v

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c + Vector2(0.0, 3.0), 41.0, Color(0.0, 0.0, 0.0, 0.25))
		draw_circle(c, 41.0, Ui.GOLD)
		draw_circle(c, 35.0, Color(0.5, 0.17, 0.12))
		draw_arc(c, 31.0, 0.0, TAU, 40, Color(0.85, 0.6, 0.3, 0.6), 1.5, true)
		var font := get_theme_default_font()
		draw_string(font, c + Vector2(-40.0, -12.0), "Lv", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 14, Ui.CREAM)
		draw_string(font, c + Vector2(-40.0, 18.0), str(roundi(shown)), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 28 if level < 1000 else 22, Ui.CREAM)


## A stat's coloured badge with its short name (gold-ringed for your main stat).
class StatBadge extends Control:
	const COLORS := {
		"str": Color(0.75, 0.24, 0.18), "agi": Color(0.28, 0.58, 0.28), "vit": Color(0.85, 0.48, 0.14),
		"int": Color(0.26, 0.42, 0.82), "dex": Color(0.72, 0.58, 0.12), "luk": Color(0.6, 0.32, 0.72),
	}
	var key := "str"
	var main := false

	func _ready() -> void:
		custom_minimum_size = Vector2(52.0, 52.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var c := size * 0.5
		var col: Color = COLORS.get(key, Ui.WOOD)
		if main:
			draw_circle(c, 26.0, Ui.GOLD)
		draw_circle(c, 23.0, col.darkened(0.3))
		draw_circle(c, 20.0, col)
		var font := get_theme_default_font()
		draw_string(font, c + Vector2(-26.0, 6.0), Lang.t(str(Game.STAT_NAMES.get(key, key))), HORIZONTAL_ALIGNMENT_CENTER, 52.0, 15, Ui.CREAM)


## A bar on the parchment (XP): a wooden frame filling with gold; it grows
## when the tab opens.
class PageBar extends Control:
	var frac := 0.0
	var text := ""
	var _shown := -1.0

	func grow() -> void:
		_shown = 0.0

	func _ready() -> void:
		if _shown >= 0.0:
			create_tween().tween_property(self, "_shown", frac, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			_shown = frac

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.82, 0.74, 0.58))
		var f := clampf(_shown, 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Color(0.84, 0.62, 0.2))
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y * 0.4)), Color(1.0, 0.9, 0.55, 0.45))
		draw_rect(r, Ui.WOOD, false, 2.0)
		var font := get_theme_default_font()
		draw_string(font, Vector2(0.0, size.y - 5.0), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Ui.INK)
