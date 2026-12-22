extends SceneTree
## Prints where the homestead's buildings stand (scene planning, cinema proof).
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var out := ""
var cams: Array = []
var phase := "day"
var hud := false
var player_at := Vector2.INF


func _initialize() -> void:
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
	var b := ranch.get_node_or_null(^"Buildings")
	if b != null:
		for c in b.get_children():
			if c is Node3D:
				print("PLACE ", c.name, " ", (c as Node3D).global_position)
	print("PLACE player ", player.global_position)
	for n in ["Depot", "Market", "Farmhouse", "Board"]:
		var f := ranch.find_child(n, true, false)
		if f is Node3D:
			print("PLACE* ", n, " ", (f as Node3D).global_position)
	print("PLACES_OK")
	quit(0)
