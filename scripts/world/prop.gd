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
			r.size = Vector2(200.0, 66.0) * size
			cs.shape = r
			cs.position = Vector2(0.0, -33.0 * size)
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
		"guildhall", "kitchen", "forge", "board", "rack", "crates", "fence", "woodpile", "bench", "hay":
			# The town's work places, and the fences and things round them.
			var rt := RectangleShape2D.new()
			var sz: Vector2 = {"guildhall": Vector2(230.0, 70.0), "kitchen": Vector2(190.0, 50.0), "forge": Vector2(196.0, 60.0),
				"board": Vector2(100.0, 16.0), "rack": Vector2(50.0, 14.0), "crates": Vector2(34.0, 22.0),
				"fence": Vector2(64.0, 10.0), "woodpile": Vector2(52.0, 18.0), "bench": Vector2(54.0, 10.0), "hay": Vector2(42.0, 18.0)}[kind]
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
			if kind == "stall" or kind == "fruitstall":
				r2.size = Vector2(96.0, 26.0) * size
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
	if PropSprites.FOR_KIND.has(kind):
		# Its picture, mirrored on some.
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
	if kind == "house":
		_draw_house()
		return
	_draw_town_sprite()


## Little puffs of smoke rising from a chimney top at `top`.
func _draw_smoke(top: Vector2, t: float, col: Color) -> void:
	for k in 4:
		var u := fposmod(t * 0.35 + float(k) * 0.25 + seed_value, 1.0)
		var pos := top + Vector2(sin(u * 5.0 + seed_value * 9.0) * 8.0 + u * 14.0, -u * 70.0)
		draw_circle(pos, 5.0 + u * 9.0, Color(col.r, col.g, col.b, 0.5 * (1.0 - u)))


## The town's pieces from their pictures (the market stalls, the fountain,
## the forge and the rest), their water, fire and smoke still moving.
func _draw_town_sprite() -> bool:
	var t := float(Time.get_ticks_msec()) * 0.001
	match kind:
		"stall", "fruitstall":
			DrawUtil.shadow(self, Vector2(0.0, 3.0), 56.0)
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
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 100.0)
			PropSprites.draw(self, "forge", Vector2(0.0, 3.0))
			# Flames dancing on the coals, a warm glow and sparks inside the
			# hearth's mouth (on the smithy's left).
			var flick := 0.7 + 0.3 * sin(t * 13.0) * sin(t * 7.3)
			draw_rect(Rect2(-74.0, -66.0, 46.0, 40.0), Color(1.0, 0.45, 0.15, 0.16 * flick))
			# Flames: pointed tongues in steps (wide base, narrow tip), a
			# yellow heart in each, every one flickering on its own.
			var hot := Color(1.0, 0.85, 0.35)
			var flame := Color(1.0, 0.48, 0.14, 0.92)
			for k in 5:
				var fx := -72.0 + 9.0 * float(k)
				var fh := (9.0 if k % 2 == 0 else 13.0) + 5.0 * absf(sin(t * 7.0 + float(k) * 1.9)) + 2.0 * sin(t * 13.0 + float(k))
				var fb := -27.0
				draw_rect(Rect2(fx, fb - fh * 0.5, 9.0, fh * 0.5), flame)
				draw_rect(Rect2(fx + 2.0, fb - fh * 0.8, 5.0, fh * 0.3), flame)
				draw_rect(Rect2(fx + 3.5, fb - fh, 2.0, fh * 0.2), flame)
				draw_rect(Rect2(fx + 2.5, fb - fh * 0.4, 4.0, fh * 0.4), hot)
				draw_rect(Rect2(fx + 3.5, fb - fh * 0.6, 2.0, fh * 0.2), hot)
			for k in 5:
				var su := fposmod(t * 0.9 + float(k) * 0.2, 1.0)
				var sp := Vector2(-51.0 + sin(float(k) * 2.3 + su * 4.0) * 14.0, -33.0 - su * 28.0)
				draw_rect(Rect2(sp - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(1.0, 0.8, 0.35, 1.0 - su))
			_draw_smoke(Vector2(-56.0, -190.0), t, Color(0.55, 0.55, 0.58))
		"guildhall":
			var s := size
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 125.0 * s)
			PropSprites.draw(self, "guildhall", Vector2(0.0, 7.0) * s, s)
			# A guild flag on each pole, waving (the poles are in the picture).
			var o := DrawUtil.OUTLINE
			for side in [-1.0, 1.0]:
				var px: float = 125.5 * side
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
			DrawUtil.shadow(self, Vector2(0.0, 2.0), 100.0)
			PropSprites.draw(self, "kitchen", Vector2(0.0, 5.4))
			# Fire in the hearth under the pot and steam off the stew.
			var kf := Color(1.0, 0.5, 0.15, 0.92)
			for k in 4:
				var kx := 38.0 + 7.0 * float(k)
				var kh := 4.0 + 3.0 * absf(sin(t * 8.0 + float(k) * 1.7))
				draw_rect(Rect2(kx, -2.0 - kh, 6.0, kh), kf)
				draw_rect(Rect2(kx + 2.0, -2.0 - kh * 0.6, 2.0, kh * 0.6), Color(1.0, 0.85, 0.35))
			_draw_smoke(Vector2(51.0, -60.0), t * 1.6, Color(1.0, 1.0, 1.0))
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
			draw_circle(Vector2(35.0, -15.0), 11.0, Color(1.0, 0.5, 0.2, 0.15 + 0.25 * heat))
			draw_rect(Rect2(29.5, -17.5, 11.0, 4.0), Color(1.0, 0.85, 0.4, 0.35 * heat))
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
	# A timber-framed cottage, red or blue roof, with smoke from its chimney
	# (on the right of the blue one, the left of the red one).
	var s := size
	var blue := seed_value > 0.5
	DrawUtil.shadow(self, Vector2(0.0, 2.0), 116.0 * s)
	PropSprites.draw(self, "house_blue" if blue else "house_red", Vector2(0.0, 6.0), s)
	_draw_smoke(Vector2(37.0 if blue else -37.0, -192.0) * s, float(Time.get_ticks_msec()) * 0.001, Color(0.85, 0.85, 0.88))
