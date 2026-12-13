extends GutTest
## OVERHAUL M2: a Rescue path player is never sent the Company's letters, and the other way round.

const LibraryScript := preload("res://systems/story_library.gd")


func _due_chapters(chapter: int) -> Array:
	var lib := LibraryScript.new()
	lib.load_all()
	var s := Story.new()
	s.chapter = chapter
	s.deliveries = 999
	s.named_deliveries = 999
	s.collection_days = 999
	var out: Array = []
	for b in lib.due(s):
		out.append(b.chapter_index())
	return out


func test_rescue_gets_no_company_letters() -> void:
	var got := _due_chapters(Story.Chapter.RESISTANCE)
	assert_false(Story.Chapter.COMPANY in got, "Company letters went to the Rescue path")


func test_factory_gets_no_resistance_letters() -> void:
	var got := _due_chapters(Story.Chapter.COMPANY)
	assert_false(Story.Chapter.RESISTANCE in got)
	assert_true(Story.Chapter.COMPANY in got, "the Factory path still gets its own letters")
