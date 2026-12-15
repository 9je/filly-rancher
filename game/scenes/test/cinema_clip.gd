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
