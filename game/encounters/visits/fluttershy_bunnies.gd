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
##   7. A beat of pride; the pyramid wobbles and topples onto you, bunnies all over your back,
##      Angel still posing on your head. "Oh! Oh my, I'm so sorry!"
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
		var b := Critters.bunny()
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
	var landing := _landings(player, u, c)
	var fall := {"from": st.on_ground(two + c * 3.6 - u * 0.4) + Vector3(0, 0.95, 0),
		"to": st.on_ground(two + c * 4.0 - u * 0.4) + Vector3(0, 1.05, 0),
		"look": two + u * 0.4 + Vector3(0, 0.85, 0), "time": 2.0, "fov": 54.0, "ease": "out"}
	fall["call"] = func() -> void:
		fd.call("pose", PROUD, 0.1)
		var tw := pivot.create_tween()
		tw.tween_method(func(k: float) -> void:
			pivot.global_basis = Basis(c, lean_sign * k * k * 0.55), 0.0, 1.0, 0.3)
		tw.tween_callback(func() -> void:
			var all: Array[Node3D] = [angel, bunnies[3], bunnies[4], bunnies[0], bunnies[1], bunnies[2]]
			for i in all.size():
				_fly(world, all[i], landing[i], 0.06 * i, 0.5 + 0.05 * i, player, st.cin, i))
	# The pile: you, close, a bunny on your head striking his pose, the rest along your back.
	var pile := {"from": st.talk + c * 3.3 - u * 0.5 + Vector3(0, 1.95, 0),
		"to": st.talk + c * 3.15 - u * 0.45 + Vector3(0, 1.92, 0),
		"look": st.talk - u * 0.15 + Vector3(0, 1.7, 0), "time": 1.8, "fov": 44.0, "ease": "linear", "dof": "look"}
	# Wide on the two of you: her, sorry; you, covered in bunnies.
	var two2 := st.talk - u * 1.7
	var sorry := {"from": st.on_ground(two2 + c * 4.6) + Vector3(0, 1.1, 0),
		"to": st.on_ground(two2 + c * 4.9) + Vector3(0, 1.15, 0),
		"look": two2 + Vector3(0, 0.9, 0), "time": 3.6, "fov": 48.0, "ease": "linear"}
	sorry["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(func() -> void:
			fd.call("pose", SORRY, 0.25)
			Kit.say(fl, "fluttershy/bunny_sorry", "Oh! Oh my, I'm so sorry!", st.cin))
	var shots := [meet, proud, build_shot, gap, angel_back, please, snub, drop, stare_a, tremble,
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
		var hers := not (sh in [angel_back, snub, pride, fall])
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


## ANGEL BUNNY: the bunny, bigger and whiter, a tuft on his head and grumpy brows; no idle
## life of his own (the scene acts him).
static func _angel() -> Node3D:
	var a := Critters._model(Critters.BUNNY, "Angel", &"none")
	var head := a.get_node(^"Head") as Node3D
	# The tuft: three locks between his ears in his own fur, swept forward (three plain balls in a
	# grey of their own read as pebbles on his head, 2026-12-21).
	var fur: Material = null
	for mi: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.mesh.surface_get_material(i)
			if fur == null and m != null and m.resource_name.ends_with("fur"):
				fur = mi.get_active_material(i)
	for lock: Array in [[Vector3(0.0, 0.172, -0.062), 0.036, 0.0], [Vector3(0.022, 0.163, -0.07), 0.028, -28.0],
			[Vector3(-0.022, 0.163, -0.07), 0.028, 28.0]]:
		var l := Kit.ball(head, float(lock[1]), fur if fur != null else Kit.mat(Color(1, 1, 1), 0.7),
			lock[0], Vector3(0.5, 1.35, 0.5))
		l.rotation = Vector3(deg_to_rad(-48.0), 0.0, deg_to_rad(float(lock[2])))
	# Grumpy brows: two short dark bars over the eyes, slanted down to the middle.
	var dark := Kit.mat(Color(0.18, 0.15, 0.2))
	for s: float in [-1.0, 1.0]:
		var brow := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.042, 0.009, 0.012)
		brow.mesh = bm
		brow.material_override = dark
		head.add_child(brow)
		brow.name = "BrowL" if s < 0.0 else "BrowR"
		brow.position = Vector3(s * 0.045, 0.132, -0.112)
		brow.rotation = Vector3(deg_to_rad(-20.0), s * deg_to_rad(-25.0), s * deg_to_rad(28.0))
	return a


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


## Where each bunny lands on you (and round you), in the order they fall: Angel on your head,
## two along your back, one on your rump, one bounced off to the ground on the camera side, one
## on its back at your forehooves.
static func _landings(player: Node3D, u: Vector3, c: Vector3) -> Array:
	var p := player.global_position
	var crown := Kit.crown_y(player)
	var head := Kit.head_top(player)
	# The top of her back: a hand over the spine bones (measured on the render: the chest and
	# hip bones sit about 0.2 m under the coat's top line).
	var back_y := p.y + 1.05
	var chest := _bone(player, ["Chest1", "Chest2", "DEF_Chest", "Spine2"])
	var hip := _bone(player, ["Pelvis", "DEF_Hip", "Hips"])
	print("SHY_LAND crown=%.2f head=%s chest=%s hip=%s p=%s" % [crown, str(head), str(chest), str(hip), str(p)])
	var withers := p - u * 0.25
	var rump := p + u * 0.45
	if chest != Vector3.INF:
		withers = chest - u * 0.1
		back_y = chest.y - 0.02
	if hip != Vector3.INF:
		rump = hip + u * 0.1
	var mid := withers.lerp(rump, 0.5)
	return [
		Vector3(head.x, minf(crown, head.y + 0.3), head.z),
		Vector3(withers.x, back_y, withers.z) + c * 0.04 + u * 0.05,
		Vector3(mid.x, back_y - 0.03, mid.z) + c * 0.02,
		Vector3(rump.x, back_y - 0.02, rump.z) + c * 0.04 + u * 0.08,
		p + c * 0.75 + u * 0.15,
		p - u * 0.95 + c * 0.45,
	]


static func _bone(player: Node3D, names: Array) -> Vector3:
	for sk: Skeleton3D in player.find_children("*", "Skeleton3D", true, false):
		for n: String in names:
			var i := sk.find_bone(n)
			if i >= 0:
				return sk.global_transform * sk.get_bone_global_pose(i).origin
	return Vector3.INF


## One bunny off the falling pyramid onto its landing (`n`th to go): an arc with a tumble, a
## pomf, a little squash of you under it. Angel (0) keeps his pose all the way down; the two
## that miss you land on the ground, one dizzy on its side (4), one on its back (5).
static func _fly(world: Node3D, b: Node3D, to: Vector3, delay: float, secs: float, player: Node3D,
		cin: Cinematic, n: int) -> void:
	b.reparent(world, true)
	var from := b.global_position
	var r0 := b.rotation
	var spin := 0.0 if n == 0 else TAU
	var tw := b.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(k: float) -> void:
		b.global_position = from.lerp(to, k) + Vector3(0, 0.55 * 4.0 * k * (1.0 - k), 0)
		b.rotation = Vector3(r0.x - spin * k, r0.y, r0.z if n == 0 else r0.z * (1.0 - k)), 0.0, 1.0, secs) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if n != 0:
			b.rotation.x = 0.0
		if n == 4:
			b.rotation.z = PI * 0.5
			b.global_position = to + Vector3(0, 0.12, 0)
		elif n == 5:
			# Sat up, dazed: a slow woozy circle of the head.
			var h := b.get_node_or_null(^"Head") as Node3D
			var life := b.get_node_or_null(^"Life")
			if life != null:
				life.process_mode = Node.PROCESS_MODE_DISABLED
			if h != null:
				h.create_tween().tween_method(func(k: float) -> void:
					h.rotation = Vector3(sin(k * TAU * 2.0) * 0.25, 0, cos(k * TAU * 2.0) * 0.25), 0.0, 1.0, 3.0)
		Kit.sfx(world, "pomf", -2.0, 0.9 + 0.06 * n)
		Kit.sfx(world, "bunny_hop", -8.0, 1.3 + 0.05 * n)
		cin.kick(0.025)
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if vis != null and n < 4:
			var t2 := world.create_tween()
			t2.tween_property(vis, "scale", Vector3(1.03, 0.95, 1.03), 0.06)
			t2.tween_property(vis, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	var sz: float = b.get_meta(&"size", 1.0)
	tw.tween_property(b, "scale", Vector3(sz * 1.15, sz * 0.8, sz * 1.15), 0.06)
	tw.tween_property(b, "scale", Vector3.ONE * sz, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
