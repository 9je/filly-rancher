extends Node
## PONIES WALK ROUND THINGS (owner playtest 2026-12-20, G9: "If she's behind a wall she'll just
## get stuck on the wall and run in place, or run along the side of a wall until she gets off
## of it and then runs in a line. They're really dumb in how they navigate").
##
## A won pony makes her own way to the pen yard, often from the far side of the valley, and she
## used to walk a straight line at it: into the Market's wall, along a region's fence ring, into
## a pen. This bakes ONE navigation mesh over the valley from the world's own colliders (the same
## shapes she collides with), on a private navigation map, and Pony asks it for a route
## (route()) whenever she has somewhere far to be. Nothing else in the game uses navigation.
##
## WHAT IT COSTS, AND WHERE (measured headless on the owner's machine, 2026-12-20).
##   * At boot, once: parsing the static world's colliders, about 0.19 s inside the loading
##     screen. Kept as source geometry (about 80 MB: RnL's prop trimeshes are most of it), so a
##     rebake never parses it again.
##   * The bake runs on a WorkerThreadPool thread, about 1.3 s for the whole valley at BAKE_CELL;
##     until it lands, route() answers empty and ponies walk the old straight line.
##   * A rebake (a pen built or knocked down, a region gate opened, a decoration bought) parses
##     only the dynamic roots (pens, region rings, decorations), 4 to 7 ms on the main thread,
##     and bakes on the worker again; the old mesh serves until the new one lands.
##   * Per pony: one map_get_path() when she sets out and again when her goal moves on or she
##     stalls (throttled in Pony): 1.4 ms on average across the valley, 4.5 ms at the worst
##     seen. Between routes, steering along one costs about 16 us a tick. No physics queries.

## WHAT IS AN OBSTACLE: whatever a pony collides with that stands still -- TERRAIN (the ground,
## and its slopes and cliffs past MAX_SLOPE), PROPS (buildings, trees, rocks, rails, a shut
## region gate) and PONY-layer statics (a region ring's hop wall). A PADDOCK'S GATE LEAF
## (PEN_GATE alone) is left out: to the mesh it is a doorway, because a pony handed to a walk
## out of her pen (the Depot crate) goes through it, and a follower going into one is led by
## the player's own trail, not by a route.

const LayersScript := preload("res://world/collision_layers.gd")

## The walkable valley: the map-edge walls stand at x -129..139, z -133..121 (ranch.gd's
## terrain), with a little slack.
const BAKE_BOUNDS := AABB(Vector3(-132.0, -40.0, -136.0), Vector3(274.0, 120.0, 260.0))
const BAKE_CELL := 0.3
## Every agent size below is a whole number of cells, or the bake warns and rounds.
const BAKE_CELL_HEIGHT := 0.125
## Her capsule is 0.42 m; the long body past it wants a little more room at a corner.
const AGENT_RADIUS := 0.6
const AGENT_HEIGHT := 1.375
const MAX_CLIMB := 0.25
const MAX_SLOPE := 40.0
## Mesh-space colliders: see the header.
const OBSTACLES := LayersScript.TERRAIN | LayersScript.PROPS | LayersScript.PONY
## The direct children of the world root whose colliders change during play.
const DYNAMIC_ROOTS: Array[StringName] = [&"Plots", &"Regions", &"Decor", &"Pump"]
const STATIC_GROUP := &"pony_nav_static"
const DYNAMIC_GROUP := &"pony_nav_dynamic"
## A burst of changes (a pen built is a dozen nodes entering the tree) is one rebake.
const REBAKE_DEBOUNCE := 0.6

## WHAT A STORY PUTS DOWN LATER (the recital's chairs and stage, the cabinet, the balloon, 2026-12-29: four ponies in four days
## stood caught between those chairs, human_days.gd LINE_STUCK at (-82, 18) and (-82, 25)). The world is parsed once, at boot, and
## nothing put up after that was on the mesh. So the tree is walked, LOOKS nodes a frame, over and over: a solid thing that was not
## there at boot and has stood through two walks (a game's own things have not) is an obstacle from then on, till it goes.
const LATE_GROUP := &"pony_nav_late"
const LOOKS := 150
const LOOK_AGAIN := 12.0
const LATE_APART := 45.0

## The live navigation map, or an invalid RID while there is no mesh on it yet. Static, so a
## pony asks without a path to the ranch (and a test pony with no ranch simply gets nothing).
static var _map := RID()
static var _ready_map := false
static var _synced := false

var _region := RID()
var _root: Node3D
var _static_src: NavigationMeshSourceGeometryData3D
## The running bake's WorkerThreadPool task, or -1; it writes its mesh into _out.
var _task := -1
var _out := {}
var _rebake_in := -1.0
## Times of the last bake, for the report and the tests: parse (main thread) and bake (worker).
var last_parse_ms := 0.0
var last_bake_ms := 0.0
var last_dynamic_parse_ms := 0.0
var bakes := 0
signal baked
## Bodies that were parsed at boot, by instance id.
var _known := {}
var _todo: Array = []
var _rest := LOOK_AGAIN
var _since_late := LATE_APART
## {id: where, on} of this walk, of the last, and of what is on the mesh.
var _seen := {}
var _seen_last := {}
var _late := {}


## True once a mesh is on the map and the map has synced it.
static func is_ready() -> bool:
	if not _ready_map:
		return false
	# Asked by every far walker every tick: once the map has synced, it stays synced (a rebake
	# swaps the region's mesh, the old one serving until then), so the server is asked once.
	if not _synced:
		_synced = _map.is_valid() and NavigationServer3D.map_get_iteration_id(_map) > 0
	return _synced


## A route from `from` to `to` over the valley's mesh, corner to corner (empty when there is no
## mesh yet). Its last point is the reachable point nearest `to`, which is `to` itself unless
## that lies off the mesh (in a pen, inside a prop).
static func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	if not is_ready():
		return PackedVector3Array()
	var way := NavigationServer3D.map_get_path(_map, from, to, true)
	# RIGHT ACROSS THE VALLEY (her barn to the beach) the engine gives up after 4096 polygons and ends at whatever cliff was nearest by then
	# (2026-12-31). Only those far ones are looked for again, to the end; a pony coming along behind you never is.
	if way.is_empty() or from.distance_squared_to(to) < FAR_WAY * FAR_WAY or Vector2(way[-1].x - to.x, way[-1].z - to.z).length() < 3.0:
		return way
	var ask := NavigationPathQueryParameters3D.new()
	ask.map = _map
	ask.start_position = from
	ask.target_position = to
	ask.path_search_max_polygons = 0
	var got := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(ask, got)
	return got.path


const FAR_WAY := 90.0


## Start: parse the world under `root` and bake. Call once the world is built and seated.
func setup(root: Node3D) -> void:
	_root = root
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_map = NavigationServer3D.map_create()
	_ready_map = false
	_synced = false
	NavigationServer3D.map_set_cell_size(_map, BAKE_CELL)
	NavigationServer3D.map_set_cell_height(_map, BAKE_CELL_HEIGHT)
	NavigationServer3D.map_set_up(_map, Vector3.UP)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	var t0 := Time.get_ticks_usec()
	_static_src = NavigationMeshSourceGeometryData3D.new()
	_tag_roots()
	NavigationServer3D.parse_source_geometry_data(_settings(STATIC_GROUP), _static_src, _root)
	for b: Node in _root.find_children("*", "StaticBody3D", true, false):
		_known[b.get_instance_id()] = true
	last_parse_ms = (Time.get_ticks_usec() - t0) / 1000.0
	_bake()
	set_physics_process(true)


func _exit_tree() -> void:
	# A bake still running holds our source geometry: let it finish before the map goes.
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
		_region = RID()
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_map = RID()
	_ready_map = false
	_synced = false


## Something that blocks ponies changed (a pen, a gate, a decoration): bake again shortly.
func request_rebake() -> void:
	if _root == null:
		return
	_rebake_in = REBAKE_DEBOUNCE
	set_process(true)


func _ready() -> void:
	set_process(_task >= 0 or _rebake_in >= 0.0)
	set_physics_process(_static_src != null)


func _physics_process(delta: float) -> void:
	_since_late += delta
	if _todo.is_empty():
		_rest -= delta
		if _rest > 0.0 or _root == null or not _root.is_inside_tree():
			return
		_rest = LOOK_AGAIN
		_seen = {}
		_todo = _root.get_children()
	look(LOOKS)


## So many nodes of the walk; at its end, what has stood through two of them goes on the mesh.
func look(nodes: int) -> void:
	for i in nodes:
		if _todo.is_empty():
			break
		# (Untyped: freed since it was put on the list, it may not even be held in a typed name.)
		var n: Variant = _todo.pop_back()
		if not is_instance_valid(n) or not (n as Node).is_inside_tree() or n is CharacterBody3D or (n as Node).is_in_group(DYNAMIC_GROUP):
			continue
		if n is StaticBody3D and not _known.has((n as Node).get_instance_id()):
			_note(n as StaticBody3D)
		if (n as Node).get_child_count() > 0:
			_todo.append_array((n as Node).get_children())
	if _todo.is_empty():
		_walked()


func _note(b: StaticBody3D) -> void:
	if b.collision_layer & OBSTACLES == 0 or not BAKE_BOUNDS.has_point(b.global_position) \
			or b.get_shape_owners().size() == 0 or (b.get_shape_owners() as Array).all(func(o: int) -> bool: return b.is_shape_owner_disabled(o)):
		return
	_seen[b.get_instance_id()] = b.global_position.snappedf(0.5)


func _walked() -> void:
	var lasting := {}
	for id: int in _seen:
		if _seen_last.get(id, Vector3.INF) == _seen[id]:
			lasting[id] = _seen[id]
	_seen_last = _seen
	if lasting == _late or _since_late < LATE_APART:
		return
	_since_late = 0.0
	for id: int in _late:
		if not lasting.has(id) and is_instance_id_valid(id):
			(instance_from_id(id) as Node).remove_from_group(LATE_GROUP)
	for id: int in lasting:
		if is_instance_id_valid(id):
			(instance_from_id(id) as Node).add_to_group(LATE_GROUP)
	_late = lasting
	request_rebake()


## Polls a running bake (the worker never touches the scene; the mesh goes on the map here,
## on the main thread) and counts down a requested rebake.
func _process(delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_landed()
	if _rebake_in >= 0.0:
		_rebake_in -= delta
		if _rebake_in < 0.0:
			_bake()
	if _task < 0 and _rebake_in < 0.0:
		set_process(false)


func _settings(group: StringName) -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = OBSTACLES
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nm.geometry_source_group_name = group
	nm.cell_size = BAKE_CELL
	nm.cell_height = BAKE_CELL_HEIGHT
	nm.agent_radius = AGENT_RADIUS
	nm.agent_height = AGENT_HEIGHT
	nm.agent_max_climb = MAX_CLIMB
	nm.agent_max_slope = MAX_SLOPE
	nm.filter_baking_aabb = BAKE_BOUNDS
	# A LEDGE IS NOT A WAY ON. RnL's plazas, stages and ramps are low trimesh platforms (0.3 to
	# 0.7 m) whose edges her capsule cannot step up; walkable-by-slope, they drew routes over the
	# lip and she stood pressed against it (probe, 2026-12-20). Spans beside a drop bigger than
	# MAX_CLIMB are left out of the mesh, so a route goes round a platform or up its ramp.
	nm.filter_ledge_spans = true
	nm.filter_low_hanging_obstacles = true
	nm.filter_walkable_low_height_spans = true
	return nm


## Every direct child of the root is static or dynamic (see DYNAMIC_ROOTS).
func _tag_roots() -> void:
	for c in _root.get_children():
		var dynamic := false
		for prefix: StringName in DYNAMIC_ROOTS:
			# A rebuilt layer can come back as "Decor2" while the old one is still queued out.
			if String(c.name).begins_with(prefix):
				dynamic = true
		var want := DYNAMIC_GROUP if dynamic else STATIC_GROUP
		var other := STATIC_GROUP if dynamic else DYNAMIC_GROUP
		if c.is_in_group(other):
			c.remove_from_group(other)
		if not c.is_in_group(want):
			c.add_to_group(want)


func _bake() -> void:
	if _root == null or not _root.is_inside_tree():
		return
	if _task >= 0:
		# One bake at a time; the change lands in the next.
		_rebake_in = maxf(_rebake_in, 0.05)
		set_process(true)
		return
	var t0 := Time.get_ticks_usec()
	_tag_roots()
	var dyn := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_settings(DYNAMIC_GROUP), dyn, _root)
	var late := NavigationMeshSourceGeometryData3D.new()
	if not _late.is_empty():
		NavigationServer3D.parse_source_geometry_data(_settings(LATE_GROUP), late, _root)
	last_dynamic_parse_ms = (Time.get_ticks_usec() - t0) / 1000.0
	var stat := _static_src
	var nm := _settings(STATIC_GROUP)
	var out := _out
	out.clear()
	_task = WorkerThreadPool.add_task(func() -> void:
		var b0 := Time.get_ticks_usec()
		var src := NavigationMeshSourceGeometryData3D.new()
		src.merge(stat)
		src.merge(dyn)
		src.merge(late)
		NavigationServer3D.bake_from_source_geometry_data(nm, src)
		out["mesh"] = nm
		out["ms"] = (Time.get_ticks_usec() - b0) / 1000.0, false, "pony_nav bake")
	set_process(true)


func _landed() -> void:
	if not is_inside_tree() or not _region.is_valid() or not _out.has("mesh"):
		return
	last_bake_ms = float(_out["ms"])
	bakes += 1
	NavigationServer3D.region_set_navigation_mesh(_region, _out["mesh"])
	_ready_map = true
	baked.emit()
