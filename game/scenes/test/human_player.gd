extends RefCounted
## SOMEBODY PLAYING A PONY'S GAME (owner 2026-12-24: "you play it like a robot and just go straight for things, but
## that's not how it works in reality, and we have to move around things, and there's a lot of things invisible to
## us that we're working around"). Real keys (test_input/real_input.gd), the real camera, the real ranch.
##
## The game's own bot(true) says what somebody who understood would be after. All this may do is want that, late:
## - it knows of a thing once it has been on the screen, in the open (sees()), and turns to look for it otherwise;
## - it notices a change after `react` seconds, and is `slip` seconds out on a jump or a press it saw coming;
## - it runs in the eight ways of the keyboard, by the camera, and turns that with a hand (too far, then back);
## - at first it does not know the game: it walks up to her, stands about, does it wrong (bot(false)), the longer the
##   less of her show it saw; now and then it picks the wrong one, or looks away;
## - it goes round what it can SEE. What is solid and not drawn it runs into, and that is written down.
## run by human_games.gd.
const RI := preload("res://test_input/real_input.gd")
const CharGame := preload("res://char_games/char_game.gd")
const OpenGround := preload("res://world/open_ground.gd")

## react (s), turn (rad/s), slip (s), learn (s of play before the penny drops, her show seen), wrong (how often it picks
## the wrong one), lapse (s between looking away), lead (how much of a moving thing's way it allows for)
const SKILLS := {
	&"new": {"react": 0.5, "turn": 2.6, "slip": 0.13, "learn": 3.5, "wrong": 0.3, "lapse": 22.0, "lead": 0.35, "stop": 0.6, "arc": 0.6},
	&"usual": {"react": 0.36, "turn": 3.8, "slip": 0.08, "learn": 1.6, "wrong": 0.14, "lapse": 45.0, "lead": 0.65, "stop": 0.45, "arc": 0.4},
	&"good": {"react": 0.25, "turn": 5.5, "slip": 0.04, "learn": 0.4, "wrong": 0.03, "lapse": INF, "lead": 0.9, "stop": 0.35, "arc": 0.18},
}
## Games where you choose one of several (a wrong choice is a real one there).
const CHOOSE: Array[StringName] = [&"trixie", &"lyra", &"cheerilee", &"mane_allgood", &"starlightglimmer", &"sweetiebelle",
	&"redheart", &"maudpie"]
## A press or a jump that answers something that happens (the rest are seen coming): late by `react`, less what the
## bot itself waits.
const ANSWERS := {&"carrottop": 0.15, &"spitfire": 0.2}

var kind: StringName = &"usual"
var k: Dictionary = SKILLS[&"usual"]
var rng := RandomNumberGenerator.new()
var id: StringName
var game: CharGame
var pony: Node3D
var player: CharacterBody3D
var rig: Node3D
var tree: SceneTree

var now := 0.0
var log := {}

var _past: Array = []
var _keys := {}
var _yaw_v := 0.0
var _pitch_v := 0.0
var _look_yaw := NAN
var _show_t := 0.0
var _show_seen := 0.0
var _learnt := false
var _learn_at := 0.0
var _seen_at := {}
var _last_seen := -10.0
var _was_to := Vector3.INF
var _wrong_t := 0.0
## Somebody who has just had one wrong looks twice at the next.
var _sure := 0.0
var _away_t := 0.0
var _next_away := 0.0
var _away_yaw := 0.0
var _side := 1.0
var _side_t := 0.0
var _push_t := 0.0
var _was := Vector3.INF
var _press_in := -1.0
var _press_was := false
var _jump_in := -1.0
var _jump_was := false
var _tap := 0.0
var _hop := 0.0
var _misses := 0
var _best := 0
var _idle := 0.0
var _seek_way := 1.0
var _seek_t := 0.0
var _look_t := 0.0
var _saw := true
var _asked := ""
var _asked_to := Vector3.INF
var _told_at := 0.0
var _told_was := 0.0
var _bow := 0.0
var _coast := 0.0
var _on := true
var _heading := Vector3.ZERO
var _arrived := false
var _short := 0.0


## Its own map of what is drawn (tools/open_ground.py), so that what it sees does not hang on what the game's says.
static var _map := PackedByteArray()


static func eyes_map(path: String) -> void:
	_map = FileAccess.get_file_as_bytes(path) if path != "" else PackedByteArray()


static func _room(x: float, z: float) -> float:
	if _map.is_empty():
		return OpenGround.room(x, z)
	var i := floori((x - OpenGround.CORNER.x) / OpenGround.CELL)
	var j := floori((z - OpenGround.CORNER.y) / OpenGround.CELL)
	return INF if i < 0 or j < 0 or i >= OpenGround.W or j >= OpenGround.H else _map[j * OpenGround.W + i] * 0.1


static func _clear(a: Vector3, b: Vector3, wide: float) -> bool:
	var n := ceili(CharGame.flat(a, b) / 0.5)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		if _room(p.x, p.z) < wide:
			return false
	return true


func start(skill: StringName, who: StringName, g: Node3D, seed_at: int) -> void:
	kind = skill
	k = SKILLS[skill]
	id = who
	game = g
	if g is CharGame:
		g.missed.connect(_on_missed)
	rng.seed = seed_at
	_next_away = rng.randf_range(0.5, 1.5) * float(k.lapse)
	_side = 1.0 if rng.randf() < 0.5 else -1.0
	log = {"clear": -1.0, "won": -1.0, "hidden": 0.0, "off": 0.0, "stuck": 0, "stuck_s": 0.0, "on": {}, "idle": 0.0,
		"by": {}, "why": {}, "fails": [], "shows": 0.0, "walk": 0.0, "dead": 0.0, "watch": 0.0, "warn": [], "lens_in": 0.0, "lens_by": {}, "pinned": 0.0, "asks": 0.0}


## GOES OFF HALF WAY (its phone, a pretty rock) at `leave_at` s of play for `leave_for` s, `LEAVE_FAR` m off, and comes back.
const LEAVE_FAR := 22.0
var leave_at := INF
var leave_for := 9.0
var left_to := Vector3.INF


## Truth when it left and when it was back: could it get away, and was her game still there?
func _leaving(dt: float) -> bool:
	if game.play_t < leave_at and left_to == Vector3.INF or leave_for <= 0.0:
		return false
	if left_to == Vector3.INF:
		var best := -INF
		for i in 16:
			var a := TAU * i / 16.0
			var q := player.global_position + Vector3(cos(a), 0, sin(a)) * LEAVE_FAR
			var n := (4.0 if _clear(player.global_position, q, 0.5) else 0.0) + minf(_room(q.x, q.z), 2.0)
			if n > best:
				best = n
				left_to = q
		log["left_from"] = player.global_position
	leave_for -= dt
	_go(left_to, 1.0, dt)
	_look_at(left_to)
	log["left_far"] = maxf(float(log.get("left_far", 0.0)), CharGame.flat(player.global_position, log.left_from))
	return true


func let_go() -> void:
	for a: StringName in _keys:
		if _keys[a]:
			RI.release(a)
	_keys.clear()


func _key(a: StringName, on: bool) -> void:
	if bool(_keys.get(a, false)) == on:
		return
	_keys[a] = on
	if on:
		RI.press(a)
	else:
		RI.release(a)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func tick(dt: float) -> void:
	now += dt
	_tap -= dt
	_hop -= dt
	if _tap <= 0.0:
		_key(&"interact", false)
	if _hop <= 0.0:
		_key(&"jump", false)
	if game.phase == &"show":
		_watch(dt)
	elif not _leaving(dt):
		_play(dt)
		# (The button is up, and it is not for anything there is to do in her game: it only sets her show going again.)
		log.asks += dt if game.can_ask() else 0.0
	_bumps(dt)
	_lens_check(dt)
	_turn(dt)


## IS THE LENS IN SOMETHING (a wall, a bush, the hill)? Five times a second; the seconds, and in what.
var _lens_next := 0.0


func _lens_check(dt: float) -> void:
	_lens_next -= dt
	if _lens_next > 0.0 or _cam() == null:
		return
	_lens_next = 0.2
	var sh := SphereShape3D.new()
	sh.radius = 0.14
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = DRAWN
	q.transform = Transform3D(Basis(), _cam().global_position)
	var by := ""
	for hit in player.get_world_3d().direct_space_state.intersect_shape(q, 1):
		by = String((hit.collider as Node).get_meta(&"drawn", "?"))
	var c := _cam().global_position
	if by == "" and game.world != null and c.y < game.ground(c.x, c.z) + 0.05:
		by = "the ground"
	if by != "":
		log.lens_in += 0.2
		log.lens_by[by] = snappedf(float(log.lens_by.get(by, 0.0)) + 0.2, 0.1)


# --- her show ----------------------------------------------------------------------------

func _watch(dt: float) -> void:
	_past.clear()
	if game.waiting():
		log.walk += dt
		# Over to her, or looking for her.
		if sees(pony.global_position + Vector3(0, 0.9, 0)):
			_last_seen = now
		if now - _last_seen < 4.0:
			_go(pony.global_position, 2.2, dt)
			_look_at(pony.global_position)
		else:
			_go(pony.global_position, 2.2, dt)
			_seek(dt)
		return
	_show_t += dt
	var at := game.demo_focus()
	if at != Vector3.INF and sees(at):
		_show_seen += dt
	# Stops to look, a step or two late; the new ones drift.
	var d := CharGame.flat(player.global_position, pony.global_position)
	if _show_t < float(k.react) or kind == &"new" and d > 6.0 and _show_t < 1.6:
		_go(pony.global_position, 3.0, dt)
	else:
		_stand()
	_look_yaw = NAN


# --- play --------------------------------------------------------------------------------

func _play(dt: float) -> void:
	var play: float = game.play_t
	if _learn_at == 0.0:
		var seen := clampf(_show_seen / maxf(_show_t, 0.1), 0.0, 1.0)
		log.shows = seen
		# Half a show is half an idea.
		_learn_at = float(k.learn) * rng.randf_range(0.7, 1.3) + (1.0 - seen) * 7.0 * (float(k.react) / 0.36)
	_learnt = play >= _learn_at
	_tally(play)
	if game.misses > _misses:
		_misses = game.misses
		# How long there was to see what was wanted before it was too late for it.
		# (What it wants after the miss is new in the same tick: the one before is meant.)
		var warn := now - (_told_at if now - _told_at > 0.05 else _told_was)
		var why := _cause(warn)
		log.why[why] = int(log.why.get(why, 0)) + 1
		log.fails.append("%.0fs %s at %s (%.2f s of warning, %.1f m, turned %d, unseen %.1f)" % [play, why, _called, warn, _told_far, _told_turn, _unseen])
		if _wrong_t <= 0.0 and _learnt:
			log.warn.append(snappedf(warn, 0.01))
		_wrong_t = 0.0
		# A mistake teaches.
		_learn_at = minf(_learn_at, play + 1.0)
	# What there is to do now, and what of it has got through.
	var b: Dictionary = game.bot(true)
	# (A thing that moves is the same thing; one that is suddenly somewhere else, or a press, is new.)
	var ask := "%s %s" % [bool(b.get("act", false)), bool(b.get("jump", false))]
	var ask_to: Vector3 = b.get("to", Vector3.INF)
	if ask != _asked or (ask_to == Vector3.INF) != (_asked_to == Vector3.INF) or ask_to != Vector3.INF and CharGame.flat(ask_to, _asked_to) > 2.0:
		_told_was = _told_at
		_told_at = now
		_unseen_was = _unseen
		_unseen = 0.0
		_told_far = CharGame.flat(ask_to, player.global_position) if ask_to != Vector3.INF else 0.0
		_told_turn = 0.0
		if _told_far > 1.0:
			var d := _flat(ask_to - rig.global_position)
			_told_turn = absf(rad_to_deg(angle_difference(rig.global_rotation.y, atan2(-d.x, -d.z))))
	_asked = ask
	_asked_to = ask_to
	# (Told afresh: what it saw of the last telling is no use.)
	if b.has("tell") and not _telling:
		_tell_t = 0.0
		_tell_seen = 0.0
	_telling = b.has("tell")
	_past.append([now, b])
	var late: Dictionary = b
	while _past.size() > 1 and now - float(_past[0][0]) > float(k.react):
		late = _past.pop_front()[1]
	if _past.size() > 1 and late == b:
		late = _past[0][1]
	_quiet(b, dt)
	if _wrong_t > 0.0:
		_wrong_t -= dt
		late = game.bot(false)
		b = late
	elif not _learnt:
		# It goes to her, or does what looks like it, or stands and looks.
		var stage := int(play / 1.4) % 3
		if stage == 0:
			late = {"to": pony.global_position, "act": true}
			b = late
		elif stage == 1:
			late = game.bot(false)
			b = late
		else:
			late = {}
			b = {}
	var to: Vector3 = late.get("to", Vector3.INF)
	var to_now: Vector3 = b.get("to", Vector3.INF)
	if to != Vector3.INF and to_now != Vector3.INF and to.distance_to(to_now) < 2.0:
		# (Something moving: it runs for where it will be, near enough.)
		to = to.lerp(to_now, float(k.lead))
	# A new thing to go to.
	if to != Vector3.INF and (_was_to == Vector3.INF or to.distance_to(_was_to) > 2.0):
		if id in CHOOSE and _wrong_t <= 0.0 and now > _sure and _learnt and rng.randf() < float(k.wrong) * _unsure() and to.distance_to(player.global_position) > 1.0:
			# (Which bush is an idea it has to get over; which way to lean, it feels at once.)
			_wrong_t = 0.6 if game.riding else 3.0
			_sure = now + 9.0
		_last_seen = minf(_last_seen, now - 0.3)
		_arrived = false
	if to != Vector3.INF:
		_was_to = to
	_look_t -= dt
	var eyes: Vector3 = late.get("eyes", late.get("look", Vector3.INF))
	if _look_t <= 0.0:
		_look_t = 0.12
		var what := to_now if to_now != Vector3.INF else eyes
		if what != Vector3.INF and CharGame.flat(what, player.global_position) > 2.5:
			_on = on_screen(what + Vector3(0, 0.4, 0))
			_saw = _on and (clear_to(what + Vector3(0, 0.4, 0)) or clear_to(what + Vector3(0, 1.3, 0)))
			if _saw:
				_last_seen = now
				_seen_at[_cell(what)] = now
		else:
			_on = true
			_saw = true
			_last_seen = now
	if game.riding:
		# (Carried, it leans: where to is no place to look for.)
		_on = true
		_saw = true
		_last_seen = now
	if not _on or not _saw:
		_unseen += dt
	if not _on:
		log.off += dt
	elif not _saw:
		log.hidden += dt
		log.by[_behind] = snappedf(float(log.by.get(_behind, 0.0)) + dt, 0.01)
	# Eyes off it for a moment.
	if now > _next_away and _away_t <= 0.0:
		_next_away = now + rng.randf_range(0.6, 1.4) * float(k.lapse)
		_away_t = rng.randf_range(0.4, 1.0)
		_away_yaw = rig.global_rotation.y + rng.randf_range(-0.9, 0.9)
	if _away_t > 0.0:
		_away_t -= dt
		_look_yaw = _away_yaw
		_stand()
		return
	# Known: seen lately, or seen there before (a thing that stands still is not forgotten).
	var known := to == Vector3.INF or now - _last_seen < 2.5 or _seen_at.has(_cell(to)) \
		or CharGame.flat(to, player.global_position) < 3.0
	if not known:
		_seek(dt)
		_stand()
		return
	if to == Vector3.INF:
		_stand()
	else:
		_go(to, float(k.stop), dt)
	if eyes != Vector3.INF:
		_look_at(eyes, true)
	elif to != Vector3.INF and CharGame.flat(to, player.global_position) > 2.2:
		_look_at(to)
	else:
		_look_yaw = NAN
	_presses(b, late, to, dt)


## WHY IT WENT WRONG, by what there was to go by from the moment it was wanted: it took the wrong one, had not
## understood yet, was looking elsewhere, could not have been there in time (by its own reaction, the turn of its head
## and a straight run), could have but did not see it, was held up by something, or it is its own clumsiness.
func _cause(warn: float) -> String:
	if _wrong_t > 0.0:
		return "chose wrong"
	if not _learnt:
		return "not clear yet"
	if _away_t > 0.0:
		return "looked away"
	var least := float(k.react) + maxf(0.0, deg_to_rad(_told_turn) - 0.6) / float(k.turn) + maxf(0.0, _told_far - 1.0) / 5.2
	if warn < least:
		return "no time"
	if _unseen > 0.4 * warn or not _saw or not _on:
		return "behind you" if _told_turn > 75.0 else "could not see it"
	return "stuck" if _push_t > 0.25 or _side_t > 0.0 else "clumsy"


## Which line of her game said so.
func _on_missed() -> void:
	_called = "?"
	for bt in Engine.capture_script_backtraces(false):
		for i in bt.get_frame_count():
			var f := bt.get_frame_file(i).get_file()
			if bt.get_frame_file(i).contains("char_games/") and f != "char_game.gd":
				_called = "%s:%d" % [bt.get_frame_function(i), bt.get_frame_line(i)]
				return


var _called := ""
var _told_far := 0.0
var _told_turn := 0.0
var _unseen := 0.0
var _unseen_was := 0.0


## Out of what it was shown (which hat, which reeds): half as often wrong if it saw all of it, twice if it saw nothing.
func _unsure() -> float:
	return 1.0 if _tell_t < 0.1 else lerpf(2.0, 0.5, _tell_seen / _tell_t)


var _telling := false
var _tell_t := 0.0
var _tell_seen := 0.0


func _presses(b: Dictionary, late: Dictionary, to: Vector3, dt: float) -> void:
	# A press that has its moment is the bot's, late or a little out; one that does not is made when the button shows.
	var want := bool(b.get("act", false))
	if want and not _press_was and _press_in < 0.0:
		_press_in = maxf(0.0, float(k.react) - float(ANSWERS[id])) if id == &"carrottop" and _timed() \
			else absf(rng.randfn(0.0, float(k.slip)))
	_press_was = want
	if _press_in >= 0.0:
		_press_in -= dt
		if _press_in < 0.0:
			_do_press()
	elif late.has("act") and to != Vector3.INF and not _timed() \
			and game.can_act() and CharGame.flat(to, player.global_position) < 1.3 and _tap < -float(k.react) - 0.15:
		_do_press()
	elif not _learnt and game.can_act() and _tap < -0.8:
		_do_press()
	var jump := bool(b.get("jump", false))
	if jump and not _jump_was and _jump_in < 0.0 and _hop < -0.1:
		_jump_in = maxf(0.0, float(k.react) - float(ANSWERS[id])) if ANSWERS.has(id) else absf(rng.randfn(0.0, float(k.slip)))
	_jump_was = jump
	if _jump_in >= 0.0:
		_jump_in -= dt
		if _jump_in < 0.0:
			_key(&"jump", true)
			_hop = 0.14


## Is there a right moment for the press on offer (else it is made as soon as the button shows)?
func _timed() -> bool:
	match id:
		&"berrypunch", &"scootaloo":
			return true
		&"braeburn":
			return game.get(&"part_now") == &"ball"
		&"pinkiepie":
			return game.get(&"stage") == &"cannon" and game.get(&"shot") == &"aim"
		&"carrottop":
			return int(game.get(&"cur")) >= 0
	return false


## What E would do here, if it is not to be done (human_days.gd: a ride off the map).
var veto := Callable()


func _do_press() -> void:
	if _tap > -0.12 or veto.is_valid() and bool(veto.call()):
		return
	_key(&"interact", true)
	_tap = 0.1


func _tally(play: float) -> void:
	var n: int = game._tally()
	if n > _best and float(log.clear) < 0.0 and _wrong_t <= 0.0:
		log.clear = play
	_best = maxi(_best, n)
	if game.won and float(log.won) < 0.0:
		log.won = play
		if float(log.clear) < 0.0:
			log.clear = play


## How long at a time there is nothing for you to do. Holding still because she looks is something to do ("still");
## so is a thing you must keep your eye on ("watch"), but that is counted by itself.
func _quiet(b: Dictionary, dt: float) -> void:
	var to: Vector3 = b.get("to", Vector3.INF)
	if b.has("tell"):
		_tell_t += dt
		if sees(b.tell):
			_tell_seen += dt
	if bool(b.get("watch", false)):
		log.watch += dt
	var busy := bool(b.get("still", false)) or bool(b.get("watch", false)) or to != Vector3.INF and CharGame.flat(to, player.global_position) > 0.5 or bool(b.get("act", false)) or bool(b.get("jump", false)) \
		or b.has("look") and id == &"twilight"
	_idle = 0.0 if busy else _idle + dt
	log.idle = maxf(log.idle, _idle)
	if not busy:
		log.dead += dt


# --- eyes --------------------------------------------------------------------------------

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / 1.5), roundi(p.z / 1.5))


func _cam() -> Camera3D:
	return tree.root.get_camera_3d()


func on_screen(p: Vector3) -> bool:
	var cam := _cam()
	if cam == null or cam.is_position_behind(p):
		return false
	var at := cam.unproject_position(p)
	var size := cam.get_viewport().get_visible_rect().size
	return Rect2(Vector2.ZERO, size).grow(-size.y * 0.02).has_point(at)


func sees(p: Vector3) -> bool:
	return on_screen(p) and clear_to(p)


## Nothing solid between the lens and it, and nothing drawn (by its triangles, not its box).
func clear_to(p: Vector3) -> bool:
	var from := _cam().global_position
	var way := p - from
	if way.length() < 1.5:
		return true
	var end := p - way.normalized() * minf(0.9, way.length() * 0.3)
	var by := drawn_on(from, end)
	if by != "":
		_behind = by
	return by == ""


## THE VALLEY AS IT IS DRAWN, for its eyes: headless there is nothing to ask (the many-at-once meshes do not even know
## where they stand), so what ground_dump.gd wrote with a screen on is stood up as shapes nobody can bump into.
const DRAWN := 1 << 20
static var _tris := {}


static func stand_up_drawn(dir: String, host: Node3D) -> int:
	var f := FileAccess.open(dir.path_join("faces.bin"), FileAccess.READ)
	if f == null:
		return 0
	var names := FileAccess.get_file_as_string(dir.path_join("names.tsv")).split("\n")
	var n := 0
	while f.get_position() < f.get_length():
		var idn := f.get_32()
		var nf := f.get_32()
		var na := f.get_32()
		var faces := f.get_buffer(nf * 12).to_vector3_array()
		var at := f.get_buffer(na * 48).to_float32_array()
		var own := names[idn].get_slice("\t", 0)
		var mesh := names[idn].get_slice("\t", 1).get_file().get_basename()
		var low := (own + mesh).to_lower()
		var skip := false
		for w: String in ["/rnl/ground", "backdrop", "valleyframe", "sky", "cloud", "water", "terrain", "veil", "pebble", "petal", "grass", "underlay",
				"flower", "marquee", "decal"]:
			skip = skip or low.contains(w)
		if skip or nf == 0:
			continue
		var box := AABB(faces[0], Vector3.ZERO)
		for v in faces:
			box = box.expand(v)
		var shapes := {}
		for i in na:
			var o := i * 12
			var tf := Transform3D(Basis(Vector3(at[o], at[o + 1], at[o + 2]), Vector3(at[o + 3], at[o + 4], at[o + 5]), Vector3(at[o + 6], at[o + 7], at[o + 8])),
				Vector3(at[o + 9], at[o + 10], at[o + 11]))
			if (tf * box).size.y < 0.5 or absf(tf.origin.x) > 260.0 or absf(tf.origin.z) > 260.0:
				continue
			var scale := tf.basis.get_scale()
			var key := scale.snapped(Vector3.ONE * 0.0005)
			if not shapes.has(key):
				var by := PackedVector3Array()
				by.resize(faces.size())
				for v in faces.size():
					by[v] = faces[v] * scale
				var sh := ConcavePolygonShape3D.new()
				sh.backface_collision = true
				sh.set_faces(by)
				shapes[key] = sh
			var body := StaticBody3D.new()
			body.collision_layer = DRAWN
			body.collision_mask = 0
			body.set_meta(&"drawn", mesh if own.contains("@") and mesh != "" else own.get_slice("[", 0).trim_prefix("/"))
			var cs := CollisionShape3D.new()
			cs.shape = shapes[key]
			body.add_child(cs)
			body.transform = Transform3D(tf.basis.orthonormalized(), tf.origin)
			host.add_child(body)
			n += 1
	return n


## The nearest thing drawn on the way from a to b, "" if there is none: the valley, the lie of the land, what her game
## has set about.
func drawn_on(a: Vector3, b: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(a, b, DRAWN | CollisionLayers.TERRAIN)
	q.hit_back_faces = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var n := hit.collider as Node
		if n.has_meta(&"drawn"):
			return String(n.get_meta(&"drawn"))
		# (The ground itself; a house on its layer is in the drawn ones too.)
		if (hit.normal as Vector3).y > 0.3:
			return "the ground"
	if is_instance_valid(game):
		for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or m.skin != null or m.mesh is SphereMesh:  # (a shield: you see through it)
				continue
			if not (m.global_transform * m.mesh.get_aabb()).intersects_segment(a, b):
				continue
			var tm := _tri(m.mesh)
			if tm == null or _hits(tm, m.global_transform, a, b):
				return "her " + String(m.get_parent().name if String(m.name).begins_with("@") else m.name)
	return ""


func _tri(m: Mesh) -> TriangleMesh:
	if not _tris.has(m):
		_tris[m] = m.generate_triangle_mesh()
	return _tris[m]


func _hits(tm: TriangleMesh, tf: Transform3D, a: Vector3, b: Vector3) -> bool:
	if absf(tf.basis.determinant()) < 1e-9:
		return false
	var inv := tf.affine_inverse()
	return not tm.intersect_segment(inv * a, inv * b).is_empty()


# --- a hand on the mouse --------------------------------------------------------------------

func _look_at(p: Vector3, close := false) -> void:
	var d := _flat(p - rig.global_position)
	if d.length() < 0.6:
		_look_yaw = NAN
		return
	var yaw := atan2(-d.x, -d.z)
	var off := absf(angle_difference(rig.global_rotation.y, yaw))
	# Near enough the middle is left alone; once begun, it is brought all the way round.
	# (On the run it steers by it: forward, and the hand keeps the thing in the middle.)
	var far := _flat(p - player.global_position).length() > 3.0 and bool(_keys.get(&"move_forward", false))
	if off > (0.12 if close or far else 0.4) or not is_nan(_look_yaw) and off > 0.08:
		_look_yaw = yaw
	elif off < 0.08:
		_look_yaw = NAN
	_pitch_to = NAN
	if id == &"twilight":
		_look_yaw = yaw
		_pitch_to = rad_to_deg(atan2(p.y - _cam().global_position.y, _flat(p - _cam().global_position).length()))


var _pitch_to := NAN
## What it last could not see past.
var _behind := ""


## Round one way, then the other, for something not in sight.
func _seek(dt: float) -> void:
	_seek_t += dt
	if _seek_t > 2.6:
		_seek_t = 0.0
		_seek_way = -_seek_way if rng.randf() < 0.4 else _seek_way
	_look_yaw = rig.global_rotation.y + _seek_way * (0.9 if fmod(_seek_t, 1.3) < 0.9 else 0.0)


func _turn(dt: float) -> void:
	if bool(rig.call("is_framing")):
		_yaw_v = 0.0
		return
	var top := float(k.turn)
	var err := 0.0 if is_nan(_look_yaw) else angle_difference(rig.global_rotation.y, _look_yaw)
	# (A little under-damped: a hand goes past and comes back.)
	_yaw_v += (err * 60.0 - _yaw_v * 9.5) * dt
	_yaw_v = clampf(_yaw_v, -top, top)
	var up := 0.0
	if not is_nan(_pitch_to):
		var e := deg_to_rad(_pitch_to - float(rig.call("get_look_pitch_degrees")))
		_pitch_v = clampf(_pitch_v + (e * 60.0 - _pitch_v * 9.5) * dt, -top * 0.7, top * 0.7)
		up = _pitch_v * dt
	# (What a mouse motion comes to: headless there is no mouse to catch.)
	rig.call("add_look_delta", -_yaw_v * dt, -up)


# --- hooves -------------------------------------------------------------------------------

func _stand() -> void:
	_steer(Vector3.ZERO)


func _go(to: Vector3, stop: float, dt: float) -> void:
	var d := _flat(to - player.global_position)
	# Stood there and nothing comes of it: a step nearer.
	_short = _short + dt if (_arrived or _short > 0.45) and d.length() > 0.15 else 0.0
	if _short > 0.45:
		_arrived = false
		stop = 0.12
		if _short > 0.9:
			_short = 0.0
	if d.length() < stop * (1.5 if _arrived else 1.0) and not game.riding:
		if not _arrived:
			# (The keys are let go a moment late: a step past it.)
			_coast = rng.randf_range(0.1, 0.45) * float(k.react)
		_arrived = true
		_coast -= dt
		if _coast <= 0.0:
			_stand()
		return
	_arrived = false
	var way := d.normalized()
	# NOBODY WALKS A RULED LINE: out to one side, and in again as it comes near.
	if CharGame.flat(_bow_for, to) > 2.0:
		_bow_for = to
		_bow = rng.randf_range(-1.0, 1.0) * float(k.arc)
	if not game.riding:
		way = way.rotated(Vector3.UP, _bow * smoothstep(1.5, 7.0, d.length()))
	if not game.riding and d.length() > 2.5:
		# Something big in the way that it can see: round it, as it would plan it (by what is drawn, not what is solid).
		_plan_t -= dt
		if _plan_t <= 0.0 or CharGame.flat(_plan_for, to) > 2.0:
			_plan_t = 0.6
			_plan_for = to
			_plan = Vector3.INF if _clear(player.global_position, to - way * 0.8, 0.4) else _about(player.global_position, to)
		if _plan != Vector3.INF:
			if CharGame.flat(_plan, player.global_position) < 0.8:
				_plan_t = 0.0
			else:
				way = _flat(_plan - player.global_position).normalized()
	if _side_t > 0.0:
		_side_t -= dt
		way = way.rotated(Vector3.UP, 1.25 * _side)
	elif not game.riding:
		way = _round(way, minf(d.length(), 2.4))
	_steer(way)


var _bow_for := Vector3.INF
var _plan := Vector3.INF
var _plan_for := Vector3.INF
var _plan_t := 0.0


## The first bend of a way round what is drawn, on a grid of metres.
func _about(a: Vector3, b: Vector3) -> Vector3:
	var lo := Vector2i(floori(minf(a.x, b.x)) - 10, floori(minf(a.z, b.z)) - 10)
	var hi := Vector2i(ceili(maxf(a.x, b.x)) + 10, ceili(maxf(a.z, b.z)) + 10)
	if hi.x - lo.x > 70 or hi.y - lo.y > 70:
		return Vector3.INF
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(lo, hi - lo + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var from := Vector2i(roundi(a.x), roundi(a.z))
	var to := Vector2i(roundi(b.x), roundi(b.z))
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if _room(x, z) < 0.6 and maxi(absi(x - from.x), absi(z - from.y)) > 1 and maxi(absi(x - to.x), absi(z - to.y)) > 1:
				grid.set_point_solid(Vector2i(x, z))
	var ids := grid.get_id_path(from, to, true)
	var best := Vector3.INF
	for i in range(1, ids.size()):
		var p := Vector3(ids[i].x, 0, ids[i].y)
		if best != Vector3.INF and not _clear(a, p, 0.45):
			break
		best = p
	return best


## Round what can be seen to be there.
func _round(way: Vector3, far: float) -> Vector3:
	if far < 1.0:
		return way
	var here := player.global_position
	for a: float in [0.0, 0.45, -0.45, 0.85, -0.85, 1.3, -1.3]:
		var w := way.rotated(Vector3.UP, a * _side)
		var ok := true
		for s: float in [0.8, 1.6, 2.4]:
			if s > far + 0.3:
				break
			var p := here + w * s
			ok = ok and _room(p.x, p.z) > 0.4
		if ok:
			var q := PhysicsRayQueryParameters3D.create(here + Vector3(0, 0.7, 0), here + Vector3(0, 0.7, 0) + w * minf(far, 1.8), CollisionLayers.PONY | CollisionLayers.PROPS)
			q.exclude = [player.get_rid()]
			var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
			# (It goes round somepony, and round a prop if it is one that is drawn.)
			ok = hit.is_empty() or not (hit.collider is CharacterBody3D) and drawn_on(here + Vector3(0, 0.7, 0), (hit.position as Vector3) + w * 0.4) == ""
		if ok:
			return w
	return way


## The nearest of the eight ways the keys go, by the camera that is on.
func _steer(way: Vector3) -> void:
	if way.length() < 0.1:
		_heading = Vector3.ZERO
		for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
			_key(a, false)
		return
	var bas: Basis = player.call("_movement_basis")
	var x := way.dot(bas.x)
	var z := way.dot(-bas.z)
	var a := roundf(atan2(x, z) / (PI / 4.0)) * (PI / 4.0)
	# (Not from one key to the next and back on every tick.)
	if _heading != Vector3.ZERO and absf(angle_difference(_heading.y, atan2(x, z))) < 0.55:
		a = _heading.y
	_heading = Vector3(1, a, 0)
	_key(&"move_forward", cos(a) > 0.3)
	_key(&"move_back", cos(a) < -0.3)
	_key(&"move_right", sin(a) > 0.3)
	_key(&"move_left", sin(a) < -0.3)


## Pushing and getting nowhere: against what, and is it drawn?
func _bumps(dt: float) -> void:
	var here := player.global_position
	var pushing := bool(_keys.get(&"move_forward", false)) or bool(_keys.get(&"move_back", false)) or bool(_keys.get(&"move_left", false)) \
		or bool(_keys.get(&"move_right", false))
	var moved := CharGame.flat(here, _was) / dt if _was != Vector3.INF else 9.0
	_was = here
	if not pushing or game.riding or moved > 1.3 or player.get(&"carried") != Vector3.INF:
		_push_t = maxf(0.0, _push_t - dt * 2.0)
		return
	_push_t += dt
	log.stuck_s += dt
	if _push_t < 0.35:
		return
	_push_t = 0.0
	_side = -_side
	_side_t = rng.randf_range(0.4, 0.9)
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		if absf(c.get_normal().y) > 0.6 or not (c.get_collider() is Node):
			continue
		var n := c.get_collider() as Node
		var hit := c.get_position()
		var from := Vector3(here.x, hit.y, here.z)
		var seen := ""
		if n is CharacterBody3D:
			seen = "pony"
		else:
			for up: float in [0.0, 0.35, 0.8]:
				var w := _flat(hit - here).normalized() * 0.95
				for turn: float in [0.0, 0.5, -0.5]:
					if seen == "":
						seen = drawn_on(from + Vector3(0, up, 0), from + Vector3(0, up, 0) + w.rotated(Vector3.UP, turn))
		var named := _name(n) + ("" if n is CharacterBody3D else (" = " + seen if seen != "" else " NOT DRAWN")) + " @%.0f,%.0f" % [hit.x, hit.z]
		log.on[named] = int(log.on.get(named, 0)) + 1
		log.stuck += 1
		return


func _name(n: Node) -> String:
	if n is CharacterBody3D:
		return "pony"
	var parts: Array[String] = []
	var p := n
	while p != null and parts.size() < 3 and p != tree.root:
		var s := String(p.name)
		if not s.begins_with("@"):
			parts.push_front(s)
		p = p.get_parent()
	return "/".join(parts)
