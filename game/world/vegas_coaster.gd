extends Node3D
## THE WILD BLUE YONDER (world/vegas_story.gd): once round the whole city in a cloud for two. Lean to the gold stars, duck
## under what hangs low, hooves up over the top. Then the lights stutter, a switch falls the wrong way, and it goes where no
## ride should: through the brothers' show, through a room behind the rooms, once round the hall and out of the front doors.
##
## The last night it runs backwards, so you see what is behind you: Gladmane, in the next car, and he wants his box back.
## He throws what he has with him: horseshoes (lean away) and what was in the till (lean in, and it is yours). You duck
## under the signs. He is standing up, talking. He goes left, where it always goes left now.
##
## One film from end to end (systems/cinematic.gd), so it can be skipped like any other; the lens is ours while it is on.

const GameProps := preload("res://world/game_props.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
const Folk := preload("res://world/gala_folk.gd")
const TrackScript := preload("res://world/vegas_track.gd")

const TOP := 57.0
## How long before a thing you are told.
const WARN := 1.5

var s: Node3D
var place: Node3D
var guide: StageActor
var on := false
var over := false
var backwards := false
var stars := 0
var bumps := 0
## The leg under way, and how far along it.
var leg := 0
var m := 0.0
var speed := 0.0
var lean := 0.0
var low := 0.0
var high := 0.0
var _legs: Array[Dictionary] = []
var _car: Node3D
var _bar: Node3D
var _things: Array[Dictionary] = []
var _keys: CanvasLayer
var _eye := Node3D.new()
var _aim := Node3D.new()
var _tube: Node3D
var _t := 0.0
var _jolt := 0.0
var _fov := 70.0
var _dizzy := 0.0
var _chain: AudioStreamPlayer
var _rush: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _told := {}
var _photo: SubViewport
var _shown := {}
## Who is after you: his car, how far along it is, how close he keeps, and what the signs have made of his hair.
var bags := 0
var _him: StageActor
var _his: Node3D
var _hm := 0.0
var _gap := 13.0
var _bonks := 0
var _spur: TrackScript
var _gone := false
## A sign has just had his hair: the lens goes in on him for this long.
const NEAR := 0.95
var _near := 0.0


func setup(story: Node3D) -> void:
	name = "Coaster"
	s = story
	place = s.get("place")
	add_child(_eye)
	add_child(_aim)


# --- where it goes --------------------------------------------------------------------------------------------------------

## Off the main line, down into the clouds.
static func spur() -> TrackScript:
	var up := Vector3.UP
	return TrackScript.new([[Vector3(-86.6, 30.5, 17), Vector3(0.48, 1, 0)], [Vector3(-87, 35, 6), Vector3(0.35, 1, 0)], [Vector3(-85.5, 34.5, -7), Vector3(0.2, 1, 0)], [Vector3(-80, 27, -19), Vector3(0.3, 1, 0.2)],
		[Vector3(-70, 14, -27), Vector3(0.1, 1, 0.1)], [Vector3(-58, 1, -30), up], [Vector3(-46, -9, -31), up]])


static func through(points: Array) -> TrackScript:
	return TrackScript.new(points.map(func(p: Vector3) -> Array: return [p, Vector3.UP]))


## Off the hall's floor, out of the front doors and over the bridge.
static func out_line() -> TrackScript:
	return through([Vector3(0, 0.12, 25.4), Vector3(0, 0.12, 34), Vector3(0, 1.0, 46), Vector3(0, 2.75, 58), Vector3(0, 6.2, 68), Vector3(0, 11.0, 80), Vector3(0, 13.0, 92), Vector3(0, 11.0, 104)])


static func dark(long: float) -> TrackScript:
	return through([Vector3(0, -120, -300), Vector3(0, -120, -300 - long * 0.5), Vector3(0, -120, -300 - long)])


static func legs_first(main: TrackScript) -> Array[Dictionary]:
	return [
		{"id": "round", "track": main, "to": main.nearest(Vector3(-86.6, 30.5, 17)), "room": &"ride"},
		{"id": "spur", "track": spur(), "room": &"ride", "speed": 25.0},
		{"id": "dark1", "track": dark(44.0), "room": &"tunnel", "speed": 24.0},
		{"id": "stage", "track": through([Vector3(-69, 1.32, -8.4), Vector3(-58, 1.32, -8.4), Vector3(-47, 1.32, -8.0), Vector3(-36, 1.32, -8.4), Vector3(-28.4, 1.32, -8.6)]), "room": &"stage", "speed": 15.0, "from": 4.0},
		{"id": "dark2", "track": dark(26.0), "room": &"tunnel", "speed": 24.0},
		{"id": "back", "track": through([Vector3(-11.6, 0.12, -91.5), Vector3(-11.8, 0.12, -98), Vector3(-7.6, 0.12, -104.6), Vector3(0, 0.12, -106.2), Vector3(7.6, 0.12, -104.6), Vector3(11.6, 0.12, -98), Vector3(11.6, 0.12, -91.5)]), "room": &"back", "speed": 7.5, "from": 2.0},
		{"id": "dark3", "track": dark(20.0), "room": &"tunnel", "speed": 22.0},
		{"id": "hall", "track": through([Vector3(0, 0.12, -22), Vector3(-1.2, 0.12, -16.5), Vector3(-6.4, 0.12, -10), Vector3(-8.4, 0.12, -2), Vector3(-7.4, 0.12, 6), Vector3(-3.0, 0.12, 12), Vector3(0, 0.12, 18), Vector3(0, 0.12, 24)]), "room": &"hall", "speed": 11.5, "from": 1.0},
		{"id": "out", "track": out_line(), "room": &"ride", "speed": 21.0, "from": 7.0},
	]


## What there is on the way, by the places it is at: [near, on by so many meters, what, which side].
const LINE: Array = [
	[Vector3(23, 53, 68), -2.0, "star", 0, 1], [Vector3(15, 39, 67), 0.0, "star", 0, 1], [Vector3(8, 22, 66.5), 0.0, "star", 0, 1],
	[Vector3(-14, 9.5, 66), 0.0, "star", -1, 0], [Vector3(-14, 9.5, 66), 3.0, "star", -1, 0], [Vector3(-14, 9.5, 66), 8.0, "balloon", 1, 0],
	[Vector3(-58, 25, 64), 0.0, "star", 1, 0], [Vector3(-46, 37, 62), 0.0, "star", 1, 0], [Vector3(-34, 25, 61), 0.0, "star", 1, 0],
	[Vector3(-62, 13.5, 58), 2.0, "sign", 0, -1], [Vector3(-77, 17, 48), 0.0, "star", -1, 0], [Vector3(-77, 17, 48), 3.0, "star", -1, 0],
	[Vector3(-77, 17, 48), 16.0, "sign", 0, -1],
]


## The last night's: [how far along, what, which side, how high].
const LAST: Array = [
	[216.0, "star", 0, 1], [234.0, "star", 0, 1], [252.5, "star", 0, 1],
	[276.0, "shoe", 1, 0], [298.0, "shoe", -1, 0], [320.0, "sign", 0, -1], [348.0, "bag", 1, 0], [376.0, "shoe", 1, 0],
	[404.0, "sign", 0, -1], [424.0, "bag", -1, 0], [444.0, "sign", 0, -1],
]
## He comes out of the dark behind you on the way up; and here he goes left.
const HIS_FROM := 118.0
const LEFT_AT := 458.5
## How long what he throws is on its way.
const THROWN := 1.25


# --- on, and off -------------------------------------------------------------------------------------------------------------

func ready_up(guide_: StageActor, last := false) -> void:
	guide = guide_
	backwards = last
	over = false
	on = false
	stars = 0
	bumps = 0
	_told.clear()
	_car = GameProps.make_vegas(&"vg_car")
	add_child(_car)
	_bar = _car.find_child("Bar", true, false)
	var main: TrackScript = place.get("track")
	if last:
		_legs = [{"id": "round", "track": main, "to": main.length - 9.0, "room": &"ride"}]
	else:
		_legs = legs_first(main)
	bags = 0
	_hm = 0.0
	_gap = 13.0
	_bonks = 0
	_gone = false
	_near = 0.0
	if last:
		_lay_out_last(main)
	else:
		_lay_out(main)
	_keys = KeysScript.new()
	_keys.set("in_films", true)
	add_child(_keys)
	leg = 0
	m = 0.5
	speed = 0.0
	_seat()


func _lay_out(main: TrackScript) -> void:
	for r: Array in LINE:
		var d := main.nearest(r[0]) + float(r[1])
		var x := main.at(d)
		var n: Node3D
		match r[2]:
			"star":
				n = _star()
				n.transform = x * Transform3D(Basis.IDENTITY, Vector3(1.15 * r[3], 1.75 + 1.0 * r[4], 0))
			"balloon":
				n = GameProps.make_vegas(&"vg_loose")
				n.transform = x * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.85), Vector3(0.95 * r[3], 1.7, 0))
			"sign":
				n = GameProps.make_vegas(&"vg_icon_show")
				n.transform = x * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(0, 2.1, 0))
		add_child(n)
		n.global_position += place.get("O") as Vector3
		_things.append({"m": d, "what": r[2], "side": r[3], "up": r[4], "node": n, "done": false})


func _lay_out_last(main: TrackScript) -> void:
	for r: Array in LAST:
		var x := main.at(r[0])
		var n: Node3D
		match r[1]:
			"star":
				n = _star()
				n.transform = x * Transform3D(Basis.IDENTITY, Vector3(1.15 * r[2], 1.75 + 1.0 * r[3], 0))
			"sign":
				n = GameProps.make_vegas(&"vg_icon_show")
				# (Its lit side to you: the back of it was a black cloud over half the picture.)
				n.transform = x * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.1), Vector3(0, 2.1, 0))
			"shoe":
				n = Node3D.new()
				var shoe := GameProps.make(&"ga_shoe")
				n.add_child(shoe)
				shoe.scale = Vector3.ONE * 2.2
			"bag":
				n = GameProps.make(&"bit_bag")
				n.scale = Vector3.ONE * 1.5
		add_child(n)
		n.global_position += place.get("O") as Vector3
		if r[1] in ["shoe", "bag"]:
			n.visible = false
		_things.append({"m": r[0], "what": r[1], "side": r[2], "up": r[3], "node": n, "done": false})
	_spur = spur()
	_him = s.get("gladmane")
	_his = GameProps.make_vegas(&"vg_car")
	add_child(_his)
	_his.visible = false


## Where he is, and what he does about it.
func _he_comes(dt: float) -> void:
	if _him == null or _gone:
		return
	var main: TrackScript = _legs[0].track
	if m < HIS_FROM:
		return
	if not _his.visible:
		_his.visible = true
		_him.stop()
		_him.visible = true
		_him.clip(&"idle", 0.0)
		_him.express(&"smug", 0.0)
		_hm = m - 34.0
	# (On your tail: at twelve meters he was a dot all the way. What a sign does to him is seen first; then he drops back.)
	_near = maxf(0.0, _near - dt)
	_gap = lerpf(_gap, 6.6 + 0.9 * sin(_t * 1.3), 1.0 - exp((-2.6 if _near > 0.0 else -1.1) * dt))
	_hm = maxf(_hm, lerpf(_hm, m - _gap, 1.0 - exp(-2.2 * dt)))
	var x := main.at(_hm)
	if _hm >= LEFT_AT:
		x = _spur.at(minf(_hm - LEFT_AT, _spur.length))
		_once("wrong", true, func() -> void:
			_him.express(&"oh", 0.0)
			s.call("snd", "clank", x.origin + (place.get("O") as Vector3), 6.0, 30.0)
			s.call("say", _him, "wrong", "Wrong way, sugar! WRONG WAAAY!"))
		if _hm - LEFT_AT >= _spur.length - 1.0:
			_gone = true
			_his.visible = false
			_him.visible = false
			s.call("snd", "crash", place.call("at", -46.0, -31.0), 4.0, 40.0, 0.8)
			s.call("after", 0.7, func() -> void: s.call("snd", "claps", here().origin, -6.0, 20.0))
			return
		# (He would hold back for you: not in there.)
		_hm += 13.0 * dt
	x.origin += place.get("O") as Vector3
	_his.global_transform = x
	var up := 0.10 * absf(sin(_t * 5.0)) if _hm < LEFT_AT else 0.0
	_him.global_transform = x * Transform3D(Basis(Vector3.RIGHT, 0.10 * sin(_t * 3.1)), Vector3(0, 0.62 + up, 0.35))
	for r in _things:
		if r.what == "sign" and not r.has("bonk") and _hm > float(r.m) - 0.6:
			r["bonk"] = true
			_bonk(x)


## Not his face: his hair. Each sign has a little more of it.
func _bonk(x: Transform3D) -> void:
	_bonks += 1
	_near = NEAR
	s.call("after", NEAR, func() -> void: _gap = 14.0)
	_jolt = maxf(_jolt, 0.4)
	s.call("snd", "clank", x.origin, 6.0, 30.0, 0.8)
	_him.express(&"dazed_goofy", 0.0)
	match _bonks:
		1:
			Folk.hair_at(_him.body, Vector3(-0.75, 0, 0.35), 1.0)
			s.call("say", _him, "hair1", "Mind the HAIR!")
		2:
			Folk.hair_at(_him.body, Vector3(-1.25, 0, -0.5), 0.8)
			s.call("say", _him, "hair2", "It takes four HOURS, sugar!")
		_:
			_hair_goes(x)
	s.call("after", 1.1, func() -> void:
		if not _gone:
			_him.express(&"angry", 0.1))


## It was never his. It comes along the line to you, turning, and fits.
func _hair_goes(x: Transform3D) -> void:
	var on_him := _him.body.find_child("Wear_vg_pomp", true, false) as Node3D
	if on_him != null:
		on_him.visible = false
	s.call("say", _him, "hair3", "...That is NOT coming off my--")
	var wig := GameProps.make(&"vg_pomp")
	add_child(wig)
	var from := x * Vector3(0, 2.4, -0.4)
	var tw := wig.create_tween()
	tw.tween_method(func(k: float) -> void:
		var to: Vector3 = s.call("eyes") + here().basis.y * 0.5
		wig.global_transform = Transform3D(here().basis.orthonormalized() * Basis(Vector3.UP, k * TAU * 2.0), from.lerp(to, k) + here().basis.y * 3.2 * sin(PI * k)), 0.0, 1.0, 1.5)
	tw.tween_callback(func() -> void:
		wig.queue_free()
		s.call("wear", &"vg_pomp")
		s.call("snd", "pop", here().origin, 2.0, 20.0)
		s.call("your_face", &"oh", 1.6)
		guide.express(&"laugh", 0.1))


## All of him as he was (skipped, or over).
func _he_was_never_here() -> void:
	if _him != null:
		_him.visible = false
		var hair := _him.body.find_child("Wear_vg_pomp", true, false) as Node3D
		if hair != null:
			hair.visible = true
		Folk.hair_at(_him.body)
		_him.express(&"neutral", 0.0)
	_him = null


## From his hoof to where you will be.
func _fly_at_you(r: Dictionary) -> void:
	var n: Node3D = r.node
	var k := 1.0 - (float(r.m) - m) / (THROWN * maxf(speed, 8.0))
	if k < 0.0 or _him == null:
		return
	if not n.visible:
		n.visible = true
		s.call("snd", "swoop", _him.global_position, 0.0, 20.0, 1.3)
	var main: TrackScript = _legs[0].track
	var x := main.at(r.m)
	x.origin += place.get("O") as Vector3
	# (Sides are yours, and you sit the other way round.)
	var to := Transform3D(Basis(-x.basis.x, x.basis.y, -x.basis.z), x.origin) * Vector3(0.95 * r.side, 1.35, 0)
	n.global_position = (_him.global_transform * Vector3(0.3, 1.4, -0.6)).lerp(to, k) + x.basis.y * 1.1 * sin(PI * k)
	n.global_basis = x.basis.orthonormalized() * Basis(Vector3(0.3, 1.0, 0.2).normalized(), _t * 11.0) * Basis.from_scale(Vector3.ONE * (1.5 if r.what == "bag" else 1.0))


static var _star_mesh: ArrayMesh
static func _star() -> MeshInstance3D:
	if _star_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim := []
		for i in 10:
			var a := PI * 0.5 + TAU * i / 10.0
			rim.append(Vector3(cos(a), sin(a), 0) * (0.62 if i % 2 == 0 else 0.27))
		for side: float in [1.0, -1.0]:
			for i in 10:
				var tri := [Vector3(0, 0, 0.16 * side), rim[i], rim[(i + 1) % 10]] if side > 0 else [Vector3(0, 0, 0.16 * side), rim[(i + 1) % 10], rim[i]]
				st.set_color(Color("ffe86a") if i % 2 == 0 else Color("ffbf2e"))
				for v: Vector3 in [tri[0], tri[2], tri[1]]:
					st.add_vertex(v)
		_star_mesh = st.commit()
	var n := MeshInstance3D.new()
	n.mesh = _star_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## The whole ride, for Cinematic.
func shot() -> Dictionary:
	return {"from": Vector3.ZERO, "follow": _eye, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 72.0,
		"until": func() -> bool: return over, "call": _go}


func _go() -> void:
	on = true
	_t = 0.0
	_rush = s.call("loop", "rush", -40.0)
	s.call("play", "wild", -14.0)
	s.call("quiet", true)
	place.call("go", &"ride")


## All of it put away, wherever it had got to.
func put_away() -> void:
	on = false
	_he_was_never_here()
	for n: Variant in [_chain, _rush, _hum, _car, _keys, _tube, _his]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_chain = null
	_rush = null
	_hum = null
	_car = null
	_keys = null
	_tube = null
	_his = null
	for r: Dictionary in _things:
		if is_instance_valid(r.node):
			(r.node as Node).queue_free()
	_things.clear()


# --- every frame --------------------------------------------------------------------------------------------------------------------

func here() -> Transform3D:
	var l := _legs[leg]
	var x: Transform3D = (l.track as TrackScript).at(m)
	if backwards:
		x.basis = Basis(-x.basis.x, x.basis.y, -x.basis.z)
	return Transform3D(x.basis, x.origin + (place.get("O") as Vector3))


func _process(delta: float) -> void:
	if not on or over:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_steer(delta)
	_roll_on(delta)
	if over:
		return
	_seat()
	if backwards:
		_he_comes(delta)
	_meet()
	_say()
	_look(delta)


func _steer(dt: float) -> void:
	var playing: bool = _legs[leg].id == "round"
	var to := Input.get_axis(&"move_left", &"move_right") if playing else 0.0
	var down: bool = playing and Input.is_action_pressed(&"move_back")
	var up: bool = playing and not down and (Input.is_action_pressed(&"move_forward") or Input.is_action_pressed(&"jump"))
	if not playing and _legs[leg].id in ["spur", "out", "hall"]:
		up = true
	lean = lerpf(lean, to, 1.0 - exp(-11.0 * dt))
	low = lerpf(low, float(down), 1.0 - exp(-13.0 * dt))
	high = lerpf(high, float(up), 1.0 - exp(-11.0 * dt))
	_dizzy = maxf(0.0, _dizzy - dt)
	_jolt = maxf(0.0, _jolt - dt * 1.6)


func lifting() -> bool:
	return _legs[leg].id == "round" and _on_the_lift(m)


func _on_the_lift(d: float) -> bool:
	return d > _mark(Vector3(62, 12, -18)) and d < _mark(Vector3(34, 57, 69))


var _marks := {}
func _mark(p: Vector3) -> float:
	if not _marks.has(p):
		_marks[p] = (place.get("track") as TrackScript).nearest(p)
	return _marks[p]


## Up on a chain, and then only down hill.
func _pace() -> float:
	var l := _legs[leg]
	if l.id == "back":
		# There is time to see it.
		return lerpf(7.5, 5.2, sin(PI * clampf(m / (l.track as TrackScript).length, 0.0, 1.0)))
	if l.has("speed"):
		return l.speed
	if m < _mark(Vector3(62, 12, -18)):
		return 13.0
	if lifting():
		return 10.5
	var y: float = (l.track as TrackScript).at(m).origin.y
	return clampf(sqrt(80.0 + 2.0 * 7.6 * maxf(TOP - y, 0.0)), 9.0, 27.0) * (1.0 if m < _mark(Vector3(-33, 11.5, -61)) else 0.6)


func _roll_on(dt: float) -> void:
	speed = move_toward(speed, _pace(), (9.0 if _legs[leg].id == "round" else 60.0) * dt)
	m += speed * dt
	var l := _legs[leg]
	var end: float = l.get("to", (l.track as TrackScript).length)
	_rush.volume_db = lerpf(-34.0, -7.0, clampf(speed / 26.0, 0.0, 1.0)) if l.id != "back" else -40.0
	_rush.pitch_scale = 0.7 + speed / 50.0
	if lifting() != (_chain != null):
		if _chain == null:
			_chain = s.call("loop", "chain", -10.0)
		else:
			_chain.queue_free()
			_chain = null
	if m >= end:
		if leg + 1 >= _legs.size():
			over = true
			return
		leg += 1
		m = float(_legs[leg].get("from", 0.0)) + 0.01
		_enter(_legs[leg])


func _enter(l: Dictionary) -> void:
	_keys.call("show_keys", [])
	speed = l.speed
	place.call("go", l.room)
	if l.room == &"tunnel":
		_make_tube(l.track)
	elif _tube != null:
		_tube.queue_free()
		_tube = null
	match l.id:
		"spur":
			_jolt = 1.0
			s.call("snd", "clank", here().origin, 4.0, 20.0)
		"dark1", "dark2", "dark3":
			s.call("snd", "swoop", here().origin, 2.0, 20.0, 0.6)
			if l.id == "dark2":
				(s.get("_music") as AudioStreamPlayer).volume_db = -60.0
		"stage":
			_jolt = 1.0
			s.call("coaster_in_the_show")
			s.call("snd", "crash", here().origin, 2.0, 20.0)
		"back":
			_hum = s.call("loop", "hum", -12.0)
		"hall":
			_jolt = 1.0
			if _hum != null:
				_hum.queue_free()
				_hum = null
			(s.get("_music") as AudioStreamPlayer).volume_db = -6.0
			s.call("snd", "crash", here().origin, 2.0, 20.0)
			s.call("coaster_in_the_hall")
		"out":
			s.call("coaster_goes_out")


## Black, and rings of light in it.
func _make_tube(t: TrackScript) -> void:
	if _tube != null:
		_tube.queue_free()
	_tube = Node3D.new()
	add_child(_tube)
	_tube.global_position = place.get("O")
	var c := CylinderMesh.new()
	c.top_radius = 3.6
	c.bottom_radius = 3.6
	c.height = 260.0
	c.radial_segments = 20
	c.cap_top = false
	c.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = _flat_dark()
	_tube.add_child(mi)
	mi.position = t.at(t.length * 0.5).origin + Vector3(0, 1.4, 0)
	mi.rotation.x = PI * 0.5
	var ring := TorusMesh.new()
	ring.inner_radius = 3.25
	ring.outer_radius = 3.4
	ring.rings = 24
	ring.ring_segments = 6
	for i in 14:
		var r := MeshInstance3D.new()
		r.mesh = ring
		r.material_override = _ring_look(i % 3)
		_tube.add_child(r)
		r.position = t.at(0).origin + Vector3(0, 1.4, 6.0 - i * 7.0)
		r.rotation.x = PI * 0.5


static var _darks: Array[StandardMaterial3D] = []
static func _flat_dark() -> StandardMaterial3D:
	return _ring_look(3)


static func _ring_look(i: int) -> StandardMaterial3D:
	if _darks.is_empty():
		for c: Color in [Color("7ff0ff"), Color("ff6fc4"), Color("ffe06a"), Color("0b0914")]:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = c
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_darks.append(mat)
	return _darks[i]


# --- you two -------------------------------------------------------------------------------------------------------------------------------

func _seat() -> void:
	var x := here()
	_car.global_transform = x
	_bar.rotation.x = 0.05 * sin(_t * 23.0) * minf(1.0, speed / 14.0)
	var bob := 0.03 * sin(_t * 17.0) * minf(1.0, speed / 12.0)
	var k := 0.35 * sin(_t * 9.0) * minf(1.0, _dizzy)
	var body := Transform3D(Basis(Vector3.BACK, -0.42 * lean + k) * Basis(Vector3.RIGHT, 0.42 * high - 0.10 * low), Vector3(-0.5 + 0.34 * lean, 0.42 + bob - 0.42 * low + 0.12 * high, 0.45))
	s.call("carry", x * body)
	s.call("your_clip", &"idle")
	if guide != null:
		guide.global_transform = x * Transform3D(Basis(Vector3.BACK, -0.30 * lean) * Basis(Vector3.RIGHT, 0.36 * high - 0.08 * low), Vector3(0.5 + 0.22 * lean, 0.42 + bob - 0.36 * low + 0.10 * high, 0.45))


func _meet() -> void:
	if _legs[leg].id != "round":
		return
	var next: Dictionary = {}
	for r: Dictionary in _things:
		if r.done:
			continue
		if r.what == "star":
			(r.node as Node3D).rotate_object_local(Vector3.UP, 3.0 * get_process_delta_time())
		var d: float = r.m - m
		if d > 0.0 and r.what in ["shoe", "bag"]:
			_fly_at_you(r)
		if d > 0.0:
			if next.is_empty() or d < next.m - m:
				next = r
			continue
		r.done = true
		match r.what:
			"star":
				if (r.side == 0 or lean * r.side > 0.45) and (r.up == 0 or high > 0.5):
					stars += 1
					(r.node as Node3D).visible = false
					s.call("snd", "ding", here().origin, -2.0, 20.0, 1.0 + 0.06 * mini(stars, 10))
			"bag":
				if lean * r.side > 0.45:
					bags += 1
					(r.node as Node3D).visible = false
					s.call("snd", "win", here().origin, -4.0, 20.0, 1.2)
				else:
					s.call("snd", "swoop", here().origin, -6.0, 20.0)
			"shoe":
				if lean * r.side > -0.35:
					(r.node as Node3D).visible = false
					_bump("clank")
					_gap = 5.0
				else:
					s.call("snd", "swoop", here().origin, -4.0, 20.0)
					var n: Node3D = r.node
					n.create_tween().tween_property(n, "global_position", n.global_position + here().basis.z * -14.0 - Vector3(0, 9.0, 0), 0.7)
			"balloon":
				(r.node as Node3D).visible = false
				if lean * r.side > -0.35:
					_bump("pop")
				else:
					s.call("snd", "swoop", here().origin, -6.0, 20.0)
			"sign":
				# (Up and out of the way behind you: the lens comes after, and went through it.)
				if not backwards:
					var n: Node3D = r.node
					n.create_tween().tween_property(n, "position", n.position + n.basis.y.normalized() * 5.5, 0.2)
				if low < 0.5:
					_bump("clank")
				else:
					s.call("snd", "swoop", here().origin, -4.0, 20.0)
	_tell(next)


func _bump(sound: String) -> void:
	bumps += 1
	_jolt = 0.7
	_dizzy = 1.6
	s.call("snd", sound, here().origin, 0.0, 20.0)
	s.call("your_face", &"dazed_goofy", 1.4)


static func key_for(r: Dictionary) -> StringName:
	match r.what:
		"sign":
			return &"move_back"
		"balloon", "shoe":
			return &"move_left" if r.side > 0 else &"move_right"
	return &"move_forward" if r.up > 0 else &"move_left" if r.side < 0 else &"move_right"


## The one key that is wanted next, a second and a half before.
func _tell(next: Dictionary) -> void:
	var want: StringName = &""
	if not next.is_empty() and float(next.m) - m < WARN * maxf(speed, 8.0):
		want = key_for(next)
	if want == _shown.get("key", &"-"):
		return
	_shown["key"] = want
	if want == &"":
		_keys.call("show_keys", [])
		return
	_keys.call("show_keys", [[want, {&"move_back": "duck", &"move_forward": "hooves up"}.get(want, "catch!" if next.what == "bag" else "lean")]])
	_keys.call("hot", want, true)


# --- what is said, and seen ------------------------------------------------------------------------------------------------------------------------

func _once(id: String, when: bool, f: Callable) -> void:
	if when and not _told.has(id):
		_told[id] = true
		f.call()


func _say() -> void:
	var id: String = _legs[leg].id
	if id == "round":
		if backwards:
			s.call("coaster_backwards", self)
			return
		_once("up", m > _mark(Vector3(64, 26, 10)), func() -> void:
			guide.express(&"grin", 0.1)
			s.call("say", guide, "up", s.call("_or", "You can see your house from here. Don't look.", "Don't look down. Or do. It's nice.")))
		_once("top", m > _mark(Vector3(50, 56, 65)), func() -> void:
			s.call("say", guide, "top", s.call("_or", "Hooves up or it doesn't count!", "Hooves up! That's the rule!")))
		_once("drop", m > _mark(Vector3(23, 53, 68)) + 4.0, func() -> void:
			guide.express(&"laugh", 0.1)
			s.call("snd", "gasp", here().origin, 0.0, 20.0))
		_once("lights", m > _mark(Vector3(-86, 26, 28)) - 26.0, func() -> void:
			s.call("snd", "dark", here().origin, -4.0, 20.0, 1.6)
			_flicker())
		_once("switch", m > _mark(Vector3(-86, 26, 28)) - 4.0, func() -> void:
			guide.express(&"oh", 0.1)
			s.call("say", guide, "left", "It was supposed to go LEFT."))
	elif id == "back":
		_once("back", true, func() -> void:
			guide.express(&"happy", 0.0)
			s.call("your_face", &"oh", 0.0))
		_once("back2", m > 13.0, func() -> void:
			guide.express(&"worried", 0.4))
		_once("flash", m > (_legs[leg].track as TrackScript).length - 9.5, _flash)


## The whole city loses its breath.
func _flicker() -> void:
	var tw := create_tween()
	for k: Array in [[0.2, 0.08], [1.0, 0.12], [0.05, 0.16], [0.9, 0.10], [0.1, 0.3], [1.0, 0.2]]:
		tw.tween_callback(func() -> void: place.call("set_power", k[0]))
		tw.tween_interval(k[1])
	tw.tween_callback(func() -> void:
		var sw: Node3D = place.get("switch_")
		if sw != null:
			s.call("snd", "clank", sw.global_position, 6.0, 30.0)
			sw.create_tween().tween_property(sw.find_child("Arm", true, false), "rotation:z", 1.2, 0.18))


## The photo. (A small picture of its own, taken once, from where the ride has its camera; nothing is read back.)
func _flash() -> void:
	s.call("snd", "flash", here().origin, 4.0, 20.0)
	guide.express(&"gasp", 0.0)
	if _photo == null:
		_photo = SubViewport.new()
		_photo.size = Vector2i(720, 560)
		# (As the picture you are looking at has it: every look in it is ready then.)
		_photo.msaa_3d = get_viewport().msaa_3d
		_photo.own_world_3d = false
		add_child(_photo)
		var cam := Camera3D.new()
		cam.name = "Lens"
		cam.fov = 58.0
		_photo.add_child(cam)
		(load("res://systems/unseen.gd") as GDScript).call("watch", cam)
	var c := _photo.get_node(^"Lens") as Camera3D
	var x := here()
	c.look_at_from_position(x * Vector3(0.5, 1.95, -3.7), x * Vector3(-0.1, 1.55, 0.0))
	c.make_current()
	_photo.render_target_update_mode = SubViewport.UPDATE_ONCE
	# The lamp of it: all white, for a blink.
	var cin := Cinematic.shared(get_tree())
	var white := cin.get("_flash") as ColorRect
	if white != null:
		white.color.a = 0.9
		cin.create_tween().tween_property(white, "color:a", 0.0, 0.5)


func photo() -> Texture2D:
	return _photo.get_texture() if _photo != null else null


# --- the lens ----------------------------------------------------------------------------------------------------------------------------------------

func _back_there(d: float) -> Transform3D:
	var t: TrackScript = _legs[leg].track
	if d >= 0.0 and (t.closed or d <= t.length):
		return t.at(d)
	var end := t.at(clampf(d, 0.0, t.length))
	return end.translated(-end.basis.z * (d - clampf(d, 0.0, t.length)))


func _look(dt: float) -> void:
	var id: String = _legs[leg].id
	var room := id in ["stage", "back", "hall"]
	var behind := 4.7 if room else 6.6
	# (Backwards, the lens goes first, and what stands on the rails went by inside it: over the top of that.)
	if backwards:
		behind = 5.8
	var high_ := 2.3 if room else 4.1 if backwards else 3.1
	# (Where it breaks off, the main line goes up through where the lens would be: it ducks under.)
	if id == "round" and not backwards:
		high_ = lerpf(high_, 1.5, smoothstep(float(_legs[leg].to) - 12.0, float(_legs[leg].to), m))
	elif id == "spur":
		high_ = lerpf(1.5, high_, smoothstep(30.0, 42.0, m))
	var o: Vector3 = place.get("O")
	var way := -1.0 if backwards else 1.0
	var e := _back_there(m - behind * way)
	var a := _back_there(m + 8.0 * way)
	var eye := e.origin + e.basis.y * high_
	var at := a.origin + a.basis.y * 1.3
	var up := e.basis.y.lerp(a.basis.y, 0.4).normalized()
	if backwards:
		# (Where the rails bend up behind you, over the top, you two were below the picture.)
		var you := here().origin - o + here().basis.y * 1.5
		at = at.lerp(you, clampf((1.0 - e.basis.y.dot(a.basis.y)) * 2.2, 0.0, 0.85))
		if _near > 0.0 and _him != null and not _gone:
			at = at.lerp(_him.global_position - o + _his.global_basis.y * 1.5, smoothstep(0.0, 0.3, _near) * 0.8)
	if id == "back":
		# She looks round at it, so you do.
		var x := here()
		eye = x * Vector3(1.9, 2.35, 3.4) - o
		at = x * Vector3(-2.6, 1.9, -5.5) - o
		if m > (_legs[leg].track as TrackScript).length - 14.0:
			at = x * Vector3(-0.5, 1.6, -5.0) - o
		up = Vector3.UP
	var sh := _jolt * _jolt * 0.35 + 0.012 * speed / 20.0
	eye += Vector3(sin(_t * 41.0), sin(_t * 47.0 + 1.0), 0) * sh
	var wide := 64.0 if room else 34.0 if _near > 0.0 else 52.0 + clampf(speed, 0.0, 27.0) * 0.5 if backwards else 60.0 + clampf(speed, 0.0, 27.0) * 0.9
	_fov = lerpf(_fov, wide, 1.0 - exp((-11.0 if _near > 0.0 else -3.0) * dt))
	if _was_leg != leg or _cam == Vector3.INF:
		_was_leg = leg
		_cam = eye
		_at = at
		_up = up
	var k := 1.0 - exp((-5.0 if id == "back" else -24.0) * dt)
	_cam = _cam.lerp(eye, k)
	_at = _at.lerp(at, k)
	_up = _up.lerp(up, 1.0 - exp(-9.0 * dt)).normalized()
	_eye.global_position = o + _cam
	_aim.global_position = o + _at
	var cam := get_viewport().get_camera_3d()
	if cam != null and Cinematic.is_playing():
		cam.global_position = o + _cam
		cam.look_at(o + _at, _up)
		cam.fov = _fov


var _cam := Vector3.INF
var _at := Vector3.ZERO
var _up := Vector3.UP
var _was_leg := -1
