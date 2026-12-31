extends Node3D
## SMALL THINGS TO STUMBLE ON (world/vegas_story.gd): a claw that means it one time in five, a hat nopony came back for, the nachos.

const GameProps := preload("res://world/game_props.gd")
const MachineScript := preload("res://world/vegas_machine.gd")

var s: Node3D
var place: Node3D
var _busy := false
var _tries := 0
var machine: MachineScript


func setup(story: Node3D) -> void:
	name = "Finds"
	s = story
	place = s.get("place")
	machine = MachineScript.new()
	add_child(machine)
	machine.setup(s)


## [room, x, z, how near, what you do]
const ALL: Array = [
	[&"arcade", 50.3, 9.4, 1.5, "play SWARM: 2 bits"],
	[&"arcade", 36.0, 8.4, 2.2, "try the claw: 2 bits, 1 in 5 wins 8"], [&"arcade", 37.0, -8.6, 2.2, "look in the booth"], [&"arcade", 31.4, -9.0, 1.9, "look in the box"],
	[&"arcade", 32.0, 8.6, 1.8, "dance"], [&"hall", -8.7, 13.4, 2.4, "try the nachos"], [&"stage", -66.0, -9.4, 2.6, "sit in the shell"], [&"stage", -44.5, -10.4, 2.6, "look in the hat"],
]


func offer(from: Vector3) -> String:
	if _busy:
		return ""
	var o: Vector3 = place.get("O")
	for r: Array in ALL:
		if place.get("room") == r[0] and Vector2(from.x - o.x - r[1], from.z - o.z - r[2]).length() < r[3]:
			return r[4]
	return ""


func use(from: Vector3) -> bool:
	match offer(from):
		"try the claw: 2 bits, 1 in 5 wins 8":
			_claw()
		"play SWARM: 2 bits":
			_swarm()
		"look in the booth":
			_booth()
		"look in the box":
			_say("One brown hat. Nopony's come back for it.")
		"dance":
			_dance()
		"try the nachos":
			s.call("your_face", &"dazed", 2.4)
			_say("Nachos. With carrot soup on. It's a buffet.")
		"sit in the shell":
			_say("It says STAR on it. In eleven places.")
		"look in the hat":
			_hat()
		_:
			return false
	return true


func _say(text: String) -> void:
	s.call("snd", "pop", (s.get("player") as Node3D).global_position, -4.0)
	s.call("hint", text)
	_busy = true
	await get_tree().create_timer(2.5, false).timeout
	_busy = false


func _swarm() -> void:
	if not s.call("pay", MachineScript.COST):
		s.call("hint", "It wants 2 bits")
		return
	_busy = true
	machine.play()
	await machine.over
	_busy = false


## It has him. It has him! One time in five it does, as it says on the glass: 2 in, 8 out.
const CLAW_COST := 2
const CLAW_PAYS := 8
const CLAW_ODDS := 5


static func claw_wins(roll: int) -> bool:
	return roll % CLAW_ODDS == 0


func _claw() -> void:
	if not s.call("pay", CLAW_COST):
		s.call("hint", "It wants 2 bits")
		return
	_busy = true
	_tries += 1
	var won := claw_wins(randi())
	var m := (place.call("group", &"arcade") as Node).find_child("Claw", true, false) as Node3D
	var c := m.find_child("Claw", true, false) as Node3D
	var top := c.position
	var bear := GameProps.make_vegas(&"vg_pdog")
	m.add_child(bear)
	bear.scale = Vector3.ONE * 0.42
	bear.visible = false
	var tw := c.create_tween()
	tw.tween_property(c, "position", top + Vector3(0.35, 0, 0), 0.7)
	tw.tween_property(c, "position", top + Vector3(0.35, -0.72, 0), 0.8)
	tw.tween_callback(func() -> void:
		bear.visible = true
		s.call("snd", "grab", m.global_position, 0.0))
	tw.tween_method(func(k: float) -> void:
		c.position = top + Vector3(lerpf(0.35, -0.3, maxf(0.0, k * 2.0 - 1.0)), -0.72 + 0.72 * minf(1.0, k * 2.0), 0)
		bear.position = c.position + Vector3(0, -1.0, 0), 0.0, 1.0, 1.7)
	if won:
		tw.tween_property(bear, "position", Vector3(-0.45, 0.35, 1.0), 0.45).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			s.call("snd", "win", m.global_position, 0.0)
			s.call("your_face", &"happy", 2.4))
		tw.tween_property(bear, "position:y", 0.9, 0.22).set_ease(Tween.EASE_OUT)
		tw.tween_property(bear, "position:y", 0.35, 0.22).set_ease(Tween.EASE_IN)
	else:
		tw.tween_callback(func() -> void: s.call("snd", "lose", m.global_position, -6.0))
		tw.tween_property(bear, "position:y", 1.1, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(bear.queue_free)
	tw.tween_property(c, "position", top, 0.5)
	await tw.finished
	_busy = false
	if won:
		s.call("grant", CLAW_PAYS)
	s.call("hint", "+8 bits. They kept the bear" if won else ["So close!", "It waved at you", "It has been in there nine years", "Somepony did win. Once"][(_tries - 1) % 4])


## Whoever is in there does not mind.
func _booth() -> void:
	_busy = true
	var two: Array[StageActor] = []
	for id: StringName in [&"lyra", &"bonbon"]:
		if not s.call("is_sent", id):
			while not StageActor.may_stand(id):
				await get_tree().process_frame
			var b: Vector2 = place.get("BOOTH")
			var a := StageActor.spawn(self, id, place.call("at", b.x - 0.35 + 0.7 * two.size(), b.y + 1.9))
			a.face(place.call("at", b.x, b.y + 6.0))
			a.express(&"laugh" if id == &"lyra" else &"grin", 0.0)
			two.append(a)
	if two.is_empty():
		_say("Empty. Four pictures of nopony.")
		return
	var at: Vector2 = place.get("BOOTH")
	var shots: Array = []
	for k in 3:
		shots.append({"from": place.call("at", at.x + 0.2, at.y + 5.0, 1.6), "look": place.call("at", at.x, at.y + 1.8, 1.25), "time": 1.1, "fov": 40.0, "flash": 0.35, "ease": "hold", "call": func() -> void:
			s.call("snd", "flash", player_at(), 0.0)
			for i in two.size():
				two[i].express([&"laugh", &"dazed_goofy", &"smug", &"gasp"][(k + i) % 4], 0.0)
				(load("res://world/gala_crowd.gd") as GDScript).call("manner", two[i], ["left", "up", "right"][(k + i) % 3], 1.0)
			if k == 2:
				# There was somepony behind them.
				var g: StageActor = s.get("guide")
				g.global_position = place.call("at", at.x + 0.15, at.y + 0.9)
				g.face(place.call("at", at.x, at.y + 6.0))
				g.express(&"grin", 0.0)})
	await s.call("film", shots)
	for a in two:
		a.queue_free()
	var g: StageActor = s.get("guide")
	s.call("put", g, at.x + 2.6, at.y + 3.0, at.x, at.y + 4.0)
	_busy = false
	s.call("hint", "Lyra, Bon Bon. And one more.")


func player_at() -> Vector3:
	return (s.get("player") as Node3D).global_position


func _dance() -> void:
	_busy = true
	for k in 4:
		(load("res://world/gala_crowd.gd") as GDScript).call("manner", s.call("visuals"), ["left", "right", "up", "down"][k], 0.45)
		s.call("snd", "ding", player_at(), -4.0, 9.0, [1.0, 1.12, 1.26, 1.5][k])
		await get_tree().create_timer(0.48, false).timeout
	s.call("hint", "TOO MANY LEGS")
	await get_tree().create_timer(1.6, false).timeout
	_busy = false


## A rabbit. He would rather not be asked.
func _hat() -> void:
	_say("There's a rabbit in it. He is reading.")
