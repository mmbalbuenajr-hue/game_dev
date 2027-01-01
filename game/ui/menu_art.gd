class_name MenuArt
extends RefCounted
## The menu's painted pieces (assets/art/ui/menu/, tools/make_menu_paintings.py): black iron, worn brass and embers, as the map and the action bar have them.
## FINE px for one of the screen's: draw them on a layer with smooth filtering (RoundButton.painted; MenuPage.paint does).

const ART := "res://assets/art/ui/menu/"
const FINE := 4.0
const SHEET := preload("res://assets/art/ui/menu/icons.png")
const LEATHER := preload("res://assets/art/ui/hud/map/leather.png")
const ICONS: Array[String] = ["audio", "display", "controls", "keys", "combos", "monsters",
	"items", "town", "folk", "quests", "conquest", "coop",
	"save", "resume", "lmb", "rmb", "wheel", "lock",
	"slash", "blunt", "pierce", "fire", "frost", "lightning",
	"earth", "holy", "dark", "blood", "nature", "wind",
	"bone", "poison", "water", "coin", "heart", "star"]

static var _kept: Dictionary = {}


## A picture by its file's name; kept loaded (one that is freed after it was drawn shows white).
static func tex(name: String) -> Texture2D:
	if not _kept.has(name):
		_kept[name] = load(ART + name + ".png")
	return _kept[name]


static func has_icon(name: String) -> bool:
	return name in ICONS


static func icon(on: CanvasItem, name: String, r: Rect2, tint: Color = Color.WHITE) -> void:
	var i := ICONS.find(name)
	if i >= 0:
		on.draw_texture_rect_region(SHEET, r, Rect2((i % 6) * 96, (i / 6) * 96, 96, 96), tint)


## A small thing with its middle at `at`, `high` tall.
static func small(on: CanvasItem, name: String, at: Vector2, high: float, tint: Color = Color.WHITE) -> void:
	var t := tex(name)
	var s := Vector2(t.get_width() * high / t.get_height(), high)
	on.draw_texture_rect(t, Rect2(at - s / 2.0, s), false, tint)


## A long piece as wide as `r`: its ends (`left`, `right` px of the picture) keep their shape.
static func long(on: CanvasItem, name: String, r: Rect2, left: float, right: float, tint: Color = Color.WHITE) -> void:
	var t := tex(name)
	var size := t.get_size()
	var k := r.size.y / size.y
	var a := left * k
	var b := right * k
	on.draw_texture_rect_region(t, Rect2(r.position, Vector2(a, r.size.y)), Rect2(0, 0, left, size.y), tint)
	on.draw_texture_rect_region(t, Rect2(r.position + Vector2(a, 0), Vector2(r.size.x - a - b, r.size.y)), Rect2(left, 0, minf(size.x - left - right, (r.size.x - a - b) / k), size.y), tint)
	on.draw_texture_rect_region(t, Rect2(Vector2(r.end.x - b, r.position.y), Vector2(b, r.size.y)), Rect2(size.x - right, 0, right, size.y), tint)


## The thin iron edge of the tile round `r`, its corners kept; `thick`: how many px of the screen for its 26 px edge.
static func edge(on: CanvasItem, r: Rect2, thick: float = 5.0, tint: Color = Color.WHITE) -> void:
	var t := tex("tile")
	var s := t.get_size()
	const C := 26.0
	var xs := [[r.position.x, thick, 0.0, C], [r.position.x + thick, r.size.x - thick * 2.0, C, s.x - C * 2.0], [r.end.x - thick, thick, s.x - C, C]]
	var ys := [[r.position.y, thick, 0.0, C], [r.position.y + thick, r.size.y - thick * 2.0, C, s.y - C * 2.0], [r.end.y - thick, thick, s.y - C, C]]
	for i in 3:
		for j in 3:
			if i != 1 or j != 1:
				on.draw_texture_rect_region(t, Rect2(xs[i][0], ys[j][0], xs[i][1], ys[j][1]), Rect2(xs[i][2], ys[j][2], xs[i][3], ys[j][3]), tint)


## Glowing iron behind something chosen, whole (not fading): a piece of the lit bar's field.
static func embers(on: CanvasItem, r: Rect2, tint: Color = Color.WHITE) -> void:
	var t := tex("bar_lit")
	var field := Rect2(40, 14, 400, t.get_height() - 28)
	var wide := minf(field.size.y * r.size.x / maxf(r.size.y, 1.0), 560.0)
	on.draw_texture_rect_region(t, r, Rect2(field.position, Vector2(wide, field.size.y)), tint)


## Dark leather, laid side by side.
static func leather(on: CanvasItem, r: Rect2, tint: Color) -> void:
	var big := LEATHER.get_size() / 3.0
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x
		while x < r.end.x:
			var part := Vector2(minf(big.x, r.end.x - x), minf(big.y, r.end.y - y))
			on.draw_texture_rect_region(LEATHER, Rect2(Vector2(x, y), part), Rect2(Vector2.ZERO, part * 3.0), tint)
			x += big.x
		y += big.y
