class_name DrawUtil
extends RefCounted
## Small drawing helpers. Call them only from inside a node's _draw().

const OUTLINE := Color(0.13, 0.12, 0.16, 1.0)


static func ellipse_points(center: Vector2, rx: float, ry: float, count: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in count:
		var a := TAU * float(i) / float(count)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color) -> void:
	ci.draw_colored_polygon(ellipse_points(center, rx, ry), color)


static func ellipse_outlined(ci: CanvasItem, center: Vector2, rx: float, ry: float,
		fill: Color, outline: Color = OUTLINE, width: float = 2.0) -> void:
	var pts := ellipse_points(center, rx, ry, 28)
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	ci.draw_polyline(pts, outline, width, true)


static func circle_outlined(ci: CanvasItem, center: Vector2, r: float, fill: Color,
		outline: Color = OUTLINE, width: float = 2.0) -> void:
	ci.draw_circle(center, r, fill)
	ci.draw_arc(center, r, 0.0, TAU, 32, outline, width, true)


static func shadow(ci: CanvasItem, center: Vector2, rx: float) -> void:
	ellipse(ci, center, rx, rx * 0.38, Color(0.0, 0.0, 0.0, 0.22))


static func tint(color: Color, flash: float) -> Color:
	if flash <= 0.0:
		return color
	return color.lerp(Color.WHITE, 0.75)


static func label(ci: CanvasItem, pos: Vector2, txt: String, size: int = 13,
		color: Color = Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	ci.draw_string_outline(font, pos + Vector2(-100, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 200.0, size, 4, Color(0, 0, 0, 0.75))
	ci.draw_string(font, pos + Vector2(-100, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 200.0, size, color)
