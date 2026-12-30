extends SceneTree
## The element armors as data (docs/elements.md): sword, shield, helm, plate, greaves and the set each; the element, words and place in the
## armoury of the three sets there were; and how hard the new elements hit every monster. What is there already is kept (a designer may have
## changed it). Run after tools/make_rig_armors.py and an import:
##   godot --headless --path . --script res://tools/armor_builder.gd

const ITEM := "res://data/items/%s.tres"
const ART := "res://assets/art/items/%s.png"
const SET := "res://data/sets/%s.tres"
## id -> element, name, words about the set; sword, shield, helm, plate, greaves: [name, words]; what two pieces and all three give, what the suit gives off
const SETS := {
	"furnace": [&"fire", "Living Furnace", "A smith walked into his own fire and came out in iron.",
		["Hearth Blade", "It never cooled after it was made."], ["Oven Door", "The door of an old forge. It still burns inside."],
		["Furnace Helm", "You can see the fire through the bars."], ["Furnace Plate", "Hot coals behind an iron door. Two pipes let the smoke out."],
		["Furnace Greaves", "Thick iron, black with soot."], {&"defense": 3}, {&"max_health": 20}],
	"pyre": [&"fire", "Pyre Knight", "They burned him for a crime he did not do. He stood up again.",
		["Pyre Sword", "Burnt black, and still glowing in the cracks."], ["Ember Shield", "The wood under the iron never stops burning."],
		["Burning Helm", "Split open by the heat. The fire comes out on top."], ["Charred Plate", "Black steel, cracked by fire."],
		["Charred Greaves", "The cloth burns, but never burns away."], {&"offense": 2}, {&"offense": 2, &"max_health": 10}],
	"bear": [&"frost", "White Bear Templar", "They hold the snow roads in the far north, alone, all winter.",
		["Frostfang", "Cold as a river in deep winter."], ["Bear Shield", "The gold bear stands for the old northern order."],
		["White Bear Hood", "The skin of a great white bear over a black helm."], ["Templar Plate", "Heavy steel with white fur on the shoulders."],
		["Templar Greaves", "Warm inside, even in deep snow."], {&"endurance": 3}, {&"max_health": 25}],
	"storm": [&"lightning", "", "The king of storms wore this. The clouds still follow it."],
	"beetle": [&"earth", "Amber Beetle", "Made from the shell of a beetle as big as a house.",
		["Amber Blade", "Old tree sap, hard as steel. There is a fly in it."], ["Shell Shield", "Light, smooth, and very hard to break."],
		["Horned Helm", "Two great amber horns."], ["Shell Plate", "The wing covers still sit on the back."],
		["Shell Greaves", "Smooth plates that slide over each other."], {&"defense": 2, &"mobility": 1}, {&"defense": 2, &"max_stamina": 10}],
	"lantern": [&"holy", "Lantern Inquisitor", "He goes where it is dark, and he looks under everything.",
		["Candle Sword", "A thin blade with a warm shine."], ["Flame Shield", "A gold flame on red. It means: I am not afraid of the dark."],
		["Witch Hunter Hat", "A wide hat over an iron mask."], ["Inquisitor Coat", "A small lantern burns on the shoulder. It gives light at night."],
		["Inquisitor Boots", "Good boots for long roads."], {&"precision": 3}, {&"max_stamina": 15}],
	"lion": [&"holy", "White Lion", "The king's own guard. Nobody has ever seen them run away.",
		["Lion Sword", "Gold and steel. It is heavier than it looks."], ["Lion Shield", "A round shield with a roaring lion."],
		["Lion Helm", "A white mask inside a gold mane."], ["Lion Plate", "White steel with gold lions on the shoulders."],
		["Lion Greaves", "White steel, made to be seen."], {&"offense": 2, &"defense": 1}, {&"max_health": 15, &"offense": 1}],
	"dawn": [&"holy", "Dawn Herald", "She rides ahead of the sun, and the night runs from her.",
		["Dawn Blade", "It shines like the first light of the day."], ["Sun Shield", "White, with a gold sun."],
		["Crown of Dawn", "Gold rays around a white helm. The long hair is a horse's tail."], ["Dawn Plate", "White steel with gold edges."],
		["Dawn Greaves", "Light and quick."], {&"mobility": 2}, {&"precision": 2, &"stamina_regen": 2.0}],
	"raven": [&"dark", "", "Black knights with an old oath. None of them will talk about it."],
	"grave": [&"dark", "Grave Keeper", "He keeps the dead in their graves. Most of them.",
		["Tomb Blade", "A pale green light sits on the edge."], ["Coffin Lid", "It is just what it looks like."],
		["Grave Hood", "A bone mask under a dusty hood."], ["Grave Plate", "Old steel with skulls on the shoulders."],
		["Grave Greaves", "Grave dust falls out when he walks."], {&"precision": 2}, {&"health_regen": 0.5, &"offense": 1}],
	"thorn": [&"blood", "Blood Thorn", "The thorns drink what the sword spills.",
		["Rose Blade", "Red as the flower, and just as sharp."], ["Thorn Shield", "A red stone inside a ring of thorns."],
		["Crown of Thorns", "A black helm with a red cross that glows."], ["Thorn Plate", "Thorns grow over the black steel."],
		["Thorn Greaves", "Black steel under torn red cloth."], {&"offense": 3}, {&"health_regen": 1.0}],
	"ivy": [&"nature", "Ivy Templar", "The forest took his chapel. He stayed, and the forest took him in.",
		["Ivy Blade", "Green light runs through it like sap."], ["Tree Shield", "An old tree on black iron. The ivy on it is alive."],
		["Flower Helm", "A heavy helm with a ring of white flowers. Birds like it."], ["Ivy Plate", "Black steel, held together by ivy."],
		["Ivy Greaves", "Moss grows where he kneels."], {&"defense": 2, &"endurance": 1}, {&"health_regen": 0.6, &"max_health": 10}],
	"mushroom": [&"nature", "Mushroom Hermit", "He lives where the old logs lie. The mushrooms came by themselves.",
		["Spore Blade", "It has a pale shine, like rotten wood at night."], ["Fungus Shield", "Thick bark. New mushrooms grow over every crack."],
		["Mushroom Hat", "Wide and soft. No rain gets through."], ["Bark Plate", "Old bark, as hard as leather."],
		["Bark Greaves", "They smell of wet forest."], {&"endurance": 3}, {&"stamina_regen": 2.0, &"max_stamina": 10}],
	"steppe": [&"wind", "Steppe Rider", "His people live on horseback, where there is nothing but grass and wind.",
		["Rider's Sword", "Light and quick. It hums when the wind blows."], ["Steppe Shield", "A round iron shield with old animals cut into it."],
		["Horsetail Helm", "A pointed helm with the long white tail of his first horse."], ["Rider's Coat", "Many small plates of steel, and a wolf's fur on top."],
		["Rider's Boots", "Soft boots, made to sit in a saddle all day."], {&"mobility": 2}, {&"mobility": 1, &"max_stamina": 15}],
	"jade": [&"wind", "Jade Drake Rider", "They say he once rode a drake through a storm, and that the storm got tired first.",
		["Jade Blade", "Green as deep ice, and as thin as wind."], ["Drake Shield", "A bronze drake looks at whoever stands before it."],
		["Drake Helm", "A wide iron hat with a bronze moon and a horn."], ["Jade Plate", "Green plates tied with cord. Two drakes sit on the shoulders."],
		["Jade Greaves", "The long green cloth is never still."], {&"precision": 2, &"mobility": 1}, {&"offense": 2, &"max_stamina": 10}],
	"ossuary": [&"bone", "Ossuary Warrior", "He guards a house full of old bones. Some of them walk with him.",
		["Bone Blade", "Cut from one long bone, and sharper than steel."], ["Skull Shield", "The skull of an old bull in a frame of bone."],
		["Skull Helm", "It is only a helm. Most people run before they see that."], ["Rib Plate", "Ribs over black leather."],
		["Bone Greaves", "They click when he walks."], {&"offense": 2, &"precision": 1}, {&"offense": 1, &"max_health": 15}],
	"ram": [&"bone", "Ram Skull Lord", "The lord of a cold valley. He won the skull in a fight with bare hands.",
		["Ram's Tooth", "A broad blade with an edge of bone."], ["Crossed Bones", "Oak, iron and two bones. Simple and strong."],
		["Ram Skull", "Two great horns. Mind the door."], ["Fur Plate", "Bones tied over leather, and a lot of fur."],
		["Fur Boots", "Warm and heavy."], {&"defense": 3}, {&"max_health": 25}],
	"alchemist": [&"poison", "Venom Alchemist", "He looked for a cure for everything. He found something else.",
		["Venom Blade", "The green never dries. Do not touch the edge."], ["Rust Shield", "What he spills has eaten holes in it."],
		["Sunken Helm", "It sits deep in the collar, so that nothing gets in."], ["Alchemist's Plate", "Two big flasks of venom hang on the back."],
		["Alchemist's Greaves", "Thick iron with green stains."], {&"defense": 3}, {&"max_health": 15, &"defense": 1}],
	"plague": [&"poison", "Plague Doctor", "He walked from sick house to sick house and was never sick himself.",
		["Green Lancet", "A thin blade. It was made to heal."], ["Ring Shield", "Three rings: hands, breath and water. Keep them clean."],
		["Beak Mask", "There are herbs in the beak against the bad air."], ["Doctor's Coat", "Waxed cloth over iron, with a belt full of small bottles."],
		["Doctor's Boots", "They have seen a lot of mud."], {&"precision": 3}, {&"health_regen": 0.6, &"precision": 1}],
	"toad": [&"poison", "Toad Lord", "He rules a swamp. Nobody else wanted it.",
		["Slime Blade", "It drips. It always drips."], ["Wart Shield", "Round bumps of bronze. Blades slide off them."],
		["Toad Helm", "A bronze toad with golden eyes. It looks at you."], ["Wart Plate", "Thick bronze, green from the water."],
		["Swamp Greaves", "Made for walking through deep mud."], {&"defense": 2, &"endurance": 1}, {&"max_health": 20, &"defense": 1}],
	"deepsea": [&"water", "Deep Sea Warrior", "Fishermen pulled the armor up in a net. It was still warm.",
		["Deep Blade", "Blue light moves in it like water in the deep."], ["Fin Shield", "It is shaped like the fin of a very big fish."],
		["Fin Helm", "Three blue fins. They move when nobody looks."], ["Scale Plate", "Blue scales with a shine of pearl."],
		["Scale Greaves", "Small fins on the legs. He swims better than he walks."], {&"mobility": 1, &"defense": 2}, {&"offense": 2, &"max_stamina": 10}],
	"drowned": [&"water", "Drowned Captain", "His ship went down a hundred years ago. He was late for supper.",
		["Wreck Blade", "Rusty, but sea water still runs along the edge."], ["Trident Shield", "The sign of his ship. Shells live on it now."],
		["Seaweed Helm", "You can't see a face under it. Better so."], ["Coral Plate", "Red coral grows on the shoulders."],
		["Wreck Greaves", "Water runs out with every step."], {&"offense": 3}, {&"max_health": 15, &"offense": 1}],
	"turtle": [&"water", "Turtle Knight", "He is never in a hurry. He has never lost a fight either.",
		["Shell Blade", "Broad and heavy, green as a warm sea."], ["Turtle Shield", "The shell of a very old turtle. It died in its sleep."],
		["Beak Helm", "A turtle's beak in green bronze."], ["Turtle Plate", "A shell in front and a bigger one on the back."],
		["Turtle Greaves", "Slow but safe."], {&"defense": 4}, {&"max_health": 20, &"defense": 1}],
	"tide": [&"water", "Tide Priest", "He sings to the sea at night, and the sea comes a little closer.",
		["Tide Blade", "It shines like the moon on the water."], ["Pearl Shield", "Silver, pearls and one big shell."],
		["Shell Helm", "The shell on top still sounds like the sea."], ["Pearl Plate", "Silver with strings of pearls."],
		["Wave Greaves", "The cloth ends in white foam."], {&"precision": 2, &"endurance": 1}, {&"health_regen": 0.5, &"stamina_regen": 1.5}],
	"pike": [&"water", "Pike Lord", "The pike waits in the reeds and strikes once. So does he.",
		["Pike's Tooth", "Long, thin and very fast."], ["Pike Shield", "Narrow, like a fin. You see little of him behind it."],
		["Pike Helm", "A long steel snout and a high blue fin."], ["Pike Plate", "Smooth steel. Water runs right off."],
		["Pike Greaves", "Sharp fins on the edges."], {&"offense": 2, &"mobility": 1}, {&"precision": 2, &"offense": 1}],
}
const TINTS := {"pyre": Color("ff6a24"), "furnace": Color("ff9a3a"), "grave": Color("9fe0b4"), "lantern": Color("ffcf7a"),
	"mushroom": Color("d6e47a"), "jade": Color("8fe0ae"), "drowned": Color("5fd8cc"), "turtle": Color("4fd8d0"), "tide": Color("7ab8ff"), "pike": Color("6cc4f0")}
const ORDER: Array[String] = ["knight", "furnace", "pyre", "bear", "storm", "beetle", "lantern", "lion", "dawn", "raven", "grave", "thorn", "ivy", "mushroom", "steppe", "jade", "ossuary", "ram",
	"alchemist", "plague", "toad", "deepsea", "drowned", "turtle", "tide", "pike"]
const WORDS := {&"max_health": "max health", &"max_stamina": "max stamina", &"health_regen": "health a second", &"stamina_regen": "stamina a second"}
const STRIKE := 2.0 ## of its element on every hit, all three pieces worn
## kind of monster -> frost, earth, light, shadow, blood
const FOES := {
	"slime": [1.5, 0.8, 1.0, 1.0, 0.4], "wolf": [0.9, 1.0, 1.0, 1.3, 1.6], "rootling": [1.5, 0.6, 0.9, 1.5, 0.4], "spider": [1.7, 1.2, 1.2, 0.8, 1.2],
	"boar": [1.1, 0.8, 1.0, 1.3, 1.7], "goblin": [1.1, 1.0, 1.2, 1.0, 1.5], "autumn_rootling": [1.4, 0.6, 0.9, 1.5, 0.4], "mossback": [1.6, 0.6, 1.0, 1.5, 1.0],
	"venomweaver": [1.7, 1.2, 1.2, 0.8, 1.2], "frost_slime": [0.2, 1.6, 1.0, 1.0, 0.4], "frostbound_goblin": [0.3, 1.5, 1.2, 1.0, 1.3], "winterfang": [0.3, 1.5, 1.0, 1.3, 1.6],
	"gloom_wisp": [1.0, 1.8, 2.6, 0.2, 0.2], "duskwarden": [0.9, 1.1, 2.0, 0.4, 0.7]}

## kind of monster -> nature, wind, bone, poison, water
const LATER := {
	"slime": [1.0, 1.2, 0.7, 0.3, 0.6], "wolf": [1.0, 1.0, 1.5, 1.4, 0.9], "rootling": [0.4, 1.2, 1.0, 1.4, 0.4], "spider": [1.0, 1.6, 1.3, 0.3, 1.5],
	"boar": [1.1, 0.7, 1.7, 1.4, 0.9], "goblin": [1.6, 1.0, 1.2, 1.7, 1.0], "autumn_rootling": [0.5, 1.5, 1.0, 1.3, 0.5], "mossback": [0.4, 0.8, 1.5, 1.5, 0.6],
	"venomweaver": [1.2, 1.6, 1.3, 0.1, 1.7], "frost_slime": [1.0, 1.0, 1.1, 0.5, 1.6], "frostbound_goblin": [1.5, 1.0, 1.2, 1.3, 1.6], "winterfang": [1.0, 1.0, 1.5, 1.3, 1.5],
	"gloom_wisp": [1.2, 2.0, 0.5, 0.2, 1.0], "duskwarden": [1.5, 1.0, 0.7, 0.6, 1.0]}


func _initialize() -> void:
	for id: String in SETS:
		if SETS[id].size() > 3:
			_five(id)
	_knight()
	for id: String in ORDER:
		var set_ := load(SET % id) as ArmorSet
		set_.order = ORDER.find(id) + 1
		if SETS.has(id):
			set_.element = SETS[id][0]
			set_.about = SETS[id][2]
		if set_.weapons.is_empty():
			set_.weapons = [load(ITEM % (id + "_sword")), load(ITEM % (id + "_shield"))] as Array[ItemData]
		if id == "raven":
			set_.bonuses[3][&"strike_dark"] = STRIKE
			set_.bonus_text[3] = "+2 shadow on every hit, +2 offense more, +15 max health"
			var sword := set_.weapons[0]
			if sword.extra_damage.is_empty():
				sword.base_damage = 7.0
				sword.extra_damage = {&"dark": 3.0}
				sword.aura = &"dark"
				_save(sword, ITEM % "raven_sword")
		if id == "storm":
			set_.bonus_text[3] = "+2 storm on every hit, +15 max stamina"
		_save(set_, SET % id)
	for file in ResourceLoader.list_directory("res://data/monsters/"):
		var kind := file.get_basename()
		var data := load("res://data/monsters/" + file) as MonsterData
		if data and not data.multipliers.has(&"nature"):
			for i in 5:
				data.multipliers[[&"nature", &"wind", &"bone", &"poison", &"water"][i]] = float(LATER[kind.trim_prefix("dusk_")][i])
			_save(data, "res://data/monsters/" + file)
		if data == null or data.multipliers.has(&"holy"):
			continue
		var dusk := kind.begins_with("dusk_")
		var n: Array = FOES[kind.trim_prefix("dusk_") if dusk else kind]
		for i in 5:
			var type: StringName = [&"frost", &"earth", &"holy", &"dark", &"blood"][i]
			data.multipliers[type] = (2.0 if type == &"holy" else 0.4 if type == &"dark" else float(n[i])) if dusk else float(n[i])
		_save(data, "res://data/monsters/" + file)
	print("armors built")
	quit()


func _five(id: String) -> void:
	var of: Array = SETS[id]
	var element: StringName = of[0]
	var made: Array[ItemData] = []
	for k in 5:
		var name_: String = ["sword", "shield", "helm", "plate", "greaves"][k]
		var path := ITEM % ("%s_%s" % [id, name_])
		if ResourceLoader.exists(path):
			made.append(load(path))
			continue
		var i := ItemData.new()
		i.id = StringName("%s_%s" % [id, name_])
		i.display_name = of[3 + k][0]
		i.description = of[3 + k][1]
		i.icon = load(ART % i.id)
		if k < 2:
			i.kind = ItemData.Kind.WEAPON
			i.slot = ItemData.Slot.PRIMARY if k == 0 else ItemData.Slot.SECONDARY
			i.held_texture = load(ART % (String(i.id) + "_held"))
			i.stow = &"hip" if k == 0 else &"back"
			i.base_damage = 6.0 if k == 0 else 5.0
		if k == 0:
			i.use_animation = &"attack_strike"
			i.element = &"slash"
			i.extra_damage = {element: 4.0}
			i.aura = element
			i.aura_tint = TINTS.get(id, Color(0, 0, 0, 0))
			i.weapon_class = load("res://data/weapon_classes/sword_shield.tres")
			i.grip = Vector2(5, 14)
			i.stowed_texture = load(ART % (id + "_sword_sheathed_held"))
		elif k == 1:
			i.defense = 3
			i.held_side = load(ART % (id + "_shield_side"))
			i.held_back = load(ART % (id + "_shield_back"))
		else:
			i.kind = ItemData.Kind.ARMOR
			i.armor_set = StringName(id)
			i.suit = id
			i.slot = [ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.LEGS][k - 2]
			i.precision = 2 if k == 2 else 0
			i.defense = [2, 4, 2][k - 2]
			i.offense = 1 if k == 3 else 0
			i.endurance = 1 if k == 4 else 0
			i.warm = id in ["bear", "ram", "steppe"]
			if (id == "pyre" and k == 2) or (id in ["furnace", "lantern", "alchemist"] and k == 3):
				i.fumes = StringName(id)
		_save(i, path)
		made.append(load(path))
	if ResourceLoader.exists(SET % id):
		return
	var set_ := ArmorSet.new()
	set_.id = StringName(id)
	set_.display_name = of[1]
	set_.weapons = [made[0], made[1]] as Array[ItemData]
	set_.pieces = [made[2], made[3], made[4]] as Array[ItemData]
	var all: Dictionary = (of[9] as Dictionary).duplicate()
	set_.bonus_text = {2: _said(of[8]), 3: "+2 %s on every hit, %s" % [Elements.title(element).to_lower(), _said(all)]}
	all[StringName("strike_" + String(element))] = STRIKE
	set_.bonuses = {2: (of[8] as Dictionary).duplicate(), 3: all}
	_save(set_, SET % id)


func _said(gives: Dictionary) -> String:
	var out: PackedStringArray = []
	for k: StringName in gives:
		out.append("+%s %s" % [String.num(float(gives[k]), 1).trim_suffix(".0"), WORDS.get(k, String(k))])
	return ", ".join(out)


## What he starts in: a set for the armoury, without bonuses.
func _knight() -> void:
	if ResourceLoader.exists(SET % "knight"):
		return
	var set_ := ArmorSet.new()
	set_.id = &"knight"
	set_.display_name = "Knight"
	set_.about = "Plain good steel. It is what you started with."
	set_.pieces = [load(ITEM % "knight_helm"), load(ITEM % "knight_breastplate"), load(ITEM % "knight_greaves")] as Array[ItemData]
	set_.weapons = [load(ITEM % "knight_sword"), load(ITEM % "knight_shield")] as Array[ItemData]
	_save(set_, SET % "knight")


func _save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("%s: %s" % [path, error_string(err)])
	r.take_over_path(path)
