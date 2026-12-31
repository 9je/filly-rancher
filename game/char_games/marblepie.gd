extends "res://char_games/char_game.gd"
## MARBLE PIE: far too shy to come out, but not too shy to play. From behind her boulder she rolls
## you a round little stone. Stand in its way and it rolls back to her; and every one that comes back
## brings her out a bit farther. Let one by and she ducks (soft fail). Come too near and she hides:
## it is played from over there. Halfway she has forgotten to be shy, and rolls two at once.
## Then the best one she has: a big one, slow, that stops at your hooves and opens.
## SHOW: she plays it with a bunny. No button: be where it is going (the ring).
## (Rewritten 2026-12-22: it was seven seconds of standing still and looking away.)

const LookHere := preload("res://world/look_here.gd")
const CrittersScript := preload("res://encounters/critters.gd")
## (2026-12-31: seen from high up, the stones were a hand's breadth and she was a speck. A meter nearer, the lens low, the
## stones as large as a bucket; the time you have is what it was.)
const REACH := 6.0
const TOO_NEAR := 3.4
const TOUCH := 1.05
const LILAC := Color(0.72, 0.6, 1.0)
const PINK := Color(1.0, 0.62, 0.8)
## The stones themselves: darker than any paving.
const DARK := {LILAC: Color(0.42, 0.24, 0.86), PINK: Color(0.95, 0.22, 0.52)}
## One, one, one a bit quicker, two, two crossing; then the geode.
const ROUNDS := [1, 1, 1, 2, 2]

## THE SECOND TURN (2026-12-31, asked for again only: the first go is good as it is): the bunny plays too. From the second stone
## on it stands in the way of one, and boots it off to somewhere else; and the ring goes with it.
static var _last_turn := -1
var turn_kind: StringName = &"alone"
var kicks := 0
var _bowled := false

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var rock_at := Vector3.ZERO
## {"node", "spin", "r", "from", "to", "t", "len", "st": wait | out | back | gone, "ring", "hold"}
var balls: Array[Dictionary] = []
var round_i := 0
var hits := 0
var pause := 0.0
var speed := 5.0
var bunny: Node3D
var geode: Node3D
## wait, roll, open
var geode_st: StringName = &"wait"
var geode_t := 0.0
var geode_to := Vector3.ZERO
var geode_from := Vector3.ZERO
var _demo := 0
var _hiding := false
var _last_x := 0.0


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"alone", &"bunny"][_last_turn]
	timeout = 40.0
	shot_fades = false
	show_seconds = 5.6
	speed = by_tier(4.8, 5.4, 6.0) * REACH / 7.0


func arena_size() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		# (Two ways looked along a frame: all ten and the rock and the bunny in one were 24 to 30 ms.)
		_built = _build()
		super(delta, INF)
		return
	super(delta, dist)


const WAYS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]
var _looked := -1
var _first := Vector3.ZERO
var _most := -1


## The next of it, and whether that was the last.
func _build() -> bool:
	if _looked < 0:
		pony.set(&"scene_hold", true)
		var to_p := (player.global_position - arena(arena_size())) * Vector3(1, 0, 1)
		_first = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
		dir = _first
		_looked = 0
		return false
	var c := _arena_c
	# The way with the most open ground in front of her.
	for turn: float in WAYS.slice(_looked, _looked + 2):
		var d := _first.rotated(Vector3.UP, turn)
		var n := 0
		for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			var h := c - d * 3.2
			var p := h + d * REACH + d.cross(Vector3.UP) * x
			n += 2 if is_open(p, 0.6) and open_line(h, p) else 0
			n -= 1 if under_tree(p) else 0
		if n > _most:
			_most = n
			dir = d
	_looked += 2
	if _looked < WAYS.size():
		return false
	right = dir.cross(Vector3.UP)
	home = on_ground(c - dir * 3.2)
	rock_at = on_ground(home + dir * 0.75 - right * 0.95)
	model(&"boulder", rock_at, 0.85, dir)
	pony_to(home - dir * 0.3, 5.0)
	bunny = CrittersScript.bunny()
	add_child(bunny)
	if turn_kind == &"bunny":
		# (It plays: as large as you can see from over there.)
		bunny.scale = Vector3.ONE * 2.3
	else:
		bunny.scale = Vector3.ONE * 1.5
	bunny.global_position = on_ground(home + dir * 4.8 + right * 1.6)
	bunny.look_at(home + Vector3(0, bunny.global_position.y - home.y, 0), Vector3.UP)
	return true


## How far out from behind it she has come, 0 to 1: more with every stone.
func _out_spot() -> Vector3:
	var k := clampf(float(hits) / 7.0, 0.0, 1.0)
	return on_ground(home + right * lerpf(0.0, 0.95, minf(k * 3.0, 1.0)) + dir * lerpf(-0.3, 1.5, k))


# --- the stones ---------------------------------------------------------------------------

func _stone(id: StringName, size: float, color: Color) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var spin := Node3D.new()
	root.add_child(spin)
	var m := part(id, spin, Vector3.ZERO, size)
	# (The rock has no part that takes a color: all of it does.)
	for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in q.mesh.get_surface_count():
			var was := q.get_active_material(i) as ShaderMaterial
			if was != null:
				var own := GameProps._own(was)
				GameProps._wash(own, color, 0.25)
				q.set_surface_override_material(i, own)
	# Turned about its own middle, whatever the model stands on.
	var box := AABB()
	var got := false
	for q: Node in m.find_children("*", "MeshInstance3D", true, false):
		var bb := (spin.global_transform.affine_inverse() * (q as MeshInstance3D).global_transform) * (q as MeshInstance3D).get_aabb()
		box = box.merge(bb) if got else bb
		got = true
	m.position -= box.get_center()
	var r := maxf(box.size.y, 0.2) * 0.5
	spin.position.y = r
	return {"node": root, "spin": spin, "r": r}


## A stone from her toward `x` metres to the side of straight ahead, after `hold` seconds.
func _serve(x: float, hold: float, color: Color) -> Dictionary:
	var b := _stone(&"rock_a", 1.2, DARK[color])
	var from := on_ground(_her_feet())
	var to := on_ground(home + dir * REACH + right * x)
	(b["node"] as Node3D).global_position = from
	# (The ring to stand in is the same yellow in every game; the stone keeps its color.)
	var cue := ground_cue(to, Color(1.0, 0.85, 0.3), 1.05, 2.4)
	b.merge({"from": from, "to": to, "t": 0.0, "len": flat(from, to) / speed, "st": &"wait", "ring": cue, "hold": hold, "x": x})
	balls.append(b)
	_last_to = to
	return b


func _her_feet() -> Vector3:
	return _out_spot() + dir * 0.75


## Off to one side of where you are: never straight at you.
func _pick_x(not_near := INF) -> float:
	var at := (LookHere.stands(self, player) - home).dot(right)
	var best := 0.0
	var most := -INF
	for x: float in [-3.0, -2.2, -1.4, 0.0, 1.4, 2.2, 3.0]:
		var p := home + dir * REACH + right * x
		var v := minf(absf(x - at), 3.4) + randf() * 0.9 - (4.0 if absf(x - _last_x) < 0.5 else 0.0)
		if not_near != INF:
			v += minf(absf(x - not_near), 2.6) * 1.2 - (4.0 if absf(x - not_near) > 3.7 else 0.0)
		if not is_open(p, 0.5) or not open_line(home + dir, p):
			v -= 9.0
		if absf(x - at) < 1.6:
			v -= 5.0
		if v > most:
			most = v
			best = x
	_last_x = best
	return best


func _next_round() -> void:
	if round_i >= ROUNDS.size():
		_big_one()
		return
	var x := _pick_x() if _first_x == INF else _first_x
	_first_x = INF
	_serve(x, 0.65, LILAC)
	if int(ROUNDS[round_i]) > 1:
		_serve(_pick_x(x), 1.75, PINK)
	if turn_kind == &"bunny" and round_i > 0:
		_bunny_waits(balls[0])
	pony_face(home + dir * REACH + right * x)
	pony_act(&"nod")
	# Look, it comes from over here.
	var r := _find_rig()
	if r != null and r.has_method("frame_point") and not looking_at(home + Vector3(0, 0.8, 0), 24.0):
		r.call("frame_point", home + Vector3(0, 0.6, 0), 0.45)


## It hops to where the stone will be, and waits there with its back to it.
const KICK_AT := 0.42

func _bunny_waits(b: Dictionary) -> void:
	var p := on_ground((b["from"] as Vector3).lerp(b["to"], KICK_AT))
	b["kick"] = p
	var from := bunny.global_position
	var tw := bunny.create_tween()
	for i in 2:
		var z := from.lerp(p, (i + 1) * 0.5)
		tw.tween_property(bunny, "global_position", on_ground(from.lerp(z, 0.5) if i == 0 else from.lerp(p, 0.75)) + Vector3(0, 0.5, 0), 0.14)
		tw.tween_property(bunny, "global_position", on_ground(z), 0.14)
	bunny.look_at(home + dir * REACH + Vector3(0, bunny.global_position.y - home.y, 0), Vector3.UP)


## Both hind feet. (Two to three meters to one side of where it was going, and you have the time to be there: it goes slower.)
func _boot(b: Dictionary) -> void:
	kicks += 1
	var n: Node3D = b["node"]
	var was := float(b["x"])
	var x := was
	var most := -INF
	for d: float in [-2.8, -2.2, 2.2, 2.8]:
		var p := home + dir * REACH + right * (was + d)
		var v := randf() - (0.0 if absf(was + d) < 3.2 else 5.0) - (0.0 if is_open(p, 0.5) and open_line(n.global_position, p) else 9.0)
		if v > most:
			most = v
			x = was + d
	b.erase("kick")
	b["x"] = x
	b["from"] = n.global_position
	b["to"] = on_ground(home + dir * REACH + right * x)
	b["len"] = maxf(flat(b["from"], b["to"]) / speed, 1.0)
	b["t"] = 0.0
	(b["ring"] as Decal).global_position = b["to"]
	sound(&"scoop_pop", n.global_position)
	# (She saw that. She put it up to it.)
	pony_act(&"laugh")
	show_mood(&"grin", 1.4)
	puff(n.global_position + Vector3(0, 0.3, 0), 1.1, Color(1, 1, 1, 0.8), 0.3, 0.35)
	var y := bunny.global_position.y
	var tw := bunny.create_tween()
	tw.tween_property(bunny, "global_position:y", y + 0.7, 0.14).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bunny, "rotation:x", -0.7, 0.10)
	tw.tween_property(bunny, "global_position:y", y, 0.16).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(bunny, "rotation:x", 0.0, 0.14)


## Along its way: rolled over the grass, not slid.
func _roll(b: Dictionary, a: Vector3, z: Vector3, k: float) -> void:
	var n: Node3D = b["node"]
	var was := n.global_position
	var p := a.lerp(z, k)
	n.global_position = on_ground(p) + Vector3(0, absf(sin(k * PI * 3.0)) * 0.16 * (1.0 - k), 0)
	var gone := (n.global_position - was) * Vector3(1, 0, 1)
	if gone.length() > 0.001:
		(b["spin"] as Node3D).global_rotate(Vector3.UP.cross(gone.normalized()), gone.length() / float(b["r"]))


## True while any is still about.
func _run_balls(delta: float, by: Vector3) -> bool:
	for b in balls.duplicate():
		var n: Node3D = b["node"]
		var ring: Decal = b["ring"]
		b["t"] = float(b["t"]) + delta
		match b["st"]:
			&"wait":
				# She has it under her hoof: it rocks, and there it goes.
				(b["spin"] as Node3D).rotation.x = sin(float(b["t"]) * 22.0) * 0.25
				n.visible = float(b["t"]) > float(b["hold"]) - 0.65
				ring.visible = n.visible
				if float(b["t"]) >= float(b["hold"]):
					b["st"] = &"out"
					b["t"] = 0.0
					sound(&"hoof_stone", n.global_position)
					pony_act(&"hop")
			&"out":
				var k := float(b["t"]) / float(b["len"])
				_roll(b, b["from"], b["to"], minf(k, 1.0))
				ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(float(b["t"]) * 11.0))
				if b.has("kick") and k >= KICK_AT:
					_boot(b)
				elif k > 0.3 and flat(by, n.global_position) < TOUCH and by != Vector3.INF:
					_sent_back(b, by)
				elif k >= 1.0:
					b["st"] = &"gone"
					b["t"] = 0.0
			&"back":
				var k := float(b["t"]) / float(b["len"])
				_roll(b, b["from"], b["to"], minf(k, 1.0))
				if k >= 1.0:
					_home_again(b)
			&"gone":
				# By you, and away into the long grass.
				var way := ((b["to"] as Vector3) - (b["from"] as Vector3)).normalized()
				_roll(b, b["to"], (b["to"] as Vector3) + way * 3.0, minf(float(b["t"]) / 0.7, 1.0))
				# (You are on it as it runs over the ring: that is stopped, whatever the clock said.)
				if phase == &"play" and float(b["t"]) < 0.3 and flat(by, n.global_position) < TOUCH:
					_sent_back(b, by)
					continue
				if float(b["t"]) >= 0.7:
					puff(n.global_position + Vector3(0, 0.2, 0), 1.0, Color(0.7, 0.95, 0.5, 0.7))
					_drop(b)
					if phase == &"play":
						fail()
						return true
	return not balls.is_empty()


func _sent_back(b: Dictionary, by: Vector3) -> void:
	var n: Node3D = b["node"]
	b["st"] = &"back"
	b["t"] = 0.0
	b["from"] = n.global_position
	b["to"] = on_ground(_her_feet())
	b["len"] = flat(b["from"], b["to"]) / (speed * 1.5)
	(b["ring"] as Decal).visible = false
	scene_cue(&"rock_plonk", -2.0, 1.0 + 0.06 * hits)
	burst(n.global_position + Vector3(0, 0.4, 0), LILAC, 7, 0.06)
	if phase == &"play":
		hits += 1
		jolt(0.12)
		if player.has_method("play_once"):
			player.call("play_once", &"nod")
	else:
		var tw := bunny.create_tween()
		tw.tween_property(bunny, "position:y", bunny.position.y + 0.6, 0.16).set_ease(Tween.EASE_OUT)
		tw.tween_property(bunny, "position:y", ground(by.x, by.z), 0.2).set_ease(Tween.EASE_IN)


## Back with her: she comes out a little more.
func _home_again(b: Dictionary) -> void:
	sound(StringName("dig_gem_%d" % clampi(hits + 1, 1, 9)), (b["node"] as Node3D).global_position)
	glint(pony.global_position + Vector3(0, 2.2, 0), PINK)
	_drop(b)
	if phase == &"play":
		pony_to(_out_spot(), 2.2)
		# (And less and less shy about it.)
		pony_act([&"nod", &"hop", &"laugh"][clampi(hits / 2, 0, 2)])
		show_mood([&"happy", &"happy", &"grin"][clampi(hits / 2, 0, 2)], 1.6)


func _drop(b: Dictionary) -> void:
	(b["node"] as Node3D).queue_free()
	(b["ring"] as Node3D).queue_free()
	balls.erase(b)


func _clear() -> void:
	for b in balls.duplicate():
		_drop(b)


# --- show ---------------------------------------------------------------------------------

func demo(delta: float, st: float) -> void:
	if _demo == 0 and st > 0.4:
		_demo = 1
		pony_face(bunny.global_position)
		var x := (bunny.global_position - home).dot(right)
		var b := _serve(x, 0.7, LILAC)
		b["to"] = on_ground(home + dir * 5.6 + right * x)
	_run_balls(delta, bunny.global_position if _demo == 1 else Vector3.INF)
	if _demo == 1 and st > 1.4 and balls.is_empty():
		_demo = 2
		pony_act(&"hop")
		pony_to(home + right * 0.6, 2.0)
	if _demo == 2 and st > 4.4:
		# And then she sees you looking.
		_demo = 3
		pony_act(&"startle")
		pony_to(home - dir * 0.3, 4.0)
		var tw := bunny.create_tween()
		for i in 3:
			tw.tween_property(bunny, "global_position", bunny.global_position + right * (1.4 * (i + 1)) + Vector3(0, 0.35, 0), 0.16)
			tw.tween_property(bunny, "global_position", on_ground(bunny.global_position + right * (1.4 * (i + 1) + 0.5)), 0.16)


## All of it from one place, over your shoulder and up: her, the stones and where they are going.
## (With a stall behind you your own head was the whole picture.)
func play_shot() -> Array:
	var mid := home + dir * 3.7 + Vector3(0, 0.7, 0)
	var at := _look_for(mid)
	return [at, mid] if at != Vector3.INF else []


func _look_for(mid: Vector3) -> Vector3:
	var pts: Array[Vector3] = [home + Vector3(0, 1.2, 0), home + Vector3(0, 1.2, 0), mid]
	for x: float in [-2.1, 0.0, 2.1]:
		pts.append(home + dir * REACH + right * x + Vector3(0, 0.8, 0))
	return seen_from(mid, dir, pts, [8.2, 7.2], [2.5, 3.1, 4.4, 6.0], [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9])


func demo_focus() -> Vector3:
	return home + dir * 2.4 + Vector3(0, 0.7, 0)


func demo_reset() -> void:
	_clear()
	_demo = 0


## Where you play from: lit till a stone has a ring of its own.
var _place: Node3D
var _last_to := Vector3.INF
## Where the first stone will come: its ring is there before it.
var _first_x := INF


func start_play() -> void:
	_clear()
	pause = 0.4
	# (Not in her rocks, nor behind her: a step nearer than TOO_NEAR and your turn began with her hiding from you, 2026-12-31.)
	var out := (player.global_position - home).dot(dir)
	if out < TOO_NEAR + 1.0:
		LookHere.stand(self, on_ground(home + dir * (REACH + 0.6)), home)
	_first_x = _pick_x()
	_place = marker(home + dir * REACH + right * _first_x)
	LookHere.at(self, home)


# --- play ---------------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	var near := flat(player.global_position, home) < TOO_NEAR
	# (Strangers saw no light at all as their turn began, and walked up to her: 2026-12-31.)
	if is_instance_valid(_place):
		# (Between two stones it lies where the last one came: the words say "ring", and there was none.)
		_place.visible = _first_x != INF or balls.is_empty() and geode == null and not _hiding
		if _first_x == INF and _last_to != Vector3.INF:
			_place.global_position = _last_to
	if geode != null:
		_geode(delta)
		return
	if _run_balls(delta, player.global_position):
		return
	# Right up at her rock she will not play: she is behind it with her eyes shut.
	if near:
		if not _hiding:
			_hiding = true
			pony_act(&"startle")
			show_mood(&"worried", 2.0)
			pony_to(home - dir * 0.3, 4.0)
		pony.set(&"scene_pose", &"cower")
		pause = 0.7
		return
	if _hiding:
		_hiding = false
		pony.set(&"scene_pose", &"")
	pause -= delta
	if pause <= 0.0 and not pony.call("is_dashing"):
		pause = 0.35
		if _served > 0:
			round_i += 1
		_served = 1
		_next_round()


## A round has been out and come back.
var _served := 0


func reset_round() -> void:
	_clear()
	_served = 0
	hits = maxi(0, hits - 1)
	pony_act(&"startle")
	pony_to(_out_spot(), 3.0)
	pause = 0.8


func make_easier() -> void:
	speed *= 0.72


# --- the big one --------------------------------------------------------------------------

func _big_one() -> void:
	geode = model(&"boulder", on_ground(_her_feet()), 0.36, dir)
	tint(geode, LILAC.lerp(Color(0.8, 0.8, 0.85), 0.6), 0.1)
	geode_st = &"roll"
	geode_t = 0.0
	geode_from = geode.global_position
	if turn_kind == &"bunny":
		var ahead := geode_from.lerp(player.global_position, 0.4)
		_bunny_waits({"from": ahead, "to": ahead})
	scene_cue(&"boulder_plonk", -6.0, 1.3)
	show_mood(&"grin", 4.0)


## She pushes it out to you herself, nose down, all the way over the grass.
func _geode(delta: float) -> void:
	geode_t += delta
	if geode_st == &"roll":
		var to := (player.global_position - geode.global_position) * Vector3(1, 0, 1)
		if to.length() > 1.5:
			var p := geode.global_position + to.normalized() * 3.0 * delta
			# This one it can not boot. It is over, on its back, feet in the air.
			if turn_kind == &"bunny" and not _bowled and flat(bunny.global_position, p) < 1.1:
				_bowled = true
				sound(&"delivery_thud", bunny.global_position)
				puff(bunny.global_position + Vector3(0, 0.4, 0), 1.0, Color(1, 1, 1, 0.8), 0.4, 0.4)
				var side := bunny.global_position + right * (1.3 if (bunny.global_position - p).dot(right) >= 0.0 else -1.3)
				var tw := bunny.create_tween()
				tw.tween_property(bunny, "global_position", on_ground(side) + Vector3(0, 0.9, 0), 0.2).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(bunny, "rotation:z", PI, 0.4)
				tw.tween_property(bunny, "global_position", on_ground(side) + Vector3(0, 0.75, 0), 0.2).set_ease(Tween.EASE_IN)
				show_mood(&"grin", 3.0)
			geode.global_position = on_ground(p) + Vector3(0, 0.05 * absf(sin(geode_t * 9.0)), 0)
			geode.rotation.z = sin(geode_t * 9.0) * 0.16
			pony_to(on_ground(geode.global_position - to.normalized() * 1.5), 3.4)
			if int(geode_t / 0.45) != int((geode_t - delta) / 0.45):
				sound(&"hoof_stone", geode.global_position)
		else:
			geode_st = &"open"
			geode_t = 0.0
			pony_face(player.global_position)
			var tw := geode.create_tween()
			for i in 4:
				tw.tween_property(geode, "rotation:z", 0.14 if i % 2 == 0 else -0.14, 0.08)
			tw.tween_property(geode, "rotation:z", 0.0, 0.05)
	elif geode_t > 0.6 and geode.visible:
		# Plain and gray, and look what was in it.
		geode.visible = false
		var g := model(&"geode", geode.global_position, 1.0, player.global_position - geode.global_position)
		g.scale = Vector3.ONE * 0.3
		g.create_tween().tween_property(g, "scale", Vector3.ONE * 1.1, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ground_cue(geode.global_position, LILAC, 1.6, 3.0)
		burst(geode.global_position + Vector3(0, 0.6, 0), LILAC, 18, 0.2)
		sound(&"bloom_fanfare", geode.global_position)
		say("Mm-hmm.")
		win()


func hint_point() -> Vector3:
	for b in balls:
		if b["st"] != &"back":
			return b["to"]
	return Vector3.INF


func count() -> String:
	var all := 0
	for k: int in ROUNDS:
		all += k
	return "%d/%d" % [mini(hits, all), all] if geode == null else ""


func task() -> String:
	if phase == &"play" and _hiding:
		return "Step back, she is shy"
	return "Wait for the big stone" if geode != null else "Stand in the ring: block stones"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {}
	var best := Vector3.INF
	var soon := INF
	for b in balls:
		if b["st"] == &"back" or b["st"] == &"gone":
			continue
		var left := float(b["len"]) - float(b["t"]) if b["st"] == &"out" else float(b["len"]) + float(b["hold"]) - float(b["t"])
		if left < soon:
			soon = left
			best = b["to"]
	if best == Vector3.INF:
		return {"to": home + dir * REACH, "eyes": home + Vector3(0, 0.8, 0)}
	if not want_win:
		var x := (best - home).dot(right)
		return {"to": home + dir * REACH + right * (x - 3.0 * (signf(x) if x != 0.0 else 1.0))}
	return {"to": best - (best - home).normalized() * 0.5, "eyes": home + Vector3(0, 0.8, 0)}
