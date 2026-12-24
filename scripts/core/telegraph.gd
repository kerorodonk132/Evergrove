class_name Telegraph
extends Node2D
## A warning shape on the ground. It fills up, then hits everything inside it.
## Dodge rolling makes you immune for a moment, so a well-timed roll avoids it.

var shape := "circle"
var radius := 40.0
var dir := Vector2.RIGHT
var length := 200.0
var width := 24.0
var duration := 0.6
var elapsed := 0.0
var damage := 10.0
var element := "neutral"
var target_group := "player_side"
var knock := 220.0
var source = null
var cancel_with_source := true
var deals_damage := true
var poison_ticks := 0
## Freezes whatever it hits (rival Mage's Frost).
var stun_secs := 0.0
## Shown in the middle while it fills (e.g. "Meteor").
var label := ""
var color := Color(1.0, 0.25, 0.2)


func _ready() -> void:
	z_index = -5


func _process(delta: float) -> void:
	if cancel_with_source and source != null:
		if not is_instance_valid(source):
			queue_free()
			return
		var e := source as Entity
		if e != null and e.is_dead:
			queue_free()
			return
	elapsed += delta
	if elapsed >= duration:
		if deals_damage:
			_apply()
		queue_free()
		return
	queue_redraw()


func contains(point: Vector2, extra: float) -> bool:
	var local := point - global_position
	if shape == "circle":
		return local.length() <= radius + extra
	var t := local.dot(dir)
	if t < -extra or t > length + extra:
		return false
	var perp := (local - dir * t).length()
	return perp <= width * 0.5 + extra


func _apply() -> void:
	var yours := target_group == "enemies" and (source == null or source is Player)
	for n in Fx.victims(get_tree(), target_group, source):
		var e := n as Entity
		if e == null or e.is_dead or e == source:
			continue
		if e.invuln > 0.0:
			# Rolled through it: maybe a perfect dodge.
			if e is Player and contains(e.global_position, e.radius * 0.6):
				(e as Player).dodged()
			continue
		if contains(e.global_position, e.radius * 0.6):
			var push := e.global_position - global_position
			if shape == "line":
				push = dir
			if yours:
				Journal.note_hit(element)
			Fx.hitter = source
			e.receive_hit(damage, element, 0.0, push.normalized() * knock)
			Fx.hitter = null
			if poison_ticks > 0:
				e.apply_poison(damage * 0.25, poison_ticks)
			if stun_secs > 0.0:
				e.apply_stun(stun_secs)
	if shape == "circle":
		Fx.burst(global_position, color.lightened(0.3), radius, 0.3)


func _draw() -> void:
	var p := clampf(elapsed / duration, 0.0, 1.0)
	# Colour-blind-safe warnings: amber with stripes, whatever the attack.
	var col := Hazard.warn_color(color)
	var base := Color(col.r, col.g, col.b, 0.16)
	var fill := Color(col.r, col.g, col.b, 0.22 + 0.25 * p)
	var edge := Color(col.r, col.g, col.b, 0.75)
	if shape == "circle":
		draw_circle(Vector2.ZERO, radius, base)
		draw_circle(Vector2.ZERO, radius * p, fill)
		Hazard.hatch_circle(self, Vector2.ZERO, radius)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, edge, 3.0 if Settings.cb_warnings else 2.0, true)
		if label != "":
			DrawUtil.label(self, Vector2(0.0, 6.0), label, 14, Color(1.0, 1.0, 1.0, 0.85))
	else:
		draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
		var band := Rect2(0.0, -width * 0.5, length, width)
		draw_rect(band, base)
		draw_rect(Rect2(0.0, -width * 0.5, length * p, width), fill)
		Hazard.hatch_rect(self, band)
		draw_rect(band, edge, false, 3.0 if Settings.cb_warnings else 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
