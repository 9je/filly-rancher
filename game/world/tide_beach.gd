extends Node3D
## THE BEACH (docs/AREA_BEACH.md): low tide gives things back. The river leaves the valley under an old
## toll arch in the east; you wade down its bed, round one bend, and it is sunset. Built the way
## world/deep_everfree.gd is: two copies of one tunnel, and at the middle of its S, where neither end can
## be seen, you are moved from the one to the other. Nothing on the screen changes.
##
## THE PLACE'S OWN MEASURE: z runs out to sea from the tunnel's end, x to the side, y up (at(), local()).
## In the world z is east and x is north.
##
## The ground is a function (h()). The same numbers go to the hooves, the drawn sand and, as a picture,
## to both shaders, so the foam always lies where the water really ends. The water itself is
## world/beach_tide.gd; who is here, world/beach_story.gd.
##
## IT WRITES ITS OWN SKY: after the rig has set the valley's (sky_rig.gd), every frame she is here.

const ReaderScript := preload("res://systems/reader.gd")
const SolidBook := preload("res://systems/solid_book.gd")
const GameProps := preload("res://world/game_props.gd")
const Apples := preload("res://world/appleloosa.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const TideScript := preload("res://world/beach_tide.gd")
const SkyRigScript := preload("res://world/sky_rig.gd")
const StoryScript := preload("res://world/beach_story.gd")

const MOUTH := Vector3(129.5, 0.42, -9.5)
const AWAY := Vector3(900.0, 0.0, 900.0)
const PAST_X := 500.0
const PAST_Z := 400.0
## tools/blender_props/props_beach.py BTUN.
const TUNNEL: Array[Vector2] = [Vector2(0, 0), Vector2(0, 5), Vector2(1.2, 9), Vector2(5, 12.2), Vector2(8, 14),
	Vector2(11, 15.8), Vector2(14.8, 19), Vector2(16, 23), Vector2(16, 28)]
const TMID := Vector2(8, 14)
const TWAY := Vector2(0.857, 0.514)
## The river over its bed.
const RIVER := 0.5

## The shore from the bluff to the deep: z, height.
const SLOPE: Array[Vector2] = [Vector2(-8, 1.0), Vector2(0, 1.1), Vector2(14, 1.25), Vector2(22, 1.1), Vector2(30, 0.75), Vector2(34, 0.42),
	Vector2(42, -0.55), Vector2(50, -1.0), Vector2(70, -1.35), Vector2(110, -1.95), Vector2(150, -2.55), Vector2(162, -3.4),
	Vector2(178, -4.8), Vector2(200, -5.2), Vector2(255, -5.6), Vector2(292, -7.0)]
## The places the sea does not reach, an umbrella on each: x, z, how wide.
const KNOLLS: Array[Vector3] = [Vector3(-14, 64, 4.6), Vector3(16, 78, 4.4), Vector3(-30, 98, 4.8), Vector3(4, 116, 4.6), Vector3(-14, 141, 5.0)]
const KNOLL_TOP := -0.28
const WRECK := Vector3(33.0, 94.0, 11.0)
const WRECK_FLOOR := -2.4
const WHALE := Vector2(-2.0, 206.0)
const PIPE := Vector2(6.0, 253.0)
const CAMP := Vector2(-17.0, 17.0)
const SIZE := Rect2(-97.5, -12.0, 195.0, 306.0)
const STEP := 1.5

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
var inside := false
var tide: Node3D
var story: Node3D
var o := Vector3.ZERO
## All that stands here hangs from this: its z is the way out to sea.
var root: Node3D
var sand_mat: ShaderMaterial
var sea_mat: ShaderMaterial
var river_mat: ShaderMaterial
var pipe: Node3D
var whale: Node3D
var _before: Object
var _noise := FastNoiseLite.new()
var _built := false
var _outs: Array[Node3D] = []
var _dome: MeshInstance3D
var _dome_mat: ShaderMaterial


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "TideBeach"
	ranch = ranch_
	player = player_
	rnl = rnl_
	# After the sky rig, the guide and the dread's grade (world_tone.gd, 100, which writes the sky
	# again): it has the last word on the light while she is here.
	process_priority = 110
	_noise.seed = 33
	_noise.frequency = 0.05
	o = MOUTH + AWAY + Vector3(28.0, 0.0, -16.0)
	_before = rnl.get("beyond")
	rnl.set("beyond", self)
	_materials()
	_stand_tunnel(self, MOUTH)
	_valley_end()
	# (Here, while the game loads: the ground's corners have to be read back from the card, 104 ms at the first step near.)
	_ground_out_of_the_way()
	tide = TideScript.new()
	add_child(tide)
	tide.call("setup", self, player)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)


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


## The yaw (radians) that looks from a to b, both in this measure.
static func yaw_to(a: Vector2, b: Vector2) -> float:
	var d := b - a
	return atan2(-d.y, d.x)


## The stream's middle.
static func stream(z: float) -> float:
	return 5.0 * sin(maxf(z, 0.0) * 0.062)


static func shelf(z: float) -> float:
	for i in SLOPE.size() - 1:
		if z <= SLOPE[i + 1].x:
			var k := clampf((z - SLOPE[i].x) / (SLOPE[i + 1].x - SLOPE[i].x), 0.0, 1.0)
			return lerpf(SLOPE[i].y, SLOPE[i + 1].y, k)
	return SLOPE[SLOPE.size() - 1].y


## How far to the side the beach goes before the bluffs, there.
static func half(z: float) -> float:
	return 58.0 + 7.0 * sin(z * 0.045 + 0.8) + 3.0 * sin(z * 0.13)


func h(x: float, z: float) -> float:
	var out := smoothstep(44.0, 60.0, z) * (1.0 - smoothstep(146.0, 160.0, z))
	var wave := smoothstep(34.0, 46.0, z) * (1.0 - smoothstep(146.0, 158.0, z))
	var y := shelf(z + wave * (4.0 * sin(x * 0.083 + 1.0) + 2.2 * sin(x * 0.21))) + _noise.get_noise_2d(x, z) * (0.22 + 0.26 * out)
	# Bars that lie along the shore, and the two gullies the sea comes in by.
	y += out * 0.20 * sin(z * 0.17 + sin(x * 0.045) * 2.2)
	for g: Vector2 in [Vector2(74.0, 0.42), Vector2(108.0, 0.5)]:
		var d := (z - g.x - 6.0 * sin(x * 0.06 + g.x)) / 4.2
		y -= g.y * exp(-d * d) * smoothstep(6.0, 16.0, absf(x + 4.0))
	for k in KNOLLS:
		var d := Vector2(x - k.x, z - k.y).length()
		if d < k.z * 1.7:
			y = lerpf(y, KNOLL_TOP + 0.05 * _noise.get_noise_2d(x * 4.0, z * 4.0), 1.0 - smoothstep(k.z * 0.5, k.z * 1.7, d))
	# Scoured out round the wreck.
	var w := Vector2(x - WRECK.x, z - WRECK.y).length()
	y = lerpf(y, WRECK_FLOOR, 1.0 - smoothstep(WRECK.z * 0.85, WRECK.z * 1.9, w))
	# The river's bed, on down to where the sea takes it.
	var s := absf(x - stream(z))
	var bed := lerpf(0.0, -0.95, smoothstep(2.0, 40.0, z)) - 0.10
	y = lerpf(y, minf(y, bed), (1.0 - smoothstep(1.7, 3.6, s)) * (1.0 - smoothstep(38.0, 52.0, z)))
	# Bluffs down both sides, let go far out; the hill it came through behind.
	var side := absf(x) - half(z)
	if side > 0.0 and z < 196.0:
		var far := 1.0 - smoothstep(150.0, 196.0, z)
		var k := clampf(side / 8.0, 0.0, 1.0)
		y += far * ((9.0 + 4.0 * sin(z * 0.05 + signf(x))) * k * k * (3.0 - 2.0 * k) + _noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 2.2 * k)
	if z > 160.0:
		# Past them the bottom falls away: there is always sea to either side.
		y -= 4.5 * smoothstep(50.0, 74.0, absf(x - 2.0)) * smoothstep(160.0, 185.0, z)
	var back := 5.0 + 4.0 * sin(x * 0.09) - z
	if back > 0.0:
		var gap := smoothstep(3.4, 8.0, absf(x))
		var k := clampf(back / 9.0, 0.0, 1.0)
		y += 11.0 * k * k * (3.0 - 2.0 * k) * gap
	return y


## What rnl_world asks: ours, or whoever was asked before.
func ground(x: float, z: float) -> float:
	if z < PAST_Z:
		return float(_before.call("ground", x, z)) if _before != null else 0.0
	var l := local(Vector3(x, 0, z))
	if l.z < 0.0 and absf(l.x + 8.0) < 12.0:
		return MOUTH.y
	return o.y + h(l.x, l.z)


# --- the look -----------------------------------------------------------------------------------

## Where the sun is drawn, over the sea and to the right of straight out; the light comes from
## further round and higher, so that a pony looking out to sea still has a lit side.
const SUN := Vector3(0.93, 0.055, 0.36)
const MOON := Vector3(0.95, 0.27, -0.14)
const LIGHT_FROM := Vector3(0.44, 0.34, 0.80)
const SKY_TOP := Color(0.30, 0.36, 0.66)
const HORIZON := Color(1.0, 0.70, 0.42)
const SUNLIGHT := Color(1.0, 0.90, 0.76)
const FILL := Color(0.92, 0.84, 0.92)


func _materials() -> void:
	var cells := load("res://assets/areas/beach_cells.png")
	sand_mat = ShaderMaterial.new()
	sand_mat.shader = load("res://shaders/beach_sand.gdshader")
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = load("res://shaders/beach_sea.gdshader")
	river_mat = sea_mat.duplicate()
	river_mat.set_shader_parameter(&"open_sea", 0.0)
	for m: ShaderMaterial in mats():
		m.set_shader_parameter(&"cells", cells)
		m.set_shader_parameter(&"shore_o", o)
		m.set_shader_parameter(&"bed_rect", Vector4(SIZE.position.x, SIZE.position.y, SIZE.size.x, SIZE.size.y))
		m.set_shader_parameter(&"sun_way", SUN.normalized())
		m.set_shader_parameter(&"air", Color(1.0, 0.68, 0.46))


func mats() -> Array[ShaderMaterial]:
	return [sand_mat, sea_mat, river_mat]


func _toon(c: Color) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])


# --- the river's way under the hill -------------------------------------------------------------

## One shape for all of a kind.
func _solid(n: Node3D, layer: int, skip: Array = []) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == "Out" or String(mi.name) in skip:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = SolidBook.trimesh(mi.mesh)
		body.add_child(cs)
		mi.add_child(body)


## A few corners of the valley's own ground stand up into the culvert behind the cliff: pushed down
## out of it, in the mesh that is already on the card.
func _ground_out_of_the_way() -> void:
	var ground := (rnl as Node).get_node_or_null(^"Ground")
	if ground == null:
		return
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		var mesh := mi.mesh as ArrayMesh
		if mesh == null or not (mi.global_transform * mi.get_aabb()).intersects(AABB(MOUTH + Vector3(3, -1, -20), Vector3(28, 5, 26))):
			continue
		for s in mesh.get_surface_count():
			var vs: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var packed := bool(mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			var low := PackedByteArray()
			low.resize(2 if packed else 4)
			if not packed:
				low.encode_float(0, mesh.get_aabb().position.y)
			var xf := mi.global_transform
			for i in vs.size():
				var w := xf * vs[i]
				if w.x > MOUTH.x + 1.0 and w.x < MOUTH.x + 31.0 and absf(w.z - MOUTH.z + 8.0) < 14.0 \
						and _under_hill(Vector2(MOUTH.z - w.z - 16.0, w.x - MOUTH.x - 28.0)) < 4.4:
					mesh.surface_update_vertex_region(s, i * (8 if packed else 12) + (2 if packed else 4), low)


static func _dark_behind() -> Material:
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.25, 0.24, 0.36)
	dark.cull_mode = BaseMaterial3D.CULL_FRONT
	return dark


## One copy: its first mouth's foot at `foot` (world), running east.
func _stand_tunnel(on: Node3D, foot: Vector3) -> void:
	var t := GameProps.make(&"bch_tunnel")
	on.add_child(t)
	t.global_position = foot
	t.global_rotation = Vector3(0, PI * 0.5, 0)
	_solid(t, LayersScript.TERRAIN)
	(preload("res://world/crystal_caves.gd"))._earth(t)
	var out := t.find_child("Out", true, false) as MeshInstance3D
	_outs.append(out)
	# What stands by the lens is screen-doored away (dither.gdshaderinc): behind the stones it is dark,
	# never the sky. Only its inside is drawn.
	var behind := MeshInstance3D.new()
	behind.mesh = out.mesh
	behind.material_override = _dark_behind()
	behind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.get_parent().add_child(behind)
	behind.transform = out.transform
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Curve2D.new()
	for i in TUNNEL.size():
		var a := TUNNEL[maxi(i - 1, 0)]
		var b := TUNNEL[mini(i + 1, TUNNEL.size() - 1)]
		c.add_point(TUNNEL[i], -(b - a) / 6.0, (b - a) / 6.0)
	var pts := c.tessellate_even_length(4, 1.0)
	# From just inside, over the valley's own water, whose sheet ends a little way in.
	for i in pts.size() - 1:
		var quad: Array[Vector3] = []
		for k in 2:
			var p := pts[i + k]
			var d := (pts[mini(i + k + 1, pts.size() - 1)] - pts[maxi(i + k - 1, 0)]).normalized()
			for s: float in [-2.5, 2.5]:
				quad.append(Vector3(p.x + d.y * s, RIVER + 0.012, p.y - d.x * s))
		for j: int in [0, 1, 2, 1, 3, 2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(quad[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = river_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mi)


var arch: Node3D
var _plug: MeshInstance3D
var _plug_mat: StandardMaterial3D


## The arch, and the last of the bank before it: some of the beach has got through.
func _valley_end() -> void:
	arch = GameProps.make(&"bch_arch")
	add_child(arch)
	arch.global_position = MOUTH
	arch.rotation.y = PI * 0.5
	_solid(arch, LayersScript.PROPS)
	_drift(self)
	# The hill stands across the tunnel a few meters in: from outside, only the dark in front of it.
	_plug = MeshInstance3D.new()
	_plug.mesh = _plug_shape()
	_plug_mat = StandardMaterial3D.new()
	_plug_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_plug_mat.albedo_color = Color(0.10, 0.07, 0.07)
	_plug_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_plug_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_plug.material_override = _plug_mat
	_plug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plug)
	_plug.global_position = MOUTH + Vector3(4.6, 0.0, 0.0)
	_plug.rotation.y = -PI * 0.5


## The culvert's own round, between its stones and the earth over them: a square's corners stood out through the hill,
## black (playtest 2026-12-24: "you could see through the earth in some spots").
static func _plug_shape() -> ArrayMesh:
	var fan := PackedVector3Array()
	var edge: Array[Vector3] = [Vector3(3.4, -1.0, 0)]
	for i in 13:
		var a := PI * i / 12.0
		edge.append(Vector3(cos(a) * 3.4, sin(a) * 4.25 - 0.3, 0))
	edge.append(Vector3(-3.4, -1.0, 0))
	for i in edge.size() - 1:
		fan.append_array([Vector3(0, -1.0, 0), edge[i], edge[i + 1]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = fan
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func _drift(on: Node3D) -> void:
	for d: Array in [[&"bch_drift", 126.6, -3.4, 1.35, 0.0], [&"bch_drift", 122.4, -2.4, 0.8, 1.0], [&"bch_drift", 126.4, -17.4, 1.2, 2.0], [&"bch_drift", 118.6, -3.8, 0.5, 2.6],
			[&"bch_starfish", 124.9, -3.0, 1.0, 0.4], [&"bch_shell", 121.8, -2.0, 1.0, 2.0], [&"bch_conch", 126.0, -16.6, 1.0, 1.0], [&"bch_shell", 118.4, -3.6, 0.8, 4.0],
			[&"bch_grass", 128.0, -2.2, 1.0, 0.3], [&"bch_grass", 125.4, -1.6, 0.8, 2.0], [&"bch_grass", 127.6, -18.0, 1.1, 4.0], [&"bch_log", 124.0, -17.0, 0.8, 0.5],
			[&"cattail", 125.3, -5.4, 1.1, 0.0], [&"cattail", 122.6, -5.9, 0.9, 2.0], [&"cattail", 124.6, -15.8, 1.0, 1.0], [&"reed", 127.0, -5.2, 1.0, 0.0]]:
		var n := GameProps.make(d[0])
		on.add_child(n)
		n.global_position = Vector3(d[1], RnlLayout.ground_y(self, rnl.surface_at, d[1], d[2]) - 0.02, d[2])
		n.rotation.y = d[4]
		n.scale = Vector3.ONE * float(d[3])
		GameProps.tint(n, SHELLS[int(d[1]) % SHELLS.size()])


const SHELLS: Array[Color] = [Color(1.0, 0.66, 0.62), Color(1.0, 0.86, 0.62), Color(0.96, 0.52, 0.42), Color(0.86, 0.72, 0.95), Color(1.0, 0.94, 0.84)]


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var p := player.global_position
	if root == null and absf(p.x - MOUTH.x) < 48.0 and absf(p.z - MOUTH.z) < 48.0 and bool(story.call("may_build")):
		_begin()
	elif not _steps.is_empty() and PiecePace.may() and not Cinematic.is_playing() and bool(story.call("may_step", _steps[0])) and (_sums_task < 0 or WorkerThreadPool.is_task_completed(_sums_task)):
		_step()
	var a := MOUTH + (AWAY if inside else Vector3.ZERO)
	var q := Vector2(-(p.z - a.z), p.x - a.x)
	# Behind the board and nothing paid: out in front of it again (stage_watch.py, 2026-12-25).
	if not inside and not bool(story.call("is_open")) and q.y > 1.0 and q.y < 25.0 and absf(q.x) < 2.6 and p.y < a.y + 2.4:
		_put(MOUTH + Vector3(-3.4, 0.5, 0.0))
		return
	# And under the sand there is nothing: back up on it.
	if inside and p.y < o.y - 30.0:
		_build()
		_put(at(2.0, 12.0, 0.4))
		return
	if q.x > -4.0 and q.x < 20.0 and q.y > 3.0 and q.y < 25.0 and absf(p.y - a.y) < 6.0:
		var past := (q - TMID).dot(TWAY)
		if not _built and past > -4.0:
			_build()
		if not inside and past > 0.4 and bool(story.call("is_open")) and _in_tunnel(q, 2.25):
			_cross(AWAY, true)
		elif inside and past < -0.4:
			_cross(-AWAY, false)


func _put(where: Vector3) -> void:
	player.global_position = where
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _cross(by: Vector3, now_in: bool) -> void:
	player.global_position += by
	player.reset_physics_interpolation()
	var rig: Node3D = ranch.get("_rig")
	if rig != null and rig.has_method("carry"):
		rig.call("carry", by)
	step_in(now_in)


## The valley away, or back: nothing of it is drawn from here, and those who follow you wait by the arch.
func step_in(on: bool) -> void:
	inside = on
	(rnl as Node3D).visible = not on
	var compass := ranch.get_node_or_null(^"HUD/Compass") as CanvasItem
	if compass != null:
		compass.visible = not on
	var people: Node = ranch.get("people")
	if people != null:
		if on:
			people.call("park_companions", Vector3(118.0, float(rnl.call("height_at", 118.0, -2.0)), -2.0))
		else:
			people.call("unpark_companions")
	var dome := ranch.get_node_or_null(^"SkyDome") as Node3D
	if dome != null:
		dome.visible = not on
	if _dome != null:
		_dome.visible = on
	if not on:
		_light_back()
		player.call("set_step_surface", &"hoof_grass")
	tide.call("arrived", on)
	story.call("arrived", on)


## The backdrop and the valley's rim, not drawn and not in the way while she is under the hill.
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
	# And the map's east wall (terrain.gd _build_rnl_boundary), which the river runs through.
	var terrain: Node = ranch.get("terrain")
	var wall := terrain.get_node_or_null(^"Boundary3") as CollisionShape3D if terrain != null else null
	if wall != null:
		wall.set_deferred(&"disabled", open)
	for b: StaticBody3D in _hill_was:
		if is_instance_valid(b):
			b.collision_layer = 0 if open else int(_hill_was[b])


# --- the light ------------------------------------------------------------------------------------

## 0 the valley, 1 the beach; and how dark it is under the hill.
var _k := 0.0
var _dark := 0.0
## A scene can take the warmth out of it (0 to 1): the one time the sea goes all the way out.
var chill := 0.0
## And one night it is night here (world/beach_after.gd): 0 the evening it always is, 1 that.
var night := 0.0:
	set(v):
		night = v
		for m: ShaderMaterial in ([sand_mat, sea_mat, river_mat, _dome_mat] as Array[ShaderMaterial]):
			if m == null:
				continue
			m.set_shader_parameter(&"night", v)
			if m != _dome_mat:
				m.set_shader_parameter(&"air", Color(1.0, 0.68, 0.46).lerp(Color(0.30, 0.38, 0.66), v))
				m.set_shader_parameter(&"sun_gold", Color(1.0, 0.80, 0.42).lerp(Color(0.80, 0.87, 1.0), v))
				m.set_shader_parameter(&"sun_way", SUN.normalized() if v < 0.5 else MOON.normalized())


func _process(_delta: float) -> void:
	if player == null:
		return
	var a := MOUTH + (AWAY if inside else Vector3.ZERO)
	var p := player.global_position
	var z := 0.0
	if inside and p.x >= a.x + 28.0:
		z = 1.0
	# (In the tunnel, and it open. Till 2026-12-25 the hill let in anypony by it, paid or not, and round the side of the
	# arch there is nothing in there to stand on.)
	elif p.x > a.x - 1.0 and absf(p.z - a.z + 8.0) < 13.0 and absf(p.y - a.y) < 6.0 and (inside or bool(story.call("is_open")) and _in_tunnel(Vector2(a.z - p.z, p.x - a.x))):
		z = clampf((p.x - a.x) / 28.0, 0.0, 1.0)
	_k = smoothstep(0.3, 0.7, z)
	_dark = smoothstep(0.05, 0.3, z) * (1.0 - smoothstep(0.55, 0.92, z))
	var deep := z > 0.06
	if deep != _hill_open and (deep or not inside):
		_open_hill(deep)
	_plug_mat.albedo_color.a = 0.0 if inside else 1.0 - smoothstep(0.03, 0.12, z)
	_plug.visible = _plug_mat.albedo_color.a > 0.01
	for n in _outs:
		# (Its shadow stays: no sun comes in between the stones.)
		if is_instance_valid(n):
			(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if z <= 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if z > 0.0:
		_light()
	elif _lit:
		_light_back()
	if inside:
		var guide: Variant = ranch.get("_guide_trail")
		if guide is Node3D:
			(guide as Node3D).visible = false


var _lit := false


func _light_back() -> void:
	_lit = false
	var sky: Object = ranch.get("sky_rig")
	if sky != null:
		sky.call("_write_to_scene")
		var rain := sky.get("_rain") as Node3D
		if rain != null:
			rain.visible = true
			sky.call("set_under_roof", false)


func _light() -> void:
	var sky: Object = ranch.get("sky_rig")
	if sky == null:
		return
	_lit = true
	sky.call("_write_to_scene")
	var env: Environment = sky.get("_environment")
	var sun: DirectionalLight3D = sky.get("_sun")
	var rain := sky.get("_rain") as Node3D
	if rain != null:
		rain.visible = false
	var k := _k
	var d := _dark
	var cold := chill
	RenderingServer.global_shader_parameter_set(&"shade_air", Vector3(0.018, 0.004, 0.024) * k)
	if env != null:
		var hor := HORIZON.lerp(Color(0.80, 0.62, 0.66), cold)
		env.fog_light_color = env.fog_light_color.lerp(hor, k).lerp(Color(0.05, 0.045, 0.06), d)
		env.fog_depth_begin = lerpf(lerpf(env.fog_depth_begin, 70.0, k), 2.0, d)
		env.fog_depth_end = lerpf(lerpf(env.fog_depth_end, 620.0, k), 40.0, d)
		env.fog_density = lerpf(lerpf(env.fog_density, 0.85, k), 0.9, d)
		env.fog_sky_affect = lerpf(env.fog_sky_affect * (1.0 - k), 1.0, d)
		env.ambient_light_color = env.ambient_light_color.lerp(FILL.lerp(Color(0.80, 0.80, 0.98), cold), k)
		env.ambient_light_energy = lerpf(lerpf(env.ambient_light_energy, 0.40, k), 0.17, d)
		env.glow_hdr_threshold = lerpf(env.glow_hdr_threshold, SkyRigScript.GLOW_THRESHOLD_DAY, k)
		# Always this one evening, whatever the hour and the debt are doing in the valley: a third
		# of the fill comes out of the sky, and the dread has a grade of its own.
		var g := WorldTone.grade(0.0)
		env.adjustment_saturation = lerpf(env.adjustment_saturation, g.saturation, k)
		env.adjustment_contrast = lerpf(env.adjustment_contrast, g.contrast, k)
		env.adjustment_brightness = lerpf(env.adjustment_brightness, g.brightness, k)
		if k >= 0.5:
			env.volumetric_fog_enabled = false
	var tone: WorldTone = ranch.get("world_tone")
	if tone != null:
		RenderingServer.global_shader_parameter_set(&"dread", (0.0 if tone.free_grade else tone.shown) * (1.0 - k))
		if k >= 0.5:
			(tone.get("_vignette") as CanvasItem).visible = false
	var above := sky.get("_sky_material") as ProceduralSkyMaterial
	if above != null:
		above.sky_top_color = above.sky_top_color.lerp(SkyRigScript.sky_top(WorldState.Phase.DAY, WorldState.Weather.CLEAR), k)
		above.sky_horizon_color = above.sky_horizon_color.lerp(SkyRigScript.sky_horizon(WorldState.Phase.DAY, WorldState.Weather.CLEAR), k)
		above.ground_horizon_color = above.ground_horizon_color.lerp(SkyRigScript.ground_horizon(WorldState.Phase.DAY, WorldState.Weather.CLEAR), k)
		above.ground_bottom_color = above.ground_bottom_color.lerp(SkyRigScript.ground_bottom(WorldState.Phase.DAY, WorldState.Weather.CLEAR), k)
	if sun != null:
		sun.light_color = sun.light_color.lerp(SUNLIGHT.lerp(Color(0.86, 0.84, 1.0), cold * 0.7), k)
		sun.light_energy = lerpf(sun.light_energy, 0.96 - 0.28 * cold, k) * (1.0 - d)
		if k >= 0.5:
			sun.look_at_from_position(Vector3.ZERO, -LIGHT_FROM)
			sun.shadow_enabled = true
			sun.shadow_opacity = 0.9
	if night > 0.0:
		_by_moonlight(env, sun, above, k * night)
	if _dome != null and inside:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_dome.global_position = cam.global_position
		_dome_mat.set_shader_parameter(&"drift", fmod(Time.get_ticks_msec() * 0.0000012, 1.0))


## Over the evening's light, that one night's: blue, and enough of it to see a face by.
func _by_moonlight(env: Environment, sun: DirectionalLight3D, above: ProceduralSkyMaterial, k: float) -> void:
	if env != null:
		env.fog_light_color = env.fog_light_color.lerp(Color(0.20, 0.26, 0.48), k * (1.0 - _dark))
		env.fog_density = lerpf(env.fog_density, 0.7, k * (1.0 - _dark))
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.50, 0.58, 0.96), k)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, 0.27, k * (1.0 - _dark))
		env.glow_hdr_threshold = lerpf(env.glow_hdr_threshold, 1.0, k)
	if sun != null:
		sun.light_color = sun.light_color.lerp(Color(0.62, 0.72, 1.0), k)
		sun.light_energy = lerpf(sun.light_energy, 0.30 * (1.0 - _dark), k)
	if above != null:
		above.sky_top_color = above.sky_top_color.lerp(Color(0.10, 0.13, 0.32), k)
		above.sky_horizon_color = above.sky_horizon_color.lerp(Color(0.22, 0.28, 0.50), k)
		above.ground_horizon_color = above.ground_horizon_color.lerp(Color(0.22, 0.28, 0.50), k)
		above.ground_bottom_color = above.ground_bottom_color.lerp(Color(0.10, 0.12, 0.26), k)


## Its own sky: the valley's clouds over a painted dusk, no mountains, and a great low sun.
func _sky() -> void:
	_dome = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1100.0
	s.height = 2200.0
	s.radial_segments = 48
	s.rings = 24
	_dome_mat = ShaderMaterial.new()
	_dome_mat.shader = load("res://shaders/beach_sky.gdshader")
	_dome_mat.render_priority = -100
	_dome_mat.set_shader_parameter(&"clouds", load("res://assets/sky/clouds.png"))
	_dome_mat.set_shader_parameter(&"sun_dir", SUN.normalized())
	_dome_mat.set_shader_parameter(&"top", SKY_TOP)
	_dome_mat.set_shader_parameter(&"horizon", HORIZON)
	s.material = _dome_mat
	_dome.mesh = s
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.extra_cull_margin = 16384.0
	_dome.visible = inside
	add_child(_dome)


## For the loading screen (systems/shader_warmup.gd): one of each surface that only the beach has, in the make it has
## there. The first sight of them was a second of standing still in the mouth of the tunnel.
static func warm(on: Node3D) -> void:
	var b: Node3D = (load("res://world/tide_beach.gd") as GDScript).new()
	b.call("_materials")
	b.call("_sky")
	var dome: MeshInstance3D = b.get("_dome")
	b.remove_child(dome)
	on.add_child(dome)
	dome.visible = true
	var color_mat := ShaderMaterial.new()
	color_mat.shader = load("res://shaders/beach_color.gdshader")
	var plug := StandardMaterial3D.new()
	plug.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plug.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plug.cull_mode = BaseMaterial3D.CULL_DISABLED
	plug.albedo_color = Color(0.1, 0.1, 0.1, 0.5)
	# [material, what a corner of it has besides its place: n a way it faces, u a place on the picture, i corners used twice]
	var all: Array = [[b.get("sand_mat"), "ni"], [b.get("sand_mat"), "n"], [b.get("sea_mat"), "i"], [b.get("river_mat"), "n"], [color_mat, "nu"], [plug, ""], [_dark_behind(), "stone"]]
	for k in all.size():
		var mi := MeshInstance3D.new()
		if all[k][1] == "stone":
			var t := GameProps.make(&"bch_tunnel")
			mi.mesh = (t.find_child("Out", true, false) as MeshInstance3D).mesh
			mi.scale = Vector3.ONE * 0.02
			t.free()
		else:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(0.4, 0, 0), Vector3(0, 0.4, 0.1)])
			if (all[k][1] as String).contains("n"):
				arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
			if (all[k][1] as String).contains("u"):
				arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
			if (all[k][1] as String).contains("i"):
				arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 1])
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mi.mesh = mesh
		mi.material_override = all[k][0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 16.0
		on.add_child(mi)
		mi.position = Vector3(-1.5 + 0.5 * k, 0.8, -3.2)
	b.free()


# --- building it --------------------------------------------------------------------------------

var _steps: Array[Callable] = []
var step_ms := PackedInt32Array()
var _sums: Array = []
var _sums_task := -1
var _bed: ImageTexture
var _rng := RandomNumberGenerator.new()


## A piece a frame while you come down the river; whatever is left when you are in the tunnel goes up
## at once, in the dark.
func _begin() -> void:
	if root != null:
		return
	root = Node3D.new()
	root.name = "Shore"
	add_child(root)
	root.global_position = o
	root.global_rotation = Vector3(0, PI * 0.5, 0)
	_rng.seed = 7
	_sums_task = WorkerThreadPool.add_task(_sum_ground)
	ReaderScript.task(_sums_task)
	_steps = [_sky, _build_ground]
	for i in SOLIDS:
		_steps.append(_build_solid.bind(i))
	_steps.append_array([_build_sea, _build_stream, _stand_tunnel.bind(self, MOUTH + AWAY), _this_end, _bluff_trees, _bluff_end,
		_many_of.bind(&"bch_grass", 130, 0), _many_of.bind(&"bch_shell", 50, 1), _many_of.bind(&"bch_frond", 40, 2), _rocks.bind(0), _rocks.bind(1), _logs, _stacks, _umbrellas, _ribs,
		_wreck, _whale, _pipe, _the_stacks_by_it, _color])
	_steps.append_array(tide.call("pieces"))
	_steps.append_array(story.call("pieces"))


func _step() -> void:
	var t0 := Time.get_ticks_usec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(t0, next)
	step_ms.append(roundi((Time.get_ticks_usec() - t0) / 1000.0))
	if _steps.is_empty():
		_built = true
		print("TIDE_BEACH built, ms a piece: ", step_ms)


func _build() -> void:
	_begin()
	while not _steps.is_empty():
		_step()


func show_for_probe() -> void:
	_build()
	if not inside:
		step_in(true)
	ranch.call("_place_player", at(2.0, 12.0, 0.2), -PI * 0.5)


## Between its stones, `q` from the foot of its mouth.
static func _in_tunnel(q: Vector2, near := 3.2) -> bool:
	return _under_hill(q - Vector2(16, 28)) < near


## How far a place is from the tunnel's middle.
static func _under_hill(q: Vector2) -> float:
	var best := 99.0
	for i in TUNNEL.size() - 1:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, TUNNEL[i] - Vector2(16, 28), TUNNEL[i + 1] - Vector2(16, 28))))
	return best


func _sum_ground() -> void:
	var nx := int(SIZE.size.x / STEP) + 1
	var nz := int(SIZE.size.y / STEP) + 1
	var vs := PackedVector3Array()
	vs.resize(nx * nz)
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := SIZE.position.x + i * STEP
			var z := SIZE.position.y + j * STEP
			var y := h(x, z)
			vs[j * nx + i] = Vector3(x, y, z)
			hs[j * nx + i] = y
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
			for t: Array in [[a, a + 1, a + nx], [a + 1, a + nx + 1, a + nx]]:
				var c: Vector3 = (vs[t[0]] + vs[t[1]] + vs[t[2]]) / 3.0
				# Not through the river's way in.
				if c.z < 0.2 and (absf(c.x) < 3.2 or _under_hill(Vector2(c.x, c.z)) < 4.6):
					continue
				for v: int in t:
					idx.append(v)
					faces.append(vs[v])
	var img := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, hs.to_byte_array())
	_sums = [vs, ns, idx, faces, img, _sum_sea(), _sum_color()]


func _build_ground() -> void:
	if _sums_task >= 0:
		ReaderScript.done(_sums_task)
		WorkerThreadPool.wait_for_task_completion(_sums_task)
		_sums_task = -1
	else:
		_sum_ground()
	_bed = ImageTexture.create_from_image(_sums[4])
	for m in mats():
		m.set_shader_parameter(&"bed", _bed)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _sums[0]
	arr[Mesh.ARRAY_NORMAL] = _sums[1]
	arr[Mesh.ARRAY_INDEX] = _sums[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, sand_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Sand"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## The ground in so many bodies: the engine sorts a body's triangles in the frame it joins.
const SOLIDS := 10


func _build_solid(part: int) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	var all: PackedVector3Array = _sums[3]
	var n := ceili(all.size() / 3.0 / SOLIDS) * 3
	sh.set_faces(all.slice(part * n, mini((part + 1) * n, all.size())))
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)


## One sheet: fine where it moves over the sand, and out to the edge of the world in a few long strips.
func _sum_sea() -> Array:
	var xs := PackedFloat32Array([-1400.0, -500.0, -200.0])
	var x := -100.0
	while x <= 100.0:
		xs.append(x)
		x += 2.0
	xs.append_array(PackedFloat32Array([200.0, 500.0, 1400.0]))
	var zs := PackedFloat32Array()
	var z := 26.0
	while z <= 296.0:
		zs.append(z)
		z += 1.25
	zs.append_array(PackedFloat32Array([310.0, 330.0, 360.0, 420.0, 600.0, 1000.0]))
	var vs := PackedVector3Array()
	for b in zs:
		for a in xs:
			vs.append(Vector3(a, 0, b))
	var idx := PackedInt32Array()
	var n := xs.size()
	for j in zs.size() - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


func _build_sea() -> void:
	var arr: Array = _sums[5]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, sea_mat)
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16.0
	root.add_child(mi)


## The river's last stretch, over the sand to the sea.
func _build_stream() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array = []
	for i in 40:
		var z := i * 1.2
		var y := lerpf(RIVER, -0.70, smoothstep(0.0, 36.0, z)) - smoothstep(36.0, 47.0, z) * 0.8
		var c := stream(z)
		var w := 2.6 + 1.6 * smoothstep(0.0, 14.0, z)
		var row: Array = []
		for k in 5:
			row.append(Vector3(c + w * (k * 0.5 - 1.0), y, z))
		if not last.is_empty():
			for k in 4:
				for v: Vector3 in [last[k], last[k + 1], row[k], last[k + 1], row[k + 1], row[k]]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
		last = row
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = river_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func put(id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, solid := true, up := 0.0) -> Node3D:
	var n := GameProps.make(id)
	root.add_child(n)
	n.position = Vector3(x, h(x, z) + up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	if solid:
		_solid(n, LayersScript.PROPS)
	return n


## The same arch from its other side, and what of the valley has washed down with the river.
func _this_end() -> void:
	var a := put(&"bch_arch", 0.0, 0.0, PI, 1.0, true)
	a.position = Vector3(0, 0, -0.2)
	for d: Array in [[-4.2, 6.0], [4.4, 7.5], [-3.6, 11.0], [5.4, 13.5], [0.4, 17.5]]:
		put(&"cattail", stream(d[1]) + (3.1 if float(d[0]) > 0.0 else -3.1), d[1], d[1], 1.0, false, -0.05)
	_cap()
	put(&"reed", -3.4, 4.0, 0.4, 1.0, false)
	put(&"rock_b", 6.6, 6.0, 0.4, 1.0)
	put(&"rock_a", -6.4, 8.6, 2.0, 1.0)


## The hill over the tunnel: the sand's own sheet has a slot there.
func _cap() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var top := func(x: float, z: float) -> Vector3:
		var k := clampf((5.0 + 4.0 * sin(x * 0.09) - z) / 9.0, 0.0, 1.0)
		var y := shelf(z) + _noise.get_noise_2d(x, z) * 0.22 + 11.0 * k * k * (3.0 - 2.0 * k)
		return Vector3(x, maxf(y - 0.04 * smoothstep(8.0, 9.5, absf(x)), 5.1 if absf(x) < 5.6 else -9.0), z)
	var grid: Array = []
	for j in 9:
		var row: Array = []
		for i in 14:
			row.append(top.call(-9.75 + i * 1.5, -0.9 - j * 1.4))
		grid.append(row)
	var front: Array = []
	for v: Vector3 in grid[0]:
		front.append(Vector3(v.x, minf(v.y, 4.35 if absf(v.x) < 5.6 else 0.0), v.z + 0.02))
	grid.push_front(front)
	for j in grid.size() - 1:
		for i in 13:
			for v: Vector3 in [grid[j][i], grid[j + 1][i], grid[j][i + 1], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = sand_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## The valley's own trees along the top of the bluffs.
func _bluff_trees() -> void:
	var lib: Dictionary = rnl.get("lib_meshes")
	var keys: Array = []
	for k: String in lib:
		if k.begins_with("rnl_tree"):
			keys.append(k)
	keys.sort()
	if keys.is_empty():
		return
	var lots := {}
	for i in 90:
		var x := _rng.randf_range(-92, 92)
		var z := _rng.randf_range(-11.0, 150.0)
		if _rng.randf() < 0.4:
			z = _rng.randf_range(-11.0, -5.0)
		var y := h(x, z)
		if y < 7.0:
			continue
		var key: String = keys[_rng.randi() % mini(keys.size(), 4)]
		var tall := (lib[key] as Mesh).get_aabb().size.y
		var s := _rng.randf_range(6.0, 9.5) / maxf(tall, 0.01)
		if not lots.has(key):
			lots[key] = []
		(lots[key] as Array).append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y - 0.3, z)))
	for key: String in lots:
		_many(lib[key], null, lots[key], 400.0)


## The end of the sand to either side: the bluffs can be climbed, and past their tops there was nothing under
## her. Rocks along the crest, a wall among them, and the wall alone on out under the sea.
const END_X := 94.5


func _bluff_end() -> void:
	var xfs: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for s: float in [-1.0, 1.0]:
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.PROPS
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.0, 80.0, SIZE.size.y + 4.0)
		cs.shape = b
		body.add_child(cs)
		root.add_child(body)
		body.position = Vector3(s * (END_X + 0.5), 10.0, SIZE.get_center().y)
		var z := -10.0
		while z < 168.0:
			var x := s * (END_X - rng.randf_range(0.0, 1.2))
			var k := rng.randf_range(0.7, 1.2)
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k), Vector3(x, h(x, z) - 0.3, z)))
			z += rng.randf_range(2.4, 3.6)
	Apples.many(root, &"bch_rock_a", xfs, 160.0, 60.0)


func _many(mesh: Mesh, mat_from: MeshInstance3D, xfs: Array, reach: float) -> void:
	var by := {}
	for xf: Transform3D in xfs:
		var k := Vector2i(floori(xf.origin.x / 48.0), floori(xf.origin.z / 48.0))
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
		mmi.visibility_range_end = reach + 34.0
		if mat_from != null:
			mmi.material_override = mat_from.get_surface_override_material(0)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


## kind 0: up on the dry sand and the bluffs' feet. 1: along the line the sea leaves. 2: out on the flats.
func _many_of(id: StringName, n: int, kind: int) -> void:
	var xfs := []
	var tries := 0
	while xfs.size() < n and tries < 4000:
		tries += 1
		var z := _rng.randf_range(2, 36) if kind == 0 else _rng.randf_range(36, 60) if kind == 1 else _rng.randf_range(44, 150)
		var hf := half(z)
		var x := _rng.randf_range(-hf - 4.0, hf + 4.0)
		if kind == 0:
			# In drifts along the edges, not all over the middle.
			var edge := smoothstep(hf - 26.0, hf - 2.0, absf(x)) + (1.0 - smoothstep(4.0, 12.0, z)) * smoothstep(5.0, 10.0, absf(x))
			if _rng.randf() > edge or absf(x - CAMP.x) < 6.0 and z > 10.0:
				continue
		if absf(x - stream(z)) < 3.6 and z < 48.0:
			continue
		xfs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6) if kind == 0 else _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.3)), Vector3(x, h(x, z) - 0.03, z)))
	var src := GameProps.make(id)
	if kind == 1:
		GameProps.tint(src, SHELLS[4])
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		_many(mi.mesh, mi, xfs, 60.0)
	src.free()


func _rocks(part: int) -> void:
	var n := 0
	for r: Array in [[-38, 52, 0.4, 1.1], [27, 58, 2.0, 0.9], [44, 74, 1.2, 1.2], [-44, 78, 3.0, 1.2], [-6, 88, 0.9, 0.7], [12, 100, 2.4, 0.9], [-42, 116, 1.7, 1.1],
			[18, 134, 0.2, 1.0], [-34, 134, 2.8, 0.8], [46, 114, 0.8, 1.2], [-52, 34, 0.2, 1.0], [40, 30, 2.2, 0.9], [22, 184, 1.0, 1.0], [-24, 192, 2.0, 1.2], [20, 226, 0.3, 1.2], [-18, 236, 1.3, 1.0]]:
		n += 1
		if n % 2 != part:
			continue
		put(&"bch_rock_b" if int(r[0]) % 4 == 0 else &"bch_rock_a", r[0], r[1], r[2], r[3], true, -0.2)


func _logs() -> void:
	for r: Array in [[-30, 27, 0.5], [31, 24, 2.0], [14, 33, 1.2], [-44, 14, 0.8]]:
		put(&"bch_log", r[0], r[1], r[2], 1.0)


func _stacks() -> void:
	for s: Array in [[-50, 92, 0.3, 1.1], [54, 62, 1.6, 0.9], [57, 128, 2.6, 1.35], [-47, 150, 1.0, 1.0], [28, 166, 0.5, 0.7], [-70, 210, 2.0, 1.7], [78, 236, 1.1, 1.9]]:
		put(&"bch_stack", s[0], s[1], s[2], s[3], true, -0.4)


const STRIPES: Array[Color] = [Color(0.93, 0.26, 0.24), Color(0.20, 0.66, 0.72), Color(0.98, 0.72, 0.20), Color(0.90, 0.38, 0.58), Color(0.32, 0.52, 0.88)]


func _umbrellas() -> void:
	for i in KNOLLS.size():
		var k := KNOLLS[i]
		var n := put(&"bch_umbrella", k.x + 0.6, k.y + 0.5, i * 1.1, 1.0, false, -0.05)
		n.rotation.x = 0.10
		n.rotation.z = -0.13 + 0.06 * i
		GameProps.tint(n, STRIPES[i])


func _ribs() -> void:
	for r: Array in [[-24, 180, 0.2], [14, 192, 1.4], [30, 204, 2.0], [-12, 224, 3.0], [22, 238, 0.7], [-28, 214, 4.0], [10, 214, 5.0]]:
		put(&"bch_brolly_ribs", r[0], r[1], r[2], 1.15, false)


var wreck: Node3D


func _wreck() -> void:
	wreck = GameProps.make(&"bch_wreck")
	root.add_child(wreck)
	wreck.position = Vector3(WRECK.x, WRECK_FLOOR - 0.52, WRECK.y)
	wreck.rotation.y = 0.35
	_solid(wreck, LayersScript.PROPS, ["Mast"])
	# The fallen mast is the way up: a flat walk along its top.
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.5, 0.3, 12.8)
	cs.shape = b
	body.add_child(cs)
	wreck.add_child(body)
	body.position = Vector3(-0.3, 1.88, -5.6)
	body.rotation.x = -atan2(3.2, 12.0)


func _whale() -> void:
	whale = put(&"bch_whale", WHALE.x, WHALE.y, 0.12, 1.0, true)


func _pipe() -> void:
	pipe = put(&"bch_pipe", PIPE.x, PIPE.y, 0.0, 1.0, true, 0.0)
	pipe.position.y = -5.75


func _the_stacks_by_it() -> void:
	put(&"bch_stack", PIPE.x - 11.5, PIPE.y + 4.0, 0.4, 1.25, true, -1.0)
	put(&"bch_stack", PIPE.x + 12.0, PIPE.y + 5.0, 2.2, 1.05, true, -1.0)
	put(&"bch_rock_b", PIPE.x - 7.0, PIPE.y - 2.0, 0.3, 1.5, true, -0.3)
	put(&"bch_rock_b", PIPE.x + 9.0, PIPE.y - 3.0, 1.3, 1.6, true, -0.3)


## Out of the smile, down the wall, and away to the side where the sea still is.
const ROPE: Array[Vector3] = [Vector3(6, 2.7, 254.6), Vector3(6, 2.2, 252.4), Vector3(6, 0.55, 251.0), Vector3(6, 0.04, 249.4), Vector3(7, 0.03, 244), Vector3(11, 0.03, 236), Vector3(20, 0.03, 229),
	Vector3(32, 0.03, 225), Vector3(46, 0.03, 222), Vector3(62, 0.03, 218), Vector3(78, 0.03, 212)]
var color: MeshInstance3D


func _sum_color() -> Array:
	var c := Curve3D.new()
	for i in ROPE.size():
		var p := ROPE[i]
		var y := h(p.x, p.z) + p.y if i > 2 else -5.75 + p.y
		c.add_point(Vector3(p.x, y, p.z), Vector3.ZERO if i < 4 else (ROPE[maxi(i - 1, 0)] - ROPE[mini(i + 1, ROPE.size() - 1)]) * Vector3(0.16, 0, 0.16),
			Vector3.ZERO if i < 4 else (ROPE[mini(i + 1, ROPE.size() - 1)] - ROPE[maxi(i - 1, 0)]) * Vector3(0.16, 0, 0.16))
	var pts := c.tessellate_even_length(5, 0.7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	var last: Array = []
	for i in pts.size():
		var p := pts[i]
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)])
		var s := Vector3(d.z, 0, -d.x).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector3(-1, 0, 0)
		if i > 0:
			run += p.distance_to(pts[i - 1])
		var w := lerpf(2.2, 3.4, smoothstep(6.0, 40.0, run))
		var row: Array = []
		for k in 7:
			var q := p + s * w * (k / 3.0 - 1.0)
			if p.z < 249.6:
				q.y = h(q.x, q.z) + 0.05 + 0.04 * sin(k * 1.05)
			row.append([q, Vector2(k / 6.0, run)])
		if not last.is_empty():
			for k in 6:
				for v: Array in [last[k], last[k + 1], row[k], last[k + 1], row[k + 1], row[k]]:
					st.set_uv(v[1])
					st.set_normal(Vector3.UP)
					st.add_vertex(v[0])
		last = row
	return st.commit_to_arrays()


func _color() -> void:
	color = MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _sums[6])
	color.mesh = mesh
	_sums = []
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/beach_color.gdshader")
	color.material_override = m
	color.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(color)
