extends Node3D
## THE GLADMANE CONTEST (world/vegas_story.gd): five of him in a row. Do what the one before you did, and what the one before
## her did. One of the five has a mustache on, and is very good; he comes third.

const GameProps := preload("res://world/game_props.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
const KEYS := {"up": &"move_forward", "down": &"move_back", "left": &"move_left", "right": &"move_right"}
const LONG := [3, 4, 5]

var s: Node3D
## The step that is being waited for.
var wanted := ""
var place: Node3D


func setup(story: Node3D) -> void:
	name = "Contest"
	s = story
	place = s.get("place")


static func figure(n: int, seed_: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array[String] = []
	while out.size() < n:
		var id: String = ["up", "down", "left", "right"][rng.randi() % 4]
		if out.is_empty() or out[-1] != id:
			out.append(id)
	return out


func _p(x: float, z: float, up := 0.0) -> Vector3:
	return place.call("at", float(place.get("STAGE_X")) + x, float(place.get("STAGE_Z")) + z, up)


func run() -> void:
	var sx: float = place.get("STAGE_X")
	var sz: float = place.get("STAGE_Z")
	var flam: StageActor = s.get("flam")
	var him: StageActor = s.get("gladmane")
	var guests: Array = (s.get("crowd") as Node).get("who")
	s.call("put", flam, sx + 8.4, sz - 2.6, sx + 4.0, sz + 6.0)
	s.call("put", him, sx - 1.6, sz - 4.4, sx - 1.6, sz + 8.0)
	Folk.put_on(him.body, &"cr_mustache")
	var in_it: Array[Node3D] = []
	for i in [2, 7]:
		var g: Node3D = guests[i]
		g.global_position = _p([-5.2, 5.2][in_it.size()], -4.4)
		g.rotation.y = PI
		(s.get("crowd") as Node).get("rest")[i] = PI
		Folk.put_on(Crowd._body(g), &"vg_pomp")
		in_it.append(g)
	in_it.insert(1, him)
	s.call("wear", &"vg_suit")
	s.call("wear", &"vg_pomp")
	s.call("you", sx + 1.9, sz - 4.0, sx + 1.9, sz + 8.0)
	s.call("put", s.get("guide"), sx + 14.0, sz - 3.0, sx + 2.0, sz - 3.0)
	await s.call("film", [
		{"from": _p(-7.6, 1.6, 1.9), "to": _p(3.6, 2.2, 1.9), "look": _p(-5.0, -4.4, 1.5), "look_to": _p(2.6, -4.4, 1.5), "time": 5.4, "fov": 46.0, "with_you": true, "call": func() -> void:
			s.call("say", flam, "contest", "Who is the REAL Gladmane? Nopony cares! Best one wins!")},
		s.call("face_shot", him, 0.4, 2.1, 3.0, func() -> void:
			him.express(&"smug", 0.0)
			s.call("say", him, "never", "Never met him, sugar.")),
	], true)
	s.call("hold_you", true)
	s.call("play", "lounge", -8.0)
	var keys: CanvasLayer = KeysScript.new()
	add_child(keys)
	var right := 0
	for round_ in LONG.size():
		var steps := figure(LONG[round_], randi())
		var who: Node3D = in_it[round_]
		_lens(who)
		await get_tree().create_timer(0.7, false).timeout
		for id in steps:
			Crowd.manner(who, id, 0.5)
			s.call("snd", "ding", who.global_position, -4.0, 9.0, {"up": 1.33, "down": 0.75, "left": 0.9, "right": 1.12}[id])
			await get_tree().create_timer(0.62, false).timeout
		_lens(s.call("visuals"))
		keys.call("show_keys", [[&"move_forward", ""], [&"move_back", ""], [&"move_left", ""], [&"move_right", "the same again"]])
		var ok := true
		for id in steps:
			wanted = id
			var got := await _key()
			wanted = ""
			Crowd.manner(s.call("visuals"), got, 0.42)
			s.call("snd", "ding", (s.get("player") as Node3D).global_position, -2.0, 9.0, {"up": 1.33, "down": 0.75, "left": 0.9, "right": 1.12, "": 0.6}[got])
			if got != id:
				ok = false
				break
			await get_tree().create_timer(0.2, false).timeout
		keys.call("show_keys", [])
		right += int(ok)
		s.call("snd", "claps" if ok else "laugh", _p(0, 5.0), -3.0, 20.0)
		s.call("bark", flam, ["Uh-huh!", "Uh-HUH-huh!", "That's him! That's HIM!"][round_] if ok else "They love it anyway!", 1.8)
		await get_tree().create_timer(1.4, false).timeout
	keys.queue_free()
	s.call("hold_you", false)
	(s.get("player") as Node).set_physics_process(false)
	await s.call("film", [
		{"from": _p(1.6, 3.4, 2.0), "to": _p(1.6, 2.8, 1.9), "look": _p(0.6, -4.2, 1.5), "time": 4.6, "fov": 50.0, "with_you": true, "call": func() -> void:
			s.call("snd", "win", _p(0, 0), 0.0)
			s.call("say", flam, "third", "Second, the filly! And third... you, with the mustache.")},
		s.call("face_shot", him, -0.4, 1.9, 3.4, func() -> void:
			him.express(&"gasp", 0.0)
			s.call("after", 0.6, func() -> void: s.call("say", him, "recount", "THIRD?"))),
	])
	Folk.take_off(him.body, &"cr_mustache")
	for g: Node3D in [in_it[0], in_it[2]]:
		Folk.take_off(Crowd._body(g), &"vg_pomp")
	s.call("undress")
	s.call("grant", 60 + 40 * right)
	s.call("_fill", &"stage")


func _lens(on: Node3D) -> void:
	var p := on.global_position
	s.call("lens", p + Vector3(1.1, 1.9, 5.2), p + Vector3(0, 1.25, 0), 44.0)


func _key() -> String:
	var t := 0.0
	while t < 6.0:
		await get_tree().process_frame
		# (Six seconds went by behind the menu, and that was his step missed.)
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		for id: String in KEYS:
			if s.call("pressed", KEYS[id]):
				return id
	return ""
