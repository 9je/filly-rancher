extends Node3D
## THE FAMILY'S YARD (Act One, Day 2; docs/CORE_LOOP.md "The Depot arc"): the first pony you
## placed, happy in her new home in town. A white picket ring with a gate gap toward the road,
## a few flowers, and her: display only (never catchable, never beamed, never in the hunt),
## idling and grazing on a short leash. Where it stands is SunnyAcres.YARD_AT (old-map frame,
## through RnlLayout.home()). ranch.gd builds and removes it (_refresh_sunny()).

const Worn := preload("res://world/worn_tag.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const SunnyAcresScript := preload("res://systems/sunny_acres.gd")
const GroundCoverScript := preload("res://world/ground_cover.gd")

const PICKET := Color(0.97, 0.96, 0.92)
## The border's colors, deeper than FLOWERS: under the noon sun the toon ramp pales them.
const BORDER: Array[Color] = [Color(0.95, 0.25, 0.45), Color(1.0, 0.68, 0.08), Color(0.55, 0.32, 0.95),
	Color(1.0, 0.42, 0.12), Color(0.9, 0.9, 0.95)]
const FLOWERS: Array[Color] = [Color(1.0, 0.55, 0.68), Color(1.0, 0.86, 0.35),
	Color(0.72, 0.6, 1.0), Color(1.0, 0.68, 0.4), Color(0.98, 0.98, 1.0)]

## (x, z) -> ground height; unset, flat at the yard's own y.
var height_at: Callable
var pony: Node3D = null


## Stand the yard at `at` (ground already applied), its gate facing `facing`, and her in it.
func build(at: Vector3, facing: Vector3, inst: PonyInstance) -> void:
	global_position = at
	facing.y = 0.0
	facing = facing.normalized() if facing.length_squared() > 1e-6 else Vector3.LEFT
	rotation.y = atan2(facing.x, facing.z)
	_fence(SunnyAcresScript.YARD_SIZE)
	_flowers(SunnyAcresScript.YARD_SIZE)
	# Not toon-styled: the styler's prop ramp turned the white pickets grey (render r7old).
	if inst != null:
		_place_pony(inst)


func _ground(local: Vector3) -> float:
	var g := to_global(local)
	if height_at.is_valid():
		return float(height_at.call(g.x, g.z)) - global_position.y
	return 0.0


## The picket ring: posts every half metre, two rails, a gap in the +Z side (the gate).
func _fence(size: float) -> void:
	var half := size * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PICKET
	# Painted white reads white in the shade too (lit plain, it rendered grey).
	mat.emission_enabled = true
	mat.emission = PICKET
	mat.emission_energy_multiplier = 0.45
	var picket := BoxMesh.new()
	picket.size = Vector3(0.09, 0.85, 0.05)
	var sides := [
		[Vector3(-half, 0, -half), Vector3(half, 0, -half)],
		[Vector3(half, 0, -half), Vector3(half, 0, half)],
		[Vector3(-half, 0, half), Vector3(-half, 0, -half)],
		# The front, either side of a 1.6 m gate gap.
		[Vector3(half, 0, half), Vector3(0.8, 0, half)],
		[Vector3(-0.8, 0, half), Vector3(-half, 0, half)],
	]
	for pair: Array in sides:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var n := maxi(1, int(round(a.distance_to(b) / 0.42)))
		for i in n + 1:
			var p := a.lerp(b, float(i) / float(n))
			var mi := MeshInstance3D.new()
			mi.mesh = picket
			mi.material_override = mat
			mi.position = p + Vector3(0, _ground(p) + 0.38, 0)
			mi.rotation.y = atan2(b.x - a.x, b.z - a.z) + PI * 0.5
			add_child(mi)
		for h in [0.25, 0.6]:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(0.05, 0.07, a.distance_to(b))
			rail.mesh = rm
			rail.material_override = mat
			var m := (a + b) * 0.5
			rail.position = m + Vector3(0, _ground(m) + h, 0)
			rail.rotation.y = atan2(b.x - a.x, b.z - a.z)
			add_child(rail)
		# Solid: the player walks round the fence, not through it.
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.PROPS
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.12, 1.0, a.distance_to(b))
		cs.shape = box
		var m2 := (a + b) * 0.5
		cs.position = m2 + Vector3(0, _ground(m2) + 0.5, 0)
		cs.rotation.y = atan2(b.x - a.x, b.z - a.z)
		body.add_child(cs)
		add_child(body)


## THE VALLEY'S OWN FLOWERS ALONG HER FENCE (owner, 2026-12-18: the round "lollipop" flowers
## "look like shit"). The RnL rose bushes and flower clusters the town's beds use, with a low
## bush in each back corner; the stem-and-ball flowers below stay only as the fallback for a
## build without the RnL props.
const BED_KEY := "rnl_ponyville_flower_cluster_01_medium"
const CORNER_KEY := "rnl_ponyville_bush3_small"


func _rnl_meshes() -> Dictionary:
	var rnl: Object = get_parent().get("rnl_world") if get_parent() != null else null
	if rnl == null:
		return {}
	var m: Variant = rnl.get("lib_meshes")
	return m if m is Dictionary else {}


## A bush in each back corner, a border of flowers along the back and side fences, and a few
## of the town's flower-cluster patches.
func _bed(size: float, meshes: Dictionary) -> bool:
	for k in [BED_KEY, CORNER_KEY]:
		if not meshes.has(k):
			return false
	var half := size * 0.5 - 0.45
	var rng := RandomNumberGenerator.new()
	rng.seed = 7151
	# [position, yaw, key, scale]
	var items: Array = []
	items.append([Vector3(-half + 0.2, 0, -half + 0.2), 0.0, CORNER_KEY, 0.009])
	items.append([Vector3(half - 0.2, 0, -half + 0.2), 1.3, CORNER_KEY, 0.009])
	for i in 3:
		items.append([Vector3(lerpf(-half + 1.5, half - 1.5, float(i) / 2.0), 0, -half + 0.45), rng.randf() * TAU, BED_KEY, 0.0055])
	for sx in [-1.0, 1.0]:
		for i in 2:
			items.append([Vector3(sx * (half - 0.45), 0, lerpf(-half + 1.7, half - 1.2, float(i))), rng.randf() * TAU, BED_KEY, 0.0055])
	# A cottage border of the meadow's own five-petal flowers (ground_cover.gd) along the back
	# and side fences, in small mixed drifts.
	var spots: Array[Vector3] = []
	var t := -half + 0.7
	while t < half - 0.6:
		spots.append(Vector3(t, 0, -half + 0.25))
		t += 0.32
	for sx in [-1.0, 1.0]:
		t = -half + 0.7
		while t < half - 0.5:
			spots.append(Vector3(sx * (half - 0.25), 0, t))
			t += 0.32
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = GroundCoverScript._flower_mesh()
	mm.instance_count = spots.size() * 2
	for i in spots.size():
		var colour: Color = BORDER[int(float(i) / 3.0) % BORDER.size()]
		for j in 2:
			var p: Vector3 = spots[i] + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
			var sc := rng.randf_range(1.15, 1.5)
			mm.set_instance_transform(i * 2 + j, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc),
				p + Vector3(0, _ground(p) - 0.01, 0)))
			mm.set_instance_color(i * 2 + j, colour)
	var bed := MultiMeshInstance3D.new()
	bed.name = "FlowerBorder"
	bed.multimesh = mm
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)
	for e: Array in items:
		var p: Vector3 = e[0] + Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06))
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[e[2]]
		mi.scale = Vector3.ONE * float(e[3]) * rng.randf_range(0.92, 1.08)
		mi.rotation.y = float(e[1]) + rng.randf_range(-0.08, 0.08)
		mi.position = p + Vector3(0, _ground(p) - 0.03, 0)
		add_child(mi)
	return true


## Flowers along the inside of the back and side fences: a stem and a round head each.
func _flowers(size: float) -> void:
	if _bed(size, _rnl_meshes()):
		return
	var half := size * 0.5 - 0.45
	var stem := CylinderMesh.new()
	stem.top_radius = 0.02
	stem.bottom_radius = 0.025
	stem.height = 0.42
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.36, 0.66, 0.3)
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 7151
	var spots: Array[Vector3] = []
	for i in 9:
		spots.append(Vector3(lerpf(-half, half, float(i) / 8.0), 0, -half))
	for i in 5:
		spots.append(Vector3(-half, 0, lerpf(-half + 0.7, half - 0.4, float(i) / 4.0)))
		spots.append(Vector3(half, 0, lerpf(-half + 0.7, half - 0.4, float(i) / 4.0)))
	for i in spots.size():
		var p := spots[i] + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		var y := _ground(p)
		var s := MeshInstance3D.new()
		s.mesh = stem
		s.material_override = stem_mat
		s.position = p + Vector3(0, y + 0.21, 0)
		add_child(s)
		var h := MeshInstance3D.new()
		h.mesh = head
		var hm := StandardMaterial3D.new()
		hm.albedo_color = FLOWERS[i % FLOWERS.size()]
		h.material_override = hm
		h.position = p + Vector3(0, y + 0.47, 0)
		add_child(h)


## HER, at home: a real pony body on a short leash in the middle of the yard. Never catchable:
## not the spawner's (so not the hunt's), not penned (so the beam declines her: wild ponies are
## not beamable), and calm (`display_only` keeps her from bolting from the player).
func _place_pony(inst: PonyInstance) -> void:
	# At the middle, so the middle is her leash's anchor (pen.gd's own trick).
	pony = show_pony(self, inst, to_global(Vector3(0, _ground(Vector3.ZERO) + 0.2, 0)))
	# Whoever was sent wears it, here too.
	Worn.put_on(pony)


## A pony to look at: never caught, never beamed, never in the hunt.
static func show_pony(on: Node3D, inst: PonyInstance, at: Vector3) -> Node3D:
	var p: Node3D = PonyScene.instantiate()
	p.name = "YardPony"
	p.set_meta(&"display_only", true)
	p.collision_layer = LayersScript.PONY
	p.collision_mask = LayersScript.PONY_WALKABLE
	var detection := p.get_node_or_null("DetectionArea") as Area3D
	if detection != null:
		detection.collision_layer = 0
		detection.collision_mask = 0
	p.roam_radius = SunnyAcresScript.YARD_ROAM
	p.position = on.to_local(at)
	on.add_child(p)
	p.adopt(inst)
	return p
