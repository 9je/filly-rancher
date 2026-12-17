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
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = at
	mi.scale = s
	return mi


## A round little songbird, facing -Z, with two wings that flap (children "WingL"/"WingR").
static func bird(c: Color) -> Node3D:
	var b := Node3D.new()
	b.name = "Bird"
	var body := _mat(c)
	_ball(b, 0.07, body, Vector3.ZERO, Vector3(1.0, 0.95, 1.25))
	_ball(b, 0.05, body, Vector3(0, 0.06, -0.07))
	_ball(b, 0.055, _mat(c.lightened(0.55)), Vector3(0, -0.015, -0.03), Vector3(0.9, 0.8, 1.0))
	var beak := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.014
	cone.height = 0.035
	beak.mesh = cone
	beak.material_override = _mat(Color(1.0, 0.68, 0.2))
	b.add_child(beak)
	beak.position = Vector3(0, 0.055, -0.125)
	beak.rotation.x = -PI / 2.0
	var eye := _mat(Color(0.05, 0.05, 0.08))
	for s: float in [-1.0, 1.0]:
		_ball(b, 0.009, eye, Vector3(s * 0.03, 0.075, -0.105))
		var pivot := Node3D.new()
		pivot.name = "WingL" if s < 0 else "WingR"
		b.add_child(pivot)
		pivot.position = Vector3(s * 0.05, 0.02, 0)
		_ball(pivot, 0.05, body, Vector3(s * 0.06, 0, 0.01), Vector3(1.3, 0.25, 0.9))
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
			if not is_instance_valid(target):
				return
			var a := phase + t * speed
			var c := target.global_position
			var p := c + Vector3(cos(a) * radius, height + sin(t * 2.3 + phase) * 0.18, sin(a) * radius)
			b.look_at_from_position(p, p + Vector3(-sin(a), 0.1, cos(a)), Vector3.UP), 0.0, TAU * 4.0, TAU * 4.0)
		flap(b, 1.0, 4.0, 60.0)
		out.append(b)
	return out
