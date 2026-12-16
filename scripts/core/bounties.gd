class_name Bounties
## Odo's bounty board in Tansybrook. Three offers a day (by the device's
## date): Bronze, Silver and Gold. Take up to three at once; they never
## expire, and dropping one is free. Hunts, rare hunts and field bosses
## finish by themselves; gathering is handed in at the board. Rewards are
## Bounty Marks (kept through every rebirth), Bright Ore, card fragments and
## a little gold, plus a weekly chest for WEEKLY bounties in a week.

const MAX_TAKEN := 3
const WEEKLY := 10
const TIER_NAMES := ["Bronze", "Silver", "Gold"]
const MARKS := [1, 2, 4]
const ORE := [2, 4, 8]
const FRAGMENTS := [5, 10, 15]
const GOLD_PER_LEVEL := [10, 20, 40]
const HUNT_COUNT := [15, 30]
const GATHER_COUNT := [5, 10]
const CARD_CHANCE := 0.25

## Field monsters a hunt can ask for, and where they live.
const FIELD_HUNTS := {
	"mochi": "Mochi Meadow", "hopkin": "Mochi Meadow", "twin_mochi": "Mochi Meadow",
	"fire_mochi": "Mochi Meadow", "shroomp": "Mochi Meadow", "clackle": "Mochi Meadow",
	"thornling": "Mochi Meadow", "cactling": "Mochi Meadow", "pebblet": "Mochi Meadow",
	"buzzbee": "Mochi Meadow",
	"wisp": "Hollow Woods", "nightwing": "Hollow Woods", "skelly_pup": "Hollow Woods", "ember_imp": "Hollow Woods",
}

## The Marks shop: never power, only supplies and conveniences.
const SHOP := [
	{"id": "potions", "name": "5 Red Potions", "cost": 1},
	{"id": "treats", "name": "3 Pet Treats", "cost": 2},
	{"id": "reroll", "name": "An extra reroll today", "cost": 2},
	{"id": "scroll", "name": "A recipe scroll", "cost": 4},
]


static func today() -> String:
	return Time.get_date_string_from_system()


static func week_key() -> String:
	return "W%d" % int(Time.get_unix_time_from_system() / 604800.0)


## A new day brings three new offers and a free reroll; a new week resets
## the weekly chest.
static func refresh() -> void:
	var w := week_key()
	if Game.bounty_week != w:
		Game.bounty_week = w
		Game.bounty_week_done = 0
	var d := today()
	if Game.bounty_day == d:
		return
	Game.bounty_day = d
	Game.bounty_rerolls = 1
	Game.bounty_offers = [make(0, 0), make(1, 0), make(2, 0)]


static func _deepest() -> int:
	return maxi(Game.record_floor, Game.tower_best)


static func make(tier: int, salt: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.bounty_day, tier, salt, Game.rebirths, Game.bounties_done])
	var deep := _deepest()
	var tower := deep >= 1
	var top_biome := Biomes.index_for_floor(maxi(1, deep))
	if tier == 2:
		if tower and rng.randf() < 0.6:
			return {"type": "rare", "tier": 2, "target": Bestiary.rare_id(rng.randi_range(0, top_biome)), "need": 1, "have": 0}
		if Game.boss_kills > 0:
			var maps: Array = FieldBosses.BOSSES.keys()
			return {"type": "boss", "tier": 2, "target": str(maps[rng.randi() % maps.size()]), "need": 1, "have": 0}
		tier = 1
	if rng.randf() < 0.65:
		var kind := ""
		if tower and rng.randf() < 0.7:
			var ids := Bestiary.ids_for_biome(rng.randi_range(0, top_biome))
			kind = str(ids[rng.randi() % ids.size()])
		else:
			var pool: Array = []
			for k in FIELD_HUNTS:
				if str(FIELD_HUNTS[k]) == "Mochi Meadow" or Game.level >= 6:
					pool.append(k)
			kind = str(pool[rng.randi() % pool.size()])
		return {"type": "hunt", "tier": tier, "target": kind, "need": HUNT_COUNT[tier], "have": 0}
	var items := ["mochi_goo", "meadow_herb", "glow_mushroom"]
	if tower:
		items.append_array(["ore", "ember_pepper", "frost_berry", "wild_honey"])
	return {"type": "gather", "tier": tier, "target": str(items[rng.randi() % items.size()]), "need": GATHER_COUNT[tier], "have": 0}


## Where a monster lives, for the board's text.
static func place_of(kind: String) -> String:
	if FIELD_HUNTS.has(kind):
		return str(FIELD_HUNTS[kind])
	if kind.begins_with("t") and kind.length() > 3 and kind.substr(1, 2).is_valid_int():
		return str(Biomes.LIST[int(kind.substr(1, 2))]["name"])
	return ""


static func label(b: Dictionary) -> String:
	var t := str(b["target"])
	match str(b["type"]):
		"hunt":
			return "Hunt: %s ×%d (%s)" % [str(Data.monster(t).get("name", t)), int(b["need"]), place_of(t)]
		"gather":
			return "Gather: %s ×%d" % [Data.item_name(t), int(b["need"])]
		"rare":
			return "Rare hunt: %s (%s)" % [str(Data.monster(t).get("name", t)), place_of(t)]
		"boss":
			return "Field boss: %s" % str(FieldBosses.BOSSES[t]["name"])
	return t


static func progress(b: Dictionary) -> String:
	if str(b["type"]) == "gather":
		return "%d / %d" % [mini(Game.item_count(str(b["target"])), int(b["need"])), int(b["need"])]
	return "%d / %d" % [int(b["have"]), int(b["need"])]


static func take(i: int) -> bool:
	if i < 0 or i >= Game.bounty_offers.size() or Game.bounties.size() >= MAX_TAKEN:
		return false
	var o: Dictionary = Game.bounty_offers[i]
	if o.is_empty():
		return false
	Game.bounties.append(o.duplicate())
	Game.bounty_offers[i] = {}
	Game.save_game()
	return true


static func drop(i: int) -> void:
	if i >= 0 and i < Game.bounties.size():
		Game.bounties.remove_at(i)
		Game.save_game()


static func reroll(i: int) -> bool:
	if Game.bounty_rerolls <= 0 or i < 0 or i >= Game.bounty_offers.size():
		return false
	var o: Dictionary = Game.bounty_offers[i]
	if o.is_empty():
		return false
	Game.bounty_rerolls -= 1
	Game.bounty_offers[i] = make(int(o["tier"]), 1 + Game.bounty_rerolls + randi() % 1000)
	Game.save_game()
	return true


static func can_turn_in(b: Dictionary) -> bool:
	return str(b["type"]) == "gather" and Game.item_count(str(b["target"])) >= int(b["need"])


static func turn_in(i: int) -> bool:
	if i < 0 or i >= Game.bounties.size():
		return false
	var b: Dictionary = Game.bounties[i]
	if not can_turn_in(b):
		return false
	Game.remove_item(str(b["target"]), int(b["need"]))
	Game.bounties.remove_at(i)
	_reward(b)
	return true


## A monster fell: hunts and rare hunts count it.
static func on_kill(m: Monster) -> void:
	if Game.bounties.is_empty():
		return
	var done: Array = []
	for b in Game.bounties:
		var t := str(b["target"])
		if (str(b["type"]) == "hunt" or str(b["type"]) == "rare") and m.kind == t:
			b["have"] = mini(int(b["need"]), int(b["have"]) + 1)
			if int(b["have"]) >= int(b["need"]):
				done.append(b)
	for b in done:
		Game.bounties.erase(b)
		_reward(b)


static func on_field_boss(map_id: String) -> void:
	for b in Game.bounties.duplicate():
		if str(b["type"]) == "boss" and str(b["target"]) == map_id:
			Game.bounties.erase(b)
			_reward(b)


static func _reward(b: Dictionary) -> void:
	var tier := int(b["tier"])
	Game.marks += int(MARKS[tier])
	Game.add_item("ore", int(ORE[tier]))
	var t := str(b["target"])
	var frag := ""
	match str(b["type"]):
		"hunt", "rare":
			frag = str(Data.monster(t).get("fragment", t))
		"boss":
			frag = str(FieldBosses.BOSSES[t]["kind"])
	if frag != "" and Data.MONSTERS.has(frag):
		for i in int(FRAGMENTS[tier]):
			Game.add_fragment(frag)
	Game.add_gold(Game.level * int(GOLD_PER_LEVEL[tier]))
	var extra := ""
	if tier == 2 and frag != "" and randf() < CARD_CHANCE:
		var card := str(Data.monster(frag).get("card", ""))
		if card != "":
			Game.add_card(card)
			extra = " You also found the %s!" % Data.item_name(card)
	Game.bounties_done += 1
	Game.bounty_week_done += 1
	Sfx.play("fanfare", 0.0, -3.0)
	Game.toast.emit("Bounty done: %s. +%d Marks, Bright Ore, fragments and gold.%s" % [label(b), int(MARKS[tier]), extra], Color(1.0, 0.85, 0.4))
	if Game.bounty_week_done == WEEKLY:
		Game.marks += 5
		Game.add_item("pet_treat", 3)
		var dish := Cooking.learn_random()
		Game.toast.emit("Weekly chest: %d bounties this week! +5 Marks, 3 Pet Treats%s." % [WEEKLY, " and a recipe" if dish != "" else ""], Color(1.0, 0.85, 0.4))
	Game.check_achievements()
	Game.save_game()
	Game.changed.emit()


static func buy(id: String) -> bool:
	var cost := 0
	for s in SHOP:
		if str(s["id"]) == id:
			cost = int(s["cost"])
	if cost <= 0 or Game.marks < cost:
		return false
	match id:
		"potions":
			Game.add_item("red_potion", 5)
		"treats":
			Game.add_item("pet_treat", 3)
		"reroll":
			Game.bounty_rerolls += 1
		"scroll":
			if Cooking.learn_random() == "":
				Game.toast.emit("You already know every recipe.", Ui.MUTED)
				return false
	Game.marks -= cost
	Game.save_game()
	Game.changed.emit()
	return true
