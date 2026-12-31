extends RefCounted
## STRAIGHT THERE, for whoever judges by hand (owner 2026-12-31: "give me a fast way to check: debug jumps and a list"). Only behind
## ./play.sh jump, in a save of its own. A story: its own morning, with what came before it told, and you a few steps from where it
## begins, on foot. A pony's game: she stands before you and it starts as it does in the valley. ui/jump_panel.gd draws the list.

const Cal := preload("res://systems/story_calendar.gd")
const CanonSpotsScript := preload("res://encounters/canon_spots.gd")
const OpenGround := preload("res://world/open_ground.gd")
const DAY_S := 1200.0
## The rest begin by day (none at dawn).
const EVENING: Array[StringName] = [&"ursa_night", &"canterlot"]

var ranch: Node3D


func _init(r: Node3D) -> void:
	ranch = r


static func stories() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in Cal.ORDER:
		out.append(s.id)
	return out


static func games() -> Array[StringName]:
	var out: Array[StringName] = []
	for f in DirAccess.get_files_at("res://char_games"):
		var id := StringName(f.trim_suffix(".remap").trim_suffix(".gdc").trim_suffix(".gd"))
		if not f.ends_with(".uid") and id not in [&"char_game", &"registry", &"tumble_helper", &"kerfuffle"] and not out.has(id):
			out.append(id)
	return out


## Everything on the calendar before `id` is told, `id` is not begun, and it is the morning it may open.
func story(id: StringName) -> bool:
	var s := Cal.of(id)
	if s.is_empty():
		return false
	_clear()
	var tale: Object = ranch.call("get_story")
	var day := int(s.day)
	for o: Dictionary in Cal.ORDER:
		if o.id == id:
			break
		tale.call("set_var", Cal.key(o.id), int(o.day))
		for f: String in o.begun:
			tale.call("set_flag", f)
		tale.call("set_flag", o.done)
	# (And of it, and of what comes after it, nothing is: the recital after the see-saw was long over, and nopony stood there. A story's
	# flags and numbers all begin with the same word, as its first flag does.)
	var from := Cal.ORDER.find(s)
	for o: Dictionary in Cal.ORDER.slice(from):
		tale.get("vars").erase(Cal.key(o.id))
		var word := String(o.done).get_slice("_", 0) + "_"
		for book: String in ["flags", "vars"]:
			for k: String in (tale.get(book) as Dictionary).keys():
				if k.begins_with(word):
					tale.get(book).erase(k)
	if s.has("after"):
		tale.call("set_flag", s.after)
	# (Whoever it is about is somepony you know: ranch.gd _may_begin.)
	for who in [&"fluttershy", &"trixie", &"octavia", &"rainbowdash", &"twilight", &"applejack", &"derpyhooves", &"pinkiepie", &"maudpie"]:
		tale.call("set_flag", CanonSpotsScript.flag(who))
	_gates()
	tale.call("set_var", Cal.key(id), day)
	(ranch.get("_world") as Object).call("set_elapsed", day * DAY_S + (700.0 if id in EVENING else 260.0))
	# (The boast on the stage is only stood up with you in the town.)
	if id == &"ursa_night":
		var st: Vector2 = load("res://world/ursa_night.gd").STAGE
		place(Vector3(st.x, float(ranch.get("terrain").call("height_at", st.x, st.y)), st.y), 14.0)
	var at := Vector3.INF
	for i in 400:
		await ranch.get_tree().process_frame
		# (A new day opens the morning card, and the world stands still under it: no story came. 19 of 24, 2026-12-31.)
		if ranch.get_tree().paused or Cinematic.is_playing():
			_clear()
		at = ranch.call("_valley_place", id, ranch.get("_world").call("phase"))
		if id == &"ursa_night":
			var star: Node3D = ranch.call("ursa_night").call("lead")
			at = star.global_position if star != null else Vector3.INF
		if at != Vector3.INF and i > 30:
			break
	if at == Vector3.INF:
		return false
	# (The train is 600 bits, and pressing E without them only said so: the bot stood there for a minute.)
	var purse: Object = ranch.get("_economy")
	if id == &"appleloosa" and purse != null and not bool(purse.call("can_afford", 600)):
		purse.call("grant", 600)
	place(at, 9.0)
	return true


func game(id: StringName) -> bool:
	_clear()
	var player: Node3D = ranch.get("player")
	var enc: Object = (ranch.get("hunt") as Object).get("encounters")
	var sp: Object = ranch.get("spawner")
	var data: PonyData = load("res://data/ponies/%s.tres" % (&"pinkiepie" if id == &"pinkamena" else id))
	(ranch.get("_world") as Object).call("set_elapsed", (ranch.get("_world").call("cycle_index") as int) * DAY_S + (720.0 if id == &"twilight" else 200.0))
	enc.set("_rest_at", Vector3.INF)
	# (Behind a shut fence the ground is asleep, and so is she: Apple Bloom.)
	_gates()
	var h := func(x: float, z: float) -> float: return float(ranch.get("terrain").call("height_at", x, z))
	var at := player.global_position
	if CanonSpotsScript.has(id):
		var f: Vector3 = ranch.get("hunt").get("canon").call("_field_for", id)
		at = f if f != Vector3.INF else CanonSpotsScript.spot_of(id, h)
	else:
		for m: Node3D in sp.call("get_markers"):
			if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
				at = sp.call("_ground_point", m, 700)
				break
	for p: Node3D in sp.call("get_spawned"):
		if p.global_position.distance_to(at) < 25.0 or p.call("get_data") != null and p.call("get_data").id == data.id:
			sp.call("forget", p)
			p.queue_free()
	# (On her way in from the valley's edge counts as here too: Apple Bloom.)
	var due: Array = sp.get("_arrivals")
	for i in range(due.size() - 1, -1, -1):
		if (due[i]["data"] as PonyData).id == data.id:
			due.remove_at(i)
	# (She lives with you: then it is her other go, as the valley gives it, and the one in the pen is put away for it. Lyra, Pinkie:
	# nopony is stood up twice, and nothing came of the jump, 2026-12-31.)
	var again: Node3D = ranch.call("rematch")
	var other: Node3D = again.get("pony")
	if other != null and is_instance_valid(other):
		sp.call("forget", other)
		other.free()
		again.call("_gone")
	# (Your line is not her pen: whoever follows you, or was sent, is stood up here all the same.)
	var pony: Node3D = again.call("out_now", data.id, at + Vector3(0, 0.05, 0))
	if pony == null:
		pony = sp.call("spawn_guest", data, {}, at + Vector3(0, 0.05, 0), 7.0, "", true)
	if pony == null:
		return false
	pony.remove_meta(&"canon_id")
	pony.set_meta(&"first_turn", true)
	if id == &"pinkamena":
		pony.set_meta(&"sad_pinkie", true)
	place(at, 9.0)
	return true


## `d` steps from it on open ground, looking at it.
func place(at: Vector3, d: float) -> void:
	var from := at + Vector3(d, 0, 0)
	for i in 32:
		var a := TAU * i / 16.0
		var q := at + Vector3(cos(a), 0, sin(a)) * (d if i < 16 else d * 0.6)
		if OpenGround.room(q.x, q.z) > 1.0 and OpenGround.clear(at, q, 0.3):
			from = q
			break
	var to := at - from
	ranch.call("_place_player", (ranch.call("_ground_point", from) as Vector3) + Vector3(0, 0.2, 0), atan2(-to.x, -to.z))


## Every fence open, and yours to have open: ranch.gd _apply_permits() shuts those whose permit you have not got again at the next new day
## (the lake, and the hurricane with it: the soak bot, twice, 2026-12-31).
func _gates() -> void:
	var state: Object = ranch.get("_game_state")
	for f: Node in ranch.call("get_region_fences"):
		var land: Object = f.call("region")
		if state != null and land != null and not (state.get("unlocks") as Array).has(String(land.call("permit_id"))):
			(state.get("unlocks") as Array).append(String(land.call("permit_id")))
		f.call("set_open", true)


func hour(s: float) -> void:
	_clear()
	var w: Object = ranch.get("_world")
	w.call("set_elapsed", int(w.call("cycle_index")) * DAY_S + s)


func _clear() -> void:
	if Cinematic.is_playing():
		Cinematic.shared(ranch.get_tree()).skip()
	var card: Object = ranch.get("morning_card")
	if card != null and bool(card.call("is_open")):
		card.call("close")
	ranch.get_tree().paused = false
