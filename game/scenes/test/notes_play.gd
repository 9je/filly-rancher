extends "res://scenes/test/starts_probe.gd"
## THE NOTES OF 2026-12-26, PLAYED (docs/playtest-2026-12-26.md): the situation each of them was written in, out of a real save, on the
## keys, with what a tired player does on top: mashes E, leaves half way, comes from the other side, loads in between.
##   tools/slot.sh env XDG_DATA_HOME=<sandbox> tools/bin/godot-4.7.2 --headless --audio-driver Dummy --fixed-fps 30 --path game \
##     -s res://scenes/test/notes_play.gd -- --people --rows=hill:caves:0,calls:aj:0
## hill:caves|beach (Q5, Q6)   twi:night (Q11)   derpy:first|talk|load|mute (Q12; mute: as it was before she led you on)   near:<day> (Q16)   won:<day> (Q42)   train:poor|rich (Q26)
## calls:aj (Q37)   gray:all (Q38)   cuts:<story of starts_probe.gd> (Q19)
## NP <s> what happened      NP BAD <row> what ought not to      STP_DONE bad=<n>
const CallsYou := preload("res://world/calls_you.gd")
const Human := preload("res://scenes/test/human_player.gd")
const GrayPony := preload("res://world/gray_pony.gd")

var row := ""
var now := 0.0
var film := ""
var _film_from := 0.0
var _cuts: Array[float] = []
var _cuts_in := 0
var _lens := Transform3D()
var _live := {}
var _barks := {}
var _was_ms := 0
var _shown := ""
var said := {}
var begun: Array[String] = []
var films: Array[String] = []
var asks := 0


func _say(s: String) -> void:
	print("NP %.1f %s" % [now, s])


func _wrong(s: String) -> void:
	bad += 1
	print("NP BAD %s %s" % [row, s])


func _cases() -> Array:
	return Array(TrueSave.arg("rows").split(",", false))


func _take() -> void:
	super._take()
	Cinematic.name_callers = true
	if not process_frame.is_connected(_eye):
		process_frame.connect(_eye)


## What there was to see and hear, each frame.
func _eye() -> void:
	if ranch == null or not is_instance_valid(ranch) or not is_instance_valid(player):
		return
	now += DT
	_lens_cuts()
	var e := _enc()
	if e == null:
		return
	for key: int in (e.get("_games") as Dictionary):
		var g: Variant = e.get("_games")[key]
		if not is_instance_valid(g) or not is_instance_valid(g.get("pony")):
			continue
		var st := "waits" if bool(g.call("waiting")) else "won" if g.get("won") == true else String(g.get("phase"))
		if _live.get(key, "") != st:
			var d := _flat((g.get("pony") as Node3D).global_position, player.global_position)
			if st == "show" and _live.get(key, "waits") == "waits":
				begun.append("%s at %.1f" % [_id(g.get("pony")), now])
			_live[key] = st
			_say("GAME %s %s, she %.1f m off%s" % [_id(g.get("pony")), st, d, " by itself" if st == "show" and not (g.get("pony") as Node).has_meta(&"first_turn") else ""])
	for key: int in _live.keys():
		if not (e.get("_games") as Dictionary).has(key):
			_live.erase(key)
			_say("GAME put away %d" % key)
	for l: Node in get_nodes_in_group(&"barks"):
		if not _barks.has(l.get_instance_id()):
			_barks[l.get_instance_id()] = true
			var over := l.get_parent()
			var who := _id(over)
			if who == "":
				who = String(over.name).trim_prefix("Actor_")
			said[who] = int(said.get(who, 0)) + 1
			_say("SAYS %s (%s, %.0f m): %s" % [who, _busy_with(), _flat((over as Node3D).global_position, player.global_position), l.get("text")])
	# (calls_you.gd goes by the clock on the wall, and here a minute is over in less than one.)
	var ms := Time.get_ticks_msec()
	var ahead := DT - (ms - _was_ms) * 0.001 if _was_ms > 0 else 0.0
	_was_ms = ms
	for p: Node in get_nodes_in_group(Pony.BODY_GROUP) + ranch.find_children("*", "StageActor", true, false) if Engine.get_process_frames() % 30 == 0 else []:
		if p.has_meta(CallsYou.LAST):
			p.set_meta(CallsYou.LAST, float(p.get_meta(CallsYou.LAST)) - ahead * 30.0)


func _busy_with() -> String:
	var s: Variant = ranch.get("_strays")
	return "strays %s, %d behind you, busy %s" % [s.get("state") if is_instance_valid(s) else "-", _heels(), CallsYou.busy(ranch)]


## Fluttershy's little ones at your heels.
func _heels() -> int:
	var s: Variant = ranch.get("_strays")
	if not is_instance_valid(s):
		return 0
	return (s.get("strays") as Dictionary).values().filter(func(q: Object) -> bool: return int(q.get("mode")) in [1, 2]).size()


func _enc() -> Object:
	var hunt: Variant = ranch.get("hunt")
	return hunt.get("encounters") if is_instance_valid(hunt) else null


## A CUT: another place for the lens in one frame, or another way to look. Three in five seconds is what the note is about.
func _lens_cuts() -> void:
	var on := Cinematic.is_playing()
	if on and film == "":
		film = Cinematic.now_from if Cinematic.now_from != "" else "?"
		films.append(film)
		_film_from = now
		_cuts_in = 0
		_cuts.clear()
		_say("FILM %s" % film)
	elif not on and film != "":
		_say("FILM over, %.1f s, %d cuts" % [now - _film_from, _cuts_in])
		film = ""
	var cam := root.get_camera_3d()
	if cam == null:
		return
	var x := cam.global_transform
	var jump := x.origin.distance_to(_lens.origin)
	var turn := rad_to_deg(x.basis.z.angle_to(_lens.basis.z)) if _lens.basis.z.length() > 0.5 else 0.0
	_lens = x
	if jump < 1.5 and turn < 14.0:
		return
	_cuts.append(now)
	_cuts_in += 1
	_cuts = _cuts.filter(func(at: float) -> bool: return now - at < 5.0)
	if film != "" and _cuts.size() >= 4:
		_wrong("CUTS %d in %.1f s, film %s at %.1f s of it (this one %.1f m, %.0f deg)" % [_cuts.size(), now - _cuts[0], film, now - _film_from, jump, turn])


func _write_again() -> void:
	# (Nopony in your line: the two starts_probe carries fill it, and with a full line nopony's game may begin.)
	var all: Array = gs.get("ponies")
	for p: Object in all.duplicate():
		if String(p.get("home_slot")) == "":
			all.erase(p)
	(load("res://systems/save_io.gd") as GDScript).call("save", 0, gs.call("to_dict"))


func _one(id: String, setup: String, side: int) -> void:
	row = "%s:%s:%d" % [id, setup, side]
	said = {}
	begun = []
	films = []
	print("NP ROW ", row)
	(load("res://systems/watch/rule_scene.gd") as GDScript).get("told").clear()
	(load("res://world/kept_turns.gd") as GDScript).set("looked_at", "")
	match id:
		"hill":
			await _hill(setup, side)
		"twi":
			await _twi(side)
		"derpy":
			await _derpy(setup, side)
		"near":
			await _near(int(setup), side)
		"won":
			await _won(int(setup), side)
		"train":
			await _train(setup, side)
		"calls":
			await _calls(side)
		"gray":
			await _gray(side)
		"cuts":
			await super._one(setup, "all", side)
	if legs != null:
		legs.let_go()
	legs = null
	# (A film still on has to be over before the ranch goes: a real quit ends both.)
	var quiet := 0
	while quiet < 60:
		await process_frame
		quiet = 0 if Cinematic.is_playing() else quiet + 1
		if quiet == 0 and Engine.get_process_frames() % 15 == 0:
			Cinematic.shared(self).skip()
	print("NP ROW %s over: said %s, begun %s, films %s" % [row, said, begun, films])


# --- hands ----------------------------------------------------------------------------------------------------------------

func _hands(salt := "") -> void:
	legs = Legs.new()
	legs.tree = self
	legs.player = player
	legs.rig = ranch.get("_rig")
	legs.start(&"usual", &"", CharGameScript.new(), hash(row + salt))


## In by Continue, the first seconds over.
func _in() -> void:
	await _load()
	_hands()
	for i in 90:
		await process_frame
		_shut()
	ranch.set("_room", 0.0)
	# (Nor in the line: the ranch that was left may have saved over it on its way out.)
	var line: Object = (ranch.get("hunt").get("beam") as Object).get("_storage")
	while int(line.call("count")) > 0:
		line.call("release")


func _prompt() -> String:
	var hud := ranch.get_node_or_null(^"HUD")
	return String(hud.call("prompt_text")) if hud != null else ""


func _word() -> String:
	return String((ranch.call("current_objective") as Dictionary).get("words", ""))


## One frame more: talks are clicked through, cards shut, what is on the screen noted.
func _tick() -> void:
	await process_frame
	_shut()
	if (ranch.get("people") as Object).call("is_talking") and Engine.get_process_frames() % 20 == 0:
		(ranch.get("people") as Object).call("_on_advanced")
	var p := _prompt()
	if p != _shown:
		_shown = p
		if p != "":
			_say("PROMPT %s" % p)


## On the keys to `to`; true once there. mash: E every half second all the way. hop: and jumps.
func _walk(to: Vector3, stop := 2.0, secs := 30.0, until := Callable(), mash := false, hop := false) -> bool:
	var t := 0.0
	var next := 0.0
	while t < secs:
		await _tick()
		t += DT
		if until.is_valid() and bool(until.call()):
			legs._stand()
			return true
		next -= DT
		if Cinematic.is_playing():
			legs.let_go()
			if mash and next <= 0.0:
				next = 0.5
				await _tap()
			continue
		if _flat(player.global_position, to) < stop and not until.is_valid():
			legs._stand()
			return true
		legs.to(to, stop, DT)
		if mash and next <= 0.0:
			next = 0.5
			legs.press_e()
		if hop and fmod(t, 1.3) < DT:
			legs._key(&"jump", true)
			legs._hop = 0.15
	legs._stand()
	return false


func _tap() -> void:
	asks += 1
	legs._key(&"interact", true)
	for i in 4:
		await process_frame
	legs._key(&"interact", false)
	for i in 3:
		await process_frame


## Straight that way, whatever is there.
func _shove(to: Vector3, secs: float, seen: Callable, mash := false, hop := true, until := Callable()) -> void:
	var t := 0.0
	while t < secs and not (until.is_valid() and bool(until.call())):
		if not hop and _flat(player.global_position, to) < 0.9:
			break
		await _tick()
		t += DT
		if Cinematic.is_playing():
			legs.let_go()
			continue
		legs.now += DT
		legs._tap -= DT
		legs._hop -= DT
		if legs._tap <= 0.0:
			legs._key(&"interact", false)
		if legs._hop <= 0.0:
			legs._key(&"jump", false)
		legs._look_at(to)
		legs._steer((to - player.global_position) * Vector3(1, 0, 1))
		legs._turn(DT)
		if hop and fmod(t, 1.2) < DT:
			legs._key(&"jump", true)
			legs._hop = 0.15
		if mash and fmod(t, 0.4) < DT:
			legs.press_e()
		seen.call()
	legs.let_go()


func _wait(secs: float, until := Callable(), mash := false) -> bool:
	var t := 0.0
	while t < secs:
		legs._stand()
		await _tick()
		t += DT
		if mash and fmod(t, 0.5) < DT:
			await _tap()
			t += 7.0 * DT
		if until.is_valid() and bool(until.call()):
			return true
	return false


func _put(at: Vector3, toward: Vector3) -> void:
	# (No way in from that side: a few steps off, on whichever side there is ground.)
	if not at.is_finite():
		at = toward + Vector3(6, 0, 0)
		_say("no start on that side: set down 6 m off")
	ranch.call("_place_player", ranch.call("_ground_point", at) + Vector3(0, 0.2, 0), atan2(at.x - toward.x, at.z - toward.z))


func _calm(secs := 60.0) -> void:
	await _wait(secs, func() -> bool: return not Cinematic.is_playing() and not (ranch.get("people") as Object).call("is_talking"))


# --- Q5, Q6: the wall at the other sea, its scene, and the hill after it --------------------------------------------------

func _solids() -> Dictionary:
	var out := {}
	for n: Node in root.find_children("*", "CollisionObject3D", true, false):
		var off := 0
		for c in n.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).disabled:
				off += 1
		if n is StaticBody3D or n == player:
			out[n] = [(n as CollisionObject3D).collision_layer, (n as CollisionObject3D).collision_mask, off, String(n.get_path())]
	return out


func _hill(setup: String, side: int) -> void:
	var id := "crystal_caves" if setup == "caves" else "tide_beach"
	_write(id, "all")
	await _in()
	var place: Node3D = ranch.call(id)
	var m: Vector3 = place.get("MOUTH")
	_put(_start(m, side, true), m)
	await _wait(1.0)
	if side == 1:
		# (Up to it, off again, and back.)
		await _walk(m, 11.0, 30.0)
		await _walk(_start(m, 2, true), 3.0, 20.0)
	var was := _solids()
	var flag: String = {"caves": "caves_met", "beach": "beach_open"}[setup]
	var open := func() -> bool: return bool(story.call("has_flag", flag)) and not Cinematic.is_playing()
	var goal := m
	if setup == "beach" and (place.get("story") as Object).get("box") != null:
		goal = ((place.get("story") as Object).get("box") as Node3D).global_position
	if not await _walk(goal, 2.0, 70.0, open, side > 0):
		_say("it did not open on the way up: flag %s, %.1f m off | %s" % [story.call("has_flag", flag), _flat(goal, player.global_position), _why()])
	if setup == "beach" and not bool(story.call("has_flag", flag)):
		# (The sea is behind a toll: pushed at unpaid first, then paid as a player pays, E at the box.)
		await _round_the_hill(place, m, "before the toll", side > 0)
		_put(goal + Vector3(-2.5, 0, 0), goal)
		await _wait(0.5)
		_say("at the box: prompt '%s', bits %s" % [_prompt(), (ranch.get("_economy") as Object).get("bits")])
		await _tap()
		if not await _wait(20.0, open):
			_wrong("paid at the box and it is not open | %s" % _why())
	await _calm()
	var after := _solids()
	for n: Variant in was:
		if is_instance_valid(n) and after.has(n) and was[n].slice(0, 3) != after[n].slice(0, 3):
			_say("CHANGED %s %s -> %s" % [was[n][3], was[n].slice(0, 3), after[n].slice(0, 3)])
	_say("open %s, you %s, inside %s" % [story.call("has_flag", flag), player.global_position.snappedf(0.1), place.get("inside")])
	if side < 3:
		await _round_the_hill(place, m, "after the scene", side > 0)
	# Through it, saved in there, and in again by Continue.
	_put(m + Vector3(-5, 0, 0), m)
	await _wait(0.5)
	var way: Array = place.get("TUNNEL")
	for q: Vector2 in way:
		if not bool(place.get("inside")):
			await _shove(m + Vector3(q.y, 0, -q.x), 8.0, func() -> void: pass, side > 0, false, func() -> bool: return bool(place.get("inside")))
			_say("tunnel %s: you (across %.1f, in %.1f, up %.1f), inside %s, floor %s" % [q, -(player.global_position.z - m.z), player.global_position.x - m.x, player.global_position.y - m.y, place.get("inside"), player.is_on_floor()])
	_say("by the tunnel: inside %s at %s" % [place.get("inside"), player.global_position.snappedf(0.1)])
	if not bool(place.get("inside")):
		_wrong("the tunnel does not take you over")
	else:
		# (A tired player: in, out again, in again.)
		var far := m + (place.get("AWAY") as Vector3)
		for q: Vector2 in [way[6], way[8], way[6], way[4], way[3]]:
			if bool(place.get("inside")):
				await _shove(far + Vector3(q.y, 0, -q.x), 6.0, func() -> void: pass, side > 0, false, func() -> bool: return not bool(place.get("inside")))
		for q: Vector2 in [way[2], way[1], way[0]]:
			await _shove((m if not bool(place.get("inside")) else far) + Vector3(q.y, 0, -q.x), 5.0, func() -> void: pass, side > 0, false)
		_say("out again: inside %s at %s, drawn %s" % [place.get("inside"), player.global_position.snappedf(0.1), (ranch.get("rnl_world") as Node3D).visible])
		if bool(place.get("inside")) != (player.global_position.x > 500.0) or bool(place.get("inside")):
			_wrong("walked out and it is not out")
		for q: Vector2 in way:
			if not bool(place.get("inside")):
				await _shove(m + Vector3(q.y, 0, -q.x), 8.0, func() -> void: pass, side > 0, false, func() -> bool: return bool(place.get("inside")))
		_say("and in: inside %s" % place.get("inside"))
	await _wait(2.0)
	await _calm()
	_say("saved in there: %s" % ranch.call("save_game"))
	await _in()
	place = ranch.call(id)
	_say("loaded: inside %s at %s, the valley drawn %s" % [place.get("inside"), player.global_position.snappedf(0.1), (ranch.get("rnl_world") as Node3D).visible])
	if bool(place.get("inside")) != (player.global_position.x > 500.0):
		_wrong("after the load inside is %s and you are at %s" % [place.get("inside"), player.global_position])
	if not bool(place.get("inside")):
		_put(m + Vector3(-5, 0, 0), m)
		await _wait(0.5)
		await _round_the_hill(place, m, "after the load", true)
	# To bed from in there, and the valley's walls are walls.
	elif side == 0:
		ranch.call("sleep_till_dawn")
		await _wait(12.0)
		_say("slept from in there: inside %s at %s, drawn %s" % [place.get("inside"), player.global_position.snappedf(0.1), (ranch.get("rnl_world") as Node3D).visible])


## Shoved at the hill round the mouth from every side a hoof finds. Taken over, or under it, anywhere but in the tunnel: a leak.
func _round_the_hill(place: Node3D, m: Vector3, when: String, mash: bool) -> void:
	var tun: Array = place.get("TUNNEL")
	var leaks := {}
	var pushes := 0
	for from: Vector2 in [Vector2(3.6, -2.0), Vector2(-3.6, -2.0), Vector2(8.0, -4.0), Vector2(-8.0, -4.0), Vector2(14.0, -3.0), Vector2(20.0, -3.0)]:
		for to: Vector2 in [Vector2(from.x, 26.0), Vector2(8.0, 14.0), Vector2(-6.0, 16.0)]:
			if bool(place.get("inside")):
				return
			_put(m + Vector3(from.y, 0, -from.x), m + Vector3(to.y, 0, -to.x))
			pushes += 1
			await _shove(m + Vector3(to.y, 0, -to.x), 5.0, func() -> void:
				var r := player.global_position - m
				var over := bool(place.get("inside"))
				if over:
					r -= place.get("AWAY") as Vector3
				var q := Vector2(-r.z, r.x)
				var off := 99.0
				for k in tun.size() - 1:
					off = minf(off, q.distance_to(Geometry2D.get_closest_point_to_segment(q, tun[k], tun[k + 1])))
				if off > 2.7 and over:
					leaks["taken over at %s, %.1f m beside the tunnel" % [q.snappedf(0.5), off]] = true
				elif off > 3.6 and not over and q.y > 4.0 and float(ranch.get("terrain").call("height_at", player.global_position.x, player.global_position.z)) > player.global_position.y + 1.2:
					leaks["under the hill at %s" % q.snappedf(1.0)] = true, mash, true, func() -> bool: return bool(place.get("inside")) and leaks.is_empty())
			if bool(place.get("inside")):
				_say("(the push went in by the tunnel; out again)")
				place.call("_cross", -(place.get("AWAY") as Vector3), false)
	_say("round the hill %s: %d pushes, %d leaks" % [when, pushes, leaks.size()])
	for l: String in leaks:
		_wrong("%s: %s" % [when, l])


# --- Q11: her game, won by night with everything else due ------------------------------------------------------------------

func _pony(id: StringName) -> Node3D:
	for p: Node in get_nodes_in_group(Pony.BODY_GROUP):
		if StringName(_id(p)) == id and not p.is_in_group(&"penned") and not p.is_queued_for_deletion() and (p as Node3D).is_visible_in_tree():
			return p
	return null


## Played by human_player.gd till it is won or `limit` is over. True when won.
func _play(pony: Node3D, limit: float, each := Callable()) -> bool:
	var g: Node = (_enc().get("_games") as Dictionary).get(pony.get_instance_id())
	if g == null:
		return false
	legs.let_go()
	var h: Human = Human.new()
	h.tree = self
	h.pony = pony
	h.player = player
	h.rig = ranch.get("_rig")
	h.start(&"good", StringName(_id(pony)), g, hash(row))
	var t := 0.0
	while t < limit and is_instance_valid(g) and not bool(g.get("won")):
		await physics_frame
		t += 1.0 / 60.0
		h.tick(1.0 / 60.0)
		_shut()
		if each.is_valid():
			each.call()
	h.let_go()
	return is_instance_valid(g) and bool(g.get("won"))


func _twi(side: int) -> void:
	# Night of Day 10: the bear's night, the cart, the first sight and Trixie's own story may all begin.
	_write("ursa_night", "all")
	# (Dark: by day she only says "Stars come out at dusk!")
	gs.set("world_time", floorf(float(gs.get("world_time")) / 1200.0) * 1200.0 + 960.0)
	for f: String in ["cine_twilight", "twilight_met", "first_sight", "late_cart_seen"]:
		story.call("set_flag", f, false)
	for k: String in ["trixie_day", "visit_day", "ursa_day"]:
		story.call("set_var", k, -1)
	_write_again()
	await _in()
	var her := _pony(&"twilight")
	if her == null:
		var spot: Vector3 = ranch.get("hunt").get("canon").call("_field_for", &"twilight")
		her = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/twilight.tres"), {}, spot)
		_say("she was not about: set down where she keeps her glass")
	_put(_start(her.global_position, side, false), her.global_position)
	var on := func() -> bool: return is_instance_valid(her) and bool(_enc().call("under_way", her))
	if not await _walk(her.global_position, 2.0, 40.0, on):
		_say("not by itself: E. prompt '%s' | %s" % [_prompt(), _why()])
		if is_instance_valid(her):
			_say("  mute: %s" % _mute(her))
		await _tap()
		if not await _wait(12.0, on):
			_wrong("her game never began | %s" % _why())
			return
	await _calm()
	var had := films.size()
	var open := {}
	var each := func() -> void:
		if bool(ranch.call("scene_free")) or bool((ranch.get("happenings") as Object).call("out_and_free")):
			open["in play"] = int(open.get("in play", 0)) + 1
	var won := await _play(her, 120.0, each)
	if not won and is_instance_valid(her) and (_enc().get("_games") as Dictionary).has(her.get_instance_id()):
		_say("not won in 120 s: won by hand")
		(_enc().get("_games") as Dictionary)[her.get_instance_id()].call("win")
	elif not won:
		_wrong("her game was put away in the middle of it: films %s" % [films.slice(had)])
		return
	_say("WON; films while it was on: %s" % [films.slice(had)])
	if films.size() > had:
		_wrong("a film in her game: %s" % [films.slice(had)])
	had = films.size()
	# Her ending, with E mashed (side 1) or walking off (side 2).
	var key := her.get_instance_id()
	var left := player.global_position + Vector3(18, 0, 6)
	var t := 0.0
	while (_enc().get("_games") as Dictionary).has(key) and t < 20.0:
		t += DT
		if bool(ranch.call("scene_free")):
			open["in her ending"] = int(open.get("in her ending", 0)) + 1
		if side == 2:
			await _tick()
			legs.to(left, 1.0, DT)
		else:
			legs._stand()
			await _tick()
			if side == 1 and fmod(t, 0.5) < DT:
				await _tap()
	var ended := now
	_say("her ending took %.1f s" % t)
	if not open.is_empty():
		_wrong("a scene would have been let in, in frames: %s" % [open])
	await _wait(30.0, func() -> bool: return films.size() > had, side == 1)
	if films.size() > had:
		_say("the next film %.1f s after her ending: %s" % [now - ended, films[-1]])


# --- Q12: Derpy's crash, then her game -------------------------------------------------------------------------------------

func _derpy(setup: String, side: int) -> void:
	_write("strays", "all")
	story.call("set_flag", "cine_derpyhooves", false)
	_write_again()
	await _in()
	var before := _pony(&"derpyhooves")
	if before != null:
		_wrong("she is out before she has crashed, at %s" % before.global_position)
	var at := Vector3(-59.0, 0, 22.0)
	_put(_start(at, side, false), at)
	if setup == "talk":
		# Straight from something else: the pause after it is on as you come.
		ranch.set("_room", 20.0)
	var hers := func() -> bool: return bool(story.call("has_flag", "cine_derpyhooves"))
	if setup == "mute":
		# (As it was before 2027-01-02: she does not lead you anywhere.)
		ranch.get("spawner").connect("pony_spawned", func(p: Node3D) -> void: _enc().get("_led")[p.get_instance_id()] = INF)
	var t0 := now
	if not await _walk(at, 2.0, 30.0, hers, side == 1):
		_say("no crash in %.0f s by the Market, flag %s | %s" % [now - t0, hers.call(), _why()])
		if not await _wait(25.0, hers):
			_wrong("no crash at all | %s" % _why())
			return
	_say("the crash, %.1f s after you set out, you %.1f m from it" % [now - t0, _flat(player.global_position, at)])
	if begun.any(func(b: String) -> bool: return b.begins_with("derpyhooves")):
		_wrong("her game began before it")
	await _wait(1.0)
	await _calm(90.0)
	if setup == "load":
		_say("saved after it: %s" % ranch.call("save_game"))
		await _in()
	var her := _pony(&"derpyhooves")
	if her == null:
		_wrong("she is not there after her crash (%s)" % setup)
		return
	_say("she stands %.1f m from you" % _flat(her.global_position, player.global_position))
	_say("room in your line %s, room for her game here %s" % [(ranch.get("hunt").get("beam") as Object).call("has_follow_room"), _enc().call("fits", her)])
	if setup == "load":
		_put(_start(her.global_position, side, false), her.global_position)
	var on := func() -> bool: return is_instance_valid(her) and bool(_enc().call("under_way", her))
	var stood := her.global_position
	var got := await _walk(her.global_position, 2.0, 25.0, on)
	if not got and is_instance_valid(her) and _flat(her.global_position, stood) > 5.0:
		_say("she went %.1f m, to %s; after her" % [_flat(her.global_position, stood), her.global_position.snappedf(0.1)])
		got = await _walk(her.global_position, 2.0, 25.0, on)
	if not got:
		_say("her game does not begin by itself: prompt '%s'" % _prompt())
		await _tap()
		if not await _wait(10.0, on):
			_wrong("her game never began | %s" % _why())
			return
	_say("her game is on")


# --- Q16: somepony you could catch, and nothing happens ---------------------------------------------------------------------

func _clean_day(day: int, at := 300.0) -> void:
	_write("strays", "all")
	for o: Dictionary in Cal.ORDER:
		for f: String in o.begun + [o.done]:
			story.call("set_flag", f, int(o.day) < day - 1)
		(story.get("vars") as Dictionary).erase(Cal.key(o.id))
		if int(o.day) < day - 1:
			story.call("set_var", Cal.key(o.id), int(o.day))
	gs.set("world_time", day * 1200.0 + at)
	_write_again()


func _wild() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p: Node3D in ranch.get("spawner").call("get_spawned"):
		if is_instance_valid(p) and p.is_visible_in_tree() and GamesScript.has_game(StringName(_id(p))) and not p.is_in_group(&"penned") and not bool(p.call("is_following")):
			out.append(p)
	return out


## Why there is no button by her: each thing encounters.gd hailed() asks.
func _mute(her: Node3D) -> String:
	var e := _enc()
	var at := player.global_position
	var out := []
	if bool(e.call("in_a_game")):
		out.append("in a game")
	for g: Variant in (e.get("_games") as Dictionary).values():
		if g != null and is_instance_valid(g):
			out.append("%s %s%s" % [_id((g as Node).get("pony")), (g as Node).get("phase"), " %.1f m" % _flat(((g as Node).get("pony") as Node3D).global_position, at)])
	if bool(e.call("on_taken_ground", at)):
		out.append("taken ground %s" % [(e.get("taken") as Dictionary).values()])
	for k: String in ["_on_show"]:
		if bool(e.call(k)):
			out.append(k)
	out.append("heard %s fenced %s fits %s by %s %.1f m %.1f s room %s" % [e.call("_has_heard", her), e.call("_fenced_off", her), e.call("fits", her), e.get("_by") == her, e.get("_by_dist"), e.get("_by_t"), e.get("_by_room")])
	var hers: Variant = (e.get("_games") as Dictionary).get(her.get_instance_id())
	if hers != null and is_instance_valid(hers):
		var c: Vector3 = hers.get("_arena_c")
		out.append("hers: live %s, far %s, ground %s, you %.1f m from it, she %.1f m, looked %s, may %s, nearest %s, dashing %s, held %s, hidden for %.1f, t %.1f" % [hers.get("_show_live"), hers.call("far_from_it"), c.snappedf(0.1),
			_flat(c, at), _flat(c, her.global_position), hers.get("_look_done"), e.call("_may_begin", her, 1.5, 0.0), e.call("_nearest_waiting", her, 1.5), her.call("is_dashing"), her.get("scene_hold"), hers.get("_unseen_t"), hers.get("t")])
	if not bool(e.call("fits", her)):
		for w: float in [40.0, 60.0, 85.0]:
			var to: Vector3 = (ranch.get("spawner") as Object).call("ground_for", her, her.global_position, w)
			out.append("room within %.0f: %s" % [w, "none" if to == Vector3.INF else "%.1f m off, %s" % [_flat(to, her.global_position), to.snappedf(0.1)]])
		out.append("she at %s, dashing %s, led %s" % [her.global_position.snappedf(0.1), her.call("is_dashing"), (e.get("_led") as Dictionary).has(her.get_instance_id())])
	return ", ".join(out)


func _near(day: int, side: int) -> void:
	_clean_day(day, 300.0 if side < 2 else 760.0)
	await _in()
	var all := _wild()
	_say("day %d: %d about who have a game: %s" % [day + 1, all.size(), all.map(_id)])
	for her: Node3D in all:
		if not is_instance_valid(her) or not her.is_inside_tree():
			continue
		var who := _id(her)
		if TrueSave.arg("who") != "" and not who in TrueSave.arg("who").split(","):
			continue
		var from := _start(her.global_position, side, false)
		if from == Vector3.INF:
			_say("%s: no way to her (the probe)" % who)
			continue
		_put(from, her.global_position)
		await _wait(1.5)
		var t0 := now
		var on := func() -> bool: return not is_instance_valid(her) or bool(_enc().call("under_way", her))
		var words := {}
		# Up to her, wherever she goes, and stood there.
		var t := 0.0
		var stood := 0.0
		while t < 45.0 and stood < 5.0 and not on.call():
			await _tick()
			t += DT
			if Cinematic.is_playing():
				legs.let_go()
				t -= DT * 0.8
				continue
			var d := _flat(her.global_position, player.global_position)
			stood += DT if d < 3.4 else 0.0
			legs.to(her.global_position, 2.0, DT)
			if d < 4.0 and _prompt() != "":
				words[_prompt()] = true
		if on.call():
			_say("NEAR %s: began by itself after %.1f s (stood %.1f)" % [who, now - t0, stood])
		else:
			var asked := now
			var got := false
			for k in 6:
				legs._stand()
				await _tap()
				if await _wait(2.5, on):
					got = true
					break
				if _prompt() == "" and is_instance_valid(her):
					_say("  mute by %s: %s" % [who, _mute(her)])
				if is_instance_valid(her):
					await _walk(her.global_position, 1.8, 3.0)
				if _prompt() != "":
					words[_prompt()] = true
			if got or await _wait(8.0, on):
				_say("NEAR %s: with E, %.1f s after the first press; prompts %s" % [who, now - asked, words.keys()])
			else:
				_wrong("NEAR %s NOTHING: %.1f m off, prompts %s, card '%s', fits %s staged %s resting %s fenced %s games %s | %s" % [who, _flat(her.global_position, player.global_position), words.keys(), _word(),
					_enc().call("fits", her), her.has_meta(&"canon_id"), _enc().call("resting", her, 2.0), _enc().call("_fenced_off", her), (_enc().get("_games") as Dictionary).size(), _why()])
		await _calm()
		# Left in the middle: 40 m off, as one who has had enough.
		if is_instance_valid(her):
			_enc().call("_char_end", her)
		_enc().set("_rest_at", Vector3.INF)
		ranch.set("_room", 0.0)


# --- Q42: won, and forced into the next --------------------------------------------------------------------------------------

func _won(day: int, side: int) -> void:
	_clean_day(day)
	await _in()
	var n := 0
	for her: Node3D in _wild():
		if n >= 3 or not is_instance_valid(her) or not bool(_enc().call("fits", her)):
			continue
		var who := _id(her)
		var from := _start(her.global_position, side, false)
		if from == Vector3.INF:
			continue
		_put(from, her.global_position)
		await _wait(1.0)
		var on := func() -> bool: return not is_instance_valid(her) or bool(_enc().call("under_way", her))
		if not await _walk(her.global_position, 2.0, 25.0, on):
			await _tap()
			if not await _wait(10.0, on):
				continue
		if not is_instance_valid(her):
			continue
		await _calm()
		n += 1
		# Somepony else stands 13 m off, as on the town green.
		var next := _neighbor(her, her.global_position)
		var won := await _play(her, 75.0)
		if not won and is_instance_valid(her) and (_enc().get("_games") as Dictionary).has(her.get_instance_id()):
			_say("%s not won in 75 s: by hand" % who)
			(_enc().get("_games") as Dictionary)[her.get_instance_id()].call("win")
		if not is_instance_valid(next):
			_say("no neighbor to walk to")
			continue
		var at := now
		var had := begun.size()
		_say("WON %s; the next is %s, %.1f m off" % [who, _id(next), _flat(next.global_position, player.global_position)])
		await _wait(20.0, func() -> bool: return not (_enc().get("_games") as Dictionary).has(her.get_instance_id()) if is_instance_valid(her) else true, side == 1)
		var rest: Vector3 = _enc().get("_rest_at")
		# Past the next, close by, and round her, with no key pressed.
		for off: Vector3 in [Vector3(3, 0, 0), Vector3(0, 0, 3), Vector3(-3, 0, 0), Vector3(0, 0, -3)]:
			if is_instance_valid(next):
				await _walk(next.global_position + off, 1.0, 6.0)
		if begun.size() > had and _flat(player.global_position, rest) < 24.0:
			_wrong("FORCED into the next %.1f s after the win: %s" % [now - at, begun.slice(had)])
		if not is_instance_valid(next):
			continue
		var of := func() -> bool: return not is_instance_valid(next) or bool(_enc().call("under_way", next))
		await _walk(next.global_position, 1.8, 8.0)
		var t1 := now
		for k in 4:
			if of.call():
				break
			await _tap()
			await _wait(2.5, of)
		if not of.call():
			_wrong("E by the next did nothing for %.1f s: prompt '%s' %.1f m off | %s" % [now - t1, _prompt(), _flat(next.global_position, player.global_position), _why()])
		else:
			_say("E by the next: on after %.1f s" % (now - t1))
		if is_instance_valid(next):
			_enc().call("_char_end", next)
		_enc().set("_rest_at", Vector3.INF)
		ranch.set("_room", 0.0)


func _neighbor(her: Node3D, at: Vector3) -> Node3D:
	for id: StringName in [&"berrypunch", &"caramel", &"minuette", &"lyra"]:
		if StringName(_id(her)) == id:
			continue
		for a in 12:
			var p := at + Vector3(cos(TAU * a / 12.0), 0, sin(TAU * a / 12.0)) * 13.0
			if Legs._room(p.x, p.z) < 2.0 or not Legs._clear(at, p, 0.5):
				continue
			var n := _pony(id)
			p = ranch.call("_ground_point", p)
			if n == null:
				n = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/%s.tres" % id), {}, p)
			if n != null and not bool(_enc().call("under_way", n)):
				n.global_position = p + Vector3(0, 0.1, 0)
				return n
	return null


# --- Q26: where is the train ------------------------------------------------------------------------------------------------

func _train(setup: String, side: int) -> void:
	# Day 2 first: nothing yet. Then the same save on Day 3.
	for day in [1, 2]:
		_clean_day(day)
		if setup == "poor":
			gs.get("economy").call("from_dict", {"bits": 40}) if gs.get("economy") != null else null
			_write_again()
		await _in()
		if setup == "poor":
			var purse: Object = ranch.get("_economy")
			purse.call("spend", int(purse.get("bits")) - 40)
		await _wait(3.0)
		var town: Node3D = ranch.call("appleloosa")
		var places: Array = ranch.get_node(^"HUD/Compass").get("places")
		var marked := places.any(func(p: Dictionary) -> bool: return String(p.name).contains("rain"))
		var stands: bool = town.get("train") != null and (town.get("train") as Node3D).is_visible_in_tree()
		_say("day %d: train stands %s, on the compass %s, card '%s', bits %s" % [day + 1, stands, marked, _word(), (ranch.get("_economy") as Object).get("bits")])
		if day == 2 and (not stands or not marked):
			_wrong("day 3 and no train: stands %s marked %s" % [stands, marked])
	var town: Node3D = ranch.call("appleloosa")
	var deck: Vector3 = town.get("DECK")
	var from := _start(deck, side, false)
	_put(from, deck)
	var got := await _walk(deck, 2.0, 60.0)
	_say("on the platform %s (%.1f m off, you %s), prompt '%s'" % [got, _flat(deck, player.global_position), player.global_position.snappedf(0.1), _prompt()])
	if not got:
		_wrong("never got to the platform on the keys: bumps %s" % [legs.log.by])
		_put(deck + Vector3(0, 0, 1), deck)
		await _wait(1.0)
	# Round about on it, for whatever it says.
	var words := {}
	for off: Vector3 in [Vector3(-4, 0, 0), Vector3(4, 0, 0), Vector3(0, 0, 0), Vector3(-8, 0, 0)]:
		await _walk(deck + off, 1.0, 6.0)
		words[_prompt()] = player.global_position.snappedf(0.1)
	_say("what the platform says: %s" % [words])
	var ticket := words.keys().filter(func(w: String) -> bool: return w != "")
	if ticket.is_empty():
		_wrong("nothing on the platform says anything")
		return
	await _walk(words[ticket[0]], 0.6, 6.0)
	var bits := int((ranch.get("_economy") as Object).get("bits"))
	await _tap()
	var rode := await _wait(25.0, func() -> bool: return bool(town.get("_riding")) or bool(town.get("inside")) or Cinematic.is_playing())
	_say("E: rides %s, bits %d -> %s, prompt '%s'" % [rode, bits, (ranch.get("_economy") as Object).get("bits"), _prompt()])
	if setup == "rich" and not rode:
		_wrong("2000 bits and the train does not take you")
	if setup == "rich":
		await _wait(60.0, func() -> bool: return bool(town.get("inside")) and not bool(town.get("_riding")), side == 1)
		_say("there: inside %s at %s" % [town.get("inside"), player.global_position.snappedf(0.1)])


# --- Q37: Applejack, while you bring the bunnies -----------------------------------------------------------------------------

func _calls(side: int) -> void:
	_write("kept_0", "all")
	for f: String in ["stray_told", "stray_down"]:
		story.call("set_flag", f, false)
	story.call("set_flag", "stray_met")
	story.call("set_var", "stray_got", 0)
	# (Day 5, not the 13th: by then the Crusaders and the Pinkies have the fields.)
	story.call("set_var", Cal.key(&"strays"), 3)
	gs.set("world_time", 4 * 1200.0 + 300.0)
	_write_again()
	(load("res://world/kept_turns.gd") as GDScript).set("looked_at", "aj")
	await _in()
	var tale: Node3D = ranch.call("strays")
	var aj: Node3D = (ranch.call("kept_stories") as Array)[0]
	var camp: Vector3 = tale.call("camp_at")
	_put(_start(camp, side, false), camp)
	await _wait(4.0)
	_say("bunnies' state %s, Applejack's %s at %s, hers %s m from the blanket" % [tale.get("state"), aj.get("state"), aj.call("place"), snappedf(_flat(camp, Vector3((aj.call("place") as Vector2).x, 0, (aj.call("place") as Vector2).y)), 0.1)])
	var over := func() -> bool: return bool(tale.call("down"))
	var t := 0.0
	var mash := 0.0
	var aj_said := 0
	var led := 0
	while t < 420.0 and not over.call():
		await _tick()
		t += DT
		if Cinematic.is_playing():
			legs.let_go()
			continue
		var to: Vector3 = tale.call("guide_at")
		# (One of them hangs from a balloon: under it you jump. And one at a time home, or all at once.)
		if int(tale.get("state")) == 1 and _heels() > 0 and side != 1:
			to = camp
		var far := _flat(to, player.global_position)
		if int(tale.get("state")) == 1 and far < 1.5 and fmod(t, 0.9) < DT:
			legs._key(&"jump", true)
			legs._hop = 0.15
		# (Softly up to them: a run sends them off.)
		legs.to(to, 1.2 if int(tale.get("state")) == 1 else 3.0, DT)
		if int(tale.get("state")) == 1 and far < 7.0 and fmod(t, 0.5) > 0.28:
			legs._stand()
		mash -= DT
		if mash <= 0.0 and (_prompt().contains("E") and int(tale.get("state")) != 1 or side == 1):
			mash = 0.7
			legs.press_e()
		if int(said.get("applejack", 0)) != aj_said:
			aj_said = int(said.get("applejack", 0))
			if _heels() > 0 or int(tale.get("state")) in [2, 3, 4]:
				led += 1
	_say("bunnies %s after %.0f s (state %s, home %s): Applejack spoke %d times, %d with little ones at your heels" % ["home" if over.call() else "NOT home", t, tale.get("state"), tale.call("got"), aj_said, led])
	if led > 0:
		_wrong("Applejack called %d times while you had the bunnies with you" % led)


# --- Q38: the gray pony ------------------------------------------------------------------------------------------------------

func _gray(side: int) -> void:
	_clean_day(3)
	for f: String in ["gray_seen", "gray_whole", "color_jar"]:
		story.call("set_flag", f, false)
	_write_again()
	await _in()
	var gray: Node3D = ranch.get("_gray")
	var seen := func() -> bool: return bool(story.call("has_flag", "gray_seen")) and not Cinematic.is_playing()
	var first := Vector3(GrayPony.TRAIL[0].x, 0, GrayPony.TRAIL[0].y)
	_put(ranch.call("_ground_point", first), ranch.call("_ground_point", Vector3(65, 0, 34)))
	_say("card before: '%s'" % _word())
	var inv: Object = gs.get("inventory")
	if side == 2:
		# From the trees behind her, not by the prints.
		_put(Vector3(GrayPony.DEEP[1].x, 0, GrayPony.DEEP[1].y), gray.call("hollow"))
	else:
		for p: Vector2 in GrayPony.TRAIL.slice(1):
			if not seen.call():
				await _walk(Vector3(p.x, 0, p.y), 1.5, 12.0, func() -> bool: return seen.call() or _flat(player.global_position, Vector3(p.x, 0, p.y)) < 1.6, side == 1)
	if not await _walk(gray.call("hollow"), 2.0, 25.0, seen, side == 1):
		_wrong("she was never met: state %s, at hand %s | %s" % [gray.get("state"), gray.call("_at_hand"), _why()])
		return
	await _wait(3.0)
	_say("met. card '%s', prompt '%s', gifts %s" % [_word(), _prompt(), gray.call("gifts")])
	# With nothing to give: E all over the place.
	for it: StringName in [&"daffodil", &"apple", &"carrot"]:
		inv.call("remove", it, int(inv.call("count", it)))
	var had := films.size()
	await _walk(gray.call("hollow"), 1.5, 8.0, Callable(), true)
	await _wait(3.0, Callable(), true)
	if films.size() > had:
		_wrong("a film for an empty hoof: %s" % [films.slice(had)])
	_say("empty-hoofed: prompt '%s', card '%s', told what she wants %s" % [_prompt(), _word(), gray.get("_told")])
	# Left half way, and a load in between.
	await _walk(Vector3(63.9, 0, 39.0), 2.0, 25.0)
	_say("saved: %s" % ranch.call("save_game"))
	await _in()
	gray = ranch.get("_gray")
	inv = gs.get("inventory")
	_say("loaded, card '%s'" % _word())
	for give in 2:
		var w: Array = gray.call("want")
		inv.call("add", w[1], 2)
		_put(_start(gray.call("hollow"), side, false), gray.call("hollow"))
		await _wait(1.0)
		await _walk(gray.call("hollow"), 2.0, 30.0)
		var ready := await _wait(8.0, func() -> bool: return _prompt() != "")
		_say("with %s: prompt '%s' (%s), state %s" % [w[2], _prompt(), ready, gray.get("state")])
		had = films.size()
		await _tap()
		if not await _wait(5.0, func() -> bool: return Cinematic.is_playing()):
			_wrong("she does not take %s: offer '%s' state %s | %s" % [w[2], gray.call("offer", player.global_position, inv), gray.get("state"), _why()])
			return
		await _wait(60.0, func() -> bool: return not Cinematic.is_playing(), side == 1)
		_say("given: gifts %s, %s left %s, state %s, card '%s', you %s" % [gray.call("gifts"), w[2], inv.call("count", w[1]), gray.get("state"), _word(), player.global_position.snappedf(0.1)])
		if int(gray.call("gifts")) != give + 1:
			_wrong("one gift given, %s counted" % [gray.call("gifts")])
		ranch.call("sleep_till_dawn")
		await _wait(10.0)
		await _calm()
		_say("the next morning: card '%s'" % _word())
	# And the jar.
	story.call("set_flag", "color_jar")
	gray.call("jar_changed")
	await _wait(2.0)
	_say("with the jar: card '%s'" % _word())
	_put(_start(gray.call("hollow"), side, false), gray.call("hollow"))
	await _walk(gray.call("hollow"), 2.0, 30.0)
	await _wait(5.0, func() -> bool: return _prompt() != "")
	_say("prompt '%s'" % _prompt())
	await _tap()
	if not await _wait(5.0, func() -> bool: return Cinematic.is_playing()):
		_wrong("the jar is not taken")
		return
	await _wait(60.0, func() -> bool: return not Cinematic.is_playing(), side == 1)
	_say("whole %s, card '%s'" % [gray.call("whole"), _word()])
