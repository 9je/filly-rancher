extends RefCounted
## APPLE.MOV (later visit; take-8 note T8A1, owner: "the mov bit needs to be in a second
## cutscene"). A day after Applejack moves in, there is a pile of apples taller than she is at
## her pen gate and she is working through it. Somepony off-screen is filming (the frame goes
## handheld, a REC light in the corner): "Applejack, what are you doing? You can't eat all
## those fucking apples!" She stops. Lifts her head. Turns to the lens, cheeks full. "Fuck you,
## I can eat all these apples." Back in. CHOMP.

const Kit := preload("res://encounters/visits/visit_kit.gd")
const RED := Color(0.86, 0.12, 0.14)


## The pile: rings of apples in a cone, `h` tall. Returns the pile and its top apples.
static func _pile(world: Node3D, at: Vector3, radius: float, h: float) -> Array:
	var pile := Node3D.new()
	pile.name = "ApplePile"
	world.add_child(pile)
	pile.global_position = at
	var reds := [Kit.mat(RED, 0.08), Kit.mat(Color(0.95, 0.22, 0.18), 0.08), Kit.mat(Color(0.78, 0.1, 0.16), 0.08)]
	var stem := Kit.mat(Color(0.4, 0.26, 0.14))
	var leaf := Kit.mat(Color(0.35, 0.7, 0.28))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var r_apple := 0.085
	var layers := int(h / (r_apple * 1.55))
	var top: Array[Node3D] = []
	for L in layers:
		var y := r_apple + L * r_apple * 1.55
		var rr := radius * (1.0 - float(L) / float(layers)) + 0.01
		var n := maxi(1, int(TAU * rr / (r_apple * 2.05)))
		for i in n:
			var a := TAU * float(i) / n + L * 0.37
			var apple := Node3D.new()
			pile.add_child(apple)
			apple.position = Vector3(cos(a) * rr, y, sin(a) * rr)
			apple.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
			Kit.ball(apple, r_apple, reds[rng.randi() % reds.size()], Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
			var s := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.006
			sm.bottom_radius = 0.008
			sm.height = 0.05
			s.mesh = sm
			s.material_override = stem
			apple.add_child(s)
			s.position.y = r_apple * 0.95
			if rng.randf() < 0.3:
				Kit.ball(apple, 0.022, leaf, Vector3(0.025, r_apple * 0.95, 0), Vector3(1.6, 0.3, 0.8))
			if L >= layers - 2:
				top.append(apple)
		# Fill the inside of each ring so no gap shows through.
		if rr > r_apple * 2.0:
			var core := Kit.ball(pile, rr * 0.9, reds[0], Vector3(0, y, 0), Vector3(1, 0.5, 1))
			core.name = "Core"
	ToonStyler.style(pile, &"prop", {})
	return [pile, top]


static func _rec_overlay() -> CanvasLayer:
	var cl := CanvasLayer.new()
	cl.name = "AppleMovRec"
	cl.layer = 95
	var box := HBoxContainer.new()
	cl.add_child(box)
	var dot := Label.new()
	dot.text = "●"
	dot.add_theme_color_override(&"font_color", Color(1.0, 0.15, 0.15))
	var txt := Label.new()
	txt.text = "REC   APPLE.MOV"
	txt.add_theme_color_override(&"font_color", Color(1, 1, 1))
	for l: Label in [dot, txt]:
		l.add_theme_font_size_override(&"font_size", 44)
		l.add_theme_constant_override(&"outline_size", 6)
		l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
		box.add_child(l)
	box.position = Vector2(56, 30)
	# The dot blinks, once a second.
	var tw := dot.create_tween().set_loops()
	tw.tween_property(dot, "modulate:a", 0.0, 0.01).set_delay(0.6)
	tw.tween_property(dot, "modulate:a", 1.0, 0.01).set_delay(0.4)
	cl.visible = false
	return cl


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var st := Staging.make(ranch, player, &"applejack", spot, you_dir, 4.6)
	var aj := st.actor
	var world := st.world
	var u := st.to_you
	var c := st.cam_side
	var fx: Array = []
	fx.append(Kit.hush(world))
	var rec := _rec_overlay()
	world.add_child(rec)
	fx.append(rec)
	# The pile: in front of her, toward the cameras, taller than she is.
	var pile_at := st.on_ground(st.at + c * 1.25 - u * 0.1)
	var made := _pile(world, pile_at, 0.95, 1.55)
	var pile: Node3D = made[0]
	var top: Array = made[1]
	fx.append(pile)
	aj.face(pile_at)
	aj.express(&"happy", 0.0)
	var bow: SkeletonModifier3D = (load("res://encounters/splat_pose.gd") as GDScript).call("attach",
		aj.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	for k: String in ["front", "hind", "splay", "tail"]:
		bow.set(k, 0.0)
	bow.set("neck", deg_to_rad(30.0))
	var eating := {"on": true}
	var bite := func(loud: float) -> void:
		var tw := aj.create_tween()
		tw.tween_property(bow, "influence", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			Kit.sfx(world, "apple_crunch", loud, randf_range(0.92, 1.08))
			aj.squash(Vector3(0, 0, 1), 0.04, 0.3))
		tw.tween_interval(0.2)
		tw.tween_property(bow, "influence", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			aj.acting.say(0.7))
	var munch_loop := func(n: int, gap: float) -> void:
		var tw := aj.create_tween()
		for i in n:
			tw.tween_callback(func() -> void:
				if eating["on"]:
					bite.call(-8.0))
			tw.tween_interval(gap)
	# Her face once she turns to the lens (measured by turning her for a moment).
	var y_pile := aj.rotation.y
	# Beside your head (the phone is yours), clear of your mane.
	var pov := st.talk + Vector3(0, 1.4, 0) + c * 0.95 + u * 0.2
	aj.face(pov)
	var face_turned := aj.face_point()
	aj.rotation.y = y_pile
	var face_eat := aj.face_point()
	# THE SHOTS.
	var mid := st.at.lerp(pile_at, 0.5)
	# 1. Wide: a pen gate, a mountain of apples, Applejack's head in it.
	var est := {"from": mid + c * 4.2 + u * 4.4 + Vector3(0, 1.7, 0), "to": mid + c * 3.8 + u * 4.0 + Vector3(0, 1.6, 0),
		"look": mid + Vector3(0, 0.8, 0), "time": 4.0, "fov": 42.0, "ease": "linear"}
	# 2. Closer, side-on: crunch. Crunch. Crunch.
	var eat := {"from": face_eat + u * 1.9 + c * 0.6 + Vector3(0, -0.15, 0), "ease": "hold",
		"look": face_eat.lerp(pile_at + Vector3(0, 0.9, 0), 0.35), "time": 3.2, "fov": 36.0, "dof": "look"}
	# 3. HANDHELD, from where you stand: the voice behind the phone.
	var phone := {"from": pov, "to": pov + c * 0.12 + Vector3(0, -0.04, 0),
		"look": mid + Vector3(0, 0.85, 0), "look_to": face_eat + Vector3(0, -0.1, 0),
		"time": 3.6, "fov": 40.0, "fov_to": 33.0, "shake": 0.035}
	# 4. Close: she stops. Up out of the pile, slowly. Turns to the lens.
	var stop := {"from": face_turned + (pov - face_turned).normalized() * 2.6 + c * 0.5 + Vector3(0, -0.1, 0),
		"ease": "hold", "look": face_turned.lerp(face_eat, 0.4) + Vector3(0, -0.05, 0), "time": 3.0, "fov": 32.0, "dof": "look"}
	# 5. Into the lens, handheld, cheeks full: her line.
	var line := {"from": pov.lerp(face_turned, 0.35), "to": pov.lerp(face_turned, 0.42),
		"look": face_turned + Vector3(0, -0.06, 0), "time": 3.4, "fov": 34.0, "shake": 0.02, "ease": "linear"}
	# 6. Back in: CHOMP, apples roll off the top.
	var chomp := {"from": face_eat + u * 2.6 + c * 0.9 + Vector3(0, 0.05, 0), "ease": "hold",
		"look": face_eat.lerp(pile_at + Vector3(0, 1.2, 0), 0.5), "time": 2.8, "fov": 40.0}
	# 7. Wide again, the pile a little smaller. Crunch.
	var end := {"from": mid + c * 4.6 + u * 4.6 + Vector3(0, 1.3, 0), "to": mid + c * 5.0 + u * 5.0 + Vector3(0, 1.4, 0),
		"look": mid + Vector3(0, 0.8, 0), "time": 4.0, "fov": 42.0}
	var shots := [est, eat, phone, stop, line, chomp, end]
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.has(k):
				st._cam(s[k])
	est["call"] = func() -> void:
		munch_loop.call(3, 1.25)
	eat["call"] = func() -> void:
		munch_loop.call(3, 1.05)
	phone["call"] = func() -> void:
		rec.visible = true
		var tw := aj.create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(func() -> void:
			Kit.cue(world, &"applemov_cant")
			st.cin.line("Applejack, what are you doing? You can't eat all those fucking apples!"))
		munch_loop.call(2, 1.2)
	stop["call"] = func() -> void:
		rec.visible = false
		eating["on"] = false
		bow.influence = 0.0
		aj.rotation.y = y_pile
		aj.express(&"deadpan", 0.3)
		aj.acting.set_weights({&"Cheeks": 1.0, &"LidLowerer": 0.6, &"MouthPuckerer": 0.3}, 0.3)
		var tw := aj.create_tween()
		tw.tween_interval(0.8)
		tw.tween_property(aj, "rotation:y", y_pile + wrapf(atan2(-(pov - aj.global_position).x, -(pov - aj.global_position).z) - y_pile, -PI, PI), 1.1) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	line["call"] = func() -> void:
		rec.visible = true
		aj.face(pov)
		var tw := aj.create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void:
			aj.express(&"determined", 0.12)
			Kit.say(aj, "applejack/applemov", "Fuck you, I can eat all these apples.", st.cin))
	chomp["call"] = func() -> void:
		rec.visible = false
		aj.express(&"determined", 0.0)
		aj.rotation.y = y_pile
		eating["on"] = true
		var tw := aj.create_tween()
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void:
			bite.call(0.0)
			# Apples roll off the top and away.
			for i in mini(4, top.size()):
				var a: Node3D = top[top.size() - 1 - i]
				var from := a.global_position
				var dir := (c * (0.6 + 0.3 * i) + u * (0.8 - 0.5 * i)).normalized()
				var to := st.on_ground(pile_at + dir * (1.2 + 0.25 * i)) + Vector3(0, 0.08, 0)
				var at := a.create_tween()
				at.tween_interval(0.12 * i + 0.1)
				at.tween_property(a, "global_position", to, 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				at.parallel().tween_property(a, "rotation:x", a.rotation.x + 6.0, 0.75))
	end["call"] = func() -> void:
		aj.express(&"happy", 0.4)
		munch_loop.call(3, 1.2)
	await st.play(shots, [pile])
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()
	st.done()
