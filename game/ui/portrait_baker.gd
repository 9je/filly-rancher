class_name PortraitBaker
extends Node
## HER FACE, NOT A COLOUR SQUARE (P8 S5/S8; docs/aaa-review-2026-11-08.md 2.6 and 2.10; owner
## playtest 2026-11-08 items 61 and 69: "colour-square portraits", "icons are generic shapes,
## not faces"). Bakes a head-and-shoulders picture of a pony from her own body, once, into a
## plain texture any menu can draw: the race form guide's runners, the Depot's rows.
##
## One baker for the whole game (`shared(tree)`), one small SubViewport, one pony at a time:
## a request copies her visuals onto the stage (sharing every mesh and material, as the catch
## card's portrait does), waits two drawn frames, reads the picture back and caches it by
## `key`. A request already cached answers at once; `baked` fires when a new one lands, so a
## menu can redraw.

signal baked(key: String)

const SIZE := Vector2i(512, 512)
## The square kept from that shot, and how much of her (from the top of her mane) fills it.
const FACE_PX := 288
const FACE_SHARE := 0.62
const STUDIO_FILL := Color(0.92, 0.90, 1.0)

static var _shared: PortraitBaker

var _cache := {}
var _queue: Array = []
var _busy := false
var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D


static func shared(tree: SceneTree) -> PortraitBaker:
	if _shared == null or not is_instance_valid(_shared):
		_shared = PortraitBaker.new()
		_shared.name = "PortraitBaker"
		tree.root.add_child.call_deferred(_shared)
	return _shared


## Her picture if it is baked, else null (and a bake is queued from `body`, her live body).
func portrait(key: String, body: Node3D) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	if body != null and is_instance_valid(body) and not _queued(key):
		_queue.append([key, body])
		_pump.call_deferred()
	return null


func has_portrait(key: String) -> bool:
	return _cache.has(key)


func _queued(key: String) -> bool:
	for q: Array in _queue:
		if q[0] == key:
			return true
	return false


func _pump() -> void:
	if _busy or _queue.is_empty() or not is_inside_tree():
		return
	_busy = true
	while not _queue.is_empty():
		var job: Array = _queue.pop_front()
		var key: String = job[0]
		var body: Node3D = job[1]
		if not is_instance_valid(body) or _cache.has(key):
			continue
		if not _pose(body):
			continue
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := _viewport.get_texture().get_image()
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_clear_stage()
		if img != null and not img.is_empty():
			# (Her face is looked for and cut out by a worker: 20 ms a portrait, a dozen of them when a list opens.)
			var out := {}
			if DisplayServer.get_name() == "headless":
				_cut(img, out)
			else:
				var task := WorkerThreadPool.add_task(_cut.bind(img, out), false, "Portrait")
				while not WorkerThreadPool.is_task_completed(task):
					await get_tree().process_frame
				WorkerThreadPool.wait_for_task_completion(task)
			_cache[key] = ImageTexture.create_from_image(out["face"])
			baked.emit(key)
	_busy = false


## WORKER THREAD. (One at a time.)
static func _cut(img: Image, out: Dictionary) -> void:
	out["face"] = on_her_face(img)


func _pose(body: Node3D) -> bool:
	_ensure_viewport()
	_clear_stage()
	# A pony keeps her body under `visuals`; an Attendant (the casino's staff) keeps it as her
	# own first child.
	var vis := body.get("visuals") as Node3D
	if vis == null:
		vis = body
	var source: Node3D = vis.get_child(0) as Node3D if vis.get_child_count() > 0 else null
	if source == null:
		return false
	var copy := source.duplicate(0) as Node3D
	if copy == null:
		return false
	copy.transform = Transform3D(Basis.from_scale(vis.scale if vis != body else source.scale), Vector3.ZERO)
	_stage.add_child(copy)
	for sk in copy.find_children("*", "Skeleton3D", true, false):
		(sk as Skeleton3D).reset_bone_poses()
	var anim := copy.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if anim != null and anim.has_animation(&"idle"):
		anim.play(&"idle")
		anim.seek(0.4, true)
	_frame(copy)
	return true


## `img` cut to a square on her head: from just above her mane, FACE_SHARE of her height across,
## centred on what is drawn there rather than on her box.
static func on_her_face(img: Image) -> Image:
	var used := img.get_used_rect()
	if used.size.x < 8 or used.size.y < 8:
		return img
	var side := int(used.size.y * FACE_SHARE)
	var sum := 0.0
	var n := 0
	var rows := int(used.size.y * 0.42)
	for y in range(used.position.y, used.position.y + rows, 3):
		for x in range(used.position.x, used.position.x + used.size.x, 3):
			if img.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	var mid := int(sum / n) if n > 0 else used.get_center().x
	var at := Vector2i(mid - side / 2, used.position.y - int(side * 0.05))
	var out := Image.create_empty(side, side, false, img.get_format())
	var from := Rect2i(at, Vector2i(side, side)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	out.blit_rect(img, from, from.position - at)
	out.resize(FACE_PX, FACE_PX, Image.INTERPOLATE_LANCZOS)
	out.convert(Image.FORMAT_RGBA8)
	# Her chest ends on the plate's own curve; ears and hats may stand over the top of it.
	var whole := Rect2i(0, 0, FACE_PX, FACE_PX)
	var cut := Image.create_empty(FACE_PX, FACE_PX, false, Image.FORMAT_RGBA8)
	cut.blit_rect_mask(out, _plate_mask(), whole, Vector2i.ZERO)
	return cut


static var _mask: Image


## Opaque everywhere but outside the circle in the lower half. Made once.
static func _plate_mask() -> Image:
	if _mask != null:
		return _mask
	_mask = Image.create_empty(FACE_PX, FACE_PX, false, Image.FORMAT_RGBA8)
	_mask.fill_rect(Rect2i(0, 0, FACE_PX, FACE_PX / 2), Color.WHITE)
	var r := FACE_PX * 0.5
	for y in range(FACE_PX / 2, FACE_PX):
		var half := int(sqrt(maxf(0.0, r * r - (y + 0.5 - r) * (y + 0.5 - r))))
		_mask.fill_rect(Rect2i(int(r) - half, y, half * 2, 1), Color.WHITE)
	return _mask


func _ensure_viewport() -> void:
	if _viewport != null:
		return
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.current = true
	_viewport.add_child(_camera)
	# The studio the review asks for (2.2): a warm key, and a cool even fill from the ambient.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, 150.0, 0.0)
	key.light_energy = 0.85
	_viewport.add_child(key)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = STUDIO_FILL
	e.ambient_light_energy = 0.32
	# THE WORLD'S OWN TONEMAP (P9, playtest 2026-11-10 item 49: "Scootaloo's portrait has the
	# wrong colours"). Linear at this light washed her orange coat to pale yellow, so on the
	# race guide she read as Fluttershy; ranch.tscn's filmic curve keeps the coat she has in
	# the field.
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	# THE FIELD'S OWN EXPOSURE AND GRADE (P9 item 49, review of round 1: Scootaloo still pale
	# yellow with a pink mane, Derpy near white). The studio's key 0.95 over a 0.5 near-white
	# ambient at exposure 0.95 burned saturated coats toward white; the ranch is 0.8 exposure,
	# 0.32 ambient, a little contrast and saturation (ranch.tscn), so the face on the card is
	# the pony in the field.
	e.tonemap_exposure = 0.72
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.3
	env.environment = e
	_viewport.add_child(env)


## Her head and withers, three-quarter on: the top front of her bounds (the models face -Z).
func _frame(model: Node3D) -> void:
	var box := AABB()
	var first := true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var b: AABB = model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.5, 0.0, -0.8), Vector3(1.0, 2.0, 1.6))
	var height := box.size.y
	var head := Vector3(box.get_center().x, box.position.y + height * 0.66,
		box.position.z + box.size.z * 0.16)
	# Head and withers fill the plate; 1.55 framed her whole, a figure in a coin.
	# Wide: on_her_face() finds her in the shot (2026-12-22: a long mane or tail pulled the box
	# over and cut Fluttershy's face at the plate's edge).
	var dist := height * 2.3
	_camera.look_at_from_position(head + Vector3(dist * 0.5, height * 0.06, -dist * 0.86),
		head, Vector3.UP)


func _clear_stage() -> void:
	if _stage == null:
		return
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()
