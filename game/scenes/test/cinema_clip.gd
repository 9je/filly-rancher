extends SceneTree
## Cinema proof: boots a fresh game, pins a clear day, plays one staged scene. Record it with
##   gpu_run.sh <tag> "<out>/done.txt" --write-movie <out>/f.png --fixed-fps 30 \
##       -s res://scenes/test/cinema_clip.gd -- --out=<out> [--scene=derpy_opening]
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var out := ""
var scene := "derpy_opening"
var phase := "day"
var bank := Vector2(-60.0, 20.0)
var water := Vector2(-60.0, 26.0)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--scene="):
			scene = a.substr(8)
		elif a.begins_with("--bank="):
			var b := a.substr(7).split(",")
			bank = Vector2(float(b[0]), float(b[1]))
		elif a.begins_with("--water="):
			var w := a.substr(8).split(",")
			water = Vector2(float(w[0]), float(w[1]))
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1280, 720)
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
		h.visible = false
	var player := ranch.get("player") as Node3D
	for i in 10:
		await process_frame
	if scene == "walls":
		# Where the Market's faces are flat: rays in from the west and from the south.
		var space := (ranch as Node3D).get_world_3d().direct_space_state
		var terrain: Object = ranch.get("terrain")
		for z in range(-10, 11):
			for hh in [0.6, 1.4, 2.2, 3.0]:
				var g := float(terrain.call("height_at", -70.0, float(z)))
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-80, g + hh, z), Vector3(-50, g + hh, z)))
				print("WALLW z=%d h=%.1f -> %s %s" % [z, hh, str(r.get("position", "none")), str(r.get("collider", ""))])
		for x in range(-66, -50, 2):
			for hh in [0.6, 1.4, 2.2, 3.0]:
				var g := float(terrain.call("height_at", float(x), 12.0))
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + hh, 14.0), Vector3(x, g + hh, -10.0)))
				print("WALLS x=%d h=%.1f -> %s %s" % [x, hh, str(r.get("position", "none")), str(r.get("collider", ""))])
		var f0 := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
		f0.store_string("done")
		f0.close()
		print("CINEMA_DONE")
		quit(0)
		return
	Cinematic.log_shots = true
	print("CIN_FRAME0 %d" % Engine.get_process_frames())
	match scene:
		"derpy_opening":
			await DerpyOpening.run(ranch, player)
		"maud_boulder":
			await MaudBoulder.run(ranch, player, Vector3(bank.x, 0, bank.y), Vector3(water.x, 0, water.y))
	for i in 5:
		await process_frame
	var f := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
	f.store_string("done")
	f.close()
	print("CINEMA_DONE")
	quit(0)
