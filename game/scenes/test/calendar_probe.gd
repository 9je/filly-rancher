extends SceneTree
## THE CALENDAR (owner 2026-12-24: "we reached like day 10 and things stopped really happening"). Days 1 to 22,
## dawn, day, dusk and night, lived through on the real ranch by one kind of player. Each hour the player is
## stood near every story's place, and the story's own clock says whether it stands there. What the player then
## does is written into the save the way the story writes it: the games are not played and the films are skipped.
##   -- --who=sends|some|keeps|ignores [--route=sit|out] [--sleep=never|dusk] [--days=22]
##   CAL D08 night  OFFER .. | DID .. | CARD ..     what stood there, what was done, what the card said last
##   CAL D08 WAITS <story>: <on what>               begun or due, and not to be had that day
##   CAL D08 EMPTY                                  nothing of the story all day
##   CAL D08 STUCK <story>                          its own clock says yes, and nothing stands there
##   CALENDAR_DONE
## The townsfolk are there headless too as long as BootIntent.bot is on (that is what makes the ranch tick).
## Not seen here: wild ponies' own games, the small happenings, anything about how it looks.

const DAY_S := 1200.0
const HOURS: Array = [["dawn", 40.0], ["day", 300.0], ["dusk", 700.0], ["night", 860.0]]
## Won two a day, near enough the order the valley hands them out.
const WINS: Array[StringName] = [&"carrottop", &"lyra", &"berrypunch", &"fluttershy", &"trixie", &"minuette", &"octavia", &"applejack",
	&"derpyhooves", &"bonbon", &"pinkiepie", &"caramel", &"rarity", &"braeburn", &"maudpie", &"cheerilee", &"rainbowdash", &"twilight",
	&"milkyway", &"redheart", &"drwhooves", &"vinylscratch", &"nightlight", &"cloudchaser", &"flitter", &"spitfire", &"soarin", &"aloeblossom",
	&"lotusblossom", &"cocopommel", &"pokeypierce", &"limestonepie", &"shiningarmor", &"applebloom", &"sweetiebelle"]
## Who `some` sends, and on which day (from 0): two whose stories are not over, on purpose.
const SOME := {&"carrottop": 0, &"lyra": 1, &"berrypunch": 3, &"trixie": 6, &"minuette": 8, &"octavia": 10, &"caramel": 12}
## `ignores` sends these, and the rest stay in the pens. Derpy goes with her round half done.
const LATE := {&"carrottop": 0, &"lyra": 2, &"derpyhooves": 7, &"berrypunch": 8, &"minuette": 10, &"bonbon": 11}

var who := "sends"
var route := "sit"
var sleep := "never"
var days := 22
var ranch: Node
var player: CharacterBody3D
var story: Object
const Cal := preload("res://systems/story_calendar.gd")
const Turns := preload("res://world/kept_turns.gd")
var world: Object
var day := 0
var phase := 0
var _tales: Array[Dictionary] = []
var _done_n := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--who="):
			who = v
		elif a.begins_with("--route="):
			route = v
		elif a.begins_with("--sleep="):
			sleep = v
		elif a.begins_with("--days="):
			days = int(v)
	_run.call_deferred()


func _v(k: String, d: Variant = 0) -> Variant:
	return story.call("get_var", k, d)


func _put(k: String, v: Variant) -> void:
	story.call("set_var", k, v)


func _has(k: String) -> bool:
	return bool(story.call("has_flag", k))


func _flag(fs: Array) -> void:
	for f: String in fs:
		story.call("set_flag", f)


func _tale(id: String) -> Object:
	return ranch.call(id)


# --- the ponies --------------------------------------------------------------------------------------------

func _pens() -> Array:
	return (ranch.call("_plot_slots") as Array).map(func(s: Node) -> Object: return s.call("get_built")).filter(func(p: Object) -> bool: return p != null)


func _win(id: StringName) -> void:
	for p: Node in _pens():
		if bool(p.call("is_full")):
			continue
		var inst := PonyInstance.create(id)
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		p.call("add_pony", inst)
		_flag(["cine_%s" % id])
		return
	print("CAL no room for %s" % id)


func _owned() -> Array:
	var out: Array = []
	for p: Node in _pens():
		for i: PonyInstance in p.call("ponies"):
			out.append(StringName(i.data_id))
	return out


func _send(id: StringName) -> bool:
	for p: Node in _pens():
		for i: PonyInstance in p.call("ponies"):
			if StringName(i.data_id) == id:
				var r: Dictionary = ranch.call("deliver_pony", i.uid)
				if not bool(r.get("ok", false)):
					print("CAL could not send %s" % id)
				return bool(r.get("ok", false))
	return false


func _sends_today() -> Array:
	if who == "sends":
		return _owned()
	var plan: Dictionary = SOME if who == "some" else LATE if who == "ignores" else {}
	return _owned().filter(func(id: StringName) -> bool: return plan.has(id) and int(plan[id]) <= day)


# --- time ------------------------------------------------------------------------------------------------------

func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


## Until nothing plays; films are skipped.
func _quiet(most := 14.0) -> void:
	var calm := 0
	var t := 0.0
	while calm < 12 and t < most:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
			calm = 0
		else:
			calm += 1
		await physics_frame
		t += 1.0 / 60.0


## Nopony stands for days next to a pony who wants to play (until 2026-12-25 this one did, and every scene waited).
func _walk_off() -> void:
	for at: Vector2 in [Vector2(-60, -4), Vector2(-84, 24), Vector2(-70, -28), Vector2(-52, 30)]:
		await _wait(0.1)
		if not bool(ranch.call("at_a_game")):
			return
		_stand(at, 0.0)


func _round(n := 2) -> void:
	# (The twenty seconds of nothing after a thing, ranch.gd _mind_the_pace: gone by.)
	ranch.set("_room", 0.0)
	for k in n:
		for id: StringName in ranch.get("STORY_TURNS"):
			ranch.call("_story_turn", id)
		for i in 5:
			await physics_frame


func _stand(at: Vector2, off: float) -> void:
	# From the middle of the valley's side, never on top of the place: films begin when you come near.
	var dir := (Vector2(-20, 0) - at).normalized()
	var p := at + dir * off
	ranch.call("_place_player", (ranch.call("_ground_point", Vector3(p.x, 0, p.y)) as Vector3) + Vector3(0, 0.1, 0), 0.0)
	player.velocity = Vector3.ZERO


# --- the stories --------------------------------------------------------------------------------------------------

## open: its own clock says it may be had at this hour. there: it stands. do: a player who does it, one sitting.
func _add(id: String, at: Callable, open: Callable, there: Callable, does: Callable, waits: Callable, off := 24.0) -> void:
	_tales.append({"id": id, "at": at, "open": open, "there": there, "do": does, "waits": waits, "off": off, "ever": -1, "today": false})


func _kept(id: String, key: String, tale: Callable, at: Callable, her: StringName, of: int, extra: Array, needs: Callable) -> void:
	_add(id, at, func() -> bool: return bool((tale.call() as Object).call("_due" if (tale.call() as Object).has_method("_due") else "due")),
		func() -> bool: return int((tale.call() as Object).get("state")) == 1,
		func() -> String:
			_put(key + "_n", int(_v(key + "_n")) + 1)
			_put(key + "_day", day)
			if int(_v(key + "_n")) >= of:
				_flag(extra)
			return "%d/%d" % [_v(key + "_n"), of],
		func() -> String:
			if int(_v(key + "_n")) >= of:
				return ""
			if (ranch.call("_delivered_named_ids") as Array).has(String(her)):
				return "%s, who was sent (%d/%d)" % [her, _v(key + "_n"), of] if int(_v(key + "_n")) > 0 else ""
			if not _owned().has(her):
				return ""
			var why: String = needs.call()
			if str(_v("reveal_route", "")) == "steward":
				why = "never on the Steward's route"
			return why if why != "" else "its turn")


func _table() -> void:
	var cab := func() -> Object: return _tale("vanishing_cabinet")
	_add("cabinet", func() -> Vector2: return cab.call().get("SITE"), func() -> bool: return cab.call().call("_open") and not _has("cab_broken") and (int(_v("cab_day", -1)) < day and int(_v("cab_items")) < 3 or bool(cab.call().call("finale_due"))),
		func() -> bool: return int(cab.call().get("state")) != 0,
		func() -> String:
			if bool(cab.call().call("finale_due")):
				_flag(["cab_broken"])
				return "broken"
			_flag(["cab_intro"])
			_put("cab_items", int(_v("cab_items")) + 1)
			_put("cab_day", day)
			return "item %d" % _v("cab_items"),
		func() -> String: return "" if _has("cab_broken") or day < 2 else "a kick, by yourself: nopony is there" if bool(cab.call().call("sent_off")) else "dusk" if int(_v("cab_items")) > 0 else "tomorrow")
	var str_ := func() -> Object: return _tale("strays")
	_add("strays", func() -> Vector2: return str_.call().get("CAMP"), func() -> bool: return str_.call().call("_open") and not _has("stray_down"),
		func() -> bool: return int(str_.call().get("state")) != 0,
		func() -> String:
			if who == "ignores" and not _has("stray_met"):
				_flag(["stray_met"])
				return "met"
			_flag(["stray_met", "stray_told", "stray_down"])
			_put("stray_day", day)
			return "house down", func() -> String: return "" if _has("stray_down") else "you, by day")
	var rec := func() -> Object: return _tale("recital")
	_add("recital", func() -> Vector2: return rec.call().get("STAGE"), func() -> bool: return rec.call().call("_open") and not _has("rec_done") and (rec.call().call("known") or rec.call().call("_begun")),
		func() -> bool: return int(rec.call().get("state")) != 0,
		func() -> String:
			if who == "ignores" and not _has("rec_met"):
				_flag(["rec_met"])
				_put("rec_pages", 3)
				return "two pages"
			_flag(["rec_met", "rec_done"])
			_put("rec_pages", 15)
			_put("rec_hens", 7)
			return "done", func() -> String: return "" if _has("rec_done") or day < 3 else "meeting Octavia at the lake" if not rec.call().call("known") else "you")
	var mail := func() -> Object: return _tale("mail_round")
	_add("mail", func() -> Vector2: var h: Vector3 = mail.call().call("here"); return Vector2(h.x, h.z), func() -> bool: return mail.call().call("_open") and not _has("mail_done"),
		func() -> bool: return int(mail.call().get("state")) != 0,
		func() -> String:
			if who == "ignores" and not _has("mail_met"):
				_flag(["mail_met"])
				return "met"
			_flag(["mail_met", "mail_flown", "mail_dent", "mail_done"])
			_put("mail_posted", 3)
			return "done", func() -> String: return "" if _has("mail_done") or day < 4 else "you")
	var burp := func() -> Object: return _tale("spike_hoard")
	_add("hiccups", func() -> Vector2: var h: Vector3 = burp.call().call("here"); return Vector2(h.x, h.z), func() -> bool: return burp.call().call("_open") and not _has("burp_done"),
		func() -> bool: return int(burp.call().get("state")) != 0,
		func() -> String:
			_flag(["burp_met", "burp_caught", "burp_done"])
			_put("burp_day", day)
			return "done", func() -> String: return "" if _has("burp_done") or day < 5 else "you")
	var run := func() -> Object: return _tale("rainbow_run")
	_add("rainbow", func() -> Vector2: return run.call().get("MID"), func() -> bool: return run.call().call("_open") and not _has("dash_done"),
		func() -> bool: return int(run.call().get("state")) != 0,
		func() -> String:
			if who == "ignores" and not _has("dash_met"):
				_flag(["dash_met"])
				return "met"
			_flag(["dash_met", "dash_raced", "dash_done"])
			return "done", func() -> String: return "" if _has("dash_done") or day < 6 else "you")
	_add("late cart", func() -> Vector2: return Vector2(-77, -2), func() -> bool: return phase == 3 and day >= 1 and not _has("color_jar") and not _has("gray_whole"),
		func() -> bool: return (_tale("late_cart") as Object).get("_root") != null if "_root" in _tale("late_cart") else true,
		func() -> String: _flag(["color_jar", "gray_whole"]); return "jar", func() -> String: return "" if _has("color_jar") or day < 1 else "a night awake")
	# The places.
	var steps := {}
	var place := func(id: String, from: int, of: int, mark: Array, open: Callable, needs: Callable) -> void:
		steps[id] = 0
		_add(id, func() -> Vector2: return Vector2.INF, func() -> bool: return phase == 1 and not _has(mark[0]) and day >= from and open.call(), func() -> bool: return true,
			func() -> String:
				steps[id] += 1
				if steps[id] >= of:
					_flag(mark)
				return "%d/%d" % [steps[id], of],
			func() -> String: return "" if _has(mark[0]) or day < from else str(needs.call()))
	place.call("beach", 2, 6, ["beach_done", "beach_met", "beach_open", "beach_hers", "beach_laid"], func() -> bool: return Cal.is_open(story, &"tide_beach"), func() -> String: return "you")
	place.call("gorge", 5, 1, ["gorge_done", "gorge_met", "gorge_seen"], func() -> bool: return ranch.call("ghastly_gorge") != null and Cal.is_open(story, &"ghastly_gorge"), func() -> String: return "you")
	place.call("everfree", 1, 1, ["wood_found", "wood_met"], func() -> bool: return bool((ranch.call("deep_everfree") as Object).get("story").call("is_open")), func() -> String: return "the strays' house")
	place.call("appleloosa", 3, 2, ["apple_done", "apple_ticket", "apple_met", "apple_duel", "apple_tags", "apple_hers"], func() -> bool: return bool((ranch.call("appleloosa") as Object).call("is_open")), func() -> String: return "you")
	place.call("caves", 4, 2, ["caves_found", "caves_met"], func() -> bool: return bool((ranch.call("crystal_caves") as Object).get("story").call("due")) or _has("caves_met"),
		func() -> String: return "another lead to be over: %s" % ranch.call("_story_lead_kind") if ranch.call("_story_lead") != null else "a day without the Everfree")
	place.call("cloudsdale", 4, 1, ["cloud_done", "cloud_met", "cloud_hers"], func() -> bool: return bool((ranch.call("cloudsdale") as Object).call("is_open")), func() -> String: return "Dash's practice")
	# From Day 12 on (2026-12-24).
	var bear := func() -> Object: return _tale("ursa_night")
	_add("the Ursa", func() -> Vector2: return bear.call().get("STAGE"), func() -> bool:
			return Cal.is_open(story, &"ursa_night") and (phase == 2 and not _has("ursa_boast") or phase == 3 and _has("ursa_boast") and not _has("ursa_done")),
		func() -> bool: return int(bear.call().get("state")) != 0,
		func() -> String:
			if phase == 2:
				_flag(["ursa_boast"])
				return "the boast"
			_flag(["ursa_done", "ursa_seen"])
			return "asleep", func() -> String: return "" if _has("ursa_done") or not Cal.is_open(story, &"ursa_night") else "an evening, and the night")
	for l: Array in [["the doll", "want_it", ["lz_met", "lz_done"]], ["see-saw", "see_saw", ["saw_met", "saw_done"]], ["Pinkies", "pinkie_day", ["pk_met", "pk_done"]], ["cider", "cider_race", ["cider_met", "cider_done"]], ["swarm", "swarm_day", ["swarm_met", "swarm_done"]], ["hurricane", "hurricane", ["wind_met", "wind_done"]], ["rainboom", "rainboom_day", ["boom_met", "boom_done", "boom_drunk"]], ["the duel", "magic_duel", ["duel_met", "duel_done"]]]:
		var tale := func() -> Object: return _tale(l[1])
		_add(l[0], func() -> Vector2: var h: Vector3 = tale.call().call("here"); return Vector2(h.x, h.z), func() -> bool:
				return Cal.is_open(story, l[1]) and not _has(l[2][1]) and bool(tale.call().call("_open")) and not (l[1] == "see_saw" and bool(tale.call().call("sent_off"))),
			func() -> bool: return int(tale.call().get("state")) != 0,
			func() -> String:
				_flag(l[2])
				# (Written into the save, not played: what its own end does, or its cast stands there for good and is missing elsewhere.)
				if tale.call().has_method("_send_home"):
					tale.call().call("_send_home")
				return "done",
			func() -> String: return "" if _has(l[2][1]) or not Cal.is_open(story, l[1]) else "you, by day")
	_add("gala", func() -> Vector2: return Vector2.INF, func() -> bool: return phase == 2 and Cal.is_open(story, &"canterlot") and not _has("gala_done"), func() -> bool: return true,
		func() -> String: _flag(["gala_met", "gala_hall", "gala_ball", "gala_done"]); return "home again", func() -> String: return "" if _has("gala_done") or not Cal.is_open(story, &"canterlot") else "dusk")
	# (The balloon stands there by itself when it is its evening: vegas_story.gd tick.)
	_add("las pegasus", func() -> Vector2: return Vector2.INF, func() -> bool: return Cal.is_open(story, &"las_pegasus") and not _has("vegas_done") and (ranch.call("las_pegasus") as Object).get("story").call("lead") != null, func() -> bool: return true,
		func() -> String: _flag(["vegas_met", "vegas_flitter", "vegas_out", "vegas_box", "vegas_done"]); return "home again", func() -> String: return "" if _has("vegas_done") or not Cal.is_open(story, &"las_pegasus") else "the balloon")
	# Ponies you keep.
	var barn := func() -> Vector2: var b := (ranch.get_node(^"Buildings/Barn") as Node3D).global_position; return Vector2(b.x, b.z)
	_add("sick barn", barn, func() -> bool: return _owned().has(&"fluttershy") and _has("sick_open") and phase < 2 and int(_v("sick_n")) < 3 and day > int(_v("sick_day", -1)),
		func() -> bool: return (_tale("sick_barn") as Object).get("her") != null,
		func() -> String:
			_flag(["sick_met"])
			_put("sick_n", int(_v("sick_n")) + 1)
			_put("sick_day", day)
			if int(_v("sick_n")) >= 3:
				_flag(["sick_done"])
				_put("gray_day", day)
			return "%d/3" % _v("sick_n"),
		func() -> String: return "" if int(_v("sick_n")) >= 3 or not _owned().has(&"fluttershy") else "the Everfree" if not _has("wood_found") else "its turn")
	_kept("Trixie's show", "show", func() -> Object: return _tale("trixie_show"), func() -> Vector2: return cab.call().get("SITE"), &"trixie", 3, ["show_done"], func() -> String: return "" if _has("cab_broken") else "the cabinet")
	_kept("dead letters", "dead", func() -> Object: return _tale("dead_letters"), func() -> Vector2: return _tale("dead_letters").get("HOME"), &"derpyhooves", 3, ["dead_done", "dead_note"], func() -> String: return "" if _has("mail_done") else "her round")
	_kept("twitchy tail", "tail", func() -> Object: return _tale("twitchy_tail"), func() -> Vector2: return _tale("twitchy_tail").get("LAWN"), &"pinkiepie", 3, ["tail_done"], func() -> String: return "" if _has("cine_fluttershy") else "meeting Fluttershy")
	_kept("sour note", "tune", func() -> Object: return _tale("sour_note"), func() -> Vector2: return Vector2(-73.0, 15.5), &"octavia", 3, ["tune_done"], func() -> String: return "" if _has("rec_done") else "the recital")
	var kept: Array = [["Applejack's rope", "aj", &"applejack"], ["Rarity's needle", "thread", &"rarity"], ["Maud's set", "set", &"maudpie"], ["Twilight's ink", "ink", &"twilight"], ["Dash's kite", "kite", &"rainbowdash"]]
	for i in kept.size():
		var tale := func() -> Object: return (ranch.call("kept_stories") as Array)[i]
		_kept(kept[i][0], kept[i][1], tale, func() -> Vector2: return tale.call().call("place"), kept[i][2], int((tale.call() as Object).get("days")), [], func() -> String: return "")


# --- the way in, and after ------------------------------------------------------------------------------------------

func _fs() -> Node3D:
	return ranch.call("first_sight")


## What of the reveal and the two routes is there at this hour, and done. [offers, dids]
func _after_all() -> Array:
	var offers: Array[String] = []
	var dids: Array[String] = []
	var fs := _fs()
	if not bool(fs.call("done")):
		_stand(Vector2(-66, 14), 0.0)
		await _round(2)
		await _quiet(20.0)
		if int(fs.get("step")) == 1:
			offers.append("the way in (%s)%s" % [fs.get("way"), "" if fs.call("lead") != null else " NO TRAIL"])
			if who != "ignores" or _done_n > 0 or day >= 9:
				fs.call("_done", route.replace("sit", "steward").replace("out", "heist"))
				_put("her_jar", String(fs.get("who")))
				fs.call("_shine", false)
				if fs.get("mode") != null:
					fs.get("mode").call("outside", false)
				fs.set("step", 6)
				dids.append("the first sight, and %s" % ("sat down" if route == "sit" else "walked out"))
			_done_n += 1
		return [offers, dids]
	match str(_v("reveal_route", "")):
		"steward":
			await _steward(offers, dids)
		"heist":
			await _heist(offers, dids)
	return [offers, dids]


func _steward(offers: Array[String], dids: Array[String]) -> void:
	var gold := ranch.call("gold_ranch") as Node3D
	if phase == 1 and gold.get("_bucket") != null:
		var has: Array = gold.call("has")
		offers.append("gold paint, %d of 8, next %d" % [has.size(), gold.call("price_after", has.size())])
		var bits := int(ranch.call("_current_bits"))
		var cost := int(gold.call("price_after", has.size()))
		_flag(["gold_seen"])
		for id: String in (gold.get("THINGS") as Dictionary):
			if bits >= cost and bool(gold.call("open_now", id, has)):
				(ranch.get("_economy") as Object).call("spend", cost)
				_put("gold_has", has + [id])
				dids.append("gilded %s" % id)
				break
	await _easel(offers, dids)
	var tag := ranch.call("tumble_tag") as Node3D
	_stand(Vector2(-70, -28), 0.0)
	await _round(2)
	if int(tag.get("state")) == 1:
		offers.append("Tumble's tag")
		if who != "ignores":
			tag.call("_go")
			var t := 0.0
			while not _has("tumble_gone") and t < 60.0:
				await physics_frame
				t += 1.0 / 60.0
			dids.append("Tumble went up (%.0f s)" % t if _has("tumble_gone") else "TUMBLE NEVER GOT THERE")
	elif int(tag.get("state")) == 3:
		# (An hour here is a few seconds long; she walks for twenty.)
		var t := 0.0
		while not _has("tumble_gone") and t < 60.0:
			await physics_frame
			t += 1.0 / 60.0
		offers.append("Tumble on her way, by herself")
		dids.append("Tumble went up, and it was seen" if _has("tumble_gone") else "TUMBLE NEVER GOT THERE")
	var run := ranch.call("runaway") as Node3D
	if int(run.get("state")) in [1, 2, 3]:
		offers.append("a runaway: %s" % run.get("id"))
		if who == "sends":
			var id: StringName = run.get("id")
			await run.call("_send")
			dids.append("sent %s up" % id)
	var last := ranch.call("last_one") as Node3D
	if int(last.get("state")) == 1:
		offers.append("Spike on the step")
		_put("last_spike", day)
		_put("gray_sent", int(_v("gray_sent")) + 14)
		last.call("_home_again")
		dids.append("Spike went")
	elif int(last.get("state")) == 4:
		offers.append("the door is open for you: THE END")


## The Mayor's Improvements: one a day, the first that will go.
func _easel(offers: Array[String], dids: Array[String]) -> void:
	var imp := ranch.call("improvements") as Node3D
	if phase == 3:
		return
	var at: Vector3 = imp.get("AT")
	_stand(Vector2(at.x, at.z), 3.0)
	await _round(2)
	if imp.get("_easel") == null:
		if bool(imp.call("on")) and int(imp.call("how_many")) < 6 and int(imp.call("num", "imp_from", -1)) >= 0 and day > int(imp.call("num", "imp_from", -1)):
			offers.append("STUCK the easel: due, and not there")
		return
	if not bool(imp.call("today")):
		return
	var can: Array = (imp.get("JOBS") as Array).filter(func(id: StringName) -> bool: return not bool(imp.call("did", id)) and not bool(imp.call("wet", id)))
	if can.is_empty():
		offers.append("the easel, wet paint on all that is left")
		return
	offers.append("the easel, %d of 6 done" % imp.call("how_many"))
	if who == "ignores" or (who == "some" and day % 2 == 1):
		return
	var id: StringName = can[0]
	_flag(["imp_%s" % id])
	_put(String(imp.get("LAST")), day)
	_put("gray_sent", int(_v("gray_sent")) + 1)
	(ranch.get("_economy") as Object).call("grant", int(imp.get("PAY")))
	dids.append("improved: %s" % id)


func _heist(offers: Array[String], dids: Array[String]) -> void:
	var h := ranch.call("heist_board") as Node3D
	await _round(1)
	if not bool(h.get("up")):
		return
	if not _has("heist_seen"):
		offers.append("hammering in the barn")
		if who != "ignores" or phase == 1:
			_flag(["heist_seen", "heist_jar"])
			dids.append("the board")
		return
	await _round(1)
	var homes := h.get("homes") as Node3D
	if homes != null and bool(homes.call("calling")):
		offers.append("a house to raise")
		var built: Array = (_v("homes_up", []) as Array).duplicate()
		built.append((homes.call("pairs", _v("heist_out", [])) as Array)[built.size()])
		_put(String(homes.get("UP_VAR")), built)
		_put(String(homes.get("DAY_VAR")), day)
		homes.call("_strike")
		dids.append("raised house %d" % built.size())
	var tea := h.get("tea") as Node3D
	if bool(tea.call("calling")):
		offers.append("the Mayor's tea")
		tea.call("_strike")
		tea.set("state", 0)
		_flag(["heist_tea"])
		dids.append("tea")
	for id: String in ["key", "hole", "lantern", "cake", "cello", "cloud"]:
		var job := h.get(id + "_job") as Node3D
		if not bool(job.call("due", phase)) or bool(h.call("rests")):
			continue
		var at: Vector3 = job.call("spot")
		if at == Vector3.INF:
			offers.append("STUCK job %s: it has no place" % id)
			continue
		_stand(Vector2(at.x, at.z), 20.0)
		await _round(2)
		offers.append("job: %s%s" % [id, "" if int(job.get("state")) != 0 else " STUCK (does not come up)"])
		if int(job.get("state")) == 0:
			print("CAL D%02d WHY %s: free=%s mid=%s far=%.0f due=%s board=%s" % [day + 1, id, ranch.call("scene_free"), ranch.call("mid_story"),
				Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length(), job.call("due", int(h.get("_phase"))), h.get("_phase")])
			_why_not()
		if int(job.get("state")) != 0 and not dids.any(func(d: String) -> bool: return d.begins_with("job")) and (who != "ignores" or day % 2 == 0):
			job.call("strike") if job.has_method("strike") else null
			h.call("finish", StringName(id))
			dids.append("job %s" % id)
	if bool(h.call("tonight")):
		var second := str(h.call("wants")) == "last"
		offers.append("the last night" if second else "the big night")
		if second:
			_flag(["heist_end"])
			_put("heist_end_day", day)
			dids.append("the machine is dead: THE END")
		else:
			_flag(["heist_night"])
			_put("heist_night_day", day)
			_put("heist_tries", int(_v("heist_tries")) + 1)
			# `ignores` is the player who brings nopony out.
			_put("heist_out", [] if who == "ignores" else ["milkyway", "redheart", "drwhooves"])
			dids.append("the big night, %s" % ("nopony saved" if who == "ignores" else "three saved"))
	if _has("heist_end") and phase == 0:
		var home: Variant = ranch.call("open_house")
		if home != null:
			_stand(Vector2(-77, -10), 0.0)
			await _round(2)
			if int((home as Object).get("state")) != 0:
				offers.append("one came by, at the mailbox")


## What keeps every scene waiting (ranch.gd scene_free).
func _why_not() -> void:
	var why := {"sleeping": ranch.get("_sleeping"), "game": ranch.call("at_a_game"), "palace": ranch.get("_in_palace"), "factory": ranch.call("in_factory"),
		"menu": not bool(ranch.call("_no_other_menu_open")), "talking": (ranch.get("people") as Node).call("is_talking"), "clouds": ranch.call("in_the_clouds"),
		"beach": ranch.call("on_the_beach"), "gala": ranch.call("at_the_gala"), "mid": ranch.call("mid_story")}
	for k: String in ["_deep", "_apple", "_caves"]:
		why[k] = ranch.get(k) != null and bool((ranch.get(k) as Object).get("inside"))
	print("CAL WHY ", why.keys().filter(func(k: String) -> bool: return bool(why[k])))
	for o: Node3D in (ranch.get("hunt").get("encounters") as Object).call("live_others", null):
		print("CAL WHY game of %s, %.0f m, %s" % [o.name, player.global_position.distance_to(o.global_position), o.get_path()])


func _route_waits() -> Array[String]:
	var out: Array[String] = []
	var fs := _fs()
	if not bool(fs.call("done")):
		var k: String = fs.call("kind")
		if day >= 4:
			out.append("the first sight: %s" % ("a night awake" if k in ["followed", "broke_in"] else "the day" if k == "invited" else "Day 6 with somepony sent, eight sent, or four things found out"))
		return out
	match str(_v("reveal_route", "")):
		"steward":
			var sent := int(_v("gray_sent"))
			if int(_v("last_spike", -1)) < 0:
				if sent < 8:
					out.append("Spike: eight sent (now %d)" % sent)
				elif not _owned().is_empty():
					out.append("Spike: nopony left with a name (%d still there)" % _owned().size())
				elif not _has("tumble_gone"):
					out.append("Spike: Tumble")
			if not _has("tumble_gone"):
				out.append("Tumble's tag: %s" % ("six sent (now %d)" % sent if sent < 6 else "a morning"))
			if sent >= 3 and _owned().is_empty():
				out.append("a runaway: a pony with a name in a pen")
		"heist":
			var h := ranch.call("heist_board") as Node3D
			if not _has("heist_night"):
				out.append("the big night: %s" % ("three jobs (now %d)" % h.call("jobs_done") if int(h.call("jobs_done")) < 3 else "a night awake"))
				if not _has("rec_done") and not bool(h.call("sent", &"octavia")) and _has("heist_cake"):
					out.append("job cello: the recital")
			elif not _has("heist_tea"):
				out.append("the tea: a morning")
			elif not _has("heist_end"):
				out.append("the last night: a night awake")
	return out


# --- a day --------------------------------------------------------------------------------------------------------------

func _card() -> String:
	return String((ranch.call("current_objective") as Dictionary).get("words", "-"))


func _day() -> void:
	var any := false
	var left := 1 if who == "ignores" else 4
	for t in _tales:
		t.today = false
	for h in HOURS.size():
		if h == 3 and sleep == "dusk":
			# To bed at dusk, the way the door does it. Somepony may want you up.
			var caller: StringName = ranch.call("night_caller")
			if caller == &"":
				ranch.call("sleep_till_dawn")
				break
			await ranch.call("_sleep_with_fade")
			print("CAL D%02d WOKEN by %s, phase %d" % [day + 1, caller, int(world.call("phase"))])
		phase = h
		var had := _owned()
		world.call("set_elapsed", day * DAY_S + float(HOURS[h][1]))
		_stand(Vector2(-66, 14), 0.0)
		await _walk_off()
		await _round(1)
		await _quiet()
		var gone := had.filter(func(id: StringName) -> bool: return not _owned().has(id))
		if not gone.is_empty():
			print("CAL D%02d TAKEN %s for the color (still to be seen going: %d)" % [day + 1, ", ".join(gone), (_v("led_out", []) as Array).size()])
		var offers: Array[String] = []
		var dids: Array[String] = []
		if h == 0 and day >= 3 and not _has("preview_end") and bool(ranch.call("_cart_has_her")):
			# (No films without a screen: ranch.gd _maybe_end_preview.)
			_flag(["preview_end"])
			offers.append("the cart behind Sunny Acres")
		var barn := ranch.call("heist_board") as Node3D
		if str(barn.call("wants")) == "slips":
			var said := _card()
			player.global_position = barn.call("_b", barn.get("STAND"))
			await _wait(0.5)
			await _quiet(4.0)
			offers.append("the sheet in the barn%s (card: %s)" % ["" if _has("sheet_slipped") else " STUCK", said])
			_stand(Vector2(-66, 14), 0.0)
		if h == 1:
			for i in 2:
				if day * 2 + i < WINS.size():
					_win(WINS[day * 2 + i])
			await _wait(0.1)
		# The way in and what comes after it first: it is what the card would say.
		var more: Array = await _after_all()
		offers.append_array(more[0])
		dids.append_array(more[1])
		for t in _tales:
			if not bool((t.open as Callable).call()):
				continue
			var at: Vector2 = (t.at as Callable).call()
			if at != Vector2.INF:
				_stand(at, t.off)
				await _round(3)
				await _wait(0.4)
				await _round(1)
				# (Some lay their ground a thing at a time, read on another thread: nobody walks up to one in half a second.)
				for k in 40:
					if bool((t.there as Callable).call()):
						break
					await _wait(0.1)
					await _round(1)
				if not bool((t.there as Callable).call()):
					print("CAL D%02d STUCK %s (%s): open, and nothing stands there; free=%s mid=%s lead=%s" % [day + 1, t.id, HOURS[h][0], ranch.call("scene_free"), ranch.call("mid_story"), ranch.call("_story_lead_kind")])
					# (Who of this story's is somewhere else, and where.)
					if t.id == "cider":
						var her: StringName = ranch.call("cider_race").call("partner")
						for n: Node in get_nodes_in_group(StageActor.THE_ONE) + get_nodes_in_group(&"pony_body"):
							var id := StringName(n.get("id")) if n is StageActor else StringName(n.call("get_data").id) if n is Pony and n.call("get_data") != null else &""
							if id == her:
								print("CAL HAS_HER %s at_game=%s seen=%s state=%s cast=%s" % [n.get_path(), StageActor.at_her_game(n), (n as Node3D).is_visible_in_tree(), ranch.call("cider_race").get("state"), StageActor.at_hand(her)])
					continue
			offers.append(t.id)
			t.today = true
			var wants: bool = who != "ignores" or (hash(t.id) + day) % 3 == 0
			if left > 0 and wants:
				left -= 1
				dids.append("%s %s" % [t.id, (t.do as Callable).call()])
			_stand(Vector2(40, 30), 0.0)
			await _round(1)
			await _quiet(4.0)
		if h == 1:
			for id: StringName in _sends_today():
				if _send(id):
					dids.append("sent %s" % id)
			await _wait(0.3)
		_stand(Vector2(-66, 14), 0.0)
		await _walk_off()
		await _round(1)
		await _quiet()
		any = any or not offers.is_empty()
		ranch.set("_room", 0.0)
		if not bool(ranch.call("scene_free")):
			print("CAL D%02d %s HELD: no scene can begin" % [day + 1, HOURS[h][0]])
			_why_not()
		print("CAL D%02d %-5s OFFER %s | DID %s | CARD %s" % [day + 1, HOURS[h][0], ", ".join(offers) if not offers.is_empty() else "nothing", ", ".join(dids) if not dids.is_empty() else "-", _card()])
	for t in _tales:
		var why: String = (t.waits as Callable).call()
		if why != "" and not t.today:
			print("CAL D%02d WAITS %s: %s" % [day + 1, t.id, why])
	for w in _route_waits():
		print("CAL D%02d WAITS %s" % [day + 1, w])
	var news: Array = Cal.ORDER.filter(func(s: Dictionary) -> bool: return int(_v(Cal.key(s.id), -1)) == day).map(func(s: Dictionary) -> String: return String(s.id))
	for k: String in Turns.MORNING + Turns.EVENING:
		if int(_v(k + "_n")) == 1 and int(_v(k + "_day", -1)) == day:
			news.append("kept " + k)
	print("CAL D%02d NEW %d: %s%s" % [day + 1, news.size(), ", ".join(news), "  TOO MANY" if news.size() > 2 else ""])
	if not any:
		print("CAL D%02d EMPTY" % (day + 1))
	print("CAL D%02d END sent=%d owned=%d bits=%d route=%s gray=%d" % [day + 1, (ranch.call("_delivered_named_ids") as Array).size(), _owned().size(), ranch.call("_current_bits"), _v("reveal_route", "-"), _v("gray_sent")])


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	story = ranch.call("get_story")
	world = ranch.get("_world")
	_flag(["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "first_bloomed_delivery", "tumble_joined"])
	(ranch.get("people") as Node).call("populate")
	for s: Node in ranch.call("_plot_slots"):
		s.call("set_overgrown", false) if s.has_method("set_overgrown") else null
		s.call("build", load("res://data/plots/pen_grand.tres"))
	print("CAL who=%s route=%s sleep=%s pens=%d townsfolk=%d" % [who, route, sleep, _pens().size(), (ranch.get("people").get("npcs") as Dictionary).size()])
	_table()
	for d in days:
		day = d
		# The gates, about when a player has the bits.
		# (--gates=shut: never. The hardest case of "can it be done".)
		for g: Array in [[2, "orchard"], [4, "lake"], [7, "night_meadow"]] if not "--gates=shut" in OS.get_cmdline_user_args() else []:
			for fence: Node in ranch.call("get_region_fences"):
				var r: RegionData = fence.call("region")
				if d == int(g[0]) and String(r.id) == g[1]:
					(ranch.get("_game_state") as Object).get("unlocks").append(String(r.permit_id()))
					fence.call("set_open", true)
		await _day()
	print("CALENDAR_DONE")
	quit()
