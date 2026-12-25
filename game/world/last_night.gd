extends Node3D
## THE LAST NIGHT (docs/HEIST.md, docs/REVEAL.md "the machine eats itself"): the heist route's end.
##
## Any night after the Mayor's tea the board says go once more. The pens are empty and the machine is not
## used to it. On the belt (last_shift.gd) your friends give it five things it can not swallow. The Mayor
## comes down to see to it herself. It has never had one like her. For a moment there is a rainbow the
## color of her coat over the valley, and then it begins to swallow, and does not stop: run.
## Outside there is only the front of the house left, and every color it ever took goes home at once.
## The ones you sent are not in it. Their colors are.
##
## In the story: flag heist_end; var heist_end_day. What stays: a rainbow over Sunny Acres by day and by
## night, a small beige jar on its doormat, and next morning a letter from a customer.

const ShiftScript := preload("res://world/last_shift.gd")
const Works := preload("res://world/rainbow_factory.gd")
const PressScript := preload("res://world/sight_press.gd")
const GameProps := preload("res://world/game_props.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const BarkScript := preload("res://ui/bark.gd")

const FLAG := "heist_end"
const DAY := "heist_end_day"
const LETTER := &"luna_order"
const BEIGE := Color(0.80, 0.70, 0.55)
## What she says from her window as they go, one after another.
const HEARD: Array[String] = ["Is that... post?", "What was that, dear?", "Is that FROSTING?", "Where has my press gone?", "Must I do everything myself?"]
## The way out, in the works' own measure, and where it puts you if it gets you.
const FROM := Vector3(9.0, 0.05, 61.0)
const DOOR_Z := 2.4
const RESTS: Array[Vector3] = [Vector3(9.0, 0.05, 61.0), Vector3(2.5, 2.85, 24.6), Vector3(2.5, 2.85, 12.0)]
const SWALLOW_FROM := 73.0
const SWALLOWS := 5.7
const HEAD_START := 1.2

enum { OFF, BELT, BUSY, RUN, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var works: Node3D
var shift: Node3D
var caught := 0
## Where the dark has got to.
var maw := SWALLOW_FROM
var _wait := 0.0
var _set_out := SWALLOW_FROM
var _dark_wall: Node3D
var _flying: Array[Dictionary] = []
var _next := 0.0
var _bow: MeshInstance3D
var _mat: Node3D
var _pals: Array[StageActor] = []


func setup(board_: Node3D) -> void:
	name = "LastNight"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func _story() -> Object:
	return board.call("_story")


func _has(flag: String) -> bool:
	return bool(_story().call("has_flag", flag))


func ready_for_it(phase: int) -> bool:
	return state == OFF and phase == 3 and _has("heist_tea") and not _has(FLAG)


func on() -> bool:
	return state in [BELT, BUSY, RUN]


func _w(x: float, y: float, z: float) -> Vector3:
	return works.call("at", x, y, z)


func _dark(up: bool, secs: float) -> void:
	await (board.get("night") as Node).call("_dark", up, secs)


func offer(p: Vector3) -> String:
	return str(shift.call("offer", p)) if state == BELT else ""


func use() -> void:
	if state == BELT:
		shift.call("use")


# --- in ----------------------------------------------------------------------------------------------------

func start() -> void:
	if state != OFF:
		return
	state = BUSY
	await _dark(true, 0.6)
	works = ranch.call("rainbow_factory")
	works.call("enter")
	shift = ShiftScript.new()
	shift.set_meta(CanonScenes.STAYS, true)
	ranch.add_child(shift)
	shift.call("setup", ranch, player, works)
	var gone: Array[StringName] = []
	for c: Dictionary in ShiftScript.CREW:
		if bool(board.call("sent", c.pony)):
			gone.append(c.pony)
	shift.call("begin", gone)
	shift.connect("jammed", _on_jammed)
	shift.connect("done", func(_a: Array, _b: Array) -> void: _she_comes())
	_dark(false, 0.8)
	await Cinematic.shared(get_tree()).play([
		{"from": _w(3.4, 5.8, 24.2), "to": _w(2.6, 4.4, 27.6), "look": _w(0.2, 3.0, 46.0), "look_to": _w(0.0, 1.9, 34.0), "time": 4.6, "fov": 58.0},
	], {"freeze": [player], "host": ranch})
	state = BELT


func _on_jammed(i: int) -> void:
	await get_tree().create_timer(1.1).timeout
	if state == BELT:
		Cinematic.shared(get_tree()).line(HEARD[i], &"mayor")
		BarkScript.narrate(ranch, &"mayor", HEARD[i])


# --- the Mayor sees to it -------------------------------------------------------------------------------------

const HELD_AT := 4.3


func _she_comes() -> void:
	state = BUSY
	await _dark(true, 0.4)
	player.visible = false
	var z: float = Works.PRESS_Z[4]
	var mayor: Npc = MayorIntroScript.make_mayor(self, _w(0.3, 1.31, z - 2.6), null)
	mayor.set_physics_process(false)
	mayor.global_position = _w(0.3, 1.31, z - 2.6)
	var body := mayor.get_node_or_null(^"Visuals") as Node3D
	if body != null:
		body.rotation.y = PI
	var stuck: Array = works.get("stuck")
	works.set("hurry", 0.0)
	# (Up out of her mane: Dash's cloud holds the last press as high as it goes. It was over her eyes in every shot of her.)
	stuck[4] = HELD_AT
	for t: Node3D in shift.get("_shown"):
		if is_instance_valid(t) and absf(t.global_position.z - _w(0, 0, z).z) < 1.0:
			t.global_position.y = _w(0, HELD_AT - 0.3, 0).y
	# (The last of them has gone on ahead.)
	var friend := Alive.or_null(shift.get("_friend")) as Node3D
	if friend != null:
		friend.visible = false
	(shift.get("_mark") as Node3D).visible = false
	var cin := Cinematic.shared(get_tree())
	var say := func(after: float, text: String) -> void:
		board.call("_after", after, func() -> void:
			cin.line(text, &"mayor")
			BarkScript.narrate(cin, &"mayor", text))
	_dark(false, 0.4)
	await cin.play([
		# On her own belt, in her good collar.
		{"from": _w(-0.9, 2.0, z + 2.6), "to": _w(-0.8, 2.0, z + 2.0), "look": _w(0.2, 2.45, z - 2.6), "time": 4.4, "fov": 46.0,
			"call": func() -> void: say.call(0.9, "Honestly. Post, and cake.")},
		{"time": 3.8, "fov": 32.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				# (She comes right up to it.)
				var h := mayor.global_position + Vector3(0, 1.5, 0)
				return {"from": h + Vector3(0.7, -0.5, 4.6), "look": h, "look_to": h + Vector3(-0.3, 0, 2.3)},
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"happy")
				say.call(0.5, "It only wants a little push.")
				mayor.create_tween().tween_property(mayor, "global_position", _w(0.0, 1.31, z - 0.3), 2.4).set_delay(1.0)},
		# It has her attention.
		{"from": _w(0.5, 1.9, z + 4.2), "to": _w(0.4, 1.9, z + 3.6), "look": _w(0.0, 3.0, z), "time": 2.6, "fov": 46.0, "ease": "hold",
			"call": func() -> void:
				SceneSound.play(ranch, &"head_shake", -6.0)
				MayorIntroScript.wear(mayor, &"worried")},
		{"from": _w(0.9, 2.5, z - 4.4), "look": _w(0.0, 2.3, z), "time": 2.4, "fov": 52.0, "ease": "hold",
			"call": func() -> void:
				board.call("_after", 0.7, func() -> void:
					mayor.visible = false
					stuck[4] = Works.FACE_DOWN
					cin.kick(0.3)
					SceneSound.play(ranch, &"boulder_plonk", 4.0)
					for k in 10:
						var s := ShiftScript.puff(BEIGE)
						add_child(s)
						s.global_position = _w(0, 1.8, z)
						var to := _w(cos(k * 0.63) * 2.6, 2.4 + 0.3 * (k % 4), z + sin(k * 0.63) * 2.6)
						var tw := s.create_tween().set_parallel()
						tw.tween_property(s, "global_position", to, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
						tw.tween_property(s, "modulate:a", 0.0, 1.1)
						tw.chain().tween_callback(s.queue_free))},
	], {"freeze": [player], "host": ranch})
	mayor.queue_free()
	await _beige()
	await _dark(true, 0.3)
	shift.call("end")
	shift.queue_free()
	shift = null
	works.set("hurry", 2.4)
	player.visible = true
	_run_for_it()
	await _dark(false, 0.3)


## Over the valley, for as long as it can stand it.
func _beige() -> void:
	await _dark(true, 0.25)
	works.set("visible", false)
	(ranch.get("rnl_world") as Node3D).visible = true
	ranch.call("_palace_indoors", false)
	var house := ranch.get_node(^"Buildings/Depot") as Node3D
	var front := house.global_basis.z.normalized()
	var side := front.cross(Vector3.UP)
	var bow := make_bow([BEIGE, BEIGE.darkened(0.08), BEIGE.lightened(0.08), BEIGE, BEIGE.darkened(0.12), BEIGE.lightened(0.04)])
	add_child(bow)
	_place_bow(bow)
	_dark(false, 0.3)
	var at := house.global_position
	await Cinematic.shared(get_tree()).play([
		{"from": at + front * 20.0 + side * 4.0 + Vector3(0, 3.6, 0), "to": at + front * 21.0 + side * 3.6 + Vector3(0, 3.6, 0), "look": at + Vector3(0, 11.0, 0), "time": 4.6, "fov": 78.0,
			"call": func() -> void:
				_unroll(bow, 1.6)
				SceneSound.play(ranch, &"derpy_tag", -8.0)
				board.call("_after", 3.0, func() -> void:
					# (Skipped: it is gone already.)
					if not is_instance_valid(bow) or bow.is_queued_for_deletion():
						return
					SceneSound.play(ranch, &"bonk", 0.0, 0.5)
					Cinematic.shared(get_tree()).kick(0.2)
					bow.create_tween().tween_property(bow, "scale", Vector3(0.02, 0.02, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN))},
	], {"freeze": [player], "host": ranch})
	bow.queue_free()
	await _dark(true, 0.25)
	(ranch.get("rnl_world") as Node3D).visible = false
	ranch.call("_palace_indoors", true)
	works.set("visible", true)


# --- it swallows ---------------------------------------------------------------------------------------------

## Where the dark is after `secs`, from where it set out.
static func maw_at(secs: float, from := SWALLOW_FROM) -> float:
	return from - SWALLOWS * maxf(0.0, secs - HEAD_START)


func _run_for_it() -> void:
	_set_out = SWALLOW_FROM
	_wait = 0.0
	ranch.call("_place_player", _w(FROM.x, FROM.y, FROM.z), 0.0)
	_dark_wall = Node3D.new()
	add_child(_dark_wall)
	var hole := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(46, 30)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.03, 0.01, 0.05)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	q.material = m
	hole.mesh = q
	_dark_wall.add_child(hole)
	hole.position = Vector3(4.0, 6.0, 0)
	# The rim of it, still in six colors.
	for i in 6:
		var s := Sprite3D.new()
		s.texture = preload("res://world/ground_cue.gd").picture(&"ring")
		s.pixel_size = 0.16 - 0.02 * i
		s.modulate = Color(Works.COLORS[i], 0.8)
		_dark_wall.add_child(s)
		s.position = Vector3(4.0, 3.5, -0.1 - 0.06 * i)
		s.create_tween().set_loops().tween_property(s, "rotation:z", TAU * (1 if i % 2 == 0 else -1), 1.6 + 0.4 * i).as_relative()
	# They are ahead of you, and they are not waiting.
	for i in 5:
		var id: StringName = ShiftScript.CREW[i].pony
		if bool(board.call("sent", id)):
			continue
		var a := StageActor.spawn(self, id, _w(8.4 + 0.6 * (i % 3), 0.05, 57.5 - 1.3 * i), 0.0)
		a.clip(&"gallop")
		a.express(&"oh", 0.0)
		_pals.append(a)
		_flee(a, [_w(9.4, 0.05, 33.0), _w(9.4, 0.05, 25.6), _w(3.2, 2.85, 25.2), _w(2.5, 2.85, 22.0), _w(2.5, 2.85, 1.0)], 7.6)
	state = RUN
	SceneSound.play(ranch, &"fall_whistle", -6.0)


func _flee(a: StageActor, path: Array, pace: float) -> void:
	var tw := a.create_tween()
	var was := a.global_position
	for p: Vector3 in path:
		tw.tween_callback(a.face.bind(p))
		tw.tween_property(a, "global_position", p, was.distance_to(p) / pace)
		was = p
	tw.tween_callback(func() -> void: a.visible = false)


func _physics_process(delta: float) -> void:
	if state != RUN:
		return
	_wait += delta
	maw = maw_at(_wait, _set_out)
	_dark_wall.global_position = _w(0, 0, maw)
	_fly(delta)
	var here := player.global_position - works.global_position
	if here.z < DOOR_Z and here.y > 1.5:
		_outside()
	elif here.z > maw - 0.6:
		_got_you(here)


## Everything that is not nailed down goes past you, the other way.
func _fly(delta: float) -> void:
	_next -= delta
	var here := player.global_position - works.global_position
	if _next <= 0.0 and _flying.size() < 16:
		_next = randf_range(0.12, 0.3)
		var ids: Array[StringName] = [&"color_jar", &"home_tag", &"sight_hamper", &"tea_chair", &"wizard_hat", &"letter", &"present", &"muffin"]
		var n := GameProps.make(ids[randi() % ids.size()])
		add_child(n)
		n.global_position = _w(here.x + randf_range(-2.6, 2.6), here.y + randf_range(0.6, 3.2), here.z - randf_range(9.0, 14.0))
		_flying.append({"node": n, "spin": Vector3(randf(), randf(), randf()) * 7.0, "v": randf_range(7.0, 11.0)})
	for f: Dictionary in _flying.duplicate():
		var n := f.node as Node3D
		n.global_position.z += float(f.v) * delta
		n.rotation += (f.spin as Vector3) * delta
		if n.global_position.z - works.global_position.z > maw:
			n.queue_free()
			_flying.erase(f)


## It gets you, and does not care for you either.
func _got_you(here: Vector3) -> void:
	caught += 1
	state = BUSY
	SceneSound.play(ranch, &"bonk", -2.0)
	await _dark(true, 0.2)
	var at := RESTS[0]
	for r in RESTS:
		if here.z < r.z + 1.0:
			at = r
	ranch.call("_place_player", _w(at.x, at.y, at.z), 0.0)
	_set_out = at.z + 10.0
	_wait = 0.0
	state = RUN
	await _dark(false, 0.25)


# --- outside ----------------------------------------------------------------------------------------------------

func _outside() -> void:
	state = BUSY
	await _dark(true, 0.25)
	for f: Dictionary in _flying:
		(f.node as Node).queue_free()
	_flying = []
	for a in _pals:
		a.queue_free()
	_pals = []
	_dark_wall.queue_free()
	_dark_wall = null
	works.set("hurry", 1.0)
	works.call("leave")
	_story().call("set_flag", FLAG)
	# (No dread, no stares, no thuds, no carts: ranch.gd and systems/story_v1.gd ask for this one.)
	_story().call("set_flag", "ending_free")
	_story().call("set_var", DAY, int(board.get("day")))
	var house := ranch.get_node(^"Buildings/Depot") as Node3D
	var front := house.global_basis.z.normalized()
	var side := front.cross(Vector3.UP)
	var top: Vector3 = board.call("house_hit", house.global_position + Vector3(0, 60, 0), Vector3.DOWN)
	var you: Vector3 = ranch.call("_ground_point", house.global_position + front * 16.0 + side * 1.0)
	ranch.call("_place_player", you, atan2(front.x, front.z))
	var at := house.global_position
	_keep()
	_bow.visible = false
	_mat.visible = false
	_dark(false, 0.4)
	var colors := lost()
	await Cinematic.shared(get_tree()).play([
		# Nothing at all.
		{"from": at + front * 19.0 + side * 3.0 + Vector3(0, 2.2, 0), "look": at + Vector3(0, 3.5, 0), "time": 2.6, "fov": 50.0, "ease": "hold",
			"call": func() -> void: board.call("_after", 1.7, func() -> void:
				SceneSound.play(ranch, &"rump_thud", 2.0, 0.6)
				Cinematic.shared(get_tree()).kick(0.35))},
		# All of it at once.
		# (Nearer than a wide shot wants to be: past the street the camera stands in somepony's parlor.)
		{"from": at + front * 15.0 + side * 3.0 + Vector3(0, 3.4, 0), "to": at + front * 21.0 + side * 3.6 + Vector3(0, 3.8, 0), "look": top, "look_to": at + Vector3(0, 11.0, 0), "time": 6.0, "fov": 78.0,
			"call": func() -> void:
				_bow.visible = true
				_unroll(_bow, 2.6)
				_fountain(top)
				(ranch.call("pump") as Node).call("free_it")
				SceneSound.play(ranch, &"fanfare", 0.0)},
		# And the ones who are not coming home, once round you.
		{"time": 2.4 + 0.9 * colors.size(), "fov": 44.0,
			"setup": func() -> Dictionary: return {"from": you + front * 5.0 + side * 2.0 + Vector3(0, 1.4, 0), "to": you + front * 4.2 + side * 2.4 + Vector3(0, 1.2, 0), "look": you + Vector3(0, 1.6, 0), "look_to": you + Vector3(0, 2.6, 0)},
			"call": func() -> void:
				for i in colors.size():
					board.call("_after", 0.4 + 0.9 * i, _round_you.bind(you, colors[i], top))},
		# Something small rolls out.
		{"time": 4.4, "fov": 34.0, "ease": "hold",
			"setup": func() -> Dictionary:
				var m := _mat.global_position
				return {"from": m + front * 3.4 + side * 0.9 + Vector3(0, 0.9, 0), "look": m + Vector3(0, 0.3, 0)},
			"call": func() -> void:
				_mat.visible = true
				var to := _mat.global_position
				_mat.global_position = to - front * 1.6
				_mat.create_tween().tween_property(_mat, "global_position", to, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				SceneSound.play(ranch, &"rock_plonk", -8.0)},
	], {"freeze": [player], "host": ranch})
	# Skipped or not, it stays.
	_bow.visible = true
	(_bow.material_override as ShaderMaterial).set_shader_parameter(&"drawn", 1.0)
	_mat.queue_free()
	_put_jar()
	state = DONE
	ranch.call("save_game")


## The coats of everypony the machine had because of you: sent, or not brought out.
func lost() -> Array[Color]:
	var ids: Array[String] = []
	for v: Variant in ranch.call("_delivered_named_ids") + (_story().call("get_var", "heist_gone", []) as Array):
		if not ids.has(str(v)):
			ids.append(str(v))
	var out: Array[Color] = []
	for id in ids.slice(0, 7):
		out.append(ShiftScript.coat_of(StringName(id)))
	return out


func _round_you(you: Vector3, c: Color, up: Vector3) -> void:
	var s := ShiftScript.puff(c)
	s.pixel_size = 0.004
	add_child(s)
	var tw := s.create_tween()
	tw.tween_method(func(k: float) -> void:
		var a := k * TAU * 1.25
		s.global_position = you + Vector3(cos(a) * 1.3, 0.5 + 1.8 * k, sin(a) * 1.3), 0.0, 1.0, 1.5)
	tw.tween_property(s, "global_position", up + Vector3(0, 24, 0), 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)
	SceneSound.play(ranch, &"okay_sparkle", -10.0)


func _fountain(top: Vector3) -> void:
	for k in 60:
		var s := ShiftScript.puff(Works.COLORS[k % 6])
		add_child(s)
		s.global_position = top
		s.visible = false
		var a := TAU * k * 0.382
		var far := 4.0 + 13.0 * fposmod(k * 0.618, 1.0)
		var to := top + Vector3(cos(a) * far, -3.0, sin(a) * far)
		var tw := s.create_tween()
		tw.tween_interval(0.05 * k)
		tw.tween_callback(func() -> void: s.visible = true)
		tw.tween_method(func(u: float) -> void:
			s.global_position = top.lerp(to, u) + Vector3(0, 4.0 * 15.0 * u * (1.0 - u), 0)
			s.modulate.a = 1.0 - u * u, 0.0, 1.0, 2.2)
		tw.tween_callback(s.queue_free)


# --- what stays --------------------------------------------------------------------------------------------------

## Six bands, half a ring, standing on nothing: a ribbon in the x-y plane, 2 m of band at a radius of 24.
static func make_bow(colors: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	for b in 6:
		var r0 := 27.0 - 0.95 * b
		var r1 := r0 - 0.95
		for i in n:
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			for v: Array in [[r0, a0, i], [r1, a0, i], [r0, a1, i + 1], [r0, a1, i + 1], [r1, a0, i], [r1, a1, i + 1]]:
				# It fades into the ground, both ends.
				var u := float(v[2]) / n
				var fade := smoothstep(0.0, 0.16, minf(u, 1.0 - u))
				st.set_color(Color((colors[b] as Color).srgb_to_linear(), 0.62 * fade))
				st.set_uv(Vector2(u, 0.0))
				st.add_vertex(Vector3(cos(v[1]) * float(v[0]), sin(v[1]) * float(v[0]), 0))
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sky_bow.gdshader")
	m.set_shader_parameter(&"drawn", 1.0)
	out.material_override = m
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _unroll(bow: MeshInstance3D, secs: float) -> void:
	var m := bow.material_override as ShaderMaterial
	m.set_shader_parameter(&"drawn", 0.0)
	bow.create_tween().tween_method(func(k: float) -> void: m.set_shader_parameter(&"drawn", k), 0.0, 1.0, secs)


## Behind the house, facing the way it faces.
func _place_bow(bow: Node3D) -> void:
	var house := ranch.get_node(^"Buildings/Depot") as Node3D
	var front := house.global_basis.z.normalized()
	bow.global_transform = Transform3D(Basis(Vector3.UP, atan2(front.x, front.z)), house.global_position - front * 9.0 - Vector3(0, 6.0, 0))


## The rainbow, and her on the doormat.
func _keep() -> void:
	if _bow != null:
		return
	_bow = make_bow(Works.COLORS)
	add_child(_bow)
	_place_bow(_bow)
	_put_jar()


func _put_jar() -> void:
	_mat = Node3D.new()
	add_child(_mat)
	var door: Transform3D = (ranch.call("first_sight") as Node3D).call("_door")
	_mat.global_position = ranch.call("_ground_point", door * Vector3(0.55, 0, 0.9))
	var j := GameProps.make(&"color_jar")
	GameProps.tint(j, BEIGE, 0.5)
	_mat.add_child(j)
	var tag := GameProps.make(&"home_tag")
	_mat.add_child(tag)
	tag.position = Vector3(0.16, 0.18, 0.2)
	tag.scale = Vector3.ONE * 0.7


func tick(day: int) -> void:
	if not _has(FLAG):
		return
	if state == OFF:
		state = DONE
	if state != DONE:
		return
	_keep()
	if day > int(_story().call("get_var", DAY, day)) and not bool(_story().call("has_mail", LETTER)):
		ranch.call("post_letter", LETTER)
