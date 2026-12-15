extends "res://scenes/test/playtest_shots.gd"
## THE RNL VALLEY IN THE GAME (core-loop): boots the ranch, hides the old world, builds RnlWorld
## and shoots the landmarks with the player pony in frame for scale.
##   ... -s res://scenes/test/rnl_shot.gd -- --out=/abs/dir

const RnlWorldScript := preload("res://world/rnl_world.gd")

## [label, Godot target (x, z), camera offset from the target, player stands at target + this]
const SHOTS := [
	["fountain", Vector2(-4, -6), Vector3(7, 3.5, 9), Vector3(1.5, 0, 2.5)],
	["townhall", Vector2(8, -12), Vector3(-10, 5, 16), Vector3(-2, 0, 7)],
	["sugarcube", Vector2(-7, -24), Vector3(9, 3, 10), Vector3(2, 0, 5)],
	["library", Vector2(15, -50), Vector3(-9, 4, 13), Vector3(-2, 0, 6)],
	["castle", Vector2(87, -54), Vector3(-20, 8, 26), Vector3(-6, 0, 12)],
	["barn", Vector2(-72, 44), Vector3(14, 5, 12), Vector3(6, 0, 6)],
	["cottage", Vector2(81, 35), Vector3(-10, 4, 10), Vector3(-4, 0, 5)],
	["wide_town", Vector2(0, -10), Vector3(-60, 35, 70), Vector3(0, 0, 0)],
	["wide_valley", Vector2(30, 0), Vector3(0, 90, 160), Vector3(0, 0, 0)],
]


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
	for path: NodePath in [^"Terrain", ^"Props", ^"Regions", ^"Buildings", ^"Strip"]:
		var n := ranch.get_node_or_null(path) as Node3D
		if n == null:
			continue
		n.visible = false
		for co: Node in n.find_children("*", "CollisionObject3D", true, false) + [n]:
			if co is CollisionObject3D:
				(co as CollisionObject3D).collision_layer = 0
	for n: Node in ranch.find_children("Dressing", "", true, false):
		(n as Node3D).visible = false
	var t0 := Time.get_ticks_msec()
	var rnl := RnlWorldScript.new()
	rnl.name = "Rnl"
	ranch.add_child(rnl)
	rnl.build()
	print("RNL_BUILD_MS %d" % (Time.get_ticks_msec() - t0))
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var w: Object = ranch.get("_world")
	if w != null:
		w.call("pin", WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	var player := ranch.get_node(^"Player") as Node3D
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	ranch.add_child(cam)
	for s: Array in SHOTS:
		var tgt: Vector2 = s[1]
		var ground := rnl.height_at(tgt.x, tgt.y)
		var at := Vector3(tgt.x, ground, tgt.y)
		var stand: Vector3 = at + (s[3] as Vector3)
		stand.y = rnl.height_at(stand.x, stand.z) + 0.05
		player.global_position = stand
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
		cam.global_position = at + (s[2] as Vector3)
		cam.look_at(at + Vector3(0, 2.0, 0))
		cam.make_current()
		await _frames(30)
		print("RNL_SHOT %s ground=%.2f player=%s" % [s[0], ground, player.global_position])
		await _save(out.path_join("%s.png" % s[0]))
	print("RNL_SHOT_OK %d" % shots)
	quit(0)


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(file)
	shots += 1
