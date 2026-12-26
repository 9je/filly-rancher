extends "res://char_games/char_game.gd"
## POKEY PIERCE: he pops balloons with his horn, and cannot help himself.
## SHOW: he gallops down a string of balloons, bouncing from pop to pop, each higher.
## PLAY: your turn. Run and JUMP into the first balloon: it pops and bounces you up to the
## next. Keep going to the end without touching the grass. Three strings; the second runs back
## the other way and bends, the third snakes. Land early and the string blows itself back up (soft fail).
## No button but jump: nothing here is offered on E (N53: too many games were chase and press E).

const SPACING := 2.8
const RUN_UP := 3.2
const FIRST_Y := 2.5
const RISE := 0.7
## Her nose, over her feet: what does the popping.
const NOSE := 1.3
const COLORS: Array[Color] = [Color(1.0, 0.42, 0.5), Color(1.0, 0.72, 0.25), Color(0.45, 0.83, 0.45),
	Color(0.36, 0.7, 1.0), Color(0.76, 0.5, 1.0)]

var reach := 0.9
var assist := 0.8
var dir := Vector3(0, 0, 1)
var side := Vector3(1, 0, 0)
## One per balloon: {"node", "at", "body", "string", "up"}
var balloons: Array[Dictionary] = []
var round_i := 0
var rounds: Array = [3, 3]
var next_i := 0
var start := Vector3.ZERO
var _center := Vector3.ZERO
var _set := false
var _cue: Decal
var _demo := 0
var _demo_i := 0
var _land_t := 0.0
var _rest := 0.0


func begin() -> void:
	timeout = 34.0
	show_seconds = 4.6
	show_lens = false
	rounds = by_tier([3, 3, 4], [3, 4, 5], [4, 5, 5])
	assist = by_tier(0.8, 0.6, 0.45)


func arena_size() -> float:
	return 8.0


## (The string runs back over your own head, and the next one is behind you.)
func stands_back() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_lay()
	for i in balloons.size():
		var b: Dictionary = balloons[i]
		var n: Node3D = b["node"]
		n.position.y = (b["at"] as Vector3).y + sin(t * 1.7 + i * 1.3) * 0.06
		n.rotation.z = sin(t * 1.3 + i) * 0.06
	super(delta, dist)


## The clearest lane near him, long enough for the longest string.
func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var away := pony.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.BACK
	var lane := clear_lane(away, 8.5, 8.5)
	_center = lane[0]
	dir = lane[1]
	# He starts at the end nearer to you, so you see the string run away from you.
	var to_p := player.global_position - _center
	if to_p.dot(dir) > 0.0:
		dir = -dir
	_string(rounds[0])


## Blow up a string of `count`, centered on the lane, climbing along `dir`.
func _string(count: int) -> void:
	for b in balloons:
		(b["root"] as Node3D).queue_free()
	balloons.clear()
	next_i = 0
	side = dir.cross(Vector3.UP).normalized()
	var from := _center - dir * (SPACING * (count - 1) * 0.5 - 0.5)
	start = on_ground(from - dir * RUN_UP)
	# The second string bends to one side and back, the third snakes.
	var bend := 0.0 if round_i == 0 else 1.1 + 0.3 * tier
	var turns := PI if round_i < 2 else TAU
	for i in count:
		var g := on_ground(from + dir * SPACING * i + side * bend * sin(turns * i / maxf(1.0, count - 1)))
		var at := Vector3(g.x, from.y, g.z)
		at.y = ground(from.x, from.z) + FIRST_Y + RISE * i
		balloons.append(_balloon(i, g, at))
	if _cue == null:
		_cue = ground_cue(start, Color(1.0, 0.8, 0.35), 0.9)
	_cue.global_position = on_ground(start)
	_light_next()


func _balloon(i: int, g: Vector3, at: Vector3) -> Dictionary:
	var r := Node3D.new()
	add_child(r)
	r.global_position = Vector3(g.x, 0, g.z)
	var c := COLORS[(i + round_i * 2) % COLORS.size()]
	var w := part(&"balloon_weight", r, Vector3(0, g.y, 0))
	tint(w, c)
	var n := Node3D.new()
	r.add_child(n)
	n.position.y = at.y
	var body := part(&"balloon", n, Vector3.ZERO, 1.25)
	tint(body, c)
	var line := part(&"balloon_string", n, Vector3(0, -0.6, 0))
	line.scale.y = maxf(0.3, at.y - 0.6 - g.y - 0.15)
	tint(line, c)
	ground_paint(g, Color(0.1, 0.16, 0.12, 0.4), 0.45).reparent(r)
	body.scale = Vector3.ONE * 0.05
	body.create_tween().tween_property(body, "scale", Vector3.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT).set_delay(0.07 * i)
	return {"root": r, "node": n, "body": body, "string": line, "at": at, "color": c, "up": true}


## The one to hit next shines; the rest wait.
func _light_next() -> void:
	for i in balloons.size():
		tint(balloons[i]["body"], balloons[i]["color"], 0.12 if i == next_i else 0.0)
	if _cue != null:
		_cue.visible = next_i == 0


func _pop(i: int) -> void:
	var b: Dictionary = balloons[i]
	b["up"] = false
	(b["body"] as Node3D).visible = false
	(b["string"] as Node3D).visible = false
	var at: Vector3 = b["at"]
	puff(at, 1.1, Color((b["color"] as Color).lightened(0.35), 0.9), 0.1, 0.35)
	for k in 6:
		var bit := model(&"confetti", at, 0.9)
		tint(bit, COLORS[k % COLORS.size()])
		var to := at + Vector3(cos(k * 1.05), 0.35 + 0.2 * (k % 3), sin(k * 1.05)) * 1.1
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", to, 0.22).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bit, "rotation", Vector3(k, k * 2.0, 3.0), 0.9)
		tw.tween_property(bit, "global_position", to - Vector3(0, 2.2, 0), 0.8).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bit, "scale", Vector3.ONE * 0.05, 0.8)
		tw.tween_callback(bit.queue_free)
	sound(&"scoop_pop", at)


func _refill() -> void:
	next_i = 0
	for i in balloons.size():
		var b: Dictionary = balloons[i]
		if b["up"]:
			continue
		b["up"] = true
		var body: Node3D = b["body"]
		body.visible = true
		(b["string"] as Node3D).visible = true
		body.scale = Vector3.ONE * 0.05
		body.create_tween().tween_property(body, "scale", Vector3.ONE * 1.25, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_light_next()


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return _center + Vector3(0, 2.0, 0) if _set else Vector3.INF


func demo_reset() -> void:
	_demo = 0
	_demo_i = 0
	_refill()


func demo(_d: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		pony.global_position = start + Vector3(0, 0.1, 0)
		pony_face(balloons[0]["at"])
		say("Balloons! Stand back!")
		pony_act(&"rear")
	elif _demo == 1 and st >= 0.9:
		_demo = 2
		pony_to(on_ground(balloons[-1]["at"] + dir * 2.0), 4.6)
	elif _demo == 2:
		var at: Vector3 = balloons[_demo_i]["at"]
		var along := (pony.global_position - at).dot(dir)
		if _demo_i == 0 and along > -1.5 and not bool(get_meta(&"up", false)):
			set_meta(&"up", true)
			pony_act(&"jump")
			_his_height(at.y, 0.3)
		if along > -0.25:
			_pop(_demo_i)
			_demo_i += 1
			if _demo_i >= balloons.size():
				_demo = 3
				remove_meta(&"up")
				_his_height(-INF, 0.55)
			else:
				_his_height((balloons[_demo_i]["at"] as Vector3).y, 0.5)
	elif _demo == 3 and not pony.call("is_dashing"):
		_demo = 4
		pony_face(player.global_position)
		pony_act(&"hop")
		say("Your turn! Jump in!")


## His body up to a balloon at height `y` (his feet stay the controller's); -INF is down again.
func _his_height(y: float, secs: float) -> void:
	var body: Node3D = pony.get(&"visuals") if pony != null else null
	if body == null:
		return
	var up := maxf(0.0, y - NOSE - 0.25 - pony.global_position.y) if y > -1000.0 else 0.0
	body.create_tween().tween_property(body, "position:y", up, secs).set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT if up > 0.0 else Tween.EASE_IN)


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	var body: Node3D = pony.get(&"visuals") if pony != null else null
	if body != null:
		body.position.y = 0.0
	_refill()
	_watch()


## He waits beside the string, out of your lane, and watches.
func _watch() -> void:
	pony_to(open_spot(_center + side * 4.2, 1.0, 3.0), 4.5)


func can_act() -> bool:
	return false


func _airborne() -> bool:
	return player.global_position.y > ground(player.global_position.x, player.global_position.z) + 0.25


func step(delta: float, _dist: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			round_i += 1
			dir = -dir
			_string(rounds[round_i])
			_watch()
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	var b: Dictionary = balloons[next_i]
	var nose := player.global_position + Vector3(0, NOSE, 0)
	if _airborne():
		_lean_in(b["at"], nose, delta)
	if _airborne() and nose.distance_to(b["at"]) < reach:
		_land_t = 0.0
		_pop(next_i)
		next_i += 1
		_light_next()
		if next_i >= balloons.size():
			_bounce(nose.y + 0.8, Vector3.INF)
			pony_act(&"hop")
			if round_i + 1 >= rounds.size():
				win()
			else:
				say(["Nice pop! Now back!", "Last one! It's a snake!"][mini(round_i, 1)])
				_rest = 1.1
			return
		var to: Vector3 = balloons[next_i]["at"]
		_bounce(to.y + 0.3, to)
	elif next_i > 0:
		# Down on the grass before the end: the string blows itself back up.
		_land_t = _land_t + delta if not _airborne() else 0.0
		if _land_t > 0.12:
			_land_t = 0.0
			fail()


## In the air she goes for the shining one if you do: from a jump at the first within three metres of it, and from
## each to the next. (How hard: `assist`, less of it later on.)
func _lean_in(at: Vector3, nose: Vector3, delta: float) -> void:
	var body := player as CharacterBody3D
	if body == null:
		return
	var way := (at - nose) * Vector3(1, 0, 1)
	if next_i == 0 and (way.length() > 3.0 or body.velocity.dot(way.normalized()) < 1.0):
		return
	# When her nose comes by its height again, going down (or her highest, if she does not get there).
	var g := maxf(absf(body.get_gravity().y), 1.0)
	var vy := body.velocity.y
	var under := vy * vy - 2.0 * g * (at.y - nose.y)
	var secs := (vy + sqrt(under)) / g if under > 0.0 else vy / g
	glide_to(at, maxf(secs, 0.15), delta, 6.0 * assist * (1.0 - 0.22 * round_i) * (1.4 if eased else 1.0))


## Up to `top` (her nose), and a nudge toward the next one so a small miss is still a hit.
func _bounce(top: float, to: Vector3) -> void:
	var body := player as CharacterBody3D
	if body == null:
		return
	var g := absf(body.get_gravity().y) if body.get_gravity().length() > 0.1 else 9.8
	body.velocity.y = sqrt(2.0 * g * maxf(0.9, top - player.global_position.y - NOSE))
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	if to == Vector3.INF:
		return
	var way := to - player.global_position
	way.y = 0.0
	var air := body.velocity.y / g * 1.35
	var want := way / maxf(air, 0.3)
	body.velocity.x = lerpf(body.velocity.x, want.x, assist)
	body.velocity.z = lerpf(body.velocity.z, want.z, assist)


func reset_round() -> void:
	_refill()


func make_easier() -> void:
	reach = 1.2
	assist = 0.95


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or _rest > 0.0 or next_i >= balloons.size():
		return {"to": Vector3.INF}
	var p := player.global_position
	var b: Vector3 = balloons[next_i]["at"]
	if next_i > 0:
		# Playing it wrong: she lets herself drop.
		return {"to": b, "speed": 5.0} if want_win else {"to": Vector3.INF}
	var a := (p - b).dot(dir)
	var off := absf((p - b).dot(side))
	if off > 1.0 or a > -0.6 and not _airborne():
		_bot_back = true
	if _bot_back:
		if flat(p, start) < 0.9:
			_bot_back = false
		return {"to": start}
	return {"to": b + dir, "jump": a > -1.6 and not _airborne()}


var _bot_back := true
