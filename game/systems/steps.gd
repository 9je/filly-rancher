extends RefCounted
## WHICH GAIT A SCENE'S OWN LEGS GO IN, AND TILL WHEN A CLIP LASTS. For a body some script moves itself, telling her a clip each frame
## by how fast that was. (Player, Npc and Pony have systems/gait_blend.gd.) With one bare limit a speed on the edge of it was trot,
## gallop, trot, gallop; and a clip ended "after 0.9 s" was never seen to its end (scenes/test/clip_watch.gd, 2026-12-31).
##   Steps.of(body).pick(speed, delta, Steps.RUNS)
##   Steps.then(actor)

## [from this speed (m/s), this gait], slowest first; slower than the first she stands.
const RUNS := [[0.8, &"trot"], [4.0, &"gallop"]]
const WALKS := [[0.3, &"walk"], [1.7, &"trot"], [4.6, &"gallop"]]
## She leaves a gait below this much of the speed she took it at.
const SLACK := 0.75
## Seconds a gait is kept, and standing is; and how long another is wanted before it counts (one frame's jerk is no gallop).
const STAYS := 0.3
const STANDS := 0.12
const MEANT := 0.05

var gait: StringName = &"idle"
var _in := 9.0
var _to: StringName = &""
var _wanted := 0.0


## Hers, kept with her.
static func of(body: Object) -> RefCounted:
	if not body.has_meta(&"steps"):
		body.set_meta(&"steps", new())
	return body.get_meta(&"steps")


func pick(speed: float, delta: float, marks: Array) -> StringName:
	return hold(choose(gait, absf(speed), marks), delta)


## Whoever comes down on somepony slides off her, whatever else holds her still: after her own move_and_slide(). True while she is at
## it. (Tumble stood on a pony's back all through a talk: the soak of 2027-01-01, test_off_a_back.gd.)
const OFF := 2.6


static func off_a_back(body: CharacterBody3D, delta: float) -> bool:
	var hits: Array[KinematicCollision3D] = []
	for i in body.get_slide_collision_count():
		hits.append(body.get_slide_collision(i))
	# (One who stands quite still touched nothing this time: felt for, straight down.)
	if hits.is_empty() and body.is_on_floor():
		var under := body.move_and_collide(Vector3.DOWN * 0.1, true)
		if under != null:
			hits.append(under)
	for c in hits:
		var on := c.get_collider() as CharacterBody3D
		if on == null or c.get_normal().y < 0.5:
			continue
		# (One way and no other till she is off: between two she slid from one against the other, and back. Shut there, a quarter round.)
		var out := (body.global_position - on.global_position) * Vector3(1, 0, 1)
		if body.has_meta(&"off_way"):
			out = body.get_meta(&"off_way")
		elif out.length() < 0.02:
			out = body.global_basis.x * Vector3(1, 0, 1)
		out = out.normalized()
		var was := body.global_position
		body.move_and_collide(out * OFF * delta)
		if (body.global_position - was).dot(out) < OFF * delta * 0.4:
			out = out.rotated(Vector3.UP, PI * 0.5)
		body.set_meta(&"off_way", out)
		return true
	if body.has_meta(&"off_way") and body.is_on_floor():
		body.remove_meta(&"off_way")
	return false


## The gait for `speed`, for one who goes in `now`.
static func choose(now: StringName, speed: float, marks: Array) -> StringName:
	var to := &"idle"
	var past := false
	for m: Array in marks:
		past = past or m[1] == now
	for m: Array in marks:
		# (Those up to the one she is in are left later than they are taken.)
		if speed >= float(m[0]) * (SLACK if past else 1.0):
			to = m[1]
		if m[1] == now:
			past = false
	return to


## `to` is wanted in this frame: what she goes in.
func hold(to: StringName, delta: float) -> StringName:
	_in += delta
	_wanted = _wanted + delta if to == _to else delta
	_to = to
	# (Stopped, she stops: running on the spot is worse than a short run.)
	if to != gait and _wanted >= MEANT and _in >= (0.0 if to == &"idle" else STANDS if gait == &"idle" else STAYS):
		gait = to
		_in = 0.0
	return gait


## What she does now is seen to its end, then `next`. Told something else before that, she does that. `wait`: as long as this at least.
static func then(a: Node, next: StringName = &"idle", wait := 0.0) -> Tween:
	var an := a.get("anim") as AnimationPlayer
	if an == null or not an.is_playing():
		return null
	var is_ := an.current_animation
	var left := maxf(wait, (an.current_animation_length - an.current_animation_position) / maxf(0.05, absf(an.get_playing_speed())) * 0.96)
	var tw := a.create_tween()
	tw.tween_interval(left)
	tw.tween_callback(func() -> void:
		if is_instance_valid(an) and (an.current_animation == is_ or an.current_animation == ""):
			a.call("clip", next))
	return tw
