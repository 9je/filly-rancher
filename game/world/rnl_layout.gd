class_name RnlLayout
extends RefCounted
## WHERE THE GAME STANDS IN THE RNL VALLEY (core-loop). The old map was 220 m of procedural
## hills with everything laid out round the origin; the valley has Ponyville's own town there.
## So the game's places move as groups (playtest/2026-12-15/rnlplan/plan400_grid.png):
## - the homestead (farm, pens, Market, Depot, board, mailbox, the pen hands) to the empty
##   grass south of town, between the two arms of the river;
## - the Strip and the Palace (the casino) to the open plateau east of the castle;
## - each wild region to the part of the valley that is that place: the orchard rows south-west,
##   the Everfree woods round Fluttershy's cottage, the north lake shore, the north field.
## `active` is set at boot when the valley's assets are present; everything else reads through
## home()/strip() so the old map keeps working untouched when they are not.

const HOME_SHIFT := Vector3(-77.0, 0.0, 2.0)
## The Strip and its race track: the flat ground between the two arms of the river, south of
## town, under a hole cut in the Everfree canopy scenery (rnl_world.gd _clear_canopy).
const STRIP_SHIFT := Vector3(28.0, 0.0, 4.0)
## Old region id -> new centre (x, z) in the valley.
const REGION_CENTRES := {
	&"orchard": Vector2(-52.0, 44.0),
	&"everfree": Vector2(74.0, 56.0),
	&"lake": Vector2(64.0, -30.0),
	# Down off the north-west mountain (playtest 2026-12-21 N40): there, no spot in the region
	# was level enough for a game and 84% of it could not be walked to. This is the open level
	# field between the North Meadow and where the East Field was.
	&"nightmeadow": Vector2(20.0, -94.0),
}
## Gates that stand somewhere else on their ring here. The Everfree's ring crosses the inner end of
## the footbridge from town (playtest 2026-12-21 N16, "fence blocking off a bridge your walking on
## feels unnatural"): that bridge is the way in now, not the far side of the wood.
## The others, measured 2026-12-22 (scenes/test/gate_map.gd: a dry, level way in, 4 m wide, nothing in
## it): the Orchard's opened onto the side of a barn and the Lake's stood in the river. Now: on the
## dirt track from home, off the town plaza, and on the paved road.
const GATE_BEARINGS := {&"everfree": 116.0, &"orchard": 150.0, &"lake": 144.0, &"nightmeadow": 186.0}
## Pasture zones that are not regions.
const ZONE_CENTRES := {
	# (It was at (-30, -96) till 2026-12-27. The balloon is tied up there now, open_ground.gd KEPT: not one place of 216
	# had room for a game. Here nearly every one has; scenes/test/field_room.gd counts.)
	&"NorthMeadow": Vector2(-59.0, -27.0),
	# Out of your own door (owner 2026-12-26: "boring with the spread out ponies"; measured with human_days.gd --pace: every
	# morning began with 60 to 97 s of nopony, the nearest 50 m off, and the two here 165 m). West of the barn, where 99%
	# of the ground has room for a game; it had 30% at (84, -86), beyond two shut fences. (scenes/test/field_room.gd)
	&"EastField": Vector2(-104.0, -14.0),
	&"SouthOrchard": Vector2(-48.0, 92.0),
	&"WestHollow": Vector2(-100.0, 52.0),
}
## RnL props inside these rects (x0, z0, x1, z1) are left out: the homestead stands there.
const CLEARINGS := [
	Rect2(-116.0, -40.0, 60.0, 70.0),
	Rect2(0.0, 50.0, 56.0, 56.0),
]
## GLADES (playtest 2026-12-24: pony games had no room anywhere in the Orchard or by the Lake): x, z, radius. The
## trees, pots and rocks of the map are left out of these; houses, hills and whatever you walk through (GLADE_KEEPS)
## stay. NOT ALL THE SAME SIZE (owner, the same day: "i worry you made the game map less interesting we need a good
## balance ... if a game is small require a smaller open area"): Twilight wants 3 m and Lotus 9, and thirteen
## clearings of 8.8 m took 67 things. A big one to a region, the rest as small as most games are.
const GLADES: Array[Vector3] = [
	Vector3(-67.2, 56.8, 5.2),
	Vector3(-50.2, 41.2, 5.0),
	Vector3(-37.2, 42.8, 5.2),
	Vector3(94.2, 48.2, 6.2),
	Vector3(78.2, -37.2, 8.8),
	Vector3(72.8, -48.2, 4.4),
	Vector3(20.8, -103.8, 8.0),
	Vector3(75.2, -86.2, 8.0),
	Vector3(-51.2, 87.8, 8.0),
	Vector3(-112.8, 46.2, 7.0),
	Vector3(-37.1, -19.5, 1.2),  # one small boulder in the street of the strawberry game (owner 2026-12-26: "Rocks in the way")
]
const GLADE_KEEPS := ["flower", "pebble", "plant_0"]
## Where players and ponies may roam (x0, z0, w, h): the valley floor, its edge just past the foot
## of the hills that ring it (read off the in-game top-down render).
const BOUNDS := Rect2(-128.0, -132.0, 266.0, 252.0)

static var active := false
static var _regions_moved := {}


static func home(v: Vector3) -> Vector3:
	return v + HOME_SHIFT if active else v


static func home2(v: Vector2) -> Vector2:
	return v + Vector2(HOME_SHIFT.x, HOME_SHIFT.z) if active else v


static func strip(v: Vector3) -> Vector3:
	return v + STRIP_SHIFT if active else v


## The drawn ground's height (its collider). The valley's height grid is coarser than its mesh, up
## to 0.2 m on the Strip, so flat things laid by the grid either sank or were lifted till they
## floated (paving and track, 2026-12-22). `grid` answers where there is no ground to hit.
static func ground_y(on: Node3D, grid: Callable, x: float, z: float) -> float:
	var y := float(grid.call(x, z)) if grid.is_valid() else 0.0
	if active and on.is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 1.5, z), Vector3(x, y - 1.5, z), 1)
		var hit := on.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			return (hit["position"] as Vector3).y
	return y


static func in_glade(x: float, z: float, key := "") -> bool:
	if GLADE_KEEPS.any(func(k: String) -> bool: return key.contains(k)):
		return false
	for g in GLADES:
		if Vector2(x - g.x, z - g.y).length() < g.z:
			return true
	return false


static func cleared(x: float, z: float) -> bool:
	for r: Rect2 in CLEARINGS:
		if r.has_point(Vector2(x, z)):
			return true
	return false


## Move the ranch scene's placed nodes before anything reads where they are.
static func relayout(ranch: Node) -> void:
	for n: Node in ranch.get_node(^"Buildings").get_children():
		if n is Node3D:
			(n as Node3D).position += STRIP_SHIFT if n.name == &"Palace" else HOME_SHIFT
	for path: NodePath in [^"Plots", ^"PenPlots", ^"PlayerSpawn", ^"CaptureCamera", ^"Attendants"]:
		var n := ranch.get_node_or_null(path) as Node3D
		if n != null:
			n.position += HOME_SHIFT
	var strip_node := ranch.get_node_or_null(^"Strip") as Node3D
	if strip_node != null:
		strip_node.position += STRIP_SHIFT
	var zones := ranch.get_node_or_null(^"Zones")
	if zones != null:
		for z: Node in zones.get_children():
			var n := z as Node3D
			if n == null:
				continue
			if n.name == &"HomePasture":
				# West of its old place: the orchard is close on that side here, and its fence ring
				# ran through her roaming ground (a home pony could end up locked in there).
				n.position += HOME_SHIFT + Vector3(-12.0, 0.0, -3.0)
			elif ZONE_CENTRES.has(n.name):
				var c: Vector2 = ZONE_CENTRES[n.name]
				n.position = Vector3(c.x, n.position.y, c.y)
			else:
				var id := StringName(String(n.name).to_lower())
				if REGION_CENTRES.has(id):
					var c: Vector2 = REGION_CENTRES[id]
					n.position = Vector3(c.x, n.position.y, c.y)


## The region data's centres (the spawner, the guide and the HUD read them).
static func move_regions(all: Array) -> void:
	for r: Variant in all:
		if _regions_moved.has(r):
			continue
		_regions_moved[r] = true
		var id: StringName = r.id
		if GATE_BEARINGS.has(id):
			r.gate_yaw_degrees = GATE_BEARINGS[id]
		if REGION_CENTRES.has(id):
			r.centre = REGION_CENTRES[id]
		elif id == &"strip":
			r.centre = r.centre + Vector2(STRIP_SHIFT.x, STRIP_SHIFT.z)
