extends GutTest
## THE SHIPPED LETTERS THEMSELVES. Everything in game/data/story/ is checked here as a body
## of writing: it fits the panel, it names a chapter and a trigger this build has, it never
## says the word this project does not use, and it never carries a dash. The gate
## (game/scenes/test/story_test.gd) repeats the structural half against the real ranch; this
## is the fast one that runs on every commit.

const StoryScript := preload("res://systems/story.gd")
const StoryBeatScript := preload("res://systems/story_beat.gd")
const StoryLibraryScript := preload("res://systems/story_library.gd")
const LettersScript := preload("res://systems/letters.gd")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")

const PONY_DIR := "res://data/ponies"

var _library: StoryLibrary


func before_each() -> void:
	_library = StoryLibraryScript.new()
	_library.load_all()


## The widest name the creation screen accepts, in the widest glyph, and the longest pony
## name a receipt can carry. Every letter has to fit with both in it.
func _worst_params() -> Dictionary:
	return {
		"name": "W".repeat(LettersScript.MAX_NAME_LENGTH),
		"pony": "Wwwwwwwwwwwwwwww",
		"chosen": "Wwwwwwwwwwwwwwww",
		"colour": "viridian",
		"count": 999,
		"quota": 12,
		"balance": 40000,
	}


func test_the_corpus_is_not_empty_and_every_id_is_unique() -> void:
	var beats: Array[StoryBeat] = _library.all()
	assert_gt(beats.size(), 12, "SUNNY, WEATHER and the Company ladder are all authored")
	var seen := {}
	for beat: StoryBeat in beats:
		assert_false(seen.has(beat.id), "duplicate id %s" % String(beat.id))
		seen[beat.id] = true


func test_every_beat_names_a_chapter_a_trigger_and_a_reply_this_build_has() -> void:
	for beat: StoryBeat in _library.all():
		assert_gte(beat.chapter_index(), 0, "%s: unknown chapter %s" % [beat.id, beat.chapter])
		assert_gte(beat.trigger_index(), 0, "%s: unknown trigger %s" % [beat.id, beat.trigger])
		assert_gte(beat.reply_index(), 0, "%s: unknown reply %s" % [beat.id, beat.reply])
		assert_gte(beat.threshold, 0, "%s: a negative threshold can never be met" % beat.id)


func test_every_beat_has_a_sender_a_title_and_a_body() -> void:
	for beat: StoryBeat in _library.all():
		assert_false(beat.sender.is_empty(), "%s has no sender" % beat.id)
		assert_false(beat.title.is_empty(), "%s has no title" % beat.id)
		assert_gt(beat.body_lines().size(), 2, "%s is not a letter" % beat.id)


func test_no_beat_carries_an_em_dash_or_a_double_hyphen() -> void:
	for beat: StoryBeat in _library.all():
		var letter: Dictionary = beat.render(_worst_params())
		var joined: String = String(letter["title"]) + "\n" + "\n".join(letter["body"])
		assert_false(joined.contains("--"), "%s carries a double hyphen" % beat.id)
		assert_false(joined.contains(char(0x2014)), "%s carries an em dash" % beat.id)


## THE GATE'S OWN SOURCE, NOT JUST THE DATA IT SWEEPS. game/scenes/test/story_test.gd
## checks every authored letter and every drawn Mail page line for a dash, but nothing swept
## its own comments; three ` -- `s survived nine task reviews there for exactly that reason
## (final review, IMPORTANT 1). This is the fix: the corpus sweep now covers the gate file
## itself, the same way every other test_*.gd in this project sweeps its own subject's
## source (test_mailbox.gd on mailbox.gd, test_paper_paint.gd on paper_paint.gd, and so on).
func test_no_line_of_the_gate_itself_carries_a_dash() -> void:
	var source: String = FileAccess.get_file_as_string("res://scenes/test/story_test.gd")
	assert_false(source.is_empty(), "the gate file has to actually be there to sweep")
	for line in source.split("\n"):
		# strip_edges(), not begins_with() on the raw line: the gate's own banners sit
		# inside functions and so carry leading tabs, unlike story.gd's module level ones.
		var text: String = String(line).strip_edges()
		if text.begins_with("# ---") or text.begins_with("## ---"):
			continue
		# THE GATE'S OWN DASH DETECTOR IS A QUOTED "--" LITERAL, exempt the same way a CLI
		# flag or a banner is: the two characters inside the quotes are what the line is
		# checking FOR, not prose that happens to carry a double hyphen.
		if text.contains("\"--\""):
			continue
		assert_false(text.contains("--"), "double hyphen: %s" % text)
		assert_false(text.contains(char(0x2014)), "em dash: %s" % text)


func test_no_beat_uses_the_word_this_project_does_not_use() -> void:
	for beat: StoryBeat in _library.all():
		var letter: Dictionary = beat.render(_worst_params())
		var joined: String = (String(letter["title"]) + "\n"
			+ "\n".join(letter["body"])).to_lower()
		assert_false(joined.contains("killed"), "%s says it out loud" % beat.id)
		assert_false(joined.contains("kill"), "%s says it out loud" % beat.id)
		assert_false(joined.contains("dead"), "%s says it out loud" % beat.id)


func test_every_letter_fits_the_panel_with_the_longest_legal_name_in_it() -> void:
	for beat: StoryBeat in _library.all():
		var letter: Dictionary = beat.render(_worst_params())
		for line in letter["body"]:
			assert_lte(String(line).length(), LettersScript.LINE_WIDTH,
				"%s overflows on '%s'" % [beat.id, line])


func test_no_letter_renders_an_unfilled_placeholder() -> void:
	for beat: StoryBeat in _library.all():
		var letter: Dictionary = beat.render({})
		var joined: String = String(letter["title"]) + "\n" + "\n".join(letter["body"])
		assert_false(joined.contains("{"), "%s has a placeholder nothing fills" % beat.id)


func test_every_revealed_id_is_a_character_this_build_carries() -> void:
	var registry = PonyRegistryScript.new()
	registry.load_all(PONY_DIR)
	var revealed_total: int = 0
	for beat: StoryBeat in _library.all():
		for revealed in beat.reveals:
			revealed_total += 1
			assert_not_null(registry.by_id(StringName(String(revealed))),
				"%s reveals '%s', who is not on the roster" % [beat.id, revealed])
	assert_eq(revealed_total, 0, "this slice authors no reveals; slice 4 raises this count on purpose")


func test_each_chapter_opens_with_something_to_read() -> void:
	var openers := {}
	for beat: StoryBeat in _library.all():
		if beat.trigger_index() == StoryScript.Trigger.CHAPTER and beat.threshold == 0:
			openers[beat.chapter_index()] = true
	assert_true(openers.has(StoryScript.Chapter.SUNNY), "SUNNY opens with a letter")
	assert_true(openers.has(StoryScript.Chapter.WEATHER), "WEATHER opens with a letter")


func test_a_fresh_ranch_is_owed_exactly_the_opening_letter() -> void:
	var story = StoryScript.new()
	var owed: Array[StoryBeat] = _library.due(story)
	assert_eq(owed.size(), 1, "one letter on the doormat, not five")
	assert_eq(owed[0].id, &"sunny_mailbox")


func test_the_first_five_sessions_each_bring_at_least_one_letter() -> void:
	# A session, per the spec's Pacing section: three cycles, one collection day, a handful
	# of deliveries, one of them named every other session.
	var story = StoryScript.new()
	for beat: StoryBeat in _library.due(story):
		story.post(beat.id)
	for session in range(1, 6):
		story.note_delivery(false, "Pony", &"")
		story.note_delivery(session % 2 == 1, "Trixie", &"trixie")
		story.note_collection_day()
		story.advance()
		var owed: Array[StoryBeat] = _library.due(story)
		assert_gt(owed.size(), 0, "session %d brought no post at all" % session)
		for beat: StoryBeat in owed:
			story.post(beat.id)


func test_the_survey_is_the_first_thing_weather_puts_in_the_mailbox() -> void:
	var story = StoryScript.new()
	for i in range(StoryScript.WEATHER_DAYS):
		story.note_collection_day()
	assert_true(story.advance())
	var owed: Array[StoryBeat] = _library.due(story)
	var ids: Array[StringName] = []
	for beat: StoryBeat in owed:
		ids.append(beat.id)
	assert_true(&"weather_survey" in ids, "the chapter that starts the crack starts it")


func test_the_requisition_never_comes_due_until_the_survey_is_answered() -> void:
	var story = StoryScript.new()
	for i in range(StoryScript.WEATHER_DAYS):
		story.note_collection_day()
	story.advance()
	for i in range(20):
		story.note_collection_day()
		for beat: StoryBeat in _library.due(story):
			assert_ne(beat.id, &"weather_requisition",
				"an unanswered Survey never fires the beat")
			story.post(beat.id)


func test_answering_the_survey_brings_the_requisition_two_collection_days_later() -> void:
	var story = StoryScript.new()
	for i in range(StoryScript.WEATHER_DAYS):
		story.note_collection_day()
	story.advance()
	for beat: StoryBeat in _library.due(story):
		story.post(beat.id)
	story.answer_survey({"uid": "u1", "data_id": "trixie", "name": "Trixie", "coat": ""})
	story.note_collection_day()
	var ids_after_one: Array[StringName] = []
	for beat: StoryBeat in _library.due(story):
		ids_after_one.append(beat.id)
	assert_false(&"weather_requisition" in ids_after_one, "not the very next morning")
	story.note_collection_day()
	var ids_after_two: Array[StringName] = []
	for beat: StoryBeat in _library.due(story):
		ids_after_two.append(beat.id)
	assert_true(&"weather_requisition" in ids_after_two, "some collection days later")


func test_the_survey_is_the_only_letter_in_this_slice_that_asks_for_an_answer() -> void:
	for beat: StoryBeat in _library.all():
		if beat.chapter_index() > StoryScript.Chapter.WEATHER:
			continue
		if beat.reply_index() == StoryBeatScript.Reply.NONE:
			continue
		assert_eq(beat.id, &"weather_survey",
			"%s asks a question nothing in this slice can answer" % beat.id)
		assert_eq(beat.reply_index(), StoryBeatScript.Reply.PICK_PONY)


## {pony} AND {chosen} ARE DELIBERATELY DIFFERENT PLACEHOLDERS (final review, CRITICAL 2):
## the Requisition names whoever she CHOSE on the Survey, which is settled the moment she
## answers it; the receipts name whoever was actually DELIVERED, which the Requisition
## itself has not happened yet when they are written. Conflating the two into one {pony} is
## the exact bug this test now pins against: it would let the Requisition and a receipt for
## somebody else silently agree on a name that is only sometimes the same pony.
func test_the_requisition_names_who_she_chose_and_the_receipts_name_who_was_delivered() -> void:
	var requisition: StoryBeat = _library.by_id(&"weather_requisition")
	assert_not_null(requisition)
	var requisition_body: String = "\n".join(requisition.body_lines())
	assert_true(requisition_body.contains("{chosen}"),
		"the Requisition is about the pony she chose, not the last one delivered")
	assert_false(requisition_body.contains("{pony}"),
		"{pony} is the delivered pony's placeholder; the Requisition has not delivered anybody yet")
	for beat_id: StringName in [&"weather_colour_receipt", &"sunny_named_thanks"]:
		var receipt: StoryBeat = _library.by_id(beat_id)
		assert_not_null(receipt)
		var receipt_body: String = "\n".join(receipt.body_lines())
		assert_true(receipt_body.contains("{pony}"), "%s names the pony delivered" % beat_id)
	var colour_receipt_body: String = "\n".join(
		_library.by_id(&"weather_colour_receipt").body_lines())
	assert_true(colour_receipt_body.contains("{colour}"),
		"the receipt that lists her beside a colour")


func test_the_company_ladder_is_authored_and_unreachable_in_this_slice() -> void:
	var story = StoryScript.new()
	for i in range(200):
		story.note_delivery(true, "Trixie", &"trixie")
		story.note_collection_day()
		story.advance()
	assert_eq(story.chapter, StoryScript.Chapter.WEATHER, "the ladder stops here for now")
	for beat: StoryBeat in _library.due(story):
		assert_lte(beat.chapter_index(), StoryScript.Chapter.WEATHER)
	var ladder := 0
	for beat: StoryBeat in _library.all():
		if beat.chapter_index() == StoryScript.Chapter.COMPANY:
			ladder += 1
	assert_gte(ladder, 4, "the Company's letters are written and waiting for slice 4")


## THE REWRITE, PINNED. The owner, on her first full playtest, called the letters' language
## "a bit weird". The register did not change (dark corporate cheer, an HR poster with the
## wrong number on it); the phrasing did. These are the lines that had to go, so that a later
## edit cannot quietly bring the clunky ones back.
func test_the_letters_no_longer_carry_the_phrasings_the_owner_flagged() -> void:
	# Every entry is a phrase that was actually in game/data/story/ before this task, checked
	# against the old files rather than guessed at, so this test failed before the rewrite and
	# passes after it.
	var banned: Array[String] = ["We put a lot of care into them",
		"as your balance will already have noticed", "ponies each period",
		"No action is required from you at all", "which is high praise from him",
		"and it is not a difficult one", "The bonuses on it are not small",
		"they think about where", "negligible and within", "from one ranch!"]
	var checked := 0
	for beat: StoryBeat in _library.all():
		var joined: String = "\n".join(beat.body_lines())
		for phrase: String in banned:
			assert_false(joined.contains(phrase),
				"%s still carries '%s'" % [beat.id, phrase])
		checked += 1
	assert_eq(checked, 17, "all seventeen letters were actually swept")


## EVERY LETTER IS SIGNED, and by a department rather than by a person. The joke only works
## if the Company is an organisation nobody in it is responsible to.
func test_every_letter_is_signed_off_by_a_department() -> void:
	# Act One's letters (Phase 3) are signed by Sunny Acres Homes or by the family itself.
	var senders: Array[String] = ["Sponsorship Services", "Intake", "Partner Wellbeing",
		"Logistics", "Yield Assurance", "Sunny Acres Homes", "a Ponyville family",
		# One of them does not work there. She signs with one letter (the order from the other sister).
		"L."]
	var checked := 0
	for beat: StoryBeat in _library.all():
		var last: String = beat.body_lines()[beat.body_lines().size() - 1]
		var signed := false
		for department: String in senders:
			if last.ends_with(department):
				signed = true
		assert_true(signed, "%s ends on '%s', which signs nothing" % [beat.id, last])
		checked += 1
	assert_eq(checked, 17)
