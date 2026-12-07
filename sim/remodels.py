"""Remodel balance check. (Blessing rows compare your total damage multiplier.)

For every active skill, compares each remodel's damage per second with the
base skill (both at rank 3, same cooldown rules), in two situations:
  pack   - 3 monsters around you (normal tower floors)
  single - one tough target (focusing one rival, a field boss)
"average" weights them 70/30 like a climb: mostly packs.
Coverage numbers = how many enemies a shape usually hits.
"""
SP = 1.3          # typical skill power (INT/DEX bonuses) - poison doesn't get it
W_PACK, W_SINGLE = 0.7, 0.3
UNHOLY_SHARE = 3 / 14   # tower kinds that are undead, demon or spirit

def rows():
    R = []
    def add(job, skill, form, single, pack, cd, kind="damage", note=""):
        R.append(dict(job=job, skill=skill, form=form, single=single / cd, pack=pack / cd, kind=kind, note=note))
    # ---------------- Swordsman
    add("Swordsman", "Bash", "base", 220, 220 * 1.6, 2.5)
    add("Swordsman", "Bash", "Cleave", 145, 145 * 2.6, 2.5)
    add("Swordsman", "Bash", "Shield Slam", 120, 120 * 1.6, 2.5, "control", "2.5 s stun")
    add("Swordsman", "Whirl", "base", 160, 160 * 3, 6.0)
    add("Swordsman", "Whirl", "Cyclone", 4 * 45, 4 * 45 * 2.6, 6.0)
    add("Swordsman", "Whirl", "Taunting Spin", 80, 80 * 3, 6.0, "control", "pulls aggro 4 s")
    # Guard deals no damage; Counter Guard adds counter hits (~3 hits blocked in 2 s)
    add("Swordsman", "Guard", "base", 0, 0, 12.0, "defence", "5 s, -70% damage")
    add("Swordsman", "Guard", "Counter Guard", 3 * 120, 3 * 120 * 1.5, 12.0, "defence", "2 s, counters")
    add("Swordsman", "Guard", "Rally", 0, 0, 12.0, "defence", "-40% for party")
    # ---------------- Mage
    add("Mage", "Fire Bolt", "base", 200, 200, 1.4)
    add("Mage", "Fire Bolt", "Meteor", 90 * 0.85, 90 * 2.6 * 0.9, 1.4, note="2x SP")
    add("Mage", "Fire Bolt", "Chain Fire", 75, 75 * 3, 1.4)
    add("Mage", "Frost Nova", "base", 110, 110 * 3, 8.0, "control", "3 s freeze")
    add("Mage", "Frost Nova", "Frost Wall", 80, 80 * 1.5, 8.0, "control", "wall 4 s")
    add("Mage", "Frost Nova", "Shatter", 110 * 1.15, 110 * 3 * 1.15, 8.0, "control", "1.5 s freeze, +30% taken")
    add("Mage", "Thunderstorm", "base", 120 * 1.3, 120 * 4.5, 9.0)
    add("Mage", "Thunderstorm", "Spear", 300, 300 * 1.3, 9.0 * 1.7)
    add("Mage", "Thunderstorm", "Storm Cloud", 6 * 30, 6 * 30, 9.0)
    # ---------------- Archer
    add("Archer", "Double Shot", "base", 2 * 130, 2 * 130 * 1.1, 2.0)
    add("Archer", "Double Shot", "Scatter", 70 * 2.2, 70 * 4, 2.0)
    add("Archer", "Double Shot", "Pierce", 160, 160 * 2, 2.0)
    add("Archer", "Arrow Rain", "base", 260, 260 * 3, 7.0)
    add("Archer", "Arrow Rain", "Lingering Rain", 130 + 3 * 50, 130 * 3 + 3 * 50 * 2.4, 7.0, note="+slow")
    add("Archer", "Arrow Rain", "Arrow Storm", 180, 180 * 3, 7.0, "control", "pushes away")
    add("Archer", "Charge Arrow", "base", 300, 300, 5.0)
    snipe = 250 + 250 * 0.8          # usually released at ~1.6 s
    add("Archer", "Charge Arrow", "Snipe", snipe, snipe, 5.0 * 1.15 + 1.6)
    add("Archer", "Charge Arrow", "Pin Shot", 270, 270, 5.0, "control", "2 s root")
    # ---------------- Acolyte (Heal: healing per second instead of damage)
    add("Acolyte", "Heal", "base", 100, 100 * 2, 4.0, "healing")
    add("Acolyte", "Heal", "Sanctuary", 6 * 25, 6 * 25 * 2, 4.0 * 1.5, "healing", "over 6 s")
    add("Acolyte", "Heal", "Quick Prayer", 50, 50 * 2, 4.0 * 0.5, "healing")
    add("Acolyte", "Holy Light", "base", 300, 300, 3.5)
    ex = UNHOLY_SHARE * 345 + (1 - UNHOLY_SHARE) * 270
    add("Acolyte", "Holy Light", "Exorcism", ex, ex, 3.5, note="345% unholy / 270% others")
    add("Acolyte", "Holy Light", "Holy Cross", 95 * 2, 95 * 3.5, 3.5)
    add("Acolyte", "Blessing", "base", 125, 125, 1.0, "buff", "+25% dmg, -25% taken, 12 s")
    add("Acolyte", "Blessing", "Party Blessing", 100 + 25 * 8 / 12, 100 + 25 * 8 / 12, 1.0, "buff", "8 s, whole party")
    add("Acolyte", "Blessing", "Battle Hymn", 140, 140, 1.0, "buff", "+40% dmg, no -taken")
    # ---------------- Thief  (poison: 5 ticks of 0.3 atk, refreshed every 3 s so ~3 ticks count)
    hit, tick = 150 * SP, 30
    add("Thief", "Envenom", "base", hit + 3 * tick, (hit + 3 * tick) * 1.4, 3.0)
    p_hit = 120 * SP
    spread = 2 * 0.5 * 5 * tick * 0.5            # 2 neighbours, half poison, ~half die while poisoned
    add("Thief", "Envenom", "Plague", p_hit + 3 * tick, (p_hit + 3 * tick) * 1.4 + spread, 3.0)
    add("Thief", "Envenom", "Venom Burst", 120 * SP + 2 * tick + 3 * tick, (120 * SP + 5 * tick) * 1.4, 3.0)
    # Cloak: value = extra damage from the ambush on the next hit (Backstab 250% x 1.3)
    nxt = 250 * SP
    add("Thief", "Cloak", "base", nxt * 1.0, nxt * 1.0, 10.0, "damage", "ambush x2.0 + sure crit")
    add("Thief", "Cloak", "Smoke Bomb", 0, 0, 10.0, "escape", "party vanishes 3 s")
    add("Thief", "Cloak", "Quick Fade", nxt * 0.5, nxt * 0.5, 5.0, "damage", "ambush x1.5 + sure crit")
    add("Thief", "Backstab", "base", 250, 250 * 1.5, 4.0)
    add("Thief", "Backstab", "Shadow Step", 200, 200 * 1.5, 4.0, note="2x range, blinks back")
    add("Thief", "Backstab", "Gouge", 170, 170 * 1.5, 4.0, "control", "1.5 s stun")
    return R

def main():
    R = rows()
    base = {}
    print(f"{'skill':14} {'form':16} {'single':>7} {'pack':>7} {'average':>8}  kind / note")
    for r in R:
        if r["form"] == "base":
            base[r["skill"]] = r
        b = base[r["skill"]]
        def pct(k):
            return "   —" if b[k] == 0 else f"{100 * r[k] / b[k]:6.0f}%"
        avg_b = W_PACK * b["pack"] + W_SINGLE * b["single"]
        avg_r = W_PACK * r["pack"] + W_SINGLE * r["single"]
        avg = "    —" if avg_b == 0 else f"{100 * avg_r / avg_b:7.0f}%"
        print(f"{r['skill']:14} {r['form']:16} {pct('single'):>7} {pct('pack'):>7} {avg:>8}  {r['kind']} {r['note']}")

if __name__ == "__main__":
    main()
