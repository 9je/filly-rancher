extends "res://world/valley_place.gd"
## THE BOAT TRIP (docs/AREA_BEACH.md): why you come back to the beach when the names are laid and the bottle has been read.
##
## "P.P.O.V. (Pony Point of View)" (mlp.fandom.com gallery, pictures 110 to 149, 270 to 309, 430 to 469 and 520 to 609, looked at
## 2026-12-29): a wooden boat with cream sails and a red apple on one, flat green sea, white curled clouds. Tea on a stand of three
## plates; Applejack in a red knitted cap, one eye shut, throws all of it overboard, and where it went down there are bubbles. A lime
## green paper fish with an orange eye hangs from the boom, to be hit with a stick. Then the sky goes the color of slate, somepony
## laughs at the wheel, three of them pull at one map, and the last picture is a wall of water as wide as the world with a very small
## boat before it. Each of the three tells it so that it was one of the others: in Pinkie's, Rarity is in a captain's cap and green
## glasses; in Applejack's, Rarity has a white hat as wide as she is and Pinkie the cap, on crooked. What really happened is under the
## boat all the time: the tri-horned bunyip, dark red, three pale horns, a moose's nose, the kindest eyes, who likes cucumber
## sandwiches. At the end he carries the boat on his neck.
##
## YOU SAIL IT. The sea is out past the umbrellas and it moves: down a wave you are fast, up it you are slow, off the top of it you
## fly (jump). Ninety seconds to fish out what this telling is about. Frills cut the water: he is coming up under you. Turn hard, or be
## in the air, or throw him a sandwich (E) and he goes for that. Whoever falls in lies on the water in a ring till you come by.
## THEN THE WAVE: and you ride it, all of the way in, between the wreck and the umbrellas, to the sand you began on.
## WHOSE STORY IT IS, a day at a time, by how often you have been (only of those you still have):
##   RARITY     tea to save. Applejack is the captain, and takes the wheel. To our doom!
##   PINKIE     paper fish on balloons: only from the top of a wave, or out of a jump. Rarity throws her luggage in your way.
##   APPLEJACK  chests, one at a time, and they sink. The gulls know where; Pinkie, who has the map, does not.
##   TRUE       all of that, and he swims beside you. Every sandwich comes back as a chest. He carries you home.
## All three sent: the boat lies there all the same. It is always the true one then.
## One film from end to end (systems/cinematic.gd), as the coaster is: hold Esc and you are back beside the boat.
## In the story: boat_n (days you have been), boat_day, boat_paid, boat_best, flag boat_heart (what he had, in the whale).

const DayPay := preload("res://systems/day_pay.gd")
const Accessories := preload("res://systems/accessories.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
const ReaderScript := preload("res://systems/reader.gd")
const GullScript := preload("res://world/gull.gd")

## The beach's own measure (tide_beach.gd): x to the side, z out to sea.
const LIES := Vector2(19.0, 30.5)
const LIES_YAW := 0.35
const CREW: Array[StringName] = [&"rarity", &"pinkiepie", &"applejack"]
enum { RARITY, PINKIE, APPLEJACK, TRUE }

const SECS := 90.0
## Higher than high water: over the humps, so that their umbrellas stand in it.
const SEA := 0.30
const FIELD := Rect2(-58.0, 84.0, 116.0, 152.0)
const START := Vector2(9.0, 92.0)
const CRUISE := 8.6
const SLOWEST := 4.5
const FASTEST := 14.0
const TURN := 1.55
const HOP := 7.4
const G := 15.0
## What is in the water: x, z, how wide, how high out of it. The stacks, the wreck, the whale, the bell, the umbrellas.
const ROCKS: Array[Vector4] = [Vector4(-50, 92, 3.4, 20), Vector4(54, 62, 2.9, 20), Vector4(57, 128, 4.2, 20), Vector4(-47, 150, 3.2, 20), Vector4(28, 166, 2.4, 20),
	Vector4(33.6, 90, 3.6, 20), Vector4(32, 97.5, 3.6, 20), Vector4(-2, 199, 3.2, 3), Vector4(-2, 206, 4.0, 3), Vector4(-2, 213, 3.6, 3), Vector4(-2, 128, 1.0, 20),
	Vector4(-13.4, 64.5, 0.8, 20), Vector4(16.6, 78.5, 0.8, 20), Vector4(-29.4, 98.5, 0.8, 20), Vector4(4.6, 116.5, 0.8, 20), Vector4(-13.4, 141.5, 0.8, 20)]
const WHALE := Vector2(-2.0, 206.0)
const BELL := 10
const HULL := 1.5
const AT_ONCE := 6
const REACH := 3.4
## So many sandwiches in the hamper.
const HAMPER := 2
const HER_WHEEL := 13.0
const CHEST_SECS := 14.0

## Him.
const HIS_PACE := 11.5
const RISES := 0.75
const TOSS := 2.9
const HIS_REST := Vector2(9.0, 13.0)

## The wave: how high, how far from its foot to its lip, how fast.
const TALL := 6.4
const WIDE := 11.0
const PACE := 8.6
const FROM_Z := 236.0
const ASHORE := 41.0
const HUMPS: Array[float] = [4.6, 9.4, 14.6, 18.6]

const PAY := 3
const MOST := 80
const DRY := 10

enum { OFF, SAIL, SEES, SURF, SAND }

var tale: Node3D
var beach: Node3D
var tide: Node3D
var on := false
var over := false
var part := OFF
var twist := RARITY
var t := 0.0
var pt := 0.0
var p := START
## Which way she points: 0 out to sea, more is toward +x.
var f := 0.0
var v := 0.0
var y := 0.0
var vy := 0.0
var up := 0.0
var steer := 0.0
var got := 0
var hits := 0
var tossed := 0
var sandwiches := HAMPER
## {"id", "n": StageActor, "seat": int, "wet": bool, "ring", "p": Vector2}
var crew: Array[Dictionary] = []
## {"what", "n", "p": Vector2, "t", "worth"}
var things: Array[Dictionary] = []
## Him: {"n", "jaw", "hump", "p", "is", "t", "to"}
var him := {}
## The sandwich that is in the water, or INF.
var bait := Vector2.INF

var _sea: Node3D
var _boat_there: Node3D
var _boat: Node3D
var _sail: Node3D
var _tiller: Node3D
var _keys: CanvasLayer
var _pile: Array[Node3D] = []
var _tellers: Array[StageActor] = []
var _said_near := false
var _ask_t := 0.0
var _eye := Node3D.new()
var _aim := Node3D.new()
var _cam := Vector3.INF
var _look_at := Vector3.ZERO
var _see := 0.0
var _fov := 62.0
var _basis := Basis.IDENTITY
var _spin := 0.0
var _knock := Vector2.ZERO
var _safe := 0.0
var _jolt := 0.0
var _new_t := 0.0
var _grab_t := HER_WHEEL
var _grab := 0.0
var _grab_way := 1.0
var _trunk_t := 9.0
var _wave_z := 1000.0
var _dz := 0.0
var _hump_i := 0
var _gulls: Array[Node3D] = []
var _spray := 0.0
var _bait_n: Node3D
var _coil: Node3D
var _loaded: Array[Resource] = []
var _asked := false
var _was_y := 0.0
var _seat_t := 0.0
var _rng := RandomNumberGenerator.new()
var _wash: AudioStreamPlayer


func setup(tale_: Node3D) -> void:
	name = "BeachBoat"
	tale = tale_
	beach = tale.get("beach")
	tide = tale.get("tide")
	ranch = tale.get("ranch")
	player = tale.get("player")
	ground_fn = beach.get("ground")
	add_child(_eye)
	add_child(_aim)


func _val(id: String, or_else: Variant) -> Variant:
	return tale.call("get_v", id, or_else)


func _today() -> int:
	return int(tale.get("_day"))


## Any day after the last tide, but for the two evenings that are about something else (beach_after.gd).
func open() -> bool:
	return bool(tale.call("flag", "beach_done")) and _today() > int(_val("beach_day", _today())) and not bool((tale.get("after") as Node).call("is_on"))


## Those of the three you have not sent, and who are not busy.
func present() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in CREW:
		if not sent(id) and not StageActor.out_there(get_tree(), id):
			out.append(id)
	return out


## Whose story it is today: each of theirs in turn, and then what it was.
static func tellings(here: Array[StringName]) -> Array[int]:
	var out: Array[int] = []
	for i in CREW.size():
		if CREW[i] in here:
			out.append(i)
	out.append(TRUE)
	return out


static func kind(n: int, last_day: int, day_: int, here: Array[StringName]) -> int:
	var all := tellings(here)
	return all[posmod(n - 1 if last_day == day_ and n > 0 else n, all.size())]


func today_is() -> int:
	var here: Array[StringName] = []
	for id in CREW:
		if not sent(id):
			here.append(id)
	return kind(int(_val("boat_n", 0)), int(_val("boat_day", -1)), _today(), here)


static func worth(things_: int, dry: int, first: bool) -> int:
	var full := mini(things_ * PAY, MOST) + dry * DRY
	return full if first else full / 5


# --- the sea ---------------------------------------------------------------------------------------------------------

## The waves out there, -1 to 1. The same sum is in shaders/beach_sea.gdshader (swell_at): what you see is what you ride.
static func swell(x: float, z: float, t_: float) -> float:
	return 0.72 * sin(z * 0.23 + t_ * 1.35 + 0.9 * sin(x * 0.045)) + 0.28 * sin(z * 0.13 - x * 0.17 + t_ * 0.9)


## How much of the wave there is, so far from its lip (its foot is at -WIDE).
static func wall(dz: float) -> float:
	return smoothstep(-WIDE, 0.0, dz) * (1.0 - smoothstep(0.0, 13.0, dz))


func lip(x: float) -> float:
	return _wave_z + 24.0 * -smoothstep(8.0, 34.0, absf(x - p.x)) - sin(x * 0.11) * 2.0


func amp() -> float:
	return lerpf(0.75, 1.25, smoothstep(20.0, 75.0, t)) if part == SAIL else (1.25 if part == SEES else 0.25)


func water(x: float, z: float) -> float:
	var l := float(tide.get("level"))
	var deep := smoothstep(0.5, 2.6, l - float(beach.call("h", x, z)))
	var h := l + amp() * deep * swell(x, z, t)
	if part >= SEES and part < SAND:
		h += TALL * wall(z - lip(x))
	return h


static func way(f_: float) -> Vector2:
	return Vector2(sin(f_), cos(f_))


func to_sea(q: Vector2, h: float) -> Vector3:
	return Vector3(q.x, h, q.y)


func w(q: Vector2, h: float) -> Vector3:
	return beach.call("place", to_sea(q, h))


# --- laid out --------------------------------------------------------------------------------------------------------

func arrived(is_in: bool) -> void:
	_go_home()
	_asked = false
	_said_near = false
	if not is_in or not open():
		# (Gone, not hidden: a hull nopony sees is still a hull to walk into.)
		if is_instance_valid(_boat_there):
			_boat_there.queue_free()
		_boat_there = null
		return
	if _boat_there == null:
		_boat_there = beach.call("put", &"bt_boat", LIES.x, LIES.y, LIES_YAW, 1.0, true, 0.5)
		if _boat_there != null:
			_boat_there.rotation.z = 0.16
	if _boat_there != null:
		_boat_there.visible = true


func _go_home() -> void:
	for a in _tellers:
		if is_instance_valid(a):
			a.queue_free()
	_tellers.clear()


const BY_IT: Array[Vector3] = [Vector3(15.6, 28.6, 0.6), Vector3(14.6, 31.6, -0.5), Vector3(17.2, 26.2, 2.4)]
## Whose story it is, waiting by it; the day of the true one all of them, and nopony looks at anypony.
func _stand_by() -> void:
	var kind_ := today_is()
	for i in CREW.size():
		var id := CREW[i]
		if kind_ != TRUE and i != kind_ or sent(id) or StageActor.out_there(get_tree(), id) or _tellers.any(func(a: Variant) -> bool: return is_instance_valid(a) and (a as StageActor).id == id):
			continue
		if not StageActor.may_stand(id):
			return
		var at := BY_IT[i if kind_ == TRUE else 0]
		var a := StageActor.spawn(self, id, beach.call("at", at.x, at.y, 0.02))
		a.only_one(false)
		a.face(beach.call("at", at.x + sin(at.z) * 5.0, at.y + cos(at.z) * 5.0))
		a.clip(&"sit" if kind_ == TRUE else &"idle", 0.0)
		a.express(&"angry" if kind_ == TRUE else &"smug", 0.0)
		_dress(a, kind_)
		_tellers.append(a)
		return


const WORDS: Array[String] = ["It was Applejack. Obviously.", "It was Rarity! So there!", "It wasn't me. It was them two."]


func _process(delta: float) -> void:
	if part != OFF:
		if on:
			_trip(delta)
		return
	if beach == null or not bool(beach.get("inside")) or _boat_there == null or not _boat_there.visible or bool(tale.get("_busy")):
		return
	var q: Vector2 = beach.call("here")
	var off := q.distance_to(LIES)
	_ask_t -= delta
	if off < 42.0 and _ask_t <= 0.0:
		_ask_t = 0.6
		_order()
		_stand_by()
	if off < 9.0 and not _said_near and not _tellers.is_empty() and not Cinematic.is_playing():
		_said_near = true
		var k := today_is()
		say(_tellers[0], "Hmph." if k == TRUE else WORDS[k], 2.8)


const MODELS: Array[StringName] = [&"bt_tea", &"bt_fish", &"bt_chest", &"bt_bunyip", &"bt_hump", &"bt_ring", &"bt_sandwich", &"balloon", &"bch_case", &"gem_heart", &"bch_hat"]
const SOUNDS: Array[String] = ["beach/splash", "beach/roar", "beach/ride", "beach/gulp", "beach/bell", "vegas/ding", "vegas/hop", "vegas/crash", "vegas/pop", "vegas/swoop", "gorge/cheer", "beach/surf"]
func _order() -> void:
	if _asked:
		return
	_asked = true
	for id in MODELS:
		ReaderScript.ask("res://assets/models/games/%s.glb" % id)
	for id in CREW:
		if not sent(id):
			StageActor.at_hand(id)


# --- E ---------------------------------------------------------------------------------------------------------------

func offers(q: Vector2) -> String:
	return "the boat trip" if part == OFF and _boat_there != null and _boat_there.visible and open() and q.distance_to(LIES) < 4.6 else ""


func go() -> void:
	if part != OFF:
		return
	part = SAIL
	on = false
	over = false
	tale.set("_busy", true)
	twist = today_is()
	_day_of = _today()
	if int(_val("boat_day", -1)) != _today():
		tale.call("set_v", "boat_n", int(_val("boat_n", 0)) + 1)
		tale.call("set_v", "boat_day", _today())
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	snd("beach/splash", player.global_position, -4.0)
	await ranch.call("_palace_fade_to", 1.0, 0.35)
	_order()
	_go_home()
	tide.set("gentle", true)
	tide.call("go", SEA, 0.2)
	for c: Callable in _steps():
		c.call()
		await get_tree().process_frame
	for id in present():
		# (Her body is put together on a worker. A blink longer in the dark, not a stop at sea.)
		var till := Time.get_ticks_msec() + 2500
		while not StageActor.may_stand(id) and Time.get_ticks_msec() < till:
			await get_tree().process_frame
		if StageActor.may_stand(id):
			_board(id)
			await get_tree().process_frame
	_ready_up()
	if hud != null:
		hud.visible = false
	(func() -> void: ranch.call("_palace_fade_to", 0.0, 0.5)).call_deferred()
	var her := _teller()
	await Cinematic.shared(get_tree()).play([
		{"from": w(p + Vector2(-9.0, 10.0), SEA + 2.4), "to": w(p + Vector2(-6.0, 15.0), SEA + 3.2), "look": w(p + Vector2(0, 1.0), SEA + 1.8), "look_to": w(p + Vector2(0, 7.0), SEA + 1.8), "time": 3.2, "fov": 50.0, "with_you": true, "sets": false,
			"call": func() -> void:
				on = true
				if her != null:
					say(her, ["It was to be an elegant cruise.", "It was a boat PARTY!", "It was a treasure hunt, see.", "All right. What did we see?"][twist], 2.8)},
		{"from": Vector3.ZERO, "follow": _eye, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 62.0, "until": func() -> bool: return over, "call": func() -> void:
				_see = 1.0
				# (Ten seconds went by before anything said what you are out here for.)
				if her != null:
					say(her, ["My tea things! Fish them out!", "Catch the fish! Jump for them!", "Chests! Before they sink!", "Fish it out. All of it."][twist], 3.4)},
	], {"freeze": [player], "host": ranch})
	var whole := over
	on = false
	if whole:
		await ranch.call("_palace_fade_to", 1.0, 0.3)
	var dry := aboard()
	_put_away()
	if hud != null:
		hud.visible = true
	ranch.call("_place_player", beach.call("at", LIES.x - 3.4, LIES.y - 1.0, 0.1), beach.call("yaw_to", LIES - Vector2(3.4, 1.0), LIES))
	await get_tree().create_timer(0.3, false).timeout
	player.set_physics_process(true)
	player.call("swallow_jump")
	arrived(bool(beach.get("inside")))
	_said_near = true
	await ranch.call("_palace_fade_to", 0.0, 0.5)
	tale.set("_busy", false)
	if whole:
		_result(dry)


func _teller() -> StageActor:
	for c in crew:
		if twist == TRUE or c.id == CREW[twist]:
			return c.n
	return null


func who(id: StringName) -> StageActor:
	for c in crew:
		if c.id == id:
			return c.n
	return null


## A piece a frame, in the dark.
func _steps() -> Array[Callable]:
	var out: Array[Callable] = [_lay_sea, _lay_him, _lay_gulls]
	if _loaded.is_empty():
		for id in MODELS:
			out.append(func() -> void: _loaded.append(load("res://assets/models/games/%s.glb" % id)))
		for s in SOUNDS:
			out.append(func() -> void: _loaded.append(load("res://assets/audio/scenes/%s.wav" % s)))
	return out


func _lay_sea() -> void:
	_sea = Node3D.new()
	_sea.name = "BoatTrip"
	(beach.get("root") as Node3D).add_child(_sea)
	_boat = _prop(&"bt_boat")
	_sail = _boat.find_child("Sail*", true, false) as Node3D
	_tiller = _boat.find_child("Tiller*", true, false) as Node3D
	_boat_there.visible = false


func _prop(id: StringName) -> Node3D:
	var n := GameProps.make(id)
	_sea.add_child(n)
	return n


func _lay_him() -> void:
	him = {"n": _prop(&"bt_bunyip"), "hump": _prop(&"bt_hump"), "p": Vector2(20, 200), "is": &"away", "t": 11.0, "to": Vector2.ZERO, "y": -7.0, "f": 0.0}
	him["jaw"] = (him.n as Node3D).find_child("Jaw*", true, false)
	(him.n as Node3D).visible = false
	(him.hump as Node3D).visible = false
	if bool(tale.call("flag", "boat_heart")):
		_his_hat()
	_coil = _prop(&"bt_hump")
	_coil.rotation.y = PI * 0.5
	_coil.scale = Vector3(1.0, 0.85, 1.7)
	_coil.visible = false


func _his_hat() -> void:
	var h := GameProps.make(&"bch_hat")
	(him.n as Node3D).add_child(h)
	GameProps.tint(h, Color(0.98, 0.72, 0.20))
	h.position = Vector3(0.30, 4.62, 0.05)
	h.rotation.z = -0.35
	h.scale = Vector3.ONE * 2.0


## Over whatever it is you are after: the one that leads, and the ones who wheel.
func _lay_gulls() -> void:
	if twist != APPLEJACK:
		return
	for i in 3:
		var g_: Node3D = GullScript.new()
		_sea.add_child(g_)
		g_.call("setup", func(_x: float, _z: float) -> float: return (beach.get("o") as Vector3).y + SEA, func(id: String, at: Vector3, db: float) -> void: tide.call("snd", id, at, db), 1.5)
		g_.call("start", w(START + Vector2(4 - 3 * i, 8), 7.0), 0.0)
		_gulls.append(g_)


# --- who comes -------------------------------------------------------------------------------------------------------

const SEATS: Array[Vector3] = [Vector3(-0.50, 0.36, -0.55), Vector3(0.50, 0.36, -0.05), Vector3(0.0, 0.36, 1.95)]
const HELM := Vector3(0.0, 0.36, -2.0)


func _board(id: StringName) -> void:
	var a := StageActor.spawn(_sea, id, Vector3.ZERO)
	a.only_one(false)
	a.clip(&"idle", 0.0)
	a.express([&"smug", &"grin", &"determined"][CREW.find(id)], 0.0)
	_dress(a, twist)
	crew.append({"id": id, "n": a, "seat": crew.size(), "wet": false, "ring": null, "p": Vector2.ZERO, "t": 0.0})


## As the one whose story it is remembers them.
func _dress(a: StageActor, kind_: int) -> void:
	var id: StringName = &""
	match [kind_, a.id]:
		[RARITY, &"applejack"], [PINKIE, &"applejack"]:
			id = &"bt_knit"
		[PINKIE, &"rarity"], [APPLEJACK, &"pinkiepie"]:
			id = &"bt_captain"
		[APPLEJACK, &"rarity"]:
			id = &"ap_boater"
	if id == &"" or a.body == null:
		return
	var h := Accessories.put_on(a.body, {"id": id, "model": "res://assets/models/games/%s.glb" % id, "bone": "Head", "at": Vector3(0.0, 1.9, -0.42), "rot": Vector3(8, 0, -9 if a.id == &"pinkiepie" else 0),
		"scale": 1.25 if id == &"ap_boater" else 0.95, "mane_reach": 0.26, "on_mane": 0.12}, &"BoatHat")
	if h != null:
		GameProps.dress(h)


func aboard() -> int:
	return crew.filter(func(c: Dictionary) -> bool: return not bool(c.wet)).size()


func _overboard() -> void:
	var dry := crew.filter(func(c: Dictionary) -> bool: return not bool(c.wet))
	if dry.is_empty():
		return
	var c: Dictionary = dry[_rng.randi() % dry.size()]
	c.wet = true
	c.t = 0.0
	var side := way(f + PI * 0.5) * (1.0 if _rng.randf() < 0.5 else -1.0)
	c.p = _in_field(p + side * 9.0 - way(f) * 5.0) if part == SAIL else p + side * 6.0 - Vector2(0, 14)
	var n: StageActor = c.n
	var from := n.position
	var ring := _prop(&"bt_ring")
	c.ring = ring
	ring.visible = false
	n.express(&"oh", 0.0)
	say(n, ["My mane!", "Wheee!", "Consarn it!"][CREW.find(c.id)], 2.0)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.position = from.lerp(to_sea(c.p, water(c.p.x, c.p.y) - 1.0), k) + Vector3(0, sin(PI * k) * 3.6, 0)
		n.rotation = Vector3(TAU * k, n.rotation.y, 0), 0.0, 1.0, 0.85)
	tw.tween_callback(func() -> void:
		n.rotation.x = 0.0
		c.t = 1.0
		if is_instance_valid(ring):
			ring.visible = true
		_splash(c.p, 14, 3.0))


func _swimmers(dt: float) -> void:
	for c in crew:
		if not bool(c.wet) or float(c.t) < 1.0 or c.has("out"):
			continue
		c.t = float(c.t) + dt
		var q: Vector2 = c.p
		if part == SURF:
			# It takes her along, a little ahead of you: another chance.
			var z := lip(q.x) - WIDE * 0.95
			q = Vector2(q.x, minf(q.y, z))
			q.x = move_toward(q.x, clampf(q.x, p.x - 9.0, p.x + 9.0), 3.0 * dt)
			c.p = q
		var h := water(q.x, q.y)
		var n: StageActor = c.n
		n.position = to_sea(q, h - 1.0 + 0.08 * sin(float(c.t) * 3.0))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(q.x - p.x, q.y - p.y), 0.1)
		if is_instance_valid(c.ring):
			(c.ring as Node3D).position = to_sea(q, h + 0.02)
		if part <= SURF and q.distance_to(p) < REACH + 0.6 and up < 2.0:
			c.wet = false
			if is_instance_valid(c.ring):
				(c.ring as Node).queue_free()
			c.ring = null
			_splash(q, 10, 2.4)
			_ding(1.3)
			n.express(&"wince", 0.0)
			say(n, ["I am SOAKED.", "Again! Again!", "Much obliged."][CREW.find(c.id)], 1.8)


# --- how it begins ----------------------------------------------------------------------------------------------------

func _ready_up() -> void:
	t = 0.0
	pt = 0.0
	p = START
	f = 0.0
	v = 5.0
	vy = 0.0
	up = 0.0
	steer = 0.0
	got = 0
	hits = 0
	tossed = 0
	sandwiches = HAMPER
	bait = Vector2.INF
	_spin = 0.0
	_knock = Vector2.ZERO
	_safe = 3.0
	_jolt = 0.0
	_new_t = 0.0
	_grab_t = 9.0
	_grab = 0.0
	_trunk_t = 9.0
	_wave_z = 1000.0
	_hump_i = 0
	_cam = Vector3.INF
	_see = 0.0
	_basis = Basis.IDENTITY
	_rng.seed = 77 + int(_val("boat_n", 0)) * 13
	y = water(p.x, p.y)
	_was_y = y
	_sea_shows()
	_keys = KeysScript.new()
	_keys.set("in_films", true)
	add_child(_keys)
	_show_keys()
	_wash = AudioStreamPlayer.new()
	_wash.stream = load("res://assets/audio/scenes/beach/surf.wav")
	_wash.volume_db = -14.0
	_wash.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_wash)
	_wash.finished.connect(_wash.play)
	_wash.play()
	_seat(0.016)
	_look(0.016)


func _show_keys() -> void:
	var rows := [[&"move_left", ""], [&"move_right", "steer"], [&"jump", "jump"]]
	if part == SAIL:
		rows.append([&"interact", "sandwich %d" % sandwiches])
	_keys.call("show_keys", rows)


## The shader's own words for it.
func _sea_shows() -> void:
	(beach.get("sea_mat") as ShaderMaterial).set_shader_parameter(&"swell", Vector2(amp(), t) if part != OFF else Vector2.ZERO)


# --- every frame -------------------------------------------------------------------------------------------------------

func _trip(delta: float) -> void:
	if over or not Cinematic.is_playing():
		return
	var dt := minf(delta, 0.05)
	t += dt
	pt += dt
	steer = lerpf(steer, Input.get_axis(&"move_left", &"move_right") if _see > 0.0 else 0.0, 1.0 - exp(-9.0 * dt))
	_safe = maxf(0.0, _safe - dt)
	_jolt = maxf(0.0, _jolt - dt * 1.5)
	_spin = move_toward(_spin, 0.0, dt * 5.0)
	_knock = _knock.lerp(Vector2.ZERO, 1.0 - exp(-2.4 * dt))
	_takes_the_wheel(dt)
	match part:
		SAIL:
			_sail_on(dt)
			_supply(dt)
			_he(dt)
			if pt > SECS:
				_it_comes()
		SEES:
			_far_off()
		SURF:
			_ride(dt)
		SAND:
			_run_up(dt)
	if not on:
		return
	if part != SAND:
		_height(dt)
	_drift(dt)
	_swimmers(dt)
	_fly(dt)
	_sea_shows()
	_seat(dt)
	_tell()
	_look(dt)


func _sail_on(dt: float) -> void:
	# Before the wind, and the waves do the rest: down the back of one she runs.
	var d := way(f)
	var slope := (water(p.x + d.x * 1.6, p.y + d.y * 1.6) - water(p.x - d.x * 1.6, p.y - d.y * 1.6)) / 3.2
	v = lerpf(v, clampf(CRUISE - slope * 17.0, SLOWEST, FASTEST), 1.0 - exp(-1.7 * dt))
	f = wrapf(f - steer * TURN * dt * (0.45 if up > 0.1 else 1.0) + _grab * _grab_way * 0.95 * dt, -PI, PI)
	p += (d * v + _knock) * dt
	# Nowhere to be lost: at the edge of it the sea turns her round.
	var mid := FIELD.get_center()
	if not FIELD.grow(-9.0).has_point(p):
		var home := atan2(mid.x - p.x, mid.y - p.y)
		f = rotate_toward(f, home, 1.25 * dt)
	p = _in_field(p)
	_rocks()


static func _in_field(q: Vector2) -> Vector2:
	return q.clamp(FIELD.position, FIELD.end)


## Up and down, and off the top of it.
func _height(dt: float) -> void:
	var h := water(p.x, p.y)
	if part == SURF:
		# (The face is hollow at its foot: on her two ends, or the sea stands in the boat.)
		h = maxf(h, (water(p.x, p.y - 2.6) + water(p.x, p.y + 2.6)) * 0.5) + 0.15
	if Input.is_action_just_pressed(&"jump") and up <= 0.05 and _see > 0.0 and part in [SAIL, SURF]:
		vy = maxf(0.0, (h - _was_y) / maxf(dt, 0.001) * 0.5) + HOP if part == SAIL else HOP
		y = h + 0.06
		snd("vegas/hop", _boat.global_position, -5.0)
		_splash(p - way(f) * 2.4, 6, 2.0)
	elif up <= 0.0 and part == SURF:
		vy = 0.0
		y = h
	elif up <= 0.0:
		vy = clampf((h - _was_y) / maxf(dt, 0.001), -6.0, 6.0)
	_was_y = h
	if part == SURF and up > 0.0:
		# (The wave goes on under her.)
		vy -= G * dt
		up += vy * dt
		y = h + up
	else:
		var by := y + vy * dt - 0.5 * G * dt * dt
		if by > h + 0.05:
			vy -= G * dt
			y = by
		else:
			y = h
	if y <= h + 0.05:
		if up > 0.25:
			_splash(p + way(f) * 2.0, 12, 2.8)
			snd("beach/splash", _boat.global_position, -9.0, 1.2)
			_jolt = maxf(_jolt, 0.25)
		y = h
	up = y - h


## Stone does not move. You do.
func _rocks() -> void:
	for i in ROCKS.size():
		var r := ROCKS[i]
		var d := p - Vector2(r.x, r.y)
		var round_ := r.z + HULL
		if d.length() > round_ or up > r.w - 1.2:
			continue
		var out := d.normalized() if d.length() > 0.01 else Vector2.RIGHT
		if part == SURF:
			out = Vector2(signf(d.x) if d.x != 0.0 else 1.0, 0.0)
		else:
			p = Vector2(r.x, r.y) + out * round_
			# She slides off along it, never to stand with her nose against it.
			f = rotate_toward(f, atan2(out.x, out.y), 0.5)
		_knock = out * (13.0 if part == SURF else 5.0)
		if _safe > 0.0:
			continue
		if i == BELL:
			tide.call("snd", "bell", _boat.global_position, 6.0)
		_hit("vegas/crash", 2)


func _hit(sound: String, lose: int) -> void:
	hits += 1
	_safe = 1.4
	_jolt = 0.9
	v *= 0.4
	snd(sound, _boat.global_position, 0.0)
	_splash(p, 14, 3.4)
	if twist == TRUE and part == SURF:
		return
	_lose(lose)
	if part == SURF and hits % 2 == 0:
		_overboard()


func _lose(n: int) -> void:
	for k in mini(n, got):
		got -= 1
		if _pile.is_empty() or _pile.size() <= got:
			continue
		var it: Node3D = _pile.pop_back()
		var from := it.global_position
		it.reparent(_sea)
		var to := w(p + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-7, 7)), SEA - 1.5)
		var tw := it.create_tween()
		tw.tween_method(func(k_: float) -> void:
			it.global_position = from.lerp(to, k_) + Vector3(0, sin(PI * k_) * 3.5, 0)
			it.rotation += Vector3(0.12, 0.05, 0.09), 0.0, 1.0, 1.0)
		tw.tween_callback(it.queue_free)


## Rarity's story: whatever anypony else says, this is how it was.
func _takes_the_wheel(dt: float) -> void:
	_grab = maxf(0.0, _grab - dt)
	if twist != RARITY or part not in [SAIL, SURF] or _see == 0.0:
		return
	var aj := who(&"applejack")
	if aj == null or crew.any(func(c: Dictionary) -> bool: return c.id == &"applejack" and bool(c.wet)):
		return
	_grab_t -= dt
	if _grab_t <= 0.0:
		_grab_t = HER_WHEEL + _rng.randf_range(-2.0, 2.0)
		_grab = 1.9
		# At the nearest stone there is.
		var best := INF
		for r in ROCKS:
			var d := Vector2(r.x, r.y) - p
			if d.length() < best and d.length() > 6.0:
				best = d.length()
				_grab_way = 1.0 if wrapf(atan2(d.x, d.y) - f, -PI, PI) > 0.0 else -1.0
		aj.express(&"laugh", 0.0)
		say(aj, ["Arr! To our doom!", "Thar she blows!", "Into the storm! Arr!", "No mutiny on MY ship!"][_rng.randi() % 4], 1.9)
		snd("vegas/swoop", _boat.global_position, -6.0, 0.8)


# --- what there is to fish out -----------------------------------------------------------------------------------------

## What is out there in whose story.
static func wants(kind_: int, n: int) -> StringName:
	return [&"tea", &"fish", &"chest", [&"tea", &"fish", &"chest"][posmod(n, 3)]][kind_]


## The day it was begun: what it pays is that day's, though the sun comes up at sea.
var _day_of := 0
var _made := 0
func _supply(dt: float) -> void:
	_new_t -= dt
	var one := twist == APPLEJACK
	var there := things.filter(func(r: Dictionary) -> bool: return r.what != &"trunk").size()
	if there < (1 if one else AT_ONCE) and _new_t <= 0.0 and pt < SECS - 4.0:
		_new_t = 1.2 if one else 0.45
		_add(wants(twist, _made), _place(38.0 if one else 20.0, 70.0 if one else 52.0))
		_made += 1
	if twist == PINKIE and who(&"rarity") != null and _see > 0.0:
		_trunk_t -= dt
		if _trunk_t <= 0.0:
			_trunk_t = _rng.randf_range(6.0, 8.5)
			_throw_trunk()


## Somewhere she can get to: in the field, off the stones, off the others, and more likely ahead than behind.
func _place(from: float, till: float) -> Vector2:
	var best := FIELD.get_center()
	var most := -INF
	for k in 14:
		var a := f + _rng.randf_range(-1.0, 1.0) * _rng.randf_range(0.2, PI)
		var q := p + way(a) * _rng.randf_range(from, till)
		var good := -absf(wrapf(a - f, -PI, PI)) * 2.0
		if not FIELD.grow(-8.0).has_point(q):
			continue
		if not clear(q, 4.0):
			continue
		for r in things:
			good -= maxf(0.0, 22.0 - (r.p as Vector2).distance_to(q))
		if good > most:
			most = good
			best = q
	return best if most > -INF else _in_field(p + (FIELD.get_center() - p).limit_length(from))


static func clear(q: Vector2, room: float) -> bool:
	for r in ROCKS:
		if q.distance_to(Vector2(r.x, r.y)) < r.z + room:
			return false
	return true


func _add(what: StringName, q: Vector2, from := Vector3.INF) -> Dictionary:
	var n: Node3D
	match what:
		&"tea":
			n = _prop(&"bt_tea")
			n.scale = Vector3.ONE * 1.7
		&"fish":
			n = Node3D.new()
			_sea.add_child(n)
			for k in 2:
				var b := GameProps.make(&"balloon")
				n.add_child(b)
				GameProps.tint(b, [Color("ff6fae"), Color("ffd35c"), Color("5cc8ff"), Color("b99cf0")][(_made + k * 2) % 4])
				b.position = Vector3(-0.42 + 0.84 * k, 0.75 + 0.25 * k, 0)
				b.scale = Vector3.ONE * 1.35
			var fish := GameProps.make(&"bt_fish")
			n.add_child(fish)
			fish.name = "Fish"
			fish.scale = Vector3.ONE * 1.5
		&"chest":
			n = _prop(&"bt_chest")
			n.scale = Vector3.ONE * 1.6
		_:
			n = _prop(&"bch_case")
			GameProps.tint(n, [Color("9a62dc"), Color("ff8fbf"), Color("63cfc0")][_rng.randi() % 3])
			n.scale = Vector3.ONE * 3.2
	n.rotation.y = _rng.randf() * TAU
	var r := {"what": what, "n": n, "p": q, "t": 0.0, "worth": 2 if what == &"chest" else 1, "from": from}
	things.append(r)
	return r


func _throw_trunk() -> void:
	var her := who(&"rarity")
	if her == null or crew.any(func(c: Dictionary) -> bool: return c.id == &"rarity" and bool(c.wet)):
		return
	var q := _in_field(p + way(f + _rng.randf_range(-0.15, 0.15)) * 17.0)
	if not clear(q, 3.0):
		return
	_add(&"trunk", q, _boat.position + Vector3(0, 2.4, 0))
	her.express(&"smug", 0.0)
	say(her, ["That one is SO last season.", "Needs more room for hats!", "Oh, not the green one, darling."][_rng.randi() % 3], 2.0)


func _drift(dt: float) -> void:
	for i in range(things.size() - 1, -1, -1):
		var r := things[i]
		if not is_instance_valid(r.n):
			things.remove_at(i)
			continue
		r.t = float(r.t) + dt
		var n: Node3D = r.n
		var q: Vector2 = r.p
		var h := water(q.x, q.y)
		var rise := smoothstep(0.0, 0.8, float(r.t))
		match r.what as StringName:
			&"fish":
				n.position = to_sea(q, float(tide.get("level")) + 4.1 + 0.25 * sin(t * 1.6 + q.x) + 9.0 * (1.0 - rise))
				(n.get_node(^"Fish") as Node3D).rotation.z = 0.22 * sin(t * 2.3 + q.y)
			&"trunk":
				var k := clampf(float(r.t) / 0.9, 0.0, 1.0)
				var on_it := to_sea(q, h - 0.55)
				n.position = on_it if k >= 1.0 or r.from == Vector3.INF else (r.from as Vector3).lerp(on_it, k) + Vector3(0, sin(PI * k) * 5.0, 0)
				n.rotation.z = 0.25 * sin(t * 1.3 + q.x)
			&"chest":
				var sinks := smoothstep(CHEST_SECS - 3.0, CHEST_SECS, float(r.t)) if twist == APPLEJACK else 0.0
				n.position = to_sea(q, h - 0.45 - 2.6 * maxf(1.0 - rise, sinks))
				n.rotation.z = 0.12 * sin(t * 1.7) + 0.5 * sinks
				if sinks >= 1.0:
					_away_with(i)
					_map_says()
					continue
			_:
				n.position = to_sea(q, h - 0.12 - 2.0 * (1.0 - rise))
				n.rotation.z = 0.10 * sin(t * 1.9 + q.x)
				n.rotation.x = 0.10 * sin(t * 1.4 + q.y)
		if part != SAIL and part != SURF:
			continue
		# (Behind it now: the wave has it.)
		if part == SURF and q.y > p.y + 6.0 or r.what == &"trunk" and float(r.t) > 24.0:
			_away_with(i)
			continue
		if q.distance_to(p) > REACH or float(r.t) < 0.5:
			continue
		match r.what as StringName:
			&"fish":
				# High enough: off the top of a wave, or in the air.
				if y > float(tide.get("level")) + 0.8 or part == SURF:
					_burst_fish(n)
					_gain(r)
					_away_with(i, true)
				elif not r.has("bumped"):
					r["bumped"] = true
					_keys.call("hot", &"jump", true)
			&"trunk":
				if up < 1.0 and _safe <= 0.0 and float(r.t) > 1.0:
					_hit("vegas/crash", 1)
					_away_with(i)
			_:
				if up < 1.6:
					_gain(r)
					_splash(q, 8, 2.2)
					_away_with(i, true)


func _away_with(i: int, taken := false) -> void:
	var r := things[i]
	things.remove_at(i)
	if not is_instance_valid(r.n):
		return
	if taken and r.what != &"fish":
		_stow(r.n)
	else:
		(r.n as Node).queue_free()


## Pinkie has the map. She has never held one before.
func _map_says() -> void:
	var pp := who(&"pinkiepie")
	if pp != null and twist == APPLEJACK:
		say(pp, ["Was it upside down?", "Oops. That's a coffee stain!", "X marks the... Y?"][_rng.randi() % 3], 2.2)


func _gain(r: Dictionary) -> void:
	got += int(r.worth)
	_ding(1.0 + 0.05 * (got % 9))
	if _made_since() and sandwiches < HAMPER:
		sandwiches += 1
		_show_keys()
	if r.what == &"fish" and _pile.size() < 12:
		var it := GameProps.make(&"bt_fish")
		_sea.add_child(it)
		it.position = _boat.position + Vector3(0, 3, 0)
		_stow(it)


var _since := 0
## Every sixth thing there is another sandwich in the hamper. Nopony knows who makes them.
func _made_since() -> bool:
	_since += 1
	return _since % 6 == 0


## On the boards, among everypony's hooves: you see what you have.
func _stow(n: Node3D) -> void:
	if _pile.size() >= 12:
		n.queue_free()
		return
	var k := _pile.size()
	_pile.append(n)
	var from := n.global_transform
	n.reparent(_boat)
	n.global_transform = from
	var a := n.position
	var to := Vector3([-0.72, 0.72, 0.0][k % 3], 0.40 + 0.42 * float(k / 6), [-1.35, 0.55][(k / 3) % 2] + 0.12 * (k % 3))
	var s0 := n.scale
	var s1 := Vector3.ONE * 0.52
	var tw := n.create_tween()
	tw.tween_method(func(k_: float) -> void:
		n.position = a.lerp(to, k_) + Vector3(0, sin(PI * k_) * 1.8, 0)
		n.scale = s0.lerp(s1, k_), 0.0, 1.0, 0.45)


func _burst_fish(n: Node3D) -> void:
	snd("vegas/pop", n.global_position, 2.0)
	for c: Color in [Color("ff6fae"), Color("ffd35c"), Color("7fd0f5"), Color("8bcf4f")]:
		burst(&"star", n.global_position - Vector3(0, 1.4, 0), c, 5, 2.2, 1.6, 1.0, 0.7)


func _ding(pitch: float) -> void:
	snd("vegas/ding", _boat.global_position, -3.0, pitch)


func _splash(q: Vector2, n: int, high: float) -> void:
	tide.call("_drops", w(q, water(q.x, q.y) + 0.2), n, high)


## The gulls: over the chest, and one between you and it.
func _fly(dt: float) -> void:
	if _gulls.is_empty():
		return
	var at := Vector2.INF
	for r in things:
		if r.what == &"chest":
			at = r.p
	for i in _gulls.size():
		var g_ := _gulls[i]
		if at == Vector2.INF or part != SAIL:
			g_.call("go", w(p + Vector2(4 - 4 * i, 14), 9.0), 9.0)
		elif i == 0 and at.distance_to(p) > 16.0:
			g_.call("go", w(p + (at - p).normalized() * 11.0, 3.6), 14.0)
		else:
			g_.call("wheel", w(at, 5.2 + i), 3.0 + i, 7.0)
		g_.call("step", dt)


# --- him ---------------------------------------------------------------------------------------------------------------

## Nopony in any of the stories ever says a word about it.
func _he(dt: float) -> void:
	var n: Node3D = him.n
	var hump: Node3D = him.hump
	him.t = float(him.t) - dt
	var q: Vector2 = him.p
	var show_hump := false
	var high := -7.0
	if _see > 0.0 and Input.is_action_just_pressed(&"interact"):
		_throw()
	match him.is as StringName:
		&"away":
			if twist != TRUE and bait != Vector2.INF:
				him.is = &"hunt"
				him.t = 9.0
			elif twist == TRUE:
				him.is = &"beside"
				him.p = p - way(f) * 26.0
			elif float(him.t) <= 0.0 and pt < SECS - 6.0:
				him.is = &"hunt"
				# From before you, off to a side: you see him coming.
				him.p = _in_field(p + way(f + _rng.randf_range(0.5, 1.1) * (1.0 if _rng.randf() < 0.5 else -1.0)) * 32.0)
				him.t = 9.0
				snd("beach/roar", w(him.p, SEA), -14.0, 1.6)
		&"hunt":
			var to := bait if bait != Vector2.INF else p + way(f) * v * RISES
			q = q.move_toward(to, HIS_PACE * dt)
			him.f = atan2(to.x - q.x, to.y - q.y) if to.distance_to(q) > 0.3 else him.f
			him.p = q
			show_hump = true
			if to.distance_to(q) < 1.2:
				him.is = &"eat" if bait != Vector2.INF else &"rise"
				him.t = 2.4 if bait != Vector2.INF else RISES
				if bait != Vector2.INF:
					_eats(q)
			elif float(him.t) <= -8.0:
				_rests()
		&"rise":
			# Where you will be if you do nothing. The sea goes white first.
			_spray -= dt
			if _spray <= 0.0:
				_spray = 0.07
				_splash(q + Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2)), 5, 1.8)
			if float(him.t) <= 0.0:
				him.is = &"up"
				him.t = 1.7
				_comes_up(q)
		&"up", &"eat":
			high = -0.6
			if float(him.t) < 0.4:
				high = -7.0
			if float(him.t) <= 0.0:
				_rests()
		&"beside":
			# The true one: he only ever wanted to come along.
			var to := bait if bait != Vector2.INF else p + way(f + 1.25) * 8.5 + way(f) * 3.0
			var step := maxf(HIS_PACE, v + 3.0) if to.distance_to(q) > 2.0 else v
			q = q.move_toward(to, step * dt)
			if not clear(q, 1.5):
				high = -7.0
			else:
				high = -1.2
			him.f = lerp_angle(him.f, f if bait == Vector2.INF else atan2(to.x - q.x, to.y - q.y), 1.0 - exp(-4.0 * dt))
			him.p = q
			show_hump = true
			if bait != Vector2.INF and to.distance_to(q) < 1.4:
				him.is = &"thanks"
				him.t = 2.2
				_eats(q)
		&"thanks":
			high = -0.4
			if float(him.t) <= 0.0:
				him.is = &"beside"
	him.y = lerpf(him.y, high, 1.0 - exp(-(9.0 if high > float(him.y) else 5.0) * dt))
	q = him.p
	var h := water(q.x, q.y)
	n.visible = float(him.y) > -6.2
	n.position = to_sea(q, h + float(him.y))
	var look := atan2(p.x - q.x, p.y - q.y) if him.is in [&"up", &"eat", &"thanks"] else float(him.f)
	n.rotation.y = lerp_angle(n.rotation.y, look, 1.0 - exp(-8.0 * dt))
	hump.visible = show_hump
	if show_hump:
		# Frills through the water, and nothing else of him.
		var back: Vector2 = q - way(him.f) * (3.4 if twist == TRUE else 0.0)
		hump.position = to_sea(back, water(back.x, back.y) - 1.25 + 0.25 * sin(t * 4.0))
		hump.rotation.y = him.f
	var jaw := him.jaw as Node3D
	if jaw != null:
		jaw.rotation.x = 0.30 * absf(sin(t * 9.0)) if him.is in [&"eat", &"thanks"] else (0.45 if him.is == &"up" else 0.06)


func _rests() -> void:
	him.is = &"away"
	him.t = _rng.randf_range(HIS_REST.x, HIS_REST.y)


func _throw() -> void:
	if sandwiches <= 0 or bait != Vector2.INF:
		return
	sandwiches -= 1
	_show_keys()
	var to := _in_field(p - way(f + (0.5 if steer > 0.0 else -0.5)) * 12.0)
	var from := _boat.position + Vector3(0, 2.0, 0)
	var n := _prop(&"bt_sandwich")
	n.scale = Vector3.ONE * 1.8
	_bait_n = n
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.position = from.lerp(to_sea(to, water(to.x, to.y)), k) + Vector3(0, sin(PI * k) * 3.0, 0)
		n.rotation.y = k * 9.0, 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void:
		_splash(to, 6, 1.6)
		bait = to
		# Nopony about to eat it: he will be. He can smell one from the bottom of the sea.
		if him.is == &"away" and twist != TRUE:
			him.is = &"hunt"
			him.p = _in_field(to + Vector2(_rng.randf_range(-20, 20), 24))
			him.t = 9.0)
	snd("vegas/swoop", _boat.global_position, -8.0, 1.5)


func _eats(q: Vector2) -> void:
	bait = Vector2.INF
	if is_instance_valid(_bait_n):
		_bait_n.queue_free()
	_bait_n = null
	snd("beach/gulp", w(q, SEA), 4.0, 0.8)
	_splash(q, 16, 3.0)
	burst(&"heart", w(q, SEA + 6.0), Color("ff8fbf"), 4, 1.4, 1.6, 1.3, 0.9)
	if q.distance_to(WHALE) < 9.0 and not bool(tale.call("flag", "boat_heart")):
		_heart(q)
	elif twist == TRUE:
		var r := _add(&"chest", _in_field(q + (p - q).limit_length(5.0)))
		r.t = 0.0


## In the whale is where he lives. What he had there he would rather you had; what he gets for it, he never takes off.
func _heart(q: Vector2) -> void:
	tale.call("set_flag", "boat_heart")
	_his_hat()
	var n := _prop(&"gem_heart")
	n.scale = Vector3.ONE * 3.2
	var from := to_sea(q, SEA + 3.6)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.position = from.lerp(_boat.position + Vector3(0, 2.4, 0), k) + Vector3(0, sin(PI * k) * 4.0, 0)
		n.rotation.y = k * 12.0, 0.0, 1.0, 1.4)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(func() -> void:
		n.queue_free()
		snd("gorge/cheer", _boat.global_position, -2.0)
		ranch.get("_economy").call("grant", 60)
		big("+60", 1.2))


## Up he comes. Anypony who is over him goes up as well.
func _comes_up(q: Vector2) -> void:
	_splash(q, 30, 5.0)
	snd("beach/splash", w(q, SEA), 4.0, 0.7)
	snd("beach/roar", w(q, SEA), -6.0, 1.4)
	_jolt = maxf(_jolt, 0.4)
	if q.distance_to(p) > TOSS or up > 1.1 or _safe > 0.0:
		return
	tossed += 1
	hits += 1
	_safe = 2.2
	_jolt = 1.0
	_spin = TAU * 1.0
	up = 0.1
	y += 0.1
	vy = 9.5
	v *= 0.5
	_lose(3)
	_overboard()
	var her := _teller()
	if her != null and not crew.any(func(c: Dictionary) -> bool: return c.n == her and bool(c.wet)):
		say(her, ["APPLEJACK!", "RARITY!", "PINKIE!", ""][twist], 1.8)


# --- the wave ----------------------------------------------------------------------------------------------------------

func _it_comes() -> void:
	part = SEES
	pt = 0.0
	for i in range(things.size() - 1, -1, -1):
		_away_with(i)
	(him.n as Node3D).visible = false
	(him.hump as Node3D).visible = false
	if is_instance_valid(_bait_n):
		_bait_n.queue_free()
	bait = Vector2.INF
	_keys.visible = false
	p = Vector2(clampf(p.x, -20.0, 20.0), FROM_Z)
	if absf(p.x - WHALE.x) < 11.0:
		p.x = WHALE.x + (12.0 if p.x >= WHALE.x else -12.0)
	f = PI
	up = 0.0
	_knock = Vector2.ZERO
	_spin = 0.0
	_was_y = water(p.x, p.y)
	y = _was_y
	_cam = Vector3.INF
	for c in crew:
		if not bool(c.wet):
			(c.n as StageActor).express(&"oh", 0.1)
		else:
			c.p = p + Vector2(_rng.randf_range(-7, 7), -18.0)
	snd("beach/roar", player.global_position, 4.0, 0.8)


const LOOKS_BACK := 3.0
## One picture of it: a wall as wide as the world, and you.
func _far_off() -> void:
	_wave_z = lerpf(FROM_Z + 60.0, FROM_Z + WIDE * 0.62, smoothstep(0.0, LOOKS_BACK, pt))
	p.y = FROM_Z
	v = 3.0
	_wall_shows()
	if pt >= LOOKS_BACK:
		part = SURF
		pt = 0.0
		v = PACE
		_dz = -WIDE * 0.62
		_cam = Vector3.INF
		_safe = 1.0
		_keys.visible = true
		_show_keys()
		_row = 0
		for c in crew:
			if not bool(c.wet):
				(c.n as StageActor).express([&"worried", &"laugh", &"determined"][CREW.find(c.id)], 0.2)
		snd("beach/ride", player.global_position, 2.0)


## Rows of them down the wave's way, round what stands in it: the good way in.
static func good_line(z: float) -> float:
	var best := 0.0
	var pts: Array[Vector2] = [Vector2(236, 13), Vector2(206, 13), Vector2(166, 14), Vector2(141, 2), Vector2(128, 10), Vector2(116, 14), Vector2(97, 14), Vector2(78, 4), Vector2(64, 4), Vector2(40, 14)]
	for i in pts.size() - 1:
		if z <= pts[i].x and z >= pts[i + 1].x:
			best = lerpf(pts[i].y, pts[i + 1].y, smoothstep(0.0, 1.0, (pts[i].x - z) / (pts[i].x - pts[i + 1].x)))
	return best


var _row := 0
## One at a time, as they come into sight.
func _on_the_way() -> void:
	var z := FROM_Z - 26.0 - 12.5 * _row
	if z < 62.0 or z < p.y - 75.0:
		return
	var r := _add(wants(twist, _row), Vector2(good_line(z) + (0.0 if _row % 3 else 5.0 * (1 if _row % 2 else -1)), z))
	r["worth"] = 1
	_row += 1


func _wall_shows() -> void:
	tide.set("wall_z", _wave_z)
	tide.set("wall_h", TALL)
	tide.set("wall_level", SEA)
	tide.set("wall_wide", WIDE - 3.6)


func _ride(dt: float) -> void:
	_wave_z -= PACE * dt
	# Down its face she runs from it, and it catches up with her again.
	_dz = lerpf(_dz, WIDE * (-0.52 + 0.10 * sin(pt * 0.9)) + (WIDE * 0.34 if _safe > 0.4 and hits > 0 else 0.0), 1.0 - exp(-1.6 * dt))
	p.x = clampf(p.x + (steer * 11.5 - _grab * _grab_way * 4.0 + _knock.x) * dt, -44.0, 44.0)
	p.y = lip(p.x) + _dz
	f = PI - steer * 0.6 + 0.15 * _grab * _grab_way
	v = PACE
	_wall_shows()
	_rocks()
	_on_the_way()
	_coils()
	_spray -= dt
	if _spray <= 0.0:
		_spray = 0.12
		_splash(p + Vector2(0, 2.6), 4, 2.6)
	if twist == TRUE:
		him.p = p + Vector2(0, 1.6)
		him.y = lerpf(him.y, -2.9, 1.0 - exp(-4.0 * dt))
		var n: Node3D = him.n
		n.visible = true
		n.position = to_sea(p + way(f) * -1.0, water(p.x, p.y) + float(him.y) + up)
		n.rotation.y = f
	if p.y <= ASHORE + 8.0:
		part = SAND
		pt = 0.0
		_coil.visible = false
		_cam = Vector3.INF
		snd("beach/splash", player.global_position, 5.0, 0.8)


## A coil of him goes over in front of you: round it, or over it.
func _coils() -> void:
	if twist == TRUE:
		return
	if _hump_i < HUMPS.size() and pt > HUMPS[_hump_i]:
		_hump_i += 1
		_coil.set_meta(&"at", Vector2(p.x + _rng.randf_range(-2.0, 2.0), p.y - PACE * 1.9))
		_coil.set_meta(&"t", pt)
		_coil.visible = true
		_splash(_coil.get_meta(&"at"), 18, 3.4)
	if not _coil.visible:
		return
	var q: Vector2 = _coil.get_meta(&"at")
	var k := clampf((pt - float(_coil.get_meta(&"t"))) / 0.7, 0.0, 1.0)
	_coil.position = to_sea(q, water(q.x, q.y) - 2.2 * (1.0 - k))
	if q.y > p.y + 5.0:
		_coil.visible = false
	elif absf(q.y - p.y) < 1.8 and absf(q.x - p.x) < 4.6 and up < 0.9 and _safe <= 0.0:
		_hit("vegas/crash", 2)


## Up the sand, and out of it everypony.
func _run_up(dt: float) -> void:
	var h := TALL * (1.0 - smoothstep(0.0, 1.1, pt))
	_wave_z = maxf(_wave_z - PACE * dt, ASHORE)
	tide.set("wall_h", h)
	tide.set("wall_z", _wave_z)
	var k := smoothstep(0.0, 1.3, pt)
	p = p.lerp(Vector2(clampf(p.x, 6.0, 15.0), 31.0), 1.0 - exp(-3.2 * dt))
	f = lerp_angle(f, PI + 0.7, 1.0 - exp(-2.0 * dt))
	var floor_ := maxf(float(beach.call("h", p.x, p.y)) + 0.5, float(tide.get("level")))
	y = lerpf(y, floor_, k)
	(him.n as Node3D).visible = twist == TRUE and pt < 2.2
	if pt > 0.7 and not _boat.has_meta(&"out"):
		_boat.set_meta(&"out", true)
		_jolt = 0.9
		snd("vegas/crash", _boat.global_position, 2.0)
		_all_out()
	if pt > 5.2:
		over = true


## In a heap, and very wet. And then what each of them has always said.
func _all_out() -> void:
	var her := _teller()
	for i in crew.size():
		var c := crew[i]
		var n: StageActor = c.n
		if is_instance_valid(c.ring):
			(c.ring as Node).queue_free()
			c.ring = null
		c["out"] = true
		var from := n.position
		var q := Vector2([4.0, 8.5, 12.0][i], [28.0, 26.0, 28.5][i])
		var to := to_sea(q, float(beach.call("h", q.x, q.y)) + 0.02)
		n.rotation = Vector3(0, PI + [0.5, 0.0, -0.5][i], 0)
		var turn := n.rotation.y
		var tw := n.create_tween()
		tw.tween_method(func(k: float) -> void:
			n.position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 2.6, 0)
			n.rotation = Vector3(TAU * k * (1 if i % 2 else -1), turn, 0), 0.0, 1.0, 0.8 + 0.12 * i)
		tw.tween_callback(func() -> void:
			n.rotation = Vector3(0, turn, 0)
			n.clip(&"sit", 0.1)
			n.express(&"laugh" if twist == TRUE else (&"angry" if n != her else &"smug"), 0.0)
			_splash(q, 8, 2.0))
	var tw2 := _sea.create_tween()
	tw2.tween_interval(1.9)
	tw2.tween_callback(func() -> void:
		if her != null and is_instance_valid(her):
			say(her, ["And the boat sank. Obviously.", "And then we all had cake!", "And that's the honest truth.", "So it was nopony's fault."][twist], 3.0))


# --- the picture --------------------------------------------------------------------------------------------------------

func _seat(dt: float) -> void:
	var d := way(f)
	var side := way(f + PI * 0.5)
	var fwd := Vector3(d.x, 0, d.y)
	var out := Vector3(side.x, 0, side.y)
	if up < 0.3 and part != SAND:
		fwd.y = (water(p.x + d.x * 1.8, p.y + d.y * 1.8) - water(p.x - d.x * 1.8, p.y - d.y * 1.8)) / 3.6
		out.y = (water(p.x + side.x, p.y + side.y) - water(p.x - side.x, p.y - side.y)) / 2.0
	elif part != SAND:
		fwd.y = clampf(vy * 0.05, -0.5, 0.5)
	var b := Basis(out.normalized(), fwd.cross(out).normalized(), fwd.normalized()).orthonormalized()
	# Over she leans.
	b = b * Basis(Vector3.BACK, 0.20 * steer + 0.25 * sin(t * 17.0) * _jolt) * Basis(Vector3.UP, _spin)
	if part == SAND:
		b = b * Basis(Vector3.BACK, 0.30 * smoothstep(0.6, 1.2, pt))
	_basis = _basis.slerp(b, 1.0 - exp(-10.0 * dt)).orthonormalized() if _spin <= 0.0 else b
	_boat.transform = Transform3D(_basis, to_sea(p, y))
	if _sail != null:
		_sail.rotation.y = 0.30 * steer + 0.10 * sin(t * 0.8) + 0.8 * _grab * _grab_way * 0.3
	if _tiller != null:
		_tiller.rotation.y = 0.45 * steer + (0.8 * sin(t * 13.0) if _grab > 0.0 else 0.0)
	_seat_t += dt
	# (A pony's face is to -z, the bow is to +z.)
	var about := Basis(Vector3.UP, PI)
	for c in crew:
		if bool(c.wet) or c.has("out"):
			continue
		var n: StageActor = c.n
		var at: Vector3 = SEATS[int(c.seat)]
		var yaw: float = [0.5, -0.5, 0.0][int(c.seat)]
		if _grab > 0.0 and c.id == &"applejack":
			at = Vector3(-0.62, 0.36, -1.5)
			yaw = 0.2
		var lift := absf(sin(_seat_t * 5.0 + float(c.seat))) * 0.10 * clampf(v / CRUISE, 0.0, 1.5) + clampf(up * 0.16, 0.0, 0.5)
		n.transform = _boat.transform * Transform3D(about * Basis(Vector3.UP, yaw), at + Vector3(0, lift, 0))
	var x := (_sea.global_transform * _boat.transform) * Transform3D(about * Basis(Vector3.BACK, -0.25 * steer), HELM + Vector3(0, clampf(up * 0.12, 0.0, 0.4), 0))
	player.global_position = x.origin
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	(player.get("visuals") as Node3D).global_basis = x.basis.orthonormalized()
	var dark := smoothstep(35.0, 88.0, t) if part == SAIL else (1.0 if part < SAND else 1.0 - smoothstep(0.5, 3.0, pt))
	beach.set("chill", dark)
	beach.set("night", dark * 0.42)


func _tell() -> void:
	if part == SAIL:
		var left := maxi(0, ceili(SECS - pt))
		top_line("%d      %d:%02d" % [got, left / 60, left % 60])
	elif part == SURF:
		top_line(str(got))
	else:
		top_line("")
	var jump := false
	if part == SAIL:
		jump = him.is == &"rise" or things.any(func(r: Dictionary) -> bool: return r.what == &"fish" and (r.p as Vector2).distance_to(p) < 9.0 and way(f).dot(((r.p as Vector2) - p).normalized()) > 0.6)
		_keys.call("hot", &"interact", him.is == &"hunt" and bait == Vector2.INF and sandwiches > 0 or twist == TRUE and sandwiches > 0 and bait == Vector2.INF and fmod(t, 9.0) < 2.0)
	elif part == SURF and _coil.visible:
		jump = p.y - (_coil.get_meta(&"at") as Vector2).y < 7.0
	_keys.call("hot", &"jump", jump and up <= 0.0)


func _look(dt: float) -> void:
	var e: Vector3
	var to: Vector3
	var quick := 5.0
	var wide := 62.0
	match part:
		SEES:
			# From before it, low: it fills the sky.
			e = to_sea(p + Vector2(-7.0, -21.0 + pt * 1.2), SEA + 1.9)
			to = to_sea(p + Vector2(1.0, 6.0), SEA + 1.2 + 2.6 * smoothstep(0.6, 2.4, pt))
			wide = 58.0
		SURF:
			var back := p + Vector2(-steer * 1.2, 10.5)
			e = to_sea(back, maxf(water(back.x, back.y) + 2.6, y + 4.6))
			to = to_sea(p + Vector2(steer * 1.5, -9.0), y - 1.2)
			quick = 9.0
			wide = 70.0
		SAND:
			e = to_sea(Vector2(7.5, 17.5), 1.1 + 1.9)
			to = to_sea(Vector2(lerpf(p.x, 8.5, 0.7), 30.0), 1.1 + 0.9)
			wide = 52.0
		_:
			var d := way(f)
			e = to_sea(p - d * 10.5, lerpf(SEA, y, 0.45) + 5.4)
			e.y = maxf(e.y, water(e.x, e.z) + 2.0)
			to = to_sea(p + d * 7.0, lerpf(SEA, y, 0.5) + 1.5)
			wide = 60.0 + 0.8 * v
			quick = 3.6
	_fov = lerpf(_fov, wide, 1.0 - exp(-3.0 * dt)) if _cam != Vector3.INF else wide
	var shake := _jolt * _jolt * 0.35 + (0.05 if part == SURF else 0.0)
	if _cam == Vector3.INF:
		_cam = e
		_look_at = to
	_cam = _cam.lerp(e, 1.0 - exp(-quick * dt))
	_look_at = _look_at.lerp(to, 1.0 - exp(-(quick + 3.0) * dt))
	var j := Vector3(sin(t * 41.0), sin(t * 47.0 + 1.0), 0) * shake
	_eye.global_position = beach.call("place", _cam + j)
	_aim.global_position = beach.call("place", _look_at + j * 0.6)
	if _see <= 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and Cinematic.is_playing():
		cam.global_position = _eye.global_position
		cam.look_at(_aim.global_position)
		cam.fov = _fov


# --- after --------------------------------------------------------------------------------------------------------------

func _put_away() -> void:
	part = OFF
	for n: Variant in [_sea, _keys, _wash]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_sea = null
	_boat = null
	_sail = null
	_tiller = null
	_keys = null
	_wash = null
	_coil = null
	_bait_n = null
	him = {}
	crew.clear()
	things.clear()
	_pile.clear()
	_gulls.clear()
	bait = Vector2.INF
	_see = 0.0
	_made = 0
	_since = 0
	top_line("")
	_sea_shows()
	beach.set("chill", 0.0)
	beach.set("night", 0.0)
	tide.set("wall_h", 0.0)
	tide.set("wall_z", 1000.0)
	tide.set("wall_level", -0.45)
	tide.set("wall_wide", 0.0)
	tide.set("gentle", false)
	tide.call("let_run")
	var vis := player.get("visuals") as Node3D
	vis.position = Vector3.ZERO
	vis.rotation = Vector3(0, vis.rotation.y, 0)
	player.call("reset_tick_blend")


func _result(dry: int) -> void:
	var best := int(_val("boat_best", 0))
	var words := "%d ashore" % got
	if got > best:
		tale.call("set_v", "boat_best", got)
		words += "  Your best!"
	elif best > 0:
		words += "  Best %d" % best
	var bits := DayPay.take(_val, Callable(tale, "set_v"), "boat", _day_of, worth(got, dry, true), worth(got, dry, false))
	if bits > 0:
		ranch.get("_economy").call("grant", bits)
		words += "  +%d bits" % bits
	snd("gorge/cheer" if got > best else "vegas/lose" if got == 0 else "vegas/win", player.global_position, -2.0)
	ranch.call("_toast", words)
