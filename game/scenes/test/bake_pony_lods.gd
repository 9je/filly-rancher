extends SceneTree
## BAKE EVERY PONY MODEL'S LOD CHAINS (actors/pony/pony_lod.gd BAKE_DIR). Every model a pony can
## wear (data/ponies model_path, the donor bodies under DonorTable.MODEL_DIR), each mesh not yet
## baked, or baked from an older export. RUN IT AFTER EVERY pony model re-export + import. Needs the real renderer (the arrays are read back from it): run through the GPU runner.
##   BAKE model=<> meshes=<n> baked=<n>   then BAKE_DONE total=<n> ms=<n>
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
const DonorTableScript := preload("res://systems/donor_table.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var paths := {}
	for f in DirAccess.get_files_at("res://data/ponies"):
		if f.ends_with(".tres"):
			var d := load("res://data/ponies/" + f) as PonyData
			if d != null and not d.model_path.is_empty():
				paths[d.model_path] = true
	var dir: String = DonorTableScript.MODEL_DIR
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb"):
			paths[dir + f] = true
	var total := 0
	for p: String in paths:
		if not ResourceLoader.exists(p):
			continue
		var scene := load(p) as PackedScene
		if scene == null:
			continue
		var inst := scene.instantiate()
		var meshes := 0
		var baked := 0
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi.mesh as ArrayMesh
			if m == null or m.resource_path.is_empty():
				continue
			meshes += 1
			if PonyLodScript.is_baked(m):
				continue
			if PonyLodScript.bake(m):
				baked += 1
		inst.free()
		total += baked
		print("BAKE model=%s meshes=%d baked=%d" % [p.get_file(), meshes, baked])
		await process_frame
	print("BAKE_DONE total=%d ms=%d" % [total, Time.get_ticks_msec() - t0])
	quit(0)
