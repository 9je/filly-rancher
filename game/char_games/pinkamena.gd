extends "res://char_games/char_game.gd"
## PINKAMENA: the tea party ("Party of One"). Madame le Flour, Sir Lintsalot, Rocky and Mr. Turnip
## are having a lovely time. While you look at them they sit dead still, like the sack, the lint, the
## rocks and the turnips they are. Take your eyes off one and it hops down and scoots for the dark
## (you hear its little thumps behind you). Touch one and it rides home on your back, facing you all
## the way. With all four in their chairs the last chair lights up. It is yours. Sit.
## One gets out of the lamplight = it is back at the edge of the table's light, still out (soft fail).
## SHOW: one sneaks off behind her; she whips round; it was never moving; she carries it back.
## No button: looking, and walking.
## SHE IS PINKIE (owner 2026-12-22): sad, her hair gone flat. You sit down, somepony came after all,
## and it poofs: she is Pinkie from then on.

const GUESTS: Array[StringName] = [&"guest_flour", &"guest_rocks", &"guest_turnips", &"guest_lint"]
## Round the table from your chair (0), her at the far side (180).
const LookHere := preload("res://world/look_here.gd")
const PLACES := [60.0, 120.0, 240.0, 300.0]
## Which leave first, by how many are out at the start.
const FIRST := [2, 0, 3, 1]
const CHAIR_R := 1.42
const SEAT_Y := 0.36
const OWN_R := 1.75
const DARK := 8.0
const TOUCH := 1.05
const HOP := 0.5
const SEEN := deg_to_rad(37.0)

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var table: Node3D
var lamp: OmniLight3D
var own_chair: Node3D
var cue: Decal
## {"node", "seat", "way", "st": sit|out|back|home, "un": seconds unwatched, "hop": 0..1, "out0"}
var guests: Array[Dictionary] = []
var pace := 0.55
var grace := 2.6
var out_first := 2
var out_max := 2
var riding_i := -1
var _gone := -1
var _built := false
var _sat := -1.0
var _show := 0
var _said := false


func begin() -> void:
	timeout = 38.0
	show_seconds = 6.4
	own_faces = true  # Her guests' faces, and hers at the end, are played by hand (_close_up()).
	replayable = true
	pace = by_tier(0.5, 0.6, 0.68)
	grace = by_tier(3.2, 2.5, 2.0)
	out_first = by_tier(2, 3, 3)
	out_max = by_tier(2, 2, 3)


func arena_size() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		if pony != null and pony.has_meta(&"sad_pinkie"):
			ReaderScript.ask(pony.get_data().model_path)
		_build()
	super(delta, dist)
	if not done and _sat < 0.0:
		lamp.light_energy = 1.35 + 0.2 * sin(t * 7.0) * sin(t * 2.3)


func _build() -> void:
	c = arena(arena_size())
	var to := player.global_position - c
	to.y = 0.0
	dir = to.normalized() if to.length() > 0.5 else Vector3(0, 0, 1)
	table = model(&"tea_table", c, 1.0, dir)
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.95
	cyl.height = 1.1
	cs.shape = cyl
	cs.position.y = 0.55
	body.add_child(cs)
	table.add_child(body)
	gives_way(body)
	part(&"cake", table, Vector3(-0.12, 0.56, 0.05), 0.8)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.omni_range = DARK + 1.5
	lamp.omni_attenuation = 1.1
	add_child(lamp)
	lamp.global_position = c + Vector3(0, 2.3, 0)
	own_chair = model(&"tea_chair", on_ground(c + dir * OWN_R), 1.15, -dir)
	for i in GUESTS.size():
		var way := dir.rotated(Vector3.UP, deg_to_rad(PLACES[i]))
		var at := on_ground(c + way * CHAIR_R)
		model(&"tea_chair", at, 1.0, -way)
		var g := model(GUESTS[i], at + Vector3(0, SEAT_Y, 0), 1.0, -way)
		guests.append({"node": g, "seat": at + Vector3(0, SEAT_Y, 0), "way": way, "st": &"sit", "un": 0.0, "hop": 0.0})
	if pony != null:
		pony.set(&"scene_hold", true)
		pony_face(c)


func her_place() -> Vector3:
	return _her_place() if _built else Vector3.INF


func _her_place() -> Vector3:
	return on_ground(c - dir * 1.95)


func demo_focus() -> Vector3:
	return c + Vector3(0, 0.7, 0)


# --- the guests ---------------------------------------------------------------------------

## Its face to `at`, flat.
func _stare(g: Node3D, at: Vector3, k := 1.0) -> void:
	var d := at - g.global_position
	d.y = 0.0
	if d.length_squared() < 0.01:
		return
	var want := Basis.looking_at(-d.normalized(), Vector3.UP)
	g.basis = g.basis.orthonormalized().slerp(want, clampf(k, 0.0, 1.0))


## In your sight: the camera's, a little narrower than the picture, so one at its edge may still
## chance it.
func _watched(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	var f := -cam.global_basis.z
	var to := at - cam.global_position
	f.y = 0.0
	to.y = 0.0
	return f.length_squared() > 0.0001 and to.length() < 22.0 and f.angle_to(to) < SEEN


## One little hop at a time, away from the table, looking back at you over it.
func _scoot(g: Dictionary, delta: float, speed: float) -> void:
	var n: Node3D = g.node
	var was: float = g.hop
	g.hop = fmod(was + delta / HOP, 1.0)
	var p := n.global_position + (g.way as Vector3) * speed * delta
	if flat(n.global_position, c) > CHAIR_R + 0.5 and not is_open(p, 0.3):
		g.way = (g.way as Vector3).rotated(Vector3.UP, 0.5)
		p = n.global_position
	var r := flat(p, c)
	var floor_y := lerpf((g.seat as Vector3).y, ground(p.x, p.z), clampf((r - CHAIR_R - 0.15) / 0.3, 0.0, 1.0))
	n.global_position = Vector3(p.x, floor_y + 0.16 * sin(PI * g.hop), p.z)
	n.rotation.z = 0.0
	if g.hop < was:
		sound(&"hoof_wood", n.global_position)
		puff(n.global_position + Vector3(0, 0.05, 0), 0.35, Color(0.8, 0.75, 0.65, 0.5), 0.2, 0.4)


## Caught looking: whatever it was doing, it was not.
func _freeze(g: Dictionary) -> void:
	if g.hop > 0.0:
		g.hop = 0.0
		var n: Node3D = g.node
		var r := flat(n.global_position, c)
		n.global_position.y = lerpf((g.seat as Vector3).y, ground(n.global_position.x, n.global_position.z), clampf((r - CHAIR_R - 0.15) / 0.3, 0.0, 1.0))
		sound(&"delivery_thud", n.global_position)


func _on_back(g: Dictionary, wearer: Node3D, delta: float) -> void:
	var n: Node3D = g.node
	var f := way_of(wearer)
	var to := wearer.global_position + f * -0.18 + Vector3(0, BACK, 0)
	n.global_position = n.global_position.lerp(to, clampf(delta * 14.0, 0.0, 1.0)) if n.global_position.distance_to(to) > 0.25 else to
	_stare(n, n.global_position - f, delta * 10.0)


func _sit_down(g: Dictionary) -> void:
	g.st = &"home"
	g.un = 0.0
	g.hop = 0.0
	g.way = ((g.seat as Vector3) - c) * Vector3(1, 0, 1)
	g.way = (g.way as Vector3).normalized()
	var n: Node3D = g.node
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", (g.seat as Vector3) + Vector3(0, 0.35, 0), 0.16)
	tw.parallel().tween_property(n, "basis", Basis.looking_at(g.way, Vector3.UP), 0.16)
	tw.tween_property(n, "global_position", g.seat, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: g.st = &"sit")
	sound(&"scoop_pop", g.seat)


## Every guest where the round starts: some already off, the rest in their chairs.
func _deal() -> void:
	riding_i = -1
	_sat = -1.0
	for i in guests.size():
		var g: Dictionary = guests[i]
		var way := dir.rotated(Vector3.UP, deg_to_rad(PLACES[i]))
		g.way = way
		g.un = 0.0
		g.hop = 0.0
		var n: Node3D = g.node
		if FIRST.find(i) < out_first:
			g.st = &"out"
			var far := 3.4 + 0.5 * FIRST.find(i)
			while far > 2.2 and not is_open(c + way * far, 0.4):
				far -= 0.3
			n.global_position = on_ground(c + way * far)
			_stare(n, player.global_position)
		else:
			g.st = &"sit"
			n.global_position = g.seat
			_stare(n, c)


func _seated() -> int:
	var k := 0
	for g in guests:
		k += int(g.st == &"sit")
	return k


# --- show ---------------------------------------------------------------------------------

func demo_reset() -> void:
	_show = 0
	riding_i = -1
	if cue != null:
		cue.queue_free()
		cue = null
	for i in guests.size():
		var g: Dictionary = guests[i]
		g.st = &"sit"
		g.hop = 0.0
		g.way = dir.rotated(Vector3.UP, deg_to_rad(PLACES[i]))
		(g.node as Node3D).global_position = g.seat
		_stare(g.node, c)
	pony_to(_her_place(), 3.4)


func demo(delta: float, st: float) -> void:
	var g: Dictionary = guests[2]
	var n: Node3D = g.node
	if st < 0.7:
		pony_face(c + dir.rotated(Vector3.UP, deg_to_rad(PLACES[1])) * CHAIR_R)
	elif st < 2.5:
		if _show == 0:
			_show = 1
			say("Everypony's here!")
		_scoot(g, delta, 0.85)
	elif _show == 1:
		_show = 2
		_freeze(g)
		pony_face(n.global_position)
		pony_act(&"startle")
	elif st > 3.1 and _show == 2:
		_show = 3
		pony_to(n.global_position, 3.4)
	elif _show == 3 and (flat(pony.global_position, n.global_position) < TOUCH or st > 4.2):
		_show = 4
		sound(&"scoop_pop", n.global_position)
		pony_to(on_ground(c + (g.way as Vector3) * (CHAIR_R + 0.75)), 2.6)
	elif _show == 4:
		_on_back(g, pony, delta)
		if st > 5.2:
			_show = 5
			_sit_down(g)
			pony_to(_her_place(), 3.4)
	elif _show == 5 and st > 6.1:
		_show = 6
		pony_face(player.global_position)


# --- play ---------------------------------------------------------------------------------

## Your turn begins on the whole table and whoever has got down from it (her head filled the picture, 2026-12-31).
const OPENS := 2.4
## A light under each that is out.
var _lights: Array[Decal] = []


func play_shot() -> Array:
	# (own_faces keeps every lens but its own shut, and this one with them: char_game.gd _lens_open().)
	own_faces = play_t > OPENS or _sat >= 0.0
	if own_faces:
		return []
	shot_fades = false
	return [on_ground(c + dir * 8.0) + Vector3(0, 5.6, 0), c + Vector3(0, 0.4, 0)]


func _light_them() -> void:
	for i in guests.size():
		if _lights.size() <= i:
			_lights.append(ground_cue(c, Color(1.0, 0.85, 0.3), 0.75, 1.8))
		_lights[i].visible = guests[i].st == &"out"
		if _lights[i].visible:
			_lights[i].global_position = on_ground((guests[i].node as Node3D).global_position)


func start_play() -> void:
	pony_to(_her_place(), 3.4)
	_deal()
	# (Not from behind her chair, where nothing was to be seen of you: 2026-12-31.)
	if flat(player.global_position, _her_place()) < 2.6 or (player.global_position - c).dot(dir) < 0.5:
		LookHere.stand(self, on_ground(c + dir.rotated(Vector3.UP, 0.9) * 3.0), c)
	say("My guests! They're leaving!")


func step(delta: float, _dist: float) -> void:
	if _sat >= 0.0:
		_take_tea(delta)
		return
	_light_them()
	var at := player.global_position
	var out := 0
	for g in guests:
		out += int(g.st == &"out" or g.st == &"back")
	var worst := -1
	var worst_r := 0.0
	for i in guests.size():
		var g: Dictionary = guests[i]
		var n: Node3D = g.node
		var seen := _watched(n.global_position)
		match g.st:
			&"sit":
				g.un = 0.0 if seen else float(g.un) + delta
				if float(g.un) > grace and out < out_max:
					g.st = &"out"
					out += 1
			&"out":
				var r := flat(n.global_position, c)
				if seen:
					_freeze(g)
				else:
					# It keeps an eye on you.
					_stare(n, at, delta * 8.0)
					_scoot(g, delta, pace)
				if riding_i < 0 and flat(at, n.global_position) < TOUCH:
					g.st = &"back"
					riding_i = i
					g.hop = 0.0
					sound(&"scoop_pop", n.global_position)
					continue
				if r > worst_r:
					worst = i
					worst_r = r
				if r > DARK:
					say("Come back!")
					_gone = i
					fail()
					return
			&"back":
				_on_back(g, player, delta)
				if flat(at, g.seat) < 1.15:
					riding_i = -1
					_sit_down(g)
					pony_act(&"nod")
	# She watches the one that has got farthest: a hint you can read off her.
	if worst >= 0 and pony != null and not pony.call("is_dashing"):
		pony_face((guests[worst].node as Node3D).global_position)
	var full := _seated() == guests.size()
	if full and cue == null:
		cue = marker(own_chair.global_position)
		sound(&"sparkle", own_chair.global_position)
		pony_face(player.global_position)
		if not _said:
			_said = true
			say("One chair left.")
	elif not full and cue != null:
		cue.queue_free()
		cue = null
	if full and flat(at, own_chair.global_position) < 0.95:
		_sat = 0.0
		cue.queue_free()
		cue = null
		sound(&"gate_latch", own_chair.global_position)
		# Down over your shoulder: the whole table, and every face at it.
		var r := _find_rig()
		if r != null and r.has_method("frame_point"):
			r.call("frame_point", c + Vector3(0, 0.45, 0), 2.6)


## You sit. Nothing moves. Then, all at once, every face is turned to you.
func _take_tea(delta: float) -> void:
	var was := _sat
	_sat += delta
	ride(own_chair.global_position + Vector3(0, 0.41, 0) + dir * 0.1, true)
	if was == 0.0 and player.has_method("play_once"):
		player.call("play_once", &"sit")
	lamp.light_energy = lerpf(1.35, 1.0, clampf(_sat / 0.9, 0.0, 1.0))
	if was < 1.0 and _sat >= 1.0:
		for g in guests:
			_stare(g.node, player.global_position)
		sound(&"hoof_wood", c)
		pony_face(player.global_position)
		say("Now nopony has to go.")
	if was < 1.2 and _sat >= 1.2 and pony != null and pony.has_meta(&"sad_pinkie"):
		_close_up(true)
	if was < 2.9 and _sat >= 2.9:
		_poof()
	if _sat >= 5.0:
		_close_up(false)
		ride_end()
		own_faces = false
		win()


## Across the table at her, low and near: her hair comes back in this shot, not behind your head.
var _cam: Camera3D
var _cam_was: Camera3D


func _close_up(on: bool) -> void:
	if not on:
		if _cam != null and is_instance_valid(_cam):
			if is_instance_valid(_cam_was):
				_cam_was.make_current()
			_cam.queue_free()
		_cam = null
		return
	_cam_was = get_viewport().get_camera_3d()
	if _cam_was == null:
		return
	pony.call("show_face", &"sad", 6.0)
	_cam = Camera3D.new()
	_cam.fov = 36.0
	_cam.attributes = _cam_was.attributes
	_cam.cull_mask = _cam_was.cull_mask
	add_child(_cam)
	var face := pony.global_position + Vector3(0, 1.3, 0)
	var from := face + dir.rotated(Vector3.UP, deg_to_rad(24.0)) * 3.0 + Vector3(0, 0.12, 0)
	_cam.look_at_from_position(from, face)
	_cam.make_current()
	# A slow push in on her, sad, until it goes.
	_push = _cam.create_tween()
	_push.tween_property(_cam, "global_position", from.lerp(face, 0.14), 1.7).set_trans(Tween.TRANS_SINE)


var _push: Tween


func _exit_tree() -> void:
	_close_up(false)
	super()


## Her hair comes back all at once.
const Confetti := [Color(1.0, 0.4, 0.7), Color(0.4, 0.8, 1.0), Color(1.0, 0.85, 0.3), Color(0.55, 0.9, 0.45)]


func _poof() -> void:
	if pony == null or not pony.has_meta(&"sad_pinkie"):
		return
	var data: PonyData = pony.get_data()
	ReaderScript.take(data.model_path)
	var head := pony.global_position + Vector3(0, 1.5, 0)
	for i in 6:
		puff(head + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.3), randf_range(-0.5, 0.5)), 1.5, Color(1.0, 0.6, 0.82, 0.95), 0.6, 0.8)
	pony.remove_meta(&"sad_pinkie")
	pony.call("wear_body", "")
	pony_face(player.global_position)
	if _cam != null:
		pony.call("show_face", &"grin", 4.0)
		# Back, all at once: the hair needs the room.
		_push.kill()
		var back := _cam.global_position - _cam.global_basis.z * -1.0 + Vector3(0, 0.25, 0)
		_cam.create_tween().tween_property(_cam, "global_position", back, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pony_act(&"hop")
	var host := pony.get_parent()
	SceneSound.play(host, &"party_pop")
	SceneSound.play(host, &"pinkie_boing")
	for i in 26:
		var bit := model(&"confetti", head, 1.1)
		tint(bit, Confetti[i % 4])
		var to := head + Vector3(randf_range(-2.0, 2.0), randf_range(0.2, 1.6), randf_range(-2.0, 2.0))
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", to, 0.35).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bit, "rotation", Vector3(randf() * 9.0, randf() * 9.0, 0), 1.8)
		tw.tween_property(bit, "global_position", on_ground(to) + Vector3(0, 0.03, 0), 1.4)
		tw.tween_callback(bit.queue_free)
	lamp.light_color = Color(1.0, 0.9, 0.75)
	say("You came! You came!")
	var r := get_tree().current_scene
	var gs: Object = r.get("_game_state") if r != null else null
	if gs != null and gs.get("story") != null:
		gs.get("story").call("set_flag", "cine_pinkiepie")


func reset_round() -> void:
	# Only the one that got away: the others keep the chairs you gave them.
	if _gone < 0:
		return
	var g: Dictionary = guests[_gone]
	g.way = dir.rotated(Vector3.UP, deg_to_rad(PLACES[_gone]))
	g.hop = 0.0
	var n: Node3D = g.node
	puff(n.global_position + Vector3(0, 0.3, 0), 0.9, Color(0.6, 0.5, 0.75, 0.7))
	var far := 4.0
	while far > 2.2 and not is_open(c + (g.way as Vector3) * far, 0.4):
		far -= 0.3
	n.global_position = on_ground(c + (g.way as Vector3) * far)
	puff(n.global_position + Vector3(0, 0.3, 0), 0.9, Color(0.6, 0.5, 0.75, 0.7))
	_gone = -1


func make_easier() -> void:
	pace *= 0.6
	grace *= 1.7


## The straggler nearest the dark: Tumble sniffs that way.
func hint_point() -> Vector3:
	var best := Vector3.INF
	var r := 0.0
	for g in guests:
		if g.st == &"out" and flat((g.node as Node3D).global_position, c) > r:
			best = (g.node as Node3D).global_position
			r = flat(best, c)
	return best


# --- bot ----------------------------------------------------------------------------------

var _bot_on := -1

func count() -> String:
	return "%d/%d" % [_seated(), guests.size()] if phase == &"play" and _sat < 0.0 else ""


func task() -> String:
	if phase == &"show":
		return "Touch a guest, lead it back"
	if riding_i >= 0:
		return "Carry it to the empty chair"
	return "Sit on the glowing chair" if cue != null or _sat >= 0.0 else "Touch a guest, lead it back"


func bot(want_win: bool) -> Dictionary:
	if guests.is_empty() or phase != &"play":
		return {}
	var at := player.global_position
	if not want_win:
		# Turns away and stays turned.
		return {"look": at + (at - c) * Vector3(1, 0, 1) * 4.0 + Vector3(0, 1, 0)}
	if riding_i >= 0:
		return {"to": _round_table(at, guests[riding_i].seat)}
	# One at a time: it goes for the farthest, and sticks to that one until it has it.
	if _bot_on < 0 or guests[_bot_on].st != &"out":
		_bot_on = -1
		var r := 0.0
		for i in guests.size():
			var q := flat((guests[i].node as Node3D).global_position, c)
			if guests[i].st == &"out" and q > r:
				r = q
				_bot_on = i
	return {"to": _round_table(at, own_chair.global_position if _bot_on < 0 else (guests[_bot_on].node as Node3D).global_position)}


## Straight there, or by the side of the table when it is in the way.
func _round_table(a: Vector3, b: Vector3) -> Vector3:
	var near := Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	if Vector2(near.x - c.x, near.y - c.z).length() > 1.35:
		return b
	var va := (a - c) * Vector3(1, 0, 1)
	var vb := (b - c) * Vector3(1, 0, 1)
	var turn := va.signed_angle_to(vb, Vector3.UP)
	return c + va.normalized().rotated(Vector3.UP, signf(turn) * minf(absf(turn), 0.7)) * 2.4
