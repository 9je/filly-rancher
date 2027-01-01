extends "res://char_games/char_game.gd"
## DOCTOR HOOVES: there is never enough time, so he has the same time again. Hourglasses stand in a ring round his machine.
## Turn one (E) and a rose of light opens over it. All of them, before the hand is round.
## 1. NOBODY CAN. The bell goes, time is wound back, you with it; and there you are, a see-through you, running about and
##    turning the very ones you turned. Turn the others. Do not run into yourself (soft fail: that you never was).
## 2. Two clocks to stand on, on the two sides of the machine, both at once. There is one of you. (Stand on one till the
##    bell.) On the other visit there are three.
## 3. Flameless fireworks.
## And the first thing that happened, before any of it: you came out of a ball of light in an eyepatch, and said not to.
## (Made over 2026-12-27. It was four glasses to keep running while the big one filled: the same trip round, for half a minute.)
##
## THE WIKI ("Slice of Life", "It's About Time" and their galleries; looked at 2026-12-27): a dark laboratory of clocks,
## bells, lamps and a red-brown machine all dials, with a lever and a gramophone's horn; "flameless fireworks", roses of
## light out of a teal glass jar; a green bow tie on a white collar; "Allons-y!". Twilight from next Tuesday comes in a ball
## of white light with papers flying: black eyepatch, white bandage, a torn black suit, mane on end; she never gets to the
## warning, and leaves a black star burnt on the floor. Ours: you have no black suit on, and the roses open one by one.

const LookHere := preload("res://world/look_here.gd")
const SAND := Color(0.98, 0.78, 0.35)
const DULL := Color(0.62, 0.52, 0.46)
const PAST := Color(0.35, 0.75, 1.0)
const LIGHT := Color(0.86, 0.92, 1.0)
const REACH := 1.7
## That near your other self, and one of you never was.
const TOUCH := 0.72
const BACK_SECS := 0.85
## So many of you, and it starts from the beginning.
const MOST := 3
const BarkScript := preload("res://ui/bark.gd")
const PATCH := "res://assets/models/games/dw_patch.glb"

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var machine: Node3D
var hands: Array[Node3D] = []
var lever: Node3D
var jar: Node3D
var posts: Array[Vector3] = []
## {"root", "top", "bot", "on", "turn", "rose", "cue", "left"}
var glasses: Array[Dictionary] = []
## {"at", "plate", "down", "cue", "rose"}
var pads: Array[Dictionary] = []
## Seconds till the bell.
var round_secs := 7.0
var loop_t := 0.0
## show, go (the hand is moving), back (time is wound back), change (the clocks come up), done
var st: StringName = &"go"
var st_t := 0.0
var stage := 0
var loops := 0
var hold_t := 0.0
var cool := 0.0
## What you are doing: {"t": seconds, "x": where your body was, "clip", "ev": [[seconds, which glass]]}
var rec := {}
## {"rec", "body", "anim", "i", "ev", "free": you have been clear of it, "cue", "gone"}
var ghosts: Array[Dictionary] = []
var future: Node3D
var ball: Node3D
var scorch: Decal
var lamp: OmniLight3D
var _bodies: Array[Node3D] = []
var _set := false
var _demo := 0
var _tick := 0
var _from := Vector3.ZERO
var _start := Vector3.ZERO
var _met := false
var _hue := 0
var _boom := 0.0
static var _last_turn := -1
## How many clocks to stand on.
var turn_kind: StringName = &"two"


func begin() -> void:
	timeout = 46.0
	show_seconds = 6.2
	# (You and you, in one picture: neither is to be seen through.)
	shot_fades = false
	round_secs = by_tier(7.6, 7.0, 6.6)
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"two", &"three"][_last_turn]


func arena_size() -> float:
	return 7.0


func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		# (A glass a frame: all nine in one were 40 ms.)
		_set = _setup()
		super(delta, INF)
		return
	_always(delta)
	super(delta, dist)


# --- what stands there -------------------------------------------------------------------

## The next piece of it, and whether that was the last.
func _setup() -> bool:
	if machine != null:
		if posts.size() < int(by_tier(7, 8, 9)):
			_next_glass()
			return false
		_new_rec()
		_dull()
		pony_to(on_ground(c + dir * 1.9 - right * 1.3), 5.0)
		return true
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	var to_p := (player.global_position - c) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	machine = solid(model(&"dw_machine", on_ground(c), 1.0, dir), 0.6)
	for h: String in ["HandA*", "HandB*"]:
		hands.append(machine.find_child(h, true, false) as Node3D)
	lever = machine.find_child("Lever*", true, false) as Node3D
	jar = machine.find_child("Jar*", true, false) as Node3D
	lamp = OmniLight3D.new()
	lamp.omni_range = 12.0
	lamp.light_energy = 0.0
	add_child(lamp)
	lamp.global_position = c + Vector3(0, 3.2, 0)
	return false


func _next_glass() -> void:
	var many: int = by_tier(7, 8, 9)
	var i := posts.size()
	var way := dir.rotated(Vector3.UP, TAU * (i + 0.5) / many)
	var at := open_spot(c + way * 4.8, 0.8, 3.0, posts, 2.4)
	posts.append(at)
	model(&"pedestal", at, 0.7)
	glasses.append(_glass(at, 1.05, 0.7, i))
	# (Till she begins it is a dull one like the rest.)
	_dull()


func _glass(at: Vector3, size: float, up: float, i: int) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	root.global_position = on_ground(at) + Vector3(0, up + 0.64 * size, 0)
	root.scale = Vector3.ONE * size
	part(&"hourglass", root)
	# The sand: scaled about the neck above, about the floor below.
	var top := Node3D.new()
	root.add_child(top)
	top.position = Vector3(0, 0.02, 0)
	part(&"sand_top", top)
	var bot_n := Node3D.new()
	root.add_child(bot_n)
	bot_n.position = Vector3(0, -0.52, 0)
	part(&"sand_bottom", bot_n)
	var rose := model(&"dw_rose", root.global_position + Vector3(0, 0.95 * size, 0), 0.01)
	tint(rose, Color.from_hsv(float(i) / 8.0, 0.75, 1.0), 1.1)
	rose.visible = false
	var q := ground_cue(at, SAND, 1.2, 1.2)
	return {"root": root, "top": top, "bot": bot_n, "left": 0.0, "on": false, "turn": 0.0, "rose": rose, "cue": q}


func _sand(g: Dictionary) -> void:
	var k := float(g.left)
	(g.top as Node3D).scale = Vector3.ONE * maxf(k, 0.02)
	(g.bot as Node3D).scale = Vector3.ONE * maxf(1.0 - k, 0.02)
	(g.top as Node3D).visible = k > 0.01
	(g.bot as Node3D).visible = k < 0.99


## All run out, as they were.
func _dull() -> void:
	for g in glasses:
		g.on = false
		g.left = 0.0
		g.turn = 0.0
		(g.root as Node3D).rotation.z = 0.0
		tint(g.top, DULL, 0.0)
		tint(g.bot, DULL, 0.0)
		_sand(g)
		(g.cue as Decal).visible = stage == 0
		_shut(g.rose)


func _shut(rose: Node3D) -> void:
	if rose.visible:
		var tw := rose.create_tween()
		tw.tween_property(rose, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(rose.hide)


func _open(rose: Node3D, size: float) -> void:
	rose.visible = true
	rose.scale = Vector3.ONE * 0.01
	rose.create_tween().tween_property(rose, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _turn(i: int, by_me: bool) -> void:
	var g := glasses[i]
	if g.on:
		return
	g.on = true
	g.turn = 1.0
	g.left = 1.0
	tint(g.top, SAND, 0.4)
	tint(g.bot, SAND, 0.4)
	(g.cue as Decal).visible = false
	_open(g.rose, 1.15)
	# One note higher for each.
	var n := glasses.filter(func(o: Dictionary) -> bool: return o.on).size()
	scene_cue(&"okay_sparkle", -6.0, 0.8 * pow(2.0, n / 8.0))
	sound(&"reel_stop", posts[i])
	burst(posts[i] + Vector3(0, 1.9, 0), Color.from_hsv(float(i) / 8.0, 0.6, 1.0), 7, 0.05 if by_me else 0.0)


# --- all the time ------------------------------------------------------------------------

func _always(delta: float) -> void:
	_boom = maxf(_boom - delta * 1.6, 0.0)
	lamp.light_energy = 7.0 * _boom
	see_past(machine, 1.3, 1.5, delta)
	for g in glasses:
		if float(g.turn) > 0.0:
			g.turn = maxf(0.0, float(g.turn) - delta / 0.32)
			(g.root as Node3D).rotation.z = PI * ease(1.0 - float(g.turn), 0.35) if float(g.turn) > 0.0 else 0.0
		if g.on:
			(g.rose as Node3D).rotation.y += delta * 1.3
	jar.rotation.y += delta * 0.7
	for p in pads:
		if is_instance_valid(p.rose) and (p.rose as Node3D).visible:
			(p.rose as Node3D).rotation.y += delta * 2.0


## The hand on the machine: once round, and the bell.
func _hand(k: float) -> void:
	for h in hands:
		h.rotation.z = -TAU * k


# --- you, then ----------------------------------------------------------------------------

func _herself() -> Node3D:
	var vis := player.get(&"visuals") as Node3D
	return vis.get_child(0) as Node3D if vis != null and vis.get_child_count() > 0 else null


## A copy of you as you stand there, saddlebags and all.
func _copy() -> Node3D:
	var her := _herself()
	var b: Node3D
	if her == null:
		b = Node3D.new()
	else:
		# (Bare: no springs in the mane, no glow at the horn; those are hers.)
		b = her.duplicate(0) as Node3D
		for own: String in ["HornGlow*", "MagicBand*"]:
			for n: Node in b.find_children(own, "", true, false):
				n.free()
		for key: StringName in b.get_meta_list():
			if b.get_meta(key) is Object:
				b.remove_meta(key)
		for m: Node in b.find_children("*", "SkeletonModifier3D", true, false):
			(m as SkeletonModifier3D).active = false
	add_child(b)
	b.visible = false
	_bodies.append(b)
	return b


static func _anim_of(b: Node) -> AnimationPlayer:
	if b == null:
		return null
	var all := b.find_children("*", "AnimationPlayer", true, false)
	return all[0] as AnimationPlayer if not all.is_empty() else null


func _new_rec() -> void:
	rec = {"t": [], "x": [], "clip": [], "ev": []}
	loop_t = 0.0
	_tick = 0
	_start = player.global_position


## Is every glass that is left one that you are on your way to, then?
func _only_theirs() -> bool:
	if stage != 0 or ghosts.is_empty():
		return false
	for i in glasses.size():
		if not glasses[i].on and not ghosts.any(func(g: Dictionary) -> bool:
				return not g.gone and (g.rec.ev as Array).any(func(e: Array) -> bool: return e[1] == i)):
			return false
	return true


func _keep(_delta: float) -> void:
	var her := _herself()
	var on := her if her != null else player
	var a := _anim_of_her()
	(rec.t as Array).append(loop_t)
	(rec.x as Array).append(on.global_transform)
	(rec.clip as Array).append(StringName(a.current_animation) if a != null else &"")


var _her_anim: AnimationPlayer
func _anim_of_her() -> AnimationPlayer:
	if not is_instance_valid(_her_anim):
		_her_anim = _anim_of(_herself())
	return _her_anim


func _see_through(b: Node3D, k: float) -> void:
	_thin(b, k)


## The last time round joins the others.
func _one_more() -> void:
	if (rec.t as Array).size() < 2:
		return
	var b: Node3D = _bodies[ghosts.size() + 1] if _bodies.size() > ghosts.size() + 1 else _copy()
	_see_through(b, 0.62)
	ghosts.append({"rec": rec, "body": b, "anim": _anim_of(b), "i": 0, "ev": 0, "free": false, "gone": false,
		"cue": ground_cue(_start, PAST, 0.8, 1.1)})


func _rewind_ghosts() -> void:
	for g in ghosts:
		g.i = 0
		g.ev = 0
		g.free = false
		if not g.gone:
			(g.body as Node3D).visible = true
			(g.cue as Decal).visible = true
			_put_ghost(g)


func _put_ghost(g: Dictionary) -> void:
	var ts: Array = g.rec.t
	var xs: Array = g.rec.x
	var i: int = g.i
	while i < ts.size() - 2 and float(ts[i + 1]) <= loop_t:
		i += 1
	g.i = i
	var k := clampf((loop_t - float(ts[i])) / maxf(float(ts[i + 1]) - float(ts[i]), 0.0001), 0.0, 1.0)
	var b: Node3D = g.body
	b.global_transform = (xs[i] as Transform3D).interpolate_with(xs[i + 1], k)
	(g.cue as Decal).global_position = on_ground(b.global_position)
	var a: AnimationPlayer = g.anim
	var clip: StringName = (g.rec.clip as Array)[i]
	if a != null and clip != &"" and StringName(a.current_animation) != clip and a.has_animation(clip):
		a.play(clip, 0.12)


## They do what you did. Run into one of them, and it never was.
func _ghosts_on() -> void:
	for g in ghosts:
		if g.gone:
			continue
		_put_ghost(g)
		var evs: Array = g.rec.ev
		while int(g.ev) < evs.size() and float(evs[g.ev][0]) <= loop_t:
			_turn(int(evs[g.ev][1]), false)
			g.ev = int(g.ev) + 1
		var d := flat((g.body as Node3D).global_position, player.global_position)
		if d > 1.5:
			g.free = true
		elif d < TOUCH and g.free and absf((g.body as Node3D).global_position.y - player.global_position.y) < 0.9:
			_paradox(g)
			return


func _paradox(g: Dictionary) -> void:
	_gone(g)
	jolt(0.3)
	_boom = 0.6
	scene_cue(&"whoosh_by", -3.0)
	BarkScript.game_line(player, "AAAH! It's ME!")
	pony_act(&"startle")
	if misses < 2:
		say("Never bump into yourself!")
	fail()


func _gone(g: Dictionary) -> void:
	g.gone = true
	var b: Node3D = g.body
	b.visible = false
	(g.cue as Decal).visible = false
	puff(b.global_position + Vector3(0, 0.9, 0), 2.0, Color(0.7, 0.85, 1.0, 0.8))
	burst(b.global_position + Vector3(0, 1.0, 0), PAST, 12, 0.0)


func _no_ghosts() -> void:
	for g in ghosts:
		(g.body as Node3D).visible = false
		if is_instance_valid(g.cue):
			(g.cue as Node).queue_free()
	ghosts.clear()


# --- the one from the future --------------------------------------------------------------

## A ball of light, papers flying, and it is you, in an eyepatch.
func _arrive(at: Vector3) -> void:
	_boom = 1.0
	scene_cue(&"whoosh_by", -2.0)
	sound(&"boom_big", at)
	if ball == null:
		ball = Node3D.new()
		add_child(ball)
		for k in 3:
			var s := glow_sprite(&"puff", Vector3.ZERO, [3.4, 2.6, 1.7][k], [Color(1.0, 0.7, 0.9, 0.8), Color(0.8, 0.9, 1.0, 0.9), Color.WHITE][k])
			s.reparent(ball, false)
			s.position = Vector3.ZERO
	ball.visible = true
	ball.global_position = at + Vector3(0, 1.0, 0)
	ball.scale = Vector3.ONE * 0.05
	var tw := ball.create_tween()
	tw.tween_property(ball, "scale", Vector3.ONE * 1.3, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(future.set_visible.bind(true))
	tw.tween_property(ball, "scale", Vector3.ONE * 0.02, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(ball.hide)
	future.global_position = on_ground(at)
	_look(future, player.global_position if phase == &"play" else c + dir * 9.0)
	for i in 9:
		_paper(at + Vector3(0, 1.0, 0), TAU * i / 9.0)


func _paper(at: Vector3, a: float) -> void:
	var p := model(&"score_page", at, 0.5)
	var tw := p.create_tween()
	tw.tween_property(p, "global_position", at + Vector3(sin(a) * 2.6, randf_range(0.6, 1.8), cos(a) * 2.6), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(p, "rotation", Vector3(a * 2.0, a, 4.0), 1.3)
	tw.tween_property(p, "global_position:y", on_ground(at).y + 0.05, 0.9).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(p, "scale", Vector3.ONE * 0.02, 0.9).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


func _look(b: Node3D, at: Vector3) -> void:
	var to := (at - b.global_position) * Vector3(1, 0, 1)
	if to.length() > 0.05:
		var s := b.scale
		b.global_basis = Basis.looking_at(to.normalized(), Vector3.UP).scaled(s)


## Snatched back in the middle of a word.
func _leave() -> void:
	_boom = 1.0
	var at := future.global_position
	future.visible = false
	ball.visible = true
	ball.scale = Vector3.ONE * 1.2
	var tw := ball.create_tween()
	tw.tween_property(ball, "scale", Vector3.ONE * 0.02, 0.2)
	tw.tween_callback(ball.hide)
	scene_cue(&"party_pop", -4.0, 0.7)
	jolt(0.15)
	for k in 5:
		puff(at + Vector3(0.4 * sin(k * 1.3), 0.2, 0.4 * cos(k * 1.3)), 0.8, Color(0.25, 0.23, 0.28, 0.7), 1.4, 1.4)
	if scorch == null:
		scorch = ground_paint(at, Color(0.05, 0.04, 0.06), 1.5)
		scorch.texture_albedo = GroundCueScript.picture(&"star")
		scorch.texture_emission = null
		scorch.emission_energy = 0.0
	scorch.global_position = on_ground(at)
	scorch.visible = true


# --- his show ----------------------------------------------------------------------------

func _future_spot() -> Vector3:
	return on_ground(c + dir * 1.7 + right * 1.1)


func demo(_delta: float, s: float) -> void:
	match _demo:
		0:
			_demo = 1
			future = _copy()
			var her := future.find_child("Skeleton3D", true, false)
			if her != null:
				const Acc := preload("res://systems/accessories.gd")
				const Folk := preload("res://world/gala_folk.gd")
				var eyes: Vector3 = Folk.point(future, "eyes")
				var band: Node3D = Acc.put_on(future, {"id": &"dw_patch", "model": PATCH, "bone": Folk.bone_of(Folk.skeleton(future), "Head"),
					"at": eyes + Vector3(0, 0.27, 0.40), "rot": Vector3.ZERO, "scale": 1.0}, &"Wear_patch")
				if band != null:
					GameProps.dress(band)
		1:
			if s > 0.15:
				_demo = 2
				_arrive(_future_spot())
				pony_face(_future_spot())
				pony_act(&"startle")
				show_mood(&"gasp", 1.6)
		2:
			if s > 0.75:
				_demo = 3
				BarkScript.game_line(future, "Whatever you do, DON'T--", 1.2)
				var a := _anim_of(future)
				if a != null and a.has_animation(&"rear"):
					a.play(&"rear")
		3:
			if s > 1.9:
				_demo = 4
				_leave()
		4:
			if s > 2.5:
				_demo = 5
				say("...Well! Allons-y!")
				show_mood(&"grin", 3.0)
				pony_to(_by(0), 8.0)
		5:
			if flat(pony.global_position, posts[0]) < 1.6 or s > 3.6:
				_demo = 6
				pony_act(&"rear")
				_turn(0, false)
				pony_to(_by(1), 8.0)
		6:
			if s > 4.1 and flat(pony.global_position, posts[1]) < 1.6 or s > 4.9:
				_demo = 7
				pony_act(&"rear")
				_turn(1, false)
		7:
			if s > 5.5:
				# Time.
				_demo = 8
				_bell()
				_dull()
				pony_act(&"sad")
	if s > 2.5:
		_hand(clampf((s - 2.5) / 3.0, 0.0, 1.0))


func _by(i: int) -> Vector3:
	return on_ground(posts[i] + (c - posts[i]).normalized() * 1.1)


func demo_focus() -> Vector3:
	if _demo < 5:
		return _future_spot() + Vector3(0, 1.5, 0)
	return c + dir * 1.4 + Vector3(0, 1.1, 0)


## On the one in the eyepatch (all of him: his head was a third of the picture); then back, for the ring of them and the machine.
func show_from() -> Vector3:
	if _demo >= 5:
		return on_ground(c + dir * 7.4 - right * 1.0) + Vector3(0, 3.4, 0)
	if _seen_at == Vector3.INF:
		# (Not over your own shoulder: you would be all there is to see.)
		var at := _future_spot()
		var way := ((player.global_position - at) * Vector3(1, 0, 1)).normalized()
		var most := -INF
		for turn: float in [0.6, -0.6, 0.85, -0.85, 1.1, -1.1]:
			var p := at + way.rotated(Vector3.UP, turn) * 5.0
			var room := minf(1.6, flat(p, player.global_position)) - 0.2 * absf(turn)
			for q in posts:
				room = minf(room, 2.0 * Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(p.x, p.z), Vector2(at.x, at.z)).distance_to(Vector2(q.x, q.z)))
			if room > most:
				most = room
				_seen_at = on_ground(p) + Vector3(0, 1.6, 0)
	return _seen_at


var _seen_at := Vector3.INF


func _bell() -> void:
	scene_cue(&"ip_bell", -3.0)
	jolt(0.1)


func start_play() -> void:
	# (Of the show; in your turn it was a hole in the paving: 2026-12-31.)
	if scorch != null:
		scorch.visible = false
	_dull()
	_new_rec()
	pony_to(on_ground(c + dir * 1.9 - right * 1.3), 6.0)
	_go()
	LookHere.at(self, c)


func _go() -> void:
	st = &"go"
	st_t = 0.0
	hold_t = 0.0
	_new_rec()
	_rewind_ghosts()


# --- the round ---------------------------------------------------------------------------

func _secs() -> float:
	return (round_secs if stage == 0 else 4.8 if turn_kind == &"three" else 5.4) * (1.25 if eased else 1.0)


func step(delta: float, _dist: float) -> void:
	st_t += delta
	cool = maxf(0.0, cool - delta)
	match st:
		&"go":
			# (The first time round nobody does it, however fast: with most of them done the hand runs away.)
			# (And with yours all done, the wait for the other you is a short one.)
			loop_t += delta * (2.6 if _only_theirs() else 1.0)
			if stage == 0 and loops == 0 and (rec.ev as Array).size() >= _most():
				_rush += delta * _secs() * 1.6
			_keep(delta)
			_ghosts_on()
			if st != &"go":
				return
			var k := (loop_t + _rush) / _secs()
			_hand(k)
			var beat := int(loop_t * (2.0 if k < 0.6 else 4.0 if k < 0.85 else 8.0))
			if beat != _tick:
				_tick = beat
				sound(&"reel_tick", c)
			for g in glasses:
				if g.on:
					g.left = clampf(1.0 - k, 0.03, 1.0)
					_sand(g)
				elif stage == 0:
					(g.cue as Decal).scale = Vector3.ONE * (1.0 + 0.1 * sin(t * 5.0))
			if stage == 0:
				if glasses.all(func(g: Dictionary) -> bool: return g.on):
					_all_on()
					return
			else:
				_pads(delta)
				if st != &"go":
					return
			if k >= 1.0:
				_time()
		&"back":
			_wind_back(delta)
		&"change":
			if st_t > 1.7:
				_go()
		&"done":
			_fireworks()


func _log(what: String) -> void:
	if OS.has_environment("GAME_LOG"):
		print("JUDGE %.1f stage %d loop %d at %.1f %s, ghosts %d, misses %d" % [play_t, stage, loops, loop_t, what, ghosts.size(), misses])


## Out of time.
func _time() -> void:
	_log("bell")
	loops += 1
	_rush = 0.0
	_bell()
	if ghosts.filter(func(g: Dictionary) -> bool: return not g.gone).size() >= MOST:
		# It cannot hold another one of you.
		say("Too many of you!")
		_no_ghosts()
		scene_cue(&"bonk", -4.0)
		puff(c + Vector3(0, 2.6, 0), 2.2, Color(0.4, 0.36, 0.42, 0.9))
		fail()
	else:
		_one_more()
		if loops == 1:
			say("Time's UP! Once more!")
	_to_back()


func _to_back() -> void:
	st = &"back"
	st_t = 0.0
	_from = player.global_position
	_boom = 0.5
	scene_cue(&"spin_swish", -3.0, 0.7)
	_dull()
	for g in ghosts:
		(g.body as Node3D).visible = false


## Everything runs backwards, you too: round the machine to where you began.
func _wind_back(_delta: float) -> void:
	var k := clampf(st_t / BACK_SECS, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	_hand(1.0 - e)
	var a := (_from - c) * Vector3(1, 0, 1)
	var b := (_start - c) * Vector3(1, 0, 1)
	var way := atan2(a.x, a.z)
	way += angle_difference(way, atan2(b.x, b.z)) * e
	var r := maxf(lerpf(a.length(), b.length(), e), 1.5)
	var at := on_ground(c + Vector3(sin(way), 0, cos(way)) * r)
	ride(at)
	if int(st_t * 16.0) != int((st_t - _delta) * 16.0):
		glint(at + Vector3(0, 1.0, 0), PAST)
	if k >= 1.0:
		ride_end()
		_start = at
		_go()
		if not _met and not ghosts.is_empty():
			_met = true
			pony_act(&"look")
			show_mood(&"gasp", 1.5)
			say("Ooh! There's you! Before!")


func ride_lost() -> void:
	super()
	if st == &"back":
		_go()


func can_act() -> bool:
	return phase == &"play" and st == &"go" and stage == 0 and cool <= 0.0 and _rush <= 0.0 and _near() >= 0


func _near() -> int:
	var best := -1
	for i in posts.size():
		if not glasses[i].on and flat(player.global_position, posts[i]) < REACH \
				and (best < 0 or flat(player.global_position, posts[i]) < flat(player.global_position, posts[best])):
			best = i
	return best


func act() -> void:
	var i := _near()
	if i < 0:
		return
	cool = 0.15
	(rec.ev as Array).append([loop_t, i])
	_log("turn %d" % i)
	_turn(i, true)


# --- the clocks to stand on ----------------------------------------------------------------

## So many of them you get done alone.
func _most() -> int:
	return ceili(glasses.size() * 0.6)


var _rush := 0.0


func _all_on() -> void:
	st = &"change"
	st_t = 0.0
	stage = 1
	loops = 0
	_no_ghosts()
	_boom = 0.8
	scene_cue(&"fanfare", -6.0)
	pony_act(&"hop")
	show_mood(&"grin", 2.0)
	say("Three of you! At ONCE!" if turn_kind == &"three" else "Now BOTH! At ONCE!")
	var many := 3 if turn_kind == &"three" else 2
	for i in many:
		var way := right.rotated(Vector3.UP, TAU * i / many)
		var at := on_ground(c + way * 3.0)
		var m := model(&"dw_pad", at - Vector3(0, 0.4, 0), 1.0)
		m.create_tween().tween_property(m, "global_position:y", at.y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		puff(at, 1.6, Color(0.85, 0.8, 0.7, 0.7))
		var plate := m.find_child("Plate*", true, false) as Node3D
		tint(plate, SAND, 0.3)
		var rose := model(&"dw_rose", c + Vector3(0, 3.1, 0) + way * 0.55, 0.01)
		tint(rose, [Color(1.0, 0.35, 0.6), Color(0.35, 0.8, 1.0), Color(1.0, 0.8, 0.25)][i], 1.2)
		rose.visible = false
		pads.append({"at": at, "plate": plate, "down": false, "rose": rose, "cue": ground_cue(at, SAND, 1.35, 1.3)})
	pony_to(on_ground(c + dir * 1.9), 6.0)


func _on_pad(at: Vector3, p: Vector3) -> bool:
	return flat(at, p) < 1.05


func _pads(delta: float) -> void:
	var all := true
	for p in pads:
		var down := _on_pad(player.global_position, p.at)
		for g in ghosts:
			down = down or not g.gone and _on_pad((g.body as Node3D).global_position, p.at)
		if down != bool(p.down):
			p.down = down
			tint(p.plate, Color(0.45, 1.0, 0.5) if down else SAND, 0.9 if down else 0.3)
			(p.cue as Decal).visible = not down
			if down:
				_open(p.rose, 1.3)
				sound(&"reel_stop", p.at)
			else:
				_shut(p.rose)
		(p.plate as Node3D).position.y = move_toward((p.plate as Node3D).position.y, -0.06 if down else 0.0, delta * 0.6)
		(p.cue as Decal).scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 6.0))
		all = all and down
	hold_t = hold_t + delta if all else 0.0
	lever.rotation.x = lerpf(lever.rotation.x, 0.9 if all else 0.0, 1.0 - exp(-delta * 9.0))
	if hold_t > 0.6:
		st = &"done"
		st_t = 0.0
		_demo = 20
		_boom = 1.0
	elif loops >= 1 and loop_t < 0.05 and ghosts.all(func(g: Dictionary) -> bool: return g.gone or not _stays(g)):
		say("Stand on one. And STAY!")


## Was that you still on a clock when the bell went?
func _stays(g: Dictionary) -> bool:
	var xs: Array = g.rec.x
	return pads.any(func(p: Dictionary) -> bool: return _on_pad((xs[xs.size() - 1] as Transform3D).origin, p.at))


# --- flameless fireworks -------------------------------------------------------------------

func _fireworks() -> void:
	if _demo == 20:
		_demo = 21
		say("FLAMELESS! FIREWORKS!")
		pony_act(&"rear")
		show_mood(&"laugh", 2.4)
		jolt(0.3)
		scene_cue(&"party_pop", -2.0)
	# One after another out of the jar, and open.
	var n := int(st_t / 0.11)
	if n > _hue and _hue < 18:
		_hue += 1
		var a := _hue * 2.4
		var from := jar.global_position + Vector3(0, 0.6, 0)
		var to := c + Vector3(sin(a) * (1.2 + 0.16 * _hue), 4.0 + 1.5 * absf(sin(_hue * 1.7)), cos(a) * (1.2 + 0.16 * _hue))
		var r := model(&"dw_rose", from, 0.15)
		var col := Color.from_hsv(fmod(_hue * 0.13, 1.0), 0.7, 1.0)
		tint(r, col, 1.6)
		var tw := r.create_tween()
		tw.tween_property(r, "global_position", to, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(r, "rotation", Vector3(0.5 * sin(a), 5.0, 0.5 * cos(a)), 2.6)
		tw.parallel().tween_property(r, "scale", Vector3.ONE * 3.0, 0.45).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_callback(burst.bind(to, col, 6, 0.03)).set_delay(0.35)
		tw.tween_property(r, "global_position:y", to.y - 1.6, 1.6).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(r, "scale", Vector3.ONE * 0.02, 1.0).set_delay(0.6)
		tw.tween_callback(r.queue_free)
		if _hue % 3 == 0:
			sound(&"boom_launch", from)
	# And back you come, to stop yourself.
	if _demo == 21 and st_t > 1.5:
		_demo = 22
		_arrive(_late_spot())
	elif _demo == 22 and st_t > 2.25:
		_demo = 23
		if player.has_method("face"):
			var to := future.global_position - player.global_position
			player.call("face", atan2(-to.x, -to.z))
		BarkScript.game_line(future, "DON'T-- oh. You did it.", 1.5)
	elif _demo == 23 and st_t > 3.7:
		_demo = 24
		_leave()
	elif _demo == 24 and st_t > 4.1:
		win()


func _late_spot() -> Vector3:
	var to := (player.global_position - c) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.3 else dir
	return on_ground(player.global_position + to.rotated(Vector3.UP, 1.5) * 2.3)


func play_shot() -> Array:
	if st == &"done" and st_t > 0.1:
		if st_t < 1.45:
			return [on_ground(c + dir * 7.4) + Vector3(0, 1.4, 0), c + Vector3(0, 3.3, 0)]
		if _late_from == Vector3.INF:
			_late_from = _between()
		return [_late_from, _late_mid]
	return []


var _late_from := Vector3.INF
var _late_mid := Vector3.ZERO


## Where the two of you are seen from side by side, no glass and no machine before you.
func _between() -> Vector3:
	var a := _late_spot()
	var you := player.global_position
	_late_mid = you.lerp(a, 0.5) + Vector3(0, 1.4, 0)
	var off := ((a - you) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
	var best := _late_mid + off * 3.6 + Vector3(0, 0.5, 0)
	var most := -INF
	for turn: float in [0.0, PI, 0.3, -0.3, 0.6, PI - 0.3, PI + 0.3, -0.6, PI - 0.6, PI + 0.6]:
		var at := _late_mid + off.rotated(Vector3.UP, turn) * 4.0 + Vector3(0, 0.5, 0)
		var room := minf(flat(at, c) - 1.3, 1.0)
		for q in posts + [c]:
			# (To each of you, not to between you: a glass stood before you for all of it.)
			for to: Vector3 in [you, a]:
				var s := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(at.x, at.z), Vector2(to.x, to.z))
				room = minf(room, s.distance_to(Vector2(q.x, q.z)) - (0.9 if q == c else 0.5))
		if not clear_view(at, _late_mid):
			room -= 2.0
		# (The side the eyepatch is on.)
		if absf(turn) < 1.0:
			room += 0.7
		if room > most + 0.05:
			most = room
			best = at
	return best


func reset_round() -> void:
	if riding:
		ride_end()


func make_easier() -> void:
	pass


func act_word() -> String:
	return "Turn it"


func count() -> String:
	if stage > 0 or st == &"done" or phase != &"play":
		return ""
	return "%d/%d" % [glasses.filter(func(g: Dictionary) -> bool: return g.on).size(), glasses.size()]


func task() -> String:
	if st == &"done":
		return "Watch the fireworks"
	if stage > 0:
		return "Stand on a glowing clock" if loops == 0 else "Stand on the other clock"
	return "Turn every hourglass with E" if loops == 0 or phase == &"show" else "Turn the other hourglasses: E"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	if st != &"go":
		return {"to": Vector3.INF, "still": true}
	var you := player.global_position
	if stage == 0:
		# Those no other you will see to.
		var theirs := {}
		for g in ghosts:
			if not g.gone:
				for e: Array in g.rec.ev:
					theirs[int(e[1])] = true
		var best := -1
		for i in posts.size():
			if not glasses[i].on and (want_win and not theirs.has(i) or not want_win and theirs.has(i)) \
					and (best < 0 or flat(you, posts[i]) < flat(you, posts[best])):
				best = i
		if best < 0:
			return {"to": Vector3.INF, "still": true}
		var way := (you - posts[best]) * Vector3(1, 0, 1)
		return {"to": posts[best] + way.normalized() * 1.1, "act": flat(you, posts[best]) < REACH - 0.2}
	for p in pads:
		var taken := false
		for g in ghosts:
			var xs: Array = g.rec.x
			taken = taken or not g.gone and _on_pad((xs[xs.size() - 1] as Transform3D).origin, p.at)
		if not taken:
			return {"to": p.at if want_win else c + dir * 5.0} if flat(you, p.at) > 0.5 else {"to": Vector3.INF, "still": true}
	return {"to": Vector3.INF, "still": true}


func can_ask() -> bool:
	return super() and st == &"go" and ghosts.is_empty()


func _exit_tree() -> void:
	super()
	_bodies.clear()
