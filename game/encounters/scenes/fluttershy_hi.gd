class_name FluttershyHi
extends RefCounted
## FLUTTERSHY, "UM... HI." The morning after you found her in the deep Everfree with every animal in
## the valley (world/everfree_story.gd _find_her: "I'll be at my trees tomorrow. If it's quiet.").
## Rewritten 2026-12-24 (owner: "needs a lot of improvement"): it was the scene from before that story,
## a stranger's apology and long shots of a hedge. Now it follows on, about 28 s:
##   1. A hedge, far too full: ears, combs, a pig's behind, every one with its card on, all holding still.
##   2. Up comes her face in the middle of them, a bird on her head. "Um... hi." They all look at her.
##   3. She looks past you for the cart, one way, then the other; the whole hedge looks with her.
##   4. What they see: you, by yourself.
##   5. Out she comes, and the hedge after her in single file, on tiptoe. It was mostly animals.
##   6. Close and still: "Would you like to meet my bunnies? They're very friendly."
##   7. A cart's bell, far off. Every one of them, and she, is flat on the ground.
##   8. One ear comes up. "I counted. Three are still out." Which is her game (char_games/fluttershy.gd).
## HER FACE: her rig has no flexes (express() does nothing on her), so she acts with her head
## (visits/face_dials.gd), the size of her pupils, and two drawn brows, worried ones here.
## Show reference: Fluttershy behind her mane and in bushes (S1 "The Ticket Master", "Dragonshy").

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const FD := preload("res://encounters/visits/face_dials.gd")

const Z := Vector3.ZERO
## Her head, in Euler degrees on the bone: x nods it down, z tilts it.
const HIDING := {"DEF_Head": [Vector3(10, 0, 5), Z]}
const PEEKING := {"DEF_Head": [Vector3(4, 0, 7), Z]}
const OOPS := {"DEF_Head": [Vector3(12, 0, -5), Z], "DEF_Neck2": [Vector3(5, 0, 0), Z]}
const LOOKING := {"DEF_Head": [Vector3(-5, 0, 0), Z]}
const SWEET := {"DEF_Head": [Vector3(-3, 0, 13), Z]}
const FLAT := {"DEF_Head": [Vector3(10, 0, 4), Z]}
const LISTENING := {"DEF_Head": [Vector3(-4, 0, 9), Z]}
const BROW := Color(0.60, 0.36, 0.30)

## THE HEDGE, FULL. [what, along the hedge toward the camera side, how much of it is out of the
## top (0 ears only, 1 down to its chest), size, color]
const COCOA := Color(0.72, 0.46, 0.26)
const SLATE := Color(0.5, 0.52, 0.62)
const CREAM := Color(0.95, 0.86, 0.7)
const WHITE := Color(0.95, 0.95, 0.97)
const HIDERS := [
	[&"bunny", 0.66, 1.0, 1.45, SLATE],
	[&"bunny", -0.68, 0.85, 1.35, COCOA],
	[&"hen", -1.12, 0.75, 1.45, Color(0.97, 0.95, 0.9)],
	[&"bunny", 1.08, 0.0, 1.5, WHITE],
	[&"bunny", -1.5, 0.1, 1.5, CREAM],
	[&"hen", 1.62, 0.5, 1.4, Color(0.62, 0.36, 0.2)],
]
## Its heads of leaves (the model's `lumps`): center x, y, radius; each is 0.9 as high.
const CLUMPS := [[-1.02, 0.5, 0.65], [0.0, 0.62, 0.77], [1.02, 0.5, 0.65], [-0.52, 1.0, 0.49], [0.55, 1.03, 0.51]]
## She comes up this far over a standing pony's height, so that her mouth clears the leaves.
const PEEK := 0.2


## (_trim_lashes.) Her lower lashes stick straight out under her eyes like whiskers (owner, take 4: "her
## eyelashes are weird"): the lash surface, lash-coloured, drops everything below her eye line.
## The lower set is the bottom two fifths of the lash mesh.
const LASH_CUT := 0.42
static var _uppers := {}


## The lash mesh without its lower set.
static func _upper_lashes(mesh: Mesh) -> Mesh:
	if mesh.has_meta(&"uppers") or not mesh is ArrayMesh:
		return mesh
	if _uppers.has(mesh):
		return _uppers[mesh]
	var out := ArrayMesh.new()
	var bb := mesh.get_aabb()
	var cut := bb.position.y + bb.size.y * LASH_CUT
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			if (at[ix[t]].y + at[ix[t + 1]].y + at[ix[t + 2]].y) / 3.0 > cut:
				kept.append_array([ix[t], ix[t + 1], ix[t + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			(mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(i, mesh.surface_get_material(i))
	out.set_meta(&"uppers", true)
	_uppers[mesh] = out
	return out


## Her lower lashes off (used by world/everfree_story.gd, the bunny pyramid and her game too).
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
				# (By the model's own shape, not by where the lash is now: the shader sees her head
				# already turned, so a nod brought scraps of the lower set back on her cheeks.)
				if "lash" in String(mi.name).to_lower():
					mi.mesh = _upper_lashes(mi.mesh)
				m.set_shader_parameter(&"cut_y", -1000.0 if "lash" in String(mi.name).to_lower() else eye_y - 0.01)
				mi.set_surface_override_material(i, m)


## The top of the hedge at `x` along it.
static func _top(x: float) -> float:
	var best := 0.0
	for c: Array in CLUMPS:
		var r := float(c[2])
		var dx := (x - float(c[0])) / r
		if absf(dx) < 1.0:
			best = maxf(best, float(c[1]) + r * 0.9 * sqrt(1.0 - dx * dx))
	return best


## The card everypony, and everybunny, in the valley wears.
static func _tag(on: Node3D, at: Vector3, size: float, yaw := PI) -> void:
	var t := GameProps.make(&"house_tag")
	on.add_child(t)
	t.name = "Tag"
	t.scale = Vector3.ONE * size
	t.position = at
	t.rotation = Vector3(0.14, yaw, 0.06)


static func _critter(what: StringName, color: Color, size: float) -> Node3D:
	var n: Node3D
	match what:
		&"hen":
			n = Critters.chicken(color)
			_tag(n, Vector3(0, 0.31, -0.2), 0.28)
		&"pig":
			n = GameProps.make(&"aj_pig")
			# All there is to see of him is his behind, so that is where they put it.
			_tag(n, Vector3(0, 0.36, 0.5), 0.36, 0.0)
		_:
			n = Critters._model(Critters.BUNNY, "Bunny", &"bunny", {"fur": color})
			_tag(n, Vector3(0, 0.2, -0.17), 0.3)
	n.set_meta(&"size", size)
	n.scale = Vector3.ONE * size
	return n


static func _face_way(n: Node3D, d: Vector3) -> void:
	n.rotation.y = atan2(-d.x, -d.z)


## All of them turn to the yaw `to` gives for each, at the same moment.
static func _all_turn(them: Array[Node3D], to: Callable, secs: float) -> void:
	for n in them:
		if not is_instance_valid(n):
			continue
		var y0 := n.rotation.y
		var by := wrapf(float(to.call(n)) - y0, -PI, PI)
		n.create_tween().tween_property(n, "rotation:y", y0 + by, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Flat: belly to the grass, ears down its back.
static func _drop(n: Node3D) -> void:
	var s: float = n.get_meta(&"size", 1.0)
	n.create_tween().tween_property(n, "scale", Vector3(s * 1.14, s * 0.42, s * 1.14), 0.08)
	for e: String in ["EarL", "EarR"]:
		var ear := n.get_node_or_null(e) as Node3D
		if ear != null:
			ear.create_tween().tween_property(ear, "rotation:x", 1.35, 0.08)


## Two brows, the inner ends up. (face_dials.gd draws them for THE STARE, inner ends down: each
## takes the other's slant.)
static func _worried_brows(body: Node) -> Node3D:
	var at: Node3D = FD.brows(body, BROW)
	if at != null and at.get_child_count() == 2:
		var a := at.get_child(0) as Node3D
		var b := at.get_child(1) as Node3D
		var t := a.basis
		a.basis = b.basis
		b.basis = t
		for k: Node3D in [a, b]:
			k.scale = Vector3(1.0, 0.8, 1.0)
	return at


static func _snd(world: Node, path: String, db: float, pitch := 1.0) -> void:
	var file := "res://assets/audio/" + path
	if not ResourceLoader.exists(file):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(file)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	p.volume_db = db
	p.pitch_scale = pitch
	world.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func run(ranch: Node, player: Node3D, spot: Vector3, you_dir: Vector3) -> void:
	# Cameras on her open side: her mane falls over the other side of her face.
	var yd := Vector3(you_dir.x, 0, you_dir.z).normalized()
	var st := Staging.make(ranch, player, &"fluttershy", spot, you_dir, 5.0, Vector3(yd.z, 0, -yd.x))
	var fl := st.actor
	var world := st.world
	var u := st.to_you
	var c := st.cam_side
	var up := Vector3.UP
	var fx: Array[Node] = []
	_trim_lashes(fl)
	var fd: Node = FD.attach(fl.body)
	var brows := _worried_brows(fl.body)
	var worry := func(on: bool) -> void:
		if brows != null:
			brows.visible = on
	fl.acting.talk_size = 0.35
	var you_yaw := atan2(-u.x, -u.z)

	# THE HEDGE, just in front of her: from your side it hides all of her when she lies down.
	var hedge := GameProps.make(&"show_hedge")
	hedge.name = "Hedge"
	world.add_child(hedge)
	fx.append(hedge)
	var hedge_at := st.on_ground(st.at + u * 0.55)
	hedge.global_position = hedge_at
	hedge.rotation.y = you_yaw
	var in_hedge := func(x: float, y: float, z: float) -> Vector3:
		return hedge_at + c * x + u * z + up * y

	# WHO IS IN IT.
	var line: Array[Node3D] = []
	for h: Array in HIDERS:
		var n := _critter(h[0], h[4], float(h[3]))
		world.add_child(n)
		fx.append(n)
		line.append(n)
		# Down to its chest, or no more of it than the ears.
		var shown := lerpf(0.42, 0.17, float(h[2]))
		n.global_position = in_hedge.call(float(h[1]), _top(float(h[1])) - shown * float(h[3]), -0.1)
		n.rotation.y = you_yaw
	# Angel does not hide. He sits on top of it.
	var angel: Node3D = (load("res://encounters/visits/fluttershy_bunnies.gd") as GDScript).call("_angel")
	world.add_child(angel)
	fx.append(angel)
	angel.set_meta(&"size", 1.5)
	angel.scale = Vector3.ONE * 1.5
	_tag(angel, Vector3(0, 0.2, -0.17), 0.3)
	angel.global_position = in_hedge.call(-1.9, _top(-1.6) + 0.02, 0.05)
	angel.rotation.y = you_yaw
	# A pig, in as far as he will go.
	var pig := _critter(&"pig", Color.WHITE, 1.55)
	world.add_child(pig)
	fx.append(pig)
	pig.global_position = st.on_ground(in_hedge.call(1.72, 0.0, -0.12))
	_face_way(pig, -c)
	var birds: Array[Node3D] = []
	for col: Color in [Color(0.98, 0.82, 0.25), Color(0.35, 0.62, 0.95)]:
		var n := Critters.bird(col)
		world.add_child(n)
		fx.append(n)
		birds.append(n)
		n.set_meta(&"size", 1.8)
		n.scale = Vector3.ONE * 1.8
		n.rotation.y = you_yaw
	# (The brown hen has found somewhere better.)
	line[5].global_position = pig.global_position + up * 0.77 * 1.55 - c * 0.05
	# One rides the pig, the other her: it is on her head when she comes up.
	birds[0].global_position = pig.global_position + up * 0.79 * 1.55 + c * 0.48
	var on_her := BoneAttachment3D.new()
	var sk := fl.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	on_her.bone_name = "DEF_Head"
	sk.add_child(on_her)
	var all: Array[Node3D] = []
	all.append_array(line)
	all.append(angel)

	# Her face where she peeks, for the cameras.
	fl.clip(&"idle", 0.0)
	fl.anim.advance(0.0)
	fl.body.position.y = PEEK
	var face := fl.face_point()
	birds[1].global_position = face + up * 0.56 - u * 0.16
	birds[1].reparent(on_her, true)
	fl.body.position.y = 0.0
	fl.clip(&"lie", 0.0)
	fd.call("pose", HIDING, 0.0)
	birds[1].visible = false

	# THE WAY OUT: behind the hedge, round its far end, and up to you. All of it on the ground.
	var way := Curve3D.new()
	way.bake_interval = 0.1
	var mark := st.at + u * 2.2 - c * 0.3
	for p: Array in [[hedge_at + c * 0.9 - u * 0.95, -c * 0.7], [hedge_at - c * 2.0 - u * 0.95, -c * 0.7],
			[hedge_at - c * 2.6 + u * 0.2, u * 0.6], [hedge_at - c * 1.7 + u * 1.45, (c + u * 0.3).normalized() * 0.7],
			[mark, (c + u * 0.25).normalized() * 0.6]]:
		way.add_point(p[0], -(p[1] as Vector3), p[1])
	var whole := way.get_baked_length()
	var put := func(n: Node3D, s: float, lift: float) -> void:
		var p := way.sample_baked(clampf(s, 0.0, whole))
		var q := way.sample_baked(clampf(s + 0.15, 0.0, whole))
		n.global_position = st.on_ground(p) + up * lift
		if (q - p).length() > 0.02:
			_face_way(n, q - p)

	var shots := [
		# 1. The hedge. Nobody here.
		{"from": st._cam(st.at + u * 5.6 + c * 1.5 + up * 1.6), "to": st._cam(st.at + u * 5.1 + c * 1.3 + up * 1.55),
			"look": hedge_at + c * 0.35 + up * 0.92, "time": 3.0, "fov": 42.0, "ease": "linear",
			"call": func() -> void:
				# One ear is not as good at this as the others.
				var ear := line[3].get_node_or_null(^"EarL") as Node3D
				if ear != null:
					var tw := ear.create_tween()
					tw.tween_interval(1.1)
					tw.tween_property(ear, "rotation:x", 0.7, 0.09)
					tw.tween_property(ear, "rotation:x", 0.0, 0.16)
				var tail := pig.get_node_or_null(^"Tail") as Node3D
				if tail != null:
					var t2 := tail.create_tween()
					t2.tween_interval(1.8)
					for k in 3:
						t2.tween_property(tail, "rotation:z", 0.5, 0.07)
						t2.tween_property(tail, "rotation:z", -0.5, 0.09)
					t2.tween_property(tail, "rotation:z", 0.0, 0.08)},
		# 2. Up she comes.
		{"from": st._cam(face + (u * cos(0.42) + c * sin(0.42)) * 3.8), "look": face + up * 0.12,
			"time": 4.0, "fov": 30.0, "ease": "hold", "dof": "look",
			"call": func() -> void:
				worry.call(true)
				FD.iris(fl.body, 0.8)
				birds[1].visible = true
				fl.clip(&"idle", 0.7)
				fl.create_tween().tween_property(fl.body, "position:y", PEEK, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				var tw := fl.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func() -> void: fd.call("pose", PEEKING, 0.6))
				tw.tween_interval(0.7)
				tw.tween_callback(func() -> void: fl.speak("fluttershy/1", "Um... hi.", st.cin))
				# They were all being so quiet.
				tw.tween_interval(1.75)
				tw.tween_callback(func() -> void:
					_all_turn(all, func(n: Node3D) -> float:
						var d := face - n.global_position
						return atan2(-d.x, -d.z), 0.14)
					SceneSound.play(world, &"pop_up", -12.0, 0.8))
				tw.tween_interval(0.35)
				tw.tween_callback(func() -> void: fd.call("pose", OOPS, 0.25))},
		# 3. Is there a cart? (From between the two of you: any further back and you are in the way.)
		{"from": st._cam(face + (u * cos(0.12) + c * sin(0.12)) * 3.4 + up * 0.15), "look": face - up * 0.04,
			"time": 3.7, "fov": 47.0, "ease": "hold",
			"call": func() -> void:
				fd.call("pose", LOOKING, 0.2)
				var tw := fl.create_tween()
				for a: Array in [[0.0, 0.5, 0.0], [0.5, 0.75, 1.0], [-0.5, 0.85, 0.94], [0.0, 0.3, 0.0]]:
					tw.tween_callback(func() -> void:
						_all_turn(all, func(_n: Node3D) -> float: return you_yaw + float(a[0]) * 1.5, 0.12)
						fl.create_tween().tween_property(fl, "rotation:y", you_yaw + float(a[0]) * 0.75, 0.16).set_trans(Tween.TRANS_SINE)
						if float(a[2]) > 0.0:
							_snd(world, "scenes/strays/pat.wav", -10.0, float(a[2])))
					tw.tween_interval(float(a[1]))
				tw.tween_callback(func() -> void: fl.speak("", "Is it only you?", st.cin))},
		# 4. It is.
		{"from": st._cam(st.at - u * 0.75 + c * 1.45 + up * 1.8), "to": st._cam(st.at - u * 0.6 + c * 1.4 + up * 1.78),
			"cuts": true, "look": st.talk + up * 1.0, "time": 1.7, "fov": 38.0, "ease": "linear",
			# (The brown hen's back would be a third of the picture.)
			"call": func() -> void:
				if is_instance_valid(line[5]):
					line[5].visible = false},
		# 5. Then everybody can come out.
		{"from": st._cam(st.on_ground(st.at + u * 5.0 + c * 3.9) + up * 1.5), "to": st._cam(st.on_ground(st.at + u * 4.8 + c * 3.8) + up * 1.45),
			"look": st.on_ground(st.at + u * 1.4 - c * 0.75) + up * 0.7, "time": 4.8, "fov": 40.0, "ease": "linear",
			"call": func() -> void:
				worry.call(false)
				FD.iris(fl.body, 1.0)
				fd.call("pose", {}, 0.0)
				fl.body.position.y = 0.0
				fl.clip(&"walk", 0.0)
				if is_instance_valid(line[5]):
					line[5].visible = true
				hedge.scale = Vector3(0.96, 0.86, 0.96)
				var order: Array[Node3D] = [angel]
				order.append_array(line)
				var from := 3.05
				var steps := {"n": -1}
				var go := func(k: float) -> void:
					var s := lerpf(from, whole, k)
					put.call(fl, s, 0.0)
					for i in order.size():
						var n := order[i]
						if not is_instance_valid(n):
							continue
						var si := s - 1.15 - 0.62 * i
						n.visible = si > 0.05
						var hen := i == 3 or i == 6
						put.call(n, si, 0.0 if hen else absf(sin(si * PI / 0.5)) * 0.12)
					# On tiptoe: one small note a step.
					var step := int((s - from) / 0.5)
					if step != int(steps.n):
						steps.n = step
						_snd(world, "scenes/visits/bunny_hop.wav", -14.0, [1.0, 1.26, 1.5, 1.26][step % 4])
				go.call(0.0)
				var tw := fl.create_tween()
				tw.tween_method(go, 0.0, 1.0, 3.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func() -> void:
					fl.clip(&"idle", 0.25)
					_all_turn([fl], func(_n: Node3D) -> float:
						var d := st.talk - fl.global_position
						return atan2(-d.x, -d.z), 0.5)
					_all_turn(order, func(n: Node3D) -> float:
						var e := st.talk - n.global_position
						return atan2(-e.x, -e.z), 0.2))
				# The pig backs out of his end, and there was not much else to that hedge.
				birds[0].reparent(pig, true)
				var p0 := pig.global_position
				var p1 := st.on_ground(p0 + c * 0.75)
				var pt := pig.create_tween()
				pt.tween_interval(1.5)
				pt.tween_callback(func() -> void: _snd(world, "scenes/visits/scramble.wav", -12.0, 0.7))
				pt.tween_method(func(k: float) -> void:
					pig.global_position = p0.lerp(p1, k) + up * absf(sin(k * PI * 4.0)) * 0.05, 0.0, 1.0, 0.9)
				pt.tween_callback(func() -> void:
					hedge.create_tween().tween_property(hedge, "scale", Vector3(0.8, 0.62, 0.85), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					_snd(world, "scenes/visits/pomf.wav", -10.0, 0.9))
				pt.tween_property(pig, "rotation:y", pig.rotation.y + wrapf(you_yaw - pig.rotation.y, -PI, PI), 0.45).set_trans(Tween.TRANS_SINE)},
		# 6. Her.
		{"setup": func() -> Dictionary:
				var f := fl.face_point()
				var d := ((st.talk - fl.global_position) * Vector3(1, 0, 1)).normalized()
				var off := d * cos(0.88) + c * sin(0.88)
				return {"from": f + off * 2.75 - up * 0.03, "to": f + off * 2.5 - up * 0.03, "look": f + c * 0.1 + up * 0.02},
			"time": 4.5, "fov": 29.0, "ease": "linear", "dof": "look",
			"call": func() -> void:
				_face_way(fl, (st.talk - fl.global_position).normalized() + c * 0.35)
				fl.clip(&"idle", 0.0)
				fd.call("pose", {}, 0.0)
				var tw := fl.create_tween()
				tw.tween_interval(0.25)
				tw.tween_callback(func() -> void: fd.call("pose", SWEET, 0.6))
				tw.tween_interval(0.35)
				tw.tween_callback(func() -> void:
					fl.speak("fluttershy/3", "Would you like to meet my bunnies? They're very friendly.", st.cin))},
		# 7. A bell.
		{"from": st._cam(st.on_ground(st.at + u * 2.7 + c * 5.2) + up * 2.3), "look": st.on_ground(st.at + u * 2.35 - c * 0.4) + up * 0.6,
			"time": 2.9, "fov": 45.0, "ease": "hold",
			"call": func() -> void:
				var tw := fl.create_tween()
				tw.tween_interval(0.55)
				tw.tween_callback(func() -> void: _snd(world, "scenes/strays/jingle.wav", -13.0, 0.72))
				tw.tween_interval(0.45)
				tw.tween_callback(func() -> void:
					for n: Node3D in all + [pig]:
						_drop(n)
					fl.clip(&"lie", 0.12)
					fd.call("pose", FLAT, 0.12)
					worry.call(true)
					FD.iris(fl.body, 0.7)
					_snd(world, "scenes/visits/pomf.wav", -7.0, 0.8))},
		# 8. One ear.
		{"setup": func() -> Dictionary:
				var f := fl.face_point()
				var d := ((st.talk - fl.global_position) * Vector3(1, 0, 1)).normalized()
				# He was next to her; for this he is where you can see him.
				angel.global_position = st.on_ground(fl.global_position + d * 0.62 + c * 0.62)
				_face_way(angel, d + c * 0.5)
				var mid := f.lerp(angel.global_position + up * 0.35, 0.42)
				return {"from": mid + (d * cos(0.95) + c * sin(0.95)) * 3.4 + up * 0.15, "look": mid - up * 0.1},
			"time": 4.2, "fov": 32.0, "ease": "hold", "dof": "look",
			"call": func() -> void:
				var ear := angel.get_node_or_null(^"EarL") as Node3D
				if ear != null:
					# (Stood up as tall as it was: the rest of him is still flat.)
					var tw := ear.create_tween()
					tw.tween_interval(1.0)
					tw.tween_property(ear, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw.parallel().tween_property(ear, "scale:y", 2.1, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw.tween_callback(func() -> void: _snd(world, "scenes/visits/bunny_hop.wav", -10.0, 1.5))
				var t2 := fl.create_tween()
				t2.tween_interval(1.7)
				t2.tween_callback(func() -> void:
					fd.call("pose", LISTENING, 0.4)
					fl.speak("", "I counted. Three are still out.", st.cin))},
	]
	# What hangs beside the lens in 3, not only what is on the line (a tree's crown, black from inside).
	var keep: Array = [fl, player]
	keep.append_array(fx)
	var aside: Array = []
	for side: float in [-2.0, -1.0, 1.0, 2.0]:
		aside.append_array(StageActor.clear_view(world, [shots[2]["from"]], face + c * side, keep, 0.3, 14.0))
	await st.play(shots, fx)
	StageActor.restore_set(aside)
	for n: Node in fx:
		if is_instance_valid(n):
			n.queue_free()
	st.done()
