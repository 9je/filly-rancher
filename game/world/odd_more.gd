extends Node
## EIGHT MORE ODD THINGS (2026-12-25), for odd_things.gd, which owns the table, the E and the count. They stand where a
## player who wanders was found to pass with nothing to do (scenes/test/human_days.gd, DAYQUIET).
##   couch   somepony had it brought out. Faint on it. ("Lesson Zero": "Of all the worst things that could happen, this
##           is the. Worst. Possible. THING!" Rarity, on hers.)
##   bench   Lyra's, in the square. Sit like that. ("Dragonshy", the wiki's gallery: "The thing that started it all.")
##   band    a tuba, a drum, a banjo, a squeezebox, a mouth organ, in the grass where Pinkie dropped them. One a press, and
##           what you started goes on; with all five going, somepony follows. ("Swarm of the Century".)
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

## She is up this long before she goes over.
const SWOON := 1.05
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
	_held.t += delta
	var k := minf(1.0, float(_held.t) / 0.45)
	var up := float(_held.t) > 0.9 and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
	if up or float(_held.t) > float(_held.secs) or Cinematic.is_playing():
		var back: Vector3 = _held.from
		_held = {}
		p.call("carry_to", back, true)
		p.call("let_go")
		return
	var at: Vector3 = (_held.from as Vector3).lerp(_held.at, k) + Vector3(0, 0.5 * sin(k * PI), 0)
	p.call("carry_to", at, true)
	if _held.id == "couch":
		# UP on her hind legs first, a hoof to the sky, and THEN over. (She lay down on it as if for a nap: 2026-12-25.)
		var over := smoothstep(SWOON, SWOON + 0.32, float(_held.t))
		var lean := float(_held.tip) * over
		# (She tips about her hooves: back over the cushion with the middle of her.)
		var aside := Basis(Vector3.UP, float(_held.yaw)) * Vector3(sin(lean) * 0.62, 0.06 * sin(lean), -0.28 * over)
		p.call("carry_to", at + aside, true)
		p.call("carried_facing", float(_held.yaw), lean, &"" if k < 1.0 else (&"lie" if over > 0.4 else &"rear"))
		return
	p.call("carried_facing", float(_held.yaw), float(_held.tip) * k, _held.pose if k >= 1.0 else &"")


func _faint(hold: Node3D) -> void:
	var n := _n("couch")
	odd.call("_snd", "show/thunder" if n % 3 < 2 else "spike/couch", hold.global_position, -10.0)
	# Along it, her head to the scroll end, over on her side.
	_hold_her("couch", hold.global_transform * Vector3(0.0, 0.38, 0.3), hold.global_rotation.y, 0.95, &"lie", 5.0)
	_say_as_her(COUCH_SAYS[n % 3], 3.4)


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
	odd.call("_hold", "band", 14.0)
	_follow(hold)
	var tw := hold.create_tween()
	tw.tween_interval(12.0)
	tw.tween_callback(func() -> void:
		for p in _playing:
			if is_instance_valid(p):
				p.queue_free()
		_playing.clear()
		odd.call("_say", hold, "One was still hungry.", 2.6))


## Out of the grass they come, in step, and off over the hill.
func _follow(hold: Node3D) -> void:
	var way := hold.global_basis.z
	for i in 9:
		var s := GameProps.make(&"odd_sprite")
		GameProps.tint(s, Color(PAPERS[i % PAPERS.size()]))
		hold.add_child(s)
		var from := hold.global_position - way * (1.0 + 0.7 * i) + hold.global_basis.x * 1.6
		s.look_at_from_position(from, from - way)
		s.scale = Vector3.ONE * 0.01
		var tw := s.create_tween()
		tw.tween_interval(0.6 + 0.12 * i)
		tw.tween_property(s, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		tw.tween_method(func(q: float) -> void:
			var p := from + way * 24.0 * q
			p.y = (odd.call("_g", Vector2(p.x, p.z)) as Vector3).y + 0.35 + 0.22 * absf(sin(q * 60.0))
			s.global_position = p, 0.0, 1.0, 10.0)
		tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(s.queue_free)


## Whatever moves on its own in here, a frame at a time.
func tick(delta: float, nodes: Dictionary) -> void:
	if not _playing.is_empty() and nodes.has("band") and is_instance_valid(nodes.band):
		_march += delta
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
