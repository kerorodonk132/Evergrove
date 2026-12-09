"""Climbing the Nether Tower from floor 1 to 200, per job.

Reads the BANNERSIM lines of the "climb" experiment (Actions > Ashen Banner
simulation > experiment "climb"; save each job's log), fits a win chance for
every Banner floor, then plays 5,000 climbs per job and player type.

Rules modelled:
- Losing to the Banner: back to floor 1 with half your gold. Your level stays,
  so Banner floors you have already beaten are re-fought far over level and
  count as wins (they still cost time).
- Normal floors: a knock-out only sends you to town, so they never reset you.
- Gold: 12 monsters a floor (fewer below floor 30), ~3.5 x level^0.8 gold each,
  plus the Banner's drop. Gear tiers from the gear list unlock after the first
  win on floors 40 / 100 / 160 and are bought as soon as you can afford them.
  The fights assume the tier is bought on time; "late gear" counts how often a
  first-time Banner fight comes before the player could afford it.

Usage: python3 sim/climb.py swordsman.log mage.log ...
"""
import json
import sys

import numpy as np

JOBS = ["swordsman", "mage", "archer", "acolyte", "thief"]
PROFILES = [("good", "party"), ("good", "solo"), ("casual", "party"), ("casual", "solo")]
FLOORS = list(range(10, 201, 10))
TIER_COST = {3: 12000, 4: 36000, 5: 90000}  # weapon + armor + garment + shoes
UNLOCK = {40: 3, 100: 4, 160: 5}


def level(f):
    return 10 + round(2.55 * f)


def floor_gold(f):
    """Gold for clearing one normal floor (all monsters)."""
    count = 6 + min(6, f // 5)
    return count * 3.5 * level(f) ** 0.8


def banner_gold(f):
    return 160 * (level(f) / 8) ** 0.8


def planned_tier(f):
    return 5 if f > 160 else 4 if f > 100 else 3 if f > 40 else 2


def read(paths):
    rows = []
    for p in paths:
        for line in open(p, errors="ignore"):
            i = line.find("BANNERSIM {")
            if i >= 0:
                try:
                    rows.append(json.loads(line[i + 10:]))
                except json.JSONDecodeError:
                    pass  # the workflow's own command line, not a result
    rows = [r for r in rows if r.get("gear") in ("pct", "items")]
    # A timeout is the bot stuck behind rocks (maze biomes) at full health,
    # not a result a player would get: those fights are left out.
    return [r for r in rows if r["result"] in ("won", "lost")], [r for r in rows if r["result"] not in ("won", "lost")]


def features(f, party, good):
    x = (f - 100) / 100
    return np.array([1, x, x * x, party, good, party * x, good * x], dtype=float)


def fit(rows, lam=0.5):
    """Logistic regression (ridge) of win ~ floor, floor^2, party, good."""
    X = np.array([features(r["floor"], r["mode"] == "party", r["style"] == "good") for r in rows])
    y = np.array([1.0 if r["result"] == "won" else 0.0 for r in rows])
    w = np.zeros(X.shape[1])
    pen = np.full(X.shape[1], lam)
    pen[0] = 0.0
    for _ in range(50):
        p = 1 / (1 + np.exp(-X @ w))
        g = X.T @ (y - p) - pen * w
        H = -(X.T * (p * (1 - p))) @ X - np.diag(pen)
        w -= np.linalg.solve(H, g)
    return w


def win_chance(w, f, style, mode):
    return float(1 / (1 + np.exp(-features(f, mode == "party", style == "good") @ w)))


def climb(p, rng):
    """One climb. Returns resets, first-time fights, re-fights, late-gear fights, reset floors."""
    gold, owned, unlocked, best = 0.0, 2, 2, 0
    resets, fights, refights, late = 0, 0, 0, 0
    lost_at = []
    f = 1
    while best < 200:
        if f % 10:
            gold += floor_gold(f)
        elif f <= best:
            refights += 1
            gold += banner_gold(f)
        else:
            fights += 1
            if owned < planned_tier(f):
                late += 1
            if rng.random() < p[f]:
                best = f
                gold += banner_gold(f)
                unlocked = max(unlocked, UNLOCK.get(f, 0))
            else:
                resets += 1
                lost_at.append(f)
                gold //= 2
                f = 1
                continue
        while owned < unlocked and gold >= TIER_COST[owned + 1]:
            gold -= TIER_COST[owned + 1]
            owned += 1
        f += 1
    return resets, fights, refights, late, lost_at


def main(paths):
    rows, dropped = read(paths)
    rng = np.random.default_rng(1)
    print(f"{len(rows)} fights read, {len(dropped)} timeouts left out")
    for job in JOBS:
        jr = [r for r in rows if r["job"] == job]
        if not jr:
            continue
        print(f"\n== {job}: {sum(r['result'] == 'won' for r in jr)}/{len(jr)} fights won")
        for lo, hi in [(10, 50), (60, 100), (110, 150), (160, 200)]:
            band = [r for r in jr if lo <= r["floor"] <= hi]
            parts = []
            for style, mode in PROFILES:
                b = [r for r in band if r["style"] == style and r["mode"] == mode]
                parts.append(f"{style} {mode} {sum(r['result'] == 'won' for r in b)}/{len(b)}")
            print(f"  floors {lo}-{hi}: " + ", ".join(parts))
        losses = sum(r["result"] == "lost" for r in jr)
        if losses == 0:
            # No losses to fit a curve to: the "rule of three" gives a 95% upper
            # bound on the chance to lose one fight.
            worst = 3 / len(jr)
            print(f"  no losses: a fight is lost at most {worst:.1%} of the time (95% bound),"
                  f" so a climb with no reset happens at least {(1 - worst) ** len(FLOORS):.0%} of the time")
            continue
        w = fit(jr)
        for style, mode in PROFILES:
            p = {f: win_chance(w, f, style, mode) for f in FLOORS}
            n = 5000
            res = [climb(p, rng) for _ in range(n)]
            resets = np.array([r[0] for r in res])
            refights = np.array([r[2] for r in res])
            late = np.array([r[3] for r in res])
            lost = np.zeros(len(FLOORS))
            for r in res:
                for f in r[4]:
                    lost[FLOORS.index(f)] += 1
            worst = [f"{FLOORS[i]}" for i in np.argsort(-lost)[:3] if lost[i] > 0]
            flawless = float(np.prod([p[f] for f in FLOORS]))
            print(f"  {style:6} {mode:5}: no-reset climb {flawless:6.1%} | resets mean {resets.mean():5.1f}"
                  f" median {np.median(resets):4.0f} 90th {np.percentile(resets, 90):4.0f}"
                  f" | re-fights {refights.mean():6.0f} | late gear {late.mean():4.1f}"
                  f" | lowest p {min(p.values()):.2f} at {min(p, key=p.get)} | resets most at {', '.join(worst)}")
            print("     p by floor: " + " ".join(f"{p[f]:.2f}" for f in FLOORS))


if __name__ == "__main__":
    main(sys.argv[1:])
