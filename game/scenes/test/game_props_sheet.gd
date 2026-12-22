extends SceneTree
## A CONTACT SHEET OF THE GAMES' MODELLED PROPS (world/game_props.gd), each scaled to its cell:
##   gpu run: -s res://scenes/test/game_props_sheet.gd -- --out=/abs/dir [--only=a,b] [--per=20]
## Writes sheet_1.png, ... Prints PROPS_SHEET_DONE, or PROPS_SHEET_FAIL <why>.
const GameProps := preload("res://world/game_props.gd")
const TINTS := {"apple": Color(0.95, 0.15, 0.12), "ribbon_bow": Color(0.96, 0.3, 0.5), "carrot": Color(1.0, 0.5, 0.1),
	"leaf": Color(0.35, 0.65, 0.25), "star": Color(1.0, 0.8, 0.2), "cloud": Color.WHITE, "flower": Color(1.0, 0.45, 0.7),
	"raincloud": Color(0.6, 0.65, 0.76), "drop": Color(0.4, 0.65, 1.0), "scarf_seg": Color(0.35, 0.8, 0.85), "scarf_fringe": Color(1.0, 0.55, 0.7),
	"sand_top": Color(1.0, 0.8, 0.35), "sand_bottom": Color(1.0, 0.8, 0.35), "step_stone": Color(0.87, 0.84, 0.77), "towel": Color(0.75, 0.95, 0.9),
	"gauge_band": Color(0.35, 0.95, 0.4), "reed_bell": Color(0.7, 0.45, 1.0), "note": Color(1.0, 0.75, 0.2), "present": Color(0.95, 0.55, 0.75),
	"confetti": Color(0.3, 0.7, 1.0), "gem_round": Color(0.25, 0.5, 1.0), "gem_long": Color(0.7, 0.35, 1.0), "gem_heart": Color(1.0, 0.25, 0.45),
	"pie": Color(0.95, 0.65, 0.3), "cone_lamp": Color(1.0, 0.85, 0.3), "mirror_glass": Color(0.62, 0.72, 0.95), "magic_ball": Color(0.45, 0.85, 1.0),
	"dance_tile": Color(1.0, 0.3, 0.6)}

var out := ""
var only: PackedStringArray = []
var per := 24
var born := Time.get_ticks_msec()


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() - born > 90000:
		print("PROPS_SHEET_FAIL watchdog")
		quit(1)
	return false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"out": out = kv[1]
			"only": only = kv[1].split(",")
			"per": per = int(kv[1])
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _run() -> void:
	root.get_window().size = Vector2i(1800, 1200)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.8, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.9)
	e.ambient_light_energy = 0.42
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 0.62
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.2
	cam.current = true
	var names: Array[String] = []
	for f in DirAccess.get_files_at("res://assets/models/games"):
		if f.ends_with(".glb") and (only.is_empty() or f.get_basename() in only):
			names.append(f.get_basename())
	if names.is_empty():
		print("PROPS_SHEET_FAIL no models")
		quit(1)
		return
	var cols := int(ceil(sqrt(per * 1.6)))
	var rows := int(ceil(per / float(cols)))
	cam.size = rows * 1.25
	var tilt := deg_to_rad(-24.0)
	cam.basis = Basis(Vector3.RIGHT, tilt)
	cam.position = cam.basis.z * 20.0
	var page := 0
	while page * per < names.size():
		var holder := Node3D.new()
		world.add_child(holder)
		for i in per:
			var k := page * per + i
			if k >= names.size():
				break
			var n: Node3D = GameProps.make(names[k])
			holder.add_child(n)
			if TINTS.has(names[k]):
				GameProps.tint(n, TINTS[names[k]])
			var b := _bounds(n)
			var s := 0.98 / maxf(maxf(b.size.x, b.size.z * 0.8), b.size.y)
			var at := cam.basis.x * ((i % cols) - (cols - 1) * 0.5) * 1.25 + cam.basis.y * ((rows - 1) * 0.5 - i / cols) * 1.25
			n.scale = Vector3.ONE * s
			n.rotation.y = 0.45
			n.position = at - n.basis * b.get_center()
			var l := Label3D.new()
			l.text = names[k]
			l.font_size = 40
			l.pixel_size = 0.0022
			l.outline_size = 10
			l.basis = cam.basis
			holder.add_child(l)
			l.position = at - cam.basis.y * 0.58 + cam.basis.z * 2.0
		for i in 8:
			await process_frame
		page += 1
		root.get_texture().get_image().save_png(out.path_join("sheet_%d.png" % page))
		holder.queue_free()
		await process_frame
	print("PROPS_SHEET_DONE")
	quit(0)
