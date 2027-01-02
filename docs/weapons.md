# Weapons

Manny's plan (2 Jan 2027): eight weapon classes, eight skills each, all worth playing against monsters, hordes, bosses and other hunters; and for every armor set a matching weapon of each
class. **Player skill decides, not the weapon.** His whole text: `docs/weapons_plan.md`. Combat itself: docs/combat.md, elements: docs/elements.md.

## Where it stands

| Phase | | |
|---|---|---|
| 1 | look at what is there, the table below | done |
| 2 | the frame for eight classes | done |
| 3 | Sword & Shield: 4 attacks, 2 moves, 2 that strengthen | done |
| 4 | Greatsword, Bow, Staff, Gauntlets, Dual Daggers, Spear, Battleaxe | done |
| 5 | the matching weapons for every armor set (29 x 8 = 232) | done |
| 6 | balance: measured on dummies ("Balance" below), fights by hand decide | first round done |
| 7 | polish | goes on with what Manny sees |

## The frame (Phase 2)

A class is one `WeaponClass` in `data/weapon_classes/`, on an item by `ItemData.weapon_class`. The player's code asks it for everything; no code may ask for a class by name.

- **Eight skills**, `skills` in the order of the keys; their role is their place (`ROLES`): 1 to 4 attack, 5 and 6 move, 7 and 8 strengthen. 5 to 8 do no harm, in no element. Keys 1 to 4 and Alt + 1 to 4
  (`KeyMap`, the player can change them); on the action bar a plain plate stands between the groups (`Hotbar.SKILL_SLOTS`). They take mana, never stamina, and each has its own rest. Together they may not take
  more than the 220 mana he has. Skills off the bar: `spare_skills`, never thrown away.
- **Its own body language**: `clips` (idle, walk, back, left, right, raise, hold, hold_walk, hit_light, hit_heavy, dodge, draw); what is missing there is the Sword & Shield's. A clip is made once in the 3D
  poses (`tools/make_moves.py`), for every armor and every weapon of the class: **no pictures are made for movements**.
- **Both hands** (`two_handed`): the shield stays on his back and gives him nothing. **Guarding with the weapon** (`weapon_guard`): no shield needed; how much it stops, how wide and for how long are the class's numbers.
- **One count of crowd control on everybody** (`data/combat/crowd_control.tres`), whoever does it with whatever: stuns 100, 60, 30 percent, then none for 6 s; stagger, knockback, throw, pull, launch, slow, root and freeze
  have rules of their own. Harm is never less for it. Monsters: `cc_resistance` for all, `control_resists` for one kind. Hunters in a duel: `Player.control`.
- **Fine tuning** without touching what a skill does: `WeaponClass.against_hunters / against_monsters / against_bosses`, `AttackData.hunters_harm / hunters_control / monsters_harm`. All 1.0 until fights say otherwise.
- **Arrows and spells**: `AttackData.Delivery.PROJECTILE` (Bow, Staff: speed, range, how many it goes through, `through_share` less for each) and AREA / ZONE with `place_range` (spells that are placed: `SpellSpot`).
- Test: `tests/weapons_test.gd`. It checks every class in the folder by itself and prints what each does on paper.

To change a class: its moves in `tools/moves_<class>.py` (then `tools/make_moves.py`), everything else in `tools/classes/<class>.gd`, then import and
`godot --headless --path . --script res://tools/weapon_classes_builder.gd -- again <class>`. `-- again` writes the files anew: hand-made changes in the .tres are lost, so make them in the class's file.

## What can be used again (Phase 1)

- **Movements**: one skeleton in 3D (`CharacterMoves`, 50 clips), seen from eight sides, smooth at any frame rate. Armor is pieces hung on it, so a new movement fits all sets at once.
- **Weapons in hand**: one picture each (`held_texture`, `grip`), placed by the skeleton; auras by element (`WeaponAura`); trails (`WeaponTrail`). Needed for new classes: a second grip (both hands on a greatsword, spear, staff),
  a bow that bends, fists that are drawn with the arms.
- **Looks**: `Bits` (small crisp specks for all twelve elements), `SpellArc` (sweeps), `SpellGround` (on the ground), `ImpactFx`, `Rubble`, `GlintFx`, `BoonAura`, `StatusLook`, hitstop and shaking.
- **What elements do**: the twelve statuses in `data/status/`.
- **Measures**: harm by type, armor, poise and weak moments, resistances to slash, blunt and pierce on every monster.

## Every armor set and its weapons

Files are named `<set>_<class>.tres` (sword and shield together count as one). The element of the set is the element of its weapons.

<!-- matrix -->
| Armor set | Element | Sword & Shield | Greatsword | Bow | Staff | Gauntlet | Dual Daggers | Spear | Battleaxe |
|---|---|---|---|---|---|---|---|---|---|
| Blood Thorn | blood | yes | yes | yes | yes | yes | yes | yes | yes |
| Ossuary Warrior | bone | yes | yes | yes | yes | yes | yes | yes | yes |
| Ram Skull Lord | bone | yes | yes | yes | yes | yes | yes | yes | yes |
| Grave Keeper | dark | yes | yes | yes | yes | yes | yes | yes | yes |
| Raven Oath | dark | yes | yes | yes | yes | yes | yes | yes | yes |
| Amber Beetle | earth | yes | yes | yes | yes | yes | yes | yes | yes |
| Living Furnace | fire | yes | yes | yes | yes | yes | yes | yes | yes |
| Pyre Knight | fire | yes | yes | yes | yes | yes | yes | yes | yes |
| White Bear Templar | frost | yes | yes | yes | yes | yes | yes | yes | yes |
| Dawn Herald | holy | yes | yes | yes | yes | yes | yes | yes | yes |
| Lantern Inquisitor | holy | yes | yes | yes | yes | yes | yes | yes | yes |
| White Lion | holy | yes | yes | yes | yes | yes | yes | yes | yes |
| Storm Sovereign | lightning | yes | yes | yes | yes | yes | yes | yes | yes |
| Ivy Templar | nature | yes | yes | yes | yes | yes | yes | yes | yes |
| Mushroom Hermit | nature | yes | yes | yes | yes | yes | yes | yes | yes |
| Knight | none (steel) | yes | yes | yes | yes | yes | yes | yes | yes |
| Rootwarden | none (steel) | yes | yes | yes | yes | yes | yes | yes | yes |
| Slimeguard | none (steel) | yes | yes | yes | yes | yes | yes | yes | yes |
| Wolfpelt | none (steel) | yes | yes | yes | yes | yes | yes | yes | yes |
| Plague Doctor | poison | yes | yes | yes | yes | yes | yes | yes | yes |
| Toad Lord | poison | yes | yes | yes | yes | yes | yes | yes | yes |
| Venom Alchemist | poison | yes | yes | yes | yes | yes | yes | yes | yes |
| Deep Sea Warrior | water | yes | yes | yes | yes | yes | yes | yes | yes |
| Drowned Captain | water | yes | yes | yes | yes | yes | yes | yes | yes |
| Pike Lord | water | yes | yes | yes | yes | yes | yes | yes | yes |
| Tide Priest | water | yes | yes | yes | yes | yes | yes | yes | yes |
| Turtle Knight | water | yes | yes | yes | yes | yes | yes | yes | yes |
| Jade Drake Rider | wind | yes | yes | yes | yes | yes | yes | yes | yes |
| Steppe Rider | wind | yes | yes | yes | yes | yes | yes | yes | yes |
| **Missing** | | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

29 sets x 8 classes = 232: 232 are made, 0 are missing.
<!-- /matrix -->

Without an element: Knight, Rootwarden, Slimeguard, Wolfpelt. The last three are made of what monsters leave.

## The seven later classes

| | What it is for | Weak at | Two hands | Blows |
|---|---|---|---|---|
| Greatsword | few, heavy, far; breaks poise | slow, open when it misses | yes | 5 |
| Bow | far and exact, moves while it shoots | close up, and a crowd all round | bow left | 3 |
| Staff | spells on the ground you choose | takes time, soft | yes | 5 (bolts, and two with the staff itself) |
| Gauntlets | close, quick, stops their blows | no reach at all | a fist each | 5 |
| Dual Daggers | in from behind, and gone | standing still, heavy blows | one each | 5 |
| Spear | keeps them at the point | close beside him | yes | 5 |
| Battleaxe | long fights: wounds, temper | every blow is seen coming | yes | 5 |

Rules they brought (all in `AttackData`, group "Weapon classes"; all work in co-op and in a duel, `Coop.PROTOCOL` 67): the point of a spear (`tip_from`, `tip_scale`), from behind (`rear_scale`), one that runs at him
(`coming_scale`), one that carries a wound (`if_status`, `status_scale`), thrown up (`launch`: only what is light) and pulled (`draws`: never bosses), flurries (`again_share`, `first_only`: poise and effects count once),
a step through the air (`blink`, never through walls), steering with the keys (`move_by_keys`). Boons (`StatusEffectData.stats`): `next_blow`, `haste` (with `uses`), `blow_haste`, `shot_speed`, `reach`, `barrier`,
`soften_next`, `push_resist`, `slow_resist`, `stagger`, `stagger_front`, `temper`.

- **Movements**: `tools/weapon_moves.py` is a little language for poses (where the weapon points, where the hands are); `WeaponMoves` plays them, turns included. No pictures.
- **Looks**: `WeaponFx` (one kit: arc, slam, line, rise, thrust, flurry, cross, rush, rift ..., by `AttackData.show`), `ShotFx` (arrows, bolts), `SpellSpot`, `BoonAura`. Small crisp bits, one strong moment, then calm.
- **Elements**: no files. `WeaponForms.of(attack, element)` works the twelve forms out when they are needed (their path is `attack.tres@fire`; `SaveGame.resource` knows it).
- **Weapons**: cut out of two OpenArt sheets a class by `tools/make_weapons.py` (the swords: `tools/make_swords.py`); hands and bowstring in `data/rig/weapon_grips.json`.
- **Pictures of the skills**: `skills_<class>.png`, painted once with blue magic; `tools/make_skill_pictures.py` turns the blue into each element. The round buttons: `tools/make_wheel_weapons.py`.

## Making them

On the workbench: all eight weapons of Knight, Storm, Raven, Slimeguard, Wolfpelt and Rootwarden (`tools/weapon_recipes_builder.gd`, 50 recipes). The weapons of the other sets lie in the armoury (F4) like their armor, until
Manny decides how those sets are earned.

## Balance

`tests/weapon_balance.gd` (2 Jan 2027, plain steel, no armor, harm a second / poise a second; "all": skills as soon as they are ready, blows between):

| | blows, one foe | all, one foe | all, horde of six |
|---|---|---|---|
| Sword & Shield | 32 / 43 | 28 / 37 | 128 / 172 |
| Greatsword | 30 / 51 | 33 / 43 | 170 / 221 |
| Bow | 15 / 14 | 18 / 15 | 25 / 24 |
| Staff | 17 / 15 | 23 / 21 | 115 / 111 |
| Gauntlets | 30 / 52 | 31 / 40 | 142 / 175 |
| Dual Daggers | 30 / 23 (from behind more) | 29 / 19 | 109 / 74 |
| Spear | 26 / 24 (with the point) | 24 / 23 | 92 / 95 |
| Battleaxe | 27 / 35 (with temper and wounds more) | 30 / 29 | 163 / 154 |

Who stands far away does less; who must stay close or wait does more. Turn one number first: `WeaponClass.skills_harm` and `blows_harm` (x all its skills, x all its plain blows), then `against_hunters / _monsters / _bosses`.

Against another hunter (`tests/steel_test.gd` tries every attack of every class on a guest in plain steel, with the storm weapons): the later classes' skills struck two to three times as hard as Sword & Shield's (its four together take
71 percent of her health), so `against_hunters` is 0.55 (Greatsword) to 0.8 (Bow, Daggers). No skill may take more than 70 percent at once.
