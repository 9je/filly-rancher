extends SceneTree
## THE FIRST MINUTES, FILMED (2026-12-22): a new game as a player starts it (creator confirmed), the
## Mayor's welcome, then a bot that walks after Tumble from one tour stop to the next and on to the
## first pony. A still a second, and a line for everything that changes.
## Past the first pony it plays on by the goal card: her game (game.bot), home to the pens, Sunny
## Acres (E at each place, E again on whatever menu opens), until two ponies have been sent.
##   run with --fixed-fps 30   -- --out=<abs> [--secs=200] [--skip]     FIRST <t> <what>    FIRST_DONE
## --skip leaves the welcome out. (Not headless: nobody opens the creator there.)
const BootIntentScript := preload("res://world/boot_intent.gd")
const RealInputScript := preload("res://test_input/real_input.gd")
var out := ""
var secs := 200.0
var skip := false
var film := false
var every := 1.0
var ranch: Node
var player: CharacterBody3D
var on := false
var _n := 0
var _t0 := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--frames="):  # (scratchpad/look.sh)
			out = a.substr(9)
			film = true
		elif a.begins_with("--every="):
			every = float(a.substr(8))
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
		elif a == "--skip":
			skip = true
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _now() -> float:
	return (Engine.get_process_frames() - _t0) / 30.0


func _frame() -> void:
	await process_frame
	if not on:
		return
	_n += 1
	if _n % maxi(roundi(30.0 * every), 1) == 0:
		# (Without a screen, --headless -- --people: the words alone.)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if every < 3.0:
				img.resize(640, 360)
			img.save_jpg(out.path_join(("f_%04d.jpg" if film else "%04d.jpg") % roundi(_n / (30.0 * every))), 0.88)
		print("ASK %04d %s" % [roundi(_n / (30.0 * every)), JSON.stringify((load("res://scenes/test/screen_text.gd") as GDScript).call("of", self))])


func _tap(action: StringName) -> void:
	RealInputScript.press(action)
	await process_frame
	await process_frame
	RealInputScript.release(action)


## WHO IS IN YOUR WAY (playtest 2026-12-26, "first pony standing in way still"): between your camera and you, or on the
## line to where you are sent, near enough to walk into. One line a second.
func _in_way(to: Vector3) -> void:
	var cam := root.get_camera_3d()
	if cam == null:
		return
	var me := player.global_position
	for who in get_nodes_in_group(&"pony_body") + get_nodes_in_group(Npc.GROUP):
		var n := who as Node3D
		if n == null or n == player or not n.is_visible_in_tree():
			continue
		var at := n.global_position + Vector3(0, 0.9, 0)
		var name := str(n.name) if n is Npc else (str(n.call("get_data").id) if n.has_method("get_data") and n.call("get_data") != null else str(n.name))
		if Geometry3D.get_closest_point_to_segment(at, cam.global_position, me + Vector3(0, 1.0, 0)).distance_to(at) < 0.9:
			_say("LENS %s at %s, %.1f m from the lens" % [name, n.global_position.snapped(Vector3.ONE * 0.1), at.distance_to(cam.global_position)])
		if to == Vector3.INF:
			continue
		var way := (to - me) * Vector3(1, 0, 1)
		var off := (n.global_position - me) * Vector3(1, 0, 1)
		var along := off.dot(way.normalized())
		if along > 0.3 and along < minf(7.0, way.length() - 0.5) and (off - way.normalized() * along).length() < 0.9:
			_say("WAY %s %.1f m ahead of you, %s" % [name, along, n.global_position.snapped(Vector3.ONE * 0.1)])


func _say(what: String) -> void:
	print("FIRST %.1f %s" % [_now(), what])


## --sent=: how many she sends home before the film ends.
var stop_at := 2
var derpy := false


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sent="):
			stop_at = int(a.substr(7))
		derpy = derpy or a == "--derpy"
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	while current_scene == null or current_scene.get("boot_done") == null or not bool(current_scene.get("boot_done")):
		await process_frame
	ranch = current_scene
	for i in 60000:
		await process_frame
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		if Cinematic.is_playing():
			break
	player = ranch.get("player")
	_t0 = Engine.get_process_frames()
	on = true
	_say("welcome playing=%s" % Cinematic.is_playing())
	if skip:
		Cinematic.shared(self).skip()
	var story: Object = ranch.call("get_story")
	var rig: Node3D = ranch.get("_rig")
	var seen_line := ""
	var was := ""
	var scene := true
	var stuck := 0.0
	var last := player.global_position
	var sent := 0
	var idle := 0.0
	var idle_at := Vector3.INF
	var tap := 0.0
	var dodge := 0.0  # wedged: another way for a second, hopping
	var dodge_yaw := 0.0
	while _now() < secs:
		await _frame()
		if Cinematic.is_playing() != scene:
			scene = Cinematic.is_playing()
			_say("scene %s" % ("on" if scene else "off"))
		if _n % 90 == 0 and not scene:
			idle = idle + 3.0 if player.global_position.distance_to(idle_at) < 1.0 else 0.0
			idle_at = player.global_position
			var gs := ""
			var en: Node = ranch.find_child("Encounters", true, false)
			for g: Node3D in (en.get("_games") as Dictionary).values():
				if is_instance_valid(g) and is_instance_valid(g.pony):
					gs += " %s %s%s t=%.1f d=%.1f" % [String(g.get_script().resource_path).get_file(), g.phase, " WAITING" if g.waiting() else "", g.t, g.pony.global_position.distance_to(player.global_position)] + " her %s v %.1f state %s" % [g.pony.global_position.snappedf(0.1), g.pony.velocity.length(), g.pony.state]
			_say("at %s%s" % [player.global_position.round(), gs])
			if idle >= 27.0:
				_say("STANDING STILL, giving up")
				break
		if scene:
			Input.action_release(&"move_forward")
			continue
		var o: Dictionary = ranch.call("current_objective")
		var words := String(o.get("words", ""))
		if words != was:
			was = words
			_say("goal '%s'" % words)
		# What the screen itself says to do: the goal was set and the line stood empty all the same (2026-12-31).
		var card: Control = ranch.get("_task_card")
		var line := String(card.call("words")) if card != null and card.is_visible_in_tree() else ""
		if line != seen_line:
			seen_line = line
			_say("line '%s'" % line)
		if int(story.get("deliveries")) != sent:
			sent = int(story.get("deliveries"))
			_say("SENT %d, bits %s" % [sent, ranch.call("_current_bits")])
			if sent >= stop_at:
				break
		tap -= 1.0 / 30.0
		var enc: Node = ranch.find_child("Encounters", true, false)
		var game: Node3D = null
		if String(o.get("goal", "")) == "catch" and enc != null:
			for g: Node3D in (enc.get("_games") as Dictionary).values():
				if is_instance_valid(g) and is_instance_valid(g.pony) \
						and g.pony.global_position.distance_to(player.global_position) < 26.0 and not g.won \
						and (game == null or g.pony.global_position.distance_to(player.global_position) < game.pony.global_position.distance_to(player.global_position)):
					game = g
		if not bool(ranch.call("_no_other_menu_open")) or bool(ranch.get("people").call("is_talking")):
			Input.action_release(&"move_forward")
			if tap <= 0.0:
				tap = 1.6
				_say("menu or talk: Enter")
				if (ranch.get("depot_menu") as Node).call("is_confirming"):
					_tap(&"ui_up")
					for k in 8:
						await _frame()
				_tap(&"interact" if bool(ranch.get("people").call("is_talking")) else &"ui_accept")
			continue
		if game != null and game.phase == &"play":
			var b: Dictionary = game.bot(true)
			var to: Vector3 = b.get("to", Vector3.INF)
			if game.waiting():
				to = game.pony.global_position
			if bool(b.get("act", false)) and tap <= 0.0 and game.can_act():
				tap = 0.3
				_tap(&"interact")
			var g2 := (to - player.global_position) * Vector3(1, 0, 1) if to != Vector3.INF else Vector3.ZERO
			if g2.length() > 0.25:
				rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-g2.x, -g2.z), 0.3)
				Input.action_press(&"move_forward", clampf(g2.length() / 1.5, 0.35, 1.0))
			else:
				Input.action_release(&"move_forward")
			continue
		if game != null and game.phase == &"show" and not game.waiting() and game.pony.global_position.distance_to(player.global_position) < 11.0:
			Input.action_release(&"move_forward")
			continue
		# --derpy: by way of Derpy's mishap, once somepony has gone home.
		if derpy and sent > 0 and not story.call("has_flag", "cine_derpyhooves"):
			o = o.duplicate()
			o["goal"] = "market"
		var place: Array = ranch.call("_guide_place", StringName(o.get("goal", &"catch")))
		var n := place[0] as Node3D if not place.is_empty() else null
		if n == null:
			if _n % 300 == 0:
				_say("NOWHERE TO GO goal=%s" % str(o))
				for p: Node3D in ranch.get("spawner").call("get_spawned"):
					var reg: RegionData = ranch.call("_regions_registry").region_at(Vector2(p.global_position.x, p.global_position.z))
					print("  WILD %s d=%.0f at=%s canon=%s region=%s open=%s" % [(p.call("get_data") as PonyData).id, p.global_position.distance_to(player.global_position),
						p.global_position.round(), p.get_meta(&"canon_id", ""), reg.id if reg != null else &"-", ranch.call("is_region_open", reg.id) if reg != null else true])
			continue
		var d := n.global_position - player.global_position
		if _n % 30 == 0:
			_in_way(n.global_position)
		if (d * Vector3(1, 0, 1)).length() < 2.2 or (stuck > 0.4 and d.length() < 5.0):
			if tap <= 0.0:
				tap = 1.2
				_say("E at %s (%s)" % [o.get("goal", ""), ranch.get("_prompt_text") if ranch.get("_prompt_text") != null else ""])
				_tap(&"interact")
			if (d * Vector3(1, 0, 1)).length() < 1.2:
				Input.action_release(&"move_forward")
				continue
		dodge -= 1.0 / 30.0
		var want := atan2(-d.x, -d.z) + (dodge_yaw if dodge > 0.0 else 0.0)
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, want, 0.2)
		Input.action_press(&"move_forward")
		if dodge > 0.0 and _n % 12 == 0:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		if _n % 15 == 0:
			stuck = stuck + 0.5 if player.global_position.distance_to(last) < 0.6 else 0.0
			last = player.global_position
			if stuck >= 1.0:
				stuck = 0.0
				dodge = 1.5
				dodge_yaw = (1.6 + randf()) * (1.0 if randf() > 0.5 else -1.0)
				_say("stuck at %s" % last)
	Input.action_release(&"move_forward")
	for i in 150:
		await _frame()
	_say("end at %s" % player.global_position)
	print("FIRST_DONE")
	quit()
