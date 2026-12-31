extends RefCounted
## "FLOCK OF SEAGULLS" (later visit; PLAN.md, the owner's bit: Pulp Fiction, Maud over Pinkie;
## reworked 2026-12-22 on his notes: she is in her own pen, sad, her hair flat, and the line is
## said to get her attention).
##
## Pinkie threw a party in her pen and nopony came. Her hair has gone flat again. She sits with
## her back to the gate, having it anyway, with a sack of flour and a pail of turnips. Maud comes
## in. "Pinkie." Nothing. "Pinkie Pie." Nothing. "You. Flock of Seagulls." Her head comes round.
## POOF. "Seagulls?! Where?!" ... "On your head."

const Kit := preload("res://encounters/visits/visit_kit.gd")
const SAD_BODY := "res://assets/converted/ponies/pinkamena.glb"
const BITS := [Color(1.0, 0.45, 0.75), Color(0.45, 0.75, 1.0), Color(1.0, 0.85, 0.35), Color(0.55, 0.9, 0.5)]
## Her mark, and Maud's, in the pen (visit_set.gd's a and b).
const HER := Vector2(-0.45, 0.0)
const MAUD := Vector2(2.6, 0.3)
const TABLE := -2.15
const LOW := 0.42


static func dress(s: VisitSet) -> void:
	s.pony.set_meta(&"flat_again", true)
	s.pony.call("wear_body", SAD_BODY)
	s.hold(HER.x, HER.y, -s.out, &"sit", LOW)
	s.pony.call("show_face", &"sad", 86400.0)
	s.prop(&"tea_table", TABLE, 0.0, 0.0, 0.72, s.out)
	s.prop(&"cake", TABLE, -0.1, 0.4, 0.62, s.out)
	for g: Array in [[&"guest_flour", -1.12], [&"guest_turnips", 1.12]]:
		var way := s.side * -signf(g[1])
		s.prop(&"tea_chair", TABLE - 0.1, g[1], 0.0, 1.0, way)
		s.prop(g[0], TABLE - 0.1, g[1], 0.36, 0.9, way)
	# Two balloons that gave up.
	for k: Array in [[-0.9, 2.2, Color(1.0, 0.5, 0.75), 80.0], [-2.9, -2.3, Color(0.5, 0.78, 1.0), 100.0]]:
		var b := s.prop(&"balloon", k[0], k[1], 0.16, 0.42, s.out)
		s.GameProps.tint(b, k[2])
		b.rotation.z = deg_to_rad(k[3])
	s.block(TABLE, 0.0, 0.8, 1.0)
	# Maud, if this is her pen as well: over by the rails, looking at her (out of the first two
	# shots, so she walks into the second one).
	for inst: PonyInstance in s.pen.ponies():
		var maud := s.pen.body_for(inst.uid) as Node3D if inst.data_id == &"maudpie" else null
		if maud != null:
			s.hold_too(maud, 1.9, -3.1, s.at(HER.x, HER.y) - s.at(1.9, -3.1))


## However the scene ends (played out, or skipped): her hair is back.
static func finish(s: VisitSet) -> void:
	if is_instance_valid(s.pony) and s.pony.has_meta(&"flat_again"):
		s.pony.remove_meta(&"flat_again")
		s.pony.call("wear_body", "")
		s.pony.call("show_face", &"grin", 5.0)


## Whose bodies run() stands up, and which: put together before it may begin (visit_scenes.gd).
static func cast(_world: Node) -> Array:
	return [[&"pinkiepie", SAD_BODY], [&"maudpie", ""], [&"pinkiepie", ""]]


static func run(s: VisitSet, player: Node3D) -> void:
	var world := s.ranch
	var pk := s.step_in(SAD_BODY)
	pk.express(&"sad", 0.0)
	var hd := s.actor_head
	var fx: Array = [Kit.hush(world)]
	var breeze := SceneSound.bed(world, &"breeze", -6.0, 1.5)
	Kit._log(SceneSound.ROOT + "maud/breeze.ogg", -9.0, 1.0)
	fx.append(breeze)
	var pk_face := pk.face_point()
	# MAUD: out of her own spot if she lives in this pen; in at the gate if she lives elsewhere.
	var maud_at := s.at(MAUD.x, MAUD.y)
	var maud_body: Node3D = null
	for inst: PonyInstance in s.pen.ponies():
		if inst.data_id == &"maudpie":
			maud_body = s.pen.body_for(inst.uid)
	var maud_from := s.floor_at(7.6, 0.9)
	if maud_body != null:
		maud_from = maud_body.global_position
		maud_from.y = s.pen.global_position.y
		s.things["maud"] = maud_body
	var md := StageActor.spawn(world, &"maudpie", maud_from)
	md.visible = false
	fx.append(md)
	md.express(&"deadpan", 0.0)
	md.acting.talk_size = 0.4
	md.acting.blink_interval = Vector2(40.0, 60.0)
	s.pen.gate_hold = 1
	# Where her face will be.
	md.global_position = maud_at
	md.face(s.at(HER.x, HER.y))
	var md_face := md.face_point()
	md.global_position = maud_from
	md.face(maud_at)
	var stand := s.at(HER.x, HER.y, 0.0)

	# 1. From where you were looking, over the gate: a party for one. Her back, her flat hair.
	var arrive := s.glide_in(s.at(2.3, 2.6, 1.95), s.at(-1.1, 0.0, 0.75), 3.4, 44.0)
	# 2. Across the table: her face. Somepony comes in behind her. "Pinkie."
	var alone := {"from": pk_face - s.out * 2.35 + s.side * 0.55 + Vector3(0, 0.1, 0),
		"to": pk_face - s.out * 2.15 + s.side * 0.5 + Vector3(0, 0.08, 0),
		"look": pk_face + s.side * 0.12 + Vector3(0, -0.02, 0), "time": 5.0, "fov": 40.0, "ease": "linear", "dof_amount": 0.05}
	# 3. Maud, over Pinkie's shoulder: "Pinkie Pie."
	var again := {"from": md_face - s.out * 2.2 + s.side * 1.0 + Vector3(0, 0.05, 0), "ease": "hold",
		"look": md_face + Vector3(0, -0.12, 0), "time": 2.6, "fov": 34.0, "dof": "look"}
	# 4. Nothing. One slow blink.
	var nothing := {"from": pk_face - s.out * 1.85 + s.side * 0.3, "ease": "hold",
		"look": pk_face + Vector3(0, -0.04, 0), "time": 2.5, "fov": 34.0, "dof": "look"}
	# 5. Low, slow, closer: the line.
	var menace := {"from": md_face - s.out * 2.5 + s.side * 0.75 + Vector3(0, -0.5, 0),
		"to": md_face - s.out * 1.95 + s.side * 0.6 + Vector3(0, -0.38, 0),
		"look": md_face + Vector3(0, -0.05, 0), "time": 4.0, "fov": 30.0, "ease": "linear", "dof": "look"}
	# 6. A beat. Her eyes open. Her head comes round.
	var heard := {"from": nothing["from"], "to": pk_face - s.out * 1.7 + s.side * 0.35, "ease": "linear",
		"look": pk_face + Vector3(0, 0.0, 0), "time": 3.2, "fov": 34.0, "dof": "look"}
	# 7. Side-on, both of them, and the room it needs: POOF.
	var mid := s.at(0.95, 0.1)
	var poof := {"from": mid + s.side * 3.6 + Vector3(0, 1.25, 0), "to": mid + s.side * 3.75 + Vector3(0, 1.3, 0),
		"look": mid + Vector3(0, 1.0, 0), "time": 3.0, "fov": 52.0, "ease": "out"}
	# 8. "Seagulls?! Where?!"
	var where := {"setup": func() -> Dictionary:
			var f := pk.face_point()
			return {"from": f + s.out * 1.35 + s.side * 2.2 + Vector3(0, -0.05, 0), "look": f + Vector3(0, 0.12, 0)},
		"ease": "hold", "time": 2.9, "fov": 42.0, "dof": "look"}
	# 9. "On your head."
	var head_shot := {"from": md_face - s.out * 1.75 + s.side * 1.6 + Vector3(0, -0.05, 0), "ease": "hold",
		"look": md_face + Vector3(0, -0.05, 0), "time": 2.6, "fov": 32.0, "dof": "look"}
	# 10. She looks up. It is all back. Maud goes home.
	var both := {"from": mid + s.side * 3.75 + Vector3(0, 1.3, 0), "ease": "hold",
		"look": mid + Vector3(0, 1.0, 0), "time": 3.8, "fov": 52.0}
	var shots := [arrive, alone, again, nothing, menace, heard, poof, where, head_shot, both]

	var after := func(secs: float, f: Callable) -> void:
		var tw := pk.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)
	alone["call"] = func() -> void:
		md.visible = true
		md.clip(&"walk", 0.1)
		var tw := md.glide([maud_at], clampf(maud_from.distance_to(maud_at) / 1.9, 0.8, 3.0))
		tw.tween_callback(func() -> void:
			md.clip(&"idle", 0.3)
			var y0 := md.rotation.y
			var d := stand - md.global_position
			md.create_tween().tween_property(md, "rotation:y", y0 + wrapf(atan2(-d.x, -d.z) - y0, -PI, PI), 0.4) \
				.set_trans(Tween.TRANS_SINE))
		after.call(3.5, func() -> void: Kit.say(md, "maudpie/pinkie", "Pinkie.", s.cin))
	again["call"] = func() -> void:
		md.stop()
		md.global_position = maud_at
		md.face(stand)
		md.clip(&"idle", 0.0)
		after.call(0.6, func() -> void: Kit.say(md, "maudpie/pinkie_pie", "Pinkie Pie.", s.cin))
	nothing["call"] = func() -> void:
		hd.call("move", "pitch", LOW + 0.1, 1.2, 0.4)
		after.call(1.2, pk.acting.blink)
	menace["call"] = func() -> void:
		after.call(0.5, func() -> void: Kit.say(md, "maudpie/seagulls", "You. Flock of Seagulls.", s.cin))
	heard["call"] = func() -> void:
		after.call(0.6, func() -> void:
			pk.acting.set_weights({&"SurpriseBrows": 0.7}, 0.15)
			hd.call("move", "pitch", 0.0, 0.35))
		# Her open side leads: the other way her hair would be all there was to see.
		var left := Vector3.UP.cross(-s.out).dot(s.side) > 0.0
		hd.call("move", "yaw", -0.9 if left else 0.9, 0.5, 1.15)
		# And back: wait.
		hd.call("move", "yaw", 0.0, 0.3, 2.45)
	poof["call"] = func() -> void:
		hd.set("yaw", 0.0)
		hd.set("pitch", 0.0)
		after.call(0.35, func() -> void: _poof(s, world))
	where["call"] = func() -> void:
		after.call(0.3, func() -> void:
			pk.express(&"happy", 0.1)
			Kit.say(pk, "pinkiepie/seagulls_where", "Seagulls?! Where?!", s.cin))
		var h := s.actor_head
		h.call("move", "yaw", 0.5, 0.25, 0.9)
		h.call("move", "yaw", -0.5, 0.4, 1.45)
		h.call("move", "yaw", 0.0, 0.3, 2.2)
	head_shot["call"] = func() -> void:
		after.call(0.6, func() -> void: Kit.say(md, "maudpie/on_your_head", "On your head.", s.cin))
	both["call"] = func() -> void:
		var h := s.actor_head
		h.call("move", "pitch", -0.45, 0.3, 0.3)
		after.call(0.9, func() -> void:
			pk.express(&"laugh", 0.12)
			Kit.cue(world, &"pinkie_giggle"))
		h.call("move", "pitch", 0.0, 0.3, 1.5)
		after.call(1.5, func() -> void:
			pk.express(&"grin", 0.2)
			pk.clip(&"hop", 0.1))
		if maud_body == null:
			var tw := md.create_tween()
			tw.tween_interval(0.7)
			tw.tween_property(md, "rotation:y", md.rotation.y + PI, 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func() -> void:
				md.clip(&"walk", 0.15)
				md.glide([s.floor_at(8.6, 0.9)], 3.4))
	await s.play(shots, player, [md])
	s.pen.gate_hold = 0
	SceneSound.stop(breeze, 0.6)
	if maud_body != null and is_instance_valid(maud_body):
		# She stays where she walked to.
		maud_body.global_position = Vector3(md.global_position.x, maud_body.global_position.y, md.global_position.z)
		maud_body.call("face", -md.global_basis.z)
		maud_body.set(&"_home_gone", false)
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()


## Her hair comes back, all at once, in plain sight: a ring of little flat puffs bursts out BEHIND
## her head and her tail (away from the camera, so never over her face), confetti with it. She
## holds a moment so you see it; then up and round to Maud, her face to you as she turns.
static func _poof(s: VisitSet, world: Node3D) -> void:
	var pk := s.actor
	var ahead := -pk.global_basis.z.normalized()
	var head := pk.face_point() - ahead * 0.2 + Vector3(0, 0.12, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for ring: Array in [[head, 11, 0.4, 0.8, 0.2], [pk.global_position - ahead * 0.75 + Vector3(0, 0.55, 0), 7, 0.25, 0.55, 0.15]]:
		for i in int(ring[1]):
			var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / float(ring[1])
			var dir := s.out * cos(a) + Vector3.UP * sin(a)
			var back := -s.side * rng.randf_range(0.4, 0.55)
			_puff(world, ring[0] + back + dir * ring[2], ring[0] + back + dir * ring[3] * rng.randf_range(0.85, 1.15),
				ring[4] * rng.randf_range(0.75, 1.2), rng.randf_range(0.0, 0.06))
	pk.create_tween().tween_callback(func() -> void:
		s.change_body()
		pk.clip(&"idle", 0.0)
		pk.express(&"grin", 0.0)
		pk.squash(Vector3(0, 1, 0), 0.2, 0.55)
		var y0 := pk.rotation.y
		# Half way round she faces the camera.
		var half := wrapf(atan2(-s.side.x, -s.side.z) - y0, -PI, PI)
		var tw := pk.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(pk.clip.bind(&"hop", 0.1))
		tw.tween_property(pk, "rotation:y", y0 + half * 2.0, 0.5).set_trans(Tween.TRANS_SINE)
		pk.anim.animation_finished.connect(func(_n: StringName) -> void: pk.clip(&"idle", 0.15))).set_delay(0.07)
	Kit.cue(world, &"party_pop")
	Kit.cue(world, &"pinkie_boing")
	s.cin.kick(0.03)
	for i in 26:
		var bit := s.GameProps.make(&"confetti")
		world.add_child(bit)
		bit.global_position = head - s.side * 0.4
		s.GameProps.tint(bit, BITS[i % 4])
		var to := head + s.out * randf_range(-1.7, 1.7) - s.side * randf_range(0.5, 1.8) + Vector3(0, randf_range(0.2, 1.3), 0)
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", to, 0.35).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bit, "rotation", Vector3(randf() * 9.0, randf() * 9.0, 0), 1.8)
		tw.tween_property(bit, "global_position", Vector3(to.x, s.pen.global_position.y + 0.05, to.z), 1.3)


## One flat cartoon puff, always face on: a scalloped cloud shape with a darker edge.
static func _puff(world: Node3D, from: Vector3, to: Vector3, r: float, wait: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A few circles run together, drawn three times: the edge, the puff, its lit top.
	var lobes := [[Vector2(0, 0.05), 0.62], [Vector2(-0.52, -0.12), 0.42], [Vector2(0.55, -0.1), 0.38],
		[Vector2(-0.2, 0.42), 0.4], [Vector2(0.32, 0.38), 0.34], [Vector2(0.05, -0.3), 0.46]]
	for layer: Array in [[0.09, 0.0, Color(0.82, 0.16, 0.5)], [0.0, 0.01, Color(1.0, 0.6, 0.82)],
			[-0.16, 0.02, Color(1.0, 0.82, 0.92)]]:
		for lobe: Array in lobes:
			var c: Vector2 = lobe[0] + (Vector2(-0.05, 0.08) if layer[1] > 0.015 else Vector2.ZERO)
			var rr: float = lobe[1] + layer[0]
			for i in 24:
				for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * (i + 1) / 24.0) * rr, Vector2.from_angle(TAU * i / 24.0) * rr]:
					st.set_color(layer[2])
					st.add_vertex(Vector3(c.x + v.x, c.y + v.y, layer[1]))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	# (The picture's grade takes plain white down to gray.)
	m.albedo_color = Color(1.5, 1.5, 1.5)
	m.disable_fog = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Puff"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = from
	mi.scale = Vector3.ONE * 0.01
	var tw := mi.create_tween()
	tw.tween_interval(wait)
	tw.tween_property(mi, "global_position", to, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * r, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
