extends GutTest
## Every shader a thing in the world wears is made while the game loads (systems/shader_warmup.gd), or it is made in the
## first frame somepony sees it: 100 to 900 ms (2026-12-25, the Rainboom's).

## Drawn by the valley itself, the factory's own warm(), the clouds' own warm(), or never seen up close.
const ELSEWHERE := ["pony_eye", "toon", "water", "sky_dome", "meadow_grass", "hidden", "valley_below", "vat_soup", "sky_bow", "rainbow_fall"]


func test_none_is_left_for_the_middle_of_play() -> void:
	var text := FileAccess.get_file_as_string("res://systems/shader_warmup.gd")
	for f in ResourceLoader.list_directory("res://shaders"):
		if not f.ends_with(".gdshader") or f.begins_with("factory_"):
			continue
		var id := f.get_basename()
		if (load("res://shaders/" + f) as Shader).get_mode() != Shader.MODE_SPATIAL or ELSEWHERE.has(id):
			continue
		assert_true(text.contains('"%s"' % id) or text.contains("/%s.gdshader" % id), "%s is made at load" % id)


func test_the_plain_looks_book_can_be_read() -> void:
	const Std := preload("res://systems/std_looks.gd")
	var all := Std.all()
	assert_gt(all.size(), 20)
	var keys := {}
	for m in all:
		keys[str(Std.of(m))] = true
	assert_eq(keys.size(), all.size(), "none twice, and each comes back as it was written")


func test_the_puffs_too() -> void:
	const Std := preload("res://systems/std_looks.gd")
	var keys := {}
	for m in Std.puffs():
		keys[str(Std.of_puff(m))] = true
	assert_gt(keys.size(), 10)
	assert_eq(keys.size(), Std.puffs().size(), "none twice, and each comes back as it was written")
