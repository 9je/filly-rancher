extends RefCounted
## FLUTTERSHY'S BUNNIES (later visit; take-8 note T8F2, owner: "she doesn't feel special enough
## for my favorite... do we need to find her bunnies or does she say that for no reason?").
## Her first meeting ends on "Would you like to meet my bunnies?"; a day after she moves in,
## she brings them. At her pen gate, shy as ever ("Um... hi.", her own take): her bunnies
## wanted to meet you. She whispers them out, and a little parade hops round her, one after
## another, the smallest tumbling on the way, into a ring at your hooves. "Everyone, say hello!"
## Every ear pops up at once. She counts them. Nine. There should be ten. The tenth is sitting
## on your head, eating your mane. "She doesn't like anypony. She must really like you." A
## beat. "She bites, though."

const Kit := preload("res://encounters/visits/visit_kit.gd")
const Critters := preload("res://encounters/critters.gd")

## The ring at your hooves, and how big each is (the last, the littlest, tumbles).
const RING := 9
const SIZES := [1.35, 1.25, 1.3, 1.2, 1.3, 1.25, 1.2, 1.15, 0.95]


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	# Her open side (her mane falls over the other): the side her first meeting's cameras keep.
	var st := Staging.make(ranch, player, &"fluttershy", spot, you_dir, 5.0, Vector3(yd.z, 0, -yd.x))
	var fl := st.actor
	var world := st.world
	var u := st.to_you
	var c := st.cam_side
	FluttershyHi._trim_lashes(fl)
	fl.express(&"shy", 0.0)
	fl.acting.talk_size = 0.35
	var fx: Array = []
	var soft := Kit.hush(world)
	fx.append(soft)
	# THE ROW: down the line from her to you, bowed a little toward the cameras, every bunny
	# turned to the camera side and a touch toward you (from the side cameras a ring round
	# your hooves stacked up into a lump, take 1).
	var ring_c := st.at.lerp(st.talk, 0.55)
	var slots: Array[Vector3] = []
	for i in RING:
		var k := float(i) / float(RING - 1)
		var p := st.at + u * lerpf(1.15, 3.55, k) + c * (0.25 + 0.35 * sin(PI * k))
		slots.append(st.floor_at(p))
	var face_to := st.talk + c * 3.0
	# Order of arrival: the ring fills from the camera side's far end round to the near end,
	# so no bunny hops across one already sitting.
	var bunnies: Array[Node3D] = []
	for i in RING:
		var b := Critters.bunny()
		world.add_child(b)
		fx.append(b)
		b.set_meta(&"size", float(SIZES[i]))
		b.scale = Vector3.ONE * 0.001
		b.global_position = st.floor_at(st.at - u * 0.9 + c * 0.15)
		b.visible = false
		bunnies.append(b)
		Kit.brighten(b)
		# Ears laid back to start: they pop up on "say hello".
		for e: String in ["EarL", "EarR"]:
			var ear := b.get_node(e) as Node3D
			ear.rotation.x = deg_to_rad(40.0)
	# The tenth: on your head, from the reveal on.
	var stow := Critters.bunny()
	world.add_child(stow)
	fx.append(stow)
	stow.visible = false
	Kit.brighten(stow)
	# Bigger than the ring bunnies: the gag has to read in the closing two-shot.
	stow.scale = Vector3.ONE * 1.4
	# The way round her: out from behind her, past her camera-side flank, down the line to you.
	var behind := st.floor_at(st.at - u * 0.9 + c * 0.15)
	var flank := st.floor_at(st.at + c * 0.85 - u * 0.1)
	var front := st.floor_at(st.at + c * 0.75 + u * 1.1)
	var mid := st.at.lerp(st.talk, 0.5)
	var parade := func() -> void:
		for i in RING:
			var b := bunnies[i]
			var tw := b.create_tween()
			tw.tween_interval(0.34 * i)
			tw.tween_callback(func() -> void:
				b.visible = true
				b.global_position = behind
				b.rotation.y = atan2(-(flank - behind).x, -(flank - behind).z))
			# Pops up out of the grass behind her.
			var sz := float(SIZES[i])
			tw.tween_property(b, "scale", Vector3.ONE * sz, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var path: Array = [flank, front, slots[i]]
			if i == RING - 1:
				# The littlest one: the leg to the ring gets a tumble in the middle of it.
				path = [flank, front]
			Kit.hop_path(tw, b, path, 0.5, 0.3, 0.24, world, 2 if i % 3 == 0 else 0, 1.0 + 0.04 * i)
			if i == RING - 1:
				var t0 := front
				var t1 := st.floor_at(front.lerp(slots[i], 0.5))
				# A head-over-heels roll on one hop, a little sit-up shake after.
				tw.tween_callback(func() -> void:
					var d := t1 - t0
					b.rotation.y = atan2(-d.x, -d.z)
					Kit.sfx(world, "bunny_hop", -6.0, 1.5))
				tw.tween_method(func(k: float) -> void:
					b.global_position = t0.lerp(t1, k) + Vector3(0, 0.2 * 4.0 * k * (1.0 - k), 0)
					b.rotation.x = -TAU * k, 0.0, 1.0, 0.45)
				tw.tween_callback(func() -> void: b.rotation.x = 0.0)
				tw.tween_property(b, "rotation:z", 0.25, 0.08)
				tw.tween_property(b, "rotation:z", -0.25, 0.1)
				tw.tween_property(b, "rotation:z", 0.0, 0.08)
				Kit.hop_path(tw, b, [slots[i]], 0.5, 0.3, 0.2, world, 0)
			# Sat in the row, facing the camera side and you.
			tw.tween_callback(func() -> void:
				var d := face_to - b.global_position
				b.rotation.y = atan2(-d.x, -d.z))
	# Everyone's ears up, all at once: practiced.
	var ears_up := func() -> void:
		Kit.sfx(world, "bunny_hop", -4.0, 1.9)
		Kit.cue(world, &"okay_sparkle", -6.0)
		for b: Node3D in bunnies:
			for e: String in ["EarL", "EarR"]:
				var ear := b.get_node(e) as Node3D
				var tw := ear.create_tween()
				tw.tween_property(ear, "rotation:x", deg_to_rad(-12.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(ear, "rotation:x", 0.0, 0.25)
	var crown := func() -> Vector3:
		return Kit.head_top(player)
	var nibble := func(n: int) -> void:
		var tw := stow.create_tween()
		for k in n:
			tw.tween_property(stow, "rotation:x", deg_to_rad(18.0), 0.09)
			tw.tween_property(stow, "rotation:x", 0.0, 0.11)
		Kit.sfx(world, "bunny_nom", -8.0, 1.1)
	# THE SHOTS.
	var est := st.establish(4.2, 7.4, 1.55, 40.0)
	var hi := st.close(4.6, "", "", 1.0, 40.0, 3.9, 34.0)
	# Her own take from the first meeting: the callback.
	hi["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void: Kit.say(fl, "fluttershy/1", "Um... hi.", st.cin))
	var fp := st.face_toward_you()
	var ask := {"from": st.talk + u * 1.0 + c * 2.6 + Vector3(0, 1.35, 0), "ease": "hold",
		"look": fp + Vector3(0, -0.25, 0), "time": 4.8, "fov": 32.0, "dof": "look",
		"call": st.say_after(0.5, "", "My bunnies really wanted to meet you.")}
	var whisper := st.close(4.2, "", "Okay, everyone... come on out.", 0.9, 14.0, 3.4, 32.0)
	# Low, at bunny height, by her camera-side forehoof: the first one peeks out from behind her.
	var peek := {"from": st.on_ground(st.at + c * 3.9 - u * 0.2) + Vector3(0, 0.6, 0),
		"to": st.on_ground(st.at + c * 3.7 + u * 0.1) + Vector3(0, 0.58, 0),
		"look": st.at + c * 0.6 + u * 0.5 + Vector3(0, 0.3, 0), "time": 4.4, "fov": 40.0, "ease": "linear", "dof": "look"}
	# Low and wide, side-on: the whole parade down the line to you.
	var line := {"from": st.on_ground(mid + c * 4.4) + Vector3(0, 0.55, 0),
		"to": st.on_ground(mid + c * 4.2 + u * 0.4) + Vector3(0, 0.5, 0),
		"look": st.on_ground(mid + u * 0.3) + Vector3(0, 0.45, 0), "time": 6.4, "fov": 46.0, "ease": "linear"}
	var hello := st.two_shot(5.2, 5.0, 1.0, 44.0)
	var proud := st.close(3.8, "", "They've been practicing.", 0.5, 52.0, 3.1, 30.0)
	# Her eye-line down the ring: over her shoulder, the bunnies as she counts them.
	var count := {"from": st.at - u * 1.0 + c * 1.9 + Vector3(0, 1.85, 0),
		"to": st.at - u * 0.8 + c * 2.0 + Vector3(0, 1.8, 0),
		"look": ring_c + Vector3(0, 0.2, 0), "time": 4.4, "fov": 38.0, "ease": "linear"}
	var nine := st.close(2.8, "", "Nine?", 0.4, 22.0, 2.6, 28.0)
	# On you, low and from her side, tilting up from the ring to the top of your head.
	var reveal := {"setup": func() -> Dictionary:
			var top: Vector3 = crown.call()
			top.y = Kit.crown_y(player) - 0.3
			var from := st.talk + (-u * 1.2 + c * 1.9).normalized() * 3.0 + Vector3(0, 1.0, 0)
			return {"from": from, "look": st.talk + Vector3(0, 0.75, 0), "look_to": top + Vector3(0, 0.38, 0)},
		"time": 5.2, "fov": 34.0}
	var melt := st.close(5.4, "", "She doesn't like anypony. She must really like you.", 0.7, 34.0, 3.0, 30.0)
	# The closing shot: past her shoulder onto you, the bunny on your head the subject (the
	# two of you stand ~5 m apart, so a two-shot left it a white speck). Her "She bites,
	# though." plays over it, her mane soft at the frame's edge.
	var bites := {"setup": func() -> Dictionary:
			var top := Vector3(st.talk.x, Kit.crown_y(player) - 0.1, st.talk.z)
			return {"from": st.at + c * 1.9 - u * 0.7 + Vector3(0, 1.75, 0),
				"to": st.at + c * 1.9 - u * 0.2 + Vector3(0, 1.72, 0),
				"look": top + Vector3(0, -0.35, 0)},
		"time": 5.0, "fov": 28.0, "ease": "linear"}
	var shots := [est, hi, ask, whisper, peek, line, hello, proud, count, nine, reveal, melt, bites]
	est["call"] = func() -> void:
		fl.acting.gaze(Vector2(0.0, 0.06))
		Kit.cue(world, &"chirps", -16.0, 0.95)
	hi["call"] = Staging.both(hi["call"], func() -> void:
		fl.acting.gaze(Vector2.ZERO)
		var tw := fl.create_tween()
		tw.tween_interval(3.3)
		# A glance back over her shoulder, toward the gate: someone is waiting.
		tw.tween_callback(func() -> void: fl.acting.gaze(Vector2(-0.07, 0.02))))
	ask["call"] = Staging.both(ask["call"], func() -> void:
		fl.acting.gaze(Vector2.ZERO)
		fl.express(&"shy", 0.3))
	whisper["call"] = Staging.both(whisper["call"], func() -> void:
		# She turns a little back to them to call them out, gentle.
		var y0 := fl.rotation.y
		var tw := fl.create_tween()
		tw.tween_property(fl, "rotation:y", y0 - 0.45, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(2.6)
		tw.tween_property(fl, "rotation:y", y0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fl.express(&"happy", 0.4))
	peek["call"] = func() -> void:
		parade.call()
	hello["call"] = Staging.both(st.say_after(0.5, "", "Everyone, say hello!"), func() -> void:
		fl.express(&"happy", 0.0)
		var tw := fl.create_tween()
		tw.tween_interval(2.2)
		tw.tween_callback(ears_up))
	proud["call"] = Staging.both(proud["call"], func() -> void:
		fl.express(&"grin", 0.5)
		fl.squash(Vector3(0, 1, 0), 0.06, 0.5))
	count["call"] = func() -> void:
		fl.express(&"happy", 0.0)
		st.cin.line("...seven, eight, nine...", &"fluttershy")
		fl.acting.say_line(StageActor._quiet_envelope("seven, eight, nine"))
		# Her eyes go down the ring, one bunny at a time (the camera is over her shoulder).
		var tw := fl.create_tween()
		for k in 3:
			tw.tween_interval(0.7)
			tw.tween_callback(func() -> void: Kit.sfx(world, "bunny_hop", -14.0, 1.6 + 0.1 * k))
	nine["call"] = Staging.both(nine["call"], func() -> void:
		fl.express(&"worried", 0.25)
		fl.acting.gaze(Vector2(0.0, 0.05)))
	reveal["call"] = func() -> void:
		st.cin.line("")
		stow.visible = true
		var top: Vector3 = crown.call()
		# The head bone sits at her eyes: the crown is 0.4 m up, a little back of the horn.
		var cy := Kit.crown_y(player)
		stow.global_position = Vector3(top.x, cy - 0.3, top.z) + u * 0.12
		var d := st.at - st.talk
		stow.rotation.y = atan2(-d.x, -d.z)
		var tw := stow.create_tween()
		tw.tween_interval(1.4)
		tw.tween_callback(func() -> void: nibble.call(3))
		tw.tween_interval(1.4)
		tw.tween_callback(func() -> void:
			Kit.say(fl, "", "Oh! There you are.", st.cin))
	melt["call"] = Staging.both(melt["call"], func() -> void:
		fl.express(&"happy", 0.0)
		fl.acting.gaze(Vector2(0.0, -0.03)))
	bites["call"] = func() -> void:
		fl.express(&"happy", 0.0)
		var tw := fl.create_tween()
		tw.tween_interval(1.3)
		tw.tween_callback(func() -> void: Kit.say(fl, "", "She bites, though.", st.cin))
		tw.tween_interval(1.9)
		tw.tween_callback(func() -> void:
			nibble.call(1)
			Kit.sfx(world, "bunny_nom", -3.0, 0.8))
	await st.play(shots, fx)
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()
	st.done()
