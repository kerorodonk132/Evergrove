class_name Lang
## The game's languages. Text is written in English in the code; for another
## language a PatternTranslation is added to Godot's TranslationServer, and
## every label and button translates itself. Text drawn by hand (HUD, names
## above heads, floating text) goes through Lang.t().
##
## To add a language: a scripts/i18n/<code>.gd with const TEXT
## (English line -> translated line), plus an entry in LANGUAGES and _table().

const LANGUAGES := ["en", "id"]
const NAMES := {"en": "English", "id": "Bahasa Indonesia"}

static var code := "en"
static var _active: Translation = null


static func apply(new_code: String) -> void:
	if not NAMES.has(new_code):
		new_code = "en"
	code = new_code
	if _active != null:
		TranslationServer.remove_translation(_active)
		_active = null
	var table := _table(new_code)
	if not table.is_empty():
		var t := PatternTranslation.new()
		t.locale = new_code
		t.load_table(table)
		TranslationServer.add_translation(t)
		_active = t
	TranslationServer.set_locale(new_code)


static func _table(c: String) -> Dictionary:
	match c:
		"id":
			return LangId.TEXT
	return {}


## The language to start in when the player hasn't picked one: Indonesian on
## an Indonesian phone or PC, English everywhere else.
static func default_code() -> String:
	return "id" if OS.get_locale_language() == "id" else "en"


## Translates text drawn by hand (labels and buttons do this on their own).
static func t(s: String) -> String:
	if _active == null or s.is_empty():
		return s
	return String(TranslationServer.translate(s))


static func next_code() -> String:
	var i := LANGUAGES.find(code)
	return str(LANGUAGES[(i + 1) % LANGUAGES.size()])
