extends "res://test_input/playthrough_input.gd"
## THE NAIVE PLAYER and THE SKIPPER (OVERHAUL.md 4b). A new game from the title screen, played
## by a bot that knows nothing about the solution. It has the real-input hands of the
## playthrough brain (every action an InputEvent through RealInput), but none of its knowledge:
## no story flags, no ending, no list of chores. It DECIDES only from what a person sees:
##
##   the objective card's words       HUD/ObjectiveCard words(), ranch.current_objective()
##   the compass and sparkle trail    ranch.guide_target(), which both of them point at
##   the HUD prompt and tip           hud.prompt_text(), hud_tip()
##   an open menu                     the visible Buttons and clickable rows, and their words
##   toasts                           hud.toast_text()
##   ponies on screen                 in the camera frustum, within 50 m, not behind a wall
##   buildings on screen              the same test, for landmarks to explore toward
##
##   --mode=naive     reads every line at 18 characters a second, and every letter
##   --mode=skipper   presses on the instant a talk box or letter is open, every 0.15 s,
##                    never reading; after each skipped conversation logs whether the
##                    objective card still says something (SKIPPER_CLEAR yes|no <words>)
##   --minutes=N      wall time limit, counted from the moment play starts
##   --seed, --shots  as the playthrough brain
##
##   ... -s res://bots/naive_bot.gd -- --mode=naive --minutes=12 --seed=1 --shots=/abs/dir
##
## Logs NAIVE_STEP <game time> <objective id> "<words>" when the objective changes,
## NAIVE_STUCK <seconds> <area> "<words>" for every stretch of more than 60 s with no
## objective change, no catch and no delivery, and NAIVE_DONE at the end.

const LayersScript := preload("res://world/collision_layers.gd")
const STUCK_S := 60.0
const SEE_M := 50.0
const CELL_M := 12.0
const STOP_WORDS := ["the", "a", "an", "to", "at", "your", "you", "and", "of", "for", "her", "in",
	"on", "it", "with", "is", "this", "that", "my", "me", "from", "by", "up", "go", "get", "some",
	"has", "have", "can", "will", "now", "not", "all", "one", "who", "what", "here", "there", "new",
	"news", "somepony"]
const LEAVE_WORDS := ["back", "close", "cancel", "leave", "quit", "exit", "no"]

var mode := "naive"
var _limit_min := 12.0
var _play_ms := 0

var _obj_id := ""
var _obj_words := ""
var _reached: Array[String] = []
var _last_progress_t := 0.0
var _stuck_open := false
var _stuck_list: Array[Dictionary] = []
var _longest_stuck := 0.0
var _catches := 0
var _deliveries := 0
var _prompt_tried := {}
var _prompt_hits := {}
var _visited := {}
var _menu_clicks := 0
var _menu_seen := ""
var _menu_clicked := {}
var _near_goal_t := 0.0
var _last_report := -999.0
var _hooked_beam: Object = null
var _talks := 0
var _letters := 0
var _clear_yes := 0
var _clear_no := 0


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--minutes="):
			_limit_min = float(a.substr(10))
	# The base demands --ending unless --minutes is set; it reads --minutes itself, so it is
	# satisfied. Its pacing mode is never used: this file has its own brain.
	super()
	minutes = 0.0
	read_cps = 18.0 if mode == "naive" else 400.0
	# The watchdog counts GAME seconds, which can run ahead of the wall clock.
	_deadline_s = _limit_min * 60.0 * 6.0 + 1800.0


func name() -> String:
	return "%s_bot" % mode


# --- what a person sees -----------------------------------------------------------------

func _hud() -> Node:
	return ranch.get_node_or_null(^"HUD") if _ranch_ok() else null


## The words on the objective card, as drawn ("" while it is hidden).
func _card_words() -> String:
	var hud := _hud()
	var card := hud.get_node_or_null(^"ObjectiveCard") if hud != null else null
	if card == null or not (card as CanvasItem).is_visible_in_tree():
		return ""
	return str(card.call("words"))


## The words a person goes by: the card, or the story's step if the card is between slides.
func _goal_words() -> String:
	var w := _card_words()
	if w == "" and _ranch_ok():
		w = str((ranch.call("current_objective") as Dictionary).get("words", ""))
	return w


func _words_of(s: String) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for ch in (s + " ").to_lower():
		if ch >= "a" and ch <= "z":
			cur += ch
		else:
			if cur.length() >= 3 and not (cur in STOP_WORDS) and not (_stem(cur) in STOP_WORDS):
				out.append(_stem(cur))
			cur = ""
	return out


func _stem(w: String) -> String:
	for suf in ["ing", "ies", "ed", "es", "s"]:
		if w.ends_with(suf) and w.length() - suf.length() >= 3:
			return w.substr(0, w.length() - suf.length())
	return w


func _shares_word(a: String, b: String) -> bool:
	var wb := _words_of(b)
	for w in _words_of(a):
		for v in wb:
			if w == v or (w.length() >= 4 and v.length() >= 4 and (w.begins_with(v) or v.begins_with(w))):
				return true
	return false


func _wants_catch(words: String) -> bool:
	var l := words.to_lower()
	if l.contains("catch") or l.contains("scoop") or l.contains("drifter") and not l.contains("bloom") \
			or l.contains("tumble saw"):
		return true
	return (l.contains("pony") or l.contains("ponies")) and not (l.contains("pen ") or l.contains("deliver")
		or l.contains("ship") or l.contains("bloom") or l.contains("see"))


func _cam() -> Camera3D:
	return rig.call("get_camera") if rig != null and is_instance_valid(rig) else null


## On screen: in the frustum, near enough, and not behind terrain or a building.
func _on_screen(at: Vector3, max_d := SEE_M, self_rid := RID()) -> bool:
	var cam := _cam()
	if cam == null or not cam.is_position_in_frustum(at):
		return false
	if cam.global_position.distance_to(at) > max_d:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, at,
		LayersScript.TERRAIN | LayersScript.PROPS)
	var ex: Array[RID] = [(player as CollisionObject3D).get_rid()]
	if self_rid.is_valid():
		ex.append(self_rid)
	q.exclude = ex
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	return (hit["position"] as Vector3).distance_to(at) < 1.5


func _visible_wild() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var spawner: Node = ranch.get("spawner")
	if spawner == null:
		return out
	for p: Node3D in spawner.call("get_spawned"):
		if not is_instance_valid(p) or int(p.get("state")) >= 5 or p.is_in_group(&"penned"):
			continue
		if _t() < float(_gave_up_on.get(p.get_instance_id(), -1.0)):
			continue
		var rid := (p as CollisionObject3D).get_rid() if p is CollisionObject3D else RID()
		if _on_screen(p.global_position + Vector3(0, 0.6, 0), SEE_M, rid):
			out.append(p)
	return out


func _visible_landmarks() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var b := ranch.get_node_or_null(^"Buildings")
	if b == null:
		return out
	for c in b.get_children():
		if c is Node3D and _on_screen((c as Node3D).global_position + Vector3(0, 2.0, 0), 120.0):
			out.append((c as Node3D).global_position)
	return out


func _area() -> String:
	var sl := root.get_node_or_null(^"SessionLog")
	if sl != null and _ranch_ok():
		return str(sl.call("area_of", ranch))
	return "?"


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL_M), floori(at.z / CELL_M))


# --- the log ----------------------------------------------------------------------------

func _event(ev: String, data: Dictionary) -> void:
	var sl := root.get_node_or_null(^"SessionLog")
	if sl != null:
		sl.call(&"event", ev, data.merged({"bot": mode}))


func _progress(why: String) -> void:
	if _stuck_open:
		_close_stuck()
	_last_progress_t = _t()
	if why != "":
		_say("progress: %s" % why)


func _close_stuck() -> void:
	var lasted := _t() - _last_progress_t
	_stuck_open = false
	var d := {"seconds": snappedf(lasted, 0.1), "area": _area(), "words": _goal_words(),
		"objective": _obj_id, "at": _clock_text(_last_progress_t)}
	_stuck_list.append(d)
	_longest_stuck = maxf(_longest_stuck, lasted)
	_out("NAIVE_STUCK %d %s \"%s\" (objective %s, from %s)" % [int(lasted), d.area, d.words, _obj_id, d.at])
	_event("bot_stuck", d)


func _observe() -> void:
	if not _ranch_ok():
		return
	var o: Dictionary = ranch.call("current_objective")
	var id := str(o.get("id", ""))
	if id != _obj_id:
		_obj_id = id
		_obj_words = str(o.get("words", ""))
		_reached.append("%s %s" % [_clock_text(_t()), id])
		_out("NAIVE_STEP %s %s \"%s\"" % [_clock_text(_t()), id, _obj_words])
		_event("bot_step", {"objective": id, "words": _obj_words})
		_progress("")
	if not _stuck_open and _t() - _last_progress_t > STUCK_S:
		_stuck_open = true
		_out("NAIVE_STUCK_BEGIN %s %s \"%s\" prompt '%s'" % [_clock_text(_t()), _area(), _goal_words(), _prompt()])
	if _t() - _last_report > 60.0:
		_last_report = _t()
		var g: Node3D = ranch.call("guide_target")
		_say("STATUS card \"%s\" objective %s area %s prompt '%s' tip '%s' toast '%s' compass %s at %s bag %d catches %d" % [
			_card_words(), _obj_id, _area(), _prompt(), hud_tip(), _toast(),
			"none" if g == null else "%.0f m" % g.global_position.distance_to(player.global_position),
			player.global_position.snapped(Vector3.ONE * 0.1), _bag().count() if _bag() != null else -1, _catches])


func _hook_signals() -> void:
	var bus := root.get_node_or_null(^"Events")
	if bus != null and not bus.is_connected(&"delivered", _on_delivered):
		bus.connect(&"delivered", _on_delivered)
	var beam: Object = _beam() if player != null and is_instance_valid(player) else null
	if beam != null and beam != _hooked_beam:
		_hooked_beam = beam
		beam.connect(&"captured", _on_captured)


func _on_delivered(_uid: String, _look: Dictionary) -> void:
	_deliveries += 1
	_progress("a delivery")


func _on_captured(_inst: Variant) -> void:
	_catches += 1
	_progress("a catch")


# --- the brain --------------------------------------------------------------------------

func _brain() -> void:
	_play_ms = Time.get_ticks_msec()
	_last_progress_t = _t()
	_hook_signals()
	_milestone("play starts (%s)" % mode)
	while not _done:
		if Time.get_ticks_msec() - _play_ms > int(_limit_min * 60000.0):
			break
		if await _follow_naive():
			continue
		_hook_signals()
		_observe()
		_visited[_cell(player.global_position)] = true
		if Cinematic.is_playing():
			await _wait(0.5)
			continue
		var p := _people()
		if p != null and bool(p.call("is_talking")):
			await _converse(p)
			continue
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			await _letter(lp)
			continue
		var ep: Variant = ranch.get("epilogue")
		if ep != null and is_instance_valid(ep):
			await _wait(3.0)
			await _press(&"ui_accept")
			continue
		var m := _menu()
		if m != "" and m != "talk":
			await _handle_menu(m)
			continue
		_menu_seen = ""
		if await _try_prompt():
			continue
		var words := _goal_words()
		if _wants_catch(words) and await _try_catch():
			continue
		if await _follow_compass():
			continue
		await _explore()
	_finish_naive()


## A scene change (the lift, a reload): follow a new ranch; anything else is waited out.
func _follow_naive() -> bool:
	var s := current_scene
	if s == null:
		await process_frame
		return true
	if s == ranch and _ranch_ok():
		return false
	if s.get("people") != null and s.get("player") != null:
		for i in 60:
			await process_frame
		ranch = s
		await _attach(ranch)
		_milestone("a new ranch scene")
		return true
	await _wait(0.5)
	return true


## Read (or mash through) the conversation that is open.
func _converse(p: Node) -> void:
	_stop()
	_talks += 1
	var guard := 0
	var lines := 0
	while is_instance_valid(p) and bool(p.call("is_talking")) and guard < 400:
		guard += 1
		var runner: Object = p.get("runner")
		var box: Node = p.get("talk_box")
		var choices := runner != null and bool(runner.call("has_choices"))
		if mode == "skipper":
			if choices and box != null and not bool(box.call("is_revealing")):
				await _press_key(KEY_1)
			else:
				await _press(&"interact", 2)
			await _wait(0.15)
			continue
		var line: Dictionary = runner.call("current") if runner != null else {}
		var text := str(line.get("text", ""))
		lines += 1
		await _wait(maxf(1.0, text.length() / read_cps) if text != "" else 1.5)
		if not is_instance_valid(p) or not bool(p.call("is_talking")):
			break
		if box != null and bool(box.call("is_revealing")):
			await _press(&"interact")
			await _wait(0.3)
		if runner != null and bool(runner.call("has_choices")):
			var opts: Array = line.get("choices", [])
			var pick := rng.randi_range(0, maxi(0, opts.size() - 1))
			for i in opts.size():
				if _shares_word(str(opts[i]), _goal_words()):
					pick = i
					break
			await _think()
			_say("chooses \"%s\"" % (opts[pick] if pick < opts.size() else "?"))
			await _press_key(KEY_1 + pick)
		else:
			await _press(&"interact")
	await _wait(0.4)
	if mode == "skipper":
		await _wait(1.0)
		var w := _card_words()
		var clear := w.strip_edges() != ""
		if clear:
			_clear_yes += 1
		else:
			_clear_no += 1
		_out("SKIPPER_CLEAR %s %s" % ["yes" if clear else "no", w])
		_event("skipper_clear", {"clear": clear, "words": w})
	else:
		_say("read a conversation (%d lines)" % lines)


func _letter(lp: Node) -> void:
	_stop()
	_letters += 1
	if mode == "skipper":
		var g := 0
		while bool(lp.call("is_open")) and g < 60:
			g += 1
			await _press(&"ui_accept", 2)
			await _wait(0.15)
		return
	var g2 := 0
	while bool(lp.call("is_open")) and g2 < 12:
		g2 += 1
		var chars := 0
		for l: String in lp.call("drawn_lines"):
			chars += l.length()
		_say("reads a letter (%d characters on the page)" % chars)
		await _wait(maxf(2.0, chars / read_cps))
		await _press(&"ui_accept")
		await _wait(0.6)


## Everything a mouse can click in the open menu: Buttons and armed rows, with their words.
func _clickables() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		var is_row := c.has_meta(&"filly_row_index")
		if not (c is BaseButton) and not is_row:
			continue
		if c is BaseButton and (c as BaseButton).disabled:
			continue
		if c.get_global_rect().size.x < 4.0:
			continue
		var txt := str(c.get("text")) if c.get("text") != null else ""
		for l in c.find_children("*", "Label", true, false):
			if (l as Label).is_visible_in_tree():
				txt += " " + (l as Label).text
		txt = txt.strip_edges()
		if txt == "":
			continue
		out.append({"node": c, "text": txt})
	return out


func _menu_labels() -> String:
	var s := ""
	for n in root.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and not _is_hud(l):
			s += " " + l.text
	return s


func _is_hud(n: Node) -> bool:
	var hud := _hud()
	return hud != null and hud.is_ancestor_of(n)


func _handle_menu(m: String) -> void:
	_stop()
	if m != _menu_seen:
		_menu_seen = m
		_menu_clicks = 0
		_menu_clicked.clear()
		_say("a menu opened: %s" % m)
		await _wait(1.0 if mode == "skipper" else 2.0)
	var words := _goal_words()
	var items := _clickables()
	var leave: Control = null
	var pick: Dictionary = {}
	for it: Dictionary in items:
		if _is_hud(it.node):
			continue
		var t := str(it.text)
		# Greyed out in words: a person does not click what the row says she cannot afford.
		if t.to_lower().contains("not enough") or t.to_lower().contains("locked"):
			continue
		var first := _words_of(t)
		if not first.is_empty() and first[0] in LEAVE_WORDS:
			leave = it.node
			continue
		if pick.is_empty() and _shares_word(t, words) and int(_menu_clicked.get(t, 0)) < 2:
			pick = it
	# A menu that is plainly about the objective (its own words share one), with nothing that
	# names it: the first thing on offer, the way a person tries the top row.
	if pick.is_empty() and _menu_clicks < 2 and _shares_word(_menu_labels(), words):
		for it: Dictionary in items:
			if _is_hud(it.node) or it.node == leave:
				continue
			var lt := str(it.text).to_lower()
			if lt.contains("not enough") or lt.contains("locked"):
				continue
			if int(_menu_clicked.get(str(it.text), 0)) < 1:
				pick = it
				break
	if not pick.is_empty() and _menu_clicks < 4:
		_menu_clicks += 1
		_menu_clicked[str(pick.text)] = int(_menu_clicked.get(str(pick.text), 0)) + 1
		_say("clicks \"%s\" in %s (objective \"%s\")" % [str(pick.text).left(60), m, words])
		# A click may build or grow a pen: the walking map has to know about the new fence.
		_nav_dirty = true
		await click(pick.node)
		await _wait(1.2)
		return
	_say("nothing in %s matches \"%s\"; looks around and leaves" % [m, words])
	await _wait(2.0)
	if leave != null and _menu_clicks < 6:
		_menu_clicks += 1
		await click(leave)
	else:
		await _press(&"ui_cancel")
	await _wait(0.8)
	if _menu() == m:
		_menu_clicks += 1
		if _menu_clicks > 8:
			_bug("menu %s would not close (Back and Escape)" % m)
			_menu_clicks = 0


## E when a prompt is showing and it shares a word with the objective, or has not been
## tried in the last 60 s.
func _try_prompt() -> bool:
	var pr := _prompt().strip_edges()
	if pr == "":
		return false
	if pr.to_lower().contains("step out") or pr.to_lower().contains("step back"):
		await _step_out(pr)
		return true
	var words := _goal_words()
	var last := float(_prompt_tried.get(pr, -9999.0))
	var match_ := _shares_word(pr, words)
	# The same words twice with nothing to show for it: a person stops trusting them and
	# goes back to trying it once a minute.
	var tries: Array = _prompt_hits.get(pr, [])
	var recent := 0
	for at: float in tries:
		if at > _last_progress_t and _t() - at < 60.0:
			recent += 1
	if recent >= 2:
		match_ = false
	if not ((match_ and _t() - last > 8.0) or _t() - last > 60.0):
		return false
	_prompt_tried[pr] = _t()
	tries.append(_t())
	_prompt_hits[pr] = tries
	_stop()
	_say("presses E at the prompt '%s' (objective \"%s\"%s)" % [pr, words, ", same words" if match_ else ""])
	await _press(&"interact")
	await _wait(0.8)
	return true


## The prompt says to step outside something: walk outward from the compass goal (or the
## way she faces) in small steps until the prompt says something else.
func _step_out(pr: String) -> void:
	_stop()
	var here := player.global_position
	var g: Node3D = ranch.call("guide_target")
	var dir := Vector3.ZERO
	if g != null:
		dir = here - g.global_position
		dir.y = 0.0
	if dir.length() < 0.3:
		var ang := rng.randf() * TAU
		dir = Vector3(cos(ang), 0, sin(ang))
	dir = dir.normalized()
	if int(_prompt_hits.get("out:" + pr, 0)) % 2 == 1:
		dir = dir.rotated(Vector3.UP, rng.randf_range(-1.2, 1.2))
	_prompt_hits["out:" + pr] = int(_prompt_hits.get("out:" + pr, 0)) + 1
	_say("reads '%s' and steps outward" % pr)
	for i in 20:
		await _walk(player.global_position + dir * 0.4, 0.15, 1.5)
		await _wait(0.15)
		if _prompt().strip_edges() != pr:
			_say("  the prompt now says '%s'" % _prompt())
			return


## A visible wild pony, the compass's own first if it is one of them; caught with the base's
## hunt helper.
func _try_catch() -> bool:
	var bag := _bag()
	if bag == null or bag.is_full():
		return false
	var seen := _visible_wild()
	if seen.is_empty():
		return false
	var g: Node3D = ranch.call("guide_target")
	var target: Node3D = null
	if g != null and g in seen:
		target = g
	else:
		var best := INF
		for p in seen:
			var d := p.global_position.distance_to(player.global_position)
			if d < best:
				best = d
				target = p
	return await _hunt(target, Callable(), SEE_M + 10.0)


## Walk toward what the compass points at, in short legs so prompts and menus are seen.
func _follow_compass() -> bool:
	var g: Node3D = ranch.call("guide_target")
	if g == null:
		_near_goal_t = 0.0
		return false
	var at := g.global_position
	var d := Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()
	if d > 3.0:
		_near_goal_t = 0.0
		_hold(&"gallop", d > 30.0)
		await _walk(at, 2.5, 5.0)
		_hold(&"gallop", false)
		return true
	# At the goal and nothing to press: look at it, then step round it the way a person tries
	# another side.
	_near_goal_t += 1.0
	if _near_goal_t > 25.0:
		# Long enough beside it: wander off and come back.
		_near_goal_t = 0.0
		return false
	await _face(at + Vector3(0, 1.0, 0), 0.5)
	var ang := rng.randf() * TAU
	var r := rng.randf_range(2.0, 7.0)
	await _walk(at + Vector3(cos(ang), 0, sin(ang)) * r, 0.6, 3.0)
	return true


## No compass: toward a random visible landmark or open ground 20-40 m off, preferring
## places not yet visited.
func _explore() -> void:
	var here := player.global_position
	var best := Vector3.INF
	var best_score := -INF
	var cands: Array[Vector3] = []
	for lm in _visible_landmarks():
		cands.append(lm)
	for i in 10:
		var ang := rng.randf() * TAU
		cands.append(here + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(20.0, 40.0))
	for c in cands:
		if not _reachable(c):
			continue
		var score := rng.randf()
		if not _visited.has(_cell(c)):
			score += 2.0
		if c.distance_to(here) > 45.0:
			score -= 1.0
		if score > best_score:
			best_score = score
			best = c
	if best == Vector3.INF:
		await _wriggle_free()
		return
	_say("explores toward %s (%s)" % [best.snapped(Vector3.ONE), "new ground" if not _visited.has(_cell(best)) else "seen before"])
	# In legs, so a prompt or a pony on the way is noticed.
	var t0 := _t()
	while _t() - t0 < 20.0 and not _done:
		var ok_ := await _walk(best, 3.0, 4.0)
		_visited[_cell(player.global_position)] = true
		_observe()
		if ok_ or _prompt() != "" or (_menu() != "" and _menu() != "talk"):
			break
		if _wants_catch(_goal_words()) and not _visible_wild().is_empty():
			break
		if ranch.call("guide_target") != null:
			break
	# A look round on arrival.
	if rng.randf() < 0.5:
		await _face(player.global_position + Vector3(cos(rng.randf() * TAU), 0.5, sin(rng.randf() * TAU)) * 10.0, 1.0)


# --- the end ----------------------------------------------------------------------------

func _finish_naive() -> void:
	_observe()
	if _stuck_open:
		_close_stuck()
	elif _t() - _last_progress_t > STUCK_S:
		_stuck_open = true
		_close_stuck()
	_release_moves()
	_hold(&"beam", false)
	var wall := (Time.get_ticks_msec() - _play_ms) / 1000
	_out(_summary())
	_out("NAIVE_DONE mode=%s minutes=%.1f objectives_reached=%d stuck_stretches=%d longest_stuck=%d" % [
		mode, wall / 60.0, maxi(0, _reached.size() - 1), _stuck_list.size(), int(_longest_stuck)])
	_out("NAIVE_DONE game=%s catches=%d deliveries=%d talks=%d letters=%d final=\"%s\"%s" % [
		_clock_text(_t()), _catches, _deliveries, _talks, _letters, _goal_words(),
		(" skipper_clear yes=%d no=%d" % [_clear_yes, _clear_no]) if mode == "skipper" else ""])
	for r in _reached:
		_out("NAIVE_REACHED %s" % r)
	for s: Dictionary in _stuck_list:
		_out("NAIVE_STUCK_LIST %s %ds %s objective %s \"%s\"" % [s.at, int(s.seconds), s.area, s.objective, s.words])
	_event("bot_done", {"objectives": _reached.size() - 1, "stuck": _stuck_list.size(),
		"longest_stuck": int(_longest_stuck)})
	var sl := root.get_node_or_null(^"SessionLog")
	if sl != null:
		sl.call(&"finish")
	ok("%s done" % mode)


func _summary() -> String:
	var lines: Array[String] = []
	lines.append("NAIVE_SUMMARY mode=%s game=%s" % [mode, _clock_text(_t())])
	for m in _milestones:
		lines.append("NAIVE_SUMMARY   " + m)
	for b in _bugs:
		lines.append("NAIVE_SUMMARY   bug: " + b)
	return "\n".join(lines)
