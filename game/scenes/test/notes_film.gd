extends SceneTree
## THREE PLAYTEST NOTES SEEN IN MOTION: N8 (penned ponies "locking their camera": you walk along the
## rail), N17 (you walk up to Tumble, circle her, press E) and N16 (the Everfree gate on its
## footbridge).   -- --out=<abs dir>     NOTES_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
var out := ""
var n := 0
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join("%02d.jpg" % n), 0.9)
	n += 1


func _put(at: Vector3, look: Vector3) -> void:
	ranch.call("_place_player", ranch.call("_ground_point", at) + Vector3(0, 0.1, 0), 0.0)
	_look(look)


func _look(p: Vector3) -> void:
	var d := p - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


func _wait(k: int) -> void:
	for i in k:
		await process_frame


func _run() -> void:
	ranch = await Boot.boot(self)
	for f in ["intro_mayor", "has_scoop", "tumble_joined", "met_fennel", "tour_done"]:
		ranch.get("_game_state").get("story").call("set_flag", f)
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	ranch.get("_world").call("set_elapsed", 200.0)
	# N8.
	var pen: Pen = null
	for slot in ranch.call("plot_slots"):
		if slot.get_built() is Pen:
			pen = slot.get_built() as Pen
			break
	var k := 0
	for id: StringName in [&"lyra", &"octavia", &"derpyhooves", &"applejack"]:
		pen.add_pony(PonyInstanceScript.create(id, 990100 + k))
		k += 1
	_put(pen.to_global(Vector3(-6, 0, 6.5)), pen.global_position)
	await _wait(90)
	for i in 3:
		var u := 0.5 + i * 0.25
		_put(pen.to_global(Vector3(lerpf(-6, 6, u), 0, 6.5)), pen.global_position)
		var turned := []
		for b: Node3D in pen.find_children("*", "CharacterBody3D", true, false):
			var to := player.global_position - b.global_position
			var f := -b.global_basis.z
			turned.append(roundi(rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(to.x, to.z)))))
		print("NOTES pen shot=%d player off each body's nose, degrees: %s" % [n, turned])
		await _wait(45)
		await _shoot()
	# N17.
	ranch.get("people").call("populate")
	await _wait(5)
	var tb: Node3D = ranch.get("people").call("npc", &"tumble")
	if tb != null:
		tb.global_position = player.global_position + Vector3(2, 0.2, 2)
		tb.call("set_mode_follow", player)
		await _wait(60)
	if tb != null:
		print("NOTES tumble stands %.1f m off" % player.global_position.distance_to(tb.global_position))
		var at0 := tb.global_position
		Input.action_press(&"move_forward")
		for i in 5:
			_look(tb.global_position)
			await _wait(16)
			if player.global_position.distance_to(tb.global_position) < 2.0:
				Input.action_release(&"move_forward")
			await _shoot()
		Input.action_release(&"move_forward")
		print("NOTES tumble moved %.2f m while you walked up; you stand %.1f m off" % [at0.distance_to(tb.global_position), player.global_position.distance_to(tb.global_position)])
		await _wait(20)
		_look(tb.global_position)
		await _wait(45)
		print("NOTES offered=%s cue=%s news=%s" % [ranch.get("people").call("candidates", player.global_position).size(), ranch.get("people").call("shows_talk_cue", &"tumble"), ranch.get("people").call("has_news", &"tumble")])
		await _shoot()
		var e := InputEventAction.new()
		e.action = &"interact"
		e.pressed = true
		Input.parse_input_event(e)
		await _wait(6)
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		await _wait(40)
		print("NOTES talking=%s" % ranch.get("people").call("is_talking"))
		await _shoot()
	# N16.
	var fence: Node3D = ranch.get_node_or_null(^"Regions/Fence_everfree")
	if fence != null:
		if bool(ranch.get("people").call("is_talking")):
			ranch.get("people").call("end_talk") if ranch.get("people").has_method("end_talk") else null
		print("NOTES everfree gate open=%s radius=%.0f" % [fence.call("is_open"), fence.call("ring_radius")])
		var g: Vector3 = fence.call("gate_position")
		var outward: Vector3 = fence.call("gate_point", 11.0)
		_put(outward, g)
		await _wait(40)
		await _shoot()
		_put(fence.call("gate_point", 4.0), g)
		await _wait(30)
		await _shoot()
	print("NOTES_DONE")
	quit()
