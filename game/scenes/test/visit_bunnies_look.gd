extends "res://scenes/test/visit_ingame.gd"
## THE BUNNY PYRAMID, FROM TWO SIDES: visit_ingame.gd with a second lens on the player from the other
## side of the landings, saved beside each frame as <out>/side/f<frame>.jpg.
##   gpu run: -s res://scenes/test/visit_bunnies_look.gd -- --out=/abs --only=fluttershy_bunnies --every=3
var side_view: SubViewport
var side_cam: Camera3D


func _grab() -> void:
	super._grab()
	if saving == "" or player == null or Engine.get_process_frames() % every != 0:
		return
	if side_view == null:
		side_view = SubViewport.new()
		side_view.size = Vector2i(640, 360)
		side_view.world_3d = root.world_3d
		root.add_child(side_view)
		side_cam = Camera3D.new()
		side_cam.fov = 40.0
		side_view.add_child(side_cam)
		DirAccess.make_dir_recursive_absolute(out.path_join("side"))
	var on := _landing()
	side_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var f := -player.global_basis.z
	f.y = 0.0
	f = f.normalized()
	# In front of her and to the camera's far side, looking back along her.
	var r := f.cross(Vector3.UP)
	var at := player.global_position + Vector3(0, 1.0, 0)
	side_cam.look_at_from_position(at + f * 2.8 - r * 3.0 + Vector3(0, 1.0, 0), at + Vector3(0, 0.4, 0))
	side_view.get_texture().get_image().save_jpg(out.path_join("side/f%08d.jpg" % Engine.get_process_frames()), 0.85)


## from the fall on (shot 17, the glide in being shot 0).
func _landing() -> bool:
	for l: String in Cinematic.shot_log:
		if l.begins_with("CIN_SHOT 17 "):
			return Cinematic.is_playing()
	return false
