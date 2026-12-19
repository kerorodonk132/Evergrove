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
var _version_text := "Demo  ·  v0.21"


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
	var note := Ui.label("Free demo  ·  Free forever  ·  Nothing for sale that helps you win" if Game.demo else "Free forever  ·  Nothing for sale that helps you win", 14, Ui.MUTED)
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


## The Updater (Main sets it): on Windows and Linux it can install updates.
var updater: Updater = null
var _update_build := 0
var _update_tip: Label = null


## Called by the Updater when GitHub has a newer build than this one.
## Windows / Linux: it downloads by itself (unless auto-update is off) and
## then offers "Restart to update". Android: tap to download, then "Install
## update" opens Android's installer.
func show_update(build: int, url: String, notes: String) -> void:
	_update_url = url
	_update_build = build
	if _update_btn != null:
		return
	var self_update := updater != null and Updater.can_self_update()
	_update_btn = Ui.button("", _on_update, 420.0, 18)
	_box.add_child(_update_btn)
	_box.move_child(_update_btn, 1)
	var tip := "Install it over this version: your save is kept." if OS.has_feature("android") else "Unzip it over this folder: your save is kept."
	if self_update:
		tip = "Your save is kept."
	if notes != "":
		tip = "New: %s\n%s" % [notes, tip]
	_update_tip = Ui.label(tip, 13, Ui.MUTED, true)
	_update_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_tip.custom_minimum_size = Vector2(420.0, 0.0)
	_box.add_child(_update_tip)
	_box.move_child(_update_tip, 2)
	if self_update:
		updater.download_progress.connect(_on_update_progress)
		updater.download_finished.connect(_on_update_downloaded)
		updater.install_step.connect(_on_install_step)
		# On Android the player starts the download (it's big, and may be on mobile data).
		if Settings.auto_update and not OS.has_feature("android"):
			updater.start_download()
	_show_update_state()


func _show_update_state() -> void:
	if _update_btn == null:
		return
	var self_update := updater != null and Updater.can_self_update()
	_update_btn.disabled = false
	if not self_update or updater.state == "failed":
		_update_btn.text = "Update available (build %d): Download" % _update_build
	elif updater.state == "downloading":
		_update_btn.text = "Downloading update (build %d)..." % _update_build
		_update_btn.disabled = true
	elif updater.state == "ready" and OS.has_feature("android"):
		_update_btn.text = "Install update (build %d)" % _update_build
	elif updater.state == "ready":
		_update_btn.text = "Restart to update (build %d)" % _update_build
	elif OS.has_feature("android") and updater.download_size > 0:
		_update_btn.text = "Update available (build %d, %d MB): Download" % [_update_build, maxi(1, roundi(updater.download_size / 1048576.0))]
	elif OS.has_feature("android"):
		_update_btn.text = "Update available (build %d): Download" % _update_build
	else:
		_update_btn.text = "Update available (build %d): Install" % _update_build


func _on_update_progress(frac: float) -> void:
	if _update_btn != null:
		_update_btn.text = "Downloading update (build %d)...  %d%%" % [_update_build, int(frac * 100.0)]


func _on_update_downloaded(ok: bool, _reason: String) -> void:
	_show_update_state()
	if not ok and _update_tip != null:
		_update_tip.text = "The update couldn't download by itself. Press the button to get it in your browser."


func _on_install_step(step: String) -> void:
	_show_update_state()
	if _update_tip == null:
		return
	match step:
		"permission":
			_update_tip.text = "Android needs your OK first: turn on \"Allow from this source\" for Thistlewake, then come back."
		"installer":
			_update_tip.text = "Tap Update in Android's installer. Your save is kept."
		"blocked":
			_update_tip.text = "Installs from Thistlewake are still off. Tap Install to try again."
		"failed":
			_update_tip.text = "Android's installer wouldn't open. Press the button to get the update in your browser."
			updater.state = "failed"
			_show_update_state()


func _on_update() -> void:
	var self_update := updater != null and Updater.can_self_update()
	if self_update and updater.state == "ready" and OS.has_feature("android"):
		if Game.main != null:
			Game.main._clear_run_flag()
		updater.install_android()
	elif self_update and updater.state == "ready":
		if Game.main != null:
			Game.main._clear_run_flag()
		updater.install_and_restart()
	elif self_update and updater.state == "idle":
		updater.start_download()
		_show_update_state()
	elif _update_url != "":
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
	var top := size.y * 0.5 - 200.0
	draw_string_outline(font, Vector2(0.0, top + 70.0), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 76, 10, Color(0.1, 0.12, 0.1))
	draw_string(font, Vector2(0.0, top + 70.0), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 76, Color(1.0, 0.88, 0.45))
	draw_string(font, Vector2(0.0, top + 108.0), _version_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(0.85, 0.95, 0.85))
	# Off to the sides, clear of the buttons and the copyright line.
	var spots := [size.x * 0.1, size.x * 0.2, size.x * 0.88]
	for i in 3:
		var x: float = spots[i]
		var hop := absf(sin(anim * 3.0 + float(i) * 1.3)) * 14.0
		var base := Vector2(x, size.y - 70.0)
		DrawUtil.ellipse(self, base + Vector2(0.0, 6.0), 26.0, 8.0, Color(0.0, 0.0, 0.0, 0.25))
		var colors := [Color(0.56, 0.86, 0.45), Color(1.0, 0.55, 0.38), Color(0.56, 0.86, 0.45)]
		var c: Color = colors[i]
		DrawUtil.ellipse_outlined(self, base + Vector2(0.0, -18.0 - hop), 26.0, 22.0, c)
		DrawUtil.ellipse(self, base + Vector2(-8.0, -20.0 - hop), 3.0, 4.5, DrawUtil.OUTLINE)
		DrawUtil.ellipse(self, base + Vector2(8.0, -20.0 - hop), 3.0, 4.5, DrawUtil.OUTLINE)
