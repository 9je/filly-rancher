extends SceneTree
## SOMEBODY WHO WANDERS (owner 2026-12-24: "you play it like a robot and just go straight for things"): real keys and the
## real camera, never straight, through every part of the valley; and at every stop, does anything FLICKER in what she
## sees: the world held still, the lens turned four ways, and only its near distance moved by a hair, so that every pixel
## that changes is two surfaces taking turns (scenes/test/flicker_look.gd does the same for spots found by the scan).
##   -- --frames=<abs dir> --every=1.0 [--legs=town,river] [--day=2] [--still=<abs dir>] [--walk=0]    WANDER_DONE
## A line a stop: STILL <leg> <n> <way> px=<of 1280x720> at= ; what stopped her: BUMP <collider> @x,z
## With --still the pictures go there: <leg>_<n>_<way>.jpg, and _m.jpg with the flicker in magenta.
const Boot := preload("res://scenes/test/ps_boot.gd")
const LEGS := {
	"grass": [-77, 14, -70, 6, -84, 6, -92, -4],
	"eaves": [-24, 2, -21, -0.6, -16, -6, -8, 0, 0, 0, 9, 8, 3, 16, 1, 30, -4, 25],
	"home": [-77, 14, -70, 6, -84, 6, -92, -4, -80, -14, -76, -24, -88, -27, -100, -20, -104, -6, -98, 8, -106, 18, -92, 22, -78, 26, -66, 18],
	"road": [-58, 6, -50, 2, -44, 8, -36, 4, -30, -4, -24, 2, -16, -6, -8, 0],
	"town": [0, 0, 8, -8, 16, -2, 20, -14, 14, -24, 22, -26, 30, -30, 26, -40, 36, -46, 42, -54, 50, -52, 44, -40, 38, -30, 46, -22, 36, -10, 28, 2, 18, 10, 6, 14, -4, 22, 8, 32, 20, 26, 32, 34, 40, 24],
	"west": [-12, -12, -22, -18, -30, -26, -40, -20, -46, -32, -36, -44, -24, -52, -14, -44, -4, -34, 4, -46],
	"river": [58, -8, 66, -2, 74, 6, 66, 16, 78, 22, 88, 14, 96, 4, 104, -4, 112, -10, 120, -8, 112, 4, 104, 14, 116, 24, 126, 34, 118, 46],
	"lake": [58, -22, 66, -34, 76, -40, 70, -52, 84, -58, 94, -46, 90, -34, 100, -28, 110, -30, 122, -34, 116, -48, 104, -62, 92, -72],
	"north": [40, -70, 28, -80, 16, -88, 24, -100, 10, -108, -6, -100, -18, -92, -32, -100, -44, -90, -30, -78, -12, -72],
	"east": [70, -78, 82, -90, 96, -98, 108, -92, 118, -80, 104, -112, 86, -118, 68, -108],
	"everfree": [58, 34, 66, 44, 74, 54, 84, 48, 94, 50, 90, 64, 80, 72, 68, 66, 104, 72, 116, 66, 110, 84],
	"strip": [52, 60, 40, 66, 28, 60, 18, 68, 8, 60, 12, 80, 26, 88, 40, 82, 50, 92, 34, 100],
	"orchard": [-58, 34, -50, 42, -40, 38, -34, 50, -46, 58, -58, 54, -50, 72, -40, 84, -54, 92, -66, 84, -78, 74, -90, 64],
	"sunny": [-100, 44, -110, 34, -104, 26, -114, 16, -120, 4, -112, -6, -118, -20, -106, -30, -96, -42, -80, -40, -62, -36],
}
const SIZE := Vector2i(1280, 720)
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var cam: Camera3D
var rng := RandomNumberGenerator.new()
var still := ""
var _down := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var legs := PackedStringArray(LEGS.keys())
	var day := 2
	var walk := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--legs="):
			legs = a.substr(7).split(",")
		elif a.begins_with("--day="):
			day = int(a.substr(6))
		elif a.begins_with("--still="):
			still = a.substr(8)
		elif a == "--walk=0":
			walk = false
	rng.seed = 11
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	for f in ["stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cine_fluttershy", "cine_octavia", "cine_trixie", "cine_pinkiepie", "mail_met"]:
		ranch.get("_game_state").get("story").call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 1200.0 * day + 330.0)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	player = ranch.get("player")
	rig = ranch.get("camera_rig") if ranch.get("camera_rig") != null else player.get_node_or_null(^"CameraRig")
	if rig == null:
		rig = root.get_camera_3d()
		while rig != null and not rig.has_method("add_look_delta"):
			rig = rig.get_parent() as Node3D
	if rig == null:
		print("WANDER_FAIL no camera rig")
		quit(1)
		return
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	ranch.add_child(cam)
	if still != "":
		DirAccess.make_dir_recursive_absolute(still)
	else:
		(load("res://scenes/test/frames.gd") as Script).call("on", self)
	for leg in legs:
		var w: Array = LEGS[leg]
		_put(w[0], w[1])
		for i in w.size() / 2:
			var to := Vector2(w[i * 2], w[i * 2 + 1])
			if walk:
				await _go(to, leg)
			else:
				_put(to.x, to.y)
				await Boot.frames(self, 20)
			if still != "" and (i % 2 == 0 or not walk):
				await _still(leg, i)
		print("LEG %s" % leg)
	print("WANDER_DONE")
	quit()


func _put(x: float, z: float) -> void:
	player.global_position = Vector3(x, float((ranch.get("rnl_world") as Node3D).call("height_at", x, z)) + 0.4, z)
	player.velocity = Vector3.ZERO


func _key(a: StringName, on: bool) -> void:
	if on != bool(_down.get(a, false)):
		_down[a] = on
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _go(to: Vector2, leg: String) -> void:
	var t := 0.0
	var side := 1.0
	var aside := 0.0
	var stuck := 0.0
	var veer := rng.randf_range(-0.5, 0.5)
	while t < 9.0:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		var d := to - Vector2(player.global_position.x, player.global_position.z)
		if d.length() < 1.2:
			break
		veer = clampf(veer + rng.randf_range(-3.0, 3.0) * dt, -0.7, 0.7) if d.length() > 3.0 else 0.0
		aside -= dt
		var way := Vector3(d.x, 0, d.y).normalized().rotated(Vector3.UP, veer + (1.3 * side if aside > 0.0 else 0.0))
		# She looks where she goes, late.
		var yaw := atan2(-way.x, -way.z)
		rig.call("add_look_delta", -clampf(angle_difference(rig.global_rotation.y, yaw), -1.0, 1.0) * dt * 1.8, 0.0)
		var bas: Basis = player.call("_movement_basis")
		var a := atan2(way.dot(bas.x), way.dot(-bas.z))
		_key(&"move_forward", cos(a) > 0.38)
		_key(&"move_back", cos(a) < -0.38)
		_key(&"move_right", sin(a) > 0.38)
		_key(&"move_left", sin(a) < -0.38)
		var got := player.get_real_velocity()
		stuck = stuck + dt if Vector2(got.x, got.z).length() < 1.0 and t > 0.5 else 0.0
		if stuck > 0.4:
			stuck = 0.0
			side = -side
			aside = 0.9
			for i in player.get_slide_collision_count():
				var c := player.get_slide_collision(i)
				if c.get_collider() is Node and absf(c.get_normal().y) < 0.6:
					print("BUMP %s %s @%.1f,%.1f" % [leg, (c.get_collider() as Node).get_path(), c.get_position().x, c.get_position().z])
	for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
		_key(a, false)
	if t >= 9.0:
		print("GAVE_UP %s going to %.0f,%.0f from %.1f,%.1f" % [leg, to.x, to.y, player.global_position.x, player.global_position.z])
		_put(to.x, to.y)
	if still == "":
		# A look round, as one does.
		for k in 40:
			await physics_frame
			rig.call("add_look_delta", 0.012 * side, 0.0)


func _still(leg: String, i: int) -> void:
	await Boot.frames(self, 10)
	paused = true
	var lights: Array[Light3D] = []
	for n: Node in root.find_children("*", "Light3D", true, false):
		if (n as Light3D).shadow_enabled:
			lights.append(n)
			(n as Light3D).shadow_enabled = false
	var had := root.get_camera_3d()
	var mid := player.global_position + Vector3(0, 1.5, 0)
	for k in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, rig.global_rotation.y + k * PI / 2.0)
		var eye := mid - way * 4.2 + Vector3(0, 1.1, 0)
		var q := PhysicsRayQueryParameters3D.create(mid, eye, 3)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		cam.global_position = eye if hit.is_empty() else (hit.position as Vector3).lerp(mid, 0.15)
		cam.look_at(mid + way * 4.0 - Vector3(0, 0.6, 0))
		cam.fov = 60.0
		cam.current = true
		await _measure("%s_%02d_%d" % [leg, i, k])
	cam.current = false
	had.current = true
	for l in lights:
		l.shadow_enabled = true
	paused = false


func _measure(tag: String) -> void:
	var pics: Array[Image] = []
	for k in 2:
		await process_frame
	for k in 5:
		# The first two are the same: what differs there moves by itself.
		cam.near = 0.05 + 0.00037 * maxi(k - 1, 0)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		pics.append(img)
	cam.near = 0.05
	var data: Array[PackedByteArray] = []
	for p in pics:
		data.append(p.get_data())
	pics[0].save_jpg(still.path_join(tag + ".jpg"), 0.88)
	if data[2] == data[1] and data[3] == data[1] and data[4] == data[1]:
		print("STILL %s px=0" % tag)
		return
	var f := FileAccess.open(still.path_join(tag + ".raw"), FileAccess.WRITE)
	f.store_32(pics[0].get_width())
	f.store_32(pics[0].get_height())
	for d in data:
		f.store_buffer(d)
	print("STILL %s raw at=%.1f,%.1f" % [tag, player.global_position.x, player.global_position.z])
