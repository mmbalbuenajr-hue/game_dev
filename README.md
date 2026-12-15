# Medieval Monster Hunting RPG (working title)

A top-down, dark-medieval pixel-art sandbox RPG about preparation, exploration, monster-specific gear and a player-built settlement.

**Loop:** Explore → Discover → Prepare → Hunt → Harvest → Forge → Expand

## Setup (everyone)

1. Install **Godot 4.8-stable, standard build** (not .NET) from https://godotengine.org/download/archive/4.8-stable/
2. Clone this repo, then in Godot: **Import** → pick `project.godot`.
3. Press **F5**. You should see "Prototype - foundation".

### Version rule
Everyone uses the exact same Godot version. When a 4.8.x patch comes out, we update together.
Do **not** open the project in a newer minor version (4.9+) until the team agrees to migrate.

## Project settings (already applied)

| Setting | Value | Why |
|---|---|---|
| Renderer | Compatibility | Runs on almost any Windows PC; supports 2D lights |
| Base resolution | 640×360, integer scaling | Crisp pixels at 720p / 1080p / 1440p |
| Texture filter | Nearest | No blurry pixel art |
| 2D pixel snap | On | No sprite shimmer when the camera moves |

Input actions: `move_up/down/left/right` (WASD + arrows), `attack` (J / left mouse), `dodge` (Space), `interact` (E), `inventory` (Tab / I), `pause` (Esc).

Physics layers: 1 world, 2 player, 3 enemies, 4 player_hitbox, 5 enemy_hitbox, 6 pickups, 7 interactables.

To re-apply settings from code: `godot --headless --path . --script res://tools/apply_project_settings.gd`

## Folder layout

```
game/        Scenes + scripts, grouped by feature (scene and its script live together)
  main/        entry scene
  autoload/    global singletons (game state, save/load, events)
  player/  combat/  monsters/  items/  settlement/  farming/  world/  ui/
data/        Designer-editable data: monster stats, items, recipes
assets/      Art (PixelLab exports), audio, fonts
tests/       Automated tests
tools/       Editor/CLI helper scripts
docs/        Design notes
```

## Git workflow

- `main` always opens and runs.
- Work on a branch (`feature/player-movement`, `fix/dodge-cancel`), open a pull request, merge when it runs.
- Commit `.uid` files that Godot creates next to scripts and resources. Never commit `.godot/`.
- Pull before you open Godot; save and close scenes before switching branches.

## Team

- **Manny** — development & visual design (Godot, Claude Code, PixelLab, UI, architecture)
- **Game designer** — monsters, mechanics, boss patterns, biomes, recipes, narrative
- **QA** — build testing, bug reports, loadout/difficulty/progression review
