class_name BakedMesh
extends Node2D
## A batch of flat-coloured triangles drawn in a single draw call.
## Fill it once with the add_* helpers before it enters the scene tree.
## Godot skips the whole batch when its shapes are off screen.

var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


func add_ellipse(center: Vector2, rx: float, ry: float, color: Color, segments: int = 12) -> void:
	var base := points.size()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		colors.append(color)
	for i in range(1, segments - 1):
		indices.append(base)
		indices.append(base + i)
		indices.append(base + i + 1)


## A ring (circle outline) of the given width.
func add_ring(center: Vector2, r: float, width: float, color: Color, segments: int = 48) -> void:
	for i in segments:
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var h := width * 0.5
		_add_quad(center + d0 * (r - h), center + d1 * (r - h), center + d1 * (r + h), center + d0 * (r + h), color)


func add_line(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var side := (to - from).orthogonal().normalized() * width * 0.5
	_add_quad(from + side, to + side, to - side, from - side, color)


func add_rect(r: Rect2, color: Color) -> void:
	_add_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), color)


func _add_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var base := points.size()
	points.append(a)
	points.append(b)
	points.append(c)
	points.append(d)
	for i in 4:
		colors.append(color)
	indices.append(base)
	indices.append(base + 1)
	indices.append(base + 2)
	indices.append(base)
	indices.append(base + 2)
	indices.append(base + 3)


func _draw() -> void:
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
