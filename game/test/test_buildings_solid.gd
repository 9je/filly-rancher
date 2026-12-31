extends GutTest
## NOBODY GETS INSIDE A BUILDING (PT2; playtest 2026-11-05 items 31, 41, 43, 68). Every shell
## left its doorway open, so the player walked into the Depot's hollow model, it rained inside,
## she fell off its floor and could not get out; the camera followed her into the Market; a
## townspony stood half inside the Palace. No building on the map is entered on foot (the
## Palace's hall is its own room, reached by Ranch.enter_palace), so every doorway is sealed,
## and anybody who ends up inside a footprint anyway is set down outside the door.

const RanchScene := preload("res://world/ranch.tscn")
const LayersScript := preload("res://world/collision_layers.gd")


func _buildings(ranch: Node) -> Array[Building]:
	var out: Array[Building] = []
	for n: Node in ranch.find_children("*", "StaticBody3D", true, false):
		if n is Building:
			out.append(n)
	return out


func test_every_doorway_stops_a_walker() -> void:
	var ranch = RanchScene.instantiate()
	add_child_autofree(ranch)
	await wait_physics_frames(4)
	var bs := _buildings(ranch)
	assert_gt(bs.size(), 4, "the map's buildings were found")
	var space: PhysicsDirectSpaceState3D = ranch.get_world_3d().direct_space_state
	for b in bs:
		if b.door_width <= 0.001:
			continue
		# From the ramp's top, toward the middle of the room, at a pony's chest.
		var from: Vector3 = b.to_global(Vector3(0, Building.FLOOR_TOP + 1.0, b.depth * 0.5 + 0.6))
		var to: Vector3 = b.to_global(Vector3(0, Building.FLOOR_TOP + 1.0, 0))
		var q := PhysicsRayQueryParameters3D.create(from, to, LayersScript.PROPS)
		var hit := space.intersect_ray(q)
		assert_false(hit.is_empty(), "%s's doorway is shut to a walker" % b.name)
		if not hit.is_empty():
			assert_eq(hit.collider, b, "%s's own doorway stops her" % b.name)


func test_anyone_inside_a_building_is_set_down_outside_its_door() -> void:
	var ranch = RanchScene.instantiate()
	add_child_autofree(ranch)
	await wait_physics_frames(4)
	for b in _buildings(ranch):
		var inside: Vector3 = b.to_global(Vector3(0.3, Building.FLOOR_TOP, -0.2))
		assert_true(b.contains_point(inside), "%s knows its own middle" % b.name)
		var out: Vector3 = Building.rescue_point(inside)
		assert_ne(out, Vector3.INF, "%s offers a way out" % b.name)
		assert_false(b.contains_point(out), "%s's way out is outside it" % b.name)
		assert_lt(out.distance_to(b.global_position), maxf(b.width, b.depth) + 4.0,
			"%s's way out is beside it, not across the map" % b.name)
	assert_eq(Building.rescue_point(Vector3(5000, 0, 5000)), Vector3.INF, "open ground needs no rescue")


func test_the_player_put_inside_the_depot_is_out_within_a_second() -> void:
	var ranch = RanchScene.instantiate()
	add_child_autofree(ranch)
	await wait_physics_frames(4)
	var depot: Building = null
	for b in _buildings(ranch):
		if b.name == "Depot":
			depot = b
	assert_not_null(depot)
	var player: Node3D = ranch.player
	player.global_position = depot.to_global(Vector3(0, Building.FLOOR_TOP + 0.2, 0))
	await wait_physics_frames(75)
	assert_false(depot.contains_point(player.global_position), "she is outside the Depot again")


## THE WALLS ARE WHERE THEY ARE DRAWN (playtest 2026-12-07 item 24: "depot outside wall
## hitboxes are big it makes you run into invisible walls"), and standing against one is
## outside the building (found 2026-12-09: pressed to the Farmhouse's back wall, the eave
## rectangle still counted her inside and she was rescued to the front door).
func test_walls_stand_on_the_model_and_leaning_on_one_is_outside() -> void:
	var ranch = RanchScene.instantiate()
	add_child_autofree(ranch)
	await wait_physics_frames(4)
	var space: PhysicsDirectSpaceState3D = ranch.get_world_3d().direct_space_state
	var fitted := 0
	for b in _buildings(ranch):
		var r: Rect2 = b.get("_walls_rect")
		if not r.has_area():
			continue
		fitted += 1
		var y := Building.FLOOR_TOP + 1.0
		# (A walk_in building's wall is the drawn one, a few cm in from its foundation's edge.)
		# A chest-height ray from past the eave hits the fitted back wall, not thin air.
		var q := PhysicsRayQueryParameters3D.create(b.to_global(Vector3(r.get_center().x, y, -b.depth * 0.5 - 1.0)),
			b.to_global(Vector3(r.get_center().x, y, 0.0)), LayersScript.PROPS)
		var hit := space.intersect_ray(q)
		assert_false(hit.is_empty(), "%s has a back wall" % b.name)
		if not hit.is_empty():
			assert_almost_eq(b.to_local(hit.position).z, r.position.y, 0.1 if b.walk_in else 0.05,
				"%s's back wall is where the model's is" % b.name)
		# Leaning on it (a capsule's radius out) is outside: no rescue to the door.
		var lean: Vector3 = b.to_global(Vector3(r.get_center().x, Building.FLOOR_TOP, r.position.y - 0.35))
		assert_false(b.contains_point(lean), "%s: against the back wall is outside" % b.name)
		assert_eq(Building.rescue_point(lean), Vector3.INF, "%s: no rescue from its back wall" % b.name)
	assert_gt(fitted, 2, "the model buildings fitted their walls")
