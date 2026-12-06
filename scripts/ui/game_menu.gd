class_name GameMenu
extends Control
## The pause menu: stats, equipment and cards, card crafting, items, help.

signal resume_pressed
signal title_pressed

const SLOT_NAMES := {"weapon": "Weapon", "armor": "Armor", "head": "Headgear (looks only)"}

var tab := "status"
var content: VBoxContainer
var tabs_row: HBoxContainer
var is_open := false
var _rebuild_queued := false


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
	for t in [["status", "Status"], ["skills", "Skills"], ["equip", "Equipment"], ["cards", "Cards"], ["items", "Items"], ["help", "Help"]]:
		tabs_row.add_child(Ui.button(str(t[1]), _set_tab.bind(str(t[0])), 120.0))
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


func _set_tab(t: String) -> void:
	tab = t
	rebuild()


func _on_save() -> void:
	Game.save_game()
	Game.toast.emit("Game saved.", Ui.GOOD)


func _on_changed() -> void:
	if is_open and not _rebuild_queued:
		_rebuild_queued = true
		rebuild.call_deferred()


func rebuild() -> void:
	_rebuild_queued = false
	Ui.clear(content)
	match tab:
		"status":
			_build_status()
		"skills":
			_build_skills()
		"equip":
			_build_equipment()
		"cards":
			_build_cards()
		"items":
			_build_items()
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
	content.add_child(Ui.label("Your main stat is %s: it adds Attack, and every point past 20 also multiplies it by 1.003 (it compounds). Green = what the next +10 does." % str(Game.STAT_NAMES[main_key]), 14, Ui.MUTED, true))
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
		"Critical %d%% (x%.2f damage)    Attack speed x%.2f    Skill power x%.2f    Element: %s" % [int(float(d["crit"]) * 100.0), float(d["crit_dmg"]), float(d["aspd"]), float(d["skill_power"]), str(d["element"]).capitalize()],
	]
	for line in lines:
		content.add_child(Ui.label(str(line), 16, Ui.TEXT))
	content.add_child(Ui.label("Respec any time for free at the Statue of Beginnings in town.", 14, Ui.MUTED))
	if Game.companion_hired:
		var h2 := _row()
		h2.add_child(_fixed("Companion: Brann the shield knight", 400.0, 16))
		h2.add_child(Ui.button("Send Brann back to town", _dismiss_brann, 260.0, 16))


# ---------------------------------------------------------------- skills

func _build_skills() -> void:
	var ji: Dictionary = Data.job(Game.job)
	var free := Game.skill_points_free()
	content.add_child(Ui.label("%s skills  ·  Job Lv %d / %d  ·  %d skill point%s to spend" % [Game.job_name(), Game.job_level(), Game.MAX_JOB_LEVEL, free, "" if free == 1 else "s"], 19, Ui.ACCENT if free > 0 else Ui.TEXT))
	content.add_child(Ui.label("Every job level gives 1 skill point. Learn a skill or raise its rank (max %d). Put 2 active skills in your slots (U and I). Passives work on their own while you're this job. Reach Job Lv %d to master a job: its learned actives can then be equipped by your other jobs. Resetting is free." % [Game.MAX_SKILL_RANK, Game.MAX_JOB_LEVEL], 14, Ui.MUTED, true))
	var lo: Array = Game.loadout()
	var slot_names: Array = []
	for i in 2:
		var sid := str(lo[i])
		slot_names.append("%s: %s" % [["U", "I"][i], str(Data.SKILLS[sid]["name"]) if Data.SKILLS.has(sid) else "(empty)"])
	content.add_child(Ui.label("Slots   " + "     ".join(slot_names), 17, Color(0.6, 0.9, 1.0)))
	content.add_child(Ui.label("Active skills", 16, Ui.ACCENT))
	for sid in ji["skills"]:
		_skill_row(str(sid), true)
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


func _dismiss_brann() -> void:
	if Game.main != null:
		Game.main.set_companion(false)
	rebuild()


# ---------------------------------------------------------------- equipment

func _item_line(id: String) -> String:
	if id == "":
		return "(nothing)"
	var info: Dictionary = Data.item(id)
	var txt := str(info.get("name", id))
	var lvl := Game.refine_level(id)
	if lvl > 0:
		txt = "+%d %s" % [lvl, txt]
	var wl := Game.weapon_level(id)
	if wl > 0:
		txt += "  (weapon Lv %d)" % wl
	if info.has("atk"):
		txt += "   ATK %d" % int((float(info["atk"]) + float(lvl) * 3.0) * (1.0 + float(wl) * 0.05))
	if info.has("def"):
		txt += "   DEF %d" % (int(info["def"]) + lvl * 2)
	return txt


func _build_equipment() -> void:
	for slot in ["weapon", "armor", "head"]:
		var slot_id := str(slot)
		var current := str(Game.equipment.get(slot_id, ""))
		content.add_child(Ui.label(str(SLOT_NAMES[slot_id]), 15, Ui.MUTED))
		var h := _row()
		h.add_child(_fixed(_item_line(current), 420.0, 19, Ui.ACCENT))
		if slot_id == "head" and current != "":
			h.add_child(Ui.button("Take off", Game.unequip_head, 120.0, 16))
		for other in Game.owned_of_type(slot_id):
			var oid := str(other)
			if slot_id == "weapon" and str(Data.item(oid).get("wtype", "")) != str(Data.job(Game.job)["wtype"]):
				continue
			if oid != current:
				h.add_child(Ui.button("Wear %s" % Data.item_name(oid), Game.equip.bind(oid), 0.0, 16))
		if slot_id != "head" and current != "":
			_build_card_slot(slot_id, current)
		content.add_child(Ui.label(" ", 6))


func _build_card_slot(slot_id: String, item_id: String) -> void:
	var slotted := str(Game.slotted.get(item_id, ""))
	var h := _row()
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(24.0, 0.0)
	h.add_child(spacer)
	if slotted != "":
		h.add_child(_fixed("Card: %s — %s" % [Data.item_name(slotted), str(Data.card(slotted).get("desc", ""))], 560.0, 15, Color(0.85, 0.72, 1.0)))
		h.add_child(Ui.button("Remove", Game.unslot_card.bind(item_id), 110.0, 15))
		return
	h.add_child(_fixed("Card slot: empty", 160.0, 15, Ui.MUTED))
	var any := false
	for c in Game.cards.keys():
		var cid := str(c)
		if str(Data.card(cid).get("slot", "")) == slot_id and int(Game.cards[c]) > 0:
			h.add_child(Ui.button("Insert %s" % Data.item_name(cid), Game.slot_card.bind(item_id, cid), 0.0, 15))
			any = true
	if not any:
		h.add_child(_fixed("No %s cards yet. Craft them in the Cards tab." % slot_id, 420.0, 14, Ui.MUTED))


# ---------------------------------------------------------------- cards

func _build_cards() -> void:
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
		vb.add_child(Ui.label("%s  (%s)" % [str(info["name"]), str(info["slot"])], 18, Color(0.88, 0.76, 1.0)))
		vb.add_child(Ui.label(str(info["desc"]), 14, Ui.TEXT, true))
		vb.add_child(Ui.label("Fragments %d / %d     In bag: %d" % [frags, Game.FRAGMENTS_PER_CARD, owned], 14, Ui.MUTED))
		h.add_child(vb)
		var b := Ui.button("Craft", Game.craft_card.bind(mid), 110.0)
		b.disabled = not Game.can_craft(mid)
		h.add_child(b)


# ---------------------------------------------------------------- items

func _build_items() -> void:
	var any := false
	for id in Game.items.keys():
		var item_id := str(id)
		var count := int(Game.items[id])
		if count <= 0:
			continue
		any = true
		var info: Dictionary = Data.item(item_id)
		var h := _row()
		h.add_child(_fixed("%s  x%d" % [str(info.get("name", item_id)), count], 220.0, 18))
		h.add_child(_fixed(str(info.get("desc", "")), 420.0, 14, Ui.MUTED))
		if item_id == "red_potion":
			h.add_child(Ui.button("Drink", _drink, 100.0, 16))
	if not any:
		content.add_child(Ui.label("Your bag is empty.", 16, Ui.MUTED))
	content.add_child(Ui.label(" ", 6))
	content.add_child(Ui.label("Gold: %d" % Game.gold, 18, Ui.ACCENT))
	content.add_child(Ui.label("Monsters defeated: %d     Play time: %d min" % [Game.kills, int(Game.play_time / 60.0)], 15, Ui.MUTED))


func _drink() -> void:
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		Game.main.player.drink_potion()


# ---------------------------------------------------------------- help

func _build_help() -> void:
	var lines := [
		["Keyboard", "Move WASD or arrows · Attack J or left click · Roll Space · Skill 1 U or right click · Skill 2 I · Potion Q · Talk E · Menu Tab"],
		["Gamepad", "Move left stick · Attack X · Roll A · Skill 1 Y · Skill 2 RB · Potion LB · Talk B · Menu Start"],
		["Touch", "Drag on the left half to move. Buttons on the right for attack, roll, skills, potion and talk."],
		["Jobs", "Swordsman, Mage, Archer, Acolyte and Thief. Each job levels up on its own and earns a skill point every job level (Skills tab). Base level and stats are shared."],
		["Dodging", "Red circles and lines show where an attack will land. Roll through them: rolling makes you briefly immune."],
		["Elements", "Fire beats Earth, Earth beats Wind, Wind beats Water, Water beats Fire. A Fire Mochi Card makes your sword Fire."],
		["Refining", "Gaspar the Smith refines gear with Bright Ore. A failed refine never breaks gear and makes the next try more likely."],
		["Fair play", "This game will never sell power. Everything that helps you win is earned by playing."],
	]
	var audio := _row()
	audio.add_child(_fixed("Sound", 110.0, 16, Ui.ACCENT))
	audio.add_child(Ui.button("Music: %s" % ("On" if Sfx.music_on else "Off"), _toggle_music, 170.0, 16))
	audio.add_child(Ui.button("Sounds: %s" % ("On" if Sfx.sounds_on else "Off"), _toggle_sounds, 170.0, 16))
	for l in lines:
		var h := _row()
		h.add_child(_fixed(str(l[0]), 110.0, 16, Ui.ACCENT))
		var body := Ui.label(str(l[1]), 15, Ui.TEXT, true)
		body.custom_minimum_size = Vector2(690.0, 0.0)
		h.add_child(body)


func _toggle_music() -> void:
	Sfx.set_music_on(not Sfx.music_on)
	rebuild()


func _toggle_sounds() -> void:
	Sfx.set_sounds_on(not Sfx.sounds_on)
	rebuild()
