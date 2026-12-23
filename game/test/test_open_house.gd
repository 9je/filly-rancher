extends GutTest
## OPEN HOUSE (world/open_house.gd): when Sunny Acres is a home, who has the yard, who comes to visit.

const Open := preload("res://world/open_house.gd")


func _story() -> Story:
	return Story.new()


func test_it_is_real_from_the_morning_after() -> void:
	var s := _story()
	assert_false(Open.is_real(s, 9))
	s.set_flag(Open.FLAG)
	s.set_var(Open.SINCE, 9)
	assert_false(Open.is_real(s, 9))
	assert_true(Open.is_real(s, 10))


func test_the_yard_and_the_visits() -> void:
	var s := _story()
	assert_eq(Open.yard(s, 11), {})
	for i in 14:
		Open.note(s, PonyInstance.create(&"lyra"), "the Haylofts", 10 + i)
	var all: Array = s.get_var(Open.HOMED, [])
	assert_eq(all.size(), Open.KEEPS)
	assert_eq(int(Open.yard(s, 20).cycle), 19, "the newest who has slept there")
	assert_eq(Open.visitor(all, 0, 12), {}, "nopony before she has moved in")
	assert_eq(int(Open.visitor(all, 0, 30).cycle), 12)
	assert_eq(int(Open.visitor(all, 13, 30).cycle), 13, "round and round")


func test_nothing_is_owed_any_more() -> void:
	var l := Ledger.new()
	l.balance = 900
	l.quota = 5
	l.shut(12)
	assert_true(l.closed)
	assert_eq(l.payable(), 0)
	assert_false(l.is_collection_day_due(12))


func test_what_they_say_fits() -> void:
	for f: String in SunnyAcres.FAMILIES:
		for h in Open.HI:
			assert_lt((h % f if h.contains("%s") else h).length(), 34)
