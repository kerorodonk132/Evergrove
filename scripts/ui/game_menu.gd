class_name GameMenu
extends Control
## The pause menu: stats, skills, party, the Bag (gear, cards, items), the
## card album, settings and help.

signal resume_pressed
signal title_pressed

var tab := "status"
var content: VBoxContainer
var tabs_row: HBoxContainer
var is_open := false
var _rebuild_queued := false

## Shown once, at the top of a tab the first time you open it.
const FEATURE_HELP := {
	"equip": "Your Bag holds your gear and potions. Tap a slot to see what you can wear there, and tap an item to equip it. Cards go into the weapon and armor card slots.",
	"cards": "Every monster you defeat leaves a fragment of its card. Collect 20 to craft the card here, then socket it in the Bag. Achievements are listed here too, and each one gives a title.",
	"party": "Up to two companions can travel with you. They pick their own tactics, and their HP and attack follow your stats. Send one back to town here to swap them for someone else.",
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.panel_style())
	center.add_child(panel)
	var vb := Ui.vbox(12)
	panel.add_child(vb)
	tabs_row = Ui.hbox(8)
	vb.add_child(tabs_row)
	for t in [["status", "Status"], ["skills", "Skills"], ["party", "Party"], ["equip", "Bag"], ["cards", "Album"], ["settings", "Settings"], ["help", "Help"]]:
		var tb := Ui.button(str(t[1]), _set_tab.bind(str(t[0])), 96.0, 15)
		tb.set_meta("tab", str(t[0]))
		tabs_row.add_child(tb)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840.0, 430.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	content = Ui.vbox(8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	var bottom := Ui.hbox(10)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_child(Ui.button("Save", _on_save, 120.0))
	bottom.add_child(Ui.button("Title screen", _on_title, 160.0))
	bottom.add_child(Ui.button("Resume", _on_resume, 140.0))
	vb.add_child(bottom)
	Game.changed.connect(_on_changed)


func open() -> void:
	is_open = true
	visible = true
	if not Game.feature_open(tab):
		tab = "status"
	rebuild()
	var first := tabs_row.get_child(0) as Button
	if first != null:
		first.grab_focus.call_deferred()


func close() -> void:
	is_open = false
	visible = false


func _on_title() -> void:
	title_pressed.emit()


func _on_resume() -> void:
	resume_pressed.emit()


func _toggle_auto_update() -> void:
	Settings.auto_update = not Settings.auto_update
	Settings.save_settings()
	rebuild()


func _set_tab(t: String) -> void:
	tab = t
	rebuild()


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


## Locked tabs are hidden; newly unlocked ones glow until you open them.
func _refresh_tabs() -> void:
	for b in tabs_row.get_children():
		var id := str(b.get_meta("tab", ""))
		(b as Control).visible = Game.feature_open(id)
		(b as Control).modulate = Color(1.0, 0.85, 0.4) if Game.feature_new(id) and id != tab else Color.WHITE


func rebuild() -> void:
	_rebuild_queued = false
	Ui.clear(content)
	var fresh := Game.feature_new(tab)
	Game.feature_seen(tab)
	_refresh_tabs()
	if fresh:
		var note := PanelContainer.new()
		note.add_theme_stylebox_override("panel", Ui.panel_style())
		note.add_child(Ui.label("New: " + str(FEATURE_HELP.get(tab, "")), 15, Color(1.0, 0.85, 0.4), true))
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
	var need := "MAX" if Game.level >= Game.MAX_LEVEL else CombatMath.fmt_full(float(Game.xp_to_next()))
	content.add_child(Ui.label("Level %d / %d   ·   XP %s / %s" % [Game.level, Game.MAX_LEVEL, CombatMath.fmt_full(float(Game.xp)), need], 20, Ui.ACCENT))
	var ji: Dictionary = Data.job(Game.job)
	content.add_child(Ui.label("%s, Job Lv %d  ·  %s" % [Game.job_name(), Game.job_level(), str(ji["role"])], 17, Color(0.6, 0.9, 1.0)))
	var names: Array = []
	for sid in Game.loadout():
		if str(sid) != "" and Data.SKILLS.has(str(sid)):
			names.append(str(Data.SKILLS[str(sid)]["name"]))
	var skill_line := "Equipped skills: %s.  Skill points to spend: %d (Skills tab)." % [", ".join(names) if not names.is_empty() else "none", Game.skill_points_free()]
	content.add_child(Ui.label(skill_line, 14, Ui.MUTED, true))
	content.add_child(Ui.label("Change job any time at the Job Guild in Tansybrook.", 14, Ui.MUTED))
	var pts_color := Ui.ACCENT if Game.stat_points > 0 else Ui.MUTED
	content.add_child(Ui.label("Stat points to spend: %d" % Game.stat_points, 18, pts_color))
	var main_key := str(ji["atk_stat"])
	content.add_child(Ui.label("Your main stat is %s: it adds the most Attack, and it gets stronger the higher it goes. Green = what the next +10 does." % str(Game.STAT_NAMES[main_key]), 14, Ui.MUTED, true))
	for k in Game.STAT_KEYS:
		var key := str(k)
		var h := _row()
		var name_color := Ui.ACCENT if key == main_key else Ui.TEXT
		h.add_child(_fixed("%s  %d" % [str(Game.STAT_NAMES[key]), int(Game.stats.get(key, 1))], 110.0, 18, name_color))
		var info_box := Ui.vbox(0)
		info_box.custom_minimum_size = Vector2(360.0, 0.0)
		var help := Ui.label(str(Game.STAT_HELP[key]), 14, Ui.MUTED, true)
		help.custom_minimum_size = Vector2(360.0, 0.0)
		info_box.add_child(help)
		var preview := Ui.label("+10: " + Game.stat_preview(key, 10), 14, Color(0.6, 1.0, 0.6), true)
		preview.custom_minimum_size = Vector2(360.0, 0.0)
		info_box.add_child(preview)
		h.add_child(info_box)
		var full := Game.stat_points <= 0 or int(Game.stats.get(key, 1)) >= Game.MAX_STAT
		for amt in [1, 10, 100]:
			var b := Ui.button("+%d" % int(amt), Game.raise_stat.bind(key, int(amt)), 64.0, 16)
			b.disabled = full
			h.add_child(b)
	var d := Game.derived()
	content.add_child(Ui.label(" ", 8))
	var lines := [
		"Max HP %s    Max SP %d    Attack %s    Defense %d" % [CombatMath.fmt_full(float(d["max_hp"])), int(d["max_sp"]), CombatMath.fmt_full(float(d["atk"])), int(d["def"])],
		"Crit %d    Crit damage %d    Attack speed %d    Skill power %d    Element: %s" % [roundi(float(d["crit"]) * 100.0), roundi(float(d["crit_dmg"]) * 100.0), roundi(float(d["aspd"]) * 100.0), roundi(float(d["skill_power"]) * 100.0), str(d["element"]).capitalize()],
	]
	for line in lines:
		content.add_child(Ui.label(str(line), 16, Ui.TEXT))
	content.add_child(Ui.label("Respec any time for free at the Statue of Beginnings in town.", 14, Ui.MUTED))
	content.add_child(Ui.label("Monsters defeated: %d     Play time: %d min" % [Game.kills, int(Game.play_time / 60.0)], 14, Ui.MUTED))
	if Game.rebirths > 0:
		content.add_child(Ui.label("Life %d. Every past life makes your stats a little stronger. Deepest floor in any life: %d." % [Game.rebirths + 1, Game.record_floor], 15, Ui.MUTED, true))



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
	content.add_child(Ui.label("Game", 17, Ui.ACCENT))
	var g := _row()
	g.add_child(_fixed("", 170.0, 15))
	g.add_child(Ui.button("Tutorial hints: %s" % ("On" if Settings.hints else "Off"), _toggle_hints, 210.0, 15))
	g.add_child(Ui.button("Replay tutorial", _replay_tutorial, 170.0, 15))
	g.add_child(Ui.button("FPS: %s" % ("On" if Settings.show_fps else "Off"), _toggle_fps, 120.0, 15))
	var fr := _row()
	fr.add_child(_fixed("", 170.0, 15))
	fr.add_child(Ui.button("Frame rate: %s" % (str(Settings.frame_rate) if Settings.frame_rate > 0 else Lang.t("Max")), _next_frame_rate, 210.0, 15))
	fr.add_child(Ui.label("Lower keeps phones cooler and saves battery.", 13, Ui.MUTED, true))
	if Updater.can_self_update() and not OS.has_feature("android"):
		var au := _row()
		au.add_child(_fixed("", 170.0, 15))
		au.add_child(Ui.button("Auto-update: %s" % ("On" if Settings.auto_update else "Off"), _toggle_auto_update, 210.0, 15))
		au.add_child(Ui.label("New versions download by themselves and install when you restart.", 13, Ui.MUTED, true))
	var lg := _row()
	lg.add_child(_fixed("", 170.0, 15))
	lg.add_child(Ui.button("Language: %s" % str(Lang.NAMES[Lang.code]), _next_language, 300.0, 15))
	content.add_child(Ui.label("Feedback", 17, Ui.ACCENT))
	var f := _row()
	var fl := Ui.label("Found a bug or have an idea? This opens a form in your browser with your build number filled in.", 14, Ui.MUTED, true)
	fl.custom_minimum_size = Vector2(420.0, 0.0)
	f.add_child(fl)
	f.add_child(Ui.button("Send feedback", _send_feedback, 200.0, 16))
	if OS.has_feature("android"):
		var c := _row()
		var cl := Ui.label("Did the game close by itself? Android keeps a record of why; this shows it and can send it to the developer.", 14, Ui.MUTED, true)
		cl.custom_minimum_size = Vector2(420.0, 0.0)
		c.add_child(cl)
		c.add_child(Ui.button("Why did it close?", _show_closes, 200.0, 16))
	content.add_child(Ui.label("Build %d" % Updater.read_local_build() if Updater.read_local_build() > 0 else "Build: made on this PC", 13, Ui.MUTED))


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


func _send_feedback() -> void:
	OS.shell_open(Settings.feedback_link())
