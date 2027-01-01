extends Node3D
## TANKS FOR THE MEMORIES: the snowball.
##
## The show's season 5 (mlp.fandom.com, "Tanks for the Memories" and its gallery, and Cloudsdale's, looked at 2026-12-30): Rainbow
## Dash's tortoise is about to sleep the winter through, so there is to be no winter. She breaks into the weather factory; the
## machine swallows the lot, her too, swells, and lets go of one snowball as wide as a street (398, 399: she and Tank stick
## out of the top of it, coming down). It stands up over Ponyville like a bomb's cloud (400), and all is white (401). She
## sits down in the snow and says goodnight to him.
##
## Here she kicks the snow press. It takes a breath. Then you are on top of what came out, and what it rolls over it keeps.
##   ROLL   lean where you want it to go. It grows on snow, and by whatever sticks to it. What is still too big for it, it
##          bounces off, and loses a piece. Scraps, then loose clouds, then the ones who work here, then the pillars.
##   STORM  black clouds in the thunder yard: they take a bite out of it, till it is bigger than they are.
##   DOWN   the sun goes, the floor sags, and through it goes, whatever size it is by then.
## There is no losing. A small one goes "pof".
## Once, the evening after the vat has been yours; after that whenever the day's work is done: kick the press.
## AFTER  It lies in the west field for a day with a piece of the city sticking out of it, and he sleeps against it. If the
##        yellow drum was in it, that side of it is melting.
## If you sent Dash, nopony works here any more: Tank is at the press on his own, and he has not slept. You kick it.
##
## In the story: flag cloud_ball_done; vars cloud_ball_day, cloud_ball_size (dm), cloud_ball_best (dm), cloud_ball_drum,
## cloud_ball_paid, cloud_ball_paid_had. world/cloud_shift.gd owns it.

const SmashPose := preload("res://encounters/smash_pose.gd")
const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const ReaderScript := preload("res://systems/reader.gd")
const DayPay := preload("res://systems/day_pay.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

const SECS := 75.0
const START_R := 0.75
const LAST_WORD := 14.0
const TOP := 7.0
const KICK := Vector3(-27.6, 8.0, 12.2)
## What is floor for it: x, z, how far out its middle may be.
const FLOORS: Array[Vector3] = [Vector3(0, 8, 17.6), Vector3(-29, 8, 12.4), Vector3(34, 8, 17.2), Vector3(0, -26, 17.6)]
## What never moves: the press it came out of, and the posts of the back gate. x, z, how far round.
const BLOCKS: Array[Vector3] = [Vector3(-33.6, 6.0, 1.3), Vector3(-33.6, 8.0, 1.3), Vector3(-33.6, 10.0, 1.3), Vector3(17.0, -19.6, 0.9), Vector3(17.0, -32.4, 0.9)]
## What it takes: how big it must be (its radius), what it adds (m3, near enough), how wide it is.
const NEEDS := {"scrap": [0.5, 0.12, 0.45], "loose": [1.05, 0.62, 1.2], "pony": [1.3, 0.8, 0.6], "flag": [1.4, 0.6, 0.3], "gag": [1.6, 1.4, 0.9], "drum": [1.9, 2.4, 1.2],
	"board": [1.9, 2.2, 1.9], "pillar": [2.1, 3.0, 0.95], "storm": [2.4, 3.2, 1.5], "arch": [2.9, 7.0, 3.6], "winch": [3.1, 6.0, 2.6], "room": [3.75, 30.0, 6.6]}
const OOPS := ["Not again!", "I just clocked in!", "HR will hear of this!"]
## One thing a day that has no business being up here.
const GAGS := [[&"apple_cart", "Whose cart is THAT?!"], [&"vp_mailbox", "That's mail fraud!"], [&"tw_tub", "Somepony was IN that!"], [&"party_cannon", "Pinkie. Obviously."], [&"sw_tuba", "Leave it in. Please."]]

enum { OFF, FILM, ROLL, OVER }

var shift: Node3D
var city: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var r := START_R
## Its volume over 4/3 pi: r cubed.
var bulk := 0.0
var vel := Vector3.ZERO
var at := Vector3.ZERO
var left := SECS
var took := 0
## For the probe: {kind, p, n, on (stuck), mm...}
var things: Array[Dictionary] = []
var pet: Node3D
var _first := false
var _ball: Node3D
var _skin: Node3D
var _riders: Array[Dictionary] = []
var _cam: Camera3D
var _was: Camera3D
var _face := 0.0
var _bump := 0.0
var _chain := 0
var _chain_t := 0.0
var _hey := 0.0
var _hey_k := 0
var _warned := false
var _squash := 0.0
var _squash_v := 0.0
var _shake := 0.0
var _drum := false
var _loop: AudioStreamPlayer
var _relic: Node3D
var _relic_for := -1


func setup(shift_: Node3D) -> void:
	name = "CloudBall"
	shift = shift_
	city = shift.get("city")
	ranch = shift.get("ranch")
	player = shift.get("player")


func _p(v: Vector3) -> Vector3:
	return city.call("at", v)


func _flag(id: String) -> bool:
	return bool(shift.call("flag", id))


func done() -> bool:
	return _flag("cloud_ball_done")


## Is it today's work? The vat has been seen to at least once, and somepony is there to do the kicking.
func wants() -> bool:
	return not done() and (int(shift.call("val", "cloud_poured", 0)) > 0 or _flag("cloud_tipped") or _flag("heist_end"))


static func worth(size_dm: int, first: bool) -> int:
	var full := size_dm
	return full if first else ceili(full / 5.0)


## A thing of this kind: would it stick now?
static func sticks(kind: String, radius: float) -> bool:
	return radius >= float(NEEDS[kind][0])


## The middle of it, kept on the floor: back on to the nearest of them.
static func keep_on(p: Vector2) -> Vector2:
	var best := INF
	var to := p
	for f in FLOORS:
		var m := Vector2(f.x, f.y)
		var d := p.distance_to(m)
		if d <= f.z:
			return p
		if d - f.z < best:
			best = d - f.z
			to = m + (p - m) / d * f.z
	return to


# --- E ----------------------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if state != OFF or not done() or from.distance_to(_p(KICK)) > 3.6:
		return ""
	return "kick the press"


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_begin(false)
	return true


func first() -> void:
	_begin(true)


# --- laid out ---------------------------------------------------------------------------------------------

## Every file it will want: asked for with the city, or before the morning after, and held.
var _held: Array[Resource] = []
func _read(paths: Array[String]) -> void:
	for p in paths:
		ReaderScript.ask(p)
	for p in paths:
		while ReaderScript.status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await HeldStill.frame(self)
		_held.append(ReaderScript.take(p))


func files() -> void:
	if not _held.is_empty():
		return
	var out: Array[String] = [GameProps.DIR + "tank_pet.glb", "res://assets/audio/scenes/cloud/push_loop.wav"]
	for id: String in ["cl_ball", "cl_small", "cl_flake", "cl_shoe", "cl_tick", "cl_loose_a", "cl_loose_b"]:
		out.append(GameProps.CLOUD_DIR + id + ".glb")
	for id: String in ["under", "thunder", "thunder_big", "poof", "bounce", "land", "gust", "buck", "stamp", "perfect"]:
		out.append("res://assets/audio/scenes/cloud/%s.wav" % id)
	for g: Array in GAGS:
		out.append(GameProps.DIR + String(g[0]) + ".glb")
	_read(out)


func _begin(first_: bool) -> void:
	_first = first_
	state = FILM
	shift.set("_busy", true)
	shift.set("mode", "ball")
	var feel: Node3D = city.get("feel")
	feel.set("held", true)
	(shift.get("stations") as Node3D).call("shut")
	city.set("hour", 0.10)
	_ball = Node3D.new()
	add_child(_ball)
	_skin = GameProps.make_cloud(&"cl_ball")
	_ball.add_child(_skin)
	for mi: MeshInstance3D in _skin.find_children("*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter(&"load", Color(0.70, 0.88, 1.0, 0.62))
	_ball.visible = false
	r = START_R
	bulk = r * r * r
	vel = Vector3.ZERO
	at = Vector3(-24.6, 8.0, 12.6)
	left = SECS
	took = 0
	_drum = false
	_said.clear()
	_warned = false
	_chain = 0
	_hey = 5.0
	_hey_k = 0
	_face = -PI * 0.5
	_riders.clear()
	if _first:
		await _scatter()
		if not _here():
			return
		await _kick()
	else:
		ranch.call("_place_player", _p(KICK), 0.6)
		player.call("play_once", &"buck")
		shift.call("snd", "buck", _p(KICK), 0.0)
		await _scatter()
		await shift.call("secs", 0.1)
		if not _here():
			return
		_out_it_comes()
		await shift.call("secs", 0.45)
	if not _here():
		return
	_roll()


func _here() -> bool:
	return is_inside_tree() and state != OFF and bool(city.get("inside"))


func _add(kind: String, n: Node3D, p: Vector3, extra := {}) -> void:
	var t := {"kind": kind, "n": n, "p": p, "on": false, "wide": NEEDS[kind][2]}
	t.merge(extra, true)
	things.append(t)


func _scatter() -> void:
	things.clear()
	var root: Node3D = city.get("_root")
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + int(shift.get("_day"))
	var put := func(kind: String, id: StringName, p: Vector3, s: float, up := 0.0, cloud := true) -> void:
		var n := GameProps.make_cloud(id) if cloud else GameProps.make(id)
		root.add_child(n)
		n.position = p + Vector3(0, up, 0)
		n.rotation.y = rng.randf() * TAU
		n.scale = Vector3.ONE * s
		_add(kind, n, p, {"mine": true, "up": p.y + up})
	# Scraps: thick round the press, a trail of them out to the square, some in every yard.
	var small: Array = [[&"cl_small", 1.0, 0.2], [&"cl_flake", 1.2, 0.45], [&"cl_shoe", 2.2, 0.0], [&"cl_small", 1.3, 0.25], [&"cl_tick", 1.0, 0.3]]
	for i in 34:
		var p := Vector3.ZERO
		if i < 11:
			p = Vector3(-27.5 + rng.randf_range(0.0, 8.0), 8, 8 + rng.randf_range(-7.0, 7.0))
		elif i < 17:
			p = Vector3(-19.0 + (i - 11) * 2.0, 8, 8 + rng.randf_range(-1.6, 1.6))
		else:
			var f := FLOORS[[0, 0, 3, 2][i % 4]]
			var a := rng.randf() * TAU
			var d := rng.randf_range(3.5, f.z - 4.0)
			p = Vector3(f.x + sin(a) * d, 8, f.y + cos(a) * d)
		var row: Array = small[i % small.size()]
		put.call("scrap", row[0], p, row[1], row[2])
		if i % 4 == 3:
			await HeldStill.frame(self)
	for i in 10:
		var f := FLOORS[[0, 3, 0, 2, 0][i % 5]]
		var a := i * 2.4 + rng.randf()
		var d := rng.randf_range(5.0, f.z - 4.5)
		put.call("loose", &"cl_loose_a" if i % 2 else &"cl_loose_b", Vector3(f.x + sin(a) * d, 8, f.y + cos(a) * d), rng.randf_range(0.75, 1.0), 0.7)
		if i % 4 == 3:
			await HeldStill.frame(self)
	for i in 3:
		var a := i * TAU / 3.0 + rng.randf()
		put.call("storm", &"cl_loose_b", Vector3(35 + sin(a) * 8.0, 8, 8 + cos(a) * 8.0), 1.25, 1.0)
		for mi: MeshInstance3D in (things[-1].n as Node3D).find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter(&"load", Color(0.40, 0.36, 0.62, 0.95))
		things[-1]["a"] = a
	var gag: Array = GAGS[int(shift.get("_day")) % GAGS.size()]
	put.call("gag", gag[0], Vector3(6.0, 8, 15.0), 1.0, 0.0, false)
	things[-1]["says"] = gag[1]
	await HeldStill.frame(self)
	# The city's own. What is drawn as many goes from its place while a copy of it goes round on the ball.
	for f: Dictionary in shift.get("_folk"):
		if not bool(f.works):
			var a: StageActor = f.a
			_add("pony", a, a.global_position - (city.get("o") as Vector3), {"actor": true, "xf": a.global_transform})
	var board: Node3D = shift.get("_board")
	_add("board", board, board.position, {"copy": &"cl_board"})
	var City_ := city.get_script() as GDScript
	_many(&"cl_pillar", "pillar", 8)
	_many(&"cl_arch", "arch", 4)
	for t in things:
		if t.kind == "arch":
			# It goes between the legs till it is too wide for that.
			var side := (t.xf as Transform3D).basis.x.normalized() * 4.2
			t["legs"] = [(t.p as Vector3) + side, (t.p as Vector3) - side]
	for a: float in [42.0, -42.0]:
		var at_: Vector3 = City_.call("round_at", city.get("PLAZA"), a, 15.6, -0.1)
		for n: Node3D in root.find_children("*", "Node3D", false, false):
			if n.position.distance_to(at_) < 0.05:
				_add("flag", n, at_, {"copy": &"cl_flag"})
	_add("winch", city.get("winch"), city.get("HATCH"), {"copy": &"cl_winch"})
	for n: Node3D in root.find_children("*", "Node3D", false, false):
		if n.position.distance_to((city.get("ROOM") as Vector3) + Vector3(0, -0.1, 0)) < 0.05:
			_add("room", n, city.get("ROOM"), {"copy": &"cl_room"})
			break
	if _first and not _flag("cloud_tipped"):
		shift.call("fill_vat")
		shift.set("vat_off", shift.get("OUT"))
		shift.call("set_vat", 0.08)
		_add("drum", shift.get("vat"), (city.get("HATCH") as Vector3) + (shift.get("OUT") as Vector3), {"copy": &"cl_vat"})


## The first `n` of what the city drew as many of (cloudsdale.gd _pillars, _arches: the square's own come first).
func _many(id: StringName, kind: String, n: int) -> void:
	var src := GameProps.make_cloud(id)
	var mesh := (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	src.free()
	for mmi: MultiMeshInstance3D in (city.get("_root") as Node3D).find_children("*", "MultiMeshInstance3D", false, false):
		if mmi.multimesh.mesh != mesh or mmi.multimesh.instance_count < n or mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		for i in n:
			var xf: Transform3D = _xf_of(id, i)
			_add(kind, null, xf.origin, {"copy": id, "mm": mmi.multimesh, "i": i, "xf": xf})
		return


## Where the city put it: asked of the same sums, for with no picture the engine keeps no places.
func _xf_of(id: StringName, i: int) -> Transform3D:
	var City := city.get_script() as GDScript
	if id == &"cl_pillar":
		var a: float = [28.0, -28.0, 62.0, -62.0, 118.0, -118.0, 152.0, -152.0][i]
		return City.call("xf", City.call("round_at", city.get("PLAZA"), a, 14.6, -0.1), deg_to_rad(a))
	var row: Array = [[city.get("PLAZA"), 0.0, 16.8], [city.get("PLAZA"), 90.0, 16.8], [city.get("PLAZA"), -90.0, 16.8], [city.get("BAY"), 0.0, 16.9]][i]
	return City.call("xf", City.call("round_at", row[0], row[1], row[2], -0.25), deg_to_rad(row[1]))


# --- how it begins ----------------------------------------------------------------------------------------------

func _stand_pet(p: Vector3, yaw: float) -> void:
	if not is_instance_valid(pet):
		pet = GameProps.make(&"tank_pet")
		add_child(pet)
	pet.visible = true
	pet.global_position = p
	pet.rotation = Vector3(0, yaw, 0)
	pet.scale = Vector3.ONE * 1.15
	lids(0.35)


## 0 wide awake, 1 asleep.
func lids(k: float) -> void:
	if is_instance_valid(pet):
		(pet.find_child("Lids", true, false) as Node3D).rotation.x = lerpf(-1.25, 0.0, k)


func _kick() -> void:
	var guide: StageActor = shift.get("guide")
	if guide == null:
		await _kick_alone()
		return
	var press := _p(Vector3(-33.6, 8, 8))
	var g := _p(Vector3(-27.4, 8.05, 9.6))
	var t := _p(Vector3(-26.2, 8.0, 10.9))
	guide.flight.land(0.01, false)
	guide.global_position = g
	guide.face(t)
	guide.clip(&"idle")
	_stand_pet(t, 0.72)
	ranch.call("_place_player", _p(Vector3(-22.6, 8.1, 13.4)), 0.9)
	await shift.call("film", [
		{"from": t + Vector3(2.1, 0.95, 2.4), "to": t + Vector3(1.8, 0.8, 2.05), "look": t + Vector3(-0.35, 0.72, 0), "time": 3.4, "fov": 44.0, "dof": "look", "call": func() -> void:
			var tw := Cinematic.cue(self)
			tw.tween_method(lids, 0.35, 0.95, 1.5)
			tw.tween_method(lids, 0.95, 0.3, 0.25)
			tw.tween_method(lids, 0.3, 0.9, 1.2)
			shift.call("say", guide, "tank1", "Tank sleeps when it snows.")},
		shift.call("face_shot", guide, 0.4, 2.0, 3.0, func() -> void:
			guide.express(&"determined", 0.1)
			shift.call("say", guide, "tank2", "So it is never going to snow.")),
		{"from": press + Vector3(11.0, 2.6, 8.0), "to": press + Vector3(10.0, 2.4, 7.2), "look": press + Vector3(1.4, 3.0, 0), "time": 4.4, "fov": 56.0, "setup": func() -> Dictionary:
			guide.global_position = press + Vector3(2.7, 0.05, 0.6)
			guide.rotation.y = -PI * 0.5
			return {}, "call": func() -> void:
			SmashPose.once(guide, &"buck")
			shift.call("after", 0.25, func() -> void:
				shift.call("snd", "buck", press, 4.0, 20.0)
				Cinematic.shared(get_tree()).kick(0.3))
			shift.call("after", 0.9, func() -> void:
				# It breathes in: every scrap there is, and then her.
				shift.call("snd", "gust", press, 6.0, 30.0)
				guide.clip(&"startle")
				guide.express(&"oh", 0.05)
				for k in 26:
					var a := randf() * TAU
					var from := press + Vector3(2.0 + randf() * 8.0, 0.5 + randf() * 5.0, sin(a) * 8.0)
					(city.get("feel") as Node3D).call("bit", from, (press + Vector3(0, 3.8, 0) - from) * 0.9, 0.6, 1.1))
			shift.call("after", 1.9, func() -> void:
				var from := guide.global_position
				Cinematic.cue(self).tween_method(func(k: float) -> void:
					guide.global_position = from.lerp(press + Vector3(0.4, 3.4, 0), k * k)
					guide.scale = Vector3.ONE * (1.0 - 0.75 * k), 0.0, 1.0, 0.5))
			shift.call("after", 2.9, func() -> void:
				guide.scale = Vector3.ONE
				_out_it_comes())},
	])
	guide.scale = Vector3.ONE


## Dash was sent: nopony works here now. He is at the press on his own, he will not sleep, and he looks at you.
func _kick_alone() -> void:
	var press := _p(Vector3(-33.6, 8, 8))
	var t := _p(Vector3(-28.6, 8.0, 10.2))
	_stand_pet(t, 1.0)
	ranch.call("_place_player", _p(Vector3(-30.4, 8.1, 8.4)), PI * 0.5)
	await shift.call("film", [
		{"from": press + Vector3(13.0, 3.0, 9.5), "to": press + Vector3(11.6, 2.6, 8.4), "look": press + Vector3(2.4, 1.8, 0.6), "time": 3.0, "fov": 52.0},
		{"from": t + Vector3(1.5, 0.75, 1.3), "to": t + Vector3(1.25, 0.65, 1.05), "look": t + Vector3(0, 0.42, 0), "time": 4.2, "fov": 40.0, "dof": "look", "call": func() -> void:
			var tw := Cinematic.cue(self)
			tw.tween_method(lids, 0.2, 0.9, 1.5)
			tw.tween_method(lids, 0.9, 0.1, 0.25)
			tw.tween_property(pet, "rotation:y", 1.0 - PI * 0.6, 0.9)
			tw.tween_property(pet, "rotation:y", 1.0, 0.7)},
		{"from": press + Vector3(11.0, 2.6, 8.0), "to": press + Vector3(10.0, 2.4, 7.2), "look": press + Vector3(1.4, 3.0, 0), "time": 2.6, "fov": 56.0, "call": func() -> void:
			player.call("play_once", &"buck")
			shift.call("after", 0.25, func() -> void:
				shift.call("snd", "buck", press, 4.0, 20.0)
				Cinematic.shared(get_tree()).kick(0.3))
			shift.call("after", 0.8, func() -> void: shift.call("snd", "gust", press, 6.0, 30.0))
			shift.call("after", 1.5, _out_it_comes)},
	])


## Out of the ring with a cough, over your head, and down in front of you.
func _out_it_comes() -> void:
	if _ball.visible:
		return
	_ball.visible = true
	_dress_size()
	var from := _p(Vector3(-32.0, 11.6, 8.0))
	var to := _p(at) + Vector3(0, r, 0)
	shift.call("snd", "thunder", from, 0.0, 30.0, 1.4)
	(city.get("feel") as Node3D).call("puffs", from, 18, 5.0)
	var tw := Cinematic.cue(self)
	tw.tween_method(func(k: float) -> void:
		_ball.global_position = from.lerp(to, k) + Vector3(0, 2.6 * sin(PI * k), 0)
		_ball.rotation.z = -k * 6.0, 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		_squash_v = 5.0
		shift.call("snd", "land", to, 4.0, 20.0, 0.7))


# --- rolling ----------------------------------------------------------------------------------------------------------

func _roll() -> void:
	state = ROLL
	_ball.visible = true
	_ball.global_position = _p(at) + Vector3(0, r, 0)
	_ball.rotation = Vector3.ZERO
	_dress_size()
	var guide: StageActor = shift.get("guide")
	if _first and guide != null:
		guide.clip(&"idle")
		_ride_in(guide, Vector3(0.75, 0.55, -0.35), true)
	player.set_physics_process(false)
	_was = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 62.0
	_cam.far = 2000.0
	(ranch.get("_rig") as Object).call("reset_look", -PI * 0.5)
	_lens(1.0)
	_cam.current = true
	_loop = AudioStreamPlayer.new()
	var s := load("res://assets/audio/scenes/cloud/push_loop.wav") as AudioStream
	if s is AudioStreamWAV:
		s = s.duplicate()
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int(s.get_length() * (s as AudioStreamWAV).mix_rate)
	_loop.stream = s
	_loop.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_loop.volume_db = -30.0
	add_child(_loop)
	_loop.play()
	shift.call("_hint", "Roll it over everything")


## Somepony in it: what is out is the end she sits on. She goes round with it.
func _ride_in(a: StageActor, dir: Vector3, head_in: bool) -> void:
	var d := dir.normalized()
	var ahead := -d if head_in else d
	var up := ahead.cross(Vector3.RIGHT if absf(ahead.x) < 0.8 else Vector3.FORWARD).normalized()
	a.flight.land(0.01, false)
	_riders.append({"a": a, "dir": d, "b": Basis.looking_at(ahead, up), "deep": 0.55 if head_in else 0.75, "in": head_in})


func _lens(k: float) -> void:
	var rig := ranch.get("_rig") as Node3D
	var yaw := rig.global_rotation.y
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var mid := _p(at) + Vector3(0, r * 1.2, 0)
	var to := mid + back * (4.6 + r * 2.7) + Vector3(0, 2.6 + r * 1.9, 0)
	_cam.global_position = to if k >= 1.0 else _cam.global_position.lerp(to, k)
	_cam.look_at(mid + Vector3(0, r * 0.35, 0) - back * (1.0 + r * 0.6))
	_cam.h_offset = randf_range(-0.16, 0.16) * _shake
	_cam.v_offset = randf_range(-0.16, 0.16) * _shake


func _dress_size() -> void:
	_skin.scale = Vector3.ONE * r
	for t in things:
		if t.on and is_instance_valid(t.get("stuck")):
			var n: Node3D = t.stuck
			n.position = (t.dir as Vector3) * (r - float(t.deep))
			# Rolled right under.
			n.visible = r < float(t.at_r) * 2.3


func _process(delta: float) -> void:
	if state != ROLL:
		return
	if not _here():
		leave()
		return
	if Cinematic.is_playing():
		return
	var d := minf(delta, 0.05)
	left -= d
	_steer(d)
	_touch(d)
	_ride(d)
	_talk(d)
	_shake = move_toward(_shake, 0.0, d * 2.0)
	_lens(1.0 - exp(-8.0 * d))
	city.set("hour", 0.10 + 0.72 * (1.0 - left / SECS))
	_say_size(size_text())
	if left <= 0.0:
		_through(false)


var _paper: CanvasLayer
var _line: Label
func _say_size(text: String) -> void:
	if text == "" or _paper == null:
		if _paper != null:
			_paper.queue_free()
			_paper = null
		if text == "":
			return
		_paper = CanvasLayer.new()
		_paper.layer = 6
		add_child(_paper)
		_line = Label.new()
		_line.add_theme_font_override(&"font", MenuStyleScript.title_font())
		_line.add_theme_font_size_override(&"font_size", 50)
		_line.add_theme_color_override(&"font_outline_color", Color(0.20, 0.16, 0.26))
		_line.add_theme_constant_override(&"outline_size", 12)
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.anchor_right = 1.0
		_line.anchor_top = 0.085
		_paper.add_child(_line)
	_line.text = text


func size_text() -> String:
	return "%.1f m" % (r * 2.0)


func _steer(d: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var yaw := (ranch.get("_rig") as Node3D).global_rotation.y
	var want := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)).limit_length(1.0)
	var top := TOP + r * 0.9
	# Heavier as it grows: it takes longer to turn, and longer to stop.
	var pull := lerpf(11.0, 6.5, clampf((r - 0.75) / 3.0, 0.0, 1.0))
	vel += want * pull * d
	vel *= exp(-(0.55 if want != Vector3.ZERO else 1.1) * d)
	vel = vel.limit_length(top)
	var was := at
	at += vel * d
	var kept := keep_on(Vector2(at.x, at.z))
	if kept.distance_squared_to(Vector2(at.x, at.z)) > 0.000001:
		# The rim is a bank: it rides up it and comes back.
		var out := (Vector2(at.x, at.z) - kept).normalized()
		var over := vel.dot(Vector3(out.x, 0, out.y))
		vel -= Vector3(out.x, 0, out.y) * over * 1.35
		at = Vector3(kept.x, at.y, kept.y)
		if over > 3.0:
			_squash_v += 2.0
			shift.call("snd", "land", _p(at), -2.0, 16.0, 0.8)
	var way := at - was
	var far := way.length()
	if far > 0.0001:
		_ball.global_basis = (Basis(Vector3.UP.cross(way / far).normalized(), far / r) * _ball.global_basis).orthonormalized()
		grow(far * 0.022 * minf(r, 2.0))
	_squash_v += (-_squash * 120.0 - _squash_v * 9.0) * d
	_squash = clampf(_squash + _squash_v * d, -0.25, 0.3)
	_ball.global_position = _p(at) + Vector3(0, r * (1.0 - 0.10 * maxf(_squash, 0.0)) - 0.06 * r, 0)
	(city.get("feel") as Node3D).call("rest_dent", 0, _p(at), minf(0.12 + r * 0.10, 0.45))
	if _loop != null:
		_loop.volume_db = lerpf(-34.0, -9.0, clampf(vel.length() / 7.0, 0.0, 1.0))
		_loop.pitch_scale = clampf(1.25 - r * 0.16, 0.55, 1.2)


## The first time it is big enough for each kind of thing, and somepony is in there to say so.
const NOW := {"loose": "NOW the clouds! Get the clouds!", "pony": "...You could fit a pony.", "pillar": "PILLARS! They just STAND there!", "arch": "The arches! Why not! ARCHES!"}
func grow(more: float) -> void:
	bulk = maxf(0.3, bulk + more)
	r = pow(bulk, 1.0 / 3.0)
	for kind: String in NOW:
		if not _said.has("now_" + kind) and sticks(kind, r) and state == ROLL:
			_said["now_" + kind] = true
			_guide_says(NOW[kind])
	_dress_size()


func _touch(d: float) -> void:
	_bump -= d
	_chain_t -= d
	if _chain_t <= 0.0:
		_chain = 0
	for t in things:
		if t.on:
			continue
		if t.kind == "storm":
			t.a = float(t.a) + d * 0.35
			t.p = Vector3(35 + sin(float(t.a)) * 8.0, 8, 8 + cos(float(t.a)) * 8.0)
			(t.n as Node3D).position = (t.p as Vector3) + Vector3(0, 1.1 + 0.15 * sin(left * 2.0), 0)
		var away := Vector2((t.p as Vector3).x - at.x, (t.p as Vector3).z - at.z)
		var near := away.length()
		if bool(t.get("mine", false)) and t.kind != "storm":
			# What would stick by now cannot keep still when you come near.
			var hop := 0.0
			if near < 13.0 + r and sticks(t.kind, r):
				hop = (0.10 + 0.12 * float(t.wide)) * absf(sin(left * 7.0 + float(t.p.x)))
			(t.n as Node3D).position.y = float(t.up) + hop
		var reach := r * 0.92 + float(t.wide) * 0.75
		if t.has("legs") and not sticks(t.kind, r):
			for leg: Vector3 in t.legs:
				away = Vector2(leg.x - at.x, leg.z - at.z)
				near = away.length()
				if near < r * 0.92 + 0.8:
					break
			reach = r * 0.92 + 0.8
		if near > reach:
			continue
		if sticks(t.kind, r):
			_take(t)
			if t.kind == "room":
				_through(true)
				return
		elif t.kind == "storm":
			if _bump <= 0.0:
				_zap(t, away)
		elif t.kind != "scrap":
			_off(away.normalized(), reach - near)
	for b in BLOCKS:
		var away := Vector2(b.x - at.x, b.y - at.z)
		if away.length() < r * 0.92 + b.z:
			_off(away.normalized(), r * 0.92 + b.z - away.length(), false)


func _take(t: Dictionary) -> void:
	t.on = true
	took += 1
	_chain += 1
	_chain_t = 1.6
	var kind: String = t.kind
	var world: Vector3 = _p(t.p) + Vector3(0, r * 0.7, 0)
	var dir := (_ball.global_basis.inverse() * (world - _ball.global_position)).normalized()
	t.dir = dir
	t.at_r = r
	t.deep = {"scrap": 0.05, "loose": 0.35, "pony": 0.7, "gag": 0.35, "flag": 0.5, "drum": 0.8, "board": 0.6, "pillar": 0.8, "storm": 0.5, "arch": 1.0, "winch": 1.2, "room": 1.0}[kind]
	if bool(t.get("actor", false)):
		var a: StageActor = t.n
		a.clip(&"startle")
		a.express(&"oh", 0.05)
		_ride_in(a, dir, took % 2 == 0)
		var k := _riders.size() % OOPS.size()
		Bark.pop(a, OOPS[k], 2.0)
	else:
		var n: Node3D = t.n
		if t.has("copy"):
			if t.has("mm"):
				(t.mm as MultiMesh).set_instance_transform(t.i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), (t.xf as Transform3D).origin - Vector3(0, 30, 0)))
			else:
				n.visible = false
			n = GameProps.make_cloud(t.copy)
			var hit := n.find_child("Hit", true, false) as Node3D
			if hit != null:
				hit.visible = false
			n.scale = Vector3.ONE * {"room": 0.42, "arch": 0.72, "winch": 0.7}.get(kind, 0.85)
		else:
			n.get_parent().remove_child(n)
		_ball.add_child(n)
		# Foot in, head out, and not quite straight.
		var up := (dir + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))).normalized()
		var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.8 else Vector3.RIGHT).normalized()
		n.basis = Basis(x, up, x.cross(up)).scaled(n.scale)
		t.stuck = n
	grow(float(NEEDS[kind][1]))
	_squash_v += 1.4 if kind == "scrap" else 3.0
	shift.call("snd", "perfect" if kind == "scrap" else "stamp", world, -8.0 if kind == "scrap" else 0.0, 18.0, minf(0.8 + 0.07 * _chain, 1.9) if kind == "scrap" else clampf(1.2 - r * 0.12, 0.6, 1.1))
	if kind != "scrap":
		_shake = clampf(0.2 + r * 0.16, 0.0, 0.8)
		(city.get("feel") as Node3D).call("puffs", world, 8, 2.0 + r)
	if kind == "drum":
		_drum = true
	if t.has("says"):
		_guide_says(t.says)
	elif kind == "pillar" and not _said.has("pillar"):
		_said["pillar"] = true
		_guide_says("That was HOLDING something!")
	elif kind == "room":
		_guide_says("NOT THE RAINBOW ROOM!")


var _said := {}


## Too big for it yet: it bounces, and the last thing on comes off.
func _off(way: Vector2, deep: float, shout := true) -> void:
	var n := Vector3(way.x, 0, way.y)
	# Out of it at once, whatever else: it never sits in a wall.
	at -= n * deep
	var into := vel.dot(n)
	if into > 0.0:
		vel -= n * into * (1.7 if into > 1.5 else 1.0)
	if into < 1.5 or _bump > 0.0:
		return
	_bump = 0.45
	_squash_v += 4.0
	_shake = 0.5
	shift.call("snd", "bounce", _p(at), 0.0, 18.0, 0.7)
	if into > 3.0:
		_lose(0.05)
	if shout and not _said.has("big"):
		_said["big"] = true
		_guide_says("Too big! Smaller stuff first!")


func _zap(t: Dictionary, way: Vector2) -> void:
	_bump = 1.0
	var n := Vector3(way.x, 0, way.y).normalized()
	vel = -n * 6.0
	_shake = 1.0
	_squash_v += 6.0
	var feel: Node3D = city.get("feel")
	feel.call("strike", t.n, _ball.global_position, true)
	_lose(0.25)
	shift.call("your_clip", &"startle")
	if not _said.has("zap"):
		_said["zap"] = true
		_guide_says("Not the black ones! Not YET!")


func _lose(share: float) -> void:
	for i in range(things.size() - 1, -1, -1):
		var t := things[i]
		if t.on and is_instance_valid(t.get("stuck")) and t.kind in ["scrap", "loose"] and (t.stuck as Node3D).visible:
			var n: Node3D = t.stuck
			t.stuck = null
			var from := n.global_transform
			_ball.remove_child(n)
			add_child(n)
			n.global_transform = from
			var out := (from.origin - _ball.global_position).normalized() * 4.0
			var tw := n.create_tween()
			tw.tween_method(func(k: float) -> void: n.global_position = from.origin + out * k + Vector3(0, 3.0 * sin(PI * k) - 2.0 * k, 0), 0.0, 1.0, 0.7)
			tw.tween_callback(n.queue_free)
			break
	(city.get("feel") as Node3D).call("puffs", _ball.global_position, 12, 4.0)
	grow(-bulk * share)


## Who is on it, and who is in it.
func _ride(d: float) -> void:
	player.global_position = _ball.global_position + Vector3(0, r * (1.0 - 0.08 * _squash) - 0.03, 0)
	player.velocity = Vector3.ZERO
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var v := vel.length()
	if v > 0.6:
		_face = lerp_angle(_face, atan2(-vel.x, -vel.z), 1.0 - exp(-7.0 * d))
	(player.get_node(^"Visuals") as Node3D).rotation.y = _face
	var an: AnimationPlayer = player.call("get_animation_player")
	var clip := &"idle" if v < 0.6 else &"trot" if v < 5.0 else &"gallop"
	if an != null and an.has_animation(clip) and an.current_animation != clip and _bump <= 0.3:
		an.play(clip, 0.15)
	for row in _riders:
		var a: StageActor = row.a
		if not is_instance_valid(a):
			continue
		a.global_transform = Transform3D(_ball.global_basis.orthonormalized() * (row.b as Basis), _ball.global_position + _ball.global_basis * ((row.dir as Vector3) * (r - float(row.deep))))
	if is_instance_valid(pet) and pet.visible:
		# He comes along above, in his own time.
		var goal := player.global_position + Vector3(1.8 + r * 0.4, 1.5 + 0.15 * sin(left * 2.2), 0.6)
		pet.global_position = pet.global_position.lerp(goal, 1.0 - exp(-1.8 * d))
		pet.rotation.y = lerp_angle(pet.rotation.y, _face + PI, 1.0 - exp(-2.0 * d))
		(pet.find_child("Prop", true, false) as Node3D).rotate_y(d * 26.0)


const HEYS := ["HEY!", "LEFT! No, LEFT!", "I can taste winter!", "Is he asleep?!", "Bigger! No! SMALLER!", "Why is it GROWING?"]
func _talk(d: float) -> void:
	_hey -= d
	if not _warned and left < LAST_WORD:
		_warned = true
		_hey = 3.0
		_guide_says("Floor's going! FLOOR'S GOING!")
		shift.call("snd", "under", _p(at), 4.0, 40.0)
	if _hey <= 0.0:
		_hey = 7.5
		if _first:
			_guide_says(HEYS[_hey_k % HEYS.size()])
			_hey_k += 1
	if _warned and fmod(left, 0.9) + d >= 0.9:
		_shake = maxf(_shake, 0.35)
		(city.get("feel") as Node3D).call("puffs", _p(at + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))), 3, 2.0)


func _guide_says(text: String) -> void:
	var guide: StageActor = shift.get("guide")
	if guide != null and guide.visible:
		Bark.pop(guide, text, 2.2)
		_hey = maxf(_hey, 4.0)


# --- and down ------------------------------------------------------------------------------------------------------------

func _through(whole: bool) -> void:
	if state != ROLL:
		return
	state = OVER
	var dm := roundi(r * 20.0) + (20 if whole else 0)
	var best := int(shift.call("val", "cloud_ball_best", 0))
	var keep := func(id: String, v: Variant) -> void: shift.call("set_val", id, v)
	keep.call("cloud_ball_size", roundi(r * 20.0))
	keep.call("cloud_ball_best", maxi(best, dm))
	keep.call("cloud_ball_day", int(shift.get("_day")))
	keep.call("cloud_ball_drum", 1 if _drum else 0)
	shift.call("set_flag", "cloud_ball_done")
	shift.call("order", &"snow")
	# Paid here: neither skipping the film nor closing the game costs anything.
	var bits := DayPay.take(func(id: String, o: Variant) -> Variant: return shift.call("val", id, o), keep, "cloud_ball", int(shift.get("_day")), worth(dm, true), worth(dm, false))
	if _first:
		bits += int(shift.get("PAY"))
	(ranch.get("_economy") as Object).call("grant", bits)
	if _loop != null:
		_loop.queue_free()
		_loop = null
	await _down()
	if not is_inside_tree():
		return
	var words := size_text()
	if dm > best and best > 0:
		words += "  Biggest yet!"
	shift.call("_hint", "%s  +%d bits" % [words, bits])
	leave()
	shift.set("mode", "home")
	if _first and bool(city.get("inside")):
		shift.call("_bring_lift")


func _down() -> void:
	var guide: StageActor = shift.get("guide")
	var c := _p(at) + Vector3(0, r, 0)
	var feel: Node3D = city.get("feel")
	var you := _p(Vector3(clampf(at.x, -8.0, 8.0), 8.1, clampf(at.z, -2.0, 14.0)))
	var side := you + Vector3(0, 0, 0)
	if Vector2(side.x - c.x, side.z - c.z).length() < r + 3.0:
		side = c + Vector3(r + 3.2, 0, 1.0) * (1.0 if at.x < 0.0 else -1.0)
		side.y = _p(Vector3(0, 8.1, 0)).y
	var out := (side - c)
	out.y = 0.0
	out = out.normalized()
	if _was != null and is_instance_valid(_was):
		_was.current = true
	player.set_physics_process(true)
	ranch.call("_place_player", side, atan2(out.x, out.z))
	shift.call("your_clip", &"idle")
	# Everypony it had gets off here.
	var spots := 0
	for row in _riders:
		var a: StageActor = row.a
		if not is_instance_valid(a):
			continue
		spots += 1
		a.global_transform = Transform3D(Basis(), side + Vector3(out.z, 0, -out.x) * (1.6 * spots) * (1.0 if spots % 2 else -1.0) + out * 0.8)
		a.face(c)
		a.clip(&"startle")
		a.express(&"dazed", 0.1)
	_riders.clear()
	if guide != null and not _first:
		guide.global_position = side + Vector3(out.z, 0, -out.x) * -1.8
		guide.face(c)
	_stand_pet(side - out * 1.0 + Vector3(out.z, 0, -out.x) * 2.1, atan2(-out.x, -out.z))
	var hole := c - Vector3(0, r, 0)
	var land := _landing()
	var big := r > 1.6
	var view := c + out * (r * 3.0 + 5.0) + Vector3(0, r * 1.2 + 2.0, 0) + Vector3(out.z, 0, -out.x) * 3.0
	var shots: Array = [
		# It stops. The floor thinks about it.
		{"from": view, "to": view - out * 0.8, "look": c, "time": 3.6, "fov": 56.0, "call": func() -> void:
			shift.call("snd", "under", c, 4.0, 40.0, 0.8)
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void:
				_ball.global_position = c - Vector3(0, r * 0.42 * k, 0)
				feel.call("rest_dent", 0, hole, 0.5 + 0.6 * k), 0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func() -> void:
				shift.call("snd", "poof", c, 6.0, 40.0, 0.7)
				feel.call("puffs", hole, 30, 6.0)
				Cinematic.shared(get_tree()).kick(0.5))
			tw.tween_method(func(k: float) -> void: _ball.global_position = c - Vector3(0, r * 0.42 + (r * 2.4 + 16.0) * k * k, 0), 0.0, 1.0, 1.0)},
		# A long way. You hear nothing. Then you do.
		{"from": land + Vector3(16.0, 214.0, 58.0), "to": land + Vector3(14.0, 204.0, 54.0), "look": land + Vector3(0, 40.0, 0), "look_to": land, "time": 2.7, "fov": 40.0, "call": func() -> void:
			_ball.visible = true
			_ball.scale = Vector3.ONE * 2.4
			Cinematic.cue(self).tween_method(func(k: float) -> void:
				_ball.global_position = land + Vector3(0, lerpf(190.0, 0.0, k * k), 0)
				_ball.rotation.x = k * 5.0, 0.0, 1.0, 2.6)},
		# (Pictures 400 and 401: it stands up over the hills like the other kind, and then everything is white.)
		{"from": land + Vector3(70.0, 105.0, 150.0), "to": land + Vector3(64.0, 98.0, 138.0), "look": land + Vector3(0, 26.0, 0), "time": 4.6, "fov": 44.0, "setup": func() -> Dictionary:
			_ball.visible = false
			return {}, "call": func() -> void:
			_white_ring(land, 10.0 + r * 11.0)
			_mushroom(land, 0.35 + r * 0.3)
			shift.call("after", 1.1, func() -> void:
				shift.call("snd", "thunder_big" if big else "poof", view, 2.0 if big else -4.0, 60.0, 0.6 if big else 1.3)
				Cinematic.shared(get_tree()).kick(0.7 if big else 0.08))},
	]
	if _first:
		var pet_at := pet.global_position
		if guide != null:
			shots.append(shift.call("face_shot", guide, 0.4, 2.0, 2.8, func() -> void:
				guide.express(&"dazed", 0.1)
				shift.call("say", guide, "ball1", "...So it's going to snow.")))
		shots.append({"from": pet_at - out * 2.7 + Vector3(0, 0.75, 0), "to": pet_at - out * 2.3 + Vector3(0, 0.65, 0), "look": pet_at + Vector3(0, 0.42, 0), "time": 4.0, "fov": 40.0, "dof": "look", "setup": func() -> Dictionary:
			pet.rotation.y = atan2(-out.x, -out.z)
			return {}, "call": func() -> void:
			Cinematic.cue(self).tween_method(lids, 0.3, 1.0, 2.2)})
		if guide != null:
			shots.append(shift.call("face_shot", guide, -0.4, 1.9, 3.6, func() -> void:
				guide.face(pet_at)
				guide.express(&"sad", 0.4)
				shift.call("say", guide, "ball2", "Night, buddy. See you in spring.")))
		else:
			# Only the two of you, and one of you is asleep.
			shots.append({"from": pet_at + out * 9.0 + Vector3(0, 3.5, 0), "to": pet_at + out * 12.0 + Vector3(0, 5.0, 0), "look": pet_at + Vector3(0, 0.4, 0), "time": 4.0, "fov": 44.0})
	await shift.call("film", shots)


## Where it comes down: the field west of the house, on the picture of the valley under the city.
func _landing() -> Vector3:
	var below: Node3D = city.get("_below")
	var f: Vector2 = city.get("FIELD")
	if below == null:
		return _p(Vector3(-60, -290, 0))
	return below.global_position + Vector3(f.x, 6.0, f.y) * below.scale


## A stalk and a head on it, out of the city's own clouds. `k`: how high (1 is some 60 m).
func _mushroom(p: Vector3, k: float) -> void:
	var rows: Array = [[0.0, 0.0, 1.5], [0.0, 13.0, 1.1], [0.0, 25.0, 1.0], [0.0, 45.0, 2.6]]
	for i in 6:
		rows.append([TAU * i / 6.0, 38.0, 1.9])
	for i in rows.size():
		var n := GameProps.make_cloud(&"cl_loose_a" if i % 2 else &"cl_loose_b")
		add_child(n)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_instance_shader_parameter(&"load", Color(0.95, 0.98, 1.0, 0.6))
		var out := 0.0 if i < 4 else 13.0
		var goal := Vector3(sin(float(rows[i][0])) * out, float(rows[i][1]), cos(float(rows[i][0])) * out) * k
		var big := float(rows[i][2]) * 7.0 * k
		n.global_position = p
		n.rotation.y = i * 1.7
		n.scale = Vector3.ONE * 0.01
		var tw := n.create_tween()
		tw.tween_method(func(q: float) -> void:
			# The head goes up first, then out.
			n.global_position = p + Vector3(goal.x * q * q, goal.y * q, goal.z * q * q)
			n.scale = Vector3.ONE * maxf(big * q, 0.01), 0.0, 1.0, 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_interval(3.0)
		tw.tween_callback(n.queue_free)


func _white_ring(p: Vector3, wide: float) -> void:
	for i in 3:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 24
		s.rings = 6
		mi.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0.55 + 0.2 * i)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = p
		mi.scale = Vector3.ONE * 0.5
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(wide, 1.5, wide) * (1.0 - 0.25 * i), 1.6 + 0.3 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_interval(3.0)
		tw.tween_callback(mi.queue_free)


## Everything back where it belongs. ("Nopony saw.")
func leave() -> void:
	if state == OFF:
		return
	if state == ROLL:
		if _was != null and is_instance_valid(_was):
			_was.current = true
		player.set_physics_process(true)
	_say_size("")
	state = OFF
	for t in things:
		if t.has("mm"):
			(t.mm as MultiMesh).set_instance_transform(t.i, t.xf)
		elif t.has("copy") and is_instance_valid(t.n):
			(t.n as Node3D).visible = true
		elif bool(t.get("mine", false)) and is_instance_valid(t.n):
			(t.n as Node3D).queue_free()
		elif bool(t.get("actor", false)) and t.on and is_instance_valid(t.n):
			(t.n as Node3D).global_transform = t.xf
			(t.n as StageActor).clip(&"idle")
	things.clear()
	_riders.clear()
	if is_instance_valid(_loop):
		_loop.queue_free()
	_loop = null
	for n: Variant in [_cam, _ball]:
		if is_instance_valid(n):
			n.queue_free()
	_cam = null
	_ball = null
	if _first:
		shift.call("set_vat", -60.0)
	if is_instance_valid(pet) and not bool(city.get("inside")):
		pet.visible = false
	if str(shift.get("mode")) == "ball":
		shift.set("mode", "home")
	(city.get("feel") as Node3D).set("held", false)
	var guide: StageActor = shift.get("guide")
	if guide != null and bool(city.get("inside")):
		guide.flight.take_off(0.4)
		guide.clip(&"idle")
	shift.set("_busy", false)


func home() -> void:
	leave()
	if is_instance_valid(pet):
		pet.visible = false


# --- the morning after ------------------------------------------------------------------------------------------------------

## The day after: where it came down. It is as big as you made it, and he is asleep against it.
func tick(day: int) -> void:
	var made := int(shift.call("val", "cloud_ball_day", -9))
	var there := made >= 0 and day == made + 1
	if there and _relic == null and not _coming and not bool(city.get("inside")):
		_stand_relic(clampf(float(shift.call("val", "cloud_ball_size", 40)) / 20.0, 0.9, 4.2))
	elif not there and is_instance_valid(_relic):
		_relic.queue_free()
		_relic = null


var _coming := false
func _stand_relic(size: float) -> void:
	_coming = true
	var want: Array[String] = [GameProps.DIR + "tank_pet.glb"]
	for id: String in ["cl_ball", "cl_flag", "cl_shoe", "cl_tick", "cl_pillar", "cl_board", "cl_arch"]:
		want.append(GameProps.CLOUD_DIR + id + ".glb")
	await _read(want)
	_coming = false
	if not is_inside_tree() or _relic != null:
		return
	var f: Vector2 = city.get("FIELD")
	var x := f.x + 6.0
	var z := f.y - 11.0 - size
	var y := float((city.get("rnl") as Object).call("surface_at", x, z))
	_relic = Node3D.new()
	add_child(_relic)
	_relic.global_position = Vector3(x, y, z)
	var ball := GameProps.make_cloud(&"cl_ball")
	_relic.add_child(ball)
	ball.scale = Vector3.ONE * size
	ball.position.y = size * 0.62
	for mi: MeshInstance3D in ball.find_children("*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter(&"load", Color(0.70, 0.88, 1.0, 0.62))
	# What it brought: more of it the bigger it was.
	var bits: Array = [[&"cl_flag", Vector3(0.2, 1, 0.1), 0.5, 0.0], [&"cl_shoe", Vector3(0.9, 0.5, 0.5), 2.0, 0.0], [&"cl_tick", Vector3(-0.5, 0.6, 0.8), 1.2, 0.0],
		[&"cl_pillar", Vector3(-0.9, 0.8, 0.2), 0.55, 2.1], [&"cl_board", Vector3(0.7, 0.75, -0.5), 0.6, 1.9], [&"cl_arch", Vector3(0.1, 0.9, -0.8), 0.45, 2.9]]
	for b: Array in bits:
		if size < float(b[3]):
			continue
		await HeldStill.frame(self)
		if not is_instance_valid(_relic):
			return
		var n := GameProps.make_cloud(b[0])
		_relic.add_child(n)
		var up := (b[1] as Vector3).normalized()
		var x_ := up.cross(Vector3.FORWARD if absf(up.z) < 0.8 else Vector3.RIGHT).normalized()
		n.transform = Transform3D(Basis(x_, up, x_.cross(up)).scaled(Vector3.ONE * float(b[2])), ball.position + up * (size - 0.25))
		var hit := n.find_child("Hit", true, false) as Node3D
		if hit != null:
			hit.visible = false
	var body := StaticBody3D.new()
	body.collision_layer = (preload("res://world/collision_layers.gd")).PROPS
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = size * 0.97
	cs.shape = s
	body.add_child(cs)
	_relic.add_child(body)
	body.position = ball.position
	var t := GameProps.make(&"tank_pet")
	_relic.add_child(t)
	t.position = Vector3(size * 0.5, 0.02, size * 0.88 + 0.75)
	t.rotation.y = 0.5
	t.scale = Vector3.ONE * 1.15
	(t.find_child("Lids", true, false) as Node3D).rotation.x = 0.0
	if int(shift.call("val", "cloud_ball_drum", 0)) == 1:
		_melt(size)


## The side the drum is in is not white, and it is warm: nothing lies on the grass there.
func _melt(size: float) -> void:
	var cs: Array[Color] = shift.call("vat_colors")
	for i in 9:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 16
		s.rings = 6
		mi.mesh = s
		var m := StandardMaterial3D.new()
		m.albedo_color = cs[i % cs.size()]
		mi.material_override = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_relic.add_child(mi)
		var a := -1.9 + 0.22 * i
		var d := size * (0.86 + 0.16 * (i % 3))
		mi.position = Vector3(sin(a) * d, 0.03 + 0.004 * i, cos(a) * d)
		mi.scale = Vector3(0.75 - 0.04 * i, 0.045, 0.62 - 0.03 * i)
