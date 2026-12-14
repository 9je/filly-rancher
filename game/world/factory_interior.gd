class_name FactoryInterior
extends Node3D
## THE RAINBOW FACTORY, INSIDE (STORY.md, "The Reveal" and both climaxes). Built at load
## from the Blender kit in game/assets/models/fx_*.glb (tools/blender_props/build_props.py),
## as a straight run of rooms along -Z so a walk through it is a walk down the story:
##
##   0 landing     where the cloud-lift sets you down          dread 0.00
##   1 welcome     posters, columns, the Chairmare's welcome    dread 0.05
##   2 classroom   an "Academy" classroom painted on a wall     dread 0.12
##   3 giftshop    Rainbow Dye, every shade a name              dread 0.20
##   4 walkway     grey metal, a catwalk over a patrolled floor dread 0.45
##   5 gallery     the long window over the processing floor    dread 0.80
##   6 holding     long-term holding: stalls, tags              dread 0.85
##   7 control     the lever                                    dread 0.90
##
## Each room is ROOM_SIZE square with walls on its sides and an arch into the next. Each has
## an Area3D (`Rooms/<name>/Trigger`) that emits Events.area_entered(&"factory_<name>") and
## a set of named markers its scripts use (Marker3D under `Rooms/<name>/Markers`). The
## scripts that run the tour, the stealth and the window are game/world/factory_*.gd.

const KIT := "res://assets/models/"
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const ROOM_SIZE := 12.0
const TILE := 4.0

const ROOMS: Array[Dictionary] = [
	{"name": &"landing", "dread": 0.0, "metal": false, "light": Color(1.0, 0.95, 0.85)},
	{"name": &"welcome", "dread": 0.05, "metal": false, "light": Color(1.0, 0.94, 0.86)},
	{"name": &"classroom", "dread": 0.12, "metal": false, "light": Color(0.98, 0.95, 0.9)},
	{"name": &"giftshop", "dread": 0.2, "metal": false, "light": Color(0.96, 0.94, 0.92)},
	{"name": &"walkway", "dread": 0.45, "metal": true, "light": Color(0.78, 0.84, 0.92)},
	{"name": &"gallery", "dread": 0.8, "metal": true, "light": Color(0.66, 0.72, 0.8)},
	{"name": &"holding", "dread": 0.85, "metal": true, "light": Color(0.62, 0.66, 0.74)},
	{"name": &"control", "dread": 0.9, "metal": true, "light": Color(0.7, 0.66, 0.72)},
]

var rooms: Dictionary = {}
## THE DYE SHELF (OVERHAUL M4, Act Two's planted clue paid off): the ponies this save
## delivered, newest first, as {name, coat}. Each is a jar of Rainbow Dye in her coat colour,
## labelled with her name. Set before build(); empty gives the catalogue's own shade names.
var dye_shades: Array[Dictionary] = []
const DYE_SHELF_MAX := 12
## How many the counter shows: the latest six, so their names can be read.
const DYE_COUNTER_MAX := 6
var _cache: Dictionary = {}

## THE WALL BETWEEN THE LENS AND HER STEPS ASIDE (pre-review 2026-11-21, item 2: at every
## arch the camera was still in the last room and the arch's wall filled half the screen).
## One entry per wall that splits the corridor: its plane's z in this node's space and the
## kit tiles that draw it. cutaway() turns a wall's tiles to shadow-only while the lens and
## the player stand on opposite sides of it, so the room ahead is seen and the light in it
## does not change.
var _dividers: Array[Dictionary] = []
var _cut: Dictionary = {}


func _ready() -> void:
	build()


func build() -> void:
	var root := Node3D.new()
	root.name = "Rooms"
	add_child(root)
	for i in range(ROOMS.size()):
		var spec: Dictionary = ROOMS[i]
		var room := Node3D.new()
		room.name = String(spec.name)
		room.position = Vector3(0, 0, -i * ROOM_SIZE)
		root.add_child(room)
		rooms[spec.name] = room
		_floor(room, spec)
		_walls(room, spec, i)
		_ceiling(room, spec)
		_light(room, spec)
		_trigger(room, spec)
		var markers := Node3D.new()
		markers.name = "Markers"
		room.add_child(markers)
		_dress(room, spec, markers)


## Called every frame with the lens and the player in world space (factory_run.gd).
func cutaway(lens: Vector3, subject: Vector3) -> void:
	var a := to_local(lens)
	var b := to_local(subject)
	var half := ROOM_SIZE * 0.5
	for i in _dividers.size():
		var d: Dictionary = _dividers[i]
		var z: float = d["z"]
		var cut := absf(a.x) < half + 0.5 and (a.z - z) * (b.z - z) < 0.0
		if bool(_cut.get(i, false)) == cut:
			continue
		_cut[i] = cut
		for tile: Node3D in d["tiles"]:
			for m: GeometryInstance3D in tile.find_children("*", "GeometryInstance3D", true, false):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cut \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Whether divider `i` is cut away right now (for tests).
func is_cut(i: int) -> bool:
	return bool(_cut.get(i, false))


func divider_count() -> int:
	return _dividers.size()


## Where room `name` starts (its entry edge centre), in this node's space.
func room_origin(name: StringName) -> Vector3:
	var r: Node3D = rooms.get(name)
	return r.position + Vector3(0, 0, ROOM_SIZE * 0.5) if r != null else Vector3.ZERO


func marker(room_name: StringName, marker_name: String) -> Marker3D:
	var r: Node3D = rooms.get(room_name)
	return r.get_node_or_null("Markers/" + marker_name) as Marker3D if r != null else null


static func dread_of(room_name: StringName) -> float:
	for spec in ROOMS:
		if spec.name == room_name:
			return float(spec.dread)
	return 0.0


# --- building --------------------------------------------------------------------------

func _piece(file: String, parent: Node3D, at: Vector3, yaw_deg: float = 0.0, s: float = 1.0) -> Node3D:
	var path := KIT + file + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = _cache.get(path)
	if scene == null:
		scene = load(path)
		_cache[path] = scene
	var inst: Node3D = scene.instantiate()
	inst.position = at
	inst.rotation.y = deg_to_rad(yaw_deg)
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	ToonStylerScript.style(inst, &"building")
	if file in SOLID_PIECES:
		make_solid(inst)
	return inst


## Paint `design` onto a poster piece (item 8; world/factory_poster.gd).
func _poster(piece: Node3D, design: int) -> void:
	if piece == null:
		return
	var p: Node3D = (load("res://world/factory_poster.gd") as GDScript).new()
	p.set("design", design)
	piece.add_child(p)


## THE FURNITURE IS SOLID (playtest 2026-11-10 item 13: "i can walk through almost all props
## up here"). Pieces a pony stands beside, not under or on: one box over their meshes.
const SOLID_PIECES := ["fx_canisters", "fx_column", "fx_console", "fx_counter", "fx_crates",
	"fx_planter", "fx_stall", "fx_tank", "fx_lever", "fx_window_wall", "fx_ring"]


## A StaticBody3D with one box fitted to every mesh under `inst`, in its own space (so its
## scale carries over), on the props layer.
static func make_solid(inst: Node3D) -> void:
	var box := AABB()
	var first := true
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		# Its transform in `inst`'s space, walked up the parents (the tree may not be live yet).
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != inst:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.length() < 0.05:
		return
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	col.position = box.get_center()
	body.add_child(col)
	inst.add_child(body)


func _floor(room: Node3D, spec: Dictionary) -> void:
	var file := "fx_floor_grate" if spec.metal else "fx_floor"
	var half := ROOM_SIZE * 0.5 - TILE * 0.5
	for x in [-half, 0.0, half]:
		for z in [-half, 0.0, half]:
			_tint(_piece(file, room, Vector3(x, 0, z)), spec.name, FLOOR_TINT)
	# A base slab under the tiles, so a bevelled seam shows floor, never what is beneath.
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(ROOM_SIZE, 0.1, ROOM_SIZE)
	slab.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.58, 0.64) if spec.metal else Color(0.93, 0.88, 0.8)
	slab.material_override = sm
	slab.position = Vector3(0, -0.12, 0)
	room.add_child(slab)
	ToonStylerScript.style(slab, &"flat", {})
	var body := StaticBody3D.new()
	# What her hooves sound like on it (player.gd SURFACE_META): grating rings, tile clacks.
	body.set_meta(&"step_surface", &"hoof_metal" if spec.metal else &"hoof_stone")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(ROOM_SIZE, 0.2, ROOM_SIZE)
	shape.shape = box
	shape.position = Vector3(0, -0.1, 0)
	body.add_child(shape)
	room.add_child(body)


## THE PUBLIC ROOMS HAVE COLOUR (playtest 2026-11-10 item 19: "almost all flat white and grey
## -- no colour or rainbow anywhere in the Rainbow Factory"). Each party room's pale wall
## surfaces take a pastel of its own; the metal rooms behind the staff door stay grey, which
## is the point of them.
const WALL_TINT := {
	&"landing": Color(0.62, 0.78, 1.0),
	&"welcome": Color(1.0, 0.62, 0.78),
	&"classroom": Color(0.6, 0.9, 0.72),
	&"giftshop": Color(1.0, 0.84, 0.5),
	# THE BACK OF THE HOUSE GOES DARK (pre-review 2026-11-21 item 1: "one pale value from wall
	# to floor"). Steel, not milk: the metal rooms read as the other side of the same building.
	&"walkway": Color(0.56, 0.6, 0.72),
	&"gallery": Color(0.5, 0.54, 0.66),
	&"holding": Color(0.48, 0.5, 0.62),
	&"control": Color(0.54, 0.5, 0.62),
}

## Floors take a colour of their own instead of white tile (same item): candy in the party
## rooms, dark grate behind.
const FLOOR_TINT := {
	&"landing": Color(0.84, 0.8, 1.0),
	&"welcome": Color(1.0, 0.82, 0.9),
	&"classroom": Color(0.82, 0.96, 0.88),
	&"giftshop": Color(1.0, 0.9, 0.76),
	&"walkway": Color(0.46, 0.48, 0.56),
	&"gallery": Color(0.42, 0.44, 0.52),
	&"holding": Color(0.4, 0.42, 0.5),
	&"control": Color(0.44, 0.42, 0.5),
}


func _tint(piece: Node3D, room_name: StringName, table: Dictionary = WALL_TINT) -> void:
	if piece == null or not table.has(room_name):
		return
	var tint: Color = table[room_name]
	for m in piece.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as ShaderMaterial
			if mat == null:
				continue
			var a = mat.get_shader_parameter(&"albedo")
			if not (a is Color) or (a as Color).get_luminance() < 0.6:
				continue
			var mine := mat.duplicate() as ShaderMaterial
			mine.set_shader_parameter(&"albedo", (a as Color) * tint)
			mi.set_surface_override_material(i, mine)


func _walls(room: Node3D, spec: Dictionary, index: int) -> void:
	var wall := "fx_wall_metal" if spec.metal else "fx_wall"
	var half := ROOM_SIZE * 0.5
	var rn: StringName = spec.name
	for k in [-1, 0, 1]:
		var along := float(k) * TILE
		# Side walls face inward (east wall faces -X, west wall faces +X).
		_tint(_piece(wall, room, Vector3(-half, 0, along), 90.0), rn)
		# The gallery's east wall is the window onto the processing floor beside it.
		_tint(_piece("fx_window_wall" if spec.name == &"gallery" else wall, room, Vector3(half, 0, along), -90.0), rn)
	# The far wall: an arch into the next room, solid walls either side; the last room ends.
	var last := index == ROOMS.size() - 1
	var far: Array[Node3D] = []
	for k in [-1, 0, 1]:
		var file := wall
		if k == 0 and not last:
			file = "fx_arch"
		var tile := _piece(file, room, Vector3(float(k) * TILE, 0, -half), 0.0)
		_tint(tile, rn)
		if tile != null:
			far.append(tile)
	_dividers.append({"z": room.position.z - half, "tiles": far})
	if index == 0:
		var back: Array[Node3D] = []
		for k in [-1, 1]:
			var tile := _piece(wall, room, Vector3(float(k) * TILE, 0, half), 180.0)
			_tint(tile, rn)
			if tile != null:
				back.append(tile)
		_dividers.append({"z": room.position.z + half, "tiles": back})
	_collide_walls(room, index)


func _collide_walls(room: Node3D, index: int) -> void:
	var half := ROOM_SIZE * 0.5
	var body := StaticBody3D.new()
	room.add_child(body)
	for side in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.4, 6.0, ROOM_SIZE)
		shape.shape = b
		shape.position = Vector3(side * half, 3.0, 0)
		body.add_child(shape)
	# Far wall with a 2.2 m gap in the middle (the arch), except the last room.
	var last := index == ROOMS.size() - 1
	for seg in ([[-3.55, 4.9], [3.55, 4.9]] if not last else [[0.0, ROOM_SIZE]]):
		var shape2 := CollisionShape3D.new()
		var b2 := BoxShape3D.new()
		b2.size = Vector3(float(seg[1]), 6.0, 0.4)
		shape2.shape = b2
		shape2.position = Vector3(float(seg[0]), 3.0, -half)
		body.add_child(shape2)


func _ceiling(room: Node3D, spec: Dictionary) -> void:
	var half := ROOM_SIZE * 0.5 - TILE * 0.5
	for x in [-half, 0.0, half]:
		for z in [-half, 0.0, half]:
			var file := "fx_ceiling_metal" if spec.metal else ("fx_skylight" if x == 0.0 and z == 0.0 else "fx_ceiling")
			_piece(file, room, Vector3(x, 0, z))
	if not spec.metal:
		# THE PUBLIC ROOMS ARE CHEERFUL. A rainbow runner down the middle, banners on the
		# walls, cloud topiaries in the corners: the tour should feel like a birthday party,
		# so the grey metal behind the service door lands.
		for z in [-4.0, 0.0, 4.0]:
			_piece("fx_runner", room, Vector3(0, 0.01, z))
		for z in [-3.5, 3.5]:
			_piece("fx_banner", room, Vector3(-ROOM_SIZE * 0.5 + 0.5, 5.6, z), 90.0)
			_piece("fx_banner", room, Vector3(ROOM_SIZE * 0.5 - 0.5, 5.6, z), -90.0)
		for c in [Vector3(-4.6, 0, -4.6), Vector3(4.6, 0, -4.6), Vector3(-4.6, 0, 4.6), Vector3(4.6, 0, 4.6)]:
			_piece("fx_planter", room, c)
	else:
		for z in [-3.0, 3.0]:
			_piece("fx_lamp_hanging", room, Vector3(0, 0, z))


func _light(room: Node3D, spec: Dictionary) -> void:
	# A SOFT FILL, then ONE KEY THAT CASTS (pre-review item 1: no pools, no shadows, nothing
	# lit). The fill keeps the corners readable; the key makes a pool on the floor under it.
	for x in [-3.0, 3.0]:
		var l := OmniLight3D.new()
		l.light_color = spec.light
		l.light_energy = 0.45 if not spec.metal else 0.22
		l.omni_range = 9.0
		l.shadow_enabled = false
		l.position = Vector3(x, 5.0, 0)
		room.add_child(l)
	var key := SpotLight3D.new()
	key.name = "Key"
	key.light_color = Color(1.0, 0.9, 0.74) if not spec.metal else Color(1.0, 0.68, 0.32)
	key.light_energy = 3.2 if not spec.metal else 4.5
	key.spot_range = 9.0
	key.spot_angle = 48.0 if not spec.metal else 34.0
	key.spot_attenuation = 0.8
	key.shadow_enabled = true
	key.position = Vector3(0, 5.6, 0)
	key.rotation_degrees = Vector3(-90, 0, 0)
	room.add_child(key)
	if spec.metal:
		# A red warning lamp low on the far wall: the only colour back here is a warning.
		var warn := OmniLight3D.new()
		warn.name = "Warning"
		warn.light_color = Color(1.0, 0.2, 0.22)
		warn.light_energy = 0.9
		warn.omni_range = 5.0
		warn.position = Vector3(-4.5, 3.2, -ROOM_SIZE * 0.5 + 0.8)
		room.add_child(warn)


func _trigger(room: Node3D, spec: Dictionary) -> void:
	var area := Area3D.new()
	area.name = "Trigger"
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(ROOM_SIZE - 1.0, 4.0, ROOM_SIZE - 1.0)
	shape.shape = b
	shape.position = Vector3(0, 2.0, 0)
	area.add_child(shape)
	room.add_child(area)
	var area_name := StringName("factory_" + String(spec.name))
	area.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group(&"player"):
			var bus := get_node_or_null("/root/Events")
			if bus != null:
				bus.emit_signal("area_entered", area_name))


func _mark(markers: Node3D, name: String, at: Vector3) -> void:
	var m := Marker3D.new()
	m.name = name
	m.position = at
	markers.add_child(m)


func _dress(room: Node3D, spec: Dictionary, markers: Node3D) -> void:
	var half := ROOM_SIZE * 0.5
	_mark(markers, "entry", Vector3(0, 0, half - 1.5))
	_mark(markers, "exit", Vector3(0, 0, -half + 1.0))
	match spec.name:
		&"landing":
			var lift := _piece("cloud_lift", room, Vector3(0, 0, 2.5), 0.0, 1.2)
			# NO CLOUD ROOF INDOORS (playtest 2026-11-10 item 7): the lift's canopy (its third
			# surface) hung at 1.8 to 4 m, right where the camera sits, a grey slab over the
			# whole first look at the Factory. Under the Factory's own ceiling it is not needed.
			if lift != null:
				for mi in lift.find_children("*", "MeshInstance3D", true, false):
					var m := mi as MeshInstance3D
					if m.mesh != null and m.mesh.get_surface_count() > 2:
						var clear := StandardMaterial3D.new()
						clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						clear.albedo_color = Color(1, 1, 1, 0)
						m.set_surface_override_material(2, clear)
			_mark(markers, "lift", Vector3(0, 0.4, 2.5))
		&"welcome":
			for x in [-3.5, 3.5]:
				for z in [-3.0, 3.0]:
					_piece("fx_column", room, Vector3(x, 0, z))
			var n := 0
			for z in [-2.0, 2.0]:
				_poster(_piece("fx_poster", room, Vector3(-half + 0.35, 2.6, z), 90.0), n)
				_poster(_piece("fx_poster", room, Vector3(half - 0.35, 2.6, z), -90.0), n + 1)
				n += 2
			_mark(markers, "guide", Vector3(0, 0, 0))
		&"classroom":
			# On the side wall: at 2.4x over the far wall it hung across the doorway to the gift
			# shop, 0.4 m off the floor, and she walked through it.
			_poster(_piece("fx_poster", room, Vector3(-half + 0.35, 2.7, 0.0), 90.0, 1.5), 4)
			_mark(markers, "guide", Vector3(2.0, 0, 0))
		&"giftshop":
			var counter := _piece("fx_counter", room, Vector3(-3.0, 0, -1.0), 90.0)
			_mark(markers, "guide", Vector3(1.5, 0, 1.0))
			_mark(markers, "service_door", Vector3(half - 1.2, 0, -3.5))
			_dye_shelf(room, counter)
			# THE WAY ON IS STAFF ONLY, AND SAYS SO (playtest 2026-11-10 item 10: she walked
			# through with nothing to say she was trespassing). A plate beside the arch into
			# the metal rooms; the objective card says to sneak.
			_poster(_piece("fx_poster", room, Vector3(1.75, 2.3, -half + 0.32), 0.0, 0.55), 6)
		&"walkway":
			for z in [-4.0, 0.0, 4.0]:
				_piece("fx_catwalk", room, Vector3(0, 2.4, z), 90.0)
				_piece("fx_pipe", room, Vector3(3.5, 4.2, z), 90.0)
			# Below the walkway, the floor the Collectors patrol: tanks of what the Works
			# makes, crates of it, racks of it.
			for z in [-3.5, 3.5]:
				_piece("fx_tank", room, Vector3(4.6, 0, z))
			_piece("fx_crates", room, Vector3(-4.4, 0, 0.5), 15.0)
			_piece("fx_canisters", room, Vector3(-5.0, 0, -4.0), 90.0)
			_mark(markers, "patrol_a", Vector3(-4.0, 0, 3.0))
			_mark(markers, "patrol_b", Vector3(-4.0, 0, -3.0))
			_mark(markers, "patrol_c", Vector3(4.0, 0, -3.0))
		&"gallery":
			_mark(markers, "window", Vector3(half - 1.6, 0, 0))
			_piece("fx_canisters", room, Vector3(-5.0, 0, -3.0), 90.0)
			_piece("fx_canisters", room, Vector3(-5.0, 0, 3.0), 90.0)
			_piece("fx_console", room, Vector3(-2.5, 0, -5.0), 0.0)
			_piece("fx_lamp_hanging", room, Vector3(0, 0, 0))
			# Beside the gallery, not beyond it: the rooms run on down -Z, so a hall past
			# the far wall would sit inside the holding room. 3 m down, so the ring is in
			# the natural look down from the glass.
			_mark(markers, "floor_below", Vector3(half + 9.0, -3.0, 0))
			_processing_floor(room, Vector3(half + 9.0, -3.0, 0))
		&"holding":
			for x in [-4.0, 4.0]:
				for z in [-3.0, 0.0, 3.0]:
					_piece("fx_stall", room, Vector3(x, 0, z), 90.0 if x < 0 else -90.0)
			_mark(markers, "clover", Vector3(4.0, 0, -3.0))
			_piece("fx_crates", room, Vector3(0, 0, -4.5), -20.0)
			_piece("fx_lamp_hanging", room, Vector3(0, 0, 0))
		&"control":
			_piece("fx_lever", room, Vector3(0, 0, -3.5))
			# The room the whole valley's sky is run from: desks of dials, tanks either side.
			for x in [-3.6, 3.6]:
				_piece("fx_console", room, Vector3(x, 0, -1.0), 90.0 if x < 0 else -90.0)
				_piece("fx_tank", room, Vector3(x * 1.35, 0, -4.4))
				_piece("fx_tank", room, Vector3(x * 1.35, 0, 3.2))
			_piece("fx_lamp_hanging", room, Vector3(0, 0, 1.0))
			# A LEVER THAT READS AS ONE (playtest 2026-11-10 item 18: "a stick with a pink ball on
			# one end and a yellow cylinder on the other"). The handle turns about the slot, not
			# its own middle, stands twice the size, and a dial plate behind says which way is
			# the rainbow and which way is off.
			var pivot := Node3D.new()
			pivot.name = "LeverHandle"
			pivot.position = Vector3(0.6, 1.12, -3.5)
			room.add_child(pivot)
			var handle := _piece("fx_lever_handle", pivot, Vector3(0, 0.45 * 1.9, 0), 0.0, 1.9)
			if handle != null:
				handle.name = "Grip"
			var plate := _piece("fx_poster", room, Vector3(0.0, 2.55, -3.95), 0.0, 0.7)
			if plate != null:
				var face: Node3D = (load("res://world/factory_poster.gd") as GDScript).new()
				face.set("design", 5)
				plate.add_child(face)
			_mark(markers, "lever", Vector3(0, 0, -2.2))


## The processing floor seen through the gallery window: a sunken metal hall below it and
## off its east side, the ring at its centre, a queue lane leading in. Built here; the set piece
## (game/world/factory_window.gd) stands the line of silhouettes on it and runs the light.
func _processing_floor(room: Node3D, centre: Vector3) -> void:
	var hall := Node3D.new()
	hall.name = "ProcessingFloor"
	hall.position = centre
	room.add_child(hall)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		for z in [-6.0, -2.0, 2.0, 6.0]:
			_piece("fx_floor_grate", hall, Vector3(x, 0, z))
	# Three walls: the fourth side is under the gallery's glass, and a wall there would
	# rise past the sill and hide the floor.
	for k in [-6.0, -2.0, 2.0, 6.0]:
		_piece("fx_wall_metal", hall, Vector3(8.0, 0, k), -90.0)
		_piece("fx_wall_metal", hall, Vector3(k, 0, -8.0), 0.0)
		_piece("fx_wall_metal", hall, Vector3(k, 0, 8.0), 180.0)
	_piece("fx_ring", hall, Vector3(0, 0, 0))
	# Pipes along the far wall, high: never between the glass and the ring.
	for z in [-4.0, 0.0, 4.0]:
		_piece("fx_pipe", hall, Vector3(6.5, 6.0, z), 90.0)
	var glow := OmniLight3D.new()
	glow.name = "RingLight"
	glow.light_color = Color(1.0, 0.95, 0.9)
	glow.light_energy = 2.0
	glow.omni_range = 9.0
	glow.position = Vector3(0, 2.0, 0)
	hall.add_child(glow)
	var m := Marker3D.new()
	m.name = "QueueStart"
	m.position = Vector3(5.0, 0, 3.0)
	hall.add_child(m)


## Two rows of jars on the wall behind the counter, each a delivered pony's coat with her
## name on the label. No sign explains it.
func _dye_shelf(room: Node3D, counter: Node3D) -> void:
	# ON THE SHOP COUNTER, facing the visitor (OVERHAUL M4 render: on the back wall the jars
	# sat over the kit's own shelf and the names could not be read from the door).
	var shades := dye_shades.slice(0, DYE_COUNTER_MAX)
	if shades.is_empty():
		for i in 6:
			var c := Color.from_hsv(float(i) / 6.0, 0.45, 0.95)
			shades.append({"name": PonyGenerator.shade_name(c, i + 1), "coat": c})
	var top := 1.0
	var centre := Vector3(-3.0, 0.0, -1.0)
	var length := 2.4
	if counter != null:
		# The kit's counter carries its own wall shelves: only its low meshes are the counter.
		var box := _local_aabb(counter, room, 1.5)
		if box.size != Vector3.ZERO:
			top = box.end.y
			centre = box.get_center()
			length = box.size.z
	var n := shades.size()
	var step := minf(0.4, (length - 0.3) / maxf(1.0, float(n)))
	for i in n:
		var at := Vector3(centre.x, top, centre.z + (float(i) - float(n - 1) * 0.5) * step)
		var jar := MeshInstance3D.new()
		jar.name = "Dye%d" % i
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.14
		cm.height = 0.32
		var mat := StandardMaterial3D.new()
		var coat: Color = shades[i].get("coat", Color.WHITE)
		mat.albedo_color = coat
		mat.emission_enabled = true
		mat.emission = coat
		mat.emission_energy_multiplier = 0.35
		mat.roughness = 0.25
		cm.material = mat
		jar.mesh = cm
		jar.position = at + Vector3(0, 0.16, 0)
		room.add_child(jar)
		# A PAPER TENT CARD on the counter in front of her jar, the name printed on it (no
		# floating text: owner's visual bar).
		var card := MeshInstance3D.new()
		card.name = "DyeCard%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.19, 0.36)
		var paper := StandardMaterial3D.new()
		paper.albedo_color = Color(0.98, 0.95, 0.88)
		paper.roughness = 0.9
		bm.material = paper
		card.mesh = bm
		card.position = at + Vector3(0.26, 0.13, 0)
		card.rotation.z = deg_to_rad(-12.0)
		room.add_child(card)
		var tag := Label3D.new()
		tag.name = "DyeTag%d" % i
		tag.text = str(shades[i].get("name", ""))
		tag.font_size = 30
		tag.pixel_size = 0.0017
		tag.modulate = Color(0.25, 0.18, 0.12)
		tag.outline_size = 0
		tag.width = 200.0
		tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.double_sided = false
		tag.position = Vector3(0.008, 0.0, 0.0)
		tag.rotation.y = deg_to_rad(90.0)
		card.add_child(tag)


## The bounding box of every mesh under `node`, in `space`'s coordinates.
func _local_aabb(node: Node3D, space: Node3D, below: float = INF) -> AABB:
	var out := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := space.global_transform.affine_inverse() * m.global_transform if m.is_inside_tree() \
			else _relative(m, space)
		var b := xf * m.mesh.get_aabb()
		if b.end.y > below:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


func _relative(n: Node3D, space: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != space:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
