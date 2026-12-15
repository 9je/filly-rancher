extends Node3D
## THE FAMILY'S YARD (Act One, Day 2; docs/CORE_LOOP.md "The Depot arc"): the first pony you
## placed, happy in her new home in town. A white picket ring with a gate gap toward the road,
## a few flowers, and her: display only (never catchable, never beamed, never in the hunt),
## idling and grazing on a short leash. Where it stands is SunnyAcres.YARD_AT (old-map frame,
## through RnlLayout.home()). ranch.gd builds and removes it (_refresh_sunny()).

const LayersScript := preload("res://world/collision_layers.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const SunnyAcresScript := preload("res://systems/sunny_acres.gd")

const PICKET := Color(0.97, 0.96, 0.92)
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


## Flowers along the inside of the back and side fences: a stem and a round head each.
func _flowers(size: float) -> void:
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
	# Added at the middle so the middle is her leash's anchor (pen.gd's own trick).
	p.position = Vector3(0, _ground(Vector3.ZERO) + 0.2, 0)
	add_child(p)
	p.adopt(inst)
	pony = p
