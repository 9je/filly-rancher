extends "res://scenes/test/games_reel.gd"
## IS ANYTHING IN FRONT OF THE LENS? (playtest 2026-12-24: "tracking a pony minigame through a wall so you
## can't see anything".) Plays games in the valley as games_reel.gd does and measures, ten times a second, whether
## something solid or drawn stands between the lens and her (or whatever the game says is to be watched).
##   headless:  -s res://scenes/test/sight_probe.gd -- --ponies=bonbon,trixie@-8,-3 --out=/abs --homes=2
##   filmed:    the same through the queue, with --film=6 (a picture every 6 ticks, <out>/f_<n>.jpg)
##   catch:<pony>@x,z   no play: Hunt runs her game, it is won at once, and her ending and the card are filmed
##   time:<pony>@x,z    the same, not filmed: how long every frame of it took (FRAMES ...)
##   --card=/abs/old_card.gd   with another catch card (what it was before)
## SIGHT <pony> hidden <total s> longest <s> ... SIGHT_DONE
const OG := preload("res://world/open_ground.gd")
var _tick := 0
var _pic := 0
var _hid := 0.0
var _most := 0.0
var _all := 0.0
var _where := ""
var _filming := true
var _us := 0
var _looks := 0
var _drawn := 0.0
var _timing := false
var _last := 0
var _took: Array[float] = []
var _marks := {}
var _gpu: Array[float] = []


func _snap(_k: int) -> void:
	pass


func _game() -> Node3D:
	if rnl == null or not is_instance_valid(shown):
		return null
	for n in rnl.get_children():
		if n.has_method("play_shot") and not n.is_queued_for_deletion() and n.get(&"pony") == shown:
			return n
	return null


func _process(_d: float) -> bool:
	_tick += 1
	if _timing:
		var now := Time.get_ticks_usec()
		if _last > 0:
			_took.append((now - _last) / 1000.0)
			_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		_last = now
		return false
	var g := _game()
	var cam := root.get_camera_3d()
	if arg.has("film") and _filming and _tick % int(arg.film) == 0 and (g != null or _catching) and is_instance_valid(shown):
		var img := root.get_texture().get_image()
		var w := int(arg.get("wide", "960"))
		img.resize(w, w * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
		img.save_jpg(String(arg.out).path_join("f_%04d.jpg" % _pic), 0.88)
		_pic += 1
	if g == null or cam == null or _tick % 6 != 0 or g.get(&"phase") != &"play" or bool(g.get(&"won")):
		return false
	var to: Vector3 = shown.global_position + Vector3(0, 1.0, 0)
	if g.get(&"big") == true:
		to = g.get(&"mid") + Vector3(0, 1.0, 0)
	var c := Time.get_ticks_usec()
	var drawn := bool(g.call("drawn_between", to, cam.global_position))
	_us += Time.get_ticks_usec() - c
	_looks += 1
	if drawn:
		_drawn += 0.1
	if _hides(cam.global_position, to):
		_hid += 0.1
		_all += 0.1
		if _hid > _most:
			_most = _hid
			_where = "lens %s her %s you %s at %.1f" % [cam.global_position.snapped(Vector3.ONE * 0.1), to.snapped(Vector3.ONE * 0.1),
				player.global_position.snapped(Vector3.ONE * 0.1), float(g.get(&"play_t"))]
	else:
		_hid = 0.0
	return false


func _hides(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(b, a, LayersScript.PROPS | LayersScript.TERRAIN | LayersScript.CANOPY)
	return not (ranch as Node3D).get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _play(id: StringName, where: String) -> void:
	_hid = 0.0
	_most = 0.0
	_all = 0.0
	_drawn = 0.0
	_us = 0
	_looks = 0
	_where = ""
	_catching = String(id).contains(":")
	if _catching:
		await _catch(StringName(String(id).get_slice(":", 1)), where, String(id).begins_with("time"))
	else:
		await super(id, where)
	print("SIGHT %s hidden %.1f longest %.1f drawn %.1f (%d us a look) %s" % [id, _all, _most, _drawn, _us / maxi(_looks, 1), _where])


var _catching := false


## Her own ending and what the HUD does about it, for real: Hunt's game, won at once.
func _catch(id: StringName, where: String, timed: bool) -> void:
	var at := Vector3(float(where.get_slice(",", 0)), 0, float(where.get_slice(",", 1)))
	at.y = float(rnl.call("height_at", at.x, at.z))
	_clear_herd()
	var hunt: Node = ranch.get("hunt")
	var enc: Node = hunt.get("encounters")
	hunt.set_physics_process(true)
	var pony: Node3D = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/%s.tres" % id), {}, at + Vector3(0, 0.2, 0), 4.0)
	if pony == null:
		print("SIGHT_MISSING no ", id)
		quit(1)
		return
	if pony.has_meta(&"canon_id"):
		pony.remove_meta(&"canon_id")
	player.global_position = at + Vector3(5, 0.4, 1.5)
	player.global_position.y = float(rnl.call("height_at", player.global_position.x, player.global_position.z)) + 0.3
	_filming = false
	var g: Node3D = null
	for i in 900:
		await physics_frame
		g = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
		if g != null and g.get(&"phase") == &"play" and i > 60:
			break
	if g == null:
		print("SIGHT_MISSING game of ", id)
		quit(1)
		return
	shown = pony
	if arg.has("card") and not _marks.has("old"):
		_marks["old"] = true
		var hud := ranch.get_node("HUD")
		(hud.get("_catch_card") as Node).free()
		var old: Control = (load(arg.card) as GDScript).new()
		(hud.get("_catch_layer") as Node).add_child(old)
		hud.set("_catch_card", old)
	_filming = not timed
	_timing = timed
	if timed:
		# As fast as it will go: a capped frame hides what it costs.
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		_gpu.clear()
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	_took.clear()
	_last = 0
	if timed:
		for i in 60:
			await physics_frame
	if arg.has("parts"):
		# What the frame she is won in is made of, each piece alone, cold.
		var beam: Object = hunt.get("beam")
		var inst: Object = beam.call("mint_for", pony)
		var c := Time.get_ticks_usec()
		if arg.parts == "2":
			for i in 100:
				await physics_frame
				g.call("_warm_the_catch")
				g.call("_keep_warm")
			print("PART warmed ", root.get_meta(&"catch_kept", []), g.get("_warming"))
			var gs: Object = ranch.get("_game_state")
			var jobs := {
				"note": func() -> void: gs.get("onboarding").call("note", &"catch"),
				"var": func() -> void: gs.get("story").call("add_var", "catches"),
				"night": func() -> void: ranch.call("_end_night_out", inst.get("uid")),
				"sting": func() -> void: ranch.call("_catch_sting", inst),
				"recall": func() -> void: ranch.call("_apply_beam_recall"),
				"novelty": func() -> void: ranch.call("_novelty_catch", inst),
				"board": func() -> void: ranch.call("_pay_out", ranch.get("_board").call("on_caught", inst.call("data"), &"ranch")),
				"mark": func() -> void: gs.get("compendium").call("mark_caught", &"trixie"),
				"store": func() -> void:
					for con: Dictionary in (beam.get("_storage") as Object).get_signal_connection_list(&"changed"):
						var from := Time.get_ticks_usec()
						(con["callable"] as Callable).call()
						print("PART   on store %s %.2f" % [con["callable"], (Time.get_ticks_usec() - from) / 1000.0])
					(beam.get("_storage") as Object).call("store", inst),
				"hud": func() -> void: ranch.get_node("HUD").call("_on_captured", inst),
				"j_look": func() -> void: pony.call("look"),
				"j_made": func() -> void: BloomCeremony.sparkles([Color.RED, Color.WHITE, Color.BLUE] as Array[Color]).free(),
				"j_hop": func() -> void: pony.call("play_action", &"hop"),
				"j_sound": func() -> void: hunt.call("_sound", &"capture_success", pony.global_position),
				"j_trauma": func() -> void: rig.call("add_trauma", 0.1),
				"j_star": func() -> void: BloomCeremony.star_texture(),
				"j_made2": func() -> void: BloomCeremony.sparkles([Color.RED, Color.WHITE, Color.BLUE] as Array[Color]).free(),
				"juice": func() -> void: hunt.call("_juice", pony, Color.WHITE),
				"ring": func() -> void: hunt.get("ring").call("burst", Color.WHITE),
				"free": func() -> void: g.free(),
			}
			for k: String in jobs:
				c = Time.get_ticks_usec()
				(jobs[k] as Callable).call()
				print("PART %s %.2f ms" % [k, (Time.get_ticks_usec() - c) / 1000.0])
			quit(0)
			return
		for con: Dictionary in beam.get_signal_connection_list(&"captured"):
			var f: Callable = con["callable"]
			c = Time.get_ticks_usec()
			f.call(inst)
			print("PART %s.%s %.1f ms" % [f.get_object(), f.get_method(), (Time.get_ticks_usec() - c) / 1000.0])
		for con: Dictionary in hunt.get_signal_connection_list(&"won_over"):
			var f: Callable = con["callable"]
			c = Time.get_ticks_usec()
			f.call(pony, inst)
			print("PART %s.%s %.1f ms" % [f.get_object(), f.get_method(), (Time.get_ticks_usec() - c) / 1000.0])
		for m: String in ["_catch_sting", "_novelty_catch"]:
			c = Time.get_ticks_usec()
			ranch.call(m, inst)
			print("PART again %s %.1f ms" % [m, (Time.get_ticks_usec() - c) / 1000.0])
		c = Time.get_ticks_usec()
		(hunt.get("line") as Object).call("claim", pony, inst)
		print("PART claim %.1f ms" % ((Time.get_ticks_usec() - c) / 1000.0))
		c = Time.get_ticks_usec()
		var sp: Node3D = load("res://world/bloom_ceremony.gd").sparkles([Color.RED, Color.WHITE, Color.BLUE] as Array[Color])
		print("PART sparkles made %.1f ms" % ((Time.get_ticks_usec() - c) / 1000.0))
		c = Time.get_ticks_usec()
		ranch.add_child(sp)
		print("PART sparkles in %.1f ms" % ((Time.get_ticks_usec() - c) / 1000.0))
		for id_: StringName in [&"capture_success"]:
			c = Time.get_ticks_usec()
			hunt.call("_sound", id_, pony.global_position)
			print("PART sound %.1f ms" % ((Time.get_ticks_usec() - c) / 1000.0))
		c = Time.get_ticks_usec()
		hunt.call("_juice", pony, Color.WHITE)
		print("PART juice %.1f ms" % ((Time.get_ticks_usec() - c) / 1000.0))
	var at_win := _took.size()
	var at_home := -1
	var at_card := -1
	g.call("win")
	print("CATCH won at pic ", _pic)
	var card: Control = ranch.get_node("HUD").call("catch_card")
	var seen := false
	for i in (9 if not arg.has("parts") else 1) * 60:
		await physics_frame
		if at_home < 0 and not (enc.get("_games") as Dictionary).has(pony.get_instance_id()):
			at_home = _took.size()
			print("CATCH home at pic ", _pic)
		if not seen and bool(card.call("is_showing")):
			seen = true
			at_card = _took.size()
			print("CATCH card at pic ", _pic, " cinematic ", Cinematic.is_playing())
	print("CATCH end pic ", _pic, " card seen ", seen)
	_timing = false
	hunt.set_physics_process(false)
	if timed:
		var part := func(name: String, a: int, b: int) -> void:
			var some := _took.slice(a, b)
			if some.is_empty():
				return
			var sum := 0.0
			for x in some:
				sum += x
			var top := some.duplicate()
			top.sort()
			top.reverse()
			var gpu := 0.0
			for x in _gpu.slice(a, b):
				gpu += x / some.size()
			print("GPU %s avg %.2f ms worst %.2f" % [name, gpu, _gpu.slice(a, b).max()])
			print("FRAMES %s %s n %d avg %.2f ms worst %s (worst at +%d)" % [id, name, some.size(), sum / some.size(),
				" ".join(top.slice(0, 5).map(func(x: float) -> String: return "%.1f" % x)), some.find(top[0])])
			print("EACH ", name, " ", " ".join(some.slice(0, 60).map(func(x: float) -> String: return "%.0f" % x)))
		part.call("before", 5, at_win)
		part.call("ending", at_win, at_home - 2)
		part.call("won", at_home - 2, at_card - 1)
		part.call("card", at_card - 1, _took.size())
