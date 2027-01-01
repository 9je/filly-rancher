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
## More ponies come each time. And then there is the hat, which is deeper than it was:
##   after the first show a little bow comes out of it, and it is not hers
##   after the second she pulls out ribbons, one tied to the next, in the colors of those you sent to Sunny
##   Acres, and the crowd laughs, and at the end of them is a tag
##   after the third something goes in: an apple. It comes back up, with a small bite out of it, on a
##   small hoof. The hoof finds her nose, and holds on.
## (When the machine is dead it is only a hat.) After that she plays every dusk, for bits.
## If you send her: the stage, as vanishing_cabinet.gd has it.
##
## In the story: var show_n (played well), trixie_day (the last of them; not show_day: that is the Pony Show's); flags show_met, show_done.

const CallsYou := preload("res://world/calls_you.gd")
const Turns := preload("res://world/kept_turns.gd")
const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const CamScript := preload("res://world/show_cam.gd")
const MailRound := preload("res://world/mail_round.gd")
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
const ROWS: Array[Vector2] = [Vector2(-1.5, 4.4), Vector2(1.6, 4.6), Vector2(0.1, 5.8), Vector2(-3.2, 5.0), Vector2(3.4, 5.2),
	Vector2(-1.9, 6.8), Vector2(2.1, 7.0), Vector2(-3.9, 7.4), Vector2(4.1, 7.6)]
const HOUSE: Array[int] = [3, 6, 9]

## How many cues, how long each waits for you, how many make it a show.
const CUES: Array[int] = [6, 7, 8]
const WAITS: Array[float] = [4.2, 3.9, 3.7]
const ENOUGH: Array[int] = [4, 5, 5]
const BREATH := 1.9
const PER_CUE := 12
## Her own. She used to write "show_day", which is the Pony Show's (ranch.gd SHOW_DAY_VAR, and a day ahead of hers): whoever
## entered a pony there had no Trixie that evening or the next.
const DAY_VAR := "trixie_day"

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
var _hat: Node3D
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
var _called := false
## Where you come in, lit while she waits.
var _door: Node3D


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


## The Mayor is coming for the key (job_key.gd): the stage is wanted for that.
func _key_tonight() -> bool:
	var board := ranch.call("heist_board") as Node3D if ranch.has_method("heist_board") else null
	return board != null and bool(board.call("on")) and _has(board.get("SEEN")) and bool(board.call("key_due", _phase))


func _due() -> bool:
	if ranch.has_method("ursa_night") and ranch.call("ursa_night") != null and bool((ranch.call("ursa_night") as Node3D).call("has_the_stage", _day)):
		return false
	return _story() != null and _has("cab_broken") and due(_phase, _day, int(_var(DAY_VAR, -1)), String(_var("reveal_route", "")) == "steward") and _penned() and not _key_tonight() and Turns.may(_story(), "show", _day)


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
		if _due() and far < 55.0 and int(cab.get("state")) in [0, 1, 6] and bool(ranch.call("scene_free")) and StageActor.may_stand(HER):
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
	_crowd = []
	# What came out of the cabinet is off the boards tonight.
	for g: Node3D in cab.get("_given"):
		if is_instance_valid(g):
			g.visible = false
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
	_door = GroundCue.make(Color(1.0, 0.82, 0.35), 1.1, 1.8)
	_set.add_child(_door)
	_door.global_position = _p(COME_IN, 0.1)
	_called = false
	_sheet = _put(&"thunder_sheet", _p(Vector2(2.35, -1.1), 0.5), -0.3, 1.2)
	_put(&"smoke_pot", cab.call("stage_at") + Vector3(1.05, 0.54, 0.55), 0.4, 0.8)
	_hat = _put(&"dove_hat", cab.call("stage_at") + Vector3(-1.0, 0.54, 0.5), 0.0, 0.8)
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
	preload("res://actors/pony/takes_room.gd").on(s)
	PonyPaint.apply(body, look)
	s.global_position = _p(ROWS[i])
	var d: Vector3 = cab.call("stage_at") - s.global_position
	s.rotation.y = atan2(-d.x, -d.z)
	cab.call("_act", s, &"sit")
	_crowd.append(s)


func _strike() -> void:
	_cam_off()
	if her != null and is_instance_valid(her):
		her.queue_free()
	her = null
	if _set != null:
		_set.queue_free()
		for g: Node3D in cab.get("_given"):
			if is_instance_valid(g):
				g.visible = true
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

func playing() -> bool:
	return state == PLAY or state == BUSY and _cam != null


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
	her.face(_p(Vector2(0, 6)))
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
	if _door != null and is_instance_valid(_door):
		_door.visible = state == WAITS_FOR_YOU and n < COUNT
	if state == WAITS_FOR_YOU and her != null and not Cinematic.is_playing():
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 30.0 and CallsYou.may(ranch, her):
			_call_t = 11.0
			_say("Backstage! Trixie needs hooves!", &"smug")
			_beckon()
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


## To you, then over her shoulder to the ropes, and back to her public. (She reared for it, every eleven
## seconds: "Trixie just repeatedly jumping", playtest 2026-12-24. Only the first time now.)
func _beckon() -> void:
	if not _called:
		_called = true
		her.clip(&"rear")
		_later(1.4, func() -> void: her.clip(&"idle"))
		return
	var tw := her.create_tween()
	for look: Array in [[player.global_position, 1.1, &""], [_p(COME_IN), 1.5, &"nod"], [_p(Vector2(0, 6)), 0.0, &"idle"]]:
		tw.tween_callback(func() -> void:
			if state == WAITS_FOR_YOU and look[2] != &"":
				her.clip(look[2]))
		tw.tween_method(func(k: float) -> void:
			if state == WAITS_FOR_YOU and is_instance_valid(player):
				var d := ((look[0] as Vector3) - her.global_position) * Vector3(1, 0, 1)
				if d.length() > 0.3:
					her.rotation.y = lerp_angle(her.rotation.y, atan2(-d.x, -d.z), k), 0.0, 0.4, 0.45)
		tw.tween_interval(maxf(look[1], 0.01))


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
	var tw := Cinematic.cue(her)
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
	_story().call("set_var", DAY_VAR, _day)
	_story().call("set_var", "show_n", mini(n + 1, COUNT))
	if was < COUNT:
		await [_a_bow, _ribbons, _goes_in][was].call()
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


## Out of the hat, by itself, the size it would be for a filly.
func _a_bow() -> void:
	var on: Vector3 = cab.call("stage_at") + Vector3(0, 0.54, 0)
	_hat.global_position = on + Vector3(-0.75, 0, 0.55)
	var bow := _bow(Color(1.0, 0.55, 0.75), 0.55)
	bow.global_position = _hat.global_position + Vector3(0, 0.1, 0)
	bow.visible = false
	await _film([
		{"from": _p(Vector2(2.6, 4.3), 1.3), "to": _p(Vector2(2.2, 4.0), 1.25), "look": on + Vector3(-0.2, 0.75, 0.2), "time": 4.2, "fov": 38.0,
			"call": func() -> void:
				her.face(_p(Vector2(0.3, 6)))
				her.clip(&"nod")
				_later(1.7, func() -> void:
					bow.visible = true
					SceneSound.play(ranch, &"pop_up", -6.0, 1.3)
					var tw := bow.create_tween()
					tw.tween_property(bow, "global_position", on + Vector3(-0.35, 1.0, 0.75), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					tw.tween_property(bow, "global_position", on + Vector3(0.1, 0.08, 0.7), 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT))},
		{"setup": _close, "time": 3.6, "fov": 32.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"smug", 0.2)
				_later(0.5, func() -> void: _speak("bow", "Not THAT kind of bow."))
				_later(2.3, func() -> void: her.express(&"worried", 0.4))},
		# Down into it, and there is no bottom.
		{"from": _hat.global_position + Vector3(0.8, 2.2, 1.9), "to": _hat.global_position + Vector3(0.25, 2.1, 0.55), "look": _hat.global_position + Vector3(0, 0.2, 0), "time": 4.4, "fov": 22.0,
			"call": func() -> void: _later(2.4, func() -> void: _noise("strays/pat", _hat.global_position, -14.0))},
	])
	bow.queue_free()


func _bow(c: Color, size: float) -> Node3D:
	var b := GameProps.make(&"ribbon_bow")
	_set.add_child(b)
	GameProps.tint(b, c)
	b.scale = Vector3.ONE * size
	return b


## Their colors, those you sent; somepony's, if you sent nopony.
func _colors() -> Array[Color]:
	var out: Array[Color] = []
	for l: Variant in _var("sent_looks", []):
		out.append(Color(String((l as Array)[1])))
	for l: Array in MailRound.STRANGERS:
		out.append(Color(String(l[1])))
	for l: Array in MailRound.STRANGERS:
		out.append(Color(String(l[0])))
	return out


const LINKS := 23
func _ribbons() -> void:
	var on: Vector3 = cab.call("stage_at") + Vector3(0, 0.54, 0)
	_hat.global_position = on + Vector3(-1.05, 0, 0.45)
	var mouth := _hat.global_position + Vector3(0, 0.42, 0)
	var cols := _colors()
	var string: Array[Node3D] = []
	for i in LINKS:
		var b := _bow(cols[i % cols.size()], 0.33)
		b.global_position = mouth
		b.visible = false
		string.append(b)
	var tag := GameProps.make(&"sun_tag")
	_set.add_child(tag)
	tag.scale = Vector3.ONE * 0.9
	tag.visible = false
	string.append(tag)
	# Up out of the hat, over her head and away: each follows the one before it.
	var path := Curve3D.new()
	path.add_point(mouth, Vector3.ZERO, Vector3(0, 0.7, 0))
	path.add_point(on + Vector3(-0.2, 1.95, 0.5), Vector3(-0.5, -0.1, 0), Vector3(0.5, 0.1, 0))
	path.add_point(on + Vector3(1.5, 0.9, 0.8), Vector3(-0.3, 0.6, 0), Vector3(0.1, -0.3, 0))
	path.add_point(on + Vector3(1.7, 0.1, 0.9))
	var whole := path.get_baked_length()
	var gap := whole / (LINKS + 0.5)
	var pull := func(d: float) -> void:
		for i in string.size():
			var at := d - i * gap
			string[i].visible = at > 0.02
			string[i].global_position = path.sample_baked(clampf(at, 0.0, whole))
			string[i].rotation = Vector3(0, sin(i * 1.3 + d) * 0.5, sin(i * 1.9 + d) * 0.35)
	await _film([
		{"from": _p(Vector2(0.6, 4.9), 1.5), "to": _p(Vector2(0.4, 4.4), 1.5), "look": on + Vector3(0.1, 0.95, 0.4), "time": 6.0, "fov": 40.0,
			"call": func() -> void:
				her.face(_p(Vector2(-0.4, 6)))
				her.express(&"smug", 0.1)
				_later(0.3, func() -> void: _speak("more", "But wait! There is more!"))
				var tw := tag.create_tween()
				tw.tween_interval(1.0)
				for i in 5:
					tw.tween_callback(func() -> void: SceneSound.play(ranch, &"spin_swish", -12.0, 1.1 + 0.08 * i))
					tw.tween_method(pull, gap * 4.0 * i, gap * 4.0 * (i + 1), 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_later(2.4, _cheer)},
		# One, and the next, and the next.
		{"from": on + Vector3(1.9, 1.15, 3.1), "to": on + Vector3(-0.8, 1.25, 2.9), "look": on + Vector3(1.2, 1.05, 0.8), "look_to": on + Vector3(-0.8, 1.3, 0.5), "time": 4.6, "fov": 38.0,
			"call": func() -> void:
				her.express(&"worried", 1.5)
				_later(1.0, func() -> void:
					tag.create_tween().tween_method(pull, gap * 20.0, gap * 23.3, 3.2))},
		{"from": mouth + Vector3(0.6, 0.55, 2.3), "to": mouth + Vector3(0.45, 0.45, 1.75), "look": mouth + Vector3(0, 0.08, 0), "time": 3.0, "fov": 24.0,
			"call": func() -> void:
				pull.call(gap * 23.3)
				tag.global_position = mouth + Vector3(0, 0.1, 0.06)
				tag.rotation = Vector3(0.1, 0.2, 0.12)},
		{"setup": _close.bind(0.75), "time": 4.0, "fov": 30.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.express(&"worried", 0.1)
				_later(0.7, func() -> void: _speak("enough", "That's... enough for tonight."))},
	])
	for b in string:
		b.queue_free()


## She has thought about it all night.
func _goes_in() -> void:
	var on: Vector3 = cab.call("stage_at") + Vector3(0, 0.54, 0)
	# (After the last night nopony is on the other side.)
	var there := not _has("heist_end")
	her.global_position = on + Vector3(0.55, 0, 0.1)
	her.set_yaw(90.0)
	_hat.global_position = on + Vector3(-0.55, 0, 0.1)
	var mouth := _hat.global_position + Vector3(0, 0.46, 0)
	var apple := GameProps.make(&"apple")
	GameProps.tint(apple, Color(0.95, 0.2, 0.24))
	var bitten := GameProps.make(&"apple_bitten")
	var hoof := GameProps.make(&"little_hoof")
	for x: Node3D in [apple, bitten, hoof]:
		_set.add_child(x)
		x.visible = false
	var hoof_b := GameProps.make(&"little_hoof")
	_set.add_child(hoof_b)
	hoof_b.visible = false
	var hooves: Array[Node3D] = [hoof, hoof_b]
	for x in hooves:
		GameProps.tint(x, _colors()[0].lightened(0.3))
	var side := mouth + Vector3(0.2, 0.55, 2.7)
	var shots: Array = [
		{"setup": func() -> Dictionary:
				var f := her.face_point()
				return {"from": f + Vector3(-1.1, 0.05, 1.5), "look": f}, "time": 3.6, "fov": 32.0, "dof": "look", "ease": "hold",
			"call": func() -> void:
				her.express(&"smug", 0.2)
				_later(0.5, func() -> void: _speak("in", "Tonight, something goes IN."))},
		{"from": side + Vector3(0.2, 0.1, 0.5), "to": side, "look": mouth + Vector3(0.35, 0.3, 0), "time": 5.4, "fov": 36.0,
			"call": func() -> void:
				apple.visible = true
				apple.global_position = mouth + Vector3(0.1, 1.15, 0)
				var tw := apple.create_tween()
				tw.tween_property(apple, "global_position:y", mouth.y + 0.9, 1.0).set_trans(Tween.TRANS_SINE)
				tw.tween_property(apple, "global_position", mouth - Vector3(0, 0.4, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(func() -> void: apple.visible = false)
				# No thud.
				_later(3.2, func() -> void: _speak("hello", "Hello?"))},
	]
	if there:
		shots.append_array([
			# It comes back.
			{"from": side + Vector3(-0.15, -0.15, -0.9), "to": side + Vector3(-0.15, -0.2, -1.2), "look": mouth + Vector3(0.05, 0.16, 0.1), "time": 4.4, "fov": 34.0,
				"call": func() -> void:
					var rest := mouth + Vector3(0.33, 0.14, 0.17)  # on the brim
					var tw := bitten.create_tween()
					tw.tween_interval(1.5)
					tw.tween_callback(func() -> void: bitten.visible = true)
					tw.tween_method(func(q: float) -> void:
						bitten.global_position = (mouth - Vector3(0, 0.3, 0)).lerp(rest, q) + Vector3(0, sin(PI * q) * 0.75, 0)
						bitten.rotation = Vector3(q * TAU, 0.0, 0.0), 0.0, 1.0, 0.8)
					tw.tween_callback(func() -> void:
						SceneSound.play(ranch, &"pop_up", -14.0, 0.7)
						her.express(&"oh", 0.1))},
			{"setup": func() -> Dictionary:
					var f := her.face_point()
					return {"from": f + Vector3(-1.2, 0.0, 1.3), "look": f}, "time": 2.4, "fov": 30.0, "dof": "look", "ease": "hold",
				"call": func() -> void: _later(1.0, func() -> void: her.express(&"worried", 0.4))},
			# Two small hooves, over the brim. They hold on to it. Then they do not.
			{"from": side + Vector3(0.0, 0.0, -0.7), "to": side + Vector3(0.0, -0.1, -1.15), "look": mouth + Vector3(0.12, 0.2, 0.1), "time": 7.0, "fov": 34.0,
				"call": func() -> void:
					her.clip(&"sad", 1.2)
					for k in 2:
						var h := hooves[k]
						h.visible = true
						var up := mouth + Vector3(-0.11 + 0.22 * k, 0.05, 0.34)
						h.rotation.y = -0.12 + 0.24 * k
						h.global_position = up - Vector3(0, 0.5, 0.12)
						var tw := h.create_tween()
						tw.tween_interval(0.8 + 0.5 * k)
						tw.tween_property(h, "global_position", up + Vector3(0, 0.12, -0.05), 0.4).set_trans(Tween.TRANS_SINE)
						tw.tween_property(h, "global_position", up, 0.12)
						tw.tween_callback(func() -> void: SceneSound.play(ranch, &"pop_up", -20.0, 0.6))
						tw.tween_interval(2.4 - 0.5 * k)
						tw.tween_property(h, "global_position", up - Vector3(0, 0.55, 0.12), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
						tw.tween_callback(func() -> void: h.visible = false)
					_later(4.6, func() -> void:
						her.express(&"worried", 0.3)
						SceneSound.play(ranch, &"okay_sparkle", -18.0, 0.7))},
			{"setup": func() -> Dictionary:
					var f := her.face_point()
					return {"from": f + Vector3(-0.9, 0.35, 1.5), "look": f}, "time": 4.6, "fov": 32.0, "dof": "look", "ease": "hold",
				"call": func() -> void: _later(0.6, func() -> void: _speak("every", "Trixie is on every evening."))},
		])
	else:
		shots.append_array([
			{"from": mouth + Vector3(0.7, 2.0, 1.6), "to": mouth + Vector3(0.2, 1.9, 0.45), "look": mouth - Vector3(0, 0.3, 0), "time": 4.4, "fov": 22.0,
				"call": func() -> void:
					# On the bottom of it.
					apple.visible = true
					apple.global_position = _hat.global_position + Vector3(0.05, 0.22, 0)},
			{"setup": func() -> Dictionary:
					var f := her.face_point()
					return {"from": f + Vector3(-1.1, 0.05, 1.4), "look": f}, "time": 4.4, "fov": 30.0, "dof": "look", "ease": "hold",
				"call": func() -> void:
					her.express(&"sad", 0.4)
					_later(0.8, func() -> void: _speak("only", "It's only a hat."))},
		])
	await _film(shots)
	for x: Variant in [apple, bitten, hoof, hoof_b]:
		if is_instance_valid(x):
			x.queue_free()
	her.clip(&"idle")
	her.global_position = cab.call("_mark")
	her.face(_p(Vector2(0, 6)))
