extends Node
## Sound effects and music. Every sound is made by tools/make_audio.py and
## stored in assets/audio/*.pcm as raw 16-bit mono audio at 22050 Hz.
## Call Sfx.play("hit") anywhere; Sfx.play_music("field") switches tracks.

const RATE := 22050
const SOUNDS := [
	"hit", "crit", "hurt", "pop", "dodge", "swing", "magic", "bow", "heal",
	"levelup", "potion", "coin", "pickup", "portal", "click", "fanfare", "down",
]
const TRACKS := ["town", "field", "battle"]
const SFX_DB := -5.0
const MUSIC_DB := -13.0
const SETTINGS_PATH := "user://settings.cfg"

var music_on := true
var sounds_on := true
var current_track := ""
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played := {}
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SOUNDS:
		_streams[n] = _load(str(n), false)
	for n in TRACKS:
		_streams[n] = _load(str(n), true)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	_load_settings()


func _load(sound_name: String, loop: bool) -> AudioStreamWAV:
	var path := "res://assets/audio/%s.pcm" % sound_name
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = bytes.size() / 2
	return s


## Plays a sound once. [param jitter] randomly shifts the pitch a little so
## repeated hits don't sound identical. The same sound can't stack more than
## once every 45 ms, so a big group of hits doesn't turn into noise.
func play(sound_name: String, jitter: float = 0.0, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sounds_on:
		return
	var s: AudioStreamWAV = _streams.get(sound_name)
	if s == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound_name, -1000)) < 45:
		return
	_last_played[sound_name] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.pitch_scale = pitch * (1.0 + randf_range(-jitter, jitter))
	p.volume_db = SFX_DB + volume_db
	p.play()


func play_music(track: String) -> void:
	if track == current_track and _music.playing:
		return
	current_track = track
	if not music_on:
		_music.stop()
		return
	var s: AudioStreamWAV = _streams.get(track)
	if s == null:
		return
	_music.stream = s
	_music.play()


## Which music each map uses.
func track_for_map(map_id: String) -> String:
	if map_id == "town":
		return "town"
	if map_id == "tower" or map_id == "grove":
		return "battle"
	return "field"


func set_music_on(on: bool) -> void:
	music_on = on
	if on:
		var t := current_track
		current_track = ""
		play_music(t)
	else:
		_music.stop()
	_save_settings()


func set_sounds_on(on: bool) -> void:
	sounds_on = on
	_save_settings()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_on = bool(cfg.get_value("audio", "music", true))
		sounds_on = bool(cfg.get_value("audio", "sounds", true))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("audio", "sounds", sounds_on)
	cfg.save(SETTINGS_PATH)
