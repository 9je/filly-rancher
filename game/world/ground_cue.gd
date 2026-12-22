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

const SIZE := 128
## The box reaches this far above and below the spot, so a cue on a slope still meets the
## ground across its whole width.
const REACH := 1.6

static var _tex: ImageTexture = null
static var _glow: ImageTexture = null


## The shared picture: white, alpha falls off from a soft rim to a gentle middle.
static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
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
	_tex = ImageTexture.create_from_image(img)
	# Emission ignores alpha: its own copy carries the falloff in the colour (premultiplied),
	# or the glow would light the decal's whole square box.
	var glow := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var a := img.get_pixel(x, y).a
			glow.set_pixel(x, y, Color(a, a, a, a))
	_glow = ImageTexture.create_from_image(glow)
	return _tex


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
	if _pictures.has(kind):
		return _pictures[kind]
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
	var tex := ImageTexture.create_from_image(img)
	_pictures[kind] = tex
	return tex


static var _beams: Dictionary = {}


## What somepony sees, painted on the grass like a searchlight's sweep, `half` radians to each
## side of straight ahead (up in the picture, -z on the ground): crisp sides, a bright far edge,
## faint range arcs. `lit`: the copy for a decal's glow (light has no alpha: its falloff is in the
## color). Bon Bon's game, and the late cart's lantern.
static func beam(half: float, lit := false) -> ImageTexture:
	var key := roundi(half * 1000.0)
	if not _beams.has(key):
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
		_beams[key] = [ImageTexture.create_from_image(paint), ImageTexture.create_from_image(glow)]
	return _beams[key][1 if lit else 0]
