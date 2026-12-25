class_name PonyLod
extends RefCounted
## MESH LODS FOR PONIES, WITHOUT THE PUPIL BUG (game/test/test_import_settings.gd says why the
## importer's own LODs are off: the generator decimated each iris cap by more than its 1.6 mm
## clearance over the eyeball, so a pupil vanished past 10 m). A pony is ~59k triangles and the
## 60-pony check (scenes/test/perf.gd) draws tens of millions of them, so the LODs are made
## here instead, once per mesh at runtime, with every EYE surface (sclera, iris, pupil, lids
## by material name) left at full detail and everything else (body, mane, tail, ears, hooves,
## the head's skin) given Godot's automatic LOD chain.
##
## Cached by mesh, so forty ponies on one donor body share one LOD'd mesh. Skipped under the
## headless dummy renderer, which draws nothing.
##
## THE CACHE HOLDS NOTHING ALIVE (playtest 2026-12-07, the Windows crashes on a 6 GB card). It
## used to keep every LOD'd mesh for the life of the process, and each one holds its materials
## and so its textures: every pony model the player had ever seen stayed in video memory after
## she left, about 40 MB a model, 750 MB over sixty catches (scenes/test/mem_soak.gd). It
## holds weak references now: a mesh lives as long as a pony is wearing it.
##
## THE CHAINS ARE BUILT OFF THE MAIN THREAD (docs/playtest_fixes/loading.md). Measured on the
## owner's machine, generate_lods() on one pony is 0.4 to 1.2 s, and it ran on the main thread
## inside every spawn: the herd's part of the boot was 20 to 60 s of a frozen window. Two
## causes, both fixed here. The cache was keyed by the mesh's instance id, and a donor scene
## is loaded afresh once the last pony holding its original meshes has swapped them for LOD'd
## copies, so the ids never repeated and EVERY pony rebuilt her chain; it is keyed by the
## mesh's resource path now ("res://...::ArrayMesh_x"), which a reload keeps. And a mesh not
## yet in the cache goes to the WorkerThreadPool: the pony is drawn at full detail until her
## chain is ready, a frame or so later, and is then moved onto it.

const PonyParts := preload("res://actors/pony/pony_parts.gd")
const ReaderScript := preload("res://systems/reader.gd")
const KEEP_FULL: Array[String] = ["eye", "iris", "pupil", "sclera", "lash", "lid", "brow", "teeth", "tongue"]

## Finished LOD'd meshes, by _key(): held for a model's path, weak for a runtime mesh.
static var _cache: Dictionary = {}
## Chains being built on a worker, by _key(): {task, mesh, arrays, keep, result, users}.
static var _pending: Dictionary = {}
static var enabled := DisplayServer.get_name() != "headless"
static var _polling := false


## The files of the baked chains `root`'s meshes will ask for. PonyVisuals.order() reads them ahead
## and leaves them on her under HELD until apply(): asking for them there took 4 to 12 ms of the
## frame she stood in (lag 1A, 2026-12-22).
const HELD := &"lods_held"


static func chains_for(root: Node) -> Array[String]:
	var out: Array[String] = []
	if not enabled or no_baked:
		return out
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh and not mi.mesh.has_meta(PonyParts.DONE):
			var path := baked_path(_key(mi.mesh as ArrayMesh))
			if not path.is_empty() and not path in out and ResourceLoader.exists(path):
				out.append(path)
	return out


static func apply(root: Node) -> int:
	if not enabled or root == null:
		return 0
	var n := _apply(root)
	if root.has_meta(HELD):
		root.remove_meta(HELD)
	return n


static func _apply(root: Node) -> int:
	var n := 0
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not (mi.mesh is ArrayMesh) or mi.mesh.has_meta(PonyParts.DONE):
			continue
		var mesh := mi.mesh as ArrayMesh
		var key := _key(mesh)
		var out := _cached(key)
		if out != null:
			if out != mi.mesh:
				mi.mesh = out
				n += 1
			continue
		if _request_baked(key, mesh, mi):
			n += 1
			continue
		_request(key, mesh, mi)
		n += 1
	return n


## BAKED CHAINS (dawn freeze 2026-12-21: a model's first pony read its arrays back from the GPU
## on the main thread, 14 to 120 ms a model, every time a new character walked on). bake() saves
## each model mesh's chain once, without materials, under BAKE_DIR (beside the converted models
## it is made from, untracked like them: scenes/test/bake_pony_lods.gd); a pony then loads it on
## a worker thread and is moved onto it, as with a chain built at runtime. No file: the old path.
const BAKE_DIR := "res://assets/converted/pony_lods/"
const BAKE_VERSION := 2
static var no_baked := OS.get_cmdline_user_args().has("--no-baked-lods")


static func baked_path(key: String) -> String:
	if not key.begins_with("res://"):
		return ""
	return BAKE_DIR + "%s_v%d.res" % [key.md5_text(), BAKE_VERSION]


static func _request_baked(key: String, mesh: ArrayMesh, mi: MeshInstance3D) -> bool:
	var path := baked_path(key)
	if path.is_empty() or no_baked or not ResourceLoader.exists(path):
		return false
	if not _pending.has(key):
		ReaderScript.ask(path)
		_pending[key] = {"mesh": mesh, "baked": path, "users": []}
	(_pending[key].users as Array).append(weakref(mi))
	if not _polling:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.process_frame.connect(_poll)
			_polling = true
	return true


## The baked chain for `job`, its materials taken from the live mesh; null while loading.
static func _take_baked(job: Dictionary) -> Variant:
	var st := ReaderScript.status(job.baked)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	var out := ReaderScript.take(job.baked) as ArrayMesh \
		if st == ResourceLoader.THREAD_LOAD_LOADED else null
	var mesh: ArrayMesh = job.mesh
	if out == null or out.get_meta(&"source", "") != _fingerprint(mesh):
		# A model re-exported since the bake keeps its mesh path: a stale chain would carry the
		# old vertices, so it is ignored and the chain is built at runtime as before.
		if out != null:
			push_warning("PonyLod: baked chain for %s is stale; re-run scenes/test/bake_pony_lods.gd" % mesh.resource_path)
		_cache.erase(_key(mesh))
		return mesh
	for s in mesh.get_surface_count():
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


## What the baked chain was made from: surfaces, their vertex and index counts, the box, the face
## shapes (a model re-exported with expressions keeps every count: 2026-12-22, a chain without
## them would have taken her face away the moment it swapped in).
static func _fingerprint(mesh: ArrayMesh) -> String:
	var parts: Array[String] = [str(mesh.get_aabb())]
	var shapes: Array[String] = []
	for b in mesh.get_blend_shape_count():
		shapes.append(mesh.get_blend_shape_name(b))
	if not shapes.is_empty():
		parts.append("%d:%s" % [shapes.size(), "|".join(shapes).md5_text().left(8)])
	for s in mesh.get_surface_count():
		parts.append("%d/%d" % [mesh.surface_get_array_len(s), mesh.surface_get_array_index_len(s)])
	return ",".join(parts)


## Is there a chain on disk made from `mesh` as it is now?
static func is_baked(mesh: ArrayMesh) -> bool:
	var path := baked_path(_key(mesh))
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	var had := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	return had != null and had.get_meta(&"source", "") == _fingerprint(mesh)


## Build `mesh`'s chain here and save it without materials. False if it could not be read
## (the headless renderer has no arrays) or saved.
static func bake(mesh: ArrayMesh) -> bool:
	var path := baked_path(_key(mesh))
	if path.is_empty():
		return false
	var arrays := _surface_arrays(mesh)
	if arrays.is_empty() or (arrays[0][0] as Array).is_empty():
		return false
	var out := _assemble(mesh, arrays, _lod_indices(_shape_of(mesh), arrays))
	if out == mesh:
		return false
	for s in out.get_surface_count():
		out.surface_set_material(s, null)
	out.set_meta(&"source", _fingerprint(mesh))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKE_DIR))
	return ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS) == OK


## The same chain, built here and now on the calling thread (the probes, which want it at
## once).
static func lodded(mesh: ArrayMesh) -> ArrayMesh:
	var key := _key(mesh)
	var out := _cached(key)
	if out != null:
		return out
	var arrays := _surface_arrays(mesh)
	out = _assemble(mesh, arrays, _lod_indices(_shape_of(mesh), arrays))
	_cache[key] = out if key.begins_with("res://") else weakref(out)
	return out


## The live LOD'd mesh for `key`, or null (never built, or every pony wearing it is gone).
## HELD, NOT WEAK (playtest 2026-12-20 P1): a weak entry died with the last pony wearing it,
## so a character who walked off and came back paid the main-thread read of her arrays again
## (70-130 ms for a Mane Six model) on every visit. One chain per model, for the session.
## (A mesh made at runtime, keyed by instance id, stays weak: a generated Drifter's is hers
## alone and would otherwise pile up.)
static func _cached(key: String) -> ArrayMesh:
	var v: Variant = _cache.get(key)
	if v is WeakRef:
		var out := (v as WeakRef).get_ref() as ArrayMesh
		if out == null:
			_cache.erase(key)
		return out
	return v as ArrayMesh


static func _key(mesh: ArrayMesh) -> String:
	return mesh.resource_path if mesh.resource_path != "" else "id:%d" % mesh.get_instance_id()


## Queue `mesh`'s chain on a worker (once per key) and remember `mi` to receive it.
static func _request(key: String, mesh: ArrayMesh, mi: MeshInstance3D) -> void:
	if not _pending.has(key):
		# The arrays are read HERE, on the main thread: read on the worker they reached into
		# the renderer from the wrong thread, which on a real GPU (RADV) broke the frame,
		# "Found open draw list at the end of the frame", every frame (2026-11-09, the first
		# render off the software rasteriser). Once per model, cached after.
		var job := {"mesh": mesh, "arrays": _surface_arrays(mesh), "shape": _shape_of(mesh),
			"result": {}, "users": []}
		job["task"] = WorkerThreadPool.add_task(_work.bind(job), false, "PonyLod")
		_pending[key] = job
	(_pending[key].users as Array).append(weakref(mi))
	if not _polling:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.process_frame.connect(_poll)
			_polling = true


## WORKER THREAD: the decimation only, on arrays already read (see _request).
static func _work(job: Dictionary) -> void:
	job["result"] = _lod_indices(job.shape, job.arrays)


## MAIN THREAD, once a frame while anything is pending: a finished chain becomes a mesh and
## the ponies waiting on it are moved onto it.
static func _poll() -> void:
	for key: String in _pending.keys():
		var job: Dictionary = _pending[key]
		var out: ArrayMesh = null
		if job.has("baked"):
			var got: Variant = _take_baked(job)
			if got == null:
				continue
			out = got as ArrayMesh
		else:
			if not WorkerThreadPool.is_task_completed(job.task):
				continue
			WorkerThreadPool.wait_for_task_completion(job.task)
			out = _assemble(job.mesh, job.arrays, job.result)
		_cache[key] = out if key.begins_with("res://") else weakref(out)
		for ref: WeakRef in job.users:
			var mi := ref.get_ref() as MeshInstance3D
			if mi != null and mi.mesh == job.mesh:
				mi.mesh = out
		_pending.erase(key)
	if _pending.is_empty() and _polling:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.process_frame.is_connected(_poll):
			tree.process_frame.disconnect(_poll)
		_polling = false


## ON THE WAY OUT, every chain still on a worker is waited for and dropped (playtest
## 2026-12-07: the release build hung after its quit save, twice in five runs). A GDScript
## task still running while the engine tears its script language down is a task nothing
## will finish; waiting here, while everything is still alive, costs a second at most.
static func drain() -> void:
	for key: String in _pending.keys():
		if _pending[key].has("task"):
			WorkerThreadPool.wait_for_task_completion(_pending[key].task)
		else:
			ReaderScript.take(_pending[key].baked)
	_pending.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if _polling and tree != null and tree.process_frame.is_connected(_poll):
		tree.process_frame.disconnect(_poll)
	_polling = false


## Every surface's vertex and blend shape arrays, read off the mesh.
static func _surface_arrays(mesh: ArrayMesh) -> Array:
	var out: Array = []
	for s in mesh.get_surface_count():
		out.append([mesh.surface_get_arrays(s), mesh.surface_get_blend_shape_arrays(s)])
	return out


## What the decimation needs to know about the mesh besides its arrays, as plain data.
static func _shape_of(mesh: ArrayMesh) -> Dictionary:
	var shapes: Array[String] = []
	for b in mesh.get_blend_shape_count():
		shapes.append(mesh.get_blend_shape_name(b))
	var surfaces: Array = []
	for s in mesh.get_surface_count():
		surfaces.append({"primitive": mesh.surface_get_primitive_type(s),
			"name": mesh.surface_get_name(s),
			"flags": _keep_bits(mesh.surface_get_format(s)),
			"keep": _keep_full(mesh, s)})
	return {"shapes": shapes, "mode": mesh.blend_shape_mode, "surfaces": surfaces}


## {surface index: {lod size: indices}}, nothing for an eye surface (any thread).
static func _lod_indices(shape: Dictionary, arrays: Array) -> Dictionary:
	var im := ImporterMesh.new()
	for b: String in shape.shapes:
		im.add_blend_shape(b)
	im.set_blend_shape_mode(shape.mode)
	var surfaces: Array = shape.surfaces
	for s in surfaces.size():
		im.add_surface(surfaces[s].primitive, arrays[s][0], arrays[s][1], {}, null,
			surfaces[s].name, surfaces[s].flags)
	im.generate_lods(25.0, 60.0, [])
	var out := {}
	for s in surfaces.size():
		var lods := {}
		if not bool(surfaces[s].keep):
			for l in im.get_surface_lod_count(s):
				lods[im.get_surface_lod_size(s, l)] = im.get_surface_lod_indices(s, l)
		out[s] = lods
	return out


static func _keep_full(mesh: ArrayMesh, s: int) -> bool:
	var names := mesh.surface_get_name(s).to_lower()
	var mat := mesh.surface_get_material(s)
	if mat != null:
		names += " " + mat.resource_name.to_lower()
	for k in KEEP_FULL:
		if k in names:
			return true
	return false


## The format bits a surface must be re-added with: 8 bone weights, and the CUSTOM0..3
## channel formats. Passing only the bone-weight bit (as this file once did) told the
## server that a surface carrying a custom channel had none, it refused the arrays
## ("Invalid array format for surface"), and Applejack's whole body -- coat, face, mouth,
## four surfaces -- came out as an empty mesh: an invisible pony with a hat, a mane and a
## pair of eyes floating over the grass (docs/playtest_fixes/ponies.md).
static func _keep_bits(format: int) -> int:
	var bits := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	for n in 4:
		bits |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + n * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	return format & bits


## The LOD'd copy of `mesh` (main thread).
static func _assemble(mesh: ArrayMesh, arrays: Array, lods: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	for b in mesh.get_blend_shape_count():
		out.add_blend_shape(mesh.get_blend_shape_name(b))
	out.blend_shape_mode = mesh.blend_shape_mode
	for s in mesh.get_surface_count():
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arrays[s][0],
			arrays[s][1], lods.get(s, {}), _keep_bits(mesh.surface_get_format(s)))
		if out.get_surface_count() != s + 1:
			# The server refused this surface. A mesh without its LODs costs some triangles; a
			# mesh missing a surface is a pony missing her body. Keep the original.
			push_warning("PonyLod: surface %d of '%s' would not rebuild; keeping the mesh unLODded" % [s, mesh.resource_name])
			return mesh
		out.surface_set_material(s, mesh.surface_get_material(s))
		out.surface_set_name(s, mesh.surface_get_name(s))
	out.custom_aabb = mesh.custom_aabb
	return out
