extends "res://world/valley_place.gd"
## THE HILL. "Owl's Well That Ends Well" (mlp.fandom.com gallery, looked at 2026-12-27): the whole town comes up a hill at night with
## checked cloths to see the meteors; a blue and gold telescope on a round white top; Spike in his jeweled bow tie, asleep in the
## punch. The hill behind the station was the emptiest thing near your door, and too steep to climb: now a walk of boards goes up.
## By day the best view there is. At night the meteors, and a wish. Most of them fall. One goes up, from Sunny Acres.

const WALK := [Vector3(-55.5, 1.551, -56.6), Vector3(-65.712, 6.635, -68.365), Vector3(-54.636, 12.541, -78.496), Vector3(-51.342, 19.219, -91.476)]
const SCOPE := Vector2(-72.4, -88.3)
const CLOTH := Vector2(-69.0, -85.4)
const ACRES := Vector3(-90.0, 8.0, -6.0)
const FOV := 17.0
const TURN := 0.55
## What there is to see: where, and what you say. (By night, the second.)
const SIGHTS := [
	[Vector3(88, 23, -4), "Dash's house.", "Dash's house. No lights on.", 5.0],
	[Vector3(-90, 7, -4), "Sunny Acres. They are waving.", "Sunny Acres. Still waving.", 3.5],
	[Vector3(-26, 8, -14), "Town. All the curtains are open.", "Town. One curtain moved.", 5.0],
	[Vector3(74, 12, 56), "The Everfree.", "The Everfree. It looked back.", 6.0]]

var _tube: Node3D
var _scope: Node3D
var _cam: Camera3D
var _hole: CanvasLayer
var _look := Vector2.ZERO
var _hold := Vector3.ZERO
var _sight_t := 0.0
var _seen := -1
var _cloth: Node3D
var _next := 1.0
var _up_t := 9.0
var _wished := -1
var _ate := 0


func mid() -> Vector2:
	return Vector2(-62.0, -78.0)


func pieces() -> Array[Callable]:
	return [_walk.bind(0), _walk.bind(1), _walk.bind(2), _walk.bind(3), _glass, _picnic, _post]


func _walk(i: int) -> void:
	put(StringName("vp_walk_" + ["a", "b", "c", "d"][i]), WALK[i])


func _glass() -> void:
	_scope = put(&"vp_scope", g(SCOPE.x, SCOPE.y), 0.0)
	_tube = _scope.find_child("Tube", true, false)
	_aim(PI * 0.5, 0.0)


func _picnic() -> void:
	_cloth = put(&"vp_picnic", g(CLOTH.x, CLOTH.y) + Vector3(0, 0.03, 0), 0.4, false)
	var e := 1.2
	var up := Vector3(g(CLOTH.x - e, CLOTH.y).y - g(CLOTH.x + e, CLOTH.y).y, 2.0 * e, g(CLOTH.x, CLOTH.y - e).y - g(CLOTH.x, CLOTH.y + e).y).normalized()
	_cloth.basis = Basis(Quaternion(Vector3.UP, up)) * _cloth.basis
	_cloth.position.y += 0.05


func _post() -> void:
	put(&"vp_to_star", g(-52.6, -53.6), 2.5)


func _aim(yaw: float, pitch: float) -> void:
	_tube.rotation = Vector3(-pitch, yaw, 0)


func offer(p: Vector3) -> String:
	if busy:
		return "stop looking"
	if absf(p.y - g(SCOPE.x, SCOPE.y).y) > 3.0:
		return ""
	if Vector2(p.x - SCOPE.x, p.z - SCOPE.y).length() < 1.7:
		return "look"
	if Vector2(p.x - CLOTH.x, p.z - CLOTH.y).length() < 2.3:
		if phase == 3:
			return "make a wish" if _wished != day else ""
		return "take a cookie"
	return ""


func use() -> bool:
	if busy:
		stop()
		return true
	match offer(player.global_position):
		"look":
			_start()
		"make a wish":
			_wish()
		"take a cookie":
			snd("caves/bite_%d" % (1 + _ate % 3), player.global_position)
			say(player, ["Still warm.", "Whose are these?", "Nopony is coming back for them."][mini(_ate, 2)], 2.4)
			_ate += 1
		_:
			return false
	return true


func _wish() -> void:
	_wished = day
	keep("wish_day", day)
	for i in 5:
		_meteor(i * 0.25)
	snd("gala/grace", player.global_position)
	burst(&"star", player.global_position + Vector3(0, 1.6, 0), Color(1, 0.95, 0.75), 10, 1.6, 2.2, 1.8, 0.6)
	say(player, "You can't say it out loud.", 3.0)
	ranch.call("_pay_winnings", 15)


# --- the telescope ---

func _start() -> void:
	busy = true
	_hold = player.global_position
	var r := rig()
	var mine: Camera3D = r.call("get_camera") if r != null else null
	# (It is pointed at the town. She left it so.)
	_look = Vector2(atan2(46.0, 74.0), -0.2)
	_cam = Camera3D.new()
	_cam.fov = FOV
	if mine != null:
		_cam.near = mine.near
		_cam.far = mine.far
		_cam.attributes = mine.attributes
		_cam.environment = mine.environment
		_cam.cull_mask = mine.cull_mask
	add_child(_cam)
	_point()
	_cam.make_current()
	_hole = CanvasLayer.new()
	_hole.layer = 1
	var t := TextureRect.new()
	t.texture = _round()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hole.add_child(t)
	add_child(_hole)
	_seen = -1
	_sight_t = 0.0
	snd("caves/clack_in", player.global_position, -4.0)


static var _ring: GradientTexture2D
## What you see through: a round hole in the dark, wide enough for any screen.
static func _round() -> GradientTexture2D:
	if _ring == null:
		_ring = GradientTexture2D.new()
		_ring.width = 1024
		_ring.height = 1024
		_ring.fill = GradientTexture2D.FILL_RADIAL
		_ring.fill_from = Vector2(0.5, 0.5)
		_ring.fill_to = Vector2(0.5, 0.0)
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.40, 0.52, 0.535, 0.55])
		gr.colors = PackedColorArray([Color(0, 0, 0.05, 0), Color(0, 0, 0.05, 0), Color(0.02, 0.02, 0.08, 0.35), Color(0.02, 0.02, 0.06, 1), Color(0.02, 0.02, 0.06, 1)])
		_ring.gradient = gr
	return _ring


func _point() -> void:
	var at := _tube.global_position
	var f := Vector3(sin(_look.x) * cos(_look.y), sin(_look.y), cos(_look.x) * cos(_look.y))
	_cam.global_position = at + f * 0.95
	_cam.look_at(_cam.global_position + f)
	_aim(_look.x, _look.y)


func _turn(by: Vector2) -> void:
	_look.x = wrapf(_look.x - by.x, -PI, PI)
	_look.y = clampf(_look.y - by.y, -0.5, 1.1)


func _input(e: InputEvent) -> void:
	if busy and e is InputEventMouseMotion:
		_turn((e as InputEventMouseMotion).relative * 0.0007)


func stop() -> void:
	if not busy:
		return
	busy = false
	var r := rig()
	if r != null and _cam != null and _cam.current:
		(r.call("get_camera") as Camera3D).make_current()
	if _cam != null:
		_cam.queue_free()
	_cam = null
	if _hole != null:
		_hole.queue_free()
	_hole = null
	player.call("let_go")


func _physics_process(_d: float) -> void:
	if busy:
		if Cinematic.is_playing():
			stop()
			return
		player.call("carry_to", _hold, true)


func _process(delta: float) -> void:
	if busy:
		var s := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		if InputMap.has_action(&"look_left"):
			s += Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		_turn(s.limit_length(1.0) * TURN * delta)
		_point()
		_sight(delta)
	if phase == 3:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(0.7, 2.6)
			_meteor(0.0)
		_up_t -= delta
		if _up_t <= 0.0:
			_up_t = 26.0
			_one_goes_up()


## Held on something for a moment, you know what it is.
func _sight(delta: float) -> void:
	var f := -_cam.global_basis.z
	var on := -1
	for i in SIGHTS.size():
		var to: Vector3 = SIGHTS[i][0] - _cam.global_position
		if rad_to_deg(f.angle_to(to)) < float(SIGHTS[i][3]):
			on = i
	_sight_t = _sight_t + delta if on >= 0 and on != _seen else 0.0
	if _sight_t > 0.5:
		_seen = on
		_sight_t = 0.0
		ranch.call("_toast", SIGHTS[on][2 if phase == 3 else 1])


# --- the sky ---

static var _streak: Mesh
func _line(color: Color, long: float, wide: float) -> MeshInstance3D:
	if _streak == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# A long thin tail, crossed, its head at the origin.
		for w: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			for v: Vector3 in [w * 0.5, w * -0.5, Vector3(0, 0, 1)]:
				st.add_vertex(v)
			for v: Vector3 in [w * -0.5, w * 0.5, Vector3(0, 0, -0.06)]:
				st.add_vertex(v)
		_streak = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _streak
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.albedo_color = color
	m.material_override = mat
	m.scale = Vector3(wide, wide, long)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## They all come from the one side of the sky, as they do.
func _meteor(wait: float) -> void:
	var m := _line(Color(0.93, 0.97, 1.0), randf_range(9.0, 18.0), randf_range(0.45, 0.8))
	var a := randf_range(-0.2, 2.4)
	var from := Vector3(mid().x, 26.0, mid().y) + Vector3(sin(a) * 150.0, randf_range(60.0, 105.0), cos(a) * 150.0)
	var way := Vector3(-0.75, -0.42, 0.35).normalized()
	m.global_position = from
	m.look_at(from + way)
	m.hide()
	var tw := m.create_tween()
	tw.tween_interval(wait + 0.01)
	tw.tween_callback(m.show)
	tw.tween_property(m, "global_position", from + way * randf_range(50.0, 85.0), randf_range(0.7, 1.1))
	tw.parallel().tween_property(m, "scale", Vector3(0.05, 0.05, 3.0), 1.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)


func _one_goes_up() -> void:
	var m := _line(Color(1.0, 0.90, 0.55), 4.0, 0.28)
	m.global_position = ACRES
	m.look_at(ACRES + Vector3(-0.1, 1, 0.05), Vector3.FORWARD)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", ACRES + Vector3(-9, 120, 5), 7.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# (Small in the glass, and a bare streak read as a splinter: it sheds sparks.)
	var sparks := m.create_tween().set_loops(26)
	sparks.tween_callback(func() -> void: burst(&"star", m.global_position, Color(1.0, 0.86, 0.45), 3, 0.7, 0.4, 1.3, 1.1))
	sparks.tween_interval(0.26)
	tw.tween_callback(m.queue_free)
