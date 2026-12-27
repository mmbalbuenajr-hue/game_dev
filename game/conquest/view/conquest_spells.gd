class_name ConquestSpells
extends RefCounted
## What abilities, bonuses and changed ground look and sound like (docs/conquest.md): spells.png, ground.png and dragon.png of
## tools/make_conquest_spells.py. FigurineAbility.look names a picture.

const SIZE := Vector2(48, 48)
const FRAMES := 8
const FEET := Vector2(24, 34) ## where in the picture he stands
## The rows of spells.png: where it is seen (&"target", &"self" or &"place": every tile it reaches), how long (s), the sound.
const LOOKS := {
	&"heavy": [&"target", 0.45, &"axe_chop"], &"slash": [&"target", 0.4, &"skill_slash"], &"sweep": [&"self", 0.45, &"skill_slash"], &"thrust": [&"target", 0.35, &"skill_thrust"], &"shield": [&"self", 0.7, &"shield_block"],
	&"drum": [&"self", 0.8, &"spell_drum"], &"cry": [&"self", 0.7, &"spell_horn"], &"heal": [&"target", 0.9, &"potion_drink"], &"holy": [&"target", 0.9, &"spell_holy"], &"roots": [&"place", 0.9, &"spell_roots"], &"web": [&"place", 0.9, &"leaves_rustle"],
	&"fire": [&"place", 0.8, &"spell_fire"], &"frost": [&"place", 0.9, &"spell_frost"], &"bolt": [&"target", 0.4, &"spell_thunder"], &"skull": [&"target", 0.9, &"spell_dark"], &"soul": [&"self", 0.9, &"spell_dark"], &"claw": [&"target", 0.4, &"skill_slash"],
	&"crack": [&"place", 0.8, &"shield_slam"], &"smoke": [&"self", 0.6, &"dash_whoosh"], &"mark": [&"target", 0.9, &"skill_thrust"], &"banner": [&"self", 0.9, &"spell_horn"], &"venom": [&"place", 0.9, &"water_plop"], &"leaves": [&"self", 1.0, &"spell_roots"],
	&"blood": [&"target", 0.5, &"axe_chop"], &"shadow": [&"target", 0.5, &"dash_whoosh"], &"rupture": [&"place", 1.0, &"tree_crash"], &"ash": [&"place", 1.1, &"spell_dark"], &"night": [&"self", 1.3, &"spell_dark"], &"fortress": [&"self", 1.0, &"shield_slam"],
	&"dust": [&"self", 0.5, &"hoof_step"], &"bone": [&"target", 0.4, &"pick_hit"], &"stone": [&"target", 0.4, &"pick_hit"], &"rain": [&"place", 0.7, &"dash_whoosh"],
}
const ON_ARRIVAL: Array[StringName] = [&"fire", &"venom", &"ash", &"web", &"rain", &"frost", &"bone", &"stone", &"mark", &"holy"] ## seen when the shot is there
## The rows of ground.png.
const GROUND: Array[StringName] = [&"web", &"roots", &"thorns", &"trap", &"fire", &"frost", &"winter", &"mire", &"hush", &"stones", &"shelter", &"wall", &"fortress", &"grove", &"flag", &"banner", &"ash"]
const FLAGS: Array[StringName] = [&"flag", &"banner"] ## these stand there with a cloth
## What a bonus looks like when it shows: picture, colour of its ring.
const BONDS := {
	&"kingdom": [&"banner", Color("f4cc68")], &"wildfolk": [&"claw", Color("e08850")], &"goblinkin": [&"cry", Color("9cc050")], &"undead": [&"soul", Color("8cdcb8")], &"woodland": [&"roots", Color("88b050")], &"forsaken": [&"blood", Color("d04438")],
	&"elemental": [&"fire", Color("a8e0f0")], &"ancient": [&"soul", Color("8cdcb8")], &"guardian": [&"shield", Color("c8d8e4")], &"warrior": [&"heavy", Color("f0dca0")], &"archer": [&"mark", Color("f0dca0")], &"assassin": [&"shadow", Color("b088c8")],
	&"cavalry": [&"dust", Color("d8b078")], &"spearman": [&"thrust", Color("e0e8ec")], &"healer": [&"holy", Color("f8e4a0")], &"support": [&"banner", Color("f4cc68")], &"controller": [&"smoke", Color("a89484")], &"summoner": [&"night", Color("b088c8")],
	&"commander": [&"cry", Color("f4cc68")], &"monster": [&"claw", Color("e05c40")],
}


static func has(look: StringName) -> bool:
	return LOOKS.has(look)


static func draw(ci: CanvasItem, look: StringName, at: Vector2, k: float, big: float = 1.0, left: bool = false, c: Color = Color.WHITE) -> void:
	var n := clampi(int(k * FRAMES), 0, FRAMES - 1)
	ci.draw_set_transform(at.round(), 0.0, Vector2(-big if left else big, big))
	ci.draw_texture_rect_region(FigurineArt.tex("spells"), Rect2(-FEET, SIZE), Rect2(n * SIZE.x, LOOKS.keys().find(look) * SIZE.y, SIZE.x, SIZE.y), c)
	ci.draw_set_transform(Vector2.ZERO)


static func ground(ci: CanvasItem, kind: StringName, corner: Vector2, frame: int, c: Color = Color.WHITE) -> void:
	ci.draw_texture_rect_region(FigurineArt.tex("ground"), Rect2(corner, Vector2(30, 32)), Rect2((frame & 3) * 30, GROUND.find(kind) * 32, 30, 32), c)
