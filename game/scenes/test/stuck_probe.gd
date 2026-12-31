extends SceneTree
## WALKED INTO THE DEPOT, STUCK (docs/REPEATS.md 5). At every building and big thing by the house she runs in from all round on the real
## keys, hops at it, and is set down inside it; then she has to be able to get 4 m away on the same keys. systems/watch/rule_stuck.gd looks on.
##   tools/slot.sh ... -s res://scenes/test/stuck_probe.gd -- --people [--only=Depot]      STUCKP <where> OK | BAD      STUCKP_DONE bad=
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
const WAYS := 8

var ranch: Node
var player: CharacterBody3D
var bad := 0
var n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ticks(secs: float) -> void:
	for i in ceili(secs * 60.0):
		await physics_frame
		if String(ranch.call("blocking_menu")) != "" and i % 20 == 0:
			RI.key(KEY_ESCAPE, true)
			await process_frame
			RI.key(KEY_ESCAPE, false)


func _run_to(to: Vector3, secs: float, hop := false) -> void:
	var rig: Node3D = ranch.get("hunt").get("encounters").get("rig")
	var d := to - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))
	RI.press(&"move_forward")
	if hop:
		RI.press(&"jump")
	await _ticks(secs)
	RI.release(&"move_forward")
	RI.release(&"jump")


## On the keys, a second and a half each way: is she off by 4 m?
func _gets_away() -> float:
	var from := player.global_position
	var most := 0.0
	for i in WAYS * 2:
		var a := TAU * i / WAYS
		await _run_to(player.global_position + Vector3(cos(a), 0, sin(a)) * 5.0, 1.0, i >= WAYS)
		most = maxf(most, Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length())
		if most > 4.0:
			break
	return most


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained"]:
		ranch.call("get_story").call("set_flag", f)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for b: Node3D in ranch.get_node(^"Buildings").get_children():
		if only != "" and b.name != only or not b.is_visible_in_tree():
			continue
		var mid := b.global_position
		for i in WAYS:
			var a := TAU * i / WAYS
			var from: Vector3 = ranch.call("_ground_point", mid + Vector3(cos(a), 0, sin(a)) * 11.0)
			ranch.call("_place_player", from + Vector3(0, 0.2, 0), 0.0)
			await _run_to(mid, 2.6, i % 2 == 1)
			var got := await _gets_away()
			_say("%s, run at from %d" % [b.name, i * 45], got)
		for i in 5:
			var off := [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5)][i] as Vector3
			player.global_position = b.to_global(off) + Vector3(0, 0.4, 0)
			player.velocity = Vector3.ZERO
			await _ticks(1.2)
			_say("%s, set down inside %d" % [b.name, i], await _gets_away())
	print("STUCKP_DONE bad=%d of %d" % [bad, n])
	quit()


func _say(what: String, got: float) -> void:
	n += 1
	if got < 4.0:
		bad += 1
	print("STUCKP %s %s %.1f m at %s" % [what, "OK" if got >= 4.0 else "BAD", got, player.global_position.snapped(Vector3.ONE * 0.1)])
