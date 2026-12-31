extends "res://char_games/char_game.gd"
## MINUETTE: a picture of you and her, with a self-timer. Turn the hourglass on the camera, run round into the red
## corners beside her, STAND STILL for the flash.
## 1. You and her. 2. This time Moon Dancer has to be in it too, and she walks up and down with her nose in a book: you
## choose when to turn the glass. (The other visit: a picture in the air; the corners hang high, be off the ground at
## the flash.) 3. THE CAMERA HAS LEGS. Four pink ones. It runs, the corners go where it looks: into them, and still,
## each time it stops. 4. Off comes the cloth, and there is one last picture with everypony in it.
## Every picture is a real one, taken by the camera that stands there, and hangs on the garland afterwards.
## (Made over 2026-12-27. It was a lantern you led her by; owner: "Minuet is confusing".)
##
## THE WIKI ("Amending Fences" and its gallery, "Sweet and Elite"; looked at 2026-12-27): "Hey, grab a picture of me and the
## princess, will ya?!", and we see it as the camera does: four red corners and a cross, Spike's thumb in the shot. Her
## enormous grin, teeth and all. Moon Dancer with taped black glasses, a dark sweater and her mane up any old how, who
## reads and never looks up. The party in the ruin: white columns wound with violet, a heart of curled iron with a pink
## bow, pink streamers, balloons, paper hats, and Pinkie Pie, the "secret weapon", out of nowhere. 1,729 days.
## Ours: Moon Dancer's glasses have no tape, the camera is a big old one on legs (Spike's was a small gray one).

const LookHere := preload("res://world/look_here.gd")
const RED := Color(1.0, 0.13, 0.12)
const GREEN := Color(0.35, 1.0, 0.4)
const YELLOW := Color(1.0, 0.85, 0.3)
const HIDDEN := 1 << 19
const REACH := 2.0
const NEAR_MARK := 1.15
const SAND := Color(0.98, 0.78, 0.35)
const MOON := &"moondancer"
const PINKIE := &"pinkiepie"
const BarkScript := preload("res://ui/bark.gd")

const PROPS: Array = [&"balloon", &"balloon_string", &"hourglass", &"mg_book", &"mg_camera", &"mg_cloth", &"mg_corner", &"mg_heart", &"mg_leg", &"mg_photo", &"sand_bottom", &"sand_top", &"sun_badge"]
var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
## The middle of what the camera sees, on the ground, and the flat way from there to the camera.
var frame := Vector3.ZERO
var facing := Vector3(0, 0, 1)
var wide := 3.4
## How high the corners hang (0: from the ground up).
var high := 0.0
var cam: Node3D
var box: Node3D
var legs3: Node3D
var cloth: Node3D
var pink: Array[Node3D] = []
var glass: Node3D
var sand_top: Node3D
var sand_low: Node3D
var gate: Node3D
var corners: Array[Node3D] = []
var spot: Node3D
var fill: Node3D
var here: Node3D
var ahead: Node3D
var lamp: OmniLight3D
var moon: StageActor
var book: Node3D
var pinkie: StageActor
## Pinkie Pie, or whoever is left to be in there.
var _pops_out: StringName = PINKIE
## ask (turn the glass), run (the sand runs), look (at the picture), scuttle (it moves), reveal, album
var st: StringName = &"ask"
var st_t := 0.0
var fuse := 3.0
## 0 you and her, 1 the second one, 2 it has legs, 3 everypony.
var stage := 0
var good := 0
var need := 2
var photos: Array[Node3D] = []
var _chase := 0
var _tick := 0
var _flash := 0.0
var _was_up := 0.0
var _moon_k := 0.0
var _moon_way := 1.0
var _shown := 0
var _last_ok := false
var _turn := 0.0
var _cam_from := Vector3.ZERO
var _cam_to := Vector3.ZERO
var _last_card: Node3D
## Which second picture (never the same visit twice running): &"moon" or &"jump".
static var _last_turn := -1
var turn_kind: StringName = &"moon"


func begin() -> void:
	timeout = 48.0
	show_seconds = 4.4
	shot_fades = false
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"moon", &"jump"][_last_turn] if not is_gone(MOON) else &"jump"
	_pops_out = whoever([PINKIE, &"cheerilee", &"berrypunch", &"rarity", &"lyra", &"bonbon", &"carrottop", &"applejack"] as Array[StringName])
	need = by_tier(2, 2, 3)
	StageActor.may_stand(MOON)


func arena_size() -> float:
	return 6.0


func stands_back() -> float:
	return 5.6


func _process_game(delta: float, dist: float) -> void:
	if _step < 7:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		# (A piece of it a frame: all in one was 75 ms.)
		_step += 1
		if _step == 1:
			_build()
		elif _step == 2:
			_build_gate()
		elif _step == 3:
			_build_camera()
		elif _step == 4:
			_build_marks()
			_built = true
		elif moon != null or _step == 5:
			# (Moon Dancer, her book, the light on it, before anything is shown: one thing a frame. Her body alone is 41 to 65 ms: DECISIONS.md, 2026-12-27.)
			_moon_here()
		super(delta, INF)
		return
	_always(delta)
	super(delta, dist)


# --- what stands there -------------------------------------------------------------------

func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	var to_p := (player.global_position - home) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	frame = on_ground(home - dir * 1.2)
	facing = dir
	pony_to(her_mark(), 4.0)


var _step := 0
var _glows := false


func _build_gate() -> void:
	gate = solid_sides(model(&"mg_heart", on_ground(home - dir * 4.0), 1.0, dir))
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var at := gate.global_position + right * s * (2.75 + 0.35 * k) + dir * 0.2 * k
			var b := model(&"balloon", at + Vector3(0, 2.0 + 0.55 * k, 0), 0.62)
			tint(b, [Color(1.0, 0.5, 0.75), Color(0.55, 0.8, 1.0), Color(0.99, 0.85, 0.4), Color(0.72, 0.55, 0.95)][k + (2 if s > 0.0 else 0)])
			part(&"balloon_string", b, Vector3(0, -0.5, 0))


func _build_camera() -> void:
	cam = Node3D.new()
	add_child(cam)
	var whole := GameProps.make(&"mg_camera")
	cam.add_child(whole)
	box = whole.find_child("Box*", true, false) as Node3D
	legs3 = whole.find_child("Legs*", true, false) as Node3D
	# They gave it to her. For nothing.
	var badge := part(&"sun_badge", box, Vector3(0, -0.09, -0.37), 0.17)
	badge.rotation.y = PI
	glass = Node3D.new()
	box.add_child(glass)
	glass.position = Vector3(0, 0.6, -0.2)
	glass.scale = Vector3.ONE * 0.46
	part(&"hourglass", glass)
	sand_top = Node3D.new()
	glass.add_child(sand_top)
	sand_top.position = Vector3(0, 0.02, 0)
	part(&"sand_top", sand_top)
	sand_low = Node3D.new()
	glass.add_child(sand_low)
	sand_low.position = Vector3(0, -0.52, 0)
	part(&"sand_bottom", sand_low)
	tint(sand_top, SAND, 0.35)
	tint(sand_low, SAND, 0.35)
	_sand(0.0)
	cloth = part(&"mg_cloth", cam)
	cloth.visible = false
	for k in 4:
		var l := part(&"mg_leg", cam, _leg_at(k))
		tint(l, Color(0.96, 0.62, 0.77))
		l.visible = false
		pink.append(l)
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.4
	round_.height = 1.8
	cs.shape = round_
	cs.position.y = 0.9
	body.add_child(cs)
	cam.add_child(body)
	gives_way(body)
	lamp = OmniLight3D.new()
	lamp.omni_range = 11.0
	lamp.light_energy = 0.0
	lamp.light_color = Color(1.0, 0.97, 0.88)
	lamp.position = Vector3(0.5, 2.0, 0.6)
	cam.add_child(lamp)
	_put_cam(_cam_spot())


## What it sees.
func _build_marks() -> void:
	for k in 4:
		var c := model(&"mg_corner", frame, 1.0)
		c.rotation = Vector3.ZERO
		for m: Node in c.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).layers = HIDDEN
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corners.append(c)
	_corners(RED)
	spot = marker(your_mark(), YELLOW)
	here = marker(cam.global_position - facing * 0.2, YELLOW)
	here.visible = false
	ahead = ground_cue(frame, Color(0.8, 0.5, 1.0), 0.6)
	ahead.visible = false
	for d: Node3D in [spot, here, ahead]:
		(d as Decal).layers = HIDDEN


## (Its middle is open: you may run through the heart's gate, not through the columns.)
func solid_sides(n: Node3D) -> Node3D:
	for s: float in [-1.0, 1.0]:
		var body := StaticBody3D.new()
		body.collision_layer = PROPS_MASK
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.34
		c.height = 2.6
		cs.shape = c
		body.add_child(cs)
		add_child(body)
		body.global_position = n.global_position + right * 2.3 * s + Vector3(0, 1.3, 0)
		gives_way(body)
	return n


func _leg_at(k: int) -> Vector3:
	return Vector3(0.24 if k % 2 == 0 else -0.24, 0.0, -0.12 if k < 2 else -1.25)


func your_mark() -> Vector3:
	return on_ground(frame + _side() * (0.75 if stage < 3 else 0.9))


func her_mark() -> Vector3:
	return on_ground(frame - _side() * (0.75 if stage < 3 else 0.9))


func _side() -> Vector3:
	return Vector3(-facing.z, 0, facing.x)


## Where it stands for the picture it is about to take.
func _cam_spot() -> Vector3:
	var far: float = [4.0, 5.6, 3.6, 5.4][stage]
	return on_ground(frame + facing * far)


func _put_cam(at: Vector3) -> void:
	cam.global_position = at
	var to := (frame - at) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		cam.global_basis = Basis.looking_at(-to.normalized(), Vector3.UP)


func _sand(k: float) -> void:
	sand_top.scale = Vector3.ONE * maxf(1.0 - k, 0.02)
	sand_low.scale = Vector3(1.0, maxf(k, 0.02), 1.0)


## The four corners, upright, as the camera has them.
func _corners(color: Color) -> void:
	var s := -_side()
	var tall := 2.5
	for k in 4:
		var l := -1.0 if k % 2 == 0 else 1.0
		var up := k < 2
		var c := corners[k]
		c.global_position = frame + facing * 0.75 + s * (wide * 0.5) * l + Vector3(0, high + (tall if up else 0.12), 0)
		# (Till the glass is running they frame nothing: four red bars in the air. Only the moon has you choose by them.)
		c.visible = st != &"ask" or stage == 1
		var x := s * -l
		var y := Vector3.UP * (1.0 if up else -1.0)
		c.global_basis = Basis(x, y, x.cross(y))
	if color != _corner_color:
		_corner_color = color
		for c in corners:
			tint(c, color, 1.3)


var _corner_color := Color.BLACK
var _smiled := false


# --- Moon Dancer, who reads --------------------------------------------------------------

func _moon_here() -> void:
	if moon != null:
		_moon_reads()
		return
	if is_gone(MOON) or not StageActor.may_stand(MOON):
		return
	if StageActor.out_there(get_tree(), MOON):
		moon = StageActor.spawn(self, MOON, _moon_at(_moon_k))
		moon.twin = true
	else:
		moon = StageActor.spawn(self, MOON, _moon_at(_moon_k)).only_one()


## One thing a frame.
func _moon_reads() -> void:
	if book != null:
		if not _glows:
			_glows = true
			HornGlow.cast(moon, 90.0, [book])
		return
	book = part(&"mg_book", moon, Vector3(0, 1.12, -1.12), 0.9)
	book.rotation.x = deg_to_rad(38.0)
	moon.express(&"deadpan", 0.0)
	moon.clip(&"idle")


## Her beat, across behind the two of you: k is -1 to 1.
func _moon_at(k: float) -> Vector3:
	return on_ground(frame_a() - dir * 1.35 + right * 3.3 * k)


func frame_a() -> Vector3:
	return home - dir * 1.2


func moon_speed() -> float:
	return by_tier(1.05, 1.2, 1.35)


func _moon_walks(delta: float) -> void:
	if moon == null or book == null:
		return
	if not _smiled:
		book.position.y = 1.12 + 0.025 * sin(t * 2.1)
	if turn_kind != &"moon" or stage == 3:
		# Beside the column. Reading.
		_moon_to(on_ground(frame_a() - dir * 1.7 + right * (2.1 if stage == 3 else 2.9)), dir, delta)
		return
	_moon_k += _moon_way * moon_speed() / 3.3 * delta
	if absf(_moon_k) >= 1.0:
		_moon_k = clampf(_moon_k, -1.0, 1.0)
		_moon_way = -_moon_way
	moon.global_position = _moon_at(_moon_k)
	_moon_yaw(right * _moon_way, delta)
	moon.clip(&"walk")


func _moon_to(at: Vector3, look: Vector3, delta: float) -> void:
	var to := (at - moon.global_position) * Vector3(1, 0, 1)
	if to.length() > 0.08:
		moon.global_position = on_ground(moon.global_position.move_toward(at, delta * 1.8))
		_moon_yaw(to, delta)
		moon.clip(&"walk")
	else:
		_moon_yaw(look, delta)
		moon.clip(&"idle")


func _moon_yaw(way: Vector3, delta: float) -> void:
	moon.rotation.y = lerp_angle(moon.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-7.0 * delta))


func _moon_in(k: float) -> bool:
	return absf(k) * 3.3 < wide * 0.5 - 0.2


## Where she will be `secs` from now.
func _moon_then(secs: float) -> float:
	var k := _moon_k + _moon_way * moon_speed() / 3.3 * secs
	if k > 1.0:
		k = 2.0 - k
	elif k < -1.0:
		k = -2.0 - k
	return k


# --- all the time ------------------------------------------------------------------------

func _always(delta: float) -> void:
	_moon_here()
	_next_hat()
	_moon_walks(delta)
	see_past(gate, 1.3, 1.9, delta)
	_flash = maxf(_flash - delta * 4.0, 0.0)
	lamp.light_energy = 9.0 * _flash * _flash
	if _turn > 0.0:
		_turn = maxf(_turn - delta / 0.35, 0.0)
		glass.rotation.x = PI * _turn
	var running := st == &"scuttle" and phase == &"play"
	if cloth.visible:
		for k in 4:
			var a := t * 26.0 + PI * (float(k % 2) + float(k / 2))
			var home_at := _leg_at(k)
			pink[k].position = home_at + (Vector3(0, 0.16 * maxf(0.0, sin(a)), 0.2 * cos(a)) if running else Vector3.ZERO)
			pink[k].rotation.x = 0.5 * cos(a) if running else 0.0
		box.position.y = 1.3 + (0.06 * absf(sin(t * 26.0)) if running else 0.015 * sin(t * 5.0))
		cloth.position.y = box.position.y - 1.3
		cloth.rotation.z = 0.05 * sin(t * 26.0) if running else 0.04 * sin(t * 3.0)


# --- her show ----------------------------------------------------------------------------

func her_place() -> Vector3:
	return on_ground(cam.global_position - _side() * 1.0 + facing * 0.1) if _built and cam != null else Vector3.INF


func demo_focus() -> Vector3:
	return frame + facing * 1.4 + Vector3(0, 1.0, 0)


## She turns the glass herself, runs round into the picture, grins; and there is a hole in it beside her.
func demo(_delta: float, s: float) -> void:
	match _shown:
		0:
			_shown = 1
			pony.global_position = on_ground(cam.global_position - _side() * 1.0 + facing * 0.1)
			pony_face(cam.global_position)
			show_mood(&"happy", 4.0)
		1:
			if s > 0.35:
				_shown = 2
				_start_glass(1.9)
				pony_act(&"nod")
		2:
			if s > 0.6:
				_shown = 3
				pony_to(her_mark(), 7.0)
		3:
			if s > 1.75:
				_shown = 4
				pony_face(cam.global_position)
				show_mood(&"grin", 6.0)
		4:
			if s > 2.3:
				_shown = 5
				_shoot(false)
				say("Hey! Get in my picture!")
				_corners(RED)
	if s > 0.35 and s < 2.3:
		var k := (s - 0.35) / 1.95
		_sand(k)
		_ticks(k)
	spot.visible = s > 2.3 and fmod(s, 0.4) < 0.28


func start_play() -> void:
	spot.visible = false
	pony_to(her_mark(), 5.0)
	_ask()
	LookHere.at(self, cam.global_position)


# --- the round ---------------------------------------------------------------------------

func _to(s: StringName) -> void:
	st = s
	st_t = 0.0


## The glass is yours to turn.
func _ask() -> void:
	_to(&"ask")
	_sand(0.0)
	if fill != null:
		fill.queue_free()
		fill = null
	_put_cam(_cam_spot())
	_corners(RED)
	here.visible = true
	here.global_position = on_ground(cam.global_position + facing * 0.9)


func _start_glass(secs: float) -> void:
	fuse = secs
	_tick = 0
	_turn = 1.0
	sound(&"reel_stop", cam.global_position)


func can_act() -> bool:
	return phase == &"play" and st == &"ask" and stage != 2 and flat(player.global_position, cam.global_position) < REACH


func act() -> void:
	if not can_act():
		return
	_start_glass(_secs())
	_run()


func _secs() -> float:
	var s: float = [3.2, 3.6, 0.0, 3.8][stage]
	return s - 0.2 * tier + (0.6 if eased else 0.0)


var _first_run := true
var _look_till := 0.0


func _run() -> void:
	_to(&"run")
	here.visible = false
	ahead.visible = false
	spot.visible = false
	if _first_run:
		# You stood at the camera, with your back to the place.
		_first_run = false
		_look_till = play_t + 1.6
		LookHere.at(self, your_mark())
	fill = drop_cue(your_mark(), true, NEAR_MARK + (0.25 if stage == 3 else 0.0))
	for d: Node in [fill] + fill.find_children("*", "Decal", true, false):
		if d is VisualInstance3D:
			(d as VisualInstance3D).layers = HIDDEN


func _ticks(k: float) -> void:
	# Quicker and quicker.
	var n := int(k * k * 7.0 + k * 5.0)
	if n > _tick:
		_tick = n
		sound(&"reel_tick", cam.global_position)
		if k > 0.6:
			glint(cam.global_position + Vector3(0, 2.0, 0), Color(1.0, 0.9, 0.5))


func in_it() -> bool:
	var off := (player.global_position - your_mark()) * Vector3(1, 0, 1)
	return off.length() < NEAR_MARK + (0.25 if eased or stage == 3 else 0.0)


func _in_air() -> bool:
	return up_by() > 0.3 and not landed()


func step(delta: float, _dist: float) -> void:
	st_t += delta
	if _in_air():
		_was_up = 0.2
	_was_up = maxf(_was_up - delta, 0.0)
	match st:
		&"ask":
			_wait_glass(delta)
		&"run":
			var k := clampf(st_t / fuse, 0.0, 1.0)
			_sand(k)
			_ticks(k)
			drop_fill(fill, k)
			_corners(GREEN if _fits() else RED)
			if stage != 2 and st_t < fuse - 0.8 and flat(pony.global_position, her_mark()) > 0.5 and not pony.call("is_dashing"):
				# (She has stepped out of your way, and comes back to hers.)
				pony_to(her_mark(), 5.0)
			if st_t > fuse - 0.45:
				_to_the_lens(player_speed() < 0.9)
			if stage == 3 and turn_kind == &"moon" and moon != null and st_t > fuse - 0.3 and not _smiled:
				# Up she looks. For this one.
				_smiled = true
				book.position.y = 0.75
				moon.express(&"grin", 0.15)
			if high > 0.0 and st_t > fuse - 0.22 and _beat == 0:
				_beat = 1
				pony_act(&"jump")
				if stage == 3 and pinkie != null:
					_hop(pinkie)
			if st_t >= fuse:
				_beat = 0
				_judge()
		&"look":
			if st_t >= (0.75 if stage == 2 else 1.25):
				_next()
		&"scuttle":
			_scuttle(delta)
		&"reveal":
			_reveal()
		&"album":
			if _shown == 0 and st_t > 1.8:
				_shown = 1
				hearts(3)
				say("1,729 days for that smile!" if turn_kind == &"moon" else "She never even looked up." if moon != null else "That one goes on the wall.")
			if st_t >= 3.0:
				win()


## Your cue at the glass: it bobs, and (once you have missed, or it drags on) where Moon Dancer will be at the flash.
func _wait_glass(_delta: float) -> void:
	glass.position.y = 0.6 + 0.05 * absf(sin(t * 5.0))
	_corners(RED)
	if stage == 1 and turn_kind == &"moon":
		var k := _moon_then(_secs())
		ahead.visible = misses > 0 or eased or tier == 0
		ahead.global_position = _moon_at(k)
		ahead.modulate = GREEN if _moon_in(k) else Color(0.8, 0.5, 1.0)
		here.modulate = GREEN if ahead.visible and _moon_in(k) else Color.WHITE


## Would it be a good one, this very moment?
func _fits() -> bool:
	if not in_it():
		return false
	if high > 0.0:
		return _was_up > 0.0
	if not player_speed() < 0.9:
		return false
	return stage != 1 or turn_kind != &"moon" or moon == null or _moon_in(_moon_k)


## Everypony looks into it.
func _to_the_lens(you: bool) -> void:
	pony_face(cam.global_position)
	if you and in_it() and player.has_method("face"):
		var to := cam.global_position - player.global_position
		player.call("face", atan2(-to.x, -to.z))


## Laughing starts when the picture has been taken, not in it.
func _after_it(act_: StringName) -> void:
	await get_tree().create_timer(0.12, false).timeout
	if is_inside_tree() and is_instance_valid(player):
		burst(player.global_position + Vector3(0, 1.4, 0), YELLOW, 8, 0.05)
		pony_act(act_)


func _judge() -> void:
	var ok := _fits()
	_to_the_lens(ok)
	var why := ""
	if not in_it():
		why = "Where were you?!"
	elif high > 0.0 and not ok:
		why = "Up! In the AIR!"
	elif not ok and player_speed() >= 0.9:
		why = "You're a blur!"
	elif not ok:
		why = "No Moon Dancer!"
	_last_ok = ok
	if not ok and _smiled:
		_smiled = false
		moon.express(&"deadpan")
	if OS.has_environment("GAME_LOG"):
		print("JUDGE %.1f stage %d ok %s in %s off %.2f speed %.2f up %.2f moon %.2f why %s" % [play_t, stage, ok, in_it(), flat(player.global_position, your_mark()), player_speed(), _was_up, _moon_k, why])
	_shoot(ok)
	fill.queue_free()
	fill = null
	if ok:
		good += 1
		sound(&"sparkle", player.global_position)
		_after_it([&"laugh", &"hop"][good % 2])
		if stage < 2:
			say(["Ooh! NICE teeth!", "All three of us!" if turn_kind == &"moon" else "We can FLY!"][stage])
		_to(&"look")
	else:
		say(why)
		_to(&"look")
		fail()


## (The picture stays spoiled; the same one is taken again.)
func reset_round() -> void:
	if st == &"look":
		return
	if fill != null:
		fill.queue_free()
		fill = null
	if stage == 2:
		_off_it_goes()
	else:
		_ask()


func _next() -> void:
	if not _last_ok:
		if stage == 2:
			_off_it_goes()
		else:
			_ask()
		return
	match stage:
		0:
			stage = 1
			if turn_kind == &"jump":
				high = 1.05
			else:
				wide = 4.2
				say("Now get HER in it too!")
			sound(&"card_flip", cam.global_position)
			_ask()
		1:
			stage = 2
			high = 0.0
			wide = 3.4
			_grows_legs()
		2:
			_chase += 1
			if _chase >= need:
				_to(&"reveal")
				_shown = 0
			else:
				_off_it_goes()
		3:
			_to(&"album")
			_shown = 0
			scene_cue(&"party_horn", -5.0)


# --- it has legs -------------------------------------------------------------------------

func _grows_legs() -> void:
	legs3.visible = false
	cloth.visible = true
	for l in pink:
		l.visible = true
		l.scale = Vector3(1, 0.1, 1)
		l.create_tween().tween_property(l, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scene_cue(&"pop_up", -4.0)
	burst(cam.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.55, 0.78), 12, 0.15)
	pony_act(&"startle")
	show_mood(&"gasp", 1.6)
	say("It does WHAT?")
	_off_it_goes(0.7)


var _wait := 0.0
var _way_no := 0


## Off to look at some other place: the corners fly there ahead of it, so that you can too.
func _off_it_goes(wait := 0.0) -> void:
	_wait = wait
	_to(&"scuttle")
	var best := Vector3.INF
	var from := frame
	for i in 10:
		_way_no += 1
		var a := _way_no * 2.4 + 0.5
		var p := home + (dir * cos(a) + right * sin(a)) * 2.7
		if flat(p, from) > 3.3 and is_open(on_ground(p), 0.9) and flat(p, gate.global_position) > 3.2:
			best = p
			break
	if best == Vector3.INF:
		best = home + (home - from).normalized() * 1.5
	frame = on_ground(best)
	# Looking out over the middle, so that it stands inside.
	facing = ((home - frame) * Vector3(1, 0, 1)).normalized()
	if facing.length() < 0.5:
		facing = dir
	_cam_from = cam.global_position
	_cam_to = _cam_spot()
	pony_to(her_mark(), 6.5)


const RUNS := 0.8


func _scuttle(_delta: float) -> void:
	var k := clampf((st_t - _wait) / RUNS, 0.0, 1.0)
	if k <= 0.0:
		return
	if fill == null:
		# The sand starts as it sets off.
		_start_glass(_chase_secs())
		_run()
		_to(&"scuttle")
		st_t = _wait + 0.001
		scene_cue(&"pinkie_giggle" if _chase % 2 == 0 else &"pinkie_boing", -6.0)
	var side := (_cam_to - _cam_from).cross(Vector3.UP).normalized() * 1.2 * sin(k * PI)
	cam.global_position = on_ground(_cam_from.lerp(_cam_to, k) + side)
	var to := (frame - cam.global_position) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		cam.global_basis = Basis.looking_at(-to.normalized(), Vector3.UP)
	if int(st_t * 9.0) != int((st_t - _delta) * 9.0):
		puff(cam.global_position + Vector3(0, 0.15, 0), 0.6, Color(0.85, 0.8, 0.7, 0.6), 0.4, 0.5)
		sound(&"hoof_grass", cam.global_position)
	_corners(GREEN if _fits() else RED)
	drop_fill(fill, (st_t - _wait) / fuse)
	if k >= 1.0:
		_put_cam(_cam_to)
		st = &"run"
		st_t = RUNS
		pony_face(cam.global_position)
		show_mood(&"grin", 2.0)


func _chase_secs() -> float:
	return float(by_tier(3.0, 2.7, 2.5)) - 0.12 * _chase + (0.6 if eased else 0.0)


# --- off comes the cloth -----------------------------------------------------------------

func _reveal() -> void:
	if _shown == 0 and StageActor.may_stand(_pops_out):
		_shown = 1
		var way := -facing
		pinkie = StageActor.spawn(self, _pops_out, on_ground(cam.global_position - way * 0.75), rad_to_deg(atan2(-way.x, -way.z)))
		if StageActor.out_there(get_tree(), _pops_out):
			pinkie.twin = true
		else:
			pinkie.only_one()
		pinkie.express(&"grin", 0.0)
		for l in pink:
			l.visible = false
		legs3.visible = true
		box.position.y = 1.3
		# Off it flies.
		var tw := cloth.create_tween()
		tw.tween_property(cloth, "position", Vector3(1.2, 3.6, -2.6), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(cloth, "rotation", Vector3(-1.4, 0.6, 1.0), 0.6)
		tw.tween_property(cloth, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(cloth.hide)
		_hop(pinkie)
		scene_cue(&"party_pop", -3.0)
		if _pops_out == PINKIE:
			scene_cue(&"pinkie_tag", -5.0)
		burst(pinkie.global_position + Vector3(0, 1.6, 0), Color(1.0, 0.5, 0.75), 16, 0.18)
		BarkScript.game_line(pinkie, "Say CHEESECAKE!")
		show_mood(&"laugh", 1.6)
	if _shown == 1 and st_t > 1.3:
		_shown = 2
		# The last one, with everypony in it.
		stage = 3
		frame = on_ground(home - dir * 1.2)
		facing = dir
		wide = 5.3
		if turn_kind == &"jump":
			high = 1.05
		pinkie.stop()
		var to := on_ground(frame - _side() * 2.25 + facing * 0.15)
		pinkie.face(to)
		pinkie.clip(&"gallop")
		var tw := pinkie.glide([to], 0.9)
		tw.tween_callback(func() -> void:
			pinkie.face(_cam_spot())
			pinkie.clip(&"idle"))
		pony_to(her_mark(), 6.0)
		_hats()
	if _shown == 2:
		var k := clampf((st_t - 1.3) / 0.7, 0.0, 1.0)
		_cam_to = _cam_spot()
		cam.global_position = on_ground(cam.global_position.lerp(_cam_to, k * k))
		var to := (frame - cam.global_position) * Vector3(1, 0, 1)
		cam.global_basis = Basis.looking_at(-to.normalized(), Vector3.UP)
		_corners(RED)
		if k >= 1.0:
			say("Now EVERYPONY!")
			pony_face(cam.global_position)
			_ask()


func _hop(a: StageActor) -> void:
	var y := a.global_position.y
	var tw := a.create_tween()
	tw.tween_property(a, "global_position:y", y + 1.0, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(a, "global_position:y", y, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


var _hatted: Array[Node] = []


## A paper hat each. You too. (One a frame: how high it sits is worked out from her whole mane, and all four together
## were 31 to 39 ms.)
var _bare: Array = []
func _hats() -> void:
	_bare = [[pony.get(&"visuals"), Color(0.98, 0.8, 0.3)], [player.get(&"visuals"), Color(0.45, 0.75, 1.0)], [pinkie, Color(0.6, 0.85, 0.4)], [moon, Color(0.75, 0.55, 0.95)]]
	sound(&"scoop_pop")


func _next_hat() -> void:
	while not _bare.is_empty():
		var w: Array = _bare.pop_front()
		var on := w[0] as Node3D if is_instance_valid(w[0]) else null
		if on == null:
			continue
		var body := on.get(&"body") as Node3D if on is StageActor else (on.get_child(0) as Node3D if on.get_child_count() > 0 else null)
		if body == null:
			continue
		const Acc := preload("res://systems/accessories.gd")
		var h: Node3D = Acc.put_on(body, {"id": &"mg_hat", "model": "res://assets/models/games/mg_hat.glb", "bone": "Head",
			"at": Vector3(0.0, 1.84, -0.56), "rot": Vector3(-6, 0, -12), "scale": 0.85, "mane_reach": 0.2, "on_mane": 0.08}, &"PartyHat")
		if h == null:
			continue
		GameProps.dress(h)
		tint(h, w[1])
		_hatted.append(h.get_parent())
		return


# --- the pictures ------------------------------------------------------------------------

## One is taken, with a real lens: what stands before the camera now is what is on it.
func _shoot(ok: bool) -> void:
	_flash = 1.0
	sound(&"card_slide", cam.global_position)
	# (Not into the lens, if that is where you are looking from.)
	if play_shot().is_empty() or phase == &"show":
		var s := glow_sprite(&"star", cam.global_transform * Vector3(0.5, 1.7, 0.1), 3.2, Color(1.0, 1.0, 0.95))
		(s as VisualInstance3D).layers = HIDDEN
		var fade := s.create_tween()
		fade.tween_property(s, "scale", Vector3.ZERO, 0.3)
		fade.tween_callback(s.queue_free)
	# (No hearts and no words over anypony in the picture.)
	for n: Node in pony.find_children("*", "Sprite3D", true, false) + get_tree().get_nodes_in_group(&"barks"):
		(n as VisualInstance3D).layers = HIDDEN
	jolt(0.06)
	var card := GameProps.make(&"mg_photo")
	add_child(card)
	var root := get_viewport()
	var vp := SubViewport.new()
	vp.size = Vector2i(430, 360)
	vp.msaa_3d = root.msaa_3d
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	card.add_child(vp)
	var eye := Camera3D.new()
	vp.add_child(eye)
	var at := cam.global_transform * Vector3(0, 1.3, 0.62)
	var look := frame + Vector3(0, 1.1 + high * 0.75, 0)
	var tall := maxf(2.7, wide * (0.9 if stage == 3 else 0.72))
	eye.fov = rad_to_deg(2.0 * atan(tall * 0.5 / at.distance_to(look)))
	eye.far = 220.0
	eye.cull_mask = 0xFFFFF & ~HIDDEN
	eye.current = true
	eye.look_at_from_position(at, look)
	var pic := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.87, 0.73)
	pic.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	# (It has been through the world's tone curve once already, and goes through it again.)
	m.albedo_color = Color(1.18, 1.18, 1.18)
	pic.material_override = m
	pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.add_child(pic)
	pic.position = Vector3(0, 0.06, 0.035)
	card.global_transform = Transform3D(cam.global_basis.scaled(Vector3.ONE * 0.15), at)
	_last_card = card
	var up := at + Vector3(0, 1.3, 0)
	var tw := card.create_tween()
	if stage != 2 and (ok or phase == &"show"):
		# (Straight past everypony's ears: you are looking that way.)
		photos.append(card)
		tw.tween_property(card, "global_transform", Transform3D(gate.global_basis.scaled(Vector3.ONE * 0.4), at.lerp(gate.global_position, 0.4) + Vector3(0, 1.7, 0)), 0.3)
		tw.tween_property(card, "global_transform", _hang(photos.size() - 1), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif ok:
		var slot := photos.size()
		photos.append(card)
		tw.tween_property(card, "global_transform", Transform3D(cam.global_basis.scaled(Vector3.ONE * 1.1), up), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.35)
		tw.tween_property(card, "global_transform", _hang(slot), 0.7).set_trans(Tween.TRANS_QUAD)
	else:
		tw.tween_property(card, "global_transform", Transform3D(cam.global_basis.scaled(Vector3.ONE * 0.9), up), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.5)
		tw.tween_property(card, "global_position", on_ground(cam.global_position + _side() * 1.2) + Vector3(0, 0.05, 0), 0.6).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(card, "rotation", card.rotation + Vector3(-PI / 2.0, 0, 5.0), 0.6)
		tw.tween_interval(1.2)
		tw.tween_property(card, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(card.queue_free)


## Pegged along the garland, the last one in the middle of the heart, big.
func _hang(slot: int) -> Transform3D:
	if stage == 3:
		return Transform3D(gate.global_basis.scaled(Vector3.ONE * 1.7), gate.global_position + Vector3(0, 1.35, 0) + dir * 0.3)
	var x: float = [-1.62, 1.62, -0.75, 0.75, -1.2, 1.2][slot % 6]
	var y := 2.62 - 0.5 * sin(PI * (1.0 - absf(x) / 2.3)) - 0.42
	var b := gate.global_basis * Basis(Vector3.BACK, 0.12 * (1 if slot % 2 == 0 else -1))
	return Transform3D(b.scaled(Vector3.ONE * 0.78), gate.global_position + right * x + Vector3(0, y, 0) + dir * 0.28)


## The last picture is looked at.
func play_shot() -> Array:
	if st == &"album" and st_t > 0.1 and is_instance_valid(_last_card):
		var front := dir
		var to := _hang(0).origin
		return [to + front * 2.5 + Vector3(0, 0.05, 0), to + front * 0.7]
	if st == &"reveal" and st_t < 1.3 and pinkie != null:
		if _pop_from == Vector3.INF:
			_pop_from = _pop_shot()
		if _pop_from != Vector3.ZERO:
			return [_pop_from, pinkie.global_position + Vector3(0, 1.25, 0)]
	# In your place: you see the three of you as the camera does.
	if stage != 2 and (st == &"run" and in_it() and (high > 0.0 or player_speed() < 0.9) or st == &"look" and _last_ok):
		return [cam.global_position + Vector3(0, 2.45, 0) + facing * 0.5, frame + Vector3(0, 1.0 + high * 0.5, 0)]
	if st == &"ask" and good == 0:
		return LookHere.opening(self, cam.global_position)
	if st == &"run" and _look_till > play_t:
		# (From over the camera, as it looks: she stood before the ring.)
		shot_fades = false
		# (Across the way you run, best of all: from over the camera Minuette ran before the ring and you were behind it.)
		var beside := LookHere.over(self, cam.global_position.lerp(your_mark(), 0.5) + Vector3(0, 0.7, 0), 8.5, 4.0)
		if beside != Vector3.INF:
			return [beside, cam.global_position.lerp(your_mark(), 0.5) + Vector3(0, 0.7, 0)]
		# (And you in it: from nearly overhead you were a tail at the edge.)
		return [cam.global_position - facing * 6.5 + Vector3(0, 4.2, 0), your_mark().lerp(player.global_position, 0.45) + Vector3(0, 0.6, 0)]
	return []


var _pop_from := Vector3.INF


## Somewhere that Pinkie is seen from, out from under her cloth, and not through the party.
func _pop_shot() -> Vector3:
	var a := pinkie.global_position
	var way := (cam.global_position - a) * Vector3(1, 0, 1)
	for turn: float in [0.7, -0.7, 1.2, -1.2, 1.8, -1.8]:
		var at := a + way.normalized().rotated(Vector3.UP, turn) * 4.0 + Vector3(0, 1.5, 0)
		if flat(at, gate.global_position) > 2.6 and is_open(on_ground(at), 0.5) and clear_view(at, a):
			return at
	return Vector3.ZERO


func can_ask() -> bool:
	return super() and st == &"ask" and st_t > 4.0


func make_easier() -> void:
	wide = maxf(wide, 3.8)


# --- the bot -----------------------------------------------------------------------------

func act_word() -> String:
	return "Start"


func count() -> String:
	return "%d/%d" % [_chase, need] if stage == 2 else ""


func task() -> String:
	if stage == 2:
		return "Follow it, stand in red corners"
	match st:
		&"run":
			return "Jump in the ring at flash" if high > 0.0 else "Freeze in the yellow ring"
		&"look", &"reveal", &"album":
			return "Look at your picture"
	return "E when the walking pony fits" if stage == 1 and turn_kind == &"moon" else "Press E and run into picture"


func bot(want_win: bool) -> Dictionary:
	if cam == null:
		return {}
	var still := {"to": Vector3.INF, "still": true, "eyes": cam.global_position}
	match st:
		&"ask":
			var by := on_ground(cam.global_position + facing * 1.0)
			var now := flat(player.global_position, cam.global_position) < REACH - 0.3
			if stage == 1 and turn_kind == &"moon" and want_win:
				now = now and _moon_in(_moon_then(_secs())) and _moon_in(_moon_then(_secs() + 0.45))
				return {"to": by, "act": now, "watch": true}
			return {"to": by, "act": now}
		&"run", &"scuttle":
			if not want_win:
				return {"to": on_ground(cam.global_position + facing * 1.0), "act": false}
			if flat(player.global_position, your_mark()) > (0.6 if high > 0.0 else NEAR_MARK - 0.25):
				return {"to": your_mark()}
			if high > 0.0:
				return {"to": Vector3.INF, "still": true, "jump": st_t > fuse - 0.3}
			return still
	return {"to": Vector3.INF, "still": true}


func _exit_tree() -> void:
	super()
	for h in _hatted:
		if is_instance_valid(h):
			h.queue_free()
