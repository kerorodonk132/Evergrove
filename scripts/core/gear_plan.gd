class_name GearPlan
extends RefCounted
## The gear a player is expected to have at each tower floor (the gear list):
## the tier Gaspar crafts after the first clear of floor 40 / 100 / 160, every
## slot refined to +3, and weapon mastery = floors climbed (max 100).
## The Ashen Banner wears this plan, not your actual gear, so buying gear
## keeps you even with them and skipping it puts you behind.

const TIER_PCT := {2: 0.04, 3: 0.07, 4: 0.11, 5: 0.15}
const PLAN_REFINE := 3
## Gear item per tier, for each slot ("weapon" is per weapon type).
const ARMOR := {2: "leather_vest", 3: "tidescale_mail", 4: "gravewarden_plate", 5: "ashen_banner_coat"}
const GARMENT := {2: "travelers_cape", 3: "tidecloak", 4: "gravecloak", 5: "ashen_mantle"}
const SHOES := {2: "sturdy_boots", 3: "tidewalkers", 4: "gravestep_boots", 5: "ashen_greaves"}


## The tier you can have at the Banner on floor f (you craft it after
## clearing 40 / 100 / 160, so those floors are still fought one tier down).
static func tier_for_floor(f: int) -> int:
	if f > 160:
		return 5
	if f > 100:
		return 4
	if f > 40:
		return 3
	return 2


## Each planned slot's bonus (tier + refine), as a fraction: 0.10 = 10%.
static func slot_bonus(f: int) -> float:
	return float(TIER_PCT[tier_for_floor(f)]) + Game.REFINE_STEP * float(PLAN_REFINE)


## How much harder to kill the planned gear makes you at floor f: armor and
## cape, plus Garrick's Signet (from 50) and Dorran's Charm (from 90). The
## Ashen Banner's damage grows by this much, so they hit as hard, relative to
## your health, as before the gear update.
static func toughness(f: int) -> float:
	var slot := slot_bonus(f)
	var hp := 1.0 + slot
	var taken := 1.0 - slot
	if f >= 50:
		hp *= 1.10
	if f >= 90:
		taken *= 0.92
	return hp / taken


static func mastery(f: int) -> float:
	return Game.MASTERY_STEP * float(mini(Game.MAX_WEAPON_LEVEL, f))


## The planned items for a job at floor f: slot -> item id.
static func items_for(job: String, f: int) -> Dictionary:
	var tier := tier_for_floor(f)
	var wt := str(Data.job(job)["wtype"])
	var weapon := str(Data.job(job)["upgrade"])
	for id in Data.ITEMS:
		var info: Dictionary = Data.ITEMS[id]
		if str(info.get("type", "")) == "weapon" and str(info.get("wtype", "")) == wt and int(info.get("tier", 0)) == tier:
			weapon = str(id)
	var out := {"weapon": weapon, "armor": ARMOR[tier], "garment": GARMENT[tier], "shoes": SHOES[tier], "acc1": "", "acc2": ""}
	# Keepsakes most players own by then (30% a Banner win).
	if f >= 50:
		out["acc1"] = "garricks_signet"
	if f >= 90:
		out["acc2"] = "dorrans_charm"
	return out
