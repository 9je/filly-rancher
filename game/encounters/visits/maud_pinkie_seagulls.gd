extends RefCounted
## "FLOCK OF SEAGULLS" (later visit; PLAN.md, the owner's bit: Pulp Fiction, Maud over Pinkie).
## Both sisters live on the ranch. Pinkie is at her pen gate, mid-snack, a crate of cupcakes.
## Maud walks up. The menace is the monotone and the camera: low, slow, a long silence, Pinkie
## frozen with her cheeks full. "You. Flock of Seagulls. You know why we're here?" Nothing. A
## hoof comes up, slowly... with a rock on it. "Brought you a rock." "AWW!"
## Captions only (no voice takes for either of them yet).

const Kit := preload("res://encounters/visits/visit_kit.gd")
const HoofOffer := preload("res://encounters/visits/hoof_offer.gd")
const CONFETTI := [Color(1.0, 0.45, 0.75), Color(0.45, 0.75, 1.0), Color(1.0, 0.85, 0.35),
	Color(0.55, 0.9, 0.5)]


static func _cupcake(parent: Node3D, at: Vector3, paper: Color, icing: Color) -> Node3D:
	var c := Node3D.new()
	c.name = "Cupcake"
	parent.add_child(c)
	c.position = at
	var cup := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.075
	cm.bottom_radius = 0.058
	cm.height = 0.08
	cup.mesh = cm
	cup.material_override = Kit.mat(paper)
	c.add_child(cup)
	cup.position.y = 0.04
	Kit.ball(c, 0.082, Kit.mat(icing, 0.15), Vector3(0, 0.1, 0), Vector3(1, 0.62, 1))
	Kit.ball(c, 0.055, Kit.mat(icing.lightened(0.15), 0.15), Vector3(0, 0.145, 0), Vector3(1, 0.7, 1))
	Kit.ball(c, 0.022, Kit.mat(Color(0.9, 0.12, 0.2), 0.2), Vector3(0, 0.19, 0))
	return c


static func _crate(world: Node3D, at: Vector3, yaw: float) -> Node3D:
	var k := Node3D.new()
	k.name = "SnackCrate"
	world.add_child(k)
	k.global_position = at
	k.rotation.y = yaw
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.62, 0.46, 0.5)
	box.mesh = bm
	box.material_override = Kit.mat(Color(0.72, 0.52, 0.32))
	k.add_child(box)
	box.position.y = 0.23
	# Slats: two darker bands round it.
	for y: float in [0.1, 0.34]:
		var s := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.64, 0.05, 0.52)
		s.mesh = sb
		s.material_override = Kit.mat(Color(0.55, 0.37, 0.22))
		k.add_child(s)
		s.position.y = y
	# A checked cloth on top.
	var cloth := MeshInstance3D.new()
	var cl := BoxMesh.new()
	cl.size = Vector3(0.5, 0.012, 0.4)
	cloth.mesh = cl
	cloth.material_override = Kit.mat(Color(1.0, 0.72, 0.82))
	k.add_child(cloth)
	cloth.position.y = 0.466
	return k


static func _rock(parent: Node3D) -> Node3D:
	var r := Node3D.new()
	r.name = "TheRock"
	parent.add_child(r)
	# A mid slate gray, darker than her coat so it reads against her chest (it is toon-shaded
	# below: plain-lit in her shade it read as a black lump).
	var gray := Kit.mat(Color(0.5, 0.48, 0.5))
	Kit.ball(r, 0.12, gray, Vector3.ZERO, Vector3(1.15, 0.8, 1.0))
	Kit.ball(r, 0.07, Kit.mat(Color(0.42, 0.4, 0.43)), Vector3(0.05, 0.035, 0.02), Vector3(1.0, 0.8, 1.1))
	return r


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	# You stand well back: a witness to this, not in it.
	var st := Staging.make(ranch, player, &"pinkiepie", spot, you_dir, 6.2)
	var pk := st.actor
	var world := st.world
	var u := st.to_you
	var c := st.cam_side
	var fx: Array = []
	fx.append(Kit.hush(world))
	var breeze := SceneSound.bed(world, &"breeze", -6.0, 2.0)
	Kit._log(SceneSound.ROOT + "maud/breeze.ogg", -9.0, 1.0)
	fx.append(breeze)
	# PINKIE faces the cameras' side, her snack crate in front of her.
	var crate_at := st.on_ground(st.at + c * 0.95)
	var crate := _crate(world, crate_at, atan2(-c.x, -c.z))
	fx.append(crate)
	var cakes: Array[Node3D] = []
	for i in 3:
		var cols := [[Color(0.55, 0.8, 1.0), Color(1.0, 0.6, 0.8)], [Color(1.0, 0.85, 0.4), Color(0.75, 0.55, 0.35)],
			[Color(0.7, 0.95, 0.6), Color(1.0, 0.95, 0.97)]]
		cakes.append(_cupcake(crate, Vector3(-0.15 + 0.15 * i, 0.47, 0.05 * (i % 2)), cols[i][0], cols[i][1]))
	ToonStyler.style(crate, &"prop", {})
	pk.face(crate_at)
	pk.express(&"happy", 0.0)
	# Her head goes down to the crate and up again as she eats (the neck of the splat pose).
	var bow: SkeletonModifier3D = (load("res://encounters/splat_pose.gd") as GDScript).call("attach",
		pk.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	for k: String in ["front", "hind", "splay", "tail"]:
		bow.set(k, 0.0)
	bow.set("neck", deg_to_rad(38.0))
	var munching := {"on": true}
	var chew := func() -> void:
		var tw := pk.create_tween()
		tw.tween_property(bow, "influence", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if munching["on"]:
				Kit.sfx(world, "cupcake_nom", -4.0, 1.1))
		tw.tween_interval(0.25)
		tw.tween_property(bow, "influence", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if munching["on"]:
				pk.acting.say(0.6))
	# MAUD walks up from your side to stand over her.
	var maud_at := st.on_ground(st.at + u * 1.55 + c * 0.35)
	var maud_from := st.on_ground(st.at + u * 7.5 - c * 1.2)
	var md := StageActor.spawn(world, &"maudpie", maud_from)
	fx.append(md)
	md.face(maud_at)
	md.express(&"deadpan", 0.0)
	md.acting.talk_size = 0.4
	md.acting.blink_interval = Vector2(40.0, 60.0)
	# The camera-side forehoof (the far one came up behind her chest and hid the rock). She
	# faces Pinkie at the end: her right side is facing x up.
	var md_fwd := st.at - maud_at
	md_fwd.y = 0.0
	var near_right := md_fwd.normalized().cross(Vector3.UP).dot(c) > 0.0
	var offer: SkeletonModifier3D = HoofOffer.attach(md.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D, near_right)
	# The rock rides on her hoof: where the hoof is, worked out from the leg's rest pose turned
	# as the offer turns it (a BoneAttachment did not see the modifier's pose: take 1).
	var rock := _rock(world)
	fx.append(rock)
	rock.visible = false
	var sk := offer.get_skeleton() as Skeleton3D
	# The rock sits on the sole of the held-up hoof: the hoof bone points up the hoof, its far
	# end is the sole (the modifier keeps the pose it last set: a BoneAttachment did not see it).
	var hoof_at := func() -> Vector3:
		var hp: Transform3D = sk.global_transform * (offer.get("hoof_pose") as Transform3D)
		return hp.origin + hp.basis.y.normalized() * 0.13 * sk.global_transform.basis.get_scale().y \
			+ Vector3(0, 0.07, 0)
	var ride := func(_t: float) -> void:
		if rock.visible:
			rock.global_position = hoof_at.call()
	rock.create_tween().set_loops().tween_method(ride, 0.0, 1.0, 1.0)
	ToonStyler.style(rock, &"prop", {})
	# The styler sets surface overrides, which a ball's own material_override would hide: let
	# the toon one show (outlined, banded, its shade lifted like the rest of the props).
	for mi: MeshInstance3D in rock.find_children("*", "MeshInstance3D", true, false):
		if mi.get_surface_override_material(0) is ShaderMaterial:
			mi.material_override = null
			(mi.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter(&"shadow_fill", 0.62)
	# Where faces are once the two face each other.
	var pk_face := pk.face_point()
	md.global_position = maud_at
	md.face(st.at)
	var md_face := md.face_point()
	md.global_position = maud_from
	md.face(maud_at)
	var line := (md_face - pk_face)
	line.y = 0.0
	line = line.normalized()
	# THE SHOTS.
	# 1. Wide: a sunny pen gate, Pinkie and her cupcakes. Bliss.
	var est := {"from": st.at + c * 5.4 + u * 1.4 + Vector3(0, 1.35, 0),
		"to": st.at + c * 4.7 + u * 1.2 + Vector3(0, 1.25, 0),
		"look": st.at + c * 0.5 + u * 0.3 + Vector3(0, 0.6, 0), "time": 4.0, "fov": 36.0, "ease": "linear"}
	# 2. Close: cheeks full, happy as anything.
	var snack := {"from": pk_face + c * 2.6 + u * 0.7 + Vector3(0, -0.05, 0), "ease": "hold",
		"look": pk_face + Vector3(0, -0.12, 0), "time": 3.0, "fov": 34.0, "dof": "look"}
	# 3. Low behind the crate, past Pinkie: Maud walking in, unhurried, filling the frame.
	var walk := {"from": crate_at + c * 0.7 - u * 0.3 + Vector3(0, 0.32, 0),
		"look": maud_from.lerp(maud_at, 0.5) + Vector3(0, 0.9, 0),
		"look_to": maud_at + Vector3(0, 0.85, 0), "time": 5.2, "fov": 46.0, "ease": "linear"}
	# 4. Pinkie, mid-chew: stops. Her eyes slide over.
	var freeze := {"from": pk_face + c * 2.5 + u * 0.35 + Vector3(0, 0.0, 0), "ease": "hold",
		"look": pk_face + Vector3(0, -0.08, 0), "time": 2.8, "fov": 32.0, "dof": "look"}
	# 5. Maud from below Pinkie's eye line, a slow push in: the line.
	var m_side := (c * 0.8 - line * 0.6).normalized()
	var menace := {"from": md_face + m_side * 3.1 + Vector3(0, -0.45, 0),
		"to": md_face + m_side * 2.5 + Vector3(0, -0.35, 0),
		"look": md_face + Vector3(0, -0.06, 0), "time": 6.6, "fov": 30.0, "ease": "linear", "dof": "look"}
	# 6. Pinkie, closer: nothing. A crumb. One blink.
	var crumb := {"from": pk_face + c * 2.1 + u * 0.1 + Vector3(0, 0.0, 0),
		"to": pk_face + c * 1.85 + u * 0.1 + Vector3(0, 0.0, 0),
		"look": pk_face + Vector3(0, -0.06, 0), "time": 3.8, "fov": 30.0, "ease": "linear", "dof": "look"}
	# 7. Side-on, the two of them. Silence. Maud's hoof comes up, slowly.
	var two := st.at.lerp(maud_at, 0.5)
	var standoff := {"from": two + c * 4.2 + Vector3(0, 0.85, 0), "ease": "hold",
		"look": two + Vector3(0, 0.75, 0), "time": 3.6, "fov": 38.0}
	# 8. The hoof, the rock on it, Pinkie's face soft behind: "Brought you a rock."
	var gift := {"setup": func() -> Dictionary:
			var rp: Vector3 = hoof_at.call()
			# Side-on and close, the rock on her held-up hoof under her deadpan face (square on
			# from far, the hoof read as a leg reaching out; nearer than 2 m, Pinkie's body or
			# Maud's mane filled half the frame).
			var from := rp + c * 2.6 + line * 0.35 + Vector3(0, 0.3, 0)
			return {"from": from, "look": rp.lerp(md_face, 0.45)},
		"ease": "hold", "time": 3.8, "fov": 32.0}
	# 9. Pinkie: "AWW!"
	var aww := {"from": pk_face + c * 2.4 + u * 0.5 + Vector3(0, -0.05, 0), "ease": "hold",
		"look": pk_face + Vector3(0, -0.05, 0), "time": 3.0, "fov": 36.0, "dof": "look"}
	# 10. Wide: Pinkie bouncing, Maud as she was.
	var after := {"from": two + c * 5.0 + Vector3(0, 1.0, 0), "to": two + c * 5.4 + Vector3(0, 1.05, 0),
		"look": two + Vector3(0, 0.8, 0), "time": 4.4, "fov": 40.0}
	var shots := [est, snack, walk, freeze, menace, crumb, standoff, gift, aww, after]
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.has(k):
				st._cam(s[k])
	est["call"] = func() -> void:
		chew.call()
		var tw := pk.create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(chew)
	snack["call"] = func() -> void:
		pk.express(&"grin", 0.2)
		var tw := pk.create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			chew.call()
			if is_instance_valid(cakes[0]):
				cakes[0].visible = false)
		tw.tween_interval(1.4)
		tw.tween_callback(func() -> void: pk.acting.set_weights({&"Cheeks": 1.0, &"MouthCurve": 0.6, &"DelightBrows": 0.6}, 0.2))
	walk["call"] = func() -> void:
		md.clip(&"walk", 0.1)
		var tw := md.glide([maud_at], 4.6)
		tw.tween_callback(func() -> void:
			md.clip(&"idle", 0.3)
			var y0 := md.rotation.y
			var d := st.at - md.global_position
			md.create_tween().tween_property(md, "rotation:y", y0 + wrapf(atan2(-d.x, -d.z) - y0, -PI, PI), 0.5) \
				.set_trans(Tween.TRANS_SINE))
		# Pinkie chews on, happily, through all of it.
		var pt := pk.create_tween()
		pt.tween_interval(0.8)
		pt.tween_callback(chew)
		pt.tween_interval(1.6)
		pt.tween_callback(chew)
	freeze["call"] = func() -> void:
		munching["on"] = false
		md.global_position = maud_at
		md.face(st.at)
		md.clip(&"idle", 0.0)
		# Stopped dead, cheeks full: then only her eyes move, to Maud.
		pk.acting.set_weights({&"Cheeks": 1.0, &"MouthPuckerer": 0.5, &"SurpriseBrows": 0.7}, 0.08)
		var tw := pk.create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: pk.acting.gaze(Vector2(0.07, 0.0)))
	menace["call"] = func() -> void:
		md.express(&"deadpan", 0.0)
		var tw := md.create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: Kit.say(md, "", "You. Flock of Seagulls.", st.cin))
		tw.tween_interval(2.6)
		tw.tween_callback(func() -> void: Kit.say(md, "", "You know why we're here?", st.cin))
	crumb["call"] = func() -> void:
		var cr := Kit.ball(world, 0.014, Kit.mat(Color(0.75, 0.55, 0.35)), pk_face + Vector3(0, -0.32, 0) + c * 0.12)
		fx.append(cr)
		var tw := cr.create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(cr, "global_position", st.on_ground(cr.global_position) + Vector3(0, 0.01, 0), 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var bt := pk.create_tween()
		bt.tween_interval(2.4)
		bt.tween_callback(pk.acting.blink)
	standoff["call"] = func() -> void:
		var tw := md.create_tween()
		tw.tween_interval(1.4)
		tw.tween_callback(func() -> void: rock.visible = true)
		tw.tween_property(offer, "influence", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	gift["call"] = func() -> void:
		offer.influence = 1.0
		rock.visible = true
		var tw := md.create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void: Kit.say(md, "", "Brought you a rock.", st.cin))
	aww["call"] = func() -> void:
		var tw := pk.create_tween()
		tw.tween_interval(0.55)
		tw.tween_callback(func() -> void:
			pk.express(&"laugh", 0.12)
			Kit.say(pk, "", "AWW!", st.cin)
			pk.squash(Vector3(0, 1, 0), 0.12, 0.5)
			Kit.cue(world, &"party_pop", -6.0, 1.1))
	after["call"] = func() -> void:
		pk.express(&"grin", 0.0)
		pk.acting.gaze(Vector2.ZERO)
		# Little hops on the spot; Maud lowers the hoof (the rock is Pinkie's now: it stays up,
		# she has not taken it yet; Maud waits).
		var tw := pk.create_tween()
		for k in 3:
			tw.tween_property(pk.body, "position:y", 0.22, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(pk.body, "position:y", 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var mt := md.create_tween()
		mt.tween_interval(2.4)
		mt.tween_callback(func() -> void: md.express(&"deadpan_warm", 0.8))
	await st.play(shots, [md, crate])
	SceneSound.stop(breeze, 0.6)
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()
	st.done()
