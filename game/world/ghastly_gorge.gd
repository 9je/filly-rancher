extends Node3D
## GHASTLY GORGE (docs/AREA_GORGE.md): the canyon of "May the Best Pet Win!", quarray eels in its walls. You walk in through a
## cleft at the end of the East Field's path. Built the way world/deep_everfree.gd is: two copies of one tunnel, and
## at the middle of its S, where neither end can be seen, you are moved from the one to the other.
##
## THE PLACE'S OWN MEASURE: z runs in from the tunnel's end, x to the side, y up (at(), local()). In the world z is east
## and x is north. The ground is a function (h()): a way (WAY) with a floor, and walls 25 m high wherever it is not.
##
## What the walls do to you is world/gorge_race.gd; who is here and when, world/gorge_story.gd.

const ReaderScript := preload("res://systems/reader.gd")
const SolidBook := preload("res://systems/solid_book.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const RaceScript := preload("res://world/gorge_race.gd")
const StoryScript := preload("res://world/gorge_story.gd")

const MOUTH := Vector3(126.0, 1.15, 30.0)
const AWAY := Vector3(1700.0, 0.0, 0.0)
const PAST_X := 1500.0
const TILL_X := 2300.0
const PAST_Z := 380.0
## tools/blender_props/props_everfree.py TUNNEL, turned to run east.
const TUNNEL: Array[Vector2] = [Vector2(0, 0), Vector2(0, 5), Vector2(1.2, 9), Vector2(5, 12.2), Vector2(8, 14),
	Vector2(11, 15.8), Vector2(14.8, 19), Vector2(16, 23), Vector2(16, 28)]
const TMID := Vector2(8, 14)
const TWAY := Vector2(0.857, 0.514)
const CLIMB := 0.05

## The way through: x, z, half the floor's width, the floor's height.
const WAY: Array[Vector4] = [Vector4(0, -3, 2.6, 0), Vector4(0, 4, 3.4, 0), Vector4(0, 10, 7.5, 0), Vector4(0, 14.5, 9.5, 0), Vector4(0, 18, 11.5, -13), Vector4(0, 34, 12.0, -13), Vector4(0, 50, 10.0, -13),
	Vector4(0, 62, 8.0, -13), Vector4(9, 80, 5.6, -13.4), Vector4(-9, 98, 5.6, -13.8), Vector4(9, 116, 5.6, -14.2), Vector4(0, 131, 6.5, -14.5),
	Vector4(-5, 146, 9.5, -14.8), Vector4(-3, 166, 9.5, -15), Vector4(4, 179, 5.8, -15.2), Vector4(3, 206, 6.4, -15.6), Vector4(2, 233, 6.4, -16),
	Vector4(-8, 250, 7.0, -16.3), Vector4(-10, 262, 7.5, -16.5), Vector4(-10, 276, 7.5, -16.5), Vector4(-7, 288, 9.0, -16.6), Vector4(-4, 304, 16.0, -16.8), Vector4(-4, 322, 15.0, -17)]
## Off it, behind the thorns: a burrow you can walk into, and what is at the back of it.
const BURROW: Array[Vector4] = [Vector4(-10, 158, 3.0, -15), Vector4(-17, 161, 1.7, -15), Vector4(-22, 163, 1.8, -15.2), Vector4(-28, 165, 5.2, -15.6)]
const NEST := Vector2(-29.0, 165.4)
## The ramp down from the shelf, along the wall.
const RAMP: Array[Vector3] = [Vector3(-5.0, 11.0, 0.0), Vector3(-9.0, 17.0, -1.2), Vector3(-10.2, 34.0, -7.6), Vector3(-7.6, 49.0, -13.0)]
const RAMP_W := 2.1
const LOW := -13.0
const TALL := 25.5
## The gap: from z to z, and how deep.
const GAP := Vector2(262.4, 273.0)
const GAP_DEEP := 27.0
const SPAN := Vector2(-10.0, 267.7)
const START_Z := 60.0
const FINISH_Z := 292.0
## Past here there is only sky.
const END_Z := 321.0
const SIZE := Rect2(-61.5, -18.0, 123.0, 348.0)
const STEP := 1.5

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
var inside := false
var race: Node3D
var story: Node3D
var o := Vector3.ZERO
## All that stands here hangs from this: its z is the way in.
var root: Node3D
var span: Node3D
var _before: Object
var _noise := FastNoiseLite.new()
var _built := false
var _outs: Array[Node3D] = []
## How far along the way each of WAY's corners is.
var _at_m := PackedFloat32Array()
var long := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "GhastlyGorge"
	ranch = ranch_
	player = player_
	rnl = rnl_
	# After the sky rig: the last word on the light is said here while she is in the cleft.
	process_priority = 110
	measure()
	_before = rnl.get("beyond")
	rnl.set("beyond", self)
	_stand_tunnel(MOUTH, self)
	_valley_end()
	race = RaceScript.new()
	add_child(race)
	race.call("setup", self, ranch, player)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)


## The sums alone, with no game round them (test_gorge.gd).
func measure() -> void:
	_noise.seed = 58
	_noise.frequency = 0.07
	o = MOUTH + AWAY + Vector3(28.0, 28.0 * CLIMB, -16.0)
	_at_m.resize(WAY.size())
	_at_m[0] = 0.0
	for i in range(1, WAY.size()):
		_at_m[i] = _at_m[i - 1] + Vector2(WAY[i].x - WAY[i - 1].x, WAY[i].y - WAY[i - 1].y).length()
	long = _at_m[WAY.size() - 1]


# --- where things are -------------------------------------------------------------------------

func at(x: float, z: float, up := 0.0) -> Vector3:
	return o + Vector3(z, h(x, z) + up, -x)


func place(l: Vector3) -> Vector3:
	return o + Vector3(l.z, l.y, -l.x)


func local(w: Vector3) -> Vector3:
	var d := w - o
	return Vector3(-d.z, d.y, d.x)


## Where she is: x, z.
func here() -> Vector2:
	var l := local(player.global_position)
	return Vector2(l.x, l.z)


## The yaw (radians) for a pony, who faces -z, to look from a to b, both in this measure.
static func yaw_to(a: Vector2, b: Vector2) -> float:
	var d := b - a
	return atan2(-d.y, d.x)


static func _near(chain: Array[Vector4], p: Vector2) -> Array:
	var best := 1e9
	var out := [0, 0.0]
	for i in chain.size() - 1:
		var a := Vector2(chain[i].x, chain[i].y)
		var ab := Vector2(chain[i + 1].x, chain[i + 1].y) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t) - lerpf(chain[i].z, chain[i + 1].z, t)
		if d < best:
			best = d
			out = [i, t]
	return [best, out[0], out[1]]


## How far outside the floor (less than 0: on it), half its width there, and its height.
static func way_at(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var n := _near(WAY, p)
	var c: Array[Vector4] = WAY
	if x < -9.0 and z > 150.0 and z < 178.0:
		var b := _near(BURROW, p)
		if float(b[0]) < float(n[0]):
			n = b
			c = BURROW
	var i: int = n[1]
	return Vector3(n[0], lerpf(c[i].z, c[i + 1].z, n[2]), lerpf(c[i].w, c[i + 1].w, n[2]))


## How far along the way a place is, in meters.
func along(p: Vector2) -> float:
	var n := _near(WAY, p)
	return lerpf(_at_m[n[1]], _at_m[int(n[1]) + 1], n[2])


## And back: the middle of the way `m` meters along it, `off` to its side (+: toward +x).
func way(m: float, off := 0.0) -> Vector2:
	m = clampf(m, 0.0, long)
	for i in WAY.size() - 1:
		if m <= _at_m[i + 1]:
			var a := Vector2(WAY[i].x, WAY[i].y)
			var b := Vector2(WAY[i + 1].x, WAY[i + 1].y)
			var d := (b - a).normalized()
			return a.lerp(b, (m - _at_m[i]) / (_at_m[i + 1] - _at_m[i])) + Vector2(d.y, -d.x) * off
	return Vector2(WAY[WAY.size() - 1].x, WAY[WAY.size() - 1].y)


## The stream's middle: down the one side, and over to the other between the walls.
static func stream(z: float) -> float:
	for i in WAY.size() - 1:
		if z <= WAY[i + 1].y:
			var k := clampf((z - WAY[i].y) / (WAY[i + 1].y - WAY[i].y), 0.0, 1.0)
			return lerpf(WAY[i].x, WAY[i + 1].x, k) + lerpf(WAY[i].z, WAY[i + 1].z, k) * 0.55 * sin(z * 0.052 + 0.9)
	return 0.0


const STREAM := Vector2(43.0, 262.0)


static func _wet(x: float, z: float) -> float:
	if z < STREAM.x - 2.0 or z > STREAM.y + 1.5:
		return 9.0
	return absf(x - stream(z))


static func _ramp(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var best := Vector2(1e9, 0.0)
	for i in RAMP.size() - 1:
		var a := Vector2(RAMP[i].x, RAMP[i].y)
		var ab := Vector2(RAMP[i + 1].x, RAMP[i + 1].y) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best.x:
			best = Vector2(d, lerpf(RAMP[i].z, RAMP[i + 1].z, t))
	return best


func h(x: float, z: float) -> float:
	return _h(x, z, way_at(x, z))


func _h(x: float, z: float, w: Vector3) -> float:
	var y := w.z + _noise.get_noise_2d(x, z) * 0.32 * smoothstep(3.0, 9.0, z)
	if z > 9.0 and z < 56.0:
		var r := _ramp(x, z)
		y = maxf(y, lerpf(r.y, minf(y, r.y), smoothstep(RAMP_W, RAMP_W + 1.6, r.x)))
	y -= 0.42 * (1.0 - smoothstep(0.7, 1.7, _wet(x, z)))
	if z > GAP.x - 3.0 and z < GAP.y + 3.0:
		var e := 0.5 * sin(x * 0.7) + 0.3 * sin(x * 1.9)
		y -= GAP_DEEP * smoothstep(GAP.x - 0.2 + e, GAP.x + 1.4 + e, z) * (1.0 - smoothstep(GAP.y - 1.4 + e, GAP.y + 0.2 + e, z))
	if w.x > 0.0:
		var top := minf(w.z, LOW) + TALL + _noise.get_noise_2d(x * 0.5, z * 0.5 + 200.0) * 3.0 + minf(w.x, 30.0) * 0.05
		y = lerpf(y, top, smoothstep(0.3, 2.9, w.x))
	if z > END_Z:
		y = lerpf(y, -90.0, smoothstep(END_Z, END_Z + 5.0, z))
	return y


## What rnl_world asks (ground past x 500): ours, or whoever was asked before.
func ground(x: float, z: float) -> float:
	if x < PAST_X or x > TILL_X or absf(z) > PAST_Z:
		return float(_before.call("ground", x, z)) if _before != null else 0.0
	var l := local(Vector3(x, 0, z))
	if l.z < 0.0:
		return MOUTH.y + clampf(28.0 + l.z, 0.0, 28.0) * CLIMB
	return o.y + h(l.x, l.z)


# --- the look -----------------------------------------------------------------------------------

static func ground_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gorge_ground.gdshader")
	return m


static func water_mat(fall := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gorge_water.gdshader")
	m.set_shader_parameter(&"fall", fall)
	m.set_shader_parameter(&"pace", 1.5 + 5.0 * fall)
	return m


static func _dark(c: Color, alpha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		m.cull_mode = BaseMaterial3D.CULL_FRONT
	return m


## For the loading screen (systems/shader_warmup.gd): each surface only the gorge has, in the make it has there.
static func warm(on: Node3D) -> void:
	var tri := func(colors: bool, uv: bool) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(0.4, 0, 0), Vector3(0, 0.4, 0.1)])
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
		if colors:
			arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.RED, Color.GREEN])
		if uv:
			arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
	var all: Array = [[tri.call(true, false), ground_mat()], [tri.call(false, true), water_mat()], [tri.call(false, false), _dark(Color(0.05, 0.05, 0.07, 0.5), true)]]
	for k in all.size():
		var mi := MeshInstance3D.new()
		mi.mesh = all[k][0]
		mi.material_override = all[k][1]
		mi.extra_cull_margin = 16.0
		on.add_child(mi)
		mi.position = Vector3(-1.0 + 0.5 * k, 0.8, -3.2)
	var i := 0
	for id: StringName in LOTS_OF:
		var n := GameProps.make(id)
		on.add_child(n)
		n.position = Vector3((i % 8 - 3.5) * 0.7, 0.4, -4.4)
		n.scale = Vector3.ONE * 0.05
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			(preload("res://world/crystal_caves.gd"))._crowd(mi, mi.get_surface_override_material(0))
		i += 1
	RaceScript.warm(on)
	# The numbers on the stakes and the writing on the board: letters are a look of their own.
	for shaded: bool in [true, false]:
		var l := Label3D.new()
		l.text = "5"
		l.font = MenuStyle.title_font()
		l.font_size = 96
		l.pixel_size = 0.0032
		l.outline_size = 0
		l.shaded = shaded
		l.double_sided = not shaded
		on.add_child(l)
		l.position = Vector3(0.6 if shaded else 1.0, 0.8, -3.2)


const LOTS_OF: Array[StringName] = [&"gg_wall_a", &"gg_tree_a", &"gg_spruce"]


# --- the tunnel -----------------------------------------------------------------------------

func _solid(n: Node3D, layer: int, skip: Array = []) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in ["Out", "Roots", "Dark"] or String(mi.name) in skip:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = SolidBook.trimesh(mi.mesh)
		body.add_child(cs)
		mi.add_child(body)


func _stand_tunnel(foot: Vector3, on: Node3D) -> void:
	var t := GameProps.make(&"gg_tunnel")
	on.add_child(t)
	t.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -atan(CLIMB)), foot + Vector3(0, 0.06, 0))
	_solid(t, LayersScript.TERRAIN)
	(preload("res://world/crystal_caves.gd"))._earth(t)
	var out := t.find_child("Out", true, false) as MeshInstance3D
	_outs.append(out)
	# What stands by the lens is screen-doored away: behind the slabs it is dark, never the sky.
	var behind := MeshInstance3D.new()
	behind.mesh = out.mesh
	behind.material_override = _dark(Color(0.09, 0.10, 0.14))
	behind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.get_parent().add_child(behind)
	behind.transform = out.transform


var sign_: Node3D
var _plug: MeshInstance3D
var _plug_mat: StandardMaterial3D


func _valley_end() -> void:
	var m := GameProps.make(&"gg_mouth")
	add_child(m)
	m.global_position = MOUTH
	m.rotation.y = PI * 0.5
	_solid(m, LayersScript.PROPS)
	sign_ = GameProps.make(&"gg_sign")
	add_child(sign_)
	var y := func(x: float, z: float) -> float: return float(rnl.call("surface_at", x, z))
	sign_.global_position = Vector3(120.6, y.call(120.6, 34.2), 34.2)
	sign_.rotation.y = PI * 0.5 - 0.35
	_solid(sign_, LayersScript.PROPS)
	for d: Array in [[&"gg_boulder", 121.4, 24.2, 0.5, 1.0], [&"gg_slabrock", 122.6, 38.2, 0.6, 2.2], [&"gg_thorn_b", 122.8, 22.4, 0.7, 0.4], [&"gg_thorn_b", 124.0, 40.0, 0.6, 2.0]]:
		var n := GameProps.make(d[0])
		add_child(n)
		n.global_position = Vector3(d[1], float(y.call(d[1], d[2])) + (0.25 if d[0] != &"gg_thorn_b" else -0.05), d[2])
		n.rotation.y = d[4]
		n.scale = Vector3.ONE * float(d[3])
		_solid(n, LayersScript.PROPS)
	# The hill stands across the cleft a few meters in: from outside, only the dark in front of it.
	_plug = MeshInstance3D.new()
	var fan := PackedVector3Array()
	var edge: Array[Vector3] = [Vector3(2.9, -1.0, 0)]
	for i in 13:
		var a := PI * i / 12.0
		edge.append(Vector3(cos(a) * 2.9, sin(a) * 5.5, 0))
	edge.append(Vector3(-2.9, -1.0, 0))
	for i in edge.size() - 1:
		fan.append_array([Vector3(0, -1.0, 0), edge[i], edge[i + 1]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = fan
	var pm := ArrayMesh.new()
	pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_plug.mesh = pm
	_plug_mat = _dark(Color(0.05, 0.055, 0.08), true)
	_plug.material_override = _plug_mat
	_plug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plug)
	_plug.global_position = MOUTH + Vector3(2.9, 0.0, 0.0)
	_plug.rotation.y = -PI * 0.5


var _down_t := 0.0
func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var p := player.global_position
	if root == null and absf(p.x - MOUTH.x) < 80.0 and absf(p.z - MOUTH.z) < 80.0:
		_begin()
	elif not _steps.is_empty() and PiecePace.may() and not Cinematic.is_playing() and (_sums_task < 0 or WorkerThreadPool.is_task_completed(_sums_task)) and _all_in():
		_step()
	if inside and p.x < MOUTH.x + AWAY.x * 0.5:
		# (Put back in the valley by something else than her own legs.)
		step_in(false)
		return
	# Down the gap: there are ledges in it, and no way up from them. A second and a bit of falling, and she is up again.
	var here_ := here() if inside else Vector2.ZERO
	if inside and here_.y > GAP.x - 1.5 and here_.y < GAP.y + 1.5 and local(p).y < way_at(here_.x, here_.y).z - 1.2 and not Cinematic.is_playing():
		_down_t += _delta
		player.set_meta(&"meant_to_fall", Engine.get_physics_frames())
	else:
		_down_t = 0.0
	if inside and (p.y < o.y - 34.0 or _down_t > 1.3):
		_down_t = 0.0
		_build()
		race.call("fell")
		return
	var a := MOUTH + (AWAY if inside else Vector3.ZERO)
	var q := Vector2(-(p.z - a.z), p.x - a.x)
	if q.x > -4.0 and q.x < 20.0 and q.y > 3.0 and q.y < 25.0 and absf(p.y - a.y) < 6.0:
		var past := (q - TMID).dot(TWAY)
		if not _built and past > -4.0:
			_build()
		# (In the cleft, and nowhere beside it: scenes/test/hill_leak.gd.)
		if not inside and past > 0.4 and _in_tunnel(q):
			_cross(AWAY, true)
		elif inside and past < -0.4:
			_cross(-AWAY, false)


static func _in_tunnel(q: Vector2, near := 2.4) -> bool:
	return _under_hill(q) < near


static func _under_hill(q: Vector2) -> float:
	var best := 99.0
	for i in TUNNEL.size() - 1:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, TUNNEL[i], TUNNEL[i + 1])))
	return best


func _cross(by: Vector3, now_in: bool) -> void:
	player.global_position += by
	player.reset_physics_interpolation()
	var rig: Node3D = ranch.get("_rig")
	if rig != null and rig.has_method("carry"):
		rig.call("carry", by)
	step_in(now_in)


## The valley away, or back.
func step_in(on: bool) -> void:
	inside = on
	(rnl as Node3D).visible = not on
	if ranch.has_method("_stay_behind"):
		ranch.call("_stay_behind", on, Vector2(116.0, 32.0))
	if on:
		_open_hill(true)
	race.call("arrived", on)
	story.call("arrived", on)


## The hill over the cleft, not drawn and not in the way while she is under it (tide_beach.gd's).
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
	var terrain: Node = ranch.get("terrain")
	var wall := terrain.get_node_or_null(^"Boundary3") as CollisionShape3D if terrain != null else null
	if wall != null:
		wall.set_deferred(&"disabled", open)
	for b: Variant in _hill_was:
		if is_instance_valid(b):
			(b as StaticBody3D).collision_layer = 0 if open else int(_hill_was[b])


# --- the light: the valley's own, darker in the cleft, a little more air between the walls ----------------

var _lit := false
func _process(_delta: float) -> void:
	if player == null or _plug == null:
		return
	var a := MOUTH + (AWAY if inside else Vector3.ZERO)
	var p := player.global_position
	var z := 0.0
	if inside and p.x >= a.x + 28.0:
		z = 1.0
	elif p.x > a.x - 1.0 and absf(p.z - a.z + 8.0) < 13.0 and absf(p.y - a.y) < 6.0 and (inside or _in_tunnel(Vector2(a.z - p.z, p.x - a.x), 2.6)):
		z = clampf((p.x - a.x) / 28.0, 0.0, 1.0)
	var deep := z > 0.03
	if deep != _hill_open and (deep or not inside):
		_open_hill(deep)
	_plug_mat.albedo_color.a = 0.0 if inside else 1.0 - smoothstep(0.01, 0.07, z)
	_plug.visible = _plug_mat.albedo_color.a > 0.01
	for n in _outs:
		if is_instance_valid(n):
			(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if z <= 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var sky: Object = ranch.get("sky_rig")
	if sky == null:
		return
	if z > 0.0:
		_lit = true
		sky.call("_write_to_scene")
		_light(sky, smoothstep(0.4, 0.8, z), smoothstep(0.04, 0.3, z) * (1.0 - smoothstep(0.62, 0.95, z)))
	elif _lit:
		_lit = false
		sky.call("_write_to_scene")
	if inside:
		var guide: Variant = ranch.get("_guide_trail")
		if guide is Node3D:
			(guide as Node3D).visible = false


func _light(sky: Object, k: float, d: float) -> void:
	var env: Environment = sky.get("_environment")
	var sun: DirectionalLight3D = sky.get("_sun")
	if env != null:
		env.fog_light_color = env.fog_light_color.lerp(env.fog_light_color.lerp(Color(0.55, 0.72, 0.80), 0.45), k).lerp(Color(0.04, 0.045, 0.06), d)
		env.fog_depth_begin = lerpf(lerpf(env.fog_depth_begin, 30.0, k), 2.0, d)
		env.fog_depth_end = lerpf(lerpf(env.fog_depth_end, 420.0, k), 40.0, d)
		env.fog_density = lerpf(lerpf(env.fog_density, 0.62, k), 0.9, d)
		env.fog_sky_affect = lerpf(env.fog_sky_affect * (1.0 - k), 1.0, d)
		env.ambient_light_energy = lerpf(env.ambient_light_energy * lerpf(1.0, 1.12, k), 0.17, d)
		if k >= 0.5:
			env.volumetric_fog_enabled = false
	if sun != null:
		sun.light_energy *= 1.0 - d


# --- building it --------------------------------------------------------------------------------

const MODELS := "wall_a wall_b wall_c crag shelf boulder slabrock rubble tunnel mouth hole thorn_a thorn_b thorn_arch cactus spruce tree_a tree_b tree_c far stake line podium carriers falcon blowhole span perch nest egg eelet shells eel eyes jasper dig"
var _asked: Array[String] = []
var _held: Array[Resource] = []


func _ask() -> void:
	for id: String in MODELS.split(" "):
		_asked.append(GameProps.DIR + "gg_%s.glb" % id)
	_asked.append_array(race.call("sounds"))
	for f in _asked:
		ReaderScript.ask(f)


## Are they all in? One is taken a call, and kept for as long as the gorge is.
func _all_in() -> bool:
	while not _asked.is_empty():
		if ReaderScript.status(_asked[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_held.append(ReaderScript.take(_asked.pop_front()))
	return true


var _steps: Array[Callable] = []
var step_ms := PackedInt32Array()
var _sums: Array = []
var _sums_task := -1
## What the worker has laid out: many()'s arguments.
var _lots: Array = []
const SOLIDS := 8


func _begin() -> void:
	if root != null:
		return
	root = Node3D.new()
	root.name = "Gorge"
	add_child(root)
	root.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), o)
	_ask()
	_sums_task = WorkerThreadPool.add_task(_sum_ground)
	ReaderScript.task(_sums_task)
	_steps = [_build_ground]
	for i in SOLIDS:
		_steps.append(_build_solid.bind(i))
	_steps.append_array([_stand_tunnel.bind(MOUTH + AWAY, root), _this_end])
	for id: StringName in [&"gg_wall_a", &"gg_wall_b", &"gg_wall_c", &"gg_crag"]:
		_steps.append(func() -> void: SolidBook.trimesh((_only(id)).mesh))
	for i in 16:
		_steps.append(_stand_lots)
	_steps.append_array([_wall_solids.bind(0), _wall_solids.bind(1), _wall_solids.bind(2), _build_stream, _the_span, _burrow, _far, _bounds])
	_steps.append_array(race.call("pieces"))
	_steps.append_array(story.call("pieces"))
	_steps.append(func() -> void:
		_sums = []
		_faces = {})


func _step() -> void:
	var t0 := Time.get_ticks_usec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(t0, next)
	step_ms.append(roundi((Time.get_ticks_usec() - t0) / 1000.0))
	if step_ms[step_ms.size() - 1] > 25:
		print("GHASTLY_GORGE a slow piece: %d %s, %d ms" % [step_ms.size() - 1, next.get_method(), step_ms[step_ms.size() - 1]])
	if _steps.is_empty():
		_built = true
		print("GHASTLY_GORGE built, ms a piece: ", step_ms)


func _build() -> void:
	_begin()
	while not _asked.is_empty():
		_held.append(ReaderScript.take(_asked.pop_front()))
	while not _steps.is_empty():
		_step()


func show_for_probe(x := 0.0, z := 9.0) -> void:
	_build()
	if not inside:
		step_in(true)
	ranch.call("_place_player", at(x, z, 0.2), -PI * 0.5)


func _exit_tree() -> void:
	if _sums_task >= 0:
		ReaderScript.done(_sums_task)
		WorkerThreadPool.wait_for_task_completion(_sums_task)
		_sums_task = -1


func _sum_ground() -> void:
	var nx := int(SIZE.size.x / STEP) + 1
	var nz := int(SIZE.size.y / STEP) + 1
	var vs := PackedVector3Array()
	vs.resize(nx * nz)
	var cs := PackedColorArray()
	cs.resize(nx * nz)
	var far := PackedFloat32Array()
	far.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := SIZE.position.x + i * STEP
			var z := SIZE.position.y + j * STEP
			var w := way_at(x, z)
			vs[j * nx + i] = Vector3(x, _h(x, z, w), z)
			if z < 0.3 and absf(x) < 4.6:
				# Under the tunnel's floor, which comes up to it.
				vs[j * nx + i].y = -0.05 + minf(0.0, z) * 0.12
			far[j * nx + i] = w.x
			var worn := 0.0
			if z > 2.0 and w.x < 0.0:
				worn = clampf(1.25 - absf(w.x + w.y) / (1.6 + 0.10 * w.y), 0.0, 1.0)
				if z > 9.0 and z < 52.0:
					worn = 1.0 if _ramp(x, z).x < RAMP_W * 0.8 or z < 14.0 and absf(x) < 2.4 else 0.0
			var grass := 1.0 if w.x > 2.0 else clampf(0.85 + w.x * 0.45, 0.0, 0.8) * (0.4 + _noise.get_noise_2d(x * 2.0, z * 2.0) * 2.0)
			if z > 286.0 and w.x < 0.0:
				grass = maxf(grass, 0.62 * smoothstep(286.0, 300.0, z) * (1.0 - worn))
			cs[j * nx + i] = Color(worn, clampf(grass, 0.0, 1.0), 1.0 - smoothstep(0.9, 2.2, _wet(x, z)), smoothstep(-0.9, 0.3, w.x) * (1.0 - smoothstep(2.4, 3.6, w.x)) * (1.0 if z > 9.0 else 0.0))
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	for j in nz:
		for i in nx:
			var l := vs[j * nx + maxi(i - 1, 0)]
			var r := vs[j * nx + mini(i + 1, nx - 1)]
			var u := vs[maxi(j - 1, 0) * nx + i]
			var d := vs[mini(j + 1, nz - 1) * nx + i]
			ns[j * nx + i] = (d - u).cross(r - l).normalized()
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			if far[a] > 27.0 and far[a + nx + 1] > 27.0:
				continue
			for t: Array in [[a, a + 1, a + nx], [a + 1, a + nx + 1, a + nx]]:
				var c: Vector3 = (vs[t[0]] + vs[t[1]] + vs[t[2]]) / 3.0
				# Not across the way in.
				# (But on under the last of the tunnel's floor, which ends at 0: there was a hole to look down between the two.)
				if c.z > -1.6 and absf(c.x) < 2.9:
					pass
				elif c.z < 1.0 and absf(c.x) < 5.4 and c.z > -4.6 or c.z < 0.6 and _under_hill(Vector2(c.x + 16.0, c.z + 28.0)) < 4.0 and c.y < 7.0:
					continue
				for v: int in t:
					idx.append(v)
					faces.append(vs[v])
	_sums = [vs, ns, cs, idx, faces]
	_lay_walls()
	_lay_rest()


func _build_ground() -> void:
	if _sums_task >= 0:
		ReaderScript.done(_sums_task)
		WorkerThreadPool.wait_for_task_completion(_sums_task)
		_sums_task = -1
	else:
		_sum_ground()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _sums[0]
	arr[Mesh.ARRAY_NORMAL] = _sums[1]
	arr[Mesh.ARRAY_COLOR] = _sums[2]
	arr[Mesh.ARRAY_INDEX] = _sums[3]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, ground_mat())
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	mi.mesh = mesh
	root.add_child(mi)


## The ground in so many bodies: the engine sorts a body's triangles in the frame it joins.
func _build_solid(part: int) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	var all: PackedVector3Array = _sums[4]
	var n := ceili(all.size() / 3.0 / SOLIDS) * 3
	sh.set_faces(all.slice(part * n, mini((part + 1) * n, all.size())))
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)


# --- the walls -----------------------------------------------------------------------------------

## Which way is in, from a place by the wall: the yaw of a model whose face is +z.
static func inward(x: float, z: float) -> float:
	var e := 0.4
	var g := Vector2(way_at(x + e, z).x - way_at(x - e, z).x, way_at(x, z + e).x - way_at(x, z - e).x)
	return atan2(-g.x, -g.y)


## Places along both walls, `gap` apart, `out` outside the floor: [x, z, yaw].
static func edge(chain: Array[Vector4], gap: float, out: float) -> Array:
	var all: Array = []
	for side: float in [-1.0, 1.0]:
		var last := Vector2(1e9, 1e9)
		for i in chain.size() - 1:
			var a := Vector2(chain[i].x, chain[i].y)
			var b := Vector2(chain[i + 1].x, chain[i + 1].y)
			var n := maxi(1, int(a.distance_to(b) / 0.5))
			for k in n:
				var c := a.lerp(b, float(k) / n)
				var d := (b - a).normalized()
				var off := Vector2(d.y, -d.x) * side
				var r := 0.5
				while r < 24.0 and way_at(c.x + off.x * r, c.y + off.y * r).x < out:
					r += 0.4
				var p := c + off * r
				if p.distance_to(last) >= gap and way_at(p.x, p.y).x > out - 0.6:
					last = p
					all.append([p.x, p.y, inward(p.x, p.y)])
	return all


## Where each wall model stands: id -> transforms. Also what is solid.
var walls := {}
func _lay_walls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	walls = {&"gg_wall_a": [], &"gg_wall_b": [], &"gg_wall_c": [], &"gg_crag": []}
	var ids: Array[StringName] = [&"gg_wall_a", &"gg_wall_b", &"gg_wall_c"]
	var k := 0
	for chain: Array[Vector4] in [WAY, BURROW]:
		for e: Array in edge(chain, 6.6, 0.9):
			var x: float = e[0]
			var z: float = e[1]
			if chain == WAY and z < 5.0 or chain == BURROW and x > -15.0 or z > END_Z + 1.0:
				continue
			# Where the burrow goes in there is no wall.
			if chain == WAY and x < -9.0 and z > 154.0 and z < 164.5:
				continue
			k += 1
			var id := ids[(k + rng.randi_range(0, 1)) % 3]
			var s := rng.randf_range(0.94, 1.08)
			var base := minf(way_at(x, z).z, LOW)
			var yaw: float = float(e[2]) + rng.randf_range(-0.10, 0.10)
			(walls[id] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s * 1.02, s, s)), Vector3(x, base - 0.2, z)))
			if z > GAP.x - 7.0 and z < GAP.y + 7.0:
				(walls[id] as Array).append(Transform3D(Basis(Vector3.UP, yaw + 0.12).scaled(Vector3(1.05, 1.0, 1.0)), Vector3(x, base - 25.0, z)))
	# The head of it, over and beside the way you came by.
	for q: Array in [[-9.0, 1.2, 0.35, -13.0], [9.0, 1.2, -0.35, -13.0], [0.0, -5.6, 0.0, -13.0]]:
		if absf(q[0]) > 1.0:
			(walls[&"gg_wall_b"] as Array).append(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], q[3], q[1])))
	# The face of the gap itself, both ways.
	for x: float in [-17.0, -10.0, -3.0]:
		(walls[&"gg_wall_c"] as Array).append(Transform3D(Basis(Vector3.UP, 0.0), Vector3(x, -16.9 - 26.2, GAP.x - 0.4)))
		(walls[&"gg_wall_a"] as Array).append(Transform3D(Basis(Vector3.UP, PI), Vector3(x + 2.0, -16.9 - 28.2, GAP.y + 0.4)))
	# And of the shelf.
	for x: float in [-3.4, 3.6, 9.4]:
		(walls[&"gg_wall_a"] as Array).append(Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3(0.9, 0.455, 0.8)), Vector3(x, -13.1, 14.8)))
	# Blocks at their feet.
	for e: Array in edge(WAY, 11.0, -0.6):
		var z: float = e[1]
		var x: float = e[0]
		if z < 22.0 or z > 318.0 or z > 176.0 and z < 236.0 or z > GAP.x - 3.0 and z < GAP.y + 3.0 or x < -5.0 and z < 54.0 or x < -8.0 and z > 150.0 and z < 168.0 or rng.randf() < 0.3:
			continue
		var s := rng.randf_range(0.45, 0.95)
		(walls[&"gg_crag"] as Array).append(Transform3D(Basis(Vector3.UP, float(e[2]) + rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * s), Vector3(x, h(x, z) - 0.15, z)))


## All else there are many of.
func _lay_rest() -> void:
	_lots.clear()
	for id: StringName in walls:
		_lots.append([id, walls[id], 330.0, true])
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var trees := {&"gg_tree_a": [], &"gg_tree_b": [], &"gg_tree_c": [], &"gg_spruce": []}
	for i in 1500:
		var x := rng.randf_range(-58, 58)
		var z := rng.randf_range(-16, 326)
		var w := way_at(x, z)
		if w.x < 3.6 or w.x > 24.0 or z > END_Z - 1.0:
			continue
		# Thick at the edge, where they are seen from below.
		if rng.randf() > (0.62 if w.x < 9.0 else 0.22):
			continue
		var y := _h(x, z, w)
		if y < -13.0 + 8.0 - 4.0:
			continue
		var id: StringName = [&"gg_tree_a", &"gg_tree_b", &"gg_tree_c", &"gg_spruce", &"gg_spruce"][rng.randi() % 5]
		var s := rng.randf_range(0.85, 1.5)
		(trees[id] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(x, y - 0.2, z)))
	for id: StringName in [&"gg_tree_a", &"gg_tree_b", &"gg_tree_c", &"gg_spruce"]:
		_lots.append([id, trees[id], 200.0, false])
	# On the floor: tufts, bushes and stones, off the worn way and out of the water.
	var tufts: Array = []
	var bushes: Array = []
	var stones: Array = []
	for i in 2600:
		var z := rng.randf_range(8, 318)
		var m := way_at(0.0, z)
		var x := rng.randf_range(-24, 24)
		m = way_at(x, z)
		if m.x > -0.3 or _wet(x, z) < 1.9 or z > GAP.x - 2.0 and z < GAP.y + 2.0 or z > 12.0 and z < 19.0:
			continue
		var by_wall := m.x > -2.4
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), Vector3(x, h(x, z) - 0.03, z))
		if by_wall or rng.randf() < 0.2:
			# (No bush where a scene looks across the floor.)
			var clear := z > 294.0 or z > 240.0 and z < 262.0 or z > 44.0 and z < 63.0
			(tufts if clear or rng.randf() < 0.8 else bushes).append(t)
		elif rng.randf() < 0.12 and absf(m.x + m.y) > 2.0:
			stones.append(Transform3D(t.basis.scaled(Vector3.ONE * 0.16), t.origin + Vector3(0, 0.08, 0)))
	_lots.append([&"wild_tuft", tufts, 70.0, false])
	_lots.append([&"wild_bush", bushes, 90.0, false])
	_lots.append([&"gg_boulder", stones, 60.0, false])


func _stand_lots() -> void:
	if not _lots.is_empty():
		callv("many", _lots.pop_front())


static func _only(id: StringName) -> MeshInstance3D:
	var n := GameProps.make(id)
	var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mi.get_parent().remove_child(mi)
	mi.owner = null
	n.free()
	mi.queue_free()
	return mi


## Many of one model, in 40 m lengths, so only the near ones are drawn.
func many(id: StringName, xfs: Array, reach := 90.0, shadow := false) -> void:
	if xfs.is_empty():
		return
	var src := GameProps.make(id)
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var by := {}
		for xf: Transform3D in xfs:
			var k := floori(xf.origin.z / 40.0)
			if not by.has(k):
				by[k] = []
			(by[k] as Array).append(xf * mi.transform)
		for k: int in by:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = (by[k] as Array).size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, by[k][i])
			(preload("res://systems/placed.gd")).keep(mm, by[k])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d" % [id, k]
			mmi.multimesh = mm
			mmi.material_override = mi.get_surface_override_material(0)
			mmi.visibility_range_end = reach + 28.0
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mmi)
	src.free()


## What you see of the walls is what stops you, and the lens.
func _wall_solids(part: int) -> void:
	var body := StaticBody3D.new()
	body.name = "Walls%d" % part
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var n := 0
	for id: StringName in walls:
		var sh := SolidBook.trimesh(_only(id).mesh)
		for xf: Transform3D in walls[id]:
			n += 1
			if n % 3 != part:
				continue
			var cs := CollisionShape3D.new()
			cs.shape = sh
			cs.transform = xf
			body.add_child(cs)
	# (Whole: one more shape on a body already out there has it looked at all over again.)
	root.add_child(body)


## How far to the first slab from the middle of the way at `z`, toward the `side` wall, round a hole `y` up: what stands out most.
var _faces := {}
func wall_front(z: float, y: float, side: float) -> float:
	var c := way(along(Vector2(0, z)))
	var near := []
	for id: StringName in walls:
		for xf: Transform3D in walls[id]:
			if absf(xf.origin.z - z) > 8.0 or (xf.origin.x - c.x) * side < 0.0:
				continue
			if not _faces.has(id):
				var mesh := _only(id).mesh
				_faces[id] = [mesh.generate_triangle_mesh(), mesh.get_aabb()]
			var box: AABB = xf * (_faces[id][1] as AABB)
			if box.position.z > z + 1.6 or box.end.z < z - 1.6 or box.position.y > y + 1.6 or box.end.y < y - 1.2:
				continue
			near.append([xf.affine_inverse(), _faces[id][0]])
	var best := 99.0
	for q: Vector2 in [Vector2.ZERO, Vector2(1.1, 0.8), Vector2(-1.1, 0.8), Vector2(1.1, -0.6), Vector2(-1.1, -0.6), Vector2(0.0, 1.5), Vector2(0.55, 0.3), Vector2(-0.55, 0.3), Vector2(1.5, 0.1), Vector2(-1.5, 0.1), Vector2(0.4, -1.1), Vector2(-0.4, -1.1), Vector2(0.6, 1.3), Vector2(-0.6, 1.3)]:
		var from := Vector3(c.x, y + q.y, z + q.x)
		for n: Array in near:
			var a: Vector3 = (n[0] as Transform3D) * from
			var d: Vector3 = (n[0] as Transform3D).basis * Vector3(side, 0, 0)
			var hit: Dictionary = (n[1] as TriangleMesh).intersect_ray(a, d.normalized())
			if not hit.is_empty():
				best = minf(best, ((hit.position as Vector3) - a).length() / d.length())
	return best


# --- the rest of it --------------------------------------------------------------------------------

func put(id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, solid := true, up := 0.0) -> Node3D:
	var n := GameProps.make(id)
	root.add_child(n)
	n.position = Vector3(x, h(x, z) + up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	if solid:
		_solid(n, LayersScript.PROPS)
	return n


## The cleft from its other side.
func _this_end() -> void:
	var m := put(&"gg_mouth", 0.0, 0.0, PI, 1.0, true)
	m.position = Vector3(0, -0.05, 1.0)
	var top := put(&"gg_slabrock", 0.0, 0.0, 0.1, 1.0, false)
	top.position = Vector3(-0.4, 9.4, 0.2)
	top.scale = Vector3(2.7, 1.9, 1.8)
	var by := put(&"gg_slabrock", 0.0, 0.0, 2.9, 1.0, false)
	by.position = Vector3(1.6, 11.3, -0.6)
	by.scale = Vector3(2.9, 1.8, 2.0)


func _build_stream() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array = []
	var gone := 0.0
	var n := int((STREAM.y + 0.6 - STREAM.x) / 1.1)
	for i in n + 1:
		var z := STREAM.x + (STREAM.y + 0.6 - STREAM.x) * i / n
		var c := stream(z)
		var y := way_at(c, z).z - 0.16
		var d := Vector2(stream(z + 0.5) - stream(z - 0.5), 1.0).normalized()
		var w := 1.25 * smoothstep(-0.2, 5.0, z - STREAM.x) + 0.12 * sin(z * 0.9)
		gone += 1.1
		var row: Array = []
		for k in 3:
			var u := k * 0.5
			row.append([Vector3(c + d.y * w * (u * 2.0 - 1.0), y, z - d.x * w * (u * 2.0 - 1.0)), Vector2(u, gone)])
		if not last.is_empty():
			for k in 2:
				for v: Array in [last[k], last[k + 1], row[k], last[k + 1], row[k + 1], row[k]]:
					st.set_normal(Vector3.UP)
					st.set_uv(v[1])
					st.add_vertex(v[0])
		last = row
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = st.commit()
	mi.material_override = water_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# And over the edge.
	var c := stream(STREAM.y)
	var top := way_at(c, STREAM.y).z - 0.16
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	last = []
	for i in 15:
		var t := i / 14.0
		var row: Array = []
		for k in 3:
			var u := k * 0.5
			row.append([Vector3(c + 1.25 * (1.0 + t * 0.5) * (u * 2.0 - 1.0), top - 26.0 * t * t, STREAM.y + 0.5 + 3.4 * t), Vector2(u, 26.0 * t * t)])
		if not last.is_empty():
			for k in 2:
				for v: Array in [last[k], last[k + 1], row[k], last[k + 1], row[k + 1], row[k]]:
					st.set_normal(Vector3(0, 0.3, 0.95))
					st.set_uv(v[1])
					st.add_vertex(v[0])
		last = row
	mi = MeshInstance3D.new()
	mi.name = "Fall"
	mi.mesh = st.commit()
	mi.material_override = water_mat(1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _the_span() -> void:
	span = put(&"gg_span", SPAN.x, SPAN.y, 0.0, 1.0, true)
	span.position.y = way_at(SPAN.x, GAP.x - 2.0).z + 0.10


## The one hole you can walk into, and a roof of slabs over the way to it.
func _burrow() -> void:
	var rim := put(&"gg_hole", -13.6, 159.4, PI * 0.5 + 0.35, 1.12, false, 1.25)
	(rim.find_child("Dark", true, false) as Node3D).queue_free()
	for q: Array in [[-15.6, 160.6, 4.3, 0.2, 1.5], [-18.4, 161.8, 4.2, 0.9, 1.6], [-21.2, 162.8, 4.5, 0.4, 1.7], [-24.0, 163.6, 6.2, 0.1, 1.9], [-23.6, 167.6, 7.4, 1.2, 2.0], [-28.0, 169.4, 8.4, 0.5, 2.1], [-31.4, 162.0, 8.8, 0.8, 2.0]]:
		var s := put(&"gg_slabrock", q[0], q[1], q[3], q[4], false)
		s.position.y = -15.2 + float(q[2])
		_solid(s, LayersScript.PROPS)
	put(&"gg_thorn_a", -9.6, 160.4, 1.1, 0.85, true, -0.1)
	put(&"gg_thorn_b", -10.8, 154.0, 1.7, 1.0, true, -0.1)


func _far() -> void:
	var f := GameProps.make(&"gg_far")
	root.add_child(f)
	f.position = Vector3(-4, -34, 200)
	for mi: GeometryInstance3D in f.find_children("*", "GeometryInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nopony walks off the end of it, nor along the tops of the walls.
func _bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	root.add_child(body)
	for b: Array in [[Vector3(-4, 0, END_Z + 0.5), Vector3(60, 80, 1)]]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[1]
		cs.shape = box
		cs.position = b[0]
		body.add_child(cs)
