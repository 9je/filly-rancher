extends RefCounted
## RARITY, THE FIND (docs/encounter_roster.json, "The Fabric Emergency").
## Built from ENCOUNTER BLOCKS. Rarity beside her fainting couch and a cart of fabric bolts.
## A gust: an insert on the cart, the bolts lift off and sail away. "This is the worst. Possible. Thing." She
## throws her head back and swoons, rolling smoothly onto her side along the chaise, her head
## on its bolster, legs out over the edge. One eye opens a crack: are you watching?
## (Take 7: the 84-degree tip put her feet at the seat's middle, so her body hung off it and
## clipped; owner, take 8: "smoothly on her bed on her side". Placed by her torso now.)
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
	# THE COUCH: a chaise beside her on the far side from the camera, long along her length,
	# its bolster at her head end (toward you). She rolls onto it away from the lens, so we
	# see her lying on her side, legs toward us.
	var along := st.to_you.cross(Vector3.UP).normalized()
	var couch_at := st.on_ground(st.at - st.cam_side * 0.8)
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
	sm.size = Vector3(0.85, 0.16, 2.0)
	seat.mesh = sm
	seat.material_override = velvet
	couch.add_child(seat)
	seat.position.y = SEAT - 0.08
	var back := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.17
	bm.bottom_radius = 0.17
	bm.height = 0.85
	back.mesh = bm
	back.material_override = velvet
	couch.add_child(back)
	back.position = Vector3(0, SEAT + 0.12, -0.92)
	back.rotation.z = PI * 0.5
	# No back rail: her head went through it lying down (owner, take 8: "god awful").
	for k in 4:
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.035
		lm.bottom_radius = 0.025
		lm.height = SEAT - 0.16
		leg.mesh = lm
		leg.material_override = gold
		couch.add_child(leg)
		leg.position = Vector3(0.35 * (1 if k % 2 == 0 else -1), (SEAT - 0.16) * 0.5, 0.88 * (1 if k < 2 else -1))
	# THE CART of fabric bolts, on the camera side of her: what the gust takes.
	# Behind her, past the couch's foot end, so it hides neither her nor the couch.
	var cart_at := st.on_ground(st.at - st.to_you * 1.9 - st.cam_side * 0.3)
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
	cart.rotation.y = atan2(-st.to_you.x, -st.to_you.z) + PI * 0.5
	for i in BOLT_COLORS.size():
		var b := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		# Bigger than take 8's (0.09 x 0.6: "too small a detail"), and they get their own insert.
		cy.top_radius = 0.12
		cy.bottom_radius = 0.12
		cy.height = 0.72
		b.mesh = cy
		var cl := StandardMaterial3D.new()
		cl.albedo_color = BOLT_COLORS[i]
		b.material_override = cl
		set_root.add_child(b)
		b.global_position = cart_at + Vector3(0, 0.52 + (0.22 if i >= 2 else 0.0), 0) + along * (-0.13 + (i % 2) * 0.26) * 1.0
		b.rotation = Vector3(PI * 0.5, cart.rotation.y, 0)
		bolts.append(b)
	ToonStyler.style(set_root, &"prop", {})

	ra.face(st.talk)
	ra.express(&"smug", 0.0)
	var cin := Cinematic.shared(ranch.get_tree())
	var close := st.close(3.8, "rarity/1", "This is the worst. Possible. Thing.", 1.0, 38.0, 2.5, 30.0)
	var sk := ra.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Only her head moves by bone (thrown back in the swoon, resting after); legs stay hers.
	var pose: SkeletonModifier3D = (load("res://encounters/splat_pose.gd") as GDScript).call("attach", sk)
	for k: String in ["front", "hind", "splay", "neck", "tail"]:
		pose.set(k, 0.0)
	pose.influence = 1.0
	# LYING, worked out from her torso, not her feet: her chest's middle (shoulder height
	# less a little, in her own frame) goes onto the seat, a body's half-thickness up, a
	# little toward the foot end so her head is over the bolster. Lying on her side: her "up"
	# points at the couch's back, her legs out toward the camera over the front edge.
	var sh := 0.86
	for bn: String in ["LeftShoulder", "DEF_Shoulder.L"]:
		var bi := sk.find_bone(bn)
		if bi >= 0:
			sh = (sk.global_transform * sk.get_bone_global_pose(bi).origin).y - ra.global_position.y
			break
	var chest := Vector3(0, sh * 0.9, 0)
	var up_l := -st.cam_side
	# Her head end toward you (the bolster's end): whichever of her local Z axes faces you now.
	var back_l := st.to_you * signf(ra.global_transform.basis.z.dot(st.to_you))
	var lie_basis := Basis(up_l.cross(back_l), up_l, back_l)
	var torso_lie := couch_at + Vector3(0, SEAT + 0.24, 0) - st.to_you * 0.22
	print("RARITY_LIE shoulder %.2f" % sh)
	# Her transform at k (0 standing, 1 lying): the torso moves on a little arc, the turn slerps.
	var stand_xf := ra.global_transform
	var torso_stand := stand_xf * chest
	var lie_at := func(k: float) -> Transform3D:
		var q := stand_xf.basis.get_rotation_quaternion().slerp(lie_basis.get_rotation_quaternion(), k)
		var b := Basis(q)
		var t := torso_stand.lerp(torso_lie, k) + Vector3(0, sin(k * PI) * 0.12, 0)
		return Transform3D(b, t - b * chest)
	var shots := [
		# 1. Her, the couch, the cart of bolts. A gust: the bolts shudder.
		st.establish(2.6, 6.4, 1.4, 40.0),
		# 1b. Take 8 ("the flying-away bolts can't be read and clip"): an insert on the cart, side
		# on, and the bolts lift off one by one and sail away through the air (no ground to clip).
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "ease": "hold", "time": 2.3, "fov": 40.0},
		# 2. Close: the gasp, the line.
		close,
		# 3. Wider, side-on: head thrown back, a sway... and a smooth swoon onto the chaise.
		st.two_shot(3.8, 5.4, 1.2, 40.0),
		# 4. Closer on her lying there: one eye opens a crack. Are you watching? Shut again.
		{"from": Vector3.ZERO, "look": Vector3.ZERO, "ease": "hold", "time": 3.0, "fov": 32.0, "dof": "look"},
	]
	# From the camera's side, a little above and toward her head end, so she reads lying on
	# her side the right way up (take 7's square-on close turned her face sideways).
	# Framed on her face where it actually lies once she has landed (t8j: a guessed point
	# cropped her face to a corner and filled the frame with belly).
	shots[4]["setup"] = func() -> Dictionary:
		var f := ra.face_point()
		return {"from": st._cam(f + st.cam_side * 1.7 + st.to_you * 0.9 + Vector3(0, 0.45, 0)), "look": f}
	# The whole cart in the frame's lower third, sky over it for the bolts to sail into (t9b
	# opened with them already in the air and the cart cut off).
	var cart_look := cart_at + Vector3(0, 0.85, 0)
	# Turned a little away from her (t9c: her mane filled the left edge).
	# (in-game t9: still the couch's end and her at the left edge: swung further.)
	shots[1]["from"] = st._cam(cart_look + st.cam_side * 2.2 - st.to_you * 1.3 + Vector3(0, 0.35, 0))
	shots[1]["look"] = cart_look - st.to_you * 0.9
	shots[0]["call"] = func() -> void:
		var tw := ra.create_tween()
		tw.tween_interval(1.5)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"whoosh_by", -2.0)
			cin.kick(0.01)
			ra.express(&"gasp", 0.08)
			# The bolts shudder on the cart as the gust hits.
			for b in bolts:
				var r0 := b.rotation
				var bt := b.create_tween()
				for k in 3:
					bt.tween_property(b, "rotation:y", r0.y + 0.08, 0.1)
					bt.tween_property(b, "rotation:y", r0.y - 0.08, 0.1)
				bt.tween_property(b, "rotation:y", r0.y, 0.1))
	shots[1]["call"] = func() -> void:
		SceneSound.play(world, &"letters_flutter", -2.0)
		# Each bolt lifts, tumbling end over end, and sails up and away out of the frame, away
		# from her (frame left), one after another.
		var away := (-st.to_you * 1.0 - st.cam_side * 0.35).normalized()
		for i in bolts.size():
			var b := bolts[i]
			var p0 := b.global_position
			var mid := p0 + away * 0.9 + Vector3(0, 0.9 + 0.15 * i, 0)
			var gone := p0 + away * 3.6 + Vector3(0, 2.4 + 0.3 * i, 0)
			var bt := b.create_tween()
			bt.tween_interval(0.45 + i * 0.18)
			bt.tween_property(b, "global_position", mid, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			bt.parallel().tween_property(b, "rotation:z", b.rotation.z + 3.0, 0.45)
			bt.tween_property(b, "global_position", gone, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			bt.parallel().tween_property(b, "rotation:z", b.rotation.z + 8.0, 0.7)
	shots[2]["call"] = Staging.both(shots[2]["call"], func() -> void:
		for b in bolts:
			b.visible = false
		ra.express(&"gasp", 0.0)
		var tw := ra.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void: ra.express(&"worried", 0.2)))
	shots[3]["call"] = func() -> void:
		for b in bolts:
			b.visible = false
		var tw := ra.create_tween()
		tw.tween_interval(0.3)
		# The swoon: eyes shut, mouth an "oh", head thrown back, a little sway away...
		tw.tween_callback(func() -> void:
			var shut := (PonyActing.FACES[&"neutral"] as Dictionary).duplicate()
			shut[&"CloseEyes"] = 1.0
			shut[&"MouthO"] = 0.4
			shut[&"JawOpen"] = 0.2
			ra.acting.set_weights(shut, 0.15)
			SceneSound.play(world, &"fall_whistle", -8.0))
		tw.tween_property(pose, "neck", deg_to_rad(-28.0), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(k: float) -> void: ra.global_transform = lie_at.call(k), 0.0, 0.06, 0.4) \
			.set_trans(Tween.TRANS_SINE)
		tw.tween_interval(0.25)
		# ...and down she goes, one smooth roll onto her side on the chaise, head settling.
		tw.tween_method(func(k: float) -> void: ra.global_transform = lie_at.call(k), 0.06, 1.0, 0.65) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(pose, "neck", deg_to_rad(8.0), 0.65)
		# Legs folded softly along her, not stuck out at the lens like a dropped toy (t8j).
		tw.parallel().tween_property(pose, "front", deg_to_rad(-55.0), 0.65)
		tw.parallel().tween_property(pose, "hind", deg_to_rad(-35.0), 0.65)
		tw.tween_callback(func() -> void:
			SceneSound.play(world, &"rump_thud", -10.0)
			ra.squash(Vector3(0, 1, 0), 0.04, 0.35))
	shots[4]["call"] = func() -> void:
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
	var keep := ra.global_transform
	await st.play(shots, [set_root])
	ra.global_transform = keep
	pose.queue_free()
	set_root.queue_free()
	st.done()
