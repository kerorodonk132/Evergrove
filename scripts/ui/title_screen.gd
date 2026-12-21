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
## The wooden signboard the buttons hang on (the logo sits above it).
var _board: PanelContainer
var _version_text := "Demo  ·  v0.24"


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
	spacer.custom_minimum_size = Vector2(0.0, 214.0)
	vb.add_child(spacer)
	# The buttons hang on a wooden signboard.
	_board = WoodBoard.new()
	_board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(_board)
	var buttons := Ui.vbox(12)
	_board.add_child(buttons)
	_box = buttons
	var b1 := Ui.button("New Game", _on_new, 280.0, 22)
	buttons.add_child(b1)
	continue_btn = Ui.button("Continue", _on_continue, 280.0, 22)
	buttons.add_child(continue_btn)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		buttons.add_child(Ui.button("Quit", _on_quit, 280.0, 22))
	_lang_btn = Ui.button("", _on_language, 280.0, 16)
	buttons.add_child(_lang_btn)
	_update_lang_btn()
	buttons.add_child(Ui.button("About & licenses", func(): about_pressed.emit(), 280.0, 16))
	var note := Ui.label("Free demo  ·  Free forever  ·  Nothing for sale that helps you win" if Game.demo else "Free forever  ·  Nothing for sale that helps you win", 14, Ui.CREAM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(note)
	vb.add_child(note)
	var rights := Ui.label(About.COPYRIGHT, 13, Color(0.88, 0.84, 0.76))
	rights.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(rights)
	vb.add_child(rights)
	refresh()
	b1.grab_focus.call_deferred()


func _outline(l: Label) -> void:
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 0.75))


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
	var w := size.x
	var h := size.y
	var horizon := h * 0.6
	# Dusk: deep blue overhead, warm gold at the horizon.
	draw_polygon(PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, horizon), Vector2(0.0, horizon)]),
		PackedColorArray([Color(0.13, 0.14, 0.33), Color(0.17, 0.15, 0.36), Color(0.98, 0.7, 0.45), Color(0.96, 0.62, 0.48)]))
	for i in 28:
		var sx := fmod(float(i) * 197.3, w)
		var sy := fmod(float(i) * 83.7, horizon * 0.45)
		var tw := 0.4 + 0.6 * absf(sin(anim * 1.3 + float(i)))
		draw_circle(Vector2(sx, sy), 1.2 + float(i % 3) * 0.5, Color(1.0, 0.97, 0.85, 0.7 * tw))
	# The setting sun's glow.
	var sun := Vector2(w * 0.42, horizon - 10.0)
	for i in 6:
		draw_circle(sun, 150.0 - float(i) * 22.0, Color(1.0, 0.82, 0.5, 0.06 + float(i) * 0.025))
	draw_circle(sun, 34.0, Color(1.0, 0.9, 0.62, 0.9))
	# Clouds drifting by.
	for i in 4:
		var cx := fmod(float(i) * 420.0 + anim * (8.0 + float(i) * 3.0), w + 300.0) - 150.0
		var cy := 70.0 + float(i % 2) * 60.0 + float(i) * 18.0
		for k in 4:
			draw_circle(Vector2(cx + float(k) * 34.0 - 50.0, cy - absf(float(k) - 1.5) * -6.0), 26.0 - absf(float(k) - 1.5) * 5.0, Color(1.0, 0.86, 0.8, 0.22))
	# Far mountains.
	_ridge(horizon, 90.0, 0.011, 1.7, Color(0.47, 0.38, 0.55))
	_ridge(horizon + 6.0, 55.0, 0.017, 0.4, Color(0.36, 0.31, 0.46))
	_draw_tower(Vector2(w * 0.76, horizon + 20.0), h * 0.5)
	# Rolling hills, and Tansybrook on the near one.
	_hill(horizon + 40.0, 36.0, 0.006, 0.0, Color(0.33, 0.47, 0.33))
	_draw_town(Vector2(w * 0.17, horizon + 58.0))
	_hill(horizon + 96.0, 30.0, 0.008, 2.0, Color(0.22, 0.36, 0.24))
	# Thistles in the foreground, nodding in the wind.
	for t in [[Vector2(w * 0.04, h + 6.0), 1.3], [Vector2(w * 0.1, h + 20.0), 0.95], [Vector2(w * 0.93, h + 10.0), 1.2], [Vector2(w * 0.985, h + 24.0), 0.85]]:
		_draw_thistle_plant(t[0], float(t[1]))
	# Thistle seeds floating across.
	for i in 30:
		var speed := 14.0 + float(i % 7) * 4.0
		var sx2 := fmod(float(i) * 151.0 + anim * speed, w + 60.0) - 30.0
		var sy2 := fmod(h * 0.95 - float(i) * 47.0 - anim * (6.0 + float(i % 5) * 2.0), h * 0.95) + sin(anim * 0.9 + float(i)) * 14.0
		_seed(Vector2(sx2, sy2), 0.7 + float(i % 4) * 0.15)
	# Mochis hopping on the near hill, clear of the sign and the small print.
	var spots := [w * 0.1, w * 0.2, w * 0.86]
	for i in 3:
		var x: float = spots[i]
		var hop := absf(sin(anim * 3.0 + float(i) * 1.3)) * 14.0
		var base := Vector2(x, h - 62.0)
		DrawUtil.ellipse(self, base + Vector2(0.0, 6.0), 26.0, 8.0, Color(0.0, 0.0, 0.0, 0.25))
		var colors := [Color(0.56, 0.86, 0.45), Color(1.0, 0.55, 0.38), Color(0.56, 0.86, 0.45)]
		var c: Color = colors[i]
		DrawUtil.ellipse_outlined(self, base + Vector2(0.0, -18.0 - hop), 26.0, 22.0, c)
		DrawUtil.ellipse(self, base + Vector2(-8.0, -20.0 - hop), 3.0, 4.5, DrawUtil.OUTLINE)
		DrawUtil.ellipse(self, base + Vector2(8.0, -20.0 - hop), 3.0, 4.5, DrawUtil.OUTLINE)
	_draw_logo()


## The logo above the signboard: a thistle emblem, the name, and a ribbon
## with the version.
func _draw_logo() -> void:
	if _board == null:
		return
	var top := _board.get_global_rect().position.y - get_global_rect().position.y
	var font := ThemeDB.fallback_font
	var base := top - 58.0
	_draw_thistle_head(Vector2(size.x * 0.5, base - 120.0), 1.25, sin(anim * 1.2) * 0.05)
	draw_string(font, Vector2(4.0, base + 5.0), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 80, Color(0.0, 0.0, 0.0, 0.35))
	draw_string_outline(font, Vector2(0.0, base), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 80, 16, Color(0.24, 0.12, 0.06))
	draw_string_outline(font, Vector2(0.0, base), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 80, 6, Color(0.62, 0.36, 0.1))
	draw_string(font, Vector2(0.0, base), "THISTLEWAKE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 80, Color(1.0, 0.86, 0.42))
	var vw := font.get_string_size(_version_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x + 60.0
	var rr := Rect2((size.x - vw) * 0.5, base + 12.0, vw, 28.0)
	Ui.draw_ribbon(self, rr, 1.0)
	draw_string(font, Vector2(rr.position.x, rr.position.y + 20.0), _version_text, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 17, Ui.INK)


func _ridge(y: float, height: float, freq: float, phase: float, c: Color) -> void:
	var pts := PackedVector2Array([Vector2(0.0, size.y)])
	var steps := 48
	for i in steps + 1:
		var x := size.x * float(i) / float(steps)
		var v := absf(sin(x * freq + phase)) * 0.7 + absf(sin(x * freq * 2.3 + phase * 2.0)) * 0.3
		pts.append(Vector2(x, y - height * v))
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, c)


func _hill(y: float, height: float, freq: float, phase: float, c: Color) -> void:
	var pts := PackedVector2Array([Vector2(0.0, size.y)])
	var steps := 40
	for i in steps + 1:
		var x := size.x * float(i) / float(steps)
		pts.append(Vector2(x, y - height * (0.5 + 0.5 * sin(x * freq + phase))))
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, c)


## The Nether Tower on the horizon: a dark spire with glowing violet windows.
func _draw_tower(base: Vector2, height: float) -> void:
	var dark := Color(0.17, 0.12, 0.24)
	var bw := 70.0
	var tw := 34.0
	var top := base - Vector2(0.0, height)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-bw * 0.5, 0.0), top + Vector2(-tw * 0.5, 30.0), top + Vector2(tw * 0.5, 30.0), base + Vector2(bw * 0.5, 0.0)]), dark)
	# Battlements and a spike on top.
	for i in 4:
		draw_rect(Rect2(top + Vector2(-tw * 0.5 - 4.0 + float(i) * 11.0, 18.0), Vector2(7.0, 14.0)), dark)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-8.0, 20.0), top + Vector2(0.0, -26.0), top + Vector2(8.0, 20.0)]), dark)
	var glow := 0.6 + 0.4 * sin(anim * 2.0)
	for i in 7:
		var f := float(i) / 7.0
		var wy := base.y - 30.0 - f * (height - 70.0)
		var half := lerpf(bw, tw, f) * 0.5 - 12.0
		var wx := base.x + (half * 0.5 if i % 2 == 0 else -half * 0.5)
		draw_rect(Rect2(wx - 3.0, wy - 6.0, 6.0, 10.0), Color(0.8, 0.5, 1.0, glow * (0.6 + 0.4 * float(i % 3) / 2.0)))
	# A violet aura swirling around the top.
	for i in 3:
		var a0 := anim * 0.8 + float(i) * TAU / 3.0
		draw_arc(top + Vector2(0.0, 4.0), 30.0 + float(i) * 9.0, a0, a0 + 1.6, 16, Color(0.75, 0.45, 1.0, 0.35 - float(i) * 0.08), 3.0, true)


## Tansybrook's roofs, warm windows and chimney smoke.
func _draw_town(at: Vector2) -> void:
	var houses := [[-90.0, 46.0, 34.0, Color(0.5, 0.25, 0.2)], [-30.0, 58.0, 44.0, Color(0.36, 0.3, 0.45)], [40.0, 50.0, 36.0, Color(0.55, 0.32, 0.18)], [96.0, 40.0, 30.0, Color(0.4, 0.28, 0.22)]]
	for hdef in houses:
		var x := at.x + float(hdef[0])
		var hw := float(hdef[1])
		var hh := float(hdef[2])
		var wall := Rect2(x - hw * 0.5, at.y - hh, hw, hh + 20.0)
		draw_rect(wall, Color(0.25, 0.2, 0.17))
		draw_colored_polygon(PackedVector2Array([Vector2(x - hw * 0.62, at.y - hh), Vector2(x, at.y - hh - hw * 0.55), Vector2(x + hw * 0.62, at.y - hh)]), hdef[3])
		var lit := 0.75 + 0.25 * sin(anim * 3.0 + x)
		draw_rect(Rect2(x - 7.0, at.y - hh * 0.6, 8.0, 9.0), Color(1.0, 0.82, 0.4, lit))
		draw_rect(Rect2(x + 6.0, at.y - hh * 0.6, 8.0, 9.0), Color(1.0, 0.82, 0.4, lit * 0.8))
		# Chimney smoke.
		var chim := Vector2(x + hw * 0.25, at.y - hh - hw * 0.3)
		draw_rect(Rect2(chim + Vector2(-4.0, -6.0), Vector2(8.0, 14.0)), Color(0.25, 0.2, 0.17))
		for k in 4:
			var f := fmod(anim * 0.35 + float(k) * 0.25 + x * 0.01, 1.0)
			draw_circle(chim + Vector2(f * 16.0 + sin(f * 6.0) * 4.0, -10.0 - f * 46.0), 4.0 + f * 7.0, Color(0.85, 0.82, 0.85, 0.32 * (1.0 - f)))


func _draw_thistle_plant(base: Vector2, k: float) -> void:
	var sway := sin(anim * 1.1 + base.x * 0.01) * 0.08
	var stem := Color(0.25, 0.42, 0.22)
	var tip := base + Vector2(sin(sway) * 120.0 * k, -130.0 * k)
	draw_line(base, tip, stem, 5.0 * k, true)
	for side in [-1.0, 1.0]:
		var at := base.lerp(tip, 0.45)
		var leaf := PackedVector2Array([at, at + Vector2(side * 34.0, -14.0) * k, at + Vector2(side * 22.0, -2.0) * k, at + Vector2(side * 40.0, 4.0) * k, at + Vector2(side * 14.0, 6.0) * k])
		draw_colored_polygon(leaf, stem.lightened(0.1))
	_draw_thistle_head(tip, k, sway)


## A thistle flower: a green spiky cup topped with a purple tuft.
func _draw_thistle_head(c: Vector2, k: float, sway: float) -> void:
	var cup := Color(0.3, 0.5, 0.28)
	for i in 7:
		var a := PI * 0.5 + (float(i) - 3.0) * 0.38 + sway
		draw_line(c + Vector2(0.0, 6.0) * k, c + Vector2(0.0, 6.0) * k + Vector2(cos(a), sin(a)) * 18.0 * k, cup, 2.0 * k, true)
	DrawUtil.ellipse(self, c + Vector2(0.0, 6.0) * k, 13.0 * k, 11.0 * k, cup)
	for i in 11:
		var a := -PI * 0.5 + (float(i) - 5.0) * 0.17 + sway
		var length := (20.0 + 4.0 * float(i % 2)) * k
		draw_line(c, c + Vector2(cos(a), sin(a)) * length, Color(0.72, 0.38, 0.86), 3.5 * k, true)
		draw_circle(c + Vector2(cos(a), sin(a)) * length, 2.2 * k, Color(0.86, 0.55, 0.98))
	DrawUtil.ellipse(self, c + Vector2(0.0, -2.0) * k, 11.0 * k, 6.0 * k, Color(0.62, 0.3, 0.75))


## A floating thistle seed: a dot with a fluffy crown.
func _seed(p: Vector2, k: float) -> void:
	var c := Color(1.0, 0.98, 0.92, 0.75)
	for i in 6:
		var a := -PI * 0.5 + (float(i) - 2.5) * 0.4 + sin(anim + p.x) * 0.1
		draw_line(p, p + Vector2(cos(a), sin(a)) * 9.0 * k, c, 1.0, true)
	draw_circle(p + Vector2(0.0, 3.0) * k, 1.6 * k, Color(0.55, 0.45, 0.35, 0.9))


## The signboard the title buttons hang on: wood with grain, nails and a
## gold edge.
class WoodBoard extends PanelContainer:
	func _ready() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Ui.WOOD
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(3)
		sb.border_color = Ui.WOOD_DARK
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0.0, 5.0)
		sb.content_margin_left = 22.0
		sb.content_margin_right = 22.0
		sb.content_margin_top = 20.0
		sb.content_margin_bottom = 20.0
		add_theme_stylebox_override("panel", sb)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		for i in 7:
			var y := 10.0 + float(i) * (size.y - 20.0) / 6.0
			draw_line(Vector2(10.0, y), Vector2(size.x - 10.0, y + 2.0), Color(0.32, 0.19, 0.09, 0.4), 1.0)
		draw_rect(r.grow(-7.0), Color(Ui.GOLD.r, Ui.GOLD.g, Ui.GOLD.b, 0.55), false, 1.5)
		for c in [Vector2(14.0, 14.0), Vector2(size.x - 14.0, 14.0), Vector2(14.0, size.y - 14.0), Vector2(size.x - 14.0, size.y - 14.0)]:
			draw_circle(c, 4.0, Color(0.7, 0.62, 0.5))
			draw_circle(c, 2.0, Color(0.35, 0.3, 0.26))
