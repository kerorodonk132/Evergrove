class_name Ui
extends RefCounted
## Shared look for panels, buttons and labels.

const BG := Color(0.11, 0.12, 0.16, 0.95)
const TEXT := Color(0.96, 0.94, 0.88)
const MUTED := Color(0.68, 0.69, 0.74)
const ACCENT := Color(1.0, 0.82, 0.35)
const GOOD := Color(0.55, 0.95, 0.6)
const BAD := Color(1.0, 0.5, 0.5)
## The storybook menu: a wooden book with a parchment page, written in ink.
const PAGE := Color(0.96, 0.91, 0.78)
const INK := Color(0.24, 0.16, 0.09)
const INK_MUTED := Color(0.46, 0.36, 0.26)
const WOOD := Color(0.45, 0.28, 0.15)
const WOOD_DARK := Color(0.28, 0.17, 0.09)
const GOLD := Color(0.86, 0.68, 0.3)
const CREAM := Color(1.0, 0.95, 0.84)


static func panel_style(bg: Color = BG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.95, 0.85, 0.55, 0.6)
	sb.set_content_margin_all(18.0)
	return sb


static func _button_style(bg: Color, border: Color, raised: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = border
	if raised:
		# A darker lip underneath, like a wooden block.
		sb.shadow_color = Color(0.12, 0.07, 0.03, 0.55)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


## A carved wooden button with gold trim that squashes when pressed and
## springs back.
static func button(text: String, cb: Callable, min_width: float = 0.0, font_size: int = 18) -> Button:
	var b := Button.new()
	b.pressed.connect(Sfx.play.bind("click"))
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 44.0)
	b.add_theme_font_size_override("font_size", Settings.text_px(font_size))
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.6))
	b.add_theme_color_override("font_focus_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color(0.7, 0.64, 0.56))
	b.add_theme_stylebox_override("normal", _button_style(WOOD, Color(0.72, 0.55, 0.28)))
	b.add_theme_stylebox_override("hover", _button_style(WOOD.lightened(0.12), GOLD))
	b.add_theme_stylebox_override("pressed", _button_style(WOOD_DARK, GOLD, false))
	b.add_theme_stylebox_override("focus", _button_style(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 0.85, 0.45), false))
	b.add_theme_stylebox_override("disabled", _button_style(Color(0.4, 0.34, 0.28), Color(0.52, 0.45, 0.36)))
	b.button_down.connect(func() -> void: squash(b, true))
	b.button_up.connect(func() -> void: squash(b, false))
	b.pressed.connect(cb)
	return b


## Press feedback: squash a control a little, or spring it back.
static func squash(c: Control, down: bool) -> void:
	if c == null or not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	if down:
		tw.tween_property(c, "scale", Vector2(0.92, 0.92), 0.05)
	else:
		tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A pop: a control grows a touch and settles (a number that changed).
static func pop(c: Control) -> void:
	if c == null or not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(1.25, 1.25)
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A sheet of parchment (talk windows, shops): old paper with a brown edge
## and a soft shadow under it.
static func page_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAGE
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.55, 0.38, 0.2)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0.0, 5.0)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 20.0
	return sb


## A wooden name plaque with gold trim (who's talking, or the shop's name).
static func plaque_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.set_corner_radius_all(9)
	sb.set_border_width_all(2)
	sb.border_color = GOLD
	sb.shadow_color = Color(0.12, 0.07, 0.03, 0.5)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 5.0
	return sb


## A parchment ribbon with forked tails behind it (messages, area names,
## the logo's version).
static func draw_ribbon(ci: CanvasItem, r: Rect2, alpha: float) -> void:
	var tail := minf(24.0, r.size.y * 0.85)
	var mid := r.position.y + r.size.y * 0.5 + 5.0
	var back := Color(0.76, 0.62, 0.42, alpha)
	var edge := Color(0.5, 0.34, 0.18, alpha)
	for side in [-1.0, 1.0]:
		var x0 := r.position.x + 10.0 if side < 0.0 else r.end.x - 10.0
		var x1 := r.position.x - tail if side < 0.0 else r.end.x + tail
		var xm := r.position.x - tail * 0.45 if side < 0.0 else r.end.x + tail * 0.45
		var t := PackedVector2Array([Vector2(x0, r.position.y + 6.0), Vector2(x1, r.position.y + 6.0), Vector2(xm, mid), Vector2(x1, r.end.y + 6.0), Vector2(x0, r.end.y + 6.0)])
		ci.draw_colored_polygon(t, back)
		var te := t.duplicate()
		te.append(t[0])
		ci.draw_polyline(te, edge, 1.5, true)
	ci.draw_rect(r, Color(PAGE.r, PAGE.g, PAGE.b, alpha))
	ci.draw_rect(r, edge, false, 2.0)
	ci.draw_line(r.position + Vector2(6.0, 4.0), Vector2(r.end.x - 6.0, r.position.y + 4.0), Color(1.0, 1.0, 1.0, 0.35 * alpha), 1.0)


## A slightly darker card on the parchment page (gold-edged when it matters).
static func card_style(gold: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.92, 0.85, 0.69)
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2 if gold else 1)
	sb.border_color = GOLD if gold else Color(0.66, 0.53, 0.36)
	sb.set_content_margin_all(10.0)
	return sb


## The ink colour for text written on the parchment page: light text colours
## become dark ones of the same hue, so they stay readable.
static func ink(c: Color) -> Color:
	if c.v <= 0.6 or c.a < 0.05:
		return c
	if c.s < 0.2:
		return INK if c.v > 0.85 else INK_MUTED
	var out := Color.from_hsv(c.h, clampf(c.s * 1.15, 0.5, 0.95), 0.62, c.a)
	while out.get_luminance() > 0.14 and out.v > 0.15:
		out.v -= 0.03
	return out


## Turns every label under [param node] to ink (buttons keep their wood
## look; anything marked "keep_colors" is left as it is).
static func ink_all(node: Node) -> void:
	for c in node.get_children():
		if c.has_meta("keep_colors"):
			continue
		if c is Button:
			continue
		if c is Label:
			var l := c as Label
			l.add_theme_color_override("font_color", ink(l.get_theme_color("font_color")))
		ink_all(c)


static func label(text: String, font_size: int = 18, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	# Settings > Text size makes every menu and window's text bigger.
	l.add_theme_font_size_override("font_size", Settings.text_px(font_size))
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
