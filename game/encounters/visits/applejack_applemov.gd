extends RefCounted
## APPLE.MOV (later visit; take-8 note T8A1; reworked 2026-12-22 on the owner's notes: it starts
## in her pen, for a reason you can see, and ends there).
##
## A day after she moves in there is a pile of apples taller than she is IN HER PEN, and she is
## working through it: you can see and hear that from the yard. Come up to look and so does Carrot
## Top: "Applejack, what are you doing? You can't eat all those fucking apples!" She stops. Looks
## round. "Fuck you, I can eat all these apples." (Both lines are the original clip's own sound.)
## Then, in one locked-off speeded-up shot, she does. One left. She looks at it. Crunch.

const GaitScript := preload("res://systems/gait.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Kit := preload("res://encounters/visits/visit_kit.gd")
const PILE := Vector2(-0.95, 0.15)
const HER := Vector2(-0.95, -1.12)
const CARROT := Vector2(3.35, 0.55)
const R_APPLE := 0.085
const BITE := 0.95
## Lying down, how far in front of her middle her lips come to the ground (measured on her rig),
## and how far her head tips to get there.
const REACH := 0.64
const DOWN := 1.0


## The pile: a cone of apples, solid, drawn as one batch in the order they go, last to go first:
## so fewer of them is a pile eaten down from the top, a little sooner on her side. The bottom
## layer thins out here and there, and the very last one is the one that lies under her nose.
static func _pile(s: VisitSet, radius: float, h: float) -> void:
	var one := GameProps.make(&"heap_apple")
	var src := one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := src.mesh.duplicate() as Mesh
	mesh.surface_set_material(0, src.get_active_material(0))
	one.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var size := (s.pony.get(&"visuals") as Node3D).global_basis.get_scale().x
	var last := s.at(HER.x, HER.y + REACH * size) - s.at(PILE.x, PILE.y) + Vector3(0, R_APPLE, 0)
	var spots := [[-20.0, Transform3D(Basis.from_euler(Vector3(0.1, 0.8, 0.0)), last)]]
	var layers := int(h / (R_APPLE * 1.55))
	var bottom := 1
	for L in layers:
		var y := R_APPLE + L * R_APPLE * 1.55
		var rr := radius * (1.0 - float(L) / float(layers))
		var rings := int(rr / (R_APPLE * 1.85))
		for q in rings + 1:
			var r := rr - q * R_APPLE * 1.85
			var n := maxi(1, int(TAU * r / (R_APPLE * 2.05)))
			for i in n:
				var a := TAU * float(i) / n + L * 0.37 + q * 0.5
				var p := Vector3(cos(a) * r, y, sin(a) * r)
				if p.distance_to(last) < R_APPLE * 1.7:
					continue
				var turn := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
				var key := y - p.dot(s.side) * 0.12 + rng.randf_range(0.0, 0.08)
				if L == 0:
					key = -10.0 + rng.randf()
					bottom += 1
				spots.append([key, Transform3D(turn, p)])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ApplePile"
	mmi.multimesh = mm
	s.add_child(mmi)
	mmi.global_position = s.at(PILE.x, PILE.y)
	s.things["pile"] = mm
	s.things["bottom"] = bottom
	s.things["body"] = s.block(PILE.x, PILE.y, radius, h)


## The pile at `t` of the way through her eating it (0 all of it, 1 the last one). Its height
## goes evenly down to the bottom layer; then that thins out.
static func _eaten(s: VisitSet, t: float) -> void:
	var mm: MultiMesh = s.things["pile"]
	var low: int = s.things["bottom"]
	if t < 0.7:
		mm.visible_instance_count = low + int((mm.instance_count - low) * pow(1.0 - t / 0.7, 2.5))
	else:
		mm.visible_instance_count = 1 + int((low - 1) * (1.0 - (t - 0.7) / 0.3))


static func asks(world: Node) -> StringName:
	if world.has_method("_owned_named_ids") and &"twilight" in (world.call("_owned_named_ids") as Array):
		return &"twilight"
	# (Nopony who was sent puts her head in at a gate again: Carrot Top did.)
	for id: StringName in [&"carrottop", &"lyra", &"bonbon", &"cheerilee", &"berrypunch", &"minuette", &"redheart", &"caramel"]:
		if not StageActor.is_gone(world, id):
			return id
	return &"twilight"


## Whose bodies run() stands up, and which: put together before it may begin (visit_scenes.gd).
static func cast(world: Node) -> Array:
	return [[&"applejack", ""], [asks(world), ""]]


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
	(s.things["pile"] as MultiMesh).visible_instance_count = 0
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
	# At the pile, whichever way she had been turned.
	var to_pile := s.at(PILE.x, PILE.y) - s.at(HER.x, HER.y)
	var y_was := aj.rotation.y
	var y_pile := y_was + wrapf(atan2(-to_pile.x, -to_pile.z) - y_was, -PI, PI)
	aj.rotation.y = y_pile
	var to_gate := s.at(CARROT.x, CARROT.y) - aj.global_position
	var y_gate := y_pile + wrapf(atan2(-to_gate.x, -to_gate.z) - y_pile, -PI, PI)
	hd.set("pitch", 0.0)
	var eat_face := aj.face_point()
	aj.rotation.y = y_gate
	var turned := aj.face_point()
	aj.rotation.y = y_pile
	# TWILIGHT, if she lives here (it is her voice, and owner 2026-12-24: "twilight wasn't the one to talk to
	# her even though we had her"); if not, Carrot Top on her way past.
	var c_at := s.at(CARROT.x, CARROT.y)
	var c_from := s.floor_at(6.2, 1.3)
	var ct := StageActor.spawn(world, asks(world), c_at)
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
		"look": ct_face + Vector3(0, -0.02, 0), "time": 4.6, "fov": 38.0}
	# 4. She stops. Looks round. The line.
	var line := {"from": turned + (ct_face - turned).normalized() * 2.35 + s.side * 0.5 + Vector3(0, -0.05, 0),
		"to": turned + (ct_face - turned).normalized() * 1.95 + s.side * 0.4 + Vector3(0, -0.05, 0), "ease": "linear",
		"look": turned + Vector3(0, -0.02, 0), "time": 4.4, "fov": 36.0, "dof": "look"}
	# 5. Carrot Top has nothing to say to that.
	var oh := {"from": ct_face - s.out * 2.4 + s.side * 0.5, "ease": "hold",
		"look": ct_face, "time": 2.5, "fov": 34.0, "dof": "look"}
	# 6. Locked off, speeded up: all of them.
	var all := {"from": s.at(-3.3, 2.7, 1.9), "ease": "hold", "look": s.at(-0.35, -0.35, 0.72), "time": 5.6, "fov": 50.0}
	# 7. One left. She looks at it.
	var last := {"from": s.at(1.45, 0.3, 0.8), "ease": "hold", "look": s.at(-0.95, -0.8, 0.45), "time": 4.2, "fov": 42.0}
	# 8. From the gate again: her, her pen, not one apple.
	var end := {"from": s.at(2.5, 1.7, 1.7), "to": s.at(3.0, 1.9, 1.85), "look": s.at(-0.9, -0.7, 0.8), "time": 2.6, "fov": 44.0}
	var shots := [arrive, eat, what, line, oh, all, last, end]
	var after := func(secs: float, f: Callable) -> void:
		var tw := aj.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)

	if absf(y_pile - y_was) > 0.02:
		aj.rotation.y = y_was
		aj.create_tween().tween_property(aj, "rotation:y", y_pile, 0.35)
	munch.call(2, 1.5, 0.3)
	eat["call"] = func() -> void:
		aj.rotation.y = y_pile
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
		for i in 13:
			tw.tween_callback(func() -> void:
				_bite(hd, func() -> void:
					Kit.sfx(world, "apple_crunch", -5.0, randf_range(1.1, 1.5)), 3.0))
			tw.tween_interval(0.33)
		var down := aj.create_tween()
		down.tween_interval(0.35)
		down.tween_method(func(k: float) -> void: _eaten(s, k), 0.0, 1.0, 4.2)
		# Down with it: head lower, then flat on her belly for the last of them.
		after.call(1.7, func() -> void: aj.clip(&"graze", 0.25))
		after.call(3.0, func() -> void: aj.clip(&"lie", 0.3))
		# Carrot Top stands it for a while, then goes: speeded up, as everything is.
		var ctw := ct.create_tween()
		ctw.tween_interval(1.9)
		ctw.tween_property(ct, "rotation:y", ct.rotation.y + PI, 0.15)
		ctw.tween_callback(func() -> void:
			var off := s.floor_at(9.5, 2.6)
			var pace := ct.global_position.distance_to(off) / 1.3
			var clip := GaitScript.clip_for_speed(pace)
			ct.clip(clip, 0.0)
			ct.anim.speed_scale = GaitScript.playback_scale_for_clip(clip, pace)
			ct.glide([off], 1.3).tween_callback(ct.hide))
	last["call"] = func() -> void:
		_eaten(s, 1.0)
		ct.hide()
		aj.rotation.y = y_pile
		aj.clip(&"lie", 0.0)
		hd.set("pitch", 0.0)
		# She looks at it. It looks at her.
		hd.call("move", "pitch", 0.4, 0.5, 0.5)
		hd.call("move", "pitch", DOWN, 0.4, 1.7)
		after.call(2.08, func() -> void:
			(s.things["pile"] as MultiMesh).visible_instance_count = 0
			Kit.sfx(world, "apple_crunch", 0.0, 0.9))
		hd.call("move", "pitch", 0.0, 0.5, 2.4)
		after.call(2.5, func() -> void: aj.acting.say(1.2))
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
