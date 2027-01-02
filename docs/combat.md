# Combat framework

The rules every weapon class shares (Sword & Shield now; Bow and Dagger later). Code lives in
`game/combat/`; designer data in `data/combat/`, `data/status/`, `data/attacks/`,
`data/weapon_classes/` and per monster in `data/monsters/`. All of it is checked by the smoke test
(`_combat_checks`).

## Controls

| Stance | Input | Action |
|---|---|---|
| Normal | R | Enter combat stance (weapon_draw plays) |
| Normal | Shift (hold) | Sprint |
| Normal | Left click | Use the selected tool, or draw the sword and swing it |
| Combat | Left click | Sword attack (input `light`, letter L) |
| Combat | Right click | Shield attack (input `heavy`, letter H) |
| Combat | Shift (hold) | Block with the shield: he keeps turning to the aim (the shield with him) and can still move at 30% speed, with a shield-up walk. Pressing it cancels an attack (clicking while holding it still attacks). There's no sprint in combat |
| Combat | Space | Directional dash, 4 s cooldown (cancels the block, and any attack at any point, wind-up included) |
| Combat | R | Back to normal stance (weapon_draw reversed) |
| Both | Mouse | Aim. The aiming mark at his feet shows it; on guard he faces it |

On guard he walks forward, backward (`combat_walk_back`) or sideways (`combat_strafe_left` /
`combat_strafe_right`) relative to the aim, at 60% of his normal speed (the weapon class's `combat_speed_*`).

## Pieces

- **DamageTypes**: physical `slash`, `blunt`, `pierce` (reduced by armor); elemental `fire`, `frost`,
  `lightning`, `earth` (not reduced by armor). Any new type is just a new StringName.
- **AttackData** (`data/attacks/*.tres`) describes one attack:
  - its animation and how fast it plays (`speed_scale`, 1.8 for the sword and shield, 1.5 for the Shield Slam), hit frames and
    named events per frame;
  - delivery (`MELEE`, `MULTI_HIT`, `PROJECTILE`, `AREA`, `ZONE`) and shape (arc / line / circle);
  - damage scale and split by type, flat extras, poise damage, armor penetration, stagger power,
    knockback, crowd control, and status effects with their amounts;
  - lunge distance over frames, buffer and cancel frames, hitstop, camera shake and effect.
- **WeaponClass** (`data/weapon_classes/*.tres`) holds:
  - the input map;
  - chains per input by combo position, and the combo length and grace;
  - finishers by sequence, plus the reserved sequences;
  - block values and combat movement speeds.

  The primary weapon names its class in `ItemData.weapon_class`.
- **ComboTracker**: the sequence so far for any class. The next attack comes from the chain at
  position `sequence.length()`. At the last position, it is the finisher for the full sequence if one
  is made.
- **AttackResolver**: shape tests, and one `hit()` used by melee swings, multi-hits, projectiles and
  zones alike.
- **Projectile** / **DamageZone** are the projectile and persistent-zone deliveries (AREA = a zone
  with one pulse). They are minimal now, but tested.
- **StatusEffectData** / **StatusEffects** handle id, duration, strength, stack limit, refresh rule
  (refresh / add stack / extend / ignore), tick interval, resistances (per monster), source, expiry
  (remove all / one stack), buildup, conditions (damage type, minimum damage) and reapply cooldown.
  - Kinds: `MODIFIER` (armor, armor_reduction, armor_weakened, damage_taken, poise_taken, speed), `DOT`, and `CROWD`.
  - Sword & Shield uses `armor_break` (shield swipe) and `bleeding` (sword buildup).
  - `vulnerable`, `guarded`, `slowed` and `stun` are ready for later attacks.
- **CrowdControlRules** (`data/combat/crowd_control.tres`) sets diminishing returns per category.

## Storm gear (elemental weapons)

The first elemental set: dark steel and bronze with violet storm-stones for the sword and shield, the Storm Sovereign for the armor. For now it lies in a new hunter's bag, to try it; it can be made
at the workbench ("Storm": iron ingots, moonstones, leather, linen). Data by `tools/storm_gear_builder.gd` (made once).

| Piece | Gives |
|---|---|
| Storm Sword (`storm_sword`) | 6 slash + 3 lightning on every hit (`ItemData.extra_damage`); class Sword & Shield |
| Storm Shield | 3 blunt + 2 lightning, +2 Defense (the Round Shield: 4 blunt, +3) |
| Sovereign Helm (`storm_helm`) | +2 Precision, +2 Defense |
| Sovereign Plate (`storm_plate`) | +4 Defense, +1 Offense, -1 Mobility |
| Sovereign Greaves (`storm_greaves`) | +2 Endurance, +1 Defense |
| Set, 2 pieces / 3 pieces | +3 Precision / +2 lightning on every hit (`strike_lightning`), +15 max stamina |

- **Lightning** is elemental: armor does not stop it, each monster's multiplier does (`MonsterData.multipliers`): slimes 1.8-2,
  Mossback 1.5, goblins 1.3; boars 0.8, rootlings 0.5, wisps 0.4. So it is no better than a plain sword on wood. The Book of
  Monsters shows it ("STORM").
- **Looks**: `ItemData.aura` &"lightning" puts a `WeaponAura` on the held sprite (bolts running up the blade or from the stone
  to the rim; the sword sheds a small cold light at night, group `night_light`), colours the swing's trail, and lightning damage
  adds the `ImpactFx` `lightning` on the foe. New elemental weapons: a new aura there, `extra_damage` in the item.
- **Art**: `tools/make_storm_gear.py` (run it after adding or changing any `body_*` clip, like `make_knight_helm.py`).
- **Skills that change with the weapon in hand**: `ItemData.finishers` ({sequence: AttackData}) replaces the class's own finisher while
  that weapon is the primary one (`ComboTracker.finisher`). Same clip, same movement; the menu's Combo Skills shows it. So far:
  **Storm Slam** (`storm_sword`, HHH; `data/attacks/storm_slam.tres`): the Shield Slam's blow, stun and poise unchanged, and an
  **electric field** left by the quake (`AttackData.field` = `data/attacks/storm_field.tres`, `field_status` =
  `data/status/storm_slow.tres`):
  - 80 px wide each way, 0.6 as deep; 3 strikes, 0.65 s apart (`zone_tick`, `zone_duration`), each on every foe inside: the
    lightning of the sword and gear and nothing more (3, or 5 with the whole set; x the monster's `lightning`), poise 7;
  - whoever is inside is at half speed (refreshed while he is in it, gone 0.6 s after he leaves);
  - looks (`StormSlam`, `game/combat/storm_slam.gd`): **as Manny chose them** (`source/oa_moments.png`: "this exact style and vibe"):
    realistic, natural, with depth, strong but never overwhelming. The world is **not** darkened (he took that out). Threads of lightning run from the raised
    shield into the ground; one great bolt breaks the earth; then a calm field: fine glowing cracks in a thin ring with little
    flames, slow waves of light and no flicker; a slim bolt on everybody inside at each strike; broken ground and threads of
    smoke stay a while. Screen flash and shake are small. Pictures `tools/make_storm_slam_art.py` (3 px of them for 1 of the
    world, smooth), sounds `storm_*`, data `tools/storm_slam_builder.gd`;
  - **solids** (use these for every new skill, not flat pixel puffs): `Rubble` (stones with twenty faces that turn, are lit by the
    day and by a `lamp` where the blow fell, cast shadows, bounce, lie), `SmokePuffs` (`ring` of dust, `wisps` of smoke:
    billows with a lean at every point, lit the same way), `storm_ground.gdshader` (slabs of earth lit by the bolt),
    `light_fx.gdshader` (light that stays white over grass). The Shield Slam's stones and dust are these, too;
  - co-op: every PC shows it, the one who struck deals the damage, the host slows.

### Storm Sovereign (the armor)

Manny's design ("follow this exactly, as accurate and detailed as possible"): `paperdoll/source/sovereign/oa_design_1.png`. Ivory drake scales, a horned
helm with a violet slit, a storm-stone in the chest, a cape that ends in a thundercloud. It must read as lightning, never as ice.

- **On the shared skeleton** (docs/character.md): pieces cut from the design's turnaround (`tools/make_rig_sets.py`), in the world's own pixels like everybody.
- **`LivingArmor`** (`game/items/living_armor.gd`; `ItemData.living`) is everything that moves by itself, by the piece: the plate has the cape
  (hung by `RigCape`, `storm_cape.gdshader`, five views), four storm-stones and the beating chest-stone; the helm the turning halo; the greaves sparks at the feet; all of it the
  wandering shine (`living_metal.gdshader`) and a discharge every few seconds. `CHARGE` says how awake it is for each clip: quick to wake, slow to settle.
  It goes by the clip, so other players' knights need nothing sent. Sparks run down the arm that strikes and round the arm that guards; a dash leaves a bolt.
- Cheap: some lines and four little pictures a frame, one light, at night only.

## Hit areas and monster attacks

- **Hitting a monster**: each `MonsterData` has two boxes over its drawn body, relative to its feet:
  `hurt_side` (facing east, mirrored for west) and `hurt_front` (facing the camera or away). An attack hits when any
  part of its shape touches the box (`AttackResolver.touches`), for swings, projectiles and zones alike.
- **Being hit**: a monster commits to a direction when it starts its attack. From its hit frame the blow is live for
  `STRIKE_TIME` (0.14 s, covering the lunge), within `hit_reach` and `STRIKE_ARC` (65 degrees either side); the aim
  is corrected by at most `TURN_LIMIT` (35 degrees), so stepping round it or dashing works. One hit per attack.
- **Room**: `MonsterData.ground_side` / `ground_front` are the ground its body takes up (half width, half depth of an
  ellipse, by facing). Monsters keep that off him and off each other (`Monster._keep_apart`), a little further when
  they stand in front of him so they don't hide him; a pack goes round whoever is in the way. He is never blocked by
  them. `attack_range` and `hit_reach` count from the edge of that ground (`room_to_player()`), so a long wolf
  bites from its nose, not from its middle.
- A monster he hurts keeps after him for `ANGER_TIME` (6 s), even past its aggro and leash distances.
- **F3** draws the hit areas (green), the ground they take up (blue) and a monster's reach while it attacks (orange, red while live).

## Damage calculation order

`DamageCalc.resolve(attack, weapon, defense, offense, precision)` works per damage type in the hit:

1. **Base.** `weapon.base_damage × attack.damage_scale × type share`, plus flat extras (attack and
   weapon).
2. **Attacker.** `× (1 + 5% per Offense)`. A critical hit (2% chance per Precision) is `× 1.5`.
   DOT ticks skip this step.
3. **Type.** `× target multiplier[type]`: below 1 is resistance, above 1 is vulnerability, and a
   missing type counts as 1.
4. **Armor** (physical types only).
   - Effective armor = `max(armor × (1 − armor_weakened) − armor_reduction, 0) × (1 − armor_penetration)`.
   - Damage `× 20 / (20 + effective armor)`.
   - **Armor reduction** is a status on the target. It lasts and helps every later hit, from any
     attacker.
   - **Armor weakened** is a status too, a share of the armor (0.2 = 20%; Sundered Armor, the Crushing Slash), so it
     is worth more the more armor there is. `Defense.effective_armor()`.
   - **Armor penetration** belongs to one attack and helps only that hit.
   - Percentages, not flat subtraction, so fast multi-hit weapons and slow heavy ones lose the same
     share to armor.
5. **Target modifiers.** `× (1 + damage_taken)`: vulnerability (the poise-break bonus, the
   `vulnerable` status) adds to it, and damage reduction (`guarded`) subtracts from it.
6. **Floor.** Steps 4 and 5 together never remove more than **75%**, and any hit that had damage
   deals at least **1**. No pile of defences makes a target invulnerable.

Poise damage = `attack.poise_damage × (1 + 5% per Offense) × (1 − poise_resistance) × (1 + poise_taken)`.
It is 0 while the target is already broken.

Example: the Knight's Sword (8 slash) uses Heavy Cut (× 1.4, 30% penetration) on a rootling (slash ×
2.0, armor 4), with Offense 1:

- 8 × 1.4 = 11.2;
- × 1.05 (Offense) = 11.76;
- × 2.0 (slash) = 23.52;
- effective armor 4 × 0.7 = 2.8, so × 20 / 22.8 = **20.6**.

## Poise, stagger, vulnerability

Each monster has `max_poise`, `poise_resistance`, `poise_regen` (per second) after
`poise_regen_delay`, `vulnerable_time`, `vulnerable_damage_bonus`, `stagger_resistance`,
`interrupt_resistance`, `stagger_time`, `cc_resistance`, `status_resistances` and `is_boss`.

- Every attack hit takes poise. At 0 the monster is **poise-broken**:
  - its action is interrupted;
  - it takes `vulnerable_damage_bonus` more damage for `vulnerable_time`, then its poise refills;
  - the look is procedural for now: it wobbles and tilts, its outline flashes, dizzy stars circle its
    head, and a small bar shows how long it stays open.
- A normal hit interrupts (staggers) only if `attack.stagger_power` reaches the monster's
  `stagger_resistance`. If the monster is mid-attack, it must reach `interrupt_resistance` instead.
  Bosses ignore normal staggers, and only a poise break interrupts them.
- Rootling example: shield hits (1.5 / 1.2) stagger it while it's idle, but only heavy cuts (1.8)
  interrupt its attack (1.6).

## Crowd control diminishing returns

Stun, stagger, knockback, slow, root and freeze each keep a count per target within a recovery
window. The defaults for stun are:

- 100%, then 60%, then 30% of the full duration;
- then immune for 6 s;
- the count resets after 8 s without a stun.

One tracker per target is shared by every attack and weapon class, so mixing classes can't lock a
monster. `cc_resistance` cuts every duration first. Health and poise damage are never reduced by this.

## Sword & Shield

| Input | Combo position | Attack |
|---|---|---|
| L (left click) | 1 | Heavy Cut |
| L | 2 | Heavy Sweep |
| L | 3 | Heavy Cut (until the finisher is made) |
| H (right click) | 1 | Shield Bash |
| H | 2 | Shield Swipe |
| H | 3 | **Shield Slam** (the HHH finisher) |

- **Shield Bash**: shield 4 blunt; poise 14, stagger 1.5; 6 px lunge.
- **Shield Swipe**: × 0.9 blunt; poise 10; 85° arc; applies 1 stack of Armor Break (−3 armor, up to
  3 stacks).
- **Heavy Cut**: × 1.4 slash; poise 16; 30% penetration; stagger 1.8; 40 bleed buildup; 8 px lunge.
- **Heavy Sweep**: multi-hit on 2 frames, × 0.7 each; 115° arc; 25 bleed buildup each.
- **Shield Slam** (finisher HHH, a special: `data/attacks/shield_slam.tres`, clip `shield_slam`, 12
  frames, about 0.65 s at speed 1.5): a "SHIELD SLAM!" chat bubble pops over his head (`AttackData.callout`,
  `SpeechBubble`); he lifts the shield high overhead (a golden glint and motes on it, `shield_glint`),
  holds it at the peak, then drives it into the ground in a deep crouch and rises back to guard. The
  impact sends out a circular shockwave that staggers everything round him (`ShockwaveEffect`: a
  white-gold flash, a gold ring racing out to the hit radius and a pale echo ring, glowing cracks that
  split the ground, a ring of dust, thrown rocks and dirt that bounce, a fountain of sparks; hitstop
  0.13 s, camera shake 3, the `shield_slam` sound: thud, clang, earth crack, rumble, debris).
  Built for interrupting and breaking poise, not for damage:
  - × 1.2 of the shield's power, blunt (below every sword hit);
  - poise 34, +50% against a foe caught winding up or attacking (`interrupt_poise_bonus`);
    stagger 2.6 (beats the rootling's interrupt resistance);
  - a 1 s stun through the crowd-control rules: 1 / 0.6 / 0.3 s, then 6 s immune, so repeated slams
    never lock a foe; `cc_resistance` shortens it (the Heavy training dummy, 50%: 0.5 s);
  - bosses (`MonsterData.is_boss`) are never stunned or frozen: they take only the poise damage;
  - hit area: a circle of 34 px whose middle lies 13 px before him (CIRCLE shape, `ahead`), hitting each foe once on frame 6; knockback
    130 outward; a small 5 px step in.
  - The aim is locked while it plays; Shift or Space cancel it; after it the combo starts over.
- **Crushing Slash** (finisher HHL: right, right, left click; `data/attacks/crushing_slash.tres`, clip `crushing_slash`,
  15 frames, 0.88 s at speed 1.25): the shield comes in to the chest, the sword goes up over the far shoulder (held),
  then hips, step and weight bring it down across in a deep lunge; it carries on past his hip and he gathers himself.
  Built to open armor for what follows, not for damage of its own:
  - × 1.6 of the sword's power, slash, no penetration; poise 26 (heavy cut 16, Shield Slam 34); stagger 2.2; knockback 115;
  - a narrow arc (45° each side, 31 px), one hit on frame 7; 9 px step; 0.40 s of wind-up and a long recovery (the next
    input is taken from frame 9, cancels from 12), so a poorly timed one is punished; Shift and Space cut it short as always;
  - **Sundered Armor** (`data/status/sundered_armor.tres`): 20% of the foe's armor gone for 5 s, after the slash's own
    damage; a second one starts the 5 s anew and never stacks; it adds to Armor Break; every later physical hit gains, the
    other hunters' too (co-op: the host keeps it, `mweak` shows it to the guests);
  - looks: a thick rounded trail (`trail_inner`, `trail_seconds`, `trail_arc` in AttackData), metal sparks off a foe with
    armor (`armor_sparks`), a plate that splits and flying chips when the armor gives, then a small cracked shield beside its
    health bar while it lasts (blinks in the last second; not on foes without armor), the `crushing_slash` sound,
    hitstop 0.11 s, camera shake 2.5.
  - All its numbers are in the two .tres files. Clip: `tools/make_crushing_slash.py`, then `tools/crushing_slash_builder.gd`.
- **Bits** (30 Dec 2026; Manny: "clean, detailed, not overwhelming, 60 fps, very smooth, with particles", pixelfx as the example): all that spells, elemental
  blows and elemental swords show is made of three things, all in the world's px and moved every drawn frame:
  - `Bits` (`game/combat/bits.gd`, one per world, `Bits.of(node)`): the particles, sorted among the fighters by where they stand on the ground. `burst` (something
    breaks loose), `puff` (off a moving blade), `source` (it goes on at a place), `idle` (a sword at rest). Each element has its own movement: fire tongues of
    flame and sparks that glow up once more and go out; frost snow, a few big flakes, cold mist; storm jerking sparks and crooked bolts; earth stones that
    bounce, dust; light rays, motes and stars; shadow a small black hole that swallows threads of light, black smoke; blood drops that burst into splats;
    nature leaves that whirl, pollen, sprouts; wind lines that circle; bone bones and chalk; poison bubbles, gas and a skull that comes and goes (never more
    than four); water drops, rings, foam. Pictures: `tools/make_bits_art.py`.
  - `SpellArc` (`spell_arc.gdshader`): what a blade or rim draws through the air, and rings that run outward (`SpellArc.wave`).
  - `SpellGround` (`spell_ground.gdshader`): what lies on the ground, a field or a line; strongest at once, then thin: the ground must stay to be seen.
  Colors of both: `spell_tones.gdshaderinc`. Never big solid pictures over the fighters, no thorns or spikes for blood and shadow. The Storm Slam keeps its bolts.
  The plain heavy cuts and shield blows carry the sword's element too: particles off the edge, their flash and ring in its color (`Player.sword_element`).
- **Elements of the Crushing Slash** (`ElementSlash`, `game/combat/element_slash.gd`): with a sword of an element in hand (`Elements.of_item`) HHL is another attack
  (`WeaponClass.element_finishers`, `"fire/HHL"`; an item's own `finishers` go first). Clip, blow, timing and Sundered Armor are the same; where the blade lands the element breaks loose
  and runs on in a line 78 px ahead (`AttackData.field`, `data/attacks/slash_line_<element>.tres`: a LINE; the element damage of sword and gear, nothing more), and leaves something on who it hits:

  | Element | Name | What it does |
  |---|---|---|
  | Fire | Burning Slash | flames stay 1.3 s and strike a second time; Burning: 1 fire a second for 3 s |
  | Frost | Frost Slash | ice; Chilled: half speed for 3 s |
  | Storm | Thunder Slash | leaps on to two more foes within 62 px; Shocked: half speed for 1.2 s |
  | Earth | Earthbreaker | rock; poise 22, a hard push; Off Balance: +35% poise damage for 5 s |
  | Light | Slash of Dawn | dazzles: a 0.7 s stun (crowd-control rules as always) |
  | Shadow | Shadow Slash | claws; Cursed: +20% damage from everything for 5 s |
  | Nature | Ivy Slash | Held 1.8 s |
  | Wind | Gale Slash | far throw; Windswept |
  | Bone | Bone Slash | harder; Splintered |
  | Poison | Venom Slash | 3 strikes; Poisoned |
  | Water | Tide Slash | throws back; Soaked |
  | Blood | Blood Slash | Deep Wound: 1 blood twice a second for 4 s; 3 health back for each foe |

  Looks: one sheet of paintings an element (`tools/make_element_slash_art.py`: a sweep, a mark on the ground, five things that come up), `KINDS` in the script says how each stands, sways, goes,
  what stones, dust, specks, light and sound it has; `element_slash.gdshader`. The things in the line are sorted among everybody. A status with a `look` shows specks on the foe (`StatusLook`; co-op: `mlook`).
  Data: `tools/element_slash_builder.gd` (once). A new element needs a sheet, a line in `KINDS` and one in the builder.
- **Elements of the Shield Slam** (`ElementSlam`, `game/combat/element_slam.gd`; `"fire/HHH"` ...; the storm keeps its Storm Slam): the same clip, blow, poise and stun, but the raised shield draws
  the element in (`element_charge`), and where it lands (`element_slam`) a great burst stands behind him, a ring runs outward (small in front, great behind) and a field stays on the ground, 68 px wide
  each way, 0.6 as deep (`AttackData.field`, `data/attacks/slam_field_<element>.tres`: the element damage of sword and gear, nothing more, every `zone_tick`):

  | Element | Name | Field |
  |---|---|---|
  | Fire | Fire Slam | 3 strikes in 2 s; Burning |
  | Frost | Frost Slam | 1 strike; frozen 1.5 s (`freeze`, crowd-control rules), then half speed while they stand on the ice (2 s) |
  | Earth | Quake Slam | 3 shakes, poise 14 and a push each; Off Balance |
  | Light | Sun Slam | 3 strikes in 2.4 s; each gives 5 health to every hunter in it (each PC heals its own) |
  | Shadow | Shadow Slam | 2 strikes; draws foes to the middle (`pull`, not bosses); Cursed |
  | Nature | Ivy Slam | 2 strikes; Held; 3 health to every hunter in it |
  | Wind | Gale Slam | 3 strikes; draws foes in; Windswept |
  | Bone | Bone Slam | 2 strikes, harder; Splintered (armor 25% weaker) |
  | Poison | Venom Slam | 4 strikes; Poisoned |
  | Water | Tide Slam | 2 strikes that throw back; Soaked (slow) |
  | Blood | Blood Slam | 2 strikes; Held (`root`, 1.8 s); Deep Wound; 2 health for each foe a strike hits |

  Pictures `tools/make_element_slam_art.py` (ground and burst; the ring's things are the slash's), looks in `KINDS`, data `tools/element_slam_builder.gd` (once, after the slash's).
- **Block**:
  - stops 80% of a hit inside 70° of his facing;
  - wears the shield, not his stamina: `Player.shield` loses the blow's full damage out of
    `WeaponClass.shield_strength` (40: four rootling blows, six wolf bites). It recovers 10 a second from 2.5 s
    after the last blocked hit (half as fast while held up);
  - the **colour of the hit effect** shows what is left after the blow (`ShieldImpact.STAGES`): steel blue over 70%,
    gold over 45%, orange over 25%, red at 25% or less (a hard blow breaks it). The guard mark at his feet has the
    same colour while he blocks. A bar over his head (`ShieldBar`) exists but is off (`Player.show_shield_bar`);
  - every blocked hit: `ShieldImpact` (a star, a ward of light on the shield's side, sparks thrown back), the
    shield flashes, the `shield_block` sound, shake, and both he and the attacker freeze for a beat;
  - the attacker takes 6 poise;
  - at 0 the **shield breaks**: he goes down on one knee where he stands for `guard_break_time` (1.4 s: the Shield Slam clip held on its lowest frame), hits hurt `kneeling_damage` 1.3x and he can do nothing, then no block and no shield attacks for `shield_break_seconds` (5);
    the sword still works. After that it is whole again (a glint, `shield_restored`).
- **Shield Sweep** (finisher HLH: right, left, right click; `data/attacks/shield_sweep.tres`, clip `shield_sweep`, 16 frames, about 0.85 s at speed 1.2):
  out of the sword blow he draws the sword in, winds the shield across his chest, steps to his left and swings it flat all the way round, from his right to
  behind his left. For making room, not for harm: × 0.8 of the shield's power, blunt; poise 30; stagger 2.4; no stun; knockback 290 (the most there is).
  - The blow travels: `AttackData.sweep` says how far round it has come on each hit frame; `AttackResolver.passed`; each foe is hit once, when the shield
    gets to it (`Player._swept`). 200° in all, 34 px. Everybody is pushed straight away from him, by their weight (`MonsterData.knockback`: slime ~85 px,
    wolf ~50, rootling ~13, bosses 0) and `cc_resistance`; walls stop them. `knock_category` &"throw": the two blows before it don't weaken it.
  - `move_angle` -65: 8 px to his left, stopped by walls. Aim locked; Shift and Space cut it short; next input from frame 11.
  - The clip has **no pictures**: written in tool_poses.json for the shared skeleton (`make_skeleton.py shield_sweep`, `make_moves.py`,
    `tools/shield_sweep_builder.gd`), so it is smooth at any frame rate, in all 8 directions and every armor. The shield shows its face, edge or back and
    goes before and behind him by where the arm points (`SkeletonRig._turn_shield`, `CharacterRig.reaching()`).
  - Look: `ShieldSweep` (`game/combat/shield_sweep.gd`): the band of air bound to his real arm, pressure lines, after-images, dust, sparks on each foe.
  - **By element** (`"fire/HLH"` ...): the same movement; +2 damage of the element, a small arc of it where the shield passed, and: fire burning, frost
    chilled, storm shocked, stone off balance and thrown farther (350), sun 3 health for each foe hit, shadow cursed, blood bleeding and 1.5 health,
    ivy held, gale windswept and farther (380), bone splintered, venom poisoned, tide soaked and farther (320).
- **Crescent Slash** (finisher HLL: right, left, left click; `data/attacks/crescent_slash.tres`, clip `crescent_slash`, 18 frames, about 0.93 s at speed 1.2):
  the sword blow before it ends at his left; he lets it run on, crosses his right foot over, coils low with the shield at his breast, and unwinds: hips, chest,
  arm, one flat cut from behind his left hip to behind his right, the left foot swinging round. For groups:
  - × 1.8 of the sword's power, slash, no penetration, no status, no stun; poise 18; stagger 1.8; knockback 35: they stay close for the next blow.
  - 210°, 36 px (a cut has 28). It travels the other way than the Shield Sweep: rising `AttackData.sweep`; each foe is hit once, as the blade gets to it.
  - Aim locked; Shift and Space cut it short; next input from frame 12.
  - No pictures (`tools/crescent_slash_builder.gd`). `CharacterRig.TURNS`: in this clip his upper body is seen from the next side over once his shoulders
    have turned 27°, so the whole body turns.
  - Look: `CrescentSlash` (extends `ShieldSweep`): a crescent (`SpellArc`) drawn by the
    blade's own angle (`BLADE`: change it with tool_poses.json), a second one lagging inside, after-images of the sword; a cut and a flash on each foe.
  - **By element** (`"fire/HLL"` ...; what comes after is `AttackData.field` = `crescent_echo_<element>.tres`): fire: the ring burns on, 2 more strikes;
    frost: ice grows and bursts once; storm: a bolt from each foe cut to the nearest other within 72 px; stone: rock comes up further out (54 px); sun: once
    more in a wider arc, 7 health to every hunter within 64 px; shadow: the same cut comes back the other way; blood: the wounds burst open, 2 health for each foe;
    nature: vines hold who was cut (root), then pull tight; wind: a second gust out to 64 px that blows them together (they are pushed from their far side),
    `windswept`; bone: `splintered` (armor 25% weaker), then bones shoot up under each; poison: `poisoned` 7 s, the pools boil twice more; water: a wave out
    to 60 px that throws back, `soaked` (slow).
- **The action bar: skills on the keys** (Manny, 30 Dec: clicking combos was hard and cost too much stamina). On guard the bottom bar (`Hotbar`) turns over
  from his things to his weapon's skills: `WeaponClass.skills` (finisher names in the order of the slots, see "The eight skills") on keys 1, 2, ... (`Player.use_skill(slot, toward)`, `skills()`, `skill_rest(slot)`, `can_use_skill(slot)`; signals `skill_used`,
  `skill_refused`). **Each takes mana** (`skill_mana`: Slam 20, Crushing 18, Crescent 18, Execution 35, Advance 15, Retreat 15, Bulwark 25, Rally 30: 176 of his 220; 6 a second come back, Mana Potion +50) **and rests** (`skill_rests`); too dear for him now it is dim blue, and the orb flares when he tries. Plain blows, blocking and dashes cost nothing: stamina is for running only (Manny, 1 Jan). Pressed during a plain blow a skill follows as soon as that has landed,
  during another skill when that lets go. Clicks are plain blows now, cheap (sword 5, shield 3), three in a row too: `finish_by_clicks` is off (the tests
  switch it on to reach finishers click by click). A new skill needs a place in `skills`, a rest, and a column in `skills.png` (`Hotbar.SKILL_COLUMNS`).
- **Finishers**: the third input of each sequence `LLL LLH LHL LHH HLL HLH HHL HHH` is reserved
  (`WeaponClass.reserved_sequences`). Until a finisher resource is put in `WeaponClass.finishers`
  under its sequence, the chain's standard third attack plays and `Player.finisher_started(sequence,
  null)` is emitted. Finishers have no cooldowns. Made so far: HHH, Shield Slam; HHL, Crushing Slash; HLH, Shield Sweep; HLL, Crescent Slash.
- **Cancels**: Space (dash) and a fresh Shift press (block) cut any attack short, wind-up included.
- **Input buffer**: from an attack's `buffer_from_frame` the next input is remembered (earlier presses are ignored, so mashing does nothing). From
  `cancel_from_frame` it starts at once. Otherwise it starts when the attack ends. The combo goes on
  if the next input comes within `combo_grace` (0.35 s) after an attack.

## The eight skills

Sword & Shield is the **balanced weapon** the others are measured by (docs/weapons.md): good at everything, best at nothing but guarding. Keys 1 to 4 **attack**; Alt + 1 and 2 **move** him, Alt + 3 and 4 **strengthen** him, and
those four do no harm of their own, whatever element is in the sword. Mana (`WeaponClass.skill_mana`) and a rest each (`skill_rests`); order `WeaponClass.skills`. His aim is locked from the start; a dash or a
fresh press of Shift breaks any of them off. Everything is in data: `data/attacks/<skill>.tres` (`AttackData`), the boons in `data/status/`. `tools/skills_builder.gd` makes the later ones and sets the order, rests and words of all
(tables `ORDER_OF_SKILLS`, `SPARE`, `RESTS`, `WORDS`, `SLAM`, `PLAIN`, `READY`, `KINDS`, `BOONS`; files that exist are kept, `-- again` makes them anew). File names and ids are the old ones (`crescent_slash`, `shield_charge`, `phantom_step`).

| Slot | Skill (name in the class) | What it is for | Rest |
|---|---|---|---|
| 1 | Shield Slam (`HHH`) | stops whoever attacks: 1.2x shield, blunt, poise 34, 1 s stun. It strikes the ground before him (`ahead` 13, `reach` 34) | 5 s |
| 2 | Crushing Slash (`HHL`) | opens armor: 1.6x sword, 20% weaker for 5 s | 7 s |
| 3 | Crescent Cleave (`HLL`) | harm to many: 1.8x sword, 210 degrees, pushes them off a little (105) | 6 s |
| 4 | Execution (`execution`) | 2.2x sword; 3x if its poise is broken as the blade lands (`broken_scale`). 1.2 s, long before and after | 12 s |
| 5 | Guardian's Advance (`charge`) | ~3 tiles forward, weak foes pushed aside, **no harm**; 30% less from blows from the front. Stopped by a wall and by who is too heavy (`stagger_resistance` over its `stagger_power`, bosses) | 8 s |
| 6 | Tactical Retreat (`step`) | leaps 2 tiles back, his face to the foe; then 25% faster for 3 s (boon `swift`). Walls stop him, blows still hit him: the dash (Space) is what goes through blows | 8 s |
| 7 | Iron Bulwark (`bulwark`) | boon for 4 s: 30% less harm, 25% steadier (light blows don't break off what he does) | 15 s |
| 8 | Rallying Blade (`rally`) | boon for 6 s to him and every hunter within 4 tiles (not the one he duels with): 15% more harm, 10% more to poise | 20 s |

Made in all elements and kept, but not on the bar (`spare_skills`): **Shield Sweep** (`HLH`: 0.8x shield, throws everybody back), **Vengeful Guard** (`guard`: for 0.8 s a blow from the front is stopped by 75%; the first gives him
**Vengeance**, his next blow that hits is 40% harder, for 4 s) and the **Pinning Thrust** (`pin`: first foe in line, 1.7x sword, pierce, slower for 2.5 s). So is the Vengeful Guard's old answer (`vengeful_counter*.tres`, `CounterSlash`).

**Vengeance** (`StatusEffectData.stats.next_blow`, `Player.harm_more` / `boon_struck`): used up by the first of his blows that hits somebody; that one blow is harder on each foe once, not on each of its hits, nor in what an element does
afterwards (fields, echoes). It adds to the Rallying Blade (15 + 40%), never more than `MOST_MORE` 75%. In co-op the guest tells the host with the hit. Looks: `VengefulReady`, the beating sword and the ring at his feet that runs out (`BoonAura`).

**Without harm** (`damage_scale` 0): `Player._ram` pushes (`Monster.be_marked`) and gives `status_effects`; the `&"mark"` event gives them to all within `reach` (Phantom Step).

**New in `AttackData`**: `broken_scale`; `guard_frames` + `front_guard` (his shield stands before him on those frames; only a foe's own blow from the front counts: not fire under his feet, venom or a hazard);
`counter` (what he goes on with when a blow met the guard); `ahead`; `ram_frames` (the hit area goes along with him, each foe once: `Player._ram`); `gives` + `gives_radius` (on the `&"give"` event).

**Boons** (`Player.boons`) are the monsters' `StatusEffects` on a hunter. One of a kind: again, a friend's, or another element's begins anew and never adds up. `StatusEffectData.stats` says what they change
(damage_taken, stagger, damage_dealt, poise_dealt, armor_pierce, speed, stamina_regen, mana_regen, heal, heal_hit, heal_struck), `brings` what his blows bring with them, `answers` / `answer_push` what whoever strikes him gets, `washes`
takes cold and venom off. Armor and boons together never take more than 75% of a blow (`LEAST_THROUGH`), 92% behind the shield. In co-op each PC gives the boon to all hunters it sees, from the clip's own event, so a friend's
Rallying Blade reaches everybody. `BoonAura` shows them: Iron Bulwark = four small copies of his own shield going round him, before and behind (the nearest flashes when he is struck); Rallying Blade = light rising from the ground at his feet and a glowing sword; both in the element's colour. `BoonBadge` lists them at the top left under the clock: picture, name, a line that runs out, seconds.

**Elements** (`KINDS`): the same skill with the same use, and the element does its own on top. Execution: comes up once more where the blade struck (`field`, `execution_echo_<element>.tres`). Charge: what those he pushes get (chilled, shocked, held,
cursed, slow, weaker armor ...) or what does him good; Step: the same round the spot he leaves, or in the boon. Never fire, venom or bleeding there: those are harm. Guard: what the one strike brings. Bulwark: what whoever strikes him gets, or what
does him good. Rally: what his blows bring, or what does the whole party good.

**Looks**: one class each, all from `SkillFx`: `ShieldCharge`, `PinningThrust`, `IronBulwark`, `Execution`, `PhantomStep`, `VengefulGuard` + `VengefulReady`, `RallyingBlade`. They only show; rules are the Player's. Movements:
`tools/make_skill_moves.py` (poses; then `make_skeleton.py <clips>`, `make_moves.py`, the builder). Sounds `make_sfx.py`; pictures for the bar `make_action_bar_art.py second` (two OpenArt sheets), `third` (Phantom Step).
Test: `godot --headless --path . --script res://tests/skills_test.gd` (must print SKILLS TEST: PASS).

## Animation quality

The combat overhaul aims for deliberate, weighty strikes (inspired by the feel of slower monster-hunting
action games, with original animation): every attack has five phases, all frame-driven.

| Phase | What happens | Timing |
|---|---|---|
| Anticipation | the body loads the opposite way: knees bend, the weight shifts back, shoulders and hips turn away | slow, the last pose held (1.1-1.7 frames) |
| Acceleration | the front foot steps as the weapon starts to travel | one fast frame (0.5) |
| Impact | the contact pose: lunge planted, body lowest, the hit area live on exactly this frame | held (1.3-1.5) |
| Follow-through | the weapon carries on past the target, the body keeps turning | 1-2 frames |
| Recovery | four frames easing back to the exact guard pose, so the next clip chains without a pop | 0.8-0.9 each |

- Every clip is a PixelLab skeleton-v3 animation with its own poses (`tool_poses.json`), all 8
  directions generated (none mirrored: the sword stays in the right hand), drawn empty-handed (the
  game draws the sword and shield from the item icons, held angles from the poses' tool vectors).
- Light (shield) strikes are compact (12 frames, about 0.45 s): a short coil, an explosive thrust or
  sweep with the shoulder and torso behind it. Sword strikes are committed (14 frames, about 0.55 s): a
  bigger wind-up behind the shoulder, held at the top, weight transfer, a readable arc, a deep
  follow-through. The overhaul kept each attack's total time within a few hundredths of a second of
  before (balance unchanged); damage, poise, stamina and the cancel / buffer windows are unchanged
  (their frame numbers moved with the clips).
- Hit frames, lunges and events are frame numbers in each AttackData, on the clip's contact frame;
  the lunge covers its distance over exactly its `move_frames`.
- Feedback scales with the attack: `hitstop` (30-130 ms) and `camera_shake`; a weapon trail
  (`WeaponTrail`, `trail_frames` / `trail_color`: pale steel for the sword, brass for the shield) over
  the swing's active frames; on each target an `ImpactFx` as strong as the hit (a bright cut line and
  sparks for slash damage, a shock ring and dust for blunt / poise hits); the monster's own flash,
  stagger and poise-break reactions.
- Blocking: the raise snaps up with an overshoot and settles exactly on the hold pose; a blocked hit
  plays `block_hit_light` (a jolt) or, from `block_heavy_threshold` (8) up, `block_hit_heavy` (rocked
  back on the heels, braces, pushes forward) with more push, shake, a short hitstop, sparks and dust.
- Movement on guard: long decisive steps (strafes: two side-shuffles a cycle; walking back: long
  back-steps with a bob) played faster (15-16 fps) so the feet slide far less at the 54 px/s combat
  speed; the guard is held throughout.
- Dodge: on guard (and with the knight gear) Space plays `combat_dodge`: a crouch, an explosive low
  push-off, airborne, a crouched landing; its landing frames play on after the 0.22 s burst unless he
  moves on. Weapons stay ready.
- Pixel art stays pixel art: no frame blending; trails, rings and sparks are drawn on whole world
  pixels.

## Adding a weapon class (Bow, Dagger)

1. Make its AttackData files: a bow's use `delivery = PROJECTILE` (projectile_* fields); a dagger's
   use fast `MULTI_HIT` frames, and the percentage armor keeps them fair.
2. Make a WeaponClass with its inputs, chains, `combo_length` and block (`can_block = false` for a
   bow), and set it on the weapon item.
3. Generate its clips and add their ANIMS / FRAME_TIMING rows. Nothing in the Player assumes three
   hits, two inputs or a shield.

## Being struck
**Blows don't move him** (Manny, 31 Dec): he flinches where he stands. Only a boss's *skills* throw him (`MonsterMove.push` of a `MonsterData.is_boss`, `Goblin.throws()`, `Player._thrown`);
give a boss's plain blows no `push`. Whatever plants him must have an end: every new way to be held goes through `_react` / `_stop_using` / `cancel_attack`, and `Player._let_go_of` frees him after
5 s if something was forgotten. (Once a blow in the middle of a tool's swing left `_using` set for ever.) Check with `godot --headless --fixed-fps 60 --path . --script res://tests/held_test.gd [-- seconds]`: HELD TEST: PASS.

## Four-blow combos

Plain blows come in rows of up to four (`WeaponClass.combo_length` 4). What a click does depends on all the clicks before it: `WeaponClass.blows` has a blow for
each row of letters ("L", "LH", "LHL", "LHLL"...: thirty), `blow_for(row)`; rows without one fall back to the chains. The fourth is the strongest: Whirl Cut (round him),
Great Cut (one deep blow), Long Lunge (a line), Cross Cut (two cuts, bleeding), Shield Ram (throws back, cracks armor), Shield Whirl (stuns). The menu's Skills page
shows all rows (A / D). Clips are poses for the shared skeleton only (`tools/make_combo_moves.py`, `make_skeleton.py`, `make_moves.py`), data and the table of rows in
`tools/combo_builder.gd`. A blow that turns him right round: `CharacterRig.SPIN`. On guard he walks as fast as at ease. Test: `tests/combos_test.gd` (COMBOS TEST: PASS).

**Keys** (`KeyMap`, `game/settings/key_map.gd`, the menu's page `KeysPage`): skills 1 to 5 are on 1-5, 6 to 10 on Alt + 1-5, the ping on the wheel's click; the player may
choose others. Ask `KeyMap.skill_of(event)` and `KeyMap.label(action)`, never a key.
