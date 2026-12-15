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

const LayersScript := preload("res://world/collision_layers.gd")
const DIR := "res://assets/converted/rnl/"

## A prop shorter than this, or with a footprint narrower than this, gets no collider (flowers,
## crates, tufts): bumping into a daisy is worse than walking through it.
const SOLID_MIN_HEIGHT := 0.9
const SOLID_MIN_FOOT := 0.8
## Trees stop the player at the trunk only, not across the whole crown.
const TRUNK_RADIUS := 0.35
## Props with a footprint over this (m^2) collide with their own mesh instead of a box.
const MESH_SOLID_FOOT := 300.0
var _trimeshes := {}


func _trimesh(mesh: Mesh) -> Shape3D:
	if not _trimeshes.has(mesh):
		_trimeshes[mesh] = mesh.create_trimesh_shape()
	return _trimeshes[mesh]

var heights := PackedFloat32Array()
var h_origin := Vector2.ZERO
var h_step := 1.0
var h_nx := 0
var h_ny := 0
var placements := {}


static func available() -> bool:
	return ResourceLoader.exists(DIR + "ground.glb") and FileAccess.file_exists(DIR + "placements.json")


static func to_godot(m: Array) -> Transform3D:
	# Blender's row-major 4x4 world matrix, conjugated by the axis swap.
	var c := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # columns: bx->gx, by->-gz, bz->gy
	var b := Basis(Vector3(m[0][0], m[1][0], m[2][0]), Vector3(m[0][1], m[1][1], m[2][1]),
		Vector3(m[0][2], m[1][2], m[2][2]))
	var o := Vector3(m[0][3], m[1][3], m[2][3])
	return Transform3D(c * b * c.inverse(), c * o)


func build() -> void:
	var t := Time.get_ticks_msec()
	_load_heights()
	var gs := load(DIR + "ground.glb") as PackedScene
	var ground := gs.instantiate() as Node3D
	ground.name = "Ground"
	add_child(ground)
	ToonStyler.style(ground, &"prop", null, 1.0)
	_wear_blends(ground)
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.TERRAIN
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		shape.shape = mi.mesh.create_trimesh_shape()
		body.add_child(shape)
		mi.add_child(body)
	print("RNL_T ground %d" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	var bs := load(DIR + "backdrop.glb") as PackedScene
	if bs != null:
		var backdrop := bs.instantiate() as Node3D
		backdrop.name = "Backdrop"
		add_child(backdrop)
		ToonStyler.style(backdrop, &"prop", null, 1.0)
		for mi: MeshInstance3D in backdrop.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_clear_canopy(mi)
	print("RNL_T backdrop %d" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_build_props()
	print("RNL_T props %d" % (Time.get_ticks_msec() - t))


func _build_props() -> void:
	var f := FileAccess.open(DIR + "placements.json", FileAccess.READ)
	placements = JSON.parse_string(f.get_as_text())
	var t := Time.get_ticks_msec()
	var lib := (load(DIR + "props_lib.glb") as PackedScene).instantiate() as Node3D
	print("RNL_T lib_load %d" % (Time.get_ticks_msec() - t))
	ToonStyler.style(lib, &"prop", null, 1.0)
	print("RNL_T lib_style %d" % (Time.get_ticks_msec() - t))
	var meshes := {}
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var key := String(mi.name) if not String(mi.name).begins_with("Mesh") else String(mi.get_parent().name)
		var mesh := mi.mesh.duplicate() as Mesh
		for i in mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat != null:
				mesh.surface_set_material(i, mat)
		meshes[key] = mesh
	lib.free()
	var holder := Node3D.new()
	holder.name = "Props"
	add_child(holder)
	var solids := StaticBody3D.new()
	solids.name = "PropSolids"
	solids.collision_layer = LayersScript.PROPS
	solids.collision_mask = 0
	add_child(solids)
	var missing := 0
	for key: String in placements:
		var entry: Dictionary = placements[key]
		var mesh: Mesh = meshes.get(key)
		if mesh == null:
			missing += 1
			continue
		var xfs: Array = entry.xf
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		var lo := _vec(entry.aabb[0])
		var hi := _vec(entry.aabb[1])
		var size := (hi - lo).abs()  # Blender local: x, y footprint, z height
		var is_tree := key.to_lower().contains("tree")
		var kept: Array = []
		for raw: Variant in xfs:
			var o := to_godot(raw).origin
			if not RnlLayout.cleared(o.x, o.z):
				kept.append(raw)
		xfs = kept
		mm.instance_count = xfs.size()
		for i in xfs.size():
			var xf := to_godot(xfs[i])
			mm.set_instance_transform(i, xf)
			_collider(solids, xf, lo, hi, size, is_tree, mesh, key)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = key
		mmi.multimesh = mm
		holder.add_child(mmi)
	print("RNL_WORLD props=%d missing=%d" % [placements.size(), missing])


func _collider(solids: StaticBody3D, t: Transform3D, lo: Vector3, hi: Vector3, size: Vector3,
		is_tree: bool, mesh: Mesh, key: String) -> void:
	var scale := t.basis.get_scale()
	var foot := size.x * scale.x * size.y * scale.z
	# Big or long things take their real shape, not a box: the six hills that ring the valley
	# (330 x 290 m each), the floating Cloudominium, the long L-shaped orchard fence.
	if foot > MESH_SOLID_FOOT or (key.contains("fence") and foot > 20.0):
		var tri := CollisionShape3D.new()
		tri.shape = _trimesh(mesh)
		tri.transform = t
		solids.add_child(tri)
		return
	if size.z * scale.y < SOLID_MIN_HEIGHT or minf(size.x * scale.x, size.y * scale.z) < SOLID_MIN_FOOT:
		return
	var shape := CollisionShape3D.new()
	if is_tree:
		var cyl := CylinderShape3D.new()
		cyl.radius = TRUNK_RADIUS * maxf(scale.x, 1.0)
		cyl.height = 2.5
		shape.shape = cyl
		shape.transform = Transform3D(Basis(), t.origin + Vector3(0, 1.25, 0))
	else:
		var box := BoxShape3D.new()
		# The local AABB in Godot axes: (x, z, -y) of Blender's.
		var glo := Vector3(lo.x, lo.z, -hi.y)
		var ghi := Vector3(hi.x, hi.z, -lo.y)
		box.size = (ghi - glo).abs() * scale
		shape.shape = box
		var centre := (glo + ghi) * 0.5
		shape.transform = Transform3D(t.basis.orthonormalized(), t * centre)
	solids.add_child(shape)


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


## The backdrop's Everfree canopy is one huge mesh lying over the flat ground south of town; the
## homestead stands there, so the triangles over a clearing are taken out.
func _clear_canopy(mi: MeshInstance3D) -> void:
	var box := mi.global_transform * mi.get_aabb()
	var hit := false
	for r: Rect2 in RnlLayout.CLEARINGS:
		if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).intersects(r):
			hit = true
	if not hit or not RnlLayout.active:
		return
	var src := mi.mesh as ArrayMesh
	if src == null:
		return
	var out := ArrayMesh.new()
	var xf := mi.global_transform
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
			if RnlLayout.cleared(c.x, c.z) and c.y > 0.5:
				removed += 1
				continue
			keep.append(idx[t])
			keep.append(idx[t + 1])
			keep.append(idx[t + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		if keep.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mi.get_active_material(si))
	if removed > 0:
		mi.mesh = out
		for si in out.get_surface_count():
			mi.set_surface_override_material(si, null)
		print("RNL_CANOPY cut %d triangles from %s" % [removed, mi.name])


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


## Ground height at Godot (x, z), bilinear over the baked grid.
func height_at(x: float, z: float) -> float:
	if heights.is_empty():
		return 0.0
	var bx := (x - h_origin.x) / h_step
	var by := (-z - h_origin.y) / h_step
	var i := clampi(int(floor(bx)), 0, h_nx - 2)
	var j := clampi(int(floor(by)), 0, h_ny - 2)
	var fx := clampf(bx - i, 0.0, 1.0)
	var fy := clampf(by - j, 0.0, 1.0)
	var a := heights[j * h_nx + i]
	var b := heights[j * h_nx + i + 1]
	var c := heights[(j + 1) * h_nx + i]
	var d := heights[(j + 1) * h_nx + i + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)
