extends "res://char_games/char_game.gd"
## APPLE BLOOM: her big pink bow blew up onto a branch and she is too little to reach it.
## SHOW: she hops under the branch (not even close), then butts the crate one shove toward it.
## PLAY: E by the crate shoves it a step away from you; get it into the ring under the branch,
## she climbs up and gets her bow. Shove it off into the long grass and it is fetched back
## (a soft miss).

const BOW := Color(0.98, 0.32, 0.5)

var tree := Vector3.INF
var target := Vector3.ZERO
var crate_home := Vector3.ZERO
var crate: Node3D
var bow: Node3D
var ring: Node3D
var snap := 0.8
var shove := 1.1
var cool := 0.0
var _shown := 0
var _tries := 0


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
	show_seconds = 7.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	if world != null and world.has_method("tree_near"):
		# Near enough to see from where you met her (G8: a tree 40 m off took her out of sight).
		tree = world.call("tree_near", her, 16.0)
	if tree == Vector3.INF:
		tree = open_spot(her + Vector3(4, 0, 3), 2.0)
		plant_tree(tree)
	var side := player.global_position - tree
	side.y = 0.0
	side = side.normalized() if side.length() > 0.1 else Vector3(-1, 0, 0)
	var across := side.cross(Vector3.UP)
	target = open_spot(tree + side * 2.4, 0.6, 3.0)
	# A leafy low bough reaching out over the ring, her ribbon bow caught in the leaves at its tip.
	var reach := _flat_dir(target - tree)
	var bough_at := on_ground(tree) + Vector3(0, 2.2, 0)
	model(&"bough", bough_at, 1.0, reach)
	bow = model(&"ribbon_bow", bough_at + reach * 2.78 + Vector3(0, 0.3, 0), 1.0, reach)
	tint(bow, BOW, 0.12)
	ring = marker(target, Color(1.0, 0.85, 0.3))
	# The crate starts off to one side, with a clear shove line to the branch.
	crate_home = _crate_spot(side, across)
	crate = model(&"crate", crate_home + Vector3(0, 0.4, 0), 1.0, side)
	GameProps.no_cues(crate)
	# It is the crate she wants moved: light under it, as well as where it goes (N24: standing in
	# the ring by the tree did nothing, and nothing said "the crate").
	var glow := ground_cue(crate_home, Color(1.0, 0.7, 0.8), 1.1)
	glow.reparent(crate)
	pony_to(target, 4.0)


## Where the crate waits: a clear shove to the branch, and room for you behind it (reel 2026-12-22:
## it was set down against an apple tree, on the very side you push from).
func _crate_spot(side: Vector3, across: Vector3) -> Vector3:
	var first := Vector3.INF
	for far: float in [1.0, 0.8, 0.62]:
		for way: Vector3 in [across * 5.0 + side * 2.5, across * -5.0 + side * 2.5, side * 5.5, across * 5.5, across * -5.5]:
			var at := open_spot(target + way * far, 0.7, 2.0)
			if not open_line(at, target) or flat(at, target) < 2.6:
				continue
			if first == Vector3.INF:
				first = at
			if is_open(at + _away(at) * 1.3, 0.55):
				return at
	return first if first != Vector3.INF else open_spot(target + across * 5.0 + side * 2.5, 0.7)


func demo(_d: float, st: float) -> void:
	if _shown == 0 and st >= 2.0:
		_shown = 1
		pony_face(bow.global_position)
		pony_act(&"hop")
		say("Ah cain't reach it!")
	elif _shown == 1 and st >= 3.0:
		_shown = 2
		pony_act(&"hop")
	elif _shown == 2 and st >= 4.0:
		_shown = 3
		pony_act(&"sad")
		# She goes round behind the crate...
		pony_to(crate.global_position + _away(crate.global_position) * 1.1, 4.5)
	elif _shown == 3 and st >= 5.6:
		_shown = 4
		# ...and butts it one step toward the branch.
		pony_face(target)
		_slide(_flat_dir(crate.global_position - pony.global_position))


func start_play() -> void:
	if pony != null:
		pony_to(target + (tree - target).normalized().rotated(Vector3.UP, 1.2) * 2.0, 3.0)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if pony != null and not pony.call("is_dashing"):
		pony_face(crate.global_position)
	if done:
		return
	make_way()
	var c := on_ground(crate.global_position)
	if flat(c, target) < snap and cool <= 0.0:
		_climb()
	elif flat(c, target) > 9.0 and cool <= 0.0:
		pony_act(&"shake")
		fail()


func can_act() -> bool:
	if not _set_up:
		return false
	return cool <= 0.0 and player != null and flat(player.global_position, crate.global_position) < 1.7


func act() -> void:
	_slide(_flat_dir(crate.global_position - player.global_position))


func reset_round() -> void:
	crate.global_position = crate_home + Vector3(0, 0.4, 0)
	cool = 0.3


func make_easier() -> void:
	snap = 1.5
	shove = 1.6
	ring.scale = Vector3(1.5, 1.0, 1.5)


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	var c := crate.global_position
	var aim := target if want_win else c + (c - target)
	# As a player lines it up: roughly, up to 30 degrees out, not to the hair.
	var off := sin(c.x * 12.9 + c.z * 78.2) * 0.52 if want_win else 0.0
	var behind := on_ground(c - _flat_dir(aim - c).rotated(Vector3.UP, off) * 1.15)
	var there := flat(player.global_position, behind) < 0.35
	return {"to": behind, "act": there and cool <= 0.0 and phase == &"play" and Engine.get_process_frames() % 2 == 0}


# --- pieces ---------------------------------------------------------------------------

func _flat_dir(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## The way from the target out past `p` (where to stand to push `p` toward the target).
func _away(p: Vector3) -> Vector3:
	return _flat_dir(p - target)


## A SHOVE THAT MEANS WHAT YOU MEANT (playtest 2026-12-21 N44, "apple bloom impossible???"):
## every shove was the same 1.1 m dead away from you, so near the ring the crate hopped over it
## and back for good. Pushed roughly at the ring (within AIM_HELP) it turns toward it, and it
## never slides past. Pushed any other way it goes where you pushed it.
const AIM_HELP := 0.7


func _slide(dir: Vector3) -> void:
	cool = 0.35
	var from := crate.global_position
	var way := target - from
	way.y = 0.0
	var step_m := shove
	if way.length() > 0.05 and dir.angle_to(way.normalized()) < AIM_HELP:
		dir = dir.slerp(way.normalized(), 0.75).normalized()
		step_m = minf(shove, way.length())
	var to := from + dir * step_m
	to.y = ground(to.x, to.z) + 0.4
	var tw := crate.create_tween()
	tw.tween_property(crate, "global_position", to, 0.25).set_ease(Tween.EASE_OUT)
	sound(&"hoof_wood", crate.global_position)


## The crate is under the branch: she bounds up, knocks the bow loose, it lands in her mane.
func _climb() -> void:
	crate.global_position = target + Vector3(0, 0.4, 0)
	var head := target + Vector3(0, 1.3, 0)
	if pony != null:
		head = pony.global_position + Vector3(0, 1.25, 0)
	var tw := bow.create_tween()
	tw.tween_property(bow, "global_position", target + Vector3(0, 1.3, 0), 0.3)
	tw.tween_property(bow, "global_position", head, 0.4)
	sound(&"sparkle", target)
	say("Cutie Mark Crusaders, YAY!")
	win()
