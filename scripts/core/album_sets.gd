class_name AlbumSets
## Card album sets: find every card of a set (crafted or dropped, once is
## enough) for a small permanent bonus. Cards you've found stay found through
## every rebirth, so the bonuses do too.

const SETS := [
	{"name": "Mochi Family", "cards": ["mochi_card", "fire_mochi_card", "twin_mochi_card", "king_mochi_card"],
		"effect": "max_hp", "mult": 1.05, "text": "Max HP +5%"},
	{"name": "Meadow and Woods", "cards": ["thornling_card", "buzzbee_card", "hopkin_card", "shroomp_card"],
		"effect": "move_speed", "mult": 1.05, "text": "Move speed +5%"},
	{"name": "Stone and Sand", "cards": ["pebblet_card", "cactling_card", "clackle_card"],
		"effect": "def", "add": 6.0, "text": "Defense +6"},
	{"name": "Night Spirits", "cards": ["wisp_card", "nightwing_card", "skelly_pup_card", "ember_imp_card"],
		"effect": "skill_power", "mult": 1.05, "text": "Skill damage +5%"},
]


static func found(s: Dictionary) -> int:
	var n := 0
	for c in s["cards"]:
		if Game.cards_found.has(str(c)):
			n += 1
	return n


static func complete(s: Dictionary) -> bool:
	return found(s) >= (s["cards"] as Array).size()


static func apply(d: Dictionary) -> void:
	for s in SETS:
		if not complete(s):
			continue
		var key := str(s["effect"])
		if s.has("add"):
			d[key] = float(d[key]) + float(s["add"])
		else:
			d[key] = float(d[key]) * float(s["mult"])


## After a new card is found: a toast for any set it completes.
static func check_new(card_id: String) -> void:
	for s in SETS:
		if (s["cards"] as Array).has(card_id) and complete(s):
			Game.toast.emit("Album set complete: %s! %s, for good." % [Lang.t(str(s["name"])), Lang.t(str(s["text"]))], Color(0.85, 0.7, 1.0))
