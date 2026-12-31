extends Node3D
## THE EVENINGS AT HOME, BETWEEN THINGS. After dusk there were half minutes at the pens with nothing in them (scenes/test/home_days.gd). When it has
## been still for REST s and you are by a pen, a small thing: a yawn that goes round, a sheep too many, somepony who talks in her sleep. Half of
## them have no words. It never begins over anything else, and stops for everything.
## A PEN YOU HAVE SENT SOMEPONY FROM: those asleep in it say the same thing, both of them, in the same breath.

const Bark := preload("res://ui/bark.gd")
const REST := Vector2(6.0, 10.0)
const NEAR := 34.0
## [when, which of them, words ("" for none), face, clip]
const AWAKE: Array[Array] = [
	[[0.0, 0, "", "sing", ""], [1.1, 0, "", "asleep", ""], [1.9, 1, "", "sing", ""], [3.0, 1, "Don't. Now I'm...", "asleep", ""]],
	[[0.0, 0, "One sheep. Two sheep.", "neutral", "nod"], [2.4, 1, "You're counting US.", "deadpan", ""]],
	[[0.0, 0, "Move over.", "deadpan", ""], [1.8, 1, "YOU move over.", "deadpan", "hop"]],
	[[0.0, 0, "", "gasp", "hop"], [1.4, 1, "It's a leaf.", "deadpan", ""], [3.2, 0, "It LOOKED at me.", "worried", ""]],
	[[0.0, 0, "", "grin", "hop"], [0.8, 1, "", "grin", "hop"], [1.6, 0, "", "laugh", "hop"], [2.4, 1, "", "laugh", "hop"]],
	[[0.0, 0, "Are you asleep?", "happy", ""], [2.0, 1, "Yes.", "asleep", ""]],
	[[0.0, 1, "", "asleep", ""], [1.4, 0, "", "smug", "nod"], [2.2, 1, "", "gasp", "hop"]],
	[[0.0, 0, "I'm not tired.", "sing", ""], [1.6, 0, "", "asleep", ""], [2.8, 0, "", "gasp", ""]],
	[[0.0, 0, "What's for breakfast?", "happy", "hop"], [2.2, 1, "It's NIGHT.", "deadpan", ""]],
	[[0.0, 0, "", "happy", "nod"], [1.2, 1, "", "happy", "nod"], [2.4, 0, "", "happy", "nod"]],
]
const ASLEEP: Array[Array] = [
	[[0.0, 0, "...no, YOU'RE a turnip...", "", ""]], [[0.0, 0, "...five more apples...", "", ""]], [[0.0, 0, "Zzz.", "", ""], [2.2, 1, "Zzz-zzz.", "", ""], [4.2, 0, "ZZZ.", "", ""]],
	[[0.0, 0, "...it has my face...", "", ""]], [[0.0, 0, "...not the spoon...", "", ""], [2.6, 1, "...the spoon...", "", ""]],
	[[0.0, 0, "...I'd like to speak to the moon.", "", ""]], [[0.0, 0, "...left. LEFT. Oh no.", "", ""]], [[0.0, 0, "Zzz.", "", ""], [2.0, 1, "Shh.", "", ""], [3.6, 0, "...sorry...", "", ""]],
	[[0.0, 0, "...so many tiny hats...", "", ""]], [[0.0, 0, "...who's driving?", "", ""], [2.6, 1, "...you are...", "", ""]],
]
const GONE: Array[Array] = [[[0.0, 0, "...wait for me...", "", ""], [0.0, 1, "...wait for me...", "", ""]], [[0.0, 0, "...is it far?", "", ""], [0.0, 1, "...is it far?", "", ""]]]

var ranch: Node3D
var player: Node3D
var _phase := 0
var _day := -1
var _still := 0.0
var _wait := 6.0
var _order := {}
var _now: Array = []
var _who: Array = []
var _t := 0.0
var _look := 0.0
var _pen: Node3D


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "HomeEvening"
	ranch = ranch_
	player = player_
	add_to_group(&"home_life")


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day


func on() -> String:
	return "evening" if not _now.is_empty() else ""


func _busy_else() -> bool:
	if not (ranch.call("pen_moments").get("now") as Dictionary).is_empty() or not bool(ranch.call("pen_moments").call("_quiet")):
		return true
	if Bark.talk_left() > 0.0 or not get_tree().get_nodes_in_group(&"barks").is_empty():
		return true
	for n: Node in get_tree().get_nodes_in_group(&"home_life"):
		if n != self and n.has_method("on") and String(n.call("on")) != "":
			return true
	return false


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or _phase < 2:
		_now = []
		return
	if not _now.is_empty():
		_go(delta)
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	if _busy_else():
		_still = 0.0
		return
	_still += 0.25
	if _still >= _wait:
		_begin()


func _begin() -> void:
	# (Nopony free, or none near: she looks again in a second, not after another whole rest.)
	_still = _wait - 1.0
	var best: Node3D = null
	var least := NEAR
	for slot: Node in ranch.call("_plot_slots"):
		var p := slot.call("get_built") as Node3D
		if p == null or not p.has_method("body_for") or (p.call("ponies") as Array).is_empty():
			continue
		var d := Vector2(p.global_position.x - player.global_position.x, p.global_position.z - player.global_position.z).length()
		if d < least:
			least = d
			best = p
	if best == null:
		return
	var lamps: Node3D = ranch.call("home_lamps")
	var asleep := bool(lamps.call("dark", best))
	_who = []
	for inst: Variant in best.call("ponies"):
		var b: Variant = best.call("body_for", inst.uid)
		if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() and not bool(b.call("is_held")) \
				and (asleep and b.get(&"scene_pose") == &"sleep" or not asleep and not bool(b.get(&"scene_hold"))):
			_who.append(b)
	if _who.is_empty():
		return
	_who.shuffle()
	var from: Array = AWAKE if not asleep else (GONE if bool(lamps.call("by_itself", best)) and _who.size() > 1 else ASLEEP)
	var two := _who.size() > 1
	var key := from.size() * (1 if two else 2) + (100 if asleep else 0)
	# (Each once before any comes again.)
	if (_order.get(key, []) as Array).is_empty():
		var all: Array = range(from.size()).filter(func(i: int) -> bool: return two or (from[i] as Array).all(func(r: Array) -> bool: return int(r[1]) == 0))
		all.shuffle()
		_order[key] = all
	if (_order[key] as Array).is_empty():
		return
	_now = (from[(_order[key] as Array).pop_back()] as Array).duplicate()
	_pen = best
	_t = 0.0
	_still = 0.0
	_wait = randf_range(REST.x, REST.y)


func _go(delta: float) -> void:
	_t += delta
	if Cinematic.is_playing() or not is_instance_valid(_pen):
		_now = []
		return
	while not _now.is_empty() and _t >= float(_now[0][0]):
		var r: Array = _now.pop_front()
		var p: Variant = _who[mini(int(r[1]), _who.size() - 1)]
		if not is_instance_valid(p) or bool(p.call("is_held")):
			_now = []
			return
		if r[2] != "":
			# (Two in one breath: the second does not wait for the first.)
			if _t < 0.1:
				Bark.nopony_talks()
			Bark.pop(p, r[2], 1.9)
		if r[3] != "" and p.has_method("show_face"):
			p.call("show_face", StringName(r[3]), 1.3)
		if r[4] != "":
			p.call("play_action", StringName(r[4]))
