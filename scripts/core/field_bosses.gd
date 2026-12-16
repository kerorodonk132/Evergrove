class_name FieldBosses
## Field bosses (Ragnarok's MVPs): once the King Mochi has fallen, a giant
## version of a local monster roams each field. It's scaled to your level,
## comes back RESPAWN seconds of play after you beat it, and drops its card
## more often than anything else, plus fragments and cooking ingredients.

const RESPAWN := 600.0
const HP_MULT := 110.0
const ATK_MULT := 3.5
## Gear and refining outgrow plain level scaling, so a field boss gets a bit
## more HP the higher your level (x1 up to level 36, about x2 at 270,
## x2.5 at 520). Without it the fight shrinks from a minute to 25 seconds.
const LEVEL_REF := 36.0
const LEVEL_GROWTH := 0.55
const DEF_MULT := 1.2
const SIZE := 1.8
const REWARD := 12.0
const CARD_CHANCE := 0.4
## Strength: two levels above yours, then HP_MULT / ATK_MULT on top, each
## boss's own "hp" factor (so all three take about as long) and level_factor().
## No tower power: the tower gets harder floor by floor, a field boss stays
## about the same fight (battle simulator: ~30-60 s, a good player ends around
## half HP after a potion or two).
## The numbers in use (the battle simulator can try others: fb_hp=, fb_atk=).
static var hp_mult := HP_MULT
static var atk_mult := ATK_MULT

## map id -> the boss: which monster it's a giant of, its name and where it waits.
const BOSSES := {
	"field": {"kind": "mochi", "name": "Gloop, the Great Mochi", "pos": Vector2(1400.0, 900.0), "hp": 1.0},
	"hollow": {"kind": "nightwing", "name": "The Nightmother", "pos": Vector2(1100.0, 650.0), "hp": 2.0},
	"grove": {"kind": "thornling", "name": "Old Thornback", "pos": Vector2(700.0, 760.0), "hp": 2.0},
}


static func ready_on(map_id: String) -> bool:
	if not BOSSES.has(map_id) or Game.boss_kills <= 0:
		return false
	return Game.play_time >= float(Game.field_boss_next.get(map_id, 0.0))


## Spawns the field's boss if it's due. Returns it, or null.
static func spawn_on(map: GameMap) -> Monster:
	if not ready_on(map.map_id):
		return null
	var b: Dictionary = BOSSES[map.map_id]
	var m := FieldBoss.new()
	m.setup_boss(map.map_id, str(b["kind"]), b["pos"], maxi(8, Game.level + 2))
	m.max_hp *= hp_mult * float(b["hp"]) * level_factor(Game.level)
	m.hp = m.max_hp
	m.atk *= atk_mult
	m.def_value *= DEF_MULT
	m.xp_reward = int(float(m.xp_reward) * REWARD)
	m.gold_scale = REWARD
	m.display_name = str(b["name"])
	m.respawns = false
	m.scale = Vector2(SIZE, SIZE)
	# Monster._on_death calls on_boss_died() for monsters with this meta.
	m.set_meta("field_boss", map.map_id)
	map.entities.add_child(m)
	Game.toast.emit("A field boss roams here: %s!" % str(b["name"]), Color(1.0, 0.6, 0.4))
	return m


static func level_factor(lvl: int) -> float:
	return maxf(1.0, 1.0 + LEVEL_GROWTH * log(float(maxi(1, lvl)) / LEVEL_REF))


static func on_boss_died(m: Monster, map_id: String) -> void:
	Game.field_boss_next[map_id] = Game.play_time + RESPAWN
	Game.field_bosses_beaten += 1
	var at := m.global_position
	var kind := str(BOSSES[map_id]["kind"])
	for i in 10:
		Game.add_fragment(kind)
	for i in 3:
		LootDrop.spawn(at, "item", Cooking.ingredient_for(map_id, ""), 1)
	if randf() < CARD_CHANCE:
		LootDrop.spawn(at, "card", str(Data.monster(kind).get("card", "")), 1)
	Bounties.on_field_boss(map_id)
	Game.unlock("field_boss")
	Game.toast.emit("%s is down! It'll be back in a while." % m.display_name, Color(1.0, 0.85, 0.35))
	Game.save_game()
