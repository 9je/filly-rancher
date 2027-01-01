extends GutTest
## The Rainbow Factory's place (world/rainbow_factory.gd): it stands, the presses keep the beat, and
## there is ground all along the way through.
const Works := preload("res://world/rainbow_factory.gd")
const Probe := preload("res://scenes/test/factory_place_probe.gd")


func test_a_press_never_goes_through_the_belt_and_never_jumps() -> void:
	var was := Works.face_at(0.0)
	var whole := Works.BEAT * Works.PRESS_Z.size()
	for i in int(whole * 120.0) + 2:
		var y := Works.face_at(i / 120.0)
		assert_between(y, 1.3, 4.7)
		assert_lt(absf(y - was), 0.5, "a jump at %f" % (i / 120.0))
		was = y
	assert_almost_eq(Works.face_at(whole), Works.face_at(0.0), 0.001)


func test_one_press_is_down_at_each_beat() -> void:
	for beat in 5:
		var down := 0
		for i in 5:
			down += int(Works.face_at((beat - i) * Works.BEAT + 0.4) < 1.5)
		assert_eq(down, 1)


func test_the_whole_way_has_ground() -> void:
	var works := Works.new()
	add_child_autofree(works)
	works.setup(null, null)
	works.build()
	await wait_physics_frames(2)
	assert_eq(works._rams.size(), 5)
	var space := works.get_world_3d().direct_space_state
	var foot := Works.IN_Y
	for k in Probe.WAY.size() - 1:
		for t in 8:
			var a: Vector3 = Probe.WAY[k].lerp(Probe.WAY[k + 1], t / 8.0)
			var q := PhysicsRayQueryParameters3D.create(works.at(a.x, foot + 1.0, a.z), works.at(a.x, foot - 1.5, a.z))
			var hit := space.intersect_ray(q)
			assert_false(hit.is_empty(), "no ground at %s" % a)
			if hit.is_empty():
				return
			foot = (hit["position"] as Vector3).y - Works.ORIGIN.y
	assert_almost_eq(foot, Works.OFFICE_Y, 0.1)


func test_rooms() -> void:
	assert_eq(Works.room_at(Vector3(2.5, 2.8, 3)), "hall")
	assert_eq(Works.room_at(Vector3(2.5, 2.8, 15)), "coats")
	assert_eq(Works.room_at(Vector3(9, 0, 40)), "press")
	assert_eq(Works.room_at(Vector3(9, 0, 75)), "jars")
	assert_eq(Works.room_at(Vector3(0, 8.2, 70)), "office")


func test_the_factory_has_its_own_zone_and_no_tune() -> void:
	var sound: GDScript = load("res://systems/sound.gd")
	var ranch: GDScript = load("res://world/ranch.gd")
	var zones: Dictionary = sound.get("ZONE_BEDS")
	assert_true(zones.has(&"factory"))
	assert_eq(ranch.call("music_context", &"factory", false, false, false), &"hush")
	assert_eq(ranch.call("music_context", &"factory", true, false, false), &"hush")


func test_every_room_has_a_bed_level_and_every_sound_is_there() -> void:
	var snd: GDScript = load("res://world/factory_sound.gd")
	var node: Node3D = snd.new()
	add_child_autofree(node)
	node.setup(Works.PRESS_Z, Works.GUTTER_X)
	for room: String in Works.AIR:
		assert_true(snd.BEDS.has(room), room)
		node.tick(0.1, room, Vector3(0, 0, 40), 0.5)
		node.slam(0, room)
		node.lift(0, room)
	for p in node.get_children():
		assert_not_null(p.stream, "%s has a stream" % p.name)
	for id: String in node._beds:
		var s := (node._beds[id] as AudioStreamPlayer).stream as AudioStreamWAV
		assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD, id)
	node.hush()


func test_the_coat_room_is_drawn_when_a_scene_folds_the_strips_away() -> void:
	var works: Node3D = Works.new()
	add_child_autofree(works)
	var pony := CharacterBody3D.new()
	add_child_autofree(pony)
	works.call("setup", _ranch_double(), pony)
	works.call("build")
	works.set("inside", true)
	works.visible = true
	pony.global_position = works.at(0.0, 2.9, 26.0)
	var cam := Camera3D.new()
	works.add_child(cam)
	cam.global_position = works.at(0.0, 3.0, 34.0)
	cam.make_current()
	works._process(0.016)
	var coats: Node3D = works._rooms["coats"]
	assert_false(coats.visible, "behind the strips")
	assert_true(works._flap.is_visible_in_tree(), "and the strips are there to hide it")
	var strips: Array[Node] = works._flap.find_children("*", "GeometryInstance3D", true, false)
	assert_gt(strips.size(), 0)
	(strips[0] as GeometryInstance3D).visible = false
	works._process(0.016)
	assert_true(coats.visible, "no strips: the room, not the sky")


## Only what the factory asks of the ranch while you walk in it: a camera rig and a sky.
func _ranch_double() -> Node3D:
	var code := GDScript.new()
	code.source_code = "extends Node3D\nvar _rig: Node3D\nvar sky_rig: Node\nfunc set_room_air(_a: Dictionary) -> void:\n\tpass\n"
	code.reload()
	var ranch: Node3D = code.new()
	add_child_autofree(ranch)
	ranch.set("sky_rig", ranch)
	return ranch


## Every spot a pony gets to in there has ground under it.
func test_nowhere_in_it_do_you_fall_out() -> void:
	var works := Works.new()
	add_child_autofree(works)
	works.setup(null, null)
	works.build()
	await wait_physics_frames(3)
	var start: Vector3 = works.call("at", 2.5, 2.85, 2.0)
	var r: Dictionary = preload("res://test/holes.gd").find(works.get_world_3d().direct_space_state, start, CollisionLayers.WORLD | CollisionLayers.PROPS | CollisionLayers.PONY)
	gut.p("%d spots, whole %s, far end %.1f" % [r.spots, r.all, (r.open as Array).reduce(func(m: float, p: Vector3) -> float: return maxf(m, p.z), 0.0)])
	for h: Vector3 in r.holes:
		gut.p("HOLE %s" % (h - Works.ORIGIN).snappedf(0.1))
	assert_eq((r.holes as Array).size(), 0, "spots over nothing")
