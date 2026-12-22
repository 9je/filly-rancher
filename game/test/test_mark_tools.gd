extends GutTest
## The better cutie mark editor (2026-12-11): bucket fill, mirror, six stamps, old marks load.

const MarkPaintScript := preload("res://systems/mark_paint.gd")
const LayoutScript := preload("res://systems/mark_layout.gd")
const CanvasScene := preload("res://ui/mark_canvas.tscn")

var _canvas: MarkCanvas


func before_each() -> void:
	_canvas = CanvasScene.instantiate()
	add_child_autofree(_canvas)
	_canvas.size = Vector2(304, 304)


func test_fill_stops_at_a_wall() -> void:
	var img := MarkPaintScript.blank()
	for y in MarkPaintScript.SIZE:
		img.set_pixel(60, y, Color.BLACK)
	var n := MarkPaintScript.fill(img, Vector2i(10, 10), Color.RED)
	assert_eq(n, 60 * MarkPaintScript.SIZE, "only the left of the wall")
	assert_eq(img.get_pixel(100, 10).a, 0.0, "the right stays clear")
	assert_eq(MarkPaintScript.fill(img, Vector2i(10, 10), Color.RED), 0, "filling the same colour does nothing")


func test_mirror_paints_both_sides() -> void:
	_canvas.set_colour(Color.BLUE)
	_canvas.set_mirror(true)
	_canvas.paint_at(Vector2(30, 150))
	var img := _canvas.image()
	var at := int(30.0 / 304.0 * MarkPaintScript.SIZE)
	var y := int(150.0 / 304.0 * MarkPaintScript.SIZE)
	assert_gt(img.get_pixel(at, y).a, 0.5)
	assert_gt(img.get_pixel(MarkPaintScript.SIZE - 1 - at, y).a, 0.5, "the other side too")


func test_the_bucket_is_undoable() -> void:
	_canvas.set_colour(Color.GREEN)
	_canvas.set_tool(&"fill")
	_canvas.paint_at(Vector2(150, 150))
	assert_gt(_canvas.image().get_pixel(24, 24).a, 0.5, "a blank canvas fills out to its round edge")
	assert_true(_canvas.undo())
	assert_true(MarkPaintScript.is_blank(_canvas.image()))


func test_six_stamps_and_no_more_each_in_its_own_spot() -> void:
	var kinds := LayoutScript.kinds()
	for i in 6:
		assert_true(_canvas.add_stamp(kinds[i]))
	assert_false(_canvas.add_stamp(kinds[6]), "six is the cap")
	var spots := {}
	for st: Dictionary in _canvas.stamps():
		spots[st.at] = true
	assert_eq(spots.size(), 6, "none hidden under another")


func test_an_old_64_pixel_mark_still_loads() -> void:
	var old := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	old.fill(Color.RED)
	var look := PlayerLook.new()
	look.set_mark(old)
	var d := look.to_dict()
	var back := PlayerLook.from_dict(d)
	assert_eq(back.mark().get_width(), MarkPaintScript.SIZE)
	assert_eq(back.mark().get_pixel(100, 100), Color.RED)
