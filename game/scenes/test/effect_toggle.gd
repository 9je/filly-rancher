extends SceneTree
## WHICH EFFECT DRAWS THAT? One view photographed with each render effect switched off in turn.
##   --out=/abs --at=x,z --turn=0..3 [--time=night] [--tilt=0.0]      TOGGLE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Look := preload("res://scenes/test/look_world.gd")
var _o := {"at": "28,74", "turn": "0", "time": "night", "out": ""}


func _initialize() -> void:
	_run.call_deferred()


func _snap(tag: String) -> void:
	await Boot.frames(self, 6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_o.out, tag], 0.92)
	print("TOGGLE ", tag)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(_o.out)
	var ranch: Node = await Boot.boot(self)
	root.get_window().size = Vector2i(960, 540)
	var w: Object = ranch.get("_world")
	w.call("pin", Look.TIMES[_o.time][0], Look.TIMES[_o.time][1])
	ranch.get("sky_rig").call("apply_immediately", w)
	if _o.time != "day":
		(ranch.get_node(^"NightLights")).call("set_level", 1.0)
	var player: Node3D = ranch.get("player")
	var x := float(str(_o.at).get_slice(",", 0))
	var z := float(str(_o.at).get_slice(",", 1))
	player.global_position = Vector3(x, float((ranch.get("terrain") as Node).call("height_at", x, z)) + 0.3, z)
	await Boot.frames(self, 45)
	(player.call("get_camera_pivot") as Node3D).rotation.y = PI * 0.5 * int(_o.turn)
	await Boot.frames(self, 20)
	var env: Environment = root.get_camera_3d().environment
	if env == null:
		env = root.world_3d.environment
	for we: WorldEnvironment in root.find_children("*", "WorldEnvironment", true, false):
		env = we.environment
	await _snap("0_as_is")
	for p: StringName in [&"fog_enabled", &"volumetric_fog_enabled", &"ssao_enabled", &"ssil_enabled", &"glow_enabled", &"adjustment_enabled"]:
		if env != null and bool(env.get(p)):
			env.set(p, false)
			await _snap("1_no_%s" % p)
			env.set(p, true)
	var suns: Array = []
	for l: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false):
		if l.visible:
			suns.append(l)
	for l: DirectionalLight3D in suns:
		l.visible = false
		await _snap("2_no_light_%s" % l.name)
		l.visible = true
	var msaa := root.msaa_3d
	root.msaa_3d = Viewport.MSAA_DISABLED
	await _snap("3_no_msaa")
	root.msaa_3d = msaa
	for n: String in ["Rnl/Backdrop", "ValleyFrame", "Rnl/Ground"]:
		var b := ranch.get_node_or_null(n) as Node3D
		if b != null:
			b.visible = false
			await _snap("4_no_%s" % n.get_file())
			b.visible = true
	print("TOGGLE_DONE")
	quit()
