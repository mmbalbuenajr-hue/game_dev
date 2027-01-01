extends Node2D
## Entry scene: the map, the HUD and the music. Adds the book of monsters, buried treasure,
## gravestones, the dark of night, the fort, the houses, the stable, the farm animals, the town's people and the save system.


func _ready() -> void:
	print("Game booted on Godot %s" % Engine.get_version_info().string)
	Sfx.prepare(get_tree())
	add_child(Graphics.new())
	var bestiary := Bestiary.new()
	bestiary.name = "Bestiary"
	add_child(bestiary)
	var map := get_tree().get_first_node_in_group(&"player").get_parent().get_parent()
	var treasure := BuriedTreasure.new() # flat on the ground: under everything standing
	treasure.name = "BuriedTreasure"
	map.add_child(treasure)
	map.move_child(treasure, map.get_node(^"Entities").get_index())
	var life := LandLife.new() # the small life of the wild: on the ground, under everybody
	map.add_child(life)
	map.move_child(life, map.get_node(^"Entities").get_index())
	add_child(OldGraveyard.new())
	add_child(GoblinHordes.new())
	add_child(GoblinCamps.new())
	add_child(LairAir.new())
	add_child(SeeThrough.new())
	add_child(Frenzy.new())
	$HUD.add_child(RelationDebugPanel.new())
	$HUD.add_child(FactionDebugPanel.new())
	$HUD.add_child(RigBench.new())
	$HUD.add_child(Armoury.new())
	var graves := Gravestones.new()
	graves.name = "Gravestones"
	map.add_child(graves)
	var night := NightVision.new()
	night.name = "NightVision"
	map.add_child(night)
	(map.get_node(^"NightFX") as CanvasLayer).layer = NightVision.LAYER + 1 # fireflies shine over the dark
	add_child(Fort.new())
	if SeasonButtons.SHOWN:
		get_node(^"HUD").add_child(SeasonButtons.new())
	add_child(Home.new())
	add_child(Livestock.new())
	add_child(Boats.new())
	get_node(^"HUD").add_child(ConquestScreen.new())
	get_node(^"HUD").add_child(ConquestBookScreen.new())
	get_node(^"HUD").add_child(FigurineTradeScreen.new())
	get_node(^"HUD").add_child(FigurineNews.new())
	get_node(^"HUD").add_child(HunterTalk.new())
	get_node(^"HUD").add_child(DuelInvite.new())
	get_node(^"HUD").add_child(DuelLobby.new())
	add_child(ConquestDuels.new())
	add_child(KnightDuels.new())
	get_node(^"HUD").add_child(DuelBars.new())
	get_node(^"HUD").add_child(StaminaRing.new())
	get_node(^"HUD").add_child(MealBadge.new())
	get_node(^"HUD").add_child(BoonBadge.new())
	get_node(^"HUD").add_child(ChatBox.new())
	get_node(^"HUD").add_child(Pings.new())
	get_node(^"HUD").add_child(MountWheel.new())
	get_node(^"HUD").add_child(BossBar.new())
	get_node(^"HUD").add_child(RateCounter.new())
	var field := TownField.new()
	map.add_child(field)
	map.move_child(field, map.get_node(^"Entities").get_index())
	Stable.found(get_tree())
	add_child(Settlement.new())
	add_child(TownSigns.new())
	var saves := SaveGame.new()
	saves.name = "SaveGame"
	add_child(saves)
	add_child(ShaderWarmup.new())
