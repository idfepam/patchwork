extends Control
## The day: the habitat map in the middle, the den's actions on the left, your creature and the
## night's fight on the right. Windows open over it for a place, an offer of parts, nursing,
## splicing and the night's rival.

var main: Control
var run: Run
var map: MapView
var tip: Control
var win: VBoxContainer       # the window that is open, if any
var win_kind := ""
var goal := ""
var splice_a := ""
var splice_b := ""


func setup(m: Control, _with: Dictionary) -> void:
	main = m
	run = m.run
	_rebuild()


func _rebuild() -> void:
	for ch in get_children():
		ch.queue_free()
	win = null
	win_kind = ""
	tip = null
	var bg := ColorRect.new()
	bg.color = UI.BG
	add_child(UI.fill(bg))
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(UI.fill(margin))
	var root := UI.vbox(10)
	margin.add_child(root)
	root.add_child(_top_bar())
	root.add_child(_event_banner())
	var mid := UI.hbox(12)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	mid.add_child(_left())
	map = MapView.new()
	map.run = run
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.place_chosen.connect(_on_place)
	map.place_hovered.connect(_on_hover)
	mid.add_child(map)
	mid.add_child(_right())
	if not run.offer.is_empty():
		_offer_window()
	else:
		Guide.tip(self, "day")


# ---------- the bars ----------

func _top_bar() -> Control:
	var p := UI.panel(UI.PANEL, 10, UI.INK)
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.INK, 10, 12, 3))
	var h := UI.hbox(20)
	p.add_child(h)
	h.add_child(UI.strong("Day %d of %d" % [run.rank + 1, run.nights()], 30, UI.CREAM))
	var cols: Array = []
	for i in run.nights():
		if i < run.results.size() and run.results[i] != null:
			cols.append(UI.GOOD if run.results[i] else UI.BAD)
		else:
			cols.append(UI.GOLD if i == run.rank else Color("3a3f4d"))
	var nights := W.Dots.new(cols, run.rank, 10.0)
	nights.tooltip_text = "Nights: green won, red lost, gold tonight"
	nights.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(nights)
	var tags := UI.hbox(8)
	tags.add_child(W.chip(Rules.STAGES[run.stage].name, UI.MUTED))
	if run.habitat != null:
		tags.add_child(W.chip(Rules.HABITAT_BY_ID[run.habitat].name, UI.BONE))
	h.add_child(tags)
	h.add_child(UI.spacer())
	var help := UI.button("Help  [H]", false, 15)
	help.pressed.connect(func() -> void:
		if win == null:
			_on_hover("")
			win = Guide.help(self)
			win_kind = "help")
	h.add_child(help)
	var menu := UI.button("Menu  [Esc]", false, 15)
	menu.pressed.connect(func() -> void:
		if win == null:
			_pause_window())
	h.add_child(menu)
	var seed_l := UI.label("Seed " + Rng.seed_text(run.seed_value), 15, UI.MUTED)
	h.add_child(seed_l)
	var lives := UI.hbox(4)
	for i in Run.START_LIVES:
		lives.add_child(Icons.rect("heart", 28, UI.BAD if i < run.lives else Color("3a3f4d")))
	lives.tooltip_text = "Lives: three lost nights end the run"
	h.add_child(lives)
	var food := UI.hbox(6)
	food.add_child(Icons.rect("food", 30, UI.GOLD))
	food.add_child(UI.strong("%d food" % int(run.food), 26, UI.GOLD))
	food.tooltip_text = "Food pays for what you do at your den. Travelling costs moves, not food."
	h.add_child(food)
	var moves := UI.hbox(4)
	for i in int(Rules.D.moves):
		moves.add_child(Icons.rect("prey", 24, UI.TEXT if i < run.moves else Color("3a3f4d")))
	moves.add_child(UI.spacer(false, Vector2(6, 0)))
	moves.add_child(UI.label("%d moves" % run.moves, 20, UI.TEXT if run.moves > 0 else UI.MUTED))
	moves.tooltip_text = "Every step on the map costs one move. Everyone gets four a day."
	h.add_child(moves)
	return p


func _event_banner() -> Control:
	var p := UI.panel()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL2, UI.INK, 8, 10, 2))
	var h := UI.hbox(10)
	p.add_child(h)
	var ev: Dictionary = run.today
	h.add_child(Icons.rect("event_" + ev.id if Icons.cut().has("event_" + ev.id) else "sun", 26, UI.GOLD))
	h.add_child(UI.rich("[b]%s:[/b] %s" % [ev.name, ev.text], 18))
	if run.habitat != null:
		var hab: Dictionary = Rules.HABITAT_BY_ID[run.habitat]
		var r := UI.rich("[right][b]%s:[/b] %s · %s[/right]" % [hab.name, hab.text, Gen.land_of(run.habitat).text], 17, UI.MUTED)
		h.add_child(r)
	else:
		h.add_child(UI.rich("[right][b]The nest:[/b] %s[/right]" % Gen.land_of(null).text, 17, UI.MUTED))
	return p


# ---------- left: the den ----------

## One thing to do at the den: a picture, what it costs, what it does.
func _action(icon: String, title: String, sub: String, enabled: bool, cb: Callable, icon_col: Color = UI.BONE) -> Button:
	var b := UI.button("")
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(0, 92)
	b.pressed.connect(cb)
	b.set_meta("label", title)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 12)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(UI.fill(m))
	var h := UI.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	h.add_child(Icons.rect(icon, 48, icon_col))
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UI.strong(title, 19))
	var sl := UI.wrap(sub, 14)
	sl.max_lines_visible = 2
	v.add_child(sl)
	h.add_child(v)
	if not enabled:
		h.modulate = Color(1, 1, 1, 0.55)
	return b


func _left() -> Control:
	var p := UI.frame(16)
	p.custom_minimum_size = Vector2(370, 0)
	var v := UI.vbox(10)
	p.add_child(v)
	v.add_child(UI.heading("At your den"))
	var hurt: Array = run.wounds.map(func(id: String) -> String: return Rules.part(id).name)
	v.add_child(_action("mend", "Mend  ·  %d food" % int(Run.COST.mend), ("Wounded: %s" % ", ".join(hurt)) if not hurt.is_empty() else "No wounds to mend.",
		not hurt.is_empty() and run.food >= Run.COST.mend, func() -> void:
			run.mend()
			_rebuild()))
	var can_nurse := not run.nurseable().is_empty()
	v.add_child(_action("nurse", "Nurse  ·  %d food" % int(run.nurse_cost()), "Give one part +1 growth. Each part once a day." if can_nurse else "Nothing left to nurse today.",
		can_nurse and run.food >= run.nurse_cost(), _nurse_window))
	var can_splice := _splice_pairs()
	v.add_child(_action("splice", "Splice  ·  %d food" % int(Run.COST.splice), "Fuse two parts: the body of one, the ability of the other." if can_splice else "You need two plain parts, one with an ability.",
		can_splice and run.food >= Run.COST.splice, _splice_window))
	if not run.remains_left().is_empty():
		v.add_child(_action("remains", "The rival's remains  ·  %d food" % int(Run.COST.remains), "Keep one part of the rival you beat last night.", run.food >= Run.COST.remains, func() -> void:
			run.visit_remains()
			_rebuild()))
	if run.today.has("trader") and not run.trader_used:
		v.add_child(_action("trader", "Wandering trader  ·  %d food" % int(run.today.trader), "One of three parts you do not have.", run.food >= run.today.trader and not run.trader_stock().is_empty(), func() -> void:
			run.visit_trader()
			_rebuild()))
	v.add_child(_action("creature", "Your creature  [C]", "Move parts between sockets, your reserve and your genome.", true, func() -> void: main.go("builder"), UI.GOLD))
	v.add_child(UI.spacer())
	if run.spoils != "":
		var box := UI.panel()
		box.add_theme_stylebox_override("panel", UI.box(UI.PANEL2, UI.BORDER, 8, 12))
		var bv := UI.vbox(4)
		box.add_child(bv)
		bv.add_child(UI.heading("On the map"))
		bv.add_child(UI.rich(run.spoils, 16))
		v.add_child(box)
	var hint := ""
	if run.hunt_over:
		hint = "You were beaten and cannot travel again today."
	elif run.moves <= 0:
		hint = "No moves left today. Finish at your den, then fight."
	elif run.at == "den" and run.visited.is_empty():
		hint = "Click a glowing place to look at it. Hunting wild creatures is how you get parts: you keep what you cut off."
	if hint != "":
		v.add_child(UI.wrap(hint, 16, UI.GOLD))
	return p


func _splice_pairs() -> bool:
	var ids := run.spliceable()
	for a: String in ids:
		for b: String in ids:
			if Rules.can_splice(Rules.part(a), Rules.part(b)):
				return true
	return false


# ---------- right: your creature ----------

func _right() -> Control:
	var p := UI.frame(16)
	p.custom_minimum_size = Vector2(450, 0)
	var v := UI.vbox(8)
	p.add_child(v)
	var c: Dictionary = run.me
	var head := UI.hbox()
	head.add_child(UI.strong(Rules.name_of(c), 28, UI.CREAM))
	head.add_child(UI.spacer())
	if run.quirk != null:
		var q := W.chip(Rules.QUIRK_BY_ID[run.quirk].name, UI.GOLD)
		q.tooltip_text = "Your egg's quirk: " + Rules.QUIRK_BY_ID[run.quirk].text
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		head.add_child(q)
	v.add_child(head)
	v.add_child(W.creature_stage(c, Vector2(404, 250), "", null, run.wound_limb()))
	v.add_child(UI.rich("[b]%d[/b] health  ·  [b]%d[/b] attack  ·  [b]%s[/b] attacks a second" % [int(c.stats.hp), int(c.stats.atk), Rules.num(snappedf(c.stats.spd, 0.01))], 17, UI.MUTED))
	var table := UI.vbox(2)
	v.add_child(table)
	for s: String in Rules.SOCKET_IDS:
		if not run.is_open(s):
			continue
		var slab := PanelContainer.new()
		var sb := UI.box(UI.PANEL2, Color(UI.BORDER, 0.6), 5, 0)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		slab.add_theme_stylebox_override("panel", sb)
		var row := UI.hbox(10)
		slab.add_child(row)
		var part: Dictionary = c.at.get(s, {})
		if part.is_empty():
			row.add_child(Icons.rect("socket_" + s, 34, Color("5a6070")))
		else:
			row.add_child(PartIcon.new(part, 34.0))
		var sl := UI.label(Rules.SOCKET_NAME[s], 16, UI.MUTED)
		sl.custom_minimum_size = Vector2(58, 0)
		row.add_child(sl)
		if not part.is_empty():
			var nl := UI.label(part.name + ("  (apex)" if c.apex == s else ""), 17)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(nl)
			if run.wounds.has(part.id):
				row.add_child(W.chip("wounded", UI.BAD))
			row.add_child(W.Pips.new(run.level_of_part(part.id), 5.0))
			slab.tooltip_text = UI.part_tooltip(part)
		else:
			row.add_child(UI.label("empty", 17, Color("5a6070")))
		table.add_child(slab)
	var strain_bits: PackedStringArray = []
	for arch: Dictionary in Rules.ARCHETYPES:
		var st: Dictionary = c.strain[arch.id]
		if st.tier > 0:
			strain_bits.append("[color=#%s][b]%s %d[/b][/color]" % [UI.ARCH_COL[arch.id].to_html(false), arch.name, int(st.size)])
	if not strain_bits.is_empty():
		v.add_child(UI.rich("Strains: " + "  ·  ".join(strain_bits), 16, UI.MUTED))
	if not c.genes.is_empty():
		v.add_child(UI.wrap("Genes: " + ", ".join(c.genes.map(func(g: Dictionary) -> String: return g.name.trim_suffix(" gene"))), 15))
	for res: String in Rules.RES_IDS:
		var f: Dictionary = c.flow[res]
		if f.status == "none":
			continue
		var bad: bool = not (f.status == "balanced" or f.status == "surplus")
		var line := UI.hbox(8)
		line.add_child(Icons.rect(res, 20, UI.RES_COL[res]))
		var words := UI.rich("[color=#%s]%s:[/color] %s" % [UI.RES_COL[res].to_html(false), Rules.RES[res], UI.FLOW_TEXT[f.status]], 16, UI.BAD if bad else UI.TEXT)
		line.add_child(words)
		v.add_child(line)
	v.add_child(UI.spacer())
	var fight := UI.button("Night %d: fight  [Space]" % (run.rank + 1), true, 26)
	fight.custom_minimum_size = Vector2(0, 68)
	fight.pressed.connect(_night_window)
	v.add_child(fight)
	if run.moves > 0 and not run.hunt_over:
		v.add_child(UI.wrap("The day ends when you fight. You still have %d move%s." % [run.moves, "" if run.moves == 1 else "s"], 15))
	return p


# ---------- the map ----------

func _on_hover(id: String) -> void:
	if tip != null:
		tip.queue_free()
		tip = null
	if id == "" or win != null:
		return
	var v := UI.vbox(6)
	if id == "den":
		v.add_child(UI.strong("Your den", 24, UI.CREAM))
		v.add_child(UI.wrap("Walking back costs a move." if run.at != "den" else "You are here.", 16))
	else:
		var p: Dictionary = run.place_of(id)
		if not run.in_sight(id):
			v.add_child(UI.strong("Unknown", 24, UI.CREAM))
			v.add_child(UI.wrap("You see what a place holds once you stand next to it.", 16))
		else:
			v.add_child(UI.strong(run.place_name(p), 24, UI.CREAM))
			v.add_child(UI.label("●  " + run.dist_of(p), 15, UI.MUTED))
			if p.has("pack"):
				var cb := CreatureBox.new()
				cb.custom_minimum_size = Vector2(250, 150)
				v.add_child(cb)
				cb.show_creature(p.pack[0], {}, true)
				v.add_child(UI.strong(run.pack_title(p.pack), 19))
				for part: Dictionary in _pack_parts(p.pack).slice(0, 6):
					v.add_child(_spoil_line(part, p.kind == "rival"))
			elif p.has("parts"):
				for pid: String in p.parts:
					v.add_child(UI.label(Rules.part(pid).name, 16, UI.TEXT if not run.taken().has(pid) else UI.MUTED))
			elif p.kind == "rest":
				v.add_child(UI.wrap("Rest here and your wounds heal.", 16))
			if run.visited.has(id):
				v.add_child(UI.label("You have been here today.", 15, UI.MUTED))
			elif run.can_go(id):
				v.add_child(UI.label("1 move · click to look closer", 16, UI.GOLD))
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	tip = holder
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Kit.tooltip())
	panel.add_child(v)
	panel.custom_minimum_size = Vector2(290, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(panel)
	var at := map.global_position + map.pos_of(id)
	panel.reset_size()
	var right_side := at.x + 60.0 + 300.0 < map.global_position.x + map.size.x
	var x := at.x + 62.0 if right_side else at.x - 62.0 - panel.size.x
	var y := clampf(at.y - 70.0, 130.0, 1080.0 - panel.size.y - 30.0)
	panel.position = Vector2(x, y)
	# The pointer toward the place.
	var dir := -1.0 if right_side else 1.0
	var edge := Vector2(x if right_side else x + panel.size.x, clampf(at.y, y + 24.0, y + panel.size.y - 24.0))
	for layer: Array in [[UI.BONE, 14.0, 0.0], [Color("12141b"), 10.0, -3.0]]:
		var tri := Polygon2D.new()
		var reach: float = layer[1]
		var inset: float = layer[2]
		tri.polygon = PackedVector2Array([edge + Vector2(-dir * inset, -reach), edge + Vector2(dir * reach, 0), edge + Vector2(-dir * inset, reach)])
		tri.color = layer[0]
		holder.add_child(tri)


func _pack_parts(pack: Array) -> Array:
	var out: Array = []
	for c: Dictionary in pack:
		for s: String in Rules.OUTER:
			if c.at.has(s):
				out.append(c.at[s])
	return out


func _spoil_line(part: Dictionary, held: bool) -> Control:
	var what := run.spoil_of(part.id)
	var col: Color = {"new": UI.GOOD, "grow": UI.GOLD, "have": UI.MUTED, "used": UI.MUTED}[what]
	var row := UI.hbox(8)
	var l := UI.label(part.name, 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if not held:
		row.add_child(W.chip(Run.SPOIL[what], col))
	return row


func _on_place(id: String) -> void:
	if win != null:
		return
	if id == "den":
		if run.can_go("den"):
			run.walk_to("den")
			_rebuild()
		return
	if not run.in_sight(id):
		return
	_place_window(id)


func _close() -> void:
	if win != null:
		W.close(win)
	win = null
	win_kind = ""


func _place_window(id: String) -> void:
	_on_hover("")
	goal = id
	var p: Dictionary = run.place_of(id)
	win = W.window(self, "", 1260.0)
	win_kind = "place"
	Guide.tip(self, "place")
	var h := UI.hbox(26)
	win.add_child(h)
	var left := UI.vbox(10)
	h.add_child(left)
	var right := UI.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(UI.strong(run.place_name(p), 42, UI.CREAM))
	var pack: Array = p.get("pack", [])
	var held: bool = p.kind == "rival"
	var who := ""
	if not pack.is_empty():
		who = " · " + (("held by " + Rules.name_of(pack[0])) if held else ", ".join(pack.map(func(c: Dictionary) -> String: return "%s (%s)" % [Rules.name_of(c), Run.WILD_NAME[c.wild].trim_prefix("Wild · ")])))
	right.add_child(UI.wrap(run.dist_of(p) + who, 20, UI.TEXT))
	if not pack.is_empty():
		var frame := UI.stage(4)
		var fv := UI.vbox(0)
		frame.add_child(fv)
		var scene := Control.new()
		scene.custom_minimum_size = Vector2(520, 400)
		scene.clip_contents = true
		fv.add_child(scene)
		scene.add_child(UI.fill(W.Backdrop.new("ground", run.habitat)))
		var row := UI.hbox(0)
		scene.add_child(UI.fill(row))
		for c: Dictionary in pack:
			var cb := CreatureBox.new()
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.fit = 0.86 if pack.size() == 1 else 1.0
			row.add_child(cb)
			cb.show_creature(c, {}, true)
		var first: Dictionary = pack[0]
		var stats := UI.rich("[b]%d[/b] health  ·  [b]%d[/b] attack  ·  [b]%s[/b] attacks a second%s" % [int(first.stats.hp), int(first.stats.atk), Rules.num(snappedf(first.stats.spd, 0.01)), "\nThe first of %d, fought one after another with no rest." % pack.size() if pack.size() > 1 else ""], 18, UI.MUTED)
		var sm := MarginContainer.new()
		sm.add_theme_constant_override("margin_left", 14)
		sm.add_theme_constant_override("margin_top", 10)
		sm.add_theme_constant_override("margin_bottom", 8)
		sm.add_child(stats)
		fv.add_child(sm)
		left.add_child(frame)
		if held:
			right.add_child(UI.wrap("Another player's creature holds this ground. Beat it and you take one of its parts, already grown. Lose and your day's travel is over.", 17, UI.TEXT))
		elif p.kind == "elder":
			right.add_child(UI.wrap("Full-grown and well put together. What you cut off an elder comes already grown.", 17, UI.TEXT))
		else:
			right.add_child(UI.wrap("You keep every part you cut off. A part you already wear grows instead.", 17, UI.TEXT))
		right.add_child(UI.heading("Its parts" if pack.size() == 1 else "Their parts"))
		var list := UI.vbox(6)
		for part: Dictionary in (pack[0].at.values() if held else _pack_parts(pack)):
			var what := run.spoil_of(part.id)
			var col: Color = {"new": UI.GOOD, "grow": UI.GOLD, "have": UI.MUTED, "used": UI.MUTED}[what]
			list.add_child(W.part_slab(part, "", Run.SPOIL[what] if not held else ("new" if what == "new" else ""), col, 40.0))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, mini(250, 64 * list.get_child_count()))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		right.add_child(scroll)
		right.add_child(UI.heading("Aim your hits at"))
		right.add_child(_aim_row(pack[0]))
	elif p.kind == "rest":
		left.add_child(_big_icon("rest", MapView.KIND_COL.rest))
		right.add_child(UI.wrap("A shelter. Rest here and every wounded part is whole again, at no cost in food.", 18, UI.TEXT))
		if not run.wounds.is_empty():
			right.add_child(UI.wrap("Wounded now: " + ", ".join(run.wounds.map(func(w: String) -> String: return Rules.part(w).name)), 17, UI.BAD))
	else:
		var gold: bool = p.get("surprise") == "golden"
		left.add_child(_big_icon("golden" if gold else "carcass", UI.GOLD if gold else MapView.KIND_COL.carcass))
		var keep: int = 2 if gold else int(run.today.get("carcass", 1.0))
		right.add_child(UI.wrap("No fight. Keep %s of what is left here%s." % ["1 part" if keep == 1 else "%d parts" % keep, ", already grown" if gold else ""], 18, UI.TEXT))
		for pid: String in p.get("parts", []):
			var part: Dictionary = Rules.part(pid)
			right.add_child(W.part_slab(part, "", "you have it" if run.taken().has(pid) else "new", UI.MUTED if run.taken().has(pid) else UI.GOOD, 40.0))
	right.add_child(UI.spacer())
	var buttons := UI.hbox(14)
	var go := UI.button("%s  ·  1 move" % Run.GO[p.kind], true, 26)
	go.custom_minimum_size = Vector2(360, 64)
	go.disabled = not run.can_go(id)
	go.pressed.connect(func() -> void: _go(id))
	buttons.add_child(go)
	var back := UI.button("Back  [Esc]", false, 20)
	back.custom_minimum_size = Vector2(170, 64)
	back.pressed.connect(_close)
	buttons.add_child(back)
	if go.disabled:
		var why := "You have been here today." if run.visited.has(id) else ("No moves left." if run.moves <= 0 else ("You cannot travel again today." if run.hunt_over else "Too far: no path from where you stand."))
		buttons.add_child(UI.label(why, 16, UI.MUTED))
	right.add_child(buttons)


func _big_icon(icon: String, col: Color) -> Control:
	var frame := UI.stage(4)
	var scene := Control.new()
	scene.custom_minimum_size = Vector2(420, 360)
	scene.clip_contents = true
	frame.add_child(scene)
	scene.add_child(UI.fill(W.Backdrop.new("ground", run.habitat)))
	var centre := CenterContainer.new()
	scene.add_child(UI.fill(centre))
	centre.add_child(Icons.rect(icon, 220, col))
	return frame


func _aim_row(foe: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	var options: Array = ["auto"] + Rules.OUTER.filter(func(s: String) -> bool: return foe.limb.get(s, 0.0) > 0)
	for a: String in options:
		var b := UI.button("Auto" if a == "auto" else "%s" % foe.at[a].name, false, 17)
		UI.choose(b, run.aim == a)
		b.tooltip_text = "Strike the part that takes part in the most feeding." if a == "auto" else "Every hit of yours wounds this part until it is cut off."
		b.pressed.connect(func() -> void:
			run.set_aim(a)
			var kind := win_kind
			_close()
			if kind == "night":
				_night_window()
			else:
				_place_window(goal))
		row.add_child(b)
	return row


func _go(id: String) -> void:
	var p: Dictionary = run.place_of(id)
	if not run.can_go(id):
		return
	if p.has("pack"):
		var me: Dictionary = run.me
		var from := run.wound_limb()
		var h := run.start_hunt(id)
		main.go("battle", {"mode": "hunt", "place": id, "h": h, "me": me, "from": from})
	else:
		run.walk_to(id)
		_rebuild()


# ---------- windows ----------

func _offer_window() -> void:
	win = W.window(self, run.offer_title, 0.0)
	win_kind = "offer"
	Guide.tip(self, "offer")
	var row := UI.hbox(16)
	win.add_child(row)
	for part: Dictionary in run.offer:
		var card := W.part_card(part, 2 if run.offer_grown else 1)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var body: VBoxContainer = card.get_meta("body")
		body.add_child(UI.spacer())
		body.add_child(W.rule())
		var to: Variant = run.free_socket(part)
		body.add_child(UI.label(("Goes on your %s." % Rules.SOCKET_NAME[to].to_lower()) if to != null else "Goes to your reserve.", 16, UI.MUTED))
		var take := UI.button("Take", true, 20)
		take.custom_minimum_size = Vector2(0, 50)
		take.pressed.connect(func() -> void:
			run.pick(part.id)
			_rebuild())
		body.add_child(take)
		row.add_child(card)
	win.add_child(W.rule())
	var leave := UI.button("Leave the rest", false, 18)
	leave.custom_minimum_size = Vector2(0, 48)
	leave.pressed.connect(func() -> void:
		run.leave_offer()
		_rebuild())
	var foot := UI.hbox()
	foot.add_child(UI.label("Keep %d." % run.keep_left, 18, UI.TEXT))
	foot.add_child(UI.spacer())
	foot.add_child(leave)
	win.add_child(foot)


func _nurse_window() -> void:
	win = W.window(self, "Nurse a part", 880.0, true)
	win_kind = "nurse"
	Guide.tip(self, "nurse")
	win.add_child(UI.wrap("+1 growth, each part once a day (level 2 at %d growth, level 3 at %d: what a part makes and does grows with its level)." % [int(Rules.D.level_at[0]), int(Rules.D.level_at[1])], 17, UI.TEXT))
	var list := UI.vbox(6)
	win.add_child(list)
	for id: String in run.nurseable():
		var part: Dictionary = Rules.part(id)
		var g: float = run.growth.get(id, 0.0)
		var lvl := run.level_of_part(id)
		var next: float = Rules.D.level_at[lvl - 1] - (1.0 if run.quirk == "quick" else 0.0)
		var slab := PanelContainer.new()
		slab.add_theme_stylebox_override("panel", UI.box(UI.PANEL2, UI.BORDER, 8, 10))
		var row := UI.hbox(16)
		slab.add_child(row)
		row.add_child(PartIcon.new(part, 54.0))
		var words := UI.vbox(0)
		words.custom_minimum_size = Vector2(290, 0)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var top := UI.hbox(12)
		top.add_child(UI.strong(part.name, 21))
		top.add_child(W.Pips.new(lvl, 5.5))
		words.add_child(top)
		words.add_child(UI.label("Level %d · growth %d of %d%s" % [lvl, int(g), int(next), " · in your genome" if run.genes.has(id) else ""], 16, UI.MUTED))
		row.add_child(words)
		row.add_child(W.bar(g, next, UI.GOLD, Vector2(40.0 * next, 22), int(next)))
		row.add_child(UI.spacer())
		var b := UI.button("Nurse  ·  %d food" % int(run.nurse_cost()), true, 18)
		b.custom_minimum_size = Vector2(170, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			run.nurse(id)
			_rebuild())
		row.add_child(b)
		list.add_child(slab)
	var back := UI.button("Back  [Esc]", false, 20)
	back.custom_minimum_size = Vector2(0, 54)
	back.pressed.connect(_close)
	win.add_child(back)


func _splice_window() -> void:
	win = W.window(self, "Splice two parts", 1220.0, true)
	win_kind = "splice"
	Guide.tip(self, "splice")
	win.add_child(UI.wrap("The hybrid keeps the first part's body (where it grows, its stats, its look) and the second part's ability, and has both kingdoms' traits. Both parts are used up.", 17, UI.TEXT))
	win.add_child(W.rule())
	var h := UI.hbox(22)
	win.add_child(h)
	for side in 2:
		var col := UI.vbox(6)
		col.custom_minimum_size = Vector2(350, 0)
		col.add_child(UI.heading("Body from" if side == 0 else "Ability from"))
		var list := UI.vbox(5)
		for id: String in run.spliceable():
			var part: Dictionary = Rules.part(id)
			if side == 1 and part.rules.is_empty():
				continue
			var chosen: bool = (splice_a if side == 0 else splice_b) == id
			var b := W.part_button(part, chosen)
			b.disabled = (splice_b if side == 0 else splice_a) == id
			if b.disabled:
				b.get_meta("row").modulate = Color(1, 1, 1, 0.4)
			b.pressed.connect(func() -> void:
				if side == 0:
					splice_a = id
				else:
					splice_b = id
				_close()
				_splice_window())
			list.add_child(b)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(350, 480)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		col.add_child(scroll)
		h.add_child(col)
	var result := UI.vbox(6)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_child(UI.heading("The hybrid"))
	var ok := splice_a != "" and splice_b != "" and run.owned.has(splice_a) and run.owned.has(splice_b) and Rules.can_splice(Rules.part(splice_a), Rules.part(splice_b))
	if ok:
		result.add_child(W.part_card(Rules.part(splice_a + "+" + splice_b), run.level_of_part(splice_a)))
	else:
		var empty := UI.stage(30)
		empty.custom_minimum_size = Vector2(0, 220)
		empty.add_child(UI.wrap("Pick a body and an ability.", 18))
		result.add_child(empty)
	h.add_child(result)
	win.add_child(W.rule())
	var foot := UI.hbox(14)
	var go := UI.button("Splice  ·  %d food" % int(Run.COST.splice), true, 22)
	go.custom_minimum_size = Vector2(230, 56)
	go.disabled = not ok
	go.pressed.connect(func() -> void:
		run.do_splice(splice_a, splice_b)
		splice_a = ""
		splice_b = ""
		_rebuild())
	foot.add_child(go)
	var back := UI.button("Back  [Esc]", false, 20)
	back.custom_minimum_size = Vector2(160, 56)
	back.pressed.connect(_close)
	foot.add_child(back)
	win.add_child(foot)


## The night's rival, before the fight.
func _night_window() -> void:
	if win != null:
		return
	_on_hover("")
	win = W.window(self, "Night %d of %d" % [run.rank + 1, run.nights()], 1560.0)
	win_kind = "night"
	Guide.tip(self, "night")
	var h := UI.hbox(0)
	win.add_child(h)
	for side in 2:
		var c: Dictionary = run.me if side == 0 else run.rival
		var col := UI.vbox(8)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(W.creature_stage(c, Vector2(640, 350), "dusk" if side == 0 else "night", null, run.wound_limb() if side == 0 else {}, side == 1))
		var name_row := UI.hbox(14)
		name_row.add_child(UI.strong(Rules.name_of(c) + ("" if side == 0 else "  ·  tonight's rival"), 28, UI.CREAM))
		if side == 1:
			name_row.add_child(W.chip("another player's creature", UI.GOLD))
		col.add_child(name_row)
		col.add_child(UI.rich("[b]%d[/b] health   [b]%d[/b] attack   [b]%s[/b] attacks a second" % [int(c.stats.hp), int(c.stats.atk), Rules.num(snappedf(c.stats.spd, 0.01))], 19, UI.MUTED))
		var names: PackedStringArray = []
		for s: String in Rules.SOCKET_IDS:
			if c.at.has(s):
				names.append(c.at[s].name + (" (apex)" if c.apex == s else ""))
		col.add_child(UI.wrap(", ".join(names), 17, UI.TEXT))
		if side == 0 and not run.wounds.is_empty():
			col.add_child(UI.wrap("Wounded, and cut off when the fight starts: " + ", ".join(run.wounds.map(func(w: String) -> String: return Rules.part(w).name)), 16, UI.BAD))
		if side == 1:
			col.add_child(UI.wrap("A creature of the same night. It stands in for another player's saved creature until the game is online.", 15))
			col.add_child(UI.heading("Aim your hits at"))
			col.add_child(_aim_row(run.rival))
		h.add_child(col)
		if side == 0:
			var mid := UI.vbox(0)
			mid.add_child(UI.spacer(false, Vector2(0, 130)))
			mid.add_child(W.Badge.new("VS"))
			h.add_child(mid)
	win.add_child(W.rule())
	var foot := UI.hbox(14)
	var note := UI.wrap("Win or lose, tomorrow comes. Three lost nights end the run.", 17)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)
	var go := UI.button("Fight  [Space]", true, 26)
	go.custom_minimum_size = Vector2(340, 64)
	go.pressed.connect(_fight)
	foot.add_child(go)
	var back := UI.button("Back  [Esc]", false, 20)
	back.custom_minimum_size = Vector2(160, 64)
	back.pressed.connect(_close)
	foot.add_child(back)
	win.add_child(foot)


## Esc on the day: stop here, change settings, give the run up or leave for the menu.
func _pause_window() -> void:
	_on_hover("")
	win = W.window(self, "Paused", 560.0)
	win_kind = "pause"
	var resume := UI.button("Resume  [Esc]", true, 24)
	resume.custom_minimum_size = Vector2(0, 66)
	resume.pressed.connect(_close)
	win.add_child(resume)
	var settings := UI.button("Settings", false, 22)
	settings.custom_minimum_size = Vector2(0, 58)
	settings.pressed.connect(func() -> void:
		_close()
		win = Settings.window(self, main, _close)
		win_kind = "settings")
	win.add_child(settings)
	var give_up := UI.button("Give up this run", false, 22)
	give_up.custom_minimum_size = Vector2(0, 58)
	give_up.pressed.connect(func() -> void:
		if give_up.text.begins_with("Give up"):
			# Asked twice: the run is gone for good.
			give_up.text = "Really give up? Click again"
			give_up.add_theme_color_override("font_color", UI.BAD)
			return
		run.new_run()
		main.go("menu"))
	win.add_child(give_up)
	var menu := UI.button("Main menu", false, 22)
	menu.custom_minimum_size = Vector2(0, 58)
	menu.tooltip_text = "Your run waits for you: Continue picks it up again while the game stays open."
	menu.pressed.connect(func() -> void: main.go("menu"))
	win.add_child(menu)


func _fight() -> void:
	var from := run.wound_limb()
	var res := run.start_night()
	main.go("battle", {"mode": "night", "res": res, "me": run.me, "foe": run.rival, "from": from})


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	if Guide.showing() and e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		Guide.close()
	elif e.keycode == KEY_H and win == null:
		_on_hover("")
		win = Guide.help(self)
		win_kind = "help"
	elif e.keycode == KEY_ESCAPE and win != null and win_kind != "offer":
		_close()
	elif e.keycode == KEY_ESCAPE and win == null:
		_pause_window()
	elif e.keycode == KEY_SPACE:
		if win_kind == "night":
			_fight()
		elif win == null:
			_night_window()
	elif e.keycode == KEY_C and win == null:
		main.go("builder")
	else:
		return
	get_viewport().set_input_as_handled()
