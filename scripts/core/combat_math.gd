class_name CombatMath
extends RefCounted
## The one damage formula every fight uses.
## Damage = raw x element x crit, then defense on a curve that never reaches 100%.

const DEF_K := 60.0
## Each element is strong against the one it maps to.
const STRONG := {"water": "fire", "fire": "earth", "earth": "wind", "wind": "water"}


static func element_mult(attack_element: String, target_element: String) -> float:
	if attack_element == "neutral" or target_element == "neutral":
		return 1.0
	if str(STRONG.get(attack_element, "")) == target_element:
		return 1.5
	if str(STRONG.get(target_element, "")) == attack_element:
		return 0.75
	return 1.0


static func mitigate(amount: float, def_value: float) -> float:
	var d := maxf(0.0, def_value)
	return amount * (1.0 - d / (d + DEF_K))
