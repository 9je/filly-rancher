extends GutTest
## The Crusaders stand as tall as fillies do (owner: "wrong sizes"), whatever a scene does to their root.


func _tall(id: String) -> float:
	var b: Node3D = add_child_autofree(PonyVisuals.build(load("res://data/ponies/%s.tres" % id)))
	b.scale = Vector3.ONE
	var top := 0.0
	for sk: Skeleton3D in b.find_children("*", "Skeleton3D", true, false):
		for i in sk.get_bone_count():
			if "head" in sk.get_bone_name(i).to_lower():
				top = maxf(top, (sk.global_transform * sk.get_bone_global_rest(i)).origin.y)
	return top


func test_the_crusaders_are_small_and_their_teacher_is_not() -> void:
	var grown := _tall("cheerilee")
	for id: String in ["applebloom", "scootaloo", "sweetiebelle"]:
		assert_almost_eq(_tall(id) / grown, PonyPaint.FOAL_SCALE, 0.02, id)
