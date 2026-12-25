class_name AnimalPanel
extends StationPanel
## A herd at a glance (F at its house or a trough; group animal_panel). On top the beasts, each with a bar for how it is; below
## the feed, the water and what waits to be fetched. All pictures:
##   an empty place    click: one from his bag moves in
##   a beast           right click: slaughtered (his own, grown ones)
##   feed, water       click: what he carries goes in (feed can be dragged there too)
##   what waits        click: into his bag; wool on their backs: the shears
## The town's animals he may feed, no more.

const STEP := SLOT + GAP

var farm: Livestock
var herd: Livestock.Herd
var _no: float = 0.0 ## that can't be done: a blink


func _ready() -> void:
	super()
	add_to_group(&"animal_panel")
	leave_distance = 96.0


func open_for(h: Livestock.Herd, at: Node2D) -> void:
	herd = h
	title = ("THE TOWN'S " if h.town else "YOUR ") + String({&"cow": "CATTLE", &"sheep": "SHEEP", &"goat": "GOATS", &"pig": "PIGS", &"chicken": "HENS"}.get(h.data.id, h.data.display_name.to_upper()))
	body = Vector2(STEP * maxi(ceili(h.data.room / float(_rows())), 6) + 18.0, 50.0 + _rows() * (STEP + 4.0))
	lift = 52.0
	open_at(at)


func _rows() -> int:
	return 2 if herd.data.room > 6 else 1


func beast_rect(i: int) -> Rect2:
	var per := ceili(herd.data.room / float(_rows()))
	return Rect2(Vector2(roundf((body.x - per * STEP) / 2.0) + (i % per) * STEP, TAB_H + 8.0 + (i / per) * (STEP + 4.0)), Vector2(SLOT, SLOT))


func low_rect(i: int) -> Rect2:
	return Rect2(Vector2(10.0 + i * STEP + (6.0 if i > 1 else 0.0), TAB_H + body.y - SLOT - 12.0), Vector2(SLOT, SLOT))


## What waits, in slots: [item, count]; the shears' work comes first.
func waiting() -> Array:
	var out: Array = []
	if not herd.town and farm.wool_waits(herd):
		out.append([Settlement.item(&"sickle"), -1])
	for id: StringName in herd.ready:
		out.append([Settlement.item(id), int(herd.ready[id])])
	return out


func _process(delta: float) -> void:
	_no = maxf(_no - delta, 0.0)
	if visible and (herd == null or not farm.herds.has(herd.key)):
		close()
	super(delta)


## The best feed he carries: [slot, item], or [].
func _feed_in_bag() -> Array:
	for id: StringName in herd.data.eats:
		for i in _player.inventory.slots.size():
			var s := _player.inventory.slots[i]
			if not s.is_empty() and s.item.id == id:
				return [i, s.item]
	return []


func _clicked(at: Vector2, right: bool) -> void:
	for i in herd.data.room:
		if beast_rect(i).has_point(at):
			_done(_slaughter(i) if right and i < herd.beasts.size() else (not right and i >= herd.beasts.size() and _move_in()))
			return
	if low_rect(0).has_point(at):
		var feed := _feed_in_bag()
		var n := farm.give_feed(herd, feed[1], _player.inventory.slots[feed[0]].count) if not feed.is_empty() else 0
		if n > 0:
			_player.inventory.remove(feed[0], n)
		_done(n > 0, &"grass_rustle")
	elif low_rect(1).has_point(at):
		_done(_pour(), &"water_plop")
	else:
		var what := waiting()
		for i in what.size():
			if low_rect(2 + i).has_point(at):
				_done(_fetch(what[i]), &"pluck")
				return


func _done(well: bool, sound: StringName = &"pluck") -> void:
	if well:
		_player.play_sound(sound)
	else:
		_no = 0.5


func _move_in() -> bool:
	if herd.town or _player.inventory.count_of(herd.data.live) == 0 or not farm.add_beast(herd):
		return false
	_player.inventory.take(herd.data.live, 1)
	return true


func _slaughter(i: int) -> bool:
	if herd.town:
		return false
	var got := farm.butcher(herd, i)
	for id: StringName in got:
		_into_bag(id, int(got[id]))
	return not got.is_empty()


func _pour() -> bool:
	for i in _player.inventory.slots.size():
		var s := _player.inventory.slots[i]
		if not s.is_empty() and s.item.water_capacity > 0 and s.water > 0:
			if not farm.give_water(herd):
				return false
			_player.inventory.set_water(i, s.water - 1)
			return true
	return false


func _fetch(what: Array) -> bool:
	if herd.town:
		return false
	if int(what[1]) < 0:
		return farm.shear(herd) > 0
	var id: StringName = (what[0] as ItemData).id
	var n := farm.collect(herd, id)
	_into_bag(id, n)
	return n > 0


## What doesn't fit falls at his feet.
func _into_bag(id: StringName, n: int) -> void:
	var it := Settlement.item(id)
	for i in _player.inventory.add(it, n):
		var p := ItemPickup.new()
		p.item = it
		p.position = _player.global_position
		_player.get_parent().add_child(p)
		p.pop(Vector2(randf_range(-14, 14), randf_range(4, 12)))


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	var s := dragged_stack(data)
	return s != null and herd != null and (farm.worth(herd, s.item) > 0.0 or (s.item == herd.data.live and not herd.town))


func _drop_data(_at: Vector2, data: Variant) -> void:
	var s := dragged_stack(data)
	if s == null:
		return
	var i := int(data["inventory_slot"])
	if s.item == herd.data.live:
		_done(farm.add_beast(herd) and _player.inventory.remove(i, 1) != null)
		return
	var n := farm.give_feed(herd, s.item, s.count)
	if n > 0:
		_player.inventory.remove(i, n)
	_done(n > 0, &"grass_rustle")


func _draw_body() -> void:
	if herd == null:
		return
	var over := ""
	for i in herd.data.room:
		var r := beast_rect(i)
		draw_slot(r)
		if i >= herd.beasts.size():
			draw_item(r, herd.data.live, 1, true)
			if r.has_point(_mouse) and not herd.town:
				over = "ROOM FOR ONE MORE"
			continue
		var b: Dictionary = herd.beasts[i]
		var grown := herd.is_grown(b)
		var tex := herd.data.live.icon
		var s := minf(1.0, 21.0 / maxf(tex.get_width(), tex.get_height())) * (1.0 if grown or herd.data.id != &"chicken" else 0.7)
		var box := (tex.get_size() * s).round()
		draw_texture_rect(tex, Rect2((r.position + (r.size - box) / 2.0).round() - Vector2(0, 1), box), false)
		_bar(Rect2(r.position + Vector2(4, SLOT - 5), Vector2(SLOT - 8, 2)), float(b["happy"]))
		if r.has_point(_mouse):
			over = "%s   %d DAYS OLD" % [(herd.data.display_name if grown else herd.data.young_name).to_upper(), int(b["age"])]
			if not herd.town and grown:
				over += "   RIGHT CLICK: SLAUGHTER"
	draw_rect(Rect2(10, low_rect(0).position.y - 6, body.x - 20, 1), Color(0, 0, 0, 0.5))
	var feed := low_rect(0)
	draw_slot(feed)
	var hay := Settlement.item(herd.data.eats.keys()[0])
	draw_item(feed, hay, 1, herd.feed < 0.05)
	_bar(Rect2(feed.position + Vector2(2, SLOT + 2), Vector2(SLOT - 4, 3)), herd.feed / herd.feed_max())
	var water := low_rect(1)
	draw_slot(water)
	draw_item(water, Settlement.item(&"wooden_bucket"), 1, herd.water < 0.05)
	_bar(Rect2(water.position + Vector2(2, SLOT + 2), Vector2(SLOT - 4, 3)), herd.water / Livestock.WATER_DAYS, Color("6fa8c0"))
	if feed.has_point(_mouse):
		var likes: Array = herd.data.eats.keys().map(func(id: StringName) -> String: return Settlement.item(id).display_name.to_upper())
		over = "EATS " + ", ".join(PackedStringArray(likes.slice(0, 4)))
		if farm.grazing(herd):
			over = "ON THE GRASS TILL WINTER"
	elif water.has_point(_mouse):
		over = "WATER FOR %d DAYS" % ceili(herd.water)
	var what := waiting()
	for i in maxi(what.size(), 2):
		var r := low_rect(2 + i)
		draw_slot(r, i < what.size() and not herd.town)
		if i < what.size():
			draw_item(r, what[i][0], absi(int(what[i][1])), herd.town)
			if r.has_point(_mouse):
				over = "SHEAR THEM" if int(what[i][1]) < 0 else ("THE HERDSMAN FETCHES IT" if herd.town else (what[i][0] as ItemData).display_name.to_upper())
	if herd.breed > 0.0: # a young one is on its way
		var at := Vector2(body.x - 19, low_rect(0).position.y + 4)
		FarmAnimal.heart(self, at)
		_bar(Rect2(at + Vector2(-2, 10), Vector2(12, 3)), herd.breed / herd.data.breed_days, Color("d0644a"))
		if Rect2(at - Vector2(3, 3), Vector2(14, 18)).has_point(_mouse):
			over = "%s IN %d DAYS" % [herd.data.young_name.to_upper(), ceili(herd.data.breed_days - herd.breed)]
	if _no > 0.0 and fmod(_no, 0.2) > 0.1:
		draw_rect(Rect2(Vector2(3, TAB_H + 3), body - Vector2(6, 6)), Color("d0644a"), false, 1.0)
	if over != "":
		var w := FONT.get_string_size(over, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(roundf((size.x - w) / 2.0), maxf(_mouse.y - 12.0, 10.0)).round()
		draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), SHADOW)
		draw_string(FONT, at, over, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)


func _bar(r: Rect2, full: float, tint: Color = Color.TRANSPARENT) -> void:
	draw_rect(r.grow(1), SHADOW)
	full = clampf(full, 0.0, 1.0)
	if tint.a == 0.0:
		tint = Color("8fbf6a") if full >= 0.6 else (Color("d6b14a") if full >= 0.35 else Color("d0644a"))
	draw_rect(Rect2(r.position, Vector2(ceilf(r.size.x * full), r.size.y)), tint)
