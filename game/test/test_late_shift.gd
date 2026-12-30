extends GutTest
## The late shift (world/late_shift.gd): from which day and on which nights, what you word comes by post, the flowers can be done by two and
## not by him alone, and what the sign says.
const Late := preload("res://world/late_shift.gd")
const Camp := preload("res://world/crusader_camp.gd")
const TestCamp := preload("res://test/test_camp.gd")
const Crew := preload("res://test/test_crusaders.gd")
const Host := preload("res://world/crusaders.gd")
const Sign := preload("res://world/late_sign.gd")
const Desk := preload("res://world/late_desk.gd")
const Beds := preload("res://world/late_beds.gd")
const Tales := preload("res://world/camp_tales.gd")
const OpenGround := preload("res://world/open_ground.gd")
const NIGHT := 3


class Home extends TestCamp.Home:
	var camp: Node3D
	var real := false
	var bits := 0
	func crusader_camp() -> Node3D:
		return camp
	func homes_real() -> bool:
		return real
	func _player_name() -> String:
		return "Clover"


var home: Home
var you: Crew.You
var l: Late


func before_each() -> void:
	seed(5)
	home = Home.new()
	add_child_autofree(home)
	you = Crew.You.new()
	home.add_child(you)
	var flat := func(_x: float, _z: float) -> float: return 0.0
	home.host = Host.new()
	home.add_child(home.host)
	home.host.setup(home, you, flat)
	home.host.set("pay", func(n: int) -> void: home.bits += n)
	home.camp = Camp.new()
	home.add_child(home.camp)
	home.camp.setup(home, you, flat)
	l = Late.new()
	home.add_child(l)
	l.setup(home, you, flat)


func _vars() -> Dictionary:
	return home._game_state.story.vars


func _go(p: Vector3) -> void:
	you.global_position = p


func test_which_nights() -> void:
	assert_false(l.due(6, NIGHT), "not before Day 8")
	assert_true(l.due(7, NIGHT))
	assert_true(l.due(13, 2), "from dusk")
	assert_false(l.due(13, 1), "not by day")
	home.real = true
	assert_false(l.due(13, NIGHT), "none once the homes are real")


func test_the_words_you_give_come_by_post() -> void:
	home.gone = [&"lyra"]
	var d: Desk = l.parts[0]
	d.stand(0, 8)
	_go(d.at + Basis(Vector3.UP, d._root.rotation.y) * Vector3(0, 0, 1.4))
	for n in Desk.A_NIGHT:
		assert_eq(l.offer(you.global_position), "help him write", "card %d" % n)
		if not d.busy:
			assert_true(l.use())
		var words := {}
		for q in 2:
			for i in 2000:
				if d.cards.visible:
					break
				d._process(0.05)
			words[d._order[d._q]] = d.cards.call("word")
			assert_true(l.use(), "takes a word")
		for i in 60:
			if int(_vars().get("late_cards", 0)) == n + 1:
				break
			d._process(0.05)
		for k: String in words:
			assert_eq(_vars().late_next[k], words[k])
		assert_eq(_vars().late_next.pony, "Lyra Heartstrings")
		if n < Desk.A_NIGHT - 1:
			d.leave()
	for i in 200:
		d._process(0.05)
	assert_true(d.done)
	assert_false(d.busy, "and lets you go")
	assert_eq(l.offer(you.global_position), "")
	assert_eq(home.bits, Desk.PAYS * Desk.A_NIGHT)
	var lib := StoryLibrary.new()
	lib.load_all()
	var letter: Dictionary = lib.by_id(&"late_card#3").render(_vars().late_next)
	assert_false("\n".join(letter.body).contains("{"), "every gap is filled")
	d.down()


func test_every_picture_is_there() -> void:
	for k: String in Desk.ASKS:
		for s: Array in Desk.ASKS[k][1]:
			for c: Array in s:
				assert_true(Tales.CELLS.has(c[0]), c[0])


func test_he_never_gets_round_alone() -> void:
	var b: Beds = l.parts[1]
	b.stand(0, 8)
	_go(b.at + Vector3(20, 0, 0))
	for i in 60 * 30:
		b._process(1.0 / 30.0)
		if i % 30 == 0:
			await get_tree().process_frame
	assert_false(b.done)
	for i in Beds.FLOWERS:
		_go(b._f[i].global_position)
		if b._wet[i] <= 0.0:
			assert_eq(l.offer(you.global_position), "paint it", "flower %d" % i)
			assert_true(l.use())
	assert_true(b.done, "two of you can")
	assert_eq(home.bits, Beds.PAYS)
	b.down()


func test_a_night_pays_once_a_load_in_between_or_not() -> void:
	l._day = 8
	for p in l.parts:
		l.finished(p)
	var again := Late.new()
	home.add_child(again)
	again.setup(home, you, func(_x: float, _z: float) -> float: return 0.0)
	_go(Vector3(900, 0, 900))
	again.tick(NIGHT, 8)
	assert_eq(again.parts.map(func(p: Node3D) -> bool: return p.get("done")), [true, true, false])
	assert_true(again.is_finished(again.parts[2]), "the sign asks for itself")
	again.tick(NIGHT, 9)
	assert_false(again.parts[0].get("done"), "tomorrow is another")
	assert_false(again.is_finished(again.parts[2]))


func test_the_frog_is_not_a_flower() -> void:
	var b: Beds = l.parts[1]
	b.stand(0, 8)
	_go(b._frog_at)
	assert_eq(b.at_hoof(you.global_position), -1)
	assert_true(l.use())
	assert_true(b._frogged)
	assert_false(b.done)
	b.down()


func test_what_the_sign_says() -> void:
	var says := func(which: Array) -> String: return "".join(which.map(func(i: int) -> String: return "SUNNYACRES"[i]))
	assert_eq(says.call(Sign.ALL), "SUNNYACRES")
	assert_eq(says.call(Sign.ACES), "SUNNYACES")
	assert_eq(says.call(Sign.YES), "YES")
	assert_eq(says.call(Sign.SNARES), "SNARES")
	assert_eq(says.call(Sign.US), "US")
	assert_eq(says.call(Sign.SUE), "SUE")
	assert_eq(says.call(Sign.SURE), "SURE")
	for n: Array in Sign.NIGHTS:
		assert_eq(n[-1][0], Sign.ALL, "it ends right")


func test_where_they_stand_is_open() -> void:
	if not OpenGround.ready():
		pass_test("no map in this valley")
		return
	for w: Array in [[Desk.SPOTS, 3.0], [Beds.SPOTS, 3.6], [Sign.SPOTS, 3.6], [Camp.SPOTS, 3.9]]:
		for s: Array in w[0]:
			assert_gt(OpenGround.room(s[0].x, s[0].y), w[1], str(s[0]))
