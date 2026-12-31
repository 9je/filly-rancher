extends GutTest
## EVERY PONY'S GAME SAYS WHAT TO DO, in a few plain words, in her show and in every part of it (owner 2026-12-31: "Unclear what to do or
## how things work"). char_game.gd task(), shown by ui/task_card.gd.

const Reg := preload("res://char_games/registry.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const Traits := preload("res://systems/pony_traits.gd")
const NOT_GAMES: Array[String] = ["char_game", "registry", "tumble_helper", "kerfuffle"]
const MOST_WORDS := 6
const MOST_LETTERS := 34
## How far you are with it, beside the line (char_game.gd count(): "how many?" was asked of nearly every game, 2026-12-31): what in each
## game it goes by. Set one further, it says one more.
const COUNTS := {"aloeblossom": "lit", "berrypunch": "got", "bonbon": "fooled", "braeburn": "leg", "caramel": "got",
	"carrottop": "got", "cheerilee": "question", "cloudchaser": "got", "derpyhooves": "got", "fluttershy": "safe", "lotusblossom": "got",
	"mane_allgood": "finds", "marblepie": "hits", "maudpie": "good", "milkyway": "got", "pinkiepie": "hits", "pokeypierce": "next_i",
	"rainbowdash": "next", "rarity": "got", "redheart": "given", "scootaloo": "cleared", "shiningarmor": "blocks", "soarin": "eaten",
	"spitfire": "drill", "starlightglimmer": "hits", "sunsetshimmer": "hops", "sweetiebelle": "next", "trixie": "found", "twilight": "next"}
## Nothing to count as they begin: one thing to do.
const NO_COUNT: Array[String] = ["applebloom", "octavia", "cocopommel", "minuette", "nightlight"]


class Meadow extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func tree_near(_p: Vector3, _r: float) -> Vector3:
		return Vector3.INF


class You extends CharacterBody3D:
	func play_once(_c: StringName) -> void:
		pass


func _ids() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at("res://char_games"):
		if f.ends_with(".gd") and f.get_basename() not in NOT_GAMES:
			out.append(f.get_basename())
	return out


## The words of task() and of what it calls, out of the file.
func _lines_of(id: String) -> Array[String]:
	var src := FileAccess.get_file_as_string("res://char_games/%s.gd" % id)
	var out: Array[String] = []
	var said := RegEx.create_from_string("(?<!&)\"([^\"]*)\"")
	for fn: String in ["func task() -> String:", "func _strings_task() -> String:"]:
		var at := src.find("\n" + fn)
		if at < 0:
			continue
		var end := src.find("\nfunc ", at + 5)
		for line in src.substr(at + fn.length() + 1, (end if end > 0 else src.length()) - at - fn.length() - 1).split("\n"):
			if not line.strip_edges().begins_with("#") and (line.contains("return") or line.contains(" if ")):
				for m in said.search_all(line):
					out.append(m.get_string(1))
	return out


func _fits(id: String, line: String) -> void:
	var words := line.split(" ", false)
	assert_between(words.size(), 1, MOST_WORDS, "%s: \"%s\"" % [id, line])
	assert_lte(line.length(), MOST_LETTERS, "%s: \"%s\"" % [id, line])
	assert_false(line.contains(char(0x2014)), "%s: \"%s\"" % [id, line])


## Whatever E does at this moment has a word beside it, two at most.
func _says_what_e_does(id: String, g: Node3D) -> void:
	if not bool(g.call("can_act")):
		return
	var w := String(g.call("act_word"))
	if w == "" or w.split(" ", false).size() > 2 or w.length() > 12:
		assert_between(w.split(" ", false).size(), 1, 2, "%s: E does \"%s\"" % [id, w])


## "2/5" or "40%", and never more than there are.
func _is_count(s: String) -> bool:
	if s.ends_with("%"):
		return s.trim_suffix("%").is_valid_int()
	var two := s.split("/")
	return two.size() == 2 and two[0].is_valid_int() and two[1].is_valid_int() and int(two[0]) >= 0 and int(two[0]) <= int(two[1])


## Every game with an E of its own has that word, whatever part it is for.
func test_every_e_has_a_word() -> void:
	var n := 0
	for id in _ids():
		var src := FileAccess.get_file_as_string("res://char_games/%s.gd" % id)
		var at := src.find("\nfunc can_act()")
		if at < 0:
			continue
		var body := src.substr(at, src.find("\nfunc ", at + 5) - at)
		if body.count("return") == 1 and body.contains("return false"):
			continue
		n += 1
		assert_true(src.contains("\nfunc act_word() -> String:"), id + " has an E with no word")
	assert_gt(n, 15)


func test_every_line_there_is_fits() -> void:
	assert_gt(_ids().size(), 35)
	for id in _ids():
		var lines := _lines_of(id)
		assert_gt(lines.size(), 0, id + " says nothing")
		for l in lines:
			_fits(id, l)


## Her game, not begun, on level ground with nothing else on it.
func _in_a_meadow(id: String) -> Node3D:
	var world: Node3D = add_child_autofree(Meadow.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	world.add_child(body)
	var you := You.new()
	world.add_child(you)
	you.global_position = Vector3(0, 0.05, 6)
	var pony: Node3D = PonyScene.instantiate()
	world.add_child(pony)
	pony.call("setup", load("res://data/ponies/%s.tres" % ("pinkiepie" if id == "pinkamena" else id)))
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	var g: Node3D = Reg.make(StringName(id))
	g.set(&"pony", pony)
	g.set(&"player", you)
	g.set(&"world", world)
	world.add_child(g)
	return g


## THE PAUSE MENU STOPS HER GAME, all of it: Rainbow Dash scored while you were in it (2026-12-31). What you left is what you find.
func test_nothing_goes_on_while_it_is_paused() -> void:
	for f in DirAccess.get_files_at("res://char_games"):
		if f.ends_with(".gd") and f != "tumble_helper.gd":
			var n := 0
			for line in FileAccess.get_file_as_string("res://char_games/" + f).split("\n"):
				n += 1
				if line.contains("create_timer("):
					assert_true(line.contains(", false)"), "%s:%d runs on while it is paused" % [f, n])
	var g := _in_a_meadow("rainbowdash")
	g.call("begin")
	for i in 60 * 24:
		if i % 6 == 0:
			await get_tree().physics_frame
		g.call("_process_game", 1.0 / 60.0, 2.0)
		if float(g.get(&"play_t")) > 1.0:
			break
	assert_eq(g.get(&"phase"), &"play")
	# (You have won her race; a second later she gives herself the point for it.)
	g.call("_next_stage")
	var was := _state_of(g)
	get_tree().paused = true
	await get_tree().create_timer(3.0, true).timeout
	var now := _state_of(g)
	get_tree().paused = false
	assert_eq(now, was)
	await get_tree().create_timer(1.6, true).timeout
	assert_ne(_state_of(g), was, "and it goes on after")


func _state_of(g: Node3D) -> Dictionary:
	var out := {}
	for p in g.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p.type) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_STRING_NAME, TYPE_VECTOR3]:
			out[p.name] = g.get(p.name)
	return out


## Set up in an empty meadow, shown, and then your turn with nobody doing anything.
func test_it_says_so_from_the_first_moment_and_does_not_flicker() -> void:
	var was_night: bool = Traits.night
	for id in _ids():
		var g := _in_a_meadow(id)
		var world: Node3D = g.get(&"world")
		var you: CharacterBody3D = g.get(&"player")
		var pony: Node3D = g.get(&"pony")
		Traits.night = id == "twilight"  # (Her stars are out at night only.)
		g.call("begin")
		var was := ""
		var held := 0.0
		var dt := 1.0 / 60.0
		var in_play := 0.0
		var short := 0
		var counted := false
		for i in 60 * 24:
			if i % 6 == 0:
				await get_tree().physics_frame
			var off := (pony.global_position - you.global_position) * Vector3(1, 0, 1)
			if off.length() > 6.5 and g.get(&"phase") == &"show":
				you.global_position += off.normalized() * 0.1  # (Over to her: her show waits for you.)
			g.call("_process_game", dt, off.length())
			var line := String(g.call("task"))
			if line == "":
				assert_ne(line, "", "%s says nothing in its %s" % [id, g.get(&"phase")])
				break
			if line != was:
				_fits(id, line)
				# (Once a second at most; the end of her show is a change of its own.)
				if was != "" and held < 1.0 and in_play > 1.0:
					short += 1
				held = 0.0
				was = line
			held += dt
			_says_what_e_does(id, g)
			var far := String(g.call("count"))
			if far != "" and not _is_count(far):
				assert_true(false, "%s counts \"%s\"" % [id, far])
				break
			if g.get(&"phase") == &"play":
				# (What she did to show you is not yours: 2/18 stood there before you had moved. A stranger, 2026-12-31.)
				if in_play == 0.0 and far != "" and id not in NO_COUNT and id != "pinkamena":  # (Hers: two guests of four have kept their seats, and you see them.)
					assert_true(far.begins_with("0"), "%s begins your turn at %s" % [id, far])
				counted = counted or far != ""
				in_play += dt
				if in_play > 8.0:
					break
		assert_gt(in_play, 0.0, "%s never got to your turn (%s, %s s)" % [id, g.get(&"phase"), g.get(&"t")])
		assert_true(counted or id in NO_COUNT, id + " never says how far you are")
		if COUNTS.has(id):
			var by := String(COUNTS[id])
			if "_hers" in g:
				g.set("_hers", 0)  # (What she had put in before you began is not counted.)
			g.set(by, 0)
			var none := String(g.call("count"))
			g.set(by, 1)
			assert_ne(String(g.call("count")), none, "%s: one more %s, and it still says \"%s\"" % [id, by, none])
		assert_lte(short, 0, "%s changes its mind: last \"%s\"" % [id, was])
		world.free()
	Traits.night = was_night


## The parts a game has, by the names it gives them: each set by hand, and it still says something that fits.
func test_every_part_has_a_line() -> void:
	var gone := RegEx.create_from_string("\\b_(?:go|to|to_state|go_on|go_sub|enter)\\(&\"(\\w+)\"\\)")
	var put := RegEx.create_from_string("(?m)^\\t+(\\w+) = &\"(\\w+)\"")
	var parts := 0
	for id in _ids():
		var src := FileAccess.get_file_as_string("res://char_games/%s.gd" % id)
		var where: Dictionary = {}
		for m in gone.search_all(src):
			for v: String in ["st", "sub"]:
				where["%s %s" % [v, m.get_string(1)]] = true
		for m in put.search_all(src):
			where["%s %s" % [m.get_string(1), m.get_string(2)]] = true
		for w: String in where:
			var v := w.get_slice(" ", 0)
			var g: Node3D = Reg.make(StringName(id))
			if v in g and g.get(v) is StringName and v != "phase":
				g.set(&"phase", &"play")
				g.set(v, StringName(w.get_slice(" ", 1)))
				_fits(id + " " + w, String(g.call("task")))
				parts += 1
			g.free()
	assert_gt(parts, 150)


## YOU FELL THROUGH THE GROUND (at the Strip, before Rainbow Dash's race; seven films of it, 2026-12-31): her tent was set up over you as you
## ran by, it pushed you out by the shortest way, and that was down, through a ground that only holds from above.
func test_nothing_solid_set_down_over_you_pushes_you_through_the_ground() -> void:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var tri := ConcavePolygonShape3D.new()
	tri.set_faces(PackedVector3Array([Vector3(-40, 0, -40), Vector3(40, 0, -40), Vector3(40, 0, 40), Vector3(-40, 0, -40), Vector3(40, 0, 40), Vector3(-40, 0, 40)]))
	cs.shape = tri
	floor_body.add_child(cs)
	add_child_autofree(floor_body)
	for tent: StringName in [&"ip_tent_a", &"ip_tent_b", &"ip_tent_c", &"ip_board"]:
		for off: Vector3 in [Vector3.ZERO, Vector3(0.4, 0, 0.2), Vector3(0.9, 0, 0), Vector3(1.4, 0, -0.5)]:
			var you := You.new()
			var body := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.42
			cap.height = 1.3
			body.shape = cap
			body.position.y = 0.65
			you.add_child(body)
			you.collision_mask = 15
			add_child(you)
			you.global_position = Vector3(0, 0.02, 0)
			var g: Node3D = (load("res://char_games/rainbowdash.gd") as GDScript).new()
			add_child(g)
			g.set("player", you)
			for i in 40:
				if i == 6:
					g.call("solid_model", tent, off, 1.0, Vector3(0, 0, 1))
				await get_tree().physics_frame
				you.velocity = Vector3(3.0 if i > 20 else 0.0, you.velocity.y - 0.16, 0)
				you.move_and_slide()
			assert_gt(you.global_position.y, -0.2, "%s set down %s from you: under the ground" % [tent, off])
			g.free()
			you.free()
