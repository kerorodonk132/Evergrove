class_name ErrorCatcher
extends Logger
## Writes every engine and script error (and the first warnings) into the
## crash trail the moment it happens (see CrashTrail), so a crash report shows
## what went wrong just before, even on phones, where Godot's own log files
## can't be read back. Godot calls this from any thread.

const MAX_ERRORS := 40
const MAX_WARNINGS := 10
const KINDS := ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"]

var _lock := Mutex.new()
var _errors := 0
var _warnings := 0
## How many times Godot has called this (for the smoke test).
static var calls := 0


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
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
	CrashTrail.note("%s: %s (%s:%d %s)" % [KINDS[clampi(error_type, 0, 3)], what.left(180), file.get_file(), line, function])


func _log_message(_message: String, _error: bool) -> void:
	pass
