class_name Kit
extends RefCounted
## The interface's frames and buttons: "grown, not manufactured". Each piece is a small SVG
## drawn here and stretched as a nine-patch, so it stays crisp and every panel is the same.

const INK := "#0a0c11"
const SLATE := "#1b1f2b"
const SLATE_LINE := "#343b4f"
const BONE := "#dccfae"
const HORN := "#5b4638"
const HORN_LIGHT := "#8a6c58"
const HORN_DARK := "#3d2f27"
const DEEP := "#161922"

static var _boxes := {}
static var _tex := {}


static func _texture(key: String, inner: String, size: int) -> Texture2D:
	if not _tex.has(key):
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">%s</svg>' % [size, size, size, size, inner], 1.0)
		_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key]


static func _nine(key: String, inner: String, size: int, cut: Array, pad: Array, grow: int = 0) -> StyleBoxTexture:
	if not _boxes.has(key):
		var s := StyleBoxTexture.new()
		s.texture = _texture(key, inner, size)
		s.texture_margin_left = cut[0]
		s.texture_margin_top = cut[1]
		s.texture_margin_right = cut[2]
		s.texture_margin_bottom = cut[3]
		s.content_margin_left = pad[0]
		s.content_margin_top = pad[1]
		s.content_margin_right = pad[2]
		s.content_margin_bottom = pad[3]
		s.set_expand_margin_all(grow)
		_boxes[key] = s
	return _boxes[key]


## A bone bracket on a corner. flip: which corner of a box of the given size.
static func _cap(size: float, corner: int, at: float = 2.5, arm: float = 17.0) -> String:
	var t: String = ["", "translate(%s 0) scale(-1 1)" % size, "translate(0 %s) scale(1 -1)" % size, "translate(%s %s) scale(-1 -1)" % [size, size]][corner]
	var d := "M%s %s V%s Q%s %s %s %s H%s" % [at, at + arm, at + 6.5, at, at, at + 6.5, at, at + arm]
	return '<g transform="%s" fill="none" stroke-linecap="round"><path d="%s" stroke="%s" stroke-width="9"/><path d="%s" stroke="%s" stroke-width="5"/></g>' % [t, d, INK, d, BONE]


static func _caps(size: float, at: float = 2.5) -> String:
	return _cap(size, 0, at) + _cap(size, 1, at) + _cap(size, 2, at) + _cap(size, 3, at)


## A side panel: a slab of dark hide with bone caps on its corners.
static func panel(pad: int = 14, fill: String = SLATE) -> StyleBoxTexture:
	var svg := '<rect x="2.5" y="2.5" width="67" height="67" rx="9" fill="%s" stroke="%s" stroke-width="3"/>' % [fill, INK]
	svg += '<rect x="6" y="6" width="60" height="60" rx="6" fill="none" stroke="%s" stroke-width="1.5"/>' % SLATE_LINE
	svg += _caps(72.0)
	return _nine("panel|%d|%s" % [pad, fill], svg, 72, [28, 28, 28, 28], [pad, pad, pad, pad])


## Just the rim of a panel (ink line and bone caps), to lay over a picture.
static func rim() -> StyleBoxTexture:
	var svg := '<rect x="2.500" y="2.500" width="67" height="67" rx="9" fill="none" stroke="%s" stroke-width="5"/>' % INK
	svg += '<rect x="6" y="6" width="60" height="60" rx="6" fill="none" stroke="%s" stroke-width="1.500"/>' % SLATE_LINE
	svg += _caps(72.0)
	return _nine("rim", svg, 72, [28, 28, 28, 28], [0, 0, 0, 0])


## A card: the same slab with a border in the given colour (a kingdom, or gold when chosen).
static func card(line: Color, pad: int = 14, caps: bool = true) -> StyleBoxTexture:
	var col := "#" + line.to_html(false)
	var svg := '<rect x="2.5" y="2.5" width="67" height="67" rx="9" fill="%s" stroke="%s" stroke-width="3"/>' % ["#202532", INK]
	svg += '<rect x="5.5" y="5.5" width="61" height="61" rx="6.500" fill="none" stroke="%s" stroke-width="2.500"/>' % col
	if caps:
		svg += _caps(72.0)
	return _nine("card|%s|%d|%s" % [col, pad, caps], svg, 72, [28, 28, 28, 28], [pad, pad, pad, pad])


## A window: a heavier frame of dark horn, bone caps on its corners and a horn sweeping up
## and out from each top corner. strip: the height of the band across the top.
static func window(strip: int = 44) -> StyleBoxTexture:
	var g := 42.0  # room around the frame for the horns
	var s := 244.0
	var a := g
	var b := s - g
	var svg := ""
	for side in 2:
		var t := "" if side == 0 else ' transform="translate(%s 0) scale(-1 1)"' % s
		# The horn: thick where it grows from the corner, a point at the top.
		svg += '<g%s><path d="M%s %s C%s %s %s %s %s %s C%s %s %s %s %s %s Z" fill="%s" stroke="%s" stroke-width="3.500" stroke-linejoin="round"/>' % [
			t, a + 40, a + 6, a + 34, a - 22, a + 2, a - 32, a - 30, a - 38, a - 18, a - 20, a - 10, a + 6, a + 6, a + 40, BONE, INK]
		svg += '<path d="M%s %s C%s %s %s %s %s %s" fill="none" stroke="%s" stroke-width="4" stroke-linecap="round"/></g>' % [a + 26, a - 4, a + 12, a - 14, a - 6, a - 22, a - 20, a - 28, "#b9aa86"]
	svg += '<rect x="%s" y="%s" width="%s" height="%s" rx="14" fill="%s"/>' % [a, a, b - a, b - a, INK]
	svg += '<rect x="%s" y="%s" width="%s" height="%s" rx="11" fill="%s"/>' % [a + 3, a + 3, b - a - 6, b - a - 6, HORN]
	svg += '<rect x="%s" y="%s" width="%s" height="3" rx="1.500" fill="%s"/>' % [a + 12, a + 5.5, b - a - 24, HORN_LIGHT]
	svg += '<rect x="%s" y="%s" width="%s" height="4" rx="2" fill="%s"/>' % [a + 12, b - 9.5, b - a - 24, HORN_DARK]
	var top := a + strip
	svg += '<rect x="%s" y="%s" width="%s" height="%s" rx="6" fill="%s" stroke="%s" stroke-width="2.500"/>' % [a + 10, top, b - a - 20, b - 10 - top, DEEP, INK]
	for corner in 4:
		svg += _cap(s, corner, g - 1.5, 22.0)
	var edge := int(g) + 44
	return _nine("window|%d" % strip, svg, int(s), [edge, int(g) + strip + 14, edge, edge], [10, 0, 10, 10], int(g))


static func _button(key: String, fill: String, top: String, bottom: String, line: String = "", line_w: float = 1.5) -> StyleBoxTexture:
	var svg := '<rect x="1.500" y="1.500" width="45" height="45" rx="7" fill="%s" stroke="%s" stroke-width="3"/>' % [fill, INK]
	if top != "":
		svg += '<rect x="4.500" y="4" width="39" height="3" rx="1.500" fill="%s"/>' % top
	if bottom != "":
		svg += '<path d="M3 38.500H45V40Q45 45 40 45H8Q3 45 3 40Z" fill="%s"/>' % bottom
	if line != "":
		svg += '<rect x="4.250" y="4.250" width="39.500" height="39.500" rx="4.500" fill="none" stroke="%s" stroke-width="%s"/>' % [line, line_w]
	return _nine("button|" + key, svg, 48, [13, 13, 13, 13], [16, 8, 16, 9])


## The four states of a button. kind: main (amber resin) | plain (dark horn) | chosen (plain, gold line).
static func button(kind: String, state: String) -> StyleBoxTexture:
	var key := kind + "|" + state
	match key:
		"main|normal": return _button(key, "#f5b942", "#ffd978", "#cf9226")
		"main|hover": return _button(key, "#ffc95a", "#ffe7a6", "#dba033")
		"main|pressed": return _button(key, "#d79d30", "#b58224", "")
		"main|disabled": return _button(key, "#262a36", "", "", "#3a4154")
		"plain|normal": return _button(key, "#232838", "", "", "#3e465c")
		"plain|hover": return _button(key, "#2b3145", "", "", "#8b94aa")
		"plain|pressed": return _button(key, "#191d28", "", "", "#f5b942")
		"plain|disabled": return _button(key, "#1a1d27", "", "", "#2a2f3d")
		"chosen|normal", "chosen|hover", "chosen|pressed": return _button("chosen", "#232838", "", "", "#f5b942", 2.5)
		_: return _button("plain|normal", "#232838", "", "", "#3e465c")


## A tooltip: dark, with a bone line.
static func tooltip() -> StyleBoxFlat:
	var s := UI.box(Color("12141b"), Color(BONE), 9, 14, 2)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 4)
	return s
