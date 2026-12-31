extends "res://scenes/test/lag_map.gd"
## TURNED ROUND FAST, AND A CUT TO SOMEPONY BEHIND YOU (systems/unseen.gd): the first pictures after each, one by one. Hooves on
## the ground, nopony in the shape she was made in, no mane flying.
##   look.sh <tag> unseen_film UNSEEN_DONE 999   -- --people [--day=16]     f_<n>_<what>_<frames after>.jpg     UNSEEN_DONE
const Shot := preload("res://scenes/test/shot_image.gd")
var _out := ""
var _n := 0


func _snap(what: String, after: int) -> void:
	await Shot.drawn()
	var img := Shot.of(root)
	if _out != "":
		img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/f_%04d.jpg" % [_out, _n], 0.9)
	print("UNSEEN %04d %s +%d, %d rest" % [_n, what, after, ranch.get_node(^"Unseen").get("resting")])
	_n += 1


## Pictures of the frames that come now: 0 is the first after the turn or the cut.
func _strip(what: String) -> void:
	var at := 0
	for f: int in [0, 1, 2, 4, 12]:
		while at < f:
			await process_frame
			at += 1
		await _snap(what, f)
		at += 1


func _run() -> void:
	_out = String(args.get("frames", ""))
	args["only"] = "none"
	args["film"] = "1"
	await super._run()


func _count_all(when: String) -> void:
	super._count_all(when)
	if when != "settled":
		return
	Cinematic.shared(self).skip()
	paused = false
	var yaw := rig.global_rotation.y
	for turn in 4:
		# (Two seconds one way, then round in a flick of the mouse.)
		await _hold("film", 2.0)
		yaw += PI
		rig.call("reset_look", yaw)
		await _strip("turn %d" % turn)
	await _at(Vector3(2, 0, -4))
	await _hold("film", 6.0)
	# A lens somewhere else, on whoever is behind yours: townsfolk, and somepony in a story.
	var cam := root.get_camera_3d()
	var own := Camera3D.new()
	own.fov = 40.0
	ranch.add_child(own)
	var done := 0
	for b: Object in (ranch.get_node(^"Unseen").get("_all") as Array).duplicate():
		if done >= 5 or not bool(b.get("rests")) or not bool(b.get("clip_rests")) or not is_instance_valid(b.get("root")):
			continue
		var who := b.get("root") as Node3D
		if not who.is_visible_in_tree() or who.global_position.distance_to(player.global_position) > 90.0:
			continue
		done += 1
		own.global_position = who.global_position + Vector3(1.9, 1.5, 2.6)
		own.look_at(who.global_position + Vector3(0, 0.95, 0))
		own.make_current()
		await _strip("cut to %s" % who.get_parent().name)
		cam.make_current()
		await _hold("film", 1.0)
	print("UNSEEN_DONE")
	quit()
