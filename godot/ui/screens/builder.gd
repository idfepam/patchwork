extends Control
## Your creature: the body in the middle with a ring on every socket and lines between the
## sockets that touch, the reserve on the left, and what the build does on the right.

const STAND := Vector2(512, 770)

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
	var top := UI.panel(UI.PANEL, 12)
	var th := UI.hbox(16)
	top.add_child(th)
	th.add_child(UI.label("Your creature", 26))
	th.add_child(W.chip(Rules.STAGES[run.stage].name, UI.MUTED))
	if run.base != null:
		var used := run.grafts(run.sel)
		th.add_child(UI.label("Grafts this fight: %d of %d" % [used, run.graft_limit()], 17, UI.GOLD if used >= run.graft_limit() else UI.MUTED))
		th.add_child(UI.label("Your parts are grown in until your next life stage.", 15, UI.MUTED))
	else:
		th.add_child(UI.label("A new life stage: everything is loose, arrange freely until you fight.", 15, UI.GOLD))
	th.add_child(UI.spacer())
	var back := UI.button("Back to the day  [Esc]", true)
	back.pressed.connect(func() -> void: main.go("day"))
	th.add_child(back)
	root.add_child(top)
	var mid := UI.hbox(12)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	mid.add_child(_reserve())
	mid.add_child(_centre())
	mid.add_child(_info())


# ---------- left: the reserve ----------

func _reserve() -> Control:
	var p := UI.panel()
	p.custom_minimum_size = Vector2(400, 0)
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.heading("Reserve"))
	var on: Array = run.sel.values() + run.genes
	var spare: Array = run.owned.keys().filter(func(id: String) -> bool: return not on.has(id))
	if spare.is_empty():
		v.add_child(UI.wrap("Nothing in reserve. Parts you win that have no free socket wait here.", 15))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UI.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	v.add_child(scroll)
	for group: Array in [["Heads", ["head"]], ["Bodies", ["core"]], ["Limbs", ["front", "hind"]], ["Tails", ["tail"]], ["Backs", ["back"]]]:
		var ids: Array = spare.filter(func(id: String) -> bool: return group[1].has(Rules.part(id).home))
		if ids.is_empty():
			continue
		list.add_child(UI.label(group[0], 14, UI.MUTED))
		for id: String in ids:
			var part: Dictionary = Rules.part(id)
			var fit: bool = active != "" and Rules.fits(part, active)
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 62)
			var border := UI.GOLD if picked == id else (Color(UI.GOLD, 0.55) if fit else UI.BORDER)
			b.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, border, 6, 6, 2 if picked == id or fit else 1))
			b.add_theme_stylebox_override("hover", UI.box(UI.PANEL2.lightened(0.07), UI.GOLD if fit else UI.MUTED, 6, 6, 2 if fit else 1))
			var row := W.part_row(part, "", "Lv %d" % run.level_of_part(id) if run.level_of_part(id) > 1 else "", UI.GOLD)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for ch in row.get_children():
				if ch is Control:
					ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(UI.fill(row))
			row.offset_left = 8
			row.offset_right = -8
			b.tooltip_text = UI.part_tooltip(part)
			b.pressed.connect(func() -> void: _on_reserve(id))
			list.add_child(b)
	v.add_child(UI.wrap("Click a part to put it on. Parts that fit the selected socket are outlined in gold.", 14))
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
	centre = UI.panel(Color("14161c"), 0)
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.clip_contents = true
	var holder := Control.new()
	centre.add_child(holder)
	view = CreatureView.new()
	view.position = STAND
	# Small life stages are shown larger, so the sockets are never crowded.
	view_scale = 4.4 / lerpf(CreatureArt.A.size[run.stage], 1.0, 0.35)
	view.scale = Vector2(view_scale, view_scale)
	holder.add_child(view)
	view.show_creature(run.me)
	var rings := Rings.new(self)
	holder.add_child(UI.fill(rings))
	if run.note != "":
		var note := UI.panel(UI.PANEL2, 12, UI.GOLD)
		note.add_child(UI.rich(run.note, 16))
		note.position = Vector2(30, 24)
		note.size = Vector2(960, 0)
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

func _info() -> Control:
	var p := UI.panel()
	p.custom_minimum_size = Vector2(440, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var v := UI.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var c: Dictionary = run.me
	# The selected socket.
	if active != "":
		v.add_child(UI.heading(Rules.SOCKET_NAME[active] + " socket"))
		if c.at.has(active):
			var part: Dictionary = c.at[active]
			var id: String = part.id
			v.add_child(W.part_row(Rules.part(id), "", "Lv %d" % run.level_of_part(id), UI.GOLD, 54.0))
			v.add_child(UI.rich(UI.part_lines(part), 16))
			for kd: String in part.kinds:
				var kg: Dictionary = Rules.KINGDOM_BY_ID[kd]
				v.add_child(UI.rich("[color=#%s]%s · %s:[/color] %s" % [UI.KIN_COL[kd].to_html(false), kd, kg["trait"], kg.text], 14, UI.MUTED))
			if active != "core":
				v.add_child(UI.label("Part health %d%s" % [int(c.limb.get(active, 0.0)), "  ·  wounded" if run.wounds.has(id) else ""], 15, UI.BAD if run.wounds.has(id) else UI.MUTED))
			var row := UI.hbox(8)
			if active != "core":
				var off := UI.button("Take off", false, 16)
				off.pressed.connect(func() -> void:
					run.place_part(id, active)
					_rebuild())
				row.add_child(off)
				var gene := UI.button("Absorb into genome", false, 16)
				gene.tooltip_text = "Gone as a part. Its ability keeps running from the core at half pace, where nothing can cut it off. Permanent once you have fought with it."
				gene.pressed.connect(func() -> void:
					run.absorb(id)
					_rebuild())
				row.add_child(gene)
			if Rules.STAGES[run.stage].get("apex", false):
				var ap := UI.button("Apex part" if c.apex != active else "Apex part ✓", false, 16)
				ap.tooltip_text = "Your apex part's ability fires twice."
				ap.pressed.connect(func() -> void:
					run.set_apex(active)
					_rebuild())
				row.add_child(ap)
			v.add_child(row)
		else:
			v.add_child(UI.wrap("Empty. Click a part in your reserve that grows here.", 15))
	elif picked == "":
		v.add_child(UI.wrap("Click a ring on the body to select a socket.", 15))
	# Totals.
	v.add_child(UI.heading("Stats"))
	var s: Dictionary = c.stats
	v.add_child(UI.rich("[b]%d[/b] health   [b]%d[/b] attack   [b]%s[/b] attacks a second\n[b]%d[/b] armor   [b]%d%%[/b] dodge   [b]%d%%[/b] crit   every socket holds [b]%d[/b]" % [int(s.hp), int(s.atk), Rules.num(snappedf(s.spd, 0.01)), int(s.armor), int(s.dodge), int(s.crit), int(s.cap)], 16, UI.MUTED))
	# Feeding.
	v.add_child(UI.heading("Feeding"))
	var any := false
	for res: String in Rules.RES_IDS:
		var f: Dictionary = c.flow[res]
		if f.status == "none":
			continue
		any = true
		var good: bool = f.status == "balanced"
		var line := UI.hbox(8)
		line.add_child(Icons.rect(res, 20, UI.RES_COL[res]))
		var words := "[b]%s[/b]: %s\n[color=#%s]makes %s a second, eats %s[/color]" % [Rules.RES[res], UI.FLOW_TEXT[f.status], UI.MUTED.to_html(false), Rules.num(snappedf(f.makes, 0.1)), Rules.num(snappedf(f.eats, 0.1))]
		for r: Dictionary in f.orphans:
			words += "\n[color=#%s]%s: nothing in reach eats its %s[/color]" % [UI.BAD.to_html(false), r.part.name, Rules.RES[res]]
		for r: Dictionary in f.hungry:
			words += "\n[color=#%s]%s: no %s in reach[/color]" % [UI.BAD.to_html(false), r.part.name, Rules.RES[res]]
		line.add_child(UI.rich(words, 15, UI.TEXT if good else UI.MUTED))
		v.add_child(line)
	if not any:
		v.add_child(UI.wrap("Nothing is made or eaten yet. A part eats only from its own socket and the sockets it touches.", 15))
	# Genome.
	var slots := Rules.gene_slots(run.stage, run.quirk)
	v.add_child(UI.heading("Genome  ·  %d of %d" % [run.genes.size(), slots]))
	for i in run.genes.size():
		var id: String = run.genes[i]
		var row := W.part_row(Rules.part(id), "for good" if i < run.genes_locked else "not fought yet", "", UI.MUTED, 40.0)
		if i >= run.genes_locked:
			var rel := UI.button("Release", false, 14)
			rel.pressed.connect(func() -> void:
				run.release(id)
				_rebuild())
			row.add_child(rel)
		v.add_child(row)
	if picked != "" and run.owned.has(picked) and not run.genes.has(picked):
		var gene := UI.button("Absorb %s into the genome" % Rules.part(picked).name, false, 16)
		gene.pressed.connect(func() -> void:
			run.absorb(picked)
			picked = ""
			_rebuild())
		v.add_child(gene)
	if run.genes.size() < slots:
		v.add_child(UI.wrap("A gene runs its part's ability from the core at half pace and cannot be cut off.", 14))
	return p


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or e.keycode == KEY_C):
		main.go("day")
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
		var font := get_theme_default_font()
		# Links: who can eat from whom.
		var seen := {}
		for a: String in open:
			for b: String in c.touch[a]:
				if not open.has(b) or seen.has(b + a):
					continue
				seen[a + b] = true
				var live: bool = c.at.has(a) and c.at.has(b)
				draw_dashed_line(screen.socket_at(a), screen.socket_at(b), Color(1, 1, 1, 0.30 if live else 0.10), 2.0, 8.0, true, true)
		# Feeds that are actually connected, in the resource's colour.
		for res: String in Rules.RES_IDS:
			for l: Dictionary in c.flow[res].links:
				if l.from.at != l.to.at:
					draw_line(screen.socket_at(l.from.at), screen.socket_at(l.to.at), Color(UI.RES_COL[res], 0.75), 4.0, true)
		for s: String in open:
			var at: Vector2 = screen.socket_at(s)
			var on: bool = screen.active == s
			var col: Color = UI.GOLD if on else (Color.WHITE if hover == s else Color(1, 1, 1, 0.55))
			draw_arc(at, 30.0, 0.0, TAU, 48, Color(0, 0, 0, 0.5), 7.0, true)
			draw_arc(at, 30.0, 0.0, TAU, 48, col, 3.5 if on else 2.5, true)
			var label: String = Rules.SOCKET_NAME[s]
			draw_string_outline(font, at + Vector2(-60, -40), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, 6, Color(0, 0, 0, 0.7))
			draw_string(font, at + Vector2(-60, -40), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, col)
			# What the part here makes (filled) and eats (ring).
			if c.at.has(s):
				var x := -22.0
				var shown := {}
				for r: Dictionary in c.rules:
					if r.at != s or r.part.get("gene", false):
						continue
					for kind: String in ["make", "eat"]:
						if r.has(kind) and not shown.has(kind + r[kind][0]):
							shown[kind + r[kind][0]] = true
							var rc: Color = UI.RES_COL[r[kind][0]]
							var dot := at + Vector2(x, 44)
							draw_circle(dot, 9.0, Color(0, 0, 0, 0.6))
							if kind == "make":
								draw_circle(dot, 7.0, rc)
							else:
								draw_arc(dot, 6.0, 0.0, TAU, 20, rc, 2.5, true)
							x += 22.0
