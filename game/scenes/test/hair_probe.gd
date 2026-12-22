extends SceneTree
## HAIR ON EVERY KIND OF BODY (N2): each named donor's mane and tail on an earth pony, a
## unicorn and a pegasus, front three-quarter, side and back, standing and at the gallop (she
## and the camera really travel, so the springs and the run's tail carriage move as in play). One sheet a donor:
## a row a body, idle left, gallop right.
##   gpu_run.sh hair <out>/hair_<last id>.png -s res://scenes/test/hair_probe.gd -- --out=<abs dir>
##       [--ids=rarity,twilight] [--far=1 her head close up, from her other side and from behind] [--top=1 her crown] [--hat=1]
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const PonyLookScript := preload("res://systems/pony_look.gd")
const PonyRigScript := preload("res://scripts/pony_rig.gd")
const TailCarryScript := preload("res://actors/pony/tail_carry.gd")
const BODIES := {&"earth": &"bonbon", &"unicorn": &"pokeypierce", &"pegasus": &"derpyhooves"}
const SPEED := 5.2
const TILE := 420
var out := ""
var hat := false
var target := Vector3(0, 1.08, 0.28)
var dist := 5.7
var ids: PackedStringArray = ["applebloom", "scootaloo", "sweetiebelle", "kerfuffle", "twilight",
	"rainbowdash", "fluttershy", "rarity", "applejack"]
var views: Array[Vector3] = [Vector3(0.75, 0.2, -1.0), Vector3(1.0, 0.08, 0.0), Vector3(0.25, 0.25, 1.0)]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--ids="):
			ids = a.substr(6).split(",")
		elif a == "--hat=1":
			hat = true
		elif a == "--top=1":
			views = [Vector3(0.0, 1.0, 0.25), Vector3(-0.7, 0.8, 1.0), Vector3(0.7, 0.8, 1.0)]
			target = Vector3(0, 1.6, -0.35)
			dist = 3.2
		elif a == "--far=1":
			views = [Vector3(-0.75, 0.2, -1.0), Vector3(-1.0, 0.08, 0.0), Vector3(0.0, 0.7, 1.0)]
			target = Vector3(0, 1.45, -0.35)
			dist = 3.6
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(900, 900)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.72, 0.82, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.35
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	sun.light_energy = 0.55
	root.add_child(sun)
	var reg := preload("res://systems/pony_registry.gd").new()
	reg.load_all("res://data/ponies")
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.make_current()
	for id in ids:
		var sheet := Image.create(TILE * 6, TILE * BODIES.size(), false, Image.FORMAT_RGB8)
		var row := 0
		for race: StringName in BODIES:
			var body: Node3D = PonyVisualsScript.build(reg.by_id(preload("res://systems/stock_palette.gd").IDS[0]),
				DonorTable.model_path(BODIES[race]), {&"mane": StringName(id), &"tail": StringName(id)})
			root.add_child(body)
			var worn := preload("res://systems/part_graft.gd").parts_of(body, &"mane")
			if worn.is_empty() or not worn[0].has_meta(&"grafted_from"):
				print("HAIR_MISSING ", id)
				quit(1)
				return
			var look := PonyLookScript.new()
			look.donor = BODIES[race]
			look.race = race
			look.coat = Color(0.95, 0.88, 0.72)
			look.mane = Color(0.35, 0.25, 0.6)
			look.mane2 = Color(0.95, 0.5, 0.7)
			look.tail = Color(0.35, 0.25, 0.6)
			look.accessory = 0 if hat else -1
			PonyPaintScript.apply(body, look)
			var tail: SkeletonModifier3D = TailCarryScript.attach(body)
			var anim := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
			for pose in 2:
				anim.play("gallop" if pose == 1 else "idle")
				var sim := PonyRigScript.hair_simulator(body)
				var speed: float = SPEED if pose == 1 else 0.0
				if sim != null:
					sim.influence = PonyRigScript.influence_for_speed(speed)
				tail.carry = float(pose)
				for f in 50:
					body.position.z -= speed / 60.0
					tail.phase = anim.current_animation_position / anim.current_animation_length
					await process_frame
				for v in views.size():
					for f in 7:
						body.position.z -= speed / 60.0
						tail.phase = anim.current_animation_position / anim.current_animation_length
						var at := body.position + target
						cam.position = at + views[v].normalized() * dist
						cam.look_at(at)
						await process_frame
					var img := root.get_texture().get_image()
					img.convert(Image.FORMAT_RGB8)
					var side := mini(img.get_width(), img.get_height())
					img = img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
					img.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(img, Rect2i(0, 0, TILE, TILE), Vector2i((pose * 3 + v) * TILE, row * TILE))
			body.free()
			row += 1
		sheet.save_png(out.path_join("hair_%s.png" % id))
		print("HAIR_SHEET ", id)
	print("HAIRPROBE_DONE")
	quit(0)
