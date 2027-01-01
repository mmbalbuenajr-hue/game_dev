class_name Carried
extends RefCounted
## What somebody carries in his hands as it looks there: the bag's pictures are as big as his head, so they are made smaller, with their dark outline drawn
## anew. (Townsman.carry)

const SIZES := {&"logs": 0.9, &"hay": 1.0, &"charcoal": 0.75} ## of the bag's picture
const FOOD := 0.62
const REST := 0.7
const INK := Color("1c110b")

static var _made: Dictionary = {}


## CharacterRig.GRIPS: a mug in one hand, a pail hangs from it (&""), all else in both arms.
static func how(item: ItemData) -> StringName:
	return &"cup" if item.id == &"ale" else &"" if item.tool == &"water" else &"arms"


static func picture(item: ItemData) -> Texture2D:
	if item.tool == &"water":
		return item.held_texture
	if not _made.has(item.id):
		_made[item.id] = ImageTexture.create_from_image(_mug() if item.id == &"ale" else small(item.icon.get_image(), float(SIZES.get(item.id, FOOD if item.kind == ItemData.Kind.FOOD else REST))))
	return _made[item.id]


static func _mug() -> Image:
	const ROWS := [".iiii..", "iwwwwi.", "iwbwbii", "iabbb.i", "issssii", "iabbbi.", ".iiii.."]
	var ink := {"i": INK, "w": Color("ece2c4"), "b": Color("8a5a36"), "a": Color("ab7a4c"), "s": Color("8a8478")}
	var out := Image.create(7, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		for x in 7:
			if ROWS[y][x] != ".":
				out.set_pixel(x, y, ink[ROWS[y][x]])
	return out


static func small(from: Image, share: float) -> Image:
	from = from.duplicate()
	if from.is_compressed():
		from.decompress()
	from.convert(Image.FORMAT_RGBA8)
	var cut := from.get_region(from.get_used_rect())
	if share >= 1.0:
		return cut
	# without its outline, smaller, and a new one round it
	var size := cut.get_size()
	var inner := cut.get_region(Rect2i(1, 1, maxi(size.x - 2, 1), maxi(size.y - 2, 1)))
	var w := maxi(roundi(size.x * share) - 2, 2)
	var h := maxi(roundi(size.y * share) - 2, 2)
	inner.resize(w, h, Image.INTERPOLATE_TRILINEAR if share <= 0.5 else Image.INTERPOLATE_BILINEAR)
	var out := Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	var full := func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < w and y < h and inner.get_pixel(x, y).a > 0.5
	for y in h + 2:
		for x in w + 2:
			if full.call(x - 1, y - 1):
				out.set_pixel(x, y, Color(inner.get_pixel(x - 1, y - 1), 1.0))
			elif full.call(x - 2, y - 1) or full.call(x, y - 1) or full.call(x - 1, y - 2) or full.call(x - 1, y):
				out.set_pixel(x, y, INK)
	return out
