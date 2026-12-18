extends RefCounted
## PINKIE PIE, THE FIND (docs/encounter_roster.json, "The Impossible Party Chase").
## Built from ENCOUNTER BLOCKS. A mailbox on the square with balloons tied to it; a party horn
## somewhere. The mailbox rattles, its door drops and Pinkie springs out of it, far too big to
## have fit. "Follow me!" One bounce and she is gone in a pop of confetti; a balloon drifts off
## down the trail.
## Show reference: Pinkie's impossible entrances (S1 "Griffon the Brush Off", "Party of One").

const BALLOON_COLORS := [Color(1.0, 0.45, 0.75), Color(0.45, 0.75, 1.0), Color(1.0, 0.85, 0.35)]
const CONFETTI := [Color(1.0, 0.4, 0.7), Color(0.4, 0.8, 1.0), Color(1.0, 0.85, 0.3),
	Color(0.55, 0.9, 0.45), Color(0.8, 0.55, 1.0)]


static func _balloon(parent: Node3D, color: Color, anchor: Vector3, top: Vector3) -> Node3D:
	var b := Node3D.new()
	parent.add_child(b)
	b.position = top
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.17
	sp.height = 0.42
	mi.mesh = sp
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.35
	# Lit from inside a little: the toon pass took them to dark blobs against the trees (take 1).
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.35
	mi.material_override = m
	b.add_child(mi)
	var knot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.035
	cm.height = 0.06
	knot.mesh = cm
	knot.material_override = m
	b.add_child(knot)
	knot.position = Vector3(0, -0.23, 0)
	knot.rotation.x = PI
	# The string: a thin cylinder from the knot down to where it is tied.
	var s := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.004
	sm.bottom_radius = 0.004
	var knot_at := top + Vector3(0, -0.26, 0)
	sm.height = knot_at.distance_to(anchor)
	s.mesh = sm
	var sw := StandardMaterial3D.new()
	sw.albedo_color = Color(0.95, 0.95, 0.95)
	s.material_override = sw
	parent.add_child(s)
	s.position = knot_at.lerp(anchor, 0.5)
	var dir := (knot_at - anchor).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999:
		s.basis = Basis(Quaternion(Vector3.UP, dir))
	b.set_meta(&"string", s)
	return b


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	# Cameras on the far side of the line: on the default side a house filled every wide.
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	var st := Staging.make(ranch, player, &"pinkiepie", spot, you_dir, 3.4, -Vector3(-yd.z, 0, yd.x))
	var pk := st.actor
	var world := st.world
	# THE MAILBOX: a post and a round-topped box, its door toward you, a red flag. It stands
	# behind her spot: she springs out toward you, seen side-on (take 1: beside her spot, she
	# sprang straight into the insert's lens).
	# Take 7: 1.3 m back clipped her rump into the box; 2.0 m clears it.
	var box_at := st.on_ground(st.at - st.to_you * 2.0)
	var mb := Node3D.new()
	mb.name = "PinkieMailbox"
	world.add_child(mb)
	mb.global_position = box_at
	mb.rotation.y = atan2(-st.to_you.x, -st.to_you.z) + PI
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.38, 0.25)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.55, 0.78, 1.0)
	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.09, 0.95, 0.09)
	post.mesh = pm
	post.material_override = wood
	mb.add_child(post)
	post.position.y = 0.475
	const BOX_Y := 1.07
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.2, 0.5)
	body.mesh = bm
	body.material_override = paint
	mb.add_child(body)
	body.position.y = BOX_Y - 0.02
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.15
	rm.bottom_radius = 0.15
	rm.height = 0.5
	roof.mesh = rm
	roof.material_override = paint
	mb.add_child(roof)
	roof.position.y = BOX_Y + 0.08
	roof.rotation.x = PI * 0.5
	# The door, hinged along its bottom edge on the face toward you (+Z here: the box is turned
	# so its local +Z points at you).
	var hinge := Node3D.new()
	mb.add_child(hinge)
	hinge.position = Vector3(0, BOX_Y - 0.12, 0.255)
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.31, 0.36, 0.02)
	door.mesh = dm
	var door_paint := StandardMaterial3D.new()
	door_paint.albedo_color = Color(0.5, 0.72, 0.98)
	door.material_override = door_paint
	hinge.add_child(door)
	door.position = Vector3(0, 0.18, 0)
	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.02, 0.16, 0.06)
	flag.mesh = fm
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.9, 0.25, 0.3)
	flag.material_override = red
	mb.add_child(flag)
	flag.position = Vector3(0.17, BOX_Y + 0.12, 0.05)
	# Three balloons tied to the post, swaying on their strings.
	var balloons: Array[Node3D] = []
	for i in 3:
		var top := Vector3(-0.22 + i * 0.22, BOX_Y + 0.75 + (0.08 if i == 1 else 0.0), -0.1 + i * 0.04)
		balloons.append(_balloon(mb, BALLOON_COLORS[i], Vector3(0, 0.9, 0), top))
	ToonStyler.style(mb, &"prop", {})
	# Slow sway, well under the frame rate's alias line: 0.5 Hz.
	var sways: Array[Tween] = []
	for i in balloons.size():
		var b := balloons[i]
		var rest := b.position
		var sw := b.create_tween().set_loops()
		sways.append(sw)
		sw.tween_property(b, "position", rest + Vector3(0.04, 0.02, 0), 1.0 + i * 0.13).set_trans(Tween.TRANS_SINE)
		sw.tween_property(b, "position", rest + Vector3(-0.04, 0.0, 0), 1.0 + i * 0.13).set_trans(Tween.TRANS_SINE)

	var door_at := mb.global_transform * Vector3(0, BOX_Y, 0.3)
	pk.face(st.talk)
	pk.express(&"grin", 0.0)
	# Take 8 ("feels weird with no voice"): no Pinkie voice model exists yet, so her lines are
	# captions with her mouth moving, and her sound is cartoon: a toy-squeak giggle, boings.
	var close := st.close(3.6, "pinkie/1", "Ooh! A new pony! Follow me!", 0.55, 34.0, 2.6, 30.0)
	pk.visible = false
	var cin := Cinematic.shared(ranch.get_tree())

	var confetti := func(at: Vector3, n: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		for i in n:
			var c := MeshInstance3D.new()
			var q := BoxMesh.new()
			q.size = Vector3(0.05, 0.005, 0.035)
			c.mesh = q
			var m := StandardMaterial3D.new()
			m.albedo_color = CONFETTI[i % CONFETTI.size()]
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			c.material_override = m
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(c)
			c.global_position = at
			var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.2), rng.randf_range(-1, 1)).normalized()
			var peak := at + out * rng.randf_range(0.5, 1.0)
			var land := st.on_ground(peak + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)))
			var tw := c.create_tween().set_parallel(true)
			tw.tween_property(c, "global_position", peak, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "rotation", Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), rng.randf_range(-6, 6)), 2.2)
			tw.chain().tween_property(c, "global_position", land + Vector3(0, 0.01, 0), rng.randf_range(1.2, 1.8)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.chain().tween_property(m, "albedo_color:a", 0.0, 0.6)
			tw.chain().tween_callback(c.queue_free)

	var shots := [
		# 1. The square: a mailbox with balloons on it, nopony about. A party horn, off.
		st.establish(3.0, 5.0, 1.3, 40.0),
		# 2. Side-on to the mailbox and her landing spot: it rattles, the door drops, and out
		# she comes toward you.
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "ease": "hold", "time": 3.0, "fov": 40.0, "dof": "look"},
		# 3. Her, a beat too close, grinning. "Follow me!"
		close,
		# 4. Wider: one bounce, POP, confetti; the door claps shut; a balloon drifts off.
		# Wide enough for the mailbox, 2 m behind her now (its door claps, a balloon goes).
		st.two_shot(3.6, 6.4, 1.3, 46.0),
	]
	var mid := door_at.lerp(st.at + Vector3(0, 0.7, 0), 0.5)
	# Take 8: wider with the box 2 m back, and looking a little higher, so her head stays in.
	shots[1]["look"] = mid + Vector3(0, 0.3, 0)
	shots[1]["from"] = st._cam(mid + (st.cam_side + st.to_you * 0.25).normalized() * 5.3 + Vector3(0, 0.55, 0))
	shots[0]["call"] = func() -> void:
		var tw := pk.create_tween()
		tw.tween_interval(1.2)
		tw.tween_callback(func() -> void: SceneSound.play(world, &"party_horn", -6.0))
	shots[1]["call"] = func() -> void:
		var tw := mb.create_tween()
		# Two rattles, the box hopping on its post (small: 4 cm, 2 frames a step is plenty).
		for k in 2:
			tw.tween_interval(0.35)
			tw.tween_property(body, "position:y", BOX_Y + 0.02, 0.07)
			tw.parallel().tween_property(roof, "position:y", BOX_Y + 0.12, 0.07)
			tw.parallel().tween_property(hinge, "position:y", BOX_Y - 0.08, 0.07)
			tw.tween_property(body, "position:y", BOX_Y - 0.02, 0.1)
			tw.parallel().tween_property(roof, "position:y", BOX_Y + 0.08, 0.1)
			tw.parallel().tween_property(hinge, "position:y", BOX_Y - 0.12, 0.1)
			tw.tween_callback(func() -> void: SceneSound.play(world, &"rump_thud", -14.0))
		tw.tween_interval(0.2)
		# The door drops open...
		tw.tween_property(hinge, "rotation:x", deg_to_rad(100.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# ...and she springs out in an arc, tiny at the door, full size by the time she lands.
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"pop_up")
			SceneSound.play(world, &"pinkie_boing")
			pk.express(&"laugh", 0.0)
			var land := st.at
			var from := door_at
			var arc := func(t: float) -> void:
				var p := from.lerp(land, t)
				p.y += sin(t * PI) * 0.9 + (1.0 - t) * 0.0
				pk.global_position = p
				pk.scale = Vector3.ONE * lerpf(0.12, 1.0, minf(t * 1.6, 1.0))
			# Placed tiny at the door BEFORE she shows: the tween's first step lands a frame late,
			# and pinkie_v1 had one frame of her full size on her mark (frame 132).
			arc.call(0.0)
			pk.visible = true
			pk.create_tween().tween_method(arc, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			var tl := pk.create_tween()
			tl.tween_interval(0.66)
			tl.tween_callback(func() -> void:
				pk.scale = Vector3.ONE
				pk.global_position = land
				pk.squash(Vector3(0, 1, 0), 0.12, 0.4)
				SceneSound.play(world, &"rump_thud", -8.0)
				pk.express(&"grin", 0.15)
				SceneSound.play(world, &"pinkie_giggle")
				cin.line("(giggles)", &"pinkiepie")))
	shots[2]["call"] = Staging.both(shots[2]["call"], func() -> void:
		pk.visible = true
		pk.scale = Vector3.ONE
		pk.global_position = st.at
		pk.express(&"grin", 0.0)
		# A little hop on "Ooh!", with a squeak.
		var tw := pk.create_tween()
		tw.tween_interval(0.3)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"pinkie_squeak")
			pk.squash(Vector3(0, 1, 0), 0.08, 0.3)))
	shots[3]["call"] = func() -> void:
		pk.visible = true
		hinge.rotation.x = deg_to_rad(100.0)
		var tw := pk.create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			pk.squash(Vector3(0, 1, 0), 0.12, 0.3)
			SceneSound.play(world, &"pinkie_boing", -2.0, 1.15))
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void:
			confetti.call(pk.global_position + Vector3(0, 0.7, 0), 46)
			SceneSound.play(world, &"party_pop")
			pk.visible = false)
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			var dt := hinge.create_tween()
			dt.tween_property(hinge, "rotation:x", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			dt.tween_callback(func() -> void: SceneSound.play(world, &"rock_plonk", -12.0)))
		tw.tween_interval(0.25)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"pinkie_tag")
			# The blue balloon slips its string and drifts off down the trail, away from you.
			var b := balloons[1]
			sways[1].kill()
			(b.get_meta(&"string") as Node3D).visible = false
			var from := b.global_position
			b.top_level = true
			b.global_position = from
			var away := (-st.to_you - st.cam_side * 0.6).normalized()
			var fl := b.create_tween()
			fl.tween_property(b, "global_position", from + away * 3.5 + Vector3(0, 1.8, 0), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN))
	await st.play(shots, [mb])
	mb.queue_free()
	st.done()
