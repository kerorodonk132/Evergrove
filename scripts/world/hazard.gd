class_name Hazard
extends Node2D
## Terrain that fights you in the Nether Tower (see TowerHazards). Monsters
## are a nuisance; the ground is the danger. Every hazard warns before it
## hurts, hurts by a share of max HP (so out-levelling a floor can't erase
## it), hurts monsters too (lure them in), and a dodge roll's invulnerability
## gets you through a strike or an eruption.
##
## Kinds:
## - "strike": a rock falls on a spot: a shadow grows, then it lands.
## - "rockfall": drops strikes around you every few seconds (Mossy Cellars).
## - "spores": a giant mushroom swells, then puffs a poison cloud.
## - "water": a deep pool; slows everyone, no rolling in it; the tide rises.
## - "lava": a crack that glows, then erupts along its length.
## - "firejet": a vent that blasts fire along a line.

const GROUP := "hazards"

var kind := "strike"
## Circles (strike, spores, water): radius. Water is an ellipse: radius wide,
## radius * squash tall.
var radius := 46.0
var squash := 0.62
## Lines (lava, firejet): from this node's position along dir for length.
var dir := Vector2.RIGHT
var length := 220.0
var width := 34.0
## How far through its biome the floor is (0 = first floor, 1 = tenth):
## later floors are busier.
var ramp := 0.0
## Share of max HP taken per hit, by you and your party / by monsters.
var share_you := 0.2
var share_monster := 0.2

var phase := "idle"
var t := 0.0
var wait := 2.0
var _hit := {}
var _ticks := {}
var _above: Node2D
var _crack: PackedVector2Array
var _anim := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()
	z_index = -6
	# Things that must draw above the monsters (a falling rock, a spore
	# cloud, flames) go on a child that sits above them.
	_above = Node2D.new()
	_above.z_as_relative = false
	_above.z_index = 25
	add_child(_above)
	_above.draw.connect(_draw_above)
	match kind:
		"strike":
			phase = "warn"
			wait = 1.1
		"rockfall":
			phase = "idle"
			wait = 3.0
		"spores", "lava", "firejet":
			phase = "idle"
			wait = _rng.randf_range(1.5, 3.5)
		"water":
			phase = "calm"
			wait = _rng.randf_range(5.0, 8.0)
	if kind == "lava":
		_make_crack()


# ------------------------------------------------------------------ helpers

## Everyone a hazard can hurt: you, your party, the monsters, the Banner.
static func everyone(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("player_side") + tree.get_nodes_in_group("enemies")


## A hazard hits [param e]: a share of its max HP, skipping defense. Rolling
## (invulnerable) avoids it. Monsters take [param monster_share]; the Ashen
## Banner and the hooded figure take half that.
static func hurt(e: Entity, you_share: float, monster_share: float, color: Color, push: Vector2 = Vector2.ZERO, dodgeable: bool = true) -> bool:
	if e == null or e.is_dead or not e.is_inside_tree():
		return false
	if e.invuln > 0.0:
		# Rolled through a rock, an eruption or a blast: maybe a perfect dodge.
		if dodgeable and e is Player:
			(e as Player).dodged()
		return false
	var share := you_share
	if e.is_in_group("enemies"):
		share = monster_share * (0.5 if e is Rival else 1.0)
	if share <= 0.0:
		return false
	e.flash = 0.15
	if push != Vector2.ZERO and not (e is Rival):
		e.knock_velocity += push
	if e is Player:
		Sfx.play("hurt", 0.06)
		Fx.shake(3.0)
	e.true_damage(maxf(1.0, roundf(e.max_hp * share)), color)
	return true


## Which way to step to get out of danger at [param pos] (zero if safe):
## the Ashen Banner and your companions use it to stay out of hazards.
static func steer(tree: SceneTree, pos: Vector2, r: float) -> Vector2:
	var push := Vector2.ZERO
	for n in tree.get_nodes_in_group(GROUP):
		var h := n as Hazard
		if h == null or not h.dangerous():
			continue
		var away := h.away(pos, r + 26.0)
		push += away
	return push.limit_length(1.0)


## Whether [param pos] is in deep water (no rolling there).
static func in_water(tree: SceneTree, pos: Vector2) -> bool:
	for n in tree.get_nodes_in_group(GROUP):
		var h := n as Hazard
		if h != null and h.kind == "water" and h.contains(pos, 0.0):
			return true
	return false


static func _map_cleared() -> bool:
	return Game.main != null and Game.main.map != null and Game.main.map.cleared


## Whether it's worth stepping away from right now.
func dangerous() -> bool:
	match kind:
		"strike":
			return phase == "warn"
		"spores":
			return phase == "swell" or phase == "cloud"
		"water":
			return true
		"lava", "firejet":
			return phase == "warn" or phase == "burst"
	return false


## Whether [param p] is inside (with [param extra] pixels to spare).
func contains(p: Vector2, extra: float) -> bool:
	var local := p - global_position
	match kind:
		"strike":
			return local.length() <= radius + extra
		"spores":
			return local.length() <= _cloud_radius() + extra
		"water":
			var s := _tide_scale()
			var rx := radius * s + extra
			var ry := radius * squash * s + extra
			return (local.x * local.x) / (rx * rx) + (local.y * local.y) / (ry * ry) <= 1.0
		"lava", "firejet":
			var along := clampf(local.dot(dir), 0.0, length)
			return (local - dir * along).length() <= width * 0.5 + extra
	return false


## A unit push out of this hazard for something at [param p], or zero.
func away(p: Vector2, extra: float) -> Vector2:
	if not contains(p, extra):
		return Vector2.ZERO
	var local := p - global_position
	if kind == "lava" or kind == "firejet":
		var along := clampf(local.dot(dir), 0.0, length)
		var off := local - dir * along
		return off.normalized() if off.length() > 0.5 else dir.orthogonal()
	return local.normalized() if local.length() > 0.5 else Vector2.DOWN


func _hurt_inside(extra: float, color: Color, knock: float, once: bool) -> void:
	for n in everyone(get_tree()):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		if once and _hit.has(e.get_instance_id()):
			continue
		if contains(e.global_position, e.radius * 0.5 + extra):
			var push := away(e.global_position, e.radius + extra) * knock
			if hurt(e, share_you, share_monster, color, push) and once:
				_hit[e.get_instance_id()] = true


# ------------------------------------------------------------------ update

func _process(delta: float) -> void:
	_anim += delta
	t += delta
	match kind:
		"strike":
			_tick_strike()
		"rockfall":
			_tick_rockfall()
		"spores":
			_tick_spores(delta)
		"water":
			_tick_water()
		"lava", "firejet":
			_tick_line()
	queue_redraw()
	_above.queue_redraw()


func _next(p: String, seconds: float) -> void:
	phase = p
	t = 0.0
	wait = seconds


func _tick_strike() -> void:
	if phase == "warn" and t >= wait:
		_hurt_inside(0.0, Color(0.85, 0.75, 0.6), 260.0, true)
		_light_barrels(radius + 20.0)
		Fx.burst(global_position, Color(0.62, 0.55, 0.45), radius * 1.2, 0.35)
		Fx.shake(2.0)
		Sfx.play("hit", 0.05, -2.0, 0.55)
		_next("debris", 3.0)
	elif phase == "debris" and t >= wait:
		queue_free()


func _tick_rockfall() -> void:
	if t < wait or _map_cleared():
		return
	t = 0.0
	wait = lerpf(4.4, 2.4, ramp) * _rng.randf_range(0.85, 1.15)
	var p: Player = null
	if Game.main != null and is_instance_valid(Game.main.player):
		p = Game.main.player as Player
	if p == null or p.is_dead:
		return
	var drops := 2 if ramp > 0.6 and _rng.randf() < 0.35 else 1
	for i in drops:
		var spot: Vector2 = p.global_position
		if i == 0 and _rng.randf() < 0.45:
			# Right where you're heading.
			spot += p.velocity * 0.6
		else:
			spot += Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(70.0, 220.0)
		var s := Hazard.new()
		s.kind = "strike"
		s.radius = _rng.randf_range(42.0, 56.0)
		s.share_you = share_you
		s.share_monster = share_monster
		s.position = spot
		get_parent().add_child(s)


func _tick_spores(delta: float) -> void:
	match phase:
		"idle":
			if t >= wait and not _map_cleared():
				_next("swell", 0.9)
		"swell":
			if t >= wait:
				Sfx.play("pop", 0.1, -4.0, 0.6)
				_ticks.clear()
				_next("cloud", 3.0)
		"cloud":
			# Every half second inside the cloud costs a little HP.
			for n in everyone(get_tree()):
				var e := n as Entity
				if e == null or e.is_dead or not contains(e.global_position, e.radius * 0.4):
					continue
				var id := e.get_instance_id()
				_ticks[id] = float(_ticks.get(id, 0.0)) - delta
				if float(_ticks[id]) <= 0.0:
					_ticks[id] = 0.5
					hurt(e, share_you, share_monster, Color(0.7, 1.0, 0.45), Vector2.ZERO, false)
			if t >= wait:
				_next("idle", lerpf(5.0, 3.0, ramp) * _rng.randf_range(0.8, 1.2))


func _tick_water() -> void:
	match phase:
		"calm":
			if t >= wait:
				_next("rising", 1.6)
		"rising":
			if t >= wait:
				_next("high", lerpf(2.5, 4.0, ramp))
		"high":
			if t >= wait:
				_next("falling", 1.2)
		"falling":
			if t >= wait:
				_next("calm", lerpf(8.0, 5.0, ramp) * _rng.randf_range(0.8, 1.2))
	# Deep water slows everyone wading in it.
	for n in everyone(get_tree()):
		var e := n as Entity
		if e != null and not e.is_dead and contains(e.global_position, 0.0):
			e.apply_slow(0.15, 0.55)


func _tick_line() -> void:
	match phase:
		"idle":
			if t >= wait and not _map_cleared():
				_next("warn", 0.9 if kind == "lava" else 0.8)
		"warn":
			if t >= wait:
				_hit.clear()
				Sfx.play("magic", 0.1, -3.0, 0.5)
				_next("burst", 0.6 if kind == "lava" else 0.7)
		"burst":
			_hurt_inside(0.0, Color(1.0, 0.55, 0.25), 200.0, true)
			if t >= wait:
				var base := lerpf(3.8, 2.2, ramp) if kind == "lava" else lerpf(3.4, 2.4, ramp)
				_next("idle", base * _rng.randf_range(0.8, 1.25))


func _light_barrels(r: float) -> void:
	for n in get_tree().get_nodes_in_group("breakables"):
		var b := n as Barrel
		if b != null and b.global_position.distance_to(global_position) < r:
			b.light(0.3)


func _cloud_radius() -> float:
	match phase:
		"swell":
			return radius * 0.5
		"cloud":
			return radius * clampf(0.6 + t * 1.6, 0.6, 1.0)
	return 0.0


func _tide_scale() -> float:
	match phase:
		"rising":
			return 1.0 + 0.04 * sin(_anim * 6.0)
		"high":
			return 1.35
		"falling":
			return lerpf(1.35, 1.0, clampf(t / wait, 0.0, 1.0))
	return 1.0


func _make_crack() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 13.0 + position.y * 7.0)
	_crack = PackedVector2Array()
	var steps := maxi(4, int(length / 34.0))
	var side := dir.orthogonal()
	for i in steps + 1:
		var f := float(i) / float(steps)
		var jitter := 0.0 if i == 0 or i == steps else rng.randf_range(-9.0, 9.0)
		_crack.append(dir * length * f + side * jitter)


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	match kind:
		"strike":
			_draw_strike()
		"spores":
			_draw_mushroom()
		"water":
			_draw_water()
		"lava":
			_draw_lava()
		"firejet":
			_draw_firejet()


func _draw_above() -> void:
	match kind:
		"strike":
			if phase == "warn":
				# The rock, falling for the last moment of the warning.
				var fall := clampf((t - (wait - 0.4)) / 0.4, 0.0, 1.0)
				if fall > 0.0:
					var y := -280.0 * (1.0 - fall)
					var rock := PackedVector2Array()
					for i in 7:
						var a := TAU * float(i) / 7.0
						rock.append(Vector2(cos(a) * radius * 0.42 * (0.85 + 0.15 * float(i % 2)), y + sin(a) * radius * 0.34))
					_above.draw_colored_polygon(rock, Color(0.45, 0.4, 0.36))
					var edge := rock.duplicate()
					edge.append(rock[0])
					_above.draw_polyline(edge, DrawUtil.OUTLINE, 2.0, true)
		"spores":
			if phase == "cloud":
				var r := _cloud_radius()
				var fade := clampf((wait - t) / 0.6, 0.0, 1.0)
				for i in 7:
					var a := TAU * float(i) / 7.0 + _anim * 0.4
					var c := Vector2(cos(a), sin(a) * 0.7) * r * 0.55
					_above.draw_circle(c, r * 0.48, Color(0.62, 0.85, 0.35, 0.16 * fade))
				_above.draw_circle(Vector2.ZERO, r * 0.6, Color(0.7, 0.9, 0.4, 0.18 * fade))
		"lava", "firejet":
			if phase == "burst":
				_draw_flames()


func _draw_strike() -> void:
	if phase == "warn":
		var p := clampf(t / wait, 0.0, 1.0)
		var blink := 0.75 + 0.25 * sin(_anim * 20.0)
		draw_circle(Vector2.ZERO, radius, Color(0.08, 0.04, 0.02, 0.3 + 0.35 * p))
		draw_circle(Vector2.ZERO, radius * p, Color(1.0, 0.3, 0.15, 0.3))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.35, 0.2, blink), 3.0, true)
	elif phase == "debris":
		var a := clampf((wait - t) / 1.0, 0.0, 1.0)
		for i in 5:
			var ang := float(i) * 1.7
			var c := Vector2(cos(ang), sin(ang) * 0.6) * radius * 0.45
			draw_circle(c, 6.0 + float(i % 3) * 2.0, Color(0.42, 0.38, 0.33, a))


func _draw_mushroom() -> void:
	var swell := 0.0
	if phase == "swell":
		swell = clampf(t / wait, 0.0, 1.0)
		# Where the cloud will reach: get out of the ring.
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0.8, 1.0, 0.3, 0.5 + 0.4 * swell), 3.0, true)
		draw_circle(Vector2.ZERO, radius, Color(0.6, 0.9, 0.3, 0.1 + 0.15 * swell))
	else:
		# Always a faint ring and a few drifting spores, so you can tell the
		# poisonous ones from the Grotto's ordinary mushrooms.
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0.75, 1.0, 0.3, 0.16), 2.0, true)
	for i in 4:
		var f := fmod(_anim * 0.35 + float(i) * 0.25, 1.0)
		var sx := sin(float(i) * 2.3 + _anim) * 14.0
		draw_circle(Vector2(sx, -40.0 - 30.0 * f), 2.5, Color(0.8, 1.0, 0.35, 0.8 * (1.0 - f)))
	DrawUtil.shadow(self, Vector2(0.0, 6.0), 22.0)
	draw_rect(Rect2(-6.0, -18.0, 12.0, 22.0), Color(0.92, 0.88, 0.78))
	draw_rect(Rect2(-6.0, -18.0, 12.0, 22.0), DrawUtil.OUTLINE, false, 2.0)
	var cap_r := 24.0 * (1.0 + 0.25 * swell + 0.04 * sin(_anim * (14.0 if swell > 0.0 else 2.0)))
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * float(i) / 16.0
		cap.append(Vector2(cos(a) * cap_r, -16.0 + sin(a) * cap_r * 0.75))
	# Toxic green with dark spots: unlike any of the Grotto's own mushrooms.
	draw_colored_polygon(cap, Color(0.55, 0.78, 0.2).lerp(Color(0.9, 1.0, 0.45), swell * 0.7))
	var edge := cap.duplicate()
	edge.append(cap[0])
	draw_polyline(edge, DrawUtil.OUTLINE, 2.0, true)
	for sp in [Vector2(-9.0, -26.0), Vector2(6.0, -30.0), Vector2(12.0, -21.0), Vector2(-15.0, -19.0)]:
		draw_circle(sp * (cap_r / 24.0) + Vector2(0.0, -16.0 + 16.0 * (cap_r / 24.0)), 3.2, Color(0.3, 0.12, 0.35, 0.9))


func _draw_water() -> void:
	var s := _tide_scale()
	var rx := radius * s
	var ry := radius * squash * s
	if phase == "rising":
		# Where the tide will reach.
		_ellipse(radius * 1.35, radius * squash * 1.35, Color(0.6, 0.85, 1.0, 0.0), Color(0.75, 0.9, 1.0, 0.55 + 0.3 * sin(_anim * 8.0)))
	_ellipse(rx + 6.0, ry + 5.0, Color(0.55, 0.72, 0.62, 0.55), Color(0, 0, 0, 0))
	_ellipse(rx, ry, Color(0.12, 0.32, 0.52, 0.82), Color(0.6, 0.85, 1.0, 0.6))
	_ellipse(rx * 0.62, ry * 0.62, Color(0.08, 0.22, 0.4, 0.55), Color(0, 0, 0, 0))
	for i in 3:
		var ph := fmod(_anim * 0.5 + float(i) / 3.0, 1.0)
		_ellipse(rx * (0.25 + 0.6 * ph), ry * (0.25 + 0.6 * ph), Color(0, 0, 0, 0), Color(0.75, 0.9, 1.0, 0.35 * (1.0 - ph)))


func _ellipse(rx: float, ry: float, fill: Color, line: Color) -> void:
	var pts := PackedVector2Array()
	for i in 36:
		var a := TAU * float(i) / 36.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	if fill.a > 0.0:
		draw_colored_polygon(pts, fill)
	if line.a > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, line, 2.0, true)


func _draw_lava() -> void:
	var glow := 0.25 + 0.1 * sin(_anim * 2.0)
	if phase == "warn":
		glow = 0.6 + 0.4 * sin(_anim * 18.0)
	elif phase == "burst":
		glow = 1.0
	if phase == "warn":
		# The whole width that will erupt.
		_line_band(Color(1.0, 0.45, 0.15, 0.18 + 0.2 * clampf(t / wait, 0.0, 1.0)))
	draw_polyline(_crack, Color(0.12, 0.06, 0.04), 12.0, true)
	draw_polyline(_crack, Color(1.0, 0.4 + 0.3 * glow, 0.1, 0.5 + 0.5 * glow), 5.0 + 3.0 * glow, true)
	if phase == "warn":
		for i in 4:
			var f := fmod(_anim * 1.3 + float(i) * 0.27, 1.0)
			draw_circle(dir * length * (float(i) + 0.5) / 4.0 + Vector2(0.0, -10.0 * f), 3.0 * (1.0 - f) + 1.0, Color(1.0, 0.7, 0.3, 1.0 - f))


func _draw_firejet() -> void:
	if phase == "warn":
		_line_band(Color(1.0, 0.35, 0.2, 0.14 + 0.24 * clampf(t / wait, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
		draw_rect(Rect2(0.0, -width * 0.5, length, width), Color(1.0, 0.4, 0.25, 0.7), false, 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# The vent: an iron grate.
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	draw_rect(Rect2(-14.0, -16.0, 22.0, 32.0), Color(0.22, 0.2, 0.2))
	for i in 3:
		draw_line(Vector2(-12.0 + float(i) * 7.0, -13.0), Vector2(-12.0 + float(i) * 7.0, 13.0), Color(0.55, 0.3, 0.15) if phase != "idle" else Color(0.35, 0.32, 0.3), 2.0)
	draw_rect(Rect2(-14.0, -16.0, 22.0, 32.0), DrawUtil.OUTLINE, false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _line_band(c: Color) -> void:
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	draw_rect(Rect2(0.0, -width * 0.5, length, width), c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_flames() -> void:
	var f := clampf(t / maxf(0.01, wait), 0.0, 1.0)
	var fade := 1.0 - maxf(0.0, f - 0.7) / 0.3
	var count := maxi(5, int(length / 26.0))
	for i in count:
		var along := (float(i) + 0.5) / float(count)
		var flick := 0.75 + 0.25 * sin(_anim * 30.0 + float(i) * 2.1)
		var c := dir * length * along
		var h := width * (0.9 + 0.5 * flick)
		_above.draw_circle(c + Vector2(0.0, -h * 0.3), width * 0.45 * flick, Color(1.0, 0.45, 0.12, 0.75 * fade))
		_above.draw_circle(c + Vector2(0.0, -h * 0.45), width * 0.28 * flick, Color(1.0, 0.85, 0.35, 0.85 * fade))
