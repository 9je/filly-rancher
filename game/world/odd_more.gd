extends Node
## EIGHT MORE ODD THINGS (2026-12-25), for odd_things.gd, which owns the table, the E and the count. They stand where a
## player who wanders was found to pass with nothing to do (scenes/test/human_days.gd, DAYQUIET).
##   couch   somepony had it brought out. Faint on it. ("Lesson Zero": "Of all the worst things that could happen, this
##           is the. Worst. Possible. THING!" Rarity, on hers.) Its gallery on mlp.fandom.com, looked at 2026-12-26: a
##           wine-red couch, gold feet, ONE high scrolled end; she stands BESIDE it, eyes shut, rears with a hoof thrown to
##           the ceiling and her mouth wide open, then lies draped along it, her head on the high end, forelegs over the
##           edge, a hoof to her brow, and looks out of one eye at whether Twilight is watching. All of it seen from the side.
##   bench   Lyra's, in the square. Sit like that. ("Dragonshy", the wiki's gallery: "The thing that started it all.")
##   band    a tuba, a drum, a banjo, a squeezebox, a mouth organ, in the grass where Pinkie dropped them. One a press, and
##           what you started goes on; with all five going, somepony follows. ("Swarm of the Century"; the gallery, looked at
##           2026-12-26: Pinkie high-stepping down the middle of the street, then along the open road out of town past
##           the bushes, never between the houses; they bob behind her in a loose string, a head apart, at every height.)
##   cannon  the party cannon, blue on two flowered wheels. It works. It works. It does not work. ("Sweet and Elite".)
##   hen     she crosses the road. Ask her.
##   stone   flat ones by the diving pool, where the houses back on to it. They skip further every time, until one comes back.
##   letter  Twilight's, to the Princess. The wind has it, and there are four.
##   echo    a board in the far wood that says so. Shout. It gives you back what you said, the first two times.

const GameProps := preload("res://world/game_props.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const SolidScript := preload("res://world/appleloosa.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WadeScript := preload("res://world/wade.gd")
const BarkScript := preload("res://ui/bark.gd")
const PumpScript := preload("res://world/pump.gd")
const Ground := preload("res://world/open_ground.gd")
const SwoonPose := preload("res://encounters/swoon_pose.gd")

## The faint: how fast she goes to its side, how long she is up on her hind legs, on her way over, down, and getting up.
const TROT := 2.7
const SWOON := 0.95
const OVER := 0.5
const LIE := 4.2
const RISE := 0.6
## Beside it (its own x): the hooves she goes over from. She lands with the middle of her on the seat, her head on the
## scroll at its -z end.
const COUCH_SIDE := 1.0
const COUCH_LIE := Vector3(-0.04, 0.55, 0.0)
const COUCH_LONG := 1.65
const COUCH_SAYS: Array[String] = ["Of all the worst things!", "THE. WORST. POSSIBLE. THING!", "...It is a very good couch."]
const BENCH_SAYS: Array[String] = ["Nopony sits like this.", "It is good for the back.", "Two legs would be enough."]
const HEN_SAYS: Array[String] = ["To get to the other side.", "The other side is closed.", "They are building homes there.", "I live here now."]
const LETTER_SAYS: Array[String] = ["\"Dear Princess: a lesson!\"", "\"Dear Princess: me again.\"",
	"\"Dear Princess: is it postage?\"", "RETURN TO SENDER"]
## [you, it]
const ECHO_SAYS := [["Hello!", "...hello!"], ["Anypony?", "...anypony?"], ["Who's there?", "...nopony."], ["Nopony who?", "...go home."]]
## [prop, march, where, how it lies]
const BAND := [["sw_tuba", "tuba", Vector3(0, 0.42, 0), Vector3(-0.25, 0.3, 0)], ["sw_drum", "drum", Vector3(1.05, 0.4, 0.1), Vector3(0, 0.5, 0)],
	["sw_banjo", "banjo", Vector3(-1.0, 0.12, 0.35), Vector3(-1.45, 0.7, 0)], ["sw_accordion", "accordion", Vector3(0.45, 0.24, 0.85), Vector3(0, -0.3, 0)],
	["sw_harmonica", "harmonica", Vector3(-0.4, 0.07, 1.05), Vector3(0, 0.5, 0)]]
const PAPERS: Array[String] = ["ff6fb1", "ffd24a", "6fc8ff", "a5e36a", "c49bff"]
const FACE := 1.2
## The bench is the map's own (rnl "lyrasbench"): its seat over the ground, and which way it looks.
const BENCH_SEAT := 0.34
const BENCH_YAW := 0.62

var odd: Node3D
var _times := {}
## What holds you: {id, at, yaw, tip, pose, back, t, secs}; empty when nothing does.
var _held := {}
var _playing: Array[AudioStreamPlayer3D] = []
var _march := 0.0
var _hen_side := 1.0
var _dud := false
var _letter := 0
var _letter_day := -1


func _n(id: String) -> int:
	_times[id] = int(_times.get(id, 0)) + 1
	return int(_times[id]) - 1


func has(id: String) -> bool:
	return id in ["couch", "bench", "band", "cannon", "hen", "stone", "letter", "echo"]


## Not now: she has had enough of it today, or it is on its way somewhere.
func spent(id: String) -> bool:
	return id == "letter" and _letter_day == int(odd.get("_day")) or id == "cannon" and _dud or not _held.is_empty()


func stand(id: String, hold: Node3D) -> void:
	match id:
		"couch":
			hold.rotation.y = 0.9
			_solid(hold, &"chaise")
		"cannon":
			hold.rotation.y = -2.2
			_solid(hold, &"party_cannon")
			_dud = false
		"band":
			for r: Array in BAND:
				var n := GameProps.make(StringName(r[0]))
				n.name = String(r[1])
				hold.add_child(n)
				n.position = r[2]
				n.rotation = r[3]
		"bench":
			hold.rotation.y = BENCH_YAW
		"hen":
			var hen := CrittersScript.chicken()
			hen.name = "Hen"
			hold.add_child(hen)
			hold.rotation.y = HEN_YAW
			hen.position.x = HEN_WAY * _hen_side
			hen.rotation.y = -PI * 0.5 * _hen_side
		"stone":
			hold.rotation.y = PI
			for i in 4:
				var s := GameProps.make(&"skip_stone")
				hold.add_child(s)
				s.position = Vector3([0.0, 0.3, -0.24, 0.05][i], [0.05, 0.05, 0.05, 0.15][i], [0.0, 0.12, 0.2, 0.08][i])
				s.rotation.y = i * 1.3
		"echo":
			hold.rotation.y = 0.5
			_solid(hold, &"pump_sign")
			hold.get_node(^"Prop").add_child(PumpScript._words("ECHO"))
		"letter":
			_letter = 0
			if _letter_day != int(odd.get("_day")):
				var l := GameProps.make(&"letter")
				l.name = "Letter"
				hold.add_child(l)
				l.position.y = 0.09
				l.rotation = Vector3(0.12, 0.6, 0)


func _solid(hold: Node3D, id: StringName) -> void:
	var n := GameProps.make(id)
	n.name = "Prop"
	hold.add_child(n)
	SolidScript.solid(n, LayersScript.PROPS)


func use(id: String, hold: Node3D) -> void:
	match id:
		"couch":
			_faint(hold)
		"bench":
			_sit(hold)
		"band":
			_play(hold)
		"cannon":
			_light(hold)
		"hen":
			_ask(hold)
		"stone":
			_skip(hold)
		"letter":
			_read(hold)
		"echo":
			_shout(hold)


# --- held ------------------------------------------------------------------------------------------------

func _hold_her(id: String, at: Vector3, yaw: float, tip: float, pose: StringName, secs: float) -> void:
	var p: CharacterBody3D = odd.get("player")
	_held = {"id": id, "from": p.global_position, "at": at, "yaw": yaw, "tip": tip, "pose": pose, "t": 0.0, "secs": secs}
	odd.call("_hold", id, secs + 0.4)


## (Any step gets her up again.)
func _physics_process(delta: float) -> void:
	if _held.is_empty():
		return
	var p: CharacterBody3D = odd.get("player")
	if not is_instance_valid(p):
		_held = {}
		return
	if _held.id == "couch":
		_swooning(delta, p)
		return
	if float(_held.t) > 0.0 and p.get("carried") == Vector3.INF:
		_held = {}
		return
	_held.t += delta
	var k := minf(1.0, float(_held.t) / 0.45)
	var up := float(_held.t) > 0.9 and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
	if Cinematic.is_playing() or _held.has("down") and float(_held.t) - float(_held.down) >= 0.35:
		var back: Vector3 = _held.from
		_held = {}
		p.call("carry_to", back, true)
		p.call("let_go")
		return
	if not _held.has("down") and (up or float(_held.t) > float(_held.secs)):
		_held.down = _held.t
	if _held.has("down"):
		# (Down again the way she got up: she was on the seat and then beside it, between two frames.)
		k = 1.0 - (float(_held.t) - float(_held.down)) / 0.35
	var at: Vector3 = (_held.from as Vector3).lerp(_held.at, k) + Vector3(0, 0.5 * sin(k * PI), 0)
	p.call("carry_to", at, true)
	p.call("carried_facing", float(_held.yaw), float(_held.tip) * k, _held.pose if k >= 1.0 else &"")


## SHE FAINTS. To the side of it she came from, up on her hind legs with a hoof to the sky, and over sideways on to it; one
## eye, to see who saw; and up on the hooves she fell from. (Till 2026-12-26 she stood ON it with her back to the lens and
## keeled over with her head in the air beside it, and was put back where she came from between two frames.)
var _swoon := {}


func _faint(hold: Node3D) -> void:
	var p: CharacterBody3D = odd.get("player")
	var here := hold.to_local(p.global_position)
	var s := signf(here.x) if here.x != 0.0 else 1.0
	# Seen from the side her legs come down on, from her head's end of it, or it is all belly; the other one if a tree is
	# in the way there. A cut: gliding round, the lens went through her head as she trotted by.
	var finds: Node3D = odd.get("finds")
	var secs := SWOON + OVER + LIE + RISE + 1.0
	if not _seen_from(finds, hold, s, secs) and _seen_from(finds, hold, -s, secs):
		s = -s
	# Round the end of it, never through it.
	var way: Array[Vector3] = [here]
	var end := COUCH_LONG * (signf(here.z) if here.z != 0.0 else 1.0)
	if s * here.x < 0.0:
		way.append(Vector3(-s * COUCH_SIDE, 0, end))
	if s * here.x < 0.0 or absf(here.z) > 1.0:
		way.append(Vector3(s * COUCH_SIDE, 0, end))
	way.append(Vector3(s * COUCH_SIDE, 0, COUCH_LIE.z))
	var far := 0.0
	for i in range(1, way.size()):
		far += Vector2(way[i].x - way[i - 1].x, way[i].z - way[i - 1].z).length()
	var walk := maxf(0.25, far / TROT)
	var body := (p.get("visuals") as Node3D).get_child(0) as Node3D
	var bones := body.find_children("*", "Skeleton3D", true, false)
	_swoon = {"hold": hold, "side": s, "way": way, "far": far, "walk": walk, "t": 0.0, "body": body, "n": _n("couch"), "cue": 0,
		"pose": SwoonPose.on(bones[0]) if not bones.is_empty() else null, "face": PonyActing.attach(body), "chest": _chest(bones, p)}
	if _swoon.pose != null:
		_swoon.pose.upper = 1 if s > 0.0 else 0
	_held = {"id": "couch"}
	odd.call("_hold", "couch", walk + SWOON + OVER + LIE + RISE + 0.5)


func _seen_from(finds: Node3D, hold: Node3D, s: float, secs: float) -> bool:
	var spots: Array[Vector3] = []
	for v: Vector3 in [Vector3(3.3, 1.5, -2.7), Vector3(3.8, 1.5, -1.9), Vector3(2.6, 1.5, -3.2), Vector3(4.1, 1.5, -0.8), Vector3(3.0, 1.6, -1.6)]:
		spots.append(hold.to_global(Vector3(v.x * s, v.y, v.z)))
	var sees: Array[Vector3] = []
	for v: Vector3 in [Vector3(0.6, 0.9, -1.2), Vector3(0.6, 1.0, 0.8), Vector3(1.0, 1.9, -0.6)]:
		sees.append(hold.to_global(Vector3(v.x * s, v.y, v.z)))
	return bool(finds.call("view_from", spots, hold.to_global(Vector3(0.35 * s, 1.02, 0.0)), sees, secs, true))


## How high the middle of her barrel is.
static func _chest(bones: Array, p: Node3D) -> float:
	if not bones.is_empty():
		var sk := bones[0] as Skeleton3D
		for n: String in ["LeftShoulder", "DEF_Shoulder.L"]:
			var i := sk.find_bone(n)
			if i >= 0:
				return clampf(((sk.global_transform * sk.get_bone_global_pose(i).origin).y - p.global_position.y) * 0.9, 0.5, 1.1)
	return 0.77


func _wake() -> void:
	if _swoon.is_empty():
		return
	if is_instance_valid(_swoon.pose):
		(_swoon.pose as Node).queue_free()
	if is_instance_valid(_swoon.face):
		(_swoon.face as PonyActing).drop()
	(odd.get("finds") as Node3D).call("view_done")
	_swoon = {}
	_held = {}
	(odd.get("_busy") as Dictionary).erase("couch")


## Each thing once, in its turn.
func _cue(i: int) -> bool:
	if int(_swoon.cue) != i:
		return false
	_swoon.cue = i + 1
	return true


func _swooning(delta: float, p: CharacterBody3D) -> void:
	var hold: Node3D = _swoon.hold if is_instance_valid(_swoon.hold) else null
	# (Put somewhere else, or a scene of somepony's: that has her now.)
	if hold == null or not is_instance_valid(_swoon.body) or Cinematic.is_playing() or float(_swoon.t) > 0.0 and p.get("carried") == Vector3.INF:
		if hold != null and Cinematic.is_playing() and p.get("carried") != Vector3.INF:
			p.call("carry_to", _on_grass(hold, (_swoon.way as Array)[-1]), true)
			p.call("let_go")
		_wake()
		return
	_swoon.t += delta
	var t := float(_swoon.t) - float(_swoon.walk)
	var s: float = _swoon.side
	var way: Array[Vector3] = _swoon.way
	var pose: SkeletonModifier3D = _swoon.pose
	var face: PonyActing = _swoon.face
	var yaw := hold.global_rotation.y
	var down := SWOON + OVER
	var asked := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
	if t < 0.0:
		# There, at a trot, and round to face along it at the last of it.
		var left := float(_swoon.far) * (1.0 + t / float(_swoon.walk))
		var at := way[-1]
		var to := way[-1] - way[-2]
		for i in range(1, way.size()):
			var step := way[i] - way[i - 1]
			var long := Vector2(step.x, step.z).length()
			if left <= long:
				at = way[i - 1] + step * (left / maxf(long, 0.001))
				to = step
				break
			left -= long
		var on := _on_grass(hold, at)
		p.call("carry_to", on, true)
		var going := hold.global_basis * to
		p.call("carried_facing", atan2(-going.x, -going.z) if t < -0.18 else yaw, 0.0, &"trot")
		return
	var foot := _on_grass(hold, way[-1])
	if asked and t > 0.3 and t < down:
		# (Not in the mood after all. Nothing has happened yet, if she is not on her way over.)
		if t < SWOON:
			p.call("carry_to", foot, true)
			p.call("let_go")
			_wake()
			return
	if t > down + 0.5 and t < down + LIE and (asked or Input.is_action_just_pressed(&"jump")):
		_swoon.t = float(_swoon.walk) + down + LIE
		t = down + LIE
	if t < SWOON and _cue(0):
		if int(_swoon.n) % 3 < 2:
			odd.call("_snd", "show/thunder", foot, -10.0)
		face.set_weights({&"CloseEyes": 1.0, &"MouthO": 0.5, &"JawOpen": 0.3, &"ConcernBrows": 1.0}, 0.15)
		# (Over the couch, not on her: she goes over sideways, and her line went out at the top of the picture.)
		var over_it := Node3D.new()
		hold.add_child(over_it)
		over_it.position = Vector3(-0.1 * s, -0.12, -0.2)
		over_it.create_tween().tween_callback(over_it.queue_free).set_delay(6.0)
		_swoon.says = over_it
		BarkScript.pop(over_it, COUCH_SAYS[int(_swoon.n) % 3], 3.2)
	if t >= down and _cue(1):
		odd.call("_snd", "spike/couch", hold.global_position, -6.0)
		if is_instance_valid(_swoon.says):
			(_swoon.says as Node3D).create_tween().tween_property(_swoon.says, "position", Vector3(0.1 * s, -0.75, -0.4), 0.4).set_trans(Tween.TRANS_SINE)
		# In on her face, from over the scroll.
		var close: Array[Vector3] = []
		for v: Vector3 in [Vector3(1.75, 2.15, -2.15), Vector3(1.2, 2.2, -2.6), Vector3(2.2, 2.1, -1.4)]:
			close.append(hold.to_global(Vector3(v.x * s, v.y, v.z)))
		var her_face := hold.to_global(Vector3(0.12 * s, 0.85, -0.45))
		(odd.get("finds") as Node3D).call("view_from", close, her_face, [her_face + Vector3(0, 0.3, 0)] as Array[Vector3], LIE + 0.6)
		var prop := hold.get_node(^"Prop") as Node3D
		prop.create_tween().tween_property(prop, "scale", Vector3.ONE, 0.6).from(Vector3(1.05, 0.86, 1.03)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if t >= down + 1.9 and _cue(2):
		# Did anypony see?
		face.set_weights({&"CloseEyes": 0.35, &"LidLowerer": 0.6, &"MouthSmirk": 0.5}, 0.2)
	if t >= down + 3.0 and _cue(3):
		face.set_weights({&"CloseEyes": 1.0, &"MouthO": 0.3, &"ConcernBrows": 1.0}, 0.12)
	if t >= down + LIE and int(_swoon.cue) < 5:
		_swoon.cue = 5
		face.express(&"neutral", 0.3)
		(odd.get("finds") as Node3D).call("view_done")
	# 0 on her hooves, 1 on her side.
	var over := 0.0
	if t < down:
		over = ease(clampf((t - SWOON) / OVER, 0.0, 1.0), 2.0)
	elif t < down + LIE:
		over = 1.0 - 0.05 * exp(-(t - down) * 6.0) * absf(sin((t - down) * 14.0))
	else:
		over = 1.0 - smoothstep(0.0, 1.0, (t - down - LIE) / RISE)
	if t >= down + LIE + RISE:
		p.call("carry_to", foot, true)
		p.call("let_go")
		_wake()
		return
	# The middle of her goes from over her hooves to the seat, and she turns about it.
	var chest: float = _swoon.chest
	var lean := s * PI * 0.5 * over
	var from := hold.to_local(foot) + Vector3(0, chest, 0)
	var mid := from.lerp(Vector3(COUCH_LIE.x * s, COUCH_LIE.y, COUCH_LIE.z), over) + Vector3(0, 0.12 * sin(over * PI), 0)
	p.call("carry_to", hold.to_global(mid + Vector3(sin(lean), -cos(lean), 0) * chest), true)
	p.call("carried_facing", yaw, lean, &"rear" if t < SWOON + 0.1 else &"idle")
	if pose != null:
		pose.amount = over
		# The hoof is up to the ceiling as she lands, stays there a moment, and drops.
		pose.fling = smoothstep(0.2, 0.9, over) * (1.0 - ease(clampf((t - down - 1.05) / 0.3, 0.0, 1.0), 2.2)) if t < down + LIE else 0.0
		pose.back = lerpf(deg_to_rad(-20.0) * smoothstep(0.2, 0.7, t), deg_to_rad(-6.0), over) if t < down + LIE else deg_to_rad(-6.0) * over


func _on_grass(hold: Node3D, at: Vector3) -> Vector3:
	var p := hold.to_global(at)
	return odd.call("_g", Vector2(p.x, p.z))


func _sit(hold: Node3D) -> void:
	var n := _n("bench")
	odd.call("_snd", "spike/creak", hold.global_position, -10.0, 1.4)
	_hold_her("bench", hold.global_transform * Vector3(0, BENCH_SEAT, 0.05), hold.global_rotation.y + PI, 0.0, &"sit", 6.0)
	odd.get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		if not _held.is_empty() and _held.id == "bench":
			_say_as_her(BENCH_SAYS[n % 3], 2.8))


func _say_as_her(text: String, secs: float) -> void:
	BarkScript.pop(odd.get("player"), text, secs)


# --- the rest ---------------------------------------------------------------------------------------------

## One more joins in. They stop when you go.
func _play(hold: Node3D) -> void:
	_playing = _playing.filter(func(a: Variant) -> bool: return is_instance_valid(a))
	var at := 0.0 if _playing.is_empty() else _playing[0].get_playback_position()
	var i := _playing.size()
	if i >= BAND.size():
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = load("res://assets/audio/scenes/swarm/march_%s.ogg" % BAND[i][1])
	a.unit_size = 7.0
	a.max_distance = 45.0
	a.volume_db = -6.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		a.bus = &"Effects"
	hold.add_child(a)
	a.play(at)
	_playing.append(a)
	if _playing.size() < BAND.size():
		odd.call("_hold", "band", 1.2)
		return
	odd.call("_hold", "band", 19.0)
	_follow(hold)
	var tw := hold.create_tween()
	tw.tween_interval(15.0)
	tw.tween_callback(func() -> void:
		for p in _playing:
			if is_instance_valid(p):
				p.queue_free()
		_playing.clear()
		odd.call("_say", hold, "One was still hungry.", 2.6))


## Out of the grass they come, in step: down the open street and away over the meadow. (The way was 24 m straight on till
## 2026-12-26: through a rock, "they walk through a rock", and two rows of houses. test_show_walks.gd looks along this one.)
const BAND_WAY: Array[Vector2] = [Vector2(-34.5, -32.6), Vector2(-36.0, -33.0), Vector2(-40.5, -33.0), Vector2(-43.0, -31.7), Vector2(-49.0, -30.6),
	Vector2(-57.0, -30.6), Vector2(-61.0, -35.0)]
const BAND_WIDE := 0.45
const BAND_PACE := 2.3
const BAND_GAP := 0.8
var _file: Array[Node3D] = []
var _file_on := 0.0
var _file_way := PackedVector2Array()
## Who stands in or by it, looked for four times a second.
var _in_way: Array[Node3D] = []
var _in_way_t := 0.0


func _follow(hold: Node3D) -> void:
	_file.clear()
	_file_on = 0.0
	_file_way = _open_way(BAND_WAY)
	for i in 9:
		var s := GameProps.make(&"odd_sprite")
		GameProps.tint(s, Color(PAPERS[i % PAPERS.size()]))
		hold.add_child(s)
		s.visible = false
		s.set_meta(&"wings", s.find_children("Wing*", "Node3D", true, false))
		_file.append(s)


## As much of the way as is clear today: what you built, or somepony has parked there, is not on the map. From the last
## clear place they take off.
func _open_way(way: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array([way[0]])
	var space := odd.get_world_3d().direct_space_state
	var up := func(p: Vector2) -> Vector3: return Vector3(p.x, 0, p.y)
	for i in range(1, way.size()):
		var n := ceili(way[i - 1].distance_to(way[i]) / 0.8)
		for k in range(1, n + 1):
			var at := way[i - 1].lerp(way[i], float(k) / n)
			if Ground.solid_between(space, Callable(odd, "_g"), up.call(out[-1]), up.call(at), BAND_WIDE - 0.15):
				return out
			out.append(at)
	return out


## So far along it, and which way it goes there.
static func _on_way(way: PackedVector2Array, far: float) -> Array:
	for i in range(1, way.size()):
		var long := way[i - 1].distance_to(way[i])
		if far <= long or i == way.size() - 1:
			return [way[i - 1].lerp(way[i], clampf(far / maxf(long, 0.001), 0.0, 1.0)), way[i] - way[i - 1], far - long]
		far -= long
	return [way[0], Vector2(-1, 0), far]


func _march_on(delta: float) -> void:
	_file_on += delta * BAND_PACE
	_in_way_t -= delta
	if _in_way_t <= 0.0:
		_in_way_t = 0.25
		_in_way.clear()
		_file.assign(_file.map(func(s: Variant) -> Node3D: return s if is_instance_valid(s) else null))
		for g: StringName in [&"townsfolk", &"pony_body", &"pony_life"]:
			for m in odd.get_tree().get_nodes_in_group(g):
				var b: Variant = m.get(&"mover") if g == &"pony_life" else m
				if is_instance_valid(b) and b is Node3D and _file.any(func(s: Node3D) -> bool: return s != null and s.global_position.distance_squared_to((b as Node3D).global_position) < 16.0):
					_in_way.append(b)
		_in_way.append(odd.get("player"))
	var left := false
	for i in _file.size():
		if not is_instance_valid(_file[i]):
			continue
		var s := _file[i]
		left = true
		var far := _file_on - 0.4 - BAND_GAP * i
		if far < 0.0:
			continue
		s.visible = true
		var on := _on_way(_file_way, far)
		var at: Vector2 = on[0]
		var p: Vector3 = odd.call("_g", at)
		var hop := absf(sin((_march + 0.12 * i) * TAU))
		var up := 0.35 + 0.14 * (i * 5 % 4) + 0.24 * hop
		# Over anypony in the way, not through her.
		var over := 0.0
		for b in _in_way:
			if is_instance_valid(b):
				over = maxf(over, 1.0 - smoothstep(1.0, 2.1, Vector2(b.global_position.x - at.x, b.global_position.z - at.y).length()))
		up += 2.1 * over
		var way: Vector2 = (on[1] as Vector2).normalized()
		var past := maxf(0.0, float(on[2]))
		var big := minf(1.0, far * 1.6)
		if past > 0.0:
			# The end of it: up they go, and off.
			at += way * past
			up += 0.55 * past * past
			big = 1.0 - smoothstep(4.5, 6.0, past)
			if past >= 6.0:
				_file[i] = null
				s.queue_free()
				continue
		s.global_position = Vector3(at.x, p.y + up, at.y)
		s.rotation.y = lerp_angle(s.rotation.y, atan2(way.x, way.y) - (s.get_parent() as Node3D).global_rotation.y, 1.0 if far < 0.1 else 1.0 - exp(-delta * 9.0))
		s.scale = Vector3.ONE * maxf(big, 0.01)
		for w: Node3D in s.get_meta(&"wings"):
			w.rotation.z = 0.5 * sin(_march * 38.0 + i) * (1.0 if String(w.name).begins_with("WingR") else -1.0)
	if not left:
		_file.clear()
		_in_way.clear()


## Whatever moves on its own in here, a frame at a time.
func tick(delta: float, nodes: Dictionary) -> void:
	if not _file.is_empty():
		_march_on(delta)
	if not _playing.is_empty() or not _file.is_empty():
		_march += delta
	if not _playing.is_empty() and nodes.has("band") and is_instance_valid(nodes.band):
		var hold := nodes.band as Node3D
		for i in _playing.size():
			var n := hold.get_node_or_null(NodePath(String(BAND[i][1]))) as Node3D
			if n != null:
				n.position = (BAND[i][2] as Vector3) + Vector3(0, 0.07 * absf(sin(_march * TAU + i * 0.4)), 0)
	if _dud and nodes.has("cannon") and is_instance_valid(nodes.cannon):
		var c := nodes.cannon as Node3D
		if float(odd.call("_far", c.global_position)) > 6.5:
			_dud = false
			_burst(c, 26)


## It works. It works, and there is a cupcake in it. It does not work. (It does. You had gone.)
func _light(hold: Node3D) -> void:
	var n := _n("cannon") % 3
	odd.call("_hold", "cannon", 3.0)
	odd.call("_snd", "wind/whistle", hold.global_position, -14.0, 1.8)
	var tw := hold.create_tween()
	tw.tween_interval(1.1)
	if n == 2:
		tw.tween_callback(func() -> void:
			odd.call("_snd", "improve/clunk_1", hold.global_position, -6.0, 1.5)
			odd.call("_say", hold, "...", 1.6)
			_dud = true)
		return
	tw.tween_callback(_burst.bind(hold, 18))
	if n == 1:
		tw.tween_callback(func() -> void:
			var cake := GameProps.make(&"cupcake")
			odd.add_child(cake)
			var from := hold.global_transform * Vector3(0, 1.3, 1.0)
			var to: Vector3 = odd.call("_g", Vector2(from.x, from.z) + Vector2(hold.global_basis.z.x, hold.global_basis.z.z) * 6.0)
			var fly := cake.create_tween()
			fly.tween_method(func(q: float) -> void:
				cake.global_position = from.lerp(to, q) + Vector3(0, 9.0 * q * (1.0 - q), 0)
				cake.rotation.x = q * 12.0 if q < 1.0 else PI, 0.0, 1.0, 1.2)
			fly.tween_callback(odd._snd.bind("visits/pomf", to, -6.0))
			fly.tween_interval(20.0)
			fly.tween_callback(cake.queue_free))


func _burst(hold: Node3D, many: int) -> void:
	odd.call("_snd", "pinkie/party_pop", hold.global_position, 0.0)
	odd.call("_snd", "pinkie/party_horn", hold.global_position, -8.0)
	var prop := hold.get_node(^"Prop") as Node3D
	prop.create_tween().tween_property(prop, "scale", Vector3.ONE, 0.5).from(Vector3(1.2, 0.8, 1.2)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var from := hold.global_transform * Vector3(0, 1.3, 1.0)
	for i in many:
		var c := GameProps.make(&"confetti")
		GameProps.tint(c, Color(PAPERS[i % PAPERS.size()]))
		odd.add_child(c)
		c.global_position = from
		c.scale = Vector3.ONE * 1.5
		var out := hold.global_basis * Vector3(randf_range(-1.8, 1.8), 0, randf_range(1.5, 6.0))
		var to: Vector3 = odd.call("_g", Vector2(from.x + out.x, from.z + out.z))
		var high := randf_range(1.5, 3.5)
		var tw := c.create_tween()
		tw.tween_method(func(q: float) -> void:
			c.global_position = from.lerp(to + Vector3(0, 0.05, 0), q) + Vector3(sin(q * 9.0 + i) * 0.25, high * 4.0 * q * (1.0 - q), 0)
			c.rotation = Vector3(q * 9.0, i, q * 7.0), 0.0, 1.0, randf_range(1.6, 2.6))
		tw.tween_interval(7.0)
		tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_callback(c.queue_free)


const HEN_YAW := 0.0
const HEN_WAY := 2.4


## Over she goes, and then she tells you.
func _ask(hold: Node3D) -> void:
	var hen := hold.get_node(^"Hen") as Node3D
	var n := _n("hen")
	odd.call("_hold", "hen", 3.6)
	_hen_side = -_hen_side
	var tw := hen.create_tween()
	tw.tween_property(hen, "rotation:y", -PI * 0.5 * -_hen_side, 0.25)
	tw.tween_method(func(x: float) -> void:
		hen.position.x = x
		hen.global_position.y = (odd.call("_g", Vector2(hen.global_position.x, hen.global_position.z)) as Vector3).y,
		hen.position.x, HEN_WAY * _hen_side, 1.5)
	tw.tween_property(hen, "rotation:y", 0.0, 0.3)
	tw.tween_callback(func() -> void: odd.call("_say", hen, HEN_SAYS[n % HEN_SAYS.size()], 2.6))


## Where E counts from: her, not the middle of the road.
func place(id: String, hold: Node3D) -> Vector3:
	if id == "hen":
		return (hold.get_node(^"Hen") as Node3D).global_position
	if id == "letter" and hold.has_node(^"Letter"):
		return (hold.get_node(^"Letter") as Node3D).global_position
	return hold.global_position


## Three skips, four, five; and the next one is sent back.
func _skip(hold: Node3D) -> void:
	var n := _n("stone") % 4
	var hops: int = [3, 4, 5, 4][n]
	odd.call("_hold", "stone", 0.5 + 0.34 * hops + (3.4 if n == 3 else 0.6))
	var s := GameProps.make(&"skip_stone")
	odd.add_child(s)
	var here := hold.global_position + Vector3(0, 0.7, 0)
	var way := hold.global_basis.z
	var first := here + way * 2.2
	first.y = FACE + 0.04
	var tw := s.create_tween()
	_arc(tw, s, here, first, 0.25, 0.3)
	var at := first
	for i in hops:
		tw.tween_callback(_plip.bind(at, i))
		var to := at + way * (1.6 - 0.12 * i)
		if i == hops - 1:
			break
		_arc(tw, s, at, to, 0.5 - 0.04 * i, 0.3)
		at = to
	tw.tween_property(s, "global_position:y", FACE - 0.5, 0.25)
	if n < 3:
		tw.tween_callback(s.queue_free)
		return
	# (Nopony is out there.)
	tw.tween_interval(1.3)
	var home := hold.global_position + hold.global_basis.x * 0.7
	tw.tween_callback(_plip.bind(at, 0))
	_arc(tw, s, Vector3(at.x, FACE, at.z), home, 2.4, 0.9)
	tw.tween_callback(func() -> void:
		odd.call("_snd", "maud/rock_plonk", home, -6.0)
		odd.call("_say", hold, "You dropped this.", 2.6))
	tw.tween_interval(20.0)
	tw.tween_callback(s.queue_free)


func _arc(tw: Tween, s: Node3D, from: Vector3, to: Vector3, high: float, secs: float) -> void:
	tw.tween_method(func(q: float) -> void:
		s.global_position = from.lerp(to, q) + Vector3(0, high * 4.0 * q * (1.0 - q), 0)
		s.rotation.y += 0.5, 0.0, 1.0, secs)


func _plip(at: Vector3, i: int) -> void:
	odd.call("_snd", "maud/rock_plonk", at, -12.0, 1.5 + 0.08 * i)
	var w: Object = (odd.get("ranch") as Node).get("rnl_world")
	var wade: Object = w.get("wade") if w != null else null
	if wade != null and is_instance_valid(wade):
		wade.call("splash", at)


## The wind takes it a little way on, and it is the next one.
func _read(hold: Node3D) -> void:
	var l := hold.get_node_or_null(^"Letter") as Node3D
	if l == null:
		return
	var i := _letter
	_letter += 1
	odd.call("_hold", "letter", 4.0)
	odd.call("_snd", "mail/slide", l.global_position, -6.0, 1.3)
	odd.call("_say", l, LETTER_SAYS[i], 3.0)
	var from := l.global_position
	var a: float = hold.global_rotation.y + [-0.3, 0.5, 0.8, 0.2][i]
	var last := i == LETTER_SAYS.size() - 1
	var to: Vector3 = odd.call("_g", Vector2(from.x + sin(a) * 4.5, from.z + cos(a) * 4.5))
	to.y += 14.0 if last else 0.09
	if last:
		_letter_day = int(odd.get("_day"))
	var tw := l.create_tween()
	tw.tween_interval(2.6)
	tw.tween_callback(odd._snd.bind("derpy/whoosh_by", from, -12.0))
	tw.tween_method(func(q: float) -> void:
		l.global_position = from.lerp(to, q) + Vector3(0, 0.0 if last else 5.0 * q * (1.0 - q), 0)
		l.rotation.y += 0.05
		l.rotation.z = 0.5 * sin(q * 14.0) * (1.0 - q), 0.0, 1.0, 1.3 if not last else 2.4)
	if last:
		tw.tween_callback(l.queue_free)


## You, and then the wood behind the board, a beat later and further off.
func _shout(hold: Node3D) -> void:
	var says: Array = ECHO_SAYS[_n("echo") % ECHO_SAYS.size()]
	odd.call("_hold", "echo", 4.4)
	_say_as_her(says[0], 1.4)
	var there := Node3D.new()
	hold.add_child(there)
	there.position = Vector3(0, 0.3, -4.5)
	var tw := there.create_tween()
	tw.tween_interval(1.8)
	tw.tween_callback(func() -> void: odd.call("_say", there, says[1], 2.4))
	tw.tween_interval(4.0)
	tw.tween_callback(there.queue_free)
