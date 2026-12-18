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

const TEXT_W := 620.0
const BUTTON_H := 44.0
const OPTION_GAP := 8.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.panel_style())
	center.add_child(panel)
	var vb := Ui.vbox(12)
	panel.add_child(vb)
	title_lbl = Ui.label("", 24, Ui.ACCENT)
	vb.add_child(title_lbl)
	body_scroll = ScrollContainer.new()
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(body_scroll)
	body_lbl = Ui.label("", 18, Ui.TEXT, true)
	body_lbl.custom_minimum_size = Vector2(TEXT_W, 0.0)
	body_scroll.add_child(body_lbl)
	opts_scroll = ScrollContainer.new()
	opts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opts_scroll.follow_focus = true
	vb.add_child(opts_scroll)
	options_box = Ui.vbox(int(OPTION_GAP))
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts_scroll.add_child(options_box)


func open(title: String, body: String, options: Array) -> void:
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
	visible = true
	is_open = true
	if first != null:
		first.grab_focus.call_deferred()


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
