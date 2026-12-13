extends Control
## Metamorphosis: the creature grows into its next life stage and moves to a new habitat.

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
	var st: Dictionary = Rules.STAGES[run.stage]
	var title := UI.title("Metamorphosis: %s" % st.name, 70, UI.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var before: Array = Rules.STAGES[run.stage - 1].sockets
	var fresh: Array = st.sockets.filter(func(s: String) -> bool: return not before.has(s))
	var news: PackedStringArray = ["A bigger body"]
	if not fresh.is_empty():
		news.append("new sockets: " + ", ".join(fresh.map(func(s: String) -> String: return Rules.SOCKET_NAME[s].to_lower())))
	news.append("%d gene slots" % Rules.gene_slots(run.stage, run.quirk))
	if st.get("apex", false):
		news.append("one apex part whose ability fires twice")
	news.append("every part comes loose: rearrange freely before your next fight")
	var sub := UI.label(" · ".join(news) + ".", 21, UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var frame := UI.frame(10)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(800, 340)
	holder.clip_contents = true
	frame.add_child(holder)
	holder.add_child(UI.fill(Burst.new()))
	var cb := CreatureBox.new()
	holder.add_child(UI.fill(cb))
	var mid := UI.hbox()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(frame)
	v.add_child(mid)
	cb.show_creature(run.me)
	var pick := UI.title("Where will it live now?", 34)
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pick)
	var row := UI.hbox(26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in run.hab_offer.size():
		var id: String = run.hab_offer[i]
		var hab: Dictionary = Rules.HABITAT_BY_ID[id]
		var card := PanelContainer.new()
		var plain := Kit.card(Color("3a4257"), 16)
		var lit := Kit.card(UI.GOLD, 16)
		card.add_theme_stylebox_override("panel", plain)
		card.mouse_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", lit))
		card.mouse_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", plain))
		card.custom_minimum_size = Vector2(700, 0)
		var cv := UI.vbox(8)
		card.add_child(cv)
		var view := UI.stage(3)
		var land := W.Backdrop.new("ground", id)
		land.whole = true
		land.custom_minimum_size = Vector2(0, 110)
		view.add_child(land)
		cv.add_child(view)
		cv.add_child(UI.title(hab.name, 36))
		cv.add_child(UI.rich("In your fights: [b]%s.[/b]" % hab.text, 20))
		cv.add_child(UI.rich("On the map: %s." % Gen.land_of(id).text, 20))
		var kin := UI.hbox(8)
		kin.add_child(UI.label("Lives here:", 19, UI.MUTED))
		for kd: String in hab.kinds:
			kin.add_child(Icons.rect(kd, 26, UI.KIN_COL[kd]))
			kin.add_child(UI.label(kd, 19, UI.KIN_COL[kd].lightened(0.15)))
			kin.add_child(UI.spacer(false, Vector2(6, 0)))
		cv.add_child(kin)
		var b := UI.button("Move here  [%d]" % (i + 1), true, 26)
		b.custom_minimum_size = Vector2(0, 64)
		b.pressed.connect(func() -> void: _pick(id))
		cv.add_child(b)
		row.add_child(card)
	Guide.tip(self, "habitat")


func _pick(id: String) -> void:
	run.pick_habitat(id)
	main.go("day")


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	var i: int = e.keycode - KEY_1
	if i >= 0 and i < run.hab_offer.size():
		_pick(run.hab_offer[i])
		get_viewport().set_input_as_handled()


## Behind the creature as it changes: a gold ring, a few sparks, the shell it left.
class Burst extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, 8)
		draw_arc(c, size.y * 0.47, 0.0, TAU, 64, UI.INK, 12.0, true)
		draw_arc(c, size.y * 0.47, 0.0, TAU, 64, UI.GOLD.darkened(0.2), 6.0, true)
		for i in 8:
			var t := -PI * 0.9 + i * PI * 0.27 + (0.3 if i > 3 else 0.0)
			var dir := Vector2(cos(t), sin(t) * 0.75)
			var from := c + dir * size.y * 0.62
			var side := dir.orthogonal() * (9.0 if i % 2 else 6.0)
			var tip := from + dir * (44.0 if i % 2 else 28.0)
			draw_colored_polygon(PackedVector2Array([from + side, tip, from - side]), UI.GOLD)
		# The two halves of the shell it left, each a half egg with a jagged edge.
		for side: float in [-1.0, 1.0]:
			var at := c + Vector2(side * size.x * 0.37, size.y * 0.1)
			var shell: PackedVector2Array = []
			for j in 13:
				var a := -PI / 2.0 + PI * j / 12.0
				shell.append(at + Vector2(side * cos(a) * 62.0, sin(a) * 80.0))
			for jag: Vector2 in [Vector2(-14, 52), Vector2(4, 26), Vector2(-16, 2), Vector2(6, -26), Vector2(-12, -54)]:
				shell.append(at + Vector2(side * jag.x, jag.y))
			var rim: PackedVector2Array = shell.duplicate()
			rim.append(shell[0])
			draw_polyline(rim, UI.INK, 9.0, true)
			draw_colored_polygon(shell, Color("e6d8bd"))
