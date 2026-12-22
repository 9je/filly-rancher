extends GutTest
## A portrait is cut on her head, wherever the camera caught her (2026-12-22: Fluttershy's face was
## cut in half at the plate's left edge).


func test_the_square_centres_on_the_head() -> void:
	var img := Image.create_empty(200, 200, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(20, 30, 40, 40), Color.RED)  # the head, far left
	img.fill_rect(Rect2i(20, 70, 120, 90), Color.BLUE)  # the body, long to the right
	var face := PortraitBaker.on_her_face(img)
	assert_eq(face.get_size(), Vector2i(PortraitBaker.FACE_PX, PortraitBaker.FACE_PX))
	var red := 0
	var middle := 0.0
	for x in range(0, face.get_width(), 4):
		for y in range(0, face.get_height(), 4):
			var c := face.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.5:
				red += 1
				middle += x
	assert_gt(red, 100, "the head is in the picture")
	assert_almost_eq(middle / red / face.get_width(), 0.45, 0.2, "...near its middle")
	assert_eq(face.get_pixel(1, face.get_height() - 2).a, 0.0, "and no square corner at the bottom")


func test_an_empty_shot_is_left_alone() -> void:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	assert_eq(PortraitBaker.on_her_face(img).get_size(), Vector2i(64, 64))
