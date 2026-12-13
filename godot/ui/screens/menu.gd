extends Control
## The main menu: the game's name, where to go, and a creature against the evening sky.

var main: Control
var run: Run
var win: VBoxContainer


func setup(m: Control, _with: Dictionary) -> void:
	main = m
	run = m.run
	var sky := W.Backdrop.new("dusk")
	add_child(UI.fill(sky))
	# The creature on show: built from the parts that have their finished art.
	var cb := CreatureBox.new()
	cb.position = Vector2(560, 120)
	cb.size = Vector2(1300, 800)
	cb.fit = 0.9
	add_child(cb)
	cb.show_creature(Rules.build({"core": "toad_body", "head": "wolf_head", "front": "mantis_blades", "hind": "morel_club", "tail": "scorpion_tail", "back": "tesla_spines"}, {"stage": 3}))

	var side := PanelContainer.new()
	var sb := UI.box(Color("14161d"), UI.INK, 0, 46, 0)
	sb.border_width_right = 5
	side.add_theme_stylebox_override("panel", sb)
	side.position = Vector2.ZERO
	side.size = Vector2(500, 1080)
	add_child(side)
	var v := UI.vbox(12)
	side.add_child(v)
	v.add_child(UI.spacer(false, Vector2(0, 10)))
	for line: String in ["Patchwork", "Beasts"]:
		var t := UI.title(line, 62)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
	var bone := UI.hbox(10)
	bone.alignment = BoxContainer.ALIGNMENT_CENTER
	bone.add_child(Icons.rect("remains", 44, UI.BONE))
	v.add_child(bone)
	v.add_child(UI.spacer(false, Vector2(0, 14)))

	var going: bool = run.phase == "day" or run.phase == "habitat"
	if going:
		var cont := UI.button("Continue", true, 28)
		cont.custom_minimum_size = Vector2(0, 76)
		cont.pressed.connect(func() -> void: main.go("habitat" if run.phase == "habitat" else "day"))
		v.add_child(cont)
		var where: PackedStringArray = ["Day %d of %d" % [run.rank + 1, run.nights()], Rules.STAGES[run.stage].name]
		if run.habitat != null:
			where.append(Rules.HABITAT_BY_ID[run.habitat].name)
		var note := UI.label(" · ".join(where), 18, UI.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(note)
	_entry(v, "New run", not going, func() -> void:
		run.new_run()
		main.go("egg"))
	_entry(v, "Daily run", false, func() -> void:
		run.new_run(Rng.daily_seed(), "daily")
		main.go("egg"))
	_entry(v, "Settings", false, _settings)
	_entry(v, "Quit", false, func() -> void: get_tree().quit())
	v.add_child(UI.spacer())
	v.add_child(UI.wrap("Still to come: the bestiary, saved creatures and run history. They need save files, which are not built yet.", 15))
	var foot := UI.label("Today's seed %s  ·  early build" % Rng.seed_text(Rng.daily_seed()), 17, UI.MUTED)
	v.add_child(foot)


func _entry(v: VBoxContainer, text: String, primary: bool, cb: Callable) -> void:
	var b := UI.button(text, primary, 26 if primary else 24)
	b.custom_minimum_size = Vector2(0, 76 if primary else 64)
	b.pressed.connect(cb)
	v.add_child(b)


func _settings() -> void:
	if win == null:
		win = Settings.window(self, main, _close)


func _close() -> void:
	if win != null:
		W.close(win)
	win = null


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.keycode == KEY_ESCAPE and win != null:
		_close()
		get_viewport().set_input_as_handled()
