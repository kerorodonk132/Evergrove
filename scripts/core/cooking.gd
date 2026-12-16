class_name Cooking
## Hana's cooking pot in Tansybrook. Monsters drop ingredients; Hana turns
## them into dishes; eating one gives a buff for MEAL_TIME seconds of play.
## One meal at a time, and it ends when your next Ashen Banner fight ends.
## Recipes you know stay through every rebirth (ingredients and dishes don't).

const MEAL_TIME := 600.0
const DROP_CHANCE := 0.1

## dish item -> what it needs and what it does.
const RECIPES := {
	"mochi_daifuku": {"needs": {"mochi_goo": 2, "meadow_herb": 1}, "effect": "max_hp", "mult": 1.10},
	"ember_ramen": {"needs": {"ember_pepper": 2, "mochi_goo": 1}, "effect": "atk", "mult": 1.08},
	"frost_sorbet": {"needs": {"frost_berry": 2, "wild_honey": 1}, "effect": "sp_regen", "mult": 1.30},
	"mushroom_soup": {"needs": {"glow_mushroom": 2, "meadow_herb": 1}, "effect": "potion_heal", "mult": 1.20},
	"honey_skewer": {"needs": {"wild_honey": 2, "ember_pepper": 1}, "effect": "move_speed", "mult": 1.10},
	"herb_omelette": {"needs": {"meadow_herb": 2, "glow_mushroom": 1}, "effect": "xp", "mult": 1.15},
}
## Known from the start; the rest come from recipe scrolls (bounty board).
const STARTING := ["mochi_daifuku", "mushroom_soup"]

## Which ingredient a monster might drop: by field, or by the tower biome's
## element.
const FIELD_INGREDIENT := {"field": "meadow_herb", "hollow": "glow_mushroom", "grove": "wild_honey"}
const ELEMENT_INGREDIENT := {"fire": "ember_pepper", "water": "frost_berry", "wind": "wild_honey", "earth": "meadow_herb"}


static func ingredient_for(map_id: String, element: String) -> String:
	if FIELD_INGREDIENT.has(map_id):
		return str(FIELD_INGREDIENT[map_id])
	return str(ELEMENT_INGREDIENT.get(element, "glow_mushroom"))


## Rolls an ingredient drop for a defeated monster.
static func roll_drop(m: Monster) -> void:
	if m is Rival or randf() >= DROP_CHANCE:
		return
	LootDrop.spawn(m.global_position, "item", ingredient_for(Game.current_map, str(m.info.get("element", ""))), 1)


static func can_cook(dish: String) -> bool:
	if not Game.recipes.has(dish):
		return false
	var needs: Dictionary = RECIPES[dish]["needs"]
	for ing in needs:
		if Game.item_count(str(ing)) < int(needs[ing]):
			return false
	return true


static func cook(dish: String) -> bool:
	if not can_cook(dish):
		return false
	var needs: Dictionary = RECIPES[dish]["needs"]
	for ing in needs:
		Game.remove_item(str(ing), int(needs[ing]))
	Game.add_item(dish, 1)
	Game.save_game()
	return true


static func needs_text(dish: String) -> String:
	var parts: Array = []
	var needs: Dictionary = RECIPES[dish]["needs"]
	for ing in needs:
		parts.append("%d %s" % [int(needs[ing]), Data.item_name(str(ing))])
	return ", ".join(parts)


static func eat(dish: String) -> bool:
	if not RECIPES.has(dish) or Game.item_count(dish) <= 0:
		return false
	Game.remove_item(dish, 1)
	Game.meal = {"id": dish, "left": MEAL_TIME}
	Sfx.play("potion")
	Game.toast.emit("You ate %s. %s" % [Data.item_name(dish), str(Data.item(dish).get("desc", ""))], Color(1.0, 0.85, 0.55))
	Game.changed.emit()
	return true


## Learns a recipe you don't know yet (a recipe scroll). Returns the dish or "".
static func learn_random() -> String:
	var unknown: Array = []
	for dish in RECIPES:
		if not Game.recipes.has(dish):
			unknown.append(dish)
	if unknown.is_empty():
		return ""
	var dish := str(unknown[randi() % unknown.size()])
	Game.recipes.append(dish)
	Game.toast.emit("New recipe: %s! Hana can cook it now." % Data.item_name(dish), Color(1.0, 0.85, 0.55))
	return dish


static func meal_mult(effect: String) -> float:
	if Game.meal.is_empty():
		return 1.0
	var r: Dictionary = RECIPES.get(str(Game.meal.get("id", "")), {})
	return float(r.get("mult", 1.0)) if str(r.get("effect", "")) == effect else 1.0


static func apply(d: Dictionary) -> void:
	for key in ["max_hp", "atk", "sp_regen", "move_speed"]:
		d[key] = float(d[key]) * meal_mult(str(key))
	d["potion_heal"] = float(d.get("potion_heal", 1.0)) * meal_mult("potion_heal")


## Called every frame of play: the meal wears off.
static func tick(delta: float) -> void:
	if Game.meal.is_empty():
		return
	Game.meal["left"] = float(Game.meal["left"]) - delta
	if float(Game.meal["left"]) <= 0.0:
		end_meal()


static func end_meal() -> void:
	if Game.meal.is_empty():
		return
	Game.meal = {}
	Game.toast.emit("Your meal has worn off.", Ui.MUTED)
	Game.changed.emit()
