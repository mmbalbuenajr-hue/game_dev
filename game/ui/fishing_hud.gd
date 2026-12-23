extends Control
## The fishing HUD (in the HUD, over the hotbar; groups fishing_hud + esc_closes): shown only while a
## cast is out. A small slate panel with, during the fight, the line tension meter (slack / good /
## high / critical zones), the fish's stamina, catch progress and one line of what to do now
## (COUNTER LEFT (A), HOLD TO REEL, RELEASE LINE!, FISH EXHAUSTED...). While waiting it shows the
## water, depth and bait; a landed fish gets a banner with its name, rarity and weight.
## Esc hides it (as an esc_closes panel): that cancels the fishing.

const W := 150.0
const H_FIGHT := 52.0
const H_WAIT := 26.0
const BOTTOM_GAP := 92.0 ## px above the screen's bottom edge (clear of the potion slots)
const SLACK_COL := Color("5a6f80")
const GOOD_COL := Color("6f9a58")
const HIGH_COL := Color("c09040")
const CRIT_COL := Color("c0503c")
const STAMINA_COL := Color("d08848")
const PROGRESS_COL := Color("e0c070")
const BAR_BACK := Color("0c1014")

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
	var rules := c.rules
	var bar_w := r.size.x - 16.0
	# who's on the line: a name only once landed; the rarity shows in the colour
	var who := "???"
	UiFrame.text(self, who, Vector2(x0, y), enc.fish.rarity_color())
	var state_text := String(FishingEncounter.STATE_NAMES[enc.state]).to_upper()
	UiFrame.text(self, state_text, Vector2(r.end.x - 8.0 - UiFrame.width(state_text), y), UiFrame.DIM)
	# tension: zones, then a marker
	var ty := y + 4.0
	var bar := Rect2(Vector2(x0, ty), Vector2(bar_w, 5))
	draw_rect(bar.grow(1), BAR_BACK)
	var low := rules.low_tension / 1.2
	var crit := rules.critical_tension / 1.2
	var high := lerpf(rules.low_tension, rules.critical_tension, 0.82) / 1.2
	_zone(bar, 0.0, low, SLACK_COL)
	_zone(bar, low, high, GOOD_COL)
	_zone(bar, high, crit, HIGH_COL)
	_zone(bar, crit, 1.0, CRIT_COL)
	var tx := bar.position.x + roundf(bar_w * clampf(enc.tension / 1.2, 0.0, 1.0))
	var marker := UiFrame.CREAM_LIT
	if enc.tension_zone() == 3 and fmod(_t * 8.0, 1.0) < 0.5:
		marker = CRIT_COL
	draw_rect(Rect2(Vector2(tx - 1, ty - 2), Vector2(3, 9)), BAR_BACK)
	draw_rect(Rect2(Vector2(tx, ty - 1), Vector2(1, 7)), marker)
	# fish stamina and catch progress
	_meter(Rect2(Vector2(x0, ty + 9), Vector2(bar_w, 2)), enc.stamina / maxf(enc.max_stamina, 0.01), STAMINA_COL)
	_meter(Rect2(Vector2(x0, ty + 14), Vector2(bar_w, 2)), enc.progress, PROGRESS_COL)
	UiFrame.text(self, "FISH", Vector2(x0, ty + 23), STAMINA_COL.darkened(0.1))
	UiFrame.text(self, "CATCH %d%%" % roundi(enc.progress * 100.0), Vector2(x0 + 30, ty + 23), PROGRESS_COL.darkened(0.1))
	# what to do now
	var hint := _hint(enc)
	UiFrame.text_centered(self, hint[0], Vector2(r.get_center().x, r.end.y - 6.0), hint[1])


func _zone(bar: Rect2, from: float, to: float, col: Color) -> void:
	var x := bar.position.x + roundf(bar.size.x * from)
	var w := roundf(bar.size.x * to) - roundf(bar.size.x * from)
	draw_rect(Rect2(Vector2(x, bar.position.y), Vector2(w, bar.size.y)), col.darkened(0.35))
	draw_rect(Rect2(Vector2(x, bar.position.y), Vector2(w, 1)), col)


func _meter(r: Rect2, v: float, col: Color) -> void:
	draw_rect(r.grow(1), BAR_BACK)
	draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * clampf(v, 0.0, 1.0)), r.size.y)), col)


## [text, colour] for what he should do right now.
func _hint(enc: FishingEncounter) -> Array:
	var counter := enc.counter_vector()
	var how := "COUNTER %s (%s)" % [FishingEncounter.words_for(counter), FishingEncounter.keys_for(counter)]
	if enc.tension_zone() == 3:
		return ["RELEASE LINE!", CRIT_COL if fmod(_t * 6.0, 1.0) < 0.5 else UiFrame.CREAM_LIT]
	match enc.state:
		FishingEncounter.State.EXHAUSTED:
			return ["FISH EXHAUSTED - HOLD TO REEL", PROGRESS_COL]
		FishingEncounter.State.RECOVERING:
			return ["IT'S RESTING - REEL CAREFULLY", UiFrame.CREAM]
		FishingEncounter.State.DASH_WARNING:
			return ["BRACE! " + how, Color.WHITE]
		FishingEncounter.State.DASHING:
			return ["DON'T REEL! " + how, HIGH_COL]
		FishingEncounter.State.FINAL_STRUGGLE:
			return ["FINAL STRUGGLE! " + how, CRIT_COL]
	if enc.tension_zone() == 0:
		return ["SLACK LINE - " + how, SLACK_COL.lightened(0.3)]
	if enc.tension_zone() == 2:
		return ["EASE OFF - " + how, HIGH_COL]
	return [how, UiFrame.CREAM_LIT if enc.input_quality >= 1.0 else UiFrame.CREAM]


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
