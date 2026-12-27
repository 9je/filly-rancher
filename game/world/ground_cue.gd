extends RefCounted
## A CUE PAINTED ON THE GROUND, NOT A HOOP STOOD ON IT (playtest 2026-12-20 M10: "circles
## appearing on the floor that are clipping through the ground, like it just looks like shit...
## It felt like Roblox"). A Decal projects straight down onto whatever ground is in its box, so
## the cue lies ON the grass, a slope or a bump and can never float over it or sink into it.
## Its picture is a soft pool of light with a faint brighter rim: a lit patch of grass (a
## spotlight on a stage), not a geometric ring. normal_fade keeps it off legs, fence posts and
## walls (anything not facing up).
##   var cue := GroundCue.make(Color(1, 0.85, 0.3), 1.0)   # radius in metres
##   parent.add_child(cue); cue.global_position = spot     # the ground point
## Move it like any node; set_radius()/set_color() restyle it; it is a Decal.

const PicturesScript := preload("res://systems/pictures.gd")
const SIZE := 128
## The box reaches this far above and below the spot, so a cue on a slope still meets the
## ground across its whole width.
const REACH := 1.6

static var _tex: ImageTexture = null
static var _glow: ImageTexture = null


## The shared picture: white, alpha falls off from a soft rim to a gentle middle.
static func texture() -> ImageTexture:
	if _tex == null:
		var two := PicturesScript.take("cue", _draw_cue)
		_tex = ImageTexture.create_from_image(two[0])
		_glow = ImageTexture.create_from_image(two[1])
	return _tex


## All of them, for systems/pictures.gd to draw while the game loads.
static func pictures() -> Dictionary:
	var all := {"cue": _draw_cue, "splash": _draw_splash, "drop_gold": _draw_drop.bind(true), "drop_red": _draw_drop.bind(false)}
	for half: float in [deg_to_rad(30.0), 0.5, 0.42]:
		all["beam%d" % roundi(half * 1000.0)] = _draw_beam.bind(half)
	for kind: StringName in [&"puff", &"heart", &"star", &"ring", &"hoof", &"hoop", &"arrow"]:
		all[kind] = _draw_picture.bind(kind)
	return all


static func _draw_cue() -> Array:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var c := (SIZE - 1) * 0.5
	for y in SIZE:
		for x in SIZE:
			var r := Vector2(x - c, y - c).length() / c
			# A soft middle (0.35) rising to a feathered rim at 0.85, nothing past 1.
			var middle := 0.35 * (1.0 - smoothstep(0.75, 1.0, r))
			var rim := exp(-pow((r - 0.84) / 0.07, 2.0)) * 0.75
			var a := clampf(middle + rim, 0.0, 1.0) * (1.0 - smoothstep(0.93, 1.0, r))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	# Emission ignores alpha: its own copy carries the falloff in the colour (premultiplied),
	# or the glow would light the decal's whole square box.
	var glow := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var a := img.get_pixel(x, y).a
			glow.set_pixel(x, y, Color(a, a, a, a))
	return [img, glow]


static func glow_texture() -> ImageTexture:
	texture()
	return _glow


static func make(color: Color, radius: float, glow := 1.2) -> Decal:
	var d := Decal.new()
	d.name = "GroundCue"
	d.texture_albedo = texture()
	d.texture_emission = glow_texture()
	d.emission_energy = glow
	d.albedo_mix = 1.0
	d.normal_fade = 0.55
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.cull_mask &= ~(1 << 18)  # Not on game_props.gd no_cues() props.
	set_color(d, color)
	set_radius(d, radius)
	return d


## SOMETHING IS COMING DOWN HERE, AND WHEN (2026-12-25: a cue that grew with the fall was smallest just when it had most
## to say, and the dark one for a barrel looked like the shadow of a tree). The rim is there at its full size from the
## first; what is inside fills it, and when it is full it is down (drop_at()). Gold: be here. Red, crossed out: do not.
static func drop(good: bool, radius: float) -> Node3D:
	var n := Node3D.new()
	var key := "drop_gold" if good else "drop_red"
	if not _drops.has(key):
		_drops[key] = PicturesScript.take(key, _draw_drop.bind(good)).map(func(i: Image) -> ImageTexture: return ImageTexture.create_from_image(i))
	var two: Array = _drops[key]
	for i in 2:
		var d := make(Color.WHITE, radius, 1.3 if good else 1.0)
		d.texture_albedo = two[i * 2]
		d.texture_emission = two[i * 2 + 1]
		n.add_child(d)
	drop_at(n, 0.0)
	return n


static func drop_at(n: Node3D, k: float) -> void:
	var s := lerpf(0.12, 1.0, clampf(k, 0.0, 1.0))
	(n.get_child(1) as Node3D).scale = Vector3(s, 1.0, s)


static var _drops: Dictionary = {}


## [rim, its light, filling, its light]
static func _draw_drop(good: bool) -> Array:
	var rim_c := Color(1.0, 0.8, 0.2) if good else Color(0.95, 0.05, 0.1)
	var in_c := Color(1.0, 0.9, 0.4) if good else Color(0.28, 0.02, 0.08)
	var out := []
	for rim: bool in [true, false]:
		var paint := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var glow := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var c := (SIZE - 1) * 0.5
		var col := rim_c if rim else in_c
		for y in SIZE:
			for x in SIZE:
				var r := Vector2(x - c, y - c).length() / c
				var a := exp(-pow((r - 0.88) / 0.055, 2.0)) if rim else (0.7 if good else 0.82) * (1.0 - smoothstep(0.78, 0.9, r))
				# (A cross over the red one, from the first: three or four lie on the grass at once, and by color alone, in
				# the yellow light of the gold ones, it was a guess. 2026-12-25)
				var cross := 0.0
				if rim and not good:
					var u := (x - c) / c
					var v := (y - c) / c
					cross = (1.0 - smoothstep(0.075, 0.105, minf(absf(u - v), absf(u + v)) * 0.7071)) * (1.0 - smoothstep(0.62, 0.68, r))
					a = maxf(a, cross)
				a *= 1.0 - smoothstep(0.95, 1.0, r)
				paint.set_pixel(x, y, Color(col.r, col.g, col.b, a))
				# (The dark of the red one gives no light.)
				var g := a if rim or good else 0.0
				glow.set_pixel(x, y, Color(col.r * g, col.g * g, col.b * g, g))
		out.append(paint)
		out.append(glow)
	return out


static func set_radius(d: Decal, radius: float) -> void:
	d.size = Vector3(radius * 2.0, REACH * 2.0, radius * 2.0)


static func set_color(d: Decal, color: Color) -> void:
	d.modulate = color


static var _pictures: Dictionary = {}


## A soft white picture for a glowing billboard: &"heart", &"star" (a four-point twinkle), &"puff"
## (a lumpy little cloud of steam or dust), &"ring", and &"hoof" (a horseshoe print for a Decal:
## its colour carries the falloff too, so it can be the decal's glow as well).
## Tinted by the sprite's modulate. Never a ball or a disc (M10).
static func picture(kind: StringName) -> ImageTexture:
	if not _pictures.has(kind):
		_pictures[kind] = ImageTexture.create_from_image(PicturesScript.take(kind, _draw_picture.bind(kind))[0])
	return _pictures[kind]


static func _draw_picture(kind: StringName) -> Array:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var c := (SIZE - 1) * 0.5
	for y in SIZE:
		for x in SIZE:
			var u := (x - c) / c
			var v := (c - y) / c
			var a := 0.0
			if kind == &"heart":
				# The classic implicit heart, feathered at its edge.
				var hx := u * 1.25
				var hy := v * 1.25 + 0.25
				var f := pow(hx * hx + hy * hy - 1.0, 3.0) - hx * hx * hy * hy * hy
				a = 1.0 - smoothstep(-0.02, 0.02, f)
			elif kind == &"puff":
				# Five soft lobes melted together.
				for b: Vector3 in [Vector3(0, -0.12, 0.5), Vector3(-0.38, -0.1, 0.36), Vector3(0.38, -0.14, 0.38), Vector3(-0.14, 0.28, 0.38), Vector3(0.24, 0.22, 0.34)]:
					var d := Vector2(u - b.x, v - b.y).length() / b.z
					a = maxf(a, 1.0 - smoothstep(0.55, 1.15, d))
			elif kind == &"ring":
				var rr := sqrt(u * u + v * v)
				a = exp(-pow((rr - 0.78) / 0.09, 2.0)) + 0.35 * exp(-pow((rr - 0.45) / 0.07, 2.0))
			elif kind == &"hoop":
				# One crisp band, its middle at 0.88 of the picture: two of them can be laid on each other.
				a = exp(-pow((sqrt(u * u + v * v) - 0.88) / 0.05, 2.0))
			elif kind == &"arrow":
				# A fat one, pointing down, with round corners: the distance to its outline.
				var d := 9.0
				var tip: Array[Vector2] = [Vector2(0, -0.78), Vector2(0.66, -0.02), Vector2(0.28, -0.02), Vector2(0.28, 0.74), Vector2(-0.28, 0.74), Vector2(-0.28, -0.02), Vector2(-0.66, -0.02)]
				var p := Vector2(u, v)
				for i in tip.size():
					d = minf(d, Geometry2D.get_closest_point_to_segment(p, tip[i], tip[(i + 1) % tip.size()]).distance_to(p))
				if Geometry2D.is_point_in_polygon(p, PackedVector2Array(tip)):
					d = -d
				a = 1.0 - smoothstep(0.13, 0.16, d)
				# Its rim is dark, whatever color it is given.
				var ink := smoothstep(0.02, 0.05, d)
				img.set_pixel(x, y, Color(1, 1, 1, a).lerp(Color(0.3, 0.13, 0.1, a), ink))
				continue
			elif kind == &"hoof":
				# A horseshoe, open at the heel (toward +z on the ground, behind her).
				var q := Vector2(u * 1.1, v - 0.05)
				var arc := absf(q.length() - 0.62)
				a = (1.0 - smoothstep(0.13, 0.2, arc)) * smoothstep(-0.62, -0.5, v)
			else:
				# A twinkle: a bright core and four tapering rays.
				var r := sqrt(u * u + v * v)
				var core := exp(-r * r / 0.02)
				var rays := exp(-absf(u) * 22.0) * (1.0 - absf(v)) + exp(-absf(v) * 22.0) * (1.0 - absf(u))
				var halo := exp(-r * r / 0.12) * 0.35
				a = clampf(core + rays * 0.9 + halo, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, r))
			img.set_pixel(x, y, Color(a, a, a, a) if kind == &"hoof" else Color(1, 1, 1, a))
	return [img]


static var _beams: Dictionary = {}


## What somepony sees, painted on the grass like a searchlight's sweep, `half` radians to each
## side of straight ahead (up in the picture, -z on the ground): crisp sides, a bright far edge,
## faint range arcs. `lit`: the copy for a decal's glow (light has no alpha: its falloff is in the
## color). Bon Bon's game, and the late cart's lantern.
static func beam(half: float, lit := false) -> ImageTexture:
	var key := roundi(half * 1000.0)
	if not _beams.has(key):
		var two := PicturesScript.take("beam%d" % key, _draw_beam.bind(half))
		_beams[key] = [ImageTexture.create_from_image(two[0]), ImageTexture.create_from_image(two[1])]
	return _beams[key][1 if lit else 0]


static func _draw_beam(half: float) -> Array:
	var n := 256
	var paint := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var glow := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := (n - 1) * 0.5
	for y in n:
		for x in n:
			var u := (x - c) / c
			var v := (c - y) / c
			var r := sqrt(u * u + v * v)
			# Distance in from the nearer side, so the edge line is one width all along.
			var off := (half - absf(atan2(u, v))) * r
			if off <= -0.02 or r > 1.0:
				continue
			var fade := smoothstep(-0.012, 0.012, off) * (1.0 - smoothstep(0.97, 1.0, r))
			var g := 0.3 + 0.3 * r * r
			g = maxf(g, 0.8 * exp(-pow(off / 0.018, 2.0)))
			g = maxf(g, 0.95 * exp(-pow((r - 0.955) / 0.022, 2.0)))
			for arc: float in [0.35, 0.65]:
				g = maxf(g, 0.45 * exp(-pow((r - arc) / 0.01, 2.0)))
			g = clampf(g, 0.0, 1.0) * fade
			paint.set_pixel(x, y, Color(1, 1, 1, g))
			glow.set_pixel(x, y, Color(g, g, g, g))
	return [paint, glow]


## The paint on the grass before Trixie's cabinet (world/vanishing_cabinet.gd).
static func _draw_splash() -> Array:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var glow := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.012
	var bands: Array[Color] = [Color(0.95, 0.27, 0.32), Color(1.0, 0.6, 0.2), Color(1.0, 0.86, 0.28),
		Color(0.4, 0.82, 0.42), Color(0.3, 0.64, 1.0), Color(0.66, 0.45, 0.95)]
	var drops: Array[Vector3] = [Vector3(0.78, 0.3, 0.09), Vector3(-0.7, 0.55, 0.07), Vector3(-0.82, -0.25, 0.08),
		Vector3(0.35, -0.85, 0.07), Vector3(0.62, -0.66, 0.05), Vector3(0.1, 0.9, 0.06)]
	for y in n:
		for x in n:
			var p := Vector2(x, y) / float(n) * 2.0 - Vector2.ONE
			var a := p.angle()
			var edge := 0.62 + 0.1 * sin(a * 5.0 + 0.6) + 0.06 * sin(a * 9.0 + 2.0) + 0.05 * sin(a * 2.0)
			var r := p.length()
			var k := 1.0 - smoothstep(edge - 0.015, edge + 0.015, r)
			for d in drops:
				k = maxf(k, 1.0 - smoothstep(d.z - 0.012, d.z + 0.012, p.distance_to(Vector2(d.x, d.y))))
			var w := fposmod((r * 1.05 + noise.get_noise_2d(x, y) * 0.55 + a / TAU * 0.35) * 6.0, 6.0)
			var c := bands[int(w) % 6].lerp(bands[(int(w) + 1) % 6], smoothstep(0.8, 1.0, w - floorf(w)))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, k * 0.94))
			glow.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k, k))
	img.generate_mipmaps()
	glow.generate_mipmaps()
	return [img, glow]
