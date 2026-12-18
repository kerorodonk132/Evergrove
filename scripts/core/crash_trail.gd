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
	if _file == null:
		return
	if _lines >= MAX_LINES:
		_open()
		if _file == null:
			return
	_file.store_line("%8.2f  %s" % [float(Time.get_ticks_msec()) / 1000.0, msg])
	_file.flush()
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


## A status line: where you are and how the game is holding up (frame rate,
## nodes, objects, memory). Main writes one every HEARTBEAT seconds, so a
## crash report shows when and where it happened, and whether something was
## piling up before it.
const HEARTBEAT := 30.0


static func status(where: String) -> String:
	return "alive: %s | %d fps | nodes %d (orphans %d) | objects %d | mem %.0f MB | video %.0f MB" % [
		where, int(Performance.get_monitor(Performance.TIME_FPS)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]


## Device details for the first line: which phone and graphics chip.
static func device_header(build: int) -> String:
	return "Build %d | %s %s | %s | GPU: %s %s | %s" % [
		build, OS.get_name(), OS.get_version(), OS.get_model_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version()]
