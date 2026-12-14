extends SceneTree
## OVERHAUL M6: the same views on Days 1, 4, 6 and 7, by day and at night, for a fresh-eyes
## reviewer to describe the arc without being told. Writes day<N>_<phase>_<view>.png.
##   godot --path game -s res://scenes/test/rot_by_day_shot.gd -- --out=/abs/dir
const BootIntentScript := preload("res://world/boot_intent.gd")
const ValleyFrameScript := preload("res://world/valley_frame.gd")
var out := ""
const DAYS := [1, 4, 6, 7]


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
	var people: Node = ranch.get("people")
	var talk: Node = people.get("talk_box") if people != null else null
	if talk != null:
		talk.set("visible", false)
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
	for f in ["arrival_flyover", "has_scoop", "met_fennel", "tumble_joined"]:
		story.call("set_flag", f)
	var world: WorldState = ranch.call("get_world_state")
	var crate: Vector3 = ranch.call("crate_position")
	var cam := Camera3D.new()
	cam.far = 1500.0
	ranch.add_child(cam)
	var hud: Node = ranch.get_node_or_null(^"HUD")
	for day in DAYS:
		story.set("collection_days", day - 1)
		# Deliveries by then, from optimizer_7's week: the rainbow and the dread both read them.
		story.set("deliveries", {1: 0, 4: 36, 6: 116, 7: 144}[day])
		var vf: Node = ranch.get("valley_frame")
		if vf != null:
			vf.call("set_brightness", ValleyFrameScript.brightness_for(int(story.get("deliveries"))))
		ranch.set("_story_dread", -1.0)
		for phase in [WorldState.Phase.DAY, WorldState.Phase.NIGHT]:
			var into := 200.0 if phase == WorldState.Phase.DAY else 120.0 + 540.0 + 120.0 + 200.0
			# Unpin, move the clock, pin again.
			world.set("_pinned", false)
			world.set_elapsed((day - 1) * 1200.0 + into)
			world.pin(phase, WorldState.Weather.CLEAR)
			for i in 90:
				await process_frame
				if i % 15 == 0:
					_close_all(ranch)
			ranch.call("_drive_dread")
			for i in 60:
				await process_frame
			_close_all(ranch)
			if hud != null:
				hud.set("visible", true)
			cam.current = false
			var pcam: Camera3D = ranch.get("player").get_viewport().get_camera_3d() if false else null
			for c in ranch.get("player").find_children("*", "Camera3D", true, false):
				pcam = c
			if pcam != null:
				pcam.current = true
			for i in 10:
				await process_frame
			var pname := "day" if phase == WorldState.Phase.DAY else "night"
			# The player's own view, HUD on.
			root.get_texture().get_image().save_png(out.path_join("day%d_%s_player.png" % [day, pname]))
			if hud != null:
				hud.set("visible", false)
			cam.current = true
			cam.global_position = crate + Vector3(-22, 7, 26)
			cam.look_at(crate.lerp(ValleyFrameScript.WORKS_AT, 0.22), Vector3.UP)
			for i in 20:
				await process_frame
			root.get_texture().get_image().save_png(out.path_join("day%d_%s_town.png" % [day, pname]))
			print("SHOT day %d %s dread %.2f" % [day, pname, float(ranch.get("_story_dread"))])
	print("SHOT_OK")
	quit(0)
