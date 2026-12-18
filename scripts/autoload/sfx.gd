extends Node
## Sound effects and music. Every sound is made by tools/make_audio.py and
## stored in assets/audio/*.pcm as raw 16-bit mono audio at 22050 Hz.
## Call Sfx.play("hit") anywhere; Sfx.play_music("field") switches tracks.

const RATE := 22050
const SOUNDS := [
	"hit", "crit", "hurt", "pop", "dodge", "swing", "magic", "bow", "heal",
	"levelup", "potion", "coin", "pickup", "portal", "click", "fanfare", "down",
	"chirp", "cluck", "flutter", "clink",
]
const TRACKS := ["town", "field", "battle"]
const SFX_DB := -5.0
const MUSIC_DB := -13.0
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
	add_child(_music)
	_music.finished.connect(_on_music_finished)
	apply_volumes()


func _load(sound_name: String, _loop: bool) -> AudioStreamWAV:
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
	# Music isn't looped by the engine: phones crashed in the places playing
	# the town music, at moments matching its loop point, so the track just
	# plays to the end and _on_music_finished starts it again.
	return s


## Plays a sound once. [param jitter] randomly shifts the pitch a little so
## repeated hits don't sound identical. The same sound can't stack more than
## once every 45 ms, so a big group of hits doesn't turn into noise.
func play(sound_name: String, jitter: float = 0.0, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not Settings.sounds_on or Settings.sfx_volume <= 0.01:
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
	p.volume_db = SFX_DB + volume_db + linear_to_db(Settings.sfx_volume)
	p.play()


## The track ended: start it again from the top.
func _on_music_finished() -> void:
	if current_track == "" or not Settings.music_on:
		return
	CrashTrail.note("music: %s from the top" % current_track)
	_music.play()


func play_music(track: String) -> void:
	if track == current_track and _music.playing:
		return
	current_track = track
	if not Settings.music_on:
		_music.stop()
		return
	var s: AudioStreamWAV = _streams.get(track)
	if s == null:
		return
	_music.stream = s
	_music.play()


## How many sound effects are playing right now (for crash reports).
func playing_count() -> int:
	var n := 0
	for p in _players:
		if p.playing:
			n += 1
	return n


## Tower biomes play the battle music higher or lower (1.0 = normal).
func set_music_pitch(p: float) -> void:
	_music.pitch_scale = clampf(p, 0.5, 2.0)


## Which music each map uses.
func track_for_map(map_id: String) -> String:
	if map_id == "town":
		return "town"
	if map_id == "tower" or map_id == "grove":
		return "battle"
	return "field"


## Music volume follows the Settings slider (0 = silent).
func apply_volumes() -> void:
	_music.volume_db = MUSIC_DB + linear_to_db(maxf(0.001, Settings.music_volume))


func set_music_on(on: bool) -> void:
	Settings.music_on = on
	if on:
		var t := current_track
		current_track = ""
		play_music(t)
	else:
		_music.stop()
	Settings.save_settings()


func set_sounds_on(on: bool) -> void:
	Settings.sounds_on = on
	Settings.save_settings()
