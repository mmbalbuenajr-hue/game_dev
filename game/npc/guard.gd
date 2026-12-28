class_name Guard
extends Townsman
## Garrick, the guard (docs/town.md, group guard): practises by the south gate and walks from gate to gate by day. When the others go to
## bed he makes one more round with a torch, and in The Long Dusk he hardly sleeps at all (Settlement.role: &"watch").

## Where he looks over the wall: inside the four gates, and the darker corners.
const POSTS: Array[Vector2] = [Vector2(129.5, 54.5), Vector2(102.5, 110.5), Vector2(168.0, 110.0), Vector2(154.0, 161.0), Vector2(129.0, 92.5), Vector2(152.5, 115.5), Vector2(128.5, 145.0),
	Vector2(112.5, 159.0), Vector2(168.0, 96.0), Vector2(140.0, 71.5)]

var _post: int = -1


func _ready() -> void:
	super()
	add_to_group(&"guard")


## How many hours of the night he is up.
static func hours(season: StringName) -> int:
	return 3 if season == &"long_dusk" else 1


func _think() -> void:
	if role != &"watch" or table_game or not errand.is_empty():
		super()
		return
	carry(null)
	_post = (_post + randi_range(1, 3)) % POSTS.size() if _post >= 0 else randi() % POSTS.size()
	if go(POSTS[_post] * 16.0, 24.0, Do.REST):
		hold(Settlement.item(&"torch"))


func _arrived() -> void:
	super()
	if role == &"watch":
		hold(Settlement.item(&"torch"))
		_wait = randf_range(4.0, 8.0)
