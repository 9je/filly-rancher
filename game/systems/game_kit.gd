extends RefCounted
## WHAT THE BIG PONY GAMES SHARE (char_games/, 2026-12-25): something worn on a bone, a rope between two mouths, and a
## pegasus who flies in the middle of her own game.

const GameProps := preload("res://world/game_props.gd")
const WingOpen := preload("res://encounters/wing_open.gd")
const FlyPose := preload("res://encounters/fly_pose.gd")
## Where straw is on the props' palette: a rope is one more prop, and nothing new is compiled for it.
const STRAW := Vector2(0.46875, 0.3125)


static func skeleton_of(who: Node3D) -> Skeleton3D:
	var all := who.find_children("*", "Skeleton3D", true, false)
	return all[0] as Skeleton3D if not all.is_empty() else null


## How she stands: her hooves, and the way her body (not her root) is turned.
static func frame_of(who: Node3D) -> Transform3D:
	var v: Node3D = who.get(&"visuals") as Node3D
	return (v if v != null else who).global_transform.orthonormalized()


## `n` on her, `at` in her own frame (she faces -z), and from then on it goes where the first of `bones` she has goes.
static func pin(who: Node3D, n: Node3D, at: Transform3D, bones: Array) -> void:
	var sk := skeleton_of(who)
	var stand := frame_of(who) * at
	if n.get_parent() == null:
		who.add_child(n)
	n.global_transform = stand
	if sk == null:
		return
	for b: String in bones:
		if sk.find_bone(b) >= 0:
			var hold := BoneAttachment3D.new()
			hold.set_meta(&"kit_pin", true)
			sk.add_child(hold)
			hold.bone_name = b
			# (Against the bone as it rests, not as it happens to be: she may be looking round at that moment. Pin it while she
			# stands on her four hooves.)
			var rest := sk.global_transform * sk.get_bone_global_rest(sk.find_bone(b))
			n.get_parent().remove_child(n)
			hold.add_child(n)
			n.transform = rest.affine_inverse() * stand
			return


## Off again, with what held it.
static func unpin(n: Node3D) -> void:
	if n == null or not is_instance_valid(n):
		return
	var p := n.get_parent()
	if p is BoneAttachment3D:
		p.queue_free()
	else:
		n.queue_free()


## Between her teeth.
static func mouth(who: Node3D) -> Vector3:
	return frame_of(who) * Vector3(0, 1.19, -0.74)


static func rope(on: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ArrayMesh.new()
	m.material_override = GameProps.palette()
	m.top_level = true
	on.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	return m


static func no_rope(m: MeshInstance3D) -> void:
	if m != null and is_instance_valid(m):
		(m.mesh as ArrayMesh).clear_surfaces()


## Along `pts`, twisted like one.
static func draw_rope(m: MeshInstance3D, pts: PackedVector3Array, thick := 0.05) -> void:
	var am := m.mesh as ArrayMesh
	am.clear_surfaces()
	if pts.size() < 2 or pts[0].distance_to(pts[-1]) < 0.05:
		return
	const AROUND := 7
	const RING := AROUND + 1
	# (In one go, not a corner at a time: 3 to 10 ms of every frame of a tug of war, 2026-12-31.)
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var uv := PackedVector2Array()
	at.resize(pts.size() * RING)
	out.resize(at.size())
	uv.resize(at.size())
	uv.fill(STRAW)
	for i in pts.size():
		var way := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.UP)
		side = Vector3.RIGHT if side.length() < 0.05 else side.normalized()
		var up := side.cross(way)
		for k in RING:
			var a := TAU * k / AROUND + i * 0.7
			var n := side * cos(a) + up * sin(a)
			at[i * RING + k] = pts[i] + n * (1.0 + 0.28 * float(k % 2)) * thick
			out[i * RING + k] = n
	if not _rope_order.has(pts.size()):
		var order := PackedInt32Array()
		for i in pts.size() - 1:
			for k in AROUND:
				var p := i * RING + k
				order.append_array(PackedInt32Array([p, p + RING + 1, p + RING, p, p + 1, p + RING + 1]))
		_rope_order[pts.size()] = order
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_NORMAL] = out
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_INDEX] = _rope_order[pts.size()]
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)


static var _rope_order := {}


## From a to b, `sag` in the middle, humming when it strains.
static func slack(a: Vector3, b: Vector3, sag: float, hum := 0.0, at := 0.0, n := 14) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		var u := float(i) / n
		out.append(a.lerp(b, u) + Vector3(0, sin(u * PI) * (hum * sin(at * 60.0 + u * 9.0) - sag), 0))
	return out


## WINGS OUT AND HOOVES TUCKED, on somepony whose own legs carry her the rest of the time. `up` 0 folds them again.
class Flight extends RefCounted:
	var who: Node3D
	var wings: SkeletonModifier3D
	var pose: SkeletonModifier3D
	var body: Node3D
	var _held := false

	## `winged` false: somepony without any, who is only to be put where she is wanted.
	func _init(pony: Node3D, winged := true) -> void:
		who = pony
		var all := pony.find_children("*", "Skeleton3D", true, false)
		var sk := all[0] as Skeleton3D if not all.is_empty() else null
		if sk == null or not winged:
			return
		body = sk.get_parent() as Node3D
		wings = WingOpen.attach(sk)
		pose = FlyPose.attach(sk)
		wings.active = false
		pose.active = false

	func up(spread: float, legs: float, rate := 3.4) -> void:
		if wings == null or not is_instance_valid(wings):
			return
		wings.active = spread > 0.01
		pose.active = legs > 0.01
		PonyWings.set_spread(body, spread > 0.01)
		wings.influence = spread
		pose.influence = legs
		wings.rate = rate

	## HER OWN LEGS OFF: from now on she is where put() puts her, till let_go().
	func hold(clip := &"idle") -> void:
		if not _held:
			_held = true
			who.set(&"posed", true)
			who.set(&"velocity", Vector3.ZERO)
		if who.has_method("_play"):
			who.call("_play", clip)

	func put(at: Vector3, yaw: float, tip := 0.0, roll := 0.0) -> void:
		who.global_position = at
		var v: Node3D = who.get(&"visuals") as Node3D
		if v != null:
			v.rotation = Vector3(tip, yaw, roll)
			who.set(&"_visual_yaw", yaw)

	func let_go(ground_y := NAN) -> void:
		if not _held or not is_instance_valid(who):
			return
		_held = false
		var v: Node3D = who.get(&"visuals") as Node3D
		if v != null:
			v.rotation = Vector3(0, v.rotation.y, 0)
		if not is_nan(ground_y):
			who.global_position.y = ground_y + 0.03
		who.set(&"velocity", Vector3.ZERO)
		who.set(&"posed", false)

	func done() -> void:
		if not is_instance_valid(who):
			return
		up(0.0, 0.0)
		let_go()
		for m: Variant in [wings, pose]:
			if m != null and is_instance_valid(m):
				(m as Node).queue_free()
		wings = null
		pose = null
