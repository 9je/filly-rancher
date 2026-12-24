extends SceneTree
## WHAT EACH PRESET HOLDS ON THE CARD, in the valley, at the window's size. On the GPU.
##   -s res://scenes/test/quality_mem.gd      QMEM_DONE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	for i in 240:
		await process_frame
	print("QMEM card %s small=%s" % [RenderingServer.get_video_adapter_name(), Settings.small_card(RenderingServer.get_video_adapter_name())])
	var st := Settings.new()
	for q in [2, 1, 0, 2]:
		st.quality = q
		st.apply_graphics(root, false)
		for i in 90:
			await process_frame
		print("QMEM quality=%d size=%s vram=%.0f tex=%.0f buf=%.0f MB" % [q, root.size,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0])
	print("QMEM_DONE")
	quit()
