extends GutTest
## THE CELLO (world/job_cello.gd): her notes, and what counts as on one.

const Job := preload("res://world/job_cello.gd")


func test_there_are_notes_enough_to_open_it_in_one_go() -> void:
	assert_gte(Job.NOTES.size(), Job.NEED + 2)
	assert_lt(float(Job.NOTES[-1][0]) + Job.WINDOW, Job.LENGTH)


func test_nopony_has_to_hop_faster_than_they_can() -> void:
	for i in range(1, Job.NOTES.size()):
		var gap: float = Job.NOTES[i][0] - Job.NOTES[i - 1][0]
		var over: int = absi(Job.NOTES[i][1] - Job.NOTES[i - 1][1])
		assert_gt(gap, Job.WINDOW * 2.0, "note %d" % i)
		assert_lte(over, 1, "note %d" % i)


func test_a_kick_counts_on_the_note_on_its_own_brick_once() -> void:
	var t: float = Job.NOTES[0][0]
	var on: int = Job.NOTES[0][1]
	assert_eq(Job.note_at(t, on, {}), 0)
	assert_eq(Job.note_at(t + Job.WINDOW * 0.9, on, {}), 0)
	assert_eq(Job.note_at(t - Job.WINDOW * 1.2, on, {}), -1)
	assert_eq(Job.note_at(t, (on + 1) % 3, {}), -1)
	assert_eq(Job.note_at(t, on, {0: true}), -1)
