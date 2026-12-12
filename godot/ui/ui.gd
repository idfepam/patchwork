class_name UI
extends RefCounted
## The look of the interface (dark and warm, one gold accent) and small helpers for building it.

const BG := Color("14161c")
const PANEL := Color("1d2029")
const PANEL2 := Color("262a36")
const BORDER := Color("333848")
const TEXT := Color("e8eaf0")
const MUTED := Color("9aa1b3")
const GOLD := Color("f5b942")
const GOOD := Color("a6d854")
const BAD := Color("ff7b7b")
const RES_COL := {"blood": Color("ff7b7b"), "toxin": Color("a6d854"), "charge": Color("ffe04d")}
const KIN_COL := {
	"Beast": Color("c8743a"), "Cold-blood": Color("7fa23c"), "Sea": Color("3aa6b9"), "Bug": Color("d9a21b"),
	"Machine": Color("8f9cab"), "Fungus": Color("d8c9a8"), "Plant": Color("4f9a4a"),
}
const HABITAT_COL := {
	"nest": [Color("3b4252"), Color("4a5a3c")], "swamp": [Color("33423a"), Color("44553a")], "hunt": [Color("4a4636"), Color("6b6a3f")],
	"reef": [Color("2f4656"), Color("3f6470")], "tar": [Color("33303a"), Color("3d3a40")], "bone": [Color("4a443f"), Color("6e665a")],
	"over": [Color("2f4634"), Color("3f6a3c")],
}
const FLOW_TEXT := {
	"none": "", "spill": "made, but nothing eats it: it spills", "starved": "eaten, but nothing makes it",
	"apart": "made and eaten, but they do not touch", "surplus": "more made than eaten: some spills",
	"short": "more eaten than made: eaters go hungry", "balanced": "balanced",
}

static var _theme: Theme


static func box(bg: Color, border: Color = BORDER, radius: int = 8, pad: int = 12, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = _font(500)
	t.default_font_size = 18
	t.set_font("bold_font", "RichTextLabel", _font(700))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	t.set_stylebox("normal", "Button", box(PANEL2, BORDER, 6, 10))
	t.set_stylebox("hover", "Button", box(PANEL2.lightened(0.08), MUTED, 6, 10))
	t.set_stylebox("pressed", "Button", box(PANEL2.darkened(0.15), GOLD, 6, 10))
	t.set_stylebox("disabled", "Button", box(PANEL.darkened(0.1), BORDER.darkened(0.2), 6, 10))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), GOLD, 6, 10, 2))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.35))
	t.set_stylebox("panel", "TooltipPanel", box(Color("0e1015"), BORDER, 6, 10))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 16)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 4, 3))
	t.set_stylebox("grabber", "VScrollBar", box(BORDER, BORDER, 4, 3))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(MUTED, MUTED, 4, 3))
	t.set_constant("separation", "HBoxContainer", 10)
	t.set_constant("separation", "VBoxContainer", 8)
	_theme = t
	return t


## The interface font, from the system for now (the game will ship its own).
static func _font(weight: int) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "Helvetica Neue", "Noto Sans", "Arial"])
	f.font_weight = weight
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return f


static func label(text: String, size: int = 18, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrap(text: String, size: int = 16, color: Color = MUTED) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Text with [b] and [color] in it. Words for resources are tinted in their colour.
static func rich(bbcode: String, size: int = 16, color: Color = TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.text = tint(bbcode)
	return r


static func tint(text: String) -> String:
	for res: String in Rules.RES:
		var word: String = Rules.RES[res]
		text = text.replace(word, "[color=#%s]%s[/color]" % [RES_COL[res].to_html(false), word])
	return text


static func button(text: String, primary: bool = false, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.add_theme_stylebox_override("normal", box(GOLD, GOLD.darkened(0.25), 6, 12))
		b.add_theme_stylebox_override("hover", box(GOLD.lightened(0.15), GOLD, 6, 12))
		b.add_theme_stylebox_override("pressed", box(GOLD.darkened(0.15), GOLD, 6, 12))
		b.add_theme_stylebox_override("disabled", box(PANEL2, BORDER, 6, 12))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color("1a1408"))
	return b


static func panel(bg: Color = PANEL, pad: int = 14, border: Color = BORDER, radius: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, border, radius, pad))
	return p


static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer(expand: bool = true, min_size: Vector2 = Vector2.ZERO) -> Control:
	var c := Control.new()
	c.custom_minimum_size = min_size
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func heading(text: String) -> Label:
	var l := label(text.to_upper(), 14, MUTED)
	return l


static func fill(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func kin_tag(kinds: Array) -> String:
	var bits: PackedStringArray = []
	for kd: String in kinds:
		bits.append("[color=#%s]%s[/color]" % [KIN_COL[kd].to_html(false), kd])
	return " + ".join(bits)


## The lines that say what a part does, as BBCode.
static func part_lines(p: Dictionary) -> String:
	var lines: PackedStringArray = []
	for r: Dictionary in _unique_rules(p):
		lines.append(Rules.rule_text(r))
	var stats := Rules.describe(p.stats)
	if stats != "":
		lines.append("[color=#%s]%s[/color]" % [MUTED.to_html(false), stats])
	if lines.is_empty():
		lines.append("[color=#%s]No ability.[/color]" % MUTED.to_html(false))
	return "\n".join(lines)


static func _unique_rules(p: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for r: Dictionary in p.rules:
		var key := Rules.rule_text(r)
		if not seen.has(key):
			seen[key] = true
			out.append(r)
	return out


static func part_tooltip(p: Dictionary) -> String:
	var plain := part_lines(p)
	var rx := RegEx.new()
	rx.compile("\\[/?[a-z]+[^\\]]*\\]")
	plain = rx.sub(plain, "", true)
	var trait_lines: PackedStringArray = []
	for kd: String in p.kinds:
		var kg: Dictionary = Rules.KINGDOM_BY_ID[kd]
		trait_lines.append("%s · %s: %s" % [kd, kg["trait"], kg.text])
	return "%s\n%s\n%s" % [p.name, plain, "\n".join(trait_lines)]
