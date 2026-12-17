class_name FluttershyHi
extends RefCounted
## FLUTTERSHY, "UM... HI." (docs/encounter_roster.json, the payoff of Past the Animal Guard).
## The first scene built from ENCOUNTER BLOCKS (encounters/staging.gd) rather than by hand: the
## cameras are the blocks', the scene adds only her own gag. A hedge between you; her mane
## peeks over it; she rises just far enough to whisper "Um... hi."; she ducks straight back
## down; then peeks out again with the smallest smile, and steps round it.
## Show reference: Fluttershy hiding behind her mane / bushes (S1 "The Ticket Master", "Dragonshy").
## Take 5 (owner, take 4: tail in the floor, hair whipping, a pivoting turn, "can be more
## epic"): a wider hedge and a shallower hide, a slower duck, a flock of birds bursting out of
## the hedge as she ducks, bunnies popping up at her smile, and she walks out on one smooth
## curve with butterflies about her: her animals are her power.

const FlyPath := preload("res://encounters/flight_path.gd")
const Critters := preload("res://encounters/critters.gd")


## Her lower lashes stick straight out under her eyes like whiskers (owner, take 4: "her
## eyelashes are weird"): the lash surface, lash-coloured, drops everything below her eye line.
static func _trim_lashes(actor: Node3D) -> void:
	var sk := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ys: Array[float] = []
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower()
		if "eye" in bn and not "lid" in bn and not "brow" in bn and not "lash" in bn:
			ys.append(sk.get_bone_global_rest(i).origin.y)
	if ys.is_empty():
		return
	var eye_y: float = ys.reduce(func(a, b): return a + b) / ys.size()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 lash : source_color;
uniform float cut_y;
varying float my;
void vertex() { my = VERTEX.y; }
void fragment() { if (my < cut_y) { discard; } ALBEDO = lash; }
"""
	for node: Node in actor.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			# Her rig keeps its lashes in their own mesh, "FS_Eyelashes" (Base_Black is her lid
			# line: f22 cut that too); Source-family rigs in an "eyelashes" surface.
			var rn := src.resource_name.to_lower() if src != null else ""
			if "lash" in rn or "lash" in String(mi.name).to_lower():
				var m := ShaderMaterial.new()
				m.shader = sh
				m.set_shader_parameter(&"lash", ToonStyler.LASH_COLOR)
				# Model space is the skeleton's here (the rig is not offset under its mesh).
				# The lower set is the bottom of the lash mesh: cut a fifth of the way up it (the
				# eye bones sit higher than the eye on this rig: f22).
				var bb := mi.get_aabb()
				m.set_shader_parameter(&"cut_y", bb.position.y + bb.size.y * 0.2 if "lash" in String(mi.name).to_lower() else eye_y - 0.01)
				mi.set_surface_override_material(i, m)


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	# Cameras on her open side: her mane falls over the other side of her face (take 5 saw
	# only mane), so the line's camera side is the one to her left as she faces you.
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	var st := Staging.make(ranch, player, &"fluttershy", spot, you_dir, 4.2, Vector3(yd.z, 0, -yd.x))
	var fl := st.actor
	var world := st.world
	var fx: Array = []
	# The hedge: between you, just in front of her, so from your side it hides all of her
	# but the top of her mane while she crouches.
	var hedge_at := st.on_ground(st.at + st.to_you * 0.75)
	# A show hedge: soft clumps of leaf green, 2.2 m across and 1.2 m high, toon-shaded like
	# the world (the pack's bush was 0.37 m, teal and spiky).
	var hedge := Node3D.new()
	hedge.name = "Hedge"
	world.add_child(hedge)
	hedge.global_position = hedge_at
	hedge.rotation.y = atan2(-st.to_you.x, -st.to_you.z)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.42, 0.72, 0.33)
	leaf.roughness = 1.0
	var clumps := [[-0.75, 0.5, 0.0, 0.55], [0.0, 0.62, 0.05, 0.68], [0.75, 0.5, 0.0, 0.55],
		[-0.38, 0.95, -0.05, 0.42], [0.4, 0.98, -0.02, 0.44], [0.0, 0.35, 0.25, 0.5],
		[-1.0, 0.32, 0.1, 0.38], [1.0, 0.32, 0.1, 0.38]]
	for c: Array in clumps:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(c[3])
		sm.height = float(c[3]) * 1.7
		sm.radial_segments = 24
		sm.rings = 12
		mi.mesh = sm
		mi.material_override = leaf
		hedge.add_child(mi)
		mi.position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	ToonStyler.style(hedge, &"prop", {})
	# Wider and a touch taller (take 4: her tail showed past its end, sunk into the grass).
	hedge.scale = Vector3(1.4, 1.1, 1.25)
	_trim_lashes(fl)
	# Crouched down behind it: how far she sinks to hide (the hedge hides her legs below).
	# Shallower than take 4's -0.75, which put her mane and tail through the floor.
	const HIDE := -0.5
	const PEEK := 0.05
	# The second peek comes up further, so her smile clears the hedge (r5: it hid her mouth).
	const PEEK2 := 0.19
	fl.body.position.y = HIDE
	fl.express(&"shy", 0.0)
	fl.acting.talk_size = 0.35
	var rustle := func(amount: float) -> void:
		var tw := hedge.create_tween()
		var s0 := hedge.scale
		tw.tween_property(hedge, "scale", s0 * Vector3(1.0 + amount, 1.0 - amount * 0.6, 1.0 + amount), 0.08)
		tw.tween_property(hedge, "scale", s0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var rise := func(to_y: float, secs: float) -> void:
		fl.create_tween().tween_property(fl.body, "position:y", to_y, secs) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Her face once she peeks (measured at the peek height, not crouched).
	fl.body.position.y = PEEK
	# Wide of her eye-line (55 and 45 degrees), so you stay out of the frame's edge.
	# Her rig family is bigger than Derpy's and Maud's (eyes 0.38 m apart in the raw rig):
	# the close-ups stand further back than the blocks' defaults.
	var peek_close := st.close(4.6, "fluttershy/1", "Um... hi.", 1.9, 40.0, 3.9, 34.0)
	fl.body.position.y = PEEK2
	# The other side of her eye-line from the first, so it is not the same frame again (r5).
	var again_close := st.close(3.6, "", "", 0.0, 12.0, 3.3, 30.0)
	fl.body.position.y = HIDE
	var shots := [
		# 1. The place: a hedge, a little too pink on top. You, waiting.
		# (From behind you, not side-on: side-on the hedge is end-on and hides nothing.)
		# (Wide of your shoulder: r5 had your mane across a third of the frame.)
		{"from": st.talk + st.to_you * 1.2 + st.cam_side * 3.4 + Vector3(0, 1.7, 0),
			"to": st.talk + st.to_you * 1.5 + st.cam_side * 3.1 + Vector3(0, 1.6, 0),
			"look": hedge_at + Vector3(0, 0.75, 0), "time": 3.2, "fov": 36.0, "ease": "linear"},
		# 2. Insert on the hedge top: the pink tuft quivers, then her eyes come up over it.
		st.insert(2.6, hedge_at + Vector3(0, 1.0, 0), 1.6, 0.35, 32.0),
		# 3. Close: she has risen just enough. A beat. "Um... hi." Then gone: straight back down.
		peek_close,
		# 4. The hedge again, from your shoulder. It rustles. Nothing. Then she peeks out again.
		st.ots(2.4),
		# 5. Close, tighter: the smallest smile.
		again_close,
		# 6. She steps round the hedge to you. The two of you.
		st.two_shot(5.0),
	]
	shots[1]["call"] = func() -> void:
		var tw := fl.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(func() -> void: rustle.call(0.04))
		tw.tween_interval(0.6)
		tw.tween_callback(func() -> void: rustle.call(0.03))
	# She rises in the close-up itself: each peek is one shot, not a rise and then a cut to
	# the same thing (r5: every peek was shown twice).
	shots[2]["call"] = Staging.both(shots[2]["call"], func() -> void:
		fl.body.position.y = HIDE + 0.3
		rise.call(PEEK, 0.8)
		fl.acting.gaze(Vector2(0.0, -0.05))
		var tw := fl.create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func() -> void: fl.acting.gaze(Vector2.ZERO))
		# After the line: eyes wide, then down behind the hedge, fast.
		tw.tween_interval(2.3)
		tw.tween_callback(func() -> void: fl.express(&"gasp", 0.06))
		tw.tween_interval(0.25)
		tw.tween_callback(func() -> void:
			rustle.call(0.1)
			# Slower than take 4's 0.18 s, which whipped her mane about.
			rise.call(HIDE, 0.32)
			# And the hedge explodes with birds: everyone else she was hiding with.
			Critters.burst_birds(world, hedge_at + Vector3(0, 1.0, 0), -st.to_you, 14, 2.6)
			SceneSound.play(world, &"chirps")
			SceneSound.play(world, &"letters_flutter", 2.0, 1.5)))
	shots[3]["call"] = func() -> void:
		fl.body.position.y = HIDE
		fl.express(&"shy", 0.0)
		var tw := fl.create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(func() -> void: rustle.call(0.05))
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void: rustle.call(0.03))
	shots[4]["call"] = func() -> void:
		fl.body.position.y = HIDE + 0.35
		fl.express(&"shy", 0.0)
		rise.call(PEEK2, 0.9)
		var tw := fl.create_tween()
		tw.tween_interval(1.1)
		tw.tween_callback(func() -> void: fl.express(&"happy", 0.6))
		# Then a bunny pops up either side of her, ears last.
		var fpt := fl.face_point()
		var side := st.to_you.cross(Vector3.UP).normalized()
		for k in 2:
			var b: Node3D = Critters.bunny()
			world.add_child(b)
			fx.append(b)
			var sgn := -1.0 if k == 0 else 1.0
			var top := Vector3(fpt.x, hedge_at.y + 1.22, fpt.z) + side * sgn * 0.62 + st.to_you * 0.35
			b.global_position = top - Vector3(0, 0.5, 0)
			b.look_at(b.global_position + st.to_you, Vector3.UP)
			var bt: Tween = b.create_tween()
			bt.tween_interval(1.5 + 0.22 * k)
			bt.tween_callback(func() -> void: SceneSound.play(world, &"chirps", -8.0, 0.7))
			bt.tween_property(b, "global_position", top, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shots[5]["call"] = func() -> void:
		fl.body.position.y = 0.0
		fl.express(&"happy", 0.0)
		# Out from behind it, to your side of the hedge, a few small steps.
		# From just past the hedge's end (it runs 1.4 m each side) round to your side of it.
		# Round the hedge's FAR end, so from the side-on camera she slips behind it and comes
		# out on your side of it (f13: round the near end she swung past the lens).
		var behind := st.on_ground(hedge_at - st.cam_side * 1.8 - st.to_you * 0.25)
		var round := st.on_ground(hedge_at - st.cam_side * 1.7 + st.to_you * 0.7)
		# Far enough out that her rear end clears the hedge once she turns to you (f10).
		# On the line between you, side-on to the camera, her rear clear of the hedge and her
		# nose clear of yours (r5: she ended nose to nose, her back to the camera).
		var front := st.on_ground(st.at + st.to_you * 2.15 - st.cam_side * 0.25)
		# From behind the hedge's end, so the whole walk round is in the shot (r5: it was
		# mostly over at the cut).
		fl.global_position = st.at
		fl.face(behind)
		fl.clip(&"walk", 0.1)
		# One smooth curve round the hedge's end (take 4: she pivoted on the spot at each
		# corner), with her butterflies about her.
		fx.append_array(Critters.orbit_butterflies(world, fl, 3, 1.55, 0.55))
		var tw := FlyPath.walk(fl, [st.at, behind, round, front], 3.5)
		tw.tween_callback(func() -> void: fl.clip(&"idle", 0.25))
		# Then she turns to you, eased (not snapped).
		var y0 := {"v": 0.0}
		tw.tween_callback(func() -> void: y0["v"] = fl.rotation.y)
		tw.tween_method(func(k: float) -> void:
			var d := st.talk - fl.global_position
			fl.rotation.y = lerp_angle(float(y0["v"]), atan2(-d.x, -d.z), k), 0.0, 1.0, 0.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await st.play(shots, [hedge])
	hedge.queue_free()
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()
	st.done()
