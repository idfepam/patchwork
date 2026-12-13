extends Control
## Your creature: the body in the middle with a ring on every socket and lines between the
## sockets that touch, the reserve on the left, and what the build does on the right.

const STAND := Vector2(512, 740)

var view_scale := 4.4

var main: Control
var run: Run
var active := ""        # the socket that is selected
var picked := ""        # the reserve part that is selected
var centre: Control
var view: CreatureView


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
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(UI.fill(margin))
	var root := UI.vbox(10)
	margin.add_child(root)
	var top := UI.panel()
	top.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.INK, 10, 12, 3))
	var th := UI.hbox(20)
	top.add_child(th)
	th.add_child(UI.strong("Your creature", 32, UI.CREAM))
	th.add_child(W.chip(Rules.STAGES[run.stage].name, UI.MUTED))
	if run.base != null:
		var used := run.grafts(run.sel)
		th.add_child(UI.label("Grafts this fight: %d of %d" % [used, run.graft_limit()], 20, UI.GOLD))
		var bar := ColorRect.new()
		bar.color = UI.BORDER
		bar.custom_minimum_size = Vector2(2, 30)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		th.add_child(bar)
		th.add_child(UI.label("Your parts are grown in until your next life stage.", 19, UI.TEXT))
	else:
		th.add_child(UI.label("A new life stage: everything is loose, arrange freely until you fight.", 19, UI.GOLD))
	th.add_child(UI.spacer())
	var back := UI.button("Back to the day  [Esc]", true, 22)
	back.custom_minimum_size = Vector2(0, 52)
	back.pressed.connect(func() -> void: main.go("day"))
	th.add_child(back)
	root.add_child(top)
	var mid := UI.hbox(12)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	mid.add_child(_reserve())
	mid.add_child(_centre())
	mid.add_child(_info())
	if not Guide.tip(self, "builder") and Rules.gene_slots(run.stage, run.quirk) > 0:
		Guide.tip(self, "genome")


# ---------- left: the reserve ----------

func _reserve() -> Control:
	var p := UI.frame(16)
	p.custom_minimum_size = Vector2(420, 0)
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.heading("Reserve"))
	var on: Array = run.sel.values() + run.genes
	var spare: Array = run.owned.keys().filter(func(id: String) -> bool: return not on.has(id))
	if spare.is_empty():
		v.add_child(UI.wrap("Nothing in reserve. Parts you win that have no free socket wait here.", 16))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UI.vbox(5)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	v.add_child(scroll)
	for group: Array in [["Heads", ["head"]], ["Bodies", ["core"]], ["Limbs", ["front", "hind"]], ["Tails", ["tail"]], ["Backs", ["back"]]]:
		var ids: Array = spare.filter(func(id: String) -> bool: return group[1].has(Rules.part(id).home))
		if ids.is_empty():
			continue
		list.add_child(UI.label(group[0], 17, UI.MUTED))
		for id: String in ids:
			var part: Dictionary = Rules.part(id)
			var fit: bool = active != "" and Rules.fits(part, active)
			var b := W.part_button(part, picked == id or fit)
			b.remove_theme_color_override("font_color")
			b.get_meta("row").add_child(W.Pips.new(run.level_of_part(id), 5.0))
			b.pressed.connect(func() -> void: _on_reserve(id))
			list.add_child(b)
	v.add_child(UI.wrap("Click a part to put it on. Parts that fit the selected socket are outlined in gold.", 15))
	return p


func _on_reserve(id: String) -> void:
	picked = id
	var part: Dictionary = Rules.part(id)
	var ok := run.place_part(id, active if active != "" and Rules.fits(part, active) else "")
	if ok:
		var to: Variant = run.sel.find_key(id)
		if to != null:
			active = to
		picked = ""
	_rebuild()


# ---------- centre: the body ----------

func _centre() -> Control:
	centre = PanelContainer.new()
	centre.add_theme_stylebox_override("panel", UI.box(UI.STAGE, UI.INK, 10, 0, 3))
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.clip_contents = true
	var holder := Control.new()
	centre.add_child(holder)
	view = CreatureView.new()
	view.position = STAND
	# Small life stages are shown larger, so the sockets are never crowded.
	view_scale = 3.7 / lerpf(CreatureArt.A.size[run.stage], 1.0, 0.35)
	view.scale = Vector2(view_scale, view_scale)
	holder.add_child(view)
	view.show_creature(run.me)
	var rings := Rings.new(self)
	holder.add_child(UI.fill(rings))
	# What the lines mean.
	var key := PanelContainer.new()
	key.add_theme_stylebox_override("panel", UI.box(Color("12141b"), UI.BORDER, 10, 12, 2))
	var kh := UI.hbox(22)
	key.add_child(kh)
	kh.add_child(UI.label("- - -  Sockets touch", 17, UI.MUTED))
	for res: String in Rules.RES_IDS:
		var one := UI.hbox(6)
		var dash := ColorRect.new()
		dash.color = UI.RES_COL[res]
		dash.custom_minimum_size = Vector2(34, 5)
		dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		one.add_child(dash)
		one.add_child(Icons.rect(res, 22, UI.RES_COL[res]))
		one.add_child(UI.rich("[color=#%s]%s[/color] (feeds)" % [UI.RES_COL[res].to_html(false), Rules.RES[res]], 17, UI.MUTED))
		one.get_child(2).custom_minimum_size = Vector2(130, 0)
		kh.add_child(one)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(key)
	key.position = Vector2(92, 884)
	if run.note != "":
		var note := UI.panel(UI.PANEL2, 12, UI.GOLD)
		note.add_child(UI.rich(run.note, 17))
		note.position = Vector2(30, 24)
		note.size = Vector2(940, 0)
		holder.add_child(note)
	return centre


func socket_at(socket: String) -> Vector2:
	return STAND + view.socket_pos(socket) * view_scale


func click_socket(socket: String) -> void:
	active = "" if active == socket else socket
	picked = ""
	run.note = ""
	_rebuild()


# ---------- right: what it does ----------

const FLOW_WORD := {"spill": "spills", "starved": "starved", "apart": "apart", "surplus": "spills", "short": "hungry", "balanced": "balanced"}


func _info() -> Control:
	var p := UI.frame(16)
	p.custom_minimum_size = Vector2(470, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var v := UI.vbox(9)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var c: Dictionary = run.me
	# The selected socket.
	if active != "":
		v.add_child(UI.heading(Rules.SOCKET_NAME[active] + " socket"))
		if c.at.has(active):
			var part: Dictionary = c.at[active]
			var id: String = part.id
			v.add_child(W.part_slab(Rules.part(id), "", "Lv %d" % run.level_of_part(id), UI.GOLD, 56.0))
			v.add_child(UI.rich(UI.part_lines(part), 18))
			for kd: String in part.kinds:
				var kg: Dictionary = Rules.KINGDOM_BY_ID[kd]
				v.add_child(UI.rich("[color=#%s]%s · %s:[/color] %s" % [UI.KIN_COL[kd].lightened(0.15).to_html(false), kd, kg["trait"], kg.text], 16, UI.MUTED))
			if active != "core":
				v.add_child(UI.label("Part health: %d%s" % [int(c.limb.get(active, 0.0)), "  ·  wounded" if run.wounds.has(id) else ""], 17, UI.BAD if run.wounds.has(id) else UI.TEXT))
			var row := HFlowContainer.new()
			row.add_theme_constant_override("h_separation", 8)
			row.add_theme_constant_override("v_separation", 8)
			if active != "core":
				var off := UI.button("Take off", false, 18)
				off.custom_minimum_size = Vector2(0, 46)
				off.pressed.connect(func() -> void:
					run.place_part(id, active)
					_rebuild())
				row.add_child(off)
				var gene := UI.button("Absorb into genome", false, 18)
				gene.custom_minimum_size = Vector2(0, 46)
				gene.tooltip_text = "Gone as a part. Its ability keeps running from the core at half pace, where nothing can cut it off. Permanent once you have fought with it."
				gene.pressed.connect(func() -> void:
					run.absorb(id)
					_rebuild())
				row.add_child(gene)
			if Rules.STAGES[run.stage].get("apex", false):
				var ap := UI.button("Apex part" if c.apex != active else "Apex part ✓", false, 18)
				ap.custom_minimum_size = Vector2(0, 46)
				UI.choose(ap, c.apex == active)
				ap.tooltip_text = "Your apex part's ability fires twice."
				ap.pressed.connect(func() -> void:
					run.set_apex(active)
					_rebuild())
				row.add_child(ap)
			v.add_child(row)
		else:
			v.add_child(UI.wrap("Empty. Click a part in your reserve that grows here.", 17))
		v.add_child(W.rule())
	elif picked == "":
		v.add_child(UI.wrap("Click a ring on the body to select a socket.", 17))
		v.add_child(W.rule())
	# Strains: archetype parts that touch.
	v.add_child(UI.heading("Strains"))
	var any_strain := false
	for arch: Dictionary in Rules.ARCHETYPES:
		var st: Dictionary = c.strain[arch.id]
		if st.size == 0:
			continue
		any_strain = true
		v.add_child(_strain_row(arch, st))
	if not any_strain:
		v.add_child(UI.wrap("No strains yet. Parts of one archetype that touch each other form a strain: 3 give a bonus, 5 a bigger one.", 15))
	else:
		v.add_child(UI.wrap("A strain is parts of one archetype that touch, as the dashed lines show. 3 give a bonus, 5 a bigger one, and every bonus adds health too.", 14))
	v.add_child(W.rule())
	# Totals.
	v.add_child(UI.heading("Stats"))
	var s: Dictionary = c.stats
	v.add_child(UI.rich("[b]%d[/b] health    [b]%d[/b] attack    [b]%s[/b] attacks a second\n[b]%d[/b] armor    [b]%d%%[/b] dodge    [b]%d%%[/b] crit    every socket holds [b]%d[/b]" % [int(s.hp), int(s.atk), Rules.num(snappedf(s.spd, 0.01)), int(s.armor), int(s.dodge), int(s.crit), int(s.cap)], 17, UI.MUTED))
	v.add_child(W.rule())
	# Feeding.
	v.add_child(UI.heading("Feeding"))
	var any := false
	for res: String in Rules.RES_IDS:
		var f: Dictionary = c.flow[res]
		if f.status == "none":
			continue
		any = true
		var col: Color = UI.GOOD if f.status == "balanced" else (UI.GOLD if f.status == "surplus" or f.status == "spill" else UI.BAD)
		var line := UI.hbox(12)
		var pic := Icons.rect(res, 28, UI.RES_COL[res])
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(pic)
		var tag := W.chip(FLOW_WORD[f.status], col)
		tag.custom_minimum_size = Vector2(96, 0)
		tag.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(tag)
		var words := "made [b]%s[/b]  /  eaten [b]%s[/b]" % [Rules.num(snappedf(f.makes, 0.1)), Rules.num(snappedf(f.eats, 0.1))]
		if f.status == "surplus" or f.status == "spill":
			words += "\n[font_size=15][color=#%s]%s %s is lost each second.[/color][/font_size]" % [UI.GOLD.to_html(false), Rules.num(snappedf(f.makes - f.eats, 0.1)), Rules.RES[res]]
		for r: Dictionary in f.orphans:
			words += "\n[font_size=15][color=#%s]%s: nothing in reach eats its %s[/color][/font_size]" % [UI.BAD.to_html(false), r.part.name, Rules.RES[res]]
		for r: Dictionary in f.hungry:
			words += "\n[font_size=15][color=#%s]%s: no %s in reach[/color][/font_size]" % [UI.BAD.to_html(false), r.part.name, Rules.RES[res]]
		line.add_child(UI.rich(words, 18, UI.TEXT))
		v.add_child(line)
	if not any:
		v.add_child(UI.wrap("Nothing is made or eaten yet. A part eats only from its own socket and the sockets it touches.", 16))
	v.add_child(W.rule())
	# Genome.
	var slots := Rules.gene_slots(run.stage, run.quirk)
	v.add_child(UI.heading("Genome  ·  %d of %d" % [run.genes.size(), slots]))
	var wells := UI.hbox(18)
	wells.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in slots:
		var well := PanelContainer.new()
		well.add_theme_stylebox_override("panel", UI.box(Color("12141b"), UI.GOLD if i < run.genes.size() else UI.BORDER, 37, 10, 3))
		well.custom_minimum_size = Vector2(74, 74)
		if i < run.genes.size():
			well.add_child(PartIcon.new(Rules.part(run.genes[i]), 48.0))
			well.tooltip_text = UI.part_tooltip(Rules.part(run.genes[i]))
		wells.add_child(well)
	v.add_child(wells)
	for i in run.genes.size():
		var id: String = run.genes[i]
		var row := W.part_row(Rules.part(id), "for good" if i < run.genes_locked else "not fought yet", "", UI.MUTED, 40.0)
		if i >= run.genes_locked:
			var rel := UI.button("Release", false, 16)
			rel.pressed.connect(func() -> void:
				run.release(id)
				_rebuild())
			row.add_child(rel)
		v.add_child(row)
	if picked != "" and run.owned.has(picked) and not run.genes.has(picked):
		var gene := UI.button("Absorb %s into the genome" % Rules.part(picked).name, false, 17)
		gene.pressed.connect(func() -> void:
			run.absorb(picked)
			picked = ""
			_rebuild())
		v.add_child(gene)
	if run.genes.size() < slots:
		v.add_child(UI.wrap("A gene runs its part's ability from the core at half pace and cannot be cut off.", 15))
	return p


func _strain_row(arch: Dictionary, st: Dictionary) -> Control:
	var col: Color = UI.ARCH_COL[arch.id]
	var row := UI.hbox(10)
	var name_l := UI.strong(arch.name, 18, col)
	name_l.custom_minimum_size = Vector2(80, 0)
	name_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(name_l)
	var dots: Array = []
	for i in 5:
		dots.append(col if i < st.size else Color("2a2f3d"))
	var d := W.Dots.new(dots, -1, 6.0)
	d.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(d)
	var text := ""
	if st.tier > 0:
		text = arch.bonus[st.tier - 1]
		if st.tier == 1:
			text += "  [color=#%s](at 5: %s)[/color]" % [UI.MUTED.to_html(false), arch.bonus[1].to_lower()]
	else:
		text = "[color=#%s]%d more touching for: %s[/color]" % [UI.MUTED.to_html(false), 3 - int(st.size), arch.bonus[0].to_lower()]
	row.add_child(UI.rich(text, 15, UI.TEXT if st.tier > 0 else UI.MUTED))
	return row


var help_win: VBoxContainer


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	if Guide.showing() and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		Guide.close()
	elif is_instance_valid(help_win) and e.keycode in [KEY_ESCAPE, KEY_H]:
		W.close(help_win)
		help_win = null
	elif e.keycode == KEY_H:
		help_win = Guide.help(self)
	elif e.keycode == KEY_ESCAPE or e.keycode == KEY_C:
		main.go("day")
	else:
		return
	get_viewport().set_input_as_handled()


## Rings on the sockets and the links between sockets that touch.
class Rings extends Control:
	var screen: Control
	var hover := ""

	func _init(s: Control) -> void:
		screen = s
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _hit(at: Vector2) -> String:
		for s: String in Rules.STAGES[screen.run.stage].sockets:
			if screen.socket_at(s).distance_to(at) < 46.0:
				return s
		return ""

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			var h := _hit(e.position)
			if h != hover:
				hover = h
				queue_redraw()
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var h := _hit(e.position)
			if h != "":
				screen.click_socket(h)

	func _draw() -> void:
		var run: Run = screen.run
		var c: Dictionary = run.me
		var open: Array = Rules.STAGES[run.stage].sockets
		var font: Font = UI._font(600)
		# Links: who can eat from whom.
		var seen := {}
		for a: String in open:
			for b: String in c.touch[a]:
				if not open.has(b) or seen.has(b + a):
					continue
				seen[a + b] = true
				var live: bool = c.at.has(a) and c.at.has(b)
				draw_dashed_line(screen.socket_at(a), screen.socket_at(b), Color(0.93, 0.9, 0.8, 0.6 if live else 0.2), 3.0, 9.0, true, true)
		# Feeds that are actually connected, in the resource's colour.
		for res: String in Rules.RES_IDS:
			for l: Dictionary in c.flow[res].links:
				if l.from.at != l.to.at:
					draw_line(screen.socket_at(l.from.at), screen.socket_at(l.to.at), UI.INK, 10.0, true)
					draw_line(screen.socket_at(l.from.at), screen.socket_at(l.to.at), UI.RES_COL[res], 5.0, true)
		for s: String in open:
			var at: Vector2 = screen.socket_at(s)
			var on: bool = screen.active == s
			var col: Color = UI.GOLD if on else (Color.WHITE if hover == s else UI.BONE)
			var r := 30.0 if on else 27.0
			draw_circle(at, r + 5.0, UI.INK)
			draw_circle(at, r + 2.0, col)
			draw_circle(at, r - 2.0, UI.INK)
			draw_circle(at, r - 4.0, Color("2a3040") if c.at.has(s) else Color("1a1d27"))
			# The socket's name, on a small plate above it.
			var label: String = Rules.SOCKET_NAME[s]
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 22.0
			# Sockets along the belly carry their plate below, so plates never sit on the ring above.
			var low: bool = s == "core" or s == "front" or s == "hind"
			var plate := Rect2(at + Vector2(-w / 2.0, (r + 34.0) if low else (-r - 38.0)), Vector2(w, 28.0))
			draw_style_box(UI.box(Color("12141b"), UI.INK, 9, 0, 0), plate.grow(3.0))
			draw_style_box(UI.box(Color("12141b"), col, 7, 0, 2), plate)
			draw_string(font, plate.position + Vector2(0, 21), label, HORIZONTAL_ALIGNMENT_CENTER, w, 18, col if on else UI.TEXT)
			# What the part here makes (filled) and eats (ring).
			if c.at.has(s):
				var shown: Array = []
				for rule: Dictionary in c.rules:
					if rule.at != s or rule.part.get("gene", false):
						continue
					for kind: String in ["make", "eat"]:
						if rule.has(kind) and not shown.has([kind, rule[kind][0]]):
							shown.append([kind, rule[kind][0]])
				var x := -(shown.size() - 1) * 11.0
				for pair: Array in shown:
					var rc: Color = UI.RES_COL[pair[1]]
					var dot := at + Vector2(x, r + 18.0)
					draw_circle(dot, 10.0, UI.INK)
					if pair[0] == "make":
						draw_circle(dot, 7.0, rc)
					else:
						draw_circle(dot, 7.0, rc)
						draw_circle(dot, 3.6, UI.INK)
					x += 22.0
