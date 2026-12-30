class_name DialogBox
extends Control
## A talk window with a title, some text and a list of choices.
## Each choice: {"text": String, "action": Callable, "disabled": bool}
## Long text scrolls inside the window, so the choices always stay on screen
## (and a long list of choices scrolls too).

signal closed

var title_lbl: Label
var body_lbl: Label
var options_box: VBoxContainer
var body_scroll: ScrollContainer
var opts_scroll: ScrollContainer
var is_open := false
var _panel: PanelContainer
var _plaque: PanelContainer
var _dim: ColorRect
var _typing: Tween
## A line to type into (the name in the opening); hidden unless asked for.
var entry: LineEdit

const TEXT_W := 620.0
const BUTTON_H := 44.0
const OPTION_GAP := 8.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.03, 0.02, 0.4)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	# A sheet of parchment, with who's talking on a wooden plaque.
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Ui.page_style())
	center.add_child(_panel)
	var vb := Ui.vbox(12)
	_panel.add_child(vb)
	var head := Ui.hbox(0)
	vb.add_child(head)
	_plaque = PanelContainer.new()
	_plaque.add_theme_stylebox_override("panel", Ui.plaque_style())
	head.add_child(_plaque)
	title_lbl = Ui.label("", 22, Ui.CREAM)
	_plaque.add_child(title_lbl)
	body_scroll = ScrollContainer.new()
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(body_scroll)
	body_lbl = Ui.label("", 18, Ui.INK, true)
	body_lbl.custom_minimum_size = Vector2(TEXT_W, 0.0)
	body_scroll.add_child(body_lbl)
	entry = LineEdit.new()
	entry.max_length = 12
	entry.custom_minimum_size = Vector2(TEXT_W * 0.6, BUTTON_H + 4.0)
	entry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.add_theme_font_size_override("font_size", Settings.text_px(24))
	entry.add_theme_color_override("font_color", Ui.INK)
	entry.add_theme_color_override("font_placeholder_color", Ui.INK_MUTED)
	entry.add_theme_color_override("caret_color", Ui.INK)
	var box := Ui.panel_style(Color(1.0, 0.96, 0.86))
	box.border_color = Ui.INK_MUTED
	box.set_border_width_all(2)
	entry.add_theme_stylebox_override("normal", box)
	entry.add_theme_stylebox_override("focus", box)
	entry.visible = false
	vb.add_child(entry)
	opts_scroll = ScrollContainer.new()
	opts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opts_scroll.follow_focus = true
	vb.add_child(opts_scroll)
	options_box = Ui.vbox(int(OPTION_GAP))
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts_scroll.add_child(options_box)


func open(title: String, body: String, options: Array) -> void:
	entry.visible = false
	title_lbl.text = title
	body_lbl.text = body
	Ui.clear(options_box)
	var first: Button = null
	for o in options:
		var opt: Dictionary = o
		var b := Ui.button(str(opt.get("text", "OK")), _on_option.bind(opt))
		b.disabled = bool(opt.get("disabled", false))
		options_box.add_child(b)
		if first == null and not b.disabled:
			first = b
	_fit(options.size())
	_plaque.visible = title != ""
	visible = true
	is_open = true
	if first != null:
		_focus.call_deferred(first)
	# The page pops up and the words write themselves in (quickly).
	_dim.modulate.a = 0.0
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.94, 0.94)
	(func() -> void: _panel.pivot_offset = _panel.size * 0.5).call_deferred()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.12)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.1)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _typing != null:
		_typing.kill()
	body_lbl.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(body_lbl, "visible_ratio", 1.0, clampf(float(body.length()) / 140.0, 0.12, 0.7))


## Focuses [param c] a frame later, unless another page replaced it first.
func _focus(c: Variant) -> void:
	if not is_instance_valid(c):
		return
	var ctl: Control = c
	if ctl.is_inside_tree() and ctl.visible:
		ctl.grab_focus()


## Like open(), with a line to type into above one button. Returns what was
## typed (trimmed), or [param fallback] if it was left empty.
func ask(title: String, body: String, placeholder: String, button_text: String, fallback: String) -> String:
	open(title, body, [{"text": button_text}])
	entry.text = ""
	entry.placeholder_text = placeholder
	entry.visible = true
	_focus.call_deferred(entry)
	if not entry.text_submitted.is_connected(_on_entry_submitted):
		entry.text_submitted.connect(_on_entry_submitted)
	await closed
	var typed := entry.text.strip_edges()
	entry.visible = false
	return typed if typed != "" else fallback


func _on_entry_submitted(_text: String) -> void:
	if is_open:
		close()


## A tap on the text shows all of it at once.
func _gui_input(event: InputEvent) -> void:
	if body_lbl.visible_ratio < 1.0 and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		_finish_typing()


func _finish_typing() -> void:
	if _typing != null:
		_typing.kill()
	body_lbl.visible_ratio = 1.0


## Sizes the text and choice areas to fit the screen: the choices get up to
## half of it, the text the rest; whatever doesn't fit scrolls.
func _fit(option_count: int) -> void:
	var budget := get_viewport_rect().size.y - 150.0
	var font := body_lbl.get_theme_font("font")
	var font_size := body_lbl.get_theme_font_size("font_size")
	var body_h := font.get_multiline_string_size(body_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, font_size).y + 10.0
	var opts_h := float(option_count) * (BUTTON_H + OPTION_GAP)
	var opts_cap := minf(opts_h, budget * 0.5)
	var body_cap := minf(body_h, maxf(120.0, budget - opts_cap))
	body_scroll.custom_minimum_size = Vector2(TEXT_W + 16.0, body_cap)
	opts_scroll.custom_minimum_size = Vector2(TEXT_W + 16.0, opts_cap)
	body_scroll.scroll_vertical = 0
	opts_scroll.scroll_vertical = 0


## B on a controller: if there's just one choice, take it. Returns true if so.
func press_only_choice() -> bool:
	var enabled: Array = []
	for b in options_box.get_children():
		if b is Button and not (b as Button).disabled:
			enabled.append(b)
	if enabled.size() != 1:
		return false
	(enabled[0] as Button).pressed.emit()
	return true


func close() -> void:
	if not is_open:
		return
	visible = false
	is_open = false
	_finish_typing()
	# Let go of the text: a long one holds a lot of memory while it's kept.
	body_lbl.text = ""
	closed.emit()


func _on_option(opt: Dictionary) -> void:
	CrashTrail.note("choice: %s" % str(opt.get("text", "OK")))
	close()
	var action = opt.get("action", null)
	if action is Callable:
		var cb: Callable = action
		if cb.is_valid():
			cb.call()
