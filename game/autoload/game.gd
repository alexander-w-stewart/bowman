extends Node
## Global game state: scene changes, duel settings and saved best scores.

const MAIN_MENU := "res://game/ui/main_menu.tscn"
const HUNT := "res://game/modes/hunt.tscn"
const DUEL := "res://game/modes/duel.tscn"
const DUEL_SETUP := "res://game/ui/duel_setup.tscn"
const SETTINGS := "res://game/ui/settings_menu.tscn"
const SAVE_PATH := "user://bowman.cfg"

## Duel settings, chosen on the setup screen.
var duel := {
	"p1_ai": false,
	"p2_ai": true,
	"ai_level": 1,  # 0 easy, 1 normal, 2 hard
	"wind": true,
	"level": 0,  # index into DUEL_LEVELS
	# Device that joined each side in the lobby: -1 keyboard & mouse,
	# 0+ joypad device id, -2 nobody (computer). Not saved.
	"p1_device": -1,
	"p2_device": -2,
}
## Duel levels, in the order the lobby offers them.
const DUEL_LEVELS := ["Hills", "Cabins", "Warehouse", "Building Site", "Pirate Ships",
	"Treehouse Wars", "Gold Mine", "Castle Siege", "Haunted Library", "Market Day",
	"Frozen Fort", "Big Top", "Wild West", "Moon"]
## The last level (Moon) is secret until found in the lobby.
const UNSAVED_DUEL_KEYS := ["p1_device", "p2_device"]
## General settings, changed on the Settings screen and saved.
var settings := {
	"sprint_toggle": false,  # false = hold to sprint, true = press to toggle
	"crouch_cone": 90.0,  # degrees around straight down where the left stick crouches
	"fullscreen": false,
	"moon": false,  # the secret Moon level has been found
}
var hunt_best := 0
## Hunt players, from the lobby: the device that joined each card
## (-1 keyboard & mouse, 0+ joypad id, -2 nobody). Not saved.
var hunt := {"p1_device": -1, "p2_device": -2}
## Which mode the join lobby (duel_setup.tscn) is setting up: &"duel" or &"hunt".
var lobby_mode := &"duel"
## Party mode (the Konami code in the lobby): party hats and confetti arrows.
## For this session only.
var party := false
var duel_wins := [0, 0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_action(&"pause", [_key(KEY_ESCAPE), _key(KEY_P), _joy(JOY_BUTTON_START)])
	_add_controller_ui()
	_load()
	_apply_fullscreen()
	get_tree().node_added.connect(_on_node_added)
	# Command-line shortcuts for testing, after "--":  --duel-ai  --hunt
	var args := OS.get_cmdline_user_args()
	if "--cabins" in args:
		duel.level = 1
	if "--warehouse" in args:
		duel.level = 2
	if "--site" in args:
		duel.level = 3
	# --level=N picks any level by its index in DUEL_LEVELS.
	for arg in args:
		if arg.begins_with("--level="):
			duel.level = clampi(int(arg.trim_prefix("--level=")), 0, DUEL_LEVELS.size() - 1)
	if "--duel-ai" in args:
		duel.p1_ai = true
		duel.p2_ai = true
		goto.call_deferred(DUEL)
	elif "--hunt" in args:
		goto.call_deferred(HUNT)
	elif "--cabins" in args or "--warehouse" in args or "--site" in args \
			or Array(args).any(func(a: String) -> bool: return a.begins_with("--level=")):
		goto.call_deferred(DUEL)
	elif "--duel" in args:
		goto.call_deferred(DUEL)


## Opens the join lobby for a mode (&"duel" or &"hunt").
func open_lobby(mode: StringName) -> void:
	lobby_mode = mode
	goto(DUEL_SETUP)


## How many levels the lobby offers (the Moon only once found).
func duel_level_count() -> int:
	return DUEL_LEVELS.size() if settings.moon else DUEL_LEVELS.size() - 1


## Picks a random duel level, never the current one, and starts it with the
## same players and options.
func goto_random_duel() -> void:
	var choices := range(duel_level_count()).filter(func(i: int) -> bool: return i != duel.level)
	duel.level = choices.pick_random()
	goto(DUEL)


func goto(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)


func submit_hunt_score(score: int) -> bool:
	if score > hunt_best:
		hunt_best = score
		_save()
		return true
	return false


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		hunt_best = cfg.get_value("hunt", "best", 0)
		for k in duel.keys():
			if k not in UNSAVED_DUEL_KEYS:
				duel[k] = cfg.get_value("duel", k, duel[k])
		for k in settings.keys():
			settings[k] = cfg.get_value("settings", k, settings[k])


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("hunt", "best", hunt_best)
	for k in duel.keys():
		if k not in UNSAVED_DUEL_KEYS:
			cfg.set_value("duel", k, duel[k])
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	cfg.save(SAVE_PATH)


func save_settings() -> void:
	_save()


## Applies the settings to the window and everything already in the scene tree.
func apply_settings() -> void:
	_apply_fullscreen()
	for n in get_tree().root.find_children("*", "MoveInput", true, false):
		_apply_to(n)


func _apply_fullscreen() -> void:
	# Leave the window alone if it already matches (e.g. maximized), and when
	# the game runs inside the editor's Game tab, which cannot go full screen.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var win := get_window()
	var is_full := win.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if is_full != settings.fullscreen:
		win.mode = Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED


func _on_node_added(node: Node) -> void:
	if node is MoveInput:
		_apply_to(node)


func _apply_to(node: Node) -> void:
	if node is MoveInput:
		node.sprint_toggle = settings.sprint_toggle
		node.crouch_cone_deg = settings.crouch_cone


## Controller menu navigation: the d-pad and left stick move focus, A accepts,
## B goes back. Added on top of whatever the project input map already has.
func _add_controller_ui() -> void:
	_add_action(&"ui_accept", [_joy(JOY_BUTTON_A)])
	_add_action(&"ui_cancel", [_joy(JOY_BUTTON_B)])
	_add_action(&"ui_up", [_joy(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add_action(&"ui_down", [_joy(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add_action(&"ui_left", [_joy(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add_action(&"ui_right", [_joy(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])


## If a menu is open but nothing has focus (e.g. after a mouse click on empty
## space), the first controller or arrow-key press focuses its first button.
func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey):
		return
	var nav := false
	for a in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]:
		if event.is_action_pressed(a):
			nav = true
	if not nav or get_viewport().gui_get_focus_owner() != null:
		return
	var target := _first_focusable(get_tree().root)
	if target:
		target.grab_focus()
		get_viewport().set_input_as_handled()


func _first_focusable(node: Node) -> Control:
	for child in node.get_children():
		if child is BaseButton and child.is_visible_in_tree() and child.focus_mode != Control.FOCUS_NONE and not child.disabled:
			return child
		var found := _first_focusable(child)
		if found:
			return found
	return null


func _add_action(action: StringName, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in events:
		if not InputMap.action_has_event(action, e):
			InputMap.action_add_event(action, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _joy(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e
