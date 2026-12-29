class_name Npc
extends StaticBody2D
## A townsperson you can talk to. Walk close and press Talk.

var npc_id := ""
var display_name := ""
var body_color := Color(0.8, 0.5, 0.5)
var hair_color := Color(0.4, 0.3, 0.2)
var highlight := false
var anim := 0.0
var has_news := false
var hide_body := false
## Which way they face in the sprite look (1 right, -1 left).
var _face := 1.0
## Names show when you're this close (each label costs two draw calls, and a
## busy town has a dozen people in view).
const NAME_RANGE := 260.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("interactable")
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	cs.shape = c
	add_child(cs)
	anim = randf() * TAU


func _process(delta: float) -> void:
	anim += delta
	queue_redraw()


func _player_near() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p == null or p.global_position.distance_to(global_position) < NAME_RANGE


func _draw() -> void:
	if hide_body:
		if highlight or _player_near():
			DrawUtil.label(self, Vector2(0.0, -96.0), display_name, 12, Color(1.0, 0.95, 0.75))
		if highlight:
			var p := "Tap TALK" if Game.use_touch and not Game.pad_active else "[%s] Look" % Game.glyph("interact")
			DrawUtil.label(self, Vector2(0.0, 30.0), p, 12, Color(1.0, 1.0, 1.0))
		return
	if FolkSprites.on() and FolkSprites.NPC_PIC.has(npc_id):
		_draw_sprite()
		return
	var bob := sin(anim * 2.0) * 1.0
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 13.0)
	DrawUtil.ellipse_outlined(self, Vector2(0.0, 2.0 + bob), 11.0, 11.0, body_color)
	var head := Vector2(0.0, -12.0 + bob)
	DrawUtil.circle_outlined(self, head, 9.5, Color(1.0, 0.86, 0.72))
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(head + Vector2(cos(a), sin(a)) * 10.3)
	pts.append(head + Vector2(5.0, -3.0))
	pts.append(head + Vector2(-5.0, -3.0))
	draw_colored_polygon(pts, hair_color)
	draw_arc(head, 10.3, PI, TAU, 16, DrawUtil.OUTLINE, 2.0, true)
	DrawUtil.ellipse(self, head + Vector2(-3.4, 1.0), 1.5, 2.3, DrawUtil.OUTLINE)
	DrawUtil.ellipse(self, head + Vector2(3.4, 1.0), 1.5, 2.3, DrawUtil.OUTLINE)
	if highlight or _player_near():
		DrawUtil.label(self, Vector2(0.0, -30.0), display_name, 12, Color(1.0, 0.95, 0.75))
	if has_news:
		var y := -48.0 + sin(anim * 4.0) * 2.0
		DrawUtil.label(self, Vector2(0.0, y), "!", 22, Color(1.0, 0.85, 0.3))
	if highlight:
		draw_arc(Vector2(0.0, 13.0), 20.0, 0.0, TAU, 32, Color(1.0, 0.95, 0.5, 0.8), 2.0, true)
		var prompt := "Tap TALK" if Game.use_touch and not Game.pad_active else "[%s] Talk" % Game.glyph("interact")
		DrawUtil.label(self, Vector2(0.0, 40.0), prompt, 12, Color(1.0, 1.0, 1.0))


## The sprite look: their picture from the sheet, breathing a little, turned
## towards you when you come close; name, news mark and prompt sit higher.
func _draw_sprite() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null and p.global_position.distance_to(global_position) < 120.0 and absf(p.global_position.x - global_position.x) > 4.0:
		_face = signf(p.global_position.x - global_position.x)
	DrawUtil.shadow(self, Vector2(0.0, 13.0), 13.0)
	var sheet := Player.companion_sheet(npc_id)
	if sheet != null:
		var fr := int(anim * 4.0) % Player.sprite_frames("idle")
		Player.draw_sheet_frame(self, sheet, "idle", fr, _face, 0.0, Color.WHITE, Vector2(0.0, 14.0))
	else:
		var breathe := 1.0 + sin(anim * 2.0) * 0.012
		FolkSprites.draw(self, str(FolkSprites.NPC_PIC[npc_id]), Vector2(0.0, 14.0), FolkSprites.SCALE * breathe, _face)
	if highlight or _player_near():
		DrawUtil.label(self, Vector2(0.0, -40.0), display_name, 12, Color(1.0, 0.95, 0.75))
	if has_news:
		var y := -58.0 + sin(anim * 4.0) * 2.0
		DrawUtil.label(self, Vector2(0.0, y), "!", 22, Color(1.0, 0.85, 0.3))
	if highlight:
		draw_arc(Vector2(0.0, 13.0), 20.0, 0.0, TAU, 32, Color(1.0, 0.95, 0.5, 0.8), 2.0, true)
		var prompt := "Tap TALK" if Game.use_touch and not Game.pad_active else "[%s] Talk" % Game.glyph("interact")
		DrawUtil.label(self, Vector2(0.0, 40.0), prompt, 12, Color(1.0, 1.0, 1.0))
