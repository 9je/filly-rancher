extends Node3D
## THE CUTIE MARK CRUSADERS (2026-12-25; docs/SHOW_MOMENTS.md "The Crusaders"). Something light that is there every day,
## somewhere else each time: Apple Bloom, Sweetie Belle and Scootaloo have a new job, sure to be the one, and rope you in.
## It is never the one.
##
## THE DAY   From Day 2 till the last stretch, one of the attempts in world/crusade_jobs.gd at its own place, by day. Their
##           call is heard from a way off. E joins in; 20 to 45 s; it always ends, whatever you do or do not press, and it
##           goes wrong by itself. Walk off and they wait for you. E again plays it again.
## AFTER     What it did lies there till dark, and so do they.
## BOARD     A picture for each on the board by their wagon, crossed out when it has been tried. 3, 6 and all of them pay.
## THE BOX   Once, late, a present from Sunny Acres stands there instead: a job, and "you will not need a mark". Take it away
##           from them, or do not (BOX, below). Nopony says why.
## WHO       A filly you sent is not in it, ever; the others go on. One of them. Then the wagon, and nopony. The one at your
##           heels is with you, not with them. There is never two of her (stage_actor.gd only_one).
##
## In the story: cmc_day, cmc_job (today's), cmc_over (the day it was last played out), cmc_done ([ids] crossed out),
## cmc_paid (3, 6, 9), cmc_box ("" , "kept" you took it from them, "took" they took the job), cmc_box_day.

const Steps := preload("res://systems/steps.gd")
const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const ReaderScript := preload("res://systems/reader.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const SolidScript := preload("res://world/appleloosa.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const BarkScript := preload("res://ui/bark.gd")
const Jobs := preload("res://world/crusade_jobs.gd")
const PinScript := preload("res://world/rainboom_play.gd")
const ClearShotScript := preload("res://systems/clear_shot.gd")

const CREW: Array[StringName] = [&"applebloom", &"sweetiebelle", &"scootaloo"]
const FIRST_DAY := 1
const NEAR := 78.0
const FAR := 100.0
const JOIN := 4.2
## This far from where somepony's story is today.
const ROOM := 24.0
## You have gone off in the middle of it: this far, this long.
const LEFT := 24.0
const LEFT_FOR := 5.0
## An attempt never lasts longer than this.
const MOST := 62.0
const PAYS := {3: 60, 6: 120, 9: 300}
const JOINED := 15
## A present, on the first morning from Day 11 with this many crossed out.
const BOX_DAY := 10
const BOX_AFTER := 5
const BOX_PAY := 150
const SUN_PAY := 20
const CALL_EVERY := 13.0
const CallsYou := preload("res://world/calls_you.gd")

enum { CLOSED, WAIT, PLAY, WRONG, OVER, BOX }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var pay := Callable()
var state := CLOSED
## In the middle of one: E is theirs (ranch.gd).
var busy: bool:
	get: return state in [PLAY, WRONG, BOX] and _box_near()
var job: Jobs.Job
var crew: Array[StageActor] = []
var us := 0

var _day := -1
var _phase := -1
var _root: Node3D
var _left: Node3D
var _board: Node3D
var _wagon: Node3D
var _cue: Decal
var _asked := {}
var _kept := {}
var _call_t := 4.0
var _calls := 0
var _t := 0.0
var _away := 0.0
var _wrong_t := 0.0
var _box: Box
var _spare: Array[StringName] = []
## What stands about there, to look past it.
var _shot: ClearShotScript


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Crusaders"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	set_process(false)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _var(key: String, otherwise: Variant) -> Variant:
	return _story().call("get_var", key, otherwise)


func done() -> Array:
	return _var("cmc_done", [])


func box() -> String:
	return str(_var("cmc_box", ""))


## Who is left of them.
func left() -> Array[StringName]:
	var gone: Array = ranch.call("_not_in_the_wild") if ranch.has_method("_not_in_the_wild") \
			else ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	var ids := gone.map(func(s: Variant) -> StringName: return StringName(str(s)))
	return CREW.filter(func(id: StringName) -> bool: return not ids.has(id))


func live() -> Array[StageActor]:
	var out: Array[StageActor] = []
	for a: Variant in crew:
		if is_instance_valid(a):
			out.append(a)
	return out


## Walking behind you, or in your hold: she is with you today.
func _with_you(id: StringName) -> bool:
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p != null and p.at_your_heels() and p.get_data() != null and StringName(p.get_data().id) == id:
			return true
	return false


func g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func _flat(at: Vector3) -> float:
	return Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()


# --- which, and where --------------------------------------------------------------------------------------------------

## The day's job, picked once: round the list from yesterday's, whether she joined in or not, those not tried yet before the
## others; its place open and nopony else's today.
func today(day: int) -> StringName:
	var s := _story()
	if int(s.call("get_var", "cmc_day", -1)) == day:
		return StringName(str(s.call("get_var", "cmc_job", "")))
	var tried: Array = done()
	var was := str(s.call("get_var", "cmc_job", ""))
	var best := ""
	var from := Jobs.ORDER.find(was)
	# (Untried on free ground, tried on free ground; and only then on ground that somepony's story has.)
	for pass_: int in 4:
		for k in range(1, Jobs.ORDER.size() + 1):
			var id: String = Jobs.ORDER[(from + k) % Jobs.ORDER.size()]
			if id == was or not _place_open(id) or pass_ % 2 == 0 and tried.has(id) or pass_ < 2 and _taken(id):
				continue
			best = id
			break
		if best != "":
			break
	s.call("set_var", "cmc_day", day)
	s.call("set_var", "cmc_job", best)
	return StringName(best)


func _place_open(id: String) -> bool:
	var zone: StringName = Jobs.PLACES[id].get("zone", &"")
	return zone == &"" or not ranch.has_method("is_region_open") or bool(ranch.call("is_region_open", zone))


## Somepony's story has that ground today, all of it.
func _taken(id: String) -> bool:
	return _spots(id).is_empty()


## Where it can be today, the best first.
func _spots(id: String) -> Array:
	var next: Array = ranch.call("valley_next") if ranch.has_method("valley_next") else []
	return (Jobs.PLACES[id].spots as Array).filter(func(s: Array) -> bool:
		return next.is_empty() or Vector2((next[0] as Node3D).global_position.x, (next[0] as Node3D).global_position.z).distance_to(s[0]) > ROOM)


func _on_sand() -> bool:
	return ranch.has_method("on_the_beach") and bool(ranch.call("on_the_beach"))


## The spot of it: the beach has one of its own, for whoever is out there that day. Once they stand there, there they stay.
func _at(id: StringName) -> Array:
	var p: Dictionary = Jobs.PLACES[String(id)]
	if p.has("beach") and _on_sand():
		var o: Vector3 = (ranch.get("_beach") as Object).get("o")
		return [Vector2(o.x, o.z) + (p.beach as Vector2), p.beach_yaw]
	var all := _spots(String(id))
	if all.is_empty():
		all = p.spots
	var clear := all.filter(func(s: Array) -> bool:
		return _flat(Vector3(s[0].x, 0, s[0].y)) <= NEAR and _bare(s[0]))
	# (Rather where nopony lives: some of the valley's have their place on the same open ground.)
	for s: Array in clear:
		if not _lived_in(s[0]):
			return s
	return clear[0] if not clear.is_empty() else []


func _lived_in(at: Vector2) -> bool:
	return get_tree().get_nodes_in_group(&"pony_body").any(func(n: Node) -> bool:
		var p := n as Node3D
		return p != null and p.is_visible_in_tree() and Vector2(p.global_position.x, p.global_position.z).distance_to(at) < 6.5)


## Nothing solid of anypony's stands there (what a story leaves lying about is on no map).
func _bare(at: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = 4.5
	# (From 0.25 m up: the deck of the recital's stage is 0.4, and from 0.7 it was not seen.)
	c.height = 2.05
	q.shape = c
	q.transform = Transform3D(Basis(), g(at.x, at.y, 1.275))
	q.collision_mask = LayersScript.PROPS
	# (The valley's own things are on the map, and it was chosen by that.)
	return not player.get_world_3d().direct_space_state.intersect_shape(q, 8).any(func(h: Dictionary) -> bool:
		return not (h.collider is CharacterBody3D) and not String((h.collider as Node).get_path()).contains("/Rnl/"))


func _open() -> bool:
	if _day < FIRST_DAY or _phase > WorldStateScript.Phase.DUSK or _last_stretch():
		return false
	# (At dusk they pack up, the nights they camp.)
	var camp: Variant = ranch.get("_camp")
	return _phase < WorldStateScript.Phase.DUSK or not camp is Node or not bool((camp as Node).call("due", _day, _phase))


## Tumble has gone up: nopony plays any more.
func _last_stretch() -> bool:
	return bool(_story().call("has_flag", "tumble_gone"))


func _free() -> bool:
	if player == null or Cinematic.is_playing():
		return false
	if ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
		return false
	if ranch.has_method("mid_story") and state not in [PLAY, WRONG] and bool(ranch.call("mid_story")):
		return false
	if ranch.has_method("_no_other_menu_open") and not bool(ranch.call("_no_other_menu_open")):
		return false
	var people: Object = ranch.get("people")
	return people == null or not bool(people.call("is_talking"))


# --- the clock's word --------------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or not player.is_inside_tree():
		return
	if state in [PLAY, WRONG]:
		return
	if state != CLOSED and (not _open() or str(_var("cmc_job", "")) != String(job.id) or int(_var("cmc_day", -1)) != day or _flat(job.here()) > FAR):
		_send_home()
		return
	if state == CLOSED:
		# (Nor a set, and three fillies, on the grass of a game you are at: 2026-12-26.)
		if not _open() or ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
			return
		var id := today(day)
		# (Out on the beach there is one job, wherever they meant to be today, unless it has been done.)
		if _on_sand() and int(_var("cmc_over", -1)) != day:
			id = &"glider"
			_story().call("set_var", "cmc_job", "glider")
		if id == &"":
			return
		var p := _at(id)
		if p.is_empty() or Cinematic.is_playing() or _busy_elsewhere() or not _hear(id):
			return
		_lay(id, p)
		return
	_ready_up()


## One of them is in somepony else's story just now: they are not here as well.
func _busy_elsewhere() -> bool:
	return CREW.any(func(id: StringName) -> bool: return StageActor.out_there(get_tree(), id))


## Everything of it read ahead, on the reader's time.
func _hear(id: StringName) -> bool:
	var want: Array[String] = []
	for p: String in Jobs.PROPS + (Jobs.PLACES[String(id)].props as Array) + (["cmc_box", "sun_tag"] if box_due() or box() == "took" else []):
		want.append(GameProps.DIR + p + ".glb")
	for s: String in Jobs.SOUNDS + (Jobs.PLACES[String(id)].sounds as Array):
		want.append(Jobs.SND + s)
	for w in want:
		if not _asked.has(w):
			_asked[w] = true
			ReaderScript.ask(w)
	for w in want:
		if _kept.has(w):
			continue
		match ReaderScript.status(w):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[w] = ReaderScript.take(w)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_:
				_kept[w] = null
	return left().all(func(who: StringName) -> bool: return StageActor.may_stand(who))


func _lay(id: StringName, p: Array) -> void:
	state = WAIT
	_t = 0.0
	_call_t = 2.5
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_left = Node3D.new()
	_root.add_child(_left)
	job = Jobs.make(id)
	job.host = self
	_root.add_child(job)
	job.global_position = g(p[0].x, p[0].y)
	job.rotation.y = p[1]
	_spare = left().filter(func(who: StringName) -> bool: return not _with_you(who))
	set_process(true)


## A thing a tick: the wagon, the board, each of them, and what they have dragged out for it.
func _ready_up() -> bool:
	if _wagon == null:
		_wagon = job.put(&"cmc_wagon", job.desk.x + 1.9, job.desk.y - 0.3, 0.5)
		var sc := job.put(&"scooter", job.desk.x + 2.9, job.desk.y - 1.9, 0.5)
		SolidScript.solid(_wagon, LayersScript.PROPS)
		# (Whoever is gone left her helmet. Nopony has moved it.)
		var here := left()
		for i in CREW.size():
			if not here.has(CREW[i]):
				var h := GameProps.make(&"cmc_helmet")
				var stripes := h.find_child("Stripes*", true, false) as Node3D
				if stripes != null:
					stripes.visible = CREW[i] == &"scootaloo"
				GameProps.tint(h, Jobs.HELMETS[CREW[i]])
				_wagon.add_child(h)
				h.position = Vector3(0.05 - 0.06 * i, 0.68, 0.42 - 0.4 * i)
				h.rotation = Vector3(0.1, 0.6 * i - 0.5, 0.12)
		sc.rotation.z = 0.0
		return false
	if _board == null:
		_board = job.put(&"cmc_board", job.desk.x, job.desk.y, 0.25)
		_board.add_to_group(&"small_thing")
		SolidScript.solid(_board, LayersScript.PROPS)
		_mark_board()
		return false
	if _cue == null:
		_cue = GroundCue.make(Color(1.0, 0.8, 0.25), 1.0, 1.9)
		_root.add_child(_cue)
		_cue.visible = false
		return false
	if not _spare.is_empty():
		var who: StringName = _spare.pop_front()
		if not _with_you(who):
			var a := StageActor.spawn(_root, who, job.at(-1.4 + 1.4 * crew.size(), 1.5))
			a.only_one()
			a.face(job.at(0, 9))
			crew.append(a)
			if box() == "took":
				_tie(a)
		return false
	if not job.laid:
		if job.lay():
			job.laid = true
			if box_due() and not crew.is_empty():
				_box = Box.new()
				_box.host = self
				job.add_child(_box)
				_box.lay()
				state = BOX
			elif int(_var("cmc_over", -1)) == _day:
				state = OVER
				job.rest()
				job.lie_about()
			else:
				job.pose()
		return false
	for a in live():
		if _with_you(a.id):
			# (She has just been led off by you: she is not here too.)
			crew.erase(a)
			a.queue_free()
			break
	return true


## [the crosses, or since they took the job, their suns]
func _mark_board() -> void:
	var tried: Array = done()
	var suns: Array = _var("cmc_suns", [])
	for i in Jobs.ORDER.size():
		var x := _board.find_child("X%d" % i, true, false) as Node3D
		var s := _board.find_child("S%d" % i, true, false) as Node3D
		s.visible = suns.has(Jobs.ORDER[i])
		x.visible = tried.has(Jobs.ORDER[i]) and not s.visible
	(_board.find_child("You", true, false) as Node3D).visible = box() == "kept" or done().size() >= Jobs.ORDER.size()


func _send_home() -> void:
	set_process(false)
	_quit()
	state = CLOSED
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_left = null
	_wagon = null
	_board = null
	_cue = null
	_shot = null
	job = null
	_box = null
	crew.clear()
	_spare.clear()
	_kept.clear()
	_asked.clear()


func _exit_tree() -> void:
	_quit()


## Your own legs again, whatever it had you at.
func _quit() -> void:
	if job != null and is_instance_valid(job):
		job.drop_all()
	if player != null and is_instance_valid(player) and state in [PLAY, WRONG] and player.has_method("let_go"):
		player.call("let_go")


# --- E --------------------------------------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if state in [CLOSED, WRONG] or job == null or not job.laid or Cinematic.is_playing():
		return ""
	if state == PLAY:
		return job.word()
	if state == BOX:
		return _box.word(from)
	if crew.is_empty() or not _by(from) or not _free():
		return ""
	return "join in" if state == WAIT else "again!"


func _by(from: Vector3) -> bool:
	if Vector2(from.x - job.door().x, from.z - job.door().z).length() < JOIN:
		return true
	return live().any(func(a: StageActor) -> bool: return Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length() < 2.6)


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	match state:
		PLAY:
			job.act()
		BOX:
			_box.act()
		_:
			if not _free():
				return false
			begin()
	return true


func begin() -> void:
	if state == OVER:
		job.clear_up()
	state = PLAY
	_t = 0.0
	_away = 0.0
	job.t = 0.0
	job.got = 0
	job.misses = 0
	job.over = false
	_hush()
	job.begin()
	snd("pinkies/whee.wav", job.here(), -6.0)


# --- every frame ----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	_run(minf(delta, 0.05))
	us = Time.get_ticks_usec() - c


func _run(delta: float) -> void:
	if job == null or player == null or not is_instance_valid(player):
		return
	_t += delta
	if state in [PLAY, WRONG]:
		quiet(ranch)
	match state:
		WAIT, BOX:
			if job.laid:
				_shout(delta)
				if state == BOX:
					_box.run(delta)
				else:
					job.idle(delta)
		PLAY:
			if _shot == null and job.t > 1.0:
				_shot = ClearShotScript.new(get_tree())
				_shot.learn(job.here(1.0))
			job.t += delta
			job.play(delta)
			_away = _away + delta if _flat(job.here()) > LEFT + job.wide else 0.0
			if _away > LEFT_FOR or Cinematic.is_playing():
				_call_off()
			elif job.over or job.t > MOST:
				_goes_wrong()
		WRONG:
			_wrong_t -= delta
			var rig := _rig(ranch)
			if rig != null:
				rig.call("glance_on", job.sight() + Vector3(0, 0.5, 0))
			job.tail(delta)
			if _wrong_t <= 0.0:
				_told()
		OVER:
			job.after(delta)
	_show_cue()


## No tips, no news, no cards over it.
static func quiet(of: Node) -> void:
	var hud := of.get_node_or_null(^"HUD")
	if hud != null and hud.has_method("hush"):
		hud.call("hush")


func _show_cue() -> void:
	if _cue == null:
		return
	var at := job.aim() if state == PLAY else Vector3.INF
	_cue.visible = at != Vector3.INF
	if _cue.visible:
		_cue.global_position = at
		GroundCue.set_radius(_cue, job.cue_r * (1.0 + 0.09 * sin(_t * 5.0)))


## You went off: they put it back, and it is still to be done.
func _call_off() -> void:
	_quit()
	state = WAIT
	job.clear_up()
	job.pose()
	_call_t = 3.0
	say(0, "Hey! Where are you goin'?", 2.4)


func _goes_wrong() -> void:
	state = WRONG
	_quit()
	_wrong_t = job.wrong()
	show_her(ranch, job.sight(), _wrong_t, _shot)


## IT HAS TO BE SEEN: if it goes wrong behind you, or behind you or a tree from where you look, the view goes round to it,
## slowly, and only as far as it must. Turn it yourself and it lets go (camera_rig.gd glance()).
const SEEN := 0.42
static func show_her(of: Node, p: Vector3, secs: float, shot: ClearShotScript) -> void:
	var rig := _rig(of)
	if rig == null:
		return
	var from: Vector3 = rig.global_position
	var cam := rig.call("get_camera") as Camera3D
	if cam == null or Vector2(p.x - from.x, p.z - from.z).length() < 0.5:
		return
	p += Vector3(0, 0.5, 0)
	var ahead := -cam.global_basis.z
	var to := p - cam.global_position
	var off := absf(Vector2(ahead.x, ahead.z).angle_to(Vector2(to.x, to.z)))
	if off < SEEN and _past_her(cam.global_position, from, p) and (shot == null or shot.sees(cam.global_position, p)):
		return
	var yaw := atan2(-(p.x - from.x), -(p.z - from.z))
	# (The least way round first, on the side the view is on already.)
	var side := signf(angle_difference(yaw, rig.global_rotation.y))
	side = side if side != 0.0 else 1.0
	var best := 0.0
	var room := -1.0
	for turn: float in [0.0, 0.2, -0.2, 0.4, -0.4, 0.62, -0.62, 0.85, -0.85]:
		var lens: Vector3 = rig.call("lens_at", yaw + turn * side)
		if shot != null and not shot.sees(lens, p):
			continue
		# (None clear of her altogether: the one that is the most.)
		if _beside_her(lens, from, p) > room:
			room = _beside_her(lens, from, p)
			best = turn * side
		if room > WIDE:
			break
	rig.call("glance", p, secs, best)


## She is not in front of it herself, head and mane and all.
const WIDE := 0.75


static func _past_her(lens: Vector3, her: Vector3, p: Vector3) -> bool:
	return _beside_her(lens, her, p) > WIDE


static func _beside_her(lens: Vector3, her: Vector3, p: Vector3) -> float:
	var c := Geometry3D.get_closest_points_between_segments(lens, p, her - Vector3(0, 0.9, 0), her + Vector3(0, 0.3, 0))
	return c[0].distance_to(c[1])


static func _rig(of: Node) -> Node3D:
	var hunt: Variant = of.get("hunt")
	if not hunt is Node or (hunt as Node).get("encounters") == null:
		return null
	var rig: Variant = ((hunt as Node).get("encounters") as Object).get("rig")
	return rig as Node3D if rig is Node3D and (rig as Node3D).has_method("glance") else null


## Nothing. They looked.
func _told() -> void:
	state = OVER
	job.rest()
	job.lie_about()
	var s := _story()
	var tried := done().duplicate()
	var first := int(_var("cmc_over", -1)) != _day
	s.call("set_var", "cmc_over", _day)
	var bits := JOINED if first else 0
	if not tried.has(String(job.id)):
		tried.append(String(job.id))
		s.call("set_var", "cmc_done", tried)
		if PAYS.has(tried.size()) and int(_var("cmc_paid", 0)) < tried.size():
			s.call("set_var", "cmc_paid", tried.size())
			bits += int(PAYS[tried.size()])
	if box() == "took" and first:
		var suns: Array = (_var("cmc_suns", []) as Array).duplicate()
		if not suns.has(String(job.id)):
			suns.append(String(job.id))
		s.call("set_var", "cmc_suns", suns)
		bits += SUN_PAY
		SceneSound.play(ranch, &"acres_tune", -10.0)
		for a in live():
			a.face(Vector3(-91.0, 0, -14.0))
			a.express(&"happy")
	if is_instance_valid(_board):
		_mark_board()
		var i := Jobs.ORDER.find(String(job.id))
		var x := _board.find_child(("S%d" if box() == "took" else "X%d") % i, true, false) as Node3D
		if x != null and first:
			snd("improve/stamp_1.wav", _board.global_position, -6.0)
			x.scale = Vector3.ONE * 2.6
			x.create_tween().tween_property(x, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if bits > 0 and pay.is_valid():
		pay.call(bits)
	if first and ranch.has_method("_toast"):
		ranch.call("_toast", ("All %d tried. No marks. +%d bits" if tried.size() == Jobs.ORDER.size() and bits > 100 else "Crusaders: %d of 9 tried. +%d bits") % [Jobs.ORDER.size() if tried.size() == Jobs.ORDER.size() and bits > 100 else tried.size(), bits])


# --- what they say ----------------------------------------------------------------------------------------------------------

func say(i: int, text: String, secs := 2.4) -> void:
	if crew.is_empty():
		return
	var a := crew[i % crew.size()]
	if is_instance_valid(a):
		BarkScript.pop(a, text, secs, a.id)


func _hush() -> void:
	for a in live():
		BarkScript.hush(a)


## "CUTIE MARK CRUSADERS PIG FEEDERS!", so that whoever has nothing to do hears where they are today. Not over anypony's
## scene, and no more once you are standing there.
func _shout(delta: float) -> void:
	_call_t -= delta
	if _call_t > 0.0 or crew.is_empty():
		return
	_call_t = CALL_EVERY
	if not _free():
		return
	var far := _flat(job.here())
	# (Twice from afar and twice when you stand there, as everypony else with an errand: they shouted every 13 s without end, from up to
	# 90 m off. Played 2027-01-02; owner 2026-12-26 of another: "wouldn't shut up".)
	if far < 9.0 and state == WAIT:
		if not CallsYou.may(ranch, job):
			return
		var words := job.pitch
		if _calls % 2 == 1 and box() == "took":
			words = "Sunny Acres is proud of us."
		elif _calls % 2 == 1 and crew.size() < 3:
			words = ["One is a club. Right?", "Two is still a club."][crew.size() - 1]
		say(_calls, words, 3.0)
		_calls += 1
		return
	if state == BOX and (far < 14.0 or _box.t >= 0.0) or not CallsYou.may(ranch, self):
		return
	say(_calls, shout(), 3.2)
	_calls += 1
	for a in live():
		if box() != "took":
			a.express(&"laugh")
			a.clip(&"rear" if a == crew[(_calls - 1) % crew.size()] else &"hop", 0.1)
			Steps.then(a)
	if box() == "took":
		SceneSound.play(ranch, &"acres_tune", -16.0 - far * 0.1)
	else:
		snd("pinkies/whee_all.wav" if crew.size() > 1 else "pinkies/whee.wav", job.here(1.0), 4.0, 1.15)


## What the call is, for how many of them there are, and since when.
func shout() -> String:
	if box() == "took":
		return "Sunny Acres %s. Yay." % job.title.capitalize()
	match crew.size():
		1:
			return "Cutie Mark Crusader... %s!" % job.title.to_lower()
		2:
			return "CUTIE MARK CRUSADERS! (Two.)" if _calls % 2 == 1 else "CUTIE MARK CRUSADER %s!" % job.title
	if box() == "kept":
		return "CUTIE MARK CRUSADERS, AND YOU!" if _calls % 2 == 1 else "CUTIE MARK CRUSADER %s!" % job.title
	return "CUTIE MARK CRUSADER %s!" % job.title


func snd(file: String, at: Vector3, db := 0.0, tone := 1.0) -> void:
	var s := _kept.get(Jobs.SND + file) as AudioStream
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = tone
	p.unit_size = 12.0
	p.max_distance = 110.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


# --- THE BOX --------------------------------------------------------------------------------------------------------------------

func _box_near() -> bool:
	return state != BOX or _box != null and _box.t >= 0.0 and _flat(job.here()) < 12.0


func box_due() -> bool:
	return _story() != null and box() == "" and _day >= BOX_DAY and done().size() >= BOX_AFTER and int(_var("cmc_over", -1)) != _day


## The card on its red cord, round her neck.
func _tie(a: StageActor) -> void:
	Worn.put_on(a)


## A present. It was there when they came. A job for three fillies; "you will not need a mark". They read it out, they are
## glad, and then one of them hears what it said. They have it round their necks a moment after that, one, two, three, unless
## somepony takes the box away.
class Box extends Node3D:
	var host: Node3D
	var box: Node3D
	var lid: Node3D
	var tags: Array[Node3D] = []
	var t := -1.0
	var step := 0
	var over := false
	var tied := 0

	const AT := Vector2(0.0, 1.6)
	## When each thing happens, once you are there.
	const OPENS := 2.6
	const READS := 5.0
	const MARK := 8.0
	const NOT_NEED := 11.4
	const TIES := 15.5
	const EACH := 2.6

	func lay() -> void:
		var job: Jobs.Job = host.get("job")
		job.stow(true)
		box = job.put(&"cmc_box", AT.x, AT.y)
		GameProps.bright(box)
		box.add_to_group(&"small_thing")
		lid = box.find_child("Lid*", true, false)
		_ring()

	func _ring() -> void:
		var job: Jobs.Job = host.get("job")
		var three: Array[StageActor] = host.call("live")
		for i in three.size():
			var a := TAU * (0.5 + (i - (three.size() - 1) * 0.5) * 0.19)
			three[i].global_position = job.at(AT.x + sin(a) * 1.75, AT.y + cos(a) * 1.75)
			three[i].face(job.at(AT.x, AT.y))
			three[i].clip(&"idle")
			three[i].express(&"oh")

	func word(from: Vector3) -> String:
		if over or t < OPENS + 1.0 or box == null:
			return ""
		return "take it away" if Vector2(from.x - box.global_position.x, from.z - box.global_position.z).length() < 4.4 else ""

	func act() -> void:
		if over:
			return
		over = true
		_kick()

	func run(delta: float) -> void:
		if box == null or over:
			return
		var near := float(host.call("_flat", box.global_position)) < 8.0
		if t < 0.0:
			if near and bool(host.call("_free")):
				t = 0.0
			return
		t += delta
		var three: Array[StageActor] = host.call("live")
		var n := three.size()
		match step:
			0:
				if t > 0.3:
					step = 1
					host.call("say", 0, "It was here when we got here.", 2.2)
			1:
				if t > OPENS:
					step = 2
					_open()
			2:
				if t > READS:
					step = 3
					host.call("say", 1, "\"A job for %s.\"" % (["one filly", "two fillies", "three fillies"][n - 1]), 2.4)
			3:
				if t > MARK - 0.9:
					step = 4
					for a in three:
						a.express(&"grin")
					host.call("say", 2, "A JOB job? YES!", 1.8)
			4:
				if t > MARK + 1.1:
					step = 5
					host.call("say", 1, "\"You will not need a mark.\"", 2.8)
			5:
				if t > NOT_NEED + 0.9:
					step = 6
					for a in three:
						a.clip(&"idle")
						a.express(&"neutral")
					host.call("say", 0, "...What do they mean, NOT need?", 2.8)
			6:
				if t > TIES + EACH * tied:
					if tied < n:
						_tie_on(three[tied])
						tied += 1
					else:
						over = true
						_taken()

	func _open() -> void:
		var job: Jobs.Job = host.get("job")
		SceneSound.play(host.get("ranch"), &"acres_tune", -4.0)
		var up := lid.position + Vector3(0, 1.0, -0.5)
		var tw := lid.create_tween()
		tw.tween_property(lid, "position", up, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(lid, "rotation:x", -1.9, 0.5)
		tw.tween_property(lid, "position", Vector3(0, 0.36, -0.62), 0.35).set_ease(Tween.EASE_IN)
		var three: Array[StageActor] = host.call("live")
		for i in three.size():
			var tag := GameProps.bright(GameProps.make(&"sun_tag"))
			box.add_child(tag)
			tag.position = Vector3((i - (three.size() - 1) * 0.5) * 0.34, 0.45, 0)
			tag.scale = Vector3.ONE * 0.8
			tags.append(tag)
			tag.create_tween().tween_property(tag, "position:y", 1.02, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			three[i].clip(&"hop", 0.1)
			three[i].express(&"gasp")
		host.call("snd", "pinkie/party_pop.wav", job.here(), -6.0)

	func _tie_on(a: StageActor) -> void:
		var tag: Node3D = tags.pop_back()
		a.express(&"happy")
		# The one that hangs there comes down over her ears.
		tag.queue_free()
		host.call("_tie", a)
		Worn.of(a).call("fly_on", tag.global_position + Vector3(0, 0.3, 0), 0.9, func() -> void: host.call("snd", "spike/jingle.wav", a.global_position, -8.0, 0.8))

	## They took the job. (Whoever did nothing let them.)
	func _taken() -> void:
		var s: Object = host.call("_story")
		s.call("set_var", "cmc_box", "took")
		s.call("set_var", "cmc_box_day", int(host.get("_day")))
		SceneSound.play(host.get("ranch"), &"acres_low", -6.0)
		var three: Array[StageActor] = host.call("live")
		for a in three:
			a.face(Vector3(-91.0, 0, -14.0))
			a.clip(&"idle")
		host.call("say", three.size() - 1, "It's warm.", 2.8)
		var pay: Callable = host.get("pay")
		if pay.is_valid():
			pay.call(BOX_PAY)
		_after(4.2)

	## Out from under their noses, over the grass, and it plays its five notes there with nopony by.
	func _kick() -> void:
		var s: Object = host.call("_story")
		s.call("set_var", "cmc_box", "kept")
		s.call("set_var", "cmc_box_day", int(host.get("_day")))
		var job: Jobs.Job = host.get("job")
		var p: CharacterBody3D = host.get("player")
		var way := ((box.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		var from := box.global_position
		var to: Vector3 = host.call("g", from.x + way.x * 11.0, from.z + way.z * 11.0)
		host.call("snd", "improve/clunk_1.wav", from, 0.0)
		var tw := box.create_tween()
		tw.tween_method(func(k: float) -> void:
			box.global_position = from.lerp(to, k) + Vector3(0, 9.0 * k * (1.0 - k), 0)
			box.rotation = Vector3(k * 9.0, box.rotation.y, k * 5.0) if k < 1.0 else Vector3(0, 1.0, PI * 0.5), 0.0, 1.0, 0.9)
		tw.tween_callback(func() -> void:
			host.call("snd", "maud/boulder_plonk.wav", to, -2.0)
			SceneSound.play(host.get("ranch"), &"acres_low", -9.0))
		# (Nothing that was round a neck stays there.)
		for a: StageActor in host.call("live"):
			var worn := Worn.of(a)
			if worn != null:
				var ahead := a.global_position - a.global_basis.z * 0.9
				worn.call("drop", box.get_parent(), host.call("g", ahead.x, ahead.z), 0.4)
			a.express(&"gasp")
			a.clip(&"startle", 0.05)
			a.face(to)
		host.call("say", 2, "HEY!", 1.4)
		var n: int = (host.call("live") as Array).size()
		var words := ["...I was gonna say no.", "Me too.", "...Me too."]
		var t2 := create_tween()
		for i in n:
			t2.tween_interval(2.3 if i == 0 else 1.9)
			t2.tween_callback(func() -> void:
				host.call("say", i, words[i], 1.8)
				(host.call("live") as Array[StageActor])[i].express(&"worried"))
		job.box_left = to
		_after(2.6 + 1.9 * n + 2.0)

	func _after(secs: float) -> void:
		var tw := create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(func() -> void: host.call("_box_done"))


## The day goes on: the job they had come for.
func _box_done() -> void:
	if state != BOX or job == null:
		return
	state = WAIT
	_mark_board()
	if box() == "kept":
		say(0, "You're one of us now.", 2.6)
		snd("pinkies/whee_all.wav", job.here(), -4.0)
		for a in live():
			a.face(player.global_position)
			a.express(&"happy")
			a.clip(&"idle")
	else:
		if is_instance_valid(_box) and is_instance_valid(_box.box):
			_box.box.queue_free()
	job.stow(false)
	job.pose()
	_call_t = 6.0
