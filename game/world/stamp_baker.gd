extends Node
## THE PICTURES ON DERPY'S LETTERS (world/mail_paper.gd), 2026-12-24. Each is of the pony herself: her
## own body (a named pony's model, or the look the save kept), stood in a small studio of her own and
## taken once. As she was, each has her own face and her own way to stand; on a thank-you every one of
## them has the same smile, dead ahead, in front of the same sun.
##
## NOTHING OF IT STOPS THE GAME: one at a time and spread over many frames. Her body is put together on
## other threads (PonyVisuals.order), and the letter round her picture is drawn on a worker. The
## studio is gone again when there is nothing left to take.

const Paper := "res://world/mail_paper.gd"
const DonorTableScript := preload("res://systems/donor_table.gd")
const SIZE := Vector2i(512, 568)
## Between two of them, seconds.
const REST := 0.25
## For her hair to hang and her face to land.
const SETTLE := 0.45
## [face, yaw, tilt of the picture] for a named pony, else one of the row by her colors.
const POSES := {
	"fluttershy": [&"shy", -28.0, 3.0], "rainbowdash": [&"cocky", 26.0, -4.0], "pinkiepie": [&"laugh", 16.0, 5.0], "rarity": [&"coy", -30.0, 2.0],
	"applejack": [&"happy", 24.0, -2.0], "twilight": [&"happy", -20.0, 0.0], "trixie": [&"smug", 28.0, 3.0], "octavia": [&"deadpan_warm", -30.0, 0.0],
	"maudpie": [&"neutral", 14.0, 0.0], "berrypunch": [&"happy", -18.0, 6.0], "lyra": [&"grin", 20.0, -5.0], "derpyhooves": [&"grin", 14.0, 4.0],
	"limestonepie": [&"angry", -20.0, 0.0], "marblepie": [&"shy", 28.0, 2.0], "spitfire": [&"determined", 24.0, 0.0], "lightningdust": [&"cocky", -24.0, 3.0]}
const MOODS: Array = [[&"happy", -26.0, 2.0], [&"coy", 27.0, -3.0], [&"grin", 17.0, 4.0], [&"shy", -30.0, 0.0], [&"neutral", 22.0, 2.0], [&"smug", -18.0, -4.0]]
const THANKS: Array = [&"grin", 0.0, 0.0]
## Behind her: the one furthest from her own colors.
const BACKS: Array[Color] = [Color("8fcdf0"), Color("9fdcb8"), Color("f7b99a"), Color("c3aef0"), Color("f5a9c4"), Color("f4d583")]

static var _shared: Node
static var _sheets: Array = [null, null]

## Main-thread milliseconds of each step of the last picture, for the probes.
var cost := {}
var _queue: Array = []
var _busy := false
var _task := -1
var _studio: SubViewport
var _camera: Camera3D
var _back: MeshInstance3D
var _key: DirectionalLight3D
var _sun: ImageTexture


static func ask(colors: Array, thanks: bool, who: Dictionary, m: StandardMaterial3D) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if _shared == null or not is_instance_valid(_shared):
		_shared = new()
		_shared.name = "StampBaker"
		_shared.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_shared)
	var job: Array = [colors, thanks, who, m]
	_shared.get("_queue").append(job)
	_shared.call("_blank_for", job)
	_shared.call_deferred("_pump")


static func idle() -> bool:
	return _shared == null or not is_instance_valid(_shared) or not bool(_shared.get("_busy")) and (_shared.get("_queue") as Array).is_empty()


static func pose_of(colors: Array, who: Dictionary, thanks: bool) -> Array:
	if thanks:
		return THANKS
	return POSES.get(who.get("id", ""), MOODS[absi(hash("%s %s" % colors)) % MOODS.size()])


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _pump() -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	while not _queue.is_empty():
		# The sheets first: from then on every letter waiting has its heart or its sun.
		for k in 2:
			if _sheets[k] == null and _queue.any(func(j: Array) -> bool: return int(j[1]) == k):
				await _draw_sheet(k == 1)
				for j: Array in _queue:
					_blank_for(j)
		var job: Array = _queue.pop_front()
		if DisplayServer.get_name() != "headless":
			await _take(job)
			await get_tree().create_timer(REST, true, false, true).timeout
	if _studio != null:
		_studio.queue_free()
		_studio = null
	_busy = false


## A letter with nopony on it yet.
func _blank_for(job: Array) -> void:
	var on: Variant = _sheets[int(job[1])]
	if on != null:
		(job[3] as StandardMaterial3D).albedo_texture = on[1]


func _work(f: Callable) -> void:
	_task = WorkerThreadPool.add_task(f, false, "Letter")
	while not WorkerThreadPool.is_task_completed(_task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _draw_sheet(thanks: bool) -> void:
	var p: GDScript = load(Paper)
	var got: Array = [null, null]
	await _work(func() -> void:
		got[0] = p.call("sheet", thanks)
		got[1] = p.call("compose", got[0], null))
	_sheets[int(thanks)] = [got[0], ImageTexture.create_from_image(got[1])]


func _lap(what: String, t: int) -> void:
	cost[what] = (Time.get_ticks_usec() - t) / 1000.0


func _take(job: Array) -> void:
	var colors: Array = job[0]
	var thanks: bool = job[1]
	var who: Dictionary = job[2]
	cost = {}
	var began := Time.get_ticks_msec()
	var t := Time.get_ticks_usec()
	var named: bool = who.has("id")
	var look: PonyLook = null
	var data: PonyData = null
	if named:
		data = load("res://data/ponies/%s.tres" % who.id) as PonyData
	else:
		look = PonyLook.from_stock(who.look)
		data = PonyData.new()
		data.id = &"on_a_letter"
		data.model_path = DonorTableScript.model_path(look.donor)
	if data == null or not ResourceLoader.exists(data.model_path):
		return
	if named or look.parts.is_empty():
		PonyVisuals.order(data)
	_lap("order", t)
	while not PonyVisuals.ordered_ready(data):
		await get_tree().process_frame
	t = Time.get_ticks_usec()
	var body := PonyVisuals.build(data, "", look.parts if look != null else {})
	_lap("build", t)
	if body == null:
		return
	await get_tree().process_frame
	t = Time.get_ticks_usec()
	ToonStyler.style(body, &"pony", {})
	ToonStyler.cross_eyes(body, StringName(who.get("id", "")))
	_lap("style", t)
	if look != null:
		await get_tree().process_frame
		t = Time.get_ticks_usec()
		PonyPaint.apply(body, look)
		body.scale = PonyPaint.body_shape(look)
		_lap("paint", t)
	await get_tree().process_frame
	t = Time.get_ticks_usec()
	_open_studio()
	var pose := pose_of(colors, who, thanks)
	_hang(colors, thanks)
	var she := StageActor.new()
	she.body = body
	she.add_child(body)
	for f in body.find_children("Face", "SkeletonModifier3D", true, false):
		f.set("blink_interval", Vector2(90, 91))
	_studio.add_child(she)
	var a := body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if a != null and a.has_animation(&"idle"):
		a.play(&"idle")
		a.seek(0.4, true)
		a.speed_scale = 0.0
	she.acting = PonyActing.attach(body)
	she.acting.blinks = false
	she.express(pose[0], 0.0)
	_lap("stand", t)
	await get_tree().create_timer(SETTLE, true, false, true).timeout
	_frame(she, pose)
	# Drawn once. The frame after that it is copied.
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _copy()
	t = Time.get_ticks_usec()
	she.queue_free()
	_lap("away", t)
	if img == null or img.is_empty():
		return
	var p: GDScript = load(Paper)
	var got: Array = [null]
	var on: Image = _sheets[int(thanks)][0]
	await _work(func() -> void: got[0] = p.call("compose", on, img))
	t = Time.get_ticks_usec()
	(job[3] as StandardMaterial3D).albedo_texture = ImageTexture.create_from_image(got[0])
	_lap("upload", t)
	p.call("landed", colors, thanks)
	cost["all_took"] = float(Time.get_ticks_msec() - began)


## What the studio has just drawn, the way the menus' portraits are read (ui/portrait_baker.gd). An
## asynchronous copy off the card cost less, but nothing shipped had ever used one, and a run with it
## aborted once without a word (2026-12-24): a frame of waiting is cheaper than a crash.
func _copy() -> Image:
	var t := Time.get_ticks_usec()
	var img := _studio.get_texture().get_image()
	_lap("copy", t)
	return img


func _open_studio() -> void:
	if _studio != null:
		return
	_studio = SubViewport.new()
	_studio.size = SIZE
	_studio.own_world_3d = true
	# As the menus' portraits are taken (ui/portrait_baker.gd): nothing new for the card to learn.
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	_camera = Camera3D.new()
	_camera.fov = 22.0
	_studio.add_child(_camera)
	_camera.current = true
	_back = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(9.0, 9.0)
	_back.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# As bright as paper after the lens has had its say.
	m.albedo_color = Color(1.4, 1.4, 1.4)
	_back.material_override = m
	_studio.add_child(_back)
	_key = DirectionalLight3D.new()
	_key.light_energy = 0.85
	_studio.add_child(_key)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = PortraitBaker.STUDIO_FILL
	e.ambient_light_energy = 0.44
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	e.tonemap_exposure = 0.76
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.25
	env.environment = e
	_studio.add_child(env)


func _hang(colors: Array, thanks: bool) -> void:
	var m := _back.material_override as StandardMaterial3D
	if thanks:
		if _sun == null:
			var s := "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'><rect width='256' height='256' fill='#ffc93a'/>"
			for i in 14:
				var a := TAU * i / 14.0
				var b := a + TAU / 28.0
				s += "<path d='M128 128 L%f %f L%f %f Z' fill='#ffe488'/>" % [128 + 190 * cos(a), 128 + 190 * sin(a), 128 + 190 * cos(b), 128 + 190 * sin(b)]
			var img := Image.new()
			img.load_svg_from_string(s + "</svg>", 2.0)
			_sun = ImageTexture.create_from_image(img)
		m.albedo_texture = _sun
		return
	var c := back_of(colors)
	var g := Gradient.new()
	g.set_color(0, c.lerp(Color.WHITE, 0.45))
	g.set_color(1, c)
	var g2 := GradientTexture2D.new()
	g2.gradient = g
	g2.width = 128
	g2.height = 128
	g2.fill = GradientTexture2D.FILL_RADIAL
	g2.fill_from = Vector2(0.5, 0.5)
	g2.fill_to = Vector2(0.5, 0.72)
	m.albedo_texture = g2


static func back_of(colors: Array) -> Color:
	var best := BACKS[0]
	var far := -1.0
	for c in BACKS:
		var d := INF
		for h: Variant in colors:
			var o := Color.html(str(h))
			d = minf(d, Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length())
		if d > far:
			far = d
			best = c
	return best


## Which way her head is turned: across from one eye to the other.
static func ahead_of(she: StageActor) -> Vector3:
	var sk := she.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for pair: Array in [["LeftEye", "RightEye"], ["CON_UpperEyelid.L", "CON_UpperEyelid.R"]]:
		var l := sk.find_bone(pair[0])
		var r := sk.find_bone(pair[1])
		if l >= 0 and r >= 0:
			var across := sk.global_transform.basis * (sk.get_bone_global_pose(r).origin - sk.get_bone_global_pose(l).origin)
			var way := (across * Vector3(1, 0, 1)).cross(Vector3.UP).normalized()
			way = way if way.z < 0.0 else -way
			if way.z < -0.7:
				return way
	return Vector3.FORWARD


## Her head and her neck, whatever her size, and the light over your shoulder.
func _frame(she: StageActor, pose: Array) -> void:
	var p := she.face_point()
	var k := maxf(p.y, 0.4)
	var way := (ahead_of(she) + Vector3(0, 0.05, 0)).normalized().rotated(Vector3.UP, deg_to_rad(pose[1]))
	var at := p + Vector3(0, 0.055 * k, 0.1 * k)
	_camera.look_at_from_position(at + way * k * 2.35, at, Vector3.UP.rotated(way, deg_to_rad(pose[2])))
	_back.look_at_from_position(at - way * 3.0, at - way * 6.0, Vector3.UP)
	_key.look_at_from_position(Vector3.ZERO, -(way.rotated(Vector3.UP, 0.4) + Vector3(0, 0.55, 0)))
