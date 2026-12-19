class_name FloatText
extends Node2D
## Rising damage number or pickup text.

var text := ""
var color := Color.WHITE
var font_size := 16
var life := 0.85
var age := 0.0
var vel := Vector2(0.0, -70.0)
## Damage numbers (see Fx.number): who was hit, the running total and
## whether it was a critical hit, so quick hits on one target add up into
## one number instead of a stack.
var owner_id := 0
var amount := 0.0
var crit := false
var is_number := false


func _ready() -> void:
	z_index = 50
	text = Lang.t(text)
	vel.x = randf_range(-18.0, 18.0)


## Another hit on the same target: add it to this number and pop it again
## where the target is now.
func merge(pos: Vector2, more: float, txt: String, size: int) -> void:
	amount += more
	text = txt
	font_size = size
	position = pos
	age = 0.0
	vel = Vector2(randf_range(-12.0, 12.0), -70.0)
	queue_redraw()


func _process(delta: float) -> void:
	age += delta
	position += vel * delta
	vel.y += 90.0 * delta
	if age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - clampf((age - life * 0.55) / (life * 0.45), 0.0, 1.0)
	var pop := 1.0 + maxf(0.0, 0.12 - age) * 3.0
	var size := int(float(font_size) * pop)
	var font := ThemeDB.fallback_font
	var pos := Vector2(-160.0, 0.0)
	var over := DrawUtil.text_oversampling(self)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 320.0, size, 5, Color(0.0, 0.0, 0.0, 0.8 * fade), 3, 0, 0, over)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 320.0, size, Color(color.r, color.g, color.b, fade), 3, 0, 0, over)
