class_name Ghost
extends Rival
## Your past self: when you fall above floor 50 (and are reborn), the life you
## lost waits on that floor as a pale copy of you. It appears once the floor
## is clear, fights alone, and is optional: leave and it waits for next time.
## Beat it for a memory chest. It's as strong as a character of your level at
## that floor, without the tower's extra toughness, and a bit tougher for each
## companion you bring.

## There's no Banner archer: an archer's ghost fights at range like Wren.
const ROLE_FOR_JOB := {
	"swordsman": "swordsman", "mage": "mage", "archer": "mage", "acolyte": "priest", "thief": "assassin",
}
## The share of a whole Ashen Banner's HP the ghost gets at its floor. With
## ATK_SCALE 1.5, a well-played character wins in about 0.5-2 minutes using
## a handful of potions; rarely loses (the "ghost" simulation, Dec 2026).
const HP_SHARE := 1.5
## Per companion with you: more HP and harder hits.
const COMPANION_HP := 0.35
const COMPANION_ATK := 0.15
## The memory chest: a share of the gold you had when you fell, and fragments.
const GOLD_SHARE := 0.25
const FRAGMENT_KINDS := 3
const FRAGMENTS_EACH := 3
const PALE := Color(0.72, 0.85, 1.0, 0.62)

static var hp_share := HP_SHARE
## How hard it hits compared with one Banner member of its role.
const ATK_SCALE := 1.5
static var atk_scale := ATK_SCALE

var life := 0
var gold_at_death := 0
## Your class when you fell: it looks like you, from your class's sheet.
var job_id := "swordsman"


func setup_ghost(snap: Dictionary, pos: Vector2, companions: int) -> void:
	job_id = str(snap.get("job", "swordsman"))
	var r := str(ROLE_FOR_JOB.get(job_id, "swordsman"))
	var f := int(snap.get("floor", GameMap.POWER_FROM + 1))
	setup_rival(r, pos, int(snap.get("level", GameMap.floor_level(f))), f, float(ROLES[r]["hp"]) / hp_share)
	# None of the tower's extra toughness: it's you, as you were.
	max_hp /= power
	atk /= power
	power = 1.0
	atk *= atk_scale
	max_hp *= 1.0 + COMPANION_HP * float(companions)
	atk *= 1.0 + COMPANION_ATK * float(companions)
	hp = max_hp
	life = int(snap.get("life", 1))
	gold_at_death = int(snap.get("gold", 0))
	kind = "ghost"
	display_name = "Your past self"
	xp_reward = maxi(1, int(float(xp_reward) * 0.5))


func _look_sheet() -> Texture2D:
	var mine := Player.sprite_sheet(job_id)
	return mine if mine != null else super()


func _look_frame(sheet: Texture2D, anim: String, frame: int, side: float, tint: Color) -> void:
	if sheet == Player.sprite_sheet(job_id):
		Player.draw_sheet_frame(self, sheet, anim, frame, side, 0.0, tint, Vector2(0.0, 14.0))
	else:
		super(sheet, anim, frame, side, tint)


func _ready() -> void:
	super()
	# Not part of the Ashen Banner: no team, no boss bar, no Banner rules.
	remove_from_group("rival")
	Game.rivals.erase(self)
	modulate = PALE


func _on_death() -> void:
	Sfx.play("fanfare")
	if Fx.squad != null:
		Fx.squad.forget(self)
	Game.kills += 1
	Game.gain_xp(maxi(1, int(float(xp_reward) * xp_bonus)))
	var gold := int(float(gold_at_death) * GOLD_SHARE)
	if gold > 0:
		LootDrop.spawn(global_position, "gold", "", gold)
	var kinds: Array = Bestiary.ids_for_biome(Biomes.index_for_floor(rfloor)).duplicate()
	kinds.shuffle()
	for i in mini(FRAGMENT_KINDS, kinds.size()):
		for n in FRAGMENTS_EACH:
			Game.add_fragment(str(kinds[i]))
	Fx.text(global_position + Vector2(0.0, -50.0), "Laid to rest", Color(0.8, 0.9, 1.0), 18)
	Fx.burst(global_position, Color(0.75, 0.88, 1.0), 70.0, 0.7)
	Game.toast.emit("Your past self is laid to rest. It leaves a memory chest: gold and card fragments.", Color(0.75, 0.88, 1.0))
	Game.ghost = {}
	Game.unlock("laid_to_rest")
	Game.save_game()
	Game.changed.emit()
	queue_free()
