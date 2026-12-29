class_name GameMap
extends Node2D
## One playable area: ground, props, NPCs, portals and monster spawns.
## Layers, bottom to top: ground, ground_fx (telegraphs), entities (y-sorted), top_fx.

const RESPAWN_TIME := 20.0

var map_id := ""
var display_name := ""
var bounds := Rect2(0.0, 0.0, 1000.0, 1000.0)
## Where characters can actually walk (inside any inner walls).
var walk_area := Rect2(0.0, 0.0, 1000.0, 1000.0)
var spawns := {}
var ground: Ground
var ground_fx: Node2D
var entities: Node2D
var top_fx: Node2D
var monster_spawns: Array = []
## Hands out attack turns and flank spots; tactics tier set by MapBuilder.
var squad := Squad.new()
var boss_spawn := Vector2.ZERO
## The tower biome of this floor (see Biomes), empty elsewhere.
var biome := {}
var has_boss := false
# Nether Tower floors
var is_tower := false
var tower_floor := 1
var tower_level := 1
var tower_spots: Array = []
var alive := 0
var cleared := false
## Cleared while the hooded figure was here: the way up opens once he's gone.
var routes_waiting := false
## The tower room's shape (see RoomShape): its name, the solid blocks cut out
## of it, the middle of its open floor and where the route portals go.
var room_shape := "rectangle"
var room_holes: Array = []
var hub := Vector2.INF
var route_spots: Array = []

const TOWER_KINDS := [
	"mochi", "fire_mochi", "thornling", "buzzbee", "hopkin", "twin_mochi", "shroomp", "pebblet",
	"cactling", "clackle", "wisp", "nightwing", "skelly_pup", "ember_imp",
]
const TOWER_TOP_FLOOR := 200
## The demo ends at this floor. Floors above it are kept for the full game.
const DEMO_TOP_FLOOR := 50
## Above this floor the tower grows tougher on every floor, on top of the
## monsters' rising levels: their HP and attack grow by POWER_STEP per floor,
## compounding (part of the rebirth design). Never shown to the player.
const POWER_FROM := 50
const POWER_STEP := 0.0215
## The step in use (simulations try other values with power=...).
static var power_step := POWER_STEP
## The Ashen Banner grows at the same rate, but its growth is shifted up the
## tower: it's never weaker than before floor 50, then compounds from where
## the scale puts it. This sets where a first run hits its wall: at 0.65 a
## well-played character (no rebirths) wins on floor 90 and dies on floor
## 100 most of the time (the "wall" simulation, Dec 2026).
const BANNER_POWER_SCALE := 0.65
static var banner_power_scale := BANNER_POWER_SCALE
## Chance for each tower monster to be the biome's rare one (max one per floor).
const RARE_CHANCE := 0.05
const TOWER_XP_BONUS := 3.0
## Tower routes: how many floors each portal jumps. Jumps never pass a boss floor.
const ROUTES := [1, 5, 10]
const ROUTE_NAMES := {1: "next floor", 5: "risky route", 10: "very risky route"}


## Monster level on a tower floor. Floor 1 = Lv 16, floor 82 = Lv 502.
## Monster level on a tower floor: 13 on floor 1, 520 on floor 200.
## The highest floor you can climb to: the demo's last floor, or the top of
## the tower in the full game (tests and simulations turn the demo off).
## Where you climb again from after losing to the Ashen Banner on floor
## [param f]: the floor after the last Banner floor you beat.
static func banner_retry_floor(f: int) -> int:
	return maxi(1, f - (f - 1) % 10)


static func top_floor() -> int:
	return DEMO_TOP_FLOOR if Game.demo else TOWER_TOP_FLOOR


## How much tougher than usual a floor's monsters and Ashen Banner are.
static func tower_power(f: int) -> float:
	return pow(1.0 + power_step, float(f - POWER_FROM)) if f > POWER_FROM else 1.0


static func banner_power(f: int) -> float:
	return maxf(1.0, tower_power(f) * banner_power_scale)


static func floor_level(f: int) -> int:
	return 10 + roundi(2.55 * float(f))


func _enter_tree() -> void:
	RoomShape.holes = room_holes
	RoomShape.walk = walk_area


## The middle of the open floor: where loot drops and the way up appears.
func hub_point() -> Vector2:
	return hub if hub != Vector2.INF else bounds.get_center()


## [param p], or the nearest point round it that's open floor.
func open_point(p: Vector2, r: float = 30.0) -> Vector2:
	return RoomShape.free_point(p, walk_area, r, room_holes)


## Walls round the room's holes, standing RoomShape.PAD out from each.
func add_room_walls(holes: Array) -> void:
	room_holes = holes
	if holes.is_empty():
		return
	var body := StaticBody2D.new()
	body.name = "RoomWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	for h in holes:
		var rect: Rect2 = (h as Rect2).grow(RoomShape.PAD).intersection(bounds)
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		cs.shape = shape
		cs.position = rect.get_center()
		body.add_child(cs)
	add_child(body)


func setup(id: String, p_name: String, rect: Rect2, grass: Color) -> void:
	map_id = id
	display_name = p_name
	bounds = rect
	walk_area = rect
	ground = Ground.new()
	ground.bounds = rect
	ground.base_color = grass
	add_child(ground)
	ground_fx = Node2D.new()
	ground_fx.name = "GroundFx"
	add_child(ground_fx)
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	top_fx = Node2D.new()
	top_fx.name = "TopFx"
	top_fx.z_index = 30
	add_child(top_fx)
	_add_walls()


func _add_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var t := 200.0
	var r := bounds
	var rects := [
		Rect2(r.position.x - t, r.position.y - t, r.size.x + t * 2.0, t),
		Rect2(r.position.x - t, r.end.y, r.size.x + t * 2.0, t),
		Rect2(r.position.x - t, r.position.y, t, r.size.y),
		Rect2(r.end.x, r.position.y, t, r.size.y),
	]
	for rr in rects:
		var rect: Rect2 = rr
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		cs.shape = shape
		cs.position = rect.get_center()
		body.add_child(cs)
	add_child(body)


## Invisible walls just inside the border scenery (trees, pillars...) so no
## one can walk in among it and hide behind it. insets = left, top, right,
## bottom; gaps = openings to keep (the exit), as Rect2s.
func add_inner_walls(left: float, top: float, right: float, bottom: float, gaps: Array = []) -> void:
	var body := StaticBody2D.new()
	body.name = "InnerWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var r := bounds
	var bands := [
		Rect2(r.position.x, r.position.y, r.size.x, top),
		Rect2(r.position.x, r.position.y, left, r.size.y),
		Rect2(r.end.x - right, r.position.y, right, r.size.y),
	]
	# The bottom band, split around any gap.
	var xs: Array = [r.position.x]
	for g in gaps:
		var gap: Rect2 = g
		xs.append(gap.position.x)
		xs.append(gap.end.x)
	xs.append(r.end.x)
	for i in range(0, xs.size(), 2):
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 > x0:
			bands.append(Rect2(x0, r.end.y - bottom, x1 - x0, bottom))
	for b in bands:
		var rect: Rect2 = b
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		cs.shape = shape
		cs.position = rect.get_center()
		body.add_child(cs)
	add_child(body)
	walk_area = Rect2(r.position.x + left, r.position.y + top, r.size.x - left - right, r.size.y - top - bottom)


func get_spawn(id: String) -> Vector2:
	if spawns.has(id):
		return spawns[id]
	if spawns.has("default"):
		return spawns["default"]
	return bounds.get_center()


## A walk past everything worth seeing: [position, caption] (the town only;
## used by the --town-tour recording).
var tour: Array = []


func add_prop(kind: String, pos: Vector2, size: float = 1.0) -> Prop:
	var p := Prop.new()
	p.kind = kind
	p.size = size
	p.position = pos
	entities.add_child(p)
	return p


func add_npc(id: String, p_name: String, pos: Vector2, color: Color, hair: Color) -> Npc:
	var n := Npc.new()
	n.npc_id = id
	n.display_name = p_name
	n.body_color = color
	n.hair_color = hair
	n.position = pos
	entities.add_child(n)
	return n


func add_portal(pos: Vector2, target_map: String, target_spawn: String, label: String) -> Portal:
	var p := Portal.new()
	p.target_map = target_map
	p.target_spawn = target_spawn
	p.label = label
	p.position = pos
	ground_fx.add_child(p)
	return p


func add_monster_spawn(kind: String, pos: Vector2, lvl: int = 0) -> void:
	monster_spawns.append([kind, pos, lvl])


func spawn_all() -> void:
	if is_tower:
		_spawn_tower_floor()
		return
	for entry in monster_spawns:
		_spawn_monster(str(entry[0]), entry[1], int(entry[2]))
	if has_boss and Game.boss_ref == null:
		var b := KingMochi.new()
		b.setup("king_mochi", boss_spawn)
		b.arena = bounds
		entities.add_child(b)


func _spawn_tower_floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + tower_floor
	alive = 0
	cleared = false
	routes_waiting = false
	var count := 6 + mini(6, tower_floor / 5)
	if tower_floor % 10 == 0:
		# Boss floors are the tower's real fights: the Ashen Banner, a rival
		# party (see Rival). Together they have the old boss's HP and hit about
		# as hard. Level-ups don't heal while any of them stands, so dodging,
		# focus and potions decide it.
		Game.potion_in_boss_fight = false
		_spawn_rivals()
		count = 0
	# Each biome has 15 monsters: five themed versions of the regular ones and
	# ten of its own (see Bestiary). Each spawn has a 5% chance to be the
	# biome's rare monster instead (at most one per floor).
	var roster: Array = (biome.get("monsters", []) as Array).duplicate()
	var bi := Biomes.index_for_floor(tower_floor)
	for id in Bestiary.ids_for_biome(bi):
		roster.append([id, "", null, ""])
	var rare_spawned := false
	for i in count:
		var entry: Array = roster[rng.randi_range(0, roster.size() - 1)] if not roster.is_empty() else [str(TOWER_KINDS[rng.randi_range(0, TOWER_KINDS.size() - 1)]), "", null, ""]
		# Not seeded: a rare can turn up on any visit, not on fixed floors.
		if not rare_spawned and randf() < RARE_CHANCE:
			rare_spawned = true
			entry = [Bestiary.rare_id(bi), "", null, ""]
			Game.toast.emit("Something rare lurks on this floor: %s!" % str(Data.monster(Bestiary.rare_id(bi))["name"]), Color(1.0, 0.85, 0.35))
		var kind := str(entry[0])
		var pos: Vector2 = tower_spots[i % tower_spots.size()]
		pos += Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-40.0, 40.0))
		var m := Monster.new()
		m.setup(kind, pos, tower_level + rng.randi_range(-2, 2))
		m.apply_variant(Biomes.variant(entry))
		m.apply_power(tower_power(tower_floor))
		m.respawns = false
		m.aggressive = true
		m.xp_bonus = TOWER_XP_BONUS
		m.died.connect(_on_tower_monster_died)
		if str(Data.monster(kind).get("splits_into", "")) != "":
			# The two halves it splits into must also fall before the floor is clear.
			alive += 2
			m.split_spawned.connect(_on_tower_split)
		entities.add_child(m)
		alive += 1
	_maybe_spawn_hooded()


## The hooded figure may turn up (see HoodedFigure): never in tests unless
## a test asks for him.
func _maybe_spawn_hooded() -> void:
	if Game.main != null and Game.main.testing and not Game.main.hooded_in_tests:
		return
	if not HoodedFigure.may_appear(tower_floor):
		return
	spawn_hooded()
	Game.toast.emit("You feel watched...", Color(0.78, 0.75, 0.95))


## He appears at the tower spot furthest from where you came in.
func spawn_hooded() -> HoodedFigure:
	var from: Vector2 = spawns.get("start", bounds.get_center() + Vector2(0.0, bounds.size.y * 0.4))
	var pos := open_point(hub_point() + Vector2(0.0, -170.0))
	var best := -1.0
	for spot in tower_spots:
		var d := (spot as Vector2).distance_to(from)
		if d > best:
			best = d
			pos = spot
	if has_rivals():
		# Off to the side of the Banner, not in the middle of them.
		pos = open_point(boss_spawn + Vector2(260.0, -40.0))
	var h := HoodedFigure.new()
	h.setup_hooded(pos, tower_floor, tower_level)
	h.xp_bonus = TOWER_XP_BONUS
	entities.add_child(h)
	Fx.burst(h.global_position, Color(0.3, 0.26, 0.4), 70.0, 0.7)
	return h


## Formation around the boss spot (you come in from the south).
const RIVAL_SPOTS := {
	"paladin": Vector2(0.0, 80.0), "swordsman": Vector2(-100.0, 50.0), "assassin": Vector2(130.0, 30.0),
	"mage": Vector2(-120.0, -50.0), "priest": Vector2(50.0, -80.0), "leader": Vector2(0.0, 0.0),
}


## True on Ashen Banner floors (every 10th floor of the tower).
func has_rivals() -> bool:
	return is_tower and tower_floor % 10 == 0


func _spawn_rivals() -> void:
	Game.rivals.clear()
	var team := Rival.team_for_floor(tower_floor)
	var total := Rival.share_total(team)
	for role in team:
		var r := Rival.new()
		var spot: Vector2 = RIVAL_SPOTS.get(str(role), Vector2.ZERO)
		r.setup_rival(str(role), boss_spawn + spot, tower_level, tower_floor, total)
		r.xp_bonus = TOWER_XP_BONUS
		r.died.connect(_on_tower_monster_died)
		entities.add_child(r)
		alive += 1
	Game.toast.emit(Rival.intro_text(tower_floor), Color(1.0, 0.7, 0.55))
	if Game.rebirth_active and tower_floor > POWER_FROM:
		Game.toast.emit("Careful: if you fall above floor 50, you'll be reborn.", Color(1.0, 0.55, 0.5))
	else:
		Game.toast.emit("Careful: losing here costs half your gold, all your potions, and sends you back to floor %d." % banner_retry_floor(tower_floor), Color(1.0, 0.55, 0.5))


func _on_tower_split(bit) -> void:
	var b := bit as Monster
	b.aggressive = true
	b.died.connect(_on_tower_monster_died)


func _on_tower_monster_died(_m) -> void:
	alive -= 1
	if alive > 0 or cleared:
		return
	cleared = true
	Sfx.play("fanfare")
	# Jumping ahead never costs mastery: clearing floor 30 straight after
	# floor 20 gives the 10 levels the skipped floors would have.
	var gained := maxi(1, tower_floor - Game.tower_best)
	if Game.tower_route == 10 and gained > 1:
		Game.unlock("daredevil")
	Game.tower_best = maxi(Game.tower_best, tower_floor)
	Game.record_floor = maxi(Game.record_floor, tower_floor)
	Game.floors_climbed += 1
	Journal.fade()
	Game.add_mastery(gained)
	Game.toast.emit("Floor %d cleared! %s weapon mastery Lv %d." % [tower_floor, Game.job_name(), Game.mastery_level()], Color(0.75, 0.6, 1.0))
	LootDrop.spawn(hub_point(), "gold", "", int(50.0 * pow(float(tower_level), 0.8)))
	if tower_floor >= top_floor():
		Game.tower_floor = top_floor()
		if tower_floor == DEMO_TOP_FLOOR:
			Game.main.floor_50_story.call_deferred()
		else:
			Game.toast.emit("You reached the top of the Nether Tower!", Ui.ACCENT)
	elif HoodedFigure.present():
		# He bars the way up: only the exit is open until he's gone.
		routes_waiting = true
		Game.toast.emit("The hooded figure bars the way up. Drive him off or outlast him; the exit is open.", Color(0.78, 0.75, 0.95))
	else:
		_add_route_portals()
		if tower_floor == DEMO_TOP_FLOOR:
			# The hooded figure, and rebirth (full game).
			Game.main.floor_50_story.call_deferred()
	_maybe_spawn_ghost()
	var page := Game.page_due()
	if page > 0:
		# A torn page of the hooded figure's journal drifts down.
		LootDrop.spawn(open_point(hub_point() + Vector2(0.0, -90.0)), "page", "", page)
		Game.toast.emit("A torn page drifts down...", Color(0.85, 0.8, 0.65))
	Game.save_game()


## The hooded figure left (driven off, beaten, or out of time): if the floor
## was cleared while he was here, the way up opens now.
func on_hooded_gone() -> void:
	if not routes_waiting or not cleared or HoodedFigure.present() or not is_inside_tree():
		return
	routes_waiting = false
	_add_route_portals()
	Sfx.play("fanfare")
	Game.toast.emit("The hooded figure is gone. The way up is open.", Ui.ACCENT)
	Game.save_game()


## Your past self rises once the floor where you fell is clear (see Ghost).
func _maybe_spawn_ghost() -> void:
	if Game.ghost.is_empty() or int(Game.ghost.get("floor", -1)) != tower_floor:
		return
	spawn_ghost(Game.ghost)
	Game.toast.emit("This is where you fell. Your past self rises to meet you...", Color(0.75, 0.88, 1.0))


func spawn_ghost(snap: Dictionary) -> Ghost:
	var g := Ghost.new()
	g.setup_ghost(snap, open_point(hub_point() + Vector2(0.0, -170.0)), Game.party.size())
	g.xp_bonus = TOWER_XP_BONUS
	entities.add_child(g)
	Fx.burst(g.global_position, Color(0.75, 0.88, 1.0), 60.0, 0.6)
	return g


## The floor a route leads to from [param from_floor]: [param step] floors up,
## but never past the next boss floor (the Ashen Banner can't be skipped).
static func jump_target(from_floor: int, step: int) -> int:
	var next_boss := (from_floor / 10 + 1) * 10
	return mini(mini(from_floor + step, next_boss), top_floor())


## One portal per route. Your current route's portal sits in the middle, and
## the town gate follows it too, so you can keep taking the risky route
## without going back to Vex.
func _add_route_portals() -> void:
	var targets := {}
	for r in ROUTES:
		var step := int(r)
		var to := jump_target(tower_floor, step)
		if not targets.has(to) or step == Game.tower_route:
			targets[to] = step
	var order: Array = targets.keys()
	order.sort()
	var mine := jump_target(tower_floor, Game.tower_route)
	var spots: Array = route_spots
	if spots.size() < 3:
		var c := bounds.get_center()
		spots = [c + Vector2(0.0, 40.0), c + Vector2(-190.0, 60.0), c + Vector2(190.0, 60.0)]
	var i := 1
	for to in order:
		var floor_to := int(to)
		var step := int(targets[floor_to])
		var label := "Floor %d  (Lv %d)" % [floor_to, floor_level(floor_to)]
		if floor_to % 10 == 0:
			label += "  Ashen Banner"
		if step > 1 and floor_to - tower_floor > 1:
			label += "  · " + str(ROUTE_NAMES[step])
		var pos: Vector2 = spots[0] if floor_to == mine else spots[mini(i, 2)]
		if floor_to != mine:
			i += 1
		if floor_to == mine and order.size() > 1:
			label += "  (your route)"
		add_portal(pos, "tower_goto", "%d:%d" % [floor_to, step], label)
	Game.tower_floor = mine


func _spawn_monster(kind: String, pos: Vector2, lvl: int = 0) -> void:
	var m := Monster.new()
	m.setup(kind, pos, lvl)
	m.died.connect(_on_monster_died.bind(kind, pos, lvl))
	entities.add_child(m)


func _on_monster_died(_m, kind: String, pos: Vector2, lvl: int) -> void:
	var timer := get_tree().create_timer(RESPAWN_TIME, false)
	timer.timeout.connect(_respawn.bind(kind, pos, lvl))


func _respawn(kind: String, pos: Vector2, lvl: int = 0) -> void:
	if not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var at := pos
	if p != null and p.global_position.distance_to(pos) < 260.0:
		# Don't pop a monster right on top of the player: try again shortly.
		var timer := get_tree().create_timer(5.0, false)
		timer.timeout.connect(_respawn.bind(kind, pos, lvl))
		return
	_spawn_monster(kind, at, lvl)
	Fx.burst(at, Color(0.8, 1.0, 0.8), 26.0, 0.3)
