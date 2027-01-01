extends SceneTree
## TWO THINGS TO LOOK AT, in stills on the real ranch (2026-12-31): heads that come round to somebody (pony_face.gd; a red ball stands
## where each of them is told to look), and four ponies following you by the pens, walked on the real keys: on the way, and after you have stopped.
##   -- --out=<abs dir>      PIC <n> <what>   HEADS_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Real := preload("res://test_input/real_input.gd")
const HEADS := ["applejack", "octavia", "twilight", "fluttershy", "derpyhooves"]
const SIDES := [-50.0, -25.0, 0.0, 25.0, 50.0]
const LINE := ["lyra", "applejack", "octavia", "derpyhooves"]
var ranch: Node
var out := ""
var _shot := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


## One still by a lens of its own, which is taken away again: the walking goes by the player's.
func _picture(what: String, from: Vector3, at: Vector3) -> void:
	var was := root.get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 45.0
	ranch.add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 3:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, _shot], 0.9)
	print("PIC %d %s" % [_shot, what])
	_shot += 1
	was.make_current()
	cam.queue_free()


func _say(player: Node3D, line: Object) -> void:
	for b: Node3D in line.call("bodies"):
		print("  LINE %s %.2f m from you, pace %.2f, at %s" % [b.get("character_id") if b.get("character_id") != null else b.name,
			b.global_position.distance_to(player.global_position), Vector2(b.get("velocity").x, b.get("velocity").z).length(), b.global_position.snappedf(0.01)])


func _run() -> void:
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	await _ticks(60)
	var home := player.global_position
	# Heads.
	var folk: Array[Node] = []
	for i in HEADS.size():
		var b: Node3D = PonyVisuals.build(load("res://data/ponies/%s.tres" % HEADS[i]))
		ranch.add_child(b)
		b.global_position = home + Vector3((i - 2) * 1.7, 0, -6)
		b.rotation.y = PI # (Her nose to +Z, where the lens is.)
		var sk := b.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var a := deg_to_rad(SIDES[i])
		var to: Vector3 = sk.global_transform.orthonormalized() * Vector3(sin(a) * 1.6, 1.1, cos(a) * 1.6)
		var ball := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.07
		m.height = 0.14
		ball.mesh = m
		var red := StandardMaterial3D.new()
		red.albedo_color = Color.RED
		ball.material_override = red
		ranch.add_child(ball)
		ball.global_position = to
		for f in b.find_children("*", "PonyFace", true, false):
			(f as PonyFace).look_target = to
			(f as PonyFace).look_weight = 1.0
			print("HEAD %s told %+.0f" % [HEADS[i], SIDES[i]])
		folk.append_array([b, ball])
	await _ticks(90)
	await _picture("heads, each at her red ball", home + Vector3(0, 2.4, 2.2), home + Vector3(0, 0.8, -6))
	await _picture("heads from above", home + Vector3(0, 7.5, -1.5), home + Vector3(0, 0.6, -5.6))
	for n in folk:
		n.queue_free()
	# The line. (It is one only near the pen yard: anywhere else they wait there for you, follower_line.gd.)
	var line: Object = ranch.get("follower_line")
	var yard: Vector3 = line.get("home_at")
	var to_yard := Vector3(yard.x - home.x, 0, yard.z - home.z).normalized()
	ranch.call("_place_player", yard - to_yard * 13.0, atan2(-to_yard.x, -to_yard.z))
	await _ticks(30)
	home = player.global_position
	var bag: Object = player.call("get_magic_beam").call("get_storage")
	for id: String in LINE:
		bag.call("set_capacity", LINE.size())
		print("STORED %s %s" % [id, bag.call("store", PonyInstance.create(StringName(id)))])
	line.call("sync")
	await _ticks(300)
	print("BEFORE THE WALK")
	_say(player, line)
	Real.press(&"move_forward")
	await _ticks(150)
	var at := player.global_position
	var fwd := (at - home).normalized()
	var side := fwd.cross(Vector3.UP)
	print("WALKED %.1f m" % at.distance_to(home))
	_say(player, line)
	await _picture("the line on the way", at - fwd * 4.0 + side * 9.0 + Vector3.UP * 3.0, at - fwd * 4.0 + Vector3.UP * 0.6)
	Real.release(&"move_forward")
	await _ticks(180)
	at = player.global_position
	_say(player, line)
	await _picture("stopped: behind you", at - fwd * 3.0 + side * 7.0 + Vector3.UP * 3.5, at - fwd * 2.0 + Vector3.UP * 0.6)
	await _picture("stopped: from before you", at + fwd * 6.0 + Vector3.UP * 3.0, at - fwd * 2.0 + Vector3.UP * 0.6)
	print("HEADS_DONE")
	quit()
