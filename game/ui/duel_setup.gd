extends Control
## Duel lobby: two player cards side by side. Any device joins by pressing
## Enter (keyboard & mouse) or A (a controller) and takes the first free card;
## pressing it again starts the match. Esc / B leaves (or goes back to the
## menu if that device has not joined). Up/down picks an option, left/right
## changes it. A card nobody joined is played by the computer.
## The same lobby sets up Hunt (Game.lobby_mode == &"hunt"): no options, and a
## card nobody joined stays empty (one player hunts alone).

const SKILLS := ["Easy", "Normal", "Hard"]
## Up up down down left right left right B A: party mode.
const KONAMI := [&"up", &"up", &"down", &"down", &"left", &"right", &"left", &"right", &"b", &"a"]
## Wiggle the level picker across Hills this many times (quickly) for the Moon.
const MOON_WIGGLES := 10

var _option := 0  # 0 = level, 1 = computer skill, 2 = wind
var _stick_dir := {}  # joypad device -> last left-stick direction (for edges)
var _konami := 0
var _wiggles := 0
var _wiggle_at := -10.0
var _notice := ""
var _notice_until := 0.0

@onready var slots: Array[PlayerSlot] = [%P1Slot, %P2Slot]
@onready var level_button: Button = %LevelButton
@onready var skill_button: Button = %SkillButton
@onready var wind_button: Button = %WindButton
@onready var footer: Label = %Footer


func _ready() -> void:
	if _hunt():
		%Title.text = "Hunt"
		%Options.hide()
		for s in slots:
			s.empty_hint = "Leave empty to hunt alone"
	level_button.pressed.connect(func() -> void: _select(0); _change(1))
	skill_button.pressed.connect(func() -> void: _select(1); _change(1))
	wind_button.pressed.connect(func() -> void: _select(2); _change(1))
	%StartButton.pressed.connect(_start)
	%BackButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))
	Input.joy_connection_changed.connect(_on_joy_changed)
	_refresh()


func _input(event: InputEvent) -> void:
	# Grab the viewport first: starting the match leaves the tree.
	var vp := get_viewport()
	if _konami_step(event):
		vp.set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_accept(PlayerSlot.KEYBOARD)
			KEY_ESCAPE, KEY_BACKSPACE:
				_back(PlayerSlot.KEYBOARD)
			KEY_UP, KEY_W:
				_select(_option - 1)
			KEY_DOWN, KEY_S:
				_select(_option + 1)
			KEY_LEFT, KEY_A:
				_change(-1)
			KEY_RIGHT, KEY_D:
				_change(1)
			_:
				return
		vp.set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		var dev := event.device
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_A:
				_accept(dev)
			JOY_BUTTON_START:
				if _index_of(dev) >= 0:
					_start()
				else:
					_accept(dev)
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				_back(dev)
			JOY_BUTTON_DPAD_UP:
				_select(_option - 1)
			JOY_BUTTON_DPAD_DOWN:
				_select(_option + 1)
			JOY_BUTTON_DPAD_LEFT:
				_change(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_change(1)
			_:
				return
		vp.set_input_as_handled()
	elif event is InputEventJoypadMotion:
		_stick(event as InputEventJoypadMotion)
		vp.set_input_as_handled()


## Left stick as a d-pad: act once each time it is pushed past halfway.
func _stick(e: InputEventJoypadMotion) -> void:
	if e.axis != JOY_AXIS_LEFT_X and e.axis != JOY_AXIS_LEFT_Y:
		return
	var v := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
	var dir := Vector2i.ZERO
	if v.length() > 0.6:
		dir = Vector2i(signi(roundi(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, signi(roundi(v.y)))
	if dir == _stick_dir.get(e.device, Vector2i.ZERO):
		return
	_stick_dir[e.device] = dir
	if dir.y != 0:
		_select(_option + dir.y)
	elif dir.x != 0:
		_change(dir.x)


## Follows the Konami code. Returns true if this press is the code's own (the
## B and the A at the end), so it does nothing else.
func _konami_step(event: InputEvent) -> bool:
	var token := &""
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_UP: token = &"up"
			KEY_DOWN: token = &"down"
			KEY_LEFT: token = &"left"
			KEY_RIGHT: token = &"right"
			KEY_B: token = &"b"
			KEY_A: token = &"a"
	elif event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP: token = &"up"
			JOY_BUTTON_DPAD_DOWN: token = &"down"
			JOY_BUTTON_DPAD_LEFT: token = &"left"
			JOY_BUTTON_DPAD_RIGHT: token = &"right"
			JOY_BUTTON_B: token = &"b"
			JOY_BUTTON_A: token = &"a"
	if token == &"":
		return false
	if token == KONAMI[_konami]:
		_konami += 1
	else:
		_konami = 1 if token == KONAMI[0] else 0
		return false
	if _konami == KONAMI.size():
		_konami = 0
		Game.party = not Game.party
		_show_notice("PARTY MODE!" if Game.party else "Party's over.")
		return true
	return _konami >= KONAMI.size() - 1  # the B: don't leave the lobby


func _accept(dev: int) -> void:
	if _index_of(dev) >= 0:
		_start()
		return
	for s in slots:
		if s.is_empty():
			s.claim(dev, device_name(dev))
			break
	_refresh()


func _back(dev: int) -> void:
	var i := _index_of(dev)
	if i >= 0:
		slots[i].clear()
		_refresh()
	elif _humans() == 0:
		Game.goto(Game.MAIN_MENU)


func _hunt() -> bool:
	return Game.lobby_mode == &"hunt"


func _select(i: int) -> void:
	if _hunt():
		return
	_option = wrapi(i, 0, 3)
	_refresh()


func _change(step: int) -> void:
	if _hunt():
		return
	if _option == 0:
		var old: int = Game.duel.level
		Game.duel.level = wrapi(Game.duel.level + step, 0, Game.duel_level_count())
		_moon_wiggle(old, Game.duel.level)
	elif _option == 1:
		Game.duel.ai_level = wrapi(Game.duel.ai_level + step, 0, SKILLS.size())
	else:
		Game.duel.wind = not Game.duel.wind
	_refresh()


func _show_notice(text: String) -> void:
	_notice = text
	_notice_until = Time.get_ticks_msec() / 1000.0 + 3.0
	_refresh()
	get_tree().create_timer(3.05).timeout.connect(func() -> void:
		if is_inside_tree():
			_refresh())


## Back and forth across Hills, quickly, ten times: the Moon.
func _moon_wiggle(old: int, new: int) -> void:
	if Game.settings.moon:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if (old == 0 or new == 0) and now - _wiggle_at < 0.9:
		_wiggles += 1
	else:
		_wiggles = 1 if (old == 0 or new == 0) else 0
	_wiggle_at = now
	if _wiggles >= MOON_WIGGLES:
		Game.settings.moon = true
		Game.duel.level = Game.DUEL_LEVELS.size() - 1
		Game.save_settings()
		_show_notice("You found the Moon!")


func _start() -> void:
	if _humans() == 0:
		footer.text = "Press Enter or (A) to join first."
		return
	if _hunt():
		for i in 2:
			Game.hunt["p%d_device" % (i + 1)] = slots[i].device
		Game.goto(Game.HUNT)
		return
	for i in 2:
		Game.duel["p%d_ai" % (i + 1)] = slots[i].is_empty()
		Game.duel["p%d_device" % (i + 1)] = slots[i].device
	Game.save_settings()
	Game.goto(Game.DUEL)


func _refresh() -> void:
	level_button.text = "Level:  ‹ %s ›" % Game.DUEL_LEVELS[clampi(Game.duel.level, 0, Game.DUEL_LEVELS.size() - 1)]
	skill_button.text = "Computer skill:  ‹ %s ›" % SKILLS[Game.duel.ai_level]
	wind_button.text = "Wind:  ‹ %s ›" % ("On" if Game.duel.wind else "Off")
	for i in 3:
		([level_button, skill_button, wind_button][i] as Button).modulate = Color.WHITE if _option == i else Color(1, 1, 1, 0.55)
	# A found secret stays on show for a few seconds.
	if _notice != "" and Time.get_ticks_msec() / 1000.0 < _notice_until:
		footer.text = _notice
		return
	match _humans():
		0:
			footer.text = "Press Enter (keyboard) or (A) (controller) to join"
		1:
			footer.text = "Waiting for another player - or press Enter / (A) again to %s" % ("hunt alone" if _hunt() else "play the computer")
		_:
			footer.text = "Press Enter / (A) again to start"


func _humans() -> int:
	return slots.filter(func(s: PlayerSlot) -> bool: return not s.is_empty()).size()


func _index_of(dev: int) -> int:
	for i in slots.size():
		if slots[i].device == dev:
			return i
	return -1


func _on_joy_changed(dev: int, connected: bool) -> void:
	if not connected:
		var i := _index_of(dev)
		if i >= 0:
			slots[i].clear()
	for s in slots:
		if s.device >= 0:
			s.state.text = device_name(s.device)
	_refresh()


static func device_name(dev: int) -> String:
	if dev == PlayerSlot.KEYBOARD:
		return "Keyboard & mouse"
	var pads := Input.get_connected_joypads()
	var n := pads.find(dev)
	return "Controller %d" % ((n if n >= 0 else dev) + 1)
