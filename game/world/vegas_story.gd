extends "res://world/vegas_base.gd"
## LAS PEGASUS (docs/AREA_LASPEGASUS.md). The Wild Blue Yonder closes this week, and Rainbow Dash needs a second. There is
## one gold pass, torn in two: Flim has half, Flam has half, and they do not talk. Gladmane sees to that.
##
## State is in the story: flags vegas_met (been), vegas_hi (Gladmane has said hello), vegas_flim, vegas_flam (their halves),
## vegas_rode (and seen the wall), vegas_told (the whispers), vegas_out (he has left the building), vegas_dark or vegas_cut
## (the switch), vegas_done, vegas_flitter (she would come), vegas_hers; vars vegas_day (last there), vegas_n (nights there),
## vegas_paid (what the brothers' cut has come to: a day).

const CupsScript := preload("res://world/vegas_cups.gd")
const ShowScript := preload("res://world/vegas_show.gd")
const CoasterScript := preload("res://world/vegas_coaster.gd")
const ConScript := preload("res://world/vegas_con.gd")
const BragScript := preload("res://world/vegas_brag.gd")
const FindsScript := preload("res://world/vegas_finds.gd")
const ContestScript := preload("res://world/vegas_contest.gd")

const STAR := &"flitter"
## Who needs a second: the first of them who has not been sent.
const HOSTS: Array[StringName] = [&"rainbowdash", &"applejack", &"fluttershy"]
const EVERY := 3
const NIGHT := 3
const BITS := 400

var guide: StageActor
var flim: StageActor
var flam: StageActor
var gladmane: StageActor
var star: StageActor
var statue: Node3D
var crowd: Node3D
var cups: CupsScript
var show: ShowScript
var coaster: CoasterScript
var con: ConScript
var brag: BragScript
var finds: FindsScript
var contest: ContestScript
## "" in the valley, "ride", "free" (you walk about), "game", "home"
var mode := ""
var card: String:
	get:
		return "A balloon, by your house"
var _busy := false
var _day := 0
var _phase := 0
var _said := {}
var _t := 0.0
## The balloon under way: where it is by the second.
var _aloft: Callable
## There is nothing more to do here tonight.
var _homeward := false


func setup(place_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "VegasStory"
	place = place_
	ranch = ranch_
	player = player_


func guide_id() -> StringName:
	for id in HOSTS:
		if not is_sent(id):
			return id
	return &""


func _or(dash: String, other: String) -> String:
	return dash if guide != null and guide.id == HOSTS[0] else other


# --- the valley's end of it ----------------------------------------------------------------------------

## Is there a balloon today?
static func today(day: int, phase: int, done: bool, last: int, left: int) -> bool:
	if day < 0 or phase >= NIGHT:
		return false
	return day != last if not done else left > 0 and day - last >= EVERY


## The nights there that are still to come, after the first story is over.
func left() -> int:
	return int(not flag("vegas_last") or _unseen("vegas_last")) + int(not flag("vegas_contest"))


## Which night this is: "" the first story, "last" the Yonder's, "contest" his.
func night() -> String:
	if not flag("vegas_done"):
		return ""
	return "last" if not flag("vegas_last") else "contest" if not flag("vegas_contest") else "over"


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	if bool(place.get("inside")) or _busy or mode != "" or Cinematic.is_playing():
		return
	var b: Node3D = place.get("balloon")
	var stands := b != null and b.visible
	var far := _far(place.call("valley_at"))
	var due := today(day, phase, flag("vegas_done"), int(val("vegas_day", -9)), left()) and guide_id() != &"" and not _taken()
	if due and not stands and far > 12.0:
		if StageActor.may_stand(guide_id()):
			_wait_there()
	elif due and stands and far > 24.0 and (guide == null or guide.id != guide_id()):
		# (She was sent while it stood there waiting for you.)
		if StageActor.may_stand(guide_id()):
			_guide_out()
	elif stands and not due and far > 24.0:
		b.visible = false
		place.call("solid", false)
		if guide != null:
			guide.visible = false
		back()
	if flag("vegas_flitter") and not flag("vegas_hers"):
		_give_her()
	_cut_comes()
	_far_lights()


func _far(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


## The gala's coach has the road, or one of the valley's own stories.
func _taken() -> bool:
	var gala: Node3D = ranch.get("_gala")
	if gala != null and (gala.call("stands_near", place.get("STAND"), 20.0) or (gala.get("story").get("guide") as Node3D) != null and (gala.get("story").get("guide") as Node3D).visible):
		return true
	return (ranch.call("kept_stories") as Array).any(func(k: Node3D) -> bool: return k != null and int(k.get("state")) != 0 and k.has_method("place") and (k.call("place") as Vector2).distance_to(place.get("STAND")) < 16.0)


func _wait_there() -> void:
	place.call("stand_balloon")
	place.call("read_ahead")
	place.call("begin")
	# (A frame after the balloon: both in one were 25 to 29 ms.)
	if not preload("res://systems/reader.gd").no_picture:
		await get_tree().process_frame
		if mode != "" or not is_instance_valid(place.get("balloon")) or not (place.get("balloon") as Node3D).visible:
			return
	_guide_out()


func _guide_out() -> void:
	var id := guide_id()
	if guide == null or guide.id != id:
		if guide != null:
			guide.queue_free()
		guide = StageActor.spawn(self, id, Vector3.ZERO)
	back()
	away(id)
	guide.visible = true
	guide.stop()
	guide.global_position = place.call("valley_at", 0.0, Vector2(2.9, 1.7))
	guide.face(place.call("valley_at", 0.0, Vector2(9.0, 3.0)))
	guide.clip(&"idle")
	guide.express(&"happy", 0.0)
	_said.erase("road")


func lead() -> Node3D:
	# (Until it is over, not begun: closed in the middle of the night there, no card ever named it again.)
	if mode != "" or flag("vegas_done"):
		return null
	var b: Node3D = place.get("balloon")
	return b if b != null and b.visible and not bool(place.get("inside")) else null


# --- what you can do -----------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if _busy or Cinematic.is_playing() or mode == "game":
		return ""
	var b: Node3D = place.get("balloon")
	if b == null or not b.visible and not bool(place.get("inside")):
		return ""
	var by := Vector2(from.x - b.global_position.x, from.z - b.global_position.z).length()
	if not bool(place.get("inside")):
		return "climb in" if mode == "" and by < 4.4 else ""
	if mode != "free":
		return ""
	match place.get("room") as StringName:
		&"port":
			return "fly home" if by < 6.6 else ""
		&"arcade":
			var t: Vector2 = place.get("TABLE")
			if not flag("vegas_flim") and near(t.x, t.y + 1.6) < 3.6:
				return "play him: 5 bits a miss"
		&"stage":
			if not flag("vegas_flam") and flam != null and flam.global_position.distance_to(from) < 4.2:
				return "go on"
			if night() == "contest" and not _homeward and flam.global_position.distance_to(from) < 4.2:
				return "be Gladmane"
		&"yonder":
			if near(0.0, -57.5) < 4.6 and not _homeward:
				if not flag("vegas_rode") and flag("vegas_flim") and flag("vegas_flam"):
					return "ride it"
				if night() == "last":
					return "ride it backwards"
		&"hall":
			if con.on:
				var word := con.offer(from)
				if word != "":
					return word
			var behind: Vector2 = place.get("BEHIND")
			if flag("vegas_out") and near(behind.x, behind.y) < (1.9 if _chosen() else 3.2):
				return "look behind it"
		&"back":
			if not _chosen():
				if near(0.0, -108.6) < 3.0:
					return "pull it down"
				if near(0.0, -91.0) < 2.6:
					return "leave it on"
	return finds.offer(from)


func use() -> bool:
	match offer(player.global_position):
		"climb in":
			_ride_out()
		"fly home":
			_ride_home()
		"play him: 5 bits a miss":
			_play_cups()
		"go on":
			_go_on()
		"ride it", "ride it backwards":
			_ride()
		"listen", "whisper it":
			con.use()
		"look behind it":
			enter(&"back", 0.0, -97.4, 0.0, -108.0)  # (Nearer the door, and the lens was in the wall.)
			if guide != null:
				guide.visible = false
		"pull it down":
			_pull()
		"leave it on":
			_leave_it()
		"be Gladmane":
			_contest()
		_:
			# (It is not made till you have been there: E on anything after it in ranch.gd's line stopped at a null.)
			return finds != null and finds.use(player.global_position)
	return true


func _chosen() -> bool:
	return flag("vegas_dark") or flag("vegas_cut")


## The way on, for the compass: [room, where].
func next() -> Array:
	if mode != "free":
		return []
	if _homeward:
		return [&"port", (place.get("balloon") as Node3D).global_position]
	match night():
		"last":
			return [&"yonder", at(0.0, -57.0, 1.0)]
		"contest":
			return [&"stage", _wings()]
	if not flag("vegas_hi"):
		return [&"hall", at(0.0, 8.0, 1.0)]
	var t: Vector2 = place.get("TABLE")
	if not flag("vegas_flim") and not (place.get("room") == &"stage" and not flag("vegas_flam")):
		return [&"arcade", at(t.x, t.y + 1.8, 1.0)]
	if not flag("vegas_flam"):
		return [&"stage", _wings()]
	if not flag("vegas_rode"):
		return [&"yonder", at(0.0, -57.0, 1.0)]
	if not flag("vegas_out"):
		return [&"hall", con.target().global_position if con.on else at(0.0, 8.0, 1.0)]
	var behind: Vector2 = place.get("BEHIND")
	if place.get("room") != &"back":
		return [&"hall", at(behind.x, behind.y, 1.0)]
	return [&"back", at(0.0, -108.5, 1.0)]


func _wings() -> Vector3:
	return at(float(place.get("STAGE_X")) + 17.0, float(place.get("STAGE_Z")) - 3.2, 1.0)


# --- laid out with the city -------------------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	crowd = Crowd.new()
	crowd.set("cast", "tourist")
	add_child(crowd)
	crowd.call("setup", place)
	cups = CupsScript.new()
	add_child(cups)
	cups.call("setup", self)
	show = ShowScript.new()
	add_child(show)
	show.call("setup", self)
	coaster = CoasterScript.new()
	con = ConScript.new()
	brag = BragScript.new()
	finds = FindsScript.new()
	contest = ContestScript.new()
	for n: Node3D in [coaster, con, brag, finds, contest]:
		add_child(n)
		n.call("setup", self)
	var out: Array[Callable] = crowd.call("pieces")
	for who: String in ["gladmane", "flim", "flam"]:
		out.append(_cast.bind(who))
		out.append(_dress.bind(who))
	out.append(_star)
	out.append(_statue)
	out.append(_gild)
	return out


## A body is the longest piece there is, and longer by far with her model still on the disk: that is read first.
func may_step(next: Callable) -> bool:
	if Cinematic.is_playing() and mode != "ride":
		return false
	match next.get_method():
		&"_make":
			return Folk.at_hand("tourist%d" % next.get_bound_arguments()[0])
		&"_clothe":
			return int(next.get_bound_arguments()[1]) != 2 or Folk.sums_done()
		&"_cast":
			return Folk.at_hand(next.get_bound_arguments()[0])
		&"_statue":
			return Folk.at_hand("gladmane")
		&"_star":
			return is_sent(STAR) or is_yours(STAR) or StageActor.may_stand(STAR)
	return true


func _cast(who: String) -> void:
	set(who, Folk.actor(self, who, Vector3(0, -200, 0), 0.0, false))
	(get(who) as StageActor).visible = false


func _dress(who: String) -> void:
	Folk.clothe((get(who) as StageActor).body, who)


func _stand_in(who: String) -> StageActor:
	var a: StageActor = Folk.actor(self, who, Vector3(0, -200, 0))
	a.visible = false
	return a


## Flitter. (In your pen already, or gone up the road: then he has no star at all.)
func _star() -> void:
	if is_sent(STAR) or is_yours(STAR):
		return
	star = StageActor.spawn(self, STAR, Vector3(0, -200, 0))
	star.visible = false
	star.add_to_group(&"can_win")  # actors/player/catch_mark.gd


## Him, in gold, on his own fountain: up on his hind legs, one hoof to the crowd.
func _statue() -> void:
	statue = Node3D.new()
	statue.name = "Statue"
	(place.call("group", &"hall") as Node3D).add_child(statue)
	Folk.bare("gladmane", statue)
	statue.visible = false


func _gild() -> void:
	Folk.clothe(statue.get_child(0), "gladmane")
	statue.visible = true
	var an := statue.get_child(0).get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if an != null and an.has_animation(&"rear"):
		an.play(&"rear")
		an.seek(REARED * an.current_animation_length, true)
		an.pause()
	# The clip hangs in the air at its top, and its forelegs only hang: down on his plinth, and a hoof out to the crowd.
	(statue.get_child(0) as Node3D).position.y = -0.19
	var sk := Folk.skeleton(statue.get_child(0))
	for r: Array in [["RightShoulder", 62.0], ["RightHand", -38.0], ["LeftShoulder", 34.0], ["LeftHand", -62.0]]:
		var b := sk.find_bone(r[0])
		var g := sk.get_bone_global_pose(b)
		sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(r[1])) * g.basis, g.origin))
	var gold: Material = place.call("_flat", Color("f2b92e"))
	var pale: Material = place.call("_flat", Color("ffe58a"))
	var deep: Material = place.call("_flat", Color("9a5f14"))
	for mi: MeshInstance3D in statue.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var what := src.resource_name if src != null else ""
			mi.set_surface_override_material(i, deep if what in ["eyelashes", "eyebrow"] else pale if what.begins_with("eyeball") or what.begins_with("hair") or what in ["tail", "teeth"] or mi.name == "Pomp" else gold)
	statue.position = Vector3(0, 3.1, 0)
	statue.scale = Vector3.ONE * 1.7
	(statue.get_child(0) as Node3D).rotation = Vector3(0, PI, 0)


## How far into it he is at his grandest.
const REARED := 0.45


# --- up, and over ----------------------------------------------------------------------------------------------------

func _aboard(on: bool) -> void:
	place.call("solid", not on)
	player.set_physics_process(not on)
	# (No ground under you in a basket, and its rim round you: systems/watch/.)
	_no_ground(player, on)
	if is_instance_valid(guide):
		_no_ground(guide, on)
	quiet(on)
	if not on:
		_aloft = Callable()
		visuals().rotation = Vector3(0, visuals().rotation.y, 0)


func _no_ground(who: Node, on: bool) -> void:
	if on:
		who.set_meta(&"no_floor", true)
	elif who.has_meta(&"no_floor"):
		who.remove_meta(&"no_floor")


## You all, in the basket, wherever it is.
func _seat() -> void:
	var b: Node3D = place.get("balloon")
	player.global_position = place.call("seat", 0)
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	visuals().rotation = Vector3(0, b.rotation.y + PI, 0)
	your_clip(&"idle")
	if guide != null:
		guide.global_position = place.call("seat", 1)
		guide.rotation = Vector3(0, b.rotation.y + PI, 0)


func _basket_shot(from: Vector3, look: Vector3, time: float, fov: float, call: Callable, to := Vector3.INF) -> Dictionary:
	return {"time": time, "fov": fov, "setup": func() -> Dictionary:
		call.call()
		var b: Node3D = place.get("balloon")
		var eye := Node3D.new()
		var see := Node3D.new()
		for r: Array in [[eye, from], [see, look]]:
			b.add_child(r[0])
			(r[0] as Node3D).position = r[1]
			(r[0] as Node3D).create_tween().tween_callback((r[0] as Node3D).queue_free).set_delay(time + 4.0)
		if to != Vector3.INF:
			eye.create_tween().tween_property(eye, "position", to, time).set_trans(Tween.TRANS_SINE)
		return {"from": Vector3.ZERO, "to": Vector3.ZERO, "follow": eye, "look_node": see, "look_height": 0.0}, "with_you": true}


func _ride_out() -> void:
	_busy = true
	mode = "ride"
	var first := not flag("vegas_met")
	guide.stop()
	_aboard(true)
	var b: Node3D = place.get("balloon")
	var from := b.global_position
	var t0 := [0.0]
	_aloft = func(dt: float) -> void:
		t0[0] += dt
		var k: float = maxf(0.0, t0[0] - (3.4 if first else 0.6))
		b.global_position = from + Vector3(-1.1 * k, minf(0.5 * k * k, 2.2 * k), 0.25 * k)
	# In it, both of you, before the first picture is made: it looked at where she had been.
	_seat()
	var shots: Array = []
	if first:
		shots.append(face_shot(guide, 0.55, 2.3, 3.4, func() -> void:
			guide.express(&"grin", 0.0)
			say(guide, "closes", _or("The Wild Blue Yonder closes this week. I need a second.", "The Wild Blue Yonder closes this week. It seats two."))))
	shots.append({"from": place.call("valley_at", 1.5, Vector2(8.5, 6.5)), "to": place.call("valley_at", 1.2, Vector2(9.2, 7.4)), "look_node": b, "look_height": 3.6, "time": 5.0, "fov": 52.0, "call": func() -> void:
		snd("burner", b.global_position, 0.0, 14.0)
		place.call("flame", 1.0)
		after(1.4, func() -> void: place.call("flame", 0.1))
		after(1.9, func() -> void:
			snd("burner", b.global_position, 0.0, 14.0)
			place.call("flame", 1.0))})
	shots.append_array([
		{"time": 6.4, "setup": func() -> Dictionary:
			_over_there()
			return {"from": at(-30.0, 156.0, 21.0), "to": at(-21.0, 142.0, 16.0), "look": at(0.0, 30.0, 16.0), "look_to": at(0.0, 10.0, 14.0), "fov": 60.0}},
		_basket_shot(Vector3(1.55, 2.1, -3.4), Vector3(0, 1.45, 0.4), 4.4, 48.0, func() -> void:
			guide.express(&"grin", 0.0)
			say(guide, "again" if not first else "peg", _or("Las Pegasus! Nopony's ever lost here.", "Las Pegasus. Hold on to your bits.") if first else _or("Told you we'd be back.", "Here we are again.")), Vector3(1.2, 2.0, -3.1)),
		{"from": at(9.0, 90.4, 1.7), "to": at(8.0, 89.6, 1.6), "look_node": b, "look_height": 2.4, "time": 4.4, "fov": 56.0, "call": func() -> void:
			snd("burner", b.global_position, -6.0, 14.0)},
	])
	await film(shots)
	set_flag("vegas_met")
	_over_there()
	_arrive()


## The city up and the valley away, all in the cut.
func _over_there() -> void:
	if bool(place.get("inside")):
		return
	place.call("build_all")
	place.call("port_balloon")
	place.call("be_inside", true)
	place.call("set_night", _dusk())
	place.call("set_power", 0.0 if flag("vegas_dark") else 1.0)
	place.call("go", &"ride")
	play("lounge", -16.0)
	_fill(&"port")
	var b: Node3D = place.get("balloon")
	var end := b.global_position
	var t0 := [0.0]
	_aloft = func(dt: float) -> void:
		t0[0] += dt
		var k := smoothstep(0.0, 1.0, clampf(t0[0] / 14.6, 0.0, 1.0))
		b.global_position = end + Vector3(10.0 * (1.0 - k), 26.0 * pow(1.0 - k, 1.5), 62.0 * (1.0 - k))


## Golden while you have a pass to win; after that the lights are on.
func _dusk() -> float:
	return 1.0 if flag("vegas_flim") and flag("vegas_flam") else 0.0


func _arrive() -> void:
	_aboard(false)
	place.call("port_balloon")
	place.call("go", &"port")
	_fill(&"port")
	you(1.0, 93.4, 0.0, 60.0)
	put(guide, -1.4, 91.6, 0.0, 60.0)
	mode = "free"
	_busy = false
	_homeward = false
	set_val("vegas_n", int(val("vegas_n", 0)) + 1)
	bark(guide, {"": _or("The Yonder's behind that. Come on!", "It's behind the big one. Come on."), "last": "Last night ever. We're doing it backwards.", "contest": "It's a Gladmane contest. Nopony won't enter."}.get(night(), "Look who's back."))
	_where_it_stopped()


func _ride_home() -> void:
	_busy = true
	mode = "home"
	_aboard(true)
	var b: Node3D = place.get("balloon")
	var from := b.global_position
	var t0 := [0.0]
	_aloft = func(dt: float) -> void:
		t0[0] += dt
		b.global_position = from + Vector3(0.9 * t0[0], minf(0.6 * t0[0] * t0[0], 2.4 * t0[0]), 1.2 * t0[0])
	await film([
		{"from": at(-8.0, 88.0, 2.0), "to": at(-9.0, 86.6, 2.2), "look_node": b, "look_height": 3.0, "time": 4.6, "fov": 56.0, "call": func() -> void:
			snd("burner", b.global_position, 0.0, 14.0)
			place.call("flame", 1.0)
			hush(5.0)},
		{"time": 4.6, "setup": func() -> Dictionary:
			_back_there()
			return {"from": place.call("valley_at", 1.6, Vector2(8.0, 6.0)), "to": place.call("valley_at", 1.5, Vector2(7.4, 5.6)), "look_node": b, "look_height": 3.0, "fov": 52.0}},
	])
	_back_there()
	_home()


func _back_there() -> void:
	if not bool(place.get("inside")):
		return
	place.call("be_inside", false)
	nopony()
	if _music != null:
		_music.stop()
	place.call("stand_balloon")
	var b: Node3D = place.get("balloon")
	var end := b.global_position
	var t0 := [0.0]
	_aloft = func(dt: float) -> void:
		t0[0] += dt
		var k := smoothstep(0.0, 1.0, clampf(t0[0] / 4.2, 0.0, 1.0))
		b.global_position = end + Vector3(-5.0, 11.0, 0.0) * (1.0 - k)


func _home() -> void:
	_aboard(false)
	place.call("stand_balloon")
	undress()
	set_val("vegas_day", _day)
	mode = ""
	var p: Vector3 = place.call("valley_at", 0.1, Vector2(3.6, 3.6))
	ranch.call("_place_player", p, yaw_to(p, place.call("valley_at", 0.0, Vector2(12.0, 8.0))))
	if guide != null:
		guide.visible = true
		guide.global_position = place.call("valley_at", 0.0, Vector2(2.9, 1.7))
		guide.face(player.global_position)
	no_lens()
	_busy = false


# --- from room to room ---------------------------------------------------------------------------------------------------

func nopony() -> void:
	if con != null and con.on:
		con.end(false)
	if crowd != null:
		crowd.call("clear")
	for a: StageActor in [flim, flam, gladmane, star]:
		if a != null:
			a.stop()
			a.visible = false


func enter(room: StringName, x: float, z: float, tx: float, tz: float) -> void:
	if room == &"yonder" or room == &"port":
		place.call("set_night", _dusk())
	place.call("go", room)
	_fill(room)
	you(x, z, tx, tz)
	if guide != null:
		var b := Basis(Vector3.UP, yaw_to(Vector3(x, 0, z), Vector3(tx, 0, tz)))
		var p := Vector3(x, 0, z) + b * Vector3(1.5, 0, 0.2)
		put(guide, p.x, p.z, tx, tz)
	snd("swoop", player.global_position, -14.0)
	if room == &"hall" and not flag("vegas_hi"):
		_hello()


## Who is about in there.
func _fill(room: StringName) -> void:
	nopony()
	play("lounge", {&"hall": -8.0, &"arcade": -14.0, &"stage": -22.0}.get(room, -18.0))
	match room:
		&"back":
			if flag("vegas_dark"):
				_let_out_already()
		&"port":
			for r: Array in [[0, 6.6, 99.0, 0.0, 90.0], [1, 8.9, 95.4, 0.0, 88.0], [2, -7.6, 91.8, 0.0, 80.0], [3, -4.4, 31.2, 0.0, 26.0], [4, 5.4, 30.0, 4.0, 40.0], [5, 6.6, 31.4, 5.4, 30.0]]:
				crowd.call("stand", r[0], r[1], r[2], Vector2(r[3], r[4]))
			crowd.call("stroll", [[6, Vector2(1.9, 78.0), Vector2(1.7, 42.0), 17.0, 0.2], [7, Vector2(-1.9, 44.0), Vector2(-1.8, 76.0), 19.0, 0.5]])
		&"hall":
			for r: Array in [[0, 7.4, 1.8, 12.6, 9.6], [1, 8.3, 4.0, 12.6, 9.6], [2, -5.6, 14.6, -9.4, 15.2], [3, -7.0, 12.4, -9.4, 15.2], [4, 7.6, -3.4, 12.0, -9.0], [5, 4.4, -14.4, 0.0, -21.0], [6, -4.6, -13.8, 0.0, -21.0], [7, -9.4, 0.8, -15.0, 0.0], [8, 5.2, 13.6, 0.0, 0.0]]:
				crowd.call("stand", r[0], r[1], r[2], Vector2(r[3], r[4]))
			crowd.call("stroll", [[9, Vector2(-3.4, 16.4), Vector2(-11.6, 6.2), 9.0, 0.3], [10, Vector2(5.0, -9.6), Vector2(-7.4, -8.4), 10.0, 0.0]])
			if flag("vegas_out"):
				_one_podium()
			else:
				put(gladmane, 6.4, 7.4, 0.0, 14.0)
				gladmane.express(&"smug", 0.0)
			_star_waits()
			if flag("vegas_rode") and not flag("vegas_out") and not flag("vegas_told") and not _busy:
				_far_apart()
		&"arcade":
			for r: Array in [[0, 41.5, 9.0, 41.5, 12.0], [1, 45.9, 9.0, 45.9, 12.0], [2, 36.0, 7.8, 36.0, 12.0], [3, 32.0, 9.8, 32.0, 14.0], [4, 53.6, 3.9, 57.0, 3.9]]:
				crowd.call("stand", r[0], r[1], r[2], Vector2(r[3], r[4]))
			finds.machine.light_up()
			var t: Vector2 = place.get("TABLE")
			put(flim, t.x, t.y - 1.75, t.x - 2.0, t.y + 6.0)
		&"stage":
			for i in 12:
				crowd.call("stand", i, float(place.get("STAGE_X")) + [-14.0, -11.2, -8.4, -5.6, -2.8, 2.8, 5.6, 8.4, 11.2, 14.0, -9.8, 7.0][i], float(place.get("STAGE_Z")) + (3.45 if i < 10 else 5.45), Vector2(float(place.get("STAGE_X")), -8.0), &"sit")
			if not flag("vegas_flam"):
				var w := _wings()
				put(flam, w.x - (place.get("O") as Vector3).x, float(place.get("STAGE_Z")) - 3.2, float(place.get("STAGE_X")) + 19.0, 9.0)
				flam.express(&"worried", 0.0)
			if night() == "contest" and not _homeward:
				var w := _wings()
				put(flam, w.x - (place.get("O") as Vector3).x, float(place.get("STAGE_Z")) - 3.2, float(place.get("STAGE_X")) + 19.0, 9.0)
		&"yonder":
			for r: Array in [[0, -6.4, -55.0, 0.0, -57.0], [1, -8.0, -54.0, -6.4, -55.0], [2, -9.6, -53.0, -8.0, -54.0], [3, -11.0, -51.6, -9.6, -53.0], [4, -12.2, -50.0, -11.0, -51.6], [5, -13.2, -48.2, -12.2, -50.0]]:
				crowd.call("stand", r[0], r[1], r[2], Vector2(r[3], r[4]))


## She sits it out by the wall.
func _star_waits() -> void:
	if star == null or flag("vegas_flitter") or flag("vegas_hers"):
		return
	put(star, -11.0, -13.6, -4.0, -6.0, &"sit")
	star.express(&"sad", 0.0)


# --- hello ----------------------------------------------------------------------------------------------------------------

func _hello() -> void:
	_busy = true
	put(gladmane, 0.0, 6.6, 0.0, 16.0)
	put(guide, 1.7, 13.0, 0.0, 6.6)
	you(-0.9, 13.4, 0.0, 6.6)
	put(flim, -13.6, 5.6, -13.6, 14.0)
	put(flam, -13.6, -5.6, -13.6, -14.0)
	await film([
		{"from": at(-13.4, 14.2, 6.6), "to": at(-10.4, 15.8, 5.4), "look": at(3.0, 0.0, 4.4), "look_to": at(2.0, 0.0, 3.6), "time": 4.6, "fov": 66.0},
		face_shot(gladmane, 0.35, 3.0, 4.4, func() -> void:
			gladmane.express(&"smug", 0.0)
			say(gladmane, "welcome", "Welcome, darlin'. Whatever you want, we've got it."), 42.0),
		face_shot(guide, -0.5, 2.2, 2.6, func() -> void:
			guide.express(&"grin", 0.0)
			say(guide, "want", "The Yonder. Two seats.")),
		face_shot(gladmane, -0.5, 2.5, 4.6, func() -> void:
			gladmane.express(&"coy", 0.0)
			say(gladmane, "line", "Four-day line, sugar. Unless you've got the gold pass.")),
		{"from": at(-6.6, 0.4, 3.0), "to": at(-6.2, 0.2, 2.9), "look": at(-15.6, 0.0, 1.8), "time": 5.4, "fov": 62.0, "call": func() -> void:
			flim.express(&"angry", 0.0)
			flam.express(&"angry", 0.0)
			after(0.3, func() -> void: say(flim, "half", "I've half a pass! Tell HIM that!"))
			after(2.8, func() -> void: say(flam, "half", "I've the other! Tell HIM that!"))},
		face_shot(gladmane, 0.4, 2.3, 4.0, func() -> void:
			gladmane.express(&"smug", 0.0)
			say(gladmane, "sad", "Brothers. Breaks my heart. Thank you very much.")),
	])
	set_flag("vegas_hi")
	_fill(&"hall")
	you(-0.9, 13.4, 0.0, 0.0)
	_busy = false
	bark(guide, "So we get both halves. Easy.")


# --- the two halves ------------------------------------------------------------------------------------------------------------

var _half: Node3D
## Half a pass, held up in the light.
func _hold_up(side: String, at_: Vector3, yaw: float) -> void:
	_half = GameProps.make_vegas(&"vg_half")
	add_child(_half)
	for part: String in ["Left", "Right"]:
		(_half.find_child(part, true, false) as Node3D).visible = side == part or side == "both"
	_half.global_position = at_
	_half.rotation.y = yaw
	_half.scale = Vector3.ONE * 0.2
	_half.create_tween().tween_property(_half, "scale", Vector3.ONE * 1.1, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	snd("win", at_, 0.0)


func _play_cups() -> void:
	_busy = true
	mode = "game"
	var t: Vector2 = place.get("TABLE")
	put(guide, t.x - 3.9, t.y + 1.9, t.x, t.y - 0.5)
	if not _said.has("cups"):
		_said["cups"] = true
		you(t.x - 2.35, t.y + 1.75, t.x, t.y - 0.6)
		await film([
			face_shot(flim, 0.4, 2.2, 4.0, func() -> void:
				flim.express(&"grin", 0.0)
				say(flim, "rules", "My half's right here, friend! Just follow the pea.")),
			face_shot(guide, 1.35, 1.6, 2.4, func() -> void:
				guide.express(&"deadpan", 0.0)
				say(guide, "watch", "Watch his horn.")),
		], true)
	_busy = false
	cups.call("begin", flim)
	await cups.over
	set_flag("vegas_flim")
	await _his_half()


func _his_half() -> void:
	_busy = true
	_story().call("scene_begins", "vegas_flim")
	var t: Vector2 = place.get("TABLE")
	you(t.x - 1.0, t.y + 1.8, t.x, t.y)
	await film([
		face_shot(flim, -0.4, 2.1, 3.6, func() -> void:
			flim.express(&"oh", 0.0)
			say(flim, "caught", "Everypony cheats, friend. Nopony looks up.")),
		{"from": at(t.x + 0.4, t.y + 4.2, 1.9), "to": at(t.x + 0.3, t.y + 3.8, 1.9), "look": at(t.x - 0.5, t.y + 0.8, 1.7), "time": 3.4, "with_you": true, "fov": 44.0, "call": func() -> void:
			_hold_up("Left", at(t.x - 0.4, t.y + 1.2, 2.45), 0.15)
			your_face(&"grin", 0.0)
			guide.clip(&"idle")
			guide.express(&"grin", 0.1)},
	])
	_story().call("scene_seen", "vegas_flim")
	_got()


func _unseen(key: String) -> bool:
	return _story() != null and bool(_story().call("is_unseen", key))


## The game was closed in the middle of a scene there: this time it is seen to its end, before anything else.
func _where_it_stopped() -> void:
	if not (flag("vegas_told") and not flag("vegas_out")) and not ["vegas_flim", "vegas_flam", "vegas_rode", "vegas_last"].any(_unseen):
		return
	if _unseen("vegas_flim"):
		var t: Vector2 = place.get("TABLE")
		enter(&"arcade", t.x - 1.0, t.y + 1.8, t.x, t.y)
		put(guide, t.x - 3.9, t.y + 1.9, t.x, t.y - 0.5)
		await _his_half()
	if _unseen("vegas_flam"):
		enter(&"stage", float(place.get("STAGE_X")) + 14.9, float(place.get("STAGE_Z")) - 3.0, float(place.get("STAGE_X")), 9.0)
		await _bow()
		_got()
	if _unseen("vegas_rode"):
		await _the_photo()
	if _unseen("vegas_last"):
		await _last_bow()
	if flag("vegas_told") and not flag("vegas_out"):
		_busy = true
		enter(&"hall", -8.0, 6.8, -8.0, 4.0)
		await _con_done()
	quiet(false)
	hold_you(false)


func _got() -> void:
	if _half != null:
		_half.queue_free()
		_half = null
	your_face(&"neutral", 0.0)
	player.set_physics_process(true)
	mode = "free"
	_busy = false
	if flag("vegas_flim") and flag("vegas_flam"):
		bark(guide, _or("That's a whole pass! Yonder! Now!", "That's a whole pass. To the Yonder!"))
	else:
		bark(guide, "One half. Now his brother." if flag("vegas_flim") else "One half. Now the one with the hats.")


func _go_on() -> void:
	_busy = true
	mode = "game"
	var sx: float = place.get("STAGE_X")
	var sz: float = place.get("STAGE_Z")
	put(flam, sx + 17.0, sz - 3.2, sx + 15.0, sz - 3.0)
	you(sx + 14.9, sz - 3.0, sx + 17.0, sz - 3.2)
	put(guide, sx + 14.2, sz - 1.6, sx + 17.0, sz - 3.2)
	if not _said.has("show"):
		_said["show"] = true
		await film([
			face_shot(flam, 0.45, 2.3, 4.2, func() -> void:
				flam.express(&"worried", 0.0)
				say(flam, "walked", "Full house, and my star's walked out! Do you swing?")),
			face_shot(guide, -1.3, 1.6, 2.6, func() -> void:
				guide.express(&"grin", 0.0)
				say(guide, "swings", "She swings great.")),
			your_shot(1.3, 1.35, 1.8, func() -> void: your_face(&"oh", 1.6)),
		], true)
	put(flam, sx - 8.0, sz - 1.6, sx - 6.0, sz + 6.0)
	put(guide, sx + 20.6, sz - 3.4, sx + 6.0, sz - 6.0)
	_busy = false
	show.call("begin", flam, guide)
	await show.over
	_busy = true
	set_flag("vegas_flam")
	_story().call("scene_begins", "vegas_flam")
	await _bow()
	_got()


## The front row has it too. And then somepony says the thing nopony had thought of.
func _bow() -> void:
	var sx: float = place.get("STAGE_X")
	var sz: float = place.get("STAGE_Z")
	hold_you(false)
	if star != null:
		put(star, sx + 9.6, sz - 3.0, sx + 6.0, sz - 3.0)
		star.express(&"happy", 0.0)
	put(flam, sx + 3.4, sz - 2.8, sx + 2.0, sz + 8.0)
	put(guide, sx + 6.8, sz - 2.6, sx + 6.0, sz + 8.0)
	you(sx + 5.2, sz - 2.4, sx + 5.2, sz + 8.0)
	var shots: Array = [
		{"from": at(sx + 8.8, sz + 1.4, 2.7), "to": at(sx + 7.6, sz + 1.3, 2.6), "look": at(sx, sz + 5.0, 1.0), "time": 3.4, "with_you": true, "fov": 56.0, "call": func() -> void:
			show.call("_drops", at(sx + 2.0, sz + 1.5, 4.5), 90, 5.0)
			crowd.call("all", "laugh", 1.2, 0.05, at(sx, sz))
			snd("claps", at(sx, sz + 4.0), 0.0, 20.0)},
		{"from": at(sx + 5.2, sz + 2.1, 1.9), "to": at(sx + 5.2, sz + 1.8, 1.9), "look": at(sx + 6.0, sz - 2.6, 1.3), "time": 3.8, "with_you": true, "fov": 64.0, "call": func() -> void:
			show.call("end")
			hold_you(false)
			player.set_physics_process(false)
			flam.express(&"grin", 0.0)
			_hold_up("Right", at(sx + 4.3, sz - 2.0, 2.7), 0.0)
			say(flam, "wet", "They're soaked! They want it nightly!")},
	]
	if star != null:
		shots.append_array([
			face_shot(star, 0.5, 2.1, 4.0, func() -> void:
				star.express(&"shy", 0.0)
				say(star, "laughed", "They laughed WITH you. How'd you do that?")),
			face_shot(guide, -0.5, 2.0, 2.8, func() -> void:
				guide.express(&"deadpan", 0.0)
				say(guide, "wings", "Flitter. You have wings.")),
			face_shot(star, -0.4, 1.9, 3.2, func() -> void:
				star.express(&"oh", 0.0)
				after(0.9, func() -> void: say(star, "nopony", "...Nopony ever checked."))),
		])
	await film(shots)
	# (Skipped before the second of them, the act hung there still, over everything after.)
	show.call("end")
	_story().call("scene_seen", "vegas_flam")
	if star != null:
		set_flag("vegas_flitter")
		hint("Flitter would come home with you")
	_fill(&"stage")
	if star != null:
		put(star, sx + 9.6, sz - 3.0, sx + 6.0, sz + 6.0)


# --- the Wild Blue Yonder ---------------------------------------------------------------------------------------------------------

func _ride() -> void:
	_busy = true
	mode = "game"
	var last := night() == "last"
	put(guide, 1.6, -58.4, 0.0, -65.0)
	you(0.0, -58.2, 0.0, -65.0)
	hold_you(true)
	coaster.ready_up(guide, last)
	await film([
		{"from": at(-3.5, -62.7, 2.9) if last else at(-1.7, -57.4, 3.4), "to": at(-3.2, -62.7, 2.7) if last else at(-1.2, -58.6, 3.1), "look": at(0.2, -65.0, 1.9), "time": 3.4, "with_you": true, "fov": 56.0, "call": func() -> void:
			guide.express(&"grin", 0.0)
			say(guide, "on", _or("Backwards. My idea.", "Backwards. It wasn't my idea.") if last else _or("Four days, my tail. Hold on!", "Bar's down. That's that, then."))},
		coaster.shot(),
	], true)
	coaster.put_away()
	hush(1.0)
	place.call("set_power", 0.0 if flag("vegas_dark") else 1.0)
	place.call("set_night", _dusk())
	hold_you(true)
	if last:
		await _last_bow()
	else:
		await _the_photo()
	quiet(false)
	hold_you(false)


## Whoever was in the way of it.
func coaster_in_the_show() -> void:
	_fill(&"stage")
	guide.visible = true
	flam.visible = true
	flam.global_position = at(-46.0, -4.6)
	flam.face(at(-60.0, -8.0))
	flam.express(&"gasp", 0.0)
	flam.clip(&"idle", 0.0)
	say(flam, "and", "And for our NEXT act--")
	crowd.call("all", "up", 1.2)
	snd("gasp", at(-48.0, 4.0), 2.0, 20.0)


func coaster_in_the_hall() -> void:
	_fill(&"hall")
	guide.visible = true
	put(gladmane, -5.0, -3.2, -2.0, -14.0)
	gladmane.express(&"gasp", 0.0)
	gladmane.clip(&"idle", 0.0)
	after(0.75, func() -> void:
		gladmane.glide([at(-5.0, 1.8)], 0.35)
		say(gladmane, "slow", "Slow down, sugar! ...Thank you very much!"))
	after(2.1, func() -> void:
		show.call("_drops", at(-6.0, 14.4, 1.6), 40, 6.0)
		snd("crash", at(-7.0, 14.6, 1.0), -2.0, 14.0))
	crowd.call("all", "up", 1.2, 0.03, at(0.0, -20.0))
	snd("gasp", at(0.0, 0.0), 2.0, 20.0)


func coaster_goes_out() -> void:
	snd("claps", at(0.0, 30.0), -6.0, 20.0)
	guide.express(&"laugh", 0.1)
	say(guide, "bridge", _or("That's the BRIDGE!", "That's the bridge. That IS the bridge."))


func coaster_backwards(c: CoasterScript) -> void:
	for r: Array in BACKWARDS:
		if c.m > float(r[0]) and not _said.has(r[1]):
			_said[r[1]] = true
			var who: StageActor = gladmane if r[2] == "him" else guide
			if r[2] == "him":
				who.express(&"smug", 0.1)
			say(who, r[1], r[3])


## [how far along, take, who, what]
const BACKWARDS: Array = [
	[60.0, "bw1", "guide", "You can't see what's coming. It's better."],
	[126.0, "bw3", "guide", "...Is somepony behind us?"],
	[152.0, "bw4", "him", "That box is my VOICE, sugar!"],
	[186.0, "bw5", "guide", "He's STANDING. Nopony stands!"],
	[524.0, "bw2", "guide", "It went left. It always goes left now."],
]


var _print: MeshInstance3D
## Down in a cloud by the station; and what the camera saw.
func _the_photo() -> void:
	_busy = true
	set_flag("vegas_rode")
	_story().call("scene_begins", "vegas_rode")
	place.call("go", &"yonder")
	_fill(&"yonder")
	var pic: Node3D = place.get("picture")
	var pp: Vector2 = place.get("PICTURE")
	var out := pic.global_basis.z
	if _print == null:
		_print = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.96, 2.3)
		_print.mesh = q
		_print.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pic.add_child(_print)
		_print.position = Vector3(0, 2.2, 0.12)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var seen := coaster.photo()
	_print.visible = seen != null
	if seen != null:
		m.albedo_texture = seen
		_print.material_override = m
	var stand := pic.global_position + out * 3.0
	var o: Vector3 = place.get("O")
	var side := pic.global_basis.x
	you(stand.x - o.x - side.x * 0.8, stand.z - o.z - side.z * 0.8, pp.x, pp.y)
	put(guide, stand.x - o.x + side.x * 0.8, stand.z - o.z + side.z * 0.8, pp.x, pp.y)
	var mid := pic.global_position + Vector3(0, 2.2, 0)
	var shots: Array = [
		{"from": mid + out * 6.4 + Vector3(0, 0.7, 0) + side * 1.4, "to": mid + out * 5.6 + Vector3(0, 0.6, 0) + side * 1.1, "look": mid - Vector3(0, 0.4, 0), "time": 3.6, "with_you": true, "fov": 46.0, "call": func() -> void:
			guide.express(&"laugh", 0.0)
			say(guide, "again", _or("AGAIN! We're buying that one.", "I never want to do that again. Again?"))},
	]
	if seen != null:
		# The two of you; and then what is behind the two of you.
		shots.append({"from": mid + out * 2.6, "to": mid + out * 1.15 + side * 0.55 + Vector3(0, 0.35, 0), "look": mid, "look_to": mid + side * 0.55 + Vector3(0, 0.35, 0), "time": 5.4, "fov": 44.0, "sets": false})
	shots.append_array([
		face_shot(guide, 0.45, 2.0, 3.6, func() -> void:
			guide.express(&"happy", 0.0)
			after(0.7, func() -> void: guide.express(&"worried", 0.9))),
		face_shot(guide, 0.45, 2.0, 3.8, func() -> void:
			say(guide, "those", "Those two carry his every word. Let's give them some.")),
	])
	await film(shots)
	_story().call("scene_seen", "vegas_rode")
	_got_off("The hall. And not a word near Gladmane.")


## Under it he is as anypony is.
func _bald(on: bool) -> void:
	var hair := gladmane.body.find_child("Wear_vg_pomp", true, false) as Node3D
	if hair != null:
		hair.visible = not on
	gladmane.visible = gladmane.visible and on


func _got_off(text: String) -> void:
	player.set_physics_process(true)
	mode = "free"
	_busy = false
	bark(guide, text)


func _last_bow() -> void:
	_busy = true
	var again := _unseen("vegas_last")
	# (Seen the second time: it has been paid.)
	var pay := 0 if again else 20 * coaster.stars + 45 * coaster.bags
	set_flag("vegas_last")
	_story().call("scene_begins", "vegas_last")
	_story().call("owe", "vegas_last", pay)
	_homeward = true
	place.call("go", &"yonder")
	_fill(&"yonder")
	you(0.6, -57.6, 0.0, -48.0)
	put(guide, 2.2, -57.4, 0.0, -48.0)
	# (Skipped on the way: it is on your head all the same.)
	wear(&"vg_pomp")
	var his := GameProps.make_vegas(&"vg_car")
	add_child(his)
	his.visible = false
	var out: Object = CoasterScript.out_line()
	await film([
		# Where it goes when it goes left: in by the show, out by the front doors.
		{"time": 3.6, "setup": func() -> Dictionary:
			place.call("go", &"ride")
			his.visible = true
			gladmane.visible = true
			gladmane.stop()
			Folk.hair_at(gladmane.body)
			_bald(true)
			gladmane.express(&"gasp", 0.0)
			his.create_tween().tween_method(func(k: float) -> void:
				var x: Transform3D = out.call("at", 7.0 + k * 74.0)
				x.origin += place.get("O") as Vector3
				his.global_transform = x
				gladmane.global_transform = x * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.6, 0.35)), 0.0, 1.0, 3.6)
			return {"from": at(2.6, 63.0, 5.4), "to": at(3.0, 65.0, 6.0), "look_node": his, "look_height": 1.4, "fov": 58.0, "sets": false}, "call": func() -> void:
				snd("crash", at(0.0, 27.0), 4.0, 30.0)
				after(0.5, func() -> void: say(gladmane, "bye", "Thank you very MUUUCH!"))},
		{"setup": func() -> Dictionary:
			place.call("go", &"yonder")
			his.visible = false
			gladmane.visible = false
			return {}, "from": at(0.6, -51.4, 3.2), "to": at(0.6, -52.0, 3.0), "look": at(1.2, -58.0, 2.4), "time": 4.4, "with_you": true, "fov": 50.0, "call": func() -> void:
			guide.express(&"grin", 0.0)
			crowd.call("all", "up", 1.4)
			snd("claps", at(-9.0, -52.0), 0.0, 20.0)
			say(guide, "shut", "And that's it. It's shut.")},
		face_shot(guide, 0.45, 2.0, 3.6, func() -> void:
			guide.express(&"coy", 0.0)
			say(guide, "week", "It's been closing every week since I was a filly.")),
		your_shot(0.5, 1.9, 3.0, func() -> void:
			your_face(&"smug", 0.0)
			say(guide, "suits", "Keep the hair. It suits you.")),
	])
	his.queue_free()
	_bald(false)
	place.call("go", &"yonder")
	your_face(&"neutral", 0.0)
	_story().call("scene_seen", "vegas_last")
	if pay > 0:
		grant(pay)
	_story().call("owe", "vegas_last", 0)
	_got_off("Home? I'm all shook up.")


# --- the whispers, and Impossibly Rich ----------------------------------------------------------------------------------------------

func _far_apart() -> void:
	put(flim, ConScript.FLIM.x, ConScript.FLIM.y, -20.0, 8.0)
	put(flam, ConScript.FLAM.x, ConScript.FLAM.y, 20.0, 8.0)
	put(gladmane, 0.0, 7.6, 0.0, 16.0)
	for a: StageActor in [flim, flam]:
		a.express(&"angry", 0.0)
	con.begin()
	if not con.over.is_connected(_con_over):
		con.over.connect(_con_over)


func _con_over(won: bool) -> void:
	if won:
		# (What he says to it is worth hearing first.)
		_busy = true
		await secs(2.6)
		_con_done()


func _con_done() -> void:
	_busy = true
	mode = "game"
	set_flag("vegas_told")
	nopony_but_guests()
	put(flim, -9.4, 4.2, -7.0, 4.2)
	put(flam, -6.8, 4.2, -9.0, 4.2)
	you(-8.0, 6.8, -8.0, 4.0)
	put(guide, -6.0, 7.0, -8.0, 4.0)
	await film([
		{"from": at(-10.9, 8.4, 2.0), "to": at(-10.5, 8.0, 1.9), "look": at(-7.7, 4.7, 1.25), "time": 6.0, "with_you": true, "fov": 46.0, "call": func() -> void:
			flim.express(&"worried", 0.0)
			flam.express(&"worried", 0.0)
			after(0.4, func() -> void: say(flim, "toldme", "He told me you called me a mouthpiece."))
			after(3.2, func() -> void: say(flam, "toldme", "He told ME I couldn't sell a heat lamp to a yak!"))},
		{"from": at(-5.6, 6.0, 1.6), "to": at(-5.8, 5.8, 1.6), "look": at(-8.2, 4.2, 1.35), "time": 2.6, "fov": 44.0, "call": func() -> void:
			flim.express(&"deadpan", 0.4)
			flam.express(&"deadpan", 0.4)
			after(0.6, func() -> void: say(flam, "sell", "...I sold NINE."))},
		# (To you, not to his brother: from between them the lens was in Flam's ear.)
		{"from": at(-8.35, 6.1, 1.5), "to": at(-8.45, 5.95, 1.5), "look": at(-9.35, 4.3, 1.4), "time": 4.2, "fov": 40.0, "call": func() -> void:
			flim.face(player.global_position)
			say(flim, "brags", "He only brags behind that door. To money.")},
		face_shot(guide, -0.45, 2.0, 3.4, func() -> void:
			guide.express(&"coy", 0.0)
			say(guide, "money", "How impossibly rich do you need her?")),
	], true)
	await _impossibly_rich()


func nopony_but_guests() -> void:
	for a: StageActor in [flim, flam, gladmane, star]:
		if a != null:
			a.stop()
			a.visible = false


func _impossibly_rich() -> void:
	wear(&"ga_gown", Color("8a4fd0"))
	wear(&"ga_bodice", Color("8a4fd0"))
	wear(&"ga_boa", Color("4aa0f0"))
	wear(&"vg_shades")
	wear(&"vg_wig")
	guide.visible = false
	var g := gladmane
	var stand: Vector3 = place.call("office", -0.6, 0.9)
	ranch.call("_place_player", place.call("office", 0.9, 0.6, 0.05), 0.0)
	visuals().global_basis = place.call("office_basis") as Basis * Basis(Vector3.UP, PI * 0.5)
	hold_you(true)
	visuals().global_basis = place.call("office_basis") as Basis * Basis(Vector3.UP, PI * 0.5)
	g.visible = true
	g.stop()
	g.global_position = stand
	g.face(player.global_position)
	g.clip(&"idle")
	await film([
		{"from": place.call("office", 0.1, 3.5, 1.3), "to": place.call("office", 0.2, 3.7, 1.8), "look": place.call("office", 0.35, 0.7, 0.75), "look_to": place.call("office", 0.3, 0.7, 1.45), "time": 4.4, "fov": 56.0, "with_you": true, "call": func() -> void:
			snd("win", player.global_position, -6.0)
			after(0.8, func() -> void: say(g, "rich", "Miss... Impossibly Rich, is it?"))},
		face_shot(g, 0.45, 2.1, 4.2, func() -> void:
			g.express(&"smug", 0.0)
			say(g, "secret", "Sit anywhere. You want to know how it's done?")),
	], true)
	brag.begin()
	await brag.over
	await _he_finds_it()


## He has found the button. He could not be better pleased with himself.
func _he_finds_it() -> void:
	var g := gladmane
	var mic := GameProps.make_vegas(&"vg_mic")
	add_child(mic)
	mic.global_position = place.call("office", 0.3, 1.0, 6.0)
	g.stop()
	g.global_position = place.call("office", 0.5, 0.6)
	g.face(place.call("office", 0.7, -2.4))
	g.clip(&"idle")
	brag.dim(0.25)
	var rim: Vector3 = place.call("office", 0.3, 3.6)
	await film([
		{"from": place.call("office", 2.0, -2.0, 1.9), "to": place.call("office", 1.8, -1.9, 1.75), "look": place.call("office", 1.05, -0.95, 1.25), "time": 2.6, "fov": 40.0, "with_you": true, "call": func() -> void:
			snd("buzz", player.global_position, 0.0)},
		face_shot(g, 0.4, 2.0, 3.8, func() -> void:
			g.express(&"deadpan", 0.0)
			after(0.5, func() -> void:
				g.express(&"laugh", 0.2)
				say(g, "button", "A hoof on the button! Oh, that's GOOD."))),
		{"from": place.call("office", -1.5, -0.6, 1.75), "to": place.call("office", -1.3, -0.5, 1.75), "look": place.call("office", 0.45, 0.65, 1.75), "time": 6.4, "fov": 60.0, "call": func() -> void:
			mic.create_tween().tween_property(mic, "global_position", place.call("office", 0.45, 0.02, 1.95), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			g.express(&"smug", 0.0)
			after(0.7, func() -> void: say(g, "so", "So what? Who'd believe you?"))
			after(3.2, func() -> void: say(g, "mic", "I LIED TO THE BOTH OF 'EM! UH-HUH!"))},
		{"time": 4.6, "setup": func() -> Dictionary:
			put(flim, -1.6, 8.6, -4.0, 12.0)
			put(flam, 1.2, 8.8, 4.0, 12.0)
			crowd.call("clear")
			for r: Array in [[0, 7.4, 1.8], [1, 8.3, 4.6], [2, -6.6, 9.6], [3, -8.0, 7.0], [4, 5.4, 9.6], [5, 7.6, -5.4], [6, -4.6, 13.2], [7, -10.4, 1.8], [8, 3.6, 13.8]]:
				crowd.call("stand", r[0], r[1], r[2], Vector2(rim.x - (place.get("O") as Vector3).x, rim.z - (place.get("O") as Vector3).z))
			for a: StageActor in [flim, flam]:
				a.express(&"gasp", 0.0)
			return {"from": at(-7.0, 14.8, 4.6), "to": at(-6.0, 13.8, 4.2), "look": at(0.0, 5.0, 1.6), "fov": 58.0}, "call": func() -> void:
				snd("gasp", at(0.0, 6.0), 4.0, 20.0)
				after(2.2, func() -> void:
					flim.face(flam.global_position)
					flam.face(flim.global_position))},
		{"from": at(2.6, -0.4, 5.8), "to": at(3.0, -1.6, 6.0), "look": rim + Vector3(0, 1.0, 0), "time": 4.4, "fov": 40.0, "call": func() -> void:
			g.global_position = place.call("office", 0.3, 3.0)
			g.face(at(0.0, 0.0))
			g.express(&"oh", 0.2)
			after(1.2, func() -> void: say(g, "on", "...This thing's on?"))},
	], true)
	mic.queue_free()
	brag.end(false)
	brag.put_away()
	undress()
	await _down_it_comes()


## All of them on the ropes. (Told once it has been seen: closed anywhere from "vegas_told" on, it is seen from there again.)
func _down_it_comes() -> void:
	nopony_but_guests()
	put(flim, -3.0, 10.4, 0.0, 0.0)
	put(flam, 3.0, 10.4, 0.0, 0.0)
	put(guide, -5.4, 10.0, 0.0, 0.0)
	you(5.6, 10.0, 0.0, 0.0)
	hold_you(true)
	var was := statue.transform
	var ropes := _ropes()
	var falls := [null]
	await film([
		{"from": at(-9.0, 13.6, 2.6), "to": at(-8.0, 13.0, 2.6), "look": at(0.0, 2.0, 4.2), "time": 5.0, "with_you": true, "fov": 60.0, "call": func() -> void:
			after(0.2, func() -> void: say(flim, "all", "All together, brother?"))
			after(1.9, func() -> void:
				var tw := statue.create_tween()
				falls[0] = tw
				tw.tween_property(statue, "rotation:x", 0.16, 0.45)
				tw.tween_property(statue, "rotation:x", 0.05, 0.3)
				tw.tween_property(statue, "rotation:x", 1.65, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(statue, "position", Vector3(0, 0.9, 5.4), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(func() -> void:
					ropes.queue_free()
					Cinematic.shared(get_tree()).kick(0.5)
					snd("crash", at(0.0, 6.0), 4.0, 20.0)
					show.call("_drops", at(0.0, 4.0, 1.4), 90, 8.0)
					crowd.call("all", "up", 1.2)))},
		{"from": at(3.4, 16.4, 1.7), "to": at(3.0, 16.0, 1.7), "look": at(-0.4, 20.6, 1.2), "time": 2.6, "fov": 50.0, "call": func() -> void:
			gladmane.visible = true
			gladmane.global_position = at(-4.4, 17.0)
			gladmane.face(at(0.0, 23.0))
			gladmane.express(&"worried", 0.0)
			gladmane.clip(&"trot", 0.0)
			gladmane.glide([at(0.0, 21.6), at(0.0, 24.0)], 2.6)},
		{"time": 5.2, "setup": func() -> Dictionary:
			gladmane.visible = false
			put(flim, -15.0, 6.3, -9.0, 5.6)
			put(flam, -15.0, 4.7, -9.0, 5.6)
			flim.express(&"grin", 0.0)
			flam.express(&"grin", 0.0)
			return {"from": at(-9.6, 6.6, 1.9), "to": at(-10.2, 6.4, 1.85), "look": at(-15.2, 5.5, 1.6), "fov": 44.0}, "call": func() -> void:
				after(0.2, func() -> void: say(flim, "left1", "Mares and gentlecolts! Gladmane..."))
				after(2.6, func() -> void: say(flam, "left2", "...has left the buildin'!"))},
		face_shot(guide, 0.45, 2.0, 4.4, func() -> void:
			guide.express(&"worried", 0.0)
			say(guide, "wall", "There was a light on. Behind that poster.")),
	])
	# (Skipped with him half over, he went on falling, and the ropes were there for good.)
	if falls[0] != null:
		(falls[0] as Tween).kill()
	if is_instance_valid(ropes):
		ropes.queue_free()
	statue.transform = was
	statue.visible = false
	set_flag("vegas_out")
	set_flag("vegas_box")
	_fill(&"hall")
	you(-8.0, 3.0, -16.0, -9.0)
	hold_you(false)
	hint("The brothers gave you his box")
	_got_off("You go. I'll watch the door.")


func _ropes() -> Node3D:
	var on := Node3D.new()
	on.name = "Ropes"
	add_child(on)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d9b27a")
	for x: float in [-3.0, 3.0]:
		var a := at(x, 9.8, 1.0)
		var b := at(0.0, 0.3, 5.4)
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.045
		c.bottom_radius = 0.045
		c.height = a.distance_to(b)
		c.radial_segments = 6
		mi.mesh = c
		mi.material_override = m
		on.add_child(mi)
		mi.look_at_from_position((a + b) * 0.5, b)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	return on


## One stand for the two of them. It did not take long.
func _one_podium() -> void:
	statue.visible = false
	var s: Vector2 = place.get("STAND_FLIM")
	put(flim, s.x + 0.6, s.y + 0.8, -4.0, 6.0)
	put(flam, s.x + 0.6, s.y - 0.8, -4.0, 5.0)
	(place.get("leak") as OmniLight3D).light_energy = 0.0 if flag("vegas_dark") else 2.2


# --- the switch -----------------------------------------------------------------------------------------------------------------------

func _pull() -> void:
	_busy = true
	mode = "game"
	you(0.0, -108.3, 0.0, -112.0)
	hold_you(true)
	var box := (place.call("group", &"back") as Node).find_child("Breaker", true, false) as Node3D
	var lever := box.find_child("Lever", true, false) as Node3D
	var hum := loop("hum", -14.0)
	await film([
		{"from": at(-3.5, -106.9, 2.3), "to": at(-3.2, -107.1, 2.2), "look": at(0.1, -110.6, 1.9), "time": 3.0, "with_you": true, "fov": 50.0, "call": func() -> void:
			after(0.9, func() -> void:
				lever.create_tween().tween_property(lever, "rotation:x", 2.3, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				after(0.33, func() -> void:
					snd("clank", player.global_position, 4.0)
					hum.stop()))},
		{"from": at(9.0, -97.0, 3.4), "to": at(8.0, -96.0, 3.8), "look": at(-6.0, -110.0, 3.0), "time": 5.0, "fov": 62.0, "call": func() -> void:
			snd("dark", at(0.0, -108.0), 0.0, 20.0)
			create_tween().tween_method(func(k: float) -> void: place.call("set_power", k), 1.0, 0.0, 2.2)
			_let_out()},
		{"time": 7.0, "setup": func() -> Dictionary:
			place.call("go", &"ride")
			place.call("set_power", 1.0)
			return {"from": at(-20.0, 150.0, 26.0), "to": at(-30.0, 158.0, 32.0), "look": at(20.0, 0.0, 14.0), "look_to": at(60.0, 0.0, 34.0), "fov": 62.0, "sets": false}, "call": func() -> void:
				after(0.8, func() -> void: snd("dark", at(0.0, 100.0, 20.0), 4.0, 60.0, 0.7))
				create_tween().tween_method(func(k: float) -> void: place.call("set_power", k), 1.0, 0.0, 3.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				_goes_home()},
	])
	hum.queue_free()
	if _trail != null:
		_trail.queue_free()
		_trail = null
	place.call("set_power", 0.0)
	set_flag("vegas_dark")
	_let_out_already()
	_finish(_or("Everything's out! ...What did you DO?", "Everything's out. ...What did you do?"))


## As the switch left it: skipped, or loaded since, they were all full again.
func _let_out_already() -> void:
	for mmi: MultiMeshInstance3D in place.get("jars"):
		mmi.multimesh.visible_instance_count = 0
	var box := (place.call("group", &"back") as Node).find_child("Breaker", true, false)
	(box.find_child("Lever", true, false) as Node3D).rotation.x = 2.3


## Out of the jars, one after another, and up.
func _let_out() -> void:
	for mmi: MultiMeshInstance3D in place.get("jars"):
		var mm := mmi.multimesh
		create_tween().tween_method(func(k: float) -> void: mm.visible_instance_count = roundi(mm.instance_count * k), 1.0, 0.0, 3.6)
	for k in 5:
		var c := CPUParticles3D.new()
		c.amount = 40
		c.lifetime = 2.4
		c.one_shot = true
		c.explosiveness = 0.3
		c.direction = Vector3.UP
		c.spread = 14.0
		c.initial_velocity_min = 1.5
		c.initial_velocity_max = 4.0
		c.gravity = Vector3(0, 1.0, 0)
		var b := SphereMesh.new()
		b.radius = 0.09
		b.height = 0.18
		b.radial_segments = 8
		b.rings = 5
		c.mesh = b
		c.material_override = CupsScript.lit((place.get("HUES") as Array)[k])
		add_child(c)
		c.global_position = at(-12.0 + 6.0 * k, -110.0, 1.4)
		c.emitting = true
		c.finished.connect(c.queue_free)


var _trail: Node3D
## Over the roofs, and away east, where they came from.
func _goes_home() -> void:
	_trail = Node3D.new()
	add_child(_trail)
	_trail.global_position = at(150.0, -30.0, -30.0)
	var all: Array[Color] = []
	all.assign(place.get("HUES"))
	(load("res://world/cloud_shift.gd") as GDScript).call("arc", _trail, all, 146.0, 1.7, 4.6, true)


func _leave_it() -> void:
	_busy = true
	mode = "game"
	you(0.0, -91.6, 0.0, -86.0)
	hold_you(true)
	await film([
		{"from": at(0.0, -106.6, 2.2), "to": at(0.0, -108.2, 2.4), "look": at(0.0, -91.0, 1.6), "time": 4.6, "with_you": true, "fov": 50.0, "call": func() -> void:
			var hum := loop("hum", -14.0)
			after(4.4, hum.queue_free)
			hum.create_tween().tween_callback(hum.queue_free).set_delay(5.0)},
	])
	set_flag("vegas_cut")
	set_val("vegas_paid", _day)
	_finish("Anything?")


func _finish(text: String) -> void:
	set_flag("vegas_done")
	_homeward = true
	hold_you(false)
	var p: Vector2 = place.get("BEHIND")
	enter(&"hall", p.x + 2.6, p.y + 1.4, 0.0, 6.0)
	put(guide, p.x + 4.6, p.y + 0.4, p.x + 3.0, p.y + 1.6)
	grant(BITS)
	_got_off(text)
	after(3.4, func() -> void:
		if place.get("room") == &"hall" and mode == "free":
			bark(flim, "Candles! By candlelight, brother!" if flag("vegas_dark") else "Your cut, friend. Every third day.", 3.0))
	after(6.6, func() -> void:
		if mode == "free":
			bark(guide, "Balloon's out front. Ready when you are."))


## Every third day, for as long as those lights are on.
func _cut_comes() -> void:
	if not flag("vegas_cut") or flag("heist_end") or _day - int(val("vegas_paid", _day)) < EVERY or _phase >= NIGHT:
		return
	set_val("vegas_paid", _day)
	(ranch.get("_economy") as Object).call("grant", 100)
	hint("+100 bits, in an envelope with a sun on it")


var _line: MeshInstance3D
## Over the western hills, all night: somepony has the lights on.
func _far_lights() -> void:
	var on := flag("vegas_done") and not flag("vegas_dark") and not flag("heist_end") and _phase >= NIGHT
	if not on:
		if _line != null:
			_line.visible = false
		return
	if _line == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const N := 40
		for i in N:
			for v: Array in [[0, i], [1, i], [0, i + 1], [0, i + 1], [1, i], [1, i + 1]]:
				var u := float(v[1]) / N
				st.set_color(Color(1.0, 0.62, 0.34, 0.42 * pow(sin(PI * u), 1.6) * (1.0 - v[0])))
				st.add_vertex(Vector3(0, 95.0 * v[0], (u - 0.5) * 620.0))
		_line = MeshInstance3D.new()
		_line.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		_line.material_override = m
		_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_line)
		_line.global_position = Vector3(-560.0, 18.0, 0.0)
	_line.visible = true


# --- the Gladmane contest -----------------------------------------------------------------------------------------------------------------

func _contest() -> void:
	_busy = true
	mode = "game"
	await contest.run()
	set_flag("vegas_contest")
	_homeward = true
	_got_off("Second! The real one came third.")


# --- coming home with you ---------------------------------------------------------------------------------------------------

func _give_her() -> void:
	if _busy or bool(place.get("inside")) or mode != "" or Cinematic.is_playing():
		return
	if is_yours(STAR) or is_sent(STAR):
		set_flag("vegas_hers")
		return
	var hunt: Object = ranch.get("hunt")
	var spawner: Object = ranch.get("spawner")
	if hunt == null or spawner == null or not bool((hunt.get("beam") as Object).call("has_follow_room")):
		return
	var data := load("res://data/ponies/%s.tres" % STAR) as PonyData
	if not PonyVisuals.at_hand(data):
		return
	var g: Node3D = spawner.call("spawn_guest", data, {}, player.global_position + Basis(Vector3.UP, visuals().global_rotation.y) * Vector3(1.8, 0.1, -1.1), 4.0)
	if g == null:
		return
	set_flag("vegas_hers")
	Bark.pop(g, "I flew. It's much quicker.", 3.0, STAR)
	(func() -> void: hunt.call("_win", g)).call_deferred()


# --- every frame ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_t += delta
	if _aloft.is_valid():
		_aloft.call(delta)
		_seat()
	var inside: bool = place.get("inside")
	if not inside:
		if guide != null and guide.visible and mode == "" and _far(guide.global_position) < 9.0 and not Cinematic.is_playing():
			turn(guide, player.global_position, 1.0 - exp(-6.0 * delta))
			if not _said.has("road") and int(val("vegas_day", -9)) != _day:
				_said["road"] = true
				guide.express(&"grin", 0.1)
				bark(guide, _or("You! The Yonder closes this week. I need a second!", "There's a coaster closing. It seats two. Coming?"))
		return
	if _busy or Cinematic.is_playing() or mode != "free":
		return
	if con.on and con.round_ >= ConScript.ROUNDS.size():
		return
	_walk_along(delta)
	_passing()
	_lively(delta)
	if not con.on:
		_gossip()
	var d: Array = place.call("door_here")
	if place.get("room") == &"back" and not _chosen():
		return
	if not d.is_empty():
		var v: Vector4 = d[2]
		enter(d[0], v.x, v.y, v.z, v.w)


## What they say as you go by, once a night each.
func _passing() -> void:
	if star != null and star.visible and place.get("room") == &"hall" and not flag("vegas_flitter") and star.global_position.distance_to(player.global_position) < 5.0:
		_once("star", star, "I quit. They laughed at me.")
	match place.get("room") as StringName:
		&"arcade":
			if not flag("vegas_flim") and flim.global_position.distance_to(player.global_position) < 8.0:
				_once("flim", flim, "Step up! Find the pea, win the pass!")
		&"stage":
			if not flag("vegas_flam") and flam.global_position.distance_to(player.global_position) < 9.0:
				_once("flam", flam, "You there! Can you swing?")
		&"yonder":
			if near(0.0, -57.0) < 9.0 and not (flag("vegas_flim") and flag("vegas_flam")):
				_once("line", crowd.get("who")[0], "Back of the line! We've been here since Tuesday.")


## What the others have to say, if you stop by them: [which of them, what].
const GOSSIP := {
	&"port": [[0, "We came for the weekend. What month is it?"]],
	&"hall": [[0, "I'm up two bits! I'm down four hundred."], [2, "The nachos are free. The soup isn't."], [4, "I came on vacation. I work here now."], [5, "Is it night out? They took the clocks."]],
	&"arcade": [[0, "It's about to pay. It's been about to since spring."], [2, "Shh. I'm winning."], [3, "It wants a fifth hoof."]],
	&"yonder": [[3, "I'm holding a place for my grandson. And his."]],
}
## Once the brothers have the place: "Friendship University" (S8E16). It costs nothing to join. The worksheets do.
const GOSSIP_AFTER := {
	&"hall": [[0, "Friendship U! In HALF the time!"], [2, "It's free. The worksheets aren't."], [4, "I majored in Sharing. Got a bit?"], [5, "One more worksheet and I'm a friend."]],
}
var _next_bit := 2.0
## None of them stands like a post: somepony shifts, looks up at the lights, laughs; the one on the dance machine dances.
func _lively(delta: float) -> void:
	_next_bit -= delta
	var who: Array = crowd.get("who")
	if place.get("room") == &"arcade" and int((_t - delta) / 0.55) != int(_t / 0.55):
		Crowd.manner(who[3], ["left", "right", "left", "up"][int(_t / 0.55) % 4], 0.5)
	if _next_bit > 0.0:
		return
	_next_bit = randf_range(0.9, 2.2)
	var still := who.filter(func(n: Node3D) -> bool: return n.visible and Crowd.anim(n) != null and Crowd.anim(n).current_animation == &"idle" and n != who[3])
	if not still.is_empty():
		Crowd.manner(still.pick_random(), ["up", "left", "right", "laugh"].pick_random(), randf_range(0.8, 1.4))


func _gossip() -> void:
	for r: Array in (GOSSIP_AFTER if flag("vegas_done") and GOSSIP_AFTER.has(place.get("room")) else GOSSIP).get(place.get("room"), []):
		var n: Node3D = crowd.get("who")[r[0]]
		if n.visible and n.global_position.distance_to(player.global_position) < 3.4:
			_once("g_%s%d" % [place.get("room"), r[0]], n, r[1])


func _once(key: String, who: Node3D, text: String) -> void:
	if not _said.has(key):
		_said[key] = true
		bark(who, text)


## She comes along, a little behind, and not through the fountain or you.
func _walk_along(delta: float) -> void:
	if guide == null or not guide.visible or con.on:
		if guide != null and guide.visible:
			guide.clip(&"idle")
		return
	if place.get("room") in [&"stage", &"arcade"] and guide.global_position.distance_to(player.global_position) < 9.0:
		guide.clip(&"idle")
		turn(guide, player.global_position, 1.0 - exp(-5.0 * delta))
		return
	var to := player.global_position - guide.global_position
	to.y = 0.0
	var gap := to.length()
	if gap > (2.6 if guide.anim.current_animation == &"trot" else 4.2):
		var way := to.normalized()
		if place.get("room") == &"hall":
			var off := guide.global_position - at(0, 0)
			off.y = 0.0
			if off.length() < 5.6 and way.dot(off) < 0.0:
				var side := Vector3(-off.z, 0, off.x).normalized()
				way = side if side.dot(way) >= 0.0 else -side
		var p := guide.global_position + way * minf(7.4, 2.0 * gap) * delta
		p.y = lerpf(p.y, float(place.call("ground", p.x, p.z)), 1.0 - exp(-14.0 * delta))
		guide.global_position = p
		guide.rotation.y = lerp_angle(guide.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-8.0 * delta))
		guide.clip(&"trot")
	else:
		guide.clip(&"idle")
		turn(guide, player.global_position, 1.0 - exp(-5.0 * delta))
