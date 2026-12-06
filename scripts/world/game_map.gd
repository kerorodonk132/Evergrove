class_name GameMap
extends Node2D
## One playable area: ground, props, NPCs, portals and monster spawns.
## Layers, bottom to top: ground, ground_fx (telegraphs), entities (y-sorted), top_fx.

const RESPAWN_TIME := 20.0

var map_id := ""
var display_name := ""
var bounds := Rect2(0.0, 0.0, 1000.0, 1000.0)
var spawns := {}
var ground: Ground
var ground_fx: Node2D
var entities: Node2D
var top_fx: Node2D
var monster_spawns: Array = []
var boss_spawn := Vector2.ZERO
var has_boss := false


func setup(id: String, p_name: String, rect: Rect2, grass: Color) -> void:
	map_id = id
	display_name = p_name
	bounds = rect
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


func get_spawn(id: String) -> Vector2:
	if spawns.has(id):
		return spawns[id]
	if spawns.has("default"):
		return spawns["default"]
	return bounds.get_center()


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


func add_monster_spawn(kind: String, pos: Vector2) -> void:
	monster_spawns.append([kind, pos])


func spawn_all() -> void:
	for entry in monster_spawns:
		_spawn_monster(str(entry[0]), entry[1])
	if has_boss and Game.boss_ref == null:
		var b := KingMochi.new()
		b.setup("king_mochi", boss_spawn)
		b.arena = bounds
		entities.add_child(b)


func _spawn_monster(kind: String, pos: Vector2) -> void:
	var m := Monster.new()
	m.setup(kind, pos)
	m.died.connect(_on_monster_died.bind(kind, pos))
	entities.add_child(m)


func _on_monster_died(_m, kind: String, pos: Vector2) -> void:
	var timer := get_tree().create_timer(RESPAWN_TIME, false)
	timer.timeout.connect(_respawn.bind(kind, pos))


func _respawn(kind: String, pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var at := pos
	if p != null and p.global_position.distance_to(pos) < 260.0:
		# Don't pop a monster right on top of the player: try again shortly.
		var timer := get_tree().create_timer(5.0, false)
		timer.timeout.connect(_respawn.bind(kind, pos))
		return
	_spawn_monster(kind, at)
	Fx.burst(at, Color(0.8, 1.0, 0.8), 26.0, 0.3)
