extends SceneTree
## Makes the data of the other peoples of the forest (docs/factions.md): once, existing files are kept (designer edits); `-- again <faction>` writes one people's anew.
## godot --headless --path . --script res://tools/faction_builder.gd

const ITEMS := "res://data/items/%s.tres"
const MONSTERS := "res://data/monsters/%s.tres"
const S := MonsterMove.Kind.STRIKE
const L := MonsterMove.Kind.LINE
const R := MonsterMove.Kind.RING
const SHOT := MonsterMove.Kind.SHOT
const CALM := {&"blood": 1.0, &"blunt": 1.0, &"bone": 1.0, &"dark": 1.0, &"earth": 1.0, &"fire": 1.0, &"frost": 1.0, &"holy": 1.0, &"lightning": 1.0, &"nature": 1.0, &"pierce": 1.0, &"poison": 1.0, &"slash": 1.0, &"water": 1.0, &"wind": 1.0}
## what hurts a people more or less (each kind's own `elements` come on top)
const WEAK := {
	"goblins": {&"blood": 1.5, &"bone": 1.2, &"fire": 1.2, &"frost": 1.1, &"holy": 1.2, &"lightning": 1.3, &"nature": 1.6, &"pierce": 1.2, &"poison": 1.7, &"slash": 1.3},
	"dead": {&"holy": 1.9, &"fire": 1.3, &"blunt": 1.5, &"earth": 1.2, &"pierce": 0.6, &"slash": 0.9, &"poison": 0.3, &"blood": 0.5, &"dark": 0.5, &"frost": 0.7, &"bone": 0.8},
	"orcs": {&"slash": 1.0, &"pierce": 1.2, &"blunt": 0.8, &"fire": 0.8, &"frost": 1.4, &"poison": 1.3, &"blood": 1.3, &"holy": 1.1, &"water": 1.1},
	"nature": {&"fire": 2.3, &"slash": 1.5, &"blunt": 0.7, &"pierce": 0.6, &"nature": 0.2, &"water": 0.5, &"earth": 0.8, &"holy": 1.5, &"poison": 0.6, &"frost": 1.3, &"blood": 0.4},
	"mire": {&"lightning": 2.0, &"fire": 0.7, &"frost": 1.6, &"water": 0.2, &"slash": 1.2, &"pierce": 1.2, &"poison": 0.6, &"earth": 1.2, &"nature": 1.2},
	"spiders": {&"fire": 1.8, &"blunt": 1.4, &"pierce": 1.0, &"slash": 1.1, &"poison": 0.1, &"frost": 1.5, &"nature": 0.8, &"holy": 1.1},
	"beasts": {&"slash": 1.3, &"pierce": 1.4, &"fire": 1.4, &"blood": 1.5, &"poison": 1.4, &"frost": 0.9, &"nature": 0.6},
}
## what most of a size have in common ("like"): a kind only says what is different
const SIZES := {
	"small": {"max_poise": 14.0, "vulnerable_time": 1.8, "stagger_resistance": 0.4, "interrupt_resistance": 0.9, "knockback": 135.0, "wander_speed": 20.0, "chase_speed": 56.0, "aggro_radius": 125.0, "leash_radius": 340.0, "attack_range": 20.0,
		"body_radius": 5.0, "shadow_width": 14.0, "bar_height": 32.0, "box": [Rect2(-7, -24, 14, 24), Rect2(-8, -24, 16, 24)], "ground": Vector2(6.0, 4.0), "follows": true},
	"man": {"max_poise": 36.0, "vulnerable_time": 2.4, "stagger_resistance": 1.0, "interrupt_resistance": 1.7, "knockback": 70.0, "wander_speed": 18.0, "chase_speed": 50.0, "aggro_radius": 135.0, "leash_radius": 360.0, "attack_range": 28.0,
		"body_radius": 7.0, "shadow_width": 22.0, "bar_height": 46.0, "box": [Rect2(-10, -36, 20, 36), Rect2(-12, -36, 24, 36)], "ground": Vector2(9.0, 5.5), "bulk": 1},
	"big": {"max_poise": 85.0, "poise_resistance": 0.1, "vulnerable_time": 3.2, "stagger_resistance": 3.0, "interrupt_resistance": 5.0, "knockback": 12.0, "cc_resistance": 0.5, "wander_speed": 15.0, "chase_speed": 42.0, "aggro_radius": 140.0, "leash_radius": 360.0,
		"attack_range": 38.0, "body_radius": 11.0, "shadow_width": 42.0, "bar_height": 68.0, "box": [Rect2(-16, -56, 32, 56), Rect2(-21, -56, 42, 56)], "ground": Vector2(17.0, 9.0), "bulk": 1, "leads": true},
	"giant": {"sizes": Vector2.ONE, "skins": Vector2.ZERO, "bulk": 2, "leads": true, "is_boss": true, "armor": 10.0, "max_poise": 260.0, "poise_resistance": 0.2, "vulnerable_time": 5.0, "stagger_resistance": 9.0, "interrupt_resistance": 9.0, "knockback": 0.0, "cc_resistance": 0.95,
		"wander_speed": 24.0, "chase_speed": 46.0, "aggro_radius": 260.0, "leash_radius": 460.0, "attack_range": 80.0, "body_radius": 22.0, "shadow_width": 96.0, "bar_height": 180.0,
		"box": [Rect2(-28, -150, 56, 150), Rect2(-36, -150, 72, 150)], "ground": Vector2(30.0, 15.0)},
}
const NEW_ITEMS := {
	"old_bone": ["Old Bone", "A dead man had it. He has two hundred more."],
	"grave_iron": ["Grave Iron", "Old iron from a dead man's hand. It is cold, even by the fire."],
	"ghost_dust": ["Ghost Dust", "Pale dust. In the dark it moves a little, and nobody is touching it."],
	"broken_oath": ["Broken Oath", "A piece of the Forgotten Knight's breastplate. The blue light in the crack is still alive."],
	"venom_gland": ["Venom Gland", "Soft and full of spider venom. Don't sit on it."],
	"chitin_plate": ["Chitin Plate", "A plate from a big spider's back. Light as wood, hard as iron."],
	"brood_fang": ["Broodmother's Fang", "As long as your arm. It is still dripping."],
	"foul_spore": ["Foul Spore", "It smells sweet and wrong. Keep it away from your garden."],
	"weeping_sap": ["Weeping Sap", "Sap from a sick tree. It is warm, and it runs slowly toward you."],
	"treant_heart": ["Treant's Heart", "The heart of a very old tree. It beats once an hour."],
	"bear_pelt": ["Bear Pelt", "Thick, heavy and warm. The bear thought so, too."],
	"bear_claw": ["Bear Claw", "One of ten. You met the other nine."],
	"alpha_fang": ["Alpha's Fang", "The pack followed this tooth. Now it hangs on a string."],
	"orc_iron": ["Orc Iron", "Black, heavy, and beaten well. Orcs do few things well. This is one."],
	"troll_blood": ["Troll Blood", "Shake the glass. In a while it is still again, and there is a little more of it."],
	"ogre_tooth": ["Ogre Tooth", "There is a hole in it. He had a bad tooth. Maybe that is why he was angry."],
	"overlord_crown": ["Overlord's Crown", "Every spike is for a clan that he beat."],
	"hobgoblin_badge": ["Captain's Badge", "A goblin face on old bronze. A captain wore it and was very proud."],
	"mire_scale": ["Mire Scale", "It shines like deep water. It never gets dry."],
	"leech_gland": ["Leech Gland", "Blood that stays thin for years. Healers pay well and don't say why."],
	"shell_plate": ["Shell Plate", "A piece of a shell as old as the river. Moss grows on it."],
	"bog_pearl": ["Bog Pearl", "The swamp makes one in a hundred years. There is something dark in the middle."],
	"drowned_crown": ["Drowned Crown", "The gold is still good. The king was not."],
	"blood_shard": ["Blood Shard", "Some monsters are stronger than they should be. This was in one of them."],
}
## file -> everything of it
var KINDS := {
	"goblin_scout": {"of": "goblins", "display_name": "Goblin Scout", "body": "special", "stance": "scout", "carries": "grunt", "carries_long": 11.0, "rows": [0], "book_order": 27,
		"sizes": Vector2(0.90, 1.0), "skins": Vector2(-0.02, 0.05), "pitch": 1.25, "follows": true, "max_health": 15.0, "max_poise": 10.0, "vulnerable_time": 1.8, "stagger_resistance": 0.3, "interrupt_resistance": 0.8, "knockback": 145.0,
		"wander_speed": 30.0, "chase_speed": 70.0, "aggro_radius": 190.0, "leash_radius": 420.0, "attack_range": 20.0, "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 30.0,
		"box": [Rect2(-7, -23, 14, 23), Rect2(-8, -23, 16, 23)], "ground": Vector2(6.0, 4.0), "elements": {},
		"kind": "Goblin", "habitat": "Ahead of the others", "lore": "He runs in front and looks. He wears a wolf so that the wolves think he is one. So far only one wolf believed it.",
		"advice": "Stop him before he blows the horn. When he does, more goblins come, and they come running.",
		"moves": [
			{"id": &"horn", "kind": MonsterMove.Kind.CALL, "clip": "horn", "count": 3, "to_range": 300.0, "from_range": 40.0, "cooldown": 45.0, "weight": 12.0, "rest": 0.8, "calls": "goblin_grunt"},
			{"id": &"chop", "kind": S, "clip": "chop", "speed": 1.15, "damage": 4.0, "reach": 26.0, "width": 100.0, "to_range": 25.0, "cooldown": 1.0, "rest": 1.1, "lunge": 90.0},
			{"id": &"hop", "kind": MonsterMove.Kind.HOP, "clip": "hop", "to_range": 30.0, "cooldown": 5.0, "weight": 1.5, "rest": 0.6}],
		"drops": [["goblin_tooth", 0.5, 1, 1], ["coin", 0.6, 2, 5], ["wolf_pelt", 0.35, 1, 1], ["wolf_fang", 0.25, 1, 2]]},
	"goblin_shieldbearer": {"of": "goblins", "display_name": "Goblin Shieldbearer", "body": "special", "stance": "shieldbearer", "carries": "grunt", "carries_long": 11.0, "shields": "old_shield", "rows": [1], "book_order": 28,
		"sizes": Vector2(1.04, 1.14), "skins": Vector2(-0.03, 0.03), "pitch": 0.85, "guard": 0.88, "max_health": 46.0, "armor": 6.0, "max_poise": 46.0, "poise_resistance": 0.1, "vulnerable_time": 2.6, "stagger_resistance": 1.4, "interrupt_resistance": 2.0, "knockback": 55.0,
		"wander_speed": 16.0, "chase_speed": 40.0, "aggro_radius": 125.0, "leash_radius": 340.0, "attack_range": 22.0, "body_radius": 6.0, "shadow_width": 18.0, "bar_height": 34.0,
		"box": [Rect2(-9, -26, 18, 26), Rect2(-10, -26, 20, 26)], "ground": Vector2(8.0, 5.0), "elements": {&"slash": 0.9, &"pierce": 0.9, &"blunt": 1.4},
		"kind": "Goblin", "habitat": "Camps and war bands", "lore": "He found a knight's shield, and he sleeps under it. The others stand behind him, and he likes that.",
		"advice": "From the front you hit only the shield. One heavy blow opens it. Or walk around him: he turns slowly.",
		"moves": [
			{"id": &"shove", "kind": S, "clip": "shove", "damage": 6.0, "reach": 26.0, "width": 90.0, "to_range": 26.0, "cooldown": 2.6, "rest": 1.2, "lunge": 150.0, "shake": 0.6, "next": [&"chop"], "next_chance": 0.5},
			{"id": &"chop", "kind": S, "clip": "chop", "speed": 0.95, "damage": 7.0, "reach": 27.0, "width": 100.0, "to_range": 25.0, "cooldown": 1.2, "rest": 1.4, "lunge": 70.0}],
		"drops": [["crude_iron", 0.7, 1, 2], ["goblin_tooth", 0.5, 1, 1], ["coin", 0.7, 3, 6], ["leather", 0.25, 1, 1]]},
	"goblin_assassin": {"of": "goblins", "display_name": "Goblin Assassin", "body": "special", "stance": "assassin", "carries": "grunt", "carries_long": 11.0, "rows": [2], "book_order": 29,
		"sizes": Vector2(0.96, 1.04), "skins": Vector2(-0.02, 0.02), "pitch": 1.1, "max_health": 28.0, "max_poise": 18.0, "vulnerable_time": 2.0, "stagger_resistance": 0.6, "interrupt_resistance": 1.0, "knockback": 130.0,
		"wander_speed": 26.0, "chase_speed": 78.0, "aggro_radius": 150.0, "leash_radius": 420.0, "attack_range": 22.0, "keeps_off": Vector2.ZERO, "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 30.0,
		"box": [Rect2(-7, -23, 14, 23), Rect2(-8, -23, 16, 23)], "ground": Vector2(6.0, 4.0), "elements": {&"holy": 1.4},
		"kind": "Goblin", "habitat": "Far from the town, by night most of all", "lore": "He doesn't talk, and the others don't talk to him. He is paid for every man. Nobody has seen what he buys.",
		"advice": "He waits until you look at somebody else. Then he is behind you, with three quick cuts and poison on them. He can't take much himself.",
		"moves": [
			{"id": &"flurry", "kind": S, "clip": "flurry", "damage": 4.5, "poison": 4.0, "reach": 26.0, "width": 100.0, "to_range": 26.0, "cooldown": 2.0, "rest": 1.5, "lunge": 70.0, "next": [&"hop"], "next_chance": 0.7},
			{"id": &"vanish", "kind": MonsterMove.Kind.GLIDE, "clip": "leap", "tone": &"earth", "damage": 6.0, "poison": 5.0, "reach": 130.0, "width": 18.0, "from_range": 50.0, "to_range": 135.0, "cooldown": 7.0, "weight": 1.6, "rest": 1.0},
			{"id": &"hop", "kind": MonsterMove.Kind.HOP, "clip": "hop", "to_range": 30.0, "cooldown": 4.0, "weight": 0.6, "rest": 0.8}],
		"drops": [["goblin_tooth", 0.5, 1, 1], ["toxic_silk", 0.3, 1, 1], ["venom_gland", 0.25, 1, 1], ["coin", 0.9, 4, 10], ["dusk_shard", 0.1, 1, 1]]},
	"skeleton": {"of": "dead", "display_name": "Restless Skeleton", "body": "skeleton", "stance": "skeleton", "carries": "old_sword", "carries_long": 14.0, "shields": "old_shield", "shield_chance": 40, "book_order": 31,
		"sizes": Vector2(0.96, 1.08), "wakes_again": true, "follows": true, "rises": true, "sounds": "bone", "bleeds": &"bone", "max_health": 22.0, "max_poise": 16.0, "vulnerable_time": 1.8, "stagger_resistance": 0.5, "interrupt_resistance": 1.0, "knockback": 130.0,
		"wander_speed": 17.0, "chase_speed": 52.0, "aggro_radius": 125.0, "leash_radius": 340.0, "attack_range": 22.0, "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 32.0,
		"box": [Rect2(-7, -26, 14, 26), Rect2(-9, -26, 18, 26)], "ground": Vector2(6.0, 4.0), "elements": {},
		"kind": "Undead", "habitat": "Old graves and battlefields", "lore": "He lay down to rest a long time ago. Something woke him, and he is not happy about it. He still knows how to hold a sword.",
		"advice": "Hit him with something heavy: bones break. Sharp points go through between his ribs. If a sorcerer stands near, he gets up again.",
		"moves": [
			{"id": &"chop", "kind": S, "clip": "chop", "damage": 6.0, "reach": 29.0, "width": 100.0, "to_range": 27.0, "cooldown": 1.0, "rest": 1.2, "lunge": 85.0},
			{"id": &"slashes", "kind": S, "clip": "slashes", "damage": 5.0, "reach": 29.0, "width": 120.0, "to_range": 30.0, "cooldown": 6.0, "weight": 0.8, "rest": 1.5, "lunge": 80.0}],
		"drops": [["old_bone", 0.7, 1, 2], ["coin", 0.4, 1, 3], ["grave_iron", 0.18, 1, 1]]},
	"skeleton_archer": {"of": "dead", "display_name": "Skeleton Archer", "body": "skeleton", "stance": "bone_archer", "carries": "old_bow", "carries_long": 11.0, "book_order": 32,
		"sizes": Vector2(0.94, 1.05), "wakes_again": true, "follows": true, "rises": true, "sounds": "bone", "pitch": 1.1, "bleeds": &"bone", "max_health": 16.0, "max_poise": 12.0, "vulnerable_time": 1.8, "stagger_resistance": 0.3, "interrupt_resistance": 0.8, "knockback": 140.0,
		"wander_speed": 17.0, "chase_speed": 48.0, "aggro_radius": 170.0, "leash_radius": 360.0, "attack_range": 120.0, "keeps_off": Vector2(80, 165), "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 32.0,
		"box": [Rect2(-7, -26, 14, 26), Rect2(-9, -26, 18, 26)], "ground": Vector2(6.0, 4.0), "elements": {},
		"kind": "Undead", "habitat": "Behind the others", "lore": "He has no eyes, and he shoots better than you. Nobody knows how. He doesn't blink, that may be it.",
		"advice": "He never gets tired, but he is slow. Go round a tree and come at him from the side. When he draws longer, two arrows come, one after the other.",
		"moves": [
			{"id": &"shoot", "kind": SHOT, "clip": "shoot", "speed": 0.92, "damage": 7.0, "from_range": 44.0, "to_range": 215.0, "cooldown": 1.4, "rest": 1.5, "shot_speed": 215.0},
			{"id": &"cold_arrow", "kind": SHOT, "clip": "shoot", "speed": 0.62, "damage": 8.0, "count": 2, "spread": 9.0, "from_range": 60.0, "to_range": 200.0, "cooldown": 9.0, "rest": 1.7, "shot_speed": 215.0},
			{"id": &"hop", "kind": MonsterMove.Kind.HOP, "clip": "hop", "to_range": 30.0, "cooldown": 6.0, "weight": 3.0, "rest": 0.6}],
		"drops": [["old_bone", 0.6, 1, 2], ["coin", 0.4, 1, 3], ["sticks", 0.4, 1, 3], ["spider_silk", 0.12, 1, 1]]},
	"rotting_corpse": {"of": "dead", "display_name": "Rotting Corpse", "body": "corpse", "stance": "corpse", "carries": "-", "book_order": 33,
		"sizes": Vector2(0.92, 1.08), "bulk": 1, "rises": true, "sounds": "corpse", "bleeds": &"rot", "bursts": 27.0, "max_health": 70.0, "max_poise": 40.0, "vulnerable_time": 2.6, "stagger_resistance": 1.6, "interrupt_resistance": 2.4, "knockback": 45.0,
		"damage": 7.0, "wander_speed": 11.0, "chase_speed": 27.0, "aggro_radius": 115.0, "leash_radius": 300.0, "attack_range": 26.0, "body_radius": 8.0, "shadow_width": 26.0, "bar_height": 40.0,
		"box": [Rect2(-10, -32, 20, 32), Rect2(-12, -32, 24, 32)], "ground": Vector2(10.0, 6.0), "elements": {&"blunt": 0.9, &"slash": 1.4, &"pierce": 0.7, &"fire": 1.8},
		"kind": "Undead", "habitat": "Wet graves", "lore": "He was a big man, and he was buried in a wet place. Now he is bigger. You smell him long before you see him.",
		"advice": "He is slow: walk away from him and he never gets you. Don't stand beside him when he falls. He bursts. Fire is best.",
		"moves": [
			{"id": &"grab", "kind": S, "clip": "grab", "damage": 12.0, "reach": 32.0, "width": 90.0, "to_range": 30.0, "cooldown": 1.6, "rest": 1.4, "lunge": 70.0, "shake": 0.8},
			{"id": &"spew", "kind": MonsterMove.Kind.CLOUD, "clip": "spew", "damage": 5.0, "reach": 40.0, "width": 26.0, "late": 5.0, "tone": &"venom", "from_range": 20.0, "to_range": 72.0, "cooldown": 9.0, "weight": 1.2, "rest": 1.5}],
		"drops": [["old_bone", 0.5, 1, 2], ["coin", 0.5, 1, 4], ["root_fiber", 0.3, 1, 2], ["toxic_silk", 0.06, 1, 1]]},
	"skeleton_knight": {"of": "dead", "display_name": "Skeleton Knight", "body": "dknight", "stance": "dknight", "carries": "great", "carries_long": 27.0, "book_order": 34,
		"sizes": Vector2(0.98, 1.08), "bulk": 1, "leads": true, "rises": true, "sounds": "bone", "pitch": 0.7, "bleeds": &"bone", "max_health": 135.0, "armor": 9.0, "max_poise": 80.0, "poise_resistance": 0.1, "vulnerable_time": 3.0, "stagger_resistance": 2.6, "interrupt_resistance": 4.0, "knockback": 22.0, "cc_resistance": 0.4,
		"wander_speed": 15.0, "chase_speed": 42.0, "aggro_radius": 135.0, "leash_radius": 360.0, "attack_range": 34.0, "body_radius": 8.0, "shadow_width": 26.0, "bar_height": 46.0,
		"box": [Rect2(-11, -35, 22, 35), Rect2(-13, -35, 26, 35)], "ground": Vector2(11.0, 6.5), "elements": {&"blunt": 1.3, &"slash": 0.7, &"pierce": 0.6, &"lightning": 1.3},
		"kind": "Undead", "habitat": "Where knights were buried", "lore": "He swore to serve until death. Nobody told him that he may stop now. His sword is older than your town.",
		"advice": "Two swings, then often a third one straight at you: don't step in after the second. His armor stops blades. When he lifts his sword high, more come out of the ground.",
		"moves": [
			{"id": &"cleave", "kind": S, "clip": "cleave", "speed": 0.95, "damage": 13.0, "reach": 46.0, "width": 170.0, "to_range": 42.0, "cooldown": 1.4, "rest": 1.2, "lunge": 80.0, "next": [&"backhand"], "next_chance": 0.7, "shake": 0.6},
			{"id": &"backhand", "kind": S, "clip": "backhand", "damage": 13.0, "reach": 46.0, "width": 170.0, "to_range": 54.0, "only_next": true, "rest": 1.3, "lunge": 95.0, "next": [&"pierce"], "next_chance": 0.5, "shake": 0.6},
			{"id": &"pierce", "kind": L, "clip": "pierce", "damage": 15.0, "reach": 66.0, "width": 7.0, "from_range": 30.0, "to_range": 70.0, "cooldown": 6.0, "rest": 1.5, "lunge": 150.0, "sign": true, "tone": &"grave"},
			{"id": &"salute", "kind": MonsterMove.Kind.CALL, "clip": "salute", "count": 2, "to_range": 260.0, "below": 0.6, "cooldown": 40.0, "weight": 6.0, "rest": 0.6, "calls": "skeleton"}],
		"drops": [["grave_iron", 1.0, 1, 3], ["old_bone", 0.8, 1, 3], ["coin", 1.0, 6, 14], ["iron_ingot", 0.35, 1, 1]]},
	"necromancer": {"of": "dead", "display_name": "Necromancer", "body": "necro", "stance": "necro", "carries": "dark_staff", "carries_long": 15.0, "book_order": 35,
		"sizes": Vector2(0.98, 1.06), "bulk": 1, "leads": true, "sounds": "necro", "bleeds": &"blood", "max_health": 58.0, "max_poise": 30.0, "vulnerable_time": 2.6, "stagger_resistance": 1.0, "interrupt_resistance": 1.4, "knockback": 90.0,
		"wander_speed": 14.0, "chase_speed": 40.0, "aggro_radius": 175.0, "leash_radius": 340.0, "attack_range": 120.0, "keeps_off": Vector2(92, 160), "body_radius": 5.5, "shadow_width": 18.0, "bar_height": 42.0,
		"box": [Rect2(-8, -30, 16, 30), Rect2(-9, -30, 18, 30)], "ground": Vector2(7.0, 4.5), "elements": {&"blunt": 1.1, &"slash": 1.3, &"pierce": 1.3, &"dark": 0.3, &"blood": 1.3, &"poison": 1.0},
		"kind": "Man", "habitat": "Old graveyards, with company", "lore": "He is alive. He only likes the dead better: they come when he calls, and they never talk back.",
		"advice": "Kill him first, or the others never end. When his hands go up, they climb out of the ground. Violet lines on the ground: bones come up there.",
		"moves": [
			{"id": &"bolt", "kind": SHOT, "clip": "bolt", "shot": &"fire", "tone": &"violet", "damage": 9.0, "from_range": 30.0, "to_range": 210.0, "cooldown": 1.8, "rest": 1.2, "shot_speed": 130.0},
			{"id": &"bones", "kind": MonsterMove.Kind.RIFT, "clip": "plant", "tone": &"violet", "damage": 13.0, "count": 3, "spread": 24.0, "reach": 150.0, "width": 9.0, "late": 0.85, "to_range": 160.0, "cooldown": 7.0, "weight": 1.3, "rest": 1.3},
			{"id": &"raise", "kind": MonsterMove.Kind.RAISE, "clip": "pray", "speed": 0.9, "count": 3, "reach": 170.0, "to_range": 280.0, "cooldown": 14.0, "weight": 5.0, "rest": 1.0, "calls": "skeleton"},
			{"id": &"mend", "kind": MonsterMove.Kind.MEND, "clip": "pray", "damage": 22.0, "reach": 150.0, "to_range": 280.0, "cooldown": 11.0, "weight": 1.5, "rest": 0.8}],
		"drops": [["ghost_dust", 0.8, 1, 2], ["witch_ember", 0.35, 1, 1], ["coin", 1.0, 5, 12], ["dusk_shard", 0.15, 1, 1]]},
	"forest_wraith": {"of": "dead", "display_name": "Forest Wraith", "body": "wraith", "stance": "wraith", "carries": "scythe", "carries_long": 17.0, "book_order": 36,
		"sizes": Vector2(0.96, 1.08), "bulk": 1, "ghost": true, "sounds": "wraith", "bleeds": &"light", "max_health": 52.0, "max_poise": 26.0, "vulnerable_time": 2.4, "stagger_resistance": 1.0, "interrupt_resistance": 1.6, "knockback": 70.0,
		"wander_speed": 20.0, "chase_speed": 58.0, "aggro_radius": 150.0, "leash_radius": 380.0, "attack_range": 34.0, "body_radius": 6.0, "shadow_width": 16.0, "bar_height": 46.0,
		"box": [Rect2(-9, -36, 18, 34), Rect2(-10, -36, 20, 34)], "ground": Vector2(7.0, 5.0), "elements": {&"blunt": 0.6, &"slash": 0.7, &"pierce": 0.5, &"holy": 2.2, &"fire": 1.5, &"lightning": 1.4, &"wind": 1.3, &"frost": 0.2, &"earth": 0.6, &"bone": 0.6},
		"kind": "Undead", "habitat": "Deep woods, by night and in fog", "lore": "Somebody who lost the way home, a very long time ago. It is still looking. It thinks that you know the way.",
		"advice": "Iron goes through it like through smoke: use an element, fire or holy light. When it bends back, it will be beside you in a moment. Its cold makes you slow.",
		"moves": [
			{"id": &"reap", "kind": S, "clip": "reap", "damage": 11.0, "chill": 2.0, "reach": 42.0, "width": 180.0, "to_range": 38.0, "cooldown": 1.8, "rest": 1.3, "lunge": 70.0},
			{"id": &"glide", "kind": MonsterMove.Kind.GLIDE, "clip": "glide", "damage": 9.0, "chill": 2.5, "tone": &"grave", "reach": 170.0, "width": 24.0, "from_range": 56.0, "to_range": 180.0, "cooldown": 6.0, "weight": 1.6, "rest": 1.4},
			{"id": &"wail", "kind": R, "clip": "wail", "damage": 8.0, "chill": 4.0, "tone": &"grave", "reach": 1.0, "width": 52.0, "to_range": 60.0, "cooldown": 9.0, "weight": 1.2, "rest": 1.6, "sign": true}],
		"drops": [["ghost_dust", 0.9, 1, 2], ["wisp_essence", 0.3, 1, 1], ["dusk_shard", 0.2, 1, 1]]},
	"forgotten_knight": {"of": "dead", "display_name": "The Forgotten Knight", "body": "forgotten", "stance": "forgotten", "carries": "giant_sword", "carries_long": 100.0, "book_order": 60, "brain": "res://game/monsters/bosses/forgotten_knight.gd",
		"sizes": Vector2(1.0, 1.0), "skins": Vector2.ZERO, "bulk": 2, "leads": true, "is_boss": true, "sounds": "giant", "bleeds": &"bone", "max_health": 1500.0, "armor": 12.0, "max_poise": 260.0, "poise_resistance": 0.2, "vulnerable_time": 5.0, "stagger_resistance": 9.0, "interrupt_resistance": 9.0, "knockback": 0.0, "cc_resistance": 0.95,
		"wander_speed": 24.0, "chase_speed": 44.0, "aggro_radius": 260.0, "leash_radius": 460.0, "attack_range": 80.0, "body_radius": 22.0, "shadow_width": 96.0, "bar_height": 180.0,
		"box": [Rect2(-26, -150, 52, 150), Rect2(-34, -150, 68, 150)], "ground": Vector2(30.0, 15.0), "elements": {&"blunt": 1.25, &"slash": 0.85, &"pierce": 0.7, &"lightning": 1.3, &"holy": 1.7},
		"kind": "Undead", "habitat": "The old graveyard", "lore": "A king told him: stand here until I come back. The king never came back. That was three hundred years ago. He grew with the trees, and he is still standing there.",
		"advice": "When he swings, go in under the sword, not away from it. After the great blow his sword is stuck in the ground: that is your time. When the bell tolls, stand in the gap or dash through the ring. Blunt weapons and holy light hurt him most.",
		"moves": [
			{"id": &"mow", "kind": S, "clip": "mow", "damage": 20.0, "reach": 128.0, "width": 200.0, "to_range": 118.0, "cooldown": 3.0, "rest": 1.0, "lunge": 90.0, "next": [&"unmow"], "next_chance": 0.7, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"unmow", "kind": S, "clip": "unmow", "damage": 20.0, "reach": 128.0, "width": 200.0, "to_range": 150.0, "only_next": true, "rest": 1.2, "lunge": 120.0, "next": [&"stomp", &"fell"], "next_chance": 0.5, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"fell", "kind": L, "clip": "fell", "damage": 34.0, "reach": 205.0, "width": 15.0, "to_range": 180.0, "cooldown": 9.0, "weight": 1.3, "rest": 0.8, "push": 220.0, "shake": 5.0, "sign": true, "tone": &"grave"},
			{"id": &"stomp", "kind": R, "clip": "stomp", "damage": 18.0, "reach": 26.0, "width": 60.0, "to_range": 70.0, "cooldown": 6.0, "weight": 1.6, "rest": 0.9, "push": 240.0, "shake": 4.0, "sign": true, "tone": &"earth"},
			{"id": &"drive", "kind": L, "clip": "drive", "damage": 26.0, "reach": 185.0, "width": 13.0, "from_range": 70.0, "to_range": 230.0, "cooldown": 8.0, "weight": 1.4, "rest": 1.4, "lunge": 330.0, "push": 200.0, "shake": 2.4, "sign": true, "tone": &"grave"},
			{"id": &"graves", "kind": MonsterMove.Kind.GROUND, "clip": "summon", "damage": 18.0, "width": 22.0, "count": 5, "late": 1.05, "tone": &"grave", "from_range": 60.0, "to_range": 420.0, "cooldown": 13.0, "weight": 1.4, "rest": 1.0, "shake": 1.0},
			{"id": &"toll", "kind": R, "clip": "toll", "damage": 24.0, "reach": 0.0, "width": 260.0, "to_range": 420.0, "below": 0.66, "cooldown": 30.0, "weight": 9.0, "rest": 1.6, "tone": &"grave", "push": 120.0, "shake": 3.0},
			{"id": &"judge", "kind": MonsterMove.Kind.LEAP, "clip": "judge", "damage": 36.0, "reach": 260.0, "width": 58.0, "from_range": 20.0, "to_range": 300.0, "below": 0.33, "cooldown": 11.0, "weight": 3.0, "rest": 1.0, "push": 260.0, "shake": 6.0, "sign": true, "tone": &"grave"}],
		"drops": [["broken_oath", 1.0, 1, 1], ["grave_iron", 1.0, 6, 10], ["ghost_dust", 1.0, 3, 5], ["old_bone", 1.0, 4, 8], ["coin", 1.0, 80, 120], ["iron_ingot", 1.0, 3, 6]]},
	"orc_warrior": {"of": "orcs", "like": "man", "display_name": "Orc Warrior", "book_order": 51, "max_health": 78.0, "kind": "Orc", "habitat": "Far from the town, in war bands", "body": "orc", "stance": "orc", "carries": "orc_arm", "carries_long": 16.0, "shields": "orc_shield", "shield_chance": 25, "sizes": Vector2(0.95, 1.06), "skins": Vector2(-0.01, 0.02), "armor": 5.0, "sounds": "orc", "damage": 13.0,
		"lore": "He learned to fight before he learned to talk. He is still not good at talking.",
		"advice": "Three hits kill you, so don't take one. He swings twice when you stay close. After the second swing he is open.",
		"moves": [
			{"id": &"chop", "kind": S, "clip": "chop", "damage": 13.0, "reach": 34.0, "width": 110.0, "to_range": 32.0, "cooldown": 1.2, "rest": 1.2, "lunge": 90.0, "shake": 0.4},
			{"id": &"slashes", "kind": S, "clip": "slashes", "damage": 11.0, "reach": 34.0, "width": 130.0, "to_range": 36.0, "cooldown": 5.0, "weight": 0.9, "rest": 1.5, "lunge": 95.0, "shake": 0.4}],
		"drops": [["orc_iron", 0.6, 1, 2], ["coin", 0.8, 4, 9], ["leather", 0.35, 1, 2], ["boar_tusk", 0.2, 1, 1]]},
	"orc_berserker": {"of": "orcs", "like": "man", "display_name": "Orc Berserker", "book_order": 52, "max_health": 96.0, "kind": "Orc", "habitat": "In front of every war band", "body": "orcspecial", "stance": "berserker", "carries": "orc_great", "carries_long": 30.0, "rows": [0], "sizes": Vector2(1.0, 1.08), "skins": Vector2(-0.01, 0.02), "chase_speed": 58.0, "attack_range": 34.0, "sounds": "orc", "pitch": 0.92,
		"lore": "The red hands on his chest are his own. He puts a new one there after every fight he wins.",
		"advice": "He gets faster the more you hurt him. When he jumps, go to the side. When he spins, wait: he is dizzy after it.",
		"moves": [
			{"id": &"cleave", "kind": S, "clip": "cleave", "damage": 15.0, "reach": 46.0, "width": 175.0, "to_range": 42.0, "cooldown": 1.2, "rest": 1.0, "lunge": 100.0, "next": [&"backhand"], "next_chance": 0.7, "shake": 0.6, "speed": 1.1},
			{"id": &"backhand", "kind": S, "clip": "backhand", "damage": 15.0, "reach": 46.0, "width": 175.0, "to_range": 54.0, "only_next": true, "rest": 1.2, "lunge": 110.0, "shake": 0.6, "speed": 1.1},
			{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 18.0, "reach": 150.0, "width": 30.0, "from_range": 60.0, "to_range": 165.0, "cooldown": 8.0, "weight": 1.5, "rest": 1.5, "shake": 2.2, "sign": true, "tone": &"ember"},
			{"id": &"whirl", "kind": MonsterMove.Kind.SPIN, "clip": "cleave", "damage": 11.0, "speed": 0.7, "reach": 44.0, "late": 2.0, "to_range": 70.0, "below": 0.5, "cooldown": 12.0, "weight": 2.0, "rest": 2.4}],
		"drops": [["orc_iron", 0.6, 1, 3], ["coin", 0.8, 5, 10], ["wolf_pelt", 0.3, 1, 1], ["blood_shard", 0.05, 1, 1]]},
	"orc_shieldguard": {"of": "orcs", "like": "man", "display_name": "Orc Shieldguard", "book_order": 53, "max_health": 120.0, "kind": "Orc", "habitat": "War camps, before the shaman", "body": "orcspecial", "stance": "shieldguard", "carries": "orc_arm", "carries_long": 16.0, "shields": "orc_shield", "rows": [1], "sizes": Vector2(1.0, 1.08), "armor": 12.0, "guard": 0.9, "chase_speed": 36.0, "knockback": 30.0, "sounds": "orc", "pitch": 0.85, "elements": {&"blunt": 1.3, &"slash": 0.7, &"pierce": 0.8, &"lightning": 1.4},
		"lore": "The others call him the door. He doesn't mind. Nobody goes through this door.",
		"advice": "Blades do nothing to his shield. Hit it with something heavy, or let him shove and miss, and go round him.",
		"moves": [
			{"id": &"shove", "kind": S, "clip": "shove", "damage": 12.0, "reach": 30.0, "width": 100.0, "to_range": 30.0, "cooldown": 2.6, "rest": 1.2, "lunge": 160.0, "shake": 0.8, "next": [&"chop"], "next_chance": 0.6},
			{"id": &"chop", "kind": S, "clip": "chop", "damage": 13.0, "reach": 34.0, "width": 100.0, "to_range": 32.0, "cooldown": 1.4, "rest": 1.5, "lunge": 70.0, "shake": 0.4}],
		"drops": [["orc_iron", 0.9, 2, 3], ["coin", 0.8, 4, 9], ["iron_ingot", 0.3, 1, 1]]},
	"orc_shaman": {"of": "orcs", "like": "man", "display_name": "Orc Shaman", "book_order": 54, "max_health": 72.0, "kind": "Orc", "habitat": "Behind the war band", "body": "orcspecial", "stance": "orc_shaman", "carries": "wild_staff", "carries_long": 17.0, "arms": [0], "rows": [2], "sizes": Vector2(0.96, 1.04), "keeps_off": Vector2(88, 155), "attack_range": 120.0, "leads": true, "sounds": "orc", "pitch": 1.1,
		"lore": "He says the storm talks to him. The storm says the same thing every time: hit that one.",
		"advice": "Circles of pale light on the ground: lightning comes down there. He heals the others when you look away. Go for him early.",
		"moves": [
			{"id": &"bolt", "kind": SHOT, "clip": "bolt", "damage": 11.0, "shot": &"fire", "tone": &"storm", "from_range": 30.0, "to_range": 210.0, "cooldown": 1.8, "rest": 1.2, "shot_speed": 165.0},
			{"id": &"storm", "kind": MonsterMove.Kind.GROUND, "clip": "plant", "damage": 15.0, "width": 24.0, "count": 3, "late": 0.85, "tone": &"storm", "to_range": 230.0, "cooldown": 7.0, "weight": 1.4, "rest": 1.3, "shake": 0.6},
			{"id": &"mend", "kind": MonsterMove.Kind.MEND, "clip": "pray", "damage": 30.0, "reach": 150.0, "to_range": 280.0, "cooldown": 10.0, "weight": 2.2, "rest": 0.8}],
		"drops": [["witch_ember", 0.3, 1, 1], ["bear_claw", 0.3, 1, 2], ["coin", 0.9, 6, 14], ["dusk_shard", 0.12, 1, 1]]},
	"ogre": {"of": "orcs", "like": "big", "display_name": "Ogre", "book_order": 55, "max_health": 235.0, "kind": "Ogre", "habitat": "Orc camps, and wherever there is food", "body": "ogre", "stance": "ogre", "carries": "wild_club", "carries_long": 37.0, "arms": [0, 2], "sizes": Vector2(0.94, 1.06), "skins": Vector2(-0.01, 0.03), "sounds": "ogre",
		"lore": "He isn't an orc, and he isn't angry. He is hungry. For you it makes no difference.",
		"advice": "Red circles: the club comes down there. He throws rocks at whoever stands far off. He is slow to turn: stay behind him.",
		"moves": [
			{"id": &"sweep", "kind": S, "clip": "sweep", "damage": 18.0, "reach": 66.0, "width": 190.0, "to_range": 58.0, "cooldown": 2.4, "rest": 1.1, "lunge": 60.0, "next": [&"slam"], "next_chance": 0.4, "shake": 1.0},
			{"id": &"slam", "kind": R, "clip": "slam", "damage": 24.0, "reach": 46.0, "width": 38.0, "to_range": 70.0, "cooldown": 4.5, "rest": 1.6, "shake": 3.2, "sign": true, "speed": 0.9},
			{"id": &"rock", "kind": MonsterMove.Kind.GROUND, "clip": "hurl", "damage": 18.0, "width": 26.0, "count": 1, "late": 0.55, "tone": &"earth", "from_range": 90.0, "to_range": 240.0, "cooldown": 7.0, "weight": 1.4, "rest": 1.3, "shake": 1.0}],
		"drops": [["ogre_tooth", 0.8, 1, 2], ["boar_meat", 0.6, 1, 3], ["coin", 0.9, 8, 18], ["orc_iron", 0.5, 1, 2]]},
	"forest_troll": {"of": "orcs", "like": "big", "display_name": "Forest Troll", "book_order": 56, "max_health": 300.0, "kind": "Troll", "habitat": "Old, wet parts of the deep forest", "body": "troll", "stance": "troll", "carries": "-", "sizes": Vector2(0.98, 1.08), "skins": Vector2(-0.02, 0.03), "regrows": 0.012, "sounds": "troll", "bleeds": &"troll", "elements": {&"fire": 2.0, &"blunt": 0.7, &"slash": 0.9, &"frost": 1.1},
		"lore": "Cut him, and it closes. Cut him again, and he laughs. The moss on his back is older than you are.",
		"advice": "His wounds close by themselves. Fire stops that for a while. Don't let him rest.",
		"moves": [
			{"id": &"claws", "kind": S, "clip": "claws", "damage": 17.0, "reach": 62.0, "width": 170.0, "to_range": 56.0, "cooldown": 1.8, "rest": 1.2, "lunge": 90.0, "shake": 0.9},
			{"id": &"grab", "kind": R, "clip": "grab", "damage": 24.0, "reach": 40.0, "width": 34.0, "to_range": 62.0, "cooldown": 5.0, "rest": 1.5, "shake": 2.6, "sign": true},
			{"id": &"charge", "kind": MonsterMove.Kind.CHARGE, "clip": "bellow", "damage": 22.0, "reach": 230.0, "width": 16.0, "from_range": 80.0, "to_range": 240.0, "cooldown": 10.0, "weight": 1.5, "rest": 1.7, "sign": true},
			{"id": &"rock", "kind": MonsterMove.Kind.GROUND, "clip": "hurl", "damage": 18.0, "width": 26.0, "count": 1, "late": 0.55, "tone": &"earth", "from_range": 100.0, "to_range": 240.0, "cooldown": 9.0, "rest": 1.3, "shake": 1.0}],
		"drops": [["troll_blood", 1.0, 1, 2], ["heartwood", 0.5, 1, 2], ["coin", 0.9, 10, 20], ["amber_bark", 0.3, 1, 1]]},
	"orc_overlord": {"of": "orcs", "like": "giant", "display_name": "The Orc Overlord", "book_order": 63, "max_health": 1900.0, "kind": "Orc", "habitat": "The great war camp, far out", "body": "overlord", "stance": "overlord", "carries": "giant_axe", "carries_long": 100.0, "sounds": "overlord", "brain": "res://game/monsters/bosses/orc_overlord.gd", "elements": {&"frost": 1.5},
		"lore": "Every clan had a chief. Now every clan has him. The plates on his chest were knights once, and he remembers all their names.",
		"advice": "Go in under the axe. When the drums begin, look for the gap in the fire. After he spins or leaps he has to breathe: hit him then. Cold hurts him.",
		"moves": [
			{"id": &"mow", "kind": S, "clip": "mow", "damage": 22.0, "reach": 126.0, "width": 200.0, "to_range": 116.0, "cooldown": 3.0, "rest": 1.0, "lunge": 100.0, "next": [&"unmow"], "next_chance": 0.7, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"unmow", "kind": S, "clip": "unmow", "damage": 22.0, "reach": 126.0, "width": 200.0, "to_range": 150.0, "only_next": true, "rest": 1.1, "lunge": 130.0, "next": [&"stomp", &"split"], "next_chance": 0.5, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"split", "kind": L, "clip": "fell", "damage": 36.0, "reach": 200.0, "width": 16.0, "to_range": 180.0, "cooldown": 9.0, "weight": 1.3, "rest": 0.8, "push": 220.0, "shake": 5.0, "sign": true, "tone": &"ember"},
			{"id": &"stomp", "kind": R, "clip": "stomp", "damage": 20.0, "reach": 26.0, "width": 62.0, "to_range": 72.0, "cooldown": 6.0, "weight": 1.5, "rest": 0.9, "push": 240.0, "shake": 4.0, "sign": true, "tone": &"earth"},
			{"id": &"rock", "kind": MonsterMove.Kind.GROUND, "clip": "summon", "damage": 20.0, "width": 28.0, "count": 3, "late": 0.95, "tone": &"ember", "from_range": 110.0, "to_range": 420.0, "cooldown": 11.0, "weight": 1.4, "rest": 1.0, "shake": 1.4},
			{"id": &"drums", "kind": MonsterMove.Kind.CALL, "clip": "warcry", "damage": 20.0, "count": 0, "to_range": 420.0, "below": 0.66, "cooldown": 34.0, "weight": 9.0, "rest": 1.4, "shake": 3.0},
			{"id": &"whirl", "kind": MonsterMove.Kind.SPIN, "clip": "mow", "damage": 18.0, "speed": 0.8, "reach": 112.0, "late": 3.6, "to_range": 260.0, "below": 0.33, "cooldown": 18.0, "weight": 5.0, "rest": 1.0, "push": 180.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 38.0, "reach": 280.0, "width": 60.0, "from_range": 80.0, "to_range": 320.0, "below": 0.5, "cooldown": 12.0, "weight": 2.4, "rest": 1.0, "push": 260.0, "shake": 6.0, "sign": true, "tone": &"ember"}],
		"drops": [["overlord_crown", 1.0, 1, 1], ["orc_iron", 1.0, 8, 14], ["blood_shard", 1.0, 1, 2], ["coin", 1.0, 90, 140], ["ogre_tooth", 1.0, 2, 4], ["iron_ingot", 1.0, 4, 8]]},
	"rootling_wild": {"of": "nature", "like": "small", "display_name": "Rootling", "book_order": 41, "max_health": 24.0, "kind": "Corrupted", "habitat": "Sick parts of the forest", "body": "rootling", "stance": "rootling", "carries": "-", "rows": [0, 1], "sizes": Vector2(0.9, 1.08), "skins": Vector2(-0.02, 0.03), "rises": true, "sounds": "root", "bleeds": &"sap", "chase_speed": 46.0,
		"lore": "A root that got tired of waiting for the rain.",
		"advice": "It comes out of the ground when you walk past. Fire and blades are best. Many of them come at once.",
		"moves": [
			{"id": &"claws", "kind": S, "clip": "claws", "damage": 6.0, "reach": 26.0, "width": 110.0, "to_range": 24.0, "cooldown": 1.4, "rest": 1.3, "lunge": 70.0},
			{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 7.0, "reach": 70.0, "width": 15.0, "from_range": 34.0, "to_range": 74.0, "cooldown": 7.0, "weight": 0.7, "rest": 1.4}],
		"drops": [["root_fiber", 0.6, 1, 2], ["living_bark", 0.25, 1, 1], ["foul_spore", 0.12, 1, 1]]},
	"thornling": {"of": "nature", "like": "small", "display_name": "Thornling", "book_order": 42, "max_health": 20.0, "kind": "Corrupted", "habitat": "Between the brambles", "body": "rootling", "stance": "thornling", "carries": "-", "rows": [2], "sizes": Vector2(0.92, 1.04), "skins": Vector2(-0.02, 0.02), "keeps_off": Vector2(64, 130), "attack_range": 100.0, "rises": true, "sounds": "root", "pitch": 1.2, "bleeds": &"sap",
		"lore": "The blackberries were good last year. This year they walk.",
		"advice": "It throws thorns in a fan. Go close and it jumps back. Go round, not straight at it.",
		"moves": [
			{"id": &"fling", "kind": SHOT, "clip": "fling", "damage": 5.0, "shot": &"thorn", "count": 3, "spread": 13.0, "from_range": 36.0, "to_range": 150.0, "cooldown": 1.8, "rest": 1.4, "shot_speed": 170.0, "tone": &"thorn"},
			{"id": &"hop", "kind": MonsterMove.Kind.HOP, "clip": "hop", "to_range": 30.0, "cooldown": 5.0, "weight": 3.0, "rest": 0.6}],
		"drops": [["root_fiber", 0.5, 1, 2], ["foul_spore", 0.2, 1, 1], ["sticks", 0.5, 1, 2]]},
	"bramble_beast": {"of": "nature", "like": "big", "display_name": "Bramble Beast", "book_order": 44, "max_health": 175.0, "kind": "Corrupted", "habitat": "Deep in the sick forest", "body": "bramble", "stance": "bramble", "carries": "-", "sizes": Vector2(0.94, 1.05), "sounds": "treant", "pitch": 1.25, "bleeds": &"sap", "elements": {&"blunt": 0.8},
		"lore": "Somewhere inside there is a man. He went in to save his dog.",
		"advice": "When it pulls itself together, back off: thorns fly in all directions. It burns well.",
		"moves": [
			{"id": &"claws", "kind": S, "clip": "claws", "damage": 15.0, "reach": 54.0, "width": 170.0, "to_range": 48.0, "cooldown": 1.8, "rest": 1.2, "lunge": 80.0, "shake": 0.8},
			{"id": &"bristle", "kind": R, "clip": "bristle", "damage": 18.0, "reach": 1.0, "width": 56.0, "to_range": 66.0, "cooldown": 7.0, "weight": 1.4, "rest": 1.4, "shake": 1.6, "sign": true, "tone": &"thorn"},
			{"id": &"charge", "kind": MonsterMove.Kind.CHARGE, "clip": "bellow", "damage": 19.0, "reach": 220.0, "width": 15.0, "from_range": 76.0, "to_range": 220.0, "cooldown": 11.0, "weight": 1.4, "rest": 1.6, "sign": true}],
		"drops": [["living_bark", 0.8, 1, 3], ["heartwood", 0.4, 1, 1], ["foul_spore", 0.4, 1, 2], ["coin", 0.4, 4, 9]]},
	"corrupted_treant": {"of": "nature", "like": "big", "display_name": "Corrupted Treant", "book_order": 45, "max_health": 280.0, "kind": "Corrupted", "habitat": "The middle of a sick grove", "body": "treant", "stance": "treant", "carries": "-", "sizes": Vector2(0.98, 1.08), "sounds": "treant", "bleeds": &"sap", "chase_speed": 32.0,
		"lore": "It stood here before the town. It gave shade and asked for nothing. Then something got into its roots.",
		"advice": "Its fists stay on the ground after a big blow. Roots come up in lines: step between them. Fire, always fire.",
		"moves": [
			{"id": &"swat", "kind": S, "clip": "swat", "damage": 19.0, "speed": 1.25, "reach": 66.0, "width": 200.0, "to_range": 60.0, "cooldown": 2.6, "rest": 1.2, "shake": 1.2},
			{"id": &"hammer", "kind": R, "clip": "hammer", "damage": 26.0, "speed": 1.2, "reach": 46.0, "width": 42.0, "to_range": 72.0, "cooldown": 6.0, "rest": 1.2, "shake": 3.4, "sign": true, "tone": &"thorn"},
			{"id": &"roots", "kind": MonsterMove.Kind.RIFT, "clip": "plant", "damage": 18.0, "count": 4, "spread": 22.0, "reach": 190.0, "width": 9.0, "late": 0.8, "tone": &"thorn", "from_range": 40.0, "to_range": 200.0, "cooldown": 8.0, "weight": 1.6, "rest": 1.3}],
		"drops": [["heartwood", 1.0, 1, 3], ["living_bark", 0.9, 2, 4], ["weeping_sap", 0.7, 1, 2], ["amber_bark", 0.5, 1, 1], ["coin", 0.5, 6, 14]]},
	"ancient_treant": {"of": "nature", "like": "giant", "display_name": "The Ancient Treant", "book_order": 62, "max_health": 1750.0, "kind": "Corrupted", "habitat": "The heart of the sick forest", "body": "ancient", "stance": "ancient", "carries": "-", "sounds": "treant", "pitch": 0.6, "bleeds": &"sap", "chase_speed": 36.0, "box": [Rect2(-28, -170, 56, 170), Rect2(-36, -170, 72, 170)], "brain": "res://game/monsters/bosses/ancient_treant.gd",
		"lore": "He counts winters, not years. He has counted a thousand. Every axe you see in him belonged to somebody who thought he was only a tree.",
		"advice": "After both fists come down he can't lift them for a while. When thorns close in, find the gap and run through it. Fire hurts him, and he knows it.",
		"moves": [
			{"id": &"swat", "kind": S, "clip": "swat", "damage": 20.0, "reach": 120.0, "width": 210.0, "to_range": 110.0, "cooldown": 3.0, "rest": 1.0, "next": [&"mow"], "next_chance": 0.5, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"mow", "kind": S, "clip": "swat", "damage": 20.0, "speed": 1.15, "reach": 120.0, "width": 210.0, "to_range": 150.0, "only_next": true, "rest": 1.2, "lunge": 90.0, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"hammer", "kind": R, "clip": "hammer", "damage": 34.0, "reach": 70.0, "width": 62.0, "to_range": 130.0, "cooldown": 9.0, "weight": 1.3, "rest": 0.8, "push": 220.0, "shake": 5.0, "sign": true, "tone": &"thorn"},
			{"id": &"stomp", "kind": R, "clip": "stomp", "damage": 19.0, "reach": 26.0, "width": 60.0, "to_range": 70.0, "cooldown": 6.0, "weight": 1.4, "rest": 0.9, "push": 240.0, "shake": 4.0, "sign": true, "tone": &"earth"},
			{"id": &"roots", "kind": MonsterMove.Kind.GROUND, "clip": "summon", "damage": 18.0, "width": 24.0, "count": 5, "late": 0.95, "tone": &"thorn", "from_range": 50.0, "to_range": 420.0, "cooldown": 11.0, "weight": 1.5, "rest": 1.0, "shake": 1.0},
			{"id": &"shed", "kind": MonsterMove.Kind.GROUND, "clip": "shed", "damage": 16.0, "width": 20.0, "count": 4, "late": 0.9, "tone": &"thorn", "to_range": 420.0, "below": 0.66, "cooldown": 24.0, "weight": 8.0, "rest": 1.2},
			{"id": &"ring", "kind": MonsterMove.Kind.CALL, "clip": "wake", "damage": 26.0, "speed": 1.6, "count": 0, "to_range": 420.0, "below": 0.33, "cooldown": 26.0, "weight": 8.0, "rest": 1.4, "shake": 3.0}],
		"drops": [["treant_heart", 1.0, 1, 1], ["heartwood", 1.0, 5, 9], ["weeping_sap", 1.0, 4, 7], ["living_bark", 1.0, 6, 10], ["amber_bark", 1.0, 2, 4], ["coin", 1.0, 60, 100]]},
	"mire_spearman": {"of": "mire", "like": "small", "display_name": "Mireborn Spearman", "book_order": 47, "max_health": 40.0, "kind": "Mireborn", "habitat": "Rivers, ponds and wet ground", "body": "mireman", "stance": "mireman", "carries": "mire_spear", "carries_long": 22.0, "sizes": Vector2(0.95, 1.06), "skins": Vector2(-0.04, 0.04), "max_poise": 26.0, "swims": true, "sounds": "mire", "bleeds": &"murk", "attack_range": 38.0, "bar_height": 36.0,
		"lore": "They lived in the river before there was a word for river. They don't fish. They hunt.",
		"advice": "His spear is long. In the water he is quick, on dry land he isn't. Lead him away from the bank. Lightning is best.",
		"moves": [
			{"id": &"thrust", "kind": L, "clip": "thrust", "damage": 10.0, "reach": 50.0, "width": 5.0, "to_range": 48.0, "cooldown": 1.2, "rest": 1.1, "lunge": 90.0},
			{"id": &"thrusts", "kind": L, "clip": "thrusts", "damage": 9.0, "reach": 50.0, "width": 5.0, "to_range": 52.0, "cooldown": 6.0, "weight": 0.8, "rest": 1.4, "lunge": 105.0},
			{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 11.0, "reach": 100.0, "width": 18.0, "from_range": 48.0, "to_range": 108.0, "cooldown": 9.0, "weight": 0.8, "rest": 1.4, "tone": &"water"}],
		"drops": [["mire_scale", 0.6, 1, 2], ["coin", 0.5, 2, 6], ["bog_pearl", 0.05, 1, 1]]},
	"mire_shaman": {"of": "mire", "like": "small", "display_name": "Mireborn Shaman", "book_order": 48, "max_health": 48.0, "kind": "Mireborn", "habitat": "Behind the spears, near deep water", "body": "mireman", "stance": "mire_shaman", "carries": "wild_staff", "carries_long": 17.0, "arms": [1, 2], "sizes": Vector2(0.94, 1.02), "skins": Vector2(-0.04, 0.04), "keeps_off": Vector2(84, 150), "attack_range": 120.0, "leads": true, "follows": false, "swims": true, "sounds": "mire", "pitch": 1.2, "bleeds": &"murk", "bar_height": 36.0,
		"lore": "She sings to the river, and sometimes the river sings back. Then you should go home.",
		"advice": "Blue rings: water comes up there. Waves can be dashed through. She stands behind the others: go round.",
		"moves": [
			{"id": &"bolt", "kind": SHOT, "clip": "bolt", "damage": 9.0, "shot": &"fire", "tone": &"water", "from_range": 30.0, "to_range": 200.0, "cooldown": 1.8, "rest": 1.2, "shot_speed": 140.0},
			{"id": &"spout", "kind": MonsterMove.Kind.GROUND, "clip": "plant", "damage": 13.0, "width": 24.0, "count": 2, "late": 0.9, "tone": &"water", "to_range": 220.0, "cooldown": 7.0, "weight": 1.3, "rest": 1.3},
			{"id": &"mend", "kind": MonsterMove.Kind.MEND, "clip": "pray", "damage": 20.0, "reach": 140.0, "to_range": 260.0, "cooldown": 10.0, "weight": 2.0, "rest": 0.8}],
		"drops": [["mire_scale", 0.7, 1, 2], ["bog_pearl", 0.25, 1, 1], ["leech_gland", 0.2, 1, 1], ["coin", 0.7, 4, 9]]},
	"mire_brute": {"of": "mire", "like": "big", "display_name": "Mireborn Brute", "book_order": 49, "max_health": 210.0, "kind": "Mireborn", "habitat": "Swamp villages", "body": "mirebrute", "stance": "mirebrute", "carries": "wild_club", "carries_long": 32.0, "arms": [1], "sizes": Vector2(0.96, 1.06), "skins": Vector2(-0.02, 0.04), "swims": true, "sounds": "toad", "pitch": 0.6, "bleeds": &"murk",
		"lore": "A ship lost its anchor in the river. He found it. He sleeps with it.",
		"advice": "The anchor is slow, and it is heavy. When he fills his cheeks, go to the side: what he spits stays on the ground.",
		"moves": [
			{"id": &"sweep", "kind": S, "clip": "sweep", "damage": 17.0, "reach": 60.0, "width": 190.0, "to_range": 54.0, "cooldown": 2.4, "rest": 1.1, "lunge": 60.0, "next": [&"slam"], "next_chance": 0.4, "shake": 1.0},
			{"id": &"slam", "kind": R, "clip": "slam", "damage": 22.0, "reach": 42.0, "width": 36.0, "to_range": 64.0, "cooldown": 4.5, "rest": 1.5, "shake": 3.0, "sign": true, "tone": &"water"},
			{"id": &"spit", "kind": MonsterMove.Kind.CLOUD, "clip": "spew", "damage": 6.0, "reach": 60.0, "width": 30.0, "late": 6.0, "tone": &"water", "from_range": 30.0, "to_range": 100.0, "cooldown": 9.0, "weight": 1.2, "rest": 1.4},
			{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 20.0, "reach": 160.0, "width": 36.0, "from_range": 70.0, "to_range": 175.0, "cooldown": 11.0, "rest": 1.6, "shake": 3.0, "sign": true, "tone": &"water"}],
		"drops": [["mire_scale", 0.9, 2, 4], ["leech_gland", 0.4, 1, 1], ["bog_pearl", 0.2, 1, 1], ["coin", 0.8, 6, 14]]},
	"drowned_king": {"of": "mire", "like": "giant", "display_name": "The Drowned King", "book_order": 64, "max_health": 1800.0, "kind": "Mireborn", "habitat": "Deep water", "body": "drowned", "stance": "drowned", "carries": "giant_anchor", "carries_long": 92.0, "swims": true, "sounds": "drowned", "bleeds": &"murk", "brain": "res://game/monsters/bosses/drowned_king.gd",
		"lore": "He wanted the river to stop at his feet. It didn't. He is still wearing the crown.",
		"advice": "Waves can be dashed through, and they have ends. When he sinks, a ring shows where he comes up: run. He is wet to the bones, so lightning hurts him most.",
		"moves": [
			{"id": &"mow", "kind": S, "clip": "mow", "damage": 21.0, "reach": 120.0, "width": 200.0, "to_range": 110.0, "cooldown": 3.0, "rest": 1.0, "lunge": 90.0, "next": [&"unmow"], "next_chance": 0.7, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"unmow", "kind": S, "clip": "unmow", "damage": 21.0, "reach": 120.0, "width": 200.0, "to_range": 145.0, "only_next": true, "rest": 1.2, "lunge": 110.0, "next": [&"stomp"], "next_chance": 0.4, "shake": 1.6, "push": 160.0, "turns": 60.0},
			{"id": &"split", "kind": L, "clip": "fell", "damage": 34.0, "reach": 190.0, "width": 16.0, "to_range": 170.0, "cooldown": 9.0, "weight": 1.3, "rest": 0.8, "push": 220.0, "shake": 5.0, "sign": true, "tone": &"water"},
			{"id": &"stomp", "kind": R, "clip": "stomp", "damage": 19.0, "reach": 26.0, "width": 60.0, "to_range": 70.0, "cooldown": 6.0, "weight": 1.4, "rest": 0.9, "push": 240.0, "shake": 4.0, "sign": true, "tone": &"water"},
			{"id": &"tide", "kind": MonsterMove.Kind.CALL, "clip": "tide", "damage": 17.0, "count": 0, "from_range": 40.0, "to_range": 420.0, "cooldown": 11.0, "weight": 1.8, "rest": 1.0, "shake": 2.0},
			{"id": &"dive", "kind": MonsterMove.Kind.CALL, "clip": "tide", "damage": 26.0, "speed": 1.3, "count": 0, "to_range": 460.0, "below": 0.66, "cooldown": 22.0, "weight": 6.0, "rest": 1.0},
			{"id": &"flood", "kind": MonsterMove.Kind.CALL, "clip": "tide", "damage": 18.0, "speed": 1.1, "count": 0, "to_range": 460.0, "below": 0.33, "cooldown": 17.0, "weight": 7.0, "rest": 1.2, "shake": 3.0}],
		"drops": [["drowned_crown", 1.0, 1, 1], ["bog_pearl", 1.0, 2, 4], ["mire_scale", 1.0, 6, 12], ["leech_gland", 1.0, 2, 3], ["coin", 1.0, 100, 160]]},
	# ------------------------------------------------------------------ the great ones among the goblins, the dead, the orcs, the mire, the sick forest
	"goblin_captain": {"of": "goblins", "like": "big", "display_name": "Hobgoblin Captain", "body": "chief", "stance": "captain", "carries": "orc_arm", "carries_long": 17.0, "shields": "old_shield", "book_order": 30, "is_boss": true,
		"sizes": Vector2(0.86, 0.90), "skins": Vector2(-0.13, -0.10), "bulk": 1, "pitch": 0.75, "max_health": 330.0, "armor": 8.0, "guard": 0.7, "chase_speed": 48.0, "damage": 14.0,
		"box": [Rect2(-13, -44, 26, 44), Rect2(-16, -44, 32, 44)], "bar_height": 56.0, "shadow_width": 32.0, "ground": Vector2(13.0, 7.0),
		"kind": "Goblin", "habitat": "At the head of a goblin horde", "lore": "He is twice as big as the others and can count to a hundred. That is why he is the captain.",
		"advice": "His shield is good from the front only. A heavy blow knocks it aside. While he lives the small ones stay brave: when he falls, they run.",
		"moves": [
			{"id": &"cleave", "kind": S, "clip": "chop", "damage": 14.0, "reach": 42.0, "width": 130.0, "to_range": 40.0, "cooldown": 1.3, "rest": 1.0, "lunge": 90.0, "next": [&"slashes", &"shove"], "next_chance": 0.55, "shake": 0.5},
			{"id": &"slashes", "kind": S, "clip": "slashes", "damage": 11.0, "reach": 42.0, "width": 150.0, "to_range": 46.0, "cooldown": 4.0, "rest": 1.3, "lunge": 110.0},
			{"id": &"shove", "kind": S, "clip": "shove", "damage": 13.0, "reach": 36.0, "width": 110.0, "to_range": 40.0, "cooldown": 5.0, "rest": 1.0, "lunge": 200.0, "push": 150.0, "shake": 1.5},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "roar", "speed": 1.5, "damage": 16.0, "reach": 190.0, "width": 13.0, "from_range": 80.0, "to_range": 220.0, "cooldown": 11.0, "weight": 1.6, "rest": 1.4, "push": 180.0, "shake": 2.0},
			{"id": &"horn", "kind": MonsterMove.Kind.CALL, "clip": "horn", "count": 4, "to_range": 300.0, "below": 0.6, "cooldown": 40.0, "weight": 9.0, "rest": 0.8, "calls": "goblin_spearman"}],
		"drops": [["hobgoblin_badge", 1.0, 1, 1], ["crude_iron", 1.0, 3, 6], ["goblin_tooth", 1.0, 2, 4], ["coin", 1.0, 25, 45], ["war_token", 0.5, 1, 1]]},
	"undead_champion": {"of": "dead", "like": "big", "display_name": "The Undead Champion", "body": "dknight", "stance": "dknight", "carries": "great", "carries_long": 27.0, "book_order": 37, "is_boss": true,
		"sizes": Vector2(1.34, 1.34), "sounds": "bone", "pitch": 0.6, "bleeds": &"bone", "max_health": 520.0, "armor": 12.0, "chase_speed": 46.0, "damage": 19.0, "box": [Rect2(-15, -52, 30, 52), Rect2(-18, -52, 36, 52)], "elements": {&"blunt": 1.4, &"slash": 0.8, &"pierce": 0.6},
		"kind": "Undead", "habitat": "Bone camps and old ruins", "lore": "He won every fight of his life, and then one more: he fought death. Nobody won that one.",
		"advice": "Every row ends with the great blow. Go to his side then, and hit him while the sword is in the ground.",
		"moves": [
			{"id": &"cleave", "kind": S, "clip": "cleave", "damage": 19.0, "reach": 64.0, "width": 175.0, "to_range": 58.0, "cooldown": 1.6, "rest": 0.8, "lunge": 100.0, "next": [&"backhand"], "next_chance": 0.85, "shake": 1.0, "push": 90.0},
			{"id": &"backhand", "kind": S, "clip": "backhand", "damage": 19.0, "reach": 64.0, "width": 175.0, "to_range": 72.0, "only_next": true, "rest": 1.0, "lunge": 110.0, "next": [&"slam", &"pierce"], "next_chance": 0.6, "shake": 1.0, "push": 90.0},
			{"id": &"slam", "kind": L, "clip": "slam", "damage": 26.0, "reach": 120.0, "width": 13.0, "to_range": 110.0, "cooldown": 7.0, "rest": 1.7, "sign": true, "tone": &"grave", "shake": 3.0, "push": 150.0},
			{"id": &"pierce", "kind": L, "clip": "pierce", "damage": 20.0, "reach": 82.0, "width": 9.0, "from_range": 40.0, "to_range": 110.0, "cooldown": 6.0, "rest": 1.3, "lunge": 230.0, "push": 120.0},
			{"id": &"rift", "kind": MonsterMove.Kind.RIFT, "clip": "slam", "damage": 18.0, "count": 5, "spread": 34.0, "reach": 170.0, "width": 10.0, "late": 0.8, "from_range": 40.0, "to_range": 220.0, "below": 0.6, "cooldown": 12.0, "weight": 2.4, "rest": 1.5, "tone": &"grave", "shake": 2.0},
			{"id": &"rise", "kind": MonsterMove.Kind.RAISE, "clip": "salute", "count": 3, "reach": 200.0, "to_range": 320.0, "below": 0.7, "cooldown": 28.0, "weight": 5.0, "rest": 1.0, "calls": "skeleton"}],
		"drops": [["grave_iron", 1.0, 3, 6], ["old_bone", 1.0, 3, 6], ["ghost_dust", 0.8, 1, 2], ["blood_shard", 1.0, 1, 2], ["coin", 1.0, 30, 55]]},
	"orc_warlord": {"of": "orcs", "like": "big", "display_name": "Orc Warlord", "body": "orcspecial", "stance": "berserker", "carries": "orc_great", "carries_long": 30.0, "rows": [0], "book_order": 57, "is_boss": true,
		"sizes": Vector2(1.36, 1.36), "skins": Vector2(-0.03, -0.01), "sounds": "orc", "pitch": 0.7, "max_health": 620.0, "armor": 9.0, "chase_speed": 52.0, "damage": 20.0, "box": [Rect2(-17, -56, 34, 56), Rect2(-21, -56, 42, 56)],
		"kind": "Orc", "habitat": "War camps, in the biggest tent", "lore": "Every scar has a name, and he can say them all. He would like to add yours.",
		"advice": "He doesn't stop, so you must. Wait for the whirl to end: then he is out of breath, and open.",
		"moves": [
			{"id": &"cleave", "kind": S, "clip": "cleave", "damage": 20.0, "reach": 66.0, "width": 180.0, "to_range": 60.0, "cooldown": 1.2, "rest": 0.7, "lunge": 130.0, "next": [&"backhand"], "next_chance": 0.9, "shake": 1.0, "push": 90.0},
			{"id": &"backhand", "kind": S, "clip": "backhand", "damage": 20.0, "reach": 66.0, "width": 180.0, "to_range": 80.0, "only_next": true, "rest": 0.9, "lunge": 140.0, "next": [&"leap", &"whirl"], "next_chance": 0.5, "shake": 1.0, "push": 90.0},
			{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 26.0, "reach": 190.0, "width": 42.0, "from_range": 60.0, "to_range": 210.0, "cooldown": 8.0, "weight": 1.5, "rest": 1.3, "sign": true, "shake": 4.0, "push": 200.0},
			{"id": &"whirl", "kind": MonsterMove.Kind.SPIN, "clip": "cleave", "damage": 14.0, "speed": 0.8, "reach": 60.0, "late": 3.2, "to_range": 100.0, "below": 0.65, "cooldown": 13.0, "weight": 2.2, "rest": 3.0, "push": 80.0},
			{"id": &"warcry", "kind": MonsterMove.Kind.CALL, "clip": "roar", "count": 3, "to_range": 320.0, "below": 0.5, "cooldown": 45.0, "weight": 9.0, "rest": 0.8, "calls": "orc_berserker"}],
		"drops": [["orc_iron", 1.0, 5, 9], ["ogre_tooth", 0.5, 1, 1], ["blood_shard", 1.0, 1, 2], ["coin", 1.0, 40, 70], ["bear_claw", 0.6, 1, 2]]},
	"mireborn_chieftain": {"of": "mire", "like": "big", "display_name": "Mireborn Chieftain", "body": "mireman", "stance": "mireman", "carries": "mire_spear", "carries_long": 22.0, "book_order": 50, "is_boss": true,
		"sizes": Vector2(1.62, 1.62), "skins": Vector2(0.03, 0.06), "swims": true, "sounds": "mire", "pitch": 0.6, "bleeds": &"murk", "max_health": 460.0, "armor": 6.0, "chase_speed": 54.0, "damage": 17.0, "box": [Rect2(-13, -46, 26, 46), Rect2(-16, -46, 32, 46)], "bar_height": 58.0, "shadow_width": 32.0,
		"kind": "Mireborn", "habitat": "The biggest hut of a swamp village", "lore": "He speaks for the river. The river has never said that it wants that.",
		"advice": "Three thrusts, then a leap. Keep away from the bank, or his people pull themselves out of the water behind you.",
		"moves": [
			{"id": &"thrusts", "kind": L, "clip": "thrusts", "damage": 15.0, "reach": 78.0, "width": 8.0, "to_range": 74.0, "cooldown": 1.6, "rest": 0.9, "lunge": 150.0, "next": [&"leap"], "next_chance": 0.4, "push": 70.0},
			{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 20.0, "reach": 170.0, "width": 34.0, "from_range": 50.0, "to_range": 190.0, "cooldown": 6.0, "weight": 1.4, "rest": 1.2, "tone": &"water", "sign": true, "shake": 2.0, "push": 150.0},
			{"id": &"spouts", "kind": MonsterMove.Kind.GROUND, "clip": "horn", "damage": 15.0, "width": 26.0, "count": 4, "late": 0.95, "tone": &"water", "from_range": 40.0, "to_range": 260.0, "cooldown": 10.0, "weight": 1.6, "rest": 1.0},
			{"id": &"call", "kind": MonsterMove.Kind.CALL, "clip": "horn", "count": 3, "to_range": 320.0, "below": 0.55, "cooldown": 40.0, "weight": 9.0, "rest": 0.8, "calls": "mire_spearman"}],
		"drops": [["mire_scale", 1.0, 4, 8], ["bog_pearl", 1.0, 1, 1], ["leech_gland", 0.6, 1, 2], ["blood_shard", 0.7, 1, 1], ["coin", 1.0, 20, 40]]},
	"corrupted_guardian": {"of": "nature", "like": "big", "display_name": "Corrupted Guardian", "body": "treant", "stance": "treant", "carries": "-", "book_order": 46, "is_boss": true,
		"sizes": Vector2(1.36, 1.36), "sounds": "treant", "pitch": 0.8, "bleeds": &"sap", "max_health": 560.0, "armor": 8.0, "chase_speed": 34.0, "damage": 20.0, "box": [Rect2(-20, -72, 40, 72), Rect2(-25, -72, 50, 72)], "bar_height": 86.0,
		"kind": "Corrupted", "habitat": "Beside a sick grove's heart", "lore": "The old trees chose him to keep the forest safe. He still does. He has only forgotten from whom.",
		"advice": "Fire. A lot of it. Roots come up where you stand, so don't stand.",
		"moves": [
			{"id": &"swat", "kind": S, "clip": "swat", "damage": 18.0, "reach": 70.0, "width": 180.0, "to_range": 64.0, "cooldown": 2.0, "rest": 0.9, "lunge": 60.0, "shake": 1.0, "next": [&"hammer"], "next_chance": 0.5, "push": 110.0},
			{"id": &"hammer", "kind": R, "clip": "hammer", "damage": 26.0, "reach": 44.0, "width": 46.0, "to_range": 80.0, "cooldown": 5.0, "rest": 1.5, "sign": true, "tone": &"earth", "shake": 4.0, "push": 190.0},
			{"id": &"roots", "kind": MonsterMove.Kind.GROUND, "clip": "plant", "damage": 15.0, "width": 22.0, "count": 5, "late": 0.95, "tone": &"thorn", "from_range": 30.0, "to_range": 300.0, "cooldown": 8.0, "weight": 1.6, "rest": 1.0, "chill": 1.5},
			{"id": &"rifts", "kind": MonsterMove.Kind.RIFT, "clip": "hammer", "damage": 17.0, "count": 6, "spread": 60.0, "reach": 150.0, "width": 10.0, "late": 0.9, "to_range": 170.0, "below": 0.6, "cooldown": 13.0, "weight": 2.2, "rest": 1.4, "tone": &"thorn", "shake": 2.0},
			{"id": &"wake", "kind": MonsterMove.Kind.CALL, "clip": "roar", "count": 3, "to_range": 320.0, "below": 0.5, "cooldown": 40.0, "weight": 8.0, "rest": 0.8, "calls": "rootling_wild"}],
		"drops": [["weeping_sap", 1.0, 3, 5], ["living_bark", 1.0, 3, 6], ["foul_spore", 0.6, 1, 2], ["blood_shard", 1.0, 1, 2]]},

	# ------------------------------------------------------------------ animals (WildRig)
	"wild_wolf": {"of": "beasts", "like": "small", "display_name": "Wolf", "body": "wildwolf", "stance": "wildwolf", "carries": "-", "book_order": 65, "sizes": Vector2(0.94, 1.08), "skins": Vector2.ZERO, "sounds": "wolf", "max_health": 26.0, "chase_speed": 88.0, "wander_speed": 24.0, "aggro_radius": 110.0, "leash_radius": 380.0, "bulk": 1,
		"box": [Rect2(-16, -21, 32, 20), Rect2(-7, -24, 14, 24)], "ground": Vector2(12.0, 4.5), "shadow_width": 26.0, "attack_range": 26.0, "bar_height": 30.0, "follows": false,
		"kind": "Beast", "habitat": "The whole forest, in packs", "lore": "One wolf looks at you. It is the others that you should look for.",
		"advice": "They come from two sides. Put a tree behind you, and hit the one that jumps.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 7.0, "reach": 30.0, "width": 80.0, "to_range": 30.0, "cooldown": 1.2, "rest": 1.3, "lunge": 130.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 9.0, "reach": 100.0, "width": 14.0, "from_range": 44.0, "to_range": 105.0, "cooldown": 6.0, "weight": 1.2, "rest": 1.6}],
		"drops": [["wolf_pelt", 0.7, 1, 1], ["wolf_fang", 0.4, 1, 2]]},
	"dire_wolf": {"of": "beasts", "like": "man", "display_name": "Dire Wolf", "body": "direwolf", "stance": "direwolf", "carries": "-", "book_order": 66, "sizes": Vector2(0.94, 1.06), "skins": Vector2.ZERO, "sounds": "wolf", "pitch": 0.75, "max_health": 88.0, "chase_speed": 92.0, "wander_speed": 24.0, "aggro_radius": 140.0,
		"box": [Rect2(-25, -34, 50, 33), Rect2(-11, -38, 22, 38)], "ground": Vector2(20.0, 7.0), "shadow_width": 42.0, "attack_range": 34.0, "bar_height": 46.0, "leads": true,
		"kind": "Beast", "habitat": "Deep forest", "lore": "It is as high as a horse. The horse knew that, and ran in time.",
		"advice": "It circles, then it jumps. When it lands beside you, it needs a moment. So don't step back: hit.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 13.0, "reach": 42.0, "width": 80.0, "to_range": 42.0, "cooldown": 1.4, "rest": 1.1, "lunge": 150.0, "next": [&"maul"], "next_chance": 0.35},
			{"id": &"maul", "kind": S, "clip": "maul", "damage": 11.0, "reach": 40.0, "width": 110.0, "to_range": 40.0, "cooldown": 5.0, "rest": 1.4, "lunge": 90.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 16.0, "reach": 150.0, "width": 22.0, "from_range": 56.0, "to_range": 160.0, "cooldown": 6.5, "weight": 1.5, "rest": 1.5, "shake": 1.0}],
		"drops": [["wolf_pelt", 1.0, 1, 2], ["wolf_fang", 0.8, 1, 3], ["alpha_fang", 0.04, 1, 1]]},
	"alpha_wolf": {"of": "beasts", "like": "big", "display_name": "The Alpha", "body": "direwolf", "stance": "direwolf", "carries": "-", "book_order": 67, "is_boss": true, "sizes": Vector2(1.42, 1.42), "skins": Vector2.ZERO, "sounds": "wolf", "pitch": 0.5, "max_health": 430.0, "chase_speed": 100.0, "wander_speed": 24.0, "aggro_radius": 170.0, "knockback": 0.0,
		"box": [Rect2(-36, -50, 72, 49), Rect2(-16, -56, 32, 56)], "ground": Vector2(29.0, 10.0), "shadow_width": 60.0, "attack_range": 46.0, "bar_height": 66.0,
		"kind": "Beast", "habitat": "Dens in the deep forest", "lore": "When it howls, every dog in the town gets under a bed.",
		"advice": "It howls and the pack comes. Kill the pack fast, or stop the howl with a stun.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 18.0, "reach": 58.0, "width": 85.0, "to_range": 56.0, "cooldown": 1.3, "rest": 0.8, "lunge": 190.0, "next": [&"maul", &"pounce"], "next_chance": 0.55, "push": 60.0},
			{"id": &"maul", "kind": S, "clip": "maul", "damage": 15.0, "reach": 54.0, "width": 120.0, "to_range": 56.0, "cooldown": 4.0, "rest": 1.1, "lunge": 120.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 24.0, "reach": 210.0, "width": 34.0, "from_range": 60.0, "to_range": 220.0, "cooldown": 5.0, "weight": 1.7, "rest": 1.0, "shake": 2.4, "sign": true, "push": 170.0},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 20.0, "reach": 230.0, "width": 14.0, "from_range": 90.0, "to_range": 260.0, "cooldown": 9.0, "weight": 1.3, "rest": 1.2, "push": 160.0},
			{"id": &"howl", "kind": MonsterMove.Kind.CALL, "clip": "howl", "count": 4, "to_range": 340.0, "below": 0.7, "cooldown": 30.0, "weight": 9.0, "rest": 0.6, "calls": "wild_wolf"}],
		"drops": [["alpha_fang", 1.0, 1, 1], ["wolf_pelt", 1.0, 3, 5], ["wolf_fang", 1.0, 3, 5], ["blood_shard", 0.6, 1, 1]]},
	"wild_boar": {"of": "beasts", "like": "small", "display_name": "Boar", "body": "wildboar", "stance": "wildboar", "carries": "-", "book_order": 68, "sizes": Vector2(0.92, 1.08), "skins": Vector2.ZERO, "sounds": "boar", "max_health": 44.0, "chase_speed": 62.0, "aggro_radius": 46.0, "leash_radius": 240.0, "bulk": 1, "max_poise": 26.0, "knockback": 60.0,
		"box": [Rect2(-15, -20, 30, 20), Rect2(-8, -21, 16, 21)], "ground": Vector2(12.0, 5.0), "shadow_width": 26.0, "attack_range": 24.0, "bar_height": 28.0, "follows": false,
		"kind": "Beast", "habitat": "Everywhere there are acorns", "lore": "It minds its own business. Do the same.",
		"advice": "Leave it alone and it leaves you alone. If it scrapes the ground, step aside: a tree will do the rest.",
		"moves": [
			{"id": &"gore", "kind": S, "clip": "gore", "damage": 9.0, "reach": 28.0, "width": 80.0, "to_range": 27.0, "cooldown": 1.5, "rest": 1.4, "lunge": 110.0},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 13.0, "reach": 150.0, "width": 9.0, "from_range": 50.0, "to_range": 160.0, "cooldown": 6.0, "weight": 1.6, "rest": 1.8}],
		"drops": [["boar_tusk", 0.5, 1, 2], ["boar_hide", 0.7, 1, 1], ["boar_meat", 0.8, 1, 2]]},
	"war_boar": {"of": "orcs", "like": "man", "elements": {&"slash": 1.2, &"pierce": 1.3, &"fire": 1.4, &"poison": 1.4}, "display_name": "War Boar", "body": "warboar", "stance": "warboar", "carries": "-", "book_order": 69, "sizes": Vector2(0.95, 1.06), "skins": Vector2.ZERO, "sounds": "boar", "pitch": 0.7, "max_health": 130.0, "armor": 7.0, "chase_speed": 66.0, "aggro_radius": 110.0, "max_poise": 62.0, "knockback": 24.0,
		"box": [Rect2(-23, -31, 46, 31), Rect2(-12, -33, 24, 33)], "ground": Vector2(19.0, 7.5), "shadow_width": 40.0, "attack_range": 32.0, "bar_height": 42.0,
		"kind": "Beast", "habitat": "Orc war bands", "lore": "The orcs put iron on it. Nobody asked the boar. It was angry before, so it is hard to say if it minds.",
		"advice": "Its head is all iron. Let it run into a tree, then it stands there and wonders. That is your time.",
		"moves": [
			{"id": &"gore", "kind": S, "clip": "gore", "damage": 14.0, "reach": 38.0, "width": 90.0, "to_range": 36.0, "cooldown": 1.7, "rest": 1.3, "lunge": 120.0, "shake": 0.6},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 21.0, "reach": 230.0, "width": 13.0, "from_range": 60.0, "to_range": 240.0, "cooldown": 6.5, "weight": 2.0, "rest": 1.9, "shake": 1.6}],
		"drops": [["boar_tusk", 0.9, 1, 2], ["boar_hide", 1.0, 1, 2], ["orc_iron", 0.4, 1, 2], ["boar_meat", 0.8, 1, 3]]},
	"grizzly": {"of": "beasts", "like": "big", "display_name": "Grizzly", "body": "grizzly", "stance": "grizzly", "carries": "-", "book_order": 70, "sizes": Vector2(0.96, 1.08), "skins": Vector2.ZERO, "sounds": "bear", "max_health": 190.0, "chase_speed": 72.0, "aggro_radius": 60.0, "leash_radius": 300.0, "leads": false,
		"box": [Rect2(-25, -34, 50, 34), Rect2(-15, -36, 30, 36)], "ground": Vector2(21.0, 9.0), "shadow_width": 46.0, "attack_range": 36.0, "bar_height": 48.0,
		"kind": "Beast", "habitat": "Deep forest, near water", "lore": "It eats berries, mostly. Mostly.",
		"advice": "Walk around it. If it is too late for that: when it stands up, get out from under it.",
		"moves": [
			{"id": &"swipe", "kind": S, "clip": "swipe", "damage": 16.0, "reach": 42.0, "width": 120.0, "to_range": 40.0, "cooldown": 1.5, "rest": 1.1, "lunge": 90.0, "next": [&"maul"], "next_chance": 0.4},
			{"id": &"maul", "kind": S, "clip": "maul", "damage": 13.0, "reach": 42.0, "width": 120.0, "to_range": 44.0, "cooldown": 5.0, "rest": 1.5, "lunge": 90.0},
			{"id": &"rear", "kind": R, "clip": "rear", "damage": 22.0, "reach": 26.0, "width": 34.0, "to_range": 56.0, "cooldown": 8.0, "weight": 1.2, "rest": 1.6, "sign": true, "shake": 2.4},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 18.0, "reach": 170.0, "width": 13.0, "from_range": 70.0, "to_range": 190.0, "cooldown": 9.0, "weight": 1.3, "rest": 1.5}],
		"drops": [["bear_pelt", 1.0, 1, 1], ["bear_claw", 0.8, 1, 3]]},
	"ancient_grizzly": {"of": "beasts", "like": "giant", "display_name": "The Ancient Grizzly", "body": "ancientbear", "stance": "ancientbear", "carries": "-", "book_order": 71, "sounds": "bear", "pitch": 0.42, "max_health": 1250.0, "chase_speed": 84.0, "wander_speed": 28.0, "armor": 5.0,
		"sizes": Vector2(1.28, 1.28), "box": [Rect2(-84, -128, 168, 128), Rect2(-56, -138, 112, 138)], "ground": Vector2(70.0, 29.0), "shadow_width": 168.0, "bar_height": 154.0, "attack_range": 110.0, "elements": {&"fire": 1.6}, "brain": "res://game/monsters/bosses/ancient_grizzly.gd",
		"kind": "Beast", "habitat": "Its own valley", "lore": "Trees grow on its back. It lay down for a sleep once, and there was a hill for sixty years.",
		"advice": "Get under it. It can't see you there. When it stands up, all of that comes down again: run. Trees don't stop it, but big rocks do.",
		"moves": [
			{"id": &"swipe", "kind": S, "clip": "swipe", "damage": 24.0, "reach": 144.0, "width": 130.0, "to_range": 134.0, "cooldown": 2.4, "rest": 0.9, "lunge": 120.0, "next": [&"maul"], "next_chance": 0.5, "shake": 2.0, "push": 200.0, "turns": 80.0},
			{"id": &"maul", "kind": S, "clip": "maul", "damage": 19.0, "reach": 142.0, "width": 140.0, "to_range": 140.0, "cooldown": 7.0, "rest": 1.4, "lunge": 130.0, "shake": 2.0, "push": 150.0, "turns": 80.0},
			{"id": &"rear", "kind": R, "clip": "rear", "damage": 34.0, "reach": 64.0, "width": 72.0, "to_range": 130.0, "cooldown": 9.0, "weight": 1.4, "rest": 1.5, "sign": true, "shake": 6.0, "push": 260.0, "tone": &"earth"},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 27.0, "reach": 340.0, "width": 36.0, "from_range": 110.0, "to_range": 380.0, "cooldown": 11.0, "weight": 1.8, "rest": 1.5, "shake": 4.0, "push": 280.0},
			{"id": &"quake", "kind": R, "clip": "quake", "damage": 20.0, "reach": 0.0, "width": 60.0, "to_range": 260.0, "below": 0.66, "cooldown": 13.0, "weight": 3.0, "rest": 1.3, "shake": 5.0, "tone": &"earth"},
			{"id": &"roar", "kind": MonsterMove.Kind.CALL, "clip": "howl", "count": 2, "to_range": 420.0, "below": 0.33, "cooldown": 40.0, "weight": 9.0, "rest": 0.7, "calls": "grizzly"}],
		"drops": [["bear_pelt", 1.0, 5, 8], ["bear_claw", 1.0, 6, 10], ["blood_shard", 1.0, 2, 3], ["living_bark", 1.0, 3, 6]]},

	# ------------------------------------------------------------------ the mire's animals
	"mire_hopper": {"of": "mire", "like": "small", "display_name": "Mire Hopper", "body": "hopper", "stance": "hopper", "carries": "-", "book_order": 72, "sizes": Vector2(0.9, 1.08), "skins": Vector2.ZERO, "swims": true, "sounds": "toad", "pitch": 1.4, "bleeds": &"murk", "max_health": 20.0, "chase_speed": 60.0, "bulk": 1, "attack_range": 24.0,
		"box": [Rect2(-10, -16, 20, 16), Rect2(-10, -17, 20, 17)], "ground": Vector2(9.0, 5.0), "shadow_width": 20.0, "bar_height": 24.0,
		"kind": "Mireborn", "habitat": "Every wet place", "lore": "A frog with teeth. Somebody should say sorry for that.",
		"advice": "It sits, it jumps, it sits. Hit it while it sits.",
		"moves": [
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 7.0, "reach": 110.0, "width": 14.0, "from_range": 16.0, "to_range": 112.0, "cooldown": 2.2, "rest": 1.2, "tone": &"water"},
			{"id": &"tongue", "kind": L, "clip": "tongue", "damage": 5.0, "reach": 48.0, "width": 4.0, "to_range": 46.0, "cooldown": 3.0, "rest": 1.0}],
		"drops": [["mire_scale", 0.3, 1, 1], ["leech_gland", 0.12, 1, 1]]},
	"venom_toad": {"of": "mire", "like": "man", "display_name": "Venom Toad", "body": "toad", "stance": "toad", "carries": "-", "book_order": 73, "sizes": Vector2(0.95, 1.08), "skins": Vector2.ZERO, "swims": true, "sounds": "toad", "bleeds": &"murk", "max_health": 85.0, "chase_speed": 38.0, "bursts": 34.0, "attack_range": 90.0, "keeps_off": Vector2(30, 110),
		"box": [Rect2(-19, -28, 38, 28), Rect2(-19, -30, 38, 30)], "ground": Vector2(17.0, 9.0), "shadow_width": 40.0, "bar_height": 38.0,
		"kind": "Mireborn", "habitat": "Dead water", "lore": "The green on its back is not moss.",
		"advice": "What it spits stays on the ground, so make it spit somewhere useless. When it dies it bursts: be somewhere else.",
		"moves": [
			{"id": &"spit", "kind": MonsterMove.Kind.CLOUD, "clip": "spit", "damage": 6.0, "reach": 78.0, "width": 26.0, "late": 5.0, "tone": &"venom", "from_range": 36.0, "to_range": 120.0, "cooldown": 6.0, "weight": 1.4, "rest": 1.3},
			{"id": &"tongue", "kind": L, "clip": "tongue", "damage": 11.0, "poison": 2.5, "reach": 60.0, "width": 6.0, "to_range": 58.0, "cooldown": 2.0, "rest": 1.3},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 14.0, "reach": 110.0, "width": 24.0, "from_range": 40.0, "to_range": 120.0, "cooldown": 9.0, "rest": 1.7, "shake": 1.6, "sign": true, "tone": &"venom"}],
		"drops": [["venom_gland", 0.5, 1, 1], ["leech_gland", 0.3, 1, 1], ["mire_scale", 0.5, 1, 2]]},
	"river_stalker": {"of": "mire", "like": "man", "display_name": "River Stalker", "body": "stalker", "stance": "stalker", "carries": "-", "book_order": 74, "sizes": Vector2(0.94, 1.08), "skins": Vector2.ZERO, "swims": true, "sounds": "stalker", "bleeds": &"murk", "max_health": 95.0, "armor": 4.0, "chase_speed": 58.0, "attack_range": 36.0,
		"box": [Rect2(-26, -19, 52, 19), Rect2(-12, -24, 24, 24)], "ground": Vector2(22.0, 6.0), "shadow_width": 44.0, "bar_height": 32.0,
		"kind": "Mireborn", "habitat": "Under the water", "lore": "You saw two bubbles. That was all you were going to get.",
		"advice": "Rings on the water that move against the river: that is one. On land it is slow to turn. Its tail isn't.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 15.0, "reach": 42.0, "width": 70.0, "to_range": 40.0, "cooldown": 1.6, "rest": 1.2, "lunge": 160.0},
			{"id": &"tail", "kind": S, "clip": "tail", "damage": 11.0, "reach": 40.0, "width": 300.0, "to_range": 36.0, "cooldown": 5.0, "weight": 1.2, "rest": 1.3},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 17.0, "reach": 120.0, "width": 18.0, "from_range": 50.0, "to_range": 130.0, "cooldown": 7.0, "weight": 1.3, "rest": 1.5, "tone": &"water"}],
		"drops": [["mire_scale", 0.9, 1, 3]]},
	"alpha_stalker": {"of": "mire", "like": "big", "display_name": "The Old Stalker", "body": "stalker", "stance": "stalker", "carries": "-", "book_order": 75, "is_boss": true, "sizes": Vector2(1.55, 1.55), "skins": Vector2.ZERO, "swims": true, "sounds": "stalker", "pitch": 0.6, "bleeds": &"murk", "max_health": 440.0, "armor": 7.0, "chase_speed": 66.0,
		"box": [Rect2(-40, -30, 80, 30), Rect2(-18, -38, 36, 38)], "ground": Vector2(34.0, 9.0), "shadow_width": 68.0, "bar_height": 46.0, "attack_range": 50.0,
		"kind": "Mireborn", "habitat": "The deepest bend of a river", "lore": "There is a boot in its belly. And the other boot. And, well.",
		"advice": "Fight it on dry land. The tail comes right after the bite, and it goes all the way round.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 22.0, "reach": 62.0, "width": 80.0, "to_range": 58.0, "cooldown": 1.5, "rest": 0.8, "lunge": 230.0, "next": [&"tail"], "next_chance": 0.6, "push": 60.0},
			{"id": &"tail", "kind": S, "clip": "tail", "damage": 17.0, "reach": 64.0, "width": 320.0, "to_range": 60.0, "cooldown": 4.0, "rest": 1.2, "shake": 1.0, "push": 190.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 25.0, "reach": 190.0, "width": 30.0, "from_range": 60.0, "to_range": 205.0, "cooldown": 6.0, "weight": 1.5, "rest": 1.3, "tone": &"water", "sign": true, "shake": 2.0, "push": 140.0},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 20.0, "reach": 220.0, "width": 13.0, "from_range": 80.0, "to_range": 240.0, "cooldown": 10.0, "rest": 1.4, "push": 150.0}],
		"drops": [["mire_scale", 1.0, 5, 9], ["bog_pearl", 0.7, 1, 1], ["blood_shard", 0.6, 1, 1]]},
	"blood_leech": {"of": "mire", "like": "small", "display_name": "Blood Leech", "body": "leech", "stance": "leech", "carries": "-", "book_order": 76, "sizes": Vector2(0.85, 1.15), "skins": Vector2.ZERO, "swims": true, "sounds": "toad", "pitch": 1.9, "max_health": 12.0, "chase_speed": 44.0, "attack_range": 16.0,
		"box": [Rect2(-10, -9, 20, 9), Rect2(-6, -11, 12, 11)], "ground": Vector2(8.0, 3.5), "shadow_width": 16.0, "bar_height": 16.0,
		"kind": "Mireborn", "habitat": "Still water", "lore": "The healer would pay for one. A small one.",
		"advice": "Don't swim where the water is dark. If one bites, you bleed for a while. Step on dry land and fight it there.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 5.0, "poison": 2.0, "reach": 20.0, "width": 90.0, "to_range": 18.0, "cooldown": 1.0, "rest": 1.1, "lunge": 80.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 6.0, "poison": 2.0, "reach": 60.0, "width": 9.0, "from_range": 22.0, "to_range": 64.0, "cooldown": 4.0, "rest": 1.4}],
		"drops": [["leech_gland", 0.35, 1, 1]]},
	"ancient_shellback": {"of": "mire", "like": "giant", "display_name": "The Ancient Shellback", "body": "shellback", "stance": "shellback", "carries": "-", "book_order": 77, "sounds": "shell", "bleeds": &"murk", "max_health": 1500.0, "chase_speed": 44.0, "wander_speed": 16.0, "armor": 18.0, "swims": true,
		"box": [Rect2(-70, -104, 140, 104), Rect2(-62, -108, 124, 108)], "ground": Vector2(62.0, 30.0), "shadow_width": 150.0, "bar_height": 126.0, "attack_range": 90.0, "elements": {&"blunt": 1.5, &"slash": 0.6, &"pierce": 0.7}, "brain": "res://game/monsters/bosses/ancient_shellback.gd",
		"kind": "Mireborn", "habitat": "The bank of a wide river", "lore": "People had a picnic on it once. Twice, some say, but nobody came back to tell about the second.",
		"advice": "Blades slide off its shell. Bring something heavy. When it pulls in its head it will spin: stand behind something, and hit it when it is dizzy.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 26.0, "reach": 110.0, "width": 70.0, "to_range": 104.0, "cooldown": 2.6, "rest": 1.1, "lunge": 110.0, "shake": 1.4, "push": 150.0, "turns": 60.0},
			{"id": &"stamp", "kind": R, "clip": "stamp", "damage": 26.0, "reach": 30.0, "width": 78.0, "to_range": 110.0, "cooldown": 7.0, "weight": 1.4, "rest": 1.3, "sign": true, "shake": 5.0, "push": 240.0, "tone": &"earth"},
			{"id": &"spout", "kind": MonsterMove.Kind.GROUND, "clip": "spit", "damage": 18.0, "width": 26.0, "count": 5, "late": 1.0, "from_range": 70.0, "to_range": 420.0, "cooldown": 10.0, "weight": 1.5, "rest": 1.1, "tone": &"water"},
			{"id": &"spin", "kind": MonsterMove.Kind.SPIN, "clip": "hide", "damage": 18.0, "reach": 76.0, "late": 4.6, "to_range": 300.0, "below": 0.66, "cooldown": 19.0, "weight": 5.0, "rest": 3.4, "push": 150.0, "shake": 1.0},
			{"id": &"crash", "kind": MonsterMove.Kind.LEAP, "clip": "crash", "damage": 34.0, "reach": 200.0, "width": 84.0, "from_range": 60.0, "to_range": 280.0, "below": 0.33, "cooldown": 13.0, "weight": 4.0, "rest": 1.8, "sign": true, "shake": 7.0, "push": 280.0, "tone": &"water"}],
		"drops": [["shell_plate", 1.0, 5, 8], ["bog_pearl", 1.0, 1, 3], ["mire_scale", 1.0, 5, 9], ["blood_shard", 1.0, 2, 3]]},

	# ------------------------------------------------------------------ spiders (BugRig)
	"spiderling": {"of": "spiders", "like": "small", "display_name": "Spiderling", "body": "woodland", "stance": "woodland", "carries": "-", "book_order": 78, "sizes": Vector2(0.42, 0.54), "skins": Vector2.ZERO, "sounds": "spider", "pitch": 1.6, "bleeds": &"ichor", "max_health": 8.0, "max_poise": 5.0, "chase_speed": 72.0, "attack_range": 16.0,
		"box": [Rect2(-10, -11, 20, 11), Rect2(-9, -12, 18, 12)], "ground": Vector2(8.0, 4.0), "shadow_width": 18.0, "bar_height": 16.0, "bulk": 1, "follows": false,
		"kind": "Spider", "habitat": "Where the trees are white", "lore": "It is only small. The other two hundred are small, too.",
		"advice": "One sweep kills many. Just don't stand still.",
		"moves": [{"id": &"bite", "kind": S, "clip": "bite", "speed": 1.2, "damage": 4.0, "reach": 20.0, "width": 90.0, "to_range": 18.0, "cooldown": 0.8, "rest": 1.0, "lunge": 100.0}],
		"drops": [["spider_silk", 0.15, 1, 1]]},
	"woodland_spider": {"of": "spiders", "like": "small", "display_name": "Woodland Spider", "body": "woodland", "stance": "woodland", "carries": "-", "book_order": 79, "sizes": Vector2(0.92, 1.08), "skins": Vector2.ZERO, "sounds": "spider", "bleeds": &"ichor", "max_health": 34.0, "max_poise": 20.0, "chase_speed": 66.0, "attack_range": 26.0, "bulk": 1,
		"box": [Rect2(-19, -22, 38, 22), Rect2(-17, -24, 34, 24)], "ground": Vector2(14.0, 6.5), "shadow_width": 36.0, "bar_height": 32.0, "follows": false,
		"kind": "Spider", "habitat": "Deep, dark wood", "lore": "It built a very beautiful web. It would like you to come and look at it.",
		"advice": "When its front legs go up, it will jump. Fire is good against all of them.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 8.0, "poison": 1.5, "reach": 32.0, "width": 80.0, "to_range": 30.0, "cooldown": 1.2, "rest": 1.2, "lunge": 120.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 10.0, "reach": 110.0, "width": 16.0, "from_range": 44.0, "to_range": 115.0, "cooldown": 6.0, "weight": 1.2, "rest": 1.4}],
		"drops": [["spider_silk", 0.7, 1, 2], ["venom_gland", 0.15, 1, 1]]},
	"venom_spider": {"of": "spiders", "like": "man", "display_name": "Venom Spider", "body": "venom", "stance": "venom", "carries": "-", "book_order": 80, "sizes": Vector2(0.94, 1.08), "skins": Vector2.ZERO, "sounds": "spider", "bleeds": &"ichor", "max_health": 52.0, "chase_speed": 56.0, "attack_range": 100.0, "keeps_off": Vector2(60, 130),
		"box": [Rect2(-22, -27, 44, 27), Rect2(-19, -29, 38, 29)], "ground": Vector2(16.0, 7.0), "shadow_width": 40.0, "bar_height": 38.0,
		"kind": "Spider", "habitat": "Behind the other spiders", "lore": "Yellow and green mean: don't. Every animal in the forest can read that.",
		"advice": "It spits from far away. The green stays on the ground. Go to it first, it is weak up close.",
		"moves": [
			{"id": &"spit", "kind": SHOT, "clip": "spit", "damage": 9.0, "poison": 3.0, "shot": &"fire", "tone": &"venom", "from_range": 34.0, "to_range": 190.0, "cooldown": 1.8, "rest": 1.3, "shot_speed": 165.0},
			{"id": &"pool", "kind": MonsterMove.Kind.GROUND, "clip": "spit", "damage": 11.0, "width": 24.0, "count": 2, "late": 0.95, "tone": &"venom", "from_range": 40.0, "to_range": 200.0, "cooldown": 7.0, "weight": 1.2, "rest": 1.4},
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 8.0, "poison": 4.0, "reach": 34.0, "width": 80.0, "to_range": 32.0, "cooldown": 2.0, "rest": 1.4, "lunge": 90.0}],
		"drops": [["venom_gland", 0.7, 1, 1], ["spider_silk", 0.6, 1, 2]]},
	"webspinner": {"of": "spiders", "like": "man", "display_name": "Webspinner", "body": "webspinner", "stance": "webspinner", "carries": "-", "book_order": 81, "sizes": Vector2(0.95, 1.06), "skins": Vector2.ZERO, "sounds": "spider", "pitch": 1.25, "bleeds": &"ichor", "max_health": 44.0, "chase_speed": 60.0, "attack_range": 110.0, "keeps_off": Vector2(78, 145), "leads": true,
		"box": [Rect2(-22, -30, 44, 30), Rect2(-20, -32, 40, 32)], "ground": Vector2(16.0, 7.0), "shadow_width": 42.0, "bar_height": 42.0,
		"kind": "Spider", "habitat": "High, white webs", "lore": "White, thin and quiet. She works all night. You are walking on her work.",
		"advice": "Her webs hold your feet. Dash out of them. Kill her first, then the others are only spiders.",
		"moves": [
			{"id": &"web", "kind": SHOT, "clip": "web", "damage": 4.0, "chill": 3.0, "shot": &"fire", "tone": &"web", "from_range": 30.0, "to_range": 210.0, "cooldown": 3.2, "rest": 1.0, "shot_speed": 150.0, "count": 3, "spread": 16.0},
			{"id": &"snare", "kind": MonsterMove.Kind.GROUND, "clip": "web", "damage": 5.0, "chill": 3.5, "width": 30.0, "count": 2, "late": 0.9, "tone": &"web", "from_range": 30.0, "to_range": 220.0, "cooldown": 7.0, "weight": 1.5, "rest": 1.2},
			{"id": &"stab", "kind": S, "clip": "stab", "damage": 8.0, "reach": 38.0, "width": 70.0, "to_range": 36.0, "cooldown": 2.0, "rest": 1.3, "lunge": 50.0}],
		"drops": [["spider_silk", 1.0, 2, 4], ["ghost_dust", 0.05, 1, 1]]},
	"armored_spider": {"of": "spiders", "like": "big", "display_name": "Armored Spider", "body": "armored", "stance": "armored", "carries": "-", "book_order": 82, "sizes": Vector2(1.0, 1.12), "skins": Vector2.ZERO, "sounds": "spider", "pitch": 0.7, "bleeds": &"ichor", "max_health": 150.0, "armor": 16.0, "chase_speed": 46.0, "attack_range": 34.0,
		"box": [Rect2(-26, -34, 52, 34), Rect2(-22, -36, 44, 36)], "ground": Vector2(19.0, 8.5), "shadow_width": 50.0, "bar_height": 48.0, "elements": {&"blunt": 1.7, &"slash": 0.7},
		"kind": "Spider", "habitat": "In front of a nest", "lore": "Somebody's sword is in its back. Somebody's sword is all there is left of him.",
		"advice": "Hit it with something heavy, or wait until it has stabbed: its legs are stuck for a moment.",
		"moves": [
			{"id": &"stab", "kind": S, "clip": "stab", "damage": 13.0, "reach": 46.0, "width": 80.0, "to_range": 42.0, "cooldown": 1.6, "rest": 1.4, "lunge": 80.0, "shake": 0.6},
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 12.0, "poison": 2.0, "reach": 36.0, "width": 80.0, "to_range": 34.0, "cooldown": 2.4, "rest": 1.3, "lunge": 130.0},
			{"id": &"rush", "kind": MonsterMove.Kind.CHARGE, "clip": "ready", "damage": 16.0, "reach": 130.0, "width": 13.0, "from_range": 60.0, "to_range": 150.0, "cooldown": 9.0, "rest": 1.8}],
		"drops": [["chitin_plate", 0.8, 1, 2], ["spider_silk", 0.8, 1, 3], ["venom_gland", 0.2, 1, 1]]},
	"giant_venom_spider": {"of": "spiders", "like": "big", "display_name": "Giant Venom Spider", "body": "venom", "stance": "venom", "carries": "-", "book_order": 83, "is_boss": true, "sizes": Vector2(1.72, 1.72), "skins": Vector2.ZERO, "sounds": "spider", "pitch": 0.5, "bleeds": &"ichor", "max_health": 460.0, "armor": 5.0, "chase_speed": 62.0, "attack_range": 60.0, "bursts": 46.0,
		"box": [Rect2(-36, -48, 72, 48), Rect2(-32, -50, 64, 50)], "ground": Vector2(27.0, 12.0), "shadow_width": 72.0, "bar_height": 64.0,
		"kind": "Spider", "habitat": "White groves", "lore": "The small ones bring it food. If there isn't any, they are the food.",
		"advice": "Three spits, one after the other: walk to the side, all the time. And don't be near when it dies.",
		"moves": [
			{"id": &"stab", "kind": S, "clip": "stab", "damage": 17.0, "poison": 2.0, "reach": 66.0, "width": 90.0, "to_range": 62.0, "cooldown": 1.7, "rest": 0.9, "lunge": 100.0, "next": [&"bite"], "next_chance": 0.5, "shake": 0.8, "push": 60.0},
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 17.0, "poison": 5.0, "reach": 60.0, "width": 80.0, "to_range": 62.0, "cooldown": 4.0, "rest": 1.3, "lunge": 180.0},
			{"id": &"spit", "kind": SHOT, "clip": "spit", "damage": 12.0, "poison": 3.0, "shot": &"fire", "tone": &"venom", "from_range": 50.0, "to_range": 260.0, "cooldown": 3.5, "rest": 0.9, "count": 5, "spread": 15.0, "shot_speed": 160.0},
			{"id": &"pools", "kind": MonsterMove.Kind.GROUND, "clip": "spit", "damage": 14.0, "width": 28.0, "count": 5, "late": 0.95, "tone": &"venom", "from_range": 40.0, "to_range": 300.0, "below": 0.65, "cooldown": 10.0, "weight": 2.0, "rest": 1.0},
			{"id": &"pounce", "kind": MonsterMove.Kind.LEAP, "clip": "pounce", "damage": 23.0, "reach": 190.0, "width": 38.0, "from_range": 70.0, "to_range": 210.0, "cooldown": 8.0, "weight": 1.3, "rest": 1.3, "sign": true, "shake": 3.0, "push": 170.0, "tone": &"venom"}],
		"drops": [["venom_gland", 1.0, 3, 5], ["spider_silk", 1.0, 3, 6], ["chitin_plate", 0.8, 1, 2], ["blood_shard", 0.7, 1, 1]]},
	"spider_broodmother": {"of": "spiders", "like": "giant", "display_name": "The Broodmother", "body": "brood", "stance": "brood", "carries": "-", "book_order": 61, "sounds": "brood", "bleeds": &"ichor", "max_health": 1600.0, "armor": 12.0, "chase_speed": 60.0, "wander_speed": 20.0,
		"box": [Rect2(-60, -128, 120, 110), Rect2(-54, -128, 108, 110)], "ground": Vector2(44.0, 20.0), "shadow_width": 190.0, "bar_height": 150.0, "attack_range": 100.0, "brain": "res://game/monsters/bosses/spider_broodmother.gd",
		"kind": "Spider", "habitat": "Her nest, in the whitest part of the wood", "lore": "She has nine hundred children and loves all of them. Then she is hungry again.",
		"advice": "Between her legs there is room to stand. Burst the eggs before they open. She climbs up out of sight: watch the shadow, not the sky. Fire is best.",
		"moves": [
			{"id": &"spear", "kind": L, "clip": "spear", "damage": 25.0, "reach": 150.0, "width": 14.0, "to_range": 145.0, "cooldown": 3.0, "rest": 0.9, "sign": true, "shake": 2.6, "push": 150.0, "tone": &"venom"},
			{"id": &"rake", "kind": S, "clip": "rake", "damage": 19.0, "reach": 130.0, "width": 150.0, "to_range": 120.0, "cooldown": 4.0, "weight": 1.3, "rest": 1.0, "lunge": 90.0, "shake": 1.6, "push": 160.0},
			{"id": &"webs", "kind": SHOT, "clip": "web", "damage": 8.0, "chill": 3.0, "shot": &"fire", "tone": &"web", "count": 7, "spread": 17.0, "from_range": 40.0, "to_range": 400.0, "cooldown": 9.0, "weight": 1.4, "rest": 0.8, "shot_speed": 150.0},
			{"id": &"rain", "kind": MonsterMove.Kind.GROUND, "clip": "rain", "damage": 17.0, "width": 27.0, "count": 4, "late": 1.05, "tone": &"venom", "from_range": 40.0, "to_range": 420.0, "cooldown": 11.0, "weight": 1.5, "rest": 1.0},
			{"id": &"lay", "kind": MonsterMove.Kind.CALL, "clip": "lay", "count": 0, "to_range": 420.0, "below": 0.66, "cooldown": 21.0, "weight": 7.0, "rest": 1.0},
			{"id": &"crush", "kind": MonsterMove.Kind.LEAP, "clip": "crush", "damage": 36.0, "reach": 300.0, "width": 66.0, "from_range": 50.0, "to_range": 360.0, "below": 0.33, "cooldown": 12.0, "weight": 5.0, "rest": 1.6, "sign": true, "shake": 7.0, "push": 270.0, "tone": &"venom"}],
		"drops": [["brood_fang", 1.0, 1, 2], ["spider_silk", 1.0, 8, 14], ["chitin_plate", 1.0, 5, 8], ["venom_gland", 1.0, 3, 5], ["blood_shard", 1.0, 2, 3]]},

	"spider_egg": {"of": "spiders", "like": "small", "display_name": "Spider Egg", "body": "egg", "stance": "egg", "carries": "-", "sizes": Vector2(0.95, 1.1), "skins": Vector2.ZERO, "sounds": "spider", "pitch": 1.5, "bleeds": &"ichor", "max_health": 30.0, "max_poise": 999.0, "chase_speed": 0.0, "wander_speed": 0.0, "knockback": 0.0, "bulk": 1, "follows": false, "damage": 0.0,
		"box": [Rect2(-12, -26, 24, 26), Rect2(-12, -26, 24, 26)], "ground": Vector2(10.0, 5.0), "shadow_width": 26.0, "bar_height": 32.0, "brain": "res://game/monsters/bosses/spider_egg.gd", "moves": [], "drops": []},

	# ------------------------------------------------------------------ the sick forest's own two
	"spore_crawler": {"of": "nature", "like": "small", "display_name": "Spore Crawler", "body": "spore", "stance": "spore", "carries": "-", "book_order": 43, "sizes": Vector2(0.9, 1.1), "skins": Vector2.ZERO, "sounds": "root", "pitch": 1.5, "bleeds": &"sap", "max_health": 26.0, "chase_speed": 40.0, "bulk": 1, "bursts": 32.0, "attack_range": 24.0,
		"box": [Rect2(-13, -20, 26, 20), Rect2(-11, -21, 22, 21)], "ground": Vector2(11.0, 5.0), "shadow_width": 24.0, "bar_height": 27.0,
		"kind": "Corrupted", "habitat": "Rotten wood", "lore": "Under the mushrooms there was a hedgehog once. Maybe there still is.",
		"advice": "It dies in a cloud, and the cloud is worse than the crawler. Hit it and step back.",
		"moves": [
			{"id": &"bite", "kind": S, "clip": "bite", "damage": 6.0, "poison": 2.0, "reach": 26.0, "width": 80.0, "to_range": 25.0, "cooldown": 1.4, "rest": 1.4, "lunge": 80.0},
			{"id": &"puff", "kind": MonsterMove.Kind.CLOUD, "clip": "spit", "damage": 5.0, "reach": 20.0, "width": 26.0, "late": 4.0, "tone": &"thorn", "to_range": 52.0, "cooldown": 9.0, "weight": 1.2, "rest": 1.4}],
		"drops": [["foul_spore", 0.6, 1, 2], ["mushrooms", 0.4, 1, 1]]},
	"corrupted_bloom": {"of": "nature", "like": "man", "display_name": "Corrupted Bloom", "body": "bloom", "stance": "bloom", "carries": "-", "book_order": 40, "sizes": Vector2(0.92, 1.1), "skins": Vector2.ZERO, "sounds": "root", "pitch": 0.8, "bleeds": &"sap", "max_health": 70.0, "chase_speed": 0.0, "wander_speed": 0.0, "knockback": 0.0, "attack_range": 58.0, "aggro_radius": 150.0,
		"box": [Rect2(-15, -50, 30, 50), Rect2(-15, -50, 30, 50)], "ground": Vector2(13.0, 7.0), "shadow_width": 34.0, "bar_height": 58.0,
		"kind": "Corrupted", "habitat": "Sick parts of the forest", "lore": "It is a flower. It has roots, leaves and a nice smell. It also has teeth, but look at the leaves!",
		"advice": "It can't walk. You can. Stay out of its reach and use a fire skill, or go in when it has just bitten.",
		"moves": [
			{"id": &"lash", "kind": S, "clip": "lash", "damage": 14.0, "reach": 60.0, "width": 60.0, "to_range": 58.0, "cooldown": 1.3, "rest": 1.4},
			{"id": &"spit", "kind": SHOT, "clip": "spit", "damage": 8.0, "poison": 2.0, "shot": &"fire", "tone": &"thorn", "count": 3, "spread": 18.0, "from_range": 50.0, "to_range": 190.0, "cooldown": 2.4, "rest": 1.2, "shot_speed": 150.0},
			{"id": &"burst", "kind": MonsterMove.Kind.CLOUD, "clip": "burst", "damage": 6.0, "reach": 0.0, "width": 44.0, "late": 5.0, "tone": &"thorn", "to_range": 60.0, "cooldown": 12.0, "weight": 1.4, "rest": 1.6}],
		"drops": [["weeping_sap", 0.7, 1, 2], ["foul_spore", 0.5, 1, 1], ["plant_fiber", 0.8, 2, 4]]},
}

## Who goes together (GoblinBand): file -> [people, zones, weight, by night, in the rain, a camp's?, [kind, least, most] ...]
const BANDS := {
	"goblin_raiders": ["goblins", Vector2i(2, 4), 1.0, 1.0, 1.0, false, ["goblin_scout", 1, 1], ["goblin_grunt", 4, 6], ["goblin_shieldbearer", 1, 2], ["goblin_archer", 2, 3], ["goblin_assassin", 0, 2]],
	"goblin_captains": ["goblins", Vector2i(3, 4), 0.6, 1.0, 1.0, false, ["goblin_captain", 1, 1], ["goblin_grunt", 6, 9], ["goblin_shieldbearer", 2, 3], ["goblin_spearman", 2, 3], ["goblin_archer", 3, 4], ["goblin_shaman", 1, 1]],
	"goblin_cutters": ["goblins", Vector2i(2, 4), 0.5, 2.0, 1.0, false, ["goblin_scout", 1, 1], ["goblin_assassin", 3, 4]],
	"dead_wanderers": ["dead", Vector2i(1, 4), 1.4, 2.5, 1.0, false, ["skeleton", 3, 5], ["rotting_corpse", 1, 2]],
	"dead_company": ["dead", Vector2i(2, 4), 1.2, 2.0, 1.0, false, ["skeleton", 5, 7], ["skeleton_archer", 2, 3], ["rotting_corpse", 1, 3]],
	"dead_march": ["dead", Vector2i(3, 4), 0.9, 2.0, 1.0, false, ["skeleton_knight", 1, 2], ["skeleton", 7, 11], ["skeleton_archer", 3, 5], ["rotting_corpse", 2, 4], ["necromancer", 1, 1]],
	"dead_wraiths": ["dead", Vector2i(2, 4), 0.35, 5.0, 1.0, false, ["forest_wraith", 2, 3]],
	"dead_camp_small": ["dead", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["skeleton", 5, 7], ["skeleton_archer", 2, 3], ["rotting_corpse", 2, 3], ["skeleton_knight", 0, 1]],
	"dead_camp_large": ["dead", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["skeleton", 8, 11], ["skeleton_archer", 3, 5], ["rotting_corpse", 2, 4], ["skeleton_knight", 2, 3], ["necromancer", 1, 1], ["forest_wraith", 0, 1]],
	"spider_brood": ["spiders", Vector2i(1, 4), 1.4, 1.6, 0.8, false, ["woodland_spider", 1, 1], ["spiderling", 5, 8]],
	"spider_hunters": ["spiders", Vector2i(2, 4), 1.2, 1.6, 0.8, false, ["woodland_spider", 3, 5], ["venom_spider", 1, 2]],
	"spider_swarm": ["spiders", Vector2i(3, 4), 0.9, 1.6, 0.8, false, ["armored_spider", 1, 1], ["webspinner", 1, 2], ["venom_spider", 1, 2], ["woodland_spider", 2, 4], ["spiderling", 8, 14]],
	"spider_camp_small": ["spiders", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["woodland_spider", 3, 4], ["webspinner", 1, 1], ["spiderling", 6, 9]],
	"spider_camp_large": ["spiders", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["woodland_spider", 4, 6], ["webspinner", 1, 2], ["venom_spider", 2, 3], ["armored_spider", 1, 2], ["spiderling", 8, 12]],
	"nature_sprouts": ["nature", Vector2i(1, 4), 1.4, 1.0, 1.4, false, ["rootling_wild", 4, 6], ["spore_crawler", 0, 2]],
	"nature_thorns": ["nature", Vector2i(2, 4), 1.2, 1.0, 1.4, false, ["rootling_wild", 3, 5], ["thornling", 2, 4], ["spore_crawler", 2, 3], ["corrupted_bloom", 0, 1]],
	"nature_wild": ["nature", Vector2i(3, 4), 0.9, 1.0, 1.4, false, ["bramble_beast", 1, 2], ["rootling_wild", 5, 8], ["thornling", 3, 4], ["spore_crawler", 2, 4]],
	"nature_walk": ["nature", Vector2i(3, 4), 0.5, 1.0, 1.4, false, ["corrupted_treant", 1, 1], ["rootling_wild", 6, 9], ["thornling", 2, 3]],
	"nature_camp_small": ["nature", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["rootling_wild", 5, 7], ["thornling", 2, 3], ["corrupted_bloom", 2, 2], ["spore_crawler", 1, 2]],
	"nature_camp_large": ["nature", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["rootling_wild", 7, 10], ["thornling", 3, 4], ["corrupted_bloom", 3, 4], ["spore_crawler", 2, 3], ["bramble_beast", 1, 2], ["corrupted_treant", 0, 1]],
	"beast_wolves": ["beasts", Vector2i(1, 4), 1.6, 1.8, 1.0, false, ["wild_wolf", 3, 5]],
	"beast_dires": ["beasts", Vector2i(3, 4), 1.0, 1.8, 1.0, false, ["dire_wolf", 1, 2], ["wild_wolf", 4, 6]],
	"beast_boars": ["beasts", Vector2i(1, 4), 1.2, 0.5, 1.0, false, ["wild_boar", 2, 4]],
	"beast_bear": ["beasts", Vector2i(2, 4), 0.8, 0.7, 1.0, false, ["grizzly", 1, 2]],
	"beast_camp_small": ["beasts", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["wild_wolf", 5, 7], ["dire_wolf", 0, 1]],
	"beast_camp_large": ["beasts", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["wild_wolf", 6, 8], ["dire_wolf", 2, 3]],
	"orc_party": ["orcs", Vector2i(2, 4), 1.2, 0.8, 1.0, false, ["orc_warrior", 4, 6], ["orc_shaman", 0, 1]],
	"orc_warband": ["orcs", Vector2i(3, 4), 1.2, 0.8, 1.0, false, ["orc_warrior", 4, 6], ["orc_berserker", 1, 2], ["orc_shieldguard", 1, 2], ["orc_shaman", 1, 1], ["war_boar", 1, 2]],
	"orc_breakers": ["orcs", Vector2i(4, 4), 0.8, 0.8, 1.0, false, ["ogre", 1, 1], ["orc_warrior", 6, 9], ["orc_berserker", 2, 3], ["orc_shaman", 1, 1], ["orc_shieldguard", 1, 2]],
	"orc_troll": ["orcs", Vector2i(3, 4), 0.5, 1.4, 1.6, false, ["forest_troll", 1, 2]],
	"orc_camp_small": ["orcs", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["orc_warrior", 5, 7], ["orc_shaman", 1, 1], ["orc_shieldguard", 1, 1], ["war_boar", 0, 1]],
	"orc_camp_large": ["orcs", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["orc_warrior", 7, 9], ["orc_shaman", 1, 2], ["orc_shieldguard", 1, 2], ["orc_berserker", 2, 3], ["war_boar", 1, 2], ["ogre", 0, 1]],
	"mire_hoppers": ["mire", Vector2i(1, 4), 1.5, 1.2, 2.2, false, ["mire_hopper", 3, 6], ["blood_leech", 0, 3]],
	"mire_hunters": ["mire", Vector2i(2, 4), 1.2, 1.2, 2.2, false, ["mire_spearman", 3, 5], ["mire_hopper", 2, 3], ["river_stalker", 0, 1]],
	"mire_raid": ["mire", Vector2i(3, 4), 0.9, 1.2, 2.2, false, ["mire_spearman", 4, 6], ["mire_shaman", 1, 1], ["venom_toad", 1, 2], ["mire_brute", 0, 1], ["mire_hopper", 2, 4]],
	"mire_stalkers": ["mire", Vector2i(2, 4), 0.6, 1.8, 1.4, false, ["river_stalker", 2, 3]],
	"mire_camp_small": ["mire", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["mire_spearman", 4, 6], ["mire_hopper", 3, 4], ["mire_shaman", 1, 1]],
	"mire_camp_large": ["mire", Vector2i(1, 4), 1.0, 1.0, 1.0, true, ["mire_spearman", 6, 8], ["mire_hopper", 3, 5], ["mire_shaman", 1, 2], ["venom_toad", 1, 2], ["mire_brute", 1, 1]],
}

var again := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "again" in args:
		again = args[-1]
	for id: String in NEW_ITEMS:
		if ResourceLoader.exists(ITEMS % id):
			continue
		var it := ItemData.new()
		it.id = StringName(id)
		it.display_name = NEW_ITEMS[id][0]
		it.description = NEW_ITEMS[id][1]
		it.icon = load("res://assets/art/items/%s.png" % id)
		it.max_stack = 9999
		_save(it, ITEMS % id)
	for file: String in KINDS:
		_monster(file, KINDS[file])
	for file: String in BANDS:
		_band(file, BANDS[file])
	quit()


func _band(file: String, q: Array) -> void:
	var path := "res://data/monsters/goblins/bands/%s.tres" % file
	if ResourceLoader.exists(path) and again != "bands":
		return
	var b := GoblinBand.new()
	b.id = StringName(file)
	b.faction = StringName(q[0])
	b.zones = q[1]
	b.weight = q[2]
	b.night = q[3]
	b.rain = q[4]
	b.camp = q[5]
	for row: Array in q.slice(6):
		b.kinds.append(load(MONSTERS % row[0]))
		b.least.append(row[1])
		b.most.append(row[2])
	_save(b, path)


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	print(path, " ", error_string(ResourceSaver.save(r, path)))


func _monster(file: String, given: Dictionary) -> void:
	var k: Dictionary = (SIZES.get(given.get("like", ""), {}) as Dictionary).duplicate()
	k.merge(given, true)
	if ResourceLoader.exists(MONSTERS % file) and again != k["of"] and again != file:
		return
	var d := MonsterData.new()
	d.id = StringName(file)
	d.faction = StringName(k["of"])
	for key: String in k:
		if key not in ["of", "box", "ground", "elements", "drops", "moves", "brain", "like"]:
			d.set(key, PackedInt32Array(k[key]) if key in ["rows", "arms"] else k[key])
	var weak := CALM.duplicate()
	weak.merge(WEAK[k["of"]], true)
	weak.merge(k.get("elements", {}), true)
	d.multipliers = weak
	d.hurt_side = k["box"][0]
	d.hurt_front = k["box"][1]
	d.ground_side = k["ground"]
	d.ground_front = k["ground"]
	d.poise_regen = 7.0
	d.mirror_west = false
	d.brain = load("res://game/monsters/goblins/goblin.gd" if not k.has("brain") else k["brain"])
	if not k.has("damage"):
		d.damage = float(k["moves"][0].get("damage", 5.0))
	for row: Dictionary in k["moves"]:
		var m := MonsterMove.new()
		for key: String in row:
			if key == "next":
				var ids: Array[StringName] = []
				ids.assign(row[key])
				m.next = ids
			elif key == "calls":
				m.calls = load(MONSTERS % row[key])
			else:
				m.set(key, row[key])
		d.moves.append(m)
	for q: Array in k["drops"]:
		var it: ItemData = load(ITEMS % q[0])
		if it == null:
			push_error("no such thing: " + String(q[0]))
			continue
		d.drop_items.append(it)
		d.drop_chances.append(q[1])
		d.drop_min.append(q[2])
		d.drop_max.append(q[3])
	_save(d, MONSTERS % file)
