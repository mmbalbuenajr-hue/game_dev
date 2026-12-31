class_name FrameRate
extends RefCounted
## How many pictures a second the game draws: 30, 60 or 120 (the menu's Display page; kept in GameSettings). Fewer cost less: the PC stays cool and an old
## one keeps up. How fast the game goes is the same at each. A screen shows no more than it can: 120 on a 60 Hz screen is 60.

const CHOICES: Array[int] = [30, 60, 120]
const USUAL := 60


static func now() -> int:
	return GameSettings.frame_rate()


static func set_to(rate: int) -> void:
	GameSettings.set_frame_rate(rate if rate in CHOICES else USUAL)
	apply()


static func apply() -> void:
	var rate := now()
	if OS.has_feature("web"): # the page leaves out pictures evenly, in step with the screen (window.gameFps, index.html)
		var page := JavaScriptBridge.get_interface("window")
		if page:
			page.gameFps = rate
			if page.gameFpsKept: # (an older page can't: the engine does it, less evenly)
				return
	Engine.max_fps = limit(rate, DisplayServer.screen_get_refresh_rate())


## What the engine is told: 0 (nothing) where the screen itself is no quicker than that, else both would wait for each other and it would stutter.
static func limit(rate: int, screen: float) -> int:
	return 0 if screen > 0.0 and screen <= rate * 1.03 else rate
