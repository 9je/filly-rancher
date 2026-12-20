extends GutTest
## D5 (owner playtest 2026-12-20): Tumble, the old companion, is gone, but notes and pop-ups
## still said his name. Nothing the friends loop shows says it now: Spike's tips, the
## objective card for a sighting, and every line the sightings put on screen (toasts, the
## rare one's caption, the journal note). The later story acts' own Tumble plot (the Lottery,
## the Factory window) is out of the friends build's days and is left as written.

const SpikeTipsScript := preload("res://systems/spike_tips.gd")
const ObjectiveScript := preload("res://systems/objective.gd")


func test_spike_never_names_him() -> void:
	for row: Array in SpikeTipsScript.GENERAL:
		for word: Variant in row:
			assert_false(str(word).contains("Tumble"), str(row))


func test_the_sighting_card_never_names_him() -> void:
	var words := String(ObjectiveScript.for_guide(&"sighting", {}).get("words", ""))
	assert_ne(words, "")
	assert_false(words.contains("Tumble"), words)


## The happenings' and the ranch's sighting lines are format strings, so the source is what
## is checked: no string literal in happenings.gd says "Tumble", and the ranch's sighting
## toast and card do not either.
func test_no_sighting_line_names_him() -> void:
	var src := FileAccess.get_file_as_string("res://world/happenings.gd")
	assert_ne(src, "")
	for line: String in src.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		assert_false(line.contains("\"Tumble") or line.contains("Tumble:") or line.contains("Tumble spots"),
			line.strip_edges())
	for line: String in FileAccess.get_file_as_string("res://world/ranch.gd").split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		assert_false(line.contains("Tumble saw") or line.contains("\"Tumble: "), line.strip_edges())
