class_name TitleScreen
extends Control
## Title screen: New Game, Continue, Quit.

signal new_game_pressed
signal about_pressed
signal continue_pressed

var continue_btn: Button
var anim := 0.0
var _box: VBoxContainer
var _update_url := ""
var _update_btn: Button = null
var _lang_btn: Button
var _version_text := "Demo  ·  v0.16"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := Ui.vbox(14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vb)
	_box = vb
	if Edition.FULL:
		_version_text = _version_text.trim_prefix("Demo  ·  ")
	var build := Updater.read_local_build()
	if build > 0:
		_version_text += "  ·  build %d" % build
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 170.0)
	vb.add_child(spacer)
	var b1 := Ui.button("New Game", _on_new, 280.0, 22)
	vb.add_child(b1)
	continue_btn = Ui.button("Continue", _on_continue, 280.0, 22)
	vb.add_child(continue_btn)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		vb.add_child(Ui.button("Quit", _on_quit, 280.0, 22))
	_lang_btn = Ui.button("", _on_language, 280.0, 16)
	vb.add_child(_lang_btn)
	_update_lang_btn()
	vb.add_child(Ui.button("About & licenses", func(): about_pressed.emit(), 280.0, 16))
	var note := Ui.label("Free demo  ·  Free forever  ·  Nothing for sale that helps you win", 14, Ui.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)
	var rights := Ui.label(About.COPYRIGHT, 13, Ui.MUTED)
	rights.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rights)
	refresh()
	b1.grab_focus.call_deferred()


func _on_language() -> void:
	Settings.next_language()
	_update_lang_btn()


func _update_lang_btn() -> void:
	_lang_btn.text = "Language: %s" % str(Lang.NAMES[Lang.code])


func _on_new() -> void:
	new_game_pressed.emit()


func _on_continue() -> void:
	continue_pressed.emit()


func _on_quit() -> void:
	if Game.main != null:
		Game.main._clear_run_flag()
	get_tree().quit()


## Called by the Updater when GitHub has a newer build than this one.
func show_update(build: int, url: String, notes: String) -> void:
	_update_url = url
	if _update_btn != null:
		return
	_update_btn = Ui.button("Update available (build %d): Download" % build, _on_update, 420.0, 18)
	_box.add_child(_update_btn)
	_box.move_child(_update_btn, 1)
	var tip := "Install it over this version: your save is kept." if OS.has_feature("android") else "Unzip it over this folder: your save is kept."
	if notes != "":
		tip = "New: %s\n%s" % [notes, tip]
	var l := Ui.label(tip, 13, Ui.MUTED, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(420.0, 0.0)
	_box.add_child(l)
	_box.move_child(l, 2)


func _on_update() -> void:
	if _update_url != "":
		OS.shell_open(_update_url)


func refresh() -> void:
	continue_btn.disabled = not Game.has_save()


func _process(delta: float) -> void:
	if visible:
		anim += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.3, 0.2))
	for i in 6:
		var r := 220.0 + float(i) * 140.0 + sin(anim * 0.6 + float(i)) * 12.0
		draw_circle(Vector2(size.x * 0.5, size.y * 1.15), r, Color(0.25, 0.45, 0.28, 0.12))
	var font := ThemeDB.fallback_font
	var cx := size.x * 0.5
	var top := size.y * 0.5 - 200.0
	draw_string_outline(font, Vector2(0.0, top + 70.0), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 76, 10, Color(0.1, 0.12, 0.1))
	draw_string(font, Vector2(0.0, top + 70.0), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 76, Color(1.0, 0.88, 0.45))
	draw_string(font, Vector2(0.0, top + 108.0), _version_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(0.85, 0.95, 0.85))
	for i in 3:
		var x := cx + (float(i) - 1.0) * 220.0
		var hop := absf(sin(anim * 3.0 + float(i) * 1.3)) * 14.0
		var base := Vector2(x, size.y - 70.0)
		DrawUtil.ellipse(self, base + Vector2(0.0, 6.0), 26.0, 8.0, Color(0.0, 0.0, 0.0, 0.25))
		var colors := [Color(0.56, 0.86, 0.45), Color(1.0, 0.55, 0.38), Color(0.56, 0.86, 0.45)]
		var c: Color = colors[i]
		DrawUtil.ellipse_outlined(self, base + Vector2(0.0, -18.0 - hop), 26.0, 22.0, c)
		DrawUtil.ellipse(self, base + Vector2(-8.0, -20.0 - hop), 3.0, 4.5, DrawUtil.OUTLINE)
		DrawUtil.ellipse(self, base + Vector2(8.0, -20.0 - hop), 3.0, 4.5, DrawUtil.OUTLINE)
