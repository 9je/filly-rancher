extends Node3D
## THE CRYSTAL CAVES (docs/AREA_CAVES.md): the mine in the foot of the north-east mountain, and the
## place it goes to. Built on world/deep_everfree.gd's pattern: two copies of one tunnel, and at the
## middle of its S, where neither end can be seen, the player is moved from the one to the other.
##
## THE PLACE'S OWN MEASURE: z runs in from the tunnel's end, x to the side, y up. In the world z is
## east and x is north (at(), local()).
##
## MIRRORS ARE ROOMS. Behind each looking glass the ground really is there again, folded over at the
## glass (fold()), and what stands in front of it stands behind it too, turned over (_twins()).
##
## What light does in here is world/cave_light.gd; who is in here, world/caves_story.gd.

const SolidBook := preload("res://systems/solid_book.gd")
const ReaderScript := preload("res://systems/reader.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const LightScript := preload("res://world/cave_light.gd")
const StoryScript := preload("res://world/caves_story.gd")

const MOUTH := Vector3(88.0, 1.2, -106.0)
## Far to the east: Appleloosa has the ground from x 750 to 1050 up there (appleloosa.gd O).
const AWAY := Vector3(2400.0, 0.0, -600.0)
const PAST_X := 500.0
const PAST_Z := -400.0
## tools/blender_props/props_everfree.py TUNNEL, turned to run east.
const TUNNEL: Array[Vector2] = [Vector2(0, 0), Vector2(0, 5), Vector2(1.2, 9), Vector2(5, 12.2), Vector2(8, 14),
	Vector2(11, 15.8), Vector2(14.8, 19), Vector2(16, 23), Vector2(16, 28)]
const TMID := Vector2(8, 14)
const TWAY := Vector2(0.857, 0.514)
const CLIMB := 0.036

## The way through: x, z, half the floor's width, how high the roof is.
const WAY: Array[Vector4] = [Vector4(0, -3, 2.4, 4.6), Vector4(0, 3, 3.0, 5.0), Vector4(0, 9, 8.0, 8.0), Vector4(0, 21, 8.6, 9.5), Vector4(0, 27, 4.0, 6.5),
	Vector4(0, 32, 2.6, 5.0), Vector4(1, 38, 2.8, 5.5), Vector4(-2, 44, 9.0, 12.0), Vector4(-3, 50, 11.0, 17.0), Vector4(-3.5, 66, 11.5, 18.0), Vector4(-2, 69, 13.0, 18.5), Vector4(-2, 83, 13.0, 18.5), Vector4(-3.5, 86, 11.0, 15.0), Vector4(-1, 90, 8.0, 11.0),
	Vector4(0, 95, 2.8, 5.5), Vector4(0, 100, 2.8, 5.5), Vector4(0, 105, 8.6, 8.5), Vector4(0, 125, 8.6, 9.5), Vector4(0, 130, 2.8, 5.5), Vector4(0, 138, 2.8, 6.0),
	Vector4(0, 145, 11.0, 18.0), Vector4(0, 152, 18.5, 28.0), Vector4(0, 163, 22.0, 33.0), Vector4(0, 173, 18.0, 28.0), Vector4(0, 180, 8.0, 15.0), Vector4(0, 184, 2.6, 5.5), Vector4(0, 190, 4.6, 6.5),
	Vector4(0, 194, 4.4, 6.0)]
## The glasses: the plane x, and from where to where in z.
const GLASS: Array[Vector3] = [Vector3(-8.5, 17.6, 20.4), Vector3(11.0, 68.6, 83.4), Vector3(8.0, 97.0, 133.0)]
## Behind each, the ground is turned over at it a little further than the glass goes.
const FOLDS: Array[Vector2] = [Vector2(17.6, 20.4), Vector2(58.0, 92.0), Vector2(97.0, 133.0)]
## The two gaps in the Split, and the middle ledge's half width.
const GAPS: Array[Vector2] = [Vector2(50.5, 59.5), Vector2(68.5, 83.5)]
const LEDGE := 7.5
const DEEP := 22.0
const BOWL := 4.0
## Where each room ends, for its colors.
const ENDS: Array[float] = [35.0, 97.0, 133.0, 187.0, 400.0]
const HUE_A: Array[Color] = [Color(0.22, 0.80, 0.76), Color(0.95, 0.36, 0.70), Color(0.52, 0.86, 1.0), Color(0.70, 0.62, 1.0), Color(0.74, 0.50, 0.96)]
const HUE_B: Array[Color] = [Color(1.0, 0.70, 0.28), Color(0.55, 0.42, 0.96), Color(0.52, 0.95, 0.76), Color(1.0, 0.62, 0.76), Color(0.96, 0.64, 0.86)]
const ROCK: Array[Color] = [Color(0.50, 0.43, 0.40), Color(0.42, 0.33, 0.56), Color(0.36, 0.50, 0.64), Color(0.38, 0.36, 0.62), Color(0.48, 0.46, 0.58)]
## Air by room: fog, fill, sun.
const AIR: Array = [[Color(0.10, 0.13, 0.17), Color(0.84, 0.86, 0.94), Color(1.0, 0.95, 0.85)], [Color(0.13, 0.08, 0.22), Color(0.86, 0.82, 0.98), Color(1.0, 0.92, 0.96)],
	[Color(0.10, 0.19, 0.25), Color(0.82, 0.92, 1.0), Color(0.96, 0.98, 1.0)], [Color(0.10, 0.08, 0.22), Color(0.88, 0.86, 1.0), Color(1.0, 0.95, 0.98)],
	[Color(0.08, 0.08, 0.12), Color(0.86, 0.86, 0.94), Color(0.98, 0.96, 1.0)]]
const SIZE := Rect2(-32.0, -4.0, 74.0, 213.0)
## The big glass at the very end, across the way: behind it the nook lies again.
const END_GLASS := 195.6
const STEP := 1.2

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
var inside := false
var light: Node3D
var story: Node3D
var o := Vector3.ZERO
## All that stands in here hangs from this: its z is the way in.
var root: Node3D
var rock_mat: ShaderMaterial
var ground_mat: ShaderMaterial
var gem_mat: ShaderMaterial
## The great one's own copy: it can ask for the light (cave_light.gd _shine).
var heart_mat: ShaderMaterial
var _before: Object
var _noise := FastNoiseLite.new()
var _built := false
var _outs: Array[Node3D] = []
var _last_look := Vector3(-1, -1, -1)
## What stands before a glass, to stand again behind it: one holder a glass.
var _front: Array[Node3D] = []


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "CrystalCaves"
	ranch = ranch_
	player = player_
	rnl = rnl_
	_noise.seed = 19
	_noise.frequency = 0.11
	o = MOUTH + AWAY + Vector3(28.0, 28.0 * CLIMB, -16.0)
	_before = rnl.get("beyond")
	rnl.set("beyond", self)
	_materials()
	_stand_tunnel(MOUTH, self)
	var m := GameProps.make(&"cv_mouth")
	add_child(m)
	m.global_position = MOUTH
	m.rotation.y = PI * 0.5
	dress(m, false)
	_solid(m, LayersScript.PROPS)
	light = LightScript.new()
	add_child(light)
	light.call("setup", self, ranch, player)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)


# --- where things are -------------------------------------------------------------------------

## From the caves' own measure to the world's.
func at(x: float, z: float, up := 0.0) -> Vector3:
	return o + Vector3(z, h(x, z) + up, -x)


func place(l: Vector3) -> Vector3:
	return o + Vector3(l.z, l.y, -l.x)


func local(w: Vector3) -> Vector3:
	var d := w - o
	return Vector3(-d.z, d.y, d.x)


static func dir_to_world(d: Vector3) -> Vector3:
	return Vector3(d.z, d.y, -d.x)


static func dir_to_local(d: Vector3) -> Vector3:
	return Vector3(-d.z, d.y, d.x)


## Behind a glass is the front of it again.
static func fold(x: float, z: float) -> float:
	for i in GLASS.size():
		var g := GLASS[i]
		if z > FOLDS[i].x and z < FOLDS[i].y and (x > g.x if i > 0 else x < g.x):
			return 2.0 * g.x - x
	return x


## How far outside the floor, and the roof's height there.
static func way_at(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var best := Vector3(1e9, 5.0, 5.0)
	for i in WAY.size() - 1:
		var a := Vector2(WAY[i].x, WAY[i].y)
		var ab := Vector2(WAY[i + 1].x, WAY[i + 1].y) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		var w := lerpf(WAY[i].z, WAY[i + 1].z, t)
		if d - w < best.x:
			best = Vector3(d - w, w, lerpf(WAY[i].w, WAY[i + 1].w, t))
	return best


static func base(z: float) -> float:
	return -BOWL * smoothstep(144.8, 151.8, z)


static func gap(x: float, z: float) -> float:
	var g := 0.0
	for v in GAPS:
		g = maxf(g, smoothstep(v.x - 0.5, v.x + 0.6, z) * (1.0 - smoothstep(v.y - 0.6, v.y + 0.5, z)))
	if z > GAPS[0].x and z < GAPS[1].y:
		g = maxf(g, smoothstep(LEDGE - 0.4, LEDGE + 0.8, absf(x)))
	return g


## The floor.
func h(x: float, z: float) -> float:
	x = fold(x, z)
	z = END_GLASS - absf(z - END_GLASS)
	var w := way_at(x, z)
	var y := base(z) + _noise.get_noise_2d(x, z) * 0.22 * smoothstep(2.0, 7.0, z)
	y -= (DEEP + _noise.get_noise_2d(x * 2.0, z) * 3.0) * gap(x, z)
	if w.x > 0.0:
		var k := clampf(w.x / 3.4, 0.0, 1.0)
		y += (w.z * 0.9 + 4.0 + (DEEP if y < -DEEP * 0.6 else 0.0)) * k * k * (3.0 - 2.0 * k) + _noise.get_noise_2d(x * 2.0 + 60.0, z * 2.0) * 1.2 * k
	return y


## The roof.
func roof(x: float, z: float) -> float:
	x = fold(x, z)
	z = END_GLASS - absf(z - END_GLASS)
	var w := way_at(x, z)
	var t := clampf((w.x + w.y) / (w.y + 2.0), 0.0, 1.3)
	return base(z) + w.z * (1.0 - 0.52 * t * t * t) + _noise.get_noise_2d(x * 1.4 - 40.0, z * 1.4) * w.z * 0.09


## What rnl_world asks (ground past x 500): ours, or the wood's.
func ground(x: float, z: float) -> float:
	if z > PAST_Z:
		return float(_before.call("ground", x, z)) if _before != null else 0.0
	var l := local(Vector3(x, 0, z))
	if l.z < 0.0:
		return MOUTH.y + clampf(28.0 + l.z, 0.0, 28.0) * CLIMB
	return o.y + h(l.x, l.z)


# --- the look -----------------------------------------------------------------------------------

func _materials() -> void:
	var pal := load(GameProps.DIR + "palette.png")
	rock_mat = _cave_mat("cave_rock", pal)
	ground_mat = _cave_mat("cave_rock", pal)
	ground_mat.set_shader_parameter(&"by_vertex", true)
	gem_mat = _cave_mat("cave_gem", pal)
	for m: ShaderMaterial in [rock_mat, ground_mat]:
		m.set_shader_parameter(&"ahead_swatches", ToonStyler.PALETTES["m_pal"])
	for m: ShaderMaterial in [rock_mat, gem_mat]:
		m.next_pass = ToonStyler.make_outline(Color.WHITE, pal, 1.1, 60.0)
		(m.next_pass as ShaderMaterial).set_shader_parameter(&"lens_gone", 5.5)


func _cave_mat(shader: String, pal: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter(&"albedo_texture", pal)
	m.set_shader_parameter(&"cave_o", o)
	m.set_shader_parameter(&"hue_a", PackedColorArray(HUE_A))
	m.set_shader_parameter(&"hue_b", PackedColorArray(HUE_B))
	m.set_shader_parameter(&"rock_hue", PackedColorArray(ROCK))
	m.set_shader_parameter(&"room_end", PackedFloat32Array(ENDS))
	return m


## A crystal with a waking and maybe a color of its own.
func own_gem(hue := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := gem_mat.duplicate() as ShaderMaterial
	m.set_shader_parameter(&"own_hue", hue)
	m.set_shader_parameter(&"own_wake", 0.0)
	return m


## Behind the loading screen (systems/shader_warmup.gd): every model of the caves drawn once in the caves'
## own rock and crystal, alone and in a crowd, and a pane and a beam. The first gate held a frame 1.5 s.
static func warm(on: Node3D) -> void:
	var c: Node = (load("res://world/crystal_caves.gd") as GDScript).new()
	c.call("_materials")
	var ids := MODELS.split(" ")
	for i in ids.size():
		for crowd in 2:
			var n := GameProps.make(StringName("cv_" + ids[i]))
			c.call("dress", n)
			on.add_child(n)
			n.position = Vector3((i % 8 - 3.5) * 0.9, 0.4 + 0.3 * crowd, -4.0 - (i / 8) * 1.2)
			n.scale = Vector3.ONE * 0.12
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) if crowd == 1 else []:
				_crowd(mi, mi.get_surface_override_material(0))
	var ferns := GameProps.make(&"ef_fern")
	on.add_child(ferns)
	ferns.position = Vector3(0, 0.4, -3.4)
	for mi: MeshInstance3D in ferns.find_children("*", "MeshInstance3D", true, false):
		_crowd(mi, c.get("rock_mat"))
	var sheet := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]:
		st.set_color(Color.WHITE)
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	sheet.mesh = st.commit()
	sheet.material_override = c.get("ground_mat")
	on.add_child(sheet)
	sheet.position = Vector3(0, 0.6, -3.6)
	for shader: String in ["cave_glass", "cave_beam"]:
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new() if shader == "cave_glass" else CylinderMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(q)
		q.position = Vector3(0, 0.6, -3.2)
		q.scale = Vector3.ONE * 0.3
	c.free()


static func _crowd(mi: MeshInstance3D, mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mi.get_parent().add_child(mmi)
	mmi.transform = mi.transform
	mi.visible = false


## Crystal parts in crystal; and in the caves (`all`) the stone in the caves' stone.
func dress(n: Node3D, all := true, gem: Material = null) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Gem"):
			mi.set_surface_override_material(0, gem if gem != null else gem_mat)
		elif all:
			mi.set_surface_override_material(0, rock_mat)


# --- the ground -----------------------------------------------------------------------------

var _sums: Array = []
var _sums_task := -1


func _sum_ground() -> void:
	_spots()
	for k in 3:
		_walls(k)
	_shards(&"cv_shard_a", 150, 1)
	_shards(&"cv_shard_b", 90, 2)
	_shards(&"cv_shard_c", 150, 3)
	_teeth()
	_hang()
	_sums = [_sum_sheet(false), _sum_sheet(true)]


func _sum_sheet(over: bool) -> Array:
	var nx := int(SIZE.size.x / STEP) + 1
	var nz := int(SIZE.size.y / STEP) + 1
	var vs := PackedVector3Array()
	vs.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := SIZE.position.x + i * STEP
			var z := SIZE.position.y + j * STEP
			vs[j * nx + i] = Vector3(x, roof(x, z) if over else h(x, z), z)
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var oc := PackedColorArray()
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			for t: Array in [[a, a + 1, a + nx], [a + 1, a + nx + 1, a + nx]]:
				var p0 := vs[t[0]]
				var p1 := vs[t[1]]
				var p2 := vs[t[2]]
				var c := (p0 + p1 + p2) / 3.0
				if c.z < -0.4:
					continue
				var w := way_at(fold(c.x, c.z), c.z)
				if w.x > 6.5:
					continue
				var n := (p1 - p0).cross(p2 - p0).normalized()
				if n.y < 0.0:
					n = -n
				# Flat facets: chunky, like the props.
				var col := Color(0.42, 0.42, 0.47)
				var r := absf(sin(c.x * 12.9 + c.z * 78.2)) * 0.06
				if over:
					col = Color(0.26, 0.26, 0.32)
				elif n.y < 0.75:
					col = Color(0.30, 0.30, 0.36)
				elif c.z < 31.0 and absf(c.x) < 1.7:
					col = Color(0.45, 0.36, 0.29)
				elif c.z < 24.0 and _noise.get_noise_2d(c.x * 3.0, c.z * 3.0) > 0.12:
					# Valley moss, a little way in.
					col = Color(0.36, 0.50, 0.28)
				col = Color(col.r + r, col.g + r, col.b + r)
				for p: Vector3 in ([p0, p1, p2] if not over else [p0, p2, p1]):
					ov.append(p)
					on.append(-n if over else n)
					oc.append(col)
	return [ov, on, oc]


func _build_sheet(which: int) -> void:
	if _sums_task >= 0:
		ReaderScript.done(_sums_task)
		WorkerThreadPool.wait_for_task_completion(_sums_task)
		_sums_task = -1
	elif _sums.is_empty():
		_sum_ground()
	var s: Array = _sums[which]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = s[0]
	arr[Mesh.ARRAY_NORMAL] = s[1]
	arr[Mesh.ARRAY_COLOR] = s[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, ground_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Roof" if which == 1 else "Floor"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _build_solid(which: int) -> void:
	var body := StaticBody3D.new()
	body.name = "RoofSolid" if which == 1 else "FloorSolid"
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(_sums[which][0])
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)


# --- the tunnel -----------------------------------------------------------------------------

func _solid(n: Node3D, layer: int) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in ["Out", "Roots", "GemRoot"]:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = SolidBook.trimesh(mi.mesh)
		body.add_child(cs)
		mi.add_child(body)


## A tunnel's Out, the earth over it, stops her from outside only: she walked in through the hillside
## and stood between two skins (world scan, 2026-12-24). Also world/tide_beach.gd's.
static func _earth(t: Node3D) -> void:
	var out := t.find_child("Out", true, false) as MeshInstance3D
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = SolidBook.trimesh(out.mesh, false)
	body.add_child(cs)
	out.add_child(body)


func _stand_tunnel(foot: Vector3, on: Node3D) -> void:
	var t := GameProps.make(&"cv_tunnel")
	on.add_child(t)
	t.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -atan(CLIMB)), foot + Vector3(0, 0.1, 0))
	# The two must be alike to the last crystal.
	var g := own_gem(HUE_A[0])
	g.set_shader_parameter(&"own_wake", 1.0)
	dress(t, false, g)
	_solid(t, LayersScript.TERRAIN)
	_earth(t)
	_outs.append(t.find_child("Out", true, false) as Node3D)


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var p := player.global_position
	if root == null and absf(p.x - MOUTH.x) < 85.0 and absf(p.z - MOUTH.z) < 85.0 and (bool(story.call("is_open")) or bool(story.call("due"))):
		_begin()
	elif not _steps.is_empty() and PiecePace.may() and not Cinematic.is_playing() and (_sums_task < 0 or WorkerThreadPool.is_task_completed(_sums_task)) and _all_in():
		_step()
	var a := MOUTH + (AWAY if p.x > PAST_X else Vector3.ZERO)
	var q := Vector2(-(p.z - a.z), p.x - a.x)
	if q.x > -4.0 and q.x < 20.0 and q.y > 3.0 and q.y < 25.0 and absf(p.y - a.y) < 6.0 and (p.x < PAST_X or p.z < PAST_Z):
		var past := (q - TMID).dot(TWAY)
		if not _built and past > -14.0:
			_build()
		# (In the tunnel, and it open. Till 2026-12-26 the hill took in anypony who came by beside it, up to 15 m off and the
		# crystal still whole: no floor of ours there, no walls, till she happened back over the line. Owner: "you can walk
		# through walls", "disappeared shortly after". scenes/test/hill_leak.gd)
		if not inside and past > 0.4 and bool(story.call("is_open")) and _in_tunnel(q):
			_cross(AWAY, true)
		elif inside and past < -0.4:
			_cross(-AWAY, false)
	_look(p)


static func _in_tunnel(q: Vector2, near := 2.25) -> bool:
	for i in TUNNEL.size() - 1:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, TUNNEL[i], TUNNEL[i + 1])) < near:
			return true
	return false


func _cross(by: Vector3, now_in: bool) -> void:
	inside = now_in
	player.global_position += by
	player.reset_physics_interpolation()
	step_in(now_in)


## The valley away, or back.
func step_in(on: bool) -> void:
	inside = on
	(rnl as Node3D).visible = not on
	for hill: Node in [ranch.find_child("ValleyFrame", true, false)]:
		if hill is Node3D:
			(hill as Node3D).visible = not on
	if ranch.has_method("in_the_caves"):
		ranch.call("in_the_caves", on)


## How far under she is: the light goes over steps, never at once.
var _lit := 0.0
func _look(p: Vector3) -> void:
	var a := MOUTH + (AWAY if inside else Vector3.ZERO)
	var z := clampf((p.x - a.x) / 28.0, 0.0, 1.0) if p.x > a.x - 1.0 and absf(p.z - a.z + 8.0) < 13.0 and absf(p.y - a.y) < 6.0 else 0.0
	if inside and p.x >= a.x + 28.0:
		z = 1.0
	if not inside and z <= 0.0 and _last_look.x <= 0.0:
		return
	var under := smoothstep(0.35, 0.65, z)
	var dark := smoothstep(0.05, 0.3, z) * (1.0 - smoothstep(0.7, 0.95, z))
	var l := local(p)
	_lit = move_toward(_lit, float(light.call("lit_at", l.z)) if inside else 0.0, get_physics_process_delta_time() * 0.7)
	var out_ := float(light.get("dark")) if inside else 0.0
	var now := Vector3(under, dark, l.z * 0.02 + _lit + out_ * 3.0)
	if now.distance_to(_last_look) < 0.003:
		return
	_last_look = now
	# What stands before the glass, and again behind it, only while it can be seen from here.
	for i in FOLDS.size():
		var near := l.z > FOLDS[i].x - 62.0 and l.z < FOLDS[i].y + 22.0
		if i < _front.size():
			_front[i].visible = l.z < FOLDS[i].y + 46.0
		if behind.has(i):
			(behind[i] as Node3D).visible = near
	for n in _outs:
		if is_instance_valid(n):
			n.visible = dark <= 0.0 and not inside
	var sky: Object = ranch.get("sky_rig")
	if sky != null:
		sky.call("set_under", under, dark, _dim(_air(l.z), out_))


## With every light in it out: you see your own hooves, and a little more.
static func _dim(a: Dictionary, k: float) -> Dictionary:
	if k > 0.0:
		a.fog = (a.fog as Color).lerp(Color(0.015, 0.015, 0.035), k)
		a.fill_energy = lerpf(a.fill_energy, 0.15, k)
		a.sun_energy = lerpf(a.sun_energy, 0.14, k)
		a.fog_begin = lerpf(14.0, 4.5, k)
		a.fog_end = lerpf(a.fog_end, 13.0, k)
		a.out = k
	return a


func _air(z: float) -> Dictionary:
	var i := 0
	while i < 4 and z > ENDS[i]:
		i += 1
	var j := mini(i + 1, 4)
	var k := smoothstep(ENDS[i] - 5.0, ENDS[i] + 1.0, z)
	var fog: Color = (AIR[i][0] as Color).lerp(AIR[j][0], k)
	return {"fog": fog.lerp(fog.lightened(0.22), _lit), "fill": (AIR[i][1] as Color).lerp(AIR[j][1], k), "sun": (AIR[i][2] as Color).lerp(AIR[j][2], k),
		"fill_energy": lerpf(0.40, 0.66, _lit), "sun_energy": lerpf(0.42, 0.66, _lit), "fog_end": lerpf(70.0, 130.0, _lit)}


# --- building it --------------------------------------------------------------------------------

## Read off the disk ahead, on their own threads: the first of each, asked for as it was stood up, held a
## frame for half a second and more on a cold disk.
const MODELS := "big bouquet cart crate den eyes gate geode geode_half heart hollow mouth pane pebbles plug post props roots shard_a shard_b shard_c step stump tooth track tunnel turner wall_a wall_b wall_c"
const SOUNDS := "beam bite_1 bite_2 bite_3 cart clack clack_in fall gate glass grow_1 grow_2 grow_3 grow_4 heart lean patter shatter stone tick wake_1 wake_2 wake_3 wake_4 wake_5"
var _asked: Array[String] = []
var _held: Array[Resource] = []


func _ask() -> void:
	for id: String in MODELS.split(" "):
		_asked.append(GameProps.DIR + "cv_%s.glb" % id)
	_asked.append(GameProps.DIR + "ef_fern.glb")
	for id: String in SOUNDS.split(" "):
		_asked.append("res://assets/audio/scenes/caves/%s.wav" % id)
	for f in _asked:
		ReaderScript.ask(f)


## Are they all in? One is taken a call, and kept for as long as the caves are.
func _all_in() -> bool:
	while not _asked.is_empty():
		if ReaderScript.status(_asked[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_held.append(ReaderScript.take(_asked.pop_front()))
	return true


var _steps: Array[Callable] = []
var step_ms := PackedInt32Array()


func _begin() -> void:
	if root != null:
		return
	root = Node3D.new()
	root.name = "Caves"
	add_child(root)
	root.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), o)
	for i in GLASS.size():
		var f := Node3D.new()
		f.name = "Front%d" % i
		root.add_child(f)
		_front.append(f)
	_ask()
	_sums_task = WorkerThreadPool.add_task(_sum_ground)
	ReaderScript.task(_sums_task)
	# Her body put together ahead (it took 90 ms on the spot).
	PonyVisuals.order(load("res://data/ponies/marblepie.tres"))
	_steps = [_build_sheet.bind(0), _build_solid.bind(0), _build_sheet.bind(1), _build_solid.bind(1), _stand_tunnel.bind(MOUTH + AWAY, root), _stand_lots, _stand_lots, _stand_lots, _stand_lots, _stand_lots, _stand_lots, _stand_lots, _stand_lots, _bigs, _geode, _old_workings, _old_roots, _old_ferns, _split, _looking_room, _heart, _curtains]
	_steps.append_array(light.call("pieces"))
	_steps.append_array(story.call("pieces"))
	for i in GLASS.size():
		_steps.append(_twins.bind(i))
	_steps.append(func() -> void: _sums = [])


func _step() -> void:
	var from := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(from, next)
	step_ms.append(Time.get_ticks_msec() - t0)
	if step_ms[step_ms.size() - 1] > 30:
		print("CRYSTAL_CAVES a slow piece: %d, %d ms" % [step_ms.size() - 1, step_ms[step_ms.size() - 1]])
	if _steps.is_empty():
		_built = true
		print("CRYSTAL_CAVES built, ms a piece: ", step_ms)


func _build() -> void:
	_begin()
	# Wait for what is still being read: loaded here and on its own thread at once, a model could come
	# out empty (the pane did, once in three runs of the probes).
	while not _asked.is_empty():
		_held.append(ReaderScript.take(_asked.pop_front()))
	while not _steps.is_empty():
		_step()


## Which glass something stands in front of, or the caves at large.
func holder(x: float, z: float) -> Node3D:
	for i in GLASS.size():
		var g := GLASS[i]
		var in_front := x < g.x if i > 0 else x > g.x
		if z > FOLDS[i].x - (1.5 if i == 0 else 0.0) and z < FOLDS[i].y + (1.5 if i == 0 else 0.0) and in_front and (i > 0 or absf(x - g.x) < 5.0):
			return _front[i]
	return root


## All that stands before glass `i` again, turned over at it. Only to look at.
func _twins(i: int) -> void:
	var t := _front[i].duplicate(0) as Node3D
	for b: Node in t.find_children("*", "CollisionObject3D", true, false):
		b.free()
	root.add_child(t)
	t.name = "Behind%d" % i
	t.transform = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3(2.0 * GLASS[i].x, 0, 0))
	behind[i] = t


var behind := {}


func put(id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, solid := true, up := 0.0) -> Node3D:
	var n := GameProps.make(id)
	holder(x, z).add_child(n)
	n.position = Vector3(x, h(x, z) + up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	dress(n)
	if solid:
		_solid(n, LayersScript.PROPS)
	return n


## Many of one model, in 40 m squares, so only the near ones are drawn. `xfs` in the caves' measure.
func many(id: StringName, xfs: Array, reach := 90.0, shadow := false) -> void:
	var src := GameProps.make(id)
	dress(src)
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var by := {}
		for xf: Transform3D in xfs:
			var on := holder(xf.origin.x, xf.origin.z)
			var k := [on, floori(xf.origin.z / 40.0)]
			if not by.has(k):
				by[k] = []
			(by[k] as Array).append(xf)
		for k: Array in by:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = (by[k] as Array).size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, by[k][i])
			(preload("res://systems/placed.gd")).keep(mm, by[k])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = mi.get_surface_override_material(0)
			mmi.visibility_range_end = reach + 28.0
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(k[0] as Node3D).add_child(mmi)
	src.free()


## Places by how far outside the floor they are, [x, z, out, wall height, way out], found once.
var _edge: Array = []
func _spots() -> void:
	_edge.clear()
	for zi in range(2, 392):
		for xi in range(-60, 56):
			var x := xi * 0.5
			var z := zi * 0.5
			if fold(x, z) != x or z > END_GLASS - 0.2 or z > END_GLASS - 3.6 and absf(x) < 3.6:
				continue
			var w := way_at(x, z)
			if w.x < -3.6 or w.x > 2.0:
				continue
			# Not on the glass, nor right before it.
			if near_glass(x, z, 1.4):
				continue
			_edge.append([x, z, w.x, w.z])


static func near_glass(x: float, z: float, by: float) -> bool:
	for i in GLASS.size():
		if z > GLASS[i].y - 0.4 and z < GLASS[i].z + 0.4 and absf(x - GLASS[i].x) < by and (i < 2 or z > 103.0 and z < 127.0):
			return true
	return false


## What the worker has laid out: many()'s arguments.
var _lots: Array = []
func _stand_lots() -> void:
	callv("many", _lots.pop_front())


## Which way is in, from a place by the wall.
static func inward(x: float, z: float) -> float:
	var e := 0.3
	var g := Vector2(way_at(x + e, z).x - way_at(x - e, z).x, way_at(x, z + e).x - way_at(x, z - e).x)
	return atan2(-g.x, -g.y)


func _scatter(lo: float, hi: float, apart: float, most: int, seed_: int, ok := Callable()) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array = []
	var grid := {}
	var n := _edge.size()
	for tries in n:
		var e: Array = _edge[rng.randi() % n]
		if e[2] < lo or e[2] > hi or ok.is_valid() and not bool(ok.call(e)):
			continue
		var p := Vector2(e[0], e[1])
		var c := Vector2i(floori(p.x / apart), floori(p.y / apart))
		var clash := false
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q: Vector2 in grid.get(c + Vector2i(dx, dz), []):
					clash = clash or q.distance_to(p) < apart
		if clash:
			continue
		if not grid.has(c):
			grid[c] = []
		(grid[c] as Array).append(p)
		out.append(e)
		if out.size() >= most:
			break
	return out


## The walls: slabs shoulder to shoulder along the floor's edge, bigger where the roof is higher.
func _walls(k: int) -> void:
	var id: StringName = [&"cv_wall_a", &"cv_wall_b", &"cv_wall_c"][k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + k
	var xfs := []
	for e: Array in _scatter(0.7, 1.5, 3.4, 400, 50 + k):
		var x: float = e[0]
		var z: float = e[1]
		# Nor before her pebbles.
		if near_glass(x, z, 2.6) or z > 184.5 and z < 189.0 and x > 0.0:
			continue
		var s := clampf(float(e[3]) / 9.0, 0.62, 2.3) * rng.randf_range(0.85, 1.12)
		if light.call("by_a_pane", x, z, 1.6 + 2.1 * s):
			continue
		# Nor behind the pane by the rails: a slab stood in front of her in it, and it showed nopony.
		if x < GLASS[0].x and absf(z - 19.0) < 1.5 + 2.4 * s:
			continue
		# Nor in the hole with somepony in it (world/caves_eyes.gd).
		if Vector2(x, z).distance_to(Vector2(-7.6, 41.6)) < 1.8 + 1.75 * s:
			continue
		var y := base(z)
		if gap(x, z) > 0.4:
			y -= DEEP * rng.randf_range(0.2, 0.75)
			s = maxf(s, 2.1)
		xfs.append(Transform3D(Basis(Vector3.UP, inward(x, z) + rng.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * s), Vector3(x, y - 0.4, z)))
	_lots.append([id, _again(xfs), 120.0])


## What stands in the nook, behind the big glass once more.
func _again(xfs: Array) -> Array:
	var all := xfs.duplicate()
	for xf: Transform3D in xfs:
		if xf.origin.z > 186.0:
			var b := xf.basis
			all.append(Transform3D(Basis(Vector3.UP, PI - 2.0 * b.get_euler().y) * b, Vector3(xf.origin.x, xf.origin.y, 2.0 * END_GLASS - xf.origin.z)))
	return all


func _on_floor(e: Array) -> bool:
	return gap(e[0], e[1]) < 0.02 and not light.call("in_the_way", e[0], e[1])


func _shards(id: StringName, n: int, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 11
	var xfs := []
	for e: Array in _scatter(-1.3 if seed_ != 2 else -0.6, 0.9, 2.2, n, seed_, _on_floor):
		var s := rng.randf_range(0.7, 1.3) * clampf(float(e[3]) / 10.0, 0.75, 1.9)
		var x: float = e[0]
		var z: float = e[1]
		if z < 24.0 and rng.randf() < 0.45 or light.call("by_a_pane", x, z, 2.0 + 1.9 * s):
			continue
		xfs.append(Transform3D((Basis(Vector3.UP, inward(x, z)) * Basis(Vector3.RIGHT, 0.22)).rotated(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * s), Vector3(x, h(x, z) - 0.1, z)))
	# And out of the walls of the Split, all the way down.
	if seed_ == 2:
		for k in 46:
			var side := -1.0 if k % 2 == 0 else 1.0
			var z := rng.randf_range(51, 84)
			var x := -2.0 + side * 13.2
			if side > 0.0 and z > 66.0:
				continue
			xfs.append(Transform3D(Basis(Vector3.BACK, side * rng.randf_range(0.7, 1.4)).scaled(Vector3.ONE * rng.randf_range(1.2, 2.4)), Vector3(x, rng.randf_range(-19, 9), z)))
	_lots.append([id, _again(xfs), 70.0, true])


func _teeth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var up := []
	for e: Array in _scatter(-0.8, 0.8, 5.0, 60, 9, _on_floor):
		if light.call("by_a_pane", e[0], e[1], 6.4):
			continue
		up.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.7, 1.5), 1) * rng.randf_range(0.6, 1.2) * clampf(float(e[3]) / 10.0, 0.8, 1.8)),
			Vector3(e[0], h(e[0], e[1]) - 0.1, e[1])))
	for z in range(4, 182, 2):
		for k in 3:
			var x := rng.randf_range(-13, 11)
			var zz := z + rng.randf_range(-1, 1)
			var w := way_at(x, zz)
			if w.x > 0.4 or w.z < 6.5 or fold(x, zz) != x:
				continue
			var s := rng.randf_range(0.5, 1.0) * clampf(w.z / 9.0, 0.6, 2.4)
			up.append(Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(s, s * rng.randf_range(0.8, 1.5), s)), Vector3(x, roof(x, zz) + 0.4, zz)))
	_lots.append([&"cv_tooth", up, 90.0])


## Crystal hanging from the roof.
func _hang() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var xfs := []
	for z in range(8, 180, 3):
		for k in 2:
			var x := rng.randf_range(-16, 12)
			var zz := z + rng.randf_range(-1, 1)
			var w := way_at(x, zz)
			if w.x > 0.2 or w.z < 7.0 or fold(x, zz) != x:
				continue
			var s := rng.randf_range(0.8, 1.4) * clampf(w.z / 11.0, 0.7, 2.2)
			xfs.append(Transform3D((Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * s), Vector3(x, roof(x, zz) + 0.2, zz)))
	_lots.append([&"cv_shard_b", xfs, 90.0])


## The last little room is the inside of a geode: amethyst all over the roof of it, pointing in. (Nothing under 2.7 m: the lens, and the one
## who sits there, have the floor.)
func _geode() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 190
	var few := []
	var low := []
	var z := 185.6
	while z < END_GLASS - 0.5:
		var w := way_at(0.0, z).y
		for k in 9:
			var x := lerpf(-w - 0.7, w + 0.7, (k + rng.randf_range(0.2, 0.8)) / 9.0)
			var zz := z + rng.randf_range(-0.4, 0.4)
			var at_ := Vector3(x, roof(x, zz) + 0.12, zz)
			if at_.y < base(zz) + 2.7:
				continue
			var up := (Vector3(x * 0.25, base(zz) + 1.4, zz + rng.randf_range(-0.8, 0.8)) - at_).normalized()
			var side := up.cross(Vector3.BACK).normalized()
			var on := Basis(side, up, side.cross(up)) * Basis(Vector3.UP, rng.randf() * TAU)
			if k % 3 == 1:
				few.append(Transform3D(on.scaled(Vector3.ONE * rng.randf_range(0.28, 0.46)), at_))
			else:
				low.append(Transform3D(on.scaled(Vector3.ONE * rng.randf_range(0.6, 1.0)), at_))
		z += 1.15
	many(&"cv_shard_b", _again(few), 40.0)
	many(&"cv_shard_c", _again(low), 40.0)


## As big as trees: up out of the Split, and round the heart.
func _bigs() -> void:
	var xfs := []
	for b: Array in [[-9.0, 54.0, -19.0, 1.5, 0.3], [6.5, 56.0, -21.0, 1.3, 2.0], [-10.5, 63.0, -17.0, 1.8, 1.0], [-9.0, 74.0, -20.0, 2.0, 4.0], [-11.0, 82.0, -15.0, 1.4, 5.0], [8.5, 72.0, -22.0, 1.2, 3.0],
			[-19.0, 170.0, -5.5, 1.5, 0.6], [20.0, 164.0, -5.5, 1.7, 2.2], [-20.5, 158.0, -5.5, 1.3, 1.2], [16.0, 181.5, -5.5, 1.2, 3.2], [-6.0, 181.0, -5.5, 1.0, 5.2], [-12.0, 143.5, -2.6, 0.9, 1.9]]:
		xfs.append(Transform3D(Basis(Vector3.UP, b[4]).scaled(Vector3.ONE * float(b[3])), Vector3(b[0], b[2], b[1])))
	many(&"cv_big", xfs, 140.0, true)


func lamp(p: Vector3, c: Color, r: float, e: float, on: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 15.0
	(on if on != null else root).add_child(l)
	l.position = p
	return l


## Room one: the valley came in here once and dug. Its timber, its rails, its rock, its roots and ferns.
func _old_workings() -> void:
	for z: float in [3.5, 26.5]:
		put(&"cv_props", 0.0, z, 0.0, 1.0 if z < 10.0 else 1.05)
	for i in 6:
		put(&"cv_track", 0.0, 1.0 + 4.0 * i, 0.0, 1.0, false, 0.02)
	put(&"cv_cart", 0.0, 18.0, 0.06)


func _old_roots() -> void:
	for r: Array in [[-3.0, 9.0], [2.6, 12.5], [5.6, 17.0], [-5.4, 15.5], [-1.0, 21.0]]:
		put(&"cv_roots", r[0], r[1], r[0], 1.3, false, roof(r[0], r[1]) - h(r[0], r[1]) + 0.2)


func _old_ferns() -> void:
	var ferns := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for e: Array in _scatter(-1.8, 0.4, 1.5, 34, 77, func(e: Array) -> bool: return e[1] < 19.0 and _on_floor(e)):
		ferns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.2)), Vector3(e[0], h(e[0], e[1]) - 0.03, e[1])))
	many(&"ef_fern", ferns, 50.0)
	lamp(Vector3(1.6, 3.2, 3.6), Color(1.0, 0.82, 0.5), 8.0, 0.6)
	# The pane in the wall, and the dark behind it.
	var p := put(&"cv_pane", GLASS[0].x, 19.0, PI * 0.5)
	glass(Vector3(GLASS[0].x, h(-8.0, 19.0) + 2.3, 19.0), Vector2(3.0, 4.8), HUE_A[0].lightened(0.5))
	p.name = "Pane"


## A looking glass: the shine, and something solid. Its plane is x.
func glass(mid: Vector3, size: Vector2, tint: Color, body := 0.12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cave_glass.gdshader")
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"size", size)
	m.set_shader_parameter(&"body", body)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = mid
	mi.rotation.y = PI * 0.5
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	b.set_meta(&"glass", mid.x)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(size.x, size.y, 0.12)
	cs.shape = bx
	b.add_child(cs)
	mi.add_child(b)
	return mi


## Room two: the spire that is in the way of the second gap, and the long glass.
func _split() -> void:
	var spire := Node3D.new()
	_front[1].add_child(spire)
	spire.position = Vector3(-0.4, -DEEP, 76.0)
	for r: Array in [[&"cv_tooth", 0.0, 0.0, 4.4, 11.5], [&"cv_wall_b", 0.4, 0.8, 2.6, 2.9], [&"cv_wall_b", -0.6, -0.9, 2.5, 3.1]]:
		var n := GameProps.make(r[0])
		spire.add_child(n)
		n.position = Vector3(r[1], 0, r[2])
		n.rotation.y = float(r[2]) * 2.0
		n.scale = Vector3(r[3], r[4], r[3])
		dress(n)
		_solid(n, LayersScript.PROPS)
	var g := GLASS[1]
	glass(Vector3(g.x, 2.0, (g.y + g.z) * 0.5), Vector2(g.z - g.y, 9.4), HUE_A[1].lightened(0.55), 0.10)
	for z: float in [g.y, g.z]:
		put_at(&"cv_post", Vector3(g.x, -1.4, z), 0.0, 1.05)
	for z: float in [71.0, 74.0, 77.5, 81.0]:
		put_at(&"cv_shard_c", Vector3(g.x - 0.3, -2.8, z), -PI * 0.5, 1.6)


func put_at(id: StringName, p: Vector3, yaw := 0.0, s := 1.0) -> Node3D:
	var n := GameProps.make(id)
	root.add_child(n)
	n.position = p
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	dress(n)
	return n


## Room three: half of it is glass.
func _looking_room() -> void:
	var g := GLASS[2]
	glass(Vector3(g.x, 4.0, 115.0), Vector2(24.0, 9.6), HUE_A[2].lightened(0.5), 0.08)
	# (In the rock past either end of it too: the ridge there is low, and one hop over it you were behind the glass, and then under
	# everything. scenes/test/holes_probe.gd --deep=1, 2027-01-01.)
	for z: Vector2 in [Vector2(FOLDS[2].x - 1.0, 103.0), Vector2(127.0, FOLDS[2].y + 1.0)]:
		var b := StaticBody3D.new()
		b.collision_layer = LayersScript.PROPS
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.3, 16.0, z.y - z.x)
		cs.shape = bx
		b.add_child(cs)
		root.add_child(b)
		b.position = Vector3(g.x + 0.1, 5.0, (z.x + z.y) * 0.5)
	for z: float in [103.6, 111.3, 118.7, 126.4]:
		put_at(&"cv_post", Vector3(g.x, h(7.0, z) - 0.2, z), z, 1.12)
	# What stands between the light and where it wants to go.
	for r: Array in [[-4.6, 115.2, 1.5, 1.7], [-6.4, 115.6, 1.3, 1.5]]:
		var n := put(&"cv_tooth", r[0], r[1], r[0], 1.0, false)
		n.scale = Vector3(float(r[2]) * 1.5, r[3], float(r[2]) * 1.5)
		_solid(n, LayersScript.PROPS)
	# On this side: a stump, cut clean, and a box with a house and a heart on it.
	var crate := GameProps.make(&"cv_crate")
	root.add_child(crate)
	crate.position = Vector3(3.6, h(3.6, 118.6), 118.6)
	crate.rotation.y = 0.5
	_solid(crate, LayersScript.PROPS)
	var stump := GameProps.make(&"cv_stump")
	root.add_child(stump)
	stump.position = Vector3(2.0, h(2.0, 116.0), 116.0)
	stump.rotation.y = 2.4
	dress(stump, false)
	_solid(stump, LayersScript.PROPS)


var heart: Node3D


## Rock where the ground behind a glass stops: looked into aslant, there was sky and a mountain in it.
func _curtains() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := func(a: Vector2, b: Vector2, lo: float, hi: float) -> void:
		var n := maxi(int(a.distance_to(b) / 3.0), 1)
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			var g := 0.27 + 0.05 * absf(sin(i * 2.7 + a.y))
			var v := [Vector3(p.x, lo, p.y), Vector3(q.x, lo, q.y), Vector3(q.x, hi, q.y), Vector3(p.x, hi, p.y)]
			for k: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
				st.set_color(Color(g, g, g + 0.05))
				st.add_vertex(v[k])
	# The pane by the rails: a passage as wide as the pane, and its end.
	wall.call(Vector2(-10.5, 16.7), Vector2(-26.0, 16.7), -2.0, 14.0)
	wall.call(Vector2(-10.5, 21.3), Vector2(-26.0, 21.3), -2.0, 14.0)
	wall.call(Vector2(-26.0, 16.7), Vector2(-26.0, 21.3), -2.0, 14.0)
	for i: int in [1, 2]:
		var x := GLASS[i].x + 1.0
		var lo := -DEEP - 6.0 if i == 1 else -4.0
		var hi := 26.0 if i == 1 else 18.0
		wall.call(Vector2(x, FOLDS[i].x + 0.2), Vector2(41.0, FOLDS[i].x + 0.2), lo, hi)
		wall.call(Vector2(x, FOLDS[i].y - 0.2), Vector2(41.0, FOLDS[i].y - 0.2), lo, hi)
		wall.call(Vector2(41.0, FOLDS[i].x), Vector2(41.0, FOLDS[i].y), lo, hi)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Curtains"
	mi.mesh = st.commit()
	mi.material_override = ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Room four.
func _heart() -> void:
	heart = GameProps.make(&"cv_heart")
	root.add_child(heart)
	heart.position = Vector3(0, base(163.0) - 0.1, 164.0)
	heart.scale = Vector3.ONE * 1.12
	heart_mat = gem_mat.duplicate() as ShaderMaterial
	dress(heart, true, heart_mat)
	light.set("_dirty", true)
	_solid(heart, LayersScript.PROPS)
