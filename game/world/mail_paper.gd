extends RefCounted
## THE LETTERS OF DERPY'S ROUND (world/mail_round.gd): an envelope with a heart on its back and a
## picture of a pony where the address should be. One kind is written TO her (a sky-blue stamp); the
## other is what comes back (a sunny one). Every picture that comes back is the same smile.
##   envelope([coat hex, mane hex], thanks)   standing, its picture toward +z, its middle at 0

const GameProps := preload("res://world/game_props.gd")
const DERPY: Array = ["bdc3d0", "f9f9ba"]
const PX := 256

static var _pics: Dictionary = {}


static func envelope(colors: Array, thanks: bool) -> Node3D:
	var root := Node3D.new()
	var n := GameProps.make(&"letter")
	root.add_child(n)
	n.rotation.x = -PI * 0.5
	var pic := MeshInstance3D.new()
	pic.name = "Picture"
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.31)
	pic.mesh = q
	pic.material_override = _paper(colors, thanks)
	pic.position.z = 0.036
	pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pic)
	return root


static func _paper(colors: Array, thanks: bool) -> StandardMaterial3D:
	var key := "%s %s %s" % [colors[0], colors[1], thanks]
	if _pics.has(key):
		return _pics[key]
	var img := Image.new()
	img.load_svg_from_string(_svg(str(colors[0]), str(colors[1]), thanks), 1.0)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.94, 0.93, 0.95)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_pics[key] = m
	return m


## 450 x 310: the paper, a line with nothing on it, and her on the stamp, smiling.
static func _svg(coat: String, mane: String, thanks: bool) -> String:
	var c := Color.html(coat)
	var h := Color.html(mane)
	var line := c.darkened(0.45).to_html(false)
	var hline := h.darkened(0.4).to_html(false)
	var shade := c.darkened(0.14).to_html(false)
	var hair := h.lightened(0.3).to_html(false)
	var back := "ffd75e" if thanks else "8fd4f2"
	var ray := "ffe99a" if thanks else "b5e4f8"
	var rays := ""
	if thanks:
		for i in 12:
			var a := TAU * i / 12.0
			var b := a + TAU / 24.0
			rays += "<path d='M225 165 L%f %f L%f %f Z' fill='#%s'/>" % [225 + 230 * cos(a), 165 + 230 * sin(a), 225 + 230 * cos(b), 165 + 230 * sin(b), ray]
	else:
		rays = "<circle cx='225' cy='165' r='105' fill='#%s'/>" % ray
	var derpy := coat == DERPY[0]
	var iris := "f5c02e" if derpy else "4a3a6a"
	# Hers look where they like.
	var l := Vector2(196, 158) if derpy else Vector2(203, 166)
	var r := Vector2(257, 176) if derpy else Vector2(247, 166)
	return """<svg xmlns='http://www.w3.org/2000/svg' width='450' height='310' viewBox='0 0 450 310'>
<rect width='450' height='310' fill='#fdf5de'/>
<clipPath id='s'><rect x='97' y='21' width='256' height='268' rx='10'/></clipPath>
<rect x='85' y='9' width='280' height='292' rx='12' fill='#ffffff' stroke='#d8c69c' stroke-width='4' stroke-dasharray='14 9'/>
<g clip-path='url(#s)'><rect x='97' y='21' width='256' height='268' fill='#{back}'/>{rays}
<path d='M140 300 C110 200 120 90 190 62 C250 36 330 70 334 150 C338 220 322 250 330 300 Z' fill='#{mane}' stroke='#{hline}' stroke-width='6'/>
<path d='M186 300 C190 262 192 250 200 236 L254 236 C262 252 262 268 268 300 Z' fill='#{shade}' stroke='#{line}' stroke-width='6'/>
<path d='M166 104 C156 70 160 48 170 36 C188 48 200 66 202 90 Z' fill='#{coat}' stroke='#{line}' stroke-width='6'/>
<path d='M284 104 C294 70 290 48 280 36 C262 48 250 66 248 90 Z' fill='#{coat}' stroke='#{line}' stroke-width='6'/>
<path d='M225 78 C290 78 306 126 302 166 C299 200 278 214 270 226 C258 246 192 246 180 226 C172 214 151 200 148 166 C144 126 160 78 225 78 Z' fill='#{coat}' stroke='#{line}' stroke-width='6'/>
<ellipse cx='194' cy='164' rx='27' ry='33' fill='#ffffff' stroke='#{line}' stroke-width='5'/>
<ellipse cx='256' cy='164' rx='27' ry='33' fill='#ffffff' stroke='#{line}' stroke-width='5'/>
<circle cx='{lx}' cy='{ly}' r='16' fill='#{iris}'/><circle cx='{rx}' cy='{ry}' r='16' fill='#{iris}'/>
<circle cx='{lx}' cy='{ly}' r='9' fill='#22222e'/><circle cx='{rx}' cy='{ry}' r='9' fill='#22222e'/>
<circle cx='{lhx}' cy='{lhy}' r='5' fill='#ffffff'/><circle cx='{rhx}' cy='{rhy}' r='5' fill='#ffffff'/>
<path d='M190 208 C204 232 246 232 260 208 Z' fill='#b8384f' stroke='#{line}' stroke-width='5' stroke-linejoin='round'/>
<path d='M150 150 C146 96 180 58 232 62 C286 66 302 108 300 146 C284 128 270 116 262 96 C250 120 228 132 206 134 C212 126 216 118 216 110 C196 134 170 138 150 150 Z' fill='#{mane}' stroke='#{hline}' stroke-width='6' stroke-linejoin='round'/>
<path d='M176 104 C190 84 214 76 236 80' fill='none' stroke='#{hair}' stroke-width='8' stroke-linecap='round'/></g>
<path d='M18 60 H70 M18 100 H70 M18 140 H70' stroke='#d8c69c' stroke-width='6' stroke-linecap='round'/></svg>""".format({
		"back": back, "rays": rays, "mane": mane, "coat": coat, "line": line, "hline": hline, "shade": shade, "hair": hair, "iris": iris,
		"lx": l.x, "ly": l.y, "rx": r.x, "ry": r.y, "lhx": l.x - 5, "lhy": l.y - 6, "rhx": r.x - 5, "rhy": r.y - 6})
