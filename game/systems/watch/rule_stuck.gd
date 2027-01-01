extends "res://systems/watch/rule.gd"
## NEVER STUCK (docs/REPEATS.md 5; owner 2026-12-31: "Softlock detector: no player control and no dialogue or cutscene progress for 20
## seconds = failure"). Four ways to be: she is held and nothing goes on; she pushes every way and stays where she is; the keys do nothing
## to what is open; and what is left of a game, or the thing the card names, can not be got at.

const LONG := 20.0
## A pony's game with you at it, and not one thing more done in it.
const GAME_LONG := 150.0
const NEAR := 1.2
const Nav := preload("res://world/pony_nav.gd")

var _sig := ""
var _sig_t := 0.0
var _anchor := Vector3.INF
var _pushed := {}
var _push_t := 0.0
var _presses := 0
var _press_was := false
var _menu_sig := ""
var _menu_t := 0.0
var _game: Variant
var _game_n := ""
var _game_t := 0.0
var _goal_t := 0.0
var _press_age := 99.0
var _tried := 0


func called() -> String:
	return "stuck"


func every() -> float:
	return 0.1


func look(dt: float) -> void:
	if player == null:
		return
	var pressed := Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"ui_accept") or Input.is_action_pressed(&"ui_cancel") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var fresh := pressed and not _press_was
	_press_was = pressed
	var menu := String(ranch.call("blocking_menu"))
	var c: Cinematic = Cinematic._shared if Cinematic.is_playing() else null
	var still := player.get_tree().paused
	if menu != "":
		_in_menu(menu, fresh, dt)
		_sig_t = 0.0
		_forget()
		return
	_menu_sig = ""
	if c != null or still or not player.can_process() or not player.is_physics_processing() or bool(ranch.get("_sleeping")) or bool(ranch.call("_black")):
		_forget()
		_no_hold(c, still, dt, fresh)
		return
	# (Held in a story that has its own lens on it, the slumber party in her pen: then the picture has to go on.)
	var ride: Variant = player.get("carried")
	if ride is Vector3 and ride != Vector3.INF and _their_lens():
		_forget()
		_no_hold(null, false, dt, fresh)
		return
	_sig_t = 0.0
	_hold(dt)
	_at_game(dt)
	_goal(dt)


func _their_lens() -> bool:
	var cam := player.get_viewport().get_camera_3d()
	var rig: Variant = ranch.get("_rig")
	return cam != null and not player.is_ancestor_of(cam) and not (is_instance_valid(rig) and is_same((rig as Object).get("camera"), cam))


## Nothing answers her: then something has to be going on.
func _no_hold(c: Cinematic, still: bool, dt: float, fresh: bool) -> void:
	var cam := player.get_viewport().get_camera_3d()
	var s := "%s|%s|%s" % [c.shot_no if c != null else -1, c._caption.text if c != null else "", still]
	# (A game played inside a scene: she is seen to move, or the picture does.)
	if cam != null:
		s += "|%s|%s" % [cam.global_position.snapped(Vector3.ONE * 0.1), cam.global_basis.z.snapped(Vector3.ONE * 0.05)]
	s += "|%s" % player.global_position.snapped(Vector3.ONE * 0.2)
	# (No film: somepony who goes about beside her is something going on.)
	if c == null and not still:
		for n: Node in player.get_tree().get_nodes_in_group(StageActor.CAST):
			if n is Node3D and (n as Node3D).global_position.distance_squared_to(player.global_position) < 400.0:
				s += "|%s" % (n as Node3D).global_position.snapped(Vector3.ONE * 0.5)
	if s != _sig:
		_sig = s
		_sig_t = 0.0
		_tried = 0
		return
	_sig_t += dt
	_tried += 1 if fresh else 0
	# (A part of a scene that she plays waits for her, as long as she likes: it is stuck if she has pressed and pressed.)
	if _sig_t > LONG and (c == null or not Cinematic.until_valid(c.shot_now) or _tried >= 4):
		watch.bad(self, "nothing goes on: %s" % ("the scene " + c.by if c != null else "the world stands still, no menu up" if still else "asleep" if bool(ranch.get("_sleeping")) \
			else "a black screen" if bool(ranch.call("_black")) else "she is held"), Vector3.INF, {"s": int(_sig_t)})


func _in_menu(menu: String, fresh: bool, dt: float) -> void:
	var s := menu
	var people: Object = ranch.get("people")
	if menu == "talk":
		var line: Dictionary = (people.get("runner") as Object).call("current")
		s += "|%s|%s" % [line.get("text", ""), (people.get("talk_box") as Object).get("_shown")]
	else:
		var m := ranch.get_node_or_null(NodePath(menu))
		if m != null:
			for k: String in ["_selected", "_page", "_tab", "_result", "_step", "_letter_id"]:
				if k in m:
					s += "|%s" % [m.get(k)]
	if s != _menu_sig:
		_menu_sig = s
		_menu_t = 0.0
		_presses = 0
		return
	_menu_t += dt
	_presses += 1 if fresh else 0
	if _menu_t > LONG and _presses >= 8:
		watch.bad(self, "the keys do nothing in %s" % menu, Vector3.INF, {"presses": _presses, "s": int(_menu_t)})


func _forget() -> void:
	_anchor = Vector3.INF
	_pushed.clear()
	_push_t = 0.0


## Against a tree with the way open beside it is no trap; but after this long it is, whatever seems open (something holds her).
const AGAINST := 15.0
const STEP := 0.35


## Of eight ways, those she could take a length and a half of her own in, flat or up a slope.
func _ways_out() -> int:
	var from := player.global_transform.translated(Vector3.UP * STEP)
	var n := 0
	for i in 8:
		var to := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * 1.5
		n += int(not player.test_move(from, to) or not player.test_move(from, to + Vector3.UP * 0.9))
	return n


## She pushes three ways and more, and is where she was.
func _hold(dt: float) -> void:
	var at := player.global_position
	if _anchor == Vector3.INF or at.distance_to(_anchor) > NEAR:
		_anchor = at
		_pushed.clear()
		_push_t = 0.0
		return
	var way := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if way.length() < 0.5:
		return
	var cam := player.get_viewport().get_camera_3d()
	var yaw := way.angle() - (cam.global_rotation.y if cam != null else 0.0)
	var k := posmod(roundi(yaw / (TAU / 8.0)), 8)
	_pushed[k] = float(_pushed.get(k, 0.0)) + dt
	_push_t += dt
	if _push_t > 8.0 and _pushed.values().filter(func(s: float) -> bool: return s > 1.0).size() >= 4 \
			and (_push_t > AGAINST or _ways_out() < 3):
		var by := []
		for i in player.get_slide_collision_count():
			var n := player.get_slide_collision(i).get_collider() as Node
			if n != null:
				by.append(String(n.name))
		var ride: Variant = player.get("carried")
		watch.bad(self, "she pushes every way and can not go" + (" (held by something)" if ride is Vector3 and ride != Vector3.INF else ""), at, {"by": by, "s": int(_push_t)})


func _at_game(dt: float) -> void:
	var enc: Object = ranch.get("hunt").get("encounters") if ranch.get("hunt") != null else null
	if enc == null:
		return
	var live: Variant = null
	var games: Dictionary = enc.get("_games")
	for g: Variant in games.values():
		if is_instance_valid(g) and g.get("phase") == &"play" and g.get("done") != true and is_instance_valid(g.get("pony")) \
				and player.global_position.distance_to((g.get("pony") as Node3D).global_position) < 16.0:
			live = g
	if not is_instance_valid(live):
		_game = null
		return
	if player.velocity.length() > 0.5 or Input.is_anything_pressed():
		_press_age = 0.0
	_press_age += dt
	if _press_age > 6.0:
		return
	# (What she counts by, how often she missed, and how far a game of several rounds is.)
	var n := "%s|%s" % [live.call("_tally"), live.get("misses")]
	if not is_same(live, _game) or n != _game_n:
		_game = live
		_game_n = n
		_game_t = 0.0
		return
	_game_t += dt
	var pony: Node3D = live.get("pony")
	var id := String(pony.call("get_data").id) if pony.has_method("get_data") else String(pony.name)
	if not pony.is_visible_in_tree() and not live.get("hides_her") == true:
		watch.bad(self, "%s is gone from her own game" % id, pony.global_position, {}, 12.0)
	if _game_t > GAME_LONG:
		watch.bad(self, "%s's game goes nowhere" % id, pony.global_position, {"s": int(_game_t), "state": n})
	_hint = live.call("hint_point")
	_hint_of = id


## The thing the card names, and the hens: can she walk there?
func _goal(dt: float) -> void:
	_goal_t -= dt
	if _goal_t > 0.0 or bool(ranch.call("in_another_place")):
		return
	_goal_t = LOOK
	if _hint != Vector3.INF:
		_reach("what is left of %s's game" % _hint_of, _hint)
		_hint = Vector3.INF
	var to: Node3D = ranch.call("guide_target") if ranch.has_method("guide_target") else null
	if to != null and to.is_inside_tree():
		_reach("what the card names (%s)" % ranch.get("_guide_goal"), to.global_position)
	var rec: Variant = ranch.get("_recital")
	if is_instance_valid(rec) and "hens" in rec:
		for h: Variant in rec.get("hens"):
			var n: Variant = h.get("node")
			if not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree():
				watch.bad(self, "a hen of the recital is gone")
			else:
				_reach("a hen of the recital", (n as Node3D).global_position)


## What has been out of reach at each of so many looks, a few seconds apart.
var _out := {}
var _hint := Vector3.INF
var _hint_of := ""
const LOOK := 2.0


func _reach(what: String, at: Vector3) -> void:
	var why := _no_way(at)
	if why == "":
		_out.erase(what)
		return
	_out[what] = float(_out.get(what, 0.0)) + LOOK
	if float(_out[what]) >= LONG:
		watch.bad(self, what + why, at, {"s": int(_out[what])})


func _no_way(at: Vector3) -> String:
	if Pony.ground_height.is_valid() and at.y < float(Pony.ground_height.call(at.x, at.z)) - 1.0:
		return " is under the ground"
	if not Nav.is_ready() or not player.is_on_floor():
		return ""
	# (Up in a tree or on a roof she jumps down first.)
	var from := player.global_position
	if Pony.ground_height.is_valid() and from.y > float(Pony.ground_height.call(from.x, from.z)) + 1.0:
		return ""
	var way: PackedVector3Array = Nav.route(starts_from(from, ranch.call("_plot_slots") if ranch.has_method("_plot_slots") else []), at)
	if way.is_empty():
		return ""
	var end := way[-1]
	return " can not be walked to" if Vector2(end.x - at.x, end.z - at.z).length() > 5.0 else ""


## In a pen she walks out by the gate, which the mesh has as a wall (day 4, 2026-12-31: whatever the card named was out of reach from in there).
static func starts_from(p: Vector3, slots: Array) -> Vector3:
	for slot: Object in slots:
		var pen: Variant = slot.call("get_built")
		if not is_instance_valid(pen) or not (pen as Object).has_method("gate_point"):
			continue
		var m: Vector3 = (pen as Node3D).global_position
		if maxf(absf(p.x - m.x), absf(p.z - m.z)) < 4.3:
			var g: Vector3 = pen.call("gate_point")
			return g + ((g - m) * Vector3(1, 0, 1)).normalized() * 2.5
	return p
