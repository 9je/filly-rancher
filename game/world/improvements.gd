extends Node3D
## IMPROVEMENTS (docs/IMPROVEMENTS.md): the dark mirror of Spike's board. You sat down to tea; the morning
## after, the Mayor's easel is on the lawn by Sunny Acres. "Coming soon!" Six little watercolors, each with a
## flap: what is there now, and under it what will be. Lift one and like it, and you do it, today, yourself.
## One a day. None at all, if you would rather: then the sun on top smiles a little less.
##
## What you did stays done, on whatever route (left() of every job, at every start).
##
## In the story: vars imp_from (the day you had tea), imp_day (the last day you did one), imp_looked (the last
## day you looked); flags imp_seen and imp_<job>.

const ReaderScript := preload("res://systems/reader.gd")
const GameProps := preload("res://world/game_props.gd")
const ImproveScript := preload("res://world/improve.gd")
const PumpScript := preload("res://world/pump.gd")

const ROUTE := "reveal_route"
const FROM := "imp_from"
const LAST := "imp_day"
const LOOKED := "imp_looked"
const SEEN := "imp_seen"
## In the easel's order, row by row.
const JOBS: Array[StringName] = [&"ball", &"press", &"saw", &"water", &"carpet", &"stack"]
const SCRIPTS := {
	&"ball": "res://world/improve_ball.gd", &"press": "res://world/improve_press.gd", &"saw": "res://world/improve_saw.gd",
	&"water": "res://world/improve_water.gd", &"carpet": "res://world/improve_carpet.gd", &"stack": "res://world/improve_stack.gd",
}
## What the Mayor calls it.
const NAMES := {
	&"ball": "A nicer view", &"press": "A second shift", &"saw": "More light", &"water": "Real Sky Water",
	&"carpet": "Rainbow by the yard", &"stack": "A friend for the chimney",
}
const PAY := 1000
const MORE := 1000
const AT := Vector3(-77.4, 0.0, 6.6)
## It looks at the road.
const YAW := 1.25
const NEAR := 3.4
const PICTURES := "res://assets/textures/improve/"

var ranch: Node3D
var player: CharacterBody3D
var jobs := {}
var busy := false
var day := 0
var phase := 0
var _easel: Node3D
var _flaps: Array[Node3D] = []
var _under: Array[MeshInstance3D] = []
var _left := {}
var _spot: Marker3D
var _pick := 0
var _open := false
var _gone := false
var _go := false
var _cloth: Node3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "Improvements"
	ranch = ranch_
	player = player_
	Wade.dry = Rect2()
	for id in JOBS:
		if ResourceLoader.exists(SCRIPTS[id]):
			var j := (load(SCRIPTS[id]) as Script).new() as Node3D
			j.name = "Improve_%s" % id
			add_child(j)
			j.call("setup", self)
			jobs[id] = j
	_spot = Marker3D.new()
	add_child(_spot)


func story() -> Object:
	return ranch.call("get_story")


func has(flag: String) -> bool:
	return story() != null and bool(story().call("has_flag", flag))


func num(key: String, d: int) -> int:
	return int(story().call("get_var", key, d))


func on() -> bool:
	return story() != null and str(story().call("get_var", ROUTE, "")) == "steward"


func did(job: StringName) -> bool:
	return has("imp_%s" % job)


func how_many() -> int:
	return JOBS.filter(func(j: StringName) -> bool: return did(j)).size()


## The paint is still wet: some other story is not done with the place.
func wet(job: StringName) -> bool:
	return not jobs.has(job) or not bool((jobs[job] as Node).call("may"))


## Whether there is an easel at all: the day after the tea, for as long as there is something on it.
static func stands(route: String, from: int, day_: int, done: int) -> bool:
	return route == "steward" and from >= 0 and day_ > from and done < JOBS.size()


## Today's is still to do.
static func open_today(last: int, day_: int, phase_: int) -> bool:
	return last < day_ and phase_ < 3


## How the sun on top feels about you: 1, 0 or -1.
static func mood(from: int, last: int, day_: int) -> int:
	return clampi(2 - (day_ - maxi(from, last)), -1, 1)


func tick(phase_: int, day_: int) -> void:
	phase = phase_
	day = day_
	if story() == null or busy:
		return
	for id in JOBS:
		if did(id) and not _left.has(id) and jobs.has(id):
			lay_left(id)
			if DisplayServer.get_name() != "headless":
				return  # (One a tick: 27 ms for two of them.)
	if not did(&"ball") and not _left.has(&"sheds"):
		var n := Node3D.new()
		n.name = "Sheds"
		add_child(n)
		_left[&"sheds"] = n
		(jobs[&"ball"] as Node).call("sheds", n)
	if on() and num(FROM, -1) < 0:
		story().call("set_var", FROM, day)
	var want := stands(str(story().call("get_var", ROUTE, "")), num(FROM, -1), day, how_many())
	if want and _easel == null and bool(ranch.call("scene_free")) and _pictures_at_hand():
		_stand()
	elif not want and _easel != null and not busy:
		_easel.queue_free()
		_easel = null
	if _easel != null:
		_faces()


func lay_left(id: StringName) -> void:
	if id == &"ball" and _left.has(&"sheds"):
		(_left[&"sheds"] as Node).queue_free()
		_left.erase(&"sheds")
	var n := Node3D.new()
	n.name = "Left_%s" % id
	add_child(n)
	_left[id] = n
	(jobs[id] as Node).call("left", n)


func left_of(id: StringName) -> Node3D:
	return _left.get(id) as Node3D


# --- the ones who still live here -------------------------------------------------------------------------------

## Where to look, and from how far.
const RUINS := {
	&"ball": [Vector3(-117, 0, -14), 45.0], &"saw": [Vector3(67.5, 0, 52), 32.0], &"water": [Vector3(67, 0, -25), 30.0],
	&"carpet": [Vector3(-84.6, 0, 10.4), 30.0], &"stack": [Vector3(-88, 0, 2), 45.0],
}
const PONDER := 2.5
const AGAIN := 45000
var _ponder_t := 0.0
var _pondered := {}


## They do not say anything about it. Now and then one of them stops, and looks at what is left, for a while.
func _ponder(delta: float) -> void:
	_ponder_t += delta
	if _ponder_t < PONDER or busy or player == null or not is_instance_valid(player):
		return
	_ponder_t = 0.0
	var now := Time.get_ticks_msec()
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		if not is_instance_valid(n) or not n is Pony:
			continue
		var p := n as Pony
		if now - int(_pondered.get(p.get_instance_id(), -AGAIN)) < AGAIN:
			continue
		if not (p.state in [Pony.State.IDLE, Pony.State.GRAZE, Pony.State.WANDER]) or p.scene_hold or p.is_held() or p.is_following():
			continue
		if p.global_position.distance_to(player.global_position) > 24.0:
			continue
		var at := ruin_near(p.global_position)
		if at == Vector3.INF:
			continue
		_pondered[p.get_instance_id()] = now
		p.ponder(at, 4.5)
		return


## The nearest thing you have spoiled that can be seen from `p`.
func ruin_near(p: Vector3) -> Vector3:
	var best := Vector3.INF
	var far := INF
	for id: StringName in RUINS:
		if not _left.has(id):
			continue
		var at: Vector3 = RUINS[id][0]
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d < float(RUINS[id][1]) and d < far:
			far = d
			best = at
	return best


# --- the easel -----------------------------------------------------------------------------------------------

## The twelve pictures on it, read ahead: on the spot they were 60 ms of one frame.
var _read := {}
var _asked := false


func _pictures_at_hand() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	if not _asked:
		_asked = true
		for job in JOBS:
			for which: String in ["soon", "now"]:
				var path := PICTURES + "%s_%s.png" % [job, which]
				if ReaderScript.ask(path) == OK:
					_read[path] = null
		return _read.is_empty()
	var all := true
	for path: String in _read:
		if _read[path] == null:
			if ReaderScript.status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				all = false
			else:
				_read[path] = ReaderScript.take(path)
				if _read[path] == null:
					_read[path] = false  # (load() has the last word on it.)
	return all


func _stand() -> void:
	_asked = false
	_easel = ImproveScript.bright(GameProps.make(&"imp_easel"))
	add_child(_easel)
	_easel.global_position = ranch.call("_ground_point", AT)
	_easel.rotation.y = YAW
	_spot.global_position = ranch.call("_ground_point", AT + Basis(Vector3.UP, YAW) * Vector3(0, 0, 2.6))
	var lean := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-6.0)), Vector3(0, 1.95, 0.12))
	var board := Node3D.new()
	board.name = "Board"
	_easel.add_child(board)
	board.transform = lean
	_flaps.clear()
	_under.clear()
	for i in JOBS.size():
		var at := where(i)
		_under.append(_picture(board, at + Vector3(0, 0, 0.088), JOBS[i], "soon"))
		var f := ImproveScript.bright(GameProps.make(&"imp_flap"))
		board.add_child(f)
		f.position = at + Vector3(0, 0.38, 0.108)
		_picture(f, Vector3(0, -0.38, 0.012), JOBS[i], "now").scale = Vector3.ONE * 0.94
		_flaps.append(f)
	_read.clear()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.0, 3.0, 0.8)
	c.shape = b
	c.position.y = 1.5
	body.add_child(c)
	_easel.add_child(body)
	_faces()


## The middle of a picture, on the board.
static func where(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.96, 0.41 - 0.86 * (i / 3), 0.0)


static func _picture(on: Node3D, at: Vector3, job: StringName, which: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.82, 0.74)
	m.mesh = q
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var path := PICTURES + "%s_%s.png" % [job, which]
	if ResourceLoader.exists(path):
		s.albedo_texture = load(path)
	else:
		s.albedo_color = Color(0.98, 0.93, 0.8)
	m.material_override = s
	on.add_child(m)
	m.position = at
	return m


func _faces() -> void:
	var how := mood(num(FROM, day), num(LAST, -1), day)
	# (She knows about the plug.)
	if PumpScript.sulks(num(PumpScript.JAM_DAY, -1), day):
		how = maxi(-1, how - 1)
	for k: int in [1, 0, -1]:
		(_easel.find_child("Sun%d" % k, true, false) as Node3D).visible = k == how
	for i in JOBS.size():
		# Done: it is as she painted it, so there is nothing to lift.
		_flaps[i].visible = not did(JOBS[i])


func today() -> bool:
	return JOBS.any(func(j: StringName) -> bool: return not did(j) and not wet(j)) and _easel != null and open_today(num(LAST, -1), day, phase)


## Once a day, until you have been to look.
func lead() -> Node3D:
	return _spot if today() and num(LOOKED, -1) < day and not busy else null


func offer(p: Vector3) -> String:
	if busy or _easel == null or Cinematic.is_playing() or phase == 3 or Vector2(p.x - _spot.global_position.x, p.z - _spot.global_position.z).length() > NEAR:
		return ""
	return "look closer"


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_look()
	return true


func _key(a: StringName) -> String:
	return preload("res://world/improve.gd").key(a)


## The easel, close by; left and right, E, and back.
func _look() -> void:
	busy = true
	story().call("set_var", LOOKED, day)
	_gone = false
	_go = false
	_open = false
	# While you choose: what it will be heard with, read by another thread.
	for f in ResourceLoader.list_directory(ImproveScript.SND):
		if f.ends_with(".wav") and not ResourceLoader.has_cached(ImproveScript.SND + f):
			ReaderScript.ask(ImproveScript.SND + f)
	_pick = 0
	for i in JOBS.size():
		if not did(JOBS[i]) and not wet(JOBS[i]):
			_pick = i
			break
	ranch.call("_place_player", _spot.global_position + Vector3(0, 0.05, 0), YAW)
	var cin := Cinematic.shared(get_tree())
	var f := _easel.global_transform
	var look := f * Vector3(0, 2.02, 0.1)
	var shots: Array = []
	if not has(SEEN):
		shots.append({"from": f * Vector3(2.6, 1.3, 6.4), "to": f * Vector3(1.2, 1.9, 4.6), "look": f * Vector3(0, 2.3, 0), "time": 2.6, "fov": 44.0, "caption": "Coming soon!", "speaker": &"mayor",
			"call": func() -> void: player.visible = false})
	shots.append({"from": f * Vector3(0, 2.05, 3.55), "look": look, "time": 600.0, "fov": 40.0, "ease": "hold", "dof_amount": 0.0,
		"until": func() -> bool:
			if _go and _choosing:
				_choosing = false
				ranch.call("_music_dip", true)
				(jobs[JOBS[_pick]] as Node).call("begin", shots)
			return _gone or _go,
		"call": func() -> void:
			player.visible = false
			_say()})
	_choosing = true
	await cin.play(shots, {"freeze": [player], "host": ranch})
	_choosing = false
	story().call("set_flag", SEEN)
	player.visible = true
	for i in JOBS.size():
		_flaps[i].rotation.x = 0.0
		_flaps[i].scale = Vector3.ONE
	if _go:
		_do(JOBS[_pick])
	busy = false


var _choosing := false
var _wait := 0.0


func _say() -> void:
	var id := JOBS[_pick]
	var text := "%s %s  look    %s  lift    %s  leave it" % [_key(&"move_left"), _key(&"move_right"), _key(&"interact"), _key(&"move_back")]
	if did(id):
		text = "%s!" % NAMES[id]
	elif wet(id):
		text = str((jobs[id] as Node).call("why")) if jobs.has(id) else "Wet paint"
	elif _open:
		text = "%s   %s  do it    %s  not today" % [NAMES[id], _key(&"interact"), _key(&"move_back")] if today() else "%s. Tomorrow!" % NAMES[id]
	Cinematic.shared(get_tree()).line(text, &"mayor", 0.86)


func _process(delta: float) -> void:
	_ponder(delta)
	if not _choosing or _gone or _go or _easel == null:
		return
	_wait -= delta
	for i in JOBS.size():
		var f := _flaps[i]
		var want := -2.5 if i == _pick and _open else (-0.16 - 0.05 * sin(Time.get_ticks_msec() * 0.004) if i == _pick else 0.0)
		f.rotation.x = lerpf(f.rotation.x, want, 1.0 - exp(-delta * 11.0))
		f.scale = f.scale.lerp(Vector3.ONE * (1.05 if i == _pick else 1.0), 1.0 - exp(-delta * 12.0))
		_under[i].scale = _under[i].scale.lerp(Vector3.ONE * (1.05 if i == _pick else 1.0), 1.0 - exp(-delta * 12.0))
	if _wait > 0.0:
		return
	var step := int(Input.is_action_just_pressed(&"move_right")) - int(Input.is_action_just_pressed(&"move_left"))
	if step != 0 or Input.is_action_just_pressed(&"move_forward"):
		_pick = posmod(_pick + (step if step != 0 else -3), JOBS.size())
		_open = false
		_wait = 0.12
		SceneSound.play(ranch, &"pinkie_squeak", -14.0)
		_say()
	elif Input.is_action_just_pressed(&"interact"):
		if did(JOBS[_pick]) or wet(JOBS[_pick]):
			SceneSound.play(ranch, &"rock_plonk", -14.0)
		elif not _open:
			_open = true
			_wait = 0.35
			SceneSound.play(ranch, &"letters_flutter", -8.0)
			_say()
		elif today():
			_go = true
			SceneSound.play(ranch, &"fanfare", -10.0)
	elif Input.is_action_just_pressed(&"move_back"):
		if _open:
			_open = false
			_wait = 0.2
			_say()
		else:
			_gone = true


func _do(id: StringName) -> void:
	ranch.call("_music_dip", false)
	if not bool((jobs[id] as Node).call("finish")):
		return
	var bits := PAY + int(round(MORE * clampf(float((jobs[id] as Node).get("well")), 0.0, 1.0) / 50.0)) * 50
	story().call("set_flag", "imp_%s" % id)
	story().call("set_var", LAST, day)
	story().call("set_var", "gray_sent", num("gray_sent", 0) + 1)
	(ranch.get("_economy") as Object).call("grant", bits)
	ranch.call("_toast", "+%d bits" % bits)
	if not _left.has(id):
		lay_left(id)
	_faces()
