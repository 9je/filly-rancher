extends SceneTree
## DOES OCTAVIA'S SET STAY WHOLE (owner 2026-12-24: "she disappeared but chicks still floating sitting but all
## other props gone")? The real ranch, headless, two hens in, day after day: ponies sent, the player here and
## there, every scene that comes up played a little and skipped. After each step everything under the set is
## counted: there, seen, at its own size and place, in its own paint.
## First, that the last hen of a stuck save goes to her chair by herself (LAST_HEN).
## --unmet: the player has never met her. Five days by her stage: nothing of it may be there, and no scene of hers begins.
##   -- [--days=12] [--unmet]     DAYSPROBE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const GameProps := preload("res://world/game_props.gd")
var ranch: Node3D
var it: Node3D
var days := 12
var was := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--days="):
			days = int(a.substr(7))
	_run.call_deferred()


func _look(tag: String) -> void:
	var root_: Node3D = it.get("_root")
	var bad: Array[String] = []
	var n := 0
	if root_ == null or not is_instance_valid(root_):
		bad.append("NO SET")
	else:
		for g: Node in root_.find_children("*", "Node3D", true, false):
			var x := g as Node3D
			n += 1
			if not x.visible and x.name != "Bow" and not x is OmniLight3D:
				bad.append("hidden " + String(root_.get_path_to(x)))
			if x.global_basis.get_scale().length() < 0.05 or x.global_position.distance_to(it.call("stage_at")) > 14.0:
				bad.append("moved %s %s" % [root_.get_path_to(x), x.global_position])
		for i in 3:
			if bool(it.call("hen_in", i)) and root_.find_children("Hen%d*" % i, "", false, false).is_empty():
				bad.append("no hen %d" % i)
	var sets := it.get_children().filter(func(c: Node) -> bool: return String(c.name).begins_with("Set") or String(c.name).contains("@Set")).size()
	var stray := it.get_children().filter(func(c: Node) -> bool: return "Hen" in String(c.name) or "Chicken" in String(c.name)).size()
	print("DAYS %s state=%s her=%s nodes=%d sets=%d loose_hens=%d hens_in=%s bad=%s" % [tag, it.get("state"), it.get("cellist") != null, n, sets, stray, it.call("hens_in"), bad.slice(0, 6)])


func _unmet(player: CharacterBody3D) -> void:
	it = ranch.call("recital")
	var bad := 0
	for day in range(3, 8):
		for phase in 4:
			var t := 20.0
			for k in phase:
				t += float(ranch.get("_world").get_script().get("PHASE_SECONDS")[k])
			ranch.get("_world").call("set_elapsed", 1200.0 * day + t)
			for at: Vector3 in [Vector3(4, 0, 12), Vector3(0, 0, 6), Vector3(0, 0, 45)]:
				player.global_position = it.call("_s", at) + Vector3(0, 0.6, 0)
				for f in 120:
					await process_frame
					if it.get("_root") != null or it.get("cellist") != null or bool(it.call("cast_out")):
						bad += 1
					if Cinematic.is_playing() and f > 40:
						Cinematic.shared(self).skip()
			print("UNMET d%d p%d known=%s set=%s state=%s" % [day, phase, it.call("known"), it.get("_root") != null, it.get("state")])
	print("DAYSPROBE_%s bad=%d" % ["DONE" if bad == 0 else "FAIL", bad])
	quit()


func _run() -> void:
	# (Headless, the stories only take their turns for a bot. Saves go to the sandbox this is run in.)
	(load("res://world/boot_intent.gd") as GDScript).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var player: CharacterBody3D = ranch.get("player")
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["has_scoop", "met_fennel", "tumble_joined", "cine_octavia", "cine_fluttershy", "rec_met"]:
		if f in ["cine_octavia", "rec_met"] and "--unmet" in OS.get_cmdline_user_args():
			continue
		story.call("set_flag", f)
	if "--unmet" in OS.get_cmdline_user_args():
		await _unmet(player)
		return
	story.call("set_var", "rec_pages", 15)
	story.call("set_var", "rec_hens", 5)
	it = ranch.call("recital")
	var all := ["pinkiepie", "derpyhooves", "lyra", "trixie", "rarity", "applejack", "berrypunch", "bonbon", "caramel", "cheerilee"]
	var spots := {"near": Vector3(4, 0, 12), "seat": Vector3(0, 0, 6), "far": Vector3(0, 0, 45), "away": Vector3(60, 0, 90)}
	# The save of the owner's: the last hen finds her chair with nopony helping, and the recital can begin.
	ranch.get("_world").call("set_elapsed", 1200.0 * 3 + 330.0)
	player.global_position = it.call("_s", spots["near"]) + Vector3(0, 0.6, 0)
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 80000 and int(it.get("state")) != 3:
		await process_frame
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
	print("LAST_HEN hens_in=%s state=%s (3 is: sit down) after %.0f s" % [it.call("hens_in"), it.get("state"), (Time.get_ticks_msec() - from) / 1000.0])
	story.call("set_var", "rec_hens", 5)
	it.call("_strike")
	for day in range(3, 3 + days):
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), all.slice(0, mini(day - 3, all.size())))
		for phase in 4:
			var t := 20.0
			for k in phase:
				t += float(ranch.get("_world").get_script().get("PHASE_SECONDS")[k])
			ranch.get("_world").call("set_elapsed", 1200.0 * day + t)
			for s: String in spots:
				player.global_position = it.call("_s", spots[s]) + Vector3(0, 0.6, 0)
				var end := Time.get_ticks_msec() + 700
				var frames := 0
				while Time.get_ticks_msec() < end or frames < 40:
					await process_frame
					frames += 1
					if Cinematic.is_playing() and frames > 20:
						Cinematic.shared(self).skip()
				_look("d%d p%d %s cine=%s" % [day, phase, s, Cinematic.is_playing()])
	print("DAYSPROBE_DONE")
	quit()
