extends Node3D
## CLOUDSDALE (docs/AREA_CLOUDSDALE.md): the area over the valley, reached on a cloud from the west field.
##
## Not a level you load. The city hangs far east of the valley in the same scene; it goes up a piece a frame
## while you ride. The way up is a real one: the cloud lifts off the grass with you on it, the ranch goes
## small under you, you go into the white, and when you come out of the white you are there. In the white
## the valley under you is changed for its photograph (shaders/valley_below.gdshader).
##
## Its own measure: z back toward the way in, x the thunder side, y 8 the city's floors.
## What it is to stand on cloud: world/cloud_feel.gd. Who is here and why: world/cloud_shift.gd.

const SolidBook := preload("res://systems/solid_book.gd")
const ReaderScript := preload("res://systems/reader.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const CrystalCaves := preload("res://world/crystal_caves.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const FeelScript := preload("res://world/cloud_feel.gd")
const ShiftScript := preload("res://world/cloud_shift.gd")

const O := Vector3(3600.0, 400.0, 0.0)
## This much of the map round it is ours; the rest is whoever's it was (rnl_world.gd `beyond`).
const OURS := 420.0
## Where the cloud comes down for you: the open field west of the house.
const FIELD := Vector2(-118.0, 4.0)
const FIRST_DAY := 5
const DOCK := Vector3(0, 0, 62)
const PLAZA := Vector3(0, 8, 8)
const SNOW := Vector3(-29, 8, 8)
const THUNDER := Vector3(34, 8, 8)
const BAY := Vector3(0, 8, -26)
const ROOM := Vector3(0, 8, -35.0)
const HATCH := Vector3(0, 8, -19.5)
const GATE := Vector3(17.0, 8, -26)
const SKY := Vector3(46, 9.5, -32)
const SKY_R := 25.0
const CHUTE := Vector3(-20.6, 8.1, -26)
## From the dock to the city: each a bounce up from the last.
const STEPS: Array[Vector3] = [Vector3(0.8, 1.5, 48.6), Vector3(-2.2, 3.1, 42.4), Vector3(1.8, 4.8, 36.2), Vector3(-0.6, 6.5, 30.0)]
const TOP := 150.0

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
## Up there, the valley not drawn.
var inside := false
## 0 noon to 1 the last of the evening.
var hour := 0.0:
	set(v):
		hour = v
		if inside:
			_light(1.0)
var feel: Node3D
var shift: Node3D
var o := O

var _root: Node3D
var _built := false
var _steps: Array[Callable] = []
var _step_ms := PackedInt32Array()
var _day := 0
var _phase := 0
var _below: MeshInstance3D
var _falls: Array[ShaderMaterial] = []


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "Cloudsdale"
	ranch = ranch_
	player = player_
	rnl = rnl_
	_before = rnl.get("beyond")
	rnl.set("beyond", self)
	shift = ShiftScript.new()
	add_child(shift)
	shift.call("setup", self, ranch, player)


## Behind the loading screen (systems/shader_warmup.gd): every cloud model drawn once, alone and in a crowd,
## and the four looks only this place has.
static func warm(on: Node3D) -> void:
	var i := 0
	for f in ResourceLoader.list_directory(GameProps.CLOUD_DIR):
		if not f.ends_with(".glb"):
			continue
		for crowd in 2:
			var n := GameProps.make_cloud(StringName(f.get_basename()))
			on.add_child(n)
			n.position = Vector3((i % 10 - 4.5) * 0.7, 0.5 + 0.4 * crowd, -4.5 - (i / 10) * 1.0)
			n.scale = Vector3.ONE * 0.02
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if mi.name == "Hit":
					mi.visible = false
				elif crowd == 1:
					CrystalCaves._crowd(mi, mi.get_surface_override_material(0))
		i += 1
	for id: String in ["valley_below", "rainbow_fall", "vat_soup", "sky_bow"]:
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % id)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(q)
		q.position = Vector3(0, 0.8, -3.2)
		q.scale = Vector3.ONE * 0.2


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	shift.call("tick", phase, day)


var force_open := false
func is_open() -> bool:
	return force_open or _day >= FIRST_DAY - 1 and bool(shift.call("flag", "dash_done"))


## What rnl_world asks: nothing is under you but air.
var _before: Object
func ground(x: float, z: float) -> float:
	if absf(x - O.x) > OURS or absf(z - O.z) > OURS:
		return float(_before.call("ground", x, z)) if _before != null else 0.0
	return O.y - 330.0


func at(p: Vector3) -> Vector3:
	return O + p


# --- standing things up ------------------------------------------------------------------------

func put(id: StringName, p: Vector3, yaw := 0.0, s := 1.0, shade := true) -> Node3D:
	var n := GameProps.make_cloud(id)
	_root.add_child(n)
	n.position = p
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	if not shade:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Cloud to stand on: its Hit is the skin you stand on, and says so.
func ground_of(id: StringName, p: Vector3, yaw := 0.0) -> Node3D:
	var n := put(id, p, yaw)
	var hit := n.find_child("Hit", true, false) as MeshInstance3D
	var cs := CollisionShape3D.new()
	cs.shape = SolidBook.trimesh(hit.mesh)
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	body.set_meta(&"cloud", n)
	body.set_meta(&"step_surface", &"hoof_cloud")
	body.add_child(cs)
	n.add_child(body)
	body.transform = hit.transform
	hit.visible = false
	return n


func post(p: Vector3, r: float, tall: float) -> void:
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = tall
	_solid(cy, Transform3D(Basis(), p + Vector3(0, tall * 0.5, 0)))


func box(p: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := BoxShape3D.new()
	b.size = size
	_solid(b, Transform3D(Basis(Vector3.UP, yaw), p))


func _solid(sh: Shape3D, xf: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	body.set_meta(&"step_surface", &"hoof_stone")
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	_root.add_child(body)
	body.transform = xf


## Many of one model, drawn as one.
func many(id: StringName, xfs: Array, shade := false) -> void:
	var src := GameProps.make_cloud(id)
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Hit":
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		(preload("res://systems/placed.gd")).keep(mm, xfs)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mi.get_surface_override_material(0)
		if not shade:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mmi)
	src.free()


static func xf(p: Vector3, yaw := 0.0, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)


## Round a middle: `a` in degrees, 0 toward the way in, 90 the thunder side.
static func round_at(m: Vector3, a: float, r: float, up := 0.0) -> Vector3:
	return m + Vector3(sin(deg_to_rad(a)) * r, up, cos(deg_to_rad(a)) * r)


# --- the city ------------------------------------------------------------------------------------

const PHOTO := "res://assets/areas/valley_above.jpg"
var _photo: Texture2D
func _begin() -> void:
	if _root != null:
		return
	_root = Node3D.new()
	_root.name = "City"
	add_child(_root)
	_root.global_position = O
	_root.visible = false
	feel = FeelScript.new()
	add_child(feel)
	feel.call("setup", ranch, player)
	var floors := [[at(DOCK), 9.4], [at(PLAZA), 17.4], [at(SNOW), 12.4], [at(THUNDER), 17.2], [at(BAY), 17.4]]
	for s in STEPS:
		floors.append([at(s), 2.3])
	feel.set("floors", floors)
	_ask_valley()
	_steps = [func() -> void: ground_of(&"cl_dock", DOCK),
		func() -> void: ground_of(&"cl_plaza", PLAZA),
		func() -> void: ground_of(&"cl_yard", SNOW),
		func() -> void: ground_of(&"cl_pen", THUNDER),
		func() -> void: ground_of(&"cl_plaza", BAY),
		_stairs, _pillars, _arches, _homes, _far_homes, _banks, _bay_things, _valley_below, _rainbow_falls, _trims]
	_steps.append_array(shift.call("pieces"))


## Its files and its sums are ready?
func _in(next: Callable) -> bool:
	return next.get_method() != &"_valley_below" or WorkerThreadPool.is_task_completed(_sheet_task) \
		and (_photo != null or ReaderScript.status(PHOTO) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)


func _step() -> void:
	var from := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(from, next)
	_step_ms.append(Time.get_ticks_msec() - t0)
	if _steps.is_empty():
		_built = true
		print("CLOUDSDALE built, ms a piece: ", _step_ms)


func build_all() -> void:
	_begin()
	while not _steps.is_empty():
		_step()


func _stairs() -> void:
	for i in STEPS.size():
		var n := ground_of(&"cl_step", STEPS[i], i * 1.1)
		n.set_meta(&"give", 0.0)


func _pillars() -> void:
	var xfs := []
	for a: float in [28.0, -28.0, 62.0, -62.0, 118.0, -118.0, 152.0, -152.0]:
		var p := round_at(PLAZA, a, 14.6, -0.1)
		xfs.append(xf(p, deg_to_rad(a)))
		post(p, 0.95, 8.0)
	for s: float in [-1.0, 1.0]:
		var p := DOCK + Vector3(s * 5.2, -0.1, -4.6)
		xfs.append(xf(p, 0, 0.8))
		post(p, 0.8, 6.4)
	many(&"cl_pillar", xfs, true)


func _arches() -> void:
	var xfs := []
	for r: Array in [[PLAZA, 0.0, 16.8], [PLAZA, 90.0, 16.8], [PLAZA, -90.0, 16.8], [BAY, 0.0, 16.9]]:
		var p := round_at(r[0], r[1], r[2], -0.25)
		xfs.append(xf(p, deg_to_rad(r[1])))
		for s: float in [-1.0, 1.0]:
			var side := Vector3(cos(deg_to_rad(r[1])), 0, -sin(deg_to_rad(r[1])))
			post(p + side * s * 4.2, 1.0, 6.0)
	many(&"cl_arch", xfs, true)
	for s: float in [-1.0, 1.0]:
		var f := put(&"cl_flag", DOCK + Vector3(s * 7.0, -0.1, 0.6), 0.3 * s)
		f.scale.x = s
	for a: float in [42.0, -42.0]:
		put(&"cl_flag", round_at(PLAZA, a, 15.6, -0.1), deg_to_rad(a))


## Near enough to see the doors of, each on a cloud of its own.
func _homes() -> void:
	var rows := [[Vector3(-34, 5, 40), 0.7, 1.0, &"cl_house"], [Vector3(35, 11, 42), -0.6, 1.1, &"cl_house"], [Vector3(-55, 15, -12), 1.3, 1.15, &"cl_house"],
		[Vector3(-36, 12, -38), 1.0, 1.0, &"cl_tower"], [Vector3(66, 9, 26), -1.4, 1.0, &"cl_tower"], [Vector3(20, 17, -62), 0.0, 1.2, &"cl_house"], [Vector3(-22, 20, -66), 0.4, 1.0, &"cl_tower"]]
	for i in rows.size():
		var r: Array = rows[i]
		put(&"cl_dock", (r[0] as Vector3) - Vector3(0, 0.4, 0), i * 1.7, 0.72, false)
		put(r[3], r[0], r[1], r[2], false)
		put(&"cl_fluff", (r[0] as Vector3) + Vector3(sin(float(r[1]) + 0.9), 0, cos(float(r[1]) + 0.9)) * 4.2, float(r[1]), 1.1, false)


func _far_homes() -> void:
	var h := []
	var t := []
	var c := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 17:
		var a := -170.0 + i * 20.5 + rng.randf_range(-5, 5)
		if absf(a) < 24.0:
			continue
		var r := rng.randf_range(105, 175)
		var p := round_at(Vector3(4, 0, -10), a, r, rng.randf_range(-14, 34))
		# (The Cloudiseum's own piece of sky: cloud_arena.gd.)
		if i == 1:
			rng.randf()
			continue
		c.append(xf(p - Vector3(0, 0.5, 0), a, rng.randf_range(0.9, 1.5)))
		if i % 3 == 1:
			t.append(xf(p, a, 1.3))
		else:
			h.append(xf(p, deg_to_rad(a) + PI, 1.3))
			if i % 2 == 0:
				h.append(xf(p + Vector3(5.5, -0.6, 3.0), deg_to_rad(a) + 2.6, 0.9))
	many(&"cl_house", h)
	many(&"cl_tower", t)
	many(&"cl_dock", c)
	# Far arches with the sky in them.
	many(&"cl_arch", [xf(Vector3(-88, 4, -70), 0.9, 3.0), xf(Vector3(96, 10, -78), -0.9, 3.4)])


## The clouds that are only clouds: a sea of them under, heaps behind.
func _banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var low := []
	for i in 24:
		var a := i * 15.0 + rng.randf_range(-4, 4)
		var r := rng.randf_range(150, 270)
		low.append(xf(round_at(Vector3.ZERO, a, r, rng.randf_range(-78, -46)), rng.randf() * TAU, rng.randf_range(1.1, 2.0)))
	for i in 5:
		low.append(xf(round_at(Vector3(0, 0, 0), 40.0 + i * 72.0, rng.randf_range(58, 90), rng.randf_range(-58, -40)), rng.randf() * TAU, rng.randf_range(0.4, 0.6)))
	many(&"cl_bank_c", low)
	var a_ := []
	var b_ := []
	for i in 18:
		var a := i * 20.0 + rng.randf_range(-6, 6)
		var r := rng.randf_range(230, 330)
		(a_ if i % 2 else b_).append(xf(round_at(Vector3.ZERO, a, r, rng.randf_range(-34, 6)), deg_to_rad(a), rng.randf_range(1.2, 2.3)))
	# Close by, holding the city up.
	for r: Array in [[Vector3(-2, -15, 6), 0.0, 0.62], [Vector3(30, -14, 6), 1.2, 0.5], [Vector3(-28, -13, 2), 2.0, 0.5], [Vector3(0, -14, -34), 0.4, 0.62], [Vector3(-14, -2, -50), 0.1, 0.42], [Vector3(16, -3, -51), 2.9, 0.4]]:
		a_.append(xf(r[0], r[1], r[2]))
	many(&"cl_bank_a", a_)
	many(&"cl_bank_b", b_)


var gate: Node3D
var chute: Node3D
var hatch: Node3D
var winch: Node3D
func _bay_things() -> void:
	put(&"cl_room", ROOM + Vector3(0, -0.1, 0))
	post(ROOM, 7.0, 8.0)
	box(ROOM + Vector3(0, 0.3, 7.4), Vector3(4.6, 0.7, 1.8))
	hatch = put(&"cl_hatch", HATCH)
	winch = put(&"cl_winch", HATCH)
	post(HATCH, 2.2, 0.9)
	_shaft()
	for s: float in [-1.0, 1.0]:
		box(HATCH + Vector3(s * 2.75, 2.0, 0), Vector3(0.7, 4.0, 2.4))
	gate = put(&"cl_gate", GATE, PI * 0.5)
	for s: float in [-1.0, 1.0]:
		post(GATE + Vector3(0, 0, s * 6.4), 0.8, 8.0)
		var k := put(&"cl_sock", GATE + Vector3(0, 9.6, s * 6.4), 0.2)
		_socks.append(k)
	chute = put(&"cl_chute", CHUTE, -PI * 0.5)


## The first metres of the way down through the floor: soft, and lighter toward the day under it.
func _shaft() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const DEEP := 2.8
	for i in 28:
		for v: Array in [[0, i], [1, i], [0, i + 1], [0, i + 1], [1, i], [1, i + 1]]:
			var a := TAU * float(v[1]) / 28.0
			var down := float(v[0])
			var r := 1.74 + down * DEEP * 0.4
			st.set_color(Color(0.60, 0.57, 0.88).lerp(Color(0.90, 0.92, 1.0), down).srgb_to_linear())
			st.add_vertex(Vector3(cos(a) * r, -down * DEEP, sin(a) * r))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	mi.position = HATCH + Vector3(0, 0.35, 0)


var _socks: Array[Node3D] = []


func _trims() -> void:
	var xfs := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for a: float in [28.0, -28.0, 62.0, -62.0, 118.0, -118.0, 152.0, -152.0]:
		for k in 2:
			xfs.append(xf(round_at(PLAZA, a, 14.6, -0.1) + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), rng.randf() * TAU, rng.randf_range(0.5, 0.8)))
	for i in 14:
		var a := i * 360.0 / 14.0
		if absf(wrapf(a, -180, 180)) > 30.0:
			xfs.append(xf(round_at(ROOM, a, 7.4, -0.1), deg_to_rad(a), rng.randf_range(0.8, 1.2)))
	many(&"cl_fluff", xfs)


func _exit_tree() -> void:
	if _sheet_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_sheet_task)
		_sheet_task = -1


func _ask_valley() -> void:
	_sheet_task = WorkerThreadPool.add_task(_sum_valley.bind((load("res://assets/areas/valley_above_h.png") as Texture2D).get_image()))
	_photo = load(PHOTO) if ReaderScript.ask(PHOTO) != OK else null


## WORKER THREAD: the shape of the valley below (it took 20 ms in the middle of the ride).
var _sheet: Array = []
var _sheet_task := -1
func _sum_valley(hs: Image) -> void:
	const N := 105
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in N:
		for i in N:
			vs.append(Vector3(-260.0 + i * 5.0, hs.get_pixel(i, j).r * 40.0 - 4.0, -260.0 + j * 5.0))
			uv.append(Vector2(float(i) / (N - 1), float(j) / (N - 1)))
			if i < N - 1 and j < N - 1:
				var a := j * N + i
				idx.append_array([a, a + 1, a + N, a + 1, a + N + 1, a + N])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	_sheet = arr


## The valley, in its own colors, a long way down.
func _valley_below() -> void:
	WorkerThreadPool.wait_for_task_completion(_sheet_task)
	_sheet_task = -1
	var arr := _sheet
	_sheet = []
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/valley_below.gdshader")
	m.render_priority = -4
	m.set_shader_parameter(&"photo", _photo if _photo != null else ReaderScript.take(PHOTO))
	_below = MeshInstance3D.new()
	_below.name = "Below"
	_below.mesh = mesh
	_below.material_override = m
	_below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_below)
	# Laid so that Sunny Acres is right under the hatch.
	var acres := ranch.get_node_or_null(^"Buildings/Depot") as Node3D
	var a_ := acres.global_position if acres != null else Vector3(20, 0, 20)
	_below.scale = Vector3(1.7, 2.2, 1.7)
	_below.position = Vector3(HATCH.x - a_.x * 1.7, -300, HATCH.z - a_.z * 1.7)


## Six colors over an edge: a strip that leaves level and goes down.
func fall(p: Vector3, yaw: float, wide: float, tall: float, lip := 3.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for i in 7:
		var t := i / 6.0
		pts.append(Vector2(lip * sin(t * PI * 0.5), -lip * (1.0 - cos(t * PI * 0.5))))
	for i in range(1, 9):
		pts.append(Vector2(lip, -lip - (tall - lip) * i / 8.0))
	var down := 0.0
	for i in pts.size():
		if i > 0:
			down += pts[i].distance_to(pts[i - 1])
		for s in 2:
			st.set_uv(Vector2(s, down))
			st.add_vertex(Vector3((s - 0.5) * wide, pts[i].y, pts[i].x))
	for i in pts.size() - 1:
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rainbow_fall.gdshader")
	m.set_shader_parameter(&"tall", down)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	mi.position = p
	mi.rotation.y = yaw
	_falls.append(m)
	return mi


func _rainbow_falls() -> void:
	# Out from under the city's front, either side of the way in; and off the houses round about.
	fall(round_at(PLAZA, 32.0, 17.2, -1.6), deg_to_rad(32.0), 5.0, 44.0)
	fall(round_at(PLAZA, -32.0, 17.2, -1.6), deg_to_rad(-32.0), 5.0, 44.0)
	fall(Vector3(-55, 13, -6), 0.8, 4.2, 40.0)
	fall(Vector3(-31.5, 10.6, -33), 0.7, 4.0, 46.0)
	fall(Vector3(20, 15.4, -56), 0.0, 5.0, 40.0)
	fall(Vector3(62, 7.4, 31), 0.2, 4.0, 40.0)


# --- every frame -------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if not _steps.is_empty() and PiecePace.may() and _in(_steps[0]) and bool(shift.call("may_step", _steps[0])):
		_step()


func _process(_delta: float) -> void:
	if not inside:
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in _socks.size():
		_socks[i].rotation = Vector3(0, 0.25 + 0.2 * sin(t * 0.7 + i), 0.07 * sin(t * 2.3 + i * 2.0))


## k 0 the valley's own sky, 1 this one.
func _light(k: float) -> void:
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_cloud", k, hour)
	var c := Color(1, 1, 1).lerp(Color(1.0, 0.84, 0.70), smoothstep(0.4, 1.0, hour))
	c = c * lerpf(1.0, 0.82, smoothstep(0.6, 1.0, hour))
	var air := Color(0.62, 0.88, 1.0).lerp(Color(0.84, 0.66, 0.74), smoothstep(0.35, 1.0, hour))
	if _below != null:
		var m := _below.material_override as ShaderMaterial
		m.set_shader_parameter(&"light", c)
		m.set_shader_parameter(&"air", air)
	for m in _falls:
		m.set_shader_parameter(&"light", c)


var _away: Array[Node3D] = []
## She is up there, or she is home: what is drawn, and what follows her.
func be_inside(on: bool) -> void:
	if inside == on:
		return
	inside = on
	(rnl as Node3D).visible = not on
	if on:
		_away.clear()
		for id: NodePath in [^"ValleyFrame", ^"Buildings", ^"Attendants", ^"DeepEverfree", ^"Strip", ^"GuideTrail", ^"Appleloosa", ^"GhastlyGorge"]:
			var n := ranch.get_node_or_null(id) as Node3D
			if n != null and n.visible:
				n.visible = false
				_away.append(n)
	else:
		for n in _away:
			if is_instance_valid(n):
				n.visible = true
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", on, FIELD + Vector2(6, 4))
	if _root != null:
		_root.visible = on
	_light(1.0 if on else 0.0)
	feel.set("on", on)
	feel.visible = on


func show_for_probe() -> void:
	force_open = true
	build_all()
	be_inside(true)


func offer(from: Vector3) -> String:
	return shift.call("offer", from)


func use() -> bool:
	return bool(shift.call("use"))
