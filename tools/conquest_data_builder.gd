extends SceneTree
## Makes the figurines, abilities, bonuses and rules of Crown & Conquest once (docs/conquest.md); files that are there are kept
## (designer edits), unless run with `-- force`. godot --headless --path . --script res://tools/conquest_data_builder.gd
## A figurine's numbers: its class's (ROLES) x its rarity's (RARITY) x its own two factors x its tuning (tools/conquest_tuning.json,
## written by tools/conquest_balance.gd).

const A := FigurineAbility.Aim
const R := FigurineData.Role
const T := FigurineData.Target
const D := FigurineEffect.Kind.DAMAGE
const H := FigurineEffect.Kind.HEAL
const S := FigurineEffect.Kind.SHIELD
const ST := FigurineEffect.Kind.STATUS
const L := FigurineEffect.Kind.LEECH
const X := FigurineEffect.Kind.SACRIFICE
const K := FigurineEffect.Kind.EXECUTE
const OUT := "res://data/conquest/"
const TUNING := "res://tools/conquest_tuning.json"

const RARITY := [1.91, 1.86, 1.77, 2.09, 2.38, 2.82] ## health and damage, each
# health, damage, attacks/s, range, armor, magic, tiles/s, crit
const ROLES := {
	R.GUARDIAN: [112, 6, 0.7, 1, 4, 1, 1.3, 0.03], R.WARRIOR: [72, 7.5, 0.9, 1, 1.5, 0, 1.6, 0.07], R.ARCHER: [35.5, 5.7, 0.8, 4, 0, 0, 1.4, 0.08],
	R.ASSASSIN: [63, 9.5, 1.15, 1, 0, 0, 2.2, 0.2], R.CAVALRY: [84, 9, 0.85, 1, 2, 0, 2.3, 0.07], R.SPEARMAN: [64, 7.2, 0.8, 2, 1, 0, 1.4, 0.05],
	R.SUPPORT: [56, 5, 0.8, 2, 1, 1, 1.5, 0.05], R.HEALER: [48, 4.5, 0.7, 3, 0, 2, 1.5, 0.03], R.CONTROLLER: [50, 7, 0.7, 4, 0, 2, 1.4, 0.05],
	R.SUMMONER: [58, 6.5, 0.7, 3, 0, 2, 1.4, 0.05], R.COMMANDER: [84, 8.5, 0.8, 1, 2.5, 1, 1.4, 0.08], R.MONSTER: [95, 9, 0.9, 1, 0.5, 0, 2.0, 0.08],
}
const PI := FigurineEffect.Kind.PIERCE
const PU := FigurineEffect.Kind.PUSH
const PL := FigurineEffect.Kind.PULL
const CL := FigurineEffect.Kind.CLEANSE
const PG := FigurineEffect.Kind.PURGE
const Z := FigurineEffect.Kind.ZONE
const DR := FigurineEffect.Kind.DRAIN
const BR := FigurineEffect.Kind.BREAK
const RU := FigurineEffect.Kind.RUNE

# Changed ground: name, words, what enemies get, what friends get, {the rest}
const N0 := ""
const ZONES := {
	"web": ["Web", "Enemies stick to it.", [[ST, 0.0, "root", 1.0]], [], {"once": true}],
	"roots": ["Roots", "They hold an enemy's feet.", [[ST, 0.0, "root", 1.0], [ST, 0.25, "lame", 1.0]], [], {"once": true}],
	"thorns": ["Great Roots", "They hold an enemy's feet and tear at him.", [[ST, 0.0, "root", 1.3], [D, 0.35]], [], {"once": true}],
	"trap": ["Snare", "The first enemy who steps on it is caught.", [[ST, 0.0, "root", 2.2], [D, 1.1]], [], {"ends_when_used": true}],
	"fire": ["Fire", "Enemies in it burn.", [[D, 0.22], [ST, 0.16, "burn", 1.5]], [], {"lights": true}],
	"frost": ["Frost", "Enemies in it get colder and colder.", [[ST, 0.14, "chill", 1.6], [D, 0.1]], [], {}],
	"winter": ["Winter", "Enemies in it get colder and colder. It grows.", [[ST, 0.12, "chill", 1.6], [D, 0.1]], [], {"grows": true}],
	"mire": ["Mire", "Enemies sink in and walk slowly.", [[ST, 0.4, "lame", 0.7]], [], {}],
	"hush": ["Silence", "No enemy in it can use an ability.", [[ST, 0.0, "silence", 0.9]], [], {}],
	"stones": ["Old Stones", "Old signs light up. Enemies in it are slow and can not use an ability.", [[ST, 0.0, "silence", 0.9], [ST, 0.3, "slow", 0.7]], [], {}],
	"shelter": ["Shelter", "Friends in it take less damage.", [], [[ST, 0.32, "ward", 0.7]], {}],
	"wall": ["Shield Wall", "Friends in it are safe from most arrows.", [], [[ST, 0.55, "cover", 0.7]], {}],
	"fortress": ["Fortress", "Friends in it take only half the damage.", [], [[ST, 0.5, "ward", 0.7]], {}],
	"grove": ["Grove", "Friends in it get health back. Enemies in it are slow.", [[ST, 0.35, "lame", 0.7]], [[H, 0.4]], {}],
	"flag": ["Small Flag", "Friends near it hit faster.", [], [[ST, 0.15, "haste", 0.7]], {}],
	"banner": ["Banner", "Friends near it hit harder and have better armor.", [], [[ST, 0.18, "might", 0.7], [ST, 1.5, "guard", 0.7]], {}],
	"ash": ["Kingdom of Ash", "Undead friends in it are strong and get health back. Enemies in it are weak and heal badly.", [[ST, 0.25, "weak", 0.7], [ST, 0.6, "sick", 0.7]], [[ST, 0.3, "might", 0.7], [H, 0.3]], {"friends_are": "undead"}],
	"mud": ["Mud", "Enemies who follow it get stuck.", [[ST, 0.4, "lame", 0.8]], [], {}],
	"bones": ["Bone Heap", "No enemy can walk over it.", [], [], {"blocks": true}],
	"pikes": ["Grave Pikes", "No enemy can walk through them. Who stands beside them gets hurt.", [[D, 0.16], [ST, 0.25, "lame", 0.7]], [], {"blocks": true, "wide": 1}],
	"hedge": ["Thorn Hedge", "No enemy can walk through it. The thorns tear at who stands beside it.", [[D, 0.18], [ST, 0.35, "lame", 0.7]], [], {"blocks": true, "wide": 1}],
	"pillar": ["Old Pillar", "No enemy can walk there. Friends beside it take less damage. Then it falls on the enemies beside it.", [], [[ST, 0.25, "ward", 0.7], [ST, 0.45, "cover", 0.7]], {"blocks": true, "wide": 1, "ends": [[D, 0.9], [ST, 0.0, "stun", 0.6]]}],
	"acid": ["Acid", "It eats the armor of enemies. Fire makes a hot cloud of it.", [[ST, 3.5, "broken", 0.9], [D, 0.14]], [], {"burns": true}],
	"cloud": ["Hot Cloud", "Fire and poison have met. It burns the eyes.", [[D, 0.4], [ST, 0.3, "blind", 1.0]], [], {}],
	"spores": ["Mushrooms", "Friends near them get health back, little by little. They burn well.", [], [[H, 0.26]], {"burns": true}],
	"rune": ["Small Rune", "Magic does much less to friends on it. Steel does not care.", [], [[ST, 0.5, "runed", 0.7], [ST, 0.16, "ward", 0.7]], {}],
	"seal": ["Great Seal", "Magic of enemies is weak in it, and does little to friends. Called helpers fall apart.", [[ST, 0.4, "dull", 0.8], [D, 0.5, N0, 0.0, "called"]], [[ST, 0.5, "runed", 0.7]], {}],
	"sanctuary": ["Sanctuary", "It follows friends who are hurt, and heals them.", [], [[H, 0.5]], {"follows": true}],
	"defiance": ["Banner of Defiance", "Friends near it are held only half as long, and nobody can throw them back.", [], [[ST, 0.0, "defiant", 0.7], [ST, 0.12, "might", 0.7]], {}],
	"charge": ["Buried Charge", "The first enemy who steps on it sets it off.", [[D, 1.9], [PU, 1.0], [ST, 0.0, "stun", 0.5]], [], {"ends_when_used": true, "bursts": 1}],
	"briar": ["Briars", "They hold an enemy for a moment. Then he walks slowly.", [[ST, 0.0, "root", 0.9], [ST, 0.35, "lame", 1.5], [D, 0.35]], [], {"once": true}],
	"formation": ["Last Formation", "Friends in it take less damage and hit harder.", [], [[ST, 0.35, "ward", 0.7], [ST, 0.2, "might", 0.7]], {}],
	"tremor": ["Shaking Ground", "Something comes up here. Get away!", [[ST, 0.15, "lame", 0.6]], [], {}],
	"wyrmroots": ["Torn Roots", "They hold an enemy's feet.", [[ST, 0.0, "root", 1.0], [ST, 0.25, "lame", 1.5]], [], {"once": true}],
}
const N := ""
# name, words, aim, effects [kind, power, status or ground, seconds, only then], {the rest}, picture, what it is good for (ConquestLore)
const ABILITIES := {
	"stand_together": ["Stand Together", "While a friend on foot stands beside him, he has better armor.", A.BESIDE, [], {"self": [[ST, 3.0, "guard", 1.4]]}, "shield", "guard"],
	"driving_strike": ["Driving Strike", "A strong hit that pushes the enemy back.", A.TARGET, [[D, 1.9], [PU, 1.0]], {}, "heavy", "blow push"],
	"brace": ["Brace", "He sets his spear. Whoever rides at him is stopped and badly hurt.", A.BRACE, [[ST, 0.0, "stun", 1.4]], {"power": 0.32}, "thrust", "stop"],
	"quick_volley": ["Quick Volley", "Three quick arrows, one after the other.", A.TARGET, [[D, 0.75]], {"reach": 5, "count": 3}, "arrow", "shots"],
	"shield_advance": ["Shield Advance", "He runs at the enemy behind his shield.", A.SELF, [[S, 0.24], [ST, 0.6, "swift", 2.0]], {"needs": "far", "cooldown": 6.0}, "shield", "guard"],
	"shield_wall": ["Shield Wall", "Friends beside and behind him are safe from most arrows for a while. Enemies next to him must fight him.", A.GROUND, [[Z, 1.0, "wall", 4.0]], {"reach": 0, "foes": [[ST, 0.0, "taunt", 2.0]], "near": 1}, "shield", "guard taunt"],
	"riposte": ["Riposte", "Every few seconds he turns a hit away and hits back.", A.PARRY, [[D, 1.5]], {"cooldown": 4.0}, "slash", "duel"],
	"mark_the_weak": ["Mark the Weak", "She marks an enemy. All friends go for it, and it takes more damage.", A.TARGET, [[D, 0.6], [ST, 0.18, "mark", 5.0]], {"reach": 5, "self": [[ST, 0.4, "swift", 3.0]]}, "mark", "mark"],
	"crippling_stone": ["Crippling Stone", "A stone on the arm. The enemy hits slower.", A.TARGET, [[D, 1.4], [ST, 0.35, "slow", 3.0]], {"reach": 5}, "stone", "weaken"],
	"cleaving_blow": ["Cleaving Blow", "A big swing. It also hits the enemies beside the first one.", A.TARGET, [[D, 1.7]], {"splash": 0.6}, "heavy", "crowd blow"],
	"long_reach": ["Long Reach", "He hits from three tiles away. With a friend in front of him he hits harder.", A.ON_HIT, [[D, 0.4, N, 0.0, "covered"]], {}, "thrust", "behind"],
	"desperate_resolve": ["Desperate Resolve", "When he is almost dead, he fights like a madman for a while.", A.WHEN_LOW, [], {"power": 0.45, "self": [[ST, 0.9, "haste", 5.0], [S, 0.15]]}, "cry", "last"],
	"snare": ["Snare", "He puts a trap on the ground. The first enemy who steps on it is caught.", A.GROUND, [[Z, 1.0, "trap", 9.0]], {"reach": 4, "radius": 0, "cooldown": 5.0}, "web", "hold ground"],
	"piercing_bolt": ["Piercing Bolt", "A slow, heavy bolt. Armor does not help much against it.", A.TARGET, [[D, 2.4], [PI, 0.7]], {"reach": 5, "cast": 0.6}, "bolt_shot", "armor shots"],
	"opportunistic_strike": ["Opportunistic Strike", "He hits harder when a friend already fights the same enemy.", A.ON_HIT, [[D, 0.35, N, 0.0, "shared"]], {}, "slash", "gang"],
	"headlong_rush": ["Headlong Rush", "Runs into an enemy and throws it aside.", A.CHARGE, [[D, 1.7], [PU, 1.0], [ST, 0.0, "stun", 0.5]], {"reach": 9, "cooldown": 6.0}, "dust", "charge push"],
	"marching_rhythm": ["Marching Rhythm", "He beats the drum. Friends near walk and hit faster.", A.FRIENDS, [[ST, 0.16, "haste", 4.0], [ST, 0.35, "swift", 4.0]], {"radius": 2}, "drum", "cheer"],
	"raise_the_alarm": ["Raise the Alarm", "He sees who jumps or rides at his friends. The enemy is stunned for a moment, and friends near lift their shields.", A.WATCH, [[ST, 0.0, "stun", 0.7], [ST, 0.35, "slow", 2.5]], {"radius": 3, "cooldown": 4.0, "friends_get": [[S, 0.12]]}, "drum", "watch stop"],
	"emergency_treatment": ["Emergency Treatment", "Quick help for a friend who is badly hurt.", A.FRIEND, [[H, 6.0]], {"reach": 4, "friends_are": "wounded", "cooldown": 3.0}, "heal", "heal"],

	"royal_protection": ["Royal Protection", "Every few seconds he takes a hit that was meant for a weak friend near him.", A.INTERCEPT, [], {"radius": 3, "cooldown": 2.5, "self": [[ST, 3.0, "guard", 2.0]]}, "shield", "guard"],
	"hunters_mark": ["Hunter's Mark", "He marks an enemy and shoots it. It hurts much more if the enemy stands alone.", A.TARGET, [[D, 1.3], [D, 1.2, N, 0.0, "alone"], [ST, 0.1, "mark", 4.0]], {"reach": 5}, "mark", "mark shots"],
	"sweeping_judgment": ["Sweeping Judgment", "His long sword hits all enemies around him.", A.AROUND, [[D, 1.75]], {}, "sweep", "crowd"],
	"battle_prayer": ["Battle Prayer", "All friends near him get health back for some seconds.", A.FRIENDS, [[ST, 0.95, "mending", 4.0]], {"radius": 2, "cooldown": 4.0}, "holy", "heal"],
	"pack_pursuit": ["Pack Pursuit", "He hits harder when another beast hunts the same enemy. His bites bleed.", A.ON_HIT, [[D, 0.3, N, 0.0, "pack"], [ST, 0.1, "bleed", 2.5]], {}, "claw", "gang"],
	"harassing_arrows": ["Harassing Arrows", "Every arrow makes the enemy walk slower.", A.ON_HIT, [[ST, 0.3, "lame", 1.8], [D, 0.25, N, 0.0, "far"]], {}, "arrow", "weaken shots"],
	"dirty_counter": ["Dirty Counter", "Whoever walks past him gets a stab in the leg.", A.PASSING, [[D, 1.3], [ST, 0.4, "lame", 2.0]], {"cooldown": 1.5}, "thrust", "stop"],
	"impaling_thrust": ["Impaling Thrust", "Hits all enemies who stand in one line.", A.LINE, [[D, 1.9]], {"reach": 3}, "thrust", "crowd"],
	"flanking_charge": ["Flanking Charge", "Rides round the front and hits the weak ones behind it. Harder if they do not look.", A.CHARGE, [[D, 1.8], [D, 0.7, N, 0.0, "behind"]], {"reach": 9, "cooldown": 5.0}, "dust", "charge"],
	"relentless_contract": ["Relentless Contract", "Each enemy he kills makes him stronger for a while.", A.ON_KILL, [], {"cooldown": 1.0, "self": [[ST, 0.35, "might", 6.0], [ST, 0.25, "haste", 6.0], [H, 2.0]]}, "cry", "duel"],
	"cheap_shot": ["Cheap Shot", "Jumps to a weak enemy at the back and throws dirt in its eyes. Half of its hits miss.", A.LEAP, [[D, 1.5], [ST, 0.5, "blind", 3.0]], {"reach": 9, "cooldown": 6.0}, "smoke", "leap weaken"],
	"webbed_ground": ["Webbed Ground", "Webs on the ground. Enemies who step on them stick for a moment.", A.AREA, [[D, 0.5], [Z, 1.0, "web", 5.0]], {"reach": 3}, "web", "hold ground"],
	"grasping_roots": ["Grasping Roots", "Roots hold the nearest enemy.", A.TARGET, [[D, 0.7], [ST, 0.0, "root", 2.4]], {"reach": 4}, "roots", "hold"],
	"hook_and_break": ["Hook and Break", "He pulls an enemy out of its line and breaks its armor.", A.TARGET, [[D, 1.4], [PL, 1.0], [ST, 3.5, "broken", 4.0]], {"reach": 3}, "heavy", "armor push"],
	"pursuit": ["Pursuit", "Jumps at an enemy who is hurt and hangs on to its leg.", A.LEAP, [[D, 1.4], [D, 0.7, N, 0.0, "wounded"], [ST, 0.35, "slow", 2.5]], {"reach": 6, "cooldown": 5.0}, "claw", "leap execute"],
	"rally_the_brave": ["Rally the Brave", "Common figurines near him hit harder and faster.", A.FRIENDS, [[ST, 0.28, "might", 5.0], [ST, 0.18, "haste", 5.0]], {"radius": 2, "friends_are": "common"}, "cry", "cheer"],
	"hunting_falcon": ["Hunting Falcon", "His falcon flies over all of them, marks a weak enemy at the back and goes for its eyes.", A.TARGET, [[D, 1.0], [ST, 0.2, "mark", 5.0], [ST, 0.4, "blind", 2.0]], {"reach": 9}, "mark", "mark weaken"],
	"rallying_banner": ["Rallying Banner", "He puts his banner in the ground. Friends beside it hit harder and have better armor.", A.GROUND, [[Z, 1.0, "banner", 6.0]], {"reach": 0, "cooldown": 6.0}, "banner", "cheer ground"],
	"last_rest": ["Last Rest", "A hard hit. The enemy can not get up again when it falls. Undead take much more.", A.TARGET, [[D, 1.6], [D, 1.7, N, 0.0, "undead"], [ST, 0.0, "laid", 14.0]], {}, "skull", "laid blow"],

	"falling_rain": ["Falling Rain", "Arrows fall on a tile and all around it.", A.AREA, [[D, 1.5]], {"reach": 6, "cast": 0.4}, "rain", "crowd shots"],
	"false_retreat": ["False Retreat", "He runs away and leaves a doll of straw. The enemies fight the doll.", A.RETREAT, [[ST, 0.0, "taunt", 2.5]], {"reach": 3, "summons": "called_doll", "cooldown": 6.0}, "smoke", "decoy"],
	"brutal_momentum": ["Brutal Momentum", "Each hit he gives or takes makes him angrier. He hits harder and harder.", A.MOMENTUM, [], {"self": [[ST, 0.09, "fury", 4.0]]}, "cry", "duel"],
	"sacred_ward": ["Sacred Ward", "A friend who is badly hurt takes much less damage for a while.", A.FRIEND, [[ST, 0.6, "ward", 3.5], [H, 2.0]], {"reach": 4, "friends_are": "wounded", "cooldown": 4.0}, "holy", "guard heal"],
	"kings_charge": ["King's Charge", "A charge in full armor. It hits everybody near the end of it and throws them back.", A.CHARGE, [[D, 2.1], [PU, 1.0], [ST, 0.0, "stun", 0.9]], {"reach": 9, "cooldown": 5.0, "splash": 0.5}, "dust", "charge push crowd"],
	"deathless_oath": ["Deathless Oath", "The hit that should kill him does not. He fights on for some seconds. Then he falls.", A.DEATHLESS, [], {"self": [[ST, 0.0, "undying", 3.5], [ST, 0.5, "might", 3.5]]}, "soul", "last"],
	"contagion": ["Contagion", "Its bite makes an enemy sick. The sickness goes on to whoever stands beside it.", A.ON_HIT, [[ST, 0.26, "plague", 4.0]], {}, "venom", "venom crowd"],
	"alpha_hunt": ["Alpha Hunt", "It howls and marks an enemy. All beasts near run at it, faster and wilder.", A.TARGET, [[D, 1.0], [ST, 0.15, "mark", 5.0]], {"reach": 4, "friends_get": [[ST, 0.28, "haste", 4.0], [ST, 0.4, "swift", 4.0]], "friends_are": "beast", "near": 4}, "claw", "mark cheer"],
	"hold_the_line": ["Hold the Line", "Fighters near him close their shields. Better armor, and a shield for each.", A.FRIENDS, [[ST, 3.0, "guard", 4.0], [S, 0.1]], {"radius": 2, "friends_are": "front"}, "shield", "guard cheer"],
	"natures_shelter": ["Nature's Shelter", "Leaves close around him. Friends beside him take less damage.", A.GROUND, [[Z, 1.0, "shelter", 4.5]], {"reach": 0, "foes": [[ST, 0.0, "taunt", 2.0]], "near": 1}, "leaves", "guard ground"],
	"challenge": ["Challenge", "One on one! The enemy must fight her and nobody else. She has better armor meanwhile.", A.TARGET, [[D, 1.8], [ST, 0.0, "taunt", 3.0]], {"self": [[ST, 4.0, "guard", 3.0]]}, "slash", "duel taunt"],
	"restorative_draught": ["Restorative Draught", "Heals a friend and takes away poison, fire, roots and all that is bad.", A.FRIEND, [[CL, 1.0], [H, 5.0]], {"reach": 4, "cooldown": 2.5}, "heal", "heal clean"],
	"splintering_arrow": ["Splintering Arrow", "His arrow breaks. The pieces hit the enemies beside the first one.", A.TARGET, [[D, 1.6]], {"reach": 5, "splash": 0.6}, "bone", "crowd shots"],
	"burning_sigil": ["Burning Sigil", "Draws a sign of fire under a group. The ground burns for some seconds.", A.AREA, [[D, 0.5], [Z, 1.0, "fire", 4.0]], {"reach": 4}, "fire", "crowd fire ground"],
	"brittle_curse": ["Brittle Curse", "Makes an enemy cold and brittle. Swords and arrows hurt it much more.", A.TARGET, [[D, 0.8], [ST, 0.2, "brittle", 4.5], [ST, 0.2, "brittle", 4.5, "chilled"], [ST, 0.15, "chill", 4.0]], {"reach": 5}, "frost", "ice weaken"],
	"purging_strike": ["Purging Strike", "A bolt with silver on it. The enemy loses its shield and all good magic.", A.TARGET, [[D, 0.9, N, 0.0, "guarded"], [PG, 1.0], [D, 1.5]], {"reach": 5}, "holy", "purge shots"],
	"guardian_pursuit": ["Guardian Pursuit", "Jumps at whoever attacks your archers and healers. The enemy must fight it.", A.LEAP, [[D, 1.3], [ST, 0.0, "taunt", 3.0]], {"reach": 7, "cooldown": 5.0}, "claw", "watch taunt guard"],

	"vanishing_strike": ["Vanishing Strike", "She is gone, and then she is behind a weak enemy at the back.", A.LEAP, [[D, 2.3], [D, 0.8, N, 0.0, "alone"]], {"reach": 9, "cooldown": 5.0, "self": [[ST, 0.0, "hidden", 1.0]]}, "shadow", "leap blow"],
	"frozen_bastion": ["Frozen Bastion", "The ground around him freezes. Enemies there get colder until they can not move.", A.GROUND, [[Z, 1.0, "frost", 5.0]], {"reach": 0, "self": [[ST, 2.0, "guard", 4.0]]}, "frost", "ice ground hold"],
	"unruly_horde": ["Unruly Horde", "Goblins near him go wild and run at the enemy.", A.FRIENDS, [[ST, 0.45, "haste", 5.0], [ST, 0.4, "swift", 5.0], [ST, 0.18, "might", 5.0]], {"radius": 3, "friends_are": "goblinkin"}, "cry", "cheer"],
	"earthshatter": ["Earthshatter", "Hits the ground so hard that all enemies around it are thrown back.", A.AROUND, [[D, 1.5], [PU, 1.0], [ST, 0.0, "stun", 0.9]], {"cooldown": 5.0, "cast": 0.5}, "crack", "crowd push hold"],
	"soul_passage": ["Soul Passage", "Goes right through the enemies. Who was in the way is weak after.", A.PASSAGE, [[D, 1.7], [L, 0.4], [ST, 0.3, "weak", 4.0]], {"reach": 4, "count": 4}, "soul", "leap weaken crowd"],
	"brood_trap": ["Brood Trap", "A big web, and a small spider that waits in it. Two at most.", A.AREA, [[D, 0.5], [Z, 1.0, "web", 6.0]], {"reach": 3, "summons": "called_spider", "count": 1, "calls": 2, "cooldown": 6.0}, "web", "hold call ground"],
	"blood_offering": ["Blood Offering", "He cuts himself and hits with all he has. The wound he makes heals him.", A.TARGET, [[D, 3.0], [L, 0.45]], {"self": [[X, 0.1]]}, "blood", "blow"],
	"dread_challenge": ["Dread Challenge", "Enemies near him are afraid. Their hits are weaker, and they must fight him.", A.AROUND, [[D, 0.9], [ST, 0.35, "weak", 4.5], [ST, 0.0, "taunt", 2.0]], {"radius": 1, "self": [[S, 0.18]]}, "skull", "weaken taunt"],
	"storm_chain": ["Storm Chain", "Lightning jumps from one enemy to the next, five at most.", A.CHAIN, [[D, 1.4], [ST, 0.0, "stun", 0.35]], {"reach": 4, "count": 5}, "bolt", "crowd"],
	"relentless_hunt": ["Relentless Hunt", "She takes the strongest enemy and does not let go. Three arrows, one after the other.", A.TARGET, [[D, 0.85], [ST, 0.15, "mark", 4.0]], {"reach": 6, "count": 3}, "mark", "mark shots"],
	"wasting_curse": ["Wasting Curse", "A curse on an enemy and those beside it. They are weak, and it eats at them.", A.AREA, [[D, 0.5], [ST, 0.25, "weak", 5.0], [ST, 0.24, "poison", 5.0]], {"reach": 4}, "venom", "venom weaken crowd"],
	"break_the_formation": ["Break the Formation", "One terrible hit on the ground. Whoever stands close together flies apart.", A.AREA, [[D, 1.6], [PU, 2.0], [ST, 0.0, "stun", 0.5]], {"reach": 2, "cast": 0.5, "cooldown": 5.0}, "crack", "push crowd"],
	"gravebound_sentinels": ["Gravebound Sentinels", "Two dead guards get up beside your archers and healers when they are in danger.", A.CALL, [], {"reach": 9, "summons": "called_bones", "count": 2, "cooldown": 6.0}, "soul", "call guard"],
	"silent_sanctuary": ["Silent Sanctuary", "Ash falls, and it is quiet. Enemies in it can not use their abilities.", A.AREA, [[D, 0.7], [Z, 1.0, "hush", 3.0]], {"reach": 4}, "ash", "hush ground"],

	"unbreakable_fortress": ["Unbreakable Fortress", "He puts his shield down. Friends beside him take only half the damage. Enemies near must fight him.", A.GROUND, [[Z, 1.0, "fortress", 4.0]], {"reach": 0, "foes": [[ST, 0.0, "taunt", 3.0]], "near": 2, "cooldown": 7.0}, "fortress", "guard taunt ground"],
	"last_command": ["Last Command", "Once, when half of his army has fallen, he calls the others together. They all fight like heroes.", A.LAST_STAND, [], {"power": 0.62, "self": [[S, 0.25], [ST, 0.35, "might", 7.0]], "friends_get": [[S, 0.2], [ST, 0.35, "might", 7.0], [ST, 0.2, "haste", 7.0]], "near": 9}, "cry", "cheer last"],
	"winters_grasp": ["Winter's Grasp", "Frost comes out of the ground and spreads. Enemies in it freeze.", A.AREA, [[D, 0.6], [ST, 0.15, "chill", 2.0], [Z, 1.0, "winter", 4.0]], {"reach": 4}, "frost", "ice hold ground"],
	"scorched_advance": ["Scorched Advance", "He runs through the enemies. Where he was, the ground burns.", A.PASSAGE, [[D, 1.6], [ST, 0.25, "burn", 3.0], [Z, 1.0, "fire", 3.0]], {"reach": 3, "count": 4}, "fire", "fire crowd ground"],
	"march_of_terror": ["March of Terror", "He rides through them all. They lose heart: weak hits, and less energy.", A.PASSAGE, [[D, 1.7], [ST, 0.25, "weak", 4.0], [DR, 0.5]], {"reach": 5, "count": 5}, "skull", "weaken crowd hush"],
	"ancient_grove": ["Ancient Grove", "A small wood grows around him. Friends in it get health back, enemies in it are slow.", A.GROUND, [[Z, 1.0, "grove", 6.0]], {"reach": 0, "radius": 2, "foes": [[ST, 0.0, "root", 1.2]], "near": 1}, "leaves", "heal ground hold"],
	"raise_the_fallen": ["Raise the Fallen", "Two of your fallen get up again. They are weaker than before.", A.RAISE, [], {"power": 0.45, "count": 2, "cooldown": 7.0}, "soul", "raise"],
	"moonlit_frenzy": ["Moonlit Frenzy", "He goes wild and hunts the ones who are hurt. Every hit heals him.", A.SELF, [[ST, 0.6, "haste", 5.0], [ST, 0.3, "thirst", 5.0], [ST, 0.5, "swift", 5.0]], {}, "claw", "duel execute"],
	"final_judgment": ["Final Judgment", "He waits until an enemy is weak. Then he hits once.", A.TARGET, [[D, 3.0], [K, 2.5], [PI, 0.5]], {"needs": "wounded", "cast": 0.5}, "heavy", "execute blow"],
	"shattered_allegiance": ["Shattered Allegiance", "He goes for a leader. Nobody listens to a leader who was hit. Shields and good magic break.", A.TARGET, [[D, 1.1, N, 0.0, "guarded"], [PG, 1.0], [D, 1.8], [ST, 0.0, "silence", 2.0], [ST, 0.0, "dishonor", 6.0]], {}, "blood", "purge hush blow"],

	"wrath_of_the_forest": ["Wrath of the Forest", "Huge roots break out of the ground in three places. They hold enemies, and leaves cover all friends.", A.AREA, [[D, 0.7], [Z, 1.0, "thorns", 4.0]], {"reach": 7, "count": 3, "friends_get": [[H, 1.6], [S, 0.05]], "near": 9, "cooldown": 7.0, "cast": 0.5}, "roots", "hold heal ground"],
	"kingdom_of_ash": ["Kingdom of Ash", "The light goes out around him. Undead friends are strong there, enemies are weak and heal badly.", A.GROUND, [[Z, 1.0, "ash", 6.0]], {"reach": 0, "radius": 2, "foes": [[D, 0.0], [ST, 0.0, "root", 0.8]], "near": 2, "self": [[ST, 0.3, "might", 5.0]], "cooldown": 7.0, "cast": 0.5}, "ash", "ground cheer weaken"],
	"devouring_rupture": ["Devouring Rupture", "The ground opens. It pulls all enemies near to the middle and bites.", A.AREA, [[PL, 1.0], [D, 2.0]], {"reach": 3, "radius": 2, "cast": 0.6, "cooldown": 6.0}, "rupture", "crowd push"],
	"dragonbound_guardian": ["Dragonbound Guardian", "The ghost of a dragon flies over the board and burns a wide line.", A.LINE, [[D, 1.7], [ST, 0.35, "burn", 4.0]], {"reach": 7, "radius": 2, "cast": 0.6, "cooldown": 6.0}, "dragon", "fire crowd"],
	"the_endless_night": ["The Endless Night", "Night falls on the board. Undead, Forsaken and Ancient friends hit harder. Many hits of the enemies miss. A Shade comes.", A.CALL, [], {"summons": "called_shade", "count": 1, "calls": 3, "friends_get": [[ST, 0.25, "might", 5.0], [ST, 0.15, "thirst", 5.0]], "friends_are": "dark", "near": 9, "foes": [[ST, 0.35, "blind", 3.0]], "cooldown": 8.0, "cast": 0.5}, "night", "cheer weaken call"],

	"defensive_watch": ["Defensive Watch", "When an enemy comes near, he shouts. Friends beside him lift their shields.", A.ENTER, [[ST, 0.25, "slow", 1.5]], {"radius": 2, "near": 1, "cooldown": 5.0, "friends_get": [[S, 0.1], [ST, 2.0, "guard", 2.5]]}, "shield", "watch guard"],
	"splintering_axe": ["Splintering Axe", "A heavy hit that splits armor. It also cuts down walls and traps beside the enemy.", A.TARGET, [[D, 1.75], [ST, 2.5, "broken", 4.0], [BR, 1.0]], {}, "chips", "armor blow"],
	"shepherds_call": ["Shepherd's Call", "A friend is in danger! Two others run to help. Beasts hear him best.", A.HERD, [[ST, 0.6, "swift", 3.0], [ST, 0.25, "haste", 3.0], [S, 0.1]], {"reach": 5, "count": 2, "cooldown": 4.0}, "whistle", "cheer watch"],
	"lingering_remains": ["Lingering Remains", "When he falls, his bones stay in the way. No enemy can walk there.", A.ON_DEATH, [[D, 0.9], [Z, 1.0, "bones", 5.0]], {"radius": 1}, "bone", "barrier last"],
	"mud_trail": ["Mud Trail", "It leaves mud behind it. Enemies get stuck in it.", A.TRAIL, [[Z, 1.0, "mud", 4.0]], {"radius": 0, "cooldown": 0.6}, "mud", "hold ground"],
	"tangled_net": ["Tangled Net", "A net over the enemy. Riders, beasts and assassins are caught much longer.", A.TARGET, [[D, 0.6], [ST, 0.0, "root", 2.6, "mobile"], [ST, 0.35, "slow", 2.6, "mobile"], [ST, 0.0, "root", 1.1]], {"reach": 4}, "net", "hold stop"],
	"guiding_flame": ["Guiding Flame", "His light helps friends near him. Nobody can blind, scare or lure them. Called enemies near it are weak.", A.FRIENDS, [[ST, 0.0, "clear", 5.0], [ST, 0.14, "might", 4.0]], {"radius": 2, "foes": [[ST, 0.35, "weak", 4.0, "called"]], "near": 3}, "candle", "steady cheer unsummon"],
	"bitter_resolve": ["Bitter Resolve", "When a friend near him falls, he fights like two men for a while.", A.FRIEND_FALLS, [], {"radius": 2, "count": 1, "cooldown": 1.0, "self": [[ST, 0.4, "might", 6.0], [ST, 0.3, "haste", 6.0], [S, 0.18]]}, "cry", "last duel"],

	"shield_reversal": ["Shield Reversal", "A very hard hit does only half to her. Then she hits back with the shield.", A.ABSORB, [[D, 1.5], [ST, 0.0, "stun", 0.6]], {"cooldown": 4.0}, "shield", "guard stop"],
	"trail_of_blood": ["Trail of Blood", "He finds an enemy who is hurt and shoots at it again and again, till it falls or gets away.", A.TARGET, [[D, 1.0], [ST, 0.42, "trail", 7.0]], {"reach": 5, "needs": "hurt_a_bit", "cooldown": 6.0}, "tracks", "shots execute"],
	"spore_garden": ["Spore Garden", "She plants mushrooms beside a friend who is hurt. They heal all friends near them.", A.GROUND, [[Z, 1.0, "spores", 6.0]], {"reach": 4, "where": "hurt", "cooldown": 4.0}, "spores", "heal ground"],
	"caustic_flask": ["Caustic Flask", "Acid on the ground. It eats armor. Careful with fire!", A.AREA, [[D, 0.6], [Z, 1.0, "acid", 4.5]], {"reach": 4}, "acid", "armor ground venom"],
	"grave_formation": ["Grave Formation", "Old pikes come out of the ground before him. No enemy can walk through them.", A.WALLS, [[Z, 1.0, "pikes", 4.5]], {"reach": 3, "count": 3, "pattern": "pikes", "cooldown": 6.0}, "pikes", "barrier stop"],
	"smoldering_palm": ["Smoldering Palm", "His hand leaves a burning mark. More fire makes it burst.", A.TARGET, [[D, 1.3], [ST, 1.5, "ember", 6.0]], {}, "palm", "fire blow"],
	"burden_of_pain": ["Burden of Pain", "He takes a part of the pain of a friend. It hurts him less.", A.FRIEND, [[ST, 0.45, "burden", 4.5], [H, 3.2]], {"reach": 4, "friends_are": "wounded", "cooldown": 4.0, "self": [[ST, 0.9, "mending", 4.0]]}, "burden", "heal guard"],
	"lesser_rune": ["Lesser Rune", "A sign on the ground under your most important friend. Magic does half there.", A.GROUND, [[Z, 1.0, "rune", 5.0]], {"reach": 4, "where": "best", "cooldown": 4.0}, "rune", "antimagic guard"],

	"banner_of_defiance": ["Banner of Defiance", "Friends near his banner can hardly be held, and nobody throws them back.", A.GROUND, [[Z, 1.0, "defiance", 6.0]], {"reach": 0, "radius": 2, "cooldown": 6.0, "friends_get": [[CL, 1.0]], "near": 2}, "standard", "steady cheer"],
	"sacred_sanctuary": ["Sacred Sanctuary", "A piece of holy ground. It walks slowly to friends who are hurt, and heals them.", A.GROUND, [[Z, 1.0, "sanctuary", 7.0]], {"reach": 5, "where": "hurt", "cooldown": 5.0}, "holy", "heal ground"],
	"buried_charge": ["Buried Charge", "He hides a pot of fire in the ground. It throws everybody near it apart.", A.GROUND, [[Z, 1.0, "charge", 10.0]], {"reach": 4, "radius": 0, "cooldown": 4.0}, "dig", "push crowd"],
	"scent_of_death": ["Scent of Death", "It hunts who is hurt. Whom it has bitten can not get up again.", A.ON_HIT, [[D, 0.55, N, 0.0, "wounded"], [ST, 0.0, "laid", 8.0], [ST, 0.3, "sick", 2.5]], {}, "claw", "laid execute"],
	"thunderbolt_arrow": ["Thunderbolt Arrow", "Lightning in an arrow. Everybody near the place loses energy.", A.AREA, [[D, 1.25], [DR, 0.45], [ST, 0.0, "stun", 0.3]], {"reach": 6}, "bolt", "hush shots crowd"],
	"crimson_pursuit": ["Crimson Pursuit", "He smells blood. Whenever that enemy walks away, he gets faster.", A.TARGET, [[D, 1.9], [ST, 0.16, "bleed", 4.0], [ST, 0.0, "prey", 7.0]], {"reach": 2, "self": [[ST, 0.5, "swift", 2.0], [ST, 0.2, "thirst", 5.0]]}, "blood", "execute duel"],
	"awakened_relic": ["Awakened Relic", "An old stone wakes up. It catches magic that was meant for friends near him.", A.FRIENDS, [[RU, 0.3], [S, 0.05]], {"radius": 2, "foes": [[ST, 0.0, "taunt", 1.5]], "near": 1}, "relic", "antimagic guard taunt"],
	"crushing_charge": ["Crushing Charge", "A short run, and then the bear is among them. They fly apart.", A.CHARGE, [[D, 1.7], [PU, 2.0], [ST, 0.3, "slow", 2.5]], {"reach": 4, "cooldown": 5.0, "splash": 0.5}, "dust", "charge push crowd"],

	"funeral_rite": ["Funeral Rite", "He makes guards out of the fallen near him, his own and theirs. They stay for a while.", A.BONES, [], {"reach": 4, "count": 2, "calls": 3, "summons": "called_guard", "lasts": 12.0, "cooldown": 6.0}, "soul", "call bones"],
	"living_labyrinth": ["Living Labyrinth", "Hedges of thorns grow between the armies. The enemies must walk around them.", A.WALLS, [[Z, 1.0, "hedge", 4.5]], {"reach": 7, "count": 5, "pattern": "thorns", "cooldown": 7.0}, "hedge", "barrier ground hold"],
	"distorted_reflection": ["Distorted Reflection", "A friend is in danger. Suddenly there are two of him, and the enemies hit the wrong one.", A.MIRROR, [], {"reach": 5, "power": 0.4, "lasts": 4.0, "calls": 2, "cooldown": 5.0}, "mirror", "decoy guard"],
	"makeshift_ballista": ["Makeshift Ballista", "He builds a big crossbow out of old wood. It shoots till it falls apart.", A.CALL, [], {"reach": 1, "summons": "called_ballista", "count": 1, "calls": 1, "lasts": 11.0, "cooldown": 8.0, "cast": 0.6}, "build", "call shots"],
	"stormbound_charge": ["Stormbound Charge", "He rides at an enemy, and lightning jumps at everybody beside his way.", A.CHARGE, [[D, 2.2], [ST, 0.0, "stun", 0.6]], {"reach": 9, "cooldown": 5.0, "way": [[D, 0.9], [ST, 0.3, "slow", 1.5]]}, "bolt", "charge crowd"],
	"seal_of_the_forgotten": ["Seal of the Forgotten", "A great sign on the ground. Enemy magic is weak in it, and called helpers fall apart.", A.GROUND, [[Z, 1.0, "seal", 6.0]], {"reach": 0, "radius": 2, "foes": [[ST, 0.0, "taunt", 2.0]], "near": 1, "cooldown": 7.0}, "seal", "antimagic unsummon taunt"],

	"final_formation": ["Final Formation", "Once, when half of his army has fallen: all come to him and stand together. They all go for one enemy.", A.LAST_STAND, [[ST, 0.25, "mark", 6.0]], {"power": 0.55, "radius": 2, "self": [[S, 0.3], [Z, 1.0, "formation", 7.0]], "friends_get": [[ST, 0.0, "rally", 1.6], [ST, 0.6, "swift", 1.6], [S, 0.22], [CL, 1.0]], "near": 9}, "horn", "last guard cheer"],
	"gathering_remains": ["Gathering Remains", "He puts the bones of the fallen on himself. Each time his armor gets thicker, four times at most.", A.BONES, [[ST, 0.12, "bones", 10.0], [H, 3.0], [S, 0.14]], {"reach": 3, "count": 2, "most_uses": 4, "cooldown": 4.0}, "gather", "bones guard duel"],
	"lament_of_the_fallen": ["Lament of the Fallen", "After every second friend who falls, she cries for them. Enemies near lose their strength.", A.FRIEND_FALLS, [[D, 1.6], [ST, 0.35, "weak", 4.5], [ST, 0.3, "slow", 3.0]], {"radius": 9, "count": 2, "near": 3, "most_uses": 4, "cooldown": 2.0, "friends_get": [[H, 1.2]]}, "wail", "weaken crowd last"],
	"thornbound_barrage": ["Thornbound Barrage", "Three arrows on three places. Thorns grow where they land.", A.AREA, [[D, 1.5], [Z, 1.0, "briar", 4.0]], {"reach": 6, "count": 3, "radius": 0}, "briar", "shots hold ground"],

	"awakening_of_stone": ["Awakening of Stone", "Old pillars come out of the ground. They protect friends and stop enemies. Then they fall on them.", A.WALLS, [[Z, 1.0, "pillar", 5.0]], {"reach": 5, "count": 4, "pattern": "pillars", "cooldown": 8.0, "cast": 0.5, "foes": [[ST, 0.0, "taunt", 2.0]], "near": 1}, "stones", "barrier guard crowd"],
	"wrath_beneath_the_earth": ["Wrath Beneath the Earth", "It goes under the ground. The ground shakes where it will come up. Then it breaks out and throws everybody apart.", A.BURROW, [[D, 2.8], [PU, 1.0], [ST, 0.0, "stun", 0.6], [Z, 1.0, "wyrmroots", 3.5]], {"reach": 6, "radius": 1, "power": 1.5, "cooldown": 7.0, "cast": 0.4}, "wyrm", "crowd push hold"],
}
# name, rarity, class, faction(s), health x, damage x, damage kind, ability, energy [max, start, per attack], {the rest}, words, lore
const UNITS := {
	"militia": ["Militia", 0, R.WARRIOR, "kingdom", 1.0, 0.95, "pierce", "stand_together", [], {}, "A man from the village with a spear and two days of training.", "When the bell rings, he puts down his bread and picks up his spear. He would like his bread back after."],
	"foot_soldier": ["Foot Soldier", 0, R.WARRIOR, "kingdom", 1.05, 1.0, "slash", "driving_strike", [50, 10, 12], {}, "Paid once a month. Sometimes.", "He has walked across the whole kingdom twice, and he can tell you about every stone in his shoe."],
	"spearman": ["Spearman", 0, R.SPEARMAN, "kingdom", 1.0, 1.0, "pierce", "brace", [], {"strong": [R.CAVALRY]}, "Keeps horses away.", "A horse is big, he says, but it is not stupid. It knows what a spear is."],
	"foot_archer": ["Foot Archer", 0, R.ARCHER, "kingdom", 1.0, 1.0, "pierce", "quick_volley", [55, 10, 12], {}, "A plain bow and a good eye.", "He learned to shoot by stealing apples. The farmer still does not know."],
	"recruit_knight": ["Recruit Knight", 0, R.WARRIOR, "kingdom", 1.15, 0.85, "slash", "shield_advance", [55, 25, 10], {"armor": 1.0}, "The helmet is too big. The heart is not too small.", "He got his father's armor and his mother's sandwich. He is ready for war."],
	"shield_bearer": ["Shield Bearer", 0, R.GUARDIAN, "kingdom", 1.0, 1.0, "blunt", "shield_wall", [55, 40, 8], {}, "He stands in front and does not move.", "In winter he uses the shield as a door. In summer he uses the door as a shield."],
	"swordsman": ["Swordsman", 0, R.WARRIOR, "kingdom", 0.92, 1.1, "slash", "riposte", [], {}, "A sword, no shield, no fear.", "He says a shield is only a slow way to lose. His mother says he should buy a shield."],
	"scout": ["Scout", 0, R.ASSASSIN, "wildfolk", 1.0, 0.95, "slash", "mark_the_weak", [50, 40, 8], {}, "Small, fast and already behind you.", "She knows every path in the forest, and three ways out of every fight."],
	"slinger": ["Slinger", 0, R.ARCHER, "wildfolk", 0.95, 0.9, "blunt", "crippling_stone", [55, 15, 12], {"range": 4}, "A boy with a sling and many stones.", "There are always more stones. That is the beauty of it."],
	"axeman": ["Axeman", 0, R.WARRIOR, "wildfolk", 1.0, 1.05, "slash", "cleaving_blow", [50, 10, 10], {"strong": [R.GUARDIAN]}, "His axe opens trees and helmets.", "He asks every tree for its pardon before he cuts it. Soldiers get no such kindness."],
	"pikeman": ["Pikeman", 0, R.SPEARMAN, "kingdom", 0.95, 0.95, "pierce", "long_reach", [], {"strong": [R.MONSTER], "move": 1.2, "range": 3}, "The longest stick wins.", "It takes three men to carry five pikes, and one good pike to stop three riders."],
	"peasant_levy": ["Peasant Levy", 0, R.WARRIOR, "kingdom", 1.1, 1.05, "pierce", "desperate_resolve", [], {}, "A farmer with a fork. He brought his friends.", "The lord asked for ten men. Ten men came. Nobody asked them if they could fight."],
	"trapper": ["Trapper", 0, R.CONTROLLER, "wildfolk", 1.05, 0.95, "pierce", "snare", [55, 25, 12], {"range": 3}, "He has a net for everything.", "He once caught a bear, a bishop and a boat with the same net. He let the bear go."],
	"crossbow_recruit": ["Crossbow Recruit", 0, R.ARCHER, "kingdom", 1.1, 1.35, "pierce", "piercing_bolt", [50, 10, 16], {"speed": 0.55, "strong": [R.GUARDIAN]}, "One bolt at a time. Please wait.", "It takes a year to learn the bow and one morning to learn the crossbow. He has had his morning."],
	"goblin_grunt": ["Goblin Grunt", 0, R.WARRIOR, "goblinkin", 0.85, 1.05, "blunt", "opportunistic_strike", [], {"move": 1.8}, "Loud, green and not alone.", "He does not know what the war is about. He heard there would be soup."],
	"drummer": ["Drummer", 0, R.SUPPORT, "goblinkin", 1.05, 1.0, "blunt", "marching_rhythm", [50, 35, 10], {"range": 1}, "Boom. Boom. Boom.", "He was the worst fighter of his clan, so they gave him a drum. Now the whole clan walks where he wants."],
	"watchman": ["Watchman", 0, R.GUARDIAN, "kingdom", 0.95, 1.05, "blunt", "raise_the_alarm", [], {}, "He has a bell, a lamp and very good ears.", "He calls every hour of the night. The town complains about the noise. The thieves complain more."],
	"field_medic": ["Field Medic", 0, R.HEALER, "forsaken", 1.05, 1.0, "blunt", "emergency_treatment", [40, 25, 10], {}, "This will hurt. The other thing hurts more.", "He learned his work on pigs. He says there is not much difference, only that pigs are braver."],
	"wild_boar": ["Wild Boar", 0, R.MONSTER, "woodland", 1.0, 0.95, "pierce", "headlong_rush", [55, 45, 8], {"weak": ["pierce"]}, "It was here first.", "Hunters tell stories about the boar. The boar has better ones about hunters."],

	"royal_guard": ["Royal Guard", 1, R.GUARDIAN, "kingdom", 1.0, 1.05, "blunt", "royal_protection", [], {}, "He guards the king's door, and now yours.", "He stood before the king's bedroom for nine years. He knows that the king talks to his cat."],
	"huntsman": ["Huntsman", 1, R.ARCHER, "wildfolk", 1.0, 1.0, "pierce", "hunters_mark", [55, 15, 12], {"strong": [R.MONSTER]}, "He follows the blood on the leaves.", "He never shoots twice at the same deer. If he misses, he says, the deer has earned the day."],
	"longswordsman": ["Longswordsman", 1, R.WARRIOR, "kingdom", 1.0, 1.05, "slash", "sweeping_judgment", [55, 10, 12], {}, "He needs a lot of room.", "The sword is as long as he is. Doors are his only real enemy."],
	"battle_cleric": ["Battle Cleric", 1, R.HEALER, "kingdom", 1.15, 1.0, "holy", "battle_prayer", [45, 25, 10], {}, "First he heals you. Then he sends you back.", "He has a holy book and a heavy stick, and he has used both to end an argument."],
	"wolf": ["Wolf", 1, R.MONSTER, "wildfolk", 0.9, 1.0, "slash", "pack_pursuit", [], {"move": 2.5, "speed": 1.1}, "Fast and always hungry.", "It followed the army for a month. One day somebody gave it a bone, and now it is in the army."],
	"goblin_archer": ["Goblin Archer", 1, R.ARCHER, "goblinkin", 0.9, 0.95, "pierce", "harassing_arrows", [], {"speed": 0.95}, "Never ask what is on the arrow.", "He keeps his arrows in the stew pot. This explains the arrows. It also explains the stew."],
	"goblin_spearman": ["Goblin Spearman", 1, R.SPEARMAN, "goblinkin", 0.95, 1.05, "pierce", "dirty_counter", [], {"speed": 0.95, "strong": [R.CAVALRY]}, "He pokes. It is all he does. He does it well.", "His spear was once part of a fence. The farmer is still looking for it."],
	"iron_spearman": ["Iron Spearman", 1, R.SPEARMAN, "kingdom", 1.15, 0.95, "pierce", "impaling_thrust", [50, 15, 12], {"armor": 1.5, "strong": [R.CAVALRY]}, "Iron on the spear, iron on the man.", "He sleeps in his armor. Taking it off takes an hour, and putting it on takes a brother."],
	"light_cavalry": ["Light Cavalry", 1, R.CAVALRY, "wildfolk", 0.95, 0.95, "slash", "flanking_charge", [60, 60, 8], {"strong": [R.ARCHER], "move": 2.6, "goes_for": T.BACKLINE}, "A quick horse and a loud song.", "They arrive before the news does, and leave before the bill."],
	"mercenary": ["Mercenary", 1, R.WARRIOR, "forsaken", 1.0, 1.1, "slash", "relentless_contract", [], {}, "He fights for the side that paid last.", "He has fought in eleven wars and can not remember who won. He remembers who paid."],
	"bandit_rogue": ["Bandit Rogue", 1, R.ASSASSIN, "forsaken", 1.0, 1.0, "slash", "cheap_shot", [50, 45, 8], {"strong": [R.HEALER, R.SUPPORT]}, "Your purse is already gone.", "He says he robs only the rich. Lately he finds that nearly everybody is rich."],
	"woodland_spider": ["Woodland Spider", 1, R.MONSTER, "woodland", 0.9, 0.95, "pierce", "webbed_ground", [45, 20, 10], {"weak": ["fire"]}, "Eight legs, one bad bite.", "It builds its web between two old oaks and waits. It has never been late for dinner."],
	"rootling": ["Rootling", 1, R.CONTROLLER, "woodland", 1.2, 0.85, "blunt", "grasping_roots", [55, 25, 12], {"range": 3, "goes_for": T.NEAREST, "weak": ["fire", "slash"], "strong": [R.CAVALRY]}, "A small, angry piece of the forest.", "Someone cut down the wrong tree. This is what grew from the stump."],
	"halberdier": ["Halberdier", 1, R.SPEARMAN, "kingdom", 1.0, 1.05, "slash", "hook_and_break", [50, 15, 12], {"range": 2, "strong": [R.CAVALRY, R.MONSTER]}, "A spear, an axe and a hook. On one stick.", "He could not choose a weapon, so the smith gave him all of them."],
	"war_hound": ["War Hound", 1, R.ASSASSIN, "kingdom", 0.95, 0.9, "slash", "pursuit", [45, 40, 8], {"goes_for": T.WEAKEST, "strong": [R.ARCHER]}, "Good boy. Very bad day for you.", "He has a collar with spikes and a blanket with flowers. Only one of them goes to war."],
	"falconer": ["Falconer", 1, R.SUPPORT, "wildfolk", 1.0, 1.0, "pierce", "hunting_falcon", [50, 35, 12], {"range": 4, "goes_for": T.BACKLINE}, "His eyes are in the sky.", "The bird is called Lady Anne. She has her own chair at his table, and she eats first."],
	"banner_bearer": ["Banner Bearer", 1, R.SUPPORT, "kingdom", 1.2, 1.0, "pierce", "rallying_banner", [50, 30, 10], {"range": 1}, "Where the flag is, there we stand.", "He has never hurt anybody. He has only never let go of the flag, and that has won three battles."],
	"grave_digger": ["Grave Digger", 1, R.WARRIOR, "undead", 1.05, 1.0, "blunt", "last_rest", [50, 15, 12], {}, "What he puts down stays down.", "He works at night, because then they are awake and he can talk to them. Most of them listen to him."],
	"village_champion": ["Village Champion", 1, R.COMMANDER, "wildfolk", 1.05, 1.0, "blunt", "rally_the_brave", [55, 30, 10], {}, "The strongest man of three villages.", "He won the wrestling at the harvest feast nine years in a row. The tenth year nobody came."],

	"longbowman": ["Longbowman", 2, R.ARCHER, "kingdom", 0.95, 1.0, "pierce", "falling_rain", [55, 15, 12], {"range": 5}, "He hits an apple at a hundred steps.", "His bow is taller than his wife. She says it is the only thing he ever oils."],
	"goblin_trickster": ["Goblin Trickster", 2, R.CONTROLLER, "goblinkin", 0.95, 0.95, "blunt", "false_retreat", [45, 45, 12], {"range": 4}, "Catch him! No, not that one.", "He sells the pots as perfume in towns he does not plan to visit again."],
	"orc_warrior": ["Orc Warrior", 2, R.WARRIOR, "goblinkin", 1.1, 1.05, "slash", "brutal_momentum", [], {}, "Big, angry, and not good at waiting.", "He counts his scars before he sleeps. He has never got to the end."],
	"battle_priest": ["Battle Priest", 2, R.SUPPORT, "kingdom", 1.05, 1.0, "holy", "sacred_ward", [45, 25, 10], {}, "A short prayer, a hard steel.", "His prayers are very short. In battle, he says, God also has little time."],
	"royal_cavalry": ["Royal Cavalry", 2, R.CAVALRY, "kingdom", 1.0, 1.0, "pierce", "kings_charge", [60, 60, 8], {"armor": 1.0, "strong": [R.ARCHER, R.WARRIOR]}, "Horse and man, both in armor.", "The horse has a longer name than the rider, and it eats at a better table."],
	"grave_knight": ["Grave Knight", 2, R.GUARDIAN, "undead", 0.9, 1.05, "slash", "deathless_oath", [], {"weak": ["holy"]}, "He was buried with his armor on.", "He promised to guard the bridge until the king came back. The king has been dead for two hundred years. So has he."],
	"plague_rat": ["Plague Rat", 2, R.MONSTER, "undead", 0.8, 0.95, "slash", "contagion", [], {"move": 2.4, "speed": 1.2, "weak": ["fire"]}, "Worse dead than alive.", "It came off a ship with no sailors. The harbour has been very quiet since then."],
	"dire_wolf": ["Dire Wolf", 2, R.MONSTER, "wildfolk", 1.0, 1.0, "slash", "alpha_hunt", [55, 30, 10], {"move": 2.4}, "When it sings, the others run.", "Old hunters say the first wolf was this big, and that the others are only its shadows."],
	"shield_captain": ["Shield Captain", 2, R.COMMANDER, "kingdom", 1.1, 0.95, "blunt", "hold_the_line", [55, 35, 8], {}, "Nobody breaks his line.", "He has three rules: stand still, stand close, and stand up again."],
	"forest_guardian": ["Forest Guardian", 2, R.GUARDIAN, "woodland", 1.0, 0.95, "blunt", "natures_shelter", [55, 35, 10], {"weak": ["fire"]}, "Bark, moss and thorns.", "Children leave milk for him at the edge of the forest. In the morning the wolves are gone."],
	"duelist": ["Duelist", 2, R.WARRIOR, "forsaken", 0.95, 1.1, "slash", "challenge", [50, 20, 12], {"crit": 0.2, "strong": [R.COMMANDER]}, "One on one, please.", "She has won forty duels. She lost one friend in the first, and that is why there were thirty-nine more."],
	"herbalist": ["Herbalist", 2, R.HEALER, "woodland", 1.0, 1.0, "holy", "restorative_draught", [35, 15, 10], {}, "It smells bad. That is how you know it works.", "She knows a plant for every pain, and two plants for husbands."],
	"bone_archer": ["Bone Archer", 2, R.ARCHER, "undead", 1.0, 0.95, "pierce", "splintering_arrow", [50, 15, 12], {"weak": ["holy", "blunt"]}, "No eyes, and still he hits.", "He takes his arrows out of his own back. There are always some left."],
	"frost_hexer": ["Frost Hexer", 2, R.CONTROLLER, "elemental", 1.0, 1.0, "frost", "brittle_curse", [50, 25, 12], {"weak": ["fire"]}, "Cold steel breaks. So do you.", "She can freeze a pond in July. The fish are not her friends."],
	"witch_hunter": ["Witch Hunter", 2, R.ARCHER, "forsaken", 1.05, 1.1, "holy", "purging_strike", [50, 20, 14], {"speed": 0.65, "strong": [R.CONTROLLER, R.SUMMONER]}, "No spell is safe from him.", "He has a list of witches. His own name is on it, at the end, with a question mark."],
	"iron_hound": ["Iron Hound", 2, R.GUARDIAN, "elemental", 0.95, 1.15, "blunt", "guardian_pursuit", [50, 40, 8], {"move": 2.0, "goes_for": T.THREATS, "strong": [R.ASSASSIN]}, "It does not eat. It does not sleep. It watches.", "A smith made it for his daughter, because he was often away. She is a grandmother now. It still walks behind her."],
	"fire_acolyte": ["Fire Acolyte", 2, R.CONTROLLER, "elemental", 1.0, 1.0, "fire", "burning_sigil", [55, 20, 12], {}, "Oil, tar and a clay pot. Stand back.", "The monks asked him to light the candles. It was the last thing they asked him."],

	"shadowblade": ["Shadowblade", 3, R.ASSASSIN, "forsaken", 0.95, 1.0, "dark", "vanishing_strike", [50, 50, 8], {"strong": [R.ARCHER, R.CONTROLLER]}, "You see her when it is too late.", "She sold her shadow to an old man at a crossing. She misses it only at noon."],
	"frost_knight": ["Frost Knight", 3, R.WARRIOR, "elemental", 1.1, 0.95, "frost", "frozen_bastion", [55, 25, 12], {"armor": 1.0, "weak": ["fire"]}, "His breath is white, even in summer.", "He fell through the ice in full armor. In spring he walked out on the other side."],
	"goblin_warlord": ["Goblin Warlord", 3, R.COMMANDER, "goblinkin", 1.0, 1.0, "slash", "unruly_horde", [55, 30, 10], {}, "He has a hat. That makes him the boss.", "To become warlord you must beat the old warlord. He put a rock in the old one's soup."],
	"stone_golem": ["Stone Golem", 3, R.GUARDIAN, "elemental ancient", 1.05, 1.1, "blunt", "earthshatter", [60, 25, 10], {"move": 1.0, "magic": -1.0, "weak": ["blunt"]}, "It was a wall once. It got tired of standing.", "Somebody wrote one word on its forehead. The rain is slowly washing it away."],
	"wraith": ["Wraith", 3, R.ASSASSIN, "undead", 1.0, 0.95, "dark", "soul_passage", [50, 40, 8], {"weak": ["holy"], "magic": 2.0}, "You feel it before you see it.", "It still looks for its house. The house burned down a hundred years ago, and nobody dares to tell it."],
	"giant_spider": ["Giant Spider", 3, R.SUMMONER, "woodland", 1.25, 0.95, "pierce", "brood_trap", [55, 30, 12], {"range": 2, "weak": ["fire"]}, "The web is not the bad part.", "It ate a horse in the spring and the man who came to look for the horse in the summer."],
	"blood_reaver": ["Blood Reaver", 3, R.WARRIOR, "forsaken", 0.95, 1.05, "slash", "blood_offering", [50, 15, 12], {}, "The longer the fight, the better he feels.", "The doctors gave him one week to live. He has been taking other people's weeks since then."],
	"black_knight": ["Black Knight", 3, R.CAVALRY, "forsaken", 1.05, 1.05, "pierce", "dread_challenge", [60, 60, 8], {"armor": 1.0, "strong": [R.HEALER, R.SUPPORT]}, "He took his flag down long ago.", "He painted over his coat of arms the night his lord ran away. Nobody knows what is under the black."],
	"thunder_shaman": ["Thunder Shaman", 3, R.CONTROLLER, "elemental wildfolk", 1.0, 1.0, "shock", "storm_chain", [55, 25, 12], {}, "He asks the sky. The sky answers.", "Lightning hit him twice. The second time he said thank you."],
	"ancient_huntress": ["Ancient Huntress", 3, R.ARCHER, "ancient wildfolk", 1.0, 1.0, "pierce", "relentless_hunt", [55, 20, 12], {"range": 5, "goes_for": T.STRONGEST, "strong": [R.MONSTER]}, "She hunted here before there were roads.", "She counts the years in deer. She stopped counting when there were more years than deer."],
	"venom_witch": ["Venom Witch", 3, R.CONTROLLER, "woodland", 1.0, 1.0, "dark", "wasting_curse", [55, 30, 12], {"strong": [R.GUARDIAN]}, "One look from her, and you feel old.", "She was asked to leave four villages. All four have bad harvests now, and nobody knows why. She knows."],
	"crypt_keeper": ["Crypt Keeper", 3, R.SUMMONER, "undead", 1.05, 1.0, "dark", "gravebound_sentinels", [55, 35, 12], {"weak": ["holy"]}, "He has the keys, and they have the time.", "He sweeps the crypt every morning and says good day to each stone. Every morning they answer."],
	"ashen_monk": ["Ashen Monk", 3, R.SUPPORT, "ancient elemental", 1.15, 1.0, "fire", "silent_sanctuary", [55, 30, 12], {"range": 4}, "He has not said a word for forty years.", "His cloister burned in one night, with all its songs in it. He keeps the silence they left."],
	"siege_brute": ["Siege Brute", 3, R.MONSTER, "goblinkin", 1.1, 0.95, "blunt", "break_the_formation", [60, 30, 10], {"move": 1.3, "speed": 0.7}, "Why build a machine? Feed him.", "They tried to teach him to open gates. In the end it was easier to replace the gates."],

	"ironclad_guardian": ["Ironclad Guardian", 4, R.GUARDIAN, "kingdom", 1.05, 1.0, "blunt", "unbreakable_fortress", [60, 45, 8], {"armor": 2.0, "most": 1}, "You go around him, or you do not go.", "It took one smith three winters to make the armor. It took three smiths to get him into it."],
	"crownless_king": ["Crownless King", 4, R.COMMANDER, "forsaken kingdom", 1.05, 1.05, "slash", "last_command", [], {"most": 1}, "He gave away the crown and kept the sword.", "His brother has the throne, the castle and the crown. He has the people who still come when he calls."],
	"frost_revenant": ["Frost Revenant", 4, R.CONTROLLER, "undead elemental", 1.05, 1.0, "frost", "winters_grasp", [55, 30, 12], {"most": 1, "weak": ["fire"]}, "The winter that killed him never let go.", "He was a guide in the mountains. He still shows people the way. It is always the wrong one."],
	"ember_knight": ["Ember Knight", 4, R.WARRIOR, "elemental", 1.05, 1.0, "fire", "scorched_advance", [55, 25, 12], {"most": 1, "weak": ["frost"]}, "Do not shake his hand.", "He carried his master out of a burning castle. The fire liked him, and came along."],
	"dread_knight": ["Dread Knight", 4, R.CAVALRY, "undead", 1.05, 1.0, "dark", "march_of_terror", [60, 60, 8], {"most": 1, "weak": ["holy"]}, "The horse is dead too. It does not mind.", "Every year, on the same night, he rides the same road. Every year somebody is on it."],
	"elder_treant": ["Elder Treant", 4, R.GUARDIAN, "woodland", 1.1, 1.0, "blunt", "ancient_grove", [60, 30, 10], {"move": 1.0, "most": 1, "weak": ["fire", "slash"]}, "He was a small tree when your town was a field.", "He is slow to speak and slow to anger. He has been getting angry for eighty years now."],
	"bone_sovereign": ["Bone Sovereign", 4, R.SUMMONER, "undead", 1.05, 1.0, "dark", "raise_the_fallen", [60, 50, 12], {"most": 1, "weak": ["holy"]}, "He is never alone for long.", "In life he had a hundred soldiers and paid them badly. In death he has thousands and pays them nothing."],
	"moonfang": ["Moonfang", 4, R.MONSTER, "wildfolk", 1.0, 1.0, "slash", "moonlit_frenzy", [55, 25, 10], {"goes_for": T.WEAKEST, "move": 2.5, "speed": 1.05, "most": 1}, "By day he is a baker. This is not the day.", "His bread is the best in the valley. Once a month the shop stays closed, and everybody knows why, and nobody says it."],
	"oathbreaker": ["Oathbreaker", 4, R.WARRIOR, "forsaken undead", 1.05, 1.1, "slash", "shattered_allegiance", [55, 25, 12], {"goes_for": T.LEADER, "most": 1, "strong": [R.COMMANDER, R.GUARDIAN]}, "He knelt before seven kings. He stood behind them, too.", "Each king gave him a ring. He wears all seven on one hand, and it is a very heavy hand."],
	"royal_executioner": ["Royal Executioner", 4, R.WARRIOR, "kingdom forsaken", 1.05, 1.15, "slash", "final_judgment", [55, 15, 12], {"speed": 0.75, "most": 1}, "He is very polite about it.", "He always asks for forgiveness first. Most people say yes. It is a hard time to say no."],

	"ancient_treant": ["Ancient Treant", 5, R.HEALER, "ancient woodland", 1.5, 1.0, "holy", "wrath_of_the_forest", [60, 25, 12], {"range": 2, "move": 1.0, "most": 1, "weak": ["fire"]}, "The first tree. It remembers the last winter of the world.", "Before there was a king there was a forest, and before there was a forest there was this one tree, and it was lonely."],
	"hollow_king": ["Hollow King", 5, R.COMMANDER, "ancient undead", 1.05, 1.0, "dark", "kingdom_of_ash", [60, 35, 10], {"most": 1, "weak": ["holy"]}, "There is nobody in the armor.", "He wished to rule for ever. He got the ruling. Nobody had told him to wish for the rest."],
	"abyssal_behemoth": ["Abyssal Behemoth", 5, R.MONSTER, "ancient forsaken", 1.15, 1.05, "blunt", "devouring_rupture", [60, 25, 12], {"move": 1.4, "speed": 0.7, "most": 1}, "Something very old was very hungry.", "The fishermen lost a net, then a boat, then the island. After that they stopped fishing there."],
	"dragon_warden": ["Dragon Warden", 5, R.SPEARMAN, "ancient elemental", 1.05, 1.0, "fire", "dragonbound_guardian", [60, 30, 12], {"most": 1, "strong": [R.CAVALRY, R.MONSTER], "weak": ["frost"]}, "The last one who guards the last egg.", "All the dragons are dead, says the king. The thing on her shoulder yawns, and burns his curtains."],
	"herald_of_the_darkening": ["Herald of the Darkening", 5, R.SUMMONER, "ancient forsaken", 1.05, 1.0, "dark", "the_endless_night", [60, 55, 12], {"most": 1, "weak": ["holy"]}, "When he comes, light a fire.", "He walks one day ahead of the Long Dusk and rings a small bell. If you hear it, count your candles."],

	"town_sentry": ["Town Sentry", 0, R.GUARDIAN, "kingdom", 1.0, 1.0, "pierce", "defensive_watch", [], {}, "Nobody walks past him.", "He stands at the gate and asks everybody the same three questions. His wife asks him to stop doing it at home."],
	"woodcutter": ["Woodcutter", 0, R.WARRIOR, "wildfolk", 1.05, 1.0, "slash", "splintering_axe", [50, 15, 12], {"speed": 0.8}, "Trees, doors, shields. It is all wood to him.", "He says a shield is only a tree that has gone to war. He knows how to talk to trees."],
	"herdsman": ["Herdsman", 0, R.SUPPORT, "wildfolk", 1.05, 1.0, "blunt", "shepherds_call", [45, 30, 10], {"range": 2}, "One whistle, and they all come.", "He has forty sheep and knows every name. The wolves know his name, too, and keep away."],
	"bone_servant": ["Bone Servant", 0, R.WARRIOR, "undead", 1.0, 1.0, "slash", "lingering_remains", [], {"weak": ["holy"]}, "He serves you now. He does not remember whom he served before.", "He still sweeps the floor of a house that is not there. He is very careful with the corners."],
	"bog_crawler": ["Bog Crawler", 0, R.MONSTER, "woodland", 1.05, 0.95, "blunt", "mud_trail", [], {"move": 1.8, "weak": ["frost"]}, "Wet, slow to think, and always hungry.", "It sleeps at the bottom of the bog all winter. In spring it comes up, and the ducks move out."],
	"goblin_netter": ["Goblin Netter", 0, R.CONTROLLER, "goblinkin", 1.0, 0.95, "blunt", "tangled_net", [50, 25, 12], {"range": 3, "goes_for": T.RIDERS, "strong": [R.CAVALRY]}, "He used to catch fish. Now he catches horses.", "The net still smells of fish. Cats follow him everywhere, even into battle."],
	"candle_keeper": ["Candle Keeper", 0, R.SUPPORT, "elemental", 1.05, 1.0, "fire", "guiding_flame", [45, 30, 10], {"range": 3, "weak": ["frost"]}, "As long as it burns, nobody is lost.", "The candle was lit by his grandfather. It has never gone out, not even in the bath."],
	"exiled_soldier": ["Exiled Soldier", 0, R.WARRIOR, "forsaken", 1.0, 1.0, "slash", "bitter_resolve", [], {}, "He has lost his home. He will not lose you, too.", "They sent him away for saying what everybody thought. He still says it, but now nobody is there to hear it."],

	"shieldmaiden": ["Shieldmaiden", 1, R.GUARDIAN, "kingdom", 1.0, 1.1, "blunt", "shield_reversal", [], {"strong": [R.MONSTER]}, "Hit her as hard as you can. Please.", "Her brothers gave her the shield as a joke. Her brothers do not joke with her any more."],
	"wilderness_tracker": ["Wilderness Tracker", 1, R.ARCHER, "wildfolk", 1.0, 1.0, "pierce", "trail_of_blood", [45, 20, 12], {}, "You can run. He likes to walk.", "He once followed a deer for nine days. When he found it, they were both too tired, so they just sat there."],
	"mushroom_keeper": ["Mushroom Keeper", 1, R.HEALER, "woodland", 1.05, 1.0, "blunt", "spore_garden", [45, 25, 10], {"weak": ["fire"]}, "Do not eat the red ones. Or the blue ones.", "She talks to her mushrooms at night. In the morning they have grown a little closer to the house."],
	"goblin_alchemist": ["Goblin Alchemist", 1, R.CONTROLLER, "goblinkin", 1.0, 0.95, "blunt", "caustic_flask", [55, 25, 12], {"strong": [R.GUARDIAN]}, "It was supposed to be soup.", "He has no eyebrows. Nobody in his family has eyebrows. They are very proud of their work."],
	"skeletal_pikeman": ["Skeletal Pikeman", 1, R.SPEARMAN, "undead", 1.0, 1.0, "pierce", "grave_formation", [55, 40, 10], {"strong": [R.CAVALRY], "weak": ["holy", "blunt"]}, "He has held this line for two hundred years.", "The battle ended long ago. Nobody has told him, because nobody dares to go near enough."],
	"ember_monk": ["Ember Monk", 1, R.WARRIOR, "elemental", 1.0, 1.0, "fire", "smoldering_palm", [45, 15, 12], {"speed": 1.0, "weak": ["frost"]}, "He does not need a sword. He is warm enough.", "He put his hand in the fire to show that he was not afraid. The fire was so surprised that it stayed."],
	"cursed_pilgrim": ["Cursed Pilgrim", 1, R.HEALER, "forsaken", 1.3, 0.95, "dark", "burden_of_pain", [40, 25, 10], {"range": 2}, "Give it to me. I am used to it.", "He walks from church to church and carries what other people can not carry. His bag gets no lighter."],
	"stone_scribe": ["Stone Scribe", 1, R.SUPPORT, "ancient", 1.05, 1.0, "blunt", "lesser_rune", [45, 30, 10], {"range": 3, "magic": 1.0}, "She writes slowly. It lasts.", "It takes her a year to write one page. So far she has finished the shopping list of a dead king."],

	"royal_standard_bearer": ["Royal Standard Bearer", 2, R.COMMANDER, "kingdom", 1.05, 1.0, "pierce", "banner_of_defiance", [55, 35, 10], {"range": 1}, "This flag does not go down.", "The flag has eleven holes. He can tell you where each of them comes from, and he will."],
	"white_stag": ["White Stag", 2, R.HEALER, "woodland", 1.15, 1.0, "holy", "sacred_sanctuary", [50, 25, 10], {"range": 2, "move": 2.0, "weak": ["fire"]}, "Where it walks, flowers grow.", "Every king wanted to hunt it. One king saw it, and went home, and never hunted again. He would not say why."],
	"goblin_sapper": ["Goblin Sapper", 2, R.CONTROLLER, "goblinkin", 1.0, 1.0, "fire", "buried_charge", [50, 45, 12], {"range": 3, "strong": [R.GUARDIAN]}, "Do not step there. Or there.", "He knows where he buried all of them. He is nearly sure. He walks very carefully at home."],
	"grave_hound": ["Grave Hound", 2, R.MONSTER, "undead", 0.95, 1.0, "slash", "scent_of_death", [], {"goes_for": T.WEAKEST, "move": 2.4, "speed": 1.0, "weak": ["holy"]}, "He was a good dog. He still is, in a way.", "He waited on his master's grave until he died of it. Then he went on waiting. Now he brings him things."],
	"storm_archer": ["Storm Archer", 2, R.ARCHER, "elemental", 1.0, 1.0, "shock", "thunderbolt_arrow", [55, 15, 12], {"strong": [R.CONTROLLER]}, "First the light, then the noise, then nothing.", "She climbs the church tower in every storm and holds up her bow. The priest has stopped asking."],
	"blood_hunter": ["Blood Hunter", 2, R.ASSASSIN, "forsaken", 1.0, 1.0, "slash", "crimson_pursuit", [45, 30, 10], {"goes_for": T.WEAKEST, "move": 2.4}, "Run. It makes it easier.", "He hunts what hunts people. He says he can always smell which of the two you are."],
	"relic_guardian": ["Relic Guardian", 2, R.GUARDIAN, "ancient", 1.05, 1.0, "blunt", "awakened_relic", [55, 35, 8], {"magic": 3.0, "strong": [R.CONTROLLER]}, "The stone on his back is older than your town.", "Nobody knows what the stone does the other days of the year. He says it is very good company."],
	"bear_rider": ["Bear Rider", 2, R.CAVALRY, "wildfolk", 1.1, 0.95, "slash", "crushing_charge", [55, 45, 10], {"move": 1.9, "strong": [R.GUARDIAN, R.WARRIOR]}, "Nobody told her that you ride horses.", "She found him as a cub and gave him her bed. He still thinks it is his bed, and now it really is."],

	"crypt_sorcerer": ["Crypt Sorcerer", 3, R.SUMMONER, "undead", 1.1, 1.0, "dark", "funeral_rite", [50, 40, 12], {"weak": ["holy"]}, "Nothing is wasted.", "He writes down the name of everybody he wakes up. He says it is polite, and he may need them again."],
	"thorn_matriarch": ["Thorn Matriarch", 3, R.CONTROLLER, "woodland", 1.05, 1.0, "pierce", "living_labyrinth", [55, 40, 12], {"weak": ["fire"]}, "The way was here a moment ago.", "Her garden has one gate and no way out. The gardeners like it there. They have to."],
	"mirror_witch": ["Mirror Witch", 3, R.SUPPORT, "forsaken", 1.1, 1.0, "dark", "distorted_reflection", [50, 35, 12], {"range": 4}, "Which one did you hit?", "She broke a mirror when she was a child, and somebody stepped out of it. They take turns now."],
	"goblin_war_engineer": ["Goblin War Engineer", 3, R.SUMMONER, "goblinkin", 1.1, 1.0, "blunt", "makeshift_ballista", [55, 45, 12], {}, "It works! Everybody down!", "He builds it from fences, beds and other people's carts. When the war is over, he says, he will give it all back."],
	"tempest_knight": ["Tempest Knight", 3, R.CAVALRY, "elemental", 1.0, 1.0, "shock", "stormbound_charge", [60, 60, 8], {"strong": [R.ARCHER, R.CONTROLLER]}, "The sky rides with him.", "His horse is afraid of nothing but thunder. So it runs from it, very fast, straight at the enemy."],
	"ancient_sentinel": ["Ancient Sentinel", 3, R.GUARDIAN, "ancient", 1.05, 1.0, "blunt", "seal_of_the_forgotten", [55, 35, 10], {"magic": 3.0, "move": 1.1, "strong": [R.SUMMONER]}, "It guards something. It has forgotten what.", "There was a door behind it once, and a house behind the door. It still will not let anybody in."],

	"the_last_marshal": ["The Last Marshal", 4, R.COMMANDER, "kingdom", 1.15, 1.05, "slash", "final_formation", [], {"most": 1}, "To me! All of you, to me!", "He has lost every battle but the last one, and he has fought four of those. His men would follow him anywhere."],
	"the_bone_colossus": ["The Bone Colossus", 4, R.MONSTER, "undead", 1.05, 0.95, "blunt", "gathering_remains", [50, 25, 10], {"move": 1.5, "speed": 0.75, "most": 1, "weak": ["holy"]}, "It was an army. Now it is one.", "A whole army fell on that hill, friend and enemy. In the morning they stood up together, as one."],
	"the_weeping_witch": ["The Weeping Witch", 4, R.CONTROLLER, "forsaken", 1.05, 1.05, "dark", "lament_of_the_fallen", [], {"most": 1}, "Put your hands over your ears.", "She cries for everybody who falls, on both sides. It is very kind of her, and nobody can bear it."],
	"the_verdant_hunter": ["The Verdant Hunter", 4, R.ARCHER, "woodland", 1.05, 1.0, "pierce", "thornbound_barrage", [55, 20, 12], {"range": 5, "most": 1, "weak": ["fire"]}, "The forest has sent somebody.", "Where his arrows fall, trees grow. There is a small wood outside every town that tried to catch him."],

	"the_nameless_colossus": ["The Nameless Colossus", 5, R.MONSTER, "ancient", 1.2, 0.95, "blunt", "awakening_of_stone", [55, 35, 12], {"move": 1.2, "speed": 0.7, "most": 1}, "It got up. The hill is gone now.", "People lived on its back for a thousand years and called it a hill. It waited until the last of them had moved away."],
	"the_blackwood_wyrm": ["The Blackwood Wyrm", 5, R.MONSTER, "woodland", 1.1, 1.05, "pierce", "wrath_beneath_the_earth", [60, 35, 12], {"move": 1.7, "speed": 0.8, "most": 1, "weak": ["fire"]}, "The trees are shaking. There is no wind.", "The old maps show a wood that is never in the same place. The people who drew them were not bad at drawing."],

	"called_guard": ["Grave Guard", 0, R.GUARDIAN, "undead", 0.6, 0.8, "slash", "", [], {"called": true, "weak": ["holy"]}, "Dug up a moment ago.", ""],
	"called_ballista": ["Old Ballista", 1, R.ARCHER, "goblinkin", 1.3, 1.55, "pierce", "", [], {"called": true, "weak": ["fire", "slash"], "move": 0.0, "range": 6, "speed": 0.55, "armor": 2.0}, "Two beds and half a cart.", ""],
	"called_bones": ["Woken Bones", 0, R.WARRIOR, "undead", 0.62, 0.8, "slash", "", [], {"called": true, "weak": ["holy"]}, "Somebody called. They came.", ""],
	"called_spider": ["Small Spider", 0, R.MONSTER, "woodland", 0.45, 0.7, "pierce", "", [], {"called": true, "weak": ["fire"]}, "Its name is Margaret.", ""],
	"called_doll": ["Straw Doll", 0, R.GUARDIAN, "goblinkin", 0.35, 0.05, "blunt", "", [], {"called": true, "weak": ["fire"], "move": 0.1}, "It looks a bit like him.", ""],
	"called_shade": ["Shade", 1, R.ASSASSIN, "ancient", 0.95, 0.85, "dark", "", [], {"called": true, "weak": ["holy"]}, "A piece of the night.", ""],
}
# name, words, kind, key, steps, powers of each step (ConquestPowers), what each step does, how such an army fights, small bonuses
const SYNERGIES := {
	"kingdom": ["Oath of the Realm", "They stand shoulder to shoulder.", 0, "kingdom", [2, 4, 6], [{"share": 18}, {"share": 24, "banner": 8.0}, {"share": 30, "banner": 10.0, "rally": 24}],
		["A hit on one is shared with the Kingdom friends beside him.", "A royal banner goes up in the middle of them. Friends near it hit harder and have better armor.", "When half of the army has fallen, the others close the ranks: a new shield for each."],
		"Put them close together. Whoever hits many at once, or throws them apart, is bad for them."],
	"wildfolk": ["Call of the Pack", "They hunt one enemy, all together.", 0, "wildfolk", [2, 4, 6], [{"every": 6.0, "first": 1.5, "prey": 14}, {"every": 5.5, "first": 1.5, "prey": 15, "blood": 1}, {"every": 6.0, "first": 1.5, "prey": 14, "blood": 1, "rush": 1}],
		["They choose a prey: hurt, or alone. All of them run at it.", "The prey bleeds.", "When the prey falls, the whole pack jumps at the next one."],
		"Fast and deadly. Keep your figurines together, and protect the one they choose."],
	"goblinkin": ["Unruly Horde", "Many against one, and then the next one.", 0, "goblinkin", [2, 4, 6], [{"gang": 12}, {"gang": 12, "frenzy": 3.0}, {"gang": 12, "frenzy": 3.0, "horde": 2}],
		["They like to hit the same enemy. The more goblins on it, the harder they hit.", "When an enemy falls, they all go wild for a while.", "More goblins come running from behind: one for every second enemy who falls, two at most."],
		"It gets worse with every one who falls. Stop them early, and hit many at once.", [{}, {}, {}]],
	"undead": ["The Restless Dead", "They do not stay down.", 0, "undead", [2, 4, 6], [{"every": 3.0, "soul": 12}, {"every": 3.0, "soul": 12, "back": 2, "health": 24}, {"every": 3.0, "soul": 12, "back": 2, "health": 24, "mass": 3}],
		["The soul of one who falls goes into the nearest of the others: health and energy.", "Two of the fallen get up again, weaker.", "Once, when three have fallen, they all get up together."],
		"They win long fights. A Grave Digger or holy light is bad for them."],
	"woodland": ["The Living Forest", "The ground fights with them.", 0, "woodland", [2, 4, 6], [{"patch": 5}, {"patch": 4, "heal": 1.3}, {"patch": 4, "heal": 1.3, "grove": 20.0}],
		["Every few hits, roots grow under an enemy's feet and hold it.", "Where something grows, Woodland friends get health back.", "A grove grows in the middle of the enemies."],
		"Slow, and hard to get away from. Fire is bad for them, and so is whoever shoots from afar."],
	"forsaken": ["Blood Oath", "The worse it gets, the harder they hit.", 0, "forsaken", [2, 4, 6], [{"oath": 28, "price": 2}, {"oath": 30, "price": 2, "surge": 2.5}, {"oath": 27, "price": 3, "surge": 2.5, "stand": 2}],
		["When they are hurt, they pay with their blood: every hit is much harder, and costs them a little health.", "When one of them falls, the others run and hit faster.", "The first two who should fall fight on for three seconds, twice as wild."],
		"Dangerous when they are nearly dead. Finish one before you start with the next."],
	"elemental": ["Primal Forces", "Fire, ice and lightning, one after the other.", 0, "elemental", [2, 4, 6], [{"react": 75}, {"react": 110}, {"react": 115, "surge": 11.0}],
		["Their hits burn or chill. Fire on a cold enemy makes hot steam. Lightning on a cold enemy jumps on. Steel on a cold enemy breaks it.", "All of that is much stronger.", "Ice and fire fall by turns where most enemies stand."],
		"Mix fire and ice. Stand far apart against them."],
	"ancient": ["Echoes of the Old World", "They fill an old relic with their power.", 0, "ancient", [2, 3, 4], [{"relic": 2, "more": 50}, {"relic": 2, "more": 80}, {"relic": 2, "more": 75, "stones": 10.0}],
		["The relic fills while they live. When it is full, the next ability of theirs is much stronger and wider.", "It is stronger still.", "Old stones wake under the enemies: slow, and no abilities."],
		"Few and dear. Be quick, before the relic is full.", [{"health": 6}, {"health": 10}, {"health": 12}]],
	"warrior": ["Relentless Offense", "Hit after hit, till the great one.", 1, "warrior", [2, 4, 6], [{"blows": 6, "great": 70}, {"blows": 5, "great": 90, "wide": 50}, {"blows": 4, "great": 110, "wide": 70}],
		["Every sixth hit is a great one: much harder, and it pushes the enemy back.", "Every fifth, and it hits those beside too.", "Every fourth."], "They need time beside an enemy. Hold them, slow them, or stay away."],
	"guardian": ["Formation of Steel", "Nobody gets past them.", 1, "guardian", [2, 4], [{"every": 9.0, "first": 3.0, "shield": 7, "stands_in": 5.0}, {"every": 7.0, "first": 2.5, "shield": 11, "stands_in": 3.0}],
		["A guardian takes hits that were meant for weak friends near him. Now and then they lock shields: a small shield for all beside them.", "Much more often."], "Pushing them away or breaking their shields opens the way."],
	"archer": ["Coordinated Volley", "All bows, one enemy.", 1, "archer", [2, 4], [{"every": 6.5, "first": 3.0, "share": 65}, {"every": 5.0, "first": 2.5, "share": 90}],
		["Every few seconds all archers shoot together at one enemy: who is marked, held or hurt.", "More often, and harder."], "Get to them. An archer with somebody beside him is lost."],
	"assassin": ["Shadow Hunt", "One is not enough.", 1, "assassin", [2, 4], [{"leaps": 1}, {"leaps": 2}],
		["After a kill an assassin is gone, and stands beside the next weak enemy. Once.", "Twice."], "A Watchman, an Iron Hound and guardians near your archers stop them."],
	"cavalry": ["Breakthrough", "They ride together.", 1, "cavalry", [2, 3], [{"might": 20}, {"might": 30, "trample": 60}],
		["All riders start at once. Whoever stands beside the hit flies aside.", "And is trampled."], "Spears. Many spears."],
	"spearman": ["Braced Formation", "This ground is theirs.", 1, "spearman", [2, 4], [{"every": 5.0, "stab": 60}, {"every": 3.0, "stab": 80}],
		["Whoever comes near a spear is stopped and stabbed, also riders.", "Much more often."], "Archers do not have to come near."],
	"healer": ["Mercy's Blessing", "Nobody dies today.", 1, "healer", [2, 3], [{"every": 7.0, "first": 2.0, "heal": 20}, {"every": 5.0, "first": 2.0, "heal": 26}],
		["A friend who is nearly dead is healed at once, and all bad things leave him.", "More often, and more."], "Poison and sickness make healing weak. So does killing with one hit."],
	"support": ["Battlefield Inspiration", "Small flags, big hearts.", 1, "support", [2, 3], [{"every": 8.0, "first": 3.0, "wide": 1, "lasts": 4.0}, {"every": 6.0, "first": 2.0, "wide": 1, "lasts": 5.0}],
		["A flag goes up where most friends stand. They hit faster near it.", "Nearly all the time."], "It holds them in one place. Hit that place."],
	"controller": ["Field Dominance", "Where they look, the ground is bad.", 1, "controller", [2, 4], [{"mire": 2.5, "wide": 0}, {"mire": 3.5, "wide": 1}],
		["Each ability of theirs leaves mud under the enemy. Whoever is in it walks slowly.", "A lot of mud."], "Riders and jumpers get out of it, and to them."],
	"summoner": ["Ritual of Calling", "Who is called comes stronger.", 1, "summoner", [2, 3], [{"more": 25, "back": 10}, {"more": 40, "back": 20}],
		["Those who are called are stronger. When one falls, his summoner gets energy back.", "Much stronger."], "Hit many at once, or go for the summoner."],
	"commander": ["War Council", "That one! Now!", 1, "commander", [2, 3], [{"every": 6.5, "first": 3.0, "mark": 12, "might": 16}, {"every": 5.0, "first": 2.0, "mark": 16, "might": 22}],
		["A leader points at an enemy. Friends near him hit harder and all go for it.", "More often."], "Go for the leaders. An Oathbreaker makes nobody listen to them."],
	"monster": ["Primal Ferocity", "Do not make them angry.", 1, "monster", [2, 4], [{"below": 50, "wild": 40}, {"below": 60, "wild": 55, "eats": 14}],
		["Once, when a monster is badly hurt, it throws everybody off and goes wild. Each hit heals it then.", "Sooner and wilder, and it eats whom it kills."], "Kill them quickly, or hold them while they are wild."],
	"shield_wall": ["Shield Wall", "3 or more fighters on foot, side by side.", 2, "shield_wall", [3, 5], [], [], "", [{"armor": 1.0}, {"armor": 1.6}]],
	"bow_line": ["Bow Line", "3 or more archers, side by side.", 2, "bow_line", [3, 4], [], [], "", [{"damage": 4}, {"damage": 7}]],
	"bodyguard": ["Bodyguard", "A leader with 3 or more friends around him.", 2, "bodyguard", [4, 6], [], [], "", [{"health": 7}, {"health": 11, "armor": 0.7}]],
	"wedge": ["Wedge", "A rider with a friend behind him on each side.", 2, "wedge", [3], [], [], "", [{"damage": 12, "move": 12}]],
	"alliance": ["Sworn Allies", "Two peoples, three to five of each.", 2, "alliance", [6, 8], [{"might": 9, "cover": 50, "less": 3}, {"might": 13, "cover": 60, "less": 6}],
		["They cover each other: whoever is good against one of them has only half of it. When one uses an ability, the next ally hits harder and runs faster.", "Much more of it."], ""],
	"free_company": ["Free Company", "Five or more peoples, and no more than three of each.", 2, "free_company", [5, 7], [{"energy": 12, "might": 12, "less": 9}, {"energy": 16, "might": 14, "less": 12}],
		["Nobody can prepare for them: no people is good against them, and they take a little less damage.", "When one uses an ability, the next one gets more energy and hits harder."], ""],
}

## The wheel (docs/conquest.md): each people is good against the next two, and why.
const WHEEL := {
	"forsaken": ["goblinkin", "The more goblins stand round them, the wilder they fight.", "wildfolk", "The pack goes for who is hurt. Hurt Forsaken are the most dangerous."],
	"goblinkin": ["wildfolk", "The pack hunts one. Ten goblins hang on to each wolf.", "ancient", "Few and slow against many. And goblins steal from the relic."],
	"wildfolk": ["ancient", "The pack is there before the relic is full.", "elemental", "Mages need time. The pack gives them none."],
	"ancient": ["elemental", "Old stones swallow fire and ice.", "undead", "Old signs keep the graves shut."],
	"elemental": ["undead", "Burnt bones do not get up again.", "woodland", "Wood burns."],
	"undead": ["woodland", "Nothing grows where the dead walk.", "kingdom", "Soldiers get tired and afraid. The dead do not."],
	"woodland": ["kingdom", "Roots break their ranks.", "forsaken", "Roots hold the wild ones till their rage is over."],
	"kingdom": ["forsaken", "Closed shields wait till the rage is over.", "goblinkin", "A wall of shields stops the horde."],
}
const VERSUS := "res://tools/conquest_wheel.json"
const P := ConquestProfile.Temper
const SK := ConquestRecruiter.Skill
const FOLK := { # skill, interest, temper, taste, favourites, bold, careful, risk
	"osric": [SK.CASUAL, 0.5, P.FRIENDLY, {"kingdom": 1.0, "spearman": 0.8, "support": 1.0}, [&"peasant_levy", &"militia"], 0.3, 0.8, 0.2],
	"perrin": [SK.BEGINNER, 0.2, P.FRIENDLY, {"wildfolk": 0.8, "archer": 0.6}, [&"trapper"], 0.3, 0.5, 0.3],
	"godric": [SK.EXPERIENCED, 0.8, P.COMPETITIVE, {"kingdom": 1.2, "guardian": 1.6, "warrior": 1.0}, [&"iron_spearman", &"royal_guard", &"shield_captain"], 0.6, 0.9, 0.4],
	"hob": [SK.INTERMEDIATE, 0.7, P.PROUD, {"elemental": 1.2, "warrior": 0.8, "guardian": 0.6}, [&"stone_golem"], 0.7, 0.4, 0.6],
	"rowan": [SK.EXPERT, 0.5, P.COMPETITIVE, {"wildfolk": 1.8, "archer": 1.0, "monster": 1.0, "woodland": 0.6}, [&"huntsman", &"dire_wolf", &"ancient_huntress"], 0.7, 0.3, 0.5],
	"aldous": [SK.MASTER, 0.6, P.PROUD, {"elemental": 1.0, "undead": 1.0, "controller": 1.2, "ancient": 0.6}, [&"frost_revenant", &"thunder_shaman", &"herbalist"], 0.4, 0.5, 0.8],
	"bart": [SK.CASUAL, 0.6, P.FRIENDLY, {"goblinkin": 1.6}, [&"goblin_grunt", &"goblin_archer"], 0.8, 0.2, 0.3],
	"jocelin": [SK.INTERMEDIATE, 0.5, P.COMPETITIVE, {"forsaken": 1.2, "assassin": 0.8, "cavalry": 0.6}, [&"duelist", &"black_knight"], 0.6, 0.3, 0.9],
	"ansel": [SK.EXPERT, 0.8, P.FRIENDLY, {"ancient": 0.8, "undead": 0.5, "woodland": 0.5}, [&"forest_guardian", &"grave_knight", &"wraith"], 0.5, 0.5, 0.7],
	"tam": [SK.BEGINNER, 0.95, P.RIVAL, {"cavalry": 1.6, "kingdom": 0.5}, [&"recruit_knight", &"light_cavalry"], 0.9, 0.1, 0.6],
	"wat": [SK.BEGINNER, 0.4, P.FRIENDLY, {"woodland": 1.6, "monster": 0.8}, [&"axeman", &"wild_boar", &"rootling"], 0.7, 0.4, 0.4],
	"hodge": [SK.BEGINNER, 0.15, P.FRIENDLY, {"wildfolk": 1.0, "monster": 0.8}, [&"wild_boar"], 0.5, 0.5, 0.5],
	"edmund": [SK.INTERMEDIATE, 0.45, P.FRIENDLY, {"guardian": 1.4, "ancient": 1.0, "kingdom": 0.5}, [&"stone_golem", &"forest_guardian"], 0.2, 0.9, 0.2],
	"garrick": [SK.EXPERT, 0.6, P.COMPETITIVE, {"kingdom": 1.6, "spearman": 1.0, "guardian": 1.0}, [&"shield_captain", &"iron_spearman"], 0.4, 0.9, 0.3],
	"edith": [SK.CASUAL, 0.5, P.FRIENDLY, {"woodland": 1.2, "support": 1.0}, [&"herbalist", &"forest_guardian"], 0.4, 0.6, 0.5],
	"oswin": [SK.BEGINNER, 0.55, P.FRIENDLY, {"cavalry": 1.8, "wildfolk": 0.8}, [&"light_cavalry", &"recruit_knight"], 1.0, 0.0, 0.9],
	"isolde": [SK.MASTER, 0.35, P.PROUD, {"ancient": 1.2, "elemental": 1.0, "controller": 0.8}, [&"stone_golem", &"frost_revenant"], 0.3, 0.8, 0.6],
	"lucan": [SK.CASUAL, 0.8, P.RIVAL, {"forsaken": 1.0, "undead": 0.8, "assassin": 0.8}, [&"black_knight", &"wraith", &"duelist"], 0.9, 0.2, 0.9],
	"barnaby": [SK.INTERMEDIATE, 0.55, P.FRIENDLY, {"guardian": 1.8, "ancient": 0.8, "kingdom": 0.5}, [&"shield_captain", &"stone_golem"], 0.0, 0.9, 0.1],
	"wilkin": [SK.BEGINNER, 0.75, P.FRIENDLY, {"goblinkin": 1.6, "wildfolk": 1.0, "forsaken": 0.8}, [&"recruit_knight", &"wraith"], 1.0, 0.0, 1.0],
}

var _force := false


func _initialize() -> void:
	_force = "force" in OS.get_cmdline_user_args()
	for folder: String in ["zones", "abilities", "units", "synergies", "folk"]:
		DirAccess.make_dir_recursive_absolute(OUT + folder)
	_save(ConquestRules.new(), "rules")
	var tuned: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING)) if FileAccess.file_exists(TUNING) else {}
	var versus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VERSUS)) if FileAccess.file_exists(VERSUS) else {}
	var made := {}
	for id: String in ZONES:
		var v: Array = ZONES[id]
		var z := FigurineZone.new()
		z.id = StringName(id)
		z.display_name = v[0]
		z.words = v[1]
		z.foes = _effects(v[2])
		z.friends = _effects(v[3])
		z.at_end = _effects(v[4].get("ends", []))
		for k: String in v[4]:
			if k == "ends":
				continue
			z.set(k, StringName(v[4][k]) if v[4][k] is String else v[4][k])
		_save(z, "zones/" + id)
	for id: String in ABILITIES:
		var v: Array = ABILITIES[id]
		var a := FigurineAbility.new()
		var more: Dictionary = v[4]
		a.id = StringName(id)
		a.display_name = v[0]
		a.words = v[1]
		a.aim = v[2]
		a.effects = _effects(v[3])
		a.self_effects = _effects(more.get("self", []))
		a.friend_effects = _effects(more.get("friends_get", []))
		a.foe_effects = _effects(more.get("foes", []))
		a.friend_radius = more.get("near", 2)
		a.friends_are = StringName(more.get("friends_are", ""))
		a.needs = StringName(more.get("needs", ""))
		a.where = StringName(more.get("where", ""))
		a.pattern = StringName(more.get("pattern", ""))
		a.on_the_way = _effects(more.get("way", []))
		a.most_uses = 1 if a.aim in FigurineAbility.ONCE else 0
		a.look = StringName(v[5])
		a.tags.assign(Array(String(v[6]).split(" ")).map(func(t: String) -> StringName: return StringName(t)))
		for k: String in ["radius", "reach", "power", "cooldown", "count", "splash", "cast", "calls", "lasts", "most_uses"]:
			if more.has(k):
				a.set(k, more[k])
		a.summons = StringName(more.get("summons", ""))
		_save(a, "abilities/" + id)
		made[id] = load(OUT + "abilities/%s.tres" % id)
	for id: String in UNITS:
		var v: Array = UNITS[id]
		var more: Dictionary = v[9]
		var base: Array = ROLES[v[2]]
		var worth: float = RARITY[v[1]] * float(tuned.get(id, 1.0))
		var d := FigurineData.new()
		d.id = StringName(id)
		d.display_name = v[0]
		d.rarity = v[1]
		d.role = v[2]
		var folk: PackedStringArray = String(v[3]).split(" ")
		d.faction = StringName(folk[0])
		d.second_faction = StringName(folk[1]) if folk.size() > 1 else &""
		d.health = roundf(base[0] * v[4] * worth)
		d.damage = snappedf(base[1] * v[5] * worth, 0.1)
		d.damage_kind = StringName(v[6])
		d.attack_speed = more.get("speed", base[2])
		d.attack_range = more.get("range", base[3])
		d.armor = base[4] + v[1] * 0.3 + float(more.get("armor", 0.0))
		d.magic_resist = maxf(base[5] + v[1] * 0.4 + float(more.get("magic", 0.0)), 0.0)
		d.status_resist = [0.0, 0.0, 0.05, 0.1, 0.2, 0.3][v[1]] + (0.1 if v[2] == R.GUARDIAN else 0.0)
		d.move_speed = more.get("move", base[6])
		d.crit_chance = more.get("crit", base[7])
		if v[7] != "":
			d.ability = made[v[7]]
		if not (v[8] as Array).is_empty():
			d.energy_max = v[8][0]
			d.energy_start = v[8][1]
			d.energy_per_attack = v[8][2]
		d.strong_against.assign(more.get("strong", [R.ARCHER] if d.role in [R.ASSASSIN, R.CAVALRY] else []))
		d.weak_to.assign((more.get("weak", []) as Array).map(func(k: String) -> StringName: return StringName(k)))
		d.targeting = more.get("goes_for", T.BY_ROLE)
		d.most_in_army = more.get("most", 0)
		d.called_only = more.get("called", false)
		d.words = v[10]
		d.lore = v[11]
		_save(d, "units/" + id)
	for id: String in FOLK:
		var v: Array = FOLK[id]
		var p := ConquestProfile.new()
		p.npc_id = StringName(id)
		p.skill = v[0]
		p.interest = v[1]
		p.temper = v[2]
		p.taste = v[3]
		p.favourites.assign(v[4])
		p.bold = v[5]
		p.careful = v[6]
		p.risk = v[7]
		_save(p, "folk/" + id)
	for id: String in SYNERGIES:
		var v: Array = SYNERGIES[id]
		var s := FigurineSynergy.new()
		s.id = StringName(id)
		s.display_name = v[0]
		s.words = v[1]
		s.kind = v[2]
		s.key = StringName(v[3])
		s.steps = PackedInt32Array(v[4])
		s.powers.assign(v[5])
		s.step_words.assign(v[6])
		s.plan = v[7]
		s.bonuses.assign(v[8] if v.size() > 8 else [])
		if WHEEL.has(id):
			s.beats.assign([StringName(WHEEL[id][0]), StringName(WHEEL[id][2])])
			s.beats_why.assign([WHEEL[id][1], WHEEL[id][3]])
			for k: String in (versus.get(id, {}) as Dictionary):
				s.versus[StringName(k)] = int(versus[id][k])
		_save(s, "synergies/" + id)
	quit()


func _effects(list: Array) -> Array[FigurineEffect]:
	var out: Array[FigurineEffect] = []
	for v: Array in list:
		var x := FigurineEffect.new()
		x.kind = v[0]
		x.power = v[1]
		if v.size() > 2:
			x.status = StringName(v[2])
			x.seconds = v[3]
		if v.size() > 4:
			x.only = StringName(v[4])
		out.append(x)
	return out


func _save(r: Resource, file: String) -> void:
	var path := OUT + file + ".tres"
	if ResourceLoader.exists(path) and not _force:
		return
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	if err != OK:
		print(path, " ", error_string(err))
