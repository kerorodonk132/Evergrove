# Hero sheet tools

Turns a hero sprite sheet (one row per class: idle, walk, attack, dodge,
fallen, back view) into the frames the game draws:
`assets/heroes/<job>/<anim>_<k>.png`, all on one canvas with the feet at the
same point (see `Player.HERO_FEET`, `HERO_SCALE`, `HERO_ANIMS`).

1. `cut.py` finds each frame's columns (the row and section positions at the
   top are for the first test sheet: change them for a new sheet).
2. `build_assets.py <out dir>` cuts along the gaps between figures, wipes the
   row labels and stray bits of neighbours, and lines the frames up.

With no `assets/heroes` folder the game draws the hero in code, as before.
`.github/workflows/showcase.yml` records every class in town to check a sheet.
