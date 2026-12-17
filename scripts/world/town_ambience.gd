class_name TownAmbience
extends Node
## The town's background sound: birdsong now and then, and Gaspar's hammer
## when you're near the forge (louder the closer you are).

var forge_pos := Vector2.ZERO
var _chirp := 2.0
var _clink := 1.0


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_chirp -= delta
	if _chirp <= 0.0:
		_chirp = randf_range(4.0, 9.0)
		Sfx.play("chirp", 0.2, -15.0, randf_range(0.9, 1.15))
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var d := p.global_position.distance_to(forge_pos)
	_clink -= delta
	if d < 380.0 and _clink <= 0.0:
		_clink = 1.5
		Sfx.play("clink", 0.05, lerpf(-9.0, -26.0, d / 380.0))
		# The second, lighter tap of each pair.
		get_tree().create_timer(0.32, false).timeout.connect(_tap.bind(d))


func _tap(d: float) -> void:
	if is_inside_tree():
		Sfx.play("clink", 0.05, lerpf(-12.0, -29.0, d / 380.0), 1.08)
