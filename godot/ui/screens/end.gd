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
	var title := UI.label("The run is finished" if champion else "The run is over", 50, UI.GOLD if champion else UI.BAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var fought := run.results.filter(func(r: Variant) -> bool: return r != null).size()
	var sub := UI.label("%d of %d nights won%s  ·  seed %s" % [run.wins(), fought, "" if champion else ", out of lives on night %d" % fought, Rng.seed_text(run.seed_value)], 20, UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var cols: Array = []
	for i in run.nights():
		cols.append((UI.GOOD if run.results[i] else UI.BAD) if i < run.results.size() and run.results[i] != null else Color("3a3f4d"))
	var dots := UI.hbox()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_child(W.Dots.new(cols, -1, 14.0))
	v.add_child(dots)
	var stage := UI.panel(Color("14161c"), 4)
	var cb := CreatureBox.new()
	cb.custom_minimum_size = Vector2(700, 440)
	stage.add_child(cb)
	var mid := UI.hbox()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(stage)
	v.add_child(mid)
	cb.show_creature(run.me)
	var name_l := UI.label("%s  ·  %s" % [Rules.name_of(run.me), Rules.STAGES[run.stage].name], 26)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	var names: PackedStringArray = []
	for s: String in Rules.SOCKET_IDS:
		if run.me.at.has(s):
			names.append("%s %s" % [run.me.at[s].name, W.pips(run.level_of_part(run.me.at[s].id))])
	var parts := UI.label("   ".join(names), 16, UI.MUTED)
	parts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(parts)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.button("New run  [Space]", true, 20)
	again.custom_minimum_size = Vector2(240, 54)
	again.pressed.connect(_again)
	row.add_child(again)
	var same := UI.button("Same seed again", false, 18)
	same.custom_minimum_size = Vector2(0, 54)
	same.pressed.connect(func() -> void:
		run.new_run(run.seed_value, run.seed_kind)
		main.go("egg"))
	row.add_child(same)
	v.add_child(row)


func _again() -> void:
	run.new_run()
	main.go("egg")


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and (e.keycode == KEY_SPACE or e.keycode == KEY_ENTER):
		_again()
		get_viewport().set_input_as_handled()
