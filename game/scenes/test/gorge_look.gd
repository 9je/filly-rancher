extends SceneTree
## GHASTLY GORGE (world/ghastly_gorge.gd) in stills: each part of the way from where you stand in it, the eels, the things.
##   -- --out=<abs dir> [--only=a,b] [--done] (as it is once the race is won) [--phase=0..3]     GLOOK_DONE
const SHOTS := {
	# name: [camera x, up over the ground, z,  look x, up, z,  fov]
	"arrive": [0.0, 1.9, 5.0, 0.0, 0.0, 40.0, 66.0], "shelf": [2.5, 2.6, 9.0, -1.0, 4.0, 60.0, 66.0], "back": [2.0, 2.4, 44.0, 0.0, 9.0, 8.0, 66.0],
	"line": [-1.5, 2.2, 47.0, 0.0, 1.4, 62.0, 60.0], "zig1": [2.0, 2.0, 66.0, 7.0, 2.0, 82.0, 66.0], "zig2": [-6.0, 2.0, 92.0, -6.0, 2.0, 110.0, 66.0],
	"thorn": [-1.0, 2.0, 131.0, -3.0, 1.5, 150.0, 66.0], "thorn2": [0.0, 2.2, 156.0, 2.0, 1.4, 172.0, 66.0], "eels": [1.5, 2.2, 178.0, 1.0, 1.8, 200.0, 66.0], "eels2": [3.0, 2.0, 205.0, 2.0, 2.0, 225.0, 66.0],
	"slide": [-2.0, 2.2, 234.0, -8.0, 1.5, 254.0, 62.0], "span": [-8.0, 2.6, 256.0, -10.0, 0.0, 272.0, 66.0], "end": [-8.0, 2.4, 282.0, -4.0, 1.6, 310.0, 66.0], "far": [-4.0, 2.2, 306.0, -4.0, 0.0, 340.0, 66.0],
	"nest": [-24.0, 2.0, 163.5, -29.0, 0.6, 165.4, 60.0], "podium": [-2.0, 1.6, 300.5, -4.0, 0.7, 306.0, 50.0], "carriers": [3.0, 1.6, 303.6, 4.8, 0.7, 309.5, 50.0],
	"over": [-4.0, 46.0, 20.0, 0.0, 0.0, 90.0, 60.0], "over2": [-10.0, 60.0, 130.0, -2.0, 0.0, 190.0, 60.0], "over3": [-10.0, 50.0, 220.0, -8.0, 0.0, 268.0, 60.0],
}
var out := ""
var only: PackedStringArray = []
var gorge: Node3D
var ranch: Node
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var phase := 1
	var won := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
		elif a.begins_with("--phase="):
			phase = a.substr(8).to_int()
		won = won or a == "--done"
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", phase, 2)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	gorge = ranch.call("ghastly_gorge")
	var tale: Node3D = gorge.get("story")
	cam = Camera3D.new()
	cam.far = 1500.0
	ranch.add_child(cam)
	cam.make_current()
	if _wants("mouth"):
		(ranch.get("player") as Node3D).global_position = Vector3(112, 2.0, 30)
		for q: Array in [["mouth", Vector3(108, 2.6, 27), Vector3(127, 3.4, 30)], ["mouth2", Vector3(117.5, 1.9, 31), Vector3(127, 2.6, 30)], ["mouth3", Vector3(90, 5.0, 20), Vector3(127, 3.0, 30)]]:
			cam.fov = 60.0
			cam.look_at_from_position(q[1], q[2])
			await _settle(30)
			await _shot(q[0])
	for f: String in ["gorge_seen", "gorge_met"] + (["gorge_done", "gorge_nest", "gorge_hatched"] if won else []):
		tale.call("set_flag", f)
	gorge.call("show_for_probe", 0.0, 30.0)
	print("GLOOK built ", gorge.get("step_ms"))
	for id: String in SHOTS:
		if not _wants(id):
			continue
		var s: Array = SHOTS[id]
		cam.fov = s[6]
		cam.look_at_from_position(gorge.call("at", s[0], s[2], s[1]), gorge.call("at", s[3], s[5], s[4]))
		await _settle(20)
		await _shot(id)
	var race: Node3D = gorge.get("race")
	if _wants("eel"):
		var e: Node3D = (race.get("eels") as Array)[2]
		race.set_physics_process(false)
		for q: Array in [["eel_peek", -0.2, 0.15], ["eel_half", 6.0, 1.0], ["eel_full", 11.0, 1.0], ["eel_shut", 9.0, 0.0]]:
			e.set("out", q[1])
			e.set("jaw", q[2])
			e.call("pose")
			var z := e.position.z
			var y := e.position.y
			for k in 2:
				cam.fov = 58.0
				cam.global_position = gorge.call("place", Vector3(e.position.x - 13.0 + k * 9.0, y + 0.4 + k, z - 5.0 - k * 1.5) if q[1] > 1.0 else Vector3(e.position.x - 6.0 + k * 3.0, y + 0.3, z - 2.0))
				cam.look_at(gorge.call("place", Vector3(e.position.x - maxf(1.0, float(q[1])) * 0.55, y, z)))
				await _settle(8)
				await _shot("%s_%d" % [q[0], k])
	if _wants("cast"):
		for q: Array in [["cast_row", Vector3(-1, 1.6, 51.0), Vector3(-1, 0.8, 57.5), 50.0], ["cast_left", Vector3(-6.4, 1.5, 54.0), Vector3(-6.4, 1.1, 57.2), 44.0], ["cast_mid", Vector3(0.6, 1.4, 54.2), Vector3(0.6, 0.8, 57.2), 44.0], ["cast_board", Vector3(4.6, 2.0, 56.0), Vector3(6.2, 1.6, 52.0), 50.0]]:
			cam.fov = q[3]
			var a: Vector3 = q[1]
			var b: Vector3 = q[2]
			cam.look_at_from_position(gorge.call("at", a.x, a.z, a.y), gorge.call("at", b.x, b.z, b.y))
			await _settle(10)
			await _shot(q[0])
	await _shot("zz_done")
	print("GLOOK_DONE")
	quit()


func _wants(id: String) -> bool:
	return only.is_empty() or only.has(id)


func _settle(n: int) -> void:
	for i in n:
		cam.make_current()
		await process_frame


func _shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.88)
