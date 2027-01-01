extends Node3D
## THE RAINBOW FACTORY (docs/REVEAL.md step 1): what is behind Sunny Acres' back wall. Only the place:
## nothing here knows about the story yet. ranch.rainbow_factory() makes it, enter() stands the player
## in it, leave() puts her back where she was.
##
## ONE WALK, ALONG +z AND THEN BACK OVER YOUR OWN HEAD. In at x 2.5, 2.8 over the hall's floor, out
## on a balcony with the whole of it before you, down iron steps, then along x 9:
##   z  0 to  6  hall    a sunny hallway that is only a front: boards and struts behind
##   z  6 to 22  coats   a hook, a card and something small, for everypony who came in
##   z 22 to 66  press   five presses over a belt; red runs out of the first one, and by the fifth it
##                       is six colors, which climb the far wall and arch over the Mayor's window
##   z 66 to 84  jars    every color there is, each with a card
##   z 84 to 89  stairs, up 8.2, and back toward -z over the jar room
##   z 84 to 66  office  the Mayor's, its window looking down on the presses
##
## It hangs far under the map like the Palace (its walls are its sky). The models are
## tools/blender_props/props_factory.py. What stands in numbers is a MultiMesh; what stands once is
## poured into one mesh a room (Pour), so a room is a few dozen draws.
##
## THE BEAT: one press comes down every BEAT seconds, each in its turn, and the belt, the shadows in
## the long window and the jars on the belt go one step between two of them. slammed(i) is for whoever
## wants to time something to it.

signal slammed(i: int)

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const DIR := "res://assets/models/games/"
const TEX := "res://assets/textures/factory/"
const SoundScript := preload("res://world/factory_sound.gd")

const ORIGIN := Vector3(0, -160, 0)
## The line of the way in, and how high it lies over the hall's floor.
const IN_X := 2.5
const IN_Y := 2.8
const WALK_X := 9.0
const PRESS_Z: Array[float] = [35.6, 41.2, 46.8, 52.4, 58.0]
## The presses stand on a slab, a little smaller than they were modeled.
const PRESS_S := 0.8
const PRESS_FOOT := 0.26
const BEAT := 1.5
const FACE_UP := 4.45
const FACE_DOWN := 1.38
const GUTTER_X := 5.7
const OFFICE_Y := 8.2
## Red, orange, yellow, green, blue, violet: the lanes from +x to -x, and the pipes from outside in.
const COLORS: Array[Color] = [Color(0.96, 0.16, 0.22), Color(1.0, 0.48, 0.10), Color(1.0, 0.85, 0.18),
	Color(0.30, 0.80, 0.30), Color(0.16, 0.56, 1.0), Color(0.62, 0.30, 0.92)]
## Places in the props' palette (build_game_props.py PAL), for what the game colors itself.
const SW := {"red": 16, "red_d": 17, "white": 18, "cream": 19, "gold": 20, "grape_l": 24, "pink": 27, "pink_l": 28,
	"pink_d": 29, "sky": 43, "blue": 44, "teal": 58, "orange": 74, "violet": 64, "violet_l": 66, "night": 67, "night_d": 69,
	"black": 78, "cloud_g": 83, "cloud_gd": 84, "gun": 86, "gun_d": 87, "gun_l": 88, "maroon": 89, "maroon_d": 90,
	"sun": 93, "sun_l": 94, "sun_d": 95, "tile": 96, "tile_d": 97, "tile_l": 98, "pine": 99, "pine_d": 100, "mahog": 101, "mahog_d": 102,
	"leaf_l": 7, "wood": 9, "wood_d": 11, "slab_l": 56, "stone_dd": 51}

## Each room's own air: where it begins along the walk (z, and up for the office), fill and haze.
const AIR := {
	"hall": {"fill": Color(1.0, 0.90, 0.72), "fill_energy": 0.62, "fog": Color(0.2, 0.2, 0.25), "fog_begin": 20.0, "fog_end": 80.0, "fog_density": 0.0},
	"coats": {"fill": Color(0.62, 0.76, 0.90), "fill_energy": 0.40, "fog": Color(0.10, 0.13, 0.19), "fog_begin": 10.0, "fog_end": 40.0, "fog_density": 0.35},
	"press": {"fill": Color(0.80, 0.84, 0.90), "fill_energy": 0.36, "fog": Color(0.26, 0.10, 0.11), "fog_begin": 12.0, "fog_end": 70.0, "fog_density": 0.6},
	"jars": {"fill": Color(0.70, 0.68, 1.0), "fill_energy": 0.34, "fog": Color(0.08, 0.07, 0.20), "fog_begin": 10.0, "fog_end": 50.0, "fog_density": 0.3},
	"office": {"fill": Color(1.0, 0.88, 0.74), "fill_energy": 0.46, "fog": Color(0.2, 0.1, 0.1), "fog_begin": 14.0, "fog_end": 80.0, "fog_density": 0.25},
}

var ranch: Node3D
var player: CharacterBody3D
var inside := false
var built := false
## Milliseconds each room took to stand (the probe prints it).
var cost: Dictionary = {}

var _rooms: Dictionary = {}
var _body: StaticBody3D
var _from := Transform3D.IDENTITY
var _air: Dictionary = {}
var _rams: Array[Node3D] = []
var _chutes: Array[ShaderMaterial] = []
var _steam: Array = []
var _belt_mat: ShaderMaterial
var _window_mats: Array[ShaderMaterial] = []
var _riders: Array[Node3D] = []
var _flap: Node3D
## The jars as they are, and as they look from the hall (_process).
var _near_jars: Array[Node3D] = []
var _far_jars: Array[Node3D] = []
var _t := 0.0
var _last_beat := -1
## Which beat each press comes down on. By day one after another; the night mixes them (night_presses.gd).
var order: Array[int] = [0, 1, 2, 3, 4]
## The last night (last_shift.gd): how much quicker it goes, and at what height each press has stuck for
## good (below 0: it has not).
var hurry := 1.0
var stuck: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
## You are in the pens beside it (night_pens.gd): it is heard and not drawn.
var aside := false
var _sound: Node3D
var _lifted := -1
static var _parts_of: Dictionary = {}
static var _boxes: Dictionary = {}


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "RainbowFactory"
	ranch = ranch_
	player = player_
	global_position = ORIGIN
	visible = false
	set_process(false)


## A place in here, in the world.
func at(x: float, y: float, z: float) -> Vector3:
	return ORIGIN + Vector3(x, y, z)


func enter(where := Vector3(IN_X, IN_Y + 0.05, 3.6), yaw := PI) -> void:
	build()
	if not inside:
		_from = player.global_transform
		# Whoever follows you waits outside: she would drop through the valley after you.
		var people: Node = ranch.get("people")
		if people != null:
			people.call("park_companions", _from.origin)
		var hud := ranch.get_node_or_null(^"HUD")
		if hud != null and hud.has_method("drop_toasts"):
			hud.call("drop_toasts")
	inside = true
	visible = true
	set_process(true)
	ranch.call("_place_player", ORIGIN + where, yaw)
	ranch.call("_palace_indoors", true)
	(ranch.get("rnl_world") as Node3D).visible = false
	_air = {}
	_breathe(1.0)


func leave() -> void:
	if not inside:
		return
	inside = false
	visible = false
	set_process(false)
	var people: Node = ranch.get("people")
	if people != null:
		people.call("unpark_companions")
	_sound.call("hush")
	(ranch.get("rnl_world") as Node3D).visible = true
	(ranch.get("sky_rig") as Node).call("set_room_air", {})
	ranch.call("_palace_indoors", false)
	ranch.call("_place_player", _from.origin, _from.basis.get_euler().y)


## Which room a place is in.
static func room_at(p: Vector3) -> String:
	if p.y > 6.0:
		return "office"
	if p.z < 6.0:
		return "hall"
	if p.z < 22.5:
		return "coats"
	return "press" if p.z < 67.0 else "jars"


func build() -> void:
	if built:
		return
	built = true
	var t1 := Time.get_ticks_usec()
	for f in ResourceLoader.list_directory(DIR):
		if f.begins_with("fac_") and f.ends_with(".glb"):
			_parts(f.get_basename())
	cost["read"] = (Time.get_ticks_usec() - t1) / 1000.0
	_body = StaticBody3D.new()
	_body.collision_layer = LayersScript.TERRAIN
	_body.collision_mask = 0
	add_child(_body)
	for id: String in ["hall", "coats", "press", "jars", "office"]:
		var t0 := Time.get_ticks_usec()
		var room := Node3D.new()
		room.name = id.capitalize()
		add_child(room)
		_rooms[id] = room
		call("_build_" + id, room)
		cost[id] = (Time.get_ticks_usec() - t0) / 1000.0
	_sound = SoundScript.new()
	add_child(_sound)
	_sound.call("setup", PRESS_Z, GUTTER_X)
	print("RAINBOW_FACTORY built ", cost)


# --- the kit ----------------------------------------------------------------------------------

## A model's meshes: [part, mesh, surface, material's name, where].
static func _parts(id: String) -> Array:
	if not _parts_of.has(id):
		var out := []
		var n := (load(DIR + id + ".glb") as PackedScene).instantiate() as Node3D
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				out.append([String(mi.name), mi.mesh, i, mi.mesh.surface_get_material(i).resource_name, mi.transform])
		n.free()
		_parts_of[id] = out
	return _parts_of[id]


## A surface with every corner on one swatch of the palette.
static func _swatched(mesh: Mesh, surface: int, swatch: String) -> ArrayMesh:
	var key := "%d/%d/%s" % [mesh.get_instance_id(), surface, swatch]
	if not _boxes.has(key):
		var a: Array = (_kept(mesh, surface) as Kept).arrays.duplicate()
		var uv := PackedVector2Array()
		uv.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		var i: int = SW[swatch]
		uv.fill(Vector2((i % 16 + 0.5) / 16.0, (i / 16 + 0.5) / 8.0))
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TANGENT] = null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_boxes[key] = m
		var k := Kept.new()
		k.arrays = a
		_kept_of["%d/0" % m.get_instance_id()] = [k, m]
	return _boxes[key]


static func _mat_for(name: String) -> Material:
	if name == "m_pal" or name.begins_with("m_tint"):
		return GameProps.palette()
	if name == "m_glass":
		return _glass()
	if not GameProps._shared.has(name):
		var src := StandardMaterial3D.new()
		src.resource_name = name
		var c: Color = {"m_lamp": Color("ffdf8a"), "m_lamp_red": Color("ff3a2e")}.get(name, Color.WHITE)
		src.albedo_color = c
		src.emission_enabled = true
		src.emission = c
		src.emission_energy_multiplier = 2.0
		GameProps._shared[name] = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	return GameProps._shared[name]


static var _glass_mat: ShaderMaterial
static func _glass() -> ShaderMaterial:
	if _glass_mat == null:
		_glass_mat = _shade("glass", {})
	return _glass_mat


static func _shade(id: String, with: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/factory_%s.gdshader" % id)
	for k: String in with:
		m.set_shader_parameter(k, with[k])
	return m


## One surface's corners, kept here. SurfaceTool.append_from asks a mesh for them on every call, and a
## real mesh fetches them back from the video card each time: most of the build was that wait.
class Kept extends Mesh:
	var arrays: Array

	func _get_surface_count() -> int:
		return 1

	func _surface_get_primitive_type(_index: int) -> int:
		return Mesh.PRIMITIVE_TRIANGLES

	func _surface_get_arrays(_index: int) -> Array:
		return arrays


static var _kept_of: Dictionary = {}
static func _kept(mesh: Mesh, surface: int) -> Mesh:
	var key := "%d/%d" % [mesh.get_instance_id(), surface]
	if not _kept_of.has(key):
		var k := Kept.new()
		k.arrays = mesh.surface_get_arrays(surface)
		_kept_of[key] = [k, mesh]  # The mesh too: its id must stay its own.
	return _kept_of[key][0]


## Behind the loading screen (systems/shader_warmup.gd): what would make the first way in wait for the
## video card. Every corner is fetched, and the steam and the drip are drawn once.
static func warm(on: Node3D) -> void:
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".glb") and (f.begins_with("fac_") or f.begins_with("tea_")):
			for p: Array in _parts(f.get_basename()):
				_kept(p[1], p[2])
	_kept(_unit_box(), 0)
	# Its own looks, each on one box: the first way in made them all in the frame the light came up (2.4 s on a new PC).
	var pour := Pour.new()
	for name: String in ["m_pal", "m_glass", "m_lamp", "m_lamp_red"]:
		pour.tool(name).append_from(_kept(_swatched(_unit_box(), 0, SW.keys()[0]), 0), 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.2), Vector3(-1.5 + 0.3 * pour.tools.size(), 0.5, -4.0)))
	pour.stand(on, "FactoryLooks", true)
	var x := 0.0
	for f in ResourceLoader.list_directory("res://shaders"):
		if f.begins_with("factory_") and f.ends_with(".gdshader"):
			for many: bool in [false, true]:
				var g: GeometryInstance3D = MultiMeshInstance3D.new() if many else MeshInstance3D.new()
				var mesh := _swatched(_unit_box(), 0, SW.keys()[0])
				if many:
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.mesh = mesh
					mm.instance_count = 1
					mm.set_instance_transform(0, Transform3D())
					(g as MultiMeshInstance3D).multimesh = mm
				else:
					(g as MeshInstance3D).mesh = mesh
				g.material_override = _shade(f.get_basename().trim_prefix("factory_"), {})
				on.add_child(g)
				g.scale = Vector3.ONE * 0.2
				g.position = Vector3(-1.8 + 0.3 * x, 1.2 if many else 0.9, -4.0)
			x += 1.0
	var works: Node3D = (load("res://world/rainbow_factory.gd") as GDScript).new()
	for p: GPUParticles3D in [works.call("_puffs", on, Vector3(0, 0.6, -5), 1.0), works.call("_drops", on, Vector3(0, 0.6, -5))]:
		p.emitting = true
	works.free()


## Things that stand once, poured together: one mesh for a whole room.
class Pour:
	var tools: Dictionary = {}

	func tool(mat: String) -> SurfaceTool:
		if not tools.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[mat] = st
		return tools[mat]

	func put(id: String, where: Transform3D, swatch := "", skip: Array = []) -> void:
		var outer: GDScript = load("res://world/rainbow_factory.gd")
		for p: Array in outer._parts(id):
			if p[0] in skip:
				continue
			var n: String = p[3]
			var xf: Transform3D = where * (p[4] as Transform3D)
			if n.begins_with("m_tint") and swatch != "":
				tool("m_pal").append_from(outer._kept(outer._swatched(p[1], p[2], swatch), 0), 0, xf)
			else:
				tool(n).append_from(outer._kept(p[1], p[2]), 0, xf)

	func box(swatch: String, size: Vector3, where: Vector3) -> void:
		var outer: GDScript = load("res://world/rainbow_factory.gd")
		tool("m_pal").append_from(outer._kept(outer._swatched(outer._unit_box(), 0, swatch), 0), 0, Transform3D(Basis.from_scale(size), where))

	func stand(on: Node3D, name: String, shadows := false) -> void:
		var outer: GDScript = load("res://world/rainbow_factory.gd")
		var mesh := ArrayMesh.new()
		for n: String in tools:
			(tools[n] as SurfaceTool).commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, outer._mat_for(n))
		var mi := MeshInstance3D.new()
		mi.name = name
		mi.mesh = mesh
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(mi)


static var _box_mesh: BoxMesh
static func _unit_box() -> BoxMesh:
	if _box_mesh == null:
		_box_mesh = BoxMesh.new()
	return _box_mesh


static func _xf(x: float, y: float, z: float, yaw := 0.0, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, y, z))


## Many of one thing.
func _many(on: Node3D, id: String, xfs: Array, swatch := "", shadows := false, only := "") -> GeometryInstance3D:
	var last: GeometryInstance3D = null
	for p: Array in _parts(id):
		if only != "" and p[0] != only:
			continue
		var mesh: Mesh = p[1]
		var n: String = p[3]
		var surface: int = p[2]
		if n.begins_with("m_tint") and swatch != "":
			mesh = _swatched(mesh, surface, swatch)
			surface = 0
		if mesh.get_surface_count() > 1:
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (_kept(mesh, surface) as Kept).arrays)
			mesh = one
		last = _scatter(on, mesh, xfs.map(func(t: Transform3D) -> Transform3D: return t * (p[4] as Transform3D)), _mat_for(n), shadows)
		last.name = "%s_%s_%d" % [id, p[0], on.get_child_count()]
	return last


static func _shade_only(g: GeometryInstance3D) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _scatter(on: Node3D, mesh: Mesh, xfs: Array, mat: Material, shadows := false, tints: Array = [], customs: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.use_custom_data = not customs.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	(preload("res://systems/placed.gd")).keep(mm, xfs)
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if mm.use_colors:
			mm.set_instance_color(i, tints[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, customs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mmi)
	return mmi


## A slope down along +z, its top face through `where`.
func _ramp(size: Vector3, where: Vector3, tilt: float) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.rotation.x = tilt
	cs.position = where - cs.basis.y * size.y * 0.5
	_body.add_child(cs)


## What the room being built lies over the hall's floor.
var _lift := 0.0


func _block(size: Vector3, where: Vector3, tilt := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = where + Vector3.UP * _lift
	cs.rotation.z = tilt
	_body.add_child(cs)


## Nothing you can see: it holds a pony on the stairs and lets the lens by. (On the walls' layer it stopped the lens as
## well, which had 2.3 m between the two flights and went up under the ceiling to look straight down on her. 2026-12-25.)
func _guard(size: Vector3, where: Vector3) -> void:
	if _rail == null or not is_instance_valid(_rail):
		_rail = StaticBody3D.new()
		_rail.name = "Rails"
		_rail.collision_layer = preload("res://world/collision_layers.gd").PONY
		_rail.collision_mask = 0
		_body.get_parent().add_child(_rail)
		_rail.global_transform = _body.global_transform
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = where + Vector3.UP * _lift
	_rail.add_child(cs)


var _rail: StaticBody3D


func _lamp(on: Node3D, p: Vector3, c: Color, reach: float, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.light_energy = energy
	l.omni_attenuation = 0.9
	l.shadow_enabled = false
	on.add_child(l)
	l.position = p
	return l


## Stand a light and point it, both in this place's own measure.
static func _aim(on: Node3D, light: Node3D, from: Vector3, to: Vector3) -> void:
	light.transform = Transform3D(Basis.IDENTITY, from).looking_at(to, Vector3.UP)
	on.add_child(light)


## Name cards: where, and which card (0 is blank).
func _cards(on: Node3D, size: Vector2, xfs: Array, which: Array) -> Node3D:
	var q := QuadMesh.new()
	q.size = size
	var mat := _shade("tag", {"sheet": load(TEX + "tags.png")})
	return _scatter(on, q, xfs, mat, false, [], which.map(func(i: int) -> Color: return Color(i % 16, i / 16, 0, 0)))


## A wall across the way with one door in it, `door` its middle: plain slabs round the hole.
func _cross_wall(pour: Pour, sw: String, x0: float, x1: float, top: float, z: float, door: float, dw: float, dh: float, foot := 0.0) -> void:
	for s: Array in [[x0, door - dw * 0.5], [door + dw * 0.5, x1]]:
		var w: float = s[1] - s[0]
		if w > 0.01:
			var c: float = (s[0] + s[1]) * 0.5
			pour.box(sw, Vector3(w, top, 0.3), Vector3(c, foot + top * 0.5, z))
			_block(Vector3(w, top, 0.4), Vector3(c, foot + top * 0.5, z))
	pour.box(sw, Vector3(dw, top - dh, 0.3), Vector3(door, foot + (top + dh) * 0.5, z))
	_block(Vector3(dw, top - dh, 0.4), Vector3(door, foot + (top + dh) * 0.5, z))


# --- 1. the hallway -----------------------------------------------------------------------------

func _build_hall(on: Node3D) -> void:
	on.position.y = IN_Y
	_lift = IN_Y
	var pour := Pour.new()
	pour.put("fac_front", _xf(IN_X, 0, 0))
	var shots := []
	var k := 0
	for s: float in [-1.0, 1.0]:
		for z: float in [1.3, 2.75, 4.2]:
			var at_ := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(IN_X + s * 1.75, 2.0, z))
			pour.put("fac_frame", at_)
			shots.append([at_ * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03)), k])
			k += 1
	pour.stand(on, "Front")
	var photos := StandardMaterial3D.new()
	photos.albedo_texture = load(TEX + "photos.png")
	photos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	photos.albedo_color = Color(0.94, 0.9, 0.84)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in shots:
		var u := Vector2(e[1] % 3, e[1] / 3) / Vector2(3, 2)
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(u + v / Vector2(3, 2))
			st.set_normal(Vector3.BACK)
			st.add_vertex(e[0] * Vector3(v.x - 0.5, 0.375 - v.y * 0.75, 0))
	st.set_material(photos)
	var mi := MeshInstance3D.new()
	mi.name = "Photos"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	_lamp(on, Vector3(IN_X, 2.7, 1.6), Color(1.0, 0.90, 0.66), 6.0, 0.9)
	_lamp(on, Vector3(IN_X, 2.7, 4.4), Color(1.0, 0.90, 0.66), 5.0, 0.8)
	_block(Vector3(8, 1, 7), Vector3(IN_X, -0.5, 3))
	_block(Vector3(8, 1, 7), Vector3(IN_X, 3.85, 3))
	_block(Vector3(4, 4, 0.4), Vector3(IN_X, 1.7, -0.1))
	for s: float in [-1.0, 1.0]:
		_block(Vector3(0.4, 4, 6), Vector3(IN_X + s * 1.95, 1.7, 3))
		_block(Vector3(2.2, 4, 0.3), Vector3(IN_X + s * 2.2, 1.9, 6.0))


# --- 2. the coat room ---------------------------------------------------------------------------

func _build_coats(on: Node3D) -> void:
	on.position.y = IN_Y
	_lift = IN_Y
	var pour := Pour.new()
	var x0 := IN_X - 4.5
	var x1 := IN_X + 4.5
	var walls := []
	for i in 6:
		walls.append(_xf(x0, 0, 11.0 + 2.0 * i, PI * 0.5))
		walls.append(_xf(x1, 0, 11.0 + 2.0 * i, -PI * 0.5))
	_many(on, "fac_hookwall", walls)
	# Behind the front it is bare and dark, as far as anypony was meant to see.
	for s: float in [x0 - 0.15, x1 + 0.15]:
		pour.box("gun_d", Vector3(0.3, 4.6, 6.0), Vector3(s, 2.3, 7.0))
		_block(Vector3(0.5, 5, 19), Vector3(s - 0.1 * signf(IN_X - s), 2.4, 13))
	for s: float in [-1.0, 1.0]:
		pour.box("gun_d", Vector3(2.5, 4.6, 0.2), Vector3(IN_X + s * 3.35, 2.3, 4.0))
		# (As solid as it looks, and the floor as far as it is drawn: beside the front you walked through it and fell for 50 m.)
		_block(Vector3(2.9, 5, 0.4), Vector3(IN_X + s * 3.5, 2.4, 4.0))
	pour.box("gun_d", Vector3(4.4, 1.1, 0.2), Vector3(IN_X, 4.0, 4.0))
	pour.box("gun_d", Vector3(9.3, 0.2, 18.4), Vector3(IN_X, 4.5, 13.1))
	pour.box("tile_l", Vector3(9.0, 0.12, 12.0), Vector3(IN_X, 4.36, 16.0))
	_block(Vector3(10, 1, 20.1), Vector3(IN_X, -0.5, 13.85))
	pour.box("gun", Vector3(4.2, 0.1, 1.5), Vector3(IN_X, -0.05, 22.85))
	_block(Vector3(10, 0.5, 19.1), Vector3(IN_X, 4.75, 13.35))
	pour.box("gun", Vector3(9.0, 0.1, 6.1), Vector3(IN_X, -0.07, 7.0))
	var tiles := [[], []]
	for i in 15:
		for j in 20:
			(tiles[(i + j) % 2] as Array).append(Transform3D(Basis.from_scale(Vector3(0.585, 0.1, 0.585)), Vector3(x0 + 0.3 + 0.6 * i, -0.06, 10.3 + 0.6 * j)))
	for k in 2:
		_scatter(on, _swatched(_unit_box(), 0, ["tile", "tile_l"][k]), tiles[k], GameProps.palette())
	pour.box("gun_d", Vector3(9.0, 0.08, 12.2), Vector3(IN_X, -0.09, 16.1))
	_cross_wall(pour, "tile_d", x0, x1, 4.6, 22.2, IN_X, 3.2, 3.2)
	for s: float in [x0 + 0.06, x1 - 0.06]:
		for z: float in [9.98, 22.0]:
			pour.box("white", Vector3(0.14, 4.5, 0.14), Vector3(s, 2.2, z))
	pour.put("fac_portal", _xf(IN_X, 0, 22.4))
	# You do not see where you are going: strips of rubber, that swing as you go through. They belong to
	# no room: each side is hidden behind them, and they must still be there.
	_flap = GameProps.make(&"fac_curtain")
	add_child(_flap)
	_flap.position = Vector3(IN_X, 3.18, 22.5)
	for i in 3:
		pour.put("fac_bench", _xf(IN_X, 0, 12.6 + 3.4 * i, PI * 0.5))
		_block(Vector3(0.5, 0.55, 2.4), Vector3(IN_X, 0.27, 12.6 + 3.4 * i))
		pour.put("fac_pend", _xf(IN_X, 2.96, 12.6 + 3.4 * i))
	# Everypony's hook. The card Sunny Acres hung round her neck, and what she came in with.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var hues := ["red", "pink", "sky", "teal", "violet_l", "sun", "orange", "white"]
	var items := ["ribbon_bow", "fac_scarf", "fac_bags", "fac_hat", "fac_doll", "ribbon_bow", "fac_scarf", "fac_bags"]
	var cards := []
	var which := []
	var tags := []
	var hung := {}
	var n := 1
	for w: Transform3D in walls:
		for y: float in [1.75, 3.35]:
			for i in 5:
				var x := -0.8 + 0.4 * i
				var here := w * Transform3D(Basis.IDENTITY, Vector3(x, y, 0))
				cards.append(here * Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0.093)))
				# One hook on the left, by the iron door, at a pony's height: nothing on it yet.
				if w.origin.x > IN_X and w.origin.z > 20.0 and y < 2.0 and i == 3:
					which.append(0)
					continue
				which.append(n)
				n += 1
				tags.append(here * Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * 0.5), Vector3(rng.randf_range(-0.05, 0.05), -0.28, 0.2)))
				var id: String = items[rng.randi() % items.size()]
				var s := 0.36 if id == "ribbon_bow" else rng.randf_range(0.88, 1.05)
				var down := Vector3(0, -0.2 if id == "ribbon_bow" else -0.05, 0.24 if id == "ribbon_bow" else 0.17)
				var kind: String = id + "/" + hues[rng.randi() % hues.size()]
				if not hung.has(kind):
					hung[kind] = []
				(hung[kind] as Array).append(here * Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.1, 0.1)).scaled(Vector3.ONE * s), down))
	_many(on, "sun_tag", tags)
	for kind: String in hung:
		_many(on, kind.get_slice("/", 0), hung[kind], kind.get_slice("/", 1))
	_cards(on, Vector2(0.34, 0.1275), cards, which)
	pour.stand(on, "Coats")
	for i in 3:
		_lamp(on, Vector3(IN_X, 2.7, 12.6 + 3.4 * i), Color(1.0, 0.95, 0.86), 6.5, 0.85)
	# One lamp more than the room needs, on the hook with nothing on it.
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.88, 0.6)
	spot.light_energy = 3.0
	spot.spot_range = 5.0
	spot.spot_angle = 13.0
	_aim(on, spot, Vector3(x1 - 1.8, 4.1, 21.1), Vector3(x1, 1.6, 21.4))
	_lamp(on, Vector3(IN_X, 2.2, 8.4), Color(1.0, 0.85, 0.6), 4.0, 0.35)


# --- 3. the hall of presses -----------------------------------------------------------------------

func _build_press(on: Node3D) -> void:
	_lift = 0.0
	var pour := Pour.new()
	# Walls of cloud between iron ribs; over the tanks a long window.
	var left := []
	var right := []
	for i in 6:
		left.append(_xf(11.0, 0, 27.3 + 7.0 * i, -PI * 0.5))
		right.append(_xf(-11.0, 0, 27.3 + 7.0 * i, PI * 0.5))
	_many(on, "fac_bay", left)
	_many(on, "fac_bay_win", right)
	_many(on, "fac_pipes", left.slice(2).map(func(t: Transform3D) -> Transform3D: return t * _xf(0, 0.35, 0.1)))
	var plates := []
	for i in 6:
		for j in 11:
			plates.append(_xf(-10.0 + 4.0 * i, 0, 25.0 + 4.0 * j))
	_many(on, "fac_floor", plates)
	_block(Vector3(24, 1, 46), Vector3(0, -0.5, 44.5))
	_block(Vector3(1.2, 16, 44), Vector3(11.0, 8, 44.5))
	_block(Vector3(0.6, 16, 44), Vector3(-11.1, 8, 44.5))
	_block(Vector3(24, 1, 46), Vector3(0, 16.6, 44.5))
	pour.box("black", Vector3(23, 0.2, 45), Vector3(0, 16.0, 44.5))
	_cross_wall(pour, "gun_d", -11.2, 11.2, 13.2, 23.4, IN_X, 3.2, 3.2, IN_Y)
	pour.box("gun_d", Vector3(22.4, IN_Y, 0.3), Vector3(0, IN_Y * 0.5, 23.4))
	pour.put("fac_portal", _xf(IN_X, IN_Y, 23.5))
	_many(on, "fac_truss", [27.3, 34.3, 41.3, 48.3, 55.3].map(func(z: float) -> Transform3D: return _xf(0, 13.6, z + 0.2)))
	# You come out on a balcony. Under it comes the belt; the way in for those who do not walk is a slide.
	_many(on, "fac_deck", [_xf(0, 0, 25.4)])
	_many(on, "fac_slide", [_xf(0, 0, 25.4)])
	_many(on, "fac_steps", [_xf(9.4, 0, 27.4)])
	_many(on, "fac_rail", [-1.75, 1.75, 5.25].map(func(x: float) -> Transform3D: return _xf(x, IN_Y, 27.25, PI * 0.5)))
	_many(on, "fac_rail", [_xf(-3.4, IN_Y, 25.5)])
	pour.box("sun_d", Vector3(1.1, 0.09, 0.09), Vector3(7.55, IN_Y + 1.05, 27.25))
	_block(Vector3(14.6, 2.8, 4.0), Vector3(3.75, 1.4, 25.4))
	_block(Vector3(11.5, 2.0, 0.2), Vector3(2.3, 3.6, 27.3))
	_block(Vector3(0.2, 2.0, 4.0), Vector3(-3.5, 3.6, 25.4))
	_ramp(Vector3(2.7, 0.4, 5.73), Vector3(9.4, 1.4, 29.9), atan2(2.8, 5.0))
	_block(Vector3(0.2, 5.0, 5.2), Vector3(7.95, 2.0, 30.0))
	pour.put("fac_hood", _xf(0, 0, 65.2, PI, 0.85))
	# The belt.
	var belts := []
	var gutters := []
	var rails := []
	for i in 6:
		belts.append(Transform3D(Basis.from_scale(Vector3(0.8, 1, 1)), Vector3(0, 0, 30.0 + 7.0 * i if i < 5 else 61.4)))
	for i in 4:
		gutters.append(_xf(GUTTER_X, 0, 35.6 + 7.0 * i))
	gutters.append(_xf(GUTTER_X, 0, 62.0))
	# As far as the block under it goes: the first 7 m of that was a wall nopony saw.
	for i in range(-2, 9):
		rails.append(_xf(7.25, 0, 34.2 + 3.5 * i))
	_many(on, "fac_belt", belts)
	_many(on, "fac_gutter", gutters)
	_many(on, "fac_rail", rails)
	_block(Vector3(0.3, 1.6, 41), Vector3(7.25, 0.8, 45.5))
	var belt := MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(2.5, 38.4)
	belt.mesh = bm
	_belt_mat = _shade("belt", {})
	belt.material_override = _belt_mat
	belt.position = Vector3(0, 1.3, 45.2)
	# The shader counts from the first mouth.
	bm.center_offset = Vector3(0, 0, 19.2)
	belt.position.z = 26.6
	belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(belt)
	# The gutter's color: red out of the first press, all six by the last.
	var lanes := COLORS.duplicate()
	lanes.reverse()
	var pool := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.4, 33.4)
	pool.mesh = pm
	pool.material_override = _shade("color", {"kind": 0, "lanes": lanes, "lane_x": GUTTER_X - 1.2, "red_until": 37.0, "hue_from": 48.0, "glow": 1.15})
	pool.position = Vector3(GUTTER_X, 0.2, 48.7)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(pool)
	# THE FIVE.
	var stood := PRESS_Z.map(func(z: float) -> Transform3D: return _xf(0, PRESS_FOOT, z, 0.0, PRESS_S))
	_many(on, "fac_press", stood, "maroon", false, "Frame")
	# Their shadows come from a simple stand-in: the whole castings, six times over, cost half a million.
	_shade_only(_many(on, "fac_press_shade", stood, "", true, "Frame"))
	var ram_shade: Mesh = _parts("fac_press_shade")[1][1]
	_many(on, "fac_press", stood, "", false, "Beacon")
	for z in PRESS_Z:
		pour.box("gun_d", Vector3(6.9, PRESS_FOOT, 4.0), Vector3(0, PRESS_FOOT * 0.5, z))
	var ram_mesh: Mesh = null
	for p: Array in _parts("fac_press"):
		if p[0] == "Ram":
			ram_mesh = p[1]
	for i in 5:
		var z := PRESS_Z[i]
		var ram := MeshInstance3D.new()
		ram.name = "Ram%d" % i
		ram.mesh = ram_mesh
		ram.set_surface_override_material(0, GameProps.palette())
		on.add_child(ram)
		ram.scale = Vector3.ONE * PRESS_S
		ram.position = Vector3(0, FACE_UP, z)
		ram.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var below := MeshInstance3D.new()
		below.mesh = ram_shade
		below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		ram.add_child(below)
		_rams.append(ram)
		var chute := MeshInstance3D.new()
		var cm := PlaneMesh.new()
		cm.size = Vector2(3.5, 0.78)
		cm.subdivide_width = 1
		chute.mesh = cm
		var c: Color = [Color(0.42, 0.02, 0.06), Color(0.60, 0.03, 0.10), COLORS[1], COLORS[3], COLORS[5]][i]
		var mat := _shade("color", {"kind": 1, "color": c, "glow": 0.85 if i < 2 else 1.1})
		chute.material_override = mat
		chute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(chute)
		chute.position = Vector3(2.86, 0.68, z)
		chute.rotation.z = -atan2(0.8, 4.25)
		_chutes.append(mat)
		_steam.append([_puffs(on, Vector3(-1.5, 1.6, z), -1.0), _puffs(on, Vector3(2.35, 9.7, z), 0.35), _drops(on, Vector3(0, FACE_UP, z))])
		_block(Vector3(7.0, 8, 4.0), Vector3(0, 4, z))
	_block(Vector3(3.0, 1.6, 38), Vector3(0, 0.8, 46))
	# The tanks, and what is in them.
	var vats := []
	for i in 6:
		var where := _xf(-8.5, 0, 32.6 + 6.0 * i)
		vats.append(where)
		for p: Array in _parts("fac_vat"):
			if p[0] == "Liquid":
				var mi := MeshInstance3D.new()
				mi.mesh = p[1]
				mi.material_override = _shade("color", {"kind": 3, "color": COLORS[i], "glow": 1.0})
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.transform = where
				on.add_child(mi)
		_lamp(on, Vector3(-5.6, 3.0, 32.6 + 6.0 * i), COLORS[i], 6.0, 1.1)
	_many(on, "fac_vat", vats, "", false, "Frame")
	_many(on, "fac_vat", vats, "", false, "Glass")
	# The long window.
	for i in 6:
		var pane := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(6.3, 3.4)
		pane.mesh = q
		var m := _shade("window", {"shadows": load(TEX + "shadows.png"), "start": 7.0 * i})
		pane.material_override = m
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.transform = (right[i] as Transform3D) * _xf(0, 8.15, -0.3)
		on.add_child(pane)
		_window_mats.append(m)
		_lamp(on, Vector3(-9.4, 8.2, 27.3 + 7.0 * i), Color(1.0, 0.78, 0.42), 7.0, 0.9)
	# The workers' catwalk over your head, and their desks along the wall.
	var walk := []
	for i in 9:
		walk.append(_xf(10.0, 5.6, 36.1 + 3.5 * i, -PI * 0.5))
	_many(on, "fac_catwalk", walk)
	for z: float in [37.8, 51.8]:
		pour.put("fac_console", _xf(10.3, 0, z, -PI * 0.5))
		_block(Vector3(0.9, 1.4, 2.0), Vector3(10.3, 0.7, z))
	# The far wall: the rainbow.
	_many(on, "fac_end", [_xf(0, 0, 66.0)], "", false, "Wall")
	for p: Array in _parts("fac_end"):
		if (p[0] as String).begins_with("Pipe"):
			var i := int((p[0] as String).substr(4))
			var mi := MeshInstance3D.new()
			mi.mesh = p[1]
			mi.material_override = _shade("color", {"kind": 2, "color": COLORS[i], "glow": 1.1})
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(0, 0, 66.0)
			on.add_child(mi)
	pour.put("fac_portal", _xf(WALK_X, 0, 66.0))
	_block(Vector3(18.4, 16, 0.4), Vector3(-1.8, 8, 66.0))
	_block(Vector3(4, 12.8, 0.4), Vector3(WALK_X, 9.6, 66.0))
	_block(Vector3(0.5, 16, 0.4), Vector3(10.85, 8, 66.0))
	pour.stand(on, "Iron")
	# Jars on the belt after the last press.
	for i in 3:
		var jar := GameProps.make(&"color_jar")
		GameProps.tint(jar, COLORS[(i * 2 + 1) % 6], 0.7)
		jar.scale = Vector3.ONE * 1.7
		on.add_child(jar)
		_riders.append(jar)
	# Light: red from over the belt, cold from behind you, the pipes' own at the end.
	for z in PRESS_Z:
		_lamp(on, Vector3(0.0, 11.5, z - 3.0), Color(1.0, 0.20, 0.16), 9.0, 1.5)
		_lamp(on, Vector3(0.0, 2.6, z - 2.6), Color(1.0, 0.36, 0.28), 5.5, 0.65)
	for z: float in [33.0, 44.0, 55.0]:
		_lamp(on, Vector3(8.8, 4.6, z), Color(0.86, 0.90, 1.0), 8.0, 0.7)
	_lamp(on, Vector3(IN_X, 7.4, 26.0), Color(0.86, 0.90, 1.0), 9.0, 0.6)
	_lamp(on, Vector3(0, 9.0, 61.5), Color(1.0, 0.86, 0.70), 11.0, 1.0)
	var key := SpotLight3D.new()
	key.light_color = Color(1.0, 0.72, 0.62)
	key.light_energy = 2.4
	key.spot_range = 62.0
	key.spot_angle = 36.0
	key.spot_attenuation = 0.5
	key.shadow_enabled = true
	key.shadow_bias = 0.08
	_aim(on, key, Vector3(7.5, 12.8, 24.4), Vector3(-1.5, 2.0, 46.0))


func _puffs(on: Node3D, where: Vector3, side: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	# A jet that thins out, not a bunch of balloons: small, many, one after another.
	p.amount = 34
	p.lifetime = 1.15
	p.one_shot = true
	p.explosiveness = 0.5
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.1, 0.1, 1.3 if side < 0.0 else 0.12)
	m.direction = Vector3(side, 0.35, 0)
	m.spread = 24.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 4.6
	m.damping_min = 2.2
	m.damping_max = 3.0
	m.gravity = Vector3(0, 0.9, 0)
	m.scale_min = 0.35
	m.scale_max = 0.95
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(0.35, 1.0))
	c.add_point(Vector2(1, 0.05))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	p.process_material = m
	var ball := SphereMesh.new()
	ball.radius = 0.42
	ball.height = 0.84
	ball.radial_segments = 14
	ball.rings = 7
	p.draw_pass_1 = ball
	p.material_override = _steam_mat()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-8, -2, -4), Vector3(16, 8, 8))
	on.add_child(p)
	p.position = where
	return p


static var _steam_m: Material
static func _steam_mat() -> Material:
	if _steam_m == null:
		var m := StandardMaterial3D.new()
		m.resource_name = "steam"
		m.albedo_color = Color(0.66, 0.64, 0.72)
		_steam_m = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"flat"])
	return _steam_m


## What falls off the face as it goes back up.
func _drops(on: Node3D, where: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 9
	p.lifetime = 0.75
	p.one_shot = true
	p.explosiveness = 0.1
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(1.1, 0.02, 1.3)
	m.direction = Vector3.DOWN
	m.spread = 0.0
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.6
	m.scale_max = 1.3
	p.process_material = m
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.2
	ball.radial_segments = 8
	ball.rings = 5
	p.draw_pass_1 = ball
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(0.50, 0.02, 0.07)
	p.material_override = red
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)
	p.position = where
	return p


## Where a press's face is, `t` seconds after it last came down.
static func face_at(t: float) -> float:
	var whole := BEAT * PRESS_Z.size()
	t = fposmod(t, whole)
	var fall := 0.17
	if t < 1.15:
		# Down: it bites, and trembles there.
		return FACE_DOWN + 0.035 * absf(sin(t * 42.0)) * maxf(0.0, 1.0 - t * 2.2)
	if t < 5.3:
		var u := (t - 1.15) / 4.15
		return lerpf(FACE_DOWN, FACE_UP, u * u * (3.0 - 2.0 * u))
	if t < whole - fall:
		# Held, and just before it goes, a breath higher.
		return FACE_UP + 0.16 * smoothstep(whole - fall - 0.45, whole - fall - 0.1, t)
	var d := (t - whole + fall) / fall
	return lerpf(FACE_UP + 0.16, FACE_DOWN, d * d)


# --- 4. the jar room ------------------------------------------------------------------------------

func _build_jars(on: Node3D) -> void:
	var pour := Pour.new()
	var x0 := WALK_X - 4.5
	var x1 := WALK_X + 4.5
	# The dark step between: iron on one side, stars on the other.
	for s: float in [-1.0, 1.0]:
		pour.box("night_d", Vector3(0.3, 3.6, 1.8), Vector3(WALK_X + s * 1.95, 1.7, 67.0))
		_block(Vector3(0.4, 4, 2), Vector3(WALK_X + s * 1.9, 2, 67.0))
	pour.box("night_d", Vector3(4.2, 0.3, 1.8), Vector3(WALK_X, 3.5, 67.0))
	pour.box("gun_d", Vector3(4.2, 0.1, 2.2), Vector3(WALK_X, -0.05, 67.0))
	_cross_wall(pour, "night_d", x0 - 0.2, x1 + 0.2, 8.1, 68.0, WALK_X, 3.2, 3.2)
	for s: float in [-1.0, 1.0]:
		pour.box("gold", Vector3(0.12, 3.2, 0.1), Vector3(WALK_X + s * 1.62, 1.6, 68.2))
	pour.box("gold", Vector3(3.36, 0.12, 0.1), Vector3(WALK_X, 3.24, 68.2))
	var door := x0 + 1.1
	_cross_wall(pour, "night_d", x0 - 0.2, x1 + 0.2, 8.1, 84.1, door, 1.8, 3.0)
	pour.box("gold", Vector3(0.1, 3.0, 0.1), Vector3(door + 0.94, 1.5, 83.9))
	pour.box("gold", Vector3(1.98, 0.1, 0.1), Vector3(door, 3.04, 83.9))
	_block(Vector3(10, 1, 19), Vector3(WALK_X, -0.5, 76.0))
	_block(Vector3(0.6, 8, 16.4), Vector3(x0 + 0.2, 4, 76.0))
	_block(Vector3(0.6, 8, 16.4), Vector3(x1 - 0.2, 4, 76.0))
	_block(Vector3(10, 0.4, 17), Vector3(WALK_X, 7.7, 76.0))
	var shelves := []
	for i in 8:
		shelves.append(_xf(x0, 0, 69.1 + 2.0 * i, PI * 0.5))
		shelves.append(_xf(x1, 0, 69.1 + 2.0 * i, -PI * 0.5))
	for i in 3:
		shelves.append(_xf(x0 + 3.2 + 2.0 * i, 0, 83.95, PI))
	for s: float in [-1.0, 1.0]:
		shelves.append(_xf(WALK_X + s * 2.95, 0, 68.15))
	_many(on, "fac_shelf", shelves)
	_many(on, "fac_vault", [0, 1, 2, 3].map(func(i: int) -> Transform3D: return _xf(WALK_X, 0, 70.0 + 4.0 * i)))
	# Hundreds. The hue goes round once from the door to the far end.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots := []
	var tints := []
	var cards := []
	var which := []
	var n := 1
	for sh: Transform3D in shelves:
		for k in 9:
			for i in 5:
				var p := sh * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)).scaled(Vector3.ONE * 1.12), Vector3(-0.74 + 0.37 * i, 0.32 + 0.7 * k, 0.27))
				spots.append(p)
				var t := clampf((p.origin.z - 68.3) / 15.6 + rng.randf_range(-0.035, 0.035), 0.0, 1.0)
				tints.append(Color.from_hsv(fposmod(0.98 + t * 0.86, 1.0), rng.randf_range(0.80, 1.0), rng.randf_range(0.82, 1.0)))
				if k in [1, 2, 3] and n < 240:
					cards.append(p * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0.176)))
					which.append(n)
					n += 1
	for p: Array in _parts("fac_jar"):
		if p[0] == "Liquid":
			_near_jars.append(_scatter(on, p[1], spots, _shade("jar", {}), false, tints))
			# The same again under the floor, which lets them through.
			var under := spots.map(func(t: Transform3D) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(1, -1, 1)) * t.basis, Vector3(t.origin.x, -t.origin.y, t.origin.z)))
			_near_jars.append(_scatter(on, p[1], under, _shade("jar", {"mirror": 1.0}), false, tints))
			var far: Mesh = _parts("fac_jar_far")[1][1]
			_far_jars.append(_scatter(on, far, spots, _shade("jar", {}), false, tints))
			_far_jars.append(_scatter(on, far, under, _shade("jar", {"mirror": 1.0}), false, tints))
		else:
			_near_jars.append(_scatter(on, p[1], spots, _mat_for(p[3])))
	_far_jars.append(_scatter(on, _parts("fac_jar_far")[0][1], spots, _mat_for("m_pal")))
	_near_jars.append(_cards(on, Vector2(0.21, 0.079), cards, which))
	var floor_ := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(9.0, 16.0)
	floor_.mesh = fm
	floor_.material_override = _shade("floor", {})
	floor_.position = Vector3(WALK_X, 0, 76.1)
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(floor_)
	pour.box("black", Vector3(9.2, 0.1, 16.4), Vector3(WALK_X, -7.2, 76.0))
	# One jar by itself, with nothing in it and nothing on its card.
	pour.put("fac_plinth", _xf(WALK_X, 0, 80.4))
	_block(Vector3(0.9, 1.6, 0.9), Vector3(WALK_X, 0.8, 80.4))
	var alone := _xf(WALK_X, 1.14, 80.4, PI, 1.5)
	pour.put("fac_jar", alone, "", ["Liquid", "Glass"])
	for p: Array in _parts("fac_jar"):
		if p[0] == "Glass":
			_scatter(on, p[1], [alone], _shade("glass", {"strength": 2.2, "rim_to": 0.55, "body": 0.14}))
	_cards(on, Vector2(0.21, 0.079), [alone * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0.176))], [0])
	pour.stand(on, "Room")
	for i in 5:
		var t := (i + 0.5) / 5.0
		var c := Color.from_hsv(fposmod(0.98 + t * 0.86, 1.0), 0.62, 1.0)
		for s: float in [-1.0, 1.0]:
			_lamp(on, Vector3(WALK_X + s * 2.6, 2.6, 69.8 + 3.2 * i), c, 5.0, 0.5)
	_lamp(on, Vector3(WALK_X, 6.0, 76.0), Color(0.6, 0.6, 1.0), 12.0, 0.35)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.96, 0.86)
	spot.light_energy = 4.0
	spot.spot_range = 8.0
	spot.spot_angle = 11.0
	_aim(on, spot, Vector3(WALK_X, 7.4, 79.2), Vector3(WALK_X, 1.3, 80.4))


# --- 5. up the stairs, and the Mayor's office -------------------------------------------------------

func _build_office(on: Node3D) -> void:
	var pour := Pour.new()
	var panels := []
	# The stair hall: x 4.4 to 14, z 84.2 to 89, three panels high.
	for k in 3:
		var y := 4.2 * k - 0.2
		for i in 5:
			var x := 5.3 + 1.96 * i
			panels.append(Transform3D(Basis(Vector3.UP, PI).scaled_local(Vector3(0.891, 1, 1)), Vector3(x, y, 89.0)))
			if k == 1 or i > 0:
				panels.append(Transform3D(Basis.from_scale(Vector3(0.891, 1, 1)), Vector3(x, y, 84.36)))
		for i in 2:
			for s: Array in [[4.35, PI * 0.5], [14.1, -PI * 0.5]]:
				panels.append(Transform3D(Basis(Vector3.UP, s[1]).scaled_local(Vector3(1.1, 1, 1)), Vector3(s[0], y, 85.4 + 2.42 * i)))
	# Under the upper flight is nothing: a wall there, so running in you meet it and turn to the stairs.
	for k in 2:
		panels.append(Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled_local(Vector3(1.1, 0.9, 1)), Vector3(6.2, 3.78 * k - 0.1, 87.8)))
	_block(Vector3(0.3, 7.4, 2.5), Vector3(6.35, 3.7, 87.8))
	pour.box("wood", Vector3(9.9, 0.1, 4.9), Vector3(9.2, -0.06, 86.6))
	pour.box("cream", Vector3(9.9, 0.2, 4.9), Vector3(9.2, 12.5, 86.6))
	_block(Vector3(11, 1, 6), Vector3(9.2, -0.5, 86.8))
	_block(Vector3(11, 0.4, 6), Vector3(9.2, 12.8, 86.8))
	_block(Vector3(11, 13, 0.4), Vector3(9.2, 6.4, 89.1))
	_block(Vector3(0.4, 13, 6), Vector3(4.2, 6.4, 87.0))
	_block(Vector3(0.4, 13, 6), Vector3(14.2, 6.4, 87.0))
	_block(Vector3(7.7, 13, 0.3), Vector3(10.4, 6.4, 84.1))
	_block(Vector3(2.4, 5.1, 0.3), Vector3(5.4, 5.6, 84.1))
	pour.put("fac_stairs", _xf(6.1, 0, 85.35))
	pour.put("fac_stairs", _xf(12.1, 4.1, 87.85, PI))
	var slope := atan2(4.1, 6.0)
	_block(Vector3(7.27, 0.4, 2.3), Vector3(9.1 + 0.2 * sin(slope), 2.05 - 0.2 * cos(slope), 85.35), slope)
	_block(Vector3(7.27, 0.4, 2.3), Vector3(9.1 - 0.2 * sin(slope), 6.15 - 0.2 * cos(slope), 87.85), -slope)
	pour.box("mahog", Vector3(2.0, 0.2, 4.7), Vector3(13.1, 4.0, 86.6))
	_block(Vector3(2.0, 0.4, 4.9), Vector3(13.1, 3.9, 86.6))
	# (It stops where the passage floor begins: they lay in each other, and flickered. Owner 2026-12-24.)
	pour.box("mahog", Vector3(1.8, 0.2, 4.45), Vector3(5.2, OFFICE_Y - 0.1, 86.725))
	_block(Vector3(1.8, 0.4, 4.9), Vector3(5.2, OFFICE_Y - 0.2, 86.6))
	# The wall between the flights, so nopony falls: and a rail on the top landing.
	_guard(Vector3(6.0, 5.4, 0.12), Vector3(9.1, 2.7, 86.5))
	_guard(Vector3(0.12, 1.4, 2.3), Vector3(6.1, OFFICE_Y + 0.7, 85.35))
	_guard(Vector3(6.0, 6.0, 0.12), Vector3(9.1, 7.4, 86.6))
	for z: float in [84.5, 85.4, 86.4]:
		pour.box("white", Vector3(0.09, 1.0, 0.09), Vector3(6.05, OFFICE_Y + 0.5, z))
	pour.box("mahog", Vector3(0.14, 0.12, 2.3), Vector3(6.05, OFFICE_Y + 1.02, 85.4))
	# The passage: her awards.
	for i in 4:
		for s: Array in [[4.0, PI * 0.5], [6.6, -PI * 0.5]]:
			panels.append(Transform3D(Basis(Vector3.UP, s[1]).scaled_local(Vector3(0.93, 1, 1)), Vector3(s[0], OFFICE_Y, 77.05 + 2.04 * i)))
	pour.box("mahog_d", Vector3(2.7, 0.2, 8.6), Vector3(5.3, OFFICE_Y - 0.1, 80.2))
	pour.box("maroon", Vector3(1.3, 0.04, 8.4), Vector3(5.3, OFFICE_Y + 0.01, 80.2))
	pour.box("cream", Vector3(2.7, 0.2, 8.6), Vector3(5.3, OFFICE_Y + 4.25, 80.2))
	# Where the passage's wall ends the stair hall's begins 0.35 m farther in, and the sky stood between them (2026-12-25).
	pour.box("pine", Vector3(0.5, 4.4, 0.1), Vector3(4.15, OFFICE_Y + 2.0, 84.24))
	# A wall right by the lens thins out to see her by. Behind it is plaster, not the sky over the sea.
	pour.box("pine", Vector3(14.0, 16.0, 0.1), Vector3(9.2, 7.8, 90.5))
	pour.box("pine", Vector3(0.1, 16.0, 6.2), Vector3(2.6, 7.8, 87.5))
	pour.box("pine", Vector3(0.1, 16.0, 6.2), Vector3(15.7, 7.8, 87.5))
	for x: float in [2.6, 8.0]:
		pour.box("pine", Vector3(0.1, 7.6, 8.0), Vector3(x, OFFICE_Y + 3.4, 80.3))
	_block(Vector3(2.8, 0.5, 8.8), Vector3(5.3, OFFICE_Y - 0.25, 80.0))
	_block(Vector3(2.8, 0.5, 8.8), Vector3(5.3, OFFICE_Y + 4.4, 80.0))
	for s: float in [3.85, 6.75]:
		_block(Vector3(0.3, 4.4, 8.4), Vector3(s, OFFICE_Y + 2.1, 80.2))
	var cards := []
	var which := []
	for i in 7:
		var s := -1.0 if i % 2 else 1.0
		var where := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(5.3 + s * 1.27, OFFICE_Y + 2.35, 82.9 - 0.95 * i))
		pour.put("fac_plaque", where)
		cards.append(where * Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0.076)))
		which.append(240 + i)
	# The office: x -6.6 to 6.6, z 66.4 to 76.
	for i in 4:
		for s: Array in [[-6.6, PI * 0.5], [6.6, -PI * 0.5]]:
			panels.append(Transform3D(Basis(Vector3.UP, s[1]).scaled_local(Vector3(1.09, 1, 1)), Vector3(s[0], OFFICE_Y, 67.6 + 2.4 * i)))
	for i in 5:
		panels.append(Transform3D(Basis(Vector3.UP, PI).scaled_local(Vector3(0.963, 1, 1)), Vector3(-5.54 + 2.12 * i, OFFICE_Y, 76.0)))
	for s: float in [-1.0, 1.0]:
		panels.append(Transform3D(Basis.from_scale(Vector3(1.455, 1, 1)), Vector3(s * 5.0, OFFICE_Y, 66.4)))
		_block(Vector3(3.2, 4.4, 0.4), Vector3(s * 5.0, OFFICE_Y + 2.1, 66.3))
	pour.box("pine", Vector3(2.6, 1.2, 0.12), Vector3(5.3, OFFICE_Y + 3.6, 76.05))
	pour.box("mahog", Vector3(6.8, 0.7, 0.2), Vector3(0, OFFICE_Y + 0.35, 66.35))
	pour.box("gold", Vector3(7.0, 0.07, 0.42), Vector3(0, OFFICE_Y + 0.72, 66.42))
	pour.box("pine", Vector3(6.8, 0.8, 0.2), Vector3(0, OFFICE_Y + 3.8, 66.35))
	pour.box("mahog", Vector3(7.2, 0.2, 0.36), Vector3(0, OFFICE_Y + 3.46, 66.42))
	for s: float in [-3.45, 3.45]:
		pour.box("mahog", Vector3(0.2, 2.8, 0.36), Vector3(s, OFFICE_Y + 2.1, 66.42))
	for s: float in [-1.15, 1.15]:
		pour.box("mahog", Vector3(0.09, 2.7, 0.12), Vector3(s, OFFICE_Y + 2.1, 66.3))
	_many(on, "fac_panel", panels)
	_block(Vector3(6.8, 4.4, 0.3), Vector3(0, OFFICE_Y + 2.1, 66.2))
	pour.box("mahog_d", Vector3(13.4, 0.2, 9.8), Vector3(0, OFFICE_Y - 0.1, 71.2))
	for i in 11:
		pour.box("wood_d", Vector3(1.17, 0.02, 9.7), Vector3(-6.0 + 1.2 * i, OFFICE_Y, 71.2))
	pour.box("cream", Vector3(13.4, 0.2, 9.8), Vector3(0, OFFICE_Y + 4.3, 71.2))
	_block(Vector3(13.6, 0.5, 10), Vector3(0, OFFICE_Y - 0.25, 71.2))
	_block(Vector3(13.6, 0.5, 10), Vector3(0, OFFICE_Y + 4.5, 71.2))
	for s: float in [-6.75, 6.75]:
		_block(Vector3(0.4, 4.4, 9.8), Vector3(s, OFFICE_Y + 2.1, 71.2))
	_block(Vector3(10.8, 4.4, 0.4), Vector3(-1.4, OFFICE_Y + 2.1, 76.1))
	for i in 4:
		pour.box("mahog", Vector3(13.3, 0.24, 0.26), Vector3(0, OFFICE_Y + 4.12, 67.6 + 2.45 * i))
	pour.put("fac_chand", _xf(0, OFFICE_Y + 2.95, 71.27))
	pour.put("fac_rug", _xf(0, OFFICE_Y + 0.01, 70.6, PI))
	# Her desk stands so that she has the window at her shoulder and the door in her eye.
	pour.put("fac_desk", _xf(-3.6, OFFICE_Y, 71.6, PI * 0.5))
	_block(Vector3(1.4, 1.2, 3.0), Vector3(-3.6, OFFICE_Y + 0.6, 71.6))
	pour.put("fac_throne", _xf(-5.1, OFFICE_Y, 71.6, PI * 0.5))
	_block(Vector3(1.1, 2.4, 1.1), Vector3(-5.2, OFFICE_Y + 1.2, 71.6))
	# Tea, by the window, for two.
	pour.put("tea_table", _xf(1.4, OFFICE_Y, 68.9, 0.0, 0.9), "", [])
	pour.put("tea_chair", _xf(0.0, OFFICE_Y, 68.6, 1.3, 1.5), "")
	pour.put("tea_chair", _xf(2.8, OFFICE_Y, 68.5, -1.2, 1.5), "")
	_block(Vector3(1.6, 0.9, 1.6), Vector3(1.4, OFFICE_Y + 0.45, 68.9))
	pour.put("fac_teaset", _xf(-3.5, OFFICE_Y + 0.97, 72.55, PI * 0.5, 0.85))
	for i in 5:
		var where := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-6.52, OFFICE_Y + (2.55 if i % 2 else 2.2), 68.6 + 1.05 * i))
		if i == 3:
			where.origin.y += 0.5
		pour.put("fac_plaque", where)
		cards.append(where * Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0.076)))
		which.append(240 + (i + 3) % 7)
	# A sideboard of cups against the back wall.
	pour.box("mahog", Vector3(3.6, 0.12, 0.6), Vector3(-1.6, OFFICE_Y + 0.98, 75.6))
	pour.box("mahog_d", Vector3(3.4, 0.92, 0.5), Vector3(-1.6, OFFICE_Y + 0.46, 75.65))
	_block(Vector3(3.6, 1.1, 0.7), Vector3(-1.6, OFFICE_Y + 0.55, 75.6))
	for i in 5:
		pour.put("fac_cup", _xf(-3.0 + 0.7 * i, OFFICE_Y + 1.04, 75.6, PI, [0.8, 1.0, 1.35, 1.0, 0.8][i]))
	_cards(on, Vector2(0.42, 0.13), cards, which)
	# Her favorites, on their own shelves where the desk can see them.
	var cases := []
	var own := []
	var tints := []
	for i in 3:
		var case := _xf(6.5, OFFICE_Y, 69.9 + 1.2 * i, -PI * 0.5, 0.58)
		cases.append(case)
		for k in 9:
			for j in 5:
				own.append(case * _xf(-0.74 + 0.37 * j, 0.32 + 0.7 * k, 0.27))
				tints.append(Color.from_hsv(fposmod(0.98 + (8 - k) * 0.1, 1.0), 0.88, 0.95))
	_many(on, "fac_case", cases)
	_block(Vector3(0.6, 4, 3.7), Vector3(6.4, OFFICE_Y + 2, 71.1))
	for p: Array in _parts("fac_jar"):
		_scatter(on, p[1], own, _shade("jar", {}) if p[0] == "Liquid" else _mat_for(p[3]), false, tints if p[0] == "Liquid" else [])
	pour.stand(on, "Office")
	# One jar on the desk, the best one.
	var jar := GameProps.make(&"color_jar")
	GameProps.tint(jar, Color(1.0, 0.93, 0.45), 0.8)
	on.add_child(jar)
	jar.position = Vector3(-3.4, OFFICE_Y + 0.97, 70.7)
	jar.rotation.y = PI * 0.5
	for p: Array in [[Vector3(0, 11.2, 72.6), 9.0, 1.0], [Vector3(-4.6, 10.6, 70.4), 5.5, 0.7], [Vector3(5.3, 11.0, 81.5), 5.5, 0.8],
			[Vector3(5.3, 11.0, 77.5), 5.0, 0.7], [Vector3(9.2, 11.4, 86.6), 9.0, 0.9], [Vector3(7.0, 3.2, 87.6), 8.0, 1.1]]:
		_lamp(on, p[0], Color(1.0, 0.86, 0.62), p[1], p[2])
	# What comes up through the window.
	_lamp(on, Vector3(0, 9.6, 67.0), Color(1.0, 0.35, 0.28), 4.0, 0.5)


# --- the beat ---------------------------------------------------------------------------------------

## Are the strips really there to hide what is behind them? A scene may have folded their mesh away
## (StageActor.clear_view), and then the room behind must be drawn, or you see the sky.
func _flap_hangs() -> bool:
	if not _flap.visible:
		return false
	for g: GeometryInstance3D in _flap.find_children("*", "GeometryInstance3D", true, false):
		if not g.visible:
			return false
	return true


func _process(delta: float) -> void:
	if not inside or player == null:
		return
	var p := player.global_position - ORIGIN
	_breathe(1.0 - exp(-delta * 3.0))
	var here := room_at(p)
	# Only what can be seen from here is drawn.
	(_rooms["hall"] as Node3D).visible = here in ["hall", "coats"]
	(_rooms["office"] as Node3D).visible = here == "office" or p.z > 30.0
	_t += delta * hurry
	var off := Vector2(p.x - IN_X, p.z - 22.5)
	var cam := get_viewport().get_camera_3d()
	# The strips hang shut between the coats and the hall: neither is drawn from the other's side, until
	# they are pushed or the camera is in the doorway.
	var eye := to_local(cam.global_position) if cam != null else p
	var open := absf(_flap.rotation.x) > 0.02 or absf(eye.z - 22.5) < 1.2 or not _flap_hangs() \
			or off.length() < 1.8 and p.y > 1.5
	(_rooms["coats"] as Node3D).visible = here != "office" and p.z < 84.0 and (eye.z < 23.5 or open)
	(_rooms["press"] as Node3D).visible = p.z < 84.0 and (eye.z > 21.5 or open)
	(_rooms["jars"] as Node3D).visible = here in ["press", "jars"] or p.z > 83.0 and eye.y < 6.6
	for g in _near_jars:
		g.visible = eye.z > 57.0
	for g in _far_jars:
		g.visible = eye.z <= 57.0
	# When she is through and the camera is not yet, the strips would hang right before the lens.
	_flap.visible = cam == null or p.z < 23.2 or eye.z > 22.9
	if aside:
		_flap.visible = false
		for id: String in _rooms:
			(_rooms[id] as Node3D).visible = false
	# The strips are pushed the way she is going, and fall back behind her.
	var push := (1.0 - smoothstep(0.5, 1.7, off.length())) if p.y > 1.5 else 0.0
	var going := signf(player.velocity.z) if absf(player.velocity.z) > 0.3 else signf(_flap.rotation.x + 0.001) * -1.0
	_flap.rotation.x = lerpf(_flap.rotation.x, -1.35 * push * going, 1.0 - exp(-delta * (9.0 if push > 0.1 else 3.5)))
	var hall := p.z > 6.0 and p.z < 90.0
	var beat := int(_t / BEAT)
	var into := _t - beat * BEAT
	# One step a beat, after the blow has settled.
	var moved := belt_now()
	_belt_mat.set_shader_parameter(&"moved", moved)
	for m in _window_mats:
		m.set_shader_parameter(&"moved", moved * 0.55)
		m.set_shader_parameter(&"hop", absf(sin(clampf((into - 0.35) / 0.85, 0.0, 1.0) * TAU)))
	for i in _riders.size():
		var z := 61.6 + fposmod(moved + 1.4 * i, 4.2)
		_riders[i].position = Vector3(0, 1.31, z)
	for i in _rams.size():
		var y := face_at(_t - order[i] * BEAT) if stuck[i] < 0.0 else stuck[i]
		_rams[i].position.y = y
		(_steam[i][2] as Node3D).position.y = y
		_chutes[i].set_shader_parameter(&"gush", maxf(0.0, 1.0 - fposmod(_t - order[i] * BEAT, BEAT * 5.0) / 1.4))
	# From the pens it comes through a wall, as it does in the coat room.
	var ear := "coats" if aside else here
	if beat != _last_beat:
		_last_beat = beat
		var down := order.find(beat % 5)
		_slam(down, p, hall)
		if stuck[down] < 0.0:
			_sound.call("slam", down, ear)
	# One lets go of the belt 1.15 s after it bit.
	if into > 1.15 and _lifted != beat:
		_lifted = beat
		var up := order.find(beat % 5)
		if stuck[up] < 0.0:
			_sound.call("lift", up, ear)
	var u := clampf((into - 0.35) / 0.85, 0.0, 1.0)
	_sound.call("tick", delta, ear, p, 4.0 * u * (1.0 - u))


## THE BELT CAN BE STOPPED (owner 2026-12-24: "skid on conveyor bad"): while somepony stands on it and is not to go
## anywhere, and it goes on from where it stood.
var _belt_held := INF
var _belt_off := 0.0
func belt_now() -> float:
	return _belt_held if _belt_held != INF else belt_at(_t) - _belt_off


func hold_belt(on: bool) -> void:
	if on and _belt_held == INF:
		_belt_held = belt_now()
	elif not on and _belt_held != INF:
		_belt_off = belt_at(_t) - _belt_held
		_belt_held = INF


## The next beat starts now, with the belt where it is.
func on_the_beat() -> void:
	var was := belt_now()
	_t = (floorf(_t / BEAT) + 1.0) * BEAT
	_last_beat = int(_t / BEAT + 0.001)
	_belt_off = belt_at(_t) - was
	if _belt_held != INF:
		_belt_held = was


## How far the belt has come: one step a beat, after the blow has settled.
static func belt_at(t: float) -> float:
	var beat := floorf(t / BEAT)
	return (beat + smoothstep(0.35, 1.2, t - beat * BEAT)) * 1.4


func _slam(i: int, p: Vector3, heard: bool) -> void:
	if stuck[i] >= 0.0:
		return
	for k in 2:
		(_steam[i][k] as GPUParticles3D).restart()
	# The one that bit last beat is on its way up.
	(_steam[order.find((order[i] + 4) % 5)][2] as GPUParticles3D).restart()
	slammed.emit(i)
	if not heard:
		return
	var where := Vector3(0, 2, PRESS_Z[i])
	var rig: Node = ranch.get("_rig")
	var near := 1.0 - clampf(p.distance_to(where) / 26.0, 0.0, 1.0)
	if rig != null and rig.has_method("add_trauma") and near > 0.0 and p.y < 6.0:
		rig.call("add_trauma", 0.24 * near * near)


## The air of the room she is in, a little at a time.
func _breathe(k: float) -> void:
	var want: Dictionary = AIR[room_at(player.global_position - ORIGIN)]
	if _air.is_empty():
		_air = want.duplicate()
	else:
		var gap := 0.0
		for key: String in want:
			var was: Variant = _air[key]
			_air[key] = lerp(was, want[key], k)
			gap += absf(float(_air[key].r - was.r)) if was is Color else absf(float(_air[key]) - float(was))
		if gap < 0.0005:
			return
	(ranch.get("sky_rig") as Node).call("set_room_air", _air)
