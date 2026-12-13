class_name Settings
extends RefCounted
## The player's settings: kept in user://settings.cfg, changed in one small window.

const PATH := "user://settings.cfg"

static var fullscreen := false
static var fight_speed := 1.0
static var _read := false


static func read() -> void:
	if _read:
		return
	_read = true
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		fullscreen = bool(f.get_value("display", "fullscreen", false))
		fight_speed = 3.0 if float(f.get_value("game", "fight_speed", 1.0)) > 1.5 else 1.0


static func write() -> void:
	var f := ConfigFile.new()
	f.set_value("display", "fullscreen", fullscreen)
	f.set_value("game", "fight_speed", fight_speed)
	f.save(PATH)


## Puts the display settings into effect.
static func apply() -> void:
	read()
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


static func _pair(title: String, note: String, options: Array, current: int, picked: Callable) -> Control:
	var row := UI.hbox(16)
	var words := UI.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UI.strong(title, 22))
	words.add_child(UI.wrap(note, 16))
	row.add_child(words)
	var buttons: Array = []
	for i in options.size():
		var b := UI.button(options[i], false, 19)
		b.custom_minimum_size = Vector2(110, 50)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UI.choose(b, i == current)
		buttons.append(b)
		row.add_child(b)
	for i in buttons.size():
		buttons[i].pressed.connect(func() -> void:
			for j in buttons.size():
				UI.choose(buttons[j], j == i)
			picked.call(i))
	return row


## Opens the settings window over a screen and returns its box (close it with W.close).
static func window(parent: Control, main: Control, done: Callable) -> VBoxContainer:
	read()
	var win := W.window(parent, "Settings", 860.0)
	win.add_child(_pair("Full screen", "Fill the whole screen, or play in a window.", ["Window", "Full screen"], 1 if fullscreen else 0, func(i: int) -> void:
		fullscreen = i == 1
		write()
		apply()))
	win.add_child(W.rule())
	win.add_child(_pair("Fight speed", "How fast a fight plays back. You can also press 1 or 3 during a fight.", ["1x", "3x"], 1 if fight_speed > 1.5 else 0, func(i: int) -> void:
		fight_speed = 3.0 if i == 1 else 1.0
		main.fight_speed = fight_speed
		write()))
	win.add_child(W.rule())
	var tips_row := UI.hbox(16)
	var tw := UI.vbox(0)
	tw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tw.add_child(UI.strong("Tips", 22))
	tw.add_child(UI.wrap("The short tips shown the first time you see each screen.", 16))
	tips_row.add_child(tw)
	var again := UI.button("Show them again", false, 19)
	again.custom_minimum_size = Vector2(0, 50)
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func() -> void:
		Guide.reset()
		again.text = "They will show again")
	tips_row.add_child(again)
	win.add_child(tips_row)
	win.add_child(W.rule())
	win.add_child(UI.wrap("Sound, controls and accessibility settings will be added here together with sound and gamepad support.", 16))
	var b := UI.button("Done  [Esc]", true, 22)
	b.custom_minimum_size = Vector2(0, 58)
	b.pressed.connect(done)
	win.add_child(b)
	return win
