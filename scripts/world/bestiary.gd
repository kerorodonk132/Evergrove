class_name Bestiary
extends RefCounted
## The tower's own monsters: 10 per biome plus 1 rare. A floor only uses one
## monster per way of fighting (see distinct_roster).
## Each is a species (how it moves and fights, borrowed from a regular monster,
## and how it's drawn, see MonsterLook) with its own name, colour and element.
## Fragments and cards go to the species' regular monster, so they still help
## you craft cards. Rare monsters appear 5% of the time (one per floor at most).
##
## register() adds them all to Data.MONSTERS when the game starts.

## species: template = regular monster it fights like, race, look,
## mult = [hp, attack, defense, speed, size]
const SPECIES := {
	"slime": {"template": "mochi", "race": "jelly", "body": "slime", "eye": "dot", "extras": [], "mult": [1.0, 1.0, 1.0, 1.0, 1.0]},
	"toad": {"template": "hopkin", "race": "beast", "body": "round", "eye": "big", "extras": ["legs2", "mouth"], "mult": [1.1, 1.0, 1.0, 1.0, 1.1]},
	"beetle": {"template": "clackle", "race": "insect", "body": "shell", "eye": "dot", "extras": ["legs6", "horn"], "mult": [1.1, 1.0, 1.3, 1.0, 1.0]},
	"moth": {"template": "buzzbee", "race": "insect", "body": "oval", "eye": "big", "extras": ["wings4", "antennae"], "mult": [0.8, 1.0, 0.8, 1.1, 0.9]},
	"bat": {"template": "nightwing", "race": "beast", "body": "round", "eye": "angry", "extras": ["wings2", "ears", "fangs"], "mult": [0.85, 1.05, 0.8, 1.1, 0.9]},
	"golem": {"template": "pebblet", "race": "golem", "body": "square", "eye": "angry", "extras": ["fists"], "mult": [1.4, 1.1, 1.3, 0.85, 1.2]},
	"hound": {"template": "skelly_pup", "race": "beast", "body": "oval", "eye": "angry", "extras": ["legs4", "ears", "tail", "fangs"], "mult": [1.0, 1.1, 1.0, 1.1, 1.05]},
	"spirit": {"template": "wisp", "race": "spirit", "body": "ghost", "eye": "big", "extras": ["aura"], "mult": [0.9, 1.05, 0.8, 1.0, 1.0]},
	"imp": {"template": "ember_imp", "race": "demon", "body": "round", "eye": "angry", "extras": ["horns", "tail", "wings2small"], "mult": [1.0, 1.0, 1.0, 1.0, 1.0]},
	"sprout": {"template": "thornling", "race": "plant", "body": "tall", "eye": "dot", "extras": ["petals"], "mult": [1.0, 1.0, 1.0, 1.0, 1.0]},
	"spitter": {"template": "cactling", "race": "plant", "body": "spiky", "eye": "angry", "extras": [], "mult": [1.0, 1.0, 1.0, 1.0, 1.0]},
	"puff": {"template": "shroomp", "race": "plant", "body": "cap", "eye": "sleepy", "extras": ["spots"], "mult": [1.0, 1.0, 1.0, 1.0, 1.0]},
	"snail": {"template": "pebblet", "race": "beast", "body": "slime", "eye": "stalk", "extras": ["shell_spiral"], "mult": [1.3, 0.9, 1.5, 0.7, 1.05]},
	"serpent": {"template": "nightwing", "race": "beast", "body": "long", "eye": "angry", "extras": ["fangs"], "mult": [1.0, 1.1, 0.9, 1.0, 1.0]},
	"owl": {"template": "wisp", "race": "beast", "body": "bird", "eye": "huge", "extras": ["beak", "ears", "wings2small"], "mult": [1.0, 1.0, 1.0, 1.0, 1.05]},
	"jelly": {"template": "twin_mochi", "race": "jelly", "body": "slime", "eye": "dot", "extras": ["tentacles"], "mult": [1.0, 1.0, 1.0, 1.0, 1.0]},
	"boar": {"template": "skelly_pup", "race": "beast", "body": "oval", "eye": "angry", "extras": ["legs4", "tusks", "mane"], "mult": [1.3, 1.1, 1.1, 0.95, 1.15]},
	"fox": {"template": "buzzbee", "race": "beast", "body": "oval", "eye": "angry", "extras": ["legs4", "ears", "tail_bushy"], "mult": [0.9, 1.05, 0.9, 1.15, 1.0]},
	"eye": {"template": "wisp", "race": "demon", "body": "round", "eye": "one", "extras": ["tentacles"], "mult": [0.95, 1.1, 0.9, 1.0, 1.0]},
	"knight": {"template": "pebblet", "race": "golem", "body": "square", "eye": "visor", "extras": ["plume"], "mult": [1.4, 1.1, 1.5, 0.85, 1.15]},
	"lizard": {"template": "clackle", "race": "beast", "body": "long", "eye": "dot", "extras": ["legs4", "crest"], "mult": [1.0, 1.0, 1.1, 1.05, 1.0]},
}

## Per biome (same order as Biomes.LIST): 10 monsters [name, species, colour].
const NEW := [
	[["Violet Slime", "slime", Color(0.7, 0.5, 0.95)], ["Hall Toad", "toad", Color(0.6, 0.5, 0.8)], ["Dusk Moth", "moth", Color(0.75, 0.6, 0.95)],
		["Velvet Bat", "bat", Color(0.45, 0.3, 0.6)], ["Lilac Sprout", "sprout", Color(0.75, 0.55, 0.9)], ["Plum Beetle", "beetle", Color(0.5, 0.3, 0.6)],
		["Wandering Eye", "eye", Color(0.85, 0.8, 1.0)], ["Amethyst Golem", "golem", Color(0.6, 0.45, 0.8)], ["Shade Fox", "fox", Color(0.4, 0.35, 0.55)],
		["Hall Knight", "knight", Color(0.55, 0.5, 0.65)]],
	[["Moss Toad", "toad", Color(0.45, 0.65, 0.35)], ["Cellar Snail", "snail", Color(0.55, 0.6, 0.4)], ["Root Beetle", "beetle", Color(0.45, 0.38, 0.25)],
		["Damp Bat", "bat", Color(0.35, 0.42, 0.3)], ["Fern Sprout", "sprout", Color(0.4, 0.7, 0.35)], ["Mold Puff", "puff", Color(0.55, 0.7, 0.45)],
		["Burrow Fox", "fox", Color(0.55, 0.45, 0.3)], ["Lichen Golem", "golem", Color(0.5, 0.58, 0.42)], ["Mossy Hound", "hound", Color(0.4, 0.5, 0.32)],
		["Grub Slime", "slime", Color(0.7, 0.75, 0.45)]],
	[["Cap Toad", "toad", Color(0.85, 0.5, 0.6)], ["Glow Puff", "puff", Color(0.6, 0.9, 0.7)], ["Spore Moth", "moth", Color(0.8, 0.65, 0.9)],
		["Truffle Boar", "boar", Color(0.5, 0.38, 0.3)], ["Morel Snail", "snail", Color(0.7, 0.55, 0.45)], ["Myco Slime", "slime", Color(0.9, 0.6, 0.85)],
		["Gill Bat", "bat", Color(0.6, 0.45, 0.65)], ["Inkcap Spirit", "spirit", Color(0.5, 0.45, 0.6)], ["Fungal Knight", "knight", Color(0.7, 0.4, 0.5)],
		["Shelf Spitter", "spitter", Color(0.75, 0.6, 0.5)]],
	[["Lily Toad", "toad", Color(0.45, 0.75, 0.6)], ["Pond Snail", "snail", Color(0.5, 0.7, 0.75)], ["Dragonfly", "moth", Color(0.4, 0.8, 0.9)],
		["Koi Serpent", "serpent", Color(0.95, 0.55, 0.35)], ["Lotus Sprout", "sprout", Color(0.95, 0.7, 0.85)], ["Bubble Slime", "slime", Color(0.6, 0.85, 1.0)],
		["Reed Fox", "fox", Color(0.6, 0.6, 0.45)], ["Willow Spirit", "spirit", Color(0.6, 0.85, 0.75)], ["Garden Golem", "golem", Color(0.55, 0.65, 0.6)],
		["Marsh Owl", "owl", Color(0.75, 0.8, 0.85)]],
	[["Coal Slime", "slime", Color(0.35, 0.3, 0.3)], ["Bellows Toad", "toad", Color(0.8, 0.45, 0.3)], ["Spark Moth", "moth", Color(1.0, 0.75, 0.3)],
		["Anvil Golem", "golem", Color(0.45, 0.42, 0.42)], ["Ember Hound", "hound", Color(0.9, 0.4, 0.25)], ["Slag Snail", "snail", Color(0.55, 0.35, 0.3)],
		["Kiln Imp", "imp", Color(1.0, 0.5, 0.3)], ["Furnace Eye", "eye", Color(1.0, 0.6, 0.3)], ["Smith Knight", "knight", Color(0.6, 0.4, 0.35)],
		["Flare Lizard", "lizard", Color(1.0, 0.45, 0.25)]],
	[["Frost Toad", "toad", Color(0.7, 0.85, 1.0)], ["Snow Fox", "fox", Color(0.95, 0.97, 1.0)], ["Ice Beetle", "beetle", Color(0.55, 0.75, 0.95)],
		["Glacier Snail", "snail", Color(0.7, 0.82, 0.95)], ["Rime Moth", "moth", Color(0.85, 0.95, 1.0)], ["Frostfang Hound", "hound", Color(0.75, 0.85, 0.95)],
		["Icicle Bat", "bat", Color(0.55, 0.7, 0.9)], ["Slush Slime", "slime", Color(0.8, 0.9, 1.0)], ["Snowy Owl", "owl", Color(0.97, 0.98, 1.0)],
		["Hail Imp", "imp", Color(0.6, 0.8, 1.0)]],
	[["Dune Toad", "toad", Color(0.85, 0.72, 0.45)], ["Desert Fox", "fox", Color(0.9, 0.68, 0.4)], ["Sand Serpent", "serpent", Color(0.85, 0.75, 0.5)],
		["Ruin Golem", "golem", Color(0.75, 0.65, 0.48)], ["Scarab Beetle", "beetle", Color(0.25, 0.5, 0.45)], ["Mirage Spirit", "spirit", Color(0.95, 0.85, 0.6)],
		["Sun Spitter", "spitter", Color(0.6, 0.7, 0.35)], ["Tomb Bat", "bat", Color(0.55, 0.48, 0.4)], ["Sandstone Knight", "knight", Color(0.8, 0.68, 0.45)],
		["Basilisk", "lizard", Color(0.7, 0.65, 0.4)]],
	[["Briar Toad", "toad", Color(0.45, 0.55, 0.3)], ["Thorn Fox", "fox", Color(0.55, 0.4, 0.28)], ["Bramble Boar", "boar", Color(0.45, 0.35, 0.25)],
		["Rose Sprout", "sprout", Color(0.95, 0.35, 0.45)], ["Nettle Moth", "moth", Color(0.6, 0.75, 0.4)], ["Hedge Golem", "golem", Color(0.3, 0.5, 0.28)],
		["Vine Serpent", "serpent", Color(0.35, 0.6, 0.3)], ["Burr Spitter", "spitter", Color(0.55, 0.6, 0.3)], ["Maze Owl", "owl", Color(0.6, 0.5, 0.4)],
		["Thistle Knight", "knight", Color(0.6, 0.45, 0.7)]],
	[["Quartz Snail", "snail", Color(0.85, 0.85, 0.95)], ["Geode Toad", "toad", Color(0.6, 0.5, 0.85)], ["Prism Moth", "moth", Color(0.7, 0.9, 1.0)],
		["Shard Golem", "golem", Color(0.6, 0.75, 0.95)], ["Gleam Bat", "bat", Color(0.75, 0.7, 1.0)], ["Lumen Spirit", "spirit", Color(0.9, 0.95, 1.0)],
		["Facet Beetle", "beetle", Color(0.55, 0.8, 0.9)], ["Glimmer Eye", "eye", Color(0.8, 0.7, 1.0)], ["Diamond Fox", "fox", Color(0.85, 0.95, 1.0)],
		["Opal Slime", "slime", Color(0.95, 0.8, 0.95)]],
	[["Bone Hound", "hound", Color(0.9, 0.88, 0.8)], ["Crypt Bat", "bat", Color(0.35, 0.3, 0.4)], ["Tomb Spirit", "spirit", Color(0.55, 0.75, 0.65)],
		["Grave Snail", "snail", Color(0.5, 0.48, 0.45)], ["Ossuary Golem", "golem", Color(0.85, 0.82, 0.72)], ["Skull Beetle", "beetle", Color(0.85, 0.82, 0.75)],
		["Ghoul Toad", "toad", Color(0.5, 0.58, 0.45)], ["Wraith Eye", "eye", Color(0.6, 0.9, 0.75)], ["Bone Knight", "knight", Color(0.88, 0.86, 0.78)],
		["Lich Imp", "imp", Color(0.45, 0.4, 0.55)]],
	[["Gale Moth", "moth", Color(0.75, 0.85, 1.0)], ["Thunder Toad", "toad", Color(0.5, 0.6, 0.85)], ["Storm Hound", "hound", Color(0.45, 0.5, 0.7)],
		["Cloud Owl", "owl", Color(0.85, 0.88, 0.95)], ["Volt Beetle", "beetle", Color(0.95, 0.85, 0.3)], ["Rampart Knight", "knight", Color(0.55, 0.58, 0.65)],
		["Squall Spirit", "spirit", Color(0.7, 0.8, 0.95)], ["Sky Serpent", "serpent", Color(0.5, 0.65, 0.95)], ["Spark Imp", "imp", Color(0.95, 0.9, 0.4)],
		["Gust Fox", "fox", Color(0.7, 0.75, 0.85)]],
	[["Tin Toad", "toad", Color(0.7, 0.72, 0.75)], ["Gear Beetle", "beetle", Color(0.8, 0.62, 0.3)], ["Brass Moth", "moth", Color(0.85, 0.7, 0.35)],
		["Steam Golem", "golem", Color(0.6, 0.5, 0.4)], ["Spring Fox", "fox", Color(0.75, 0.6, 0.4)], ["Rivet Snail", "snail", Color(0.6, 0.62, 0.65)],
		["Lens Eye", "eye", Color(0.6, 0.85, 0.9)], ["Piston Knight", "knight", Color(0.7, 0.6, 0.45)], ["Coil Serpent", "serpent", Color(0.8, 0.55, 0.3)],
		["Oil Slime", "slime", Color(0.25, 0.25, 0.3)]],
	[["Ink Slime", "slime", Color(0.25, 0.22, 0.35)], ["Page Moth", "moth", Color(0.92, 0.88, 0.78)], ["Tome Toad", "toad", Color(0.5, 0.3, 0.35)],
		["Quill Owl", "owl", Color(0.4, 0.35, 0.5)], ["Shadow Hound", "hound", Color(0.25, 0.22, 0.32)], ["Scroll Serpent", "serpent", Color(0.9, 0.85, 0.7)],
		["Archive Golem", "golem", Color(0.45, 0.32, 0.25)], ["Whisper Spirit", "spirit", Color(0.45, 0.4, 0.65)], ["Reading Eye", "eye", Color(0.85, 0.8, 0.6)],
		["Librarian Imp", "imp", Color(0.5, 0.35, 0.6)]],
	[["Cloud Slime", "slime", Color(0.97, 0.98, 1.0)], ["Sky Fox", "fox", Color(0.8, 0.85, 0.95)], ["Breeze Moth", "moth", Color(0.75, 0.95, 0.85)],
		["Wind Serpent", "serpent", Color(0.6, 0.85, 0.95)], ["Isle Toad", "toad", Color(0.55, 0.75, 0.5)], ["Kite Bat", "bat", Color(0.7, 0.75, 0.9)],
		["Puffball", "puff", Color(0.95, 0.95, 0.9)], ["Updraft Spirit", "spirit", Color(0.8, 0.95, 1.0)], ["Feather Owl", "owl", Color(0.95, 0.85, 0.7)],
		["Aerie Knight", "knight", Color(0.75, 0.8, 0.9)]],
	[["Reef Toad", "toad", Color(0.95, 0.55, 0.45)], ["Coral Snail", "snail", Color(1.0, 0.6, 0.55)], ["Eel Serpent", "serpent", Color(0.35, 0.45, 0.4)],
		["Anemone Sprout", "sprout", Color(1.0, 0.5, 0.7)], ["Pearl Slime", "slime", Color(0.95, 0.93, 0.98)], ["Jelly Drifter", "jelly", Color(0.8, 0.6, 0.95)],
		["Lantern Eye", "eye", Color(0.95, 0.9, 0.5)], ["Shell Beetle", "beetle", Color(0.95, 0.75, 0.6)], ["Tide Spirit", "spirit", Color(0.5, 0.85, 0.95)],
		["Coral Golem", "golem", Color(0.95, 0.5, 0.45)]],
	[["Drill Hound", "hound", Color(0.55, 0.5, 0.48)], ["Recruit Toad", "toad", Color(0.7, 0.62, 0.5)], ["Ash Moth", "moth", Color(0.65, 0.62, 0.62)],
		["Sentry Owl", "owl", Color(0.5, 0.48, 0.5)], ["Banner Knight", "knight", Color(0.78, 0.2, 0.24)], ["Ash Slime", "slime", Color(0.6, 0.58, 0.6)],
		["Dummy Golem", "golem", Color(0.7, 0.55, 0.4)], ["War Boar", "boar", Color(0.5, 0.4, 0.35)], ["Courier Fox", "fox", Color(0.8, 0.4, 0.3)],
		["Quartermaster Imp", "imp", Color(0.65, 0.3, 0.3)]],
	[["Bog Toad", "toad", Color(0.45, 0.55, 0.25)], ["Leech Serpent", "serpent", Color(0.35, 0.3, 0.3)], ["Swamp Snail", "snail", Color(0.45, 0.5, 0.3)],
		["Miasma Puff", "puff", Color(0.6, 0.85, 0.35)], ["Muck Slime", "slime", Color(0.45, 0.5, 0.3)], ["Mosquito", "moth", Color(0.5, 0.55, 0.4)],
		["Rot Hound", "hound", Color(0.45, 0.5, 0.35)], ["Marsh Light", "spirit", Color(0.7, 1.0, 0.5)], ["Mire Golem", "golem", Color(0.35, 0.4, 0.25)],
		["Venom Lizard", "lizard", Color(0.5, 0.8, 0.3)]],
	[["Lava Slime", "slime", Color(1.0, 0.4, 0.15)], ["Magma Snail", "snail", Color(0.5, 0.25, 0.2)], ["Cinder Moth", "moth", Color(1.0, 0.6, 0.25)],
		["Obsidian Golem", "golem", Color(0.2, 0.18, 0.22)], ["Inferno Hound", "hound", Color(1.0, 0.35, 0.2)], ["Salamander", "lizard", Color(1.0, 0.5, 0.2)],
		["Ash Bat", "bat", Color(0.35, 0.28, 0.28)], ["Pyre Imp", "imp", Color(1.0, 0.4, 0.25)], ["Flame Eye", "eye", Color(1.0, 0.55, 0.2)],
		["Magma Serpent", "serpent", Color(0.95, 0.35, 0.15)]],
	[["Star Slime", "slime", Color(0.75, 0.8, 1.0)], ["Comet Fox", "fox", Color(0.85, 0.9, 1.0)], ["Moon Moth", "moth", Color(0.95, 0.95, 0.8)],
		["Astral Owl", "owl", Color(0.6, 0.6, 0.95)], ["Nebula Spirit", "spirit", Color(0.75, 0.55, 0.95)], ["Orbit Eye", "eye", Color(0.95, 0.9, 0.6)],
		["Meteor Golem", "golem", Color(0.45, 0.42, 0.55)], ["Starlight Serpent", "serpent", Color(0.4, 0.45, 0.8)], ["Lunar Toad", "toad", Color(0.9, 0.9, 0.85)],
		["Star Knight", "knight", Color(0.7, 0.72, 0.95)]],
	[["Gilded Slime", "slime", Color(1.0, 0.88, 0.45)], ["Halo Moth", "moth", Color(1.0, 0.97, 0.8)], ["Seraph Owl", "owl", Color(1.0, 0.95, 0.85)],
		["Summit Knight", "knight", Color(0.95, 0.85, 0.5)], ["Sun Lion", "hound", Color(1.0, 0.8, 0.4)], ["Radiant Spirit", "spirit", Color(1.0, 0.97, 0.75)],
		["Marble Golem", "golem", Color(0.92, 0.9, 0.92)], ["Celestial Serpent", "serpent", Color(0.95, 0.9, 0.6)], ["Throne Eye", "eye", Color(1.0, 0.85, 0.4)],
		["Gold Beetle", "beetle", Color(1.0, 0.82, 0.3)]],
]

## One rare monster per biome [name, species, colour].
const RARE := [
	["Duchess Slime", "slime", Color(0.85, 0.6, 1.0)],
	["Old Mossbeard", "golem", Color(0.35, 0.6, 0.3)],
	["Queen Amanita", "puff", Color(0.95, 0.25, 0.3)],
	["Golden Koi", "serpent", Color(1.0, 0.8, 0.3)],
	["Forgemaster Ignis", "knight", Color(1.0, 0.55, 0.2)],
	["Yeti King", "golem", Color(0.95, 0.97, 1.0)],
	["Pharaoh Scarab", "beetle", Color(1.0, 0.82, 0.3)],
	["Thistle Queen", "sprout", Color(0.85, 0.45, 0.95)],
	["Crystal Heart", "eye", Color(1.0, 0.5, 0.7)],
	["The Pale Warden", "knight", Color(0.95, 0.95, 1.0)],
	["Stormcaller Roc", "owl", Color(0.95, 0.9, 0.4)],
	["Grand Automaton", "knight", Color(0.95, 0.78, 0.35)],
	["Grand Librarian", "owl", Color(0.6, 0.4, 0.85)],
	["Sky Whale Calf", "slime", Color(0.6, 0.75, 0.95)],
	["Abyssal Angler", "eye", Color(0.3, 0.35, 0.5)],
	["Drill Sergeant Brak", "boar", Color(0.78, 0.2, 0.24)],
	["Grandmother Toad", "toad", Color(0.65, 0.45, 0.75)],
	["Phoenix Chick", "owl", Color(1.0, 0.6, 0.2)],
	["Shooting Star", "slime", Color(1.0, 0.95, 0.55)],
	["Celestial Fox", "fox", Color(1.0, 0.95, 0.8)],
]

## How a rare monster differs from its species.
const RARE_HP := 4.0
const RARE_ATK := 1.4
const RARE_DEF := 1.2
const RARE_SIZE := 1.35
const RARE_REWARD := 8.0


static func id_for(biome: int, name: String) -> String:
	return "t%02d_%s" % [biome, name.to_lower().replace(" ", "_").replace("-", "_")]


## The 10 monster ids of a biome, and its rare one.
static func ids_for_biome(biome: int) -> Array:
	var out: Array = []
	for e in NEW[biome]:
		out.append(id_for(biome, str(e[0])))
	return out


## Regular monsters that fight the same way as another one.
const FAMILY_ALIAS := {"fire_mochi": "mochi", "mochi_bit": "mochi"}


## How a monster fights: tower monsters borrow a regular monster's moves
## (its fragment), so a slime and a recoloured Mochi are the same family.
static func family(id: String) -> String:
	var m: Dictionary = Data.monster(id)
	var base := str(m.get("fragment", id)) if not m.is_empty() else id
	return str(FAMILY_ALIAS.get(base, base))


## A floor's roster with one monster per family, so no two look-alikes that
## fight the same way share a biome. The biome's own monsters come first; the
## themed regulars only fill families the biome doesn't have yet.
static func distinct_roster(biome: int, regulars: Array) -> Array:
	var out: Array = []
	var seen := {}
	for id in ids_for_biome(biome):
		var fam := family(str(id))
		if not seen.has(fam):
			seen[fam] = true
			out.append([str(id), "", null, ""])
	for entry in regulars:
		var fam := family(str(entry[0]))
		if not seen.has(fam):
			seen[fam] = true
			out.append(entry)
	return out


static func rare_id(biome: int) -> String:
	return id_for(biome, str(RARE[biome][0]))


static func register(monsters: Dictionary) -> void:
	for b in NEW.size():
		var biome: Dictionary = Biomes.LIST[b]
		for e in NEW[b]:
			monsters[id_for(b, str(e[0]))] = _make(monsters, b, biome, e, false)
		monsters[rare_id(b)] = _make(monsters, b, biome, RARE[b], true)


static func _make(monsters: Dictionary, b: int, biome: Dictionary, e: Array, rare: bool) -> Dictionary:
	var sp: Dictionary = SPECIES[str(e[1])]
	var tpl := str(sp["template"])
	var d: Dictionary = monsters[tpl].duplicate(true)
	var mult: Array = sp["mult"]
	d["name"] = str(e[0])
	d["hp"] = int(float(d["hp"]) * float(mult[0]))
	d["atk"] = int(maxf(1.0, float(d["atk"]) * float(mult[1])))
	d["def"] = int(float(d["def"]) * float(mult[2]))
	d["speed"] = float(d["speed"]) * float(mult[3])
	d["size"] = float(d["size"]) * float(mult[4])
	d["color"] = e[2]
	d["element"] = str(biome["element"]) if str(biome["element"]) != "neutral" else str(d["element"])
	# The catacombs are full of the dead.
	d["race"] = "undead" if b == 9 and str(sp["race"]) != "spirit" else str(sp["race"])
	d["aggressive"] = true
	d["fragment"] = str(d.get("fragment", tpl))
	if tpl != "twin_mochi":
		d.erase("splits_into")
	var parts := {"body": sp["body"], "eye": sp["eye"], "eyes": 2, "extras": (sp["extras"] as Array).duplicate()}
	parts["accent"] = (e[2] as Color).lightened(0.35)
	d["parts"] = parts
	d["rare"] = rare
	if rare:
		# Bigger, tougher, and worth it: 8x XP and gold, ore and potions.
		d["hp"] = int(float(d["hp"]) * RARE_HP)
		d["atk"] = int(float(d["atk"]) * RARE_ATK)
		d["def"] = int(float(d["def"]) * RARE_DEF)
		d["size"] = float(d["size"]) * RARE_SIZE
		d["xp"] = int(float(d["xp"]) * RARE_REWARD)
		var g: Array = d["gold"]
		d["gold"] = [int(float(g[0]) * RARE_REWARD), int(float(g[1]) * RARE_REWARD)]
		d["loot"] = [["ore", 1.0], ["ore", 1.0], ["ore", 1.0], ["red_potion", 1.0], ["red_potion", 1.0]]
	return d
