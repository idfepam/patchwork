class_name W
extends RefCounted
## Widgets several screens share: part rows and cards, bars, windows over a screen.


static func pips(level: int) -> String:
	return "●".repeat(level) + "○".repeat(3 - level)


static func socket_word(p: Dictionary) -> String:
	return {"head": "Head", "core": "Body", "front": "Limb", "hind": "Limb", "tail": "Tail", "back": "Back"}[p.home]


## A compact row: picture, name, a line under it. tag: a short word on the right.
static func part_row(p: Dictionary, sub: String = "", tag: String = "", tag_col: Color = UI.MUTED, px: float = 46.0) -> HBoxContainer:
	var h := UI.hbox(10)
	h.add_child(PartIcon.new(p, px))
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_l := UI.label(p.name, 17)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_l)
	var s := UI.rich(sub if sub != "" else "%s · %s" % [socket_word(p), UI.kin_tag(p.kinds)], 14, UI.MUTED)
	v.add_child(s)
	h.add_child(v)
	if tag != "":
		h.add_child(chip(tag, tag_col))
	h.tooltip_text = UI.part_tooltip(p)
	return h


static func chip(text: String, col: Color) -> PanelContainer:
	var p := UI.panel(Color(col, 0.16), 0, Color(col, 0.55), 10)
	var sb: StyleBoxFlat = p.get_theme_stylebox("panel")
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_child(UI.label(text, 13, col.lightened(0.3)))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A card for offers: picture on a small stage, name, where it grows, what it does.
static func part_card(p: Dictionary, level: int = 1, tag: String = "", tag_col: Color = UI.MUTED) -> PanelContainer:
	var kin_col: Color = UI.KIN_COL[p.kind]
	var card := UI.panel(UI.PANEL2, 14, Color(kin_col, 0.7), 10)
	card.custom_minimum_size = Vector2(300, 0)
	var v := UI.vbox(8)
	card.add_child(v)
	var stage := UI.panel(Color("14161c"), 6, UI.BORDER, 8)
	var icon := PartIcon.new(p, 150.0)
	icon.custom_minimum_size = Vector2(260, 150)
	stage.add_child(icon)
	v.add_child(stage)
	var top := UI.hbox(8)
	var name_l := UI.label(p.name, 21)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(name_l)
	top.add_child(UI.label(pips(level), 15, UI.GOLD))
	v.add_child(top)
	var meta := UI.hbox(6)
	for kd: String in p.kinds:
		meta.add_child(Icons.rect(kd, 18, UI.KIN_COL[kd]))
	meta.add_child(UI.rich("%s · %s" % [socket_word(p), UI.kin_tag(p.kinds)], 15, UI.MUTED))
	v.add_child(meta)
	v.add_child(UI.rich(UI.part_lines(p), 16))
	for kd: String in p.kinds:
		var kg: Dictionary = Rules.KINGDOM_BY_ID[kd]
		v.add_child(UI.rich("[color=#%s]%s:[/color] %s" % [UI.KIN_COL[kd].to_html(false), kg["trait"], kg.text], 14, UI.MUTED))
	if tag != "":
		var row := UI.hbox()
		row.add_child(chip(tag, tag_col))
		v.add_child(row)
	return card


static func bar(value: float, max_value: float, col: Color, min_size: Vector2 = Vector2(120, 10)) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = maxf(1.0, max_value)
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = min_size
	b.add_theme_stylebox_override("background", UI.box(Color("0e1015"), UI.BORDER, 4, 0))
	b.add_theme_stylebox_override("fill", UI.box(col, col, 4, 0, 0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## A window over a screen: dims what is behind and returns the box to fill.
## The dimmer is the box's "overlay" meta; free it to close the window.
static func window(parent: Control, title: String, width: float = 900.0) -> VBoxContainer:
	var overlay := ColorRect.new()
	overlay.color = Color(0.03, 0.035, 0.05, 0.72)
	parent.add_child(UI.fill(overlay))
	var centre := CenterContainer.new()
	overlay.add_child(UI.fill(centre))
	var panel := UI.panel(UI.PANEL, 22, UI.BORDER, 12)
	panel.custom_minimum_size = Vector2(width, 0)
	centre.add_child(panel)
	var v := UI.vbox(14)
	panel.add_child(v)
	if title != "":
		var t := UI.label(title, 26)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
	v.set_meta("overlay", overlay)
	return v


static func close(window_box: Control) -> void:
	var o: Node = window_box.get_meta("overlay")
	o.queue_free()


## A row of small round marks (nights, lives, moves).
class Dots extends Control:
	var cols: Array = []
	var ring := -1
	var r := 9.0
	var gap := 8.0

	func _init(colors: Array, ring_at: int = -1, radius: float = 9.0) -> void:
		cols = colors
		ring = ring_at
		r = radius
		custom_minimum_size = Vector2(cols.size() * (r * 2.0 + gap) - gap, r * 2.0 + 6.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in cols.size():
			var at := Vector2(r + i * (r * 2.0 + gap), size.y / 2.0)
			if i == ring:
				draw_circle(at, r + 3.0, UI.GOLD)
				draw_circle(at, r + 0.5, UI.PANEL)
			draw_circle(at, r - (2.0 if i == ring else 0.0), cols[i])
