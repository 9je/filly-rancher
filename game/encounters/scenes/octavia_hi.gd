extends RefCounted
## OCTAVIA, THE LOST BOW (docs/encounter_roster.json, "The Lost Bow", the find).
## Built from ENCOUNTER BLOCKS. The joke is composure over panic, and the gag is the oldest
## one: she has lost the thing that is right on her head. Her cello stands beside her, her
## music open on the stand in front of her; perfectly calm, she has misplaced her bow. Two
## blinks too many give her away. (Owner, take 4: the stand faced the camera with blank
## staves and there was no cello. A bow-in-her-mane reveal was tried and cut: the quest is
## to follow the bow's trail, so the scene must not find it.)
## Show reference: Octavia's poise (S5 "Slice of Life"), the straight mare to chaos.

const WOOD := Color(0.55, 0.24, 0.09)
const DARK := Color(0.1, 0.08, 0.07)


static func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = at
	mi.scale = scale
	return mi


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m


## A cello standing on its spike, about her height: a waisted body, neck, scroll and strings.
static func _cello() -> Node3D:
	var c := Node3D.new()
	c.name = "Cello"
	var wood := _mat(WOOD)
	var dark := _mat(DARK)
	var sphere := SphereMesh.new()
	# Low on a short spike (take 5: "the cello kinda floats" on a 21 cm pin).
	_part(c, sphere, wood, Vector3(0, 0.29, 0), Vector3(0.46, 0.42, 0.2))
	_part(c, sphere, wood, Vector3(0, 0.61, 0), Vector3(0.38, 0.34, 0.19))
	var neck := BoxMesh.new()
	neck.size = Vector3(0.05, 0.42, 0.04)
	_part(c, neck, dark, Vector3(0, 0.92, 0.04))
	_part(c, sphere, wood, Vector3(0, 1.15, 0.03), Vector3(0.07, 0.09, 0.06))
	var spike := CylinderMesh.new()
	spike.top_radius = 0.01
	spike.bottom_radius = 0.004
	spike.height = 0.09
	_part(c, spike, dark, Vector3(0, 0.045, 0))
	var bridge := BoxMesh.new()
	bridge.size = Vector3(0.1, 0.05, 0.015)
	_part(c, bridge, _mat(Color(0.85, 0.7, 0.45)), Vector3(0, 0.33, 0.105))
	var string := BoxMesh.new()
	string.size = Vector3(0.004, 0.78, 0.004)
	var silver := _mat(Color(0.85, 0.85, 0.82))
	for i in 4:
		_part(c, string, silver, Vector3(-0.024 + i * 0.016, 0.72, 0.07))
	for s: float in [-1.0, 1.0]:
		var f := BoxMesh.new()
		f.size = Vector3(0.012, 0.13, 0.004)
		_part(c, f, dark, Vector3(s * 0.08, 0.45, 0.1))
	return c


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var st := Staging.make(ranch, player, &"octavia", spot, you_dir, 3.4)
	var oc := st.actor
	var world := st.world
	var black := _mat(Color(0.12, 0.12, 0.14))
	# Her music stand, in front of her on the camera side, turned to HER (take 4: it faced
	# the camera), with a page of real notes on it.
	var stand := Node3D.new()
	stand.name = "MusicStand"
	world.add_child(stand)
	# On her far side from the close-up cameras (v2: its black back filled half her close-ups).
	var sp := st.on_ground(st.at + st.to_you * 0.8 - st.cam_side * 0.6)
	stand.global_position = sp
	var to_her := st.at - sp
	stand.rotation.y = atan2(to_her.x, to_her.z)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.015
	pole.bottom_radius = 0.015
	pole.height = 1.1
	_part(stand, pole, black, Vector3(0, 0.55, 0))
	var dm := BoxMesh.new()
	dm.size = Vector3(0.5, 0.36, 0.02)
	var desk := _part(stand, dm, black, Vector3(0, 1.15, 0))
	desk.rotation.x = -0.35
	var paper := _mat(Color(0.97, 0.95, 0.88))
	paper.emission_enabled = true
	paper.emission = Color(0.97, 0.95, 0.88)
	paper.emission_energy_multiplier = 0.35
	var shm := BoxMesh.new()
	shm.size = Vector3(0.42, 0.3, 0.005)
	var sheet := _part(desk, shm, paper, Vector3(0, 0, 0.014))
	var lm := BoxMesh.new()
	lm.size = Vector3(0.36, 0.0035, 0.002)
	var head := SphereMesh.new()
	var stem := BoxMesh.new()
	stem.size = Vector3(0.003, 0.02, 0.002)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# The easter egg (owner's idea): the opening chords of "Smells Like Teen Spirit", F,
	# B-flat, A-flat, D-flat, root + fifth + octave, two of each per bar. No title (take 5:
	# "too on the nose"): it is there for whoever reads music.
	const STEP := 0.0045
	var roots := [1, 4, 3, -1]  # staff steps above the bottom line (E): F, B, A, D
	for row in 3:
		var y0 := 0.075 - row * 0.083
		for line in 5:
			_part(sheet, lm, black, Vector3(0, y0 - line * 0.009, 0.004))
		var bottom := y0 - 4 * 0.009
		for k in 8:
			var x := -0.155 + k * 0.042
			var r: int = roots[int(k / 2.0)]
			for add: int in [0, 4, 7]:
				_part(sheet, head, black, Vector3(x, bottom + (r + add) * STEP, 0.005), Vector3(0.011, 0.008, 0.004))
			_part(sheet, stem, black, Vector3(x + 0.0055, bottom + (r + 7) * STEP + 0.011, 0.005))
		# A bar line in the middle and at the end of each row.
		var bl := BoxMesh.new()
		bl.size = Vector3(0.002, 0.036, 0.002)
		for bx: float in [0.004, 0.178]:
			_part(sheet, bl, black, Vector3(bx, y0 - 0.018, 0.004))
	# Her cello, standing on its spike at her shoulder, on the camera side, leaning on her.
	var cello := _cello()
	world.add_child(cello)
	var cp := st.on_ground(st.at + st.cam_side * 0.55 + st.to_you * 0.25)
	cello.global_position = cp
	cello.rotation.y = atan2(st.to_you.x, st.to_you.z)
	cello.rotate_object_local(Vector3.FORWARD, -0.12)
	var props := [stand, cello]
	ToonStyler.style(stand, &"prop", {})
	ToonStyler.style(cello, &"prop", {})
	oc.express(&"deadpan", 0.0)
	oc.acting.talk_size = 0.35
	oc.acting.blink_interval = Vector2(30.0, 40.0)
	# Her eyes always on something: with no target each eye looks straight out its own side, and
	# her pupils sat spread apart until the last shot (take 6). Her music first, then you.
	var face := oc.body.find_children("Face", "SkeletonModifier3D", true, false)
	var look_at := func(p: Vector3) -> void:
		for f in face:
			f.set("gaze_at", p)
	var you_eyes := st.talk + Vector3(0, 0.9, 0)
	var still := st.close(5.0, "", "", 0.0, 36.0, 3.2, 30.0)
	var tighter := st.close(5.2, "", "", 0.0, 22.0, 2.8, 26.0)
	var fp := oc.face_point()
	var desk_at := desk.global_position
	var shots := [
		# 1. The park. A pony, her cello and her music, perfectly composed. Slow push.
		st.establish(3.4, 6.2, 1.4, 38.0),
		# 2. Over her shoulder: her music, ready. (Her view of it, not ours.)
		{"from": fp + (fp - desk_at).normalized() * 0.45 - st.cam_side * 0.3 + Vector3(0, 0.12, 0),
			"look": desk_at, "time": 2.2, "fov": 30.0, "ease": "hold", "dof": "look"},
		# 3. Her, still. A beat. Then very calmly.
		still,
		# 4. Over your shoulder: the second line, even calmer.
		st.ots(3.6, "octavia/2", "The recital is in ten minutes.", 0.6),
		# 5. Tighter. Two blinks, much too fast. Her eyes come round to you, and stay.
		tighter,
	]
	shots[0]["call"] = Staging.both(shots[0].get("call", func() -> void: pass), func() -> void:
		look_at.call(desk_at + Vector3(0, 0.1, 0)))
	shots[1]["call"] = func() -> void: look_at.call(desk_at + Vector3(0, 0.1, 0))
	shots[2]["call"] = func() -> void:
		oc.express(&"deadpan", 0.0)
		look_at.call(you_eyes)
		var tw := oc.create_tween()
		tw.tween_interval(1.4)
		tw.tween_callback(func() -> void: oc.speak("octavia/1", "I appear to have misplaced my bow.", st.cin))
	shots[4]["call"] = func() -> void:
		oc.acting.gaze(Vector2(0.12, 0.0))
		var tw := oc.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(func() -> void: oc.acting.blink())
		tw.tween_interval(0.22)
		tw.tween_callback(func() -> void: oc.acting.blink())
		tw.tween_interval(0.6)
		# Her eyes come round to you, and stay. No word (take 5: "...help i dont love"): the
		# look is the ask.
		tw.tween_callback(func() -> void:
			oc.acting.gaze(Vector2.ZERO)
			look_at.call(you_eyes))
		# The ask, said plainly and politely (take 6: the silent look "doesn't tell the player
		# to find the bow"; take 5 disliked "...Help").
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void: oc.speak("octavia/3", "Would you be a dear and find it?", st.cin))
	await st.play(shots, props)
	stand.queue_free()
	cello.queue_free()
	st.done()
