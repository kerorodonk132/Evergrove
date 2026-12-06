extends Node
## All game content lives here as plain data.
## To add a monster, item or card, add one entry. Later this can be loaded
## from CSV files exported from a spreadsheet.

var MONSTERS := {
	"mochi": {
		"name": "Mochi",
		"hp": 45, "atk": 7, "def": 2, "speed": 70.0, "xp": 12, "gold": [3, 7],
		"element": "earth", "race": "jelly", "size": 13.0,
		"color": Color(0.56, 0.86, 0.45), "ai": "hopper", "aggressive": false,
		"card": "mochi_card",
		"loot": [["mochi_goo", 0.55], ["red_potion", 0.05], ["ore", 0.08]],
	},
	"fire_mochi": {
		"name": "Fire Mochi",
		"hp": 62, "atk": 10, "def": 3, "speed": 80.0, "xp": 18, "gold": [5, 10],
		"element": "fire", "race": "jelly", "size": 14.0,
		"color": Color(1.0, 0.55, 0.38), "ai": "hopper", "aggressive": true,
		"card": "fire_mochi_card",
		"loot": [["mochi_goo", 0.5], ["red_potion", 0.06], ["ore", 0.12]],
	},
	"thornling": {
		"name": "Thornling",
		"hp": 58, "atk": 9, "def": 4, "speed": 0.0, "xp": 20, "gold": [6, 12],
		"element": "earth", "race": "plant", "size": 15.0,
		"color": Color(0.35, 0.68, 0.38), "ai": "shooter", "aggressive": true,
		"card": "thornling_card",
		"loot": [["ore", 0.18], ["red_potion", 0.06]],
	},
	"buzzbee": {
		"name": "Buzzbee",
		"hp": 40, "atk": 9, "def": 1, "speed": 105.0, "xp": 17, "gold": [4, 9],
		"element": "wind", "race": "insect", "size": 12.0,
		"color": Color(1.0, 0.82, 0.25), "ai": "charger", "aggressive": true,
		"card": "buzzbee_card",
		"loot": [["ore", 0.12], ["red_potion", 0.05]],
	},
	"king_mochi": {
		"name": "King Mochi",
		"hp": 1100, "atk": 16, "def": 8, "speed": 60.0, "xp": 320, "gold": [140, 180],
		"element": "earth", "race": "jelly", "size": 46.0,
		"color": Color(0.62, 0.9, 0.52), "ai": "boss", "aggressive": true,
		"card": "king_mochi_card",
		"loot": [["ore", 1.0], ["red_potion", 1.0]],
	},
}

var ITEMS := {
	"red_potion": {"name": "Red Potion", "type": "use", "heal": 70, "price": 25,
		"desc": "Restores 70 HP. Quick key: Q."},
	"mochi_goo": {"name": "Mochi Goo", "type": "junk", "sell": 4,
		"desc": "Sticky. Merchants buy it."},
	"ore": {"name": "Bright Ore", "type": "material", "sell": 10,
		"desc": "Used by the blacksmith to refine gear."},
	# Weapons: "wtype" decides which job can use them.
	"training_sword": {"name": "Training Sword", "type": "weapon", "wtype": "sword", "atk": 12, "slots": 1,
		"desc": "Light and honest."},
	"iron_sword": {"name": "Iron Sword", "type": "weapon", "wtype": "sword", "atk": 24, "slots": 1, "price": 260,
		"desc": "A real blade from Pim's stall."},
	"apprentice_staff": {"name": "Apprentice Staff", "type": "weapon", "wtype": "staff", "atk": 10, "slots": 1,
		"desc": "Still smells of the academy."},
	"oak_staff": {"name": "Oak Staff", "type": "weapon", "wtype": "staff", "atk": 21, "slots": 1, "price": 260,
		"desc": "Old oak with a humming crystal."},
	"short_bow": {"name": "Short Bow", "type": "weapon", "wtype": "bow", "atk": 11, "slots": 1,
		"desc": "Good for rabbits. And Mochis."},
	"hunter_bow": {"name": "Hunter Bow", "type": "weapon", "wtype": "bow", "atk": 22, "slots": 1, "price": 260,
		"desc": "A long, quiet bow."},
	"wooden_mace": {"name": "Wooden Mace", "type": "weapon", "wtype": "mace", "atk": 11, "slots": 1,
		"desc": "Blessed, probably."},
	"iron_mace": {"name": "Iron Mace", "type": "weapon", "wtype": "mace", "atk": 23, "slots": 1, "price": 260,
		"desc": "Heavy enough to make a point."},
	"rusty_dagger": {"name": "Rusty Dagger", "type": "weapon", "wtype": "dagger", "atk": 9, "slots": 1,
		"desc": "Quick, if not pretty."},
	"twin_daggers": {"name": "Twin Daggers", "type": "weapon", "wtype": "dagger", "atk": 19, "slots": 1, "price": 260,
		"desc": "A matched pair. Very fast."},
	"cloth_tunic": {"name": "Cloth Tunic", "type": "armor", "def": 3, "slots": 1,
		"desc": "Comfy. Not very protective."},
	"leather_vest": {"name": "Leather Vest", "type": "armor", "def": 8, "slots": 1, "price": 220,
		"desc": "Sturdy leather with one card slot."},
	"flower_hat": {"name": "Flower Hat", "type": "head", "price": 60,
		"desc": "Looks only. Very cute."},
	"mochi_crown": {"name": "Mochi Crown", "type": "head",
		"desc": "Proof you beat the King. Looks only."},
}

var CARDS := {
	"mochi_card": {"name": "Mochi Card", "slot": "armor", "monster": "mochi",
		"desc": "Max HP +15%."},
	"fire_mochi_card": {"name": "Fire Mochi Card", "slot": "weapon", "monster": "fire_mochi",
		"desc": "Your attacks become Fire. Fire deals +50% to Earth monsters."},
	"thornling_card": {"name": "Thornling Card", "slot": "weapon", "monster": "thornling",
		"desc": "+35% damage to Plant monsters."},
	"buzzbee_card": {"name": "Buzzbee Card", "slot": "armor", "monster": "buzzbee",
		"desc": "Move speed +10%. Dodge costs 25% less stamina."},
	"king_mochi_card": {"name": "King Mochi Card", "slot": "weapon", "monster": "king_mochi",
		"desc": "+12% damage. Whirl Strike area +30%."},
}

var JOB_ORDER := ["swordsman", "mage", "archer", "acolyte", "thief"]

var JOBS := {
	"swordsman": {"name": "Swordsman", "role": "Tough melee fighter",
		"desc": "Hits hard up close and takes a beating. Main stat: STR.",
		"attack": "melee", "reach": 60.0, "arc": 140.0, "atk_cd": 0.42, "atk_stat": "str",
		"hp_mult": 1.15, "sp_mult": 0.9, "crit_bonus": 0.0, "skills": ["bash", "whirl"],
		"wtype": "sword", "starter": "training_sword", "upgrade": "iron_sword",
		"color": Color(0.3, 0.5, 0.95)},
	"mage": {"name": "Mage", "role": "Ranged magic",
		"desc": "Fragile, but blasts from afar and freezes crowds. Main stat: INT.",
		"attack": "bolt", "reach": 340.0, "arc": 0.0, "atk_cd": 0.55, "atk_stat": "int",
		"hp_mult": 0.85, "sp_mult": 1.5, "crit_bonus": 0.0, "skills": ["fire_bolt", "frost_nova"],
		"wtype": "staff", "starter": "apprentice_staff", "upgrade": "oak_staff",
		"color": Color(0.55, 0.36, 0.85)},
	"archer": {"name": "Archer", "role": "Long-range shooter",
		"desc": "Shoots from the longest range and rains arrows on groups. Main stat: DEX.",
		"attack": "arrow", "reach": 380.0, "arc": 0.0, "atk_cd": 0.48, "atk_stat": "dex",
		"hp_mult": 0.95, "sp_mult": 1.0, "crit_bonus": 0.03, "skills": ["double_shot", "arrow_rain"],
		"wtype": "bow", "starter": "short_bow", "upgrade": "hunter_bow",
		"color": Color(0.32, 0.66, 0.4)},
	"acolyte": {"name": "Acolyte", "role": "Healer and support",
		"desc": "Heals you and Brann, smites with holy light. Main stats: STR for the mace, INT for healing.",
		"attack": "melee", "reach": 54.0, "arc": 120.0, "atk_cd": 0.5, "atk_stat": "str",
		"hp_mult": 1.0, "sp_mult": 1.3, "crit_bonus": 0.0, "skills": ["heal", "holy_light"],
		"wtype": "mace", "starter": "wooden_mace", "upgrade": "iron_mace",
		"color": Color(0.95, 0.93, 0.84)},
	"thief": {"name": "Thief", "role": "Fast critical striker",
		"desc": "Very fast, critical hits, poison and stealth. Main stat: AGI.",
		"attack": "melee", "reach": 50.0, "arc": 110.0, "atk_cd": 0.3, "atk_stat": "agi",
		"hp_mult": 0.95, "sp_mult": 1.0, "crit_bonus": 0.08, "skills": ["envenom", "cloak"],
		"wtype": "dagger", "starter": "rusty_dagger", "upgrade": "twin_daggers",
		"color": Color(0.33, 0.33, 0.4)},
}

## Skills unlock by JOB level ("unlock"). "short" is the label on touch buttons.
var SKILLS := {
	"bash": {"name": "Bash", "short": "BASH", "job": "swordsman", "sp": 6, "cd": 2.5, "unlock": 1,
		"desc": "Lunge and strike for 220% damage with big knockback."},
	"whirl": {"name": "Whirl Strike", "short": "WHIRL", "job": "swordsman", "sp": 14, "cd": 6.0, "unlock": 3,
		"desc": "Spin and hit everything around you for 160% damage."},
	"fire_bolt": {"name": "Fire Bolt", "short": "FIRE", "job": "mage", "sp": 5, "cd": 1.4, "unlock": 1,
		"desc": "A bolt of fire for 200% damage. Fire beats Earth."},
	"frost_nova": {"name": "Frost Nova", "short": "NOVA", "job": "mage", "sp": 16, "cd": 8.0, "unlock": 3,
		"desc": "Freeze everything around you for 2 seconds, 110% Water damage."},
	"double_shot": {"name": "Double Shot", "short": "DOUBLE", "job": "archer", "sp": 6, "cd": 2.0, "unlock": 1,
		"desc": "Two arrows at once, 130% damage each."},
	"arrow_rain": {"name": "Arrow Rain", "short": "RAIN", "job": "archer", "sp": 14, "cd": 7.0, "unlock": 3,
		"desc": "Arrows fall on an area: 260% damage to everything inside."},
	"heal": {"name": "Heal", "short": "HEAL", "job": "acolyte", "sp": 10, "cd": 4.0, "unlock": 1,
		"desc": "Heal yourself and allies nearby. Stronger with INT."},
	"holy_light": {"name": "Holy Light", "short": "HOLY", "job": "acolyte", "sp": 12, "cd": 3.5, "unlock": 3,
		"desc": "A bolt of light for 260% Holy damage."},
	"envenom": {"name": "Envenom", "short": "VENOM", "job": "thief", "sp": 6, "cd": 3.0, "unlock": 1,
		"desc": "A poisoned stab: 150% damage, then poison for 5 seconds."},
	"cloak": {"name": "Cloak", "short": "CLOAK", "job": "thief", "sp": 12, "cd": 10.0, "unlock": 3,
		"desc": "Vanish for 4 seconds. Monsters lose you, and your next hit is a big critical."},
}

var ELEMENT_COLORS := {
	"neutral": Color(0.85, 0.85, 0.85),
	"fire": Color(1.0, 0.45, 0.3),
	"water": Color(0.4, 0.7, 1.0),
	"earth": Color(0.75, 0.6, 0.35),
	"wind": Color(0.6, 0.95, 0.6),
	"holy": Color(1.0, 0.95, 0.6),
}


func monster(id: String) -> Dictionary:
	return MONSTERS.get(id, {})


func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


func card(id: String) -> Dictionary:
	return CARDS.get(id, {})


func item_name(id: String) -> String:
	if ITEMS.has(id):
		return str(ITEMS[id]["name"])
	if CARDS.has(id):
		return str(CARDS[id]["name"])
	return id


func job(id: String) -> Dictionary:
	return JOBS.get(id, JOBS["swordsman"])
