# CLAUDE.md

Guidance for Claude (Claude Code or Claude app) working in this repo.

## Project
Top-down 2D pixel-art monster-hunting RPG. Three-person team. Core idea: a stronger weapon is not always the best weapon — monsters have per-element damage multipliers, armor sets have trade-offs, and preparation (crafting, cooking, potions) matters alongside player skill.

Current goal: **first playable hunt** — find and house the blacksmith, prepare a loadout, defeat a monster, forge its gear, use it on the next hunt. Do not build beyond the current milestone without asking.

## Engine
- **Godot 4.8-stable, standard build, GDScript only.** Never change `config/features` or upgrade the engine version.
- Renderer: Compatibility. Base resolution 640×360, integer scaling, Nearest filtering, 2D pixel snap.
- Headless checks:
  - Import / parse: `godot --headless --path . --import`
  - Run briefly: `godot --headless --path . --quit-after 5`
  - Re-apply settings: `godot --headless --path . --script res://tools/apply_project_settings.gd`
  - Movement smoke test: `godot --headless --path . --script res://tests/movement_smoke_test.gd` (must print PASS)

## Current prototype content
- Player: `game/player/player.tscn` (temporary "Female Adventurer" sprite, 6 facings, 48×64 frames, origin at feet).
- Temporary world: `game/world/test_map.tscn`, built by `tools/build_prototype_scenes.gd` from generated 16×16 placeholder tiles (`tools/gen_placeholder_tiles.py`). Re-running the build script overwrites the scenes; after hand-editing them in the editor, don't re-run it.
- Tile size for now: 16×16.

## Conventions
- Static typing everywhere (`var hp: int`, `func f(x: float) -> void`). Untyped declarations warn.
- Feature folders under `game/`; a scene and its script live side by side, snake_case filenames.
- Game data (monster multipliers, item stats, recipes) lives in `data/` as Resources, not hard-coded in scripts, so the designer can edit it.
- Damage rule: `effective_hit = base_damage × monster_multiplier[element]`. Resistances reduce incoming damage, capped at 75%.
- Use the named physics layers and input actions from `project.godot`; don't add raw keycodes in scripts.
- Prefer signals over direct node paths between features. Keep autoloads few.
- Commit `.uid` files. Never commit `.godot/`.

## Art (PixelLab)
Art standards are not finalized yet (tile size, sprite size, palette, directions). Ask before generating production assets. Exports go in `assets/art/<category>/`.

## Git
Work on a branch and open a PR; `main` must always import and run headless without errors.
