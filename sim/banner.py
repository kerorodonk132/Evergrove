"""Ashen Banner vs the old tower King Mochi: how hard they try to hit you.

Damage is in units of the boss's attack value (same for both). Each line is
attempted damage per second if nothing is dodged; telegraphs can be dodged
the same way in both fights. The squad director lets only 3 members attack at
once (4 from floor 120), so the busiest 3-4 count.
"""
# King Mochi: slam 1.6 (~2.8 s cycle), roll 1.5 (~3.7 s), 1 summon in 7;
# phase 2 is 25% faster and adds goo rings (~1 shot of 0.8 lands per slam).
p1 = (3 * 1.6 + 3 * 1.5) / 7 / 3.1
p2 = p1 / 0.75 + 0.8 * (3 / 7) / (3.1 * 0.75)
km = (p1 + p2) / 2

def banner(scale, floor):
    members = {
        "Garrick (sword)": (2 * 0.55 + 0.8) / 3 / 1.5,
        "Wren (mage)": 0.45 / 2.4 + 0.45 / 7.0,
        "Ilse (priest)": 0.25 / 3.0,
        "Vey (assassin)": (0.7 + 2 * 0.35) / 5.45,
        "Dorran (paladin)": 0.5 / 2.2,
    }
    team = ["Garrick (sword)", "Wren (mage)", "Ilse (priest)"]
    if floor >= 20: team.append("Vey (assassin)")
    if floor >= 30: team.append("Dorran (paladin)")
    rates = sorted((members[m] * scale for m in team), reverse=True)
    slots = 4 if floor >= 120 else 3
    return sum(rates[:slots])

print(f"King Mochi (tower): {km:.2f} boss-attack per second")
for scale in (0.9, 0.7):
    print(f"Banner attack scale {scale}:", ", ".join(f"floor {f}: {banner(scale, f):.2f} ({banner(scale, f) / km * 100:.0f}%)" for f in (10, 20, 30, 120)))
# Chosen (rival.gd): 0.62 below floor 120, 0.55 from floor 120 (4 attackers at once).
chosen = {f: banner(0.55 if f >= 120 else 0.62, f) for f in (10, 20, 30, 120)}
print("Chosen:", ", ".join(f"floor {f}: {v / km * 100:.0f}% of King Mochi" for f, v in chosen.items()))
