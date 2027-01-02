extends Node3D
## THE LAST ONE (docs/REVEAL.md, the Steward's route, its end): nothing left to send but Spike, then you.
##
## Eight sent or more, and not one pony with a name left in your pens. In the morning Spike is on the step with a tag
## round his neck. He has packed. He goes ahead of you to Sunny Acres, next door, the long way round: the barn,
## the empty pens, his own spot by the mailbox. He waits for you at each. At the door: E knocks. Or do not: nopony makes you. He will be on the step tomorrow.
## The morning after that the door is open and the Mayor is beside it. There is nopony else.
## Or stand by her instead of at the door: "after you" (she goes in, and you have her place).
## You know the way: the hall, the coats, the balcony. There is a hook with your name.
## Then your house, and the valley, and on the road into it somepony new (world/more_acres.gd).
##
## It is not saved: the save is the morning before the door. Every time you come back, it is open.
## In the story: vars last_spike (the day he went), last_seen (you were in there once).

const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const BarkScript := preload("res://ui/bark.gd")
const PressScript := preload("res://world/sight_press.gd")
const Shift := preload("res://world/last_shift.gd")
const NightScript := preload("res://world/last_night.gd")
const MoreScript := preload("res://world/more_acres.gd")

const ENOUGH := 8
const PAY := 10000
const SPIKE_DAY := "last_spike"
const BEEN := "last_seen"
## The day her door last opened.
const OPENED := "last_opened"
const GREEN := Color("6fca4f")
const PACE := 2.7
const WAITS := 8.0
## Where he goes (x, z), round the barn and Sunny Acres to the pens, to his own spot by the mailbox, and up
## to the door; and what he says there ("" is only a corner).
const TALK: Array = [[Vector2(-77.1, -26.5), "I packed my own bag."], [Vector2(-93.0, -20.5), "I had a plan, you know."],
	[Vector2(-95.5, -11.0), ""], [Vector2(-94.8, 4.0), "It was loud here. Remember?"], [Vector2(-88.0, 13.0), ""],
	[Vector2(-72.4, 10.2), "You'll write. Right?"], [Vector2(-79.0, 4.0), ""], [Vector2(-82.0, -1.6), "You don't have to say anything."]]

enum { OFF, STEP, WALK, BUSY, OPEN, IN, DONE }

var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var spike: Node3D
var works: Node3D
var mayor: Npc
var _bag: Node3D
var _tag: Node3D
var _from := Transform3D.IDENTITY
var _said := 0
var _way: Array[Vector3] = []
var _rest := 0.0
var _now: StringName = &""
var _lead: Marker3D
var _day := 0
var _greeted := false
var _bow: Node3D
var _veil: ColorRect
var _hung := false


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "LastOne"
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)
	var layer := CanvasLayer.new()
	layer.layer = 91
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)


func _story() -> Object:
	return ranch.call("get_story")


func _var(k: String, d: Variant) -> Variant:
	return _story().call("get_var", k, d)


## `tumble`: she is still about (world/tumble_tag.gd), and he will not go before her.
static func due(route: String, sent: int, left: int, tumble := false) -> bool:
	return route == "steward" and sent >= ENOUGH and left == 0 and not tumble


func _tumble() -> bool:
	return bool(_story().call("has_flag", "tumble_joined")) and not bool(_story().call("has_flag", "tumble_gone"))


func _door() -> Transform3D:
	return (ranch.call("first_sight") as Node3D).call("_door")


func _g(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", p)


func _dark(on: bool, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0 if on else 0.0, secs)
	await tw.finished


func _later(secs: float, f: Callable) -> void:
	Cinematic.cue(self).tween_callback(f).set_delay(secs)


func tick(phase: int, day: int) -> void:
	_day = day
	if _story() == null:
		return
	var gone := int(_var(SPIKE_DAY, -1))
	if gone >= 0:
		_no_spike()
		# (Open when you saved today: open when you come back. It waited for a quiet moment like a scene, and with somepony's game begun
		# beside you the door you had quit at stayed shut: ending_probe.gd --stages=again, 2027-01-02.)
		if state == OFF and day > gone and phase < 2 and (int(_var(OPENED, -1)) == day or bool(ranch.call("scene_free"))):
			_open_door()
		elif state == OPEN and phase >= 2:
			_shut_door()
		return
	# (Ponies with a name. The color stock can stay in its pens: owner 2026-12-24.)
	var left: int = (ranch.call("_owned_named_ids") as Array).size()
	var run := int((ranch.call("runaway") as Node).get("state")) != 0
	if state == OFF and phase < 2 and not run and not _digging() and due(str(_var("reveal_route", "")), int(_var("gray_sent", 0)), left, _tumble()) and bool(ranch.call("scene_free")):
		_on_the_step()
	elif state in [STEP, WALK] and (phase >= 2 or left > 0):
		_home_again()


## The sheet came off his plan (heist_board.gd): he is not going anywhere.
func leave_off() -> void:
	if state in [STEP, WALK]:
		_home_again()


## He is in the middle of something with Maud: the wall is eaten, and Marble is still in there (caves_story.gd).
func _digging() -> bool:
	return bool(_story().call("has_flag", "caves_met")) and not bool(_story().call("has_flag", "caves_found"))


## Spike is on his way there, or he has been: no hiccups, no little films with him in them.
func has_spike() -> bool:
	return state != OFF or bool(_var("last_spike", false))


func lead() -> Node3D:
	if state == STEP:
		_lead.global_position = spike.global_position
		return _lead
	if state == WALK and not _way.is_empty():
		_lead.global_position = spike.global_position
		return _lead
	if state in [WALK, OPEN]:
		_lead.global_position = _door() * Vector3(0, 0, 2.0)
		return _lead
	return null


# --- Spike -----------------------------------------------------------------------------------------------

func _on_the_step() -> void:
	spike = ranch.get("spike")
	if spike == null:
		return
	state = STEP
	_from = spike.global_transform
	spike.set("staged", true)
	var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var out := house.global_basis.z.normalized()
	spike.global_position = _g(house.global_position + out * 7.0 + out.cross(Vector3.UP) * 1.6)
	spike.rotation.y = atan2(out.x, out.z)
	_tag = Worn.put_on(spike)
	_bag = GameProps.make(&"present")
	spike.add_child(_bag)
	_bag.position = Vector3(0.42, 0, 0.05)
	_bag.scale = Vector3.ONE * 0.55
	_said = 0


func _home_again() -> void:
	state = OFF
	for n: Variant in [_tag, _bag]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	spike.global_transform = _from
	spike.set("staged", false)
	spike.call("play_clip", &"idle")


func _no_spike() -> void:
	var s := ranch.get("spike") as Node3D
	if s != null and s.visible:
		s.visible = false
	if _bow == null:
		# A thin green line of it over Sunny Acres. The rest of the bands are what is left.
		var g := Color(0.55, 0.56, 0.58)
		_bow = NightScript.make_bow([g, g.darkened(0.1), g, GREEN, g.darkened(0.1), g])
		add_child(_bow)
		var d := _door()
		_bow.global_transform = Transform3D(d.basis, d.origin - d.basis.z * 14.0 - Vector3(0, 6.0, 0))


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func offer(p: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	# (She is laughing: that first.)
	var games: Variant = _games()
	if state in [WALK, OPEN] and games != null and bool(games.call("_ending_by_you")):
		return ""
	match state:
		STEP:
			return "come on, then" if _flat(spike.global_position) < 2.6 else ""
		WALK:
			return "knock" if _way.is_empty() and _flat(_door() * Vector3(0, 0, 1.0)) < 3.4 and spike.global_position.distance_to(_door().origin) < 9.0 else ""
		OPEN:
			# (Beside her, not at the door.)
			if mayor != null and _flat(mayor.global_position) < 1.75:
				return "after you"
			return "go in" if _flat(_door().origin) < 3.6 and absf(p.y - _door().origin.y) < 3.0 else ""
	return ""


func _games() -> Variant:
	var hunt: Variant = ranch.get("hunt")
	return hunt.get("encounters") if is_instance_valid(hunt) else null


## You knock, and whatever somepony had begun with you on the way here is over. (It went on under the whole of the end: the watch, 2026-12-31.)
func _leave_games() -> void:
	var games: Variant = _games()
	if games != null:
		for pony: Node3D in games.call("live_others", null):
			games.call("_char_end", pony)


func use() -> bool:
	match offer(player.global_position):
		"come on, then":
			state = WALK
			_way = _long_way()
			_rest = 3.2
			_said = 1
			_now = &""
			BarkScript.pop(spike, TALK[0][1], 3.0, &"spike")
			return true
		"knock":
			_knock()
			return true
		"go in":
			_go_in()
			return true
		"after you":
			_after_you()
			return true
	return false


func _physics_process(delta: float) -> void:
	if state == WALK:
		_walk_along(delta)
	elif state == OPEN and not _greeted and _flat(_door().origin) < 12.0:
		_greeted = true
		BarkScript.pop(mayor, "There's room at the back, dear.", 4.0, &"mayor")
	elif state == IN and works != null:
		var q: Vector3 = player.global_position - (works.get("ORIGIN") as Vector3)
		if not _hung and q.z > 12.0:
			_hung = true
			SceneSound.play(ranch, &"okay_sparkle", -14.0, 0.6)
		if q.z > 24.6 and q.y > 2.0:
			_you()


## He goes ahead, the long way round, and waits for you where there is something to remember.
func _walk_along(delta: float) -> void:
	_rest -= delta
	var near := _flat(spike.global_position)
	var to: Vector3 = _way[0] if not _way.is_empty() else spike.global_position
	var d := (to - spike.global_position) * Vector3(1, 0, 1)
	if _way.is_empty() or _rest > 0.0 or near > WAITS:
		d = (player.global_position - spike.global_position) * Vector3(1, 0, 1)
		spike.rotation.y = lerp_angle(spike.rotation.y, atan2(d.x, d.z), 1.0 - exp(-5.0 * delta))
		_clip(&"idle")
		return
	if d.length() > 0.3:
		spike.global_position = _g(spike.global_position + d.normalized() * minf(PACE * delta, d.length()))
		spike.rotation.y = lerp_angle(spike.rotation.y, atan2(d.x, d.z), 1.0 - exp(-8.0 * delta))
		_clip(&"walk")
		return
	_way.pop_front()
	if String(TALK[_said][1]) != "":
		_rest = 3.4
		BarkScript.pop(spike, TALK[_said][1], 3.0, &"spike")
	_said += 1


func _clip(c: StringName) -> void:
	if c != _now:
		_now = c
		spike.call("play_clip", c)


func _long_way() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for row: Array in TALK.slice(1):
		out.append(_g(Vector3(row[0].x, 0, row[0].y)))
	return out


func _knock() -> void:
	state = BUSY
	_leave_games()
	var d := _door()
	var fs := ranch.call("first_sight") as Node3D
	var at := func(x: float, y: float, z: float) -> Vector3: return _g(d * Vector3(x, 0, z)) + Vector3(0, y, 0)
	ranch.call("_place_player", at.call(1.7, 0.1, 4.2), atan2(d.basis.z.x, d.basis.z.z))
	spike.global_position = at.call(0.0, 0.0, 2.8)
	spike.rotation.y = atan2(-d.basis.z.x, -d.basis.z.z)
	spike.call("play_clip", &"idle")
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": at.call(-2.4, 1.9, 8.8), "to": at.call(-2.0, 1.7, 8.0), "look": at.call(0.5, 1.2, 1.0), "time": 3.4, "fov": 44.0,
			"call": func() -> void:
				SceneSound.play(ranch, &"rump_thud", -8.0, 1.5)
				_later(1.2, func() -> void: fs.call("_shine", true))},
		# He looks back. It is you he looks at.
		{"from": at.call(-0.5, 0.95, 5.0), "look": at.call(0.0, 0.75, 2.8), "time": 3.6, "fov": 32.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				spike.create_tween().tween_property(spike, "rotation:y", atan2(d.basis.z.x, d.basis.z.z), 0.5).set_delay(0.5)
				_later(1.2, func() -> void:
					spike.call("express", &"grin")
					spike.call("play_clip", &"wave"))},
		{"from": at.call(0.0, 1.3, 9.0), "to": at.call(0.0, 1.3, 7.6), "look": at.call(0.0, 1.2, 0.0), "time": 4.6, "fov": 40.0,
			"call": func() -> void:
				spike.rotation.y = atan2(-d.basis.z.x, -d.basis.z.z)
				spike.call("play_clip", &"walk")
				var tw := spike.create_tween()
				tw.tween_property(spike, "global_position", d.origin - d.basis.z * 1.2, 2.4)
				tw.tween_callback(func() -> void:
					spike.visible = false
					fs.call("_shine", false)
					SceneSound.play(ranch, &"rump_thud", -4.0))},
	], {"freeze": [player], "host": ranch})
	fs.call("_shine", false)
	for n: Node3D in [_tag, _bag]:
		n.queue_free()
	spike.global_transform = _from
	spike.visible = false
	(ranch.get("_economy") as Object).call("grant", PAY)
	_story().call("set_var", SPIKE_DAY, _day)
	_story().call("set_var", "gray_sent", int(_var("gray_sent", 0)) + 14)
	(ranch.call("pump") as Node).call("note", ["b183d3", "7fc65a"])
	state = OFF
	_no_spike()
	ranch.call("save_game")


# --- you ---------------------------------------------------------------------------------------------------

func _open_door() -> void:
	state = OPEN
	_story().call("set_var", OPENED, _day)
	_greeted = false
	(ranch.call("first_sight") as Node3D).call("_shine", true)
	var d := _door()
	mayor = MayorIntroScript.make_mayor(self, _g(d * Vector3(2.0, 0, 1.8)), player)
	mayor.set_physics_process(false)
	mayor.global_position = _g(d * Vector3(2.0, 0, 1.8))
	_face(mayor, d.origin + d.basis.z * 12.0)
	MayorIntroScript.wear(mayor, &"happy")


func _shut_door() -> void:
	state = OFF
	(ranch.call("first_sight") as Node3D).call("_shine", false)
	mayor.queue_free()
	mayor = null


static func _face(n: Npc, to: Vector3) -> void:
	var v := to - n.global_position
	var vis := n.get_node_or_null(^"Visuals") as Node3D
	n.rotation.y = 0.0
	if vis != null:
		vis.rotation.y = atan2(-v.x, -v.z)


func _coat() -> Color:
	var look: PlayerLook = (ranch.get("_game_state") as Object).get("player")
	return look.colour_of(&"coat", load("res://data/player_palette.tres") as StockPalette) if look != null else Color.WHITE


func _go_in() -> void:
	state = BUSY
	_leave_games()
	_story().call("set_var", BEEN, true)
	ranch.call("save_game")
	await _dark(true, 0.8)
	mayor.queue_free()
	mayor = null
	works = ranch.call("rainbow_factory")
	works.call("enter", Vector3(2.5, 2.85, 2.2), PI)
	# There is a hook, and a card that was always blank.
	var fs := ranch.call("first_sight") as Node3D
	fs.set("works", works)
	var hook: Vector3 = fs.get("HOOK")
	fs.call("_card", Transform3D(Basis(Vector3.UP, -PI * 0.5), hook + Vector3(-0.1, 0.14, 0)), 0.3, ranch.call("_player_name"))
	var near := OmniLight3D.new()
	near.light_color = Color(1.0, 0.9, 0.7)
	near.light_energy = 0.9
	near.omni_range = 3.0
	works.add_child(near)
	near.position = hook + Vector3(-0.8, 0.5, 0)
	_hung = false
	state = IN
	await _dark(false, 1.0)


# --- or she does ---------------------------------------------------------------------------------------------

## There is room at the back, and she has never once been. You hold her a tag, and you hold the door. Somepony has to
## stand here in the morning.
func _after_you() -> void:
	state = BUSY
	_leave_games()
	_story().call("set_var", BEEN, true)
	ranch.call("save_game")
	var d := _door()
	var at := func(x: float, y: float, z: float) -> Vector3: return _g(d * Vector3(x, 0, z)) + Vector3(0, y, 0)
	var fs := ranch.call("first_sight") as Node3D
	await _dark(true, 0.35)
	mayor.set_meta(&"in_scene", true)
	var aside := StageActor.clear_set(ranch, at.call(0, 0, 3.0), 34.0)
	var post := ranch.get_node_or_null(^"SignSunnyAcresDepot") as Node3D
	if post != null:
		post.visible = false
	var you: Vector3 = at.call(-1.3, 0.05, 3.3)
	var hers: Vector3 = at.call(0.9, 0.05, 2.9)
	ranch.call("_place_player", you, atan2(-(hers.x - you.x), -(hers.z - you.z)))
	mayor.global_position = hers
	_face(mayor, you)
	var tag := GameProps.bright(GameProps.make(&"sun_tag"))
	add_child(tag)
	tag.global_transform = Transform3D(d.basis, at.call(-0.35, 0.85, 3.25))
	var cin := Cinematic.shared(get_tree())
	var say := func(after: float, text: String) -> void:
		_later(after, func() -> void:
			cin.line(text, &"mayor")
			BarkScript.narrate(cin, &"mayor", text))
	_dark(false, 0.4)
	await cin.play([
		{"from": at.call(-0.6, 1.7, 8.0), "to": at.call(-0.5, 1.6, 7.0), "look": at.call(-0.2, 1.25, 3.0), "time": 4.0, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"worried")
				say.call(1.3, "Oh. Is that for me?")},
		# She has always wondered.
		{"from": at.call(-0.5, 1.45, 7.4), "to": at.call(-0.3, 1.45, 6.8), "look": at.call(0.8, 1.5, 2.9), "time": 4.4, "fov": 27.0, "as_framed": true,
			"call": func() -> void:
				player.visible = false
				# (Hers now: over her ears it goes.)
				tag.visible = false
				Worn.put_on(mayor).call("fly_on", tag.global_position + Vector3(0, 0.4, 0), 1.1)
				_later(0.7, func() -> void: _face(mayor, d.origin))
				_later(1.9, func() -> void:
					MayorIntroScript.wear(mayor, &"happy")
					_face(mayor, at.call(-1.4, 0, 4.4)))
				say.call(2.0, "I have never seen the back.")},
		{"from": at.call(1.0, 1.4, 9.6), "to": at.call(0.8, 1.4, 8.4), "look": at.call(0.0, 1.6, 0.0), "time": 6.4, "fov": 42.0, "with_you": true, "as_framed": true, "sets": false,
			"call": func() -> void:
				player.visible = true
				mayor.global_position = at.call(0.5, 0.0, 2.4)
				_face(mayor, d.origin - d.basis.z)
				# (Nothing pushes her about, and "sets" would take her for something in the way.)
				mayor.set_physics_process(false)
				mayor.call("_play", &"walk")
				var tw := Cinematic.cue(self)
				tw.tween_property(mayor, "global_position", d.origin - d.basis.z * 1.3, 2.6)
				tw.tween_callback(mayor.hide)
				# And the door.
				_later(3.3, func() -> void:
					fs.call("_shine", false)
					SceneSound.play(ranch, &"rump_thud", -2.0))
				_later(5.0, func() -> void:
					SceneSound.play(ranch, &"boulder_plonk", 0.0, 0.8)
					cin.kick(0.14))},
		# Whoever smokes up there is beige.
		{"from": at.call(7.0, 2.2, 19.0), "to": at.call(7.4, 2.4, 20.5), "look": d * Vector3(0, 8.0, 0), "look_to": d * Vector3(0, 11.0, -3.0), "time": 4.6, "fov": 60.0, "as_framed": true, "sets": false,
			"call": func() -> void:
				for i in 14:
					_later(0.3 + 0.22 * i, _beige.bind(d * Vector3(1.6, 14.5, -5.0), i))},
		# There is a place free by the door, under the sun.
		{"from": at.call(0.2, 0.7, 7.4), "to": at.call(0.1, 0.6, 6.4), "look": at.call(0.0, 1.6, 2.6), "look_to": at.call(0.0, 3.1, 1.2), "time": 6.0, "fov": 56.0, "as_framed": true, "sets": false, "with_you": true,
			"call": func() -> void:
				var w: Vector3 = at.call(0.0, 0.05, 2.6)
				ranch.call("_place_player", w, atan2(-d.basis.z.x, -d.basis.z.z))
				_later(2.6, func() -> void: SceneSound.play(ranch, &"acres_tune", 2.0))
				_later(5.4, func() -> void: _dark(true, 0.5))},
	], {"freeze": [player], "host": ranch})
	await _dark(true, 0.05)
	fs.call("_shine", false)
	tag.queue_free()
	mayor.queue_free()
	mayor = null
	StageActor.restore_set(aside)
	if is_instance_valid(post):
		post.visible = true
	boss = true
	await _somepony_new()


## You took her place.
var boss := false


func _beige(from: Vector3, i: int) -> void:
	var s := Shift.puff(NightScript.BEIGE)
	add_child(s)
	s.global_position = from
	s.scale = Vector3.ONE * 5.0
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "global_position", from + Vector3(sin(i * 2.4) * 1.6, 7.0, cos(i * 1.7) * 1.6 + 0.6 * i), 2.6)
	tw.tween_property(s, "scale", Vector3.ONE * 14.0, 2.6)
	tw.tween_property(s, "modulate:a", 0.0, 2.6).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)


func _w(x: float, y: float, z: float) -> Vector3:
	return works.call("at", x, y, z)


## You know this part.
func _you() -> void:
	state = BUSY
	var on := _w(0, 1.32, 30.6)
	var under := _w(0, 1.32, 35.4)
	var head := Vector3(0, 1.55, 0)
	var place := func(p: Vector3, yaw: float) -> void: ranch.call("_place_player", p, yaw)
	var cin := Cinematic.shared(get_tree())
	var jar := Node3D.new()
	works.add_child(jar)
	var j := GameProps.make(&"color_jar")
	GameProps.tint(j, _coat(), 0.9)
	j.scale = Vector3.ONE * 1.9
	jar.add_child(j)
	var tag := GameProps.make(&"sun_tag")
	jar.add_child(tag)
	tag.position = Vector3(0.24, 0.36, 0.4)
	jar.position = Vector3(0, 1.31, 60.4)
	jar.visible = false
	for r: Node3D in works.get("_riders"):
		r.visible = false
	place.call(on, PI)
	# A press is one solid lump by day, and would push you back out.
	player.set_physics_process(false)
	await cin.play([
		{"from": _w(2.6, 5.0, 27.6), "to": _w(2.4, 4.6, 28.4), "look": _w(0, 1.9, 31.4), "look_to": _w(0, 2.2, 34.0), "time": 4.4, "fov": 46.0,
			"call": func() -> void:
				var tw := Cinematic.cue(player)
				tw.tween_property(player, "global_position", _w(0, 1.32, 32.9), 1.2).set_trans(Tween.TRANS_SINE).set_delay(0.7)
				tw.tween_property(player, "global_position", under, 1.2).set_trans(Tween.TRANS_SINE).set_delay(0.5)},
		# The balcony. There is nopony on it.
		{"from": _w(0.4, 2.6, 34.2), "look": _w(2.6, 4.4, 25.4), "time": 3.0, "fov": 40.0, "ease": "hold"},
		{"time": 3.0, "fov": 32.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary: return {"from": under + head + Vector3(0.4, -0.1, -2.5), "look": under + head},
			"call": func() -> void:
				works.set("_t", float(works.get("BEAT")) * 100.0 - 3.9)
				works.set("_last_beat", int((float(works.get("BEAT")) * 100.0 - 3.9) / float(works.get("BEAT"))))},
		{"from": _w(1.7, 4.5, 26.9), "look": _w(0, 2.7, 35.0), "time": 2.2, "fov": 44.0, "ease": "hold",
			"call": func() -> void: _later(0.9, func() -> void:
				player.visible = false
				PressScript.burst(works, _w(0, 1.7, 34.2))
				cin.kick(0.22))},
		{"from": _w(2.7, 2.3, 64.6), "to": _w(1.9, 2.1, 64.2), "look": _w(0, 1.65, 62.8), "time": 4.4, "fov": 38.0,
			"call": func() -> void:
				jar.visible = true
				jar.create_tween().tween_property(jar, "position:z", 62.8, 1.6).set_trans(Tween.TRANS_SINE).set_delay(0.3)},
	], {"freeze": [player], "host": ranch})
	await _dark(true, 0.1)
	player.visible = false
	player.set_physics_process(true)
	# On her window sill, side by side: yours, his, and one that said she would be the first.
	jar.position = Vector3(0.35, 8.96, 66.46)
	jar.scale = Vector3.ONE * 0.5
	var his := Node3D.new()
	works.add_child(his)
	var h := GameProps.make(&"color_jar")
	GameProps.tint(h, GREEN, 0.9)
	h.scale = Vector3.ONE * 0.7
	his.add_child(h)
	his.position = Vector3(-0.15, 8.96, 66.46)
	if bool(_story().call("has_flag", "tumble_gone")):
		var t := GameProps.make(&"color_jar")
		GameProps.tint(t, Color(1.0, 0.6, 0.3), 0.9)
		t.scale = Vector3.ONE * 0.6
		his.add_child(t)
		t.position = Vector3(-0.45, 0, 0)
	ranch.call("_place_player", _w(5.0, 8.25, 78.0), 0.0)
	var m: Npc = MayorIntroScript.make_mayor(self, _w(1.2, 8.25, 70.3), null)
	m.set_physics_process(false)
	m.global_position = _w(1.35, 8.2, 67.3)
	_face(m, _w(1.2, 8.2, 74.0))
	MayorIntroScript.wear(m, &"happy")
	var say := func(after: float, text: String) -> void:
		_later(after, func() -> void:
			cin.line(text, &"mayor")
			BarkScript.narrate(cin, &"mayor", text))
	_dark(false, 0.8)
	await cin.play([
		{"from": _w(-1.7, 10.0, 71.6), "to": _w(-1.2, 9.8, 70.4), "look": _w(0.6, 9.4, 66.8), "time": 5.4, "fov": 44.0,
			"call": func() -> void: say.call(2.4, "Quiet, isn't it?")},
		{"from": _w(0.0, 9.45, 68.5), "to": _w(0.0, 9.35, 68.1), "look": _w(0.0, 9.15, 66.46), "time": 4.6, "fov": 30.0,
			"call": func() -> void: _later(3.6, func() -> void: _dark(true, 0.9))},
	], {"freeze": [player], "host": ranch})
	await _dark(true, 0.05)
	m.queue_free()
	jar.queue_free()
	his.queue_free()
	for r: Node3D in works.get("_riders"):
		r.visible = true
	works.call("leave")
	await _somepony_new()


## And then it is a nice piece of land (more_acres.gd): your house, the valley, somepony new, and the names.
func _somepony_new() -> void:
	var more: Node3D = MoreScript.new()
	add_child(more)
	more.call("setup", self)
	await more.call("run", [["Placed with a family", placed()]])
	_veil.color.a = 1.0
	state = DONE
	print("STEWARD_END")
	if BootIntent.driven:
		return
	await get_tree().create_timer(0.8, false).timeout
	get_tree().change_scene_to_file("res://ui/title_screen.tscn")


## Everypony with a name you sent, in the order they went; and the last three.
func placed() -> Array:
	var out: Array = NightScript.names_of(ranch.call("_delivered_named_ids") as Array)
	if bool(_story().call("has_flag", "tumble_gone")) and not out.has("Tumble"):
		out.append("Tumble")
	if not out.has("Spike"):
		out.append("Spike")
	out.append("The Mayor" if boss else str(ranch.call("_player_name")))
	return out
