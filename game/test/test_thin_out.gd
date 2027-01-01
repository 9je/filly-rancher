extends GutTest
## Nobody is thinned out by GeometryInstance3D.transparency (systems/thin_out.gd): the game stands still for it.
const ThinOut := preload("res://systems/thin_out.gd")
## Theirs are see-through to begin with, so it is no new pipeline.
const MAY := ["res://world/place_sign.gd", "res://world/wade.gd", "res://encounters/rainbow_trail.gd"]


func test_all_of_applejack_knows_the_dots() -> void:
	var her: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	add_child_autofree(her)
	her.setup(load("res://data/ponies/applejack.tres"))
	await wait_physics_frames(2)
	# (As the ranch does to everypony; a test's own pony goes without.)
	var was := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	ToonStyler.style(her, &"pony", {})
	ToonStyler.shading_enabled = was
	var all := her.find_children("*", "MeshInstance3D", true, false)
	assert_gt(all.size(), 3)
	var eyes := all.filter(func(m: Node) -> bool: return String(m.name).begins_with("Base_Eye") or String(m.name).begins_with("Base_Iris"))
	assert_gt(eyes.size(), 1)
	assert_eq(eyes.filter(func(m: Node) -> bool: return not ThinOut.can(m)).map(func(m: Node) -> String: return String(m.name)), [], "her eyes too")
	ThinOut.to(all, 0.12)
	for m: MeshInstance3D in all:
		assert_eq(m.transparency, 0.0)


func test_what_cannot_is_gone_at_half_and_comes_back_as_it_was() -> void:
	var m := MeshInstance3D.new()
	add_child_autofree(m)
	m.mesh = BoxMesh.new()
	m.material_override = StandardMaterial3D.new()
	m.layers = 5
	m.visible = false
	for k: float in [0.8, 0.4, 0.1]:
		ThinOut.to([m, null], k)
	assert_eq(m.layers, 0)
	ThinOut.to([m], 1.0)
	assert_eq(m.layers, 5)
	assert_false(m.visible, "that was somebody else's")


func test_nobody_else_does() -> void:
	var bad: Array[String] = []
	for d: String in ["actors", "char_games", "encounters", "systems", "world", "ui"]:
		_look("res://" + d, bad)
	assert_eq(bad, [] as Array[String])


func _look(d: String, bad: Array[String]) -> void:
	for f in DirAccess.get_files_at(d):
		var p := d.path_join(f)
		if f.ends_with(".gd") and not p in MAY:
			for l in FileAccess.get_file_as_string(p).split("\n"):
				if ".transparency = " in l and not "TRANSPARENCY_" in l and not "##" in l or "\"transparency\", " in l and not l.begins_with("const"):
					bad.append("%s: %s" % [p, l.strip_edges()])
	for s in DirAccess.get_directories_at(d):
		_look(d.path_join(s), bad)
