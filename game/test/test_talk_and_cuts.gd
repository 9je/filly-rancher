extends GutTest
## THE OWNER'S TWO NOTES OF 2026-12-26: "weird dialogue pacing" and "Cameras changing several times in a short period in several
## cutscenes looks bad". One pony at a time, to the end of her line, and one camera for one beat.
const Bark := preload("res://ui/bark.gd")
const Timing := preload("res://test/test_voice_timing.gd")


func before_each() -> void:
	Bark.nopony_talks()


func _scene() -> Node3D:
	var world := Node3D.new()
	add_child_autofree(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	return world


func _voices(n: Node) -> Array:
	return n.find_children("*", "AudioStreamPlayer", true, false).filter(func(v: Node) -> bool: return not v.is_queued_for_deletion())


func test_the_next_to_speak_waits_for_the_first() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var a := StageActor.new()
	a.id = &"mayor"
	a.acting = autofree(PonyActing.new())
	world.add_child(a)
	var b := StageActor.new()
	b.id = &"trixie"
	b.acting = autofree(PonyActing.new())
	world.add_child(b)
	var first := "mayor/say_that_ll_be_the_mail"
	var secs := (load("res://assets/audio/voice/proof/%s.wav" % first) as AudioStream).get_length()
	var seen := []
	await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": secs * 0.6, "call": func() -> void:
		a.speak(first, "...That'll be the mail.", c)
		b.speak("trixie/say_ta_da_another", "Ta-da! Another!", c)
		get_tree().create_timer(secs * 0.5).timeout.connect(func() -> void: seen.append([_voices(a).size(), _voices(b).size(), (c.get("_caption") as Label).text]))
		get_tree().create_timer(secs + 0.5).timeout.connect(func() -> void: seen.append([_voices(b).size(), c.playing, (c.get("_caption") as Label).text]))}], {"host": world})
	assert_eq(seen, [[1, 0, "...That'll be the mail."], [1, true, "Ta-da! Another!"]], "one, then the other; and the film waits for the end of it")
	assert_almost_eq(Bark.talk_left(), 0.0, 0.05, "to the last word")


func test_words_go_when_they_have_been_said() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var text := "...That'll be the mail."
	var up := []
	await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 4.4, "call": func() -> void:
		c.line(text, &"mayor")
		Bark.narrate(c, &"mayor", text)
		for t: float in [0.8, 4.0]:
			get_tree().create_timer(t).timeout.connect(func() -> void: up.append(c.get("_cap_target")))}], {"host": world})
	assert_eq(up, [1.0, 0.0], "there while she says it, gone after")


func test_a_bark_in_play_lets_the_other_finish() -> void:
	var world := _scene()
	var one := Node3D.new()
	var two := Node3D.new()
	world.add_child(one)
	world.add_child(two)
	Bark.pop(one, "...That'll be the mail.", 0.5, &"mayor")
	assert_not_null(one.get_node_or_null(^"BarkVoice"))
	var l := Bark.pop(two, "Ta-da! Another!", 1.0, &"trixie")
	assert_null(two.get_node_or_null(^"BarkVoice"), "not over her")
	assert_false(l.visible, "nor the words")
	await wait_seconds(Bark.talk_left() - 1.0)
	assert_not_null(two.get_node_or_null(^"BarkVoice"), "but after her")
	assert_true(l.visible)


func test_when_a_camera_goes_on_and_when_it_cuts() -> void:
	var her := Vector3(0, 1, 0)
	var cam := Vector3(0, 1.3, 4)
	assert_true(Cinematic.goes_on(cam, her, 40.0, Vector3(1.2, 1.3, 3.6), her, 38.0, 3.6, false), "the same picture from a little to the side is no cut")
	assert_false(Cinematic.goes_on(cam, her, 40.0, Vector3(3.4, 1.3, 2.0), her, 38.0, 3.6, false), "from well round her it is a new one")
	assert_true(Cinematic.goes_on(cam, her, 40.0, Vector3(2.6, 1.3, 2.6), her, 38.0, 3.0, true), "but not the third in a few seconds")
	assert_false(Cinematic.goes_on(cam, her, 40.0, Vector3(9, 1.3, 4), Vector3(9, 1, 0), 38.0, 3.0, true), "somepony else has a camera of her own")
	assert_false(Cinematic.goes_on(cam, her, 40.0, Vector3(0, 1.3, 1.2), her, 30.0, 3.6, false), "nor is a face the same as the whole of her")


func test_the_camera_goes_over_and_a_marked_shot_cuts() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var mover := StageActor.new()
	world.add_child(mover)
	mover.position = Vector3(4, 0, -4)
	for row: Array in [[{}, 0], [{"cuts": true}, 1], [{"call": func() -> void: mover.position.x += 1.0}, 1]]:
		var jumps := [0]
		var last := [Vector3.INF]
		var look := func() -> void:
			var cam := get_viewport().get_camera_3d()
			if last[0] != Vector3.INF and cam.global_position.distance_to(last[0]) > 0.4:
				jumps[0] += 1
			last[0] = cam.global_position
		var second := {"from": Vector3(1.2, 1.3, 3.6), "look": Vector3(0, 1, 0), "fov": 40.0, "time": 1.2}
		second.merge(row[0])
		c.play([{"from": Vector3(0, 1.3, 4), "look": Vector3(0, 1, 0), "fov": 40.0, "time": 0.6}, second], {"host": world})
		while c.playing:
			await get_tree().process_frame
			if c.playing and get_viewport().get_camera_3d().name.begins_with("CinematicCamera"):
				look.call()
		assert_eq(jumps[0], row[1], str(row))


## Every film there is, as it is written: [where, film].
func _films() -> Array:
	var t: Node = autofree(Timing.new())
	t.before_all()
	var out: Array = []
	for dir: String in Timing.DIRS:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "gd":
				for film: Dictionary in t.films(FileAccess.get_file_as_string(dir + "/" + f)):
					film.t = t
					out.append(["%s %s" % [f, film.of], film])
	return out


func test_no_film_cuts_three_times_in_five_seconds() -> void:
	var n := 0
	for r: Array in _films():
		n += 1
		assert_lt(int(r[1].busy), 3, "%s (line %d) cuts at %s: hold a shot longer, or let one move on into the next (\"holds\": true); a crash or a kick says \"cuts\": true" % [r[0], r[1].row, r[1].cuts])
	assert_gt(n, 400, "it found them")


func test_it_would_have_caught_the_old_ones() -> void:
	var t: Node = autofree(Timing.new())
	t.before_all()
	var shots := "[" + ", ".join([1.7, 1.9, 1.2, 2.0, 3.0].map(func(s: float) -> String: return "{\"from\": a, \"look\": b, \"time\": %.1f}" % s)) + "]"
	assert_eq(int(t.films("\nfunc x() -> void:\n\tawait cin.play(" + shots + ", {})\n")[0].busy), 3)


## The silences between two voiced lines that are longer than LONG, and what is in them. A new one has to say why.
const LONG := 2.6
const BUSY_THEN := {
	"caves_story.gd _find_her": "Maud's side of it, and she has captions only",
	"gala_story.gd _at_the_door": "the guard's side of it",
	"gala_story.gd _the_thread": "the dress comes undone",
	"heist_board.gd _meet": "his plan, from the roof down",
	"hurricane.gd _play": "you play it",
	"last_one.gd _after_you": "the scarf goes to her",
	"mail_round.gd _intro": "the sack lands on her",
	"rainboom_day.gd _before": "the wings burn, and down",
	"rainbow_run.gd _intro": "the run is laid",
	"rainbow_run.gd _photo": "the gray one does what she does",
	"rainbow_run.gd _top": "the herd goes by",
	"see_saw.gd _up_and_down": "up, and down",
	"sight_invited.gd _welcome": "Tumble's go",
	"trixie_show.gd _ribbons": "ribbons",
	"trixie_show.gd _goes_in": "the apple drops, and no thud",
	"vanishing_cabinet.gd _finale": "in she goes, and the latch",
	"derpy_opening.gd run": "the wall",
	"fluttershy_hi.gd run": "is it only you, and out they all come",
	"maud_boulder.gd run": "that rock",
	"mayor_intro.gd run": "Derpy, off camera",
}


func test_no_long_silence_that_nothing_fills() -> void:
	for r: Array in _films():
		var last := -1.0
		for l: Array in r[1].lines:
			if last >= 0.0 and float(l[0]) - last > LONG:
				assert_true(BUSY_THEN.has(r[0]), "%s: %.1f s of nothing before %s" % [r[0], float(l[0]) - last, l[1]])
			last = float(l[0]) + float(r[1].t._seconds(l[1]))
