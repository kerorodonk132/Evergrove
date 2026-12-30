# Thistlewake — Demo v0.24

A cute, Ragnarok-style action RPG demo made in Godot 4. Single-player, offline,
free to play. All art is drawn with code for now, so the project has no asset
files to buy or download; swap in pixel art later.

**Demo length:** about 20–30 minutes for the story, then the Nether Tower up to floor 50.
Tansybrook (town) → Mochi Meadow (field, levels 1–6) → Hollow Woods (north, levels 6–7)
→ Grove of the King (boss) → Nether Tower (post-game: floor 50 in the demo, 200 floors in
20 biomes in the full game).

The demo and the full game are built from the same code (`scripts/core/edition.gd`); the
full game adds the Acolyte and Thief, floors 51–200 and an endless mode, rebirth, and the
hooded figure.

Both update themselves: on Windows and Linux the title screen downloads and installs a new
build, and on Android it downloads the APK and opens Android's installer (your save is kept).
The game is in English and Bahasa Indonesia (title screen → Language).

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

Every build on `main` is also published on the repository's **Releases** page twice: the demo as
"Thistlewake vX (build N)" and the full game as "Thistlewake vX FULL (build N)" (files named
`Thistlewake-full-…`). Both are public, and each copy of the game updates itself from its own
releases: the demo from the demo's, the full game from the full game's.

The **android** build (`thistlewake-android`) is an APK: copy it to your phone, open it and allow
"install unknown apps" for your browser or file manager. It is signed with a test key
(`tools/test-signing.keystore`, password `android`) so new versions install over old ones and keep
your save. Make your own private release key before publishing on Google Play.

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

- Three jobs in the demo (Swordsman, Mage, Archer) and five in the full game, picked at the start and
  switchable any time at the Job Guild in town:

| Job | Difficulty | Main stat | Active skills | Passive skills |
| --- | --- | --- | --- | --- |
| Swordsman | Easy | STR | Bash, Whirl Strike, Guard | Sword Mastery, Toughness, Riposte |
| Mage | Normal | INT | Fire Bolt, Frost Nova, Thunderstorm | Spell Mastery, Mana Flow, Arcane Shield |
| Archer | Easy | DEX | Double Shot, Arrow Rain, Charge Arrow | Sharp Eye, Steady Aim, Fleet Foot |
| Acolyte | Normal | INT | Heal, Holy Light, Blessing | Divine Protection, Demon Bane, Mace Mastery |
| Thief | Hard | AGI | Envenom, Cloak, Backstab | Double Attack, Improve Dodge, Dagger Mastery |

- **Skill points:** every job level gives 1 point (10 per job). Learn skills or raise them to rank 3,
  then put 2 actives in your slots (U and I). Passives work on their own. At Job Lv 10 a job is
  mastered and its learned actives can be equipped by your other jobs (a Thief with Heal, a Mage with
  Bash...). Resetting is free in the menu's Skills tab.
- **Skill remodels:** at rank 3 every active skill can be turned into one of two other versions
  (30 in all: Cleave, Meteor, Pierce, Sanctuary, Plague, Smoke Bomb...). Change them in town in the
  Skills tab: the first pick is free, later changes cost a little gold. Each remodel trades something
  away; `sim/remodels.py` keeps every one within 15% of its base skill where it's strong.
  Skills borrowed from a mastered job always use their base form.
- Each job has its own job level and weapon; base level, stats and armor are shared. Free stat points
  (STR, AGI, VIT, INT, DEX, LUK) and a dodge roll with i-frames. **Perfect dodge:** roll just as a hit
  lands (a monster's attack or a tower hazard) and time slows for a moment, the roll's stamina comes back,
  and your next attack within 2 seconds is a sure critical hit (a blue glow at your feet and on ATK).
- 14 monsters with telegraphed attacks (hop slam, thorn shot, fan shot, dash, poison cloud, ground smash,
  targeted blasts) and the King Mochi boss (slam, roll, summon; faster in phase 2). Twin Mochi splits in two.
- **Level cap 500, Disgaea-style.** Big damage numbers (thousands, millions and up), multi-level jumps,
  stats up to 999 with +1/+10/+100 buttons. No rebirth in the demo.
- **Nether Tower** (west of town, opens after the boss; talk to Vex). 200 floors, monsters from level 13
  to 520, 3× XP. Every cleared floor gives your weapon +1 weapon level.
  **20 biomes**, a new one every 10 floors, each with its own look (ground, scenery, colour tint,
  weather), room layout and 15 monsters: five themed versions of the regular ones and ten of its own
  (220 tower monsters in all, drawn from 21 species, see `scripts/world/bestiary.gd`), plus a **rare
  monster** per biome. Each monster has a 5% chance to be the rare one (at most one per floor): it
  glows gold, wears a crown, has 4x HP and gives 8x XP and gold, 3 ore, 2 potions and a 25% card
  chance. Biomes: Violet Halls, Mossy Cellars,
  Mushroom Grotto, Sunken Garden, Ember Forge, Frost Hollow, Sandstone Ruins, Thorn Maze, Crystal
  Caverns, Bone Catacombs, Storm Ramparts, Clockwork Workshop, Shadow Library, Floating Isles, Coral
  Depths, Ashen Barracks, Poison Bog, Molten Core, Starlit Observatory and The Summit
  (`scripts/world/biomes.gd`).
  Every 10th floor is guarded by the **Ashen Banner**, a rival party that comes back stronger every time:
  Garrick (swordsman), Wren (mage) and Ilse (priest) from floor 10, Vey (assassin) from 20, Dorran
  (paladin) from 30, skill remodels from 50, and their leader Marshal Corvin on floor 200. Their
  teamwork grows with the tower's tactics tiers (Dorran guards Ilse, they gang up on your weakest
  companion, Wren freezes you when you drink a potion, Dorran taunts your companions). Every move has
  a tell: interrupt Ilse's heal with a big hit, stun or pin; Dorran's shield only blocks from the front;
  Vey flashes before he dives. They step out of your area warnings (Meteor, Arrow Rain, Thunderstorm)
  unless they're busy attacking, casting or healing, so time your big spells. Wren needs a clear line
  to cast: hide behind the bigger scenery on boss floors. Their cooldowns run 20% faster than other
  monsters'. Level-ups don't heal while any of them stands, and companions who go down stay down until
  the fight ends. **Losing to the Banner costs half your gold, all your potions, and sends you back to
  the floor after the last Banner you beat** (floor 21 if they beat you on floor 30), and the tower
  exit is sealed until they fall.
  Routes: after each floor, pick a portal for the next floor, the risky route (+5 floors) or the very risky
  route (+10) for much more XP. Your route sticks until you change it, and routes never skip a boss floor.
  Skipped floors still count for weapon mastery.
  Monsters learn a new trick every 40 floors.
- **Tower hazards**: monsters are a nuisance; the ground is the danger. Each biome has its own:
  explosive barrels (Violet Halls; hit one, step back, and it takes the monsters next to it with it),
  falling rocks (Mossy Cellars), poison spore mushrooms (Mushroom Grotto), deep water that slows
  everyone and rises with the tide (Sunken Garden), and lava cracks and fire jets (Ember Forge). Every
  hazard warns first, hurts by a share of max HP (so out-levelling a floor doesn't make it harmless),
  hurts monsters too, and a dodge roll gets you through. Each biome gets nastier over its ten floors.
  The Ashen Banner and your companions step out of danger; ordinary monsters don't. (The full game's
  other 15 biomes get theirs later.)
- **The hooded figure** (full game): after floor 50 he turns up alone on random floors and fights
  everything there, the Banner and you included. He's you from a distant future, so he has read every
  habit you have (keeping your distance, rolling, drinking potions, your favourite element) and answers
  each one; he spares you at 1 HP for a quarter of your gold. While he's on a floor the way up stays
  shut (only the exit opens) until you drive him off; he teleports away 2.5 minutes after he appears.
  In the demo you only glimpse him once, right after King Mochi.
- **Rebirth** (full game): falling above floor 50 starts a new life at level 1 with your gear and
  part of your stats, deeper in the tower each time, and your past self waits where you fell.
- **Sound and music**: original effects and three music loops, all generated by `tools/make_audio.py`.
  Turn them on or off in the menu (Help tab).
- Red Potions restore 10% of max HP (at least 70), one per second.
- Card system: 1 fragment per defeat, 20 fragments craft the card, rare card drops; insert cards into weapon/armor.
- **Gear (v0.11):** every gear stat is a percentage from 1% to 15%, so no item fades as numbers grow.
  Weapons add Attack, armor cuts damage taken, garments add Max HP, shoes add move speed; tiers 1-5
  (T1 starting gear, T2 from Pim, T3/T4/T5 forged by Gaspar after your first clear of floor 40/100/160).
  Two accessory slots hold keepsakes dropped by the Ashen Banner (30% a win; Corvin's Seal at floor 200).
  Refine belongs to the slot (+1% a level, up to +5), and weapon mastery belongs to the job
  (+0.1% Attack a level, up to 100), so a new item never loses progress. The Ashen Banner wears the gear
  you're expected to have on each floor.
- **Bag tab:** your hero drawn big in the middle wearing their gear, with ten slots on both sides
  (Head, Weapon, Weapon card, Garment, Accessory | Armor, Armor card, Shoes, Accessory, Title) and the
  bag on the right with Gear / Cards / Items tabs. Tap anything for its detail card: tier, slot refine,
  mastery, card socket, a Now/After stat compare, and Equip / Take off / Insert / Remove / Drink.
  Tap an empty slot to see only what fits it. Hats are tried on the hero while selected.
- Elements: Fire > Earth > Wind > Water > Fire, and Holy ↔ Shadow.
- Safe slot refining +0 to +5 (failures never break anything and raise the next chance).
- **Party of 3:** recruit up to 2 companions in town: Brann (tank, pulls monsters onto himself),
  Sena (healer) and Kit (archer). Their stats follow yours. They choose their own tactics: Brann pulls
  enemies off whoever they're hurting (weakest first) and taunts when it helps, Sena stays behind you out
  of reach and heals, Kit hunts healers and casters, finishes the weak and shoots to stop an enemy's
  heal. Anyone badly hurt falls back behind you. The HUD shows what each one is doing.
- **Guided start** for new characters (move, attack, roll, skill, menu, talk), with a replay button.
- **Settings tab:** music and sound volume, touch button size and opacity, vibration on hit,
  tutorial hints, FPS counter, and a Send feedback button.
- **Album tab:** 24 achievements that unlock titles shown under your name, plus a card album
  showing which cards you've found.
- Shop, smith, free stat reset, cosmetic headgear (Flower Hat, Mochi Crown).
- Auto-save on every map change, plus Save in the menu.

## Where things are

| Folder | What's inside |
| --- | --- |
| `scripts/autoload/data.gd` | All monsters, items, cards and skills. Tune numbers here. |
| `scripts/autoload/game.gd` | Player progress, stat formulas, saving, controls. |
| `scripts/core/combat_math.gd` | The damage formula and element table. |
| `scripts/entities/` | Player, monsters, the boss, companions (Brann, Sena, Kit), the Ashen Banner (`rival.gd`). |
| `scripts/world/map_builder.gd` | The maps' layouts (town, meadow, Hollow Woods, grove, tower). |
| `scripts/ui/` | HUD, menu, dialogs, touch controls, title screen. |
| `scripts/main.gd` | Game flow, NPC conversations, death and the demo ending. |

## On screen

The pause menu is a wooden storybook: tabs are bookmarks with drawn icons down the left side, each
tab is written on a parchment page (the Bag sits on a leather inset), and the book pops open and
the pages slide in. The Status tab is a character sheet: a level medallion, an XP bar, a card per
stat with its own colour, and your totals counting up. Buttons everywhere are carved wood that
squash when you press them.
The title screen is a painted dusk: Tansybrook's roofs and chimney smoke, the Nether Tower on the
horizon, thistles and drifting thistle seeds, with the buttons on a wooden signboard under the logo.
In play, the HUD is dark wood with a gold inlay and your level on a medallion; the touch buttons are
wooden discs with drawn icons (a sword, a roll, a potion with its count, a speech bubble, and a
symbol for each skill). Messages sit on parchment ribbons, each new area's name drops in on a big
banner, and townsfolk chatter in parchment bubbles.
Talk windows (townsfolk, the shop, Gaspar's forge, the Job Guild, warnings) are sheets of parchment
with the speaker's name on a wooden plaque; they pop up and their words write themselves in (tap to
show it all at once).

At most two messages show at once; the rest wait their turn, and a repeated message counts up
("x3") instead of stacking. Quick hits on one target add up into one damage number, big numbers are
shortened (12.4K, 3.10M) and only ten show at a time. The status panel fades when a monster is behind
it. The Status tab shows plain numbers, never the formulas behind them.

## Found a bug?

Open the game in Godot, play until it breaks, then copy the red error from the
**Debugger** panel at the bottom. Paste it to Claude with what you were doing.

**If the game closes by itself on a phone:** open it again. The title screen
says "Sorry about that" and shows the game's last steps before it closed.
Tap **Send crash report** to open a pre-filled GitHub issue (you need to be
signed in to GitHub), then press Create. The steps come from
`scripts/core/crash_trail.gd`, which writes each important step to
`user://trail.txt` and saves it to disk straight away, so even a hard crash
can't lose them.

## License

Copyright (c) 2026 kerorodonk132. **All rights reserved.**

This is not open source. You may read the code here and play the builds
published on the Releases page, for free and for your own use. You may not
sell, re-upload, share copies of, or reuse any part of the game (code, art,
sound, music or text) without written permission. See [LICENSE](LICENSE) for
the full terms.

The game is made with [Godot Engine](https://godotengine.org/license) (MIT);
its licence notices are shown in the game under "About & licenses".
