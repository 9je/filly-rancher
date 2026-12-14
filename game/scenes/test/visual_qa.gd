extends "res://scenes/test/playtest_shots.gd"
## VISUAL QA (OVERHAUL.md 4d). Every outdoor area at dawn, day, dusk and night, plus a FLICKER
## BURST per area: the clock pinned, the world frozen (Engine.time_scale 0, so no pony, leaf or
## particle moves), the camera held, and 8 consecutive frames saved. Pixels that differ between
## frozen frames are rendering flicker (z-fighting, shadow cascades, sorting); tools/flicker_diff.py
## measures them. Run on the GPU (scratchpad/gpu_run.sh), never --headless:
##
##   ... -s res://scenes/test/visual_qa.gd -- --out=/abs/playtest/<date>/visual_qa [--area=lake]
##
## Writes <area>/<phase>.png and <area>/flicker_<n>.png; prints VISUAL_QA_OK <shots>.

const AREAS := [
	{"label": "homestead", "anchor": ^"Buildings/Farmhouse", "front": 9.0, "side": 3.0, "zoom": 2.0},
	{"label": "pens", "anchor": ^"PenPlots", "front": 5.0, "zoom": 3.0, "pitch": -30.0},
	{"label": "barn", "anchor": ^"Buildings/Barn", "front": 8.0, "side": -4.0, "zoom": 2.0},
	{"label": "market", "anchor": ^"Buildings/Market", "front": 6.0, "side": 2.0},
	{"label": "depot", "anchor": ^"Buildings/Depot", "front": 6.0, "side": -2.0},
	{"label": "board_mailbox", "anchor": ^"Buildings/Board", "front": 5.0, "side": 2.0},
	{"label": "palace", "anchor": ^"Buildings/Palace", "front": 22.0, "side": -5.0},
	{"label": "town_row", "anchor": "prop:pv_pink_b", "front": 14.0, "side": 4.0, "zoom": 2.0},
	{"label": "strip", "anchor": "aabb:Strip", "front": 14.0, "zoom": 2.0},
	{"label": "orchard", "anchor": ^"Zones/Orchard", "front": 10.0},
	{"label": "lake", "anchor": ^"Zones/Lake", "front": 22.0},
	{"label": "nightmeadow", "anchor": ^"Zones/NightMeadow", "front": 10.0},
	{"label": "everfree", "anchor": ^"Zones/Everfree", "front": 10.0},
	{"label": "north_meadow", "anchor": ^"Zones/NorthMeadow", "front": 10.0},
	{"label": "west_hollow", "anchor": ^"Zones/WestHollow", "front": 10.0},
]
const PHASES := [["dawn", 0], ["day", 1], ["dusk", 2], ["night", 3]]
const BURST := 8
const RI := preload("res://test_input/real_input.gd")

var only := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area="):
			only = a.substr(7)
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
	# PAST THE ARRIVAL CUTSCENE (OVERHAUL M2, 2026-12-14: every area's shot was the opening
	# flyover's letterboxed frame): wait for the boot, then skip whatever is playing.
	for i in 900:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	for i in 40:
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		await _frames(5)
	# Read through Marigold's opening talk, so its box is not in every shot.
	await _frames(120)
	var people: Node = ranch.get("people")
	for i in 60:
		if people == null or not bool(people.call("is_talking")):
			break
		RI.press(&"interact")
		await _frames(3)
		RI.release(&"interact")
		await _frames(20)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	for area: Dictionary in AREAS:
		if only != "" and area.label != only:
			continue
		var dir := out.path_join(area.label)
		DirAccess.make_dir_recursive_absolute(dir)
		for ph: Array in PHASES:
			if hud != null:
				hud.visible = ph[0] == "day"
			await _pose(area, int(ph[1]), WorldStateScript.Weather.CLEAR)
			await _frames(45)
			var arm := ranch.get("_spring_arm") as SpringArm3D
			var qrig := ranch.get("_rig") as Node
			if arm != null and qrig != null:
				print("QA_CAM %s %s rest=%.2f hit=%.2f lens=%.2f" % [area.label, ph[0], arm.spring_length,
					arm.get_hit_length(), float(qrig.call("get_camera_distance"))])
				var from := arm.global_position
				var to := from + arm.global_transform.basis.z * arm.spring_length
				var rq := PhysicsRayQueryParameters3D.create(from, to, arm.collision_mask)
				var hit := root.get_world_3d().direct_space_state.intersect_ray(rq)
				if not hit.is_empty():
					var c := hit.collider as Node
					print("QA_CAM_HIT %s %s layer=%d at %.2f" % [c.get_path(), c.get_class(),
						(c as CollisionObject3D).collision_layer, from.distance_to(hit.position)])
			await _save(dir.path_join("%s.png" % ph[0]))
		# The flicker burst: day, clear, everything frozen.
		if hud != null:
			hud.visible = false
		await _pose(area, WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		await _frames(60)
		Engine.time_scale = 0.0
		paused = true
		await _frames(10)
		for i in BURST:
			await _save(dir.path_join("flicker_%d.png" % i))
			await _frames(1)
		# The orbit burst: still frozen, the camera turned a hair a frame. Geometry shifts under a
		# pixel; z-fighting and sorting flips by whole patches (tools/flicker_diff.py).
		var cam := root.get_viewport().get_camera_3d()
		if cam != null:
			var base := cam.global_transform
			for i in BURST:
				cam.global_transform = base.rotated_local(Vector3.UP, deg_to_rad(0.02 * i))
				await _frames(2)
				await _save(dir.path_join("orbit_%d.png" % i))
			cam.global_transform = base
		Engine.time_scale = 1.0
		paused = false
		print("VISUAL_QA_AREA %s" % area.label)
	print("VISUAL_QA_OK %d" % shots)
	quit(0)


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(file)
	shots += 1


## The parent's placement, without its capture: the player stands `front` metres out from the
## anchor, the lens looks back at it.
func _pose(pose: Dictionary, phase: int, weather: int) -> void:
	var w: Object = ranch.get("_world")
	if w != null:
		w.call("pin", phase, weather)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	var at := Vector3.ZERO
	var fwd := Vector3.ZERO
	var anchor: Variant = pose.anchor
	if anchor is Vector2:
		at = Vector3(anchor.x, 0.0, anchor.y)
	elif anchor is String and String(anchor).begins_with("aabb:"):
		var box: AABB = Props.world_aabb(ranch.get_node(NodePath(String(anchor).substr(5))) as Node3D)
		at = box.get_center()
		at.y = 0.0
	elif anchor is String and String(anchor).begins_with("prop:"):
		var file := String(anchor).substr(5)
		var props: Node = ranch.get_node(^"Props")
		for p: Node3D in props.call("get_placed"):
			if String(props.call("entry_of", p).get("file", "")).get_basename() == file.get_basename():
				at = p.global_position
				break
	else:
		var n := ranch.get_node_or_null(anchor as NodePath) as Node3D
		if n == null:
			push_error("visual_qa %s: no node %s" % [pose.label, anchor])
			return
		at = n.global_position
		if n is Building:
			fwd = n.global_basis.z
			at += fwd * (float(n.get("depth")) * 0.5)
	fwd.y = 0.0
	if fwd.length() < 0.1:
		fwd = Vector3(-at.x, 0.0, -at.z)
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3(0, 0, 1)
	var right := fwd.cross(Vector3.UP).normalized() * -1.0
	var stand := at + fwd * float(pose.get("front", 3.0)) + right * float(pose.get("side", 0.0))
	stand.y = _h(stand.x, stand.z) + 0.1
	var player: CharacterBody3D = ranch.get("player")
	player.global_position = stand
	player.velocity = Vector3.ZERO
	var to_anchor := at - stand
	var heading := atan2(-to_anchor.x, -to_anchor.z)
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig") as Node3D
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", heading)
		if pose.has("pitch"):
			rig.call("add_look_delta", 0.0, deg_to_rad(-float(pose.pitch) - float(rig.call("get_look_pitch_degrees"))))
	player.get("visuals").global_rotation.y = heading + PI
	await _frames(2)
