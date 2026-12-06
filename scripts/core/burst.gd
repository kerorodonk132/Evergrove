class_name Burst
extends Node2D
## An expanding ring used for hits, deaths and landings.

var color := Color.WHITE
var max_radius := 30.0
var duration := 0.35
var age := 0.0


func _ready() -> void:
	z_index = 40


func _process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(age / duration, 0.0, 1.0)
	var r := max_radius * (0.3 + 0.7 * t)
	var a := 1.0 - t
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(color.r, color.g, color.b, a), 4.0 * (1.0 - t) + 1.0, true)
	draw_circle(Vector2.ZERO, r * 0.6, Color(color.r, color.g, color.b, a * 0.25))
