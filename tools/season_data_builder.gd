extends SceneTree
## Makes the data of the four seasons (docs/seasons.md): items, crops, snow weather, the new monsters and
## their seasonal kinds, and data/seasons/*.tres. Files that exist are kept (designer edits). Run:
## godot --headless --path . --script res://tools/season_data_builder.gd

const ITEMS := "res://data/items/%s.tres"
const ICONS := "res://assets/art/items/%s.png"
const MONSTERS := "res://data/monsters/%s.tres"
const MONSTER_ART := "res://assets/art/monsters/%s/"

## Materials: [id, name, description].
const MATERIALS := [
	["frozen_gel", "Frozen Gel", "Slime gel that never thaws. It creaks when you hold it."],
	["frost_fang", "Frost Fang", "A Winterfang's tooth, cold enough to burn."],
	["amber_bark", "Amber Bark", "Autumn rootling bark, glowing with old sap."],
	["toxic_silk", "Toxic Silk", "Venomweaver thread. Handle it with gloves."],
	["mossback_hide", "Mossback Hide", "Boar hide with the forest still growing on it."],
	["frostbound_leather", "Frostbound Leather", "Goblin leather stiff with rime that won't melt."],
	["spider_silk", "Spider Silk", "Stronger than any linen thread."],
	["boar_hide", "Boar Hide", "Thick, bristly and tough."],
	["boar_tusk", "Boar Tusk", "Curved, and sharper than it looks."],
	["tattered_leather", "Tattered Leather", "Patches from a goblin's coat. Smells of it, too."],
	["primrose", "Primrose", "The first flower of spring. Healers ask for it."],
	["sunwort", "Sunwort", "Opens at noon in high summer. Good for wounds."],
	["dusk_shard", "Dusk Shard", "A splinter of the dark, warm to the touch. The old shrines take three."],
	["wisp_essence", "Wisp Essence", "A cold light that won't stay in the bottle."],
	["duskwood", "Duskwood", "Wood from the Warden. It is heavier at night."],
	["dusk_heart", "Dusk Heart", "It still beats, very slowly."],
	["nightbell", "Nightbell", "It opens only where no light falls."],
	["gloomcap", "Gloomcap", "Glows faintly. Not for eating."],
	["frostbloom", "Frostbloom", "A flower of ice that grows only in snow."],
]
## Food: [id, name, description, health, stamina].
const FOODS := [
	["wild_garlic", "Wild Garlic", "Sharp and green, from the spring woods.", 4.0, 6.0],
	["bilberries", "Bilberries", "A handful of summer. They stain the fingers.", 6.0, 8.0],
	["penny_bun", "Penny Bun", "The best mushroom of the autumn woods.", 8.0, 6.0],
	["rosehips", "Rosehips", "Red and sour, sweeter after a frost.", 5.0, 5.0],
	["cabbage", "Cabbage", "A heavy head of leaves.", 8.0, 5.0],
	["barley", "Barley", "For bread, porridge and ale.", 4.0, 8.0],
	["turnip", "Turnip", "Plain, filling, keeps for weeks.", 7.0, 5.0],
	["leek", "Leek", "It stands in the snow and doesn't mind.", 6.0, 6.0],
]
## Crops: [id, name, days to each stage, harvest, seasons, hardy].
const CROPS := [
	["cabbage", "Cabbage", [0, 1, 2, 4, 5], 1, [&"spring", &"autumn"], false],
	["barley", "Barley", [0, 1, 2, 3, 5], 2, [&"summer"], false],
	["turnip", "Turnip", [0, 1, 2, 3, 4], 1, [&"spring", &"autumn"], false],
	["leek", "Leek", [0, 1, 3, 4, 6], 1, [&"autumn", &"winter"], true],
]
const WEATHER := {
	"snow": {"display_name": "Snow", "snow": 0.45, "wind": 0.0, "clouds": 0.35, "dim": 0.14, "min_segments": 4,
		"max_segments": 10, "season_weights": [0.0, 5.5, 0.0, 0.0]},
	"blizzard": {"display_name": "Blizzard", "snow": 1.0, "wind": 1.0, "clouds": 0.4, "fog": 0.75, "dim": 0.34, "min_segments": 2,
		"max_segments": 5, "season_weights": [0.0, 1.8, 0.0, 0.0], "follows": [&"snow", &"overcast"]},
	"gloom": {"display_name": "Gloom", "fog": 1.0, "thick": 1.0, "wind": 0.18, "clouds": 0.2, "dim": 0.0, "min_segments": 5, "max_segments": 12,
		"fog_color": Color(0.46, 0.36, 0.62, 0.5), "season_weights": [0.0, 0.0, 0.0, 0.0, 7.0]},
}

## The three new beasts. `like`: numbers of another are the start; the rest overrides them.
const BASES := {
	"spider": {"display_name": "Woodland Spider", "book_order": 4, "kind": "VERMIN", "habitat": "DARK THICKETS",
		"lore": "It spins no web worth the name. It waits under roots with its legs folded, and what walks past does not walk far.",
		"advice": "It rears before it pounces: that is your moment. Its bite leaves venom, so take it on the shield.",
		"max_health": 20.0, "multipliers": {&"blunt": 1.4, &"slash": 1.0, &"pierce": 1.0, &"fire": 1.7}, "knockback": 140.0,
		"max_poise": 14.0, "poise_regen": 7.0, "vulnerable_time": 2.0, "interrupt_resistance": 1.0,
		"hurt_side": Rect2(-16, -25, 33, 23), "hurt_front": Rect2(-17, -26, 34, 24), "ground_side": Vector2(13, 6), "ground_front": Vector2(13, 6),
		"damage": 5.0, "wander_speed": 18.0, "chase_speed": 54.0, "aggro_radius": 85.0, "leash_radius": 200.0,
		"attack_range": 22.0, "hit_reach": 27.0, "attack_cooldown": 1.6, "attack_windup": 0.45, "lunge_speed": 120.0,
		"hit_poison": 1.0, "hit_poison_time": 4.0, "body_radius": 6.0, "shadow_width": 24.0, "bar_height": 32.0, "attack_hit_frame": 5,
		"fps": [12.0, 12.0, 11.0], "drops": [["spider_silk", 0.85, 1, 2]]},
	"boar": {"display_name": "Wild Boar", "book_order": 5, "kind": "BEAST", "habitat": "OAK GROVES",
		"lore": "Half a barrel of temper on short legs. It roots for acorns and gives way to nobody, least of all a man with a spear.",
		"advice": "It lowers its head, then comes like a cart downhill. Step aside, or meet it with a planted shield.",
		"max_health": 42.0, "multipliers": {&"blunt": 0.8, &"slash": 1.1, &"pierce": 1.5, &"fire": 1.1}, "knockback": 60.0,
		"armor": 3.0, "max_poise": 38.0, "poise_resistance": 0.15, "poise_regen": 6.0, "vulnerable_time": 2.6,
		"stagger_resistance": 1.1, "interrupt_resistance": 1.6,
		"hurt_side": Rect2(-22, -29, 46, 28), "hurt_front": Rect2(-11, -31, 22, 31), "ground_side": Vector2(21, 7), "ground_front": Vector2(10, 10),
		"damage": 11.0, "wander_speed": 16.0, "chase_speed": 48.0, "aggro_radius": 70.0, "leash_radius": 220.0,
		"attack_range": 32.0, "hit_reach": 32.0, "attack_cooldown": 2.4, "attack_windup": 0.6, "lunge_speed": 210.0,
		"body_radius": 8.0, "shadow_width": 32.0, "bar_height": 38.0, "attack_hit_frame": 5,
		"fps": [10.0, 9.0, 10.0], "drops": [["boar_hide", 0.85, 1, 1], ["boar_tusk", 0.5, 1, 2]]},
	"goblin": {"display_name": "Goblin", "book_order": 6, "kind": "GOBLINKIN", "habitat": "RUINS AND ROADSIDES",
		"lore": "They wear what travellers no longer need. Alone a goblin begs; three together call it a toll.",
		"advice": "Break the first one's nerve before his friends come round behind you. The club goes up, then down: be elsewhere.",
		"max_health": 28.0, "multipliers": {&"blunt": 1.0, &"slash": 1.3, &"pierce": 1.2, &"fire": 1.2}, "knockback": 120.0,
		"max_poise": 22.0, "poise_regen": 7.0, "vulnerable_time": 2.2, "stagger_resistance": 0.5, "interrupt_resistance": 1.3,
		"hurt_side": Rect2(-8, -30, 17, 30), "hurt_front": Rect2(-12, -31, 24, 31), "ground_side": Vector2(8, 5), "ground_front": Vector2(9, 5),
		"damage": 8.0, "wander_speed": 20.0, "chase_speed": 46.0, "aggro_radius": 100.0, "leash_radius": 250.0,
		"attack_range": 20.0, "hit_reach": 26.0, "attack_cooldown": 1.7, "attack_windup": 0.45, "lunge_speed": 50.0,
		"body_radius": 6.0, "shadow_width": 18.0, "bar_height": 40.0, "attack_hit_frame": 5,
		"fps": [10.0, 11.0, 10.0], "drops": [["tattered_leather", 0.8, 1, 1], ["stones", 0.4, 1, 2], ["torch", 0.12, 1, 1]]},
}
## The seasonal kinds: [base, then what differs; "special": what it always leaves].
const VARIANTS := {
	"frost_slime": ["slime", {"display_name": "Frost Slime", "book_order": 7, "kind": "OOZE", "habitat": "SNOWFIELDS, IN WINTER",
		"lore": "When the ponds freeze, some slimes freeze with them, and go on moving.",
		"advice": "Its touch chills to the bone and slows you. Bring fire: ice has no answer to it.",
		"max_health": 24.0, "damage": 6.0, "multipliers": {&"blunt": 1.4, &"slash": 0.9, &"pierce": 0.9, &"fire": 2.2},
		"max_poise": 18.0, "sure_on_ice": true, "hit_chill": 2.5}, "frozen_gel"],
	"winterfang": ["wolf", {"display_name": "Winterfang Wolf", "book_order": 8, "kind": "BEAST", "habitat": "DEEP SNOW, IN WINTER",
		"lore": "They come down with the first blizzard, white as breath. The forest wolves make room for them.",
		"advice": "You will hear it before you see it. A bitten leg is slow: fight with your back to a wall and a torch in hand.",
		"max_health": 42.0, "damage": 10.0, "multipliers": {&"blunt": 1.2, &"slash": 1.0, &"pierce": 1.2, &"fire": 1.9},
		"max_poise": 28.0, "chase_speed": 74.0, "sure_on_ice": true, "hit_chill": 2.0}, "frost_fang"],
	"autumn_rootling": ["rootling", {"display_name": "Autumn Rootling", "book_order": 9, "kind": "BLIGHTWOOD", "habitat": "TURNING GROVES, IN AUTUMN",
		"lore": "The sap goes down in autumn. In these it has gone bad, and glows.",
		"advice": "Tougher than its green kin, and drier: one good flame and it goes up like kindling.",
		"max_health": 54.0, "damage": 13.0, "multipliers": {&"blunt": 0.7, &"slash": 1.7, &"pierce": 0.6, &"fire": 3.0},
		"max_poise": 52.0, "armor": 5.0}, "amber_bark"],
	"venomweaver": ["spider", {"display_name": "Summer Venomweaver", "book_order": 10, "kind": "VERMIN", "habitat": "HOT THICKETS, IN SUMMER",
		"lore": "In the long heat a few of the brood turn purple and mean. Birds stop singing where one has settled.",
		"advice": "Its venom runs long. Don't trade blows: block or dodge the pounce, then strike while it gathers its legs.",
		"max_health": 36.0, "damage": 7.0, "max_poise": 22.0, "chase_speed": 60.0, "hit_poison": 2.0, "hit_poison_time": 6.0}, "toxic_silk"],
	"mossback": ["boar", {"display_name": "Spring Mossback", "book_order": 11, "kind": "BEAST", "habitat": "WET MEADOWS, IN SPRING",
		"lore": "Old boars sleep out the winter under the leaves. By spring the forest has begun to think they are part of it.",
		"advice": "The moss drinks fire and dulls the edge. Points get through. Let it charge itself tired.",
		"max_health": 70.0, "damage": 14.0, "armor": 7.0, "max_poise": 60.0,
		"multipliers": {&"blunt": 0.8, &"slash": 0.9, &"pierce": 1.6, &"fire": 0.7}}, "mossback_hide"],
	"frostbound_goblin": ["goblin", {"display_name": "Frostbound Goblin", "book_order": 12, "kind": "GOBLINKIN", "habitat": "FROZEN RUINS, IN WINTER",
		"lore": "Goblins who slept in the wrong cave. Whatever lives there let them go, but not all the way.",
		"advice": "Slow to fall, and its club bites with cold. Fire loosens what holds it together.",
		"max_health": 46.0, "damage": 11.0, "armor": 3.0, "max_poise": 34.0, "sure_on_ice": true, "hit_chill": 2.0,
		"multipliers": {&"blunt": 1.3, &"slash": 1.0, &"pierce": 1.0, &"fire": 2.0}}, "frostbound_leather"],
}

## What the dark makes of the common kinds (The Long Dusk): [base, name, place in the book, lore, advice].
const CORRUPTED := {
	"dusk_slime": ["slime", "Gloom Slime", 13, "It has drunk the fog, and the fog is still moving about in it.", "Stand by a light: it can't bear one. Out in the dark it is another matter."],
	"dusk_wolf": ["wolf", "Duskfang Wolf", 14, "The pack that didn't come home in autumn. They have come home now.", "They hit hardest where you can't see them. Carry a torch, and keep it lit."],
	"dusk_rootling": ["rootling", "Blighted Rootling", 15, "The grudge has got into the heartwood.", "Fire, always fire. In the light its bark goes soft."],
	"dusk_spider": ["spider", "Nightweaver", 16, "You feel the thread across your face before you see it.", "Its venom is as bad as ever. Fight it at a shrine or by a lantern."],
	"dusk_boar": ["boar", "Blackmane Boar", 17, "It no longer looks for acorns.", "Hear it, then step. Draw it into the light and put a point in its side."],
	"dusk_goblin": ["goblin", "Hollow Goblin", 18, "They come without a word now. Goblins are never without a word.", "Never let them ring you in the dark. Back to a fire, shield up."],
}
const WISP := {"display_name": "Gloom Wisp", "book_order": 19, "kind": "SPIRIT", "habitat": "THE FOG, IN THE LONG DUSK",
	"lore": "A hood with nobody in it, and two lights that look at you. Travellers follow them. That is the last anyone hears.",
	"advice": "Blunt things pass through it, fire and steel do not. It is fast and frail: strike first.",
	"max_health": 26.0, "multipliers": {&"blunt": 0.4, &"slash": 1.1, &"pierce": 0.8, &"fire": 2.4}, "knockback": 170.0,
	"max_poise": 14.0, "poise_regen": 8.0, "vulnerable_time": 2.0, "stagger_resistance": 0.0, "interrupt_resistance": 0.8,
	"hurt_side": Rect2(-10, -32, 20, 28), "hurt_front": Rect2(-10, -32, 20, 28), "ground_side": Vector2(8, 5), "ground_front": Vector2(8, 5),
	"damage": 11.0, "wander_speed": 24.0, "chase_speed": 62.0, "aggro_radius": 130.0, "leash_radius": 320.0,
	"attack_range": 20.0, "hit_reach": 26.0, "attack_cooldown": 1.5, "attack_windup": 0.4, "lunge_speed": 130.0, "sure_on_ice": true, "hit_chill": 1.5,
	"body_radius": 5.0, "shadow_width": 12.0, "bar_height": 42.0, "attack_hit_frame": 4, "bouncy": true, "corrupted": true,
	"fps": [8.0, 11.0, 11.0], "drops": [["wisp_essence", 0.8, 1, 1], ["dusk_shard", 0.6, 1, 1]]}
const WARDEN := {"display_name": "The Duskwarden", "book_order": 20, "kind": "BOSS", "habitat": "WHERE FOUR SHRINES BURN",
	"lore": "Before there was a town there was a wood, and the wood had a keeper. It has slept since the first axe. The shrines were not built to honour it. They were built to keep it down.",
	"advice": "Leave the violet rings before the roots come up. Fight by the shrine's light, bring fire, and don't be greedy: it has more time than you.",
	"max_health": 520.0, "multipliers": {&"blunt": 0.8, &"slash": 1.2, &"pierce": 0.7, &"fire": 1.8}, "knockback": 0.0, "armor": 5.0,
	"max_poise": 130.0, "poise_resistance": 0.2, "poise_regen": 6.0, "poise_regen_delay": 4.0, "vulnerable_time": 5.0, "is_boss": true,
	"cc_resistance": 0.8, "stagger_resistance": 99.0, "interrupt_resistance": 99.0,
	"hurt_side": Rect2(-22, -66, 44, 66), "hurt_front": Rect2(-24, -66, 48, 66), "ground_side": Vector2(24, 11), "ground_front": Vector2(24, 11),
	"damage": 24.0, "wander_speed": 10.0, "chase_speed": 27.0, "aggro_radius": 220.0, "leash_radius": 520.0,
	"attack_range": 40.0, "hit_reach": 48.0, "attack_cooldown": 2.4, "attack_windup": 0.8, "lunge_speed": 40.0,
	"body_radius": 16.0, "shadow_width": 58.0, "bar_height": 104.0, "attack_hit_frame": 5, "corrupted": true,
	"fps": [5.0, 6.5, 6.0], "drops": [["dusk_heart", 1.0, 1, 1], ["duskwood", 1.0, 3, 5], ["dusk_shard", 1.0, 5, 8], ["heartwood", 1.0, 2, 4]]}

const SEASONS := {
	"long_dusk": {"display_name": "The Long Dusk", "omen": "The sun did not come up", "color": Color("9a78c8"),
		"monsters": [["dusk_slime", 16, 2], ["dusk_wolf", 18, 3], ["dusk_rootling", 14, 1], ["dusk_spider", 12, 1], ["dusk_boar", 8, 1], ["dusk_goblin", 12, 3], ["gloom_wisp", 18, 2]],
		"critters": {&"butterfly": 0.0, &"dragonfly": 0.0, &"squirrel": 0.0, &"rabbit": 0.3, &"frog": 0.4, &"worm": 0.5, &"crow": 1.8, &"firefly": 1.2, &"fish": 0.6},
		"fish": {"old_mossback": 2.0, "gloomfin_eel": 2.4, "ghostscale_trout": 1.8, "silver_roach": 0.3, "lantern_koi": 1.6, "mud_carp": 0.5},
		"forage": [["nightbell", 90], ["gloomcap", 90]], "growth": 0.5, "wild_seeds": ["leek_seeds"], "kills_crops": true,
		"dusk_darkness": 0.72, "dusk_light": Color(0.82, 0.70, 1.0, 1), "night_light": Color(0.50, 0.43, 0.74, 1), "dread": true, "shrines": 8, "stay_near": 6,
		"drift": 34, "drift_colors": ["8a6ab8", "5e4d7a", "b79adf", "4a4766"],
		"wat_lines": ["I GO NO FURTHER THAN THE WALL", "KEEP A LIGHT ON YOU. ALWAYS", "SOMETHING WALKED ROUND THE TOWN LAST NIGHT", "MY GRANDFATHER SAW ONE OF THESE. HE NEVER SAID MORE", "THE OLD STONES ARE HUMMING"]},
	"spring": {"display_name": "Spring", "omen": "Rain, blossom, and things waking up", "color": Color("7fa35a"),
		"monsters": [["slime", 50, 2], ["wolf", 14, 3], ["rootling", 22, 1], ["spider", 12, 1], ["boar", 8, 1], ["mossback", 5, 1], ["goblin", 12, 3]],
		"critters": {&"rabbit": 1.7, &"squirrel": 1.5, &"butterfly": 1.4, &"frog": 1.6, &"worm": 1.5, &"dragonfly": 0.7, &"firefly": 0.6},
		"fish": {"silver_roach": 1.8, "reed_perch": 1.4, "spotted_tench": 1.5, "bog_pike": 0.8, "lantern_koi": 1.2, "barbed_catfish": 0.6},
		"forage": [["wild_garlic", 90], ["primrose", 110]], "growth": 1.5, "wild_seeds": ["carrot_seeds", "cabbage_seeds", "turnip_seeds"],
		"morning_fog": 0.1, "drift": 26, "drift_colors": ["e9a9bd", "f3d3db", "d98aa4", "f6ece6"],
		"wat_lines": ["ONE DOWN, ONE PLANTED", "THE SAP'S RISING", "MIND THE SLIMES, THEY LIKE THE WET", "GOOD WEATHER FOR TURNIPS", "BOARS WITH MOSS ON. I'VE SEEN THEM"]},
	"summer": {"display_name": "Summer", "omen": "Long days, short storms, too many legs", "color": Color("d6b14a"),
		"monsters": [["slime", 32, 2], ["wolf", 16, 3], ["rootling", 26, 1], ["spider", 22, 2], ["venomweaver", 10, 1], ["boar", 10, 1], ["goblin", 15, 3]],
		"critters": {&"butterfly": 2.2, &"firefly": 1.8, &"dragonfly": 2.0, &"frog": 1.2, &"worm": 0.6},
		"fish": {"lantern_koi": 1.8, "barbed_catfish": 1.7, "mud_carp": 1.4, "gloomfin_eel": 1.3, "ghostscale_trout": 0.4, "ashen_bream": 0.8},
		"forage": [["bilberries", 120], ["sunwort", 80]], "growth": 1.0, "wild_seeds": ["carrot_seeds", "barley_seeds"],
		"drift": 7, "drift_colors": ["8fae4c", "b8c768", "6f8f3a"],
		"wat_lines": ["TOO HOT FOR SWINGING AN AXE", "SHAKE YOUR BOOTS OUT. SPIDERS", "THUNDER'S COMING, MY KNEE SAYS", "THE BILBERRIES ARE RIPE", "LIGHT TILL LATE. MORE WORK, THEN"]},
	"autumn": {"display_name": "Autumn", "omen": "Fog in the morning, wolves at dusk", "color": Color("c07a3c"),
		"monsters": [["slime", 26, 2], ["wolf", 27, 3], ["rootling", 18, 1], ["autumn_rootling", 9, 1], ["spider", 12, 1], ["boar", 18, 2], ["goblin", 12, 3]],
		"critters": {&"squirrel": 2.0, &"crow": 1.8, &"butterfly": 0.4, &"firefly": 0.3, &"dragonfly": 0.4, &"rabbit": 0.9},
		"fish": {"gloomfin_eel": 1.8, "ironjaw_sturgeon": 1.5, "old_mossback": 1.3, "bog_pike": 1.5, "lantern_koi": 0.5, "silver_roach": 0.8},
		"forage": [["penny_bun", 100], ["mushrooms", 70], ["nuts", 110]], "growth": 1.0, "wild_seeds": ["turnip_seeds", "cabbage_seeds", "leek_seeds"],
		"morning_fog": 0.65, "drift": 64, "drift_colors": ["b5532a", "d0842f", "dfb04a", "8d3a24", "a8692f"],
		"wat_lines": ["STACK IT HIGH, WINTER'S COMING", "WOLVES LAST NIGHT. CLOSE", "PENNY BUNS UNDER THE OAKS", "SOW LEEKS. THEY STAND THE FROST", "CAN'T SEE MY OWN AXE IN THIS FOG"]},
	"winter": {"display_name": "Winter", "omen": "The ponds freeze. So do some of the monsters", "color": Color("9fb7c9"),
		"monsters": [["slime", 6, 2], ["frost_slime", 16, 2], ["wolf", 12, 3], ["winterfang", 9, 2], ["rootling", 8, 1], ["spider", 3, 1], ["boar", 6, 1], ["goblin", 6, 3], ["frostbound_goblin", 9, 2]],
		"critters": {&"butterfly": 0.0, &"firefly": 0.0, &"dragonfly": 0.0, &"frog": 0.0, &"worm": 0.0, &"fish": 0.4, &"rabbit": 1.2, &"crow": 1.3, &"squirrel": 0.4},
		"fish": {"ghostscale_trout": 2.4, "ashen_bream": 1.6, "ironjaw_sturgeon": 1.2, "mud_carp": 0.4, "lantern_koi": 0.0, "barbed_catfish": 0.3, "gloomfin_eel": 0.5, "spotted_tench": 0.3},
		"forage": [["rosehips", 90], ["frostbloom", 70]], "growth": 0.75, "kills_crops": true, "wild_seeds": ["leek_seeds"],
		"drift": 0, "drift_colors": [],
		"wat_lines": ["KEEP THOSE FIRES FED", "THE PONDS BEAR A MAN. NOT THE LAKE", "WHITE WOLVES. BIG ONES", "ONLY LEEKS GROW NOW", "MY BEARD'S FROZEN TO MY SCARF"]},
}
const ANIMS := {"walk": 0, "attack": 1, "death": 2}


func _initialize() -> void:
	build()
	quit()


static func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err == OK:
		res.take_over_path(path)
		print("made ", path)
	else:
		push_error("%s: %s" % [path, error_string(err)])


static func _item(id: String, title: String, text: String, kind: ItemData.Kind) -> void:
	if ResourceLoader.exists(ITEMS % id):
		return
	var item := ItemData.new()
	item.id = StringName(id)
	item.display_name = title
	item.description = text
	item.kind = kind
	item.icon = load(ICONS % id)
	item.max_stack = 9999 if kind == ItemData.Kind.MATERIAL else 99
	_save(item, ITEMS % id)


static func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/seasons"))
	for m: Array in MATERIALS:
		_item(m[0], m[1], m[2], ItemData.Kind.MATERIAL)
	for f: Array in FOODS:
		if not ResourceLoader.exists(ITEMS % f[0]):
			_item(f[0], f[1], f[2], ItemData.Kind.FOOD)
			var item := load(ITEMS % f[0]) as ItemData
			item.eat_health = f[3]
			item.eat_stamina = f[4]
			_save(item, ITEMS % f[0])
	_crops()
	_weather()
	for id: String in BASES:
		_monster(id, null, BASES[id], "")
	for id: String in VARIANTS:
		var v: Array = VARIANTS[id]
		_monster(id, load(MONSTERS % v[0]) as MonsterData, v[1], v[2])
	for id: String in CORRUPTED:
		_corrupt(id, CORRUPTED[id])
	_monster("gloom_wisp", null, WISP, "")
	if not ResourceLoader.exists(MONSTERS % "duskwarden"):
		_monster("duskwarden", null, WARDEN, "")
		var warden := load(MONSTERS % "duskwarden") as MonsterData
		warden.brain = load("res://game/monsters/duskwarden.gd")
		_save(warden, MONSTERS % "duskwarden")
	_lantern()
	for id: String in ["overcast", "fog", "thunderstorm"]: # what else The Long Dusk's sky does
		var w := load("res://data/weather/%s.tres" % id) as WeatherType
		if w.season_weights.size() == 4:
			w.season_weights.append({"overcast": 1.2, "fog": 1.8, "thunderstorm": 0.6}[id])
			_save(w, "res://data/weather/%s.tres" % id)
	for id: String in SEASONS:
		_season(id, SEASONS[id])


## A corrupted kind: half as strong again as its base, with a dusk shard in it.
static func _corrupt(id: String, row: Array) -> void:
	var base := load(MONSTERS % row[0]) as MonsterData
	var weak := base.multipliers.duplicate()
	weak[&"fire"] = maxf(float(weak.get(&"fire", 1.0)), 1.6)
	_monster(id, base, {"display_name": row[1], "book_order": row[2], "kind": "CORRUPTED", "habitat": "THE DARK, IN THE LONG DUSK",
		"lore": row[3], "advice": row[4], "corrupted": true, "multipliers": weak, "max_health": roundf(base.max_health * 1.7),
		"damage": roundf(base.damage * 1.45), "max_poise": roundf(base.max_poise * 1.4), "chase_speed": base.chase_speed * 1.08,
		"aggro_radius": base.aggro_radius * 1.25}, "")
	var data := load(MONSTERS % id) as MonsterData
	if data.drop_items.is_empty():
		data.drop_items = base.drop_items.duplicate()
		data.drop_chances = base.drop_chances.duplicate()
		data.drop_min = base.drop_min.duplicate()
		data.drop_max = base.drop_max.duplicate()
		data.drop_items.push_front(load(ITEMS % "dusk_shard"))
		data.drop_chances.insert(0, 0.55)
		data.drop_min.insert(0, 1)
		data.drop_max.insert(0, 1)
		_save(data, MONSTERS % id)


## The lantern: made at the workbench, reaches further than a torch, burns a whole evening, and minds no rain.
static func _lantern() -> void:
	if not ResourceLoader.exists(ITEMS % "horn_lantern"):
		var item := (load(ITEMS % "torch") as ItemData).duplicate() as ItemData
		item.id = &"horn_lantern"
		item.display_name = "Horn Lantern"
		item.description = "Thin horn round a slow flame. Reaches further than a torch and burns five times as long."
		item.icon = load(ICONS % "horn_lantern")
		item.held_texture = load("res://assets/art/items/horn_lantern_held.png")
		item.grip = Vector2(5, 2)
		item.light_point = Vector2(5, 9)
		item.light_radius = 118.0
		item.light_seconds = 1000.0
		item.max_stack = 5
		_save(item, ITEMS % "horn_lantern")
	if not ResourceLoader.exists("res://data/recipes/horn_lantern.tres"):
		var r := Recipe.new()
		r.id = &"horn_lantern"
		r.result = load(ITEMS % "horn_lantern")
		r.station = &"workbench"
		r.category = "Fire and light"
		for need: Array in [["stones", 3], ["sticks", 2], ["charcoal", 2], ["plant_fiber", 2]]:
			r.ingredients.append(load(ITEMS % need[0]))
			r.amounts.append(need[1])
		_save(r, "res://data/recipes/horn_lantern.tres")


static func _crops() -> void:
	for c: Array in CROPS:
		var id: String = c[0]
		_item(id + "_seeds", c[1] + " Seeds", "Grows in %s. Water daily." % " and ".join(PackedStringArray(c[4])), ItemData.Kind.SEED)
		var seeds := load(ITEMS % (id + "_seeds")) as ItemData
		if seeds.crop == &"":
			seeds.crop = StringName(id)
			_save(seeds, ITEMS % (id + "_seeds"))
		var path := "res://data/crops/%s.tres" % id
		if ResourceLoader.exists(path):
			continue
		var crop := CropData.new()
		crop.id = StringName(id)
		crop.display_name = c[1]
		for i in 5:
			crop.stages.append(load("res://assets/art/farming/%s_%d.png" % [id, i]))
		crop.stage_days.assign(c[2])
		crop.harvest_count = c[3]
		crop.harvest_item = load(ITEMS % id)
		crop.seasons.assign(c[4])
		crop.hardy = c[5]
		crop.seed_item = seeds
		_save(crop, path)
	var carrot := load("res://data/crops/carrot.tres") as CropData
	if carrot.seasons.is_empty():
		carrot.seasons = [&"spring", &"summer", &"autumn"]
		carrot.seed_item = load(ITEMS % "carrot_seeds")
		_save(carrot, "res://data/crops/carrot.tres")


static func _weather() -> void:
	for id: String in WEATHER:
		var path := "res://data/weather/%s.tres" % id
		if ResourceLoader.exists(path):
			continue
		var w := WeatherType.new()
		w.id = StringName(id)
		w.icon = load("res://assets/art/weather/icon_%s.png" % id)
		for field: String in WEATHER[id]:
			if field == "follows":
				w.follows.assign(WEATHER[id][field])
			elif field == "season_weights":
				w.season_weights = PackedFloat32Array(WEATHER[id][field])
			else:
				w.set(field, WEATHER[id][field])
		_save(w, path)


static func _frames(id: String, fps: Array) -> SpriteFrames:
	var art := MONSTER_ART % id
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(art + "frames.json"))
	var cell := int(info["cell"])
	var counts: Dictionary = info["anims"]
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var one_view := not counts.has("walk_east")
	for key: String in counts:
		var base := key.get_slice("_", 0)
		var anim := StringName(base if one_view else key)
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(fps[ANIMS[base]]))
		frames.set_animation_loop(anim, base == "walk")
		var tex := load(art + key + ".png") as Texture2D
		for i in int(counts[key]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cell, 0, cell, cell)
			frames.add_frame(anim, at)
	var path := art + id + "_frames.tres"
	_save(frames, path)
	return load(path) as SpriteFrames


static func _monster(id: String, base: MonsterData, fields: Dictionary, special: String) -> void:
	var path := MONSTERS % id
	if ResourceLoader.exists(path):
		return
	var data := (base.duplicate() as MonsterData) if base else MonsterData.new()
	data.id = StringName(id)
	var fps: Array = fields.get("fps", [10.0, 11.0, 10.0])
	if base:
		fps = []
		for a: String in ANIMS:
			for name: String in base.frames.get_animation_names():
				if name.begins_with(a):
					fps.append(base.frames.get_animation_speed(name))
					break
	data.frames = _frames(id, fps)
	for field: String in fields:
		if field not in ["fps", "drops"]:
			data.set(field, fields[field])
	if base == null:
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MONSTER_ART % id + "frames.json"))
		data.sprite_offset = Vector2(0, float(info["cell"]) / 2.0 - float(info["base"]) + 1.0)
	var items: Array[ItemData] = []
	var chances := PackedFloat32Array()
	var least := PackedInt32Array()
	var most := PackedInt32Array()
	if special != "": # its own material always, and what its common kin leave
		items.append(load(ITEMS % special))
		chances.append(1.0)
		least.append(1)
		most.append(2)
		items.append_array(base.drop_items)
		chances.append_array(base.drop_chances)
		least.append_array(base.drop_min)
		most.append_array(base.drop_max)
	for d: Array in fields.get("drops", []):
		items.append(load(ITEMS % d[0]))
		chances.append(d[1])
		least.append(d[2])
		most.append(d[3])
	data.drop_items = items
	data.drop_chances = chances
	data.drop_min = least
	data.drop_max = most
	_save(data, path)


static func _season(id: String, from: Dictionary) -> void:
	var path := "res://data/seasons/%s.tres" % id
	if ResourceLoader.exists(path):
		return
	var s := SeasonData.new()
	s.id = StringName(id)
	s.mark = load("res://assets/art/ui/hud/season_%s.png" % id)
	for field: String in ["display_name", "omen", "color", "critters", "fish", "growth", "morning_fog", "drift",
			"kills_crops", "dusk_darkness", "dusk_light", "night_light", "dread", "shrines", "stay_near"]:
		if from.has(field):
			s.set(field, from[field])
	s.wat_lines = PackedStringArray(from["wat_lines"])
	var colors := PackedColorArray()
	for c: String in from["drift_colors"]:
		colors.append(Color(c))
	s.drift_colors = colors
	var kinds: Array[MonsterData] = []
	var counts := PackedInt32Array()
	var packs := PackedInt32Array()
	for m: Array in from["monsters"]:
		kinds.append(load(MONSTERS % m[0]))
		counts.append(m[1])
		packs.append(m[2])
	s.monsters = kinds
	s.monster_counts = counts
	s.monster_packs = packs
	var wild: Array[ItemData] = []
	var many := PackedInt32Array()
	for f: Array in from["forage"]:
		wild.append(load(ITEMS % f[0]))
		many.append(f[1])
	s.forage = wild
	s.forage_counts = many
	var seeds: Array[ItemData] = []
	for n: String in from["wild_seeds"]:
		seeds.append(load(ITEMS % n))
	s.wild_seeds = seeds
	_save(s, path)
