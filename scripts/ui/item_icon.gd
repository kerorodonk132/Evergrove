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
			_weapon(str(info.get("wtype", "sword")), id)
		"armor":
			var body := Color(0.45, 0.6, 0.9) if id == "cloth_tunic" else Color(0.62, 0.42, 0.25)
			var shirt := PackedVector2Array([Vector2(-12.0, -16.0), Vector2(-5.0, -16.0), Vector2(0.0, -11.0), Vector2(5.0, -16.0), Vector2(12.0, -16.0), Vector2(20.0, -5.0), Vector2(13.0, -1.0), Vector2(13.0, 18.0), Vector2(-13.0, 18.0), Vector2(-13.0, -1.0), Vector2(-20.0, -5.0)])
			draw_colored_polygon(shirt, body)
			shirt.append(shirt[0])
			draw_polyline(shirt, O, 2.0, true)
			if id != "cloth_tunic":
				draw_line(Vector2(0.0, -11.0), Vector2(0.0, 18.0), body.darkened(0.3), 2.0)
				draw_circle(Vector2(-4.0, 0.0), 1.8, Color(0.95, 0.85, 0.5))
				draw_circle(Vector2(-4.0, 8.0), 1.8, Color(0.95, 0.85, 0.5))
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
				_:
					DrawUtil.ellipse_outlined(self, Vector2(0.0, 4.0), 16.0, 12.0, Color(0.6, 0.85, 0.5), O, 2.0)
					DrawUtil.ellipse(self, Vector2(-5.0, 0.0), 4.0, 2.5, Color(1.0, 1.0, 1.0, 0.5))


func _weapon(wtype: String, id: String) -> void:
	var fine := id.begins_with("iron") or id.begins_with("oak") or id.begins_with("hunter") or id.begins_with("twin")
	var metal := Color(0.85, 0.9, 0.98) if fine else Color(0.7, 0.68, 0.65)
	var wood := Color(0.55, 0.36, 0.2)
	match wtype:
		"staff":
			draw_line(Vector2(-14.0, 20.0), Vector2(10.0, -14.0), O, 7.0, true)
			draw_line(Vector2(-14.0, 20.0), Vector2(10.0, -14.0), wood, 4.0, true)
			draw_circle(Vector2(12.0, -17.0), 11.0, Color(0.78, 0.6, 1.0, 0.3))
			DrawUtil.circle_outlined(self, Vector2(12.0, -17.0), 7.0, Color(0.8, 0.65, 1.0) if fine else Color(0.6, 0.85, 0.6), O, 2.0)
		"bow":
			draw_arc(Vector2(-6.0, 0.0), 22.0, -1.2, 1.2, 18, O, 6.0, true)
			draw_arc(Vector2(-6.0, 0.0), 22.0, -1.2, 1.2, 18, wood if not fine else Color(0.35, 0.5, 0.3), 3.5, true)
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
