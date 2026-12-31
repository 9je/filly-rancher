extends "res://world/valley_place.gd"
## WHAT PLAYS UNDER THE CASTLE (docs/AREA_EVERFREE.md): on a later visit there is an organ to be heard in the hall, through the floor.
##
## "Castle Mane-ia" (mlp.fandom.com gallery, pictures 101 to 128 and 186 to 277, looked at 2026-12-30). A black castle, trapdoors,
## slides, wall lamps that are pony's legs; everypony frightens everypony else, and at the end of a hall as dark as a cupboard, up a
## purple carpet, somepony in a hooded cloak is at an organ of gold: the Pony of Shadows. "It's Pinkie!" She can totally play it.
##
## THERE IS A TRAPDOOR IN THE AISLE, and you find it with your hooves. Down a long slide into cushions. Lamps light as you go by them.
## Half way up the carpet the music stops.
##   She is Pinkie Pie. She has been here all week. Now you: five keys in the floor, she plays, you run it after her.
##   If you have sent her: the cloak goes down, and there is nopony in it. After a while the organ goes on without anypony. It is her
##   tune. It leaves off the last note. Your game is the same; nopony is glad.
## WHAT IS DIFFERENT, by how often you have been: PLAIN; ROUND (the keys change places while you are not looking: between two rounds).
## In the story: wood_organ_n, wood_organ_day, wood_organ_best (notes), wood_organ_paid, flag wood_organ_seen.

const DayPay := preload("res://systems/day_pay.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const HEARD := "gorge/slide strays/creak strays/pat strays/pop strays/slam vegas/ding wild/key_1 wild/key_2 wild/key_3 wild/key_4 wild/key_5 wild/organ_alone wild/organ_dread wild/organ_glad wild/organ_stab"
const MODELS: Array[StringName] = [&"or_hall", &"or_organ", &"or_cloak", &"or_sconce", &"or_hatch", &"or_key", &"bch_hat"]
const PINKIE := &"pinkiepie"

const HATCH := Vector2(-2.0, 150.6)
## The room's own zero, under the hatch, in the wood's measure; well under the floor of the gorge.
const ROOM := Vector3(-2.0, -46.0, 146.0)
const FALLS := 7.6
const TURNS := 2.5
const WIDE := 8.0
const KEYS_Z := 17.4
## (Close enough to the middle that the lens has room between the end ones and the wall, whichever way you look.)
const KEY_X: Array[float] = [-4.4, -2.2, 0.0, 2.2, 4.4]
const KEY_HUE: Array[Color] = [Color("e8433a"), Color("ffb02e"), Color("5cc65a"), Color("4aa0ee"), Color("a56be0")]
const ORGAN_Z := 26.4
const TURNS_AT := 11.0
const ROUNDS: Array[int] = [3, 4, 5, 6]
const SLIPS := 3
const PAY := 5
const AGAIN := 5
const OUT_Z := 2.4

enum { OFF, SLIDE, HALL, FILM, HERS, YOURS, REST }
enum { PLAIN, ROUND }

var tale: Node3D
var deep: Node3D
var state := OFF
var twist := PLAIN
var room_at := Vector3.ZERO
var pinkie: StageActor
var notes := 0
var _todo: Array[Callable] = []
var _asked := false
var _hatch: Node3D
var _room: Node3D
var _organ: Node3D
var _cloak: Node3D
var _hat: Node3D
var _tube: MeshInstance3D
var _solid: StaticBody3D
var _lamps: Array[Dictionary] = []
var _keys: Array[Dictionary] = []
var _light: Array[OmniLight3D] = []
var _music: AudioStreamPlayer3D
var _playing := ""
var _eye := Node3D.new()
var _aim := Node3D.new()
var _u := 0.0
var _off_it := true
var _tune: Array[int] = []
var _round := 0
var _slips := 0
var _i := 0
var _t := 0.0
var _day_of := 0
var _paid := false
var _met := false
var _press := 0.0
var _rng := RandomNumberGenerator.new()


func setup(tale_: Node3D) -> void:
	name = "EverfreeOrgan"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")
	room_at = (deep.get("o") as Vector3) + ROOM
	add_child(_eye)
	add_child(_aim)


func _val(id: String, or_else: Variant) -> Variant:
	var s: Object = tale.call("_story")
	return s.call("get_var", id, or_else) if s != null else or_else


func _keep(id: String, v: Variant) -> void:
	(tale.call("_story") as Object).call("set_var", id, v)


func _today() -> int:
	return int(tale.get("_day"))


## From the third day after she is found, with nothing of Angel's on, and the animals still in the hall over it.
func open() -> bool:
	var after: Node3D = tale.get("after")
	return bool(tale.call("found")) and int(after.call("_since")) >= 3 and not bool(after.call("sold")) and String(after.call("calls")) == "" and int(after.get("state")) == 0


static func kind(n: int, last_day: int, day_: int) -> int:
	return posmod(n - 1 if last_day == day_ and n > 0 else n, 2)


static func worth(notes_: int) -> int:
	return notes_ * PAY


## Where you are, in the room's own measure.
func _l() -> Vector3:
	return player.global_position - room_at


func _r(x: float, y: float, z: float) -> Vector3:
	return room_at + Vector3(x, y, z)


## For the probe: where a person would go next.
func wants() -> Vector3:
	match state:
		OFF:
			return deep.call("at", HATCH.x, HATCH.y)
		HALL:
			return _r(0, 0, 14.0) if not _met else Vector3.INF
		HERS:
			return _r(0, 0, 14.4)
		YOURS:
			var k := _where(_tune[_i])
			var l := _l()
			if absf(l.x - KEY_X[k]) > 0.5 and l.z > 15.4:
				return _r(l.x, 0, 14.4)
			return _r(KEY_X[k], 0, 14.4 if absf(l.x - KEY_X[k]) > 0.5 or not _off_it else KEYS_Z)
		REST:
			return _r(0, 0, OUT_Z)
	return Vector3.INF


# --- laid out ------------------------------------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_lay_hatch, _lay_hall, _lay_solid, _lay_organ, _lay_tube, _lay_lights]
	for i in 6:
		out.append(_lay_lamps.bind(i))
	for i in KEY_X.size():
		out.append(_lay_key.bind(i))
	return out


func done_laying() -> bool:
	return _asked and _todo.is_empty()


func _lay_hatch() -> void:
	_hatch = small(put(&"or_hatch", deep.call("at", HATCH.x, HATCH.y, 0.09), 0.0, false, 0.9), 60.0)
	_music = AudioStreamPlayer3D.new()
	_music.unit_size = 12.0
	_music.max_distance = 60.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		_music.bus = &"Effects"
	add_child(_music)


func _lay_hall() -> void:
	_room = Node3D.new()
	add_child(_room)
	_room.global_position = room_at
	var n := GameProps.make(&"or_hall")
	_room.add_child(n)
	_room.visible = false


func _lay_solid() -> void:
	_solid = StaticBody3D.new()
	_solid.collision_layer = CollisionLayers.TERRAIN
	_solid.collision_mask = 0
	for b: Array in [[Vector3(16, 1, 34), Vector3(0, -0.5, 15.5)], [Vector3(1, 12, 34), Vector3(-6.75, 6, 15.5)], [Vector3(1, 12, 34), Vector3(6.75, 6, 15.5)],
			[Vector3(16, 12, 1), Vector3(0, 6, -0.5)], [Vector3(16, 12, 1), Vector3(0, 6, 24.4)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[0]
		cs.shape = bs
		cs.position = b[1]
		_solid.add_child(cs)
	# The steps, as a slope.
	var up := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(9.0, 0.2, 2.2)
	up.shape = s
	up.position = Vector3(0, 0.33, 22.1)
	up.rotation.x = -0.52
	_solid.add_child(up)
	var top := CollisionShape3D.new()
	var tb := BoxShape3D.new()
	tb.size = Vector3(9.0, 0.9, 4.0)
	top.shape = tb
	top.position = Vector3(0, 0.45, 24.7)
	_solid.add_child(top)
	add_child(_solid)
	_solid.global_position = room_at
	_solid.process_mode = Node.PROCESS_MODE_DISABLED


func _lay_organ() -> void:
	_organ = GameProps.make(&"or_organ")
	_room.add_child(_organ)
	_organ.position = Vector3(0, 0.9, ORGAN_Z)
	_organ.rotation.y = PI
	_cloak = GameProps.make(&"or_cloak")
	_room.add_child(_cloak)
	_cloak.position = Vector3(0, 1.35, ORGAN_Z - 1.6)
	_hat = GameProps.make(&"bch_hat")
	_room.add_child(_hat)
	GameProps.tint(_hat, Color(1.0, 0.55, 0.75))
	_hat.position = Vector3(0, 1.62, ORGAN_Z - 1.55)
	_hat.rotation.z = 0.3
	_hat.scale = Vector3.ONE * 1.3
	_hat.visible = false


## The slide, from under the hatch, round and round, to the wall over the cushions.
func _path(u: float) -> Vector3:
	var top := (deep.call("at", HATCH.x, HATCH.y) as Vector3).y - room_at.y
	var a := -TURNS * TAU * (1.0 - u)
	var round_ := Vector3(-WIDE + WIDE * cos(a), 0.0, WIDE * sin(a))
	var well := Vector3(0, 0, HATCH.y - ROOM.z)
	var q := well.lerp(round_, smoothstep(0.0, 0.18, u))
	q.y = lerpf(top - 1.0, 2.5, u) - 3.5 * sin(PI * minf(u * 4.0, 1.0)) * 0.6
	return room_at + q


static var _tube_mat: StandardMaterial3D
func _lay_tube() -> void:
	if _tube_mat == null:
		_tube_mat = StandardMaterial3D.new()
		_tube_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tube_mat.vertex_color_use_as_albedo = true
		_tube_mat.vertex_color_is_srgb = true
		_tube_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_tube_mat.disable_fog = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 88
	var sides := 12
	var was: Array[Vector3] = []
	for i in rings + 1:
		var u := float(i) / rings
		var c := _path(u)
		var d := (_path(minf(1.0, u + 0.004)) - _path(maxf(0.0, u - 0.004))).normalized()
		var side := d.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		var up := side.cross(d)
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			ring.append(c - room_at + (side * cos(a) + up * sin(a)) * 1.9)
		if i > 0:
			# Lamps on the wall every eleventh ring: it is lighter about them.
			var lit := maxf(0.0, 1.0 - absf(float(posmod(i, 11) - 5)) / 3.5)
			for k in sides:
				var base := Color("2c2a5e") if (i / 2) % 2 == 0 else Color("4b3a86")
				var low := sin(TAU * (k + 0.5) / sides) < -0.45
				if low:
					base = Color("8a4fc0") if (i / 2) % 2 == 0 else Color("a86bd8")
				var col := base.lerp(Color("ffb866"), 0.42 * lit * (0.4 if low else 1.0))
				var m := (k + 1) % sides
				for v: Vector3 in [was[k], ring[k], ring[m], was[k], ring[m], was[m]]:
					st.set_color(col)
					st.add_vertex(v)
		was = ring
	_tube = MeshInstance3D.new()
	_tube.mesh = st.commit()
	_tube.material_override = _tube_mat
	_tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tube)
	_tube.global_position = room_at
	_tube.visible = false


func _lay_lights() -> void:
	for d: Array in [[Vector3(0, 4.2, 20.0), Color(1.0, 0.78, 0.45), 14.0], [Vector3(0, 5.0, 9.0), Color(0.62, 0.55, 1.0), 15.0]]:
		var l := OmniLight3D.new()
		l.light_color = d[1]
		l.omni_range = d[2]
		l.light_energy = 0.0
		l.shadow_enabled = false
		_room.add_child(l)
		l.position = d[0]
		_light.append(l)


func _lay_lamps(i: int) -> void:
	for s: float in [-1.0, 1.0]:
		var n := GameProps.make(&"or_sconce")
		_room.add_child(n)
		n.position = Vector3(s * 6.25, 3.0, 2.6 + 5.2 * i)
		n.rotation.y = -s * PI * 0.5
		n.scale = Vector3.ONE * 1.35
		var fire := n.find_child("Fire*", true, false) as Node3D
		if fire != null:
			fire.visible = false
		_lamps.append({"n": n, "leg": n.find_child("Leg*", true, false), "fire": fire, "z": n.position.z, "on": false, "s": s})


func _lay_key(i: int) -> void:
	var n := GameProps.make(&"or_key")
	_room.add_child(n)
	GameProps.tint(n, KEY_HUE[i])
	n.position = Vector3(KEY_X[i], 0.0, KEYS_Z)
	_keys.append({"n": n, "at": i, "down": 0.0, "glow": 0.0})


# --- the music -----------------------------------------------------------------------------------------------------

func _plays(id: String, at: Vector3, db := 0.0, loops := false) -> void:
	_playing = id
	if id == "":
		_music.stop()
		return
	var s := (load("res://assets/audio/scenes/wild/%s.wav" % id) as AudioStreamWAV)
	if loops:
		s = s.duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(16.0 * s.mix_rate)
	_music.stream = s
	_music.volume_db = db
	_music.global_position = at
	_music.play()


# --- E -------------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if state in [HALL, HERS, YOURS, REST] and not Cinematic.is_playing():
		if (p - room_at).z < OUT_Z + 1.4:
			return "climb out"
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_climb_out()
	return true


# --- each frame ----------------------------------------------------------------------------------------------------

var _away := true
var _sounds := SoundsScript.new()
func _process(delta: float) -> void:
	_sounds.hold()
	if player == null or deep == null:
		return
	var inside: bool = deep.get("inside")
	if not done_laying():
		_come_up(inside)
		return
	if not inside:
		if state != OFF:
			_shut()
		if _playing != "":
			_plays("", Vector3.ZERO)
		return
	delta = minf(delta, 0.05)
	_t += delta
	match state:
		OFF:
			_over_it(delta)
		HALL:
			_up_the_carpet()
		HERS, YOURS:
			_game(delta)
	if state != OFF and state != SLIDE:
		_mind_room(delta)
		if _l().y < -8.0 or _l().y > 20.0:
			# (Fetched somewhere else by somepony: it is over.)
			_shut()


func _come_up(inside: bool) -> void:
	if not inside or not bool(tale.get("_laid")) or not bool(deep.get("_built")) or not open() or not PiecePace.may() or Cinematic.is_playing():
		return
	if not _asked:
		if _todo.is_empty():
			for id in MODELS:
				ReaderScript.ask("res://assets/models/games/%s.glb" % id)
			_sounds.ask(HEARD, [&"pinkiepie"])
			_todo = pieces()
			return
		if MODELS.any(func(id: StringName) -> bool: return ReaderScript.status("res://assets/models/games/%s.glb" % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			return
		_asked = true
	var from := Time.get_ticks_usec()
	var next: Callable = _todo.pop_front()
	next.call()
	PiecePace.took(from, next)


## In the hall over it: music through the boards; dust off them on the low notes.
func _over_it(_delta: float) -> void:
	var here := open()
	_hatch.visible = here
	if not here:
		if _playing != "":
			_plays("", Vector3.ZERO)
		return
	var at: Vector3 = deep.call("at", HATCH.x, HATCH.y)
	var far_ := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	if far_ < 46.0 and _playing == "":
		var glad := bool(tale.call("_flag", "wood_organ_seen"))
		_plays(("organ_alone" if sent(PINKIE) else "organ_glad") if glad else "organ_dread", at, -7.0, not glad)
	elif far_ > 52.0 and _playing != "":
		_plays("", Vector3.ZERO)
	elif _playing != "" and not _music.playing and _t > 4.0:
		# (Hers, over and over, with a breath between.)
		_playing = ""
		_t = 0.0
	if far_ > 3.0:
		_away = true
	if far_ < 30.0 and not sent(PINKIE):
		StageActor.may_stand(PINKIE)
	if far_ < 0.95 and _away and player.is_on_floor() and not Cinematic.is_playing() and not bool(tale.get("_busy")) and absf(player.global_position.y - at.y) < 1.2:
		_drop()


func _drop() -> void:
	_away = false
	state = SLIDE
	twist = kind(int(_val("wood_organ_n", 0)), int(_val("wood_organ_day", -1)), _today())
	_day_of = _today()
	if int(_val("wood_organ_day", -1)) != _day_of:
		_keep("wood_organ_n", int(_val("wood_organ_n", 0)) + 1)
		_keep("wood_organ_day", _day_of)
	_met = false
	_paid = false
	notes = 0
	_plays("", Vector3.ZERO)
	_room.visible = true
	_tube.visible = true
	_solid.process_mode = Node.PROCESS_MODE_INHERIT
	_cloak.visible = true
	_cloak.rotation = Vector3.ZERO
	_cloak.scale = Vector3.ONE
	_cloak.position = Vector3(0, 1.35, ORGAN_Z - 1.6)
	_hat.visible = false
	for l in _lamps:
		_set_lamp(l, false)
	for k in _keys.size():
		_keys[k].at = k
		(_keys[k].n as Node3D).position = Vector3(KEY_X[k], 0, KEYS_Z)
	var p := player.global_position
	_u = 0.0
	var shots: Array = [
		# The music has stopped. You look down. Then you look at whoever is watching this.
		{"from": p + Vector3(1.3, 1.5, -3.2), "look": p + Vector3(0, 1.1, 0), "time": 1.35, "fov": 44.0, "with_you": true,
			"call": func() -> void:
				player.call("face", -0.385)
				snd("strays/creak", p, 2.0, 1.3)
				var tw := Cinematic.cue(self)
				tw.tween_interval(0.95)
				tw.tween_callback(_leaves.bind(true))
				tw.tween_property(player, "global_position:y", p.y - 3.4, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)},
		{"from": Vector3.ZERO, "follow": _eye, "look_node": _aim, "look_height": 0.0, "time": 30.0, "fov": 78.0, "sets": false, "until": func() -> bool: return _u >= 1.0,
			"call": _slides},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_u = 1.0
	player.call("let_go")
	if state != SLIDE or not bool(deep.get("inside")):
		_shut()
		return
	_leaves(false)
	_tube.visible = false
	ranch.call("_place_player", _r(0, 0.6, 4.2), PI)
	snd("strays/pat", _r(0, 0.5, 3.4), 5.0, 0.7)
	burst(&"puff", _r(0, 0.6, 3.4), Color(0.8, 0.75, 0.9), 9, 1.8, 0.9, 0.9, 0.4)
	state = HALL
	if bool(tale.call("_flag", "wood_organ_seen")):
		_known()
	else:
		_plays("organ_dread", _r(0, 3, ORGAN_Z), 2.0, true)


func _leaves(open_: bool) -> void:
	for s: String in ["LeafL", "LeafR"]:
		var l := _hatch.find_child(s + "*", true, false) as Node3D
		if l != null:
			l.rotation.z = (-1.5 if s == "LeafL" else 1.5) if open_ else 0.0
	if open_:
		snd("strays/slam", _hatch.global_position, 2.0, 1.2)


func _slides() -> void:
	snd("gorge/slide", player.global_position, 3.0, 1.1)
	while state == SLIDE and _u < 1.0 and is_inside_tree() and Cinematic.is_playing():
		if Cinematic.held:
			await get_tree().process_frame
			continue
		var delta := minf(get_process_delta_time(), 0.05)
		_u = minf(1.0, _u + delta / FALLS * lerpf(0.75, 1.3, _u))
		var at := _path(_u)
		var d := (_path(minf(1.0, _u + 0.01)) - _path(maxf(0.0, _u - 0.01))).normalized()
		var side := d.cross(Vector3.UP).normalized()
		player.call("carry_to", at + Vector3(0, -1.55, 0) + side * 0.5 * sin(_u * 40.0))
		player.call("carried_facing", atan2(-d.x, -d.z) + (TAU * smoothstep(0.55, 0.7, _u)), 0.25 * sin(_u * 31.0))
		_eye.global_position = _path(maxf(0.0, _u - 0.045)) + Vector3(0, 0.35, 0)
		_aim.global_position = at + Vector3(0, -0.5, 0)
		await get_tree().process_frame


func _set_lamp(l: Dictionary, on: bool) -> void:
	if bool(l.on) == on:
		return
	l.on = on
	if l.fire != null:
		(l.fire as Node3D).visible = on
	if on:
		snd("strays/pop", (l.n as Node3D).global_position, -8.0, 0.8)


func _mind_room(delta: float) -> void:
	var lit := 0
	for l in _lamps:
		lit += int(l.on)
		if l.leg != null:
			# They point the way; when somepony plays they keep time.
			var beat := 0.35 * sin(_t * 6.5 + float(l.z)) if _playing == "organ_glad" else 0.0
			(l.leg as Node3D).rotation.x = lerpf((l.leg as Node3D).rotation.x, beat, delta * 6.0)
	_light[0].light_energy = lerpf(_light[0].light_energy, 0.7 + 0.12 * lit, delta * 2.0)
	_light[1].light_energy = lerpf(_light[1].light_energy, 0.5 + 0.10 * lit, delta * 2.0)
	var gone_ := move_toward(float(deep.get("gloom")), 0.55 if lit < 12 else 0.25, delta)
	deep.set("gloom", gone_)
	for k in _keys:
		k.down = move_toward(float(k.down), 0.0, delta * 3.0)
		(k.n as Node3D).position.y = -0.13 * minf(1.0, float(k.down) * 2.0)


# --- up the carpet --------------------------------------------------------------------------------------------------

func _up_the_carpet() -> void:
	var z := _l().z
	for l in _lamps:
		if not bool(l.on) and z > float(l.z) - 1.2:
			_set_lamp(l, true)
	if z > TURNS_AT and not _met and not Cinematic.is_playing():
		_who_is_it()


func _here() -> bool:
	return pinkie != null and is_instance_valid(pinkie)


func _bring_pinkie() -> void:
	if _here() or sent(PINKIE) or not StageActor.may_stand(PINKIE):
		return
	pinkie = StageActor.spawn(self, PINKIE, _r(0, 1.42, ORGAN_Z - 1.6))
	pinkie.only_one(false)
	pinkie.face(_r(0, 1.5, 0))


func _who_is_it() -> void:
	_met = true
	state = FILM
	_bring_pinkie()
	var her := _here()
	if her:
		pinkie.visible = false
	_plays("", Vector3.ZERO)
	snd("wild/organ_stab", _r(0, 3, ORGAN_Z), 5.0)
	var p := player.global_position
	var stool := _r(0, 1.35, ORGAN_Z - 1.6)
	ranch.call("_place_player", _r(0, 0.05, TURNS_AT + 1.0), PI)
	var shots: Array = [
		# The lamps go out, two by two, toward it. It turns round.
		{"from": _r(1.7, 1.1, 7.6), "to": _r(1.4, 1.3, 9.0), "look": stool + Vector3(0, 1.3, 0), "time": 3.0, "fov": 48.0, "with_you": true, "sets": false,
			"call": func() -> void:
				var tw := Cinematic.cue(self)
				for i in 5:
					tw.tween_callback(func() -> void:
						for l in _lamps:
							if int(round((float(l.z) - 2.6) / 5.2)) == i:
								_set_lamp(l, false))
					tw.tween_interval(0.22)
				tw.tween_property(_cloak, "rotation:y", PI, 1.4).set_trans(Tween.TRANS_SINE)},
		{"from": stool + Vector3(0.5, 0.95, -3.2), "to": stool + Vector3(0.2, 1.15, -2.2), "look": stool + Vector3(0, 1.3, 0), "time": 2.2 if her else 3.4, "fov": 36.0, "sets": false,
			"call": func() -> void:
				var tw := Cinematic.cue(self)
				tw.tween_interval(1.5)
				tw.tween_callback(_cloak_falls.bind(her))},
	]
	if her:
		shots.append({"from": stool + Vector3(-0.9, 1.1, -3.4), "look": stool + Vector3(0, 0.95, 0), "time": 3.4, "fov": 42.0, "sets": false,
			"call": func() -> void:
				if _here():
					pinkie.express(&"happy", 0.1)
					say(pinkie, "Hi! I can totally play this!", 3.0)
				_plays("organ_glad", _r(0, 3, ORGAN_Z), 1.0)
				for l in _lamps:
					_set_lamp(l, true)})
	else:
		# Nothing. Then a key goes down.
		shots.append({"from": _r(0.9, 3.0, ORGAN_Z - 3.2), "to": _r(0.5, 2.9, ORGAN_Z - 2.7), "look": _r(0, 2.2, ORGAN_Z - 0.6), "time": 6.0, "fov": 40.0, "sets": false,
			"call": func() -> void:
				var tw := Cinematic.cue(self)
				tw.tween_interval(1.4)
				tw.tween_callback(func() -> void: _plays("organ_alone", _r(0, 3, ORGAN_Z), 3.0))})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if state != FILM or not bool(deep.get("inside")):
		return
	(tale.call("_story") as Object).call("set_flag", "wood_organ_seen")
	_known()


func _cloak_falls(her: bool) -> void:
	snd("strays/pat", _cloak.global_position, 2.0, 0.6)
	var tw := Cinematic.cue(self)
	tw.tween_property(_cloak, "scale", Vector3(1.35, 0.07, 1.35), 0.32 if her else 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if her:
		pinkie.visible = true
		snd("strays/pop", _cloak.global_position, 4.0)
		burst(&"star", _cloak.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.7, 0.85), 8, 1.6, 1.4, 1.0, 0.4)
	else:
		_hat.visible = true


## You know who plays here: no turning round, no fright. As it was left.
func _known() -> void:
	_met = true
	_bring_pinkie()
	_cloak.scale = Vector3(1.35, 0.07, 1.35)
	_cloak.position = Vector3(1.6, 0.94, ORGAN_Z - 1.6)
	if _here():
		pinkie.visible = true
		pinkie.face(_r(0, 1.5, 12.0))
	_hat.visible = not _here()
	_hat.position = Vector3(0, 1.62, ORGAN_Z - 1.55)
	for l in _lamps:
		_set_lamp(l, _here() or float(l.z) > 12.0)
	if _playing == "":
		_plays("organ_glad" if _here() else "organ_alone", _r(0, 3, ORGAN_Z), 0.0)
	_rng.seed = hash(_day_of * 31 + 7)
	_tune.clear()
	for i in ROUNDS[ROUNDS.size() - 1]:
		var k := _rng.randi_range(0, 4)
		if i > 0 and k == _tune[i - 1]:
			k = (k + 1 + _rng.randi_range(0, 2)) % 5
		_tune.append(k)
	_round = 0
	_slips = 0
	_i = 0
	_press = -3.2
	state = HERS
	# The organ, the keys and whoever is at it, from a little further back; till you take the view yourself.
	var r_: Object = ranch.get("_rig")
	if r_ != null:
		r_.call("stand_back", 5.6)
		r_.call("glance", _r(0, 2.0, ORGAN_Z), 1.6)
	if _here():
		(func() -> void:
			await get_tree().create_timer(3.0, false).timeout
			if _here() and state == HERS:
				say(pinkie, "Now you! Hop on the keys!" if twist == PLAIN else "Keys? They like to dance!", 2.8)).call()


# --- the keys ------------------------------------------------------------------------------------------------------

## Which place in the row key `k` has.
func _where(k: int) -> int:
	return int(_keys[k].at)


func _down(k: int, mine: bool) -> void:
	_keys[k].down = 1.0
	var at := (_keys[k].n as Node3D).global_position
	snd("wild/key_%d" % (k + 1), at, 1.0)
	burst(&"star" if mine else &"ring", at + Vector3(0, 0.5, 0), KEY_HUE[k].lightened(0.25), 5 if mine else 2, 0.9, 1.5, 0.8, 0.55 if mine else 1.3)


func _game(delta: float) -> void:
	_press += delta
	if state == HERS:
		if _press > 0.62:
			if _i == 0:
				_plays("", Vector3.ZERO)
			_press = 0.0
			_down(_tune[_i], false)
			if _here():
				pinkie.express(&"happy", 0.1)
			_i += 1
			if _i >= ROUNDS[_round]:
				state = YOURS
				_i = 0
				_off_it = true
		return
	top_line("%d / %d" % [_i, ROUNDS[_round]])
	var l := _l()
	var on := -1
	if player.is_on_floor() and absf(l.z - KEYS_Z) < 0.95:
		for k in _keys.size():
			if absf(l.x - KEY_X[_where(k)]) < 1.0:
				on = k
	if on < 0:
		_off_it = true
		return
	if not _off_it:
		return
	_off_it = false
	_down(on, true)
	if on != _tune[_i]:
		_slips += 1
		snd("wild/organ_stab", _r(0, 3, ORGAN_Z), 0.0, 1.25)
		if _here():
			say(pinkie, ["Ooh, spooky! Not that one.", "That's the trapdoor. Kidding!", "Same time tomorrow?"][mini(_slips - 1, 2)], 2.4)
		_i = 0
		_press = -1.6
		if _slips >= SLIPS:
			_over()
		else:
			state = HERS
		return
	_i += 1
	notes = maxi(notes, _i if _round == 0 else 0)
	if _i < ROUNDS[_round]:
		return
	notes = 0
	for r in _round + 1:
		notes += ROUNDS[r]
	_round += 1
	_i = 0
	_press = -1.5
	snd("vegas/ding", _r(0, 1, KEYS_Z), 0.0)
	if _round >= ROUNDS.size():
		_over()
		return
	state = HERS
	if twist == ROUND:
		_dance()


## Two of the keys change places; it is done in front of you, if you look.
func _dance() -> void:
	var a := _rng.randi_range(0, 4)
	var b := (a + 1 + _rng.randi_range(0, 3)) % 5
	var was := int(_keys[a].at)
	_keys[a].at = _keys[b].at
	_keys[b].at = was
	snd("strays/creak", _r(0, 0, KEYS_Z), 2.0, 1.5)
	for k: int in [a, b]:
		var n: Node3D = _keys[k].n
		var to := KEY_X[_where(k)]
		var tw := n.create_tween()
		tw.tween_property(n, "position:z", KEYS_Z + (2.1 if k == a else -2.1), 0.3).set_trans(Tween.TRANS_BACK)
		tw.tween_property(n, "position:x", to, 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "position:z", KEYS_Z, 0.3).set_trans(Tween.TRANS_BACK)


func _over() -> void:
	state = REST
	top_line("")
	var best := int(_val("wood_organ_best", 0))
	if notes > best:
		_keep("wood_organ_best", notes)
	if not _paid and notes > 0:
		_paid = true
		var bits := DayPay.take(_val, _keep, "wood_organ", _day_of, worth(notes), AGAIN)
		ranch.get("_economy").call("grant", bits)
		ranch.call("_toast", "%d notes%s  +%d bits" % [notes, "  Best yet!" if best > 0 and notes > best else "", bits])
	var all := _round >= ROUNDS.size()
	(func() -> void:
		await get_tree().create_timer(1.2, false).timeout
		if state != REST:
			return
		if _here():
			_plays("organ_glad", _r(0, 3, ORGAN_Z), 1.0)
			if all:
				say(pinkie, "Again! Tomorrow! Bring snacks!", 3.0)
		elif all:
			# The note that was missing. The lamps bow to it, and that is all.
			snd("wild/key_1", _r(0, 3, ORGAN_Z), 2.0, 0.75)
			for l in _lamps:
				if l.leg != null:
					(l.leg as Node3D).rotation.x = 0.8).call()


# --- out ------------------------------------------------------------------------------------------------------------

func _climb_out() -> void:
	state = FILM
	tale.set("_busy", true)
	top_line("")
	await ranch.call("_palace_fade_to", 1.0, 0.4)
	if bool(deep.get("inside")):
		ranch.call("_place_player", deep.call("at", HATCH.x + 2.4, HATCH.y - 1.6, 0.1), PI * 0.75)
	_shut()
	await get_tree().create_timer(0.3, false).timeout
	await ranch.call("_palace_fade_to", 0.0, 0.5)
	tale.set("_busy", false)


func _shut() -> void:
	state = OFF
	if ranch.get("_rig") != null:
		(ranch.get("_rig") as Object).call("stand_back", 0.0)
	_t = 0.0
	_away = false
	top_line("")
	_plays("", Vector3.ZERO)
	deep.set("gloom", 0.0)
	_room.visible = false
	_tube.visible = false
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	_leaves(false)
	for l in _light:
		if is_instance_valid(l):
			l.light_energy = 0.0
	if _here():
		pinkie.queue_free()
	pinkie = null
