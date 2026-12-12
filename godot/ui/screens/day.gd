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


# ---------- the bars ----------

func _top_bar() -> Control:
	var p := UI.panel(UI.PANEL, 12)
	var h := UI.hbox(18)
	p.add_child(h)
	h.add_child(UI.label("Day %d of %d" % [run.rank + 1, run.nights()], 26))
	var cols: Array = []
	for i in run.nights():
		if i < run.results.size() and run.results[i] != null:
			cols.append(UI.GOOD if run.results[i] else UI.BAD)
		else:
			cols.append(UI.GOLD if i == run.rank else Color("3a3f4d"))
	var nights := W.Dots.new(cols, run.rank, 9.0)
	nights.tooltip_text = "Nights: green won, red lost, gold tonight"
	nights.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(nights)
	h.add_child(W.chip(Rules.STAGES[run.stage].name, UI.MUTED))
	if run.habitat != null:
		h.add_child(W.chip(Rules.HABITAT_BY_ID[run.habitat].name, UI.HABITAT_COL[run.habitat][1].lightened(0.35)))
	h.add_child(UI.spacer())
	var seed_l := UI.label("Seed " + Rng.seed_text(run.seed_value), 14, UI.MUTED)
	h.add_child(seed_l)
	var lives := UI.hbox(4)
	for i in Run.START_LIVES:
		lives.add_child(Icons.rect("heart", 26, UI.BAD if i < run.lives else Color("3a3f4d")))
	lives.tooltip_text = "Lives: three lost nights end the run"
	h.add_child(lives)
	var food := UI.hbox(6)
	food.add_child(Icons.rect("food", 26, UI.GOLD))
	food.add_child(UI.label("%d food" % int(run.food), 22, UI.GOLD))
	food.tooltip_text = "Food pays for what you do at your den. Travelling costs moves, not food."
	h.add_child(food)
	var moves := UI.hbox(4)
	for i in int(Rules.D.moves):
		moves.add_child(Icons.rect("move", 24, UI.TEXT if i < run.moves else Color("3a3f4d")))
	moves.add_child(UI.label("%d moves" % run.moves, 18, UI.TEXT if run.moves > 0 else UI.MUTED))
	moves.tooltip_text = "Every step on the map costs one move. Everyone gets four a day."
	h.add_child(moves)
	return p


func _event_banner() -> Control:
	var p := UI.panel(UI.PANEL2, 10)
	var h := UI.hbox(10)
	p.add_child(h)
	h.add_child(Icons.rect("sun", 22, UI.GOLD))
	var ev: Dictionary = run.today
	h.add_child(UI.rich("[b]%s[/b]: %s" % [ev.name, ev.text], 17))
	if run.habitat != null:
		var hab: Dictionary = Rules.HABITAT_BY_ID[run.habitat]
		var r := UI.rich("[right][b]%s[/b]: %s · %s[/right]" % [hab.name, hab.text, Gen.land_of(run.habitat).text], 16, UI.MUTED)
		h.add_child(r)
	else:
		h.add_child(UI.rich("[right][b]The nest[/b]: %s[/right]" % Gen.land_of(null).text, 16, UI.MUTED))
	return p


# ---------- left: the den ----------

func _action(title: String, cost: float, sub: String, enabled: bool, cb: Callable) -> Control:
	var v := UI.vbox(2)
	var b := UI.button("%s  ·  %d food" % [title, int(cost)])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.pressed.connect(cb)
	v.add_child(b)
	v.add_child(UI.wrap(sub, 14))
	return v


func _left() -> Control:
	var p := UI.panel()
	p.custom_minimum_size = Vector2(340, 0)
	var v := UI.vbox(12)
	p.add_child(v)
	v.add_child(UI.heading("At your den"))
	var hurt: Array = run.wounds.map(func(id: String) -> String: return Rules.part(id).name)
	v.add_child(_action("Mend", Run.COST.mend, ("Wounded: %s" % ", ".join(hurt)) if not hurt.is_empty() else "No wounds to mend.",
		not hurt.is_empty() and run.food >= Run.COST.mend, func() -> void:
			run.mend()
			_rebuild()))
	var can_nurse := not run.nurseable().is_empty()
	v.add_child(_action("Nurse", run.nurse_cost(), "Give one part +1 growth. Each part once a day." if can_nurse else "Nothing left to nurse today.",
		can_nurse and run.food >= run.nurse_cost(), _nurse_window))
	var can_splice := _splice_pairs()
	v.add_child(_action("Splice", Run.COST.splice, "Fuse two parts: the body of one, the ability of the other." if can_splice else "You need two plain parts, one with an ability.",
		can_splice and run.food >= Run.COST.splice, _splice_window))
	if not run.remains_left().is_empty():
		v.add_child(_action("The rival's remains", Run.COST.remains, "Keep one part of the rival you beat last night.", run.food >= Run.COST.remains, func() -> void:
			run.visit_remains()
			_rebuild()))
	if run.today.has("trader") and not run.trader_used:
		v.add_child(_action("Wandering trader", run.today.trader, "One of three parts you do not have.", run.food >= run.today.trader and not run.trader_stock().is_empty(), func() -> void:
			run.visit_trader()
			_rebuild()))
	var build := UI.button("Your creature  [C]")
	build.alignment = HORIZONTAL_ALIGNMENT_LEFT
	build.pressed.connect(func() -> void: main.go("builder"))
	v.add_child(build)
	v.add_child(UI.wrap("Move parts between sockets, your reserve and your genome.", 14))
	v.add_child(UI.spacer())
	if run.spoils != "":
		var box := UI.panel(UI.PANEL2, 12)
		var bv := UI.vbox(4)
		box.add_child(bv)
		bv.add_child(UI.heading("On the map"))
		bv.add_child(UI.rich(run.spoils, 15))
		v.add_child(box)
	var hint := ""
	if run.hunt_over:
		hint = "You were beaten and cannot travel again today."
	elif run.moves <= 0:
		hint = "No moves left today. Finish at your den, then fight."
	elif run.at == "den" and run.visited.is_empty():
		hint = "Click a glowing place to look at it. Hunting wild creatures is how you get parts: you keep what you cut off."
	if hint != "":
		v.add_child(UI.wrap(hint, 15, UI.GOLD))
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
	var p := UI.panel()
	p.custom_minimum_size = Vector2(430, 0)
	var v := UI.vbox(8)
	p.add_child(v)
	var c: Dictionary = run.me
	var head := UI.hbox()
	head.add_child(UI.label(Rules.name_of(c), 24))
	head.add_child(UI.spacer())
	if run.quirk != null:
		var q := W.chip(Rules.QUIRK_BY_ID[run.quirk].name, UI.GOLD)
		q.tooltip_text = "Your egg's quirk: " + Rules.QUIRK_BY_ID[run.quirk].text
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		head.add_child(q)
	v.add_child(head)
	var stage := UI.panel(Color("14161c"), 4)
	var box := CreatureBox.new()
	box.custom_minimum_size = Vector2(398, 262)
	stage.add_child(box)
	v.add_child(stage)
	box.show_creature(c, run.wound_limb())
	v.add_child(UI.rich("[b]%d[/b] health  ·  [b]%d[/b] attack  ·  [b]%s[/b] attacks a second" % [int(c.stats.hp), int(c.stats.atk), Rules.num(snappedf(c.stats.spd, 0.01))], 16, UI.MUTED))
	for s: String in Rules.SOCKET_IDS:
		if not run.is_open(s):
			continue
		var row := UI.hbox(8)
		var sl := UI.label(Rules.SOCKET_NAME[s], 15, UI.MUTED)
		sl.custom_minimum_size = Vector2(52, 0)
		row.add_child(sl)
		if c.at.has(s):
			var part: Dictionary = c.at[s]
			var nl := UI.label(part.name + ("  (apex)" if c.apex == s else ""), 16)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(nl)
			if run.wounds.has(part.id):
				row.add_child(W.chip("wounded", UI.BAD))
			row.add_child(UI.label(W.pips(run.level_of_part(part.id)), 13, UI.GOLD))
			row.tooltip_text = UI.part_tooltip(part)
		else:
			row.add_child(UI.label("empty", 16, Color("5a6070")))
		v.add_child(row)
	if not c.genes.is_empty():
		v.add_child(UI.wrap("Genes: " + ", ".join(c.genes.map(func(g: Dictionary) -> String: return g.name.trim_suffix(" gene"))), 15))
	for res: String in Rules.RES_IDS:
		var f: Dictionary = c.flow[res]
		if f.status == "none":
			continue
		var ok: bool = f.status == "balanced" or f.status == "surplus"
		var line := UI.hbox(6)
		line.add_child(Icons.rect(res, 18, UI.RES_COL[res]))
		line.add_child(UI.wrap("%s: %s" % [Rules.RES[res], UI.FLOW_TEXT[f.status]], 15, UI.TEXT if f.status == "balanced" else (UI.MUTED if ok else UI.BAD)))
		v.add_child(line)
	v.add_child(UI.spacer())
	var fight := UI.button("Night %d: fight  [Space]" % (run.rank + 1), true, 22)
	fight.custom_minimum_size = Vector2(0, 58)
	fight.pressed.connect(_night_window)
	v.add_child(fight)
	if run.moves > 0 and not run.hunt_over:
		v.add_child(UI.wrap("The day ends when you fight. You still have %d move%s." % [run.moves, "" if run.moves == 1 else "s"], 14))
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
		v.add_child(UI.label("Your den", 19))
		v.add_child(UI.wrap("Walking back costs a move." if run.at != "den" else "You are here.", 15))
	else:
		var p: Dictionary = run.place_of(id)
		if not run.in_sight(id):
			v.add_child(UI.label("Unknown", 19))
			v.add_child(UI.wrap("You see what a place holds once you stand next to it.", 15))
		else:
			v.add_child(UI.label(run.place_name(p), 19))
			v.add_child(UI.label(Run.DIST[p.col], 14, UI.MUTED))
			if p.has("pack"):
				var cb := CreatureBox.new()
				cb.custom_minimum_size = Vector2(230, 150)
				v.add_child(cb)
				cb.show_creature(p.pack[0], {}, true)
				v.add_child(UI.label(run.pack_title(p.pack), 16))
				for part: Dictionary in _pack_parts(p.pack).slice(0, 6):
					v.add_child(_spoil_line(part, p.kind == "rival"))
			elif p.has("parts"):
				for pid: String in p.parts:
					v.add_child(UI.label(Rules.part(pid).name, 15, UI.TEXT if not run.taken().has(pid) else UI.MUTED))
			elif p.kind == "rest":
				v.add_child(UI.wrap("Rest here and your wounds heal.", 15))
			if run.visited.has(id):
				v.add_child(UI.label("You have been here today.", 14, UI.MUTED))
			elif run.can_go(id):
				v.add_child(UI.label("1 move · click to look closer", 14, UI.GOLD))
	var panel := UI.panel(Color("0e1015"), 12)
	panel.add_child(v)
	panel.custom_minimum_size = Vector2(260, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	tip = panel
	var at := map.global_position + map.pos_of(id)
	panel.reset_size()
	var want := at + Vector2(58, -60)
	if want.x + 280 > map.global_position.x + map.size.x:
		want.x = at.x - 58 - 270
	panel.position = Vector2(want.x, clampf(want.y, 130.0, 1080.0 - 420.0))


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
	var l := UI.label(part.name, 15)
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
	win = W.window(self, "", 1180.0)
	win_kind = "place"
	var h := UI.hbox(24)
	win.add_child(h)
	var left := UI.vbox(10)
	h.add_child(left)
	var right := UI.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(UI.label(run.place_name(p), 30))
	var pack: Array = p.get("pack", [])
	var held: bool = p.kind == "rival"
	var who := ""
	if not pack.is_empty():
		who = " · " + (("held by " + Rules.name_of(pack[0])) if held else ", ".join(pack.map(func(c: Dictionary) -> String: return "%s (%s)" % [Rules.name_of(c), Run.WILD_NAME[c.wild].trim_prefix("Wild · ")])))
	right.add_child(UI.wrap(Run.DIST[p.col] + who, 17))
	if not pack.is_empty():
		var stage := UI.panel(Color("14161c"), 6)
		var row := UI.hbox(0)
		stage.add_child(row)
		for c: Dictionary in pack:
			var cb := CreatureBox.new()
			cb.custom_minimum_size = Vector2(520, 360) if pack.size() == 1 else Vector2(250 if pack.size() == 3 else 300, 240)
			row.add_child(cb)
			cb.show_creature(c, {}, true)
		left.add_child(stage)
		var first: Dictionary = pack[0]
		left.add_child(UI.rich("[b]%d[/b] health · [b]%d[/b] attack · [b]%s[/b] attacks a second%s" % [int(first.stats.hp), int(first.stats.atk), Rules.num(snappedf(first.stats.spd, 0.01)), "  (the first of %d, fought one after another with no rest)" % pack.size() if pack.size() > 1 else ""], 15, UI.MUTED))
		if held:
			right.add_child(UI.wrap("Another player's creature holds this ground. Beat it and you take one of its parts, already grown. Lose and your day's travel is over.", 16))
		elif p.kind == "elder":
			right.add_child(UI.wrap("Full-grown and well put together. What you cut off an elder comes already grown.", 16))
		else:
			right.add_child(UI.wrap("You keep every part you cut off. A part you already wear grows instead.", 16))
		right.add_child(UI.heading("Its parts" if pack.size() == 1 else "Their parts"))
		var list := UI.vbox(4)
		for part: Dictionary in (pack[0].at.values() if held else _pack_parts(pack)):
			var what := run.spoil_of(part.id)
			var col: Color = {"new": UI.GOOD, "grow": UI.GOLD, "have": UI.MUTED, "used": UI.MUTED}[what]
			list.add_child(W.part_row(part, "", Run.SPOIL[what] if not held else ("new" if what == "new" else ""), col, 40.0))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, mini(330, 52 * list.get_child_count()))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		right.add_child(scroll)
		right.add_child(UI.heading("Aim your hits at"))
		right.add_child(_aim_row(pack[0]))
	elif p.kind == "rest":
		left.add_child(_big_icon("rest", MapView.KIND_COL.rest))
		right.add_child(UI.wrap("A shelter. Rest here and every wounded part is whole again, at no cost in food.", 17))
		if not run.wounds.is_empty():
			right.add_child(UI.wrap("Wounded now: " + ", ".join(run.wounds.map(func(w: String) -> String: return Rules.part(w).name)), 16, UI.BAD))
	else:
		var gold: bool = p.get("surprise") == "golden"
		left.add_child(_big_icon("golden" if gold else "carcass", UI.GOLD if gold else MapView.KIND_COL.carcass))
		var keep: int = 2 if gold else int(run.today.get("carcass", 1.0))
		right.add_child(UI.wrap("No fight. Keep %s of what is left here%s." % ["1 part" if keep == 1 else "%d parts" % keep, ", already grown" if gold else ""], 17))
		for pid: String in p.get("parts", []):
			var part: Dictionary = Rules.part(pid)
			right.add_child(W.part_row(part, "", "you have it" if run.taken().has(pid) else "new", UI.MUTED if run.taken().has(pid) else UI.GOOD, 40.0))
	right.add_child(UI.spacer())
	var buttons := UI.hbox(12)
	var go := UI.button("%s  ·  1 move" % Run.GO[p.kind], true, 20)
	go.custom_minimum_size = Vector2(240, 52)
	go.disabled = not run.can_go(id)
	go.pressed.connect(func() -> void: _go(id))
	buttons.add_child(go)
	var back := UI.button("Back  [Esc]")
	back.custom_minimum_size = Vector2(0, 52)
	back.pressed.connect(_close)
	buttons.add_child(back)
	if go.disabled:
		var why := "You have been here today." if run.visited.has(id) else ("No moves left." if run.moves <= 0 else ("You cannot travel again today." if run.hunt_over else "Too far: no path from where you stand."))
		buttons.add_child(UI.label(why, 15, UI.MUTED))
	right.add_child(buttons)


func _big_icon(icon: String, col: Color) -> Control:
	var stage := UI.panel(Color("14161c"), 40)
	stage.add_child(Icons.rect(icon, 220, col))
	return stage


func _aim_row(foe: Dictionary) -> Control:
	var row := UI.hbox(6)
	var options: Array = ["auto"] + Rules.OUTER.filter(func(s: String) -> bool: return foe.limb.get(s, 0.0) > 0)
	for a: String in options:
		var b := UI.button("Auto" if a == "auto" else "%s" % foe.at[a].name, false, 15)
		if run.aim == a:
			b.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, UI.GOLD, 6, 10, 2))
			b.add_theme_color_override("font_color", UI.GOLD)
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
	var row := UI.hbox(16)
	win.add_child(row)
	for part: Dictionary in run.offer:
		var col := UI.vbox(8)
		var card := W.part_card(part, 2 if run.offer_grown else 1)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(card)
		var to: Variant = run.free_socket(part)
		col.add_child(UI.wrap(("Goes on your %s." % Rules.SOCKET_NAME[to].to_lower()) if to != null else "Goes to your reserve.", 14))
		var take := UI.button("Take", true)
		take.pressed.connect(func() -> void:
			run.pick(part.id)
			_rebuild())
		col.add_child(take)
		row.add_child(col)
	var leave := UI.button("Leave the rest")
	leave.pressed.connect(func() -> void:
		run.leave_offer()
		_rebuild())
	var foot := UI.hbox()
	foot.add_child(UI.label("Keep %d." % run.keep_left, 16, UI.MUTED))
	foot.add_child(UI.spacer())
	foot.add_child(leave)
	win.add_child(foot)


func _nurse_window() -> void:
	win = W.window(self, "Nurse a part", 720.0)
	win_kind = "nurse"
	win.add_child(UI.wrap("+1 growth, each part once a day. Level 2 at %d growth, level 3 at %d: what a part makes and does grows with its level." % [int(Rules.D.level_at[0]), int(Rules.D.level_at[1])], 16))
	for id: String in run.nurseable():
		var part: Dictionary = Rules.part(id)
		var g: float = run.growth.get(id, 0.0)
		var lvl := run.level_of_part(id)
		var next: float = Rules.D.level_at[lvl - 1] - (1.0 if run.quirk == "quick" else 0.0)
		var row := W.part_row(part, "Level %d · growth %d of %d%s" % [lvl, int(g), int(next), " · in your genome" if run.genes.has(id) else ""])
		var growth_bar := W.bar(g, next, UI.GOLD, Vector2(120, 10))
		growth_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(growth_bar)
		var b := UI.button("Nurse  ·  %d food" % int(run.nurse_cost()), true, 16)
		b.pressed.connect(func() -> void:
			run.nurse(id)
			_rebuild())
		row.add_child(b)
		win.add_child(row)
	var back := UI.button("Back  [Esc]")
	back.pressed.connect(_close)
	win.add_child(back)


func _splice_window() -> void:
	win = W.window(self, "Splice two parts", 1100.0)
	win_kind = "splice"
	win.add_child(UI.wrap("The hybrid keeps the first part's body (where it grows, its stats, its look) and the second part's ability, and has both kingdoms' traits. Both parts are used up.", 16))
	var h := UI.hbox(18)
	win.add_child(h)
	for side in 2:
		var col := UI.vbox(4)
		col.custom_minimum_size = Vector2(330, 0)
		col.add_child(UI.heading("Body from" if side == 0 else "Ability from"))
		var list := UI.vbox(4)
		for id: String in run.spliceable():
			var part: Dictionary = Rules.part(id)
			if side == 1 and part.rules.is_empty():
				continue
			var chosen: bool = (splice_a if side == 0 else splice_b) == id
			var b := UI.button(part.name, false, 16)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.disabled = (splice_b if side == 0 else splice_a) == id
			if chosen:
				b.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, UI.GOLD, 6, 10, 2))
			b.tooltip_text = UI.part_tooltip(part)
			b.pressed.connect(func() -> void:
				if side == 0:
					splice_a = id
				else:
					splice_b = id
				_close()
				_splice_window())
			list.add_child(b)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(330, 420)
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		col.add_child(scroll)
		h.add_child(col)
	var result := UI.vbox(8)
	result.add_child(UI.heading("The hybrid"))
	var ok := splice_a != "" and splice_b != "" and run.owned.has(splice_a) and run.owned.has(splice_b) and Rules.can_splice(Rules.part(splice_a), Rules.part(splice_b))
	if ok:
		result.add_child(W.part_card(Rules.part(splice_a + "+" + splice_b), run.level_of_part(splice_a)))
	else:
		result.add_child(UI.wrap("Pick a body and an ability.", 16))
	h.add_child(result)
	var foot := UI.hbox(12)
	var go := UI.button("Splice  ·  %d food" % int(Run.COST.splice), true)
	go.disabled = not ok
	go.pressed.connect(func() -> void:
		run.do_splice(splice_a, splice_b)
		splice_a = ""
		splice_b = ""
		_rebuild())
	foot.add_child(go)
	var back := UI.button("Back  [Esc]")
	back.pressed.connect(_close)
	foot.add_child(back)
	win.add_child(foot)


## The night's rival, before the fight.
func _night_window() -> void:
	if win != null:
		return
	_on_hover("")
	win = W.window(self, "Night %d of %d" % [run.rank + 1, run.nights()], 1500.0)
	win_kind = "night"
	var h := UI.hbox(16)
	win.add_child(h)
	for side in 2:
		var c: Dictionary = run.me if side == 0 else run.rival
		var col := UI.vbox(8)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var stage := UI.panel(Color("14161c"), 6)
		var cb := CreatureBox.new()
		cb.custom_minimum_size = Vector2(600, 400)
		stage.add_child(cb)
		col.add_child(stage)
		cb.show_creature(c, run.wound_limb() if side == 0 else {}, side == 1)
		col.add_child(UI.label(Rules.name_of(c) + ("" if side == 0 else "  ·  tonight's rival"), 24))
		col.add_child(UI.rich("[b]%d[/b] health · [b]%d[/b] attack · [b]%s[/b] attacks a second" % [int(c.stats.hp), int(c.stats.atk), Rules.num(snappedf(c.stats.spd, 0.01))], 16, UI.MUTED))
		var names: PackedStringArray = []
		for s: String in Rules.SOCKET_IDS:
			if c.at.has(s):
				names.append(c.at[s].name + (" (apex)" if c.apex == s else ""))
		col.add_child(UI.wrap(", ".join(names), 15))
		if side == 0 and not run.wounds.is_empty():
			col.add_child(UI.wrap("Wounded, and cut off when the fight starts: " + ", ".join(run.wounds.map(func(w: String) -> String: return Rules.part(w).name)), 15, UI.BAD))
		if side == 1:
			col.add_child(UI.wrap("A creature of the same night. It stands in for another player's saved creature until the game is online.", 14))
			col.add_child(UI.heading("Aim your hits at"))
			col.add_child(_aim_row(run.rival))
		h.add_child(col)
		if side == 0:
			var vs := UI.label("VS", 54, UI.GOLD)
			vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(vs)
	var foot := UI.hbox(12)
	foot.add_child(UI.wrap("Win or lose, tomorrow comes. Three lost nights end the run.", 15))
	var go := UI.button("Fight  [Space]", true, 22)
	go.custom_minimum_size = Vector2(260, 56)
	go.pressed.connect(_fight)
	foot.add_child(go)
	var back := UI.button("Back  [Esc]")
	back.custom_minimum_size = Vector2(0, 56)
	back.pressed.connect(_close)
	foot.add_child(back)
	win.add_child(foot)


func _fight() -> void:
	var from := run.wound_limb()
	var res := run.start_night()
	main.go("battle", {"mode": "night", "res": res, "me": run.me, "foe": run.rival, "from": from})


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	if e.keycode == KEY_ESCAPE and win != null and win_kind != "offer":
		_close()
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
