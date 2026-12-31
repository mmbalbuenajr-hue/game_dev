class_name BossBar
extends Control
## A boss's name and health across the top of the screen while one is near and awake.

const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")
const WIDE := 220.0
const NEAR := 420.0

var _boss: Monster
var _shown: float = 1.0
var _look: float = 0.0


func _ready() -> void:
	name = "BossBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_boss = null
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		for n in get_tree().get_nodes_in_group(&"monster"):
			var m := n as Monster
			if m and m.data.is_boss and not (m is Goblin and (m as Goblin)._still != "") and player and m.global_position.distance_to(player.global_position) < NEAR:
				_boss = m
	if is_instance_valid(_boss):
		_shown = move_toward(_shown, clampf(_boss.health / _boss.data.max_health, 0.0, 1.0), delta * 0.35)
	else:
		_shown = 1.0
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_boss):
		return
	var wide := get_viewport_rect().size.x
	var x := roundf((wide - WIDE) / 2.0)
	var y := 24.0
	var chief := _boss as Goblin
	var title := chief.title() if chief else _boss.data.display_name
	var w := FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string_outline(FONT, Vector2(roundf((wide - w) / 2.0), y - 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color("0a0908"))
	draw_string(FONT, Vector2(roundf((wide - w) / 2.0), y - 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("e8d2a8"))
	draw_rect(Rect2(x - 2, y - 2, WIDE + 4, 10), Color("0a0908"))
	draw_rect(Rect2(x - 1, y - 1, WIDE + 2, 8), Color("6e5a34"), false, 1.0)
	draw_rect(Rect2(x, y, WIDE, 6), Color("1a0e0c"))
	draw_rect(Rect2(x, y, roundf(WIDE * _shown), 6), Color("e8b088"))
	draw_rect(Rect2(x, y, roundf(WIDE * clampf(_boss.health / _boss.data.max_health, 0.0, 1.0)), 6), Color("8e1f1a"))
	draw_rect(Rect2(x, y, roundf(WIDE * clampf(_boss.health / _boss.data.max_health, 0.0, 1.0)), 1), Color("c8483a"))
	draw_rect(Rect2(x, y + 8, roundf(WIDE * clampf(_boss.poise / maxf(_boss.data.max_poise, 1.0), 0.0, 1.0)), 1), Color("e8d090"))
