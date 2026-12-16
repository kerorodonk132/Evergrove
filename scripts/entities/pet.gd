class_name Pet
extends Monster
## Your pet: a small, friendly copy of a tamed monster that trots after you.
## It doesn't fight and can't be hit (see Pets for what it does).

const FOLLOW := 46.0
const SCALE := 0.6


func setup_pet(kind_id: String, pos: Vector2) -> void:
	setup(kind_id, pos, 1)
	display_name = ""
	respawns = false


func _ready() -> void:
	super()
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	scale = Vector2(SCALE, SCALE)
	z_index = 0


func _physics_process(delta: float) -> void:
	anim += delta
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var side := -1.0 if p.global_position.x >= global_position.x else 1.0
	var target := p.global_position + Vector2(side * FOLLOW, 14.0)
	var to := target - global_position
	if to.length() > 600.0:
		global_position = target
		velocity = Vector2.ZERO
	elif to.length() > 8.0:
		velocity = to.normalized() * minf(to.length() * 4.0, 360.0)
		global_position += velocity * delta
	else:
		velocity = Vector2.ZERO
	queue_redraw()


func receive_hit(_raw: float, _attack_element: String, _crit_chance: float, _knock: Vector2, _crit_mult: float = 1.4) -> float:
	return 0.0
