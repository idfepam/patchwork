extends Control
## The end of a run: how the nights went and the creature that finished it.

var main: Control
var run: Run


func setup(m: Control, _with: Dictionary) -> void:
	main = m
	run = m.run
	var bg := ColorRect.new()
	bg.color = UI.BG
	add_child(UI.fill(bg))
	var centre := CenterContainer.new()
	add_child(UI.fill(centre))
	var v := UI.vbox(16)
	centre.add_child(v)
	var champion := run.phase == "champion"
	var title := UI.title("The run is finished" if champion else "The run is over", 76, UI.GOLD.lerp(UI.CREAM, 0.35) if champion else UI.BAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var fought := run.results.filter(func(r: Variant) -> bool: return r != null).size()
	var sub := UI.label("%d of %d nights won%s  ·  seed %s" % [run.wins(), fought, "" if champion else ", out of lives on night %d" % fought, Rng.seed_text(run.seed_value)], 26, UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var cols: Array = []
	for i in run.nights():
		cols.append((UI.GOOD if run.results[i] else UI.BAD) if i < run.results.size() and run.results[i] != null else Color("3a4257"))
	var dots := UI.hbox()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_child(W.Dots.new(cols, -1, 22.0, true))
	v.add_child(dots)
	var mid := UI.hbox()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(W.creature_stage(run.me, Vector2(1260, 440), "dusk"))
	v.add_child(mid)
	var name_l := UI.strong("%s  ·  %s" % [Rules.name_of(run.me), Rules.STAGES[run.stage].name], 36, UI.CREAM)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	var parts := UI.hbox(30)
	parts.alignment = BoxContainer.ALIGNMENT_CENTER
	for s: String in Rules.SOCKET_IDS:
		if run.me.at.has(s):
			var one := UI.hbox(8)
			one.add_child(UI.label(run.me.at[s].name, 20, UI.TEXT))
			one.add_child(W.Pips.new(run.level_of_part(run.me.at[s].id), 6.0))
			parts.add_child(one)
	v.add_child(parts)
	var row := UI.hbox(26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.button("New run  [Space]", true, 28)
	again.custom_minimum_size = Vector2(380, 76)
	again.pressed.connect(_again)
	row.add_child(again)
	var same := UI.button("Same seed again", false, 24)
	same.custom_minimum_size = Vector2(290, 76)
	same.pressed.connect(func() -> void:
		run.new_run(run.seed_value, run.seed_kind)
		main.go("egg"))
	row.add_child(same)
	var menu := UI.button("Main menu", false, 24)
	menu.custom_minimum_size = Vector2(220, 76)
	menu.pressed.connect(func() -> void:
		run.new_run()
		main.go("menu"))
	row.add_child(menu)
	v.add_child(row)


func _again() -> void:
	run.new_run()
	main.go("egg")


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and (e.keycode == KEY_SPACE or e.keycode == KEY_ENTER):
		_again()
		get_viewport().set_input_as_handled()
