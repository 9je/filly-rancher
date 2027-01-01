extends Node3D
## THE DEEP EVERFREE (docs/AREA_EVERFREE.md): the first new area, and the pattern for the rest.
##
## IT IS NOT A LEVEL YOU LOAD. The valley's south bank has a root mouth; you walk in, it is black for
## a few steps, you walk out in here. There are two copies of the one tunnel, HERE and in the valley,
## turned the same way: at the middle of its S, where neither mouth can be seen, the player and the
## lens are moved from one to the other by the same vector (AWAY). Nothing on the screen changes.
##
## THE GROUND is made here (h()): a gully that winds from the tunnel to a bog, a gorge, and the hill
## the castle stands on. rnl_world.surface_at() asks this node for anything past PAST_X, so all that
## seats things on the ground works in here too.

const ReaderScript := preload("res://systems/reader.gd")
const SolidBook := preload("res://systems/solid_book.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const StoryScript := preload("res://world/everfree_story.gd")

## The valley mouth's foot, and how far from the valley's tunnel this one is.
const MOUTH := Vector3(86.0, 2.12, 108.0)
const AWAY := Vector3(900.0, 0.0, 0.0)
const PAST_X := 500.0
## tools/blender_props/props_everfree.py TUNNEL.
const TUNNEL: Array[Vector2] = [Vector2(0, 0), Vector2(0, 5), Vector2(1.2, 9), Vector2(5, 12.2), Vector2(8, 14),
	Vector2(11, 15.8), Vector2(14.8, 19), Vector2(16, 23), Vector2(16, 28)]
const TMID := Vector2(8, 14)
## The way along the tunnel at its middle.
const TWAY := Vector2(0.857, 0.514)
## It climbs with the valley's own ground.
const CLIMB := 0.036

## The way through, from the tunnel's end: x, z, half the floor's width.
const WAY: Array[Vector3] = [Vector3(0, -2, 3.0), Vector3(0, 6, 4.0), Vector3(3, 16, 6.0), Vector3(-5, 30, 7.0), Vector3(-5, 46, 6.0),
	Vector3(7, 60, 6.0), Vector3(10, 77, 12.0), Vector3(3, 94, 6.0), Vector3(-2, 106, 8.0), Vector3(-2, 134, 9.0),
	Vector3(-2, 150, 15.0), Vector3(-2, 172, 15.0)]
const BOG := Vector3(10, 77, 9.0)
## Kept clear of ferns and caps, x, z and how far round: where the manticore sits and where the mirror pool was (everfree_meets.gd).
const CLEARINGS: Array[Vector3] = [Vector3(-2.2, 83.0, 5.6), Vector3(9.6, 16.0, 4.6)]
const BOG_WATER := -0.55
const GORGE := Vector2(111.0, 130.0)
const GORGE_DEEP := 24.0
const BRIDGE_X := -2.0
const SIZE := Rect2(-44.0, -10.0, 88.0, 206.0)
const STEP := 1.5

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
## 0 in the valley, 1 in the wood.
var inside := false
## A scene can put the lights down (0 to 1), and the hall's own moonlight with them.
var gloom := 0.0:
	set(v):
		gloom = v
		if hall_light != null:
			hall_light.light_energy = 1.5 * (1.0 - v)
var hall_light: OmniLight3D
## Who is in it, and why (world/everfree_story.gd).
var story: Node3D
var o := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _built := false
var _root: Node3D
var _plug: MeshInstance3D
## The earth over each tunnel: only for those outside it.
var _outs: Array[Node3D] = []
var _plug_mat: StandardMaterial3D
var _last_look := Vector2(-1, -1)


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "DeepEverfree"
	ranch = ranch_
	player = player_
	rnl = rnl_
	_noise.seed = 7
	_noise.frequency = 0.09
	o = MOUTH + AWAY + Vector3(16, 28 * CLIMB, 28)
	rnl.set("beyond", self)
	_stand_mouth(MOUTH, 0.0, self)
	_stand_tunnel(MOUTH, self)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)
	# The valley's painted hill stands across the tunnel 9 m in. From outside you see only the dark
	# in front of it; by the time that has cleared, the hill is not drawn (_look()).
	_plug = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(5.0, 5.0)
	_plug.mesh = q
	_plug_mat = StandardMaterial3D.new()
	_plug_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_plug_mat.albedo_color = Color(0.015, 0.02, 0.03)
	_plug_mat.disable_fog = true
	_plug_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_plug_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_plug.material_override = _plug_mat
	_plug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plug)
	_plug.global_position = MOUTH + Vector3(1.0, 2.0, 7.4)


# --- the ground -----------------------------------------------------------------------------

## Distance to the way, and half the floor's width there.
static func way_at(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var best := Vector2(1e9, 5.0)
	for i in WAY.size() - 1:
		var a := Vector2(WAY[i].x, WAY[i].y)
		var ab := Vector2(WAY[i + 1].x, WAY[i + 1].y) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		var w := lerpf(WAY[i].z, WAY[i + 1].z, t)
		if d - w < best.x - best.y:
			best = Vector2(d, w)
	return best


## Local ground height.
func h(x: float, z: float) -> float:
	var w := way_at(x, z)
	var out := w.x - w.y
	var y := _noise.get_noise_2d(x, z) * 0.28 * smoothstep(3.0, 8.0, z)
	if out > 0.0:
		var k := clampf(out / 7.0, 0.0, 1.0)
		y += 13.0 * k * k * (3.0 - 2.0 * k) + maxf(0.0, out - 7.0) * 0.12 + _noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 1.4 * k
	var b := Vector2(x - BOG.x, z - BOG.y).length()
	y -= 1.05 * (1.0 - smoothstep(BOG.z - 3.0, BOG.z + 2.2, b))
	# The castle's hill, a little over the far edge.
	y += 1.2 * smoothstep(134.0, 142.0, z)
	var g := smoothstep(GORGE.x - 1.0, GORGE.x + 3.0, z) * (1.0 - smoothstep(GORGE.y - 3.0, GORGE.y + 1.0, z))
	# It closes at both ends, out of the way: open, the end of the ground showed.
	g *= 1.0 - smoothstep(24.0, 38.0, absf(x - BRIDGE_X))
	return lerpf(y, -GORGE_DEEP, g)


## What rnl_world asks: the ground at a place in the world.
func ground(x: float, z: float) -> float:
	if z < o.z:
		return MOUTH.y + clampf(z - MOUTH.z, 0.0, 28.0) * CLIMB
	return o.y + h(x - o.x, z - o.z)


func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(o.x + x, o.y + h(x, z) + up, o.z + z)


func _toon(c: Color, rough := 0.0) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])


## The ground's sums, about a quarter second of them, on a worker while she is still on the road.
var _sums: Array = []
var _sums_task := -1
func _sum_ground() -> void:
	var nx := int(SIZE.size.x / STEP) + 1
	var nz := int(SIZE.size.y / STEP) + 1
	var vs := PackedVector3Array()
	vs.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := SIZE.position.x + i * STEP
			var z := SIZE.position.y + j * STEP
			vs[j * nx + i] = Vector3(x, h(x, z), z)
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	for j in nz:
		for i in nx:
			var l := vs[j * nx + maxi(i - 1, 0)]
			var r := vs[j * nx + mini(i + 1, nx - 1)]
			var u := vs[maxi(j - 1, 0) * nx + i]
			var d := vs[mini(j + 1, nz - 1) * nx + i]
			ns[j * nx + i] = (d - u).cross(r - l).normalized()
	# 0 moss, 1 the trodden way, 2 bank, 3 rock, 4 the bog's bed.
	var kinds := 5
	var idx: Array[PackedInt32Array] = []
	for k in kinds:
		idx.append(PackedInt32Array())
	var faces := PackedVector3Array()
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			for t: Array in [[a, a + 1, a + nx], [a + 1, a + nx + 1, a + nx]]:
				var c: Vector3 = (vs[t[0]] + vs[t[1]] + vs[t[2]]) / 3.0
				var n: Vector3 = (vs[t[1]] - vs[t[0]]).cross(vs[t[2]] - vs[t[0]]).normalized()
				# Not through the tunnel's end.
				if c.z < -0.4 and absf(c.x) < 3.6:
					continue
				var w := way_at(c.x, c.z)
				var k := 0
				if c.z > GORGE.x - 1.5 and c.z < GORGE.y + 1.5 and absf(n.y) < 0.8:
					k = 3
				elif Vector2(c.x - BOG.x, c.z - BOG.y).length() < BOG.z + 0.5:
					k = 4
				elif w.x > w.y + 1.2:
					k = 2
				elif w.x < 1.3 + 0.7 * sin(c.z * 0.7) and c.z < 146.0:
					k = 1
				for v: int in t:
					idx[k].append(v)
					faces.append(vs[v])
	_sums = [vs, ns, idx, faces]


func _build_ground() -> void:
	if _sums_task >= 0:
		ReaderScript.done(_sums_task)
		WorkerThreadPool.wait_for_task_completion(_sums_task)
		_sums_task = -1
	else:
		_sum_ground()
	var vs: PackedVector3Array = _sums[0]
	var ns: PackedVector3Array = _sums[1]
	var idx: Array[PackedInt32Array] = _sums[2]
	var faces: PackedVector3Array = _sums[3]
	_sums = []
	var mats: Array = [_toon(Color(0.13, 0.34, 0.27)), _toon(Color(0.33, 0.30, 0.30)), _toon(Color(0.09, 0.24, 0.22)),
		_toon(Color(0.27, 0.27, 0.36)), _toon(Color(0.10, 0.20, 0.24))]
	var mesh := ArrayMesh.new()
	for k in mats.size():
		if idx[k].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_INDEX] = idx[k]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[k])
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = mesh
	_root.add_child(mi)
	_faces = faces
	# The bog's water, and the dark at the bottom of the gorge.
	var water := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = BOG.z + 2.0
	pm.bottom_radius = pm.top_radius
	pm.height = 0.04
	pm.radial_segments = 40
	water.mesh = pm
	water.material_override = _toon(Color(0.12, 0.42, 0.48))
	water.position = Vector3(BOG.x, BOG_WATER, BOG.y)
	_root.add_child(water)


## The ground is solid in so many bodies: the engine sorts a body's triangles in the frame it joins.
const SOLIDS := 8
var _faces: PackedVector3Array


func _solid_ground(part: int) -> void:
	var n := ceili(_faces.size() / 3.0 / SOLIDS) * 3
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(_faces.slice(part * n, mini((part + 1) * n, _faces.size())))
	cs.shape = sh
	body.add_child(cs)
	_root.add_child(body)
	if part == SOLIDS - 1:
		_faces = PackedVector3Array()


# --- the tunnel -----------------------------------------------------------------------------

func _solid(n: Node3D, layer: int) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in ["Out", "Roots"]:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = SolidBook.trimesh(mi.mesh)
		body.add_child(cs)
		mi.add_child(body)


func _stand_tunnel(foot: Vector3, on: Node3D) -> void:
	var t := GameProps.make(&"ef_tunnel")
	on.add_child(t)
	t.global_position = foot + Vector3(0, 0.1, 0)
	t.rotation.x = -atan(CLIMB)
	_solid(t, LayersScript.TERRAIN)
	_outs.append(t.find_child("Out", true, false) as Node3D)


func _stand_mouth(foot: Vector3, yaw: float, on: Node3D) -> void:
	var m := GameProps.make(&"ef_mouth")
	on.add_child(m)
	m.global_position = foot
	m.rotation.y = yaw
	_solid(m, LayersScript.PROPS)


## Into the wood or back, at the middle of the tunnel.
func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var p := player.global_position
	if _root == null and absf(p.x - MOUTH.x) < 48.0 and absf(p.z - MOUTH.z) < 48.0 and bool(story.call("is_open")):
		_begin()
	elif not _steps.is_empty() and PiecePace.may() and not Cinematic.is_playing() and (_sums_task < 0 or WorkerThreadPool.is_task_completed(_sums_task)):
		_step()
	var a := MOUTH + (AWAY if p.x > PAST_X else Vector3.ZERO)
	var q := Vector2(p.x - a.x, p.z - a.z)
	if q.x > -4.0 and q.x < 20.0 and q.y > 3.0 and q.y < 25.0 and absf(p.y - a.y) < 6.0:
		var past := (q - TMID).dot(TWAY)
		if not _built and past > -14.0:
			_build()
		if not inside and past > 0.4 and bool(story.call("is_open")) and _in_tunnel(q, 2.25):
			_cross(AWAY, true)
		elif inside and past < -0.4:
			_cross(-AWAY, false)
	_look(p)


## The backdrop and the valley's rim, not drawn and not in the way while she is past the mouth.
var _hill_open := false
var _hill_was: Dictionary = {}
func _open_hill(open: bool) -> void:
	_hill_open = open
	var hills: Array[Node] = [(rnl as Node).get_node_or_null(^"Backdrop"), ranch.find_child("ValleyFrame", true, false)]
	for hill: Node in hills:
		if hill is Node3D:
			(hill as Node3D).visible = not open
	if _hill_was.is_empty():
		for b: StaticBody3D in ranch.find_children("*", "StaticBody3D", true, false):
			if String(b.name).begins_with("Backdrop") or hills.any(func(n: Node) -> bool: return n != null and n.is_ancestor_of(b)):
				_hill_was[b] = b.collision_layer
	# And the map's south wall (terrain.gd _build_rnl_boundary), which the tunnel runs through.
	var terrain: Node = ranch.get("terrain")
	var wall := terrain.get_node_or_null(^"Boundary1") as CollisionShape3D if terrain != null else null
	if wall != null:
		wall.set_deferred(&"disabled", open)
	for b: StaticBody3D in _hill_was:
		if is_instance_valid(b):
			b.collision_layer = 0 if open else int(_hill_was[b])


func _cross(by: Vector3, now_in: bool) -> void:
	inside = now_in
	player.global_position += by
	player.reset_physics_interpolation()
	var rig: Node3D = ranch.get("_rig")
	if rig != null and rig.has_method("carry"):
		rig.call("carry", by)
	# The whole valley is behind you: nothing of it is drawn from in here.
	(rnl as Node3D).visible = not now_in
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", now_in)


## Between its stones, `q` from the foot of its mouth.
static func _in_tunnel(q: Vector2, near := 3.2) -> bool:
	for i in TUNNEL.size() - 1:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, TUNNEL[i], TUNNEL[i + 1])) < near:
			return true
	return false


## How far into the dark, and into the wood, she stands: the sky rig does the rest.
func _look(p: Vector3) -> void:
	var a := MOUTH + (AWAY if p.x > PAST_X else Vector3.ZERO)
	var z := clampf((p.z - a.z) / 28.0, 0.0, 1.0) if p.z > a.z - 1.0 and p.x > a.x - 5.0 else 0.0
	var wood := 1.0 if inside else 0.0
	var dark := 0.0
	if z > 0.0 and z < 1.0 and absf(p.y - a.y) < 6.0 and (inside or p.x < a.x + 22.0):
		wood = smoothstep(0.35, 0.65, z)
		dark = smoothstep(0.05, 0.3, z) * (1.0 - smoothstep(0.7, 0.95, z))
	if _plug != null:
		# (Only from in the tunnel: round its side the hill let her in too, and there is nothing in there, tide_beach.gd.)
		var in_deep := inside or z * 28.0 > 3.2 and dark > 0.0 and _in_tunnel(Vector2(p.x - a.x, p.z - a.z), 2.6)
		_plug_mat.albedo_color.a = 0.0 if inside else 1.0 - smoothstep(3.4, 5.4, z * 28.0 if dark > 0.0 else 0.0)
		_plug.visible = _plug_mat.albedo_color.a > 0.01
		if in_deep != _hill_open:
			_open_hill(in_deep)
	var deep_dark := dark
	dark = maxf(dark, gloom)
	var now := Vector2(wood, dark)
	if now.distance_to(_last_look) > 0.004:
		_last_look = now
		for n in _outs:
			if is_instance_valid(n):
				n.visible = deep_dark <= 0.0
		var sky: Object = ranch.get("sky_rig")
		if sky != null:
			sky.call("set_wood", wood, dark)


# --- the wood -------------------------------------------------------------------------------

## Put up a piece a frame while she comes along the road to it; whatever is left when she is in the
## tunnel goes up at once, in the dark.
var _steps: Array[Callable] = []
var _step_ms := PackedInt32Array()
func _begin() -> void:
	if _root != null:
		return
	_root = Node3D.new()
	_root.name = "Wood"
	add_child(_root)
	_root.global_position = o
	_sums_task = WorkerThreadPool.add_task(_sum_ground)
	ReaderScript.task(_sums_task)
	_steps = [_build_ground]
	for i in SOLIDS:
		_steps.append(_solid_ground.bind(i))
	_steps.append_array([_stand_tunnel.bind(MOUTH + AWAY, _root), _stand_mouth.bind(o, PI, _root), _trunks, _trees,
		_small.bind(&"ef_fern", 190), _small.bind(&"ef_cap", 60), _small.bind(&"ef_joke", 16), _jars, _bridge, _castle])
	_steps.append_array(story.call("pieces"))


func _step() -> void:
	var from := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(from, next)
	_step_ms.append(Time.get_ticks_msec() - t0)
	if _steps.is_empty():
		_built = true
		print("DEEP_EVERFREE built, ms a piece: ", _step_ms)


func _build() -> void:
	_begin()
	while not _steps.is_empty():
		_step()


func _put(id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, solid := true, up := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.position = Vector3(x, h(x, z) + up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	if solid:
		_solid(n, LayersScript.PROPS)
	return n


## Many of one thing: a MultiMesh each, in squares, so only the near ones are drawn.
func _many(mesh: Mesh, mat_from: MeshInstance3D, xfs: Array, reach := 75.0) -> void:
	var by := {}
	for xf: Transform3D in xfs:
		var k := Vector2i(floori(xf.origin.x / 40.0), floori(xf.origin.z / 40.0))
		if not by.has(k):
			by[k] = []
		(by[k] as Array).append(xf)
	for k: Vector2i in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (by[k] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, by[k][i])
		(preload("res://systems/placed.gd")).keep(mm, by[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = reach + 28.0
		if mat_from != null:
			mmi.material_override = mat_from.get_surface_override_material(0)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mmi)


var _rng := RandomNumberGenerator.new()


func _trunks() -> void:
	var rng := _rng
	rng.seed = 1212
	# Giant trunks: on the banks' feet, close enough to walk between.
	var trunks: Array[Vector2] = []
	var tries := 0
	while trunks.size() < 64 and tries < 5000:
		tries += 1
		var p := Vector2(rng.randf_range(-26, 30), rng.randf_range(5, 108))
		var w := way_at(p.x, p.y)
		var out := w.x - w.y
		if out < -1.6 or out > 9.0 or Vector2(p.x - BOG.x, p.y - BOG.y).length() < BOG.z + 2.0:
			continue
		if trunks.any(func(q: Vector2) -> bool: return q.distance_to(p) < 5.0):
			continue
		trunks.append(p)
	for i in range(trunks.size() - 1, -1, -16):
		_steps.push_front(_stand_trunks.bind(trunks, i / 16 * 16))


func _stand_trunks(trunks: Array[Vector2], from: int) -> void:
	var rng := _rng
	for i in range(from, mini(from + 16, trunks.size())):
		var p := trunks[i]
		var n := _put(&"ef_trunk_a" if i % 3 == 0 else &"ef_trunk_b", p.x, p.y, rng.randf() * TAU, rng.randf_range(0.85, 1.25), false, -0.3)
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.PROPS
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 1.75 if i % 3 == 0 else 1.25
		cy.height = 14.0
		cs.shape = cy
		cs.position.y = 7.0
		body.add_child(cs)
		n.add_child(body)


## The valley's own Everfree trees over and behind them.
func _trees() -> void:
	var rng := _rng
	var lib: Dictionary = rnl.get("lib_meshes")
	var keys := ["rnl_everfree_tree_big_multicolor", "rnl_everfree_tree2_big_multicolor", "rnl_everfree_tree_medium_multicolor"]
	var lots := {}
	for z in range(-6, 192, 6):
		for x in range(-40, 42, 6):
			var p := Vector2(x + rng.randf_range(-2.4, 2.4), z + rng.randf_range(-2.4, 2.4))
			var w := way_at(p.x, p.y)
			var out := w.x - w.y
			if out < 4.0 or p.y > GORGE.x - 4.0 and p.y < GORGE.y + 4.0:
				continue
			var key: String = keys[rng.randi() % keys.size()]
			if not lib.has(key):
				continue
			var s := rng.randf_range(0.0125, 0.017)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
			if not lots.has(key):
				lots[key] = []
			(lots[key] as Array).append(Transform3D(b, Vector3(p.x, h(p.x, p.y) - 0.6, p.y)))
	for key: String in lots:
		_many(lib[key], null, lots[key], 95.0)


## Ferns, caps, and blue flowers nopony should step in.
func _small(id: StringName, n: int, xfs := [], tries := 0) -> void:
	var rng := _rng
	var t0 := Time.get_ticks_usec()
	while xfs.size() < n and tries < 9000:
		if Time.get_ticks_usec() - t0 > 4000:
			# (The rest of the looking next time.)
			_steps.push_front(_small.bind(id, n, xfs, tries))
			return
		tries += 1
		var p := Vector2(rng.randf_range(-22, 26), rng.randf_range(4, 140))
		var w := way_at(p.x, p.y)
		var out := w.x - w.y
		if out < -2.8 or out > 0.9 or p.y > GORGE.x - 3.0 and p.y < GORGE.y + 3.0:
			continue
		if Vector2(p.x - BOG.x, p.y - BOG.y).length() < BOG.z + 1.5:
			continue
		# Somepony has cleared the ground round her fire (everfree_story.gd CAMP).
		if Vector2(p.x - 9.8, p.y - 90.4).length() < 5.4:
			continue
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.5)),
			Vector3(p.x, h(p.x, p.y) - 0.03, p.y)))
	# (Taken out after, not passed over: what is drawn next must fall where it always fell.)
	xfs = xfs.filter(func(xf: Transform3D) -> bool:
		return not CLEARINGS.any(func(c: Vector3) -> bool: return Vector2(xf.origin.x - c.x, xf.origin.z - c.y).length() < c.z))
	var src := GameProps.make(id)
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		_many(mi.mesh, mi, xfs, 55.0)
	src.free()


func _jars() -> void:
	var rng := _rng
	# Light from the caps, and firefly jars along the way.
	for p: Vector2 in [Vector2(3.4, 9), Vector2(-9, 27), Vector2(-1, 43), Vector2(3, 58), Vector2(-1.5, 70), Vector2(-1.2, 90.5), Vector2(-7, 107)]:
		_put(&"ef_lantern", p.x, p.y, rng.randf() * TAU, 1.0, false)
		_lamp(Vector3(p.x, h(p.x, p.y) + 2.0, p.y), Color(1.0, 0.82, 0.45), 9.0, 1.6)
	for p: Vector2 in [Vector2(-4, 18), Vector2(-11, 38), Vector2(12, 66), Vector2(20, 80), Vector2(3, 84)]:
		_lamp(Vector3(p.x, h(p.x, p.y) + 1.4, p.y), Color(0.35, 0.85, 1.0), 10.0, 1.3)
	# The bog: caps to cross on.
	for p: Vector2 in [Vector2(6.2, 68.6), Vector2(8.6, 71.6), Vector2(11.8, 73.9), Vector2(10.4, 77.6), Vector2(7.6, 80.6), Vector2(5.8, 84.2)]:
		var n := GameProps.make(&"ef_pad")
		_root.add_child(n)
		n.position = Vector3(p.x, BOG_WATER - 0.1, p.y)
		_solid(n, LayersScript.TERRAIN)


func _lamp(p: Vector3, c: Color, r: float, e: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 15.0
	_root.add_child(l)
	l.position = p
	return l


func _bridge() -> void:
	var z0 := GORGE.x - 1.5
	var z1 := GORGE.y + 1.5
	var y0 := h(BRIDGE_X, z0 - 1.5)
	var y1 := h(BRIDGE_X, z1 + 1.5)
	var n := int((z1 - z0) / 0.5)
	var faces := PackedVector3Array()
	var last := Vector3.ZERO
	for i in n + 1:
		var t := float(i) / n
		var p := Vector3(BRIDGE_X, lerpf(y0, y1, t) + 0.05 - 1.5 * sin(PI * t), lerpf(z0, z1, t))
		if i != 17 and i != 29:
			var pl := GameProps.make(&"ef_plank")
			_root.add_child(pl)
			planks.append(pl)
			pl.position = p
			pl.rotation = Vector3(cos(PI * t) * 0.2, sin(i * 2.3) * 0.05, sin(i * 1.7) * 0.03)
		if i > 0:
			for tri: Array in [[last + Vector3(-1.2, 0, 0), last + Vector3(1.2, 0, 0), p + Vector3(-1.2, 0, 0)],
					[last + Vector3(1.2, 0, 0), p + Vector3(1.2, 0, 0), p + Vector3(-1.2, 0, 0)]]:
				for v: Vector3 in tri:
					faces.append(v)
			# Side ropes you cannot walk through.
			for s: float in [-1.2, 1.2]:
				var a := last + Vector3(s, 0, 0)
				var b := p + Vector3(s, 0, 0)
				for v: Vector3 in [a, b, b + Vector3.UP * 6.0, a, b + Vector3.UP * 6.0, a + Vector3.UP * 6.0]:
					faces.append(v)
				_rope(a + Vector3.UP * 1.05, b + Vector3.UP * 1.05)
				if i % 5 == 0:
					_rope(b, b + Vector3.UP * 1.05)
		last = p
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	body.add_child(cs)
	_root.add_child(body)
	# The rest of the edge has a wall, and the bridge's own rope on stakes along it says so (it was one nopony saw).
	var ropes: Array = []
	# (Two lengths of it, right of the bridge, are down while something is after her: everfree_hydra.gd.)
	var loose: Array = []
	for z: float in [z0 - 0.4, z1 + 0.4]:
		for s: float in [-1.0, 1.0]:
			var from := Vector3(INF, 0, 0)
			for i in 13:
				var x := BRIDGE_X + s * (1.3 + 2.5 * i)
				var lean := Vector3(sin(i * 2.1 + z) * 0.10, 0, cos(i * 1.7 + z) * 0.08)
				var foot := Vector3(x, h(x, z) - 0.25, z)
				var top := foot + Vector3(0, 1.35, 0) + lean
				var on := loose if s > 0.0 and i in [2, 3] else ropes
				on.append(_rope_xf(foot, top, 2.0))
				if is_finite(from.x):
					var mid := (from + top) * 0.5 - Vector3(0, 0.17, 0)
					on.append_array([_rope_xf(from, mid, 0.8), _rope_xf(mid, top, 0.8)])
				from = top
	var pat := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.035
	cy.bottom_radius = 0.035
	cy.height = 1.0
	cy.radial_segments = 6
	cy.rings = 1
	pat.mesh = cy
	pat.set_surface_override_material(0, _toon(Color(0.45, 0.34, 0.24)))
	_many(cy, pat, ropes, 70.0)
	var had := _root.get_child_count()
	_many(cy, pat, loose, 70.0)
	for i in range(had, _root.get_child_count()):
		_loose_rope.append(_root.get_child(i))
	pat.free()
	for z: float in [z0 - 0.4, z1 + 0.4]:
		for s: float in [-1.0, 1.0]:
			var w := StaticBody3D.new()
			# (She cannot walk through it; the lens can: against a wall nopony sees it was pushed down on her head, 2026-12-31.)
			w.collision_layer = LayersScript.PONY
			w.collision_mask = 0
			var c2 := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(30, 12, 0.4)
			c2.shape = bx
			w.add_child(c2)
			_root.add_child(w)
			w.position = Vector3(BRIDGE_X + s * 16.3, 2, z)
			if s > 0.0:
				_loose_wall.append(w)


var _loose_rope: Array[Node] = []
var _loose_wall: Array[Node] = []
## The edge right of the bridge, both sides of the gorge: nothing along it.
func edge_open(on: bool) -> void:
	for n in _loose_rope:
		if is_instance_valid(n):
			(n as Node3D).visible = not on
	for w in _loose_wall:
		if is_instance_valid(w):
			w.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


static func _rope_xf(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var y := b - a
	var x := y.cross(Vector3(0.3, 0.1, 1)).normalized()
	return Transform3D(Basis(x * thick, y, x.cross(y.normalized()) * thick), (a + b) * 0.5)


var planks: Array[Node3D] = []


## The bridge's boards under (x, z), in the wood's own measure; NAN off it.
func board(x: float, z: float) -> float:
	var z0 := GORGE.x - 1.5
	var z1 := GORGE.y + 1.5
	if z < z0 or z > z1 or absf(x - BRIDGE_X) > 1.7:
		return NAN
	var t := (z - z0) / (z1 - z0)
	return lerpf(h(BRIDGE_X, z0 - 1.5), h(BRIDGE_X, z1 + 1.5), t) + 0.05 - 1.5 * sin(PI * t)


var _rope_mat: Material
var _rope_mesh: CylinderMesh
func _rope(a: Vector3, b: Vector3) -> void:
	if _rope_mat == null:
		_rope_mat = _toon(Color(0.45, 0.34, 0.24))
	var mi := MeshInstance3D.new()
	# (One mesh for all two hundred, each stretched to its length.)
	if _rope_mesh == null:
		_rope_mesh = CylinderMesh.new()
		_rope_mesh.top_radius = 0.035
		_rope_mesh.bottom_radius = 0.035
		_rope_mesh.height = 1.0
		_rope_mesh.radial_segments = 6
		_rope_mesh.rings = 1
	mi.mesh = _rope_mesh
	mi.material_override = _rope_mat
	_root.add_child(mi)
	mi.position = (a + b) * 0.5
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0.3, 0.1, 1)).normalized()
	mi.basis = Basis(x, y * (a.distance_to(b) + 0.02), x.cross(y))


## STAND-INS (docs/MODEL_SOURCES.md): the real Castle of the Two Sisters goes here when it is fetched.
func _castle() -> void:
	# A stone or two a frame: whole, it took a quarter of a second.
	var cx := BRIDGE_X
	var todo: Array[Callable] = [_put.bind(&"ef_gate", cx, 143.0, PI), _put.bind(&"ef_tower", cx - 12.5, 170.0, 0.3),
		_put.bind(&"ef_tower", cx + 12.0, 176.0, 1.9, 0.8)]
	for i in 3:
		for s: float in [-1.0, 1.0]:
			todo.append(_put.bind(&"ef_wall" if (i + int(s)) % 2 == 0 else &"ef_wall_low", cx + s * 9.5, 149.0 + i * 6.6, -s * PI * 0.5))
			todo.append(_put.bind(&"ef_column" if (i * 2 + int(s)) % 3 != 0 else &"ef_column_broken", cx + s * 5.4, 149.5 + i * 6.0, 0.0))
	todo.append(_put.bind(&"ef_wall", cx - 3.2, 171.0, PI))
	todo.append(_put.bind(&"ef_wall", cx + 3.2, 171.0, PI))
	todo.append(_castle_floor)
	todo.append(_behind)
	todo.append((story.get("stand") as Node3D).lay)
	todo.append_array(_steps)
	_steps = todo


## Past the thrones: the one rafter that is left up there, from tower to tower, with the night's banner and the day's on it
## ("Castle Mane-ia"), and a floor to what stands behind (everfree_stand.gd).
const RAFTER: Array[Vector3] = [Vector3(-12.6, 10.3, 170.2), Vector3(8.6, 9.7, 175.6)]


func _behind() -> void:
	var d := RAFTER[1] - RAFTER[0]
	var turn := Basis(Vector3.UP, atan2(-d.z, d.x)) * Basis(Vector3.BACK, atan2(d.y, Vector2(d.x, d.z).length()))
	var y := h(BRIDGE_X, 171.0)
	var r := _put(&"ef_rafter", 0.0, 171.0, 0.0, 1.0, false)
	var flat: Array[Node3D] = [r]
	r.transform = Transform3D(turn, (RAFTER[0] + RAFTER[1]) * 0.5 + Vector3(0, y, 0))
	for s: float in [-1.0, 1.0]:
		var b := _put(&"ef_banner_sun" if s < 0.0 else &"ef_banner_moon", 0.0, 171.0, 0.0, 1.0, false)
		b.transform = Transform3D(Basis(Vector3.UP, PI + atan2(-d.z, d.x)) * Basis(Vector3.BACK, 0.03 * s), r.transform * Vector3(s * 1.75, -0.36, 0))
		flat.append(b)
		for i in 2:
			flat.append(_put(&"ef_flags", BRIDGE_X + s * 2.0, 178.5 + i * 4.0, PI * 0.5 * i, 1.0, false, 0.05))
	# (Ten meters up, or flat on the ground: a shade of theirs is a draw in every shadow map and nothing to see.)
	for n in flat:
		for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _castle_floor() -> void:
	var cx := BRIDGE_X
	for i in 3:
		for j in 6:
			_put(&"ef_flags", cx - 4.0 + i * 4.0, 146.5 + j * 4.0, float((i + j) % 4) * PI * 0.5, 1.0, false, 0.05)
	for s: float in [-1.0, 1.0]:
		var t := _put(&"ef_throne", cx + s * 1.7, 168.0, PI)
		GameProps.tint(t, Color(1.0, 0.86, 0.5) if s < 0 else Color(0.36, 0.34, 0.72))
	hall_light = _lamp(Vector3(cx, h(cx, 158.0) + 6.0, 158.0), Color(0.6, 0.75, 1.0), 22.0, 1.5)
