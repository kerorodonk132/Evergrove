class_name Ui
extends RefCounted
## Shared look for panels, buttons and labels.

const BG := Color(0.11, 0.12, 0.16, 0.95)
const TEXT := Color(0.96, 0.94, 0.88)
const MUTED := Color(0.68, 0.69, 0.74)
const ACCENT := Color(1.0, 0.82, 0.35)
const GOOD := Color(0.55, 0.95, 0.6)
const BAD := Color(1.0, 0.5, 0.5)


static func panel_style(bg: Color = BG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.95, 0.85, 0.55, 0.6)
	sb.set_content_margin_all(18.0)
	return sb


static func _button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = border
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


static func button(text: String, cb: Callable, min_width: float = 0.0, font_size: int = 18) -> Button:
	var b := Button.new()
	b.pressed.connect(Sfx.play.bind("click"))
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 44.0)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.55))
	b.add_theme_stylebox_override("normal", _button_style(Color(0.22, 0.24, 0.32), Color(0.4, 0.42, 0.52)))
	b.add_theme_stylebox_override("hover", _button_style(Color(0.3, 0.33, 0.44), ACCENT))
	b.add_theme_stylebox_override("pressed", _button_style(Color(0.4, 0.34, 0.2), ACCENT))
	b.add_theme_stylebox_override("focus", _button_style(Color(0.3, 0.33, 0.44, 0.0), ACCENT))
	b.add_theme_stylebox_override("disabled", _button_style(Color(0.16, 0.17, 0.2), Color(0.25, 0.26, 0.3)))
	b.pressed.connect(cb)
	return b


static func label(text: String, font_size: int = 18, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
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
