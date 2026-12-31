extends Node3D
## OVER A BARREL: the herd comes down the main street at noon, and what a town with a pie shop does about it.
##
## The show's season 1 ("Over a Barrel"; mlp.fandom.com's galleries of it and of Appleloosa looked at 2026-12-30): the herd in a
## line along the ridge, bales across the street with pies stacked behind them, the clock on noon, everypony in a hat; pies
## until one lands in Chief Thunderhooves' mouth, and it is over, because it is good. Little Strongheart runs along the
## tops of things. The town had planted its orchard on the herd's old path; they get a way through the middle of it.
##
## From the day the town is done with the 4:10 for good (apple_done), the dinner bell stands by the bales. Ring it.
##   PLAY   Left and right behind the bales; E throws straight ahead. A face that is up gets it. A head that is down does
##          not: it bounces off. They come up for air. Whoever gets as far as the bales takes one with him.
##   HEART  Little Strongheart. You will not hit her. She is not here to be hit.
##   CHIEF  His mouth is shut. He opens it to bellow.
## Five bales; no bales, no town: they eat the lot, and wash up. Nopony is hurt by it either way, and it pays less.
## Three kinds of day, by days played: as it was; they brought pies of their own; the wind is up.
## AFTER  Two of them stand about in the orchard's middle row, which is theirs now.
##
## In the story: flag herd_done (a win); vars herd_days (days played), herd_best, herd_paid, herd_paid_had.
## world/apple_story.gd owns it.

const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Buffalo := preload("res://world/buffalo.gd")
const ReaderScript := preload("res://systems/reader.gd")
const DayPay := preload("res://systems/day_pay.gd")
const AppleFun := preload("res://world/apple_fun.gd")

const BELL := Vector2(3.9, -11.6)
const WALL_Z := -5.4
const YOU_Z := -7.7
const HALF := 4.7
const BALES := 5
const BALE_X: Array[float] = [-4.2, -2.1, 0.0, 2.1, 4.2]
const FROM_Z := 58.0
const THROW := 25.0
const AGAIN_IN := 0.40
const WIDE := 1.25
const MOUTHFULS := 3
## When, who, which lane. run: head up. low: down, and up for air. weave: all over the street.
const WAVES := [
	[0.0, "run", 0.0], [2.4, "run", 2.6], [3.9, "run", -2.6], [6.4, "run", 4.0], [6.7, "run", -4.0],
	[11.0, "low", 0.0], [13.2, "low", -3.2], [14.8, "run", 3.2], [16.6, "weave", 0.0], [18.2, "heart", 1.0],
	[23.0, "run", -4.0], [23.7, "run", -2.0], [24.6, "low", 0.0], [25.6, "run", 2.0], [26.3, "run", 4.0], [28.2, "weave", -1.0], [28.9, "weave", 1.5],
]
const DEAL := ["You planted trees on our path.", "We ran here first."]

enum { OFF, FILM, PLAY, CHIEF, OVER }

var story: Node3D
var town: Node3D
var ranch: Node3D
var player: CharacterBody3D
var fun: Node3D
var state := OFF
## 0 as it was, 1 they throw back, 2 the wind.
var kind := 0
var bales: Array[Node3D] = []
var standing := BALES
var fed := 0
var mouthfuls := 0
var px := 0.0
var t := 0.0
## For the probe: [node, kind, x, z, state, k].
var herd: Array[Dictionary] = []
var _set: Node3D
var _stands: Node3D
var _tri: Node3D
var _next := 0
var _pies: Array[Dictionary] = []
var _cool := 0.0
var _dizzy := 0.0
var _cam: Camera3D
var _was: Camera3D
var _shake := 0.0
var _ring: MeshInstance3D
var _wind: GPUParticles3D
var _heart: Node3D
var _heart_says := 0
var _clap := 0.0
var _day_of := 0
var _grazers: Array[Node3D] = []
var _step_t := 0.0
var _hour_was := 0.0
var _clock_was := 0.0


func setup(story_: Node3D) -> void:
	name = "AppleHerd"
	story = story_
	town = story.get("town")
	ranch = story.get("ranch")
	player = story.get("player")
	fun = story.get("fun")


func at(x: float, z: float, up := 0.0) -> Vector3:
	return town.call("at", x, z, up)


func snd(id: String, p: Vector3, db := 0.0, reach := 16.0, pitch := 0.0) -> void:
	story.call("snd", id, p, db, reach, pitch)


func _val(id: String, d: Variant = 0) -> Variant:
	var s: Object = story.call("_story")
	return s.call("get_var", id, d) if s != null else d


func _keep(id: String, v: Variant) -> void:
	var s: Object = story.call("_story")
	if s != null:
		s.call("set_var", id, v)


## What a go is worth: every one fed, every bale left, and him.
static func worth(fed_: int, bales_: int, won: bool, first: bool) -> int:
	var full := fed_ * 4 + bales_ * 4 + (20 if won else 0)
	return full if first else ceili(full / 5.0)


# --- laid out with the town ------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	return [_files, _stand_bell, dress]


## Kept for as long as the town is: a buffalo who has eaten and gone was read off the disk again for the next (60 ms).
var _held: Array[Resource] = []
func _files() -> void:
	if not _held.is_empty():
		return
	var want: Array[String] = []
	for id: String in ["bf_bark", "bf_soil", "bf_brick", "bf_chief", "bf_heart", "bf_bale", "bf_triangle", "ap_splat", "ap_table"]:
		want.append(GameProps.DIR + id + ".glb")
	for id: String in ["roar", "huff", "gulp", "hay", "crash", "far_step", "sniff"]:
		want.append("res://assets/audio/scenes/ursa/%s.wav" % id)
	want.append("res://assets/audio/scenes/gorge/cheer.wav")
	for p in want:
		ReaderScript.ask(p)
	for p in want:
		while ReaderScript.status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await HeldStill.frame(self)
		_held.append(ReaderScript.take(p))


## By the hotel's corner: the bell, the bales it is about, and something on the table.
func _stand_bell() -> void:
	_stands = Node3D.new()
	(town.get("_root") as Node3D).add_child(_stands)
	var put := func(id: StringName, x: float, z: float, yaw := 0.0, up := 0.0) -> Node3D:
		var n := GameProps.make(id)
		_stands.add_child(n)
		n.position = Vector3(x, float(town.call("h", x, z)) + up, z)
		n.rotation.y = yaw
		town.call("draw_to", n, 80.0)
		return n
	var post: Node3D = put.call(&"bf_triangle", BELL.x, BELL.y, PI)
	_tri = post.find_child("Tri", true, false)
	put.call(&"bf_bale", 5.4, -14.2, PI * 0.5 + 0.1)
	put.call(&"bf_bale", 5.3, -14.3, PI * 0.5 - 0.12, 0.94)
	for k in 3:
		var p: Node3D = story.call("_pie")
		_stands.add_child(p)
		p.position = Vector3(5.35, float(town.call("h", 5.35, -14.3)) + 1.9 + 0.13 * k, -14.3)
		p.scale = Vector3.ONE * 1.1


func dress() -> void:
	if _stands != null:
		_stands.visible = bool(story.call("flag", "apple_done"))
	for g in _grazers:
		if is_instance_valid(g):
			g.queue_free()
	_grazers.clear()
	if not bool(story.call("flag", "apple_done")):
		return
	# One on the ridge, watching, till there is a deal; then two in the row nopony plants any more.
	var spots: Array = [[-35.5, 20.6, 1.9], [-31.0, 21.8, -1.2]] if bool(story.call("flag", "herd_done")) else [[8.0, 57.0, 0.0]]
	for i in spots.size():
		var b: Node3D = Buffalo.make(Buffalo.KINDS[i], 0.92)
		(town.get("_root") as Node3D).add_child(b)
		b.position = Vector3(spots[i][0], float(town.call("h", spots[i][0], spots[i][1])), spots[i][1])
		b.rotation.y = spots[i][2]
		b.set("low", 0.8 if i == 1 else 0.0)
		_grazers.append(b)


# --- the bell -----------------------------------------------------------------------------------------

func may() -> bool:
	return state == OFF and bool(story.call("flag", "apple_done")) and str((story.get("days") as Object).get("act")) == ""


func offer() -> String:
	if not may() or (story.call("here") as Vector2).distance_to(BELL) > 2.5:
		return ""
	return "ring the dinner bell"


func use() -> bool:
	if offer() == "":
		return false
	_begin()
	return true


func ring() -> void:
	snd("dinner_bell", _tri.global_position, 5.0, 34.0)
	var tw := _tri.create_tween()
	for k in 6:
		tw.tween_property(_tri, "rotation:x", (0.5 - 0.07 * k) * (1.0 if k % 2 else -1.0), 0.13)
	tw.tween_property(_tri, "rotation:x", 0.0, 0.15)


func _host() -> StageActor:
	return story.get("host")


func _begin() -> void:
	state = FILM
	story.set("_busy", true)
	story.set("mode", "herd")
	_day_of = int(town.get("_day"))
	kind = int(_val("herd_days", 0)) % 3
	ring()
	_hour_was = float(town.get("hour"))
	_clock_was = float(town.get("clock_at"))
	_lay()
	var first := int(_val("herd_days", 0)) == 0
	# (The day is used by having begun it. Walked out of or not, tomorrow's is another kind.)
	if int(_val("herd_day", -1)) != _day_of:
		_keep("herd_day", _day_of)
		_keep("herd_days", int(_val("herd_days", 0)) + 1)
	await _intro(first)
	if not _here():
		return
	_play()


func _here() -> bool:
	return is_inside_tree() and state != OFF and bool(town.get("inside"))


## The wall across the street, everypony behind it, and the herd in a line where the street ends.
func _lay() -> void:
	_set = Node3D.new()
	add_child(_set)
	bales.clear()
	for x in BALE_X:
		var b := GameProps.make(&"bf_bale")
		_set.add_child(b)
		b.global_position = at(x, WALL_Z)
		b.scale = Vector3(1.1, 1.0, 1.0)
		bales.append(b)
	standing = BALES
	fed = 0
	mouthfuls = 0
	px = 0.0
	t = 0.0
	_next = 0
	_dizzy = 0.0
	_heart = null
	_heart_says = 0
	herd.clear()
	_pies.clear()
	for s: float in [-1.0, 1.0]:
		var tb := GameProps.make(&"ap_table")
		_set.add_child(tb)
		tb.global_position = at(s * 4.6, YOU_Z - 2.6)
		tb.rotation.y = PI * 0.5
		for k in 6:
			var p: Node3D = story.call("_pie")
			_set.add_child(p)
			p.global_position = tb.global_position + Vector3(0.12 * (k % 2), 1.01 + 0.13 * (k / 3), -0.62 + 0.6 * (k % 3))
	var folk: Array = story.get("_folk")
	var spots := [Vector2(-2.8, -11.0), Vector2(1.9, -11.8), Vector2(-1.0, -12.6), Vector2(3.2, -10.8)]
	for i in folk.size():
		if not (folk[i] as Dictionary).has("off"):
			fun.call("send", folk[i], spots[i % spots.size()], 6.5)
	story.call("_host_at", -4.0, -8.4, 180.0)
	_ring = fun.call("_ring")
	_set.add_child(_ring)
	_ring.visible = false


func _bull(what: StringName, size: float, x: float, z: float) -> Node3D:
	var b: Node3D = Buffalo.make(what, size)
	# (So that whoever looks for the one who speaks finds him: systems/watch/rule_scene.gd.)
	b.name = String(what).trim_prefix("bf_").capitalize()
	_set.add_child(b)
	b.global_position = at(x, z)
	return b


func _intro(first: bool) -> void:
	var host := _host()
	var line: Array[Node3D] = []
	for i in 7:
		var x := (i - 3) * 3.5
		var b := _bull(&"bf_chief" if i == 3 else Buffalo.KINDS[i % 3], 1.45 if i == 3 else 0.95, x, 52.5 + absf(i - 3) * 0.8)
		b.call("dust", true)
		line.append(b)
	var chief := line[3]
	var you := at(0.0, YOU_Z)
	ranch.call("_place_player", you, PI)
	var cin := Cinematic.shared(get_tree())
	var tw := Cinematic.cue(self).set_parallel()
	tw.tween_property(town, "hour", 0.16, 2.2)
	tw.tween_property(town, "clock_at", 12.0 if _clock_was < 14.0 else 24.0, 2.2).set_trans(Tween.TRANS_SINE)
	# The clock stands at the end of the street: they are to either side of it.
	var ridge := {"from": at(-3.4, 40.8, 2.0), "to": at(-3.0, 41.8, 2.4), "look": chief.global_position + Vector3(0, 2.2, 0), "time": 3.4, "fov": 58.0, "call": func() -> void:
		snd("house_fall", chief.global_position, -4.0, 40.0, 0.6)
		story.call("after", 1.1, func() -> void:
			chief.set("gape", 1.0)
			(story as Node3D).call("snd", "ursa/roar", chief.global_position, 2.0, 40.0, 0.8)
			cin.kick(0.4))}
	var shots: Array = []
	if first:
		var pie := at(4.6, YOU_Z - 2.6, 1.0)
		shots.append({"from": pie + Vector3(-1.9, 0.5, -1.5), "to": pie + Vector3(-1.6, 0.45, -1.3), "look": pie + Vector3(0, 0.12, 0.2), "time": 2.4, "fov": 40.0, "dof": "look", "call": func() -> void:
			for k in 4:
				story.call("after", 0.3 + 0.5 * k, func() -> void:
					snd("thud", pie, -8.0 + 3.0 * k, 20.0, 0.6)
					cin.kick(0.08 + 0.07 * k))})
		shots.append(ridge)
		shots.append({"from": chief.global_position + Vector3(-1.5, 2.3, -6.2), "to": chief.global_position + Vector3(-1.2, 2.2, -5.6), "look": chief.global_position + Vector3(0, 2.1, -1.0), "time": 4.6, "fov": 44.0, "call": func() -> void:
			cin.line(DEAL[0], &"chief")
			story.call("after", 2.5, func() -> void: cin.line(DEAL[1], &"chief"))})
		shots.append(story.call("face_shot", host, 0.4, 2.0, 2.4, func() -> void:
			host.express(&"worried", 0.1)
			story.call("say", host, "herd1", "He's got a point.")))
		shots.append({"from": at(3.4, -15.4, 2.6), "to": at(1.6, -13.9, 2.9), "look": at(0, 6.0, 1.6), "time": 3.0, "fov": 56.0, "call": func() -> void:
			town.call("ring_bell", 8.0)
			host.clip(&"rear")
			host.express(&"determined", 0.1)
			story.call("say", host, "herd2", "PIES! EVERYPONY! PIES!")})
	else:
		shots.append(ridge)
		shots.append(story.call("face_shot", host, 0.4, 2.0, 2.2, func() -> void:
			town.call("ring_bell", 8.0)
			host.express(&"determined", 0.1)
			story.call("say", host, "herd_again", ["PIES! EVERYPONY! PIES!", "They brought their own!", "Wind's up! Watch the dust!"][kind])))
	await story.call("film", shots)
	for b in line:
		if is_instance_valid(b):
			b.queue_free()
	town.set("hour", 0.16)
	town.set("clock_at", 12.0)


# --- noon -----------------------------------------------------------------------------------------------

func _play() -> void:
	state = PLAY
	t = 0.0
	ranch.call("_place_player", at(0.0, YOU_Z), PI)
	player.set_physics_process(false)
	(player.get_node(^"Visuals") as Node3D).rotation.y = PI
	_was = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_set.add_child(_cam)
	_cam.fov = 56.0
	_cam.far = 900.0
	_aim_lens(1.0)
	_cam.current = true
	_ring.visible = true
	if kind == 2:
		_blow()
	story.call("_loop", "train_loop", -14.0)
	story.call("_hint", "%s %s: along the bales   %s: throw" % [story.call("key", &"move_left"), story.call("key", &"move_right"), story.call("key", &"interact")])


func _aim_lens(k: float) -> void:
	var to := at(px * 0.72, YOU_Z - 7.0, 4.5)
	_cam.global_position = to if k >= 1.0 else _cam.global_position.lerp(to, k)
	_cam.look_at(at(px * 0.55, 12.0, 0.6))
	if _shake > 0.0:
		_cam.h_offset = randf_range(-1, 1) * _shake * 0.22
		_cam.v_offset = randf_range(-1, 1) * _shake * 0.22
	else:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0


## Dust across the street, thick in the middle of it: you see them late.
func _blow() -> void:
	_wind = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 1.7, 9.0)
	pm.direction = Vector3(1, 0, 0)
	pm.spread = 6.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 10.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 2.4
	pm.scale_max = 4.6
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	_wind.process_material = pm
	var q := QuadMesh.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = gt
	m.albedo_color = Color("efc48c")
	q.material = m
	_wind.draw_pass_1 = q
	_wind.amount = 60
	_wind.lifetime = 2.2
	_wind.preprocess = 2.2
	_wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wind.visibility_aabb = AABB(Vector3(-4, -4, -12), Vector3(28, 10, 24))
	_set.add_child(_wind)
	_wind.global_position = at(-8.0, 19.0, 1.6)


func _process(delta: float) -> void:
	if state != PLAY and state != CHIEF:
		return
	if not _here():
		leave()
		return
	if Cinematic.is_playing():
		return
	t += delta
	_you(delta)
	if state == PLAY:
		while _next < WAVES.size() and t >= float(WAVES[_next][0]):
			_send_one(WAVES[_next])
			_next += 1
		if _next >= WAVES.size() and herd.is_empty():
			_chief_comes()
	for b in herd.duplicate():
		_run(b, delta)
	_fly(delta)
	_mark()
	_rumble(delta)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_aim_lens(1.0 - exp(-7.0 * delta))
	if standing <= 0 and state in [PLAY, CHIEF]:
		_end(false)


func _you(delta: float) -> void:
	_cool -= delta
	_dizzy -= delta
	# (The lens looks down the street: her left is the street's right.)
	var go := Input.get_axis(&"move_right", &"move_left") if _dizzy <= 0.0 else 0.0
	px = clampf(px + go * 6.6 * delta, -HALF, HALF)
	player.global_position = at(px, YOU_Z)
	var vis := player.get_node(^"Visuals") as Node3D
	vis.rotation.y = lerp_angle(vis.rotation.y, PI + go * 0.9, 1.0 - exp(-12.0 * delta))
	var an: AnimationPlayer = player.call("get_animation_player")
	if _dizzy <= 0.0 and not throwing(an):
		var clip := &"trot" if absf(go) > 0.2 else &"idle"
		if an != null and an.has_animation(clip) and an.current_animation != clip:
			an.play(clip, 0.1)
	if Input.is_action_just_pressed(&"interact") and _cool <= 0.0 and _dizzy <= 0.0:
		_cool = AGAIN_IN
		_throw()


## A throw is seen through to its end, and is over by the time she can throw again. (At its own pace a fifth of it was seen: her
## legs took over each time, clip watch 2026-12-31.)
const SEEN := 0.92


static func throwing(an: AnimationPlayer) -> bool:
	return an != null and an.is_playing() and an.current_animation == "rear" and an.current_animation_position < an.current_animation_length * SEEN


func _throw() -> void:
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.has_animation(&"rear"):
		an.play(&"rear", 0.06, an.get_animation(&"rear").length * SEEN / AGAIN_IN)
		# (play() of what is on already only lets it go on.)
		an.seek(0.0)
	var p: Node3D = story.call("_pie")
	_set.add_child(p)
	p.scale = Vector3.ONE * 1.25
	p.global_position = at(px, YOU_Z + 0.9, 1.7)
	snd("pie_fly", p.global_position, 0.0, 18.0, randf_range(1.1, 1.3))
	_pies.append({"n": p, "x": px, "z": YOU_Z + 0.9, "k": 0.0, "mine": true})


## The nearest in front of `x`, past `z`; heart counts, the fed do not.
func ahead(x: float, z: float) -> Dictionary:
	var best := {}
	for b in herd:
		if b.state in ["fed", "gone", "wall"] or float(b.z) - reach_of(b) < z:
			continue
		if absf(float(b.x) - x) < WIDE * float((b.n as Node3D).get("size")) + 0.15 and (best.is_empty() or float(b.z) < float(best.z)):
			best = b
	return best


static func reach_of(b: Dictionary) -> float:
	return 2.0 * float((b.n as Node3D).get("size"))


## Would one now land, or bounce?
static func is_up(b: Dictionary) -> bool:
	return b.kind == "chief" and float((b.n as Node3D).get("gape")) > 0.5 or b.kind != "chief" and float((b.n as Node3D).get("low")) < 0.5


func _fly(delta: float) -> void:
	for p in _pies.duplicate():
		var n: Node3D = p.n
		if p.mine:
			var was := float(p.z)
			p.z = was + THROW * delta
			var b := ahead(p.x, was)
			var up := 1.7 + 0.8 * sin(minf((float(p.z) - YOU_Z) / 26.0, 1.0) * PI)
			if not b.is_empty():
				var f: Vector3 = b.n.call("face")
				up = lerpf(up, f.y - at(p.x, p.z).y, clampf(1.0 - (float(b.z) - float(p.z)) / 14.0, 0.0, 1.0))
			n.global_position = at(p.x, p.z, up)
			n.rotation = Vector3(-(float(p.z) - YOU_Z) * 0.10 - 1.1, 0, float(p.z) * 0.5)
			if not b.is_empty() and float(b.z) - reach_of(b) <= float(p.z):
				_pies.erase(p)
				_lands(b, n)
			elif float(p.z) > 27.0:
				_pies.erase(p)
				snd("splat", n.global_position, -6.0, 14.0)
				story.call("puff", n.global_position - Vector3(0, up, 0), 0.4, Color("fff4dc"), 0.4, 0.5)
				n.queue_free()
		else:
			p.k = float(p.k) + delta / 1.15
			var k := float(p.k)
			n.global_position = (p.from as Vector3).lerp(at(p.x, YOU_Z, 1.5), k) + Vector3(0, 3.6 * sin(PI * k), 0)
			n.rotation = Vector3(k * 7.0, 0, k * 3.0)
			var mark: MeshInstance3D = p.ring
			mark.scale = Vector3(1, 0.3, 1) * lerpf(1.5, 0.75, k)
			if k >= 1.0:
				_pies.erase(p)
				mark.queue_free()
				n.queue_free()
				if absf(px - float(p.x)) < 0.95:
					_dizzy = 0.9
					_shake = 0.6
					story.call("_splat", player)
					story.call("your_clip", &"startle")
					story.call("after", 1.3, func() -> void: story.call("_wipe", player))
				else:
					snd("splat", at(p.x, YOU_Z), -2.0, 14.0)


func _lands(b: Dictionary, pie: Node3D) -> void:
	var n: Node3D = b.n
	if b.kind == "heart":
		# Out of the air, on the run.
		snd("ursa/gulp", n.global_position, 2.0, 20.0, 1.5)
		pie.queue_free()
		n.set("happy", 1.0)
		return
	if not is_up(b):
		snd("bonk", pie.global_position, 2.0, 22.0)
		var from := pie.global_position
		var tw := pie.create_tween()
		var side := -1.0 if randf() < 0.5 else 1.0
		tw.tween_method(func(k: float) -> void:
			pie.global_position = from + Vector3(side * 2.6 * k, 3.4 * sin(PI * minf(k * 1.1, 1.0)) - 1.6 * k, -2.0 * k)
			pie.rotation += Vector3(0.3, 0, 0.2), 0.0, 1.0, 0.7)
		tw.tween_callback(pie.queue_free)
		return
	pie.queue_free()
	snd("splat", n.call("face"), 4.0, 26.0)
	if b.kind == "chief":
		mouthfuls += 1
		n.set("gape", 0.0)
		b.k = 0.0
		b.state = "chew"
		snd("ursa/gulp", n.global_position, 6.0, 30.0, 0.8)
		_shake = 0.25
		if mouthfuls >= MOUTHFULS:
			_end(true)
		else:
			Bark.pop(n, ["Hm.", "...Hm!"][mouthfuls - 1], 1.2)
		return
	b.state = "fed"
	b.k = 0.0
	fed += 1
	_wear(n)
	if _clap <= 0.0:
		_clap = 2.5
		var folk: Array = (story.get("_folk") as Array).filter(func(f: Dictionary) -> bool: return (f.n as Node3D).visible and not f.has("off"))
		if not folk.is_empty():
			((folk[fed % folk.size()] as Dictionary).n as StageActor).clip(&"laugh")


func _wear(n: Node3D) -> void:
	var s := GameProps.make(&"ap_splat")
	(n.get("_parts") as Dictionary)["Head"].add_child(s)
	s.position = Vector3(0, -0.12, 1.08)
	s.create_tween().tween_property(s, "scale", Vector3.ONE * 1.35, 0.22).from(Vector3(2.3, 2.3, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	n.set_meta(&"splat", s)


# --- them -------------------------------------------------------------------------------------------------

func _send_one(row: Array) -> void:
	var what: String = row[1]
	if what == "heart":
		var h := _bull(&"bf_heart", 1.0, 7.0, 44.0)
		h.call("dust", true)
		herd.append({"n": h, "kind": "heart", "lane": float(row[2]), "x": 7.0, "z": 44.0, "v": 10.5, "state": "run", "k": 0.0})
		return
	var b := _bull(Buffalo.KINDS[_next % 3], randf_range(0.9, 1.02), float(row[2]) * 2.2, FROM_Z)
	b.call("dust", true)
	herd.append({"n": b, "kind": what, "lane": float(row[2]), "x": 0.0, "z": FROM_Z, "v": 8.2 + 0.05 * _next, "state": "run", "k": 0.0,
		"pie": kind == 1 and _next % 3 == 1 and what != "low"})


## Round either side of the clock, and then its own lane.
static func lane_x(lane: float, z: float, weave: float) -> float:
	var side := 1.0 if lane > 0.0 or is_zero_approx(lane) and weave >= 0.0 else -1.0
	return lerpf(lane + weave * smoothstep(26.0, 20.0, z), side * maxf(absf(lane) * 1.5, 5.2), smoothstep(27.0, 34.0, z))


func _run(b: Dictionary, delta: float) -> void:
	var n: Node3D = b.n
	b.k = float(b.k) + delta
	var k := float(b.k)
	var v := float(b.v)
	match str(b.state):
		"run":
			if b.kind == "heart":
				_heart_runs(b, delta)
				return
			b.z = float(b.z) - v * delta
			n.set("pace", v)
			if b.kind == "low":
				# Down for a second and a half, up for one.
				n.set("low", 0.0 if fposmod(k, 2.5) > 1.5 or float(b.z) > 30.0 else 1.0)
			if bool(b.get("pie", false)) and float(b.z) < 21.0:
				b.pie = false
				_throws(b)
			if float(b.z) < WALL_Z + 2.1:
				_through(b)
		"fed":
			# It sits back on its heels, finds out what it is, and goes and tells the others.
			v = v * maxf(0.0, 1.0 - k * 2.2)
			b.z = float(b.z) - v * delta
			n.set("pace", v)
			n.set("licking", k > 0.35 and k < 2.0)
			n.set("happy", smoothstep(0.7, 1.1, k) * (1.0 if k < 2.0 else 0.0))
			if k > 2.0:
				n.rotation.y = lerp_angle(n.rotation.y, PI, 1.0 - exp(-5.0 * delta))
				b.z = float(b.z) + 7.0 * smoothstep(2.0, 2.7, k) * delta
				b.lane = move_toward(float(b.lane), 4.4 if float(b.lane) >= 0.0 else -4.4, delta * 3.0)
				n.set("pace", 6.0)
			if float(b.z) > 50.0:
				_gone(b)
				return
		"gone":
			# Up the street behind you, with whatever was on the table.
			b.z = float(b.z) - v * 1.2 * delta
			n.set("pace", v)
			if float(b.z) < -24.0:
				_gone(b)
				return
		"walk", "bellow", "chew", "back":
			_chief(b, delta)
	var weave := 1.9 * sin(k * 1.9) if b.kind == "weave" and b.state == "run" else 0.0
	if b.kind != "chief":
		b.x = lane_x(b.lane, b.z, weave)
	var was := n.global_position
	n.global_position = at(b.x, b.z)
	if b.state == "run":
		var d := n.global_position - was
		n.rotation.y = lerp_angle(n.rotation.y, clampf(atan2(-d.x, -d.z), -0.6, 0.6) if d.length() > 0.001 else 0.0, 1.0 - exp(-9.0 * delta))


func _gone(b: Dictionary) -> void:
	herd.erase(b)
	(b.n as Node3D).queue_free()


## Which bale that was, or -1: there is a hole there already.
func bale_at(x: float) -> int:
	var i := clampi(roundi((x + 4.2) / 2.1), 0, BALES - 1)
	return i if is_instance_valid(bales[i]) else -1


func _through(b: Dictionary) -> void:
	b.state = "gone"
	_smash(bale_at(b.x))
	_heckle()


func _smash(i: int) -> void:
	_shake = 1.0
	if i < 0:
		return
	var hay := bales[i]
	bales[i] = null
	standing -= 1
	snd("ursa/hay", hay.global_position, 6.0, 30.0)
	snd("ursa/crash", hay.global_position, 0.0, 30.0)
	var from := hay.global_position
	var side := -1.0 if from.x < player.global_position.x else 1.0
	var tw := hay.create_tween()
	tw.tween_method(func(k: float) -> void:
		hay.global_position = from + Vector3(side * 5.0 * k, 5.0 * sin(PI * k), -9.0 * k)
		hay.rotation = Vector3(-k * 9.0, k * 3.0, k * 5.0 * side), 0.0, 1.0, 0.95)
	tw.tween_callback(hay.queue_free)
	for k in 7:
		story.call("puff", from + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 1.0), 0), 0.4, Color("e2b765"), 0.8, 0.8, Vector3(randf_range(-2, 2), 0.6, randf_range(-3, 0)))


const HECKLES := ["That was load-bearing hay!", "He took a pie AND a bale!", "Two left. Two!", "ONE left!"]
func _heckle() -> void:
	if standing > 0 and standing < BALES:
		story.call("_bark", HECKLES[clampi(BALES - 1 - standing, 0, 3)])


func _throws(b: Dictionary) -> void:
	var p: Node3D = story.call("_pie")
	_set.add_child(p)
	p.scale = Vector3.ONE * 1.4
	var mark: MeshInstance3D = fun.call("_ring")
	_set.add_child(mark)
	mark.global_position = at(px, YOU_Z, 0.1)
	(mark.material_override as StandardMaterial3D).albedo_color = Color("ff5a4a")
	snd("pie_fly", (b.n as Node3D).global_position, 4.0, 30.0, 0.8)
	_pies.append({"n": p, "x": px, "z": 0.0, "k": 0.0, "mine": false, "from": b.n.call("face"), "ring": mark})


## She runs down the street like water, over the bales, and stands on the end of them to watch.
func _heart_runs(b: Dictionary, delta: float) -> void:
	var n: Node3D = b.n
	var k := float(b.k)
	if float(b.z) > WALL_Z + 0.6:
		b.z = float(b.z) - float(b.v) * delta
		var goal := 3.4 * sin(k * 2.6)
		if float(b.z) < 8.0:
			goal = 4.2
		b.x = lerpf(float(b.x), goal, 1.0 - exp(-4.5 * delta))
		var up := 1.3 * maxf(0.0, sin(k * 5.2)) + maxf(0.0, 1.9 - absf(float(b.z) - WALL_Z - 3.0) * 0.7)
		var was := n.global_position
		n.global_position = at(b.x, b.z, up)
		var d := n.global_position - was
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))
		n.set("pace", 10.5)
		n.set("happy", move_toward(float(n.get("happy")), 0.0, delta * 2.0))
		return
	b.state = "wall"
	_heart = n
	n.set("pace", 0.0)
	n.set("happy", 0.0)
	n.call("dust", false)
	herd.erase(b)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", at(4.6, WALL_Z, 0.94), 0.18)
	tw.parallel().tween_property(n, "rotation:y", 0.7, 0.3)
	tw.tween_callback(func() -> void:
		snd("ursa/hay", n.global_position, 0.0, 20.0)
		Bark.pop(n, "Nice arm.", 1.8))


# --- him ---------------------------------------------------------------------------------------------------

func _chief_comes() -> void:
	state = CHIEF
	var c := _bull(&"bf_chief", 1.45, 0.0, 33.0)
	c.call("dust", true)
	herd.append({"n": c, "kind": "chief", "lane": 0.0, "x": 5.6, "z": 40.0, "v": 5.4, "state": "walk", "k": 0.0})
	snd("ursa/roar", at(0, 36), 4.0, 50.0, 0.7)
	_shake = 1.0
	story.call("_bark", "That one's the Chief!")
	if is_instance_valid(_heart):
		story.call("after", 2.4, func() -> void:
			if is_instance_valid(_heart):
				Bark.pop(_heart, "He opens it to yell.", 2.2))


func _chief(b: Dictionary, delta: float) -> void:
	var n: Node3D = b.n
	var k := float(b.k)
	match str(b.state):
		"walk":
			n.set("low", 0.75)
			n.set("licking", false)
			n.set("gape", move_toward(float(n.get("gape")), 0.0, delta * 6.0))
			b.z = float(b.z) - float(b.v) * delta
			b.x = lerpf(float(b.x), clampf(px, -2.6, 2.6) if float(b.z) < 30.0 else 5.6, 1.0 - exp(-1.3 * delta))
			n.set("pace", b.v)
			if float(b.z) < WALL_Z + 3.6:
				_smash(_nearest_bale(b.x))
				_heckle()
				b.state = "back"
				b.k = 0.0
			elif k > 1.5 and float(b.z) < 27.0:
				b.state = "bellow"
				b.k = 0.0
				snd("ursa/huff", n.global_position, 4.0, 40.0, 0.7)
		"bellow":
			# A breath first, and then all of it.
			n.set("pace", 0.0)
			n.set("low", lerpf(0.75, 0.0, smoothstep(0.0, 0.3, k)))
			n.set("gape", smoothstep(0.32, 0.45, k) * (1.0 - smoothstep(1.35, 1.5, k)))
			if k > 0.4 and k - delta <= 0.4:
				snd("ursa/roar", n.global_position, 5.0, 50.0, 0.85)
				_shake = 0.8
			if k > 1.5:
				b.state = "walk"
				b.k = 0.0
		"chew":
			n.set("low", 0.0)
			n.set("pace", 0.0)
			n.set("licking", k > 0.5)
			if k > 1.4:
				b.state = "walk"
				b.k = 0.0
		"back":
			n.set("low", 0.75)
			b.z = float(b.z) + 13.0 * delta
			n.set("pace", 8.0)
			if k > 1.3:
				b.state = "walk"
				b.k = 0.0
	n.rotation.y = lerp_angle(n.rotation.y, 0.0, 1.0 - exp(-5.0 * delta))


func _nearest_bale(x: float) -> int:
	var best := -1
	for i in BALES:
		if is_instance_valid(bales[i]) and (best < 0 or absf(BALE_X[i] - x) < absf(BALE_X[best] - x)):
			best = i
	return best


## Gold under a face that is up, red under a head that is down.
func _mark() -> void:
	var b := ahead(px, YOU_Z)
	_ring.visible = not b.is_empty() and float(b.z) < 34.0 and b.kind != "heart"
	if _ring.visible:
		_ring.global_position = at(b.x, float(b.z) - 1.0, 0.12)
		_ring.scale = Vector3(1, 0.3, 1) * 1.7 * float((b.n as Node3D).get("size"))
		(_ring.material_override as StandardMaterial3D).albedo_color = Color("ffd24a") if is_up(b) else Color("d8483a")


func _rumble(delta: float) -> void:
	_clap -= delta
	var near := 99.0
	for b in herd:
		if b.state != "fed":
			near = minf(near, float(b.z))
	story.call("_loop_at", clampf(-6.0 - (near - WALL_Z) * 0.45, -40.0, -5.0))
	_step_t -= delta
	if _step_t <= 0.0 and near < 60.0:
		_step_t = 0.29
		snd("ursa/far_step", at(0, clampf(near, 0.0, 40.0)), -8.0, 26.0, randf_range(1.2, 1.5))
		_shake = maxf(_shake, clampf(0.22 - near * 0.006, 0.0, 0.2))


# --- and then ------------------------------------------------------------------------------------------------

func _hands_back() -> void:
	story.call("_loop", "", 0.0)
	if is_instance_valid(_was):
		_was.current = true
	player.set_physics_process(true)
	story.call("your_clip", &"idle")
	story.call("_wipe")


func _end(won: bool) -> void:
	if state == OVER:
		return
	state = OVER
	_ring.visible = false
	for p in _pies:
		(p.n as Node3D).queue_free()
		if p.has("ring"):
			(p.ring as Node3D).queue_free()
	_pies.clear()
	var full := worth(fed, maxi(standing, 0), won, true)
	var first_win := won and not bool(story.call("flag", "herd_done"))
	# Paid before the film, so that skipping it or closing the game costs nothing.
	var bits := DayPay.take(_val, _keep, "herd", _day_of, full, worth(fed, maxi(standing, 0), won, false))
	(ranch.get("_economy") as Object).call("grant", bits)
	var best := int(_val("herd_best", 0))
	_keep("herd_best", maxi(best, full))
	if won:
		story.call("set_flag", "herd_done")
	if won:
		await _yum(first_win)
	else:
		await _they_win()
	if not is_inside_tree():
		return
	var words := "%d buffalo fed" % fed
	if full > best and best > 0:
		words += "  Best yet!"
	story.call("_hint", words + "  +%d bits" % bits)
	leave()


## It goes quiet. He has something on his chin.
func _yum(first: bool) -> void:
	var chief: Node3D = null
	for b in herd:
		if b.kind == "chief":
			chief = b.n
		else:
			(b.n as Node3D).queue_free()
	if chief == null:
		return
	herd.clear()
	_wear(chief)
	chief.set("low", 0.0)
	chief.set("gape", 0.0)
	chief.set("pace", 0.0)
	chief.set("licking", false)
	chief.global_position = at(0.0, 3.4)
	chief.rotation.y = 0.0
	var line: Array[Node3D] = []
	for i in 4:
		var b := _bull(Buffalo.KINDS[i % 3], 0.95, [-5.0, -2.9, 3.0, 5.1][i], [10.5, 8.0, 8.4, 11.0][i])
		line.append(b)
	var cin := Cinematic.shared(get_tree())
	var host := _host()
	host.global_position = at(-2.6, YOU_Z)
	host.face(chief.global_position)
	var f := at(0.0, 0.6, 2.1)
	_hands_back()
	ranch.call("_place_player", at(0.6, YOU_Z), PI)
	var folk: Array = story.get("_folk")
	for fk: Dictionary in folk:
		(fk.n as StageActor).clip(&"idle")
	var shots: Array = [
		{"from": f + Vector3(-1.6, -0.2, -4.4), "to": f + Vector3(-1.3, -0.1, -3.6), "look": f + Vector3(0, 0.1, 0.4), "time": 3.8, "fov": 40.0, "dof": "look", "call": func() -> void:
			story.call("after", 1.5, func() -> void:
				chief.set("licking", true)
				snd("lick", f, 2.0, 16.0, 0.7))},
		{"from": at(1.2, -3.2, 1.9), "to": at(0.9, -3.6, 1.8), "look": at(-1.0, -9.4, 1.3), "time": 2.0, "fov": 48.0},
		{"from": f + Vector3(0.5, 0.0, -3.0), "to": f + Vector3(0.45, 0.0, -2.7), "look": f + Vector3(0, 0.15, 0.4), "time": 2.8, "fov": 42.0, "dof": "look", "call": func() -> void:
			chief.set("licking", false)
			story.call("after", 0.5, func() -> void:
				chief.set("gape", 0.5)
				cin.line("...Yum.", &"chief")
				for b in line:
					b.set("happy", 1.0)
				snd("gorge/cheer", at(0, -8), 2.0, 40.0)
				story.call("after", 0.5, func() -> void: chief.set("gape", 0.0)))},
	]
	if first:
		shots.append_array([
			{"from": at(-27.0, 21.6, 2.5), "to": at(-28.4, 21.2, 2.4), "look": at(-44.0, 20.6, 1.4), "time": 4.6, "fov": 58.0, "call": func() -> void:
				# Down the middle row of the orchard, where there never were any trees.
				for i in 4:
					var b := line[i]
					b.set("happy", 0.0)
					b.call("dust", true)
					b.set("pace", 8.0)
					b.rotation.y = -PI * 0.5
					Cinematic.cue(self).tween_method(func(k: float) -> void:
						if is_instance_valid(b):
							b.global_position = at(lerpf(-52.0, -14.0, k) - 5.0 * i, 21.0 + (1.0 if i % 2 else -1.0)), 0.0, 1.0, 5.0)
				cin.line("You keep the trees. We keep the way.", &"chief")},
			story.call("face_shot", host, 0.4, 2.0, 3.0, func() -> void:
				host.express(&"grin", 0.1)
				story.call("say", host, "deal", "Same time tomorrow? I'll bake!")),
			# She has not looked at you. She is looking at the rails.
			{"from": at(6.6, -9.4, 2.7), "to": at(6.3, -8.8, 2.7), "look": at(4.6, -5.4, 2.35), "time": 4.6, "fov": 40.0, "dof": "look", "setup": func() -> Dictionary:
				if not is_instance_valid(_heart):
					_heart = _bull(&"bf_heart", 1.0, 4.6, WALL_Z)
				_heart.global_position = at(4.6, WALL_Z, 0.94 if is_instance_valid(bales[4]) else 0.0)
				_heart.rotation.y = 0.35
				return {}, "call": func() -> void:
				story.call("after", 1.4, func() -> void: cin.line("The yellow train never stops for pie.", &"heart"))},
		])
	else:
		shots.append(story.call("face_shot", host, 0.4, 2.0, 2.4, func() -> void:
			host.express(&"grin", 0.1)
			story.call("say", host, "deal2", "Every time. Every single time.")))
	await story.call("film", shots)


## No bales left. They were only ever after the pies.
func _they_win() -> void:
	for b in herd:
		(b.n as Node3D).queue_free()
	herd.clear()
	_hands_back()
	ranch.call("_place_player", at(0.6, YOU_Z), PI)
	var host := _host()
	host.global_position = at(-2.0, YOU_Z - 0.6)
	host.face(at(3.8, YOU_Z - 2.6))
	var all: Array[Node3D] = []
	for r: Array in [[2.4, -10.0, -1.4, &"bf_bark"], [4.4, -13.4, 0.1 + PI, &"bf_soil"], [-2.4, -10.6, 1.4, &"bf_brick"], [0.0, -15.0, PI, &"bf_chief"]]:
		var b := _bull(r[3], 1.4 if r[3] == &"bf_chief" else 0.95, r[0], r[1])
		b.rotation.y = r[2]
		b.set("low", 0.7)
		b.set("licking", true)
		all.append(b)
	var cin := Cinematic.shared(get_tree())
	await story.call("film", [
		{"from": at(-4.6, -4.0, 3.2), "to": at(-3.6, -4.4, 3.0), "look": at(1.0, -11.6, 1.2), "time": 3.6, "fov": 60.0, "call": func() -> void:
			snd("ursa/gulp", at(2, -10), 2.0, 24.0, 0.8)
			snd("ursa/sniff", at(-2, -10), 0.0, 24.0)},
		{"from": at(1.6, -9.0, 2.6), "to": at(1.3, -9.6, 2.5), "look": at(0.0, -13.0, 2.3), "time": 3.0, "fov": 46.0, "call": func() -> void:
			all[3].set("low", 0.0)
			all[3].rotation.y = PI
			cin.line("Good town. Good pie.", &"chief")},
		story.call("face_shot", host, 0.4, 2.0, 2.8, func() -> void:
			host.express(&"sad", 0.1)
			story.call("say", host, "lost_herd", "They even did the dishes.")),
	])


## However it ended, or was walked out on: the street is a street.
func leave() -> void:
	if state == OFF:
		return
	if state in [PLAY, CHIEF]:
		_hands_back()
	state = OFF
	herd.clear()
	_pies.clear()
	bales.clear()
	_heart = null
	if is_instance_valid(_set):
		_set.queue_free()
	_set = null
	fun.call("let_go")
	var host := _host()
	if host != null and host.is_in_group(&"has_his_job"):
		# She only stood in for him.
		((story.get("_folk") as Array)[3] as Dictionary).erase("off")
		host.remove_from_group(&"has_his_job")
		story.set("host", null)
	story.set("_busy", false)
	story.set("mode", "" if bool(story.call("flag", "apple_dust")) else "wait")
	if bool(town.get("inside")):
		create_tween().tween_property(town, "hour", _hour_was, 4.0)
	town.set("clock_at", _clock_was)
	dress()


# --- from the train's window (world/appleloosa.gd) --------------------------------------------------------------

var _beside: Array[Node3D] = []
var _beside_t := 0.0
## They come up on the train from behind, run with it, and look in. `ahead_by` where the first of them is.
func run_beside(line: Node3D) -> void:
	if not _beside.is_empty():
		return
	for i in 11:
		var small := i == 10
		var b: Node3D = Buffalo.make(&"bf_heart" if small else &"bf_chief" if i == 4 else Buffalo.KINDS[i % 3], 1.0 if small else 1.4 if i == 4 else 0.95)
		line.add_child(b)
		# (Its front is -z; the train goes +x.)
		b.rotation.y = -PI * 0.5
		b.set("pace", 12.0)
		b.set_meta(&"at", Vector2(-3.2 * (i / 2) - 1.4 * (i % 2), 8.0 + 2.8 * (i % 2) + 0.4 * sin(i * 2.0)))
		b.position = Vector3(-60, 0, 12)
		b.call("dust", true)
		_beside.append(b)
	_beside_t = 0.0
	var f := func() -> void:
		if not get_tree().paused:
			_beside_step(get_process_delta_time())
	_beside_call = f
	get_tree().process_frame.connect(f)


var _beside_call: Callable
func _beside_step(delta: float) -> void:
	_beside_t += delta
	var lead := lerpf(-34.0, 13.0, smoothstep(0.0, 5.5, _beside_t)) + 1.2 * sin(_beside_t * 0.7)
	for i in _beside.size():
		var b := _beside[i]
		if not is_instance_valid(b):
			continue
		var p: Vector2 = b.get_meta(&"at")
		if i == 10:
			# Along the top of the Chief, and one long jump on to the roof.
			var c := _beside[4].position
			var k := smoothstep(8.6, 9.7, _beside_t)
			b.position = (c + Vector3(-0.4, 3.7 + 0.5 * absf(sin(_beside_t * 6.0)), 0)).lerp(Vector3(c.x - 1.0, 4.35, 0.0), k) + Vector3(0, 2.4 * sin(PI * k), 0)
			b.set("pace", 12.0)
		else:
			b.position = Vector3(lead + p.x + 0.5 * sin(_beside_t * 1.3 + i), 0, p.y + 0.3 * sin(_beside_t * 0.9 + i * 2.0))


func stop_beside() -> void:
	if _beside_call.is_valid() and get_tree().process_frame.is_connected(_beside_call):
		get_tree().process_frame.disconnect(_beside_call)
	_beside_call = Callable()
	for b in _beside:
		if is_instance_valid(b):
			b.queue_free()
	_beside.clear()


func home() -> void:
	leave()
	stop_beside()
