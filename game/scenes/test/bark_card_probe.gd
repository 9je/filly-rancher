extends SceneTree
## Words that would lie under the prompt card go up over it (ui/hud.gd _clear_of_prompt).   BARKCARD how many of the heights tried were covered     BARKCARD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Bark := preload("res://ui/bark.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var hud: Node = ranch.get_node(^"HUD")
	ranch.set_process(false)
	hud.call("set_prompt", "E: talk to Old Fennel")
	var spot := Node3D.new()
	ranch.add_child(spot)
	var far := 0.0
	var under := {false: 0, true: 0}
	for on: bool in [false, true]:
		for i in 13:
			Bark.nopony_talks()
			var cam := root.get_camera_3d()
			var card: Control = hud.get("_prompt_card")
			var mid := card.position + card.size * 0.5 + Vector2(0, -60.0 + 10.0 * i)
			spot.global_position = cam.project_position(mid, 8.0) - Vector3(0, 2.55, 0)
			var l: Label3D = Bark.pop(spot, "CUTIE MARK CRUSADER PIG FEEDERS!", 3.0)
			for f in 60:
				await process_frame
				if not on:
					l.offset.y = 0.0
			var px: float = l.pixel_size * root.get_visible_rect().size.y * 0.5 / tan(deg_to_rad(root.get_camera_3d().fov) * 0.5)
			var size := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size) * px
			var c := root.get_camera_3d().unproject_position(l.global_position) - Vector2(0, l.offset.y * px)
			var box := Rect2(c - Vector2(size.x, size.y) * 0.5, Vector2(size.x, size.y))
			under[on] = int(under[on]) + int(card.visible and box.intersects(Rect2(card.position, card.size)))
			if on:
				far = maxf(far, l.offset.y * px)
			if i == 6:
				print("BARKCARD one: on %s words %s card %s offset %.0f" % [on, box, Rect2(card.position, card.size), l.offset.y])
			l.free()
	print("BARKCARD of 13 heights: %d covered as it was, %d now, moved %.0f px at most" % [under[false], under[true], far])
	print("BARKCARD_DONE")
	quit(0)
