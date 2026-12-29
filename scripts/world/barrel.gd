class_name Barrel
extends Entity
## An explosive barrel (a tower hazard, see TowerHazards). Hit it and it
## lights: a ring shows the blast while the fuse burns, then it blows up,
## hurting everyone inside by a share of their HP (you too) and lighting the
## barrels around it. Lure monsters next to one, hit it, step away.
## It's solid (cover, too) and only your attacks light it: monsters' don't.

const BLAST := 105.0
const FUSE := 1.1
const SHARE_YOU := 0.22
const SHARE_MONSTER := 0.45

var fuse := -1.0
var _ring: Telegraph


func setup_barrel(pos: Vector2) -> void:
	position = pos
	display_name = "Barrel"
	max_hp = 1.0
	hp = 1.0
	race = "formless"
	setup_body(17.0, 1, 0)
	add_to_group("breakables")


## Any hit lights it (see Fx.player_targets); returns no damage.
func receive_hit(_raw: float, _attack_element: String, _crit_chance: float, _knock: Vector2, _crit_mult: float = 1.4) -> float:
	light(FUSE)
	return 0.0


func light(seconds: float) -> void:
	if is_dead:
		return
	if fuse >= 0.0:
		fuse = minf(fuse, seconds)
		return
	fuse = seconds
	Sfx.play("pop", 0.05, -2.0, 1.4)
	_ring = Fx.telegraph_circle(global_position, BLAST, seconds, 0.0, "fire", "player_side", self)
	if _ring != null:
		_ring.deals_damage = false
		_ring.color = Color(1.0, 0.55, 0.15)
		_ring.label = "!"


func _physics_process(delta: float) -> void:
	tick_common(delta)
	if fuse >= 0.0 and not is_dead:
		fuse -= delta
		if fuse <= 0.0:
			_explode()
			return
	queue_redraw()


func _explode() -> void:
	is_dead = true
	for n in Hazard.everyone(get_tree()):
		var e := n as Entity
		if e == null or e == self:
			continue
		var off := e.global_position - global_position
		if off.length() <= BLAST + e.radius * 0.5:
			Hazard.hurt(e, SHARE_YOU, SHARE_MONSTER, Color(1.0, 0.6, 0.25), off.normalized() * 360.0)
	for n in get_tree().get_nodes_in_group("breakables"):
		var b := n as Barrel
		if b != null and b != self and b.global_position.distance_to(global_position) < BLAST + 20.0:
			b.light(0.25)
	Fx.burst(global_position, Color(1.0, 0.55, 0.15), BLAST, 0.4)
	Fx.burst(global_position, Color(1.0, 0.9, 0.5), BLAST * 0.5, 0.25)
	Fx.shake(5.0)
	Sfx.play("crit", 0.05, 0.0, 0.5)
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	queue_free()


func _draw() -> void:
	var lit := fuse >= 0.0
	var blink := lit and fmod(fuse, 0.2) < 0.1
	if lit:
		# How far the blast will reach.
		draw_circle(Vector2.ZERO, BLAST, Hazard.warn_color(Color(1.0, 0.35, 0.2, 0.12)))
		Hazard.hatch_circle(self, Vector2.ZERO, BLAST)
		draw_arc(Vector2.ZERO, BLAST, 0.0, TAU, 40, Hazard.warn_color(Color(1.0, 0.4, 0.25, 0.75 if blink else 0.45)), 3.0, true)
	DrawUtil.shadow(self, Vector2(0.0, 12.0), 15.0)
	# The red barrel with the warning mark; it flashes pale while the fuse burns.
	PropSprites.draw(self, "barrel_explosive_flash" if blink else "barrel_explosive", Vector2(0.0, 13.0))
	if lit:
		var sp2 := Vector2(5.0, -36.0)
		draw_line(Vector2(2.0, -31.0), sp2, Color(0.25, 0.2, 0.15), 2.0)
		draw_circle(sp2, 4.0 + 2.0 * sin(float(Time.get_ticks_msec()) * 0.05), Color(1.0, 0.75, 0.2))
		draw_circle(sp2, 2.0, Color(1.0, 1.0, 0.8))
