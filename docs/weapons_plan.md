Manny's plan for the weapons, 2 January 2027, as he wrote it. What is done: docs/weapons.md.

Expand the existing combat and equipment system of Whisperwood, our Godot-based, top-down, dark fantasy medieval pixel art RPG.

Our objective is to establish a diverse, highly polished, skill-based combat system where every weapon class is competitively viable in PvP, PvE, and boss encounters.

Player skill, timing, positioning, aiming, and decision-making should determine combat outcomes rather than simply choosing the strongest weapon.

==================================================
1. WEAPON CLASSES
==================================================

Implement and support the following eight weapon classes:

1. Sword & Shield
2. Greatsword
3. Bow
4. Staff
5. Gauntlet
6. Dual Daggers
7. Spear
8. Battleaxe

Every weapon must have its own:
- Combat identity.
- Strengths and weaknesses.
- Basic attack animations.
- Combat stance.
- Movement animations.
- Attack speed.
- Attack range.
- Damage characteristics.
- Defensive capabilities.
- Mobility characteristics.
- Unique skill animations.
- Sound effects.
- Visual effects.
- Elemental variations.
- Tactical gameplay loop.

Do not make every weapon feel like a reskinned version of Sword & Shield.

Sword & Shield should serve as the baseline weapon class for balancing all other weapon classes.

==================================================
2. UNIVERSAL SKILL STRUCTURE
==================================================

Every weapon class must have eight active skills.

Skills 1–4:
- Offensive skills.
- Direct damage.
- Single-target damage.
- Area damage.
- Interruption, debuffs, or other offensive opportunities.

Skills 5–6:
- Mobility skills.
- Engagement.
- Escape.
- Repositioning.

Skills 7–8:
- Buff and utility skills.
- Defensive enhancement.
- Offensive enhancement.
- Weapon-specific tactical benefits.

Total: 64 active skills across eight weapon classes.

All active skills must:
- Consume zero stamina.
- Have independent, configurable cooldowns.
- Activate through the existing assigned skill hotbar controls.
- Require a compatible weapon.
- Respect combat states and animation commitment.
- Support directional aiming.
- Support the existing elemental system.
- Support future equipment and shrine modifiers.
- Support multiplayer synchronization.

Mobility and buff skills must not deal direct damage upon activation.

Do not reintroduce the previous three-hit combo skill activation system.

Preserve all existing basic attacks, combat controls, and stamina-related mechanics outside active skill consumption.

==================================================
3. SWORD & SHIELD
==================================================

COMBAT IDENTITY

Balanced, versatile, dependable, and adaptable.

Strengths:
- Strong defense.
- Reliable crowd control.
- Moderate damage.
- Moderate attack speed.
- Moderate mobility.
- High versatility.

Weaknesses:
- Limited attack range.
- Lower offensive specialization compared to dedicated damage weapons.

SKILL 1 — SHIELD SLAM

Category: Offensive / Interruption
Cooldown: 5 seconds.

Deliver a powerful forward shield strike that deals blunt damage, significant poise damage, and briefly stuns susceptible enemies.

Specializes in interrupting aggressive enemies and creating vulnerability windows.

Maintain the existing animation, impact effects, and elemental variations.

SKILL 2 — CRUSHING SLASH

Category: Offensive / Armor Breaking
Cooldown: 7 seconds.

Perform a powerful diagonal sword strike that temporarily reduces enemy armor, increasing their vulnerability to subsequent attacks.

Repeated armor reduction refreshes its duration instead of stacking indefinitely.

Preserve the existing Crushing Slash implementation and visual effects, including its existing elemental variations.

SKILL 3 — CRESCENT CLEAVE

Category: Offensive / Area Damage
Cooldown: 6 seconds.

Pivot forward and deliver a wide sword sweep that damages multiple enemies and provides limited knockback.

Specializes in fighting enemy hordes and controlling surrounding enemies.

Reuse appropriate animations and visual effects from the existing Crescent Slash and Shield Sweep.

SKILL 4 — EXECUTION

Category: Offensive / Single-Target Burst
Cooldown: 12 seconds.

Perform a short controlled forward lunge followed by a devastating overhead sword strike.

Deals additional damage against already poise-broken enemies.

Requires noticeable anticipation and recovery.

Must not automatically kill enemies.

SKILL 5 — GUARDIAN'S ADVANCE

Category: Mobility
Cooldown: 8 seconds.

Rush forward behind a raised shield, displacing susceptible weaker enemies while temporarily reducing incoming frontal damage.

No direct damage.

Respect environmental collisions and enemy displacement resistance.

Reuse the existing Shield Charge animation and suitable visual effects.

SKILL 6 — TACTICAL RETREAT

Category: Mobility
Cooldown: 8 seconds.

Perform a controlled backward leap while maintaining the original aiming direction.

Temporarily increase movement speed after landing.

No direct damage or guaranteed invulnerability.

SKILL 7 — IRON BULWARK

Category: Defensive Buff
Cooldown: 15 seconds.

Temporarily reinforce the player's defense, reducing incoming damage and increasing resistance to stagger.

Initial suggested effects:
- 30% incoming damage reduction.
- 25% additional stagger resistance.
- Duration: 4 seconds.

Prevent unintended invulnerability when combined with blocking and armor.

SKILL 8 — RALLYING BLADE

Category: Offensive / Party Buff
Cooldown: 20 seconds.

Strike the sword against the shield before raising the sword in a commanding gesture.

Temporarily increase weapon damage and poise damage for the player and eligible nearby allies.

Initial suggested effects:
- 15% weapon damage bonus.
- 10% poise damage bonus.
- Duration: 6 seconds.

Prevent duplicate buffs from stacking indefinitely.

COMBAT PLAYSTYLE

Break enemy defenses, create openings, and punish overcommitted opponents.

Sword & Shield should be versatile without becoming the strongest weapon in every category.

==================================================
4. GREATSWORD
==================================================

COMBAT IDENTITY

Heavy, devastating, deliberate, and rewarding.

Strengths:
- Very high damage per individual hit.
- High poise damage.
- Powerful area attacks.
- Strong vulnerability punishment.

Weaknesses:
- Slow attack speed.
- Long recoveries.
- Limited mobility.
- High attack commitment.

SKILL 1 — TITAN'S CLEAVE

Category: Offensive / Area Damage
Cooldown: 8 seconds.

Perform a massive horizontal greatsword swing that damages multiple enemies and inflicts significant poise damage.

The attack should have noticeable weight and momentum.

SKILL 2 — EARTHSPLITTER

Category: Offensive / Linear Area Damage
Cooldown: 9 seconds.

Drive the greatsword downward with tremendous force, releasing a short linear ground shockwave.

Effective against aligned enemies.

The shockwave should have a readable direction and limited range.

SKILL 3 — RISING JUDGMENT

Category: Offensive / Interruption
Cooldown: 10 seconds.

Deliver a powerful upward sword swing that briefly interrupts enemies and launches susceptible smaller monsters.

Against resistant enemies and bosses, apply appropriate poise damage instead of unconditional launching.

SKILL 4 — COLOSSUS BREAKER

Category: Offensive / Heavy Burst
Cooldown: 14 seconds.

Charge an extremely powerful overhead greatsword strike.

A fully committed attack deals tremendous damage.

The preparation should be clearly telegraphed and interruptible.

A missed attack should leave the player open to punishment.

SKILL 5 — TITAN'S ADVANCE

Category: Mobility
Cooldown: 10 seconds.

Perform a powerful forward step or short leap while carrying the greatsword.

Allows repositioning without activating a damaging hitbox.

SKILL 6 — RECOIL STEP

Category: Mobility
Cooldown: 9 seconds.

Use the weapon's physical momentum to perform a controlled backward or sideways repositioning movement.

Recover naturally into the greatsword combat stance.

SKILL 7 — UNYIELDING STANCE

Category: Defensive Buff
Cooldown: 16 seconds.

Temporarily increase resistance to knockback and attack interruption.

Does not grant invulnerability or permanently prevent stagger.

SKILL 8 — FOCUSED MIGHT

Category: Offensive Buff
Cooldown: 18 seconds.

Temporarily empower the next committed offensive attack.

The buff expires if not used within its duration.

Prevent excessive damage stacking with other modifiers.

COMBAT PLAYSTYLE

Predict enemy behavior, establish positioning, commit to attacks, and punish large vulnerability windows.

Greatsword should have superior damage per hit without automatically having superior sustained DPS.

==================================================
5. BOW
==================================================

COMBAT IDENTITY

Precise, mobile, ranged, and positioning-focused.

Strengths:
- Long attack range.
- Precision damage.
- Kiting.
- Reliable ranged damage.

Weaknesses:
- Vulnerability at close range.
- Projectile travel time.
- Dependence on accurate aiming.
- Limited frontal defense.

SKILL 1 — PIERCING ARROW

Category: Offensive / Linear Damage
Cooldown: 6 seconds.

Fire a concentrated arrow that penetrates multiple aligned enemies.

Damage decreases after penetrating the initial target.

Respect environmental obstruction.

SKILL 2 — SPLINTER VOLLEY

Category: Offensive / Area Damage
Cooldown: 7 seconds.

Fire multiple arrows across a frontal cone.

Effective against groups of enemies.

Limit the total damage that overlapping arrows can inflict against one target.

SKILL 3 — PINNING SHOT

Category: Offensive / Movement Control
Cooldown: 8 seconds.

Fire a precise arrow that damages and temporarily slows an enemy.

Respect enemy crowd-control resistance.

SKILL 4 — DEADEYE

Category: Offensive / Precision Burst
Cooldown: 12 seconds.

Prepare and release a powerful charged arrow.

Reward accurate aiming and careful attack timing.

The charging animation should expose a meaningful opportunity for opponents to interrupt or evade the shot.

SKILL 5 — VAULTING RETREAT

Category: Mobility
Cooldown: 8 seconds.

Leap backward while maintaining aim toward the enemy.

Does not automatically fire an arrow or deal damage.

SKILL 6 — WINDSTEP

Category: Mobility
Cooldown: 10 seconds.

Perform a rapid lateral repositioning maneuver while maintaining a combat-ready bow posture.

Allows the player to manage distance and avoid incoming attacks.

SKILL 7 — HUNTER'S FOCUS

Category: Offensive Buff
Cooldown: 16 seconds.

Temporarily improve projectile speed and reduce the draw time of a limited number of eligible attacks.

Do not allow unlimited rapid-fire attacks.

SKILL 8 — TRAILWISE

Category: Defensive Utility Buff
Cooldown: 15 seconds.

Temporarily increase resistance to slowing and displacement effects.

Helps the player maintain positioning without granting excessive defensive strength.

COMBAT PLAYSTYLE

Maintain distance, predict movement, aim accurately, and reposition efficiently.

Bow should not be able to escape melee opponents indefinitely.

==================================================
6. STAFF
==================================================

COMBAT IDENTITY

Magical, tactical, area-focused, and elemental.

Strengths:
- Magical ranged attacks.
- Battlefield control.
- Delayed area damage.
- Elemental status effects.
- Tactical zone placement.

Weaknesses:
- Interruptible casting.
- Limited physical defense.
- Committed spell animations.
- Dependence on predicting enemy movement.

SKILL 1 — ARCANE LANCE

Category: Offensive / Magical Projectile
Cooldown: 5 seconds.

Release a concentrated magical projectile along the player's aiming direction.

Its appearance and existing elemental interactions should depend on the equipped staff.

SKILL 2 — RUNIC ERUPTION

Category: Offensive / Delayed Area Damage
Cooldown: 8 seconds.

Create a visible magical marking on the ground that erupts after a short delay.

Deals damage to enemies remaining inside the marked area.

The warning must be clearly readable by PvP opponents.

SKILL 3 — BINDING SIGIL

Category: Offensive / Area Control
Cooldown: 10 seconds.

Create a temporary damaging magical field that slows susceptible enemies.

Limit damage tick frequency, slow duration, and elemental proc frequency.

SKILL 4 — ASTRAL DESCENT

Category: Offensive / Heavy Magical Damage
Cooldown: 14 seconds.

Perform a committed casting animation before releasing a powerful magical impact at a targeted location.

The skill should reward prediction and accurate placement.

SKILL 5 — RIFT STEP

Category: Mobility
Cooldown: 10 seconds.

Perform a short magical blink to a valid nearby location.

Cannot bypass solid walls, map boundaries, or invalid terrain.

No direct damage.

SKILL 6 — ARCANE DRIFT

Category: Mobility
Cooldown: 9 seconds.

Glide rapidly in the selected direction using a short-lived magical movement effect.

No direct damage or unconditional invulnerability.

SKILL 7 — ARCANE WARD

Category: Defensive Buff
Cooldown: 16 seconds.

Create a temporary magical barrier that absorbs a limited amount of incoming damage.

The barrier expires when its strength or duration is depleted.

SKILL 8 — SPELLWEAVER'S FOCUS

Category: Offensive Buff
Cooldown: 18 seconds.

Temporarily reduce the casting time of a limited number of subsequent eligible spells.

Do not remove essential spell telegraphs or all attack recovery.

COMBAT PLAYSTYLE

Control enemy movement, predict positioning, place spells effectively, and exploit vulnerable targets.

Powerful magical effects must remain readable and avoid permanent crowd control.

==================================================
7. GAUNTLET
==================================================

COMBAT IDENTITY

Physical, relentless, fast, and close-range.

Strengths:
- Rapid close-range attacks.
- Offensive pressure.
- Interruption.
- Poise breaking.
- Responsive movement.

Weaknesses:
- Extremely short reach.
- Exposure to ranged enemies.
- Dependence on continuous close-range positioning.

SKILL 1 — HAMMER FIST

Category: Offensive / Interruption
Cooldown: 5 seconds.

Deliver a powerful forward punch dealing high poise damage.

Effective against enemies preparing attacks.

SKILL 2 — RISING KNUCKLE

Category: Offensive / Stagger
Cooldown: 7 seconds.

Perform an explosive uppercut that briefly staggers enemies and launches susceptible smaller monsters.

Respect boss and PvP crowd-control resistance.

SKILL 3 — CYCLONE FISTS

Category: Offensive / Area Damage
Cooldown: 8 seconds.

Perform a rotating series of powerful punches that damages enemies surrounding the player.

Prevent every individual hit from applying full stagger and elemental effects.

SKILL 4 — HUNDRED FISTS

Category: Offensive / Multi-Hit Burst
Cooldown: 12 seconds.

Deliver a rapid, committed succession of punches followed by a powerful finishing strike.

The entire attack sequence must have a controlled total damage budget.

Allow opponents to avoid or interrupt the attack where appropriate.

SKILL 5 — RUSH STEP

Category: Mobility
Cooldown: 7 seconds.

Perform an explosive short-range forward dash while maintaining a fighting posture.

No direct damage.

SKILL 6 — SLIP STEP

Category: Mobility
Cooldown: 7 seconds.

Perform a quick sideways or backward evasive movement while maintaining raised fists.

SKILL 7 — IRON BODY

Category: Defensive Buff
Cooldown: 15 seconds.

Temporarily increase resistance to stagger and attack interruption.

Does not provide complete immunity to powerful attacks.

SKILL 8 — FIGHTING RHYTHM

Category: Offensive Buff
Cooldown: 16 seconds.

Temporarily increase the attack speed of eligible basic attacks.

Keep the attack-speed modifier capped and prevent unintended infinite interruption chains.

COMBAT PLAYSTYLE

Close the distance, maintain pressure, interrupt enemy attacks, and sustain offensive momentum.

Gauntlet should reward aggression without allowing permanent enemy stun-locking.

==================================================
8. DUAL DAGGERS
==================================================

COMBAT IDENTITY

Fast, agile, precise, and opportunistic.

Strengths:
- Very high attack speed.
- Superior evasive mobility.
- Positional burst damage.
- Rapid recovery.

Weaknesses:
- Extremely short attack range.
- Low defensive capabilities.
- Dependence on timing and positioning.

SKILL 1 — CROSSCUT

Category: Offensive / Rapid Damage
Cooldown: 5 seconds.

Perform two rapid crossing dagger strikes against a nearby enemy.

Both attacks share a controlled total damage budget.

SKILL 2 — TENDON SLASH

Category: Offensive / Movement Control
Cooldown: 7 seconds.

Deliver a precise low strike that damages and temporarily slows an enemy.

Respect slow resistance and diminishing returns where applicable.

SKILL 3 — WHIRLING BLADES

Category: Offensive / Area Damage
Cooldown: 8 seconds.

Perform a fast spinning dagger attack that damages nearby enemies through multiple controlled hits.

SKILL 4 — SILENT EXECUTION

Category: Offensive / Precision Burst
Cooldown: 12 seconds.

Deliver a powerful precision strike that deals bonus damage when connecting from an enemy's exposed rear.

The positional bonus must be evaluated accurately.

Do not automatically teleport behind targets.

SKILL 5 — SHADOWSTEP

Category: Mobility
Cooldown: 7 seconds.

Perform an extremely fast directional dash with short-lived movement afterimages.

No direct damage or guaranteed invulnerability.

SKILL 6 — ACROBAT'S ESCAPE

Category: Mobility
Cooldown: 8 seconds.

Perform an agile evasive leap in a selected direction and rapidly recover into a combat-ready stance.

SKILL 7 — ELUSIVE GUARD

Category: Defensive Buff
Cooldown: 14 seconds.

Temporarily reduce damage from the next eligible incoming hit while repositioning.

Does not provide permanent protection.

SKILL 8 — ASSASSIN'S FOCUS

Category: Offensive Buff
Cooldown: 16 seconds.

Temporarily empower the next precise offensive attack with increased critical or precision damage.

Limit critical damage stacking and ensure the buff expires if unused.

COMBAT PLAYSTYLE

Approach, attack during short openings, reposition, and repeat.

Dual Daggers must not have unavoidable burst damage, permanent invisibility, or excessive invulnerability.

==================================================
9. SPEAR
==================================================

COMBAT IDENTITY

Technical, disciplined, and spacing-focused.

Strengths:
- Superior melee reach.
- Precise linear attacks.
- Counter-engagement.
- Controlling enemy approaches.

Weaknesses:
- Less effective inside optimal striking distance.
- Directional attack commitment.
- Dependence on positioning.

SKILL 1 — PIERCING THRUST

Category: Offensive / Precision Damage
Cooldown: 5 seconds.

Perform a long-reaching spear thrust.

Deal increased damage when connecting near the spear tip.

SKILL 2 — REAPING SWEEP

Category: Offensive / Area Control
Cooldown: 7 seconds.

Perform a wide horizontal spear sweep that damages and displaces nearby enemies.

SKILL 3 — IMPALING LINE

Category: Offensive / Linear Area Damage
Cooldown: 9 seconds.

Deliver a powerful forward thrust that damages multiple aligned enemies.

Apply diminishing damage after striking the first target.

SKILL 4 — PUNISHING PIKE

Category: Offensive / Counter-Engagement
Cooldown: 10 seconds.

Perform a committed spear thrust that deals additional damage against enemies actively charging or approaching.

Reward precise timing rather than automatic counterattacks.

SKILL 5 — LANCER'S ADVANCE

Category: Mobility
Cooldown: 8 seconds.

Perform quick forward footwork to establish optimal spear distance.

No direct damage.

SKILL 6 — MEASURED RETREAT

Category: Mobility
Cooldown: 8 seconds.

Move rapidly backward while keeping the spear pointed toward the enemy.

Maintain the player's aiming direction.

SKILL 7 — BRACE POSITION

Category: Defensive Buff
Cooldown: 15 seconds.

Temporarily increase resistance to frontal stagger and displacement effects.

SKILL 8 — REACH DISCIPLINE

Category: Offensive Utility Buff
Cooldown: 16 seconds.

Temporarily improve the reach of eligible spear thrust attacks by a modest amount.

Update the visual attack reach and hitbox accurately.

Prevent excessive reach that invalidates other melee weapons.

COMBAT PLAYSTYLE

Maintain optimal distance, control enemy approaches, and punish aggressive movement.

Spear should excel at spacing without automatically defeating shorter-range weapons.

==================================================
10. BATTLEAXE
==================================================

COMBAT IDENTITY

Aggressive, physical, relentless, and cleave-focused.

Strengths:
- Powerful sweeping attacks.
- Sustained aggression.
- Physical wounds.
- Reliable area damage.

Weaknesses:
- Predictable attack trajectories.
- Committed swings.
- Moderate mobility.
- Vulnerability during attack recovery.

SKILL 1 — HOOKING HEW

Category: Offensive / Enemy Displacement
Cooldown: 6 seconds.

Deliver a hooked axe strike that damages and slightly pulls susceptible enemies toward the player.

Respect displacement resistance.

SKILL 2 — REND

Category: Offensive / Sustained Damage
Cooldown: 7 seconds.

Deliver a powerful cutting attack that applies a temporary physical damage-over-time wound.

Repeated wound applications must follow controlled stacking and refresh rules.

SKILL 3 — REAPER'S ARC

Category: Offensive / Area Damage
Cooldown: 8 seconds.

Perform a powerful sweeping axe attack designed to cleave through groups of enemies.

SKILL 4 — HEADSMAN'S FALL

Category: Offensive / Conditional Burst
Cooldown: 12 seconds.

Deliver a committed downward axe strike that deals additional damage against enemies affected by Rend.

This creates a tactical offensive synergy without requiring a fixed attack combo.

SKILL 5 — WARSTRIDE

Category: Mobility
Cooldown: 9 seconds.

Surge forward using an aggressive movement animation.

Allows the player to close gaps without dealing damage.

SKILL 6 — REAVER'S PIVOT

Category: Mobility
Cooldown: 9 seconds.

Perform a short rotating repositioning movement around or beside a target.

Do not automatically deal damage during the movement.

SKILL 7 — BERSERKER'S RESOLVE

Category: Defensive Buff
Cooldown: 16 seconds.

Temporarily reduce incoming damage and increase resistance to interruption.

Should support aggressive combat without replacing Sword & Shield's defensive specialization.

SKILL 8 — BATTLE TEMPER

Category: Offensive Buff
Cooldown: 18 seconds.

During a temporary buff window, successful offensive actions grant small capped damage bonuses.

Prevent unlimited stacking.

Multi-hit attacks must not instantly generate maximum stacks.

COMBAT PLAYSTYLE

Apply wounds, sustain offensive pressure, and reward successful extended combat exchanges.

Greatsword should specialize in powerful individual strikes, while Battleaxe specializes in sustained aggression.

==================================================
11. RELATIVE WEAPON CLASS ATTRIBUTES
==================================================

Use the following as initial relative design targets on a scale of 1–5.

Weapon:
Damage per hit / Attack speed / Defense / Mobility / Reach / Crowd control

Sword & Shield:
3 / 3 / 5 / 3 / 2 / 4

Greatsword:
5 / 1 / 3 / 2 / 3 / 4

Bow:
3 / 3 / 2 / 4 / 5 / 3

Staff:
4 / 2 / 2 / 3 / 5 / 5

Gauntlet:
2 / 5 / 3 / 4 / 1 / 4

Dual Daggers:
2 / 5 / 1 / 5 / 1 / 2

Spear:
3 / 3 / 2 / 3 / 4 / 4

Battleaxe:
4 / 2 / 3 / 3 / 3 / 3

These are relative design targets rather than final statistical values.

Do not simply add these values together to determine weapon balance.

Damage per hit is different from sustained damage output.

Account for:
- Attack speed.
- Animation duration.
- Anticipation.
- Recovery.
- Range.
- Hitbox.
- Mobility.
- Damage uptime.
- Defensive utility.
- Enemy behavior.
- Cooldown availability.
- Opportunity cost.
- Player execution difficulty.

==================================================
12. WEAPON VARIATIONS FOR EXISTING ARMOR SETS
==================================================

We already have multiple armor sets implemented in the game.

Inspect every currently implemented armor set, equipment collection, material tier, elemental theme, and monster-inspired equipment design.

For every existing complete armor set, create corresponding weapon variations for all eight weapon classes.

Each existing armor set should have matching:

1. Sword & Shield
2. Greatsword
3. Bow
4. Staff
5. Gauntlet
6. Dual Daggers
7. Spear
8. Battleaxe

First identify the actual armor sets and equipment assets currently implemented.

Use the existing armor designs as the source of truth.

Do not invent replacement armor collections or unnecessarily redesign existing armor.

If a matching weapon variant already exists, preserve it and create only the missing variants.

For every armor set, establish a consistent weapon collection sharing its:
- Visual identity.
- Material composition.
- Color palette.
- Elemental theme.
- Ornamentation.
- Monster-inspired characteristics, where applicable.
- Crafting tier.
- Rarity.
- Lore.
- Equipment progression.

For example, if a Lightning armor set already exists, create:

- Lightning Sword & Shield.
- Lightning Greatsword.
- Lightning Bow.
- Lightning Staff.
- Lightning Gauntlets.
- Lightning Dual Daggers.
- Lightning Spear.
- Lightning Battleaxe.

This is an illustrative example. Follow the actual existing armor and weapon naming conventions.

WEAPON VARIATION DESIGN

Every matching weapon must be individually designed according to its weapon class.

Do not simply stretch, rotate, resize, or recolor an existing sword to create the other weapon types.

Each weapon should have a recognizable silhouette and natural construction appropriate to its purpose.

For example:
- Greatswords should appear heavy and substantial.
- Bows should have appropriate limbs, grip, and bowstring.
- Staffs should communicate their magical theme.
- Gauntlets should fit naturally around the character's hands.
- Dual Daggers should appear lightweight and agile.
- Spears should have recognizable shafts and spearheads.
- Battleaxes should have convincing axeheads and weight distribution.
- Sword & Shield should maintain consistent sword and shield craftsmanship.

ELEMENTAL WEAPON VARIATIONS

Every elemental weapon collection should have a consistent visual identity while adapting its effects to the individual weapon class.

For example:

Lightning:
- Sword & Shield: electrical blade trails and shield impact sparks.
- Greatsword: powerful electrical arc effects.
- Bow: lightning-infused projectiles.
- Staff: concentrated electrical magical effects.
- Gauntlet: electrical bursts synchronized with punches.
- Dual Daggers: fast, sharp electrical streaks.
- Spear: focused linear electrical thrust effects.
- Battleaxe: heavy electrical cleave effects.

Follow the existing elemental system and implemented elemental behavior.

Apply the same design principles to every other currently implemented elemental equipment collection.

Do not assume an element exists before inspecting the project.

Do not simply recolor identical effects for every element.

Give elemental effects appropriate shapes, movement, particles, trails, impact behavior, and visual characteristics.

WEAPON VARIATION BALANCE

Weapon variations of the same class must retain the same eight core active skills.

Different variants may modify:
- Base damage.
- Attack speed within an appropriate range.
- Elemental damage.
- Status-effect application.
- Poise damage.
- Critical properties.
- Weapon-specific passive modifiers.
- Visual effects.
- Sound effects.

Maintain balance between variants of comparable progression tiers.

Avoid making one elemental variant universally superior to every other variation.

Different elemental variants should offer meaningful trade-offs and situational advantages.

Respect existing armor and equipment progression.

Players should be able to equip weapons independently of armor unless an existing explicit set-bonus mechanic requires otherwise.

Do not force players to wear a complete matching armor set to use a corresponding weapon.

Integrate all new weapon variations into the existing:
- Equipment database.
- Inventory.
- Equipment interface.
- Crafting system.
- Item descriptions.
- Tooltips.
- Item icons.
- Weapon animations.
- Elemental system.
- Item progression.
- Save and load systems.
- Loot system, where appropriate.

Generate an equipment coverage matrix showing every existing armor collection against the eight weapon classes.

Identify:
- Already implemented matching weapons.
- Missing weapon variations.
- Required weapon assets.
- Required elemental effects.
- Required crafting or equipment data.

Use this matrix to guide implementation and avoid duplicate work.

==================================================
13. ANIMATION AND VISUAL EFFECT DIRECTION
==================================================

We already have implemented high-quality combat animations and visual effects.

Use our existing combat effects as the primary creative and artistic direction for all eight weapon classes.

Inspect existing:
- Character sprites.
- Armor animations.
- Weapon animations.
- Weapon trails.
- Attack impact effects.
- Elemental effects.
- Particles.
- Dynamic lighting.
- Shockwaves.
- Buff effects.
- Movement effects.
- Hitstop.
- Camera shake.
- Sound effects.

Preserve the current visual quality and established game identity.

I want every weapon class and skill to feel unique, smooth, impactful, detailed, and fantasy-like.

Do not unnecessarily replace or downgrade existing functional visual effects.

Every attack animation should communicate:
- Anticipation.
- Weight.
- Acceleration.
- Momentum.
- Active attack motion.
- Impact.
- Follow-through.
- Recovery.

Maintain consistent:
- Pixel density.
- Character proportions.
- Sprite resolution.
- Equipment alignment.
- Sprite pivots.
- Camera perspective.
- Directional orientations.
- Shading style.
- Modular armor and equipment architecture.

The character's body, legs, arms, torso, and weapons should move naturally.

Avoid rotating static sprites as a substitute for actual character animation.

Make every weapon's physical movement appropriate to its weight, size, attack style, and combat identity.

Greatsword and Battleaxe should communicate substantial physical weight.

Dual Daggers and Gauntlet should communicate speed and agility.

Spear should communicate precision and controlled reach.

Bow should communicate drawing, aiming, releasing, and repositioning.

Staff should communicate deliberate magical casting.

Sword & Shield should communicate balanced offensive and defensive movement.

==================================================
14. OPENART AI CREDIT MANAGEMENT
==================================================

Use OpenArt AI through the available integration when new assets are genuinely required.

Be mindful of credit consumption because we will support eight weapon classes and multiple equipment variations.

Before generating new assets:
- Inspect existing character animations.
- Inspect all currently implemented armor sets.
- Inspect all existing weapon assets.
- Identify reusable visual effects.
- Identify reusable equipment layers.
- Identify reusable character poses.
- Identify missing assets.

Reuse the base character and modular armor animation architecture wherever possible.

Do not generate every skill animation separately for every armor set and weapon variation if the existing modular system can support interchangeable equipment.

Instead, separate:
- Base character animations.
- Armor layers.
- Weapon layers.
- Weapon attachment positions.
- Elemental effects.
- Weapon trails.
- Impact particles.
- Buff particles.
- Movement effects.
- Dynamic lighting.

Create weapon-specific animations where necessary, but reuse those animations across compatible weapon variations.

Target smooth 60 FPS animation playback.

Generate up to approximately 60 unique frames per sequence when beneficial.

Generate additional frames when needed to achieve natural movement and smooth transitions.

Do not artificially increase frame counts or generate unnecessary duplicate frames.

Validate one directional animation before generating the remaining directions.

If only one section of an animation requires correction, regenerate or refine that section instead of regenerating the entire animation.

If OpenArt AI integration is unavailable, prepare detailed generation prompts and identify missing assets rather than silently substituting another service.

==================================================
15. PVP BALANCING PRINCIPLES
==================================================

PvP is a major part of our game.

Every weapon class must be competitively viable.

No weapon should automatically counter or defeat another weapon solely because of its class.

Weapons should counter player behaviors rather than predetermined weapon matchups.

For example:
- Greatsword punishes predictable positioning.
- Bow punishes poor distance management.
- Staff punishes predictable movement.
- Gauntlet punishes passive close-range play.
- Dual Daggers punish exposed positioning.
- Spear punishes careless approaches.
- Battleaxe punishes prolonged exchanges.
- Sword & Shield punishes overcommitted attacks.

Each weapon must have meaningful counterplay.

Balance powerful mechanics through appropriate disadvantages.

High burst damage:
- Requires anticipation, accuracy, commitment, or recovery.

High attack speed:
- Lower individual damage and controlled elemental proc frequency.

Long range:
- Greater vulnerability when enemies successfully close the distance.

High defense:
- Moderate offensive potential and limited defensive buff uptime.

High mobility:
- Limited cooldown availability, movement distance, or defensive protection.

High crowd control:
- Shared diminishing returns and resistance.

Powerful area damage:
- Delayed activation, directional restrictions, or reduced single-target efficiency.

Do not allow:
- Permanent stun-locking.
- Permanent slowing.
- Unavoidable attack chains.
- Unlimited invulnerability.
- Unlimited mobility.
- Unlimited damage stacking.
- Guaranteed instant kills.
- Excessive automatic targeting.
- Unavoidable elemental damage.
- Permanent defensive or offensive buffs.
- Cooldown bypass exploits.

Every high-impact attack should have readable anticipation and meaningful recovery.

Players must be able to outplay opponents through skill, timing, positioning, accurate aiming, prediction, defensive timing, and cooldown management.

==================================================
16. UNIVERSAL CROWD CONTROL
==================================================

Use a shared crowd-control framework across all weapons, elements, enemies, and players.

Support configurable:
- Stun resistance.
- Stagger resistance.
- Knockback resistance.
- Pull resistance.
- Slow resistance.
- Launch resistance.
- Poise damage.
- Crowd-control immunity.
- Crowd-control diminishing returns.

For initial testing, use diminishing returns for repeated successful stuns:

First stun:
100% duration.

Second consecutive stun:
60% duration.

Third consecutive stun:
30% duration.

Further stuns:
Temporary stun immunity until the recovery window expires.

Apply these rules across multiple attackers rather than independently for each weapon.

Implement appropriate separate rules for slows, knockback, and other control effects.

Do not unnecessarily reduce normal health damage simply because a crowd-control effect is resisted.

Multi-hit attacks must share controlled poise damage, crowd-control, and elemental proc budgets.

==================================================
17. PVE AND ENEMY HORDE BALANCING
==================================================

Our game includes large groups and hordes of monsters.

Every weapon class should have at least one dependable area-damage skill.

However, every weapon should handle hordes differently.

Sword & Shield:
Crowd control, displacement, defensive buffs, and controlled attacks.

Greatsword:
Powerful sweeping attacks and heavy impacts.

Bow:
Ranged volleys and distance management.

Staff:
Persistent area control and delayed magical attacks.

Gauntlet:
Rapid close-range area attacks.

Dual Daggers:
Quick spinning attacks and evasive repositioning.

Spear:
Linear attacks, controlled approaches, and spacing.

Battleaxe:
Powerful cleaving and sustained aggression.

Avoid forcing players to use a specific weapon class to defeat regular enemies.

Enemy formations, resistances, movement, and attack patterns should naturally create different tactical opportunities.

==================================================
18. BOSS FIGHT BALANCING
==================================================

Every weapon must remain viable against bosses.

Sword & Shield:
Create vulnerability windows and withstand dangerous situations.

Greatsword:
Exploit longer attack openings with powerful committed strikes.

Bow:
Maintain consistent ranged damage while managing distance.

Staff:
Predict boss movement and place powerful spells accurately.

Gauntlet:
Maintain close-range pressure and contribute significant poise damage.

Dual Daggers:
Exploit short vulnerability windows and exposed positions.

Spear:
Maintain effective melee distance and deliver precision attacks.

Battleaxe:
Maintain sustained damage through wounds and repeated attacks.

Bosses should have configurable:
- Health.
- Armor.
- Poise.
- Elemental resistances.
- Slashing resistance.
- Blunt resistance.
- Piercing resistance.
- Crowd-control resistance.
- Vulnerability duration.
- Movement behavior.
- Attack patterns.

Boss resistance should not completely invalidate a weapon's primary identity.

For example, bosses resistant to stun may still receive applicable poise damage.

Positional and conditional damage mechanics should have meaningful opportunities against bosses.

Avoid percentage-based maximum-health damage that causes particular weapons to become disproportionately powerful.

==================================================
19. MULTIPLAYER AND TECHNICAL REQUIREMENTS
==================================================

Reuse and extend our existing Godot combat architecture.

Do not unnecessarily rebuild existing functional systems.

Support:
- Universal combat state machine.
- Weapon-specific combat states.
- Weapon-specific light and heavy attacks.
- Weapon-specific defensive actions.
- Configurable skill keybindings.
- Eight active skill slots.
- Skill cooldown tracking.
- Input buffering.
- Animation-driven hitbox activation.
- Directional targeting.
- Projectile travel.
- Line-of-sight validation.
- Collision-aware movement.
- Per-activation enemy hit tracking.
- Health and poise.
- Damage resistances.
- Armor and armor reduction.
- Temporary buffs and debuffs.
- Elemental modifiers.
- Equipment modifiers.
- PvP and PvE balance modifiers.
- Multiplayer synchronization.
- Server-authoritative combat outcomes where applicable.

Keep skill data separate from the player controller.

Use reusable data-driven configurations for:
- Skill IDs.
- Skill descriptions.
- Skill icons.
- Animation references.
- Damage multipliers.
- Attack ranges.
- Hitboxes.
- Cooldowns.
- Status effects.
- Movement distances.
- Buff durations.
- Elemental effects.
- Weapon restrictions.
- PvP modifiers.
- PvE modifiers.

Preserve stable IDs and existing player save data.

Keep previously implemented skills that are removed from the default loadout available as potential future alternative skills rather than permanently deleting them.

==================================================
20. TESTING AND COMPETITIVE BALANCING
==================================================

Extend the existing combat training ground to support all eight weapon classes.

Test against:
- Standard training dummies.
- Heavy training dummies.
- Reactive training dummies.
- Moving enemies.
- Ranged enemies.
- Armored enemies.
- Large enemy hordes.
- Bosses.
- PvP opponents.

Test all 28 unique cross-weapon PvP matchups.

Also test same-weapon matchups.

Evaluate:
- Burst damage.
- Sustained damage.
- Damage per second.
- Time to kill.
- Attack recovery.
- Defense.
- Damage mitigation.
- Crowd-control uptime.
- Mobility availability.
- Effective attack range.
- Accuracy requirements.
- Skill execution difficulty.
- Cooldown availability.
- Offensive and defensive buff uptime.

Test different arena sizes, terrain layouts, obstacles, and team compositions.

Use approximately 45–55% matchup win rates among similarly skilled and comparably equipped players as an initial competitive balancing target.

This is a playtesting target, not a requirement to artificially force identical results.

For PvE, compare:
- Enemy horde clear times.
- Boss clear times.
- Survivability.
- Damage uptime.
- Positioning requirements.
- Skill effectiveness.

Where necessary, use configurable PvP and PvE modifiers without fundamentally changing each skill's behavior.

Do not claim that all weapons are balanced until actual testing supports the conclusion.

==================================================
21. IMPLEMENTATION ORDER
==================================================

Although this is a single master prompt, divide implementation into manageable milestones.

PHASE 1 — EXISTING SYSTEM AUDIT

Inspect the current combat, equipment, armor, animation, elemental, multiplayer, crafting, and skill systems.

Identify reusable systems and existing assets.

PHASE 2 — UNIVERSAL WEAPON FRAMEWORK

Ensure the architecture supports all eight weapon classes and eight active skill slots.

Preserve existing Sword & Shield functionality.

PHASE 3 — SWORD & SHIELD REWORK

Reorganize Sword & Shield into four offensive skills, two mobility skills, and two buff skills.

Preserve existing high-quality animations and visual effects.

PHASE 4 — REMAINING WEAPON CLASSES

Implement each remaining weapon sequentially:

1. Greatsword
2. Bow
3. Staff
4. Gauntlet
5. Dual Daggers
6. Spear
7. Battleaxe

For each weapon:
- Implement the basic combat mechanics.
- Implement combat stance and movement.
- Implement light and heavy attacks.
- Implement weapon-specific defensive behavior.
- Implement the eight active skills.
- Integrate animations and visual effects.
- Test against enemies and other weapon classes.

PHASE 5 — EXISTING ARMOR COLLECTION WEAPON VARIATIONS

Create the equipment coverage matrix.

Generate all missing matching weapon variants for every existing armor collection.

Integrate variants with the equipment, crafting, animation, and elemental systems.

PHASE 6 — COMBAT BALANCING

Perform comprehensive PvP, PvE, boss, and monster horde testing.

Refine numerical values, animation timings, hitboxes, recovery windows, buff durations, and cooldowns.

PHASE 7 — FINAL POLISH

Improve animation quality, visual effects, audio, responsiveness, equipment consistency, and performance.

Do not rush through implementation at the expense of quality.

Complete and validate each milestone before proceeding.

==================================================
22. FINAL CREATIVE DIRECTION
==================================================

I want every weapon class to feel equally rewarding to learn and master.

Every weapon should have distinct movements, satisfying impacts, recognizable combat techniques, unique strengths, weaknesses, and tactical opportunities.

Our existing combat animations and visual effects should remain the primary visual direction for the game.

Maintain the same level of detail, smoothness, impact, fantasy-like presentation, and overall visual quality across all weapon classes.

Create matching weapon variations for every currently implemented armor collection.

Update the visual effects of every skill depending on the currently equipped weapon, its element, and its associated effects.

Ensure elemental variations remain visually distinct without introducing unfair competitive advantages.

Be mindful of OpenArt AI credit usage, maximize asset reuse, and generate additional assets and animation frames when genuinely necessary.

The ultimate goal is a polished, balanced, responsive, and skill-based combat system suitable for PvP, PvE, monster hordes, boss fights, and multiplayer.

Players should win because they understand their weapon and use it effectively, not because they selected an inherently superior weapon.

I'll rely on your judgment, creativity, technical expertise, and playtesting to achieve the best possible result.