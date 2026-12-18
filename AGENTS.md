# AGENTS.md — PixelWarrior

Instructions for AI coding agents (Codex, Claude Code, …) working in this repo. Read `README.md` and `docs/art-spec.md` first.

## Project

- Godot **4.8**, GDScript, GL Compatibility renderer, web-first. Native resolution 640×360, integer scaling. Full-screen HUD panels keep a 480×270 layout centered in the view (`hud.gd` `_off`).
- Game: 2D top-down action roguelite "遺失的色彩". Player text is Traditional Chinese (zh-TW).
- Nodes are currently built in code (`scripts/`), `scenes/main.tscn` is the entry point.

## Art rules (strict)

- Every sprite/tile: **at most 16 colors, all from one palette** in `art/palettes/*.hex`. Keep the palette index grouping documented in `docs/art-spec.md`.
- Hard pixels only: no anti-aliasing, gradients, blur or dithering. Characters have a 1px `0d0b10` outline. Use a flat `ff00ff` background for sprites.
- Sizes: tiles 16×16, player/normal enemy 32×32, elite 48×48, boss 64–128.
- Generated images go to `art/raw/`. Never put them straight into `assets/`; always run:
  ```
  tools/.venv/bin/python tools/pixelize.py art/raw/X.png --palette art/palettes/<theme>.hex \
    --canvas WxH --bg ff00ff --out art/processed/X.png --index-out assets/.../X_index.png
  ```
  It must print `OK`. The game only uses `*_index.png` + `shaders/palette_swap.gdshader`.
- Exception: promotional art (`art/promo/`, `assets/promo/cover.png`, used for the boot splash and README) is not a game sprite and is exempt from the palette rules.
- Original designs only: no characters, art or names from existing games.

## Code

- Use static typing where type inference fails (Godot errors on `:=` with untyped values).
- When spawning nodes as siblings, set `position` (local), not `global_position` before `add_child`.
- Touch: `scripts/ui/touch_controls.gd` presses the normal input actions; prompts use `GameInput.glyph(action)` so keyboard, pad and touch labels stay in sync. Web landscape lock / rotate prompt lives in the Web preset `html/head_include`.
- Physics layers live in `scripts/core/layers.gd`; palette colors for code-drawn VFX in `scripts/core/palette_lib.gd`.

## Verify before finishing

```
sh tools/check.sh
```
Imports the project, then runs the slice, trials, routes, hearts and touch suites headless (routes takes several minutes). Exit code 0 means everything passed; on failure it prints the log to check.

## Do not

- Do not commit, push, or rewrite git history; leave version control to the human / lead agent.
- Do not edit `.godot/`, `build/`, `tools/.venv/`, or licenses in `assets/fonts/`.
- Do not add assets without recording source and license in `docs/credits.md`.
