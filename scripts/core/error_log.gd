class_name ErrorLog
extends RefCounted
## Errors the game ran into, kept between sessions (user://errors.json), so a
## bug that didn't crash the game can still be seen and reported.
##
## ErrorCatcher hands each error in (from any thread); the main thread gathers
## them every couple of seconds (flush) and saves. A repeat of the same error
## is counted, not listed again. Each keeps the script call chain: where it
## happened and what called that, for debugging.
##
## Settings > Error log lists them, with Send report, Copy and Clear. The first
## new error of a session gets one gentle note to the player.

const PATH := "user://errors.json"
const MAX_ENTRIES := 30
const MAX_FRAMES := 8
const MAX_PENDING := 60

## Oldest first. Each: kind, msg, file, line, func, stack (["file:line func()"]),
## count, first, last (times), build, where.
static var entries: Array = []
static var new_this_session := 0
static var _pending: Array = []
static var _lock := Mutex.new()
static var _loaded := false


## From ErrorCatcher, on any thread: just queue it.
static func report(kind: String, msg: String, file: String, line: int, function: String, stack: Array) -> void:
	_lock.lock()
	if _pending.size() < MAX_PENDING:
		_pending.append({"kind": kind, "msg": msg.left(300), "file": file.get_file(), "line": line, "func": function, "stack": stack})
	_lock.unlock()


static func load_log() -> void:
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Array:
		entries = data as Array


static func _save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(entries))
		f.close()


## Main thread: takes in what was reported and saves. Returns how many errors
## are new kinds (not repeats).
static func flush() -> int:
	if not _loaded:
		load_log()
	_lock.lock()
	var got := _pending.duplicate()
	_pending.clear()
	_lock.unlock()
	if got.is_empty():
		return 0
	var now := Time.get_datetime_string_from_system(false, true)
	var where := ""
	if Game.main != null and Game.main.has_method("where_now"):
		where = str(Game.main.where_now())
	var fresh := 0
	for item in got:
		var e: Dictionary = item
		var key := "%s|%s|%d|%s" % [e["kind"], e["file"], int(e["line"]), e["msg"]]
		var known: Dictionary = {}
		for old in entries:
			if old is Dictionary and str((old as Dictionary).get("key", "")) == key:
				known = old
				break
		if not known.is_empty():
			known["count"] = int(known.get("count", 1)) + 1
			known["last"] = now
			known["where"] = where
			# Newest at the end.
			entries.erase(known)
			entries.append(known)
			continue
		e["key"] = key
		e["count"] = 1
		e["first"] = now
		e["last"] = now
		e["build"] = Updater.read_local_build()
		e["where"] = where
		entries.append(e)
		fresh += 1
	while entries.size() > MAX_ENTRIES:
		entries.pop_front()
	_save()
	new_this_session += fresh
	return fresh


static func clear() -> void:
	entries = []
	new_this_session = 0
	_save()


## One error, readable: what, where, and (with [param stack]) what called it.
static func describe(e: Dictionary, stack: bool) -> String:
	var count := int(e.get("count", 1))
	var s := "%s%s: %s" % [str(e.get("kind", "ERROR")), ("  x%d" % count) if count > 1 else "", str(e.get("msg", ""))]
	s += "\n  at %s:%d %s()" % [str(e.get("file", "?")), int(e.get("line", 0)), str(e.get("func", "?"))]
	if stack:
		var frames: Array = e.get("stack", [])
		for i in mini(frames.size(), MAX_FRAMES):
			# The first frame is the same place as "at".
			if i == 0 and str(frames[0]).begins_with(str(e.get("file", ""))):
				continue
			s += "\n  from " + str(frames[i])
	s += "\n  build %d, %s, last %s" % [int(e.get("build", 0)), str(e.get("where", "?")), str(e.get("last", "?"))]
	return s


## The newest [param n] errors, newest first.
static func summary(n: int, stack: bool) -> String:
	if not _loaded:
		load_log()
	var parts: Array = []
	for i in range(entries.size() - 1, maxi(-1, entries.size() - 1 - n), -1):
		parts.append(describe(entries[i], stack))
	return "\n\n".join(parts)


## A pre-filled GitHub issue with the newest errors and their call chains.
static func report_link() -> String:
	var body := "What were you doing when it happened?\n\n\n**Build %d, %s, %s**\n\nErrors the game noticed (newest first):\n```\n%s\n```\n\nLast steps:\n```\n%s\n```\n" % [
		Updater.read_local_build(), OS.get_name(), OS.get_model_name(), summary(6, true).left(4200), CrashTrail.recent_tail(12).left(1200)]
	return Settings.FEEDBACK_URL + "?title=" + "Error report".uri_encode() + "&labels=bug&body=" + body.uri_encode()
