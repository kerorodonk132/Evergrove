class_name MapBuilder
extends RefCounted
## Builds the demo maps in code: Tansybrook (town), Mochi Meadow (field),
## Hollow Woods (north of the field), the Grove of the King (boss arena) and
## the Nether Tower. Layouts use a fixed random seed so
## they look the same every time.

const STONE := Color(0.82, 0.78, 0.68)
const DIRT := Color(0.79, 0.67, 0.46)
const FLOWERS := [Color(1.0, 0.6, 0.75), Color(1.0, 1.0, 1.0), Color(0.7, 0.6, 1.0), Color(1.0, 0.85, 0.35)]


static func build(id: String) -> GameMap:
	if id == "field":
		return _field()
	if id == "grove":
		return _grove()
	if id == "tower":
		return _tower()
	if id == "hollow":
		return _hollow()
	return _town()


static func _dist_to_path(p: Vector2, pts: PackedVector2Array) -> float:
	var best := 999999.0
	for i in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		best = minf(best, p.distance_to(q))
	return best


static func _border_trees(m: GameMap, rng: RandomNumberGenerator, gaps: Array, kind: String) -> void:
	var r := m.bounds
	var step := 64.0
	var x := r.position.x + 30.0
	while x < r.end.x:
		for y in [r.position.y + 50.0, r.end.y - 10.0]:
			var pos := Vector2(x + rng.randf_range(-12.0, 12.0), float(y) + rng.randf_range(-10.0, 10.0))
			if not _in_gap(pos, gaps):
				m.add_prop(kind, pos, rng.randf_range(0.9, 1.2))
		x += step
	var y2 := r.position.y + 100.0
	while y2 < r.end.y - 40.0:
		for xx in [r.position.x + 30.0, r.end.x - 30.0]:
			var pos2 := Vector2(float(xx) + rng.randf_range(-10.0, 10.0), y2 + rng.randf_range(-12.0, 12.0))
			if not _in_gap(pos2, gaps):
				m.add_prop(kind, pos2, rng.randf_range(0.9, 1.2))
		y2 += step


static func _in_gap(pos: Vector2, gaps: Array) -> bool:
	for g in gaps:
		var gap: Rect2 = g
		if gap.has_point(pos):
			return true
	return false


# ---------------------------------------------------------------- town

static func _town() -> GameMap:
	var m := GameMap.new()
	# Kept small and busy: everyone has their own spot around the plaza.
	m.setup("town", "Tansybrook", Rect2(0.0, 0.0, 1240.0, 920.0), Color(0.45, 0.7, 0.38))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1001
	# Roads west to the tower gate and east to the meadow, and a lane to each place.
	m.ground.add_path(PackedVector2Array([Vector2(0.0, 470.0), Vector2(450.0, 470.0)]), 60.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(790.0, 470.0), Vector2(1240.0, 470.0)]), 60.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(620.0, 300.0), Vector2(620.0, 215.0)]), 48.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(500.0, 360.0), Vector2(330.0, 290.0)]), 44.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(760.0, 360.0), Vector2(930.0, 265.0)]), 40.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(1010.0, 470.0), Vector2(1020.0, 395.0)]), 36.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(500.0, 580.0), Vector2(330.0, 765.0), Vector2(165.0, 890.0)]), 44.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(620.0, 640.0), Vector2(620.0, 840.0)]), 50.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(740.0, 580.0), Vector2(960.0, 760.0), Vector2(1120.0, 890.0)]), 44.0, DIRT)
	m.ground.add_plaza(Vector2(620.0, 470.0), 175.0, STONE)
	m.ground.scatter_decor(rng, 260, FLOWERS)
	# The painted floor for the sprite look (made to match these paths and the plaza).
	m.ground.pixel_texture = load("res://assets/sprites/town_ground.png") as Texture2D

	m.add_prop("fountain", Vector2(620.0, 480.0))
	m.add_prop("statue", Vector2(620.0, 205.0))
	# Lio's guild hall, with a training dummy.
	m.add_prop("guildhall", Vector2(330.0, 245.0))
	m.add_prop("dummy", Vector2(430.0, 300.0))
	# Hana's open kitchen.
	m.add_prop("kitchen", Vector2(300.0, 700.0))
	m.add_prop("crates", Vector2(410.0, 700.0))
	# Pim's market.
	m.add_prop("stall", Vector2(560.0, 770.0))
	m.add_prop("fruitstall", Vector2(690.0, 770.0))
	m.add_prop("barrel", Vector2(470.0, 790.0))
	m.add_prop("barrel", Vector2(778.0, 786.0))
	m.add_prop("crates", Vector2(800.0, 750.0))
	# Gaspar's forge.
	m.add_prop("forge", Vector2(920.0, 670.0))
	m.add_prop("anvil", Vector2(1010.0, 690.0))
	m.add_prop("rack", Vector2(830.0, 640.0))
	# Odo's notice board, by the road out.
	m.add_prop("board", Vector2(1010.0, 360.0))
	m.add_prop("sign", Vector2(1110.0, 420.0))
	m.add_prop("house", Vector2(960.0, 240.0))
	m.add_prop("house", Vector2(165.0, 880.0))
	m.add_prop("house", Vector2(1120.0, 880.0))
	m.add_prop("tree", Vector2(760.0, 235.0))
	m.add_prop("tree", Vector2(110.0, 265.0), 1.1)
	m.add_prop("tree", Vector2(440.0, 872.0))
	m.add_prop("tree", Vector2(850.0, 880.0), 0.95)
	_border_trees(m, rng, [Rect2(-40.0, 400.0, 220.0, 140.0), Rect2(1080.0, 400.0, 200.0, 140.0),
		Rect2(60.0, 830.0, 230.0, 120.0), Rect2(1010.0, 830.0, 260.0, 120.0), Rect2(1150.0, 680.0, 120.0, 260.0)], "tree")

	var elder := m.add_npc("elder", "Elder Mira", Vector2(560.0, 300.0), Color(0.62, 0.45, 0.78), Color(0.92, 0.92, 0.95))
	elder.has_news = not Game.quest_done
	m.add_npc("merchant", "Pim the Merchant", Vector2(560.0, 805.0), Color(0.95, 0.65, 0.3), Color(0.35, 0.22, 0.15))
	m.add_npc("smith", "Gaspar the Smith", Vector2(965.0, 740.0), Color(0.55, 0.42, 0.35), Color(0.2, 0.2, 0.2))
	var statue := m.add_npc("statue", "Statue of Beginnings", Vector2(620.0, 223.0), Color.WHITE, Color.WHITE)
	statue.hide_body = true
	m.add_npc("guild", "Guild Master Lio", Vector2(330.0, 290.0), Color(0.3, 0.3, 0.38), Color(0.85, 0.85, 0.9))
	m.add_npc("bounty", "Bounty Clerk Odo", Vector2(1060.0, 390.0), Color(0.5, 0.36, 0.22), Color(0.25, 0.18, 0.12))
	m.add_npc("cook", "Hana the Cook", Vector2(330.0, 745.0), Color(0.95, 0.95, 0.92), Color(0.12, 0.1, 0.1))
	for cid in Data.COMPANION_ORDER:
		if not Game.party.has(cid):
			var ci: Dictionary = Data.COMPANIONS[cid]
			m.add_npc(str(cid), str(ci["name"]), ci["npc_pos"], ci["color"], ci["hair"])

	m.add_portal(Vector2(1195.0, 470.0), "field", "west", "Mochi Meadow")
	m.add_npc("keeper", "Nether Keeper Vex", Vector2(165.0, 395.0), Color(0.4, 0.25, 0.55), Color(0.85, 0.3, 0.45))
	if Game.boss_kills > 0:
		# Far enough in that its sign isn't cut off by the map's edge or hidden
		# under the touch MENU button.
		m.add_portal(Vector2(140.0, 470.0), "tower", "start", "Nether Tower  (Floor %d)" % Game.tower_floor)

	# Townsfolk going about their day, and the animals.
	_villager(m, Rect2(480.0, 560.0, 280.0, 110.0), Color(0.55, 0.7, 0.45), Color(0.45, 0.3, 0.18), "straw", false, 34.0)
	_villager(m, Rect2(450.0, 825.0, 360.0, 50.0), Color(0.85, 0.55, 0.6), Color(0.3, 0.2, 0.15), "kerchief", false, 30.0)
	_villager(m, Rect2(190.0, 500.0, 260.0, 60.0), Color(0.6, 0.55, 0.7), Color(0.88, 0.88, 0.9), "", false, 22.0)
	_villager(m, Rect2(90.0, 560.0, 300.0, 90.0), Color(0.95, 0.75, 0.3), Color(0.55, 0.32, 0.18), "", true, 75.0)
	_villager(m, Rect2(820.0, 500.0, 250.0, 60.0), Color(0.45, 0.55, 0.75), Color(0.2, 0.15, 0.12), "cap", false, 36.0)
	for i in 3:
		_critter(m, "chicken", Vector2(110.0 + 40.0 * float(i), 600.0 + 20.0 * float(i % 2)), Rect2(80.0, 560.0, 140.0, 110.0))
	_critter(m, "cat", Vector2(930.0, 262.0), Rect2(870.0, 255.0, 140.0, 60.0))
	for i in 4:
		_critter(m, "bird", Vector2(560.0 + 40.0 * float(i), 360.0 + 12.0 * float(i % 2)), Rect2(540.0, 350.0, 180.0, 50.0))
	for at in [Vector2(400.0, 370.0), Vector2(780.0, 640.0), Vector2(220.0, 610.0), Vector2(1100.0, 600.0)]:
		_critter(m, "butterfly", at, Rect2())
	var amb := TownAmbience.new()
	amb.forge_pos = Vector2(920.0, 670.0)
	m.add_child(amb)

	m.spawns = {
		"default": Vector2(620.0, 590.0),
		"start": Vector2(620.0, 590.0),
		"respawn": Vector2(620.0, 590.0),
		"east": Vector2(1110.0, 530.0),
		# Back from the tower: a few steps clear of its portal.
		"west": Vector2(215.0, 520.0),
		# Not an entry point: where the tower gate is (the opening scene uses it).
		"gate": Vector2(60.0, 470.0),
	}
	m.tour = [
		[Vector2(640.0, 700.0), ""], [Vector2(640.0, 845.0), ""], [Vector2(600.0, 840.0), "Pim's market"],
		[Vector2(330.0, 790.0), "Hana's kitchen"], [Vector2(200.0, 780.0), ""], [Vector2(160.0, 640.0), "Chickens by the cottage"],
		[Vector2(175.0, 530.0), "West road"], [Vector2(150.0, 470.0), "The tower gate and Vex"], [Vector2(330.0, 335.0), "Lio's guild hall"],
		[Vector2(560.0, 345.0), "Elder Mira"], [Vector2(620.0, 270.0), "Statue of Beginnings"], [Vector2(900.0, 320.0), "A cottage (and its cat)"],
		[Vector2(1010.0, 420.0), "Odo's notice board"], [Vector2(1130.0, 500.0), "Road to Mochi Meadow"], [Vector2(1110.0, 640.0), ""],
		[Vector2(1100.0, 760.0), ""], [Vector2(965.0, 785.0), "Gaspar's forge"], [Vector2(700.0, 560.0), "The plaza"],
	]
	return m


static func _villager(m: GameMap, area: Rect2, body: Color, hair: Color, hat: String, kid: bool, spd: float) -> void:
	var v := Villager.new()
	v.area = area
	v.body_color = body
	v.hair_color = hair
	v.hat = hat
	v.kid = kid
	v.walk_speed = spd
	v.position = area.get_center()
	m.entities.add_child(v)


static func _critter(m: GameMap, kind: String, pos: Vector2, area: Rect2) -> void:
	var c := Critter.new()
	c.kind = kind
	c.area = area
	c.position = pos
	m.entities.add_child(c)


# ---------------------------------------------------------------- field

static func _field() -> GameMap:
	var m := GameMap.new()
	m.setup("field", "Mochi Meadow", Rect2(0.0, 0.0, 2800.0, 1800.0), Color(0.48, 0.74, 0.38))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2002
	var path := PackedVector2Array([
		Vector2(0.0, 900.0), Vector2(400.0, 880.0), Vector2(800.0, 960.0), Vector2(1200.0, 900.0),
		Vector2(1600.0, 820.0), Vector2(2000.0, 900.0), Vector2(2400.0, 960.0), Vector2(2800.0, 900.0),
	])
	var north_path := PackedVector2Array([Vector2(1400.0, 0.0), Vector2(1430.0, 400.0), Vector2(1560.0, 840.0)])
	m.ground.add_path(path, 64.0, DIRT)
	m.ground.add_path(north_path, 54.0, DIRT)
	m.ground.scatter_decor(rng, 950, FLOWERS)
	_border_trees(m, rng, [Rect2(-40.0, 800.0, 140.0, 200.0), Rect2(2700.0, 800.0, 140.0, 200.0), Rect2(1300.0, -40.0, 200.0, 170.0)], "tree")

	var keep_clear := [
		Vector2(160.0, 900.0), Vector2(2620.0, 900.0), Vector2(60.0, 900.0), Vector2(2740.0, 900.0),
		Vector2(1400.0, 60.0), Vector2(1400.0, 170.0),
	]
	var placed := 0
	var tries := 0
	while placed < 85 and tries < 2000:
		tries += 1
		var pos := Vector2(rng.randf_range(120.0, 2680.0), rng.randf_range(140.0, 1680.0))
		if _dist_to_path(pos, path) < 75.0 or _dist_to_path(pos, north_path) < 65.0:
			continue
		var blocked := false
		for k in keep_clear:
			if pos.distance_to(k) < 160.0:
				blocked = true
		if blocked:
			continue
		var kind := "tree" if rng.randf() < 0.82 else "rock"
		m.add_prop(kind, pos, rng.randf_range(0.85, 1.25))
		placed += 1

	m.add_prop("sign", Vector2(2600.0, 830.0))
	m.add_portal(Vector2(60.0, 900.0), "town", "east", "Tansybrook")
	m.add_portal(Vector2(2740.0, 900.0), "grove", "south", "Grove of the King (Lv 6+)")
	m.add_portal(Vector2(1400.0, 60.0), "hollow", "south", "Hollow Woods (Lv 6+)")
	m.spawns = {
		"default": Vector2(170.0, 900.0),
		"west": Vector2(170.0, 900.0),
		"east": Vector2(2610.0, 900.0),
		"north": Vector2(1400.0, 175.0),
	}

	# Zone A (west, easiest), zone B (middle), zone C (north-east), zone D (south-east).
	var zone_a := Rect2(320.0, 300.0, 650.0, 1200.0)
	var zone_b := Rect2(1000.0, 400.0, 650.0, 1000.0)
	var zone_c := Rect2(1750.0, 180.0, 800.0, 520.0)
	var zone_d := Rect2(1750.0, 1100.0, 800.0, 520.0)
	_zone(m, rng, "mochi", 6, zone_a)
	_zone(m, rng, "hopkin", 5, zone_a)
	_zone(m, rng, "twin_mochi", 3, zone_a)
	_zone(m, rng, "mochi", 2, zone_b)
	_zone(m, rng, "fire_mochi", 4, zone_b)
	_zone(m, rng, "shroomp", 3, zone_b)
	_zone(m, rng, "clackle", 2, zone_b)
	_zone(m, rng, "thornling", 4, zone_c)
	_zone(m, rng, "cactling", 3, zone_c)
	_zone(m, rng, "pebblet", 2, zone_c)
	_zone(m, rng, "buzzbee", 4, zone_d)
	_zone(m, rng, "clackle", 3, zone_d)
	return m


static func _zone(m: GameMap, rng: RandomNumberGenerator, kind: String, count: int, area: Rect2, lvl: int = 0) -> void:
	for i in count:
		var pos := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		m.add_monster_spawn(kind, pos, lvl)


# ---------------------------------------------------------------- hollow woods

static func _hollow() -> GameMap:
	var m := GameMap.new()
	m.setup("hollow", "Hollow Woods", Rect2(0.0, 0.0, 2200.0, 1500.0), Color(0.26, 0.36, 0.34))
	m.squad.tactics = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 5005
	var path := PackedVector2Array([
		Vector2(1100.0, 1500.0), Vector2(1060.0, 1150.0), Vector2(1150.0, 800.0),
		Vector2(1000.0, 500.0), Vector2(1100.0, 250.0),
	])
	m.ground.add_path(path, 58.0, Color(0.42, 0.36, 0.33))
	m.ground.add_plaza(Vector2(1100.0, 300.0), 180.0, Color(0.32, 0.3, 0.38))
	m.ground.scatter_decor(rng, 620, [Color(0.55, 0.85, 1.0), Color(0.75, 0.55, 1.0), Color(0.4, 0.55, 0.45)])
	_border_trees(m, rng, [Rect2(1000.0, 1380.0, 200.0, 200.0)], "deadtree")

	var keep_clear := [Vector2(1100.0, 1440.0), Vector2(1100.0, 1330.0), Vector2(1100.0, 300.0)]
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 2000:
		tries += 1
		var pos := Vector2(rng.randf_range(120.0, 2080.0), rng.randf_range(150.0, 1380.0))
		if _dist_to_path(pos, path) < 70.0:
			continue
		var blocked := false
		for k in keep_clear:
			if pos.distance_to(k) < 190.0:
				blocked = true
		if blocked:
			continue
		var roll := rng.randf()
		var kind := "deadtree"
		if roll > 0.85:
			kind = "rock"
		elif roll > 0.6:
			kind = "pine"
		m.add_prop(kind, pos, rng.randf_range(0.85, 1.3))
		placed += 1

	m.add_portal(Vector2(1100.0, 1440.0), "field", "north", "Back to Mochi Meadow")
	m.spawns = {
		"default": Vector2(1100.0, 1330.0),
		"south": Vector2(1100.0, 1330.0),
	}
	# Spookier things live here, a few levels above the Meadow.
	_zone(m, rng, "wisp", 5, Rect2(250.0, 250.0, 650.0, 500.0))
	_zone(m, rng, "nightwing", 5, Rect2(1300.0, 250.0, 650.0, 500.0))
	_zone(m, rng, "skelly_pup", 4, Rect2(250.0, 800.0, 650.0, 450.0))
	_zone(m, rng, "ember_imp", 4, Rect2(1300.0, 800.0, 650.0, 450.0))
	_zone(m, rng, "pebblet", 2, Rect2(800.0, 500.0, 600.0, 400.0), 7)
	_zone(m, rng, "shroomp", 3, Rect2(300.0, 600.0, 1600.0, 300.0), 7)
	return m


# ---------------------------------------------------------------- nether tower

## How far the tower's invisible walls sit inside the map edge: just in front
## of the border trees (their trunks are ~30 px from the sides, ~50 px from
## the top and ~10 px from the bottom, and they're drawn tall).
const TOWER_INSET_SIDE := 90.0
const TOWER_INSET_TOP := 72.0
const TOWER_INSET_BOTTOM := 100.0


static func _tower() -> GameMap:
	var m := GameMap.new()
	var f := maxi(1, Game.tower_floor)
	var b: Dictionary = Biomes.for_floor(f)
	m.setup("tower", "Nether Tower  ·  Floor %d  ·  %s" % [f, str(b["name"])], Rect2(0.0, 0.0, 1300.0, 1000.0), b["base"])
	m.is_tower = true
	m.tower_floor = f
	# The sprite look's tiled pixel floor for this area.
	var tile_key := str(b["name"]).to_lower().replace(" ", "_")
	m.ground.tile_ground = load("res://assets/sprites/tiles/%s_ground.png" % tile_key) as Texture2D
	m.ground.tile_plaza = load("res://assets/sprites/tiles/%s_plaza.png" % tile_key) as Texture2D
	m.ground.tile_area = Biomes.index_for_floor(f)
	m.tower_level = GameMap.floor_level(f)
	m.biome = b
	m.squad.tactics = Squad.tier_for_floor(f)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4004 + f
	m.add_portal(Vector2(650.0, 950.0), "town", "west", "Leave the tower")
	m.spawns = {
		"default": Vector2(650.0, 860.0),
		"start": Vector2(650.0, 860.0),
	}
	m.boss_spawn = Vector2(650.0, 380.0)
	m.tower_spots = [
		Vector2(400.0, 300.0), Vector2(650.0, 240.0), Vector2(900.0, 300.0), Vector2(320.0, 520.0),
		Vector2(980.0, 520.0), Vector2(520.0, 420.0), Vector2(780.0, 420.0), Vector2(650.0, 560.0),
		Vector2(250.0, 700.0), Vector2(1050.0, 700.0), Vector2(450.0, 650.0), Vector2(850.0, 650.0),
	]
	_border_trees(m, rng, [Rect2(560.0, 880.0, 180.0, 200.0)], str(b["border"]))
	# Invisible walls in front of the border scenery: nobody can slip in among
	# it and hide (the exit gap at the bottom stays open).
	m.add_inner_walls(TOWER_INSET_SIDE, TOWER_INSET_TOP, TOWER_INSET_SIDE, TOWER_INSET_BOTTOM, [Rect2(575.0, 880.0, 150.0, 120.0)])
	_room_shape(m, f, str(b["border"]))
	_tower_layout(m, rng, str(b["layout"]), str(b["prop"]), b["plaza"], f % 10 == 0)
	# The ground fights you: barrels, falling rocks, spores, tides, lava.
	TowerHazards.place(m, f)
	m.ground.scatter_decor(rng, 260, b["flowers"])
	if not m.room_holes.is_empty():
		var kept: Array = []
		for d in m.ground.decos:
			if not RoomShape.blocked(d[1], -RoomShape.PAD, m.room_holes):
				kept.append(d)
		m.ground.decos = kept
	# The biome's colour tint and weather.
	var tint := CanvasModulate.new()
	tint.color = b["tint"]
	m.add_child(tint)
	var weather := Weather.new()
	weather.kind = str(b["weather"])
	m.top_fx.add_child(weather)
	return m


## Tests and recordings can pick the room shape ("" = by floor).
static var force_shape := ""
static var force_mirror := false


## The floor's room shape (see RoomShape), the same every time you come to
## that floor. Ashen Banner floors stay the whole rectangle: room to fight.
## Tests keep the rectangle unless they ask for shapes.
static func _room_shape(m: GameMap, f: int, border: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5005 + f * 7
	var shape: String = RoomShape.SHAPES[rng.randi_range(0, RoomShape.SHAPES.size() - 1)]
	var mirror := rng.randf() < 0.5
	if f % 10 == 0:
		shape = "rectangle"
	var main = Game.main
	if main != null and main.testing and not main.shapes_in_tests:
		shape = "rectangle"
	if force_shape != "":
		shape = force_shape
		mirror = force_mirror
	var plan := RoomShape.plan(shape, mirror)
	m.room_shape = shape
	m.hub = plan["hub"]
	m.route_spots = plan["routes"]
	var holes: Array = plan["holes"]
	m.add_room_walls(holes)
	m.ground.holes = holes
	if holes.is_empty():
		return
	# The holes' edges get the same scenery as the room's own edges.
	for h in holes:
		_hole_scenery(m, rng, h, border)
	# Monster spots on open floor: keep the usual ones that are, then add
	# others until there are twelve again.
	var start: Vector2 = m.get_spawn("start")
	var spots: Array = []
	for sp in m.tower_spots:
		if not RoomShape.blocked(sp, 40.0, holes):
			spots.append(sp)
	var tries := 0
	while spots.size() < 12 and tries < 600:
		tries += 1
		var q := Vector2(rng.randf_range(m.walk_area.position.x + 50.0, m.walk_area.end.x - 50.0), rng.randf_range(m.walk_area.position.y + 50.0, m.walk_area.end.y - 40.0))
		if RoomShape.blocked(q, 40.0, holes) or q.distance_to(start) < 230.0:
			continue
		var ok := true
		for o in spots:
			if q.distance_to(o) < 105.0:
				ok = false
				break
		for r in m.route_spots:
			if q.distance_to(r) < 70.0:
				ok = false
		if ok:
			spots.append(q)
	m.tower_spots = spots


## A row of border scenery along each side of a hole that faces the room.
static func _hole_scenery(m: GameMap, rng: RandomNumberGenerator, h: Rect2, kind: String) -> void:
	var room := m.walk_area
	var step := 64.0
	var x := h.position.x + 26.0
	while x < h.end.x - 10.0:
		# Along the top (the room above) and the bottom (the room below).
		if h.position.y > room.position.y + 20.0:
			m.add_prop(kind, Vector2(x + rng.randf_range(-10.0, 10.0), h.position.y + 14.0 + rng.randf_range(-6.0, 6.0)), rng.randf_range(0.9, 1.2))
		if h.end.y < room.end.y - 20.0:
			m.add_prop(kind, Vector2(x + rng.randf_range(-10.0, 10.0), h.end.y - 8.0 + rng.randf_range(-6.0, 6.0)), rng.randf_range(0.9, 1.2))
		x += step
	var y := h.position.y + 70.0
	while y < h.end.y - 40.0:
		if h.position.x > room.position.x + 20.0:
			m.add_prop(kind, Vector2(h.position.x + 24.0 + rng.randf_range(-6.0, 6.0), y + rng.randf_range(-10.0, 10.0)), rng.randf_range(0.9, 1.2))
		if h.end.x < room.end.x - 20.0:
			m.add_prop(kind, Vector2(h.end.x - 24.0 + rng.randf_range(-6.0, 6.0), y + rng.randf_range(-10.0, 10.0)), rng.randf_range(0.9, 1.2))
		y += step


## Where scenery must never go: monster spots, the Ashen Banner's formation,
## your start, the exit and the route portals.
static func _tower_clear(m: GameMap) -> Array:
	var keep: Array = []
	for spot in m.tower_spots:
		keep.append([spot, 40.0])
	for off in GameMap.RIVAL_SPOTS.values():
		keep.append([m.boss_spawn + (off as Vector2), 48.0])
	keep.append([m.boss_spawn, 70.0])
	keep.append([Vector2(650.0, 860.0), 100.0])
	keep.append([Vector2(650.0, 950.0), 80.0])
	for r in m.route_spots if m.route_spots.size() >= 3 else [Vector2(650.0, 540.0), Vector2(460.0, 560.0), Vector2(840.0, 560.0)]:
		keep.append([r, 60.0])
	return keep


static func _is_clear(pos: Vector2, keep: Array, extra: float) -> bool:
	for k in keep:
		if pos.distance_to(k[0]) < float(k[1]) + extra:
			return false
	return true


## Places the biome's scenery in one of eight room shapes.
## Boss floors use bigger pieces: cover from Wren's spells and room to dodge.
static func _tower_layout(m: GameMap, rng: RandomNumberGenerator, layout: String, prop: String, plaza: Color, boss: bool = false) -> void:
	var keep := _tower_clear(m)
	var center := Vector2(650.0, 480.0)
	var spots: Array = []
	var fixed_size := false
	match layout:
		"ring":
			m.ground.add_plaza(center, 360.0, plaza)
			for i in 6:
				var a := TAU * float(i) / 6.0
				spots.append(center + Vector2(cos(a) * 250.0, sin(a) * 200.0))
		"scatter":
			m.ground.add_plaza(center, 340.0, plaza)
			var tries := 0
			while spots.size() < 12 and tries < 400:
				tries += 1
				var p := Vector2(rng.randf_range(170.0, 1130.0), rng.randf_range(170.0, 800.0))
				var ok := true
				for q in spots:
					if p.distance_to(q) < 120.0:
						ok = false
						break
				if ok and _is_clear(p, keep, 10.0):
					spots.append(p)
		"islands":
			for c in [Vector2(330.0, 300.0), Vector2(970.0, 300.0), Vector2(300.0, 700.0), Vector2(1000.0, 700.0), center]:
				m.ground.add_plaza(c, 200.0 if c == center else 150.0, plaza)
			for c2 in [Vector2(650.0, 160.0), Vector2(180.0, 500.0), Vector2(1120.0, 500.0), Vector2(470.0, 780.0), Vector2(830.0, 780.0)]:
				for k in 3:
					spots.append(c2 + Vector2.from_angle(TAU * float(k) / 3.0 + rng.randf()) * 34.0)
		"cross":
			m.ground.add_plaza(center, 300.0, plaza)
			for line in [[Vector2(190.0, 160.0), Vector2(520.0, 400.0)], [Vector2(1110.0, 160.0), Vector2(780.0, 400.0)],
					[Vector2(190.0, 820.0), Vector2(500.0, 620.0)], [Vector2(1110.0, 820.0), Vector2(800.0, 620.0)]]:
				for k in 4:
					spots.append((line[0] as Vector2).lerp(line[1], float(k) / 3.0))
		"pillars":
			m.ground.add_plaza(center, 380.0, plaza)
			for x in [325.0, 525.0, 775.0, 975.0]:
				for y in [330.0, 640.0]:
					spots.append(Vector2(x, y))
		"colonnade":
			m.ground.add_path(PackedVector2Array([Vector2(650.0, 900.0), Vector2(650.0, 160.0)]), 300.0, plaza)
			for y in range(190, 800, 110):
				spots.append(Vector2(390.0, float(y)))
				spots.append(Vector2(910.0, float(y)))
		"maze":
			m.ground.add_plaza(center, 300.0, plaza)
			fixed_size = true
			for seg in [[Vector2(200.0, 260.0), Vector2(500.0, 260.0)], [Vector2(800.0, 260.0), Vector2(1100.0, 260.0)],
					[Vector2(290.0, 420.0), Vector2(290.0, 760.0)], [Vector2(1010.0, 420.0), Vector2(1010.0, 760.0)],
					[Vector2(400.0, 720.0), Vector2(560.0, 720.0)], [Vector2(740.0, 720.0), Vector2(900.0, 720.0)]]:
				var a2: Vector2 = seg[0]
				var b2: Vector2 = seg[1]
				var n := int(a2.distance_to(b2) / 32.0)
				for k in n + 1:
					spots.append(a2.lerp(b2, float(k) / float(maxi(1, n))))
		"crater":
			m.ground.add_plaza(center, 380.0, plaza)
			for k in 40:
				var deg := float(k) * 9.0
				var gap := false
				for g in [0.0, 90.0, 180.0, 270.0]:
					if absf(fposmod(deg - g + 180.0, 360.0) - 180.0) < 20.0:
						gap = true
				if not gap:
					spots.append(center + Vector2(cos(deg_to_rad(deg)) * 380.0, sin(deg_to_rad(deg)) * 290.0))
	for p2 in spots:
		var pos: Vector2 = p2
		var sz := 1.0 if fixed_size else rng.randf_range(0.9, 1.3) * (1.8 if boss else 1.0)
		if not m.bounds.grow(-60.0).has_point(pos) or not _is_clear(pos, keep, 10.0 + 16.0 * (sz - 1.0)):
			continue
		# Well clear of a hole's walls: a corridor wide enough to get round.
		if RoomShape.blocked(pos, 90.0, m.room_holes):
			continue
		m.add_prop(prop, pos, sz)


# ---------------------------------------------------------------- grove

static func _grove() -> GameMap:
	var m := GameMap.new()
	m.setup("grove", "Grove of the King", Rect2(0.0, 0.0, 1400.0, 1200.0), Color(0.36, 0.58, 0.33))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3003
	m.ground.add_plaza(Vector2(700.0, 560.0), 400.0, Color(0.46, 0.68, 0.38))
	m.ground.add_path(PackedVector2Array([Vector2(700.0, 950.0), Vector2(700.0, 1200.0)]), 60.0, DIRT)
	m.ground.scatter_decor(rng, 420, [Color(1.0, 0.85, 0.35), Color(1.0, 1.0, 1.0)])
	_border_trees(m, rng, [Rect2(600.0, 1060.0, 200.0, 200.0)], "pine")
	var count := 22
	for i in count:
		var a := TAU * float(i) / float(count)
		var pos := Vector2(700.0, 560.0) + Vector2(cos(a) * 470.0, sin(a) * 440.0)
		if pos.y > 900.0 and absf(pos.x - 700.0) < 140.0:
			continue
		m.add_prop("pine", pos, rng.randf_range(0.9, 1.2))
	m.add_portal(Vector2(700.0, 1130.0), "field", "east", "Back to Mochi Meadow")
	m.spawns = {
		"default": Vector2(700.0, 1020.0),
		"south": Vector2(700.0, 1020.0),
	}
	m.has_boss = true
	m.boss_spawn = Vector2(700.0, 480.0)
	return m
