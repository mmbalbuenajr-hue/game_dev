# Riding

Code `game/mounts/`: `mount.gd` (`Mount`, group `mount`: this player's, `mounts`: everyone's), `mount_data.gd` (`MountData`),
`stable.gd` (`Stable`, made by `main.gd`: the lean-to south of the square, and the player's horse), `ride.gdshader` (legs astride).
Data `data/mounts/horse.tres` (speeds, stamina, designer-editable) and `horse_sheet.json` (written by the art tool: the saddle in every frame).
Art `assets/art/mounts/` (SOURCE.md), `tools/make_horse_art.py`.

- **F** beside the horse: up. **WASD** rides (118 px/s; he walks 90, runs 144), **Shift** gallops (214) on the horse's own stamina, which
  the stamina orb shows meanwhile; spent, it only trots until it has `fresh_again`. It gathers speed and turns wide at a gallop. **F**: down again
  (at a gate F opens the gate). **H** (`whistle`): it comes running, from just out of sight if it is far away or shut in.
- He fights on foot: R (combat stance) jumps down and draws; tools, dodging, fishing, building and eating wait. A torch in hand stays lit.
  A blow of 14% of his health (`thrown_by`) throws him and the horse shies. Knocked out, it goes home to the stable by itself.
- It won't go into houses (`_forbidden`), up stairs or into water; tall grass slows it less than him. Riderless it stands, strolls near its
  place, and stays where he left it. It leaves hoof prints (`Footprints.stamp`, foot 2) and shows on the maps as a horseshoe.
- The rider is the Player himself: he moves by `Mount.ride`, his figure is lifted onto the saddle by `Player.sit_at` (his place on the ground,
  camera and hits stay as they are). Ask `Player.is_riding()` where standing on his own feet matters.
- The horse is drawn just behind him, its head and neck (`*_front.png`) just before him.
- Co-op: every player has a horse of his own with its own place at the stable (`Stable.PLACES`); his PC moves it, the others see it (`tell_state` /
  `follow`, part of `Coop._send_state`).
- Saved: `mount` in `SaveGame.PARTS` (where it stands, its stamina).
- **Another animal**: sheets like the horse's (rows s, se, e, ne, n; 80x80 cells; clips idle, walk, gallop and their `_front`), its json, a
  `MountData`, and `Mount.make(data, player, at)`.
