class_name MapBuilder
extends RefCounted
## Builds the three demo maps in code: Bloomhaven (town), Mochi Meadow (field)
## and the Grove of the King (boss arena). Layouts use a fixed random seed so
## they look the same every time.

const STONE := Color(0.82, 0.78, 0.68)
const DIRT := Color(0.79, 0.67, 0.46)
const FLOWERS := [Color(1.0, 0.6, 0.75), Color(1.0, 1.0, 1.0), Color(0.7, 0.6, 1.0), Color(1.0, 0.85, 0.35)]


static func build(id: String) -> GameMap:
	if id == "field":
		return _field()
	if id == "grove":
		return _grove()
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
	m.setup("town", "Bloomhaven", Rect2(0.0, 0.0, 1500.0, 1100.0), Color(0.45, 0.7, 0.38))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1001
	var east_path := PackedVector2Array([Vector2(960.0, 560.0), Vector2(1200.0, 575.0), Vector2(1500.0, 560.0)])
	m.ground.add_path(east_path, 70.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(750.0, 330.0), Vector2(750.0, 230.0)]), 50.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(540.0, 560.0), Vector2(320.0, 560.0), Vector2(320.0, 330.0)]), 50.0, DIRT)
	m.ground.add_path(PackedVector2Array([Vector2(320.0, 560.0), Vector2(320.0, 900.0)]), 50.0, DIRT)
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
	_border_trees(m, rng, [Rect2(1300.0, 470.0, 260.0, 190.0)], "tree")

	var elder := m.add_npc("elder", "Elder Mira", Vector2(640.0, 420.0), Color(0.62, 0.45, 0.78), Color(0.92, 0.92, 0.95))
	elder.has_news = not Game.quest_done
	m.add_npc("merchant", "Pim the Merchant", Vector2(500.0, 735.0), Color(0.95, 0.65, 0.3), Color(0.35, 0.22, 0.15))
	m.add_npc("smith", "Gaspar the Smith", Vector2(1000.0, 740.0), Color(0.55, 0.42, 0.35), Color(0.2, 0.2, 0.2))
	var statue := m.add_npc("statue", "Statue of Beginnings", Vector2(750.0, 268.0), Color.WHITE, Color.WHITE)
	statue.hide_body = true
	m.add_npc("guild", "Guild Master Lio", Vector2(1120.0, 450.0), Color(0.3, 0.3, 0.38), Color(0.85, 0.85, 0.9))
	if not Game.companion_hired:
		m.add_npc("brann", "Brann", Vector2(880.0, 420.0), Color(0.72, 0.75, 0.82), Color(0.4, 0.26, 0.16))

	m.add_portal(Vector2(1455.0, 565.0), "field", "west", "Mochi Meadow")
	m.spawns = {
		"default": Vector2(750.0, 720.0),
		"start": Vector2(750.0, 720.0),
		"respawn": Vector2(750.0, 720.0),
		"east": Vector2(1350.0, 600.0),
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
	m.ground.add_path(path, 64.0, DIRT)
	m.ground.scatter_decor(rng, 950, FLOWERS)
	_border_trees(m, rng, [Rect2(-40.0, 800.0, 140.0, 200.0), Rect2(2700.0, 800.0, 140.0, 200.0)], "tree")

	var keep_clear := [Vector2(160.0, 900.0), Vector2(2620.0, 900.0), Vector2(60.0, 900.0), Vector2(2740.0, 900.0)]
	var placed := 0
	var tries := 0
	while placed < 85 and tries < 2000:
		tries += 1
		var pos := Vector2(rng.randf_range(120.0, 2680.0), rng.randf_range(140.0, 1680.0))
		if _dist_to_path(pos, path) < 75.0:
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
	m.add_portal(Vector2(60.0, 900.0), "town", "east", "Bloomhaven")
	m.add_portal(Vector2(2740.0, 900.0), "grove", "south", "Grove of the King (Lv 6+)")
	m.spawns = {
		"default": Vector2(170.0, 900.0),
		"west": Vector2(170.0, 900.0),
		"east": Vector2(2610.0, 900.0),
	}

	_zone(m, rng, "mochi", 8, Rect2(320.0, 300.0, 650.0, 1200.0))
	_zone(m, rng, "mochi", 3, Rect2(1000.0, 400.0, 650.0, 1000.0))
	_zone(m, rng, "fire_mochi", 5, Rect2(1000.0, 400.0, 650.0, 1000.0))
	_zone(m, rng, "thornling", 5, Rect2(1750.0, 180.0, 800.0, 520.0))
	_zone(m, rng, "buzzbee", 5, Rect2(1750.0, 1100.0, 800.0, 520.0))
	return m


static func _zone(m: GameMap, rng: RandomNumberGenerator, kind: String, count: int, area: Rect2) -> void:
	for i in count:
		var pos := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		m.add_monster_spawn(kind, pos)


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
