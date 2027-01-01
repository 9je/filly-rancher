extends RefCounted
## HOW A COMPANION KEEPS UP WITH YOU (Tumble). Rewritten for playtest 2026-12-21: N17 "they
## dodge and move so much it's impossible" to talk to her, N38 "a teleporting mess".
##
## Her old spot was worked out from the CAMERA: turn to look at her and she counted as in the
## shot and darted out of it, so she could not be faced, let alone talked to. And she ran at
## 4.4 m/s behind a player who hops at 10, so she always fell behind and was set down again
## beside him in plain view.
##
## NOW SHE STANDS STILL UNTIL YOU LEAVE. Settled, she keeps her spot until you are START away,
## or she is right between the lens and you. Then she runs along YOUR OWN PATH (breadcrumbs),
## so a corner or a gate is walked round, at your speed and a bit, and settles beside you.
## Something in her way: she jumps it (leap_to()). Hopelessly far and off screen: she is set
## down on your path still off screen and gallops in; never in view.

const START := 5.0
const START_SLOW := 3.6
const SIDE := 2.1
const ARRIVE := 0.5
const CRUMB := 0.6
const CRUMBS_MAX := 200
const REACH := 1.7
const TOP := 13.0
const STALL_SECONDS := 0.7
const FAR := 32.0

var settled := true
var trail := PackedVector3Array()
var _side := 1.0
var _best := INF
var _stalled := 0.0


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func mark(at: Vector3) -> void:
	if trail.is_empty() or flat(at - trail[-1]).length() > CRUMB:
		# A jump cut (a door, a scene): the old path no longer joins up.
		if not trail.is_empty() and flat(at - trail[-1]).length() > 12.0:
			trail.clear()
		trail.append(at)
		if trail.size() > CRUMBS_MAX:
			trail = trail.slice(trail.size() - CRUMBS_MAX)


## HE IS IN THE AIR (tumble_chase.gd, 2026-12-22): a hopping player touches the ground every 6 m,
## and with a crumb only there she cut from one to the next but one, straight through the houses
## he had gone round, and stuck. His way through the air is kept too, and laid on the ground
## between take-off and landing once he is down.
var _air := PackedVector3Array()


func mark_air(at: Vector3) -> void:
	if _air.is_empty() or flat(at - _air[-1]).length() > CRUMB:
		_air.append(at)
		if _air.size() > 60:
			_air.clear()


func land(at: Vector3) -> void:
	if not _air.is_empty() and not trail.is_empty() and flat(_air[0] - trail[-1]).length() < 4.0:
		var from := trail[-1].y
		for i in _air.size():
			mark(Vector3(_air[i].x, lerpf(from, at.y, float(i + 1) / (_air.size() + 1)), _air[i].z))
	_air.clear()
	mark(at)


## Where she makes for from `me`, following a player at `at` moving at `vel`. INF: stay put.
func aim(me: Vector3, at: Vector3, vel: Vector3) -> Vector3:
	var gap := flat(at - me).length()
	var going := flat(vel).length()
	if settled:
		if gap < (START if going > 1.0 else START + 2.0):
			return Vector3.INF
		settled = false
		_best = INF
		_stalled = 0.0
	if gap > START:
		return next_crumb(me, at)
	# Close: beside him, on the side she is already on, a touch back from where he is going.
	var fwd := flat(vel).normalized() if going > 0.6 else flat(at - me).normalized()
	var side := fwd.cross(Vector3.UP)
	var lean := side.dot(flat(me - at))
	if absf(lean) > 0.4:
		_side = signf(lean)
	var spot := at + side * SIDE * _side - fwd * 0.7
	if going <= 0.6:
		# He has stopped: anywhere near is home.
		if gap < START_SLOW:
			settled = true
			return Vector3.INF
		return at
	return spot


## The next breadcrumb: two past the newest one within REACH of her (a loop he walked is cut
## short), else the nearest; with none, straight at him.
func next_crumb(me: Vector3, at: Vector3) -> Vector3:
	var near := -1
	var near_d := INF
	for i in range(trail.size() - 1, -1, -1):
		var d := flat(trail[i] - me).length()
		if d <= REACH:
			return trail[i + 2] if i + 2 < trail.size() else at
		if d < near_d:
			near_d = d
			near = i
	# Nearer to him than to any of his path: straight there.
	return trail[near] if near >= 0 and near_d < flat(at - me).length() else at


## His speed and a bit more the further back she is, up to TOP.
static func pace(gap: float, going: float) -> float:
	return clampf(maxf(going, 1.6) + (gap - SIDE) * 0.9, 1.4, TOP)


## True when she has made no ground for STALL_SECONDS (a fence, a kerb): time to jump it.
func stalled(gap_to_aim: float, moved: float, wanted: float, delta: float) -> bool:
	if settled or gap_to_aim < 0.8 or wanted < 0.5:
		_stalled = 0.0
		return false
	_stalled = _stalled + delta if moved < wanted * 0.25 else maxf(0.0, _stalled - delta * 2.0)
	if _stalled < STALL_SECONDS:
		return false
	_stalled = 0.0
	return true


## Never lands nearer to him than this.
const LAND_OFF := 2.0


## Where her jump lands: the first breadcrumb 3 to 9 m on along his path that is `clear`, or
## short of him when that is as near; INF with nowhere to land. (Never ON him: it was, 2026-12-31.)
func leap_to(me: Vector3, at: Vector3, clear: Callable) -> Vector3:
	var from := 0
	var near_d := INF
	for i in trail.size():
		var d := flat(trail[i] - me).length()
		if d <= near_d:
			near_d = d
			from = i
	for i in range(from, trail.size()):
		var d := flat(trail[i] - me).length()
		if d > 9.0:
			break
		if d >= 3.0 and flat(trail[i] - at).length() >= LAND_OFF and bool(clear.call(trail[i])):
			return trail[i]
	if flat(at - me).length() > 14.0:
		return Vector3.INF
	var back := flat(me - at).normalized() if flat(me - at).length() > 0.1 else Vector3.BACK
	for turn: float in [0.0, 0.8, -0.8, 1.5, -1.5]:
		var by := at + back.rotated(Vector3.UP, turn) * LAND_OFF
		if flat(by - me).length() > 1.0 and bool(clear.call(by)):
			return by
	return Vector3.INF


## A breadcrumb to be set down on when she is lost: the newest one between 12 and 26 m from
## him that `seen` says is off screen; INF if every one shows.
func rejoin(at: Vector3, seen: Callable) -> Vector3:
	for i in range(trail.size() - 1, -1, -1):
		var d := flat(trail[i] - at).length()
		if d >= 12.0 and d <= 26.0 and not bool(seen.call(trail[i])):
			return trail[i]
	return Vector3.INF


## Is `me` in the way: close to the line from the lens to the player, and between them?
static func blocks(me: Vector3, lens: Vector3, at: Vector3) -> bool:
	var line := flat(at - lens)
	var len2 := line.length_squared()
	if len2 < 0.04:
		return false
	var u := flat(me - lens).dot(line) / len2
	return u > 0.05 and u < 0.85 and flat(lens + line * u - me).length() < 0.8


## The way out of that line, for a step aside.
static func aside(me: Vector3, lens: Vector3, at: Vector3) -> Vector3:
	var side := flat(at - lens).normalized().cross(Vector3.UP)
	return side if side.dot(flat(me - at)) >= 0.0 else -side
