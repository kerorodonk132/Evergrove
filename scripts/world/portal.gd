class_name Portal
extends Node2D
## Step on it to travel to another map.

var target_map := ""
var target_spawn := ""
var label := ""
var anim := 0.0
var armed := false
var arm_time := 0.0
var _sealed_note := 0.0


## The tower's exit is sealed while the Ashen Banner is still standing: losing
## to them costs a lot, so walking out mid-fight isn't allowed.
func is_sealed() -> bool:
	return target_map == "town" and Game.current_map == "tower" and Game.boss_fight_active()


func _process(delta: float) -> void:
	anim += delta
	arm_time += delta
	var p := get_tree().get_first_node_in_group("player") as Entity
	if p != null and not p.is_dead:
		var d := p.global_position.distance_to(global_position)
		if not armed and (d > 60.0 or arm_time > 1.5):
			armed = true
		_sealed_note = maxf(0.0, _sealed_note - delta)
		if is_sealed():
			if d < 40.0 and _sealed_note <= 0.0:
				_sealed_note = 2.0
				Fx.text(global_position + Vector2(0.0, -56.0), "Sealed until the Ashen Banner falls!", Color(1.0, 0.55, 0.5), 14)
		elif armed and d < 30.0 and Game.main != null:
			armed = false
			Game.main.change_map(target_map, target_spawn)
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(anim * 3.0)
	DrawUtil.ellipse(self, Vector2.ZERO, 36.0, 18.0, Color(0.5, 0.8, 1.0, 0.25 + 0.15 * pulse))
	for i in 3:
		var t := fposmod(anim * 0.6 + float(i) / 3.0, 1.0)
		var pts := DrawUtil.ellipse_points(Vector2(0.0, -t * 30.0), 30.0 * (1.0 - t * 0.4), 15.0 * (1.0 - t * 0.4), 24)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.7, 0.9, 1.0, 0.8 * (1.0 - t)), 2.0, true)
	if is_sealed():
		# Chains across the portal.
		DrawUtil.ellipse(self, Vector2.ZERO, 38.0, 19.0, Color(0.6, 0.1, 0.12, 0.45))
		draw_line(Vector2(-30.0, -24.0), Vector2(30.0, 4.0), Color(0.75, 0.72, 0.7), 4.0, true)
		draw_line(Vector2(30.0, -24.0), Vector2(-30.0, 4.0), Color(0.75, 0.72, 0.7), 4.0, true)
		DrawUtil.label(self, Vector2(0.0, -44.0), "Sealed", 13, Color(1.0, 0.6, 0.55))
		return
	DrawUtil.label(self, Vector2(0.0, -44.0), label, 13, Color(0.8, 0.95, 1.0))
