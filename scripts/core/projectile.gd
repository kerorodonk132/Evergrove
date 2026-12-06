class_name Projectile
extends Node2D
## A simple flying shot. Dodge-rolling through it avoids the hit.

var vel := Vector2.ZERO
var radius := 7.0
var damage := 10.0
var element := "neutral"
var target_group := "player_side"
var life := 2.2
var color := Color(0.45, 0.8, 0.35)
var spin := 0.0
var crit_chance := 0.0
var crit_mult := 1.4
var race_bonus := {}
var knock := 160.0
## "thorn" (monster shot), "orb" (magic) or "arrow"
var style := "thorn"


func _ready() -> void:
	z_index = 20


func _physics_process(delta: float) -> void:
	position += vel * delta
	life -= delta
	spin += delta * 12.0
	if life <= 0.0:
		queue_free()
		return
	for n in get_tree().get_nodes_in_group(target_group):
		var e := n as Entity
		if e == null or e.is_dead or e.invuln > 0.0:
			continue
		if e.global_position.distance_to(global_position) < radius + e.radius:
			var dmg := damage
			dmg *= 1.0 + float(race_bonus.get(e.race, 0.0))
			e.receive_hit(dmg, element, crit_chance, vel.normalized() * knock, crit_mult)
			Fx.burst(global_position, color, 16.0, 0.2)
			queue_free()
			return
	queue_redraw()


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
