class_name IceWall
extends StaticBody2D
## Frost Wall (Frost Nova remodel): a line of ice that only monsters bump into.
## It melts after a few seconds.

var length := 200.0
var thickness := 22.0
var dir := Vector2.RIGHT
var life := 4.0
var elapsed := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	rotation = dir.angle()
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(length, thickness)
	cs.shape = shape
	add_child(cs)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= life:
		Fx.burst(global_position, Color(0.7, 0.9, 1.0), length * 0.4, 0.3)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := clampf((life - elapsed) / 0.6, 0.0, 1.0)
	var blocks := 7
	var w := length / float(blocks)
	for i in blocks:
		var x := -length * 0.5 + w * float(i)
		var h := thickness * (0.9 + 0.25 * sin(float(i) * 1.7))
		var r := Rect2(x + 1.0, -h * 0.5, w - 2.0, h)
		draw_rect(r, Color(0.7, 0.9, 1.0, 0.75 * fade))
		draw_rect(r, Color(0.95, 1.0, 1.0, 0.9 * fade), false, 1.5)
