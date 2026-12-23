extends Control
## The fishing HUD (in the HUD; groups fishing_hud + esc_closes): "visible" while a cast is out but
## draws nothing then (the float, the timing ring and their marks by the water say it all, and
## nothing covers the float); being an esc_closes panel, Esc hides it, which cancels the cast. A
## landed fish gets a banner with its name, rarity and weight.
## Esc hides it (as an esc_closes panel): that cancels the fishing.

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
	# No panel while fishing: the float, the ring and their marks say it all and the screen stays
	# clear (it stays "visible", drawing nothing, so Esc can still close it and cancel the cast).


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
