class_name SaddlebagPanel
extends StoragePanel
## The bear's saddlebags (Player.bags): V in its saddle or beside it. As a chest's panel, but it goes where the bear goes.


func _ready() -> void:
	super()
	name = "SaddlebagPanel"
	add_to_group(&"saddlebag_panel")


static func toggle(who: Player) -> void:
	var tree := who.get_tree()
	var panel := tree.get_first_node_in_group(&"saddlebag_panel") as SaddlebagPanel
	if panel == null:
		return
	if panel.visible:
		panel.close()
		return
	var beast := who.mount if who.mount and who.mount.data.bags > 0 else null
	for m: Mount in tree.get_nodes_in_group(&"mount"):
		if beast == null and m.data.bags > 0 and m.is_near(who):
			beast = m
	if beast == null or who.is_knocked_out() or who.combat_stance:
		return
	panel.open_store(Vector3i.MAX, beast, who.bags(), "Saddlebags")
	who.play_sound(&"pluck")
