extends Node3D
## THE BOARD IN THE BARN (docs/HEIST.md): the route you get by walking out of the Mayor's office.
##
## The morning after, somepony is hammering in the barn. It is Spike. You talk in your sleep, and he can
## draw. On the back wall: Sunny Acres with its front off, and six photos on red string, one for each
## pony who could help, with a card of what she is good for. The ones you sent hang face to the wall.
## Put the jar down on the shelf under it, and it stays there.
##
## IT HANGS THERE FROM DAY 3, UNDER A SHEET that says it is not a plan (owner 2026-12-24: "I don't know how
## we're supposed to get the good ending"). And whoever sat down to tea can still pull that sheet off, any day
## there is a Spike to have hung it: the Steward's route ends there, and the plan is on. Nopony you sent comes
## back for it, and her photo hangs face to the wall; the valley's color comes back one job at a time
## (world/gray_valley.gd).
##
## In the story: var heist_day (the day you walked out), flags heist_seen, heist_jar and heist_<job>;
## var turned_day (the day you pulled the sheet off, if you had sat down); flags cover_call_1 and _2.

const BarkScript := preload("res://ui/bark.gd")
const JarScript := preload("res://world/night_jar.gd")
const GameProps := preload("res://world/game_props.gd")
const RecitalScript := preload("res://world/recital.gd")

const ROUTE := "reveal_route"
const FROM := "heist_day"
const SEEN := "heist_seen"
const JAR := "heist_jar"
## What each is good for on the big night (docs/HEIST.md), said once, when it is done.
const GIVES := {&"key": "The pens will open without a sound", &"hole": "Your way in, the big night", &"lantern": "You know where they walk now",
	&"cake": "They'll come out for cake, the big night", &"cello": "In there, nopony hears you kick", &"cloud": "Two at a time, off the roof"}
## Her photo's place: x, row (tools/blender_props/props_sight.py BOARD_ROWS).
const JOBS := {
	&"key": {"pony": &"trixie", "x": -1.86, "row": 2.02}, &"lantern": {"pony": &"derpyhooves", "x": -1.86, "row": 1.28},
	&"hole": {"pony": &"maudpie", "x": -1.86, "row": 0.54}, &"cloud": {"pony": &"rainbowdash", "x": 1.86, "row": 2.02},
	&"cake": {"pony": &"pinkiepie", "x": 1.86, "row": 1.28}, &"cello": {"pony": &"octavia", "x": 1.86, "row": 0.54},
}
## The board's foot on the long red panel of the hall's west wall (the hall stands 1.9 m east of the
## building's own middle; its colliders do not know that wall), facing the room.
const AT := Vector3(-1.82, 1.2, -0.3)
const SIZE := 0.8
const FLOOR := 0.86
## Where you stand to look at it.
const STAND := Vector3(0.9, FLOOR, -0.3)
const NEAR := 3.6

var ranch: Node3D
var player: CharacterBody3D
var up := false
var _busy := false
var _board: Node3D
var _jar: Node3D
var _knock := 0.0
var _faces := {}
var _call_spot: Marker3D
## The board under its sheet, before there is a plan to see (or while you are the Mayor's friend).
var _shy: Node3D
var _peeked := -1
## THE SHEET SLIPS (playtest 2026-12-25: "I don't know how we're supposed to get the good ending"): from Day 5, or
## once the cart behind Sunny Acres has been seen, whoever has not been up there yet is led to the hammering in the
## barn, and sees what is on that wall: her own house in crayon, and red string.
const SLIPPED := "sheet_slipped"
const SLIPS_FROM := 4
const PINNED := 6
var _word: Node3D
const TURNED := "turned_day"
## From Day 3 (days counted from 0).
const HIDES := 2
## So many sent since you sat down, and Spike is heard in the barn again (once each).
const CALLS: Array[int] = [2, 8]
## Or so many days, for whoever sat down and then sent nopony (the calendar, 2026-12-24: twelve empty days).
const CALL_DAYS: Array[int] = [2, 6]
const SAT := "sat_day"
## After so many he asks every day: by then the valley has nothing else to tell a Steward, and this is the way
## to an end (the calendar, 2026-12-24: whoever sent only some never reached one).
const CALL_ALWAYS := 9
const CALLED := "cover_called"
## The jobs that are built, by the name of their card.
const KeyJob := preload("res://world/job_key.gd")
const HoleJob := preload("res://world/job_hole.gd")
const LanternJob := preload("res://world/job_lantern.gd")
const CakeJob := preload("res://world/job_cake.gd")
const CloudJob := preload("res://world/job_cloud.gd")
const CelloJob := preload("res://world/job_cello.gd")
const NightScript := preload("res://world/night_heist.gd")
const LastScript := preload("res://world/last_night.gd")
const HomesScript := preload("res://world/saved_homes.gd")
const TeaScript := preload("res://world/tea_morning.gd")
var key_job: Node3D
var hole_job: Node3D
var lantern_job: Node3D
var cake_job: Node3D
var cello_job: Node3D
var cloud_job: Node3D
var night: Node3D
var tea: Node3D
## The houses of those who got out (saved_homes.gd).
var homes: Node3D
var last: Node3D
var day := 0
var _jobs: Array[Node3D] = []
var _phase := -1
var _way: Marker3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "HeistBoard"
	ranch = ranch_
	player = player_


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


## In the middle of one of the jobs, or of her tea: nothing else begins over it (the pump had its own film between
## the ladder and the tunnel).
func at_a_job() -> bool:
	for j in _jobs:
		if int(j.get("state")) >= 2 and int(j.get("state")) < {&"JobKey": 7, &"JobLantern": 5}.get(j.name, 4):
			return true
	return tea != null and int(tea.get("state")) in [2, 3]


func on() -> bool:
	return _story() != null and str(_story().call("get_var", ROUTE, "")) == "heist"


func _route() -> String:
	return str(_story().call("get_var", ROUTE, "")) if _story() != null else ""


## Something under a sheet, that you may look at (nothing yet) or pull it off (you sat down).
## Once Spike has gone up himself it hangs there under its sheet, and nopony taps.
func covered() -> bool:
	return _shy != null and (_story() == null or int(_story().call("get_var", "last_spike", -1)) < 0)


## Spike wants you to find it: which of the CALLS is open, or -1.
func _cover_call() -> int:
	# (On the step with his bag, he is not hammering in the barn as well.)
	if not covered() or _route() != "steward" or ranch.has_method("last_one") and int((ranch.call("last_one") as Node).get("state")) != 0:
		return -1
	var n := int(_story().call("get_var", "gray_sent", 0))
	if day - int(_story().call("get_var", SAT, day)) >= CALL_ALWAYS:
		return CALLS.size() if int(_story().call("get_var", CALLED, -1)) != day else -1
	for i in range(CALLS.size() - 1, -1, -1):
		if n >= CALLS[i] or day - int(_story().call("get_var", SAT, day)) >= CALL_DAYS[i]:
			return -1 if _flag("cover_call_%d" % (i + 1)) else i
	return -1


## Is there a sheet to slip today? By day: at night he sleeps.
func _slips() -> bool:
	return covered() and _route() == "" and not _flag(SLIPPED) and _phase in [0, 1, 2] \
		and (day >= SLIPS_FROM or _flag("preview_end") and day >= HIDES)


func _hang_covered() -> void:
	_shy = Node3D.new()
	add_child(_shy)
	_shy.global_transform = _frame().scaled_local(Vector3.ONE * SIZE)
	_shy.add_child(GameProps.make(&"heist_board"))
	for n: Node in _shy.find_children("Done_*", "", true, false):
		(n as Node3D).visible = false
	_word = GameProps.make(&"heist_cover_slip" if _flag(SLIPPED) else &"heist_cover")
	if _flag(SLIPPED):
		_word.set_meta(&"slipped", true)
	_shy.add_child(_word)
	if _call_spot == null:
		_call_spot = Marker3D.new()
		add_child(_call_spot)
		_call_spot.global_position = _b(STAND)


## The ones who can not help, because of you.
func sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


func done(job: StringName) -> bool:
	return _flag("heist_%s" % job)


func jobs_done() -> int:
	var n := 0
	for j: StringName in JOBS:
		n += int(done(j))
	return n


## A job is finished: its part of the drawing appears.
func finish(job: StringName) -> void:
	_story().call("set_flag", "heist_%s" % job)
	_story().call("set_var", "heist_job_day", day)
	_show_done()
	if GIVES.has(job) and ranch.has_method("_toast"):
		ranch.call("_toast", GIVES[job])


## ONE JOB A DAY (owner's coordinator, 2026-12-24): done with one, the others wait for the morning, and so does
## the big night. Three jobs and a night are four days at the least.
func rests() -> bool:
	return _flag("heist_end") or _story() != null and int(_story().call("get_var", "heist_job_day", -1)) == day


## (ranch.gd night_caller: the bed.) Is there anything to do tonight?
func calls_tonight(_day: int) -> bool:
	if not up or not _flag(SEEN):
		return false
	return not rests() and (bool(last.call("ready_for_it", 3)) or bool(night.call("ready_for_it", 3)) or bool(hole_job.call("due", 3)) or bool(lantern_job.call("due", 3)))


func calling() -> bool:
	if _cover_call() >= 0 or _slips():
		return true
	return up and (not _flag(SEEN) or _job_now() != null and _job_now().get("state") < 2 or tonight() or tea != null and bool(tea.call("calling")) \
		or homes != null and bool(homes.call("calling")))


## What for, in a word (systems/objective.gd): the tea, the board itself, tonight, a job; "" for nothing.
func wants() -> String:
	if not calling():
		return ""
	if _cover_call() >= 0:
		return "cover"
	if _slips():
		return "slips"
	if tea != null and bool(tea.call("calling")):
		return "tea"
	if not _flag(SEEN):
		return "board"
	if _flag("heist_tea") and tonight() and not bool(night.call("ready_for_it", _phase)):
		return "last"
	if homes != null and bool(homes.call("calling")) and _job_now() == null:
		return "home"
	return "job:" + _name_of(_job_now()) if _job_now() != null and _job_now().get("state") < 2 and not tonight() else "tonight"


## Which card is it on the board: "key".
static func _name_of(job: Node) -> String:
	return String(job.name).trim_prefix("Job").to_lower()


## What comes next and at what hour, for the card when nothing is on right now: [jobs done, "at dusk", "key", or
## "night", "tea" or "last"], or [] when there is nothing to wait for.
func ahead() -> Array:
	if not up or not on() or not _flag(SEEN) or _flag("heist_end"):
		return []
	const HOURS: Array[String] = ["in the morning", "by day", "at dusk", "tonight"]
	for i in range(1, 5):
		var ph := (_phase + i) % 4
		if night != null and ph == 3 and (jobs_done() >= NightScript.NEEDS and not _flag(NightScript.FLAG) or _flag("heist_tea")):
			return [jobs_done(), HOURS[ph], "last" if _flag("heist_tea") else "night"]
		if ph == 0 and _flag(NightScript.FLAG) and not _flag("heist_tea"):
			return [jobs_done(), HOURS[ph], "tea"]
		for j in _jobs:
			if bool(j.call("due", ph)):
				return [jobs_done(), HOURS[ph], _name_of(j)]
	return []


## Three jobs done and it is dark: it could be tonight.
func tonight() -> bool:
	return night != null and _flag(SEEN) and not rests() and (bool(night.call("ready_for_it", _phase)) or bool(last.call("ready_for_it", _phase)))


## The job that is on at this hour.
func _job_now() -> Node3D:
	if _flag(SEEN) and not rests():
		for j in _jobs:
			if bool(j.call("due", _phase)):
				return j
	return null


## The Mayor has been and gone: those who are left sleep in the barn again.
func tea_over() -> void:
	night.call("wake")


func key_due(phase: int) -> bool:
	return key_job != null and bool(key_job.call("due", phase))


## Where the hammering is, for the trail (ranch.gd _guide_place).
func spot() -> Node3D:
	if tea != null and bool(tea.call("calling")):
		_way.global_position = tea.call("spot")
		return _way
	if homes != null and bool(homes.call("calling")) and _job_now() == null and not tonight():
		_way.global_position = homes.call("spot")
		return _way
	if _flag(SEEN) and _job_now() != null and (_job_now().call("spot") as Vector3) != Vector3.INF:
		_way.global_position = _job_now().call("spot")
		return _way
	return _call_spot


func tick(phase: int, day_: int) -> void:
	_phase = phase
	day = day_
	if not on():
		if _route() == "steward" and int(_story().call("get_var", SAT, -1)) < 0:
			_story().call("set_var", SAT, day)
		if _shy == null and not up and day >= HIDES and (_route() == "steward" or _route() == "" and not _flag("reveal_done")) \
				and barn() != null and not _flag("heist_end"):
			_hang_covered()
		return
	JarScript.at_home(ranch, self, phase)
	if _flag(SEEN):
		for j in _jobs:
			j.call("tick", -1 if rests() else phase)
		if night != null:
			night.call("tick")
			tea.call("tick", phase, day)
			last.call("tick", day)
			homes.call("tick", phase, day)
	if not up:
		var from: int = int(_story().call("get_var", FROM, -1))
		if from < 0:
			from = day
			_story().call("set_var", FROM, day)
		# The next morning: a night to sleep on it, if that is what you did.
		if _flag(SEEN) or day > from and phase != 3:
			_hang()


func barn() -> Node3D:
	return ranch.get_node(^"Buildings/Barn") as Node3D


## A place in the barn, by its own floor.
func _b(p: Vector3) -> Vector3:
	return barn().global_transform * p


## The board's own place, +z into the room.
func _frame() -> Transform3D:
	return barn().global_transform * Transform3D(Basis(Vector3.UP, PI / 2), AT)


func _hang() -> void:
	up = true
	if _shy != null:
		_shy.queue_free()
		_shy = null
	_board = GameProps.make(&"heist_board")
	add_child(_board)
	_board.global_transform = _frame().scaled_local(Vector3.ONE * SIZE)
	_way = Marker3D.new()
	add_child(_way)
	key_job = KeyJob.new()
	hole_job = HoleJob.new()
	lantern_job = LanternJob.new()
	cake_job = CakeJob.new()
	cello_job = CelloJob.new()
	cloud_job = CloudJob.new()
	_jobs = [key_job, hole_job, lantern_job, cake_job, cello_job, cloud_job]
	for j in _jobs:
		add_child(j)
		j.call("setup", self)
	night = NightScript.new()
	add_child(night)
	night.call("setup", self)
	tea = TeaScript.new()
	add_child(tea)
	tea.call("setup", self)
	last = LastScript.new()
	add_child(last)
	last.call("setup", self)
	homes = HomesScript.new()
	add_child(homes)
	homes.call("setup", self)
	if _call_spot == null:
		_call_spot = Marker3D.new()
		add_child(_call_spot)
	_call_spot.global_position = _b(STAND)
	for job: StringName in JOBS:
		var d: Dictionary = JOBS[job]
		var gone := sent(d.pony)
		var x: float = d.x
		var photo := GameProps.make(&"heist_photo")
		_board.add_child(photo)
		photo.position = Vector3(x, float(d.row) + 0.24, 0.075)
		photo.rotation.z = 0.06 * sin(x * 7.0 + float(d.row) * 5.0)
		if gone:
			photo.rotation.y = PI
			photo.position.z = 0.09
		else:
			_face(photo, d.pony)
		var card := GameProps.make(StringName("heist_card_%s" % job))
		_board.add_child(card)
		card.position = Vector3(1.24 * signf(x), float(d.row) + 0.17, 0.07)
		card.rotation.z = -0.05 * sin(x * 3.0 + float(d.row) * 9.0)
		(_board.find_child("String_%s" % job, true, false) as Node3D).visible = not gone
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.6)
	l.light_energy = 1.1
	l.omni_range = 6.5
	l.position = Vector3(0, 2.7, 2.0)
	_board.add_child(l)
	_pin_the_taken()
	_show_done()
	if _flag(JAR):
		_put_jar()
	if _flag("caves_crystal"):
		_put_crystal()


## WHO IS IN THERE: the ones the Collectors led out of your pens, small, in a row over the drawing, until the night
## you go for them. (They are first at the chute: night_heist.gd.)
func _pin_the_taken() -> void:
	if _flag(NightScript.FLAG):
		return
	var ids: Array = (_story().call("get_var", "taken_ids", []) as Array).slice(-PINNED)
	for i in ids.size():
		var photo := GameProps.make(&"heist_photo")
		_board.add_child(photo)
		photo.scale = Vector3.ONE * 0.62
		photo.position = Vector3((i - (ids.size() - 1) * 0.5) * 0.38, 2.66 + 0.03 * sin(i * 2.6), 0.085)
		photo.rotation.z = 0.07 * sin(i * 4.1 + 1.0)
		_face(photo, StringName(str(ids[i])))


func _show_done() -> void:
	if _board == null:
		return
	for job: StringName in JOBS:
		(_board.find_child("Done_%s" % job, true, false) as Node3D).visible = done(job)


## Her picture, on a card in her own color.
func _face(photo: Node3D, id: StringName) -> void:
	var c: Array = RecitalScript.COLORS.get(String(id), ["ffffff", "ffffff"])
	var back := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.44)
	back.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(str(c[0])).lerp(Color(1.0, 0.97, 0.88), 0.6)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	back.material_override = m
	photo.add_child(back)
	back.position = Vector3(0, -0.25, 0.0125)
	_faces[id] = photo
	var baker := PortraitBaker.shared(get_tree())
	var key := "board_%s" % id
	if baker.has_portrait(key):
		_picture(id, baker.portrait(key, null))
		return
	_sitters.append(id)
	if _sitters.size() == 1:
		_sit_down()


## Who is still to have her picture taken: one a frame, and none before her body is ready (all of them on the spot, the
## frame the board went up).
var _sitters: Array[StringName] = []


func _sit_down() -> void:
	while not _sitters.is_empty():
		while not StageActor.may_stand(_sitters[0]):
			await get_tree().process_frame
			if not is_inside_tree():
				_sitters.clear()
				return
		_sit(_sitters[0])
		_sitters.remove_at(0)


## Somewhere nopony looks, just long enough to have it taken.
func _sit(id: StringName) -> void:
	var baker := PortraitBaker.shared(get_tree())
	var key := "board_%s" % id
	var sitter := StageActor.spawn(self, id, Vector3(0, -110, 0))
	var number := sitter.get_instance_id()
	baker.baked.connect(func(k: String) -> void: _sat(k, key, id, number))
	baker.portrait(key, sitter)


## One of the pictures is taken. (By number: she is gone after hers, and the others are still to come.)
func _sat(k: String, key: String, id: StringName, sitter: int) -> void:
	var her := instance_from_id(sitter) as Node
	if k != key or her == null or her.is_queued_for_deletion():
		return
	_picture(id, PortraitBaker.shared(get_tree()).portrait(key, null))
	her.queue_free()


func _picture(id: StringName, t: Texture2D) -> void:
	var s := Sprite3D.new()
	s.texture = t
	s.pixel_size = 0.44 / float(t.get_width())
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	(_faces[id] as Node3D).add_child(s)
	s.position = Vector3(0, -0.25, 0.017)


func _process(delta: float) -> void:
	if _busy or player == null:
		return
	if covered():
		_shy_sounds(delta)
		if _slips() and player.global_position.distance_to(_b(STAND)) < NEAR and bool(ranch.call("scene_free")) and not Cinematic.is_playing():
			_slip()
	if not up or not on():
		return
	if not _flag(SEEN):
		_knock -= delta
		var far := player.global_position.distance_to(_b(STAND))
		if _knock <= 0.0 and far < 70.0 and not Cinematic.is_playing():
			_knock = 2.6
			for i in 3:
				_after(0.34 * i, func() -> void: _snd("hammer_%d" % (i + 1), _b(STAND), 2.0))
		if far < NEAR and bool(ranch.call("scene_free")) and not Cinematic.is_playing():
			_meet()


## From under the sheet. He means sending.
const STILL: Array[String] = ["You can still stop, you know.", "It's not too late. For the others."]


## Two taps, and then nothing, because he heard you.
func _shy_sounds(delta: float) -> void:
	_knock -= delta
	var far := player.global_position.distance_to(_b(STAND))
	if far < NEAR + 1.0 and _cover_call() >= 0:
		# (Whoever has sent ponies has to hear it once: that road is still open.)
		BarkScript.pop(_call_spot, STILL[mini(_cover_call(), STILL.size() - 1)], 3.6, &"spike")
		if _cover_call() >= CALLS.size():
			_story().call("set_var", CALLED, day)
		else:
			_story().call("set_flag", "cover_call_%d" % (_cover_call() + 1))
	if _knock > 0.0 or far > 40.0 or far < NEAR + 2.0 or Cinematic.is_playing():
		return
	_knock = 9.0
	for i in 2:
		_after(0.34 * i, func() -> void: _snd("hammer_%d" % (i + 1), _b(STAND), -3.0))


## Where a line from `from` along `way` first meets Sunny Acres as it LOOKS (its body is wider than that), or
## `from` itself if it does not.
func house_hit(from: Vector3, way: Vector3) -> Vector3:
	var house := ranch.get_node_or_null(^"Buildings/Depot") as Node3D
	var best := INF
	for m: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var back := m.global_transform.affine_inverse()
		var a := back * from
		var d := (back.basis * way).normalized()
		if m.get_aabb().intersects_ray(a, d) == null:
			continue
		var f := m.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(a, d, f[i], f[i + 1], f[i + 2])
			if hit != null:
				best = minf(best, from.distance_to(m.global_transform * (hit as Vector3)))
	return from if best == INF else from + way.normalized() * best


## The ranch's own music, out of the way of a job's.
func _quiet(on: bool) -> void:
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _after(secs: float, f: Callable) -> void:
	Cinematic.cue(self).tween_callback(f).set_delay(secs)


## tools/synth/heist_sfx.py
func _snd(file: String, at: Vector3, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/heist/%s.wav" % file)
	p.volume_db = db
	p.unit_size = 14.0
	p.max_distance = 90.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


# --- the first look ---------------------------------------------------------------------------

## You pull the sheet off. If you had sat down with the Mayor, this is where that ends.
func pull_the_sheet() -> void:
	if _route() != "steward":
		return
	_story().call("set_var", ROUTE, "heist")
	_story().call("set_var", FROM, day - 1)
	_story().call("set_var", TURNED, day)
	# Whoever was on her way up there turns round: the tag, the knock and "send her up" were all still offered.
	for on_the_way: StringName in [&"last_one", &"tumble_tag", &"runaway"]:
		if ranch.has_method(on_the_way):
			(ranch.call(on_the_way) as Node).call("leave_off")
	_hang()
	await _meet(true)
	ranch.call("_toast", "Nopony goes up again.")


## Before there is anything to see.
const NOT_A_PLAN: Array[String] = ["It's not a plan.", "It's a drawing. Of a house.", "You talk in your sleep, you know."]


## His voice, his mouth and the caption, and the caption goes when he has said it.
func _spike_says(text: String) -> void:
	var cin := Cinematic.shared(get_tree())
	cin.line(text, &"spike")
	var path := BarkScript.narrate(cin, &"spike", text)
	if path == "":
		return
	var env := PonyActing.envelope_of(path)
	var spike := ranch.get("spike") as Node3D
	if spike != null and spike.has_method("talk"):
		spike.call("talk", env)
	cin.speaking = text
	_after(env.size() / PonyActing.ENV_RATE + 0.5, func() -> void:
		if cin.speaking == text:
			cin.speaking = ""
			if cin.playing:
				cin.line(""))


func _peek() -> void:
	_busy = true
	var n := int(_story().call("get_var", "peeks", 0))
	_story().call("set_var", "peeks", n + 1)
	_peeked = day
	var spike := ranch.get("spike") as Node3D
	var home := spike.global_transform if spike != null else Transform3D.IDENTITY
	var was: bool = spike.get("staged") if spike != null else false
	var b := _frame()
	var v := func(x: float, y: float, z: float) -> Vector3: return b * Vector3(x, y - (AT.y - FLOOR), z)
	var yaw := barn().global_rotation.y + PI / 2
	if spike != null:
		spike.set("staged", true)
		spike.global_position = v.call(-0.5, 0.0, 0.95)
		spike.rotation.y = yaw + 0.3
	player.global_position = v.call(1.3, 0.05, 2.7)
	player.velocity = Vector3.ZERO
	_look_at_it(v.call(-0.3, 1.0, 0.6))
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": v.call(-1.7, 1.6, 4.5), "to": v.call(-1.5, 1.5, 4.1), "look": v.call(0.15, 1.2, 0.0), "time": 2.6, "fov": 46.0},
		{"from": v.call(0.3, 0.95, 3.0), "look": v.call(-0.45, 0.85, 0.8), "time": 3.0, "fov": 38.0,
			"call": func() -> void: _after(0.4, func() -> void: _spike_says(NOT_A_PLAN[mini(n, NOT_A_PLAN.size() - 1)]))},
	], {"freeze": [player], "host": ranch})
	if spike != null:
		spike.global_transform = home
		spike.set("staged", was)
	_busy = false


## Two nails let go, and there is the top of it. He is quick, but he is short.
func _slip() -> void:
	_busy = true
	_story().call("set_flag", SLIPPED)
	_peeked = day
	var spike := ranch.get("spike") as Node3D
	var home := spike.global_transform if spike != null else Transform3D.IDENTITY
	var was: bool = spike.get("staged") if spike != null else false
	var b := _frame()
	var v := func(x: float, y: float, z: float) -> Vector3: return b * Vector3(x, y - (AT.y - FLOOR), z)
	var yaw := barn().global_rotation.y + PI / 2
	if spike != null:
		spike.set("staged", true)
		spike.global_position = v.call(-0.9, 0.0, 1.0)
		spike.rotation.y = yaw + PI
	player.global_position = v.call(1.5, 0.05, 2.9)
	player.velocity = Vector3.ZERO
	_look_at_it(v.call(0.0, 1.2, 0.0))
	var drop := func() -> void:
		if not is_instance_valid(_word) or _word.has_meta(&"slipped"):
			return
		_word.queue_free()
		_word = GameProps.make(&"heist_cover_slip")
		_word.set_meta(&"slipped", true)
		_shy.add_child(_word)
	var cin := Cinematic.shared(get_tree())
	_quiet(true)
	player.visible = false
	await cin.play([
		{"from": v.call(1.9, 1.9, 5.0), "to": v.call(1.6, 1.8, 4.6), "look": v.call(-0.1, 1.2, 0.0), "time": 2.6, "fov": 46.0,
			"call": func() -> void:
				for i in 3:
					_after(0.4 + 0.34 * i, func() -> void:
						_snd("hammer_%d" % (i + 1), v.call(-0.8, 1.0, 0.2), 3.0)
						if spike != null:
							spike.call("play_clip", &"point"))},
		# Out they come: it falls, and swings.
		{"from": v.call(0.1, 1.75, 2.9), "to": v.call(0.05, 1.8, 2.3), "look": v.call(0.0, 1.62, 0.0), "look_to": v.call(0.0, 1.72, 0.0), "time": 4.6, "fov": 40.0,
			"call": func() -> void:
				_after(0.35, func() -> void:
					_snd("hammer_1", v.call(0.0, 2.2, 0.2), 0.0)
					drop.call()
					SceneSound.play(ranch, &"letters_flutter", -6.0)
					_word.position.y = 0.55
					_word.create_tween().tween_property(_word, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT))
				_after(1.5, func() -> void: SceneSound.play(ranch, &"acres_tune", -10.0))},
		{"from": v.call(0.35, 0.95, 3.0), "look": v.call(-0.45, 0.95, 0.8), "time": 3.0, "fov": 40.0,
			"call": func() -> void:
				if spike != null:
					spike.global_position = v.call(-0.45, 0.0, 0.95)
					spike.rotation.y = yaw + 0.3
				_after(0.4, func() -> void: _spike_says(NOT_A_PLAN[0]))},
	], {"freeze": [player], "host": ranch})
	drop.call()
	_word.position.y = 0.0
	_quiet(false)
	player.visible = true
	if spike != null:
		spike.global_transform = home
		spike.set("staged", was)
	# (Now, not behind whatever else is waiting to be said: it is what he wants of you.)
	var hud := ranch.get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast_now"):
		hud.call("toast_now", KEEP)
	_busy = false


const KEEP := "Spike is up to something. Keep your ponies home."


func _meet(turned := false) -> void:
	_busy = true
	var spike := ranch.get("spike") as Node3D
	var home := spike.global_transform if spike != null else Transform3D.IDENTITY
	var was: bool = spike.get("staged") if spike != null else false
	var b := _frame()
	var yaw := barn().global_rotation.y + PI / 2
	# Along the wall, up from the FLOOR, out into the room. `w` is a place on the board itself.
	var v := func(x: float, y: float, z: float) -> Vector3: return b * Vector3(x, y - (AT.y - FLOOR), z)
	var w := func(x: float, y: float, z: float) -> Vector3: return b * (Vector3(x, y, z) * SIZE)
	if spike != null:
		spike.set("staged", true)
		spike.global_position = v.call(-0.8, 0.0, 1.1)
		spike.rotation.y = yaw + PI
	player.global_position = v.call(1.75, 0.05, 2.7)
	player.velocity = Vector3.ZERO
	_look_at_it(v.call(0.0, 1.3, 0.0))
	var cin := Cinematic.shared(get_tree())
	var turn := func() -> void:
		if spike != null:
			spike.create_tween().tween_property(spike, "rotation:y", yaw + 0.55, 0.35)
	if turned:
		await _unveil(cin, spike, yaw, v)
	await cin.play([
		{"from": v.call(1.9, 2.3, 6.3), "to": v.call(1.5, 2.1, 5.8), "look": v.call(-0.1, 1.45, 0.0), "time": 3.2, "fov": 44.0,
			"call": func() -> void:
				for i in 3:
					_after(0.5 + 0.34 * i, func() -> void:
						_snd("hammer_%d" % (i + 1), v.call(-0.8, 1.0, 0.2), 4.0)
						if spike != null:
							spike.call("play_clip", &"point"))},
		{"from": v.call(-0.45, 0.85, 3.0), "look": v.call(-0.8, 0.75, 1.1), "time": 4.0, "fov": 34.0,
			"call": func() -> void:
				turn.call()
				_after(0.7, func() -> void: _spike_says("I drew it for when you'd stop." if turned else "You talk in your sleep."))},
		# What he drew, from the heart on the roof down to the bottom.
		{"call": func() -> void:
				_hide(spike, true)
				_after(0.8, func() -> void: _spike_says("First we get them out. Then we break it.")), "from": w.call(0.0, 2.1, 1.9), "to": w.call(0.0, 0.95, 1.8), "look": w.call(0.0, 2.1, 0.0), "look_to": w.call(0.0, 0.95, 0.0), "time": 5.0, "fov": 44.0},
		{"from": w.call(-1.55, 1.95, 2.1), "to": w.call(-1.55, 0.7, 2.1), "look": w.call(-1.55, 1.95, 0.0), "look_to": w.call(-1.55, 0.7, 0.0), "time": 3.6, "fov": 42.0},
		{"from": w.call(1.55, 0.7, 2.1), "to": w.call(1.55, 1.95, 2.1), "look": w.call(1.55, 0.7, 0.0), "look_to": w.call(1.55, 1.95, 0.0), "time": 3.6, "fov": 42.0},
		{"from": v.call(-0.3, 0.95, 2.6), "to": v.call(-0.4, 0.95, 2.35), "look": v.call(-0.8, 0.8, 1.1), "time": 7.4, "fov": 38.0,
			"call": func() -> void:
				_hide(spike, false)
				# (Why nopony comes for color any more: ranch.gd beet_juice.)
				_after(0.4, func() -> void: _spike_says("The Mayor gets beet juice now."))
				_after(3.6, func() -> void: _spike_says("So. Who's left?"))},
	], {"freeze": [player], "host": ranch})
	if _story() != null:
		_story().call("set_flag", SEEN)
		if ranch.has_method("send_beet_juice"):
			ranch.call("send_beet_juice")
	_hide(spike, false)
	if spike != null:
		spike.global_transform = home
		spike.set("staged", was)
	player.global_position = _b(STAND)
	_look_at_it(b.origin)
	_busy = false


## The sheet comes down, over him as well.
func _unveil(cin: Node, spike: Node3D, yaw: float, v: Callable) -> void:
	var sheet := GameProps.make(&"heist_cover")
	_board.add_child(sheet)
	if spike != null:
		spike.rotation.y = yaw + 0.4
	var fall := func() -> void:
		_snd("jar_down", v.call(0.0, 1.0, 0.3), -4.0)
		var tw := sheet.create_tween().set_parallel()
		tw.tween_property(sheet, "position", Vector3(0.1, 0.02, 0.75), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sheet, "rotation:x", -PI * 0.47, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sheet, "scale", Vector3(1.0, 0.55, 1.0), 0.8).set_ease(Tween.EASE_IN)
	await cin.call("play", [
		{"from": v.call(-1.6, 1.5, 4.6), "to": v.call(-1.4, 1.45, 4.2), "look": v.call(0.2, 1.15, 0.0), "time": 3.4, "fov": 50.0,
			"call": func() -> void: _after(1.3, fall)},
	], {"freeze": [player], "host": ranch})
	sheet.queue_free()


func _look_at_it(at: Vector3) -> void:
	var d := at - player.global_position
	var yaw := atan2(-d.x, -d.z)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = yaw
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


static func _hide(n: Node3D, on: bool) -> void:
	if n != null:
		n.visible = not on


# --- E ------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if covered():
		if _busy or Cinematic.is_playing() or p.distance_to(_b(STAND)) >= 2.4 or ranch.get("spike") == null:
			return ""
		if _route() == "steward":
			return "pull the sheet off"
		return "look under it" if _peeked != day else ""
	if night != null and int(night.get("state")) in [1, 2, 3, 5]:
		return str(night.call("offer", p))
	if last != null and bool(last.call("on")):
		return str(last.call("offer", p))
	if tea != null and str(tea.call("offer", p)) != "":
		return tea.call("offer", p)
	if homes != null and str(homes.call("offer", p)) != "":
		return homes.call("offer", p)
	for j in _jobs:
		var said := str(j.call("offer", p))
		if said != "":
			return said
	if not up or _busy or Cinematic.is_playing() or not _flag(SEEN) or p.distance_to(_b(STAND)) >= 2.4:
		return ""
	if not _flag(JAR) and _story().call("get_var", "her_jar", null) != null:
		return "put her down"
	return "go tonight" if tonight() else ""


func use() -> bool:
	var said := offer(player.global_position)
	if said == "":
		return false
	if covered():
		if said == "look under it":
			_peek()
		else:
			pull_the_sheet()
		return true
	if int(night.get("state")) in [1, 2, 3, 5]:
		night.call("use")
		return true
	if bool(last.call("on")):
		last.call("use")
		return true
	if str(tea.call("offer", player.global_position)) != "":
		return tea.call("use")
	if str(homes.call("offer", player.global_position)) != "":
		return homes.call("use")
	if said == "go tonight":
		(night if bool(night.call("ready_for_it", _phase)) and not rests() else last).call("start")
		return true
	for j in _jobs:
		if str(j.call("offer", player.global_position)) != "":
			j.call("use")
			return true
	_story().call("set_flag", JAR)
	_put_jar()
	_snd("jar_down", _jar.global_position, 0.0)
	return true


## The hollow crystal from the caves, with the rest of what you take along (world/caves_copy.gd).
func _put_crystal() -> void:
	var caves: Object = ranch.call("crystal_caves") if ranch.has_method("crystal_caves") else null
	if caves == null:
		return
	var n: Node3D = caves.get("story").get("copy").call("own_hollow")
	_board.add_child(n)
	n.position = Vector3(0.42, 0.197, 0.18)
	n.scale = Vector3.ONE * 0.36
	(n.get_node(^"Glow") as OmniLight3D).light_energy = 0.2


func _put_jar() -> void:
	var who := StringName(str(_story().call("get_var", "fs_her", "carrottop")))
	var c: Array = RecitalScript.COLORS.get(String(who), ["ffb13d", "ffffff"])
	var coat := Color(str(c[0]))
	_jar = GameProps.make(&"color_jar")
	GameProps.tint(_jar, coat, 0.9)
	_board.add_child(_jar)
	_jar.position = Vector3(0, 0.197, 0.18)
	var l := OmniLight3D.new()
	l.light_color = coat
	l.light_energy = 0.22
	l.omni_range = 2.4
	l.position = Vector3(0, 0.3, 0.25)
	_jar.add_child(l)
