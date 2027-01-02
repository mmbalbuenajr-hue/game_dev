extends SceneTree
## Puts Sword & Shield's later skills into the game, and the order, words and rests of all eight on the bar (docs/combat.md "Skills 5 to 10"): the clips' timing, his hands and blade in the skeleton, the
## attacks, what they give (boons), their twelve element forms and what the element does, and their places in the class. Run tools/make_skill_moves.py,
## tools/make_skeleton.py <clips> and tools/make_moves.py first, then an import. The clips have no pictures (CharacterRig draws him): their frames hold
## the guard's first picture. Data files that exist are kept (designer edits); `-- again` makes them all anew.
##   godot --headless --path . --script res://tools/skills_builder.gd [-- again]

const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const FRAMES := ["res://game/player/peasant_frames.tres", "res://data/player/paperdoll/helmless_frames.tres", "res://data/player/paperdoll/nobody_frames.tres",
	"res://data/player/paperdoll/knight_chest_frames.tres", "res://data/player/paperdoll/knight_legs_frames.tres", "res://data/player/paperdoll/knight_helm_frames.tres"]
const SKELETON := "res://data/player/peasant_skeleton"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
const TIMES := "res://data/player/skill_clips.json"
const ORDER: Array[StringName] = [&"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
## The status an element's blows bring
const BRINGS := {&"fire": "burning", &"frost": "chilled", &"lightning": "shocked", &"earth": "off_balance", &"holy": "", &"dark": "cursed", &"blood": "deep_wound",
	&"nature": "held", &"wind": "windswept", &"bone": "splintered", &"poison": "poisoned", &"water": "soaked"}
## The eight in the order of the bar, and how long each rests. (SPARE: made and kept for a later choice, but not on the bar.)
const ORDER_OF_SKILLS := ["HHH", "HHL", "HLL", "execution", "charge", "step", "bulwark", "rally"]
const SPARE: Array[String] = ["HLH", "guard", "pin"]
const RESTS := {"HHH": 5.0, "HHL": 7.0, "HLH": 5.0, "HLL": 6.0, "execution": 12.0, "charge": 8.0, "step": 8.0, "bulwark": 15.0, "guard": 10.0, "rally": 20.0, "pin": 5.0}
## And the mana each takes.
const MANA := {"HHH": 20.0, "HHL": 18.0, "HLH": 16.0, "HLL": 18.0, "execution": 35.0, "charge": 15.0, "step": 15.0, "bulwark": 25.0, "guard": 20.0, "rally": 30.0, "pin": 15.0}
## The words of the first four, which have builders of their own.
const WORDS := {
	"shield_slam": "Slam your shield down before you. It stops a foe that is about to strike, shakes its guard and stuns it for a moment.",
	"crushing_slash": "A hard slanting cut that opens armor. For five seconds the foe's armor is weaker, whoever strikes it.",
	"shield_sweep": "Sweep your shield round before you and throw everyone back.",
	"crescent_slash": "Turn into the blow and sweep your sword in a wide arc. It hits every foe in front of you and pushes them back a little.",
}
## The slam strikes the ground before him: how far its middle lies in front, and how far it reaches from there.
const SLAM := Vector2(13.0, 34.0)

const CLEAVE_PUSH := 105.0

## The six as they are with plain steel. (P = the sword, S = the shield supplies the harm.)
const PLAIN := {
	"charge": {"id": "shield_charge", "display_name": "Guardian's Advance", "source": 1, "callout": "Make way!", "animation": &"shield_charge", "speed_scale": 0.9,
		"description": "Rush forward behind your shield. Weaker foes are pushed aside, and blows from the front hurt you less. It does no harm.",
		"events": {1: [&"shield_charge"], 3: [&"windup_peak", &"dust"]}, "hit_frames": [], "ram_frames": Vector2i(4, 9), "guard_frames": Vector2i(3, 10), "front_guard": 0.3,
		"damage_scale": 0.0, "poise_damage": 0.0, "stagger_power": 2.2, "knockback": 280.0,
		"shape": 0, "reach": 22.0, "arc_degrees": 70.0, "move_distance": 46.0, "move_frames": Vector2i(4, 11), "buffer_from_frame": 9, "cancel_from_frame": 12, "hitstop": 0.03, "camera_shake": 1.6},
	"step": {"id": "phantom_step", "display_name": "Tactical Retreat", "source": 0, "callout": "", "animation": &"phantom_step", "speed_scale": 0.9,
		"description": "Leap back with your eyes on the foe. After you land you move faster for three seconds.",
		"events": {1: [&"phantom_step"], 3: [&"mark"], 6: [&"give"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "shape": 2, "reach": 0.0,
		"move_distance": 32.0, "move_angle": 180.0, "move_frames": Vector2i(3, 6), "buffer_from_frame": 4, "cancel_from_frame": 7},
	"pin": {"id": "pinning_thrust", "display_name": "Pinning Thrust", "source": 0, "callout": "Pinning Thrust!", "animation": &"pin_thrust", "speed_scale": 0.925,
		"description": "One quick, straight thrust. It hits only the first foe in line, goes deep, and makes it slow for a short time.",
		"events": {1: [&"pin_thrust"], 3: [&"windup_peak"]}, "hit_frames": [5], "damage_scale": 1.7, "damage_split": {&"pierce": 1.0}, "poise_damage": 9.0, "stagger_power": 0.9,
		"knockback": 20.0, "shape": 1, "reach": 50.0, "width": 6.0, "max_targets": 1, "move_distance": 8.0, "move_frames": Vector2i(4, 5), "buffer_from_frame": 6, "cancel_from_frame": 7,
		"hitstop": 0.07, "camera_shake": 1.4, "armor_sparks": true, "trail_frames": Vector2i(4, 5), "trail_seconds": 0.12},
	"bulwark": {"id": "iron_bulwark", "display_name": "Iron Bulwark", "source": 1, "callout": "Iron Bulwark!", "animation": &"iron_bulwark", "speed_scale": 0.95,
		"description": "Stand like a wall. For four seconds everything hurts you less, and light blows don't stop what you do.",
		"events": {1: [&"iron_bulwark"], 4: [&"give"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 5.0, "move_angle": 180.0, "move_frames": Vector2i(1, 2),
		"buffer_from_frame": 4, "cancel_from_frame": 7},
	"execution": {"id": "execution", "display_name": "Execution", "source": 0, "callout": "Execution!", "animation": &"execution", "speed_scale": 0.71,
		"description": "One step and one great blow from above. It hits much harder when the foe's guard is broken. Take your time: it is slow.",
		"events": {1: [&"execution"], 3: [&"windup_peak"]}, "hit_frames": [7], "damage_scale": 2.2, "broken_scale": 3.0, "damage_split": {&"slash": 1.0}, "poise_damage": 16.0, "stagger_power": 2.0,
		"knockback": 110.0, "shape": 0, "reach": 34.0, "arc_degrees": 42.0, "move_distance": 20.0, "move_frames": Vector2i(4, 6), "buffer_from_frame": 9, "cancel_from_frame": 11,
		"hitstop": 0.13, "camera_shake": 4.0, "armor_sparks": true},
	"guard": {"id": "vengeful_guard", "display_name": "Vengeful Guard", "source": 1, "callout": "", "animation": &"vengeful_guard", "speed_scale": 0.64,
		"description": "Guard for a moment. If a foe strikes you from the front, your next strike is stronger.",
		"events": {1: [&"vengeful_guard"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "guard_frames": Vector2i(2, 4), "front_guard": 0.75,
		"buffer_from_frame": 4, "cancel_from_frame": 6},
	"rally": {"id": "rallying_blade", "display_name": "Rallying Blade", "source": 0, "callout": "To arms!", "animation": &"rally_blade", "speed_scale": 0.875,
		"description": "Strike your shield and raise your sword. For six seconds you and the hunters near you strike harder.",
		"events": {1: [&"rally_blade"], 6: [&"give"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "gives_radius": 64.0, "move_distance": 4.0, "move_frames": Vector2i(1, 2),
		"buffer_from_frame": 6, "cancel_from_frame": 8},
}
## What he goes on with when a blow has met the Vengeful Guard: no blow of its own, he comes up ready and has the boon Vengeance. (The first version cut back by itself:
## data/attacks/vengeful_counter*.tres and CounterSlash are kept for another weapon.)
const READY := {"id": "vengeful_ready", "display_name": "Vengeful Guard", "source": 1, "callout": "Vengeance!", "animation": &"vengeful_ready", "speed_scale": 0.95, "input": &"skill",
	"events": {0: [&"vengeful_ready", &"give"]}, "hit_frames": [], "guard_frames": Vector2i(0, 1), "front_guard": 0.75, "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0,
	"buffer_from_frame": 0, "cancel_from_frame": 2, "finisher_sequence": "counter"}

## skill -> element -> [name, words, what the attack has besides, the echo of the element (its `field`) or {}]
const KINDS := {
	"charge": { # (no harm: what the element does to those he pushes, or for him)
		&"fire": ["Fire Advance", "The heat drives foes farther away, bigger ones too.", {"knockback": 300.0, "stagger_power": 2.6}, {}],
		&"frost": ["Frost Advance", "Foes you push are chilled and slow.", {}, {"mark": "chilled"}],
		&"lightning": ["Storm Advance", "Foes you push get a shock and can hardly move for a moment.", {}, {"mark": "shocked"}],
		&"earth": ["Stone Advance", "You are as heavy as a rock: you push bigger foes too, and they lose their balance.", {"stagger_power": 3.2}, {"mark": "off_balance"}],
		&"holy": ["Sun Advance", "The light blinds foes: blows from the front hurt you only half as much.", {"front_guard": 0.5}, {}],
		&"dark": ["Shadow Advance", "Your shadow runs after you. Foes you push are cursed: everything hurts them more.", {}, {"mark": "cursed"}],
		&"blood": ["Blood Advance", "Every foe you push gives you a little health.", {"gives_health": 3.0}, {}],
		&"nature": ["Ivy Advance", "Roots hold the foes you push for a moment.", {"knockback": 200.0}, {"mark": "held"}],
		&"wind": ["Gale Advance", "The wind carries you a little farther.", {"move_distance": 54.0}, {}],
		&"bone": ["Bone Advance", "Splinters stick in the armor of foes you push and make it weaker.", {}, {"mark": "splintered"}],
		&"poison": ["Venom Advance", "The bad air makes foes you push sick and slow.", {}, {"mark": "slowed"}],
		&"water": ["Tide Advance", "You ride a wave. Foes you push are left wet and slow.", {"knockback": 300.0}, {"mark": "soaked"}],
	},
	"step": { # (what it leaves where he stood, or what the boon has besides)
		&"fire": ["Ember Retreat", "The heat takes cold and venom off you.", {}, {"washes": true}],
		&"frost": ["Frost Retreat", "You leave frost behind. Foes close to you are chilled and slow.", {}, {"mark": "chilled"}],
		&"lightning": ["Storm Retreat", "You leave sparks behind. Foes close to you get a shock and can hardly move for a moment.", {}, {"mark": "shocked"}],
		&"earth": ["Stone Retreat", "The ground shakes where you stood. Foes close to you lose their balance.", {}, {"mark": "off_balance"}],
		&"holy": ["Sun Retreat", "The light heals you a little while you run.", {}, {"stats": {&"speed": 0.25, &"heal": 2.5}}],
		&"dark": ["Shadow Retreat", "You leave a shadow behind. Foes close to you are cursed: everything hurts them more.", {}, {"mark": "cursed"}],
		&"blood": ["Blood Retreat", "While you run, every foe you hit gives you a little health.", {}, {"stats": {&"speed": 0.25, &"heal_hit": 1.5}}],
		&"nature": ["Ivy Retreat", "Roots grow where you stood and hold foes close to you for a moment.", {}, {"mark": "held"}],
		&"wind": ["Gale Retreat", "The wind carries you: you leap a little farther.", {"move_distance": 39.0}, {}],
		&"bone": ["Bone Retreat", "You leave splinters behind. They make the armor of foes close to you weaker.", {}, {"mark": "splintered"}],
		&"poison": ["Venom Retreat", "You leave bad air behind. Foes close to you become slow.", {}, {"mark": "slowed"}],
		&"water": ["Tide Retreat", "You leave a splash behind. Foes close to you are wet and slow.", {}, {"mark": "soaked"}],
	},
	"pin": {
		&"fire": ["Burning Needle", "The blade is so hot that the foe burns from inside. A moment later the fire breaks out.", {}, {"zone_tick": 0.5, "damage_scale": 0.35}],
		&"frost": ["Ice Needle", "Ice spreads from the wound. The foe is slowed much more, and the ice breaks a moment later.", {}, {"zone_tick": 0.7, "damage_scale": 0.25, "poise_damage": 8.0}],
		&"lightning": ["Storm Needle", "The sword in the wound calls the lightning. It strikes that foe from above.", {}, {"zone_tick": 0.28, "damage_scale": 0.45, "poise_damage": 6.0}],
		&"earth": ["Stone Needle", "Rocks close round the foe's legs. It loses its balance and its guard breaks sooner.", {}, {"zone_tick": 0.25, "damage_scale": 0.1, "poise_damage": 16.0}],
		&"holy": ["Sun Needle", "A ray of sunlight falls on the foe you hit and gives you health.", {}, {"zone_tick": 0.3, "damage_scale": 0.15, "gives_health": 7.0}],
		&"dark": ["Shadow Needle", "The shadow pulls the foe to your sword and curses it: everything hurts it more.", {}, {"zone_tick": 0.2, "damage_scale": 0.15, "knockback": 130.0}],
		&"blood": ["Blood Needle", "A deep wound. The foe bleeds, and the thrust gives you some health.", {}, {"zone_tick": 0.4, "damage_scale": 0.15, "gives_health": 5.0}],
		&"nature": ["Thicket Needle", "Vines hold the foe where it stands for a moment. After that it is still slow.", {}, {"zone_tick": 0.6, "damage_scale": 0.15}],
		&"wind": ["Gale Needle", "The wind makes the sword longer. The thrust reaches farther than any other.", {"reach": 72.0, "move_distance": 11.0}, {"zone_tick": 0.2, "damage_scale": 0.15}],
		&"bone": ["Bone Needle", "The point goes through half of the armor, and a splinter stays in it and makes it weaker.", {"armor_penetration": 0.5}, {"zone_tick": 0.3, "damage_scale": 0.15}],
		&"poison": ["Venom Needle", "Venom goes straight into the wound. The foe is poisoned for a long time.", {}, {"zone_tick": 0.6, "damage_scale": 0.1, "brings": true}],
		&"water": ["Tide Needle", "A thin, hard jet of water. The foe is wet and slowed much more.", {}, {"zone_tick": 0.3, "damage_scale": 0.2}],
	},
	"execution": {
		&"fire": ["Burning Verdict", "The ground burns where the sword came down and hurts everyone who stays there.", {}, {"zone_tick": 0.4, "zone_duration": 1.2, "reach": 24.0}],
		&"frost": ["Frozen Verdict", "Ice breaks out round the blow and hits everyone near. Foes are slowed.", {}, {"zone_tick": 0.18, "zone_duration": 0.18, "reach": 30.0, "damage_scale": 0.3}],
		&"lightning": ["Storm Verdict", "The lightning follows the sword down and strikes the same place again.", {}, {"zone_tick": 0.2, "zone_duration": 0.2, "reach": 22.0, "damage_scale": 0.45}],
		&"earth": ["Stone Verdict", "The earth breaks open round the blow. Foes near it lose their balance.", {}, {"zone_tick": 0.12, "zone_duration": 0.12, "reach": 36.0, "damage_scale": 0.2, "poise_damage": 16.0, "knockback": 50.0}],
		&"holy": ["Verdict of the Sun", "Sunlight falls on the place. It hits foes once more and gives you health for each.", {}, {"zone_tick": 0.25, "zone_duration": 0.25, "reach": 28.0, "damage_scale": 0.15, "gives_health": 6.0}],
		&"dark": ["Verdict of the Void", "A dark hole opens under the blow and pulls foes in. They are cursed: everything hurts them more.", {}, {"zone_tick": 0.2, "zone_duration": 0.4, "reach": 40.0, "damage_scale": 0.1, "knockback": 0.0}],
		&"blood": ["Blood Verdict", "The wound is terrible. The foe bleeds, and you get some health back.", {"gives_health": 0.0}, {"zone_tick": 0.3, "zone_duration": 0.3, "reach": 24.0, "damage_scale": 0.2, "gives_health": 8.0}],
		&"nature": ["Verdict of the Woods", "Roots come up round the blow and hold everyone near it.", {}, {"zone_tick": 0.2, "zone_duration": 0.2, "reach": 32.0, "damage_scale": 0.15, "brings": true}],
		&"wind": ["Gale Verdict", "The air you pushed down comes back up and throws the others away from you.", {}, {"zone_tick": 0.12, "zone_duration": 0.12, "reach": 42.0, "damage_scale": 0.12, "knockback": 200.0}],
		&"bone": ["Bone Verdict", "Sharp bones come up round the blow. They go through armor and leave it weaker.", {"armor_penetration": 0.35}, {"zone_tick": 0.22, "zone_duration": 0.22, "reach": 28.0, "damage_scale": 0.35, "armor_penetration": 0.5}],
		&"poison": ["Venom Verdict", "A pool of venom stays where the sword came down. Foes in it are poisoned.", {}, {"zone_tick": 0.5, "zone_duration": 1.5, "reach": 25.0, "brings": true}],
		&"water": ["Tide Verdict", "The blow throws up a ring of water that pushes foes back and slows them.", {}, {"zone_tick": 0.15, "zone_duration": 0.15, "reach": 40.0, "damage_scale": 0.15, "knockback": 140.0, "brings": true}],
	},
	"guard": { # (what the blow he keeps for them brings besides)
		&"fire": ["Vengeful Flame", "That strike sets foes on fire.", {}, {"brings": "burning"}],
		&"frost": ["Vengeful Frost", "That strike chills foes and makes them slow.", {}, {"brings": "chilled"}],
		&"lightning": ["Vengeful Storm", "That strike gives foes a shock: they can hardly move for a moment.", {}, {"brings": "shocked"}],
		&"earth": ["Vengeful Stone", "That strike knocks foes off balance: their guard breaks sooner.", {}, {"brings": "off_balance"}],
		&"holy": ["Vengeful Sun", "That strike gives you back some health for each foe it hits.", {}, {"stats": {&"next_blow": 0.4, &"revenge_heal": 6.0}}],
		&"dark": ["Vengeful Shadow", "That strike curses foes: everything hurts them more.", {}, {"brings": "cursed"}],
		&"blood": ["Vengeful Blood", "That strike makes foes bleed and gives you a little health.", {}, {"stats": {&"next_blow": 0.4, &"revenge_heal": 3.0}, "brings": "deep_wound"}],
		&"nature": ["Vengeful Thorn", "Vines follow that strike and hold foes for a moment.", {}, {"brings": "held"}],
		&"wind": ["Vengeful Gale", "You move faster while you wait to strike. Foes you hit are shaken more by later blows.", {}, {"stats": {&"next_blow": 0.4, &"speed": 0.12}, "brings": "windswept"}],
		&"bone": ["Vengeful Bone", "That strike leaves splinters in armor and makes it weaker.", {}, {"brings": "splintered"}],
		&"poison": ["Vengeful Venom", "That strike leaves venom in every wound.", {}, {"brings": "poisoned"}],
		&"water": ["Vengeful Tide", "That strike leaves foes wet and slow.", {}, {"brings": "soaked"}],
	},
	# what they give instead of an echo: the boon's own (on top of the plain one's)
	"bulwark": {
		&"fire": ["Bulwark of Embers", "Whoever strikes you begins to burn.", {}, {"answer": "burning"}],
		&"frost": ["Bulwark of Ice", "Whoever strikes you is chilled and becomes slow.", {}, {"answer": "chilled"}],
		&"lightning": ["Bulwark of Storms", "Whoever strikes you gets a shock and is thrown back a little.", {}, {"answer": "shocked", "answer_push": 90.0}],
		&"earth": ["Bulwark of Stone", "You stand as firm as a rock: almost nothing can stop you while it lasts.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.5}, "answer": "off_balance"}],
		&"holy": ["Bulwark of the Sun", "The light heals you slowly while it lasts.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"heal": 3.0}}],
		&"dark": ["Bulwark of Shadow", "Whoever strikes you is cursed: everything hurts it more.", {}, {"answer": "cursed"}],
		&"blood": ["Bulwark of Blood", "Every blow you take gives you a little health back.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"heal_struck": 2.5}}],
		&"nature": ["Bulwark of Ivy", "Your mana comes back faster, and you heal a little.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"heal": 1.5, &"mana_regen": 6.0}}],
		&"wind": ["Bulwark of Gales", "You move faster, and whoever strikes you is blown back.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"speed": 0.15}, "answer_push": 170.0}],
		&"bone": ["Bulwark of Bone", "Splinters fly at whoever strikes you and make its armor weaker.", {}, {"answer": "splintered"}],
		&"poison": ["Bulwark of Venom", "Whoever strikes you is poisoned.", {}, {"answer": "poisoned"}],
		&"water": ["Bulwark of the Tide", "Cold and venom are washed off you, and whoever strikes you becomes wet and slow.", {}, {"answer": "soaked", "washes": true}],
	},
	"rally": {
		&"fire": ["Rally of Flame", "Your blows set foes on fire while it lasts.", {}, {"brings": "burning"}],
		&"frost": ["Rally of Frost", "Your blows chill foes and make them slow while it lasts.", {}, {"brings": "chilled"}],
		&"lightning": ["Rally of Storms", "Your blows shock foes while it lasts.", {}, {"brings": "shocked"}],
		&"earth": ["Rally of Stone", "Your blows shake foes much more: their guard breaks sooner.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.3}}],
		&"holy": ["Rally of the Sun", "It also heals you and your friends slowly.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"heal": 2.0}}],
		&"dark": ["Rally of Shadow", "Your blows curse foes: everything hurts them more.", {}, {"stats": {&"damage_dealt": 0.1, &"poise_dealt": 0.1}, "brings": "cursed"}],
		&"blood": ["Rally of Blood", "Every foe you hit gives you a little health.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"heal_hit": 1.0}}],
		&"nature": ["Rally of the Woods", "Your mana comes back faster.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"mana_regen": 6.0}}],
		&"wind": ["Rally of Gales", "You and your friends move faster.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"speed": 0.15}}],
		&"bone": ["Rally of Bone", "Your blows go through a part of the armor.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"armor_pierce": 0.25}}],
		&"poison": ["Rally of Venom", "Your blows poison foes while it lasts.", {}, {"brings": "poisoned"}],
		&"water": ["Rally of the Tide", "Cold and venom are washed off you and your friends. Your blows leave foes wet and slow.", {}, {"brings": "soaked", "washes": true}],
	},
}
const BOONS := {"bulwark": [&"bulwark", "Iron Bulwark", 4.0, {&"damage_taken": -0.3, &"stagger": 0.25}], "rally": [&"rallied", "Rallied", 6.0, {&"damage_dealt": 0.15, &"poise_dealt": 0.1}],
	"guard": [&"vengeance", "Vengeance", 4.0, {&"next_blow": 0.4}], "step": [&"swift", "Tactical Retreat", 3.0, {&"speed": 0.25}]}
## The echo's first shape by skill
const ECHO := {"pin": {"shape": 2, "reach": 12.0}, "execution": {"shape": 2, "reach": 26.0}}
## How far the Phantom Step's element reaches round the spot he leaves
const STEP_MARKS := 34.0

var again: bool = false


func _initialize() -> void:
	again = "again" in OS.get_cmdline_user_args()
	_clips()
	_skeleton()
	if _wants("res://data/status/pinned.tres"):
		var s := StatusEffectData.new()
		s.id = &"pinned"
		s.display_name = "Pinned"
		s.duration = 2.5
		s.stat = &"speed"
		s.strength = -0.35
		_save(s, "res://data/status/pinned.tres")
	var wc := load(CLASS) as WeaponClass
	_first_four(wc)
	for skill: String in RESTS:
		wc.skill_rests[skill] = RESTS[skill] if again else wc.skill_rests.get(skill, RESTS[skill])
		wc.skill_mana[skill] = MANA[skill] if again else wc.skill_mana.get(skill, MANA[skill])
	for skill: String in PLAIN:
		var path := "res://data/attacks/%s.tres" % PLAIN[skill]["id"]
		if _wants(path):
			_save(_plain(skill), path)
		wc.finishers[skill] = load(path)
		for element in ORDER:
			var at := "res://data/attacks/%s_%s.tres" % [PLAIN[skill]["id"], element]
			if _wants(at):
				_form(skill, element, path, at)
			wc.element_finishers["%s/%s" % [element, skill]] = load(at)
	wc.skills = PackedStringArray(ORDER_OF_SKILLS)
	wc.spare_skills = PackedStringArray(SPARE)
	wc.identity = "Balanced: good at everything, best at nothing but standing firm."
	wc.strengths = PackedStringArray(["The best guard of all", "Stops and stuns foes", "An answer to everything"])
	wc.weaknesses = PackedStringArray(["Short reach", "Others hit harder"])
	wc.aims = {&"damage": 3, &"speed": 3, &"defense": 5, &"mobility": 3, &"reach": 2, &"control": 4}
	_save(wc, CLASS)
	print("skills built")
	quit()


## Their words, and the slam's place on the ground, in all their elements. (Their blows and looks are their own builders'.)
func _first_four(wc: WeaponClass) -> void:
	for sequence: String in ["HHH", "HHL", "HLH", "HLL"]:
		var plain := wc.finisher_for(sequence)
		plain.description = WORDS[String(plain.id)]
		var all: Array[AttackData] = [plain]
		for element in ORDER:
			if wc.element_finishers.has("%s/%s" % [element, sequence]):
				all.append(wc.element_finishers["%s/%s" % [element, sequence]])
		if sequence == "HHH":
			all.append(load("res://data/attacks/storm_slam.tres") as AttackData)
		for a in all:
			if sequence == "HLL": # the Crescent Cleave: what it cuts is pushed off a little
				a.display_name = a.display_name.replace("Crescent Slash", "Crescent Cleave")
				a.callout = a.callout.replace("Crescent Slash", "Crescent Cleave")
				a.knockback = maxf(a.knockback, CLEAVE_PUSH)
			if sequence == "HHH":
				a.ahead = SLAM.x
				a.reach = SLAM.y
			_save(a, a.resource_path)


func _wants(path: String) -> bool:
	return again or not ResourceLoader.exists(path)


func _put(a: Resource, what: Dictionary) -> void:
	for key: String in what:
		var v: Variant = what[key]
		if key == "hit_frames":
			v = PackedInt32Array(v)
		elif key == "sweep":
			v = PackedFloat32Array(v)
		elif v is Dictionary:
			v = (v as Dictionary).duplicate(true)
		a.set(key, v)


func _plain(skill: String) -> AttackData:
	var a := AttackData.new()
	a.input = &"skill"
	a.finisher_sequence = skill
	_put(a, PLAIN[skill])
	if skill == "pin":
		a.status_effects = [load("res://data/status/pinned.tres") as StatusEffectData]
		a.status_amounts = PackedFloat32Array([1.0])
	if skill == "guard":
		a.counter = _ready(&"", {})
	elif BOONS.has(skill):
		a.gives = _boon(skill, &"", {})
	return a


func _ready(element: StringName, more: Dictionary) -> AttackData:
	var path := "res://data/attacks/vengeful_ready%s.tres" % ("_" + element if element != &"" else "")
	if _wants(path):
		var c := AttackData.new()
		_put(c, READY)
		c.look = element
		if element != &"":
			c.id = StringName("vengeful_ready_" + element)
			c.display_name = KINDS["guard"][element][0]
		c.gives = _boon("guard", element, more)
		_save(c, path)
	return load(path)


func _boon(skill: String, element: StringName, more: Dictionary) -> StatusEffectData:
	var of: Array = BOONS[skill]
	var path := "res://data/status/%s%s.tres" % [of[0], "_" + element if element != &"" else ""]
	if _wants(path):
		var s := StatusEffectData.new()
		s.id = of[0]
		s.display_name = KINDS[skill][element][0] if element != &"" else of[1]
		s.duration = of[2]
		s.stats = (of[3] as Dictionary).duplicate()
		s.look = element
		for key: String in more:
			match key:
				"answer": s.answers = load("res://data/status/%s.tres" % more[key])
				"brings": s.brings = load("res://data/status/%s.tres" % more[key])
				"stats": s.stats = (more[key] as Dictionary).duplicate()
				_: s.set(key, more[key])
		_save(s, path)
	return load(path)


## The same movement and the same use; the element adds its own.
func _form(skill: String, element: StringName, plain: String, path: String) -> void:
	var of: Array = KINDS[skill][element]
	var a := (load(plain) as AttackData).duplicate() as AttackData
	a.id = StringName("%s_%s" % [PLAIN[skill]["id"], element])
	a.display_name = of[0]
	a.description = _words(skill, of[1])
	a.look = element
	if a.callout != "" and skill != "rally":
		a.callout = of[0] + "!"
	if skill in ["charge", "step"]:
		_put(a, of[2])
		var gives: Dictionary = (of[3] as Dictionary).duplicate()
		if gives.has("mark"):
			a.status_effects = [load("res://data/status/%s.tres" % gives["mark"]) as StatusEffectData]
			a.status_amounts = PackedFloat32Array([1.0])
			a.reach = STEP_MARKS if skill == "step" else a.reach
		gives.erase("mark")
		if skill == "step":
			a.gives = _boon(skill, element, gives)
		_save(a, path)
		return
	if skill == "guard":
		a.counter = _ready(element, of[3])
		_save(a, path)
		return
	if BOONS.has(skill):
		a.gives = _boon(skill, element, of[3])
		_save(a, path)
		return
	_put(a, of[2])
	var status: String = BRINGS[element]
	if status != "":
		var list: Array[StatusEffectData] = a.status_effects.duplicate()
		list.append(load("res://data/status/%s.tres" % status) as StatusEffectData)
		a.status_effects = list
		var ones := PackedFloat32Array()
		ones.resize(list.size())
		ones.fill(1.0)
		a.status_amounts = ones
	var echo := AttackData.new()
	echo.id = StringName("%s_echo_%s" % [PLAIN[skill]["id"], element])
	echo.display_name = of[0]
	echo.delivery = AttackData.Delivery.ZONE
	echo.damage_scale = 0.0 # (what the sword and the gear carry of the element, and what the table adds)
	echo.damage_split = {element: 1.0}
	echo.poise_damage = 4.0
	echo.stagger_power = 0.7
	echo.knockback = 0.0
	echo.hitstop = 0.03
	echo.zone_duration = 0.0
	_put(echo, ECHO[skill])
	var more: Dictionary = (of[3] as Dictionary).duplicate()
	if more.erase("brings"):
		echo.status_effects = [load("res://data/status/%s.tres" % status) as StatusEffectData]
		echo.status_amounts = PackedFloat32Array([1.0])
	_put(echo, more)
	var echo_path := "res://data/attacks/%s.tres" % echo.id
	if _wants(echo_path):
		_save(echo, echo_path)
	a.field = load(echo_path)
	_save(a, path)


const FIRST := {"charge": "Rush forward behind your shield and push weaker foes aside. ", "pin": "One quick thrust at the first foe in line. ",
	"step": "Leap back, still facing your foe, then move faster for 3 seconds. ", "bulwark": "For 4 seconds everything hurts you less. ",
	"execution": "One great blow from above, much stronger against a foe whose guard is broken. ",
	"guard": "Guard for a moment. If a foe strikes you from the front, your next strike is 40% stronger. ", "rally": "For 6 seconds you and hunters near you strike harder. "}

func _words(skill: String, more: String) -> String:
	return FIRST[skill] + more


func _clips() -> void:
	var times: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
	for path: String in FRAMES:
		var frames := load(path) as SpriteFrames
		for clip: String in times["clips"]:
			for row: String in ROWS:
				var anim := "%s_%s" % [clip, row]
				if frames.has_animation(anim):
					frames.remove_animation(anim)
				frames.add_animation(anim)
				frames.set_animation_speed(anim, times["fps"])
				frames.set_animation_loop(anim, false)
				for t: float in times["clips"][clip]:
					frames.add_frame(anim, frames.get_frame_texture("combat_idle_" + row, 0), t)
		_save(frames, path)


func _skeleton() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SKELETON + ".json"))
	var times: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
	var skel := load(SKELETON + ".tres") as SkeletonFrames
	for clip: String in times["clips"]:
		for facing: String in ROWS:
			var seq: Array[PackedVector2Array] = []
			for f: Array in data["anims"][clip][facing]:
				var pts := PackedVector2Array()
				for p: Array in f:
					pts.append(Vector2(p[0], p[1]))
				seq.append(pts)
			skel.frames["%s_%s" % [clip, facing]] = seq
			var poses := PackedVector3Array()
			for h: Array in data["held"][clip][facing]:
				poses.append(Vector3(h[0], h[1], h[2]))
			skel.held["%s_%s" % [clip, facing]] = poses
	_save(skel, SKELETON + ".tres")


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
