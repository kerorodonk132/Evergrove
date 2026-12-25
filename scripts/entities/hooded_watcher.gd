class_name HoodedWatcher
extends Node2D
## The hooded figure's first, wordless appearance: right after King Mochi
## falls he stands at the edge of the grove, watches you, says one line and
## vanishes in smoke. He doesn't fight, can't be hit and has no body; it's a
## glimpse of what waits in the tower (see HoodedFigure, Story).

const LINE := "So that's how you fight."
const FADE_IN := 0.6
const STAY := 3.2

## What he says as he appears ("" for nothing), and how long he stays.
## The story scenes (Main._hooded_scene, the opening) keep him until vanish().
var line := LINE
var stay := STAY
## If above 0: he fades away once you come this close (the sightings).
var vanish_near := 0.0
var age := 0.0
var _spoke := false
var _gone := false


func _ready() -> void:
	z_index = 2
	modulate.a = 0.0
	add_to_group("hooded_watcher")


func _process(delta: float) -> void:
	age += delta
	modulate.a = clampf(age / FADE_IN, 0.0, 1.0)
	if not _spoke and line != "" and age >= FADE_IN + 0.3:
		_spoke = true
		Fx.text(global_position + Vector2(0.0, -56.0), line, Color(0.78, 0.82, 1.0), 15)
	if age >= stay:
		vanish()
		return
	if vanish_near > 0.0 and Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		if global_position.distance_to(Game.main.player.global_position) < vanish_near:
			vanish()
			return
	queue_redraw()


## Gone in a puff of smoke.
func vanish() -> void:
	if _gone:
		return
	_gone = true
	Fx.burst(global_position, Color(0.3, 0.26, 0.4), 60.0, 0.6)
	Fx.burst(global_position, Color(0.72, 0.86, 1.0), 26.0, 0.4)
	queue_free()


## Which way he looks: at you.
func _face() -> Vector2:
	if Game.main != null and Game.main.player != null and is_instance_valid(Game.main.player):
		var to: Vector2 = Game.main.player.global_position - global_position
		if to.length() > 1.0:
			return to.normalized()
	return Vector2.LEFT


func _draw() -> void:
	var face := _face()
	var c := HoodedFigure.CLOAK
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 13.0)
	DrawUtil.ellipse_outlined(self, Vector2(-5.0, 11.0), 4.0, 3.0, Rival.BOOTS, DrawUtil.OUTLINE, 1.5)
	DrawUtil.ellipse_outlined(self, Vector2(5.0, 11.0), 4.0, 3.0, Rival.BOOTS, DrawUtil.OUTLINE, 1.5)
	# The cloak stirs a little in the wind.
	var sway := sin(age * 2.0) * 1.5
	var cloak := PackedVector2Array([
		Vector2(-9.0, -8.0), Vector2(9.0, -8.0), Vector2(13.0 + sway, 12.0),
		Vector2(7.0, 9.5), Vector2(2.0, 13.0), Vector2(-3.0, 9.5), Vector2(-8.0, 13.0), Vector2(-13.0 + sway, 12.0),
	])
	draw_colored_polygon(cloak, c)
	var edge := cloak.duplicate()
	edge.append(cloak[0])
	draw_polyline(edge, DrawUtil.OUTLINE, 2.0, true)
	var head := Vector2(0.0, -13.0)
	var hood := PackedVector2Array()
	for i in 17:
		var a := PI * 0.85 + PI * 1.3 * float(i) / 16.0
		var peak := 3.5 * pow(maxf(0.0, -sin(a)), 8.0)
		hood.append(head + Vector2(cos(a) * 11.5, sin(a) * 12.5 - peak))
	draw_colored_polygon(hood, c.lightened(0.06))
	var hood_edge := hood.duplicate()
	hood_edge.append(hood[0])
	draw_polyline(hood_edge, DrawUtil.OUTLINE, 2.0, true)
	DrawUtil.ellipse(self, head + Vector2(face.x * 1.5, 2.0), 7.0, 6.5, Color(0.04, 0.04, 0.06))
	var glow := 0.75 + 0.25 * sin(age * 4.0)
	var eye := Color(HoodedFigure.EYES.r, HoodedFigure.EYES.g, HoodedFigure.EYES.b, glow)
	var ex := face.x * 2.2
	DrawUtil.ellipse(self, head + Vector2(-2.6 + ex, 2.0), 1.3, 1.0, eye)
	DrawUtil.ellipse(self, head + Vector2(2.6 + ex, 2.0), 1.3, 1.0, eye)
