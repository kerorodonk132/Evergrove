class_name GearScreen
extends Control
## The Bag tab, laid out like a classic MMO inventory: your hero in the middle
## wearing their gear, equipment slots down both sides, the bag on the right
## with Gear / Cards / Items tabs down its edge, and a detail card for whatever
## you tap (stats, card socket, a before/after compare, Equip / Insert / Drink).

const H := 426.0
const SLOT := 58.0
## Wearable slots (the item's own slot key in Game.equipment).
const WEAR_SLOTS := ["head", "weapon", "armor", "garment", "shoes", "acc1", "acc2"]
const TIER_COLORS := {1: Color(0.92, 0.93, 0.97), 2: Color(0.55, 0.95, 0.6), 3: Color(0.5, 0.75, 1.0), 4: Color(0.85, 0.6, 1.0), 5: Color(1.0, 0.8, 0.3)}
const KEEPSAKE_COLOR := Color(1.0, 0.65, 0.4)
const TILE := 76.0
const CARD_COLOR := Color(0.86, 0.74, 1.0)
const PANEL_BG := Color(0.07, 0.08, 0.12, 0.92)
const EDGE := Color(0.95, 0.85, 0.55, 0.35)
const TILE_BG := Color(0.15, 0.16, 0.22)
const PLAIN_EDGE := Color(0.38, 0.4, 0.5)
const SLOT_NAMES := {"head": "Head", "weapon": "Weapon", "weapon_card": "Weapon card",
	"armor": "Armor", "armor_card": "Armor card", "title": "Title", "garment": "Garment",
	"shoes": "Shoes", "acc1": "Accessory", "acc2": "Accessory"}
const FILTER_NAMES := {"weapon": "Weapons", "armor": "Armor", "head": "Headgear",
	"weapon_card": "Weapon cards", "armor_card": "Armor cards", "garment": "Garments",
	"shoes": "Shoes", "accessory": "Accessories"}
## Bag order for gear types.
const GEAR_ORDER := ["weapon", "armor", "garment", "shoes", "accessory", "head"]
const COMPARE := [["atk", "Attack"], ["def", "Defense"], ["max_hp", "Max HP"], ["max_sp", "Max SP"],
	["crit", "Critical"], ["skill_power", "Skill power"], ["aspd", "Attack speed"], ["move_speed", "Move speed"]]

# The menu rebuilds this screen whenever the game changes, so what's picked
# lives in static vars and survives that.
static var sel := ""
## "item", "card", "socket" (the card inside worn gear; sel = "weapon"/"armor") or "title".
static var sel_kind := ""
static var bag_tab := "gear"
## "" or one of FILTER_NAMES: tapping an empty slot shows only what fits it.
static var bag_filter := ""
static var scroll_y := 0
## Which accessory slot to fill when you tapped an empty one ("" = first free).
static var acc_target := ""

var doll: PaperDoll
var bag_scroll: ScrollContainer
var _restore_frames := 0
var _rebuild_queued := false
var _detail_box: VBoxContainer
var _picked_tile: Button


func _ready() -> void:
	custom_minimum_size = Vector2(836.0, H)
	_build()


func _process(_delta: float) -> void:
	if _restore_frames > 0:
		_restore_frames -= 1
		if _restore_frames == 0 and bag_scroll != null:
			bag_scroll.scroll_vertical = scroll_y


func _build() -> void:
	_check_selection()
	_build_left()
	_build_bag()
	_build_side_tabs()
	if sel_kind != "":
		_build_detail()
	_restore_frames = 2


func _queue_rebuild() -> void:
	if not _rebuild_queued:
		_rebuild_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	if not is_inside_tree():
		return
	# Keyboard and gamepad players keep a focused button after a rebuild.
	var f := get_viewport().gui_get_focus_owner()
	var had_focus := f != null and is_ancestor_of(f)
	Ui.clear(self)
	doll = null
	bag_scroll = null
	_detail_box = null
	_picked_tile = null
	_build()
	if had_focus:
		var target: Control = _first_button(_detail_box) if _detail_box != null else null
		if target == null:
			target = _picked_tile
		if target == null:
			target = _first_button(bag_scroll)
		if target != null:
			target.grab_focus.call_deferred()


func _first_button(node: Node) -> Button:
	if node == null:
		return null
	for c in node.get_children():
		if c is Button and not (c as Button).disabled:
			return c as Button
		var deeper := _first_button(c)
		if deeper != null:
			return deeper
	return null


static func _clear_sel() -> void:
	sel = ""
	sel_kind = ""


## Drops a selection that no longer exists (a potion drunk, a card inserted...).
func _check_selection() -> void:
	match sel_kind:
		"item":
			var t := str(Data.item(sel).get("type", ""))
			if t == "":
				_clear_sel()
			elif Data.is_gear(sel):
				if not Game.owns(sel):
					_clear_sel()
			elif Game.item_count(sel) <= 0:
				_clear_sel()
		"card":
			if int(Game.cards.get(sel, 0)) <= 0:
				_clear_sel()
		"socket":
			var worn := str(Game.equipment.get(sel, ""))
			if worn == "" or str(Game.slotted.get(worn, "")) == "":
				_clear_sel()


# ---------------------------------------------------------------- left: hero and slots

func _build_left() -> void:
	_panel(Rect2(0.0, 0.0, 388.0, H))
	var ji: Dictionary = Data.job(Game.job)
	var name_l := Ui.label("Lv %d  %s  ·  Job Lv %d" % [Game.level, str(ji["name"]), Game.job_level()], 15, Color(1.0, 0.88, 0.55))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.position = Vector2(72.0, 6.0)
	name_l.size = Vector2(244.0, 22.0)
	add_child(name_l)
	doll = PaperDoll.new()
	doll.position = Vector2(72.0, 22.0)
	doll.size = Vector2(244.0, 250.0)
	doll.doll_scale = 3.6
	if sel_kind == "item" and str(Data.item(sel).get("type", "")) == "head":
		doll.preview_head = sel
	add_child(doll)
	var y := 8.0
	for s in ["head", "weapon", "weapon_card", "garment", "acc1"]:
		_slot(str(s), Vector2(8.0, y))
		y += SLOT + 24.0
	y = 8.0
	for s in ["armor", "armor_card", "shoes", "acc2", "title"]:
		_slot(str(s), Vector2(388.0 - 8.0 - SLOT, y))
		y += SLOT + 24.0
	_stats_strip(Rect2(72.0, 282.0, 244.0, 136.0))


func _slot_content(slot: String) -> String:
	match slot:
		"head", "weapon", "armor", "garment", "shoes", "acc1", "acc2":
			return str(Game.equipment.get(slot, ""))
		"weapon_card", "armor_card":
			var worn := str(Game.equipment.get(slot.trim_suffix("_card"), ""))
			return str(Game.slotted.get(worn, "")) if worn != "" else ""
		"title":
			return "title" if Game.title != "" else ""
	return ""


func _slot(slot: String, pos: Vector2) -> void:
	var id := _slot_content(slot)
	var picked := false
	match slot:
		"head", "weapon", "armor", "garment", "shoes", "acc1", "acc2":
			picked = sel_kind == "item" and id != "" and sel == id
		"weapon_card", "armor_card":
			picked = sel_kind == "socket" and sel == slot.trim_suffix("_card")
		"title":
			picked = sel_kind == "title"
	var border := PLAIN_EDGE if id == "" else _edge(id)
	var b := _tile(id if id != "" else "slot:" + slot, SLOT, border, picked, _on_slot.bind(slot))
	b.position = pos
	add_child(b)
	if picked:
		_picked_tile = b
	if slot in Data.REFINE_SLOTS:
		var r := Game.refine_slot(slot)
		if r > 0:
			_badge(b, "+%d" % r, Ui.ACCENT, 0)
	var cap_text := str(SLOT_NAMES[slot])
	var cap_col := Ui.MUTED
	if id != "":
		cap_text = Game.title if slot == "title" else Data.item_name(id)
		cap_col = Color(1.0, 0.85, 0.4) if slot == "title" else _grade(id)
	var cap := Ui.label(cap_text, 10, cap_col)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.clip_text = true
	cap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap.position = pos + Vector2(-6.0, SLOT + 1.0)
	cap.size = Vector2(SLOT + 12.0, 16.0)
	add_child(cap)


func _stats_strip(r: Rect2) -> void:
	var p := _panel(r, Color(0.12, 0.13, 0.18, 0.95))
	var d := Game.derived()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	grid.position = Vector2(12.0, 8.0)
	p.add_child(grid)
	var cells := [
		["Attack", _num(float(d["atk"]))],
		["Defense", _num(float(d["def"]))],
		["Max HP", _num(float(d["max_hp"]))],
		["Max SP", _num(float(d["max_sp"]))],
		["Critical", "%.1f%%" % (float(d["crit"]) * 100.0)],
		["Element", str(d["element"]).capitalize()],
	]
	for c in cells:
		var vb := Ui.vbox(0)
		vb.custom_minimum_size = Vector2(106.0, 0.0)
		vb.add_child(Ui.label(str(c[0]), 11, Ui.MUTED))
		vb.add_child(Ui.label(str(c[1]), 16, Ui.TEXT))
		grid.add_child(vb)


func _on_slot(slot: String) -> void:
	match slot:
		"head", "weapon", "armor", "garment", "shoes", "acc1", "acc2":
			var worn := str(Game.equipment.get(slot, ""))
			acc_target = slot if slot.begins_with("acc") else ""
			if worn != "":
				_pick("item", worn)
			else:
				_show_bag("gear", "accessory" if slot.begins_with("acc") else slot)
		"weapon_card", "armor_card":
			var base := slot.trim_suffix("_card")
			if _slot_content(slot) != "":
				_pick("socket", base)
			else:
				_show_bag("cards", slot)
		"title":
			_pick("title", "title")


# ---------------------------------------------------------------- right: the bag

func _build_bag() -> void:
	_panel(Rect2(396.0, 0.0, 376.0, H))
	var list := _bag_list()
	var head_text := "%s  ·  %d" % [{"gear": "Gear", "cards": "Cards", "items": "Items"}[bag_tab], list.size()]
	if bag_filter != "":
		head_text = "%s  ·  %d" % [str(FILTER_NAMES[bag_filter]), list.size()]
	var head := Ui.label(head_text, 17, Ui.ACCENT)
	head.position = Vector2(410.0, 10.0)
	add_child(head)
	if bag_filter != "":
		var show_all := Ui.button("Show all", _clear_filter, 96.0, 13)
		show_all.custom_minimum_size = Vector2(96.0, 32.0)
		show_all.position = Vector2(664.0, 6.0)
		add_child(show_all)
	bag_scroll = ScrollContainer.new()
	bag_scroll.position = Vector2(404.0, 44.0)
	bag_scroll.size = Vector2(364.0, 330.0)
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(bag_scroll)
	bag_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	if list.is_empty():
		var empty := Ui.label(_empty_text(), 14, Ui.MUTED, true)
		empty.custom_minimum_size = Vector2(340.0, 0.0)
		bag_scroll.add_child(empty)
	else:
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		bag_scroll.add_child(grid)
		for e in list:
			grid.add_child(_bag_cell(e))
	var gold := Ui.label("Gold  %s" % CombatMath.fmt_full(float(Game.gold)), 17, Ui.ACCENT)
	gold.position = Vector2(410.0, 380.0)
	add_child(gold)
	var hint := Ui.label("Refine gear at Gaspar's forge in town. Craft cards in the Album tab.", 11, Ui.MUTED)
	hint.position = Vector2(410.0, 403.0)
	add_child(hint)


func _empty_text() -> String:
	match bag_tab:
		"cards":
			return "No cards in your bag. Every monster drops a fragment of its card: collect %d and craft it in the Album tab." % Game.FRAGMENTS_PER_CARD
		"items":
			return "Your bag is empty. Pim sells potions in town."
	return "Nothing here yet."


## Entries: [id, kind, count, worn, usable]
func _bag_list() -> Array:
	var out: Array = []
	match bag_tab:
		"gear":
			var wtype := str(Data.job(Game.job)["wtype"])
			for t in GEAR_ORDER:
				var tt := str(t)
				if bag_filter != "" and bag_filter != tt:
					continue
				var ids: Array = Game.owned_of_type(tt)
				ids.sort_custom(_gear_before)
				for id in ids:
					var iid := str(id)
					var usable := tt != "weapon" or str(Data.item(iid).get("wtype", "")) == wtype
					out.append([iid, "item", 1, _is_worn(iid), usable])
		"cards":
			var ids2: Array = []
			for c in Game.cards.keys():
				var cid := str(c)
				if int(Game.cards[c]) <= 0:
					continue
				if bag_filter != "" and str(Data.card(cid).get("slot", "")) + "_card" != bag_filter:
					continue
				ids2.append(cid)
			ids2.sort()
			for cid2 in ids2:
				out.append([str(cid2), "card", int(Game.cards[cid2]), false, true])
		"items":
			for i in Game.items.keys():
				if int(Game.items[i]) > 0:
					out.append([str(i), "item", int(Game.items[i]), false, true])
	return out


func _gear_before(a: Variant, b: Variant) -> bool:
	return _gear_rank(str(a)) > _gear_rank(str(b))


func _gear_rank(id: String) -> float:
	var info: Dictionary = Data.item(id)
	var t := str(info.get("type", ""))
	var r := 0.0
	if _is_worn(id):
		r += 100000.0
	if t != "weapon" or str(info.get("wtype", "")) == str(Data.job(Game.job)["wtype"]):
		r += 50000.0
	return r + float(info.get("tier", 0)) * 100.0 + float(info.get("pct", 0.0))


func _is_worn(id: String) -> bool:
	for slot in WEAR_SLOTS:
		if str(Game.equipment.get(slot, "")) == id:
			return true
	return false


func _bag_cell(e: Array) -> Control:
	var id := str(e[0])
	var kind := str(e[1])
	var count := int(e[2])
	var worn := bool(e[3])
	var usable := bool(e[4])
	var vb := Ui.vbox(1)
	var picked := sel_kind == kind and sel == id
	var b := _tile(id, TILE, _edge(id), picked, _pick.bind(kind, id), not usable)
	vb.add_child(b)
	if picked:
		_picked_tile = b
	var tier := int(Data.item(id).get("tier", 0)) if kind == "item" else 0
	if tier > 0:
		_badge(b, "T%d" % tier, _grade(id), 0)
	if worn:
		_badge(b, "E", Ui.GOOD, 1)
	if kind == "card" or not Data.is_gear(id):
		_badge(b, "x%d" % count, Ui.TEXT, 2)
	var cap := Ui.label(Data.item_name(id), 11, _grade(id) if usable else Ui.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.clip_text = true
	cap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap.custom_minimum_size = Vector2(TILE + 4.0, 0.0)
	vb.add_child(cap)
	return vb


func _build_side_tabs() -> void:
	var y := 0.0
	for t in [["gear", "Gear", "training_sword"], ["cards", "Cards", "mochi_card"], ["items", "Items", "red_potion"]]:
		var key := str(t[0])
		var on := bag_tab == key
		var b := Button.new()
		b.position = Vector2(778.0, y)
		b.size = Vector2(58.0, 84.0)
		b.custom_minimum_size = Vector2(58.0, 84.0)
		var bg := Color(0.36, 0.3, 0.16) if on else Color(0.13, 0.14, 0.19)
		var edge := Ui.ACCENT if on else PLAIN_EDGE
		b.add_theme_stylebox_override("normal", _style(bg, edge, 2, 10))
		b.add_theme_stylebox_override("hover", _style(bg.lightened(0.1), Ui.ACCENT, 2, 10))
		b.add_theme_stylebox_override("pressed", _style(bg.lightened(0.15), Ui.ACCENT, 2, 10))
		b.add_theme_stylebox_override("focus", _style(Color(0.0, 0.0, 0.0, 0.0), Ui.ACCENT, 2, 10))
		b.pressed.connect(Sfx.play.bind("click"))
		b.pressed.connect(_set_bag_tab.bind(key))
		var icon := ItemIcon.new(str(t[2]))
		icon.position = Vector2(9.0, 8.0)
		icon.size = Vector2(40.0, 40.0)
		if not on:
			icon.modulate = Color(1.0, 1.0, 1.0, 0.6)
		b.add_child(icon)
		var l := Ui.label(str(t[1]), 13, Ui.ACCENT if on else Ui.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0.0, 54.0)
		l.size = Vector2(58.0, 20.0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		add_child(b)
		y += 92.0


func _set_bag_tab(t: String) -> void:
	bag_tab = t
	bag_filter = ""
	scroll_y = 0
	_queue_rebuild()


func _show_bag(t: String, filter: String) -> void:
	bag_tab = t
	bag_filter = filter
	scroll_y = 0
	_clear_sel()
	_queue_rebuild()


func _clear_filter() -> void:
	bag_filter = ""
	scroll_y = 0
	_queue_rebuild()


func _on_scrolled(v: float) -> void:
	if _restore_frames == 0:
		scroll_y = int(v)


func _pick(kind: String, id: String) -> void:
	if sel_kind == kind and sel == id:
		_clear_sel()
	else:
		sel_kind = kind
		sel = id
	_queue_rebuild()


func _close_detail() -> void:
	_clear_sel()
	_queue_rebuild()


## Closes the item card, if one is open (B on a controller).
func back() -> bool:
	if sel == "":
		return false
	_close_detail()
	return true


# ---------------------------------------------------------------- the detail card

func _build_detail() -> void:
	var panel := PanelContainer.new()
	var sb := Ui.panel_style(Color(0.1, 0.1, 0.15, 0.98))
	sb.set_content_margin_all(12.0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(84.0, 4.0)
	panel.size = Vector2(304.0, H - 8.0)
	panel.custom_minimum_size = panel.size
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var vb := Ui.vbox(6)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vb)
	_detail_box = vb
	match sel_kind:
		"item":
			_detail_item(vb)
		"card":
			_detail_card(vb, sel, "")
		"socket":
			var worn := str(Game.equipment.get(sel, ""))
			_detail_card(vb, str(Game.slotted.get(worn, "")), worn)
		"title":
			_detail_title(vb)


func _detail_head(vb: VBoxContainer, icon_id: String, title: String, color: Color, sub: String, pips: int) -> void:
	var h := Ui.hbox(10)
	vb.add_child(h)
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(68.0, 68.0)
	frame.add_theme_stylebox_override("panel", _style(TILE_BG, color.darkened(0.2), 2, 10))
	h.add_child(frame)
	var icon := ItemIcon.new(icon_id)
	icon.position = Vector2(4.0, 4.0)
	icon.size = Vector2(60.0, 60.0)
	frame.add_child(icon)
	var info := Ui.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var name_l := Ui.label(title, 18, color, true)
	name_l.custom_minimum_size = Vector2(182.0, 0.0)
	info.add_child(name_l)
	info.add_child(Ui.label(sub, 12, Ui.MUTED, true))
	if pips >= 0:
		var p := Pips.new()
		p.filled = pips
		p.total = Game.MAX_REFINE
		p.col = _grade_for_refine(pips)
		p.custom_minimum_size = Vector2(90.0, 16.0)
		info.add_child(p)


func _detail_item(vb: VBoxContainer) -> void:
	var info: Dictionary = Data.item(sel)
	var t := str(info.get("type", ""))
	var gear := Data.is_gear(sel)
	var refinable := t in Data.REFINE_SLOTS
	_detail_head(vb, sel, Data.item_name(sel), _grade(sel), _type_line(sel, info), Game.refine_slot(t) if refinable else -1)
	var job_wtype := str(Data.job(Game.job)["wtype"])
	var usable := t != "weapon" or str(info.get("wtype", "")) == job_wtype
	var worn := gear and _is_worn(sel)
	var pct := roundi(float(info.get("pct", 0.0)) * 100.0)
	match t:
		"weapon":
			vb.add_child(Ui.label("Attack +%d%%" % pct, 18, Ui.TEXT))
			var m := Game.mastery_level()
			var bar := Bar.new()
			bar.frac = float(m) / float(Game.MAX_WEAPON_LEVEL)
			bar.text = "%s mastery Lv %d / %d" % [Game.job_name(), m, Game.MAX_WEAPON_LEVEL]
			bar.custom_minimum_size = Vector2(0.0, 18.0)
			vb.add_child(bar)
			vb.add_child(_wrap("Mastery adds Attack +%.1f%% and stays with your job when you change weapons." % (Game.mastery_bonus() * 100.0), 12, Ui.MUTED))
		"armor":
			vb.add_child(Ui.label("Damage taken -%d%%" % pct, 18, Ui.TEXT))
		"garment":
			vb.add_child(Ui.label("Max HP +%d%%" % pct, 18, Ui.TEXT))
		"shoes":
			vb.add_child(Ui.label("Move speed +%d%%" % pct, 18, Ui.TEXT))
		"head":
			vb.add_child(Ui.label("Looks only: no stats.", 14, Ui.MUTED))
		"accessory":
			pass
		_:
			vb.add_child(Ui.label("In bag: %d" % Game.item_count(sel), 15, Ui.TEXT))
	if refinable:
		var r := Game.refine_slot(t)
		vb.add_child(_wrap("%s slot +%d: %s. Gaspar refines slots, so it carries over to whatever you wear here." % [t.capitalize(), r, "+%d%% more" % r if r > 0 else "not refined yet"], 12, Ui.MUTED))
	if t == "weapon" or t == "armor":
		var card := str(Game.slotted.get(sel, ""))
		var row := Ui.hbox(8)
		vb.add_child(row)
		var ci := ItemIcon.new(card if card != "" else "slot:card")
		ci.custom_minimum_size = Vector2(30.0, 30.0)
		row.add_child(ci)
		var cl := Ui.label("Card: %s" % Data.item_name(card) if card != "" else "Card slot: empty", 14, CARD_COLOR if card != "" else Ui.MUTED)
		cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cl)
		if card != "":
			vb.add_child(_wrap(str(Data.card(card).get("desc", "")), 12, CARD_COLOR.darkened(0.1)))
	vb.add_child(_wrap(str(info.get("desc", "")), 13, Ui.TEXT if t == "accessory" else Ui.MUTED))
	var acc_full := t == "accessory" and not worn and str(Game.equipment.get("acc1", "")) != "" and str(Game.equipment.get("acc2", "")) != ""
	if gear and usable and not worn and not acc_full:
		var cmp := Game.gear_compare(sel)
		_compare(vb, cmp[0], cmp[1], "If you wear it")
	var buttons := Ui.hbox(8)
	vb.add_child(buttons)
	if gear:
		if worn:
			var slot := _worn_slot(sel)
			if Game.can_unequip(slot):
				buttons.add_child(_small_button("Take off", _take_off.bind(slot)))
			else:
				buttons.add_child(Ui.label("Wearing it", 14, Ui.GOOD))
			if t == "weapon" or t == "armor":
				var card2 := str(Game.slotted.get(sel, ""))
				if card2 != "":
					buttons.add_child(_small_button("Remove card", _remove_card.bind(sel, card2)))
				else:
					buttons.add_child(_small_button("Insert card", _show_bag.bind("cards", t + "_card")))
		elif acc_full:
			# Both accessory slots are full: choose which one to swap.
			buttons.add_child(_small_button("Swap left", _equip_to.bind(sel, "acc1")))
			buttons.add_child(_small_button("Swap right", _equip_to.bind(sel, "acc2")))
		elif usable:
			buttons.add_child(_small_button("Equip", _equip_to.bind(sel, acc_target)))
		else:
			var b := _small_button("%s only" % _jobs_for(str(info.get("wtype", ""))), _equip.bind(sel))
			b.disabled = true
			buttons.add_child(b)
	elif sel == "red_potion":
		buttons.add_child(_small_button("Drink", _drink))
	elif str(Data.item(sel).get("type", "")) == "food":
		buttons.add_child(_small_button("Eat", _eat.bind(sel)))
	elif sel == "pet_treat":
		buttons.add_child(_small_button("Tame", _tame))
		if Game.pet != "":
			buttons.add_child(_small_button("Feed pet", _feed_pet))
	buttons.add_child(_small_button("Close", _close_detail))


func _worn_slot(id: String) -> String:
	for slot in WEAR_SLOTS:
		if str(Game.equipment.get(slot, "")) == id:
			return str(slot)
	return ""


func _detail_card(vb: VBoxContainer, card_id: String, in_item: String) -> void:
	var info: Dictionary = Data.card(card_id)
	var slot := str(info.get("slot", ""))
	var have := int(Game.cards.get(card_id, 0))
	var sub := "%s card" % slot.capitalize()
	if in_item == "":
		sub += "  ·  %d in bag" % have
	_detail_head(vb, card_id, Data.item_name(card_id), CARD_COLOR, sub, -1)
	vb.add_child(_wrap(str(info.get("desc", "")), 15, Ui.TEXT))
	var buttons := Ui.hbox(8)
	if in_item != "":
		vb.add_child(_wrap("Inserted in your %s. Removing it puts it back in your bag." % Data.item_name(in_item), 13, Ui.MUTED))
		vb.add_child(buttons)
		buttons.add_child(_small_button("Remove", _remove_card.bind(in_item, card_id)))
		buttons.add_child(_small_button("Close", _close_detail))
		return
	var worn := str(Game.equipment.get(slot, ""))
	if worn == "":
		vb.add_child(_wrap("Wear %s first to insert this card." % ("a weapon" if slot == "weapon" else "armor"), 13, Ui.MUTED))
	else:
		var current := str(Game.slotted.get(worn, ""))
		var where := "Goes into your %s." % Data.item_name(worn)
		if current != "":
			where += " %s comes out and goes back to your bag." % Data.item_name(current)
		vb.add_child(_wrap(where, 13, Ui.MUTED))
		var cmp := Game.card_compare(worn, card_id)
		_compare(vb, cmp[0], cmp[1], "If you insert it")
	vb.add_child(buttons)
	if worn != "":
		var current2 := str(Game.slotted.get(worn, ""))
		var b := _small_button("Swap in" if current2 != "" else "Insert", _insert.bind(worn, card_id))
		b.disabled = current2 == card_id or have <= 0
		buttons.add_child(b)
	buttons.add_child(_small_button("Close", _close_detail))


func _detail_title(vb: VBoxContainer) -> void:
	var titles := Game.unlocked_titles()
	var shown := Game.title if Game.title != "" else "No title"
	_detail_head(vb, "title" if Game.title != "" else "slot:title", shown, Color(1.0, 0.85, 0.4), "Title  ·  shown under your name", -1)
	vb.add_child(_wrap("Titles come from achievements (see the Album tab). You have unlocked %d." % titles.size(), 13, Ui.MUTED))
	var buttons := Ui.hbox(8)
	vb.add_child(buttons)
	var nb := _small_button("Next title", _next_title)
	nb.disabled = titles.is_empty()
	buttons.add_child(nb)
	var hb := _small_button("Hide", _hide_title)
	hb.disabled = Game.title == ""
	buttons.add_child(hb)
	buttons.add_child(_small_button("Close", _close_detail))


func _compare(vb: VBoxContainer, before: Dictionary, after: Dictionary, header: String) -> void:
	vb.add_child(Ui.label(header, 14, Ui.ACCENT))
	var rows: Array = []
	for c in COMPARE:
		var k := str(c[0])
		var a := float(before.get(k, 0.0))
		var b := float(after.get(k, 0.0))
		if absf(b - a) > 0.0005 * maxf(1.0, absf(a)):
			rows.append([str(c[1]), _fmt(k, a), _fmt(k, b), b > a, _fmt_diff(k, b - a)])
	var e1 := str(before.get("element", "neutral"))
	var e2 := str(after.get("element", "neutral"))
	if e1 != e2:
		rows.append(["Element", e1.capitalize(), e2.capitalize(), true, ""])
	if rows.is_empty():
		vb.add_child(Ui.label("No change to your numbers.", 13, Ui.MUTED))
		return
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	vb.add_child(grid)
	for hdr in ["", "Now", "After", ""]:
		grid.add_child(Ui.label(str(hdr), 11, Ui.MUTED))
	for r in rows:
		var up := bool(r[3])
		grid.add_child(Ui.label(str(r[0]), 12, Ui.TEXT))
		grid.add_child(Ui.label(str(r[1]), 12, Ui.MUTED))
		grid.add_child(Ui.label(str(r[2]), 12, Ui.GOOD if up else Ui.BAD))
		grid.add_child(Ui.label(str(r[4]), 12, Ui.GOOD if up else Ui.BAD))


# ---------------------------------------------------------------- actions

func _equip(id: String) -> void:
	_equip_to(id, "")


## Accessories go into `slot` ("acc1"/"acc2"; "" = first free one).
func _equip_to(id: String, slot: String) -> void:
	var before := Game.derived()
	Game.equip(id, slot)
	acc_target = ""
	Sfx.play("pickup")
	Game.toast.emit("Equipped %s%s" % [Data.item_name(id), _short_diff(before, Game.derived())], Ui.GOOD)


func _take_off(slot: String) -> void:
	Game.unequip(slot)
	Sfx.play("pop")


func _insert(item_id: String, card_id: String) -> void:
	var cmp := Game.card_compare(item_id, card_id)
	Game.slot_card(item_id, card_id)
	Sfx.play("magic")
	Game.toast.emit("%s inserted%s" % [Data.item_name(card_id), _short_diff(cmp[0], cmp[1])], CARD_COLOR)
	sel_kind = "socket"
	sel = str(Data.card(card_id).get("slot", ""))
	bag_filter = ""
	_queue_rebuild()


func _remove_card(item_id: String, card_id: String) -> void:
	Game.unslot_card(item_id)
	Sfx.play("pop")
	sel_kind = "card"
	sel = card_id
	_queue_rebuild()


func _eat(id: String) -> void:
	Cooking.eat(id)
	_refresh_after_use()


func _tame() -> void:
	if Game.main == null or Game.main.player == null:
		return
	Game.main.close_menu()
	Pets.try_tame(Game.main.player)


func _feed_pet() -> void:
	Pets.feed()
	_refresh_after_use()


func _refresh_after_use() -> void:
	_close_detail()
	queue_redraw()


func _drink() -> void:
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		Game.main.player.drink_potion()


func _next_title() -> void:
	var titles := Game.unlocked_titles()
	if titles.is_empty():
		return
	var i := titles.find(Game.title)
	Game.title = str(titles[(i + 1) % titles.size()])
	Game.changed.emit()


func _hide_title() -> void:
	Game.title = ""
	Game.changed.emit()


# ---------------------------------------------------------------- helpers

func _panel(r: Rect2, bg: Color = PANEL_BG) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(bg, EDGE, 1, 12))
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


func _style(bg: Color, edge: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(width)
	sb.border_color = edge
	return sb


func _tile(icon_id: String, side: float, edge: Color, picked: bool, cb: Callable, dim: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(side, side)
	b.size = Vector2(side, side)
	var bg := Color(0.32, 0.27, 0.13) if picked else TILE_BG
	b.add_theme_stylebox_override("normal", _style(bg, Ui.ACCENT if picked else edge, 3 if picked else 2, 10))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.08), Ui.ACCENT, 2, 10))
	b.add_theme_stylebox_override("pressed", _style(bg.lightened(0.14), Ui.ACCENT, 3, 10))
	b.add_theme_stylebox_override("focus", _style(Color(0.0, 0.0, 0.0, 0.0), Ui.ACCENT, 2, 10))
	b.pressed.connect(Sfx.play.bind("click"))
	b.pressed.connect(cb)
	var icon := ItemIcon.new(icon_id)
	icon.position = Vector2(6.0, 6.0)
	icon.size = Vector2(side - 12.0, side - 12.0)
	if dim:
		icon.modulate = Color(1.0, 1.0, 1.0, 0.35)
	b.add_child(icon)
	return b


## A small corner label on a tile: 0 top-left, 1 top-right, 2 bottom-right.
func _badge(tile: Control, text: String, color: Color, corner: int) -> void:
	var l := Ui.label(text, 12, color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := tile.custom_minimum_size.x
	l.size = Vector2(side - 10.0, 16.0)
	l.position = Vector2(5.0, 2.0) if corner < 2 else Vector2(5.0, side - 20.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if corner == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	tile.add_child(l)


func _small_button(text: String, cb: Callable) -> Button:
	var b := Ui.button(text, cb, 0.0, 14)
	b.custom_minimum_size = Vector2(0.0, 38.0)
	return b


func _wrap(text: String, font_size: int, color: Color) -> Label:
	var l := Ui.label(text, font_size, color, true)
	l.custom_minimum_size = Vector2(262.0, 0.0)
	return l


func _grade_for_refine(r: int) -> Color:
	if r >= 5:
		return Color(1.0, 0.8, 0.3)
	if r >= 3:
		return Color(0.5, 0.75, 1.0)
	if r >= 1:
		return Color(0.55, 0.95, 0.6)
	return Ui.TEXT


## Name colour: cards purple, hats pink, keepsakes orange, tiered gear by
## tier (T1 white, T2 green, T3 blue, T4 purple, T5 gold).
func _grade(id: String) -> Color:
	if Data.CARDS.has(id):
		return CARD_COLOR
	var info: Dictionary = Data.item(id)
	var t := str(info.get("type", ""))
	if t == "head":
		return Color(1.0, 0.75, 0.85)
	if t == "accessory":
		return KEEPSAKE_COLOR
	if info.has("tier"):
		return TIER_COLORS.get(int(info["tier"]), Ui.TEXT)
	return Ui.TEXT


func _edge(id: String) -> Color:
	var g := _grade(id)
	if g == Ui.TEXT or g == TIER_COLORS[1]:
		return PLAIN_EDGE
	return g.darkened(0.15)


func _type_line(id: String, info: Dictionary) -> String:
	match str(info.get("type", "")):
		"weapon":
			var wt := str(info.get("wtype", ""))
			return "Tier %d %s  ·  %s" % [int(info.get("tier", 1)), wt, _jobs_for(wt)]
		"armor":
			return "Tier %d armor  ·  any job" % int(info.get("tier", 1))
		"garment":
			return "Tier %d garment  ·  any job" % int(info.get("tier", 1))
		"shoes":
			return "Tier %d shoes  ·  any job" % int(info.get("tier", 1))
		"accessory":
			return "Keepsake  ·  dropped by the Ashen Banner"
		"head":
			return "Headgear  ·  any job"
		"use":
			return "Consumable"
		"material":
			return "Material"
		"ingredient":
			return "Cooking ingredient (Hana in town)"
		"food":
			return "Food: eat it for a buff"
		"treat":
			return "Pet treat"
	return "Sell to a merchant" if id != "" else ""


func _jobs_for(wtype: String) -> String:
	var names: Array = []
	for j in Data.JOB_ORDER:
		var ji: Dictionary = Data.job(str(j))
		if str(ji["wtype"]) == wtype:
			names.append(str(ji["name"]))
	return ", ".join(names)


func _fmt(k: String, v: float) -> String:
	match k:
		"crit":
			return "%.1f%%" % (v * 100.0)
		"skill_power", "aspd":
			return "x%.2f" % v
	return _num(v)


func _fmt_diff(k: String, d: float) -> String:
	var sgn := "+" if d >= 0.0 else "-"
	match k:
		"crit":
			return "%s%.1f%%" % [sgn, absf(d) * 100.0]
		"skill_power", "aspd":
			return "%s%.2f" % [sgn, absf(d)]
	return sgn + _num(absf(d))


## Full digits up to a million, then short ("1.23M") so it fits.
func _num(v: float) -> String:
	return CombatMath.fmt_full(v) if absf(v) < 1000000.0 else CombatMath.fmt_short(v)


## The first stat that changes, for the toast: "  ·  Attack +250".
func _short_diff(before: Dictionary, after: Dictionary) -> String:
	for c in COMPARE:
		var k := str(c[0])
		var a := float(before.get(k, 0.0))
		var b := float(after.get(k, 0.0))
		if absf(b - a) > 0.0005 * maxf(1.0, absf(a)):
			return "  ·  %s %s" % [str(c[1]), _fmt_diff(k, b - a)]
	var e2 := str(after.get("element", "neutral"))
	if e2 != str(before.get("element", "neutral")):
		return "  ·  %s element" % e2.capitalize()
	return ""


# ---------------------------------------------------------------- small drawn bits

## Refine level as a row of diamonds.
class Pips extends Control:
	var filled := 0
	var total := 5
	var col := Color(1.0, 0.82, 0.35)

	func _draw() -> void:
		for i in total:
			var c := Vector2(7.0 + float(i) * 16.0, size.y * 0.5)
			var pts := PackedVector2Array([c + Vector2(0.0, -6.0), c + Vector2(5.0, 0.0), c + Vector2(0.0, 6.0), c + Vector2(-5.0, 0.0)])
			draw_colored_polygon(pts, col if i < filled else Color(1.0, 1.0, 1.0, 0.12))


## A thin progress bar with its text on top.
class Bar extends Control:
	var frac := 0.0
	var text := ""
	var col := Color(0.45, 0.75, 1.0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.0, 0.0, 0.0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(frac, 0.0, 1.0), size.y)), col)
		draw_rect(r, Color(1.0, 1.0, 1.0, 0.25), false, 1.0)
		var font := ThemeDB.fallback_font
		var base := Vector2(0.0, size.y - 4.0)
		var shown := Lang.t(text)
		draw_string_outline(font, base, shown, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 3, Color(0.0, 0.0, 0.0, 0.8))
		draw_string(font, base, shown, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color.WHITE)
