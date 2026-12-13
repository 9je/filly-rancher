extends "res://scenes/test/visual_qa.gd"
## OVERHAUL M2, playtest 2026-11-10 item 61 ("a distant object, probably the wagon by the pink
## shed, flickers"). The shed's wagon (props.gd, (-30.5, -22)) seen from 60 to 100 m, through
## its dithered distance fade, with the micro-orbit burst at each distance.
## Writes <out>/d<metres>/orbit_<n>.png; tools/flicker_diff.py reads them.

const WAGON := Vector2(-30.5, -22.0)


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
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	for d in [60, 72, 78, 82, 86, 90, 96]:
		var dir := out.path_join("d%03d" % d)
		DirAccess.make_dir_recursive_absolute(dir)
		await _pose({"label": "wagon", "anchor": WAGON, "front": float(d)}, WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		await _frames(60)
		Engine.time_scale = 0.0
		paused = true
		await _frames(6)
		var cam := root.get_viewport().get_camera_3d()
		var base := cam.global_transform
		for i in BURST:
			cam.global_transform = base.rotated_local(Vector3.UP, deg_to_rad(0.02 * i))
			await _frames(2)
			await _save(dir.path_join("orbit_%d.png" % i))
		cam.global_transform = base
		Engine.time_scale = 1.0
		paused = false
		print("FADE_PROBE %d" % d)
	print("VISUAL_QA_OK fade")
	quit(0)
