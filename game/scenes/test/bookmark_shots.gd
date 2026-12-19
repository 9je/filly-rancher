extends "res://scenes/test/map_audit.gd"
## SHOT BOOKMARKS (owner, 2026-12-18): the same frames, every time, for before|after pairs.
## Run through tools/shots.sh, which wraps the GPU lock and the headless compositor:
##   tools/shots.sh [first_view,yard]
## Writes <out>/<name>.png at 1600x900 and prints SHOTS_OK <n>.
##   first_view  the first gameplay frame of a new game (homestead spawn, the game's own
##               camera as the boot leaves it, no pose, no HUD)
##   yard        the family yard (Act One, the day after the first pony is placed), from the
##               camera sunny_shot.gd's "sunny_yard" uses: 7 m out the gate, 2.5 m aside, 2.6 m up

const SunnyAcresScript := preload("res://systems/sunny_acres.gd")
const LayersScript := preload("res://world/collision_layers.gd")

var names: Array = ["first_view", "yard"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			names = Array(a.substr(8).split(","))
	super()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 600:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	await _frames(40)
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	await _frames(10)
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	for i in 900:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	for i in 40:
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		await _frames(5)
	await _frames(60)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	if names.has("first_view"):
		await _frames(30)
		await _save(out.path_join("first_view.png"))
		print("SHOT first_view")
	if names.has("yard"):
		await _yard()
	if names.has("day3"):
		await _day3()
	print("SHOTS_OK %d" % shots)
	quit(0)


func _yard() -> void:
	var story: Object = ranch.call("get_story")
	story.call("set_var", "first_placed", {"inst": {}, "cycle": 0, "family": "yard"})
	ranch.set("_arg_world_time", 1200.0 + 400.0)
	ranch.call("_rebuild_world_state")
	ranch.call("_refresh_yard")
	for i in 120:
		await physics_frame
	var at := SunnyAcresScript.yard_spot()
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 30, 0),
		at + Vector3(0, -60, 0), LayersScript.TERRAIN))
	var yard: Vector3 = hit["position"] if not hit.is_empty() else at
	var face := SunnyAcresScript.YARD_FACING
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 55.0
	ranch.add_child(cam)
	cam.global_position = yard + face * 7.0 + face.cross(Vector3.UP) * 2.5 + Vector3(0, 2.6, 0)
	cam.look_at(yard + Vector3(0, 0.7, 0))
	cam.make_current()
	await _frames(30)
	await _save(out.path_join("yard.png"))
	print("SHOT yard")


## Day 3 as the player sees it, HUD on: the yard is empty, the meter is up (friends build).
func _day3() -> void:
	var story: Object = ranch.call("get_story")
	story.call("set_var", "first_placed", {"inst": {}, "cycle": 0, "family": "yard"})
	ranch.set("_arg_world_time", 2.0 * 1200.0 + 400.0)
	ranch.call("_rebuild_world_state")
	ranch.call("_refresh_yard")
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = true
	for i in 180:
		await physics_frame
	var player := ranch.get("player") as Node3D
	var at := SunnyAcresScript.yard_spot()
	if player != null:
		player.global_position = at + SunnyAcresScript.YARD_FACING * 8.0 + Vector3(0, 3, 0)
	for i in 120:
		await physics_frame
	await _frames(30)
	await _save(out.path_join("day3.png"))
	print("SHOT day3")
