extends SceneTree
## Which pony-game material still compiles a new shader after the load warm-up? Run with
## --verbose: each candidate prints CAND <name>, and a "Shader cache miss"/"Loading cache for
## shader" after it names the culprit.
const Boot := preload("res://scenes/test/ps_boot.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Bark := preload("res://ui/bark.gd")


func _initialize() -> void:
	_run.call_deferred()


func _mat(color: Color, glow := 0.0, alpha := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	if alpha:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	await Boot.frames(self, 120)
	var cam := root.get_viewport().get_camera_3d()
	var at := cam.global_position - cam.global_basis.z * 3.0
	var cands := {
		"wood_cyl": func() -> Node3D:
			var m := MeshInstance3D.new(); m.mesh = CylinderMesh.new(); m.material_override = _mat(Color(0.55, 0.35, 0.18)); return m,
		"grape_glow": func() -> Node3D:
			var m := MeshInstance3D.new(); m.mesh = SphereMesh.new(); m.material_override = _mat(Color(0.5, 0.15, 0.6), 0.3); return m,
		"glass_alpha": func() -> Node3D:
			var m := MeshInstance3D.new(); m.mesh = CylinderMesh.new(); m.material_override = _mat(Color(0.85, 0.92, 1.0, 0.35), 0.0, true); return m,
		"juice_glow": func() -> Node3D:
			var m := MeshInstance3D.new(); m.mesh = CylinderMesh.new(); m.material_override = _mat(Color(0.6, 0.1, 0.55), 0.6); return m,
		"decal": func() -> Node3D: return GroundCue.make(Color(1.0, 0.85, 0.3), 0.95, 1.4),
		"glow_sprite": func() -> Node3D:
			var s := Sprite3D.new(); s.texture = GroundCue.picture(&"heart"); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.shaded = false; s.transparent = true; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return s,
	}
	for name: String in cands:
		print("CAND %s" % name)
		var n: Node3D = (cands[name] as Callable).call()
		root.add_child(n)
		n.global_position = at
		await Boot.frames(self, 12)
		n.queue_free()
		await Boot.frames(self, 4)
	var far: Array = []
	for p in ranch.get_tree().get_nodes_in_group(&"shaded"):
		if String((p as Node).name).begins_with("Pony") and int(p.get(&"detail")) != 0:
			far.append(p)
	for i in mini(2, far.size()):
		var p: Node3D = far[i]
		print("CAND pony_full %s detail_was=%d" % [p.name, int(p.get(&"detail"))])
		p.set_physics_process(false)
		p.global_position = at
		p.call(&"_set_detail", 0)
		await Boot.frames(self, 12)
	print("CAND bark")
	var holder := Node3D.new()
	root.add_child(holder)
	holder.global_position = at
	Bark.pop(holder, "Stomp with me!")
	await Boot.frames(self, 12)
	print("CAND end")
	quit(0)
