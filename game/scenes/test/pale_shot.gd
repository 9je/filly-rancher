extends SceneTree
## A TOWNSPONY BESIDE A WILD PONY at 5, 9 and 14 m in full daylight: the same ink and the same
## light?   -- --out=<abs dir>     PALE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["intro_mayor", "met_fennel", "tour_done"]:
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 200.0)
	var player: Node3D = ranch.get("player")
	var rig: Node3D = (ranch.get("hunt").get("encounters") as Node).get("rig")
	var who: Node3D = ranch.get("people").call("npc", &"marigold")
	var her: Node3D = ranch.get("people").call("npc", &"fennel")
	print("PALE at ", who.global_position if who else null, her.global_position if her else null)
	var c := who.global_position
	var k := 0
	for d: float in [5.0, 9.0, 14.0]:
		ranch.call("_place_player", ranch.call("_ground_point", c + Vector3(d * 0.35, 0, d)) + Vector3(0, 0.1, 0), 0.0)
		rig.call("reset_look", 0.12)
		for i in 50:
			await process_frame
		for m: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false).slice(0, 4):
			var mat := m.get_active_material(0)
			print("PALE d=%.0f %s overlay=%s next=%s shader=%s" % [d, m.name, m.material_overlay != null, mat.next_pass != null if mat else null, (mat as ShaderMaterial).shader.resource_path.get_file() if mat is ShaderMaterial else mat])
			if mat is ShaderMaterial and k == 0:
				for u in (mat as ShaderMaterial).shader.get_shader_uniform_list():
					var v: Variant = (mat as ShaderMaterial).get_shader_parameter(u.name)
					if v != null and (u.name in ["albedo", "emission", "emission_energy", "shade", "tint", "rim", "flash", "fade"] or "rim" in u.name or "glow" in u.name or "emis" in u.name):
						print("PALE   ", u.name, " = ", v)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % k), 0.9)
		k += 1
	print("PALE_DONE")
	quit()
