extends Node
## The player's progress, derived stats, saving and input setup.

signal changed
signal toast(text: String, color: Color)
signal leveled_up(new_level: int)
signal job_changed(job_id: String)

const SAVE_PATH := "user://thistlewake_save.json"
## The older backup is refreshed at most this often (seconds).
const BACKUP_AGE := 600.0
## Where the game saved before it was renamed from "Evergrove" (desktop only).
const OLD_SAVE_FOLDER := "Evergrove Demo"
const OLD_SAVE_FILE := "evergrove_save.json"
const MAX_LEVEL := 500
const MAX_JOB_LEVEL := 10
const MAX_STAT := 999
const MAX_WEAPON_LEVEL := 100
const POINTS_PER_LEVEL := 4
const FRAGMENTS_PER_CARD := 20
const MAX_REFINE := 5
## Percentage gear (see the gear list): base Attack without a weapon bonus,
## +1% per slot refine level, +0.1% Attack per weapon mastery level.
const BASE_ATK := 12.0
const REFINE_STEP := 0.01
const MASTERY_STEP := 0.001
const MAX_SKILL_RANK := 3
const STAT_KEYS := ["str", "agi", "vit", "int", "dex", "luk"]
const STAT_NAMES := {
	"str": "STR", "agi": "AGI", "vit": "VIT", "int": "INT", "dex": "DEX", "luk": "LUK",
}
const STAT_HELP := {
	"str": "Attack for Swordsman",
	"agi": "Attack and move speed; attack for Thief. A lot of it adds damage for other jobs too",
	"vit": "Max HP and defense",
	"int": "SP, skill power and healing; attack for Mage and Acolyte",
	"dex": "Shorter cooldowns; attack for Archer. A lot of it adds skill damage for other jobs too",
	"luk": "Crit chance and crit damage",
}
const REFINE_BASE_CHANCE := [100, 90, 75, 60, 50]

var level := 1
var xp := 0
var stat_points := 6
var stats := {}
var gold := 60
var job := "swordsman"
var job_levels := {}
var job_xp := {}
## Skill id -> rank (0-3). Ids are unique, so one dictionary covers every job.
var skill_ranks := {}
## Job id -> [slot 1 skill id, slot 2 skill id] ("" = empty slot).
var loadouts := {}
## Skill id -> chosen remodel ("a" or "b"; missing = base form), and the
## skills whose free first pick is used up.
var remodels := {}
var remodel_used := {}
var job_weapons := {}
## Job id -> weapon mastery level (0-100). Clearing tower floors raises the
## current job's mastery: Attack +0.1% per level.
var mastery := {}
## Set when the last load had to use a backup (the main save was damaged).
var loaded_backup := ""
var tower_floor := 1
var tower_best := 0
## 1 = climb floor by floor, 5 = risky route, 10 = very risky route.
var tower_route := 1
var items := {}
var owned := {}
var equipment := {}
var refine := {}
var refine_pity := {}
var slotted := {}
var cards := {}
var fragments := {}
## Every card ever found (for the album), achievements unlocked, and the
## title shown under your name ("" = none).
var cards_found := {}
var achievements := {}
var title := ""
var _checking := false
## True if a potion was drunk during the current tower King Mochi fight.
var potion_in_boss_fight := false
## Companions travelling with you (ids from Data.COMPANIONS), at most MAX_PARTY.
var party: Array = []
## What the party does: "attack", "defend" or "back".
var party_order := "attack"
const MAX_PARTY := 2
const ORDERS := ["attack", "defend", "back"]
const ORDER_NAMES := {"attack": "Attack my target", "defend": "Defend me", "back": "Stay back"}
const ORDER_SHORT := {"attack": "ATK!", "defend": "GUARD", "back": "BACK"}
var boss_kills := 0
var quest_done := false
var hp := 100.0
var sp := 30.0
var current_map := "town"
var kills := 0
var play_time := 0.0
var demo_end_shown := false
## A demo build: the tower stops at GameMap.DEMO_TOP_FLOOR. Not saved.
## Comes from Edition.FULL (tests change it to try both).
var demo := not Edition.FULL
## Set once the floor-50 finale has been shown (the end of the demo).
var finale_seen := false
## The tower's fighting styles already explained by a hint (see Monster.STYLE_HINTS).
var styles_seen := {}
## Tower hazards you've been told about (TowerHazards.HINTS).
var hazards_seen := {}
## One-time tips already shown (e.g. "perfect_dodge").
var tips_seen := {}
## Set once the opening scene (the Ashen Banner in Tansybrook) has played.
var prologue_seen := false
## The name you chose when Mira found you (the opening). "" until then.
var hero_name := ""
## Menu tabs that unlock as you play: id -> true once you've looked at it
## (false while it's still marked new). See FEATURES.
var features := {}
## Story moments already shown (Banner lines per floor, NPC chats...).
var story := {}

# ---- Rebirth (switches on the first time you clear floor 50) -------------
## True once the hooded figure has marked you on floor 50: from then on,
## falling above floor 50 means rebirth.
var rebirth_active := false
## How many times you've been reborn (your current life is rebirths + 1).
var rebirths := 0
## Stat points carried over from past lives (str/agi/vit/int/dex), added on
## top of the points you spend. Never shown as numbers to the player.
var rebirth_bonus := {}
## Your deepest floor in any life (tower_best is this life's).
var record_floor := 0
## Your past self, waiting where you last fell (see Ghost). Empty if none.
var ghost := {}
## Tower floors cleared in total, in every life (the torn pages follow it).
var floors_climbed := 0
## Torn pages of the hooded figure's journal picked up so far (Story.PAGES).
var pages_found := 0
## His notes on how you fight (see Journal). Kept through rebirth.
var journal := {}
## Your meetings with him (see HoodedFigure): met, driven (off), spared (he
## let you live), beaten (for real, past floor 200) and wait (floors before
## he may turn up again).
var hooded := {}

# ---- Life outside the tower (all kept through rebirth unless noted) -------
## Bounty board (see Bounties). Marks are the board's own currency.
var marks := 0
var bounty_offers: Array = []
var bounties: Array = []
var bounty_day := ""
var bounty_rerolls := 0
var bounty_week := ""
var bounty_week_done := 0
var bounties_done := 0
## Cooking (see Cooking): recipes you know; the meal you ate (reset on rebirth).
var recipes: Array = []
var meal := {}
## Pets (see Pets): kind -> {"bond", "hunger"}; the one that's out.
var pets := {}
var pet := ""
## Field bosses (see FieldBosses): map -> play time when it returns.
var field_boss_next := {}
var field_bosses_beaten := 0
## Each rebirth keeps this share of every stat you had (rebirths 1-10, then
## 11-20, 21-30, and after that).
const REBIRTH_RATES := [0.02, 0.01, 0.005, 0.001]
const REBIRTH_STATS := ["str", "agi", "vit", "int", "dex"]
const START_GOLD := 60

## Menu tabs that open up gradually, so a new player isn't shown everything at once.
const FEATURES := {
	"equip": {"name": "Bag", "toast": "New in your menu: the Bag. Equip gear, socket cards and see what you carry."},
	"cards": {"name": "Album", "toast": "New in your menu: the Album. Turn monster fragments into cards, and pick a title."},
	"party": {"name": "Party", "toast": "New in your menu: Party. See who travels with you, and send them back to town to swap."},
}
var seen_intro := false
## Guided start: index of the current tutorial step (99 = finished).
var tutorial_step := 0

# Runtime only (not saved)
var main = null
var boss_ref = null
## The field boss on this map, if one is out (its health bar shows at the top).
var field_boss_ref = null
## Ashen Banner members on the current tower boss floor (including fallen ones).
var rivals: Array = []
## Times the Ashen Banner was beaten, and Ilse's heals you've interrupted.
var rival_wins := 0
var heals_interrupted := 0
## Rare tower monsters defeated.
var rare_kills := 0
var use_touch := false
var touch_move := Vector2.ZERO
var in_game := false


func _ready() -> void:
	changed.connect(check_achievements)
	leveled_up.connect(_on_level_for_achievements)
	use_touch = OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available())
	_setup_input()
	_bring_over_old_save()
	new_game()


## The game used to be called Evergrove, which kept its save in a different
## folder. Copy that save over once so nobody loses their progress.
func _bring_over_old_save() -> void:
	if FileAccess.file_exists(SAVE_PATH) or OS.has_feature("web"):
		return
	var old := OS.get_user_data_dir().get_base_dir().path_join(OLD_SAVE_FOLDER).path_join(OLD_SAVE_FILE)
	if FileAccess.file_exists(old):
		DirAccess.copy_absolute(old, ProjectSettings.globalize_path(SAVE_PATH))


func _process(delta: float) -> void:
	if in_game and not get_tree().paused:
		play_time += delta


# ---------------------------------------------------------------- new / save

func new_game() -> void:
	level = 1
	xp = 0
	stat_points = 6
	stats = {"str": 1, "agi": 1, "vit": 1, "int": 1, "dex": 1, "luk": 1}
	gold = START_GOLD
	job = "swordsman"
	job_levels = {}
	job_xp = {}
	skill_ranks = {}
	loadouts = {}
	remodels = {}
	remodel_used = {}
	job_weapons = {}
	mastery = {}
	tower_floor = 1
	tower_best = 0
	tower_route = 1
	items = {"red_potion": 3}
	owned = {"cloth_tunic": true}
	for j in Data.JOB_ORDER:
		var jid := str(j)
		job_levels[jid] = 1
		job_xp[jid] = 0
		var starter := str(Data.job(jid)["starter"])
		owned[starter] = true
		job_weapons[jid] = starter
		loadouts[jid] = ["", ""]
		_learn_starting_skill(jid)
	equipment = {"weapon": "training_sword", "armor": "cloth_tunic", "head": "", "garment": "", "shoes": "", "acc1": "", "acc2": ""}
	refine = {}
	refine_pity = {}
	slotted = {}
	cards = {}
	fragments = {}
	party = []
	party_order = "attack"
	cards_found = {}
	achievements = {}
	title = ""
	boss_kills = 0
	rival_wins = 0
	heals_interrupted = 0
	rare_kills = 0
	quest_done = false
	current_map = "town"
	kills = 0
	play_time = 0.0
	demo_end_shown = false
	finale_seen = false
	styles_seen = {}
	hazards_seen = {}
	tips_seen = {}
	prologue_seen = false
	hero_name = ""
	features = {}
	story = {}
	rebirth_active = false
	rebirths = 0
	rebirth_bonus = {}
	record_floor = 0
	ghost = {}
	floors_climbed = 0
	pages_found = 0
	journal = {}
	hooded = {}
	marks = 0
	bounty_offers = []
	bounties = []
	bounty_day = ""
	bounty_rerolls = 0
	bounty_week = ""
	bounty_week_done = 0
	bounties_done = 0
	recipes = Cooking.STARTING.duplicate()
	meal = {}
	pets = {}
	pet = ""
	field_boss_next = {}
	field_bosses_beaten = 0
	seen_intro = false
	tutorial_step = 0
	var d := derived()
	hp = d["max_hp"]
	sp = d["max_sp"]
	changed.emit()


## True while a tower boss team is still standing: level-ups don't heal then.
func boss_fight_active() -> bool:
	if current_map != "tower":
		return false
	if boss_ref != null and is_instance_valid(boss_ref):
		return true
	return rivals_alive() > 0


func rivals_alive() -> int:
	var n := 0
	for r in rivals:
		if is_instance_valid(r) and not r.is_dead:
			n += 1
	return n


func _on_level_for_achievements(_l: int) -> void:
	check_achievements()


func has_save() -> bool:
	for path in _save_paths():
		if FileAccess.file_exists(path):
			return true
	return false


## The save and its two backups, newest first: the previous save, and an
## older one refreshed at most every BACKUP_AGE seconds.
func _save_paths() -> Array:
	return [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".bak2"]


## Removes the save and its backups (a fresh start in tests and benchmarks).
func delete_save() -> void:
	for path in _save_paths():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func save_game() -> void:
	var data := {
		"version": 2,
		"level": level, "xp": xp, "stat_points": stat_points, "stats": stats,
		"gold": gold, "job": job, "job_levels": job_levels, "job_xp": job_xp,
		"skill_ranks": skill_ranks, "loadouts": loadouts,
		"remodels": remodels, "remodel_used": remodel_used,
		"job_weapons": job_weapons, "mastery": mastery,
		"tower_floor": tower_floor, "tower_best": tower_best, "tower_route": tower_route, "items": items, "owned": owned, "equipment": equipment,
		"refine": refine, "refine_pity": refine_pity, "slotted": slotted,
		"cards": cards, "fragments": fragments, "party": party, "party_order": party_order,
		"cards_found": cards_found, "achievements": achievements, "title": title,
		"boss_kills": boss_kills, "rival_wins": rival_wins, "heals_interrupted": heals_interrupted, "rare_kills": rare_kills, "quest_done": quest_done, "hp": hp, "sp": sp,
		"current_map": current_map, "kills": kills, "play_time": play_time,
		"demo_end_shown": demo_end_shown, "seen_intro": seen_intro, "tutorial_step": tutorial_step,
		"finale_seen": finale_seen, "styles_seen": styles_seen, "hazards_seen": hazards_seen, "tips_seen": tips_seen, "prologue_seen": prologue_seen, "hero_name": hero_name, "features": features, "story": story,
		"rebirth_active": rebirth_active, "rebirths": rebirths, "rebirth_bonus": rebirth_bonus,
		"record_floor": record_floor, "ghost": ghost,
		"floors_climbed": floors_climbed, "pages_found": pages_found,
		"journal": journal, "hooded": hooded,
		"marks": marks, "bounty_offers": bounty_offers, "bounties": bounties, "bounty_day": bounty_day,
		"bounty_rerolls": bounty_rerolls, "bounty_week": bounty_week, "bounty_week_done": bounty_week_done,
		"bounties_done": bounties_done, "recipes": recipes, "meal": meal, "pets": pets, "pet": pet,
		"field_boss_next": field_boss_next, "field_bosses_beaten": field_bosses_beaten,
	}
	# Write to a temporary file first, so a crash mid-write can never leave a
	# half-written save; then keep the previous saves as backups.
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	var bak := SAVE_PATH + ".bak"
	var bak2 := SAVE_PATH + ".bak2"
	if FileAccess.file_exists(bak):
		var age: float = Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(bak2)) if FileAccess.file_exists(bak2) else INF
		if age >= BACKUP_AGE:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(bak), ProjectSettings.globalize_path(bak2))
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(bak))
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE_PATH)) != OK:
		# Some platforms won't rename over a file: write it directly instead.
		var direct := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct != null:
			direct.store_string(JSON.stringify(data))
			direct.close()


## A saved list (JSON numbers come back as floats; dictionaries are copied).
func _array(v) -> Array:
	if typeof(v) != TYPE_ARRAY:
		return []
	var out: Array = []
	for e in v:
		out.append((e as Dictionary).duplicate() if typeof(e) == TYPE_DICTIONARY else e)
	return out


## The next torn page you've earned but not picked up yet (1-based), or 0.
## Pages only drop once the hooded figure has marked you on floor 50.
func page_due() -> int:
	if not rebirth_active or pages_found >= Story.PAGES.size():
		return 0
	if floors_climbed < (pages_found + 1) * Story.PAGE_EVERY:
		return 0
	return pages_found + 1


## Reads the newest save that isn't damaged (falling back to the backups).
func _read_save() -> Dictionary:
	loaded_backup = ""
	for path in _save_paths():
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		# JSON.new().parse() reports a damaged file quietly, without an error.
		var json := JSON.new()
		var bad := json.parse(f.get_as_text()) != OK
		f.close()
		var parsed = null if bad else json.data
		if typeof(parsed) == TYPE_DICTIONARY and (parsed as Dictionary).has("level"):
			if path != SAVE_PATH:
				loaded_backup = str(path)
			return parsed
	return {}


func load_game() -> bool:
	var data := _read_save()
	if data.is_empty():
		return false
	new_game()
	level = int(data.get("level", 1))
	xp = int(data.get("xp", 0))
	stat_points = int(data.get("stat_points", 0))
	stats = _int_dict(data.get("stats", stats))
	for k in STAT_KEYS:
		if not stats.has(k):
			stats[k] = 1
	gold = int(data.get("gold", 0))
	var saved_levels := _int_dict(data.get("job_levels", {}))
	var saved_xp := _int_dict(data.get("job_xp", {}))
	var saved_weapons := _str_dict(data.get("job_weapons", {}))
	for jid in saved_levels:
		job_levels[jid] = saved_levels[jid]
	for jid in saved_xp:
		job_xp[jid] = saved_xp[jid]
	for jid in saved_weapons:
		job_weapons[jid] = saved_weapons[jid]
	_load_skills(data)
	_load_remodels(data)
	mastery = _int_dict(data.get("mastery", {}))
	if not data.has("mastery"):
		# Before v0.11 weapon levels belonged to each weapon: a job keeps its best.
		var old_levels := _int_dict(data.get("weapon_levels", {}))
		for w in old_levels:
			var wt := str(Data.item(str(w)).get("wtype", ""))
			for jid in Data.JOB_ORDER:
				if str(Data.job(str(jid))["wtype"]) == wt:
					mastery[str(jid)] = maxi(int(mastery.get(str(jid), 0)), mini(MAX_WEAPON_LEVEL, int(old_levels[w])))
	tower_floor = maxi(1, int(data.get("tower_floor", 1)))
	tower_best = int(data.get("tower_best", 0))
	tower_route = int(data.get("tower_route", 1))
	if not tower_route in [1, 5, 10]:
		tower_route = 1
	job = str(data.get("job", "swordsman"))
	if not Data.JOBS.has(job):
		job = "swordsman"
	items = _int_dict(data.get("items", {}))
	var saved_owned := _bool_dict(data.get("owned", {}))
	for oid in saved_owned:
		owned[oid] = saved_owned[oid]
	var saved_equipment := _str_dict(data.get("equipment", {}))
	for slot in saved_equipment:
		if equipment.has(slot):
			equipment[slot] = saved_equipment[slot]
	refine = _int_dict(data.get("refine", {}))
	refine_pity = _int_dict(data.get("refine_pity", {}))
	if int(data.get("version", 1)) < 2:
		# Before v0.11 refine belonged to each item; now it belongs to the slot.
		var old_refine := refine.duplicate()
		refine = {}
		refine_pity = {}
		for item_id in old_refine:
			var t := str(Data.item(str(item_id)).get("type", ""))
			if t in Data.REFINE_SLOTS:
				refine[t] = maxi(int(refine.get(t, 0)), mini(MAX_REFINE, int(old_refine[item_id])))
	slotted = _str_dict(data.get("slotted", {}))
	cards = _int_dict(data.get("cards", {}))
	fragments = _int_dict(data.get("fragments", {}))
	party = []
	var saved_party = data.get("party", null)
	if typeof(saved_party) == TYPE_ARRAY:
		for c in saved_party:
			if Data.COMPANIONS.has(str(c)) and not party.has(str(c)) and party.size() < MAX_PARTY:
				party.append(str(c))
	elif bool(data.get("companion_hired", false)):
		party = ["brann"]  # saves from before the party system
	party_order = str(data.get("party_order", "attack"))
	cards_found = {}
	var saved_found = data.get("cards_found", {})
	if typeof(saved_found) == TYPE_DICTIONARY:
		cards_found = saved_found
	for c in cards:
		if int(cards[c]) > 0:
			cards_found[str(c)] = true
	for item_id in slotted:
		if str(slotted[item_id]) != "":
			cards_found[str(slotted[item_id])] = true
	achievements = {}
	var saved_ach = data.get("achievements", {})
	if typeof(saved_ach) == TYPE_DICTIONARY:
		achievements = saved_ach
	title = str(data.get("title", ""))
	if not ORDERS.has(party_order):
		party_order = "attack"
	boss_kills = int(data.get("boss_kills", 0))
	rival_wins = int(data.get("rival_wins", 0))
	heals_interrupted = int(data.get("heals_interrupted", 0))
	rare_kills = int(data.get("rare_kills", 0))
	quest_done = bool(data.get("quest_done", false))
	current_map = str(data.get("current_map", "town"))
	kills = int(data.get("kills", 0))
	play_time = float(data.get("play_time", 0.0))
	demo_end_shown = bool(data.get("demo_end_shown", false))
	finale_seen = bool(data.get("finale_seen", false))
	hero_name = str(data.get("hero_name", ""))
	var ss = data.get("styles_seen", {})
	styles_seen = (ss as Dictionary).duplicate() if ss is Dictionary else {}
	var hs = data.get("hazards_seen", {})
	hazards_seen = (hs as Dictionary).duplicate() if hs is Dictionary else {}
	var ts = data.get("tips_seen", {})
	tips_seen = (ts as Dictionary).duplicate() if ts is Dictionary else {}
	# Older saves skip the opening scene and already have every menu tab.
	prologue_seen = bool(data.get("prologue_seen", true))
	var feats = data.get("features", null)
	if typeof(feats) == TYPE_DICTIONARY:
		features = (feats as Dictionary).duplicate()
	else:
		for fid in FEATURES:
			features[fid] = true
	var st = data.get("story", {})
	story = (st as Dictionary).duplicate() if typeof(st) == TYPE_DICTIONARY else {}
	rebirths = int(data.get("rebirths", 0))
	var rb = data.get("rebirth_bonus", {})
	rebirth_bonus = (rb as Dictionary).duplicate() if typeof(rb) == TYPE_DICTIONARY else {}
	record_floor = maxi(int(data.get("record_floor", 0)), tower_best)
	floors_climbed = int(data.get("floors_climbed", record_floor))
	pages_found = int(data.get("pages_found", 0))
	marks = int(data.get("marks", 0))
	bounty_offers = _array(data.get("bounty_offers", []))
	bounties = _array(data.get("bounties", []))
	bounty_day = str(data.get("bounty_day", ""))
	bounty_rerolls = int(data.get("bounty_rerolls", 0))
	bounty_week = str(data.get("bounty_week", ""))
	bounty_week_done = int(data.get("bounty_week_done", 0))
	bounties_done = int(data.get("bounties_done", 0))
	recipes = _array(data.get("recipes", Cooking.STARTING))
	var ml = data.get("meal", {})
	meal = (ml as Dictionary).duplicate() if typeof(ml) == TYPE_DICTIONARY else {}
	var pt = data.get("pets", {})
	pets = (pt as Dictionary).duplicate(true) if typeof(pt) == TYPE_DICTIONARY else {}
	pet = str(data.get("pet", ""))
	if not pets.has(pet):
		pet = ""
	var fb = data.get("field_boss_next", {})
	field_boss_next = (fb as Dictionary).duplicate() if typeof(fb) == TYPE_DICTIONARY else {}
	field_bosses_beaten = int(data.get("field_bosses_beaten", 0))
	var gh = data.get("ghost", {})
	ghost = (gh as Dictionary).duplicate() if typeof(gh) == TYPE_DICTIONARY else {}
	var jn = data.get("journal", {})
	journal = (jn as Dictionary).duplicate(true) if typeof(jn) == TYPE_DICTIONARY else {}
	var hd = data.get("hooded", {})
	hooded = (hd as Dictionary).duplicate() if typeof(hd) == TYPE_DICTIONARY else {}
	# Saves from before rebirth existed that already climbed past floor 50.
	rebirth_active = bool(data.get("rebirth_active", tower_best > GameMap.POWER_FROM))
	# A save from beyond the demo's last floor goes back to it.
	tower_floor = clampi(tower_floor, 1, GameMap.top_floor())
	seen_intro = bool(data.get("seen_intro", true))
	tutorial_step = int(data.get("tutorial_step", 99))  # older saves skip the tutorial
	var d := derived()
	hp = clampf(float(data.get("hp", d["max_hp"])), 1.0, float(d["max_hp"]))
	sp = clampf(float(data.get("sp", d["max_sp"])), 0.0, float(d["max_sp"]))
	changed.emit()
	return true


func _int_dict(v) -> Dictionary:
	var out := {}
	if typeof(v) == TYPE_DICTIONARY:
		for k in v:
			out[str(k)] = int(v[k])
	return out


func _bool_dict(v) -> Dictionary:
	var out := {}
	if typeof(v) == TYPE_DICTIONARY:
		for k in v:
			out[str(k)] = bool(v[k])
	return out


func _str_dict(v) -> Dictionary:
	var out := {}
	if typeof(v) == TYPE_DICTIONARY:
		for k in v:
			out[str(k)] = str(v[k])
	return out


# ---------------------------------------------------------------- stats

## A stat with what your past lives left you (see rebirth()).
func stat_total(key: String) -> float:
	return float(stats.get(key, 1)) + float(rebirth_bonus.get(key, 0.0))


func derived() -> Dictionary:
	var weapon_id: String = str(equipment.get("weapon", ""))
	var armor_id: String = str(equipment.get("armor", ""))
	var s_str := stat_total("str")
	var s_agi := stat_total("agi")
	var s_vit := stat_total("vit")
	var s_int := stat_total("int")
	var s_dex := stat_total("dex")
	var s_luk := stat_total("luk")
	var lv := float(level)
	var ji: Dictionary = Data.job(job)
	var main_stat := stat_total(str(ji["atk_stat"]))

	var g := CombatMath.growth(level)

	# Above level 10 everything big is multiplied by the growth curve (g).
	# The main stat and VIT also compound (see CombatMath.stat_power).
	# Speed, crit chance and cooldowns stop at 300 AGI/LUK/DEX; points past
	# that turn into damage, so every point always does something.
	var over := CombatMath.STAT_OVERFLOW
	var agi_c := minf(s_agi, over)
	var dex_c := minf(s_dex, over)
	var luk_c := minf(s_luk, over)
	var d := {}
	d["max_hp"] = (80.0 + s_vit * 12.0 + lv * 10.0) * float(ji["hp_mult"]) * g * CombatMath.vit_power(s_vit)
	d["max_sp"] = (30.0 + s_int * 6.0 + lv * 3.0) * float(ji["sp_mult"])
	# Weapons don't add flat Attack: everyone has a base 12 (the Training
	# Sword's old value) and the weapon adds a percentage further down.
	d["atk"] = (BASE_ATK + main_stat * 3.0 + s_str * 0.5 + lv) * g
	# The "past 300" bonuses only come from stats that aren't your main stat:
	# the main stat already compounds (this keeps Thief and Archer in line).
	var main_key := str(ji["atk_stat"])
	var agi_over := 0.0 if main_key == "agi" else maxf(0.0, s_agi - over)
	var dex_over := 0.0 if main_key == "dex" else maxf(0.0, s_dex - over)
	d["atk"] = float(d["atk"]) * CombatMath.stat_power(main_stat) * (1.0 + 0.0025 * agi_over)
	d["def"] = s_vit
	d["crit"] = 0.03 + 0.7 * luk_c / (luk_c + 100.0) + float(ji["crit_bonus"])
	d["crit_dmg"] = 1.4 + 0.002 * luk_c + 0.004 * maxf(0.0, s_luk - over)
	d["heal_power"] = (40.0 + s_int * 8.0 + lv * 5.0) * g * CombatMath.stat_power(s_int)
	d["aspd"] = 1.0 + 3.0 * agi_c / (agi_c + 100.0)
	d["move_speed"] = 165.0 * (1.0 + 0.6 * agi_c / (agi_c + 100.0))
	d["stamina_regen"] = 30.0 + 60.0 * agi_c / (agi_c + 100.0)
	d["sp_regen"] = 1.0 + 15.0 * s_int / (s_int + 100.0)
	d["skill_power"] = (1.0 + 0.02 * minf(s_int, 30.0) + 0.001 * maxf(0.0, s_int - 30.0)) * (1.0 + 0.0025 * dex_over)
	d["cd_mult"] = 1.0 / (1.0 + 1.5 * dex_c / (dex_c + 100.0))
	d["dodge_cost"] = 30.0
	d["element"] = "neutral"
	d["dmg_mult"] = 1.0
	d["race_bonus"] = {}
	d["whirl_radius"] = 84.0
	d["dmg_taken_mult"] = 1.0
	d["riposte"] = 0.0
	d["double_attack"] = 0.0
	d["roll_bonus"] = 0.0

	for card_id in [str(slotted.get(weapon_id, "")), str(slotted.get(armor_id, ""))]:
		match card_id:
			"mochi_card":
				d["max_hp"] = float(d["max_hp"]) * 1.15
			"fire_mochi_card":
				d["element"] = "fire"
			"thornling_card":
				d["race_bonus"]["plant"] = 0.35
			"twin_mochi_card":
				d["race_bonus"]["jelly"] = 0.25
			"skelly_pup_card":
				d["race_bonus"]["undead"] = 0.35
			"hopkin_card":
				d["move_speed"] = float(d["move_speed"]) * 1.08
				d["stamina_regen"] = float(d["stamina_regen"]) * 1.25
			"shroomp_card":
				d["max_sp"] = float(d["max_sp"]) * 1.25
			"pebblet_card":
				d["def"] = float(d["def"]) + 12.0
			"cactling_card":
				d["skill_power"] = float(d["skill_power"]) * 1.2
			"clackle_card":
				d["max_hp"] = float(d["max_hp"]) * 1.08
				d["def"] = float(d["def"]) + 5.0
			"wisp_card":
				d["element"] = "water"
			"nightwing_card":
				d["crit"] = float(d["crit"]) + 0.08
			"ember_imp_card":
				d["aspd"] = float(d["aspd"]) * 1.12
			"buzzbee_card":
				d["move_speed"] = float(d["move_speed"]) * 1.1
				d["dodge_cost"] = 22.5
			"king_mochi_card":
				d["dmg_mult"] = 1.12
				d["whirl_radius"] = 84.0 * 1.3
	_apply_gear(d)
	_apply_passives(d)
	# Outside the tower: album sets, your meal and your pet.
	d["potion_heal"] = 1.0
	AlbumSets.apply(d)
	Cooking.apply(d)
	Pets.apply(d)
	return d


## XP multiplier from your meal and your pet.
func xp_mult() -> float:
	return Cooking.meal_mult("xp") * (1.0 + Pets.bonus("xp"))


## Percentage gear: each slot's item bonus plus its refine (+1% a level),
## weapon mastery, and the two accessories.
func _apply_gear(d: Dictionary) -> void:
	d["atk"] = float(d["atk"]) * (1.0 + slot_bonus("weapon")) * (1.0 + mastery_bonus())
	d["dmg_taken_mult"] = float(d["dmg_taken_mult"]) * (1.0 - slot_bonus("armor"))
	d["max_hp"] = float(d["max_hp"]) * (1.0 + slot_bonus("garment"))
	d["move_speed"] = float(d["move_speed"]) * (1.0 + slot_bonus("shoes"))
	for slot in ["acc1", "acc2"]:
		match str(equipment.get(slot, "")):
			"garricks_signet":
				d["max_hp"] = float(d["max_hp"]) * 1.10
			"wrens_prism":
				d["skill_power"] = float(d["skill_power"]) * 1.12
			"ilses_rosary":
				d["max_sp"] = float(d["max_sp"]) * 1.15
				d["sp_regen"] = float(d["sp_regen"]) * 1.15
			"veys_fang":
				d["crit"] = float(d["crit"]) + 0.05
			"dorrans_charm":
				d["dmg_taken_mult"] = float(d["dmg_taken_mult"]) * 0.92
			"corvins_seal":
				d["dmg_mult"] = float(d["dmg_mult"]) * 1.10


## A slot's bonus as a fraction: the worn item's % plus 1% per refine level.
func slot_bonus(slot: String) -> float:
	var id := str(equipment.get(slot, ""))
	if id == "":
		return 0.0
	var b := float(Data.item(id).get("pct", 0.0))
	if slot in Data.REFINE_SLOTS:
		b += REFINE_STEP * float(refine_slot(slot))
	return b


## Attack bonus from the current job's weapon mastery (0.1% a level).
func mastery_bonus(job_id: String = "") -> float:
	return MASTERY_STEP * float(mastery_level(job_id))


## Passive skills of the current job. Each rank adds the amount in its description.
func _apply_passives(d: Dictionary) -> void:
	for p in Data.job(job)["passives"]:
		var pid := str(p)
		var r := float(skill_rank(pid))
		if r <= 0.0:
			continue
		match pid:
			"sword_mastery", "steady_aim":
				d["atk"] = float(d["atk"]) * (1.0 + 0.08 * r)
			"mace_mastery":
				d["atk"] = float(d["atk"]) * (1.0 + 0.1 * r)
			"dagger_mastery":
				d["atk"] = float(d["atk"]) * (1.0 + 0.05 * r)
			"toughness":
				d["max_hp"] = float(d["max_hp"]) * (1.0 + 0.08 * r)
			"riposte":
				d["riposte"] = 0.25 * r
			"spell_mastery":
				d["skill_power"] = float(d["skill_power"]) * (1.0 + 0.06 * r)
			"mana_flow":
				d["sp_regen"] = float(d["sp_regen"]) * (1.0 + 0.3 * r)
			"arcane_shield", "divine_protection":
				d["dmg_taken_mult"] = float(d["dmg_taken_mult"]) * (1.0 - 0.06 * r)
			"sharp_eye":
				d["crit"] = float(d["crit"]) + 0.05 * r
			"fleet_foot":
				d["move_speed"] = float(d["move_speed"]) * (1.0 + 0.06 * r)
				d["dodge_cost"] = float(d["dodge_cost"]) * (1.0 - 0.1 * r)
			"demon_bane":
				var rb: Dictionary = d["race_bonus"]
				for race in ["undead", "demon"]:
					rb[race] = float(rb.get(race, 0.0)) + 0.15 * r
			"double_attack":
				d["double_attack"] = 0.07 * r
			"improve_dodge":
				d["roll_bonus"] = 0.04 * r
				d["dodge_cost"] = float(d["dodge_cost"]) * (1.0 - 0.08 * r)


func xp_to_next() -> int:
	return int(roundf(30.0 * pow(float(level), 1.35) * CombatMath.growth(level)))


func mastery_level(job_id: String = "") -> int:
	if job_id == "":
		job_id = job
	return int(mastery.get(job_id, 0))


## Clearing a Nether Tower floor raises the current job's weapon mastery.
## It belongs to the job, so a new weapon never resets it.
func add_mastery(amount: int = 1) -> void:
	mastery[job] = mini(MAX_WEAPON_LEVEL, mastery_level() + amount)
	changed.emit()


func job_level(job_id: String = "") -> int:
	if job_id == "":
		job_id = job
	return int(job_levels.get(job_id, 1))


func job_xp_to_next() -> int:
	return int(roundf(18.0 * pow(float(job_level()), 1.3)))


func job_name(job_id: String = "") -> String:
	if job_id == "":
		job_id = job
	return str(Data.job(job_id)["name"])


# ---------------------------------------------------------------- skills

func skill_rank(skill_id: String) -> int:
	return int(skill_ranks.get(skill_id, 0))


## Skill points a job has earned: one per job level.
func skill_points_total(job_id: String = "") -> int:
	return job_level(job_id)


func skill_points_spent(job_id: String = "") -> int:
	if job_id == "":
		job_id = job
	var ji: Dictionary = Data.job(job_id)
	var n := 0
	for sid in ji["skills"] + ji["passives"]:
		n += skill_rank(str(sid))
	return n


func skill_points_free(job_id: String = "") -> int:
	return skill_points_total(job_id) - skill_points_spent(job_id)


## A job at max job level lends its learned actives to every other job.
func job_mastered(job_id: String) -> bool:
	return job_level(job_id) >= MAX_JOB_LEVEL


## Can the current job put this active skill in a slot (and use it)?
func skill_unlocked(skill_id: String) -> bool:
	var sk: Dictionary = Data.SKILLS.get(skill_id, {})
	if sk.is_empty() or str(sk.get("type", "")) != "active" or skill_rank(skill_id) <= 0:
		return false
	var home := str(sk["job"])
	return home == job or job_mastered(home)


func can_learn(skill_id: String) -> bool:
	var sk: Dictionary = Data.SKILLS.get(skill_id, {})
	if sk.is_empty():
		return false
	var home := str(sk["job"])
	return skill_points_free(home) > 0 and skill_rank(skill_id) < MAX_SKILL_RANK


func learn_skill(skill_id: String) -> void:
	if not can_learn(skill_id):
		return
	skill_ranks[skill_id] = skill_rank(skill_id) + 1
	var sk: Dictionary = Data.SKILLS[skill_id]
	# A brand-new active drops into an empty slot of its own job.
	if skill_rank(skill_id) == 1 and str(sk["type"]) == "active":
		var home := str(sk["job"])
		var lo: Array = loadout(home)
		if not lo.has(skill_id):
			for i in lo.size():
				if str(lo[i]) == "":
					lo[i] = skill_id
					break
	Sfx.play("pickup")
	changed.emit()


## The 2 equipped actives of a job (empty slots are "").
func loadout(job_id: String = "") -> Array:
	if job_id == "":
		job_id = job
	if not loadouts.has(job_id):
		loadouts[job_id] = ["", ""]
	return loadouts[job_id]


func equip_skill(slot: int, skill_id: String) -> void:
	if slot < 0 or slot > 1 or not skill_unlocked(skill_id):
		return
	var lo: Array = loadout()
	var other := 1 - slot
	if str(lo[other]) == skill_id:
		lo[other] = lo[slot]
	lo[slot] = skill_id
	changed.emit()


## Free reset of one job's skill points (actives, passives and its slots).
func reset_skills(job_id: String = "") -> void:
	if job_id == "":
		job_id = job
	var ji: Dictionary = Data.job(job_id)
	var gone: Array = ji["skills"] + ji["passives"]
	for sid in gone:
		skill_ranks.erase(str(sid))
	# Remove those skills from every job's slots (mastered skills lent out too).
	for jid in loadouts:
		var lo: Array = loadouts[jid]
		for i in lo.size():
			if gone.has(str(lo[i])):
				lo[i] = ""
	changed.emit()


## New characters start with their first skill learned and equipped.
func _learn_starting_skill(job_id: String) -> void:
	var first := str(Data.job(job_id)["skills"][0])
	if skill_rank(first) == 0:
		skill_ranks[first] = 1
		var lo: Array = loadout(job_id)
		lo[0] = first


func _load_skills(data: Dictionary) -> void:
	skill_ranks = _int_dict(data.get("skill_ranks", {}))
	var saved_loadouts = data.get("loadouts", {})
	loadouts = {}
	for j in Data.JOB_ORDER:
		var jid := str(j)
		var lo: Array = ["", ""]
		if typeof(saved_loadouts) == TYPE_DICTIONARY and saved_loadouts.has(jid) and typeof(saved_loadouts[jid]) == TYPE_ARRAY:
			var arr: Array = saved_loadouts[jid]
			for i in mini(2, arr.size()):
				lo[i] = str(arr[i])
		loadouts[jid] = lo
	if not data.has("skill_ranks"):
		# Saves from before skill points: keep the skills they already had
		# (first skill at Job Lv 1, second at Job Lv 3), equipped.
		for j in Data.JOB_ORDER:
			var jid := str(j)
			var ji: Dictionary = Data.job(jid)
			_learn_starting_skill(jid)
			if job_level(jid) >= 3:
				var second := str(ji["skills"][1])
				skill_ranks[second] = 1
				loadouts[jid][1] = second
	# Drop anything a save can't use any more.
	for sid in skill_ranks.keys():
		if not Data.SKILLS.has(str(sid)):
			skill_ranks.erase(sid)
		else:
			skill_ranks[sid] = clampi(int(skill_ranks[sid]), 0, MAX_SKILL_RANK)


# ---------------------------------------------------------------- remodels

## The form a skill is used in right now: "a", "b" or "" (base). Remodels need
## rank 3, and skills borrowed from a mastered job always use their base form.
func remodel_of(skill_id: String) -> String:
	var sk: Dictionary = Data.SKILLS.get(skill_id, {})
	if sk.is_empty() or str(sk["job"]) != job or skill_rank(skill_id) < MAX_SKILL_RANK:
		return ""
	return str(remodels.get(skill_id, ""))


func remodel_info(skill_id: String, form: String = "-") -> Dictionary:
	if form == "-":
		form = remodel_of(skill_id)
	if form == "" or not Data.REMODELS.has(skill_id):
		return {}
	return Data.REMODELS[skill_id].get(form, {})


## Name and button label of a skill as it is now (a remodel's own name).
func skill_label(skill_id: String, short: bool = false) -> String:
	var ri := remodel_info(skill_id)
	var sk: Dictionary = Data.SKILLS.get(skill_id, {})
	if not ri.is_empty():
		return str(ri["short"]) if short else str(ri["name"])
	return str(sk.get("short" if short else "name", skill_id))


func skill_sp_cost(skill_id: String) -> float:
	return float(Data.SKILLS[skill_id]["sp"]) * float(remodel_info(skill_id).get("sp_mult", 1.0))


func skill_cooldown(skill_id: String, cd_mult: float) -> float:
	return float(Data.SKILLS[skill_id]["cd"]) * cd_mult * float(remodel_info(skill_id).get("cd_mult", 1.0))


## Gold for changing a remodel: the first pick of each skill is free, after
## that it costs about six monsters' worth of gold at your level.
func remodel_cost(skill_id: String) -> int:
	if not remodel_used.has(skill_id):
		return 0
	return int(30.0 * pow(float(level), 0.8))


## "" if the change is allowed, otherwise why not.
func remodel_block(skill_id: String, form: String) -> String:
	if not Data.REMODELS.has(skill_id) or not ["", "a", "b"].has(form):
		return "That skill can't be remodeled."
	if skill_rank(skill_id) < MAX_SKILL_RANK:
		return "Raise it to rank %d first." % MAX_SKILL_RANK
	if current_map != "town":
		return "Remodels can only be changed in town."
	if str(remodels.get(skill_id, "")) == form:
		return "Already in that form."
	if gold < remodel_cost(skill_id):
		return "Not enough gold."
	return ""


func set_remodel(skill_id: String, form: String) -> bool:
	var why := remodel_block(skill_id, form)
	if why != "":
		toast.emit(why, Color(1.0, 0.7, 0.6))
		return false
	var cost := remodel_cost(skill_id)
	if cost > 0:
		gold -= cost
	remodel_used[skill_id] = true
	if form == "":
		remodels.erase(skill_id)
	else:
		remodels[skill_id] = form
	Sfx.play("pickup")
	var label := str(Data.SKILLS[skill_id]["name"]) if form == "" else str(Data.REMODELS[skill_id][form]["name"])
	toast.emit("%s is now %s.%s" % [str(Data.SKILLS[skill_id]["name"]), label, "" if cost == 0 else " (-%d gold)" % cost], Color(0.6, 0.9, 1.0))
	changed.emit()
	save_game()
	return true


func _load_remodels(data: Dictionary) -> void:
	remodels = {}
	remodel_used = {}
	var r = data.get("remodels", {})
	if typeof(r) == TYPE_DICTIONARY:
		for k in r.keys():
			var form := str(r[k])
			if Data.REMODELS.has(str(k)) and (form == "a" or form == "b"):
				remodels[str(k)] = form
	var u = data.get("remodel_used", {})
	if typeof(u) == TYPE_DICTIONARY:
		for k in u.keys():
			if Data.REMODELS.has(str(k)):
				remodel_used[str(k)] = true


func change_job(new_job: String) -> void:
	if not Data.JOBS.has(new_job) or new_job == job:
		return
	job_weapons[job] = str(equipment.get("weapon", ""))
	job = new_job
	var w := str(job_weapons.get(new_job, Data.job(new_job)["starter"]))
	owned[w] = true
	equipment["weapon"] = w
	var d := derived()
	hp = minf(hp, float(d["max_hp"]))
	sp = minf(sp, float(d["max_sp"]))
	job_changed.emit(new_job)
	changed.emit()


func _gain_job_xp(amount: int) -> void:
	var jl := job_level()
	if jl >= MAX_JOB_LEVEL:
		return
	job_xp[job] = int(job_xp.get(job, 0)) + amount
	var ups := 0
	while job_level() < MAX_JOB_LEVEL and int(job_xp[job]) >= job_xp_to_next():
		job_xp[job] = int(job_xp[job]) - job_xp_to_next()
		job_levels[job] = job_level() + 1
		ups += 1
	if ups > 0:
		# One message, however many job levels came at once.
		var msg := "Job level up! %s Job Lv %d. +1 skill point (Menu > Skills)." % [job_name(), job_level()]
		if ups > 1:
			msg = "+%d job levels! %s Job Lv %d. +%d skill points (Menu > Skills)." % [ups, job_name(), job_level(), ups]
		if job_level() == MAX_JOB_LEVEL:
			msg = "%s mastered (Job Lv %d)! Its skills can now be equipped by your other jobs too." % [job_name(), MAX_JOB_LEVEL]
		Sfx.play("levelup", 0.0, -3.0, 1.26)
		toast.emit(msg, Color(0.6, 0.9, 1.0))
	if job_level() >= MAX_JOB_LEVEL:
		job_xp[job] = 0


func gain_xp(amount: int) -> void:
	amount = maxi(1, int(float(amount) * xp_mult()))
	_gain_job_xp(amount)
	if level >= MAX_LEVEL:
		changed.emit()
		return
	xp += amount
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		gained += 1
		stat_points += POINTS_PER_LEVEL
	if gained > 0:
		var d := derived()
		if not boss_fight_active():
			hp = d["max_hp"]
		sp = d["max_sp"]
		leveled_up.emit(level)
		Sfx.play("levelup")
		if gained == 1:
			toast.emit("Level up! You are level %d. +%d stat points (open the menu)." % [level, POINTS_PER_LEVEL], Color(1.0, 0.88, 0.35))
		else:
			toast.emit("+%d levels! You are level %d. +%d stat points (open the menu)." % [gained, level, gained * POINTS_PER_LEVEL], Color(1.0, 0.88, 0.35))
	if level >= MAX_LEVEL:
		xp = 0
	changed.emit()


## What adding [param amount] points to a stat would change, e.g.
## "Attack +5.4%, Crit damage +1.4%". Used by the menu so every point shows its worth.
func stat_preview(key: String, amount: int) -> String:
	var old := int(stats.get(key, 1))
	if old >= MAX_STAT:
		return "Maxed"
	var before := derived()
	stats[key] = mini(MAX_STAT, old + amount)
	var after := derived()
	stats[key] = old
	# What changes, as amounts ("Attack +240") or in words ("Attack speed
	# up"): never percentages or formulas.
	var parts: Array = []
	_preview_gain(parts, "Attack", before, after, "atk")
	_preview_gain(parts, "Max HP", before, after, "max_hp")
	_preview_up(parts, "Healing up", before, after, "heal_power")
	_preview_up(parts, "Attack speed up", before, after, "aspd")
	_preview_up(parts, "Skill damage up", before, after, "skill_power")
	_preview_up(parts, "Crit damage up", before, after, "crit_dmg")
	_preview_up(parts, "Crit chance up", before, after, "crit")
	if float(after["cd_mult"]) < float(before["cd_mult"]) * 0.9995:
		parts.append("Shorter cooldowns")
	_preview_gain(parts, "Max SP", before, after, "max_sp")
	_preview_gain(parts, "Defense", before, after, "def")
	if parts.is_empty():
		return "No change for your job"
	return ", ".join(parts.slice(0, 3))


func _preview_gain(parts: Array, label: String, before: Dictionary, after: Dictionary, key: String) -> void:
	var gain := float(after[key]) - float(before[key])
	if gain >= 1.0:
		parts.append("%s +%s" % [Lang.t(label), CombatMath.fmt_short(gain)])


func _preview_up(parts: Array, label: String, before: Dictionary, after: Dictionary, key: String) -> void:
	var b := float(before[key])
	if b > 0.0 and float(after[key]) > b * 1.0005:
		parts.append(Lang.t(label))


func raise_stat(key: String, amount: int = 1) -> void:
	var room := MAX_STAT - int(stats.get(key, 1))
	var n := mini(amount, mini(stat_points, room))
	if n <= 0:
		return
	stats[key] = int(stats.get(key, 1)) + n
	stat_points -= n
	changed.emit()


func reset_stats() -> void:
	var refund := 0
	for k in STAT_KEYS:
		refund += int(stats.get(k, 1)) - 1
		stats[k] = 1
	stat_points += refund
	var d := derived()
	hp = minf(hp, float(d["max_hp"]))
	sp = minf(sp, float(d["max_sp"]))
	changed.emit()


# ---------------------------------------------------------------- inventory

func add_gold(amount: int) -> void:
	gold += amount
	changed.emit()


func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	changed.emit()
	return true


func item_count(id: String) -> int:
	return int(items.get(id, 0))


func add_item(id: String, count: int = 1) -> void:
	var info: Dictionary = Data.item(id)
	var t := str(info.get("type", ""))
	if t in Data.GEAR_TYPES:
		owned[id] = true
	else:
		items[id] = item_count(id) + count
	changed.emit()


func remove_item(id: String, count: int = 1) -> bool:
	if item_count(id) < count:
		return false
	items[id] = item_count(id) - count
	if int(items[id]) <= 0:
		items.erase(id)
	changed.emit()
	return true


func owns(id: String) -> bool:
	return bool(owned.get(id, false))


func owned_of_type(t: String) -> Array:
	var out: Array = []
	for id in owned.keys():
		if str(Data.item(str(id)).get("type", "")) == t:
			out.append(str(id))
	return out


## The slot an item goes into. Accessories take the first free one (or the
## given one); otherwise the first slot.
func slot_for(id: String, preferred: String = "") -> String:
	var t := str(Data.item(id).get("type", ""))
	if t != "accessory":
		return t
	if preferred == "acc1" or preferred == "acc2":
		return preferred
	for slot in ["acc1", "acc2"]:
		if str(equipment.get(slot, "")) == id:
			return slot
	for slot in ["acc1", "acc2"]:
		if str(equipment.get(slot, "")) == "":
			return slot
	return "acc1"


func equip(id: String, preferred_slot: String = "") -> void:
	var t := str(Data.item(id).get("type", ""))
	if t == "":
		return
	if t == "weapon":
		if str(Data.item(id).get("wtype", "")) != str(Data.job(job)["wtype"]):
			return
		job_weapons[job] = id
	var slot := slot_for(id, preferred_slot)
	if t == "accessory":
		# No doubles: the same keepsake can't sit in both slots.
		for other in ["acc1", "acc2"]:
			if other != slot and str(equipment.get(other, "")) == id:
				equipment[other] = ""
	equipment[slot] = id
	var d := derived()
	hp = minf(hp, float(d["max_hp"]))
	changed.emit()


## Slots you can leave empty (a weapon and armor are always worn).
func can_unequip(slot: String) -> bool:
	return slot in ["head", "garment", "shoes", "acc1", "acc2"]


func unequip(slot: String) -> void:
	if not can_unequip(slot):
		return
	equipment[slot] = ""
	var d := derived()
	hp = minf(hp, float(d["max_hp"]))
	changed.emit()


func unequip_head() -> void:
	unequip("head")


## Stats now, and with item `id` worn instead (nothing is changed). [before, after]
func gear_compare(id: String) -> Array:
	var before := derived()
	var t := slot_for(id)
	if t == "":
		return [before, before]
	var had := equipment.has(t)
	var old := str(equipment.get(t, ""))
	equipment[t] = id
	var after := derived()
	if had:
		equipment[t] = old
	else:
		equipment.erase(t)
	return [before, after]


## Stats now, and with `card_id` in item `item_id` instead. [before, after]
func card_compare(item_id: String, card_id: String) -> Array:
	var before := derived()
	var had := slotted.has(item_id)
	var old := str(slotted.get(item_id, ""))
	slotted[item_id] = card_id
	var after := derived()
	if had:
		slotted[item_id] = old
	else:
		slotted.erase(item_id)
	return [before, after]


# ---------------------------------------------------------------- cards

func add_card(card_id: String) -> void:
	cards[card_id] = int(cards.get(card_id, 0)) + 1
	var new_find := not cards_found.has(card_id)
	cards_found[card_id] = true
	if new_find:
		AlbumSets.check_new(card_id)
	changed.emit()


# ---------------------------------------------------------------- achievements

func has_achievement(id: String) -> bool:
	return bool(achievements.get(id, false))


func achievement_info(id: String) -> Dictionary:
	for a in Data.ACHIEVEMENTS:
		if str(a["id"]) == id:
			return a
	return {}


func unlock(id: String) -> void:
	if has_achievement(id) or achievement_info(id).is_empty():
		return
	achievements[id] = true
	var a := achievement_info(id)
	Sfx.play("fanfare", 0.0, -2.0)
	toast.emit("Achievement: %s!  New title: %s (Menu > Album)" % [str(a["name"]), str(a["title"])], Color(1.0, 0.85, 0.35))
	if title == "":
		title = str(a["title"])


## Checks every achievement that depends on your progress. Cheap, so it runs
## whenever something changes (re-entrancy guarded).
func check_achievements() -> void:
	if _checking:
		return
	_checking = true
	if tutorial_step >= 99:
		unlock("first_steps")
	if bounties_done >= 50:
		unlock("bounty_hunter")
	_check_features()
	if boss_kills > 0:
		unlock("king_slayer")
	if party.size() >= MAX_PARTY:
		unlock("party_of_three")
	if rival_wins > 0:
		unlock("banner_breaker")
	if heals_interrupted >= 10:
		unlock("silencer")
	if rare_kills > 0:
		unlock("lucky_find")
	if rare_kills >= 10:
		unlock("rare_hunter")
	var mastered := 0
	for j in Data.JOB_ORDER:
		if job_mastered(str(j)):
			mastered += 1
	if mastered >= 1:
		unlock("job_master")
	if mastered >= Data.JOB_ORDER.size():
		unlock("all_jobs")
	if cards_found.size() >= 5:
		unlock("collector")
	if cards_found.size() >= Data.CARDS.size():
		unlock("full_album")
	for slot in refine:
		if int(refine[slot]) >= MAX_REFINE:
			unlock("shiny")
	for f in [[10, "floor_10"], [50, "floor_50"], [100, "floor_100"], [GameMap.TOWER_TOP_FLOOR, "floor_170"]]:
		if tower_best >= int(f[0]):
			unlock(str(f[1]))
	for l in [[100, "level_100"], [300, "level_300"], [500, "level_500"]]:
		if level >= int(l[0]):
			unlock(str(l[1]))
	for j in mastery:
		if int(mastery[j]) >= MAX_WEAPON_LEVEL:
			unlock("weapon_100")
	_checking = false


## Big numbers (called when a monster takes damage).
func note_hit(amount: float) -> void:
	if amount >= 1.0e6:
		unlock("million")
	if amount >= 1.0e9:
		unlock("billion")


## The titles you can pick from.
## Opens menu tabs once they start to matter (see FEATURES).
func _check_features() -> void:
	if tutorial_step >= 99 or level >= 2:
		unlock_feature("equip")
	if not party.is_empty():
		unlock_feature("party")
	if not cards.is_empty():
		unlock_feature("cards")
	for m in fragments:
		if int(fragments[m]) >= 10:
			unlock_feature("cards")


func unlock_feature(id: String) -> void:
	if features.has(id) or not FEATURES.has(id):
		return
	features[id] = false
	Sfx.play("pickup")
	toast.emit(str(FEATURES[id]["toast"]), Color(0.55, 0.9, 1.0))
	changed.emit()


func feature_open(id: String) -> bool:
	return not FEATURES.has(id) or features.has(id)


## True while an unlocked tab hasn't been looked at yet (it glows in the menu).
func feature_new(id: String) -> bool:
	return features.has(id) and not bool(features[id])


func feature_seen(id: String) -> void:
	if features.has(id):
		features[id] = true


## Achievements you can earn in this build (the demo hides full-game ones).
func achievement_list() -> Array:
	var out: Array = []
	for a in Data.ACHIEVEMENTS:
		if not (demo and bool(a.get("full", false))):
			out.append(a)
	return out


# ---------------------------------------------------------------- rebirth

static func rebirth_rate(n: int) -> float:
	return float(REBIRTH_RATES[mini((maxi(n, 1) - 1) / 10, REBIRTH_RATES.size() - 1)])


## Where a new life starts: the deepest floor whose monsters you could face at
## level 1 with what past lives left you (never past the floor you fell on).
func rebirth_start_floor(fell_on: int) -> int:
	var bonus := 0.0
	for k in rebirth_bonus:
		bonus += float(rebirth_bonus[k])
	var as_level := 1.0 + bonus / float(POINTS_PER_LEVEL)
	var f := 1
	while f + 1 < fell_on and float(GameMap.floor_level(f + 1)) <= as_level:
		f += 1
	return f


## Falling above floor 50: you wake in town at level 1. You keep your gear,
## refines, cards (taken out of your gear) and fragments, your companions and
## achievements, and a share of every stat; gold, items, job levels, skills
## and weapon mastery start over. The life you lost becomes your ghost.
## Returns {"life", "fell_on", "start"}.
func rebirth(fell_on: int) -> Dictionary:
	ghost = {"life": rebirths + 1, "floor": fell_on, "job": job, "level": level, "gold": gold}
	record_floor = maxi(record_floor, maxi(tower_best, fell_on))
	rebirths += 1
	var rate := rebirth_rate(rebirths)
	for k in REBIRTH_STATS:
		rebirth_bonus[k] = float(rebirth_bonus.get(k, 0.0)) + stat_total(str(k)) * rate
	level = 1
	xp = 0
	stat_points = 6
	stats = {"str": 1, "agi": 1, "vit": 1, "int": 1, "dex": 1, "luk": 1}
	gold = START_GOLD
	items = {"red_potion": 3}
	skill_ranks = {}
	remodels = {}
	remodel_used = {}
	mastery = {}
	meal = {}
	for j in Data.JOB_ORDER:
		var jid := str(j)
		job_levels[jid] = 1
		job_xp[jid] = 0
		loadouts[jid] = ["", ""]
		_learn_starting_skill(jid)
	for item_id in slotted.keys():
		var c := str(slotted[item_id])
		if c != "":
			add_card(c)
	slotted = {}
	tower_floor = rebirth_start_floor(fell_on)
	tower_best = tower_floor - 1
	tower_route = 1
	current_map = "town"
	var d := derived()
	hp = d["max_hp"]
	sp = d["max_sp"]
	unlock("reborn")
	save_game()
	changed.emit()
	return {"life": rebirths + 1, "fell_on": fell_on, "start": tower_floor}


func unlocked_titles() -> Array:
	var out: Array = []
	for a in Data.ACHIEVEMENTS:
		if has_achievement(str(a["id"])):
			out.append(str(a["title"]))
	return out


func add_fragment(monster_id: String) -> void:
	fragments[monster_id] = int(fragments.get(monster_id, 0)) + 1
	changed.emit()


func can_craft(monster_id: String) -> bool:
	return int(fragments.get(monster_id, 0)) >= FRAGMENTS_PER_CARD


func craft_card(monster_id: String) -> void:
	if not can_craft(monster_id):
		return
	var card_id := str(Data.monster(monster_id).get("card", ""))
	if card_id == "":
		return
	fragments[monster_id] = int(fragments[monster_id]) - FRAGMENTS_PER_CARD
	add_card(card_id)
	toast.emit("Crafted %s!" % Data.item_name(card_id), Color(0.85, 0.7, 1.0))


func slot_card(item_id: String, card_id: String) -> void:
	if int(cards.get(card_id, 0)) <= 0:
		return
	if int(Data.item(item_id).get("slots", 0)) <= 0:
		return
	var old := str(slotted.get(item_id, ""))
	if old != "":
		add_card(old)
	slotted[item_id] = card_id
	cards[card_id] = int(cards[card_id]) - 1
	if int(cards[card_id]) <= 0:
		cards.erase(card_id)
	var d := derived()
	hp = minf(hp, float(d["max_hp"]))
	changed.emit()


func unslot_card(item_id: String) -> void:
	var old := str(slotted.get(item_id, ""))
	if old == "":
		return
	slotted.erase(item_id)
	add_card(old)
	var d := derived()
	hp = minf(hp, float(d["max_hp"]))
	changed.emit()


# ---------------------------------------------------------------- refining

## Refine belongs to the slot (weapon, armor, garment, shoes), not the item,
## so a new item never loses it. Each level adds 1% to that slot's stat.
func refine_slot(slot: String) -> int:
	return int(refine.get(slot, 0))


## The refine shown on an item: its slot's, if the item is the one worn there.
func refine_level(item_id: String) -> int:
	var t := str(Data.item(item_id).get("type", ""))
	if t in Data.REFINE_SLOTS and str(equipment.get(t, "")) == item_id:
		return refine_slot(t)
	return 0


func refine_chance(slot: String) -> int:
	var lvl := refine_slot(slot)
	if lvl >= MAX_REFINE:
		return 0
	var pity := int(refine_pity.get(slot, 0))
	return mini(100, int(REFINE_BASE_CHANCE[lvl]) + pity * 10)


func refine_cost_ore(slot: String) -> int:
	return refine_slot(slot) + 1


func refine_cost_gold(slot: String) -> int:
	return 30 * (refine_slot(slot) + 1)


## Returns "max", "cost", "success" or "fail".
func try_refine(slot: String) -> String:
	if refine_slot(slot) >= MAX_REFINE:
		return "max"
	var ore_cost := refine_cost_ore(slot)
	var gold_cost := refine_cost_gold(slot)
	if item_count("ore") < ore_cost or gold < gold_cost:
		return "cost"
	remove_item("ore", ore_cost)
	spend_gold(gold_cost)
	if randi_range(1, 100) <= refine_chance(slot):
		refine[slot] = refine_slot(slot) + 1
		refine_pity[slot] = 0
		changed.emit()
		return "success"
	refine_pity[slot] = int(refine_pity.get(slot, 0)) + 1
	changed.emit()
	return "fail"


# ---------------------------------------------------------------- crafting

## Gaspar crafts tier 3-5 gear after your first clear of floor 40/100/160.
func craft_unlocked(id: String) -> bool:
	return tower_best >= int(Data.item(id).get("unlock", 0))


## What Gaspar can make for you now: your job's weapons and all other tiered
## gear, unlocked and not owned yet.
func craftable() -> Array:
	var out: Array = []
	var wt := str(Data.job(job)["wtype"])
	for id in Data.ITEMS:
		var info: Dictionary = Data.ITEMS[id]
		if not info.has("craft") or owns(str(id)):
			continue
		if str(info.get("type", "")) == "weapon" and str(info.get("wtype", "")) != wt:
			continue
		out.append(str(id))
	return out


## Returns "ok", "locked", "owned" or "cost".
func craft(id: String) -> String:
	var info: Dictionary = Data.item(id)
	if not info.has("craft"):
		return "locked"
	if owns(id):
		return "owned"
	if not craft_unlocked(id):
		return "locked"
	var cost: Array = info["craft"]
	if gold < int(cost[0]) or item_count("ore") < int(cost[1]):
		return "cost"
	spend_gold(int(cost[0]))
	remove_item("ore", int(cost[1]))
	add_item(id)
	return "ok"


# ---------------------------------------------------------------- input

## A controller is what the player last used (Main sets this): button hints
## show controller buttons, and the touch buttons hide.
var pad_active := false
## Which labels the controller's buttons have: "xbox", "playstation" or "nintendo".
var pad_style := "xbox"
## What each action's button is called, for hints ("Press %s").
const GLYPHS := {
	"keys": {"attack": "J", "dodge": "Space", "skill_1": "U", "skill_2": "I", "potion": "Q", "interact": "E", "menu": "Tab", "back": "Esc", "move": "WASD"},
	"xbox": {"attack": "X", "dodge": "A", "skill_1": "Y", "skill_2": "RB", "potion": "LB", "interact": "B", "menu": "Start", "back": "B", "move": "Left stick"},
	"playstation": {"attack": "Square", "dodge": "Cross", "skill_1": "Triangle", "skill_2": "R1", "potion": "L1", "interact": "Circle", "menu": "Options", "back": "Circle", "move": "Left stick"},
	"nintendo": {"attack": "Y", "dodge": "B", "skill_1": "X", "skill_2": "R", "potion": "L", "interact": "A", "menu": "+", "back": "A", "move": "Left stick"},
}


func glyph(action: String) -> String:
	var names: Dictionary = GLYPHS[pad_style] if pad_active else GLYPHS["keys"]
	return str(names.get(action, action))


## Works out the button labels from the controller's name.
func pad_style_from(device: int) -> void:
	var n := Input.get_joy_name(device).to_lower()
	if n.contains("ps3") or n.contains("ps4") or n.contains("ps5") or n.contains("dualshock") or n.contains("dualsense") or n.contains("sony") or n.contains("playstation"):
		pad_style = "playstation"
	elif n.contains("nintendo") or n.contains("switch") or n.contains("pro controller") or n.contains("joy-con"):
		pad_style = "nintendo"
	else:
		pad_style = "xbox"


func _setup_input() -> void:
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_add_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_button("move_up", JOY_BUTTON_DPAD_UP)
	_add_button("move_down", JOY_BUTTON_DPAD_DOWN)

	_add_keys("attack", [KEY_J])
	_add_button("attack", JOY_BUTTON_X)
	_add_keys("dodge", [KEY_SPACE, KEY_K, KEY_SHIFT])
	_add_button("dodge", JOY_BUTTON_A)
	_add_keys("skill_1", [KEY_U, KEY_1])
	_add_button("skill_1", JOY_BUTTON_Y)
	_add_keys("skill_2", [KEY_I, KEY_2])
	_add_button("skill_2", JOY_BUTTON_RIGHT_SHOULDER)
	_add_keys("potion", [KEY_Q, KEY_3])
	_add_button("potion", JOY_BUTTON_LEFT_SHOULDER)
	_add_keys("interact", [KEY_E, KEY_F])
	_add_button("interact", JOY_BUTTON_B)
	_add_keys("menu", [KEY_TAB, KEY_ESCAPE])
	_add_button("menu", JOY_BUTTON_START)
	_add_keys("toggle_touch", [KEY_F2])
	_add_keys("toggle_fps", [KEY_F3])
	# Menus with a controller: A confirms, B goes back, the D-pad and left
	# stick move between buttons. (Godot has most of these already; adding
	# them here makes sure.)
	_add_button("ui_accept", JOY_BUTTON_A)
	_add_button("ui_cancel", JOY_BUTTON_B)
	_add_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_add_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_add_button("ui_up", JOY_BUTTON_DPAD_UP)
	_add_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_add_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)
	# Mouse buttons only on desktop; on phones a tap also sends a mouse click.
	if not use_touch:
		_add_mouse("attack", MOUSE_BUTTON_LEFT)
		_add_mouse("skill_1", MOUSE_BUTTON_RIGHT)


func _ensure_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)


func _add_keys(action: String, keys: Array) -> void:
	_ensure_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _add_button(action: String, button: int) -> void:
	_ensure_action(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func _add_axis(action: String, axis: int, value: float) -> void:
	_ensure_action(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func _add_mouse(action: String, button: int) -> void:
	_ensure_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


## Your name for the story: the one you chose, or "climber" in older saves.
func hero() -> String:
	return hero_name if hero_name != "" else "climber"
