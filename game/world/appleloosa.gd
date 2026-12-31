extends Node3D
## APPLELOOSA (docs/AREA_APPLELOOSA.md): the second area, bought with bits, reached by a train ride.
##
## IT IS NOT A LEVEL YOU LOAD, no more than the deep Everfree is (world/deep_everfree.gd). The town
## stands far north-east of the valley in the same scene; it goes up a piece a frame while you walk to
## the station and ride. The ride is the join: the train really leaves the valley and really goes into
## the hill, and while its windows are black it is stood on another line (world/apple_line.gd), where
## the desert comes to it.
##
## Its own measure: x along the railway, z down the street, the street's top at the station (z -20).
## Who is in it, and why: world/apple_story.gd.

const ReaderScript := preload("res://systems/reader.gd")
const SolidBook := preload("res://systems/solid_book.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const LineScript := preload("res://world/apple_line.gd")
const StoryScript := preload("res://world/apple_story.gd")

const O := Vector3(900.0, 10.0, -900.0)
## The stretch of line where the train stands still and the desert goes by.
const LINE_O := Vector3(900.0, 10.0, -1500.0)
## The two tracks, and the canyon they lie in.
const MAIN_Z := -38.0
const SIDE_Z := -33.0
const HALF_X := 58.0
const NORTH := -47.0
const SOUTH := 60.0
const SIZE := Rect2(-150.0, -110.0, 300.0, 240.0)
const STEP := 2.5
const PAINT := "res://assets/areas/apple_ground.png"

## The valley's end of it: Ponyville's old station, a little up the line.
const RAIL_Y := 3.02
const RAIL_Z := -42.0
const PARKED := -73.0
const PORTAL_X := -121.0
const DECK := Vector3(-68.0, 3.0, -40.0)
const FIRST_DAY := 2  # from 0: Day 3
const FARE := 600

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
## Standing in Appleloosa (or on its line), the valley not drawn.
var inside := false
## 0 noon to 1 the last of the evening.
var hour := 0.0:
	set(v):
		hour = v
		if _sky > 0.0:
			_light(_sky)
var line: Node3D
var story: Node3D
var train: Node3D
## The clock tower, for its hands and bell.
var clock: Node3D
var clock_at := 12.0:
	set(v):
		clock_at = v
		_turn_hands()
var o := O
var _root: Node3D
var _built := false
var _sky := 0.0
var _day := 0
var _riding := false
var _noise := FastNoiseLite.new()
var _step_ms := PackedInt32Array()


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "Appleloosa"
	ranch = ranch_
	player = player_
	rnl = rnl_
	_noise.seed = 21
	_noise.frequency = 0.045
	rnl.set("beyond_north", self)
	line = LineScript.new()
	add_child(line)
	line.global_position = LINE_O
	line.call("setup", self)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)


func tick(phase: int, day: int) -> void:
	_day = day
	if _halt == null and is_open():
		_stand_halt()
	if _halt != null and _on_compass == null:
		_mark_station()
	story.call("tick", phase, day)


var force_open := false
func is_open() -> bool:
	return force_open or _day >= FIRST_DAY or bool(story.call("flag", "apple_ticket"))


# --- the ground ------------------------------------------------------------------------------

## How far outside the walkable town, wobbled so that no side of it is straight.
static func outside(x: float, z: float) -> float:
	var w := 2.6 * sin(z * 0.11 + 0.7) + 1.4 * sin(z * 0.29)
	var u := 2.4 * sin(x * 0.13) + 1.5 * sin(x * 0.31 + 1.0)
	var a := absf(x) - HALF_X + w
	var b := z - SOUTH + u
	var c := NORTH - z + u * 0.6
	return maxf(a, maxf(b, c))


## Red rock all round it, cut through by the railway.
func h(x: float, z: float) -> float:
	var y := 0.06 + _noise.get_noise_2d(x, z) * 0.12
	var out := outside(x, z)
	if out > 0.0:
		var k := smoothstep(0.0, 5.0, out)
		var top := 6.8 + 2.2 * sin(x * 0.07 + z * 0.05) + _noise.get_noise_2d(x * 2.0, z * 2.0) * 2.0
		top *= 1.0 - smoothstep(18.0, 44.0, out)
		# Two ledges on the way up.
		var led := top * k
		led = lerpf(led, roundf(led / 2.6) * 2.6, 0.45)
		var cut := absf(z - (MAIN_Z + SIDE_Z) * 0.5)
		y += led * (smoothstep(6.4, 10.5, cut) if absf(x) > HALF_X - 14.0 else 1.0)
	# The bed of the railway lies flat.
	var bed := absf(z - (MAIN_Z + SIDE_Z) * 0.5)
	# And the old line's, bending off north (world/apple_station.gd, along).
	if x < -90.0 and z < MAIN_Z:
		bed = minf(bed, 3.5 + (absf(x + 96.0) if z < -80.0 else absf(Vector2(x + 138.0, z + 80.0).length() - 42.0)))
	return lerpf(0.0, y, smoothstep(5.0, 7.0, bed)) if bed < 7.0 else y


## What rnl_world asks.
func ground(x: float, z: float) -> float:
	return LINE_O.y if z < O.z - 300.0 else O.y + h(x - O.x, z - O.z)


func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(O.x + x, O.y + h(x, z) + up, O.z + z)


const C_DIRT := Color("d4824f")
const C_WORN := Color("de9a66")
const C_RUT := Color("bd6e42")
const C_ORCHARD := Color("a9553a")
const C_SAGE := Color("b98a52")
const C_BANDS: Array[Color] = [Color("c8643c"), Color("e08a52"), Color("c8643c"), Color("a94a34"), Color("d8743f"), Color("f0b87c"), Color("d8743f"), Color("efa868")]


## The ground's picture is painted once (scenes/test/paint_apple_ground.gd) from the same h().
func paint_at(x: float, z: float) -> Color:
	var out := outside(x, z)
	var n := _noise.get_noise_2d(x * 3.0 + 40.0, z * 3.0)
	var y := h(x, z)
	if out > 0.4 and y > 0.7:
		var i := int((y + n * 0.7) / 1.15)
		return C_BANDS[clampi(i, 0, C_BANDS.size() - 1)]
	var c := C_DIRT
	if n > 0.30:
		c = C_DIRT.lerp(C_SAGE, 0.55)
	elif n < -0.34:
		c = C_DIRT.lerp(C_RUT, 0.5)
	# The orchard's rows.
	if x > -54.0 and x < -22.0 and z > -2.0 and z < 44.0:
		var row := fposmod(z + 2.0, 7.6)
		c = C_ORCHARD if row > 1.4 and row < 6.2 else C_ORCHARD.lerp(C_WORN, 0.35)
		if row > 3.4 and row < 4.2:
			c = C_ORCHARD.darkened(0.12)
	# The street and the square under the clock, worn pale, and the wheels' two lines in it.
	var worn := absf(x + 0.8 * sin(z * 0.12)) - 6.4 - n * 1.5 if z > -23.0 and z < 44.0 else 9.0
	worn = minf(worn, Vector2(x, z - 36.0).length() - 14.0 - n * 2.0)
	worn = minf(worn, absf(z + 25.0 + 0.7 * sin(x * 0.17)) - 3.2 - n * 1.4 if absf(x) < 46.0 else 9.0)
	worn = minf(worn, absf(z - 21.0 - sin(x * 0.2)) - 2.2 if absf(x) < 44.0 else 9.0)
	if worn < 0.0:
		c = C_WORN
		for r: float in [-1.5, 1.5]:
			if z < 40.0 and absf(x + 0.8 * sin(z * 0.12) - r) < 0.24 + n * 0.3:
				c = C_WORN.lerp(C_RUT, 0.45)
	elif worn < 0.35:
		c = c.lerp(C_WORN, 0.5)
	# Stones trodden in, and the scuffs of a great many hooves.
	var q := Vector2(x, z) / 1.9
	var cell := q.floor()
	var r1 := fposmod(sin(cell.dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0)
	var r2 := fposmod(r1 * 91.7, 1.0)
	if r1 > 0.45:
		var d := (q - cell - Vector2(0.25 + 0.5 * r2, 0.25 + 0.5 * fposmod(r1 * 37.3, 1.0))).rotated(r2 * 3.0)
		if Vector2(d.x, d.y * 1.9).length() < 0.07 + 0.16 * r2:
			c = c.lerp(C_RUT, 0.30) if r2 > 0.4 else c.lerp(C_BANDS[5], 0.6)
	return c


var _sums: Array = []
var _sums_task := -1
func _sum_ground() -> void:
	var nx := int(SIZE.size.x / STEP) + 1
	var nz := int(SIZE.size.y / STEP) + 1
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	for j in nz:
		for i in nx:
			var x := SIZE.position.x + i * STEP
			var z := SIZE.position.y + j * STEP
			vs.append(Vector3(x, h(x, z), z))
			uv.append(Vector2(float(i) / (nx - 1), float(j) / (nz - 1)))
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for j in nz:
		for i in nx:
			var l := vs[j * nx + maxi(i - 1, 0)]
			var r := vs[j * nx + mini(i + 1, nx - 1)]
			var u := vs[maxi(j - 1, 0) * nx + i]
			var d := vs[mini(j + 1, nz - 1) * nx + i]
			ns.append((d - u).cross(r - l).normalized())
			if i < nx - 1 and j < nz - 1:
				var a := j * nx + i
				for v: int in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]:
					idx.append(v)
					if absf(vs[a].x) < 76.0 and vs[a].z > -62.0 and vs[a].z < 78.0:
						faces.append(vs[v])
	_sums = [vs, ns, uv, idx, faces]


func _build_ground() -> void:
	if _sums_task >= 0:
		ReaderScript.done(_sums_task)
		WorkerThreadPool.wait_for_task_completion(_sums_task)
		_sums_task = -1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _sums[0]
	arr[Mesh.ARRAY_NORMAL] = _sums[1]
	arr[Mesh.ARRAY_TEX_UV] = _sums[2]
	arr[Mesh.ARRAY_INDEX] = _sums[3]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(PAINT)
	mesh.surface_set_material(0, ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"]))
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = mesh
	_root.add_child(mi)
	_root.add_child(flat_desert(C_DIRT, -0.14))


func _solid_ground() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	body.set_meta(&"step_surface", &"hoof_dirt")
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(_sums[4])
	cs.shape = sh
	body.add_child(cs)
	_root.add_child(body)
	_sums = []
	# The line runs on out of the canyon at both ends; you do not.
	for s: float in [-1.0, 1.0]:
		_wall(Vector3(s * (HALF_X + 2.0), 4.0, (MAIN_Z + SIDE_Z) * 0.5), Vector3(1.0, 9.0, 24.0))


func _wall(p: Vector3, size: Vector3) -> void:
	var w := StaticBody3D.new()
	w.collision_layer = LayersScript.PROPS
	w.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	w.add_child(c)
	_root.add_child(w)
	w.position = p


## The flat red country beyond, out to the haze.
static func flat_desert(c: Color, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1500, 1500)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- standing things up ------------------------------------------------------------------------

## A model's Hit part is what you bump into; it is never drawn.
static func solid(n: Node3D, layer: int) -> void:
	var hit := n.find_child("Hit", true, false) as MeshInstance3D
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	if hit != null:
		cs.shape = SolidBook.trimesh(hit.mesh)
		body.set_meta(&"step_surface", &"hoof_wood")
		hit.get_parent().add_child(body)
		body.transform = hit.transform
		hit.visible = false
	else:
		# Its own hull, not the box round it: a rock's box stopped her a metre short of the rock.
		cs.shape = SolidBook.hull(n)
		n.add_child(body)
	body.add_child(cs)


func put(id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, hard := true, up := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.position = Vector3(x, h(x, z) + up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	if hard:
		solid(n, LayersScript.PROPS)
	if id in SMALL:
		draw_to(n, 62.0)
	return n


## What nopony misses from the far end of the street.
const SMALL: Array[StringName] = [&"barrel", &"crate", &"flower_tub", &"ap_trough", &"ap_hitch", &"apple_cart", &"ap_poster"]
static func draw_to(n: Node3D, reach: float) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = reach


## Many of one model: a MultiMesh a part, in squares.
static func many(on: Node3D, id: StringName, xfs: Array, reach := 90.0, cell := 45.0, shade := false) -> void:
	var by := {}
	for xf: Transform3D in xfs:
		var k := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
		if not by.has(k):
			by[k] = []
		(by[k] as Array).append(xf)
	var src := GameProps.make(id)
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Hit":
			continue
		for k: Vector2i in by:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = (by[k] as Array).size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, by[k][i])
			(preload("res://systems/placed.gd")).keep(mm, by[k])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			if reach > 0.0:
				mmi.visibility_range_end = reach
			mmi.material_override = mi.get_surface_override_material(0)
			if not shade:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			on.add_child(mmi)
	src.free()


static func rails(on: Node3D, from_x: float, to_x: float, z: float, y := 0.0) -> void:
	var xfs := []
	var x := from_x + 3.0
	while x < to_x:
		xfs.append(Transform3D(Basis(), Vector3(x, y, z)))
		x += 6.0
	many(on, &"ap_track", xfs, 0.0, 120.0)


func lamp(p: Vector3, c: Color, r: float, e: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	_root.add_child(l)
	l.position = p
	return l


# --- the town ------------------------------------------------------------------------------------

var _steps: Array[Callable] = []
## The lights of the street, up as the sun goes.
var _lamps: Array[OmniLight3D] = []
const WEST := -8.6
const EAST := 8.6
const HOUSES := [[&"ap_bank", WEST, -10.5, 1], [&"ap_saloon", WEST, 1.6, 1], [&"ap_sheriff", WEST, 13.6, 1],
	[&"ap_hotel", EAST, -10.0, -1], [&"ap_store", EAST, 1.4, -1], [&"ap_pies", EAST, 12.8, -1]]
const STREET_LAMPS: Array[Vector3] = [Vector3(-6.0, -16.5, 0), Vector3(6.0, -4.0, PI), Vector3(-6.0, 7.8, 0), Vector3(6.0, 18.6, PI), Vector3(-9.0, 30.0, 0), Vector3(9.0, 30.0, PI)]


func _begin() -> void:
	if _root != null:
		return
	_root = Node3D.new()
	_root.name = "Town"
	add_child(_root)
	_root.global_position = O
	_root.visible = false
	_sums_task = WorkerThreadPool.add_task(_sum_ground)
	ReaderScript.task(_sums_task)
	_steps = [_build_ground, _solid_ground, _build_rails]
	for row: Array in HOUSES:
		_steps.append(_house.bind(row))
	_steps.append_array([_station, _clock_tower, _canyon, _rim, _far.bind(0), _far.bind(1), _small.bind(&"ap_scrub", 150), _small.bind(&"ap_rock", 26),
		_small.bind(&"cactus", 34), _orchard.bind(0), _orchard.bind(1), _street_things, _yard_things, _lights])
	_steps.append_array(line.call("pieces"))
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
		print("APPLELOOSA built, ms a piece: ", _step_ms)


func build_all() -> void:
	_begin()
	while not _steps.is_empty():
		_step()


func _build_rails() -> void:
	rails(_root, -330.0, 330.0, MAIN_Z)
	rails(_root, -60.0, 72.0, SIDE_Z)
	put(&"ap_buffer", 72.0, SIDE_Z, PI, 1.0, false)


func _house(row: Array) -> void:
	put(row[0], row[1], row[2], PI * 0.5 * float(row[3]))
	if row[0] == &"ap_saloon":
		for s: float in [-1.0, 1.0]:
			var d := GameProps.make(&"ap_batwing")
			_root.add_child(d)
			d.position = Vector3(WEST, h(WEST, 1.6) + 0.32, 1.6 + s * 1.1)
			d.rotation.y = PI * 0.5 if s > 0.0 else -PI * 0.5
			_doors.append(d)


var _doors: Array[Node3D] = []


func _station() -> void:
	put(&"ap_station", 0.0, -30.8, PI)


func _clock_tower() -> void:
	clock = put(&"ap_clock", 0.0, 39.0, PI)
	_turn_hands()


func _turn_hands() -> void:
	if clock == null:
		return
	for i in 4:
		for row: Array in [["Hour", clock_at / 12.0], ["Minute", fposmod(clock_at, 1.0)]]:
			var n := clock.find_child("%s_%d" % [row[0], i], true, false) as Node3D
			if n != null:
				var a := TAU * i / 4.0
				n.basis = Basis(Vector3(sin(a), 0, cos(a)), -TAU * float(row[1]))


## Swing it once.
func ring_bell(db := 2.0) -> void:
	var b := clock.find_child("Bell", true, false) as Node3D if clock != null else null
	if b == null:
		return
	story.call("snd", "clock_bell", b.global_position, db, 40.0)
	var tw := b.create_tween()
	for k in 5:
		tw.tween_property(b, "rotation:x", (0.6 - 0.12 * k) * (1.0 if k % 2 else -1.0), 0.36).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "rotation:x", 0.0, 0.3)


func _canyon() -> void:
	for s: float in [-1.0, 1.0]:
		# Midway between the two lines: 2 m off it, and the train came in through its leg
		# (scenes/test/track_sweep.gd).
		# Wider than it is high: its near leg stood between the platform, the lever and any train on its way in.
		put(&"ap_arch", s * 74.0, (MAIN_Z + SIDE_Z) * 0.5, 0.0, 1.15, false).scale = Vector3(1.0, 1.2, 1.75)
	for r: Array in [[-60.0, -52.0, 1.5], [60.5, -52.5, 1.7], [-61.0, -20.0, 1.6], [62.0, -21.0, 1.4], [-60.0, 40.0, 1.8], [59.0, 34.0, 1.6], [30.0, 60.0, 1.9], [-28.0, 60.0, 1.5], [4.0, 63.0, 1.7], [-40.0, -50.5, 1.2], [18.0, -51.0, 1.3]]:
		put(&"ap_rock", r[0], r[1], float(r[0]) * 0.7, r[2], true, -0.2)


## THE TOP OF THE CANYON (2026-12-24): she could climb its ledges and step off the end of the solid ground, 17 m
## behind the houses, into nothing. Boulders stand along the crest now, and a wall among them.
const RIM := Rect2(-73.5, -58.5, 147.0, 137.0)


func _rim() -> void:
	var c := RIM.get_center()
	for s: float in [-1.0, 1.0]:
		_wall(Vector3(c.x + s * (RIM.size.x * 0.5 + 0.5), 20.0, c.y), Vector3(1.0, 80.0, RIM.size.y + 2.0))
		_wall(Vector3(c.x, 20.0, c.y + s * (RIM.size.y * 0.5 + 0.5)), Vector3(RIM.size.x + 2.0, 80.0, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var xfs: Array = []
	var line := (MAIN_Z + SIDE_Z) * 0.5
	var round_ := 2.0 * (RIM.size.x + RIM.size.y)
	var d := 0.0
	while d < round_:
		var p := RIM.position
		if d < RIM.size.x:
			p += Vector2(d, 0)
		elif d < RIM.size.x + RIM.size.y:
			p += Vector2(RIM.size.x, d - RIM.size.x)
		elif d < 2.0 * RIM.size.x + RIM.size.y:
			p += Vector2(2.0 * RIM.size.x + RIM.size.y - d, RIM.size.y)
		else:
			p += Vector2(0, round_ - d)
		d += rng.randf_range(2.6, 3.8)
		# The trains go through.
		if absf(p.x) > HALF_X and absf(p.y - line) < 10.0:
			continue
		var s := rng.randf_range(0.8, 1.35)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)),
				Vector3(p.x, h(p.x, p.y) - 0.35, p.y)))
	# Either side of the line, where it leaves the town.
	for s: float in [-1.0, 1.0]:
		for z: float in [-11.6, -8.6, 8.6, 11.6]:
			var x := s * (HALF_X + 1.6)
			xfs.append(Transform3D(Basis(Vector3.UP, z + s).scaled(Vector3.ONE * 0.8), Vector3(x, h(x, line + z) - 0.25, line + z)))
		# Small ones up to the rails, clear of the train.
		for z: float in [-6.1, 6.1]:
			var x := s * (HALF_X + 1.6)
			xfs.append(Transform3D(Basis(Vector3.UP, s * PI * 0.5).scaled(Vector3.ONE * 0.5), Vector3(x, h(x, line + z) - 0.15, line + z)))
	many(_root, &"ap_rock", xfs, 170.0, 60.0, true)


## Table mountains, near ones over the rim and far ones in the haze.
func _far(half: int) -> void:
	var list := [[&"ap_mesa_a", -96.0, 30.0, 1.3], [&"ap_mesa_b", -86.0, 86.0, 1.2], [&"ap_mesa_c", 12.0, 104.0, 1.5], [&"ap_mesa_b", 84.0, 74.0, 1.5],
		[&"ap_mesa_a", 108.0, 14.0, 1.4], [&"ap_mesa_c", -40.0, -104.0, 1.3], [&"ap_mesa_b", 52.0, -98.0, 1.3], [&"ap_mesa_a", 60.0, 150.0, 2.6],
		[&"ap_mesa_c", -150.0, 150.0, 2.8], [&"ap_mesa_a", -215.0, 34.0, 2.6], [&"ap_mesa_b", -190.0, 60.0, 2.9], [&"ap_mesa_c", 230.0, 60.0, 3.0],
		[&"ap_mesa_b", 200.0, -70.0, 2.6], [&"ap_mesa_a", 10.0, -230.0, 3.0], [&"ap_mesa_b", -190.0, -205.0, 3.2], [&"ap_mesa_b", -20.0, 250.0, 3.6], [&"ap_mesa_c", 130.0, -190.0, 2.6]]
	for i in list.size():
		if i % 2 == half:
			var r: Array = list[i]
			var n := put(r[0], r[1], r[2], i * 1.7, r[3], false)
			n.position.y = -0.6
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if float(r[3]) > 2.0:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(n.find_child("Hit", true, false) as Node3D).visible = false


## Is it open ground for a bush?
static func _bare(x: float, z: float) -> bool:
	if absf(x) < 18.5 and z > -30.0 and z < 50.0 or z < -28.0 and z > -43.0:
		return false
	if x > -56.0 and x < -20.0 and z > -4.0 and z < 46.0:
		return false
	# The citizens' row (world/apple_fun.gd): nopony stands in front of a cactus in a hat.
	if x > 17.0 and x < 41.0 and z > -18.0 and z < -2.0:
		return false
	return outside(x, z) < 1.0 and not (absf(z + 25.0) < 4.5 or absf(z - 21.0) < 3.4)


func _small(id: StringName, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = String(id).hash()
	var xfs := []
	var tries := 0
	while xfs.size() < n and tries < 6000:
		tries += 1
		var p := Vector2(rng.randf_range(-62, 62), rng.randf_range(-52, 66))
		if not _bare(p.x, p.y):
			continue
		var s := rng.randf_range(0.7, 1.4)
		if id == &"ap_rock":
			s = rng.randf_range(0.25, 0.7)
		elif id == &"cactus":
			s = rng.randf_range(0.8, 1.5)
			if xfs.any(func(q: Transform3D) -> bool: return Vector2(q.origin.x, q.origin.z).distance_to(p) < 5.0):
				continue
			_post(p, 0.4 * s, 2.4)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, h(p.x, p.y) - 0.04, p.y)))
	many(_root, id, xfs, 130.0, 60.0, id != &"ap_scrub")


## Lengths of fence, [x, z, yaw] each: drawn as one, each with something to bump into.
func _fences(rows: Array) -> void:
	var xfs := []
	for r: Array in rows:
		xfs.append(Transform3D(Basis(Vector3.UP, r[2]), Vector3(r[0], h(r[0], r[1]), r[1])))
		_wall(xfs[-1].origin + Vector3(0, 0.6, 0), Vector3(3.0, 1.2, 0.2) if is_zero_approx(r[2]) else Vector3(0.2, 1.2, 3.0))
	many(_root, &"ap_fence", xfs, 140.0, 60.0, true)


func _post(p: Vector2, r: float, tall: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = tall
	cs.shape = cy
	cs.position.y = tall * 0.5
	body.add_child(cs)
	_root.add_child(body)
	body.position = Vector3(p.x, h(p.x, p.y), p.y)


## Sweet Apple Acres' own trees, in rows of red dirt (the valley's kit: docs/AREA_STYLE.md).
const ORCHARD_TREE := "rnl_appleacres_tree_new1_revamp"
func _orchard(half: int) -> void:
	if half == 1:
		# Its fence, open on the street's side.
		var rail := []
		for x in range(-54, -24, 3):
			for z: float in [-4.0, 46.0]:
				rail.append([x + 1.5, z, 0.0])
		for z in range(-4, 46, 3):
			rail.append([-55.5, z + 1.5, PI * 0.5])
			if absf(z + 1.5 - 21.0) > 3.4:
				rail.append([-22.4, z + 1.5, PI * 0.5])
		_fences(rail)
		return
	var lib: Dictionary = rnl.get("lib_meshes")
	var xfs := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 5:
		for j in 6:
			var p := Vector2(-50.5 + i * 6.0 + (j % 2) * 1.6, 1.4 + j * 7.6)
			if absf(p.y - 21.0) < 3.6:
				continue
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 0.01 * rng.randf_range(0.9, 1.12)), Vector3(p.x, h(p.x, p.y) - 0.05, p.y)))
			_post(p, 0.45, 3.0)
	if not lib.has(ORCHARD_TREE):
		push_warning("appleloosa: no %s" % ORCHARD_TREE)
		return
	var by := {0: [], 1: []}
	for xf: Transform3D in xfs:
		(by[0 if xf.origin.z < 21.0 else 1] as Array).append(xf)
	for k: int in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lib[ORCHARD_TREE]
		mm.instance_count = (by[k] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, by[k][i])
		(preload("res://systems/placed.gd")).keep(mm, by[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		_root.add_child(mmi)


func _street_things() -> void:
	for r: Array in [[&"ap_trough", -5.2, -4.6, PI * 0.5], [&"ap_hitch", 5.3, 7.4, PI * 0.5], [&"ap_hitch", -5.3, 8.4, PI * 0.5], [&"ap_trough", 15.6, -21.4, 0.0],
			[&"barrel", -6.2, -5.9, 0.0], [&"barrel", -7.1, -5.6, 1.0], [&"barrel", 6.6, 7.0, 2.0], [&"crate", 6.4, -4.9, 0.4], [&"crate", 7.2, -5.6, 1.1],
			[&"barrel", 17.9, -21.7, 0.3], [&"crate", -11.6, -20.4, 0.7], [&"crate", -12.6, -20.9, 0.1]]:
		var n := put(r[0], r[1], r[2], r[3])
		if r[0] == &"crate":
			n.position.y += 0.4
	for r: Array in [[-6.7, 17.2], [6.7, 6.4], [-6.6, -17.2]]:
		put(&"flower_tub", r[0], r[1], 0.3, 1.0, true)
	for p: Vector2 in [Vector2(-7.4, -20.6), Vector2(-26.0, -20.0), Vector2(28.0, -18.0), Vector2(46.0, -19.0), Vector2(-46.0, -20.0)]:
		put(&"ap_pole", p.x, p.y, PI * 0.5, 1.0, false)
		_post(p, 0.2, 5.0)
	for i in 5:
		put(&"ap_pole", -84.0 + i * 42.0, MAIN_Z - 4.6, 0.0, 1.0, false)


## East of the street: the corral, hay, the tank that fills the engines.
func _yard_things() -> void:
	put(&"water_tower", 24.0, -28.0, 0.4, 2.9)
	var rail := []
	for i in 6:
		for z: float in [28.0, 44.0]:
			rail.append([25.5 + i * 3.0, z, 0.0])
	for i in 5:
		rail.append([42.0, 29.9 + i * 3.0, PI * 0.5])
		if i != 2:
			rail.append([24.0, 29.9 + i * 3.0, PI * 0.5])
	_fences(rail)
	for r: Array in [[31.0, 33.0, 0.2, 0], [32.2, 34.0, 1.2, 0], [31.6, 33.5, 0.6, 1], [38.0, 40.0, 0.9, 0]]:
		put(&"barrel", r[0], r[1], r[2], 1.0, true, 1.2 * float(r[3]))
	put(&"apple_cart", 27.0, 8.0, 0.8, 1.2)
	put(&"apple_cart", -19.0, 21.0, 1.7, 1.2)
	put(&"ap_poster", 13.4, -23.2, PI * 0.1)


func _lights() -> void:
	for p in STREET_LAMPS:
		put(&"ap_lamp", p.x, p.y, p.z)
		var l := lamp(Vector3(p.x + 0.62 * cos(p.z), 3.0, p.y - 0.62 * sin(p.z)), Color(1.0, 0.78, 0.46), 11.0, 0.0)
		_lamps.append(l)
	_lamps.append(lamp(Vector3(-13.0, 3.6, 1.6), Color(1.0, 0.8, 0.5), 9.0, 0.5))
	_lamps.append(lamp(Vector3(-4.0, 3.4, -28.6), Color(1.0, 0.8, 0.5), 9.0, 0.2))


# --- the valley's end of it ------------------------------------------------------------------------

## THE STATION IS ON THE COMPASS from the day the train runs, like the pens and the Market. It was only there while
## Appleloosa was the day's story (Day 10): till then there was a train, and nothing said where.
var _on_compass: Node3D
func _mark_station() -> void:
	var compass := ranch.get_node_or_null(^"HUD/Compass") if ranch != null else null
	if compass == null:
		return
	_on_compass = Node3D.new()
	_on_compass.name = "Station"
	_halt.add_child(_on_compass)
	_on_compass.global_position = DECK
	compass.call("add_place", "Train station", PlaceSign.Icon.TRAIN, _on_compass)


var _halt: Node3D
func _stand_halt() -> void:
	_halt = Node3D.new()
	_halt.name = "Halt"
	add_child(_halt)
	# (The parked engine reaches to -56.6: the buffer begins a hoof after that, not in it.)
	rails(_halt, -132.0, -54.7, RAIL_Z, RAIL_Y)
	var stand := func(id: StringName, p: Vector3, yaw: float, hard := false, s := 1.0) -> Node3D:
		var n := GameProps.make(id)
		_halt.add_child(n)
		n.global_position = p
		n.rotation.y = yaw
		n.scale = Vector3.ONE * s
		if hard:
			solid(n, LayersScript.PROPS)
		return n
	stand.call(&"ap_buffer", Vector3(-54.7, RAIL_Y, RAIL_Z), PI, true)
	stand.call(&"ap_platform", DECK, PI, true)
	stand.call(&"ap_portal", Vector3(PORTAL_X, RAIL_Y - 0.2, RAIL_Z), 0.0, true)
	var hill: Node3D = stand.call(&"ap_hill", Vector3(PORTAL_X - 1.0, RAIL_Y - 1.2, RAIL_Z), 0.0)
	GameProps.tint(hill, Color("a9bf35"))
	var y := func(x: float, z: float) -> float: return float(rnl.call("surface_at", x, z))
	stand.call(&"ap_poster", Vector3(-55.0, y.call(-55.0, -44.4), -44.4), 0.18, true)
	# A little of the desert has come in on the wheels: red dust, a sage bush, a cactus in a tub.
	for r: Array in [[-61.0, -44.8, 2.6], [-70.0, -45.2, 3.4], [-79.0, -44.6, 2.4], [-58.6, -40.6, 1.8], [-77.0, -39.2, 1.9], [-88.0, -44.2, 2.6]]:
		var d := Decal.new()
		d.texture_albedo = _dust()
		d.size = Vector3(float(r[2]) * 2.0, 1.2, float(r[2]) * 1.5)
		d.modulate = Color("d4824f")
		d.cull_mask = 1
		_halt.add_child(d)
		d.global_position = Vector3(r[0], float(y.call(r[0], r[1])), r[1])
		d.rotation.y = float(r[0])
	for r: Array in [[-60.6, -45.4], [-72.0, -46.4], [-82.0, -45.6], [-78.4, -38.8]]:
		stand.call(&"ap_scrub", Vector3(r[0], float(y.call(r[0], r[1])) - 0.03, r[1]), float(r[0]), false, 0.9)
	stand.call(&"ap_rock", Vector3(-86.0, float(y.call(-86.0, -46.0)) - 0.1, -46.0), 1.0, true, 0.5)
	(stand.call(&"cactus", Vector3(-63.0, 3.9, -38.6), 0.4, false, 0.55) as Node3D).name = "Cactus"
	stand.call(&"crate", Vector3(-72.6, 4.3, -38.7), 0.3, true)
	stand.call(&"barrel", Vector3(-73.8, 3.9, -38.6), 0.0, true, 0.8)
	# The black inside the hill.
	_halt.add_child(black_box(Vector3(60.0, 8.2, 6.2), Vector3(PORTAL_X - 30.6, RAIL_Y + 3.6, RAIL_Z)))
	_open_line()
	train = Node3D.new()
	train.name = "Train"
	add_child(train)
	_make_train(train)
	_park()


static func black_box(size: Vector3, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.03, 0.025, 0.04)
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	return mi


static func _dust() -> Texture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.75))
	g.gradient.set_color(1, Color(1, 1, 1, 0.0))
	g.gradient.set_offset(0, 0.55)
	return g


## The valley's trees that hang over the rails, out of the way.
func _open_line() -> void:
	for mmi: MultiMeshInstance3D in (rnl as Node).find_children("*", "MultiMeshInstance3D", true, false):
		var mm := mmi.multimesh
		if mm == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		var big := mm.mesh.get_aabb().size if mm.mesh != null else Vector3.ZERO
		for i in mm.instance_count:
			var xf := mmi.global_transform * mm.get_instance_transform(i)
			var p := xf.origin
			if p.x < -52.0 and p.x > -150.0 and absf(p.z - RAIL_Z) < 9.0:
				var s := xf.basis.get_scale()
				var wide := maxf(big.x * s.x, maxf(big.y * s.y, big.z * s.z)) * 0.5
				if big.length() * s.x > 1.6 and absf(p.z - RAIL_Z) < 1.8 + wide:
					mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), mm.get_instance_transform(i).origin))


func _make_train(on: Node3D) -> void:
	for r: Array in [[&"ap_pinkie", 16.5], [&"ap_tender", 8.8], [&"ap_coach", 0.0], [&"ap_coach", -10.9]]:
		var n := GameProps.make(r[0])
		on.add_child(n)
		n.position.x = r[1]
		if r[0] == &"ap_tender":
			GameProps.tint(n, Color("ff8fbf"))
		solid(n, LayersScript.PROPS)


func _park() -> void:
	train.global_position = Vector3(PARKED, RAIL_Y, RAIL_Z)
	train.rotation.y = PI
	_turned = false


## RAINBOW DASH'S COURSE GOES ROUND THE RAILS, and through the last carriage (2026-12-26: a race stopped dead against it; the
## train comes on Day 3 and she on Day 5). While she is up for a race it is out on a run, in its tunnel, and back
## after. E on the platform still takes you: it comes in for that (_ride_out).
const IN_TUNNEL := -165.0
func out_on_a_run(out: bool) -> void:
	if train == null or _riding or inside or _on_line or out == (train.global_position.x < PORTAL_X):
		return
	_park()
	if out:
		train.global_position.x = IN_TUNNEL


## Smoke from the funnel, a puff at a time.
var _puff_t := 0.0
func _smoke(delta: float, v: float) -> void:
	_puff_t -= delta * (0.5 + v * 0.18)
	if _puff_t > 0.0 or train == null or not train.is_visible_in_tree():
		return
	_puff_t = 0.42
	story.call("puff", train.to_global(Vector3(19.05, 4.7, 0)), 0.9, Color(1, 0.97, 0.98), 2.6, 1.8, -train.global_basis.x * (v * 1.3 if _on_line else 0.0))


# --- every frame -------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var p := player.global_position
	if _root == null and _halt != null and Vector2(p.x + 68.0, p.z + 40.0).length() < 42.0:
		_begin()
	elif not _steps.is_empty() and PiecePace.may() and bool(story.call("may_step", _steps[0])) and (_sums_task < 0 or WorkerThreadPool.is_task_completed(_sums_task)):
		_step()


func _process(delta: float) -> void:
	if train == null:
		return
	if not _riding and not inside and player.global_position.distance_to(train.global_position) < 90.0:
		_smoke(delta, 0.4)
	if _turned and not inside and not _riding and player.global_position.distance_to(train.global_position) > 70.0:
		_park()
	if not _doors.is_empty() and inside:
		for i in _doors.size():
			var d := _doors[i]
			var g := d.global_position + Vector3(0, 0, -1.0 if i == 1 else 1.0) * 1.1
			var near := clampf(1.0 - Vector2(player.global_position.x - g.x, player.global_position.z - g.z).length() / 1.8, 0.0, 1.0)
			var way := 1.0 if player.global_position.x > d.global_position.x else -1.0
			var rest := PI * 0.5 if i == 1 else -PI * 0.5
			var open := near * 1.3 * way * (1.0 if i == 1 else -1.0)
			d.rotation.y = lerp_angle(d.rotation.y, rest + open, 1.0 - exp(-7.0 * delta))


## The desert's sky: k 0 the valley's own, 1 all of it.
func _light(k: float) -> void:
	_sky = k
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_desert", k, hour)
	for i in _lamps.size():
		var e := smoothstep(0.55, 0.95, hour) * 1.7
		_lamps[i].light_energy = maxf(e, 0.5) if i >= 6 else e


func _dark(k: float) -> void:
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_wood", 0.0, k)


var _away: Array[Node3D] = []
## She is there, or she is home: what is drawn, and what follows her.
func be_inside(on: bool) -> void:
	if inside == on:
		return
	inside = on
	(rnl as Node3D).visible = not on
	if on:
		_away.clear()
		for id: NodePath in [^"ValleyFrame", ^"Buildings", ^"Attendants", ^"DeepEverfree", ^"Strip", ^"GuideTrail"]:
			var n := ranch.get_node_or_null(id) as Node3D
			if n != null and n.visible:
				n.visible = false
				_away.append(n)
	else:
		for n in _away:
			if is_instance_valid(n):
				n.visible = true
	if _halt != null:
		_halt.visible = not on
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", on, Vector2(-66.0, -37.0))
	if _root != null:
		_root.visible = on
	_light(1.0 if on else 0.0)


## Between the town and its line: only one of them is drawn.
func on_line(on: bool) -> void:
	_root.visible = not on
	line.call("show_line", on)


func show_for_probe() -> void:
	force_open = true
	if _halt == null:
		_stand_halt()
	build_all()
	be_inside(true)
	on_line(false)
	train.global_position = O + Vector3(AWAY_X, 0, SIDE_Z)
	train.rotation.y = 0.0


# --- the ride ----------------------------------------------------------------------------------------

## Where the train waits in the town, past the platform.
const AWAY_X := 36.0
const STOP_X := -2.0
var _turned := false
var _v := 0.0
var _seat_side := 1.0
## Who sits across from you on the way home (world/apple_story.gd).
var guest: Node3D


func offer(from: Vector3) -> String:
	if _riding or Cinematic.is_playing():
		return ""
	if not inside and _halt != null:
		# Not between two ropes, in the middle of Trixie's show: E there was 600 bits (playtest 2026-12-24).
		var show := ranch.get("_show") as Node3D
		if show != null and bool(show.call("playing")):
			return ""
		var dash := ranch.get("_rainbow_run") as Node3D
		if dash != null and bool(dash.call("racing")):
			return ""
		if Vector2(from.x - DECK.x, from.z - DECK.z).length() < 9.0 and absf(from.z - DECK.z) < 4.0:
			return "ride to Appleloosa" if bool(story.call("flag", "apple_ticket")) else "buy a ticket (%d bits)" % FARE
		return ""
	if inside:
		if bool(story.call("may_leave")) and Vector2(from.x - (O.x + train_door()), from.z - (O.z + SIDE_Z)).length() < 4.6:
			return "ride home"
		return story.call("offer", from)
	return ""


func train_door() -> float:
	return AWAY_X - 10.9


func use() -> bool:
	var what := offer(player.global_position)
	if what == "":
		return false
	if what.begins_with("buy"):
		var eco: Object = ranch.get("_economy")
		if not bool(eco.call("can_afford", FARE)):
			ranch.call("_toast", "The ticket is %d bits." % FARE)
			return true
		eco.call("spend", FARE)
		story.call("set_flag", "apple_ticket")
		_ride_out()
	elif what == "ride to Appleloosa":
		_ride_out()
	elif what == "ride home":
		_ride_home()
	else:
		return bool(story.call("use"))
	return true


## Her seat: by the window, in the middle of the first carriage.
func _seat() -> Vector3:
	return train.to_global(Vector3(-0.62, 1.62, 0.78 * _seat_side))


func _sit() -> void:
	player.global_position = _seat()
	player.velocity = Vector3.ZERO
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		# Along the train, turned a little to the glass.
		var ahead := train.global_basis * Vector3(1, 0, 0.55 * _seat_side)
		vis.rotation = Vector3(0, atan2(-ahead.x, -ahead.z), 0)
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.current_animation != "sit" and an.has_animation("sit"):
		an.play("sit", 0.0)
	if guest != null:
		# The middle of the bench across from hers, her hooves' floor under it (its cushion is 0.55 up: apple_story.gd).
		var g := train.to_global(Vector3(0.56, 1.18, 0.8 * _seat_side))
		guest.global_position = g
		var back := train.global_basis * Vector3(-1, 0, 0.5 * _seat_side)
		guest.rotation.y = atan2(-back.x, -back.z)


func _marker(p: Vector3) -> Node3D:
	var m := Node3D.new()
	train.add_child(m)
	m.position = p
	return m


## A shot riding with the train, both ends given in its own measure. You are in every one: it looks past you at what you look at
## (2026-12-26: taken for in the way, and the carriage went empty).
## (No "call" in what it gives: a shot takes all of it for its own, and an empty one took the shot's away. She never said
## how many bows she had counted, and the hill never came.)
func _aboard(from: Vector3, to: Vector3, look: Vector3, secs: float, fov: float) -> Dictionary:
	var eye := _marker(from)
	if from != to:
		eye.create_tween().tween_property(eye, "position", to, secs + 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return {"from": Vector3.ZERO, "to": Vector3.ZERO, "follow": eye, "look_node": _marker(look), "look_height": 0.0,
		"time": secs, "fov": fov, "dof_amount": 0.0, "with_you": true}


func _roll(secs: float, from_v: float, to_v: float) -> void:
	_v = from_v
	Cinematic.cue(self).tween_property(self, "_v", to_v, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## One frame of the ride: the train goes, or the desert does, and she sits in it.
var _on_line := false
func _ride_step(delta: float) -> void:
	if _on_line:
		line.set("v", _v * (1.0 if train.rotation.y < 1.0 else -1.0))
	else:
		train.global_position += train.global_basis.x * _v * delta
	_smoke(delta, _v)
	_sit()
	_train_noise.call("step", delta, _v, train.to_global(Vector3(19.05, 4.7, 0)), _seat(), _in_hill())


## What it sounds like (world/train_sound.gd), and a sunny tune under it from one station to the other.
const TrainSoundScript := preload("res://world/train_sound.gd")
var _train_noise: Node3D


func _in_hill() -> bool:
	if _on_line:
		var tube := line.get("_tube") as Node3D
		return tube != null and tube.visible and absf(float(line.get("_tube_x"))) < 100.0
	return not inside and train.global_position.x < PORTAL_X


func _hold_tune(ctx: StringName) -> void:
	var score := get_node_or_null(^"/root/Music")
	if score != null and bool(ranch.get("_interactive")):
		score.call("hold", ctx)


func _start_ride() -> void:
	_riding = true
	if _train_noise == null:
		_train_noise = TrainSoundScript.new()
		add_child(_train_noise)
	_train_noise.call("start")
	_hold_tune(&"town")
	story.call("quiet", true)
	player.set_physics_process(false)
	get_tree().process_frame.connect(_ride_frame)


func _ride_frame() -> void:
	if get_tree().paused:
		return
	_ride_step(get_process_delta_time())


func _end_ride() -> void:
	if get_tree().process_frame.is_connected(_ride_frame):
		get_tree().process_frame.disconnect(_ride_frame)
	for n in train.get_children():
		if n is Node3D and n.get_child_count() == 0 and not n is MeshInstance3D:
			n.queue_free()
	line.set("v", 0.0)
	_v = 0.0
	_dark(0.0)
	_riding = false
	_train_noise.call("stop")
	_hold_tune(&"")
	story.call("quiet", false)
	player.set_physics_process(true)


## Not while the last pieces of the town are still going up.
func _ready_for_it() -> void:
	if not _built:
		build_all()


## From inside the black of the hill to the middle of the desert's.
func _to_line(way: float) -> void:
	_ready_for_it()
	be_inside(true)
	on_line(true)
	_on_line = true
	train.global_position = LINE_O
	train.rotation.y = 0.0 if way > 0.0 else PI
	line.call("in_tunnel", way)
	_dark(1.0)
	Cinematic.cue(self).tween_method(_dark, 1.0, 0.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## Coming in: the brakes, not hard; the platform's bell; and steam let go. On the ride's own clock: skipped with it.
func _stopping(at: Vector3, after: float, bell: Vector3) -> void:
	var tw := Cinematic.cue(self)
	for c: Array in [[after, "brakes", at, -4.0], [0.9, "station_bell", bell, -4.0], [0.7, "hiss", at, -11.0]]:
		tw.tween_interval(c[0])
		tw.tween_callback(func() -> void:
			if _riding:
				story.call("snd", c[1], c[2], c[3], 11.0, 1.0))


func _ride_out() -> void:
	hour = 0.0
	guest = null
	_seat_side = -1.0
	_park()
	_on_line = false
	_start_ride()
	_sit()
	var off := Vector3(PARKED, RAIL_Y, RAIL_Z)
	var shots: Array = [
		# From the platform: it goes.
		{"from": off + Vector3(-16.0, 1.9, -5.2), "to": off + Vector3(-17.5, 2.1, -5.6), "look": off + Vector3(-3.0, 2.6, 0), "look_to": off + Vector3(-9.0, 2.5, 0), "time": 4.2, "fov": 58.0, "dof_amount": 0.0,
			"call": func() -> void:
				story.call("snd", "station_bell", DECK + Vector3(0, 2.5, 0), -8.0, 14.0, 1.0)
				story.call("snd", "whistle", train.to_global(Vector3(16, 4, 0)), -8.0, 11.0, 1.0)
				story.call("snd", "hiss", train.to_global(Vector3(17, 1, 0)), -11.0, 7.0, 1.0)
				_roll(4.2, 0.0, 5.5)},
		{"time": 6.4, "setup": func() -> Dictionary:
			return _aboard(Vector3(-1.95, 2.95, 0.75), Vector3(-1.75, 2.9, 0.6), Vector3(5.0, 2.35, -7.0), 6.4, 68.0), "call": func() -> void: _roll(4.0, 5.5, 8.0)},
		# The hill takes it. (From 8 m aside the lens was in a tree.)
		{"from": Vector3(PORTAL_X + 16.6, RAIL_Y + 3.2, RAIL_Z - 4.7), "to": Vector3(PORTAL_X + 16.0, RAIL_Y + 3.0, RAIL_Z - 4.5), "look": Vector3(PORTAL_X + 2.0, RAIL_Y + 2.8, RAIL_Z), "time": 2.6, "fov": 56.0, "dof_amount": 0.0,
			"call": func() -> void:
				train.global_position.x = PORTAL_X + 14.0
				_v = 8.5},
		# Black; and then it is not.
		{"time": 7.6, "setup": func() -> Dictionary:
			_seat_side = 1.0
			_to_line(1.0)
			_v = 17.0
			_sit()
			if _herd_runs():
				Cinematic.cue(self).tween_callback(func() -> void: (story.get("herd") as Object).call("run_beside", line)).set_delay(1.4)
			return _aboard(Vector3(-1.95, 2.95, -0.75), Vector3(-1.75, 2.9, -0.6), Vector3(5.0, 2.5, 7.0), 7.6, 68.0)},
		{"from": LINE_O + Vector3(27.0, 3.0, 17.0), "to": LINE_O + Vector3(-9.0, 7.0, 24.0), "look": LINE_O + Vector3(9.0, 2.6, 0), "look_to": LINE_O + Vector3(5.0, 3.4, 0), "time": 6.0, "fov": 58.0, "dof_amount": 0.0,
			"call": func() -> void: line.call("in_open")},
		{"time": 3.0, "setup": func() -> Dictionary:
			return _aboard(Vector3(1.5, 2.85, 2.5), Vector3(1.3, 2.8, 2.3), Vector3(-0.6, 2.75, 0.7), 3.0, 46.0)},
		# In under the arch, to a sign you can read from the moon.
		{"from": O + Vector3(-27.0, 3.0, -25.0), "to": O + Vector3(-23.0, 2.7, -24.0), "look": O + Vector3(-36.0, 3.0, SIDE_Z), "look_to": O + Vector3(-3.0, 4.4, -30.6), "time": 6.4, "fov": 60.0, "dof_amount": 0.0,
			"setup": func() -> Dictionary:
				_on_line = false
				on_line(false)
				(story.get("herd") as Object).call("stop_beside")
				train.global_position = O + Vector3(-52.0, 0, SIDE_Z)
				train.rotation.y = 0.0
				_v = 14.0
				Cinematic.cue(self).tween_property(self, "_v", 1.0, 6.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				story.call("snd", "whistle", O + Vector3(-30, 4, -33), -7.0, 11.0, 1.0)
				_stopping(O + Vector3(-12.0, 1.5, SIDE_Z), 3.2, O + Vector3(-3.0, 3.0, -30.6))
				return {}},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	# However it ended: she is on the platform and the train is in.
	(story.get("herd") as Object).call("stop_beside")
	if not inside:
		_to_line(1.0)
	_on_line = false
	on_line(false)
	_end_ride()
	_light(1.0)
	train.rotation.y = 0.0
	train.global_position = O + Vector3(STOP_X, 0, SIDE_Z)
	ranch.call("_place_player", O + Vector3(-3.0, 1.0, -29.6), PI)
	_pull_ahead()
	story.call("arrived")


## The herd races the train ("Over a Barrel"): every ride till there is a deal, and every other day after.
func _herd_runs() -> bool:
	return not bool(story.call("flag", "herd_done")) or _day % 2 == 0


## Out of the way of the platform, slowly.
func _pull_ahead() -> void:
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(train, "global_position:x", O.x + AWAY_X, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_train_noise.call("pull_ahead", train, 9.0, 1.2)


func _ride_home() -> void:
	guest = story.call("guest_aboard")
	_seat_side = -1.0
	_start_ride()
	_on_line = false
	train.rotation.y = PI
	train.global_position = O + Vector3(20.0, 0, SIDE_Z)
	_sit()
	var home := Vector3(PARKED - 5.0, RAIL_Y, RAIL_Z)
	var shots: Array = [
		{"from": O + Vector3(-24.0, 2.6, -39.5), "to": O + Vector3(-22.0, 3.0, -40.2), "look": O + Vector3(2.0, 3.0, SIDE_Z), "look_to": O + Vector3(-30.0, 3.0, SIDE_Z), "time": 4.0, "fov": 60.0, "dof_amount": 0.0,
			"call": func() -> void:
				story.call("snd", "station_bell", O + Vector3(-3.0, 3.0, -30.6), -3.0, 14.0, 1.0)
				story.call("snd", "whistle", train.global_position, -5.0, 30.0, 1.0)
				story.call("snd", "hiss", train.global_position, -6.0, 16.0, 1.0)
				# (Done before the cut: it held the train at 11 on the line, and the hill's dark was there before the hill.)
				_roll(3.9, 2.0, 11.0)},
		{"time": 9.0, "setup": func() -> Dictionary:
			_seat_side = 1.0
			on_line(true)
			_on_line = true
			train.global_position = LINE_O
			train.rotation.y = PI
			line.call("in_open")
			_v = 17.0
			_sit()
			return _aboard(Vector3(-1.95, 2.95, -0.75), Vector3(-1.75, 2.9, -0.6), Vector3(4.0, 2.4, 6.0), 9.0, 68.0),
			"call": func() -> void:
				story.call("ride_talk")
				var tw := Cinematic.cue(self)
				tw.tween_interval(6.6)
				tw.tween_callback(func() -> void: line.call("tunnel_comes", -1.0))
				tw.tween_method(_dark, 0.0, 1.0, 1.6)},
		{"from": Vector3(PORTAL_X + 24.0, RAIL_Y + 2.6, RAIL_Z - 6.5), "to": Vector3(PORTAL_X + 27.0, RAIL_Y + 2.8, RAIL_Z - 7.0), "look": Vector3(PORTAL_X + 2.0, RAIL_Y + 2.8, RAIL_Z), "look_to": home + Vector3(4, 2.4, 0), "time": 5.6, "fov": 58.0, "dof_amount": 0.0,
			"setup": func() -> Dictionary:
				_home_again()
				train.global_position = Vector3(PORTAL_X - 22.0, RAIL_Y, RAIL_Z)
				_v = 13.0
				Cinematic.cue(self).tween_property(self, "_v", 5.0, 5.0)
				Cinematic.cue(self).tween_method(_dark, 1.0, 0.0, 1.2)
				story.call("snd", "whistle", Vector3(PORTAL_X, 6, RAIL_Z), -7.0, 24.0, 1.0)
				_stopping(home + Vector3(-8.0, 1.5, 0), 3.0, DECK + Vector3(0, 2.5, 0))
				return {}},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_home_again()
	_end_ride()
	train.rotation.y = 0.0
	train.global_position = home
	_turned = true
	ranch.call("_place_player", Vector3(DECK.x - 5.0, DECK.y + 1.0, DECK.z + 1.1), -PI * 0.5)
	story.call("home")


func _home_again() -> void:
	_on_line = false
	line.call("show_line", false)
	be_inside(false)
	train.rotation.y = 0.0
