class_name Journal
extends RefCounted
## The hooded figure's notes on how you fight (see HoodedFigure). Every fight
## adds to them, normal monsters included. Fights against the Ashen Banner or
## the hooded figure himself count BIG times as much, and every tower floor
## you clear fades the older notes a little (FADE), so a new job or a new
## habit shows within a few floors. Kept in the save through rebirth: he
## remembers every life. Players never see these numbers, only his hints.
##
## What he notes (all in Game.journal):
##   hits      the element of every hit you land (elem: element -> weight)
##   actions   every attack or skill you use, and how far away the nearest
##             enemy was (range_sum / range_n)
##   area      area skills you cast (Meteor, Arrow Rain, Thunderstorm...)
##   rolls     dodge rolls, per minute of fighting (fight = seconds)
##   potions   potions drunk, per minute of fighting

const BIG := 3.0
const FADE := 0.93
## He needs this many attacks (and seconds of fighting) noted before he
## answers anything.
const MIN_ACTIONS := 30.0
const MIN_FIGHT := 90.0
## A habit has to score at least this to get an answer.
const THRESHOLD := 0.5
## Fighting from further away than FAR (or closer than CLOSE) on average.
const FAR := 190.0
const CLOSE := 110.0
## A few rolls or potions per minute are normal; these many are a habit.
const ROLLS_PER_MIN := 7.0
const POTIONS_PER_MIN := 1.2
const AREA_SHARE := 0.2
const ELEMENT_SHARE := 0.5

## What he says he's learned (the element one depends on your element).
const HINTS := {
	"far": "He knows you fight from afar. He'll close the distance fast.",
	"close": "He knows you like it up close. He'll keep his distance.",
	"rolls": "He's learned how you roll. He'll strike where you land.",
	"potions": "He's waiting for you to drink a potion.",
	"area": "He knows your big spells. He'll be out of them before they land.",
}
const ELEMENT_HINTS := {
	"fire": "He has wrapped himself against your fire.",
	"water": "He has wrapped himself against your water.",
	"earth": "He has wrapped himself against your earth.",
	"wind": "He has wrapped himself against your wind.",
	"holy": "He has wrapped himself against your holy light.",
	"shadow": "He has wrapped himself against your shadow.",
}


static func _j() -> Dictionary:
	return Game.journal


static func _add(key: String, amount: float) -> void:
	var j := _j()
	j[key] = float(j.get(key, 0.0)) + amount


## Fights that count more: the Ashen Banner, and the hooded figure himself.
static func weight() -> float:
	if HoodedFigure.active != null or Game.boss_fight_active():
		return BIG
	return 1.0


## A hit you landed, with its element.
static func note_hit(element: String) -> void:
	var j := _j()
	var elem: Dictionary = j.get("elem", {})
	var el := element if element != "" else "neutral"
	elem[el] = float(elem.get(el, 0.0)) + weight()
	j["elem"] = elem


## An attack or skill you used. [param dist]: how far the nearest enemy was
## (negative if none was near).
static func note_action(dist: float) -> void:
	var w := weight()
	_add("actions", w)
	if dist >= 0.0:
		_add("range_sum", dist * w)
		_add("range_n", w)


static func note_area() -> void:
	_add("area", weight())


static func note_roll() -> void:
	_add("rolls", weight())


static func note_potion() -> void:
	_add("potions", weight())


## Called every frame you're in a fight.
static func note_fight(delta: float) -> void:
	_add("fight", delta * weight())


## Older notes fade a little with every floor cleared.
static func fade() -> void:
	var j := _j()
	for k in j.keys():
		if typeof(j[k]) == TYPE_FLOAT or typeof(j[k]) == TYPE_INT:
			j[k] = float(j[k]) * FADE
	var elem: Dictionary = j.get("elem", {})
	for el in elem.keys():
		elem[el] = float(elem[el]) * FADE


## The element you land most of your hits with ("" if neutral or mixed).
static func main_element() -> String:
	var elem: Dictionary = _j().get("elem", {})
	var total := 0.0
	var best := ""
	var best_w := 0.0
	for el in elem.keys():
		var w := float(elem[el])
		total += w
		if str(el) != "neutral" and w > best_w:
			best_w = w
			best = str(el)
	if total <= 0.0 or best_w / total < ELEMENT_SHARE:
		return ""
	return best


## How strongly each habit shows, 0 (not at all) to 1.
static func scores() -> Dictionary:
	var j := _j()
	var out := {}
	var actions := float(j.get("actions", 0.0))
	var fight := float(j.get("fight", 0.0))
	if actions >= MIN_ACTIONS:
		var el := main_element()
		if el != "":
			var elem: Dictionary = j.get("elem", {})
			var total := 0.0
			for k in elem.keys():
				total += float(elem[k])
			out["element"] = clampf(float(elem[el]) / maxf(1.0, total), 0.0, 1.0)
		var n := float(j.get("range_n", 0.0))
		if n > 0.0:
			var avg := float(j.get("range_sum", 0.0)) / n
			# Range answers score a little lower: nearly everyone has one, and
			# the rarer habits make better answers.
			if avg > FAR:
				out["far"] = clampf(0.5 + (avg - FAR) / 200.0, 0.5, 0.8)
			elif avg < CLOSE:
				out["close"] = clampf(0.5 + (CLOSE - avg) / 150.0, 0.5, 0.8)
		var share := float(j.get("area", 0.0)) / actions
		if share >= AREA_SHARE:
			out["area"] = clampf(share * 2.5, 0.5, 1.0)
	if fight >= MIN_FIGHT:
		var minutes := fight / 60.0
		var rpm := float(j.get("rolls", 0.0)) / minutes
		if rpm >= ROLLS_PER_MIN:
			out["rolls"] = clampf(rpm / (ROLLS_PER_MIN * 2.0), 0.5, 1.0)
		var ppm := float(j.get("potions", 0.0)) / minutes
		if ppm >= POTIONS_PER_MIN:
			out["potions"] = clampf(ppm / (POTIONS_PER_MIN * 2.0), 0.5, 1.0)
	return out


## Every habit he answers (he's you: he knows them all), with how strong
## each answer is, 0 (barely) to 1 (fully): a habit that only just shows
## gets a light answer. Strongest first.
static func answers() -> Dictionary:
	var sc := scores()
	var ids: Array = []
	for k in sc.keys():
		if float(sc[k]) >= THRESHOLD:
			ids.append(str(k))
	ids.sort_custom(func(a, b): return float(sc[a]) > float(sc[b]))
	var out := {}
	for k in ids:
		out[k] = clampf((float(sc[k]) - THRESHOLD) / (1.0 - THRESHOLD), 0.0, 1.0) * 0.6 + 0.4
	return out


static func hint(counter: String) -> String:
	if counter == "element":
		return str(ELEMENT_HINTS.get(main_element(), "He has wrapped himself against your favourite element."))
	return str(HINTS.get(counter, ""))
