class_name ValleyFrame
extends Node3D
## THE EDGES OF HAYBROOK VALE: the ring of green hills around the playable square, the
## Rainbow Factory on its cloud above the northern ridge, and the Rainbow pouring out
## of it across the sky (STORY.md section 1). All three are seen from everywhere and none
## can be reached on foot; the Works is visited only through its lift.
##
## `set_brightness` is the delivery feedback (clue 1): each pony sent up makes it a little
## brighter. `set_bands` is the Rescue path's progress bar: each pylon cut takes one away.

const RIM := "res://assets/models/valley_rim.glb"
const WORKS := "res://assets/models/prism_works.glb"
const RAINBOW_SHADER := preload("res://shaders/rainbow.gdshader")
const ToonStylerScript := preload("res://systems/toon_styler.gd")

## Where the Works floats (ranch space) and how big.
const WORKS_AT := Vector3(34.0, 58.0, -236.0)
const WORKS_SCALE := 1.5
## The rainbow's two feet: the Works' spout, and the north-western hills, so it stands as one
## great arch across the northern sky from wherever you are in the valley.
const RAINBOW_FROM := Vector3(52.0, 92.0, -228.0)
const RAINBOW_TO := Vector3(-215.0, -8.0, -110.0)
const RAINBOW_LIFT := 95.0
const RAINBOW_WIDTH := 36.0
const RAINBOW_SEGMENTS := 96

var rainbow: MeshInstance3D
var _rainbow_mat: ShaderMaterial


## WORKED OUT ONCE, NOT EVERY START (world/valley_bake.gd): the pressed rim in its sectors, its
## lens stop and its trees.
const BAKE := "rim"
const BakeScript := preload("res://world/valley_bake.gd")
const BAKED_BY := {
	"res://world/valley_frame.gd": ["_press_rim", "_lens_faces", "_ridge_rows", "_rim_sectors", "_soft_normals", "_pick3"],
	"res://world/rnl_world.gd": ["_grid_at", "_padded", "_level_pads", "height_at"],
}


static func bake_files() -> Array[String]:
	return [RIM, RnlWorld.DIR + "height.bin", RnlWorld.DIR + "height.json", Wade.MAP]


static func bake_mark() -> String:
	return BakeScript.mark(bake_files(), [RnlLayout.active, RnlLayout.BOUNDS, RnlLayout.CLEARINGS,
		RnlWorld.PAD_FALLOFF, RIM_PRESS_UNDER, RIM_PRESS_RING, RIDGE_GREENS, RIDGE_CHUNK, RIM_SECTORS,
		LENS_REACH, Wade.DEPTH])


func _keep(part: String, key: String, make: Callable) -> Variant:
	return BakeScript.keep(BAKE, part, key, make)


func _ready() -> void:
	var c := BootClock.now()
	BakeScript.open(BAKE, bake_mark(), BakeScript.code(BAKED_BY))
	c = BootClock.lap("rim bake open", c)
	_stand(RIM, Vector3(0, -3.0, 0), 1.0, &"building")
	c = BootClock.lap("rim stand", c)
	_paint_rim()
	c = BootClock.lap("rim paint+press", c)
	_stand(WORKS, WORKS_AT, WORKS_SCALE, &"building")
	_build_rainbow()
	c = BootClock.lap("works+rainbow", c)
	_plant_ridges()
	c = BootClock.lap("rim ridges", c)
	_split_rim()
	BootClock.lap("rim split", c)
	if BakeScript.baking:
		print("RIM_BAKE saved=%s" % BakeScript.save(BAKE, bake_mark(), BakeScript.code(BAKED_BY)))
	BakeScript.close(BAKE)
	# _plant_foot() (round 4, the woods at the foot of the west rim) is off: not yet seen in a
	# render on the friends build, so it does not ship unverified (docs/MAP_AUDIT.md round 4).


## THE RIM IS MEADOW, NOT MINT (docs/MAP_AUDIT.md M11, M12). Its flat leaf greens, lit by the
## noon sun and hazed by the depth fog, read as pale mint domes rising behind the RnL hills
## and over the north meadows. They take the meadow's own paint (toon.gdshader ground_paint):
## a deeper green with large patches.
const RIM_TINT := Color(0.60, 0.60, 0.46)
var rim_mats: Array[ShaderMaterial] = []


const RIM_SHADOW := 0.35


func _paint_rim() -> void:
	var rim: Node3D = get_node_or_null(^"Rim") as Node3D
	if rim == null:
		return
	if RnlLayout.active:
		_rnl_bounds = RnlLayout.BOUNDS
	for mi: MeshInstance3D in rim.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si) as ShaderMaterial
			if m == null or rim_mats.has(m):
				continue
			m.set_shader_parameter(&"ground_var", 1.0)
			m.set_shader_parameter(&"ground_tint", RIM_TINT)
			m.set_shader_parameter(&"ground_marks", 1.0)
			m.set_shader_parameter(&"shadow_fill", 0.48)
			# The belt trees' shadows fell on the far hill faces as hard dark blocks (the far
			# shadow cascade is coarse): there they are a light wash (docs/MAP_AUDIT.md round 3).
			m.set_shader_parameter(&"cast_shadow", RIM_SHADOW)
			rim_mats.append(m)
	# THE LENS STOPS AT THE RIM (docs/MAP_AUDIT.md M14). At the valley's corners the rim rises
	# inside the walls, and with nothing to stop it the lens swung into the hill and the screen
	# went one flat green.
	# Solid to her as well: round the whole valley the hill comes down 2 to 10 m inside those walls, 1400 m2 of it, and she
	# walked in under the grass (2026-12-30).
	var body := StaticBody3D.new()
	body.name = "RimLensStop"
	const Layers := preload("res://world/collision_layers.gd")
	body.collision_layer = Layers.CANOPY | Layers.TERRAIN
	body.collision_mask = 0
	rim.add_child(body)
	for mi: MeshInstance3D in rim.find_children("*", "MeshInstance3D", true, false):
		var shape := CollisionShape3D.new()
		var solid := ConcavePolygonShape3D.new()
		solid.set_faces(_keep("lens", mi.name, func() -> PackedVector3Array:
			_press_rim(rim)
			return _lens_faces(mi)))
		shape.shape = solid
		shape.transform = rim.global_transform.affine_inverse() * mi.global_transform
		body.add_child(shape)


## Only what the lens can come to: it hangs a few metres behind her, and she stays inside the
## walls. All 221k triangles of hills made a collider that took longer to build than the ranch.
const LENS_REACH := 30.0


func _lens_faces(mi: MeshInstance3D) -> PackedVector3Array:
	var all := mi.mesh.get_faces()
	if not _rnl_bounds.has_area():
		return all
	var near := _rnl_bounds.grow(LENS_REACH)
	var xf := mi.global_transform
	var out := PackedVector3Array()
	for t in range(0, all.size(), 3):
		var a := xf * all[t]
		var b := xf * all[t + 1]
		var c := xf * all[t + 2]
		var box := Rect2(a.x, a.z, 0, 0).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z))
		# Wholly inside the walls it is pressed under the ground, which stops the lens first.
		if near.intersects(box, true) and not _rnl_bounds.encloses(box):
			out.append_array([all[t], all[t + 1], all[t + 2]])
	return out


## THE RIM STAYS OUTSIDE THE WALLS (docs/MAP_AUDIT.md M14). The rim was laid out for the old,
## smaller map. Inside the RnL valley's walls it rose above the walkable ground at the corners,
## so at the south-west corner the player stood under the hill: the lens started inside it and
## the screen went one flat green. Every rim vertex inside the walls is pressed below the RnL
## ground, so the rim begins at the wall.
const RIM_PRESS_UNDER := 0.6
const RIM_PRESS_RING: Array[Vector2] = [Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6),
	Vector2(4.2, 4.2), Vector2(-4.2, 4.2), Vector2(4.2, -4.2), Vector2(-4.2, -4.2),
	Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]
var _rnl_bounds := Rect2()
var _pressed := false


## Once, and only if something not in the bake asks for the rim's shape.
func _press_rim(rim: Node3D) -> void:
	if _pressed:
		return
	_pressed = true
	var rnl: Object = get_parent().get("rnl_world") if get_parent() != null else null
	if rnl == null or not RnlLayout.active:
		return
	var moved := 0
	for mi: MeshInstance3D in rim.find_children("*", "MeshInstance3D", true, false):
		var src := mi.mesh as ArrayMesh
		if src == null:
			continue
		var out := ArrayMesh.new()
		var xf := mi.global_transform
		var inv := xf.affine_inverse()
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				var w := xf * verts[i]
				if _rnl_bounds.has_point(Vector2(w.x, w.z)):
					# The lowest ground within RIM_PRESS_REACH, not just the ground under the
					# vertex: the rim's big triangles span a bank's hollows, and pressed only at
					# their corners they rose through the Night Meadow's bank in pale jagged
					# shards (docs/MAP_AUDIT.md round 3).
					var gy := float(rnl.call("height_at", w.x, w.z))
					for o: Vector2 in RIM_PRESS_RING:
						gy = minf(gy, float(rnl.call("height_at", w.x + o.x, w.z + o.y)))
					var floor_y := gy - RIM_PRESS_UNDER
					if w.y > floor_y:
						w.y = floor_y
						verts[i] = inv * w
						moved += 1
			arr[Mesh.ARRAY_VERTEX] = verts
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(si, mi.get_active_material(si))
		mi.mesh = out
		for si in out.get_surface_count():
			mi.set_surface_override_material(si, null)
	print("VALLEY_RIM pressed %d vertices under the RnL ground" % moved)


## TREE LINES ON THE RIDGES (Fable AAA round 3, #2 and #10: "the far hills are bald pale
## domes"). The show's round puffy trees, in clumps along the upper slopes of the rim hills:
## one MultiMesh, placed on the rim mesh's own up-facing vertices, seeded so it never moves.
const RIDGE_GREENS: Array[Color] = [Color(0.26, 0.62, 0.20), Color(0.34, 0.72, 0.24),
	Color(0.20, 0.54, 0.22), Color(0.44, 0.76, 0.28)]


## As they stand, by node (scenes/test/ledge_probe.gd: without a renderer a MultiMesh keeps nothing).
var ridge_trees := {}


func _plant_ridges() -> void:
	var rim: Node3D = get_node_or_null(^"Rim") as Node3D
	if rim == null:
		return
	var kinds: Array[Mesh] = [_ridge_cloud_mesh(false), _ridge_cloud_mesh(true), _ridge_double_mesh()]
	var seats_file: Variant = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.SEATS))
	var up: Dictionary = seats_file.ridge if seats_file is Dictionary else {}
	for row: Array in _keep("ridges", "rows", _ridge_rows.bind(rim)):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kinds[row[0]]
		mm.instance_count = row[2]
		var mmi := MultiMeshInstance3D.new()
		mmi.name = row[1]
		# (Those that stood in the hill to the neck: rnl_world.gd SEATS. 16 numbers a tree, the eighth its height.)
		var buf: PackedFloat32Array = row[3]
		var seats: Dictionary = up.get(String(mmi.name), {}) if RnlLayout.active else {}
		for i: String in seats:
			if int(i) < int(row[2]):
				buf[int(i) * 16 + 7] += float(seats[i]) if seats[i] != null else -400.0
		mm.buffer = buf
		ridge_trees[String(mmi.name)] = buf
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


## [shape, node name, how many, their MultiMesh buffer] for each square of ridge trees.
func _ridge_rows(rim: Node3D) -> Array:
	_press_rim(rim)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261109
	# Random points over the rim's up-facing triangles, as many per triangle as its area
	# earns (the rim is low-poly: its vertices alone were a handful of spots).
	var picks: Array[Vector3] = []
	for mi: MeshInstance3D in rim.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
				else PackedInt32Array()
			var tri_count := idx.size() / 3 if idx.size() > 0 else verts.size() / 3
			for t in tri_count:
				var i0 := idx[t * 3] if idx.size() > 0 else t * 3
				var i1 := idx[t * 3 + 1] if idx.size() > 0 else t * 3 + 1
				var i2 := idx[t * 3 + 2] if idx.size() > 0 else t * 3 + 2
				var a := mi.global_transform * verts[i0]
				var b := mi.global_transform * verts[i1]
				var c := mi.global_transform * verts[i2]
				var cross := (b - a).cross(c - a)
				var area := cross.length() * 0.5
				var n := cross.normalized()
				if absf(n.y) < 0.55:
					continue
				var mid := (a + b + c) / 3.0
				if mid.y < 3.0 or maxf(absf(mid.x), absf(mid.z)) < 114.0:
					continue
				if _rnl_bounds.has_area() and _rnl_bounds.grow(4.0).has_point(Vector2(mid.x, mid.z)):
					continue  # a pressed-down face inside the RnL walls (_press_rim)
				var want := area / 260.0
				var count := int(want) + (1 if rng.randf() < fmod(want, 1.0) else 0)
				for k in count:
					var u := rng.randf()
					var v := rng.randf()
					if u + v > 1.0:
						u = 1.0 - u
						v = 1.0 - v
					var base := a + (b - a) * u + (c - a) * v
					# A clump of one to three round the spot.
					for j in rng.randi_range(1, 3):
						picks.append(base + Vector3(rng.randf_range(-3.0, 3.0), -0.4, rng.randf_range(-3.0, 3.0)))
	var rows := []
	if picks.is_empty():
		return rows
	# THREE SHAPES, NOT ONE (Fable AAA round 4, #6: "one lollipop tree duplicated across every
	# hill"): round puffs, tall cone pines (the darker greens) and double-puff broadleaves,
	# one MultiMesh per shape.
	# ONE FAMILY WITH THE VALLEY'S OWN TREES (P9 item 59: "lollipop trees" beside the show-style
	# ones): every ridge tree is now a lumpy cloud of puffs on a lavender trunk, as the Sweet
	# Apple Acres trees in the valley are drawn; the round, the tall and the double keep their
	# share of the hills and their draws.
	var kinds: Array = [[], [], []]
	for p in picks:
		var k := 0 if rng.randf() < 0.45 else (1 if rng.randf() < 0.55 else 2)
		(kinds[k] as Array).append(p)
	for k in kinds.size():
		var spots: Array = kinds[k]
		if spots.is_empty():
			continue
		# CHUNKED (owner playtest 2026-12-19, lag): one MultiMesh per RIDGE_CHUNK square, so the
		# ridge behind the camera is culled; one per shape drew all ~2.4 M triangles each frame.
		# The rng is drawn in the same order as before, so every tree stands where it stood.
		var cells := {}
		for i in spots.size():
			var sz := rng.randf_range(3.2, 5.6)
			var tall := rng.randf_range(0.9, 1.25) * (1.5 if k == 1 else 1.0)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sz, sz * tall, sz)), spots[i])
			var green: Color = RIDGE_GREENS[rng.randi() % RIDGE_GREENS.size()]
			var ck := Vector2i(floori(xf.origin.x / RIDGE_CHUNK), floori(xf.origin.z / RIDGE_CHUNK))
			if not cells.has(ck):
				cells[ck] = []
			cells[ck].append([xf, green.darkened(0.22) if k == 1 else green])
		var first := true
		for ck: Vector2i in cells:
			var list: Array = cells[ck]
			# The MultiMesh's own layout: three rows of basis and origin, then the colour.
			var buf := PackedFloat32Array()
			for e: Array in list:
				var xf: Transform3D = e[0]
				var col: Color = e[1]
				buf.append_array([xf.basis.x.x, xf.basis.y.x, xf.basis.z.x, xf.origin.x,
					xf.basis.x.y, xf.basis.y.y, xf.basis.z.y, xf.origin.y,
					xf.basis.x.z, xf.basis.y.z, xf.basis.z.z, xf.origin.z, col.r, col.g, col.b, col.a])
			rows.append([k, ("RidgeTrees%d" % k) if first else ("RidgeTrees%d@%d_%d" % [k, ck.x, ck.y]),
				list.size(), buf])
			first = false
	return rows


const RIDGE_CHUNK := 60.0


## The show-style trunk colour of the valley's own trees (saa_tree_*), a dusky lavender.
const RIDGE_TRUNK := Color(0.52, 0.43, 0.58)


## A cloud-canopy tree (item 59): four overlapping puffs over a lavender trunk; `tall` stacks
## them higher and narrower (the pine's place on the hills, in the same family).
static func _ridge_cloud_mesh(tall: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puffs: Array = [[0.42, Vector3(0.0, 0.95, 0.0)], [0.34, Vector3(-0.3, 0.82, 0.12)],
		[0.33, Vector3(0.3, 0.86, -0.1)], [0.3, Vector3(0.04, 1.22, 0.04)]]
	if tall:
		puffs = [[0.36, Vector3(0.0, 0.8, 0.0)], [0.3, Vector3(0.12, 1.12, 0.06)],
			[0.26, Vector3(-0.08, 1.4, -0.04)], [0.28, Vector3(-0.2, 0.92, 0.1)]]
	for puff: Array in puffs:
		var sph := SphereMesh.new()
		sph.radius = puff[0]
		sph.height = float(puff[0]) * 1.7
		sph.radial_segments = 12
		sph.rings = 6
		st.append_from(_tinted(sph, Color.WHITE), 0, Transform3D(Basis(), puff[1]))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.06
	trunk.bottom_radius = 0.12
	trunk.height = 0.6
	trunk.radial_segments = 6
	st.append_from(_tinted(trunk, RIDGE_TRUNK), 0, Transform3D(Basis(), Vector3(0, 0.3, 0)))
	return _ridge_finish(st)


## A tall cone pine: two stacked cones on a stub of trunk.
static func _ridge_pine_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier: Array in [[0.5, 0.75, 0.45], [0.36, 0.62, 0.95]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = tier[0]
		cone.height = tier[1]
		cone.radial_segments = 10
		st.append_from(_tinted(cone, Color.WHITE), 0, Transform3D(Basis(), Vector3(0, tier[2], 0)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.06
	trunk.bottom_radius = 0.09
	trunk.height = 0.3
	trunk.radial_segments = 6
	st.append_from(_tinted(trunk, Color(0.55, 0.38, 0.28)), 0, Transform3D(Basis(), Vector3(0, 0.15, 0)))
	return _ridge_finish(st)


## A broadleaf: two overlapping puffs, one higher and smaller, on a trunk.
static func _ridge_double_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for puff: Array in [[0.5, Vector3(-0.18, 0.85, 0.0)], [0.4, Vector3(0.22, 1.12, 0.05)]]:
		var sph := SphereMesh.new()
		sph.radius = puff[0]
		sph.height = float(puff[0]) * 1.8
		sph.radial_segments = 12
		sph.rings = 6
		st.append_from(_tinted(sph, Color.WHITE), 0, Transform3D(Basis(), puff[1]))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.07
	trunk.bottom_radius = 0.1
	trunk.height = 0.6
	trunk.radial_segments = 6
	st.append_from(_tinted(trunk, RIDGE_TRUNK), 0, Transform3D(Basis(), Vector3(0, 0.3, 0)))
	return _ridge_finish(st)


static func _tinted(prim: PrimitiveMesh, colour: Color) -> ArrayMesh:
	var arr := prim.get_mesh_arrays()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(colour)
	arr[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _ridge_finish(st: SurfaceTool) -> Mesh:
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	mesh.surface_set_material(0, m)
	return mesh


## WOODED HILLS, NOT A GREEN WALL (docs/MAP_AUDIT.md round 4). Past the west and south-west
## walls the rim rose as large plain slopes (edge_west, edge_sw) that read as the end of the map.
## The valley's own RnL trees and big bushes stand along the foot of the rim: bushes and a thick
## line of trees at the wall, thinning up the slope. Random points over the rim's faces outside
## the walls, seeded so they never move; one MultiMesh per model per FOOT_CHUNK square, culled
## past FOOT_RANGE like the valley's dressing, no shadows (the far cascade drew blocks).
const FOOT_KEYS: Array[String] = ["rnl_jaketree2_revamp", "rnl_talltree1_revamp",
	"rnl_talltree2_revamp", "rnl_tree5_revamp"]
const FOOT_BUSH := "rnl_ponyville_bush3_big"
const LayersScript := preload("res://world/collision_layers.gd")
## Metres outside the walls the woods reach, and one tree per this many square metres at the wall.
const FOOT_DEPTH := 46.0
const FOOT_AREA := 30.0
const FOOT_CHUNK := 96.0
const FOOT_RANGE := 190.0
var foot_count := 0


## The west side and the south-west, the stretches the audit found bare.
static func _foot_side(p: Vector2) -> bool:
	return p.x < -100.0 or (p.y > 90.0 and p.x < -10.0)


func _plant_foot() -> void:
	var rnl: Object = get_parent().get("rnl_world") if get_parent() != null else null
	if rnl == null or not RnlLayout.active or not _rnl_bounds.has_area():
		return
	# Seated by a ray down onto whatever is the surface there: the RnL hills past the walls
	# (PROPS), the ground, or the rim (its lens stop). Colliders are in the space a physics
	# frame after they are built.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for n: Node in get_tree().get_nodes_in_group(&"lens_passes"):
		if n is CollisionObject3D:
			skip.append((n as CollisionObject3D).get_rid())
	# Not the invisible boundary walls (terrain.gd, 80 m tall): their tops are not ground.
	var terrain: Variant = get_parent().get("terrain")
	if terrain is CollisionObject3D:
		skip.append((terrain as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = LayersScript.TERRAIN | LayersScript.PROPS | LayersScript.CANOPY
	q.exclude = skip
	var meshes: Dictionary = rnl.get("lib_meshes")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	var chunks := {}
	var b := RnlLayout.BOUNDS.grow(FOOT_DEPTH)
	var step := sqrt(FOOT_AREA)
	var x := b.position.x
	while x < b.end.x:
		var z := b.position.y
		while z < b.end.y:
			var p2 := Vector2(x + rng.randf_range(-0.45, 0.45) * step, z + rng.randf_range(-0.45, 0.45) * step)
			z += step
			var d := RnlWorld._rect_distance(RnlLayout.BOUNDS, p2)
			var roll := rng.randf()
			if not _foot_side(p2) or RnlLayout.BOUNDS.has_point(p2) or d < 1.5 or d > FOOT_DEPTH:
				continue
			# Thick at the wall, thinning up the slope.
			if roll > lerpf(1.0, 0.35, d / FOOT_DEPTH):
				continue
			q.from = Vector3(p2.x, 260.0, p2.y)
			q.to = Vector3(p2.x, -60.0, p2.y)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.35 or (hit.position as Vector3).y > 66.0:
				continue
			var p: Vector3 = hit.position
			var key: String = FOOT_BUSH if d < 7.0 and rng.randf() < 0.55 \
				else FOOT_KEYS[rng.randi() % FOOT_KEYS.size()]
			var sc := rng.randf_range(0.0088, 0.0128) * (1.25 if key == FOOT_BUSH else 1.0)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc),
				p + Vector3(0, -0.5, 0))
			var ck := "%s@%d,%d" % [key, floori(p.x / FOOT_CHUNK), floori(p.z / FOOT_CHUNK)]
			if not chunks.has(ck):
				chunks[ck] = []
			(chunks[ck] as Array).append(xf)
		x += step
	for ck: String in chunks:
		var mesh: Mesh = meshes.get(ck.get_slice("@", 0))
		if mesh == null:
			continue
		var list: Array = chunks[ck]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		(preload("res://systems/placed.gd")).keep(mm, list)
		foot_count += list.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Foot_" + ck.replace("@", "_").replace(",", "_")
		mmi.multimesh = mm
		mmi.visibility_range_end = FOOT_RANGE
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	print("VALLEY_FOOT %d trees and bushes in %d chunks" % [foot_count, chunks.size()])


## One show tree: a short trunk under a round canopy, flat-shaded in the toon band.
static func _ridge_tree_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var canopy := SphereMesh.new()
	canopy.radius = 0.55
	canopy.height = 1.0
	canopy.radial_segments = 12
	canopy.rings = 6
	var canopy_mesh := ArrayMesh.new()
	var carr := canopy.get_mesh_arrays()
	var ccols := PackedColorArray()
	ccols.resize((carr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	ccols.fill(Color.WHITE)
	carr[Mesh.ARRAY_COLOR] = ccols
	canopy_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, carr)
	st.append_from(canopy_mesh, 0, Transform3D(Basis(), Vector3(0, 1.0, 0)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.08
	trunk.bottom_radius = 0.11
	trunk.height = 0.6
	trunk.radial_segments = 6
	var trunk_mesh := ArrayMesh.new()
	var arr := trunk.get_mesh_arrays()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(Color(0.55, 0.38, 0.28))
	arr[Mesh.ARRAY_COLOR] = cols
	trunk_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(trunk_mesh, 0, Transform3D(Basis(), Vector3(0, 0.3, 0)))
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	mesh.surface_set_material(0, m)
	return mesh


func _stand(path: String, at: Vector3, s: float, category: StringName) -> void:
	if not ResourceLoader.exists(path):
		return
	var inst: Node3D = (BakeScript.grab(path) as PackedScene).instantiate()
	inst.position = at
	inst.scale = Vector3.ONE * s
	if path == RIM:
		inst.name = "Rim"
	add_child(inst)
	ToonStylerScript.style(inst, category)
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## An arc through RAINBOW_FROM and RAINBOW_TO bulging RAINBOW_LIFT up at its middle, as a
## flat band facing the valley's centre.
func _build_rainbow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := (RAINBOW_TO - RAINBOW_FROM).cross(Vector3.UP).normalized()
	for i in range(RAINBOW_SEGMENTS + 1):
		var t := float(i) / RAINBOW_SEGMENTS
		var p := _arc(t)
		var p2 := _arc(minf(t + 0.001, 1.0))
		var tangent := (p2 - p).normalized() if t < 1.0 else (p - _arc(t - 0.001)).normalized()
		var across := tangent.cross(side).normalized()
		var inner := p - across * RAINBOW_WIDTH * 0.5
		var outer := p + across * RAINBOW_WIDTH * 0.5
		st.set_uv(Vector2(t, 1.0))
		st.add_vertex(inner)
		st.set_uv(Vector2(t, 0.0))
		st.add_vertex(outer)
	for i in range(RAINBOW_SEGMENTS):
		var a := i * 2
		st.add_index(a)
		st.add_index(a + 1)
		st.add_index(a + 2)
		st.add_index(a + 1)
		st.add_index(a + 3)
		st.add_index(a + 2)
	rainbow = MeshInstance3D.new()
	rainbow.name = "Rainbow"
	rainbow.mesh = st.commit()
	rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rainbow_mat = ShaderMaterial.new()
	_rainbow_mat.shader = RAINBOW_SHADER
	rainbow.material_override = _rainbow_mat
	rainbow.extra_cull_margin = 400.0
	add_child(rainbow)


func _arc(t: float) -> Vector3:
	var p := RAINBOW_FROM.lerp(RAINBOW_TO, t)
	p.y += sin(t * PI) * RAINBOW_LIFT
	return p


## 1.0 is the opening valley; every delivery nudges it up, capped well short of glare.
func set_brightness(b: float) -> void:
	if _rainbow_mat != null:
		_rainbow_mat.set_shader_parameter(&"brightness", clampf(b, 0.4, 2.2))


func set_bands(n: int) -> void:
	if _rainbow_mat != null:
		_rainbow_mat.set_shader_parameter(&"bands", clampi(n, 0, 7))
		rainbow.visible = n > 0


## WHO IS UP THERE (world/rainbow_run.gd): a stripe more for each of `looks` ([coat, mane, row],
## world/herd.gd; four at most), and somepony running in every one.
func set_herd(looks: Array, on := true) -> void:
	if _rainbow_mat == null:
		return
	var coats := PackedVector4Array()
	var manes := PackedVector4Array()
	var rows := PackedFloat32Array()
	for i in 4:
		var l: Array = looks[i] if i < looks.size() else [Color.WHITE, Color.WHITE, 4]
		coats.append(Vector4(l[0].r, l[0].g, l[0].b, 1.0))
		manes.append(Vector4(l[1].r, l[1].g, l[1].b, 1.0))
		rows.append(l[2])
	var herd := load("res://world/herd.gd") as GDScript
	var long := 0.0
	for i in 60:
		long += _arc(i / 60.0).distance_to(_arc((i + 1) / 60.0))
	for e: Array in [[&"more", mini(looks.size(), 4) if on else 0], [&"more_coat", coats], [&"more_mane", manes], [&"more_row", rows], [&"plain", herd.call("plain")],
			[&"herd", herd.get("SHEET")], [&"arc_len", long], [&"arc_wide", RAINBOW_WIDTH], [&"herd_on", 1.0 if on else 0.0]]:
		_rainbow_mat.set_shader_parameter(e[0], e[1])


## The herd's own clock (below 0: always running), whether it has stopped, and standing how.
func herd_moment(clock: float, stopped := false, stand := 8.0) -> void:
	if _rainbow_mat != null:
		_rainbow_mat.set_shader_parameter(&"herd_clock", clock)
		_rainbow_mat.set_shader_parameter(&"herd_stop", 1.0 if stopped else 0.0)
		_rainbow_mat.set_shader_parameter(&"herd_stand", stand)


## A point on the rainbow, `t` of the way from the Works (0) to the hills (1), in the world.
func on_arc(t: float) -> Vector3:
	return to_global(_arc(t))


## Brightness for `deliveries` ponies sent up so far.
static func brightness_for(deliveries: int) -> float:
	return 1.0 + 0.06 * float(deliveries)


## A sparkle of `color` rises from `from` and flies into the rainbow's foot at the Works;
## when it lands the rainbow takes `brightness`.
func send_up(from: Vector3, color: Color, brightness: float) -> void:
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.35
	sphere.height = 0.7
	orb.mesh = sphere
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color.lightened(0.2)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.5
	orb.material_override = m
	add_child(orb)
	orb.global_position = from
	var trail := BloomCeremony.sparkles([color.lightened(0.3), color, Color(1, 1, 1)])
	trail.one_shot = false
	trail.amount = 24
	trail.lifetime = 0.9
	trail.explosiveness = 0.0
	(trail.process_material as ParticleProcessMaterial).initial_velocity_max = 0.6
	(trail.process_material as ParticleProcessMaterial).initial_velocity_min = 0.1
	orb.add_child(trail)
	trail.emitting = true
	var mid := from.lerp(RAINBOW_FROM, 0.5) + Vector3(0, 40, 0)
	var t := create_tween()
	t.tween_method(func(u: float) -> void:
		var a := from.lerp(mid, u)
		var b := mid.lerp(RAINBOW_FROM, u)
		orb.global_position = a.lerp(b, u)
		orb.scale = Vector3.ONE * lerpf(1.0, 3.0, u), 0.0, 1.0, 4.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		set_brightness(brightness)
		orb.queue_free())


## THE RIM IN SECTORS (lag pass 2026-12-21). The rim came in as one 221k-triangle mesh round
## the whole valley: the camera is always inside its box, so it was never culled and never
## dropped detail, every frame. Cut into SECTORS wedges round its centre (after the ridge trees
## and the lens stop have read the whole mesh), each wedge is culled behind the camera and
## takes generated LODs with distance. Same vertices, same materials.
const RIM_SECTORS := 16
const RIM_SPLIT_SLOTS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT,
	Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]


func _split_rim() -> void:
	var rim: Node3D = get_node_or_null(^"Rim") as Node3D
	if rim == null or OS.get_cmdline_user_args().has("--no-rim-split"):
		return
	var t0 := Time.get_ticks_msec()
	var made := 0
	for mi: MeshInstance3D in rim.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var rows: Array = _keep("sectors", mi.name, _rim_sectors.bind(rim, mi))
		if rows.is_empty():
			continue
		for row: Array in rows:
			var mesh: ArrayMesh = row[1]
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, mi.get_active_material(row[2][s]))
			var part := MeshInstance3D.new()
			part.name = "%s_sector%02d" % [mi.name, row[0]]
			part.mesh = mesh
			part.transform = mi.transform
			part.cast_shadow = mi.cast_shadow
			part.layers = mi.layers
			part.material_overlay = mi.material_overlay
			part.gi_mode = mi.gi_mode
			mi.get_parent().add_child(part)
			made += 1
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	print("VALLEY_RIM split into %d sectors with LODs in %d ms" % [made, Time.get_ticks_msec() - t0])


## [sector, its mesh, which of `mi`'s surfaces each of its own came from] for every wedge with
## anything in it; nothing when `mi` carries arrays this does not copy.
func _rim_sectors(rim: Node3D, mi: MeshInstance3D) -> Array:
	_press_rim(rim)
	var centre := mi.global_transform * mi.get_aabb().get_center()
	var sectors: Array[ImporterMesh] = []
	for k in RIM_SECTORS:
		sectors.append(ImporterMesh.new())
	var from: Array[PackedInt32Array] = []
	for k in RIM_SECTORS:
		from.append(PackedInt32Array())
	var ok := true
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		for slot in Mesh.ARRAY_MAX:
			if arr[slot] != null and slot != Mesh.ARRAY_INDEX and not RIM_SPLIT_SLOTS.has(slot):
				ok = false
		if not ok or arr[Mesh.ARRAY_INDEX] == null:
			ok = false
			break
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var soft := PackedVector3Array()
		if arr[Mesh.ARRAY_NORMAL] != null:
			var under := PackedByteArray()
			under.resize(verts.size())
			for i in verts.size():
				var w := mi.global_transform * verts[i]
				under[i] = int(_rnl_bounds.has_point(Vector2(w.x, w.z)))
			soft = _soft_normals(verts, idx, arr[Mesh.ARRAY_NORMAL], under)
		var tris: Array[PackedInt32Array] = []
		for k in RIM_SECTORS:
			tris.append(PackedInt32Array())
		var xf := mi.global_transform
		for t in idx.size() / 3:
			var mid := xf * ((verts[idx[t * 3]] + verts[idx[t * 3 + 1]] + verts[idx[t * 3 + 2]]) / 3.0)
			var ang := atan2(mid.z - centre.z, mid.x - centre.x) + PI
			var k := clampi(int(ang / TAU * RIM_SECTORS), 0, RIM_SECTORS - 1)
			tris[k].append(t)
		var remap := PackedInt32Array()
		remap.resize(verts.size())
		for k in RIM_SECTORS:
			if tris[k].is_empty():
				continue
			remap.fill(-1)
			var used := PackedInt32Array()
			var nidx := PackedInt32Array()
			nidx.resize(tris[k].size() * 3)
			var w := 0
			for t in tris[k]:
				for c in 3:
					var v := idx[t * 3 + c]
					if remap[v] < 0:
						remap[v] = used.size()
						used.append(v)
					nidx[w] = remap[v]
					w += 1
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			out[Mesh.ARRAY_INDEX] = nidx
			out[Mesh.ARRAY_VERTEX] = _pick3(verts, used)
			if arr[Mesh.ARRAY_NORMAL] != null:
				out[Mesh.ARRAY_NORMAL] = _pick3(soft, used)
			if arr[Mesh.ARRAY_TANGENT] != null:
				var src: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
				var dst := PackedFloat32Array()
				dst.resize(used.size() * 4)
				for i in used.size():
					for c in 4:
						dst[i * 4 + c] = src[used[i] * 4 + c]
				out[Mesh.ARRAY_TANGENT] = dst
			if arr[Mesh.ARRAY_COLOR] != null:
				var srcc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				var dstc := PackedColorArray()
				dstc.resize(used.size())
				for i in used.size():
					dstc[i] = srcc[used[i]]
				out[Mesh.ARRAY_COLOR] = dstc
			for uv_slot in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if arr[uv_slot] != null:
					var srcu: PackedVector2Array = arr[uv_slot]
					var dstu := PackedVector2Array()
					dstu.resize(used.size())
					for i in used.size():
						dstu[i] = srcu[used[i]]
					out[uv_slot] = dstu
			sectors[k].add_surface(Mesh.PRIMITIVE_TRIANGLES, out)
			from[k].append(si)
	if not ok:
		print("VALLEY_RIM split skipped: arrays it does not copy")
		return []
	var rows := []
	for k in RIM_SECTORS:
		if sectors[k].get_surface_count() == 0:
			continue
		sectors[k].generate_lods(25.0, 60.0, [])
		rows.append([k, sectors[k].get_mesh(), from[k]])
	return rows


## THE HILLS ARE LIT AS HILLS (playtest 2026-12-24 P133: "weird cliffs"). Each big triangle had its own light, and one that lay a
## little turned from the sun went dark from corner to corner: a slab leaning in the grass (by the pump, film 2026-12-31).
## So each corner takes the mean of all the faces that meet there, by their size, and then twice that of its neighbors.
## A corner pressed under the valley's floor (`under`) has no light of its own: it lay flat, and at dusk a bright wedge stood
## on every one of them at the hill's foot. It takes the hill's above it.
const SOFT_PASSES := 2


static func _soft_normals(verts: PackedVector3Array, idx: PackedInt32Array, was: PackedVector3Array,
		under: PackedByteArray) -> PackedVector3Array:
	var spot := {}
	var at := PackedInt32Array()
	at.resize(verts.size())
	for i in verts.size():
		var key := Vector3i((verts[i] * 50.0).round())
		if not spot.has(key):
			spot[key] = spot.size()
		at[i] = spot[key]
	var sum := PackedVector3Array()
	sum.resize(spot.size())
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var c := idx[t + 2]
		if under[a] + under[b] + under[c] > 0:
			continue
		var n := (verts[c] - verts[a]).cross(verts[b] - verts[a])
		if n.dot(was[a] + was[b] + was[c]) < 0.0:
			n = -n
		for v: int in [a, b, c]:
			sum[at[v]] += n
	for i in sum.size():
		sum[i] = sum[i].normalized()
	for pass_n in SOFT_PASSES:
		var next := sum.duplicate()
		for t in range(0, idx.size(), 3):
			var a := at[idx[t]]
			var b := at[idx[t + 1]]
			var c := at[idx[t + 2]]
			var all := sum[a] + sum[b] + sum[c]
			next[a] += all
			next[b] += all
			next[c] += all
		for i in next.size():
			next[i] = next[i].normalized()
		sum = next
	# Those deep under, ring by ring, till the last has some: one that kept its old light stood dark behind the pump's tree.
	for ring in 24:
		var fill := {}
		for t in range(0, idx.size(), 3):
			var a := at[idx[t]]
			var b := at[idx[t + 1]]
			var c := at[idx[t + 2]]
			var all := sum[a] + sum[b] + sum[c]
			if all == Vector3.ZERO:
				continue
			for v: int in [a, b, c]:
				if sum[v] == Vector3.ZERO:
					fill[v] = (fill.get(v, Vector3.ZERO) as Vector3) + all
		if fill.is_empty():
			break
		for v: int in fill:
			sum[v] = (fill[v] as Vector3).normalized()
	var out := PackedVector3Array()
	out.resize(verts.size())
	for i in verts.size():
		out[i] = sum[at[i]] if sum[at[i]] != Vector3.ZERO else was[i]
	return out


static func _pick3(src: PackedVector3Array, used: PackedInt32Array) -> PackedVector3Array:
	var dst := PackedVector3Array()
	dst.resize(used.size())
	for i in used.size():
		dst[i] = src[used[i]]
	return dst
