class_name Bridge
extends RefCounted
## Bridge decks (docs/rivers.md): Furnishings of the FLOOR layer with `use` &"bridge" that Home puts over water. Laid out
## from a bank, tile by tile, they carry everybody (Home takes the water's walls away under them); a deck that ends
## in the water is a jetty. They join by themselves: boards lie across the way, a beam runs along each open side,
## posts stand in the water. This says where one may go and draws it. Art: tools/make_water_art.py.

const ART := preload("res://assets/art/water/bridge.png")
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


static func _water(home: Home) -> TileMapLayer:
	return home.get_tree().get_first_node_in_group(&"world_water") as TileMapLayer


## Why no deck can go there ("" if it can): over water, joined to a bank or to another deck.
static func why_not(home: Home, tile: Vector2i) -> String:
	var water := _water(home)
	if water == null or water.get_cell_source_id(tile) < 0:
		return "NEEDS WATER"
	if Seasons.of(home.get_tree()) and Seasons.of(home.get_tree()).ice >= 0.5 and Seasons.of(home.get_tree()).frozen_at(Vector2(tile * 16) + Vector2(8, 8)):
		return "FROZEN OVER"
	for d in SIDES:
		if home.is_bridge(tile + d):
			return ""
		var data := water.get_cell_tile_data(tile + d)
		if data == null or float(data.get_custom_data("water")) < 0.75:
			return ""
	return "START AT THE BANK"


## Takes the water's walls away under a deck, or puts them back.
static func open(home: Home, tile: Vector2i, on: bool) -> void:
	for layer: Node in home.get_tree().get_nodes_in_group(&"world_water") + home.get_tree().get_nodes_in_group(&"water_wall"):
		var water := layer as TileMapLayer
		var picture := water.get_cell_atlas_coords(tile)
		if water.get_cell_source_id(tile) < 0:
			continue
		if not on:
			water.set_cell(tile, 0, picture, 0)
			continue
		var source := water.tile_set.get_source(0) as TileSetAtlasSource
		if not source.has_alternative_tile(picture, 100):
			source.create_alternative_tile(picture, 100)
			var data := source.get_tile_data(picture, 100)
			data.set_collision_polygons_count(0, 0)
			data.set_custom_data("water", source.get_tile_data(picture, 0).get_custom_data("water"))
		water.set_cell(tile, 0, picture, 100)


## Does the way run east and west over this deck?
static func _runs_across(home: Home, t: Vector2i) -> bool:
	var n := [0, 0]
	for way in 2:
		for side: int in [-1, 1]:
			var at := t
			for i in 14:
				at += (Vector2i.RIGHT if way == 0 else Vector2i.DOWN) * side
				if not home.is_bridge(at):
					break
				n[way] += 1
	return n[0] >= n[1]


static func draw(ci: CanvasItem, home: Home, t: Vector2i, at: Vector2, tint: Color = Color.WHITE) -> void:
	var across := _runs_across(home, t)
	var pick := posmod(t.x * 5 + t.y * 3 + (t.x * t.y) % 3, 4)
	ci.draw_texture_rect_region(ART, Rect2(at, Vector2(16, 16)), Rect2(pick * 16, 0 if across else 16, 16, 16), tint)
	if not home.is_bridge(t + Vector2i.DOWN):
		var posts := posmod(t.x, 3) == 0
		ci.draw_texture_rect_region(ART, Rect2(at + Vector2(0, 13), Vector2(16, 14)), Rect2(16 if posts else 0, 36, 16, 14), tint)
	if not home.is_bridge(t + Vector2i.UP):
		ci.draw_texture_rect_region(ART, Rect2(at + Vector2(0, -2), Vector2(16, 4)), Rect2(0, 32, 16, 4), tint)
	if not across:
		if not home.is_bridge(t + Vector2i.LEFT):
			ci.draw_texture_rect_region(ART, Rect2(at + Vector2(-1, 0), Vector2(4, 16)), Rect2(32, 32, 4, 16), tint)
		if not home.is_bridge(t + Vector2i.RIGHT):
			ci.draw_texture_rect_region(ART, Rect2(at + Vector2(13, 0), Vector2(4, 16)), Rect2(36, 32, 4, 16), tint)


## The town's own bridge where the west road meets the river, for the first day and for older games.
static func raise_first(home: Home) -> void:
	var water := _water(home)
	if water == null or Rivers.of(home.get_tree()) == null:
		return
	for b in RiverMap.BRIDGED:
		var from := int(b.x)
		var to := int(b.x)
		for y in range(int(b.y) - 1, int(b.y) + 2):
			var x := int(b.x)
			while water.get_cell_source_id(Vector2i(x - 1, y)) >= 0:
				x -= 1
			from = mini(from, x)
			x = int(b.x)
			while water.get_cell_source_id(Vector2i(x + 1, y)) >= 0:
				x += 1
			to = maxi(to, x)
		for y in range(int(b.y) - 1, int(b.y) + 2): # square at both ends
			for x in range(from, to + 1):
				if not home.is_bridge(Vector2i(x, y)):
					home.put(&"bridge_deck", Vector2i(x, y))
