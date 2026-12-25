extends Node
## Player settings that aren't part of a save: sound, touch controls,
## vibration, tutorial hints. Stored in user://settings.cfg.

const PATH := "user://settings.cfg"
## Where the "Send feedback" button goes. It opens a pre-filled GitHub issue
## (needs the repo to be public). Swap in a Google Form link if you prefer.
const FEEDBACK_URL := "https://github.com/kerorodonk132/Evergrove/issues/new"

var music_on := true
var sounds_on := true
var music_volume := 0.8
var sfx_volume := 0.9
## Touch buttons: size multiplier and how solid they look.
var touch_scale := 1.0
var touch_opacity := 1.0
## Touch buttons on the left and the joystick on the right.
var touch_left := false
## Buttons you moved or resized yourself: action -> [x, y, size], where x
## and y are shares of the screen (0-1) and size multiplies Button size.
## "stick" is the joystick's resting place. Empty = the standard layout.
var touch_layout := {}
var vibration := true
var hints := true
## Accessibility: the screen shakes on big hits; text size (0 normal,
## 1 large, 2 larger); warnings in a colour-blind-safe amber with stripes.
var screen_shake := true
var text_size := 0
const TEXT_SCALES := [1.0, 1.2, 1.4]
const TEXT_NAMES := ["Normal", "Large", "Larger"]
var cb_warnings := false
## How your hero is drawn: "classic", or "floating" (hands and feet float
## beside the body, no arms or legs). A test look for now.
var hero_style := "classic"
var show_fps := false
## Windows / Linux: download new versions by itself (installed on restart).
var auto_update := true
## Frames per second the game draws at most: 0 = as fast as the screen.
## Phones default to 60: a 120 Hz screen otherwise draws twice as much for
## nothing, heating the phone and draining the battery.
var frame_rate := 60 if OS.has_feature("mobile") else 0
const FRAME_RATES := [60, 30, 0]
## "en", "id"... Empty until the player picks one: then the phone's or PC's
## language decides (see Lang).
var language := ""


func _ready() -> void:
	load_settings()
	apply_frame_rate()
	Lang.apply(language if language != "" else Lang.default_code())


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music_on = bool(cfg.get_value("audio", "music", music_on))
	sounds_on = bool(cfg.get_value("audio", "sounds", sounds_on))
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	touch_scale = clampf(float(cfg.get_value("touch", "scale", touch_scale)), 0.7, 1.5)
	touch_opacity = clampf(float(cfg.get_value("touch", "opacity", touch_opacity)), 0.4, 2.0)
	vibration = bool(cfg.get_value("touch", "vibration", vibration))
	touch_left = bool(cfg.get_value("touch", "left_handed", touch_left))
	var lay: Variant = cfg.get_value("touch", "layout", {})
	touch_layout = lay if lay is Dictionary else {}
	screen_shake = bool(cfg.get_value("access", "screen_shake", screen_shake))
	text_size = clampi(int(cfg.get_value("access", "text_size", text_size)), 0, TEXT_SCALES.size() - 1)
	cb_warnings = bool(cfg.get_value("access", "cb_warnings", cb_warnings))
	hero_style = str(cfg.get_value("look", "hero_style", hero_style))
	hints = bool(cfg.get_value("game", "hints", hints))
	show_fps = bool(cfg.get_value("game", "show_fps", show_fps))
	auto_update = bool(cfg.get_value("game", "auto_update", auto_update))
	frame_rate = int(cfg.get_value("game", "frame_rate", frame_rate))
	apply_frame_rate()
	language = str(cfg.get_value("game", "language", language))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("audio", "sounds", sounds_on)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("touch", "scale", touch_scale)
	cfg.set_value("touch", "opacity", touch_opacity)
	cfg.set_value("touch", "vibration", vibration)
	cfg.set_value("touch", "left_handed", touch_left)
	cfg.set_value("touch", "layout", touch_layout)
	cfg.set_value("access", "screen_shake", screen_shake)
	cfg.set_value("access", "text_size", text_size)
	cfg.set_value("access", "cb_warnings", cb_warnings)
	cfg.set_value("look", "hero_style", hero_style)
	cfg.set_value("game", "hints", hints)
	cfg.set_value("game", "show_fps", show_fps)
	cfg.set_value("game", "auto_update", auto_update)
	cfg.set_value("game", "frame_rate", frame_rate)
	cfg.set_value("game", "language", language)
	cfg.save(PATH)


## How much bigger text is drawn (Settings > Text size).
func text_mult() -> float:
	return float(TEXT_SCALES[clampi(text_size, 0, TEXT_SCALES.size() - 1)])


## [param px] font size grown by the text size setting.
func text_px(px: int) -> int:
	return int(roundf(float(px) * text_mult()))


## Switches to the next language and remembers it.
func next_language() -> void:
	language = Lang.next_code()
	Lang.apply(language)
	save_settings()


## A short buzz on phones when you get hit (if turned on).
func buzz(ms: int = 40) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


## Link for the "Send crash report" button: a pre-filled GitHub issue with
## the phone, the graphics chip and the game's last steps before it closed.
func apply_frame_rate() -> void:
	Engine.max_fps = frame_rate


func next_frame_rate() -> void:
	var i := FRAME_RATES.find(frame_rate)
	frame_rate = int(FRAME_RATES[(i + 1) % FRAME_RATES.size()])
	apply_frame_rate()
	save_settings()


func crash_report_link(trail: String, log_tail: String, exit_info: String = "") -> String:
	var errors := ErrorLog.summary(2, true)
	var body := "What were you doing when it closed?\n\n\n**Build %d, %s, %s**\n\nWhy Android closed it:\n```\n%s\n```\n\nLast steps:\n```\n%s\n```\n\nEnd of log:\n```\n%s\n```\n" % [
		Updater.read_local_build(), OS.get_name(), OS.get_model_name(), exit_info.left(1000) if exit_info != "" else "(not available)", trail.left(2000), log_tail.left(1000)]
	if errors != "":
		body += "\nErrors before (newest first):\n```\n%s\n```\n" % errors.left(800)
	return FEEDBACK_URL + "?title=" + "Crash report".uri_encode() + "&labels=crash&body=" + body.uri_encode()


## Link for the feedback button, pre-filled with the build and platform.
func feedback_link() -> String:
	var body := "Build: %d\nPlatform: %s\nJob / level: %s Lv %d\n\nWhat happened, or what would you change?\n" % [
		Updater.read_local_build(), OS.get_name(), Game.job_name(), Game.level]
	return FEEDBACK_URL + "?title=" + "Feedback: ".uri_encode() + "&body=" + body.uri_encode()
