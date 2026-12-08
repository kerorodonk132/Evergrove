class_name GearPlan
extends RefCounted
## The gear a player is expected to have at each tower floor (the gear list):
## the tier Gaspar crafts after the first clear of floor 40 / 100 / 160, every
## slot refined to +3, job mastery = floors climbed (max 100), Garrick's Signet
## from floor 50 and Dorran's Charm from floor 90. The Ashen Banner wears the
## same plan (not your actual gear), so buying gear keeps you even with them.

const TIER_PCT := {2: 0.04, 3: 0.07, 4: 0.11, 5: 0.15}
const SLOT_REFINE := 0.03


static func tier_for_floor(f: int) -> int:
	if f > 160:
		return 5
	if f > 100:
		return 4
	if f > 40:
		return 3
	return 2


## Each slot's bonus (tier + refine), as a fraction: 0.10 = 10%.
static func slot_bonus(f: int) -> float:
	return float(TIER_PCT[tier_for_floor(f)]) + SLOT_REFINE


static func mastery(f: int) -> float:
	return 0.001 * float(mini(100, f))


## The player's whole planned kit as multipliers for Game.sim_gear.
static func player_kit(f: int) -> Dictionary:
	var slot := slot_bonus(f)
	var hp := slot
	var cut := slot
	if f >= 50:
		hp = (1.0 + hp) * 1.10 - 1.0
	if f >= 90:
		cut = 1.0 - (1.0 - cut) * 0.92
	return {"atk": (1.0 + slot) * (1.0 + mastery(f)) - 1.0, "dmg_cut": cut, "hp": hp, "speed": slot}
