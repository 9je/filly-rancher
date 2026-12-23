extends SceneTree
## THE VALLEY AS CLOUDSDALE SEES IT (world/cloudsdale.gd): the real one, photographed straight down on a
## fine day, and its hills' heights beside it. Laid under the city as one picture on one mesh.
##   -- --out=<abs png>   ABOVE_DONE       (bash scratchpad/gpu_run.sh; copy to assets/areas/valley_above.jpg)
const HALF := 260.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var rnl: Object = ranch.get("rnl_world")
	print("ABOVE at home ", (ranch.get("player") as Node3D).global_position)
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 2048)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = root.world_3d
	vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(vp)
	var env := ((ranch.find_children("*", "WorldEnvironment", true, false)[0]) as WorldEnvironment).environment.duplicate() as Environment
	env.fog_enabled = false
	env.glow_enabled = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fb84a")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = HALF * 2.0
	cam.far = 600.0
	cam.environment = env
	vp.add_child(cam)
	cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 200, 0))
	cam.current = true
	for n: Node in ranch.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	# The sky's dome and whatever fades with distance.
	for n: Node in ranch.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		g.visibility_range_end = 0.0
		g.visibility_range_begin = 0.0
	var dome := ranch.get_node_or_null(^"SkyDome") as Node3D
	if dome != null:
		dome.visible = false
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join("above.png"))
	var h := Image.create(105, 105, false, Image.FORMAT_RF)
	for j in 105:
		for i in 105:
			h.set_pixel(i, j, Color(float(rnl.call("surface_at", -HALF + i * 5.0, -HALF + j * 5.0)), 0, 0))
	h.save_exr(out.path_join("above_h.exr"), true)
	var lo := INF
	var hi := -INF
	for j in 105:
		for i in 105:
			lo = minf(lo, h.get_pixel(i, j).r)
			hi = maxf(hi, h.get_pixel(i, j).r)
	print("ABOVE heights ", lo, " to ", hi)
	print("ABOVE_DONE")
	quit()
