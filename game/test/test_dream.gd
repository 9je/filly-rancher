extends GutTest
## THE DREAM (ui/dream.gd): every story of the calendar has one, its thing and its sound are there, and a press ends it.
const Dream := preload("res://ui/dream.gd")
const Calendar := preload("res://systems/story_calendar.gd")


func test_every_story_has_its_dream() -> void:
	for s: Dictionary in Calendar.ORDER:
		assert_true(Dream.has(s.id), "%s" % s.id)
	for id: StringName in Dream.OF:
		var d: Array = Dream.OF[id]
		assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % d[0]), "%s: %s" % [id, d[0]])
		assert_true(["wav", "ogg"].any(func(e: String) -> bool: return ResourceLoader.exists("res://assets/audio/scenes/%s.%s" % [d[2], e])), "%s: %s" % [id, d[2]])


func test_it_ends_by_itself_and_shows_nothing_for_nothing() -> void:
	var d: CanvasLayer = add_child_autofree(Dream.new())
	await d.show_for([])
	assert_eq(d.get_child_count(), 0)
	await d.show_for([&"tide_beach", &"strays"])
	assert_false(bool(d.get("_on")))
	assert_between(float(d.get("_t")), 2.5, 4.0)
