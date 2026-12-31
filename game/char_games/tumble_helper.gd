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
	tumble.call("set_mode_walk_to", _place(player.global_position, pony.global_position))
	tumble.call("act", &"happy")
	_bark("Ooh, watch!")


## Her place at the edge: on whichever side of you she already is, on open ground if there is some.
func _place(me: Vector3, star: Vector3) -> Vector3:
	var mid := star
	var arena: Variant = game.get("_arena_c")
	if arena is Vector3 and arena != Vector3.INF:
		mid = arena
	var far := maxf(float(game.call("arena_size")) if game.has_method("arena_size") else 0.0, 4.0) + WATCH_OUT
	var out := (me - mid) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.1 else Vector3.BACK
	var way := 1.0 if out.cross(Vector3.UP).dot(tumble.global_position - mid) < 0.0 else -1.0
	var first := Vector3.INF
	for turn: float in [WATCH_ROUND, -WATCH_ROUND, WATCH_ROUND + 0.5, -WATCH_ROUND - 0.5]:
		var at: Vector3 = game.call("on_ground", mid + out.rotated(Vector3.UP, turn * way) * far)
		if first == Vector3.INF:
			first = at
		if not game.has_method("is_open") or bool(game.call("is_open", at, 0.8)):
			return at
	return first


## Every frame of PLAY.
func step(delta: float) -> void:
	if not _ok() or bool(game.get("done")):
		return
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
		player.create_tween().tween_callback(func() -> void:
			if _ok() and is_instance_valid(player):
				tumble.call("set_mode_follow", player)).set_delay(1.6)
