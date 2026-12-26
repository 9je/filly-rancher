extends "res://char_games/char_game.gd"
## DOCTOR WHOOVES: hourglasses (his mark), and never enough time. Four of them stand round the big
## one, and all four are running out at once. Turn a small one over (E) before its last grain
## falls; the big one in the middle only fills while all four are running. Which is lowest? The one
## that shakes. Let one run dry and time stops: some of the big one runs back (soft fail). Fill it.
## (Rewritten 2026-12-22: it was one lit hourglass after another, run to it, press E.)
## SHOW: he turns the first two himself, at a gallop.

const SAND := Color(0.98, 0.78, 0.35)
const LOW := Color(1.0, 0.35, 0.2)
const REACH := 1.6

var c := Vector3.ZERO
var posts: Array[Vector3] = []
## {"root", "top", "bot", "left": 0 to 1, "turn"}
var glasses: Array[Dictionary] = []
var big: Dictionary = {}
var full := 0.0
## Seconds a glass lasts, and seconds to fill the big one.
var life := 10.5
var hold := 17.0
var cool := 0.0
var low := -1
var stopped := 0.0
var cues: Array[Decal] = []
var _tick := 0.0
var _demo := 0
var _set := false


func begin() -> void:
	timeout = 50.0
	show_seconds = 5.2
	life = by_tier(10.5, 9.0, 7.8)
	hold = by_tier(21.0, 24.0, 27.0)


func arena_size() -> float:
	return 7.0


## (Four glasses, and one of them always at your back.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	c = arena(arena_size())
	big = _glass(c, 2.5, 0.35)
	big.left = 1.0
	var a0 := atan2(player.global_position.x - c.x, player.global_position.z - c.z) + PI * 0.25
	for i in 4:
		var a := a0 + TAU * i / 4.0
		var at := open_spot(c + Vector3(sin(a), 0, cos(a)) * 4.7, 0.9, 4.0, posts, 3.6)
		posts.append(at)
		model(&"pedestal", at, 0.8)
		glasses.append(_glass(at, 1.25, 0.8))
		var q := ground_cue(at, SAND, 1.15, 1.2)
		q.visible = false
		cues.append(q)
	for i in 4:
		glasses[i].left = [0.45, 0.62, 0.95, 0.8][i]
		_sand(glasses[i])
	_sand(big)
	pony_to(posts[0].lerp(c, 0.3), 5.0)


func _glass(at: Vector3, size: float, up: float) -> Dictionary:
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
	tint(top, SAND, 0.25)
	tint(bot_n, SAND, 0.25)
	return {"root": root, "top": top, "bot": bot_n, "left": 1.0, "turn": 0.0, "hot": false}


func _sand(g: Dictionary) -> void:
	var a := maxf(float(g.left), 0.02)
	var b := maxf(1.0 - float(g.left), 0.02)
	(g.top as Node3D).scale = Vector3.ONE * a
	(g.bot as Node3D).scale = Vector3.ONE * b
	(g.top as Node3D).visible = g.left > 0.01
	(g.bot as Node3D).visible = g.left < 0.99


## The four, `delta` seconds on. The lowest shakes, and glows red as it goes.
func _run(delta: float) -> void:
	low = 0
	for i in 4:
		var g := glasses[i]
		var r: Node3D = g.root
		if g.turn > 0.0:
			# Going over: it swings past and settles.
			g.turn = maxf(0.0, g.turn - delta / 0.32)
			r.rotation.z = PI * ease(1.0 - float(g.turn), 0.35) if g.turn > 0.0 else 0.0
			if g.turn <= 0.0:
				g.left = 1.0
				_sand(g)
			continue
		# (Quicker as the big one fills: there is never enough time.)
		g.left = maxf(0.0, float(g.left) - delta / life * (1.0 + (0.0 if eased else 0.3 * full)))
		_sand(g)
		var bad := clampf((0.36 - float(g.left)) / 0.3, 0.0, 1.0)
		r.rotation.z = sin(t * 34.0 + i) * 0.13 * bad
		cues[i].visible = bad > 0.0
		cues[i].scale = Vector3.ONE * (1.0 + 0.2 * bad * absf(sin(t * 8.0)))
		if (bad > 0.0) != bool(g.hot):
			g.hot = bad > 0.0
			var col := LOW if g.hot else SAND
			tint(g.top, col, 0.7 if g.hot else 0.25)
			tint(g.bot, col, 0.7 if g.hot else 0.25)
			GroundCueScript.set_color(cues[i], LOW)
		if g.left < glasses[low].left:
			low = i
	# The clock you can hear: quicker as the lowest runs down.
	_tick -= delta
	if _tick <= 0.0:
		_tick = lerpf(0.16, 0.7, clampf(float(glasses[low].left) * 2.0, 0.0, 1.0))
		sound(&"reel_tick", posts[low])


func _turn(i: int) -> void:
	var g := glasses[i]
	g.turn = 1.0
	g.hot = false
	tint(g.top, SAND, 0.25)
	tint(g.bot, SAND, 0.25)
	cues[i].visible = false
	scene_cue(&"spin_swish", -6.0, 1.2)
	sound(&"sparkle", posts[i])
	burst(posts[i] + Vector3(0, 1.7, 0), SAND, 8, 0.06)


func demo(delta: float, st: float) -> void:
	if _demo == 0 and st >= 0.5:
		_demo = 1
		say("Allons-y!")
		pony_to(posts[0], 7.0)
	elif _demo == 1 and (flat(pony.global_position, posts[0]) < 1.4 or st >= 2.0):
		_demo = 2
		pony_act(&"rear")
		_turn(0)
	elif _demo == 2 and st >= 2.7:
		_demo = 3
		pony_to(posts[1], 7.5)
	elif _demo == 3 and (flat(pony.global_position, posts[1]) < 1.4 or st >= 4.4):
		_demo = 4
		pony_act(&"rear")
		_turn(1)
	_run(delta * 0.6)


func demo_focus() -> Vector3:
	return pony.global_position.lerp(c, 0.35) + Vector3(0, 1.2, 0)


func start_play() -> void:
	# The first to run low is in front of you and has a while yet: you hear it, you see it shake, and you go. (It ran dry
	# four seconds in, before anypony knew there were four of them.)
	for i in 4:
		glasses[i].left = maxf(float(glasses[i].left), [0.95, 1.0, 0.8, 0.66][i])
	pony_to(open_spot(c + (posts[0] - c).normalized().rotated(Vector3.UP, 0.8) * 2.3, 0.6, 2.0), 5.0)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	see_past(big.root, 1.1, 1.3, delta)
	stopped = maxf(0.0, stopped - delta)
	if stopped > 0.0:
		return
	_run(delta)
	if not pony.call("is_dashing"):
		pony_face(posts[low])
	for i in 4:
		if glasses[i].left <= 0.0 and glasses[i].turn <= 0.0:
			_dry(i)
			return
	var was := int(full * 4.0)
	full = minf(1.0, full + delta / hold)
	big.left = 1.0 - full
	_sand(big)
	if int(full * 4.0) != was and full < 1.0:
		# A quarter gone: he can hardly stand it.
		burst(c + Vector3(0, 2.2, 0), SAND, 12, 0.05)
		scene_cue(&"okay_sparkle", -4.0, 0.8 + full * 0.5)
		pony_act(&"hop")
		show_mood(&"grin", 1.5)
	if full >= 1.0:
		burst(c + Vector3(0, 2.4, 0), SAND, 18, 0.25)
		say("Brilliant! Just in time!")
		win()


func _dry(i: int) -> void:
	stopped = 0.9
	full = maxf(0.0, full - 0.25)
	jolt(0.25)
	puff(posts[i] + Vector3(0, 1.5, 0), 1.3, Color(1.0, 0.7, 0.4, 0.8))
	pony_act(&"startle")
	if misses < 2:
		say("No no no no no!")
	fail()
	_turn(i)


func can_act() -> bool:
	return cool <= 0.0 and stopped <= 0.0 and _near() >= 0


func _near() -> int:
	for i in posts.size():
		if flat(player.global_position, posts[i]) < REACH and glasses[i].turn <= 0.0 and glasses[i].left < 0.85:
			return i
	return -1


func act() -> void:
	cool = 0.25
	_turn(_near())
	if player.has_method("play_once"):
		player.call("play_once", &"rear")


func reset_round() -> void:
	for g in glasses:
		g.left = maxf(float(g.left), 0.3)


func make_easier() -> void:
	life *= 1.5


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win:
		return {}
	var to := posts[low]
	var way := (player.global_position - to) * Vector3(1, 0, 1)
	return {"to": to + (way.normalized() if way.length() > 0.1 else Vector3.BACK) * 1.1, "act": can_act() and _near() == low}


## He runs once round his own good time.
func ending(s: float, d: float) -> void:
	super(s, d)
	var r: Node3D = big.root
	r.rotation.y += d * 9.0 * maxf(0.0, 1.0 - s)
