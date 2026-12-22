extends SceneTree
## Coats in the world's own light against their true colors: five ponies in the open at midday, a
## flat swatch of each one's body color over her. Prints lit and shaded pixels against the swatch.
##   -s res://scenes/test/coat_shot.gd -- --out=<dir>    COAT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")


## --fill=<n> overrides the shade fill on these ponies, to compare values.
var _fill := -1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--fill="):
			_fill = float(a.trim_prefix("--fill="))
	var ranch: Node3D = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	(ranch.get("_world") as Object).call("pin", 1, 0)
	await Boot.frames(self, 30)
	paused = false
	var world: Node = ranch.get("rnl_world")
	var cam := Camera3D.new()
	cam.fov = 40.0
	ranch.add_child(cam)
	var c := Vector3(30, 0, 84)
	c.y = world.height_at(c.x, c.z)
	var ids := [&"rainbowdash", &"applejack", &"twilight", &"trixie", &"lightningdust"]
	var swatches: Array = []
	var bodies: Array = []
	for i in ids.size():
		var data: PonyData = load("res://data/ponies/%s.tres" % ids[i])
		var b: Node3D = Visuals.build(data)
		ToonStylerScript.style(b, &"pony", {})
		b.add_to_group(&"shaded")
		ranch.add_child(b)
		var at := c + Vector3((i - 2) * 1.3, 0, (2 - i) * 1.3)
		b.global_position = Vector3(at.x, world.height_at(at.x, at.z), at.z)
		b.rotation.y = PI * 0.1
		(b.get_node(^"AnimationPlayer") as AnimationPlayer).play(&"idle")
		bodies.append(b)
	var set_n := 0
	if _fill >= 0.0:
		for b: Node3D in bodies:
			for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				for i in m.mesh.get_surface_count():
					var mat := m.get_active_material(i) as ShaderMaterial
					if mat != null and mat.get_shader_parameter(&"shadow_fill") != null:
						mat.set_shader_parameter(&"shadow_fill", _fill)
						set_n += 1
	print("COAT fill %.2f on %d materials" % [_fill, set_n])
	cam.global_position = c + Vector3(-6.5, 1.9, -6)
	cam.look_at(c + Vector3(0, 1.0, 0))
	cam.make_current()
	await Boot.frames(self, 40)
	await Boot.shot(self, out, "shade")
	# Clear of the Palace's shadow, seen from the sun's side.
	for i in bodies.size():
		var b: Node3D = bodies[i]
		b.global_position += Vector3(0, 0, 14.5)
		b.global_position.y = world.height_at(b.global_position.x, b.global_position.z)
		b.rotation.y = PI * 1.1
	c += Vector3(0, 0, 14.5)
	cam.global_position = c + Vector3(6.5, 1.9, 6)
	cam.look_at(c + Vector3(0, 1.0, 0))
	await Boot.frames(self, 20)
	await Boot.shot(self, out, "sun")
	var env := (ranch.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	print("ENV tonemap %d white %.2f exp %.2f amb %s %.2f src %d sat %.2f contrast %.2f bright %.2f glow %s" % [env.tonemap_mode, env.tonemap_white, env.tonemap_exposure, env.ambient_light_color, env.ambient_light_energy, env.ambient_light_source, env.adjustment_saturation, env.adjustment_contrast, env.adjustment_brightness, env.glow_enabled])
	for l in ranch.find_children("*", "DirectionalLight3D", true, false):
		print("SUN %s e %.2f c %s vis %s" % [l.name, l.light_energy, l.light_color, l.is_visible_in_tree()])
	print("COAT_DONE")
	quit(0)
