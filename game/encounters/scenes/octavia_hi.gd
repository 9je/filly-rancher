extends RefCounted
## OCTAVIA, THE LOST BOW (docs/encounter_roster.json, "The Lost Bow", the find).
## Built from ENCOUNTER BLOCKS. The joke is composure over panic: she stands perfectly still
## at an empty music stand, the picture of calm, and says the most alarming things in the
## flattest voice. One blink too many gives her away.
## Show reference: Octavia's poise (S5 "Slice of Life"), the straight woman to chaos.


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	var st := Staging.make(ranch, player, &"octavia", spot, you_dir, 3.4)
	var oc := st.actor
	var world := st.world
	# A music stand beside her, on the camera side so it is in her shots: a thin pole and a
	# tilted desk with a white sheet on it.
	var stand := Node3D.new()
	stand.name = "MusicStand"
	world.add_child(stand)
	var sp := st.on_ground(st.at + st.cam_side * 0.9 + st.to_you * 0.5)
	stand.global_position = sp
	# Turned to face you, sheet out, so the insert reads it (o1 saw only the black back).
	stand.rotation.y = atan2(-st.to_you.x, -st.to_you.z) + PI
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.12, 0.12, 0.14)
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.015
	cm.bottom_radius = 0.015
	cm.height = 1.1
	pole.mesh = cm
	pole.material_override = black
	stand.add_child(pole)
	pole.position.y = 0.55
	var desk := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.5, 0.36, 0.02)
	desk.mesh = dm
	desk.material_override = black
	stand.add_child(desk)
	desk.position = Vector3(0, 1.15, 0)
	desk.rotation.x = -0.35
	var sheet := MeshInstance3D.new()
	var shm := BoxMesh.new()
	shm.size = Vector3(0.42, 0.3, 0.005)
	sheet.mesh = shm
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.97, 0.95, 0.88)
	sheet.material_override = paper
	paper.emission_enabled = true
	paper.emission = Color(0.97, 0.95, 0.88)
	paper.emission_energy_multiplier = 0.35
	desk.add_child(sheet)
	sheet.position = Vector3(0, 0, 0.014)
	# Staves, so it reads as sheet music and not a grey screen (o2).
	for row in 4:
		for line in 5:
			var ln := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.36, 0.0035, 0.002)
			ln.mesh = lm
			ln.material_override = black
			sheet.add_child(ln)
			ln.position = Vector3(0, 0.1 - row * 0.065 - line * 0.009, 0.004)
	ToonStyler.style(stand, &"prop", {})
	oc.express(&"deadpan", 0.0)
	oc.acting.talk_size = 0.35
	oc.acting.blink_interval = Vector2(30.0, 40.0)
	var still := st.close(5.0, "", "", 0.0, 36.0, 3.2, 30.0)
	var tighter := st.close(3.6, "", "", 0.0, 22.0, 2.8, 26.0)
	var shots := [
		# 1. The park. A pony at a music stand, perfectly composed. Slow push.
		st.establish(3.4, 6.2, 1.4, 38.0),
		# 2. The stand: sheet music, no bow anywhere.
		st.insert(2.2, sp + Vector3(0, 0.95, 0), 1.3, 0.35, 32.0),
		# 3. Her, still. A beat. Then very calmly.
		still,
		# 4. Over your shoulder: the second line, even calmer.
		st.ots(3.6, "octavia/2", "The recital is in ten minutes.", 0.6),
		# 5. Tighter. Two blinks, much too fast. Her eyes come round to you. "...Help."
		tighter,
	]
	shots[2]["call"] = func() -> void:
		oc.express(&"deadpan", 0.0)
		var tw := oc.create_tween()
		tw.tween_interval(1.4)
		tw.tween_callback(func() -> void: oc.speak("octavia/1", "I appear to have misplaced my bow.", st.cin))
	shots[4]["call"] = func() -> void:
		oc.acting.gaze(Vector2(0.12, 0.0))
		var tw := oc.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(func() -> void: oc.acting.blink())
		tw.tween_interval(0.22)
		tw.tween_callback(func() -> void: oc.acting.blink())
		tw.tween_interval(0.6)
		tw.tween_callback(func() -> void: oc.acting.gaze(Vector2.ZERO))
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void: oc.speak("octavia/3", "...Help.", st.cin))
	await st.play(shots, [stand])
	stand.queue_free()
	st.done()
