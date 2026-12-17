extends RefCounted
## RARITY, THE FIND (docs/encounter_roster.json, "The Fabric Emergency").
## Built from ENCOUNTER BLOCKS. Rarity beside her fainting couch and a cart of fabric bolts.
## A gust: the bolts tumble off down the square. "This is the worst. Possible. Thing." She
## faints, stiff as a board, onto the couch. One eye opens a crack: are you watching?
## Show reference: Rarity's fainting couch ("Sisterhooves Social", "A Dog and Pony Show").

const BOLT_COLORS := [Color(0.62, 0.36, 0.78), Color(0.95, 0.55, 0.7), Color(0.35, 0.62, 0.85),
	Color(0.97, 0.85, 0.45)]


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	# Cameras on the far side of the line: on the default side a house stood between you.
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	var st := Staging.make(ranch, player, &"rarity", spot, you_dir, 3.6, -Vector3(-yd.z, 0, yd.x))
	var ra := st.actor
	var world := st.world
	var set_root := Node3D.new()
	set_root.name = "RaritySet"
	world.add_child(set_root)
	# THE COUCH: a chaise on the far side of her from the camera, long along her side.
	var along := st.to_you.cross(Vector3.UP).normalized()
	var couch_at := st.on_ground(st.at - st.cam_side * 1.0)
	var couch := Node3D.new()
	set_root.add_child(couch)
	couch.global_position = couch_at
	couch.rotation.y = atan2(-st.to_you.x, -st.to_you.z)
	var velvet := StandardMaterial3D.new()
	velvet.albedo_color = Color(0.55, 0.3, 0.62)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.9, 0.75, 0.4)
	const SEAT := 0.42
	var seat := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.75, 0.16, 1.55)
	seat.mesh = sm
	seat.material_override = velvet
	couch.add_child(seat)
	seat.position.y = SEAT - 0.08
	var back := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.17
	bm.bottom_radius = 0.17
	bm.height = 0.75
	back.mesh = bm
	back.material_override = velvet
	couch.add_child(back)
	back.position = Vector3(0, SEAT + 0.12, -0.72)
	back.rotation.z = PI * 0.5
	for k in 4:
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.035
		lm.bottom_radius = 0.025
		lm.height = SEAT - 0.16
		leg.mesh = lm
		leg.material_override = gold
		couch.add_child(leg)
		leg.position = Vector3(0.3 * (1 if k % 2 == 0 else -1), (SEAT - 0.16) * 0.5, 0.65 * (1 if k < 2 else -1))
	# THE CART of fabric bolts, on the camera side of her: what the gust takes.
	var cart_at := st.on_ground(st.at + st.cam_side * 1.1 - st.to_you * 0.4)
	var bolts: Array[MeshInstance3D] = []
	var cart := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.8, 0.3, 0.5)
	cart.mesh = cm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.6, 0.42, 0.28)
	cart.material_override = wood
	set_root.add_child(cart)
	cart.global_position = cart_at + Vector3(0, 0.25, 0)
	cart.rotation.y = couch.rotation.y + PI * 0.5
	for i in BOLT_COLORS.size():
		var b := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.09
		cy.bottom_radius = 0.09
		cy.height = 0.6
		b.mesh = cy
		var cl := StandardMaterial3D.new()
		cl.albedo_color = BOLT_COLORS[i]
		b.material_override = cl
		set_root.add_child(b)
		b.global_position = cart_at + Vector3(0, 0.5 + (0.17 if i >= 2 else 0.0), 0) + along * (-0.1 + (i % 2) * 0.2) * 1.0
		b.rotation = Vector3(PI * 0.5, cart.rotation.y, 0)
		bolts.append(b)
	ToonStyler.style(set_root, &"prop", {})

	ra.face(st.talk)
	ra.express(&"smug", 0.0)
	var cin := Cinematic.shared(ranch.get_tree())
	var close := st.close(3.8, "rarity/1", "This is the worst. Possible. Thing.", 1.0, 38.0, 2.5, 30.0)
	# Where she lies once fainted: on the seat, rolled onto her side toward the couch back.
	var lie_at := couch_at + Vector3(0, SEAT, 0)
	var shots := [
		# 1. Her, the couch, the cart of bolts. A gust: the bolts tumble away down the square.
		st.establish(3.6, 6.4, 1.4, 40.0),
		# 2. Close: the gasp, the line.
		close,
		# 3. Wider: she faints, stiff, sideways onto the couch.
		st.two_shot(2.8, 5.0, 1.1, 40.0),
		# 4. Close on her on the couch: one eye opens a crack. Are you watching?
		# Square to her face at its own height: from above her leg side (take 2) it read upside
		# down; at 1.7 m (take 1) the camera sat inside her mane.
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "ease": "hold", "time": 2.8, "fov": 28.0, "dof": "look"},
	]
	shots[0]["call"] = func() -> void:
		var tw := ra.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"whoosh_by", -2.0)
			cin.kick(0.01)
			ra.express(&"gasp", 0.08)
			# Each bolt rolls off the cart, bounces once and tumbles away out of frame.
			var away := (-st.cam_side * 0.25 - st.to_you).normalized()
			for i in bolts.size():
				var b := bolts[i]
				var p0 := b.global_position
				var land := st.on_ground(p0 + away * 1.2 + st.cam_side * (0.2 * i)) + Vector3(0, 0.09, 0)
				var gone := st.on_ground(p0 + away * (7.0 + i)) + Vector3(0, 0.09, 0)
				var bt := b.create_tween()
				bt.tween_interval(i * 0.12)
				bt.tween_property(b, "global_position", land, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				bt.parallel().tween_property(b, "rotation:z", b.rotation.z + 2.5, 0.35)
				bt.tween_property(b, "global_position", gone, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				bt.parallel().tween_property(b, "rotation:z", b.rotation.z + 12.0, 1.4))
	shots[1]["call"] = Staging.both(shots[1]["call"], func() -> void:
		for b in bolts:
			b.visible = false
		ra.express(&"gasp", 0.0)
		var tw := ra.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void: ra.express(&"worried", 0.2)))
	shots[2]["call"] = func() -> void:
		for b in bolts:
			b.visible = false
		var tw := ra.create_tween()
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			var shut := (PonyActing.FACES[&"neutral"] as Dictionary).duplicate()
			shut[&"CloseEyes"] = 1.0
			shut[&"MouthO"] = 0.4
			shut[&"JawOpen"] = 0.25
			ra.acting.set_weights(shut, 0.1)
			SceneSound.play(world, &"fall_whistle", -8.0))
		# Stiff as a board: she tips over sideways onto the seat, legs out toward you.
		var roll_axis := (st.talk - st.at).normalized()
		var start := ra.global_transform
		var tip := func(t: float) -> void:
			var a := t * deg_to_rad(84.0)
			var b := Basis(roll_axis, -a * signf(roll_axis.cross(couch_at - st.at).y)) * start.basis
			ra.global_transform = Transform3D(b, start.origin.lerp(lie_at, t))
		tw.tween_method(tip, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"rump_thud", -6.0)
			ra.squash(Vector3(0, 1, 0), 0.06, 0.35))
	shots[3]["call"] = func() -> void:
		var tw := ra.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void:
			var peek := (PonyActing.FACES[&"neutral"] as Dictionary).duplicate()
			peek[&"CloseEyes"] = 0.6
			ra.acting.set_weights(peek, 0.25))
		tw.tween_interval(1.1)
		tw.tween_callback(func() -> void:
			var shut := (PonyActing.FACES[&"neutral"] as Dictionary).duplicate()
			shut[&"CloseEyes"] = 1.0
			ra.acting.set_weights(shut, 0.12))
	# Shot 4's camera, from where her face will be on the couch: measured by laying her down
	# for a moment now (as Staging.face_toward_you does), then standing her back up.
	var keep := ra.global_transform
	var roll_axis0 := (st.talk - st.at).normalized()
	var b0 := Basis(roll_axis0, -deg_to_rad(84.0) * signf(roll_axis0.cross(couch_at - st.at).y)) * keep.basis
	ra.global_transform = Transform3D(b0, lie_at)
	var face_lying := ra.face_point()
	ra.global_transform = keep
	shots[3]["look"] = face_lying
	shots[3]["from"] = st._cam(face_lying + (st.to_you + st.cam_side * 0.15).normalized() * 2.2 + Vector3(0, 0.25, 0))
	await st.play(shots, [set_root])
	ra.global_transform = keep
	set_root.queue_free()
	st.done()
