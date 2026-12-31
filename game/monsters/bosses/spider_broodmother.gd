class_name SpiderBroodmother
extends Giant
## The Broodmother. Her belly is full of children, and one can see them move.
## 1 her forelegs come down like spears; webs in a wide fan (they hold your feet: dash out); venom rains.
## 2 she lays eggs: break them before they open, or there are three more spiders for each.
## 3 she goes up out of sight, and comes down on you: watch the shadow. Where she lands the venom stays.

const HIGH := 330.0


func _ready() -> void:
	super()
	tone = &"venom"
	words = "Mother of the white wood"
	name_color = Color("d8e890")
	asleep_sight = 120.0
	opens = {2: &"lay", 3: &"crush"}
	steps = &"spider_steps"


func _land(which: int) -> void:
	var world := get_parent()
	match _move.id:
		&"lay":
			_lay_egg()
		&"rain":
			for who in Coop.players(get_tree()):
				if who.global_position.distance_to(global_position) < 460.0:
					_burn_under(_move, who)
		&"spear":
			super(which)
			if phase >= 2:
				_rifts(3, _move, 0.5, 0.6, 190.0, 11.0, 1.3)
		&"crush":
			super(which)
			GoblinCloud.lay(world, global_position, 74.0, 6.0, 6.0, &"venom", self)
			for i in 3:
				_guard_up("spiderling", 8, 40.0, 80.0)
		_:
			super(which)


func _lay_egg() -> void:
	var egg := _guard_up("spider_egg", 6, 60.0, 150.0)
	if egg:
		GoblinFx.burst(get_parent(), &"web", egg.global_position, 8.0)


## She goes up on a thread: out of the picture, her shadow stays.
func _lift() -> void:
	super()
	if _move and _move.id == &"crush" and _clip.air.size() == 2:
		var k := clampf((_clock - float(_clip.air[0])) / (float(_clip.air[1]) - float(_clip.air[0])), 0.0, 1.0)
		var up := smoothstep(0.0, 0.35, k) * (1.0 - pow(smoothstep(0.62, 1.0, k), 2.0))
		_sprite.position = Vector2(0, -roundf(up * HIGH))


func receive_hit(hit: DamageCalc.Hit, from: Vector2) -> float:
	if _sprite.position.y < -120.0:
		return 0.0 # (nobody reaches up there)
	return super(hit, from)
