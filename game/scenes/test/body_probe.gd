extends SceneTree
## EVERY WAY A BODY CAN GO WHILE THE REST OF HER STAYS, tried on purpose on the real ranch (owner 2026-12-24: "a Pinkie
## cutscene where her body was gone"). Each: do it, start a film, and ask the measuring eye (stage_watch.gd why_unseen)
## what of her is not drawn.
##   -- [--frames=<abs dir>]   BODY <way>: whole | <what is missing>     BODY_DONE
const Watch := preload("res://scenes/test/stage_watch.gd")
var ranch: Node3D
var player: CharacterBody3D
var pics := ""


func _initialize() -> void:
	_run.call_deferred()


func gone(of: Node3D) -> Array:
	var out := []
	var sk := of.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for m: Node in sk.find_children("*", "MeshInstance3D", true, false):
		if Watch._part(m) != "":
			var why := Watch.why_unseen(m, sk, root.get_viewport().get_camera_3d())
			if why != "":
				out.append("%s %s" % [Watch._part(m), why])
	return out


func say(way: String, of: Node3D) -> void:
	var g := gone(of)
	print("BODY %s: %s" % [way, "whole" if g.is_empty() else ", ".join(g)])


func shoot(n: String) -> void:
	if pics == "":
		return
	for i in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_jpg(pics.path_join(n + ".jpg"), 0.9)


func film(her: Node3D, during: Callable) -> void:
	var at := her.global_position + Vector3(0, 0.9, 0)
	var cin := Cinematic.shared(self)
	var b := her.global_basis
	cin.play([{"from": at - b.z * 3.2 + b.x * 1.4 + Vector3(0, 0.3, 0), "look": at, "time": 1.6, "ease": "hold", "fov": 40.0}], {"freeze": [player], "host": ranch})
	for i in 30:
		await process_frame
	await during.call()
	while cin.playing:
		await process_frame


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			pics = a.substr(9)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	for i in 60:
		await process_frame
	# --- you: what is hidden on you on purpose stays hidden when a film hands the lens back
	var hid := func() -> Array:
		return player.get_node(^"Visuals").find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return not (m as MeshInstance3D).visible).map(func(m: Node) -> String: return String(m.name))
	print("BODY you, hidden now: ", hid.call())
	ranch.call("_place_player", ranch.call("_ground_point", Vector3(-6, 3, 40)), 0.0)
	for i in 30:
		await process_frame
	var her := StageActor.spawn(ranch, &"pinkiepie", player.global_position + Vector3(0, 0, -5.0), 180.0)
	for i in 10:
		await process_frame
	await film(her, func() -> void:
		say("a film, nothing done", her)
		await shoot("0_whole")
		print("BODY you, hidden in a film: ", hid.call()))
	# --- the lens was close to her just before
	var rig := player.get_node(^"CameraPivot/CameraRig")
	her.add_to_group(&"lens_fade")
	rig.call("_fade_body", her, 0.0)
	say("the game's lens in her", her)
	await film(her, func() -> void: say("a film straight after that", her))
	rig.call("_fade_body", her, 0.0)
	her.wear()
	await film(her, func() -> void: say("given another body while she was faded", her))
	her.remove_from_group(&"lens_fade")
	# --- a wall between: the scenery goes, she does not
	for way: String in ["in the way of a shot", "in the way, one of the herd"]:
		var at := her.global_position
		var hidden := StageActor.clear_view(ranch, [at + Vector3(0, 0.6, 5)], at + Vector3(0, 0.6, -5), [player])
		say(way, her)
		StageActor.restore_set(hidden)
	# --- as it was till v0.1.7: mesh by mesh
	var old := _old_clear_view([her.global_position + Vector3(-4, 0.5, 0)], her.global_position + Vector3(6, 0.5, 0), her)
	await film(her, func() -> void:
		say("as v0.1.6 cleared a shot (one mesh at a time)", her)
		await shoot("1_old_clear"))
	for m: MeshInstance3D in old:
		m.visible = true
	# --- the see-through tube left standing
	RenderingServer.global_shader_parameter_set(&"see_through", Vector4(her.global_position.x, her.global_position.y + 0.6, her.global_position.z - 4.0, 1.0))
	await film(her, func() -> void:
		var v: Variant = RenderingServer.global_shader_parameter_get(&"see_through")
		print("BODY the tube in a film: ", v))
	# --- two of her
	var other := StageActor.spawn(ranch, &"pinkiepie", her.global_position + Vector3(3, 0, 0), 180.0)
	StageActor.one_each(self, her.global_position, true)
	say("two of her, this one", her)
	say("two of her, that one", other)
	other.queue_free()
	await process_frame
	StageActor.one_each(self, her.global_position, true)
	say("and alone again", her)
	# --- her hair let down and back up in the middle
	for path: String in ["res://assets/converted/ponies/pinkamena.glb", ""]:
		if path == "" or ResourceLoader.exists(path):
			her.wear(path)
			await film(her, func() -> void: say("another model of her: %s" % path.get_file(), her))
	# --- every model there is, stood up
	for f in DirAccess.get_files_at("res://data/ponies"):
		if f.trim_suffix(".remap").ends_with(".tres"):
			var id := StringName(f.trim_suffix(".remap").trim_suffix(".tres"))
			var a := StageActor.spawn(ranch, id, her.global_position + Vector3(4, 0, 0), 180.0)
			var g := gone(a)
			var parts := {}
			for m: Node in a.find_children("*", "MeshInstance3D", true, false):
				parts[Watch._part(m)] = true
			if not g.is_empty() or not parts.has("body") or not parts.has("mane"):
				print("BODY model %s: %s has %s" % [id, g, parts.keys()])
			a.free()
			await process_frame
	print("BODY_DONE")
	quit()


## encounters/stage_actor.gd clear_view() as it was before 0b758634 (2026-12-24 05:43), for her alone.
func _old_clear_view(cams: Array, target: Vector3, her: Node3D) -> Array:
	var out := []
	for g: GeometryInstance3D in her.find_children("*", "GeometryInstance3D", true, false):
		var box := (g.global_transform * g.get_aabb()).grow(0.0)
		for c: Vector3 in cams:
			if g.is_visible_in_tree() and box.intersects_segment(c, c.lerp(target, 0.85)):
				g.visible = false
				out.append(g)
				break
	return out
