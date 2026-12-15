class_name LootDrop
extends Node2D
## A pickup that pops out of a defeated monster and flies to the player.

var kind := "gold" # gold, item, card, page (amount = the page's number)
var item_id := ""
var amount := 1
var vel := Vector2.ZERO
var age := 0.0


static func spawn(at: Vector2, p_kind: String, p_item: String, p_amount: int) -> void:
	var d := LootDrop.new()
	d.kind = p_kind
	d.item_id = p_item
	d.amount = p_amount
	d.position = at
	d.vel = Vector2.from_angle(randf() * TAU) * randf_range(60.0, 130.0)
	Fx.add_entity(d)


func _physics_process(delta: float) -> void:
	age += delta
	vel = vel.move_toward(Vector2.ZERO, 260.0 * delta)
	position += vel * delta
	if age > 0.45:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p != null:
			var dist := p.global_position.distance_to(global_position)
			if dist < 110.0:
				var speed := 160.0 + (110.0 - dist) * 7.0
				position = position.move_toward(p.global_position, speed * delta)
			if dist < 16.0:
				_collect()
				return
	if age > 90.0 and kind != "page":
		queue_free()
		return
	queue_redraw()


func _collect() -> void:
	var at := global_position + Vector2(0.0, -24.0)
	match kind:
		"gold":
			Game.add_gold(amount)
			Sfx.play("coin", 0.05, -4.0)
			Fx.text(at, "+%d g" % amount, Color(1.0, 0.85, 0.3), 15)
		"item":
			Game.add_item(item_id, amount)
			Sfx.play("pickup", 0.05)
			Fx.text(at, "+ %s" % Data.item_name(item_id), Color(0.85, 0.95, 1.0), 14)
			var t := str(Data.item(item_id).get("type", ""))
			if t == "weapon" or t == "armor" or t == "head":
				Game.toast.emit("New gear: %s! Wear it from the menu (Equipment)." % Data.item_name(item_id), Color(1.0, 0.85, 0.4))
		"page":
			Game.pages_found = maxi(Game.pages_found, amount)
			Sfx.play("pickup", 0.0)
			Game.save_game()
			if Game.main != null:
				Game.main.read_page.call_deferred(amount, true)
		"card":
			Game.add_card(item_id)
			Sfx.play("fanfare", 0.0, -2.0)
			Fx.text(at, "%s!" % Data.item_name(item_id), Color(0.85, 0.6, 1.0), 20)
			Game.toast.emit("You found the %s! Slot it in the menu (Equipment)." % Data.item_name(item_id), Color(0.85, 0.7, 1.0))
			Fx.burst(global_position, Color(0.85, 0.6, 1.0), 40.0, 0.5)
	queue_free()


func _draw() -> void:
	var bob := sin(age * 6.0) * 2.0
	DrawUtil.shadow(self, Vector2(0.0, 7.0), 6.0)
	match kind:
		"gold":
			DrawUtil.circle_outlined(self, Vector2(0.0, -2.0 + bob), 5.5, Color(1.0, 0.82, 0.25), Color(0.5, 0.35, 0.05), 1.5)
		"item":
			var c := Color(0.95, 0.4, 0.45)
			if item_id == "mochi_goo":
				c = Color(0.65, 0.9, 0.55)
			elif item_id == "ore":
				c = Color(0.6, 0.85, 1.0)
			DrawUtil.circle_outlined(self, Vector2(0.0, -3.0 + bob), 6.0, c, DrawUtil.OUTLINE, 1.5)
		"page":
			# A scrap of old paper, tilted, with a faint glow.
			var glow2 := 0.5 + 0.5 * sin(age * 4.0)
			draw_circle(Vector2(0.0, -8.0 + bob), 15.0, Color(1.0, 0.92, 0.7, 0.22 * glow2))
			draw_set_transform(Vector2(0.0, -8.0 + bob), 0.25, Vector2.ONE)
			var sheet := PackedVector2Array([Vector2(-7.0, -9.0), Vector2(7.0, -9.0), Vector2(6.0, 4.0), Vector2(3.0, 9.0), Vector2(-7.0, 9.0)])
			draw_colored_polygon(sheet, Color(0.93, 0.87, 0.72))
			sheet.append(sheet[0])
			draw_polyline(sheet, Color(0.45, 0.35, 0.25), 1.5, true)
			for i in 3:
				draw_line(Vector2(-4.5, -5.0 + 4.0 * float(i)), Vector2(4.5, -5.0 + 4.0 * float(i)), Color(0.55, 0.45, 0.35, 0.7), 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"card":
			var glow := 0.5 + 0.5 * sin(age * 8.0)
			draw_circle(Vector2(0.0, -6.0 + bob), 14.0, Color(0.85, 0.6, 1.0, 0.25 * glow))
			draw_rect(Rect2(-6.0, -15.0 + bob, 12.0, 17.0), Color(0.95, 0.9, 1.0))
			draw_rect(Rect2(-6.0, -15.0 + bob, 12.0, 17.0), Color(0.45, 0.25, 0.6), false, 2.0)
			draw_rect(Rect2(-3.5, -12.0 + bob, 7.0, 6.0), Color(0.75, 0.55, 0.95))
