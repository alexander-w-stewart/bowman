extends Node
## Global game state: scene changes, duel settings and saved best scores.

const MAIN_MENU := "res://game/ui/main_menu.tscn"
const HUNT := "res://game/modes/hunt.tscn"
const DUEL := "res://game/modes/duel.tscn"
const DUEL_SETUP := "res://game/ui/duel_setup.tscn"
const SAVE_PATH := "user://bowman.cfg"

## Duel settings, chosen on the setup screen.
var duel := {
	"p1_ai": false,
	"p2_ai": true,
	"ai_level": 1,  # 0 easy, 1 normal, 2 hard
	"wind": true,
}
var hunt_best := 0
var duel_wins := [0, 0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_action(&"pause", [_key(KEY_ESCAPE), _key(KEY_P), _joy(JOY_BUTTON_START)])
	_load()
	# Command-line shortcuts for testing, after "--":  --duel-ai  --hunt
	var args := OS.get_cmdline_user_args()
	if "--duel-ai" in args:
		duel.p1_ai = true
		duel.p2_ai = true
		goto.call_deferred(DUEL)
	elif "--hunt" in args:
		goto.call_deferred(HUNT)
	elif "--duel" in args:
		goto.call_deferred(DUEL)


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
			duel[k] = cfg.get_value("duel", k, duel[k])


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("hunt", "best", hunt_best)
	for k in duel.keys():
		cfg.set_value("duel", k, duel[k])
	cfg.save(SAVE_PATH)


func save_settings() -> void:
	_save()


func _add_action(action: StringName, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _joy(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e
