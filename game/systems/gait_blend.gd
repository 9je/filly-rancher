class_name GaitBlend
extends RefCounted
## STARTS, STOPS, AND ONE GAIT INTO ANOTHER (FS4.2; redrawn 2026-12-24 with the gaits themselves). One per body, between
## its ground speed and its AnimationPlayer:
##   start   she goes straight into the gait she is asked for, off the leg that pushes, not up through all of them;
##   stop    out of a run she pulls up (`halt`: forelegs braced, haunches down, then square). The player stands within a
##           tenth of a second, and her legs used to run on the spot for half a second after;
##   change  one gait takes over from another in the middle of the same stride, and she drops to a slower one only when
##           it has been wanted for DWELL without a break and by a margin, so a speed on the edge of two is no flicker;
##   turn    faster than LEAN_FROM banks her into it, more the faster she goes.
## Gait owns every speed; this only decides how she moves between them.
const GaitScript := preload("res://systems/gait.gd")

## m/s per second the shown speed follows the true one by.
const FALL := 45.0
const RISE := 60.0
const DWELL := 0.12
const MARGIN := 0.9
## Seconds a speed she is asked for counts before she has it (into a wall it never comes).
const TRUST := 0.3
## A dab at the key is not a run: pulling up takes this long a one, and this fast.
const RAN_FOR := 0.3
const HALT_FROM := 3.0
## Turn rate (rad/s) under which she does not lean, roll per extra rad/s, and the cap.
const LEAN_FROM := PI / 2.0
const LEAN_PER := 0.05
const LEAN_MAX := deg_to_rad(10.0)
## Ground speed (m/s) at which the full lean applies; standing, none.
const LEAN_FULL_SPEED := 5.0
const LEAN_RESPONSE := 8.0
## Where in the stride she sets off from standing: the hoof that pushes.
const OFF_ON := {&"amble": 0.6, &"walk": 0.55, &"trot": 0.30, &"fast_trot": 0.22, &"gallop": 0.44, &"sprint": 0.42}
const RUNS: Array[StringName] = [&"fast_trot", &"gallop", &"sprint"]
## Without the drawn gaits (a body no PonyVisuals built).
const INSTEAD := {&"amble": &"walk", &"fast_trot": &"trot", &"sprint": &"gallop", &"trot": &"walk", &"gallop": &"walk"}

## Bolting or racing: she gallops where another would trot.
var hurried := false

var _shown := 0.0
var _clip: StringName = &"idle"
var _below := 0.0
var _asked := 0.0
var _ran := 0.0
var _halt := 0.0
var _roll := 0.0
var _size := 1.0
var _sk: Skeleton3D
var _sk_of: AnimationPlayer


## Standing, upright, no memory of the last stride: for a body lifted, dropped or put
## somewhere rather than walked there.
func reset() -> void:
	_shown = 0.0
	_clip = &"idle"
	_below = 0.0
	_asked = 0.0
	_ran = 0.0
	_halt = 0.0
	_roll = 0.0


## The speed her legs show for a true ground speed of `speed`, advanced by `delta`.
func shown_speed(speed: float, delta: float) -> float:
	var s := absf(speed)
	_shown = move_toward(_shown, s, (RISE if s > _shown else FALL) * delta)
	return _shown


## The clip for the speed she shows (over her size) and the one she wants, `want` (negative: nobody says).
func clip(shown: float, delta: float, want := -1.0) -> StringName:
	_asked = _asked + delta if want > shown * 1.15 + 0.1 else 0.0
	_ran = _ran + delta if _clip in RUNS else 0.0
	if _halt > 0.0:
		_halt -= delta
		if want <= GaitScript.IDLE_SPEED and _halt > 0.0:
			return _clip
		_halt = 0.0
		_clip = &"idle"
	elif want >= 0.0 and want < GaitScript.IDLE_SPEED and _clip in RUNS and shown < HALT_FROM * 2.0:
		if _ran > RAN_FOR and shown > GaitScript.IDLE_SPEED:
			_halt = GaitScript.HALT_SECONDS
			_clip = &"halt"
			return _clip
		_clip = &"idle"
		return _clip
	if _clip == &"idle" and want >= 0.0 and want < GaitScript.IDLE_SPEED:
		return _clip
	var to := GaitScript.clip_for_speed(maxf(shown, want) if _asked > 0.0 and _asked < TRUST else shown, hurried)
	if to == _clip:
		_below = 0.0
	elif _clip == &"idle" or GaitScript.clip_speed(to) > GaitScript.clip_speed(_clip):
		_clip = to
		_below = 0.0
	elif to == &"idle":
		_below += delta
		if _below >= DWELL * 0.5:
			_clip = to
			_below = 0.0
	else:
		# Down, when it is meant.
		_below = _below + delta if GaitScript.clip_for_speed(shown / MARGIN, hurried) != _clip else 0.0
		if _below >= DWELL:
			_clip = to
			_below = 0.0
	return _clip


## Her legs for this tick: picks the clip, and plays it at the speed that keeps her hooves where they land. `idle` comes
## back unplayed: how she stands is the body's own affair.
func drive(anim: AnimationPlayer, speed: float, delta: float, want := -1.0) -> StringName:
	if anim != _sk_of or not is_instance_valid(_sk):
		_sk_of = anim
		var found := anim.get_parent().find_children("*", "Skeleton3D", true, false)
		_sk = found[0] if not found.is_empty() else null
		_measure()
	var was := _clip
	var go := clip(shown_speed(speed, delta) / _size, delta, want / _size)
	if go == &"idle":
		return go
	if go != was:
		_measure()
	if go != &"halt" and not anim.has_animation(go):
		go = INSTEAD[go]
	if anim.current_animation != go and anim.has_animation(go):
		step_into(anim, go)
	anim.speed_scale = GaitScript.playback_scale_for_clip(go, _shown / _size)
	return go


## A foal takes more steps to the meter.
func _measure() -> void:
	if _sk != null and _sk.is_inside_tree():
		_size = clampf(_sk.global_basis.get_scale().y, 0.3, 2.5)


## Play gait `to`, from the same place in the stride she is in, or off the hoof that pushes.
static func step_into(anim: AnimationPlayer, to: StringName) -> void:
	var was := StringName(anim.current_animation)
	var moving := was in GaitScript.MOVING
	var at: float = OFF_ON.get(to, 0.0)
	if moving and to in GaitScript.MOVING:
		at = anim.current_animation_position / maxf(0.01, anim.current_animation_length)
	anim.play(to, 0.07 if to == &"halt" else 0.16 if moving else 0.1)
	if at > 0.0:
		anim.seek(at * anim.get_animation(to).length)


## Roll (rad, about her forward axis; positive leans left) for a turn of `yaw_rate` rad/s
## at `speed` m/s, eased.
func lean(yaw_rate: float, speed: float, delta: float) -> float:
	var target := 0.0
	var over := absf(yaw_rate) - LEAN_FROM
	if over > 0.0:
		target = signf(yaw_rate) * minf(LEAN_MAX,
			over * LEAN_PER * clampf(absf(speed) / LEAN_FULL_SPEED, 0.0, 1.0))
	_roll = lerpf(_roll, target, 1.0 - exp(-LEAN_RESPONSE * delta))
	return _roll
