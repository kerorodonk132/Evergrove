# Thistlewake — Demo v0.3

A cute, Ragnarok-style action RPG demo made in Godot 4. Single-player, offline,
free to play. All art is drawn with code for now, so the project has no asset
files to buy or download; swap in pixel art later.

**Demo length:** about 20–30 minutes for the story, then as long as you like in the Nether Tower.
Tansybrook (town) → Mochi Meadow (field, levels 1–6) → Hollow Woods (north, levels 6–7)
→ Grove of the King (boss) → Nether Tower (post-game, 100 floors).

## Run it on your PC

1. Download **Godot 4.7** (standard version, not .NET) from https://godotengine.org/download
2. Open Godot → **Import** → pick this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (or the ▶ button) to play.

Godot also has an Android editor app, so you can open and run the project on a
phone or tablet.

## Build it with GitHub Actions (no PC export needed)

1. Push this folder to a GitHub repository (branch `main`).
2. Go to the **Actions** tab. The *Build demo* workflow runs on every push,
   or press **Run workflow**.
3. When it finishes, download **thistlewake-windows**, **thistlewake-linux** or
   **thistlewake-web** from the run's *Artifacts* section.

The **web** build runs in a browser, phones included. Upload the contents of
`thistlewake-web` to itch.io as an HTML game (zip the files, set "This file will
be played in the browser", viewport 1280 × 720).

## Controls

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | WASD / arrows | Left stick / D-pad | Drag on the left half |
| Attack | J / left click | X | ATK |
| Dodge roll | Space / K / Shift | A | ROLL |
| Skill 1 | U / 1 / right click | Y | left skill button |
| Skill 2 (Job Lv 3) | I / 2 | RB | top skill button |
| Red Potion | Q / 3 | LB | POT |
| Talk | E / F | B | TALK |
| Menu | Tab / Esc | Start | MENU |
| Toggle touch buttons | F2 | | |
| Show frame rate (FPS) | F3 | | |

## What's in the demo

- Five jobs, picked at the start and switchable any time at the Job Guild in town:

| Job | Difficulty | Attack | Skill 1 (Job Lv 1) | Skill 2 (Job Lv 3) | Main stat |
| --- | --- | --- | --- | --- | --- |
| Swordsman | Easy | Sword swing | Bash | Whirl Strike | STR |
| Mage | Normal | Magic bolt | Fire Bolt | Frost Nova (freezes) | INT |
| Archer | Easy | Arrows, longest range | Double Shot | Arrow Rain | DEX |
| Acolyte | Normal | Mace swing | Heal (you and Brann, up to 40% HP) | Holy Light | INT |
| Thief | Hard | Fast daggers, high crit | Envenom (poison) | Cloak (stealth, ambush crit) | AGI |

- Each job has its own job level and weapon; base level, stats and armor are shared. Free stat points
  (STR, AGI, VIT, INT, DEX, LUK) and a dodge roll with i-frames.
- 14 monsters with telegraphed attacks (hop slam, thorn shot, fan shot, dash, poison cloud, ground smash,
  targeted blasts) and the King Mochi boss (slam, roll, summon; faster in phase 2). Twin Mochi splits in two.
- **Level cap 500, Disgaea-style.** Big damage numbers (thousands, millions and up), multi-level jumps,
  stats up to 999 with +1/+10/+100 buttons. No rebirth in the demo.
- **Nether Tower** (west of town, opens after the boss; talk to Vex). 100 floors, each 6 monster levels
  higher than the last, a King Mochi every 10 floors, 3× XP. Every cleared floor gives your weapon +1 weapon level.
- Card system: 1 fragment per defeat, 20 fragments craft the card, rare card drops; slot cards into weapon/armor.
- Elements: Fire > Earth > Wind > Water > Fire, and Holy ↔ Shadow.
- Safe refining +0 to +5 (failures never break gear and raise the next chance).
- Brann, a free AI companion who tanks for you.
- Shop, smith, free stat reset, cosmetic headgear (Flower Hat, Mochi Crown).
- Auto-save on every map change, plus Save in the menu.

## Where things are

| Folder | What's inside |
| --- | --- |
| `scripts/autoload/data.gd` | All monsters, items, cards and skills. Tune numbers here. |
| `scripts/autoload/game.gd` | Player progress, stat formulas, saving, controls. |
| `scripts/core/combat_math.gd` | The damage formula and element table. |
| `scripts/entities/` | Player, monsters, the boss, Brann. |
| `scripts/world/map_builder.gd` | The maps' layouts (town, meadow, Hollow Woods, grove, tower). |
| `scripts/ui/` | HUD, menu, dialogs, touch controls, title screen. |
| `scripts/main.gd` | Game flow, NPC conversations, death and the demo ending. |

## Found a bug?

Open the game in Godot, play until it breaks, then copy the red error from the
**Debugger** panel at the bottom. Paste it to Claude with what you were doing.
