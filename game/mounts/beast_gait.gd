class_name BeastGait
extends RefCounted
## How a beast holds itself now: where its four feet are, how rump and shoulders rise and fall, neck, head and tail. All in px of the world on three axes
## (to its right, forward, up), worked out anew every frame from one phase, so every pace flows into the next. What differs from kind to kind is in KINDS.

const LEGS: Array[String] = ["fn", "ff", "hn", "hf"]
const WALK := {"hn": 0.0, "fn": 0.25, "hf": 0.5, "ff": 0.75}
const TROT := {"fn": 0.0, "hf": 0.02, "ff": 0.5, "hn": 0.52}
const RUN := {"hf": 0.0, "hn": 0.1, "ff": 0.42, "fn": 0.53}
## step, lift: of its legs' length. bounce: px its back goes up and down at a trot; heave: px at a gallop; nod: rad; wave: px its body swings from side to side
## (a lizard's); wag: how much its tail swings; pace: how quick its steps are.
const KINDS := {
	&"stag": {"step": 0.66, "lift": 0.24, "bounce": 0.9, "heave": 2.6, "nod": 0.10, "wag": 1.0, "pace": 1.0},
	&"pig": {"step": 0.95, "lift": 0.42, "bounce": 1.1, "heave": 2.0, "nod": 0.10, "wag": 1.6, "pace": 1.75},
	&"lizard": {"step": 0.85, "lift": 0.26, "bounce": 0.4, "heave": 0.8, "nod": 0.05, "wave": 2.4, "wag": 7.0, "pace": 1.15, "sprawls": true},
	&"wolf": {"step": 0.70, "lift": 0.22, "bounce": 0.8, "heave": 3.0, "nod": 0.09, "wag": 2.4, "pace": 1.0},
	&"ram": {"step": 0.66, "lift": 0.26, "bounce": 1.0, "heave": 2.4, "nod": 0.09, "wag": 1.0, "pace": 1.12},
	&"boar": {"step": 0.72, "lift": 0.26, "bounce": 0.9, "heave": 2.6, "nod": 0.12, "wag": 2.2, "pace": 1.12},
	&"goat": {"step": 0.64, "lift": 0.28, "bounce": 1.0, "heave": 2.8, "nod": 0.10, "wag": 1.0, "pace": 1.05},
	&"bear": {"step": 0.72, "lift": 0.24, "bounce": 0.8, "heave": 2.8, "nod": 0.10, "wag": 0.0, "pace": 0.92, "rolls": 1.1},
	&"hedgehog": {"step": 0.95, "lift": 0.36, "bounce": 0.8, "heave": 1.6, "nod": 0.08, "wag": 0.0, "pace": 1.6, "rolls": 0.7},
	&"griffin": {"step": 0.60, "lift": 0.22, "bounce": 0.8, "heave": 2.2, "nod": 0.08, "wag": 2.2, "pace": 0.85},
	&"frog": {"step": 0.0, "lift": 0.0, "bounce": 0.0, "heave": 0.0, "nod": 0.0, "wag": 0.0, "pace": 0.8},
}

var kind: Dictionary
var leg: float = 12.0 ## px from its hips to the ground
var feet: Dictionary = {} ## leg -> Vector3 off where it was painted, x to its right
var bend: Dictionary = {} ## leg -> rad its foot hangs back
var rump := Vector3.ZERO
var chest := Vector3.ZERO
var neck: float = 0.0 ## rad, up
var turn: float = 0.0 ## px its head is to the right
var head: float = 0.0 ## rad, nose down
var tail := Vector3.ZERO ## px its tip is off where it hangs
var up: float = 0.0 ## px the whole beast is off the ground


func _init(id: StringName, leg_long: float) -> void:
	kind = KINDS[id]
	leg = leg_long
	for l in LEGS:
		feet[l] = Vector3.ZERO
		bend[l] = 0.0


## `time`: s since it was born; `phase`: steps taken; `speed`, `trot`, `run` px/s: how fast it is, and its two paces; `act`: what it is doing besides, `k` 0..1 through it.
func hold(time: float, phase: float, speed: float, trot: float, run: float, act: StringName, k: float) -> void:
	var go := smoothstep(4.0, 26.0, speed)
	var trots := smoothstep(40.0, 74.0, speed)
	var runs := smoothstep(lerpf(trot, run, 0.3), lerpf(trot, run, 0.75), speed)
	if kind.has("sprawls"):
		runs *= 0.35
	var step: float = leg * kind["step"]
	var lift: float = leg * kind["lift"]
	up = 0.0
	for l in LEGS:
		var a := _foot(fposmod(phase + WALK[l], 1.0), 0.64, step * 0.72, lift * 0.7)
		var b := _foot(fposmod(phase + TROT[l], 1.0), 0.5, step, lift)
		var c := _foot(fposmod(phase + RUN[l], 1.0), 0.3, step * 1.75, lift * 1.7)
		if l[0] == "h": # the hind feet reach far under it, the front ones far ahead
			c.x += step * 0.18
		else:
			c.x += step * 0.12
		var f := a.lerp(b, trots).lerp(c, runs) * go
		feet[l] = Vector3(0.0, f.x, f.y)
		bend[l] = f.z
	var wave := TAU * phase
	var bob: float = kind["bounce"] * go * trots * (1.0 - runs)
	var breath := sin(time * 1.9) * 0.35 * (1.0 - go)
	rump = Vector3(0, 0, absf(sin(wave)) * bob - bob * 0.5 + breath * 0.4)
	chest = Vector3(0, 0, absf(sin(wave + 0.35)) * bob - bob * 0.5 + breath)
	neck = sin(time * 0.9) * 0.02 * (1.0 - go) + sin(wave * 2.0) * float(kind["nod"]) * 0.45 * go * (1.0 - runs)
	head = -neck * 0.8 + sin(time * 0.53) * 0.03 * (1.0 - go)
	turn = (0.0 if go > 0.1 else signf(sin(time * 0.31)) * smoothstep(0.80, 0.97, absf(sin(time * 0.31))) * 1.6)
	# a gallop: rump and shoulders rock against each other, the back bends and stretches
	var h: float = kind["heave"] * runs * go
	rump.z += sin(wave - 0.6) * h * 0.8
	chest.z += sin(wave - 0.6 + PI * 0.8) * h
	rump.y += sin(wave + 1.4) * h * 0.55
	chest.y -= sin(wave + 1.4) * h * 0.35
	neck += sin(wave + 1.2) * float(kind["nod"]) * 1.3 * runs * go - 0.10 * runs
	head += 0.10 * runs - sin(wave + 1.0) * float(kind["nod"]) * 0.7 * runs * go
	var sway: float = float(kind.get("wave", 0.0)) * go
	rump.x += sin(wave) * sway + sin(wave) * float(kind.get("rolls", 0.0)) * go * (1.0 - runs)
	chest.x -= sin(wave) * sway - sin(wave + 0.5) * float(kind.get("rolls", 0.0)) * go * (1.0 - runs)
	turn += -sin(wave) * sway * 0.4
	var wag: float = kind["wag"]
	tail = Vector3((sin(time * 1.4) + 0.4 * sin(time * 3.7)) * wag * 0.45 * (1.0 - go) + sin(wave - 0.9) * wag * 0.6 * go, -runs * wag * 0.9 * go, runs * go * (2.0 + wag * 0.7) + sin(wave * 2.0 - 0.8) * wag * 0.22 * go)
	_act(act, k, time)


## One foot: phase, how long it stands (share), how far it reaches, how high it goes -> forward, up, how far it hangs back.
func _foot(p: float, stands: float, reach: float, high: float) -> Vector3:
	if p < stands:
		return Vector3(reach * (0.5 - p / stands), 0.0, 0.0)
	var s := (p - stands) / (1.0 - stands)
	return Vector3(reach * (smoothstep(0.0, 1.0, s) - 0.5), sin(s * PI) * high, sin(minf(s * 1.25, 1.0) * PI) * 0.95)


func _act(act: StringName, k: float, time: float) -> void:
	match act:
		&"sniff": # nose to the ground, snuffling
			var d := smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.86, 1.0, k))
			neck -= 0.42 * d
			head += 0.42 * d + sin(time * 26.0) * 0.05 * d
			chest.z -= 1.6 * d
			turn += sin(time * 3.4) * 2.2 * d
			tail.x += sin(time * 19.0) * 1.4 * d
		&"sense": # head high, still
			var d := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k))
			neck += 0.18 * d
			head -= 0.34 * d
			chest.z += 0.8 * d
			turn += sin(k * TAU) * 2.0 * d
		&"roar": # draws breath, rises, throws it out
			var draw := smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.25, 0.4, k))
			var out := smoothstep(0.28, 0.42, k) * (1.0 - smoothstep(0.8, 1.0, k))
			neck += 0.30 * draw + 0.12 * out
			head += -0.35 * draw - 0.30 * out + sin(time * 55.0) * 0.035 * out
			chest.z += 1.8 * draw - 0.8 * out
			chest.y += 1.6 * out
			rump.z -= 0.8 * out
			turn += sin(time * 60.0) * 0.5 * out
		&"headbutt", &"rampage", &"dash": # low and long
			var d := smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.92, 1.0, k))
			neck -= (0.46 if act == &"headbutt" else (0.12 if act == &"dash" else 0.22)) * d
			head += (0.62 if act == &"headbutt" else (0.02 if act == &"dash" else 0.34)) * d
			chest.z -= 1.2 * d
			chest.y += 1.0 * d
		&"jump": # `up` comes from Beast; legs drawn in, then reaching for the ground
			var tuck := sin(clampf(k * 1.15, 0.0, 1.0) * PI)
			for l in LEGS:
				var fore := l[0] == "f"
				feet[l] = Vector3(0, (leg * 0.55 if fore else -leg * 0.62) * tuck, leg * (0.44 if fore else 0.34) * tuck)
				bend[l] = 1.0 * tuck
			chest.z += lerpf(3.4, -3.0, k) * tuck
			rump.z -= lerpf(2.4, -2.6, k) * tuck
			neck += lerpf(0.10, -0.16, k) * tuck
