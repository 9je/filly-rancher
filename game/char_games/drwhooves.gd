extends "res://char_games/char_game.gd"
## DOCTOR WHOOVES: hourglasses (his mark), and never enough time. One hourglass at a time
## glows and starts to drain; run to it and press E to flip it before the sand runs out. Then
## the next one starts, further off. Run out and it just refills and starts again (soft miss).
## Three hourglasses.
## SHOW: his own hourglass starts draining, he dashes over and flips it with sand to spare.

const NEED := 3
const SAND := Color(1.0, 0.8, 0.35)

var posts: Array[Vector3] = []
var glasses: Array[Node3D] = []
var tops: Array[Node3D] = []
var bots: Array[Node3D] = []
var ring: Node3D
var active := -1
var left := 0.0
var full := 1.0
var slack := 1.0
var got := 0
var cool := 0.0
var _shown := 0


var _set_up := false


func begin() -> void:
	pass


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 6.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	var toward := player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	# Round one open middle, so every dash is a clear run (N40: they stood behind houses and up
	# the hill). His own is the nearest to him.
	var mid := arena(8.0)
	var plan := [[4.5, -5.5], [-6.0, -1.5], [5.5, 2.5], [-4.0, 6.5]]
	for p in plan:
		var at := open_spot(mid + across * p[0] + toward * p[1], 0.9, 6.0, posts, 3.0)
		posts.append(at)
		model(&"pedestal", at)
		_hourglass(at + Vector3(0, 1.0, 0))
	ring = marker(posts[0], Color(1.0, 0.85, 0.3))
	_start(0)


func demo(delta: float, st: float) -> void:
	_drain(delta)
	if _shown == 0 and st >= 0.6:
		_shown = 1
		say("Allons-y!")
		pony_to(posts[0] - (posts[0] - pony.global_position).normalized() * 0.8, 4.5)
	elif _shown == 1 and not pony.call("is_dashing") and st > 1.2:
		_shown = 2
		pony_face(posts[0])
		pony_act(&"rear")
		_flip(0)
		active = -1
		ring.visible = false


func start_play() -> void:
	_start(1)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	if active < 0:
		return
	_drain(delta)
	if left <= 0.0:
		sound(&"ui_back", posts[active])
		pony_act(&"sad")
		fail()


func can_act() -> bool:
	if not _set_up:
		return false
	return cool <= 0.0 and active >= 0 and flat(player.global_position, posts[active]) < 1.3


func act() -> void:
	cool = 0.4
	var i := active
	_flip(i)
	got += 1
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	if got >= NEED:
		active = -1
		win()
		return
	pony_act(&"hop")
	_start(i + 1)


func reset_round() -> void:
	# The same glass refills and starts again.
	if active >= 0:
		_start(active)


func make_easier() -> void:
	slack = 1.7
	if active >= 0:
		left *= 1.7
		full *= 1.7


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play" or active < 0 or not want_win:
		return {"to": player.global_position}
	var at := posts[active]
	var there := flat(player.global_position, at) < 1.0
	return {"to": at, "act": there and Engine.get_process_frames() % 2 == 0}


# --- pieces ---------------------------------------------------------------------------

## Start glass `i` draining: time for a brisk run from where you stand.
func _start(i: int) -> void:
	active = i
	var from: Vector3 = player.global_position if phase == &"play" else pony.global_position
	full = (1.8 + flat(from, posts[i]) / 3.2) * slack
	left = full
	ring.visible = true
	ring.global_position = posts[i] + Vector3(0, 0.05, 0)
	for k in glasses.size():
		_glow(k, k == i)
	_set_sand(i, 1.0)
	sound(&"reel_tick", posts[i])


func _drain(delta: float) -> void:
	if active < 0:
		return
	left -= delta
	_set_sand(active, clampf(left / full, 0.0, 1.0))
	# The ring pulses faster as time runs short.
	var k := clampf(left / full, 0.0, 1.0)
	var s := 1.0 + 0.12 * sin(t * lerpf(18.0, 5.0, k))
	ring.scale = Vector3(s, 1.0, s)


func _set_sand(i: int, frac: float) -> void:
	var a := maxf(frac, 0.02)
	var b := maxf(1.0 - frac, 0.02)
	tops[i].scale = Vector3(a, a, a)
	bots[i].scale = Vector3(b, b, b)
	tops[i].visible = frac > 0.01
	bots[i].visible = frac < 0.99


func _glow(i: int, on: bool) -> void:
	for m: Node3D in [tops[i], bots[i]]:
		tint(m, SAND, 0.6 if on else 0.0)


## Turn it over: the sand is all back on top, frozen.
func _flip(i: int) -> void:
	var g := glasses[i]
	var tw := g.create_tween()
	tw.tween_property(g, "rotation:z", PI, 0.3)
	tw.tween_callback(func() -> void:
		g.rotation.z = 0.0
		_set_sand(i, 1.0)
		_glow(i, false))
	sound(&"sparkle", posts[i])


func _hourglass(at: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at + Vector3(0, 0.95, 0)
	root.scale = Vector3(1.5, 1.5, 1.5)
	part(&"hourglass", root)
	# The sand: scaled about the neck above, about the floor below.
	var pivot_t := Node3D.new()
	root.add_child(pivot_t)
	pivot_t.position = Vector3(0, 0.02, 0)
	part(&"sand_top", pivot_t)
	var pivot_b := Node3D.new()
	root.add_child(pivot_b)
	pivot_b.position = Vector3(0, -0.52, 0)
	part(&"sand_bottom", pivot_b)
	tint(pivot_t, SAND)
	tint(pivot_b, SAND)
	glasses.append(root)
	tops.append(pivot_t)
	bots.append(pivot_b)
