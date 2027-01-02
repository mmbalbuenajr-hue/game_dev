# Weapons

Manny's plan (2 Jan 2027): eight weapon classes, eight skills each, all worth playing against monsters, hordes, bosses and other hunters; and for every armor set a matching weapon of each
class. **Player skill decides, not the weapon.** His whole text: `docs/weapons_plan.md`. Combat itself: docs/combat.md, elements: docs/elements.md.

## Where it stands

| Phase | | |
|---|---|---|
| 1 | look at what is there, the table below | done |
| 2 | the frame for eight classes | done |
| 3 | Sword & Shield: 4 attacks, 2 moves, 2 that strengthen | done |
| 4 | Greatsword, Bow, Staff, Gauntlet, Dual Daggers, Spear, Battleaxe, one after the other | next: Greatsword |
| 5 | the matching weapons for every armor set | |
| 6 | balance, by fights | |
| 7 | polish | |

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
- **Arrows and spells**: `AttackData.Delivery.PROJECTILE` (speed, range, how many it goes through) and `ZONE` are there and tested, but no weapon uses them yet; the Bow and the Staff will be the first to lean on them.
- Test: `tests/weapons_test.gd`. It checks every class in the folder by itself and prints what each does on paper.

To make a class: clips and attacks (a builder in `tools/` like `skills_builder.gd`), the `WeaponClass`, a plain steel weapon, looks with `SkillFx` and `Bits`, pictures for the bar, forms for the twelve elements.

## What can be used again (Phase 1)

- **Movements**: one skeleton in 3D (`CharacterMoves`, 50 clips), seen from eight sides, smooth at any frame rate. Armor is pieces hung on it, so a new movement fits all sets at once.
- **Weapons in hand**: one picture each (`held_texture`, `grip`), placed by the skeleton; auras by element (`WeaponAura`); trails (`WeaponTrail`). Needed for new classes: a second grip (both hands on a greatsword, spear, staff),
  a bow that bends, fists that are drawn with the arms.
- **Looks**: `Bits` (small crisp specks for all twelve elements), `SpellArc` (sweeps), `SpellGround` (on the ground), `ImpactFx`, `Rubble`, `GlintFx`, `BoonAura`, `StatusLook`, hitstop and shaking.
- **What elements do**: the twelve statuses in `data/status/`.
- **Measures**: harm by type, armor, poise and weak moments, resistances to slash, blunt and pierce on every monster.
- Missing for the plan: weapon pictures (table), pictures for 56 skills on the bar, movements for seven classes, a training ground to walk into.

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

For each missing weapon: a picture in the hand and one for the bag (both cut from one painted sheet), its name, words and price, a recipe. Its element's looks come with the class, not with the weapon.
Rootwarden, Slimeguard and Wolfpelt have no element and no weapons yet.
