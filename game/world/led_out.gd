extends Node3D
## LED OUT. The color was short, and the Collectors took a pony with a name for it. It used to happen in the
## night with a line of text (a player went from five ponies to two and never saw one go). Now you see it:
## that morning the Collector who counted your ponies over the fence (happenings.gd) walks her down the road
## from your step to Sunny Acres, past you, with a tag on.
##
## ranch.gd collectors_take_owed() says who; by then she is off the books. In the story: var led_out, those
## you have not seen go yet.

const Worn := preload("res://world/worn_tag.gd")
const HappeningsScript := preload("res://world/happenings.gd")
const GameProps := preload("res://world/game_props.gd")
const TagScript := preload("res://world/tumble_tag.gd")
const HeadTurn := preload("res://encounters/head_turn.gd")
const VAR := "led_out"
## EVERYPONY THEY EVER TOOK, and she can be got back (owner 2026-12-24: "how are we supposed to get the good ending if
## we have to kill ponies"): she is not in the grass again next morning, she is in there, and first in line for the
## chute on the big night (night_heist.gd). You did not send her.
const TAKEN := "taken_ids"
const NightHeist := preload("res://world/night_heist.gd")
## Whom they never take: anypony with a story of her own (they took Fluttershy on Day 4 and Trixie on Day 5, and with
## them most of what the valley has to show). Of the ones you know from the road, not these two either.
const OWN_STORY: Array[StringName] = [&"braeburn", &"marblepie"]
const WHY := "Short on color. She'll do."
const HERS := "I thought I lived here."

var ranch: Node3D
var player: CharacterBody3D
var _busy := false


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "LedOut"
	ranch = ranch_
	player = player_


func _story() -> Object:
	return ranch.call("get_story")


static func add(story: Object, id: StringName) -> void:
	var q: Array = (story.call("get_var", VAR, []) as Array).duplicate()
	q.append(String(id))
	story.call("set_var", VAR, q)
	var all: Array = (story.call("get_var", TAKEN, []) as Array).duplicate()
	if not all.has(String(id)):
		all.append(String(id))
	story.call("set_var", TAKEN, all)


static func may_take(id: StringName) -> bool:
	return NightHeist.WHO.has(id) and not OWN_STORY.has(id)


## What the card says: why, and who.
static func card(names: Array) -> String:
	return "Color was short. They took %s." % (names[0] if names.size() == 1 else "%s and %d more" % [names[0], names.size() - 1])


func tick(phase: int) -> void:
	# (It comes to her wherever she is, so scene_free() is not enough: that also says yes, with no wait, to whatever she walked up to, and
	# this began on the heels of that one.)
	if _busy or phase > 1 or _story() == null or not bool(ranch.call("by_itself")) or Cinematic.is_playing() or not _by_the_road():
		return
	var all: Array = _story().call("get_var", VAR, [])
	# (Brought home before you ever saw her go: it would say she is taken with her standing in the valley.)
	var home: Array = (_story().call("get_var", "heist_out", []) as Array).map(func(id: Variant) -> String: return String(id))
	var q := all.filter(func(id: Variant) -> bool: return not home.has(String(id)))
	if q.size() != all.size():
		_story().call("set_var", VAR, q)
	if not q.is_empty() and StageActor.may_stand(StringName(str(q[0]))):
		_show(q.duplicate())


## THEY GO PAST YOU, so you are there: your own door is, and Sunny Acres'. From wherever you ran it was a cut across the valley (the soak,
## 2027-01-01). Not by the road this morning: they come on another.
const BY := 18.0
func _by_the_road() -> bool:
	var you := Vector2(player.global_position.x, player.global_position.z)
	return Geometry2D.get_closest_point_to_segment(you, TagScript.WAY[0] + Vector2(0, -3.0), TagScript.WAY[1]).distance_to(you) < BY


func _g(p: Vector2, up := 0.0) -> Vector3:
	return (ranch.call("_ground_point", Vector3(p.x, 0, p.y)) as Vector3) + Vector3(0, up, 0)


func _show(q: Array) -> void:
	_busy = true
	var a: Vector2 = TagScript.WAY[0] + Vector2(0, -3.0)
	var b: Vector2 = TagScript.WAY[1]
	var way := (b - a).normalized()
	var out := Vector2(-way.y, way.x)
	var mid := a.lerp(b, 0.5)
	var aside := StageActor.clear_set(ranch, _g(mid), 14.0)
	var set_ := Node3D.new()
	add_child(set_)
	var her := StageActor.spawn(set_, StringName(str(q[0])), _g(a))
	her.express(&"worried", 0.0)
	Worn.put_on(her)
	var him: Npc = HappeningsScript.collector(set_, _g(a + way * 2.6))
	him.set_physics_process(false)
	him.global_position = _g(a + way * 2.6)
	var vis := him.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.global_rotation.y = atan2(-way.x, -way.y)
	him.call("_play", &"walk")
	var cin := Cinematic.shared(get_tree())
	var eye := mid + out * 3.6
	player.visible = false
	var walk := func(from: float, to: float, secs: float) -> void:
		her.clip(&"walk")
		her.global_position = _g(a.lerp(b, from))
		her.face(_g(b))
		her.glide([_g(a.lerp(b, to))], secs)
		him.global_position = _g(a.lerp(b, from) + way * 2.6)
		him.create_tween().tween_property(him, "global_position", _g(a.lerp(b, to) + way * 2.6), secs)
	await cin.play([
		# From the road they come down: beside it is the corner of a house.
		{"from": _g(a.lerp(b, 0.8) + out * 0.9, 1.5), "to": _g(a.lerp(b, 0.76) + out * 0.8, 1.45), "look": _g(a + way * 3.0, 1.1), "time": 4.2, "fov": 40.0,
			"call": func() -> void:
				walk.call(0.0, 0.34, 4.2)
				him.create_tween().tween_callback(func() -> void:
					# (Skipped, he is gone, and it may be another film that plays by now.)
					if cin.playing and is_instance_valid(him):
						cin.line(WHY)
						him.set_talking(true, 0.55)
						him.create_tween().tween_callback(func() -> void:
							if is_instance_valid(him):
								him.set_talking(false)).set_delay(1.8)).set_delay(0.8)},
		# Past you.
		{"from": _g(eye, 1.3), "look": _g(mid - way * 1.2, 1.0), "look_to": _g(mid + way * 1.6, 1.0), "time": 4.4, "fov": 38.0, "ease": "linear",
			"call": func() -> void:
				walk.call(0.36, 0.7, 4.4)
				var turn: Node = HeadTurn.attach(her.body)
				if turn != null:
					turn.create_tween().tween_property(turn, "yaw", 0.6 * signf(way.cross(out)), 0.8).set_delay(0.9)
				her.create_tween().tween_callback(func() -> void:
					if cin.playing and is_instance_valid(her):
						her.speak("none", HERS, cin)).set_delay(1.2)},
		{"from": _g(a - way * 2.0 + out * 1.2, 1.7), "to": _g(a - way * 1.6 + out * 1.1, 1.65), "look": _g(b, 0.9), "time": 3.6, "fov": 40.0, "ease": "linear",
			"call": func() -> void: walk.call(0.7, 1.0, 3.6)},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	set_.queue_free()
	player.visible = true
	_story().call("set_var", VAR, [])
	var names := q.map(func(id: Variant) -> String:
		var d := load("res://data/ponies/%s.tres" % id) as PonyData
		return d.display_name if d != null else String(id).capitalize())
	ranch.call("_toast", card(names))
	ranch.call("save_game")
	_busy = false
