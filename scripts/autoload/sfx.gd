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
## Music is fed to the phone's audio by the game itself, a little at a time,
## as one endless stream. On a Galaxy S25 Ultra the game was killed while
## music played (at the moments a track ended and started over), and with
## music off it ran fine; fed this way, a track never ends or loops inside the
## engine.
const MUSIC_BUFFER := 0.5
var _raw := {}
var _gen: AudioStreamGenerator
var _feed: AudioStreamGeneratorPlayback
var _track_bytes := PackedByteArray()
var _pos := 0
## How many times the music has gone round (for crash reports).
var music_loops := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SOUNDS:
		_streams[n] = _load(str(n), false)
	for n in TRACKS:
		_streams[n] = _load(str(n), true)
		var path := "res://assets/audio/%s.pcm" % str(n)
		_raw[n] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_gen = AudioStreamGenerator.new()
	_gen.mix_rate = RATE
	_gen.buffer_length = MUSIC_BUFFER
	_music.stream = _gen
	add_child(_music)
	_music.finished.connect(_on_music_finished)
	apply_volumes()


func _process(_delta: float) -> void:
	_feed_music()


## Tops up the music stream with the next bit of the track, going round to
## the start seamlessly.
func _feed_music() -> void:
	if _feed == null or _track_bytes.size() < 4 or not _music.playing:
		return
	var n := _feed.get_frames_available()
	if n <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	var end := _track_bytes.size() - 1
	var wrapped := false
	for i in n:
		var v := float(_track_bytes.decode_s16(_pos)) / 32768.0
		buf[i] = Vector2(v, v)
		_pos += 2
		if _pos >= end:
			_pos = 0
			wrapped = true
	_feed.push_buffer(buf)
	if wrapped:
		music_loops += 1
		CrashTrail.note("music: %s round again (%d)" % [current_track, music_loops])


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


## The stream stopped (it shouldn't): start the track again from the top.
func _on_music_finished() -> void:
	if current_track == "" or not Settings.music_on:
		return
	CrashTrail.note("music: %s from the top" % current_track)
	_pos = 0
	_start_feed()


func play_music(track: String) -> void:
	if track == current_track and _music.playing:
		return
	current_track = track
	if not Settings.music_on:
		_stop_music()
		return
	var b: PackedByteArray = _raw.get(track, PackedByteArray())
	if b.size() < 4:
		return
	_track_bytes = b
	_pos = 0
	_start_feed()


## A fresh, empty stream for the track (a playing one can't be emptied, so
## switching tracks starts a new one).
func _start_feed() -> void:
	_music.stop()
	_music.play()
	_feed = _music.get_stream_playback() as AudioStreamGeneratorPlayback
	_feed_music()


func _stop_music() -> void:
	_music.stop()
	_feed = null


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
		_stop_music()
	Settings.save_settings()


func set_sounds_on(on: bool) -> void:
	Settings.sounds_on = on
	Settings.save_settings()
