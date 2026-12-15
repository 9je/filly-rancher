extends SceneTree
## core-loop review: hand-framed stills. Boots a fresh game, skips the arrival, pins the hour,
## then for each camera saves <name>.png:
##   -s res://scenes/test/look_shot.gd -- --out=<dir> \
##     "--cams=name:px,py,pz:tx,ty,tz;name2:..." [--hour=day|dusk|night|dawn] [--hud] [--player=x,z]
## py/ty are metres above the ground under them. --player stands her there, facing the first camera.
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var out := ""
var cams: Array = []
var phase := "day"
var hud := false
var player_at := Vector2.INF


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--cams="):
			for c in a.substr(7).split(";"):
				var parts := c.split(":")
				var p := parts[1].split(",")
				var t := parts[2].split(",")
				cams.append([parts[0], Vector3(float(p[0]), float(p[1]), float(p[2])),
					Vector3(float(t[0]), float(t[1]), float(t[2]))])
		elif a.begins_with("--hour="):
			phase = a.substr(7)
		elif a == "--hud":
			hud = true
		elif a.begins_with("--player="):
			var xz := a.substr(9).split(",")
			player_at = Vector2(float(xz[0]), float(xz[1]))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	for i in 3000:
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			lp.call("close")
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		if bool(ranch.get("boot_done")) and (cin == null or not cin.playing) and i > 120:
			break
		await process_frame
	paused = false
	var w: Object = ranch.get("_world")
	if w != null:
		var ph: int = {"dawn": WorldStateScript.Phase.DAWN, "dusk": WorldStateScript.Phase.DUSK,
			"night": WorldStateScript.Phase.NIGHT}.get(phase, WorldStateScript.Phase.DAY)
		w.call("pin", ph, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	var h := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if h != null:
		h.visible = hud
	var terrain: Node = ranch.get("terrain")
	var player := ranch.get("player") as Node3D
	if player_at != Vector2.INF:
		player.global_position = Vector3(player_at.x,
			float(terrain.call("height_at", player_at.x, player_at.y)) + 0.3, player_at.y)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	ranch.add_child(cam)
	for c: Array in cams:
		var p: Vector3 = c[1]
		var t: Vector3 = c[2]
		p.y += float(terrain.call("height_at", p.x, p.z))
		t.y += float(terrain.call("height_at", t.x, t.z))
		cam.global_position = p
		cam.look_at(t, Vector3.UP)
		cam.make_current()
		for i in 40:
			await process_frame
		root.get_texture().get_image().save_png(out.path_join(String(c[0]) + ".png"))
		print("LOOK ", c[0])
	root.get_texture().get_image().save_png(out.path_join("done.png"))
	print("LOOK_OK")
	quit()
