extends Node
## All game content lives here as plain data.
## To add a monster, item or card, add one entry. Later this can be loaded
## from CSV files exported from a spreadsheet.

var MONSTERS := {
	"mochi": {
		"name": "Mochi", "level": 1,
		"hp": 45, "atk": 7, "def": 2, "speed": 70.0, "xp": 12, "gold": [3, 7],
		"element": "earth", "race": "jelly", "size": 13.0,
		"color": Color(0.56, 0.86, 0.45), "ai": "hopper", "aggressive": false,
		"card": "mochi_card",
		"loot": [["mochi_goo", 0.55], ["red_potion", 0.05], ["ore", 0.08]],
	},
	"fire_mochi": {
		"name": "Fire Mochi", "level": 3,
		"hp": 62, "atk": 10, "def": 3, "speed": 80.0, "xp": 18, "gold": [5, 10],
		"element": "fire", "race": "jelly", "size": 14.0,
		"color": Color(1.0, 0.55, 0.38), "ai": "hopper", "aggressive": true,
		"card": "fire_mochi_card",
		"loot": [["mochi_goo", 0.5], ["red_potion", 0.06], ["ore", 0.12]],
	},
	"thornling": {
		"name": "Thornling", "level": 4,
		"hp": 58, "atk": 9, "def": 4, "speed": 0.0, "xp": 20, "gold": [6, 12],
		"element": "earth", "race": "plant", "size": 15.0,
		"color": Color(0.35, 0.68, 0.38), "ai": "shooter", "aggressive": true,
		"card": "thornling_card",
		"loot": [["ore", 0.18], ["red_potion", 0.06]],
	},
	"buzzbee": {
		"name": "Buzzbee", "assist": true, "level": 4,
		"hp": 40, "atk": 9, "def": 1, "speed": 105.0, "xp": 17, "gold": [4, 9],
		"element": "wind", "race": "insect", "size": 12.0,
		"color": Color(1.0, 0.82, 0.25), "ai": "charger", "aggressive": true,
		"card": "buzzbee_card",
		"loot": [["ore", 0.12], ["red_potion", 0.05]],
	},
	"hopkin": {
		"name": "Hopkin", "assist": true, "level": 1,
		"hp": 30, "atk": 5, "def": 1, "speed": 120.0, "xp": 11, "gold": [6, 12],
		"element": "neutral", "race": "beast", "size": 11.0,
		"color": Color(0.96, 0.93, 0.88), "ai": "hopper", "aggressive": false,
		"card": "hopkin_card",
		"loot": [["red_potion", 0.08], ["mochi_goo", 0.2]],
	},
	"twin_mochi": {
		"name": "Twin Mochi", "level": 2,
		"hp": 55, "atk": 7, "def": 2, "speed": 70.0, "xp": 14, "gold": [4, 9],
		"element": "water", "race": "jelly", "size": 14.0,
		"color": Color(0.45, 0.72, 1.0), "ai": "hopper", "aggressive": false,
		"card": "twin_mochi_card", "splits_into": "mochi_bit",
		"loot": [["mochi_goo", 0.6], ["ore", 0.06]],
	},
	"mochi_bit": {
		"name": "Mochi Bit", "level": 1, "fragment": "twin_mochi",
		"hp": 18, "atk": 4, "def": 1, "speed": 90.0, "xp": 4, "gold": [1, 3],
		"element": "water", "race": "jelly", "size": 8.0,
		"color": Color(0.55, 0.8, 1.0), "ai": "hopper", "aggressive": true,
		"card": "twin_mochi_card",
		"loot": [["mochi_goo", 0.2]],
	},
	"shroomp": {
		"name": "Shroomp", "level": 3,
		"hp": 70, "atk": 9, "def": 3, "speed": 45.0, "xp": 20, "gold": [5, 11],
		"element": "earth", "race": "plant", "size": 14.0,
		"color": Color(0.92, 0.38, 0.38), "ai": "spore", "aggressive": true,
		"card": "shroomp_card",
		"loot": [["red_potion", 0.07], ["ore", 0.1]],
	},
	"pebblet": {
		"name": "Pebblet", "level": 4,
		"hp": 120, "atk": 12, "def": 12, "speed": 45.0, "xp": 26, "gold": [8, 14],
		"element": "earth", "race": "golem", "size": 16.0,
		"color": Color(0.62, 0.6, 0.58), "ai": "brute", "aggressive": true,
		"card": "pebblet_card",
		"loot": [["ore", 0.35]],
	},
	"cactling": {
		"name": "Cactling", "level": 4,
		"hp": 65, "atk": 9, "def": 4, "speed": 0.0, "xp": 22, "gold": [6, 12],
		"element": "earth", "race": "plant", "size": 14.0,
		"color": Color(0.4, 0.72, 0.36), "ai": "shooter", "aggressive": true, "spread": 3,
		"card": "cactling_card",
		"loot": [["ore", 0.15], ["red_potion", 0.05]],
	},
	"clackle": {
		"name": "Clackle", "assist": true, "level": 3,
		"hp": 75, "atk": 10, "def": 8, "speed": 95.0, "xp": 22, "gold": [6, 12],
		"element": "water", "race": "aquatic", "size": 14.0,
		"color": Color(0.95, 0.45, 0.35), "ai": "charger", "aggressive": true,
		"card": "clackle_card",
		"loot": [["ore", 0.12], ["red_potion", 0.05]],
	},
	"wisp": {
		"name": "Wisp", "cast_sensor": true, "level": 6,
		"hp": 60, "atk": 13, "def": 2, "speed": 70.0, "xp": 30, "gold": [8, 15],
		"element": "water", "race": "spirit", "size": 12.0,
		"color": Color(0.55, 0.82, 1.0), "ai": "caster", "aggressive": true,
		"card": "wisp_card",
		"loot": [["ore", 0.15], ["red_potion", 0.06]],
	},
	"nightwing": {
		"name": "Nightwing", "assist": true, "level": 6,
		"hp": 55, "atk": 12, "def": 2, "speed": 125.0, "xp": 28, "gold": [7, 14],
		"element": "shadow", "race": "beast", "size": 12.0,
		"color": Color(0.42, 0.33, 0.58), "ai": "charger", "aggressive": true,
		"card": "nightwing_card",
		"loot": [["ore", 0.12], ["red_potion", 0.06]],
	},
	"skelly_pup": {
		"name": "Skelly Pup", "assist": true, "level": 7,
		"hp": 90, "atk": 14, "def": 6, "speed": 85.0, "xp": 34, "gold": [9, 16],
		"element": "shadow", "race": "undead", "size": 14.0,
		"color": Color(0.93, 0.91, 0.85), "ai": "brute", "aggressive": true,
		"card": "skelly_pup_card",
		"loot": [["ore", 0.2], ["red_potion", 0.06]],
	},
	"ember_imp": {
		"name": "Ember Imp", "cast_sensor": true, "level": 7,
		"hp": 70, "atk": 13, "def": 3, "speed": 75.0, "xp": 32, "gold": [9, 16],
		"element": "fire", "race": "demon", "size": 13.0,
		"color": Color(1.0, 0.45, 0.28), "ai": "shooter", "aggressive": true, "mobile": true,
		"card": "ember_imp_card",
		"loot": [["ore", 0.2], ["red_potion", 0.06]],
	},
	"king_mochi": {
		"name": "King Mochi", "level": 8,
		"hp": 1100, "atk": 16, "def": 8, "speed": 60.0, "xp": 320, "gold": [140, 180],
		"element": "earth", "race": "jelly", "size": 46.0,
		"color": Color(0.62, 0.9, 0.52), "ai": "boss", "aggressive": true,
		"card": "king_mochi_card",
		"loot": [["ore", 1.0], ["red_potion", 1.0]],
	},
}

var ITEMS := {
	"red_potion": {"name": "Red Potion", "type": "use", "heal": 70, "heal_pct": 0.1, "price": 25,
		"desc": "Restores 10% of max HP (at least 70). Quick key: Q."},
	"mochi_goo": {"name": "Mochi Goo", "type": "junk", "sell": 4,
		"desc": "Sticky. Merchants buy it."},
	"ore": {"name": "Bright Ore", "type": "material", "sell": 10,
		"desc": "Used by the blacksmith to refine gear."},
	# Cooking (see Cooking): ingredients drop from monsters, dishes give a buff.
	"meadow_herb": {"name": "Meadow Herb", "type": "ingredient", "sell": 6,
		"desc": "A fragrant herb from Mochi Meadow. Hana cooks with it."},
	"wild_honey": {"name": "Wild Honey", "type": "ingredient", "sell": 6,
		"desc": "Sweet and sticky. Buzzbees guard it jealously."},
	"glow_mushroom": {"name": "Glow Mushroom", "type": "ingredient", "sell": 6,
		"desc": "Glows faintly in the dark. Tastes better than it looks."},
	"ember_pepper": {"name": "Ember Pepper", "type": "ingredient", "sell": 6,
		"desc": "Warm to the touch. Hot to the tongue."},
	"frost_berry": {"name": "Frost Berry", "type": "ingredient", "sell": 6,
		"desc": "Cold, sour and crunchy."},
	"mochi_daifuku": {"name": "Mochi Daifuku", "type": "food", "sell": 20,
		"desc": "Max HP +10% for 10 minutes."},
	"ember_ramen": {"name": "Ember Pepper Ramen", "type": "food", "sell": 20,
		"desc": "Attack +8% for 10 minutes."},
	"frost_sorbet": {"name": "Frost Berry Sorbet", "type": "food", "sell": 20,
		"desc": "SP comes back 30% faster for 10 minutes."},
	"mushroom_soup": {"name": "Glow Mushroom Soup", "type": "food", "sell": 20,
		"desc": "Potions heal 20% more for 10 minutes."},
	"honey_skewer": {"name": "Honey Skewer", "type": "food", "sell": 20,
		"desc": "Move speed +10% for 10 minutes."},
	"herb_omelette": {"name": "Herb Omelette", "type": "food", "sell": 20,
		"desc": "XP +15% for 10 minutes."},
	"pet_treat": {"name": "Pet Treat", "type": "treat", "price": 40,
		"desc": "Use it on a weakened monster to try to tame it, or feed your pet."},
	# Gear stats are percentages (the gear list): "pct" is the item's bonus,
	# 0.07 = 7%. Weapons add Attack, armor cuts damage taken, garments add
	# Max HP and shoes add move speed. "tier" 1-5; tiers 3-5 are crafted by
	# Gaspar ("craft": [gold, ore]) after your first clear of floor "unlock".
	# Weapons: "wtype" decides which job can use them.
	"training_sword": {"name": "Training Sword", "type": "weapon", "wtype": "sword", "tier": 1, "pct": 0.01, "slots": 1,
		"desc": "Light and honest."},
	"iron_sword": {"name": "Iron Sword", "type": "weapon", "wtype": "sword", "tier": 2, "pct": 0.04, "slots": 1, "price": 260,
		"desc": "A real blade from Pim's stall."},
	"tidesteel_sword": {"name": "Tidesteel Sword", "type": "weapon", "wtype": "sword", "tier": 3, "pct": 0.07, "slots": 1, "craft": [4000, 6], "unlock": 40,
		"desc": "Forged from steel that sank in the Sunken Garden. Always cool to the touch."},
	"gravewarden_blade": {"name": "Gravewarden Blade", "type": "weapon", "wtype": "sword", "tier": 4, "pct": 0.11, "slots": 1, "craft": [12000, 12], "unlock": 100,
		"desc": "Carried by the catacomb wardens. It hums near the restless dead."},
	"bannerbreaker": {"name": "Bannerbreaker", "type": "weapon", "wtype": "sword", "tier": 5, "pct": 0.15, "slots": 1, "craft": [30000, 18], "unlock": 160,
		"desc": "Gaspar's finest. Made to cut through the Ashen Banner."},
	"apprentice_staff": {"name": "Apprentice Staff", "type": "weapon", "wtype": "staff", "tier": 1, "pct": 0.01, "slots": 1,
		"desc": "Still smells of the academy."},
	"oak_staff": {"name": "Oak Staff", "type": "weapon", "wtype": "staff", "tier": 2, "pct": 0.04, "slots": 1, "price": 260,
		"desc": "Old oak with a humming crystal."},
	"tidecaller_staff": {"name": "Tidecaller Staff", "type": "weapon", "wtype": "staff", "tier": 3, "pct": 0.07, "slots": 1, "craft": [4000, 6], "unlock": 40,
		"desc": "A pearl that remembers the tide sits in its crook."},
	"gravelight_staff": {"name": "Gravelight Staff", "type": "weapon", "wtype": "staff", "tier": 4, "pct": 0.11, "slots": 1, "craft": [12000, 12], "unlock": 100,
		"desc": "Its pale flame lit the way out of the catacombs."},
	"ashen_scepter": {"name": "Ashen Scepter", "type": "weapon", "wtype": "staff", "tier": 5, "pct": 0.15, "slots": 1, "craft": [30000, 18], "unlock": 160,
		"desc": "Ember-glass from the Ashen Barracks. Warm, and a little angry."},
	"short_bow": {"name": "Short Bow", "type": "weapon", "wtype": "bow", "tier": 1, "pct": 0.01, "slots": 1,
		"desc": "Good for rabbits. And Mochis."},
	"hunter_bow": {"name": "Hunter Bow", "type": "weapon", "wtype": "bow", "tier": 2, "pct": 0.04, "slots": 1, "price": 260,
		"desc": "A long, quiet bow."},
	"tidereed_bow": {"name": "Tidereed Bow", "type": "weapon", "wtype": "bow", "tier": 3, "pct": 0.07, "slots": 1, "craft": [4000, 6], "unlock": 40,
		"desc": "Bent from a reed that grew under water. Springy."},
	"gravestring_bow": {"name": "Gravestring Bow", "type": "weapon", "wtype": "bow", "tier": 4, "pct": 0.11, "slots": 1, "craft": [12000, 12], "unlock": 100,
		"desc": "The string never snaps. Nobody knows what it's made of."},
	"ashen_longbow": {"name": "Ashen Longbow", "type": "weapon", "wtype": "bow", "tier": 5, "pct": 0.15, "slots": 1, "craft": [30000, 18], "unlock": 160,
		"desc": "Arrows leave a trail of sparks."},
	"wooden_mace": {"name": "Wooden Mace", "type": "weapon", "wtype": "mace", "tier": 1, "pct": 0.01, "slots": 1,
		"desc": "Blessed, probably."},
	"iron_mace": {"name": "Iron Mace", "type": "weapon", "wtype": "mace", "tier": 2, "pct": 0.04, "slots": 1, "price": 260,
		"desc": "Heavy enough to make a point."},
	"pearl_mace": {"name": "Pearl Mace", "type": "weapon", "wtype": "mace", "tier": 3, "pct": 0.07, "slots": 1, "craft": [4000, 6], "unlock": 40,
		"desc": "A giant pearl on a handle. Surprisingly holy."},
	"gravebell_mace": {"name": "Gravebell Mace", "type": "weapon", "wtype": "mace", "tier": 4, "pct": 0.11, "slots": 1, "craft": [12000, 12], "unlock": 100,
		"desc": "Rings like a funeral bell. The undead hate it."},
	"ashen_warhammer": {"name": "Ashen Warhammer", "type": "weapon", "wtype": "mace", "tier": 5, "pct": 0.15, "slots": 1, "craft": [30000, 18], "unlock": 160,
		"desc": "Blessed in the barracks forge. Hits like a sermon."},
	"rusty_dagger": {"name": "Rusty Dagger", "type": "weapon", "wtype": "dagger", "tier": 1, "pct": 0.01, "slots": 1,
		"desc": "Quick, if not pretty."},
	"twin_daggers": {"name": "Twin Daggers", "type": "weapon", "wtype": "dagger", "tier": 2, "pct": 0.04, "slots": 1, "price": 260,
		"desc": "A matched pair. Very fast."},
	"tidefang_daggers": {"name": "Tidefang Daggers", "type": "weapon", "wtype": "dagger", "tier": 3, "pct": 0.07, "slots": 1, "craft": [4000, 6], "unlock": 40,
		"desc": "Eel-tooth blades from the Sunken Garden."},
	"gravewhisper_daggers": {"name": "Gravewhisper Daggers", "type": "weapon", "wtype": "dagger", "tier": 4, "pct": 0.11, "slots": 1, "craft": [12000, 12], "unlock": 100,
		"desc": "They make no sound at all."},
	"ashen_fangs": {"name": "Ashen Fangs", "type": "weapon", "wtype": "dagger", "tier": 5, "pct": 0.15, "slots": 1, "craft": [30000, 18], "unlock": 160,
		"desc": "A pair of black blades with ember edges."},
	# Armor (any job): cuts the damage you take.
	"cloth_tunic": {"name": "Cloth Tunic", "type": "armor", "tier": 1, "pct": 0.01, "slots": 1,
		"desc": "Comfy. Not very protective."},
	"leather_vest": {"name": "Leather Vest", "type": "armor", "tier": 2, "pct": 0.04, "slots": 1, "price": 220,
		"desc": "Sturdy leather with one card slot."},
	"tidescale_mail": {"name": "Tidescale Mail", "type": "armor", "tier": 3, "pct": 0.07, "slots": 1, "craft": [4000, 6], "unlock": 40,
		"desc": "Fish-scale plates that shed blows like water."},
	"gravewarden_plate": {"name": "Gravewarden Plate", "type": "armor", "tier": 4, "pct": 0.11, "slots": 1, "craft": [12000, 12], "unlock": 100,
		"desc": "Bone-white plate from the catacomb wardens."},
	"ashen_banner_coat": {"name": "Ashen Banner Coat", "type": "armor", "tier": 5, "pct": 0.15, "slots": 1, "craft": [30000, 18], "unlock": 160,
		"desc": "Cut like the Banner's own coats. They'll recognise it."},
	# Garments (any job): more Max HP.
	"travelers_cape": {"name": "Traveler's Cape", "type": "garment", "tier": 2, "pct": 0.04, "price": 300,
		"desc": "Keeps the rain off and the scrapes shallow."},
	"tidecloak": {"name": "Tidecloak", "type": "garment", "tier": 3, "pct": 0.07, "craft": [2000, 3], "unlock": 40,
		"desc": "Sea-green and always a little damp."},
	"gravecloak": {"name": "Gravecloak", "type": "garment", "tier": 4, "pct": 0.11, "craft": [6000, 6], "unlock": 100,
		"desc": "Heavy, grey and very warm."},
	"ashen_mantle": {"name": "Ashen Mantle", "type": "garment", "tier": 5, "pct": 0.15, "craft": [15000, 9], "unlock": 160,
		"desc": "Smells faintly of smoke. In a good way."},
	# Shoes (any job): faster on your feet.
	"sturdy_boots": {"name": "Sturdy Boots", "type": "shoes", "tier": 2, "pct": 0.04, "price": 300,
		"desc": "Broken in already."},
	"tidewalkers": {"name": "Tidewalkers", "type": "shoes", "tier": 3, "pct": 0.07, "craft": [2000, 3], "unlock": 40,
		"desc": "Never slip, even on wet stone."},
	"gravestep_boots": {"name": "Gravestep Boots", "type": "shoes", "tier": 4, "pct": 0.11, "craft": [6000, 6], "unlock": 100,
		"desc": "Quiet soles for quiet halls."},
	"ashen_greaves": {"name": "Ashen Greaves", "type": "shoes", "tier": 5, "pct": 0.15, "craft": [15000, 9], "unlock": 160,
		"desc": "March like the Banner does."},
	# Accessories: keepsakes dropped by the Ashen Banner. Two slots, no doubles.
	"garricks_signet": {"name": "Garrick's Signet", "type": "accessory", "member": "swordsman",
		"desc": "Garrick's ring. Max HP +10%."},
	"wrens_prism": {"name": "Wren's Prism", "type": "accessory", "member": "mage",
		"desc": "Wren's focusing prism. Skill power +12%."},
	"ilses_rosary": {"name": "Ilse's Rosary", "type": "accessory", "member": "priest",
		"desc": "Ilse's prayer beads. Max SP +15%, SP regen +15%."},
	"veys_fang": {"name": "Vey's Fang", "type": "accessory", "member": "assassin",
		"desc": "A tooth on a cord. Critical +5%."},
	"dorrans_charm": {"name": "Dorran's Charm", "type": "accessory", "member": "paladin",
		"desc": "A little shield charm. Damage taken -8%."},
	"corvins_seal": {"name": "Corvin's Seal", "type": "accessory", "member": "leader",
		"desc": "The Marshal's own seal. Damage +10%."},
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
	"hopkin_card": {"name": "Hopkin Card", "slot": "armor", "monster": "hopkin",
		"desc": "Move speed +8%. Stamina comes back 25% faster."},
	"twin_mochi_card": {"name": "Twin Mochi Card", "slot": "weapon", "monster": "twin_mochi",
		"desc": "+25% damage to Jelly monsters (every kind of Mochi)."},
	"shroomp_card": {"name": "Shroomp Card", "slot": "armor", "monster": "shroomp",
		"desc": "Max SP +25%."},
	"pebblet_card": {"name": "Pebblet Card", "slot": "armor", "monster": "pebblet",
		"desc": "Defense +12."},
	"cactling_card": {"name": "Cactling Card", "slot": "weapon", "monster": "cactling",
		"desc": "Skill damage +20%."},
	"clackle_card": {"name": "Clackle Card", "slot": "armor", "monster": "clackle",
		"desc": "Max HP +8%, Defense +5."},
	"wisp_card": {"name": "Wisp Card", "slot": "weapon", "monster": "wisp",
		"desc": "Your attacks become Water. Water deals +50% to Fire monsters."},
	"nightwing_card": {"name": "Nightwing Card", "slot": "weapon", "monster": "nightwing",
		"desc": "Critical chance +8%."},
	"skelly_pup_card": {"name": "Skelly Pup Card", "slot": "weapon", "monster": "skelly_pup",
		"desc": "+35% damage to Undead monsters."},
	"ember_imp_card": {"name": "Ember Imp Card", "slot": "weapon", "monster": "ember_imp",
		"desc": "Attack speed +12%."},
}

var JOB_ORDER := ["swordsman", "mage", "archer", "acolyte", "thief"]

var JOBS := {
	"swordsman": {"name": "Swordsman", "role": "Tough melee fighter", "difficulty": "Easy",
		"desc": "Hits hard up close and takes a beating. Main stat: STR.",
		"attack": "melee", "reach": 60.0, "arc": 140.0, "atk_cd": 0.42, "atk_stat": "str",
		"hp_mult": 1.15, "sp_mult": 0.9, "crit_bonus": 0.0, "skills": ["bash", "whirl", "guard"], "passives": ["sword_mastery", "toughness", "riposte"],
		"wtype": "sword", "starter": "training_sword", "upgrade": "iron_sword",
		"color": Color(0.3, 0.5, 0.95)},
	"mage": {"name": "Mage", "role": "Ranged magic", "difficulty": "Normal",
		"desc": "Fragile, but blasts from afar and freezes crowds. Main stat: INT.",
		"attack": "bolt", "reach": 340.0, "arc": 0.0, "atk_cd": 0.55, "atk_stat": "int",
		"hp_mult": 0.85, "sp_mult": 1.5, "crit_bonus": 0.0, "skills": ["fire_bolt", "frost_nova", "thunderstorm"], "passives": ["spell_mastery", "mana_flow", "arcane_shield"],
		"wtype": "staff", "starter": "apprentice_staff", "upgrade": "oak_staff",
		"color": Color(0.55, 0.36, 0.85)},
	"archer": {"name": "Archer", "role": "Long-range shooter", "difficulty": "Easy",
		"desc": "Shoots from the longest range and rains arrows on groups. Main stat: DEX.",
		"attack": "arrow", "reach": 380.0, "arc": 0.0, "atk_cd": 0.48, "atk_stat": "dex",
		"hp_mult": 0.95, "sp_mult": 1.0, "crit_bonus": 0.03, "skills": ["double_shot", "arrow_rain", "charge_arrow"], "passives": ["sharp_eye", "steady_aim", "fleet_foot"],
		"wtype": "bow", "starter": "short_bow", "upgrade": "hunter_bow",
		"color": Color(0.32, 0.66, 0.4)},
	"acolyte": {"name": "Acolyte", "role": "Healer and support", "difficulty": "Normal",
		"desc": "Heals you and Brann, smites with holy light. Main stat: INT (mace, heals and Holy Light).",
		"attack": "melee", "reach": 54.0, "arc": 120.0, "atk_cd": 0.5, "atk_stat": "int",
		"hp_mult": 0.85, "sp_mult": 1.3, "crit_bonus": 0.0, "skills": ["heal", "holy_light", "blessing"], "passives": ["divine_protection", "demon_bane", "mace_mastery"],
		"wtype": "mace", "starter": "wooden_mace", "upgrade": "iron_mace",
		"color": Color(0.95, 0.93, 0.84)},
	"thief": {"name": "Thief", "role": "Fast critical striker", "difficulty": "Hard",
		"desc": "Very fast, critical hits, poison and stealth. Nimble: 15% of hits miss you. Main stat: AGI.",
		"attack": "melee", "reach": 50.0, "arc": 110.0, "atk_cd": 0.42, "atk_stat": "agi",
		"hp_mult": 1.05, "sp_mult": 1.0, "crit_bonus": 0.05, "skills": ["envenom", "cloak", "backstab"], "passives": ["double_attack", "improve_dodge", "dagger_mastery"],
		"wtype": "dagger", "starter": "rusty_dagger", "upgrade": "twin_daggers",
		"color": Color(0.33, 0.33, 0.4)},
}

## Skills. Every job level gives 1 skill point. Points learn a skill (rank 1)
## or raise its rank (max 3). Actives go in your 2 skill slots; passives work
## on their own while you're that job. A job at Job Lv 10 is "mastered": its
## learned actives can be equipped by your other jobs too.
## "per_rank": how much stronger each rank above 1 makes an active.
var SKILLS := {
	# ---- Swordsman
	"bash": {"name": "Bash", "short": "BASH", "job": "swordsman", "type": "active", "sp": 6, "cd": 2.5, "per_rank": 0.3,
		"desc": "Lunge and strike for 220% damage with big knockback.", "ranks": "+30% damage per rank. Rank 3 also stuns for 1 s."},
	"whirl": {"name": "Whirl Strike", "short": "WHIRL", "job": "swordsman", "type": "active", "sp": 14, "cd": 6.0, "per_rank": 0.25,
		"desc": "Spin and hit everything around you for 160% damage.", "ranks": "+25% damage per rank. Rank 3 hits a wider circle."},
	"guard": {"name": "Guard", "short": "GUARD", "job": "swordsman", "type": "active", "sp": 10, "cd": 12.0, "per_rank": 0.0,
		"desc": "Raise your guard for 3 s: take 50% less damage and barely get pushed.", "ranks": "+1 s and 10% less damage per rank."},
	"sword_mastery": {"name": "Sword Mastery", "job": "swordsman", "type": "passive", "desc": "+8% damage per rank."},
	"toughness": {"name": "Toughness", "job": "swordsman", "type": "passive", "desc": "+8% max HP per rank."},
	"riposte": {"name": "Riposte", "job": "swordsman", "type": "passive", "desc": "After a dodge roll, your next attack within 1.5 s deals +25% damage per rank."},
	# ---- Mage
	"fire_bolt": {"name": "Fire Bolt", "short": "FIRE", "job": "mage", "type": "active", "sp": 5, "cd": 1.4, "per_rank": 0.2,
		"desc": "A bolt of fire for 200% damage. Fire beats Earth.", "ranks": "+20% damage per rank."},
	"frost_nova": {"name": "Frost Nova", "short": "NOVA", "job": "mage", "type": "active", "sp": 16, "cd": 11.0, "per_rank": 0.2,
		"desc": "Freeze everything around you for 2 seconds, 110% Water damage.", "ranks": "+20% damage and +0.5 s freeze per rank."},
	"thunderstorm": {"name": "Thunderstorm", "short": "STORM", "job": "mage", "type": "active", "sp": 18, "cd": 13.0, "per_rank": 0.25,
		"desc": "Call 3 lightning strikes around your target, 120% Wind damage each.", "ranks": "+25% damage per rank. Rank 3 calls 5 strikes."},
	"spell_mastery": {"name": "Spell Mastery", "job": "mage", "type": "passive", "desc": "+6% skill damage per rank."},
	"mana_flow": {"name": "Mana Flow", "job": "mage", "type": "passive", "desc": "+30% SP regeneration per rank."},
	"arcane_shield": {"name": "Arcane Shield", "job": "mage", "type": "passive", "desc": "Take 6% less damage per rank."},
	# ---- Archer
	"double_shot": {"name": "Double Shot", "short": "DOUBLE", "job": "archer", "type": "active", "sp": 6, "cd": 2.0, "per_rank": 0.25,
		"desc": "Two arrows at once, 130% damage each.", "ranks": "+25% damage per rank."},
	"arrow_rain": {"name": "Arrow Rain", "short": "RAIN", "job": "archer", "type": "active", "sp": 14, "cd": 7.0, "per_rank": 0.3,
		"desc": "Arrows fall on an area: 260% damage to everything inside.", "ranks": "+30% damage per rank."},
	"charge_arrow": {"name": "Charge Arrow", "short": "CHARGE", "job": "archer", "type": "active", "sp": 8, "cd": 5.0, "per_rank": 0.3,
		"desc": "A heavy arrow for 300% damage that knocks monsters far back.", "ranks": "+30% damage per rank."},
	"sharp_eye": {"name": "Sharp Eye", "job": "archer", "type": "passive", "desc": "+5% critical chance per rank."},
	"steady_aim": {"name": "Steady Aim", "job": "archer", "type": "passive", "desc": "+8% damage per rank."},
	"fleet_foot": {"name": "Fleet Foot", "job": "archer", "type": "passive", "desc": "+6% move speed and 10% cheaper dodge rolls per rank."},
	# ---- Acolyte
	"heal": {"name": "Heal", "short": "HEAL", "job": "acolyte", "type": "active", "sp": 10, "cd": 4.0, "per_rank": 0.25,
		"desc": "Heal allies nearby, and yourself a little. Stronger with INT, up to 40% of max HP.", "ranks": "+25% healing and +5% to the limit per rank."},
	"holy_light": {"name": "Holy Light", "short": "HOLY", "job": "acolyte", "type": "active", "sp": 12, "cd": 3.5, "per_rank": 0.35,
		"desc": "A bolt of light for 300% Holy damage.", "ranks": "+35% damage per rank."},
	"blessing": {"name": "Blessing", "short": "BLESS", "job": "acolyte", "type": "active", "sp": 16, "cd": 24.0, "per_rank": 0.0,
		"desc": "For 12 s you deal 15% more damage and take 15% less.", "ranks": "+5% to both per rank."},
	"divine_protection": {"name": "Divine Protection", "job": "acolyte", "type": "passive", "desc": "Take 6% less damage per rank."},
	"demon_bane": {"name": "Demon Bane", "job": "acolyte", "type": "passive", "desc": "+15% damage to undead and demons per rank."},
	"mace_mastery": {"name": "Mace Mastery", "job": "acolyte", "type": "passive", "desc": "+10% damage per rank."},
	# ---- Thief
	"envenom": {"name": "Envenom", "short": "VENOM", "job": "thief", "type": "active", "sp": 6, "cd": 3.0, "per_rank": 0.2,
		"desc": "A poisoned stab: 150% damage, then poison for 5 seconds. The poison is stronger against tough enemies.", "ranks": "+20% damage and poison per rank."},
	"cloak": {"name": "Cloak", "short": "CLOAK", "job": "thief", "type": "active", "sp": 12, "cd": 10.0, "per_rank": 0.0,
		"desc": "Vanish for 4 seconds. Monsters lose you, and your next hit is a big critical.", "ranks": "+1 s and a stronger ambush per rank."},
	"backstab": {"name": "Backstab", "short": "STAB", "job": "thief", "type": "active", "sp": 8, "cd": 4.0, "per_rank": 0.2,
		"desc": "Blink behind the enemy you're fighting (or the nearest one) and stab for 250%. Breaks an enemy healer's spell.", "ranks": "+20% damage per rank."},
	"double_attack": {"name": "Double Attack", "job": "thief", "type": "passive", "desc": "Basic attacks have a 7% chance per rank to hit twice."},
	"improve_dodge": {"name": "Improve Dodge", "job": "thief", "type": "passive", "desc": "Dodge rolls keep you immune a little longer and cost 8% less per rank."},
	"dagger_mastery": {"name": "Dagger Mastery", "job": "thief", "type": "passive", "desc": "+5% damage per rank."},
}

## Skill remodels: two other versions of every active skill, unlocked at rank 3.
## Each trades something for something else (rank bonuses still apply).
## sp_mult / cd_mult change the skill's SP cost and cooldown.
## Checked with sim/remodels.py: none beats its base skill by more than 15%
## where it's strong, and each is weaker somewhere else.
var REMODELS := {
	"bash": {
		"a": {"name": "Cleave", "short": "CLEAVE", "desc": "Swing through a wide cone: 145% to every monster in front. No stun."},
		"b": {"name": "Shield Slam", "short": "SLAM", "desc": "A short slam for 120% that stuns for 2.5 s."},
	},
	"whirl": {
		"a": {"name": "Cyclone", "short": "CYCLONE", "desc": "Spin for 2 s while you move: 4 hits of 45% around you."},
		"b": {"name": "Taunting Spin", "short": "TAUNT", "desc": "Spin for 80%. Every monster hit attacks only you for 4 s."},
	},
	"guard": {
		"a": {"name": "Counter Guard", "short": "COUNTER", "desc": "Guard lasts 2 s, but each hit you take strikes back at monsters next to you for 120%."},
		"b": {"name": "Rally", "short": "RALLY", "desc": "Cuts 40% damage instead of 70%, but also shields companions near you."},
	},
	"fire_bolt": {
		"a": {"name": "Meteor", "short": "METEOR", "sp_mult": 2.0, "desc": "After 1 s a meteor hits everything in a big circle for 90%. Costs double SP."},
		"b": {"name": "Chain Fire", "short": "CHAIN", "desc": "A bolt for 75% that jumps to 2 more monsters nearby."},
	},
	"frost_nova": {
		"a": {"name": "Frost Wall", "short": "WALL", "desc": "A wall of ice in front of you for 4 s that monsters can't walk through. Monsters on the line take 80% and freeze for 1 s."},
		"b": {"name": "Shatter", "short": "SHATTER", "desc": "Freezes for half as long, but frozen monsters take 30% more damage from everything."},
	},
	"thunderstorm": {
		"a": {"name": "Spear", "short": "SPEAR", "cd_mult": 1.7, "desc": "One huge strike on your target for 300%. Longer cooldown."},
		"b": {"name": "Storm Cloud", "short": "CLOUD", "desc": "A cloud follows you for 6 s and zaps the nearest monster every second for 30%."},
	},
	"double_shot": {
		"a": {"name": "Scatter", "short": "SCATTER", "desc": "5 arrows in a fan, 70% each."},
		"b": {"name": "Pierce", "short": "PIERCE", "desc": "One arrow for 160% that flies through every monster in a line."},
	},
	"arrow_rain": {
		"a": {"name": "Lingering Rain", "short": "LINGER", "desc": "130% on landing, then arrows keep falling for 3 s: 50% each second, and monsters inside are slowed."},
		"b": {"name": "Arrow Storm", "short": "STORM", "desc": "Arrows burst out around you: 180% to everything close and a strong push away."},
	},
	"charge_arrow": {
		"a": {"name": "Snipe", "short": "SNIPE", "cd_mult": 1.15, "desc": "Hold the button to draw for up to 2 s: 250% to 500%. No knockback."},
		"b": {"name": "Pin Shot", "short": "PIN", "desc": "270% and the monster is pinned in place for 2 s instead of knocked back."},
	},
	"heal": {
		"a": {"name": "Sanctuary", "short": "SANCT", "cd_mult": 1.5, "desc": "A circle of light that heals everyone inside over 6 s (150% of a Heal in total)."},
		"b": {"name": "Quick Prayer", "short": "PRAYER", "cd_mult": 0.5, "desc": "Half the healing, half the cooldown."},
	},
	"holy_light": {
		"a": {"name": "Exorcism", "short": "EXORC", "desc": "345% to undead, demons and spirits, 270% to everything else."},
		"b": {"name": "Holy Cross", "short": "CROSS", "desc": "A cross of light on the target: each beam deals 95%, and the middle is hit by both."},
	},
	"blessing": {
		"a": {"name": "Party Blessing", "short": "PARTY", "desc": "Lasts 8 s, but companions near you are blessed too."},
		"b": {"name": "Battle Hymn", "short": "HYMN", "desc": "15% more damage than Blessing gives, but no damage reduction."},
	},
	"envenom": {
		"a": {"name": "Plague", "short": "PLAGUE", "desc": "Stab for 120%. When a poisoned monster dies, its poison spreads to 2 monsters nearby at half strength."},
		"b": {"name": "Venom Burst", "short": "BURST", "desc": "Stab for 120%. If the monster is already poisoned, all of the poison left hits at once, then fresh poison starts."},
	},
	"cloak": {
		"a": {"name": "Smoke Bomb", "short": "SMOKE", "desc": "You and companions near you vanish for 3 s and nearby monsters lose track of you. No ambush bonus."},
		"b": {"name": "Quick Fade", "short": "FADE", "cd_mult": 0.5, "desc": "Vanish for 2 s with half the cooldown. Smaller ambush (x1.5)."},
	},
	"backstab": {
		"a": {"name": "Shadow Step", "short": "STEP", "desc": "Reaches twice as far and you blink back to where you were after the stab. 200%."},
		"b": {"name": "Gouge", "short": "GOUGE", "desc": "Stab for 170% and stun the monster for 1.5 s."},
	},
}

## Companions you can recruit in town (up to MAX_PARTY at once). Their stats
## are shares of yours: hp_mult x your max HP, atk_mult x your attack.
var COMPANIONS := {
	"brann": {"name": "Brann", "role": "tank", "title": "Shield knight",
		"desc": "Charges in, and every 8 s shouts \"Over here!\" to pull nearby monsters onto himself.",
		"hp_mult": 1.3, "def_mult": 1.4, "atk_mult": 0.45, "attack_cd": 1.0, "range": 0.0,
		"color": Color(0.72, 0.75, 0.82), "accent": Color(0.3, 0.45, 0.85), "npc_pos": Vector2(470.0, 380.0), "hair": Color(0.4, 0.26, 0.16)},
	"sena": {"name": "Sena", "role": "healer", "title": "Wandering cleric",
		"desc": "Heals whoever is hurt most (20% of their max HP every 5 s) and throws small holy bolts.",
		"hp_mult": 0.8, "def_mult": 0.9, "atk_mult": 0.25, "attack_cd": 1.4, "range": 260.0,
		"color": Color(0.96, 0.94, 0.88), "accent": Color(0.95, 0.75, 0.3), "npc_pos": Vector2(760.0, 340.0), "hair": Color(0.95, 0.85, 0.55)},
	"kit": {"name": "Kit", "role": "archer", "title": "Forest scout",
		"desc": "Shoots from a distance and fires a 3-arrow volley every 10 s.",
		"hp_mult": 0.75, "def_mult": 0.8, "atk_mult": 0.6, "attack_cd": 0.9, "range": 320.0,
		"color": Color(0.45, 0.62, 0.38), "accent": Color(0.55, 0.36, 0.2), "npc_pos": Vector2(880.0, 560.0), "hair": Color(0.55, 0.32, 0.18)},
}
const COMPANION_ORDER := ["brann", "sena", "kit"]

## Achievements: each one unlocks a title you can show under your name.
const ACHIEVEMENTS := [
	{"id": "first_steps", "name": "First Steps", "desc": "Finish the tutorial.", "title": "Rookie"},
	{"id": "king_slayer", "name": "King Slayer", "desc": "Defeat King Mochi in the Grove.", "title": "Mochi Slayer"},
	{"id": "party_of_three", "name": "Party of Three", "desc": "Travel with two companions.", "title": "Leader"},
	{"id": "job_master", "name": "Job Master", "desc": "Master a job (Job Lv 10).", "title": "Specialist"},
	{"id": "all_jobs", "name": "All-Rounder", "desc": "Master all five jobs.", "title": "Grandmaster"},
	{"id": "collector", "name": "Collector", "desc": "Find 5 different cards.", "title": "Collector"},
	{"id": "full_album", "name": "Complete Album", "desc": "Find every card.", "title": "Curator"},
	{"id": "shiny", "name": "Shiny", "desc": "Refine a gear slot to +5 at Gaspar's.", "title": "Polished"},
	{"id": "floor_10", "name": "Climber", "desc": "Clear Nether Tower floor 10.", "title": "Climber"},
	{"id": "floor_50", "name": "Sky Walker", "desc": "Clear Nether Tower floor 50.", "title": "Sky Walker"},
	{"id": "floor_100", "name": "Cloud Breaker", "desc": "Clear Nether Tower floor 100.", "title": "Cloud Breaker", "full": true},
	{"id": "floor_170", "name": "Top of the Tower", "desc": "Clear floor 200, the top of the Nether Tower.", "title": "Tower Master", "full": true},
	{"id": "daredevil", "name": "Daredevil", "desc": "Clear a floor you reached on the very risky route.", "title": "Daredevil"},
	{"id": "brave_belly", "name": "Brave Belly", "desc": "Beat the Ashen Banner without drinking a potion in the fight.", "title": "Iron Stomach"},
	{"id": "lucky_find", "name": "Lucky Find", "desc": "Defeat a rare monster in the Nether Tower.", "title": "Lucky"},
	{"id": "rare_hunter", "name": "Rare Hunter", "desc": "Defeat 10 rare monsters.", "title": "Treasure Hunter"},
	{"id": "banner_breaker", "name": "Banner Breaker", "desc": "Beat the Ashen Banner in the Nether Tower.", "title": "Banner Breaker"},
	{"id": "silencer", "name": "Silencer", "desc": "Interrupt Ilse's healing 10 times.", "title": "Silencer"},
	{"id": "level_100", "name": "Veteran", "desc": "Reach level 100.", "title": "Veteran"},
	{"id": "level_300", "name": "Champion", "desc": "Reach level 300.", "title": "Champion", "full": true},
	{"id": "level_500", "name": "Legend", "desc": "Reach the level cap, 500.", "title": "Legend", "full": true},
	{"id": "million", "name": "Heavy Hitter", "desc": "Deal 1,000,000 damage in one hit.", "title": "Heavy Hitter"},
	{"id": "billion", "name": "Earthshaker", "desc": "Deal 1,000,000,000 damage in one hit.", "title": "Earthshaker"},
	{"id": "weapon_100", "name": "Weapon Bond", "desc": "Raise a job's weapon mastery to 100.", "title": "Weaponmaster", "full": true},
	{"id": "reborn", "name": "Born Again", "desc": "Be reborn for the first time.", "title": "Reborn", "full": true},
	{"id": "laid_to_rest", "name": "Laid to Rest", "desc": "Defeat your past self.", "title": "Laid to Rest", "full": true},
	{"id": "not_yet", "name": "Not Yet", "desc": "Drive off the hooded figure.", "title": "Not Yet", "full": true},
	{"id": "first_pet", "name": "A New Friend", "desc": "Tame your first pet.", "title": "Tamer"},
	{"id": "field_boss", "name": "Big Game", "desc": "Defeat a field boss.", "title": "MVP Hunter"},
	{"id": "bounty_hunter", "name": "Bounty Hunter", "desc": "Finish 50 bounties.", "title": "Bounty Hunter"},
]

var ELEMENT_COLORS := {
	"neutral": Color(0.85, 0.85, 0.85),
	"fire": Color(1.0, 0.45, 0.3),
	"water": Color(0.4, 0.7, 1.0),
	"earth": Color(0.75, 0.6, 0.35),
	"wind": Color(0.6, 0.95, 0.6),
	"holy": Color(1.0, 0.95, 0.6),
	"shadow": Color(0.65, 0.5, 0.9),
}


func _ready() -> void:
	# The Nether Tower's own monsters (10 per biome plus a rare one).
	Bestiary.register(MONSTERS)


func monster(id: String) -> Dictionary:
	return MONSTERS.get(id, {})


func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


## Item types you wear (one of each is owned, not stacked).
const GEAR_TYPES := ["weapon", "armor", "head", "garment", "shoes", "accessory"]
## Slots that Gaspar refines (+1% to that slot's stat per level).
const REFINE_SLOTS := ["weapon", "armor", "garment", "shoes"]


func is_gear(id: String) -> bool:
	return str(item(id).get("type", "")) in GEAR_TYPES


## The keepsake each Ashen Banner member drops.
func keepsake_for(role: String) -> String:
	for id in ITEMS:
		if str(ITEMS[id].get("member", "")) == role:
			return str(id)
	return ""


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
