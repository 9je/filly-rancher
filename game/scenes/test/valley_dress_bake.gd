extends SceneTree
## VALLEY DRESSING BAKE (headless; docs/MAP_AUDIT.md). The RnL valley's town is dressed, but
## its meadows and the foot of the hills were bare grass for 50 to 100 m at a time, and the hill
## walls at the edge showed as smooth pale slabs. This places extra copies of the map's own
## props there (trees, copses, bushes, flowers, rocks, hay), each region with its own mix:
##   - a tree belt along the valley's edge, so the edge reads as woods, not a wall;
##   - copses and scattered dressing in the open meadows, clumped by a noise field;
##   - nothing in a clearing, on a path or in water, on another prop, or near a game building.
## Raycasts seat each one on the ground or on a hill. Writes res://world/data/valley_dressing.json
## ([key, x, z, dy over height_at, yaw, scale] rows), which rnl_world.gd builds at boot.
##   tools/bin/godot --headless --path game -s res://scenes/test/valley_dress_bake.gd -- --cells=<abs json>
const BootIntentScript := preload("res://world/boot_intent.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const OUT := "res://world/data/valley_dressing.json"

## Weighted toward the lighter models (jaketree2 is 1.8k triangles, tree3 10k): the belt is
## hundreds of trees.
const BELT_TREES := ["rnl_jaketree2_revamp", "rnl_jaketree2_revamp", "rnl_jaketree2_revamp",
	"rnl_talltree1_revamp", "rnl_talltree1_revamp", "rnl_tree5_revamp", "rnl_talltree2_revamp",
	"rnl_everfree_tree_medium_multicolor"]
const MEADOW_TREES := ["rnl_tree1_revamp", "rnl_tree2_revamp", "rnl_tree4_revamp", "rnl_tree5_revamp",
	"rnl_jaketree2_revamp"]
const APPLE := ["rnl_appleacres_tree_new1_revamp"]
const EVERFREE := ["rnl_everfree_tree_medium_multicolor", "rnl_everfree_tree2_big_multicolor",
	"rnl_everfree_tree_big_multicolor", "rnl_talltree2_revamp"]
const SMALL_GENERIC := ["rnl_ponyville_bush1_small", "rnl_ponyville_bush3_big", "rnl_ponyville_bush4_big",
	"rnl_ponyville_flower_cluster_01_medium", "rnl_ponyville_flower_cluster_01_large",
	"rnl_ponyville_boulder_small", "rnl_ponyville_boulder_medium", "rnl_ponyville_flower_cluster_01_medium"]
## No lone crates or bales in a field (map_after3/south_orchard: they read as litter): hay
## comes as a heap, bales in a stack of three (see _bales).
const SMALL_FARM := ["rnl_haypile", "rnl_ponyville_hay_pile_small", "rnl_ponyville_bush3_big",
	"rnl_ponyville_flower_cluster_01_medium", "rnl_ponyville_flower_cluster_01_large",
	"rnl_ponyville_boulder_small", "bales"]
const SMALL_NIGHT := ["rnl_ponyville_flower_cluster_01_large", "rnl_ponyville_flower_cluster_01_medium",
	"rosecluster_3", "rosecluster_2", "rnl_ponyville_boulder_medium", "rnl_ponyville_boulder_small",
	"rnl_ponyville_flower_cluster_01_large"]
const SMALL_WOOD := ["ss_everfree_plant_01", "ss_everfree_plant_02", "ss_everfree_plant_03",
	"rnl_bigtreestump", "rnl_ponyville_boulder_medium", "rnl_treestump", "rnl_bigtreelog"]
## Regions with their own look: [centre x, z, radius, tree set, small set]
const LOOKS := [
	[-100.0, 52.0, 40.0, APPLE, SMALL_FARM],        # West Hollow: Sweet Apple's outer rows
	[-48.0, 96.0, 40.0, APPLE, SMALL_FARM],         # South Orchard
	[-88.0, -78.0, 45.0, BELT_TREES, SMALL_NIGHT],  # Night Meadow: flowers and stones
	[-30.0, -100.0, 45.0, MEADOW_TREES, SMALL_GENERIC],
	[84.0, -90.0, 45.0, MEADOW_TREES, SMALL_FARM],  # East Field: hay
	[74.0, 56.0, 34.0, EVERFREE, SMALL_WOOD],       # the Everfree's edge
	[115.0, 60.0, 40.0, EVERFREE, SMALL_WOOD],
]
const BELT_DEPTH := 22.0
## The belt carries on up the hill faces outside the walls, where it is only ever seen.
const BELT_OUTSIDE := 34.0
const SPACING := 4.0

var cells := {}
var occupied: Array = []  # Rect2 footprints of the map's own props, grown
var buildings: Array = []
var rnl: Node3D
var walls: Array[RID] = []
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()


func _initialize() -> void:
	var cells_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells="):
			cells_path = a.substr(8)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cells_path))
	for k: String in d.cells:
		var xz := k.split(",")
		cells[Vector2i(int(xz[0]), int(xz[1]))] = d.cells[k]
	_run.call_deferred()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")):
			break
	for i in 10:
		await physics_frame
	rnl = ranch.get("rnl_world")
	# THE VALLEY'S INVISIBLE EDGE IS NOT GROUND (playtest 2026-12-20 M4, "floating trees in the
	# sky"): the four boundary walls are on TERRAIN and stand 70 m tall, so a belt tree whose
	# spot fell on one was seated on its top. The rays leave the terrain body (the walls) out.
	walls.append((ranch.get("terrain") as CollisionObject3D).get_rid())
	for n: Node in ranch.get_node(^"Buildings").get_children():
		if n is Node3D:
			buildings.append(Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z))
	var pl: Dictionary = rnl.get("placements")
	for key: String in pl:
		if key.contains("hill") or key.contains("outer_fence"):
			continue
		var e: Dictionary = pl[key]
		var local := _local(e)
		for raw: Variant in e.xf:
			var box := RnlWorld.to_godot(raw) * local
			occupied.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(1.2))
	rng.seed = 20261218
	noise.seed = 1218
	noise.frequency = 0.035
	var space := root.get_world_3d().direct_space_state
	var rows: Array = []
	var b: Rect2 = RnlLayout.BOUNDS
	var counts := {"belt": 0, "copse": 0, "small": 0}
	var x := b.position.x - BELT_OUTSIDE
	while x < b.end.x + BELT_OUTSIDE:
		var z := b.position.y - BELT_OUTSIDE
		while z < b.end.y + BELT_OUTSIDE:
			var p := Vector2(x + rng.randf_range(-1.8, 1.8), z + rng.randf_range(-1.8, 1.8))
			z += SPACING
			var edge := minf(minf(p.x - b.position.x, b.end.x - p.x), minf(p.y - b.position.y, b.end.y - p.y))
			var n := noise.get_noise_2d(p.x, p.y)
			var kind := ""
			if edge < 0.0:
				if rng.randf() < 0.55:
					kind = "belt"
			elif edge < BELT_DEPTH:
				if rng.randf() < lerpf(0.9, 0.3, edge / BELT_DEPTH):
					kind = "belt"
			elif n > 0.1:
				if rng.randf() < 0.65:
					kind = "copse"
			elif n > -0.15 and rng.randf() < 0.4:
				kind = "small"
			if kind == "" or not _free(p, kind):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 250.0, p.y),
				Vector3(p.x, -50.0, p.y), LayersScript.TERRAIN | LayersScript.PROPS, walls))
			if hit.is_empty():
				continue
			var nrm: Vector3 = hit.normal
			if nrm.y < (0.82 if kind != "belt" else 0.7):
				continue
			var ground := float(rnl.call("height_at", p.x, p.y))
			var y: float = (hit.position as Vector3).y
			var on_hill: bool = (hit.collider as Node) != null and int((hit.collider as CollisionObject3D).collision_layer) & LayersScript.PROPS != 0
			if on_hill and y < ground + 0.4:
				continue  # a low prop (a rock, a crate) the footprint test missed
			if not on_hill and _cell(p) != "g":
				continue
			var look := _look(p)
			var key := ""
			if kind == "belt":
				key = BELT_TREES[rng.randi() % BELT_TREES.size()] if look.is_empty() or rng.randf() < 0.5 else (look[3] as Array)[rng.randi() % (look[3] as Array).size()]
			elif kind == "copse":
				key = (MEADOW_TREES if look.is_empty() else look[3] as Array)[rng.randi() % (MEADOW_TREES if look.is_empty() else look[3] as Array).size()]
			else:
				var set: Array = SMALL_GENERIC if look.is_empty() else look[4]
				key = set[rng.randi() % set.size()]
			if key == "bales":
				_bales(rows, p, y - ground, pl)
				counts[kind] += 1
				continue
			if not pl.has(key):
				continue
			var s := _scale_of(pl[key]) * rng.randf_range(0.85, 1.3 if kind == "belt" else 1.15)
			var sink := 0.12 if key.contains("tree") else 0.04
			rows.append([key, snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(y - ground - sink, 0.01),
				snappedf(rng.randf() * TAU, 0.01), snappedf(s, 0.0001)])
			var r := 3.0 if key.contains("tree") else 1.5
			occupied.append(Rect2(p.x - r, p.y - r, r * 2.0, r * 2.0))
			counts[kind] += 1
		x += SPACING
	# THE STRIP'S GARDEN RING: the casino plaza was a paved disc pasted on bare Everfree green.
	# Hedges with the odd tree round its rim, open toward town (north) where the street comes in.
	var sc := RnlLayout.strip(Vector3(0.0, 0.0, 74.0))
	var ring := 0
	for i in 44:
		var a := TAU * i / 44.0
		var dirv := Vector2(cos(a), sin(a))
		if dirv.dot(Vector2(0, -1)) > 0.8:
			continue
		var rr := 30.0 + rng.randf_range(-0.8, 1.2)
		var p := Vector2(sc.x, sc.z) + dirv * rr
		var bad := false
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if String(cells.get(Vector2i(int(floor(p.x)) + dx, int(floor(p.y)) + dz), "g")) == "w":
					bad = true
		for r: Rect2 in occupied:
			if r.has_point(p):
				bad = true
		if bad:
			continue
		# Trees, not hedges: from the air the low bushes read as pale stepping stones.
		var key: String = ["rnl_tree5_revamp", "rnl_jaketree2_revamp", "rnl_tree1_revamp", "rnl_jaketree2_revamp"][i % 4]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 250.0, p.y),
			Vector3(p.x, -50.0, p.y), LayersScript.TERRAIN | LayersScript.PROPS, walls))
		if hit.is_empty():
			continue
		var ground := float(rnl.call("height_at", p.x, p.y))
		var yaw := -a + PI * 0.5 + rng.randf_range(-0.2, 0.2)
		rows.append([key, snappedf(p.x, 0.01), snappedf(p.y, 0.01),
			snappedf((hit.position as Vector3).y - ground - 0.05, 0.01), snappedf(yaw, 0.01),
			snappedf(_scale_of(pl[key]) * rng.randf_range(0.9, 1.1), 0.0001)])
		ring += 1
	counts["strip_ring"] = ring
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world/data"))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()
	print("VALLEY_DRESS_OK %d %s" % [rows.size(), counts])
	quit(0)


## Three bales stacked two and one, turned together.
func _bales(rows: Array, p: Vector2, dy: float, pl: Dictionary) -> void:
	var yaw := rng.randf() * TAU
	var s := _scale_of(pl["rnl_haybale"])
	# Side by side across their short side (local z; 41 source units), the third on top.
	var across := Vector2(sin(yaw), cos(yaw))
	var w := 41.4 * s * 1.03
	for off: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.0, 1.0)]:
		var q := p + across * off.x * w
		rows.append(["rnl_haybale", snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(dy - 0.04 + off.y * 41.4 * s, 0.01),
			snappedf(yaw + rng.randf_range(-0.08, 0.08), 0.01), snappedf(s, 0.0001)])


func _free(p: Vector2, kind: String) -> bool:
	for c: Rect2 in RnlLayout.CLEARINGS:
		if c.grow(8.0).has_point(p):
			return false
	for bp: Vector2 in buildings:
		if bp.distance_to(p) < 12.0:
			return false
	for r: Rect2 in occupied:
		if r.has_point(p):
			return false
	# Water and paths keep a margin: no tree on a river bank's lip or a road's shoulder.
	var m := 3 if kind != "small" else 2
	for dx in range(-m, m + 1):
		for dz in range(-m, m + 1):
			var c := String(cells.get(Vector2i(int(floor(p.x)) + dx, int(floor(p.y)) + dz), "g"))
			if c == "w" or (c != "g" and absi(dx) <= 1 and absi(dz) <= 1):
				return false
	return true


func _cell(p: Vector2) -> String:
	return String(cells.get(Vector2i(int(floor(p.x)), int(floor(p.y))), "g"))


func _look(p: Vector2) -> Array:
	for l: Array in LOOKS:
		if Vector2(float(l[0]), float(l[1])).distance_to(p) < float(l[2]):
			return l
	return []


func _local(e: Dictionary) -> AABB:
	var lo := Vector3(float(e.aabb[0][0]), float(e.aabb[0][1]), float(e.aabb[0][2]))
	var hi := Vector3(float(e.aabb[1][0]), float(e.aabb[1][1]), float(e.aabb[1][2]))
	return AABB(Vector3(lo.x, lo.z, -hi.y), Vector3(hi.x - lo.x, hi.z - lo.z, hi.y - lo.y))


## The map's median scale for this prop (its copies are not all the same size).
func _scale_of(e: Dictionary) -> float:
	var s: Array = []
	for raw: Variant in e.xf:
		s.append(RnlWorld.to_godot(raw).basis.get_scale().x)
	s.sort()
	return float(s[s.size() / 2])
