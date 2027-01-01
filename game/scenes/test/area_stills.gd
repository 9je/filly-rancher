extends SceneTree
## THREE AREAS AS A PLAYER SEES THEM, through her own lens, pony in the picture: the caves, the deep wood, the beach.
##   -- --out=<abs> --spots="place:name:x,z:tx,tz[:aim up];..." [--done] [--step=12] [--tide=0..1]      AREA_STILLS_DONE
## x, z in the place's own measure; she stands there and the lens looks along to tx, tz. --done: each place's story is over.
## Prints what is drawn in each picture, so that before and after can be set side by side.
const PLACES := {"caves": "crystal_caves", "wood": "deep_everfree", "beach": "tide_beach"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var out := String(a.out)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = (ranch.get("_game_state") as Object).get("story")
	for f: String in ["caves_met", "beach_open", "stray_met", "stray_told", "stray_down"]:
		story.call("set_flag", f)
	if a.has("done"):
		for f: String in ["caves_found", "wood_met", "wood_found", "beach_met", "beach_done", "beach_laid", "beach_hers"]:
			story.call("set_flag", f)
	if a.has("done"):
		story.call("set_var", "beach_step", 7)
		story.call("set_var", "beach_day", 6)
		story.call("set_var", "valley_steven", int(a.get("tail", "2")))
	story.call("set_var", "caves_step", int(a.get("step", "12" if a.has("done") else "0")))
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 8.0 + 330.0)
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	var at_place := ""
	var place: Node3D
	for s in String(a.spots).split(";", false):
		var p := s.split(":")
		if p[0] != at_place:
			if place != null:
				_leave(ranch, at_place, place)
			at_place = p[0]
			place = ranch.call(PLACES[at_place])
			_enter(ranch, at_place, place)
			if at_place == "beach" and a.has("tide"):
				(place.get("tide") as Node).set("hold", String(a.tide).to_float())
		var v := p[2].split_floats(",")
		var t := p[3].split_floats(",")
		player.global_position = place.call("at", v[0], v[1], 0.35)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		var to := (place.call("at", t[0], t[1]) as Vector3) - player.global_position
		player.rotation.y = atan2(to.x, to.z)
		rig.call("reset_look", atan2(-to.x, -to.z))
		for i in 70:
			await process_frame
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
		if p.size() > 4 and p[4] != "":
			rig.set("_look_pitch", p[4].to_float())
			for i in 20:
				await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(p[1] + ".jpg"), 0.92)
		print("STILL %s %s draws=%d prims=%d at=%s" % [p[0], p[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), player.global_position])
		# And what E does there: so many times, a picture every 0.6 s.
		if p.size() > 5:
			var ev: Object = load("res://test_input/real_input.gd")
			ranch.set("_interactive", true)
			var k := 0
			for n in p[5].to_int():
				ev.press(&"interact")
				await create_timer(0.1).timeout
				ev.release(&"interact")
				for q in 8:
					await create_timer(0.6).timeout
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(out.path_join("%s_e%02d.jpg" % [p[1], k]), 0.9)
					k += 1
	print("AREA_STILLS_DONE")
	quit()


func _enter(ranch: Node, id: String, place: Node3D) -> void:
	if id == "beach":
		place.call("show_for_probe")
		return
	place.call("_build")
	if id == "caves":
		place.call("step_in", true)
	else:
		place.set("inside", true)
		(ranch.get("rnl_world") as Node3D).visible = false
		ranch.call("in_the_wood", true)


func _leave(ranch: Node, id: String, place: Node3D) -> void:
	if id == "wood":
		place.set("inside", false)
		(ranch.get("rnl_world") as Node3D).visible = true
		ranch.call("in_the_wood", false)
	else:
		place.call("step_in", false)
