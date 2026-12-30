class_name Cinema
extends CanvasLayer
## A short scene on the floor itself, with no loading: black bars slide in,
## the camera turns to [member focus], the lines play as subtitles in the
## bottom bar, then everything slides away again. A tap, a click or any
## button skips it. Used for the hooded figure in the tower (Main._hooded_scene)
## and, without the bars, for his quick rescue on floor 15.

const BAR := 78.0
const SLIDE := 0.4
## How far the camera turns towards the focus (a share of the way, capped).
const TURN := 0.55
const TURN_MAX := 300.0

## With bars: the game waits and the camera turns. Without: just subtitles.
var bars := true
var skipped := false
var _top: ColorRect
var _bottom: ColorRect
var _speaker: Label
var _line: Label
var _hint: Label
var _cam: Camera2D
var _look := Vector2.ZERO


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_top = ColorRect.new()
	_top.color = Color.BLACK
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.anchor_right = 1.0
	add_child(_top)
	_bottom = ColorRect.new()
	_bottom.color = Color(0.0, 0.0, 0.0, 1.0 if bars else 0.55)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.anchor_top = 1.0
	_bottom.anchor_bottom = 1.0
	_bottom.anchor_right = 1.0
	add_child(_bottom)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(vb)
	_speaker = Ui.label("", 15, Color(0.72, 0.68, 0.95))
	_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_speaker)
	_line = Ui.label("", 22, Color(0.95, 0.94, 1.0))
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_line)
	_hint = Ui.label(Story.SKIP_HINT, 13, Color(1.0, 1.0, 1.0, 0.45))
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.offset_left = -150.0
	_hint.offset_right = -16.0
	_hint.offset_top = 10.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.visible = bars
	add_child(_hint)
	_speaker.modulate.a = 0.0
	_line.modulate.a = 0.0


## Plays [param lines] ([speaker, text] each) looking at [param focus].
func run(player: Player, focus: Vector2, lines: Array) -> void:
	if bars and player != null and is_instance_valid(player):
		_cam = player.camera
		var turn := (focus - player.global_position) * TURN
		if turn.length() > TURN_MAX:
			turn = turn.normalized() * TURN_MAX
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "_look", turn, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var h := BAR if bars else 70.0
	var slide := create_tween().set_parallel(true)
	slide.tween_property(_top, "offset_bottom", BAR if bars else 0.0, SLIDE).set_trans(Tween.TRANS_SINE)
	slide.tween_property(_bottom, "offset_top", -h, SLIDE).set_trans(Tween.TRANS_SINE)
	await _hold(0.7 if bars else 0.2)
	for l in lines:
		if skipped:
			break
		var page: Array = l
		_speaker.text = Story.named(str(page[0]))
		_line.text = Story.named(str(page[1]))
		var show := create_tween().set_parallel(true)
		show.tween_property(_speaker, "modulate:a", 1.0, 0.25)
		show.tween_property(_line, "modulate:a", 1.0, 0.25)
		await _hold(clampf(1.4 + float(_line.text.length()) / 20.0, 2.0, 4.2))
		var hide := create_tween().set_parallel(true)
		hide.tween_property(_speaker, "modulate:a", 0.0, 0.2)
		hide.tween_property(_line, "modulate:a", 0.0, 0.2)
		await _hold(0.25)
	_speaker.text = ""
	_line.text = ""
	var back := create_tween().set_parallel(true)
	back.tween_property(_top, "offset_bottom", 0.0, SLIDE).set_trans(Tween.TRANS_SINE)
	back.tween_property(_bottom, "offset_top", 0.0, SLIDE).set_trans(Tween.TRANS_SINE)
	if _cam != null:
		back.tween_property(self, "_look", Vector2.ZERO, 0.6).set_trans(Tween.TRANS_SINE)
	await back.finished
	if _cam != null and is_instance_valid(_cam):
		_cam.offset = Vector2.ZERO
	queue_free()


## Waits [param t] seconds of real time, or until skipped.
func _hold(t: float) -> void:
	var left := t
	while left > 0.0 and not skipped:
		await get_tree().process_frame
		left -= get_process_delta_time() / maxf(0.01, Engine.time_scale)


func _process(_delta: float) -> void:
	if _cam != null and is_instance_valid(_cam):
		_cam.offset = _look


func _input(event: InputEvent) -> void:
	if skipped or not bars:
		return
	var press := false
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		press = event.is_pressed()
	elif event is InputEventKey or event is InputEventJoypadButton:
		press = event.is_pressed() and not event.is_echo()
	if press:
		skipped = true
		get_viewport().set_input_as_handled()
