extends SceneTree
## Every dream, one picture each, and one of two together.  look.sh <tag> dream_book DREAM_DONE 1
const Dream := preload("res://ui/dream.gd")
const Shot := preload("res://scenes/test/shot_image.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	var n := 0
	var all: Array = Dream.OF.keys().map(func(k: StringName) -> Array: return [k])
	all.append([&"tide_beach", &"strays"])
	for ids: Array in all:
		var d: CanvasLayer = Dream.new()
		root.add_child(d)
		d.show_for(ids)
		for i in 75:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := Shot.of(root)
		img.resize(960, 540)
		img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.9)
		n += 1
		d.queue_free()
		await process_frame
	print("DREAM_DONE")
	quit()
