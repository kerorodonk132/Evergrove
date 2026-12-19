class_name Projectile
extends Node2D
## A simple flying shot. Dodge-rolling through it avoids the hit.

var vel := Vector2.ZERO
var radius := 7.0
var damage := 10.0
var element := "neutral"
var target_group := "player_side"
## Fired by you (the hooded figure's journal notes your hits, and he can
## sidestep your shots).
var from_player := false
var life := 2.2
var color := Color(0.45, 0.8, 0.35)
var spin := 0.0
var crit_chance := 0.0
var crit_mult := 1.4
var race_bonus := {}
var knock := 160.0
## "thorn" (monster shot), "orb" (magic) or "arrow"
var style := "thorn"
## Pierce (Double Shot remodel): keeps flying through everything in a line.
var pierce := false
var _pierced := {}
## Chain Fire: jumps to this many more enemies after a hit.
var chain_left := 0
var _chained: Array = []
## Pin Shot: roots what it hits for this many seconds.
var root_secs := 0.0
## Hits these races harder on top of race_bonus (Exorcism).
var race_mult := {}
## Stuns what it hits for this many seconds.
var stun_secs := 0.0
## Stopped by rocks, trees and walls (Wren's bolts: you can hide behind cover).
var blocked_by_walls := false


func _ready() -> void:
	if from_player:
		add_to_group("player_shots")
	z_index = 20


func _physics_process(delta: float) -> void:
	var from := global_position
	position += vel * delta
	if blocked_by_walls:
		var q := PhysicsRayQueryParameters2D.create(from, global_position, 1)
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			Fx.burst(global_position, color, 18.0, 0.25)
			queue_free()
			return
	life -= delta
	spin += delta * 12.0
	if life <= 0.0:
		queue_free()
		return
	for n in Fx.victims(get_tree(), target_group, null):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		if e.invuln > 0.0:
			if e is Player and e.global_position.distance_to(global_position) < radius + e.radius:
				(e as Player).dodged()
			continue
		if pierce and _pierced.has(e.get_instance_id()):
			continue
		if _chained.has(e):
			continue
		if e.global_position.distance_to(global_position) < radius + e.radius:
			var dmg := damage
			dmg *= 1.0 + float(race_bonus.get(e.race, 0.0))
			dmg *= float(race_mult.get(e.race, 1.0))
			if from_player:
				Journal.note_hit(element)
			e.receive_hit(dmg, element, crit_chance, vel.normalized() * knock, crit_mult)
			if root_secs > 0.0:
				e.apply_slow(root_secs, 0.0)
			if stun_secs > 0.0:
				e.apply_stun(stun_secs)
			Fx.burst(global_position, color, 16.0, 0.2)
			if pierce:
				_pierced[e.get_instance_id()] = true
				continue
			if chain_left > 0:
				_chain_from(e)
			queue_free()
			return
	queue_redraw()


func _chain_from(hit: Entity) -> void:
	var done: Array = _chained.duplicate()
	done.append(hit)
	var best: Entity = null
	var best_d := 240.0
	for n in get_tree().get_nodes_in_group(target_group):
		var e := n as Entity
		if e == null or e.is_dead or done.has(e):
			continue
		var d := e.global_position.distance_to(hit.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	var p := Projectile.new()
	p.position = hit.global_position
	p.vel = (best.global_position - hit.global_position).normalized() * vel.length()
	p.life = 0.8
	p.radius = radius
	p.damage = damage
	p.element = element
	p.target_group = target_group
	p.from_player = from_player
	p.color = color
	p.style = style
	p.crit_chance = crit_chance
	p.crit_mult = crit_mult
	p.race_bonus = race_bonus
	p.knock = knock
	p.chain_left = chain_left - 1
	p._chained = done
	Fx.add_entity(p)


func _draw() -> void:
	DrawUtil.shadow(self, Vector2(0.0, 10.0), radius * 0.9)
	if style == "arrow":
		var d := vel.normalized()
		draw_line(-d * 14.0, d * 6.0, Color(0.55, 0.38, 0.22), 3.0, true)
		var head := PackedVector2Array([d * 11.0, d * 4.0 + d.orthogonal() * 4.0, d * 4.0 - d.orthogonal() * 4.0])
		draw_colored_polygon(head, Color(0.85, 0.88, 0.95))
		draw_line(-d * 14.0, -d * 10.0 + d.orthogonal() * 4.0, color, 2.0, true)
		draw_line(-d * 14.0, -d * 10.0 - d.orthogonal() * 4.0, color, 2.0, true)
		return
	if style == "orb":
		draw_circle(Vector2.ZERO, radius * 1.8, Color(color.r, color.g, color.b, 0.25))
		draw_circle(Vector2.ZERO, radius, color)
		draw_circle(Vector2(-radius * 0.3, -radius * 0.3), radius * 0.4, Color(1.0, 1.0, 1.0, 0.8))
		draw_line(Vector2.ZERO, -vel.normalized() * radius * 3.0, Color(color.r, color.g, color.b, 0.5), radius, true)
		return
	var pts := PackedVector2Array()
	for i in 6:
		var a := spin + TAU * float(i) / 6.0
		var r := radius if i % 2 == 0 else radius * 0.55
		pts.append(Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, DrawUtil.OUTLINE, 1.5, true)
