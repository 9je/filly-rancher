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


## Laid out is not drawn: the tour draws each one, by its pairs in the book or by itself (the falls stopped play 0.6 s).
func test_every_one_of_them_is_drawn_on_the_tour() -> void:
	const Std := preload("res://systems/std_looks.gd")
	const Warm := preload("res://systems/shader_warmup.gd")
	var pairs := Std.pairs()
	var kept := []
	for f in ResourceLoader.list_directory("res://shaders"):
		if f.ends_with(".gdshader") and (load("res://shaders/" + f) as Shader).get_mode() == Shader.MODE_SPATIAL:
			for twice in 2:
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/" + f)
				kept.append(m)
	kept.append(StandardMaterial3D.new())
	var alone := Warm._alone(kept, pairs)
	var drawn := pairs.map(func(p: Array) -> Shader: return p[0]) + alone.map(func(m: ShaderMaterial) -> Shader: return m.shader)
	for m: Variant in kept:
		if m is ShaderMaterial:
			assert_true(drawn.has(m.shader), "%s is drawn" % m.shader.resource_path)
	assert_gt(alone.size(), 5)
	var once := {}
	for m in alone:
		assert_false(once.has(m.shader), "and once is enough")
		once[m.shader] = true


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


func test_the_pairs_are_the_meshes_they_say() -> void:
	const Std := preload("res://systems/std_looks.gd")
	var had := {}
	for p: Array in Std.pairs():
		var m := ShaderMaterial.new()
		m.shader = p[0]
		var k := str(Std.of_pair(m, p[1], 0))
		assert_false(had.has(k), "none twice: %s" % k)
		had[k] = true
	assert_gt(had.size(), 20)


func test_words_in_the_air_come_back_as_they_were() -> void:
	const Std := preload("res://systems/std_looks.gd")
	for looks in Std.flats():
		var f := Std.flat(looks)
		assert_eq(JSON.stringify(Std.of_flat(f), "", true), JSON.stringify(looks, "", true).replace(".0", ""))
		f.free()


## The dust of whatever breaks was made while the game loads and drawn for the first time in play: 0.5 to 0.9 s (2027-01-01).
func test_what_a_cloud_is_made_of_is_on_the_tour() -> void:
	var tour: GDScript = load("res://systems/shader_warmup.gd")
	var valley := Node3D.new()
	add_child_autofree(valley)
	var p := GPUParticles3D.new()
	p.emitting = false
	p.draw_pass_1 = (load("res://world/smash.gd") as GDScript).call("lump")
	valley.add_child(p)
	var worn: Array = tour.call("_worn_in", valley, [])
	assert_eq(worn.size(), 1)
	assert_string_contains(tour.source_code, 'smash.gd") as GDScript).call("lump")')
