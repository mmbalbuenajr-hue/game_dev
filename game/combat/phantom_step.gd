class_name PhantomStep
extends SkillFx
## Phantom Step (key 7, docs/combat.md): what is seen of it. Dust bursts forward from under his foot, pale after-images hang on the way he leaps back, thin lines of air
## run after him, and where he lands a low ring. With an element in the sword it breaks out where he stood and its specks fly with him; those standing there
## get its status (Player._mark_near). It harms nobody, so nothing of it looks like a blow. The speed afterwards is a boon (BoonAura).

const PUSH := 3
const LAND := 6

var _from := Vector2.ZERO
var _next_ghost: float = 0.0
var _next_line: float = 0.0


static func start(p: Player, a: AttackData) -> SkillFx:
	return PhantomStep.new().begin(p, a)


func _enough() -> float: return LAND


func _at_frame(f: int) -> void:
	match f:
		PUSH:
			_from = global_position
			sound(&"dash_whoosh", -2.0)
			element_sound(-13.0)
			dust(global_position + aim * 6.0, 8, 14.0, aim)
			wave(position, 6.0, 20.0, 0.26, 5.0, 1.1, 0.0, &"steel")
			if element != &"":
				_leave_behind()
		LAND:
			sound(&"grass_rustle", -9.0)
			dust(global_position - aim * 4.0, 9, 11.0)
			wave(position, 5.0, 19.0, 0.3, 4.0, 9.0, 0.0, &"steel")
			if element != &"":
				fx().burst(element, global_position, 3.0, -aim, 0.5)


## The element stays a moment where he stood, as far as it marks those who stand there.
func _leave_behind() -> void:
	var far := attack.reach if attack.reach > 0.0 else 20.0
	wave(position, 5.0, far, 0.42, 7.0)
	fx().burst(element, global_position, 6.0, Vector2.ZERO, 0.9)
	for i in 5:
		fx().source(element, (global_position + spot(72.0 * i, far * 0.5) * Vector2(1, SQUASH)).round(), 3.0, 0.45, 0.5, 0.03 * i)
	if element == &"earth":
		stones(global_position, 5, 0.45)
	shine(Vector2(0, -6), 0.7)


func _step(delta: float) -> void:
	if is_over() or now() < PUSH or now() > LAND + 0.5:
		return
	_next_ghost -= delta
	_next_line -= delta
	if _next_ghost <= 0.0:
		_next_ghost = 0.035
		knight._leave_ghost()
		ghost_of(knight.rig.off_hand, 0.16)
	if _next_line <= 0.0:
		_next_line = 0.018
		fx().gust(global_position + aim * 8.0 + aim.orthogonal() * _rng.randf_range(-9.0, 9.0), _rng.randf_range(2.0, 18.0), aim * 22.0, 0.2, _rng.randf_range(8.0, 17.0))
	if element != &"":
		fx().puff(element, global_position + aim * 6.0, 8.0, aim, 0.6, 24.0 * delta)
