extends SceneTree
## WHICH PART OF A QUALITY STEP REBUILDS THE PIPELINES (lag 1A: AUTO_QUALITY's step to Medium froze a
## cold PC 654 ms and halved its fps for ten seconds, perf_cold.gd). Each setting that
## Settings.apply_graphics changes from High to Medium to Low, changed by itself.
##   STEP <what> surface draw spec      STEP_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _now() -> Array[int]:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))]


func _try(what: String, does: Callable) -> void:
	var a := _now()
	does.call()
	for i in 45:
		await process_frame
	var b := _now()
	print("STEP %-28s surface=+%d draw=+%d spec=+%d mesh=+%d" % [what, b[0] - a[0], b[1] - a[1], b[2] - a[2], b[3] - a[3]])


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(ranch.get("_world") as Object).call("set_elapsed", 200.0)
	var vp := root.get_viewport()
	var rb := ranch.find_child("RenderBudget", true, false)
	var sun := ranch.get_node("Sun") as DirectionalLight3D
	var env: Environment = (ranch.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	print("STEP_AT scale=%.2f msaa=%d aa=%d shadows=%s mode=%d glow=%s" % [vp.scaling_3d_scale, vp.msaa_3d, vp.screen_space_aa, sun.shadow_enabled, sun.directional_shadow_mode, env.glow_enabled])
	await _try("nothing", func() -> void: pass)
	await _try("nothing again", func() -> void: pass)
	# The game's own steps, as auto_quality.gd takes them, before the parts by themselves.
	var own: Settings = ranch.get("_settings")
	print("STEP_AUTO ", own.quality_auto, " quality ", own.quality)
	while own.quality > Settings.Quality.LOWEST:
		await _try("AUTO to %s" % Settings.quality_name(own.quality - 1), func() -> void:
			own.quality -= 1
			own.apply_graphics(vp, false))
	await _try("lod threshold 2", func() -> void: vp.mesh_lod_threshold = 2.0)
	await _try("shadow filter hard", func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD))
	await _try("shadow atlas 4096", func() -> void: RenderingServer.directional_shadow_atlas_set_size(4096, true))
	await _try("two splits", func() -> void: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	await _try("render budget medium", func() -> void: rb.call("set_quality", 1))
	await _try("3D scale 0.85", func() -> void: vp.scaling_3d_scale = 0.85)
	await _try("one split", func() -> void: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL)
	await _try("shadow atlas 2048", func() -> void: RenderingServer.directional_shadow_atlas_set_size(2048, true))
	await _try("render budget low", func() -> void: rb.call("set_quality", 0))
	await _try("3D scale 0.67", func() -> void: vp.scaling_3d_scale = 0.67)
	await _try("FXAA", func() -> void: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA)
	await _try("glow off", func() -> void: env.glow_enabled = false)
	await _try("MSAA off (known)", func() -> void: vp.msaa_3d = Viewport.MSAA_DISABLED)
	print("STEP_DONE")
	quit()
