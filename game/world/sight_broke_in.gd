extends "res://world/sight_mode.gd"
## BROKE IN (docs/REVEAL.md): you kept them, or you looked into it.
##
## At night there is gold light at the mail wall and Derpy in it up to the middle, kicking. Shove her
## three times (E) and she is through, and there is a hole in Sunny Acres the shape of her. Go in after
## her: down the post chute on your behind (sight_chute.gd) into every letter anypony ever posted.
## Then it is hiding. THE COATS: Marigold counts them by lantern; stand still among them and you are one,
## and she hangs a number on you. THE PRESSES: a pony you know is on the belt and tells you to hush, it is
## her turn. After that the inspection lamps shine through the presses on to the walk, except while a
## press is down. THE JARS: the Mayor hums at her newest; when the hum stops she is about to turn round.
## Caught, you are stamped RETURN TO SENDER and come up out of the nearest hamper.
## If it was Derpy you sent, the wall opens by itself, from the inside, when you knock.
##
## In the story: flag fs_hole (the hole; world/mail_round.gd draws it, and boards it up by day), var
## fs_tag (Marigold's number is on you).

const Worn := preload("res://world/worn_tag.gd")
const ChuteScript := preload("res://world/sight_chute.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Paper := preload("res://world/mail_paper.gd")

const PUSHES := 3
const NIGHT := 3
## Where the post comes in, and the drift under it.
const MOUTH := Vector3(-1.95, 4.75, 8.0)
const HEAP := Vector3(0.1, 2.8, 8.0)
## Where you come up again, room by room: the hamper, and you beside it.
const HAMPERS := {
	COATS: [Vector3(6.0, 2.8, 8.4), Vector3(4.7, 2.85, 8.6)],
	PRESS: [Vector3(9.95, 0.0, 34.0), Vector3(8.8, 0.05, 32.6)],
	JARS: [Vector3(10.0, 0.0, 64.2), Vector3(9.0, 0.05, 65.0)],
}
## Past the third lamp there is another.
const HALFWAY: Array[Vector3] = [Vector3(9.95, 0.0, 49.4), Vector3(8.6, 0.05, 49.4)]
## Marigold's round, up one side of the benches and down the other.
const ROUND: Array[Vector2] = [Vector2(4.6, 14.0), Vector2(4.6, 20.7), Vector2(0.4, 20.7), Vector2(0.4, 11.2), Vector2(4.6, 11.2)]
const ROUND_SPEED := 1.55
const LIGHT_FAR := 6.6
const LIGHT_HALF := 0.5
const COUNT: Array[String] = ["Two hundred and four.", "Two hundred and five.", "Two hundred and six.", "Where was I?"]
## How long it takes to be sure it was you.
const SURE := 0.42
## An inspection lamp shines through while its press's face is higher than this.
const THROUGH := 2.7
const SHAFT := 0.9
const LAMP_X := -3.3
## Something to hide behind, by the Mayor.
const TROLLEYS: Array[Vector2] = [Vector2(7.2, 71.6), Vector2(10.9, 74.0), Vector2(7.5, 76.4)]
const AT_PLINTH := Vector3(9.0, 0, 78.7)
const NEAR_ENOUGH := 76.9
const HUMS := 3.4
const TURNS := 0.75
const LOOKS := 1.7

enum { NONE, CHUTE, COATS, SHOW, PRESS, JARS, AFTER }

var part := NONE
## What hid you, how often you were caught: the probe reads them.
var hidden := false
var caught := 0
var pushed := 0
var chute: Node3D
var _alone := false
var _stuck: StageActor
var _bump: Node3D
var _call := 0.0
var _derpy: StageActor
var _pal: Npc
var _beam: Node3D
var _leg := 0
var _still := 0.0
var _seen := 0.0
var _halt := 0.0
var _count := 0
var _say_in := 2.0
var _tagged := false
var _hat: Node3D
var _tag: Node3D
var _lamps: Array[Dictionary] = []
var _hum: AudioStreamPlayer3D
var _look := 0.0
var _turned := 0
var _catching := false
var _stamp: Control
var _far := 0.0
var _hold := false
var _shoving := false
var _cool := 0.0
var _dimmed: Dictionary = {}


func _mail() -> Node3D:
	return ranch.call("mail_round")


func _wall(x: float, y: float, z: float) -> Vector3:
	return _mail().call("_w", Vector3(x, y, z))


func _dent() -> Vector3:
	return _mail().get("DENT")


func _hole() -> bool:
	return bool(fs._story().call("has_flag", "fs_hole"))


# --- the wall ---------------------------------------------------------------------------------------

func tick(phase: int, _day: int) -> void:
	if fs.done():
		return
	if fs.step == fs.WAIT and phase == NIGHT and fs.idle() and StageActor.may_stand(&"derpyhooves"):
		if str(fs._var(fs.WAY, "")) == "":
			_first_night()
		else:
			outside(true)
	elif fs.step == fs.AJAR and phase != NIGHT and fs.idle():
		outside(false)
		fs.step = fs.WAIT


func door() -> Transform3D:
	var out := (_wall(0, 0, 1) - _wall(0, 0, 0)).normalized()
	return Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), _wall(_dent().x, 0, 0))


## Something is kicking at the mail wall, and the card says there is a light. It is shown when you have come to it: till 2026-12-31 the lens
## went across the valley for it, from wherever you were running (the watch, day 9).
const SHOWN := "broke_in"
const COME := 14.0
func _first_night() -> void:
	fs.begin_way(Ways.BROKE_IN)
	fs._story().call("scene_begins", SHOWN)
	outside(true)


func _comes_to_it() -> bool:
	# (by_itself: the wall is a story's ground, and there the pause is waived. 0.07 s after the late cart it began, 2026-12-31.)
	return fs.step == fs.AJAR and _out != null and fs.idle() and player.is_on_floor() and bool(fs._story().call("is_unseen", SHOWN)) \
		and player.global_position.distance_to(_marker.global_position) < COME and bool(ranch.call("by_itself"))


func _shown() -> void:
	fs._busy = true
	var d := _dent()
	var aside := StageActor.clear_set(ranch, _wall(0, 0, 4), 12.0)
	await cin().play([
		{"from": _wall(d.x + 5.0, 2.3, 10.5), "to": _wall(d.x + 3.4, 1.9, 7.6), "look": _wall(d.x, 1.3, 0), "time": 4.0, "fov": 44.0},
		{"from": _wall(d.x - 2.5, 1.5, 3.3), "to": _wall(d.x - 2.2, 1.4, 3.0), "look": _wall(d.x, 1.0, 0.3), "time": 3.0, "fov": 42.0,
			"call": func() -> void: _kick(true)},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	fs._story().call("scene_seen", SHOWN)
	fs._busy = false


func outside(on: bool) -> void:
	if _out != null:
		_out.queue_free()
		_out = null
		_marker = null
		_stuck = null
		_bump = null
	if not on:
		return
	fs.step = fs.AJAR
	pushed = 0
	_call = 2.0
	_alone = bool(_mail().call("sent_off"))
	_out = Node3D.new()
	add_child(_out)
	var d := _dent()
	_marker = Marker3D.new()
	_out.add_child(_marker)
	_marker.global_position = _wall(d.x, 0, 1.6)
	var glow := lamp(_out, Vector3.ZERO, Color(1.0, 0.8, 0.4), 6.5, 0.55)
	glow.global_position = _wall(d.x, 2.3, 2.3)
	if _hole():
		_crumbs()
		return
	# Whoever stood here by day has gone home.
	if int(_mail().get("state")) != 0:
		_mail().call("_send_home")
	if _alone:
		_bump = GameProps.make(&"derpy_bump")
		_out.add_child(_bump)
		_bump.global_position = _wall(d.x, d.y, 0.02)
		_bump.rotation.y = PI
		GameProps.tint(_bump, _mail().get("PLASTER"))
		_bump.scale = Vector3(1, 1, 0.7)
		return
	_stuck = StageActor.spawn(_out, &"derpyhooves", _in_deep(0))
	_stuck.face(_wall(d.x, 0.32, -5.0))
	_stuck.rotation.x = -0.42
	_kick(true)


## Head first, so far.
func _in_deep(n: int) -> Vector3:
	return _wall(_dent().x, 0.42, 0.2 - 0.13 * n)


func _crumbs() -> void:
	var c := GameProps.make(&"sight_crumbs")
	_out.add_child(c)
	c.global_position = _wall(_dent().x, 0.02, 0.75)


func _kick(on: bool) -> void:
	if _stuck == null:
		return
	_stuck.clip(&"trot" if on else &"idle", 0.1)


func offer(p: Vector3) -> String:
	if fs.step != fs.AJAR or _out == null:
		return ""
	var d := door().origin
	if Vector2(p.x - d.x, p.z - d.z).length() > 3.2 or absf(p.y - d.y) > 3.0:
		return ""
	if _hole():
		return "go in"
	return "knock" if _alone else "push"


func use(what: String) -> void:
	fs._story().call("scene_seen", SHOWN)
	if what == "go in":
		_in_you_go()
	else:
		_shove()


## Three good ones. The camera stands aside for it; every E is a shove.
func _shove() -> void:
	if fs._busy:
		return
	fs._busy = true
	var d := _dent()
	var at := _wall(d.x, 0, 1.75)
	at.y = (ranch.call("_ground_point", at) as Vector3).y + 0.05
	ranch.call("_place_player", at, yaw_to(at, _wall(d.x, 0, 0)))
	BarkScript.hush(_stuck if _stuck != null else _bump)
	var done := func() -> bool: return pushed >= PUSHES and _cool <= -0.35
	await cin().play([
		{"from": _wall(d.x - 3.6, 1.7, 3.3), "to": _wall(d.x - 3.3, 1.6, 3.1), "look": _wall(d.x - 0.1, 1.05, 0.7), "time": 20.0, "fov": 44.0, "until": done,
			"caption": _push_words(),
			"call": func() -> void:
				_shoving = true
				_push()},
		{"from": _wall(d.x - 1.3, 1.5, 4.4), "to": _wall(d.x - 0.9, 1.4, 3.7), "look": _wall(d.x, 1.0, 0.0), "time": 2.2, "fov": 40.0,
			"call": func() -> void:
				_shoving = false
				cin().line("")
				player.visible = false},
	], {"freeze": [player], "host": ranch})
	_shoving = false
	player.visible = true
	if not _hole():
		_through()
	fs._busy = false


func _push_words() -> String:
	return "%s  %s" % [ChuteScript._key(&"interact"), "knock" if _alone else "push"]


func _push() -> void:
	if _cool > 0.0 or pushed >= PUSHES:
		return
	pushed += 1
	_cool = 0.75
	var d := _dent()
	var n := pushed
	player.call("play_once", &"rear")
	await wait(0.28)
	if _out == null:
		return
	var at := _wall(d.x, 1.0, 0.3)
	snd("sight/shove.wav" if not _alone else "strays/slam.wav", at, 0.0, 1.0 + 0.07 * n)
	snd("sight/crack.wav", at, 6.0)
	_mail().call("_puff", at, 0.5 + 0.25 * n)
	cin().kick(0.06 * n)
	if n >= PUSHES:
		_through()
		return
	if _alone:
		# It is knocked back.
		await wait(0.3)
		if _bump == null:
			return
		snd("strays/slam.wav", at, 3.0, 0.8)
		var tw := _bump.create_tween()
		tw.tween_property(_bump, "scale:z", 1.0 + 0.55 * n, 0.07)
		tw.tween_property(_bump, "scale:z", 0.7 + 0.4 * n, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	elif _stuck != null:
		_stuck.squash(Vector3(0, 0, 1), 0.3, 0.3)
		_stuck.create_tween().tween_property(_stuck, "global_position", _in_deep(n), 0.12).set_trans(Tween.TRANS_BACK)
		var words: String = ["Harder!", "I can see cake!"][n - 1]
		cin().line(words, &"derpyhooves")
		BarkScript.narrate(cin(), &"derpyhooves", words)
		await wait(1.2)
		if _shoving and pushed == n:
			cin().line(_push_words())


## And she is gone, and there is where she was.
func _through() -> void:
	var d := _dent()
	var at := _wall(d.x, 1.0, 0.4)
	snd("sight/burst.wav", at, 3.0)
	for i in 4:
		_mail().call("_puff", _wall(d.x - 0.5 + 0.35 * i, 0.6 + 0.3 * (i % 3), 0.5), 1.2)
	if _stuck != null:
		_stuck.queue_free()
		_stuck = null
	if _bump != null:
		_bump.queue_free()
		_bump = null
	_crumbs()
	fs._story().call("set_flag", "fs_hole")
	_mail().call("tick", NIGHT, fs._day)


func _process(delta: float) -> void:
	_cool -= delta
	# Somepony who only looks: it goes on without her.
	if _shoving and (Input.is_action_just_pressed(&"interact") or _cool < -5.0):
		_push()
	if fs._story() != null and _comes_to_it():
		_shown()
		return
	if _stuck == null or fs._busy or Cinematic.is_playing():
		return
	_call -= delta
	if _call < 0.0 and player.global_position.distance_to(_stuck.global_position) < 16.0:
		_call = 7.0
		say(_stuck, "It's me! I'm the mail!", 2.6)


# --- the chute ----------------------------------------------------------------------------------------

func _in_you_go() -> void:
	fs._busy = true
	await fs._dark(true, 0.3)
	outside(false)
	fs.enter_works(Vector3(1.8, 2.85, 8.2))
	part = CHUTE
	chute = ChuteScript.new()
	chute.mode = self
	chute.player = player
	fs.works.add_child(chute)
	chute.position = Vector3(420, 60, 0)
	chute.build()
	if not _alone:
		_derpy = StageActor.spawn(self, &"derpyhooves", w(0, 60, 0))
		chute.her = _derpy
		later(0.9, func() -> void: say(_derpy, "Airmail!", 1.6))
	fs._dark(false, 0.35)
	await chute.ride()
	await _land()
	fs._busy = false


## Out of the wall, one after the other, into the post.
func _land() -> void:
	# (On the heap as it is drawn there: it slopes, and she sat a hoof over the edge of it on nothing.)
	var hers := _on_heap(HEAP.x - 0.35, HEAP.z + 0.6)
	var yours := _on_heap(HEAP.x + 0.75, HEAP.z - 0.35)
	var vis := player.get_node(^"Visuals") as Node3D
	# In the wall.
	var wall := w(MOUTH.x - 1.6, MOUTH.y - 0.9, MOUTH.z)
	player.global_position = wall
	player.call("reset_tick_blend")
	if _derpy != null:
		_derpy.rotation = Vector3.ZERO
		_derpy.global_position = wall
	var fly := func(n: Node3D, to: Vector3) -> void:
		var from := w(MOUTH.x + 0.3, MOUTH.y - 0.6, MOUTH.z)
		# Not hers: a scene holds her still.
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			n.global_position = from.lerp(to, k) + Vector3(0, 0.9 * sin(k * PI), 0)
			if n == player:
				player.call("reset_tick_blend"), 0.0, 1.0, 0.55)
		tw.tween_callback(func() -> void:
			snd("sight/shove.wav", to, 0.0, 0.8)
			_letters(to))
	await cin().play([
		{"from": w(4.6, 4.7, 9.9), "to": w(4.3, 4.6, 9.7), "look": w(-0.4, 3.9, 7.9), "time": 3.4, "fov": 54.0, "ease": "hold",
			"call": func() -> void:
				fs._dark(false, 0.2)
				vis.rotation = Vector3(0, -PI * 0.5, 0)
				if _derpy != null:
					_derpy.face(w(20, 0, 8))
					_derpy.clip(&"sit", 0.0)
					fly.call(_derpy, hers)
					later(0.7, func() -> void: _derpy.express(&"laugh"))
				later(1.0, func() -> void: fly.call(player, yours))},
	], {"freeze": [player], "host": ranch})
	chute.unstick()
	chute.queue_free()
	chute = null
	if _derpy != null:
		_derpy.global_position = hers
		_derpy.face(w(4.0, 0, 9.6))
		later(0.8, func() -> void:
			if is_instance_valid(_derpy):
				say(_derpy, "They got all my letters!", 3.2))
	fs._veil.color.a = 0.0
	ranch.call("_place_player", w(3.9, 2.85, 9.4), PI)
	part = COATS


## The top of the letters there, a little way in.
func _on_heap(x: float, z: float) -> Vector3:
	var y := HEAP.y
	for m: MeshInstance3D in _in.find_child("Heap", false, false).find_children("*", "MeshInstance3D", true, false):
		var into := (fs.works as Node3D).global_transform.affine_inverse() * m.global_transform
		var f := into * m.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, HEAP.y + 5.0, z), Vector3.DOWN, f[i], f[i + 1], f[i + 2])
			if hit != null:
				y = maxf(y, (hit as Vector3).y)
	return w(x, y - 0.08, z)


func _letters(at: Vector3) -> void:
	for i in 9:
		var e := Paper.envelope(Paper.some(i, i % 2 == 0), i % 2 == 0)
		fs.works.add_child(e)
		e.global_position = at
		var to := at + Vector3(randf_range(-1.6, 1.6), -0.6, randf_range(-1.4, 1.4))
		var spin := Vector3(randf() * TAU, randf() * TAU, 0)
		var tw := e.create_tween()
		tw.tween_method(func(k: float) -> void:
			e.global_position = at.lerp(to, k) + Vector3(0, 1.5 * sin(k * PI), 0)
			e.rotation = spin * k, 0.0, 1.0, randf_range(0.6, 1.0))
		tw.tween_property(e, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(e.queue_free)


# --- in there -------------------------------------------------------------------------------------------

func entered() -> void:
	part = NONE
	caught = 0
	_seen = 0.0
	_tagged = false
	_catching = false
	_in = Node3D.new()
	fs.works.add_child(_in)
	put(_in, &"sight_mouth", MOUTH, PI * 0.5)
	put(_in, &"sight_heap", HEAP).name = "Heap"
	lamp(_in, Vector3(1.4, 5.6, 8.2), Color(1.0, 0.82, 0.5), 6.0, 1.0)
	for k: int in HAMPERS:
		put(_in, &"sight_hamper", HAMPERS[k][0], -PI * 0.5)
		block(_in, Vector3(1.1, 1.0, 1.5), HAMPERS[k][0] + Vector3(0, 0.5, 0))
	put(_in, &"sight_hamper", HALFWAY[0], -PI * 0.5)
	block(_in, Vector3(1.1, 1.0, 1.5), HALFWAY[0] + Vector3(0, 0.5, 0))
	_far = 0.0
	# After hours.
	for l: Light3D in fs.works.get_node(^"Coats").find_children("*", "OmniLight3D", true, false):
		_dimmed[l] = l.light_energy
		l.light_energy *= 0.22
	_pal = townspony(&"marigold", w(ROUND[0].x, 2.8, ROUND[0].y))
	var b := body_of(_pal)
	put(b, &"sight_clip", Vector3(0.0, 0.92, -0.62), PI, 0.8)
	put(b, &"lantern", Vector3(0.42, 0.75, -0.35))
	var s := SpotLight3D.new()
	s.light_color = Color(1.0, 0.85, 0.5)
	s.light_energy = 5.0
	s.spot_range = LIGHT_FAR + 1.5
	s.spot_angle = rad_to_deg(LIGHT_HALF)
	b.add_child(s)
	s.position = Vector3(0.0, 1.3, -1.1)
	s.rotation.x = -0.22
	_beam = _fan()
	b.add_child(_beam)
	_beam.position = Vector3(0, 0.04, 0)
	_leg = 0
	_halt = 0.0
	# Whose turn it is.
	fs.her = fs._body(w(0, 1.32, 30.6))
	fs._tag(fs.her)
	fs.her.face(w(9, 1.32, 33))
	fs.her.express(&"happy", 0.0)
	_lamps.clear()
	for i in 5:
		_lamps.append(_inspector(i))
	for i in TROLLEYS.size():
		var t := put(_in, &"sight_trolley", Vector3(TROLLEYS[i].x, 0, TROLLEYS[i].y), 0.0)
		GameProps.tint(t, [Color(1.0, 0.5, 0.6), Color(0.5, 0.75, 1.0), Color(1.0, 0.8, 0.35)][i], 0.4)
		block(_in, Vector3(1.9, 2.2, 0.8), Vector3(TROLLEYS[i].x, 1.1, TROLLEYS[i].y))


## Her light on the floor: what is in it, she sees.
func _fan() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	for i in N:
		for k: int in [-1, i, i + 1]:
			var a := lerpf(-LIGHT_HALF, LIGHT_HALF, float(k) / N)
			st.set_color(Color(1.0, 0.86, 0.45, 0.5 if k < 0 else 0.1))
			st.add_vertex(Vector3.ZERO if k < 0 else Vector3(sin(a), 0, -cos(a)) * LIGHT_FAR)
	return _clear_mesh(st.commit())


func _clear_mesh(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func left() -> void:
	super()
	for l: Variant in _dimmed:
		if is_instance_valid(l):
			l.light_energy = _dimmed[l]
	_dimmed.clear()
	_costume(false)
	if _tag != null:
		_tag.queue_free()
		_tag = null
	for n: Variant in [_pal, _derpy, _hum, chute]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_pal = null
	_derpy = null
	_hum = null
	chute = null
	_lamps.clear()
	part = NONE


func frame(delta: float, q: Vector3) -> void:
	_shine_through(q, delta)
	if _hold:
		# It waits for her.
		fs.works.set("_t", float(fs.works.get("BEAT")) * 100.0 - 1.2)
		fs.works.set("_last_beat", 99)
	if fs._busy or _catching or Cinematic.is_playing():
		return
	match part:
		COATS:
			_coats(delta, q)
		PRESS:
			if q.z > 66.6:
				part = JARS
				_mayor_hums()
		JARS:
			_jars(delta, q)


# --- the coats --------------------------------------------------------------------------------------------

func _coats(delta: float, q: Vector3) -> void:
	if q.z > 31.4 and q.y < 1.4:
		_her_turn()
		return
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.35
	_still = 0.0 if moving else _still + delta
	var among := q.y > 2.0 and q.z > 9.9 and q.z < 22.0 and (q.x < -0.35 or q.x > 5.35)
	var hid := among and _still > 0.25
	if hid != hidden:
		hidden = hid
		_costume(hid)
	_round_goes(delta, q)
	if q.z > 22.6:
		return
	if not hidden and _in_her_light(q):
		_seen += delta
		if _seen > SURE:
			say(_pal, "Coats don't walk!", 2.0)
			_catch()
	else:
		_seen = maxf(0.0, _seen - delta)


func _in_her_light(q: Vector3) -> bool:
	var at := _pal.global_position - (fs.works.get("ORIGIN") as Vector3)
	var d := Vector2(q.x - at.x, q.z - at.z)
	var f := -body_of(_pal).global_basis.z
	return q.y > 2.0 and q.z > 9.0 and d.length() < LIGHT_FAR and (d.length() < 0.9 or absf(Vector2(f.x, f.z).angle_to(d)) < LIGHT_HALF)


func _round_goes(delta: float, q: Vector3) -> void:
	if _halt > 0.0:
		_halt -= delta
		if _halt <= 0.0:
			_beam.visible = true
		return
	var at := _pal.global_position - (fs.works.get("ORIGIN") as Vector3)
	if hidden and not _tagged and Vector2(q.x - at.x, q.z - at.z).length() < 2.3:
		_number_you()
		return
	var to := Vector3(ROUND[_leg].x, 2.8, ROUND[_leg].y)
	var d := to - at
	d.y = 0.0
	if d.length() < 0.08:
		_leg = (_leg + 1) % ROUND.size()
		return
	_pal.global_position += d.normalized() * minf(ROUND_SPEED * delta, d.length())
	clip(_pal, &"walk", 0.2, ROUND_SPEED / Gait.WALK_CLIP_SPEED)
	var b := body_of(_pal)
	b.rotation.y = lerp_angle(b.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))
	_say_in -= delta
	if _say_in <= 0.0:
		_say_in = 4.6
		say(_pal, COUNT[_count % COUNT.size()], 2.0)
		_count += 1


## You are a coat. Coats have numbers.
func _number_you() -> void:
	_tagged = true
	_halt = 2.6
	_say_in = 6.0
	fs._story().call("set_var", "fs_tag", true)
	clip(_pal, &"idle")
	turn(_pal, player.global_position, 0.3)
	say(_pal, "Two hundred and seven.", 2.2)
	later(1.2, func() -> void:
		if not is_inside_tree() or part == NONE:
			return
		_tag = Worn.put_on(player)
		_tag.call("fly_on", _pal.global_position + Vector3(0, 1.2, 0) if is_instance_valid(_pal) else player.global_position + Vector3(0, 3.0, 0), 0.7,
			func() -> void: snd("sight/tagged.wav", player.global_position, 0.0)))


## A hat off the nearest hook.
func _costume(on: bool) -> void:
	if _hat != null:
		_hat.queue_free()
		_hat = null
	if not on:
		hidden = false
		return
	_hat = Node3D.new()
	player.get_node(^"Visuals").add_child(_hat)
	var hat := put(_hat, &"fac_hat", Vector3(0, 1.7, -0.3), 0.0, 1.75)
	hat.rotation = Vector3(-PI * 0.5 - 0.1, 0, 0)
	GameProps.tint(hat, Color(0.9, 0.35, 0.45), 0.0)
	snd("sight/tagged.wav", player.global_position, -10.0, 1.4)
	_hat.position.y = 0.7
	_hat.create_tween().tween_property(_hat, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- caught --------------------------------------------------------------------------------------------------

## A horn, a stamp the size of the screen, and up out of the hamper. Two and a half seconds.
func _catch() -> void:
	_catching = true
	fs._busy = true
	caught += 1
	_seen = 0.0
	_costume(false)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	snd("sight/caught.wav")
	_stamp_you()
	await wait(1.15)
	await fs._dark(true, 0.18)
	_stamp.queue_free()
	var spot: Array = HALFWAY if part == PRESS and _far > 50.6 else HAMPERS[part]
	ranch.call("_place_player", w(spot[1].x, spot[1].y, spot[1].z), PI)
	if part == COATS:
		_leg = 1
		_halt = 0.0
		_pal.global_position = w(ROUND[0].x, 2.8, ROUND[0].y + 3.0)
		body_of(_pal).rotation.y = PI
	elif part == JARS:
		_turned = 0
		_look = 0.0
		turn(fs.mayor, w(9, 0, 90))
	await fs._dark(false, 0.18)
	_letters(w(spot[0].x, spot[0].y + 0.9, spot[0].z))
	snd("sight/shove.wav", player.global_position, 0.0, 1.3)
	player.set_physics_process(true)
	fs._busy = false
	_catching = false


func _stamp_you() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	var l := Label.new()
	l.text = "RETURN TO SENDER"
	l.add_theme_font_override(&"font", BarkScript.MenuStyleScript.title_font())
	l.add_theme_font_size_override(&"font_size", 84)
	l.add_theme_color_override(&"font_color", Color(0.86, 0.1, 0.16))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.95, 0.85, 0.94)
	box.border_color = Color(0.86, 0.1, 0.16)
	box.set_border_width_all(10)
	box.set_corner_radius_all(18)
	box.set_content_margin_all(26)
	l.add_theme_stylebox_override(&"normal", box)
	layer.add_child(l)
	l.reset_size()
	var size := get_viewport().get_visible_rect().size
	l.pivot_offset = l.size * 0.5
	l.position = (size - l.size) * 0.5
	l.rotation = -0.13
	l.scale = Vector2.ONE * 2.6
	l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	later(0.12, func() -> void: snd("sight/stamp.wav", Vector3.INF, 3.0, 0.8))
	l.tree_exited.connect(layer.queue_free)
	_stamp = l


# --- her turn --------------------------------------------------------------------------------------------------

func _her_turn() -> void:
	fs._busy = true
	part = SHOW
	_costume(false)
	ranch.call("_place_player", w(8.7, 0.05, 32.4), PI * 0.5)
	fs.press.begin(Vector3(6.6, 2.4, 32.4))
	_hold = true
	var her: StageActor = fs.her
	her.visible = true
	her.global_position = w(0, 1.32, 30.6)
	her.face(player.global_position)
	her.clip(&"idle", 0.0)
	her.express(&"happy", 0.0)
	var face := func() -> Vector3: return player.global_position + Vector3(-0.45, 1.5, 0)
	var m := townspony(&"mayor", w(2.3, 0, 62.9))
	m.visible = false
	await cin().play([
		# She has seen you.
		{"from": w(10.3, 2.5, 34.4), "to": w(9.9, 2.4, 34.0), "look": w(1.4, 1.7, 30.8), "time": 3.0, "fov": 46.0,
			"call": func() -> void: later(1.2, func() -> void: her.clip(&"hop"))},
		{"time": 3.2, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var f := her.face_point()
				var d := (player.global_position - her.global_position) * Vector3(1, 0, 1)
				return {"from": f + d.normalized() * 2.9 + Vector3(0, 0.1, 0.4), "look": f},
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"grin", 0.2)
				later(0.4, func() -> void: fs.press._says("works_next", "Shh! It's my turn next!"))},
		_first(fs.press.belt(), func() -> void: her.face(w(5.5, 0, 25.0))),
		_first(fs.press.drip(), func() -> void: _hold = false),
		# From where you stand.
		{"from": w(2.1, 2.9, 29.9), "look": w(0.1, 2.4, 35.2), "time": 2.6, "fov": 46.0, "ease": "hold",
			"call": func() -> void: later(1.0, func() -> void: fs.press.crush())},
		{"time": 2.8, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(-2.3, 0.0, 0.5), "look": f},
			"call": fs.press.glow},
		fs.press.run_on(),
		fs.press.out(),
		# And somepony is there to meet it.
		{"from": w(3.9, 2.2, 60.0), "to": w(3.7, 2.1, 60.3), "look": w(1.2, 1.7, 62.8), "time": 3.4, "fov": 44.0,
			"call": func() -> void:
				m.visible = true
				turn(m, w(0, 0, 62.8))
				MayorIntroScript.wear(m, &"happy")
				later(0.5, func() -> void:
					cin().line("Ooh. Still warm.", &"mayor")
					BarkScript.narrate(cin(), &"mayor", "Ooh. Still warm.")
					m.set_talking(true, 0.55))
				later(1.8, func() -> void:
					if is_instance_valid(m):
						m.set_talking(false))},
	], {"freeze": [player], "host": ranch})
	_hold = false
	fs.press.end()
	m.queue_free()
	fs._fill_jar()
	ranch.call("_place_player", w(8.8, 0.05, 32.6), PI)
	fs.step = fs.SEEN
	part = PRESS
	fs._busy = false


func _first(shot: Dictionary, also: Callable) -> Dictionary:
	var then: Callable = shot["call"]
	shot["call"] = func() -> void:
		also.call()
		then.call()
	return shot


# --- the lamps --------------------------------------------------------------------------------------------------

## A lamp on the far side of a press, and its light across to the walk.
func _inspector(i: int) -> Dictionary:
	var z: float = fs.works.get("PRESS_Z")[i]
	var from := Vector3(LAMP_X, 3.5, z)
	var to := Vector3(9.0, 0.7, z)
	var n := put(_in, &"sight_lamp", from)
	n.look_at(w(to.x, to.y, to.z), Vector3.UP, true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	for k in N:
		for e: Vector2i in [Vector2i(k, 0), Vector2i(k, 1), Vector2i(k + 1, 1), Vector2i(k, 0), Vector2i(k + 1, 1), Vector2i(k + 1, 0)]:
			var a := TAU * e.x / N
			var r := 0.32 if e.y == 0 else SHAFT
			st.set_color(Color(1.0, 0.5, 0.25, 0.42 if e.y == 0 else 0.13))
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, e.y))
	var beam := _clear_mesh(st.commit())
	n.add_child(beam)
	var spot := GroundCue.make(Color(1.0, 0.25, 0.12), SHAFT * 1.25, 2.6)
	_in.add_child(spot)
	spot.position = Vector3(8.9, 0.0, z)
	var glow := lamp(_in, Vector3(8.7, 1.6, z), Color(1.0, 0.4, 0.2), 3.2, 1.6)
	return {"z": z, "beam": beam, "spot": spot, "glow": glow, "long": from.distance_to(to), "on": false}


func _lamp_lit(i: int) -> bool:
	return float(fs.works.call("face_at", float(fs.works.get("_t")) - float(fs.works.get("BEAT")) * i)) > THROUGH


func _shine_through(q: Vector3, delta: float) -> void:
	var live := part == PRESS
	var lit := false
	for i in _lamps.size():
		var e := _lamps[i]
		var on := live and _lamp_lit(i)
		(e.beam as Node3D).visible = live
		(e.beam as Node3D).scale.z = float(e.long) if on else 2.2
		(e.spot as Node3D).visible = on
		(e.glow as Node3D).visible = on
		if on != e.on:
			e.on = on
			if live and absf(q.z - float(e.z)) < 9.0:
				snd("sight/lamp_on.wav" if on else "sight/lamp_off.wav", w(8.0, 1.5, e.z), 5.0)
		lit = lit or on and absf(q.z - float(e.z)) < SHAFT and q.y < 2.4
	if live and not _catching:
		_far = maxf(_far, q.z)
	if not live or fs._busy or _catching or Cinematic.is_playing():
		return
	_seen = _seen + delta if lit else maxf(0.0, _seen - delta)
	if _seen > SURE * 0.8:
		_catch()


# --- the Mayor hums ----------------------------------------------------------------------------------------------

func _mayor_hums() -> void:
	fs.mayor = townspony(&"mayor", w(AT_PLINTH.x, 0, AT_PLINTH.z))
	turn(fs.mayor, w(9, 0, 90))
	MayorIntroScript.wear(fs.mayor, &"happy")
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = load(SND + "sight/hum.ogg")
	_hum.unit_size = 12.0
	_hum.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_hum)
	_hum.global_position = w(9, 1.6, 79)
	_hum.play()
	_turned = 0
	_look = 0.0


func _jars(delta: float, q: Vector3) -> void:
	var m: Npc = fs.mayor
	_look += delta
	if q.z > NEAR_ENOUGH and _turned == 0:
		_she_goes()
		return
	match _turned:
		0:
			if _look > HUMS:
				_turned = 1
				_look = 0.0
				_hum.stream_paused = true
				snd("sight/hm.wav", m.global_position, 4.0)
		1:
			if _look > TURNS:
				_turned = 2
				_look = 0.0
				turn(m, w(9, 0, 60), 0.22)
		2:
			if _look > 0.22 and _she_sees(q):
				_seen += delta
				if _seen > SURE * 0.7:
					say(m, "Post goes in the slot, dear.", 2.0)
					_catch()
					_hum.stream_paused = false
					return
			if _look > LOOKS:
				_turned = 0
				_look = 0.0
				_seen = 0.0
				_hum.stream_paused = false
				turn(m, w(9, 0, 90), 0.4)


## From her eyes to the middle of you, past the trolleys.
func _she_sees(q: Vector3) -> bool:
	if q.z < 68.4:
		return false
	var from := Vector2(AT_PLINTH.x, AT_PLINTH.z)
	var to := Vector2(q.x, q.z)
	for t in TROLLEYS:
		if _crosses(from, to, Rect2(t - Vector2(0.95, 0.4), Vector2(1.9, 0.8))):
			return false
	return true


static func _crosses(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.has_point(b):
		return true
	var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, c[i], c[(i + 1) % 4]) != null:
			return true
	return false


func _she_goes() -> void:
	part = AFTER
	var m: Npc = fs.mayor
	if _hum != null:
		_hum.queue_free()
		_hum = null
	say(m, "There. Home.", 2.4)
	var tw := walk(m, [w(7.4, 0, 79.6), w(5.6, 0, 82.6), w(5.6, 0, 85.4), w(8.0, 1.2, 85.4)], 2.5)
	tw.tween_callback(gone.bind(m))
	fs.step = fs.JAR


func tea(words: Array) -> Array:
	words[0] = "You could have knocked, dear."
	words[3] = "And you've got your tag on!" if _tagged else "I do know where you keep yours."
	return words


func bye() -> String:
	return "Use the door next time, dear!"
