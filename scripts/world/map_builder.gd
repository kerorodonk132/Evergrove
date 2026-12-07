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
	m.setup("town", "Tansybrook", Rect2(0.0, 0.0, 1500.0, 1100.0), Color(0.45, 0.7, 0.38))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1001
	var east_path := PackedVector2Array([Vector2(960.0, 560.0), Vector2(1200.0, 575.0), Vector2(1500.0, 560.0)])
	m.ground.add_path(east_path, 70.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(750.0, 330.0), Vector2(750.0, 230.0)]), 50.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(540.0, 560.0), Vector2(320.0, 560.0), Vector2(320.0, 330.0)]), 50.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(320.0, 560.0), Vector2(320.0, 900.0)]), 50.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(320.0, 560.0), Vector2(0.0, 560.0)]), 50.0, DIRT)
	m.ground.add_plaza(Vector2(750.0, 560.0), 230.0, STONE)
	m.ground.scatter_decor(rng, 380, FLOWERS)

	m.add_prop("fountain", Vector2(750.0, 570.0))
	m.add_prop("house", Vector2(320.0, 300.0))
	m.add_prop("house", Vector2(1180.0, 300.0))
	m.add_prop("house", Vector2(320.0, 960.0))
	m.add_prop("house", Vector2(1180.0, 980.0))
	m.add_prop("stall", Vector2(500.0, 700.0))
	m.add_prop("anvil", Vector2(1030.0, 700.0))
	m.add_prop("statue", Vector2(750.0, 250.0))
	m.add_prop("sign", Vector2(1380.0, 500.0))
	m.add_prop("tree", Vector2(560.0, 300.0))
	m.add_prop("tree", Vector2(960.0, 290.0))
	m.add_prop("tree", Vector2(600.0, 900.0), 1.1)
	m.add_prop("tree", Vector2(920.0, 920.0))
	_border_trees(m, rng, [Rect2(1300.0, 470.0, 260.0, 190.0), Rect2(-40.0, 470.0, 200.0, 190.0)], "tree")

	var elder := m.add_npc("elder", "Elder Mira", Vector2(640.0, 420.0), Color(0.62, 0.45, 0.78), Color(0.92, 0.92, 0.95))
	elder.has_news = not Game.quest_done
	m.add_npc("merchant", "Pim the Merchant", Vector2(500.0, 735.0), Color(0.95, 0.65, 0.3), Color(0.35, 0.22, 0.15))
	m.add_npc("smith", "Gaspar the Smith", Vector2(1000.0, 740.0), Color(0.55, 0.42, 0.35), Color(0.2, 0.2, 0.2))
	var statue := m.add_npc("statue", "Statue of Beginnings", Vector2(750.0, 268.0), Color.WHITE, Color.WHITE)
	statue.hide_body = true
	m.add_npc("guild", "Guild Master Lio", Vector2(1120.0, 450.0), Color(0.3, 0.3, 0.38), Color(0.85, 0.85, 0.9))
	for cid in Data.COMPANION_ORDER:
		if not Game.party.has(cid):
			var ci: Dictionary = Data.COMPANIONS[cid]
			m.add_npc(str(cid), str(ci["name"]), ci["npc_pos"], ci["color"], ci["hair"])

	m.add_portal(Vector2(1455.0, 565.0), "field", "west", "Mochi Meadow")
	m.add_npc("keeper", "Nether Keeper Vex", Vector2(190.0, 470.0), Color(0.4, 0.25, 0.55), Color(0.85, 0.3, 0.45))
	if Game.boss_kills > 0:
		m.add_portal(Vector2(70.0, 560.0), "tower", "start", "Nether Tower  (Floor %d)" % Game.tower_floor)
	m.spawns = {
		"default": Vector2(750.0, 720.0),
		"start": Vector2(750.0, 720.0),
		"respawn": Vector2(750.0, 720.0),
		"east": Vector2(1350.0, 600.0),
		"west": Vector2(190.0, 620.0),
	}
	return m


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

static func _tower() -> GameMap:
	var m := GameMap.new()
	var f := maxi(1, Game.tower_floor)
	m.setup("tower", "Nether Tower  ·  Floor %d" % f, Rect2(0.0, 0.0, 1300.0, 1000.0), Color(0.3, 0.24, 0.38))
	m.is_tower = true
	m.tower_floor = f
	m.tower_level = GameMap.floor_level(f)
	m.squad.tactics = Squad.tier_for_floor(f)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4004 + f
	m.ground.add_plaza(Vector2(650.0, 480.0), 360.0, Color(0.38, 0.3, 0.48))
	m.ground.scatter_decor(rng, 260, [Color(0.85, 0.5, 1.0), Color(0.5, 0.9, 1.0)])
	_border_trees(m, rng, [Rect2(560.0, 880.0, 180.0, 200.0)], "pine")
	# Boss floors get big rocks: cover from Wren's spells (and room to dodge).
	var rock_size := Vector2(1.9, 2.3) if f % 10 == 0 else Vector2(0.9, 1.3)
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.5
		m.add_prop("rock", Vector2(650.0, 480.0) + Vector2(cos(a) * 250.0, sin(a) * 200.0), rng.randf_range(rock_size.x, rock_size.y))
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
	return m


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
