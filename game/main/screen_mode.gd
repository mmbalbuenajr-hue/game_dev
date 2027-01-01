class_name ScreenMode
extends RefCounted
## How the game stands on the screen: in a window, as a borderless one over the whole screen, or full screen; how large the window is, and whether pictures
## wait for the screen (V-Sync). The menu's Display page; kept in GameSettings. In the browser only window and full screen are there, and only where the page
## may: some pages that show the game inside them don't allow it (`can_fill`), then F11 does it for the whole browser. F11 switches at any time.

enum Mode { WINDOW, BORDERLESS, FULL }

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]


static func is_web() -> bool:
	return OS.has_feature("web")


static func names() -> Array:
	return ["Window", "Full screen"] if is_web() else ["Window", "Borderless", "Full screen"]


## Which of `names` it is now (looked up, not remembered: Esc leaves the browser's full screen by itself).
static func now() -> int:
	match DisplayServer.window_get_mode():
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			return names().size() - 1
		DisplayServer.WINDOW_MODE_FULLSCREEN:
			return 1
	return 0


static func can_fill() -> bool:
	return not is_web() or str(JavaScriptBridge.eval("String(!!(document.fullscreenEnabled||document.webkitFullscreenEnabled))")) == "true"


static func set_to(n: int) -> void:
	n = clampi(n, 0, names().size() - 1)
	if n == now() or (n > 0 and not can_fill()):
		return
	_go(n)
	if not is_web():
		GameSettings._keep("screen_mode", n)


static func _go(n: int) -> void:
	if is_web() and n > 0: # Esc opens the menu there too, where the browser lets it (Chrome, Edge: Esc held down leaves full screen)
		JavaScriptBridge.eval("try{navigator.keyboard&&navigator.keyboard.lock&&navigator.keyboard.lock(['Escape']).catch(function(){});}catch(x){}")
	if n == 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if not is_web():
			_fit_window(size())
	elif is_web() or n == 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


## F11: full screen, and back to the window.
static func toggle() -> void:
	set_to(0 if now() > 0 else names().size() - 1)


# ---------------------------------------------------------------- the window's size (not in the browser)

## Those that fit on this screen.
static func sizes() -> Array[Vector2i]:
	var room := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	var out := SIZES.filter(func(s: Vector2i) -> bool: return room == Vector2i.ZERO or (s.x <= room.x and s.y <= room.y)) as Array[Vector2i]
	return out if not out.is_empty() else ([SIZES[0]] as Array[Vector2i])


static func size() -> Vector2i:
	var all := sizes()
	return all[clampi(int(GameSettings.display("window_size", 0)), 0, all.size() - 1)]


static func size_index() -> int:
	return sizes().find(size())


static func set_size(n: int) -> void:
	GameSettings._keep("window_size", clampi(n, 0, sizes().size() - 1))
	if now() == 0:
		_fit_window(size())


static func _fit_window(s: Vector2i) -> void:
	var room := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	DisplayServer.window_set_size(s)
	DisplayServer.window_set_position(room.position + (room.size - s) / 2)


# ---------------------------------------------------------------- V-Sync

static func waits() -> bool:
	return int(GameSettings.display("vsync", 1)) == 1


static func set_waits(on: bool) -> void:
	GameSettings._keep("vsync", int(on))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)
	FrameRate.apply()


## At the start of the game (the browser goes full screen only when somebody clicks).
static func apply() -> void:
	if is_web() or DisplayServer.get_name() == "headless" or Engine.get_main_loop().get_script() != null:
		return
	if not waits():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var n := int(GameSettings.display("screen_mode", 0))
	if n > 0 or int(GameSettings.display("window_size", -1)) >= 0:
		_go(n)
