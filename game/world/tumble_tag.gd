extends Node3D
## TUMBLE'S TAG (docs/REVEAL.md, the Steward's route): she knew every pony in the valley.
##
## From three sent she has something to say each morning about how quiet it is getting; none of it is an
## accusation. From six, or once your pens are empty, she is on your step with a tag of her own, so happy
## she can not stand still. Fix her bow (E) or do not: she goes. Up past the board to Sunny Acres, and
## she stops twice to wave. On the way you can still take the tag off her. Then she stays, and two
## mornings later there is another one. If you let her: a finder's fee.
## She can not wait past dusk. At the door she looks round for you, and you see her go in, wherever you are.
## Nothing takes her off her way but you: not a game, not a cart in the road.
## The Mayor said nopony had ever come back. Tumble says she will be the first.
##
## In the story: vars tumble_word (the day she last spoke), tumble_off (the day you took it off her);
## flag tumble_gone (she is not in the valley any more: ranch.gd _is_present).

const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")

const WHO := &"tumble"
const GONE := "tumble_gone"
const WORDS_FROM := 3
const TAG_FROM := 6
const AGAIN := 2
const FEE := 1500
const PACE := 2.1
const WORDS: Array[String] = ["Fewer names! I'm getting faster!", "I went to visit. Nopony was in.", "Do I get a family too?", "I'm waving. They must be busy."]
## Where she goes, x and z: from your step, east of the board, to the door of Sunny Acres.
const WAY: Array[Vector2] = [Vector2(-76.6, -18.0), Vector2(-76.6, -6.5), Vector2(-81.5, -1.4)]
const COLOR := Color(1.0, 0.6, 0.3)

## On her: she is not at your heel now, nor anypony's helper (char_games/tumble_helper.gd, ranch.gd).
const OWN_WAY := &"own_way"
## At the door she waits for you: this long if you are there, this long if you are not.
const LOOKS_ROUND := 3.0
const LOOKS_LONG := 20.0
const WITH_HER := 15.0
## No nearer in this long: something is in her way, and she hops over it.
const STUCK := 1.2

enum { NONE, STEP, BUSY, GOES, DOOR }

var ranch: Node3D
var player: CharacterBody3D
var state := NONE
var _tag: Node3D
var _lead: Marker3D
var _day := 0
var _leg := 0
var _wait := 0.0
var _at := Vector3.ZERO
var _near := INF
var _still := 0.0
var _door_t := 0.0
var _heard := false
var _phase := 0


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "TumbleTag"
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


func _story() -> Object:
	return ranch.call("get_story")


func _var(k: String, d: Variant) -> Variant:
	return _story().call("get_var", k, d)


func _her() -> Npc:
	return (ranch.get("people") as Node).call("npc", WHO)


func _g(p: Vector2) -> Vector3:
	return ranch.call("_ground_point", Vector3(p.x, 0, p.y))


func _door() -> Transform3D:
	return (ranch.call("first_sight") as Node3D).call("_door")


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


## Is there a tag on her this morning? `off`: the day you last took one off her, or -1.
static func due(sent: int, left: int, off: int, day: int) -> bool:
	return (sent >= TAG_FROM or sent >= WORDS_FROM and left == 0) and (off < 0 or day >= off + AGAIN)


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	if _story() == null or str(_var("reveal_route", "")) != "steward" or bool(_story().call("has_flag", GONE)) \
			or not bool(_story().call("has_flag", "tumble_joined")) or _her() == null:
		return
	var sent := int(_var("gray_sent", 0))
	if state == STEP and phase >= 2:
		# She waited for you as long as she could.
		ranch.call("_toast", "Tumble could not wait!")
		_go()
		return
	if state != NONE or phase >= 2 or not bool(ranch.call("scene_free")):
		return
	var left: int = (ranch.call("_owned_named_ids") as Array).size()
	if due(sent, left, int(_var("tumble_off", -1)), day):
		_on_the_step()
	elif sent >= WORDS_FROM and int(_var("tumble_word", -1)) < day and _flat(_her().global_position) < 7.0:
		_story().call("set_var", "tumble_word", day)
		BarkScript.pop(_her(), WORDS[(sent - WORDS_FROM) % WORDS.size()], 3.6, WHO)


## The sheet came off Spike's plan (heist_board.gd): nopony goes up again, and she had not gone yet.
func leave_off() -> void:
	if state in [STEP, GOES, DOOR]:
		state = NONE
		_off_with_it()
		_her().set_mode_follow(player)


func lead() -> Node3D:
	if not state in [STEP, GOES, DOOR] or _her() == null:
		return null
	_lead.global_position = _her().global_position
	return _lead


## What the card says of it (systems/objective.gd).
func card() -> String:
	return "tumble" if state == STEP else "card:Tumble is off to Sunny Acres"


func offer(_p: Vector3) -> String:
	if _her() == null or Cinematic.is_playing() or _flat(_her().global_position) > 2.6:
		return ""
	return {STEP: "fix her bow", GOES: "take the tag off", DOOR: "take the tag off"}.get(state, "")


func use() -> bool:
	match offer(player.global_position):
		"fix her bow":
			_told()
			return true
		"take the tag off":
			_take_off()
			return true
	return false


func _on_the_step() -> void:
	state = STEP
	var t := _her()
	var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var out := house.global_basis.z.normalized()
	# (On the clear side of the door: the milk tower of the bear night stands on the other, over where she waited.)
	var at: Vector3 = ranch.call("_ground_point", house.global_position + out * 7.0 + out.cross(Vector3.UP) * 2.0)
	# (If you are looking, she trots there; else she has been there since before it was light.)
	_at = at
	_heard = false
	t.set_meta(OWN_WAY, true)
	t.add_collision_exception_with(player)
	t.set_mode_stand(at)
	if _flat(at) > 14.0:
		t.global_position = at + Vector3(0, 0.2, 0)
	else:
		t.set_mode_walk_to(at)
	_tag = Worn.put_on(t)
	t.act(&"happy", &"hop")


func _told() -> void:
	state = BUSY
	_heard = true
	var t := _her()
	t.set_meta(&"in_scene", true)
	var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var out := house.global_basis.z.normalized()
	t.set_mode_stand(t.global_position)
	var f := t.global_position
	var to := (player.global_position - f) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.3 else out
	# (To you, whichever way she stood: the whole of it is her front, and the tag on it.)
	t.set("_yaw", atan2(-to.x, -to.z))
	var side := to.cross(Vector3.UP)
	var cin := Cinematic.shared(get_tree())
	var say := func(secs: float, text: String) -> void:
		_later(secs, func() -> void:
			cin.line(text, WHO)
			BarkScript.narrate(cin, WHO, text)
			t.act(&"happy", &"hop"))
	# You are standing right in front of her: the camera is where your eyes are.
	player.visible = false
	await cin.play([
		{"from": f + to * 2.2 + side * 2.7 + Vector3(0, 1.25, 0), "to": f + to * 1.9 + side * 2.4 + Vector3(0, 1.2, 0), "look": f + Vector3(0, 0.9, 0), "time": 4.0, "fov": 38.0,
			"call": func() -> void: say.call(0.5, "I got picked! A home! A real one!")},
		{"from": f + to * 2.5 + side * 0.4 + Vector3(0, 1.2, 0), "look": f + Vector3(0, 1.2, 0), "time": 4.2, "fov": 30.0, "ease": "hold",
			"call": func() -> void:
				MayorIntroScript.wear(t, &"grin")
				say.call(0.6, "I'll come back! I'll be the first!")},
		# The camera stays where you are. It is a small tag, and it is on straight now.
		{"from": f + to * 2.5 + Vector3(0, 0.8, 0), "look": f + Vector3(0, 0.55, 0), "time": 2.6, "fov": 18.0, "ease": "hold"},
	], {"freeze": [player], "host": ranch})
	player.visible = true
	t.remove_meta(&"in_scene")
	if MayorIntroScript.face(t) != null:
		MayorIntroScript.face(t).drop()
	_go()


func _later(secs: float, f: Callable) -> void:
	Cinematic.cue(self).tween_callback(f).set_delay(secs)


func _go() -> void:
	state = GOES
	_leg = 0
	_wait = 0.0
	var t := _her()
	t.set_meta(&"pace", t.walk_speed)
	t.walk_speed = PACE
	_toward(_g(WAY[0]))


func _toward(at: Vector3) -> void:
	_near = INF
	_still = 0.0
	_her().set_mode_walk_to(at)


func _physics_process(delta: float) -> void:
	if state == NONE or state == BUSY:
		return
	var t := _her()
	if t == null:
		_off_with_it()
		state = NONE
		return
	if Cinematic.is_playing():
		return
	if state == STEP:
		if t.mode == Npc.Mode.FOLLOW:
			t.set_mode_walk_to(_at)
		return
	if state == DOOR:
		_door_t += delta
		if t.mode != Npc.Mode.STAND:
			t.set_mode_stand(t.global_position)
		var with_her := _flat(t.global_position) < WITH_HER
		if (_door_t > (LOOKS_ROUND if with_her else LOOKS_LONG) or _phase == 3) and bool(ranch.call("scene_free")):
			_in_she_goes()
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_toward(_g(WAY[_leg]))
		return
	var at := WAY[_leg]
	if Vector2(t.global_position.x, t.global_position.z).distance_to(at) > 0.9:
		_keep_going(t, delta)
		return
	_leg += 1
	if _leg >= WAY.size():
		state = DOOR
		_door_t = 0.0
		t.set_mode_stand(t.global_position)
		t.watch = player
		t.act(&"happy", &"hop")
		return
	# Round she turns, and waves.
	_wait = 2.2
	t.set_mode_stand(t.global_position)
	t.watch = player
	t.act(&"happy", &"hop")
	BarkScript.pop(t, ["Bye, house!", "Bye, you!"][_leg - 1], 2.0, WHO)


## On, whatever got hold of her or stands in the road.
func _keep_going(t: Npc, delta: float) -> void:
	var to := _g(WAY[_leg])
	if t.mode != Npc.Mode.WALK_TO or t.walk_target.distance_to(to) > 0.5:
		_toward(to)
		return
	var left := t.global_position.distance_to(to)
	if left < _near - 0.25:
		_near = left
		_still = 0.0
		return
	_still += delta
	if _still > STUCK and (t.hop_past() or _still > 4.0 * STUCK):
		if _still > 4.0 * STUCK:
			t.global_position = to + Vector3(0, 0.2, 0)
		_near = INF
		_still = 0.0


func _off_with_it() -> void:
	if _tag != null and is_instance_valid(_tag):
		_tag.queue_free()
	_tag = null
	var t := _her()
	if t != null:
		t.remove_meta(OWN_WAY)
		t.remove_collision_exception_with(player)
		if t.has_meta(&"pace"):
			t.walk_speed = t.get_meta(&"pace")


## What came off her stays there till you have gone away from it.
func _lay(n: Node3D) -> void:
	ranch.call("_sound_call", &"play_at", [&"card_flip", n.global_position])
	while is_instance_valid(n) and _flat(n.global_position) < 40.0:
		await get_tree().create_timer(1.0).timeout
	if is_instance_valid(n):
		n.queue_free()


## She looks at it in the grass for a bit. She is not a pony who asks twice.
func _take_off() -> void:
	state = NONE
	var t := _her()
	# Up over her ears it comes, and down in the grass between the two of you, and there it lies.
	var worn := _tag
	_tag = null
	_off_with_it()
	_story().call("set_var", "tumble_off", _day)
	if worn != null and is_instance_valid(worn):
		var to := (player.global_position - t.global_position) * Vector3(1, 0, 1)
		var at: Vector3 = ranch.call("_ground_point", t.global_position + to * 0.55)
		worn.call("fly_off", at + Vector3(0, 1.25, 0), 0.8, func() -> void: _lay(worn.call("drop", self, at, 0.35)))
	SceneSound.play(ranch, &"letters_flutter", -14.0)
	t.act(&"sad")
	BarkScript.pop(t, "Oh. Okay! Maybe next time.", 3.4, WHO)
	t.set_mode_follow(player)


## In she goes, and you see it, wherever you are.
func _in_she_goes() -> void:
	state = BUSY
	var t := _her()
	var d := _door()
	var fs := ranch.call("first_sight") as Node3D
	var p := func(x: float, y: float, z: float) -> Vector3: return ranch.call("_ground_point", d * Vector3(x, 0, z)) + Vector3(0, y, 0)
	t.set_meta(&"in_scene", true)
	var aside := StageActor.clear_set(ranch, d * Vector3(0, 0, 4.0), 12.0)
	var signs: Array[Node3D] = []
	for n in ranch.get_children():
		if n is Node3D and String(n.name).begins_with("Sign") and (n as Node3D).visible and (n as Node3D).global_position.distance_to(d.origin) < 5.0:
			signs.append(n)
			n.visible = false
	t.set_mode_stand(p.call(0.0, 0.0, 2.8))
	t.global_position = p.call(0.0, 0.05, 2.8)
	t.set_physics_process(false)
	var vis := t.get_node(^"Visuals") as Node3D
	var turn := func(way: Vector3) -> void: vis.rotation.y = atan2(-way.x, -way.z) - t.rotation.y
	turn.call(d.basis.z)
	player.visible = false
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": p.call(1.5, 1.35, 6.4), "to": p.call(1.2, 1.3, 5.8), "look": p.call(0.0, 0.95, 2.8), "time": 3.4, "fov": 38.0,
			"call": func() -> void:
				fs.call("_shine", true)
				SceneSound.play(ranch, &"okay_sparkle", -10.0, 0.8)
				MayorIntroScript.wear(t, &"grin")
				t.act(&"happy", &"hop")
				if not _heard:
					_later(0.6, func() -> void:
						cin.line("I'll come back! I'll be the first!", WHO)
						BarkScript.narrate(cin, WHO, "I'll come back! I'll be the first!"))},
		{"from": p.call(-3.0, 1.7, 9.4), "to": p.call(-2.7, 1.7, 8.4), "look": p.call(0.0, 1.5, 0.0), "time": 3.2, "fov": 40.0,
			"call": func() -> void:
				turn.call(-d.basis.z)
				t.set("_one_shot", false)
				t.call("_play", &"trot")
				var tw := t.create_tween()
				tw.tween_property(t, "global_position", d.origin - d.basis.z * 1.0, 1.9)
				tw.tween_callback(func() -> void: t.visible = false)
				_later(2.5, func() -> void:
					fs.call("_shine", false)
					SceneSound.play(ranch, &"rump_thud", -6.0, 0.9))},
		# The door is shut. That is all.
		{"from": p.call(0.0, 1.5, 6.6), "to": p.call(0.0, 1.5, 6.2), "look": p.call(0.0, 1.6, 0.0), "time": 3.0, "fov": 38.0, "ease": "linear"},
	], {"freeze": [player], "host": ranch})
	fs.call("_shine", false)
	for n in signs:
		if is_instance_valid(n):
			n.visible = true
	StageActor.restore_set(aside)
	player.visible = true
	_off_with_it()
	_story().call("set_flag", GONE)
	_story().call("set_var", "gray_sent", int(_var("gray_sent", 0)) + 2)
	(ranch.call("pump") as Node).call("note", ["ffa055", "6ec3ff"])
	(ranch.get("_economy") as Object).call("grant", FEE)
	(ranch.get("people") as Node).call("populate")
	ranch.call("_toast", "Tumble went to Sunny Acres. +%d bits" % FEE)
	ranch.call("save_game")
	state = NONE
