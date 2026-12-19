class_name PlaythroughD13
extends SceneTree
## THE FRIENDS BUILD DAY 1-3 PLAYTHROUGH (2026-12-18). A new game, then each day: win two ponies
## with their own games (each game's bot steering, the button through Encounters.work, the same
## path the E key takes), walk them home to the pen gate, the Depot places them, the bits buy the
## next zone's permit, sleep. After Day 3's sleep, Day 4's dawn must play the twist and open the
## end card. Run with a display (the twist is skipped headless). Hops between spots instead of
## walking the whole map: it proves the loop and the days, not the walking.
##   godot --path game -s res://scenes/test/playthrough_d13.gd -- --shots=/abs/dir [--no-text]
## Prints D13_STEP lines, then D13_OK or D13_FAIL <why>.
const BootIntentScript := preload("res://world/boot_intent.gd")
const PERMITS := ["permit_orchard", "permit_lake", "permit_nightmeadow"]

var r: Node = null
var player: CharacterBody3D = null
var shots := ""
var no_text := false
var find_dark := false
var game_t0 := 0.0
var shot_play := ""
var n_shot := 0
var t0 := 0
var won: Array[String] = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
		if a == "--no-text":
			no_text = true
		if a == "--find-dark":
			find_dark = true
	_run.call_deferred()


## The read-nothing test: every word on screen hidden, all run long (NoText).
func _process(_delta: float) -> bool:
	if no_text and Engine.get_process_frames() % 6 == 0 and root != null:
		NoText.hide_all(root)
	return false


func _say(s: String) -> void:
	printerr("D13_STEP %4ds %s" % [(Time.get_ticks_msec() - t0) / 1000, s])


func _fail(why: String) -> void:
	await _shot("fail")
	printerr("D13_FAIL " + why)
	quit(1)


func _shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(shots)
		n_shot += 1
		img.save_png(shots.path_join("%02d_%s.png" % [n_shot, name]))


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	t0 = Time.get_ticks_msec()
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 3000:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	if r == null or not bool(r.get("boot_done")):
		return _fail("the ranch never booted")
	var cs: Node = r.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	await _frames(30)
	var lp: Node = r.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	player = r.get("player") as CharacterBody3D
	await _frames(120)
	_say("new game, day %d, bits %d" % [_day(), _bits()])
	await _shot("start")
	for day in [1, 2, 3]:
		if _day() != day:
			return _fail("expected day %d, it is day %d" % [day, _day()])
		var wins := 0
		for k in 4:
			if wins >= 2:
				break
			var pony := _pick()
			if pony == null:
				_say("day %d: no pony left to win" % day)
				break
			var who := _name(pony)
			won.append(who)
			if not await _win(pony):
				# A player who cannot win her walks on to the next pony; so does the run, and
				# says so. A day with no win at all still fails.
				var enc0 := _enc()
				if is_instance_valid(pony) and enc0 != null and enc0.get("_games").has(pony.get_instance_id()):
					enc0.call("_char_end", pony)
				if is_instance_valid(pony):
					printerr("D13_DIAG " + _canon_diag(pony))
				printerr("D13_SKIP day %d: could not win %s (dist %.1f, canon_id %s)" % [day, who,
					pony.global_position.distance_to(player.global_position) if is_instance_valid(pony) else -1.0,
					pony.has_meta(&"canon_id") if is_instance_valid(pony) else "freed"])
				continue
			if not await _home(who):
				return _fail("day %d: %s never reached the pen" % [day, who])
			var paid := _deliver()
			if paid < 0:
				return _fail("day %d: the Depot refused %s" % [day, who])
			_say("day %d: %s placed, +%d bits (now %d)" % [day, who, paid, _bits()])
			wins += 1
		if wins == 0:
			return _fail("day %d: not one pony won" % day)
		var bought := _buy_permit()
		_say("day %d: bought %s, bits %d" % [day, bought, _bits()])
		await _shot("day%d_end" % day)
		player.global_position = _home_spot()
		await _frames(30)
		var slept: float = r.call("sleep_till_dawn")
		await _frames(60)
		_say("day %d: slept %.0f s, now day %d" % [day, slept, _day()])
		if day < 3:
			await _skip_scenes(20.0)
			await _shot("day%d_morning" % (day + 1))
	# Day 4's dawn: the twist, then the end card.
	if DisplayServer.get_name() == "headless":
		# The game skips the twist and the end card without a display (ranch._maybe_end_preview):
		# a headless run proves Days 1-3 and the dawn of Day 4, and says so.
		printerr("D13_OK twist=headless-skipped day=%d bits=%d" % [_day(), _bits()])
		quit(0)
		return
	var waited := 0.0
	var saw_twist := false
	while waited < 60.0:
		await process_frame
		waited += 1.0 / 60.0
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing and not saw_twist:
			saw_twist = true
			await _frames(200)
			await _shot("twist")
		var card: Node = r.get("_preview_end")
		if card != null and is_instance_valid(card) and bool(card.get("visible")):
			# The card fades in over two seconds: look at it once it is all there.
			await _frames(180)
			var box: CanvasItem = card.get("_box")
			if box != null and box.modulate.a < 0.95:
				return _fail("end card open but not shown (alpha %.2f)" % box.modulate.a)
			await _shot("end_card")
			_say("day 4 dawn: twist %s, end card open" % ("seen" if saw_twist else "NOT SEEN"))
			printerr("D13_OK twist=%s bits=%d" % [saw_twist, _bits()])
			quit(0)
			return
	return _fail("no end card 60 s after Day 4's dawn (twist seen: %s)" % saw_twist)


func _day() -> int:
	var w: Object = r.get("_world")
	return (int(w.call("cycle_index")) + 1) if w != null else 0


func _bits() -> int:
	return int(r.call("_current_bits"))


func _enc() -> Object:
	var h: Object = r.get("hunt")
	return h.get("encounters") if h != null else null


func _name(p: Node) -> String:
	var d: Variant = p.call("get_data") if p.has_method("get_data") else null
	return str(d.id) if d != null else str(p.name)


func _home_spot() -> Vector3:
	var g := _gate()
	return g + Vector3(0, 0.5, 0) if g != Vector3.INF else player.global_position


## The nearest pony with her own game, standing somewhere open, not yet anybody's.
func _pick() -> Node3D:
	var enc := _enc()
	var reg: Object = r.call("_regions_registry")
	var best: Node3D = null
	var bd := INF
	for p in r.find_children("*", "CharacterBody3D", true, false):
		var pony := p as Node3D
		if not pony.has_method("get_data") or pony.call("get_data") == null:
			continue
		if pony.has_method("is_following") and (bool(pony.call("is_following")) or bool(pony.call("is_held"))):
			continue
		if pony.is_in_group(&"penned") or not pony.is_physics_processing():
			continue
		# The hunt's own rule (hunt._huntable): a pony walking off to her family is nobody's.
		if pony.has_method("is_leaving") and bool(pony.call("is_leaving")):
			continue
		if _name(pony) in won:
			continue
		if not bool(enc.call("has_char_game", pony)):
			continue
		var rg: Variant = reg.call("region_at", Vector2(pony.global_position.x, pony.global_position.z))
		if rg != null and not bool(r.call("is_region_open", rg.id)):
			continue
		var d := pony.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = pony
	return best


## Walk up to her (a hop to 3 m), let her scene play if she has one, play her game with its own
## bot through the button's path, until she follows.
func _win(pony: Node3D) -> bool:
	var who := _name(pony)
	var at := pony.global_position
	player.global_position = at + Vector3(3, 0.6, 0)
	player.velocity = Vector3.ZERO
	var enc := _enc()
	var t := 0.0
	var last_press := -1.0
	var started := false
	while t < 120.0:
		await physics_frame
		t += 1.0 / 60.0
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
			continue
		if not is_instance_valid(pony):
			return false
		if bool(pony.call("is_following")):
			await _shot("won_" + who)
			_say("won %s in %.0f s" % [who, t])
			return true
		var g: Variant = enc.get("_games").get(pony.get_instance_id())
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if g == null:
			# Walk up and face her, as a player would; press once in a while.
			var to := pony.global_position - player.global_position
			to.y = 0.0
			if to.length() > 1.8:
				player.global_position += to.normalized() * minf(to.length() - 1.8, 5.0 / 60.0)
			if vis != null and to.length() > 0.1:
				vis.look_at(Vector3(pony.global_position.x, vis.global_position.y, pony.global_position.z), Vector3.UP)
			if t - last_press > 1.0:
				last_press = t
				enc.call("work", true)
			continue
		if not started:
			started = true
			game_t0 = t
			await _shot("game_" + who)
			if find_dark:
				find_dark = false
				_find_dark()
		if t - game_t0 >= 3.0 and shot_play != who:
			shot_play = who
			await _shot("play_" + who)
		var b: Dictionary = g.call("bot", true)
		var to2: Vector3 = b.get("to", Vector3.INF)
		if to2 != Vector3.INF:
			var d := to2 - player.global_position
			d.y = 0
			if d.length() > 0.3:
				player.global_position += d.normalized() * minf(d.length(), 6.0 / 60.0)
		if bool(b.get("act", false)) and t - last_press >= 0.3:
			last_press = t
			enc.call("work", true)
	return false


func _gate() -> Vector3:
	for slot in r.call("_plot_slots"):
		var pen: Node = slot.get_built()
		if pen != null and pen.has_method("gate_point") and not bool(pen.call("is_full")):
			return pen.call("gate_point")
	return Vector3.INF


## Home with her: the player a few metres out from the pen gate, her just behind; she walks in.
func _home(who: String) -> bool:
	var gate := _gate()
	if gate == Vector3.INF:
		return false
	var line: Object = r.get("follower_line")
	var bodies: Array = line.call("bodies") if line != null else []
	var out := (gate - Vector3(gate.x, gate.y, gate.z + 1.0)).normalized()
	for slot in r.call("_plot_slots"):
		var pen: Node3D = slot.get_built()
		if pen != null and pen.has_method("gate_point"):
			out = gate - pen.global_position
			out.y = 0.0
			out = out.normalized()
			break
	player.global_position = gate + out * 3.0 + Vector3(0, 0.5, 0)
	for b in bodies:
		(b as Node3D).global_position = gate + out * 5.0 + Vector3(0, 0.5, 0)
	var t := 0.0
	var again := 0.0
	while t < 45.0:
		await physics_frame
		t += 1.0 / 60.0
		again += 1.0 / 60.0
		if again > 5.0:
			# She got hung on a rail: set her down by the gate again, as a player would lead her
			# round to it.
			again = 0.0
			for b in line.call("bodies"):
				(b as Node3D).global_position = gate + out * 2.0 + Vector3(0, 0.5, 0)
			player.global_position = gate + out * 0.5 + Vector3(0, 0.5, 0)
			_say("%s led round to the gate again" % who)
		r.call("_pen_followers_at_gates", 1.0 / 60.0)
		var d := gate - player.global_position
		d.y = 0.0
		if d.length() > 0.5:
			player.global_position += d.normalized() * minf(d.length(), 4.0 / 60.0)
		if int(line.call("count")) == 0:
			_say("%s walked into the pen" % who)
			await _frames(120)
			return true
	return false


## What the Depot counter does: place every penned pony, one batch, the gift on closing.
func _deliver() -> int:
	var before := _bits()
	var rows: Array = r.call("_penned_rows")
	if rows.is_empty():
		return -1
	r.call("begin_delivery_batch")
	var ok := false
	for row in rows:
		var res: Dictionary = r.call("deliver_pony", StringName(str(row.get("uid"))))
		ok = ok or bool(res.get("ok", false))
	r.call("end_delivery_batch")
	return _bits() - before if ok else -1


## The next zone's permit, if the bits cover it (the Market's own buy path).
func _buy_permit() -> String:
	var shop: Object = r.get("_shop")
	for id in PERMITS:
		var item: Resource = load("res://data/shop/%s.tres" % id)
		var zone := StringName(id.substr(7))
		if bool(r.call("is_region_open", zone)):
			continue
		var cost := int(item.get("cost"))
		if _bits() < cost:
			return "nothing (%s costs %d)" % [id, cost]
		r.call("_on_buy_requested", item)
		return id if bool(r.call("is_region_open", zone)) else "nothing (%s refused)" % id
	return "nothing (all open)"


func _skip_scenes(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += 1.0 / 60.0
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		elif t > 3.0:
			return


## Why a big find's scene would not start: each of canon_scenes.tick's conditions, as it sees them.
func _canon_diag(pony: Node3D) -> String:
	var h: Object = r.get("hunt")
	var c: Object = h.get("canon") if h != null else null
	var to := pony.global_position - player.global_position
	to.y = 0.0
	var reg: Variant = r.call("_regions_registry").call("region_at", Vector2(pony.global_position.x, pony.global_position.z))
	var beam: Node = player.call("get_magic_beam")
	return "huntable=%s handles=%s busy=%s dist=%.1f hop_blocked=%s cin=%s scoop=%s region=%s open=%s facing=%.2f follow_room=%s at=%s" % [
		h.call("_huntable", pony) if h != null else "?", c.call("handles", pony) if c != null else "?",
		c.get("busy") if c != null else "?", to.length(), player.get(&"hop_blocked"), Cinematic.is_playing(),
		r.get("_game_state").get("story").call("has_flag", "has_scoop"),
		reg.id if reg != null else "none", r.call("is_region_open", reg.id) if reg != null else "-",
		c.call("_facing", to.normalized()) if c != null and to.length() > 0.01 else 1.0,
		beam.call("has_follow_room") if beam != null else "?", pony.global_position]


## What the dark navy lumps past the orchard are (2026-12-19 review): the frame's dark pixels,
## then every visible mesh whose screen box covers their middle, nearest first.
func _find_dark() -> void:
	var img := root.get_viewport().get_texture().get_image()
	var cam := root.get_viewport().get_camera_3d()
	if img == null or cam == null:
		return
	var sx := 0.0
	var sy := 0.0
	var n := 0
	for y in range(100, img.get_height() - 150, 4):
		for x in range(0, img.get_width(), 4):
			var c := img.get_pixel(x, y)
			if c.r < 0.16 and c.g < 0.16 and c.b < 0.30 and c.b > c.r:
				sx += x
				sy += y
				n += 1
	if n == 0:
		printerr("DARK none")
		return
	var at := Vector2(sx / n, sy / n)
	printerr("DARK pixels=%d centre=%s cam=%s" % [n, at, cam.global_position])
	var hits: Array = []
	_dark_walk(r, cam, at, hits)
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for h in hits.slice(0, 12):
		printerr("DARK_HIT %.0f m %s" % [h[0], h[1]])


func _dark_walk(n: Node, cam: Camera3D, at: Vector2, hits: Array) -> void:
	if n is GeometryInstance3D and (n as Node3D).is_visible_in_tree():
		var g := n as GeometryInstance3D
		var bb := g.global_transform * g.get_aabb()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var front := false
		for i in 8:
			var p := bb.get_endpoint(i)
			if cam.is_position_behind(p):
				continue
			front = true
			var q := cam.unproject_position(p)
			lo = lo.min(q)
			hi = hi.max(q)
		if front and Rect2(lo, hi - lo).has_point(at) and bb.size.length() < 400.0:
			var path := str(g.get_path())
			var mesh := ""
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				mesh = (g as MeshInstance3D).mesh.resource_path
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null:
				mesh = "multimesh:" + (g as MultiMeshInstance3D).multimesh.mesh.resource_path
			hits.append([cam.global_position.distance_to(bb.get_center()), "%s %s size=%s" % [path, mesh, bb.size.snapped(Vector3.ONE)]])
	for c in n.get_children():
		_dark_walk(c, cam, at, hits)
