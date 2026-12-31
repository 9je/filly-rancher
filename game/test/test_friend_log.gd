extends GutTest
## The log a friend can send (systems/friend_log.gd): the numbers are right, a slow frame says what was loading, an error is in it
## once however often it came, a crash is seen the time after and its end kept, and nothing in it says whose PC it is.

const Log := preload("res://systems/friend_log.gd")
const Notes := preload("res://systems/frame_notes.gd")
const NOTHING := {"pipelines": 0, "nodes": 0, "resources": 0, "new": {}, "did": ""}


class Farm:
	extends Node
	var boot_done := true


func before_each() -> void:
	Log.folder = OS.get_temp_dir().path_join("filly_friend_%d" % randi())


func after_each() -> void:
	for f in DirAccess.get_files_at(Log.folder):
		DirAccess.remove_absolute(Log.folder + "/" + f)
	DirAccess.remove_absolute(Log.folder)
	Log.folder = Log.FOLDER


func _log() -> Node:
	var l: Node = Log.new()
	add_child_autofree(l)
	l.notes = Notes.new()
	l.notes.at = "place meadow"
	return l


func _read() -> String:
	return FileAccess.get_file_as_string(Log.path())


func test_the_frames_of_a_place() -> void:
	var l := _log()
	for i in 980:
		l.on_frame(16.6, NOTHING)
	for i in 20:
		l.on_frame(60.2, NOTHING)
	l.write()
	var line := ""
	for t in _read().split("\n"):
		if t.contains("place meadow"):
			line = t
	assert_string_contains(line, "middle  16.8  99th  60.2  worst   60.2")
	assert_string_contains(line, "1000 frames")


func test_a_long_frame_says_what_was_loading() -> void:
	var l := _log()
	l.on_frame(90.0, NOTHING)
	assert_eq(l.long_ones, 0)
	l.on_frame(240.0, {"pipelines": 4, "nodes": 30, "resources": 7, "new": {"bush": 3}, "did": "read barn 80"})
	l.write()
	assert_string_contains(_read(), "FRAMES OVER 100 ms: 1")
	assert_string_contains(_read(), "place meadow, 4 shaders built, 30 new nodes, 7 new resources, loading: read barn 80, came: bush*3")


func test_ten_thousand_long_frames_stay_a_small_file() -> void:
	var l := _log()
	for i in 10000:
		l.on_frame(140.0, NOTHING)
		l.heard(2, "wrong %d" % i, "res://a.gd:%d f" % i)
	l.write()
	assert_lt(_read().length(), 60000)
	assert_string_contains(_read(), "ERRORS: 10000")


func test_an_error_once_and_how_often() -> void:
	var l := _log()
	for i in 3:
		l.heard(2, "Invalid call", "res://world/ranch.gd:12 _x")
	l.heard(1, "only a warning", "res://a.gd:1 f")
	l.write()
	assert_string_contains(_read(), "script error: Invalid call  (res://world/ranch.gd:12 _x)  x3")
	assert_false(_read().contains("only a warning"))


func test_a_real_error_is_heard() -> void:
	var l := _log()
	push_error("the hay is on fire")
	assert_push_error("the hay is on fire")
	await wait_physics_frames(3)
	assert_true(l.text().contains("the hay is on fire"), "through the engine's own ear")


## (It is gone from one moment to the next: nothing closes it.)
func _crash(l: Node) -> void:
	l.write()
	l._closed = true


func _older(bad: bool) -> Array:
	return Array(DirAccess.get_files_at(Log.folder)).filter(func(n: String) -> bool: return n.begins_with(Log.OLDER) and n.contains(Log.CRASH) == bad)


func test_closed_well_and_then_a_crash() -> void:
	var l := _log()
	l.close()
	assert_string_contains(_read(), Log.ENDED)
	var second := _log()
	assert_false(second.ended_badly)
	second.heard(2, "the last thing", "res://b.gd:3 g")
	_crash(second)
	var third := _log()
	assert_true(third.ended_badly)
	third.write()
	assert_string_contains(_read(), "ENDED WITHOUT CLOSING")
	assert_string_contains(_read(), "  |   0:00  script error: the last thing")
	third.close()
	assert_false(_log().ended_badly, "told once")
	assert_eq(_older(true).size(), 1, "and it stays, with a name that says so")


## The friend plays, quits, and starts the game again to look for the log (2026-12-31: it was gone).
func test_starting_again_to_look_for_it() -> void:
	var l := _log()
	for i in 100:
		l.on_frame(50.0, NOTHING)
	l.heard(2, "what we want to see", "res://b.gd:3 g")
	l.close()
	var again := _log()
	assert_string_contains(_read(), "what we want to see")
	assert_string_contains(_read(), "place meadow")
	again.close()
	_log()
	assert_eq(_older(false).size(), 2, "and each is a file of its own")
	assert_false(_read().contains("what we want to see"), "the one before, not all there ever were")
	var kept := ""
	for n: String in _older(false):
		kept += FileAccess.get_file_as_string(Log.folder + "/" + n)
	assert_string_contains(kept, "what we want to see")


func test_five_of_each_are_kept() -> void:
	_crash(_log())
	for i in 9:
		_log().close()
	assert_eq(_older(false).size(), 5)
	assert_eq(_older(true).size(), 1, "nine good runs do not push a crash out")
	for i in 7:
		_crash(_log())
	_log()
	assert_eq(_older(true).size(), 5)
	assert_eq(DirAccess.get_files_at(Log.folder).size(), 11, "and the one to send")
	assert_true(FileAccess.file_exists(Log.folder + "/SEND_THIS_filly_rancher_log.txt"))


## ui/update_card.gd starts the new copy and ends the old one from outside.
func test_an_update_is_no_crash() -> void:
	var old := _log()
	old.on_update(false, "The download didn't finish.")
	assert_string_contains(_read(), "STILL RUNNING")
	old.on_update(true)
	var new := _log()
	assert_false(new.ended_badly)
	var mine := _read()
	old.write()
	old.heard(2, "from the old one", "res://b.gd:3 g")
	old._process(5.0)
	assert_eq(_read(), mine, "the file is the new copy's now")
	assert_eq(_older(true).size(), 0)
	assert_true((load("res://systems/updater.gd") as GDScript).get_script_signal_list().any(func(d: Dictionary) -> bool: return d.name == "finished"))


## The new copy did not come up and the old game went on: whatever ends it now is not the update any more.
func test_a_crash_after_an_update_that_did_not_start() -> void:
	var l := _log()
	l.on_update(true)
	l._process(Log.HANDOVER + 1.0)
	assert_string_contains(_read(), "STILL RUNNING")
	_crash(l)
	assert_true(_log().ended_badly)


## The title screen has settings too, before there is a ranch or a log.
func test_the_folder_is_there_and_so_is_the_file() -> void:
	var was: Callable = Log.shell
	var asked := []
	Log.shell = func(p: String) -> int:
		asked.append(FileAccess.file_exists(p + "/" + Log.NAME))
		return OK
	assert_true(Log.open_folder())
	Log.shell = func(_p: String) -> int: return ERR_CANT_OPEN
	assert_false(Log.open_folder())
	Log.shell = was
	assert_eq(asked, [true], "the file is in it when it opens")
	var l := get_tree().root.get_node_or_null(^"FriendLog")
	assert_not_null(l, "and it goes on being written")
	assert_string_contains(_read(), "FILLY RANCHER LOG")
	if l != null:
		l.close()
		l.free()


## In a process of its own whose files may not grow past 64 KB: the write stops halfway, as it does on a full disk.
func test_a_full_disk_leaves_the_last_good_one() -> void:
	if OS.get_name() != "Linux":
		pass_test("needs a shell")
		return
	var dir := ProjectSettings.globalize_path(Log.folder)
	DirAccess.make_dir_recursive_absolute(dir)
	var out := []
	var sh := FileAccess.open(dir + "/run.sh", FileAccess.WRITE)
	sh.store_string("trap '' XFSZ\nulimit -f 64\nexec \"$1\" --headless --path \"$2\" -s res://scenes/test/full_disk.gd -- \"$3\"\n")
	sh.close()
	OS.execute("bash", [dir + "/run.sh", OS.get_executable_path(), ProjectSettings.globalize_path("res://"), dir], out, true)
	assert_string_contains(String(out[0]), "DISK short=true long=false")
	assert_eq(FileAccess.get_file_as_string(dir + "/log.txt"), "the good one")
	assert_false(FileAccess.file_exists(dir + "/log.txt.new"), "and nothing is left lying about")


func test_nothing_says_whose_it_is() -> void:
	var l := _log()
	l.heard(0, "Cannot open C:\\Users\\Berry Punch\\AppData\\Roaming\\x.cfg", "/home/berry/game/x.gd:3 f")
	l.heard(0, "Cannot open \"C:/Users/Berry/Desktop/filly.exe\"", "res://a.gd:1 f")
	l.heard(0, "in " + OS.get_user_data_dir() + "/settings.cfg", "res://a.gd:2 f")
	var t: String = l.text()
	assert_false(t.to_lower().contains("berry"), t)
	assert_false(t.contains(OS.get_user_data_dir()))
	for k in ["HOME", "USER", "HOSTNAME"]:
		var v := OS.get_environment(k)
		if v.length() > 2:
			assert_eq(RegEx.create_from_string("(?i)\\b" + v.replace("/", "\\/") + "\\b").search(t), null, k)
	assert_string_contains(t, "res://a.gd:1")


func test_writing_it_is_not_what_is_slow() -> void:
	var l := _log()
	for i in 200:
		l.on_frame(140.0, NOTHING)
		l.heard(2, "wrong %d" % i, "res://a.gd:%d f" % i)
	var t0 := Time.get_ticks_usec()
	l.write()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	gut.p("written in %.1f ms" % ms)
	assert_lt(ms, 60.0)
