extends SceneTree
## EVERY SCRIPT, LOADED IN ONE ENGINE (tools/parse_sweep.sh): the engine prints a Parse Error or
## Compile Error for each one it refuses. The list comes as a file of res:// paths.
##   -- --list=<abs file>      PARSED <n>


func _initialize() -> void:
	var list := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--list="):
			list = a.substr(7)
	var n := 0
	for path in FileAccess.get_file_as_string(list).split("\n", false):
		var s := ResourceLoader.load(path) as GDScript
		# A script that did not compile has no methods, constants or base to give.
		if s == null or s.get_instance_base_type() == &"":
			print("PARSE_FAIL ", path)
		n += 1
	print("PARSED ", n)
	quit()
