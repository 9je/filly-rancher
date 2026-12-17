extends RefCounted
## FLYING A CURVE, NOT A JOIN-THE-DOTS (owner, take 4, Rainbow Dash: "movement looks very bad
## and jank straight lines no flight like derpy"). The points become one smooth curve
## (Catmull-Rom handles), flown at an even speed with one ease over the whole flight, so she
## never stops at a corner. Her body follows the curve: nose along it, pitched with the climb,
## banked into turns, and carried upside down through a vertical loop (her "up" is carried
## along the path, not reset to the sky, between `free_from` and `free_to`).


static func curve_of(points: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.04
	var n := points.size()
	for i in n:
		var p: Vector3 = points[i]
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, n - 1)]
		var h := (b - a) / 6.0
		c.add_point(p, -h if i > 0 else Vector3.ZERO, h if i < n - 1 else Vector3.ZERO)
	return c


## Fly `actor` along `points` (her current position is not added: start at points[0]).
## Bank: how far she leans into a turn, radians per unit of turn rate. Returns the tween.
static func fly(actor: Node3D, points: Array, seconds: float, trans := Tween.TRANS_SINE,
		ease_type := Tween.EASE_IN_OUT, free_from := 2.0, free_to := 2.0, bank := 0.55) -> Tween:
	var curve := curve_of(points)
	var total := curve.get_baked_length()
	var st := {"up": actor.global_basis.y.normalized(), "fwd": -actor.global_basis.z.normalized(), "roll": 0.0}
	var tw := actor.create_tween()
	tw.tween_method(func(u: float) -> void:
		var d := u * total
		var p := curve.sample_baked(d, true)
		var ahead := curve.sample_baked(minf(d + 0.12, total), true)
		var fwd: Vector3 = st["fwd"]
		if ahead.distance_to(p) > 0.001:
			fwd = (ahead - p).normalized()
		var prev: Vector3 = st["fwd"]
		# Carry her up along the path (parallel transport): through a loop it rolls over the
		# top with her, instead of snapping back to the sky.
		var up: Vector3 = st["up"]
		up = (up - fwd * up.dot(fwd)).normalized()
		if up.length() < 0.5:
			up = Vector3.UP
		if u < free_from or u > free_to:
			# Out of the loop: lean into the turn and settle back toward the sky.
			var turn := prev.cross(fwd).dot(Vector3.UP) / 0.12
			st["roll"] = lerpf(float(st["roll"]), clampf(-turn * bank * total * 0.05, -0.9, 0.9), 0.15)
			var sky := (Vector3.UP - fwd * Vector3.UP.dot(fwd)).normalized()
			if sky.length() > 0.5:
				sky = sky.rotated(fwd, float(st["roll"]))
				up = up.slerp(sky, 0.12).normalized()
		st["up"] = up
		st["fwd"] = fwd
		actor.global_transform = Transform3D(Basis.looking_at(fwd, up), p), 0.0, 1.0, seconds) \
		.set_trans(trans).set_ease(ease_type)
	return tw


## A vertical loop's points: `center`, `radius`, travelling along `dir` (horizontal), entering
## at the bottom. `drift` shifts the exit sideways so the path never runs through itself.
static func loop_points(center: Vector3, radius: float, dir: Vector3, drift: Vector3 = Vector3.ZERO, steps := 8) -> Array:
	var out := []
	for i in steps + 1:
		var a := TAU * float(i) / float(steps)
		out.append(center + dir * radius * sin(a) - Vector3.UP * radius * cos(a) + drift * (float(i) / steps))
	return out


## WALK a smooth curve on the ground (owner, take 4, Fluttershy: "her turn is unnatural": she
## pivoted on the spot at each corner). Even speed, one ease; her heading follows the curve's
## tangent, eased so she leans her way round instead of snapping. Upright: yaw only.
static func walk(actor: Node3D, points: Array, seconds: float, trans := Tween.TRANS_SINE,
		ease_type := Tween.EASE_IN_OUT) -> Tween:
	var curve := curve_of(points)
	var total := curve.get_baked_length()
	var st := {"yaw": actor.rotation.y}
	var tw := actor.create_tween()
	tw.tween_method(func(u: float) -> void:
		var d := u * total
		var p := curve.sample_baked(d, true)
		var ahead := curve.sample_baked(minf(d + 0.3, total), true)
		actor.global_position = p
		var f := ahead - p
		f.y = 0.0
		if f.length() > 0.02:
			var want := atan2(-f.x, -f.z)
			st["yaw"] = lerp_angle(float(st["yaw"]), want, 0.18)
			actor.rotation.y = float(st["yaw"]), 0.0, 1.0, seconds) \
		.set_trans(trans).set_ease(ease_type)
	return tw
