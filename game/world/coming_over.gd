extends Node
## SOMEPONY COMES OVER (owner 2026-12-26, Q44: "a bit boring with the spread out ponies"; human_days.gd day 2, 2026-12-27: seven
## and a half minutes without a pony's game, Carrot Top 13 m off the whole way by, and nopony ever closed that gap but you).
## When you have been on your way for a while with nopony's game, the nearest who has one trots to open ground a little ahead of
## you, hops, and sets out her things. Walk up and it is hers as always; walk on and nothing happens: she is never put in your way,
## and no game begins by this. One at a time, each of them once a day.

const AGAIN := preload("res://world/rematch.gd").AGAIN
## On her way over: her game is not set out till she is there (actors/player/encounters.gd).
const COMING := &"coming_over"

## So long without a game, and so long from one who came to the next.
const QUIET := 75.0
## The first of a day sooner: you have only just come out of the door (days 5, 7, 8 and 10, 2026-12-27: 84 to 120 s to the first game).
const MORNING := 35.0
const MORNING_TILL := 150.0
const BETWEEN := 60.0
## After dark too, but fewer: the night has its own small things (owner Q44; day 2, 2026-12-27: 165 s from nightfall on and
## nopony came, with Rarity 34 m off and her game waiting).
const A_NIGHT := 2
## Whom: not one whose game you would walk into anyway, and not from the other end of the valley.
const FROM := 11.0
const WITHIN := 62.0
## NOPONY LEFT ROUND HERE (six days on one save, day 11, 2026-12-30: fourteen in the pens, the five still out 64 to 141 m off, and
## two minutes with nothing). One from farther off set out a while ago: she comes from ground you can not see, this far to your side.
const AFAR := 170.0
const FROM_SIDE: Array[float] = [32.0, 40.0]
const SIDES: Array[float] = [70.0, -70.0, 95.0, -95.0, 125.0, -125.0]
const LATE_AFAR := 3.0
## Where to: this far ahead of you, and as near to that as there is room for her game. The first she can be at before you are
## past it (day 2, 2026-12-27: Aloe Blossom was still on her way when you had gone by).
const AHEAD: Array[float] = [24.0, 36.0, 48.0]
const LATE := 1.5
const REACH := 13.0
## Never nearer to you than this when she stops.
const OFF := 13.0
const SPEED := 6.6
const ASK_EVERY := 1.0
## She turns with you for this long, if where she is going has come to be this far from you.
const TURNS_TILL := 18.0
const ASTRAY := 52.0
const GIVES_UP := 26.0
## You are this far from where she stopped: she never met you, and may come once more.
const MISSED := 32.0

var ranch: Node3D
var player: CharacterBody3D
## Who is on her way now, and who was over today.
var her: Node3D
var had: Array[StringName] = []
var quiet := 0.0
var since := BETWEEN
var _day := -1
var _day_t := 0.0
var _phase := 0
var _tonight := 0
var _ask := 0.0
var _t := 0.0
var _to := Vector3.INF
var _missed: Array[StringName] = []
## What kept them, for a probe.
var why := ""


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "ComingOver"
	ranch = ranch_
	player = player_


func tick(phase: int, day: int) -> void:
	_phase = phase
	if day != _day:
		_day = day
		_day_t = 0.0
		_tonight = 0
		had.clear()
		_missed.clear()


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or _day < 0:
		return
	since += delta
	_day_t += delta
	if her != null:
		_on_her_way(delta)
		return
	if bool(ranch.call("at_a_game")) or bool(ranch.call("mid_story")) or Cinematic.is_playing():
		quiet = 0.0
		return
	quiet += delta
	_ask -= delta
	if _ask > 0.0 or quiet < (MORNING if had.is_empty() and _day_t < MORNING_TILL else QUIET) or since < BETWEEN:
		return
	_ask = ASK_EVERY
	why = "night" if _phase >= 3 and _tonight >= A_NIGHT else "a scene or a talk" if not bool(ranch.call("scene_free")) else "a story's ground" if not bool(ranch.call("room_for_a_game")) \
			else "a full line" if not _room_in_line() else "a menu" if String(ranch.call("blocking_menu")) != "" else "standing" if not player.is_on_floor() or _way().length() < 2.5 else ""
	if why != "":
		return
	var who := wanted()
	for p in who:
		var at := ground_for(p)
		if at != Vector3.INF:
			begin(p, at)
			return
	if who.is_empty():
		# (One of them a second: the looking for ground is not to be felt.)
		who = wanted(true)
		var p: Node3D = null if who.is_empty() else who[Engine.get_physics_frames() / 60 % who.size()]
		var set_out := from_afar(p) if p != null else ([] as Array[Vector3])
		if not set_out.is_empty():
			p.global_position = set_out[0]
			p.set(&"velocity", Vector3.ZERO)
			begin(p, set_out[1])
			return
	why = "nopony within reach" if who.is_empty() else "no ground for %d" % who.size()


## The road is hers (world/passing.gd): she is on her way, or came a moment ago.
const HER_TURN := 15.0
var _came := false


func on_now() -> bool:
	return her != null or _came and since < HER_TURN


## (Nopony comes for nothing: with your line full no game may begin. Day 2, 2026-12-27: that was the whole of the empty stretch.)
func _room_in_line() -> bool:
	var beam: Object = player.call("get_magic_beam")
	return beam == null or bool(beam.call("has_follow_room"))


func _way() -> Vector3:
	return Vector3(player.velocity.x, 0, player.velocity.z)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Who could, the nearest first (three at most: each is asked for ground).
func wanted(afar := false) -> Array[Node3D]:
	var hunt: Variant = ranch.get("hunt")
	if not is_instance_valid(hunt) or not (hunt is Object):
		return []
	var enc: Object = hunt.get("encounters")
	var out: Array[Node3D] = []
	# (And one of yours who is out for another go: her stars come with her, and it is E by her as ever.)
	var all: Array = (hunt.call("winnable") as Array).duplicate()
	var more: Node = ranch.call("rematch") if ranch.has_method("rematch") else null
	var again: Node3D = more.call("waiting") if more != null else null
	if again != null:
		all.append(again)
	for n: Variant in all:
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or not p.has_method("dash_to") or p.has_meta(AGAIN) and p != again or p.has_meta(&"pinned"):
			continue
		var far := _flat(p.global_position, player.global_position)
		if far < (WITHIN if afar else FROM) or far > (AFAR if afar else WITHIN) or afar and _seen(p.global_position) or had.has(StringName(p.call("get_data").id)):
			continue
		if not bool(enc.call("has_char_game", p)) or bool(enc.call("under_way", p)) or bool(enc.call("_fenced_off", p)):
			continue
		out.append(p)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _flat(a.global_position, player.global_position) < _flat(b.global_position, player.global_position))
	return out.slice(0, 3)


## Could you be looking at somepony who stands at `at`? (Whatever is in the way does not count.)
func _seen(at: Vector3) -> bool:
	var lens := player.get_viewport().get_camera_3d()
	if lens == null:
		return (at - player.global_position).dot(_way()) > 0.0
	return lens.is_position_in_frustum(at + Vector3.UP * 0.2) or lens.is_position_in_frustum(at + Vector3.UP * 1.8)


## Straight on, then a little to either side: one way in eight has room for a game straight ahead (afar_probe.gd, 2026-12-30).
func _ahead(way: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for turn: float in [0.0, 0.6, -0.6]:
		for ahead in AHEAD:
			out.append(player.global_position + way.normalized().rotated(Vector3.UP, turn) * ahead)
	return out


## [where she comes from, where she stops]: first the ground ahead of you with room for her game, then footing beside you or
## behind, out of the picture, from which she makes it; [] if there is none.
func from_afar(p: Node3D) -> Array[Vector3]:
	var way := _way() if _way().length() >= 2.5 else -player.global_basis.z * 2.5
	for spot in _ahead(way):
		var at: Vector3 = (ranch.get("spawner") as Object).call("ground_for", p, spot, REACH)
		var yours := _flat(at, player.global_position) if at != Vector3.INF else 0.0
		if yours < OFF or (at - player.global_position).dot(way) < 0.0:
			continue
		for off in FROM_SIDE:
			for turn in SIDES:
				var from: Vector3 = (ranch.get("spawner") as Object).call("footing_near",
						player.global_position + way.normalized().rotated(Vector3.UP, deg_to_rad(turn)) * off, 6.0)
				if from != Vector3.INF and _flat(from, player.global_position) > 26.0 and not _seen(from) \
						and _flat(from, at) / SPEED <= yours / way.length() + LATE_AFAR:
					return [from, at]
	return []


## Open ground ahead of you with room for her game, where she is before you are past; Vector3.INF if there is none.
func ground_for(p: Node3D) -> Vector3:
	var way := _way()
	# (Stood still: in front of you.)
	if way.length() < 2.5:
		way = -player.global_basis.z * 2.5
	for spot in _ahead(way):
		var at: Vector3 = (ranch.get("spawner") as Object).call("ground_for", p, spot, REACH)
		if at == Vector3.INF:
			continue
		var yours := _flat(at, player.global_position)
		var hers := _flat(at, p.global_position)
		# (Not a walk back to where she is, nor behind you.)
		if yours < OFF or hers < 5.0 or (at - player.global_position).dot(way) < 0.0 or hers / SPEED > yours / way.length() + LATE:
			continue
		return at
	return Vector3.INF


func begin(p: Node3D, at: Vector3) -> void:
	var enc: Object = (ranch.get("hunt") as Object).get("encounters")
	her = p
	_t = 0.0
	since = 0.0
	if _phase >= 3:
		_tonight += 1
	had.append(StringName(p.call("get_data").id))
	p.set_meta(COMING, true)
	# (What she had set out where she stood is put away.)
	enc.call("put_away_waving", p)
	_to = at
	_ask = ASK_EVERY
	p.call("dash_to", at, SPEED)


func _on_her_way(delta: float) -> void:
	_t += delta
	if not is_instance_valid(her) or not her.is_inside_tree():
		her = null
		return
	# YOU HAVE TURNED OFF: so does she (day 2, 2026-12-27: five set out in five minutes, to where you had been going, and each
	# stopped 45 to 60 m from you).
	_ask -= delta
	if _ask <= 0.0 and _t < TURNS_TILL:
		_ask = ASK_EVERY
		var off := _to - player.global_position
		if _flat(_to, player.global_position) > ASTRAY or (off.dot(_way()) < 0.0 and _flat(_to, player.global_position) > OFF + 5.0):
			var at := ground_for(her)
			if at != Vector3.INF:
				_to = at
				her.call("dash_to", at, SPEED)
				return
	if bool(her.call("is_dashing")) and _t < GIVES_UP:
		return
	her.remove_meta(COMING)
	if her.has_method("play_action"):
		her.call("play_action", &"hop")
	var id := StringName(her.call("get_data").id)
	since = 0.0
	_came = true
	if _flat(her.global_position, player.global_position) > MISSED and not _missed.has(id):
		_missed.append(id)
		had.erase(id)
		since = BETWEEN * 0.6
		_came = false
	her = null
