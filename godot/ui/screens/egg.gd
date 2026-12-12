extends Control
## The start of a run: three eggs. An egg gives the body and a quirk.

var main: Control
var run: Run
var seed_box: LineEdit
var note: Label


func setup(m: Control, _with: Dictionary) -> void:
	main = m
	run = m.run
	_rebuild()


func _rebuild() -> void:
	for ch in get_children():
		ch.queue_free()
	var bg := ColorRect.new()
	bg.color = UI.BG
	add_child(UI.fill(bg))
	var centre := CenterContainer.new()
	add_child(UI.fill(centre))
	var v := UI.vbox(18)
	centre.add_child(v)
	var title := UI.label("Patchwork Beasts", 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UI.label("Choose an egg. It gives your creature its body and one quirk for the whole run.", 20, UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row := UI.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in run.eggs.size():
		var egg: Dictionary = run.eggs[i]
		var body: Dictionary = Rules.part(egg.body)
		var quirk: Dictionary = Rules.QUIRK_BY_ID[egg.quirk]
		var card := UI.panel(UI.PANEL, 18, Color(UI.KIN_COL[body.kind], 0.7), 12)
		card.custom_minimum_size = Vector2(500, 0)
		var cv := UI.vbox(10)
		card.add_child(cv)
		var stage := UI.panel(Color("14161c"), 4)
		var cb := CreatureBox.new()
		cb.custom_minimum_size = Vector2(460, 300)
		stage.add_child(cb)
		cv.add_child(stage)
		cb.show_creature(Rules.build({"core": egg.body}, {"stage": 0, "quirk": egg.quirk}))
		cv.add_child(UI.label(body.name, 28))
		var meta := UI.hbox(6)
		for kd: String in body.kinds:
			meta.add_child(Icons.rect(kd, 20, UI.KIN_COL[kd]))
		meta.add_child(UI.rich(UI.kin_tag(body.kinds), 16, UI.MUTED))
		cv.add_child(meta)
		var lines := UI.rich(UI.part_lines(body), 16)
		lines.custom_minimum_size = Vector2(0, 96)
		cv.add_child(lines)
		var kg: Dictionary = Rules.KINGDOM_BY_ID[body.kind]
		cv.add_child(UI.rich("[color=#%s]%s:[/color] %s" % [UI.KIN_COL[body.kind].to_html(false), kg["trait"], kg.text], 15, UI.MUTED))
		var qbox := UI.panel(UI.PANEL2, 10, Color(UI.GOLD, 0.5))
		qbox.add_child(UI.rich("[color=#%s][b]%s[/b][/color]: %s" % [UI.GOLD.to_html(false), quirk.name, quirk.text], 16))
		cv.add_child(qbox)
		var b := UI.button("Hatch this egg  [%d]" % (i + 1), true, 20)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(func() -> void: _pick(i))
		cv.add_child(b)
		row.add_child(card)
	var foot := UI.hbox(10)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(UI.label("Seed", 16, UI.MUTED))
	seed_box = LineEdit.new()
	seed_box.text = Rng.seed_text(run.seed_value)
	seed_box.custom_minimum_size = Vector2(170, 0)
	seed_box.max_length = 12
	seed_box.text_submitted.connect(func(_t: String) -> void: _use_seed())
	foot.add_child(seed_box)
	var use := UI.button("Use this seed", false, 16)
	use.pressed.connect(_use_seed)
	foot.add_child(use)
	var daily := UI.button("Today's seed", false, 16)
	daily.pressed.connect(func() -> void:
		run.new_run(Rng.daily_seed(), "daily")
		_rebuild())
	foot.add_child(daily)
	var fresh := UI.button("Other eggs", false, 16)
	fresh.pressed.connect(func() -> void:
		run.new_run()
		_rebuild())
	foot.add_child(fresh)
	v.add_child(foot)
	note = UI.label("The same seed always gives the same eggs, maps and rivals. %d nights, %d lives." % [run.nights(), Run.START_LIVES], 15, UI.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


func _use_seed() -> void:
	var s := Rng.parse_seed(seed_box.text)
	if s < 0:
		note.text = "That is not a seed: use the letters and digits shown, like %s." % Rng.seed_text(run.seed_value)
		note.add_theme_color_override("font_color", UI.BAD)
		return
	run.new_run(s, "entered")
	_rebuild()


func _pick(i: int) -> void:
	run.pick_egg(i)
	main.go("day")


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or seed_box.has_focus():
		return
	var i: int = e.keycode - KEY_1
	if i >= 0 and i < run.eggs.size():
		_pick(i)
		get_viewport().set_input_as_handled()
