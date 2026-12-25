extends Node3D
## THE CELLO (docs/HEIST.md): Octavia's job. A matinee, on the grass by the windowless wall.
##
## Every evening she plays, and every evening they clap, behind that wall. So she plays by day, loudly, and
## you go in to see them: her notes come down onto the bricks, and a brick you kick (E) as the note lands
## makes no sound but hers. Left and right for the next brick over. Kick late, early or for nothing and it
## is only you, kicking a wall; too many and she has to begin again. What is broken stays broken.
##   If you sent Octavia, her cello stands there alone and the music comes through the bricks.
## Behind it: rows of ponies in the dark, very straight, and a sign over them with two hooves on it. It
## lights up, they clap. It goes out, they stop. One of them claps once more.
## If you sent Octavia, there is only one pony, and she does not stop playing.
##
## heist_board.gd owns it. By day, once the cake is done and her own recital is over.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const CellistScript := preload("res://world/cellist.gd")
const RecitalScript := preload("res://world/recital.gd")
const Lantern := preload("res://world/job_lantern.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const HER := &"octavia"
## The south wall, in the house's own frame (x along its front, z out of its door), if it has no model; else
## it is where it looks to be (heist_board.gd house_hit).
const WALL := Vector2(-5.13, 0.0)
const PIECE := "res://assets/audio/scenes/recital/piece%s.ogg"
## When her strong notes come (s into the piece), and on which brick, 0 to 2. They are beats of it:
## tools/synth/overture.py plays these louder and prints them. The beat drops on the sixteenth.
const NOTES: Array = [
	[4.19, 1], [5.55, 1], [6.92, 0], [8.28, 1], [9.65, 2], [11.01, 1], [12.37, 1], [13.05, 0], [13.74, 0], [15.1, 1], [15.78, 1], [16.46, 2],
	[17.83, 2], [19.19, 2], [20.55, 1], [21.92, 1], [23.28, 1], [23.96, 0], [24.65, 0], [26.01, 0], [26.69, 1], [27.37, 2], [28.74, 2], [29.42, 1],
	[30.1, 1], [31.46, 0], [32.15, 1], [32.83, 1]]
const LENGTH := 33.6
## This close to a note counts, either side.
const WINDOW := 0.2
## A note is on its way down for so long.
const COMES := 1.7
## So many on the beat and it is open: twelve bricks, two each.
const ROWS := 4
const COLS := 3
const HITS := 2
const NEED := ROWS * COLS * HITS
## So many loud ones and she has to start over.
const LOUD := 5
const STEP := 0.64
const UP := 1.35
const CAST_FROM := 60.0
const LEFT := 85.0
## The room behind it stands down here, where nopony walks.
const ROOM := Vector3(160, -160, 0)
const BRICK := Color(0.76, 0.75, 0.77)

enum { OFF, WAIT, BUSY, PLAY, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var alone := false
var hits := 0
var loud := 0
var falls := 0
var lane := 1

var _set: Node3D
var _gap: Node3D
var _bricks: Array[Node3D] = []
var _cellist: Node3D
var _cues: Node3D
var _notes: Array[Dictionary] = []
var _song: AudioStreamPlayer
var _t := 0.0
var _next := 0
var _room: Node3D
var _over := false
var _kick := 0.0


func setup(board_: Node3D) -> void:
	name = "JobCello"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func due(phase: int) -> bool:
	return phase == WorldStateScript.Phase.DAY and bool(board.call("done", &"cake")) and not bool(board.call("done", &"cello")) \
		and (bool(board.call("sent", HER)) or bool((board.call("_story") as Object).call("has_flag", "rec_done")))


func tick(phase: int) -> void:
	if state in [BUSY, PLAY, DONE] or _house() == null:
		return
	var far := Lantern._far(player.global_position, spot())
	if state == OFF:
		if due(phase) and far < CAST_FROM and bool(ranch.call("scene_free")):
			_call()
	elif far > LEFT or not due(phase):
		strike()


func _house() -> Node3D:
	return ranch.get_node_or_null(^"Buildings/Depot") as Node3D


## In the wall's frame: x right as you look at it, y up, z out toward you.
func _w(at: Vector3) -> Vector3:
	var b := _house()
	var out := -b.global_basis.x.normalized()
	var right := Vector3.UP.cross(out)
	var q := b.global_position + b.global_basis.x.normalized() * WALL.x + b.global_basis.z.normalized() * WALL.y + right * at.x + out * at.z
	var foot := b.global_position + b.global_basis.x.normalized() * (WALL.x - 0.8)
	q += out * _further()
	return Vector3(q.x, (ranch.call("_ground_point", foot) as Vector3).y + at.y, q.z)


var _more := INF


## How much further out the wall is than WALL says.
func _further() -> float:
	if _more == INF:
		var b := _house()
		var out := -b.global_basis.x.normalized()
		var from := b.global_position + out * 16.0 + Vector3(0, UP + 0.6, 0)
		var hit: Vector3 = board.call("house_hit", from, -out)
		_more = 0.0 if hit == from else (hit - b.global_position).dot(out) + WALL.x
	return _more


func _g(at: Vector3) -> Vector3:
	return ranch.call("_ground_point", _w(at))


func spot() -> Vector3:
	return _g(Vector3(0, 0, 2.4)) if _house() != null else Vector3.INF


# --- what is there --------------------------------------------------------------------------------------

func _call() -> void:
	alone = board.call("sent", HER)
	state = WAIT
	_set = Node3D.new()
	add_child(_set)
	_set.global_position = _w(Vector3.ZERO)
	var out := -_house().global_basis.x.normalized()
	_set.global_rotation = Vector3(0, atan2(out.x, out.z), 0)
	_gap = GameProps.make(&"cello_gap")
	# The dark itself takes no light, whatever the hour.
	var black := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.94, 1.46)
	black.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.035, 0.03, 0.055)
	black.material_override = m
	_gap.add_child(black)
	black.position.z = 0.026
	_set.add_child(_gap)
	_gap.position = Vector3(0, UP, 0.02)
	_lay_bricks()
	_cellist = CellistScript.new()
	_set.add_child(_cellist)
	_cellist.global_position = _g(Vector3(4.2, 0, 4.2))
	# Half to you, half to them.
	_cellist.global_rotation.y = _set.global_rotation.y + PI + 0.7
	_cellist.call("build", alone)


func _lay_bricks() -> void:
	for b in _bricks:
		if is_instance_valid(b):
			b.queue_free()
	_bricks.clear()
	for i in ROWS * COLS:
		var b := GameProps.make(&"cello_brick")
		GameProps.tint(b, BRICK)
		_gap.add_child(b)
		b.position = Vector3(((i % COLS) - 1) * STEP, (float(i / COLS) - 1.5) * 0.36, 0.09)
		_bricks.append(b)


func strike() -> void:
	if _set != null:
		_set.queue_free()
	_set = null
	_gap = null
	_cellist = null
	_bricks.clear()
	if state != DONE:
		state = OFF


# --- the piece --------------------------------------------------------------------------------------------------

## The note that a kick at `t` on brick `on` lands with, or -1. `gone`: those already played.
static func note_at(t: float, on: int, gone: Dictionary) -> int:
	var best := -1
	for i in NOTES.size():
		if gone.has(i) or int(NOTES[i][1]) != on:
			continue
		var off := absf(float(NOTES[i][0]) - t)
		if off <= WINDOW and (best < 0 or off < absf(float(NOTES[best][0]) - t)):
			best = i
	return best


## The brick a kick in that column goes to: from the bottom up, or from any other column if that one is open.
func _brick_for(on: int) -> int:
	for c: int in [on, 1, 0, 2]:
		for r in ROWS:
			var i := r * COLS + c
			if _bricks[i] != null:
				return i
	return -1


var _gone := {}
var _cracks := {}


func _process(delta: float) -> void:
	if state == PLAY:
		_play(delta)


func _play(delta: float) -> void:
	if _song != null and _song.playing:
		# By her, not by the clock.
		_t = maxf(_t, _song.get_playback_position() + AudioServer.get_time_since_last_mix()) if DisplayServer.get_name() != "headless" else _t + delta
	else:
		_t += delta
	if InputMap.has_action(&"move_left"):
		# He looks at the wall: right is right.
		if Input.is_action_just_pressed(&"move_left"):
			lane = maxi(lane - 1, 0)
		if Input.is_action_just_pressed(&"move_right"):
			lane = mini(lane + 1, COLS - 1)
	var to := _g(Vector3((lane - 1) * STEP, 0, 1.05))
	player.global_position = player.global_position.lerp(to, 1.0 - exp(-delta * 18.0))
	_kick = maxf(0.0, _kick - delta * 4.5)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(-0.4 * _kick, _set.global_rotation.y, 0)
	while _next < NOTES.size() and float(NOTES[_next][0]) - COMES <= _t:
		_send_note(_next)
		_next += 1
	for n in _notes:
		_drop_note(n)
	for i in range(_notes.size() - 1, -1, -1):
		if _notes[i].dead:
			_notes.remove_at(i)
	if Input.is_action_just_pressed(&"interact") and _t > 0.8:
		_hit()
	if hits >= NEED and not _over:
		_over = true
	elif _t >= LENGTH or loud >= LOUD:
		_again()


func _send_note(i: int) -> void:
	var n := GameProps.make(&"note")
	_set.add_child(n)
	GameProps.tint(n, [Color(1.0, 0.75, 0.3), Color(0.95, 0.45, 0.75), Color(0.45, 0.8, 1.0)][NOTES[i][1]], 0.7)
	_notes.append({"i": i, "node": n, "dead": false})


## Down onto its brick, bigger as it comes.
func _drop_note(n: Dictionary) -> void:
	var i: int = n.i
	var node := n.node as Node3D
	if _gone.has(i):
		n.dead = true
		node.queue_free()
		return
	var k := 1.0 - (float(NOTES[i][0]) - _t) / COMES
	var x := (int(NOTES[i][1]) - 1) * STEP
	node.position = Vector3(x, lerpf(UP + 2.7, UP, k), 0.45)
	node.scale = Vector3.ONE * lerpf(0.45, 1.0, clampf(k, 0.0, 1.0))
	if k > 1.0 + WINDOW / COMES:
		n.dead = true
		var tw := node.create_tween()
		tw.tween_property(node, "position:y", 0.1, 0.25)
		tw.parallel().tween_property(node, "scale", Vector3.ONE * 0.05, 0.25)
		tw.tween_callback(node.queue_free)


func _hit() -> void:
	_kick = 1.0
	var i := note_at(_t, lane, _gone)
	if i < 0:
		loud += 1
		board.call("_snd", "kick", _w(Vector3(0, UP, 0.2)), 4.0)
		Cinematic.shared(get_tree()).kick(0.05)
		BarkScript.pop(player, ["Thud.", "Ow.", "Shh!", "Thud!", "Oops."][mini(loud - 1, 4)], 1.0)
		return
	_gone[i] = true
	hits += 1
	var b := _brick_for(lane)
	if b < 0:
		return
	_cracks[b] = int(_cracks.get(b, 0)) + 1
	var brick := _bricks[b]
	board.call("_snd", "giving", brick.global_position, -8.0)
	_dust(brick.global_position)
	if _cracks[b] >= HITS:
		_bricks[b] = null
		var away := brick.position + Vector3(randf_range(-0.2, 0.2), 0.15, 0.7)
		var tw := brick.create_tween()
		tw.tween_property(brick, "position", away, 0.16).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(brick, "rotation", Vector3(1.6, randf_range(-1, 1), 0.7), 0.45)
		tw.tween_property(brick, "position", away + Vector3(0, -UP - 0.5, 0.35), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(brick.queue_free)
	else:
		brick.position.z -= 0.05
		brick.rotation = Vector3(0.05, 0.0, randf_range(-0.1, 0.1))


func _dust(at: Vector3) -> void:
	for k in 5:
		var s := GameProps.make(&"puff")
		_set.add_child(s)
		s.global_position = at
		s.scale = Vector3.ONE * 0.25
		var tw := s.create_tween()
		tw.tween_property(s, "position", s.position + Vector3(cos(k * 1.3), sin(k * 1.3), 0.6) * 0.45, 0.4).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.02, 0.4)
		tw.tween_callback(s.queue_free)


## From the top. What is broken stays broken.
func _again() -> void:
	falls += 1
	for n in _notes:
		(n.node as Node3D).queue_free()
	_notes.clear()
	if _song != null:
		_song.queue_free()
	_begin()
	if not alone and _cellist.get("her") != null:
		BarkScript.pop(_cellist.get("her"), "Again. From the top.", 2.0, HER)


func _begin() -> void:
	_t = 0.0
	_next = 0
	loud = 0
	_gone.clear()
	_song = AudioStreamPlayer.new()
	_song.stream = load(PIECE % ("_in" if alone else ""))
	if AudioServer.get_bus_index(&"Music") >= 0:
		_song.bus = &"Music"
	_cues.add_child(_song)
	_song.play()


# --- E --------------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	return "kick on her notes" if state == WAIT and Lantern._far(p, spot()) < 2.4 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_perform()
	return true


func _perform() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	_cues = Node3D.new()
	add_child(_cues)
	_over = false
	lane = 1
	board.call("_quiet", true)
	var keys := func(a: StringName) -> String: return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)
	var shots: Array = []
	if not alone:
		shots.append({"time": 3.4, "fov": 33.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var her: StageActor = _cellist.get("her")
				var f := her.face_point()
				var o := -her.global_basis.z.normalized()
				return {"from": f + o * 3.0 + Vector3(0, 0.1, 0), "look": f},
			"call": func() -> void:
				board.call("_after", 0.4, func() -> void: (_cellist.get("her") as StageActor).speak("octavia/cello_loud", "I shall be rather loud.", cin))})
	shots.append({"from": _w(Vector3(-2.7, 3.5, 4.3)), "to": _w(Vector3(-2.7, 3.5, 4.3)), "look": _w(Vector3(0.1, UP + 0.45, 0)), "ease": "hold", "time": 600.0, "fov": 46.0, "dof_amount": 0.0,
		"until": func() -> bool: return _over,
		"caption": "%s  %s  brick      %s  kick" % [keys.call(&"move_left"), keys.call(&"move_right"), keys.call(&"interact")],
		"call": func() -> void:
			player.global_position = _g(Vector3(0, 0, 1.05))
			_cellist.call("play", true)
			_begin()
			state = PLAY})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	for n in _notes:
		(n.node as Node3D).queue_free()
	_notes.clear()
	if _song != null:
		_song = null
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	_kick = 0.0
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, _set.global_rotation.y, 0)
	_cellist.call("play", false)
	if not _over:
		board.call("_quiet", false)
		state = WAIT
		return
	await _look_in()
	board.call("_quiet", false)
	player.visible = true
	ranch.call("_place_player", _g(Vector3(0.4, 0, 3.6)) + Vector3(0, 0.1, 0), 0.0)
	board.call("finish", &"cello")
	state = DONE
	# The hole stays, as long as you do.
	get_tree().create_timer(45.0, false).timeout.connect(strike)


# --- behind it --------------------------------------------------------------------------------------------------------

var _seats: Array[Node3D] = []
var _sign: Node3D
var _lamp: OmniLight3D


## A long dark room, seen from the hole at its end: they sit facing you.
func _build_room() -> void:
	_room = Node3D.new()
	add_child(_room)
	_room.global_position = ROOM
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.11, 0.17)
	dark.roughness = 1.0
	for w: Array in [[Vector3(9, 0.2, 14), Vector3(0, -0.1, -5)], [Vector3(9, 0.2, 14), Vector3(0, 4.3, -5)], [Vector3(0.2, 4.6, 14), Vector3(-4.3, 2.1, -5)], [Vector3(0.2, 4.6, 14), Vector3(4.3, 2.1, -5)], [Vector3(9, 4.6, 0.2), Vector3(0, 2.1, -11)]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = w[0]
		m.mesh = box
		m.material_override = dark
		_room.add_child(m)
		m.position = w[1]
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 11.0
	_lamp.light_energy = 0.0
	_lamp.light_color = Color(0.5, 1.0, 0.55)
	_lamp.position = Vector3(0, 3.0, -2.6)
	_room.add_child(_lamp)
	_seats.clear()
	if alone:
		var c := CellistScript.new()
		_room.add_child(c)
		c.position = Vector3(0, 0, -4.2)
		c.rotation.y = PI
		c.call("build", false)
		c.call("play", true)
		_lamp.light_color = Color(1.0, 0.85, 0.6)
		_seats.append(c)
		return
	# What the back rows stand on.
	for row: int in [1, 2]:
		var step := MeshInstance3D.new()
		var tread := BoxMesh.new()
		tread.size = Vector3(8.4, 0.28 * row, 1.7)
		step.mesh = tread
		step.material_override = dark
		_room.add_child(step)
		step.position = Vector3(0, 0.14 * row, -3.6 - 1.7 * row)
	_sign = GameProps.make(&"applause_sign")
	_room.add_child(_sign)
	_sign.position = Vector3(0, 2.9, -2.9)
	_light(false)
	var looks: Array = (preload("res://world/race_crowd.gd").TOWN as Array)
	for i in 9:
		var n := Node3D.new()
		_room.add_child(n)
		var row := i / 3
		n.position = Vector3(((i % 3) - 1) * 1.35 + 0.3 * (row % 2), 0.28 * row, -3.6 - 1.7 * row)
		n.rotation.y = PI
		var look: PonyLook = PonyLook.from_stock(looks[i % looks.size()][0])
		var body := Visuals.build(load("res://data/ponies/%s.tres" % look.donor) as PonyData)
		if body != null:
			n.add_child(body)
			PonyPaint.apply(body, look)
		preload("res://world/vanishing_cabinet.gd")._act(n, &"idle")
		_seats.append(n)


func _light(on: bool) -> void:
	GameProps.tint(_sign, Color(0.45, 1.0, 0.5) if on else Color(0.16, 0.2, 0.18), 1.3 if on else 0.0)
	_lamp.light_energy = 2.6 if on else 0.25


## They clap: a stamp each, all together, near enough.
func _clap(n: Node3D, times: int, every := 0.24) -> void:
	var y := n.position.y
	var tw := n.create_tween()
	for i in times:
		tw.tween_property(n, "position:y", y + 0.07, every * 0.45)
		tw.tween_property(n, "position:y", y, every * 0.55).set_ease(Tween.EASE_IN)


func _look_in() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	_build_room()
	player.visible = false
	var clap: AudioStreamPlayer = AudioStreamPlayer.new()
	add_child(clap)
	clap.stream = load("res://assets/audio/scenes/recital/applause.wav")
	clap.volume_db = -5.0
	var r := func(v: Vector3) -> Vector3: return ROOM + v
	var shots: Array = [
		# Closer, to the hole.
		{"from": _w(Vector3(-0.7, 1.9, 4.0)), "to": _w(Vector3(0, UP + 0.05, 1.1)), "look": _w(Vector3(0, UP, 0)), "time": 3.0, "fov": 44.0}]
	if alone:
		shots.append({"from": r.call(Vector3(0, 1.4, 1.2)), "to": r.call(Vector3(0, 1.4, -0.4)), "look": r.call(Vector3(0, 1.2, -4.2)), "time": 8.0, "fov": 44.0, "ease": "linear",
			"call": func() -> void:
				_lamp.light_energy = 2.0
				clap.stream = load(PIECE % "")
				# (The part with only a cello in it.)
				clap.play(2.8)
				# She has seen you. She plays.
				board.call("_after", 4.2, func() -> void:
					var her: StageActor = _seats[0].get("her")
					if her != null:
						her.express(&"sad", 0.8))})
	else:
		shots.append_array([
			{"from": r.call(Vector3(0, 1.5, 1.4)), "to": r.call(Vector3(0, 1.5, 0.9)), "look": r.call(Vector3(0, 1.5, -5.0)), "time": 9.5, "fov": 52.0, "ease": "linear",
				"call": func() -> void:
					# Nothing. Then the sign.
					board.call("_after", 2.4, func() -> void:
						_light(true)
						clap.play()
						for i in _seats.size():
							_clap(_seats[i], 14))
					board.call("_after", 6.2, func() -> void:
						_light(false)
						clap.stop())
					# One of them had not finished.
					board.call("_after", 7.6, func() -> void:
						_clap(_seats[1], 1, 0.5)
						board.call("_snd", "knock_1", _seats[1].global_position, -4.0))},
			{"time": 4.6, "fov": 32.0, "ease": "hold", "dof": "look",
				"setup": func() -> Dictionary:
					var her: StageActor = _cellist.get("her")
					var f := her.face_point()
					return {"from": f - her.global_basis.z.normalized() * 2.8 + Vector3(0.2, 0.05, 0), "look": f},
				"call": func() -> void:
					var her: StageActor = _cellist.get("her")
					her.express(&"sad", 1.2)
					board.call("_after", 1.4, func() -> void: her.speak("octavia/cello_house", "I played for them every night.", cin))}])
	await cin.play(shots, {"freeze": [player], "host": ranch})
	clap.queue_free()
	_room.queue_free()
	_room = null
	_seats.clear()
