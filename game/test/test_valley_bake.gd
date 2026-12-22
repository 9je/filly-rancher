extends GutTest
## A stale valley bake is never used (world/valley_bake.gd): a changed file, number or function
## and the start does the work itself.

const SET := "gut_probe"


func before_each() -> void:
	ValleyBake.baking = true
	ValleyBake.keep(SET, "sum", "two", func() -> int: return 2)
	ValleyBake.keep(SET, "sum", "nothing", func() -> Variant: return null)
	assert_true(ValleyBake.save(SET, "mark a", "code a"), "the bake is written")
	ValleyBake.baking = false


func after_each() -> void:
	ValleyBake.baking = false
	ValleyBake.close(SET)
	ValleyBake._made.erase(SET)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ValleyBake.path_of(SET)))


func _live(key: String) -> Variant:
	return ValleyBake.keep(SET, "sum", key, func() -> String: return "worked out")


func test_a_fresh_bake_is_used() -> void:
	assert_true(ValleyBake.open(SET, "mark a", "code a"))
	assert_eq(_live("two"), 2)
	assert_null(_live("nothing"), "a baked null is an answer")
	assert_eq(_live("three"), "worked out", "a piece it does not have is made")


func test_an_exported_game_goes_by_the_mark_alone() -> void:
	assert_true(ValleyBake.open(SET, "mark a", ""))


func test_a_stale_bake_is_refused() -> void:
	assert_false(ValleyBake.open(SET, "mark b", "code a"), "other files or numbers")
	assert_eq(_live("two"), "worked out")
	assert_false(ValleyBake.open(SET, "mark a", "code b"), "other code")
	assert_eq(_live("two"), "worked out")


func test_the_mark_and_the_code_follow_their_sources() -> void:
	var files: Array[String] = ["res://world/valley_bake.gd"]
	var others: Array[String] = ["res://world/rnl_world.gd"]
	assert_eq(ValleyBake.mark(files, [1]), ValleyBake.mark(files, [1]))
	assert_ne(ValleyBake.mark(files, [1]), ValleyBake.mark(files, [2]))
	assert_ne(ValleyBake.mark(files, [1]), ValleyBake.mark(others, [1]))
	assert_ne(ValleyBake.code({"res://world/valley_bake.gd": ["keep"]}), ValleyBake.code({"res://world/valley_bake.gd": ["open"]}))


## Every function named as making a bake must exist, or its changes would go unnoticed.
func test_every_named_function_exists() -> void:
	for named: Dictionary in [RnlWorld.BAKED_BY, preload("res://world/valley_frame.gd").BAKED_BY]:
		for script: String in named:
			var text := "\n" + FileAccess.get_file_as_string(script)
			for fn: String in named[script]:
				assert_true(text.contains("\nfunc %s(" % fn) or text.contains("\nstatic func %s(" % fn), "%s in %s" % [fn, script])
