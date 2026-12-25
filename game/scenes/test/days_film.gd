extends SceneTree
## A LATER DAY, PLAYED BY A BOT AND FILMED (2026-12-22): starts on a chosen day with the save a
## player would plausibly have by then, and plays on by the game's own guide, night included. A
## still every two seconds, and a line for everything a player would notice.
##   run with --fixed-fps 30  -- --out=<abs> --day=2 [--at=130] [--secs=900] [--bed] [--every=2]
##   DAY <t> <clock> <what>   lines worth reading: DULL (30 s with nothing done), DEAD_E (E did
##   nothing at a prompt), NO_GOAL, SILENT (beside a pony with a game that will not start).
##   Writes <out>/log.txt as it goes and DAYS_DONE at the end.
## --visit: instead, walk up to everypony and every building in turn, press E, and say what came
## of it: VISIT <who> prompt='..' -> what changed (NOTHING = a dead E, NO PROMPT = no answer).
## --at: seconds into the day (0 dawn, 120 day, 660 dusk, 780 night). --bed: sleeps at nightfall.
const BootIntentScript := preload("res://world/boot_intent.gd")
const RealInputScript := preload("res://test_input/real_input.gd")
const Boot := preload("res://scenes/test/ps_boot.gd")
const DAY_S := 1200.0

## What she has done by the morning of each day: [ponies sent, bits, gates open].
const SAVES := {
	1: [[], 0, []],
	2: [["carrottop", "lyra"], 130, []],
	3: [["carrottop", "lyra", "berrypunch", "minuette"], 120, ["orchard"]],
	4: [["carrottop", "lyra", "berrypunch", "minuette", "caramel", "cheerilee", "applejack"], 180, ["orchard", "lake"]],
	5: [["carrottop", "lyra", "berrypunch", "minuette", "caramel", "cheerilee", "applejack", "bonbon", "braeburn"], 300,
		["orchard", "lake"]],
}

var out := ""
var day := 2
var at := 125.0
var secs := 900.0
var every := 2.0
var bed := false
var visit := false
var film := false
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var story: Object
var f: FileAccess
var on := false
var _n := 0
var _t0 := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--out="):
			out = v
		elif a.begins_with("--frames="):  # (scratchpad/look.sh)
			out = v
			film = true
		elif a.begins_with("--day="):
			day = int(v)
		elif a.begins_with("--at="):
			at = float(v)
		elif a.begins_with("--secs="):
			secs = float(v)
		elif a.begins_with("--every="):
			every = float(v)
		elif a == "--visit":
			visit = true
		elif a == "--bed":
			bed = true
	DirAccess.make_dir_recursive_absolute(out)
	f = FileAccess.open(out.path_join("log.txt"), FileAccess.WRITE)
	_run.call_deferred()


func _now() -> float:
	return (Engine.get_process_frames() - _t0) / 30.0


func _clock() -> String:
	var w: Object = ranch.get("_world")
	var e := float(w.call("elapsed"))
	return "D%d+%d" % [int(e / DAY_S) + 1, int(fposmod(e, DAY_S))]


func _say(what: String) -> void:
	var s := "DAY %.0f %s %s" % [_now(), _clock(), what]
	print(s)
	f.store_line(s)
	f.flush()


func _frame() -> void:
	await process_frame
	if not on:
		return
	_n += 1
	if _n % int(every * 30.0) == 0:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg(out.path_join("f_%04d.jpg" % roundi(_now() / every) if film else "%04d.jpg" % roundi(_now())), 0.85)


func _tap(action: StringName) -> void:
	RealInputScript.press(action)
	await process_frame
	await process_frame
	RealInputScript.release(action)


func _save() -> void:
	var gs: Node = ranch.get("_game_state")
	var s: Array = SAVES[clampi(day, 1, 5)]
	ranch.call("finish_arrival")
	for fl in ["tour_on", "tour_pens", "tour_depot", "tour_market", "tour_pony", "tour_done"]:
		story.call("set_flag", fl)
	for i in (s[0] as Array).size():
		var id: String = s[0][i]
		var data := load("res://data/ponies/%s.tres" % id) as PonyData
		var inst := PonyInstance.create(StringName(id))
		story.call("note_delivery", true, data.display_name, StringName(id))
		story.call("set_flag", "cine_" + id)
		if i == 0 and inst != null:
			story.call("set_var", "first_placed", {"inst": inst.call("to_dict"), "cycle": 0, "family": 0})
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), (s[0] as Array).duplicate())
	var eco: Object = ranch.get("_economy")
	eco.call("grant", int(s[1]) - int(eco.get("bits")))
	for fence: Node in ranch.call("get_region_fences"):
		var r: RegionData = fence.call("region")
		if String(r.id) in s[2]:
			gs.get("unlocks").append(String(r.permit_id()))
			fence.call("set_open", true)
	# Whoever has gone is not standing about.
	for p: Node3D in ranch.get("spawner").call("get_spawned").duplicate():
		if String((p.call("get_data") as PonyData).id) in s[0]:
			ranch.get("spawner").call("forget", p)
			p.queue_free()
	# The free pen, already up.
	for slot: Node in ranch.call("plot_slots"):
		if slot.call("is_empty") and not slot.call("is_overgrown"):
			print("PEN ", slot.name, " ", slot.call("build", load("res://data/plots/pen_small.tres")))
			break
	# The first lessons, done on Day 1.
	for r: Dictionary in ranch.get("_board").get("_requests"):
		if String(r.get("id", "")).begins_with("tutorial_"):
			r["done"] = true
			r["paid"] = true
	gs.set("play_seconds", (day - 1) * DAY_S + at)


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	root.get_window().size = Vector2i(1280, 720)
	paused = false
	player = ranch.get("player")
	rig = ranch.get("_rig")
	story = ranch.call("get_story")
	_save()
	ranch.get("_world").call("set_elapsed", DAY_S * (day - 1) + at)
	player.global_position = Vector3(-80, float(ranch.get("rnl_world").call("height_at", -80.0, -14.0)) + 0.4, -14)
	for i in 90:
		await process_frame
	_t0 = Engine.get_process_frames()
	on = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_say("start")
	if visit:
		await _visit()
	else:
		await _play()
	Input.action_release(&"move_forward")
	_say("end at %s, sent %s, bits %s" % [player.global_position.round(), story.get("deliveries"), ranch.call("_current_bits")])
	print("DAYS_DONE")
	quit()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _walk(to: Vector3, k := 0.2, run := 1.0) -> void:
	var d := to - player.global_position
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), k)
	Input.action_press(&"move_forward", run)


func _prompt() -> String:
	return String(ranch.get_node(^"HUD").call("prompt_text"))


func _toasts() -> String:
	var l: Label = ranch.get_node(^"HUD").get("_toast")
	return l.text if l != null and l.modulate.a > 0.05 else ""


func _games() -> Array:
	var enc: Node = ranch.find_child("Encounters", true, false)
	return (enc.get("_games") as Dictionary).values().filter(func(g: Variant) -> bool:
		return g != null and is_instance_valid(g) and is_instance_valid(g.pony))


func _open_menu() -> String:
	for m in ["build_menu", "market_menu", "depot_menu", "casino_menu", "prize_menu", "letter_panel", "morning_card", "show_menu", "_preview_end"]:
		var o: Object = ranch.get(m)
		if o != null and o.has_method("is_open") and bool(o.call("is_open")):
			return m
	return ""


func _state() -> String:
	return "%s %s%s %s %s" % [Cinematic.is_playing(), _open_menu(), "" if bool(ranch.call("_no_other_menu_open")) else "(page open)", ranch.get("people").call("is_talking"), _toasts()]


func _visit() -> void:
	var all := {}
	for id: StringName in ranch.get("people").get("npcs"):
		all["npc " + String(id)] = ranch.get("people").get("npcs")[id]
	for b: Node in ranch.get_node(^"Buildings").get_children():
		all["building " + String(b.name)] = b
	if ranch.get("spike") != null:
		all["spike"] = ranch.get("spike")
	# The bed last: sleeping goes on to the next day, and Day 4 has its own end.
	var bed: Variant = all.get("building Farmhouse")
	all.erase("building Farmhouse")
	all["building Farmhouse"] = bed
	for who: String in all:
		if bool(ranch.get("_in_palace")):
			ranch.call("exit_palace", true)
			for k in 90:
				await _frame()
		var n := all[who] as Node3D
		if n == null or not is_instance_valid(n) or not n.is_visible_in_tree():
			_say("VISIT %s: not out" % who)
			continue
		var deep: float = (float(n.get("depth")) * 0.5 if n.get("depth") != null else 0.0) + 1.6
		var front := (n.global_basis.z if who.begins_with("building") else -n.global_basis.z) * Vector3(1, 0, 1)
		var spot := n.global_position + front.normalized() * deep
		spot.y = float(ranch.get("rnl_world").call("height_at", spot.x, spot.z)) + 0.3
		player.global_position = spot
		var to := n.global_position - spot
		rig.call("reset_look", atan2(-to.x, -to.z))
		var secs_in := 0.0
		var prompt := ""
		while secs_in < 2.5:
			await _frame()
			secs_in += 1.0 / 30.0
			rig.global_rotation.y = atan2(-(n.global_position - player.global_position).x, -(n.global_position - player.global_position).z)
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			if secs_in > 0.7 and _prompt() != "":
				prompt = _prompt()
				break
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg(out.path_join("v_%s.jpg" % who.replace(" ", "_")), 0.85)
		if prompt == "":
			_say("VISIT %s: NO PROMPT, %.1f m" % [who, _flat(n.global_position, player.global_position)])
			continue
		var before := _state()
		_tap(&"interact")
		for i in 45:
			await _frame()
		var after := _state()
		var said := ""
		if bool(ranch.get("people").call("is_talking")):
			var cur: Dictionary = ranch.get("people").get("runner").call("current")
			said = " %s: %s" % [cur.get("who", ""), cur.get("text", "")]
		_say("VISIT %s: '%s' -> %s%s" % [who, prompt, "NOTHING" if before == after else after, said])
		for i in 40:
			if bool(ranch.call("_no_other_menu_open")) and not Cinematic.is_playing():
				break
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			elif bool(ranch.get("people").call("is_talking")):
				_tap(&"interact")
			else:
				_tap(&"ui_cancel")
			for k in 12:
				await _frame()


func _play() -> void:
	var was := {}
	var tap := 0.0
	var stuck := 0.0
	var last := player.global_position
	var dodge := 0.0
	var dodge_yaw := 0.0
	var did := 0.0          # when something last happened to the player
	var silent := {}        # pony id: seconds beside her with no game
	var e_at := -1.0        # an E pressed on a prompt, waiting for anything to come of it
	var e_text := ""
	var e_state := ""
	var menu_t := 0.0
	var fenced := {}
	var chosen: Node3D = null
	var slept := false
	while _now() < secs:
		await _frame()
		var t := _now()
		var scene := Cinematic.is_playing()
		var menu := _open_menu()
		var talking := bool(ranch.get("people").call("is_talking"))
		var o: Dictionary = ranch.call("current_objective")
		var goal := StringName(ranch.get("_guide_goal"))
		var place: Array = ranch.call("_guide_place", goal)
		var n := place[0] as Node3D if not place.is_empty() else null
		var bits := int(ranch.call("_current_bits"))
		var prompt := _prompt()
		var toast := _toasts()
		# Everything that changed, one line each.
		var now := {"scene": scene, "menu": menu, "talk": talking, "goal": "%s/%s '%s'" % [goal, o.get("goal", ""), o.get("words", "")],
			"bits": bits, "sent": int(story.get("deliveries")), "phase": int(ranch.get("_world").call("phase")), "toast": toast,
			"flags": (story.get("flags") as Dictionary).keys().size()}
		for k: String in now:
			if was.get(k) != now[k]:
				if k == "flags":
					var fl: Array = (story.get("flags") as Dictionary).keys()
					_say("flag %s" % str(fl.slice(int(was.get(k, fl.size())))))
				elif not (k == "toast" and toast == ""):
					_say("%s: %s" % [k, now[k]])
				if k in ["scene", "menu", "talk", "bits", "sent", "flags"]:
					did = t
				was[k] = now[k]
		# "To be continued": keep wandering, as the player would, with accept on the lit button.
		var over := ranch.get("_preview_end") as CanvasLayer
		if over != null and over.visible:
			tap -= 1.0 / 30.0
			if tap <= 0.0:
				tap = 1.4
				_say("END CARD")
				_tap(&"ui_accept")
			continue
		# Did that E do anything?
		if e_at >= 0.0 and t - e_at > 1.2:
			if e_state == "%s|%s|%s|%s|%s|%s" % [scene, menu, talking, bits, prompt, toast] and int(player.velocity.length()) == 0:
				_say("DEAD_E '%s' goal=%s at %s" % [e_text, goal, player.global_position.round()])
			e_at = -1.0
		tap -= 1.0 / 30.0
		if scene:
			Input.action_release(&"move_forward")
			continue
		if menu != "" or talking or not bool(ranch.call("_no_other_menu_open")):
			Input.action_release(&"move_forward")
			menu_t += 1.0 / 30.0
			if tap <= 0.0:
				tap = 1.4
				if menu_t > 20.0:
					_say("MENU will not close: '%s' talk=%s" % [menu, talking])
					menu_t = 0.0
					_tap(&"ui_cancel")
				elif menu == "depot_menu" and bool(ranch.get("depot_menu").call("is_confirming")):
					await _tap(&"ui_up")
					for k in 8:
						await _frame()
					_tap(&"ui_accept")
				elif menu == "market_menu" and int(ranch.get("market_menu").call("tab")) == 1 \
						and StringName(o.get("id", &"")) == &"permit":
					_say("market shows row %d" % ranch.get("market_menu").call("selected_index"))
					_tap(&"ui_accept")
				elif menu in ["letter_panel", "market_menu", "morning_card"]:
					_tap(&"ui_cancel")
				else:
					_tap(&"interact" if talking else &"ui_accept")
			continue
		menu_t = 0.0
		if t - did > 30.0:
			did = t
			_say("DULL goal=%s target=%s d=%.0f me=%s" % [goal, n.name if n != null else "NONE",
				_flat(n.global_position, player.global_position) if n != null else -1.0, player.global_position.round()])
		# Bedtime.
		var ph := int(ranch.get("_world").call("phase"))
		if bed and ph == 3 and not slept:
			var home := ranch.get_node(^"Buildings/Farmhouse") as Node3D
			n = home
			if bool(ranch.call("can_sleep_here")) and tap <= 0.0:
				_say("bed: '%s'" % prompt)
				tap = 3.0
				slept = true
				_tap(&"interact")
				continue
		# The nearest pony at play.
		var game: Node3D = null
		for g: Node3D in _games():
			var reg: RegionData = ranch.call("_regions_registry").region_at(Vector2(g.pony.global_position.x, g.pony.global_position.z))
			if reg != null and not ranch.call("is_region_open", reg.id):
				var fid := String((g.pony.call("get_data") as PonyData).id)
				if t - float(fenced.get(fid, -99.0)) > 20.0:
					fenced[fid] = t
					_say("FENCED %s waves from shut %s, %.0f m off" % [String(g.get_script().resource_path).get_file(), reg.id, _flat(g.pony.global_position, player.global_position)])
				continue
			if g == chosen and not g.won and _flat(g.pony.global_position, player.global_position) < 40.0:
				game = g
				break
			if not g.won and _flat(g.pony.global_position, player.global_position) < 26.0 \
					and (game == null or _flat(g.pony.global_position, player.global_position) < _flat(game.pony.global_position, player.global_position)):
				game = g
		chosen = game
		if _n % 300 == 0:
			var gs := ""
			for g: Node3D in _games():
				gs += " %s:%s%s%s/%.0f" % [String(g.get_script().resource_path).get_file().get_basename(), g.phase,
					" waiting" if g.waiting() else "", " won" if g.won else "", _flat(g.pony.global_position, player.global_position)]
			_say("at %s target=%s d=%.0f prompt='%s'%s" % [player.global_position.round(), n.name if n != null else "NONE",
				_flat(n.global_position, player.global_position) if n != null else -1.0, prompt, gs])
			if n == null:
				_say("NO_GOAL %s" % str(o))
		if game == null and goal == &"catch":
			for p: Node3D in ranch.get("spawner").call("get_spawned"):
				if is_instance_valid(p) and not p.is_in_group(&"penned") and _flat(p.global_position, player.global_position) < 5.0:
					var id := String((p.call("get_data") as PonyData).id)
					silent[id] = float(silent.get(id, 0.0)) + 1.0 / 30.0
					if fposmod(silent[id], 8.0) < 1.0 / 30.0:
						_say("SILENT %s %.0f s, canon=%s hold=%s" % [id, silent[id], p.get_meta(&"canon_id", ""), p.get("scene_hold")])
		if game != null and goal in [&"catch", &"drifter", &"sighting"] and not (bed and ph == 3 and not slept):
			var gk := "%s %s" % [String(game.get_script().resource_path).get_file().get_basename(), "waiting" if game.waiting() else game.phase]
			if was.get("game") != gk:
				was["game"] = gk
				did = t
				_say("game %s" % gk)
			if game.phase == &"play":
				var b: Dictionary = game.bot(true)
				var to: Vector3 = b.get("to", Vector3.INF)
				if bool(b.get("act", false)) and tap <= 0.0 and game.can_act():
					tap = 0.3
					_tap(&"interact")
				var g2 := (to - player.global_position) * Vector3(1, 0, 1) if to != Vector3.INF else Vector3.ZERO
				if g2.length() > 0.25:
					_walk(to, 0.3, clampf(g2.length() / 1.5, 0.35, 1.0))
				else:
					Input.action_release(&"move_forward")
				continue
			if game.phase == &"show" and not game.waiting():
				Input.action_release(&"move_forward")
				continue
			n = game.pony
		if n == null:
			Input.action_release(&"move_forward")
			continue
		var d := _flat(n.global_position, player.global_position)
		var key: String = {&"market": "Market", &"depot": "Sunny", &"mail": "mail", &"pens": "pen", &"talk": "talk", &"gate": "open the", &"sighting": "Buck"}.get(goal, "")
		if goal != &"catch" and goal != &"sighting" and tap <= 0.0 \
				and (d < 2.2 or (stuck > 0.4 and d < 5.0) or (key != "" and key in prompt and d < 9.0)):
			tap = 1.5
			e_at = t
			e_text = prompt
			e_state = "%s|%s|%s|%s|%s|%s" % [scene, menu, talking, bits, prompt, toast]
			_say("E at %s: '%s'" % [goal, prompt])
			_tap(&"interact")
		if d < 1.2:
			Input.action_release(&"move_forward")
			continue
		dodge -= 1.0 / 30.0
		var aim: Vector3 = ranch.call("walkable_aim", player.global_position, n.global_position)
		if dodge > 0.0:
			var v := (aim - player.global_position).rotated(Vector3.UP, dodge_yaw)
			aim = player.global_position + v
		_walk(aim)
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
