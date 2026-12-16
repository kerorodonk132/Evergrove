class_name ItemIcon
extends Control
## A drawn icon for an item, a card, or an empty equipment slot, scaled to
## the control's size. Used by the Bag screen (GearScreen).

const O := Color(0.12, 0.1, 0.16)

## What to draw: an item id ("iron_sword"), a card id ("mochi_card"), or an
## empty slot ("slot:weapon", "slot:armor", "slot:head", "slot:card").
var what := ""


func _init(id: String = "") -> void:
	what = id
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y) / 64.0
	draw_set_transform(size * 0.5, 0.0, Vector2(s, s))
	if what == "title":
		_ribbon(Color(1.0, 0.82, 0.3), O)
	elif what.begins_with("slot:"):
		_empty_slot(what.substr(5))
	elif Data.CARDS.has(what):
		_card(what)
	else:
		_item(what)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _empty_slot(slot: String) -> void:
	var faint := Color(1.0, 1.0, 1.0, 0.18)
	match slot:
		"weapon":
			draw_line(Vector2(-14.0, 14.0), Vector2(14.0, -14.0), faint, 6.0, true)
			draw_line(Vector2(-14.0, 4.0), Vector2(-4.0, 14.0), faint, 4.0, true)
		"armor":
			var shirt := PackedVector2Array([Vector2(-12.0, -14.0), Vector2(12.0, -14.0), Vector2(18.0, -4.0), Vector2(12.0, 0.0), Vector2(12.0, 16.0), Vector2(-12.0, 16.0), Vector2(-12.0, 0.0), Vector2(-18.0, -4.0)])
			shirt.append(shirt[0])
			draw_polyline(shirt, faint, 3.0, true)
		"head":
			draw_arc(Vector2(0.0, 6.0), 14.0, PI, TAU, 16, faint, 4.0, true)
			draw_line(Vector2(-20.0, 6.0), Vector2(20.0, 6.0), faint, 4.0, true)
		"title":
			_ribbon(Color(0.0, 0.0, 0.0, 0.0), faint)
		"garment":
			_cape(Color(0.0, 0.0, 0.0, 0.0), faint)
		"shoes":
			_boot(Color(0.0, 0.0, 0.0, 0.0), faint)
		"acc1", "acc2":
			draw_arc(Vector2(0.0, 4.0), 12.0, 0.0, TAU, 24, faint, 3.0, true)
			draw_circle(Vector2(0.0, -9.0), 4.0, faint)
		_:
			var dia := PackedVector2Array([Vector2(0.0, -16.0), Vector2(12.0, 0.0), Vector2(0.0, 16.0), Vector2(-12.0, 0.0), Vector2(0.0, -16.0)])
			draw_polyline(dia, faint, 3.0, true)


## A banner ribbon for the Title slot.
func _ribbon(fill: Color, edge: Color) -> void:
	var band := PackedVector2Array([Vector2(-22.0, -8.0), Vector2(22.0, -8.0), Vector2(18.0, 0.0), Vector2(22.0, 8.0), Vector2(-22.0, 8.0), Vector2(-18.0, 0.0)])
	if fill.a > 0.0:
		draw_colored_polygon(band, fill)
	band.append(band[0])
	draw_polyline(band, edge, 2.0, true)
	if fill.a > 0.0:
		draw_line(Vector2(-12.0, 0.0), Vector2(12.0, 0.0), fill.darkened(0.35), 2.0)
		draw_circle(Vector2(0.0, -16.0), 5.0, Color(0.9, 0.3, 0.35))
		draw_line(Vector2(-3.0, -12.0), Vector2(-6.0, -6.0), Color(0.9, 0.3, 0.35), 2.0)
		draw_line(Vector2(3.0, -12.0), Vector2(6.0, -6.0), Color(0.9, 0.3, 0.35), 2.0)


## Colours for each gear tier: T1 plain, T2 town iron, T3 Sunken Garden
## (tide), T4 Bone Catacombs (grave), T5 Ashen Barracks (ember).
static func tier_palette(tier: int) -> Dictionary:
	match tier:
		1:
			return {"metal": Color(0.7, 0.68, 0.65), "wood": Color(0.55, 0.36, 0.2), "cloth": Color(0.45, 0.6, 0.9), "gem": Color(0.6, 0.85, 0.6)}
		3:
			return {"metal": Color(0.55, 0.85, 0.9), "wood": Color(0.3, 0.55, 0.55), "cloth": Color(0.3, 0.65, 0.7), "gem": Color(0.6, 0.95, 1.0)}
		4:
			return {"metal": Color(0.9, 0.88, 0.8), "wood": Color(0.38, 0.33, 0.45), "cloth": Color(0.47, 0.44, 0.58), "gem": Color(0.75, 1.0, 0.75)}
		5:
			return {"metal": Color(0.3, 0.26, 0.3), "wood": Color(0.32, 0.18, 0.15), "cloth": Color(0.62, 0.18, 0.18), "gem": Color(1.0, 0.55, 0.2)}
	return {"metal": Color(0.85, 0.9, 0.98), "wood": Color(0.55, 0.36, 0.2), "cloth": Color(0.62, 0.42, 0.25), "gem": Color(0.8, 0.65, 1.0)}


func _cape(fill: Color, edge: Color) -> void:
	var cape := PackedVector2Array([Vector2(-8.0, -18.0), Vector2(8.0, -18.0), Vector2(18.0, 18.0), Vector2(6.0, 14.0), Vector2(0.0, 19.0), Vector2(-6.0, 14.0), Vector2(-18.0, 18.0)])
	if fill.a > 0.0:
		draw_colored_polygon(cape, fill)
		draw_line(Vector2(-3.0, -12.0), Vector2(-7.0, 12.0), fill.darkened(0.25), 2.0, true)
		draw_line(Vector2(3.0, -12.0), Vector2(7.0, 12.0), fill.darkened(0.25), 2.0, true)
	cape.append(cape[0])
	draw_polyline(cape, edge, 2.0, true)
	if fill.a > 0.0:
		draw_line(Vector2(-10.0, -18.0), Vector2(10.0, -18.0), fill.lightened(0.3), 3.0)
		draw_circle(Vector2(0.0, -17.0), 3.0, Color(0.95, 0.8, 0.35))


func _boot(fill: Color, edge: Color) -> void:
	var boot := PackedVector2Array([Vector2(-8.0, -18.0), Vector2(6.0, -18.0), Vector2(6.0, 6.0), Vector2(18.0, 10.0), Vector2(18.0, 18.0), Vector2(-8.0, 18.0)])
	if fill.a > 0.0:
		draw_colored_polygon(boot, fill)
		draw_rect(Rect2(-8.0, 14.0, 26.0, 4.0), fill.darkened(0.4))
		draw_line(Vector2(-8.0, -12.0), Vector2(6.0, -12.0), fill.lightened(0.3), 2.0)
	boot.append(boot[0])
	draw_polyline(boot, edge, 2.0, true)


func _accessory(id: String) -> void:
	var gold := Color(1.0, 0.82, 0.35)
	match id:
		"garricks_signet":
			draw_arc(Vector2(0.0, 6.0), 12.0, 0.0, TAU, 24, O, 6.0, true)
			draw_arc(Vector2(0.0, 6.0), 12.0, 0.0, TAU, 24, gold, 3.5, true)
			DrawUtil.circle_outlined(self, Vector2(0.0, -7.0), 6.0, Color(0.85, 0.25, 0.3), O, 2.0)
		"wrens_prism":
			var tri := PackedVector2Array([Vector2(0.0, -18.0), Vector2(15.0, 12.0), Vector2(-15.0, 12.0)])
			draw_colored_polygon(tri, Color(0.75, 0.9, 1.0, 0.85))
			tri.append(tri[0])
			draw_polyline(tri, O, 2.0, true)
			for i in 3:
				var c := [Color(1.0, 0.4, 0.4), Color(0.4, 1.0, 0.5), Color(0.5, 0.6, 1.0)][i] as Color
				draw_line(Vector2(6.0, 0.0), Vector2(22.0, -6.0 + float(i) * 6.0), c, 2.0, true)
		"ilses_rosary":
			for i in 10:
				var a := TAU * float(i) / 10.0
				DrawUtil.circle_outlined(self, Vector2(0.0, -2.0) + Vector2(cos(a), sin(a)) * 12.0, 3.2, Color(0.95, 0.92, 0.8), O, 1.2)
			draw_line(Vector2(0.0, 10.0), Vector2(0.0, 22.0), gold, 3.0)
			draw_line(Vector2(-5.0, 15.0), Vector2(5.0, 15.0), gold, 3.0)
		"veys_fang":
			draw_arc(Vector2(0.0, -6.0), 14.0, PI * 0.1, PI * 0.9, 12, Color(0.4, 0.3, 0.25), 2.0, true)
			var fang := PackedVector2Array([Vector2(-6.0, 4.0), Vector2(6.0, 4.0), Vector2(0.0, 22.0)])
			draw_colored_polygon(fang, Color(0.95, 0.93, 0.85))
			fang.append(fang[0])
			draw_polyline(fang, O, 2.0, true)
		"dorrans_charm":
			var shield := PackedVector2Array([Vector2(-13.0, -14.0), Vector2(13.0, -14.0), Vector2(12.0, 4.0), Vector2(0.0, 18.0), Vector2(-12.0, 4.0)])
			draw_colored_polygon(shield, Color(0.55, 0.6, 0.75))
			shield.append(shield[0])
			draw_polyline(shield, O, 2.0, true)
			draw_line(Vector2(0.0, -12.0), Vector2(0.0, 14.0), gold, 2.5)
			draw_line(Vector2(-10.0, -3.0), Vector2(10.0, -3.0), gold, 2.5)
		"corvins_seal":
			DrawUtil.circle_outlined(self, Vector2.ZERO, 16.0, Color(0.62, 0.15, 0.18), O, 2.0)
			draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, gold, 1.5, true)
			var star := PackedVector2Array()
			for i in 10:
				var r := 8.0 if i % 2 == 0 else 3.5
				var a2 := -PI * 0.5 + TAU * float(i) / 10.0
				star.append(Vector2(cos(a2), sin(a2)) * r)
			draw_colored_polygon(star, gold)


func _card(id: String) -> void:
	var c: Dictionary = Data.card(id)
	var mon: Dictionary = Data.monster(str(c.get("monster", "")))
	var col: Color = mon.get("color", Color(0.8, 0.7, 1.0))
	var frame := Rect2(-18.0, -24.0, 36.0, 48.0)
	draw_rect(frame, Color(0.95, 0.9, 0.78))
	draw_rect(frame.grow(-3.0), Color(0.3, 0.26, 0.4))
	draw_rect(frame, O, false, 2.0)
	# The monster, as a little blob portrait.
	DrawUtil.ellipse_outlined(self, Vector2(0.0, -2.0), 11.0, 9.0, col, O, 1.5)
	draw_circle(Vector2(-3.5, -4.0), 1.5, O)
	draw_circle(Vector2(3.5, -4.0), 1.5, O)
	draw_rect(Rect2(-12.0, 12.0, 24.0, 6.0), Color(0.95, 0.9, 0.78, 0.9))
	var slot_col := Color(1.0, 0.55, 0.35) if str(c.get("slot", "")) == "weapon" else Color(0.5, 0.75, 1.0)
	draw_circle(Vector2(12.0, -18.0), 3.5, slot_col)


func _item(id: String) -> void:
	var info: Dictionary = Data.item(id)
	var t := str(info.get("type", ""))
	match t:
		"weapon":
			_weapon(str(info.get("wtype", "sword")), int(info.get("tier", 1)))
		"garment":
			_cape(tier_palette(int(info.get("tier", 2)))["cloth"], O)
		"shoes":
			var shoe_col: Color = tier_palette(int(info.get("tier", 2)))["cloth"]
			_boot(shoe_col.darkened(0.15), O)
		"accessory":
			_accessory(id)
		"armor":
			var tier := int(info.get("tier", 1))
			var body: Color = tier_palette(tier)["cloth"]
			var shirt := PackedVector2Array([Vector2(-12.0, -16.0), Vector2(-5.0, -16.0), Vector2(0.0, -11.0), Vector2(5.0, -16.0), Vector2(12.0, -16.0), Vector2(20.0, -5.0), Vector2(13.0, -1.0), Vector2(13.0, 18.0), Vector2(-13.0, 18.0), Vector2(-13.0, -1.0), Vector2(-20.0, -5.0)])
			draw_colored_polygon(shirt, body)
			shirt.append(shirt[0])
			draw_polyline(shirt, O, 2.0, true)
			if tier >= 2:
				draw_line(Vector2(0.0, -11.0), Vector2(0.0, 18.0), body.darkened(0.3), 2.0)
				draw_circle(Vector2(-4.0, 0.0), 1.8, Color(0.95, 0.85, 0.5))
				draw_circle(Vector2(-4.0, 8.0), 1.8, Color(0.95, 0.85, 0.5))
			if tier >= 3:
				# Scales (T3), bone plates (T4), ember trim (T5).
				var trim: Color = tier_palette(tier)["metal"]
				for k in 3:
					draw_arc(Vector2(7.0, -6.0 + float(k) * 7.0), 4.0, 0.0, PI, 8, trim, 1.5, true)
				if tier == 5:
					draw_line(Vector2(-13.0, 17.0), Vector2(13.0, 17.0), tier_palette(5)["gem"], 2.0)
			draw_line(Vector2(-13.0, 10.0), Vector2(13.0, 10.0), Color(0.4, 0.25, 0.15), 3.0)
		"head":
			if id == "mochi_crown":
				var crown := PackedVector2Array([Vector2(-18.0, 10.0), Vector2(-18.0, -8.0), Vector2(-9.0, 0.0), Vector2(0.0, -14.0), Vector2(9.0, 0.0), Vector2(18.0, -8.0), Vector2(18.0, 10.0)])
				draw_colored_polygon(crown, Color(1.0, 0.82, 0.25))
				crown.append(crown[0])
				draw_polyline(crown, O, 2.0, true)
				draw_circle(Vector2(0.0, 2.0), 3.5, Color(0.9, 0.3, 0.4))
			else:
				DrawUtil.ellipse_outlined(self, Vector2(0.0, 6.0), 22.0, 6.0, Color(0.95, 0.85, 0.55), O, 2.0)
				DrawUtil.ellipse_outlined(self, Vector2(0.0, -2.0), 12.0, 9.0, Color(0.95, 0.85, 0.55), O, 2.0)
				for i in 5:
					draw_circle(Vector2(9.0, -6.0) + Vector2.from_angle(TAU * float(i) / 5.0) * 4.5, 3.2, Color(1.0, 0.55, 0.7))
				draw_circle(Vector2(9.0, -6.0), 2.6, Color(1.0, 0.9, 0.3))
		_:
			match id:
				"red_potion":
					draw_rect(Rect2(-5.0, -20.0, 10.0, 8.0), Color(0.75, 0.6, 0.45))
					DrawUtil.circle_outlined(self, Vector2(0.0, 2.0), 15.0, Color(0.9, 0.2, 0.25), O, 2.0)
					DrawUtil.ellipse(self, Vector2(-5.0, -3.0), 4.0, 3.0, Color(1.0, 1.0, 1.0, 0.5))
				"ore":
					for p in [[Vector2(-7.0, 4.0), 11.0], [Vector2(7.0, 2.0), 9.0], [Vector2(0.0, -8.0), 9.0]]:
						var at: Vector2 = p[0]
						var r: float = p[1]
						var gem := PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(r * 0.8, 0.0), at + Vector2(0.0, r), at + Vector2(-r * 0.8, 0.0)])
						draw_colored_polygon(gem, Color(0.55, 0.8, 1.0))
						gem.append(gem[0])
						draw_polyline(gem, O, 1.5, true)
				"pet_treat":
					# A little bone.
					draw_line(Vector2(-11.0, 6.0), Vector2(11.0, -6.0), O, 9.0, true)
					draw_line(Vector2(-11.0, 6.0), Vector2(11.0, -6.0), Color(0.98, 0.92, 0.8), 6.0, true)
					for e in [Vector2(-13.0, 3.0), Vector2(-9.0, 10.0), Vector2(9.0, -10.0), Vector2(13.0, -3.0)]:
						DrawUtil.circle_outlined(self, e, 4.5, Color(0.98, 0.92, 0.8), O, 1.5)
				_:
					if str(Data.item(id).get("type", "")) == "food":
						# A bowl with the dish's colour on top.
						DrawUtil.ellipse_outlined(self, Vector2(0.0, -2.0), 16.0, 7.0, _food_colour(id), O, 2.0)
						var bowl := PackedVector2Array([Vector2(-17.0, -2.0), Vector2(17.0, -2.0), Vector2(11.0, 14.0), Vector2(-11.0, 14.0)])
						draw_colored_polygon(bowl, Color(0.95, 0.95, 0.92))
						bowl.append(bowl[0])
						draw_polyline(bowl, O, 2.0, true)
					else:
						DrawUtil.ellipse_outlined(self, Vector2(0.0, 4.0), 16.0, 12.0, _food_colour(id), O, 2.0)
						DrawUtil.ellipse(self, Vector2(-5.0, 0.0), 4.0, 2.5, Color(1.0, 1.0, 1.0, 0.5))


func _weapon(wtype: String, tier: int) -> void:
	var pal := tier_palette(tier)
	var metal: Color = pal["metal"]
	var wood: Color = pal["wood"]
	match wtype:
		"staff":
			draw_line(Vector2(-14.0, 20.0), Vector2(10.0, -14.0), O, 7.0, true)
			draw_line(Vector2(-14.0, 20.0), Vector2(10.0, -14.0), wood, 4.0, true)
			draw_circle(Vector2(12.0, -17.0), 11.0, Color(0.78, 0.6, 1.0, 0.3))
			DrawUtil.circle_outlined(self, Vector2(12.0, -17.0), 7.0, pal["gem"], O, 2.0)
		"bow":
			draw_arc(Vector2(-6.0, 0.0), 22.0, -1.2, 1.2, 18, O, 6.0, true)
			draw_arc(Vector2(-6.0, 0.0), 22.0, -1.2, 1.2, 18, wood if tier != 2 else Color(0.35, 0.5, 0.3), 3.5, true)
			var a := Vector2(-6.0, 0.0) + Vector2.from_angle(-1.2) * 22.0
			var b := Vector2(-6.0, 0.0) + Vector2.from_angle(1.2) * 22.0
			draw_line(a, b, Color(0.95, 0.95, 0.9), 1.5, true)
			draw_line(Vector2(-6.0, 0.0), Vector2(22.0, 0.0), wood, 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(22.0, -4.0), Vector2(28.0, 0.0), Vector2(22.0, 4.0)]), metal)
		"mace":
			draw_line(Vector2(-16.0, 18.0), Vector2(6.0, -6.0), O, 7.0, true)
			draw_line(Vector2(-16.0, 18.0), Vector2(6.0, -6.0), wood, 4.0, true)
			for i in 6:
				var a2 := TAU * float(i) / 6.0
				draw_line(Vector2(9.0, -9.0), Vector2(9.0, -9.0) + Vector2.from_angle(a2) * 15.0, O, 3.0, true)
			DrawUtil.circle_outlined(self, Vector2(9.0, -9.0), 11.0, metal, O, 2.0)
		"dagger":
			for k in 2:
				var sgn := -1.0 if k == 0 else 1.0
				var base := Vector2(sgn * 8.0, 16.0)
				var tip := Vector2(-sgn * 10.0, -18.0)
				draw_line(base, tip, O, 7.0, true)
				draw_line(base.lerp(tip, 0.25), tip, metal, 4.0, true)
				draw_line(base, base.lerp(tip, 0.25), wood, 4.0, true)
		_:
			draw_line(Vector2(-18.0, 18.0), Vector2(16.0, -16.0), O, 8.0, true)
			draw_line(Vector2(-10.0, 10.0), Vector2(16.0, -16.0), metal, 5.0, true)
			draw_line(Vector2(-18.0, 18.0), Vector2(-10.0, 10.0), wood, 5.0, true)
			draw_line(Vector2(-16.0, 4.0), Vector2(-4.0, 16.0), Color(0.75, 0.55, 0.2), 4.0, true)


## Ingredients and dishes, told apart by colour.
func _food_colour(id: String) -> Color:
	match id:
		"meadow_herb", "herb_omelette":
			return Color(0.45, 0.8, 0.35)
		"wild_honey", "honey_skewer":
			return Color(0.95, 0.72, 0.25)
		"glow_mushroom", "mushroom_soup":
			return Color(0.5, 0.85, 0.95)
		"ember_pepper", "ember_ramen":
			return Color(0.95, 0.35, 0.25)
		"frost_berry", "frost_sorbet":
			return Color(0.55, 0.65, 1.0)
		"mochi_daifuku":
			return Color(1.0, 0.85, 0.9)
	return Color(0.6, 0.85, 0.5)
