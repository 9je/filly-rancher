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

static var _room := PackedByteArray()
static var _read := false


static func ready() -> bool:
	if not _read:
		_read = true
		_room = FileAccess.get_file_as_bytes(FILE)
		if _room.size() != W * H:
			push_error("open_ground: %d bytes, not %d" % [_room.size(), W * H])
			_room = PackedByteArray()
	return RnlLayout.active and not _room.is_empty()


## Metres to the nearest thing in the way; INF off the map or in another valley.
static func room(x: float, z: float) -> float:
	if not ready():
		return INF
	var i := floori((x - CORNER.x) / CELL)
	var j := floori((z - CORNER.y) / CELL)
	if i < 0 or j < 0 or i >= W or j >= H:
		return INF
	return _room[j * W + i] * 0.1


## Nothing drawn between the two, `wide` metres to either side.
static func clear(a: Vector3, b: Vector3, wide := 0.4) -> bool:
	if not ready():
		return true
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.5)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		if room(p.x, p.z) < wide:
			return false
	return true


## The best middles for a game `radius` across the ground from `from`, best first: room first, then near.
static func middles(from: Vector3, radius: float, reach := 16.0, most := 24) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not ready():
		return out
	var all: Array = []
	var n := int(reach)
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			var far := sqrt(float(di * di + dj * dj))
			if far > reach:
				continue
			var r := room(from.x + di, from.z + dj)
			if r > 2.0 and r != INF:
				all.append([minf(r, radius + 0.5) - far * 0.1, from + Vector3(di, 0, dj)])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for e: Array in all:
		var p: Vector3 = e[1]
		if out.all(func(q: Vector3) -> bool: return Vector2(p.x - q.x, p.z - q.z).length() > 2.5):
			out.append(p)
			if out.size() >= most:
				break
	return out
