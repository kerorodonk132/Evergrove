class_name Biomes
extends RefCounted
## The Nether Tower's 20 biomes, one for every 10 floors (1-10, 11-20 ... 191-200).
## Each one sets the look (ground, scenery, colour tint, weather), the room
## layout and the monsters. Monsters are themed versions of the regular ones:
## [base kind, name ("" = keep), colour (null = keep), element ("" = keep)].
## The 10th floor of each biome is an Ashen Banner fight in that biome.
##
## Layouts (see MapBuilder._tower_layout): ring, scatter, islands, cross,
## pillars, colonnade, maze, crater.
## Weather (see Weather): motes, leaves, spores, bubbles, embers, snow, dust,
## sparkles, ash, rain, stars, sparks.

const LIST := [
	{"name": "Violet Halls", "base": Color(0.3, 0.24, 0.38), "plaza": Color(0.38, 0.3, 0.48),
		"flowers": [Color(0.85, 0.5, 1.0), Color(0.5, 0.9, 1.0)], "border": "pine", "prop": "rock",
		"layout": "ring", "tint": Color(1.0, 1.0, 1.0), "weather": "motes", "element": "neutral", "pitch": 1.0,
		"monsters": [["mochi", "", null, ""], ["hopkin", "", null, ""], ["buzzbee", "", null, ""], ["thornling", "", null, ""], ["twin_mochi", "", null, ""]]},
	{"name": "Mossy Cellars", "base": Color(0.2, 0.32, 0.22), "plaza": Color(0.3, 0.4, 0.27),
		"flowers": [Color(0.7, 0.95, 0.5), Color(1.0, 0.95, 0.6)], "border": "tree", "prop": "rock",
		"layout": "scatter", "tint": Color(0.92, 1.0, 0.92), "weather": "leaves", "element": "earth", "pitch": 0.97,
		"monsters": [["mochi", "Moss Mochi", Color(0.45, 0.72, 0.4), "earth"], ["thornling", "", null, ""], ["shroomp", "", null, ""],
		["pebblet", "Mossback", Color(0.5, 0.6, 0.45), ""], ["hopkin", "Moss Hopkin", Color(0.6, 0.75, 0.5), "earth"]]},
	{"name": "Mushroom Grotto", "base": Color(0.26, 0.2, 0.3), "plaza": Color(0.36, 0.26, 0.36),
		"flowers": [Color(1.0, 0.55, 0.75), Color(0.7, 0.6, 1.0)], "border": "mushroom", "prop": "mushroom",
		"layout": "islands", "tint": Color(1.0, 0.93, 1.0), "weather": "spores", "element": "earth", "pitch": 0.94,
		"monsters": [["shroomp", "", null, ""], ["mochi", "Spore Mochi", Color(0.78, 0.55, 0.85), "earth"], ["hopkin", "Puffcap Hopkin", Color(0.85, 0.6, 0.7), ""],
		["thornling", "Spore Thornling", Color(0.7, 0.5, 0.75), ""], ["buzzbee", "Gnatling", Color(0.6, 0.55, 0.7), ""]]},
	{"name": "Sunken Garden", "base": Color(0.2, 0.34, 0.38), "plaza": Color(0.28, 0.44, 0.46),
		"flowers": [Color(0.6, 0.95, 1.0), Color(1.0, 0.75, 0.85)], "border": "tree", "prop": "coral",
		"layout": "cross", "tint": Color(0.9, 0.97, 1.05), "weather": "bubbles", "element": "water", "pitch": 0.96,
		"monsters": [["twin_mochi", "", null, ""], ["clackle", "", null, ""], ["wisp", "", null, ""],
		["mochi", "Tide Mochi", Color(0.45, 0.65, 0.95), "water"], ["thornling", "Lily Thornling", Color(0.5, 0.8, 0.7), "water"]]},
	{"name": "Ember Forge", "base": Color(0.28, 0.17, 0.13), "plaza": Color(0.4, 0.23, 0.15),
		"flowers": [Color(1.0, 0.55, 0.2), Color(1.0, 0.85, 0.3)], "border": "lavarock", "prop": "lavarock",
		"layout": "pillars", "tint": Color(1.08, 0.93, 0.86), "weather": "embers", "element": "fire", "pitch": 1.03,
		"monsters": [["fire_mochi", "", null, ""], ["ember_imp", "", null, ""], ["pebblet", "Cinder Golem", Color(0.6, 0.35, 0.25), "fire"],
		["buzzbee", "Ember Bee", Color(1.0, 0.55, 0.25), "fire"], ["hopkin", "Forge Hopkin", Color(0.85, 0.5, 0.35), "fire"]]},
	{"name": "Frost Hollow", "base": Color(0.68, 0.76, 0.84), "plaza": Color(0.8, 0.87, 0.94),
		"flowers": [Color(0.75, 0.9, 1.0), Color(1.0, 1.0, 1.0)], "border": "ice", "prop": "ice",
		"layout": "scatter", "tint": Color(0.93, 0.98, 1.08), "weather": "snow", "element": "water", "pitch": 0.92,
		"monsters": [["mochi", "Frost Mochi", Color(0.7, 0.88, 1.0), "water"], ["hopkin", "Snow Hopkin", Color(0.95, 0.97, 1.0), "water"],
		["wisp", "Ice Wisp", Color(0.6, 0.9, 1.0), ""], ["clackle", "Frost Crab", Color(0.55, 0.75, 0.95), ""],
		["pebblet", "Glacier Golem", Color(0.65, 0.8, 0.95), "water"]]},
	{"name": "Sandstone Ruins", "base": Color(0.64, 0.54, 0.36), "plaza": Color(0.74, 0.64, 0.44),
		"flowers": [Color(0.95, 0.8, 0.45), Color(0.8, 0.6, 0.35)], "border": "sandstone", "prop": "pillar",
		"layout": "colonnade", "tint": Color(1.06, 1.0, 0.9), "weather": "dust", "element": "earth", "pitch": 1.0,
		"monsters": [["cactling", "", null, ""], ["mochi", "Dune Mochi", Color(0.9, 0.78, 0.5), "earth"], ["pebblet", "Sand Golem", Color(0.8, 0.68, 0.45), ""],
		["buzzbee", "Scarab", Color(0.3, 0.55, 0.45), "earth"], ["clackle", "Dust Crab", Color(0.85, 0.7, 0.5), "earth"]]},
	{"name": "Thorn Maze", "base": Color(0.21, 0.28, 0.17), "plaza": Color(0.29, 0.35, 0.21),
		"flowers": [Color(0.95, 0.35, 0.45), Color(0.75, 0.95, 0.45)], "border": "thornbush", "prop": "thornbush",
		"layout": "maze", "tint": Color(0.96, 1.0, 0.92), "weather": "leaves", "element": "wind", "pitch": 1.02,
		"monsters": [["thornling", "", null, ""], ["cactling", "Briar Spitter", Color(0.4, 0.55, 0.3), ""], ["hopkin", "Bramble Hopkin", Color(0.55, 0.45, 0.3), "wind"],
		["buzzbee", "Thorn Wasp", Color(0.9, 0.75, 0.2), ""], ["shroomp", "", null, ""]]},
	{"name": "Crystal Caverns", "base": Color(0.18, 0.2, 0.3), "plaza": Color(0.26, 0.29, 0.42),
		"flowers": [Color(0.6, 0.85, 1.0), Color(0.95, 0.6, 1.0)], "border": "crystal", "prop": "crystal",
		"layout": "crater", "tint": Color(0.96, 0.96, 1.1), "weather": "sparkles", "element": "holy", "pitch": 1.06,
		"monsters": [["pebblet", "Crystal Golem", Color(0.6, 0.75, 1.0), "holy"], ["wisp", "Prism Wisp", Color(0.85, 0.7, 1.0), "holy"],
		["mochi", "Gem Mochi", Color(0.5, 0.95, 0.9), "holy"], ["nightwing", "Crystal Bat", Color(0.55, 0.6, 0.95), ""],
		["clackle", "Geode Crab", Color(0.7, 0.55, 0.9), "holy"]]},
	{"name": "Bone Catacombs", "base": Color(0.24, 0.22, 0.22), "plaza": Color(0.32, 0.29, 0.28),
		"flowers": [Color(0.85, 0.82, 0.7), Color(0.55, 0.9, 0.75)], "border": "bones", "prop": "pillar",
		"layout": "maze", "tint": Color(0.92, 0.9, 0.96), "weather": "ash", "element": "shadow", "pitch": 0.9,
		"monsters": [["skelly_pup", "", null, ""], ["nightwing", "", null, ""], ["wisp", "Grave Wisp", Color(0.6, 0.9, 0.7), "shadow"],
		["ember_imp", "Bone Imp", Color(0.85, 0.82, 0.72), "shadow"], ["mochi", "Ghoul Mochi", Color(0.55, 0.6, 0.5), "shadow"]]},
	{"name": "Storm Ramparts", "base": Color(0.36, 0.38, 0.42), "plaza": Color(0.44, 0.46, 0.5),
		"flowers": [Color(0.8, 0.9, 1.0), Color(1.0, 0.95, 0.55)], "border": "pillar", "prop": "pillar",
		"layout": "cross", "tint": Color(0.9, 0.95, 1.05), "weather": "rain", "element": "wind", "pitch": 1.04,
		"monsters": [["buzzbee", "Storm Bee", Color(0.6, 0.75, 1.0), "wind"], ["nightwing", "Thunderwing", Color(0.35, 0.4, 0.6), "wind"],
		["wisp", "Storm Wisp", Color(0.75, 0.85, 1.0), "wind"], ["hopkin", "Gale Hopkin", Color(0.75, 0.8, 0.9), "wind"],
		["pebblet", "Rampart Golem", Color(0.55, 0.56, 0.6), ""]]},
	{"name": "Clockwork Workshop", "base": Color(0.32, 0.26, 0.2), "plaza": Color(0.42, 0.34, 0.24),
		"flowers": [Color(0.95, 0.75, 0.35), Color(0.7, 0.7, 0.75)], "border": "cog", "prop": "cog",
		"layout": "pillars", "tint": Color(1.04, 0.99, 0.9), "weather": "sparks", "element": "neutral", "pitch": 1.08,
		"monsters": [["pebblet", "Cog Golem", Color(0.75, 0.6, 0.35), ""], ["clackle", "Clockwork Crab", Color(0.8, 0.65, 0.35), ""],
		["buzzbee", "Wind-up Bee", Color(0.85, 0.7, 0.4), ""], ["hopkin", "Spring Hopkin", Color(0.7, 0.68, 0.65), ""],
		["cactling", "Rivet Turret", Color(0.6, 0.55, 0.5), ""]]},
	{"name": "Shadow Library", "base": Color(0.16, 0.14, 0.2), "plaza": Color(0.24, 0.2, 0.3),
		"flowers": [Color(0.6, 0.5, 0.9), Color(0.95, 0.85, 0.6)], "border": "shelf", "prop": "shelf",
		"layout": "colonnade", "tint": Color(0.88, 0.86, 1.0), "weather": "motes", "element": "shadow", "pitch": 0.88,
		"monsters": [["wisp", "Ink Wisp", Color(0.35, 0.3, 0.55), "shadow"], ["nightwing", "Page Bat", Color(0.9, 0.86, 0.75), ""],
		["ember_imp", "Shade Imp", Color(0.4, 0.3, 0.55), "shadow"], ["shroomp", "Dustcap", Color(0.6, 0.55, 0.6), "shadow"],
		["mochi", "Ink Mochi", Color(0.3, 0.28, 0.4), "shadow"]]},
	{"name": "Floating Isles", "base": Color(0.46, 0.64, 0.4), "plaza": Color(0.56, 0.72, 0.46),
		"flowers": [Color(1.0, 1.0, 1.0), Color(1.0, 0.85, 0.5)], "border": "cloud", "prop": "cloud",
		"layout": "islands", "tint": Color(1.02, 1.02, 1.08), "weather": "leaves", "element": "wind", "pitch": 1.1,
		"monsters": [["buzzbee", "Sky Bee", Color(0.7, 0.85, 1.0), "wind"], ["nightwing", "Cloudwing", Color(0.85, 0.88, 0.95), "wind"],
		["hopkin", "Sky Hopkin", Color(0.9, 0.92, 1.0), "wind"], ["wisp", "Breeze Wisp", Color(0.7, 1.0, 0.9), "wind"],
		["twin_mochi", "Cloud Mochi", Color(0.95, 0.96, 1.0), "wind"]]},
	{"name": "Coral Depths", "base": Color(0.15, 0.28, 0.38), "plaza": Color(0.21, 0.38, 0.48),
		"flowers": [Color(1.0, 0.55, 0.55), Color(1.0, 0.8, 0.4)], "border": "coral", "prop": "coral",
		"layout": "scatter", "tint": Color(0.86, 0.95, 1.08), "weather": "bubbles", "element": "water", "pitch": 0.93,
		"monsters": [["clackle", "Reef Crab", Color(0.95, 0.45, 0.4), ""], ["twin_mochi", "Jelly Mochi", Color(0.95, 0.6, 0.85), ""],
		["wisp", "Lantern Wisp", Color(0.95, 0.9, 0.5), "water"], ["thornling", "Urchin", Color(0.4, 0.3, 0.55), "water"],
		["hopkin", "Kelp Hopkin", Color(0.4, 0.65, 0.4), "water"]]},
	{"name": "Ashen Barracks", "base": Color(0.3, 0.28, 0.28), "plaza": Color(0.4, 0.36, 0.34),
		"flowers": [Color(0.78, 0.16, 0.2), Color(0.8, 0.8, 0.82)], "border": "banner", "prop": "pillar",
		"layout": "colonnade", "tint": Color(1.0, 0.95, 0.95), "weather": "ash", "element": "neutral", "pitch": 0.98,
		"monsters": [["pebblet", "Drill Golem", Color(0.6, 0.58, 0.6), ""], ["skelly_pup", "War Hound", Color(0.55, 0.45, 0.45), "neutral"],
		["ember_imp", "Banner Imp", Color(0.78, 0.25, 0.28), ""], ["nightwing", "Raven", Color(0.2, 0.2, 0.25), ""],
		["hopkin", "Recruit Hopkin", Color(0.7, 0.6, 0.55), ""]]},
	{"name": "Poison Bog", "base": Color(0.23, 0.29, 0.17), "plaza": Color(0.31, 0.35, 0.19),
		"flowers": [Color(0.6, 0.95, 0.3), Color(0.75, 0.5, 0.9)], "border": "deadtree", "prop": "mushroom",
		"layout": "islands", "tint": Color(0.95, 1.05, 0.88), "weather": "spores", "element": "earth", "pitch": 0.9,
		"monsters": [["shroomp", "Bog Shroomp", Color(0.55, 0.75, 0.3), ""], ["twin_mochi", "Sludge Mochi", Color(0.5, 0.6, 0.3), "earth"],
		["thornling", "Bog Thornling", Color(0.45, 0.5, 0.25), ""], ["buzzbee", "Mire Fly", Color(0.55, 0.65, 0.35), "earth"],
		["skelly_pup", "Bog Hound", Color(0.45, 0.5, 0.35), "earth"]]},
	{"name": "Molten Core", "base": Color(0.22, 0.12, 0.1), "plaza": Color(0.36, 0.16, 0.1),
		"flowers": [Color(1.0, 0.4, 0.15), Color(1.0, 0.75, 0.2)], "border": "lavarock", "prop": "lavarock",
		"layout": "crater", "tint": Color(1.1, 0.9, 0.85), "weather": "embers", "element": "fire", "pitch": 0.95,
		"monsters": [["fire_mochi", "Magma Mochi", Color(1.0, 0.4, 0.15), ""], ["ember_imp", "Inferno Imp", Color(1.0, 0.35, 0.2), ""],
		["pebblet", "Magma Golem", Color(0.5, 0.25, 0.2), "fire"], ["nightwing", "Ashwing", Color(0.35, 0.25, 0.25), "fire"],
		["cactling", "Cinder Spitter", Color(0.7, 0.3, 0.2), "fire"]]},
	{"name": "Starlit Observatory", "base": Color(0.14, 0.16, 0.3), "plaza": Color(0.22, 0.24, 0.42),
		"flowers": [Color(1.0, 0.95, 0.6), Color(0.7, 0.8, 1.0)], "border": "pillar", "prop": "crystal",
		"layout": "ring", "tint": Color(0.9, 0.92, 1.1), "weather": "stars", "element": "holy", "pitch": 1.05,
		"monsters": [["wisp", "Star Wisp", Color(1.0, 0.95, 0.6), "holy"], ["mochi", "Comet Mochi", Color(0.75, 0.85, 1.0), "holy"],
		["nightwing", "Night Owl", Color(0.45, 0.4, 0.6), ""], ["clackle", "Astral Crab", Color(0.6, 0.6, 0.95), "holy"],
		["hopkin", "Moon Hopkin", Color(0.9, 0.9, 0.8), "holy"]]},
	{"name": "The Summit", "base": Color(0.6, 0.58, 0.64), "plaza": Color(0.78, 0.72, 0.58),
		"flowers": [Color(1.0, 0.85, 0.35), Color(1.0, 1.0, 1.0)], "border": "pillar", "prop": "statue",
		"layout": "crater", "tint": Color(1.05, 1.02, 0.96), "weather": "sparkles", "element": "holy", "pitch": 1.0,
		"monsters": [["pebblet", "Gilded Golem", Color(0.95, 0.8, 0.4), "holy"], ["wisp", "Halo Wisp", Color(1.0, 0.95, 0.75), "holy"],
		["twin_mochi", "Crown Mochi", Color(1.0, 0.88, 0.45), "holy"], ["buzzbee", "Sentinel Bee", Color(0.95, 0.9, 0.7), "holy"],
		["ember_imp", "Seraph Imp", Color(1.0, 0.95, 0.85), "holy"]]},
]


## Which biome a floor is in (floors 1-10 are biome 0, 191-200 biome 19).
static func index_for_floor(f: int) -> int:
	return clampi((maxi(1, f) - 1) / 10, 0, LIST.size() - 1)


static func for_floor(f: int) -> Dictionary:
	return LIST[index_for_floor(f)]


## The variant dictionary used by Monster.apply_variant: name, color, element.
static func variant(entry: Array) -> Dictionary:
	var v := {}
	if str(entry[1]) != "":
		v["name"] = str(entry[1])
	if entry[2] != null:
		v["color"] = entry[2]
	if str(entry[3]) != "":
		v["element"] = str(entry[3])
	return v
