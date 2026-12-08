class_name DialogBox
extends Control
## A talk window with a title, some text and a list of choices.
## Each choice: {"text": String, "action": Callable, "disabled": bool}

signal closed

var title_lbl: Label
var body_lbl: Label
var options_box: VBoxContainer
var is_open := false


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
	body_lbl = Ui.label("", 18, Ui.TEXT, true)
	body_lbl.custom_minimum_size = Vector2(620.0, 0.0)
	vb.add_child(body_lbl)
	options_box = Ui.vbox(8)
	vb.add_child(options_box)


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
	visible = true
	is_open = true
	if first != null:
		first.grab_focus.call_deferred()


func close() -> void:
	if not is_open:
		return
	visible = false
	is_open = false
	closed.emit()


func _on_option(opt: Dictionary) -> void:
	CrashTrail.note("choice: %s" % str(opt.get("text", "OK")))
	close()
	var action = opt.get("action", null)
	if action is Callable:
		var cb: Callable = action
		if cb.is_valid():
			cb.call()
