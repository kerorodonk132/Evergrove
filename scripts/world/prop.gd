class_name Prop
extends StaticBody2D
## Solid scenery: trees, rocks, houses, the fountain, the shop stall, the anvil, the statue,
## and the tower biomes' pieces (mushrooms, crystals, pillars, coral, cogs...).
## The node's position is the object's base, so y-sorting puts you behind or in front of it.

var kind := "tree"
var size := 1.0
var seed_value := 0.0
## In the tower every piece is at least as tall as the hero, so it's easy to
## see in a fight. Each piece's height at size 1, as drawn here.
const HERO_H := 42.0
const CODE_H := {
	"mushroom": 48.0, "lavarock": 21.0, "ice": 38.0, "sandstone": 34.0, "thornbush": 37.0, "crystal": 44.0,
	"bones": 24.0, "pillar": 76.0, "cog": 40.0, "shelf": 54.0, "cloud": 29.0, "coral": 30.0, "banner": 84.0,
	"rock": 30.0,
}
## In town, these sprite pictures are drawn smaller (their old size).
const TOWN_SMALL := ["barrel", "crates", "sign", "rock"]
var base_size := 1.0
var in_tower := false


func _ready() -> void:
	base_size = size
	var gm: Node = get_parent().get_parent() if get_parent() != null else null
	in_tower = gm is GameMap and (gm as GameMap).is_tower
	if in_tower and CODE_H.has(kind):
		size *= maxf(1.0, HERO_H / float(CODE_H[kind]))
	collision_layer = 1
	collision_mask = 0
	seed_value = fposmod(position.x * 0.37 + position.y * 0.11, 1.0)
	var cs := CollisionShape2D.new()
	match kind:
		"tree", "pine", "deadtree":
			var c := CircleShape2D.new()
			c.radius = 12.0 * size
			cs.shape = c
		"rock":
			var c2 := CircleShape2D.new()
			c2.radius = 15.0 * size
			cs.shape = c2
		"house":
			var r := RectangleShape2D.new()
			r.size = Vector2(190.0, 70.0) * size
			cs.shape = r
			cs.position = Vector2(0.0, -35.0 * size)
		"fountain":
			var c3 := CircleShape2D.new()
			c3.radius = 56.0 * size
			cs.shape = c3
			cs.position = Vector2(0.0, -10.0)
		"mushroom", "lavarock", "ice", "thornbush", "crystal", "bones", "pillar", "cog", "cloud", "coral", "banner":
			var cb := CircleShape2D.new()
			cb.radius = float({"mushroom": 14.0, "lavarock": 15.0, "ice": 13.0, "thornbush": 15.0, "crystal": 12.0,
				"bones": 13.0, "pillar": 15.0, "cog": 16.0, "cloud": 18.0, "coral": 13.0, "banner": 8.0}[kind]) * size
			cs.shape = cb
		"sandstone", "shelf":
			var rb := RectangleShape2D.new()
			rb.size = (Vector2(40.0, 26.0) if kind == "sandstone" else Vector2(58.0, 18.0)) * size
			cs.shape = rb
			cs.position = Vector2(0.0, -8.0 * size)
		"guildhall", "kitchen", "forge", "board", "rack", "crates":
			# The town's work places (see _draw_town_piece).
			var rt := RectangleShape2D.new()
			var sz: Vector2 = {"guildhall": Vector2(230.0, 70.0), "kitchen": Vector2(170.0, 50.0), "forge": Vector2(110.0, 50.0),
				"board": Vector2(90.0, 16.0), "rack": Vector2(50.0, 14.0), "crates": Vector2(34.0, 22.0)}[kind]
			rt.size = sz * size
			cs.shape = rt
			cs.position = Vector2(0.0, -sz.y * 0.5 * size)
		"dummy", "barrel":
			var cd := CircleShape2D.new()
			cd.radius = (10.0 if kind == "dummy" else 11.0) * size
			cs.shape = cd
		"stall", "fruitstall", "anvil", "statue", "sign":
			var r2 := RectangleShape2D.new()
			r2.size = Vector2(60.0, 26.0) * size
			if kind == "sign":
				r2.size = Vector2(26.0, 14.0)
			cs.shape = r2
			cs.position = Vector2(0.0, -10.0)
		_:
			var c4 := CircleShape2D.new()
			c4.radius = 12.0
			cs.shape = c4
	add_child(cs)
	set_process(kind in ["fountain", "anvil", "lavarock", "banner", "crystal", "cog", "house", "guildhall", "kitchen", "forge", "board", "dummy"])


func _process(_delta: float) -> void:
	# Animated pieces only redraw while they're on screen.
	if Fx.near_view(global_position, 120.0):
		queue_redraw()


func _draw() -> void:
	if PropSprites.on() and PropSprites.FOR_KIND.has(kind):
		# The sprite look: a picture instead of shapes, mirrored on some.
		var pic := str(PropSprites.FOR_KIND[kind])
		var tick := float(Time.get_ticks_msec()) * 0.001
		var mult := base_size
		if in_tower:
			mult *= maxf(1.0, HERO_H / PropSprites.height(pic))
		elif kind in TOWN_SMALL:
			mult *= 0.65
		# Two-frame motion: the cog ticks round, the banner flaps.
		if kind == "cog" and int(tick * 6.0 + seed_value * 6.0) % 2 == 1:
			pic = "cog_b"
		elif kind == "banner" and int(tick * 3.0 + seed_value * 6.0) % 2 == 1:
			pic = "banner_b"
		var w := 30.0 if kind in ["tree", "pine", "deadtree"] else 16.0
		if kind != "cloud":
			DrawUtil.shadow(self, Vector2(0.0, 2.0), w * mult)
		PropSprites.draw(self, pic, Vector2(0.0, 4.0), mult, seed_value > 0.5)
		if kind == "lavarock":
			# The cracks breathe with heat.
			var heat := 0.5 + 0.5 * sin(tick * 2.0 + seed_value * 6.0)
			draw_circle(Vector2(0.0, -11.0 * mult), 22.0 * mult, Color(1.0, 0.4, 0.1, 0.06 + 0.08 * heat))
		return
	if PropSprites.on() and _draw_town_sprite():
		return
	var o := DrawUtil.OUTLINE
	match kind:
		"tree":
			var s := size
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 30.0 * s)
			draw_rect(Rect2(-6.0 * s, -26.0 * s, 12.0 * s, 28.0 * s), Color(0.5, 0.33, 0.2))
			draw_rect(Rect2(-6.0 * s, -26.0 * s, 12.0 * s, 28.0 * s), o, false, 2.0)
			var g := Color(0.3, 0.6, 0.3).lerp(Color(0.38, 0.66, 0.28), seed_value)
			DrawUtil.circle_outlined(self, Vector2(-14.0, -44.0) * s, 20.0 * s, g.darkened(0.1))
			DrawUtil.circle_outlined(self, Vector2(14.0, -46.0) * s, 20.0 * s, g.darkened(0.05))
			DrawUtil.circle_outlined(self, Vector2(0.0, -62.0) * s, 24.0 * s, g)
			draw_circle(Vector2(-7.0, -70.0) * s, 7.0 * s, g.lightened(0.15))
		"pine":
			var s2 := size
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 24.0 * s2)
			draw_rect(Rect2(-5.0 * s2, -14.0 * s2, 10.0 * s2, 16.0 * s2), Color(0.45, 0.3, 0.2))
			var pg := Color(0.22, 0.48, 0.32)
			for i in 3:
				var w := (34.0 - float(i) * 8.0) * s2
				var yb := (-12.0 - float(i) * 20.0) * s2
				var tri := PackedVector2Array([Vector2(-w, yb), Vector2(0.0, yb - 34.0 * s2), Vector2(w, yb)])
				draw_colored_polygon(tri, pg.lightened(float(i) * 0.06))
				tri.append(tri[0])
				draw_polyline(tri, o, 2.0, true)
		"deadtree":
			var s3 := size
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 26.0 * s3)
			var bark := Color(0.32, 0.26, 0.3).lerp(Color(0.4, 0.32, 0.34), seed_value)
			var trunk := PackedVector2Array([Vector2(-9.0, 2.0) * s3, Vector2(-5.0, -70.0) * s3, Vector2(5.0, -70.0) * s3, Vector2(9.0, 2.0) * s3])
			draw_colored_polygon(trunk, bark)
			trunk.append(trunk[0])
			draw_polyline(trunk, o, 2.0, true)
			draw_line(Vector2(0.0, -40.0) * s3, Vector2(-26.0, -66.0) * s3, o, 6.0 * s3)
			draw_line(Vector2(0.0, -40.0) * s3, Vector2(-26.0, -66.0) * s3, bark, 3.5 * s3)
			draw_line(Vector2(0.0, -55.0) * s3, Vector2(24.0, -82.0) * s3, o, 6.0 * s3)
			draw_line(Vector2(0.0, -55.0) * s3, Vector2(24.0, -82.0) * s3, bark, 3.5 * s3)
			draw_line(Vector2(-1.0, -68.0) * s3, Vector2(-8.0, -92.0) * s3, o, 5.0 * s3)
			draw_line(Vector2(-1.0, -68.0) * s3, Vector2(-8.0, -92.0) * s3, bark, 3.0 * s3)
			draw_circle(Vector2(-1.5, -30.0) * s3, 3.0 * s3, Color(0.1, 0.08, 0.12))
			draw_circle(Vector2(18.0, -6.0) * s3, 5.0 * s3, Color(0.55, 0.85, 1.0, 0.85))
			draw_circle(Vector2(18.0, -6.0) * s3, 9.0 * s3, Color(0.55, 0.85, 1.0, 0.18))
		"rock":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 20.0 * size)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -8.0 * size), 18.0 * size, 13.0 * size, Color(0.6, 0.6, 0.64))
			DrawUtil.ellipse(self, Vector2(-5.0, -14.0) * size, 6.0 * size, 3.5 * size, Color(0.75, 0.75, 0.8))
		"house":
			_draw_house()
		"fountain":
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -10.0), 62.0, 40.0, Color(0.72, 0.72, 0.76))
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -14.0), 50.0, 31.0, Color(0.45, 0.72, 0.95))
			var t := float(Time.get_ticks_msec()) * 0.001
			for i in 3:
				var rr := fposmod(t * 18.0 + float(i) * 16.0, 48.0)
				draw_arc(Vector2(0.0, -14.0), rr, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.35 * (1.0 - rr / 48.0)), 1.5, true)
			draw_rect(Rect2(-7.0, -60.0, 14.0, 46.0), Color(0.7, 0.7, 0.75))
			draw_rect(Rect2(-7.0, -60.0, 14.0, 46.0), o, false, 2.0)
			DrawUtil.circle_outlined(self, Vector2(0.0, -64.0), 11.0, Color(0.55, 0.85, 1.0))
			# Water arcing out of the top into the basin.
			for i in 8:
				var a := TAU * float(i) / 8.0
				var reach := Vector2(cos(a) * 34.0, sin(a) * 20.0)
				for k in 4:
					var u := fposmod(t * 1.4 + float(k) * 0.25 + float(i) * 0.07, 1.0)
					var pos := Vector2(0.0, -68.0) + reach * u + Vector2(0.0, -26.0 * sin(u * PI) + 54.0 * u * u)
					draw_circle(pos, 2.2, Color(0.75, 0.92, 1.0, 0.85 * (1.0 - u * 0.5)))
		"stall":
			draw_rect(Rect2(-40.0, -40.0, 80.0, 40.0), Color(0.62, 0.42, 0.25))
			draw_rect(Rect2(-40.0, -40.0, 80.0, 40.0), o, false, 2.0)
			for i in 4:
				var col := Color(0.95, 0.4, 0.4) if i % 2 == 0 else Color(1.0, 0.95, 0.9)
				draw_rect(Rect2(-46.0 + float(i) * 23.0, -66.0, 23.0, 16.0), col)
			draw_rect(Rect2(-46.0, -66.0, 92.0, 16.0), o, false, 2.0)
			DrawUtil.circle_outlined(self, Vector2(-18.0, -44.0), 6.0, Color(0.95, 0.35, 0.45))
			DrawUtil.circle_outlined(self, Vector2(0.0, -44.0), 6.0, Color(0.95, 0.35, 0.45))
			DrawUtil.circle_outlined(self, Vector2(18.0, -44.0), 6.0, Color(0.5, 0.75, 1.0))
		"anvil":
			draw_rect(Rect2(-10.0, -22.0, 20.0, 22.0), Color(0.35, 0.35, 0.4))
			draw_rect(Rect2(-28.0, -34.0, 56.0, 14.0), Color(0.45, 0.45, 0.5))
			draw_rect(Rect2(-28.0, -34.0, 56.0, 14.0), o, false, 2.0)
			var glow := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.004)
			draw_circle(Vector2(34.0, -10.0), 12.0, Color(1.0, 0.5, 0.2, 0.35 + 0.3 * glow))
			draw_circle(Vector2(34.0, -10.0), 6.0, Color(1.0, 0.8, 0.3))
		"statue":
			draw_rect(Rect2(-26.0, -24.0, 52.0, 24.0), Color(0.68, 0.68, 0.72))
			draw_rect(Rect2(-26.0, -24.0, 52.0, 24.0), o, false, 2.0)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -46.0), 13.0, 20.0, Color(0.8, 0.8, 0.85))
			DrawUtil.circle_outlined(self, Vector2(0.0, -72.0), 9.0, Color(0.85, 0.85, 0.9))
			draw_line(Vector2(10.0, -52.0), Vector2(22.0, -86.0), Color(0.85, 0.85, 0.9), 4.0, true)
		"sign":
			draw_rect(Rect2(-3.0, -26.0, 6.0, 26.0), Color(0.5, 0.33, 0.2))
			draw_rect(Rect2(-26.0, -44.0, 52.0, 22.0), Color(0.78, 0.6, 0.38))
			draw_rect(Rect2(-26.0, -44.0, 52.0, 22.0), o, false, 2.0)
		"guildhall", "kitchen", "forge", "board", "rack", "crates", "dummy", "barrel", "fruitstall":
			_draw_town_piece()
		_:
			_draw_biome_piece()


## Scenery for the tower biomes.
func _draw_biome_piece() -> void:
	var o := DrawUtil.OUTLINE
	var s := size
	var t := float(Time.get_ticks_msec()) * 0.001
	match kind:
		"mushroom":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 22.0 * s)
			draw_rect(Rect2(-6.0 * s, -26.0 * s, 12.0 * s, 28.0 * s), Color(0.92, 0.88, 0.8))
			draw_rect(Rect2(-6.0 * s, -26.0 * s, 12.0 * s, 28.0 * s), o, false, 2.0)
			var cap := Color(0.85, 0.35, 0.5).lerp(Color(0.6, 0.4, 0.85), seed_value)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -32.0 * s), 26.0 * s, 16.0 * s, cap)
			for i in 3:
				draw_circle(Vector2(-12.0 + 11.0 * float(i), -36.0 + 3.0 * float(i % 2)) * s, 3.5 * s, Color(1.0, 0.95, 0.9))
		"lavarock":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 20.0 * s)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -8.0 * s), 18.0 * s, 13.0 * s, Color(0.25, 0.18, 0.17))
			var glow := 0.5 + 0.5 * sin(t * 2.0 + seed_value * 6.0)
			draw_line(Vector2(-9.0, -10.0) * s, Vector2(2.0, -4.0) * s, Color(1.0, 0.45 + 0.2 * glow, 0.15), 2.5 * s)
			draw_line(Vector2(2.0, -4.0) * s, Vector2(8.0, -13.0) * s, Color(1.0, 0.45 + 0.2 * glow, 0.15), 2.5 * s)
			draw_circle(Vector2(0.0, -8.0) * s, 22.0 * s, Color(1.0, 0.4, 0.1, 0.08 + 0.06 * glow))
		"ice":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 18.0 * s)
			for i in 3:
				var x := (-10.0 + 10.0 * float(i)) * s
				var h := (28.0 + 10.0 * float((i + 1) % 3)) * s
				var spike := PackedVector2Array([Vector2(x - 7.0 * s, 0.0), Vector2(x, -h), Vector2(x + 7.0 * s, 0.0)])
				draw_colored_polygon(spike, Color(0.72, 0.88, 1.0).lightened(0.1 * float(i)))
				spike.append(spike[0])
				draw_polyline(spike, o, 2.0, true)
		"sandstone":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 24.0 * s)
			var r := Rect2(-20.0 * s, -34.0 * s, 40.0 * s, 34.0 * s)
			draw_rect(r, Color(0.82, 0.7, 0.48))
			draw_rect(r, o, false, 2.0)
			draw_line(Vector2(-20.0, -17.0) * s, Vector2(20.0, -17.0) * s, Color(0.65, 0.54, 0.36), 2.0)
			draw_line(Vector2(-4.0, -34.0) * s, Vector2(-4.0, -17.0) * s, Color(0.65, 0.54, 0.36), 2.0)
		"thornbush":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 22.0 * s)
			DrawUtil.circle_outlined(self, Vector2(-8.0, -12.0) * s, 13.0 * s, Color(0.24, 0.42, 0.22))
			DrawUtil.circle_outlined(self, Vector2(8.0, -14.0) * s, 13.0 * s, Color(0.27, 0.46, 0.24))
			DrawUtil.circle_outlined(self, Vector2(0.0, -24.0) * s, 13.0 * s, Color(0.3, 0.5, 0.26))
			for i in 6:
				var a := TAU * float(i) / 6.0 + seed_value
				var base := Vector2(0.0, -16.0 * s) + Vector2.from_angle(a) * 16.0 * s
				draw_line(base, base + Vector2.from_angle(a) * 7.0 * s, Color(0.85, 0.82, 0.6), 2.0)
			draw_circle(Vector2(6.0, -26.0) * s, 3.0 * s, Color(0.95, 0.3, 0.4))
		"crystal":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 16.0 * s)
			var shine := 0.5 + 0.5 * sin(t * 1.5 + seed_value * 6.0)
			var cc := Color(0.6, 0.8, 1.0).lerp(Color(0.85, 0.6, 1.0), seed_value)
			for i in 3:
				var x2 := (-8.0 + 8.0 * float(i)) * s
				var h2 := (22.0 + 14.0 * float(i % 2) + 8.0 * float(i)) * s
				var shard := PackedVector2Array([Vector2(x2 - 6.0 * s, 0.0), Vector2(x2 - 3.0 * s, -h2), Vector2(x2 + 2.0 * s, -h2 - 6.0 * s), Vector2(x2 + 6.0 * s, 0.0)])
				draw_colored_polygon(shard, cc.lightened(0.08 * float(i)))
				shard.append(shard[0])
				draw_polyline(shard, o, 2.0, true)
			draw_circle(Vector2(0.0, -24.0) * s, 20.0 * s, Color(cc.r, cc.g, cc.b, 0.08 + 0.1 * shine))
		"bones":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 18.0 * s)
			var bone := Color(0.88, 0.85, 0.76)
			draw_line(Vector2(-14.0, -2.0) * s, Vector2(14.0, -6.0) * s, o, 6.0 * s)
			draw_line(Vector2(-14.0, -2.0) * s, Vector2(14.0, -6.0) * s, bone, 3.5 * s)
			DrawUtil.circle_outlined(self, Vector2(-2.0, -14.0) * s, 10.0 * s, bone)
			draw_circle(Vector2(-6.0, -15.0) * s, 2.5 * s, o)
			draw_circle(Vector2(2.0, -15.0) * s, 2.5 * s, o)
		"pillar":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 20.0 * s)
			var pc := Color(0.62, 0.6, 0.66).lerp(Color(0.72, 0.7, 0.74), seed_value)
			var pr := Rect2(-13.0 * s, -70.0 * s, 26.0 * s, 70.0 * s)
			draw_rect(pr, pc)
			draw_rect(pr, o, false, 2.0)
			draw_rect(Rect2(-17.0 * s, -76.0 * s, 34.0 * s, 8.0 * s), pc.lightened(0.1))
			draw_rect(Rect2(-17.0 * s, -76.0 * s, 34.0 * s, 8.0 * s), o, false, 2.0)
			draw_line(Vector2(-4.0, -66.0) * s, Vector2(-4.0, -4.0) * s, pc.darkened(0.15), 2.0)
			draw_line(Vector2(5.0, -66.0) * s, Vector2(5.0, -4.0) * s, pc.darkened(0.15), 2.0)
		"cog":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 20.0 * s)
			var center := Vector2(0.0, -20.0 * s)
			var spin := t * (0.6 if seed_value > 0.5 else -0.6)
			var teeth := PackedVector2Array()
			for i in 16:
				var a2 := TAU * float(i) / 16.0 + spin
				teeth.append(center + Vector2.from_angle(a2) * (18.0 if i % 2 == 0 else 14.0) * s)
			draw_colored_polygon(teeth, Color(0.72, 0.58, 0.32))
			teeth.append(teeth[0])
			draw_polyline(teeth, o, 2.0, true)
			DrawUtil.circle_outlined(self, center, 5.0 * s, Color(0.45, 0.38, 0.28))
		"shelf":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 30.0 * s)
			var sr := Rect2(-29.0 * s, -54.0 * s, 58.0 * s, 54.0 * s)
			draw_rect(sr, Color(0.36, 0.25, 0.18))
			draw_rect(sr, o, false, 2.0)
			for row in 3:
				var y := (-50.0 + 17.0 * float(row)) * s
				for b in 6:
					var bc := Color(0.6, 0.3, 0.35).lerp(Color(0.35, 0.4, 0.65), fposmod(seed_value * 7.0 + float(b * 3 + row), 3.0) / 3.0)
					draw_rect(Rect2((-26.0 + 8.8 * float(b)) * s, y, 7.0 * s, 13.0 * s), bc)
		"cloud":
			for i in 4:
				var off := Vector2(-18.0 + 12.0 * float(i), -10.0 - 4.0 * float(i % 2)) * s
				draw_circle(off, (12.0 + 3.0 * float(i % 2)) * s, Color(0.97, 0.98, 1.0, 0.95))
			draw_arc(Vector2(0.0, -8.0) * s, 22.0 * s, 0.2, PI - 0.2, 16, Color(0.75, 0.8, 0.9), 2.0, true)
		"coral":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 16.0 * s)
			var col := Color(1.0, 0.5, 0.5).lerp(Color(1.0, 0.7, 0.35), seed_value)
			for i in 5:
				var a3 := -PI * 0.5 + (-0.7 + 0.35 * float(i))
				var tip := Vector2.from_angle(a3) * (24.0 + 6.0 * float(i % 2)) * s
				draw_line(Vector2.ZERO, tip, o, 7.0 * s)
				draw_line(Vector2.ZERO, tip, col, 4.5 * s)
				draw_circle(tip, 3.5 * s, col.lightened(0.15))
		"banner":
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 12.0 * s)
			draw_line(Vector2(0.0, 0.0), Vector2(0.0, -84.0 * s), o, 5.0)
			draw_line(Vector2(0.0, 0.0), Vector2(0.0, -84.0 * s), Color(0.45, 0.38, 0.32), 3.0)
			var wave := sin(t * 3.0 + seed_value * 6.0) * 3.0
			var flag := PackedVector2Array([Vector2(2.0, -82.0) * s, Vector2(30.0, -78.0 + wave) * s, Vector2(30.0, -54.0 + wave) * s, Vector2(2.0, -58.0) * s])
			draw_colored_polygon(flag, Color(0.78, 0.16, 0.2))
			flag.append(flag[0])
			draw_polyline(flag, o, 2.0, true)
			draw_line(Vector2(10.0, -70.0) * s, Vector2(22.0, -66.0 + wave) * s, Color(0.85, 0.85, 0.88), 2.0)


## Little puffs of smoke rising from a chimney top at `top`.
func _draw_smoke(top: Vector2, t: float, col: Color) -> void:
	for k in 4:
		var u := fposmod(t * 0.35 + float(k) * 0.25 + seed_value, 1.0)
		var pos := top + Vector2(sin(u * 5.0 + seed_value * 9.0) * 8.0 + u * 14.0, -u * 70.0)
		draw_circle(pos, 5.0 + u * 9.0, Color(col.r, col.g, col.b, 0.5 * (1.0 - u)))


## The town's work places: Lio's guild hall, Hana's kitchen, Gaspar's forge,
## Odo's notice board, and the bits around them.
func _draw_town_piece() -> void:
	var o := DrawUtil.OUTLINE
	var s := size
	var t := float(Time.get_ticks_msec()) * 0.001
	match kind:
		"guildhall":
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 125.0 * s)
			var stone := Color(0.72, 0.7, 0.68)
			draw_rect(Rect2(-115.0, -125.0, 230.0, 125.0), stone)
			for row in 4:
				draw_line(Vector2(-115.0, -30.0 * float(row + 1)), Vector2(115.0, -30.0 * float(row + 1)), Color(0.6, 0.58, 0.56), 1.5)
			draw_rect(Rect2(-115.0, -125.0, 230.0, 125.0), o, false, 2.0)
			var roof := PackedVector2Array([Vector2(-132.0, -118.0), Vector2(-95.0, -190.0), Vector2(95.0, -190.0), Vector2(132.0, -118.0)])
			draw_colored_polygon(roof, Color(0.3, 0.36, 0.5))
			roof.append(roof[0])
			draw_polyline(roof, o, 2.5, true)
			# Double door and the guild's crest (sword over shield).
			draw_rect(Rect2(-26.0, -62.0, 52.0, 62.0), Color(0.45, 0.28, 0.18))
			draw_line(Vector2(0.0, -62.0), Vector2(0.0, 0.0), o, 2.0)
			draw_rect(Rect2(-26.0, -62.0, 52.0, 62.0), o, false, 2.0)
			var shield := PackedVector2Array([Vector2(-14.0, -104.0), Vector2(14.0, -104.0), Vector2(14.0, -88.0), Vector2(0.0, -76.0), Vector2(-14.0, -88.0)])
			draw_colored_polygon(shield, Color(0.25, 0.4, 0.8))
			shield.append(shield[0])
			draw_polyline(shield, o, 2.0, true)
			draw_line(Vector2(0.0, -112.0), Vector2(0.0, -78.0), Color(0.95, 0.85, 0.4), 3.0)
			draw_line(Vector2(-8.0, -104.0), Vector2(8.0, -104.0), Color(0.95, 0.85, 0.4), 3.0)
			draw_rect(Rect2(-88.0, -96.0, 26.0, 30.0), Color(0.55, 0.8, 1.0))
			draw_rect(Rect2(62.0, -96.0, 26.0, 30.0), Color(0.55, 0.8, 1.0))
			draw_rect(Rect2(-88.0, -96.0, 26.0, 30.0), o, false, 2.0)
			draw_rect(Rect2(62.0, -96.0, 26.0, 30.0), o, false, 2.0)
			# A flag on each side, swaying (poles, then cloth, then edges).
			var flags: Array = []
			for side in [-1.0, 1.0]:
				var px: float = 128.0 * side
				draw_line(Vector2(px, 0.0), Vector2(px, -150.0), o, 5.0)
				draw_line(Vector2(px, 0.0), Vector2(px, -150.0), Color(0.45, 0.38, 0.32), 3.0)
				var wave := sin(t * 2.6 + side) * 4.0
				flags.append([PackedVector2Array([Vector2(px, -148.0), Vector2(px + 34.0 * side, -142.0 + wave), Vector2(px + 34.0 * side, -112.0 + wave), Vector2(px, -116.0)]), Vector2(px + 16.0 * side, -130.0 + wave * 0.5)])
			for f in flags:
				draw_colored_polygon(f[0], Color(0.25, 0.4, 0.8))
				draw_circle(f[1], 5.0, Color(0.95, 0.85, 0.4))
			for f in flags:
				var edge: PackedVector2Array = (f[0] as PackedVector2Array).duplicate()
				edge.append(edge[0])
				draw_polyline(edge, o, 2.0, true)
		"dummy":
			var lean := sin(t * 1.3 + seed_value * 5.0) * 0.06
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 14.0)
			draw_set_transform(Vector2.ZERO, lean, Vector2.ONE)
			draw_line(Vector2(0.0, 2.0), Vector2(0.0, -56.0), o, 6.0)
			draw_line(Vector2(0.0, 2.0), Vector2(0.0, -56.0), Color(0.5, 0.33, 0.2), 4.0)
			draw_line(Vector2(-20.0, -38.0), Vector2(20.0, -38.0), o, 6.0)
			draw_line(Vector2(-20.0, -38.0), Vector2(20.0, -38.0), Color(0.5, 0.33, 0.2), 4.0)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -34.0), 13.0, 16.0, Color(0.88, 0.78, 0.45))
			DrawUtil.circle_outlined(self, Vector2(0.0, -58.0), 10.0, Color(0.9, 0.8, 0.5))
			draw_line(Vector2(-5.0, -60.0), Vector2(5.0, -54.0), Color(0.7, 0.2, 0.2), 2.0)
			draw_line(Vector2(5.0, -60.0), Vector2(-5.0, -54.0), Color(0.7, 0.2, 0.2), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"kitchen":
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 95.0 * s)
			# Back wall of planks, a striped awning, the counter.
			draw_rect(Rect2(-85.0, -110.0, 170.0, 80.0), Color(0.62, 0.44, 0.28))
			for k in 6:
				draw_line(Vector2(-85.0 + 28.0 * float(k + 1), -110.0), Vector2(-85.0 + 28.0 * float(k + 1), -30.0), Color(0.5, 0.35, 0.22), 1.5)
			draw_rect(Rect2(-85.0, -110.0, 170.0, 80.0), o, false, 2.0)
			for k in 4:
				var hx := -60.0 + 38.0 * float(k)
				draw_line(Vector2(hx, -112.0), Vector2(hx, -92.0), Color(0.4, 0.3, 0.2), 1.5)
			for k in 4:
				var hx2 := -60.0 + 38.0 * float(k)
				draw_circle(Vector2(hx2, -90.0 + sin(t * 1.5 + float(k)) * 1.2), 5.0, Color(0.4, 0.65, 0.3) if k % 2 == 0 else Color(0.85, 0.75, 0.35))
			for k in 6:
				var col := Color(0.95, 0.55, 0.25) if k % 2 == 0 else Color(1.0, 0.95, 0.88)
				draw_rect(Rect2(-92.0 + float(k) * 30.7, -132.0, 30.7, 20.0), col)
			draw_rect(Rect2(-92.0, -132.0, 184.0, 20.0), o, false, 2.0)
			draw_rect(Rect2(-80.0, -34.0, 160.0, 34.0), Color(0.75, 0.56, 0.36))
			draw_rect(Rect2(-80.0, -34.0, 160.0, 34.0), o, false, 2.0)
			DrawUtil.ellipse_outlined(self, Vector2(-50.0, -38.0), 14.0, 6.0, Color(0.95, 0.95, 0.92))
			DrawUtil.circle_outlined(self, Vector2(-20.0, -42.0), 7.0, Color(0.9, 0.35, 0.3))
			DrawUtil.circle_outlined(self, Vector2(-8.0, -42.0), 7.0, Color(0.55, 0.8, 0.35))
			# The big pot on its fire, steaming.
			var glow := 0.6 + 0.4 * sin(t * 9.0 + seed_value * 7.0)
			draw_circle(Vector2(55.0, -6.0), 14.0, Color(1.0, 0.5, 0.2, 0.35 * glow))
			draw_circle(Vector2(55.0, -6.0), 6.0, Color(1.0, 0.8, 0.3, glow))
			DrawUtil.ellipse_outlined(self, Vector2(55.0, -30.0), 26.0, 18.0, Color(0.3, 0.3, 0.34))
			DrawUtil.ellipse(self, Vector2(55.0, -40.0), 20.0, 6.0, Color(0.85, 0.6, 0.3))
			_draw_smoke(Vector2(55.0, -46.0), t * 1.6, Color(1.0, 1.0, 1.0))
		"board":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 50.0)
			for px in [-38.0, 38.0]:
				var x: float = px
				draw_rect(Rect2(x - 4.0, -70.0, 8.0, 70.0), Color(0.5, 0.33, 0.2))
				draw_rect(Rect2(x - 4.0, -70.0, 8.0, 70.0), o, false, 2.0)
			draw_rect(Rect2(-48.0, -78.0, 96.0, 50.0), Color(0.68, 0.5, 0.32))
			draw_rect(Rect2(-48.0, -78.0, 96.0, 50.0), o, false, 2.0)
			var roof := PackedVector2Array([Vector2(-56.0, -78.0), Vector2(0.0, -98.0), Vector2(56.0, -78.0)])
			draw_colored_polygon(roof, Color(0.55, 0.3, 0.22))
			roof.append(roof[0])
			draw_polyline(roof, o, 2.0, true)
			var notes := [Vector2(-34.0, -72.0), Vector2(-10.0, -70.0), Vector2(14.0, -73.0), Vector2(-24.0, -52.0), Vector2(2.0, -50.0), Vector2(26.0, -52.0)]
			# Papers, then their edges, then the pins: like shapes drawn together
			# batch into fewer draw calls.
			var rects: Array = []
			for k in notes.size():
				var npos: Vector2 = notes[k]
				var flutter := sin(t * 3.0 + float(k) * 1.7) * 1.2
				rects.append(Rect2(npos.x, npos.y + flutter * 0.3, 18.0, 16.0 + flutter))
			for r in rects:
				draw_rect(r, Color(0.98, 0.95, 0.86))
			for r in rects:
				draw_rect(r, o, false, 1.0)
			for k in notes.size():
				draw_circle((notes[k] as Vector2) + Vector2(9.0, 1.0), 1.6, Color(0.85, 0.2, 0.2))
			# A wanted poster with a mochi on it.
			draw_rect(Rect2(40.0, -62.0, 22.0, 28.0), Color(0.98, 0.9, 0.7))
			draw_rect(Rect2(40.0, -62.0, 22.0, 28.0), Color(0.75, 0.2, 0.2), false, 2.0)
			DrawUtil.ellipse(self, Vector2(51.0, -46.0), 7.0, 5.0, Color(0.56, 0.86, 0.45))
			draw_circle(Vector2(48.5, -47.0), 1.2, o)
			draw_circle(Vector2(53.5, -47.0), 1.2, o)
		"forge":
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 66.0)
			draw_rect(Rect2(-55.0, -70.0, 110.0, 70.0), Color(0.55, 0.52, 0.52))
			for row in 3:
				draw_line(Vector2(-55.0, -18.0 * float(row + 1)), Vector2(55.0, -18.0 * float(row + 1)), Color(0.45, 0.43, 0.43), 1.5)
			draw_rect(Rect2(-55.0, -70.0, 110.0, 70.0), o, false, 2.0)
			draw_rect(Rect2(10.0, -150.0, 30.0, 82.0), Color(0.5, 0.47, 0.47))
			draw_rect(Rect2(10.0, -150.0, 30.0, 82.0), o, false, 2.0)
			var flick := 0.7 + 0.3 * sin(t * 13.0) * sin(t * 7.3)
			draw_rect(Rect2(-40.0, -46.0, 50.0, 34.0), Color(0.15, 0.1, 0.1))
			draw_circle(Vector2(-15.0, -26.0), 24.0, Color(1.0, 0.45, 0.15, 0.3 * flick))
			draw_circle(Vector2(-15.0, -22.0), 12.0, Color(1.0, 0.6, 0.2, 0.8 * flick))
			draw_circle(Vector2(-15.0, -20.0), 6.0, Color(1.0, 0.9, 0.5, flick))
			draw_rect(Rect2(-40.0, -46.0, 50.0, 34.0), o, false, 2.0)
			for k in 5:
				var u := fposmod(t * 0.9 + float(k) * 0.2, 1.0)
				var sp := Vector2(-15.0 + sin(float(k) * 2.3 + u * 4.0) * 16.0, -44.0 - u * 40.0)
				draw_circle(sp, 1.8, Color(1.0, 0.75, 0.3, 1.0 - u))
			_draw_smoke(Vector2(25.0, -152.0), t, Color(0.55, 0.55, 0.58))
		"rack":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 30.0)
			draw_rect(Rect2(-25.0, -40.0, 50.0, 6.0), Color(0.5, 0.33, 0.2))
			draw_rect(Rect2(-25.0, -12.0, 50.0, 6.0), Color(0.5, 0.33, 0.2))
			for px in [-22.0, 22.0]:
				draw_rect(Rect2(float(px) - 3.0, -46.0, 6.0, 46.0), Color(0.45, 0.3, 0.18))
			draw_line(Vector2(-12.0, -2.0), Vector2(-12.0, -58.0), o, 5.0)
			draw_line(Vector2(-12.0, -2.0), Vector2(-12.0, -58.0), Color(0.8, 0.82, 0.88), 3.0)
			draw_line(Vector2(-18.0, -14.0), Vector2(-6.0, -14.0), Color(0.6, 0.45, 0.2), 3.0)
			draw_line(Vector2(2.0, -2.0), Vector2(2.0, -54.0), Color(0.45, 0.3, 0.18), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(2.0, -54.0), Vector2(14.0, -60.0), Vector2(14.0, -44.0)]), Color(0.75, 0.77, 0.82))
			draw_line(Vector2(16.0, -2.0), Vector2(16.0, -62.0), Color(0.45, 0.3, 0.18), 2.5)
			draw_colored_polygon(PackedVector2Array([Vector2(12.0, -60.0), Vector2(16.0, -72.0), Vector2(20.0, -60.0)]), Color(0.8, 0.82, 0.88))
		"crates":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 22.0)
			draw_rect(Rect2(-18.0, -24.0, 22.0, 22.0), Color(0.72, 0.52, 0.3))
			draw_rect(Rect2(-18.0, -24.0, 22.0, 22.0), o, false, 2.0)
			draw_rect(Rect2(2.0, -20.0, 18.0, 18.0), Color(0.66, 0.47, 0.27))
			draw_rect(Rect2(2.0, -20.0, 18.0, 18.0), o, false, 2.0)
			draw_rect(Rect2(-10.0, -42.0, 18.0, 18.0), Color(0.7, 0.5, 0.29))
			draw_rect(Rect2(-10.0, -42.0, 18.0, 18.0), o, false, 2.0)
			for c in [Vector2(-12.0, -26.0), Vector2(-6.0, -27.0), Vector2(0.0, -26.0)]:
				draw_circle(c, 3.5, Color(0.55, 0.8, 0.3) if c.x < -8.0 else Color(0.95, 0.5, 0.25))
		"barrel":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 14.0)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -14.0), 12.0, 16.0, Color(0.6, 0.4, 0.24))
			draw_line(Vector2(-12.0, -20.0), Vector2(12.0, -20.0), Color(0.35, 0.35, 0.38), 2.0)
			draw_line(Vector2(-12.0, -8.0), Vector2(12.0, -8.0), Color(0.35, 0.35, 0.38), 2.0)
			DrawUtil.ellipse_outlined(self, Vector2(0.0, -29.0), 10.0, 3.5, Color(0.5, 0.33, 0.2))
		"fruitstall":
			draw_rect(Rect2(-40.0, -40.0, 80.0, 40.0), Color(0.62, 0.42, 0.25))
			draw_rect(Rect2(-40.0, -40.0, 80.0, 40.0), o, false, 2.0)
			for i in 4:
				var col := Color(0.4, 0.7, 0.35) if i % 2 == 0 else Color(1.0, 0.95, 0.9)
				draw_rect(Rect2(-46.0 + float(i) * 23.0, -66.0, 23.0, 16.0), col)
			draw_rect(Rect2(-46.0, -66.0, 92.0, 16.0), o, false, 2.0)
			var fruit := [Color(0.95, 0.75, 0.2), Color(0.9, 0.3, 0.25), Color(0.6, 0.35, 0.65), Color(0.55, 0.8, 0.3)]
			for i in 6:
				draw_circle(Vector2(-28.0 + 11.0 * float(i), -44.0 - float(i % 2) * 4.0), 5.5, fruit[i % fruit.size()])
			for i in 6:
				draw_arc(Vector2(-28.0 + 11.0 * float(i), -44.0 - float(i % 2) * 4.0), 5.5, 0.0, TAU, 16, o, 2.0, true)


## The sprite look for the market stalls, the fountain and the forge, with
## their water, fire and smoke still moving. False for pieces without a
## picture (those are drawn in code).
func _draw_town_sprite() -> bool:
	var t := float(Time.get_ticks_msec()) * 0.001
	match kind:
		"stall", "fruitstall":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 52.0)
			PropSprites.draw(self, "stall_pim" if kind == "stall" else "stall_fruit", Vector2(0.0, 4.0))
		"fountain":
			# The basin, rings on the water, the column, then the spray.
			PropSprites.draw(self, "fountain_base", Vector2(0.0, 34.0))
			var water := Vector2(0.0, -13.5)
			draw_set_transform(water, 0.0, Vector2(1.0, 0.5))
			for i in 3:
				var rr := fposmod(t * 18.0 + float(i) * 16.0, 46.0)
				draw_arc(Vector2.ZERO, rr, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.4 * (1.0 - rr / 46.0)), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			PropSprites.draw(self, "fountain_top", Vector2(0.0, -8.0))
			for i in 8:
				var a := TAU * float(i) / 8.0
				var reach := Vector2(cos(a) * 34.0, sin(a) * 20.0)
				for k in 4:
					var u := fposmod(t * 1.4 + float(k) * 0.25 + float(i) * 0.07, 1.0)
					var pos := Vector2(0.0, -71.0) + reach * u + Vector2(0.0, -26.0 * sin(u * PI) + 54.0 * u * u)
					draw_rect(Rect2(pos - Vector2(1.8, 1.8), Vector2(3.6, 3.6)), Color(0.8, 0.94, 1.0, 0.9 * (1.0 - u * 0.5)))
		"forge":
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 66.0)
			PropSprites.draw(self, "forge", Vector2(0.0, 3.0))
			# Flames dancing on the coals, a warm glow and sparks inside the mouth.
			var flick := 0.7 + 0.3 * sin(t * 13.0) * sin(t * 7.3)
			draw_rect(Rect2(-38.0, -44.0, 46.0, 34.0), Color(1.0, 0.45, 0.15, 0.16 * flick))
			# Flames: pointed tongues in steps (wide base, narrow tip), a
			# yellow heart in each, every one flickering on its own.
			var hot := Color(1.0, 0.85, 0.35)
			var flame := Color(1.0, 0.48, 0.14, 0.92)
			for k in 5:
				var fx := -37.0 + 9.0 * float(k)
				var fh := (9.0 if k % 2 == 0 else 13.0) + 5.0 * absf(sin(t * 7.0 + float(k) * 1.9)) + 2.0 * sin(t * 13.0 + float(k))
				var fb := -10.0
				draw_rect(Rect2(fx, fb - fh * 0.5, 9.0, fh * 0.5), flame)
				draw_rect(Rect2(fx + 2.0, fb - fh * 0.8, 5.0, fh * 0.3), flame)
				draw_rect(Rect2(fx + 3.5, fb - fh, 2.0, fh * 0.2), flame)
				draw_rect(Rect2(fx + 2.5, fb - fh * 0.4, 4.0, fh * 0.4), hot)
				draw_rect(Rect2(fx + 3.5, fb - fh * 0.6, 2.0, fh * 0.2), hot)
			for k in 5:
				var su := fposmod(t * 0.9 + float(k) * 0.2, 1.0)
				var sp := Vector2(-15.0 + sin(float(k) * 2.3 + su * 4.0) * 14.0, -16.0 - su * 28.0)
				draw_rect(Rect2(sp - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(1.0, 0.8, 0.35, 1.0 - su))
			_draw_smoke(Vector2(25.0, -154.0), t, Color(0.55, 0.55, 0.58))
		"guildhall":
			var s := size
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 125.0 * s)
			PropSprites.draw(self, "guildhall", Vector2(0.0, 7.0) * s, s)
			# A guild flag on each pole, waving (the poles are in the picture).
			var o := DrawUtil.OUTLINE
			for side in [-1.0, 1.0]:
				var px: float = 128.0 * side
				var wave := sin(t * 2.6 + side) * 4.0
				var cloth := PackedVector2Array([Vector2(px, -150.0), Vector2(px + 36.0 * side, -147.0 + wave),
					Vector2(px + 29.0 * side, -132.0 + wave * 0.8), Vector2(px + 36.0 * side, -116.0 + wave), Vector2(px, -114.0)])
				for i in cloth.size():
					cloth[i] = cloth[i] * s
				draw_colored_polygon(cloth, Color(0.2, 0.34, 0.74))
				draw_rect(Rect2((Vector2(px + 13.0 * side, -132.0 + wave * 0.5) - Vector2(4.0, 4.0)) * s, Vector2(8.0, 8.0) * s), Color(0.95, 0.8, 0.3))
				cloth.append(cloth[0])
				draw_polyline(cloth, o, 2.0)
		"kitchen":
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 95.0)
			PropSprites.draw(self, "kitchen", Vector2(0.0, 5.4))
			# Fire under the pot and steam off the stew.
			var kf := Color(1.0, 0.5, 0.15, 0.92)
			for k in 4:
				var kx := 41.0 + 7.0 * float(k)
				var kh := 4.0 + 3.0 * absf(sin(t * 8.0 + float(k) * 1.7))
				draw_rect(Rect2(kx, 1.0 - kh, 6.0, kh), kf)
				draw_rect(Rect2(kx + 2.0, 1.0 - kh * 0.6, 2.0, kh * 0.6), Color(1.0, 0.85, 0.35))
			_draw_smoke(Vector2(55.0, -46.0), t * 1.6, Color(1.0, 1.0, 1.0))
		"rack":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 30.0)
			PropSprites.draw(self, "rack", Vector2(0.0, 3.6))
		"board":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 50.0)
			PropSprites.draw(self, "board", Vector2(0.0, 3.6))
		"anvil":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 34.0)
			PropSprites.draw(self, "anvil", Vector2(0.0, 3.6))
			# The hot bar on its stand glows and fades.
			var heat := 0.5 + 0.5 * sin(t * 4.0)
			draw_circle(Vector2(35.0, -9.5), 11.0, Color(1.0, 0.5, 0.2, 0.15 + 0.25 * heat))
			draw_rect(Rect2(29.5, -12.0, 11.0, 4.0), Color(1.0, 0.85, 0.4, 0.35 * heat))
		"statue":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 34.0)
			PropSprites.draw(self, "statue", Vector2(0.0, 3.6))
		"dummy":
			# The dummy rocks a little on its feet.
			DrawUtil.shadow(self, Vector2(0.0, 4.0), 16.0)
			PropSprites.draw(self, "dummy", Vector2(0.0, 3.6), 1.0, false, Color.WHITE, sin(t * 1.3 + seed_value * 5.0) * 0.06)
		_:
			return false
	return true


func _draw_house() -> void:
	var s := size
	if PropSprites.on():
		# The sprite look: a timber-framed cottage, red or blue roof, with
		# smoke from its chimney.
		DrawUtil.shadow(self, Vector2(0.0, 2.0), 112.0 * s)
		PropSprites.draw(self, "house_blue" if seed_value > 0.5 else "house_red", Vector2(0.0, 6.0), s)
		_draw_smoke(Vector2(37.0, -182.0) * s, float(Time.get_ticks_msec()) * 0.001, Color(0.85, 0.85, 0.88))
		return
	var o := DrawUtil.OUTLINE
	var wall := Color(0.96, 0.9, 0.78)
	var roof := Color(0.82, 0.38, 0.32).lerp(Color(0.35, 0.5, 0.8), seed_value)
	# Like shapes are drawn together (fills, then outlines) so the house costs
	# a few draw calls instead of a dozen and a half.
	var body := Rect2(-95.0 * s, -110.0 * s, 190.0 * s, 110.0 * s)
	var chim := Rect2(40.0 * s, -184.0 * s, 20.0 * s, 40.0 * s)
	var door := Rect2(-18.0 * s, -52.0 * s, 36.0 * s, 52.0 * s)
	var wins := [Rect2(-62.0 * s, -84.0 * s, 26.0 * s, 24.0 * s), Rect2(46.0 * s, -84.0 * s, 26.0 * s, 24.0 * s)]
	DrawUtil.shadow(self, Vector2(0.0, 2.0), 105.0 * s)
	draw_rect(body, wall)
	draw_rect(chim, Color(0.62, 0.45, 0.38))
	draw_rect(body, o, false, 2.0)
	draw_rect(chim, o, false, 2.0)
	var roof_pts := PackedVector2Array([
		Vector2(-110.0, -104.0) * s, Vector2(-70.0, -170.0) * s, Vector2(70.0, -170.0) * s, Vector2(110.0, -104.0) * s,
	])
	draw_colored_polygon(roof_pts, roof)
	roof_pts.append(roof_pts[0])
	draw_polyline(roof_pts, o, 2.5, true)
	draw_rect(door, Color(0.55, 0.36, 0.22))
	for w in wins:
		draw_rect(w, Color(0.55, 0.8, 1.0))
	draw_rect(door, o, false, 2.0)
	for w in wins:
		draw_rect(w, o, false, 2.0)
		var wr: Rect2 = w
		draw_line(Vector2(wr.position.x + 13.0 * s, wr.position.y), Vector2(wr.position.x + 13.0 * s, wr.end.y), o, 1.5)
	# Smoke while someone's home.
	_draw_smoke(Vector2(50.0, -188.0) * s, float(Time.get_ticks_msec()) * 0.001, Color(0.85, 0.85, 0.88))
