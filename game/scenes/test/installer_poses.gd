extends "res://scenes/test/installer_portraits.gd"
## THE INSTALLER'S PONIES, DOING THINGS (owner 2026-12-27: "i want the installer exe itself to be cuter and not just
## use the same fluttershy model everywhere fun and cute"). Each line of SHOTS is one pony in one clip with one face,
## on a transparent background. tools/installer/make_art.py makes the pictures of them.
##   gpu_run.sh ... -s res://scenes/test/installer_poses.gd --fixed-fps 60 -- --out=/abs/dir [--only=tag,tag]

## tag: [pony, clip, face, yaw (0 = to the lens, + = turned to the picture's right), how far into the clip (0 to 1), flying]
const SHOTS := {
	"derpy_fly": ["derpyhooves", "idle", "dazed_goofy", -35.0, 0.4, true],
	"bloom": ["applebloom", "rear", "grin", 25.0, 0.45, false],
	"sweetie": ["sweetiebelle", "hop", "laugh", 0.0, 0.45, false],
	"scoot": ["scootaloo", "jump", "cocky", -30.0, 0.45, false],
	"trixie_face": ["trixie", "idle", "smug", 4.0, 0.3, false],
	"octavia": ["octavia", "idle", "deadpan", -25.0, 0.4, false],
	"lyra": ["lyra", "sit", "grin", 20.0, 0.6, false],
	"bonbon": ["bonbon", "sit", "deadpan_warm", -20.0, 0.6, false],
	"maud": ["maudpie", "idle", "deadpan", -10.0, 0.3, false],
	"rd_jump": ["rainbowdash", "jump", "cocky", 25.0, 0.45, false],
	"pinkie_jump": ["pinkiepie", "jump", "laugh", -12.0, 0.45, false],
	"aj_jump": ["applejack", "jump", "grin", -25.0, 0.45, false],
	"rarity_jump": ["rarity", "jump", "wince", 20.0, 0.5, false],
	"twi_jump": ["twilight", "jump", "gasp", -20.0, 0.5, false],
	"shy_cower": ["fluttershy", "cower", "worried", 20.0, 0.6, false],
	"derpy_face": ["derpyhooves", "look", "dazed_goofy", 15.0, 0.3, false],
}


func _run() -> void:
	_build_stage()
	await _frames(5)
	for tag: String in SHOTS:
		if _only.is_empty() or tag in _only:
			await _pose(tag, SHOTS[tag])
	print("INSTALLER_POSES_DONE out=", _out)
	quit(0)


func _pose(tag: String, s: Array) -> void:
	var a := StageActor.spawn(_stage, StringName(s[0]), Vector3.ZERO, 180.0 + float(s[3]))
	if a.life != null:
		a.life.process_mode = Node.PROCESS_MODE_DISABLED
	a.acting.blink_interval = Vector2(1000.0, 1000.0)
	a.acting.set("_blink_left", 1000.0)
	a.express(StringName(s[2]), 0.0)
	a.set_yaw(180.0 + float(s[3]))
	await _frames(10)
	var box := _bounds(a)
	var tall := box.size.y
	if s[5] and a.flight != null:
		a.flight.amount = 1.0
	if a.anim == null or not a.anim.has_animation(s[1]):
		print("INSTALLER_POSES no clip ", tag)
	var clip := a.anim.get_animation(s[1])
	clip.loop_mode = Animation.LOOP_NONE
	a.anim.play(s[1], 0.0)
	# (The lens a little above her back, the same for everypony: head to hooves with room for a jump.)
	var at := Vector3(0, tall * 0.62, 0)
	var from := at + Vector3(0, tall * 0.35, tall * 5.2)
	await _frames(maxi(1, roundi(clip.length * float(s[4]) * 60.0)))
	a.anim.pause()
	await _snap(tag, from, at, 24.0)
	print("INSTALLER_POSE %s length=%.2f tall=%.2f" % [tag, clip.length, tall])
	a.queue_free()
	await _frames(2)
