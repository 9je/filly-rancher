extends RefCounted
## ONE NEW THING A DAY (owner 2026-12-24: "the story unfolds really fast and none of it's clear"). The valley's
## stories and places used to open each on a day of its own, nearly all of them by Day 7. Now they wait for their
## turn here: at most one new one in a morning, a new place never the morning after another, and none at all while
## three lie about unfinished. What has begun is never taken away, in an old save either.
## ranch.gd asks once a round (_calendar) and tells a story whose turn it is not that it is still the day before
## the first (NOT_YET); the stories keep their own rules for the rest.

const NOT_YET := -1
## No new one while this many are open and not finished.
const PLENTY := 3
## Nothing else of the ponies you keep begins on a day that has this many new things (kept_turns.gd).
const NEW_IN_A_DAY := 2

## In order. `day` from 0, the first it may open on; `begun` any flag says it was; `done` it is over;
## `after` a flag it needs; `place` somewhere of its own; `card` who, and where.
const ORDER: Array[Dictionary] = [
	{"id": &"strays", "day": 1, "begun": ["stray_met", "stray_told"], "done": "stray_down", "card": "Fluttershy, by the barn"},
	{"id": &"vanishing_cabinet", "day": 2, "begun": ["cab_intro"], "done": "cab_broken", "card": "Trixie, by your house"},
	{"id": &"want_it", "day": 3, "begun": ["lz_met"], "done": "lz_done", "card": "Twilight, west field"},
	{"id": &"tide_beach", "day": 4, "begun": ["beach_open", "beach_met"], "done": "beach_done", "place": true, "card": "The beach, over the river"},
	{"id": &"recital", "day": 5, "begun": ["rec_met"], "done": "rec_done", "card": "Octavia, by Sunny Acres"},
	{"id": &"las_pegasus", "day": 6, "begun": ["vegas_met"], "done": "vegas_done", "place": true, "card": "A balloon, by your house"},
	{"id": &"see_saw", "day": 7, "begun": ["saw_met"], "done": "saw_done", "card": "Applejack, up a tower"},
	{"id": &"deep_everfree", "day": 8, "begun": ["wood_met"], "done": "wood_found", "after": "stray_down", "place": true, "card": "Angel, to the Everfree"},
	{"id": &"spike_hoard", "day": 9, "begun": ["burp_met", "burp_caught"], "done": "burp_done", "card": "Spike, on the lawn"},
	{"id": &"appleloosa", "day": 10, "begun": ["apple_ticket", "apple_met"], "done": "apple_done", "place": true, "card": "The train, old station"},
	{"id": &"rainbow_run", "day": 11, "begun": ["dash_met"], "done": "dash_done", "card": "Dash, behind your house"},
	{"id": &"crystal_caves", "day": 12, "begun": ["caves_met"], "done": "caves_found", "place": true, "card": "Maud, to the caves"},
	{"id": &"mail_round", "day": 13, "begun": ["mail_met"], "done": "mail_done", "card": "Derpy, on the town road"},
	{"id": &"cloudsdale", "day": 14, "begun": ["cloud_met"], "done": "cloud_done", "after": "dash_done", "place": true, "card": "A cloud, in the west field"},
	{"id": &"ursa_night", "day": 15, "begun": ["ursa_boast"], "done": "ursa_done", "card": "Trixie, on her stage"},
	{"id": &"canterlot", "day": 16, "begun": ["gala_met"], "done": "gala_done", "place": true, "card": "The gala, on the mail road"},
	{"id": &"swarm_day", "day": 17, "begun": ["swarm_met"], "done": "swarm_done", "card": "Pinkie, on the town road"},
	{"id": &"hurricane", "day": 18, "begun": ["wind_met"], "done": "wind_done", "card": "Dash, at the lake"},
	{"id": &"rainboom_day", "day": 19, "begun": ["boom_met"], "done": "boom_done", "after": "dash_done", "card": "Dash, behind your house"},
	{"id": &"pinkie_day", "day": 20, "begun": ["pk_met"], "done": "pk_done", "card": "Pinkie. All of her."},
	{"id": &"cider_race", "day": 21, "begun": ["cider_met"], "done": "cider_done", "card": "Cider, by Sunny Acres"},
]


static func key(id: StringName) -> String:
	return "cal_" + String(id)


static func of(id: StringName) -> Dictionary:
	for s in ORDER:
		if s.id == id:
			return s
	return {}


static func is_done(story: Object, s: Dictionary) -> bool:
	return bool(story.call("has_flag", s.done))


## Its turn has come, or it had begun before there was a calendar.
static func is_open(story: Object, id: StringName) -> bool:
	var s := of(id)
	if s.is_empty() or is_done(story, s) or int(story.call("get_var", key(id), NOT_YET)) != NOT_YET:
		return true
	return (s.begun as Array).any(func(f: String) -> bool: return bool(story.call("has_flag", f)))


## Those open and not over, the oldest first. `gone(id)`: it can not be finished any more (she was sent).
static func unfinished(story: Object, gone: Callable) -> Array[StringName]:
	var out: Array[StringName] = []
	for s in ORDER:
		if is_open(story, s.id) and not is_done(story, s) and not bool(gone.call(s.id)):
			out.append(s.id)
	var since := func(id: StringName) -> int: return int(story.call("get_var", key(id), NOT_YET))
	var place := {}
	for i in out.size():
		place[out[i]] = i
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		return since.call(a) < since.call(b) or since.call(a) == since.call(b) and place[a] < place[b])
	return out


## The day's one, once a day: "" for none. `may(id)`: she can be there at all (you know her).
static func new_day(story: Object, day: int, may: Callable, gone: Callable) -> StringName:
	if int(story.call("get_var", "cal_day", NOT_YET)) == day:
		return &""
	if unfinished(story, gone).size() >= PLENTY:
		story.call("set_var", "cal_day", day)
		return &""
	for s in ORDER:
		if day < int(s.day) or is_open(story, s.id) or not bool(may.call(s.id)):
			continue
		if s.has("after") and not bool(story.call("has_flag", s.after)):
			continue
		if s.has("place") and day - _last_place(story) < 2:
			continue
		story.call("set_var", key(s.id), day)
		if bool(gone.call(s.id)):
			# What is left of it stands there; it is nopony's turn, so the next has the morning.
			continue
		story.call("set_var", "cal_day", day)
		return s.id
	# Nopony yet: whoever you meet later today may still have it.
	return &""


static func _last_place(story: Object) -> int:
	var last := -9
	for s in ORDER:
		if s.has("place"):
			last = maxi(last, int(story.call("get_var", key(s.id), -9)))
	return last


## How many new things this day has had: the morning's one, what a kept pony began, a job of Spike's.
static func new_today(story: Object, day: int, kept: Array) -> int:
	var n := 0
	for s in ORDER:
		n += int(int(story.call("get_var", key(s.id), NOT_YET)) == day)
	for k: String in kept:
		n += int(int(story.call("get_var", k + "_n", 0)) == 1 and int(story.call("get_var", k + "_day", -1)) == day)
	# (The pump by Sunny Acres is nopony's turn, but it is new: world/pump.gd.)
	n += int(int(story.call("get_var", "pump_day", NOT_YET)) == day)
	return n + int(int(story.call("get_var", "heist_job_day", -1)) == day)
