class_name Squad
extends RefCounted
## The "squad director" for one map. Monsters ask it for a turn before they
## attack, so only a few strike at once while the rest circle and wait, and it
## hands out spots around you so melee monsters surround you instead of queuing.
##
## Tactics tiers (higher tiers include everything below):
##   0  Mochi Meadow, Grove: attack turns only (plus pack "assist" and "cast sensor" monsters)
##   1  Hollow Woods, Tower 1-39: flanking, aimed shots, retreat when badly hurt
##   2  Tower 40-79: wait out your dodge roll, then strike as it ends
##   3  Tower 80-119: rush you when you drink a potion; aim ahead more often
##   4  Tower 120+: four attackers at once

const TIER_NAMES := [
	"Monsters take turns to attack.",
	"Monsters flank you, aim where you're running and back off when badly hurt.",
	"Monsters now wait out your dodge roll and strike as it ends.",
	"Monsters now rush you when you drink a potion.",
	"Up to four monsters now attack at once.",
]

var tactics := 0
## Monster instance id -> time (seconds) its attack turn ends.
var _turns := {}
## Monster instance id -> angle (radians) of its spot around the target.
var _spots := {}


static func tier_for_floor(f: int) -> int:
	return clampi(1 + f / 40, 1, 4)


func max_attackers() -> int:
	return 4 if tactics >= 4 else 3


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## True if the monster may start an attack now. Its turn lasts [param seconds].
func request_turn(m: Node, seconds: float) -> bool:
	var id := m.get_instance_id()
	var now := _now()
	for k in _turns.keys():
		if float(_turns[k]) < now or not is_instance_id_valid(int(k)):
			_turns.erase(k)
	if _turns.has(id):
		_turns[id] = now + seconds
		return true
	if _turns.size() >= max_attackers():
		return false
	_turns[id] = now + seconds
	return true


## True if another monster could start an attack right now.
func has_free_turn() -> bool:
	var now := _now()
	for k in _turns.keys():
		if float(_turns[k]) < now or not is_instance_id_valid(int(k)):
			_turns.erase(k)
	return _turns.size() < max_attackers()


func end_turn(m: Node) -> void:
	_turns.erase(m.get_instance_id())


## The direction (from the target) of this monster's spot in the circle.
## New arrivals take the side they came from, nudged away from taken spots.
func spot_angle(m: Node2D, target_pos: Vector2) -> float:
	var id := m.get_instance_id()
	for k in _spots.keys():
		if not is_instance_id_valid(int(k)):
			_spots.erase(k)
	if _spots.has(id):
		return float(_spots[id])
	var base := (m.global_position - target_pos).angle()
	var pick := base
	for off in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var a: float = base + float(off)
		var clash := false
		for k in _spots:
			if absf(angle_difference(a, float(_spots[k]))) < 0.75:
				clash = true
				break
		if not clash:
			pick = a
			break
	_spots[id] = pick
	return pick


func forget(m: Node) -> void:
	var id := m.get_instance_id()
	_turns.erase(id)
	_spots.erase(id)
