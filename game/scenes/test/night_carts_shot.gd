extends SceneTree
## OVERHAUL M4: the night carts on Day 5, seen from the ranch. Writes carts_wide.png (from the
## porch side toward the Works) and carts_near.png (up the cable from the Depot).
##   godot --path game -s res://scenes/test/night_carts_shot.gd -- --out=/abs/dir
const BootIntentScript := preload("res://world/boot_intent.gd")
const ValleyFrameScript := preload("res://world/valley_frame.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _close_all(ranch: Node) -> void:
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	for key in ["letter_panel", "morning_card"]:
		var m: Node = ranch.get(key)
		if m != null and m.has_method("is_open") and bool(m.call("is_open")):
			m.call("close")
	paused = false


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 900:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")) and i > 30:
			break
	for i in 60:
		await process_frame
	_close_all(ranch)
	var story: Object = ranch.call("get_story")
	story.call("set_flag", "arrival_flyover")
	var world: WorldState = ranch.call("get_world_state")
	# Day 5, a while into the night.
	world.set_elapsed(4 * 1200.0 + 120.0 + 540.0 + 120.0 + 200.0)
	for i in 30:
		await process_frame
	_close_all(ranch)
	world.pin(WorldState.Phase.NIGHT, WorldState.Weather.CLEAR)
	for i in 240:
		await process_frame
		if i % 20 == 0:
			_close_all(ranch)
	var carts: Node3D = ranch.get("night_carts")
	print("CARTS running=%s" % [carts.get("running") if carts != null else "none"])
	var crate: Vector3 = ranch.call("crate_position")
	var works: Vector3 = ValleyFrameScript.WORKS_AT
	var cam := Camera3D.new()
	cam.far = 1500.0
	ranch.add_child(cam)
	cam.current = true
	for key in ["HUD"]:
		var n: Node = ranch.get_node_or_null(NodePath(key))
		if n != null:
			n.set("visible", false)
	var people: Node = ranch.get("people")
	var talk: Node = people.get("talk_box") if people != null else null
	if talk != null:
		talk.set("visible", false)
	cam.global_position = crate + Vector3(-22, 7, 26)
	cam.look_at(crate.lerp(works, 0.22), Vector3.UP)
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("carts_wide.png"))
	cam.global_position = crate + Vector3(10, 2, 30)
	cam.look_at(crate.lerp(works, 0.08) + Vector3(0, 10, 0), Vector3.UP)
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("carts_near.png"))
	print("SHOT_OK")
	quit(0)
