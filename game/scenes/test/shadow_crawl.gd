extends SceneTree
## DO SHADOW EDGES CRAWL while the sun moves: a still lens, a still world, and the sun turned as the clock turns it
## (0.15 degrees a second), for two seconds of frames. A pixel that changes and changes back is a crawl; one
## that changes once is only the shadow moving on. CRAWL <view> <how> back=<pixels of 960x540> once=<pixels>
## Or with other pictures: world_look.gd, "crawl". Needs the GPU. SHADOW_CRAWL_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const RATE := 0.15 / 60.0
const FRAMES := 120
const VIEWS := [["square", Vector3(6, 4.2, 14), Vector3(-6, 1.5, -4)], ["orchard", Vector3(-60, 6, 56), Vector3(-80, 3, 46)]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch := await Boot.boot(self) as Node
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", 1, 0)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	(ranch.get("player") as Node3D).visible = false
	await Boot.frames(self, 30)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	ranch.add_child(cam)
	await measure(self, ranch, cam)
	print("SHADOW_CRAWL_DONE")
	quit()


## Leaves the sun where it was, and the world running.
static func measure(tree: SceneTree, ranch: Node, cam: Camera3D) -> void:
	var sun := ranch.get_node("Sun") as DirectionalLight3D
	tree.paused = true
	Engine.time_scale = 0.0
	var start := sun.rotation_degrees
	for v: Array in VIEWS:
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.current = true
		for step: float in [0.0, 0.1, 3.0]:
			var last := PackedByteArray()
			var turns := PackedByteArray()
			turns.resize(960 * 540)
			for f in FRAMES:
				var a := RATE * f if step >= 0.0 else 0.0
				if step == 3.0:
					# One jump half way: if that does not show, this is not looking at the sun's shadows.
					a = 3.0 if f > FRAMES / 2 else 0.0
				elif step > 0.0:
					a = snappedf(a, step)
				sun.rotation_degrees = start + Vector3(a, a * 0.8, 0)
				await tree.process_frame
				if f % 3 != 0:
					continue
				await RenderingServer.frame_post_draw
				var img := tree.root.get_texture().get_image()
				img.resize(960, 540, Image.INTERPOLATE_NEAREST)
				img.convert(Image.FORMAT_L8)
				var now := img.get_data()
				if not last.is_empty() and now != last:
					for q in now.size():
						if absi(now[q] - last[q]) > 14:
							turns[q] = mini(turns[q] + 1, 250)
				last = now
			var once := 0
			var back := 0
			for t in turns:
				once += int(t == 1)
				back += int(t > 1)
			print("CRAWL %s %s back=%d once=%d" % [v[0], "still" if step < 0.0 else "live" if step == 0.0 else "jump" if step == 3.0 else "step %.2f" % step, back, once])
	sun.rotation_degrees = start
	tree.paused = false
	Engine.time_scale = 1.0
