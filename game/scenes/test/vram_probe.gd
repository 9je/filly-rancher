extends SceneTree
## Playtest 2026-12-07 crashes (GTX 1660, 6 GB): how much video memory the ranch uses after
## boot, after a walk-around of frames, and after the catch card's stage is built.
##   -s res://scenes/test/vram_probe.gd -- --out=<dir>
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _mb(info: int) -> float:
	return RenderingServer.get_rendering_info(info) / 1048576.0


func _report(tag: String) -> void:
	print("VRAM %s total=%.0f MB textures=%.0f MB buffers=%.0f MB" % [tag,
		_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		_mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		_mb(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)])


func _run() -> void:
	var ranch: Node = await Boot.boot(self, Boot.FIXTURE, Vector2i(1920, 1080))
	_report("boot")
	for i in 600:
		await process_frame
	_report("after_600_frames")
	await Boot.shot(self, out.path_join("vram.png"), 10)
	_report("end")
	print("VRAM_OK")
	quit()
