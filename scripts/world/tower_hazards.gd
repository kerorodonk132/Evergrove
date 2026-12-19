class_name TowerHazards
## Which hazards each Nether Tower biome has, and where they go on a floor
## (see Hazard, Barrel). Each biome starts gentle on its first floor and gets
## busier up to its tenth. Your start, the exit, the route portals and the
## Ashen Banner's places are always left clear.
##
## The demo's five biomes have hazards so far; the rest of the tower gets
## them later (add a biome index to BY_BIOME).

const BY_BIOME := {
	0: ["barrels"],               # Violet Halls
	1: ["rockfall", "barrels"],   # Mossy Cellars
	2: ["spores"],                # Mushroom Grotto
	3: ["water"],                 # Sunken Garden
	4: ["lava", "firejets"],      # Ember Forge
}

## Shown once per save, the first time you meet each hazard.
const HINTS := {
	"barrels": "Explosive barrels! Hit one and it blows up a moment later: lure monsters next to it, then step back.",
	"rockfall": "Rocks fall from the ceiling here. When a shadow grows under you, get out (or roll).",
	"spores": "Giant mushrooms puff poison spores. When a cap swells, step out of its ring.",
	"water": "Deep water slows everyone and you can't roll in it. Watch for the tide: the pools grow.",
	"lava": "Lava cracks glow before they erupt. Stand clear when they brighten (or roll).",
	"firejets": "Fire jets blast along the red lines. Wait for the burst, then run past.",
}

const START := Vector2(650.0, 860.0)
const EXIT := Vector2(650.0, 950.0)
## Where hazards may go (inside the tower's invisible walls).
const AREA := Rect2(150.0, 130.0, 1000.0, 680.0)


static func kinds_for_floor(f: int) -> Array:
	return BY_BIOME.get(Biomes.index_for_floor(f), [])


static func place(m: GameMap, f: int) -> void:
	var kinds := kinds_for_floor(f)
	if kinds.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + f
	var ramp := float((f - 1) % 10) / 9.0
	var boss := f % 10 == 0
	var keep := _keep_clear(m)
	for k in kinds:
		match str(k):
			"barrels":
				_barrels(m, rng, keep, 2 if kinds.size() > 1 else 3 + roundi(ramp * 3.0))
			"rockfall":
				var h := Hazard.new()
				h.kind = "rockfall"
				h.ramp = ramp * (0.6 if boss else 1.0)
				h.share_you = 0.18
				h.share_monster = 0.25
				m.ground_fx.add_child(h)
			"spores":
				_spread(m, rng, keep, "spores", 3 + roundi(ramp * 3.0), 85.0, ramp)
			"water":
				_spread(m, rng, keep, "water", 2 + (1 if ramp > 0.4 else 0) + (1 if ramp > 0.8 else 0), 0.0, ramp)
			"lava":
				_lava(m, rng, keep, 3 + roundi(ramp * 3.0), ramp)
			"firejets":
				if ramp >= 0.3:
					_jets(m, rng, keep, 1 + roundi((ramp - 0.3) / 0.7 * 3.0), ramp)
	for k in kinds:
		if not Game.hazards_seen.has(str(k)):
			Game.hazards_seen[str(k)] = true
			Game.toast.emit(str(HINTS[str(k)]), Color(1.0, 0.78, 0.45))


## Places to leave alone: where you start, the exit, the route portals, the
## monsters' spots (barrels are put near them on purpose, not on them), the
## Banner's formation and the scenery.
static func _keep_clear(m: GameMap) -> Array:
	var keep: Array = [[START, 170.0], [EXIT, 110.0]]
	for r in [Vector2(650.0, 540.0), Vector2(460.0, 560.0), Vector2(840.0, 560.0)]:
		keep.append([r, 60.0])
	# Monsters' spots only keep the hazard's own body off them (a mushroom or
	# a pool's middle); its reach may cover them.
	for spot in m.tower_spots:
		keep.append([spot, 36.0, true])
	if m.tower_floor % 10 == 0:
		keep.append([m.boss_spawn, 90.0])
		for off in GameMap.RIVAL_SPOTS.values():
			keep.append([m.boss_spawn + (off as Vector2), 50.0])
	for c in m.entities.get_children():
		if c is Prop:
			keep.append([(c as Prop).position, 34.0 * maxf(1.0, (c as Prop).size)])
	return keep


static func _free(p: Vector2, keep: Array, r: float) -> bool:
	if not AREA.has_point(p):
		return false
	for k in keep:
		var reach := minf(r, 30.0) if (k as Array).size() > 2 else r
		if p.distance_to(k[0]) < float(k[1]) + reach:
			return false
	return true


## A free spot for something of radius [param r], or Vector2.INF.
static func _spot(rng: RandomNumberGenerator, keep: Array, r: float) -> Vector2:
	for i in 200:
		var p := Vector2(rng.randf_range(AREA.position.x, AREA.end.x), rng.randf_range(AREA.position.y, AREA.end.y))
		if _free(p, keep, r):
			return p
	return Vector2.INF


## Barrels go near the monsters' spots, so there's something to lure.
static func _barrels(m: GameMap, rng: RandomNumberGenerator, keep: Array, count: int) -> void:
	var placed := 0
	for i in 120:
		if placed >= count:
			break
		var spot: Vector2 = m.tower_spots[rng.randi_range(0, m.tower_spots.size() - 1)]
		var p := spot + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(70.0, 120.0)
		if not _free(p, keep, 24.0):
			continue
		var b := Barrel.new()
		b.setup_barrel(p)
		m.entities.add_child(b)
		keep.append([p, 130.0])
		placed += 1


## Spore mushrooms and water pools, spread out across the room.
static func _spread(m: GameMap, rng: RandomNumberGenerator, keep: Array, kind: String, count: int, r: float, ramp: float) -> void:
	for i in count:
		var h := Hazard.new()
		h.kind = kind
		h.ramp = ramp
		var room := r
		if kind == "water":
			h.radius = rng.randf_range(105.0, 150.0)
			h.squash = rng.randf_range(0.55, 0.7)
			# Room for the tide too.
			room = h.radius * 1.35
		else:
			h.radius = r
			h.share_you = 0.03
			h.share_monster = 0.02
		var p := _spot(rng, keep, room)
		if p == Vector2.INF:
			h.free()
			continue
		h.position = p
		m.ground_fx.add_child(h)
		keep.append([p, room + 60.0])


static func _lava(m: GameMap, rng: RandomNumberGenerator, keep: Array, count: int, ramp: float) -> void:
	for i in count:
		for tries in 60:
			var a := _spot(rng, keep, 20.0)
			if a == Vector2.INF:
				break
			var d := Vector2.from_angle(rng.randf_range(-0.6, 0.6) + (PI if rng.randf() < 0.5 else 0.0))
			if rng.randf() < 0.3:
				d = d.orthogonal()
			var length := rng.randf_range(170.0, 290.0)
			if not _line_free(a, d, length, keep, 26.0):
				continue
			var h := Hazard.new()
			h.kind = "lava"
			h.ramp = ramp
			h.dir = d
			h.length = length
			h.width = 46.0
			h.share_you = 0.16
			h.share_monster = 0.2
			h.position = a
			m.ground_fx.add_child(h)
			for k in 5:
				keep.append([a + d * length * float(k) / 4.0, 50.0])
			break


## Fire vents on the side walls, blasting across the room.
static func _jets(m: GameMap, rng: RandomNumberGenerator, keep: Array, count: int, ramp: float) -> void:
	var used: Array = []
	for i in count:
		for tries in 40:
			var left := rng.randf() < 0.5
			var y := rng.randf_range(200.0, 700.0)
			var ok := true
			for u in used:
				if absf(float(u) - y) < 110.0:
					ok = false
			if not ok:
				continue
			var a := Vector2(110.0 if left else 1190.0, y)
			var d := Vector2.RIGHT if left else Vector2.LEFT
			var h := Hazard.new()
			h.kind = "firejet"
			h.ramp = ramp
			h.dir = d
			h.length = rng.randf_range(300.0, 420.0)
			h.width = 40.0
			h.share_you = 0.15
			h.share_monster = 0.2
			h.position = a
			m.ground_fx.add_child(h)
			used.append(y)
			break


static func _line_free(a: Vector2, d: Vector2, length: float, keep: Array, r: float) -> bool:
	for k in 7:
		if not _free(a + d * length * float(k) / 6.0, keep, r):
			return false
	return true
