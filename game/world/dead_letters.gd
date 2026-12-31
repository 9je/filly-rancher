extends Node3D
## DEAD LETTERS (docs/FIVE_HOURS.md 3): what Derpy does once she lives with you.
##
## She has a sack of post nopony else could deliver. There is no address on any of it, only a picture: of
## a door, a corner, whatever was in front of whoever sent it. You carry the picture, she flies along, and
## when you are standing where it was taken, you are there (E).
##   the first day    three pictures
##   the second       three that Derpy drew over, from memory: upside down, askew, seen by each eye
##   the third        there is a pony in each, at her door. When you get there, there is not. There is
##                    last week's post, and a small sign: she has moved.
## After that she is at those doors every day, and there is more post on the step. When the machine is
## dead they are sitting on their steps, reading it.
## On the third evening she gives you a letter of your own, for later. If you ever send her away, it lies by
## the mailbox the next day. It is a drawing of the two of you.
##
## In the story: var dead_n (days done), dead_day (the last of them), dead_got (bits, today's), flags dead_met,
## dead_done, dead_note (you have hers), dead_read.

const CallsYou := preload("res://world/calls_you.gd")
const Turns := preload("res://world/kept_turns.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Paper := preload("res://world/mail_paper.gd")
const MailbagScript := preload("res://encounters/mailbag.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const DrawingScript := preload("res://world/derpy_drawing.gd")
const RaceCrowd := preload("res://world/race_crowd.gd")

const HER := &"derpyhooves"
const DAY := 1
const DUSK := 2
const COUNT := 3
const PAY := 20
## Where she waits with her sack; where the letter for you will lie.
const HOME := Vector2(-61.5, -20.6)
const NOTE_AT := Vector2(-67.2, 10.6)
## Every picture: where it was taken from, and what it is of (height over the ground there). Three a day.
const SPOTS: Array = [
	# Sugarcube Corner, the oak, the spa.
	[Vector2(-7.9, -13.2), Vector3(-7.9, 2.7, -24.7)], [Vector2(16.3, -39.0), Vector3(16.3, 2.9, -50.5)], [Vector2(2.3, -0.3), Vector3(-9.2, 2.7, -0.3)],
	# The windmill in the orchard, the bridge, the boutique.
	[Vector2(-71.3, 59.4), Vector3(-79.4, 2.9, 51.3)], [Vector2(-0.4, 36.8), Vector3(-0.4, 2.3, 25.3)], [Vector2(45.2, 42.2), Vector3(45.2, 2.9, 30.7)],
	# Three doors: the station, the house with two, the tall one.
	[Vector2(-58.5, -43.6), Vector3(-50.4, 2.2, -35.5)], [Vector2(5.2, -27.1), Vector3(5.2, 2.2, -38.6)], [Vector2(10.2, -38.5), Vector3(10.2, 2.2, -27.0)]]
const HINTS: Array[String] = ["Smells like cake!", "It's a tree! With a door!", "The pointy purple one!",
	"It's an apple hat! No, a mill.", "It's a smile! No, a bridge.", "Two dress shops! Or one.",
	"That's the train!", "Two pink doors! Really two.", "The tall skinny one!"]
const THERE := 3.6
const EYE := 1.7
const LENS := 52.0
## After so long she says what she sees; after so much longer she flies there.
const HINT_AFTER := 35.0
const LEAD_AFTER := 80.0

const PHOTO := """shader_type canvas_item;
uniform int how = 0;
void fragment() {
	vec2 u = UV;
	vec4 c;
	if (how == 2) {
		// One eye, and the other.
		vec4 a = texture(TEXTURE, u + vec2(0.055, 0.02));
		vec4 b = texture(TEXTURE, u - vec2(0.055, 0.02));
		c = mix(a, b, 0.5);
	} else {
		c = texture(TEXTURE, u);
	}
	COLOR = vec4(mix(c.rgb, c.rgb * vec3(1.06, 1.0, 0.9), 0.6), 1.0);
}
"""

## WALKED AWAY: so much farther (metres) from the place in the picture than where you were given it, for so many seconds; or so long
## with nothing posted. Then she flies home and waits by her sack, and you may say yes again. (She flew along till night, and held
## every other story back: 2026-12-31.)
const OFF_BY := 26.0
const OFF_SECS := 6.0
const NO_POST := 240.0

enum { OFF, WAITS, BUSY, ROUND, AFTER, FLIES_HOME }

var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var her: StageActor
var n := 0
## The picture you carry, 0 to 2, and how long you have. The probe reads them.
var at_now := -1
var t_now := 0.0
## A probe sent her away without the whole of Sunny Acres.
var test_sent := false

var _phase := 0
var _day := 0
var _set: Node3D
var _card: CanvasLayer
var _doubles: Array = []
var _lead: Marker3D
var _bob := 0.0
var _said := 0
var _call_t := 0.0
var _steps: Node3D
var _steps_for := ""
var _note: Node3D
var _cues: Node3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "DeadLetters"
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


func _g(at: Vector2, up := 0.0) -> Vector3:
	return (ranch.call("_ground_point", Vector3(at.x, 3.0, at.y)) as Vector3) + Vector3(0, up, 0)


func _far(at: Vector3) -> float:
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


func _sent() -> bool:
	return test_sent or (ranch.call("_delivered_named_ids") as Array).any(func(id: Variant) -> bool: return StringName(str(id)) == HER)


func _penned() -> bool:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for i: PonyInstance in pen.ponies():
			if StringName(i.data_id) == HER:
				return true
	return false


## By day, one round a day, once her own round is over; never on the Steward's side of things.
static func due(phase: int, day: int, done: int, last_day: int, steward: bool) -> bool:
	return phase == DAY and done < COUNT and day > last_day and not steward


func _due() -> bool:
	return _story() != null and not StageActor.out_there(get_tree(), HER) and _has("mail_done") and due(_phase, _day, int(_var("dead_n", 0)), int(_var("dead_day", -1)), String(_var("reveal_route", "")) == "steward") and _penned() and Turns.may(_story(), "dead", _day)


## mail_round.gd asks: is she out with you today, and not at her slot?
func has_her() -> bool:
	return state != OFF or _due()


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null:
		return
	_lay_steps()
	_lay_note()
	if state == FLIES_HOME:
		if phase not in [DAY, DUSK]:
			_strike()
		return
	if state in [BUSY, ROUND]:
		if state == ROUND and phase not in [DAY, DUSK]:
			_strike()
		return
	n = int(_var("dead_n", 0))
	var far := _far(_g(HOME))
	match state:
		OFF:
			if far < 85.0 and _due():
				# On your way here: her body is put together ahead (she took 100 ms on the spot).
				StageActor.at_hand(HER)
			if far < 55.0 and _due() and bool(ranch.call("scene_free")):
				_lay()
		WAITS:
			if far > 75.0 or not _due():
				_strike()
			else:
				_away()
		AFTER:
			# Gone once you are; and the next morning she waits with the next sack.
			if _far(her.global_position) > 30.0 or phase not in [DAY, DUSK] or _due():
				_strike()


# --- her ------------------------------------------------------------------------------------------------------

func _put(on: Node3D, id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var m := GameProps.make(id)
	on.add_child(m)
	m.global_position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * size
	return m


func _lay() -> void:
	state = WAITS
	_set = Node3D.new()
	add_child(_set)
	_put(_set, &"mail_sack", _g(HOME + Vector2(-1.2, -0.7)), 0.4)
	her = StageActor.spawn(_set, HER, _g(HOME))
	MailbagScript.attach(her.body.find_children("*", "Skeleton3D", true, false)[0])
	her.face(_g(HOME + Vector2(2.0, 5.0)))
	her.express(&"happy", 0.0)
	_call_t = 1.0
	_away()


func _away() -> void:
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


func _strike() -> void:
	for e: Array in _doubles:
		if is_instance_valid(e[0]):
			StageActor.bring_back(e[0])
	_doubles = []
	_drop_card()
	at_now = -1
	her = null
	if _set != null:
		_set.queue_free()
	_set = null
	state = OFF


func lead() -> Node3D:
	if _story() == null or state > WAITS or not _due():
		return null
	_lead.global_position = _g(HOME)
	return _lead


# --- E -----------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if Cinematic.is_playing() or player.global_position.y < -20.0:
		return ""
	if _note != null and _far(_note.global_position) < 1.9:
		return "read it"
	match state:
		WAITS:
			return "help Derpy with her post" if _far(her.global_position) < 2.8 else ""
		ROUND:
			return "post it" if at_now >= 0 and _far(_stand(at_now)) < THERE else ""
	return ""


func use() -> bool:
	match offer(player.global_position):
		"read it":
			_read()
		"help Derpy with her post":
			_start()
		"post it":
			_post()
		_:
			return false
	return true


func _i(k: int) -> int:
	return n * 3 + k


func _stand(k: int) -> Vector3:
	return _g(SPOTS[_i(k)][0])


func _of(k: int) -> Vector3:
	var v: Vector3 = SPOTS[_i(k)][1]
	return _g(Vector2(v.x, v.z), v.y)


## On the step, a little out from what the picture is of.
func _step(i: int) -> Vector3:
	var a: Vector2 = SPOTS[i][0]
	var v: Vector3 = SPOTS[i][1]
	var b := Vector2(v.x, v.z)
	return _g(a + (b - a).normalized() * minf(4.2, (b - a).length() * 0.6))


# --- the pictures ----------------------------------------------------------------------------------------------------

## A picture of the place as it is, from where it was taken; `who` is in it, if anypony is.
func _snap(i: int, who := {}) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return ImageTexture.create_from_image(Image.create(16, 10, false, Image.FORMAT_RGB8))
	var v := SubViewport.new()
	v.size = Vector2i(576, 360)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_4X
	add_child(v)
	var c := Camera3D.new()
	c.fov = LENS
	v.add_child(c)
	var at := _g(SPOTS[i][0], EYE)
	var to: Vector3 = SPOTS[i][1]
	c.look_at_from_position(at, _g(Vector2(to.x, to.z), to.y))
	c.make_current()
	var actor: Node3D = null
	if not who.is_empty():
		actor = _citizen(who.i, _step(i), at)
	var saw := player.visible
	player.visible = false
	her.visible = false
	for q in 3:
		await RenderingServer.frame_post_draw
	var tex := ImageTexture.create_from_image(v.get_texture().get_image())
	player.visible = saw
	her.visible = true
	if actor != null:
		actor.queue_free()
	v.queue_free()
	return tex


## Somepony of the town, sitting, looking at `toward`.
func _citizen(i: int, at: Vector3, toward: Vector3) -> Node3D:
	var look: PonyLook = PonyLook.from_stock(RaceCrowd.TOWN[(i * 5 + 3) % RaceCrowd.TOWN.size()][0])
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var s := Node3D.new()
	add_child(s)
	s.global_position = at
	var d := toward - at
	s.rotation.y = atan2(-d.x, -d.z)
	var body := Visuals.build(data) if data != null else null
	if body != null:
		s.add_child(body)
		PonyPaint.apply(body, look)
		for a: AnimationPlayer in body.find_children("*", "AnimationPlayer", true, false):
			if a.has_animation(&"sit"):
				a.play(&"sit")
	return s


## In your hoof: an envelope's worth of picture, in the corner.
func _hold(tex: Texture2D) -> void:
	_drop_card()
	_card = CanvasLayer.new()
	_card.layer = 4
	add_child(_card)
	var paper := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.99, 0.96, 0.88)
	box.set_corner_radius_all(10)
	box.shadow_color = Color(0.1, 0.05, 0.15, 0.45)
	box.shadow_size = 10
	paper.add_theme_stylebox_override("panel", box)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(paper)
	paper.anchor_left = 1.0
	paper.anchor_right = 1.0
	paper.anchor_top = 1.0
	paper.anchor_bottom = 1.0
	paper.offset_left = -402
	paper.offset_right = -36
	paper.offset_top = -330
	paper.offset_bottom = -92
	paper.pivot_offset = Vector2(183, 119)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 11
	pic.offset_right = -11
	pic.offset_top = 11
	pic.offset_bottom = -20
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var how := at_now if n == 1 else -1
	var sh := Shader.new()
	sh.code = PHOTO
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("how", how)
	pic.material = m
	paper.add_child(pic)
	var lean := [0.05, -0.04, 0.03][at_now % 3] as float
	if how == 0:
		pic.flip_v = true
		pic.flip_h = true
	elif how == 1:
		lean = 0.62
	paper.rotation = lean + 0.5
	paper.modulate.a = 0.0
	paper.scale = Vector2.ONE * 0.6
	var tw := paper.create_tween().set_parallel()
	tw.tween_property(paper, "rotation", lean, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(paper, "scale", Vector2.ONE * (0.86 if how == 1 else 1.0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(paper, "modulate:a", 1.0, 0.15)


func _drop_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	_card = null


# --- the round ----------------------------------------------------------------------------------------------------------------

func _begin_film() -> void:
	_cues = Node3D.new()
	add_child(_cues)


func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _speak(take: String, text: String) -> void:
	her.speak("derpyhooves/dead_" + take, text, Cinematic.shared(get_tree()))


func _face(side: float, back: float, secs: float, f: Callable) -> Dictionary:
	return {"time": secs, "fov": 34.0, "dof": "look", "ease": "hold", "call": f,
		"setup": func() -> Dictionary:
			# You stand right where the camera does.
			player.visible = false
			var at := her.face_point()
			var b := Basis(Vector3.UP, her.global_rotation.y + PI)
			return {"from": at + b * Vector3(side, 0.05, back), "look": at}}


func _film(shots: Array, where: Vector3) -> void:
	var mine := _cues
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for w: String in ["from", "to"]:
			if s.get(w) is Vector3:
				cams.append(s[w])
	var hidden := StageActor.clear_view(ranch, cams, where + Vector3(0, 0.8, 0), [self, player])
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	player.visible = true
	# (Its own only: the next film may have begun, beach_story.gd _scene.)
	if is_instance_valid(mine):
		mine.queue_free()
	if _cues == mine:
		_cues = null


func _start() -> void:
	state = BUSY
	_story().call("set_flag", "dead_met")
	_story().call("set_var", "dead_got", 0)
	her.face(player.global_position)
	_begin_film()
	var words: Array = [["pictures", "They only have pictures on them.", &"happy"], ["drew", "I drew over these to help.", &"grin"], ["waving", "These ones are waving!", &"happy"]][n]
	await _film([
		_face(0.6, 2.7, 4.0, func() -> void:
			her.express(words[2], 0.1)
			her.clip(&"nod")
			_after(0.5, func() -> void: _speak(words[0], words[1])))], her.global_position)
	if her == null:
		return
	her.clip(&"idle")
	her.flight.take_off(0.5)
	state = ROUND
	_off_t = 0.0
	_next(0)


func _next(k: int) -> void:
	at_now = k
	t_now = 0.0
	_from = _far(_stand(k))
	_said = 0
	var tex: Texture2D = await _snap(_i(k), {"i": k} if n == 2 else {})
	if state != ROUND or at_now != k:
		return
	_hold(tex)
	SceneSound.play(ranch, &"letters_flutter", -8.0)
	if n == 2:
		_leave_post(_i(k), 4)


var _off_t := 0.0
var _from := 0.0
var _speed := 0.0


func _walked_off(delta: float) -> bool:
	if at_now < 0:
		return false
	_off_t = _off_t + delta if _far(_stand(at_now)) > _from + OFF_BY else 0.0
	return _off_t > OFF_SECS or t_now > NO_POST


func _go_home() -> void:
	state = FLIES_HOME
	at_now = -1
	_drop_card()
	_speed = 0.0
	_bob = 0.0
	her.express(&"happy", 0.2)
	BarkScript.pop(her, "I'll be by my sack!", 3.0, HER)


## Over the roofs, and down by her sack; there at once if nopony sees either.
func _on_her_way(delta: float) -> void:
	var home := _g(HOME)
	var d := (home - her.global_position) * Vector3(1, 0, 1)
	_speed = move_toward(_speed, minf(9.0, 0.8 + d.length() * 1.6), 7.0 * delta)
	var at := her.global_position + d.limit_length(_speed * delta)
	var high := _g(Vector2(at.x, at.z)).y + 7.0 * smoothstep(1.0, 12.0, d.length())
	at.y = lerpf(at.y, high, 1.0 - exp(-1.6 * delta)) if d.length() > 1.0 else move_toward(at.y, home.y, 2.5 * delta)
	her.global_position = at
	if d.length() > 0.3:
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-d.x, -d.z), clampf(delta * 5.0, 0.0, 1.0))
	var lens := get_viewport().get_camera_3d()
	var unseen := _bob > 3.0 and _far(at) > 12.0 and (lens == null or not lens.is_position_in_frustum(at) and not lens.is_position_in_frustum(home))
	if not unseen and (d.length() > 0.3 or absf(at.y - home.y) > 0.06):
		return
	her.global_position = home
	her.flight.land(0.4)
	her.clip(&"idle")
	_call_t = 12.0
	state = WAITS if _due() else AFTER


func _process(delta: float) -> void:
	_bob += delta
	if state == FLIES_HOME and her != null and not Cinematic.is_playing():
		_on_her_way(delta)
		return
	if state == WAITS and her != null and not Cinematic.is_playing():
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 18.0 and CallsYou.may(ranch, her):
			_call_t = 12.0
			BarkScript.pop(her, ["Nopony wants these!", "I fixed the pictures!", "Three more! Then lunch."][n], 3.4, HER)
	if state != ROUND or her == null or Cinematic.is_playing():
		return
	t_now += delta
	if _walked_off(delta):
		_go_home()
		return
	if _card != null:
		_card.visible = true
	# Ahead of you and to the left of what you see, never between you and it; or, if it takes you long, the way there.
	var goal := player.global_position
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var ahead := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
		goal += ahead * 3.4 + ahead.cross(Vector3.DOWN) * 2.7
	if t_now > LEAD_AFTER and at_now >= 0:
		var to := (_stand(at_now) - player.global_position) * Vector3(1, 0, 1)
		goal = player.global_position + to.limit_length(6.0)
	goal.y = _g(Vector2(goal.x, goal.z)).y + 1.15 + 0.16 * sin(_bob * 2.1)
	var was := her.global_position
	her.global_position = was.lerp(goal, 1.0 - exp(-delta * 2.2))
	var go := (her.global_position - was) * Vector3(1, 0, 1)
	var look := go if go.length() > delta * 0.8 else (player.global_position - her.global_position) * Vector3(1, 0, 1)
	if look.length() > 0.001:
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-look.x, -look.z), clampf(delta * 5.0, 0.0, 1.0))
	if t_now > HINT_AFTER and _said == 0 and at_now >= 0 and HINTS[_i(at_now)] != "":
		_said = 1
		BarkScript.pop(her, HINTS[_i(at_now)], 3.6, HER)
	elif t_now > LEAD_AFTER and _said == 1:
		_said = 2
		BarkScript.pop(her, "My other eye knows the way!", 3.6, HER)


## It goes where the picture is.
func _post() -> void:
	var k := at_now
	at_now = -1
	_drop_card()
	_story().call("set_var", "dead_got", int(_var("dead_got", 0)) | (1 << k))
	var from := player.global_position + Vector3(0, 1.3, 0)
	var to := _step(_i(k)) + Vector3(0, 0.12, 0)
	var e := Paper.envelope(Paper.DERPY, false)
	_set.add_child(e)
	SceneSound.play(ranch, &"letters_flutter", -4.0)
	var tw := e.create_tween()
	tw.tween_method(func(u: float) -> void:
		e.global_position = from.lerp(to, u) + Vector3(0, sin(PI * u) * 1.3, 0)
		e.rotation = Vector3(-PI * 0.5 * u, u * 5.0, 0), 0.0, 1.0, 0.8)
	tw.tween_callback(func() -> void: SceneSound.play(ranch, &"okay_sparkle", -10.0))
	if n < 2:
		if (ranch.call("vanishing_cabinet") as Node) != null:
			(ranch.call("vanishing_cabinet").get("pay") as Callable).call(PAY)
		_thanks(_i(k))
	elif k < 2:
		get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
			if her != null:
				her.express(&"worried", 0.3)
				BarkScript.pop(her, ["Nopony's in.", "Not in either."][k], 3.0, HER))
	await get_tree().create_timer(3.4, false).timeout
	if state != ROUND:
		return
	if k < 2:
		_next(k + 1)
	else:
		_home()


## Somepony was waiting for that: a window lights, a little confetti, a muffin.
func _thanks(i: int) -> void:
	await get_tree().create_timer(1.1, false).timeout
	if _set == null or her == null:
		return
	var m := _put(_set, &"muffin", _step(i) + Vector3(0, 0.1, 0), 0.3, 0.02)
	SceneSound.play(ranch, &"pop_up", -8.0, 1.2)
	m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	her.express(&"grin", 0.1)
	BarkScript.pop(her, ["Muffin!", "They like it!", "A muffin! For ME!"][i % 3], 2.4, HER)
	var to := m.global_position
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		if is_instance_valid(m) and her != null:
			var tw := m.create_tween()
			tw.tween_method(func(u: float) -> void:
				if her != null:
					m.global_position = to.lerp(her.face_point() - Vector3(0, 0.25, 0), u), 0.0, 1.0, 0.5)
			tw.tween_callback(m.queue_free))


# --- the last of the day --------------------------------------------------------------------------------------------------------

func _home() -> void:
	state = BUSY
	_story().call("set_var", "dead_n", n + 1)
	_story().call("set_var", "dead_day", _day)
	her.flight.land(0.4)
	var there := _stand(2) if n == 2 else player.global_position
	var step := _step(_i(2))
	var way := ((step - there) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	her.global_position = _g(Vector2(step.x, step.z) - Vector2(way.x, way.z) * 1.5 + Vector2(side.x, side.z) * 0.7)
	her.face(step)
	if n < 2:
		her.global_position = _g(Vector2(player.global_position.x, player.global_position.z) + Vector2(side.x, side.z) * 1.6)
		her.face(player.global_position)
		her.express(&"happy", 0.1)
		her.clip(&"hop")
		BarkScript.pop(her, ["All of them! Muffin?", "See? I fixed them."][n], 3.4, HER)
		state = AFTER
		return
	ranch.call("_place_player", _g(Vector2(there.x, there.z), 0.05), atan2(-way.x, -way.z))
	_begin_film()
	var shots: Array = [
		{"from": step - way * 4.8 - side * 2.4 + Vector3(0, 1.8, 0), "to": step - way * 4.2 - side * 2.2 + Vector3(0, 1.6, 0), "look": step + side * 0.2 + Vector3(0, 0.75, 0), "time": 4.0, "fov": 42.0,
			"call": func() -> void: player.visible = false},
		# How much of it there is; and the sign.
		{"from": step - way * 1.9 - side * 1.7 + Vector3(0, 1.25, 0), "to": step - way * 1.5 - side * 1.5 + Vector3(0, 1.1, 0), "look": step - side * 0.2 + Vector3(0, 0.3, 0), "time": 4.2, "fov": 34.0},
		_face(0.7, 2.6, 4.2, func() -> void:
			her.express(&"worried", 0.2)
			_after(0.7, func() -> void: _speak("tomorrow", "I'll try again tomorrow."))),
		_face(-0.6, 2.6, 5.4, func() -> void:
			her.express(&"oh", 0.1)
			_after(0.4, func() -> void: _speak("oh", "Oh! This one's yours."))
			_after(2.9, func() -> void:
				her.express(&"happy", 0.2)
				_speak("later", "It's for later."))),
	]
	await _film(shots, step)
	_story().call("set_flag", "dead_done")
	_story().call("set_flag", "dead_note")
	(ranch.call("vanishing_cabinet").get("pay") as Callable).call(PAY * 3)
	if her != null:
		her.clip(&"idle")
	state = AFTER


# --- the steps, ever after ------------------------------------------------------------------------------------------------------------

## Post on a step nopony comes out to; the sign.
func _leave_post(i: int, many: int) -> void:
	if _steps == null:
		_steps = Node3D.new()
		add_child(_steps)
	if _steps.has_node("At%d" % i):
		return
	var s := Node3D.new()
	s.name = "At%d" % i
	_steps.add_child(s)
	var at := _step(i)
	s.global_position = at
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 31 + 5
	for q in many:
		var e := Paper.envelope(Paper.DERPY, false)
		s.add_child(e)
		var r := 0.12 + 0.5 * sqrt(rng.randf()) * minf(1.0, many / 14.0 + 0.35)
		var a := rng.randf() * TAU
		e.position = Vector3(cos(a) * r, 0.05 + 0.028 * q, sin(a) * r)
		e.rotation = Vector3(-PI * 0.5 + rng.randf_range(-0.15, 0.15), rng.randf() * TAU, 0)
	var v: Vector2 = SPOTS[i][0]
	var back := Vector3(v.x - at.x, 0, v.y - at.z)
	var side := back.normalized().cross(Vector3.UP)
	var sign_ := _put(s, &"moved_sign", at + side * 0.95, atan2(-back.x, -back.z), 1.0)
	sign_.name = "Sign"


func _lay_steps() -> void:
	var want := ""
	if _has("dead_done"):
		want = "home" if _has("heist_end") else "post %d" % mini(5 + 2 * (_day - int(_var("dead_day", _day))), 26)
	elif int(_var("dead_n", 0)) == 2 and state == ROUND:
		return
	if want == _steps_for:
		return
	_steps_for = want
	if _steps != null:
		_steps.queue_free()
		_steps = null
	if want == "":
		return
	if want != "home":
		for k in 3:
			_leave_post(6 + k, int(want.get_slice(" ", 1)))
		return
	# They are back. There is a lot to read.
	_steps = Node3D.new()
	add_child(_steps)
	for k in 3:
		var at := _step(6 + k)
		var v: Vector2 = SPOTS[6 + k][0]
		var c := _citizen(k, at, _g(v))
		c.reparent(_steps)
		for q in 7:
			var e := Paper.envelope(Paper.DERPY, false)
			_steps.add_child(e)
			var a := q * 0.9 + k
			e.global_position = at + Vector3(cos(a) * 0.95, 0.05, sin(a) * 0.95)
			e.rotation = Vector3(-PI * 0.5, a * 2.0, 0)


# --- for later ---------------------------------------------------------------------------------------------------------------------------

func _lay_note() -> void:
	var want: bool = _has("dead_note") and not _has("dead_read") and _sent() and _phase in [0, DAY, DUSK]
	if want == (_note != null):
		return
	if not want:
		_note.queue_free()
		_note = null
		return
	_note = Node3D.new()
	add_child(_note)
	_note.global_position = _g(NOTE_AT)
	var e := Paper.envelope(Paper.DERPY, false)
	_note.add_child(e)
	e.position = Vector3(0, 0.3, 0)
	e.rotation = Vector3(-0.5, PI + 0.3, 0.1)
	e.scale = Vector3.ONE * 1.4
	var ring := GroundCue.make(Color(1.0, 0.85, 0.5), 0.7, 1.0)
	_note.add_child(ring)


func _read() -> void:
	_story().call("set_flag", "dead_read")
	var back := state
	state = BUSY
	var at := _note.global_position
	_note.queue_free()
	_note = null
	_begin_film()
	var page := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.08)
	page.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _drawing()
	m.albedo_color = Color(1.3, 1.26, 1.18)
	page.material_override = m
	_cues.add_child(page)
	page.global_position = at + Vector3(0, 0.55, 0)
	page.rotation = Vector3(-0.45, PI, 0.03)
	var out := page.global_basis.z.normalized()
	var cin := Cinematic.shared(get_tree())
	var paper := page.global_position
	await _film([
		{"from": paper + out * 3.4 + Vector3(0.3, 0.1, 0), "to": paper + out * 2.6, "look": paper, "time": 5.0, "fov": 30.0,
			"call": func() -> void:
				player.visible = false
				SceneSound.play(ranch, &"letters_flutter", -8.0)},
		# All she wrote on it.
		{"from": paper + out * 2.6, "to": paper + out * 2.05, "look": paper + Vector3(0, -0.05, 0), "time": 6.0, "fov": 30.0,
			"call": func() -> void: _after(1.0, func() -> void: _voice(cin))},
	], at)
	state = back


func _drawing() -> Texture2D:
	var look: PlayerLook = ranch.get("_game_state").get("player")
	var palette := StockPalette.load_player()
	return DrawingScript.texture(look.colour_of(&"coat", palette), look.colour_of(&"mane", palette))


## Hers, from wherever she is.
func _voice(cin: Cinematic) -> void:
	var line := "You didn't do anything wrong."
	cin.line(line)
	var path := "res://assets/audio/voice/proof/derpyhooves/dead_wrong.wav"
	if ResourceLoader.exists(path):
		var p := AudioStreamPlayer.new()
		p.stream = load(path)
		p.bus = &"Voice" if AudioServer.get_bus_index(&"Voice") >= 0 else &"Master"
		_cues.add_child(p)
		p.play()
