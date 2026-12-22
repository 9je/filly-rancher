extends GutTest
## A repainted pony blinks in the coat she wears, not that of the model she was built from.

const DonorTable := preload("res://systems/donor_table.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")


func before_all() -> void:
	ToonStyler.shading_enabled = true


func after_all() -> void:
	ToonStyler.shading_enabled = DisplayServer.get_name() != "headless"


func test_a_painted_pony_blinks_in_her_own_coat() -> void:
	var seen := 0
	for n in 6:
		var look: PonyLook = GeneratorScript.generate(4100 + n * 17)
		var data := PonyData.new()
		data.id = &"blink_test"
		data.model_path = DonorTable.model_path(look.donor)
		var body: Node3D = PonyVisuals.build(data)
		add_child_autofree(body)
		PonyPaint.apply(body, look)
		var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		var face := PonyFace.new()
		sk.add_child(face)
		face.call("_collect_eyes", sk)
		for m: ShaderMaterial in face.get("_eyes"):
			var lid: Color = m.get_shader_parameter(&"lid_color")
			var want := Color(look.coat.r * 0.627, look.coat.g * 0.644, look.coat.b * 0.75)
			assert_almost_eq(lid.r, want.r, 0.02, "red of pony %d" % n)
			assert_almost_eq(lid.g, want.g, 0.02, "green of pony %d" % n)
			assert_almost_eq(lid.b, want.b, 0.02, "blue of pony %d" % n)
			seen += 1
	assert_gt(seen, 0, "some pony had painted eyes")
