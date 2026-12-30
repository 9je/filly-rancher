extends Node3D
## THE KEY (docs/HEIST.md, the first of the six jobs on the heist board). Dusk, at Trixie's stage.
##
## The Mayor has come to the show. Front row, and the keys to everything hang from the chair
## beside her. While a trick is on she sees nothing else; between tricks she looks round to see who else came.
## So: tiptoe while Trixie is at it, stand like anypony when she is not, and by the front hedge be behind
## it. Swap the key with the heart on it for a carrot, and be gone before she claps.
##   Run near her and she hears you. Move while she looks and you are asked, nicely, to sit at the back.
## If you sent Trixie away the Mayor still comes, and looks at the empty stage and hums. When she stops
## humming, stop. There is less of it to hide in.
##
## Made and struck again by itself; what it needs of the story is in heist_board.gd (finish(&"key")).

const GameProps := preload("res://world/game_props.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const BarkScript := preload("res://ui/bark.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const RaceCrowd := preload("res://world/race_crowd.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const ChairSit := preload("res://world/chair_sit.gd")
const SEAT_UP := 0.54
const TRIXIE := &"trixie"
## On the lawn before Trixie's stage (vanishing_cabinet.gd _p): x along it, z out from it.
const HERS := Vector2(-0.5, 4.3)
const ROWS: Array[Vector2] = [Vector2(-2.6, 4.4), Vector2(2.6, 4.4), Vector2(-3.4, 7.2), Vector2(-1.8, 7.2), Vector2(1.6, 7.2), Vector2(3.0, 7.2),
	Vector2(-2.6, 10.0), Vector2(-1.0, 10.0), Vector2(2.4, 10.0)]
const SITTERS: Array[int] = [0, 2, 5, 6]
const HEDGE := Vector2(-0.9, 6.0)
const BACK := Vector2(0.6, 13.6)
## The chair beside her, that nopony takes: her keys are on it.
const KEYS := Vector2(0.75, 4.35)
const REACH := 1.5
## Nearer than this she sees you standing there, unless you are behind the hedge.
const TOO_NEAR := 2.7
const HEARS := 8.5
## Faster than this is running (tiptoe is player.gd SNEAK_SPEED).
const LOUD := 4.2
const GRAB := 1.1
## How long each trick holds her; the last one is as long as they get.
const TRICKS: Array[float] = [6.0, 5.0, 4.2, 5.4]
const HUMS: Array[float] = [4.6, 3.6, 5.0, 3.0]
const WARN := 0.75
const LOOK := 1.9
const CAST_FROM := 55.0
const LEFT := 70.0

enum { OFF, WAIT, TRICK, WARNED, LOOKING, SWAP, BUSY, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var cab: Node3D
var state := OFF
var mayor: Npc
var her: StageActor
var falls := 0
var alone := false

var _set: Node3D
var _ring: Node3D
var _carrot: Node3D
var _crowd: Array[Node3D] = []
var _t := 0.0
var _round := 0
var _spark := 0.0
var _rocket := 4.0
var _hum: AudioStreamPlayer3D
var _glance := 0.0
var _aim := 0.0
var _told := false


func setup(board_: Node3D) -> void:
	name = "JobKey"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func due(phase: int) -> bool:
	return not bool(board.call("done", &"key")) and phase == WorldStateScript.Phase.DUSK


## The clock's word, a few times a second.
func tick(phase: int) -> void:
	cab = ranch.call("vanishing_cabinet")
	if cab == null or cab.get("_set") == null or state == DONE:
		return
	var far := _far(player.global_position, spot())
	if state == OFF:
		# (3: something else is on up there. It came on over her own show, and there were two of her on one mark.)
		if due(phase) and far < CAST_FROM and not int(cab.get("state")) in [3, 5] and bool(ranch.call("scene_free")) \
				and (bool(board.call("sent", TRIXIE)) or StageActor.may_stand(TRIXIE)):
			_call()
	elif state != BUSY and (far > LEFT or state == WAIT and not due(phase)):
		strike()


func spot() -> Vector3:
	return _p(BACK) if cab != null else Vector3.INF


func _p(at: Vector2, up := 0.0) -> Vector3:
	return cab.call("_p", at, up)


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the house -----------------------------------------------------------------------------------

func _call() -> void:
	alone = board.call("sent", TRIXIE)
	# Her own show makes way for this one.
	cab.call("_send_cast_home")
	cab.set("state", 3)
	state = WAIT
	_round = 0
	_set = Node3D.new()
	add_child(_set)
	for i in ROWS.size():
		_chair(ROWS[i])
		if i in SITTERS:
			_sitter(i)
	_chair(HERS)
	_chair(KEYS)
	var hedge := GameProps.make(&"show_hedge")
	_set.add_child(hedge)
	hedge.global_position = _p(HEDGE)
	_solid(_p(HEDGE), Vector3(1.5, 1.0, 0.5))
	mayor = MayorIntroScript.make_mayor(_set, _p(HERS, 0.0), null)
	mayor.set_physics_process(false)
	mayor.global_position = _p(HERS)
	_clip(&"idle")
	_turn(0.0, 0.0)
	ChairSit.sit(_body(), SEAT_UP)
	_ring = GameProps.make(&"heist_ring")
	_set.add_child(_ring)
	_ring.global_position = _p(KEYS, 0.98) + Vector3(0, 0, 0.36)
	_ring.scale = Vector3.ONE * 1.25
	_ring.rotation.y = 0.12
	_carrot = _ring.get_node(^"Carrot")
	_carrot.visible = false
	if not alone:
		her = StageActor.spawn(self, TRIXIE, cab.call("_mark"))
		her.only_one()
		her.face(_p(HERS))
		her.express(&"smug", 0.0)


func strike() -> void:
	_hum_to(false)
	if her != null and is_instance_valid(her):
		her.queue_free()
	her = null
	if _set != null:
		_set.queue_free()
	_set = null
	mayor = null
	_ring = null
	_crowd.clear()
	if state != DONE:
		state = OFF
	if cab != null:
		cab.set("state", 0)


func _chair(at: Vector2) -> void:
	var c := GameProps.make(&"recital_chair")
	_set.add_child(c)
	c.global_position = _p(at)
	c.rotation.y = PI
	(c.get_node(^"Bow") as Node3D).visible = false
	GameProps.tint(c.get_node(^"Cushion") as Node3D, Color(0.72, 0.62, 0.95) if at != HERS else Color(0.95, 0.3, 0.4))
	_solid(_p(at), Vector3(0.6, 0.8, 0.6))


func _solid(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	_set.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)


func _sitter(i: int) -> void:
	var look: PonyLook = PonyLook.from_stock(RaceCrowd.TOWN[i % RaceCrowd.TOWN.size()][0])
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var body := Visuals.build(data) if data != null else null
	if body == null:
		return
	var n := Node3D.new()
	n.name = "Seat%d" % i
	n.add_child(body)
	_set.add_child(n)
	PonyPaint.apply(body, look)
	n.global_position = _p(ROWS[i])
	# Down on the chair: the "sit" clip is for the grass, and left them standing through the seat.
	cab.call("_act", n, &"idle")
	ChairSit.sit(body, SEAT_UP)
	_crowd.append(n)


func _body() -> Node3D:
	var v := mayor.get_node_or_null(^"Visuals") as Node3D
	return v if v != null else mayor


func _clip(clip: StringName) -> void:
	for a: AnimationPlayer in mayor.find_children("*", "AnimationPlayer", true, false):
		if a.has_animation(clip):
			a.play(clip, 0.25)
			return


## 0 is the stage; PI is you.
func _turn(yaw: float, secs: float) -> void:
	_aim = yaw
	if secs <= 0.0:
		_body().rotation.y = yaw
		mayor.set("_yaw", yaw)
		return
	var tw := mayor.create_tween()
	tw.tween_property(_body(), "rotation:y", yaw, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- the show -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if state == OFF or state == BUSY or state == DONE or player == null or Cinematic.is_playing():
		return
	var at := player.global_position
	var far := _far(at, _p(HERS))
	if state == WAIT:
		_rocket -= delta
		if _rocket <= 0.0 and far > 18.0 and not alone:
			_rocket = 9.0
			cab.call("rocket", _p(Vector2(-1.5, -0.8), 0.6), clampf(far * 0.3, 7.5, 17.0))
		if far < 14.5 and bool(ranch.call("scene_free")):
			_curtain()
		return
	_t -= delta
	match state:
		TRICK, SWAP:
			_sparks(delta)
			if far < HEARS and _fast() and state == TRICK:
				_shush()
				_warn()
			elif _t <= 0.0 and state == TRICK:
				_warn()
		WARNED:
			if _t <= 0.0:
				state = LOOKING
				_t = LOOK
				_glance = 0.35
				_turn(PI + randf_range(-0.25, 0.25), 0.3)
		LOOKING:
			# A moment to stop in: nopony stops on the spot.
			_glance -= delta
			if _glance <= 0.0 and seen():
				_caught()
			elif _t <= 0.0:
				_trick()


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


## Really running: letting go of tiptoe as you stop is not.
func _fast() -> bool:
	return _speed() > LOUD and not bool(player.call("is_sneaking"))


## Behind the hedge, from where she sits.
func hidden() -> bool:
	var a := _p(HERS)
	var b := player.global_position
	var h := _p(HEDGE)
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ah := Vector2(h.x - a.x, h.z - a.z)
	var k := ah.dot(ab) / maxf(ab.length_squared(), 0.01)
	return k > 0.0 and k < 1.0 and (ab * k - ah).length() < 0.7


## Would she notice you now?
func seen() -> bool:
	if hidden():
		return false
	var far := _far(player.global_position, _p(HERS))
	return far < 16.0 and _speed() > 0.45 or far < TOO_NEAR


func _curtain() -> void:
	state = BUSY
	var m := func() -> Vector3: return _p(HERS, 1.72)
	var cin := Cinematic.shared(get_tree())
	var shots: Array = []
	if not alone:
		shots.append({"from": _p(Vector2(1.6, 7.6), 1.7), "to": _p(Vector2(1.1, 6.4), 1.8), "look": (cab.call("_mark") as Vector3) + Vector3(0, 1.0, 0), "time": 3.6, "fov": 46.0,
			"call": func() -> void:
				her.clip(&"rear")
				her.express(&"grin")
				_later(0.4, func() -> void: her.speak("trixie/key_tonight", "Tonight: a VERY special guest!", cin))})
	else:
		shots.append({"from": _p(Vector2(0.9, 8.6), 2.3), "to": _p(Vector2(0.8, 7.4), 2.1), "look": (cab.call("_mark") as Vector3) + Vector3(-0.6, 0.6, 0), "time": 4.2, "fov": 48.0,
			"call": func() -> void: _hum_to(true)})
	shots.append({"from": _p(Vector2(-2.6, 1.7), 1.7), "to": _p(Vector2(-2.3, 1.6), 1.7), "look": m.call(), "time": 2.6, "fov": 34.0,
		"call": func() -> void: MayorIntroScript.wear(mayor, &"happy")})
	# Round behind her, and there they hang.
	shots.append({"from": _p(Vector2(2.2, 7.4), 1.7), "to": _p(Vector2(1.25, 5.9), 1.05), "look": m.call() - Vector3(0, 0.3, 0), "look_to": _ring.global_position - Vector3(0, 0.25, 0), "time": 3.4, "fov": 42.0, "fov_to": 28.0,
		"call": func() -> void: _later(1.9, func() -> void: _jingle())})
	player.visible = false
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	cab.call("_stand_player", _p(BACK), _p(HERS))
	if not _told:
		_told = true
		if not _crowd.is_empty():
			BarkScript.pop(_crowd[-1], "Shh! Tiptoe. [%s]" % InputDeviceScript.hint(&"sneak"), 5.0)
	_trick()


func _trick() -> void:
	state = TRICK
	var list: Array[float] = HUMS if alone else TRICKS
	# Asked to sit down a few times, you are given longer.
	_t = list[_round % list.size()] + minf(falls, 4) * 0.7
	_round += 1
	_turn(0.0, 0.45)
	_spark = 0.25
	if alone:
		_hum_to(true)
		return
	her.express(&"grin")
	HornGlow.cast(her, _t)
	her.clip([&"rear", &"hop", &"rear", &"dance"][_round % 4])
	_later(0.5, func() -> void: _applause())


func _warn() -> void:
	state = WARNED
	_t = WARN
	_turn(_aim + (0.9 if _round % 2 else -0.9), 0.5)
	if alone:
		_hum_to(false)
		return
	her.clip(&"idle")
	HornGlow.fade(her)
	her.express(&"smug")
	cab.call("_snd", &"tada", cab.call("_mark"), -9.0)


## Stars off her horn while it lasts, thinning out as it ends: how long you have.
func _sparks(delta: float) -> void:
	_spark -= delta
	if _spark > 0.0 or alone:
		return
	_spark = lerpf(0.75, 0.22, clampf(_t / 4.0, 0.0, 1.0))
	var a := randf() * TAU
	cab.call("_twinkle", (cab.call("_mark") as Vector3) + Vector3(cos(a) * 0.9, 1.9 + 0.5 * sin(a), sin(a) * 0.4), 5 if _t > 1.5 else 2, 0.7 if _t > 1.5 else 0.35, [Color(0.75, 0.5, 1.0), Color(1.0, 0.85, 0.35), Color(0.36, 0.66, 1.0)][randi() % 3])


func _applause() -> void:
	if state != TRICK:
		return
	for n in _crowd:
		_bounce(n)
	cab.call("_snd", &"stomps", _p(Vector2(0, 7)), -4.0)


func _shush() -> void:
	var near: Node3D = null
	for n in _crowd:
		if not is_instance_valid(n):
			continue
		if near == null or _far(n.global_position, player.global_position) < _far(near.global_position, player.global_position):
			near = n
	if near != null:
		# (With the key for it: told once at the start, and by the third row nopony knew it any more.)
		BarkScript.pop(near, "Shh! Tiptoe. [%s]" % InputDeviceScript.hint(&"sneak"), 2.4)


func _caught() -> void:
	state = BUSY
	falls += 1
	MayorIntroScript.wear(mayor, &"happy")
	BarkScript.pop(mayor, "There's room at the back, dear.", 2.4, &"mayor")
	await get_tree().create_timer(1.5, false).timeout
	if state != BUSY or _set == null:
		return
	cab.call("_stand_player", _p(BACK), _p(HERS))
	_trick()


# --- E --------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if state != TRICK and state != WARNED or _ring == null:
		return ""
	return "swap it" if _far(p, _ring.global_position) < REACH else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	# With her head already turning there is not the time.
	var ok := state == TRICK and _t > GRAB * 0.5
	state = SWAP
	_jingle()
	player.velocity = Vector3.ZERO
	var k := _ring.get_node(^"Key") as Node3D
	var tw := _ring.create_tween()
	tw.tween_property(_ring, "rotation:z", 0.25, GRAB * 0.25)
	tw.tween_property(k, "position:y", k.position.y - 0.12, GRAB * 0.35)
	tw.tween_property(_ring, "rotation:z", 0.0, GRAB * 0.4)
	await tw.finished
	if state != SWAP:
		return true
	if not ok:
		k.position.y += 0.12
		_turn(PI, 0.2)
		_caught()
		return true
	k.visible = false
	_carrot.visible = true
	_bow()
	return true


## The biggest one she has, and the Mayor goes home happy.
func _bow() -> void:
	state = BUSY
	_hum_to(false)
	var cin := Cinematic.shared(get_tree())
	player.visible = false
	var c := _ring.global_position - Vector3(0, 0.25, 0)
	var shots: Array = [
		{"from": c + Vector3(0.55, 0.2, 1.3), "to": c + Vector3(0.25, 0.1, 0.95), "look": c, "time": 2.4, "fov": 34.0}]
	if not alone:
		shots.append({"from": _p(Vector2(1.4, 15.5), 1.5), "to": _p(Vector2(1.0, 14.6), 1.4), "look": (cab.call("_mark") as Vector3) + Vector3(-0.4, 4.6, 0), "time": 3.8, "fov": 62.0,
			"call": func() -> void:
				her.clip(&"rear")
				for i in 3:
					_later(0.25 + 0.4 * i, func() -> void: cab.call("rocket", _p(Vector2(-2.0 + 2.0 * i, -1.2), 0.8), 9.0 + i))
				_later(1.5, func() -> void: _all_hop())})
	shots.append({"from": _p(Vector2(0.6, 1.2), 1.6), "to": _p(Vector2(0.5, 1.4), 1.6), "look": _p(HERS, 1.4), "time": 3.8, "fov": 40.0,
		"call": func() -> void:
			_turn(-0.35, 0.5)
			_ring.reparent(mayor)
			_ring.create_tween().tween_property(_ring, "position", Vector3(0.34, 1.35, -0.5), 0.7).set_trans(Tween.TRANS_BACK)
			_later(0.9, func() -> void: _jingle())
			_later(1.2, func() -> void: cin.line("Lovely show. Early start, dear.", &"mayor"))})
	if not alone:
		shots.append({"time": 3.4, "fov": 30.0, "ease": "hold",
			"setup": func() -> Dictionary:
				mayor.visible = false
				her.face(_p(Vector2(0.6, 6.0)))
				var f := her.face_point()
				return {"from": f + Vector3(0.35, 0.25, 3.0), "look": f + Vector3(0, 0.12, 0)},
			"call": func() -> void:
				her.express(&"smug")
				_later(0.4, func() -> void: her.speak("trixie/key_nothing", "Trixie saw nothing.", cin))
				_later(1.9, func() -> void: her.express(&"grin"))})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	board.call("finish", &"key")
	state = DONE
	strike()


func _all_hop() -> void:
	for n in _crowd:
		_bounce(n)
	cab.call("_snd", &"stomps", _p(Vector2(0, 7)), 0.0)


## Up and down on her chair, each in her own time.
func _bounce(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	var y := _p(Vector2.ZERO).y
	var tw := n.create_tween()
	tw.tween_interval(absf(sin(float(hash(n.name)))) * 0.25)
	for k in 4:
		tw.tween_property(n, "global_position:y", y + 0.16, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "global_position:y", y, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _later(secs: float, f: Callable) -> void:
	if _set == null:
		return
	var tw := _set.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _jingle() -> void:
	if _ring != null:
		board.call("_snd", "keys", _ring.global_position, -2.0)


func _hum_to(on: bool) -> void:
	if on and _hum == null and mayor != null:
		_hum = AudioStreamPlayer3D.new()
		var s := load("res://assets/audio/scenes/heist/hum.wav") as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		_hum.stream = s
		_hum.unit_size = 12.0
		if AudioServer.get_bus_index(&"Effects") >= 0:
			_hum.bus = &"Effects"
		mayor.add_child(_hum)
		_hum.position = Vector3(0, 1.3, -0.4)
		_hum.play()
	elif not on and _hum != null:
		if is_instance_valid(_hum):
			_hum.queue_free()
		_hum = null
