class_name Villager
extends CharacterBody2D
## A townsperson who wanders about Tansybrook and says a line as you walk by.
## Not someone you talk to: no prompt, and you walk straight through them.

const LINES := [
	"Lovely day for it, isn't it?",
	"Mind the chickens!",
	"They say the tower goes on forever.",
	"Pim's prices went up again...",
	"Hana's soup is the best in Tansybrook.",
	"Gaspar's been hammering since dawn.",
	"My grandpa climbed to floor ten once. Or so he says.",
	"Careful out in the meadow.",
	"Have you seen my cat?",
	"Odo pinned up new bounties this morning.",
]
const KID_LINES := [
	"Bet I can catch a chicken!",
	"When I grow up I'll climb the tower!",
	"Tag! You're it!",
]
const TALK_RANGE := 75.0

var area := Rect2()
var body_color := Color(0.6, 0.5, 0.4)
var hair_color := Color(0.35, 0.25, 0.18)
var hat := ""
var kid := false
var walk_speed := 38.0
var anim := 0.0
var _goal := Vector2.ZERO
var _wait := 0.0
var _blocked := 0.0
var _say := ""
var _say_time := 0.0
var _say_cd := 0.0
var _face := 1.0


## The speech bubble's parchment (rounded, brown edge).
static var _bubble: StyleBoxFlat = null


static func _make_bubble() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	return sb

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	cs.shape = c
	add_child(cs)
	anim = randf() * TAU
	_say_cd = randf_range(0.0, 4.0)
	_wait = randf_range(0.0, 2.0)
	_goal = _pick_goal()


func _pick_goal() -> Vector2:
	return Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))


func _physics_process(delta: float) -> void:
	anim += delta
	_say_cd -= delta
	_say_time -= delta
	velocity = Vector2.ZERO
	if _wait > 0.0:
		_wait -= delta
	else:
		var to := _goal - global_position
		if to.length() < 6.0:
			_wait = randf_range(1.0, 4.0) if not kid else randf_range(0.2, 1.2)
			_goal = _pick_goal()
		else:
			velocity = to.normalized() * walk_speed
			_face = signf(to.x) if absf(to.x) > 1.0 else _face
	move_and_slide()
	if velocity.length() > 0.0 and get_real_velocity().length() < walk_speed * 0.3:
		_blocked += delta
		if _blocked > 0.6:
			# Walked into a house or a stall: go somewhere else.
			_blocked = 0.0
			_goal = _pick_goal()
	else:
		_blocked = 0.0
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null and _say_cd <= 0.0 and p.global_position.distance_to(global_position) < TALK_RANGE:
		var pool: Array = KID_LINES if kid else LINES
		_say = Lang.t(str(pool[randi() % pool.size()]))
		_say_time = 3.0
		_say_cd = randf_range(12.0, 20.0)
		_face = signf(p.global_position.x - global_position.x) if absf(p.global_position.x - global_position.x) > 1.0 else _face
	if Fx.near_view(global_position, 80.0):
		queue_redraw()


func _draw() -> void:
	var pic := _sprite_pic()
	if pic != "" and FolkSprites.on():
		_draw_sprite(pic)
	else:
		_draw_body()
	_draw_bubble()


## Their picture in the sprite look, from what they wear.
func _sprite_pic() -> String:
	if kid:
		return "kid"
	match hat:
		"straw":
			return "farmer"
		"kerchief":
			return "girl"
		"cap":
			return "capman"
	return "oldman"


## The sprite look: a bob and a little sway as they walk, a breath when still.
func _draw_sprite(pic: String) -> void:
	var k := 0.78 if kid else 1.0
	var moving := velocity.length() > 1.0
	var hop := absf(sin(anim * 9.0)) * 2.0 if moving else 0.0
	var sway := sin(anim * 9.0) * 0.07 if moving else 0.0
	DrawUtil.shadow(self, Vector2(0.0, 12.0 * k), 11.0 * k)
	var sc := FolkSprites.SCALE * (0.85 if kid else 1.0) * (1.0 if moving else 1.0 + sin(anim * 2.0) * 0.012)
	FolkSprites.draw(self, pic, Vector2(0.0, 13.0 * k - hop), sc, _face, sway)


func _draw_body() -> void:
	# Drawn without a transform and with like shapes together: a transform
	# change or a switch between lines and fills each costs a draw call.
	var k := 0.78 if kid else 1.0
	var f := _face
	var moving := velocity.length() > 1.0
	var bob := absf(sin(anim * 9.0)) * -2.5 * k if moving else sin(anim * 2.0) * 0.8
	var o := DrawUtil.OUTLINE
	DrawUtil.shadow(self, Vector2(0.0, 12.0 * k), 11.0 * k)
	var step := sin(anim * 9.0) * 3.0 * k if moving else 0.0
	draw_circle(Vector2(-4.0 * k + step, 11.0 * k), 2.6 * k, o)
	draw_circle(Vector2(4.0 * k - step, 11.0 * k), 2.6 * k, o)
	var body_c := Vector2(0.0, (2.0 + bob) * k)
	var head := Vector2(0.0, (-12.0 + bob) * k)
	var hr := 9.0 * k
	var body_pts := DrawUtil.ellipse_points(body_c, 10.0 * k, 10.0 * k, 20)
	draw_colored_polygon(body_pts, body_color)
	body_pts.append(body_pts[0])
	draw_polyline(body_pts, o, 2.0, true)
	draw_circle(head, hr, Color(1.0, 0.86, 0.72))
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(head + Vector2(cos(a), sin(a)) * (hr + 0.8))
	pts.append(head + Vector2(5.0, -3.0) * k)
	pts.append(head + Vector2(-5.0, -3.0) * k)
	draw_colored_polygon(pts, hair_color)
	DrawUtil.ellipse(self, head + Vector2(1.0 * f, 1.0) * k, 1.4 * k, 2.1 * k, o)
	DrawUtil.ellipse(self, head + Vector2(6.0 * f, 1.0) * k, 1.4 * k, 2.1 * k, o)
	draw_arc(head, hr + 0.8, 0.0, TAU, 24, o, 2.0, true)
	match hat:
		"straw":
			DrawUtil.ellipse_outlined(self, head + Vector2(0.0, -7.0) * k, 15.0 * k, 4.0 * k, Color(0.95, 0.85, 0.5))
			DrawUtil.ellipse_outlined(self, head + Vector2(0.0, -11.0) * k, 7.0 * k, 5.0 * k, Color(0.95, 0.85, 0.5))
		"kerchief":
			DrawUtil.ellipse_outlined(self, head + Vector2(0.0, -6.0) * k, 10.5 * k, 5.5 * k, Color(0.85, 0.35, 0.4))
		"cap":
			DrawUtil.ellipse_outlined(self, head + Vector2(-1.0 * f, -8.0) * k, 9.0 * k, 4.5 * k, Color(0.3, 0.45, 0.7))
			DrawUtil.ellipse(self, head + Vector2(8.0 * f, -6.0) * k, 6.0 * k, 2.0 * k, Color(0.3, 0.45, 0.7))


func _draw_bubble() -> void:
	var k := 0.78 if kid else 1.0
	if _say_time > 0.0:
		# A little speech bubble.
		var a2 := clampf(_say_time / 0.4, 0.0, 1.0)
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var top := -60.0 * k
		var rect := Rect2(-w * 0.5 - 8.0, top, w + 16.0, 22.0)
		# A rounded parchment bubble, like the talk windows.
		var edge := Color(0.55, 0.38, 0.2, a2)
		var paper := Color(Ui.PAGE.r, Ui.PAGE.g, Ui.PAGE.b, 0.96 * a2)
		if _bubble == null:
			_bubble = _make_bubble()
		_bubble.bg_color = paper
		_bubble.border_color = edge
		draw_style_box(_bubble, rect)
		draw_colored_polygon(PackedVector2Array([Vector2(-5.0, top + 20.5), Vector2(5.0, top + 20.5), Vector2(0.0, top + 28.0)]), paper)
		draw_line(Vector2(-5.0, top + 21.0), Vector2(0.0, top + 28.0), edge, 1.5, true)
		draw_line(Vector2(5.0, top + 21.0), Vector2(0.0, top + 28.0), edge, 1.5, true)
		draw_string(font, Vector2(-w * 0.5, top + 15.5), _say, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, a2), 3, 0, 0, DrawUtil.text_oversampling(self))
