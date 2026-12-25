extends SceneTree
## What each room of the gala costs to draw, seen from where you play it, beside the ranch from the pens: draw calls,
## and how many go when the guests, the cast, the palace or the shadows do.
##   -- --out=<abs> [--rooms=court,hall,ball,garden] [--parts]    COST lines, a picture each, GALA_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
## [room, what fills it, eye, look at]
const VIEWS := [
	["court", "_fill_court", Vector3(1.2, 2.6, 68.0), Vector3(0, 1.6, 30)],
	["hall", "_fill_hall", Vector3(7.9, 2.3, 11.0), Vector3(-2.6, 1.5, 10.4)],
	["ball", "_fill_ball", Vector3(0.4, 2.6, -6.4), Vector3(0, 1.4, -23.2)],
	["ball", "_fill_ball", Vector3(-6.0, 2.6, -36.0), Vector3(0, 1.4, -20.0)],
	["garden", "_fill_garden", Vector3(0, 3.2, -41.4), Vector3(0, 1.4, -60.0)],
	["garden", "_fill_garden", Vector3(8.5, 3.2, -56.0), Vector3(0, 1.4, -75.0)]]
var ranch: Node
var out := ""
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _info() -> Array:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var g := 0.0
	var c := 0.0
	for i in 8:
		await process_frame
	for i in 20:
		await process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	var r := RenderingServer
	return [r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		r.viewport_get_render_info(vp, r.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, r.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		r.viewport_get_render_info(vp, r.VIEWPORT_RENDER_INFO_TYPE_SHADOW, r.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, g / 20.0, c / 20.0]


func _tell(what: String, i: Array) -> void:
	print("COST %-26s draws %4d (seen %4d, shadow %4d) ktris %5d gpu %.2f cpu %.2f" % ([what] + i))


func _run() -> void:
	var rooms := PackedStringArray(["court", "hall", "ball", "garden"])
	var parts := "--parts" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--rooms="):
			rooms = a.substr(8).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("set_elapsed", 16 * 1200.0 + 690.0)
	for i in 60:
		await process_frame
	_tell("ranch, from the pens", await _info())
	(ranch.get("_world") as Object).call("set_elapsed", 16 * 1200.0 + 300.0)
	for i in 60:
		await process_frame
	_tell("ranch, by day", await _info())
	(ranch.get("_world") as Object).call("set_elapsed", 16 * 1200.0 + 690.0)
	var place: Node3D = ranch.call("canterlot")
	var tale: Node3D = place.get("story")
	tale.call("_wait_by_the_road")
	tale.call("_over_there")
	tale.set("mode", "look")
	cam = Camera3D.new()
	root.add_child(cam)
	cam.far = 1500.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var o: Vector3 = place.get("O")
	var n := 0
	for v: Array in VIEWS:
		if not v[0] in rooms:
			continue
		place.call("go", StringName(v[0]))
		tale.call(v[1])
		(ranch.get("player") as Node3D).global_position = o + (v[2] as Vector3).lerp(v[3], 0.15) * Vector3(1, 0, 1)
		cam.global_position = o + v[2]
		cam.look_at(o + v[3])
		cam.fov = 60.0
		cam.make_current()
		await create_timer(1.2).timeout
		cam.make_current()
		_tell("%s %d" % [v[0], n], await _info())
		_shot(out.path_join("cost_%d_%s.jpg" % [n, v[0]]))
		n += 1
		if not parts:
			continue
		var crowd: Node3D = tale.get("crowd")
		var cast: Array = tale.get_children().filter(func(c: Node) -> bool: return c is StageActor and (c as Node3D).visible)
		var sun := ranch.get_node(^"Sun") as DirectionalLight3D
		crowd.visible = false
		_tell("  no guests", await _info())
		for c: Node3D in cast:
			c.visible = false
		_tell("  nor cast (%d)" % cast.size(), await _info())
		(place.get("_root") as Node3D).visible = false
		_tell("  nor palace", await _info())
		crowd.visible = true
		(place.get("_root") as Node3D).visible = true
		for c: Node3D in cast:
			c.visible = true
		var was := sun.shadow_enabled
		sun.shadow_enabled = false
		_tell("  no shadows", await _info())
		sun.shadow_enabled = was
	if "--lamp" in OS.get_cmdline_user_args():
		await _lamp()
	print("GALA_DONE")
	quit()


## What you took home, by your house: by day, at night, and after.
func _lamp() -> void:
	var story: Story = ranch.call("get_story")
	(ranch.call("canterlot") as Node3D).call("be_inside", false)
	story.set_var("gala_hue", "ff8a5c")
	Decor.add(story, &"gala_lamp")
	ranch.call("_build_decor")
	var lamp := (ranch.get("_decor") as Node).get_node(^"gala_lamp") as Node3D
	var p := lamp.global_position
	ranch.call("_place_player", p + Vector3(2.2, 0.2, 3.0), 0.5)
	for r: Array in [["day", 400.0, 13], ["night", 1000.0, 13], ["gone", 1000.0, 14]]:
		if r[0] == "gone":
			story.set_flag("heist_end")
		(ranch.get("_world") as Object).call("set_elapsed", int(r[2]) * 1200.0 + float(r[1]))
		await create_timer(5.0).timeout
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
			await create_timer(1.0).timeout
		cam.global_position = p + Vector3(3.6, 2.2, 5.6)
		cam.look_at(p + Vector3(0.4, 0.9, 0))
		cam.make_current()
		for i in 4:
			await process_frame
		_shot(out.path_join("lamp_%s.jpg" % r[0]))


func _shot(path: String) -> void:
	var im := root.get_texture().get_image()
	# (Headless there is no picture.)
	if im != null:
		im.save_jpg(path, 0.9)
