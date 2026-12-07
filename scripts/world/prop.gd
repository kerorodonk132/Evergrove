class_name Prop
extends StaticBody2D
## Solid scenery: trees, rocks, houses, the fountain, the shop stall, the anvil, the statue,
## and the tower biomes' pieces (mushrooms, crystals, pillars, coral, cogs...).
## The node's position is the object's base, so y-sorting puts you behind or in front of it.

var kind := "tree"
var size := 1.0
var seed_value := 0.0


func _ready() -> void:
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
		"stall", "anvil", "statue", "sign":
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
	set_process(kind in ["fountain", "anvil", "lavarock", "banner", "crystal", "cog"])


func _process(_delta: float) -> void:
	# Animated pieces only redraw while they're on screen.
	if Fx.near_view(global_position, 120.0):
		queue_redraw()


func _draw() -> void:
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


func _draw_house() -> void:
	var s := size
	var o := DrawUtil.OUTLINE
	var wall := Color(0.96, 0.9, 0.78)
	var roof := Color(0.82, 0.38, 0.32).lerp(Color(0.35, 0.5, 0.8), seed_value)
	DrawUtil.shadow(self, Vector2(0.0, 2.0), 105.0 * s)
	draw_rect(Rect2(-95.0 * s, -110.0 * s, 190.0 * s, 110.0 * s), wall)
	draw_rect(Rect2(-95.0 * s, -110.0 * s, 190.0 * s, 110.0 * s), o, false, 2.0)
	var roof_pts := PackedVector2Array([
		Vector2(-110.0, -104.0) * s, Vector2(-70.0, -170.0) * s, Vector2(70.0, -170.0) * s, Vector2(110.0, -104.0) * s,
	])
	draw_colored_polygon(roof_pts, roof)
	roof_pts.append(roof_pts[0])
	draw_polyline(roof_pts, o, 2.5, true)
	draw_rect(Rect2(-18.0 * s, -52.0 * s, 36.0 * s, 52.0 * s), Color(0.55, 0.36, 0.22))
	draw_rect(Rect2(-18.0 * s, -52.0 * s, 36.0 * s, 52.0 * s), o, false, 2.0)
	for wx in [-62.0, 46.0]:
		var x: float = wx
		draw_rect(Rect2(x * s, -84.0 * s, 26.0 * s, 24.0 * s), Color(0.55, 0.8, 1.0))
		draw_rect(Rect2(x * s, -84.0 * s, 26.0 * s, 24.0 * s), o, false, 2.0)
		draw_line(Vector2(x + 13.0, -84.0) * s, Vector2(x + 13.0, -60.0) * s, o, 1.5)
