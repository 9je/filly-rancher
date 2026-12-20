extends GutTest
## D5 (owner playtest 2026-12-20): notes and pop-ups said Tumble's name in a game where she had
## never been met. She is back from Day 1 now (the Mayor's welcome introduces her), so the rule
## is: SHE IS INTRODUCED BEFORE SHE IS NAMED. Every line that says "Tumble" is either the
## Mayor's introduction itself or only shown once she is with you (ranch.tumble_with_you());
## before that the same moment uses plain words. Spike's tips never name her.

const SpikeTipsScript := preload("res://systems/spike_tips.gd")
const ObjectiveScript := preload("res://systems/objective.gd")
const HappeningsScript := preload("res://world/happenings.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const TourScript := preload("res://systems/tour.gd")


func test_spike_never_names_her() -> void:
	for row: Array in SpikeTipsScript.GENERAL:
		for word: Variant in row:
			assert_false(str(word).contains("Tumble"), str(row))


func test_the_sighting_card_never_names_her() -> void:
	var words := String(ObjectiveScript.for_guide(&"sighting", {}).get("words", ""))
	assert_ne(words, "")
	assert_false(words.contains("Tumble"), words)


## The intro names her (the Mayor), and only after that does she speak; the tour's lines are
## hers, spoken by her, so they never say her name.
func test_the_mayor_introduces_her_before_she_speaks() -> void:
	var keys: Array = MayorIntroScript.LINES.keys()
	var named := -1
	for i in keys.size():
		var row: Array = MayorIntroScript.LINES[keys[i]]
		if String(row[1]).contains("Tumble"):
			assert_eq(row[0], &"mayor", "only the Mayor names her in the intro")
			if named < 0:
				named = i
		if row[0] == &"tumble":
			assert_gte(named, 0, "she is named before her first line")
			assert_lt(named, i)
	assert_gte(named, 0, "the intro introduces her")
	for s: Dictionary in TourScript.STEPS:
		for k: String in ["words", "go", "beat"]:
			assert_false(String(s[k]).contains("Tumble"), String(s[k]))


## Sightings: her words with her, plain words before her.
func test_sighting_lines_name_her_only_once_she_is_with_you() -> void:
	for c: String in [HappeningsScript.PLAIN_SEEN, HappeningsScript.PLAIN_LURED, HappeningsScript.PLAIN_NOTE]:
		assert_false(c.contains("Tumble"), c)
	for c: String in [HappeningsScript.TUMBLE_SEEN, HappeningsScript.TUMBLE_LURED, HappeningsScript.TUMBLE_NOTE]:
		assert_true(c.contains("Tumble"), c)
	var h: Node = HappeningsScript.new()
	assert_false(bool(h.call("_tumble_here")), "no ranch, no Tumble")
	h.free()


## The source: no other string in happenings.gd says her name, and every ranch.gd line that
## puts "Tumble saw" or "Tumble: ..." on screen asks tumble_with_you() first.
func test_no_line_names_her_unguarded() -> void:
	var src := FileAccess.get_file_as_string("res://world/happenings.gd")
	assert_ne(src, "")
	for line: String in src.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("#") or l.begins_with("const TUMBLE_"):
			continue
		assert_false(l.contains("\"Tumble") or l.contains("Tumble:") or l.contains("Tumble spots"), l)
	var lines := FileAccess.get_file_as_string("res://world/ranch.gd").split("\n")
	for i in lines.size():
		var l := lines[i].strip_edges()
		if l.begins_with("#"):
			continue
		if l.contains("Tumble saw") or l.contains("\"Tumble: ") or l.contains("\\\"Tumble: "):
			var near := l + (lines[i - 1] if i > 0 else "")
			assert_true(near.contains("tumble_with_you()"), "guarded: " + l)
