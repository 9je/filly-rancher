extends Node3D
## THE GREAT AND POWERFUL TRIXIE NEEDS A STAGEHOOF (docs/FIVE_HOURS.md 3): what Trixie does once she
## lives with you. The cabinet is broken (vanishing_cabinet.gd), so the show has to be a real one.
##
## Three dusks, behind her stage: four ropes, a picture over each (thunder, smoke, doves, stars). She
## plays to the front; you listen, and pull.
##   the first    she says the word, and the rope lights up
##   the second   she tells a story, and the word is not in it
##   the third    she tells you what it was NOT
## A wrong rope does what it does anyway, in front of everypony. Too late, and she has to stand there.
## More ponies come each time. The front row never fills: five chairs with a card on each, for those who
## moved to Sunny Acres.
##   After the first she looks at them. After the second there are five letters on them, all alike. After
##   the third she sends her rockets up over Sunny Acres, so that they can see. And then, from under the
##   grass, somepony claps.
## After that she plays every dusk, for bits.
## If you send her: the stage, as vanishing_cabinet.gd has it.
##
## In the story: var show_n (played well), show_day (the last of them); flags show_met, show_done.

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const CamScript := preload("res://world/show_cam.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const RaceCrowd := preload("res://world/race_crowd.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const HER := &"trixie"
const DUSK := 2
const COUNT := 3
enum { THUNDER, SMOKE, DOVES, STARS }
const PICTURES: Array[StringName] = [&"cue_thunder", &"cue_smoke", &"cue_doves", &"cue_stars"]
const TINTS: Array[Color] = [Color(1.0, 0.85, 0.4), Color(0.75, 0.6, 1.0), Color(0.5, 0.8, 1.0), Color(1.0, 0.6, 0.8)]
## On the stage's own measure (x along it, z out toward the crowd): the ropes, and where you come in.
const ROPES: Array[Vector2] = [Vector2(4.3, -3.6), Vector2(2.35, -3.6), Vector2(-2.35, -3.6), Vector2(-4.3, -3.6)]
const COME_IN := Vector2(0.0, -4.6)
const REACH := 1.25
const FRONT: Array[Vector2] = [Vector2(-3.0, 3.6), Vector2(-1.5, 3.4), Vector2(0.0, 3.3), Vector2(1.5, 3.4), Vector2(3.0, 3.6)]
const ROWS: Array[Vector2] = [Vector2(-1.4, 6.0), Vector2(1.6, 6.2), Vector2(0.1, 7.6), Vector2(-3.2, 6.4), Vector2(3.4, 6.6),
	Vector2(-1.9, 8.2), Vector2(2.1, 8.4), Vector2(-3.9, 8.8), Vector2(4.1, 9.0)]
const HOUSE: Array[int] = [3, 6, 9]

## How many cues, how long each waits for you, how many make it a show.
const CUES: Array[int] = [6, 7, 8]
const WAITS: Array[float] = [4.2, 3.9, 3.7]
const ENOUGH: Array[int] = [4, 5, 5]
const BREATH := 1.9
const PER_CUE := 12

const SAID: Array = [
	[["Thunder!"], ["Smoke!"], ["Doves!"], ["Stars!"]],
	[["The sky was very angry.", "Then came the storm!"], ["And Trixie was GONE!", "Poof! Not a trace of her!"],
		["A little bird told her.", "Fly! Be free!"], ["It was a clear, clear night.", "She made a wish."]],
	[["Not a star in sight. BOOM!", "No birds. They were scared."], ["No storm. Only... fog.", "You see Trixie. NOW you don't!"],
		["No thunder. Only birdsong.", "It wasn't fog. It had wings!"], ["No clouds at all that night.", "The smoke cleared. Look up!"]],
]
const GLARES: Array[String] = ["Not THAT one.", "Trixie meant that.", "Ahem."]

enum { OFF, WAITS_FOR_YOU, PLAY, BUSY }

var ranch: Node3D
var player: CharacterBody3D
var cab: Node3D
var state := OFF
var her: StageActor
var n := 0
## The cue she waits for, or -1; how many right and wrong so far. The probe reads them.
var cue := -1
var right := 0
var wrong := 0
var k := 0

var _set: Node3D
var _cam: Camera3D
var _ropes: Array[Node3D] = []
var _rings: Array[Node3D] = []
var _cards: Array[Node3D] = []
var _crowd: Array[Node3D] = []
var _sheet: Node3D
var _t := 0.0
var _again := false
var _order: Array[int] = []
var _lead: Marker3D
var _phase := 0
var _day := 0
var _call_t := 0.0
var _flash: OmniLight3D
var _tried := -1


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "TrixieShow"
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


func _story() -> Object:
	return ranch.call("get_story")


func _var(id: String, d: Variant) -> Variant:
	return _story().call("get_var", id, d)


func _has(f: String) -> bool:
	return bool(_story().call("has_flag", f))


func _p(at: Vector2, up := 0.0) -> Vector3:
	return cab.call("_p", at, up)


func _far(at: Vector3) -> float:
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


func _penned() -> bool:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for i: PonyInstance in pen.ponies():
			if StringName(i.data_id) == HER:
				return true
	return false


## A show this evening? Once each dusk, and not on the Steward's side of things.
static func due(phase: int, day: int, last_day: int, steward: bool) -> bool:
	return phase == DUSK and day > last_day and not steward


func _due() -> bool:
	return _story() != null and _has("cab_broken") and due(_phase, _day, int(_var("show_day", -1)), String(_var("reveal_route", "")) == "steward") and _penned()


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or state > WAITS_FOR_YOU:
		return
	cab = ranch.call("vanishing_cabinet")
	if cab == null or cab.get("_set") == null:
		return
	n = int(_var("show_n", 0))
	var far := _far(_p(Vector2.ZERO))
	if state == OFF:
		if _due() and far < 55.0 and int(cab.get("state")) in [0, 1, 6] and bool(ranch.call("scene_free")):
			_house()
	elif far > 72.0 or not _due():
		_strike()


# --- the house ----------------------------------------------------------------------------------------------

func _act() -> int:
	return mini(n, COUNT - 1)


func _put(id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var m := GameProps.make(id)
	_set.add_child(m)
	m.global_position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * size
	return m


func _house() -> void:
	cab.call("_send_cast_home")
	cab.set("state", 3)
	state = WAITS_FOR_YOU
	_set = Node3D.new()
	# On her stage's own node: a film clears away whatever is not (vanishing_cabinet.gd _film()).
	cab.add_child(_set)
	_ropes = []
	_rings = []
	_cards = []
	_crowd = []
	for i in ROPES.size():
		var f := _put(&"cue_frame", _p(ROPES[i]))
		_ropes.append(f.get_node(^"Rope") as Node3D)
		var pic := _put(PICTURES[i], _p(ROPES[i], 2.98), 0.0, 1.15)
		pic.rotation.z = [0.05, -0.04, 0.04, -0.06][i]
		var ring := GroundCue.make(TINTS[i], 0.85, 1.4)
		_set.add_child(ring)
		ring.global_position = _p(ROPES[i] - Vector2(0, 0.55), 0.1)
		ring.visible = false
		_rings.append(ring)
	_sheet = _put(&"thunder_sheet", _p(Vector2(2.35, -1.1), 0.5), -0.3, 1.2)
	_put(&"smoke_pot", cab.call("stage_at") + Vector3(1.05, 0.54, 0.55), 0.4, 0.8)
	_put(&"dove_hat", cab.call("stage_at") + Vector3(-1.0, 0.54, 0.5), 0.0, 0.8)
	for at in FRONT:
		var c := _put(&"recital_chair", _p(at), PI)
		(c.get_node(^"Bow") as Node3D).visible = false
		GameProps.tint(c.get_node(^"Cushion") as Node3D, Color(0.72, 0.62, 0.95))
		_cards.append(_put(&"seat_card", _p(at, 0.52), PI))
	if n == COUNT - 1 or _has("show_done"):
		_letters()
	for i in HOUSE[_act()]:
		_sitter(i)
	_flash = OmniLight3D.new()
	_flash.light_energy = 0.0
	_flash.omni_range = 16.0
	_set.add_child(_flash)
	_flash.global_position = _p(Vector2(0, 0.5), 4.0)
	her = StageActor.spawn(self, HER, cab.call("_mark"))
	her.face(_p(Vector2(0, 6)))
	her.express(&"smug", 0.0)
	cab.call("_double", true)
	_call_t = 1.5


func _sitter(i: int) -> void:
	var look: PonyLook = PonyLook.from_stock(RaceCrowd.TOWN[i % RaceCrowd.TOWN.size()][0])
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var body := Visuals.build(data) if data != null else null
	if body == null:
		return
	var s := Node3D.new()
	s.name = "Seat%d" % i
	s.add_child(body)
	_set.add_child(s)
	PonyPaint.apply(body, look)
	s.global_position = _p(ROWS[i])
	var d: Vector3 = cab.call("stage_at") - s.global_position
	s.rotation.y = atan2(-d.x, -d.z)
	cab.call("_act", s, &"sit")
	_crowd.append(s)


## One on every chair, and every one the same.
func _letters() -> void:
	for i in _cards.size():
		_cards[i].queue_free()
		var l := _put(&"letter", _p(FRONT[i], 0.58), PI, 1.0)
		l.rotation.x = -0.25
		_cards[i] = l


func _strike() -> void:
	_cam_off()
	if her != null and is_instance_valid(her):
		her.queue_free()
	her = null
	if _set != null:
		_set.queue_free()
	_set = null
	cue = -1
	state = OFF
	if cab != null:
		cab.call("_double", false)
		cab.set("state", 0)


func _cam_off() -> void:
	if _cam != null and is_instance_valid(_cam):
		_cam.call("off")
	_cam = null


# --- you ----------------------------------------------------------------------------------------------------

func lead() -> Node3D:
	if _story() == null or n >= COUNT or state > WAITS_FOR_YOU or not _due():
		return null
	cab = ranch.call("vanishing_cabinet")
	if cab == null:
		return null
	_lead.global_position = _p(COME_IN)
	return _lead


func _rope_near() -> int:
	for i in ROPES.size():
		if _far(_p(ROPES[i] - Vector2(0, 0.5))) < REACH:
			return i
	return -1


func offer(_from: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	match state:
		WAITS_FOR_YOU:
			return "work the ropes" if _far(_p(COME_IN)) < 3.4 else ""
		PLAY:
			return "pull" if _rope_near() >= 0 else ""
	return ""


func use() -> bool:
	match offer(player.global_position):
		"work the ropes":
			_begin()
		"pull":
			_pull(_rope_near())
		_:
			return false
	return true


func _begin() -> void:
	state = PLAY
	k = 0
	right = 0
	wrong = 0
	cue = -1
	_t = 1.6
	_order = order(_day * 7 + n, CUES[_act()])
	ranch.call("_place_player", _p(COME_IN, 0.05), PI)
	_cam = CamScript.behind(self, ranch, player, _p(Vector2.ZERO))
	cab.call("_snd", &"roll", _p(Vector2.ZERO), -4.0)
	if not _has("show_met"):
		_story().call("set_flag", "show_met")
		_say("Listen for your cue!", &"smug")
		_t = 2.8


## Never the same rope twice running, and every rope at least once.
static func order(seed_: int, many: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 11
	var out: Array[int] = []
	while out.size() < many:
		var bag: Array[int] = [0, 1, 2, 3]
		for i in range(3, 0, -1):
			var j := rng.randi_range(0, i)
			var b := bag[i]
			bag[i] = bag[j]
			bag[j] = b
		if not out.is_empty() and out[-1] == bag[0]:
			bag.reverse()
		out.append_array(bag)
	out.resize(many)
	return out


func _say(text: String, face: StringName) -> void:
	her.express(face, 0.15)
	BarkScript.pop(her, text, 3.4, HER)


func _process(delta: float) -> void:
	if state == WAITS_FOR_YOU and her != null and not Cinematic.is_playing():
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 30.0:
			_call_t = 11.0
			_say("Backstage! Trixie needs hooves!", &"smug")
			her.clip(&"rear")
			_later(1.4, func() -> void: her.clip(&"idle"))
	if state != PLAY or Cinematic.is_playing():
		return
	if _far(_p(Vector2.ZERO)) > 15.0:
		# You walked out on her.
		_say("Where is Trixie's thunder?", &"worried")
		_cam_off()
		state = WAITS_FOR_YOU
		cue = -1
		_no_rings()
		return
	_t -= delta
	if _t > 0.0:
		return
	if cue >= 0:
		_too_late()
	elif k < _order.size():
		_next()
	else:
		_over()


func _no_rings() -> void:
	for r in _rings:
		r.visible = false


func _next() -> void:
	cue = _order[k]
	k += 1
	_again = false
	_t = WAITS[_act()]
	var words: Array = SAID[_act()][cue]
	_say(words[k % words.size()], &"grin")
	her.clip(&"rear")
	_later(0.9, func() -> void: her.clip(&"idle"))
	if n == 0:
		_rings[cue].visible = true


func _pull(i: int) -> void:
	var rope := _ropes[i]
	var tw := rope.create_tween()
	tw.tween_property(rope, "position:y", rope.position.y - 0.42, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rope, "position:y", rope.position.y, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	SceneSound.play(ranch, &"spin_swish", -8.0, 0.8)
	_effect(i)
	if cue < 0:
		# Nopony asked.
		if _t > 0.4 and k > 0:
			_say(GLARES[1], &"worried")
		return
	if i == cue:
		right += 1
		cue = -1
		_no_rings()
		_t = BREATH
		_later(0.45, func() -> void:
			_cheer()
			if her != null:
				her.express(&"smug", 0.1))
		return
	wrong += 1
	_say(GLARES[wrong % GLARES.size()], &"worried")
	# She holds the pose. You have a moment.
	_t = maxf(_t, 1.8)
	if _again:
		_t = 0.0
	_again = true


func _too_late() -> void:
	cue = -1
	_no_rings()
	_t = BREATH
	her.express(&"worried", 0.2)
	SceneSound.play(ranch, &"cluck", -10.0, 0.8)
	BarkScript.pop(her, "...", 1.4)


func _cheer() -> void:
	for s in _crowd:
		cab.call("_act", s, &"hop")
	cab.call("_snd", &"stomps", _p(ROWS[2]), -5.0)
	_later(1.2, func() -> void:
		for s in _crowd:
			cab.call("_act", s, &"sit"))


func _later(secs: float, f: Callable) -> void:
	if her == null:
		return
	var tw := her.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


# --- what the ropes do --------------------------------------------------------------------------------------------

func _effect(i: int) -> void:
	var on: Vector3 = cab.call("stage_at")
	match i:
		THUNDER:
			_noise("show/thunder", _sheet.global_position, 2.0)
			var tw := _sheet.create_tween()
			for j in 7:
				tw.tween_property(_sheet, "rotation:x", 0.35 * (1 if j % 2 == 0 else -1) * (1.0 - j / 8.0), 0.09)
			tw.tween_property(_sheet, "rotation:x", 0.0, 0.1)
			var fl := _flash.create_tween()
			for e: float in [7.0, 0.5, 5.0, 0.0]:
				fl.tween_property(_flash, "light_energy", e, 0.07)
			_flash.light_color = Color(0.8, 0.86, 1.0)
			if _cam != null:
				_cam.call("jolt", 0.5)
		SMOKE:
			SceneSound.play(ranch, &"party_pop", -8.0, 0.6)
			Critters.smoke(self, her.global_position + Vector3(0, 0.5, 0), 15, 0.62, Color(0.8, 0.7, 0.95), Vector3.UP * 0.7, 1.5, k + 3)
			_later(0.16, func() -> void: her.visible = false)
			_later(1.05, func() -> void: her.visible = true)
		DOVES:
			SceneSound.play(ranch, &"wing_flaps", -4.0)
			var hat := on + Vector3(-1.0, 1.1, 0.5)
			for j in 6:
				var b := Critters.bird(Color(0.97, 0.97, 1.0))
				add_child(b)
				b.scale = Vector3.ONE * 1.7
				b.global_position = hat
				var a := TAU * j / 6.0 + 0.4
				var to := hat + Vector3(cos(a) * 5.5, 5.0 + (j % 3), sin(a) * 4.0 + 1.0)
				b.look_at(to)
				Critters.flap(b, 1.0, 6.0, 2.3)
				var tw := b.create_tween()
				tw.tween_interval(0.05 * j)
				tw.tween_property(b, "global_position", to, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_callback(b.queue_free)
		STARS:
			SceneSound.play(ranch, &"okay_sparkle", -4.0)
			Critters.sparks(self, on + Vector3(0, 2.6, 0.2), 22, 2.6, k + 5)
			cab.call("_twinkle", on + Vector3(0, 2.8, 0.4), 12, 2.2, Color(1.0, 0.88, 0.5))
			_flash.light_color = Color(1.0, 0.8, 0.6)
			var fl := _flash.create_tween()
			fl.tween_property(_flash, "light_energy", 2.4, 0.1)
			fl.tween_property(_flash, "light_energy", 0.0, 0.9)


func _noise(id: String, at: Vector3, db := 0.0, reach := 9.0) -> AudioStreamPlayer3D:
	var s := load("res://assets/audio/scenes/%s.wav" % id) as AudioStream
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 200.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	return p


# --- the bow ------------------------------------------------------------------------------------------------------

func _over() -> void:
	state = BUSY
	var good: bool = right >= ENOUGH[_act()]
	if not good:
		_say("That was the rehearsal.", &"worried")
		_later(2.6, func() -> void:
			_cam_off()
			state = WAITS_FOR_YOU
			_call_t = 6.0)
		return
	her.clip(&"hop")
	her.express(&"happy", 0.1)
	for s in _crowd:
		cab.call("_act", s, &"hop")
	cab.call("_snd", &"stomps", _p(ROWS[2]), 0.0)
	cab.call("_snd", &"tada", _p(Vector2.ZERO), -2.0)
	(cab.get("pay") as Callable).call(right * PER_CUE)
	await get_tree().create_timer(2.4, false).timeout
	if state != BUSY or her == null:
		return
	her.clip(&"idle")
	for s in _crowd:
		cab.call("_act", s, &"sit")
	var was := n
	_story().call("set_var", "show_day", _day)
	_story().call("set_var", "show_n", mini(n + 1, COUNT))
	if was < COUNT:
		await [_empty_row, _all_alike, _so_they_can_see][was].call()
	n = int(_var("show_n", 0))
	_cam_off()
	ranch.call("_place_player", _p(Vector2(-4.6, 1.5), 0.05), PI * 0.5)
	if was == COUNT - 1:
		_story().call("set_flag", "show_done")
	# They stay where they are till you go, or till it is night.
	state = WAITS_FOR_YOU if _due() else BUSY
	if state == BUSY:
		_later(1.5, _take_down)


func _take_down() -> void:
	if _far(_p(Vector2.ZERO)) > 26.0 or _phase != DUSK:
		_strike()
	else:
		_later(1.0, _take_down)


func _film(shots: Array) -> void:
	player.visible = false
	_no_rings()
	await cab.call("_film", shots, _p(Vector2(0, 2), 1.2))
	player.visible = true


func _close(side := 0.5) -> Dictionary:
	var f := her.face_point()
	return {"from": f + Vector3(side, 0.05, 1.75), "look": f + Vector3(0, -0.02, 0)}


func _speak(take: String, text: String) -> void:
	her.speak("trixie/show_" + take, text, Cinematic.shared(get_tree()))


## The others are going home. She is still looking at the front row.
func _empty_row() -> void:
	await _film([
		{"from": _p(Vector2(-3.9, 5.2), 1.5), "to": _p(Vector2(-3.0, 5.0), 1.35), "look": _p(Vector2(0.4, 2.2), 0.8), "time": 4.0, "fov": 46.0,
			"call": func() -> void: her.face(_p(Vector2(0.4, 3.4)))},
		{"setup": _close, "time": 4.4, "fov": 34.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.express(&"smug", 0.2)
				_later(0.5, func() -> void: _speak("reserved", "Front row is reserved."))
				_later(2.6, func() -> void: her.express(&"worried", 0.5))},
		{"from": _p(Vector2(0.9, 2.1), 1.1), "to": _p(Vector2(0.6, 2.3), 0.95), "look": _p(FRONT[2], 0.6), "time": 3.6, "fov": 30.0,
			"call": func() -> void: _later(0.7, func() -> void: _speak("late", "They moved. They're only late."))},
	])


func _all_alike() -> void:
	_letters()
	await _film([
		{"setup": _close, "time": 3.4, "fov": 34.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.express(&"happy", 0.2)
				_later(0.4, func() -> void: _speak("wrote", "They wrote! Every one of them!"))},
		# Along the row: the same letter, and the same letter, and the same letter.
		{"from": _p(Vector2(-3.6, 2.5), 1.0), "to": _p(Vector2(2.6, 2.4), 1.0), "look": _p(Vector2(-2.6, 3.6), 0.55), "look_to": _p(Vector2(3.2, 3.6), 0.55), "time": 5.0, "fov": 38.0},
		{"setup": _close.bind(-0.5), "time": 4.0, "fov": 30.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.express(&"smug", 0.2)
				_later(0.4, func() -> void: _speak("dots", "Even the same smudge."))
				_later(2.2, func() -> void: her.express(&"worried", 0.7))},
	])


## The Great and Powerful Trixie needs the whole sky.
func _so_they_can_see() -> void:
	var home := (ranch.get_node(^"Buildings/Depot") as Node3D).global_position
	var out := (ranch.get_node(^"Buildings/Depot") as Node3D).global_basis.z.normalized()
	if ranch.has_method("depot_front"):
		out = ranch.call("depot_front")
	else:
		out = Vector3(1, 0, 0)
	var side := out.cross(Vector3.UP).normalized()
	var lawn: Vector3 = ranch.call("_ground_point", home + out * 11.0)
	var up_there := home + Vector3(0, 13.0, 0) - out * 2.0
	# Nopony is under it. (After the last night, nopony is.)
	var below := not _has("heist_end")
	await _film([
		{"setup": _close, "time": 4.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.express(&"worried", 0.2)
				_later(0.6, func() -> void: _speak("cant", "They can't come to Trixie."))
				_later(2.8, func() -> void: her.express(&"smug", 0.3))},
		{"from": _p(Vector2(1.6, 3.4), 0.9), "to": _p(Vector2(1.4, 3.0), 1.0), "look": _p(Vector2.ZERO, 2.0), "look_to": _p(Vector2.ZERO, 5.0), "time": 3.4, "fov": 48.0,
			"call": func() -> void:
				_speak("up", "So Trixie will come to them!")
				her.clip(&"rear")
				_later(1.0, func() -> void:
					for i in 3:
						_later(0.25 * i, func() -> void: cab.call("rocket", her.global_position + Vector3(0.4 * i - 0.4, 1.9, 0), 16.0)))},
		{"from": lawn + Vector3(0, 1.0, 0) + side * 4.0, "to": lawn + Vector3(0, 1.3, 0) + side * 3.2, "look": home + Vector3(0, 6.5, 0), "time": 7.0, "fov": 62.0,
			"call": func() -> void:
				for i in 7:
					_later(0.3 + 0.75 * i, func() -> void: _over_there(up_there + side * (3.4 * sin(i * 2.1)), i))},
		# And then it is quiet. The grass by the door shakes.
		{"from": lawn - out * 4.6 + side * 1.1 + Vector3(0, 0.42, 0), "to": lawn - out * 5.0 + side * 0.9 + Vector3(0, 0.34, 0), "look": home + out * 4.2 + Vector3(0, 0.5, 0), "time": 6.4, "fov": 40.0,
			"call": func() -> void:
				if below:
					_later(1.2, func() -> void: _clap(lawn - out * 6.0, side))},
		{"setup": _close.bind(-0.45), "time": 4.6, "fov": 32.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"smug" if below else &"sad", 0.1)
				_later(0.8, func() -> void:
					if below:
						_speak("loved", "See? They loved it.")
					else:
						_speak("still", "They're... very quiet."))
				_later(3.0, func() -> void: her.express(&"worried", 0.8))},
	])


func _over_there(top: Vector3, i: int) -> void:
	cab.call("_snd", &"burst", top, -2.0, 30.0)
	var cols: Array[Color] = [Color(0.75, 0.5, 1.0), Color(1.0, 0.85, 0.35), Color(0.36, 0.66, 1.0), Color(1.0, 0.5, 0.65)]
	for j in 16:
		var a := TAU * j / 16.0
		var s: Sprite3D = cab.call("_star", top, 2.2, cols[(i + j % 2) % 4])
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", top + Vector3(0, sin(a), 0) * 4.6 + Vector3(0, 0, cos(a)) * 4.6 + Vector3(sin(j * 2.0), 0, 0), 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector3.ONE * 0.05, 0.9)
		tw.tween_callback(s.queue_free)
	var l := OmniLight3D.new()
	l.light_color = cols[i % 4]
	l.omni_range = 34.0
	l.light_energy = 5.0
	_set.add_child(l)
	l.global_position = top + Vector3(3.0, -2.0, 0)
	var fade := l.create_tween()
	fade.tween_property(l, "light_energy", 0.0, 1.1)
	fade.tween_callback(l.queue_free)


## From underneath. Nothing to see but that the crumbs of earth jump.
func _clap(at: Vector3, side: Vector3) -> void:
	_noise("show/below", at, 3.0, 12.0)
	for i in 16:
		var c := GameProps.make(&"dig_chip")
		_set.add_child(c)
		var g: Vector3 = ranch.call("_ground_point", at + side * (1.8 * sin(i * 2.4)) + Vector3(1.4 * cos(i * 1.7), 0, 0))
		GameProps.tint(c, Color(0.5, 0.34, 0.24))
		c.global_position = g
		c.scale = Vector3.ONE * (0.1 + 0.05 * (i % 3))
		var tw := c.create_tween()
		tw.tween_interval(0.15 + 0.05 * i)
		for j in 9:
			var up := 0.10 + 0.05 * ((i + j) % 3)
			tw.tween_property(c, "global_position:y", g.y + up, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "global_position:y", g.y, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_interval(0.24)
