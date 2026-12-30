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
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 14.0)
	var sh := HoodedFigure.sheet()
	if sh == null:
		return
	# Standing still, cloak stirring, turned towards you.
	var side := 1.0 if _face().x >= 0.0 else -1.0
	var row: Array = Rival.BANNER_ROWS["idle"]
	var frame := int(age * 4.0) % int(row[1])
	var region := Rect2(Vector2(float(frame), float(row[0])) * Rival.BANNER_CELL, Rival.BANNER_CELL)
	draw_set_transform(Vector2(0.0, 14.0), 0.0, Vector2(Rival.BANNER_SCALE * side, Rival.BANNER_SCALE))
	draw_texture_rect_region(sh, Rect2(-Rival.BANNER_ANCHOR, Rival.BANNER_CELL), region)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var glow := 0.5 + 0.5 * sin(age * 4.0)
	draw_circle(Vector2(4.0 * side, -14.0), 6.0, Color(HoodedFigure.EYES.r, HoodedFigure.EYES.g, HoodedFigure.EYES.b, 0.07 + 0.08 * glow))
