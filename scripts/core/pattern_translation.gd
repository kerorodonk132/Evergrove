class_name PatternTranslation
extends Translation
## Translates the game's finished English sentences, numbers and names
## included. The game builds its text in code ("Floor %d cleared!" % 12), so
## a plain word list wouldn't find "Floor 12 cleared!". Here each English
## format line becomes a pattern: the numbers and names are picked out of the
## finished text and put into the translated line, and a name or phrase
## that has its own translation is translated too. Multi-line text is
## translated line by line. Text with no translation stays as it is.
##
## In a translated line, %s / %d / %.1f... take the values in order; {1},
## {2}... pick a value by position, for languages that order things differently.

const CACHE_MAX := 4000

var _exact := {}
## First one or two characters of a pattern's fixed start -> its patterns.
var _by_start := {}
## Patterns that begin with a value ("%s is down!").
var _open: Array = []
var _cache := {}
var _spec := RegEx.create_from_string("%%|%[-+0#]?\\d*(?:\\.\\d+)?[sdfxXic]")
var _target_spec := RegEx.create_from_string("%%|%[-+0#]?\\d*(?:\\.\\d+)?[sdfxXic]|\\{(\\d+)\\}")
var _letters := RegEx.create_from_string("[A-Za-z]{2}")
var _one_letter := RegEx.create_from_string("[A-Za-z]")


## [param table]: English line -> translated line.
func load_table(table: Dictionary) -> void:
	for k in table:
		var src := str(k)
		var dst := str(table[k])
		if _spec.search(src) == null:
			_exact[src] = dst
		else:
			_add_pattern(src, dst)
	# The most specific pattern wins: "You have %d ore and %s gold." must be
	# tried before "You have %d gold.".
	for key in _by_start:
		(_by_start[key] as Array).sort_custom(_more_specific)
	_open.sort_custom(_more_specific)


static func _more_specific(a: Array, b: Array) -> bool:
	return int(a[2]) > int(b[2])


func _add_pattern(src: String, dst: String) -> void:
	var parts := _split(src)
	var rx := "^"
	var letters := 0
	var fixed := 0
	for p in parts:
		if p is String:
			rx += _escape(str(p))
			letters += _one_letter.search_all(str(p)).size()
			fixed += str(p).length()
		else:
			rx += str(p)
	# "%s: %s" and the like would match almost anything.
	if letters < 2:
		return
	var re := RegEx.create_from_string(rx + "$")
	if re == null or not re.is_valid():
		return
	var entry := [re, _split_target(dst), fixed]
	var start := str(parts[0]) if parts.size() > 0 and parts[0] is String else ""
	if start == "":
		_open.append(entry)
		return
	var key := start.left(2) if start.length() >= 2 else start.left(1)
	if not _by_start.has(key):
		_by_start[key] = []
	(_by_start[key] as Array).append(entry)


## Literal text (String) and value slots (StringName: the regex group that
## matches the value) of an English format line.
func _split(src: String) -> Array:
	var out: Array = []
	var lit := ""
	var pos := 0
	for m in _spec.search_all(src):
		lit += src.substr(pos, m.get_start() - pos)
		var spec := m.get_string()
		if spec == "%%":
			lit += "%"
		else:
			out.append(lit)
			lit = ""
			match spec.right(1):
				"d", "i":
					out.append(&"(-?\\d+)")
				"f":
					out.append(&"(-?\\d+(?:\\.\\d+)?|inf|nan)")
				"x", "X":
					out.append(&"([0-9a-fA-F]+)")
				"c":
					out.append(&"(.)")
				_:
					out.append(&"(.*?)")
		pos = m.get_end()
	lit += src.substr(pos)
	out.append(lit)
	return out


## Literal text and value indexes (0-based) of a translated line.
func _split_target(dst: String) -> Array:
	var out: Array = []
	var pos := 0
	var next := 0
	for m in _target_spec.search_all(dst):
		out.append(dst.substr(pos, m.get_start() - pos))
		var t := m.get_string()
		if t == "%%":
			out.append("%")
		elif t.begins_with("{"):
			out.append(int(m.get_string(1)) - 1)
		else:
			out.append(next)
			next += 1
		pos = m.get_end()
	out.append(dst.substr(pos))
	return out


func _escape(s: String) -> String:
	var out := ""
	for c in s:
		if "\\^$.|?*+()[]{}".contains(c):
			out += "\\"
		out += c
	return out


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var s := String(src_message)
	if _cache.has(s):
		return _cache[s]
	var out := _translate(s, 0)
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	var res := StringName(out) if out != "" else &""
	_cache[s] = res
	return res


## The translation, or "" if there's none.
func _translate(s: String, depth: int) -> String:
	if s.is_empty() or _letters.search(s) == null:
		return ""
	if _exact.has(s):
		return str(_exact[s])
	var r := _match(s, depth)
	if r != "":
		return r
	if depth == 0 and s.contains("\n"):
		var lines := s.split("\n")
		var changed := false
		for i in lines.size():
			var t := _translate(lines[i], 1)
			if t != "":
				lines[i] = t
				changed = true
		if changed:
			return "\n".join(lines)
	return ""


func _match(s: String, depth: int) -> String:
	if depth > 3:
		return ""
	var candidates: Array = []
	if s.length() >= 2 and _by_start.has(s.left(2)):
		candidates.append_array(_by_start[s.left(2)])
	if _by_start.has(s.left(1)):
		candidates.append_array(_by_start[s.left(1)])
	candidates.append_array(_open)
	for entry in candidates:
		var m := (entry[0] as RegEx).search(s)
		if m == null:
			continue
		var out := ""
		for piece in entry[1]:
			if piece is int:
				var gi := int(piece) + 1
				if gi <= m.get_group_count():
					out += _translate_value(m.get_string(gi), depth + 1)
			else:
				out += str(piece)
		return out
	return ""


## A value inside a sentence: a name or phrase with its own translation is
## translated, anything else (numbers, names) is kept.
func _translate_value(v: String, depth: int) -> String:
	if v.is_empty() or _letters.search(v) == null:
		return v
	if _exact.has(v):
		return str(_exact[v])
	var r := _match(v, depth)
	return r if r != "" else v
