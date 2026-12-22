extends SceneTree
## BLOOM, IN SEVERAL STRENGTHS. White things at Fluttershy's picnic by day (or at --time), each setting
## photographed from one spot.   --out=/abs [--phase=0..3]      GLOW_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const SETS := {
	"0_as_is": {},
	"1_off": {"glow_enabled": false},
	"2_bloom0": {"glow_bloom": 0.0},
	"3_thr3": {"glow_hdr_threshold": 3.0},
	"4_bloom0_thr3": {"glow_bloom": 0.0, "glow_hdr_threshold": 3.0},
	"5_softlight": {"glow_blend_mode": 2},
}
var _o := {"out": "", "phase": "1"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(_o.out)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["has_scoop", "met_fennel", "cine_fluttershy", "stray_met"]:
		story.call("set_flag", f)
	story.call("set_var", "stray_got", 3)
	var w: Object = ranch.get("_world")
	w.call("set_elapsed", 1200.0 + 330.0)
	w.call("pin", int(_o.phase), 0)
	ranch.get("sky_rig").call("apply_immediately", w)
	var player: Node3D = ranch.get("player")
	var camp: Vector3 = ranch.call("strays").call("camp_at")
	player.global_position = camp + Vector3(3.0, 0.4, 3.0)
	var d := camp - player.global_position
	((ranch.get("hunt").get("encounters") as Node).get("rig") as Node).call("reset_look", atan2(-d.x, -d.z))
	await Boot.frames(self, 90)
	var env: Environment = (root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	print("GLOW was enabled=%s" % env.glow_enabled)
	for tag: String in SETS:
		env.glow_enabled = true
		env.glow_bloom = 0.03
		env.glow_hdr_threshold = 1.8
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		for k: String in SETS[tag]:
			env.set(k, SETS[tag][k])
		await Boot.frames(self, 5)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_o.out, tag], 0.92)
	# And each preset's own picture, stepped down in play as systems/auto_quality.gd does it.
	var gs: Object = ranch.get("_settings")
	if gs == null:
		gs = root.get_node_or_null(^"Settings")
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for q: int in [2, 1, 0]:
		gs.set("quality", q)
		gs.call("apply_graphics", root, false)
		await Boot.frames(self, 20)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/9_q%d.jpg" % [_o.out, 2 - q], 0.92)
	print("GLOW_DONE")
	quit()
