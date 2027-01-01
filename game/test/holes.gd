extends RefCounted
## WHERE CAN YOU GO WITH NO GROUND UNDER YOU? From `start` over everything a pony's body gets to, a step of `CELL` m at a time, walking
## or at the top of a jump, and straight down from there. What comes back: every first spot over nothing. (The soak bots fell out of
## the factory 50 times in a night by a gap beside a wall, 2027-01-01.)

## The player's own (player.tscn); a little thinner, so that no true gap is missed.
const RADIUS := 0.40
const HEIGHT := 1.3
const UP: Array[float] = [0.12, 1.05]


static func find(space: PhysicsDirectSpaceState3D, start: Vector3, mask: int, deep := 40.0, most := 60000, CELL := 0.3, not_her: Array[RID] = []) -> Dictionary:
	var body := CapsuleShape3D.new()
	body.radius = RADIUS
	body.height = HEIGHT
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = mask
	q.exclude = not_her
	var mid := Vector3.UP * HEIGHT * 0.5
	var seen := {}
	var open: Array[Vector3] = [start]
	var holes: Array[Vector3] = []
	var at := 0
	while at < open.size() and at < most:
		var p := open[at]
		at += 1
		for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			for up in UP:
				# Up first (a ceiling stops it), then over, then down.
				q.transform = Transform3D(Basis.IDENTITY, p + mid + Vector3.UP * 0.05)
				q.motion = Vector3.UP * up
				if space.cast_motion(q)[0] < 1.0:
					continue
				q.transform.origin += Vector3.UP * up
				q.motion = way * CELL
				if space.cast_motion(q)[0] < 1.0:
					continue
				q.transform.origin += way * CELL
				# (Touching anything where it begins, a cast sees nothing of that whole body, and goes through its walls and floor.)
				q.motion = Vector3.ZERO
				if not space.intersect_shape(q, 1).is_empty():
					continue
				q.motion = Vector3.DOWN * deep
				var far := space.cast_motion(q)
				var to := p + way * CELL + Vector3.UP * (up + 0.05)
				if far[0] >= 1.0:
					if not holes.any(func(h: Vector3) -> bool: return h.distance_to(to) < 2.0):
						holes.append(to)
					continue
				to.y -= deep * far[0]
				var key := Vector3i(roundi(to.x / CELL), roundi(to.y / 0.5), roundi(to.z / CELL))
				if not seen.has(key):
					seen[key] = true
					open.append(to)
	return {"holes": holes, "spots": open.size(), "all": at < most, "open": open}
