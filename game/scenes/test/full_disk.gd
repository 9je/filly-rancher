extends SceneTree
## Run by test/test_friend_log.gd with a limit on how big a file may get: what a full disk does to a write halfway through.
##   -- <folder>     DISK short=<true> long=<false>
const Log := preload("res://systems/friend_log.gd")


func _init() -> void:
	var to := OS.get_cmdline_user_args()[0] + "/log.txt"
	print("DISK short=%s long=%s" % [Log.put(to, "the good one"), Log.put(to, "x".repeat(200000))])
	quit()
