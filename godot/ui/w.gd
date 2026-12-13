class_name W
extends RefCounted
## Widgets several screens share: part rows and cards, bars, tags, windows over a screen.


static func pips(level: int) -> String:
	return "●".repeat(level) + "○".repeat(3 - level)


static func socket_word(p: Dictionary) -> String:
	return {"head": "Head", "core": "Body", "front": "Limb", "hind": "Limb", "tail": "Tail", "back": "Back"}[p.home]


## A compact row: picture, name, a line under it. tag: a short word on the right.
static func part_row(p: Dictionary, sub: String = "", tag: String = "", tag_col: Color = UI.MUTED, px: float = 46.0) -> HBoxContainer:
	var h := UI.hbox(12)
	h.add_child(PartIcon.new(p, px))
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_l := UI.strong(p.name, 17)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_l)
	var s := UI.rich(sub if sub != "" else "%s · %s" % [socket_word(p), UI.kin_tag(p.kinds)], 14, UI.MUTED)
	v.add_child(s)
	h.add_child(v)
	if tag != "":
		h.add_child(chip(tag, tag_col))
	h.tooltip_text = UI.part_tooltip(p)
	return h


## A part row inside its own slim panel, as lists show it.
static func part_slab(p: Dictionary, sub: String = "", tag: String = "", tag_col: Color = UI.MUTED, px: float = 42.0, line: Color = UI.BORDER) -> PanelContainer:
	var slab := PanelContainer.new()
	slab.add_theme_stylebox_override("panel", UI.box(UI.PANEL2, line, 7, 8, 2 if line != UI.BORDER else 1))
	slab.add_child(part_row(p, sub, tag, tag_col, px))
	return slab


## A small label with a coloured line round it: "new", "wounded", "Adult".
static func chip(text: String, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UI.box(Color(col.darkened(0.72), 1.0), col, 11, 0, 2)
	sb.content_margin_left = 11
	sb.content_margin_right = 11
	sb.content_margin_top = 1
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := UI.label(text, 15, col.lightened(0.45))
	l.add_theme_font_override("font", UI._font(600))
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A line across a panel.
static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(UI.BORDER, 0.8)
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A card for offers: picture on a small stage, name, where it grows, what it does.
static func part_card(p: Dictionary, level: int = 1, tag: String = "", tag_col: Color = UI.MUTED, chosen: bool = false) -> PanelContainer:
	var kin_col: Color = UI.KIN_COL[p.kind]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.card(UI.GOLD if chosen else kin_col.darkened(0.15), 16))
	card.custom_minimum_size = Vector2(310, 0)
	var v := UI.vbox(8)
	card.add_child(v)
	var stage := UI.stage(6)
	var icon := PartIcon.new(p, 150.0)
	icon.custom_minimum_size = Vector2(260, 150)
	stage.add_child(icon)
	v.add_child(stage)
	var top := UI.hbox(8)
	var name_l := UI.strong(p.name, 22)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(name_l)
	top.add_child(Pips.new(level))
	v.add_child(top)
	var meta := UI.hbox(6)
	for kd: String in p.kinds:
		meta.add_child(Icons.rect(kd, 20, UI.KIN_COL[kd]))
	meta.add_child(UI.rich("%s · %s" % [socket_word(p), UI.kin_tag(p.kinds)], 16, UI.MUTED))
	v.add_child(meta)
	v.add_child(rule())
	v.add_child(UI.rich(UI.part_lines(p), 16))
	for kd: String in p.kinds:
		var kg: Dictionary = Rules.KINGDOM_BY_ID[kd]
		v.add_child(UI.rich("[color=#%s][b]%s:[/b][/color] %s" % [UI.KIN_COL[kd].lightened(0.15).to_html(false), kg["trait"], kg.text], 14, UI.MUTED))
	if tag != "":
		var row := UI.hbox()
		row.add_child(chip(tag, tag_col))
		v.add_child(row)
	card.set_meta("body", v)
	return card


## A part row you can click: lists to choose from.
static func part_button(p: Dictionary, chosen: bool = false, tag: String = "", tag_col: Color = UI.MUTED) -> Button:
	var b := UI.button("")
	UI.choose(b, chosen)
	b.custom_minimum_size = Vector2(0, 56)
	b.tooltip_text = UI.part_tooltip(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(UI.fill(m))
	var row := part_row(p, "", tag, tag_col, 38.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.tooltip_text = ""
	for ch in row.get_children():
		if ch is Control:
			ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(row)
	b.set_meta("row", row)
	return b


## A creature standing in front of a backdrop, in a dark frame. The CreatureBox is its "box" meta.
static func creature_stage(c: Dictionary, box_size: Vector2, scene: String = "", habitat: Variant = null, from: Dictionary = {}, flip: bool = false) -> PanelContainer:
	var stage := UI.stage(4)
	var holder := Control.new()
	holder.custom_minimum_size = box_size
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(holder)
	if scene != "":
		holder.add_child(UI.fill(Backdrop.new(scene, habitat)))
	var cb := CreatureBox.new()
	holder.add_child(UI.fill(cb))
	if not c.is_empty():
		cb.show_creature(c, from, flip)
	stage.set_meta("box", cb)
	return stage


static func bar(value: float, max_value: float, col: Color, min_size: Vector2 = Vector2(120, 12), notches: int = 0) -> Bar:
	var b := Bar.new()
	b.max_value = maxf(1.0, max_value)
	b.value = value
	b.col = col
	b.notches = notches
	b.custom_minimum_size = min_size
	return b


## A window over a screen: dims what is behind and returns the box to fill.
## The dimmer is the box's "overlay" meta; free it to close the window.
static func window(parent: Control, title: String, width: float = 900.0, plain_title: bool = false) -> VBoxContainer:
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.025, 0.04, 0.74)
	parent.add_child(UI.fill(overlay))
	var centre := CenterContainer.new()
	overlay.add_child(UI.fill(centre))
	var banner := title != "" and not plain_title
	var strip := 50 if banner else 18
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Kit.window(strip))
	panel.custom_minimum_size = Vector2(maxf(width, 640.0 if banner else 0.0), 0)
	centre.add_child(panel)
	var outer := UI.vbox(0)
	panel.add_child(outer)
	if banner:
		var t := UI.strong(title, 30, UI.CREAM)
		t.custom_minimum_size = Vector2(0, strip)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.clip_text = true
		outer.add_child(t)
	else:
		outer.add_child(UI.spacer(false, Vector2(0, strip)))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	outer.add_child(margin)
	var v := UI.vbox(14)
	margin.add_child(v)
	v.set_meta("overlay", overlay)
	if title != "" and not banner:
		v.add_child(UI.strong(title, 36, UI.CREAM))
	return v


static func close(window_box: Control) -> void:
	var o: Node = window_box.get_meta("overlay")
	o.queue_free()


## Three level marks: filled for each level a part has.
class Pips extends Control:
	var level := 1
	var col := UI.GOLD
	var r := 5.5

	func _init(lvl: int = 1, radius: float = 5.5, color: Color = UI.GOLD) -> void:
		level = lvl
		r = radius
		col = color
		custom_minimum_size = Vector2(3.0 * (r * 2.0 + 4.0), r * 2.0 + 4.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 3:
			var at := Vector2(r + 2.0 + i * (r * 2.0 + 4.0), size.y / 2.0)
			if i < level:
				draw_circle(at, r, col)
			else:
				draw_circle(at, r, Color("0e1016"))
				draw_arc(at, r - 1.0, 0.0, TAU, 20, Color(col, 0.55), 1.6, true)


## A bar in a dark socket: flat fill, a lighter strip along its top, notch marks.
class Bar extends Control:
	var value := 0.0:
		set(v):
			value = v
			queue_redraw()
	var max_value := 1.0:
		set(v):
			max_value = maxf(0.001, v)
			queue_redraw()
	var col := UI.GOOD:
		set(v):
			col = v
			queue_redraw()
	var notches := 0          # how many equal parts the bar is marked into
	var from_right := false   # an opponent's bar empties toward the right edge

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var h := size.y
		draw_style_box(UI.box(Color("0c0e14"), UI.INK, int(h / 2.0), 0, 2), Rect2(Vector2.ZERO, size))
		var inner := Rect2(3, 3, size.x - 6, h - 6)
		draw_style_box(UI.box(Color("1c2030"), Color("1c2030"), int(inner.size.y / 2.0), 0, 0), inner)
		var share := clampf(value / max_value, 0.0, 1.0)
		if share > 0.0:
			var w := maxf(inner.size.y, inner.size.x * share)
			var fill := Rect2(inner.position.x + (inner.size.x - w if from_right else 0.0), inner.position.y, w, inner.size.y)
			draw_style_box(UI.box(col, col, int(inner.size.y / 2.0), 0, 0), fill)
			if inner.size.y >= 6.0:
				draw_rect(Rect2(fill.position + Vector2(inner.size.y / 2.0, 1.0), Vector2(maxf(0.0, w - inner.size.y), maxf(1.0, inner.size.y * 0.28))), col.lightened(0.35))
		for i in range(1, notches):
			var x := inner.position.x + inner.size.x * i / notches
			draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0.04, 0.05, 0.07, 0.75), 2.0)


## A row of small round marks (nights, lives, moves).
class Dots extends Control:
	var cols: Array = []
	var ring := -1
	var r := 9.0
	var gap := 8.0
	var beads := false  # strung on a bone, for the end of a run

	func _init(colors: Array, ring_at: int = -1, radius: float = 9.0, on_a_bone: bool = false) -> void:
		cols = colors
		ring = ring_at
		r = radius
		beads = on_a_bone
		gap = r * 0.9 if not beads else r * 1.3
		var pad := r * 2.4 if beads else 0.0
		custom_minimum_size = Vector2(cols.size() * (r * 2.0 + gap) - gap + pad * 2.0, r * 2.0 + 10.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pad := r * 2.4 if beads else 0.0
		var y := size.y / 2.0
		if beads:
			draw_line(Vector2(r * 0.8, y), Vector2(size.x - r * 0.8, y), UI.INK, 9.0, true)
			draw_line(Vector2(r * 0.8, y), Vector2(size.x - r * 0.8, y), UI.BONE, 5.0, true)
			for end: float in [r * 0.7, size.x - r * 0.7]:
				for dy: float in [-4.5, 4.5]:
					draw_circle(Vector2(end, y + dy), 6.0, UI.INK)
				for dy: float in [-4.5, 4.5]:
					draw_circle(Vector2(end, y + dy), 4.0, UI.BONE)
		for i in cols.size():
			var at := Vector2(pad + r + i * (r * 2.0 + gap), y)
			if beads:
				draw_circle(at, r + 4.0, UI.INK)
				draw_circle(at, r + 2.5, UI.BONE)
				draw_circle(at, r, UI.INK)
				draw_circle(at, r - 1.5, cols[i])
			elif i == ring:
				draw_circle(at, r + 3.5, UI.INK)
				draw_circle(at, r + 2.5, UI.GOLD)
				draw_circle(at, r - 0.5, UI.INK)
				draw_circle(at, r - 2.5, cols[i])
			else:
				draw_circle(at, r, UI.INK)
				draw_circle(at, r - 1.5, cols[i])


## What stands behind a creature: the habitat's ground, or a night sky.
class Backdrop extends Control:
	var scene := "ground"   # ground | dusk | night
	var habitat: Variant = null
	var whole := false      # the whole picture (the map), not a close view of its middle
	var patch_seed := 0

	func _init(what: String = "ground", where: Variant = null) -> void:
		scene = what
		habitat = where
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	static var _grounds := {}

	## The painted ground of a habitat, or null when there is none yet. Kept here for good:
	## a texture nobody holds is freed, and whatever was drawn with it turns white.
	static func ground_texture(where: Variant) -> Texture2D:
		var path := "res://art/ui/map_%s.png" % (where if where != null else "nest")
		if not _grounds.has(path):
			_grounds[path] = load(path) if ResourceLoader.exists(path) else null
		return _grounds[path]

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if scene == "ground":
			var cols: Array = UI.HABITAT_COL.get(habitat if habitat != null else "nest", UI.HABITAT_COL.nest)
			var tex := ground_texture(habitat)
			if tex != null:
				# The middle of the painted ground, darkened a little so the creature reads.
				var ts := tex.get_size()
				var k := maxf(w / ts.x, h / ts.y) * (1.0 if whole else 1.5)
				var src := Rect2((ts - Vector2(w, h) / k) / 2.0 + Vector2(0, 0.0 if whole else ts.y * 0.12), Vector2(w, h) / k)
				draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, Color.WHITE if whole else Color(0.85, 0.85, 0.85))
			elif whole:
				# The land: flat patches, the same every time for the same place.
				var ground: Color = cols[1].darkened(0.35)
				draw_rect(Rect2(0, 0, w, h), ground)
				var rnd := Rng.stream(["paint", str(habitat), patch_seed])
				for i in 46:
					var c: Color = (cols[1] if i % 3 else cols[0]).lerp(ground, 0.55 + rnd.f() * 0.3)
					var at := Vector2(rnd.f() * w, rnd.f() * h)
					var rx := 60.0 + rnd.f() * 170.0
					draw_set_transform(at, rnd.f() * 3.0, Vector2(1.0, 0.45 + rnd.f() * 0.3))
					draw_circle(Vector2.ZERO, rx, c)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_rect(Rect2(0, 0, w, h), cols[0].darkened(0.45))
				draw_rect(Rect2(0, h * 0.62, w, h * 0.38), cols[1].darkened(0.4))
				draw_rect(Rect2(0, h * 0.62, w, 5), cols[1].darkened(0.25))
			return
		var warm := scene == "dusk"
		var sky := Color("241a2b") if warm else Color("171a30")
		var glow := Color("5a3424") if warm else Color("2a2f52")
		var far := Color("2e2230") if warm else Color("202443")
		var near := Color("1c161f") if warm else Color("14172b")
		draw_rect(Rect2(0, 0, w, h), sky)
		draw_rect(Rect2(0, h * 0.5, w, h * 0.24), glow.lerp(sky, 0.45))
		draw_rect(Rect2(0, h * 0.6, w, h * 0.14), glow)
		var rnd := Rng.stream(["sky", scene, int(w)])
		for i in 14:
			draw_circle(Vector2(rnd.f() * w, rnd.f() * h * 0.42), 1.5 + rnd.f() * 1.5, Color(1, 0.95, 0.8, 0.55))
		var moon := Vector2(w * (0.2 if warm else 0.22), h * 0.18)
		var mr := minf(w, h) * 0.07
		draw_circle(moon, mr, Color("e8a35a") if warm else Color("b9a4f0"))
		draw_circle(moon + Vector2(mr * 0.45, -mr * 0.2), mr * 0.92, sky)
		# Far hills, then the ground the creature stands on.
		var hills: PackedVector2Array = [Vector2(0, h * 0.74)]
		for i in 9:
			hills.append(Vector2(w * i / 8.0, h * (0.6 + 0.1 * rnd.f() - (0.07 if i % 3 == 1 else 0.0))))
		hills.append(Vector2(w, h * 0.74))
		draw_colored_polygon(hills, far)
		draw_rect(Rect2(0, h * 0.74, w, h * 0.26), near)
		draw_rect(Rect2(0, h * 0.74, w, 4), far.lightened(0.08))
		for i in 4:
			var at := Vector2(w * (0.1 + 0.8 * rnd.f()), h * (0.82 + 0.12 * rnd.f()))
			draw_set_transform(at, 0.0, Vector2(1.0, 0.22))
			draw_circle(Vector2.ZERO, 30.0 + 50.0 * rnd.f(), glow.lerp(near, 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The "VS" between two fighters: a small horn shield.
class Badge extends Control:
	var text := "VS"

	func _init(t: String = "VS") -> void:
		text = t
		custom_minimum_size = Vector2(112, 104)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _shield(grow: float) -> PackedVector2Array:
		var c := size / 2.0
		var pts: PackedVector2Array = []
		for v: Vector2 in [Vector2(-40, -30), Vector2(40, -30), Vector2(46, 4), Vector2(26, 34), Vector2(0, 44), Vector2(-26, 34), Vector2(-46, 4)]:
			pts.append(c + v * grow)
		return pts

	func _draw() -> void:
		var c := size / 2.0
		for side: float in [-1.0, 1.0]:
			var horn: PackedVector2Array = [c + Vector2(side * 22, -28), c + Vector2(side * 48, -50), c + Vector2(side * 44, -22)]
			draw_colored_polygon(horn, UI.BONE)
			draw_polyline(PackedVector2Array([horn[0], horn[1], horn[2], horn[0]]), UI.INK, 3.0, true)
		draw_colored_polygon(_shield(1.12), UI.INK)
		draw_colored_polygon(_shield(1.0), Color("8a6c58"))
		draw_colored_polygon(_shield(0.86), Color("3d2f27"))
		var font := UI.head_font()
		draw_string(font, c + Vector2(-50, 16), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 40, UI.GOLD)
