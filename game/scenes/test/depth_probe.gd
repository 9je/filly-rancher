extends SceneTree
## HOW CLOSE IS TOO CLOSE: a green sheet in front of a red one, the game's own camera range, at each distance
## and gap, near the valley's middle and out where the far places stand. Prints the share of red that shows
## through: anything over 0 is flicker. The numbers behind tools/world_scan/flicker.py's GAP and shaders/ahead.gdshaderinc.
## --push: both in one plane, and instead the green one's Z_CLIP_SCALE is 1 minus the amount.
##   -- --out=<abs> [--push]    DEPTH_DONE
const GAPS := [0.0, 0.0001, 0.0003, 0.001, 0.002, 0.004, 0.008, 0.015]
const PUSH := [0.0, 0.000001, 0.000003, 0.00001, 0.00003, 0.0001, 0.0003, 0.001]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var push := "--push" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	var top := Node3D.new()
	root.add_child(top)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.05
	cam.far = 4000.0
	top.add_child(cam)
	cam.current = true
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\n#include \"res://shaders/ahead.gdshaderinc\"\nuniform vec3 c;\n" \
			+ "void vertex() { POSITION = nearer(PROJECTION_MATRIX, PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), place_in_line(UV)); }\n" \
			+ "void fragment() { ALBEDO = c; }\n"
	var n := GAPS.size()
	var pairs: Array = []
	for i in n:
		var two := []
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = PlaneMesh.new()
			(mi.mesh as PlaneMesh).orientation = PlaneMesh.FACE_Z
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter(&"c", Vector3(1, 0, 0) if k == 0 else Vector3(0, 1, 0))
			m.set_shader_parameter(&"ahead", PUSH[i] if push and k == 1 else 0.0)
			mi.material_override = m
			top.add_child(mi)
			two.append(mi)
		pairs.append(two)
	for base: Vector3 in [Vector3(80, 1, -60), Vector3(900, 5, 900), Vector3(2490, 1, -700), Vector3(3600, 408, 0)]:
		for d: float in [3.0, 10.0, 30.0, 80.0, 200.0]:
			var red := PackedInt32Array()
			var all := PackedInt32Array()
			red.resize(n)
			all.resize(n)
			var half := d * tan(deg_to_rad(37.5))
			for i in n:
				var w := half * 3.2 / n
				var turn := Basis(Vector3.RIGHT, deg_to_rad(-68.0))
				var c := base + Vector3((i - (n - 1) * 0.5) * w, 0, -d)
				for k in 2:
					var mi: MeshInstance3D = pairs[i][k]
					# The red one has corners of its own and lies turned: two props, not one drawn twice.
					(mi.mesh as PlaneMesh).size = Vector2(w * 0.8, half * 1.5) if k == 1 else Vector2(w * 0.37, half * 1.1)
					mi.transform = Transform3D(turn * Basis(Vector3.BACK, 0.0 if k == 1 else 0.13), c + turn.z * (0.0 if push else float(GAPS[i])) * k + (turn.x * 0.013 * d if k == 0 else Vector3.ZERO))
			for f in 5:
				cam.global_position = base + Vector3(0.0031 * f, 0.0017 * f, 0.0023 * f)
				cam.rotation = Vector3(0.0003 * f, 0.0005 * f, 0)
				await process_frame
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				for x in range(0, img.get_width(), 3):
					for y in range(200, 700, 5):
						var p := img.get_pixel(x, y)
						if p.r + p.g > 0.7 and p.b < 0.2 and p.r != p.g:
							var i := clampi(int(((x + 0.5) / img.get_width() - 0.5) * (2.0 * half * img.get_width() / img.get_height()) / (half * 3.2 / n) + n * 0.5), 0, n - 1)
							all[i] += 1
							if p.r > 0.35:
								red[i] += 1
			var line := ""
			for i in n:
				line += " %s=%d%%" % [String.num(PUSH[i] * 1e6, 0) + "e-6" if push else "%.1fmm" % (GAPS[i] * 1000.0), roundi(100.0 * red[i] / maxi(all[i], 1))]
			print("DEPTH at x=%d dist=%d%s" % [base.x, d, line])
	root.get_texture().get_image().save_png(out.path_join("depth.png"))
	print("DEPTH_DONE")
	quit()
