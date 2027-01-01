extends "res://systems/watch/rule.gd"
## NOPONY PULLS YOU OUT OF ONE THING INTO THE NEXT (docs/REPEATS.md 2; "immediately forced into the next after each other", "randomly a ton
## of ponies on you one after another"). Something of ANOTHER pony's (her talk, her game, a scene with her) that begins within SOON of
## the end of the last, and no key was pressed for it since that end; or two ponies who would each begin their game with you where you
## stand. Hopping from one to the next yourself, E by E, as fast as you like, is nobody's business.

## Seconds of peace there are at least after a thing ends.
const SOON := 5.0
## A key counts for what begins within this of it.
const ASKED := 1.5
const NEAR := 14.0
## And a key is for the one you stand by: E pressed at a gate does not ask for the game of somepony across the road.
const BY_HER := 6.0
const CharGame := preload("res://char_games/char_game.gd")

var _t := 0.0
## What is on: name -> whose (a pony's id, or &"").
var _on := {}
var _ended_t := -99.0
var _ended := ""
var _ended_whose: StringName = &""
var _pressed := -99.0
## A film that has just begun, looked at again when its ponies stand: [its name, when, what had ended].
var _film: Array = []
## Who was in the last film.
var _cast := {}
var _look_cast := 0
## A game that is on -> how far from its pony you are.
var _far := {}


func called() -> String:
	return "pulled"


func look(dt: float) -> void:
	_t += dt
	if player == null:
		return
	if Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"ui_accept"):
		_pressed = _t
	var now := _things()
	for k: String in _on:
		if not now.has(k):
			_ended_t = _t
			_ended = k
			_ended_whose = _on[k]
	for k: String in now:
		if _on.has(k):
			continue
		if k.begins_with("scene"):
			_film = [k, _t, _ended, _ended_whose, _ended_t, _pressed]
		else:
			_began(k, now[k], _t, _ended, _ended_whose, _ended_t, _pressed)
	_on = now
	if not _film.is_empty() and _t - float(_film[1]) > 0.4:
		var f := _film
		_film = []
		if not _in_the_film(f[3]):
			_began(f[0], &"", f[1], f[2], f[3], f[4], f[5])
	_two_at_once()


## A thing that has begun: straight on from the last, and nobody asked?
func _began(what: String, whose: StringName, at: float, last: String, last_whose: StringName, last_t: float, pressed: float) -> void:
	if last == "" or at - last_t > SOON or whose != &"" and whose == last_whose:
		return
	if pressed > last_t + 0.03 and at - pressed <= ASKED and float(_far.get(what, 0.0)) <= BY_HER:
		return
	# (One pony's talk before her own game, a scene and what it hands you over to, are one thing.)
	if last_whose == &"" and whose == &"" or last.begins_with("scene") and _cast.has(whose):
		return
	watch.bad(self, "%s right after %s" % [what, last], Vector3.INF, {"gap": snappedf(at - last_t, 0.1), "key": snappedf(_t - pressed, 0.1)})


func _things() -> Dictionary:
	var out := {}
	if Cinematic.is_playing():
		var film := "scene %s" % Cinematic.now_from
		out[film] = &""
		if not _on.has(film):
			_cast = {}
		_look_cast -= 1
		if _look_cast <= 0:
			_look_cast = 15
			for n: Node in ranch.get_tree().get_nodes_in_group(&"scene_cast"):
				if n.get("id") != null:
					_cast[StringName(n.get("id"))] = true
		# (What it was laid over goes on after it: it has not ended.)
		for k: String in _on:
			if not k.begins_with("scene"):
				out[k] = _on[k]
		return out
	var people: Variant = ranch.get("people")
	if is_instance_valid(people) and people.call("is_talking"):
		var who := StringName(str(people.get("_speaker")))
		out["talk with %s" % who] = who
	for g: Node in _games():
		if g.get("won") or g.get("done") or g.call("waiting"):
			continue
		var her: Node3D = g.get("pony")
		if CharGame.flat(her.global_position, player.global_position) < NEAR or _on.has("game of %s" % _id(her)):
			out["game of %s" % _id(her)] = _id(her)
			_far["game of %s" % _id(her)] = CharGame.flat(her.global_position, player.global_position)
	return out


func _games() -> Array:
	var hunt: Variant = ranch.get("hunt")
	var enc: Variant = hunt.get("encounters") if is_instance_valid(hunt) else null
	if not is_instance_valid(enc):
		return []
	return ((enc as Node).get("_games") as Dictionary).values().filter(func(g: Variant) -> bool:
		return is_instance_valid(g) and is_instance_valid((g as Node).get("pony")))


static func _id(her: Node) -> StringName:
	var d: Variant = her.call("get_data") if her.has_method("get_data") else null
	return d.id if d != null else &"?"


## Is `whose` in the film that has begun (then it is hers, after her own game)?
func _in_the_film(whose: StringName) -> bool:
	if whose == &"":
		return false
	for n: Node in ranch.get_tree().get_nodes_in_group(&"scene_cast"):
		if n.get("id") == whose and (n as Node3D).is_visible_in_tree():
			return true
	var cam := ranch.get_viewport().get_camera_3d()
	for n: Node in ranch.get_tree().get_nodes_in_group(&"pony_body"):
		if _id(n) == whose and (n as Node3D).is_visible_in_tree() and cam != null and (n as Node3D).global_position.distance_to(cam.global_position) < 12.0:
			return true
	return Cinematic.now_from.contains(String(whose))


## Two who wait for you to come within SHOW_RADIUS, and you are within it of both.
func _two_at_once() -> void:
	if Cinematic.is_playing():
		return
	var near: Array[String] = []
	for g: Node in _games():
		var her: Node3D = g.get("pony")
		if g.call("waiting") and CharGame.flat(her.global_position, player.global_position) < CharGame.SHOW_RADIUS:
			near.append(String(_id(her)))
	if near.size() > 1:
		near.sort()
		watch.bad(self, "%s and %s both begin here" % [near[0], near[1]], Vector3.INF, {}, 0.7)
