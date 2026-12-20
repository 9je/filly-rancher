extends SceneTree
## Bakes data/retarget/<model>.res (Retarget.BAKED_DIR): the Mane Six clips, retargeted once
## here instead of the first time each one walks on.  godot --headless --path game -s res://scenes/test/bake_retarget.gd


func _initialize() -> void:
	var n := 0
	for f in ResourceLoader.list_directory("res://assets/converted/ponies/"):
		if not f.ends_with(".glb"):
			continue
		var path := "res://assets/converted/ponies/" + f
		var target: Node3D = (load(path) as PackedScene).instantiate()
		var sk: Array = target.find_children("*", "Skeleton3D", true, false)
		if sk.is_empty() or (sk[0] as Skeleton3D).find_bone("DEF_Hip") < 0:
			target.free()
			continue
		var donor_data: PonyData = load(Retarget.DONOR)
		var donor: Node3D = (load(donor_data.model_path) as PackedScene).instantiate()
		var clips: Dictionary = Retarget.bake(donor, target)
		donor.free()
		target.free()
		var lib := AnimationLibrary.new()
		for clip: StringName in clips:
			lib.add_animation(clip, clips[clip])
		var err := ResourceSaver.save(lib, Retarget.baked_path(path), ResourceSaver.FLAG_COMPRESS)
		print("RETARGET_BAKE %s clips=%d err=%d" % [f, clips.size(), err])
		n += 1
	print("RETARGET_BAKE_DONE models=%d" % n)
	quit(0)
