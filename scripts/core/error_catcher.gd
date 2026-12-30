class_name ErrorCatcher
extends Logger
## Writes every engine and script error (and the first warnings) into the
## crash trail the moment it happens (see CrashTrail), so a crash report shows
## what went wrong just before, even on phones, where Godot's own log files
## can't be read back. Errors also go to ErrorLog with their script call chain
## (kept between sessions, Settings > Error log), so bugs that don't crash
## the game get caught too. Godot calls this from any thread.

const MAX_ERRORS := 40
const MAX_WARNINGS := 10
const KINDS := ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"]

var _lock := Mutex.new()
var _errors := 0
var _warnings := 0
## How many times Godot has called this (for the smoke test).
static var calls := 0


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	_lock.lock()
	calls += 1
	var keep := false
	if error_type == ERROR_TYPE_WARNING:
		_warnings += 1
		keep = _warnings <= MAX_WARNINGS
	else:
		_errors += 1
		keep = _errors <= MAX_ERRORS
	_lock.unlock()
	if not keep:
		return
	var what := rationale if rationale != "" else code
	var kind := str(KINDS[clampi(error_type, 0, 3)])
	CrashTrail.note("%s: %s (%s:%d %s)" % [kind, what.left(180), file.get_file(), line, function])
	if error_type == ERROR_TYPE_WARNING:
		return
	# The script call chain: where it happened and what called that.
	var stack: Array = []
	for bt in script_backtraces:
		if bt == null or bt.is_empty():
			continue
		for i in mini(bt.get_frame_count(), ErrorLog.MAX_FRAMES):
			stack.append("%s:%d %s()" % [bt.get_frame_file(i).get_file(), bt.get_frame_line(i), bt.get_frame_function(i)])
	if not stack.is_empty():
		CrashTrail.note("  called from: " + " <- ".join(stack.slice(0, 4)))
	ErrorLog.report(kind, what, file, line, function, stack)


func _log_message(_message: String, _error: bool) -> void:
	pass
