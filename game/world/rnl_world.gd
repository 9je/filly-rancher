class_name RnlWorld
extends Node3D
## THE VALLEY, FROM ONE SHOW-STYLE MAP (core-loop branch, owner 2026-12-14: "the map is way too
## boring ... we are still clearly scattered assets"). RnL Ponyville (Rhineeheart, Snazzy_summary,
## LESSMAN, Suroguner; ponysfm.com) converted by tools/convert_rnl.py into
## assets/converted/rnl/: the walkable ground, the backdrop (Everfree canopy, mountains, clouds),
## a library of 148 unique props and where each of its 1782 copies stands.
##
## Coordinates: Blender is Z-up, Godot Y-up; Godot (x, y, z) = Blender (x, z, -y). Meshes in
## the glbs are already converted; the placement matrices are not, so `to_godot` conjugates them.

const PlacedScript := preload("res://systems/placed.gd")
const PropDetailScript := preload("res://systems/prop_detail.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PoolsScript := preload("res://world/pools.gd")
const HouseDoorsScript := preload("res://world/house_doors.gd")
const DIR := "res://assets/converted/rnl/"

## A prop shorter than this, or with a footprint narrower than this, gets no collider (flowers,
## crates, tufts): bumping into a daisy is worse than walking through it.
const SOLID_MIN_HEIGHT := 0.9
const SOLID_MIN_FOOT := 0.8
## But a table, a crate, a barrel or a bale is solid however low it is (2026-12-24: she trotted through them).
const FURNITURE: Array[String] = ["picnictable", "_crate_", "barrel", "haybale", "pool_table", "lyrasbench", "boulder"]
const FURNITURE_MIN := 0.38
## Trees stop the player at the trunk only, not across the whole crown.
const TRUNK_RADIUS := 0.35
## The widest old tree's.
const TRUNK_RADIUS_MAX := 1.4
## Props with a footprint over this (m^2) collide with their own mesh instead of a box: every
## building (a box from the bounds let the player and the camera into the burger joint's walls),
## the hills, the long fences. Trees keep a trunk cylinder; small props keep a box.
const MESH_SOLID_FOOT := 12.0
const CatapultScript := preload("res://world/catapult.gd")
var catapult: CatapultScript
var _trimeshes := {}


func _trimesh(mesh: Mesh, both_faces: bool = false) -> Shape3D:
	if not _trimeshes.has(mesh):
		var shape: ConcavePolygonShape3D = _keep("solid", _name_of(mesh), mesh.create_trimesh_shape)
		# A TENT IS A SHEET YOU STAND INSIDE (playtest 2026-12-20 M3): a trimesh stops only what
		# meets its faces from the front, so from inside the canvas her lens swung straight out
		# through the wall (and she could walk out the same way). Its back faces collide too.
		shape.backface_collision = both_faces
		_trimeshes[mesh] = shape
	return _trimeshes[mesh]


## WORKED OUT ONCE, NOT EVERY START (world/valley_bake.gd): what the build below derives from the
## map's own meshes. `_mesh_names` is how a piece is called between starts.
const BAKE := "rnl"
const BakeScript := preload("res://world/valley_bake.gd")
## The functions whose answers are baked: change one and the bake is refused until it is run again.
const BAKED_BY := {
	"res://world/rnl_world.gd": ["_trimesh", "_stone_rim", "_levelled", "_grid_at", "_padded", "_pad_weight", "_level_pads",
		"_canopy_kept", "_canopy_cut", "_pressed_hill", "_subdivided", "_mid", "_rect_distance",
		"_find_trunk_offset", "_bark", "_cut_at", "_part", "_measure_trunk", "_round_of", "_snug", "_hull_points", "_underlay_sheet"],
	"res://systems/prop_detail.gd": ["budget", "trim", "_lod_index_count", "_lod_indices", "_all_lods"],
}
var _mesh_names := {}


static func bake_files() -> Array[String]:
	return [DIR + "ground.glb", DIR + "backdrop.glb", DIR + "props_lib.glb", DIR + "height.bin",
		DIR + "height.json", DIR + "placements.json", SIZES]


static func bake_mark() -> String:
	return BakeScript.mark(bake_files(), [RnlLayout.CLEARINGS, RnlLayout.active, PAD_FALLOFF, CANOPY_CUTS,
		TERRAFORM_FALLOFF, FIT_STEP, PropDetailScript.TRIS_PER_M, PropDetailScript.MIN_TRIS,
		PropDetailScript.KEEP_PART, PropDetailScript.enabled, HouseDoorsScript.DOORS, HouseDoorsScript.COUNTER])


func _keep(part: String, key: String, make: Callable) -> Variant:
	return BakeScript.keep(BAKE, part, key, make)


func _name_of(mesh: Mesh) -> String:
	return str(_mesh_names.get(mesh, "?%d" % mesh.get_instance_id()))


var heights := PackedFloat32Array()
var h_origin := Vector2.ZERO
var h_step := 1.0
var h_nx := 0
var h_ny := 0
var placements := {}
## Where every tree stands (its foot), for encounters that need one (the glutton's apples).
var tree_spots: PackedVector3Array = PackedVector3Array()
## Those of them that are a stump or a log: nothing hangs on one (Pinkie's hollow hung in the air over a stump).
var _felled := {}
## The props library's styled meshes by key, kept for valley_frame.gd's foot-of-the-rim woods
## (docs/MAP_AUDIT.md round 4).
var lib_meshes := {}
## The deep Everfree (world/deep_everfree.gd): it answers for the ground past x 500.
var beyond: Object = null
## The same for Appleloosa, far to the north of it (world/appleloosa.gd).
var beyond_north: Object = null
## And past x -1900, Canterlot (world/canterlot.gd).
var beyond_west: Object = null
## STREET LAMPS LIT AFTER DARK (docs/MAP_AUDIT.md round 4): where each lamppost's lantern
## hangs, and the lanterns' glass, which night_lights.gd lights at dusk and night.
var lamp_heads: PackedVector3Array = PackedVector3Array()
var lamp_glass: Array[ShaderMaterial] = []
## The lantern's glass in the lamppost mesh's own frame (rnl_yellow_light, y 173 to 194).
const LAMP_HEAD_LOCAL := Vector3(0, 183.9, 0)
## Props whose cast shadow is a long thin line on the lawn (round 4: the strings of the town's
## banners and the wire arch drew one across the Depot lawn); their own flags lose theirs too.
## Prop chunking (see the placement loop): the square side, and small props' draw distance.
const PROP_CHUNK := 64.0
const SMALL_PROP := 3.5
const SMALL_RANGE := 70.0
const NO_SHADOW_KEYS := ["rnl_ponyville_banner", "rnl_wirearch"]


static func available() -> bool:
	return ResourceLoader.exists(DIR + "ground.glb") and FileAccess.file_exists(DIR + "placements.json")


static func to_godot(m: Array) -> Transform3D:
	# Blender's row-major 4x4 world matrix, conjugated by the axis swap.
	var c := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # columns: bx->gx, by->-gz, bz->gy
	var b := Basis(Vector3(m[0][0], m[1][0], m[2][0]), Vector3(m[0][1], m[1][1], m[2][1]),
		Vector3(m[0][2], m[1][2], m[2][2]))
	var o := Vector3(m[0][3], m[1][3], m[2][3])
	return Transform3D(c * b * c.inverse(), c * o)


## The water's hidden floor and its splashes, and the bake's way of building without them.
var wade: Wade = null
var wade_off := false


func build() -> void:
	var t := Time.get_ticks_msec()
	var c := BootClock.now()
	BakeScript.open(BAKE, bake_mark(), BakeScript.code(BAKED_BY))
	c = BootClock.lap("rnl bake open", c)
	_load_heights()
	_level_pads()
	placements = JSON.parse_string(FileAccess.get_file_as_string(DIR + "placements.json"))
	_load_sizes()
	c = BootClock.lap("rnl heights", c)
	var gs := BakeScript.grab(DIR + "ground.glb") as PackedScene
	var ground := gs.instantiate() as Node3D
	ground.name = "Ground"
	add_child(ground)
	c = BootClock.lap("rnl ground load", c)
	ToonStyler.style(ground, &"prop", null, 1.0)
	_wear_blends(ground)
	_pave_town(ground)
	_paint_grass(ground)
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			_own_faces(mi.mesh.surface_get_material(i), mi.get_active_material(i))
	c = BootClock.lap("rnl ground style", c)
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		c = BootClock.now()
		_level_mesh(mi)
		_stone_rim(mi)
		_hide_tool_faces(mi)
		# The hills cast no shadow (2026-12-22): from the west one covered the whole farm for all
		# of dusk. Houses, trees and ponies still do, and a slope still has its own dark side.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c = BootClock.lap("rnl ground level", c)
		if not wade_off and Wade.is_water(mi):
			# The see-through tube (toon.gdshader) would cut a hole in the water over her hooves.
			mi.set_instance_shader_parameter(&"see_exempt", 1.0)
			continue
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.TERRAIN
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		shape.shape = _keep("ground solid", mi.name, mi.mesh.create_trimesh_shape)
		body.add_child(shape)
		mi.add_child(body)
		c = BootClock.lap("rnl ground collider", c)
	c = BootClock.now()
	if not wade_off:
		wade = Wade.new()
		wade.name = "Wade"
		add_child(wade)
	c = BootClock.lap("rnl wade", c)
	_banks(ground)
	_pad_underlay()
	c = BootClock.lap("rnl underlay", c)
	print("RNL_T ground %d" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	# The bodies join the world whole, at the end: a shape added to one already in it makes the
	# engine rebuild the body, and there are thousands (3 s of every boot).
	_loose = true
	c = BootClock.now()
	var bs := BakeScript.grab(DIR + "backdrop.glb") as PackedScene
	if bs != null:
		var backdrop := bs.instantiate() as Node3D
		backdrop.name = "Backdrop"
		add_child(backdrop)
		c = BootClock.lap("rnl backdrop load", c)
		ToonStyler.style(backdrop, &"prop", null, 1.0)
		c = BootClock.lap("rnl backdrop style", c)
		for mi: MeshInstance3D in backdrop.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				_retint(mi.mesh.surface_get_material(i), mi.get_active_material(i))
			_mesh_names[mi.mesh] = "backdrop " + str(mi.name)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c = BootClock.now()
			mi.position.y += float(backdrop_lift.get(String(mi.name), 0.0))
			var times := float(backdrop_houses.get(String(mi.name), 1.0))
			# The old skybox's own trees, too: one stood in the mine.
			var bb := mi.global_transform * mi.get_aabb()
			var mid := Vector2(bb.get_center().x, bb.get_center().z)
			if RnlLayout.active and bb.size.x < 12.0 and bb.size.z < 12.0 and ROOTS.any(func(k: Rect2) -> bool: return k.has_point(mid)):
				times = 0.0
			# Nor may anything stand on the train's rails (world/appleloosa.gd RAIL_Z): it drove through a rock.
			if RnlLayout.active and bb.size.x < 12.0 and bb.size.z < 12.0 and TRACK.grow(minf(bb.size.x, bb.size.z) * 0.4).has_point(mid):
				times = 0.0
			if times <= 0.0:
				mi.visible = false
				continue
			elif times != 1.0:
				var hb := mi.global_transform * mi.get_aabb()
				mi.global_transform = _grown(mi.global_transform, hb.get_center() - Vector3(0, hb.size.y * 0.5, 0), times)
			_clear_canopy(mi)
			c = BootClock.lap("rnl canopy cut", c)
			_solid_backdrop(mi)
			c = BootClock.lap("rnl backdrop solids", c)
			_green_near_mountain(mi)
			_solid_hill(mi)
			_hide_tool_faces(mi)
	print("RNL_T backdrop %d" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_build_props()
	print("RNL_T props %d" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	# Last, when everything is dressed: whoever builds on the library (lib_meshes) has the meshes as they were.
	var flat := preload("res://systems/flat_paint.gd").new()
	flat.join_all([get_node_or_null(^"Backdrop"), get_node_or_null(^"Props")], _keep, _name_of)
	print("RNL_T flat paints %d joined=%d" % [Time.get_ticks_msec() - t, flat.joined])
	if BakeScript.baking:
		print("RNL_BAKE saved=%s" % BakeScript.save(BAKE, bake_mark(), BakeScript.code(BAKED_BY)))
	BakeScript.close(BAKE)
	if RnlLayout.active:
		var pool := PoolsScript.new()
		add_child(pool)
		pool.setup(surface_at)


## THE MAP AT PONY SIZE (docs/SIZES.md, 2026-12-22). The valley came out of its converter at about half
## a pony's scale: front doors reached her knees, lampposts her ears. tools/valley_sizes/ grows every
## house about its own front door (so each still opens onto its street), slides it clear of its
## neighbors, the water and the fences, takes along what stands against it, and writes the result:
##   rows   {key: {copy number: [x, z, y, times]}} in Godot metres; the copy's turn stays
##   drop   {key: [copy numbers]}   what would have stood inside a grown house
##   trees  {key: times}            every copy, dressing too, about its own trunk
##   lift   {key: {copy number: metres}}, backdrop {node: metres}: trees that hung in the air or sat
##          deep in a hill, moved to the drawn ground (scenes/test/float_probe.gd --fix)
##   backdrop_houses {node: times}   the little town north of the river, from the old skybox (0: left out)
##   houses [[x, z] x 4]            the grown walls: no dressing inside
const SIZES := "res://world/data/valley_sizes.json"
var tree_grow := {}
var backdrop_lift := {}
var backdrop_houses := {}
var _kept_index := {}
var _houses: Array[PackedVector2Array] = []


func _load_sizes() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SIZES))
	if not d is Dictionary:
		push_error("RnlWorld: no %s, the valley stands at half size" % SIZES)
		return
	for key: String in d.rows:
		for i: String in d.rows[key]:
			var to: Array = d.rows[key][i]
			var m: Array = placements[key].xf[int(i)]
			for r in 3:
				for c in 3:
					m[r][c] = float(m[r][c]) * float(to[3])
			# (A fifth: taller than it is wide. The hospital has a pool at its back and a street before it.)
			if to.size() > 4:
				for c in 3:
					m[2][c] = float(m[2][c]) * float(to[4])
			m[0][3] = to[0]
			m[1][3] = -float(to[1])
			m[2][3] = to[2]
	for key: String in d.drop:
		var gone: Array = d.drop[key]
		var kept := []
		var kept_at := []
		for i in (placements[key].xf as Array).size():
			if not gone.has(float(i)):
				kept.append(placements[key].xf[i])
				kept_at.append(i)
		placements[key].xf = kept
		_kept_index[key] = kept_at
	for key: String in d.get("lift", {}):
		for i: String in d.lift[key]:
			var at := int(i) if not _kept_index.has(key) else (_kept_index[key] as Array).find(int(i))
			if at >= 0:
				placements[key].xf[at][2][3] = float(placements[key].xf[at][2][3]) + float(d.lift[key][i])
	backdrop_lift = d.get("backdrop", {})
	backdrop_houses = d.get("backdrop_houses", {})
	tree_grow = d.trees
	for h: Array in d.houses:
		var poly := PackedVector2Array()
		for q: Array in h:
			poly.append(Vector2(float(q[0]), float(q[1])))
		_houses.append(poly)


## Where a dressing row stands: [key, x, z, up, turn, size].
func dressing_xf(r: Array, mesh: Mesh, key: String) -> Transform3D:
	var x := float(r[1])
	var z := float(r[2])
	var xf := Transform3D(Basis(Vector3.UP, float(r[4])).scaled(Vector3.ONE * float(r[5])),
		Vector3(x, surface_at(x, z) + float(r[3]), z))
	xf = _grown(xf, xf * _trunk_offset(mesh, key), float(tree_grow[key])) if tree_grow.has(key) else xf
	var up: Variant = seat(xf.origin)
	if up is float:
		xf.origin.y += up
	return xf


## NO CROWN WITHOUT A TRUNK (playtest 2026-12-24: tree tops hung in front of the hills). The ring of hills was laid over
## the map after its trees were planted, and 180 of them stood in it to the neck. Each stands on the hill it was in now
## (metres up), or, where that is too steep to stand on, is left out (null). Found by tools/world_scan/seats.py.
##   props [[x, z, up]] by where the copy stands, ridge {node: {copy: up}} (valley_frame.gd)
const SEATS := "res://world/data/valley_seats.json"
var _seats := {}
## How many of `props` were found where they were said to be.
var _found := {}


func _load_seats() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SEATS))
	if not d is Dictionary or not RnlLayout.active:
		return
	for s: Array in d.props:
		_seats[Vector2i(roundi(float(s[0]) * 10.0), roundi(float(s[1]) * 10.0))] = s


## MOVED, not felled: [trunk stood at, stands at]. The three on the river's west bank stood between the road and Steven Magnet
## (world/place_river.gd): of him and his face there was nothing to see (2026-12-27).
const REPLANTED: Array[Array] = [[Vector2(-2.4, 52.1), Vector2(-6.4, 66.6)], [Vector2(-2.7, 55.1), Vector2(-6.2, 71.4)], [Vector2(-2.5, 58.3), Vector2(-2.2, 68.6)],
	[Vector2(-1.87, 48.69), Vector2(-6.3, 76.4)]]


## `raw` (in the map's own axes: x, -z, up) is written over. Where it stands now.
func _replanted(raw: Array, o: Vector3, mesh: Mesh, key: String) -> Vector3:
	for r in REPLANTED:
		if Vector2(o.x, o.z).distance_to(r[0]) > 6.0:
			continue
		var foot: Vector3 = to_godot(raw) * _trunk_offset(mesh, key)
		var by: Vector2 = r[1] - r[0]
		if Vector2(foot.x, foot.z).distance_to(r[0]) < 0.4:
			raw[0][3] = float(raw[0][3]) + by.x
			raw[1][3] = float(raw[1][3]) - by.y
			return to_godot(raw).origin
	return o


## How far up what stands at `o` belongs: 0, or a height, or null where it cannot stand.
func seat(o: Vector3) -> Variant:
	if _seats.is_empty():
		return 0.0
	var c := Vector2i(roundi(o.x * 10.0), roundi(o.z * 10.0))
	for q: Vector2i in [c, c + Vector2i(1, 0), c - Vector2i(1, 0), c + Vector2i(0, 1), c - Vector2i(0, 1)]:
		if _seats.has(q) and Vector2(o.x - float(_seats[q][0]), o.z - float(_seats[q][1])).length() < 0.03:
			_found[q] = true
			return _seats[q][2]
	return 0.0


## The number a copy had in placements.json, before `drop` closed the ranks.
func source_index(key: String, i: int) -> int:
	return int((_kept_index[key] as Array)[i]) if _kept_index.has(key) else i


func in_house(p: Vector2) -> bool:
	return _houses.any(func(h: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, h))


## `xf` made `times` bigger with the point `about` staying where it is.
static func _grown(xf: Transform3D, about: Vector3, times: float) -> Transform3D:
	return Transform3D(xf.basis.scaled(Vector3.ONE * times), about + (xf.origin - about) * times)


func _grow_trees() -> void:
	for key: String in tree_grow:
		if not lib_meshes.has(key) or not placements.has(key):
			continue
		var k := float(tree_grow[key])
		for m: Array in placements[key].xf:
			var xf := to_godot(m)
			var o := _grown(xf, xf * _trunk_offset(lib_meshes[key], key), k).origin
			for r in 3:
				for c in 3:
					m[r][c] = float(m[r][c]) * k
			m[0][3] = o.x
			m[1][3] = -o.z
			m[2][3] = o.y


func _build_props() -> void:
	var c := BootClock.now()
	c = BootClock.lap("props placements json", c)
	var lib := (BakeScript.grab(DIR + "props_lib.glb") as PackedScene).instantiate() as Node3D
	c = BootClock.lap("props lib load", c)
	ToonStyler.style(lib, &"prop", null, 1.0)
	c = BootClock.lap("props lib style", c)
	var meshes := {}
	# Each source material's styled twin, by name, for TEXTURE_DONOR.
	var by_src := {}
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src != null and mi.get_active_material(i) != null:
				by_src[String(src.resource_name)] = mi.get_active_material(i)
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var key := String(mi.name) if not String(mi.name).begins_with("Mesh") else String(mi.get_parent().name)
		# A copy of our own to dress, with its detail by size: the props were authored far denser
		# than they read on screen (systems/prop_detail.gd; playtest 2026-12-21 N5).
		var tc := BootClock.now()
		var mesh: Mesh = _keep("prop", key, func() -> Mesh:
			return PropDetailScript.trim(mi.mesh.duplicate() as Mesh, _placed_scale(key)))
		BootClock.lap("props (in lib dress) copy+trim", tc)
		meshes[key] = mesh
		_mesh_names[mesh] = key
		for i in mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			var src_mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src_mat != null and src_mat.albedo_texture == null and TEXTURE_DONOR.has(key) \
					and by_src.has(TEXTURE_DONOR[key]):
				mat = by_src[TEXTURE_DONOR[key]]
			if mat != null:
				_retint(mi.mesh.surface_get_material(i), mat)
				_own_faces(mi.mesh.surface_get_material(i), mat)
				_mark_foliage(key, mi.mesh.surface_get_material(i), mat)
				var src_name := String(mi.mesh.surface_get_material(i).resource_name) \
					if mi.mesh.surface_get_material(i) != null else ""
				if key == "rnl_lamppost" and src_name.ends_with("yellow_light") and mat is ShaderMaterial:
					var glass := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					glass.set_shader_parameter(&"emission", Color(1.0, 0.78, 0.45))
					glass.set_shader_parameter(&"emission_energy", 0.0)
					lamp_glass.append(glass)
					mat = glass
				if _is_two_sided(key, src_name):
					mat = two_sided(mat)
			mesh.surface_set_material(i, mat if mat != null else mi.mesh.surface_get_material(i))
		HouseDoorsScript.add_to(key, mesh as ArrayMesh)
	lib.free()
	c = BootClock.lap("props lib dress", c)
	print("PROP_DETAIL trimmed %d meshes, %dk triangles off" % [PropDetailScript.trimmed, PropDetailScript.saved_tris / 1000])
	lib_meshes = meshes
	_grow_trees()
	_load_seats()
	var holder := Node3D.new()
	holder.name = "Props"
	add_child(holder)
	var solids := StaticBody3D.new()
	solids.name = "PropSolids"
	solids.collision_layer = LayersScript.PROPS
	solids.collision_mask = 0
	var missing := 0
	_find_keep_out()
	c = BootClock.now()
	for key: String in placements:
		var entry: Dictionary = placements[key]
		var mesh: Mesh = meshes.get(key)
		if mesh == null:
			missing += 1
			continue
		var xfs: Array = entry.xf
		var lo := _vec(entry.aabb[0])
		var hi := _vec(entry.aabb[1])
		var size := (hi - lo).abs()  # Blender local: x, y footprint, z height
		var is_tree := key.to_lower().contains("tree")
		var kept: Array = []
		var taken := {}
		for raw: Variant in xfs:
			var o := to_godot(raw).origin
			if RnlLayout.cleared(o.x, o.z):
				continue
			if is_tree and RnlLayout.active:
				o = _replanted(raw, o, mesh, key)
			var gx := to_godot(raw)
			if is_tree:
				var up: Variant = seat(o)
				if up == null:
					continue
				if up != 0.0:
					raw[2][3] = float(raw[2][3]) + float(up)
					gx = to_godot(raw)
			# A long fence whose middle lies outside a clearing can still run across it: half
			# buried by the pad it showed as white pickets poking out of the grass.
			if key.to_lower().contains("fence") and _crosses_clearing(gx * _local_aabb(lo, hi)):
				continue
			if key.contains("hill") and size.x * size.y * gx.basis.get_scale().x * gx.basis.get_scale().z > 300.0 \
					and _over_clearing(gx * _local_aabb(lo, hi)):
				var kc := BootClock.now()
				_terraform(holder, solids, mesh, gx, key)
				BootClock.lap("props (in place) terraform", kc)
				continue
			var wide := maxf(size.x * gx.basis.get_scale().x, size.y * gx.basis.get_scale().z)
			var house := wide > (22.0 if is_tree else 7.0) and size.z * gx.basis.get_scale().y < wide * 0.8
			if RnlLayout.active and not house and RnlLayout.in_glade(o.x, o.z, key):
				continue
			var big := size.x * gx.basis.get_scale().x > 40.0 or size.y * gx.basis.get_scale().z > 40.0
			if not big and _in_keep_out(gx * _local_aabb(lo, hi)):
				continue
			# The map has a few props twice in one place (tools/world_scan/twins.py).
			var spot := Vector3i((gx.origin * 20.0).round())
			if taken.has(spot):
				continue
			taken[spot] = true
			kept.append(raw)
			if is_tree:
				var oc := BootClock.now()
				tree_spots.append(gx * _trunk_offset(mesh, key))
				if key.contains("stump") or key.contains("treelog"):
					_felled[tree_spots[-1]] = true
				BootClock.lap("props (in place) trunk offset", oc)
		xfs = kept
		# ONE MULTIMESH PER PROP PER PROP_CHUNK SQUARE (owner playtest 2026-12-19: "pretty freaking
		# laggy"). A single MultiMesh spanning the map is never culled: every pool-table chair and
		# apple tree on the map was drawn every frame, about 6 M triangles. Chunked, the ones
		# behind the camera are skipped, and small props (a world size under SMALL_PROP m) stop
		# drawing past SMALL_RANGE.
		var cells := {}
		var small := true
		for i in xfs.size():
			var xf := to_godot(xfs[i])
			xf.origin.y += pad_delta(xf.origin.x, xf.origin.z)
			if key == "rnl_ponyville_catapult":
				# The town's catapult is a toy that works, not dressing (catapult.gd).
				catapult = CatapultScript.new()
				catapult.setup(mesh, xf, _trimesh)
				holder.add_child(catapult)
				continue
			var sc := BootClock.now()
			_collider(solids, xf, lo, hi, size, is_tree, mesh, key)
			sc = BootClock.lap("props (in place) collider", sc)
			if is_tree:
				_canopy(xf, mesh)
				BootClock.lap("props (in place) canopy", sc)
			if key == "rnl_lamppost":
				lamp_heads.append(xf * LAMP_HEAD_LOCAL)
			var wsz := (xf * _local_aabb(lo, hi)).size
			if maxf(wsz.x, maxf(wsz.y, wsz.z)) > SMALL_PROP:
				small = false
			var ck := Vector2i(floori(xf.origin.x / PROP_CHUNK), floori(xf.origin.z / PROP_CHUNK))
			if not cells.has(ck):
				cells[ck] = []
			cells[ck].append(xf)
		var first := true
		for ck: Vector2i in cells:
			var list: Array = cells[ck]
			var cm := MultiMesh.new()
			cm.transform_format = MultiMesh.TRANSFORM_3D
			cm.mesh = mesh
			cm.instance_count = list.size()
			for i in list.size():
				cm.set_instance_transform(i, list[i])
			PlacedScript.keep(cm, list)
			var mmi := MultiMeshInstance3D.new()
			# The first chunk keeps the bare key (tests and probes look props up by it).
			mmi.name = key if first else "%s@%d_%d" % [key, ck.x, ck.y]
			first = false
			mmi.multimesh = cm
			if NO_SHADOW_KEYS.any(func(k: String) -> bool: return key.begins_with(k)):
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if small and key != "rnl_lamppost":
				mmi.visibility_range_end = SMALL_RANGE
				mmi.visibility_range_end_margin = 6.0
			holder.add_child(mmi)
	c = BootClock.lap("props place", c)
	_dress(meshes, holder, solids)
	c = BootClock.lap("props dressing", c)
	_knolls(holder)
	c = BootClock.lap("knolls", c)
	_loose = false
	for body: StaticBody3D in [solids, _trunk_body, _canopy_body, _backdrop_body]:
		if body != null and body.get_parent() == null:
			add_child(body)
	c = BootClock.lap("props bodies join", c)
	print("RNL_WORLD props=%d missing=%d seated=%d of %d" % [placements.size(), missing, _found.size(), _seats.size()])


## A TREE ON A STEEP BANK STANDS ON A KNOLL (playtest 2026-12-24 P133, "weird cliffs"). Three hundred of them stand on the
## green hills round the valley where nothing could: with one flat green behind and below it, a trunk's foot on such a
## slope reads as hanging in the air. Each has a hump of meadow under it that runs out into the bank.
## Where: world/data/valley_ledges.json, asked of the ground itself by scenes/test/ledge_probe.gd --fix.
const LEDGES := "res://world/data/valley_ledges.json"
const KNOLL_GREEN := Color(0.62, 0.86, 0.30)


func _knolls(holder: Node3D) -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEDGES)) if FileAccess.file_exists(LEDGES) else null
	if not d is Dictionary or not RnlLayout.active:
		return
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter(&"albedo", KNOLL_GREEN)
	m.set_shader_parameter(&"ground_var", GRASS_VAR)
	m.set_shader_parameter(&"ground_tint", GRASS_TINT)
	m.set_shader_parameter(&"ground_marks", GRASS_MARKS)
	m.set_shader_parameter(&"grass_sheet", GRASS_SHEET)
	m.set_shader_parameter(&"shadow_fill", GRASS_SHADOW_FILL)
	grass_mats.append(m)
	var mesh := _knoll_mesh()
	mesh.surface_set_material(0, m)
	var cells := {}
	for q: Array in d.ledges:
		var ck := Vector2i(floori(float(q[0]) / PROP_CHUNK), floori(float(q[2]) / PROP_CHUNK))
		if not cells.has(ck):
			cells[ck] = []
		var turn := fposmod(float(q[0]) * 1.7 + float(q[2]) * 0.9, TAU)
		var k := float(q[3]) * (0.9 + 0.35 * fposmod(float(q[0]) * 0.37, 1.0))
		(cells[ck] as Array).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(k, 1.0, k)), Vector3(float(q[0]), float(q[1]), float(q[2]))))
	for ck: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (cells[ck] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, cells[ck][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "knolls@%d_%d" % [ck.x, ck.y]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mmi)


## A hump with a flat crown at 0, a little uneven round about, and a skirt that goes far down into the bank.
static func _knoll_mesh() -> ArrayMesh:
	const RINGS: Array[Vector2] = [Vector2(0.0, 0.08), Vector2(1.0, 0.06), Vector2(1.75, -0.1), Vector2(2.2, -0.55), Vector2(2.55, -1.5), Vector2(2.9, -4.5)]
	const SIDES := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var at := func(ring: int, side: int) -> Vector3:
		var a := TAU * float(side % SIDES) / SIDES
		var out := 1.0 + 0.10 * sin(a * 3.0 + 0.6) + 0.06 * sin(a * 5.0)
		return Vector3(cos(a) * RINGS[ring].x * out, RINGS[ring].y, sin(a) * RINGS[ring].x * out)
	for i in RINGS.size() - 1:
		for j in SIDES:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i, j + 1)
			var c: Vector3 = at.call(i + 1, j + 1)
			var e: Vector3 = at.call(i + 1, j)
			for v: Vector3 in ([a, e, c] if i == 0 else [a, c, b, a, e, c]):
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()


## PROP COLORS THAT READ WRONG UNDER THE TOON SUN (docs/MAP_AUDIT.md round 3): the trunks'
## sunlit root flares went a flat bright orange, and the hay bales read as near-white boxes at
## noon. Each source material named here has its toon albedo multiplied by its color, once (the
## materials are shared).
const RETINT := {
	# Brown, not maroon: at (0.74, 0.64, 0.64) a sunlit stump was brick red (2026-12-22).
	"tree_trunk": Color(0.66, 0.92, 0.84),
	# Leaves a shade deeper: at full strength the crowns glared beside the ponies (owner,
	# 2026-12-22: "the green trees looking so bright look bad").
	"tree_brightgreen": Color(0.92, 0.78, 0.78),
	"appleacres_tree_new1": Color(0.90, 0.80, 0.80),
	"rnl_haybale": Color(0.86, 0.80, 0.66),
	"rnl_haypile": Color(0.90, 0.84, 0.70),
	"treestump": Color(0.84, 0.76, 0.72),
}
var _retinted := {}


func _retint(src: Material, mat: Material) -> void:
	var sm := mat as ShaderMaterial
	if src == null or sm == null or _retinted.has(sm):
		return
	for key: String in RETINT:
		if String(src.resource_name).contains(key):
			var a: Variant = sm.get_shader_parameter(&"albedo")
			var base: Color = a if a is Color else Color.WHITE
			sm.set_shader_parameter(&"albedo", base * (RETINT[key] as Color))
			_retinted[sm] = true
			return


## Boxes whose corners' normals were averaged over their sides, and which lie in one plane with one another
## (tools/twin_faces.py): each face is lit by its own way (toon.gdshader own_face).
const OWN_FACES: Array[String] = ["rnl_ponyville_poolflat01", "rnl_ponyville_poolflat02", "rnl_ponyville_poolflat03", "mlp_woodfloor",
	"turbo/white", "wood_floor01", "rnl_ponyville_cartoon_concrete", "rnl_ponyville_pool_tent", "rnl_ponyville_spawn_woodplanks",
	"rnl_townhall_planks02", "school_wood_white", "stareplank", "rnl_townhall_revamp_floor", "rnl_schoolhouse_36",
	"rnl_sweetappleacres_carrot_farmhouse7", "rnl_appleacres_barn_revamped14", "rnl_ponyville_windmill2"]


func _own_faces(src: Material, mat: Material) -> void:
	if src != null and mat is ShaderMaterial and OWN_FACES.any(func(k: String) -> bool: return String(src.resource_name).ends_with(k)):
		(mat as ShaderMaterial).set_shader_parameter(&"own_face", true)


## A tree (leaves and its branches too: with the lens inside an apple tree's crown its bare
## boughs filled the frame, the orchard) is foliage: see toon.gdshader.
func _mark_foliage(key: String, src: Material, mat: Material) -> void:
	var k := key.to_lower()
	if src == null or not mat is ShaderMaterial or not k.contains("tree") \
			or k.contains("stump") or k.contains("log"):
		return
	(mat as ShaderMaterial).set_shader_parameter(&"foliage", true)


## A SURFACE WITH NO TEXTURE TAKES ITS TWIN'S (playtest 2026-12-20 M2, "broken/wrong textures,
## trees specially"). The medium purple Everfree tree's crown came out of the converter with no
## material at all ("?.vmt"): a flat pale grey crown on a purple-trunked tree, beside its big
## twin, the same mesh with its leaves. Key -> the source material whose styled copy it wears
## (scenes/test/map5_lib_probe.gd lists every untextured surface: the rest are slivers of trim).
const TEXTURE_DONOR := {
	"rnl_everfree_tree3_medium_multicolor": "materials/rnl_everfree_tree3_15_multicolor_leave_purple",
}


## SHEETS SEEN FROM BOTH SIDES (playtest 2026-12-20 M3, "tents: from inside you see through to
## the outside despite the walls"). Every RnL material is two-sided at the source (all 614
## surfaces, map5_lib_probe.gd: cull disabled) and the toon shader culls back faces, so a
## single sheet vanished from behind: a tent's canvas from inside, a banner or a flag from its
## back, the apple cards on the orchard trees. These keep
## both faces (lit from the side the lens sees). By key or by source material name.
const TWO_SIDED_KEYS := ["rnl_ponyville_tent_friagram", "rnl_ponyville_banner", "teatherpoll",
	"rnl_wirearch", "rosecluster", "cloudsdale_hotdogstand", "partyballoons",
	"rnl_ponyville_flower_cluster", "rnl_ponyville_airballoon"]
const TWO_SIDED_MATS := ["rnl_appleacres_tree_new13", "rnl_appleleaf", "flutter_cabin_leaf",
	"flutter_cabin_flower", "pool_table_blueumbrella", "townhall_revamp_banner", "hotdogstand_awning"]
static var _two_sided_shaders := {}
var _two_sided_mats := {}


static func _is_two_sided(key: String, src_name: String) -> bool:
	return TWO_SIDED_KEYS.any(func(k: String) -> bool: return key.begins_with(k)) \
		or TWO_SIDED_MATS.any(func(k: String) -> bool: return src_name.contains(k))


## The toon shader with back faces drawn (Godot flips the normal of a back face itself).
static func two_sided_shader(base: Shader = preload("res://shaders/toon.gdshader")) -> Shader:
	if not _two_sided_shaders.has(base):
		var s := Shader.new()
		s.code = base.code.replace("render_mode cull_back,", "render_mode cull_disabled,")
		_two_sided_shaders[base] = s
	return _two_sided_shaders[base]


## A two-sided copy of a styled material, made once per material.
func two_sided(mat: Material) -> Material:
	var sm := mat as ShaderMaterial
	if sm == null or sm.shader == null or not sm.shader.code.contains("render_mode cull_back,"):
		return mat
	if not _two_sided_mats.has(sm):
		var copy := sm.duplicate() as ShaderMaterial
		copy.shader = two_sided_shader(sm.shader)
		_two_sided_mats[sm] = copy
	return _two_sided_mats[sm]


## SOURCE TOOL FACES DRAW NOTHING (M2): "toolsnodraw" and its kin mark faces Source never
## renders; converted, the valley's one such face came out as a flat white sheet.
const HIDDEN := preload("res://shaders/hidden.gdshader")
static var _hidden_mat: ShaderMaterial


func _hide_tool_faces(mi: MeshInstance3D) -> void:
	for si in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(si)
		if src != null and String(src.resource_name).contains("materials/tools/"):
			if _hidden_mat == null:
				_hidden_mat = ShaderMaterial.new()
				_hidden_mat.shader = HIDDEN
			mi.set_surface_override_material(si, _hidden_mat)


## NOTHING OF THE MAP'S STANDS INSIDE THE GAME'S OWN BUILDINGS (playtest 2026-12-20 M8, "fix the
## jank"). A clearing keeps out every prop whose ORIGIN is in it, but the Market is 29 m long and
## runs 4 m past its clearing's east edge: a lamppost and a flower bed stood inside its walls and
## a tall tree and a boulder through its side (map5_world_probe.gd --overlaps). The footprints of
## the ranch's Buildings (seated before the valley is built), grown by KEEP_OUT_MARGIN, keep out
## every prop and dressing row that touches them; the hills and long fences have rules of their own.
const KEEP_OUT_MARGIN := 0.6
var _keep_out: Array[Rect2] = []


## How much a prop is scaled where it stands (the library is authored at 100x): the first
## placement's, or 0.01 when it has none.
func _placed_scale(key: String) -> float:
	var xfs: Array = (placements.get(key, {}) as Dictionary).get("xf", [])
	if xfs.is_empty():
		return 0.01
	var r: Array = xfs[0]
	var row: Array = r[0]
	return Vector3(float(row[0]), float(row[1]), float(row[2])).length()


func _find_keep_out() -> void:
	_keep_out.clear()
	var buildings := get_parent().get_node_or_null(^"Buildings") if get_parent() != null else null
	if buildings == null or not RnlLayout.active:
		return
	for b: Node in buildings.get_children():
		var n := b as Node3D
		if n == null or n.get("width") == null or n.get("depth") == null:
			continue
		var hw := float(n.get("width")) * 0.5
		var hd := float(n.get("depth")) * 0.5
		var o := n.global_transform * Vector3.ZERO
		var box := Rect2(o.x, o.z, 0, 0)
		for c: Vector3 in [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(hw, 0, hd)]:
			var w := n.global_transform * c
			box = box.expand(Vector2(w.x, w.z))
		_keep_out.append(box.grow(KEEP_OUT_MARGIN))


## The root tunnel to the deep Everfree (world/deep_everfree.gd): nothing grows in it.
const ROOTS := [Rect2(82.0, 104.0, 10.0, 16.0), Rect2(89.0, 116.0, 17.0, 23.0),
	# The mine in the north-east foot (world/crystal_caves.gd).
	Rect2(76.0, -120.0, 34.0, 27.0), Rect2(96.0, -128.0, 18.0, 16.0),
	# And the toll arch over the river's end (world/tide_beach.gd).
	Rect2(124.0, -18.5, 14.0, 17.5), Rect2(144.7, -18.5, 2.0, 2.0), Rect2(151.9, -27.5, 2.0, 2.0),
	# And the cleft at the end of the East Field's path (world/ghastly_gorge.gd).
	Rect2(117.0, 21.0, 12.0, 18.0), Rect2(126.0, 9.0, 32.0, 26.0)]


func _in_keep_out(box: AABB) -> bool:
	var r := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if RnlLayout.active and ROOTS.any(func(k: Rect2) -> bool: return k.intersects(r, true)):
		return true
	for k: Rect2 in _keep_out:
		if k.intersects(r, true):
			return true
	return false


## THE VALLEY'S EXTRA SCENERY (docs/MAP_AUDIT.md): more copies of the map's own trees, bushes,
## flowers, rocks and hay where the meadows and the foot of the hills were bare, baked by
## scenes/test/valley_dress_bake.gd into rows of [key, x, z, dy over the ground, yaw, scale].
const DRESSING := "res://world/data/valley_dressing.json"
const EDGE_ROWS := "res://world/data/valley_edge.json"
## The rims of the big clearings (RnlLayout.GLADES): tools/world_scan/glades.py.
const GLADE_ROWS := "res://world/data/valley_glades.json"
const ROCK_ROWS := "res://world/data/valley_rocks.json"
const DRESS_CHUNK := 96.0
const DRESS_RANGE := 190.0
## Baked rows left out (round 3), by key prefix: the big fallen log (a slab by the lens in
## north_meadow2) and the Everfree ground plants, which read as heaps of jagged low-poly shards
## in the open meadow (hollow2).
const DRESS_SKIP := ["rnl_bigtreelog", "ss_everfree_plant"]


func _dress(meshes: Dictionary, holder: Node3D, solids: StaticBody3D) -> void:
	var c := BootClock.now()
	if not FileAccess.file_exists(DRESSING) or not RnlLayout.active \
			or OS.get_cmdline_user_args().has("--no-dressing"):
		return
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(DRESSING))
	if not rows is Array:
		return
	# THE EDGE IS A HEDGE: where a wall holds the edge of the valley and nothing stood there, she ran on the
	# spot against the air. tools/world_scan/edge.py plants these along it.
	var edge: Variant = JSON.parse_string(FileAccess.get_file_as_string(EDGE_ROWS))
	if edge is Array:
		(rows as Array).append_array(edge)
	var rims: Variant = JSON.parse_string(FileAccess.get_file_as_string(GLADE_ROWS))
	if rims is Array:
		(rows as Array).append_array(rims)
	c = BootClock.lap("dress (in) json", c)
	# One MultiMesh per prop per DRESS_CHUNK square, each culled past DRESS_RANGE, so the
	# hundreds of belt trees are only drawn near the player.
	var by_key := {}
	for r: Array in rows:
		var ck := "%s@%d,%d" % [r[0], floori(float(r[1]) / DRESS_CHUNK), floori(float(r[2]) / DRESS_CHUNK)]
		if not by_key.has(ck):
			by_key[ck] = []
		by_key[ck].append(r)
	# THE ROCKS (2026-12-25): the grass wall over the river by the east bridge has rock for its face, and behind the towers
	# of the beach's arch the way in to the hill is shut. [prop, x, y, z, turn, size], y their foot. They are solid.
	var rocks: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROCK_ROWS))
	if rocks is Array:
		for r: Array in rocks:
			by_key.get_or_add("%s@rocks" % r[0], []).append([r[0], r[1], r[3], float(r[2]) - surface_at(float(r[1]), float(r[3])), r[4], r[5]])
	var n := 0
	for ck: String in by_key:
		var key := ck.get_slice("@", 0)
		if DRESS_SKIP.any(func(k: String) -> bool: return key.begins_with(k)):
			continue
		var mesh: Mesh = meshes.get(key)
		if mesh == null or not placements.has(key):
			continue
		var entry: Dictionary = placements[key]
		var lo := _vec(entry.aabb[0])
		var hi := _vec(entry.aabb[1])
		var size := (hi - lo).abs()
		var list: Array = (by_key[ck] as Array).filter(func(r: Array) -> bool:
			return not _in_keep_out(AABB(Vector3(float(r[1]), 0.0, float(r[2])), Vector3.ZERO)) \
				and not in_house(Vector2(float(r[1]), float(r[2]))) \
				and not RnlLayout.in_glade(float(r[1]), float(r[2]), key) \
				and seat(dressing_xf(r, mesh, key).origin) != null)
		if list.is_empty():
			continue
		c = BootClock.now()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			var xf := dressing_xf(list[i], mesh, key)
			mm.set_instance_transform(i, xf)
			c = BootClock.lap("dress (in) place", c)
			_collider(solids, xf, lo, hi, size, key.to_lower().contains("tree"), mesh, key)
			c = BootClock.lap("dress (in) collider", c)
			if key.to_lower().contains("tree"):
				_canopy(xf, mesh)
				c = BootClock.lap("dress (in) canopy", c)
			n += 1
		if PlacedScript.none:
			PlacedScript.keep(mm, list.map(func(r: Array) -> Transform3D: return dressing_xf(r, mesh, key)))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = key + "_dressing"
		mmi.multimesh = mm
		mmi.visibility_range_end = DRESS_RANGE
		holder.add_child(mmi)
		c = BootClock.lap("dress (in) add", c)
	print("RNL_DRESSING %d in %d chunks" % [n, by_key.size()])


## THE LENS STOPS AT THE LEAVES (docs/MAP_AUDIT.md): the trees only stop the player at the
## trunk, so the camera swung through their crowns and filled the screen with one giant leaf and
## a branch (the square, the orchard). Each crown gets a ball on the CANOPY layer, which only the
## camera probes (camera_rig.gd probe_mask), the way the old map's trees had theirs.
var _canopy_body: StaticBody3D
var _loose := false


func _canopy(xf: Transform3D, mesh: Mesh) -> void:
	if _canopy_body == null:
		_canopy_body = StaticBody3D.new()
		_canopy_body.name = "PropCanopy"
		_canopy_body.collision_layer = LayersScript.CANOPY
		_canopy_body.collision_mask = 0
		# Round 3: the lens passes the crowns too (see _trunks_body): stopped at a small tree's
		# crown ball right behind her, it pulled in to her head and she vanished (square_s).
		# The leaves near the lens screen-door away instead (toon.gdshader foliage).
		_canopy_body.add_to_group(&"lens_passes")
		if not _loose:
			add_child(_canopy_body)
	var box := xf * mesh.get_aabb()
	if box.size.y < 2.0:
		return  # a sapling or a stump: nothing to sink into
	var r := minf(minf(box.size.x, box.size.z) * 0.5, box.size.y * 0.4) * 0.85
	var ball := SphereShape3D.new()
	ball.radius = r
	var c := box.get_center()
	# Straight onto the body, no node each: 1,665 of them took a second of every boot.
	var owner_id := _canopy_body.create_shape_owner(_canopy_body)
	_canopy_body.shape_owner_set_transform(owner_id, Transform3D(Basis(), Vector3(c.x, box.end.y - r * 1.05, c.z)))
	_canopy_body.shape_owner_add_shape(owner_id, ball)


func _collider(solids: StaticBody3D, t: Transform3D, lo: Vector3, hi: Vector3, size: Vector3,
		is_tree: bool, mesh: Mesh, key: String) -> void:
	# Flowers in the grass stop nopony (2026-12-27): a cluster of them is 8 m across and lies flat, so on a slope it stuck out
	# of the hill at the height of her head, and she ran into nothing (the way to the Running of the Leaves).
	if key.contains("flower_cluster"):
		return
	var scale := t.basis.get_scale()
	var foot := size.x * scale.x * size.y * scale.z
	# Big or long things take their real shape, not a box: the six hills that ring the valley
	# (330 x 290 m each), the floating Cloudominium, the long L-shaped orchard fence.
	if (foot > MESH_SOLID_FOOT and not is_tree) or foot > 300.0 or (key.contains("fence") and foot > 20.0):
		var tri := CollisionShape3D.new()
		tri.shape = _trimesh(mesh, key.contains("tent"))
		tri.transform = t
		solids.add_child(tri)
		return
	# A fallen log is low but long: without a box she walked into it and the lens met a flat
	# brown slab (docs/MAP_AUDIT.md round 3, north_meadow2).
	var is_log := key.contains("treelog")
	var hard := FURNITURE.any(func(w: String) -> bool: return key.contains(w))
	if not is_log and (size.z * scale.y < (FURNITURE_MIN if hard else SOLID_MIN_HEIGHT) \
			or minf(size.x * scale.x, size.y * scale.z) < (FURNITURE_MIN if hard else SOLID_MIN_FOOT)):
		return
	var shape := CollisionShape3D.new()
	if is_tree and not is_log:
		var cyl := CylinderShape3D.new()
		var fit := _trunk_fit(mesh, scale.x)
		cyl.radius = float(fit[1])
		cyl.height = 2.5
		shape.shape = cyl
		shape.transform = Transform3D(Basis(), t * (fit[0] as Vector3) + Vector3(0, 1.25, 0))
		_trunks_body().add_child(shape)
		return
	else:
		# (A fallen log is hollow and lies along the ground: its box is right for it.)
		var hull := _snug(mesh, (surface_at(t.origin.x, t.origin.z) + SNUG_TOP - t.origin.y) / scale.y, scale) if not is_log else null
		if hull != null:
			shape.shape = hull
			shape.transform = Transform3D(t.basis.orthonormalized(), t.origin)
			solids.add_child(shape)
			return
		var box := BoxShape3D.new()
		# The local AABB in Godot axes: (x, z, -y) of Blender's.
		var glo := Vector3(lo.x, lo.z, -hi.y)
		var ghi := Vector3(hi.x, hi.z, -lo.y)
		box.size = (ghi - glo).abs() * scale
		shape.shape = box
		var centre := (glo + ghi) * 0.5
		shape.transform = Transform3D(t.basis.orthonormalized(), t * centre)
	solids.add_child(shape)


## THE LENS PASSES A TRUNK (docs/MAP_AUDIT.md round 3, square_s): with her back to a tree the
## lens stopped at the bark, pulled in to her head and hid her. The trunks stop her as before
## (PROPS), but sit on a body of their own in the `lens_passes` group, which the camera rig
## leaves out of its sweeps; toon.gdshader's see-through tube then cuts the bark between them.
var _trunk_body: StaticBody3D


func _trunks_body() -> StaticBody3D:
	if _trunk_body == null:
		_trunk_body = StaticBody3D.new()
		_trunk_body.name = "TreeTrunks"
		_trunk_body.collision_layer = LayersScript.PROPS
		_trunk_body.collision_mask = 0
		_trunk_body.add_to_group(&"lens_passes")
		if not _loose:
			add_child(_trunk_body)
	return _trunk_body


## Source blend brushes: the second texture, mixed in by the vertex weight (toon.gdshader use_blend).
func _wear_blends(root: Node) -> void:
	var blends: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "blends.json"))
	if not blends is Dictionary:
		return
	var done := {}
	var names := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src != null:
				names[src.resource_name] = mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR
			if src == null or not (blends as Dictionary).has(src.resource_name):
				continue
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null:
				continue
			if not done.has(m):
				var spec: Dictionary = blends[src.resource_name]
				var tex := load(DIR + "blend/" + String(spec.b)) as Texture2D
				if tex != null:
					m.set_shader_parameter(&"use_blend", true)
					m.set_shader_parameter(&"blend_crisp", bool(spec.crisp))
					m.set_shader_parameter(&"blend_texture", tex)
				done[m] = true
	print("RNL_BLENDS applied=%d ground_mats=%s" % [done.size(), names])


## THE TOWN'S PAVING (docs/MAP_AUDIT.md M1). RnL paves the square and the streets with a
## "cartoon concrete" that is a flat mint grey; under the game's light it read as a washed-out
## pale green sheet with a few white blots (owner 2026-12-17: "why does the floor look weird like
## that"). Both places it shows, the concrete brush itself and the grass brushes that blend into
## it, take warm toon flagstones instead (tools/textures/town_paving.py), at one stone size.
const PAVING := "res://assets/ground/town_paving.png"
const POOL_RIM := "canterlot_wall_bwchecker"
const CONCRETE := "rnl_ponyville_cartoon_concrete"
## Stones about 0.7 m across (the concrete's UVs repeat every ~10 m; 1.6 repeats there).
const PAVING_REPEAT := 1.6


func _pave_town(root: Node) -> void:
	var tex := load(PAVING) as Texture2D
	if tex == null:
		return
	var blends: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "blends.json"))
	var done := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var m := mi.get_active_material(i) as ShaderMaterial
			if src == null or m == null or done.has(m):
				continue
			var name := String(src.resource_name)
			if name.contains(POOL_RIM):
				# The pool's rim (world/pools.gd): stone, where a black and white test card was.
				m.set_shader_parameter(&"albedo_texture", tex)
				m.set_shader_parameter(&"albedo", Color(1.0, 0.98, 0.94))
				m.set_shader_parameter(&"albedo_uv_scale", 0.195 / 3.125 * PAVING_REPEAT)
				done[m] = true
			elif name.contains(CONCRETE):
				m.set_shader_parameter(&"albedo_texture", tex)
				m.set_shader_parameter(&"albedo", Color.WHITE)
				m.set_shader_parameter(&"albedo_uv_scale", PAVING_REPEAT)
				done[m] = true
			elif blends is Dictionary and (blends as Dictionary).has(name) \
					and String(blends[name].b).contains(CONCRETE):
				m.set_shader_parameter(&"blend_texture", tex)
				# The grass brushes repeat every ~5 m, the concrete every ~10 m.
				m.set_shader_parameter(&"blend_uv_scale", 0.5 * PAVING_REPEAT)
				done[m] = true
	print("RNL_PAVED %d" % done.size())


## THE MEADOW'S GRASS (docs/MAP_AUDIT.md M11). RnL's grass textures are flat fills, so the
## open ground read as one pale lime wash under the noon sun, and the far hills as mint. Every
## grass brush (the valley floor, the town's verges, the hills that ring it) takes a deeper
## base and world-space patches and tufts (toon.gdshader ground_paint).
const GRASS_TINT := Color(0.76, 0.83, 0.69)
const GRASS_VAR := 1.0
const GRASS_MARKS := 1.0
const GRASS_SHEET := preload("res://assets/ground/grass_blades.png")
## The grass's shadow side is filled lighter than a prop's (0.34): the deeper base under the low
## dusk fill went a muddy olive across every shadowed meadow.
const GRASS_SHADOW_FILL := 0.48
var grass_mats: Array[ShaderMaterial] = []
## [from hue, reach, to hue, unused]: see toon.gdshader hue_remap.
const GRASS_TEAL_REMAP := Vector4(0.54, 0.085, 0.25, 0.0)


func _paint_grass(root: Node) -> void:
	var done := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var m := mi.get_active_material(i) as ShaderMaterial
			if src == null or m == null or done.has(m) or not String(src.resource_name).contains("grass"):
				continue
			m.set_shader_parameter(&"ground_var", GRASS_VAR)
			m.set_shader_parameter(&"ground_tint", GRASS_TINT)
			m.set_shader_parameter(&"ground_marks", GRASS_MARKS)
			m.set_shader_parameter(&"grass_sheet", GRASS_SHEET)
			m.set_shader_parameter(&"shadow_fill", GRASS_SHADOW_FILL)
			# The blue-teal grass brush (grass_noise_04, hue 0.55) blends into the north and edge
			# meadows as a pale teal sheet that read as shallow water (M16), and the paint's green
			# mask skipped it. Its texels turn to the meadow's own yellow green.
			m.set_shader_parameter(&"hue_remap", GRASS_TEAL_REMAP)
			# No ink round the pieces the meadow is laid from: every seam drew a hairline crack
			# across open grass (2026-12-22). The hills keep their skyline.
			if root.name == &"Ground":
				m.next_pass = null
			m.set_shader_parameter(&"hue_remap_sv", Vector2(1.3, 1.0))
			grass_mats.append(m)
			done[m] = true
	print("RNL_GRASS %d" % done.size())


## THE BACKDROP INSIDE THE VALLEY IS SOLID (docs/MAP_AUDIT.md M13). RnL's 3D skybox was
## converted at full scale, and part of it stands inside the walls: a row of skybox houses along
## the north meadows and some fifty small trees. None had a collider, so the player walked through
## them and the third-person lens swung inside a house. Each gets one: a house its own mesh, a
## tree a trunk and a crown ball (the lens only), as the map's own props have.
const BACKDROP_SOLID_RECT := Rect2(-150.0, -150.0, 300.0, 300.0)
var _backdrop_body: StaticBody3D
## The rails from the halt to the hill (world/appleloosa.gd PORTAL_X, RAIL_Z), and room for a train.
const TRACK := Rect2(-121.0, -44.0, 66.0, 4.0)
var backdrop_solids := 0


func _solid_backdrop(mi: MeshInstance3D) -> void:
	if mi.mesh == null or not RnlLayout.active:
		return
	var box := mi.global_transform * mi.get_aabb()
	var c := box.get_center()
	if not BACKDROP_SOLID_RECT.has_point(Vector2(c.x, c.z)) or maxf(box.size.x, box.size.z) > 20.0 \
			or box.size.y < 1.5 or box.position.y > surface_at(c.x, c.z) + 2.0:
		return
	if _backdrop_body == null:
		_backdrop_body = StaticBody3D.new()
		_backdrop_body.name = "BackdropSolids"
		_backdrop_body.collision_layer = LayersScript.PROPS
		_backdrop_body.collision_mask = 0
	var tree := false
	for si in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(si)
		if m != null and String(m.resource_name).contains("tree"):
			tree = true
	var shape := CollisionShape3D.new()
	if tree:
		var cyl := CylinderShape3D.new()
		var fit := _trunk_fit(mi.mesh, mi.global_basis.get_scale().x)
		cyl.radius = float(fit[1])
		cyl.height = 3.5
		shape.shape = cyl
		var foot := mi.global_transform * (fit[0] as Vector3)
		shape.position = Vector3(foot.x, surface_at(foot.x, foot.z) + 1.25, foot.z)
		if absf(foot.x - c.x) + absf(foot.z - c.z) > 0.6:
			print("RNL_TRUNK moved %.1f m at (%.0f,%.0f) r %.2f" % [Vector2(foot.x - c.x, foot.z - c.z).length(), foot.x, foot.z, cyl.radius])
		_canopy(mi.global_transform, mi.mesh)
	else:
		shape.shape = _trimesh(mi.mesh)
		shape.transform = mi.global_transform
	_backdrop_body.add_child(shape)
	backdrop_solids += 1


## THE PURPLE PEAKS STAY ON THE HORIZON (docs/MAP_AUDIT.md M12). The skybox's lavender
## snow-capped mountain is right for the far ring, but three small copies of it stand just past
## the north meadows, 45 m tall and 40 m off: a pastel pink cone beside the grass. Those three
## become green hills painted like the meadow (toon.gdshader ground_paint).
## And the snow mountain whose bare foot starts just past the north field's fence: from the Night
## Meadow it filled the north sky as one flat pale blue slab, bright even at night (2026-12-21).
const NEAR_MOUNTAINS := {"skybox_mountain_02": 150.0, "skybox_mountain_01": 250.0}
const NEAR_MOUNTAIN_RANGE := 260.0
const NEAR_MOUNTAIN_GREEN := Color(0.50, 0.70, 0.30)


func _green_near_mountain(mi: MeshInstance3D) -> void:
	if mi.mesh == null or not RnlLayout.active:
		return
	var box := mi.global_transform * mi.get_aabb()
	var c := box.get_center()
	# The two widest lavender peaks reach right over the valley's west: their foot is 160 m off, and
	# they stood in every sky as one flat purple wedge with a ruled edge (Derpy's film, 2026-12-22).
	var skin: Material = mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null
	if skin != null and String(skin.resource_name).contains("skybox_mountain_02") and box.size.x > 600.0 \
			and Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(60.0).has_point(Vector2(-60, 0)):
		print("RNL_WORLD wide peak hidden: ", mi.name)
		mi.visible = false
		return
	if Vector2(c.x, c.z).length() > NEAR_MOUNTAIN_RANGE:
		return
	# The snow mountain behind the north field is a peak drawn to be seen from kilometres off: up
	# close it is a wall 136 m high with upright sides, whatever its color. Gone (2026-12-22).
	# So is the one behind the south hills, 137 m from the Market.
	var first := skin
	if first != null and ((String(first.resource_name).contains("skybox_mountain_01") \
			and box.size.x <= float(NEAR_MOUNTAINS["skybox_mountain_01"])) \
			or (String(first.resource_name).contains("skybox_mountain_03") and box.size.x <= 310.0)):
		mi.visible = false
		return
	for si in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(si)
		var m := mi.get_active_material(si) as ShaderMaterial
		if src == null or m == null:
			continue
		var near := false
		for kind: String in NEAR_MOUNTAINS:
			near = near or (String(src.resource_name).contains(kind) and box.size.x <= float(NEAR_MOUNTAINS[kind]))
		if not near:
			continue
		var g := m.duplicate() as ShaderMaterial
		g.set_shader_parameter(&"use_texture", false)
		g.set_shader_parameter(&"albedo", NEAR_MOUNTAIN_GREEN)
		g.set_shader_parameter(&"ground_var", GRASS_VAR)
		g.set_shader_parameter(&"ground_tint", GRASS_TINT)
		g.set_shader_parameter(&"shadow_fill", GRASS_SHADOW_FILL)
		mi.set_surface_override_material(si, g)
		grass_mats.append(g)


## A HILL SHE CAN REACH IS SOLID (playtest 2026-12-24: "you could see through the earth in some spots"). The near
## mountains come down inside the valley's edge, 1000 m2 of one of them, and she walked in through the
## slope: from in there it is not drawn, and the meadow lay open under the trees that stood on it.
func _solid_hill(mi: MeshInstance3D) -> void:
	if not mi.visible or not RnlLayout.active or mi.mesh.get_surface_count() == 0:
		return
	var skin := mi.mesh.surface_get_material(0)
	var box := mi.global_transform * mi.get_aabb()
	if skin == null or not String(skin.resource_name).contains("skybox_mountain") or box.size.x > 150.0 \
			or not RnlLayout.BOUNDS.intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
		return
	var body := StaticBody3D.new()
	body.name = "HillSolid"
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var tri := mi.mesh.create_trimesh_shape()
	tri.backface_collision = true
	shape.shape = tri
	body.add_child(shape)
	mi.add_child(body)


## The backdrop's Everfree canopy is one huge mesh lying over the flat ground south of town; the
## homestead stands there, so the triangles over a clearing are taken out. So are those over the
## river's south bank (docs/MAP_AUDIT.md M10): from there the lens looked up into the canopy's
## black underside and its pale skirt. And the edge of it in the hill behind Winsome Falls: blue corners stuck out of the slope
## (2026-12-31).
const CANOPY_CUTS := [Rect2(0.0, 95.0, 140.0, 30.0), Rect2(122.0, 82.0, 46.0, 32.0)]


static func _canopy_cut(x: float, z: float, canopy: bool) -> bool:
	if RnlLayout.cleared(x, z):
		return true
	if not canopy:
		return false
	for r: Rect2 in CANOPY_CUTS:
		if r.has_point(Vector2(x, z)):
			return true
	return false


func _clear_canopy(mi: MeshInstance3D) -> void:
	var box := mi.global_transform * mi.get_aabb()
	var hit := false
	for r: Rect2 in RnlLayout.CLEARINGS + CANOPY_CUTS:
		if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).intersects(r):
			hit = true
	if not hit or not RnlLayout.active:
		return
	if not mi.mesh is ArrayMesh:
		return
	var xf := mi.global_transform
	var cut: Dictionary = _keep("canopy", mi.name, _canopy_kept.bind(mi.mesh, xf))
	if cut.is_empty():
		return
	var out: ArrayMesh = cut.mesh
	for si in out.get_surface_count():
		out.surface_set_material(si, mi.get_active_material(cut.from[si]))
	_mesh_names[out] = "backdrop " + str(mi.name)
	mi.mesh = out
	for si in out.get_surface_count():
		mi.set_surface_override_material(si, null)
	print("RNL_CANOPY cut %d triangles from %s" % [cut.removed, mi.name])


## `src` without the triangles _canopy_cut() takes: {mesh, from: the surface each of its own came
## from, removed}, or nothing when it loses none.
static func _canopy_kept(src: ArrayMesh, xf: Transform3D) -> Dictionary:
	var canopy := false
	for si in src.get_surface_count():
		var sm := src.surface_get_material(si)
		if sm != null and String(sm.resource_name).contains("everfree_canopy"):
			canopy = true
	var out := ArrayMesh.new()
	var from := PackedInt32Array()
	var removed := 0
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			for i in verts.size():
				idx.append(i)
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var c := xf * ((verts[idx[t]] + verts[idx[t + 1]] + verts[idx[t + 2]]) / 3.0)
			if _canopy_cut(c.x, c.z, canopy) and c.y > 0.5:
				removed += 1
				continue
			keep.append(idx[t])
			keep.append(idx[t + 1])
			keep.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		if keep.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		from.append(si)
	return {"mesh": out, "from": from, "removed": removed} if removed > 0 else {}


## The local bounds in Godot axes ((x, z, -y) of Blender's).
static func _local_aabb(lo: Vector3, hi: Vector3) -> AABB:
	var glo := Vector3(lo.x, lo.z, -hi.y)
	var ghi := Vector3(hi.x, hi.z, -lo.y)
	return AABB(glo, ghi - glo)


const TERRAFORM_FALLOFF := 25.0


func _crosses_clearing(box: AABB) -> bool:
	if not RnlLayout.active:
		return false
	var r := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	for c: Rect2 in RnlLayout.CLEARINGS:
		if r.intersects(c):
			return true
	return false


func _over_clearing(box: AABB) -> bool:
	if not RnlLayout.active:
		return false
	var r := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	for c: Rect2 in RnlLayout.CLEARINGS:
		if r.intersects(c.grow(TERRAFORM_FALLOFF)):
			return true
	return false


## THE HILLS GIVE WAY. Six 330 x 290 m hill meshes ring the valley and one of them rolls over the
## west meadow where the homestead stands; the height grid only knows the floor under it, so the
## Depot came out half buried and the pens on a slope. This instance gets its own copy of the hill,
## subdivided (the source is ~220 triangles) and pressed down to the floor inside each clearing,
## easing back up over TERRAFORM_FALLOFF metres. Only ever lowered, never raised.
func _terraform(holder: Node3D, solids: StaticBody3D, mesh: Mesh, xf: Transform3D, key: String) -> void:
	var made: Dictionary = _keep("hill", "%s %s" % [key, xf.origin], _pressed_hill.bind(mesh, xf))
	var out: ArrayMesh = made.mesh
	for si in out.get_surface_count():
		out.surface_set_material(si, mesh.surface_get_material(si))
	var mi := MeshInstance3D.new()
	mi.name = key + "_terraformed"
	mi.mesh = out
	mi.transform = xf
	holder.add_child(mi)
	var tri := CollisionShape3D.new()
	tri.shape = made.solid
	tri.transform = xf
	solids.add_child(tri)
	print("RNL_TERRAFORM %s at %s lowered %d vertices" % [key, xf.origin, made.moved])


## {mesh, solid, moved}: `mesh` standing at `xf`, split finer and pressed down in the clearings.
func _pressed_hill(mesh: Mesh, xf: Transform3D) -> Dictionary:
	var inv := xf.affine_inverse()
	var out := ArrayMesh.new()
	var moved := 0
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var tris := _subdivided(arr, 3)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Dictionary in tris:
			var w: Vector3 = xf * (v.p as Vector3)
			var t := 1.0
			for c: Rect2 in RnlLayout.CLEARINGS:
				var d := _rect_distance(c, Vector2(w.x, w.z))
				t = minf(t, smoothstep(0.0, TERRAFORM_FALLOFF, d))
			if t < 1.0:
				var floor_y := surface_at(w.x, w.z) - 0.25
				var y := lerpf(floor_y, w.y, t)
				if y < w.y:
					w.y = y
					moved += 1
			if v.has("uv"):
				st.set_uv(v.uv)
			if v.has("c"):
				st.set_color(v.c)
			st.add_vertex(inv * w)
		st.generate_normals()
		st.commit(out)
	return {"mesh": out, "solid": out.create_trimesh_shape(), "moved": moved}


static func _rect_distance(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
	var dz := maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y)
	return sqrt(dx * dx + dz * dz)


## A triangle list (one Dictionary per corner: p, uv, c) split 1-to-4, `levels` times.
static func _subdivided(arr: Array, levels: int) -> Array:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: Variant = arr[Mesh.ARRAY_TEX_UV]
	var cols: Variant = arr[Mesh.ARRAY_COLOR]
	var idx: Variant = arr[Mesh.ARRAY_INDEX]
	var order := PackedInt32Array()
	if idx != null and (idx as PackedInt32Array).size() > 0:
		order = idx
	else:
		for i in verts.size():
			order.append(i)
	var tris: Array = []
	for i in order:
		var v := {"p": verts[i]}
		if uvs != null and (uvs as PackedVector2Array).size() > 0:
			v["uv"] = (uvs as PackedVector2Array)[i]
		if cols != null and (cols as PackedColorArray).size() > 0:
			v["c"] = (cols as PackedColorArray)[i]
		tris.append(v)
	for l in levels:
		var nxt: Array = []
		for t in range(0, tris.size(), 3):
			var a: Dictionary = tris[t]
			var b: Dictionary = tris[t + 1]
			var c: Dictionary = tris[t + 2]
			var ab := _mid(a, b)
			var bc := _mid(b, c)
			var ca := _mid(c, a)
			nxt.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
		tris = nxt
	return tris


static func _mid(a: Dictionary, b: Dictionary) -> Dictionary:
	var m := {"p": ((a.p as Vector3) + (b.p as Vector3)) * 0.5}
	if a.has("uv"):
		m["uv"] = ((a.uv as Vector2) + (b.uv as Vector2)) * 0.5
	if a.has("c"):
		m["c"] = (a.c as Color).lerp(b.c as Color, 0.5)
	return m


static func _vec(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _load_heights() -> void:
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "height.json"))
	if meta == null:
		return
	h_origin = Vector2(meta.origin[0], meta.origin[1])
	h_step = float(meta.step)
	h_nx = int(meta.nx)
	h_ny = int(meta.ny)
	heights = FileAccess.get_file_as_bytes(DIR + "height.bin").to_float32_array()
	if heights.is_empty():
		# An export without height.bin (export_presets include_filter) has a valley with no
		# level pads: the homestead on a slope, the pens tilted. Loud, not silent.
		push_error("RNL: height.bin missing or empty; the ground will not be leveled")


## Ground height at Godot (x, z), bilinear over the baked grid.
## LEVEL PADS. The west meadow the homestead stands on rises 2 to 6 m toward the hills, so a
## building seated at its origin came out half buried on its uphill side and the pens sat on a
## slope. Each clearing gets one pad height (the median of the grid inside it); the grid and the
## ground mesh are both pressed to it inside the clearing and eased back over PAD_FALLOFF metres.
const PAD_FALLOFF := 22.0
var _pads: Array = []  # [Rect2, pad height]
## The grid as it came from the map, before the pads: meshes and props move by the grid's
## change at their spot (pad_delta), so stacked ground pieces keep their gaps (pressing them all
## to one height made them z-fight: the flicker by the signpost) and props stay seated.
var _raw_heights := PackedFloat32Array()


func _level_pads() -> void:
	_pads.clear()
	if not RnlLayout.active or heights.is_empty():
		return
	for c: Rect2 in RnlLayout.CLEARINGS:
		var hs: Array = []
		for x in range(int(c.position.x), int(c.end.x), 2):
			for z in range(int(c.position.y), int(c.end.y), 2):
				hs.append(surface_at(x, z))
		hs.sort()
		_pads.append([c, float(hs[hs.size() / 2])])
	_raw_heights = heights.duplicate()
	# Only the grid under a pad and its falloff: the rest of the map stays as it is.
	for pad: Array in _pads:
		var r := (pad[0] as Rect2).grow(PAD_FALLOFF + h_step)
		var i0 := clampi(int(floor((r.position.x - h_origin.x) / h_step)), 0, h_nx)
		var i1 := clampi(int(ceil((r.end.x - h_origin.x) / h_step)) + 1, 0, h_nx)
		var j0 := clampi(int(floor((-r.end.y - h_origin.y) / h_step)), 0, h_ny)
		var j1 := clampi(int(ceil((-r.position.y - h_origin.y) / h_step)) + 1, 0, h_ny)
		for j in range(j0, j1):
			for i in range(i0, i1):
				var k := j * h_nx + i
				heights[k] = _padded(h_origin.x + i * h_step, -(h_origin.y + j * h_step), _raw_heights[k])
	print("RNL_PADS ", _pads)


func _padded(x: float, z: float, y: float) -> float:
	for pad: Array in _pads:
		var d := _rect_distance(pad[0], Vector2(x, z))
		if d < PAD_FALLOFF:
			return lerpf(float(pad[1]), y, smoothstep(0.0, PAD_FALLOFF, d))
	return y


var _trunks: Dictionary = {}


## WHERE THE TRUNK IS, in the mesh's own space. The map's trees are not modelled round their
## origin (the Sweet Apple trees' trunks stand a metre or more off it), so a collider or a spot
## at the origin was in the wrong place: you bumped into air and walked through the bark. The
## middle of the mesh's lowest fifth is the trunk.
func _trunk_offset(mesh: Mesh, key: String) -> Vector3:
	if not _trunks.has(key):
		_trunks[key] = _keep("trunk offset", key, _find_trunk_offset.bind(mesh))
	return _trunks[key]


static func _find_trunk_offset(mesh: Mesh) -> Vector3:
	var lo := INF
	var hi := -INF
	var all := PackedVector3Array()
	for si in mesh.get_surface_count():
		var v: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		all.append_array(v)
	for v in all:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var cut := lo + (hi - lo) * 0.2
	var sum := Vector3.ZERO
	var n := 0
	for v in all:
		if v.y <= cut:
			sum += Vector3(v.x, 0.0, v.z)
			n += 1
	return sum / n if n > 0 else Vector3.ZERO


## The trunk at her height, for a tree standing at `scale`: [its middle in the mesh's own space,
## its radius in metres]. Taken from the bark (the "trunk" material) in the first 1.4 m, so a
## leaning or wide old tree is solid where it is drawn (playtest 2026-12-21 N20: "east side of the
## map ... you can walk through the bottom": the backdrop's Everfree trees had a thin post under
## the middle of their crowns, metres from the trunk).
var _trunk_fits := {}
var _barks := {}
## Sizes within this of each other share one measurement. Every belt tree has a size of its own,
## and measuring each one anew (its mesh read back from the graphics card) was 3 s of every boot.
const FIT_STEP := 1.06


func _trunk_fit(mesh: Mesh, scale: float) -> Array:
	var step := roundi(log(maxf(scale, 0.0001)) / log(FIT_STEP))
	var key := [mesh, step]
	if not _trunk_fits.has(key):
		_trunk_fits[key] = _keep("trunk fit", "%s:%d" % [_name_of(mesh), step], func() -> Array:
			return _measure_trunk(_bark(mesh), pow(FIT_STEP, step)))
	var fit: Array = _trunk_fits[key]
	return [fit[0], clampf(float(fit[1]) * scale, TRUNK_RADIUS, TRUNK_RADIUS_MAX)]


## The mesh's trunk (all of it if nothing is called a trunk), three corners a triangle, read once.
func _bark(mesh: Mesh) -> PackedVector3Array:
	if _barks.has(mesh):
		return _barks[mesh]
	var bark := PackedVector3Array()
	var all := PackedVector3Array()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		var tris := v
		if idx != null and not (idx as PackedInt32Array).is_empty():
			tris = PackedVector3Array()
			for k in (idx as PackedInt32Array):
				tris.append(v[k])
		var m := mesh.surface_get_material(si)
		all.append_array(tris)
		if m != null and String(m.resource_name).contains("trunk"):
			bark.append_array(tris)
	_barks[mesh] = all if bark.is_empty() else bark
	return _barks[mesh]


## Where the level `y` cuts the triangles.
static func _cut_at(tris: PackedVector3Array, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for t in range(0, tris.size() - 2, 3):
		for k in 3:
			var a := tris[t + k]
			var b := tris[t + (k + 1) % 3]
			if (a.y < y) != (b.y < y):
				out.append(a.lerp(b, (y - a.y) / (b.y - a.y)))
	return out


## [middle, radius per unit of scale]: the bark between her knees and her ears. Its roots spread three
## times as wide at the ground, and measured with them a tree stopped her most of a metre short of
## itself (playtest 2026-12-24: "a lot of things invisible to us that we're working around").
func _measure_trunk(bark: PackedVector3Array, scale: float) -> Array:
	var lo := INF
	for v in bark:
		lo = minf(lo, v.y)
	# Some stand with their roots half a metre in the lawn, others on top of it: the narrowest of four
	# levels is the trunk, whichever it is.
	var best := []
	for up: float in [0.7, 1.1, 1.5, 1.9]:
		var fit := _round_of(_cut_at(bark, lo + up / scale))
		if fit[1] > 0.0 and (best.is_empty() or fit[1] < best[1]):
			best = fit
	return _round_of(bark) if best.is_empty() else [best[0], best[1] * 1.1]


## [middle, radius] of `pts` seen from above, leaving out the odd root or twig.
static func _round_of(pts: PackedVector3Array) -> Array:
	if pts.size() < 6:
		return [Vector3.ZERO, 0.0]
	var xs := []
	var zs := []
	for v in pts:
		xs.append(v.x)
		zs.append(v.z)
	var mid := Vector3((_part(xs, 0.05) + _part(xs, 0.95)) * 0.5, 0.0, (_part(zs, 0.05) + _part(zs, 0.95)) * 0.5)
	var off := []
	for i in xs.size():
		off.append(Vector2(xs[i] - mid.x, zs[i] - mid.z).length())
	return [mid, _part(off, 0.7)]


## AS WIDE AS IT IS DRAWN. A lamppost's box was as wide as its lantern and a boulder's as its corners, so
## she stopped half a metre off either. What stands in her way now is the hull of the prop's own shape
## from its foot to SNUG_TOP over the ground there; {of the mesh, up to `top` in its own height}.
const SNUG_TOP := 2.6
var _snugs := {}


func _snug(mesh: Mesh, top: float, scale: Vector3) -> Shape3D:
	var step := ceili(top * scale.y / 0.5)
	var key := [mesh, step, scale.snapped(Vector3.ONE * 0.001 * maxf(scale.y, 0.001))]
	if not _snugs.has(key):
		var pts: PackedVector3Array = _keep("snug", "%s:%d:%.5f" % [_name_of(mesh), step, scale.y], func() -> PackedVector3Array:
			return _hull_points(_bark(mesh), step * 0.5 / scale.y))
		var hull := ConvexPolygonShape3D.new()
		var sized := PackedVector3Array()
		for p in pts:
			sized.append(p * scale)
		hull.points = sized
		_snugs[key] = hull if sized.size() >= 4 else null
	return _snugs[key]


## The outermost points of `tris` under `top`, in sixteen directions at each of six heights.
static func _hull_points(tris: PackedVector3Array, top: float) -> PackedVector3Array:
	var lo := INF
	var hi := -INF
	for v in tris:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	hi = minf(hi, top)
	var out := PackedVector3Array()
	if hi - lo < 0.0001:
		return out
	for band in 6:
		var y := lerpf(lo, hi, (band + (0.02 if band == 0 else 0.0) - (0.02 if band == 5 else 0.0)) / 5.0)
		var ring := _cut_at(tris, y)
		if ring.is_empty():
			continue
		for a in 16:
			var d := Vector3(cos(a * TAU / 16.0), 0.0, sin(a * TAU / 16.0))
			var best := ring[0]
			for v in ring:
				if v.dot(d) > best.dot(d):
					best = v
			if not out.has(best):
				out.append(best)
	return out


## What `share` of `a` lies under.
static func _part(a: Array, share: float) -> float:
	var b := a.duplicate()
	b.sort()
	return b[clampi(int(b.size() * share), 0, b.size() - 1)]


## The standing tree nearest `p` within `radius`, or Vector3.INF. `apple` prefers the orchard's.
func tree_near(p: Vector3, radius: float) -> Vector3:
	var best := Vector3.INF
	var bd := radius * radius
	for t in tree_spots:
		var d := Vector2(t.x - p.x, t.z - p.z).length_squared()
		if d < bd and not _felled.has(t):
			bd = d
			best = t
	return best


## A TREE THAT SOMETHING HANGS ON IS NEVER GONE (owner 2026-12-26: "getting close just hide tree then she's floating").
## Every tree screen-doors away near the lens, bark and all (toon.gdshader `foliage`, and the tube to the player). This is
## the same trunk and boughs once more, in the same place, in a bark that does not: the leaves go, the wood stays. `at` is the
## tree's foot (tree_near); it goes where `under` goes. Null where there is no such tree, or no picture.
func bark_stays(at: Vector3, under: Node3D) -> Node3D:
	var tree := _tree_at(at) if not PlacedScript.none else []
	if tree.is_empty():
		return null
	var own := MeshInstance3D.new()
	own.name = "Bark"
	own.mesh = tree[0]
	own.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(own)
	own.global_transform = tree[1]
	for s in own.mesh.get_surface_count():
		var was := own.mesh.surface_get_material(s) as ShaderMaterial
		var wood := was != null and String(was.resource_name).contains("trunk")
		own.set_surface_override_material(s, _kept_bark(was) if wood else _nothing())
	own.set_instance_shader_parameter(&"see_exempt", 1.0)
	return own


## Where the bark you see is, on the side toward `way`, `high` over the tree's foot; INF where there is none. (What stops
## you is a post in the middle of it, thinner than the tree.)
func bark_face(at: Vector3, way: Vector3, high: float) -> Vector3:
	var tree := _tree_at(at)
	if tree.is_empty():
		return Vector3.INF
	# (The wood of it, not the leaves.)
	var mesh := tree[0] as Mesh
	var wood := PackedVector3Array()
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s)
		if mat == null or not String(mat.resource_name).contains("trunk"):
			continue
		var a := mesh.surface_get_arrays(s)
		var v := a[Mesh.ARRAY_VERTEX] as PackedVector3Array
		if a[Mesh.ARRAY_INDEX] == null:
			wood.append_array(v)
		else:
			for i: int in a[Mesh.ARRAY_INDEX]:
				wood.append(v[i])
	var solid := TriangleMesh.new()
	if wood.is_empty() or not solid.create_from_faces(wood):
		return Vector3.INF
	var back := (tree[1] as Transform3D).affine_inverse()
	var out := (way * Vector3(1, 0, 1)).normalized()
	var mid := at + Vector3(0, high, 0)
	# (The foot the map gives can be at its edge: the middle is that of the lines that way that meet wood.)
	var side := out.cross(Vector3.UP)
	var met := []
	for k in range(-9, 10):
		var from := mid + side * k * 0.1
		var hit := solid.intersect_segment(back * (from + out * 2.5), back * (from - out * 0.9))
		if not hit.is_empty():
			var p := (tree[1] as Transform3D) * (hit.position as Vector3)
			if (p - mid).dot(out) < 0.95:
				met.append(p)
	return met[met.size() / 2] if not met.is_empty() else Vector3.INF


## [mesh, where it stands] of the tree whose foot is `at` (tree_near); [] for none.
func _tree_at(at: Vector3) -> Array:
	if at == Vector3.INF or _loose:
		return []
	for m: MultiMeshInstance3D in get_node(^"Props").find_children("*tree*", "MultiMeshInstance3D", true, false):
		var key := String(_mesh_names.get(m.multimesh.mesh, ""))
		for i in m.multimesh.instance_count:
			var xf := m.global_transform * PlacedScript.at(m.multimesh, i)
			if absf(xf.origin.x - at.x) > 6.0 or absf(xf.origin.z - at.z) > 6.0:
				continue
			var foot := xf * _trunk_offset(m.multimesh.mesh, key)
			if Vector2(foot.x - at.x, foot.z - at.z).length() <= 0.4:
				return [m.multimesh.mesh, xf]
	return []


var _kept_barks := {}


func _kept_bark(was: ShaderMaterial) -> ShaderMaterial:
	if not _kept_barks.has(was):
		var own := was.duplicate() as ShaderMaterial
		own.set_shader_parameter(&"foliage", false)
		_kept_barks[was] = own
	return _kept_barks[was]


func _nothing() -> ShaderMaterial:
	if _hidden_mat == null:
		_hidden_mat = ShaderMaterial.new()
		_hidden_mat.shader = HIDDEN
	return _hidden_mat


## 0 inside a clearing, easing to 1 at PAD_FALLOFF and beyond.
func _pad_weight(x: float, z: float) -> float:
	var t := 1.0
	for pad: Array in _pads:
		t = minf(t, smoothstep(0.0, PAD_FALLOFF, _rect_distance(pad[0], Vector2(x, z))))
	return t


## A GRASS SHEET UNDER THE PADS. The map's ground is many pieces whose edges meet at
## T-junctions; moving their corners apart opened hairline seams that showed the sky and
## shimmered as the camera moved (owner 2026-12-15: "the earth in front of you flickers").
## A sheet following the levelled grid 6 cm down, in grass colour, closes every seam.
const UNDERLAY_GREEN := Color(0.8, 0.86, 0.38)


func _pad_underlay() -> void:
	if _pads.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "PadUnderlay"
	mi.mesh = _keep("underlay", "sheet", _underlay_sheet)
	# Far behind the grass, so only a true gap shows it: it also came up through the lawn in pale blots.
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/underlay.gdshader")
	m.set_shader_parameter(&"color", UNDERLAY_GREEN)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## WHERE THE MAP WAS TORN (playtest 2026-12-24: "you could see through the earth in some spots, and weird
## cliffs"). Past the edge of RnL's own playing field its lawn goes on in other sheets, up to 8 m higher or lower,
## with nothing between: under one you saw the water that lies below everything, and could walk in there.
## tools/world_scan/banks.py finds every such edge and writes a slope down from it to the next ground; here they
## are laid, in the grass of the sheet they hang from. {material: [four corners, x y z, ...]}
const BANKS := "res://world/data/valley_banks.json"


func _banks(ground: Node3D) -> void:
	if not RnlLayout.active or OS.get_cmdline_user_args().has("--no-banks"):
		return
	var by: Variant = JSON.parse_string(FileAccess.get_file_as_string(BANKS))
	if not by is Dictionary:
		push_error("RNL: %s is missing; the lawn has open edges" % BANKS)
		return
	var grass := {}
	# How much of the lawn's second grass is painted at each of its corners: a slope goes on in the same.
	var tones := {}
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m == null or not by.has(m.resource_name.get_file()):
				continue
			grass.get_or_add(m.resource_name.get_file(), m)
			var arr := mi.mesh.surface_get_arrays(i)
			if arr[Mesh.ARRAY_COLOR] == null:
				continue
			var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var tone: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for k in at.size():
				tones[Vector3i((mi.global_transform * at[k] * 10.0).round())] = tone[k]
	var out := ArrayMesh.new()
	for called: String in by:
		if not grass.has(called):
			push_error("RNL: no ground is called %s, its banks stay open" % called)
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v: Array = by[called]
		var tone := Color.BLACK
		for q in range(0, v.size(), 12):
			for k: int in 4:
				tone = tones.get(Vector3i((Vector3(v[q + k * 3], v[q + k * 3 + 1], v[q + k * 3 + 2]) * 10.0).round()), tone)
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p := Vector3(v[q + k * 3], v[q + k * 3 + 1], v[q + k * 3 + 2])
				st.set_color(tone)
				st.set_uv(Vector2(p.x + p.y * 0.5, p.z + p.y * 0.5) / 5.12)
				st.add_vertex(p)
		st.index()
		st.generate_normals()
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, grass.get(called))
	var mi := MeshInstance3D.new()
	mi.name = "Banks"
	mi.mesh = out
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = out.create_trimesh_shape()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(shape)
	mi.add_child(body)
	for line: Array in ([] if OS.get_cmdline_user_args().has("--no-overhangs") else OVERHANGS):
		body.add_child(_curtain(line))


## WHERE A CLIFF LEANS OUT OVER THE WATER (2026-12-25): by the east bridge the river bank hangs 2 m over its own foot,
## with a slope of ours standing a meter before it: a pocket she waded into, was wedged in and was pressed through the
## rock, which stops only what meets its front. A plain wall follows the lip, solid from both sides; not drawn.
const OVERHANGS := [
	[Vector2(94.9, -6.6), Vector2(95.6, -7.7), Vector2(96.5, -8.9), Vector2(97.5, -9.6), Vector2(98.5, -10.45), Vector2(99.5, -11.05),
	Vector2(101.5, -11.2), Vector2(103.5, -11.45), Vector2(105.5, -11.6), Vector2(106.5, -11.65), Vector2(107.5, -11.45), Vector2(108.5, -11.25),
	Vector2(109.5, -10.95), Vector2(110.5, -10.45), Vector2(111.2, -10.0), Vector2(111.8, -9.5)],
]


func _curtain(line: Array) -> CollisionShape3D:
	var faces := PackedVector3Array()
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var u := [Vector3(a.x, -3, a.y), Vector3(b.x, -3, b.y), Vector3(b.x, 4.3, b.y), Vector3(a.x, 4.3, a.y)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			faces.append(u[k])
	var wall := ConcavePolygonShape3D.new()
	wall.backface_collision = true
	wall.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.name = "Overhang"
	shape.shape = wall
	return shape


func _underlay_sheet() -> ArrayMesh:
	var step := maxf(h_step, 1.0)
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	for pad: Array in _pads:
		var r := (pad[0] as Rect2).grow(PAD_FALLOFF)
		var nx := int(ceil(r.size.x / step))
		var nz := int(ceil(r.size.y / step))
		# The heights once, with a rim of one more all round for the relief below.
		var w := nz + 3
		var hs := PackedFloat32Array()
		hs.resize((nx + 3) * w)
		for i in nx + 3:
			for j in w:
				hs[i * w + j] = surface_at(r.position.x + (i - 1) * step, r.position.y + (j - 1) * step)
		var base := verts.size()
		for i in nx + 1:
			for j in nz + 1:
				# Sunk by the bank's own relief: on a steep crumpled bank the height grid's
				# smooth sample stands above the brush's big flat triangles, and this pale
				# sheet broke through them in giant jagged shards (docs/MAP_AUDIT.md round 3,
				# the Night Meadow). A level pad has no relief and keeps the 6 cm.
				var at := (i + 1) * w + j + 1
				var hc := hs[at]
				var lo_h := minf(minf(minf(hs[at - 1], hs[at + 1]), minf(hs[at - w], hs[at + w])), hc)
				var hi_h := maxf(maxf(maxf(hs[at - 1], hs[at + 1]), maxf(hs[at - w], hs[at + w])), hc)
				verts.append(Vector3(r.position.x + i * step, hc - 0.06 - 1.5 * (hi_h - lo_h), r.position.y + j * step))
				if i < nx and j < nz:
					var a := base + i * (nz + 1) + j
					var b := a + nz + 1
					index.append_array(PackedInt32Array([a, b, b + 1, a, b + 1, a + 1]))
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var sheet := ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return sheet


## How far the pads moved the ground at (x, z): 0 away from every clearing.
func pad_delta(x: float, z: float) -> float:
	if _raw_heights.is_empty():
		return 0.0
	return _grid_at(heights, x, z) - _grid_at(_raw_heights, x, z)


func _level_mesh(mi: MeshInstance3D) -> void:
	if _pads.is_empty():
		return
	var src := mi.mesh as ArrayMesh
	var box := mi.global_transform * mi.get_aabb()
	var hit := false
	for pad: Array in _pads:
		if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).intersects((pad[0] as Rect2).grow(PAD_FALLOFF)):
			hit = true
	if src == null or not hit:
		return
	var out: ArrayMesh = _keep("level", mi.name, _levelled.bind(src, mi.global_transform, mi.name))
	if out == null:
		return
	for si in out.get_surface_count():
		out.surface_set_material(si, mi.get_active_material(si))
	mi.mesh = out
	for si in out.get_surface_count():
		mi.set_surface_override_material(si, null)


## The pool's rim stands RIM_UP over the water: it was a finger's width over it, level with the lawn.
const RIM_UP := 0.07


func _stone_rim(mi: MeshInstance3D) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null or src.get_surface_count() != 1 or src.surface_get_material(0) == null \
			or not String(src.surface_get_material(0).resource_name).contains(POOL_RIM):
		return
	var worn := mi.get_active_material(0)
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var xf := mi.global_transform
	var inv := xf.affine_inverse()
	var top := (xf * mi.get_aabb()).end.y
	for i in v.size():
		var w := xf * v[i]
		if w.y > top - 0.2:
			v[i] = inv * (w + Vector3(0, RIM_UP, 0))
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = out
	mi.set_surface_override_material(0, worn)


## `src` with its corners moved onto the pads, or null when none moves.
func _levelled(src: ArrayMesh, xf: Transform3D, called: String) -> ArrayMesh:
	var inv := xf.affine_inverse()
	var out := ArrayMesh.new()
	var moved := 0
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts.size():
			var w := xf * verts[v]
			# The pad's height here plus this vertex's own height above the old ground, squeezed
			# to -5..+1.5 cm inside the clearing (pen floors sit 2.5 cm up): stacked ground pieces keep their order (no z-fight)
			# but the map's bumps cannot poke up through the pens and paving.
			var res := w.y - _grid_at(_raw_heights, w.x, w.z)
			var t := _pad_weight(w.x, w.z)
			var y := surface_at(w.x, w.z) + lerpf(clampf(res, -0.05, 0.015), res, t)
			if absf(y - w.y) > 0.001:
				w.y = y
				verts[v] = inv * w
				moved += 1
		arr[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if moved == 0:
		return null
	print("RNL_PAD_MESH %s moved %d" % [called, moved])
	return out


## Where a hoof stands: the ground, or the hidden floor under the water (world/wade.gd).
func height_at(x: float, z: float) -> float:
	if x < -1900.0 and beyond_west != null:
		return beyond_west.call("ground", x, z)
	if x > 500.0 and x < 1500.0 and z < -500.0 and beyond_north != null:
		return beyond_north.call("ground", x, z)
	if x > 500.0 and beyond != null:
		return beyond.call("ground", x, z)
	return surface_at(x, z) - (0.0 if wade_off else Wade.depth_at(x, z))


## What the eye sees there: the ground or the water's surface.
func surface_at(x: float, z: float) -> float:
	if x < -1900.0 and beyond_west != null:
		return beyond_west.call("ground", x, z)
	if x > 500.0 and x < 1500.0 and z < -500.0 and beyond_north != null:
		return beyond_north.call("ground", x, z)
	if x > 500.0 and beyond != null:
		return beyond.call("ground", x, z)
	return _grid_at(heights, x, z)


func _grid_at(g: PackedFloat32Array, x: float, z: float) -> float:
	if g.is_empty():
		return 0.0
	var bx := (x - h_origin.x) / h_step
	var by := (-z - h_origin.y) / h_step
	var i := clampi(int(floor(bx)), 0, h_nx - 2)
	var j := clampi(int(floor(by)), 0, h_ny - 2)
	var fx := clampf(bx - i, 0.0, 1.0)
	var fy := clampf(by - j, 0.0, 1.0)
	var a := g[j * h_nx + i]
	var b := g[j * h_nx + i + 1]
	var c := g[(j + 1) * h_nx + i]
	var d := g[(j + 1) * h_nx + i + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)
