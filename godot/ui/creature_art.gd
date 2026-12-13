class_name CreatureArt
extends RefCounted
## Turns the SVG fragments in data/art.json into textures. Every piece is drawn in the same
## 260x180 creature frame (plus a margin), so pieces line up when stacked at the same origin.

const MARGIN := 24.0     # frame units around the 260x180 frame
const RASTER := 3.0      # pixels per frame unit in the textures

static var A: Dictionary = {}
static var _cache: Dictionary = {}
static var _outline: Shader


static func _static_init() -> void:
	A = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))


static func frame_size() -> Vector2:
	return Vector2(A.frame[0] + MARGIN * 2.0, A.frame[1] + MARGIN * 2.0)


static func pt(v: Array) -> Vector2:
	return Vector2(v[0], v[1])


## A texture of an SVG fragment given in frame coordinates. box: the part of the frame to show
## (default: the whole frame with its margin).
static func texture(inner: String, box: Rect2 = Rect2(), raster: float = RASTER) -> Texture2D:
	if box.size == Vector2.ZERO:
		box = Rect2(Vector2(-MARGIN, -MARGIN), frame_size())
	var key := "%s|%s|%s" % [inner.hash(), box, raster]
	if _cache.has(key):
		return _cache[key]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s %s %s %s" width="%s" height="%s">%s</svg>' % [box.position.x, box.position.y, box.size.x, box.size.y, box.size.x, box.size.y, inner]
	var img := Image.new()
	var err := img.load_svg_from_string(svg, raster)
	if err != OK:
		push_error("Could not draw a creature piece: %s" % inner.left(80))
		img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	# Spread each shape's colour into the clear pixels round it, so a smoothed edge fades to that
	# colour and not to black: without this, every flap of skin showed a thin dark seam.
	img.fix_alpha_edges()
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func look(p: Dictionary) -> String:
	return p.get("look", p.id)  # a hybrid looks like the part whose body it kept


static func has_art(p: Dictionary) -> bool:
	return A.parts.has(look(p)) or A.bodies.has(look(p))


## The drawing of an outer part where it sits on the creature.
static func part_svg(p: Dictionary, socket: String) -> String:
	var art: Dictionary = A.parts.get(look(p), {})
	if art.is_empty():
		return ""
	if art.limb:
		return '<g transform="translate(%s %s)">%s</g>' % [A.at[socket][0], art.pin_y, art.svg]
	return art.svg


static func blank_svg(socket: String) -> String:
	if socket == "head":
		return '<g transform="translate(%s %s)">%s</g>' % [A.at.head[0], A.at.head[1], A.blank.head]
	if socket == "front" or socket == "hind":
		return '<g transform="translate(%s %s)">%s</g>' % [A.at[socket][0], A.at[socket][1], A.blank.limb]
	return ""


## A body with its flat shade: one light from above, with a hard edge.
static func body_svg(body_id: String) -> String:
	var b: Dictionary = A.bodies.get(body_id, {})
	if b.is_empty():
		return A.blank.body
	return '<defs><clipPath id="b">%s</clipPath></defs>%s<path d="%s" fill="#000" opacity=".12" clip-path="url(#b)"/>' % [b.svg, b.svg, A.shade]


## The flap of the body's skin that laps over a part's root.
static func cuff_svg(body_id: String, socket: String) -> String:
	var b: Dictionary = A.bodies.get(body_id, {})
	var cuff: String = b.cuffs.get(socket, "") if not b.is_empty() else ""
	if cuff == "":
		return ""
	# The cuff takes the body's flat shade too, so it reads as the same skin. Its first piece is its shape.
	var shape := cuff.substr(0, cuff.find("/>") + 2)
	return '<defs><clipPath id="c">%s</clipPath></defs>%s<path d="%s" fill="#000" opacity=".12" clip-path="url(#c)"/>%s' % [shape, shape, A.shade, cuff.substr(shape.length())]


static func ink(body_id: Variant) -> Color:
	return Color(A.bodies[body_id].ink) if body_id != null and A.bodies.has(body_id) else Color(A.blank.ink)


static func skin(body_id: Variant) -> Color:
	return Color(A.bodies[body_id].skin) if body_id != null and A.bodies.has(body_id) else Color(A.blank.skin)


## One ink line around whatever is drawn inside a CanvasGroup.
static func outline_material(ink_color: Color) -> ShaderMaterial:
	if _outline == null:
		_outline = load("res://ui/outline.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _outline
	m.set_shader_parameter("ink", ink_color)
	return m


## The part of the frame a part's picture takes up, for cards and lists.
static func icon_box(p: Dictionary) -> Rect2:
	match p.home:
		"head": return Rect2(146, 22, 96, 96)
		"core": return Rect2(57, 42, 136, 100)
		"tail": return Rect2(0, 20, 104, 128)
		"back": return Rect2(40, 6, 144, 104)
	return Rect2(-48, -32, 136, 104)  # a limb, drawn from its hip joint


static func icon_svg(p: Dictionary) -> String:
	if p.home == "core":
		return body_svg(look(p))
	var art: Dictionary = A.parts.get(look(p), {})
	return art.get("svg", "")
