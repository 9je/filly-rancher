extends RefCounted
## FLUTTERSHY'S FRIENDS, built from primitives in the show's toon style: little birds that burst
## out of a hedge, bunnies that pop up beside her, butterflies that follow her about (owner,
## cinema take 4: "can be more epic"; her animals are her power in the show).


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


static func _ball(parent: Node3D, r: float, mat: Material, at: Vector3, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = at
	mi.scale = s
	return mi


## A round little songbird in the show's style, facing -Z: one soft egg of a body with the
## head grown out of it, big eyes (white, black pupil, a glint), a short tail fanned up, wings
## folded at its sides that flap (children "WingL"/"WingR"), two twig legs. Its origin is at
## its feet, so it sits ON whatever it is placed on (take 7: "birds look bad": lumpy balls,
## pin-dot eyes, wings left up, bodies sunk into the hedge).
static func bird(c: Color) -> Node3D:
	var b := Node3D.new()
	b.name = "Bird"
	var body := _mat(c)
	var belly := _mat(c.lightened(0.6))
	var dark := _mat(c.darkened(0.25))
	var orange := _mat(Color(1.0, 0.62, 0.18))
	var white := _mat(Color(1, 1, 1))
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var black := _mat(Color(0.04, 0.04, 0.07))
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Lifted so the feet are at y 0.
	const UP := 0.092
	_ball(b, 0.072, body, Vector3(0, UP, 0.005), Vector3(1.0, 0.96, 1.12))
	_ball(b, 0.058, body, Vector3(0, UP + 0.06, -0.045))
	_ball(b, 0.056, belly, Vector3(0, UP - 0.012, -0.03), Vector3(0.86, 0.85, 0.9))
	# Tail: a flat fan, tipped up behind.
	var tail := _ball(b, 0.05, dark, Vector3(0, UP + 0.03, 0.095), Vector3(0.75, 0.16, 1.5))
	tail.rotation.x = -0.55
	var beak := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.016
	cone.height = 0.04
	cone.radial_segments = 12
	beak.mesh = cone
	beak.material_override = orange
	b.add_child(beak)
	beak.position = Vector3(0, UP + 0.05, -0.112)
	beak.rotation.x = -PI / 2.0 - 0.15
	for s: float in [-1.0, 1.0]:
		# Eyes: big, set to the front of the head, the show's tall ovals.
		var eye := _ball(b, 0.021, white, Vector3(s * 0.027, UP + 0.075, -0.088), Vector3(0.85, 1.2, 0.55))
		eye.rotation.y = s * 0.35
		_ball(b, 0.0135, black, Vector3(s * 0.026, UP + 0.073, -0.098), Vector3(0.85, 1.15, 0.5))
		_ball(b, 0.0045, white, Vector3(s * 0.022, UP + 0.083, -0.104))
		# A wing folded flat along its side, pivoting at the shoulder.
		var pivot := Node3D.new()
		pivot.name = "WingL" if s < 0 else "WingR"
		b.add_child(pivot)
		pivot.position = Vector3(s * 0.058, UP + 0.03, -0.01)
		_ball(pivot, 0.05, dark, Vector3(s * 0.008, -0.022, 0.035), Vector3(0.3, 0.72, 1.3))
		# Twig legs.
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.006
		lm.bottom_radius = 0.006
		lm.height = 0.036
		lm.radial_segments = 6
		leg.mesh = lm
		leg.material_override = orange
		b.add_child(leg)
		leg.position = Vector3(s * 0.022, 0.018, 0.0)
		_ball(b, 0.011, orange, Vector3(s * 0.022, 0.004, -0.01), Vector3(1.0, 0.4, 1.6))
	ToonStyler.style(b, &"prop", {})
	return b


## A white bunny sitting up, facing -Z, ears up.
static func bunny() -> Node3D:
	var b := Node3D.new()
	b.name = "Bunny"
	var fur := _mat(Color(1.0, 1.0, 1.0))
	# A little glow of its own: toon-shaded plain white read gray (f20).
	fur.emission_enabled = true
	fur.emission = Color(1, 1, 1)
	fur.emission_energy_multiplier = 0.35
	var pink := _mat(Color(1.0, 0.72, 0.8))
	_ball(b, 0.13, fur, Vector3(0, 0.13, 0), Vector3(1.0, 1.05, 1.0))
	_ball(b, 0.095, fur, Vector3(0, 0.3, -0.05))
	_ball(b, 0.05, fur, Vector3(0, 0.1, 0.13))
	for s: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.name = "EarL" if s < 0 else "EarR"
		b.add_child(ear)
		ear.position = Vector3(s * 0.04, 0.37, -0.04)
		ear.rotation.z = -s * 0.15
		_ball(ear, 0.03, fur, Vector3(0, 0.08, 0), Vector3(1.0, 3.0, 0.6))
		_ball(ear, 0.018, pink, Vector3(0, 0.08, -0.012), Vector3(1.0, 3.6, 0.4))
		_ball(b, 0.016, _mat(Color(0.08, 0.06, 0.1)), Vector3(s * 0.04, 0.32, -0.125))
	_ball(b, 0.014, pink, Vector3(0, 0.29, -0.142))
	ToonStyler.style(b, &"prop", {})
	return b


## A butterfly: two pairs of coloured wings that clap, facing -Z.
static func butterfly(c: Color) -> Node3D:
	var b := Node3D.new()
	b.name = "Butterfly"
	var wing := _mat(c)
	wing.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ball(b, 0.008, _mat(Color(0.15, 0.1, 0.1)), Vector3.ZERO, Vector3(1, 1, 4))
	for s: float in [-1.0, 1.0]:
		var p := Node3D.new()
		p.name = "WingL" if s < 0 else "WingR"
		b.add_child(p)
		_ball(p, 0.03, wing, Vector3(s * 0.03, 0, -0.012), Vector3(1.0, 0.12, 0.9))
		_ball(p, 0.022, wing, Vector3(s * 0.024, 0, 0.022), Vector3(1.0, 0.12, 0.9))
	ToonStyler.style(b, &"prop", {})
	return b


## Flap a critter's two wings: `angle` up and down, `hz` beats a second, for `secs`.
static func flap(node: Node3D, angle: float, hz: float, secs: float) -> void:
	var l := node.get_node_or_null("WingL") as Node3D
	var r := node.get_node_or_null("WingR") as Node3D
	if l == null or r == null:
		return
	var tw := node.create_tween()
	tw.tween_method(func(t: float) -> void:
		var a := sin(t * TAU * hz) * angle
		l.rotation.z = a
		r.rotation.z = -a, 0.0, secs, secs)
	# Folded again at the end (take 7: perched birds sat with their wings stuck up).
	tw.tween_property(l, "rotation:z", 0.0, 0.08)
	tw.parallel().tween_property(r, "rotation:z", 0.0, 0.08)


## A flock bursts out of `at`: `n` birds fly up and away in a fan centred on `away`, flapping,
## and are freed once out of sight. Returns the birds.
static func burst_birds(world: Node3D, at: Vector3, away: Vector3, n: int, secs := 2.4) -> Array:
	var cols := [Color(0.35, 0.62, 0.95), Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.5),
		Color(0.55, 0.85, 0.45)]
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var b := bird(cols[i % cols.size()])
		world.add_child(b)
		var side := away.cross(Vector3.UP).normalized()
		var start := at + side * rng.randf_range(-0.7, 0.7) + Vector3(0, rng.randf_range(-0.1, 0.25), 0)
		var dir := (away * rng.randf_range(0.3, 1.0) + side * rng.randf_range(-1.0, 1.0)
			+ Vector3(0, rng.randf_range(1.2, 2.0), 0)).normalized()
		var end := start + dir * rng.randf_range(5.0, 8.0)
		b.global_position = start
		b.look_at(end, Vector3.UP)
		b.scale = Vector3.ONE * rng.randf_range(1.5, 1.9)
		var delay := rng.randf_range(0.0, 0.25)
		var tw := b.create_tween()
		tw.tween_interval(delay)
		# Out fast, the way a startled flock goes (f20: eased in, they seemed to sit on the hedge).
		tw.tween_property(b, "global_position", end, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(b.queue_free)
		flap(b, 1.1, rng.randf_range(5.0, 6.0), secs + delay)  # under a fifth of 30 fps, or it strobes
		out.append(b)
	return out


## Butterflies that flutter round `target` (any Node3D) at about head height, until freed.
static func orbit_butterflies(world: Node3D, target: Node3D, n: int, height := 1.5, radius := 0.7) -> Array:
	# Saturated: the pastels vanished against her coat and the sky (take 5).
	var cols := [Color(1.0, 0.45, 0.7), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2)]
	var out := []
	for i in n:
		var b := butterfly(cols[i % cols.size()])
		world.add_child(b)
		b.scale = Vector3.ONE * 4.0
		var phase := TAU * float(i) / float(n)
		var speed := 1.1 + 0.25 * float(i)
		var tw := b.create_tween().set_loops()
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(target) or b.has_meta(&"released"):
				return
			var a := phase + t * speed
			var c := target.global_position
			var p := c + Vector3(cos(a) * radius, height + sin(t * 2.3 + phase) * 0.18, sin(a) * radius)
			b.look_at_from_position(p, p + Vector3(-sin(a), 0.1, cos(a)), Vector3.UP), 0.0, TAU * 4.0, TAU * 4.0)
		flap(b, 1.0, 4.0, 60.0)
		out.append(b)
	return out


## Let orbiting butterflies go: each leaves its orbit and drifts up and off along `away`,
## fading, then is freed (take 7: once she stood by you, the orbit went through your head).
static func release_butterflies(bs: Array, away: Vector3, secs := 2.2) -> void:
	var i := 0
	for b: Node3D in bs:
		if not is_instance_valid(b):
			continue
		b.set_meta(&"released", true)
		var from := b.global_position
		var side := away.cross(Vector3.UP).normalized() * (float(i) - 1.0) * 0.8
		var to := from + away.normalized() * 2.5 + side + Vector3(0, 2.2 + 0.3 * i, 0)
		b.look_at(to, Vector3.UP)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(b, "scale", Vector3.ONE * 0.5, secs).set_delay(secs * 0.4)
		tw.tween_callback(func() -> void: b.visible = false)
		i += 1


## A CARTOON SMOKE PUFF (Trixie, take 8: "the second plume still looks bad"; flat see-through
## gray balls sorted badly and read as blobs). Opaque toon balls with an outline, the show's
## look: they pop out from `at`, billow up and out along `drift`, then shrink to nothing (no
## alpha, so no sorting flicker). Returns the puff's root (freed when done).
static func smoke(world: Node3D, at: Vector3, n: int, size: float, c: Color, drift := Vector3.UP,
		secs := 1.1, seed_ := 1) -> Node3D:
	var root := Node3D.new()
	root.name = "ToonSmoke"
	world.add_child(root)
	root.global_position = at
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var mats: Array[Material] = []
	for k in 2:
		# Two tones: the lit side and a lavender shade, so the cluster has depth.
		var src := _mat(c.lightened(0.18) if k == 0 else c.darkened(0.12))
		mats.append(ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"]))
	for i in n:
		var r := size * rng.randf_range(0.7, 1.25)
		var b := _ball(root, r, mats[i % 2], Vector3.ZERO, Vector3.ONE * 0.05)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := (Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.8), rng.randf_range(-1, 1)).normalized()
			+ drift * 0.6).normalized()
		var to := dir * size * rng.randf_range(1.2, 2.2) + drift * size * 1.5
		var delay := rng.randf_range(0.0, 0.12)
		var tw := b.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(b, "position", to, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "scale", Vector3.ONE * rng.randf_range(0.9, 1.15), 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# Billow: keep drifting slowly while it hangs, then shrink away.
		var hang := maxf(secs - 0.3 - 0.35 - delay, 0.05)
		tw.tween_property(b, "position", to + drift * size * 1.2, hang + 0.35).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(b, "scale", Vector3.ONE * 0.02, 0.35).set_delay(hang) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var life := root.create_tween()
	life.tween_interval(secs + 0.2)
	life.tween_callback(root.queue_free)
	return root


## A little firework of stars (Trixie's comeback flourish): gold and blue sparks that fly out
## from `at` and wink out. Emissive, unshaded, opaque.
static func sparks(world: Node3D, at: Vector3, n: int, reach: float, seed_ := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in n:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.86, 0.35) if i % 2 == 0 else Color(0.45, 0.8, 1.0)
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.17, 0.17, 0.04)
		mi.mesh = pm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		mi.global_position = at
		var a := TAU * float(i) / float(n) + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), sin(a) * 0.8 + 0.5, rng.randf_range(-0.4, 0.4)).normalized()
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "global_position", at + dir * reach * rng.randf_range(0.8, 1.1), 0.55) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation:z", rng.randf_range(-6.0, 6.0), 0.8)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.5)
		tw.chain().tween_callback(mi.queue_free)
