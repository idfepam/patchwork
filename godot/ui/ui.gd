class_name UI
extends RefCounted
## The look of the interface (dark and warm, one gold accent) and small helpers for building it.

const BG := Color("14161c")
const PANEL := Color("1b1f2b")
const PANEL2 := Color("232838")
const BORDER := Color("3a4257")
const TEXT := Color("e8eaf0")
const MUTED := Color("9aa1b3")
const GOLD := Color("f5b942")
const GOOD := Color("a6d854")
const BAD := Color("ff7b7b")
const CREAM := Color("f1e6cf")
const BONE := Color("dccfae")
const INK := Color("0a0c11")
const STAGE := Color("11131a")
const RES_COL := {"blood": Color("ff7b7b"), "toxin": Color("a6d854"), "charge": Color("ffe04d")}
const KIN_COL := {
	"Beast": Color("c8743a"), "Cold-blood": Color("7fa23c"), "Sea": Color("3aa6b9"), "Bug": Color("d9a21b"),
	"Machine": Color("8f9cab"), "Fungus": Color("d8c9a8"), "Plant": Color("4f9a4a"),
}
## One colour per archetype, used for its name, its strain and its tags.
const ARCH_COL := {
	"bleed": Color("e0575b"), "venom": Color("a6d854"), "storm": Color("ffd93b"),
	"bulwark": Color("9fb0c4"), "endure": Color("6fd3b0"), "swarm": Color("e6a23c"),
}
const HABITAT_COL := {
	"nest": [Color("3b4252"), Color("4a5a3c")], "swamp": [Color("33423a"), Color("44553a")], "hunt": [Color("4a4636"), Color("6b6a3f")],
	"reef": [Color("2f4656"), Color("3f6470")], "tar": [Color("3a2a35"), Color("563641")], "bone": [Color("4a443f"), Color("6e665a")],
	"over": [Color("2f4634"), Color("3f6a3c")],
}
const FLOW_TEXT := {
	"none": "", "spill": "made, but nothing eats it: it spills", "starved": "eaten, but nothing makes it",
	"apart": "made and eaten, but they do not touch", "surplus": "more made than eaten: some spills",
	"short": "more eaten than made: eaters go hungry", "balanced": "balanced",
}

static var _theme: Theme
static var _fonts := {}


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
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "Button", Kit.button("plain", state))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", _font(600))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.35))
	t.set_stylebox("panel", "TooltipPanel", Kit.tooltip())
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 16)
	t.set_stylebox("scroll", "VScrollBar", box(Color("0e1016"), Color("0e1016"), 4, 4))
	t.set_stylebox("grabber", "VScrollBar", box(BORDER, BORDER, 4, 4))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(MUTED, MUTED, 4, 4))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(GOLD, GOLD, 4, 4))
	t.set_stylebox("normal", "LineEdit", box(Color("0e1016"), BORDER, 6, 10, 2))
	t.set_stylebox("focus", "LineEdit", box(Color("0e1016"), GOLD, 6, 10, 2))
	t.set_constant("separation", "HBoxContainer", 10)
	t.set_constant("separation", "VBoxContainer", 8)
	_theme = t
	return t


## The text font, from the system for now (the game will ship its own).
static func _font(weight: int) -> Font:
	if not _fonts.has(weight):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "Helvetica Neue", "Noto Sans", "Arial"])
		f.font_weight = weight
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		_fonts[weight] = f
	return _fonts[weight]


## The heading font: a sturdy serif with some character.
static func head_font() -> Font:
	if not _fonts.has("head"):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Superclarendon", "Rockwell", "Charter", "Georgia", "Cambria", "Noto Serif"])
		f.font_weight = 700
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_fonts["head"] = f
	return _fonts["head"]


## A heading in the display font.
static func title(text: String, size: int = 30, color: Color = CREAM) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", head_font())
	return l


## A label in the heavier weight of the text font.
static func strong(text: String, size: int = 18, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", _font(700))
	return l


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
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, Kit.button("main", state))
		b.add_theme_font_override("font", _font(700))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color("1a1408"))
	return b


## Marks a plain button as the chosen one of a group (a gold line), or takes the mark off.
static func choose(b: Button, on: bool = true) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		if on:
			b.add_theme_stylebox_override(state, Kit.button("chosen", state))
		else:
			b.remove_theme_stylebox_override(state)
	for c: String in ["font_color", "font_hover_color"]:
		if on:
			b.add_theme_color_override(c, GOLD)
		else:
			b.remove_theme_color_override(c)


## A big panel with bone caps on its corners (side panels, cards).
static func frame(pad: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.panel(pad))
	return p


## The dark stage a creature or a part stands on.
static func stage(pad: int = 4) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(STAGE, INK, 8, pad, 2))
	return p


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
	var l := label(text.to_upper(), 15, Color("c9cfdd"))
	l.add_theme_font_override("font", _font(600))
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
	for line: String in Rules.pas_lines(p):
		lines.append("[color=#%s]%s[/color]" % [Color("e8d9b5").to_html(false), line])
	var stats := Rules.describe(p.stats)
	if stats != "":
		lines.append("[color=#%s]%s[/color]" % [MUTED.to_html(false), stats])
	if lines.is_empty():
		lines.append("[color=#%s]No ability.[/color]" % MUTED.to_html(false))
	var tags := arch_tags(p)
	if tags != "":
		lines.append(tags)
	return "\n".join(lines)


## The archetypes a part belongs to, coloured, with its role: "Bleed maker · Swarm payoff".
static func arch_tags(p: Dictionary) -> String:
	var bits: PackedStringArray = []
	for a: String in p.get("arch", []):
		var id := a.trim_suffix("+").trim_suffix("*")
		var role := "maker" if a.ends_with("+") else "payoff"
		bits.append("[color=#%s]%s %s[/color]" % [ARCH_COL[id].to_html(false), Rules.ARCH_BY_ID[id].name, role])
	return " · ".join(bits)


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
	return "%s\n%s\n%s\n%s" % [p.name, plain, "\n".join(trait_lines), "Strains: parts of one archetype that touch each other. 3 in a row give a bonus, 5 a bigger one."]
