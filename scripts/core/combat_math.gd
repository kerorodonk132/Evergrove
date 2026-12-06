class_name CombatMath
extends RefCounted
## The one damage formula every fight uses, plus the level-growth curve.
##
## Damage = raw x element x crit, then defense on a curve that never reaches 100%.
## Above level 10, power grows on a steep curve (Disgaea-style), so a level-500
## character hits for millions. Monsters use the same curve, so equal levels
## stay a fair fight while out-levelling content gives huge numbers.

const DEF_K := 60.0
## Each element is strong against the one it maps to.
## Holy and Shadow are strong against each other.
const STRONG := {"water": "fire", "fire": "earth", "earth": "wind", "wind": "water", "holy": "shadow", "shadow": "holy"}


static func element_mult(attack_element: String, target_element: String) -> float:
	if attack_element == "neutral" or target_element == "neutral":
		return 1.0
	if str(STRONG.get(attack_element, "")) == target_element:
		return 1.5
	if str(STRONG.get(target_element, "")) == attack_element and attack_element != "holy" and attack_element != "shadow":
		return 0.75
	return 1.0


## Power multiplier from level. Flat 1.0 up to level 10 (the story), then steep.
## Lv 50 ~9x, Lv 100 ~29x, Lv 200 ~88x, Lv 500 ~363x.
static func growth(level: int) -> float:
	var x := maxf(0.0, float(level) - 10.0)
	return 1.0 + pow(x, 1.5) / 30.0


## The defense constant rises with the defender's level, so high defense
## numbers still don't block everything.
static func def_k(level: int) -> float:
	return DEF_K + 3.0 * float(maxi(0, level - 1))


static func mitigate(amount: float, def_value: float, level: int = 1) -> float:
	var d := maxf(0.0, def_value)
	return amount * (1.0 - d / (d + def_k(level)))


## Stats compound: past 20 points, every point of your job's main stat
## multiplies Attack by 1.003, and every point of VIT multiplies Max HP by
## 1.002. So +100 main stat is always worth roughly +35% or more, at any level.
const STAT_COMPOUND_START := 20.0
## AGI, DEX and LUK stop raising speed, cooldowns and crit chance at 300.
## Points past 300 turn into damage instead, so no stat goes dead.
const STAT_OVERFLOW := 300.0


static func stat_power(points: float) -> float:
	return pow(1.003, maxf(0.0, points - STAT_COMPOUND_START))


static func vit_power(points: float) -> float:
	return pow(1.002, maxf(0.0, points - STAT_COMPOUND_START))


## The stat a typical player has at this level if they put [param share] of
## their points into it (6 points at Lv 1, then 4 per level, max 999).
static func expected_stat(level: int, share: float) -> float:
	var points := 6.0 + 4.0 * float(maxi(0, level - 1))
	return minf(999.0, 1.0 + share * points)


## Curves used to scale a monster from its base level to any level.
## Monsters expect a typical build (60% main stat, 25% VIT): builds that
## focus harder pull ahead, builds that spread thin fall behind.
static func monster_hp_scale(level: int) -> float:
	return (17.0 + 6.0 * float(level - 1)) * growth(level) * stat_power(expected_stat(level, 0.6))


static func monster_atk_scale(level: int) -> float:
	return (102.0 + 22.0 * float(level - 1)) * growth(level) * vit_power(expected_stat(level, 0.25))


static func xp_scale(level: int) -> float:
	return pow(float(maxi(1, level)), 1.35) * growth(level)


## 1234567 -> "1,234,567"
static func fmt_full(value: float) -> String:
	var n := int(roundf(absf(value)))
	var digits := str(n)
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" + out) if value < 0.0 else out


## 1234567 -> "1.23M"
static func fmt_short(value: float) -> String:
	var v := absf(value)
	if v < 10000.0:
		return str(int(roundf(value)))
	var units := ["K", "M", "B", "T", "Qa"]
	var idx := -1
	while v >= 1000.0 and idx < units.size() - 1:
		v /= 1000.0
		idx += 1
	var txt := "%.2f" % v if v < 10.0 else ("%.1f" % v if v < 100.0 else str(int(v)))
	return txt + str(units[idx])
