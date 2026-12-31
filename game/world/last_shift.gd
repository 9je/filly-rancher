extends "res://world/night_presses.gd"
## THE LAST SHIFT, THE BELT (docs/HEIST.md): the machine has had nothing for a day and a half, and it is
## hurrying. Before each of its five presses stands a friend with something it can not swallow.
##   E  take it from her
##   E  set it down on the belt, which carries it under the press, a step a beat
## It has to lie there when the press comes down. Each of them goes its own way:
##   mail     as the belt goes                         (Derpy)
##   rock     too heavy for the belt, half as far      (Maud)
##   cake     slides on its own icing, farther         (Pinkie Pie)
##   cabinet  goes, is not there, comes out behind     (Trixie)
##   cloud    does not know about belts: it drifts     (Rainbow Dash)
## Missed, it comes out the far end flat and she has another. Where a friend should stand whom you sent,
## stands her jar. It goes as the belt goes, and the press will not have her twice.
##
## Only the belt. last_night.gd owns it and hears jammed(i) and done().

signal jammed(i: int)

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const RecitalScript := preload("res://world/recital.gd")
const Works := preload("res://world/rainbow_factory.gd")

## What each brings, how she says so, and what she says when it goes by.
const CREW: Array[Dictionary] = [
	{"pony": &"derpyhooves", "thing": &"mail", "prop": &"mail_sack", "size": 1.5, "gives": "It's ALL their mail.", "again": "There's more. There's always more."},
	{"pony": &"maudpie", "thing": &"rock", "prop": &"boulder", "size": 1.0, "gives": "This is not Boulder.", "again": "I have more rocks."},
	{"pony": &"pinkiepie", "thing": &"cake", "prop": &"cake", "size": 1.6, "gives": "It's nine layers of NO.", "again": "Emergency cake!"},
	{"pony": &"trixie", "thing": &"cabinet", "prop": &"magic_cabinet", "size": 0.62, "gives": "It always comes back. Mostly.", "again": "That was the rehearsal."},
	{"pony": &"rainbowdash", "thing": &"cloud", "prop": &"raincloud", "size": 1.0, "gives": "Careful. He bites.", "again": "Got another one."},
]
## How far before the middle of its press you set a thing down, and where she stands.
const MARK := 2.2
const HERS := Vector3(1.05, 0.0, -2.75)
const NEAR := 1.5
## This far off the middle and it still has it.
const BITES := 0.8
const HURRY: Array[float] = [1.15, 1.25, 1.35, 1.45, 1.55]
## High enough to walk under, for good.
const STUCK := 3.2
const CLOUD_PACE := 0.9

var turn := 0
var held := false
var misses := 0
var sent: Array = []
## The thing on the belt: its node, the works' clock when it was set down, and seconds since.
var _thing: Node3D
var _on := false
var _from_t := 0.0
var _age := 0.0
var _friend: Node3D
var _mark: Decal
var _bark_t := 0.0
var _shown: Array[Node3D] = []


## How far a thing has come, `belt` metres of belt and `secs` seconds after you set it down.
static func gone_by(thing: StringName, belt: float, secs: float) -> float:
	match thing:
		&"rock":
			return belt * 0.5
		&"cake":
			return belt * 1.5
		&"cabinet":
			return belt if belt < 2.0 else belt - 1.4
		&"cloud":
			return secs * CLOUD_PACE
	return belt


## Between two places: the cabinet can not be seen there.
static func hidden(thing: StringName, belt: float) -> bool:
	return thing == &"cabinet" and belt > 1.7 and belt < 2.75


## The rock is no wider than it is: that one has to lie right in the middle.
static func caught(off: float, thing: StringName) -> bool:
	return absf(off) <= (0.5 if thing == &"rock" else BITES)


func begin(ids: Array[StringName]) -> void:
	sent = ids
	state = ON
	turn = 0
	misses = 0
	_bit.resize(5)
	player.set("sprint_on", false)
	player.set("speed_mult", 0.8)
	works.set("order", [0, 1, 2, 3, 4] as Array[int])
	works.connect("slammed", _on_slam)
	ranch.call("_place_player", _at(0.3, BELT_Y + 0.05, START_Z + 1.0), PI)
	_open_up(true)
	_mark = GroundCue.make(Color(1.0, 0.85, 0.35), 0.75, 1.6)
	add_child(_mark)
	# (The belt is open underneath: not on the floor below it as well.)
	_mark.size.y = 0.5
	for r: Node3D in works.get("_riders"):
		r.visible = false
	_stand()


func end() -> void:
	if state == OFF:
		return
	state = OFF
	_open_up(false)
	works.disconnect("slammed", _on_slam)
	works.set("hurry", 1.0)
	works.set("stuck", [-1.0, -1.0, -1.0, -1.0, -1.0] as Array[float])
	for ram: Node3D in works.get("_rams"):
		ram.visible = true
	for r: Node3D in works.get("_riders"):
		r.visible = true
	player.set("speed_mult", 1.0)
	player.set("sprint_on", true)


func her_jar_is_here(i: int) -> bool:
	var id: StringName = CREW[i].pony
	return sent.has(id) or sent.has(String(id))


## What goes under press `i`: her thing, or her.
func thing(i: int) -> StringName:
	return &"jar" if her_jar_is_here(i) else CREW[i].thing


func _z(i: int) -> float:
	return (works.get("PRESS_Z") as Array)[i]


static func coat_of(id: StringName) -> Color:
	return Color(str((RecitalScript.COLORS.get(String(id), ["ffb13d", "ffffff"]) as Array)[0]))


func _make(i: int) -> Node3D:
	var n := Node3D.new()
	if thing(i) == &"jar":
		var j := GameProps.make(&"color_jar")
		GameProps.tint(j, coat_of(CREW[i].pony), 0.9)
		j.scale = Vector3.ONE * 1.6
		n.add_child(j)
		var tag := GameProps.make(&"sun_tag")
		n.add_child(tag)
		tag.position = Vector3(0.24, 0.3, 0.34)
	else:
		var p := GameProps.make(CREW[i].prop)
		p.scale = Vector3.ONE * float(CREW[i].size)
		n.add_child(p)
	return n


## The next friend, and where to set it down.
func _stand() -> void:
	works.set("hurry", HURRY[turn])
	var z := _z(turn)
	_mark.global_position = _at(0.25, BELT_Y + 0.05, z - MARK)
	var id: StringName = CREW[turn].pony
	if her_jar_is_here(turn):
		_friend = _make(turn)
		add_child(_friend)
		_friend.global_position = _at(HERS.x, BELT_Y, z + HERS.z)
	else:
		var a := StageActor.spawn(self, id, _at(HERS.x, BELT_Y, z + HERS.z), 0.0)
		a.face(_at(-0.8, BELT_Y, z - 3.6))
		a.express(&"happy", 0.0)
		_friend = a
	_bark_t = 0.0


func _says(text: String) -> void:
	if _friend is StageActor and is_instance_valid(_friend):
		BarkScript.pop(_friend, text, 2.4, CREW[turn].pony)


func offer(p: Vector3) -> String:
	if state != ON or _on or turn >= CREW.size():
		return ""
	if held:
		return "set it down" if _flat(p, _mark.global_position) < 1.0 else ""
	if is_instance_valid(_friend) and _flat(p, _friend.global_position) < NEAR + 0.4:
		return "take her" if her_jar_is_here(turn) else "take it"
	return ""


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func use() -> void:
	match offer(player.global_position):
		"take it", "take her":
			held = true
			_thing = _make(turn)
			player.add_child(_thing)
			_thing.position = Vector3(0, 1.62, 0)
			SceneSound.play(ranch, &"pop_up", -8.0)
			if her_jar_is_here(turn):
				_friend.visible = false
			else:
				_says(CREW[turn].gives)
		"set it down":
			held = false
			_on = true
			_thing.reparent(self)
			_thing.global_position = _at(0.0, BELT_Y, _z(turn) - MARK)
			_thing.rotation = Vector3.ZERO
			_from_t = float(works.get("_t"))
			_age = 0.0
			SceneSound.play(ranch, &"rump_thud", -8.0)


func _belt() -> float:
	return Works.belt_at(float(works.get("_t"))) - Works.belt_at(_from_t)


func _physics_process(delta: float) -> void:
	if state != ON:
		return
	var here := player.global_position - works.global_position
	var stuck: Array = works.get("stuck")
	for i in 5:
		var shut := float(stuck[i]) < 0.0 and shut_in(0.0, 0.0, i)
		if shut and _shut[i].disabled and absf(here.z - _z(i)) < DEEP + 0.35 and absf(here.x) < 2.0:
			_threw_you(i, here.z)
		_shut[i].disabled = not shut
	if _on:
		_age += delta
		var d := gone_by(thing(turn), _belt(), _age)
		_thing.global_position = _at(0.0, BELT_Y + (0.5 + 0.12 * sin(_age * 5.0) if thing(turn) == &"cloud" else 0.0), _z(turn) - MARK + d)
		_thing.visible = not hidden(thing(turn), _belt())
		# Clean through, and out on the other side.
		if d - MARK > DEEP + 0.4:
			_missed()
	if turn >= CREW.size() and here.z > END_Z - 1.0:
		state = DONE
		done.emit([], [])


func _missed() -> void:
	misses += 1
	_on = false
	var t := _thing
	_thing = null
	var tw := t.create_tween()
	tw.tween_property(t, "global_position", t.global_position + Vector3(0, 0, 2.6), 0.9)
	tw.parallel().tween_property(t, "scale", Vector3(1.2, 0.05, 1.2), 0.5)
	tw.tween_callback(t.queue_free)
	if her_jar_is_here(turn):
		_friend.visible = true
	else:
		_says(CREW[turn].again)


func _on_slam(i: int) -> void:
	if not _on or i != turn:
		return
	if caught(gone_by(thing(turn), _belt(), _age) - MARK, thing(turn)):
		_jam()


## It bites. It has had better.
func _jam() -> void:
	_on = false
	var i := turn
	var what := thing(i)
	var stuck: Array = works.get("stuck")
	stuck[i] = Works.FACE_DOWN + 0.25
	var t := _thing
	_thing = null
	var tw := t.create_tween()
	tw.tween_property(t, "scale", Vector3(1.5, 0.35, 1.5), 0.08)
	SceneSound.play(ranch, &"boulder_plonk" if what == &"rock" else &"letters_burst" if what == &"mail" else &"party_pop", 0.0)
	cam.call("jolt", 0.8)
	var ram: Node3D = (works.get("_rams") as Array)[i]
	var up := create_tween()
	up.tween_interval(0.5)
	if what == &"cabinet":
		# There is no press there now. There is one over by the wall.
		up.tween_callback(func() -> void:
			ram.visible = false
			stuck[i] = STUCK + 2.0
			t.scale = Vector3.ONE)
		up.tween_interval(1.6)
		up.tween_callback(_comes_back.bind(ram))
	else:
		up.tween_method(func(y: float) -> void:
			stuck[i] = y
			if is_instance_valid(t):
				t.global_position.y = _at(0, y - 0.35, 0).y, Works.FACE_DOWN + 0.25, STUCK, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.global_position = _at(0, BELT_Y, _z(i))
	_spill(what, i)
	_shown.append(t)
	var f := _friend
	if f is StageActor:
		(f as StageActor).express(&"laugh", 0.1)
		(f as StageActor).clip(&"hop")
	turn += 1
	jammed.emit(i)
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		if state == ON and turn < CREW.size():
			_stand())
	if turn >= CREW.size():
		_mark.visible = false
		works.set("hurry", 0.6)


func _comes_back(ram: Node3D) -> void:
	if state != ON:
		return
	var other := ram.duplicate() as Node3D
	add_child(other)
	other.visible = true
	other.global_position = _at(6.6, 7.0, _z(3))
	other.rotation = Vector3(0.0, 0.4, PI * 0.5)
	other.scale = Vector3.ONE * 0.7
	_shown.append(other)
	var tw := other.create_tween()
	tw.tween_property(other, "global_position:y", _at(0, 1.0, 0).y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: SceneSound.play(ranch, &"boulder_plonk", 2.0))


## What comes out at the sides.
func _spill(what: StringName, i: int) -> void:
	var at := _at(0, BELT_Y + 0.4, _z(i))
	if what == &"jar":
		# She is out. It is not much, but it is not a jar.
		var c := coat_of(CREW[i].pony)
		for k in 14:
			var s := puff(c)
			add_child(s)
			s.global_position = at
			var a := TAU * k / 14.0
			var tw := s.create_tween().set_parallel()
			tw.tween_property(s, "global_position", at + Vector3(cos(a) * 1.6, 5.0 + (k % 4), sin(a) * 1.6), 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "modulate:a", 0.0, 2.6)
			tw.chain().tween_callback(s.queue_free)
		return
	var bits: Dictionary = {&"mail": [&"letter", 26], &"rock": [&"rock_a", 9], &"cake": [&"strawberry", 14], &"cloud": [&"drop", 16], &"cabinet": [&"star", 12]}
	for k in int(bits[what][1]):
		var n := GameProps.make(bits[what][0])
		n.scale = Vector3.ONE * (0.4 if what == &"rock" else 0.8)
		add_child(n)
		n.global_position = at
		var a := TAU * k * 0.382
		var to := at + Vector3(cos(a) * (1.0 + 0.09 * k), 0.0, sin(a) * 1.3)
		var top := 1.2 + 0.15 * (k % 6)
		var tw := n.create_tween()
		tw.tween_method(func(u: float) -> void:
			n.global_position = at.lerp(to, u) + Vector3(0, 4.0 * top * u * (1.0 - u) - 0.4 * u, 0)
			n.rotation = Vector3(u * 5.0, a, u * 3.0), 0.0, 1.0, 0.9)
		tw.tween_interval(3.0)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_callback(n.queue_free)


static func puff(c: Color) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(&"puff")
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.pixel_size = 0.009
	s.modulate = c.lerp(Color.WHITE, 0.25)
	return s
