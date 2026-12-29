class_name RoomShape
extends RefCounted
## Tower room shapes. Every floor is the same 1300 x 1000 room; solid blocks
## ("holes") cut out of it make it an L, a U, an S or an O, a square, or leave
## the whole rectangle. Holes are walled off and lined with the area's
## border scenery, like the room's own edges. Monsters and companions find
## their way round them (see reroute).

const SHAPES := ["rectangle", "square", "L", "U", "S", "O"]
## The walls stand this far out from a hole on every side, so no one can
## walk in among the scenery lining it.
const PAD := 26.0
const ROOM_W := 1300.0

## The current map's holes and walkable rectangle (set by GameMap when it
## enters the tree; empty off the tower).
static var holes: Array = []
static var walk := Rect2()


## The holes, the hub (the middle of the open floor: loot, the way up) and
## the three route portal spots for [param shape]; [param mirror] flips it
## left to right.
static func plan(shape: String, mirror: bool) -> Dictionary:
	var hs: Array = []
	var hub := Vector2(650.0, 500.0)
	var routes: Array = [Vector2(650.0, 540.0), Vector2(460.0, 560.0), Vector2(840.0, 560.0)]
	match shape:
		"square":
			hs = [Rect2(0.0, 0.0, 250.0, 1000.0), Rect2(1050.0, 0.0, 250.0, 1000.0)]
		"L":
			# The top corner cut away.
			hs = [Rect2(780.0, 0.0, 520.0, 450.0)]
		"U":
			# Two arms and the bottom between them.
			hs = [Rect2(470.0, 0.0, 360.0, 560.0)]
			hub = Vector2(650.0, 720.0)
			routes = [Vector2(650.0, 700.0), Vector2(460.0, 720.0), Vector2(840.0, 720.0)]
		"S":
			# Three lanes, joined at alternate ends.
			hs = [Rect2(0.0, 270.0, 860.0, 110.0), Rect2(440.0, 600.0, 860.0, 110.0)]
			hub = Vector2(650.0, 495.0)
			routes = [Vector2(650.0, 495.0), Vector2(460.0, 505.0), Vector2(840.0, 505.0)]
		"O":
			# A loop round a solid middle.
			hs = [Rect2(440.0, 300.0, 420.0, 300.0)]
			hub = Vector2(650.0, 175.0)
			routes = [Vector2(650.0, 170.0), Vector2(460.0, 185.0), Vector2(840.0, 185.0)]
	if mirror:
		var flipped: Array = []
		for h in hs:
			var r: Rect2 = h
			flipped.append(Rect2(ROOM_W - r.end.x, r.position.y, r.size.x, r.size.y))
		hs = flipped
		hub.x = ROOM_W - hub.x
		var fr: Array = []
		for p in routes:
			fr.append(Vector2(ROOM_W - (p as Vector2).x, (p as Vector2).y))
		routes = fr
	return {"holes": hs, "hub": hub, "routes": routes}


## True when something of radius [param r] at [param p] would be in a hole's
## walls.
static func blocked(p: Vector2, r: float = 0.0, list: Array = holes) -> bool:
	for h in list:
		if (h as Rect2).grow(PAD + r).has_point(p):
			return true
	return false


## [param p], or the nearest free point round it inside [param area].
static func free_point(p: Vector2, area: Rect2, r: float = 30.0, list: Array = holes) -> Vector2:
	if not blocked(p, r, list) and area.grow(-r).has_point(p):
		return p
	for ring in range(1, 16):
		for i in 12:
			var q := p + Vector2.from_angle(TAU * float(i) / 12.0 + float(ring) * 0.4) * 36.0 * float(ring)
			if area.grow(-r).has_point(q) and not blocked(q, r, list):
				return q
	return p


## Where to head for to reach [param goal] from [param p]: the goal itself
## when nothing is in the way, else the corner of the hole in the way that
## makes the shortest walk round it.
static func waypoint(p: Vector2, goal: Vector2, r: float) -> Vector2:
	var first := -1
	var first_t := INF
	for i in holes.size():
		var t := _hit_t(p, goal, (holes[i] as Rect2).grow(PAD + r))
		if t < first_t:
			first_t = t
			first = i
	if first < 0:
		return goal
	var box := (holes[first] as Rect2).grow(PAD + r + 24.0)
	var best := Vector2.INF
	var best_cost := INF
	for c in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		var corner: Vector2 = c
		if p.distance_to(corner) < 22.0 or not walk.grow(-r).has_point(corner) or blocked(corner, r):
			continue
		if _seg_blocked(p, corner, r):
			continue
		var cost := p.distance_to(corner) + corner.distance_to(goal)
		if _seg_blocked(corner, goal, r):
			cost += 250.0
		if cost < best_cost:
			best_cost = cost
			best = corner
	return goal if best == Vector2.INF else best


## A walker's velocity, turned towards the way round any hole between it and
## [param goal]. Only when it's heading for the goal (not backing off).
static func reroute(p: Vector2, v: Vector2, goal: Vector2, r: float) -> Vector2:
	if holes.is_empty() or goal == Vector2.INF:
		return v
	var to := goal - p
	if to.length() < 4.0 or v.dot(to) <= 0.0:
		return v
	var w := waypoint(p, goal, r)
	if w == goal:
		return v
	return (w - p).normalized() * v.length()


## True when a hole's wall stands between [param a] and [param b] (monsters
## don't notice you through one).
static func wall_between(a: Vector2, b: Vector2) -> bool:
	return not holes.is_empty() and _seg_blocked(a, b, 0.0)


static func _seg_blocked(a: Vector2, b: Vector2, r: float) -> bool:
	for h in holes:
		if _hit_t(a, b, (h as Rect2).grow(PAD + r)) < INF:
			return true
	return false


## Where along a->b (0..1) the segment first enters [param box], or INF.
static func _hit_t(a: Vector2, b: Vector2, box: Rect2) -> float:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	var ps := [-d.x, d.x, -d.y, d.y]
	var qs := [a.x - box.position.x, box.end.x - a.x, a.y - box.position.y, box.end.y - a.y]
	for i in 4:
		var pp: float = ps[i]
		var q: float = qs[i]
		if absf(pp) < 0.00001:
			if q < 0.0:
				return INF
			continue
		var t := q / pp
		if pp < 0.0:
			if t > t1:
				return INF
			t0 = maxf(t0, t)
		else:
			if t < t0:
				return INF
			t1 = minf(t1, t)
	return t0
