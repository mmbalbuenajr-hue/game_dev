extends Control
## The fishing HUD (in the HUD, over the hotbar; groups fishing_hud + esc_closes): shown only while a
## cast is out. A small slate panel with one line of what to do now: while waiting the water, depth
## and bait; during the reeling minigame (whose ring sits by the fish, FishingOverlay) the fish's
## rarity colour, the perfect streak and a hint; a landed fish gets a banner with its name, rarity
## and weight.
## Esc hides it (as an esc_closes panel): that cancels the fishing.

const W := 150.0
const H_FIGHT := 28.0
const H_WAIT := 26.0
const BOTTOM_GAP := 92.0 ## px above the screen's bottom edge (clear of the potion slots)
const CRIT_COL := Color("c0503c")
const PROGRESS_COL := Color("e0c070")

var _controller: FishingController
var _self_hiding: bool = false
var _t: float = 0.0
var _banner_fish: FishData
var _banner_weight: float = 0.0
var _banner_left: float = 0.0


func _ready() -> void:
	add_to_group(&"fishing_hud")
	add_to_group(&"esc_closes") # Esc hides it first (SettingsMenu): that cancels the cast
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	visibility_changed.connect(_on_visibility_changed)


func _find() -> void:
	var player := get_tree().get_first_node_in_group(&"player")
	if player and player.has_node(^"Fishing"):
		_controller = player.get_node(^"Fishing") as FishingController
		_controller.fish_caught.connect(_on_caught)


func _on_caught(fish: FishData, weight: float) -> void:
	_banner_fish = fish
	_banner_weight = weight
	_banner_left = 2.4


func _on_visibility_changed() -> void:
	if not visible and not _self_hiding and _controller and _controller.is_active():
		_controller.cancel() # Esc


func _process(delta: float) -> void:
	if _controller == null:
		_find()
		if _controller == null:
			return
	_t += delta
	_banner_left = maxf(_banner_left - delta, 0.0)
	var want := _controller.is_active() or _banner_left > 0.0
	if want != visible:
		_self_hiding = true
		visible = want
		_self_hiding = false
	if visible:
		queue_redraw()


func _draw() -> void:
	var c := _controller
	if c == null:
		return
	if _banner_left > 0.0 and _banner_fish:
		_draw_banner()
	if not c.is_active():
		return
	var fighting := c.phase == FishingController.Phase.FIGHTING and c.encounter != null
	var h := H_FIGHT if fighting else H_WAIT
	var w := W
	if fighting:
		w = maxf(W, UiFrame.width(_hint(c.encounter)[0]) + 28.0)
	else:
		for line: String in _wait_lines(c):
			w = maxf(w, UiFrame.width(line) + 28.0)
	w = roundf(w / 2.0) * 2.0
	var r := Rect2(Vector2(roundf((size.x - w) / 2.0), size.y - BOTTOM_GAP - h), Vector2(w, h))
	UiFrame.panel(self, r)
	var x0 := r.position.x + 8.0
	var y := r.position.y + 10.0
	if fighting:
		_draw_fight(c, r, x0, y)
	else:
		_draw_wait(c, r, x0, y)


func _wait_lines(c: FishingController) -> Array[String]:
	var lines: Array[String] = []
	match c.phase:
		FishingController.Phase.CHARGING:
			lines = ["RELEASE LMB TO CAST", "MOUSE: AIM   ESC: CANCEL"]
		FishingController.Phase.WAITING, FishingController.Phase.APPROACH, FishingController.Phase.NIBBLING:
			lines = [_where(c), "LMB: REEL IN   ESC: CANCEL"]
		FishingController.Phase.BITE:
			lines = ["STRIKE! (LMB)", "THE FLOAT WENT UNDER"]
	return lines


func _draw_wait(c: FishingController, r: Rect2, x0: float, y: float) -> void:
	var line1 := ""
	var line2 := ""
	var col := UiFrame.CREAM
	match c.phase:
		FishingController.Phase.CHARGING:
			line1 = "RELEASE LMB TO CAST"
			line2 = "MOUSE: AIM   ESC: CANCEL"
		FishingController.Phase.CASTING:
			line1 = "CASTING..."
		FishingController.Phase.WAITING, FishingController.Phase.APPROACH, FishingController.Phase.NIBBLING:
			line1 = _where(c)
			line2 = "LMB: REEL IN   ESC: CANCEL"
		FishingController.Phase.BITE:
			line1 = "STRIKE! (LMB)"
			col = UiFrame.CREAM_LIT if fmod(_t * 6.0, 1.0) < 0.5 else PROGRESS_COL
			line2 = "THE FLOAT WENT UNDER"
		FishingController.Phase.HOOKING:
			line1 = "HOOKED!"
			col = PROGRESS_COL
		FishingController.Phase.LANDING:
			line1 = "LANDING IT..."
			col = PROGRESS_COL
		FishingController.Phase.SHOWING:
			line1 = "CAUGHT!"
			col = PROGRESS_COL
		FishingController.Phase.SNAPPED:
			line1 = "THE LINE SNAPPED"
			col = CRIT_COL
		FishingController.Phase.ESCAPED:
			line1 = "IT GOT AWAY"
			col = UiFrame.DIM
	UiFrame.text_centered(self, line1, Vector2(r.get_center().x, y), col)
	if line2 != "":
		UiFrame.text_centered(self, line2, Vector2(r.get_center().x, y + 10.0), UiFrame.DIM)


## "DUSKMERE LAKE - DEEP - BAIT: EARTHWORM x9"
func _where(c: FishingController) -> String:
	var parts: Array[String] = []
	if c.waters and c.body >= 0 and c.waters.body_name(c.body) != "":
		parts.append(c.waters.body_name(c.body))
	parts.append(String(WaterAreaData.DEPTH_NAMES[c.depth]).to_upper())
	if c.bait_item:
		parts.append("%s x%d" % [c.bait_item.display_name.to_upper(), c.player.inventory.count_of(c.bait_item)])
	else:
		parts.append("NO BAIT")
	return " - ".join(parts)


func _draw_fight(c: FishingController, r: Rect2, x0: float, y: float) -> void:
	var enc := c.encounter
	UiFrame.text(self, "???", Vector2(x0, y), enc.fish.rarity_color())
	var streak := "PERFECT STREAK x%d" % enc.streak if enc.streak >= 2 else ""
	if streak != "":
		UiFrame.text(self, streak, Vector2(r.end.x - 8.0 - UiFrame.width(streak), y), PROGRESS_COL)
	var hint := _hint(enc)
	UiFrame.text_centered(self, hint[0], Vector2(r.get_center().x, r.end.y - 6.0), hint[1])


## [text, colour]: one short line of what to do right now.
func _hint(enc: FishingEncounter) -> Array:
	if enc.tension >= 1.0:
		return ["HIT THE MARK TO SAVE THE LINE!", CRIT_COL if fmod(_t * 6.0, 1.0) < 0.5 else UiFrame.CREAM_LIT]
	if enc.phase.clear_all_zones:
		return ["HIT EVERY MARK!", PROGRESS_COL]
	if enc.is_slipping():
		return ["REEL OR IT SLIPS AWAY!", Color("c38b80")]
	return ["LMB WHEN THE NEEDLE IS ON THE MARK", UiFrame.CREAM]


## The catch: the fish's picture, name, rarity and weight, high on the screen for a moment.
func _draw_banner() -> void:
	var f := _banner_fish
	var w := maxf(UiFrame.width(f.display_name.to_upper()) + 48.0, 120.0)
	var r := Rect2(Vector2(roundf((size.x - w) / 2.0), 52.0), Vector2(w, 34))
	UiFrame.panel(self, r)
	if f.item and f.item.icon:
		draw_texture_rect(f.item.icon, Rect2(r.position + Vector2(6, 1), Vector2(32, 32)), false)
	var x := r.position.x + 42.0
	UiFrame.text(self, f.display_name.to_upper(), Vector2(x, r.position.y + 11.0), UiFrame.CREAM_LIT)
	UiFrame.text(self, f.rarity_name().to_upper(), Vector2(x, r.position.y + 20.0), f.rarity_color())
	UiFrame.text(self, "%.1f KG" % _banner_weight, Vector2(x, r.position.y + 29.0), UiFrame.DIM)
