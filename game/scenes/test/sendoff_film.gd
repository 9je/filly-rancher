extends SceneTree
## THE GOODBYE AT SUNNY ACRES, FILMED (2026-12-22): each pony of --who is stood up, frozen as her pen
## leaves her, and sent off (world/send_off.gd). Every 9th frame.
##   run with --fixed-fps 30   -- --out=<abs> --who=fluttershy,trixie [--step=9] [--from=<another send_off.gd>]    SENDOFF_DONE
var SendOffScript: Script = load("res://world/send_off.gd")
const RecitalScript := preload("res://world/recital.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")


var film := false
var _shot := 0
var step := 9


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var who: PackedStringArray = ["fluttershy"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--frames="):  # (scratchpad/look.sh: the pictures are named f_0000, f_0001 ...)
			out = a.substr(9)
			film = true
		elif a.begins_with("--step="):
			step = int(a.substr(7))
		elif a.begins_with("--from="):
			SendOffScript = load(a.substr(7))
		elif a.begins_with("--who="):
			who = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var crate: Vector3 = ranch.call("crate_position")
	var depot := ranch.get_node(^"Buildings/Depot") as Node3D
	var player := ranch.get("player") as Node3D
	player.global_position = crate + depot.global_basis.z * 2.0 + Vector3(0, 0.3, 0)
	for id in who:
		for p: Node in ranch.get("spawner").call("get_spawned"):
			if is_instance_valid(p) and (p.call("get_data") as PonyData).id == StringName(id):
				ranch.get("spawner").call("forget", p)
				p.free()
		var data := load("res://data/ponies/%s.tres" % id) as PonyData
		var body: CharacterBody3D = ranch.get("spawner").call("spawn_guest", data, {}, crate - depot.global_basis.z * 14.0)
		for i in 45:
			await process_frame
		body.call("_set_detail", 1)
		body.set_physics_process(false)
		SendOffScript.call("play", ranch, [{"body": body, "family": "The Willowbys",
			"colors": RecitalScript.colors_of(PonyInstanceScript.create(StringName(id), 7))}], crate,
			depot.global_basis.z, Callable(ranch, "_ground_point"), player, true)
		var f := 0
		while f < 900 and (f < 20 or Cinematic.is_playing()):
			await process_frame
			f += 1
			if f == 40 and OS.get_cmdline_user_args().has("--near"):
				for g: Node in root.find_children("*", "GeometryInstance3D", true, false):
					var gi := g as GeometryInstance3D
					var c := gi.global_transform * gi.get_aabb().get_center()
					if gi.is_visible_in_tree() and c.y > crate.y + 1.9 and c.y < crate.y + 3.2 and not String(gi.get_path()).contains("Sunny") and Vector2(c.x - crate.x, c.z - crate.z).length() < 5.0 \
							and gi.get_aabb().size.length() * gi.global_basis.get_scale().x < 4.0:
						print("NEAR ", gi.get_path(), " ", c - crate, " ", gi.get_class())
			if f % step == 0:
				await preload("res://scenes/test/shot_image.gd").drawn()
				var img := preload("res://scenes/test/shot_image.gd").of(root)
				img.resize(960, 540)
				img.save_jpg(out.path_join("f_%04d.jpg" % _shot if film else "%s_%03d.jpg" % [id, f]), 0.9)
				_shot += 1
		print("SENDOFF %s %.1f s" % [id, f / 30.0])
	print("SENDOFF_DONE")
	quit()
