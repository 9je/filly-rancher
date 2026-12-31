extends GutTest
## world/held_still.gd: the menu holds the game still, and the loops and waits of these files with it.
const HeldStill := preload("res://world/held_still.gd")
## The files of Appleloosa, Cloudsdale, the dragon, the parade, the kite and the tail.
const MINE := ["apple", "cloud", "dragon", "magic_duel", "salt_bar", "swarm.gd", "dash_kite", "twitchy_tail"]


func after_each() -> void:
	get_tree().paused = false


func test_a_frame_waits_out_the_menu() -> void:
	var got := []
	var go := func() -> void: got.append(await HeldStill.frame(self))
	get_tree().paused = true
	go.call()
	for i in 20:
		await get_tree().process_frame
	assert_eq(got, [], "nothing goes on under it")
	get_tree().paused = false
	for i in 4:
		await get_tree().process_frame
	assert_eq(got, [true], "and it says there was one")
	go.call()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(got, [true, false])


func test_a_wait_waits_too() -> void:
	var over := [false]
	var go := func() -> void:
		await HeldStill.secs(self, 0.1)
		over[0] = true
	go.call()
	get_tree().paused = true
	await get_tree().create_timer(0.4).timeout
	assert_false(over[0])
	get_tree().paused = false
	await get_tree().create_timer(0.3).timeout
	assert_true(over[0])


func test_nothing_here_waits_any_other_way() -> void:
	var bare := RegEx.create_from_string("await get_tree\\(\\)\\.(process_frame|physics_frame)|create_timer\\([^,\\n]*\\)\\.timeout|PROCESS_MODE_ALWAYS")
	for f in DirAccess.get_files_at("res://world"):
		if not f.ends_with(".gd") or not MINE.any(func(m: String) -> bool: return f.begins_with(m)):
			continue
		var m := bare.search(FileAccess.get_file_as_string("res://world/" + f))
		assert_null(m, "%s: %s" % [f, m.get_string() if m != null else ""])
