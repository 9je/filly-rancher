extends RefCounted
## FLUTTERSHY'S BUNNY PYRAMID (later visit; owner 2026-12-20: "she's my favorite I want it to
## be especially special and funny"). Her first meeting ends on "Would you like to meet my
## bunnies?"; a day after she moves in, she brings them. The beat sheet agreed with the owner:
##   1. Shy and proud, half behind her mane: "My bunnies really wanted to meet you."
##      "They've been practicing."
##   2. A music-box waltz; five bunnies hop in, one note each, and build a pyramid: three, two,
##      and an EMPTY top spot. Every head turns up to the gap, all together.
##   3. Angel Bunny (show: her grumpy white bunny; bigger, a tuft, grumpy brows) sits apart,
##      his back to all of it. "Angel... please?" A tail flick; he turns further away.
##   4. THE STARE (show: "Stare Master", S1E17). The waltz stops dead. Silence, then a low drone.
##      The camera pushes in on her face: eyes wide, pupils pinpricks, brows down, no blinking.
##      Angel trembles. Quiet and level: "You. Will. Do. The. Pyramid."
##   5. Angel scrambles up and strikes a tiny pose on top. Ta-da.
##   6. Her face snaps back to sweet. The tiniest whisper, a tiny caption: "yay."
##   7. A beat of pride; the pyramid wobbles, and they jump for it, one at a time, onto YOU: two on
##      your back, one on top of those two, two at your hooves. Angel hops down, taps his foot,
##      looks you over, and takes your head, last and on purpose. "Oh! Oh my, I'm so sorry!"
## The joke is the contrast (sweet, terrifying, sweet), carried by cuts, sound and her face.

const Kit := preload("res://encounters/visits/visit_kit.gd")
const Critters := preload("res://encounters/critters.gd")
const FD := preload("res://encounters/visits/face_dials.gd")

## The five pyramid bunnies, in order of arrival: bottom row far, middle, near; then the
## middle row far, near. Slots in the pyramid's own frame: [along the line, toward the
## camera, up]; sizes.
const SLOTS := [Vector3(0.34, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), Vector3(-0.34, 0.0, 0.0),
	Vector3(0.17, 0.07, 0.43), Vector3(-0.17, 0.07, 0.43)]
const SIZES := [1.15, 1.2, 1.15, 1.08, 1.08]
## Angel's spot on top, and his size (bigger than the rest: he is Angel).
const TOP := Vector3(0.0, 0.13, 0.84)
const ANGEL_SIZE := 1.3
## One note of the waltz's scale per bunny as it lands (do re mi fa sol), on the hop boop.
## Their coats, so five bunnies are five bunnies.
const FURS := [Color(0.93, 0.87, 0.76), Color(0.72, 0.56, 0.43), Color(0.95, 0.94, 0.95), Color(0.66, 0.66, 0.72),
	Color(0.87, 0.72, 0.52)]
const NOTES := [1.0, 1.122, 1.26, 1.335, 1.498]
## HER FACE. Her rig's face mesh is weighted to the head alone (no flexes, no lid or brow
## bones that move anything: PonyActing.express() does nothing on her), so she acts with her
## head and neck (FaceDials, Euler degrees in the bone's frame: x nods down, z tilts) and, for
## THE STARE, her irises shrunk to pinpricks, her eye shine gone and two drawn brows.
const Z := Vector3.ZERO
const SHY := {"DEF_Head": [Vector3(12, -10, 9), Z], "DEF_Neck2": [Vector3(6, 0, 0), Z]}
const PROUD := {"DEF_Head": [Vector3(-9, 0, -7), Z]}
const PLEASE := {"DEF_Head": [Vector3(5, 0, 13), Z]}
const DROP := {"DEF_Head": [Vector3(7, 0, 0), Z]}
const STARE := {"DEF_Head": [Vector3(11, 0, 0), Z]}
const SWEET := {"DEF_Head": [Vector3(-4, 0, 15), Z]}
const SORRY := {"DEF_Head": [Vector3(9, 0, -11), Z]}
const STARE_PUPILS := 0.42
const BROW_COLOR := Color(0.22, 0.13, 0.1)


## She is in the far half of her pen, facing the gate, with room between for a pyramid and you.
const HER := Vector2(-2.4, -0.6)


static func dress(s: VisitSet) -> void:
	# Off to the far side from her scene's cameras, which need the room.
	var c := Vector3(s.out.z, 0, -s.out.x)
	var b := HER.y * signf(s.side.dot(c))
	s.hold(HER.x, b, s.out)
	# Angel is there already, apart, his back to her.
	var angel := _angel()
	s.add_child(angel)
	_sit_apart(angel, s.at(HER.x, b), s.out, c)
	s.things["angel"] = angel


static func finish(_s: VisitSet) -> void:
	pass


## In her pen (visit_set.gd). You come in and stand with her for this one.
static func run(s: VisitSet, player: Node3D) -> void:
	await stage(s.ranch, player, s.pony.global_position, s.out, s)
	s.pen.gate_hold = 0


## Apart, on the camera side; his back to her and to where the pyramid goes, half turned so his
## grumpy profile shows; he turns fully away when asked.
static func _sit_apart(angel: Node3D, her: Vector3, u: Vector3, c: Vector3) -> void:
	angel.set_meta(&"size", ANGEL_SIZE)
	angel.scale = Vector3.ONE * ANGEL_SIZE
	angel.global_position = her + u * 1.25 + c * 1.25
	_face(angel, (u + c).normalized() + u * 0.6)
	_ears(angel, 55.0, 0.0)
	(angel.get_node(^"Head") as Node3D).rotation = Vector3(deg_to_rad(-12.0), 0, 0)
	Kit.brighten(angel)


static func stage(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3,
		s: VisitSet = null) -> void:
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	# Her open side (her mane falls over the other): the side her first meeting's cameras keep.
	var you_were := player.global_transform
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var vis_was := vis.rotation if vis != null else Vector3.ZERO
	var st := Staging.make(ranch, player, &"fluttershy", spot, you_dir, 4.4, Vector3(yd.z, 0, -yd.x))
	var fl := st.actor
	if s != null:
		s.take_over(fl)
	var world := st.world
	var u := st.to_you
	var c := st.cam_side
	FluttershyHi._trim_lashes(fl)
	var fd: Node = FD.attach(fl.body)
	var brows: Node3D = FD.brows(fl.body, BROW_COLOR)
	fd.call("pose", SHY, 0.0 if s == null else 1.2)
	var fx: Array = []
	fx.append(Kit.hush(world))
	var base_yaw := fl.rotation.y

	# THE SET. The pyramid stands on the line, nearer you than her, so it can fall on you.
	# A little toward the cameras, so from the side it stands clear of your face.
	var pb := st.floor_at(st.at + u * 2.75 + c * 0.6)
	var slot := func(v: Vector3) -> Vector3:
		return pb + u * v.x + c * v.y + Vector3(0, v.z, 0)
	# Angel's spot (_sit_apart).
	var a_at := st.floor_at(st.at + u * 1.25 + c * 1.25)
	var a_dir := a_at - st.at
	a_dir.y = 0.0
	a_dir = a_dir.normalized()
	var pivot := Node3D.new()
	pivot.name = "BunnyPyramid"
	world.add_child(pivot)
	pivot.global_position = pb
	fx.append(pivot)
	# Which way a turn of the pivot about the camera axis leans the stack (toward you is +).
	var lean_sign := 1.0 if (Basis(c, 0.1) * Vector3.UP).dot(u) > 0.0 else -1.0

	var bunnies: Array[Node3D] = []
	var behind := st.floor_at(st.at - u * 0.8 + c * 0.2)
	for i in SLOTS.size():
		var b := Critters._model(Critters.BUNNY, "Bunny", &"bunny", {"fur": FURS[i]})
		world.add_child(b)
		fx.append(b)
		b.set_meta(&"size", float(SIZES[i]))
		b.scale = Vector3.ONE * 0.001
		b.global_position = behind
		b.visible = false
		Kit.brighten(b)
		bunnies.append(b)
	var angel: Node3D
	if s != null:
		angel = s.things["angel"]
	else:
		angel = _angel()
		world.add_child(angel)
		_sit_apart(angel, st.at, u, c)
	fx.append(angel)
	angel.global_position.y = a_at.y

	# Sounds: the waltz under the sweet part; THE STARE's drone; the ambience bus ridden down.
	var tune: Array = [null]
	var drone: Array = [null]
	var amb_bus := AudioServer.get_bus_index(&"Ambient")
	var amb_db := AudioServer.get_bus_volume_db(amb_bus) if amb_bus >= 0 else 0.0
	var ride_amb := func(to_db: float, secs: float) -> void:
		if amb_bus < 0:
			return
		var from := AudioServer.get_bus_volume_db(amb_bus)
		world.create_tween().tween_method(func(v: float) -> void:
			AudioServer.set_bus_volume_db(amb_bus, v), from, to_db, secs)
	var play_tune := func(db: float) -> void:
		tune[0] = Kit.sfx(world, "shy_tune", db)
		if tune[0] != null:
			fx.append(tune[0])

	# THE STARE's frame: the edges of the picture go dark (the dread grade's vignette, under
	# the letterbox bars).
	var vig_layer := CanvasLayer.new()
	vig_layer.name = "StareVignette"
	vig_layer.layer = 89
	world.add_child(vig_layer)
	fx.append(vig_layer)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.size = world.get_viewport().get_visible_rect().size
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://shaders/vignette.gdshader")
	vm.set_shader_parameter(&"tint", Color(0.09, 0.03, 0.08))
	vm.set_shader_parameter(&"strength", 0.0)
	vig.material = vm
	vig_layer.add_child(vig)
	var vignette := func(to: float, secs: float) -> void:
		# The Cinematic hides the game's screen layers as it starts: this one is the scene's.
		vig_layer.visible = true
		vig.size = world.get_viewport().get_visible_rect().size
		if secs <= 0.0:
			vm.set_shader_parameter(&"strength", to)
			return
		var from := float(vm.get_shader_parameter(&"strength"))
		vig.create_tween().tween_method(func(v: float) -> void:
			vm.set_shader_parameter(&"strength", v), from, to, secs)

	# THE BUILD: hop in one by one from behind her, past her camera-side flank, along the front
	# of the row, and up into place; a note of the scale on each landing.
	var flank := st.floor_at(st.at + c * 0.8)
	var front := st.floor_at(st.at + u * 1.0 + c * 0.55)
	var build := func() -> void:
		for i in bunnies.size():
			var b := bunnies[i]
			var to: Vector3 = slot.call(SLOTS[i])
			var tw := b.create_tween()
			tw.tween_interval(0.36 * i)
			tw.tween_callback(func() -> void:
				b.visible = true
				b.global_position = behind
				_face(b, flank - behind))
			tw.tween_property(b, "scale", Vector3.ONE * float(SIZES[i]), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var ground_in := st.floor_at(to + c * 0.42)
			Kit.hop_path(tw, b, [flank, front, ground_in], 0.55, 0.26, 0.22, world, 3, 1.0 + 0.05 * i)
			# The last hop: into the slot (up onto the row below for the middle row).
			Kit.hop(tw, b, ground_in, to, 0.34 if i >= 3 else 0.26, 0.55 if i >= 3 else 0.2)
			tw.tween_callback(func() -> void:
				Kit.sfx(world, "bunny_hop", -3.0, float(NOTES[i]))
				_face(b, c)
				b.reparent(pivot, true)
				# Under a load, ears go back (and stay back).
				_ears(b, 70.0 if i < 3 else 62.0, 0.15))
			# A wobble of pride as each one lands.
			tw.tween_property(b, "rotation:z", 0.12, 0.08)
			tw.tween_property(b, "rotation:z", 0.0, 0.14)
	# Practiced: every bunny looks up at the gap, all together.
	var look_up := func() -> void:
		for b: Node3D in bunnies:
			var h := b.get_node_or_null(^"Head") as Node3D
			var life := b.get_node_or_null(^"Life")
			if life != null:
				life.process_mode = Node.PROCESS_MODE_DISABLED
			if h != null:
				h.create_tween().tween_property(h, "rotation", Vector3(deg_to_rad(-25.0), 0.0, 0.0), 0.18) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Kit.cue(world, &"okay_sparkle", -8.0, 1.2)

	# THE SHOTS.
	# 1. Shy, half behind her mane: turned a little away, peeking back at you.
	var meet := st.close(3.8, "", "", 0.5, 24.0, 2.3, 30.0)
	meet["call"] = func() -> void:
		play_tune.call(-9.0)
		var tw := fl.create_tween()
		tw.tween_property(fl, "rotation:y", base_yaw - 0.18, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.1)
		tw.tween_callback(func() -> void:
			Kit.say(fl, "fluttershy/bunny_meet", "My bunnies really wanted to meet you.", st.cin))
	# HIM, CLOSE (owner 2026-12-24: "closer"): she says they wanted to meet you; cut to a face that did
	# not. A flat stare down the lens, one slow blink, a tiny shake of the head, and the foot going.
	var a_front := (u * 1.6 + c).normalized()
	var face_at := a_at + Vector3(0, 0.345 * ANGEL_SIZE, 0)
	var not_me := {"from": face_at + a_front * 1.3 + Vector3(0, 0.03, 0), "to": face_at + a_front * 1.12 + Vector3(0, 0.02, 0),
		"look": face_at + Vector3(0, 0.03, 0), "time": 3.0, "fov": 28.0, "ease": "linear", "dof": "look"}
	not_me["call"] = func() -> void:
		_face(angel, a_front)
		_ears(angel, 12.0, 0.0)
		_stare_and_shake(angel, world)
	# Proud: she turns back to you, the smallest grin.
	var proud := st.close(2.5, "", "", 0.3, 34.0, 2.1, 28.0)
	proud["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_property(fl, "rotation:y", base_yaw, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		fd.call("pose", PROUD, 0.3)
		fl.squash(Vector3(0, 1, 0), 0.05, 0.5)
		tw.tween_callback(func() -> void:
			Kit.say(fl, "fluttershy/bunny_practice", "They've been practicing.", st.cin))
		# They start on their way as she says it.
		tw.tween_interval(1.3)
		tw.tween_callback(build)
	# 2. The build: low and wide, side-on, her at one end, the pyramid rising.
	# (All of you and all of her in it.)
	var build_shot := {"from": st.on_ground(st.at + u * 2.2 + c * 4.3) + Vector3(0, 0.9, 0),
		"to": st.on_ground(st.at + u * 2.05 + c * 4.15) + Vector3(0, 0.85, 0),
		"look": st.on_ground(st.at + u * 2.3) + Vector3(0, 0.78, 0), "time": 5.0, "fov": 54.0, "ease": "linear"}
	build_shot["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_interval(4.0)
		tw.tween_callback(look_up)
	# The gap, close: two rows of bunnies looking up at an empty spot.
	var gap := {"from": slot.call(TOP) + c * 1.55 - u * 0.25 + Vector3(0, -0.35, 0),
		"to": slot.call(TOP) + c * 1.4 - u * 0.25 + Vector3(0, -0.3, 0),
		"look": slot.call(TOP) + Vector3(0, -0.15, 0), "time": 1.3, "fov": 36.0, "ease": "linear", "dof": "look"}
	# 3. ANGEL, apart: his back to all of it, ears flat, nose in the air.
	var a_look := a_at + Vector3(0, 0.42, 0)
	var a_side := (a_dir * -0.3 + c * 0.95).normalized()
	var angel_back := {"from": a_at + a_side * 1.5 + Vector3(0, 0.55, 0), "to": a_at + a_side * 1.35 + Vector3(0, 0.52, 0),
		"look": a_look, "time": 2.0, "fov": 34.0, "ease": "linear", "dof": "look"}
	angel_back["call"] = func() -> void:
		_face(angel, (u + c).normalized() + u * 0.6)
		_ears(angel, 55.0, 0.0)
		_tap(angel, 3)
		(angel.get_node(^"Head") as Node3D).rotation = Vector3(deg_to_rad(-12.0), 0, 0)
		var h := angel.get_node(^"Head") as Node3D
		var tw := h.create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void: Kit.sfx(world, "hmph", -4.0, 1.15))
		tw.tween_property(h, "rotation", Vector3(deg_to_rad(-22.0), deg_to_rad(10.0), 0.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var please := st.close(2.6, "", "", 0.3, 40.0, 2.1, 30.0)
	please["call"] = func() -> void:
		fd.call("pose", PLEASE, 0.4)
		var tw := fl.create_tween()
		tw.tween_property(fl, "rotation:y", base_yaw + _yaw_toward(fl, a_at, 0.45), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void:
			Kit.say(fl, "fluttershy/bunny_please", "Angel... please?", st.cin))
	# He flicks his tail and turns further away: his back square to her.
	var snub := {"from": a_at + a_side * 1.3 + Vector3(0, 0.5, 0), "to": a_at + a_side * 1.25 + Vector3(0, 0.5, 0),
		"look": a_look, "time": 2.0, "fov": 34.0, "ease": "linear", "dof": "look"}
	snub["call"] = func() -> void:
		var body := angel.get_node(^"Body") as Node3D
		var tw := angel.create_tween()
		tw.tween_interval(0.35)
		for k in 2:
			tw.tween_property(body, "rotation:z", 0.22, 0.07)
			tw.tween_property(body, "rotation:z", -0.22, 0.09)
		tw.tween_property(body, "rotation:z", 0.0, 0.07)
		tw.tween_interval(0.2)
		tw.tween_callback(func() -> void: Kit.sfx(world, "hmph", -2.0, 0.95))
		var away := u * 0.6 - c * 0.8
		tw.tween_property(angel, "rotation:y", atan2(-away.x, -away.z), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Her smile goes. A beat of nothing.
	var drop := st.close(1.3, "", "", 0.3, 34.0, 1.9, 30.0)
	drop["call"] = func() -> void:
		# The smile is still there. The head goes down, slowly; the shine goes out of her eyes.
		fd.call("pose", DROP, 1.2)
		fl.acting.blinks = false
		var tw := fl.create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: FD.iris(fl.body, 1.0, false))
	# 4. THE STARE. The waltz stops dead on the cut; silence; the drone creeps in. Her face
	# toward Angel, pushed in on slowly along her eye line.
	var to_a := a_at + Vector3(0, 0.3, 0)
	var stare_setup := func(d0: float, d1: float) -> Dictionary:
		var f := fl.face_point()
		var e := to_a - f
		e.y = 0.0
		e = e.normalized()
		return {"from": f + e * d0 + Vector3(0, -0.04, 0), "to": f + e * d1 + Vector3(0, -0.02, 0),
			"look": f + Vector3(0, -0.03, 0)}
	var stare_a := {"setup": func() -> Dictionary: return stare_setup.call(2.3, 1.75),
		"time": 3.0, "fov": 30.0, "ease": "linear", "dof": "look"}
	stare_a["call"] = func() -> void:
		if tune[0] != null and is_instance_valid(tune[0]):
			(tune[0] as AudioStreamPlayer).stop()
		ride_amb.call(-60.0, 0.15)
		var d := a_at - fl.global_position
		fl.rotation.y = lerp_angle(base_yaw, atan2(-d.x, -d.z), 0.8)
		fd.call("pose", STARE, 0.6)
		if brows != null:
			brows.visible = true
		vignette.call(0.75, 2.5)
		var tw := fl.create_tween()
		tw.tween_method(func(k: float) -> void: FD.iris(fl.body, lerpf(1.0, STARE_PUPILS, k), false), 0.0, 1.0, 0.9) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			drone[0] = Kit.sfx(world, "stare_drone", -6.0)
			if drone[0] != null:
				fx.append(drone[0]))
	# Angel, turned round now, trembling.
	var tremble := {"setup": func() -> Dictionary:
			var f := fl.face_point()
			var e := a_at - Vector3(f.x, a_at.y, f.z)
			e = e.normalized()
			return {"from": a_at - e * 1.05 + Vector3(0, 0.62, 0), "look": angel.global_position + Vector3(0, 0.45, 0)},
		"time": 1.4, "fov": 34.0, "ease": "hold", "dof": "look"}
	tremble["call"] = func() -> void:
		_face(angel, st.at - a_at)
		_ears(angel, 30.0, 0.0)
		_lids(angel, &"")
		# His brows flip: grumpy to worried.
		for bn: String in ["Head/BrowL", "Head/BrowR"]:
			var br := angel.get_node_or_null(bn) as Node3D
			if br != null:
				br.rotation.z = -br.rotation.z
				br.position.y += 0.012
		(angel.get_node(^"Head") as Node3D).rotation = Vector3(deg_to_rad(8.0), 0, 0)
		var across := c.cross(Vector3.UP).normalized()
		# A shiver at about 7 Hz, well under the frame rate (a faster one aliases to a flicker).
		angel.create_tween().tween_method(func(k: float) -> void:
			angel.global_position = a_at + across * sin(k * TAU * 12.0) * 0.012, 0.0, 1.0, 1.4)
	var stare_b := {"setup": func() -> Dictionary: return stare_setup.call(1.6, 1.35),
		"time": 5.1, "fov": 26.0, "fov_to": 17.0, "ease": "linear", "dof": "look"}
	stare_b["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void:
			Kit.say(fl, "fluttershy/bunny_stare", "You. Will. Do. The. Pyramid.", st.cin))
	# 5. He goes: a scramble up the side and a pose on top. The drone stops dead on his first hop.
	var scram := {"from": st.on_ground(st.at + u * 1.95 + c * 4.2) + Vector3(0, 0.95, 0),
		"to": st.on_ground(st.at + u * 1.85 + c * 4.05) + Vector3(0, 0.95, 0),
		"look": st.on_ground(st.at + u * 2.4) + Vector3(0, 0.78, 0), "time": 2.1, "fov": 54.0, "ease": "linear"}
	scram["call"] = func() -> void:
		if drone[0] != null and is_instance_valid(drone[0]):
			(drone[0] as AudioStreamPlayer).stop()
		vignette.call(0.0, 0.0)
		for bn: String in ["Head/BrowL", "Head/BrowR"]:
			var br := angel.get_node_or_null(bn) as Node3D
			if br != null:
				br.rotation.z = -br.rotation.z
				br.position.y -= 0.012
		_lids(angel, &"LidsHalf")
		var tw := angel.create_tween()
		tw.tween_callback(func() -> void: Kit.sfx(world, "scramble", -3.0))
		_ears(angel, 0.0, 0.1)
		var side := st.floor_at(slot.call(Vector3(-0.62, 0.25, 0.0)))
		var up1: Vector3 = slot.call(Vector3(-0.3, 0.22, 0.47))
		var top: Vector3 = slot.call(TOP)
		Kit.hop_path(tw, angel, [side], 0.6, 0.13, 0.22)
		Kit.hop(tw, angel, side, up1, 0.18, 0.3)
		Kit.hop(tw, angel, up1, top, 0.18, 0.25)
		tw.tween_callback(func() -> void:
			angel.reparent(pivot, true)
			_face(angel, c))
	# THE POSE, close: a lean, one ear up and one bent, chin up. Ta-da.
	var pose_at: Vector3 = slot.call(TOP)
	# From her side, low: you are behind him, out of focus.
	var pose := {"from": pose_at + c * 0.75 - u * 1.25 + Vector3(0, 0.2, 0),
		"to": pose_at + c * 0.7 - u * 1.15 + Vector3(0, 0.22, 0),
		"look": pose_at + Vector3(0, 0.32, 0), "time": 1.3, "fov": 36.0, "ease": "linear", "dof": "look"}
	pose["call"] = func() -> void:
		var tw := angel.create_tween()
		tw.tween_interval(0.2)
		tw.tween_callback(func() -> void:
			Kit.sfx(world, "tada", -2.0)
			_pose(angel))
	# 6. Sweet again, at once. The tiniest "yay."
	var yay := st.close(2.4, "", "", 0.3, 40.0, 2.0, 30.0)
	yay["call"] = func() -> void:
		fd.call("pose", SWEET, 0.1)
		FD.iris(fl.body, 1.0, true)
		if brows != null:
			brows.visible = false
		fl.acting.blinks = true
		fl.acting.blink()
		ride_amb.call(amb_db, 1.5)
		var tw := fl.create_tween()
		tw.tween_interval(0.55)
		tw.tween_callback(func() -> void:
			Kit.say(fl, "fluttershy/bunny_yay", "yay.", st.cin)
			st.cin.line("yay.", &"fluttershy", 0.55))
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: play_tune.call(-14.0))
	# 7. Pride, then the wobble, then the fall: onto you.
	var two := pb.lerp(st.talk, 0.35)
	var pride := {"from": st.on_ground(two + c * 3.6 - u * 0.4) + Vector3(0, 0.95, 0),
		"to": st.on_ground(two + c * 3.4 - u * 0.35) + Vector3(0, 0.95, 0),
		"look": two + u * 0.2 + Vector3(0, 0.85, 0), "time": 2.4, "fov": 54.0, "ease": "linear"}
	pride["call"] = func() -> void:
		var tw := pivot.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void: Kit.sfx(world, "wobble", -4.0))
		tw.tween_method(func(k: float) -> void:
			pivot.global_basis = Basis(c, lean_sign * sin(k * TAU * 2.4) * 0.14 * k), 0.0, 1.0, 1.6)
	# THE LANDINGS (owner 2026-12-24, "bunnies falling on me looked bad": six at once, a flip each, and
	# they came to rest inside your back). The stack tips, and each jumps for it in turn: down on its
	# haunches, up in an arc, onto a spot measured on your own drawn body, one every 0.45 s so every
	# landing is seen. The spots are found under the shot before, where the work does not show.
	var seats: Array = []
	yay["call"] = Staging.both(yay["call"], func() -> void: seats.assign(_seats(player, u, c)))
	var you := {}
	var fall := {"from": st.on_ground(two + c * 3.8 - u * 0.35) + Vector3(0, 1.1, 0),
		"to": st.on_ground(two + c * 4.4 + u * 0.05) + Vector3(0, 1.35, 0),
		"look": two + u * 0.2 + Vector3(0, 1.05, 0), "look_to": two + u * 0.35 + Vector3(0, 1.32, 0),
		"time": 5.6, "fov": 54.0, "ease": "inout"}
	fall["call"] = func() -> void:
		fd.call("pose", PROUD, 0.1)
		if seats.is_empty():
			seats.assign(_seats(player, u, c))
		you.assign(_you(player, c))
		var g1 := st.floor_at(st.talk - u * 0.8 + c * 0.5)
		var g2 := st.floor_at(st.talk - u * 0.42 + c * 0.78)
		# He leaves first, straight down, and stands by while the rest make fools of themselves.
		var a_down := st.floor_at(st.talk - u * 1.35 + c * 0.75)
		var tw := pivot.create_tween()
		tw.tween_method(func(k: float) -> void:
			pivot.global_basis = Basis(c, lean_sign * k * k * 0.3), 0.0, 1.0, 0.32)
		tw.tween_callback(func() -> void:
			_leap(world, angel, func() -> Vector3: return a_down, 0.0, 0.4, 0.12, -u * 0.2 + c, st.cin, 0.8))
		tw.tween_interval(0.3)
		tw.tween_callback(func() -> void:
			_leap(world, bunnies[3], seats[0], 0.0, 0.44, 0.45, c - u * 0.25, st.cin, 1.0, you, 1.0, c * 0.45)
			_leap(world, bunnies[4], seats[1], 0.45, 0.48, 0.5, c + u * 0.2, st.cin, 1.08, you, 1.0, c * 0.5))
		# With the top two gone the bottom row rocks back level.
		tw.tween_interval(0.5)
		tw.tween_method(func(k: float) -> void:
			pivot.global_basis = Basis(c, lean_sign * 0.3 * (1.0 - k)), 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			# Up on the first two's heads, whatever those two do.
			var upstairs := func() -> Vector3:
				return (bunnies[3].global_position + bunnies[4].global_position) * 0.5 + Vector3(0, 0.425 * float(SIZES[3]), 0)
			for i in [3, 4]:
				_ears(bunnies[i], 72.0, 0.25)
			_leap(world, bunnies[2], upstairs, 0.25, 0.52, 0.25, c, st.cin, 1.17, you, 0.7, c * 0.5)
			_leap(world, bunnies[1], func() -> Vector3: return g2, 0.75, 0.36, 0.3, -u + c * 0.7, st.cin, 1.24)
			_leap(world, bunnies[0], func() -> Vector3: return g1, 1.05, 0.36, 0.3, u * 0.4 + c, st.cin, 1.3))
		# HIM, LAST: two taps, a look up at you, and one clean jump onto your head.
		var him := angel.create_tween()
		him.tween_interval(2.55)
		him.tween_callback(func() -> void:
			_lids(angel, &"LidsHalf")
			_ears(angel, 0.0, 0.15)
			_tap(angel, 3))
		him.tween_interval(0.75)
		him.tween_callback(func() -> void:
			_face(angel, u + c * 0.25)
			_head_to(angel, Vector3(deg_to_rad(18.0), 0, 0), 0.15))
		him.tween_interval(0.3)
		him.tween_callback(func() -> void:
			_look_up(you, 9.0, 0.2)
			_leap(world, angel, seats[2], 0.0, 0.52, 0.42, c - u * 0.35, st.cin, 0.7, you, 1.5, c * 0.12))
		him.tween_interval(0.95)
		him.tween_callback(func() -> void: _head_to(angel, Vector3(deg_to_rad(-6.0), 0, 0), 0.2))
	# The pile: you, close, him on your head as if he had paid for it, the rest along your back.
	var pile := {"from": st.talk + c * 3.3 - u * 0.5 + Vector3(0, 1.95, 0),
		"to": st.talk + c * 3.15 - u * 0.45 + Vector3(0, 1.92, 0),
		"look": st.talk - u * 0.15 + Vector3(0, 1.95, 0), "time": 2.2, "fov": 48.0, "ease": "linear", "dof": "look"}
	pile["call"] = func() -> void:
		var tw := angel.create_tween()
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void: _tap(angel, 3))
		var act := you.get("act") as PonyActing
		if act != null:
			act.blink()
	# Wide on the two of you: her, sorry; you, covered in bunnies.
	var two2 := st.talk - u * 1.7
	var sorry := {"from": st.on_ground(two2 + c * 4.8) + Vector3(0, 1.25, 0),
		"to": st.on_ground(two2 + c * 5.0) + Vector3(0, 1.3, 0),
		"look": two2 + Vector3(0, 1.2, 0), "time": 3.6, "fov": 52.0, "ease": "linear"}
	sorry["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(func() -> void:
			fd.call("pose", SORRY, 0.25)
			Kit.say(fl, "fluttershy/bunny_sorry", "Oh! Oh my, I'm so sorry!", st.cin))
	var shots := [meet, not_me, proud, build_shot, gap, angel_back, please, snub, drop, stare_a, tremble,
		stare_b, scram, pose, yay, pride, fall, pile, sorry]
	# Every sight line to the pyramid clear too (a signpost stood in the build shot).
	var cams: Array = []
	for sh: Dictionary in shots:
		for k: String in ["from", "to"]:
			if sh.get(k) is Vector3:
				cams.append(sh[k])
	var keep: Array = [fl, player]
	keep.append_array(fx)
	var pyr_hidden := []
	var signs: Array[Node3D] = []
	var clear := func() -> void:
		pyr_hidden.append_array(StageActor.clear_view(world, cams, pb + Vector3(0, 0.45, 0), keep))
		pyr_hidden.append_array(StageActor.clear_view(world, cams, st.talk + Vector3(0, 0.9, 0), keep))
		# And just behind them (a signpost stood right behind the pyramid in every side shot).
		pyr_hidden.append_array(StageActor.clear_view(world, cams, pb - c * 2.2 + Vector3(0, 0.6, 0), keep, 0.3))
		# The yard's own "Pens" signpost grew out of the pyramid's top in every side shot.
		for n: Node in world.find_children("Sign*", "Node3D", true, false):
			var post := n as Node3D
			if post.visible and post.global_position.distance_to(pb) < 14.0:
				post.visible = false
				signs.append(post)
	# You are in the wide shots, whole; in the close ones you would be a slice at the edge or a
	# blur behind the top bunny, so there you are not.
	for sh: Dictionary in shots:
		var seen := sh in [build_shot, scram, pride, fall, pile, sorry]
		# (And of her only a curl of mane hung in at the edge of these.)
		var hers := not (sh in [not_me, angel_back, snub, pride, fall])
		sh["call"] = Staging.both(func() -> void:
			player.visible = seen
			fl.visible = hers, sh.get("call", Callable()))
	if s == null:
		clear.call()
		await st.play(shots, fx)
	else:
		# From where you were looking, over the gate, like every visit: so you are back outside for
		# that one, and nothing about the yard changes till the first cut.
		var you_are := player.global_transform
		var put := func(at: Transform3D, turn: Vector3) -> void:
			player.global_transform = at
			if vis != null:
				vis.rotation = turn
			if player.has_method("reset_tick_blend"):
				player.call("reset_tick_blend")
		put.call(you_were, vis_was)
		var out_there := []
		shots.push_front(s.glide_in(s.at(1.6, 2.5, 1.9), st.at + u * 0.5 + Vector3(0, 0.75, 0), 3.4, 44.0))
		meet["call"] = Staging.both(func() -> void:
			put.call(you_are, Vector3.ZERO)
			s.pen.gate_hold = -1
			out_there.append_array(StageActor.clear_set(world, st.at, 30.0).filter(func(h: Array) -> bool: return h[0] != s.pony))
			clear.call(), meet["call"])
		await st.cin.play(shots, {"freeze": [player], "skippable": Staging.skippable, "host": world})
		# (Skipped before the first cut, too, you end up in there with her.)
		put.call(you_are, Vector3.ZERO)
		StageActor.restore_set(out_there)
	player.visible = true
	for post in signs:
		if is_instance_valid(post):
			post.visible = true
	# Put back what the scene changed outside itself.
	if amb_bus >= 0:
		AudioServer.set_bus_volume_db(amb_bus, amb_db)
	FD.iris(fl.body, 1.0, true)
	StageActor.restore_set(pyr_hidden)
	if vis != null:
		vis.scale = Vector3.ONE
	for k: String in ["fd", "act"]:
		if is_instance_valid(you.get(k)):
			(you[k] as Node).queue_free()
	for n: Variant in fx:
		if is_instance_valid(n):
			(n as Node).queue_free()
	if s != null:
		s.step_out()
	st.done()


## Turn a critter (the rigs face -Z) to look along `d` on the ground plane.
static func _face(b: Node3D, d: Vector3) -> void:
	d.y = 0.0
	if d.length() > 0.001:
		b.rotation.y = atan2(-d.x, -d.z)


## ANGEL: the bunny, bigger; a pearl gray coat, one charcoal ear and charcoal tips, heavy lids and
## grumpy brows. No idle life of his own (the scene acts him).
static func _angel() -> Node3D:
	var a := Critters._model(Critters.BUNNY, "Angel", &"none",
		{"fur": Color(0.985, 0.98, 0.985), "fur_tip": Color(0.985, 0.98, 0.985)})
	var head := a.get_node(^"Head") as Node3D
	# White all over, ears too, and the tuft: three locks between his ears in his own fur, as in the show.
	var fur: Material = null
	for mi: MeshInstance3D in [head] + head.find_children("*", "MeshInstance3D", true, false):
		for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.mesh.surface_get_material(i)
			if fur == null and m != null and m.resource_name.ends_with("fur"):
				fur = mi.get_active_material(i)
	for lock: Array in [[Vector3(0.0, 0.182, -0.05), 0.036, 0.0], [Vector3(0.022, 0.174, -0.056), 0.028, -28.0],
			[Vector3(-0.022, 0.174, -0.056), 0.028, 28.0]]:
		var l := Kit.ball(head, float(lock[1]), fur if fur != null else Kit.mat(Color(1, 1, 1), 0.7),
			lock[0], Vector3(0.5, 1.35, 0.5))
		l.rotation = Vector3(deg_to_rad(-48.0), 0.0, deg_to_rad(float(lock[2])))
	for e: String in ["EarL", "EarR"]:
		(a.get_node(e) as Node3D).scale = Vector3(1.0, 1.14, 1.0)
	_lids(a, &"LidsHalf")
	# Grumpy brows: two short dark bars over the eyes, slanted down to the middle.
	var dark := Kit.mat(Color(0.18, 0.15, 0.2))
	for s: float in [-1.0, 1.0]:
		var brow := MeshInstance3D.new()
		var bm := CapsuleMesh.new()
		bm.radius = 0.0052
		bm.height = 0.052
		bm.radial_segments = 8
		bm.rings = 2
		brow.mesh = bm
		brow.material_override = dark
		brow.name = "BrowL" if s < 0.0 else "BrowR"
		# The bar lies along the brow's own X; the scene tips the brow about its Z.
		var hold := Node3D.new()
		head.add_child(hold)
		hold.name = brow.name
		hold.add_child(brow)
		brow.rotation.z = PI * 0.5
		hold.position = Vector3(s * 0.05, 0.139, -0.101)
		hold.rotation = Vector3(deg_to_rad(-20.0), s * deg_to_rad(-28.0), s * deg_to_rad(20.0))
	return a


## Which lids a bunny shows: LidsHalf (unimpressed), LidsShut, or neither ("").
static func _lids(b: Node3D, which: StringName) -> void:
	for n: StringName in [&"LidsHalf", &"LidsShut"]:
		var l := b.get_node_or_null("Head/" + n) as Node3D
		if l != null:
			l.visible = n == which


static func _head_to(b: Node3D, turn: Vector3, secs: float) -> void:
	var h := b.get_node_or_null(^"Head") as Node3D
	if h != null:
		h.create_tween().tween_property(h, "rotation", turn, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## An impatient hind foot: `n` taps, the toes up and down smartly on the heel.
static func _tap(b: Node3D, n: int) -> void:
	var f := b.get_node_or_null(^"FootR") as Node3D
	if f == null:
		return
	var tw := f.create_tween()
	for i in n:
		tw.tween_property(f, "rotation:x", 0.5, 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(f, "rotation:x", 0.0, 0.06).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: Kit.sfx(b, "bunny_hop", -12.0, 0.6))
		tw.tween_interval(0.07)


## The close-up's acting: a stare held, a slow blink, a tiny shake of the head, then tap, tap, tap.
static func _stare_and_shake(a: Node3D, world: Node3D) -> void:
	var h := a.get_node(^"Head") as Node3D
	h.rotation = Vector3(deg_to_rad(-3.0), 0, 0)
	_lids(a, &"LidsHalf")
	var tw := h.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void: _lids(a, &"LidsShut"))
	tw.tween_interval(0.22)
	tw.tween_callback(func() -> void: _lids(a, &"LidsHalf"))
	tw.tween_interval(0.3)
	tw.tween_callback(func() -> void: Kit.sfx(world, "hmph", -8.0, 1.3))
	for y: float in [0.13, -0.13, 0.08, 0.0]:
		tw.tween_property(h, "rotation:y", y, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: _tap(a, 3))


## THE POSE on top: a lean, one ear up and one bent over, chin up.
static func _pose(a: Node3D) -> void:
	var t2 := a.create_tween().set_parallel(true)
	t2.tween_property(a, "rotation:z", -0.2, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_property(a.get_node(^"EarL"), "rotation", Vector3(deg_to_rad(-10.0), 0, 0), 0.12)
	t2.tween_property(a.get_node(^"EarR"), "rotation", Vector3(deg_to_rad(20.0), 0, deg_to_rad(-55.0)), 0.12)
	t2.tween_property(a.get_node(^"Head"), "rotation", Vector3(deg_to_rad(-15.0), 0, deg_to_rad(12.0)), 0.15)


## Both ears to `deg` back (0 up), over `secs`.
static func _ears(b: Node3D, deg: float, secs: float) -> void:
	for e: String in ["EarL", "EarR"]:
		var ear := b.get_node_or_null(e) as Node3D
		if ear == null:
			continue
		if secs <= 0.0:
			ear.rotation = Vector3(deg_to_rad(deg), 0, 0)
		else:
			ear.create_tween().tween_property(ear, "rotation", Vector3(deg_to_rad(deg), 0, 0), secs)


## How far to turn her (radians, `share` of the way) to face `p`.
static func _yaw_toward(a: Node3D, p: Vector3, share: float) -> float:
	var d := p - a.global_position
	var want := atan2(-d.x, -d.z)
	return wrapf(want - a.rotation.y, -PI, PI) * share


## THE SEATS: where they land on you, each a Callable giving the spot now (it rides your bones, so a
## bunny stays put on a back that breathes and dips): withers, rump, head. The height is your own
## drawn skin's, found by a ray down onto the posed mesh, so it fits every body and every mane.
static func _seats(player: Node3D, u: Vector3, c: Vector3) -> Array:
	var p := player.global_position
	var skins := _posed(player)
	var chest := _bone(player, ["Chest1", "Chest2", "DEF_Chest", "Spine2"])
	var hip := _bone(player, ["Pelvis", "DEF_Hip", "Hips"])
	var mid := p + u * 0.1 if chest == Vector3.INF or hip == Vector3.INF else chest.lerp(hip, 0.5)
	var out := []
	for x: float in [-0.13, 0.2]:
		var at := mid + u * x + c * 0.02
		at.y = _top(skins, at, u, p.y + 1.02) - 0.012
		out.append(_ride(player, ["Chest1", "DEF_Chest", "Spine2"] if x < 0.0 else ["Pelvis", "DEF_Hip", "Hips"], at))
	var head := Kit.head_top(player) - u * 0.06
	# (Not Kit.crown_y: you are out of the picture as this is measured, and it counts only what shows.)
	# A big mane stands well over the bone: looked for round 0.6 m up, bald or bouffant within reach.
	head.y = _top(skins, head, u, head.y + 0.6) - 0.05
	out.append(_ride(player, ["Head", "DEF_Head"], head))
	print("SHY_SEATS withers=%s rump=%s head=%s p=%s skins=%d" % [out[0].call(), out[1].call(), out[2].call(), p, skins.size()])
	return out


## Your drawn meshes as they are posed now, for a ray: [triangle mesh, its place]. No tail: it swings.
static func _posed(player: Node3D) -> Array:
	var out := []
	var vis := player.get_node_or_null(^"Visuals")
	for mi: MeshInstance3D in (vis if vis != null else player).find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null or "tail" in String(mi.name).to_lower():
			continue
		var m: Mesh = mi.mesh
		var at := mi.global_transform
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if sk != null and mi.skin != null:
			m = mi.bake_mesh_from_current_skeleton_pose()
		var tm := m.generate_triangle_mesh() if m != null else null
		if tm != null:
			out.append([tm, at])
	return out


## The top of that skin at `at` (the highest of three rays a little apart along `u`), or `fallback`
## where nothing is hit or the hit is nowhere near it.
static func _top(skins: Array, at: Vector3, u: Vector3, fallback: float) -> float:
	var best := -INF
	for off: float in [-0.05, 0.0, 0.05]:
		var from := Vector3(at.x, fallback + 0.8, at.z) + u * off
		for sk: Array in skins:
			var inv := (sk[1] as Transform3D).affine_inverse()
			var hit: Dictionary = (sk[0] as TriangleMesh).intersect_ray(inv * from, (inv.basis * Vector3.DOWN).normalized())
			if not hit.is_empty():
				best = maxf(best, ((sk[1] as Transform3D) * (hit["position"] as Vector3)).y)
	return best if absf(best - fallback) < 0.45 else fallback


## A spot that rides the first of `names` your skeleton has (or your Visuals).
static func _ride(player: Node3D, names: Array, at: Vector3) -> Callable:
	for sk: Skeleton3D in player.find_children("*", "Skeleton3D", true, false):
		for n: String in names:
			var i := sk.find_bone(n)
			if i >= 0:
				var off := (sk.global_transform * sk.get_bone_global_pose(i)).affine_inverse() * at
				return func() -> Vector3:
					return sk.global_transform * sk.get_bone_global_pose(i) * off if is_instance_valid(sk) else at
	return func() -> Vector3: return at


static func _bone(player: Node3D, names: Array) -> Vector3:
	for sk: Skeleton3D in player.find_children("*", "Skeleton3D", true, false):
		for n: String in names:
			var i := sk.find_bone(n)
			if i >= 0:
				return sk.global_transform * sk.get_bone_global_pose(i).origin
	return Vector3.INF


## What of you can act while you are held still: your body (it dips), your face (it blinks) and your
## head (it looks up). `c` is the axis your head nods about.
static func _you(player: Node3D, c: Vector3) -> Dictionary:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var d := {"vis": vis}
	if vis == null or vis.get_child_count() == 0:
		return d
	var body := vis.get_child(0)
	if body.get_node_or_null(^"Acting") == null:
		var act := PonyActing.attach(body)
		act.process_mode = Node.PROCESS_MODE_ALWAYS
		d["act"] = act
	var dials: Node = FD.attach(body)
	if dials != null:
		dials.process_mode = Node.PROCESS_MODE_ALWAYS
		d["fd"] = dials
		for sk: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
			for n: String in ["Head", "DEF_Head"]:
				var i := sk.find_bone(n)
				if i >= 0 and not d.has("head"):
					d["head"] = n
					# The world's nod axis in the bone's own frame; + turns your face up.
					var axis := ((sk.global_basis * sk.get_bone_global_pose(i).basis).orthonormalized().inverse() * c).normalized()
					var face := -player.global_basis.z
					d["axis"] = axis * (1.0 if (Basis(c, 0.1) * face).y > face.y else -1.0)
	return d


## Your head tips up by `deg` (below 0: down, under a weight) over `secs`.
static func _look_up(you: Dictionary, deg: float, secs: float) -> void:
	var dials: Variant = you.get("fd")
	if not is_instance_valid(dials) or not you.has("head"):
		return
	var e := Quaternion(you["axis"], deg_to_rad(deg)).get_euler()
	dials.call("pose", {you["head"]: [Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)), Vector3.ZERO]}, secs)


## You take the weight: a dip in the knees and back up with a little over, a blink, and after it a
## glance up at what is on you.
static func _take_weight(you: Dictionary, k: float, world: Node3D) -> void:
	var vis := you.get("vis") as Node3D
	if vis != null:
		var tw := world.create_tween()
		tw.tween_property(vis, "scale", Vector3(1.0 + 0.02 * k, 1.0 - 0.045 * k, 1.0 + 0.02 * k), 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(vis, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var act: Variant = you.get("act")
	if is_instance_valid(act):
		act.call("blink")
	_look_up(you, -7.0 * k, 0.07)
	world.create_tween().tween_callback(func() -> void:
		_look_up(you, 6.0 if k < 1.4 else 0.0, 0.25)).set_delay(0.12)


## ONE JUMP, with weight in it: `b` gathers itself (0.13 s down on its haunches), goes up in an arc
## `height` over the higher end, long in the air, nose up and then down, and lands on `spot`
## (asked every frame: it moves with you) flat and wide, up past its own height, and still. Its feet
## are its origin, so squashed or not they are on the spot. From then on it stays there. `bow` swings
## the arc out to a side at its middle: round your head, not through it.
static func _leap(world: Node3D, b: Node3D, spot: Callable, delay: float, secs: float, height: float,
		look: Vector3, cin: Cinematic, pitch: float, you := {}, weight := 0.0, bow := Vector3.ZERO) -> void:
	var sz: float = b.get_meta(&"size", 1.0)
	var squash := func(q: float) -> void:
		b.scale = Vector3(sz / sqrt(q), sz * q, sz / sqrt(q))
	var from := [Vector3.ZERO, 0.0, 0.0]
	# A jump ends the hold that kept it on its last spot.
	b.set_meta(&"seat", spot)
	var tw := b.create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback(func() -> void:
		b.reparent(world, true)
		from[0] = b.global_position
		var d: Vector3 = (spot.call() as Vector3) - b.global_position
		var yaw := b.rotation.y
		var way := atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.05 else yaw
		b.rotation = Vector3(0, way, 0)
		from[1] = way
		from[2] = way + wrapf(atan2(-look.x, -look.z) - way, -PI, PI))
	tw.tween_method(func(k: float) -> void: squash.call(1.0 - 0.26 * sin(k * PI * 0.5)), 0.0, 1.0, 0.13)
	tw.tween_callback(func() -> void: Kit.sfx(world, "bunny_hop", -9.0, pitch * 1.2))
	tw.tween_method(func(k: float) -> void:
		var a: Vector3 = from[0]
		var z: Vector3 = spot.call()
		# A true arc: up to `height` over the higher end and down, its top where the climb and drop say.
		var top := maxf(a.y, z.y) + height
		var up := sqrt(top - a.y)
		var turn := up / (up + sqrt(top - z.y))
		var y := top - (top - a.y) * pow(1.0 - k / turn, 2.0) if k < turn else top - (top - z.y) * pow((k - turn) / (1.0 - turn), 2.0)
		var flat := a.lerp(z, k) + bow * sin(k * PI)
		b.global_position = Vector3(flat.x, y, flat.z)
		b.rotation = Vector3(0.4 * cos(k * PI) * sin(minf(k, 1.0 - k) * PI), lerpf(from[1], from[2], smoothstep(0.45, 0.95, k)), 0)
		# Long as it leaves and as it comes down, round at the top.
		squash.call(lerpf(0.74, 1.0 + 0.16 * absf(cos(k * PI)), smoothstep(0.0, 0.12, k))), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void:
		b.rotation = Vector3(0, from[2], 0)
		Kit.sfx(world, "pomf", -3.0, pitch)
		cin.kick(0.012 + 0.012 * weight)
		if weight > 0.0:
			_take_weight(you, weight, world)
		_stay(b, spot)
		print("SHY_LANDED %d %s at=%s" % [Engine.get_process_frames(), b.name, b.global_position]))
	tw.tween_method(func(k: float) -> void:
		# Flat at once, then a spring back that dies away.
		squash.call(1.0 - 0.32 * exp(-4.5 * k) * cos(k * TAU * 1.25)), 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void: squash.call(1.0))


## Hold `b` on its spot, frame by frame, for as long as that is still its spot.
static func _stay(b: Node3D, spot: Callable) -> void:
	b.create_tween().tween_method(func(_k: float) -> void:
		if b.get_meta(&"seat", Callable()) == spot:
			b.global_position = spot.call(), 0.0, 1.0, 30.0)
