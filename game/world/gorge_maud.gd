extends Node3D
## "WHAT EEL?" ("Rock Solid Friendship", S7E4; mlp.fandom.com, looked at 2026-12-30; docs/AREA_GORGE.md). Maud works in Ghastly Gorge. She walks from stone to
## stone past the eels' doors with her eyes on the ground, and somepony has to see to it that she comes out at the other end. The
## last stone of the five is round, sandy with green bands, and warm.
##
## She walks, she stoops, two eyes open in the wall behind her: shove her on. Late, and she stands in its mouth and reads:
## pull. Then it is all of it the other way, home, with what is on your back: its mother comes out of the walls after you.
## Nothing here can be lost; what goes wrong comes off what is paid.
##
## The story (world/gorge_story.gd) calls: here_today, lay, offer, use, step, clear. Vars gorge_maud (times done), gorge_maud_day.

const GameProps := preload("res://world/game_props.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const Bark := preload("res://ui/bark.gd")
const EelScript := preload("res://world/gorge_eel.gd")
const PinScript := preload("res://world/rainboom_play.gd")
const GroundCueScript := preload("res://world/ground_cue.gd")

const MAUD := &"maudpie"
## The camp, its front to the way; where she is found; and which holes she stops before (race.HOLES).
const CAMP := Vector2(7.9, 180.2)
const STANDS := Vector2(5.0, 179.6)
const STOPS: Array[int] = [0, 2, 4, 6]
const EGG_AT := Vector2(-5.6, 246.0)
## How long the eyes are open before it comes, by stone.
const WARNS: Array[float] = [2.4, 2.1, 1.8, 1.6]
const WALK := 3.1
const REACH := 2.9
const SHOVED := 3.9
const PULLS := 3
## The way home: where the mother breaks out of the wall (z, and the side: +1 the +x one). None of them at a small one's door.
const BREAKS: Array[Vector2] = [Vector2(236.5, -1), Vector2(215.0, 1), Vector2(194.7, -1), Vector2(172.0, 1)]
const SEES := 12.5
const MA_WARN := 1.1
const MA_STAYS := 0.95
const PAY := 120
const AGAIN := 60
## (gorge_story.gd DIG.)
const DIG := 5

const WORDS: Array[String] = ["Emerald jasper.", "This must be my lucky day.", "More jasper.", "It is a good wall."]
const SHOVED_SAYS: Array[String] = ["Excuse me.", "I was not done.", "You are in a hurry.", "Rocks are never in a hurry."]
const INSIDE_SAYS: Array[String] = ["It is warm in here.", "Hello. I found jasper.", "There is a yellow cart in here."]
const RUN_SAYS: Array[String] = ["Running is bad for slate.", "I hear breathing.", "It likes you.", "Are we late?"]

enum { NONE, FOUND, WALKS, STOOPS, EYES, EATEN, SHOVED_ON, TO_EGG, EGG, HOME, END }

var st: Node3D
var gorge: Node3D
var race: Node3D
var player: CharacterBody3D
var ranch: Node3D
var maud: StageActor
var at := NONE
var n := 0
var got := 0
var hits := 0
var pulls := 0
var _t := 0.0
var _set: Node3D
var _stones: Array[Node3D] = []
var _egg: Node3D
var _ma: Node3D
var _ma_was: Transform3D
var _ma_mesh: Mesh
## The one she brought home, in the nest from then on.
var _brought: Node3D
var _ma_i := -1
var _ma_t := 0.0
var _ma_hit := false
var _goes_m := 0.0
var _falls: Array[Dictionary] = []
var _next_rock := 0.0
var _hum: AudioStreamPlayer
var _far_t := 0.0


func setup(story_: Node3D) -> void:
	name = "GorgeMaud"
	st = story_
	gorge = st.get("gorge")
	race = st.get("race")
	player = st.get("player")
	ranch = st.get("ranch")


## Is it one of her days at the camp? (The race comes first: these walls have been woken by then.)
func here_today() -> bool:
	var first: bool = bool(st.call("flag", "gorge_done")) and int(st.call("day")) > int(st.call("get_v", "gorge_done_day", 0)) or bool(st.call("sent", &"rainbowdash"))
	return first and int(st.call("day")) % 2 == 0 and not bool(st.call("night")) and not bool(st.call("sent", MAUD))


func done_today() -> bool:
	return int(st.call("get_v", "gorge_maud_day", -1)) == int(st.call("day"))


# --- laying it out --------------------------------------------------------------------------------------

## The camp stands there from the first day on: somepony works here, and one day nopony does.
func pieces() -> Array[Callable]:
	return [func() -> void:
		var c := gorge.call("put", &"gg_dig", CAMP.x, CAMP.y, -PI * 0.5, 1.0, true) as Node3D
		c.name = "Dig"
		if bool(st.call("sent", MAUD)):
			_helmet(c).position = Vector3(2.62, 0.73, 0.62)
		var nest: Vector2 = gorge.get("NEST")
		_brought = gorge.call("put", &"gg_jasper", nest.x + 0.9, nest.y + 0.75, 0.8, 1.75, false, 0.16)
		_brought.rotation = Vector3(0.12, 0.8, 0.06)
		_brought.visible = int(st.call("get_v", "gorge_maud", 0)) > 0]


func _helmet(on: Node3D) -> Node3D:
	var h := GameProps.make(&"cmc_helmet")
	var stripes := h.find_child("Stripes*", true, false) as Node3D
	if stripes != null:
		stripes.visible = false
	GameProps.tint(h, Color(0.80, 0.66, 0.44))
	var lamp := GameProps.make(&"gem_round")
	h.add_child(lamp)
	lamp.scale = Vector3.ONE * 0.22
	lamp.position = Vector3(0, 0.10, -0.17)
	on.add_child(h)
	return h


## She is there, at her table, in her helmet.
func stand(who: StageActor) -> void:
	maud = who
	at = FOUND
	var f := maud.to_local(maud.face_point())
	var h := _helmet(maud)
	maud.remove_child(h)
	PinScript.pin(maud, h, Transform3D(Basis(), Vector3(0, f.y + 0.30, f.z + 0.14)), ["Head", "DEF_Head"])
	maud.face(st.call("g", CAMP.x, CAMP.y + 2.4))
	maud.express(&"deadpan", 0.0)


func clear() -> void:
	if at > FOUND:
		race.call("stop")
	at = NONE
	maud = null
	race.set("homeward", false)
	(race.get("taken") as Dictionary).clear()
	_to_sleep()
	if is_instance_valid(_egg):
		_egg.queue_free()
	if is_instance_valid(_set):
		_set.queue_free()
	_set = null
	_stones.clear()
	_falls.clear()
	_egg = null
	if is_instance_valid(_hum):
		_hum.queue_free()
	_hum = null


## She is in her gap again, lying as she lay.
func _to_sleep() -> void:
	if _ma == null:
		return
	_ma.transform = _ma_was
	_ma.asleep = true
	_ma._body.mesh = _ma_mesh
	_ma._dust.emitting = false
	_ma = null
	st.call("_bridge_is", st.call("flag", "gorge_done"))


# --- E ---------------------------------------------------------------------------------------------------

func offer(q: Vector2) -> String:
	if maud == null:
		return ""
	var p: Vector3 = gorge.call("local", maud.global_position)
	var off := q.distance_to(Vector2(p.x, p.z))
	match at:
		FOUND:
			return "Talk" if off < 3.6 and not done_today() else ""
		EYES:
			return "Shove" if off < REACH and _t < warn() + 0.10 else ""
		EATEN:
			return "Pull" if off < 4.2 else ""
		EGG:
			return "Pick it up" if q.distance_to(EGG_AT) < 3.2 else ""
	return ""


func use() -> void:
	match at:
		FOUND:
			_hello()
		EYES:
			_shove()
		EATEN:
			_pull()
		EGG:
			_wakes()


func warn() -> float:
	return WARNS[mini(n, WARNS.size() - 1)]


func _hole() -> Vector4:
	return race.HOLES[STOPS[n]]


func _eel() -> Node3D:
	return (race.get("eels") as Array)[STOPS[n]]


## Where she stoops before a hole: in the middle of the way.
func spot(k: int) -> Vector2:
	var z: float = race.HOLES[STOPS[k]].y
	return Vector2((gorge.call("way", gorge.call("along", Vector2(0, z))) as Vector2).x, z)


func _bark(text: String, secs := 2.6) -> void:
	if is_instance_valid(maud):
		Bark.pop(maud, text, secs, MAUD)


func _count() -> void:
	race.call("_show_hud")
	(race.get("_small") as Label).text = "%d / %d" % [got, STOPS.size() + 1]


# --- hello ------------------------------------------------------------------------------------------------

func _hello() -> void:
	var a := STANDS
	ranch.call("_place_player", st.call("g", a.x - 2.0, a.y - 0.6, 0.05), gorge.call("yaw_to", Vector2(a.x - 2.0, a.y - 0.6), a))
	maud.global_position = st.call("g", a.x, a.y)
	maud.face(player.global_position)
	var again := int(st.call("get_v", "gorge_maud", 0)) > 0
	var shots: Array = [
		{"from": st.call("g", a.x - 4.4, a.y - 2.6, 1.7), "to": st.call("g", a.x - 4.0, a.y - 2.2, 1.6), "look": st.call("g", a.x + 0.8, a.y + 0.3, 0.8), "time": 3.4, "fov": 46.0, "with_you": true,
			"call": func() -> void: st.call("_after", 0.5, func() -> void: st.call("_say", "Hello. I am looking for a rock." if not again else "Hello. There are more rocks.", MAUD))},
		{"time": 3.4, "fov": 32.0, "ease": "hold", "setup": func() -> Dictionary:
			var p: Vector3 = maud.face_point()
			var b := maud.global_basis.orthonormalized()
			return {"from": p + (b.x * 0.7 - b.z * 2.3) + Vector3(0, 0.06, 0), "look": p},
			"call": func() -> void:
				maud.express(&"deadpan", 0.0)
				st.call("_after", 0.3, func() -> void: st.call("_say", "Five of them. I will be careful.", MAUD))},
	]
	if not again:
		# What is behind her, all the while.
		var e := _eel()
		shots.append({"from": st.call("g", a.x - 4.0, a.y + 0.8, 1.5), "to": st.call("g", a.x - 3.7, a.y + 1.2, 1.45), "look": e.global_position + Vector3(0, -0.4, -2.0), "time": 3.0, "fov": 44.0,
			"call": func() -> void:
				race.call("snd", "rumble", e.global_position, 2.0)
				race.taken[e] = true
				var tw := e.create_tween()
				tw.tween_method(func(v: float) -> void:
					e.state = &"warn"
					e.run(v - e.phase), 0.0, 1.1, 1.7)
				st.call("_after", 1.2, func() -> void: st.call("_say", "What.", MAUD))})
	await st.call("_scene", shots)
	if maud == null or at != FOUND:
		return
	if is_instance_valid(_set):
		_set.queue_free()
	_stones.clear()
	_falls.clear()
	_set = Node3D.new()
	(st.call("_root") as Node3D).add_child(_set)
	for k in STOPS.size():
		var j := GameProps.make(&"gg_jasper")
		_set.add_child(j)
		var s := spot(k)
		j.position = Vector3(s.x + 0.5, float(gorge.call("h", s.x + 0.5, s.y + 0.9)) - 0.12, s.y + 0.9)
		j.rotation = Vector3(0.5, k * 1.7, 0.3)
		_stones.append(j)
	st.set("state", DIG)
	n = 0
	got = 0
	hits = 0
	_count()
	_go_to(0)


func _go_to(k: int) -> void:
	n = k
	at = WALKS if k < STOPS.size() else TO_EGG
	_t = 0.0
	_goes_m = gorge.call("along", _flat(maud))


func _flat(a: Node3D) -> Vector2:
	var l: Vector3 = gorge.call("local", a.global_position)
	return Vector2(l.x, l.z)


# --- every frame ----------------------------------------------------------------------------------------------

func step(delta: float, q: Vector2) -> void:
	if not is_instance_valid(maud):
		return
	_t += delta
	_let_her_by()
	match at:
		WALKS, TO_EGG:
			_walks(delta, q)
		STOOPS:
			# (It may be out just now on its own account.)
			if _t > 0.9 and _eel().state == &"in":
				at = EYES
				_t = 0.0
				race.taken[_eel()] = true
				if n == 0:
					Bark.pop(player, "Behind you!", 1.8)
		EYES:
			_eyes()
		EATEN:
			_eaten()
		SHOVED_ON:
			_back_in(delta)
		EGG:
			if _egg != null:
				_egg.position.y = _egg_y() + 0.02 * sin(_t * 5.0)
				if int(_t * 1.1) != int((_t - delta) * 1.1):
					race.call("snd", "tick", _egg.global_position, -8.0)
		HOME:
			_home(delta, q)


## The others leave her alone while she goes by. It is only with stones that she has to wait for them.
func _let_her_by() -> void:
	var taken: Dictionary = race.taken
	var z := _flat(maud).y
	var eels: Array = race.get("eels")
	for i in eels.size():
		var e: Node3D = eels[i]
		if at in [EYES, EATEN, SHOVED_ON] and i == STOPS[mini(n, STOPS.size() - 1)]:
			continue
		var by: bool = at != HOME and absf(race.HOLES[i].y - z) < 4.6
		if by and e.state == &"in":
			taken[e] = true
		elif not by:
			taken.erase(e)


var _waits := false


func _walks(delta: float, q: Vector2) -> void:
	var to := spot(n) if at == WALKS else EGG_AT + Vector2(1.2, -0.6)
	var goal: float = gorge.call("along", to)
	# (She does not wait for anypony. But she stops to look at things if nopony comes.)
	var far := q.distance_to(_flat(maud))
	var left := goal - _goes_m
	_waits = far > (13.0 if _waits else 17.0)
	if _waits:
		maud.clip(&"idle", 0.2)
		_far_t += delta
		if _far_t > 5.0:
			_far_t = 0.0
			_bark("This is slate.")
		return
	_goes_m += minf(left, (WALK if at == WALKS else 5.6) * delta)
	var c: Vector2 = gorge.call("way", _goes_m)
	if left < 2.5:
		c = _flat(maud).move_toward(to, 5.6 * delta)
	var there := c.distance_to(to) < 0.08
	var next: Vector3 = st.call("g", c.x, c.y)
	var d := next - maud.global_position
	if Vector2(d.x, d.z).length() > 0.004:
		maud.face(maud.global_position + Vector3(d.x, 0, d.z))
	maud.global_position = next
	if not there:
		maud.clip(&"walk" if at == WALKS else &"trot", 0.15)
		return
	if far > 9.0:
		maud.clip(&"idle", 0.2)
		return
	_t = 0.0
	if at == TO_EGG:
		_finds_it()
		return
	at = STOOPS
	maud.face(_stones[n].global_position)
	maud.clip(&"graze", 0.25)
	_bark(WORDS[n])


func _eyes() -> void:
	var e := _eel()
	var w := warn()
	# Its own second and a fifth of warning, drawn out to what she has.
	var u := _t / w * EelScript.WARN if _t < w else EelScript.WARN + (_t - w)
	u = minf(u, EelScript.WARN + EelScript.LUNGE + 0.02)
	e.run(u - e.phase)
	if not e.asleep and e.hits(player.global_position) and not bool(race.call("is_held")):
		race.call("_bite", e)
	if _t < w + EelScript.LUNGE:
		return
	# It has her.
	at = EATEN
	_t = 0.0
	pulls = 0
	hits += 1
	race.call("snd", "gulp", maud.global_position, 4.0)
	_shake(0.5)


func _eaten() -> void:
	var e := _eel()
	e._t += get_process_delta_time()
	e.state = &"hold"
	var mid := minf(5.2, e.reach)
	e.out = lerpf(e.out, mid, 0.12) + 0.02 * sin(_t * 9.0)
	# It shuts. It thinks. It opens, and there she stands.
	e.jaw = lerpf(e.jaw, 0.15 if _t < 0.7 else 1.0 - 0.10 * absf(sin(_t * 2.0)), 0.25)
	e.pose()
	maud.visible = _t > 0.6
	maud.global_position = e.mouth() - Vector3(0, 0.55, 0) - e.global_basis.z.normalized() * 0.7
	maud.rotation = Vector3(0, e.global_rotation.y + PI, 0)
	maud.clip(&"idle", 0.1)
	if _t > 1.0 and _t - get_process_delta_time() <= 1.0:
		_bark(INSIDE_SAYS[(hits - 1) % INSIDE_SAYS.size()], 3.2)


func _pull() -> void:
	pulls += 1
	# (Pulled out by the teeth, not kicked in: her face to it.)
	var way := maud.global_position - player.global_position
	player.call("face", atan2(-way.x, -way.z))
	player.call("play_once", &"struggle")
	race.call("snd", "push", maud.global_position, 1.0)
	if pulls < PULLS:
		_eel().out += 0.5
		return
	race.call("snd", "spit", maud.global_position, 3.0)
	maud.visible = true
	_on(2.2)
	_bark("I dropped my pick.")


## Out of its way. (You bounce back off her, the way you came: thrown on after her you landed right before its door.)
func _shove() -> void:
	Pose.kick_at(player, maud.global_position, 1.1)
	_on(SHOVED, Pose.HIT)
	var tw := create_tween()
	tw.tween_interval(Pose.HIT)
	tw.tween_callback(func() -> void:
		race.call("snd", "push", maud.global_position, 2.0)
		_bark(SHOVED_SAYS[n % SHOVED_SAYS.size()], 2.2)
		player.velocity = Vector3(-4.5, 2.4, 0))


## `wait`: till your hooves are there.
func _on(by: float, wait := 0.0) -> void:
	var e := _eel()
	if at == EYES:
		# It comes out for nothing, right behind the two of you.
		_t = maxf(_t, warn() - 0.16 - wait)
	else:
		_t = 99.0
	at = SHOVED_ON
	got += 1
	_count()
	_stones[n].hide()
	var z: float = race.HOLES[STOPS[n]].y + by
	var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, z)))
	maud.clip(&"idle", 0.05)
	var off := func() -> void: maud.glide([st.call("g", c.x, z)], 0.30, Tween.TRANS_QUAD, Tween.EASE_OUT)
	if wait > 0.0:
		var tw := create_tween()
		tw.tween_interval(wait)
		tw.tween_callback(off)
	else:
		off.call()
	if e.out > 6.0:
		e.jaw = 1.0


func _back_in(_delta: float) -> void:
	var e := _eel()
	var w := warn()
	if _t < 50.0:
		var u := _t / w * EelScript.WARN if _t < w else EelScript.WARN + (_t - w)
		e.run(u - e.phase)
		if e.hits(player.global_position) and not bool(race.call("is_held")):
			race.call("_bite", e)
			_t = 50.0
		elif u < EelScript.WARN + EelScript.LUNGE + EelScript.HOLD + EelScript.BACK:
			return
	elif e.out > EelScript.GONE + 0.1:
		e.state = &"back"
		e.jaw = 0.2
		e.out = move_toward(e.out, EelScript.GONE, 16.0 * get_process_delta_time())
		e.pose()
		return
	e.state = &"in"
	e.out = EelScript.GONE
	e.pose()
	race.taken.erase(e)
	race._sulks[e] = race.clock + 3.0
	_go_to(n + 1)


# --- the fifth --------------------------------------------------------------------------------------------------

func _egg_y() -> float:
	return float(gorge.call("h", EGG_AT.x, EGG_AT.y)) - 0.08


func _finds_it() -> void:
	at = EGG
	_egg = GameProps.make(&"gg_jasper")
	_set.add_child(_egg)
	_egg.scale = Vector3.ONE * 1.75
	_egg.position = Vector3(EGG_AT.x, _egg_y(), EGG_AT.y)
	maud.face(_egg.global_position)
	maud.clip(&"graze", 0.25)
	_bark("This one is warm.", 3.0)


func _wakes() -> void:
	at = END
	got += 1
	_count()
	_ma = st.get("_mother")
	_ma_was = _ma.transform
	_ma_mesh = _ma._body.mesh
	var a := EGG_AT
	ranch.call("_place_player", st.call("g", a.x - 1.4, a.y - 0.4, 0.05), gorge.call("yaw_to", Vector2(a.x - 1.4, a.y - 0.4), Vector2(-9.0, 262.0)))
	maud.global_position = st.call("g", a.x + 1.4, a.y - 0.8)
	maud.face(st.call("g", -9.0, 262.0))
	_on_back()
	var c: Vector2 = gorge.get("SPAN")
	var floor_y: float = gorge.call("way_at", c.x, 260.0).z
	# Her head comes up over the edge of the gap, toward you.
	var up := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.85), Vector3(c.x + 1.0, floor_y - 9.0, 268.5)).scaled_local(Vector3.ONE * 1.72)
	await st.call("_scene", [
		{"from": st.call("g", a.x - 0.4, a.y - 3.6, 1.2), "to": st.call("g", a.x - 0.2, a.y - 3.2, 1.15), "look": st.call("g", a.x + 0.1, a.y, 0.8), "time": 3.0, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				maud.clip(&"idle", 0.1)
				st.call("_after", 0.3, func() -> void: st.call("_say", "It has a heartbeat.", MAUD))
				st.call("_after", 1.9, func() -> void: race.call("snd", "rumble", st.call("g", -9.0, 262.0), 6.0))},
		{"from": st.call("g", a.x + 0.6, a.y - 5.0, 1.5), "to": st.call("g", a.x + 0.4, a.y - 5.6, 1.7), "look": gorge.call("place", Vector3(-9.0, floor_y + 1.0, 264.0)), "look_to": gorge.call("place", Vector3(-9.0, floor_y + 4.4, 257.5)), "time": 3.6, "fov": 58.0, "shake": 0.35, "with_you": true,
			"call": func() -> void:
				st._back_body.collision_layer = 0
				_ma.asleep = false
				_ma._body.mesh = EelScript._mesh
				_ma.transform = up
				_ma.state = &"hold"
				race.call("snd", "mother", _ma.global_position, 9.0)
				var tw := (st.get("_cues") as Node).create_tween()
				tw.tween_method(func(v: float) -> void:
					_ma.out = v
					_ma.jaw = 0.3
					_ma._t += 0.016
					_ma.pose(), 0.0, 11.4, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_method(func(v: float) -> void:
					_ma.jaw = v
					_ma._t += 0.03
					_ma.pose(), 0.3, 1.0, 1.4)
				st.call("_after", 1.7, func() -> void: st.call("_say", "Rocks do not have those.", MAUD))},
		{"from": st.call("g", a.x - 0.2, a.y + 3.0, 1.0), "to": st.call("g", a.x - 0.2, a.y + 2.8, 1.0), "look": st.call("g", a.x, a.y - 0.6, 1.0), "time": 2.2, "fov": 46.0, "shake": 0.2, "with_you": true,
			"call": func() -> void: st.call("_after", 0.3, func() -> void: st.call("_say", "We should put it back.", MAUD))},
	])
	if at != END or maud == null:
		return
	st._back_body.collision_layer = 0
	_ma.asleep = false
	_ma._body.mesh = EelScript._mesh
	_ma_gone()
	at = HOME
	_t = 0.0
	_ma_i = -1
	race.set("homeward", true)
	race.set("_stake", 0)
	ranch.call("_place_player", st.call("g", a.x - 1.0, a.y - 1.4, 0.05), gorge.call("yaw_to", a, spot(3)))
	_goes_m = gorge.call("along", Vector2(a.x + 0.8, a.y - 3.0))
	(race.get("_big") as Label).text = "RUN!"
	race.call("_pop", race.get("_big"))
	_hum = AudioStreamPlayer.new()
	_hum.stream = load("res://assets/audio/scenes/gorge/slide.wav")
	_hum.volume_db = -7.0
	_hum.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_hum)
	_hum.finished.connect(_hum.play)
	_hum.play()
	_lay_falls()


func _on_back() -> void:
	var v := player.get("visuals") as Node3D
	_egg.reparent(v if v != null else player as Node3D, false)
	_egg.position = Vector3(0, 1.0, 0.05)
	_egg.rotation = Vector3(0.12, 0.6, 0.15)


func _ma_gone() -> void:
	_ma.state = &"in"
	_ma.out = EelScript.GONE
	_ma.jaw = 0.0
	_ma.pose()


# --- home -------------------------------------------------------------------------------------------------------------

func _home(delta: float, q: Vector2) -> void:
	_mother_comes(delta, q)
	_rocks_come(delta, q)
	var m: float = gorge.call("along", q)
	# Ahead of you, at a canter, and not out of breath.
	var end: float = gorge.call("along", Vector2(-6.0, 160.0))
	_goes_m = maxf(end, minf(_goes_m, maxf(_goes_m - 8.4 * delta, m - 7.0)))
	var c: Vector2 = gorge.call("way", _goes_m, 1.1)
	var next: Vector3 = st.call("g", c.x, c.y)
	var d := next - maud.global_position
	d.y = 0.0
	if d.length() > 0.02:
		maud.face(maud.global_position + d)
		maud.clip(&"gallop", 0.15)
	else:
		maud.clip(&"idle", 0.2)
		maud.face(player.global_position)
	maud.global_position = maud.global_position.move_toward(next, 12.0 * delta)
	for i in RUN_SAYS.size():
		if q.y < 238.0 - i * 21.0 and not st._said.has("maud%d" % i):
			st._said["maud%d" % i] = true
			_bark(RUN_SAYS[i])
	if q.y < 168.0 and not st._said.has("burrow"):
		st._said["burrow"] = true
		Bark.pop(player, "Her nest!", 2.0)
	if q.distance_to(gorge.get("NEST")) < 4.4:
		_put_back()


## Out of the wall ahead of you, one time at each place. You see it, you wait or you make it.
func _mother_comes(delta: float, q: Vector2) -> void:
	if _ma_i >= 0 and _ma_t < 9.0:
		_ma_t += delta
		_ma._t += delta
		if _ma_t < MA_WARN:
			_ma._dust.emitting = true
			_shake(0.9 * delta)
			_ma.out = lerpf(EelScript.GONE, -0.6, smoothstep(0.0, 0.4, _ma_t / MA_WARN))
			_ma.jaw = 0.15
		elif _ma_t < MA_WARN + 0.2:
			if _ma.state != &"lunge":
				_ma.state = &"lunge"
				race.call("snd", "lunge_%d" % (1 + _ma_i % 3), _ma.global_position, 6.0)
				_shake(0.6)
			_ma.out = lerpf(-0.6, _ma.reach, (_ma_t - MA_WARN) / 0.2)
			_ma.jaw = 1.0
		elif _ma_t < MA_WARN + 0.2 + MA_STAYS:
			_ma.state = &"hold"
			_ma.jaw = 0.8 * absf(cos((_ma_t - MA_WARN) * 5.0))
		elif _ma_t < MA_WARN + MA_STAYS + 0.9:
			_ma.state = &"back"
			_ma.out = lerpf(_ma.reach, EelScript.GONE, smoothstep(0.0, 1.0, (_ma_t - MA_WARN - MA_STAYS - 0.2) / 0.7))
			_ma.jaw = 0.1
		else:
			_ma_t = 99.0
			_ma_gone()
			_ma._dust.emitting = false
		_ma.pose()
		if not _ma_hit and _ma.hits(player.global_position):
			_ma_hit = true
			hits += 1
			player.velocity = Vector3(8.0, 5.0, 0)
			player.call("stumble", 1.0)
			race.call("snd", "prick", player.global_position, 3.0)
			_shake(0.7)
		return
	var i := _ma_i + 1
	if i >= BREAKS.size():
		return
	var b := BREAKS[i]
	if q.y > b.x + SEES:
		return
	_ma_i = i
	_ma_t = 0.0
	_ma_hit = q.y < b.x + 1.0
	var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, b.x)))
	var w: Vector3 = gorge.call("way_at", c.x, b.x)
	var half := absf(w.x)
	_ma.position = Vector3(c.x + (half + 1.2) * b.y, w.z + 1.75, b.x)
	_ma.rotation = Vector3(0, -PI * 0.5 * b.y, 0)
	_ma.scale = Vector3.ONE * _ma.size
	_ma.reach = minf(EelScript.FULL, (half * 1.75) / _ma.size)
	_ma.state = &"warn"
	_ma._dust.restart()
	race.call("snd", "rumble", _ma.global_position, 7.0)


## What she shakes loose comes down: a ring on the ground, and then the stone.
func _lay_falls() -> void:
	for i in 4:
		var b := GameProps.make(&"gg_boulder")
		_set.add_child(b)
		b.scale = Vector3.ONE * (0.62 + 0.12 * i)
		b.visible = false
		var s := Sprite3D.new()
		s.texture = GroundCueScript.picture(&"ring")
		s.axis = Vector3.AXIS_Y
		s.shaded = false
		s.modulate = Color(0.16, 0.10, 0.22, 0.75)
		s.pixel_size = 2.6 / float(GroundCueScript.SIZE)
		s.visible = false
		_set.add_child(s)
		_falls.append({"b": b, "s": s, "t": 99.0, "p": Vector3.ZERO, "hit": false})
	_next_rock = 1.6


func _rocks_come(delta: float, q: Vector2) -> void:
	_next_rock -= delta
	if _next_rock <= 0.0 and q.y > 176.0:
		_next_rock = 1.05
		for f in _falls:
			if f.t > 2.2:
				var m: float = gorge.call("along", q) - 7.5
				var c: Vector2 = gorge.call("way", m, 2.6 * sin(_t * 7.3))
				f.t = 0.0
				f.hit = false
				f.p = Vector3(c.x, gorge.call("h", c.x, c.y), c.y)
				(f.s as Node3D).position = f.p + Vector3(0, 0.08, 0)
				break
	for f in _falls:
		f.t += delta
		var b: Node3D = f.b
		var s: Sprite3D = f.s
		var t: float = f.t
		s.visible = t < 0.95
		b.visible = t > 0.45 and t < 2.2
		if s.visible:
			s.scale = Vector3.ONE * lerpf(1.35, 0.8, t / 0.95)
		if not b.visible:
			continue
		var k := (t - 0.45) / 0.5
		if k < 1.0:
			b.position = f.p + Vector3(0, 15.0 * (1.0 - k * k), 0)
			b.rotation = Vector3(k * 4.0, k, 0)
			continue
		if t - delta < 0.95:
			race.call("snd", "crack_%d" % (1 + randi() % 2), b.global_position, 0.0)
			_shake(0.22)
		b.position = f.p + Vector3(0, 0.3 - 1.6 * smoothstep(1.6, 2.2, t), 0)
		if not f.hit and t < 1.15 and b.global_position.distance_to(player.global_position) < 1.25:
			f.hit = true
			hits += 1
			player.velocity = Vector3(3.0, 3.5, 0)
			player.call("stumble", 1.0)
			race.call("snd", "prick", player.global_position, 1.0)


func _shake(by: float) -> void:
	var rig: Object = ranch.get("_rig")
	if rig != null and rig.has_method("add_trauma"):
		rig.call("add_trauma", by)


# --- what eel ------------------------------------------------------------------------------------------------------------

func _put_back() -> void:
	at = END
	race.set("homeward", false)
	race.call("stop")
	if is_instance_valid(_hum):
		_hum.queue_free()
	_hum = null
	_ma_gone()
	for f in _falls:
		(f.b as Node3D).hide()
		(f.s as Node3D).hide()
	var first := int(st.call("get_v", "gorge_maud", 0)) == 0
	var pay := maxi(20, (PAY if first else AGAIN) - 10 * hits)
	st.call("set_v", "gorge_maud", int(st.call("get_v", "gorge_maud", 0)) + 1)
	st.call("set_v", "gorge_maud_day", st.call("day"))
	st.call("_story").call("owe", "gorge_maud", pay)
	var nest: Vector2 = gorge.get("NEST")
	var home: Vector3 = st.call("g", nest.x + 0.9, nest.y + 0.75, 0.16)
	ranch.call("_place_player", st.call("g", nest.x + 3.2, nest.y + 0.4, 0.05), gorge.call("yaw_to", Vector2(nest.x + 3.2, nest.y + 0.4), nest))
	maud.global_position = st.call("g", nest.x + 2.4, nest.y - 1.5)
	maud.face(st.call("g", nest.x, nest.y))
	maud.clip(&"idle", 0.1)
	var eyes := GameProps.make(&"gg_eyes")
	_set.add_child(eyes)
	eyes.position = gorge.call("local", st.call("g", -21.0, 162.6, 1.5))
	eyes.rotation.y = -PI * 0.5
	eyes.scale = Vector3(1.5, 0.05, 1.5)
	eyes.visible = false
	var lay_it := func() -> void:
		if is_instance_valid(_egg):
			_egg.queue_free()
		_egg = null
		_brought.show()
	await st.call("_scene", [
		{"from": st.call("g", nest.x + 3.4, nest.y - 2.7, 1.7), "to": st.call("g", nest.x + 3.0, nest.y - 2.5, 1.6), "look": st.call("g", nest.x + 0.6, nest.y + 0.3, 0.6), "time": 2.8, "fov": 50.0, "with_you": true,
			"call": func() -> void:
				lay_it.call()
				race.call("snd", "egg", home, 2.0)},
		# In the dark of the way in, behind the two of you.
		{"from": st.call("g", nest.x + 0.4, nest.y + 0.4, 1.7), "to": st.call("g", nest.x + 0.7, nest.y + 0.3, 1.65), "look": st.call("g", -21.0, 162.6, 1.5), "time": 4.4, "fov": 44.0, "with_you": true,
			"call": func() -> void:
				eyes.visible = true
				race.call("snd", "rumble", eyes.global_position, 1.0)
				var tw := (st.get("_cues") as Node).create_tween()
				tw.tween_property(eyes, "scale:y", 1.5, 0.35)
				tw.tween_interval(1.9)
				tw.tween_property(eyes, "scale:y", 0.05, 0.12)
				tw.tween_property(eyes, "scale:y", 1.5, 0.12)
				tw.tween_interval(0.5)
				tw.tween_property(eyes, "scale:y", 0.05, 0.5)
				tw.tween_callback(eyes.hide)
				st.call("_after", 1.0, func() -> void: st.call("_say", "That eel almost ATE us!", &""))},
		{"time": 3.0, "fov": 30.0, "ease": "hold", "setup": func() -> Dictionary:
			maud.face(player.global_position)
			var p: Vector3 = maud.face_point()
			var b := maud.global_basis.orthonormalized()
			return {"from": p + (b.x * -0.5 - b.z * 2.2) + Vector3(0, 0.05, 0), "look": p},
			"call": func() -> void:
				maud.express(&"deadpan", 0.0)
				st.call("_after", 1.1, func() -> void: st.call("_say", "What eel?", MAUD))},
	])
	ranch.get("_economy").call("grant", pay)
	st.call("_story").call("owe", "gorge_maud", 0)
	ranch.call("_toast", "+%d bits" % pay)
	if maud == null:
		return
	lay_it.call()
	eyes.visible = false
	_to_sleep()
	(race.get("taken") as Dictionary).clear()
	at = FOUND
	st.set("state", 0)
	st.call("bark", "friend", "I made a new friend.", maud)
