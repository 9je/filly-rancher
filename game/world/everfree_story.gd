extends Node3D
## WHERE FLUTTERSHY WENT (docs/AREA_EVERFREE.md). The morning after her house fell down she is gone.
## The roots in the south bank have opened, and Angel sits in front of them with a bell.
##
## He leads. The first heap of branches stirs as he hops by it: that is all the telling there is.
## Three more of hers are out on the caps in the bog. Over the bridge, in the hall of the old castle,
## the dark has eyes in it, a great many. Then the fireflies come up, and it is every animal in the
## valley, and she is hiding them. She has counted the tags.
##
## State is in the story: flags wood_met (the hello by the roots), wood_found; var wood_kits (bits:
## which of the three are with you). Everything is laid out again from those.

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const Bunnies := preload("res://encounters/visits/fluttershy_bunnies.gd")
const WolfScript := preload("res://world/timber_wolf.gd")
const PonyNavScript := preload("res://world/pony_nav.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const HER := &"fluttershy"
const FOUND := "wood_found"
## The heaps: just off the way, so that going round one is going past it.
const WOLVES: Array[Vector2] = [Vector2(4.4, 17), Vector2(-8.6, 29), Vector2(-1.4, 39), Vector2(-7.6, 49), Vector2(4.6, 57.5),
	Vector2(15.2, 89.5), Vector2(1.2, 92), Vector2(-5.4, 101)]
## Where a wolf puts you down.
const LANTERNS: Array[Vector2] = [Vector2(1.6, 6), Vector2(-6.4, 26), Vector2(-2.6, 44), Vector2(3.6, 60), Vector2(6.4, 90), Vector2(-4.0, 106)]
const KITS: Array[Vector2] = [Vector2(15.6, 76.4), Vector2(4.4, 75.4), Vector2(12.4, 82.4)]
const KIT_FUR: Array[Color] = [Color(0.72, 0.46, 0.26), Color(0.46, 0.34, 0.3), Color(0.95, 0.86, 0.7)]
const HALL := Vector2(-2.0, 154.0)

var deep: Node3D
var ranch: Node3D
var player: CharacterBody3D
var wolves: Array[Node3D] = []
var angel: Node3D
var her: StageActor
var _bars: Node3D
var _bars_body: StaticBody3D
var _s := 2.0
var _beat := 0.0
var _bell_t := 0.0
var _busy := false
var _laid := false
var _trail: PackedVector3Array = PackedVector3Array()
var _line: Array[Dictionary] = []
var _kits: Array[Node3D] = []
var _met_wolf := false
var _len := 0.0
## For the probes: open whatever the story says.
var force_open := false


func setup(deep_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "EverfreeStory"
	deep = deep_
	ranch = ranch_
	player = player_
	var way: Array = deep.get("WAY")
	for i in way.size() - 1:
		_len += Vector2(way[i].x, way[i].y).distance_to(Vector2(way[i + 1].x, way[i + 1].y))
	_shut()


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func found() -> bool:
	return _flag(FOUND)


## The roots open the day after her house came down, and stay open.
func is_open() -> bool:
	if force_open or found():
		return true
	var st := _story()
	return st != null and _flag("stray_down") and _day > int(st.call("get_var", "stray_day", 0))


var _day := 0
func tick(_phase: int, day: int) -> void:
	_day = day
	if not is_open():
		return
	ranch.call("open_story_zone", &"everfree")
	var p := player.global_position
	if _bars != null and (found() or p.distance_to(_bars.global_position) < 34.0 or bool(deep.get("inside"))):
		_part()
	if found() or bool(deep.get("inside")) or Cinematic.is_playing():
		return
	# He comes for you wherever you are, and comes again if you have wandered off.
	_lost = 0.0 if angel != null and angel.global_position.distance_to(p) < 40.0 else _lost + 0.4
	if angel == null or _lost > 12.0 and _s < -31.0:
		_call_angel()


func _shut() -> void:
	_bars = GameProps.make(&"ef_bars")
	add_child(_bars)
	_bars.global_position = deep.get("MOUTH") + Vector3(0, 0.05, -0.2)
	_bars_body = StaticBody3D.new()
	_bars_body.collision_layer = LayersScript.PROPS
	_bars_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(4.4, 4.0, 0.5)
	cs.shape = b
	cs.position.y = 2.0
	_bars_body.add_child(cs)
	_bars.add_child(_bars_body)


## Down into the ground, creaking, if she is there to see it.
func _part() -> void:
	var b := _bars
	_bars = null
	if player.global_position.distance_to(b.global_position) < 50.0:
		_snd("strays/groan", b.global_position, 0.0)
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", b.position.y - 4.6, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(b.queue_free)
	else:
		b.queue_free()


# --- laid out when the wood is ----------------------------------------------------------------

func lay() -> void:
	if _laid:
		return
	_laid = true
	for i in WOLVES.size():
		var w := WolfScript.new()
		add_child(w)
		w.setup(player, Callable(deep, "ground"), deep.call("at", WOLVES[i].x, WOLVES[i].y), 100 + i)
		w.caught.connect(_caught.bind(w))
		w.hears = not found()
		wolves.append(w)
	for i in KITS.size():
		var b := _bunny(KIT_FUR[i])
		add_child(b)
		b.scale = Vector3.ONE * 1.35
		_kits.append(b)
		var pad := GameProps.make(&"ef_pad")
		add_child(pad)
		var y: float = (deep.get("o") as Vector3).y + float(deep.get("BOG_WATER"))
		pad.global_position = Vector3((deep.get("o") as Vector3).x + KITS[i].x, y - 0.1, (deep.get("o") as Vector3).z + KITS[i].y)
		deep.call("_solid", pad, LayersScript.TERRAIN)
		b.global_position = pad.global_position + Vector3(0, 0.5, 0)
		if found():
			b.visible = false
	if found():
		_safe()


## Once she is found the heaps are only heaps, and somebunny sleeps on each.
func _safe() -> void:
	for i in wolves.size():
		wolves[i].hears = false
		var b := _bunny(KIT_FUR[i % 3])
		add_child(b)
		b.scale = Vector3.ONE * 1.2
		b.global_position = wolves[i].home + Vector3(0, 0.42, 0)
		b.rotation.y = i * 1.9


## A bunny of another color than Angel's.
static func _bunny(c: Color) -> Node3D:
	return Critters._model(Critters.BUNNY, "Bunny", &"bunny", {"fur": c})


## The road from you to the roots, and Angel on it, a little ahead.
var _road := PackedVector3Array()
var _road_len := 0.0
var _lost := 0.0
func _call_angel() -> void:
	var foot: Vector3 = deep.get("MOUTH")
	var end := Vector3(foot.x + 1.6, 0, foot.z - 2.4)
	end.y = float(deep.call("ground", end.x, end.z))
	var from := player.global_position
	if from.y < -20.0 or absf(from.x) > 200.0:
		return
	if from.distance_to(end) > 14.0:
		if not PonyNavScript.is_ready():
			return
		_road = PonyNavScript.route(from, end)
		if _road.size() < 2:
			return
	else:
		_road = PackedVector3Array([from, end])
	_road_len = 0.0
	for i in _road.size() - 1:
		_road_len += _flat(_road[i], _road[i + 1])
	if angel == null:
		angel = Bunnies._angel()
		add_child(angel)
		angel.scale = Vector3.ONE * 1.7
	_lost = 0.0
	_s = -31.0 - maxf(_road_len - 6.5, 0.0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A place along the way by its length from the tunnel's end; before 0 is the tunnel and its mouth.
func along(s: float) -> Vector3:
	if s < 0.0:
		var t: Array = deep.get("TUNNEL")
		var u := s + 31.0
		var foot: Vector3 = deep.get("MOUTH")
		if u < 0.0:
			var left := -u
			for i in range(_road.size() - 1, 0, -1):
				var l := _flat(_road[i], _road[i - 1])
				if left <= l or i == 1:
					var r := _road[i].lerp(_road[i - 1], clampf(left / maxf(l, 0.01), 0.0, 1.0))
					r.y = float(ranch.get("rnl_world").call("surface_at", r.x, r.z))
					return r
				left -= l
			return foot
		for i in t.size() - 1:
			var d: float = (t[i] as Vector2).distance_to(t[i + 1])
			if u <= d:
				var q: Vector2 = (t[i] as Vector2).lerp(t[i + 1], u / d)
				foot += deep.get("AWAY") if bool(deep.get("inside")) else Vector3.ZERO
				return foot + Vector3(q.x, 0.14 + q.y * float(deep.get("CLIMB")), q.y)
			u -= d
		return deep.get("o")
	var way: Array = deep.get("WAY")
	for i in way.size() - 1:
		var a := Vector2(way[i].x, way[i].y)
		var b := Vector2(way[i + 1].x, way[i + 1].y)
		var d := a.distance_to(b)
		if s <= d or i == way.size() - 2:
			var q := a.lerp(b, clampf(s / d, 0.0, 1.0))
			var p: Vector3 = deep.call("at", q.x, q.y)
			# Over the bridge.
			if q.y > 109.0 and q.y < 132.0:
				var k := clampf((q.y - 109.5) / 22.0, 0.0, 1.0)
				p.y = (deep.get("o") as Vector3).y + lerpf(float(deep.call("h", -2.0, 107.0)), float(deep.call("h", -2.0, 133.5)), k) + 0.1 - 1.5 * sin(PI * k)
			# Round the bog, and from cap to cap.
			return p
		s -= d
	return deep.get("o")


func _process(delta: float) -> void:
	if player == null or _busy:
		return
	var p := player.global_position
	if angel != null and not found():
		_lead(delta, p)
	if not _laid or not bool(deep.get("inside")):
		return
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(p) > 0.35:
		_trail.append(p)
		if _trail.size() > 60:
			_trail.remove_at(0)
	_follow(delta)
	var o: Vector3 = deep.get("o")
	var q := Vector2(p.x - o.x, p.z - o.z)
	if not found():
		for i in _kits.size():
			if not _kits[i].has_meta(&"with") and Vector2(KITS[i].x - q.x, KITS[i].y - q.y).length() < 2.0:
				_kits[i].set_meta(&"with", true)
				_line.append({"n": _kits[i], "beat": 0.0})
				_snd("strays/jingle", _kits[i].global_position, 0.0)
		if q.y > HALL.y and absf(q.x - HALL.x) < 9.0 and player.is_on_floor() and not Cinematic.is_playing():
			_find_her()


## Angel goes on ahead, waits, and looks round. He does not wait patiently.
func _lead(delta: float, p: Vector3) -> void:
	var here := along(_s)
	var far := Vector2(here.x - p.x, here.z - p.z).length()
	var going := far < 7.5 and _s < _len - 24.0
	if going:
		# A little quicker than you, whatever you do.
		_s += delta * maxf(4.4, Vector2(player.velocity.x, player.velocity.z).length() * 1.08)
		_beat += delta * 3.4
		if fposmod(_beat, 1.0) < delta * 3.4:
			_snd("strays/pat", angel.global_position, -13.0)
	elif fposmod(_beat, 1.0) > 0.05:
		_beat = move_toward(_beat, ceilf(_beat), delta * 3.4)
	var next := along(_s)
	var ahead := along(_s + 0.6)
	var k := fposmod(_beat, 1.0)
	angel.global_position = next + Vector3(0, sin(PI * k) * 0.45, 0)
	var look := ahead if going else p
	var d := look - next
	if Vector2(d.x, d.z).length() > 0.05:
		angel.rotation.y = lerp_angle(angel.rotation.y, atan2(-d.x, -d.z), clampf(delta * 9.0, 0.0, 1.0))
	_bell_t -= delta
	if _bell_t <= 0.0 and far < 40.0:
		_bell_t = 0.9 if going else 2.6
		_snd("strays/jingle", angel.global_position, -4.0)
	if _laid and not _met_wolf and not wolves.is_empty() and next.distance_to(wolves[0].home) < 5.0 and far < 14.0:
		_met_wolf = true
		wolves[0].call("stir", 0.5)


## The ones who have come with you, nose to tail.
func _follow(delta: float) -> void:
	for i in _line.size():
		var n: Node3D = _line[i].n
		var k := _trail.size() - 1 - 5 * (i + 1)
		if k < 0:
			continue
		var to := _trail[k]
		var d := to - n.global_position
		d.y = 0.0
		if d.length() > 0.25:
			var step := minf(d.length(), delta * clampf(d.length() * 2.4, 2.0, 9.0))
			var at := n.global_position + d.normalized() * step
			_line[i].beat = float(_line[i].beat) + delta * 3.6
			at.y = lerpf(n.global_position.y - sin(PI * fposmod(float(_line[i].beat) - delta * 3.6, 1.0)) * 0.3, to.y, clampf(delta * 8.0, 0.0, 1.0)) \
				+ sin(PI * fposmod(float(_line[i].beat), 1.0)) * 0.3
			n.global_position = at
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), clampf(delta * 10.0, 0.0, 1.0))


## By the scruff, back to the last light you passed. Nothing is lost but the ground.
func _caught(_w: Node3D) -> void:
	if _busy:
		return
	_busy = true
	var o: Vector3 = deep.get("o")
	var z := player.global_position.z - o.z
	var back := LANTERNS[0]
	for l in LANTERNS:
		if l.y < z - 2.0:
			back = l
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	_snd("strays/slam", player.global_position, -2.0)
	await ranch.call("_palace_fade_to", 1.0, 0.18)
	for w in wolves:
		w.call("reset")
	var at: Vector3 = deep.call("at", back.x, back.y, 0.1)
	var on: Vector3 = deep.call("at", back.x, back.y + 6.0)
	ranch.call("_place_player", at, atan2(-(on.x - at.x), -(on.z - at.z)))
	_trail.clear()
	# He is where you left off: a little ahead of you.
	var s := 0.0
	while s < _len and along(s).z - o.z < back.y + 3.0:
		s += 0.5
	_s = minf(_s, s)
	await get_tree().create_timer(0.35).timeout
	player.set_physics_process(true)
	await ranch.call("_palace_fade_to", 0.0, 0.5)
	_busy = false


# --- the hall ---------------------------------------------------------------------------------

func _at(x: float, z: float, up := 0.0) -> Vector3:
	return deep.call("at", x, z, up)


func _find_her() -> void:
	_busy = true
	var cx := HALL.x
	her = StageActor.spawn(self, HER, _at(cx, 166.2, 0.12))
	her.face(_at(cx, 150.0))
	FluttershyHi._trim_lashes(her)
	her.express(&"worried", 0.0)
	her.visible = false
	deep.set("gloom", 0.72)
	# Eyes, everywhere the dark is.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots: Array[Vector3] = []
	for k in 34:
		var side := -1.0 if k % 2 == 0 else 1.0
		if k < 22:
			spots.append(_at(cx + side * rng.randf_range(6.2, 9.0), rng.randf_range(151.0, 169.0), rng.randf_range(0.5, 1.2) if k % 3 else rng.randf_range(2.2, 4.6)))
		else:
			spots.append(_at(cx + rng.randf_range(-6.0, 6.0), rng.randf_range(166.5, 169.6), rng.randf_range(0.4, 3.0)))
	var eyes: Array[Node3D] = []
	for s in spots:
		var e := GameProps.make(&"ef_eyes")
		add_child(e)
		e.global_position = s
		e.scale = Vector3.ONE * rng.randf_range(0.7, 1.5)
		var to := player.global_position + Vector3(0, 1.4, 0) - s
		e.rotation.y = atan2(to.x, to.z)
		e.visible = false
		eyes.append(e)
	var crowd := Node3D.new()
	add_child(crowd)
	crowd.visible = false
	_crowd(crowd, rng)
	var you := _at(cx, 156.5, 0.12)
	ranch.call("_place_player", you, PI)
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, f: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)
	var say := func(take: String, text: String) -> void:
		her.speak("fluttershy/wood_" + take, text, Cinematic.shared(get_tree()))
	var face := func() -> Vector3: return her.face_point()
	var up := Vector3.UP
	var friends: Array[Node3D] = []
	var shots: Array = [
		# In over your shoulder: a dark hall and nopony in it.
		{"from": you + Vector3(1.5, 2.1, -4.2), "to": you + Vector3(1.2, 1.9, -3.4), "look": _at(cx, 166.0, 1.4), "time": 3.0, "fov": 50.0},
		# Two eyes. Then the rest of them.
		{"from": _at(cx + 0.6, 158.0, 1.5), "to": _at(cx + 0.3, 159.0, 1.6), "look": _at(cx, 168.0, 1.8), "time": 4.2, "fov": 58.0,
			"call": func() -> void:
				for k in eyes.size():
					var e := eyes[eyes.size() - 1 - k]
					after.call(0.7 if k == 0 else 1.5 + 0.055 * k, func() -> void:
						e.visible = true
						if k % 3 == 0:
							_wood_tick(e.global_position))},
		{"from": you + Vector3(-0.9, 1.5, 2.6), "look": you + Vector3(0, 1.35, 0), "time": 1.8, "fov": 38.0, "dof": "look"},
		{"from": _at(cx + 1.8, 162.4, 1.3), "look": _at(cx, 166.2, 1.5), "time": 3.4, "fov": 40.0,
			"call": func() -> void:
				her.visible = true
				her.clip(&"lie")
				after.call(0.4, func() -> void: say.call("cart", "Please don't be the cart."))},
		# Then she sees who it is; the jars come up, and so does everypony else.
		{"time": 3.2, "fov": 33.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(0.8, 0.1, -2.6), "look": f + up * 0.08},
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"gasp", 0.1)
				after.call(0.5, func() -> void: say.call("you", "Oh! It's only you."))
				after.call(1.6, func() -> void: her.express(&"happy", 0.3))},
		{"from": _at(cx, 152.5, 3.0), "to": _at(cx, 150.8, 4.4), "look": _at(cx, 164.0, 1.6), "time": 5.0, "fov": 60.0,
			"call": func() -> void:
				_lights()
				cues.create_tween().tween_property(deep, "gloom", 0.0, 1.4)
				after.call(0.3, func() -> void:
					crowd.visible = true
					for f in friends:
						f.visible = true
					for e in eyes:
						e.visible = false
					_snd("strays/jingle", _at(cx, 160.0, 2.0), 3.0))},
		{"from": _at(cx + 0.4, 157.6, 1.3), "to": _at(cx + 0.9, 160.6, 1.2), "look": _at(cx + 5.6, 161.0, 0.7), "look_to": _at(cx + 5.8, 163.6, 0.7), "time": 3.4, "fov": 44.0,
			"call": func() -> void: after.call(0.4, func() -> void: say.call("sleep", "They're having a sleepover."))},
		{"time": 6.2, "fov": 32.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(-0.9, 0.05, -2.4), "look": f + up * 0.08},
			"call": func() -> void:
				her.express(&"worried", 0.3)
				after.call(0.3, func() -> void: say.call("count", "I counted the tags."))
				after.call(3.2, func() -> void:
					her.express(&"sad", 0.4)
					say.call("houses", "Then I counted the houses."))},
		{"from": you + Vector3(0.9, 1.5, 2.4), "to": you + Vector3(0.8, 1.45, 2.1), "look": you + Vector3(0, 1.4, 0), "time": 2.6, "fov": 36.0, "dof": "look"},
		{"time": 3.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(0.7, 0.05, -2.5), "look": f + up * 0.08},
			"call": func() -> void:
				her.express(&"shy", 0.3)
				after.call(0.3, func() -> void: say.call("tell", "You won't tell anypony?"))},
	]
	if angel != null:
		angel.global_position = _at(cx - 1.5, 165.4, 0.12)
		angel.rotation.y = 0.0
		friends.append(angel)
	for i in _line.size():
		(_line[i].n as Node3D).global_position = _at(cx - 2.4 - 0.8 * i, 164.6 - 0.5 * i, 0.12)
		(_line[i].n as Node3D).rotation.y = -0.5
		friends.append(_line[i].n)
	for f in friends:
		f.visible = false
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	deep.set("gloom", 0.0)
	for f in friends:
		f.visible = true
	cues.queue_free()
	for e in eyes:
		e.queue_free()
	_lights()
	crowd.visible = true
	her.visible = true
	her.clip(&"idle")
	her.express(&"happy", 0.2)
	_story().call("set_flag", FOUND)
	_safe()
	_line.clear()
	_busy = false


var _lit := false
func _lights() -> void:
	if _lit:
		return
	_lit = true
	for p: Vector2 in [Vector2(-6.5, 153), Vector2(6.5, 157), Vector2(-6.5, 162), Vector2(5.5, 166)]:
		var n := GameProps.make(&"ef_lantern")
		add_child(n)
		n.global_position = _at(HALL.x + p.x, p.y, 0.05)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.45)
		l.omni_range = 11.0
		l.light_energy = 0.0
		n.add_child(l)
		l.position = Vector3(0.4, 2.0, 0)
		l.create_tween().tween_property(l, "light_energy", 1.7, 1.2)


## Every animal in the valley, packed in down both sides and round the thrones, the birds on
## whatever is tall enough: a wall, a throne, a bunny.
func _crowd(on: Node3D, rng: RandomNumberGenerator) -> void:
	var o: Vector3 = deep.get("o")
	var furs: Array[Color] = [KIT_FUR[0], KIT_FUR[1], KIT_FUR[2], Color(0.5, 0.52, 0.62), Color(0.95, 0.95, 0.97)]
	var feathers: Array[Color] = [Color(0.35, 0.62, 0.95), Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.5), Color(0.5, 0.8, 0.5)]
	var middle := _at(HALL.x, 159.5)
	var taken: Array[Vector2] = []
	var k := 0
	for tries in 400:
		if k >= 58:
			break
		var x := rng.randf_range(2.6, 8.2) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(155.5, 168.5)
		if z > 165.0:
			x = rng.randf_range(-7.5, 7.5)
		if absf(x) < 2.0 and z < 168.2 or absf(x) < 3.4 and z > 166.6:
			continue
		var q := Vector2(x, z)
		if taken.any(func(t: Vector2) -> bool: return t.distance_to(q) < 0.95):
			continue
		var at := _perch(HALL.x + x, z)
		if at.y - o.y > float(deep.call("h", HALL.x + x, z)) + 0.35:
			continue
		taken.append(q)
		var n: Node3D
		var size := rng.randf_range(1.1, 1.9)
		if k % 8 == 5:
			n = Critters.chicken([Color(0.97, 0.95, 0.9), Color(0.62, 0.36, 0.2), Color(0.9, 0.7, 0.35)][k % 3])
			size = 1.7
		else:
			n = _bunny(furs[k % furs.size()])
		_sit(on, n, at, size, middle, rng)
		if k % 6 == 2:
			_sit(on, Critters.bird(feathers[k % 4]), at + Vector3(0, 0.36 * size, 0), 3.0, middle, rng)
		k += 1
	for i in 60:
		var x := rng.randf_range(-10.5, 10.5)
		var z := rng.randf_range(148.0, 171.5)
		var at := _perch(HALL.x + x, z)
		var up := at.y - o.y - float(deep.call("h", HALL.x + x, z))
		if up > 0.9 and up < 7.0:
			_sit(on, Critters.bird(feathers[i % 4]), at, 3.6, middle, rng)


func _sit(on: Node3D, n: Node3D, at: Vector3, size: float, toward: Vector3, rng: RandomNumberGenerator) -> void:
	on.add_child(n)
	n.scale = Vector3.ONE * size
	n.global_position = at
	n.rotation.y = _yaw_of(toward - at) + rng.randf_range(-0.5, 0.5)


static func _yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## The top of whatever stands there.
func _perch(x: float, z: float) -> Vector3:
	var from: Vector3 = deep.call("at", x, z, 14.0)
	var q := PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 16, 0), LayersScript.TERRAIN | LayersScript.PROPS)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else deep.call("at", x, z, 0.05)


func _wood_tick(at: Vector3) -> void:
	_snd("strays/pop", at, -16.0)


func _snd(id: String, at: Vector3, db := 0.0) -> void:
	var path := "res://assets/audio/scenes/%s.wav" % id
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = 70.0
	p.pitch_scale = randf_range(0.95, 1.06)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
