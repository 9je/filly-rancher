extends SceneTree
## TUMBLE GOES UP, WHATEVER YOU ARE DOING: she is on her way with her tag and something of yours gets in it.
##   -- --case=clear|game|step_game|stand|sleep     TLP_DONE   [--out=<dir>] pictures
const Helper := preload("res://char_games/tumble_helper.gd")

class Game extends RefCounted:
	var player: Node3D
	var pony: Node3D
	var done := false

	func on_ground(p: Vector3) -> Vector3:
		return p

var ranch: Node
var player: CharacterBody3D
var l: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _her() -> Node3D:
	return (ranch.get("people") as Node).call("npc", &"tumble")


func _run() -> void:
	var case := "clear"
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			case = a.trim_prefix("--case=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "steward")
	for f in ["first_sight", "gold_seen", "has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "tumble_joined"]:
		story.call("set_flag", f)
	(ranch.get("people") as Node).call("populate")
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	story.call("set_var", "gray_sent", 6)
	l = ranch.call("tumble_tag")
	ranch.get("_world").call("set_elapsed", 10.0 * 1200.0 + 100.0)
	await _till(func() -> bool: return int(l.get("state")) == 1, 40.0)
	print("TLP %s: tag on her, state %d mode %d" % [case, int(l.get("state")), int(_her().get("mode"))])
	if case == "step_game":
		await _a_game()
	if _her() != null and int(l.get("state")) == 1:
		for k in 40:
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			ranch.call("_place_player", _her().global_position + Vector3(1.4, 0.1, 1.2), 0.0)
			await _wait(0.5)
			if l.call("offer", player.global_position) == "fix her bow" and bool(l.call("use")):
				break
		await _till(func() -> bool: return int(l.get("state")) == 3, 14.0)
		print("TLP off she goes: state %d" % int(l.get("state")))
	await _wait(3.0)
	if case == "game":
		await _a_game()
	if case == "stand":
		var on: Vector3 = _her().global_position.lerp(_her().get("walk_target"), 0.4)
		ranch.call("_place_player", on, 0.0)
	if case == "sleep":
		ranch.call("sleep_till_dawn")
	var t := 0.0
	var filmed := false
	var next := 0.0
	var n := 0
	while not bool(story.call("has_flag", "tumble_gone")) and t < 90.0:
		await physics_frame
		t += 1.0 / 60.0
		if Cinematic.is_playing() and not filmed:
			filmed = true
			print("TLP   %3.0f s A FILM OF HER, she is seen: %s" % [t, _her() != null and _her().visible])
		if out != "" and t >= next:
			# On her way every few seconds, in the film every second.
			next = t + (1.1 if Cinematic.is_playing() else 6.0)
			if filmed and n < 3:
				next = t + 0.5
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%02d_%04.1f.jpg" % [out, n, t])
			n += 1
		if int(t * 60.0) % 900 == 0 and _her() != null:
			print("TLP   %3.0f s state %d leg %d mode %d at %s, %.0f m from you" % [t, int(l.get("state")), int(l.get("_leg")), int(_her().get("mode")), _her().global_position.round(), _her().global_position.distance_to(player.global_position)])
	print("TLP %s: %s after %.0f s" % [case, "IN SHE WENT" if bool(story.call("has_flag", "tumble_gone")) else "NOTHING HAPPENED", t])
	print("TLP_DONE")
	quit()


## Somepony's game, right by you, the length of a short one.
func _a_game() -> void:
	var g := Game.new()
	g.player = player
	var star := Node3D.new()
	ranch.add_child(star)
	star.global_position = player.global_position + Vector3(5, 0, 0)
	g.pony = star
	var h: Object = Helper.make(g)
	print("TLP the game has a helper: %s" % (h != null))
	if h != null:
		h.call("show_started")
	await _wait(4.0)
	if h != null:
		h.call("finished", true)
	await _wait(3.0)


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _till(what: Callable, secs: float) -> void:
	var t := 0.0
	while not bool(what.call()) and t < secs:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0
