extends Node3D
## SOMETHING IN THE VALLEY IS OUT OF TUNE (docs/FIVE_HOURS.md 3): what Octavia does once she lives with you.
##
## Three days, on the grass by her stage, after her recital. She holds a note; you bring something to it, by
## ear. Two notes that are nearly the same beat against each other, slower and slower, and stop when they
## are one. (To see it too: two strings over the thing, in knots, that lie down in one line.)
##   the first    a weather hen that squeals: turn her, left and right
##   the second   four jugs: pour, and let go in time. Too much, and it goes on the grass
##   the third    what is left. It is under the grass, and never stopped. Walk to where it is loudest
## After the first the hen turns by herself, with no wind, to Sunny Acres. After the second the water does
## not lie still. After the third she gives it an A, the way you do before a concert, and rows and rows of
## it come round to her note, one after another, and wait for her.
##   When the machine is dead, she gives it an A and nothing comes. "Rest."
##
## In the story: var tune_n (done), tune_day (the last of them); flags tune_met, tune_done.

const CallsYou := preload("res://world/calls_you.gd")
const Turns := preload("res://world/kept_turns.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const CellistScript := preload("res://world/cellist.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const HER := &"octavia"
const DAY := 1
const COUNT := 3
const PAY := 60
const SOUNDS := "res://assets/audio/scenes/tune/%s.wav"
## In the recital stage's frame (recital.gd _s()): the hen, the bench, and where Octavia has her cello.
const HEN := Vector3(5.6, 0, 3.4)
const BENCH := Vector3(-5.6, 0, 3.6)
## Where it is loudest, one after the other: down from her stage to the end wall of Sunny Acres.
const SPOTS: Array[Vector2] = [Vector2(-73.0, 15.5), Vector2(-93.0, 14.5), Vector2(-88.8, 8.8)]
## Where she is with her cello, day by day: between the two of them; on the third, out on the grass in front.
const HERS: Array[Vector3] = [Vector3(3.6, 0, 3.0), Vector3(-3.7, 0, 3.0), Vector3(0, 0, 3.6)]
const FOUND := 1.7
const HEARD := 20.0

## The notes, in half steps from the loops' own A: she tunes as a cello does, down in fifths; then the four
## of the first bar she ever plays you.
const VANE_NOTES: Array[float] = [0.0, -7.0, -2.0]
const JUG_NOTES: Array[float] = [-2.0, 2.0, 5.0, 7.0]
## So many hundredths of a half step off is in tune, and for so long.
const CLOSE_VANE := 16.0
const CLOSE_JUG := 70.0
const HOLD := 0.8
## The hen's whole turn is so many half steps; a jug goes from empty to full in so many seconds.
const VANE_RANGE := 9.0
const POUR := 4.5
const JUG_LOW := -9.0
const JUG_HIGH := 12.0

enum { OFF, WAITS, BUSY, VANE, JUGS, SEEK, AFTER }

var ranch: Node3D
var player: CharacterBody3D
var rec: Node3D
var state := OFF
var n := 0
## How far off you are, in hundredths; which note; how often a jug went over. The probe reads them.
var off := 999.0
var k := 0
var spilt := 0
var seek_at := 0

var _phase := 0
var _day := 0
var _set: Node3D
var _cues: Node3D
var _cellist: Node3D
var _post: Node3D
var _jugs: Array[Node3D] = []
var _water: Array[Node3D] = []
var _her_note: AudioStreamPlayer
var _its_note: AudioStreamPlayer
var _pour: AudioStreamPlayer
var _hum: AudioStreamPlayer3D
var _strings: MeshInstance3D
var _strings_at := Vector3.ZERO
var _turn := 0.0
var _speed := 0.0
var _fill := 0.0
var _held := 0.0
var _rest := 0.0
var _t := 0.0
var _over := false
var _call_t := 0.0
var _ring_t := 0.0
var _doubles: Array = []
var _lead: Marker3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "SourNote"
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


func _story() -> Object:
	return ranch.call("get_story")


func _var(id: String, d: Variant) -> Variant:
	return _story().call("get_var", id, d)


func _has(f: String) -> bool:
	return bool(_story().call("has_flag", f))


func _s(at: Vector3) -> Vector3:
	return rec.call("_s", at)


func _spot(i: int) -> Vector3:
	return rec.call("_g", SPOTS[i].x, SPOTS[i].y)


func _far(at: Vector3) -> float:
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


func _penned() -> bool:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for i: PonyInstance in pen.ponies():
			if StringName(i.data_id) == HER:
				return true
	return false


## By day, one a day, once her recital is over; never on the Steward's side of things.
static func due(phase: int, day: int, done: int, last_day: int, steward: bool) -> bool:
	return phase == DAY and done < COUNT and day > last_day and not steward


func _due() -> bool:
	if _story() == null or not _has("rec_done"):
		return false
	if not due(_phase, _day, int(_var("tune_n", 0)), int(_var("tune_day", -1)), String(_var("reveal_route", "")) == "steward") or not _penned():
		return false
	# She has one job at a time (job_cello.gd).
	var h: Object = ranch.get("_heist")
	var job: Object = h.get("cello_job") if h != null else null
	return (job == null or not bool(job.call("due", _phase))) and Turns.may(_story(), "tune", _day)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	rec = ranch.get("_recital")
	if _story() == null or rec == null or state > WAITS:
		if state == SEEK and (not _due() or _far(rec.call("stage_at")) > 80.0):
			_strike()
		elif state == AFTER and _cellist != null and (_phase != DAY or _far(_cellist.global_position) > 26.0):
			_strike()
		return
	n = int(_var("tune_n", 0))
	var far := _far(rec.call("stage_at"))
	if state == OFF:
		if far < 55.0 and _due() and rec.get("_root") != null and rec.get("cellist") == null and bool(ranch.call("scene_free")):
			_lay()
	elif far > 75.0 or not _due():
		_strike()
	else:
		_away()


# --- the set --------------------------------------------------------------------------------------------------

func _put(id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var m := GameProps.make(id)
	_set.add_child(m)
	m.global_position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * size
	return m


func _yaw() -> float:
	return rec.get("YAW")


func _lay() -> void:
	state = WAITS
	_set = Node3D.new()
	add_child(_set)
	_post = _put(&"tune_vane", _s(HEN), _yaw() + PI, 0.95)
	_turn = 0.72 if n == 0 else 0.5
	_point()
	_put(&"jug_bench", _s(BENCH), _yaw())
	_jugs = []
	_water = []
	for i in 4:
		var at := _s(BENCH + Vector3(-0.9 + 0.6 * i, 0, 0))
		at.y = _s(BENCH).y + 0.5
		var w := _put(&"jug_water", at + Vector3(0, 0.03, 0))
		GameProps.tint(w, Color(0.45, 0.78, 0.98))
		_water.append(w)
		_jugs.append(_put(&"tune_jug", at, _yaw() + 0.4 * i))
		_fill_to(i, fill_for(JUG_NOTES[i]) if n > 1 else 0.0)
	_cellist = CellistScript.new()
	_set.add_child(_cellist)
	_cellist.global_position = _s(HERS[n])
	_cellist.global_rotation = Vector3(0, _yaw() + PI, 0)
	_cellist.call("build", false)
	_call_t = 1.0
	_away()
	if n == 2:
		_start_hum()


## The one in the pen is away meanwhile.
func _away() -> void:
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


func _strike() -> void:
	for e: Array in _doubles:
		if is_instance_valid(e[0]):
			StageActor.bring_back(e[0])
	_doubles = []
	if _hum != null and is_instance_valid(_hum):
		_hum.queue_free()
	_hum = null
	if _set != null:
		_set.queue_free()
	_set = null
	_cellist = null
	state = OFF


func lead() -> Node3D:
	if _story() == null or state > WAITS or not _due() or ranch.get("_recital") == null:
		return null
	rec = ranch.get("_recital")
	# To her, not to the middle of the stage: from there she was out of E's reach.
	_lead.global_position = _s(HERS[clampi(int(_var("tune_n", 0)), 0, HERS.size() - 1)] + Vector3(0, 0, 0.8))
	return _lead


# --- E ----------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if Cinematic.is_playing() or _cellist == null:
		return ""
	if state == SEEK:
		return "listen here" if _far(_spot(seek_at)) < HEARD and player.global_position.y > -20.0 else ""
	return "help Octavia tune" if state == WAITS and _far(_cellist.global_position) < 3.8 else ""


func use() -> bool:
	match offer(player.global_position):
		"help Octavia tune":
			[_vane, _jug_day, _seek][n].call()
		"listen here":
			_listen()
		_:
			return false
	return true


func _her() -> StageActor:
	return _cellist.get("her")


func _speak(take: String, text: String) -> void:
	_her().speak("octavia/tune_" + take, text, Cinematic.shared(get_tree()))


func _after(secs: float, f: Callable) -> void:
	var tw := (_cues if _cues != null else _set).create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _face(side: float, secs: float, f: Callable, back := 2.7) -> Dictionary:
	return {"time": secs, "fov": 33.0, "dof": "look", "ease": "hold",
		"call": func() -> void:
			player.visible = false
			f.call(),
		"setup": func() -> Dictionary:
			var at := _her().face_point()
			var b := Basis(Vector3.UP, _cellist.global_rotation.y + PI)
			return {"from": at + b * Vector3(side, 0.05, back), "look": at + b * Vector3(side * -0.06, 0.05, 0)}}


# --- sound --------------------------------------------------------------------------------------------------------

## A tone that goes on; bent by its speed.
func _tone(id: String, db: float) -> AudioStreamPlayer:
	var w := (load(SOUNDS % id) as AudioStreamWAV).duplicate() as AudioStreamWAV
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	return p


func _hit(id: String, half: float, db := -4.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SOUNDS % id)
	p.volume_db = db
	p.pitch_scale = pitch(half)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _wet() -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/world/hoof_water_deep_2.wav")
	p.pitch_scale = 0.75
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.play()


static func pitch(half: float) -> float:
	return pow(2.0, half / 12.0)


## How full a jug must be for a note, and the note of one that full.
static func fill_for(half: float) -> float:
	return (half - JUG_LOW) / (JUG_HIGH - JUG_LOW)


static func note_of(fill: float) -> float:
	return lerpf(JUG_LOW, JUG_HIGH, fill)


## The hen squeals higher the further round she is.
static func vane_note(turn: float) -> float:
	return (turn - 0.5) * VANE_RANGE


# --- the two strings -------------------------------------------------------------------------------------------------

func _string_up(at: Vector3) -> void:
	_strings = MeshInstance3D.new()
	_strings.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 2
	_strings.material_override = m
	_strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cues.add_child(_strings)
	_strings_at = at


## Hers is gold; its own is violet, till it lies in hers.
func _draw_strings() -> void:
	if _strings == null:
		return
	var im := _strings.mesh as ImmediateMesh
	im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	var d := clampf(off / 300.0, -1.0, 1.0)
	var near := clampf(1.0 - absf(d) * 1.6, 0.0, 1.0)
	for who in 2:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var col := Color(1.0, 0.62, 0.05) if who == 0 else Color(0.5, 0.12, 0.95).lerp(Color(1.0, 0.62, 0.05), near * near * near)
		var waves := 3.0 + (d * 2.6 if who == 1 else 0.0)
		for i in 61:
			var u := i / 60.0
			var amp := 0.24 * sin(PI * u)
			var y := amp * sin(TAU * waves * u - _t * 7.0 * (1.0 + (d * 0.5 if who == 1 else 0.0)))
			var p := _strings_at + right * (u - 0.5) * 2.6 + up * y
			im.surface_set_color(col)
			im.surface_add_vertex(p + up * 0.036)
			im.surface_set_color(col)
			im.surface_add_vertex(p - up * 0.036)
		im.surface_end()


func _in_tune(at: Vector3) -> void:
	_rest = 1.1
	_held = 0.0
	SceneSound.play(ranch, &"okay_sparkle", -14.0)
	rec.call("_twinkle", at, 9, 0.9, Color(1.0, 0.85, 0.4))
	_her().express(&"deadpan_warm", 0.2)
	if k == (VANE_NOTES.size() if state == VANE else 4) - 1:
		_cellist.call("play", false)


# --- every frame --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if state == WAITS and _cellist != null and not Cinematic.is_playing():
		_call_t -= delta
		if _call_t <= 0.0 and _far(_cellist.global_position) < 16.0 and CallsYou.may(ranch, _cellist):
			_call_t = 12.0
			BarkScript.pop(_her(), ["That hen is flat.", "I need a glass of water. Four.", "There is one left. It is low."][n], 3.6, HER)
	match state:
		VANE:
			_play_vane(delta)
		JUGS:
			_play_jugs(delta)
		SEEK:
			_play_seek(delta)


func _begin() -> void:
	state = BUSY
	k = 0
	spilt = 0
	_over = false
	_rest = 0.0
	_held = 0.0
	_cues = Node3D.new()
	add_child(_cues)
	rec.call("_quiet", true)


func _end() -> void:
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	_strings = null
	rec.call("_quiet", false)
	if _cellist != null:
		_cellist.call("play", false)
	player.visible = true


func _play(shots: Array, where: Vector3) -> void:
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for w: String in ["from", "to"]:
			if s.get(w) is Vector3:
				cams.append(s[w])
	var hidden := StageActor.clear_set(ranch, where, 24.0)
	hidden.append_array(StageActor.clear_view(ranch, cams, where + Vector3(0, 0.8, 0), [self, rec, player]))
	# Nor anypony else's ring on the grass.
	var rings: Array[Node3D] = []
	for d: Node3D in ranch.find_children("*", "Decal", true, false):
		if d.visible and not is_ancestor_of(d) and d.global_position.distance_to(where) < 20.0:
			d.visible = false
			rings.append(d)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	for d in rings:
		if is_instance_valid(d):
			d.visible = true
	StageActor.restore_set(hidden)


func _key(a: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)


func _stand(at: Vector3, toward: Vector3) -> void:
	rec.call("_stand_player", at, toward)
	player.visible = true
	# Whole, whatever her own camera made of her just before (camera_rig.gd _update_subject_fade; it is
	# asleep while a film has her).
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null:
		rig.set("_subject_fade", -1.0)
	for m: Node in player.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).set_instance_shader_parameter(&"dither_fade", 1.0)


func _done_for_today() -> void:
	_story().call("set_var", "tune_n", n + 1)
	_story().call("set_var", "tune_day", _day)
	if (rec.get("pay") as Callable).is_valid():
		(rec.get("pay") as Callable).call(PAY)


# --- the hen ---------------------------------------------------------------------------------------------------------------

func _point() -> void:
	var v := _post.get_node_or_null(^"Vane") as Node3D
	if v != null:
		v.rotation.y = lerpf(-2.2, 2.2, _turn)
	var c := _post.get_node_or_null(^"Crank") as Node3D
	if c != null:
		c.rotation.x = _turn * 26.0


func _vane() -> void:
	_begin()
	_turn = 0.9
	_speed = 0.0
	_point()
	var at := _s(HEN)
	var top := at + Vector3(0, 2.3, 0)
	var shots: Array = [
		_face(0.8, 3.4, func() -> void:
			_story().call("set_flag", "tune_met")
			_her().express(&"deadpan", 0.1)
			_after(0.5, func() -> void: _speak("hen", "That hen has been flat all week."))),
		{"from": _s(HEN + Vector3(-1.2, 2.1, 6.2)), "to": _s(HEN + Vector3(-1.2, 2.1, 6.2)), "look": _s(HEN + Vector3(-0.8, 1.9, 0)), "ease": "hold", "time": 600.0, "fov": 44.0, "dof_amount": 0.0,
			"until": func() -> bool: return _over,
			"caption": "%s  %s  turn her till they are one" % [_key(&"move_left"), _key(&"move_right")],
			"call": func() -> void:
				_stand(_s(HEN + Vector3(1.15, 0, 0.1)), at)
				_cellist.call("play", true)
				_string_up(_s(HEN + Vector3(-0.8, 3.0, 0.4)))
				_her_note = _tone("bow", -9.0)
				_its_note = _tone("squeal", -13.0)
				_her_note.play()
				_its_note.play()
				state = VANE}]
	await _play(shots, at)
	state = BUSY
	if _over:
		await _it_points()
		_done_for_today()
	_end()
	_stand(_s(HEN + Vector3(-1.2, 0, 3.4)), at)
	# She stays, once it is done, until you go.
	state = AFTER if _over else WAITS


func _play_vane(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			k += 1
			if k >= VANE_NOTES.size():
				_over = true
				state = BUSY
				return
		_sound(VANE_NOTES[mini(k, VANE_NOTES.size() - 1)] * 0.5, vane_note(_turn))
		_draw_strings()
		return
	var way := 0.0
	if InputMap.has_action(&"move_left"):
		way = Input.get_axis(&"move_left", &"move_right")
	# A tap is a hair; held, she comes round quicker and quicker.
	if way == 0.0:
		_speed = 0.0
	else:
		_speed = way * minf(maxf(absf(_speed), 0.03) + delta * 0.3, 0.36)
	_turn = clampf(_turn + _speed * delta, 0.0, 1.0)
	_point()
	var want := VANE_NOTES[k] * 0.5
	_sound(want, vane_note(_turn))
	off = (vane_note(_turn) - want) * 100.0
	_its_note.volume_db = -13.0 if absf(_speed) > 0.002 else -16.0
	_draw_strings()
	_held = _held + delta if absf(off) < CLOSE_VANE else 0.0
	if _held > HOLD:
		_in_tune(_s(HEN) + Vector3(0, 2.5, 0))


func _sound(hers: float, its: float) -> void:
	_her_note.pitch_scale = pitch(hers)
	_its_note.pitch_scale = pitch(its)


## No wind at all.
func _it_points() -> void:
	_her_note.stop()
	_its_note.stop()
	_strings.visible = false
	var at := _s(HEN)
	var top := at + Vector3(0, 2.3, 0)
	var wall: Vector3 = rec.call("_wall", 2.0)
	var way := ((wall - at) * Vector3(1, 0, 1)).normalized()
	var v := _post.get_node(^"Vane") as Node3D
	var shots: Array = [
		_face(-0.8, 3.2, func() -> void:
			_cellist.call("play", false)
			_her().express(&"deadpan_warm", 0.2)
			_after(0.6, func() -> void: _speak("better", "Better."))),
		{"from": top + way.rotated(Vector3.UP, 1.25) * 2.6 + Vector3(0, -0.3, 0), "to": top + way.rotated(Vector3.UP, 1.1) * 2.2 + Vector3(0, -0.2, 0), "look": top + Vector3(0, 0.1, 0), "time": 5.4, "fov": 36.0,
			"call": func() -> void:
				player.visible = false
				var yaw := _yaw_to_local(way)
				var tw := v.create_tween()
				tw.tween_interval(1.3)
				tw.tween_callback(func() -> void:
					_its_note.volume_db = -15.0
					_its_note.pitch_scale = pitch(-5.0)
					_its_note.play())
				tw.tween_property(v, "rotation:y", yaw, 2.2).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(_its_note, "pitch_scale", pitch(-1.0), 2.2)
				tw.tween_callback(func() -> void: _its_note.stop())},
		{"from": top - way * 2.9 + Vector3(0.0, 0.35, 0), "to": top - way * 2.4 + Vector3(0, 0.3, 0), "look": top + way * 3.0 + Vector3(0, 0.0, 0), "time": 3.4, "fov": 42.0},
		_face(0.6, 4.0, func() -> void:
			_her().express(&"deadpan", 0.1)
			_after(0.9, func() -> void: _speak("wind", "There is no wind."))),
	]
	await _play(shots, at)


## The Vane's own turn for it to look along `way`.
func _yaw_to_local(way: Vector3) -> float:
	var world_yaw := atan2(-way.x, -way.z)
	var v := _post.get_node(^"Vane") as Node3D
	return v.rotation.y + angle_difference(v.rotation.y, world_yaw - _post.global_rotation.y)


# --- the jugs ------------------------------------------------------------------------------------------------------------------

func _fill_to(i: int, f: float) -> void:
	_water[i].visible = f > 0.02
	_water[i].scale = Vector3(1, maxf(f, 0.02) * 0.31, 1)


func _jug_day() -> void:
	_begin()
	_fill = 0.0
	for i in 4:
		_fill_to(i, 0.0)
	var at := _s(BENCH)
	var shots: Array = [
		_face(-0.8, 3.6, func() -> void:
			_her().express(&"deadpan", 0.1)
			_after(0.5, func() -> void: _speak("jugs", "I cannot find four ponies in tune."))),
		{"from": _s(BENCH + Vector3(0.75, 1.85, 4.9)), "to": _s(BENCH + Vector3(0.75, 1.85, 4.9)), "look": _s(BENCH + Vector3(0.6, 1.2, 0)), "ease": "hold", "time": 600.0, "fov": 42.0, "dof_amount": 0.0,
			"until": func() -> bool: return _over,
			"caption": "hold  %s  pour, let go when they are one" % _key(&"interact"),
			"call": func() -> void:
				_to_jug()
				_cellist.call("play", true)
				_string_up(_s(BENCH + Vector3(0.1, 2.3, -0.2)))
				_her_note = _tone("bow", -9.0)
				_its_note = _tone("jug", -60.0)
				_pour = _tone("pour", -12.0)
				_her_note.play()
				_its_note.play()
				state = JUGS}]
	await _play(shots, at)
	state = BUSY
	if _over:
		await _they_ring()
		_done_for_today()
	_end()
	_stand(_s(BENCH + Vector3(1.4, 0, 3.4)), at)
	# She stays, once it is done, until you go.
	state = AFTER if _over else WAITS


## Behind the one you are at, on the far side of the bench.
func _to_jug() -> void:
	var x := -0.9 + 0.6 * mini(k, 3)
	_stand(_s(BENCH + Vector3(x, 0, -0.85)), _s(BENCH + Vector3(x, 0, 0)))


func _play_jugs(delta: float) -> void:
	var want := JUG_NOTES[mini(k, 3)]
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			if absf(off) < CLOSE_JUG:
				k += 1
				if k >= 4:
					_over = true
					state = BUSY
					return
				_to_jug()
			_fill = 0.0
			off = 999.0
			_its_note.volume_db = -60.0
		_draw_strings()
		return
	var pouring := Input.is_action_pressed(&"interact")
	if pouring:
		_fill = minf(_fill + delta / POUR, 1.0)
		_fill_to(k, _fill)
	if pouring != _pour.playing:
		if pouring:
			_pour.play()
		else:
			_pour.stop()
	var its := note_of(_fill)
	off = (its - want) * 100.0
	_sound(want, its)
	_its_note.volume_db = lerpf(-24.0, -9.0, clampf(_fill * 3.0, 0.0, 1.0)) if _fill > 0.02 else -60.0
	_draw_strings()
	if not pouring and _fill > 0.02:
		_held += delta
		if absf(off) < CLOSE_JUG and _held > 0.35:
			_fill = fill_for(want)
			_fill_to(k, _fill)
			off = 0.0
			_in_tune(_jugs[k].global_position + Vector3(0, 0.5, 0))
	else:
		_held = 0.0
	if off > CLOSE_JUG + 60.0 or not pouring and off > CLOSE_JUG and _held > 0.3:
		_tip_out()


## Over the top: out on the grass, and from the bottom again.
func _tip_out() -> void:
	spilt += 1
	off = 999.0
	_rest = 1.0
	_held = 0.0
	_pour.stop()
	_its_note.volume_db = -60.0
	_wet()
	var j := _jugs[k]
	var w := _water[k]
	var tw := j.create_tween()
	tw.tween_property(j, "rotation:x", 1.9, 0.22)
	tw.parallel().tween_property(w, "scale:y", 0.01, 0.2)
	tw.tween_callback(func() -> void: w.visible = false)
	tw.tween_property(j, "rotation:x", 0.0, 0.35).set_delay(0.25)
	BarkScript.pop(_her(), ["Sharp.", "Too much.", "Again."][(spilt - 1) % 3], 1.4, HER)


## The first bar; and then the water.
func _they_ring() -> void:
	_her_note.stop()
	_its_note.stop()
	_strings.visible = false
	_cellist.call("play", false)
	var at := _s(BENCH) + Vector3(0, 0.75, 0)
	var shots: Array = [
		{"from": _s(BENCH + Vector3(1.5, 1.35, 2.5)), "to": _s(BENCH + Vector3(-0.3, 1.25, 2.4)), "look": at, "time": 4.6, "fov": 40.0,
			"call": func() -> void:
				player.visible = false
				# G D B A B D B D
				var bar: Array[int] = [0, 1, 3, 2, 3, 1, 3, 1]
				for i in bar.size():
					_after(0.4 + 0.42 * i, func() -> void:
						_hit("clink", JUG_NOTES[bar[i]])
						var j := _jugs[bar[i]]
						var tw := j.create_tween()
						tw.tween_property(j, "position:y", j.position.y + 0.05, 0.05)
						tw.tween_property(j, "position:y", j.position.y, 0.12))},
		_face(-0.6, 3.0, func() -> void:
			_her().express(&"happy", 0.2)
			_after(0.4, func() -> void: _speak("civil", "How civilized."))),
		# It has stopped. The water has not.
		{"from": _s(BENCH + Vector3(0.7, 1.0, 1.25)), "to": _s(BENCH + Vector3(0.55, 0.92, 0.85)), "look": _s(BENCH + Vector3(0.0, 0.72, 0)), "time": 4.8, "fov": 34.0,
			"call": func() -> void:
				_hum_here()
				for i in 4:
					var w := _water[i]
					var tall := w.scale.y
					w.create_tween().tween_method(func(u: float) -> void:
						var a := minf(u, 1.0)
						w.scale = Vector3(1, tall * (1.0 + 0.06 * a * sin(u * 31.0 + i)), 1)
						w.rotation = Vector3(0.07 * a * sin(u * 23.0 + i * 2.0), 0, 0.07 * a * sin(u * 27.0 + i)), 0.0, 4.8, 4.8)},
		_face(0.6, 4.4, func() -> void:
			_her().express(&"deadpan", 0.1)
			_after(0.8, func() -> void: _speak("left", "There is one more. It is low."))),
	]
	await _play(shots, _s(BENCH))


func _hum_here() -> void:
	if _has("heist_end"):
		return
	var h := _tone("under", -40.0)
	h.play()
	h.create_tween().tween_property(h, "volume_db", -11.0, 1.4)


# --- under the grass ---------------------------------------------------------------------------------------------------------------

func _start_hum() -> void:
	if _has("heist_end"):
		return
	var w := (load(SOUNDS % "under") as AudioStreamWAV).duplicate() as AudioStreamWAV
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(w.get_length() * w.mix_rate)
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = w
	_hum.unit_size = 3.2
	_hum.max_distance = 34.0
	_hum.volume_db = 2.0
	_hum.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_hum)
	_hum.global_position = _spot(0)
	_hum.play()


func _seek() -> void:
	_begin()
	seek_at = 0
	await _play([_face(0.8, 4.2, func() -> void:
		_her().express(&"deadpan", 0.1)
		_after(0.5, func() -> void: _speak("find", "Find me where it is loudest.")))], _cellist.global_position)
	_end()
	if state != BUSY:
		return
	if _hum == null:
		# Nothing to look for any more: she knows where it was.
		_finale()
		return
	state = SEEK
	rec.call("_quiet", true)


func _play_seek(delta: float) -> void:
	if Cinematic.is_playing():
		return
	_ring_t -= delta
	if _ring_t > 0.0:
		return
	# The grass shivers round your hooves: the nearer, the quicker, and the more of it.
	var far := _far(_spot(seek_at))
	var near := clampf(1.0 - far / HEARD, 0.0, 1.0)
	_ring_t = lerpf(1.5, 0.24, near)
	_ripple(player.global_position, lerpf(0.5, 1.5, near), lerpf(0.4, 1.0, near))


func _ripple(at: Vector3, size: float, bright: float) -> void:
	var c := GroundCue.make(Color(0.78, 0.6, 1.0), 0.2, bright)
	add_child(c)
	c.global_position = ranch.call("_ground_point", at)
	var tw := c.create_tween()
	tw.tween_method(func(r: float) -> void: GroundCue.set_radius(c, r), 0.2, size, 0.7)
	tw.parallel().tween_property(c, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(c, "emission_energy", 0.0, 0.7)
	tw.tween_callback(c.queue_free)


func _listen() -> void:
	var far := _far(_spot(seek_at))
	if far > FOUND:
		BarkScript.pop(player, "Not here." if far > 9.0 else "Nearly.", 1.4)
		return
	SceneSound.play(ranch, &"okay_sparkle", -12.0)
	rec.call("_twinkle", _spot(seek_at) + Vector3(0, 0.3, 0), 9, 0.9, Color(0.85, 0.7, 1.0))
	seek_at += 1
	if seek_at < SPOTS.size():
		BarkScript.pop(player, ["It goes on that way.", "It goes under there."][seek_at - 1], 2.4)
		_hum.global_position = _spot(seek_at)
		return
	state = BUSY
	_finale()


## Rows of them, down there, as they would sit.
func _seat(i: int) -> Vector3:
	var c := _spot(2)
	var way := _to_wall()
	var side := way.cross(Vector3.UP)
	return ranch.call("_ground_point", c + way * (1.7 + 1.15 * (i / 5)) + side * ((i % 5) - 2.0 + 0.25 * ((i / 5) % 2)) * 1.25)


func _to_wall() -> Vector3:
	return ((rec.call("_wall", 0.0) as Vector3 - _spot(2)) * Vector3(1, 0, 1)).normalized()


func _finale() -> void:
	_begin()
	var there := not _has("heist_end")
	var c := _spot(2)
	var way := _to_wall()
	var side := way.cross(Vector3.UP)
	if _hum != null:
		_hum.queue_free()
		_hum = null
	_cellist.global_position = c
	_cellist.global_rotation = Vector3(0, atan2(-way.x, -way.z), 0)
	_stand(c - way * 2.2 + side * 1.6, c)
	var shots: Array = [
		{"from": c - way * 5.2 + side * 2.6 + Vector3(0, 2.2, 0), "to": c - way * 4.4 + side * 2.2 + Vector3(0, 1.9, 0), "look": c + way * 1.5 + Vector3(0, 1.0, 0), "time": 4.0, "fov": 42.0,
			"call": func() -> void: _after(0.9, func() -> void: _speak("a", "An orchestra waits for its A."))},
		{"from": c + side * 1.1 + way * 1.5 + Vector3(0, 0.5, 0), "to": c + side * 0.9 + way * 1.3 + Vector3(0, 0.7, 0), "look": c + way * 0.55 + Vector3(0, 0.45, 0), "time": 3.6, "fov": 38.0, "dof": "look",
			"call": func() -> void:
				_cellist.call("play", true)
				_cellist.set("bowing", 0.55)
				_her_note = _tone("bow", -30.0)
				_her_note.play()
				_her_note.create_tween().tween_property(_her_note, "volume_db", -10.0, 0.8)},
	]
	if there:
		shots.append_array([
			# Every one of them by itself; and then not.
			{"from": c - way * 0.4 + side * 2.9 + Vector3(0, 2.7, 0), "to": c + way * 0.6 + side * 2.6 + Vector3(0, 3.1, 0), "look": c + way * 2.9 + Vector3(0, 0, 0), "time": 8.6, "fov": 46.0, "ease": "linear",
				"call": func() -> void:
					_hit("tuning", 0.0, -5.0)
					for i in 15:
						_seat_rings(i)
					# They hold it. She stops; so do they. (And she is back on her hooves before the next shot.)
					_after(7.3, func() -> void:
						_cellist.call("play", false)
						_her_note.create_tween().tween_property(_her_note, "volume_db", -60.0, 0.5))},
			_face(-0.7, 3.4, func() -> void:
				_her().express(&"deadpan", 0.1)),
			_face(0.55, 3.8, func() -> void:
				_her().express(&"oh", 0.3)
				_after(1.2, func() -> void: _speak("ready", "They are ready.")), 2.3),
			{"from": c + way * 4.6 + side * 0.9 + Vector3(0, 0.75, 0), "to": c + way * 5.4 + side * 1.0 + Vector3(0, 0.9, 0), "look": c + Vector3(0, 1.2, 0), "time": 6.4, "fov": 48.0, "ease": "linear",
				"call": func() -> void:
					_her().express(&"deadpan_warm", 0.3)
					_after(0.5, func() -> void: _speak("top", "From the top, then."))
					_after(2.4, func() -> void:
						_cellist.set("bowing", 1.0)
						_cellist.call("play", true)
						rec.call("_hall", "page1", -2.0))},
		])
	else:
		shots.append_array([
			{"from": c - way * 0.4 + side * 2.9 + Vector3(0, 2.7, 0), "to": c + way * 0.6 + side * 2.6 + Vector3(0, 3.1, 0), "look": c + way * 2.9, "time": 5.2, "fov": 46.0, "ease": "linear",
				"call": func() -> void:
					_after(2.6, func() -> void:
						_cellist.call("play", false)
						_her_note.create_tween().tween_property(_her_note, "volume_db", -60.0, 0.5))},
			_face(0.55, 5.2, func() -> void:
				_her().express(&"deadpan_warm", 0.5)
				_after(1.9, func() -> void: _speak("rest", "Rest.")), 2.3),
		])
	await _play(shots, c)
	_done_for_today()
	_story().call("set_flag", "tune_done")
	_end()
	_cellist.set("bowing", 1.0)
	_stand(c - way * 2.4 + side * 1.6, c)
	state = AFTER


## Its own time at first; from the sixth second they are one.
func _seat_rings(i: int) -> void:
	var at := _seat(i)
	var own := 0.35 + 0.83 * fmod(i * 0.618, 1.0)
	var t := 0.4 + own
	while t < 5.4:
		_after(t, _ripple.bind(at, 0.62, 0.8))
		t += own + 0.25
	for q in 4:
		_after(5.9 + 0.75 * q, _ripple.bind(at, 0.62, 1.5))
