extends SceneTree
## Cinema proof: boots a fresh game, pins a clear day, plays one staged scene. Record it with
##   gpu_run.sh <tag> "<out>/done.txt" --write-movie <out>/f.png --fixed-fps 30 \
##       -s res://scenes/test/cinema_clip.gd -- --out=<out> [--scene=derpy_opening]
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var out := ""
var scene := "derpy_opening"
var phase := "day"
# The replay stage's spot (stage_loop.gd), so a final renders where the takes were checked
# (take 5: finals ran at -60,20, where a fence now cuts through her).
var bank := Vector2(50.5, -17.5)
var water := Vector2(54.0, -12.0)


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


var ranch: Node = null
var player: Node3D = null


func _boot() -> void:
	# Full HD finals (owner, take 5: "its low res is that just preview?").
	root.get_window().size = Vector2i(1920, 1080)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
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
	player = ranch.get("player") as Node3D
	for i in 10:
		await process_frame


func _run() -> void:
	await _boot()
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
	if scene == "bankscan":
		# What is under the ground round Maud's bank: the first thing a ray down hits, and
		# every mesh named like water, with its box.
		for n in (ranch as Node).find_children("*", "MeshInstance3D", true, false):
			var nm := String(n.name).to_lower()
			var mi := n as MeshInstance3D
			if ("water" in nm or "river" in nm or "lake" in nm) and mi.mesh != null:
				var bb := mi.global_transform * mi.get_aabb()
				print("WATERMESH %s %s %s" % [mi.get_path(), str(bb.position), str(bb.end)])
		var sp := (ranch as Node3D).get_world_3d().direct_space_state
		for x in range(42, 62, 2):
			var row := ""
			for z in range(-26, -4, 2):
				var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -20, z)))
				var c: Object = r.get("collider")
				row += " %d,%d:%s@%.2f" % [x, z, (String(c.name) if c != null else "-"), float(r.get("position", Vector3.ZERO).y)]
			print("SCAN", row)
		# Maud's spot and a fine scan between it and the water: which body is under each point.
		var bk := Vector3(bank.x, 0, bank.y)
		var wt := Vector3(water.x, 0, water.y)
		for k in 13:
			var q := bk.lerp(wt, k / 12.0)
			var r2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, 60, q.z), Vector3(q.x, -20, q.z)))
			var c2: Object = r2.get("collider")
			print("LINE %.2f,%.2f d=%.2f %s@%.2f" % [q.x, q.z, bk.distance_to(q), (String(c2.name) if c2 != null else "-"), float(r2.get("position", Vector3.ZERO).y)])
		quit(0)
		return
	if scene == "flicker":
		await _flicker_test(ranch, player)
		var f1 := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
		f1.store_string("done")
		f1.close()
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
		"fluttershy_hi":
			await FluttershyHi.run(ranch, player, Vector3(49.0, 0, -20.0), Vector3(-0.54, 0, -0.84))
		_:
			await (load("res://encounters/scenes/%s.gd" % scene) as GDScript).call("run", ranch, player,
				Vector3(49.0, 0, -20.0), Vector3(-0.54, 0, -0.84))
	for i in 5:
		await process_frame
	var f := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
	f.store_string("done")
	f.close()
	print("CINEMA_DONE")
	quit(0)


## Root-cause the cutscene flicker: one camera on Derpy's establishing view, then segments that
## switch one suspect at a time (TAA, the sun's shadow, distance fades). Each segment prints
## FLK_SEG <name> <first frame>; a pixel that toggles A-B-A inside a static segment is flicker,
## not motion.
func _flicker_test(_r: Node, _p: Node3D) -> void:
	var terrain: Object = ranch.get("terrain")
	var g := float(terrain.call("height_at", -65.5, 27.8))
	var cam := Camera3D.new()
	(ranch as Node3D).add_child(cam)
	cam.global_position = Vector3(-65.5, g + 1.6, 27.8)
	var target := Vector3(-80.0, g + 3.0, 34.0)
	cam.look_at(target)
	cam.fov = 40.0
	cam.make_current()
	player.visible = false
	var vp := root.get_viewport()
	var sun: DirectionalLight3D = null
	for n in (ranch as Node).find_children("*", "DirectionalLight3D", true, false):
		sun = n as DirectionalLight3D
		break
	var fades: Array[GeometryInstance3D] = []
	var ends: Array[float] = []
	for n in (ranch as Node).find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.visibility_range_end > 0.0:
			fades.append(gi)
			ends.append(gi.visibility_range_end)
	print("FLK fades=%d sun=%s" % [fades.size(), str(sun)])
	var base := cam.global_basis
	# [name, pan, taa, shadow, fades, render scale, msaa]
	print("FLK base scale=%.2f msaa=%d" % [vp.scaling_3d_scale, vp.msaa_3d])
	# [name, pan, taa, shadow, fades, scale, msaa, outline, scaling mode, screen aa]
	var segs := [
		["pan_taa", true, true, true, true, 1.0, -1, true, Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCREEN_SPACE_AA_DISABLED],
		["pan_fsr2", true, false, true, true, 1.0, -1, true, Viewport.SCALING_3D_MODE_FSR2, Viewport.SCREEN_SPACE_AA_DISABLED],
		["pan_fsr2_smaa", true, false, true, true, 1.0, -1, true, Viewport.SCALING_3D_MODE_FSR2, Viewport.SCREEN_SPACE_AA_SMAA],
		["pan_taa_smaa", true, true, true, true, 1.0, -1, true, Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCREEN_SPACE_AA_SMAA],
		["pan_smaa", true, false, true, true, 1.0, -1, true, Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCREEN_SPACE_AA_SMAA],
		["static_fsr2", false, false, true, true, 1.0, -1, true, Viewport.SCALING_3D_MODE_FSR2, Viewport.SCREEN_SPACE_AA_DISABLED],
	]
	var geos: Array[GeometryInstance3D] = []
	for n in (ranch as Node).find_children("*", "GeometryInstance3D", true, false):
		geos.append(n as GeometryInstance3D)
	var base_msaa := vp.msaa_3d
	for sg: Array in segs:
		vp.use_taa = bool(sg[2])
		vp.scaling_3d_mode = int(sg[8])
		vp.screen_space_aa = int(sg[9])
		vp.scaling_3d_scale = float(sg[5])
		vp.msaa_3d = base_msaa if int(sg[6]) < 0 else int(sg[6])
		for gi in geos:
			gi.set_instance_shader_parameter(&"outline_on", 1.0 if bool(sg[7]) else 0.0)
		if sun != null:
			sun.shadow_enabled = bool(sg[3])
		for i in fades.size():
			fades[i].visibility_range_end = ends[i] if bool(sg[4]) else 0.0
		cam.global_basis = base
		for i in 4:
			await process_frame
		print("FLK_SEG %s %d" % [sg[0], Engine.get_process_frames()])
		for i in 45:
			if bool(sg[1]):
				cam.global_basis = base.rotated(Vector3.UP, deg_to_rad(0.12 * i))
			await process_frame
