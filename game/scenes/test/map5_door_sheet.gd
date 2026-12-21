extends SceneTree
## Map fix pass (playtest 2026-12-20 M1, "smallest player size is still 2-3x bigger than some
## doors"): every RnL building from the props library at the scale it stands in the valley
## (placements.json: 0.01), orthographic from four sides,
## with a pale line every 0.5 m, a red one every metre, and two blue lines: the smallest
## player's withers (1.07 m) and horn tip (1.97 m), so each door's height reads against her.
##   gpu_run ... -s res://scenes/test/map5_door_sheet.gd -- --out=<abs dir> [--only=a,b]
## Writes <key>_side<n>.png; prints DOOR_SHEET_OK.
const KEYS := ["rnl_appleacres_barn_revamped", "rnl_appleacres_shed", "rnl_balcony_b_revamp",
	"rnl_bridged_b_revamp", "rnl_castle_of_friendship_exterior", "rnl_courtyard_b_revamp",
	"rnl_cutiemarkcrusaders_clubhouse", "rnl_goldenoaklibrary", "rnl_henhouse", "rnl_ogb_1_revamp",
	"rnl_ogb_2_revamp", "rnl_pink_b_revamp", "rnl_ponyville_burger_joint",
	"rnl_ponyville_general_hospital", "rnl_ponyville_kiosk_01", "rnl_ponyville_kiosk_02",
	"rnl_ponyville_townhall_revamped_sfm", "rnl_ponyville_trainstation", "rnl_ponyville_windmill",
	"rnl_rarityboutique", "rnl_schoolhouse", "rnl_schoolhouse_theatre", "rnl_spa",
	"rnl_sugarcube_corner", "rnl_sweetappleacres_carrot_farmhouse", "rnl_tower_b_revamp",
	"rnl_vinyl_octavia_house", "rnl_wide_b_revamp", "snazzys_fluttershy_cottage",
	"rnl_ponyville_tent_friagram_red", "cloudsdale_hotdogstand"]
var out := ""
var only: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _line(parent: Node3D, y: float, w: float, color: Color, thick: float) -> void:
	var bar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, thick, w)
	bar.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar.material_override = m
	bar.position = Vector3(0, y, 0)
	parent.add_child(bar)


func _run() -> void:
	root.get_window().size = Vector2i(900, 900)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.8, 0.9, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.0
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sun)
	var lib := (load("res://assets/converted/rnl/props_lib.glb") as PackedScene).instantiate() as Node3D
	var meshes := {}
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var key := String(mi.name) if not String(mi.name).begins_with("Mesh") else String(mi.get_parent().name)
		meshes[key] = mi.mesh
	for key: String in KEYS:
		if not only.is_empty() and not only.has(key):
			continue
		var mesh: Mesh = meshes.get(key)
		if mesh == null:
			print("DOOR_SHEET missing ", key)
			continue
		var s := 0.01
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.scale = Vector3.ONE * s
		root.add_child(mi)
		var box := mi.global_transform * mesh.get_aabb()
		mi.position.y = -box.position.y
		var lines := Node3D.new()
		root.add_child(lines)
		var w := maxf(box.size.x, box.size.z) * 1.4 + 2.0
		for i in int(ceil(box.size.y * 2.0)) + 1:
			_line(lines, i * 0.5, w, Color(1, 0, 0, 0.7) if i % 2 == 0 else Color(1, 0.6, 0.6, 0.5),
				0.04 if i % 2 == 0 else 0.02)
		_line(lines, 1.163 * 0.92, w, Color(0, 0.3, 1, 0.9), 0.05)
		_line(lines, 2.138 * 0.92, w, Color(0, 0.3, 1, 0.9), 0.05)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(box.size.y, maxf(box.size.x, box.size.z)) * 1.1 + 1.0
		cam.far = 500.0
		root.add_child(cam)
		var c := Vector3(box.get_center().x, box.size.y * 0.5, box.get_center().z)
		for side in 4:
			var yaw := side * PI * 0.5
			var dir := Vector3(sin(yaw), 0, cos(yaw))
			cam.global_position = c + dir * 100.0
			cam.look_at(c)
			cam.make_current()
			for k in 4:
				await process_frame
			root.get_texture().get_image().save_png(out.path_join("%s_side%d.png" % [key, side]))
		print("DOOR_SHEET %s scale %.4f size %s" % [key, s, box.size])
		cam.queue_free()
		lines.queue_free()
		mi.queue_free()
		await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out.path_join("zz_done.png"))
	print("DOOR_SHEET_OK")
	quit(0)
