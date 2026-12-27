extends GutTest
## NOPONY TALKS OVER HERSELF (owner, 2026-12-24: the Mayor's lines "stacked on top of each other").
## Reads the scenes' own source: every shot list, the lines in it and how long after the cut each is
## said, against how long its take really is. A take must be over before the next line, and before
## the last shot is.

const Bark := preload("res://ui/bark.gd")
const MayorIntro := preload("res://encounters/scenes/mayor_intro.gd")
const PROOF := "res://assets/audio/voice/proof/"
const DIRS: Array[String] = ["res://world", "res://encounters/scenes", "res://encounters/visits"]

var _call := RegEx.create_from_string("(?:speak|narrate|say_after|_says|says|_line|_say|say|say\\.call)\\(((?:[^()\"\\n]|\"(?:[^\"\\\\\\n]|\\\\.)*\"|\\((?:[^()\"\\n]|\"(?:[^\"\\\\\\n]|\\\\.)*\")*\\))*)\\)")
var _quoted := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
var _lead := RegEx.create_from_string("(?:later|_after\"?)[(,]\\s*([\\d.]+)(?: if [^,]*)?,\\s*func")
var _first := RegEx.create_from_string("^\\s*([\\d.]+),")
## The Mayor's says("...", when) while you work (world/improve.gd).
var _when := RegEx.create_from_string("\", ([\\d.]+)$")
var _mayor := RegEx.create_from_string("&\"(\\w+)\", ([\\d.]+), [\\d.]+$")
var _time := RegEx.create_from_string("\"time\":\\s*([\\d.]+)")
var _pause := RegEx.create_from_string("tween_interval\\(([\\d.]+)\\)|set_delay\\(([\\d.]+)\\)")
var _prefix := RegEx.create_from_string("speak\\(\"([\\w/%]+_)\" \\+")
## A scene's own say(who, "take", ...): whoever says it, her take is <her id>/<the scene's prefix><take>.
var _scene := RegEx.create_from_string("\"%s/(\\w+_)%s\" %")
## A shot made by a helper: [its name and bracket, where its length is].
var _made := {
	"face_shot(": RegEx.create_from_string("^face_shot\\([^,]+,[^,]+,[^,]+, ([\\d.]+), func"),
	"_your_face(": RegEx.create_from_string("^_your_face\\([^,]+,[^,]+, ([\\d.]+), func"),
	"_host_says(": RegEx.create_from_string(", ([\\d.]+)\\)$"),
	"_face_shot(": RegEx.create_from_string("(?s)^_face_shot\\((?:-?[\\d.]+, -?[\\d.]+, ([\\d.]+), |.*?[a-z)], ([\\d.]+), [\\d.]+, func)"),
	"_close(": RegEx.create_from_string("(?s)^_close\\(.*?[a-z)], ([\\d.]+), [\\d.]+, func"),
	"_wide(": RegEx.create_from_string("(?s)^_wide\\(.*?[a-z)], ([\\d.]+), [\\d.]+, func"),
}
## Names other scenes use for other things: one of these with no length in it is no shot.
const LOOSE: Array[String] = ["_face_shot(", "_close(", "_wide("]
var _takes := {}


func before_all() -> void:
	for who in DirAccess.get_directories_at(PROOF):
		for f in ResourceLoader.list_directory(PROOF + who):
			if f.ends_with(".wav"):
				_takes["%s/%s" % [who, f.get_basename()]] = PROOF + who + "/" + f


func _seconds(take: String) -> float:
	return (load(_takes[take]) as AudioStream).get_length()


## The take a call plays, "" when it has none: its own name, the file's prefix and its name, or say_<words>.
func _take(args: String, src: String) -> String:
	var q: Array[String] = []
	for m in _quoted.search_all(args):
		q.append(m.get_string(1))
	if q.is_empty():
		return ""
	if _takes.has(q[0]):
		return q[0]
	for p in _prefix.search_all(src):
		if _takes.has(p.get_string(1) + q[0]):
			return p.get_string(1) + q[0]
	for p in _scene.search_all(src):
		var hers := _longest(p.get_string(1) + q[0])
		if hers != "":
			return hers
	if q[0].begins_with("%s/"):
		return _longest(q[0].trim_prefix("%s/"))
	var said := Bark.take_for(&"x", q[-1]).get_file().get_basename()
	for t: String in _takes:
		if said.length() > 4 and t.ends_with("/" + said):
			return t
	return ""


## Of everypony who may say it, the slowest.
func _longest(key: String) -> String:
	var best := ""
	for t: String in _takes:
		if t.get_file() == key and (best == "" or _seconds(t) > _seconds(best)):
			best = t
	return best


## [start, end] of every dictionary in `src` with one "time" in it, in order; and the depth's owner,
## the list it sits in, so two films are not run together.
func _shots(src: String) -> Array:
	var open: Array = []
	var out: Array = []
	var quoted := false
	var i := 0
	while i < src.length():
		var c := src[i]
		if quoted:
			if c == "\\":
				i += 1
			elif c == "\"" or c == "\n":
				quoted = false
		elif c == "\"":
			quoted = true
		elif c == "#":
			i = src.find("\n", i)
			if i < 0:
				break
		elif c == "(":
			var name := src.substr(src.rfind("\n", i) + 1, i - src.rfind("\n", i))
			for made: String in _made:
				if name.ends_with(made) and not name.ends_with("_" + made) and not name.begins_with("func "):
					open.append([made, i - made.length() + 1])
					break
			if open.is_empty() or not _made.has(open[-1][0]) or int(open[-1][1]) + (open[-1][0] as String).length() - 1 != i:
				open.append([c, i])
		elif c == ")":
			if not open.is_empty() and (open[-1][0] == "(" or _made.has(open[-1][0])):
				var o: Array = open.pop_back()
				if o[0] != "(" and not (LOOSE.has(o[0]) and is_inf(_length(src.substr(o[1], i - int(o[1]) + 1)))):
					out.append([o[1], i, _list(open, o[1])])
		elif c == "{" or c == "[":
			open.append([c, i])
		elif (c == "}" or c == "]") and not open.is_empty():
			var o: Array = open.pop_back()
			if c == "}" and src.substr(o[1], i - int(o[1])).count("\"time\":") == 1:
				out.append([o[1], i, _list(open, o[1])])
		i += 1
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## The list a shot sits in, or, in none, a film of its own.
func _list(open: Array, at: int) -> int:
	return open[-1][1] if not open.is_empty() and open[-1][0] == "[" else -at


## How long the shot is; INF when only the code knows.
func _length(body: String) -> float:
	for made: String in _made:
		if body.begins_with(made):
			var m: RegExMatch = (_made[made] as RegEx).search(body)
			return m.get_string(m.get_group_count() if m.get_string(1) == "" else 1).to_float() if m != null else INF
	var secs := _time.search(body)
	return secs.get_string(1).to_float() if secs != null else INF


## The wait a call at the end of `before` is in: on its own line, or on one of those its block is in.
func _waits(before: String) -> Array[RegExMatch]:
	var rows := before.split("\n")
	var depth := 1000
	for i in range(rows.size() - 1, -1, -1):
		var bare := rows[i].lstrip("\t")
		if i < rows.size() - 1 and (bare == "" or rows[i].length() - bare.length() >= depth):
			continue
		depth = rows[i].length() - bare.length()
		var found := _lead.search_all(rows[i])
		if not found.is_empty():
			return found
	return []


## Every line in one shot: [seconds after the cut, take].
func _lines(body: String, src: String) -> Array:
	var out: Array = []
	for m in _call.search_all(body):
		var args := m.get_string(1)
		var take := ""
		var lead := 0.0
		var its := _mayor.search(args)
		if its != null and MayorIntro.LINES.has(StringName(its.get_string(1))) and m.get_string().begins_with("say_after"):
			var row: Array = MayorIntro.LINES[StringName(its.get_string(1))]
			take = "%s/%s" % [row[0], Bark.take_for(row[0], row[1]).get_file().get_basename()]
			if not _takes.has(take):
				continue
			lead = its.get_string(2).to_float()
		else:
			take = _take(args, src)
			if take == "":
				continue
			var before := body.substr(0, m.get_start())
			var waits := _waits(before)
			if m.get_string().begins_with("says(") and _when.search(args) != null:
				lead = _when.search(args).get_string(1).to_float()
			elif _first.search(args) != null:
				lead = _first.search(args).get_string(1).to_float()
			elif not waits.is_empty():
				lead = waits[-1].get_string(1).to_float()
			else:
				for p in _pause.search_all(before):
					lead += p.get_string(1).to_float()
		out.append([lead, take])
	return out


## Every film in `src`: {row, of (its function), cuts, end, lines [[at, take]], busy (the most cuts in five seconds), marked}.
## A shot that goes on from "here" is no cut, and one marked `cuts` is meant.
func films(src: String) -> Array:
	var by := {}
	for s: Array in _shots(src):
		var body := src.substr(s[0], int(s[1]) - int(s[0]) + 1)
		if not by.has(s[2]):
			var fn := src.rfind("\nfunc ", s[0])
			if fn < 0 or src.rfind("\nstatic func ", s[0]) > fn:
				fn = src.rfind("\nstatic func ", s[0]) + 7
			by[s[2]] = {"row": src.count("\n", 0, s[0]) + 1, "of": src.substr(fn + 6, src.find("(", fn) - fn - 6), "cuts": [], "end": 0.0, "lines": [], "shots": [], "marked": []}
		var f: Dictionary = by[s[2]]
		for l: Array in _lines(body, src):
			f.lines.append([float(f.end) + float(l[0]), l[1]])
		if not f.shots.is_empty() and not body.contains("\"from\": \"here\"") and not body.contains("\"holds\": true"):
			f.cuts.append(f.end)
			if body.contains("\"cuts\": true"):
				f.marked.append(f.end)
		f.shots.append(_length(body))
		f.end = float(f.end) + (_length(body) if not is_inf(_length(body)) else 60.0)
	for f: Dictionary in by.values():
		f.lines.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		f.busy = 0
		var plain: Array = f.cuts.filter(func(c: float) -> bool: return not f.marked.has(c))
		for c: float in plain:
			f.busy = maxi(f.busy, plain.filter(func(d: float) -> bool: return d >= c and d < c + 5.0).size())
	return by.values()


func test_every_line_is_over_before_the_next() -> void:
	var checked := 0
	for dir in DIRS:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "gd":
				var src := FileAccess.get_file_as_string(dir + "/" + f)
				checked += _check(f, src)
	gut.p("%d scripted lines with a take" % checked)
	assert_gt(checked, 55, "the scenes' lines are being found")


func _check(file: String, src: String) -> int:
	var films := {}  # the list the shots are in -> [length so far, [[at, take], ...]]
	for s: Array in _shots(src):
		var body := src.substr(s[0], int(s[1]) - int(s[0]) + 1)
		var film: Array = films.get_or_add(s[2], [0.0, []])
		for l: Array in _lines(body, src):
			film[1].append([float(film[0]) + float(l[0]), l[1]])
		# A shot as long as its take is (the tour's beats) says so in code, not in a number.
		film[0] = float(film[0]) + _length(body)
	var n := 0
	for film: Array in films.values():
		var said: Array = film[1]
		said.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in said.size():
			var ends: float = float(said[i][0]) + _seconds(said[i][1])
			# (Two that start at the same moment are one or the other: an if and its else.)
			var j := i + 1
			while j < said.size() and float(said[j][0]) < float(said[i][0]) + 0.001:
				j += 1
			var room: float = float(said[j][0]) if j < said.size() else float(film[0])
			assert_lte(ends, room + 0.01, "%s: %s ends at %.2f s, and %s at %.2f s" % [file, said[i][1], ends,
				said[j][1] if j < said.size() else "the scene", room])
			n += 1
	return n


## THE DOLL AND THE SEE-SAW: every line in the films is found with its length, and what is called while you play is over
## before the next can come.
func test_the_first_week_moments() -> void:
	for row: Array in [["want_it", ["hi", "fine", "doll", "you", "solved", "mine"]], ["see_saw", ["plan", "four", "get", "hold", "applejack", "welcome", "blink"]]]:
		var src := FileAccess.get_file_as_string("res://world/%s.gd" % row[0])
		var found: Array = []
		for s: Array in _shots(src):
			var body := src.substr(s[0], int(s[1]) - int(s[0]) + 1)
			for l: Array in _lines(body, src):
				assert_lt(_length(body), 10.0, "%s: how long the shot of %s is" % [row[0], l[1]])
				found.append((l[1] as String).get_slice("_", 1))
		assert_eq(found, row[1], "%s: its lines" % row[0])
	var saw := load("res://world/see_saw.gd") as Script
	var c := saw.get_script_constant_map()
	for l: Array in c.HERS + c.FLATS:
		var take := "%s/saw_%s" % ["rainbowdash" if l in c.HERS else "applejack", l[0]]
		# (Flat for a second, up the tower, and she aims, and she falls.)
		assert_lt(_seconds(take), 1.0 + 2.15 + float(c.TELL) + float(c.FALL), take)
	var play := (load("res://world/want_play.gd") as Script).get_script_constant_map()
	for l: Array in play.ZAPPED:
		for who in ["twilight", "trixie"]:
			var take := "%s/zero_%s" % [who, l[0]]
			# (Trixie, who stands in for her, has no clear take of "hop": that one is only a caption.)
			assert_true(_takes.has(take) or take == "trixie/zero_hop", "%s has a take" % take)
			if _takes.has(take):
				assert_lt(_seconds(take), float(play.NEXT_RING), take)


func test_it_would_have_caught_the_mayor() -> void:
	var src := FileAccess.get_file_as_string("res://encounters/scenes/mayor_intro.gd")
	var found: Array = []
	for s: Array in _shots(src):
		found.append_array(_lines(src.substr(s[0], int(s[1]) - int(s[0])), src))
	assert_eq(found.size(), MayorIntro.LINES.size(), "all of her welcome is checked: %s" % str(found))
	var homes := _seconds("mayor/say_bring_them_in_and_sunny_acres_finds_them_families")
	assert_gt(0.2 + homes, 3.0, "at 3.0 s, where the next line was, she was still talking")


func test_one_voice_at_a_time() -> void:
	var host: Node3D = add_child_autofree(Node3D.new())
	Bark.narrate(host, &"mayor", "Isn't she a beauty?")
	var one := host.get_child(0) as AudioStreamPlayer
	Bark.pop(host, "Tea, dear?", 2.0, &"mayor")
	assert_null(host.get_node_or_null(^"BarkVoice"), "mid-line, her bark is only a bubble")
	Bark.narrate(host, &"mayor", "Tea, dear?")
	assert_true(one.is_queued_for_deletion(), "the next line cuts off the last")
	Bark.stop_narrating()
	Bark.pop(host, "Tea, dear?", 2.0, &"mayor")
	var bark := host.get_node_or_null(^"BarkVoice")
	assert_not_null(bark)
	Bark.narrate(host, &"mayor", "Isn't she a beauty?")
	assert_true(bark.is_queued_for_deletion(), "a scene's line stops her bark")
	Bark.stop_narrating()
