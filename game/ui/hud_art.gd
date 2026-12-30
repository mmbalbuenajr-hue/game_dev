class_name HudArt
extends RefCounted
## The HUD's painted pieces (assets/art/ui/hud/frame/, tools/make_hud_paintings.py, tools/make_action_bar_art.py): FINE px for one of the screen's, so draw
## them on a layer with smooth filtering (RoundButton.painted). Small icons by name, key plates, and words in the medieval hand.

const ART := "res://assets/art/ui/hud/frame/"
const SHEET := preload("res://assets/art/ui/hud/frame/icons.png")
const PLAQUE := preload("res://assets/art/ui/hud/frame/plaque.png")
const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const ICONS: Array[StringName] = [&"sword", &"shield", &"dash", &"block", &"potion_health",
	&"potion_stamina", &"day", &"dusk", &"night", &"clear",
	&"overcast", &"light_rain", &"heavy_rain", &"thunderstorm", &"fog",
	&"snow", &"blizzard", &"gloom", &"spring", &"summer",
	&"autumn", &"winter", &"long_dusk", &"skull", &"map"]


static var _kept: Dictionary = {}


## A picture by its file's name; kept loaded (one that is freed after it was drawn shows white).
static func tex(name: String) -> Texture2D:
	if not _kept.has(name):
		_kept[name] = load(ART + name + ".png")
	return _kept[name]


static func icon(on: CanvasItem, name: StringName, r: Rect2, tint: Color = Color.WHITE) -> void:
	var i := ICONS.find(name)
	if i >= 0:
		on.draw_texture_rect_region(SHEET, r, Rect2((i % 5) * 96, (i / 5) * 96, 96, 96), tint)


## A little iron plate for a key's name, `r` big (its ends keep their shape).
static func plaque(on: CanvasItem, r: Rect2) -> void:
	var end := minf(r.size.y * 0.6, r.size.x / 2.0)
	on.draw_texture_rect_region(PLAQUE, Rect2(r.position, Vector2(end, r.size.y)), Rect2(0, 0, 26, 44))
	on.draw_texture_rect_region(PLAQUE, Rect2(r.position + Vector2(end, 0), Vector2(r.size.x - end * 2.0, r.size.y)), Rect2(26, 0, 60, 44))
	on.draw_texture_rect_region(PLAQUE, Rect2(Vector2(r.end.x - end, r.position.y), Vector2(end, r.size.y)), Rect2(86, 0, 26, 44))


## How wide the plate for a key's name is.
static func plaque_size(font: Font, key: String) -> Vector2:
	return Vector2(maxf(ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 7.0, 12.0), 11.0)


## Words with a dark edge; `at` is the left end of the line they stand on. Returns how wide they are.
static func words(on: CanvasItem, at: Vector2, text: String, big: int, color: Color, edge: int = 3) -> float:
	on.draw_string_outline(HAND, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, edge, Color(0.03, 0.02, 0.02, 0.9 * color.a))
	on.draw_string(HAND, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)
	return width(text, big)


static func width(text: String, big: int) -> float:
	return HAND.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x


## THE OLD MILL -> The Old Mill (the medieval hand is never all capitals).
static func plain(text: String) -> String:
	var out := PackedStringArray()
	for w in text.to_lower().split(" "):
		out.append(w.left(1).to_upper() + w.substr(1) if out.is_empty() or w not in ["of", "the", "and", "in"] else w)
	return " ".join(out)
