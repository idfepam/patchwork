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
	var title := UI.title("Patchwork Beasts", 76)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UI.label("Choose an egg. It gives your creature its body and one quirk for the whole run.", 24, UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row := UI.hbox(22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in run.eggs.size():
		var egg: Dictionary = run.eggs[i]
		var body: Dictionary = Rules.part(egg.body)
		var quirk: Dictionary = Rules.QUIRK_BY_ID[egg.quirk]
		var card := PanelContainer.new()
		var plain := Kit.card(Color("3a4257"), 18)
		var lit := Kit.card(UI.GOLD, 18)
		card.add_theme_stylebox_override("panel", plain)
		card.mouse_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", lit))
		card.mouse_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", plain))
		card.custom_minimum_size = Vector2(530, 0)
		var cv := UI.vbox(10)
		card.add_child(cv)
		# The egg, and behind it a hint of what hatches.
		var stage := UI.stage(4)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(480, 300)
		holder.clip_contents = true
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(holder)
		var cb := CreatureBox.new()
		cb.modulate = Color(0.5, 0.53, 0.62, 0.85)
		holder.add_child(UI.fill(cb))
		cb.show_creature(Rules.build({"core": egg.body}, {"stage": 0, "quirk": egg.quirk}))
		holder.add_child(UI.fill(Egg.new(CreatureArt.skin(egg.body), CreatureArt.ink(egg.body), i)))
		cv.add_child(stage)
		cv.add_child(UI.title(body.name, 32))
		var meta := UI.hbox(8)
		for kd: String in body.kinds:
			meta.add_child(Icons.rect(kd, 24, UI.KIN_COL[kd]))
		meta.add_child(UI.rich(UI.kin_tag(body.kinds), 19, UI.MUTED))
		cv.add_child(meta)
		var lines := UI.rich(UI.part_lines(body), 18)
		lines.custom_minimum_size = Vector2(0, 104)
		cv.add_child(lines)
		var kg: Dictionary = Rules.KINGDOM_BY_ID[body.kind]
		cv.add_child(UI.rich("[color=#%s]%s:[/color] %s" % [UI.KIN_COL[body.kind].lightened(0.15).to_html(false), kg["trait"], kg.text], 16, UI.MUTED))
		var qbox := PanelContainer.new()
		qbox.add_theme_stylebox_override("panel", UI.box(Color("12141b"), UI.GOLD, 9, 12, 2))
		qbox.custom_minimum_size = Vector2(0, 74)
		qbox.add_child(UI.rich("[color=#%s][b]%s:[/b][/color] %s" % [UI.GOLD.to_html(false), quirk.name, quirk.text], 17))
		cv.add_child(qbox)
		var b := UI.button("Hatch this egg  [%d]" % (i + 1), true, 24)
		b.custom_minimum_size = Vector2(0, 62)
		b.pressed.connect(func() -> void: _pick(i))
		cv.add_child(b)
		row.add_child(card)
	var foot := UI.hbox(10)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(UI.label("Seed", 22, UI.TEXT))
	seed_box = LineEdit.new()
	seed_box.text = Rng.seed_text(run.seed_value)
	seed_box.custom_minimum_size = Vector2(250, 48)
	seed_box.add_theme_font_size_override("font_size", 22)
	seed_box.max_length = 12
	seed_box.text_submitted.connect(func(_t: String) -> void: _use_seed())
	foot.add_child(seed_box)
	var use := UI.button("Use this seed", false, 19)
	use.pressed.connect(_use_seed)
	foot.add_child(use)
	var daily := UI.button("Today's seed", false, 19)
	daily.pressed.connect(func() -> void:
		run.new_run(Rng.daily_seed(), "daily")
		_rebuild())
	foot.add_child(daily)
	var fresh := UI.button("Other eggs", false, 19)
	fresh.pressed.connect(func() -> void:
		run.new_run()
		_rebuild())
	foot.add_child(fresh)
	var menu := UI.button("Menu  [Esc]", false, 19)
	menu.pressed.connect(func() -> void: main.go("menu"))
	foot.add_child(menu)
	for ch in foot.get_children():
		if ch is Button:
			ch.custom_minimum_size = Vector2(0, 48)
	v.add_child(foot)
	note = UI.label("The same seed always gives the same eggs, maps and rivals. %d nights, %d lives." % [run.nights(), Run.START_LIVES], 18, UI.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	Guide.tip(self, "egg")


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
	if Guide.showing() and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		Guide.close()
		get_viewport().set_input_as_handled()
		return
	if e.keycode == KEY_ESCAPE:
		main.go("menu")
		get_viewport().set_input_as_handled()
		return
	var i: int = e.keycode - KEY_1
	if i >= 0 and i < run.eggs.size():
		_pick(i)
		get_viewport().set_input_as_handled()


## An egg in the colours of the body inside it.
class Egg extends Control:
	var skin: Color
	var ink: Color
	var kind := 0

	func _init(skin_col: Color, ink_col: Color, which: int) -> void:
		skin = skin_col
		ink = ink_col
		kind = which
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _shape(c: Vector2, a: float, b: float) -> PackedVector2Array:
		var pts: PackedVector2Array = []
		for i in 48:
			var t := TAU * i / 48.0
			pts.append(c + Vector2(a * sin(t) * (1.0 - 0.17 * cos(t)), -b * cos(t)))
		return pts

	func _draw() -> void:
		var c := Vector2(size.x * 0.42, size.y * 0.62)
		var b := size.y * 0.27
		var a := b * 0.78
		draw_set_transform(c + Vector2(0, b + 2.0), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, a * 1.25, Color(0, 0, 0, 0.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_colored_polygon(_shape(c, a + 4.0, b + 4.0), ink.darkened(0.3))
		draw_colored_polygon(_shape(c, a, b), skin)
		# The shaded side: one flat darker tone, hard edged.
		var shade: PackedVector2Array = []
		for p: Vector2 in _shape(c, a, b):
			if p.x > c.x + a * 0.25:
				shade.append(p)
		if shade.size() > 2:
			draw_colored_polygon(shade, skin.darkened(0.22))
		var rnd := Rng.new(31 + kind * 7)
		for i in 7:
			var t := rnd.f() * TAU
			var r := rnd.f() * 0.62
			var at := c + Vector2(a * r * sin(t), -b * r * cos(t) + b * 0.1)
			draw_circle(at, a * (0.08 + rnd.f() * 0.09), skin.lightened(0.38))
