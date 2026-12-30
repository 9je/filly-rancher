extends Node3D
## THE LATE SHIFT (2026-12-25; owner: "after day 10 I think things stopped really happening"). What Sunny Acres does after dark, from
## Day 8 on, wherever you are about: three small jobs, done by its ponies in gray coats, who are glad of a hoof.
##
## THE CARDS    (late_desk.gd) A table under a lamp, and a heap of postcards. They are from the ones you sent. You help with the wording,
##              and next morning that one is in your mailbox.
## THE FLOWERS  (late_beds.gd) They have gone gray. He has a tin and a brush. The shade has run out nearly.
## THE SIGN     (late_sign.gd) SUNNY ACRES in lights, by the road. Not all of them come on. Kick the box.
##
## None of it is a story of the calendar, takes a morning, or says what it is. Each pays a little, once a night. None on a night that
## is somepony's (the bear's, a job of Spike's), none once their homes are real homes (open_house.gd).
##
## In the story: late_cards (how many you have signed), late_next ({name, a, b, c, pony}: what the post brings at dawn), late_signs (nights
## you kicked it right).

const GameProps := preload("res://world/game_props.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const HappeningsScript := preload("res://world/happenings.gd")
const BarkScript := preload("res://ui/bark.gd")
const NightLightsScript := preload("res://world/night_lights.gd")
const Recital := preload("res://world/recital.gd")
const SND := "res://assets/audio/scenes/"
const FIRST_DAY := 7
## Put up when you come this near and not nearer (nothing grows out of the grass under your nose), gone again when you are far.
const NEAR := 58.0
const CLEAR := 22.0
const FAR := 88.0

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var parts: Array[Node3D] = []
var us := 0
var _day := -1
var _i := 0
## At the table: E is his, and nothing else begins.
var busy: bool:
	get: return not parts.is_empty() and bool(parts[0].get("busy"))


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "LateShift"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	for s: String in ["late_desk", "late_beds", "late_sign"]:
		var p: Node3D = (load("res://world/%s.gd" % s) as GDScript).new()
		p.name = s
		p.set("shift", self)
		p.set_process(false)
		p.set_physics_process(false)
		add_child(p)
		parts.append(p)


func story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func value(key: String, otherwise: Variant) -> Variant:
	return story().call("get_var", key, otherwise)


func g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func far(p: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(p)


## Those who are not coming back, by name.
func sent() -> Array:
	# (Not those you got out of there: they sleep in your barn.)
	return ranch.call("_gone_named_ids" if ranch.has_method("_gone_named_ids") else "_not_in_the_wild")


## A NIGHT'S WORK IS DONE ONCE. [day, those that are]: after a load, or a walk round the hill, each paid again.
const KEPT := "late_done"


func finished(part: Node) -> void:
	var was: Array = value(KEPT, [])
	var now: Array = was.duplicate() if not was.is_empty() and int(was[0]) == _day else [_day]
	if not now.has(String(part.name)):
		now.append(String(part.name))
	story().call("set_var", KEPT, now)


func is_finished(part: Node) -> bool:
	var was: Array = value(KEPT, [])
	return not was.is_empty() and int(was[0]) == _day and was.has(String(part.name))


func pay(bits: int, what := "") -> void:
	var f: Callable = (ranch.call("crusaders") as Object).get("pay")
	if f.is_valid():
		f.call(bits)
	ranch.call("_toast", (what + " " if what != "" else "") + "+%d bits" % bits)


# --- which nights, and where --------------------------------------------------------------------------------------------------

func due(day: int, phase: int) -> bool:
	return phase >= WorldStateScript.Phase.DUSK and open(day) and not bool((ranch.call("crusader_camp") as Object).call("somepony", day, phase))


func open(day: int) -> bool:
	return day >= FIRST_DAY and not bool(ranch.call("homes_real")) and not bool(story().call("has_flag", "heist_end")) and not bool(story().call("has_flag", "gray_whole"))


## The nearest of `spots` to put something up in: not under your nose, bare, and not on top of the Crusaders or another of these.
func place(spots: Array, me: Node3D, clear := CLEAR) -> int:
	var best := -1
	var least := NEAR
	var crew: Object = ranch.call("crusaders")
	var camp: Node3D = ranch.call("crusader_camp")
	for i in spots.size():
		var p: Vector2 = spots[i][0]
		var d := far(p)
		if d >= least or d < clear:
			continue
		if int(camp.get("state")) != 0 and p.distance_to(flat((camp.call("here") as Vector3))) < 20.0:
			continue
		if parts.any(func(o: Node3D) -> bool: return is_instance_valid(o) and o != me and bool(o.get("up")) and flat(o.get("at")).distance_to(p) < 20.0):
			continue
		if not bool(crew.call("_bare", p)) or bool(crew.call("_lived_in", p)):
			continue
		least = d
		best = i
	return best


static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## One of them a turn (ranch.gd _story_turns).
func tick(phase: int, day: int) -> void:
	if player == null or not player.is_inside_tree() or story() == null or ranch.call("crusaders") == null or ranch.call("crusader_camp") == null:
		return
	if day != _day:
		_day = day
		for p in parts:
			if is_instance_valid(p):
				p.call("new_day", day)
				# (The sign stands by day as well: it asks for itself, late_sign.gd tick.)
				if p != parts[2]:
					p.set("done", is_finished(p))
	_i = (_i + 1) % parts.size()
	var p := parts[_i]
	var on: bool = due(day, phase) if _i < 2 else open(day)
	if bool(p.get("up")):
		if bool(p.get("busy")):
			return
		if not on or far(flat(p.get("at"))) > FAR:
			p.call("down")
		else:
			p.call("tick", phase, day)
		return
	if on and not bool(p.get("done")) and not Cinematic.is_playing() and bool(ranch.call("scene_free")) and HappeningsScript.collector_at_hand():
		var spot := place(p.get("SPOTS"), p, CLEAR if _i < 2 else 34.0)
		if spot >= 0:
			p.call("stand", spot, day)
			p.call("tick", phase, day)


func offer(from: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	for p in parts:
		if not is_instance_valid(p):
			continue
		if bool(p.get("up")):
			var w := String(p.call("word", from))
			if w != "":
				return w
	return ""


func use() -> bool:
	for p in parts:
		if not is_instance_valid(p):
			continue
		if bool(p.get("up")) and String(p.call("word", player.global_position)) != "":
			p.call("use")
			return true
	return false


# --- what they share ---------------------------------------------------------------------------------------------------------------

## One of theirs, standing where he is put.
func pony(on: Node3D, at: Vector3, to: Vector3) -> Npc:
	var n := HappeningsScript.collector(on, at)
	n.set_physics_process(false)
	face(n, to)
	gait(n, &"idle")
	return n


static func face(n: Node3D, to: Vector3) -> void:
	n.rotation.y = atan2(-(to.x - n.global_position.x), -(to.z - n.global_position.z))


static func gait(n: Npc, clip: StringName, pace := 1.0) -> void:
	var a := n.get_animation_player()
	if a != null and a.has_animation(clip):
		a.play(clip, 0.2)
		a.speed_scale = pace


## A light with a glow round it, for a lamp that is drawn already.
static func lamp(on: Node3D, at: Vector3, color := Color(1.0, 0.8, 0.45), reach := 7.0, strong := 1.8, glow := 0.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = strong
	l.omni_range = reach
	l.shadow_enabled = false
	on.add_child(l)
	l.position = at
	var h := NightLightsScript.halo(color, 2.6, glow)
	on.add_child(h)
	h.position = at
	return l


func say(who: Node3D, text: String, secs := 2.3) -> void:
	if is_instance_valid(who) and not Cinematic.is_playing():
		BarkScript.pop(who, text, secs)


func snd(file: String, p: Vector3, db := 0.0, tone := 1.0) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = load(SND + file) as AudioStream
	a.volume_db = db
	a.pitch_scale = tone
	a.unit_size = 9.0
	a.max_distance = 60.0
	a.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(a)
	a.global_position = p
	a.finished.connect(a.queue_free)
	a.play()


## THE POST AT DAWN (ranch.gd, with the other postcards): what you worded last night, signed by who it is from.
func post() -> void:
	var c: Dictionary = value("late_next", {})
	if c.is_empty():
		return
	story().call("set_var", "late_next", {})
	story().call("post", StringName("late_card#%d" % int(value("late_cards", 1))), c)
