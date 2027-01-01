extends RefCounted
## HOW MUCH ROOM THERE IS, by everything DRAWN in the valley and not only what is solid (playtest 2026-12-24,
## "pony games spawning in walls"). data/open_ground.bytes, made by tools/open_ground.py: a byte per half metre, how
## far it is to the nearest thing in the way, water or bank, in tenths of a metre.
## What you build yourself is not in it: the physics still has to be asked.

const FILE := "res://data/open_ground.bytes"
const CORNER := Vector2(-128.0, -132.0)
const CELL := 0.5
const W := 532
const H := 504
## The pump by Sunny Acres (world/pump.gd) came after the map was made: where, and how far out it goes. (x, z, metres)
const PUMP := Vector3(-89.1, -14.35, 3.6)

## Put up since the map was made: the middle, and how far it goes (the town's water tower, the bear's tag: ursa_night.gd;
## the couch, the party cannon, the instruments: odd_more.gd).
const SINCE: Array[Vector3] = [Vector3(-72.5, -26.0, 2.4), Vector3(-22.0, -30.9, 2.3),
	Vector3(-36.0, -57.0, 1.2), Vector3(-48.0, -28.0, 1.3), Vector3(-32.75, -31.25, 1.4),
	# (world/show_finds.gd)
	Vector3(106.5, 45.0, 1.6), Vector3(14.0, -63.0, 1.0), Vector3(55.0, -68.5, 1.0), Vector3(116.0, -59.5, 1.3), Vector3(-24.0, -98.5, 2.2), Vector3(-114.5, 31.0, 1.8), Vector3(114.5, 25.0, 1.2),
	# (world/valley_places.gd: the serpent and his crossing, the leaves, the temple, the pond, the table, the clouds, the hill, Tom.)
	Vector3(1.5, 53.5, 1.2), Vector3(0.7, 56.9, 2.4), Vector3(-6.4, 66.6, 0.8), Vector3(-6.2, 71.4, 0.8), Vector3(-6.3, 76.4, 0.8), Vector3(-101.0, 72.0, 5.0), Vector3(-98.0, 77.0, 5.0), Vector3(-91.0, 83.0, 5.0), Vector3(-82.0, 85.5, 5.0), Vector3(-73.0, 87.0, 5.0), Vector3(-93.0, 69.5, 5.0), Vector3(-84.0, 70.5, 5.0),
	Vector3(-115.0, 109.5, 6.0), Vector3(59.0, -128.5, 11.0), Vector3(44.5, -126.5, 2.4), Vector3(0.0, -119.5, 3.4), Vector3(-2.2, -115.3, 0.7), Vector3(-7.0, -121.5, 1.0), Vector3(6.4, -123.0, 1.0),
	Vector3(100.0, 5.0, 1.6), Vector3(-71.0, -87.0, 3.4), Vector3(109.0, -75.0, 1.9),
	# (And the falls' board and stone, the ridge with its holes and wagon, the frogs' cart.)
	Vector3(123.4, 77.0, 0.8), Vector3(127.0, 76.9, 1.2), Vector3(-106.5, -107.0, 6.5), Vector3(-115.6, -112.6, 2.8), Vector3(-101.0, -115.6, 2.4), Vector3(-114.8, -101.6, 2.2), Vector3(-108.6, -118.4, 3.2), Vector3(-98.4, -106.0, 4.6),
	Vector3(-7.6, 102.2, 3.4),
	# (world/improve_ball.gd: the old shed, tower and home by the tunnel, and later what is left of them. Fluttershy's
	# bunny ran behind the shed, 2026-12-27.)
	Vector3(-117.0, -6.5, 2.8), Vector3(-117.0, -18.0, 2.1), Vector3(-117.0, -31.4, 4.2),
	# (Solid and not on it, by scenes/test/solid_probe.gd, 2026-12-31: what stands in the town's fields, a stone by the lane
	# and a rock at the wood's edge. A quarter of the herd's own places had one of them, or the eaves below, on the ground.)
	Vector3(-59.0, -25.75, 1.6), Vector3(-66.75, 18.5, 1.6), Vector3(-76.5, 16.0, 0.5), Vector3(-72.5, 26.25, 0.7), Vector3(20.5, -15.6, 1.7),
	Vector3(-125.25, -46.75, 0.6), Vector3(56.0, 72.25, 1.0)]
## Under a roof, and inside a hill: the map has what stands 2 m high, so a house's inside and its eaves were open ground on it, and
## the hollow of the hill by the falls the roomiest of all. (x, z, wide, deep; the same probe.) Barn, Market, Depot, Farmhouse, hill.
const COVERED: Array[Rect2] = [Rect2(-103.5, -38.5, 15.0, 15.0), Rect2(-66.5, -16.0, 6.0, 30.0), Rect2(-93.0, -9.5, 8.5, 17.0),
	Rect2(-86.0, -38.5, 21.0, 10.0), Rect2(-87.5, -128.0, 37.5, 19.5)]

## NOT FOR PONIES' GAMES: open ground that something else plays on. (x, z, metres.) The Dizzitron (show_finds.gd) was put
## up in the middle of one of the FIELDS below, and Nurse Redheart's rounds were laid out round it: "didn't trigger or
## is it that spinny thing and you have to go farther" (playtest 2026-12-26; its marks go 11 m out).
## (And where the balloon is tied up, world/balloon_ride.gd.)
## (And Tank's course, which has to stay where it is.)
const KEPT: Array[Vector3] = [Vector3(-24.0, -98.5, 12.0), Vector3(-44.0, 0.0, 5.0), Vector3(101.8, -95.5, 5.0),
	# (world/valley_places.gd.)
	Vector3(1.5, 54.5, 6.0), Vector3(-97.0, 75.0, 13.0), Vector3(-81.0, 86.0, 11.0), Vector3(-112.0, 109.5, 10.0), Vector3(58.5, -128.0, 13.0), Vector3(0.0, -119.5, 8.0), Vector3(-72.0, -88.5, 8.0), Vector3(109.0, -75.0, 4.5),
	Vector3(125.0, 79.0, 7.0), Vector3(-106.5, -107.5, 13.0), Vector3(-8.4, 102.4, 8.0)]


## Would something `r` metres about, here, lie on ground that is kept?
static func kept(x: float, z: float, r := 0.0) -> bool:
	if not RnlLayout.active:
		return false
	for k in KEPT:
		if Vector2(x - k.x, z - k.y).length() < k.z + r:
			return true
	return false


static var _room := PackedByteArray()
static var _read := false


static func ready() -> bool:
	if not _read:
		_read = true
		_room = FileAccess.get_file_as_bytes(FILE)
		if _room.size() != W * H:
			push_error("open_ground: %d bytes, not %d" % [_room.size(), W * H])
			_room = PackedByteArray()
		for t in SINCE:
			_stamp(t)
		for c in COVERED:
			_cover(c)
	return RnlLayout.active and not _room.is_empty()


static func _stamp(t: Vector3) -> void:
	var reach := t.z + 9.0
	for j in range(maxi(0, floori((t.y - reach - CORNER.y) / CELL)), mini(H, ceili((t.y + reach - CORNER.y) / CELL))):
		for i in range(maxi(0, floori((t.x - reach - CORNER.x) / CELL)), mini(W, ceili((t.x + reach - CORNER.x) / CELL))):
			var far := Vector2(CORNER.x + (i + 0.5) * CELL - t.x, CORNER.y + (j + 0.5) * CELL - t.y).length() - t.z
			_room[j * W + i] = mini(_room[j * W + i], int(clampf(far, 0.0, 25.0) * 10.0))


static func _cover(c: Rect2) -> void:
	var out := c.grow(9.0)
	for j in range(maxi(0, floori((out.position.y - CORNER.y) / CELL)), mini(H, ceili((out.end.y - CORNER.y) / CELL))):
		for i in range(maxi(0, floori((out.position.x - CORNER.x) / CELL)), mini(W, ceili((out.end.x - CORNER.x) / CELL))):
			var p := Vector2(CORNER.x + (i + 0.5) * CELL, CORNER.y + (j + 0.5) * CELL)
			var far := p.distance_to(p.clamp(c.position, c.end))
			_room[j * W + i] = mini(_room[j * W + i], int(clampf(far, 0.0, 25.0) * 10.0))


## Metres to the nearest thing in the way; INF off the map or in another valley.
static func room(x: float, z: float) -> float:
	if not ready():
		return INF
	var i := floori((x - CORNER.x) / CELL)
	var j := floori((z - CORNER.y) / CELL)
	if i < 0 or j < 0 or i >= W or j >= H:
		return INF
	return minf(_room[j * W + i] * 0.1, maxf(0.0, Vector2(x - PUMP.x, z - PUMP.y).length() - PUMP.z))


## Nothing drawn between the two, `wide` metres to either side.
static func clear(a: Vector3, b: Vector3, wide := 0.4) -> bool:
	if not ready():
		return true
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.5)
	# (room(), written out: a game being laid out looks along hundreds of lines.)
	var at := Vector2(a.x, a.z)
	var to := Vector2(b.x, b.z)
	var pump := Vector2(PUMP.x, PUMP.y)
	var tight := wide * 10.0
	for i in range(1, n):
		var p := at.lerp(to, float(i) / n)
		var x := floori((p.x - CORNER.x) / CELL)
		var y := floori((p.y - CORNER.y) / CELL)
		if x < 0 or y < 0 or x >= W or y >= H:
			continue
		if _room[y * W + x] < tight or p.distance_to(pump) - PUMP.z < wide:
			return false
	return true


## THE VALLEY'S OPEN PLACES (from the same map: 7 m clear all round and more; the
## Market, the Barn and the Farmhouse were not on it till 2026-12-24, and three of these were inside them), for a pony who lives where her game
## has no room (looked over again that night: bushes and a water tower had come to stand in ten of them): the town, the lake's shore (owner 2026-12-24: "minigames with buildings in the way are hard").
## (Read off the map again 2026-12-31, its roomiest places first, 9 m apart: of the old ones five had things standing in them.
## Four of the new ones lay on something out of the show, show_finds.gd: test_show_finds.gd.)
const FIELDS: Array[Vector2] = [Vector2(-105.2, -13.2), Vector2(48.2, 56.8), Vector2(-108.2, 0.8), Vector2(41.8, -102.2), Vector2(-75.8, -0.8), Vector2(33.2, 66.8),
	Vector2(106.8, 30.2), Vector2(25.8, 53.2), Vector2(77.8, -38.2), Vector2(-51.2, 87.8), Vector2(20.8, -103.8), Vector2(32.8, -82.2),
	Vector2(-65, 59), Vector2(15.2, 83.8), Vector2(24.2, 83.8), Vector2(33.2, 83.8), Vector2(42.2, 83.8),
	Vector2(75.8, -85.8), Vector2(-85.8, 22.8), Vector2(-80.2, -20.8), Vector2(50.8, -110.2),
	Vector2(-39.2, -43.2), Vector2(102.2, -3.2), Vector2(-113.8, 45.8)]


## Is there a middle with `need` metres round it, a short walk from `from`?
static func roomy(from: Vector3, need: float, reach := 14.0) -> bool:
	if not ready():
		return true
	var n := int(reach)
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			if di * di + dj * dj <= n * n and room(from.x + di, from.z + dj) >= need \
					and room(from.x + di, from.z + dj) != INF and not kept(from.x + di, from.z + dj, need):
				return true
	return false


## The nearest middle with `need` metres round it, up to `within` metres off, that `ok` (Vector3 -> bool) will have; INF for none.
## Off the map itself: of the FIELDS above, ten had things standing in them again (one had no room at all, 2026-12-27).
static func nearest(from: Vector3, need: float, within: float, ok := Callable()) -> Vector3:
	if not ready():
		return Vector3.INF
	var all: Array = []
	var n := int(within / 3.0)
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			var far := di * di + dj * dj
			if far > n * n:
				continue
			var r := room(from.x + di * 3.0, from.z + dj * 3.0)
			if r >= need and r != INF:
				all.append(far * 65536 + (dj + n) * 256 + di + n)
	all.sort()
	for e: int in all:
		var k := e & 65535
		var p := from + Vector3(((k & 255) - n) * 3.0, 0, ((k >> 8) - n) * 3.0)
		if not kept(p.x, p.z, need) and (not ok.is_valid() or bool(ok.call(p))):
			return p
	return Vector3.INF


## The best middles for a game `radius` across the ground from `from`, best first: room first, then near.
static func middles(from: Vector3, radius: float, reach := 16.0, most := 24) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not ready():
		return out
	var all: Array = []
	var n := int(reach)
	# (Only the kept places that reach this far, and room() written out: over a thousand places are looked at.)
	var keep: Array[Vector3] = []
	for k in KEPT:
		if Vector2(from.x - k.x, from.z - k.y).length() < k.z + radius + reach + 1.0:
			keep.append(k)
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			var far := sqrt(float(di * di + dj * dj))
			if far > reach:
				continue
			var x := from.x + di
			var z := from.z + dj
			var i := floori((x - CORNER.x) / CELL)
			var j := floori((z - CORNER.y) / CELL)
			if i < 0 or j < 0 or i >= W or j >= H or _room[j * W + i] <= 20:
				continue
			var r := minf(_room[j * W + i] * 0.1, maxf(0.0, Vector2(x - PUMP.x, z - PUMP.y).length() - PUMP.z))
			var free := r > 2.0
			for k in keep:
				if Vector2(x - k.x, z - k.y).length() < k.z + radius:
					free = false
					break
			if free:
				# (Those with all the room it needs before any that is a little short and nearer.)
				var whole := 4.0 if r >= radius - 0.5 else 0.0
				# (As one number with its place in it, so that the engine sorts them: the best first.)
				all.append(-roundi((minf(r, radius + 0.5) - far * 0.1 + whole) * 1000.0) * 65536 + (dj + n) * 256 + di + n)
	all.sort()
	for e: int in all:
		var k := e & 65535
		var p := from + Vector3((k & 255) - n, 0, (k >> 8) - n)
		var near := false
		for q in out:
			if Vector2(p.x - q.x, p.z - q.z).length_squared() <= 6.25:
				near = true
				break
		if not near:
			out.append(p)
			if out.size() >= most:
				break
	return out


## Something SOLID between the two, for a small body going over the grass: low stones are not on the map (under 35 cm, it has
## nothing), and what you built is not either. `ground`: Vector2 -> the grass there.
static func solid_between(space: PhysicsDirectSpaceState3D, ground: Callable, a: Vector3, b: Vector3, wide := 0.3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = wide
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = CollisionLayers.WORLD | CollisionLayers.PROPS
	var n := maxi(1, ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.3))
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		q.transform.origin = (ground.call(Vector2(p.x, p.z)) as Vector3) + Vector3(0, wide + 0.14, 0)
		for h: Dictionary in space.intersect_shape(q, 4):
			if not (h.collider as Node).is_in_group(&"terrain") and not "errain" in String((h.collider as Node).name):
				return true
	return false


## The clear way out of `from` that is nearest to `way`, `far` metres of it with `wide` to either side; where there is none,
## the one that goes on longest. (Something small that runs off: straight away from you, it ran through a rock, 2026-12-26.)
## With `space` and `ground`, clear of what is solid too.
static func way_out(from: Vector3, way: Vector3, far: float, wide := 0.4, space: PhysicsDirectSpaceState3D = null, ground := Callable()) -> Vector3:
	var best := way
	var most := -1.0
	for k in 24:
		var turned := way.rotated(Vector3.UP, ceilf(k * 0.5) * (1.0 if k % 2 == 0 else -1.0) * TAU / 24.0)
		var got := far
		# (And a bit over: clear() does not look at the very end of it.)
		while got > 0.5 and (not clear(from, from + turned * (got + 0.6), wide)
				or space != null and solid_between(space, ground, from, from + turned * got, minf(wide, 0.3))):
			got -= 1.0
		if got > most + 0.1:
			most = got
			best = turned
		if most >= far:
			break
	return best
