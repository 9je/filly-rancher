extends RefCounted
## THE LETTERS OF DERPY'S ROUND (world/mail_round.gd): an envelope with a heart on its back and, on
## its front, a stamp with a picture of a pony and three address lines with nothing on them. One kind
## is written TO her, and shows her as she was; the other is what comes back, and every picture that
## comes back is the same smile.
##   envelope([coat hex, mane hex], thanks)   standing, its picture toward +z, its middle at 0
##
## The pictures are of the ponies themselves (world/stamp_baker.gd, 2026-12-24; the owner on the drawn
## faces that were here: "looked like shit"). They are taken one at a time, ahead: ahead() asks for them.
## Until hers is there, a letter has a heart on its stamp, or a sun; it changes by itself.

const GameProps := preload("res://world/game_props.gd")
const Recital := preload("res://world/recital.gd")
const Baker := preload("res://world/stamp_baker.gd")
const DERPY: Array = ["bdc3d0", "f9f9ba"]
const CREAM := Color("fdf6e3")
## The sheet, 450 x 310 units, and the picture on its stamp.
const SCALE := 1.6
const WINDOW := Rect2(193, 32, 222, 246)
## So many letters are kept (1.9 MB each).
const KEEPS := 24

## Colors with nopony on record: a body for them, by turns.
const BODIES: Array = [["cheerilee", "earth"], ["lyra", "unicorn"], ["cloudchaser", "pegasus"], ["carrottop", "earth"], ["minuette", "unicorn"], ["berrypunch", "earth"], ["milkyway", "earth"], ["redheart", "earth"]]
const EYES: Array[String] = ["3f8fd0", "4fa05a", "8a58b8", "c0703a", "b84a78"]
## The four she has letters for when you have sent nopony (mail_round.gd STRANGERS).
const STRANGERS := {
	"f2b8a0 7a4a8c": {"donor": "cheerilee", "race": "earth", "mane2": "a86ab8", "eyes": "4fa05a"},
	"a8d8c0 e8823c": {"donor": "lyra", "race": "unicorn", "mane2": "f8b45c", "eyes": "c0703a"},
	"f4e6b0 4a7ab8": {"donor": "cloudchaser", "race": "pegasus", "mane2": "86b4e0", "eyes": "3f8fd0"},
	"c8a8e0 f0d060": {"donor": "carrottop", "race": "earth", "mane2": "f8e8a0", "eyes": "8a58b8"},
}

## "coat mane": what she looked like (PonyLook.to_dict), for those the save remembers (know()).
static var _looks := {}
## Letter -> its material. A picture that comes later is put into it.
static var _pics: Dictionary = {}
## Letters with their picture on: [colors, thanks].
static var _done: Array = []
static var _blank: ImageTexture


static func envelope(colors: Array, thanks: bool) -> Node3D:
	var root := Node3D.new()
	var n := GameProps.make(&"letter")
	root.add_child(n)
	n.rotation.x = -PI * 0.5
	# (As paper is: it was as thick as a slab of bread. Owner 2026-12-24, "shit graphics".)
	n.scale.y = 0.32
	var pic := MeshInstance3D.new()
	pic.name = "Picture"
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.31)
	pic.mesh = q
	pic.material_override = paper(colors, thanks)
	pic.position.z = 0.0135
	pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pic)
	return root


## The save's own record of everypony sent, for the pictures.
static func know(story: Object) -> void:
	if story != null:
		_looks.merge(Recital.sent_records(story), true)


## These will be wanted soon.
static func ahead(letters: Array, thanks: bool) -> void:
	for c: Array in letters:
		paper(c, thanks)


## One of the letters there are already, for a scene with many of them: the `n`th, round and round.
static func some(n: int, thanks: bool) -> Array:
	var have := _done.filter(func(d: Array) -> bool: return d[1] == thanks and d[0] != DERPY)
	if have.size() >= 3:
		return have[posmod(n, have.size())][0]
	return Recital.COLORS[["lyra", "berrypunch", "minuette", "bonbon"][posmod(n, 4)]]


static func has_picture(colors: Array, thanks: bool) -> bool:
	return [colors, thanks] in _done


static func _key(colors: Array, thanks: bool) -> String:
	return "%s %s %s" % [colors[0], colors[1], thanks]


static func paper(colors: Array, thanks: bool) -> StandardMaterial3D:
	var key := _key(colors, thanks)
	if _pics.has(key):
		return _pics[key]
	if _blank == null:
		var img := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(CREAM)
		_blank = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _blank
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# White under the day's own exposure, beside the envelope's rim (it came out gray).
	m.albedo_color = Color(1.15, 1.14, 1.13)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_pics[key] = m
	if _pics.size() > KEEPS:
		var old: String = _pics.keys()[0]
		_pics.erase(old)
		_done = _done.filter(func(d: Array) -> bool: return _key(d[0], d[1]) != old)
	Baker.ask(colors.duplicate(), thanks, who(colors), m)
	return m


## stamp_baker.gd: her picture is on it.
static func landed(colors: Array, thanks: bool) -> void:
	if not has_picture(colors, thanks):
		_done.append([colors, thanks])


## Who has these colors? {"id": a named pony} or {"look": PonyLook.to_dict()}, the fullest there is.
static func who(colors: Array) -> Dictionary:
	for id: String in Recital.COLORS:
		if Recital.COLORS[id] == colors:
			return {"id": id}
	var key := "%s %s" % [colors[0], colors[1]]
	if _looks.has(key):
		return {"look": _looks[key]}
	var h := absi(hash(key))
	var b: Array = BODIES[h % BODIES.size()]
	var look := {"v": PonyLook.VERSION, "donor": b[0], "race": b[1], "coat": colors[0], "mane": colors[1], "tail": colors[1],
		"mane2": Color.html(str(colors[1])).lightened(0.22).to_html(false), "eyes": EYES[(h / 8) % EYES.size()]}
	look.merge(STRANGERS.get(key, {}), true)
	return {"look": look}


## WORKER THREAD. A sheet with nopony on it.
static func sheet(thanks: bool) -> Image:
	var img := Image.new()
	img.load_svg_from_string(_svg(thanks), SCALE)
	img.convert(Image.FORMAT_RGBA8)
	return img


## WORKER THREAD. The sheet with her picture on its stamp, ready for the card.
static func compose(on: Image, picture: Image) -> Image:
	var out := on.duplicate() as Image
	if picture != null and not picture.is_empty():
		var w := Rect2i(Rect2(WINDOW.position * SCALE, WINDOW.size * SCALE))
		var p := picture.duplicate() as Image
		p.convert(Image.FORMAT_RGBA8)
		p.resize(w.size.x, w.size.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(p, Rect2i(Vector2i.ZERO, w.size), w.position)
	out.generate_mipmaps()
	return out


static func _svg(thanks: bool) -> String:
	var a := "f6b13c" if thanks else "e58a9c"
	var b := "ffd970" if thanks else "7fb4dc"
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='450' height='310' viewBox='0 0 450 310'>"
	s += "<rect width='450' height='310' fill='#fdf6e3'/>"
	# Airmail stripes round the edge.
	var n := 0
	for x in range(-20, 460, 20):
		var c := a if n % 2 == 0 else b
		s += "<path d='M%d 0 h11 l-7 9 h-11 Z M%d 301 h11 l-7 9 h-11 Z' fill='#%s'/>" % [x + 8, x + 8, c]
		n += 1
	for y in range(-10, 320, 20):
		var c := a if n % 2 == 0 else b
		s += "<path d='M0 %d v11 l9 -7 v-11 Z M441 %d v11 l9 -7 v-11 Z' fill='#%s'/>" % [y + 8, y + 8, c]
		n += 1
	s += "<rect x='9' y='9' width='432' height='292' fill='#fdf6e3'/>"
	# Where the address goes. Nothing is on it.
	for y: int in [168, 206, 244]:
		s += "<path d='M30 %d H%d' stroke='#cdb98e' stroke-width='4' stroke-linecap='round'/>" % [y, 158 if y < 240 else 118]
	# Its mark: a heart, or the sun of Sunny Acres.
	if thanks:
		for i in 12:
			var t := TAU * i / 12.0
			s += "<path d='M%f %f L%f %f' stroke='#eda83a' stroke-width='6' stroke-linecap='round'/>" % [88 + 37 * cos(t), 82 + 37 * sin(t), 88 + 47 * cos(t), 82 + 47 * sin(t)]
		s += "<circle cx='88' cy='82' r='28' fill='#ffd75e' stroke='#eda83a' stroke-width='5'/><path d='M75 88 Q88 102 101 88' fill='none' stroke='#b8741e' stroke-width='4.5' stroke-linecap='round'/><circle cx='79' cy='76' r='3.6' fill='#b8741e'/><circle cx='97' cy='76' r='3.6' fill='#b8741e'/>"
	else:
		s += "<path d='M88 116 C40 82 54 48 74 50 C82 51 87 57 88 64 C89 57 94 51 102 50 C122 48 136 82 88 116 Z' fill='#f3a3b4' stroke='#d9738a' stroke-width='4.5' stroke-linejoin='round'/>"
	# The stamp, its holes along the edge.
	var r := Rect2(179, 18, 250, 274)
	s += "<rect x='%f' y='%f' width='250' height='274' fill='#dccba6'/><rect x='%f' y='%f' width='250' height='274' fill='#ffffff'/>" % [r.position.x + 2.5, r.position.y + 3.5, r.position.x, r.position.y]
	for i in 21:
		var x := r.position.x + 250.0 * i / 20.0
		s += "<circle cx='%f' cy='%f' r='3.9' fill='#fdf6e3'/><circle cx='%f' cy='%f' r='3.9' fill='#f0e4c6'/>" % [x, r.position.y - 0.4, x, r.end.y + 1.2]
	for i in 23:
		var y := r.position.y + 274.0 * i / 22.0
		s += "<circle cx='%f' cy='%f' r='3.9' fill='#fdf6e3'/><circle cx='%f' cy='%f' r='3.9' fill='#f0e4c6'/>" % [r.position.x - 0.4, y, r.end.x + 1.2, y]
	# Till her picture comes.
	s += "<rect x='193' y='32' width='222' height='246' fill='#%s'/><circle cx='304' cy='155' r='88' fill='#%s'/>" % [["ffd75e", "ffe99a"] if thanks else ["a9d8f0", "c6e6f7"]][0]
	s += "<path d='M304 216 C218 156 244 96 278 100 C292 102 301 112 304 124 C307 112 316 102 330 100 C364 96 390 156 304 216 Z' fill='#%s'/>" % ("fff6d2" if thanks else "ffffff")
	return s + "</svg>"
