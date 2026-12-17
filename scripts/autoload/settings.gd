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
var vibration := true
var hints := true
var show_fps := false
## Windows / Linux: download new versions by itself (installed on restart).
var auto_update := true
## "en", "id"... Empty until the player picks one: then the phone's or PC's
## language decides (see Lang).
var language := ""


func _ready() -> void:
	load_settings()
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
	hints = bool(cfg.get_value("game", "hints", hints))
	show_fps = bool(cfg.get_value("game", "show_fps", show_fps))
	auto_update = bool(cfg.get_value("game", "auto_update", auto_update))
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
	cfg.set_value("game", "hints", hints)
	cfg.set_value("game", "show_fps", show_fps)
	cfg.set_value("game", "auto_update", auto_update)
	cfg.set_value("game", "language", language)
	cfg.save(PATH)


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
func crash_report_link(trail: String, log_tail: String) -> String:
	var body := "What were you doing when it closed?\n\n\n**Build %d, %s, %s**\n\nLast steps:\n```\n%s\n```\n\nEnd of log:\n```\n%s\n```\n" % [
		Updater.read_local_build(), OS.get_name(), OS.get_model_name(), trail.left(2600), log_tail.left(1400)]
	return FEEDBACK_URL + "?title=" + "Crash report".uri_encode() + "&labels=crash&body=" + body.uri_encode()


## Link for the feedback button, pre-filled with the build and platform.
func feedback_link() -> String:
	var body := "Build: %d\nPlatform: %s\nJob / level: %s Lv %d\n\nWhat happened, or what would you change?\n" % [
		Updater.read_local_build(), OS.get_name(), Game.job_name(), Game.level]
	return FEEDBACK_URL + "?title=" + "Feedback: ".uri_encode() + "&body=" + body.uri_encode()
