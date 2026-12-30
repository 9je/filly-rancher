extends GutTest
## G9 (owner playtest 2026-12-20): a won pony walking home "will just get stuck on the wall and
## run in place, or run along the side of a wall until she gets off of it and then runs in a
## line". With the valley's navigation mesh (world/pony_nav.gd) she walks round: these put a
## wall, and a fenced pen, between a following pony and her spot, and check that she gets there
## in good time, walking (no set-down hop), and never stands getting nowhere for long.

const PonyScene := preload("res://actors/pony/pony.tscn")
const PonyNavScript := preload("res://world/pony_nav.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const TEMPLATE := preload("res://data/ponies/pokeypierce.tres")

## A window this long with less than STILL_MOVE metres walked is "running in place".
const STILL_WINDOW := 1.0
const STILL_MOVE := 0.5

var _world: Node3D
var _nav: Node


func before_all() -> void:
	PonyTraits.quirks_enabled = false


func after_all() -> void:
	PonyTraits.quirks_enabled = true


func before_each() -> void:
	_world = Node3D.new()
	add_child_autofree(_world)
	_box(Vector3(0.0, -0.5, 0.0), Vector3(80.0, 1.0, 80.0), LayersScript.TERRAIN)


func _box(at: Vector3, size: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = at
	_world.add_child(body)


## Bake the test world's mesh and wait for it to be on the map.
func _bake() -> void:
	_nav = PonyNavScript.new()
	_world.add_child(_nav)
	_nav.call("setup", _world)
	var waited := 0
	while not PonyNavScript.is_ready() and waited < 600:
		await wait_physics_frames(1)
		waited += 1
	assert_true(PonyNavScript.is_ready(), "the navigation mesh baked")


func _follower(at: Vector3) -> Pony:
	var data: PonyData = TEMPLATE.duplicate()
	data.personality = PonyData.Personality.BOLD
	var pony: Pony = PonyScene.instantiate()
	pony.position = at
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	_world.add_child(pony)
	pony.setup(data)
	pony.set("race", &"earth")
	# Whom she watches: far off, so the step-round-him rule plays no part.
	var watch := Node3D.new()
	_world.add_child(watch)
	watch.position = Vector3(35.0, 0.0, 35.0)
	pony.start_following(watch)
	return pony


## Walk her to `goal` for at most `budget` seconds. Returns the time she arrived (-1 if not),
## the longest stretch she got nowhere, and the biggest single-frame jump.
func _walk(pony: Pony, goal: Vector3, budget: float) -> Dictionary:
	var t := 0.0
	var dt := 1.0 / 60.0
	var window_from := pony.global_position
	var window_t := 0.0
	var still := 0.0
	var worst_still := 0.0
	var jump := 0.0
	var last := pony.global_position
	while t < budget:
		pony.follow_point(goal, 0.0)
		await wait_physics_frames(1)
		t += dt
		var p := pony.global_position
		jump = maxf(jump, Vector2(p.x - last.x, p.z - last.z).length())
		last = p
		window_t += dt
		if window_t >= STILL_WINDOW:
			var moved := Vector2(p.x - window_from.x, p.z - window_from.z).length()
			still = still + window_t if moved < STILL_MOVE else 0.0
			worst_still = maxf(worst_still, still)
			window_from = p
			window_t = 0.0
		if Vector2(goal.x - p.x, goal.z - p.z).length() < 1.0:
			gut.p("walk: arrived %.2f s, longest still %.1f s, biggest step %.2f m, routes %d"
				% [t, worst_still, jump, pony.routes_planned])
			return {"arrived": t, "still": worst_still, "jump": jump}
	gut.p("walk: did not arrive in %.0f s, longest still %.1f s" % [budget, worst_still])
	return {"arrived": -1.0, "still": worst_still, "jump": jump}


## A wall 16 m wide and 3 m tall square across the straight line: she goes round its end.
func _wall_world() -> void:
	_box(Vector3(0.0, 1.5, 0.0), Vector3(16.0, 3.0, 0.4), LayersScript.PROPS)


func test_without_the_mesh_the_wall_does_stop_her() -> void:
	# The control: the wall really is in the way of the straight line (the old walk).
	_wall_world()
	await wait_physics_frames(2)
	var pony := _follower(Vector3(0.0, 0.2, -6.0))
	var r := await _walk(pony, Vector3(0.0, 0.0, 6.0), 8.0)
	assert_eq(float(r["arrived"]), -1.0, "the straight line does not get past the wall")


func test_she_walks_round_a_wall() -> void:
	_wall_world()
	await _bake()
	var pony := _follower(Vector3(0.0, 0.2, -6.0))
	var r := await _walk(pony, Vector3(0.0, 0.0, 6.0), 12.0)
	# Round the end is about 2 x sqrt(8.6^2 + 6^2) = 21 m; at her follow pace (3 m/s and up)
	# that is 7 s at the outside.
	assert_gt(float(r["arrived"]), 0.0, "she gets round the wall (%s)" % r)
	assert_lt(float(r["arrived"]), 10.0, "in good time (%s)" % r)
	assert_lt(float(r["still"]), 1.5, "never long getting nowhere (%s)" % r)
	assert_lt(float(r["jump"]), 0.5, "walked, not set down (%s)" % r)
	assert_lt(int(pony.routes_planned), 6, "a route asked for a few times, not every tick")


## A 10 x 10 m paddock of rails round her, its 3 m gap on the side AWAY from her spot: she
## walks out of the gap and round the fence to the far side.
func test_she_walks_out_of_a_pen_and_round_it() -> void:
	var h := 1.4
	var half := 5.0
	_box(Vector3(0.0, h * 0.5, half), Vector3(2.0 * half, h, 0.3), LayersScript.PROPS)  # far side
	_box(Vector3(-half, h * 0.5, 0.0), Vector3(0.3, h, 2.0 * half), LayersScript.PROPS)
	_box(Vector3(half, h * 0.5, 0.0), Vector3(0.3, h, 2.0 * half), LayersScript.PROPS)
	# The near side, with a 3 m gap in the middle.
	_box(Vector3(-3.25, h * 0.5, -half), Vector3(3.5, h, 0.3), LayersScript.PROPS)
	_box(Vector3(3.25, h * 0.5, -half), Vector3(3.5, h, 0.3), LayersScript.PROPS)
	await _bake()
	var pony := _follower(Vector3(0.0, 0.2, 2.0))
	var goal := Vector3(0.0, 0.0, 12.0)
	var r := await _walk(pony, goal, 15.0)
	# Out of the gap and round a corner: about 4 + 7 + 6 + 8 = 25 m.
	assert_gt(float(r["arrived"]), 0.0, "she gets out of the pen and round it (%s)" % r)
	assert_lt(float(r["arrived"]), 12.0, "in good time (%s)" % r)
	assert_lt(float(r["still"]), 1.5, "never long getting nowhere (%s)" % r)
	assert_lt(float(r["jump"]), 0.5, "walked, not set down (%s)" % r)


## Near her spot, no mesh is asked for: the line at the player's heels is the straight walk.
func test_near_her_spot_she_walks_straight() -> void:
	await _bake()
	var pony := _follower(Vector3(0.0, 0.2, 0.0))
	var r := await _walk(pony, Vector3(0.0, 0.0, 3.0), 4.0)
	assert_gt(float(r["arrived"]), 0.0, "she arrives")
	assert_eq(int(pony.routes_planned), 0, "no route for a step at heel")


## The recital's chairs and stage went up long after the world was parsed (LINE_STUCK, human_days.gd, 2026-12-29).
func test_what_is_put_up_later_is_walked_round_too() -> void:
	await _bake()
	await wait_physics_frames(6)
	assert_almost_eq(_long(), 16.0, 0.6, "nothing in the way yet")
	_box(Vector3(0, 1.5, 0), Vector3(1.0, 3.0, 16.0), LayersScript.PROPS)
	_nav.call("look", 9999)
	_nav.set("_todo", _world.get_children())
	assert_true((_nav.get("_late") as Dictionary).is_empty(), "seen once: it may be some game's own")
	_nav.set("_seen", {})
	_nav.call("look", 9999)
	_nav.set("_seen", {})
	_nav.set("_todo", _world.get_children())
	_nav.call("look", 9999)
	assert_eq((_nav.get("_late") as Dictionary).size(), 1)
	await _nav.baked
	await wait_physics_frames(4)
	assert_gt(_long(), 20.0, "round it")
	var wall: Node = null
	for n in _world.get_children():
		if n is StaticBody3D and n.is_in_group(PonyNavScript.LATE_GROUP):
			wall = n
	wall.free()
	_nav.set("_since_late", 999.0)
	_nav.set("_seen", {})
	_nav.set("_todo", _world.get_children())
	_nav.call("look", 9999)
	await _nav.baked
	await wait_physics_frames(4)
	assert_almost_eq(_long(), 16.0, 0.6, "gone, and the way is open again")


## The way across, in meters along the ground.
func _long() -> float:
	var way := PonyNavScript.route(Vector3(-8, 0, 0), Vector3(8, 0, 0))
	var sum := 0.0
	for i in range(1, way.size()):
		sum += Vector2(way[i].x - way[i - 1].x, way[i].z - way[i - 1].z).length()
	return sum
