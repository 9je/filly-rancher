extends Node3D
## LAS PEGASUS (docs/AREA_LASPEGASUS.md): a resort in the clouds, a balloon ride away. The place itself; who is in it and
## what goes on is world/vegas_story.gd.
##
## Built like Canterlot (world/canterlot.gd): far to the west in the same scene, a piece a frame once the balloon stands in
## the valley, and nothing of it before that. ONE ROOM AT A TIME is drawn (ROOMS).
##
## ITS OWN MEASURE: in is -z. The balloon port is at z 96, the bridge from there to z 35, the resort round the origin. The
## hall is inside it. Through the hall's doors: the stage to the west (x -72..-25), the arcade to the east (27..57), the
## Wild Blue Yonder to the north (z -40..-73). The back rooms are north of that, and nopony sees them from outside.

const GameProps := preload("res://world/game_props.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const SolidBook := preload("res://systems/solid_book.gd")
const PlacedScript := preload("res://systems/placed.gd")
const TrackScript := preload("res://world/vegas_track.gd")
const StoryScript := preload("res://world/vegas_story.gd")

const O := Vector3(-5200.0, 260.0, 0.0)
const OURS := 700.0
const PORT := Vector2(0.0, 96.0)
const BRIDGE_Z := 83.2
const BRIDGE := 48.0
const RISE := 2.6
const HALL := 21.0
const HIGH := 13.0
const STAGE_X := -48.5
## The front edge of the boards; the house is south of it.
const STAGE_Z := -2.0
const BOARDS := 1.2
const ARC_X := 42.0
const YONDER := Vector2(0.0, -60.0)
const DECK := 1.4
const BACK := Vector2(0.0, -101.0)
## His office hangs on the hall's wall, up this high; its middle.
const OFFICE_A := 150.0
const OFFICE_Y := 6.2

## What is drawn from where.
const ROOMS := {
	&"port": [&"port", &"front", &"sky", &"track"],
	&"yonder": [&"yonder", &"front", &"sky", &"track"],
	&"ride": [&"port", &"yonder", &"front", &"sky", &"track"],
	&"hall": [&"hall"],
	&"arcade": [&"arcade"],
	&"stage": [&"stage"],
	&"back": [&"back"],
	&"tunnel": [],
}
const INDOORS: Array[StringName] = [&"hall", &"arcade", &"stage", &"back", &"tunnel"]
## The doors: from a room, where to walk (x, z, how near), to which room, and where you come out (x, z, looking at x, z).
const DOORS := {
	&"port": [[&"hall", Vector3(0, 26.6, 2.6), Vector4(0, 17.6, 0, 0)]],
	&"hall": [[&"port", Vector3(0, 21.9, 2.0), Vector4(0, 30.0, 0, 60)], [&"stage", Vector3(-21.9, 0, 2.0), Vector4(-28.6, 9.0, -48, 4)],
		[&"arcade", Vector3(21.9, 0, 2.0), Vector4(30.6, 0, 42, 0)], [&"yonder", Vector3(0, -21.9, 2.0), Vector4(0, -46.0, 0, -60)]],
	&"stage": [[&"hall", Vector3(-26.0, 9.0, 1.9), Vector4(-17.0, 0, 0, 0)]],
	&"arcade": [[&"hall", Vector3(28.0, 0, 1.9), Vector4(17.0, 0, 0, 0)]],
	&"yonder": [[&"hall", Vector3(0, -42.6, 2.4), Vector4(0, -17.0, 0, 0)]],
	&"back": [[&"hall", Vector3(0, -88.9, 1.9), Vector4(-13.6, -10.8, 0, 0)]],
}
## Where the balloon stands in the valley, and which way it leaves.
const STAND := Vector2(-81.0, -20.0)


func stands_near(p: Vector2, r := 16.0) -> bool:
	return balloon != null and balloon.visible and not inside and p.distance_to(STAND) < r


var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
var inside := false
var room: StringName = &""
var story: Node3D
## The one you came in: it stands in the valley, or here at the port.
var balloon: Node3D
## The way home and the way on, for the compass.
var home := Node3D.new()
var on := Node3D.new()
var track: TrackScript
var night := 0.0
## 1: all the lights there are.
var power := 1.0
var statue: Node3D
var _groups := {}
var _root: Node3D
var _built := false
var _steps: Array[Callable] = []
var _step_ms := PackedInt32Array()
var _away: Array[Node3D] = []
var _before: Object
var _turns: Array = []
var _meshes := {}
var _places: Array = []


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "LasPegasus"
	# After the valley's own grade.
	process_priority = 110
	ranch = ranch_
	player = player_
	rnl = rnl_
	_before = rnl.get("beyond_west")
	rnl.set("beyond_west", self)
	add_child(home)
	add_child(on)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)


func tick(phase: int, day: int) -> void:
	story.call("tick", phase, day)


func offer(from: Vector3) -> String:
	return "" if Cinematic.is_playing() else String(story.call("offer", from))


func use() -> bool:
	return bool(story.call("use"))


# --- the ground --------------------------------------------------------------------------------

static func h(x: float, z: float) -> float:
	if absf(x) < 3.5 and z < BRIDGE_Z and z > BRIDGE_Z - BRIDGE:
		return RISE * pow(sin(PI * (BRIDGE_Z - z) / BRIDGE), 2.0)
	if absf(x - STAGE_X) < 22.0 and z < STAGE_Z and z > STAGE_Z - 12.0:
		return BOARDS
	if absf(x) < 7.0 and absf(z - YONDER.y) < 3.5:
		return DECK
	return 0.0


## What rnl_world asks.
func ground(x: float, z: float) -> float:
	if absf(x - O.x) > OURS:
		return float(_before.call("ground", x, z)) if _before != null else 0.0
	return O.y + h(x - O.x, z - O.z)


func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(O.x + x, O.y + h(x, z) + up, O.z + z)


func here() -> Vector2:
	return Vector2(player.global_position.x - O.x, player.global_position.z - O.z)


## In his office: across and in from the middle of its floor, looking out over the hall (z out).
func office(x: float, z: float, up := 0.0) -> Vector3:
	return O + office_basis() * Vector3(x, 0, z) + office_mid() + Vector3(0, up, 0)


static func office_basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(OFFICE_A) + PI)


static func office_mid() -> Vector3:
	var a := deg_to_rad(OFFICE_A)
	return Vector3(sin(a), 0, cos(a)) * (HALL - 3.4) + Vector3(0, OFFICE_Y, 0)


# --- standing things up ---------------------------------------------------------------------------

func group(id: StringName) -> Node3D:
	if not _groups.has(id):
		var n := Node3D.new()
		n.name = String(id).capitalize()
		_root.add_child(n)
		n.visible = false
		_groups[id] = n
	return _groups[id]


func put(on_: StringName, id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, up := 0.0) -> Node3D:
	var n := GameProps.make_vegas(id)
	group(on_).add_child(n)
	n.position = Vector3(x, up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Hit":
			mi.visible = false
		# A bulb throws no shadow, nor does a wall of a room the sun is not in.
		if on_ in INDOORS:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## The mesh with its own two looks in it: a crowd can wear only what is in the mesh.
func _own_mesh(id: StringName) -> Array:
	if not _meshes.has(id):
		var src := GameProps.make_vegas(id)
		var out := []
		for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "Hit":
				continue
			var m := mi.mesh.duplicate() as ArrayMesh
			for i in m.get_surface_count():
				m.surface_set_material(i, mi.get_active_material(i))
			out.append([m, mi.transform])
		src.free()
		_meshes[id] = out
	return _meshes[id]


func crowd(on_: StringName, id: StringName, xfs: Array, shade := false) -> void:
	for r: Array in _own_mesh(id):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = r[0]
		mm.instance_count = xfs.size()
		var each := []
		for i in xfs.size():
			each.append((xfs[i] as Transform3D) * (r[1] as Transform3D))
			mm.set_instance_transform(i, each[i])
		PlacedScript.keep(mm, each)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if not shade:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group(on_).add_child(mmi)


## [x, z, yaw, scale, up] each, drawn as one.
func many(on_: StringName, id: StringName, rows: Array, shade := false) -> void:
	var xfs := []
	for r: Array in rows:
		var s: float = r[3] if r.size() > 3 else 1.0
		xfs.append(Transform3D(Basis(Vector3.UP, r[2]).scaled(Vector3.ONE * s), Vector3(r[0], r[4] if r.size() > 4 else 0.0, r[1])))
	crowd(on_, id, xfs, shade)


func _body(layer: int, x: float, y: float, z: float, shape: Shape3D, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	_root.add_child(b)
	b.position = Vector3(x, y, z)
	b.rotation.y = yaw
	return b


func _box(w: float, t: float, d: float) -> BoxShape3D:
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, t, d)
	return bs


## A plain block to bump into.
func wall(x0: float, x1: float, z0: float, z1: float, tall := 4.0, y := 0.0) -> StaticBody3D:
	return _body(LayersScript.PROPS, (x0 + x1) * 0.5, y + tall * 0.5, (z0 + z1) * 0.5, _box(x1 - x0, tall, z1 - z0))


func post(x: float, z: float, r: float, tall := 3.0, y := 0.0) -> StaticBody3D:
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = tall
	return _body(LayersScript.PROPS, x, y + tall * 0.5, z, cy)


## From the ground up to `tall`, its top edge at z, its foot `long` nearer to you.
func _slope(x: float, z: float, wide: float, tall: float, long: float) -> void:
	var sh := ConvexPolygonShape3D.new()
	var w := wide * 0.5
	sh.points = PackedVector3Array([Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(-w, tall, 0), Vector3(w, tall, 0), Vector3(-w, 0, long), Vector3(w, 0, long)])
	_body(LayersScript.TERRAIN, x, 0.0, z, sh).set_meta(&"step_surface", &"hoof_wood")


func floor_(x0: float, x1: float, z0: float, z1: float, y := 0.0) -> void:
	var b := _body(LayersScript.TERRAIN, (x0 + x1) * 0.5, y - 1.0, (z0 + z1) * 0.5, _box(x1 - x0, 2.0, z1 - z0))
	b.set_meta(&"step_surface", &"hoof_stone")


## Round a middle, walls facing it, but for the ways through (degrees from +z).
func ring(R: float, n: int, thick: float, gaps: Array, half: float, tall := 6.0) -> void:
	var w := TAU * R / n
	for i in n:
		var a := 360.0 * (i + 0.5) / n
		if gaps.any(func(g: float) -> bool: return absf(fposmod(a - g + 180.0, 360.0) - 180.0) * PI / 180.0 * R < half):
			continue
		var r := deg_to_rad(a)
		_body(LayersScript.PROPS, sin(r) * (R + thick * 0.5), tall * 0.5, cos(r) * (R + thick * 0.5), _box(w * 1.04, tall, thick), r)


func lamp(on_: StringName, p: Vector3, c: Color, r: float, e: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.set_meta(&"full", e)
	l.shadow_enabled = false
	group(on_).add_child(l)
	l.position = p
	_lamps.append(l)
	return l


# --- the city ---------------------------------------------------------------------------------------

func begin() -> void:
	if _root != null:
		return
	_root = Node3D.new()
	_root.name = "City"
	add_child(_root)
	_root.global_position = O
	track = TrackScript.new(rows(), true)
	_steps = [_port, _balloons, _bridge, _isle, _banks, _resort, _skyline, _afloat, _wheel, _hall_walls, _hall_floor, _hall_middle, _hall_things, _office,
		_arcade, _arcade_things, _stage, _stage_things, _yonder, _back_rooms, _back_things]
	var s := 0.0
	while s < track.length:
		_steps.append(_rails.bind(s, minf(s + 60.0, track.length)))
		s += 60.0
	_steps.append(_ties)
	_steps.append(_spur)
	_steps.append_array(story.call("pieces"))


func _step() -> void:
	var t0 := Time.get_ticks_usec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(t0, next)
	_step_ms.append(roundi((Time.get_ticks_usec() - t0) / 1000.0))
	if _steps.is_empty():
		_built = true
		print("LAS PEGASUS built, ms a piece: ", _step_ms)


func build_all() -> void:
	begin()
	while not _steps.is_empty():
		_step()


## Everything it is made of, read ahead by a worker while you walk about (systems/reader.gd).
const ReaderScript := preload("res://systems/reader.gd")
var _to_read: Array[String] = []
var _held: Array[Resource] = []
func _physics_process(_delta: float) -> void:
	if not _to_read.is_empty():
		var f := _to_read[0]
		if ReaderScript.status(f) != ReaderScript.NEXT:
			_held.append(ReaderScript.take(f))
			_to_read.remove_at(0)
			if not _to_read.is_empty():
				ReaderScript.ask(_to_read[0])
		return
	if not _steps.is_empty() and PiecePace.may() and bool(story.call("may_step", _steps[0])):
		_step()


func read_ahead() -> void:
	if not _held.is_empty() or not _to_read.is_empty() or _root != null:
		return
	for f in ResourceLoader.list_directory(GameProps.VEGAS_DIR):
		if f.ends_with(".glb"):
			_to_read.append(GameProps.VEGAS_DIR + f)
	ReaderScript.ask(_to_read[0])


func _port() -> void:
	put(&"port", &"vg_port", PORT.x, PORT.y, 0.0)
	var cy := CylinderShape3D.new()
	cy.radius = 12.9
	cy.height = 2.0
	var b := _body(LayersScript.TERRAIN, PORT.x, -1.0, PORT.y, cy)
	b.set_meta(&"step_surface", &"hoof_wood")
	# Its rope, all round but for the bridge.
	var n := 28
	for i in n:
		var a := 360.0 * (i + 0.5) / n
		if absf(a - 180.0) < 17.0:
			continue
		var r := deg_to_rad(a)
		_body(LayersScript.PROPS, PORT.x + sin(r) * 12.2, 1.5, PORT.y + cos(r) * 12.2, _box(2.9, 3.0, 0.3), r)
	many(&"port", &"vg_arch", [[0.0, 82.2, 0.0], [0.0, 37.6, 0.0]])
	for z: float in [82.2, 37.6]:
		for s: float in [-1.0, 1.0]:
			post(s * 4.0, z, 0.9)


func _balloons() -> void:
	var rows_ := [[-17.6, 100.0, 1.3, 1.0, -0.4], [15.8, 108.0, -1.0, 1.0, 0.3], [-34.0, 132.0, 0.4, 1.1, 9.0], [44.0, 118.0, 2.0, 1.0, 16.0], [70.0, 60.0, 0.4, 1.2, 28.0], [-62.0, 92.0, 0.4, 1.2, 22.0]]
	for i in rows_.size():
		_bob.append([put(&"port", [&"vg_balloon_star", &"vg_balloon_blue"][i % 2], rows_[i][0], rows_[i][1], rows_[i][2], rows_[i][3], rows_[i][4]), rows_[i][4], i * 1.7])


func _bridge() -> void:
	var n := put(&"port", &"vg_bridge", 0.0, BRIDGE_Z)
	var hit := n.find_child("Hit", true, false) as MeshInstance3D
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.TERRAIN
	b.collision_mask = 0
	b.set_meta(&"step_surface", &"hoof_wood")
	var cs := CollisionShape3D.new()
	cs.shape = SolidBook.trimesh(hit.mesh)
	b.add_child(cs)
	_root.add_child(b)
	b.position = Vector3(0, 0, BRIDGE_Z)


func _isle() -> void:
	put(&"front", &"vg_isle", 0.0, 0.0, 0.0, 1.0, -0.10)
	put(&"yonder", &"vg_isle", 0.0, -58.0, 0.0, 0.5, -0.05)
	floor_(-37.0, 37.0, -37.0, 37.0)
	floor_(-18.0, 18.0, -78.0, -37.0)
	# Out in front you keep to the forecourt. (Right up to the round house: from z 22 there were 4 m open on each side, and round
	# there the isle's bare rim: scenes/test/holes_probe.gd, 2027-01-01.)
	wall(-17.5, -17.0, 16.0, 37.0)
	wall(17.0, 17.5, 16.0, 37.0)
	for s: float in [-1.0, 1.0]:
		wall(minf(s * 3.4, s * 17.0), maxf(s * 3.4, s * 17.0), 35.4, 35.8)
	var palms := []
	for s: float in [-1.0, 1.0]:
		for r: Array in [[5.4, 34.6, 1.15], [9.6, 30.8, 1.0], [15.4, 33.6, 1.2]]:
			palms.append([s * r[0], r[1], r[0] * 2.0 + s, r[2]])
			post(s * float(r[0]), r[1], 0.45)
	many(&"front", &"vg_palm", palms, true)
	# What says "no further" to the sides: rope posts, as at the port.
	var hedge := []
	for i in range(-2, 7):
		for s: float in [-1.0, 1.0]:
			hedge.append([s * 17.2, 23.6 + i * 2.0, 0.0, 0.5])
	many(&"front", &"vg_minicar", hedge)
	var edge := []
	for i in 7:
		for s: float in [-1.0, 1.0]:
			edge.append([s * (4.6 + i * 2.0), 35.7, PI * 0.5, 0.62])
	many(&"front", &"vg_minicar", edge)


func _banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var rows_ := []
	for i in 80:
		var a := rng.randf() * TAU
		var r := rng.randf_range(44.0, 240.0)
		var x := cos(a) * r
		var z := sin(a) * r + 20.0
		if absf(x) < 13.0 and z > 24.0 and z < 116.0:
			x = signf(x + 0.01) * rng.randf_range(18.0, 40.0)
		rows_.append([x, z, rng.randf() * TAU, rng.randf_range(0.9, 2.4), rng.randf_range(-9.0, -5.0) - r * 0.02])
	many(&"sky", &"vg_bank", rows_)
	# The channels between: flat, pale, a long way.
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1800, 1800)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("8fdcd8")
	mi.material_override = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	_channels = mi.material_override
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group(&"sky").add_child(mi)
	mi.position.y = -13.0
	set_night(night)


func _resort() -> void:
	put(&"front", &"vg_resort", 0.0, 0.0)
	put(&"front", &"vg_sign_head", 0.0, 24.6, 0.0, 1.12, 9.0)
	ring(24.2, 40, 1.4, [], 0.0, 9.0)
	wall(-5.2, -2.3, 22.0, 26.0, 8.0)
	wall(2.3, 5.2, 22.0, 26.0, 8.0)


func _skyline() -> void:
	for r: Array in [[&"vg_sky_castle", -92.0, -34.0, 1.0, 1.25], [&"vg_sky_pagoda", 98.0, -46.0, -0.8, 1.35], [&"vg_sky_fort", 132.0, 26.0, -1.5, 1.4], [&"vg_sky_dome", -118.0, 40.0, 1.6, 1.5],
			[&"vg_sky_tower", 64.0, -104.0, 0.0, 1.35], [&"vg_sky_gem", -46.0, -122.0, 0.4, 1.35], [&"vg_sky_tower", -150.0, -60.0, 0.5, 1.7], [&"vg_sky_castle", 170.0, -80.0, -1.2, 1.7],
			[&"vg_sky_gem", 156.0, 90.0, 1.0, 1.3], [&"vg_sky_pagoda", -160.0, 110.0, 1.9, 1.5], [&"vg_sky_fort", 20.0, -190.0, 0.2, 1.8]]:
		put(&"sky", r[0], r[1], r[2], r[3], r[4], -10.0)


func _afloat() -> void:
	for r: Array in [[-38.0, 74.0, 17.0, 1.1], [40.0, 92.0, 12.0, 1.0], [84.0, 20.0, 40.0, 1.5], [-70.0, 6.0, 46.0, 1.4]]:
		_bob.append([put(&"sky", &"vg_float", r[0], r[1], atan2(-r[0], 100.0 - r[1]), r[3], r[2]), r[2], r[0]])
	# The rainbow over all of it (Cloudsdale's).
	var bow := Node3D.new()
	group(&"sky").add_child(bow)
	bow.position = Vector3(20.0, -30.0, -230.0)
	(load("res://world/cloud_shift.gd") as GDScript).call("arc", bow, _bow(), 210.0, 7.0, 0.0, true)


static func _bow() -> Array[Color]:
	return [Color("f24650"), Color("ff9438"), Color("ffe64d"), Color("5cd666"), Color("4d9efa"), Color("a05ae0")]


var _wheels: Array = []
func _hang_wheel(on_: StringName, id: StringName, p: Vector3, yaw: float, s: float, R: float, n: int, speed: float) -> void:
	var w := put(on_, id, p.x, p.z, yaw, s, p.y)
	var cabin := w.find_child("Cabin", true, false) as MeshInstance3D
	var many_: Array[Node3D] = [cabin]
	for i in n - 1:
		var c := cabin.duplicate() as MeshInstance3D
		cabin.get_parent().add_child(c)
		many_.append(c)
	_wheels.append([w, w.find_child("Wheel", true, false), many_, R, speed])


func _wheel() -> void:
	_hang_wheel(&"sky", &"vg_sky_wheel", Vector3(-104.0, 16.0, -78.0), 0.9, 1.25, 18.0, 12, 0.10)


# --- the hall ---------------------------------------------------------------------------------------------

## The sky in the hall's windows: it goes dark with the other one.
var _panes: MultiMeshInstance3D
const DOOR_BAYS := {0: &"vg_icon_balloon", 90: &"vg_icon_arcade", 180: &"vg_icon_yonder", 270: &"vg_icon_show"}
func _hall_walls() -> void:
	var plain := []
	var doors := []
	for i in 12:
		var a := deg_to_rad(i * 30.0)
		(doors if i % 3 == 0 else plain).append([sin(a) * HALL, cos(a) * HALL, a + PI])
	many(&"hall", &"vg_bay", plain)
	many(&"hall", &"vg_bay_sky", plain)
	_panes = group(&"hall").get_child(-1) as MultiMeshInstance3D
	_panes.material_override = GameProps.vegas_palette().duplicate()
	many(&"hall", &"vg_bay_door", doors)
	for d: int in DOOR_BAYS:
		var a := deg_to_rad(d)
		put(&"hall", DOOR_BAYS[d], sin(a) * (HALL - 0.6), cos(a) * (HALL - 0.6), a + PI, 1.15, 8.6)
	ring(HALL - 0.2, 36, 1.0, [0.0, 90.0, 180.0, 270.0], 2.3, 7.0)
	for d in 4:
		# The little room behind each door has sides and an end.
		var b := Basis(Vector3.UP, d * PI * 0.5)
		for r: Array in [[Vector3(-2.5, 2, HALL + 1.2), Vector3(0.6, 4, 2.6)], [Vector3(2.5, 2, HALL + 1.2), Vector3(0.6, 4, 2.6)], [Vector3(0, 2, HALL + 2.6), Vector3(5, 4, 0.5)]]:
			var p: Vector3 = b * (r[0] as Vector3)
			var s: Vector3 = r[1]
			_body(LayersScript.PROPS, p.x, p.y, p.z, _box(s.x, s.y, s.z), d * PI * 0.5)


func _hall_floor() -> void:
	put(&"hall", &"vg_floor", 0.0, 0.0, 0.0, 1.0, 0.012)
	put(&"hall", &"vg_ceiling", 0.0, 0.0, 0.0, 1.0, HIGH - 0.1)


func _hall_middle() -> void:
	var f := put(&"hall", &"vg_fountain", 0.0, 0.0)
	f.name = "Fountain"
	_water = f.find_child("Water", true, false)
	post(0.0, 0.0, 4.3, 1.4)
	post(0.0, 0.0, 2.6, 3.0)
	put(&"hall", &"vg_ceilrail", 0.0, 0.0, 0.0, 1.0, HIGH - 3.0)
	for i in 4:
		_mini.append(put(&"hall", &"vg_minicar", 0.0, 0.0, 0.0, 0.9))
	for p: Vector3 in [Vector3(0, 9.0, 9.0), Vector3(-9.0, 9.0, -5.0), Vector3(9.0, 9.0, -5.0)]:
		lamp(&"hall", p, Color(1.0, 0.86, 0.62), 19.0, 0.75)


## The brothers' stands, either side of the way to the stage, and what else turns in here.
const STAND_FLIM := Vector2(-15.6, 5.6)
const STAND_FLAM := Vector2(-15.6, -5.6)
const SWINGS := Vector2(12.6, 9.6)
const SMALL_WHEEL := Vector2(12.0, -9.0)
func _hall_things() -> void:
	for p: Vector2 in [STAND_FLIM, STAND_FLAM]:
		put(&"hall", &"vg_podium", p.x, p.y, PI * 0.5)
		wall(p.x - 0.8, p.x + 0.8, p.y - 1.4, p.y + 1.4, 1.6)
	var c := put(&"hall", &"vg_carousel", SWINGS.x, SWINGS.y, 0.0, 0.95)
	_turns.append([c.find_child("Turn", true, false), 0.5])
	post(SWINGS.x, SWINGS.y, 3.4, 4.0)
	_hang_wheel(&"hall", &"vg_wheel", Vector3(SMALL_WHEEL.x, 4.6, SMALL_WHEEL.y), -0.9, 1.0, 3.2, 8, 0.35)
	post(SMALL_WHEEL.x, SMALL_WHEEL.y, 3.0, 4.0)
	var posters := []
	for a: float in [240.0, 300.0]:
		var r := deg_to_rad(a)
		posters.append([sin(r) * (HALL - 0.35), cos(r) * (HALL - 0.35), r + PI, 1.0, 2.0])
	many(&"hall", &"vg_poster", posters)
	# Behind one of them there is a light on.
	leak = lamp(&"hall", Vector3(sin(deg_to_rad(240.0)) * (HALL - 0.7), 1.6, cos(deg_to_rad(240.0)) * (HALL - 0.7)), Color(1.0, 0.78, 0.4), 4.5, 0.0)
	put(&"hall", &"vg_buffet", -9.4, 15.2, 2.65)
	_body(LayersScript.PROPS, -9.4, 1.0, 15.2, _box(6.4, 2.0, 1.8), 2.65)
	var palms := []
	for a: float in [22.0, 68.0, 112.0, 158.0, 202.0, 338.0]:
		var r := deg_to_rad(a)
		palms.append([sin(r) * 18.8, cos(r) * 18.8, a, 0.95])
		post(sin(r) * 18.8, cos(r) * 18.8, 0.5)
	many(&"hall", &"vg_palm", palms)


var leak: OmniLight3D
const BEHIND := Vector2(-16.6, -9.6)


func _office() -> void:
	var n := put(&"hall", &"vg_office", 0.0, 0.0)
	var a := deg_to_rad(OFFICE_A)
	n.position = Vector3(sin(a) * HALL, OFFICE_Y, cos(a) * HALL)
	n.rotation.y = a + PI
	n.name = "Office"
	for r: Array in [[&"vg_desk", 0.0, -1.6, 0.0], [&"vg_plan", -3.4, -1.0, 0.9]]:
		var d := GameProps.make_vegas(r[0])
		n.add_child(d)
		d.position = Vector3(r[1], 0.0, 3.4 + float(r[2]))
		d.rotation.y = r[3]
		d.name = String(r[0])
	lamp(&"hall", office_mid() + Vector3(0, 3.6, 0), Color(1.0, 0.88, 0.7), 8.0, 0.8)


# --- the arcade --------------------------------------------------------------------------------------------

const TABLE := Vector2(48.0, -5.6)
const BOOTH := Vector2(37.0, -10.6)
const CLAW := Vector2(36.0, 10.2)
const ISLES: Array[Vector2] = [Vector2(36.4, 2.6), Vector2(49.6, 4.6)]
func _arcade() -> void:
	var bays := []
	for i in 5:
		bays.append([ARC_X - 12.0 + i * 6.0, -12.0, 0.0])
		bays.append([ARC_X - 12.0 + i * 6.0, 12.0, PI])
	for i in 4:
		bays.append([ARC_X + 15.0, -9.0 + i * 6.0, -PI * 0.5])
		bays.append([ARC_X - 15.0, -9.0 + i * 6.0, PI * 0.5])
	many(&"arcade", &"vg_arc_bay", bays)
	put(&"arcade", &"vg_arc_floor", ARC_X, 0.0)
	floor_(ARC_X - 16.0, ARC_X + 16.0, -13.0, 13.0)
	put(&"arcade", &"vg_door", ARC_X - 14.8, 0.0, PI * 0.5, 0.8)
	put(&"arcade", &"vg_icon_balloon", ARC_X - 14.3, 0.0, PI * 0.5, 0.8, 5.4)
	wall(ARC_X - 15.5, ARC_X + 15.5, -13.0, -11.9)
	wall(ARC_X - 15.5, ARC_X + 15.5, 11.9, 13.0)
	wall(ARC_X + 14.9, ARC_X + 16.0, -12.0, 12.0)
	wall(ARC_X - 16.0, ARC_X - 14.9, -12.0, 12.0)
	# Overhead: dark, and strings of stars.
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 24)
	pm.flip_faces = true
	mi.mesh = pm
	mi.material_override = _flat(Color("241645"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group(&"arcade").add_child(mi)
	mi.position = Vector3(ARC_X, 7.0, 0.0)
	put(&"arcade", &"vg_arc_neon", ARC_X, 0.0, 0.0, 1.0, 6.4)
	lamp(&"arcade", Vector3(ARC_X - 7.0, 5.2, 2.0), Color(0.80, 0.66, 1.0), 17.0, 1.1)
	lamp(&"arcade", Vector3(TABLE.x, 4.6, TABLE.y + 2.6), Color(1.0, 0.88, 0.70), 11.0, 1.5)


static func _flat(c: Color) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])


func _arcade_things() -> void:
	put(&"arcade", &"vg_table", TABLE.x, TABLE.y)
	wall(TABLE.x - 2.6, TABLE.x + 2.6, TABLE.y - 0.9, TABLE.y + 0.9, 1.5)
	var cabs := []
	for i in 5:
		cabs.append([41.5 + i * 2.2, 10.9, PI])
		wall(41.5 + i * 2.2 - 0.6, 41.5 + i * 2.2 + 0.6, 10.2, 12.0, 3.0)
	for i in 3:
		cabs.append([55.9, 1.5 + i * 2.4, -PI * 0.5])
		wall(55.2, 57.0, 0.9 + i * 2.4, 2.1 + i * 2.4, 3.0)
	# (Eight of one, and all on the same picture, was one machine eight times.)
	const CABS: Array[StringName] = [&"vg_cabinet", &"vg_cabinet_b", &"vg_cabinet_c", &"vg_cabinet_d"]
	for k in CABS.size():
		many(&"arcade", CABS[k], cabs.filter(func(c: Array) -> bool: return cabs.find(c) % CABS.size() == k))
	# Ramp ball, four of them along the wall; and two islands of machines to walk round.
	var lanes := []
	for i in 4:
		lanes.append([44.9 + i * 1.75, -10.0, 0.0, 0.85])
	for i in 3:
		lanes.append([54.6, -10.4 + i * 2.0, -PI * 0.5])
	many(&"arcade", &"vg_lane", lanes)
	wall(43.8, 51.4, -12.0, -8.0, 3.6)
	wall(51.8, 57.0, -11.4, -4.8, 3.6)
	for p: Vector2 in ISLES:
		put(&"arcade", &"vg_isle_games", p.x, p.y, 0.4)
		post(p.x, p.y, 1.75, 3.4)
	put(&"arcade", &"vg_claw", CLAW.x, CLAW.y, PI).name = "Claw"
	wall(CLAW.x - 1.0, CLAW.x + 1.0, CLAW.y - 0.9, CLAW.y + 1.8, 3.4)
	put(&"arcade", &"vg_dance", 32.0, 10.6, PI, 1.0)
	wall(30.8, 33.2, 10.8, 12.0, 3.4)
	put(&"arcade", &"vg_photo", BOOTH.x, BOOTH.y)
	wall(BOOTH.x - 1.2, BOOTH.x + 1.2, BOOTH.y - 1.0, BOOTH.y + 0.8, 3.0)
	put(&"arcade", &"vg_lost", 31.0, -10.4, 0.3)
	post(31.0, -10.4, 0.9, 1.6)


# --- the stage --------------------------------------------------------------------------------------------------

const TANK := Vector2(-33.0, -7.2)
func _stage() -> void:
	put(&"stage", &"vg_stage", STAGE_X, STAGE_Z)
	put(&"stage", &"vg_house", STAGE_X, STAGE_Z)
	floor_(STAGE_X - 23.5, STAGE_X + 23.5, STAGE_Z, STAGE_Z + 15.0)
	# (To the walls: 1.4 m short of them at each end you went off the boards and down, holes_probe.gd, 2027-01-01.)
	floor_(STAGE_X - 23.5, STAGE_X + 23.5, STAGE_Z - 12.0, STAGE_Z, BOARDS)
	wall(STAGE_X - 23.5, STAGE_X + 23.5, STAGE_Z - 13.0, STAGE_Z - 11.6, 8.0)
	wall(STAGE_X - 23.5, STAGE_X + 23.5, STAGE_Z + 14.8, STAGE_Z + 16.0, 8.0)
	wall(STAGE_X - 24.5, STAGE_X - 23.4, STAGE_Z - 12.0, STAGE_Z + 15.0, 8.0)
	wall(STAGE_X + 23.4, STAGE_X + 24.5, STAGE_Z - 12.0, STAGE_Z + 15.0, 8.0)
	put(&"stage", &"vg_door", STAGE_X + 23.35, 9.0, -PI * 0.5, 0.9)
	put(&"stage", &"vg_icon_balloon", STAGE_X + 22.8, 9.0, -PI * 0.5, 0.9, 7.6)
	# The steps up, at the right of the house.
	_slope(STAGE_X + 18.6, STAGE_Z, 3.0, BOARDS, 2.0)
	var steps := []
	for k in 3:
		steps.append([STAGE_X + 18.6, STAGE_Z + 1.5 - k * 0.5, 0.0, 1.0, 0.0])
	for k in 3:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 0.4 * (k + 1), 0.5)
		mi.mesh = bm
		mi.material_override = _flat(Color("cf9022") if k % 2 else Color("f8c53e"))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group(&"stage").add_child(mi)
		mi.position = Vector3(STAGE_X + 18.6, 0.2 * (k + 1), STAGE_Z + 1.5 - k * 0.5)
	for x: float in [-13.0, 0.0, 13.0]:
		lamp(&"stage", Vector3(STAGE_X + x, 10.0, STAGE_Z + 1.0), Color(1.0, 0.9, 0.74), 17.0, 0.9)


func _stage_things() -> void:
	var seats := []
	for r in 4:
		for i in 26:
			var x := -17.5 + i * 1.4
			if absf(x) < 1.2:
				continue
			seats.append([STAGE_X + x, STAGE_Z + 3.4 + r * 2.0, 0.0])
		for s: float in [-1.0, 1.0]:
			wall(STAGE_X + minf(s * 1.5, s * 18.2), STAGE_X + maxf(s * 1.5, s * 18.2), STAGE_Z + 2.9 + r * 2.0, STAGE_Z + 4.0 + r * 2.0, 1.4)
	many(&"stage", &"vg_seat", seats)
	put(&"stage", &"vg_shell", STAGE_X - 18.6, STAGE_Z - 9.6, 0.5, 1.0, BOARDS)
	post(STAGE_X - 18.6, STAGE_Z - 9.6, 1.5, 4.0)
	put(&"stage", &"vg_ship", STAGE_X + 4.0, STAGE_Z - 10.6, 0.0, 1.0, BOARDS)


# --- the Wild Blue Yonder ------------------------------------------------------------------------------------------

## Where the rails go round the city: [where, up]. The first point is the middle of the station.
static func rows() -> Array:
	var up := Vector3.UP
	var out := [[Vector3(0, 1.0, -65.2), up], [Vector3(16, 1.2, -65.2), up], [Vector3(38, 3.5, -61), Vector3(-0.35, 1, 0.55)], [Vector3(55, 7, -43), Vector3(-0.6, 1, 0.3)],
		[Vector3(62, 12, -18), Vector3(-0.25, 1, 0)], [Vector3(64, 26, 10), up], [Vector3(64, 41, 34), up], [Vector3(61, 51, 52), Vector3(-0.2, 1, 0)],
		[Vector3(50, 56, 65), Vector3(-0.3, 1, -0.3)], [Vector3(34, 57, 69), up], [Vector3(23, 53, 68), up], [Vector3(15, 39, 67), up], [Vector3(8, 22, 66.5), up],
		[Vector3(-2, 11, 66), up], [Vector3(-14, 9.5, 66), up], [Vector3(-28, 13, 66), up]]
	# Over the top.
	var c := Vector3(-46.0, 25.0, 66.0)
	for k in 9:
		var a := TAU * k / 8.0
		out.append([c + Vector3(-12.0 * sin(a), -12.0 * cos(a), -7.0 * k / 8.0), Vector3(sin(a), cos(a), 0.0)])
	out.append_array([[Vector3(-62, 13.5, 58), Vector3(0.1, 1, -0.2)], [Vector3(-77, 17, 48), Vector3(0.5, 1, -0.5)], [Vector3(-86, 26, 28), Vector3(0.6, 1, 0)], [Vector3(-87, 35, 6), Vector3(0.35, 1, 0)],
		[Vector3(-81, 40, -16), Vector3(0.3, 1, 0.1)], [Vector3(-68, 36, -34), Vector3(0.5, 1, 0.35)], [Vector3(-54, 23, -46), Vector3(0.4, 1, 0.4)], [Vector3(-43, 11, -55), up],
		[Vector3(-33, 11.5, -61), Vector3(0.2, 1, 0.3)], [Vector3(-23, 5, -64.4), up], [Vector3(-13, 1.6, -65.2), up]])
	return out


const PICTURE := Vector2(10.8, -54.4)
var picture: Node3D
var switch_: Node3D
func _yonder() -> void:
	put(&"yonder", &"vg_station", YONDER.x, YONDER.y)
	_body(LayersScript.TERRAIN, 0.0, DECK * 0.5, YONDER.y, _box(14.0, DECK, 7.0)).set_meta(&"step_surface", &"hoof_wood")
	# Steps to look at, a slope to walk up.
	_slope(0.0, YONDER.y + 3.5, 4.0, DECK, 2.2)
	for x: float in [-6.4, -2.6, 2.6, 6.4]:
		post(x, YONDER.y - 2.2, 0.25, 5.0, DECK)
		post(x, YONDER.y + 3.0, 0.25, 5.0, DECK)
	# Nopony walks onto the rails.
	wall(-17.0, 17.0, YONDER.y - 3.8, YONDER.y - 3.5, 4.0, 0.0)
	put(&"yonder", &"vg_gate", 0.0, -50.0)
	for s: float in [-1.0, 1.0]:
		post(s * 4.6, -50.0, 1.1)
		wall(s * 16.6 - 0.3, s * 16.6 + 0.3, -66.0, -40.0)
	wall(-17.0, -2.4, -41.6, -40.6)
	wall(2.4, 17.0, -41.6, -40.6)
	wall(-3.0, 3.0, -40.9, -40.2)
	# The way back in: a door in a cloud.
	put(&"yonder", &"vg_door", 0.0, -40.6, PI, 0.86)
	put(&"yonder", &"vg_icon_balloon", 0.0, -41.4, PI, 0.9, 6.9)
	# Where they sell you your own face.
	picture = put(&"yonder", &"vg_picture", PICTURE.x, PICTURE.y, -0.75)
	wall(PICTURE.x - 1.2, PICTURE.x + 1.2, PICTURE.y - 0.9, PICTURE.y + 0.9)
	switch_ = put(&"track", &"vg_switch", -81.8, 9.0, 0.6, 1.3, 32.6)
	var line := []
	for i in 9:
		for s: float in [-1.0, 1.0]:
			line.append([s * (3.4 + i * 1.6), -41.6, 0.4 * i, 0.9])
	many(&"yonder", &"vg_minicar", line)


func _rails(a: float, b: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = track.rails(a, b)
	mi.material_override = GameProps.vegas_palette()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group(&"track").add_child(mi)


## The other way at the switch: down into the cloud. (Nopony has been down there since they changed the bulbs.)
func _spur() -> void:
	var t: TrackScript = (load("res://world/vegas_coaster.gd") as GDScript).call("spur")
	var mi := MeshInstance3D.new()
	mi.mesh = t.rails(1.5, t.length)
	mi.material_override = GameProps.vegas_palette()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group(&"track").add_child(mi)
	crowd(&"track", &"vg_tie", t.ties(1.5))
	var xfs := []
	for r: Array in [[-46, -13, -31, 5.0], [-50, -11, -26, 3.6], [-41, -11, -35, 4.2], [-52, -12, -36, 3.8], [-44, -7, -27, 2.6], [-43, -14, -28, 5.4]]:
		xfs.append(Transform3D(Basis(Vector3.UP, r[0]) * float(r[3]), Vector3(r[0], r[1], r[2])))
	crowd(&"track", &"vg_minicar", xfs)


func _ties() -> void:
	crowd(&"track", &"vg_tie", track.ties(1.5))
	# Puffs of cloud on it here and there, under the rails.
	var xfs := []
	var s := 7.0
	while s < track.length - 30.0:
		var x := track.at(s)
		xfs.append(Transform3D(Basis(Vector3.UP, s) * 1.7, x.origin - x.basis.y * 1.5))
		s += 19.0
	crowd(&"track", &"vg_minicar", xfs)


# --- the back rooms --------------------------------------------------------------------------------------------------

const BREAKER := Vector2(0.0, -111.0)
const JARS := 8 * 5
var jars: Array[MultiMeshInstance3D] = []
func _back_rooms() -> void:
	var bays := []
	for i in 6:
		bays.append([-15.0 + i * 6.0, -112.0, 0.0])
		if i not in [2, 3]:
			bays.append([-15.0 + i * 6.0, -90.0, PI])
	for i in 4:
		bays.append([-18.0, -109.0 + i * 6.0, PI * 0.5])
		bays.append([18.0, -109.0 + i * 6.0, -PI * 0.5])
	many(&"back", &"vg_back_bay", bays)
	many(&"back", &"vg_back_bay", [[-3.0, -90.0, PI], [3.0, -90.0, PI]])
	put(&"back", &"vg_door", 0.0, -90.05, PI, 0.8)
	floor_(-18.0, 18.0, -112.0, -86.0)
	for w: Array in [[-18.0, 18.0, -113.0, -111.8], [-18.0, -2.3, -90.2, -89.0], [2.3, 18.0, -90.2, -89.0], [-19.0, -17.8, -112.0, -90.0], [17.8, 19.0, -112.0, -90.0], [-2.4, 2.4, -88.4, -87.6]]:
		wall(w[0], w[1], w[2], w[3], 6.0)
	put(&"back", &"vg_back_floor", 0.0, -101.0, 0.0, 1.0, 0.01)
	for up: Array in [[8.0, Color("12131f"), true]]:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(36, 22)
		pm.flip_faces = up[2]
		mi.mesh = pm
		mi.material_override = _flat(up[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group(&"back").add_child(mi)
		mi.position = Vector3(0, up[0], -101.0)


## Shelf on shelf of it, all plugged in. Each jar is somepony's.
const SHELVES := [[-13.0, -111.3, 0.0], [-7.2, -111.3, 0.0], [7.2, -111.3, 0.0], [13.0, -111.3, 0.0], [-17.4, -105.0, PI * 0.5], [-17.4, -99.0, PI * 0.5], [17.4, -105.0, -PI * 0.5], [17.4, -99.0, -PI * 0.5]]
const HUES: Array[Color] = [Color("ff3f9e"), Color("2f8cff"), Color("ffd21e"), Color("35d36a"), Color("9a4dff"), Color("ff7a1e"), Color("22d0d8"), Color("ff3b3b")]
func _back_things() -> void:
	many(&"back", &"vg_shelf", SHELVES)
	for r: Array in SHELVES:
		var flat := absf(r[2]) < 0.1
		wall(r[0] - (2.9 if flat else 0.5), r[0] + (2.9 if flat else 0.5), r[1] - (0.5 if flat else 2.9), r[1] + (0.8 if flat else 2.9), 5.4)
	var src := (load(GameProps.DIR + "fac_jar.glb") as PackedScene).instantiate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var what := String(mi.name).to_lower()
		var box := mi.mesh.get_aabb()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mi.mesh
		mm.instance_count = SHELVES.size() * JARS
		var each := []
		for s in SHELVES.size():
			var r: Array = SHELVES[s]
			var rack := Transform3D(Basis(Vector3.UP, r[2]), Vector3(r[0], 0, r[1]))
			for j in JARS:
				each.append(rack * Transform3D(Basis().scaled(Vector3.ONE * _jar_scale(src)), Vector3(-2.45 + 0.7 * (j % 8), 0.45 + j / 8, 0.25)) * mi.transform)
				mm.set_instance_transform(each.size() - 1, each[-1])
				mm.set_instance_color(each.size() - 1, HUES[rng.randi() % HUES.size()].srgb_to_linear() if _is_soup(what) else Color.WHITE)
		PlacedScript.keep(mm, each)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "Jars_" + String(mi.name)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _is_soup(what):
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/factory_jar.gdshader")
			m.set_shader_parameter(&"glow", 1.0)
			mmi.material_override = m
			jars.append(mmi)
		elif mi.mesh.surface_get_material(0) != null and mi.mesh.surface_get_material(0).resource_name == "m_glass":
			# (The game's own glass is for a window: forty deep it is a white sheet.)
			var clear := GameProps.glass().duplicate() as StandardMaterial3D
			clear.albedo_color.a = 0.07
			mmi.material_override = clear
		else:
			mmi.material_override = GameProps.palette()
		if box.size.length() > 0.0:
			group(&"back").add_child(mmi)
	src.free()
	put(&"back", &"vg_breaker", BREAKER.x, BREAKER.y, 0.0, 1.35).name = "Breaker"
	wall(BREAKER.x - 1.45, BREAKER.x + 1.45, BREAKER.y - 0.8, BREAKER.y + 0.6, 3.0)
	put(&"back", &"vg_mains", BREAKER.x, BREAKER.y)
	# (None by the way the coaster takes through here, x 11.6 to 7.6: they stood in your picture.)
	var crates := [[-5.0, -92.4, 0.2], [-6.6, -92.0, -0.1], [-5.7, -92.2, 0.5, 1.0, 1.0], [6.2, -92.6, -0.3], [8.0, -92.0, 0.1], [15.6, -93.0, -1.2], [-15.4, -93.4, 1.1],
		[-9.0, -92.1, 0.0], [-8.3, -92.2, 0.3, 1.0, 1.0], [9.6, -92.3, -0.2], [8.8, -92.2, 0.1, 1.0, 1.0], [9.2, -92.2, 0.6, 1.0, 2.0], [-4.2, -109.9, 0.2], [4.3, -110.0, -0.3]]
	many(&"back", &"vg_crate", crates)
	for c: Array in crates:
		if c.size() < 5:
			post(c[0], c[1], 0.85, 1.6)
	# The only light is theirs.
	for r: Array in [[Vector3(-10.0, 2.8, -108.4), Color(1.0, 0.45, 0.75), 10.0, 0.9], [Vector3(10.0, 2.8, -108.4), Color(0.42, 0.72, 1.0), 10.0, 0.9],
			[Vector3(-14.4, 2.6, -101.0), Color(1.0, 0.72, 0.32), 8.0, 0.8], [Vector3(14.4, 2.6, -101.0), Color(0.62, 0.45, 1.0), 8.0, 0.9], [Vector3(0.0, 4.2, -106.4), Color(1.0, 0.92, 0.80), 9.0, 0.7]]:
		lamp(&"back", r[0], r[1], r[2], r[3])


static func _is_soup(what: String) -> bool:
	return what == "liquid"


static var _jar_k := 0.0
static func _jar_scale(src: Node) -> float:
	if _jar_k == 0.0:
		var tall := 0.1
		for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			tall = maxf(tall, (mi.transform * mi.mesh.get_aabb()).end.y)
		_jar_k = 0.72 / tall
	return _jar_k


# --- what moves by itself ---------------------------------------------------------------------------------------------

var _bob: Array = []
var _mini: Array[Node3D] = []
var _water: Node3D
var _lamps: Array[OmniLight3D] = []
var _t := 0.0
func _process(delta: float) -> void:
	if not inside:
		return
	_t += delta
	_tone()
	for r: Array in _bob:
		if (r[0] as Node3D).is_visible_in_tree():
			(r[0] as Node3D).position.y = float(r[1]) + 0.35 * sin(_t * 0.7 + float(r[2]))
	if power > 0.05:
		for r: Array in _turns:
			if (r[0] as Node3D).is_visible_in_tree():
				(r[0] as Node3D).rotation.y += float(r[1]) * delta * power
	for r: Array in _wheels:
		if not (r[0] as Node3D).is_visible_in_tree():
			continue
		var w: Node3D = r[1]
		w.rotation.z -= float(r[4]) * delta * power
		for i in (r[2] as Array).size():
			var a := TAU * i / (r[2] as Array).size() - w.rotation.z
			((r[2] as Array)[i] as Node3D).position = Vector3(sin(a), cos(a), 0) * float(r[3])
	if not _mini.is_empty() and _mini[0].is_visible_in_tree():
		for i in _mini.size():
			var a := _t * 0.42 * minf(1.0, power + 0.02) - i * 0.15
			var n := _mini[i]
			n.position = Vector3(sin(a) * 13.0, HIGH - 2.9 + 1.1 * sin(a * 3.0), cos(a) * 13.0)
			n.rotation = Vector3(-cos(a * 3.0) * 0.24, a - PI * 0.5, 0)
	if _water != null and _water.is_visible_in_tree():
		_water.rotation.y += 0.35 * delta
		_water.scale.y = 1.0 + 0.03 * sin(_t * 5.0)
	_point()


var _glow := -1.0
var _bright := 1.0
## Nopony here has heard of what you owe: the valley's dread stops at the balloon.
func _tone() -> void:
	var sky: Object = ranch.get("sky_rig")
	var env: Environment = sky.get("_environment") if sky != null else null
	if env != null:
		var g := WorldTone.grade(0.0)
		env.adjustment_saturation = g.saturation
		env.adjustment_contrast = g.contrast
		env.adjustment_brightness = g.brightness
		env.volumetric_fog_enabled = false
		# The bulbs shine: here, by night, the light of them goes past their edges (and nothing else is this bright).
		if _glow < 0.0:
			_glow = env.glow_intensity
			_bright = env.glow_hdr_threshold
		env.glow_hdr_threshold = lerpf(3.0, 1.15, night)
		env.glow_intensity = lerpf(_glow, 0.75, night)
	var tone: WorldTone = ranch.get("world_tone")
	if tone != null:
		RenderingServer.global_shader_parameter_set(&"dread", 0.0)
		(tone.get("_vignette") as CanvasItem).visible = false


# --- the balloon --------------------------------------------------------------------------------------------------------------

var _basket: StaticBody3D
func _make_balloon() -> void:
	if balloon != null:
		return
	balloon = GameProps.make_vegas(&"vg_balloon")
	balloon.name = "Balloon"
	add_child(balloon)
	_basket = StaticBody3D.new()
	_basket.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = _box(2.3, 2.4, 2.0)
	cs.position.y = 1.2
	_basket.add_child(cs)
	balloon.add_child(_basket)
	flame(0.0)
	balloon.visible = false


func solid(on_: bool) -> void:
	_basket.collision_layer = LayersScript.PROPS if on_ else 0


## 0 a pilot light, 1 a roar.
func flame(k: float) -> void:
	var f := balloon.find_child("Flame", true, false) as Node3D
	f.scale = Vector3(0.6 + 0.8 * k, 0.4 + 2.0 * k, 0.6 + 0.8 * k)


func valley_at(up := 0.0, side := Vector2.ZERO) -> Vector3:
	var p := STAND + side
	return Vector3(p.x, float(rnl.call("surface_at", p.x, p.y)) + up, p.y)


## In the valley, with somepony beside it.
func stand_balloon() -> void:
	_make_balloon()
	balloon.global_position = valley_at()
	balloon.rotation = Vector3(0, PI * 0.5, 0)
	balloon.visible = true
	solid(true)


func port_balloon() -> void:
	_make_balloon()
	balloon.global_position = at(PORT.x, PORT.y + 6.0)
	balloon.rotation = Vector3(0, PI, 0)
	balloon.visible = true
	solid(true)


## Where you stand in the basket, and who is with you.
func seat(i: int) -> Vector3:
	return balloon.to_global(Vector3([-0.42, 0.42, 0.0][i], 0.14, [0.0, 0.0, -0.4][i]))


# --- being there -----------------------------------------------------------------------------------------------

func light(k: float) -> void:
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_vegas", k, night, room in INDOORS)


## The air between the clouds: day's own pale green, and by night as deep as the sky over it.
var _channels: ShaderMaterial
func set_night(k: float) -> void:
	night = k
	if _channels != null:
		_channels.set_shader_parameter(&"albedo", Color("8fdcd8").lerp(Color(0.33, 0.23, 0.52), k))
	GameProps.vegas_bulbs().set_shader_parameter(&"night", k)
	if _panes != null:
		(_panes.material_override as ShaderMaterial).set_shader_parameter(&"albedo", Color.WHITE.lerp(Color(0.20, 0.17, 0.46), k))
	if inside:
		light(1.0)


## The current. Every bulb in the city, and the lamps with them.
func set_power(k: float) -> void:
	power = k
	GameProps.vegas_bulbs().set_shader_parameter(&"power", k)
	for l in _lamps:
		if is_instance_valid(l):
			l.light_energy = float(l.get_meta(&"full")) * lerpf(0.3, 1.0, k)


func go(to: StringName) -> void:
	room = to
	for id: StringName in _groups:
		(_groups[id] as Node3D).visible = inside and id in ROOMS[to]
	if balloon != null and inside:
		balloon.visible = to in [&"port", &"ride"]
	light(1.0 if inside else 0.0)


func be_inside(on_: bool) -> void:
	if inside == on_:
		return
	inside = on_
	(rnl as Node3D).visible = not on_
	if on_:
		_away.clear()
		for id: NodePath in [^"ValleyFrame", ^"Buildings", ^"Attendants", ^"DeepEverfree", ^"Strip", ^"GuideTrail", ^"Appleloosa", ^"CrystalCaves", ^"TideBeach", ^"Cloudsdale", ^"Canterlot"]:
			var n := ranch.get_node_or_null(id) as Node3D
			if n != null and n.visible:
				n.visible = false
				_away.append(n)
	else:
		for n in _away:
			if is_instance_valid(n):
				n.visible = true
		for id: StringName in _groups:
			(_groups[id] as Node3D).visible = false
		var sky: Object = ranch.get("sky_rig")
		if _glow >= 0.0 and sky != null and sky.get("_environment") != null:
			(sky.get("_environment") as Environment).glow_intensity = _glow
			(sky.get("_environment") as Environment).glow_hdr_threshold = _bright
			_glow = -1.0
		light(0.0)
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", on_, STAND + Vector2(3, 4))
	_compass(on_)


## THE WAY HOME IS ALWAYS ON THE COMPASS here: the balloon, or the door that leads to it; and in gold, the way on.
func _compass(on_: bool) -> void:
	var c := ranch.get_node_or_null(^"HUD/Compass") as Control
	if c == null:
		return
	c.visible = true
	if on_:
		_places = c.get("places")
		var mine: Array[Dictionary] = [{"node": home, "icon": 2, "name": "Home"}]
		c.call("set_places", mine)
	else:
		var was: Array[Dictionary] = []
		was.assign(_places)
		c.call("set_places", was)
		c.call("set_goal", null, 0)


## Out of this room toward that one: the next door on the way.
func way(to: StringName) -> Vector3:
	for d: Array in DOORS.get(room, []):
		if d[0] == to or room != &"hall":
			return at((d[1] as Vector3).x, (d[1] as Vector3).y, 1.0)
	return at(0.0, 0.0)


func _point() -> void:
	if room == &"port" or room == &"ride":
		home.global_position = balloon.global_position if balloon != null else at(PORT.x, PORT.y)
	else:
		home.global_position = way(&"port")
	var c := ranch.get_node_or_null(^"HUD/Compass")
	var next: Array = story.call("next")
	if c == null:
		return
	if next.is_empty():
		c.call("set_goal", null, 0)
		return
	on.global_position = next[1] if next[0] == room else way(next[0])
	c.call("set_goal", on, 5)


## Did you walk through a door? [room, x, z, looking at x, z], or [].
func door_here() -> Array:
	var q := here()
	for d: Array in DOORS.get(room, []):
		var p: Vector3 = d[1]
		if Vector2(q.x - p.x, q.y - p.y).length() < p.z:
			return d
	return []


func show_for_probe(to := &"port") -> void:
	build_all()
	port_balloon()
	be_inside(true)
	go(to)


## Every look there is here, drawn once at load (systems/shader_warmup.gd).
static func warm(stall: Node3D) -> void:
	var i := 0
	for f in ResourceLoader.list_directory(GameProps.VEGAS_DIR):
		if not f.ends_with(".glb"):
			continue
		var n := GameProps.make_vegas(StringName(f.get_basename()))
		stall.add_child(n)
		n.position = Vector3((i % 12 - 5.5) * 0.6, 0.5 + 0.35 * (i / 12), -5.5)
		n.scale = Vector3.ONE * 0.012
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "Hit":
				mi.visible = false
				continue
			var m := mi.mesh.duplicate() as ArrayMesh
			for k in m.get_surface_count():
				m.surface_set_material(k, mi.get_active_material(k))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D())
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			n.add_child(mmi)
		i += 1
