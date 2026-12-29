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
## - "spikes": a floor plate; it glows, then spikes shoot up (plates in a row
##   go off one after another, a wave).
## - "thorns": a bramble patch that hurts and slows anyone in it; now and
##   then it grows out (a ring shows how far first).
## - "saw": a saw blade running back and forth along a rail.
## - "sweep": a lens in the middle of the room turning a beam around; the
##   beam shows as a thin line, then flares and hurts.
## - "geyser": bubbles, then a blast of water that throws you off it.
## - "gust": snowstorm or wind across the whole floor: arrows show which way
##   the next gust blows, then it shoves everyone (but the Banner) that way.
##
## [member look] re-themes a kind for a biome: falling icicles, crystal
## shards, lightning, books, mortar bombs, embers or meteors (strikes, see
## DROPS); quicksand, ink, tide or bog pools (water, POOLS); pollen puffballs
## or grave miasma (spores); steam or crystal beams (firejet); void rifts
## (lava); bone spikes (spikes); a snowstorm or plain wind (gust).
##
## With colour-blind-safe warnings on (Settings), every warning (where
## something is about to hurt) is amber with dark stripes, whatever its kind.

const GROUP := "hazards"
## Colour-blind-safe warning colour: amber reads the same for every kind of
## colour blindness, and the stripes don't depend on colour at all.
const CB_WARN := Color(1.0, 0.69, 0.0)
## Falling things: size range, warning time and the colour they burst in.
const DROPS := {
	"": {"r": [42.0, 56.0], "warn": 1.1, "color": Color(0.62, 0.55, 0.45)},
	"icicle": {"r": [38.0, 50.0], "warn": 1.0, "color": Color(0.75, 0.9, 1.0)},
	"shard": {"r": [40.0, 54.0], "warn": 1.0, "color": Color(0.72, 0.58, 1.0)},
	"bolt": {"r": [46.0, 60.0], "warn": 0.95, "color": Color(1.0, 0.95, 0.55)},
	"book": {"r": [36.0, 48.0], "warn": 1.0, "color": Color(0.62, 0.42, 0.26)},
	"bomb": {"r": [70.0, 86.0], "warn": 1.4, "color": Color(1.0, 0.55, 0.2)},
	"ember": {"r": [40.0, 54.0], "warn": 1.0, "color": Color(1.0, 0.5, 0.15)},
	"meteor": {"r": [84.0, 104.0], "warn": 1.6, "color": Color(1.0, 0.45, 0.2)},
}
## Pools: rim, water, edge line, deep middle, ripples.
const POOLS := {
	"": [Color(0.55, 0.72, 0.62, 0.55), Color(0.12, 0.32, 0.52, 0.82), Color(0.6, 0.85, 1.0, 0.6), Color(0.08, 0.22, 0.4, 0.55), Color(0.75, 0.9, 1.0)],
	"quicksand": [Color(0.62, 0.5, 0.3, 0.5), Color(0.74, 0.6, 0.38, 0.9), Color(0.92, 0.82, 0.58, 0.7), Color(0.58, 0.44, 0.26, 0.6), Color(0.95, 0.88, 0.66)],
	"ink": [Color(0.2, 0.2, 0.3, 0.5), Color(0.07, 0.07, 0.14, 0.9), Color(0.45, 0.45, 0.8, 0.6), Color(0.02, 0.02, 0.06, 0.6), Color(0.55, 0.55, 0.9)],
	"tide": [Color(0.85, 0.85, 0.7, 0.55), Color(0.1, 0.42, 0.55, 0.82), Color(0.75, 0.95, 1.0, 0.7), Color(0.05, 0.28, 0.42, 0.55), Color(0.9, 1.0, 1.0)],
	"bog": [Color(0.32, 0.36, 0.18, 0.55), Color(0.26, 0.3, 0.14, 0.88), Color(0.62, 0.72, 0.36, 0.6), Color(0.16, 0.2, 0.08, 0.6), Color(0.7, 0.8, 0.4)],
}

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
## How it looks for its biome (see the notes at the top).
var look := ""
## Spike plates: one full cycle; plates in a row share it, offset into a wave.
var period := 3.2
## Saw blades: speed along the rail. Sweeping beams: turn speed (radians/s)
## and where the beam points.
var speed := 180.0
var spin := 0.55
var angle := 0.0
## Gusts: which way this one blows.
var wind := Vector2.RIGHT
var _along := 0.0
var _cool := {}
## Sprite look: the lava or rift crack as pixel art (built the first time
## it is drawn): dark crust, and a glow drawn tinted on top.
var _crack_rock: Texture2D = null
var _crack_glow: Texture2D = null
var _crack_box := Rect2()
static var _pool_tex := {}


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()
	z_index = -6
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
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
			wait = float(DROPS.get(look, DROPS[""])["warn"])
		"rockfall":
			phase = "idle"
			wait = 3.0
		"spores", "lava", "firejet":
			phase = "idle"
			wait = _rng.randf_range(1.5, 3.5)
		"water":
			phase = "calm"
			wait = _rng.randf_range(5.0, 8.0)
		"spikes":
			# TowerHazards sets the first wait, so a row goes off as a wave.
			phase = "idle"
		"thorns":
			phase = "rest"
			wait = _rng.randf_range(3.0, 6.0)
		"saw":
			phase = "run"
			_along = _rng.randf()
		"sweep":
			phase = "rest"
			wait = _rng.randf_range(1.5, 3.0)
			angle = _rng.randf() * TAU
		"geyser":
			phase = "idle"
			wait = _rng.randf_range(1.5, 4.0)
		"gust":
			phase = "idle"
			wait = _rng.randf_range(3.0, 6.0)
	if kind == "lava":
		_make_crack()


## The warning colour: [param c], or amber when colour-blind-safe warnings
## are on (keeping [param c]'s alpha).
static func warn_color(c: Color) -> Color:
	if Settings.cb_warnings:
		return Color(CB_WARN.r, CB_WARN.g, CB_WARN.b, c.a)
	return c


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
		"spikes":
			return phase == "warn" or phase == "up"
		"thorns", "saw":
			return true
		"sweep":
			return phase == "charge" or phase == "fire"
		"geyser":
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
		"spikes":
			return absf(local.x) <= radius + extra and absf(local.y) <= radius + extra
		"thorns":
			return local.length() <= _thorn_radius() + extra
		"geyser":
			return local.length() <= radius + extra
		"saw":
			return (local - _blade()).length() <= radius + extra
		"sweep":
			var d := Vector2.from_angle(angle)
			var on := local.dot(d)
			if on < 0.0 or on > length:
				return false
			return (local - d * on).length() <= width * 0.5 + extra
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
	if kind == "saw":
		var from_blade := local - _blade()
		return from_blade.normalized() if from_blade.length() > 0.5 else dir.orthogonal()
	if kind == "sweep":
		var d := Vector2.from_angle(angle)
		var side := local - d * clampf(local.dot(d), 0.0, length)
		return side.normalized() if side.length() > 0.5 else d.orthogonal()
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
		"spikes":
			_tick_spikes()
		"thorns":
			_tick_thorns(delta)
		"saw":
			_tick_saw(delta)
		"sweep":
			_tick_sweep(delta)
		"geyser":
			_tick_geyser()
		"gust":
			_tick_gust(delta)
	queue_redraw()
	_above.queue_redraw()


func _next(p: String, seconds: float) -> void:
	phase = p
	t = 0.0
	wait = seconds


func _tick_strike() -> void:
	if phase == "warn" and t >= wait:
		var big := look == "bomb" or look == "meteor"
		var tint: Color = DROPS.get(look, DROPS[""])["color"]
		_hurt_inside(0.0, tint.lightened(0.2), 320.0 if big else 260.0, true)
		_light_barrels(radius + 20.0)
		Fx.burst(global_position, tint, radius * 1.2, 0.35)
		Fx.shake(4.0 if big else 2.0)
		if look == "bolt":
			Sfx.play("crit", 0.1, -2.0, 1.6)
		elif big:
			Sfx.play("crit", 0.05, 0.0, 0.5)
		else:
			Sfx.play("hit", 0.05, -2.0, 0.55)
		_next("debris", 3.0)
	elif phase == "debris" and t >= wait:
		queue_free()


func _tick_rockfall() -> void:
	if t < wait or _map_cleared():
		return
	t = 0.0
	# Bombs and meteors are bigger, so they come less often.
	wait = lerpf(4.4, 2.4, ramp) * _rng.randf_range(0.85, 1.15) * (1.6 if look == "bomb" or look == "meteor" else 1.0)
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
		s.look = look
		var size: Array = DROPS.get(look, DROPS[""])["r"]
		s.radius = _rng.randf_range(float(size[0]), float(size[1]))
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


func _tick_spikes() -> void:
	match phase:
		"idle":
			if t >= wait and not _map_cleared():
				_next("warn", 0.8)
		"warn":
			if t >= wait:
				_hit.clear()
				Sfx.play("swing", 0.1, -8.0, 0.6)
				_next("up", 0.55)
		"up":
			_hurt_inside(0.0, Color(0.92, 0.88, 0.78), 140.0, true)
			if t >= wait:
				_next("idle", maxf(0.4, period - 1.35))


func _tick_thorns(delta: float) -> void:
	match phase:
		"rest":
			if t >= wait and not _map_cleared():
				_next("grow", 1.2)
		"grow":
			if t >= wait:
				Sfx.play("swing", 0.1, -6.0, 0.45)
				_next("grown", lerpf(3.0, 5.0, ramp))
		"grown":
			if t >= wait:
				_next("shrink", 1.0)
		"shrink":
			if t >= wait:
				_next("rest", lerpf(7.0, 4.0, ramp) * _rng.randf_range(0.8, 1.2))
	_tick_touch(delta, 0.6, Color(0.6, 0.85, 0.35))
	for n in everyone(get_tree()):
		var e := n as Entity
		if e != null and not e.is_dead and contains(e.global_position, e.radius * 0.3):
			e.apply_slow(0.2, 0.6)


## Everyone touching it loses a little every [param every] seconds.
func _tick_touch(delta: float, every: float, color: Color) -> void:
	for n in everyone(get_tree()):
		var e := n as Entity
		if e == null or e.is_dead or not contains(e.global_position, e.radius * 0.3):
			continue
		var id := e.get_instance_id()
		_ticks[id] = float(_ticks.get(id, 0.0)) - delta
		if float(_ticks[id]) <= 0.0:
			_ticks[id] = every
			hurt(e, share_you, share_monster, color, Vector2.ZERO, false)


func _thorn_radius() -> float:
	match phase:
		"grown":
			return radius * 1.45
		"shrink":
			return lerpf(radius * 1.45, radius, clampf(t / maxf(0.01, wait), 0.0, 1.0))
	return radius


## Where the saw blade is now (from this node, along the rail and back).
func _blade() -> Vector2:
	return dir * length * pingpong(_along, 1.0)


func _tick_saw(delta: float) -> void:
	if not _map_cleared():
		_along += delta * speed / maxf(40.0, length)
	for id in _cool.keys():
		_cool[id] = float(_cool[id]) - delta
	var blade := global_position + _blade()
	for n in everyone(get_tree()):
		var e := n as Entity
		if e == null or e.is_dead:
			continue
		var eid := e.get_instance_id()
		if float(_cool.get(eid, 0.0)) > 0.0:
			continue
		if e.global_position.distance_to(blade) <= radius + e.radius * 0.5:
			var got := hurt(e, share_you, share_monster, Color(0.85, 0.85, 0.92), (e.global_position - blade).normalized() * 220.0)
			_cool[eid] = 0.8 if got else 0.3


func _tick_sweep(delta: float) -> void:
	if _map_cleared():
		phase = "rest"
		return
	angle = wrapf(angle + spin * delta, 0.0, TAU)
	match phase:
		"rest":
			if t >= wait:
				_next("charge", 1.3)
		"charge":
			if t >= wait:
				_cool.clear()
				Sfx.play("magic", 0.1, -3.0, 0.8)
				_next("fire", lerpf(2.5, 4.0, ramp))
		"fire":
			for id in _cool.keys():
				_cool[id] = float(_cool[id]) - delta
			for n in everyone(get_tree()):
				var e := n as Entity
				if e == null or e.is_dead or float(_cool.get(e.get_instance_id(), 0.0)) > 0.0:
					continue
				if contains(e.global_position, e.radius * 0.4):
					var got := hurt(e, share_you, share_monster, Color(0.78, 0.86, 1.0), away(e.global_position, e.radius) * 160.0)
					_cool[e.get_instance_id()] = 0.9 if got else 0.3
			if t >= wait:
				_next("rest", lerpf(3.2, 1.8, ramp) * _rng.randf_range(0.85, 1.2))


func _tick_geyser() -> void:
	match phase:
		"idle":
			if t >= wait and not _map_cleared():
				_next("warn", 1.0)
		"warn":
			if t >= wait:
				_hit.clear()
				Sfx.play("pop", 0.1, -2.0, 0.45)
				Fx.burst(global_position, Color(0.72, 0.9, 1.0), radius * 1.1, 0.4)
				_next("burst", 0.5)
		"burst":
			_hurt_inside(0.0, Color(0.62, 0.86, 1.0), 300.0, true)
			if t >= wait:
				_next("idle", lerpf(4.2, 2.6, ramp) * _rng.randf_range(0.8, 1.25))


func _tick_gust(delta: float) -> void:
	match phase:
		"idle":
			if t >= wait and not _map_cleared():
				wind = Vector2.from_angle(float(_rng.randi_range(0, 7)) * TAU / 8.0)
				_next("warn", 1.6)
		"warn":
			if t >= wait:
				Sfx.play("dodge", 0.1, -1.0, 0.5)
				_next("blow", lerpf(2.5, 3.5, ramp))
		"blow":
			# Shoves everyone downwind (the Banner holds its ground).
			var strength := lerpf(115.0, 165.0, ramp)
			for n in everyone(get_tree()):
				var e := n as Entity
				if e == null or e.is_dead or e is Rival:
					continue
				e.knock_velocity = e.knock_velocity.move_toward(wind * strength, 2600.0 * delta)
				if look == "snow" and e is Player:
					e.apply_slow(0.2, 0.85)
			if t >= wait:
				_next("idle", lerpf(7.5, 4.5, ramp) * _rng.randf_range(0.85, 1.2))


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
			match look:
				"pollen":
					_draw_flower()
				"miasma":
					_draw_grave()
				_:
					_draw_mushroom()
		"water":
			_draw_water()
		"lava":
			_draw_lava()
		"firejet":
			_draw_firejet()
		"spikes":
			_draw_spikes()
		"thorns":
			_draw_thorns()
		"saw":
			_draw_rail()
		"sweep":
			_draw_lens()
		"geyser":
			_draw_geyser()


func _draw_above() -> void:
	match kind:
		"strike":
			if phase == "warn":
				# What's falling, for the last moment of the warning.
				var fall := clampf((t - (wait - 0.4)) / 0.4, 0.0, 1.0)
				if fall > 0.0:
					_draw_drop(fall)
			elif phase == "debris" and look == "bolt" and t < 0.22:
				_draw_bolt(1.0 - t / 0.22)
		"spores":
			if phase == "cloud":
				var r := _cloud_radius()
				var fade := clampf((wait - t) / 0.6, 0.0, 1.0)
				var col := _cloud_color()
				for i in 7:
					var a := TAU * float(i) / 7.0 + _anim * 0.4
					var c := Vector2(cos(a), sin(a) * 0.7) * r * 0.55
					_above.draw_circle(c, r * 0.48, Color(col.r, col.g, col.b, 0.16 * fade))
				_above.draw_circle(Vector2.ZERO, r * 0.6, Color(col.r, col.g, col.b, 0.2 * fade))
		"lava", "firejet":
			if phase == "burst":
				if look == "steam":
					_draw_steam()
				elif look == "beam":
					_draw_beam(Vector2.ZERO, dir, length, width, clampf(t / maxf(0.01, wait), 0.0, 1.0))
				else:
					_draw_flames()
		"spikes":
			if phase == "up":
				_draw_spike_tips(clampf(t / 0.08, 0.0, 1.0))
		"saw":
			_draw_blade()
		"sweep":
			_draw_sweep_beam()
		"geyser":
			if phase == "burst":
				_draw_column()
		"gust":
			_draw_gust()


# ---- warnings: stripes for colour-blind-safe mode

const HATCH := Color(0.1, 0.06, 0.0, 0.45)


## Dark diagonal stripes across a warning circle (colour-blind-safe mode).
static func hatch_circle(c: CanvasItem, center: Vector2, r: float) -> void:
	if not Settings.cb_warnings or r <= 4.0:
		return
	var n := Vector2(0.7071, 0.7071)
	var along := Vector2(-0.7071, 0.7071)
	var o := -r + 6.0
	while o < r:
		var half := sqrt(maxf(0.0, r * r - o * o))
		c.draw_line(center + n * o - along * half, center + n * o + along * half, HATCH, 3.0)
		o += 13.0


## The same across a rectangle (in the current drawing transform).
static func hatch_rect(c: CanvasItem, r: Rect2) -> void:
	if not Settings.cb_warnings:
		return
	var h := r.size.y
	var s := r.position.x - h
	while s < r.end.x:
		var a := Vector2(s, r.position.y)
		var b := Vector2(s + h, r.end.y)
		if a.x < r.position.x:
			a = Vector2(r.position.x, r.position.y + (r.position.x - a.x))
		if b.x > r.end.x:
			b = Vector2(r.end.x, r.end.y - (b.x - r.end.x))
		if a.x <= b.x:
			c.draw_line(a, b, HATCH, 3.0)
		s += 13.0


## A band along [member dir] (lines: lava, jets): the warning's area.
func _line_band(c: Color) -> void:
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	var r := Rect2(0.0, -width * 0.5, length, width)
	draw_rect(r, warn_color(c))
	hatch_rect(self, r)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---- falling things (rocks, icicles, shards, lightning, books, bombs, embers, meteors)

func _draw_strike() -> void:
	if phase == "warn":
		var p := clampf(t / wait, 0.0, 1.0)
		var blink := 0.75 + 0.25 * sin(_anim * 20.0)
		draw_circle(Vector2.ZERO, radius, Color(0.08, 0.04, 0.02, 0.3 + 0.35 * p))
		draw_circle(Vector2.ZERO, radius * p, warn_color(Color(1.0, 0.3, 0.15, 0.3)))
		hatch_circle(self, Vector2.ZERO, radius)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, warn_color(Color(1.0, 0.35, 0.2, blink)), 3.0, true)
		if look == "bolt":
			# Sparks crackling round the ring.
			for i in 5:
				var a := _anim * 3.0 + float(i) * TAU / 5.0
				var at := Vector2.from_angle(a) * radius
				draw_line(at, at + Vector2.from_angle(a + 1.2) * 9.0, Color(1.0, 1.0, 0.6, blink), 2.0)
	elif phase == "debris":
		var a := clampf((wait - t) / 1.0, 0.0, 1.0)
		if look == "bolt" or look == "bomb" or look == "meteor":
			# A scorch mark.
			draw_circle(Vector2.ZERO, radius * 0.7, Color(0.08, 0.06, 0.05, 0.5 * a))
			if look == "meteor":
				draw_circle(Vector2.ZERO, radius * 0.35, Color(1.0, 0.45, 0.15, 0.6 * a))
			return
		var tint: Color = DROPS.get(look, DROPS[""])["color"]
		for i in 5:
			var ang := float(i) * 1.7
			var c := Vector2(cos(ang), sin(ang) * 0.6) * radius * 0.45
			if PropSprites.on():
				TrapSprites.draw(self, "rubble_%d" % (i % 3), c, (12.0 + 4.0 * float(i % 3)) / TrapSprites.size("rubble_0").x, i % 2 == 1, Color(tint.r * 0.9, tint.g * 0.9, tint.b * 0.9, a), 0.0, true)
				continue
			draw_circle(c, 6.0 + float(i % 3) * 2.0, Color(tint.r * 0.8, tint.g * 0.8, tint.b * 0.8, a))


func _draw_drop(fall: float) -> void:
	var y := -280.0 * (1.0 - fall)
	var r := radius
	if PropSprites.on() and _draw_drop_sprite(fall, y, r):
		return
	match look:
		"bolt":
			return
		"icicle":
			var ice := PackedVector2Array([Vector2(-r * 0.17, y - r * 0.95), Vector2(r * 0.17, y - r * 0.95), Vector2(0.0, y + r * 0.3)])
			_poly(ice, Color(0.82, 0.94, 1.0))
			_above.draw_line(Vector2(-r * 0.05, y - r * 0.8), Vector2(0.0, y), Color(1.0, 1.0, 1.0, 0.8), 2.0)
		"shard":
			var sh := PackedVector2Array([Vector2(0.0, y - r * 0.7), Vector2(r * 0.24, y - r * 0.12), Vector2(0.0, y + r * 0.35), Vector2(-r * 0.24, y - r * 0.12)])
			_poly(sh, Color(0.72, 0.58, 1.0))
			_above.draw_line(Vector2(0.0, y - r * 0.6), Vector2(0.0, y + r * 0.25), Color(0.95, 0.9, 1.0, 0.8), 2.0)
		"book":
			var spin := fall * 4.0
			var corners: Array = [Vector2(-1.0, -0.7), Vector2(1.0, -0.7), Vector2(1.0, 0.7), Vector2(-1.0, 0.7)]
			var bk := PackedVector2Array()
			for c in corners:
				bk.append(Vector2(0.0, y) + (c as Vector2).rotated(spin) * r * 0.32)
			_poly(bk, Color(0.55, 0.22, 0.2))
			_above.draw_line(Vector2(0.0, y) + Vector2(-0.8, 0.55).rotated(spin) * r * 0.32, Vector2(0.0, y) + Vector2(0.8, 0.55).rotated(spin) * r * 0.32, Color(0.95, 0.9, 0.78), 4.0)
		"bomb":
			# Lobbed in from the side.
			var at := Vector2(140.0 * (1.0 - fall), y)
			_above.draw_circle(at, r * 0.26, Color(0.14, 0.13, 0.15))
			_above.draw_arc(at, r * 0.26, 0.0, TAU, 20, DrawUtil.OUTLINE, 2.0, true)
			_above.draw_line(at + Vector2(0.0, -r * 0.26), at + Vector2(6.0, -r * 0.26 - 9.0), Color(0.6, 0.45, 0.3), 2.0)
			_above.draw_circle(at + Vector2(6.0, -r * 0.26 - 10.0), 4.0 + 2.0 * sin(_anim * 30.0), Color(1.0, 0.8, 0.3))
		"ember":
			_above.draw_circle(Vector2(0.0, y - 18.0), r * 0.16, Color(1.0, 0.55, 0.2, 0.4))
			_poly(_blob(Vector2(0.0, y), r * 0.3), Color(0.95, 0.38, 0.12))
			_above.draw_circle(Vector2(0.0, y), r * 0.14, Color(1.0, 0.85, 0.4))
		"meteor":
			var at := Vector2(260.0, -340.0) * (1.0 - fall)
			for i in 5:
				var f := float(i) / 5.0
				_above.draw_circle(at + Vector2(30.0, -40.0) * f * 2.0, r * 0.38 * (1.0 - f * 0.7), Color(1.0, 0.5 + 0.3 * f, 0.15, 0.55 * (1.0 - f)))
			_poly(_blob(at, r * 0.42), Color(0.45, 0.3, 0.25))
			_above.draw_circle(at + Vector2(-r * 0.1, -r * 0.1), r * 0.14, Color(1.0, 0.6, 0.25, 0.8))
		_:
			_poly(_blob(Vector2(0.0, y), r * 0.42), Color(0.45, 0.4, 0.36))


## The sprite look's falling things; false for lightning (drawn as before).
func _draw_drop_sprite(fall: float, y: float, r: float) -> bool:
	match look:
		"bolt":
			return false
		"icicle":
			TrapSprites.draw(_above, "icicle", Vector2(0.0, y + r * 0.3), r * 1.25 / TrapSprites.size("icicle").y)
		"shard":
			TrapSprites.draw(_above, "shard", Vector2(0.0, y + r * 0.35), r * 1.05 / TrapSprites.size("shard").y)
		"book":
			TrapSprites.draw(_above, "book", Vector2(0.0, y), r * 0.7 / TrapSprites.size("book").x, false, Color.WHITE, fall * 4.0, true)
		"bomb":
			var at := Vector2(140.0 * (1.0 - fall), y)
			TrapSprites.draw(_above, "bomb", at, r * 0.62 / TrapSprites.size("bomb").x, false, Color.WHITE, 0.0, true)
			_above.draw_circle(at + Vector2(r * 0.17, -r * 0.3), 3.0 + 2.0 * sin(_anim * 30.0), Color(1.0, 0.8, 0.3))
		"ember":
			_above.draw_circle(Vector2(0.0, y - 18.0), r * 0.16, Color(1.0, 0.55, 0.2, 0.4))
			TrapSprites.draw(_above, "ember", Vector2(0.0, y), r * 0.66 / TrapSprites.size("ember").x, false, Color.WHITE, 0.0, true)
		"meteor":
			var at2 := Vector2(260.0, -340.0) * (1.0 - fall)
			for i in 5:
				var f := float(i) / 5.0
				_above.draw_circle(at2 + Vector2(30.0, -40.0) * f * 2.0, r * 0.38 * (1.0 - f * 0.7), Color(1.0, 0.5 + 0.3 * f, 0.15, 0.55 * (1.0 - f)))
			TrapSprites.draw(_above, "meteor", at2, r * 0.95 / TrapSprites.size("meteor").x, false, Color.WHITE, 0.0, true)
		_:
			TrapSprites.draw(_above, "rock", Vector2(0.0, y), r * 0.92 / TrapSprites.size("rock").x, false, Color.WHITE, fall * 1.5, true)
	return true


## A lumpy round shape (rocks, embers, meteors).
func _blob(at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 7:
		var a := TAU * float(i) / 7.0
		pts.append(at + Vector2(cos(a) * r * (0.85 + 0.15 * float(i % 2)), sin(a) * r * 0.8))
	return pts


## A filled shape with the game's dark outline, drawn above the monsters.
func _poly(pts: PackedVector2Array, fill: Color) -> void:
	_above.draw_colored_polygon(pts, fill)
	var edge := pts.duplicate()
	edge.append(pts[0])
	_above.draw_polyline(edge, DrawUtil.OUTLINE, 2.0, true)


func _draw_bolt(f: float) -> void:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 3.0 + position.y)
	for i in 8:
		var k := float(i) / 7.0
		pts.append(Vector2(0.0 if i == 0 or i == 7 else rng.randf_range(-22.0, 22.0), -360.0 * (1.0 - k)))
	_above.draw_polyline(pts, Color(1.0, 1.0, 0.75, 0.35 * f), 16.0, true)
	_above.draw_polyline(pts, Color(1.0, 1.0, 0.9, f), 5.0, true)
	_above.draw_circle(Vector2.ZERO, radius * 0.8 * f, Color(1.0, 1.0, 0.8, 0.35 * f))


# ---- clouds (poison mushrooms, pollen puffballs, grave miasma)

func _cloud_color() -> Color:
	match look:
		"pollen":
			return Color(1.0, 0.9, 0.38)
		"miasma":
			return Color(0.62, 0.5, 0.82)
	return Color(0.65, 0.88, 0.36)


## The ring where its cloud will reach: strong while it swells, faint the
## rest of the time (so you can tell the dangerous ones from scenery).
func _draw_cloud_ring() -> float:
	var col := _cloud_color()
	if phase == "swell":
		var swell := clampf(t / wait, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, warn_color(Color(col.r, col.g, col.b, 0.1 + 0.15 * swell)))
		hatch_circle(self, Vector2.ZERO, radius)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, warn_color(Color(col.r, col.g, col.b, 0.5 + 0.4 * swell)), 3.0, true)
		return swell
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.16), 2.0, true)
	return 0.0


func _drift(at: Vector2, col: Color) -> void:
	for i in 4:
		var f := fmod(_anim * 0.35 + float(i) * 0.25, 1.0)
		var sx := sin(float(i) * 2.3 + _anim) * 14.0
		draw_circle(at + Vector2(sx, -30.0 * f), 2.5, Color(col.r, col.g, col.b, 0.8 * (1.0 - f)))


func _draw_mushroom() -> void:
	var swell := _draw_cloud_ring()
	_drift(Vector2(0.0, -40.0), Color(0.8, 1.0, 0.35))
	DrawUtil.shadow(self, Vector2(0.0, 6.0), 22.0)
	if PropSprites.on():
		TrapSprites.draw(self, "mushroom", Vector2(0.0, 6.0), _swell_scale(swell), false, _swell_tint(swell))
		return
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


## Thorn Maze: a puffball flower that bursts into stinging pollen.
func _draw_flower() -> void:
	var swell := _draw_cloud_ring()
	_drift(Vector2(0.0, -44.0), Color(1.0, 0.95, 0.5))
	DrawUtil.shadow(self, Vector2(0.0, 6.0), 18.0)
	if PropSprites.on():
		TrapSprites.draw(self, "puffball", Vector2(0.0, 6.0), _swell_scale(swell) * 1.05, false, _swell_tint(swell))
		return
	draw_line(Vector2(0.0, 4.0), Vector2(0.0, -20.0), Color(0.3, 0.55, 0.22), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -6.0), Vector2(-16.0, -14.0), Vector2(-4.0, -2.0)]), Color(0.35, 0.62, 0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -10.0), Vector2(15.0, -18.0), Vector2(4.0, -5.0)]), Color(0.35, 0.62, 0.25))
	var pr := 18.0 * (1.0 + 0.3 * swell + 0.04 * sin(_anim * (14.0 if swell > 0.0 else 2.0)))
	var head := Vector2(0.0, -24.0)
	for i in 10:
		var a := TAU * float(i) / 10.0 + _anim * 0.2
		draw_circle(head + Vector2.from_angle(a) * pr * 0.75, pr * 0.32, Color(1.0, 0.85, 0.3).lerp(Color(1.0, 0.95, 0.6), swell))
	draw_circle(head, pr * 0.55, Color(0.95, 0.7, 0.2))
	draw_arc(head, pr * 0.55, 0.0, TAU, 20, DrawUtil.OUTLINE, 2.0, true)
	for i in 5:
		draw_circle(head + Vector2.from_angle(float(i) * 1.3) * pr * 0.25, 2.0, Color(0.55, 0.35, 0.1))


## Sprite look: a cap or puffball swelling before it bursts.
func _swell_scale(swell: float) -> float:
	return 1.0 + 0.25 * swell + 0.04 * sin(_anim * (14.0 if swell > 0.0 else 2.0))


func _swell_tint(swell: float) -> Color:
	return Color.WHITE.lerp(Color(1.35, 1.35, 1.15), swell * 0.6)


## Bone Catacombs: an old grave breathing poison mist.
func _draw_grave() -> void:
	var swell := _draw_cloud_ring()
	_drift(Vector2(0.0, -46.0), Color(0.75, 0.65, 0.95))
	DrawUtil.shadow(self, Vector2(0.0, 6.0), 24.0)
	var shake := Vector2(sin(_anim * 40.0) * 1.5 * swell, 0.0)
	if PropSprites.on():
		TrapSprites.draw(self, "grave", Vector2(0.0, 7.0) + shake)
		if swell > 0.0:
			draw_circle(Vector2(0.0, -10.0), 10.0 + 8.0 * swell, Color(0.62, 0.5, 0.82, 0.3 * swell))
		return
	var slab := PackedVector2Array()
	slab.append(Vector2(-16.0, 4.0) + shake)
	slab.append(Vector2(16.0, 4.0) + shake)
	for i in 9:
		var a := float(i) / 8.0 * PI
		slab.append(Vector2(cos(a) * 16.0, -30.0 - sin(a) * 12.0) + shake)
	draw_colored_polygon(slab, Color(0.56, 0.56, 0.62))
	var edge := slab.duplicate()
	edge.append(slab[0])
	draw_polyline(edge, DrawUtil.OUTLINE, 2.0, true)
	draw_polyline(PackedVector2Array([Vector2(-4.0, -34.0), Vector2(2.0, -24.0), Vector2(-3.0, -14.0), Vector2(3.0, -4.0)]) , Color(0.3, 0.3, 0.36), 2.0, true)
	draw_circle(Vector2(-9.0, 0.0), 5.0, Color(0.35, 0.5, 0.3, 0.8))
	if swell > 0.0:
		draw_circle(Vector2(0.0, -10.0), 10.0 + 8.0 * swell, Color(0.62, 0.5, 0.82, 0.3 * swell))


# ---- pools (water, quicksand, ink, tide, bog)

func _draw_water() -> void:
	var pal: Array = POOLS.get(look, POOLS[""])
	var s := _tide_scale()
	var rx := radius * s
	var ry := radius * squash * s
	if phase == "rising":
		# Where the tide will reach.
		var ripple: Color = pal[4]
		_ellipse(radius * 1.35, radius * squash * 1.35, Color(0, 0, 0, 0), warn_color(Color(ripple.r, ripple.g, ripple.b, 0.55 + 0.3 * sin(_anim * 8.0))))
		if Settings.cb_warnings:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, squash))
			hatch_circle(self, Vector2.ZERO, radius * 1.35)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if PropSprites.on():
		_draw_pool_sprite(pal, rx, ry)
	else:
		_ellipse(rx + 6.0, ry + 5.0, pal[0], Color(0, 0, 0, 0))
		_ellipse(rx, ry, pal[1], pal[2])
		_ellipse(rx * 0.62, ry * 0.62, pal[3], Color(0, 0, 0, 0))
	var rip: Color = pal[4]
	for i in 3:
		var ph := fmod(_anim * (0.25 if look == "quicksand" else 0.5) + float(i) / 3.0, 1.0)
		_ellipse(rx * (0.25 + 0.6 * ph), ry * (0.25 + 0.6 * ph), Color(0, 0, 0, 0), Color(rip.r, rip.g, rip.b, 0.35 * (1.0 - ph)))
	if look == "bog":
		for i in 3:
			var f := fmod(_anim * 0.6 + float(i) * 0.33, 1.0)
			draw_circle(Vector2(cos(float(i) * 2.1) * rx * 0.4, sin(float(i) * 2.1) * ry * 0.4), 3.0 + 5.0 * f, Color(0.6, 0.7, 0.35, 0.6 * (1.0 - f)))


## Sprite look: the pool's pixel texture, drifting slowly (water and tide
## flow, the rest barely move), darker in the deep middle, with pebbles
## round the shore.
func _draw_pool_sprite(pal: Array, rx: float, ry: float) -> void:
	var key := look if look != "" else "water"
	if not _pool_tex.has(key):
		_pool_tex[key] = load("res://assets/sprites/tiles/pool_%s.png" % key) as Texture2D
	var tex: Texture2D = _pool_tex[key]
	if tex == null:
		_ellipse(rx, ry, pal[1], pal[2])
		return
	_ellipse(rx + 6.0, ry + 5.0, pal[0], Color(0, 0, 0, 0))
	var drift := Vector2(_anim * 7.0, _anim * 2.5) if key == "water" or key == "tide" else Vector2(_anim * 1.5, _anim * 0.6)
	var span := tex.get_size() * TrapSprites.SCALE
	for layer in [[1.0, Color.WHITE], [0.62, Color(0.72, 0.72, 0.8)]]:
		var k: float = layer[0]
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 48:
			var a := TAU * float(i) / 48.0
			var pt := Vector2(cos(a) * rx * k, sin(a) * ry * k)
			pts.append(pt)
			uvs.append((pt + global_position + drift * (1.0 if k == 1.0 else 0.6)) / span)
		draw_colored_polygon(pts, layer[1], uvs, tex)
	_ellipse(rx, ry, Color(0, 0, 0, 0), pal[2])
	# Pebbles round the shore.
	var rim: Color = pal[0]
	var stone := Color(rim.r, rim.g, rim.b, 1.0).lightened(0.25)
	var count := int(TAU * (rx + ry) * 0.5 / 24.0)
	for i in count:
		var a2 := TAU * (float(i) + 0.3 * float(i % 3)) / float(count)
		var at := Vector2(cos(a2) * (rx + 3.0), sin(a2) * (ry + 2.5))
		TrapSprites.draw(self, "rubble_%d" % (i % 3), at, 1.0 + 0.25 * float(i % 2), i % 2 == 0, stone, 0.0, true)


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


# ---- lines (lava, void rifts, fire jets, steam vents, crystal beams)

func _draw_lava() -> void:
	var rift := look == "rift"
	var glow := 0.25 + 0.1 * sin(_anim * 2.0)
	if phase == "warn":
		glow = 0.6 + 0.4 * sin(_anim * 18.0)
	elif phase == "burst":
		glow = 1.0
	if phase == "warn":
		# The whole width that will erupt.
		_line_band(Color(0.8, 0.4, 1.0, 0.18 + 0.2 * clampf(t / wait, 0.0, 1.0)) if rift else Color(1.0, 0.45, 0.15, 0.18 + 0.2 * clampf(t / wait, 0.0, 1.0)))
	var hot := Color(0.7, 0.3 + 0.2 * glow, 1.0, 0.5 + 0.5 * glow) if rift else Color(1.0, 0.4 + 0.3 * glow, 0.1, 0.5 + 0.5 * glow)
	if PropSprites.on():
		if _crack_rock == null:
			_build_crack_textures(rift)
		draw_texture_rect(_crack_rock, _crack_box, false)
		draw_texture_rect(_crack_glow, _crack_box, false, Color(hot.r * (0.8 + 0.4 * glow), hot.g * (0.8 + 0.4 * glow), hot.b, 0.45 + 0.55 * glow))
	else:
		draw_polyline(_crack, Color(0.06, 0.02, 0.1) if rift else Color(0.12, 0.06, 0.04), 12.0, true)
		draw_polyline(_crack, hot, 5.0 + 3.0 * glow, true)
	if phase == "warn":
		for i in 4:
			var f := fmod(_anim * 1.3 + float(i) * 0.27, 1.0)
			draw_circle(dir * length * (float(i) + 0.5) / 4.0 + Vector2(0.0, -10.0 * f), 3.0 * (1.0 - f) + 1.0, Color(0.9, 0.7, 1.0, 1.0 - f) if rift else Color(1.0, 0.7, 0.3, 1.0 - f))


## The crack as pixel art, one art pixel 0.9 world pixels (stored 2x like
## every sprite): a jagged dark crust with a glowing seam down the middle.
func _build_crack_textures(rift: bool) -> void:
	var px := 0.9
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in _crack:
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2(9.0, 9.0)
	hi += Vector2(9.0, 9.0)
	var w := int(ceilf((hi.x - lo.x) / px))
	var h := int(ceilf((hi.y - lo.y) / px))
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	dist.fill(99.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 5.0 + position.y * 11.0)
	for i in range(_crack.size() - 1):
		var a := (_crack[i] - lo) / px
		var b := (_crack[i + 1] - lo) / px
		var n := int(a.distance_to(b)) + 1
		for k in n + 1:
			var c := a.lerp(b, float(k) / float(n))
			var wid := rng.randf_range(0.8, 1.25)
			for dy in range(-6, 7):
				for dx in range(-6, 7):
					var x := int(c.x) + dx
					var y := int(c.y) + dy
					if x < 0 or y < 0 or x >= w or y >= h:
						continue
					var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(c) / wid
					var idx := y * w + x
					if d < dist[idx]:
						dist[idx] = d
	var rock := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var glow := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var deep := Color(0.08, 0.02, 0.12) if rift else Color(0.16, 0.04, 0.02)
	var crust := Color(0.16, 0.1, 0.2) if rift else Color(0.22, 0.14, 0.11)
	var lip := Color(0.3, 0.22, 0.36) if rift else Color(0.38, 0.27, 0.21)
	for y in h:
		for x in w:
			var d: float = dist[y * w + x]
			if d > 5.4:
				continue
			if d < 2.4:
				rock.set_pixel(x, y, deep)
				glow.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0 if d < 1.3 else 0.5))
			elif d < 3.8:
				rock.set_pixel(x, y, crust)
			elif d < 4.6:
				rock.set_pixel(x, y, lip)
			else:
				rock.set_pixel(x, y, DrawUtil.OUTLINE)
	rock.resize(w * 2, h * 2, Image.INTERPOLATE_NEAREST)
	glow.resize(w * 2, h * 2, Image.INTERPOLATE_NEAREST)
	_crack_rock = ImageTexture.create_from_image(rock)
	_crack_glow = ImageTexture.create_from_image(glow)
	_crack_box = Rect2(lo, Vector2(float(w), float(h)) * px)


func _draw_firejet() -> void:
	if phase == "warn":
		var warm := Color(0.55, 0.9, 1.0) if look == "beam" else Color(1.0, 0.35, 0.2)
		_line_band(Color(warm.r, warm.g, warm.b, 0.14 + 0.24 * clampf(t / wait, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
		draw_rect(Rect2(0.0, -width * 0.5, length, width), warn_color(Color(warm.r, warm.g, warm.b, 0.7)), false, 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if PropSprites.on():
		var left := dir.x < 0.0
		var sgn := -1.0 if left else 1.0
		match look:
			"steam":
				TrapSprites.draw(self, "pipe", Vector2(-4.0 * sgn, 0.0), 1.0, left, Color.WHITE, 0.0, true)
			"beam":
				TrapSprites.draw(self, "crystals" if phase == "idle" else "crystals_lit", Vector2(-6.0 * sgn, 0.0), 1.0, left, Color.WHITE, 0.0, true)
			_:
				TrapSprites.draw(self, "vent" if phase == "idle" else "vent_hot", Vector2(-3.0 * sgn, 0.0), 1.0, left, Color.WHITE, 0.0, true)
		return
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	match look:
		"steam":
			# A brass pipe.
			draw_rect(Rect2(-16.0, -14.0, 24.0, 28.0), Color(0.72, 0.55, 0.28))
			draw_rect(Rect2(4.0, -17.0, 8.0, 34.0), Color(0.62, 0.45, 0.22))
			draw_rect(Rect2(-16.0, -14.0, 24.0, 28.0), DrawUtil.OUTLINE, false, 2.0)
			draw_circle(Vector2(-6.0, 0.0), 4.0, Color(0.4, 0.3, 0.2))
		"beam":
			# A crystal cluster.
			var lit := 0.0 if phase == "idle" else 1.0
			for c in [[Vector2(-6.0, 0.0), 16.0], [Vector2(-14.0, -10.0), 11.0], [Vector2(-14.0, 11.0), 10.0]]:
				var at: Vector2 = c[0]
				var h: float = c[1]
				var cr := PackedVector2Array([at + Vector2(h, 0.0), at + Vector2(0.0, -h * 0.45), at + Vector2(-h * 0.6, 0.0), at + Vector2(0.0, h * 0.45)])
				draw_colored_polygon(cr, Color(0.5, 0.85, 1.0).lerp(Color(0.9, 1.0, 1.0), lit * 0.6))
				var e := cr.duplicate()
				e.append(cr[0])
				draw_polyline(e, DrawUtil.OUTLINE, 2.0, true)
		_:
			# The vent: an iron grate.
			draw_rect(Rect2(-14.0, -16.0, 22.0, 32.0), Color(0.22, 0.2, 0.2))
			for i in 3:
				draw_line(Vector2(-12.0 + float(i) * 7.0, -13.0), Vector2(-12.0 + float(i) * 7.0, 13.0), Color(0.55, 0.3, 0.15) if phase != "idle" else Color(0.35, 0.32, 0.3), 2.0)
			draw_rect(Rect2(-14.0, -16.0, 22.0, 32.0), DrawUtil.OUTLINE, false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_flames() -> void:
	var rift := look == "rift"
	var f := clampf(t / maxf(0.01, wait), 0.0, 1.0)
	var fade := 1.0 - maxf(0.0, f - 0.7) / 0.3
	var count := maxi(5, int(length / 26.0))
	for i in count:
		var along := (float(i) + 0.5) / float(count)
		var flick := 0.75 + 0.25 * sin(_anim * 30.0 + float(i) * 2.1)
		var c := dir * length * along
		var h := width * (0.9 + 0.5 * flick)
		if PropSprites.on():
			var pic := ("void_" if rift else "flame_") + ("a" if (int(_anim * 10.0) + i) % 2 == 0 else "b")
			TrapSprites.draw(_above, pic, c + Vector2(0.0, width * 0.3), width / 40.0 * (1.05 + 0.3 * flick), i % 3 == 0, Color(1.0, 1.0, 1.0, fade))
			continue
		_above.draw_circle(c + Vector2(0.0, -h * 0.3), width * 0.45 * flick, Color(0.65, 0.3, 1.0, 0.75 * fade) if rift else Color(1.0, 0.45, 0.12, 0.75 * fade))
		_above.draw_circle(c + Vector2(0.0, -h * 0.45), width * 0.28 * flick, Color(0.95, 0.85, 1.0, 0.85 * fade) if rift else Color(1.0, 0.85, 0.35, 0.85 * fade))


func _draw_steam() -> void:
	var f := clampf(t / maxf(0.01, wait), 0.0, 1.0)
	var fade := 1.0 - maxf(0.0, f - 0.6) / 0.4
	var count := maxi(5, int(length / 30.0))
	for i in count:
		var along := (float(i) + 0.5) / float(count)
		var puff := 0.8 + 0.2 * sin(_anim * 20.0 + float(i) * 1.7)
		var c := dir * length * along * (0.6 + 0.4 * minf(1.0, f * 3.0))
		if PropSprites.on():
			TrapSprites.draw(_above, "puff_a" if i % 2 == 0 else "puff_b", c + Vector2(0.0, -width * 0.25), width / 40.0 * 1.4 * puff, i % 3 == 1, Color(1.0, 1.0, 1.0, 0.85 * fade), 0.0, true)
			continue
		_above.draw_circle(c + Vector2(0.0, -width * 0.2), width * 0.5 * puff, Color(0.95, 0.95, 0.98, 0.55 * fade))
		_above.draw_circle(c + Vector2(width * 0.15, -width * 0.35), width * 0.3 * puff, Color(1.0, 1.0, 1.0, 0.7 * fade))


## A light beam from [param from] along [param d] (crystal beams, the star
## beam): a soft glow with a bright core.
func _draw_beam(from: Vector2, d: Vector2, span: float, w: float, f: float) -> void:
	var fade := 1.0 - maxf(0.0, f - 0.75) / 0.25
	_above.draw_set_transform(from, d.angle(), Vector2.ONE)
	_above.draw_rect(Rect2(0.0, -w * 0.5, span, w), Color(0.55, 0.8, 1.0, 0.35 * fade))
	_above.draw_rect(Rect2(0.0, -w * 0.2, span, w * 0.4), Color(0.85, 0.95, 1.0, 0.75 * fade))
	_above.draw_rect(Rect2(0.0, -w * 0.07, span, w * 0.14), Color(1.0, 1.0, 1.0, 0.95 * fade))
	_above.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_above.draw_circle(from + d * span, w * 0.5, Color(0.8, 0.95, 1.0, 0.5 * fade))


# ---- spike traps

## Where the spikes come out of a plate (holes in a 3x3 grid).
func _holes() -> Array:
	var out: Array = []
	for i in 3:
		for j in 3:
			out.append(Vector2(-radius * 0.55 + radius * 0.55 * float(i), -radius * 0.55 + radius * 0.55 * float(j)))
	return out


func _draw_spikes() -> void:
	var bone := look == "bone"
	var r := Rect2(-radius, -radius, radius * 2.0, radius * 2.0)
	var sprites := PropSprites.on()
	if sprites:
		TrapSprites.draw(self, "plate_bone" if bone else "plate", Vector2.ZERO, radius * 2.0 / TrapSprites.size("plate").x, false, Color.WHITE, 0.0, true)
	else:
		draw_rect(r, Color(0.55, 0.52, 0.5) if bone else Color(0.62, 0.55, 0.42))
		draw_rect(r.grow(-5.0), Color(0.5, 0.47, 0.45) if bone else Color(0.56, 0.49, 0.37))
		draw_rect(r, DrawUtil.OUTLINE, false, 2.0)
		for h in _holes():
			draw_circle(h, 3.5, Color(0.15, 0.1, 0.06, 0.8))
	if phase == "warn":
		var p := clampf(t / wait, 0.0, 1.0)
		draw_rect(r, warn_color(Color(1.0, 0.3, 0.15, 0.2 + 0.35 * p)))
		hatch_rect(self, r)
		draw_rect(r, warn_color(Color(1.0, 0.35, 0.2, 0.6 + 0.4 * sin(_anim * 20.0))), false, 3.0)
		# The tips peek out.
		for h in _holes():
			var hp: Vector2 = h
			if sprites:
				TrapSprites.draw(self, "spike_bone" if bone else "spike", hp + Vector2(0.0, 2.0), 1.0, false, Color.WHITE, 0.0, false, 0.2 * p)
				continue
			draw_colored_polygon(PackedVector2Array([hp + Vector2(-3.0, 0.0), hp + Vector2(3.0, 0.0), hp + Vector2(0.0, -5.0 * p)]), Color(0.9, 0.88, 0.8))


func _draw_spike_tips(rise: float) -> void:
	var bone := look == "bone"
	if PropSprites.on():
		for h2 in _holes():
			TrapSprites.draw(_above, "spike_bone" if bone else "spike", (h2 as Vector2) + Vector2(0.0, 2.0), 1.0, false, Color.WHITE, 0.0, false, 0.92 * rise)
		return
	for h in _holes():
		var hp: Vector2 = h
		var tip := PackedVector2Array([hp + Vector2(-5.0, 2.0), hp + Vector2(5.0, 2.0), hp + Vector2(0.0, -28.0 * rise)])
		_above.draw_colored_polygon(tip, Color(0.95, 0.92, 0.82) if bone else Color(0.82, 0.82, 0.86))
		var e := tip.duplicate()
		e.append(tip[0])
		_above.draw_polyline(e, DrawUtil.OUTLINE, 1.5, true)


# ---- brambles

func _draw_thorns() -> void:
	if phase == "grow":
		var p := clampf(t / wait, 0.0, 1.0)
		var rr := radius * 1.45
		draw_circle(Vector2.ZERO, rr, warn_color(Color(1.0, 0.35, 0.2, 0.1 + 0.15 * p)))
		hatch_circle(self, Vector2.ZERO, rr)
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 40, warn_color(Color(1.0, 0.35, 0.2, 0.55 + 0.4 * sin(_anim * 16.0))), 3.0, true)
	var r := _thorn_radius()
	draw_circle(Vector2.ZERO, r, Color(0.16, 0.2, 0.1, 0.55))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.4, 0.5, 0.22, 0.8), 2.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 7.0 + position.y * 3.0)
	if PropSprites.on():
		var k := clampf(r / 70.0, 0.75, 1.35)
		for i in 11:
			var a := rng.randf() * TAU
			var c := Vector2.from_angle(a) * sqrt(rng.randf()) * r * 0.72
			TrapSprites.draw(self, "bramble_%s" % ["a", "b", "c"][i % 3], c + Vector2(0.0, 8.0), k, i % 2 == 1, Color.WHITE, sin(_anim * 1.5 + float(i)) * 0.04)
		return
	for i in 10:
		var a := rng.randf() * TAU
		var c := Vector2.from_angle(a) * rng.randf_range(0.05, 0.7) * r
		var pts := PackedVector2Array()
		for k in 6:
			var f := float(k) / 5.0
			pts.append(c + Vector2.from_angle(a + f * 2.2) * r * 0.3 * f + Vector2(0.0, sin(f * 6.0 + float(i) + _anim) * 2.0))
		draw_polyline(pts, Color(0.2, 0.3, 0.12), 5.0, true)
		draw_polyline(pts, Color(0.36, 0.55, 0.22), 2.5, true)
		for k in [1, 3, 5]:
			var at: Vector2 = pts[k]
			var out := (at - c).orthogonal().normalized()
			draw_colored_polygon(PackedVector2Array([at - out.orthogonal() * 2.5, at + out.orthogonal() * 2.5, at + out * 6.0]), Color(0.9, 0.85, 0.7))


# ---- saw blades

func _draw_rail() -> void:
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	# The blade's whole path, faintly: where not to stand.
	var path := Rect2(-radius, -radius, length + radius * 2.0, radius * 2.0)
	draw_rect(path, warn_color(Color(1.0, 0.35, 0.2, 0.07)))
	hatch_rect(self, path)
	if PropSprites.on():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var seg := TrapSprites.size("rail").x
		var n := maxi(1, int(roundf(length / seg)))
		var step := length / float(n)
		for k in n:
			TrapSprites.draw(self, "rail", dir * step * (float(k) + 0.5), step / seg, false, Color.WHITE, dir.angle(), true)
		for end in [Vector2.ZERO, dir * length]:
			TrapSprites.draw(self, "rail_end", end, 1.0, false, Color.WHITE, 0.0, true)
		return
	draw_rect(Rect2(0.0, -6.0, length, 12.0), Color(0.18, 0.16, 0.16))
	draw_rect(Rect2(0.0, -2.0, length, 4.0), Color(0.5, 0.47, 0.44))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for end in [Vector2.ZERO, dir * length]:
		draw_circle(end, 9.0, Color(0.3, 0.28, 0.27))
		draw_arc(end, 9.0, 0.0, TAU, 16, DrawUtil.OUTLINE, 2.0, true)


func _draw_blade() -> void:
	var at := _blade()
	if PropSprites.on():
		TrapSprites.draw(_above, "saw", at, radius * 2.0 / TrapSprites.size("saw").x, false, Color.WHITE, _anim * 14.0, true)
		_saw_sparks(at)
		return
	var teeth := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0 + _anim * 14.0
		teeth.append(at + Vector2.from_angle(a) * (radius if i % 2 == 0 else radius * 0.8))
	_poly(teeth, Color(0.78, 0.8, 0.84))
	_above.draw_circle(at, radius * 0.5, Color(0.6, 0.62, 0.66))
	_above.draw_circle(at, 4.0, Color(0.25, 0.25, 0.28))
	_saw_sparks(at)


func _saw_sparks(at: Vector2) -> void:
	if not _map_cleared():
		# Sparks fly off behind it.
		var back := -dir if int(floorf(_along)) % 2 == 0 else dir
		for i in 3:
			var f := fmod(_anim * 3.0 + float(i) * 0.33, 1.0)
			_above.draw_circle(at + Vector2(0.0, radius * 0.7) + back * 14.0 * f + Vector2(0.0, -6.0 * f), 2.0 * (1.0 - f) + 0.5, Color(1.0, 0.8, 0.35, 1.0 - f))


# ---- the star beam

func _draw_lens() -> void:
	DrawUtil.shadow(self, Vector2(0.0, 8.0), 26.0)
	if PropSprites.on():
		var dd := Vector2.from_angle(angle)
		TrapSprites.draw(self, "lens_base", Vector2.ZERO, 50.0 / TrapSprites.size("lens_base").x, false, Color.WHITE, 0.0, true)
		TrapSprites.draw(self, "lens_glass_lit" if phase == "fire" else "lens_glass", dd * 8.0, 28.0 / TrapSprites.size("lens_glass").x, false, Color.WHITE, 0.0, true)
		for i in 4:
			var sp := Vector2.from_angle(float(i) * TAU / 4.0 + _anim * 0.3) * 30.0
			draw_rect(Rect2(sp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(1.0, 0.95, 0.7, 0.8))
		return
	draw_circle(Vector2.ZERO, 24.0, Color(0.6, 0.48, 0.26))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, DrawUtil.OUTLINE, 2.0, true)
	var d := Vector2.from_angle(angle)
	draw_circle(d * 8.0, 13.0, Color(0.55, 0.75, 1.0).lerp(Color(0.95, 1.0, 1.0), 1.0 if phase == "fire" else 0.0))
	draw_arc(d * 8.0, 13.0, 0.0, TAU, 24, DrawUtil.OUTLINE, 2.0, true)
	for i in 4:
		var s := Vector2.from_angle(float(i) * TAU / 4.0 + _anim * 0.3) * 30.0
		draw_circle(s, 2.0, Color(1.0, 0.95, 0.7, 0.7))


func _draw_sweep_beam() -> void:
	var d := Vector2.from_angle(angle)
	match phase:
		"rest":
			# Always a faint line, so you know where it points.
			_above.draw_line(d * 26.0, d * length, Color(0.9, 0.95, 1.0, 0.12), 2.0)
		"charge":
			var p := clampf(t / wait, 0.0, 1.0)
			_above.draw_set_transform(Vector2.ZERO, angle, Vector2.ONE)
			var band := Rect2(26.0, -width * 0.5, length - 26.0, width)
			_above.draw_rect(band, warn_color(Color(1.0, 0.35, 0.2, 0.1 + 0.15 * p)))
			hatch_rect(_above, band)
			_above.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_above.draw_line(d * 26.0, d * length, warn_color(Color(1.0, 0.4, 0.25, 0.4 + 0.5 * p)), 2.0 + 2.0 * p)
		"fire":
			_draw_beam(d * 26.0, d, length - 26.0, width, clampf(t / maxf(0.01, wait), 0.0, 1.0))


# ---- geysers

func _draw_geyser() -> void:
	if phase == "warn":
		var p := clampf(t / wait, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, warn_color(Color(1.0, 0.35, 0.2, 0.12 + 0.2 * p)))
		hatch_circle(self, Vector2.ZERO, radius)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, warn_color(Color(1.0, 0.4, 0.25, 0.6 + 0.4 * sin(_anim * 18.0))), 3.0, true)
	if PropSprites.on():
		TrapSprites.draw(self, "geyser", Vector2.ZERO, radius * 1.35 / TrapSprites.size("geyser").x, false, Color.WHITE, 0.0, true)
	else:
		_ellipse(radius * 0.62, radius * 0.38, Color(0.3, 0.32, 0.36), Color(0.15, 0.15, 0.18))
		_ellipse(radius * 0.42, radius * 0.24, Color(0.08, 0.2, 0.3), Color(0, 0, 0, 0))
	var busy := 3 if phase == "warn" else 1
	for i in busy * 2:
		var f := fmod(_anim * (1.6 if phase == "warn" else 0.5) + float(i) * 0.37, 1.0)
		draw_circle(Vector2(sin(float(i) * 2.7) * radius * 0.3, -18.0 * f), 2.0 + 3.0 * f, Color(0.8, 0.95, 1.0, 0.8 * (1.0 - f)))


func _draw_column() -> void:
	var f := clampf(t / maxf(0.01, wait), 0.0, 1.0)
	var h := 170.0 * sin(f * PI)
	var w := radius * 0.9
	_above.draw_rect(Rect2(-w * 0.5, -h, w, h), Color(0.6, 0.85, 1.0, 0.6))
	_above.draw_rect(Rect2(-w * 0.2, -h, w * 0.4, h), Color(0.9, 0.97, 1.0, 0.7))
	for i in 5:
		_above.draw_circle(Vector2(sin(float(i) * 1.9) * w * 0.4, -h), w * 0.3, Color(1.0, 1.0, 1.0, 0.75))


# ---- snowstorm and wind

func _draw_gust() -> void:
	if Game.main == null or Game.main.player == null or not is_instance_valid(Game.main.player):
		return
	var pc := _above.to_local((Game.main.player as Node2D).global_position)
	var snow := look == "snow"
	if phase == "warn":
		var p := clampf(t / wait, 0.0, 1.0)
		# Big arrows round you, outlined so they show on snow too: which
		# way it's about to blow.
		for i in 3:
			var at := pc + wind * (80.0 + 40.0 * float(i)) + Vector2(0.0, -24.0)
			var a := (0.45 + 0.55 * p) * (0.7 + 0.3 * sin(_anim * 12.0 - float(i) * 1.2))
			_chevron(at, wind, 22.0, warn_color(Color(1.0, 0.55, 0.2, a)))
		_streaks(pc, 12, 0.15 + 0.25 * p, snow)
	elif phase == "blow":
		var fade := clampf(minf(t / 0.4, (wait - t) / 0.5), 0.0, 1.0)
		if snow:
			# A whiteout, greyed a little so it shows on white ground.
			_above.draw_rect(Rect2(pc - Vector2(620.0, 380.0), Vector2(1240.0, 760.0)), Color(0.78, 0.84, 0.95, 0.22 * fade))
		_streaks(pc, 34, 0.6 * fade, snow)
		for i in 2:
			_chevron(pc + wind * (70.0 + 44.0 * float(i)) + Vector2(0.0, -24.0), wind, 18.0, Color(1.0, 1.0, 1.0, 0.7 * fade))


## An arrowhead pointing along [param d], with a dark outline.
func _chevron(at: Vector2, d: Vector2, s: float, c: Color) -> void:
	var back := -d * s
	var side := d.orthogonal() * s * 0.8
	var edge := Color(DrawUtil.OUTLINE.r, DrawUtil.OUTLINE.g, DrawUtil.OUTLINE.b, c.a)
	for w in [[9.0, edge], [5.0, c]]:
		_above.draw_line(at + back + side, at, w[1], w[0], true)
		_above.draw_line(at + back - side, at, w[1], w[0], true)


## Streaks (and snowflakes) blowing across the view around [param pc].
func _streaks(pc: Vector2, count: int, alpha: float, snow: bool) -> void:
	var side := wind.orthogonal()
	for i in count:
		var lane := (float((i * 7919) % 97) / 97.0 - 0.5) * 760.0
		var run := fmod(_anim * (520.0 + float(i % 5) * 60.0) + float(i) * 137.0, 1300.0) - 650.0
		var at := pc + side * lane + wind * run
		var tail := at - wind * (34.0 + float(i % 4) * 14.0)
		# A dark edge under each white streak: it shows on snow and on stone.
		_above.draw_line(at, tail, Color(0.2, 0.26, 0.38, alpha * 0.55), 4.5, true)
		_above.draw_line(at, tail, Color(1.0, 1.0, 1.0, alpha), 2.0, true)
		if snow:
			_above.draw_circle(at, 3.0 + float(i % 3), Color(0.3, 0.38, 0.52, alpha * 0.6))
			_above.draw_circle(at, 2.0 + float(i % 3), Color(1.0, 1.0, 1.0, minf(1.0, alpha * 1.4)))
