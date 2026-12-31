extends RefCounted
## TUMBLE IN THE PONY GAMES (owner, 2026-12-20: "We should integrate tumble into some of the
## mini games somehow if she's there"; docs/DECISIONS.md). She is a helper, never a player:
## - when a pony's show starts, she trots to the edge of the game to watch it ("Ooh, watch!") and STAYS
##   there (owner, 2026-12-24: "Tumble gets in the way for games too": she took a place in front of you
##   each time you moved, stood on what she hinted at, and ran the races);
## - in a hunt game (the game answers hint_point()), if you have not found it after HINT_AFTER
##   seconds she turns to it and calls: a hint shown, not told;
## - you never bump into her;
## - a win gets her cheer; after the game she follows you again.
## Only when she is with you (ranch.tumble_with_you()); otherwise nothing at all happens.

const FollowScript := preload("res://actors/npc/companion_follow.gd")
const OWN_WAY := &"own_way"
const HINT_AFTER := 10.0
const HINT_AGAIN := 14.0
## How far past the edge of the game she watches from, and how far round from where you stand (radians):
## beside the picture, never between you and the pony nor behind you in the lens.
const WATCH_OUT := 2.5
const WATCH_ROUND := 1.35

var game: Object
var tumble: Node3D = null
var _hint_wait := HINT_AFTER
var _hinted := Vector3.INF
var _watching := false


static func make(g: Object) -> Object:
	var h = load("res://char_games/tumble_helper.gd").new()
	h.game = g
	h.tumble = h._find()
	return h if h.tumble != null else null


func _find() -> Node3D:
	var p: Node3D = game.get("player")
	if p == null or not p.is_inside_tree():
		return null
	var ranch := p.get_tree().current_scene
	if ranch == null or not ranch.has_method("tumble_with_you") or not bool(ranch.call("tumble_with_you")):
		return null
	var people: Object = ranch.get("people")
	return people.call("npc", &"tumble") if people != null else null


func _ok() -> bool:
	# (OWN_WAY: she has a tag on and somewhere to be. A game took her in hand on her way up and she never got
	# there: "Tumble said that she was going up, but nothing happened", owner 2026-12-24.)
	return tumble != null and is_instance_valid(tumble) and tumble.is_inside_tree() and not tumble.has_meta(OWN_WAY)


func _bark(text: String) -> void:
	if _ok():
		(load("res://ui/bark.gd")).game_line(tumble, text)


## The pony's show just started.
func show_started() -> void:
	if not _ok() or _watching:
		return
	_watching = true
	var player: Node3D = game.get("player")
	var pony: Node3D = game.get("pony")
	if player == null or pony == null:
		return
	if player is PhysicsBody3D and tumble is PhysicsBody3D:
		(player as PhysicsBody3D).add_collision_exception_with(tumble)
		(tumble as PhysicsBody3D).add_collision_exception_with(player)
	_to_the_edge()
	tumble.call("act", &"happy")
	_bark("Ooh, watch!")


## THE GROUND OF THE GAME IS NOT HERS (systems/watch/rule_tumble.gd; owner 2026-12-31: "never stands in a minigame area"). She
## strolled to her place at 1.1 m/s, straight across the middle of it, and was in it till the game was half over. Now she runs
## out the nearest way and round the rim.
const RUN := 6.0
const EDGE_CLEAR := 0.5
const LOOK_EVERY := 0.4
var _look_t := 0.0
var _hides := 0.0
const GIVES_UP := 1.5
var _pushes := 0.0
var _tries := 0
var _stood := Vector3.INF


## [middle, metres]. (Her show begins a frame before the game is laid out: where it will be is known by then.)
func _ground() -> Array:
	var mid: Vector3 = (game.get("pony") as Node3D).global_position
	var arena: Variant = game.get("_arena_c")
	if arena is Vector3 and arena != Vector3.INF:
		mid = arena
	elif game.get("_look_done") == true:
		mid = game.get("_look_best")
	return [mid, maxf(float(game.call("arena_size")) if game.has_method("arena_size") else 0.0, 4.0)]


func _to_the_edge(turn := 0.0) -> void:
	var on := _ground()
	var mid: Vector3 = on[0]
	var far: float = float(on[1]) + WATCH_OUT
	var to := _place((game.get("player") as Node3D).global_position, mid, turn)
	if to == Vector3.INF:
		# (No free place at the rim: where she is, if that is off the ground, else straight out to the first free one.)
		var out := (tumble.global_position - mid) * Vector3(1, 0, 1)
		if out.length() >= float(on[1]) + EDGE_CLEAR:
			tumble.call("set_mode_stand", tumble.global_position)
			return
		to = _way_off(mid, out, far)
		if to == Vector3.INF:
			return
	var a := _bearing(tumble.global_position - mid)
	var by := wrapf(_bearing(to - mid) - a, -PI, PI)
	var steps := maxi(1, ceili(absf(by) / 0.5))
	var way: Array[Vector3] = []
	for i in steps:
		# (A tree at that point of the rim: round the outside of it. With the point left out she cut across the middle.)
		for off: float in [0.0, 1.5, -1.2, 3.0]:
			var at: Vector3 = game.call("on_ground", mid + Vector3.RIGHT.rotated(Vector3.UP, a + by * float(i) / steps) * (far + off))
			if _open(at):
				if i > 0 or tumble.global_position.distance_to(at) > 1.0:
					way.append(at)
				break
	way.append(to)
	if tumble.has_method("set_mode_walk_route"):
		tumble.call("set_mode_walk_route", way)
		tumble.set("hurry", RUN)
	else:
		tumble.call("set_mode_walk_to", to)


static func _bearing(off: Vector3) -> float:
	return atan2(-off.z, off.x)


func _open(at: Vector3) -> bool:
	return not game.has_method("is_open") or bool(game.call("is_open", at, 0.8))


## Her place at the edge: on whichever side of you she already is, on open ground if there is some. `turned`: so far on from there.
func _place(me: Vector3, mid: Vector3, turned := 0.0) -> Vector3:
	var far := float(_ground()[1]) + WATCH_OUT
	var out := (me - mid) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.1 else Vector3.BACK
	var way := 1.0 if out.cross(Vector3.UP).dot(tumble.global_position - mid) < 0.0 else -1.0
	for turn: float in [WATCH_ROUND, -WATCH_ROUND, WATCH_ROUND + 0.5, -WATCH_ROUND - 0.5, WATCH_ROUND + 1.0, -WATCH_ROUND - 1.0]:
		var at: Vector3 = game.call("on_ground", mid + out.rotated(Vector3.UP, (turn + turned * signf(turn)) * way) * far)
		if _open(at):
			return at
	return Vector3.INF


## Anywhere outside the ring that is free, the way she is on first.
func _way_off(mid: Vector3, out: Vector3, far: float) -> Vector3:
	var way := out.normalized() if out.length() > 0.1 else Vector3.BACK
	for k in 16:
		for more: float in [0.0, 2.5, 5.0]:
			var at: Vector3 = game.call("on_ground", mid + way.rotated(Vector3.UP, TAU * ceili(k / 2.0) / 16.0 * (1.0 if k % 2 == 0 else -1.0)) * (far + more))
			if _open(at):
				return at
	return Vector3.INF


## Every frame of the SHOW.
func in_show(delta: float) -> void:
	if _ok() and _watching:
		_keep_off(delta)


## Off the ground again if the game has moved onto her, and aside if she hides you from the lens.
func _keep_off(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0 or not tumble.is_inside_tree() or not tumble.has_method("is_walking_to"):
		return
	_look_t = LOOK_EVERY
	var on := _ground()
	var off := (tumble.global_position - (on[0] as Vector3)) * Vector3(1, 0, 1)
	var on_it := off.length() < float(on[1]) + EDGE_CLEAR
	if bool(tumble.call("is_walking_to")):
		# (Up against something: over it, if she is still on the ground of the game. No nearer for GIVES_UP: another place,
		# and with none left she stands where she is. She pushed at a wall by the rim for a whole game, 2026-12-31.)
		var step := tumble.global_position.distance_to(_stood) if _stood != Vector3.INF else INF
		_stood = tumble.global_position
		_pushes = _pushes + LOOK_EVERY if step < 0.15 * LOOK_EVERY else 0.0
		if _pushes < GIVES_UP:
			if on_it and (tumble as CharacterBody3D).velocity.length() < 0.5:
				tumble.call("hop_past")
		else:
			_pushes = 0.0
			_tries += 1
			if _tries < 6:
				_to_the_edge(0.45 * _tries)
			elif not on_it:
				tumble.call("set_mode_stand", tumble.global_position)
		return
	_pushes = 0.0
	if on_it:
		_to_the_edge()
		return
	_tries = 0
	var cam := tumble.get_viewport().get_camera_3d()
	var you: Node3D = game.get("player")
	_hides = _hides + LOOK_EVERY if cam != null and FollowScript.blocks(tumble.global_position, cam.global_position, you.global_position) else 0.0
	if _hides >= 0.8:
		_hides = 0.0
		_to_the_edge(0.6)


## Every frame of PLAY.
func step(delta: float) -> void:
	if not _ok() or bool(game.get("done")):
		return
	if _watching:
		_keep_off(delta)
	if not game.has_method("hint_point"):
		return
	var at: Variant = game.call("hint_point")
	if not (at is Vector3) or at == Vector3.INF:
		_hint_wait = HINT_AFTER
		_hinted = Vector3.INF
		return
	_hint_wait -= delta
	# Never over the pony's own words (Fluttershy's, 2026-12-24).
	if _hint_wait > 0.0 or (load("res://ui/bark.gd") as GDScript).call("speaking", game.get("pony")):
		return
	_hint_wait = HINT_AGAIN
	# From where she stands: a step toward it turns her to it, and she calls.
	var off := ((at as Vector3) - tumble.global_position) * Vector3(1, 0, 1)
	if _hinted == Vector3.INF and off.length() > 2.0:
		tumble.call("set_mode_walk_to", game.call("on_ground", tumble.global_position + off.normalized() * 0.7))
	tumble.call("act", &"happy")
	_bark("Psst! Over there!" if _hinted == Vector3.INF else "There! That one!")
	_hinted = at


## The game ended.
func finished(won: bool) -> void:
	if not _ok():
		return
	tumble.call("act", &"happy" if won else &"neutral")
	_bark("You did it!" if won else "Aww! Next time!")
	var player: Node3D = game.get("player")
	if player != null:
		tumble.get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
			if _ok() and is_instance_valid(player):
				tumble.call("set_mode_follow", player))
