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
  - its animation and how fast it plays (`speed_scale`, 1.8 for the sword and shield, 1 for the Rising Rampart, whose clip has 60 frames a second), hit frames and
    named events per frame;
  - delivery (`MELEE`, `MULTI_HIT`, `PROJECTILE`, `AREA`, `ZONE`) and shape (arc / line / circle);
  - damage scale and split by type, flat extras, poise damage, armor penetration, stagger power,
    knockback, crowd control, and status effects with their amounts;
  - `hit_once` (its hit frames are one long blow: nobody is hit twice) with `reach_steps` (how far it reaches on each of
    them), `launch` (px a light foe is thrown up; looks only), `impact_kind` and `hit_sound` (its own look and sound on a hit);
  - lunge distance over frames, stamina, buffer and cancel frames, hitstop, camera shake and effect.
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
| H | 3 | **Rising Rampart** (the HHH finisher) |

- **Shield Bash**: shield 4 blunt; poise 14, stagger 1.5; 6 px lunge.
- **Shield Swipe**: × 0.9 blunt; poise 10; 85° arc; applies 1 stack of Armor Break (−3 armor, up to
  3 stacks).
- **Heavy Cut**: × 1.4 slash; poise 16; 30% penetration; stagger 1.8; 40 bleed buildup; 8 px lunge.
- **Heavy Sweep**: multi-hit on 2 frames, × 0.7 each; 115° arc; 25 bleed buildup each.
- **Rising Rampart** (finisher HHH: three right clicks; `data/attacks/rising_rampart.tres`, clip `shield_rampart`, 54 frames
  at 60 a second, 0.9 s; it took the place of the Shield Slam): he sinks onto his rear leg with the shield beside his knee,
  then drives it up and forward with his whole body, up on his rear toes with the shield above his helm.
  For breaking a foe's footing, not for damage:
  - × 1.2 of the shield's power, blunt (below every sword hit); poise 36, the highest of all; stagger 2.6;
  - a 1 s stun through the crowd-control rules: 1 / 0.6 / 0.3 s, then 6 s immune; `cc_resistance` shortens it; bosses are
    never stunned: they take only the poise damage;
  - knockback 130, times what the monster takes (`MonsterData.knockback`, its weight). Light foes hop up (`launch` 11 px,
    `Monster.throw_up`): a slime flies, a rootling or a boar is barely lifted, bosses not at all. Looks only; co-op
    guests see it too (`mhop`);
  - hit area: a short arc in front (32° to either side, 21 px growing to 25), frames 27-29, each foe once; an 8 px step on frames 20-27;
  - aim locked; Shift or Space cancel it at any point; the next attack is buffered from frame 34, cancels from 44; then the
    combo starts over.
  - Looks, each a layer of its own: `RampartFx` (dust under the rear foot and faint lines in the coil; the silver-white
    band with bright edges, shield copies and lines of air on the way up; dust at the feet), read from the clip's own hand
    positions so it always lies on the shield's path; seen from behind it is drawn beyond him. On the foe `ImpactFx`
    `rampart` where the shield meets it: white flash, bursting lines, white and dull gold sparks. Hitstop 0.12 s, shake 3.5.
  - Sounds: `rampart_step` (the foot), the whoosh, `rising_rampart` (thump, boards, iron; only when it hits).
  - Clip: `tools/make_rising_rampart.py` (key poses and easing in `KEYS`), then `tools/make_skeleton.py shield_rampart`, an
    import, `tools/rising_rampart_builder.gd`. Clips of 60 frames keep their hands as posed (`SMOOTH_ANIMS`).
- **Crushing Slash** (finisher HHL: right, right, left click; `data/attacks/crushing_slash.tres`, clip `crushing_slash`,
  15 frames, 0.88 s at speed 1.25): the shield comes in to the chest, the sword goes up over the far shoulder (held),
  then hips, step and weight bring it down across in a deep lunge; it carries on past his hip and he gathers himself.
  Built to open armor for what follows, not for damage of its own:
  - × 1.6 of the sword's power, slash, no penetration; poise 26 (heavy cut 16, Rising Rampart 36); stagger 2.2; knockback 115;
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
  - at 0 the **shield breaks**: he is thrown back (`guard_break_knockback`) onto one knee for `guard_break_time` (1.4 s: the old `shield_slam` clip held on its lowest frame), hits hurt `kneeling_damage` 1.3x and he can do nothing, then no block and no shield attacks for `shield_break_seconds` (5);
    the sword still works. After that it is whole again (a glint, `shield_restored`).
- **Finishers**: the third input of each sequence `LLL LLH LHL LHH HLL HLH HHL HHH` is reserved
  (`WeaponClass.reserved_sequences`). Until a finisher resource is put in `WeaponClass.finishers`
  under its sequence, the chain's standard third attack plays and `Player.finisher_started(sequence,
  null)` is emitted. Finishers have no cooldowns. Made so far: HHH, Rising Rampart; HHL, Crushing Slash.
- **Cancels**: Space (dash) and a fresh Shift press (block) cut any attack short, wind-up included.
- **Input buffer**: from an attack's `buffer_from_frame` the next input is remembered (earlier presses are ignored, so mashing does nothing). From
  `cancel_from_frame` it starts at once. Otherwise it starts when the attack ends. The combo goes on
  if the next input comes within `combo_grace` (0.35 s) after an attack.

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
