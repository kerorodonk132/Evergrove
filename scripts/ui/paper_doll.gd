class_name PaperDoll
extends Control
## The hero drawn big in the middle of the Bag screen: your class's sprite,
## standing on a pedestal, breathing (its idle frames).

## How big the hero is drawn (the Bag screen uses 3.6).
var doll_scale := 4.2
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Pixel art blown up: keep the pixels sharp.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var foot := Vector2(size.x * 0.5, size.y - 46.0)
	# Pedestal with a soft glow.
	var pk := doll_scale / 4.2
	for i in 4:
		var k := float(4 - i)
		DrawUtil.ellipse(self, foot + Vector2(0.0, 6.0), (70.0 + k * 9.0) * pk, (18.0 + k * 3.0) * pk, Color(1.0, 0.85, 0.45, 0.04))
	DrawUtil.ellipse(self, foot + Vector2(0.0, 6.0), 72.0 * pk, 18.0 * pk, Color(0.2, 0.2, 0.28))
	draw_arc(foot + Vector2(0.0, 6.0), 72.0 * pk, 0.0, TAU, 48, Color(1.0, 0.85, 0.45, 0.35), 2.0, true)
	DrawUtil.ellipse(self, foot + Vector2(0.0, 4.0), 46.0 * pk, 11.0 * pk, Color(0.0, 0.0, 0.0, 0.3))
	var sheet := Player.sprite_sheet(Game.job)
	if sheet == null:
		return
	var row: Array = Player.SPRITE_ROWS["idle"]
	var frame := int(_t * 4.0) % int(row[1])
	var cell := Player.SPRITE_CELL
	var region := Rect2(Vector2(float(frame), float(row[0])) * cell, cell)
	var k2 := Player.SPRITE_SCALE * doll_scale
	draw_set_transform(foot + Vector2(0.0, 4.0), 0.0, Vector2(k2, k2))
	draw_texture_rect_region(sheet, Rect2(-Player.SPRITE_ANCHOR, cell), region)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
