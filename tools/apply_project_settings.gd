extends SceneTree
## Applies the team's baseline project settings and saves project.godot.
## Run: godot --headless --path . --script res://tools/apply_project_settings.gd


func _init() -> void:
	# --- Display: 640x360 base, scaled up in whole steps (2x = 720p, 3x = 1080p) ---
	# "canvas_items" draws 2D at screen resolution: art stays crisp (Nearest) but motion,
	# sway and the camera move in screen pixels, so they look smooth. ("viewport" = chunky steps.)
	_put("display/window/size/viewport_width", 640)
	_put("display/window/size/viewport_height", 360)
	_put("display/window/size/window_width_override", 1280)
	_put("display/window/size/window_height_override", 720)
	_put("display/window/stretch/mode", "canvas_items")
	_put("display/window/stretch/scale_mode", "integer")

	# --- Rendering: Compatibility renderer, crisp pixels ---
	_put("rendering/renderer/rendering_method", "gl_compatibility")
	_put("rendering/renderer/rendering_method.mobile", "gl_compatibility")
	_put("rendering/textures/canvas_textures/default_texture_filter", 0) # Nearest
	_put("rendering/2d/snap/snap_2d_transforms_to_pixel", true)
	_put("rendering/2d/snap/snap_2d_vertices_to_pixel", true)
	# Physics runs at 60 Hz but screens refresh faster (120/144 Hz): without interpolation the player
	# moves on every other frame while the smoothed camera glides every frame, so he shakes back and
	# forth a pixel each frame, which reads as blur at sprint speed. Interpolation draws physics-moved
	# nodes at in-between positions every frame.
	_put("physics/common/physics_interpolation", true)

	# --- Physics layers (2D) ---
	var layers := ["world", "player", "enemies", "player_hitbox", "enemy_hitbox", "pickups", "interactables"]
	for i in layers.size():
		_put("layer_names/2d_physics/layer_%d" % (i + 1), layers[i])

	# --- GDScript: nudge toward static typing ---
	_put("debug/gdscript/warnings/untyped_declaration", 1) # warn

	# --- Input map ---
	_action("move_up", [KEY_W, KEY_UP])
	_action("move_down", [KEY_S, KEY_DOWN])
	_action("move_left", [KEY_A, KEY_LEFT])
	_action("move_right", [KEY_D, KEY_RIGHT])
	_action("attack", [KEY_J], [MOUSE_BUTTON_LEFT]) # tools; combat stance: light attack (shield)
	_action("attack_heavy", [KEY_K], [MOUSE_BUTTON_RIGHT]) # combat stance: heavy attack (sword)
	if ProjectSettings.has_setting("input/dodge"):
		ProjectSettings.clear("input/dodge") # renamed to "dash"
	_action("dash", [KEY_SPACE]) # quick burst in the moving (or facing) direction
	_action("sprint", [KEY_SHIFT]) # normal stance: hold to run, drains stamina
	_action("block", [KEY_SHIFT]) # combat stance: hold to raise the shield
	_action("interact", [KEY_F]) # pick up, harvest, open the workbench (E is the stamina potion)
	_action("potion_health", [KEY_Q]) # drink a health potion
	_action("potion_stamina", [KEY_E]) # drink a stamina potion
	_action("stance", [KEY_R]) # combat stance (weapons drawn) / normal stance
	_action("whistle", [KEY_H]) # calls the horse
	_action("whistle_griffin", [KEY_G]) # calls the griffin
	_action("chat", [KEY_ENTER, KEY_KP_ENTER]) # say something to the others
	_action("full_screen", [KEY_F11])
	_action("emotes", [KEY_B]) # the row of emotes
	var alt := InputEventMouseButton.new() # a click on the wheel: a ping for the others
	alt.button_index = MOUSE_BUTTON_MIDDLE
	alt.device = -1
	ProjectSettings.set_setting("input/ping", {"deadzone": 0.2, "events": [alt]})
	_action("inventory", [KEY_TAB, KEY_I])
	_action("pause", [KEY_ESCAPE])
	_action("map", [KEY_M]) # full world map
	_action("time_fast", [KEY_T]) # debug: hold to fast-forward the clock
	var number_keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
	for i in number_keys.size():
		_action("hotbar_%d" % (i + 1), [number_keys[i]])
	_action("hotbar_next", [], [MOUSE_BUTTON_WHEEL_DOWN])
	_action("hotbar_prev", [], [MOUSE_BUTTON_WHEEL_UP])
	_action("zoom_in", [KEY_EQUAL], [MOUSE_BUTTON_WHEEL_UP]) # over the hotbar the wheel picks a slot instead
	_action("zoom_out", [KEY_MINUS], [MOUSE_BUTTON_WHEEL_DOWN])
	_action("debug_skeleton", [KEY_F3]) # debug: draw the character's skeleton
	_action("debug_fishing", [KEY_F6]) # debug: the fishing debug panel
	_action("debug_season", [KEY_F7]) # debug: on to the next season
	_action("debug_folk", [KEY_F8]) # debug: the relationship panel
	_action("debug_factions", [KEY_F2]) # debug: the peoples of the forest
	_action("armoury", [KEY_F4]) # every armor in the game, to try on (Armoury)
	_action("debug_rig", [KEY_F10]) # debug: the fitting bench (RigBench)
	_action("debug_conquest", [KEY_F9]) # debug: the test board of Crown & Conquest

	# Retired: the Wide Slash / Piercing Thrust skills (replaced by combat stance combos).
	for retired in ["skill_1", "skill_2"]:
		if ProjectSettings.has_setting("input/" + retired):
			ProjectSettings.set_setting("input/" + retired, null)

	# --- What every plant's shader knows (Breeze) ---
	_put("shader_globals/wind_blow", {"type": "float", "value": 0.12})
	for i in 8:
		_put("shader_globals/stir_%d" % i, {"type": "vec4", "value": Vector4.ZERO})

	# --- Autoloads ---
	_put("autoload/GameClock", "*res://game/autoload/game_clock.gd")
	_put("autoload/CoopSession", "*res://game/net/coop.gd")

	var err := ProjectSettings.save()
	print("Project settings saved: ", error_string(err))
	quit(err)


func _put(key: String, value: Variant) -> void:
	ProjectSettings.set_setting(key, value)


func _action(action_name: String, keys: Array, mouse_buttons: Array = []) -> void:
	var events: Array = []
	for k: int in keys:
		var ev := InputEventKey.new()
		ev.device = -1 # any device, same as the editor
		ev.physical_keycode = k
		events.append(ev)
	for b: int in mouse_buttons:
		var mb := InputEventMouseButton.new()
		mb.device = -1
		mb.button_index = b
		events.append(mb)
	ProjectSettings.set_setting("input/" + action_name, {"deadzone": 0.2, "events": events})
