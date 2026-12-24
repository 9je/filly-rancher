extends SceneTree
## EVERY PEGASUS BODY THE CHARACTER SCREEN OFFERS, built and painted as it does (2026-12-24: one stood there
## with her wings both open and folded). Says which wing meshes show; --shots=<abs dir> takes her picture.
##   WING <style> <donor> <pair or BOTH>   WING_DONE
const Styler := preload("res://systems/player_look.gd")
const Paint := preload("res://systems/pony_paint.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.position = Vector3(1.9, 1.5, 1.9)
	cam.look_at(Vector3(0, 0.7, 0))
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation = Vector3(-0.8, 0.6, 0)
	var data := load("res://data/ponies/rainbowdash.tres") as PonyData
	for r in 3:
		var styles: Array[StringName] = Styler.styles_for(r)
		for i in styles.size():
			var look: Object = Styler.new()
			look.set("race", r)
			look.set("mane_style", i)
			var pl: PonyLook = look.call("to_pony_look", StockPalette.new())
			var body := PonyVisuals.build(data, DonorTable.model_path(pl.donor), pl.parts)
			stage.add_child(body)
			Paint.apply(body, pl)
			var up: Array[String] = []
			for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
				if mi.is_visible_in_tree() and (String(mi.name) + str(mi.get_path())).to_lower().contains("wing"):
					up.append(String(mi.name))
			var open := up.any(func(n: String) -> bool: return "spread" in n.to_lower() or n == "Base_Wings")
			var shut := up.any(func(n: String) -> bool: return "closed" in n.to_lower() or "folded" in n.to_lower())
			print("WING race=%d %02d %s %s %s" % [r, i, pl.donor, "BOTH" if open and shut else "ok", up])
			if not shots.is_empty() and r == 1:
				for k in 6:
					await process_frame
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(480, 270)
				img.save_png(shots.path_join("%02d_%s.png" % [i, pl.donor]))
			body.free()
	print("WING_DONE")
	quit()
