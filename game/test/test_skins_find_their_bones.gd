extends GutTest
## EVERY PIECE OF HER HANGS ON HER OWN BONES (the soak bot, 2026-12-31: "Skin bind #53 contains named bind 'jiggle_hair6' but Skeleton3D has
## no bone by that name", twice, as the gala's two sisters came in). A skin finds its bones by name; a name her skeleton has not got is bound
## to the first bone there is, and whatever hangs on it lies at her feet. Every way the game puts a body together, and nothing lost.

const GalaFolk := preload("res://world/gala_folk.gd")
const Generator := preload("res://systems/pony_generator.gd")
const FlankNumber := preload("res://world/flank_number.gd")


func _lost(body: Node, who: String) -> Array[String]:
	var out: Array[String] = []
	for l: String in PartGraft.lost_binds(body):
		out.append(who + ": " + l)
	return out


func _none(lost: Array[String]) -> void:
	assert_eq(lost.size(), 0, "\n".join(lost.slice(0, 30)))


func test_every_named_pony_as_the_ranch_and_the_stage_build_her() -> void:
	var lost: Array[String] = []
	var n := 0
	for f in DirAccess.get_files_at("res://data/ponies"):
		var data := load("res://data/ponies/" + f.trim_suffix(".remap")) as PonyData
		if data == null:
			continue
		var body := PonyVisuals.build(data)
		if body == null:
			continue
		n += 1
		add_child(body)
		FlankNumber.put_on(body, 5)
		lost.append_array(_lost(body, String(data.id)))
		body.free()
	assert_gt(n, 40)
	_none(lost)


func test_everypony_at_the_gala_and_in_las_pegasus() -> void:
	var lost: Array[String] = []
	var all: Array = GalaFolk.LOOKS.keys()
	for i in GalaFolk.GUESTS.size():
		all.append("guest%d" % i)
	for i in GalaFolk.TOURISTS.size():
		all.append("tourist%d" % i)
	var hall := Node3D.new()
	add_child_autofree(hall)
	for who: String in all:
		var body: Node3D = GalaFolk.make(who, hall)
		lost.append_array(_lost(body, who))
		body.free()
	_none(lost)


## The filly you play, the ones you find: five hundred of them, with whatever mane and tail they came by.
func test_five_hundred_fillies() -> void:
	var lost: Array[String] = []
	var grafts := 0
	var stock := load("res://data/hidden/stock_shy.tres") as PonyData
	for i in 500:
		var look: PonyLook = Generator.generate(1000 + i * 77, {"foal": i % 5 == 0})
		if i % 3 == 0:
			var manes := PartGraft.catalog(&"mane")
			var tails := PartGraft.catalog(&"tail")
			look.parts = {&"mane": manes[i % manes.size()], &"tail": tails[(i * 7) % tails.size()]}
		grafts += int(not look.parts.is_empty())
		var body := PonyVisuals.build(stock, DonorTable.model_path(look.donor), look.parts)
		PonyPaint.apply(body, look)
		lost.append_array(_lost(body, "filly %d on %s %s" % [i, look.donor, look.parts]))
		body.free()
	assert_gt(grafts, 100)
	_none(lost)


## And every model as it lies there: whatever moves in the valley with bones in it.
func test_every_model_with_bones() -> void:
	var lost: Array[String] = []
	var n := 0
	var dirs: Array[String] = ["res://assets"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for s in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + s)
		for f in ResourceLoader.list_directory(d):
			if not f.get_extension() in ["glb", "gltf", "fbx"] or not ResourceLoader.exists(d + "/" + f, "PackedScene"):
				continue
			# (Some are clips alone.)
			var scene := load(d + "/" + f) as PackedScene
			if scene == null:
				continue
			var st := scene.get_state()
			var boned := false
			for k in st.get_node_count():
				boned = boned or st.get_node_type(k) == &"Skeleton3D"
			if not boned:
				continue
			n += 1
			var body := scene.instantiate()
			lost.append_array(_lost(body, f))
			body.free()
	gut.p("%d models with bones" % n)
	assert_gt(n, 40)
	_none(lost)


## What her skeleton has not got follows the nearest bone that it has, and lies where it lay.
func test_a_mesh_from_another_is_fitted_to_her_bones() -> void:
	var lyra := (load(DonorTable.model_path(&"lyra")) as PackedScene).instantiate()
	var derpy := (load(DonorTable.model_path(&"derpyhooves")) as PackedScene).instantiate()
	var from := lyra.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var to := derpy.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var m := (from.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	var was := m.skin
	var changed := 0
	PartGraft.fit_skin(m, from, to)
	for i in was.get_bind_count():
		assert_gt(to.find_bone(m.skin.get_bind_name(i)), -1)
		if was.get_bind_name(i) == m.skin.get_bind_name(i):
			continue
		changed += 1
		var before := from.get_bone_global_rest(from.find_bone(was.get_bind_name(i))) * was.get_bind_pose(i)
		var after := from.get_bone_global_rest(from.find_bone(m.skin.get_bind_name(i))) * m.skin.get_bind_pose(i)
		assert_true(before.is_equal_approx(after), String(was.get_bind_name(i)))
	assert_gt(changed, 0, "Lyra has bones that Derpy has not")
	lyra.free()
	derpy.free()
