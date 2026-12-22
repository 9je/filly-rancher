extends RefCounted
## APPLE.MOV (later visit; take-8 note T8A1; reworked 2026-12-22 on the owner's notes: it starts
## in her pen, for a reason you can see, and ends there).
##
## A day after she moves in there is a pile of apples taller than she is IN HER PEN, and she is
## working through it: you can see and hear that from the yard. Come up to look and so does Carrot
## Top: "Applejack, what are you doing? You can't eat all those fucking apples!" She stops. Looks
## round. "Fuck you, I can eat all these apples." (Both lines are the original clip's own sound.)
## Then, in one locked-off speeded-up shot, she does. One left. She looks at it. Crunch.

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Kit := preload("res://encounters/visits/visit_kit.gd")
const RED := Color(0.86, 0.12, 0.14)
const PILE := Vector2(-0.95, 0.15)
const HER := Vector2(-0.95, -1.35)
const CARROT := Vector2(3.35, 0.55)
const R_APPLE := 0.085
const BITE := 0.95


## The pile: rings of apples in a cone, drawn as one batch, bottom first (so fewer of them is a
## lower pile), a red core in each ring so no gap shows through.
static func _pile(s: VisitSet, radius: float, h: float) -> void:
	var one := GameProps.make(&"heap_apple")
	var src := one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := src.mesh.duplicate() as Mesh
	mesh.surface_set_material(0, src.get_active_material(0))
	one.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var red := Kit.mat(RED, 0.08)
	var spots: Array[Transform3D] = []
	var cores := []
	var layers := int(h / (R_APPLE * 1.55))
	for L in layers:
		var y := R_APPLE + L * R_APPLE * 1.55
		var rr := radius * (1.0 - float(L) / float(layers)) + 0.01
		var n := maxi(1, int(TAU * rr / (R_APPLE * 2.05)))
		if rr > R_APPLE * 2.0:
			var core := Kit.ball(s, rr * 0.9, red, Vector3.ZERO, Vector3(1, minf(0.5, R_APPLE * 0.9 / (rr * 0.9)), 1))
			core.global_position = s.at(PILE.x, PILE.y, y)
			ToonStyler.style(core, &"prop", {})
			cores.append([spots.size() + n, core])
		for i in n:
			var a := TAU * float(i) / n + L * 0.37
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
			spots.append(Transform3D(turn, Vector3(cos(a) * rr, y, sin(a) * rr)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ApplePile"
	mmi.multimesh = mm
	s.add_child(mmi)
	mmi.global_position = s.at(PILE.x, PILE.y)
	# What you see on top once she has eaten the point off it: a loose layer that rides down with
	# the pile, from the middle out (the cores were a red dome).
	var disc: Array[Transform3D] = []
	for k in 7:
		var rr := k * R_APPLE * 1.75
		var n := maxi(1, int(TAU * rr / (R_APPLE * 1.95)))
		for i in n:
			var a := TAU * float(i) / n + k * 0.6
			disc.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))),
				Vector3(cos(a) * rr, rng.randf_range(-0.02, 0.03), sin(a) * rr)))
	var top := MultiMesh.new()
	top.transform_format = MultiMesh.TRANSFORM_3D
	top.mesh = mesh
	top.instance_count = disc.size()
	for i in disc.size():
		top.set_instance_transform(i, disc[i])
	top.visible_instance_count = 0
	var tmi := MultiMeshInstance3D.new()
	tmi.name = "PileTop"
	tmi.multimesh = top
	s.add_child(tmi)
	tmi.global_position = mmi.global_position
	s.things["top"] = tmi
	s.things["spots"] = spots
	s.things["pile"] = mm
	s.things["cores"] = cores
	s.things["body"] = s.block(PILE.x, PILE.y, radius, h)


## `k` of the pile is left (1 all, 0 none).
static func _left(s: VisitSet, k: float) -> void:
	var mm: MultiMesh = s.things["pile"]
	var n := int(round(mm.instance_count * k))
	mm.visible_instance_count = n
	for c: Array in s.things["cores"]:
		(c[1] as Node3D).visible = n > int(c[0])
	var tmi: MultiMeshInstance3D = s.things["top"]
	var on_top := 0
	if n > 0 and n < mm.instance_count:
		var last: Vector3 = (s.things["spots"][n - 1] as Transform3D).origin
		var rim := Vector2(last.x, last.z).length() - R_APPLE
		tmi.position.y = s.to_local(s.at(0, 0, last.y + 0.01)).y
		for i in tmi.multimesh.instance_count:
			var o := tmi.multimesh.get_instance_transform(i).origin
			if Vector2(o.x, o.z).length() > rim:
				break
			on_top = i + 1
		# The bottom layer goes with its ring, not all at once after it.
		on_top = mini(on_top, n * 2)
	tmi.multimesh.visible_instance_count = on_top


static func dress(s: VisitSet) -> void:
	_pile(s, 0.95, 1.5)
	s.hold(HER.x, HER.y, s.side)
	s.pony.call("show_face", &"happy", 86400.0)
	# She is at it already.
	var crunch := AudioStreamPlayer3D.new()
	crunch.stream = load(Kit.SFX % "apple_crunch")
	crunch.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	crunch.volume_db = -6.0
	crunch.max_distance = 22.0
	s.add_child(crunch)
	crunch.global_position = s.at(PILE.x, PILE.y, 1.0)
	var tw := s.create_tween().set_loops()
	tw.tween_callback(func() -> void:
		if s.head != null and is_instance_valid(s.head):
			_bite(s.head, func() -> void:
				if s.actor == null:
					crunch.play()))
	tw.tween_interval(2.1)


## Down into the pile, and up again.
static func _bite(h: SkeletonModifier3D, crunch: Callable, speed := 1.0) -> void:
	var tw := h.create_tween()
	tw.tween_property(h, "pitch", BITE, 0.3 / speed).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(crunch)
	tw.tween_interval(0.2 / speed)
	tw.tween_property(h, "pitch", 0.0, 0.4 / speed).set_trans(Tween.TRANS_SINE)


## However it ends: she ate them.
static func finish(s: VisitSet) -> void:
	_left(s, 0.0)
	if is_instance_valid(s.things["body"]):
		(s.things["body"] as Node).queue_free()
	if is_instance_valid(s.pony):
		s.pony.call("show_face", &"smug", 6.0)


static func run(s: VisitSet, player: Node3D) -> void:
	var world := s.ranch
	var aj := s.step_in()
	var hd := s.actor_head
	var fx: Array = [Kit.hush(world)]
	aj.express(&"happy", 0.0)
	var chewing := {"on": true}
	var munch := func(n: int, gap: float, wait := 0.0) -> void:
		var tw := aj.create_tween()
		if wait > 0.0:
			tw.tween_interval(wait)
		for i in n:
			tw.tween_callback(func() -> void:
				if chewing["on"]:
					_bite(hd, func() -> void:
						Kit.sfx(world, "apple_crunch", -7.0, randf_range(0.92, 1.08))
						aj.acting.say(0.6)))
			tw.tween_interval(gap)
	var y_pile := aj.rotation.y
	var to_gate := s.at(CARROT.x, CARROT.y) - aj.global_position
	var y_gate := y_pile + wrapf(atan2(-to_gate.x, -to_gate.z) - y_pile, -PI, PI)
	hd.set("pitch", 0.0)
	# Where her muzzle comes down when she eats off the ground: the last apple lies there.
	var was_at := aj.anim.current_animation_position
	aj.anim.play(&"graze", 0.0)
	aj.anim.seek(aj.anim.current_animation_length * 0.5, true)
	var sk := aj.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var low := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("DEF_Head")) * Vector3.ZERO
	low += s.side * 0.42
	low.y = s.pen.global_position.y + 0.07
	aj.anim.play(&"idle", 0.0)
	aj.anim.seek(was_at, true)
	var eat_face := aj.face_point()
	aj.rotation.y = y_gate
	var turned := aj.face_point()
	aj.rotation.y = y_pile
	# CARROT TOP, on her way past.
	var c_at := s.at(CARROT.x, CARROT.y)
	var c_from := s.floor_at(6.2, 1.3)
	var ct := StageActor.spawn(world, &"carrottop", c_at)
	fx.append(ct)
	ct.face(aj.global_position)
	var ct_face := ct.face_point()
	ct.global_position = c_from
	ct.face(c_at)
	ct.visible = false
	s.pen.gate_hold = 1

	# 1. From where you were looking, in over the gate: the pile, and her head going into it.
	var arrive := s.glide_in(s.at(2.5, 2.4, 1.8), s.at(-0.95, -0.45, 0.8), 3.2, 44.0)
	# 2. Close: crunch. Crunch.
	var eat := {"from": eat_face + s.out * 2.2 + s.side * 0.35 + Vector3(0, -0.05, 0), "ease": "hold",
		"look": eat_face + s.side * 0.25 + Vector3(0, -0.15, 0), "time": 2.8, "fov": 38.0, "dof": "look"}
	# 3. Carrot Top puts her head in at the gate.
	var what := {"from": ct_face - s.out * 2.75 + s.side * 0.65 + Vector3(0, -0.05, 0),
		"to": ct_face - s.out * 2.6 + s.side * 0.6 + Vector3(0, -0.05, 0), "ease": "linear",
		"look": ct_face + Vector3(0, -0.02, 0), "time": 4.6, "fov": 38.0, "dof": "look"}
	# 4. She stops. Looks round. The line.
	var line := {"from": turned + (ct_face - turned).normalized() * 2.35 + s.side * 0.5 + Vector3(0, -0.05, 0),
		"to": turned + (ct_face - turned).normalized() * 1.95 + s.side * 0.4 + Vector3(0, -0.05, 0), "ease": "linear",
		"look": turned + Vector3(0, -0.02, 0), "time": 4.4, "fov": 36.0, "dof": "look"}
	# 5. Carrot Top has nothing to say to that.
	var oh := {"from": ct_face - s.out * 2.4 + s.side * 0.5, "ease": "hold",
		"look": ct_face, "time": 1.6, "fov": 34.0, "dof": "look"}
	# 6. Locked off, speeded up: all of them.
	var all := {"from": s.at(-3.3, 2.7, 1.9), "ease": "hold", "look": s.at(-0.35, -0.35, 0.72), "time": 5.6, "fov": 50.0}
	# 7. One left. She looks at it.
	var last := {"from": s.at(1.9, 0.35, 1.0), "ease": "hold", "look": s.at(-0.95, -0.55, 0.78), "time": 4.0, "fov": 48.0}
	# 8. From the gate again: her, her pen, not one apple.
	var end := {"from": s.at(2.5, 1.7, 1.7), "to": s.at(3.0, 1.9, 1.85), "look": s.at(-0.9, -0.7, 0.8), "time": 2.6, "fov": 44.0}
	var shots := [arrive, eat, what, line, oh, all, last, end]
	var after := func(secs: float, f: Callable) -> void:
		var tw := aj.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)

	munch.call(2, 1.5, 0.3)
	eat["call"] = func() -> void:
		munch.call(2, 1.3, 0.1)
	what["call"] = func() -> void:
		ct.visible = true
		ct.express(&"neutral", 0.0)
		ct.clip(&"walk", 0.0)
		var tw := ct.glide([c_at], 1.3)
		tw.tween_callback(func() -> void:
			ct.clip(&"idle", 0.25)
			ct.acting.set_weights({&"FrownBrows": 0.6, &"SurpriseBrows": 0.3}, 0.2)
			var d := aj.global_position - ct.global_position
			var y0 := ct.rotation.y
			ct.create_tween().tween_property(ct, "rotation:y", y0 + wrapf(atan2(-d.x, -d.z) - y0, -PI, PI), 0.3))
		after.call(1.25, func() -> void:
			Kit.say(ct, "carrottop/applemov_cant", "Applejack, what are you doing? You can't eat all those fucking apples!", s.cin))
		munch.call(2, 1.4, 0.2)
	line["call"] = func() -> void:
		ct.stop()
		ct.global_position = c_at
		ct.face(aj.global_position)
		ct.clip(&"idle", 0.0)
		chewing["on"] = false
		hd.create_tween().tween_property(hd, "pitch", 0.0, 0.3)
		# Still a moment. Then round, slowly.
		var tw := aj.create_tween()
		tw.tween_interval(0.5)
		tw.tween_property(aj, "rotation:y", y_gate, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			hd.call("move", "pitch", 0.14, 0.15)
			Kit.say(aj, "applejack/applemov", "Fuck you, I can eat all these apples.", s.cin))
	oh["call"] = func() -> void:
		ct.express(&"deadpan", 0.0)
		after.call(0.8, ct.acting.blink)
	all["call"] = func() -> void:
		aj.rotation.y = y_pile
		chewing["on"] = true
		var tw := aj.create_tween()
		for i in 15:
			tw.tween_callback(func() -> void:
				_bite(hd, func() -> void:
					Kit.sfx(world, "apple_crunch", -5.0, randf_range(1.1, 1.5)), 3.0))
			tw.tween_interval(0.33)
		var down := aj.create_tween()
		down.tween_interval(0.35)
		down.tween_method(func(k: float) -> void: _left(s, k), 1.0, 0.0, 4.3)
		# Carrot Top stands it for a while, then goes: speeded up, as everything is.
		var ctw := ct.create_tween()
		ctw.tween_interval(1.9)
		ctw.tween_property(ct, "rotation:y", ct.rotation.y + PI, 0.15)
		ctw.tween_callback(func() -> void:
			ct.clip(&"walk", 0.0)
			ct.anim.speed_scale = 3.0
			ct.glide([s.floor_at(9.5, 2.6)], 1.3).tween_callback(ct.hide))
	last["call"] = func() -> void:
		_left(s, 0.0)
		ct.hide()
		aj.rotation.y = y_pile
		var one := s.prop(&"heap_apple", 0.0, 0.0)
		one.global_position = low
		fx.append(one)
		hd.set("pitch", 0.0)
		hd.call("move", "pitch", 0.45, 0.5, 0.6)
		after.call(1.7, func() -> void:
			hd.call("move", "pitch", 0.0, 0.4)
			aj.clip(&"graze", 0.4))
		after.call(2.35, func() -> void:
			one.hide()
			Kit.sfx(world, "apple_crunch", 0.0, 0.9))
		after.call(2.6, func() -> void:
			aj.clip(&"idle", 0.45)
			aj.acting.say(1.0))
	end["call"] = func() -> void:
		hd.set("pitch", 0.0)
		aj.clip(&"idle", 0.0)
		aj.express(&"smug", 0.3)
		var tw := aj.create_tween()
		tw.tween_interval(0.4)
		tw.tween_property(aj, "rotation:y", y_gate, 0.6).set_trans(Tween.TRANS_SINE)
		hd.call("move", "pitch", -0.12, 0.3, 1.1)
	await s.play(shots, player, [ct])
	s.pen.gate_hold = 0
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()
