class_name RegionFence
extends Node3D
## THE RING AROUND A LOCKED REGION. A regular polygon of rails and posts standing
## RING_MARGIN outside the region's own radius, with one segment carrying a gate whose leaf
## is the only collider a permit removes. Built from primitives the way game/world/pen.gd
## builds a paddock, and for the same reason: nothing under game/assets/converted/ is in
## git, so a fence made of models would not exist on a CI checkout (docs/ci.md section 4).
##
## LAYERS, AND WHY THIS IS NOT A PADDOCK GATE. Rails and posts are PROPS, so the player,
## every pony and the camera's spring arm all see them. The leaf is PROPS *and* PEN_GATE
## while shut and nothing at all while open, which is deliberately the opposite policy to
## game/world/pen.gd's gateway. A paddock's leaf is PEN_GATE alone because it has to be a
## wall to a pony and a doorway to a farmer forever. A region's leaf is a LOCK: shut, it
## must stop everybody, including the player, because stopping HER is the entire point of a
## permit; open, it must stop nobody, because the ponies who live inside are held there by
## game/scripts/pony_leash.gd and a border that kept turning them back would be doing the
## leash's job badly and invisibly.
##
## THE COLLIDER DOES NOT SWING. The leaf's bars hang under a hinge that rotates, so the gate
## visibly opens; its collision shape is a child of a body that never moves, and set_open()
## changes that body's LAYER instead. game/test/test_pen_gate.gd learned this the hard way
## for paddocks: a collider parented to the thing it is drawn on turns every animation frame
## into a hole in the fence.
##
## Preloaded BY PATH by its consumers, never by this `class_name`, per the convention
## documented at the top of game/scripts/pony_rig.gd.

const LayersScript := preload("res://world/collision_layers.gd")
const PenScript := preload("res://world/pen.gd")

## How many sides the ring is drawn with. 28 is enough that the polygon reads as a circle
## from inside it and few enough that a big region does not cost hundreds of boxes.
const SEGMENTS := 28
## How far outside the region's radius the fence stands. The rim of a region is where its
## grass blends and where a ZoneMarker drops ponies; a fence post landing in that band would
## put timber in the middle of the meadow it is supposed to edge.
const RING_MARGIN := 3.0
## The clear width of the gateway. A segment of a big region's ring is far wider than a gate
## has any business being, so the leaf is capped at this and the rest of that segment is
## ordinary rail.
const GATE_WIDTH := 4.0
## How far the leaf swings, and how fast. Only the bars move; see the header.
const GATE_OPEN_DEGREES := 95.0
const GATE_SWING_DEGREES_PER_SECOND := 140.0

var _region: RegionData
var _ground := Callable()
var _rails: StaticBody3D
## Every post and rail of the ring, gathered into one mesh (see _commit_mesh).
var _post_st: SurfaceTool
var _rail_st: SurfaceTool
var _gate: StaticBody3D
var _hinge: Node3D
var _open := false
## Degrees the leaf is currently swung open by, walked toward its target in _process().
var _angle := 0.0
## The bearing of the gate segment, kept so the swing does not have to re-derive it.
var _gate_yaw := 0.0
## The middle of the gateway, in this node's own space.
var _gate_local := Vector3.ZERO
## The rail ring of old. Off in the game; tests of the ring itself turn it on.
var walls := false


var _hop_wall: StaticBody3D


func configure(region: RegionData, ground_sampler: Callable) -> void:
	_region = region
	_ground = ground_sampler


func region() -> RegionData:
	return _region


## The ring's radius about the region's centre.
func ring_radius() -> float:
	return _region.radius + RING_MARGIN


## The middle of the gateway in world space, pushed `off` metres out from the ring along the
## bearing to it (negative: in). The guide's trail aims here to walk her through the gate
## rather than over the rails (game/world/ranch.gd's walkable_aim(), item 27).
func gate_point(off: float = 0.0) -> Vector3:
	var g: Vector3 = to_global(_gate_local) if is_inside_tree() else _gate_local
	var out := g - Vector3(_region.centre.x, g.y, _region.centre.y)
	return g + out.normalized() * off if out.length_squared() > 0.0001 else g


## Ground height under an XZ point, or the y = 0 plane when nobody handed us a sampler (which
## is what game/test/test_region_fence.gd does, and what a fence built before the terrain
## would see).
func _y(x: float, z: float) -> float:
	return float(_ground.call(x, z)) if _ground.is_valid() else 0.0


## Build the ring. The gate goes on the segment whose midpoint bearing is closest to the
## region's gate_yaw_degrees, so a region can point its entrance at the road.
##
## A REBUILD DOES NOT RE-LOCK A BOUGHT REGION. Whether the gate is open is a fact about the
## save file, not about the geometry, so it is captured here and restored at the end; a ring
## rebuilt because the terrain under it changed would otherwise take the player's permit
## away, and the toast that sells it would be the only clue.
func build() -> void:
	var was_open := _open
	# Not move_toward()'s starting point but its finishing one: a gate that was already open
	# must come back open, not play a closing swing it never earned.
	_angle = GATE_OPEN_DEGREES if was_open else 0.0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_rails = StaticBody3D.new()
	_rails.name = "Rails"
	_rails.collision_layer = LayersScript.PROPS
	_rails.collision_mask = 0
	add_child(_rails)
	_hop_wall = StaticBody3D.new()
	_hop_wall.name = "HopWall"
	_hop_wall.add_to_group(&"region_wall")
	_hop_wall.collision_layer = LayersScript.PONY
	_hop_wall.collision_mask = 0
	add_child(_hop_wall)
	_gate = StaticBody3D.new()
	_gate.name = "Gate"
	_gate.collision_mask = 0
	add_child(_gate)
	_hinge = Node3D.new()
	_hinge.name = "GateHinge"
	add_child(_hinge)

	var ring: float = _region.radius + RING_MARGIN
	var centre := Vector3(_region.centre.x, 0.0, _region.centre.y)
	var gate_bearing := deg_to_rad(_region.gate_yaw_degrees)
	var gate_index := 0
	var best := TAU
	for i in range(SEGMENTS):
		var mid := (float(i) + 0.5) * TAU / float(SEGMENTS)
		var diff: float = absf(angle_difference(mid, gate_bearing))
		if diff < best:
			best = diff
			gate_index = i

	# NO RING ANY MORE (owner, 2026-12-22: "so many fences and bullshit read janky"): three rings of
	# rail cut straight through streets and houses. A shut region keeps its named arch on the road
	# and nothing else; its ponies stay out of sight until it is opened (ranch.gd _tick_shut_ponies).
	if not walls:
		var at := centre + Vector3(cos(gate_bearing), 0.0, -sin(gate_bearing)) * ring
		at.y = _y(at.x, at.z)
		_gate_yaw = gate_bearing
		_gate_local = at
		_gate_arch()
		set_open(was_open)
		return
	# The whole ring turned (half a side at most) so its gate stands exactly on its bearing, which
	# may be a bridge (N16).
	var turn := angle_difference((float(gate_index) + 0.5) * TAU / float(SEGMENTS), gate_bearing)
	var post_mat := PenScript._material_static(PenScript.POST_COLOR)
	var rail_mat := PenScript._material_static(PenScript.RAIL_COLOR)
	_post_st = SurfaceTool.new()
	_post_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rail_st = SurfaceTool.new()
	_rail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(SEGMENTS):
		var a0 := float(i) * TAU / float(SEGMENTS) + turn
		var a1 := float(i + 1) * TAU / float(SEGMENTS) + turn
		var p0 := centre + Vector3(cos(a0), 0.0, -sin(a0)) * ring
		var p1 := centre + Vector3(cos(a1), 0.0, -sin(a1)) * ring
		p0.y = _y(p0.x, p0.z)
		p1.y = _y(p1.x, p1.z)
		_post(p0, post_mat)
		if i == gate_index:
			_gate_segment(p0, p1, rail_mat, post_mat)
		else:
			_follow_ground(p0, p1, rail_mat, post_mat, 0)
	_commit_mesh(post_mat, rail_mat)
	_gate_arch()
	set_open(was_open)


## ONE MESH FOR THE RING, not one per post and rail: a ring was 113 meshes, and the four rings
## were 452 shadow casters, a third of every frame's draw calls (scenes/test/perf.gd
## exp=casters). The colliders stay one box apiece; only the drawing is merged.
func _commit_mesh(post_mat: StandardMaterial3D, rail_mat: StandardMaterial3D) -> void:
	var mesh := ArrayMesh.new()
	_post_st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, post_mat)
	_rail_st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, rail_mat)
	var mi := MeshInstance3D.new()
	mi.name = "RingMesh"
	mi.mesh = mesh
	_rails.add_child(mi)
	ToonStyler.style(mi, &"prop", {})
	_post_st = null
	_rail_st = null


## A STRAIGHT RAIL ACROSS A ROUND HILL (docs/MAP_AUDIT.md M9): a segment is 5 to 8 m long, and
## on the Night Meadow's steep crown the ground between two posts bulged up through the rails
## or fell away under them, which read from the valley as a broken fence. A segment whose
## middle is off the ground by more than FOLLOW_TOLERANCE is split at an extra post, up to
## FOLLOW_DEPTH times, so the ring hugs the hill. Flat ground keeps one rail per segment.
const FOLLOW_TOLERANCE := 0.22
const FOLLOW_DEPTH := 3


func _follow_ground(p0: Vector3, p1: Vector3, rail_mat: StandardMaterial3D,
		post_mat: StandardMaterial3D, depth: int) -> void:
	var mid := (p0 + p1) * 0.5
	var gy := _y(mid.x, mid.z)
	var q0 := (p0 * 3.0 + p1) * 0.25
	var q1 := (p0 + p1 * 3.0) * 0.25
	var off := maxf(absf(gy - mid.y), maxf(absf(_y(q0.x, q0.z) - q0.y), absf(_y(q1.x, q1.z) - q1.y)))
	if depth >= FOLLOW_DEPTH or off <= FOLLOW_TOLERANCE:
		_rail_segment(p0, p1, rail_mat)
		return
	mid.y = gy
	_post(mid, post_mat)
	_follow_ground(p0, mid, rail_mat, post_mat, depth + 1)
	_follow_ground(mid, p1, rail_mat, post_mat, depth + 1)


## One post, sunk POST_BURY into the ground so a slope never shows daylight under it, the
## same trick game/world/pen.gd's posts use.
func _post(at: Vector3, mat: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(PenScript.POST_SIZE, PenScript.FENCE_HEIGHT + PenScript.POST_BURY,
		PenScript.POST_SIZE)
	var pos := at + Vector3(0.0, (PenScript.FENCE_HEIGHT - PenScript.POST_BURY) * 0.5, 0.0)
	# Round timber with a domed cap, the paddock's own (pen.gd _timber_mesh()).
	var r := PenScript.POST_SIZE * 0.62
	_post_st.append_from(PenScript.timber_shape(&"post", r, box.size.y), 0, Transform3D(Basis(), pos))
	_post_st.append_from(PenScript.timber_shape(&"cap", r, 0.0), 0,
		Transform3D(Basis(), pos + Vector3(0, box.size.y * 0.5, 0)))
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = box.size
	shape.shape = col
	shape.position = pos
	_rails.add_child(shape)


## Three rails from `p0` to `p1`, drawn and made solid on the PROPS body. They follow the
## ground by tilting between the two posts rather than by stepping, so a ring crossing a
## hillside stays a fence rather than a row of gaps.
func _rail_segment(p0: Vector3, p1: Vector3, mat: StandardMaterial3D) -> void:
	var span := p1 - p0
	var length := span.length()
	var mid := (p0 + p1) * 0.5
	var yaw := atan2(-span.z, span.x)
	var pitch := -atan2(span.y, Vector2(span.x, span.z).length())
	for h: float in PenScript.RAIL_HEIGHTS:
		var box := BoxMesh.new()
		box.size = Vector3(length, PenScript.RAIL_THICKNESS, PenScript.RAIL_DEPTH)
		var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw, pitch)), mid + Vector3(0.0, h, 0.0))
		# A rounded pole laid along the segment, the paddock's own rail.
		_rail_st.append_from(PenScript.timber_shape(&"rail", PenScript.RAIL_DEPTH * 0.6, length), 0,
			xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = box.size
		shape.shape = col
		shape.transform = xf
		_rails.add_child(shape)
	# NO HOPPING THE RING (friends build 2026-12-18: a gallop and a hop cleared the orchard's
	# rails on its downhill side). An unseen wall along the segment, on its own body on the
	# PONY layer: the player and ponies collide with it, the camera arm does not (it probes
	# WORLD | CANOPY), so walking along a fence never pulls the camera in.
	var wall := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(length, 10.0, 0.3)
	wall.shape = wb
	wall.transform = Transform3D(Basis.from_euler(Vector3(0.0, yaw, pitch)), mid + Vector3(0.0, 4.0, 0.0))
	_hop_wall.add_child(wall)


## The gateway. The leaf hangs on the hinge at `p0` and is GATE_WIDTH wide at most; whatever
## is left of the segment beyond it is ordinary rail, so the doorway is the same size at
## every region however big the ring around it is.
func _gate_segment(p0: Vector3, p1: Vector3, mat: StandardMaterial3D,
		post_mat: StandardMaterial3D) -> void:
	var span := p1 - p0
	var length := span.length()
	var leaf: float = minf(GATE_WIDTH, length)
	var yaw := atan2(-span.z, span.x)
	_gate_yaw = yaw
	_hinge.position = p0
	# Not simply `yaw`: build() may be restoring a gate that was already standing open, and
	# a leaf that snapped shut for one frame would read as the permit lapsing.
	_hinge.rotation.y = yaw + deg_to_rad(-_angle)

	var leaf_mat := PenScript._material_static(PenScript.GATE_COLOR)
	for h: float in PenScript.RAIL_HEIGHTS:
		var box := BoxMesh.new()
		box.size = Vector3(leaf, PenScript.RAIL_THICKNESS, PenScript.RAIL_DEPTH)
		box.material = leaf_mat
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.position = Vector3(leaf * 0.5, h, 0.0)
		_hinge.add_child(mesh)

	# ONE SOLID SLAB rather than three bars: the bars are what you look at, but a pony
	# nosing at a shut gate should meet a gate and not the gap between its rails.
	_gate_local = p0 + span.normalized() * (leaf * 0.5)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(leaf, PenScript.FENCE_HEIGHT, PenScript.RAIL_DEPTH)
	shape.shape = col
	shape.position = _gate_local + Vector3(0.0, PenScript.FENCE_HEIGHT * 0.5, 0.0)
	shape.rotation.y = yaw
	_gate.add_child(shape)

	if length - leaf > 0.01:
		# The cap applied, so this segment is part gate and part fence. The junction gets a
		# post of its own: without one the leftover rail starts in mid-air, and the leaf has
		# nothing to shut against.
		var junction := p0 + span.normalized() * leaf
		_post(junction, post_mat)
		_rail_segment(junction, p1, mat)


## A GATE YOU CAN FIND (2026-12-22; owner 2026-12-20: "impossible to find the entrance"): two tall
## posts, a beam across them, the place's name hung from it and its price under that. It was three
## darker rails in a ring of rails. It goes when the ring goes.
const ARCH_HEIGHT := 4.3
const PlaceSignScript := preload("res://world/place_sign.gd")


func _gate_arch() -> void:
	if _region.permit_cost <= 0:
		return
	var arch := Node3D.new()
	arch.name = "GateArch"
	arch.add_to_group(&"gate_arch")
	add_child(arch)
	arch.position = _gate_local
	# Its own +Z looks out of the region, at whoever walks up.
	var out := _gate_local - Vector3(_region.centre.x, _gate_local.y, _region.centre.y)
	arch.rotation.y = atan2(out.x, out.z)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = PlaceSignScript.WOOD
	var half := GATE_WIDTH * 0.5 + 0.12
	for x: float in [-half, half]:
		var p := arch.position + arch.basis * Vector3(x, 0, 0)
		var foot := _y(p.x, p.z) - _gate_local.y - 0.5
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.17
		cm.bottom_radius = 0.22
		cm.height = ARCH_HEIGHT - foot
		cm.radial_segments = 10
		post.mesh = cm
		post.material_override = dark
		post.position = Vector3(x, (ARCH_HEIGHT + foot) * 0.5, 0)
		arch.add_child(post)
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.16
	bm.bottom_radius = 0.16
	bm.height = GATE_WIDTH + 1.5
	bm.radial_segments = 10
	beam.mesh = bm
	beam.material_override = dark
	beam.rotation.z = PI * 0.5
	beam.position = Vector3(0, ARCH_HEIGHT - 0.05, 0)
	arch.add_child(beam)
	var board: Node3D = PlaceSignScript.new()
	board.name = "Name"
	arch.add_child(board)
	board.call("build", _region.display_name, PlaceSignScript.Icon.STAR, 3.5, 0.72, 0.0, true)
	board.position = Vector3(0, ARCH_HEIGHT - 0.62, 0)
	var price: Node3D = PlaceSignScript.new()
	price.name = "Price"
	arch.add_child(price)
	price.call("build", str(_region.permit_cost), PlaceSignScript.Icon.COIN, 1.5, 0.5, 0.0, true)
	price.position = Vector3(0, ARCH_HEIGHT - 1.4, 0)
	for m in arch.get_children():
		if m is MeshInstance3D:
			ToonStyler.style(m, &"prop", {})


## Unlock or lock the border. The layer IS the lock: see the header on why the collider does
## not move and why an open gate is open to ponies as well.
## BOUGHT MEANS GONE (owner, playtest 2026-12-20 M6/M7: "the gated areas we built kind of
## suck, especially there's one that's on a hill and it's impossible to find the entrance... get
## rid of the fences completely after they buy the area with some sort of cutscene"). An open
## region has no fence at all: posts, rails, gate and the ponies' hop wall are all switched off.
## `sink` lowers the whole ring into the ground over SINK_SECONDS first (the reveal shot).
const SINK_SECONDS := 2.4
const SINK_DEPTH := 3.2


func set_open(open: bool, sink: bool = false) -> void:
	var was := _open
	_open = open
	if open and not was and sink and is_inside_tree():
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - SINK_DEPTH, SINK_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_gone.bind(true))
	else:
		_gone(open)
	_open_gate_leaf(open)


func _gone(open: bool) -> void:
	visible = not open
	for body: StaticBody3D in [_rails, _hop_wall]:
		if body != null:
			for c in body.get_children():
				if c is CollisionShape3D:
					(c as CollisionShape3D).disabled = open
	if _gate != null:
		for c in _gate.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = open


func _open_gate_leaf(open: bool) -> void:
	if _gate != null:
		_gate.collision_layer = 0 if open else (LayersScript.PEN_GATE | LayersScript.PROPS)
	# A swing just started (or the target moved out from under a finished one): wake
	# _process() back up. It puts itself back to sleep once the leaf settles.
	var target: float = GATE_OPEN_DEGREES if _open else 0.0
	if not is_equal_approx(_angle, target):
		set_process(true)


func is_open() -> bool:
	return _open


## The middle of the gateway in world space, for the toast that offers the permit and for
## the probe that decides whether the player is standing at it.
func gate_position() -> Vector3:
	return global_transform * _gate_local if is_inside_tree() else _gate_local


func gate_body() -> StaticBody3D:
	return _gate


func _process(delta: float) -> void:
	if _hinge == null:
		set_process(false)
		return
	var target: float = GATE_OPEN_DEGREES if _open else 0.0
	if is_equal_approx(_angle, target):
		# Settled: nothing left to animate, so stop paying for a per-frame callback on a
		# ring that just stands there most of the game. set_open() wakes this back up.
		set_process(false)
		return
	_angle = move_toward(_angle, target, GATE_SWING_DEGREES_PER_SECOND * delta)
	_hinge.rotation.y = _gate_yaw + deg_to_rad(-_angle)
