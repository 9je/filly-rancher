extends "res://world/valley_place.gd"
## THE NEST (docs/AREA_BEACH.md): every other day, once the beach's story is over, there is a ring of sticks on the dry sand.
##
## After "Aww... Baby Turtles" (Equestria Girls: Better Together; the wiki has the title and no pictures of it we could open, so what is
## here is ours): baby turtles, a long way of sand, and gulls who think it is a table laid for them. Fluttershy would like them all
## to get there.
##
## E: TAP ON AN EGG. They come out by threes and go for the sea on their own, slowly, with rests. The gulls come down on them, one after
## another: a shadow by a turtle, then feathers. RUN AT A GULL and it thinks better of it. One that has a turtle already is slow to
## climb: under it, and jump, and it lets go. A turtle on its back wants a nose. The first wave has them.
## WHAT IS DIFFERENT, by how often you have been: PLAIN; ALL (all of them at once); CRABS (the crabs in the party hats have got
## sentimental: they come up the beach, take one on their back each, and run it down sideways. The gulls want the hats. A crab
## without his hat sits down where he is and will not do a thing till somepony has got it back.).
## THE THIRTEENTH, once: when it is all over there is one egg left. What comes out has a sun on its back, and does not want the sea. It
## goes up the river. The gulls stop, and watch it, and none comes down. (flag beach_turtle_sun)
## In the story: beach_turtle_n, beach_turtle_day, beach_turtle_best, beach_turtle_paid.

const DayPay := preload("res://systems/day_pay.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const HEARD := "beach/gull_1 beach/gull_2 beach/gull_3 beach/gull_4 beach/gull_5 beach/pat_1 beach/pat_2 beach/pat_3 beach/scuttle beach/snip beach/splash beach/wing_1 gorge/cheer gorge/egg strays/pat vegas/ding wild/peep_1 wild/peep_2 wild/peep_3 wild/tap"
const PiecePace := preload("res://world/piece_pace.gd")
const GullScript := preload("res://world/gull.gd")
const MODELS: Array[StringName] = [&"tt_turtle", &"tt_egg", &"tt_nest", &"bch_crab", &"bch_hat", &"sun_tag"]

const NEST := Vector2(-5.0, 20.5)
const HOST := Vector2(-7.6, 20.2)
const HOSTS: Array[StringName] = [&"fluttershy", &"twilightsparkle"]
const MANY := 12
const GULLS := 4
const PACE := 1.05
const SCARES := 3.1
const RIGHTS := 1.25
const PAY := 7
## So many get there by themselves, more or less, if you only stand and watch.
const ALONE := 6
const ALL := 16
const AFTER := 2
## The sea stands here while they cross: they start at z 20, and it is at about z 44.
const SEA := -0.72

enum { OFF, ON, LAST }
enum { PLAIN, ATONCE, CRABS }
enum { EGG, WALK, REST, BACK, TAKEN, FALLS, RIDES, HOME, LOST }

var tale: Node3D
var beach: Node3D
var tide: Node3D
var state := OFF
var twist := PLAIN
var home := 0
var lost := 0
var t := 0.0
## {n, s, t, at, yaw, way, tip, by}
var turtles: Array[Dictionary] = []
## {n, s: "round" "down" "up", who, t}
var gulls: Array[Dictionary] = []
## {n, who, t, at}
var crabs: Array[Dictionary] = []
var nest: Node3D
var host: StageActor
var _eggs: Array[Node3D] = []
var _todo: Array[Callable] = []
var _asked := false
var _said := {}
var _day_of := 0
var _next := 0.0
var _beat := 0.0
var _peep := 0.0
var _gone: Node3D


func setup(tale_: Node3D) -> void:
	name = "BeachTurtles"
	tale = tale_
	beach = tale.get("beach")
	tide = tale.get("tide")
	ranch = tale.get("ranch")
	player = tale.get("player")


func _val(id: String, or_else: Variant) -> Variant:
	return tale.call("get_v", id, or_else)


func _keep(id: String, v: Variant) -> void:
	tale.call("set_v", id, v)


func _today() -> int:
	return int(tale.get("_day"))


## Every other day, from the second after the last tide; not on a night of lanterns, and not with the boat out.
func open() -> bool:
	var since := _today() - int(_val("beach_day", _today()))
	return bool(tale.call("flag", "beach_done")) and since >= AFTER and since % 2 == 0 and not bool((tale.get("after") as Node).call("is_on")) \
			and int((tale.get("boat") as Node).get("part")) == 0


static func kind(n: int, last_day: int, day_: int) -> int:
	return posmod(n - 1 if last_day == day_ and n > 0 else n, 3)


func today_is() -> int:
	return kind(int(_val("beach_turtle_n", 0)), int(_val("beach_turtle_day", -1)), _today())


static func worth(home_: int) -> int:
	return mini(home_, ALONE) + maxi(home_ - ALONE, 0) * PAY + (ALL if home_ >= MANY else 0)


func _at(q: Vector2, up := 0.0) -> Vector3:
	return beach.call("at", q.x, q.y, up)


func _far(q: Vector2) -> float:
	return (beach.call("here") as Vector2).distance_to(q)


# --- laid out ------------------------------------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_lay_nest]
	for i in GULLS:
		out.append(_lay_gull.bind(i))
	for i in MANY / 4:
		out.append(_lay_four.bind(i * 4))
	out.append(_lay_crabs)
	return out


func done_laying() -> bool:
	return _asked and _todo.is_empty()


func _lay_nest() -> void:
	nest = small(put(&"tt_nest", _at(NEST), 0.0, false, 1.15), 90.0)
	nest.rotation.y = float(beach.call("yaw_to", Vector2.ZERO, Vector2(0, 1))) + PI
	for i in MANY + 1:
		var e := small(GameProps.make(&"tt_egg"), 40.0)
		add_child(e)
		var r := 0.32 + 0.28 * (i % 3) if i < MANY else 0.0
		var a := i * 2.4
		e.global_position = _at(NEST + Vector2(sin(a), cos(a)) * r, 0.10)
		e.rotation = Vector3(0.5 * sin(i * 3.0), i * 1.3, 0.5 * cos(i * 2.0))
		e.scale = Vector3.ONE * 1.35
		_eggs.append(e)


func _lay_gull(i: int) -> void:
	var n: Node3D = GullScript.new()
	add_child(n)
	n.call("setup", func(x: float, z: float) -> float:
		var l: Vector3 = beach.call("local", Vector3(x, 0, z))
		return (beach.get("o") as Vector3).y + maxf(float(beach.call("h", l.x, l.z)), float(tide.get("level"))), tide.snd, 1.15)
	n.global_position = tide.call("_over", Vector2(8.0 * i - 14.0, 52.0), 9.0 + i)
	n.call("start", n.global_position, i * 1.4)
	n.visible = false
	gulls.append({"n": n, "s": "round", "who": -1, "crab": -1, "t": 0.0})


func _lay_four(from: int) -> void:
	for i in range(from, from + 4):
		var n := small(GameProps.make(&"tt_turtle"), 70.0)
		add_child(n)
		n.scale = Vector3.ONE * 1.5
		n.visible = false
		turtles.append({"n": n, "s": EGG, "t": 0.0, "at": NEST, "yaw": 0.0, "way": 0.0, "tip": 0.0, "by": -1, "fl": n.find_child("FinL*", true, false), "fr": n.find_child("FinR*", true, false)})


func _lay_crabs() -> void:
	for i in 4:
		var n := small(GameProps.make(&"bch_crab"), 70.0)
		add_child(n)
		var hat: Node3D = tale.call("_hat", n, [Color(0.95, 0.45, 0.6), Color(0.4, 0.75, 0.95), Color(1.0, 0.8, 0.35), Color(0.6, 0.85, 0.5)][i], Vector3(0, 0.42, 0), 0.9)
		n.visible = false
		crabs.append({"n": n, "hat": hat, "hat_at": hat.transform, "bare": false, "who": -1, "t": 0.0, "at": Vector2(-14.0 + 7.0 * i, 46.0), "s": 0})


func _want_host() -> void:
	if host != null and is_instance_valid(host):
		return
	host = null
	for id in HOSTS:
		if sent(id) or StageActor.out_there(get_tree(), id):
			continue
		if not StageActor.may_stand(id):
			return
		host = StageActor.spawn(self, id, _at(HOST, 0.03))
		host.only_one(false)
		host.face(_at(NEST))
		host.express(&"happy", 0.0)
		return


func _host_says(text: String, face := &"happy") -> void:
	if host != null and is_instance_valid(host):
		host.face(player.global_position)
		host.express(face, 0.15)
		say(host, text, 2.8)


# --- E -------------------------------------------------------------------------------------------------------------

func offers(q: Vector2) -> String:
	if state != OFF or not done_laying() or not open():
		return ""
	return "tap on an egg" if q.distance_to(NEST) < 3.0 else ""


func begin() -> void:
	twist = today_is()
	_day_of = _today()
	if int(_val("beach_turtle_day", -1)) != _day_of:
		_keep("beach_turtle_n", int(_val("beach_turtle_n", 0)) + 1)
		_keep("beach_turtle_day", _day_of)
	state = ON
	home = 0
	lost = 0
	t = 0.0
	_next = 5.0
	_said.clear()
	tide.call("go", SEA, 3.0)
	tide.set("gentle", true)
	snd("wild/tap", _at(NEST), 4.0)
	for i in turtles.size():
		var u := turtles[i]
		u.s = EGG
		u.t = -(1.0 + (0.12 * i if twist == ATONCE else 6.5 * int(i / 3) + 0.4 * (i % 3)))
		u.at = NEST + Vector2(sin(i * 2.4), cos(i * 2.4)) * 0.5
		u.way = -0.55 + 1.1 * float((i * 5) % MANY) / (MANY - 1)
		u.yaw = u.way
		u.tip = 0.0
		u.by = -1
		u.erase("fell")
	for e in _eggs:
		_shut_egg(e)
	for g_ in gulls:
		(g_.n as Node3D).visible = true
		g_.s = "round"
		g_.who = -1
		g_.crab = -1
	for c in crabs:
		c.who = -1
		c.s = 0
		_hat_on(c)
		(c.n as Node3D).visible = twist == CRABS
	_host_says(["Mind the gulls! Please.", "Oh my. All of them. Now.", "Are those... party hats?"][twist], &"happy" if twist != ATONCE else &"worried")


func _shut_egg(e: Node3D) -> void:
	e.visible = true
	var cap := e.find_child("Cap*", true, false) as Node3D
	if cap != null:
		if not cap.has_meta(&"home"):
			cap.set_meta(&"home", cap.transform)
		cap.transform = cap.get_meta(&"home")


func _open_egg(e: Node3D) -> void:
	var cap := e.find_child("Cap*", true, false) as Node3D
	if cap == null:
		return
	snd("gorge/egg", e.global_position, -4.0, 1.5)
	var tw := cap.create_tween()
	tw.tween_property(cap, "position", cap.position + Vector3(0.14, 0.16, 0.02), 0.16).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(cap, "rotation:z", -2.2, 0.3)
	tw.tween_property(cap, "position:y", -0.02, 0.16).set_ease(Tween.EASE_IN)


# --- each frame ----------------------------------------------------------------------------------------------------

var _sounds := SoundsScript.new()
func _process(delta: float) -> void:
	_sounds.hold()
	if player == null or beach == null:
		return
	var inside: bool = beach.get("inside")
	if not done_laying():
		if not inside or not bool(tale.get("_laid")) or not open() or not PiecePace.may() or Cinematic.is_playing():
			return
		if _todo.is_empty() and not _asked:
			for id in MODELS:
				ReaderScript.ask("res://assets/models/games/%s.glb" % id)
			_sounds.ask(HEARD, HOSTS)
			_todo = pieces()
			return
		if not _asked and MODELS.any(func(id: StringName) -> bool: return ReaderScript.status("res://assets/models/games/%s.glb" % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			return
		_asked = true
		var from := Time.get_ticks_usec()
		var next: Callable = _todo.pop_front()
		next.call()
		PiecePace.took(from, next)
		return
	if not inside:
		if state != OFF:
			stop()
		if host != null and is_instance_valid(host):
			host.queue_free()
		host = null
		return
	var here := state != OFF or open()
	nest.visible = here
	for e in _eggs:
		if is_instance_valid(e) and state == OFF:
			e.visible = here
	if not here:
		if host != null and is_instance_valid(host):
			host.queue_free()
			host = null
		return
	if state == OFF:
		_wait_here(delta)
		return
	if Cinematic.is_playing() or bool(tale.get("_busy")):
		return
	delta = minf(delta, 0.05)
	t += delta
	_beat += delta
	for i in turtles.size():
		_walk(i, delta)
	for g_ in gulls:
		_gull(g_, delta)
	if twist == CRABS:
		for c in crabs:
			_crab(c, delta)
	if state == ON:
		top_line("%d / %d" % [home, MANY])
		if home + lost >= MANY:
			_all_in()
		elif _far(Vector2(-4.0, 32.0)) > 60.0:
			stop()
	elif state == LAST:
		_thirteenth(delta)


func _wait_here(delta: float) -> void:
	_want_host()
	_peep -= delta
	if _peep <= 0.0:
		_peep = randf_range(2.0, 5.0)
		if _far(NEST) < 14.0:
			var e := _eggs[randi() % MANY]
			snd("wild/tap", e.global_position, -6.0, randf_range(0.9, 1.2))
			var r := e.rotation
			var tw := e.create_tween()
			for k in 3:
				tw.tween_property(e, "rotation:z", r.z + (0.22 if k % 2 == 0 else -0.22), 0.07)
			tw.tween_property(e, "rotation:z", r.z, 0.07)
	if host != null and is_instance_valid(host) and _far(HOST) < 8.0 and _said.get("hello", -1) != _today():
		_said["hello"] = _today()
		_host_says(["Shh. They're nearly out.", "They all want out. At once.", "The crabs brought hats."][today_is()])


## One turtle: out of its egg, a few meters, a rest; the sea.
func _walk(i: int, delta: float) -> void:
	var u := turtles[i]
	var n: Node3D = u.n
	u.t = float(u.t) + delta
	var going := 0.0
	match int(u.s):
		EGG:
			if float(u.t) < 0.0:
				return
			_open_egg(_eggs[i])
			n.visible = true
			u.s = WALK
			u.t = randf() * 1.5
			snd("wild/peep_%d" % (1 + i % 3), n.global_position if n.is_inside_tree() else _at(NEST), -2.0)
		WALK:
			going = 1.0
			if float(u.t) > 3.6 + 0.35 * (i % 5):
				u.t = 0.0
				u.s = REST
			# Every third puts a fin wrong, once, half way.
			elif i % 3 == 1 and not u.has("fell") and (u.at as Vector2).y > 27.0 + i % 5:
				u.fell = true
				u.s = BACK
				u.t = 0.0
				snd("wild/peep_3", n.global_position, 0.0, 0.8)
		REST:
			if float(u.t) > 0.9 + 0.25 * (i % 4):
				u.t = 0.0
				u.s = WALK
				if randf() < 0.4:
					snd("wild/peep_%d" % (1 + i % 3), n.global_position, -8.0)
		BACK:
			u.tip = move_toward(float(u.tip), PI, delta * 9.0)
			if _far(u.at) < RIGHTS:
				u.s = WALK
				u.t = 0.0
				snd("beach/pat_%d" % (1 + i % 3), n.global_position, 0.0)
				burst(&"heart", n.global_position + Vector3(0, 0.7, 0), Color(1.0, 0.6, 0.72), 2, 0.4, 0.7, 0.9, 0.3)
		TAKEN, RIDES:
			return
		FALLS:
			var y := _at(u.at).y + 0.02
			u.v = float(u.get("v", 0.0)) - 12.0 * delta
			n.global_position.y += float(u.v) * delta
			n.rotation.x += delta * 7.0
			if n.global_position.y <= y:
				u.v = 0.0
				u.s = BACK if randf() < 0.5 else WALK
				u.tip = PI if u.s == BACK else 0.0
				u.t = 0.0
				snd("strays/pat", n.global_position, 0.0)
				burst(&"puff", n.global_position, Color(0.95, 0.85, 0.66), 4, 0.7, 0.3, 0.5, 0.3)
			return
		HOME, LOST:
			return
	if int(u.s) == WALK:
		u.tip = move_toward(float(u.tip), 0.0, delta * 9.0)
	if going > 0.0:
		# They go for the light on the water; a little round you, if you are in the way.
		var q: Vector2 = u.at
		var to := Vector2(sin(float(u.way)), cos(float(u.way)))
		var you := q - (beach.call("here") as Vector2)
		if you.length() < 1.1 and you.length() > 0.01:
			to = (to + you.normalized() * 0.8).normalized()
		q += to * PACE * delta * (0.55 + 0.45 * absf(sin(_beat * 5.0 + i)))
		u.at = q
		u.yaw = lerp_angle(float(u.yaw), atan2(to.x, to.y), delta * 3.0)
		if float(tide.call("depth", q.x, q.y)) > 0.03:
			_in_the_sea(i)
			return
	_put(u, i, going)


func _put(u: Dictionary, i: int, going: float) -> void:
	var n: Node3D = u.n
	var q: Vector2 = u.at
	var on_back := absf(sin(float(u.tip) * 0.5))
	n.global_position = _at(q, 0.02 + 0.33 * on_back)
	var d := Vector2(sin(float(u.yaw)), cos(float(u.yaw)))
	var wig := 0.10 * sin(_beat * 9.0 + i * 2.0)
	n.rotation = Vector3(0, float(beach.call("yaw_to", q, q + d)) + PI + wig * going, float(u.tip) + (0.25 * sin(_beat * 7.0) if on_back > 0.9 else 0.06 * wig))
	var f := sin(_beat * 9.0 + i * 2.0) * (0.55 if going > 0.0 else 0.8 if on_back > 0.9 else 0.05)
	if u.fl != null:
		(u.fl as Node3D).rotation.y = f
	if u.fr != null:
		(u.fr as Node3D).rotation.y = f


func _in_the_sea(i: int) -> void:
	var u := turtles[i]
	if int(u.s) == HOME:
		return
	u.s = HOME
	home += 1
	var n: Node3D = u.n
	snd("vegas/ding", n.global_position, 0.0, 0.9 + 0.05 * home)
	snd("beach/splash", n.global_position, -12.0, 1.6)
	burst(&"puff", n.global_position, Color(1, 1, 1), 5, 0.8, 0.6, 0.6, 0.3)
	burst(&"star", n.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.92, 0.6), 3, 0.7, 1.0, 0.9, 0.35)
	var out := _at((u.at as Vector2) + Vector2(sin(float(u.way)), cos(float(u.way))) * 3.0)
	out.y = (beach.call("place", Vector3(0, float(tide.get("level")) - 0.08, 0)) as Vector3).y
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", out, 1.6)
	tw.tween_property(n, "global_position:y", out.y - 0.6, 0.5)
	tw.tween_callback(n.hide)


# --- the gulls -----------------------------------------------------------------------------------------------------

func _gull(g_: Dictionary, delta: float) -> void:
	var n: Node3D = g_.n
	var i := gulls.find(g_)
	g_.t = float(g_.t) + delta
	var gl: Vector3 = beach.call("local", n.global_position)
	var q := Vector2(gl.x, gl.z)
	match String(g_.s):
		"round":
			n.call("wheel", tide.call("_over", Vector2(-4.0 + 3.0 * sin(i * 2.0), 32.0), 6.0 + 0.8 * i), 9.0 + 1.6 * i, 7.0)
			_next -= delta / gulls.size()
			if state == ON and _next <= 0.0 and int(n.get("state")) == GullScript.FLY:
				var cr := _pick_hat()
				var k := _pick(q) if cr < 0 else -1
				if cr >= 0:
					g_.s = "down"
					g_.crab = cr
					g_.who = -1
					g_.t = 0.0
					n.call("land", _at(crabs[cr].at, 0.55))
					n.call("call_out", "gull_%d" % (1 + randi() % 6), 2.0)
					_next = 0.8
				elif k >= 0:
					var u := turtles[k]
					g_.s = "down"
					g_.who = k
					g_.t = 0.0
					var ahead := (u.at as Vector2) + Vector2(sin(float(u.way)), cos(float(u.way))) * (1.3 if int(u.s) == WALK else 0.0)
					n.call("land", _at(ahead + Vector2(0.45, 0.2)))
					n.call("call_out", "gull_%d" % (1 + randi() % 6), 2.0)
					# (Oftener as it goes on; all at once, all the time.)
					_next = maxf(0.9, 3.0 - 0.03 * t) * (0.62 if twist == ATONCE else 1.0)
		"down":
			# It comes down where the turtle has got to, not where it was.
			var k := int(g_.who)
			var curve: Array[Vector3] = n.get("_curve")
			var cr := int(g_.crab)
			if (k >= 0 or cr >= 0) and curve.size() == 4 and int(n.get("state")) == GullScript.LAND:
				var on := _at((turtles[k].at as Vector2) + Vector2(0.45, 0.2)) if cr < 0 else _at(crabs[cr].at, 0.55)
				curve[2] += on - curve[3]
				curve[3] = on
			if q.distance_to(beach.call("here")) < SCARES and n.global_position.y - _at(q).y < 3.6:
				g_.shy = true
				n.set("state", GullScript.STAND)
			if bool(n.call("is_down")):
				if g_.has("shy"):
					_off_it_goes(g_)
				elif cr >= 0:
					_takes_hat(g_)
				elif float(g_.t) > 0.0 and _grabs(g_, q):
					pass
				else:
					g_["sat"] = float(g_.get("sat", 0.0)) + delta
					if float(g_.sat) > 1.1:
						_off_it_goes(g_)
		"up":
			var k := int(g_.who)
			if int(g_.crab) >= 0:
				_with_hat(g_, q)
			elif k >= 0:
				var u := turtles[k]
				var m: Node3D = u.n
				m.global_position = n.global_position + Vector3(0, -0.42, 0)
				m.rotation.y = n.rotation.y
				u.at = q
				var high := n.global_position.y - _at(q).y
				var p := player.global_position
				if Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length() < 2.6 and not player.is_on_floor() and high < 5.5:
					u.s = FALLS
					u.v = 0.0
					u.by = -1
					g_.who = -1
					g_.t = 0.0
					snd("beach/gull_%d" % (1 + randi() % 6), n.global_position, 4.0)
					burst(&"puff", n.global_position, Color(1, 1, 1), 6, 0.9, 0.6, 0.8, 0.3)
					if not _said.has("caught"):
						_said["caught"] = true
						_host_says("Good catch!")
				elif float(g_.t) > 5.0:
					u.s = LOST
					m.hide()
					lost += 1
					g_.who = -1
					g_.t = 0.0
					if not _said.has("lost"):
						_said["lost"] = true
						_host_says("It's... gone to live with him.", &"worried")
			elif float(g_.t) > 2.2:
				g_.s = "round"
	n.call("step", delta)


## The nearest that is out and about and nopony else's; not one with you beside it, if there is another.
func _pick(from: Vector2) -> int:
	var best := -1
	var far_ := INF
	for i in turtles.size():
		var u := turtles[i]
		if int(u.s) not in [WALK, REST, BACK] or gulls.any(func(o: Dictionary) -> bool: return int(o.who) == i):
			continue
		var d := (u.at as Vector2).distance_to(from) + (7.0 if _far(u.at) < 5.0 else 0.0) - (5.0 if int(u.s) == BACK else 0.0)
		if d < far_:
			far_ = d
			best = i
	return best


func _grabs(g_: Dictionary, q: Vector2) -> bool:
	var u := turtles[int(g_.who)]
	if int(u.s) not in [WALK, REST, BACK] or (u.at as Vector2).distance_to(q) > 1.35:
		return false
	g_["had"] = float(g_.get("had", 0.0)) + get_process_delta_time()
	if float(g_.had) < 0.35:
		return true
	u.s = TAKEN
	g_.s = "up"
	g_.t = 0.0
	for k: String in ["had", "sat", "shy"]:
		g_.erase(k)
	var n: Node3D = g_.n
	n.call("up")
	# Low, and along the beach, and slow: it is a heavy turtle.
	n.call("go", tide.call("_over", q + Vector2(26.0 if q.x < 0.0 else -26.0, 6.0), 7.0), 4.2)
	snd("wild/peep_3", n.global_position, 5.0, 1.2)
	if not _said.has("jump"):
		_said["jump"] = true
		_host_says("Jump! It'll let go!", &"worried")
	return true


func _off_it_goes(g_: Dictionary) -> void:
	var n: Node3D = g_.n
	if g_.has("shy"):
		snd("beach/wing_1", n.global_position, 0.0)
		n.call("call_out", "gull_%d" % (1 + randi() % 6), 0.0)
		burst(&"puff", n.global_position + Vector3(0, 0.4, 0), Color(1, 1, 1), 4, 0.8, 0.6, 0.7, 0.25)
	for k: String in ["had", "sat", "shy"]:
		g_.erase(k)
	n.call("up")
	g_.s = "up"
	g_.who = -1
	g_.crab = -1
	g_.t = 0.0


# --- the hats ------------------------------------------------------------------------------------------------------

## A crab with a turtle on it and a hat on, that no gull has its eye on yet.
func _pick_hat() -> int:
	if twist != CRABS:
		return -1
	for j in crabs.size():
		if int(crabs[j].who) >= 0 and not bool(crabs[j].bare) and not gulls.any(func(o: Dictionary) -> bool: return int(o.crab) == j):
			return j
	return -1


func _takes_hat(g_: Dictionary) -> void:
	var c := crabs[int(g_.crab)]
	var n: Node3D = g_.n
	if bool(c.bare) or int(c.who) < 0:
		_off_it_goes(g_)
		return
	c.bare = true
	# He puts it down to say something about it. It lands on its back.
	var u := turtles[int(c.who)]
	u.s = BACK
	u.t = 0.0
	u.tip = 0.0
	c.who = -1
	snd("beach/snip", (c.n as Node3D).global_position, 4.0, 1.3)
	snd("beach/snip", (c.n as Node3D).global_position, 4.0, 1.5)
	g_.s = "up"
	g_.t = 0.0
	n.call("up")
	var q: Vector2 = c.at
	n.call("go", tide.call("_over", q + Vector2(24.0 if q.x < 0.0 else -24.0, -4.0), 6.5), 4.0)
	if not _said.has("hat"):
		_said["hat"] = true
		_host_says("Oh no. Not his hat!", &"worried")


func _with_hat(g_: Dictionary, q: Vector2) -> void:
	var c := crabs[int(g_.crab)]
	var n: Node3D = g_.n
	var hat: Node3D = c.hat
	hat.global_position = n.global_position + Vector3(0, -0.38, 0)
	var p := player.global_position
	if Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length() < 2.6 and not player.is_on_floor() and n.global_position.y - _at(q).y < 5.5:
		g_.crab = -1
		g_.t = 0.0
		snd("beach/gull_%d" % (1 + randi() % 6), n.global_position, 4.0)
		burst(&"puff", n.global_position, Color(1, 1, 1), 6, 0.9, 0.6, 0.8, 0.3)
		# Back to him, by air.
		var from := hat.global_position
		var tw := hat.create_tween()
		tw.tween_method(func(k: float) -> void:
			hat.global_position = from.lerp((c.n as Node3D).global_position + Vector3(0, 0.5, 0), k) + Vector3(0, sin(PI * k) * 1.8, 0)
			hat.rotation.y = k * TAU * 2.0, 0.0, 1.0, 0.7)
		tw.tween_callback(func() -> void:
			_hat_on(c)
			snd("vegas/ding", (c.n as Node3D).global_position, -3.0, 1.5)
			burst(&"heart", (c.n as Node3D).global_position + Vector3(0, 0.9, 0), Color(1.0, 0.6, 0.72), 2, 0.4, 0.7, 0.9, 0.3))
	elif float(g_.t) > 5.0:
		# It suits the gull.
		g_.crab = -1
		g_.t = 0.0
		hat.visible = false


func _hat_on(c: Dictionary) -> void:
	c.bare = false
	var hat: Node3D = c.hat
	hat.transform = c.hat_at
	hat.visible = true


# --- the crabs -----------------------------------------------------------------------------------------------------

## Up the beach, a turtle on its back, down again sideways; and round once, because it is a party.
func _crab(c: Dictionary, delta: float) -> void:
	var n: Node3D = c.n
	c.t = float(c.t) + delta
	var i := crabs.find(c)
	var q: Vector2 = c.at
	var to := q
	var k := int(c.who)
	if bool(c.bare):
		# Down on his plate, eyes on the sky, claws going.
		n.global_position = _at(q, -0.05)
		n.rotation.y += 0.5 * sin(_beat * 9.0) * delta
		return
	if k < 0:
		for j in turtles.size():
			if int(turtles[j].s) in [WALK, REST, BACK] and not crabs.any(func(o: Dictionary) -> bool: return int(o.who) == j) and not gulls.any(func(o: Dictionary) -> bool: return int(o.who) == j):
				if k < 0 or (turtles[j].at as Vector2).distance_to(q) < (turtles[k].at as Vector2).distance_to(q):
					k = j
		if k >= 0:
			to = turtles[k].at
			if q.distance_to(to) < 0.7:
				c.who = k
				turtles[k].s = RIDES
				snd("beach/snip", n.global_position, 0.0)
	else:
		var u := turtles[k]
		if int(u.s) != RIDES:
			c.who = -1
			return
		to = Vector2(q.x + 3.0 * sin(_beat * 1.7 + i * 2.0), 60.0)
		u.at = q
		var m: Node3D = u.n
		m.global_position = _at(q, 0.52 + 0.05 * absf(sin(_beat * 14.0)))
		m.rotation.y += delta * 2.0
		if float(tide.call("depth", q.x, q.y)) > 0.03:
			c.who = -1
			_in_the_sea(k)
	var d := to - q
	var moving := d.length() > 0.3
	if moving:
		# (Sideways, and in fits: two seconds on, one to think.)
		var v := (3.0 if k < 0 else 2.0) if fposmod(_beat + i * 0.8, 2.6) < 1.9 else 0.0
		c.at = q + d.normalized() * minf(v * delta, d.length())
		if v > 0.0 and fposmod(_beat, 0.4) < delta:
			snd("beach/scuttle", n.global_position, -12.0)
	n.global_position = _at(c.at, 0.02 + (0.04 * absf(sin(_beat * 16.0)) if moving else 0.0))
	if moving:
		n.rotation.y = lerp_angle(n.rotation.y, float(beach.call("yaw_to", q, to)) + PI * 0.5, delta * 6.0)


# --- the end of it -------------------------------------------------------------------------------------------------

func _all_in() -> void:
	top_line("")
	var bits := DayPay.take(_val, _keep, "beach_turtle", _day_of, worth(home), home)
	if home > 0:
		ranch.get("_economy").call("grant", bits)
	var best := int(_val("beach_turtle_best", 0))
	if home > best:
		_keep("beach_turtle_best", home)
	ranch.call("_toast", "%d of %d turtles%s  +%d bits" % [home, MANY, "  Best yet!" if best > 0 and home > best else "", bits])
	snd("gorge/cheer", player.global_position, 0.0)
	_host_says("Every one! Oh, thank you!" if home >= MANY else "That's more than usual." if home >= 7 else "Gulls have families too...", &"happy" if home >= 7 else &"worried")
	if home >= 4 and not bool(tale.call("flag", "beach_turtle_sun")):
		state = LAST
		t = 0.0
		_gone = null
		return
	stop()


## One egg left. It is in no hurry, and it does not look at the sea.
func _thirteenth(delta: float) -> void:
	var e := _eggs[MANY]
	if t < 3.5:
		return
	if _gone == null:
		if fposmod(t, 1.1) < delta:
			snd("wild/tap", e.global_position, 5.0, 0.8)
		e.rotation.z = 0.12 * sin(t * 30.0) * (1.0 if fposmod(t, 1.1) < 0.4 else 0.0)
		if t < 7.0:
			return
		_open_egg(e)
		_gone = GameProps.make(&"tt_turtle")
		add_child(_gone)
		_gone.scale = Vector3.ONE * 1.5
		var sun := GameProps.make(&"sun_tag")
		_gone.add_child(sun)
		sun.position = Vector3(0, 0.275, -0.02)
		sun.rotation = Vector3(-PI * 0.5, 0, 0)
		_gone.set_meta(&"s", 0.0)
		tale.call("set_flag", "beach_turtle_sun")
		# Down they come, all four, in a row, and only look.
		for i in gulls.size():
			gulls[i].s = "watch"
			gulls[i].crab = -1
			(gulls[i].n as Node3D).call("land", _at(Vector2(-0.6 + 1.5 * i, 24.6 + 0.3 * (i % 2))))
		tide.set("quiet", 0.8)
	var s := float(_gone.get_meta(&"s")) + delta * 0.95
	_gone.set_meta(&"s", s)
	# Out of the ring, a look round at the water; then up the river, home.
	var a := NEST + Vector2(1.0, 1.4)
	var b := Vector2(float((beach.get_script() as Script).call("stream", 13.0)) - 2.2, 13.0)
	var c := Vector2(0.4, 1.0)
	var q := NEST
	var to := a
	if s < 1.8:
		q = NEST.lerp(a, s / 1.8)
	elif s < 4.0:
		q = a
		to = a + Vector2(sin((s - 1.8) * 1.4), cos((s - 1.8) * 1.4))
	elif s < 4.0 + a.distance_to(b):
		q = a.lerp(b, (s - 4.0) / a.distance_to(b))
		to = b
	else:
		q = b.lerp(c, clampf((s - 4.0 - a.distance_to(b)) / b.distance_to(c), 0.0, 1.0))
		to = c
	_gone.global_position = _at(q, 0.02)
	if q.distance_to(to) > 0.05:
		_gone.rotation.y = lerp_angle(_gone.rotation.y, float(beach.call("yaw_to", q, to)) + PI, delta * 3.0)
	var wig := sin(t * 9.0)
	_gone.rotation.z = 0.05 * wig
	for g_ in gulls:
		(g_.n as Node3D).set("look", _gone.global_position)
	if host != null and is_instance_valid(host):
		host.face(_gone.global_position)
		if s > 4.4 and not _said.has("no"):
			_said["no"] = true
			host.express(&"worried", 0.4)
			say(host, "The sea's that way, little one.", 3.0)
	if q.distance_to(c) < 0.1:
		tide.set("quiet", 0.0)
		stop()


func stop() -> void:
	if state == OFF:
		return
	state = OFF
	top_line("")
	tide.set("quiet", 0.0)
	tide.set("gentle", false)
	tide.call("let_run")
	for u in turtles:
		if int(u.s) != HOME:
			(u.n as Node3D).hide()
	for c in crabs:
		_hat_on(c)
	for g_ in gulls:
		var n: Node3D = g_.n
		for k: String in ["had", "sat", "shy"]:
			g_.erase(k)
		g_.who = -1
		g_.crab = -1
		n.hide()
	for c in crabs:
		(c.n as Node3D).hide()
	if _gone != null and is_instance_valid(_gone):
		_gone.queue_free()
	_gone = null
