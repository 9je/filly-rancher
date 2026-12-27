extends SceneTree
## ROWS OF THE PLAYTEST LIST, MET AS A PLAYER MEETS THEM (docs/playtest-2026-12-24.md; the checker of 2026-12-27): short scenes
## with the real keys, a picture of each moment the owner wrote about.
##   -- --frames=<abs> --rows=name,spike,veil,hop,depot,trail,...      ROW <what>    PIC <n> <what>    ROWS_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const OpenGround := preload("res://world/open_ground.gd")
var args := {}
var ranch: Node
var player: CharacterBody3D
var rig: Node
var story: Object
var enc: Node
var _shot := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func pic(tag: String) -> void:
	if not args.has("frames") or DisplayServer.get_name() == "headless":
		print("PIC - ", tag)
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_jpg("%s/f_%04d.jpg" % [args.frames, _shot], 0.88)
	print("PIC %d %s" % [_shot, tag])
	_shot += 1


func wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await process_frame


func key(k: Key, held := 0.05) -> void:
	RealInput.key(k, true)
	await wait(held)
	RealInput.key(k, false)
	await wait(0.1)


func height(x: float, z: float) -> float:
	return float(ranch.get("terrain").call("height_at", x, z))


func put(at: Vector3, to: Vector3) -> void:
	player.global_position = Vector3(at.x, height(at.x, at.z) + 0.1, at.z)
	player.velocity = Vector3.ZERO
	look(to)
	await wait(0.6)


func look(to: Vector3) -> void:
	var d := to - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


## W held, the camera on `to`, until `near` or `secs`; a picture every `every`.
func walk(to: Callable, near: float, secs: float, tag := "", every := 0.0) -> bool:
	var t := 0.0
	var due := 0.0
	RealInput.key(KEY_W, true)
	while t < secs:
		var p: Vector3 = to.call()
		var d := (p - player.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			break
		look(p)
		await physics_frame
		t += 1.0 / 60.0
		if every > 0.0 and t >= due:
			due += every
			await pic("%s %.1f s" % [tag, t])
	RealInput.key(KEY_W, false)
	return t < secs


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	enc = ranch.get("hunt").get("encounters")
	rig = enc.get("rig")
	ranch.set("_interactive", true)
	for r in String(args.get("rows", "name,spike,veil,hop,depot")).split(","):
		print("ROW ", r)
		await call("_row_" + r)
		paused = false
		Cinematic.shared(self).skip()
		await wait(0.3)
	print("ROWS_DONE")
	quit()


## P6 "Name entry is capped too short", P11 "Kind of pony says earth pon".
func _row_name() -> void:
	var cs: Node = ranch.get("creation_screen")
	var mine: Object = ranch.call("get_player_look") if ranch.has_method("get_player_look") else null
	for size: float in [1.0, 1.5]:
		MenuStyle.text_scale = size
		cs.call("open", mine)
		await wait(1.0)
		var box: LineEdit = cs.get("_name_box")
		box.grab_focus()
		box.text = ""
		for ch in "Princess Moonlight Sparklehoof the Second":
			var e := InputEventKey.new()
			e.pressed = true
			e.unicode = ch.unicode_at(0)
			e.keycode = OS.find_keycode_from_string(ch.to_upper()) if ch != " " else KEY_SPACE
			Input.parse_input_event(e)
			await process_frame
			var u := e.duplicate() as InputEventKey
			u.pressed = false
			Input.parse_input_event(u)
		await wait(0.5)
		print("ROW name typed '%s' (%d)" % [box.text, box.text.length()])
		await pic("name at %d%%" % int(size * 100))
		cs.call("set_step", 0)
		await wait(0.5)
		await pic("kind of pony at %d%%" % int(size * 100))
		for s in [2, 3]:
			cs.call("set_step", s)
			await wait(0.4)
			await pic("step %d at %d%%" % [s, int(size * 100)])
		cs.call("confirm")
		await wait(0.6)
		paused = false
	MenuStyle.text_scale = 1.0
	# Where her name is read after that.
	(ranch.call("get_story") as Object).call("post", &"weather_survey")
	if bool(ranch.call("open_mailbox_letter")):
		await wait(1.0)
		await pic("a letter to her")
		(ranch.get("letter_panel") as Node).call("close")
	paused = false
	await wait(0.3)
	ranch.call("open_mail_page")
	await wait(0.8)
	await pic("the pause page")
	(ranch.get("pause_menu") as Node).call("close")


## P13 "Spikes text is all misaligned words on several lines".
func _row_spike() -> void:
	var spike: Node3D = ranch.get("spike")
	print("ROW spike at ", spike.global_position if spike != null else null)
	var hud: Node = ranch.get_node(^"HUD")
	for size: int in [100, 150]:
		MenuStyle.text_scale = size / 100.0
		await put(spike.global_position + Vector3(2.4, 0, 2.4), spike.global_position)
		for i in 3:
			ranch.call("ask_spike") if i > 0 else await key(KEY_E)
			await wait(1.2)
			print("ROW spike says '%s'" % hud.call("toast_text"))
			await pic("Spike %d at %d%%" % [i, size])
			await wait(6.0)
	MenuStyle.text_scale = 1.0


## P16 "places we can get into early before buying": up to the shield round each, hopping at it.
func _row_veil() -> void:
	for v: Node3D in ranch.get("_veils"):
		var f: Object = v.get("fence")
		var c: Vector2 = f.call("region").centre
		var g: Vector3 = f.call("gate_point", -3.0)
		var mid := Vector3(c.x, 0, c.y)
		var d := Vector3(g.x - c.x, 0, g.z - c.y).normalized()
		var r: float = v.call("radius")
		var inn := INF
		for way: float in [0.0, 1.3]:
			var e := d.rotated(Vector3.UP, way)
			await put(mid + e * (r + 7.0), mid)
			RealInput.key(KEY_W, true)
			RealInput.key(KEY_SHIFT, true)
			for i in 300:
				if i % 45 == 20:
					RealInput.key(KEY_SPACE, true)
				elif i % 45 == 26:
					RealInput.key(KEY_SPACE, false)
				if i < 20:
					look(mid)
				await physics_frame
				var now := Vector2(player.global_position.x - c.x, player.global_position.z - c.y).length() - r
				if now < -0.5 and inn >= -0.5:
					print("ROW veil %s: past it, scene %s, nothing on %s, games %s" % [f.call("region").id, Cinematic.is_playing(), ranch.call("_nothing_on"),
						(enc.call("live_others", null) as Array).map(func(p: Node3D) -> String: return "%s %.1f m in" % [p.call("get_data").id, r - Vector2(p.global_position.x - c.x, p.global_position.z - c.y).length()])])
				inn = minf(inn, now)
				if way == 0.0 and i in [70, 130]:
					await pic("%s, at its edge" % f.call("region").id)
			for k: Key in [KEY_W, KEY_SHIFT, KEY_SPACE]:
				RealInput.key(k, false)
		print("ROW veil %s open %s: furthest in %.2f m" % [f.call("region").id, f.call("is_open"), -inn])


## P18 "Having to do cmc games again when they hop the fence".
func _row_hop() -> void:
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 300.0)
	await wait(0.5)
	var slot: Node = (ranch.call("plot_slots") as Array)[0]
	if slot.call("get_built") == null:
		slot.call("build", ranch.call("_plots_catalogue").by_id(&"pen_small"))
	await wait(0.3)
	var pen: Node = slot.call("get_built")
	var inst := PonyInstance.create(&"scootaloo")
	ranch.get("_game_state").call("add_pony", inst)
	pen.call("add_pony", inst)
	await wait(0.5)
	ranch.call("_escape_artists")
	await wait(0.2)
	var she: Node3D = null
	for p: Node3D in get_nodes_in_group(&"pony_body"):
		if p.has_meta(&"escaped"):
			she = p
	print("ROW hop out: ", she)
	if she == null:
		return
	await put(she.global_position + Vector3(9, 0, 5), she.global_position)
	await pic("she hopped the fence")
	var began := false
	var t := 0.0
	RealInput.key(KEY_W, true)
	while t < 8.0 and is_instance_valid(she) and she.has_meta(&"escaped"):
		look(she.global_position)
		if she.global_position.distance_to(player.global_position) < 3.0:
			RealInput.key(KEY_W, false)
		await physics_frame
		t += 1.0 / 60.0
		began = began or not (enc.get("_games") as Dictionary).values().filter(func(g: Variant) -> bool: return is_instance_valid(g) and g.get("pony") == she and StringName(g.get("phase")) != &"").is_empty()
	RealInput.key(KEY_W, false)
	await wait(0.8)
	await pic("reached her")
	await wait(1.6)
	await pic("she comes along")
	print("ROW hop: with you after %.1f s, a game of hers began: %s" % [t, began])


## P44 "Send every bloomed drifter there still", P81 "Why is scootaloo only worth 5 color": the card and the Depot, days 2 and 4.
func _row_depot() -> void:
	var world: Object = ranch.get("_world")
	var gs: Object = ranch.get("_game_state")
	for f: String in ["has_scoop", "met_fennel", "tumble_joined", "met_bramble", "met_pip", "depot_explained"]:
		story.call("set_flag", f)
	var slot: Node = (ranch.call("plot_slots") as Array)[1]
	if slot.call("get_built") == null:
		slot.call("build", ranch.call("_plots_catalogue").by_id(&"pen_grand"))
	await wait(0.3)
	var pen: Node = slot.call("get_built")
	for id: StringName in [&"scootaloo", &"lyra", &"trixie", &"fluttershy"]:
		var inst := PonyInstance.create(id)
		gs.call("add_pony", inst)
		print("ROW pen took %s: %s" % [id, pen.call("add_pony", inst)])
	for day: int in [2, 4]:
		world.call("set_elapsed", (day - 1) * 1200.0 + 300.0)
		await wait(1.5)
		Cinematic.shared(self).skip()
		paused = false
		await wait(2.5)
		await pic("day %d, the goal card: %s" % [day, (ranch.call("current_objective") as Dictionary).get("words", "")])
		var menu: Node = ranch.get("depot_menu")
		menu.call("open")
		await wait(1.4)
		await pic("day %d, the Depot" % day)
		print("ROW depot day %d: %s" % [day, " | ".join(menu.call("drawn_lines"))])
		for tab in [1, 2]:
			menu.call("set_tab", tab)
			await wait(0.8)
			await pic("day %d, the Depot, tab %d" % [day, tab])
		menu.call("close")
		paused = false


## The short film of each area as it is bought.
func _row_reveal() -> void:
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 300.0)
	var bought: Array = ranch.get("_game_state").get("unlocks")
	for f: Object in ranch.call("get_region_fences"):
		if f.call("region") == null or bool(f.call("is_open")):
			continue
		ranch.set("_room", 0.0)
		bought.append(String(f.call("region").call("permit_id")))
		ranch.call("_apply_permits")
		for i in 600:
			ranch.set("_room", 0.0)
			await physics_frame
			if Cinematic.is_playing():
				break
		if not Cinematic.is_playing():
			print("ROW reveal %s: none" % f.call("region").id)
			continue
		for k in 3:
			await wait(1.2)
			await pic("%s bought, %.1f s" % [f.call("region").id, 1.2 * (k + 1)])
		for i in 400:
			if not Cinematic.is_playing():
				break
			await process_frame


## A canon pony's scene, walked up to; and where everypony is before it and after (P30, P125, P108).   --ids=rarity,octavia
func _row_canon() -> void:
	var sp: Node = ranch.get("spawner")
	(sp.get("_arrivals") as Array).clear()
	for id in String(args.get("ids", "rarity")).split(","):
		ranch.get("_world").call("set_elapsed", 1200.0 * 8 + 420.0)
		story.call("set_flag", "cine_%s" % id, false)
		var her: Node3D = null
		for k in 40:
			ranch.get("hunt").get("canon").call("place_all", sp, {}, 0)
			for p: Node3D in sp.call("get_spawned"):
				if is_instance_valid(p) and p.has_meta(&"canon_id") and StringName(p.get_meta(&"canon_id")) == StringName(id):
					her = p
			if her != null:
				break
			await wait(0.5)
		if her == null:
			print("CANON nopony ", id)
			continue
		var a := her.global_position
		var from := a
		for j in 16:
			var q := a + Vector3(cos(TAU * j / 16.0), 0, sin(TAU * j / 16.0)) * 15.0
			if OpenGround.room(q.x, q.z) > 1.2 and OpenGround.clear(a, q, 0.4):
				from = q
				break
		await put(from, a)
		await pic("%s before, you %s she %s" % [id, player.global_position.round(), her.global_position.round()])
		var who := her
		RealInput.key(KEY_W, true)
		var t := 0.0
		while t < 9.0 and not Cinematic.is_playing():
			if is_instance_valid(who):
				look(who.global_position)
			await physics_frame
			t += 1.0 / 60.0
		RealInput.key(KEY_W, false)
		print("CANON %s begins %s" % [id, Cinematic.is_playing()])
		var n := 0
		while Cinematic.is_playing() and n < 70:
			await pic("%s scene %d" % [id, n])
			n += 1
			await wait(1.0)
		for k in 5:
			var at := ""
			for p: Node3D in sp.call("get_spawned"):
				if is_instance_valid(p) and p.has_method("get_data") and p.call("get_data") != null and p.call("get_data").id == StringName(id):
					at = str(p.global_position.round())
			await pic("%s after %d, you %s she %s" % [id, k, player.global_position.round(), at])
			await wait(0.8)
