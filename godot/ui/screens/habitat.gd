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
	var title := UI.label("Metamorphosis: %s" % st.name, 46, UI.GOLD)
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
	var sub := UI.label(" · ".join(news) + ".", 18, UI.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var stage := UI.panel(Color("14161c"), 4)
	var cb := CreatureBox.new()
	cb.custom_minimum_size = Vector2(560, 340)
	stage.add_child(cb)
	var mid := UI.hbox()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(stage)
	v.add_child(mid)
	cb.show_creature(run.me)
	var pick := UI.label("Where will it live now?", 24)
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pick)
	var row := UI.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in run.hab_offer.size():
		var id: String = run.hab_offer[i]
		var hab: Dictionary = Rules.HABITAT_BY_ID[id]
		var col: Color = UI.HABITAT_COL[id][1]
		var card := UI.panel(col.darkened(0.45), 18, col.lightened(0.2), 12)
		card.custom_minimum_size = Vector2(520, 0)
		var cv := UI.vbox(8)
		card.add_child(cv)
		cv.add_child(UI.label(hab.name, 28))
		cv.add_child(UI.rich("In your fights: [b]%s[/b]." % hab.text, 17))
		cv.add_child(UI.rich("On the map: %s." % Gen.land_of(id).text, 17))
		var kin := UI.hbox(6)
		kin.add_child(UI.label("Lives here:", 15, UI.MUTED))
		for kd: String in hab.kinds:
			kin.add_child(Icons.rect(kd, 20, UI.KIN_COL[kd]))
			kin.add_child(UI.label(kd, 15, UI.KIN_COL[kd]))
		cv.add_child(kin)
		var b := UI.button("Move here  [%d]" % (i + 1), true, 20)
		b.custom_minimum_size = Vector2(0, 50)
		b.pressed.connect(func() -> void: _pick(id))
		cv.add_child(b)
		row.add_child(card)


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
