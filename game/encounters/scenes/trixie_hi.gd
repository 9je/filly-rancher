extends RefCounted
## TRIXIE, THE CHALLENGE (docs/encounter_roster.json, "The Great and Powerful Duel", the find).
## Built from ENCOUNTER BLOCKS. An empty little stage; a puff of smoke and she is on it, posing.
## "The Great and Powerful Trixie!" Her horn winds up for a flourish and fizzles: a sad little
## pop. Not a flicker of doubt on her face for more than a beat. "...challenges anypony to a
## magic duel!"
## Show reference: Trixie's entrances (S1 "Boast Busters"), her smoke and fireworks.

const Critters := preload("res://encounters/critters.gd")
const SMOKE := Color(0.62, 0.55, 0.78)
const SPARK := Color(0.25, 0.7, 1.0)


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var st := Staging.make(ranch, player, &"trixie", spot, you_dir, 3.8)
	var tx := st.actor
	var world := st.world
	# THE STAGE: a low boards box with a purple skirt, her on top of it.
	var stage := Node3D.new()
	stage.name = "TrixieStage"
	world.add_child(stage)
	stage.global_position = st.at
	stage.rotation.y = atan2(-st.to_you.x, -st.to_you.z)
	const TOP := 0.45
	var boards := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.6, 0.08, 1.8)
	boards.mesh = bm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.62, 0.43, 0.28)
	boards.material_override = wood
	stage.add_child(boards)
	boards.position.y = TOP - 0.04
	var skirt := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.5, TOP - 0.08, 1.7)
	skirt.mesh = sm
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.36, 0.25, 0.62)
	skirt.material_override = cloth
	stage.add_child(skirt)
	skirt.position.y = (TOP - 0.08) * 0.5
	# Stars on the skirt: her branding.
	for i in 3:
		var star := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.07
		sp.height = 0.14
		star.mesh = sp
		var sg := StandardMaterial3D.new()
		sg.albedo_color = Color(1.0, 0.85, 0.3)
		sg.emission_enabled = true
		sg.emission = Color(1.0, 0.8, 0.3)
		sg.emission_energy_multiplier = 0.6
		star.material_override = sg
		stage.add_child(star)
		star.position = Vector3(-0.8 + i * 0.8, TOP * 0.5, 0.86)
	ToonStyler.style(stage, &"prop", {})
	tx.global_position = st.at + Vector3(0, TOP, 0)
	tx.face(st.talk)
	tx.express(&"smug", 0.0)
	# Her horn tip, from her face: up and a touch forward of it.
	# Her horn tip, in skeleton space: measured on her rig's rest pose, 0.6 above the middle of
	# her eyes (eyes at y 1.53, the horn mesh 0.34 tall from the crown at about 1.85), carried by
	# her Head bone as it moves. (t2: a skinned mesh's box isn't in world space; the glow floated
	# off beside her.)
	var sk := tx.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hb := sk.find_bone("Head")
	var eye_mid := (sk.get_bone_global_rest(sk.find_bone("LeftEye")).origin
		+ sk.get_bone_global_rest(sk.find_bone("RightEye")).origin) * 0.5
	# 0.42 up, a touch forward: t4 at 0.6 floated a horn length above the tip.
	var tip_rest := eye_mid + Vector3(0, 0.42, 0.06)
	var horn := func() -> Vector3:
		var now := sk.get_bone_global_pose(hb) * sk.get_bone_global_rest(hb).affine_inverse()
		return sk.global_transform * (now * tip_rest)
	# Her muzzle, the same way (take 8: the cough came from beside her chin, not her mouth).
	var muzzle_rest := eye_mid + Vector3(0, -0.15, 0.2)
	var muzzle := func() -> Vector3:
		var now := sk.get_bone_global_pose(hb) * sk.get_bone_global_rest(hb).affine_inverse()
		return sk.global_transform * (now * muzzle_rest)
	var close1 := st.close(3.6, "trixie/1", "The Great and Powerful Trixie!", 0.5, 38.0, 3.2, 32.0)
	# 24 degrees, not 14: at 14 your head crept into the right edge (t5).
	var close2 := st.close(5.0, "", "", 0.0, 24.0, 3.0, 30.0)
	tx.visible = false
	# The horn's glow: a small bright ball at the tip, swelling for the flourish.
	var glow := MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 0.08
	gs.height = 0.16
	glow.mesh = gs
	var gm := StandardMaterial3D.new()
	gm.albedo_color = SPARK
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.material_override = gm
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visible = false
	world.add_child(glow)
	var shots := [
		# 1. An empty little stage in the square, purple skirt, gold stars. Then: POOF.
		st.establish(2.6, 6.0, 1.4, 40.0),
		# 2. Close, posed: the introduction.
		close1,
		# 3. Close on her horn: it winds up, swells... and fizzles with a sad little pop.
		{"from": Vector3.ZERO, "ease": "hold", "time": 3.6, "fov": 34.0, "dof": "look"},
		# 4. Her face, a frontal: a wince, then smug again as if nothing happened. The challenge.
		close2,
		# 5. The stage and you, square on.
		st.two_shot(3.0, 6.0, 1.3, 42.0),
	]
	# The horn insert, measured once she is on the stage: low and to the camera side of her.
	var hp: Vector3 = horn.call()
	# Her head and horn together, the horn in the top third (t1: 1.3 m off framed her ear).
	var hf := tx.face_point()
	# Take 8: the backfire cloud went out of the top of the frame ("horn smoke cut out of
	# frame, wider might read"): further back and a wider lens, aimed just above the horn so
	# her face sits low and the cloud has the top half of the frame.
	shots[2]["from"] = hf.lerp(hp, 0.5) + (st.to_you * 0.55 + st.cam_side * 0.85).normalized() * 4.3 + Vector3(0, -0.15, 0)
	shots[2]["look"] = hf.lerp(hp, 0.75) + Vector3(0, 0.08, 0)
	# The rear lifts her head 2 m over the boards: the two-shot looks higher and wider so her
	# horn and its firework stay in frame (t9a cropped her head).
	shots[4]["look"] = (shots[4]["look"] as Vector3) + Vector3(0, 0.5, 0)
	shots[4]["fov"] = 46.0
	shots[0]["call"] = func() -> void:
		var tw := tx.create_tween()
		tw.tween_interval(1.1)
		tw.tween_callback(func() -> void:
			Critters.smoke(world, st.at + Vector3(0, TOP + 0.75, 0), 22, 0.4, SMOKE, Vector3.UP, 1.3, 3)
			SceneSound.play(world, &"okay_sparkle")
			tx.visible = true
			tx.squash(Vector3(0, 1, 0), 0.15, 0.5))
	shots[1]["call"] = Staging.both(shots[1]["call"], func() -> void:
		tx.visible = true
		tx.express(&"smug", 0.0))
	# Soot: her own materials darkened (take 5: a see-through overlay on the same skin lost
	# the depth test on alternate frames and blinked on and off, "the flickering").
	var soot_mats := []
	for mi: MeshInstance3D in tx.body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null or m.get_shader_parameter(&"albedo") == null and not m.shader.code.contains("uniform vec4 albedo"):
				continue
			var d := m.duplicate() as ShaderMaterial
			var a0: Variant = m.get_shader_parameter(&"albedo")
			soot_mats.append([d, a0 if a0 is Color else Color.WHITE])
			mi.set_surface_override_material(i, d)
	var soot := {"a": 0.0}
	var set_soot := func(k: float) -> void:
		soot["a"] = k
		for e: Array in soot_mats:
			var c: Color = e[1]
			(e[0] as ShaderMaterial).set_shader_parameter(&"albedo", c.lerp(Color(c.r * 0.6, c.g * 0.58, c.b * 0.6, c.a), k))
	var cin := Cinematic.shared(ranch.get_tree())
	# 3. The big trick (owner, take 4: the fizzle wasn't funny). It swells, wobbles, shrinks
	# to one sad spark that drips off her horn... a beat of silence... and BACKFIRES in her face.
	shots[2]["call"] = func() -> void:
		tx.express(&"determined", 0.15)
		glow.visible = true
		glow.global_position = hp
		glow.scale = Vector3.ONE * 0.4
		gm.albedo_color.a = 1.0
		SceneSound.play(world, &"okay_sparkle", -2.0)
		var tw := glow.create_tween()
		tw.tween_property(glow, "scale", Vector3.ONE * 2.6, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		for k in 3:
			tw.tween_property(glow, "scale", Vector3.ONE * 2.1, 0.09)
			tw.tween_property(glow, "scale", Vector3.ONE * 2.6, 0.09)
		tw.tween_property(glow, "scale", Vector3.ONE * 0.35, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			tx.express(&"worried", 0.2)
			# The sad spark: a drop that falls off the tip and goes out.
			var drop := MeshInstance3D.new()
			var dm := SphereMesh.new()
			dm.radius = 0.025
			dm.height = 0.05
			drop.mesh = dm
			drop.material_override = gm.duplicate()
			world.add_child(drop)
			drop.global_position = hp
			var dt := drop.create_tween()
			dt.tween_property(drop, "global_position", hp + Vector3(0, -0.7, 0) + st.to_you * 0.1, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			dt.parallel().tween_property(drop.material_override, "albedo_color:a", 0.0, 0.7)
			dt.tween_callback(drop.queue_free)
			SceneSound.play(world, &"rump_thud", -16.0))
		tw.tween_interval(0.75)
		tw.tween_callback(func() -> void:
			glow.visible = false
			# Soot gray, not black blobs over her whole close-up (take 5).
			# Take 6: no soot (darkened, she read as dim, not blown up). The burst is the blowup:
			# bigger, and it swallows her head for a beat.
			# Take 8: one opaque toon cloud with an outline, billowing up off the horn, gone
			# before the cut (a cloud left over her horn in the next shot read as a bug, take 7).
			Critters.smoke(world, hp + Vector3(0, 0.04, 0), 16, 0.17, Color(0.55, 0.53, 0.6), Vector3.UP, 0.85, 9)
			SceneSound.play(world, &"bonk", 0.0)
			cin.kick(0.04)
			tx.express(&"wince", 0.0)
			# Small: in the horn close-up a 30% squash threw her head about the frame.
			tx.squash(Vector3(0, 1, 0), 0.07, 0.5))
	# 4. Sooty. A cough of smoke; then smug again, as if nothing happened.
	shots[3]["call"] = func() -> void:
		glow.visible = false
		tx.express(&"dazed", 0.0)
		# Take 7: no horn wisp while she brags (it read as a buggy second cloud).
		var tw := tx.create_tween()
		tw.tween_interval(0.6)
		# Take 8: "the second plume still looks bad". Rebuilt: two little coughs, each a
		# small toon puff ring out of her mouth that drifts forward and up and pops.
		for k in 2:
			tw.tween_callback(func() -> void:
				var m: Vector3 = muzzle.call()
				# Light puffs (dark ones read as a smudge on her coat), out and only a little up.
				Critters.smoke(world, m + st.to_you * 0.08 + Vector3(0, -0.04, 0), 5, 0.05 + 0.015 * k,
					Color(0.8, 0.79, 0.85), (st.to_you + Vector3.UP * 0.3).normalized(), 0.8, 20 + k)
				tx.squash(Vector3(0, 1, 0), 0.04, 0.25)
				SceneSound.play(world, &"head_shake", -6.0 - 2.0 * k))
			tw.tween_interval(0.32)
		tw.tween_interval(0.4)
		tw.tween_callback(func() -> void: tx.express(&"smug", 0.2))
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void: tx.speak("trixie/2", "I hereby challenge you, Ponyvillians.", st.cin))
	# 5. Polish (take 8, "make it shine"): this time the trick WORKS. She rears and her horn
	# throws a little firework of gold and blue stars over the stage. Ta-da.
	shots[4]["call"] = func() -> void:
		tx.express(&"grin", 0.2)
		tx.clip(&"rear", 0.2)
		var tw := tx.create_tween()
		# At the top of the rear (in-game t9: at 0.55 s she was already coming down).
		tw.tween_interval(0.3)
		tw.tween_callback(func() -> void:
			var h: Vector3 = horn.call()
			Critters.sparks(world, h, 18, 1.4, 11)
			SceneSound.play(world, &"okay_sparkle", -1.0))
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			Critters.sparks(world, horn.call() + Vector3(0, 0.3, 0), 14, 1.1, 12))
	await st.play(shots, [stage, glow])
	stage.queue_free()
	glow.queue_free()
	st.done()
