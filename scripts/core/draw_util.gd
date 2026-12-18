class_name DrawUtil
extends RefCounted
## Small drawing helpers. Call them only from inside a node's _draw().

const OUTLINE := Color(0.13, 0.12, 0.16, 1.0)


## Unit circles by point count, built once and reused every frame.
static var _unit_circles := {}


static func _unit_circle(count: int) -> PackedVector2Array:
	if not _unit_circles.has(count):
		var pts := PackedVector2Array()
		for i in count:
			var a := TAU * float(i) / float(count)
			pts.append(Vector2(cos(a), sin(a)))
		_unit_circles[count] = pts
	return _unit_circles[count]


static func ellipse_points(center: Vector2, rx: float, ry: float, count: int = 24) -> PackedVector2Array:
	# Scaling a cached unit circle runs in the engine instead of a script loop.
	return Transform2D(0.0, Vector2(rx, ry), 0.0, center) * _unit_circle(count)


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
	txt = Lang.t(txt)
	var over := text_oversampling(ci)
	ci.draw_string_outline(font, pos + Vector2(-100, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 200.0, size, 4, Color(0, 0, 0, 0.75), 3, 0, 0, over)
	ci.draw_string(font, pos + Vector2(-100, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 200.0, size, color, 3, 0, 0, over)


## How many screen pixels each font pixel of text drawn by [param ci] covers:
## the window's stretch times the camera's zoom (1.6) and the node's own
## scale. Passed to draw_string as its oversampling, so text in the world is
## drawn at its real on-screen size instead of being stretched and blurry.
## Rounded up to a half step, so the font cache only ever holds a few sizes.
static func text_oversampling(ci: CanvasItem) -> float:
	var vp := ci.get_viewport()
	var base := vp.get_oversampling() if vp != null else 1.0
	var s := ci.get_global_transform_with_canvas().get_scale()
	var over := maxf(1.0, base * maxf(absf(s.x), absf(s.y)))
	return ceilf(over * 2.0) / 2.0
