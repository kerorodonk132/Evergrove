class_name CrashTrail
extends RefCounted
## A small "flight recorder" for crashes on phones.
##
## When Android kills the game outright (a crash inside the engine or the
## graphics driver), Godot's own log loses its last lines, because they were
## still waiting in memory. So every important step also writes one line to
## user://trail.txt and pushes it to disk straight away. On the next launch
## the "closed unexpectedly" message shows the end of that trail, and the
## Send crash report button puts it in a pre-filled GitHub issue.
##
## Keep notes to real steps (map changes, dialog choices, party changes, the
## first frames after something new appears), not every frame.

const PATH := "user://trail.txt"
const PREV_PATH := "user://trail_prev.txt"
## Start a fresh file after this many lines so it never grows big.
const MAX_LINES := 300

static var _file: FileAccess = null
static var _lines := 0
static var _header := ""
## Errors can be noted from other threads (see ErrorCatcher).
static var _lock := Mutex.new()


## Call once when the game starts. The previous session's trail is kept as
## trail_prev.txt for the crash message.
static func begin(header: String) -> void:
	if FileAccess.file_exists(PATH):
		var old := FileAccess.get_file_as_string(PATH)
		var f := FileAccess.open(PREV_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(old)
			f.close()
	_header = header
	_open()


static func _open() -> void:
	_file = FileAccess.open(PATH, FileAccess.WRITE)
	_lines = 0
	if _file != null:
		_file.store_line(_header)
		_file.flush()


## Write one step and push it to disk immediately.
static func note(msg: String) -> void:
	_lock.lock()
	if _file != null and _lines >= MAX_LINES:
		_open()
	if _file != null:
		_file.store_line("%8.2f  %s" % [float(Time.get_ticks_msec()) / 1000.0, msg])
		_file.flush()
		_lines += 1
	_lock.unlock()
	_lines += 1


## The first line and the last [param count] steps of the previous session.
static func previous_tail(count: int) -> String:
	if not FileAccess.file_exists(PREV_PATH):
		return ""
	var lines := FileAccess.get_file_as_string(PREV_PATH).strip_edges().split("\n")
	if lines.is_empty():
		return ""
	var out: Array = [lines[0].strip_edges()]
	var start := maxi(1, lines.size() - count)
	if start > 1:
		out.append("...")
	for i in range(start, lines.size()):
		out.append(lines[i].strip_edges().left(110))
	return "\n".join(out)


## The last [param count] steps of this session (for error reports).
static func recent_tail(count: int) -> String:
	if not FileAccess.file_exists(PATH):
		return ""
	var lines := FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	var out: Array = []
	for i in range(maxi(0, lines.size() - count), lines.size()):
		out.append(lines[i].strip_edges().left(140))
	return "\n".join(out)


## A status line: where you are and how the game is holding up (frame rate,
## nodes, objects, memory). Main writes one every HEARTBEAT seconds, so a
## crash report shows when and where it happened, and whether something was
## piling up before it.
const HEARTBEAT := 30.0


static func status(where: String) -> String:
	# Memory: the engine's counter (debug builds), or Android's count on phones.
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	if mem <= 0.0 and OS.has_feature("android"):
		var phone = android_memory_mb()
		if typeof(phone) == TYPE_INT:
			mem = float(phone)
	return "alive: %s | %d fps | nodes %d (orphans %d) | objects %d | mem %.0f MB | video %.0f MB | music %s | sounds %d" % [
		where, int(Performance.get_monitor(Performance.TIME_FPS)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		mem, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Sfx.current_track, Sfx.playing_count()]


## Device details for the first line: which phone and graphics chip.
static func device_header(build: int) -> String:
	return "Build %d | %s %s | %s | GPU: %s %s | %s" % [
		build, OS.get_name(), OS.get_version(), OS.get_model_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version()]


# ---------------------------------------------------------------- Android

## What Android says ended the game's last runs (Android 11 and newer keeps
## this for every app): the reason, when, how much memory the game had, and
## for a crash the libraries in the crash dump (a graphics driver there means
## a phone-specific graphics bug), or for "not responding" what the game was
## doing. Empty anywhere else, or if Android won't say.
const EXIT_REASONS := {
	0: "unknown", 1: "the game quit by itself", 2: "killed by a signal",
	3: "phone ran low on memory", 4: "crash (Java)", 5: "crash (native code)",
	6: "not responding (ANR)", 7: "failed to start", 8: "a permission changed",
	9: "used too many resources", 10: "user request", 11: "user stopped it",
	12: "something it needed stopped", 13: "other", 14: "frozen by Android",
	15: "app state changed", 16: "app updated",
}


static func android_exits(count: int = 2) -> String:
	if not OS.has_feature("android"):
		return ""
	# Each step says where it stopped, so a report shows why if Android won't tell.
	if not Engine.has_singleton("AndroidRuntime"):
		return "Android: (no AndroidRuntime)"
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return "Android: (no activity)" + _java_error()
	var manager = activity.getSystemService("activity")
	if manager == null:
		return "Android: (no ActivityManager)" + _java_error()
	var list = manager.getHistoricalProcessExitReasons(str(activity.getPackageName()), 0, count)
	if list == null:
		return "Android: (no exit history)" + _java_error()
	var n := int(list.size())
	if n == 0:
		return "Android: (no closes on record)"
	var out: Array = []
	for i in n:
		var info = list.get(i)
		if info == null:
			continue
		var reason := int(info.getReason())
		var when := Time.get_datetime_string_from_unix_time(int(info.getTimestamp()) / 1000, true)
		var line := "Android: %s [%d], status %d, %s UTC, memory %d MB" % [
			str(EXIT_REASONS.get(reason, "?")), reason, int(info.getStatus()), when, int(info.getPss()) / 1024]
		var desc = info.getDescription()
		if desc != null and str(desc) != "":
			line += ", " + str(desc).left(160)
		out.append(line)
		if reason == 5 or reason == 6:
			var trace := _read_trace(info, 32768)
			for t in (_anr_lines(trace) if reason == 6 else _crash_libs(trace)):
				out.append("  " + str(t))
	return "\n".join(out)


static func _java_error() -> String:
	var e = JavaClassWrapper.get_exception()
	return " " + str(e) if e != null else ""


## The game's memory as Android counts it (PSS), in MB; -1 if unknown. The
## engine's own memory counter is empty in release builds.
static func android_memory_mb() -> int:
	if not OS.has_feature("android"):
		return -1
	var dbg = JavaClassWrapper.wrap("android.os.Debug")
	if dbg == null:
		return -1
	return int(dbg.getPss()) / 1024


static func _read_trace(info, cap: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	var stream = info.getTraceInputStream()
	if stream == null:
		return bytes
	while bytes.size() < cap:
		var b := int(stream.read())
		if b < 0:
			break
		bytes.append(b)
	stream.close()
	return bytes


## A native crash dump is binary: pull out the readable bits that name the
## library it died in, the signal and any abort message.
static func _crash_libs(bytes: PackedByteArray) -> Array:
	var found: Array = []
	var run := PackedByteArray()
	for i in bytes.size() + 1:
		var b := bytes[i] if i < bytes.size() else 0
		if b >= 32 and b < 127:
			run.append(b)
			continue
		if run.size() >= 6:
			var txt := run.get_string_from_ascii()
			var low := txt.to_lower()
			if (low.contains(".so") or low.contains("abort") or low.contains("sig") or low.contains("cause")) and not found.has(txt):
				found.append(txt.left(100))
				if found.size() >= 8:
					break
		run = PackedByteArray()
	return found


## "Not responding": what the game's main thread was doing.
static func _anr_lines(bytes: PackedByteArray) -> Array:
	var lines := bytes.get_string_from_utf8().split("\n")
	for i in lines.size():
		if lines[i].begins_with("\"main\""):
			var out: Array = []
			for j in range(i, mini(i + 10, lines.size())):
				out.append(lines[j].strip_edges().left(100))
			return out
	return []
