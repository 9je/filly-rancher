extends Node3D
## THE SITTING (world/gala_story.gd, the third evening). They are painting Lady Lampshade. You sit on a stool with
## a lampshade on your head and it wants to come off: left and right hold it. The court goes by, and everything
## the court does shakes it; you see each of them draw breath for it first. If it falls, it goes back on and he
## takes that corner of you again.
##
## Then it is hung. It is a row: the ones before you are gray, and the last of those is Moondancer. After yours
## there is a hook. Flag gala_sat.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const LONG := 34.0
## A fall costs the third you were in.
const PART := LONG / 3.0
const OFF := 0.62
## When, who, which way it pushes: a bow, a laugh, a lean.
const GUSTS := [[4.0, "down", 1.0], [8.0, "laugh", -1.0], [12.6, "left", -1.0], [15.8, "right", 1.0], [19.6, "laugh", 1.0],
	[23.2, "down", -1.0], [25.4, "up", 1.0], [28.6, "laugh", -1.0], [31.0, "down", 1.0]]
const WARN := 0.8
const SEAT := Vector2(0.0, 9.0)

signal over
var story: Node3D
var player: CharacterBody3D
var place: Node3D
var t := 0.0
var lean := 0.0
var speed := 0.0
var falls := 0
var _set: Node3D
var _done: Array[int] = []
var _warned: Array[int] = []
var _shade: Node3D
var _basis := Basis.IDENTITY
var _wait := 0.0
var _faces: Array[SubViewport] = []


func setup(story_: Node3D, player_: CharacterBody3D) -> void:
	name = "Sitting"
	story = story_
	player = player_
	place = story.get("place")


## One step of it: how far over it is and how fast it goes, with `push` -1 to 1 from you.
static func step(lean_: float, speed_: float, push: float, delta: float) -> Vector2:
	var a := lean_ * 3.4 + push * 3.0 - speed_ * 1.5
	speed_ += a * delta
	return Vector2(lean_ + speed_ * delta, speed_)


func play() -> void:
	var guide := story.get("guide") as StageActor
	var prince := story.get("prince") as StageActor
	var lay := func() -> void:
		place.call("go", &"hall")
		_lay()
	await story.call("film", [
		{"time": 4.6, "setup": func() -> Dictionary:
			lay.call()
			return {"from": place.call("at", 4.6, SEAT.y + 7.6, 2.8), "to": place.call("at", 3.8, SEAT.y + 6.8, 2.5), "look": place.call("at", 0.0, SEAT.y, 1.5), "fov": 50.0}, "call": func() -> void:
				story.call("say", prince, "paint", "We're having you painted. Hold still.")},
		story.call("face_shot", guide, 0.5, 2.0, 3.4, func() -> void:
			guide.express(&"worried", 0.0)
			story.call("say", guide, "still", "Darling. The HAT." if guide.id == &"rarity" else "Mind the hat!")),
	], true)
	if _set == null:
		lay.call()
	story.call("_hold_you", true)
	story.call("your_clip", &"sit")
	story.call("_lens", place.call("at", 1.5, SEAT.y + 4.6, 1.9), place.call("at", 0.15, SEAT.y, 1.55), 44.0)
	story.call("hint", "Left and right: keep it on")
	t = 0.0
	falls = 0
	_start(0.0)
	story.set("mode", "sit")
	story.set("_busy", false)
	await over
	story.set("_busy", true)
	story.call("_hold_you", false)
	await _hung()
	_clear()
	story.call("set_flag", "gala_sat")
	place.call("go", &"hall")
	story.call("_you", 1.0, 6.4, 0.0, 12.0)
	story.call("_put", guide, -1.0, 9.0, 1.0, 6.4)


func _lay() -> void:
	_clear()
	story.call("_nopony")
	_set = Node3D.new()
	add_child(_set)
	var stool := GameProps.make(&"ga_stool")
	_set.add_child(stool)
	stool.global_position = place.call("at", SEAT.x, SEAT.y)
	var easel := GameProps.make(&"ga_easel")
	_set.add_child(easel)
	easel.global_position = place.call("at", -1.9, SEAT.y + 2.6)
	easel.rotation.y = PI - 0.62
	var sheet := GameProps.make(&"ga_frame")
	easel.add_child(sheet)
	sheet.position = Vector3(0, 1.72, -0.10)
	sheet.scale = Vector3.ONE * 0.78
	sheet.rotation = Vector3(0, PI, 0)
	story.call("_you", SEAT.x, SEAT.y, SEAT.x, SEAT.y + 8.0)
	player.global_position = place.call("at", SEAT.x, SEAT.y, 0.42)
	var crowd: Node3D = story.get("crowd")
	# He paints; the rest go by.
	crowd.call("stand", 4, -3.3, SEAT.y + 3.8, SEAT)
	for r: Array in [[0, 3.4, -1.4], [6, -3.2, -1.8], [5, 2.6, -3.4], [8, -4.9, -0.6], [9, 5.0, 0.4]]:
		crowd.call("stand", r[0], r[1], SEAT.y + float(r[2]), SEAT)
	story.call("_put", story.get("prince"), 3.7, SEAT.y + 1.6, SEAT.x, SEAT.y)
	story.call("_put", story.get("guide"), -4.6, SEAT.y + 1.6, SEAT.x, SEAT.y)
	var body: Node3D = story.call("_your_body")
	_shade = Folk.skeleton(body).get_node_or_null(^"Wear_ga_shade") as Node3D if body != null else null
	if _shade != null and _shade.get_child_count() > 0:
		_shade = _shade.get_child(0)
		_basis = _shade.basis


func _clear() -> void:
	if _shade != null and is_instance_valid(_shade):
		_shade.basis = _basis
	_shade = null
	if _set != null:
		_set.queue_free()
	_set = null
	for v in _faces:
		v.queue_free()
	_faces.clear()


func _start(from: float) -> void:
	t = from
	lean = 0.0
	speed = 0.0
	_done.clear()
	_warned.clear()
	for i in GUSTS.size():
		if float(GUSTS[i][0]) < from + 0.6:
			_done.append(i)
			_warned.append(i)
	_wait = 0.9


## Who does the next one: they take turns.
func _by(i: int) -> Node3D:
	return ((story.get("crowd") as Node3D).get("who") as Array)[[0, 6, 5, 8, 9][i % 5]]


func run(delta: float) -> void:
	if _set == null:
		return
	delta = minf(delta, 0.05)
	_wait -= delta
	if _wait > 0.0:
		_show()
		return
	t += delta
	for i in GUSTS.size():
		var g: Array = GUSTS[i]
		var n := _by(i)
		if not i in _warned and t > float(g[0]) - WARN:
			_warned.append(i)
			Crowd.manner(n, "up", 0.7)
			story.call("snd", "tug", n.global_position, -6.0, 12.0)
		if not i in _done and t > float(g[0]):
			_done.append(i)
			Crowd.manner(n, g[1], 0.8)
			story.call("snd", "copy_" + String(g[1]), n.global_position, 0.0, 12.0)
			speed += float(g[2]) * 0.62
	var push := Input.get_action_strength(&"move_right") - Input.get_action_strength(&"move_left")
	# As it is on the screen: you face the painter.
	var s := step(lean, speed, push, delta)
	lean = s.x
	speed = s.y
	_show()
	if absf(lean) > OFF:
		_fell()
	elif t >= LONG:
		story.call("snd", "shine", player.global_position, 0.0)
		over.emit()


func _show() -> void:
	if _shade != null and is_instance_valid(_shade):
		_shade.basis = Basis(Vector3(0, 0, 1), lean) * _basis


func _fell() -> void:
	falls += 1
	story.call("snd", "flump", player.global_position, 0.0, 14.0)
	story.call("_wear_face", &"oh")
	(story.get("crowd") as Node3D).call("all", "laugh", 0.9)
	Bark.pop(((story.get("crowd") as Node3D).get("who") as Array)[4], ["Again. Chin up.", "I'd done that ear.", "It's a lampshade, isn't it?"][mini(falls - 1, 2)], 2.2)
	var back := floorf(t / PART) * PART
	_start(back)
	_wait = 1.8


# --- the row -----------------------------------------------------------------------------------------

## A face as it is now, on a sheet: a second lens in the same world, once.
func _likeness(who: Node3D, eyes: Vector3, yaw: float) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(340, 440)
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	v.world_3d = get_viewport().find_world_3d()
	add_child(v)
	var c := Camera3D.new()
	c.fov = 34.0
	c.environment = Environment.new()
	c.environment.background_mode = Environment.BG_COLOR
	c.environment.background_color = Color("6f5a9a")
	c.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	c.environment.ambient_light_color = Color.WHITE
	c.environment.ambient_light_energy = 0.5
	c.far = 5.0
	v.add_child(c)
	var b := Basis(Vector3.UP, yaw + PI)
	c.global_position = eyes + b * Vector3(0.9, 0.12, 3.0)
	c.look_at(eyes + Vector3(0, 0.12, 0))
	c.make_current()
	(load("res://systems/unseen.gd") as GDScript).call("watch", c)
	_faces.append(v)
	who.visible = true
	return v


const FRAME_CODE := "shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D face : source_color, filter_linear;
uniform float color = 1.0;
void fragment() {
	vec3 c = texture(face, UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(vec3(g * 0.8 + 0.08), c, color);
}"
static var _frame_shader: Shader


func _frame(z: float, face: SubViewport, color: float) -> Node3D:
	if _frame_shader == null:
		_frame_shader = Shader.new()
		_frame_shader.code = FRAME_CODE
	var f := GameProps.make(&"ga_frame")
	_set.add_child(f)
	f.global_position = place.call("at", WALL, z, 2.5)
	f.rotation.y = -PI * 0.5
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(1.36, 1.76)
	q.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = _frame_shader
	mat.set_shader_parameter(&"face", face.get_texture())
	mat.set_shader_parameter(&"color", color)
	q.material_override = mat
	q.position.z = 0.055
	f.add_child(q)
	return f


const WALL := 8.55
const ROW: Array[float] = [15.6, 13.3, 11.0, 8.7, 6.4]
func _hung() -> void:
	var prince := story.get("prince") as StageActor
	var guide := story.get("guide") as StageActor
	var her := story.get("her") as StageActor
	var crowd: Node3D = story.get("crowd")
	var who: Array = crowd.get("who")
	if _shade != null:
		lean = 0.0
		_show()
	# Everypony before you, sat for it: a guest, the one who paints, and Moondancer. Then you.
	var v := player.get_node(^"Visuals") as Node3D
	var mine := _likeness(player, v.global_transform * Folk.point(story.call("_your_body"), "eyes"), v.global_rotation.y)
	var old: Array[SubViewport] = []
	for i in 2:
		var g: Node3D = who[[2, 10][i]]
		crowd.call("stand", [2, 10][i], -6.0, 1.0 + 3.6 * i, Vector2(0.0, 1.0 + 3.6 * i))
		old.append(_likeness(g, g.global_transform * Folk.point(g.get_child(0), "eyes"), g.global_rotation.y))
	story.call("_put", her, -6.0, 21.0, 0.0, 21.0)
	old.append(_likeness(her, her.face_point(), her.global_rotation.y))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw if DisplayServer.get_name() != "headless" else get_tree().process_frame
	her.visible = false
	for i in 3:
		_frame(ROW[i], old[i], 0.0)
	_frame(ROW[3], mine, 1.0)
	var hook := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	hook.mesh = ball
	hook.material_override = GameProps.palette()
	_set.add_child(hook)
	hook.global_position = place.call("at", WALL - 0.06, ROW[4], 3.6)
	var along := func(z: float, off: float, up := 2.4) -> Vector3: return place.call("at", WALL - off, z, up)
	crowd.call("clear")
	guide.visible = false
	player.visible = false
	await story.call("film", [
		{"from": along.call(16.4, 4.4), "to": along.call(11.6, 4.0), "look": along.call(15.8, 0.0), "look_to": along.call(11.2, 0.0), "time": 7.6, "fov": 46.0, "call": func() -> void:
			story.call("say", prince, "favorites", "Our favorites! Spring. Summer. Fall.")},
		{"from": along.call(11.0, 3.2), "to": along.call(11.0, 2.7), "look": along.call(11.0, 0.0, 2.5), "time": 4.2, "fov": 44.0, "call": func() -> void:
			story.call("hush", true)
			story.call("say", prince, "fade", "They do fade. It's the light.")},
		{"from": along.call(9.6, 3.6), "to": along.call(8.7, 3.0), "look": along.call(9.2, 0.0, 2.5), "look_to": along.call(8.7, 0.0, 2.5), "time": 4.4, "fov": 44.0, "call": func() -> void:
			story.call("snd", "shine", player.global_position, 0.0, 16.0)
			story.call("say", prince, "ours", "And ours for the winter!")},
		{"from": along.call(8.2, 3.6), "to": along.call(6.9, 3.4), "look": along.call(8.4, 0.0, 2.6), "look_to": along.call(6.4, 0.0, 2.9), "time": 5.2, "fov": 46.0},
	], true)
	player.visible = true
	story.call("hush", false)
