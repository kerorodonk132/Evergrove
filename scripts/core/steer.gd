class_name Steer
extends RefCounted
## Walking round walls and objects. Before heading on, a walker looks a short
## way ahead along its line; if a wall or object (collision layer 1) is in the
## way it tries turning a little left or right, then more, and takes the first
## clear way. It keeps to the side it chose for a moment so it doesn't dither,
## and if it hardly moves for a while (wedged in a corner) it tries the other
## side. Monsters, allies and you never count as obstacles.

## How far ahead to look, on top of the walker's own size.
const LOOK := 34.0
## Turns tried, smallest first (radians), each to the chosen side then the other.
const TURNS := [0.4, 0.8, 1.2, 1.6, 2.0, 2.4]
## How often the way ahead is checked again (milliseconds).
const RECHECK := 140
static var _query: PhysicsShapeQueryParameters2D = null
static var _shape: CircleShape2D = null


## [param vel] redirected round anything in the way, same speed. [param memo]
## is the walker's own dictionary, kept between frames.
static func around(body: CollisionObject2D, vel: Vector2, radius: float, memo: Dictionary) -> Vector2:
	var spd := vel.length()
	if spd < 0.01 or not body.is_inside_tree():
		return vel
	var want := vel / spd
	var now := Time.get_ticks_msec()
	# Wedged: barely moved over the last stretch of walking, so go round the
	# other way for a moment. (A pause in walking starts the count again.)
	if now - int(memo.get("seen", 0)) > 250:
		memo["from"] = body.global_position
		memo["since"] = now
	memo["seen"] = now
	if now - int(memo.get("since", now)) > 450:
		var from: Vector2 = memo.get("from", body.global_position)
		if body.global_position.distance_to(from) < 7.0:
			memo["side"] = -float(memo.get("side", 1.0))
			memo["detour_until"] = now + 550
		memo["from"] = body.global_position
		memo["since"] = now
	if now < int(memo.get("detour_until", 0)):
		var side := float(memo.get("side", 1.0))
		for t in [1.2, 1.6, 0.8, 2.0]:
			var d := want.rotated(float(t) * side)
			if _clear(body, d, radius):
				return d * spd
		return want.rotated(1.57 * side) * spd
	# Recheck now and then, or at once if the wanted way swung round.
	if now < int(memo.get("next", 0)) and absf(angle_difference(want.angle(), float(memo.get("want", 0.0)))) < 0.35:
		return want.rotated(float(memo.get("turn", 0.0))) * spd
	memo["next"] = now + RECHECK
	memo["want"] = want.angle()
	var turn := _pick(body, want, radius, memo)
	memo["turn"] = turn
	return want.rotated(turn) * spd


static func _pick(body: CollisionObject2D, want: Vector2, radius: float, memo: Dictionary) -> float:
	if _clear(body, want, radius):
		return 0.0
	var side := float(memo.get("side", 1.0))
	for a in TURNS:
		for sgn in [side, -side]:
			var turn := float(a) * float(sgn)
			if _clear(body, want.rotated(turn), radius):
				memo["side"] = float(sgn)
				return turn
	return 0.0


## True if nothing solid is within reach along [param dir].
static func _clear(body: CollisionObject2D, dir: Vector2, radius: float) -> bool:
	if _query == null:
		_query = PhysicsShapeQueryParameters2D.new()
		_shape = CircleShape2D.new()
		_query.shape = _shape
		_query.collision_mask = 1
	# A little smaller than the walker, so brushing along a wall still reads
	# as clear when moving away from it.
	_shape.radius = maxf(4.0, radius * 0.7)
	_query.transform = Transform2D(0.0, body.global_position)
	_query.motion = dir * (LOOK + radius)
	_query.exclude = [body.get_rid()]
	var hit := body.get_world_2d().direct_space_state.cast_motion(_query)
	return hit.size() < 1 or float(hit[0]) >= 1.0
