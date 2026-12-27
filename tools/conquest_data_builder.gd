extends SceneTree
## Makes the figurines, abilities, bonuses and rules of Crown & Conquest once (docs/conquest.md); files that are there are kept
## (designer edits), unless run with `-- force`. godot --headless --path . --script res://tools/conquest_data_builder.gd
## A figurine's numbers: its class's (ROLES) x its rarity's (RARITY) x its own two factors x its tuning (tools/conquest_tuning.json,
## written by tools/conquest_balance.gd).

const A := FigurineAbility.Aim
const R := FigurineData.Role
const D := FigurineEffect.Kind.DAMAGE
const H := FigurineEffect.Kind.HEAL
const S := FigurineEffect.Kind.SHIELD
const ST := FigurineEffect.Kind.STATUS
const L := FigurineEffect.Kind.LEECH
const X := FigurineEffect.Kind.SACRIFICE
const K := FigurineEffect.Kind.EXECUTE
const OUT := "res://data/conquest/"
const TUNING := "res://tools/conquest_tuning.json"

const RARITY := [1.44, 1.44, 1.74, 2.06, 2.4, 2.85] ## health and damage, each
# health, damage, attacks/s, range, armor, magic, tiles/s, crit
const ROLES := {
	R.GUARDIAN: [112, 6, 0.7, 1, 4, 1, 1.3, 0.03], R.WARRIOR: [72, 7.5, 0.9, 1, 1.5, 0, 1.6, 0.07], R.ARCHER: [35.5, 5.7, 0.8, 4, 0, 0, 1.4, 0.08],
	R.ASSASSIN: [58, 9.5, 1.15, 1, 0, 0, 2.2, 0.2], R.CAVALRY: [84, 9, 0.85, 1, 2, 0, 2.3, 0.07], R.SPEARMAN: [64, 7.2, 0.8, 2, 1, 0, 1.4, 0.05],
	R.SUPPORT: [56, 5, 0.8, 2, 1, 1, 1.5, 0.05], R.HEALER: [48, 4.5, 0.7, 3, 0, 2, 1.5, 0.03], R.CONTROLLER: [50, 7, 0.7, 4, 0, 2, 1.4, 0.05],
	R.SUMMONER: [58, 6.5, 0.7, 3, 0, 2, 1.4, 0.05], R.COMMANDER: [84, 8.5, 0.8, 1, 2.5, 1, 1.4, 0.08], R.MONSTER: [90, 9, 0.9, 1, 0.5, 0, 2.0, 0.08],
}
const ABILITIES := { # name, words, aim, effects [kind, power, status, seconds], {the rest}
	"stand_together": ["Stand Together", "He and the friends beside him get better armor for a while.", A.FRIENDS, [[ST, 1.5, "guard", 4.0]], {}],
	"hard_blow": ["Hard Blow", "One strong hit.", A.TARGET, [[D, 2.1]], {}],
	"spear_wall": ["Spear Wall", "Stops riders who charge at him, and hurts them.", A.BRACE, [[ST, 0.0, "stun", 1.2]], {"power": 0.28}],
	"two_arrows": ["Two Arrows", "Two arrows at once.", A.TARGET, [[D, 1.9]], {"reach": 5}],
	"knights_oath": ["Young Oath", "He covers himself with his shield and hits harder.", A.SELF, [[S, 0.22], [ST, 0.2, "might", 4.0]], {}],
	"come_on": ["Come On!", "Enemies next to him must fight him. A shield covers him.", A.AROUND, [[ST, 0.0, "taunt", 2.5]], {"self": [[S, 0.15]]}],
	"sweep": ["Wide Sweep", "Hits all enemies around him.", A.AROUND, [[D, 1.4]], {}],
	"quick_knife": ["Quick Knife", "Jumps to a weak enemy at the back.", A.LEAP, [[D, 1.7]], {"reach": 9, "cooldown": 6.0}],
	"head_shot": ["Stone to the Head", "A stone that stuns.", A.TARGET, [[D, 1.2], [ST, 0.0, "stun", 0.9]], {"reach": 5}],
	"split_armor": ["Split Armor", "A heavy axe blow. The enemy's armor is broken for a while.", A.TARGET, [[D, 1.7], [ST, 3.0, "broken", 5.0]], {}],
	"brace": ["Long Pike", "Stops riders who charge at him, and hurts them badly.", A.BRACE, [[ST, 0.0, "stun", 1.8]], {"power": 0.4}],
	"all_at_once": ["All at Once", "He and the friends beside him hit faster for a while.", A.FRIENDS, [[ST, 0.22, "haste", 3.5]], {}],
	"net": ["Net", "A net holds one enemy where it stands.", A.TARGET, [[D, 0.6], [ST, 0.0, "root", 2.4], [ST, 0.25, "slow", 2.4]], {"reach": 4}],
	"heavy_bolt": ["Heavy Bolt", "Slow to load, but it hits very hard.", A.TARGET, [[D, 2.6]], {"reach": 5}],
	"wild_swings": ["Wild Swings", "He hits much faster for a while.", A.SELF, [[ST, 0.5, "haste", 3.0]], {}],
	"boar_rush": ["Boar Rush", "Runs into the enemy and knocks it down.", A.CHARGE, [[D, 1.8], [ST, 0.0, "stun", 0.8]], {"reach": 9, "cooldown": 6.0}],
	"kings_wall": ["King's Wall", "He and the friends beside him get a shield.", A.FRIENDS, [[S, 0.13]], {}],
	"hunters_arrow": ["Hunter's Arrow", "An arrow that leaves a bleeding wound.", A.TARGET, [[D, 1.4], [ST, 0.3, "bleed", 4.0]], {"reach": 5}],
	"great_sweep": ["Long Sweep", "His long sword hits all enemies around him, hard.", A.AROUND, [[D, 1.8]], {}],
	"mend": ["Healing Hands", "Heals the friend who is hurt the most.", A.FRIEND, [[H, 5.5]], {"reach": 4, "cooldown": 2.0}],
	"bite": ["Bite", "Every bite bleeds.", A.ON_HIT, [[ST, 0.14, "bleed", 3.0]], {}],
	"dirty_arrows": ["Dirty Arrows", "Every arrow is a little poisoned.", A.ON_HIT, [[ST, 0.12, "poison", 3.0]], {}],
	"poke": ["Poke", "Two quick stabs from the second row.", A.TARGET, [[D, 1.8]], {"reach": 2}],
	"lance_charge": ["Charge", "Rides fast into the enemy. Hits hard and stuns.", A.CHARGE, [[D, 2.2], [ST, 0.0, "stun", 1.0]], {"reach": 9, "cooldown": 5.0}],
	"dirty_blow": ["Dirty Blow", "A very hard hit. It costs him some health.", A.TARGET, [[D, 2.8]], {"self": [[X, 0.07]]}],
	"knife_in_the_back": ["Knife in the Back", "Jumps to a weak enemy at the back. The wound bleeds.", A.LEAP, [[D, 1.6], [ST, 0.3, "bleed", 4.0]], {"reach": 9, "cooldown": 6.0}],
	"spider_bite": ["Spider Bite", "A bite with strong poison.", A.TARGET, [[D, 0.9], [ST, 0.45, "poison", 5.0]], {}],
	"grasping_roots": ["Grasping Roots", "Roots hold an enemy and those beside it.", A.AREA, [[D, 0.6], [ST, 0.0, "root", 1.8]], {"reach": 4}],
	"hook": ["Hook", "Pulls at the enemy: a hard hit, and it is slow after.", A.TARGET, [[D, 1.7], [ST, 0.35, "slow", 3.0]], {"reach": 2}],
	"hunt": ["Hunt", "Jumps at an enemy and hangs on to its leg.", A.LEAP, [[D, 1.4], [ST, 0.4, "slow", 3.0]], {"reach": 5, "cooldown": 5.0}],
	"cheer": ["For the Village!", "Friends near him hit harder and faster.", A.FRIENDS, [[ST, 0.14, "might", 4.5], [ST, 0.12, "haste", 4.5]], {"radius": 2}],
	"pinning_shot": ["Pinning Shot", "A strong arrow. The enemy can not walk for a while.", A.TARGET, [[D, 2.0], [ST, 0.0, "root", 2.0]], {"reach": 5}],
	"stink_pot": ["Stink Pot", "A pot of something bad. Poisons and slows all who stand there.", A.AREA, [[D, 0.5], [ST, 0.22, "poison", 4.0], [ST, 0.25, "slow", 3.0]], {"reach": 4}],
	"battle_fury": ["Battle Fury", "He gets angry: harder and faster blows.", A.SELF, [[ST, 0.35, "might", 4.0], [ST, 0.25, "haste", 4.0]], {}],
	"prayer": ["Battle Prayer", "Friends near him get a shield and better armor.", A.FRIENDS, [[S, 0.1], [ST, 2.0, "guard", 4.0]], {"radius": 2}],
	"royal_charge": ["Royal Charge", "A charge in full armor. Hits very hard and stuns.", A.CHARGE, [[D, 2.6], [ST, 0.0, "stun", 1.3]], {"reach": 9, "cooldown": 5.0}],
	"rise_again": ["Up Again", "Falls, and gets up again. Once.", A.RISE, [], {"power": 0.45}],
	"foul_end": ["Foul End", "When it dies, all enemies beside it are poisoned.", A.ON_DEATH, [[D, 1.0], [ST, 0.5, "poison", 5.0]], {}],
	"howl": ["Howl", "Friends near hit faster.", A.FRIENDS, [[ST, 0.28, "haste", 4.0]], {"radius": 2}],
	"shield_order": ["Shields Up!", "Friends near him get much better armor and a small shield.", A.FRIENDS, [[ST, 3.0, "guard", 5.0], [S, 0.07]], {"radius": 2}],
	"thorn_skin": ["Thorn Skin", "Whoever hits him from close gets hurt too.", A.WHEN_HIT, [[D, 0.4]], {}],
	"duel": ["Duel", "A fine hit. The enemy must fight him and nobody else.", A.TARGET, [[D, 2.0], [ST, 0.0, "taunt", 3.0]], {}],
	"green_salve": ["Green Salve", "Heals all friends near a little.", A.FRIENDS, [[H, 2.4]], {"radius": 2, "cooldown": 3.0}],
	"grave_arrows": ["Grave Arrows", "Old, dirty arrows. Every hit is poison.", A.ON_HIT, [[ST, 0.18, "poison", 3.0]], {}],
	"fire_pot": ["Fire Pot", "Breaks on a tile. All enemies there burn.", A.AREA, [[D, 1.2], [ST, 0.4, "burn", 4.0]], {"reach": 4}],
	"shadow_step": ["Shadow Step", "Jumps to a weak enemy at the back. Hits much harder if it is almost dead.", A.LEAP, [[D, 2.0], [K, 1.4]], {"reach": 9, "cooldown": 5.0}],
	"frost_blow": ["Frost Blow", "Cold steel. All enemies around him freeze for a moment.", A.AROUND, [[D, 1.2], [ST, 0.0, "freeze", 1.2]], {"cooldown": 5.0}],
	"war_cry": ["War Cry", "Friends near him go wild: faster and harder blows.", A.FRIENDS, [[ST, 0.35, "haste", 4.5], [ST, 0.12, "might", 4.5]], {"radius": 2}],
	"ground_slam": ["Ground Slam", "Hits the ground. All enemies around are stunned.", A.AROUND, [[D, 1.2], [ST, 0.0, "stun", 1.2]], {"cooldown": 5.0}],
	"cold_touch": ["Cold Touch", "Flies to a weak enemy and drinks its life.", A.LEAP, [[D, 1.9], [L, 0.8]], {"reach": 9, "cooldown": 5.0}],
	"web": ["Web", "A web holds all enemies on a tile and around it. It is poisonous.", A.AREA, [[D, 0.5], [ST, 0.0, "root", 2.0], [ST, 0.2, "poison", 4.0]], {"reach": 4}],
	"blood_drinker": ["Blood Drinker", "Every hit heals him.", A.ON_HIT, [[L, 0.35]], {}],
	"black_charge": ["Black Charge", "The hardest charge there is. It costs him some health.", A.CHARGE, [[D, 3.1], [ST, 0.0, "stun", 1.2]], {"reach": 9, "cooldown": 5.0, "self": [[X, 0.08]]}],
	"lightning": ["Lightning", "Jumps from one enemy to the next, four at most.", A.CHAIN, [[D, 1.5], [ST, 0.0, "stun", 0.4]], {"reach": 4, "count": 4}],
	"arrow_storm": ["Arrow Storm", "Arrows fall on a tile and all around it.", A.AREA, [[D, 1.7]], {"reach": 5}],
	"call_spiders": ["Come, Little Ones", "Two small spiders come to help.", A.CALL, [], {"summons": "called_spider", "count": 2, "cooldown": 6.0}],
	"big_rock": ["Big Rock", "Throws a rock on a tile. All enemies there are hurt and stunned.", A.AREA, [[D, 1.3], [ST, 0.0, "stun", 0.7]], {"reach": 6}],
	"iron_wall": ["Iron Wall", "All enemies near must fight him. A big shield covers him.", A.AROUND, [[ST, 0.0, "taunt", 3.5]], {"radius": 2, "self": [[S, 0.26]]}],
	"last_order": ["Last Order", "Friends near hit much harder. It costs him some health.", A.FRIENDS, [[ST, 0.32, "might", 5.0]], {"radius": 2, "self": [[X, 0.08]]}],
	"deep_frost": ["Deep Frost", "Ice holds an enemy and those beside it.", A.AREA, [[D, 1.1], [ST, 0.0, "freeze", 1.5]], {"reach": 4}],
	"burning_blade": ["Burning Blade", "A wide sweep with a sword on fire. All around him burn.", A.AROUND, [[D, 1.4], [ST, 0.45, "burn", 4.0]], {}],
	"dread_charge": ["Dread Charge", "Rides into the enemy. Hits hard, stuns, and makes it slow with fear.", A.CHARGE, [[D, 2.6], [ST, 0.0, "stun", 1.0], [ST, 0.35, "slow", 4.0]], {"reach": 9, "cooldown": 5.0}],
	"old_roots": ["Old Roots", "Roots come up around him and hold all enemies near. The earth heals him.", A.AROUND, [[D, 0.6], [ST, 0.0, "root", 2.2]], {"radius": 2, "self": [[H, 4.0]]}],
	"wake_the_dead": ["Wake the Dead", "Three skeletons come to help.", A.CALL, [], {"summons": "called_bones", "count": 3, "cooldown": 7.0}],
	"moon_rage": ["Moon Rage", "Much faster blows, and every one heals him.", A.SELF, [[ST, 0.55, "haste", 4.0], [ST, 0.3, "thirst", 4.0]], {}],
	"final_blow": ["Final Blow", "A terrible hit. Much harder if the enemy is almost dead.", A.TARGET, [[D, 2.4], [K, 2.0]], {}],
	"spring_rain": ["Spring Rain", "Heals all friends near and gives them a small shield.", A.FRIENDS, [[H, 2.0], [S, 0.06]], {"radius": 3, "cooldown": 4.0}],
	"kneel": ["Kneel!", "All enemies near are slow and hit softer steel: their armor breaks.", A.AROUND, [[D, 0.9], [ST, 0.4, "slow", 4.0], [ST, 3.0, "broken", 5.0]], {"radius": 2}],
	"swallow": ["Big Bite", "One huge bite. It heals from it.", A.TARGET, [[D, 2.9], [L, 0.5]], {}],
	"dragon_fire": ["Dragon Fire", "His small dragon breathes fire on a tile and all around it.", A.AREA, [[D, 1.7], [ST, 0.55, "burn", 4.0]], {"reach": 4}],
	"the_darkening": ["The Darkening", "Two shadows come out of the dark to help.", A.CALL, [], {"summons": "called_shade", "count": 2, "cooldown": 6.0}],
}
# name, rarity, class, faction(s), health x, damage x, damage kind, ability, energy [max, start, per attack], {the rest}, words, lore
const UNITS := {
	"militia": ["Militia", 0, R.WARRIOR, "kingdom", 1.0, 0.95, "pierce", "stand_together", [50, 20, 10], {}, "A man from the village with a spear and two days of training.", "When the bell rings, he puts down his bread and picks up his spear. He would like his bread back after."],
	"foot_soldier": ["Foot Soldier", 0, R.WARRIOR, "kingdom", 1.05, 1.0, "slash", "hard_blow", [50, 10, 12], {}, "Paid once a month. Sometimes.", "He has walked across the whole kingdom twice, and he can tell you about every stone in his shoe."],
	"spearman": ["Spearman", 0, R.SPEARMAN, "kingdom", 1.0, 1.0, "pierce", "spear_wall", [], {"strong": [R.CAVALRY]}, "Keeps horses away.", "A horse is big, he says, but it is not stupid. It knows what a spear is."],
	"foot_archer": ["Foot Archer", 0, R.ARCHER, "kingdom", 1.0, 1.0, "pierce", "two_arrows", [55, 10, 12], {}, "A plain bow and a good eye.", "He learned to shoot by stealing apples. The farmer still does not know."],
	"recruit_knight": ["Recruit Knight", 0, R.WARRIOR, "kingdom", 1.15, 0.85, "slash", "knights_oath", [55, 25, 10], {"armor": 1.0}, "The helmet is too big. The heart is not too small.", "He got his father's armor and his mother's sandwich. He is ready for war."],
	"shield_bearer": ["Shield Bearer", 0, R.GUARDIAN, "kingdom", 1.0, 1.0, "blunt", "come_on", [55, 40, 8], {}, "He stands in front and does not move.", "In winter he uses the shield as a door. In summer he uses the door as a shield."],
	"swordsman": ["Swordsman", 0, R.WARRIOR, "kingdom", 0.92, 1.1, "slash", "sweep", [50, 10, 12], {}, "A sword, no shield, no fear.", "He says a shield is only a slow way to lose. His mother says he should buy a shield."],
	"scout": ["Scout", 0, R.ASSASSIN, "wildfolk", 1.0, 0.95, "slash", "quick_knife", [50, 40, 8], {}, "Small, fast and already behind you.", "She knows every path in the forest, and three ways out of every fight."],
	"slinger": ["Slinger", 0, R.ARCHER, "wildfolk", 0.95, 0.9, "blunt", "head_shot", [55, 15, 12], {"range": 4}, "A boy with a sling and many stones.", "There are always more stones. That is the beauty of it."],
	"axeman": ["Axeman", 0, R.WARRIOR, "wildfolk", 1.0, 1.05, "slash", "split_armor", [50, 10, 10], {"strong": [R.GUARDIAN]}, "His axe opens trees and helmets.", "He asks every tree for its pardon before he cuts it. Soldiers get no such kindness."],
	"pikeman": ["Pikeman", 0, R.SPEARMAN, "kingdom", 0.95, 0.95, "pierce", "brace", [], {"strong": [R.CAVALRY, R.MONSTER], "move": 1.2}, "The longest stick wins.", "It takes three men to carry five pikes, and one good pike to stop three riders."],
	"peasant_levy": ["Peasant Levy", 0, R.SUPPORT, "kingdom", 1.1, 1.05, "pierce", "all_at_once", [45, 25, 10], {"range": 1}, "A farmer with a fork. He brought his friends.", "The lord asked for ten men. Ten men came. Nobody asked them if they could fight."],
	"trapper": ["Trapper", 0, R.CONTROLLER, "wildfolk", 1.05, 0.95, "pierce", "net", [55, 25, 12], {"range": 3}, "He has a net for everything.", "He once caught a bear, a bishop and a boat with the same net. He let the bear go."],
	"crossbow_recruit": ["Crossbow Recruit", 0, R.ARCHER, "kingdom", 1.1, 1.35, "pierce", "heavy_bolt", [50, 10, 16], {"speed": 0.55, "strong": [R.GUARDIAN]}, "One bolt at a time. Please wait.", "It takes a year to learn the bow and one morning to learn the crossbow. He has had his morning."],
	"goblin_grunt": ["Goblin Grunt", 0, R.WARRIOR, "goblinkin", 0.85, 1.05, "blunt", "wild_swings", [45, 10, 10], {"move": 1.8}, "Loud, green and not alone.", "He does not know what the war is about. He heard there would be soup."],
	"wild_boar": ["Wild Boar", 0, R.MONSTER, "woodland", 1.0, 0.95, "pierce", "boar_rush", [55, 45, 8], {"weak": ["pierce"]}, "It was here first.", "Hunters tell stories about the boar. The boar has better ones about hunters."],

	"royal_guard": ["Royal Guard", 1, R.GUARDIAN, "kingdom", 1.0, 1.05, "blunt", "kings_wall", [55, 35, 8], {}, "He guards the king's door, and now yours.", "He stood before the king's bedroom for nine years. He knows that the king talks to his cat."],
	"huntsman": ["Huntsman", 1, R.ARCHER, "wildfolk", 1.0, 1.0, "pierce", "hunters_arrow", [55, 15, 12], {"strong": [R.MONSTER]}, "He follows the blood on the leaves.", "He never shoots twice at the same deer. If he misses, he says, the deer has earned the day."],
	"longswordsman": ["Longswordsman", 1, R.WARRIOR, "kingdom", 1.0, 1.05, "slash", "great_sweep", [55, 10, 12], {}, "He needs a lot of room.", "The sword is as long as he is. Doors are his only real enemy."],
	"battle_cleric": ["Battle Cleric", 1, R.HEALER, "kingdom", 1.15, 1.0, "holy", "mend", [30, 15, 10], {}, "First he heals you. Then he sends you back.", "He has a holy book and a heavy stick, and he has used both to end an argument."],
	"wolf": ["Wolf", 1, R.MONSTER, "wildfolk", 0.9, 1.0, "slash", "bite", [], {"move": 2.5, "speed": 1.1}, "Fast and always hungry.", "It followed the army for a month. One day somebody gave it a bone, and now it is in the army."],
	"goblin_archer": ["Goblin Archer", 1, R.ARCHER, "goblinkin", 0.9, 0.95, "pierce", "dirty_arrows", [], {"speed": 0.95}, "Never ask what is on the arrow.", "He keeps his arrows in the stew pot. This explains the arrows. It also explains the stew."],
	"goblin_spearman": ["Goblin Spearman", 1, R.SPEARMAN, "goblinkin", 0.95, 1.05, "pierce", "poke", [40, 10, 12], {"speed": 0.95, "strong": [R.CAVALRY]}, "He pokes. It is all he does. He does it well.", "His spear was once part of a fence. The farmer is still looking for it."],
	"iron_spearman": ["Iron Spearman", 1, R.SPEARMAN, "kingdom", 1.15, 0.95, "pierce", "brace", [], {"armor": 1.5, "strong": [R.CAVALRY]}, "Iron on the spear, iron on the man.", "He sleeps in his armor. Taking it off takes an hour, and putting it on takes a brother."],
	"light_cavalry": ["Light Cavalry", 1, R.CAVALRY, "wildfolk", 0.95, 0.95, "slash", "lance_charge", [60, 60, 8], {"strong": [R.ARCHER], "move": 2.6}, "A quick horse and a loud song.", "They arrive before the news does, and leave before the bill."],
	"mercenary": ["Mercenary", 1, R.WARRIOR, "forsaken", 1.0, 1.1, "slash", "dirty_blow", [50, 10, 12], {}, "He fights for the side that paid last.", "He has fought in eleven wars and can not remember who won. He remembers who paid."],
	"bandit_rogue": ["Bandit Rogue", 1, R.ASSASSIN, "forsaken", 1.0, 1.0, "slash", "knife_in_the_back", [50, 45, 8], {"strong": [R.HEALER, R.SUPPORT]}, "Your purse is already gone.", "He says he robs only the rich. Lately he finds that nearly everybody is rich."],
	"woodland_spider": ["Woodland Spider", 1, R.MONSTER, "woodland", 0.9, 0.95, "pierce", "spider_bite", [45, 20, 10], {"weak": ["fire"]}, "Eight legs, one bad bite.", "It builds its web between two old oaks and waits. It has never been late for dinner."],
	"rootling": ["Rootling", 1, R.CONTROLLER, "woodland", 1.2, 0.85, "blunt", "grasping_roots", [55, 25, 12], {"range": 3, "weak": ["fire", "slash"], "strong": [R.CAVALRY]}, "A small, angry piece of the forest.", "Someone cut down the wrong tree. This is what grew from the stump."],
	"halberdier": ["Halberdier", 1, R.SPEARMAN, "kingdom", 1.0, 1.05, "slash", "hook", [50, 15, 12], {"strong": [R.CAVALRY, R.MONSTER]}, "A spear, an axe and a hook. On one stick.", "He could not choose a weapon, so the smith gave him all of them."],
	"war_hound": ["War Hound", 1, R.ASSASSIN, "kingdom", 0.95, 0.9, "slash", "hunt", [45, 40, 8], {"strong": [R.ARCHER]}, "Good boy. Very bad day for you.", "He has a collar with spikes and a blanket with flowers. Only one of them goes to war."],
	"village_champion": ["Village Champion", 1, R.COMMANDER, "wildfolk", 1.05, 1.0, "blunt", "cheer", [55, 30, 10], {}, "The strongest man of three villages.", "He won the wrestling at the harvest feast nine years in a row. The tenth year nobody came."],

	"longbowman": ["Longbowman", 2, R.ARCHER, "kingdom", 0.95, 1.0, "pierce", "pinning_shot", [55, 15, 12], {"range": 5}, "He hits an apple at a hundred steps.", "His bow is taller than his wife. She says it is the only thing he ever oils."],
	"goblin_trickster": ["Goblin Trickster", 2, R.CONTROLLER, "goblinkin", 0.95, 0.95, "blunt", "stink_pot", [50, 25, 12], {"range": 4}, "Do not smell it.", "He sells the pots as perfume in towns he does not plan to visit again."],
	"orc_warrior": ["Orc Warrior", 2, R.WARRIOR, "goblinkin", 1.1, 1.05, "slash", "battle_fury", [55, 15, 12], {}, "Big, angry, and not good at waiting.", "He counts his scars before he sleeps. He has never got to the end."],
	"battle_priest": ["Battle Priest", 2, R.SUPPORT, "kingdom", 1.05, 1.0, "holy", "prayer", [55, 30, 10], {}, "A short prayer, a hard steel.", "His prayers are very short. In battle, he says, God also has little time."],
	"royal_cavalry": ["Royal Cavalry", 2, R.CAVALRY, "kingdom", 1.0, 1.0, "pierce", "royal_charge", [60, 60, 8], {"armor": 1.0, "strong": [R.ARCHER, R.WARRIOR]}, "Horse and man, both in armor.", "The horse has a longer name than the rider, and it eats at a better table."],
	"grave_knight": ["Grave Knight", 2, R.GUARDIAN, "undead", 0.9, 1.05, "slash", "rise_again", [], {"weak": ["holy"]}, "He was buried with his armor on.", "He promised to guard the bridge until the king came back. The king has been dead for two hundred years. So has he."],
	"plague_rat": ["Plague Rat", 2, R.MONSTER, "undead", 0.8, 0.95, "slash", "foul_end", [], {"move": 2.4, "speed": 1.2, "weak": ["fire"]}, "Worse dead than alive.", "It came off a ship with no sailors. The harbour has been very quiet since then."],
	"dire_wolf": ["Dire Wolf", 2, R.MONSTER, "wildfolk", 1.0, 1.0, "slash", "howl", [55, 30, 10], {"move": 2.4}, "When it sings, the others run.", "Old hunters say the first wolf was this big, and that the others are only its shadows."],
	"shield_captain": ["Shield Captain", 2, R.COMMANDER, "kingdom", 1.1, 0.95, "blunt", "shield_order", [55, 35, 8], {}, "Nobody breaks his line.", "He has three rules: stand still, stand close, and stand up again."],
	"forest_guardian": ["Forest Guardian", 2, R.GUARDIAN, "woodland", 1.0, 0.95, "blunt", "thorn_skin", [], {"weak": ["fire"]}, "Bark, moss and thorns.", "Children leave milk for him at the edge of the forest. In the morning the wolves are gone."],
	"duelist": ["Duelist", 2, R.WARRIOR, "forsaken", 0.95, 1.1, "slash", "duel", [50, 20, 12], {"crit": 0.2, "strong": [R.COMMANDER]}, "One on one, please.", "She has won forty duels. She lost one friend in the first, and that is why there were thirty-nine more."],
	"herbalist": ["Herbalist", 2, R.HEALER, "woodland", 1.0, 1.0, "holy", "green_salve", [40, 20, 10], {}, "It smells bad. That is how you know it works.", "She knows a plant for every pain, and two plants for husbands."],
	"bone_archer": ["Bone Archer", 2, R.ARCHER, "undead", 1.0, 0.95, "pierce", "grave_arrows", [], {"weak": ["holy", "blunt"]}, "No eyes, and still he hits.", "He takes his arrows out of his own back. There are always some left."],
	"fire_acolyte": ["Fire Acolyte", 2, R.CONTROLLER, "elemental", 1.0, 1.0, "fire", "fire_pot", [55, 20, 12], {}, "Oil, tar and a clay pot. Stand back.", "The monks asked him to light the candles. It was the last thing they asked him."],

	"shadowblade": ["Shadowblade", 3, R.ASSASSIN, "forsaken", 0.95, 1.0, "dark", "shadow_step", [50, 50, 8], {"strong": [R.ARCHER, R.CONTROLLER]}, "You see her when it is too late.", "She sold her shadow to an old man at a crossing. She misses it only at noon."],
	"frost_knight": ["Frost Knight", 3, R.WARRIOR, "elemental", 1.1, 0.95, "frost", "frost_blow", [55, 25, 12], {"armor": 1.0, "weak": ["fire"]}, "His breath is white, even in summer.", "He fell through the ice in full armor. In spring he walked out on the other side."],
	"goblin_warlord": ["Goblin Warlord", 3, R.COMMANDER, "goblinkin", 1.0, 1.0, "slash", "war_cry", [55, 30, 10], {}, "He has a hat. That makes him the boss.", "To become warlord you must beat the old warlord. He put a rock in the old one's soup."],
	"stone_golem": ["Stone Golem", 3, R.GUARDIAN, "elemental ancient", 1.05, 1.1, "blunt", "ground_slam", [60, 25, 10], {"move": 1.0, "magic": -1.0, "weak": ["blunt"]}, "It was a wall once. It got tired of standing.", "Somebody wrote one word on its forehead. The rain is slowly washing it away."],
	"wraith": ["Wraith", 3, R.ASSASSIN, "undead", 1.0, 0.95, "dark", "cold_touch", [50, 40, 8], {"weak": ["holy"], "magic": 2.0}, "You feel it before you see it.", "It still looks for its house. The house burned down a hundred years ago, and nobody dares to tell it."],
	"giant_spider": ["Giant Spider", 3, R.CONTROLLER, "woodland", 1.25, 0.95, "pierce", "web", [55, 30, 12], {"range": 2, "weak": ["fire"]}, "The web is not the bad part.", "It ate a horse in the spring and the man who came to look for the horse in the summer."],
	"blood_reaver": ["Blood Reaver", 3, R.WARRIOR, "forsaken", 0.95, 1.05, "slash", "blood_drinker", [], {}, "The longer the fight, the better he feels.", "The doctors gave him one week to live. He has been taking other people's weeks since then."],
	"black_knight": ["Black Knight", 3, R.CAVALRY, "forsaken", 1.05, 1.05, "pierce", "black_charge", [60, 60, 8], {"armor": 1.0, "strong": [R.HEALER, R.SUPPORT]}, "He took his flag down long ago.", "He painted over his coat of arms the night his lord ran away. Nobody knows what is under the black."],
	"thunder_shaman": ["Thunder Shaman", 3, R.CONTROLLER, "elemental wildfolk", 1.0, 1.0, "shock", "lightning", [55, 25, 12], {}, "He asks the sky. The sky answers.", "Lightning hit him twice. The second time he said thank you."],
	"ancient_huntress": ["Ancient Huntress", 3, R.ARCHER, "ancient wildfolk", 1.0, 1.0, "pierce", "arrow_storm", [60, 20, 12], {"range": 5, "strong": [R.MONSTER]}, "She hunted here before there were roads.", "She counts the years in deer. She stopped counting when there were more years than deer."],
	"venom_witch": ["Venom Witch", 3, R.SUMMONER, "woodland", 1.0, 1.0, "dark", "call_spiders", [55, 40, 12], {"strong": [R.GUARDIAN]}, "Her pets are very friendly. To her.", "She gives every spider a name. Do not step on Margaret."],
	"siege_brute": ["Siege Brute", 3, R.MONSTER, "goblinkin", 1.1, 0.95, "blunt", "big_rock", [60, 30, 10], {"move": 1.3, "speed": 0.7}, "Why build a machine? Feed him.", "They tried to teach him to open gates. In the end it was easier to replace the gates."],

	"ironclad_guardian": ["Ironclad Guardian", 4, R.GUARDIAN, "kingdom", 1.05, 1.0, "blunt", "iron_wall", [60, 45, 8], {"armor": 2.0, "most": 1}, "You go around him, or you do not go.", "It took one smith three winters to make the armor. It took three smiths to get him into it."],
	"crownless_king": ["Crownless King", 4, R.COMMANDER, "forsaken kingdom", 1.05, 1.05, "slash", "last_order", [60, 35, 10], {"most": 1}, "He gave away the crown and kept the sword.", "His brother has the throne, the castle and the crown. He has the people who still come when he calls."],
	"frost_revenant": ["Frost Revenant", 4, R.CONTROLLER, "undead elemental", 1.05, 1.0, "frost", "deep_frost", [55, 30, 12], {"most": 1, "weak": ["fire"]}, "The winter that killed him never let go.", "He was a guide in the mountains. He still shows people the way. It is always the wrong one."],
	"ember_knight": ["Ember Knight", 4, R.WARRIOR, "elemental", 1.05, 1.0, "fire", "burning_blade", [55, 20, 12], {"most": 1, "weak": ["frost"]}, "Do not shake his hand.", "He carried his master out of a burning castle. The fire liked him, and came along."],
	"dread_knight": ["Dread Knight", 4, R.CAVALRY, "undead", 1.05, 1.0, "dark", "dread_charge", [60, 60, 8], {"most": 1, "weak": ["holy"]}, "The horse is dead too. It does not mind.", "Every year, on the same night, he rides the same road. Every year somebody is on it."],
	"elder_treant": ["Elder Treant", 4, R.GUARDIAN, "woodland", 1.1, 1.0, "blunt", "old_roots", [60, 30, 10], {"move": 1.0, "most": 1, "weak": ["fire", "slash"]}, "He was a small tree when your town was a field.", "He is slow to speak and slow to anger. He has been getting angry for eighty years now."],
	"bone_sovereign": ["Bone Sovereign", 4, R.SUMMONER, "undead", 1.05, 1.0, "dark", "wake_the_dead", [60, 50, 12], {"most": 1, "weak": ["holy"]}, "He is never alone for long.", "In life he had a hundred soldiers and paid them badly. In death he has thousands and pays them nothing."],
	"moonfang": ["Moonfang", 4, R.MONSTER, "wildfolk", 1.0, 1.0, "slash", "moon_rage", [55, 25, 10], {"move": 2.5, "speed": 1.05, "most": 1}, "By day he is a baker. This is not the day.", "His bread is the best in the valley. Once a month the shop stays closed, and everybody knows why, and nobody says it."],
	"royal_executioner": ["Royal Executioner", 4, R.WARRIOR, "kingdom forsaken", 1.05, 1.15, "slash", "final_blow", [55, 15, 12], {"speed": 0.75, "most": 1}, "He is very polite about it.", "He always asks for forgiveness first. Most people say yes. It is a hard time to say no."],

	"ancient_treant": ["Ancient Treant", 5, R.HEALER, "ancient woodland", 1.5, 1.0, "holy", "spring_rain", [50, 25, 12], {"range": 2, "move": 1.0, "most": 1, "weak": ["fire"]}, "The first tree. It remembers the last winter of the world.", "Before there was a king there was a forest, and before there was a forest there was this one tree, and it was lonely."],
	"hollow_king": ["Hollow King", 5, R.COMMANDER, "ancient undead", 1.05, 1.0, "dark", "kneel", [60, 35, 10], {"most": 1, "weak": ["holy"]}, "There is nobody in the armor.", "He wished to rule for ever. He got the ruling. Nobody had told him to wish for the rest."],
	"abyssal_behemoth": ["Abyssal Behemoth", 5, R.MONSTER, "ancient forsaken", 1.15, 1.05, "blunt", "swallow", [60, 20, 12], {"move": 1.4, "speed": 0.7, "most": 1}, "Something very old was very hungry.", "The fishermen lost a net, then a boat, then the island. After that they stopped fishing there."],
	"dragon_warden": ["Dragon Warden", 5, R.SPEARMAN, "ancient elemental", 1.05, 1.0, "fire", "dragon_fire", [60, 30, 12], {"most": 1, "strong": [R.CAVALRY, R.MONSTER], "weak": ["frost"]}, "The last one who guards the last egg.", "All the dragons are dead, says the king. The thing on her shoulder yawns, and burns his curtains."],
	"herald_of_the_darkening": ["Herald of the Darkening", 5, R.SUMMONER, "ancient forsaken", 1.05, 1.0, "dark", "the_darkening", [60, 55, 12], {"most": 1, "weak": ["holy"]}, "When he comes, light a fire.", "He walks one day ahead of the Long Dusk and rings a small bell. If you hear it, count your candles."],

	"called_bones": ["Woken Bones", 0, R.WARRIOR, "undead", 0.62, 0.8, "slash", "", [], {"called": true, "weak": ["holy"]}, "Somebody called. They came.", ""],
	"called_spider": ["Small Spider", 0, R.MONSTER, "woodland", 0.45, 0.7, "pierce", "dirty_arrows", [], {"called": true, "weak": ["fire"]}, "Its name is Margaret.", ""],
	"called_shade": ["Shade", 1, R.ASSASSIN, "ancient", 0.95, 0.85, "dark", "", [], {"called": true, "weak": ["holy"]}, "A piece of the night.", ""],
}
const SYNERGIES := { # name, words, kind, key, steps, bonuses, for all
	"kingdom": ["Kingdom", "Soldiers who trained together stand better together.", 0, "kingdom", [2, 4, 6], [{"armor": 1.0}, {"armor": 1.5, "shield": 8}, {"armor": 2.0, "shield": 14, "health": 8}], false],
	"wildfolk": ["Wildfolk", "They hunt together: more damage to an enemy a friend also fights.", 0, "wildfolk", [2, 4, 6], [{"move": 10, "focus": 8}, {"move": 15, "focus": 14, "crit": 5}, {"move": 20, "focus": 22, "crit": 8}], false],
	"goblinkin": ["Goblinkin", "Many against one. That is how they like it.", 0, "goblinkin", [2, 4, 6], [{"speed": 10}, {"speed": 16, "move": 15}, {"speed": 20, "move": 15, "surround": 8}], false],
	"undead": ["Undead", "Hard to kill. Some of them get up again.", 0, "undead", [2, 4, 6], [{"health": 8, "steady": 15}, {"health": 12, "steady": 25, "rise": 30}, {"health": 18, "steady": 35, "rise": 40, "regen": 0.8}], false],
	"woodland": ["Woodland", "The forest heals its own. Its poison and roots get stronger.", 0, "woodland", [2, 4, 6], [{"regen": 0.7, "magic": 1.0}, {"regen": 0.9, "magic": 1.5, "craft": 30}, {"regen": 1.2, "magic": 2.0, "craft": 55}], false],
	"forsaken": ["Forsaken", "They hit very hard, and they do not care what it costs.", 0, "forsaken", [2, 4, 6], [{"damage": 14, "armor": -0.5}, {"damage": 22, "armor": -0.5, "leech": 6}, {"damage": 30, "armor": -1.0, "leech": 12}], false],
	"elemental": ["Elemental", "Fire, ice and lightning. Their abilities come sooner.", 0, "elemental", [2, 4, 6], [{"energy": 12, "craft": 12}, {"energy": 20, "craft": 25, "magic": 2.0}, {"energy": 30, "craft": 40, "magic": 3.0}], false],
	"ancient": ["Ancient", "Old things. Very few, and very strong.", 0, "ancient", [2, 3, 4], [{"steady": 25, "health": 6}, {"steady": 40, "health": 10, "energy": 15}, {"steady": 50, "health": 14, "energy": 25}], false],
	"guardian": ["Strong Wall", "Guardians protect the whole army a little.", 1, "guardian", [2, 4], [{"armor": 0.7}, {"armor": 1.4}], true],
	"warrior": ["Brothers in Arms", "Different warriors, more health.", 1, "warrior", [2, 4, 6], [{"health": 6}, {"health": 11}, {"health": 17}], false],
	"archer": ["Many Bows", "Different archers, more lucky shots.", 1, "archer", [2, 4], [{"crit": 4}, {"crit": 8}], false],
	"assassin": ["Quiet Feet", "Knives from every side.", 1, "assassin", [2, 4], [{"crit": 8, "energy": 5}, {"crit": 15, "damage": 10}], false],
	"cavalry": ["Thunder", "Riders together are faster and stronger.", 1, "cavalry", [2, 3], [{"health": 8, "damage": 6}, {"health": 13, "damage": 12}], false],
	"spearman": ["Pike Block", "Long weapons together hit harder.", 1, "spearman", [2, 4], [{"damage": 9, "armor": 0.8}, {"damage": 16, "armor": 1.6}], false],
	"healer": ["Holy Hands", "Healers together start faster.", 1, "healer", [2], [{"energy": 12, "damage": 12}], false],
	"support": ["Good Friends", "Supports make each other faster.", 1, "support", [2], [{"energy": 12, "health": 10}], false],
	"controller": ["Hard to Move", "What holds the enemy holds it longer.", 1, "controller", [2, 4], [{"craft": 20}, {"craft": 40, "energy": 10}], false],
	"summoner": ["Open Graves", "Summoners together call sooner.", 1, "summoner", [2], [{"energy": 15, "health": 12}], false],
	"commander": ["War Council", "Leaders who talk to each other.", 1, "commander", [2], [{"energy": 12, "health": 6}], false],
	"monster": ["The Pack", "Monsters together lose their fear.", 1, "monster", [2, 4], [{"speed": 9, "health": 6}, {"speed": 16, "health": 12}], false],
	"shield_wall": ["Shield Wall", "3 or more fighters on foot, side by side.", 2, "shield_wall", [3, 5], [{"armor": 1.0}, {"armor": 1.6}], false],
	"bow_line": ["Bow Line", "3 or more archers, side by side.", 2, "bow_line", [3, 4], [{"damage": 4}, {"damage": 7}], false],
	"bodyguard": ["Bodyguard", "A leader with 3 or more friends around him.", 2, "bodyguard", [4, 6], [{"health": 7}, {"health": 11, "armor": 0.7}], false],
	"wedge": ["Wedge", "A rider with a friend behind him on each side.", 2, "wedge", [3], [{"damage": 12, "move": 12}], false],
}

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
}

var _force := false


func _initialize() -> void:
	_force = "force" in OS.get_cmdline_user_args()
	for folder: String in ["abilities", "units", "synergies", "folk"]:
		DirAccess.make_dir_recursive_absolute(OUT + folder)
	_save(ConquestRules.new(), "rules")
	var tuned: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING)) if FileAccess.file_exists(TUNING) else {}
	var made := {}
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
		for k: String in ["radius", "reach", "power", "cooldown", "count"]:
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
		s.bonuses.assign(v[5])
		s.for_all = v[6]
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
