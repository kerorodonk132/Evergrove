class_name TowerHazards
## Which hazards each Nether Tower biome has, and where they go on a floor
## (see Hazard, Barrel). Each biome starts gentle on its first floor and gets
## busier up to its tenth. Your start, the exit, the route portals and the
## Ashen Banner's places are always left clear.
##
## Every biome has its own: the first five (the demo's floors) bring the
## basics, the deeper fifteen new kinds and old ones re-themed (see Hazard).

const BY_BIOME := {
	0: ["barrels"],                         # Violet Halls
	1: ["rockfall", "barrels"],             # Mossy Cellars
	2: ["spores"],                          # Mushroom Grotto
	3: ["water"],                           # Sunken Garden
	4: ["lava", "firejets"],                # Ember Forge
	5: ["blizzard", "icicles"],             # Frost Hollow
	6: ["spikes", "quicksand"],             # Sandstone Ruins
	7: ["thorns", "pollen"],                # Thorn Maze
	8: ["beams", "shards"],                 # Crystal Caverns
	9: ["bone_spikes", "miasma"],           # Bone Catacombs
	10: ["lightning", "wind"],              # Storm Ramparts
	11: ["saws", "steam"],                  # Clockwork Workshop
	12: ["books", "ink"],                   # Shadow Library
	13: ["wind", "rifts"],                  # Floating Isles
	14: ["tide", "geysers"],                # Coral Depths
	15: ["mortars", "barrels"],             # Ashen Barracks
	16: ["bog", "spores"],                  # Poison Bog
	17: ["lava", "firejets", "embers"],     # Molten Core
	18: ["sweep", "meteors"],               # Starlit Observatory
	19: ["blizzard", "lightning"],          # The Summit
}

## Falling things: the look (see Hazard.DROPS) and the share of max HP a hit
## takes from you.
const DROPS := {
	"rockfall": ["", 0.18], "icicles": ["icicle", 0.16], "shards": ["shard", 0.18],
	"lightning": ["bolt", 0.2], "books": ["book", 0.14], "mortars": ["bomb", 0.24],
	"embers": ["ember", 0.18], "meteors": ["meteor", 0.28],
}
## Pools: all deep water underneath (slow, no rolling), with their own look.
const POOLS := {"water": "", "quicksand": "quicksand", "ink": "ink", "tide": "tide", "bog": "bog"}
## Clouds: poison mushrooms, pollen puffballs, grave miasma.
const CLOUDS := {"spores": "", "pollen": "pollen", "miasma": "miasma"}

## Shown once per save, the first time you meet each hazard.
const HINTS := {
	"barrels": "Explosive barrels! Hit one and it blows up a moment later: lure monsters next to it, then step back.",
	"rockfall": "Rocks fall from the ceiling here. When a shadow grows under you, get out (or roll).",
	"spores": "Giant mushrooms puff poison spores. When a cap swells, step out of its ring.",
	"water": "Deep water slows everyone and you can't roll in it. Watch for the tide: the pools grow.",
	"lava": "Lava cracks glow before they erupt. Stand clear when they brighten (or roll).",
	"firejets": "Fire jets blast along the red lines. Wait for the burst, then run past.",
	"blizzard": "Snowstorm! Arrows show which way the next gust blows, then it shoves everyone that way. Brace for it, or let it carry you clear.",
	"icicles": "Icicles fall from the ceiling. When a shadow grows under you, get out (or roll).",
	"spikes": "Spike traps! The plates glow, then spikes shoot up in a wave. Wait for them to drop, then cross.",
	"quicksand": "Quicksand slows everyone and you can't roll in it. Now and then it spreads.",
	"thorns": "Brambles hurt and slow anyone in them, and now and then they grow out: watch for the ring.",
	"pollen": "Puffball flowers burst into stinging pollen. When one swells, step out of its ring.",
	"beams": "Crystals fire beams along the lit lines. Wait for the flash, then run past.",
	"shards": "Crystal shards drop from above. When a shadow grows under you, move.",
	"bone_spikes": "Bone spikes burst from the floor in waves. Watch the plates glow.",
	"miasma": "Old graves breathe a poison mist. When one stirs, step out of its ring.",
	"lightning": "Lightning! A crackling ring marks where it strikes: get out (or roll).",
	"wind": "Wind! Arrows show which way the next gust blows, then it shoves everyone (monsters too).",
	"saws": "Saw blades run along their rails. Time your crossing, or roll through.",
	"steam": "Steam pipes blast along the lines. Wait for the burst, then run past.",
	"books": "Books fall from the high shelves. When a shadow grows under you, move.",
	"ink": "Ink pools slow everyone and you can't roll in them. Now and then they spread.",
	"rifts": "Void rifts glow, then tear open along their length. Stand clear (or roll).",
	"tide": "The tide pools slow everyone and you can't roll in them. Watch them rise.",
	"geysers": "Geysers bubble, then blast up and throw anyone standing on them.",
	"mortars": "Mortar bombs! Big rings mark where they land: get out, and lure monsters in.",
	"bog": "Bog water slows everyone and you can't roll in it.",
	"embers": "Embers rain from the ceiling. When a shadow grows under you, move.",
	"sweep": "A star beam sweeps the room. The thin line shows where it points: stay out of its path when it flares.",
	"meteors": "Meteors! Huge rings mark where they land. Get out of the ring (or roll).",
}

const START := Vector2(650.0, 860.0)
const EXIT := Vector2(650.0, 950.0)
## Where hazards may go (inside the tower's invisible walls).
const AREA := Rect2(150.0, 130.0, 1000.0, 680.0)
## The room's holes (RoomShape) while placing: nothing goes in their walls.
static var _holes: Array = []
static var _hub := Vector2(650.0, 500.0)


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
	_holes = m.room_holes
	_hub = m.hub_point()
	var keep := _keep_clear(m)
	var busy := kinds.size() > 2
	# The big ones first (pools, then clouds and brambles), so they still find
	# room; rows, rails and vents fit in around them.
	var order: Array = kinds.duplicate()
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return _room_rank(str(a)) < _room_rank(str(b)))
	for k in order:
		var key := str(k)
		if DROPS.has(key):
			var drop: Array = DROPS[key]
			var h := Hazard.new()
			h.kind = "rockfall"
			h.look = str(drop[0])
			h.ramp = ramp * (0.6 if boss else 1.0)
			h.share_you = float(drop[1])
			h.share_monster = 0.25
			m.ground_fx.add_child(h)
			continue
		if POOLS.has(key):
			_spread(m, rng, keep, "water", 2 + (1 if ramp > 0.4 else 0) + (1 if ramp > 0.8 else 0), 0.0, ramp, str(POOLS[key]))
			continue
		if CLOUDS.has(key):
			_spread(m, rng, keep, "spores", 3 + roundi(ramp * 3.0), 85.0, ramp, str(CLOUDS[key]))
			continue
		match key:
			"barrels":
				_barrels(m, rng, keep, 2 if kinds.size() > 1 else 3 + roundi(ramp * 3.0))
			"lava":
				_lava(m, rng, keep, (2 if busy else 3) + roundi(ramp * (2.0 if busy else 3.0)), ramp)
			"rifts":
				_lava(m, rng, keep, 3 + roundi(ramp * 3.0), ramp, "rift")
			"firejets":
				if ramp >= 0.3:
					_jets(m, rng, keep, 1 + roundi((ramp - 0.3) / 0.7 * 3.0), ramp)
			"steam":
				_jets(m, rng, keep, 1 + roundi(ramp * 3.0), ramp, "steam")
			"beams":
				_jets(m, rng, keep, 1 + roundi(ramp * 3.0), ramp, "beam")
			"blizzard", "wind":
				_gust(m, ramp, "snow" if key == "blizzard" else "wind")
			"spikes", "bone_spikes":
				_spikes(m, rng, keep, 2 + roundi(ramp * 2.0), ramp, "bone" if key == "bone_spikes" else "")
			"thorns":
				_spread(m, rng, keep, "thorns", 3 + roundi(ramp * 2.0), 0.0, ramp, "")
			"geysers":
				_spread(m, rng, keep, "geyser", 3 + roundi(ramp * 3.0), 54.0, ramp, "")
			"saws":
				_saws(m, rng, keep, 2 + roundi(ramp * 2.0), ramp)
			"sweep":
				_sweep(m, keep, ramp)
	for k in kinds:
		if HINTS.has(str(k)) and not Game.hazards_seen.has(str(k)):
			Game.hazards_seen[str(k)] = true
			Game.toast.emit(str(HINTS[str(k)]), Color(1.0, 0.78, 0.45))


## Which hazards need the most room (placed first).
static func _room_rank(key: String) -> int:
	if POOLS.has(key):
		return 0
	if CLOUDS.has(key) or key == "thorns" or key == "geysers":
		return 1
	if key == "sweep":
		return 2
	if key == "lava" or key == "rifts" or key == "saws":
		return 3
	if key == "spikes" or key == "bone_spikes":
		return 4
	return 5


## Places to leave alone: where you start, the exit, the route portals, the
## monsters' spots (barrels are put near them on purpose, not on them), the
## Banner's formation and the scenery.
static func _keep_clear(m: GameMap) -> Array:
	var keep: Array = [[START, 170.0], [EXIT, 110.0]]
	for r in m.route_spots if m.route_spots.size() >= 3 else [Vector2(650.0, 540.0), Vector2(460.0, 560.0), Vector2(840.0, 560.0)]:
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
	if RoomShape.blocked(p, minf(r, 140.0) + 10.0, _holes):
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


## Clouds, pools, brambles and geysers, spread out across the room.
static func _spread(m: GameMap, rng: RandomNumberGenerator, keep: Array, kind: String, count: int, r: float, ramp: float, look: String) -> void:
	for i in count:
		var h := Hazard.new()
		h.kind = kind
		h.look = look
		h.ramp = ramp
		var room := r
		if kind == "water":
			# The Library's ink and the Bog's water sit among shelves and
			# trees: smaller pools.
			h.radius = rng.randf_range(80.0, 115.0) if look == "ink" or look == "bog" else rng.randf_range(105.0, 150.0)
			h.squash = rng.randf_range(0.55, 0.7)
			# Room for the tide too.
			room = h.radius * 1.35
		elif kind == "thorns":
			h.radius = rng.randf_range(56.0, 78.0)
			h.share_you = 0.035
			h.share_monster = 0.03
			# Room for them to grow.
			room = h.radius * 1.45
		elif kind == "geyser":
			h.radius = r
			h.share_you = 0.15
			h.share_monster = 0.2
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
		keep.append([p, room + 40.0])


static func _lava(m: GameMap, rng: RandomNumberGenerator, keep: Array, count: int, ramp: float, look: String = "") -> void:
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
			h.look = look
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


## Fire vents (or steam pipes, or crystals) on the side walls, blasting
## across the room.
static func _jets(m: GameMap, rng: RandomNumberGenerator, keep: Array, count: int, ramp: float, look: String = "") -> void:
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
			# On the room's wall, which may be a hole's edge; and the blast
			# stops short of any hole across the room.
			a = _wall_start(a, d)
			if a == Vector2.INF:
				continue
			var want := rng.randf_range(300.0, 420.0) * (1.25 if look == "beam" else 1.0)
			var room := _open_run(a, d, want)
			if room < 220.0:
				continue
			var h := Hazard.new()
			h.kind = "firejet"
			h.look = look
			h.ramp = ramp
			h.dir = d
			h.length = room
			h.width = 30.0 if look == "beam" else 40.0
			h.share_you = 0.12 if look == "steam" else 0.15
			h.share_monster = 0.2
			h.position = a
			m.ground_fx.add_child(h)
			used.append(y)
			break


## A wall vent's spot: [param a] on the room's side wall, moved out onto a
## hole's edge if a hole fills that part of the wall; INF if none fits.
static func _wall_start(a: Vector2, d: Vector2) -> Vector2:
	for i in 4:
		var moved := false
		for hh in _holes:
			var h: Rect2 = (hh as Rect2).grow(RoomShape.PAD + 20.0)
			if h.has_point(a):
				a.x = h.end.x + 4.0 if d.x > 0.0 else h.position.x - 4.0
				moved = true
		if not moved:
			return a if a.x > 100.0 and a.x < 1200.0 else Vector2.INF
	return Vector2.INF


## How far from [param a] along [param d] is open floor, up to [param most].
static func _open_run(a: Vector2, d: Vector2, most: float) -> float:
	var t := 20.0
	while t <= most:
		if RoomShape.blocked(a + d * t, 24.0, _holes):
			return t - 30.0
		t += 20.0
	return most


static func _line_free(a: Vector2, d: Vector2, length: float, keep: Array, r: float) -> bool:
	for k in 7:
		if not _free(a + d * length * float(k) / 6.0, keep, r):
			return false
	return true


## A snowstorm or wind across the whole floor: one hazard does it all.
static func _gust(m: GameMap, ramp: float, look: String) -> void:
	var h := Hazard.new()
	h.kind = "gust"
	h.look = look
	h.ramp = ramp
	h.position = AREA.get_center()
	m.ground_fx.add_child(h)


## Rows of spike plates that go off one after another, like a wave.
static func _spikes(m: GameMap, rng: RandomNumberGenerator, keep: Array, rows: int, ramp: float, look: String) -> void:
	var size := 30.0
	for i in rows:
		for tries in 50:
			var count := rng.randi_range(3, 5)
			var d := Vector2.RIGHT if rng.randf() < 0.6 else Vector2.DOWN
			var step := size * 2.0 + 8.0
			var a := _spot(rng, keep, size * 1.5)
			if a == Vector2.INF:
				break
			if not _line_free(a, d, step * float(count - 1), keep, size * 1.5):
				continue
			var period := lerpf(3.6, 2.6, ramp)
			for k in count:
				var h := Hazard.new()
				h.kind = "spikes"
				h.look = look
				h.ramp = ramp
				h.radius = size
				h.period = period
				# Each plate a beat after the one before: a wave.
				h.wait = 1.5 + 0.22 * float(k)
				h.share_you = 0.15
				h.share_monster = 0.2
				h.position = a + d * step * float(k)
				m.ground_fx.add_child(h)
				keep.append([h.position, size + 50.0])
			break


## Saw blades running along rails.
static func _saws(m: GameMap, rng: RandomNumberGenerator, keep: Array, count: int, ramp: float) -> void:
	for i in count:
		for tries in 60:
			var a := _spot(rng, keep, 30.0)
			if a == Vector2.INF:
				break
			var d := Vector2.RIGHT if rng.randf() < 0.5 else Vector2.DOWN
			if rng.randf() < 0.5:
				d = -d
			var length := rng.randf_range(220.0, 360.0)
			if not _line_free(a, d, length, keep, 34.0):
				continue
			var h := Hazard.new()
			h.kind = "saw"
			h.ramp = ramp
			h.dir = d
			h.length = length
			h.radius = 26.0
			h.speed = lerpf(150.0, 230.0, ramp) * rng.randf_range(0.9, 1.1)
			h.share_you = 0.14
			h.share_monster = 0.2
			h.position = a
			m.ground_fx.add_child(h)
			for k in 5:
				keep.append([a + d * length * float(k) / 4.0, 60.0])
			break


## The Observatory's lens, turning a star beam round the middle of the room.
static func _sweep(m: GameMap, keep: Array, ramp: float) -> void:
	# Near the middle of the room: the first free spot spiralling out (the
	# middle itself if nothing is free; the lens isn't solid).
	var mid := Vector2(650.0, 450.0) if _holes.is_empty() else _hub
	var spots: Array = [mid]
	for ring in range(1, 6):
		for i in 8:
			spots.append(mid + Vector2.from_angle(TAU * float(i) / 8.0) * 32.0 * float(ring))
	spots.append(mid)
	for idx in spots.size():
		var at: Vector2 = spots[idx]
		if idx < spots.size() - 1 and not _free(at, keep, 20.0):
			continue
		var h := Hazard.new()
		h.kind = "sweep"
		h.ramp = ramp
		h.length = 340.0
		h.width = 34.0
		h.spin = lerpf(0.45, 0.7, ramp)
		h.share_you = 0.16
		h.share_monster = 0.2
		h.position = at
		m.ground_fx.add_child(h)
		keep.append([at, 60.0])
		return
