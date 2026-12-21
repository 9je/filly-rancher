extends RefCounted
## TUMBLE IN THE PONY GAMES (owner, 2026-12-20: "We should integrate tumble into some of the
## mini games somehow if she's there"; docs/DECISIONS.md). She is a helper, never a player:
## - when a pony's show starts, she trots up beside you to watch it ("Ooh, watch!");
## - in a hunt game (the game answers hint_point()), if you have not found it after HINT_AFTER
##   seconds she goes and sniffs at it ("Psst! Over here!"): a hint shown, not told;
## - in a race (the game answers race_point()) she runs for the finish too, and loses;
## - a win gets her cheer; after the game she follows you again.
## Only when she is with you (ranch.tumble_with_you()); otherwise nothing at all happens.

const HINT_AFTER := 10.0
const HINT_AGAIN := 14.0
## Where she stands to watch: this far to the side of you, a little toward the pony.
const WATCH_SIDE := 2.2

var game: Object
var tumble: Node3D = null
var _hint_wait := HINT_AFTER
var _hinted := Vector3.INF
var _raced := false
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
	return tumble != null and is_instance_valid(tumble) and tumble.is_inside_tree()


func _bark(text: String) -> void:
	if _ok():
		(load("res://ui/bark.gd")).pop(tumble, text)


## The pony's show just started.
func show_started() -> void:
	if not _ok() or _watching:
		return
	_watching = true
	var player: Node3D = game.get("player")
	var pony: Node3D = game.get("pony")
	if player == null or pony == null:
		return
	var to := pony.global_position - player.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3.FORWARD
	var side := to.cross(Vector3.UP)
	var spot: Vector3 = game.call("on_ground", player.global_position + side * WATCH_SIDE + to * 0.8)
	tumble.call("set_mode_walk_to", spot)
	tumble.call("act", &"happy")
	_bark("Ooh, watch!")


## Every frame of PLAY.
func step(delta: float) -> void:
	if not _ok() or bool(game.get("done")):
		return
	var race: Variant = game.call("race_point") if game.has_method("race_point") else Vector3.INF
	if race is Vector3 and race != Vector3.INF and not _raced and bool(game.get("running")):
		_raced = true
		tumble.call("set_mode_walk_to", race)
		_bark("Race ya!")
		return
	if not game.has_method("hint_point"):
		return
	var at: Variant = game.call("hint_point")
	if not (at is Vector3) or at == Vector3.INF:
		_hint_wait = HINT_AFTER
		_hinted = Vector3.INF
		return
	_hint_wait -= delta
	if _hint_wait > 0.0:
		return
	_hint_wait = HINT_AGAIN
	var player: Node3D = game.get("player")
	var from: Vector3 = player.global_position if player != null else tumble.global_position
	var off := Vector3(at.x - from.x, 0.0, at.z - from.z)
	# Just short of it, on your side, so she points at it rather than stands on it.
	var stand: Vector3 = at - off.normalized() * 1.1 if off.length() > 1.2 else at
	tumble.call("set_mode_walk_to", game.call("on_ground", stand))
	tumble.call("act", &"happy")
	_bark("Psst! Over here!" if _hinted == Vector3.INF else "Sniff sniff... here!")
	_hinted = at


## The game ended.
func finished(won: bool) -> void:
	if not _ok():
		return
	tumble.call("act", &"happy" if won else &"neutral")
	_bark("You did it!" if won else "Aww! Next time!")
	var player: Node3D = game.get("player")
	if player != null:
		tumble.get_tree().create_timer(1.6).timeout.connect(func() -> void:
			if _ok() and is_instance_valid(player):
				tumble.call("set_mode_follow", player))
