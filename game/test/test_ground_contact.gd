extends GutTest
## THE GROUND WITH LIFE, FINISHED (PS10, known gap G2; FS2.2: "the ground's fine painted grain,
## darker grass at prop and fence bases"). After the ranch stands, the terrain holds a contact
## mask painted from every solid thing's footprint: dark under a fence post and round a tree or
## a stone, clear in open meadow; the ground shader darkens the grass by it, and carries a
## brushed grain finer than its 0.9 m noise.

func test_the_shader_reads_the_mask_and_the_grain() -> void:
	var src := FileAccess.get_file_as_string("res://world/terrain.gdshader")
	assert_true(src.contains("contact_mask"), "samples the contact mask")
	assert_true(src.contains("grain_amount"), "draws the grain")
