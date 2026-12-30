extends GutTest
## The long way down (world/caves_run.gd): the line it takes, what is on it, and that it can be ridden clean.

const Run := preload("res://world/caves_run.gd")
const TrackScript := preload("res://world/vegas_track.gd")
var tr: TrackScript


func before_all() -> void:
	tr = TrackScript.new(Run.rows())


func test_two_or_three_minutes_no_more() -> void:
	var secs := Run.rails_long() / Run.ON_RAILS + (tr.length - Run.rails_long()) / Run.FAST
	assert_between(secs, 80.0, 170.0)


func test_it_goes_down_and_never_kinks() -> void:
	var m := 2.0
	while m < tr.length - 4.0:
		var a := tr.at(m)
		var b := tr.at(m + 2.0)
		assert_true(a.basis.z.angle_to(b.basis.z) < 0.2, "a kink at %.0f: %.2f" % [m, a.basis.z.angle_to(b.basis.z)])
		assert_true(tr.slope(m) < 0.12, "uphill at %.0f" % m)
		m += 6.0


func test_the_trough_never_runs_through_itself_or_the_hole() -> void:
	var from := Run.rails_long()
	var pts: Array[Vector3] = []
	var m := from + 60.0
	while m < tr.length:
		var p := tr.at(m).origin
		for i in pts.size() - 8:
			assert_true(p.distance_to(pts[i]) > 14.0, "%.0f by %.0f" % [m, from + 60.0 + i * 10.0])
		assert_true(p.z > -34.0, "out of the caves at %.0f" % m)
		pts.append(p)
		m += 10.0


func test_what_is_off_the_good_line_is_all_that_can_be_hit() -> void:
	for kind in 4:
		var all := Run.lay_out(Run.rails_long(), tr.length, kind)
		assert_gt(all.filter(func(r: Dictionary) -> bool: return r.what == "gem").size(), 90)
		assert_gt(all.filter(func(r: Dictionary) -> bool: return r.what == "spike").size(), 25)
		var last := -1.0
		for r in all:
			assert_true(float(r.s) >= last)
			last = r.s
			if r.what == "spike":
				# 1.15 m is a hit.
				assert_true(absf(float(r.a) - Run.good_line(r.s, kind)) * Run.R > 1.3, "kind %d: a crystal on the good line at %.0f" % [kind, r.s])


func test_nothing_stands_at_the_gap() -> void:
	var gap := Run.gap_at(tr.length)
	for kind in 4:
		for r in Run.lay_out(Run.rails_long(), tr.length, kind):
			if r.what != "gem":
				assert_true(float(r.s) < gap.x - 20.0 or float(r.s) > gap.y + 20.0, "%s at %.0f" % [r.what, r.s])


func test_the_faces_are_there_but_for_the_gap() -> void:
	var gap := Run.gap_at(tr.length)
	var whole: Array = Run._faces(tr, 600.0, 660.0, gap)
	assert_eq((whole[0] as PackedVector3Array).size(), 30 * Run.SIDES * 6)
	var none: Array = Run._faces(tr, gap.x + 2.0, gap.y - 2.0, gap)
	assert_eq((none[0] as PackedVector3Array).size(), 0)
	# Seen from inside: the first face of the floor looks up.
	var x := tr.at(601.0)
	var up := 0
	for i in range(0, Run.SIDES * 6, 3):
		var p: Vector3 = whole[0][i]
		var to_middle := (x.origin + x.basis.y * Run.R) - p
		up += 1 if (whole[1][i] as Vector3).dot(to_middle) > 0.0 else 0
	assert_eq(up, Run.SIDES * 2)


func test_she_gets_there() -> void:
	for kind in 4:
		var line := Run.par(tr.length, Run.rails_long(), kind)
		assert_between(line.size() * Run.EVERY, 85.0, 175.0)
		assert_gt(float(line[-1][0]) * 0.1, tr.length - 12.0)
		# (caves_run_probe.gd --as=good rides it clean in 106.3 s: close behind her, or close before.)
		assert_between(line.size() * Run.EVERY, 107.5, 113.0, "a first clean ride beats her, and not by much")


func test_another_kind_of_day_and_what_it_pays() -> void:
	assert_eq(Run.kind(0, -1, 9), Run.RACE)
	assert_eq(Run.kind(1, 9, 10), Run.DARK)
	assert_eq(Run.kind(2, 10, 10), Run.DARK)
	assert_eq(Run.kind(3, 12, 20), Run.FALLING)
	assert_eq(Run.worth(0, false, true), 0)
	assert_eq(Run.worth(400, true, true), Run.MOST + Run.BEAT)
	assert_lt(Run.worth(400, true, false), 30)


func test_every_line_is_short() -> void:
	var src := FileAccess.get_file_as_string("res://world/caves_run.gd")
	for m in RegEx.create_from_string("\"([A-Z][^\"]*[.!?])\"").search_all(src):
		assert_lt(m.get_string(1).length(), 33, m.get_string(1))
