extends SceneTree
## ONCE MORE (world/rematch.gd) on the real ranch: three of yours in a pen, a morning on Day 5, one of them comes out by herself; you
## go to her, E, her game is on, it is won, she is paid for and goes home, and the one in the pen is back.
##   [--only=lyra] [--frames=<abs>]  REMATCH_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const RI := preload("res://test_input/real_input.gd")
var out := ""
var shots := 0


func _initialize() -> void:
	_run.call_deferred()


func snap(what: String) -> void:
	print("REMATCH ", what)
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := Shot.of(root)
	img.resize(960, 540)
	img.save_jpg(out.path_join("f_%04d.jpg" % shots), 0.88)
	shots += 1


func _run() -> void:
	var only: PackedStringArray = ["lyra", "berrypunch", "scootaloo"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	(ranch.get("_world") as Object).call("set_elapsed", 4 * 1200.0 + 300.0)
	var player: CharacterBody3D = ranch.get("player")
	for i in 320:
		await physics_frame
	var pen: Node3D = null
	for p: Node in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	for id in only:
		var inst := PonyInstance.create(StringName(id))
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		pen.call("add_pony", inst)
		(ranch.call("get_story") as Object).call("set_var", "rm_yours_" + id, 2)
	var r: Node3D = ranch.call("rematch")
	print("REMATCH in the pen, before: ", (r.call("_yours") as Dictionary).values().map(func(v: Array) -> Array: return [v[1].visible, v[1].is_visible_in_tree(), v[1].has_meta(StageActor.AWAY)]))
	print("REMATCH pick ", r.call("pick", 4), " free=", ranch.call("scene_free"), " mid=", ranch.call("mid_story"))
	for i in 3600:
		await physics_frame
		if r.get("pony") != null:
			break
	var her: Node3D = r.get("pony")
	if her == null:
		print("REMATCH BAD nobody came; look=%s today=%s wait=%s" % [r.get("_look"), r.get("today"), r.get("_wait")])
		print("REMATCH_DONE")
		quit()
		return
	var id: StringName = r.get("id")
	var kept: Node3D = r.get("_kept")
	print("REMATCH out: %s at %s, the one in the pen seen=%s" % [id, her.global_position, kept.is_visible_in_tree()])
	var hunt: Object = ranch.get("hunt")
	var enc: Object = hunt.get("encounters")
	var hud_bits := int(ranch.get("_game_state").get("bits"))
	var off := Vector3(6.0, 0.4, 3.0)
	player.global_position = her.global_position + off
	(ranch.get("_rig") as Object).call("reset_look", atan2(off.x, off.z))
	for i in 90:
		await physics_frame
	await snap("she waits")
	player.global_position = her.global_position + off.normalized() * 1.9 + Vector3.UP * 0.2
	for i in 60:
		await physics_frame
	await snap("by her: offer '%s'" % enc.call("offer", "E"))
	RI.press(&"interact")
	for i in 4:
		await physics_frame
	RI.release(&"interact")
	var g: Node = null
	for i in 900:
		await physics_frame
		g = (enc.get("_games") as Dictionary).get(her.get_instance_id())
		if g != null and StringName(g.get("phase")) == &"play":
			break
		if i in [60, 200]:
			await snap("her show, %s" % (g != null))
	if g == null:
		print("REMATCH BAD no game")
		print("REMATCH_DONE")
		quit()
		return
	await snap("she plays, tier %s" % g.get("tier"))
	g.call("win")
	for i in 1500:
		await physics_frame
		if i % 90 == 30 and i < 700:
			await snap("after, going=%s" % r.get("_going"))
		if r.get("pony") == null:
			break
	for i in 200:
		await physics_frame
	print("REMATCH kept: visible %s away %s" % [kept.visible, kept.get_meta(StageActor.AWAY, [])])
	print("REMATCH end: home=%s kept seen=%s stars=%s bits %d -> %s line=%s" % [r.get("pony") == null, kept.is_visible_in_tree(), r.call("stars_of", id), hud_bits,
		ranch.get("_game_state").get("bits"), (ranch.get("follower_line") as Object).call("count")])
	print("REMATCH_DONE")
	quit()
