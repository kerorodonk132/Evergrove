class_name Pets
## Pets: tame a monster with a Pet Treat when it's below a third of its HP.
## One pet follows you at a time and gives one small bonus while it isn't
## hungry. Feeding it treats fills it up and raises its bond (Shy, Friendly,
## Loyal), which makes the bonus bigger. Pets stay through every rebirth.
## Hunger only drops while you play.

## monster kind -> the bonus its pet gives (at Shy; x1.5 Friendly, x2 Loyal).
const PETS := {
	"mochi": {"effect": "max_hp", "mult": 0.03, "text": "Max HP"},
	"fire_mochi": {"effect": "atk", "mult": 0.02, "text": "Attack"},
	"twin_mochi": {"effect": "xp", "mult": 0.03, "text": "XP"},
	"hopkin": {"effect": "stamina_regen", "mult": 0.05, "text": "Stamina recovery"},
	"buzzbee": {"effect": "move_speed", "mult": 0.02, "text": "Move speed"},
	"thornling": {"effect": "race_plant", "mult": 0.05, "text": "Damage to plants"},
	"shroomp": {"effect": "max_sp", "mult": 0.03, "text": "Max SP"},
	"pebblet": {"effect": "def", "add": 2.0, "text": "Defense"},
	"cactling": {"effect": "skill_power", "mult": 0.02, "text": "Skill damage"},
	"clackle": {"effect": "dmg_taken_mult", "mult": -0.02, "text": "Damage taken"},
	"wisp": {"effect": "sp_regen", "mult": 0.05, "text": "SP recovery"},
	"nightwing": {"effect": "crit", "add": 0.01, "text": "Critical chance"},
	"skelly_pup": {"effect": "race_undead", "mult": 0.05, "text": "Damage to undead"},
	"ember_imp": {"effect": "aspd", "mult": 0.02, "text": "Attack speed"},
}
const TAME_HP := 0.33
const TAME_CHANCE := 0.2
const FULL := 100.0
## Hunger lost per second of play (full to empty in about 50 minutes).
const HUNGER_RATE := FULL / 3000.0
const FRIENDLY := 5
const LOYAL := 15


## The pet kind a monster would become (tower monsters use their family).
static func kind_of(m: Monster) -> String:
	if m is Rival or m is KingMochi or m is FieldBoss:
		return ""
	var k := str(m.info.get("fragment", m.kind))
	return k if PETS.has(k) else ""


static func bond_name(bond: int) -> String:
	if bond >= LOYAL:
		return "Loyal"
	if bond >= FRIENDLY:
		return "Friendly"
	return "Shy"


static func bond_mult(bond: int) -> float:
	if bond >= LOYAL:
		return 2.0
	if bond >= FRIENDLY:
		return 1.5
	return 1.0


## The active pet's bonus as a fraction (0 if none or hungry).
static func bonus(effect: String) -> float:
	if Game.pet == "" or not Game.pets.has(Game.pet):
		return 0.0
	var st: Dictionary = Game.pets[Game.pet]
	if float(st.get("hunger", 0.0)) <= 0.0:
		return 0.0
	var p: Dictionary = PETS[Game.pet]
	if str(p["effect"]) != effect:
		return 0.0
	var base := float(p.get("add", p.get("mult", 0.0)))
	return base * bond_mult(int(st.get("bond", 0)))


static func apply(d: Dictionary) -> void:
	if Game.pet == "":
		return
	var p: Dictionary = PETS.get(Game.pet, {})
	if p.is_empty():
		return
	var key := str(p["effect"])
	var b := bonus(key)
	if b == 0.0:
		return
	if key.begins_with("race_"):
		var race := key.substr(5)
		d["race_bonus"][race] = float(d["race_bonus"].get(race, 0.0)) + b
	elif key == "xp":
		return
	elif p.has("add"):
		d[key] = float(d[key]) + b
	else:
		d[key] = float(d[key]) * (1.0 + b)


## A short line about a pet for the Album: its bonus, bond and hunger.
static func describe(kind: String) -> String:
	var st: Dictionary = Game.pets.get(kind, {})
	var p: Dictionary = PETS[kind]
	var hungry := float(st.get("hunger", 0.0)) <= 0.0
	var bond := int(st.get("bond", 0))
	var size := bond_mult(bond)
	var amount := ""
	if p.has("mult"):
		var pct := snappedf(absf(float(p["mult"])) * size * 100.0, 0.1)
		amount = "%s%s%%" % ["-" if float(p["mult"]) < 0.0 else "+", str(pct)]
	elif str(p["effect"]) == "crit":
		amount = "+%s%%" % str(snappedf(float(p["add"]) * size * 100.0, 0.1))
	else:
		amount = "+%s" % str(snappedf(float(p["add"]) * size, 0.1))
	return "%s %s  ·  %s  ·  %s" % [Lang.t(str(p["text"])), amount, Lang.t(bond_name(bond)), Lang.t("Hungry!" if hungry else "Fed")]


## Using a Pet Treat in the wild: tries to tame the weakest nearby monster
## below TAME_HP of its HP. Returns false (treat kept) if there's none.
static func try_tame(player: Node2D) -> bool:
	var best: Monster = null
	var best_ratio := TAME_HP
	for n in player.get_tree().get_nodes_in_group("enemies"):
		var m := n as Monster
		if m == null or not is_instance_valid(m) or m.is_dead or kind_of(m) == "":
			continue
		if m.global_position.distance_to(player.global_position) > 220.0:
			continue
		var ratio := m.hp / maxf(1.0, m.max_hp)
		if ratio < best_ratio:
			best_ratio = ratio
			best = m
	if best == null:
		Game.toast.emit("Weaken a monster below a third of its HP first, then use the treat near it.", Ui.MUTED)
		return false
	Game.remove_item("pet_treat", 1)
	var kind := kind_of(best)
	var chance := TAME_CHANCE + (TAME_HP - best_ratio)
	if randf() >= chance:
		best.provoked = true
		Fx.text(best.global_position + Vector2(0.0, -40.0), "Shook it off!", Color(1.0, 0.7, 0.5), 15)
		Game.toast.emit("The %s ate the treat and shook it off. Try again!" % best.display_name, Ui.MUTED)
		return true
	Sfx.play("fanfare", 0.0, -2.0)
	Fx.burst(best.global_position, Color(1.0, 0.85, 0.95), 40.0, 0.5)
	var name := str(Data.monster(kind).get("name", best.display_name))
	if Game.pets.has(kind):
		Game.toast.emit("You already have a %s pet, so this one wanders home happy." % name, Color(1.0, 0.85, 0.95))
	else:
		Game.pets[kind] = {"bond": 0, "hunger": FULL}
		if Game.pet == "":
			Game.pet = kind
		Game.toast.emit("You tamed a %s! See it in Album › Pets." % name, Color(1.0, 0.85, 0.95))
		Game.unlock("first_pet")
	if Game.main != null:
		Game.main.spawn_pet()
	best.respawns = false
	best.queue_free()
	Game.save_game()
	Game.changed.emit()
	return true


## Feeding the pet that's out: fills it up and raises its bond.
static func feed() -> bool:
	if Game.pet == "" or Game.item_count("pet_treat") <= 0:
		return false
	Game.remove_item("pet_treat", 1)
	var st: Dictionary = Game.pets[Game.pet]
	var before := bond_name(int(st.get("bond", 0)))
	st["hunger"] = minf(FULL, float(st.get("hunger", 0.0)) + FULL * 0.5)
	st["bond"] = int(st.get("bond", 0)) + 1
	var after := bond_name(int(st["bond"]))
	if after != before:
		Game.toast.emit("Your %s is now %s!" % [str(Data.monster(Game.pet).get("name", Game.pet)), after], Color(1.0, 0.85, 0.95))
	Sfx.play("pickup")
	Game.save_game()
	Game.changed.emit()
	return true


static func tick(delta: float) -> void:
	if Game.pet == "" or not Game.pets.has(Game.pet):
		return
	var st: Dictionary = Game.pets[Game.pet]
	var h := float(st.get("hunger", 0.0))
	if h <= 0.0:
		return
	st["hunger"] = maxf(0.0, h - HUNGER_RATE * delta)
	if float(st["hunger"]) <= 0.0:
		Game.toast.emit("Your pet is hungry! Feed it a Pet Treat (Album › Pets).", Color(1.0, 0.7, 0.5))
		Game.changed.emit()
