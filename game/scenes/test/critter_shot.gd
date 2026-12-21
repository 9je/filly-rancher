extends SceneTree
## THE LITTLE ANIMALS BESIDE A PONY (playtest 2026-12-20, G11: "I want no rudimentary props").
## A sunny meadow, Fluttershy's real body, and every modelled critter of encounters/critters.gd
## (hens in their four colours by the coop, a bunny, songbirds in the scenes' colours), shot
## from a few cameras after their life scripts have run a while, to look at shape, scale and
## toon style together:
##   gpu_run.sh critters "<out>/done.txt" -s res://scenes/test/critter_shot.gd -- --out=<out>
## Saves <out>/<view>.png and <out>/done.txt.

const PonyScene := preload("res://actors/pony/pony.tscn")
const Critters := preload("res://encounters/critters.gd")

var out := "/tmp/critter_shot"
var _t := 0.0
var _cam: Camera3D
var _views: Array = []
var _hens: Array[Node3D] = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)


## Built on the first frame, once the root is in the tree (global positions are real then).
func _build() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.66, 0.3)
	ground.material_override = gm
	w.add_child(ground)
	ToonStyler.style(ground, &"flat", {})
	# Solid ground, or she falls through it.
	var floor_body := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = Vector3(80, 1, 80)
	fs.shape = fb
	fs.position.y = -0.5
	floor_body.add_child(fs)
	w.add_child(floor_body)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.82, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	w.add_child(env)
	# Fluttershy, side on to the main camera.
	var fl := PonyScene.instantiate()
	w.add_child(fl)
	fl.call("setup", load("res://data/ponies/fluttershy.tres"))
	fl.set(&"scene_hold", true)
	fl.global_position = Vector3(0, 0, 0)
	fl.rotation.y = -PI * 0.5
	# Her animals at her hooves: a bunny, birds on the grass and one in the air.
	var bun := Critters.bunny()
	w.add_child(bun)
	bun.global_position = Vector3(-0.4, 0, 1.3)
	bun.scale = Vector3.ONE * 1.25
	bun.rotation.y = PI - 0.5
	var cols := [Color(0.35, 0.62, 0.95), Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.5), Color(0.55, 0.85, 0.45)]
	for i in cols.size():
		var b := Critters.bird(cols[i])
		w.add_child(b)
		b.global_position = Vector3(0.5 + 0.35 * i, 0, 1.2 + 0.15 * (i % 2))
		b.scale = Vector3.ONE * 1.6
		b.rotation.y = PI + 0.5 - 0.35 * i
	# Two butterflies at her head, wings part open.
	for i in 2:
		var f := Critters.butterfly([Color(1.0, 0.45, 0.7), Color(0.35, 0.65, 1.0)][i])
		w.add_child(f)
		f.scale = Vector3.ONE * 4.0
		f.global_position = Vector3(0.9 + 0.5 * i, 1.7 + 0.25 * i, 0.7)
		f.rotation = Vector3(0.5, PI + 0.6 - 1.2 * i, 0.0)
		(f.get_node("WingL") as Node3D).rotation.z = -0.5
		(f.get_node("WingR") as Node3D).rotation.z = 0.5
	# The coop and the hens, off to the right.
	var coop := Critters.coop()
	w.add_child(coop)
	coop.global_position = Vector3(5.0, 0, -1.5)
	coop.rotation.y = 0.3
	var hcols := [Color(0.97, 0.95, 0.9), Color(0.62, 0.34, 0.16), Color(0.93, 0.68, 0.3), Color(0.97, 0.95, 0.9)]
	for i in hcols.size():
		var h := Critters.chicken(hcols[i])
		w.add_child(h)
		h.global_position = Vector3(3.2 + 0.9 * i, 0, 1.0 + 0.5 * (i % 2))
		h.scale = Vector3.ONE * 1.35
		h.rotation.y = PI + 0.7 - 0.45 * i
		_hens.append(h)
	_cam = Camera3D.new()
	w.add_child(_cam)
	_cam.current = true
	_cam.fov = 50.0
	# name, from, to, at time
	_views = [
		["wide", Vector3(2.4, 1.9, 7.5), Vector3(2.2, 0.6, 0.0), 2.0],
		["flutter_close", Vector3(0.3, 0.9, 3.6), Vector3(0.2, 0.45, 1.0), 2.6],
		["birds_close", Vector3(1.2, 0.45, 2.4), Vector3(1.0, 0.15, 1.25), 3.2],
		["bunny_close", Vector3(-0.6, 0.55, 2.6), Vector3(-0.4, 0.35, 1.3), 3.8],
		["hens_close", Vector3(4.6, 1.1, 4.4), Vector3(4.5, 0.4, 1.0), 4.4],
		["hens_low", Vector3(3.4, 0.5, 3.2), Vector3(4.2, 0.4, 1.0), 5.0],
		["coop", Vector3(6.0, 2.0, 5.0), Vector3(5.0, 0.8, -1.5), 5.6],
	]


func _process(delta: float) -> bool:
	if _cam == null:
		_build()
		return false
	_t += delta
	# One hen trots in a little circle, so a still catches her mid-stride.
	if not _hens.is_empty():
		var h := _hens[3]
		var a := _t * 1.6
		var p := Vector3(5.6 + cos(a) * 0.9, 0, 2.2 + sin(a) * 0.9)
		h.look_at_from_position(p, p + Vector3(-sin(a), 0, cos(a)), Vector3.UP)
		h.scale = Vector3.ONE * 1.35
	if _views.is_empty():
		FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("done")
		print("SHOT_OK critters")
		return true
	var v: Array = _views[0]
	_cam.look_at_from_position(v[1], v[2], Vector3.UP)
	if _t >= float(v[3]):
		var img := root.get_texture().get_image()
		img.save_png(out.path_join(String(v[0]) + ".png"))
		print("SHOT ", v[0])
		_views.pop_front()
	return false
