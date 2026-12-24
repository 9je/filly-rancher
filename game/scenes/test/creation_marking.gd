extends SceneTree
## THE CHARACTER SCREEN, POKED (2026-12-24: "selecting a coat marking crashed the game"; "changing coat color
## in the hex editor is laggy"). Every kind and style puts on every marking with the screen's own calls; then a
## coat color is dragged for 60 frames. If it dies, the last MARK line says where.
##   MARK <race> <style> <marking>   DRAG coat worst= median=   CREATION_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _rss() -> float:
	var f := FileAccess.open("/proc/self/statm", FileAccess.READ)
	return f.get_line().get_slice(" ", 1).to_float() * 4096.0 / 1048576.0 if f != null else 0.0


func _run() -> void:
	var s: Node = (load("res://ui/creation_screen.tscn") as PackedScene).instantiate()
	root.add_child(s)
	await process_frame
	if s.has_method("open"):
		s.call("open", PlayerLook.new())
	for i in 20:
		await process_frame
	var look: Object = s.get("_look")
	var skip := OS.get_cmdline_user_args().has("--drag")
	for r in (0 if skip else 3):
		look.set("race", r)
		for style in PlayerLook.style_count(r):
			look.set("mane_style", style)
			for m in [1, 2, 3, 4, 0, 2]:
				print("MARK %d %d %d" % [r, style, m])
				s.call("set_marking", m)
				s.call("react")
				for k in 3:
					await process_frame
	print("DRAG before: video memory %.0f MB, memory %.0f MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, _rss()])
	for slot: StringName in [&"coat", &"mane", &"tail"]:
		var ms: Array[float] = []
		for i in 60:
			var t := Time.get_ticks_usec()
			for k in 3:  # a mouse reports several times a frame
				s.call("set_custom_colour", slot, Color.from_hsv((i * 3 + k) / 180.0, 0.6, 0.9))
			await process_frame
			ms.append((Time.get_ticks_usec() - t) / 1000.0)
		ms.sort()
		print("DRAG %s median=%.0f ms worst=%.0f ms, video memory %.0f MB, memory %.0f MB" % [slot, ms[30], ms[-1],
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, _rss()])
	print("CREATION_DONE")
	quit()
