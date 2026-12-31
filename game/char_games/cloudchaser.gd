extends "res://char_games/char_game.gd"
## CLOUDCHASER: pack a cloud. The Academy's two machines spit little pink ones over the grass; run your ball of cloud over them
## (shoulder to it, and it goes where you go) and it takes them up and grows. No button at all: turn your back on it and it stays.
## 1. Till it is taller than you. Somepony who cannot steer flies into it head first and stays, hind legs out. 2. A balloon has burst up
## there. Now the cloud is on your BACK, and you are the bed: under each of them before she lands. 3. The last one stops a hoof over it
## and remembers that she can fly.
## (The other visit it is a thundercloud. When it crackles, let go: whoever touches it then is a black and white drawing for a moment.
## And the last one down is Lightning Dust, who burst the balloon, and nopony warns her.)
## (Made over 2026-12-27. It was E under three clouds over a picnic.)
##
## THE WIKI ("Wonderbolts Academy", "Hurricane Fluttershy", their galleries; looked at 2026-12-27): "No, ma'am", with shaking knees; goggles, light
## blue mane straight up; lead pony, with Bulk Biceps for a wing pony. Violet scalloped machines wound by cadets in
## brass hats blow fat pink clouds with curls in them; a kick makes it lightning, and the frame is black and white. Lightning Dust's twister puts everypony
## into the clouds, stuck, and takes the balloon with five friends in it; Rainbow Dash packs the loose clouds into one big one, and they land in it.
## In "Hurricane Fluttershy" she is the one who catches Fluttershy, and is cross when Fluttershy remembers her wings.

const LookHere := preload("res://world/look_here.gd")
const BarkScript := preload("res://ui/bark.gd")
const FlightScript := preload("res://actors/pony/pony_flight.gd")
const Accessories := preload("res://systems/accessories.gd")
const Folk := preload("res://world/gala_folk.gd")
const PINK := Color(1.0, 0.74, 0.84)
const GRAY := Color(0.42, 0.44, 0.56)
const YELLOW := Color(1.0, 0.92, 0.45)
const FIELD := 6.6
const SMALL := 0.5
## Seconds it crackles before it strikes.
const WARN := 1.25
const TWIN := &"flitter"
const DUST := &"lightningdust"
const SHY := &"fluttershy"

const PROPS: Array = [&"cc_ball", &"cc_basket", &"cc_machine", &"cc_puff"]
var _built := false
var _step := 0
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var machines: Array[Node3D] = []
var cranks: Array[Node3D] = []
## {"n", "at", "from", "t"}
var puffs: Array[Dictionary] = []
var ball: Node3D
var at := Vector3.ZERO
var vel := Vector3.ZERO
var r := SMALL
var show_r := SMALL
var squash := 0.0
var _held := false
## How far it is up on your back, 0 to 1, and where it came up from.
var _up := -1.0
var _up_from := Vector3.ZERO
var _corner := 0.0
var need := 7
var got := 0
var lamp: OmniLight3D
var twin_: StageActor
## The way out of the ball, in the ball's own turning, that her hind legs stick.
var _stuck := Vector3.ZERO
var _in_ball := false
## Who is to fall, in order.
var who: Array[StringName] = []
var caught := 0
var faller: StageActor
var cue: Node3D
var _fall_to := Vector3.ZERO
var _fall_t := 0.0
var _fall_len := 4.0
var _fell := false
var safe: Array[StageActor] = []
var basket: Node3D
## pack, twin (she flies into it), burst (the balloon), fall, down, hover, end
var st: StringName = &"pack"
var st_t := 0.0
var _said := 0
var _shown := 0
var _spit := 0.4
var _next_m := 0
## The storm in it.
var _charge := 4.0
var _live := 0.0
var _zapped := 0.0
var _toss_from := Vector3.ZERO
var _toss_to := Vector3.ZERO
var _xray := 0.0
var _goggles: Node3D
var _hiss := 0
var _drift := Vector3.ZERO
## &"pink" or &"storm": never the same visit twice running.
static var _last_turn := -1
var turn_kind: StringName = &"pink"


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.4
	shot_fades = false
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"pink", &"storm"][_last_turn]
	need = by_tier(8, 10, 12)
	who = [&"pinkiepie", &"rarity", SHY] as Array[StringName]
	if turn_kind == &"storm":
		need -= 3
		who = [&"rarity", &"pinkiepie", DUST] as Array[StringName]
	for i in who.size():
		if is_gone(who[i]):
			# (Nor in this one twice.)
			who[i] = whoever(([&"cheerilee", &"berrypunch", &"carrottop", &"lyra", &"bonbon", &"redheart", &"applejack", &"twilight"] as Array[StringName])
				.filter(func(o: StringName) -> bool: return not who.has(o)))
	for id in who + [TWIN]:
		StageActor.may_stand(id)


func arena_size() -> float:
	return 8.0


func stands_back() -> float:
	return 6.4


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_step += 1
		match _step:
			1:
				_lay()
			2:
				_machine(-1.0)
			3:
				_machine(1.0)
			4:
				_make_ball()
			5:
				basket = model(&"cc_basket", home + Vector3(0, 40, 0), 1.3)
				basket.visible = false
				cue = null
				_built = true
		super(delta, INF)
		return
	_always(delta)
	var d := show_dist(dist)
	if phase == &"show" and not _show_live and _corner < 12.0 and not open_line(player.global_position, home):
		# (Round a corner from it you would miss it.)
		_corner += delta
		d = INF
	super(delta, d)


# --- what stands there -------------------------------------------------------------------

func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	var to_p := (player.global_position - home) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_to(_g(-0.4, -1.6), 7.0)
	var v := pony.get(&"visuals") as Node3D if pony != null else null
	if v != null and v.get_child_count() > 0:
		_goggles = Accessories.put_on(v.get_child(0) as Node3D, {"id": &"rb_goggles", "model": "res://assets/models/games/rb_goggles.glb",
			"bone": "Head", "at": Vector3(0, 1.80, -0.52), "rot": Vector3(24, 180, 0), "scale": 1.0}, &"CadetGoggles")
		if _goggles != null:
			GameProps.dress(_goggles)


## x across, z toward where you came from.
func _g(x: float, z: float) -> Vector3:
	return on_ground(home + right * x + dir * z)


func _machine(s: float) -> void:
	var m := solid(model(&"cc_machine", _g(5.6 * s, -4.6), 1.15, (dir * 0.8 - right * s).normalized()), 0.7)
	machines.append(m)
	cranks.append(m.find_child("Crank*", true, false) as Node3D)


func _make_ball() -> void:
	at = _g(-0.4, -0.2)
	ball = Node3D.new()
	add_child(ball)
	part(&"cc_ball", ball)
	_color()
	lamp = OmniLight3D.new()
	lamp.omni_range = 6.0
	lamp.light_energy = 0.0
	lamp.light_color = Color(0.7, 0.8, 1.0)
	add_child(lamp)
	_seat_ball()


func _color() -> void:
	# (The one you push is the pale one, or the dark one: never as the small ones are.)
	tint(ball, PINK.lightened(0.7) if turn_kind == &"pink" else GRAY)


func _seat_ball() -> void:
	if _up >= 0.0 and player != null:
		# (Flat as a mattress, over your back.)
		var flat_ := 0.5 - 0.16 * squash
		var over := player.global_position + Vector3(0, 1.72 + show_r * flat_ * 0.8 + 0.04 * sin(t * 9.0) * minf(player_speed(), 1.0) - 0.3 * squash, 0)
		var k := clampf(_up, 0.0, 1.0)
		ball.global_position = _up_from.lerp(over, k) + Vector3(0, 7.0 * k * (1.0 - k), 0)
		at = Vector3(ball.global_position.x, player.global_position.y, ball.global_position.z)
		(ball.get_child(0) as Node3D).global_basis = Basis.from_scale(Vector3(1.0 + 0.3 * squash, lerpf(1.0, flat_, k), 1.0 + 0.3 * squash) * show_r) * ball.global_basis.orthonormalized()
		lamp.global_position = ball.global_position + Vector3(0, show_r + 0.4, 0)
		return
	at = on_ground(at)
	var s := Vector3(1.0 + 0.25 * squash, 1.0 - 0.4 * squash, 1.0 + 0.25 * squash) * show_r
	ball.global_position = at + Vector3(0, show_r * (0.96 - 0.4 * squash), 0)
	ball.global_basis = Basis(ball.global_basis.orthonormalized().get_rotation_quaternion())
	(ball.get_child(0) as Node3D).global_basis = Basis.from_scale(s) * ball.global_basis
	lamp.global_position = ball.global_position + Vector3(0, show_r + 0.4, 0)


# --- all the time ------------------------------------------------------------------------

func _always(delta: float) -> void:
	show_r = lerpf(show_r, r, 1.0 - exp(-7.0 * delta))
	squash = lerpf(squash, 0.0, 1.0 - exp(-6.0 * delta))
	var flat_v := vel * Vector3(1, 0, 1)
	if _up >= 0.0:
		_up = minf(_up + delta / 0.6, 1.0)
	elif flat_v.length() > 0.05:
		var next := at + flat_v * delta
		# (A house stops it, going out; it stays yours, and coming in nothing is in its way.)
		if flat(next, home) <= flat(at, home) or is_open(next, 0.35):
			at = next
		var out := (at - home) * Vector3(1, 0, 1)
		var room := FIELD - 0.3
		if out.length() > room:
			# (Back in it comes, off nothing at all: a cloud is light.)
			at = home + out.normalized() * room
			var n := out.normalized()
			vel -= n * maxf(vel.dot(n), 0.0) * 1.5
		ball.global_basis = Basis(Vector3.UP.cross(flat_v).normalized(), flat_v.length() * delta / maxf(show_r, 0.3)) * ball.global_basis
		if not _held:
			vel *= exp(-1.05 * delta)
	_seat_ball()
	if phase == &"play":
		if _up < 0.0:
			see_past(ball, 0.0, r * 1.2, delta)
		elif _past.has(ball):
			see_past_no_more(ball)
	for i in machines.size():
		if cranks[i] != null:
			cranks[i].rotation.x += delta * (7.0 if phase == &"play" and st in [&"pack", &"fall"] else 3.0)
	_puffs(delta)
	if _in_ball and twin_ != null:
		var o := (ball.global_basis * _stuck).normalized()
		if _up >= 0.0:
			o = (o * Vector3(1, 0, 1) + Vector3(0.001, 0, 0)).normalized()
		elif o.y < -0.15:
			o = (o * Vector3(1, 0, 1) + Vector3(0, -0.15, 0)).normalized()
		var up := (Vector3.UP - o * o.y).normalized() if absf(o.y) < 0.95 else ball.global_basis.x
		twin_.global_transform = Transform3D(Basis(up.cross(o), up, o), ball.global_position + o * (show_r * (0.92 if _up < 0.0 else 0.75) + 0.12) - up * (0.72 if _up < 0.0 else 1.2))
	if _xray > 0.0:
		_xray -= delta
	lamp.light_energy = (7.0 if int(t * 24.0) % 2 == 0 else 2.0) if _live > 0.0 or _xray > 0.0 else (1.4 * absf(sin(t * 19.0)) if turn_kind == &"storm" and _charge < WARN else 0.0)


## The machines, turn about; and the ball over what they have blown.
func _puffs(delta: float) -> void:
	for p in puffs.duplicate():
		var n: Node3D = p.n
		if not is_instance_valid(n):
			puffs.erase(p)
			continue
		if p.t < 1.0:
			p.t = minf(p.t + delta / 0.95, 1.0)
			var k: float = p.t
			n.global_position = (p.from as Vector3).lerp(p.at, k) + Vector3(0, 11.0 * k * (1.0 - k) + 0.3 * k, 0)
			n.scale = Vector3.ONE * (0.35 + 0.37 * k)
			continue
		n.global_position.y = p.at.y + 0.34 + 0.05 * sin(t * 3.0 + p.at.x)
		if flat(p.at, at) < r + 0.42:
			puffs.erase(p)
			_take_up(n)


func _blow(spot := Vector3.INF) -> void:
	var m := machines[_next_m]
	_next_m = 1 - _next_m
	var to := spot
	for i in 8:
		if to != Vector3.INF:
			break
		var a := randf() * TAU
		var q := _g(sin(a) * 4.9 * sqrt(randf()), cos(a) * 4.9 * sqrt(randf()))
		var free := flat(q, at) > r + 1.9 and is_open(q, 0.5)
		for p in puffs:
			free = free and flat(q, p.at) > 1.7
		if free:
			to = q
	if to == Vector3.INF:
		return
	var from := m.global_position + Vector3(0, 1.9, 0)
	var n := model(&"cc_puff", from, 0.35, dir)
	n.rotation.y = randf() * TAU
	tint(n, Color(1.0, 0.56, 0.76) if turn_kind == &"pink" else GRAY.lightened(0.5))
	puffs.append({"n": n, "at": to, "from": from, "t": 0.0})
	scene_cue(&"cc_spout", -3.0, randf_range(0.9, 1.15))
	puff(from, 1.1, Color(1.0, 0.85, 0.92, 0.7) if turn_kind == &"pink" else Color(0.7, 0.72, 0.8, 0.7))
	m.create_tween().tween_property(m, "scale", Vector3.ONE * 1.15, 0.3).from(Vector3(1.3, 0.9, 1.3)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func size_for(n: int) -> float:
	return lerpf(SMALL, 1.45, clampf(float(n) / need, 0.0, 1.0))


func _take_up(n: Node3D) -> void:
	got += 1
	r = size_for(got)
	squash = 0.35
	scene_cue(&"cc_puff", 0.0, 1.25 - 0.06 * mini(got, 9))
	burst(n.global_position, Color(1.0, 0.85, 0.93), 6, 0.02)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", ball.global_position, 0.1)
	tw.tween_callback(n.queue_free)


# --- her show ----------------------------------------------------------------------------

func her_place() -> Vector3:
	return _g(-3.4, -0.9) if _built else Vector3.INF


func demo_focus() -> Vector3:
	return at + Vector3(0, 0.9, 0)


## Across the way she pushes it: from behind, she was all there was to see of the ball.
func show_from() -> Vector3:
	return LookHere.over(self, home + Vector3(0, 0.9, 0), 8.0, 3.4) if _built else Vector3.INF


## She puts her shoulder to it, over one, over two: it grows. "Your turn."
func demo(delta: float, s: float) -> void:
	if not _built:
		return
	match _shown:
		0:
			_shown = 1
			pony.global_position = _g(-3.4, -0.9)
			pony_face(home)
			show_mood(&"determined", 5.0)
			at = _g(-2.0, -0.6)
			_blow(_g(0.3, 0.1))
			_blow(_g(2.3, 0.8))
		1:
			if s > 1.0:
				_shown = 2
				pony_to(_g(2.6, 0.9), 4.2)
		2:
			_push(pony.global_position, way_of(pony) * 4.2, delta)
			if s > 3.0:
				_shown = 3
				pony_to(pony.global_position, 1.0)
				pony_face(player.global_position)
				say("Pack it BIGGER!" if turn_kind == &"pink" else "It's a live one! Pack it!")


var _mine_cue: Node3D


func start_play() -> void:
	_held = false
	# The ball is the thing: lit till you have a shoulder to it.
	_mine_cue = marker(at)
	_mine_cue.scale = Vector3(2.0, 1.0, 2.0)
	vel = Vector3.ZERO
	pony_to(_g(4.4, -4.4), 6.0)
	_to(&"pack")
	_charge = 5.0
	LookHere.at(self, at)


func _to(s: StringName) -> void:
	st = s
	st_t = 0.0
	_said = 0


# --- the round ---------------------------------------------------------------------------

## A shoulder to it, and it stays before you whichever way you go; about face, and it is let go.
## (Pushed like a real ball it went everywhere but where you meant: ten of ten first tries were chasing it.)
func _push(p: Vector3, v: Vector3, delta: float) -> bool:
	v.y = 0.0
	var to := (at - p) * Vector3(1, 0, 1)
	var n := to.normalized() if to.length() > 0.05 else dir
	var reach := r + 0.55
	if not _held:
		if to.length() < reach + 0.2 and v.dot(n) > 0.4:
			_held = true
			scene_cue(&"cc_puff", -8.0, 0.8)
		return _held
	if v.length() > 0.6:
		var off := n.signed_angle_to(v.normalized(), Vector3.UP)
		if absf(off) > 2.3 or to.length() > reach + 1.0:
			_held = false
			vel = Vector3.ZERO
			return false
		n = n.rotated(Vector3.UP, clampf(off, -5.5 * delta, 5.5 * delta))
	vel = ((p + n * reach - at) * Vector3(1, 0, 1) / delta).limit_length(9.0)
	return true


func step(delta: float, _dist: float) -> void:
	st_t += delta
	if is_instance_valid(_mine_cue) and (_held or st != &"pack"):
		_mine_cue.queue_free()
	if _zapped > 0.0:
		_fly_off(delta)
	elif not riding and _up < 0.0:
		var touch: bool = st == &"pack" and _push(player.global_position, player.get(&"velocity"), delta)
		var deep := r + 0.2 - flat(at, player.global_position)
		if deep > 0.0 and st == &"pack" and up_by() < r * 1.6:
			player.move_and_collide(((player.global_position - at) * Vector3(1, 0, 1)).normalized() * minf(deep, delta * 5.0))
		if turn_kind == &"storm":
			_storm(delta, touch)
	match st:
		&"pack":
			_spit -= delta
			if _spit <= 0.0 and puffs.size() < 6:
				_spit = 0.85
				_blow()
			if got >= need:
				_big_enough()
		&"twin":
			_twin_flies()
		&"burst":
			_bursts(delta)
		&"fall":
			_falls(delta)
		&"down":
			if st_t > 1.15:
				caught += 1
				if caught >= who.size():
					_to(&"end")
				else:
					_send_down()
		&"hover":
			_hovers(delta)
		&"end":
			if who[-1] == DUST and faller != null and is_instance_valid(faller):
				faller.global_position = ball.global_position + Vector3(0, r * 0.42, 0)
			if st_t > 1.9:
				win()


# --- lightning in it ---------------------------------------------------------------------

func _storm(delta: float, touch: bool) -> void:
	if _live > 0.0:
		_live -= delta
		if touch or flat(at, player.global_position) < r + 0.85 and up_by() < r + 0.4:
			_zap()
		elif _live <= 0.0:
			_color()
		return
	if st != &"pack":
		return
	var was := _charge
	_charge -= delta
	if was > WARN and _charge <= WARN:
		scene_cue(&"cc_fizz", 6.0)
	if _charge < WARN and int(_charge * 14.0) != int(was * 14.0):
		tint(ball, YELLOW if int(_charge * 14.0) % 2 == 0 else GRAY, 0.6 if int(_charge * 14.0) % 2 == 0 else 0.0)
		glint(ball.global_position + Vector3(0, r, 0), YELLOW)
	if _charge <= 0.0:
		_charge = by_tier(4.6, 4.0, 3.5) + (1.5 if eased else 0.0)
		_live = 0.45
		tint(ball, Color(1.0, 1.0, 0.85), 1.6)
		scene_cue(&"cc_zap", -4.0)
		jolt(0.08)
		for i in 5:
			burst(ball.global_position + Vector3(0, r * 0.5, 0), YELLOW, 4, 0.0)


## As the show draws it: for a moment there is only black, and white.
func _zap() -> void:
	_live = 0.0
	_held = false
	vel = Vector3.ZERO
	_color()
	_zapped = 0.55
	_toss_from = player.global_position
	var way := ((player.global_position - at) * Vector3(1, 0, 1)).normalized()
	_toss_to = _clear_of(player.global_position, way, 2.6)
	scene_cue(&"cc_zap", 2.0, 0.8)
	jolt(0.3)
	_flash_bw()
	if got > 1 and st == &"pack" and not eased:
		got -= 1
		r = size_for(got)
	fail()


## Open ground `far` from `from`, the way asked or the nearest way to it; failing that, where you stand.
## (It once threw you into the house at the edge of the field, and there you stayed.)
func _clear_of(from: Vector3, way: Vector3, far: float) -> Vector3:
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var q := from + way.rotated(Vector3.UP, a) * far
		if flat(q, home) < FIELD + 0.6 and is_open(q, 0.6) and open_line(from, q):
			return on_ground(q)
	return on_ground(from)


func _flash_bw() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	var c := ColorRect.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lightning_frame.gdshader")
	c.material = m
	layer.add_child(c)
	add_child(layer)
	var tw := layer.create_tween()
	tw.tween_interval(0.16)
	tw.tween_callback(layer.queue_free)


func _fly_off(delta: float) -> void:
	_zapped -= delta
	var k := 1.0 - maxf(_zapped, 0.0) / 0.55
	ride(_toss_from.lerp(_toss_to, k) + Vector3(0, 4.0 * k * (1.0 - k), 0))
	if _zapped <= 0.0:
		ride_end()
		puff(player.global_position + Vector3(0, 1.2, 0), 0.9, Color(0.25, 0.25, 0.3, 0.7))


func ride_lost() -> void:
	_zapped = 0.0
	ride_end()


func reset_round() -> void:
	pass


# --- big enough --------------------------------------------------------------------------

func _big_enough() -> void:
	for p in puffs:
		if is_instance_valid(p.n):
			puff(p.at + Vector3(0, 0.4, 0), 0.8, Color(1, 1, 1, 0.6))
			(p.n as Node3D).queue_free()
	puffs.clear()
	pony_act(&"hop")
	show_mood(&"grin", 1.6)
	sound(&"sparkle", ball.global_position)
	if turn_kind == &"storm":
		_color()
	_live = 0.0
	# (No more crackling: caught in the middle of it, the lamp went on flickering to the end.)
	_charge = 99.0
	if not is_gone(TWIN) and StageActor.may_stand(TWIN):
		_to(&"twin")
	else:
		_to(&"burst")


var _twin_from := Vector3.ZERO
var _twin_flight: Object


## "Wait, how do I stop?"
func _twin_flies() -> void:
	if twin_ == null:
		_twin_from = ball.global_position + (-dir * 1.0 + right * 0.7).normalized() * 11.0 + Vector3(0, 6.5, 0)
		twin_ = StageActor.spawn(self, TWIN, _twin_from)
		if StageActor.out_there(get_tree(), TWIN):
			twin_.twin = true
		else:
			twin_.only_one()
		twin_.express(&"gasp", 0.0)
		_twin_flight = FlightScript.attach(twin_.body)
		if _twin_flight != null:
			_twin_flight.set("amount", 1.0)
		scene_cue(&"fall_whistle", -5.0)
		BarkScript.game_line(twin_, "How do I STOP?!")
		return
	var k := clampf(st_t / 1.25, 0.0, 1.0)
	if not _in_ball:
		var to := ball.global_position
		twin_.global_position = _twin_from.lerp(to, k * k) + Vector3(0, -0.6 * k, 0)
		var way := (to - _twin_from).normalized()
		twin_.global_basis = Basis.looking_at(way, Vector3.UP)
		if k >= 1.0:
			_in_ball = true
			_stuck = ball.global_basis.orthonormalized().inverse() * -way
			if _twin_flight != null:
				_twin_flight.set("amount", 0.0)
			twin_.clip(&"struggle")
			squash = 1.1
			vel += (way * Vector3(1, 0, 1)).normalized() * 2.2
			scene_cue(&"cc_poomf", 0.0)
			jolt(0.25)
			burst(ball.global_position, Color(1, 1, 1), 14, 0.0)
			show_mood(&"deadpan", 2.0)
	elif st_t > 2.3:
		_to(&"burst")


# --- they come down ----------------------------------------------------------------------

func _bursts(delta: float) -> void:
	if _said == 0:
		_said = 1
		scene_cue(&"party_pop", -2.0)
		basket.visible = true
		_fall_to = _g(-3.6, 0.8)
		basket.global_position = _fall_to + Vector3(0, 13.0, 0)
		scene_cue(&"fall_whistle", -4.0)
		say("Their BALLOON! CATCH them!")
		_up = 0.0
		_up_from = ball.global_position
		_held = false
		vel = Vector3.ZERO
		pony_face(_fall_to)
	if basket.global_position.y > _fall_to.y:
		basket.global_position.y = maxf(_fall_to.y, basket.global_position.y - delta * 12.0)
		basket.rotation.z = 0.5 * sin(st_t * 7.0)
		if basket.global_position.y <= _fall_to.y:
			basket.rotation.z = 0.22
			scene_cue(&"rump_thud", 0.0)
			puff(_fall_to + Vector3(0, 0.3, 0), 2.0, Color(0.85, 0.8, 0.7, 0.8))
			jolt(0.15)
	if st_t > 1.7:
		_send_down()


func _send_down() -> void:
	_to(&"fall")
	_fell = false
	var id := who[caught]
	faller = null
	if StageActor.may_stand(id):
		faller = StageActor.spawn(self, id, home + Vector3(0, 30, 0))
		if StageActor.out_there(get_tree(), id):
			faller.twin = true
		else:
			faller.only_one()
		faller.express(&"gasp", 0.0)
		faller.clip(&"struggle")
	_aim()


## Somewhere the ball is not, and can get to in time.
func _aim() -> void:
	var best := home
	var far := 0.0
	for i in 12:
		var a := TAU * i / 12.0 + caught
		var q := _g(sin(a) * 4.0, cos(a) * 4.0)
		var d := flat(q, player.global_position)
		if d > 3.0 and d < 7.0 and is_open(q, 0.8) and d + randf() * 1.5 > far:
			far = d
			best = q
	_fall_to = best
	_fall_len = (by_tier(3.7, 3.0, 2.5) + (1.2 if eased or misses > 2 else 0.0)) * (1.0 if caught > 0 or misses > 0 else 1.15)
	_fall_t = 0.0
	_hiss = 0
	# (The second of them the wind takes along.)
	_drift = Vector3.ZERO
	if caught == 1:
		_drift = ((home - _fall_to) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.7 if randf() < 0.5 else -0.7) * 3.6
	if cue != null and is_instance_valid(cue):
		cue.queue_free()
	cue = drop_cue(_fall_to, true, 1.5)


func _falls(delta: float) -> void:
	if faller == null:
		# (Nopony of that name is to be had: it was a cushion that fell.)
		caught += 1
		_to(&"end" if caught >= who.size() else &"burst")
		return
	_fall_t += delta
	var k := clampf(_fall_t / _fall_len, 0.0, 1.0)
	if _drift != Vector3.ZERO and k > 0.0 and k < 0.8:
		_fall_to = on_ground(_fall_to + _drift * delta / (_fall_len * 0.8))
		cue.global_position = _fall_to
	drop_fill(cue, k)
	var high := 17.0 * (1.0 - k) * (0.55 + 0.45 * (1.0 - k))
	var top := ball.global_position.y + r * 0.4 - _fall_to.y if _under() else 0.0
	faller.global_position = _fall_to + Vector3(0, high + top * k, 0)
	faller.set_yaw(_fall_t * 210.0)
	if _hiss == 0 and _fall_t > 0.4:
		_hiss = 1
		scene_cue(&"fall_whistle", -5.0, 1.0 + 0.12 * caught)
		if misses == 0:
			BarkScript.game_line(faller, {&"pinkiepie": "Wheeeeeee!", &"rarity": "Not the MANE!", SHY: "Oh no oh no oh no", DUST: "Did you SEE that?!"}.get(who[caught], "Heeeeelp!"))
	if who[caught] == SHY and k > 0.86 and _under():
		cue.queue_free()
		cue = null
		_to(&"hover")
		return
	if k < 1.0:
		return
	cue.queue_free()
	cue = null
	if _under():
		_caught()
	else:
		_bounce()


func _under() -> bool:
	return flat(player.global_position, _fall_to) < (1.7 if eased else by_tier(1.4, 1.25, 1.1))


func _caught() -> void:
	squash = 1.3
	vel *= 0.2
	scene_cue(&"cc_poomf", 1.0)
	jolt(0.2)
	burst(ball.global_position + Vector3(0, r, 0), PINK if turn_kind == &"pink" else Color(0.8, 0.82, 0.9), 14, 0.0)
	var id := who[caught]
	if id == DUST:
		_dust_lands()
		return
	faller.express(&"grin")
	var a := faller
	safe.append(a)
	a.clip(&"idle")
	# Down off it, and out of your way.
	var to := _g(-5.4 + 1.5 * caught, -5.0)
	a.face(to)
	var tw := a.create_tween()
	var from := a.global_position
	tw.tween_interval(0.25)
	tw.tween_method(func(k: float) -> void: a.global_position = from.lerp(to, k) + Vector3(0, 7.0 * k * (1.0 - k), 0), 0.0, 1.0, 0.75)
	tw.tween_callback(func() -> void:
		a.face(home)
		a.clip(&"hop"))
	show_mood(&"grin", 1.5)
	pony_act(&"hop")
	_to(&"down")


## On the grass, on her rump, and up again as high as she was: another go at it.
func _bounce() -> void:
	scene_cue(&"rump_thud", 0.0)
	scene_cue(&"pinkie_boing", -4.0)
	puff(_fall_to + Vector3(0, 0.3, 0), 1.6, Color(0.8, 0.85, 0.6, 0.8))
	jolt(0.18)
	faller.express(&"dazed_goofy")
	fail()
	var a := faller
	var from := a.global_position
	var tw := a.create_tween()
	tw.tween_property(a, "global_position:y", from.y + 15.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_aim()
	_fall_t = -0.75
	_to(&"fall")


## She comes down slower and slower, and stops.
func _hovers(delta: float) -> void:
	if _said == 0:
		_said = 1
		scene_cue(&"wing_flaps", -8.0)
		var f: Object = FlightScript.attach(faller.body)
		if f != null:
			f.call("take_off", 0.3)
		faller.clip(&"idle")
		faller.express(&"oh")
	_calm = move_toward(_calm, 1.0, delta * 2.0)
	var y := ball.global_position.y + r * 0.5 + 0.5
	faller.global_position = faller.global_position.lerp(Vector3(at.x, y + 0.08 * sin(t * 5.0), at.z), 1.0 - exp(-6.0 * delta))
	faller.rotation.y = lerp_angle(faller.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-5.0 * delta))
	vel *= exp(-6.0 * delta)
	if _said == 1 and st_t > 1.0:
		_said = 2
		BarkScript.game_line(faller, "Oh. I can fly.")
		faller.express(&"coy")
	if _said == 2 and st_t > 2.2:
		_said = 3
		pony_face(faller.global_position)
		show_mood(&"deadpan", 3.0)
		pony_to(on_ground(at + right * 2.6 + dir * 0.9), 8.0)
	if _said == 3 and st_t > 3.0:
		_said = 4
		say("We packed it for YOU!")
		pony_face(faller.global_position)
	if _said == 4 and st_t > 4.2:
		win()


var _calm := 0.0
var _lens_x := 0.0


## She burst the balloon. The cloud is not in a good mood either.
func _dust_lands() -> void:
	faller.express(&"cocky")
	faller.clip(&"idle")
	_to(&"end")
	st_t = -1.9
	var a := faller
	a.global_position = ball.global_position + Vector3(0, r * 0.42, 0)
	a.set_yaw(rad_to_deg(atan2(-dir.x, -dir.z)))
	var tw := create_tween()
	tw.tween_interval(0.85)
	tw.tween_callback(func() -> void:
		scene_cue(&"cc_fizz", 6.0))
	tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		scene_cue(&"cc_zap", 3.0, 0.75)
		jolt(0.4)
		_xray = 0.35
		player.call("show_face", &"dazed_goofy", 1.6) if player.has_method("show_face") else null
		_flash_bw()
		tint(ball, Color(1.0, 1.0, 0.85), 1.4)
		if is_instance_valid(a):
			a.express(&"dazed_goofy")
			Folk.put_on(a.body, &"lz_frazzle", Color(1.0, 0.7, 0.25))
			puff(a.global_position + Vector3(0, 1.8, 0), 1.3, Color(0.2, 0.2, 0.24, 0.85), 1.4, 1.5))
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		_color()
		show_mood(&"smug", 3.0)
		pony_to(on_ground(at + right * (r + 1.5) + dir * 0.6), 8.0))
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void: say("We all saw it."))


## What there is to see at the end.
func play_shot() -> Array:
	if st == &"hover" and st_t > 0.5 or st == &"end" and who[-1] == DUST and st_t > -1.7:
		if _lens_x == 0.0:
			_lens_x = 1.4
			for x: float in [1.4, -1.4, 3.0, -3.0]:
				if open_line(at, on_ground(at + dir * 7.0 + right * x)):
					_lens_x = x
					break
		return [on_ground(at + dir * 7.0 + right * _lens_x) + Vector3(0, 2.4, 0), at + Vector3(0, 3.1, 0) + right * 0.7]
	return LookHere.opening(self, at) if st == &"pack" and got == 0 else []


func outro_step(delta: float) -> void:
	t += delta
	if ball != null:
		show_r = lerpf(show_r, r, 1.0 - exp(-7.0 * delta))
		_seat_ball()
		lamp.light_energy = 0.0
	super(delta)


func _exit_tree() -> void:
	super()
	if _goggles != null and is_instance_valid(_goggles):
		_goggles.get_parent().queue_free()


# --- the bot -----------------------------------------------------------------------------

func count() -> String:
	return "%d/%d" % [mini(got, need), need] if st in [&"pack", &"twin"] else "%d/%d" % [caught, who.size()]


func task() -> String:
	if st in [&"pack", &"twin"]:
		if turn_kind == &"storm" and phase == &"play" and (_charge < WARN or _live > 0.0):
			return "Get away, it's about to zap!"
		return "Push big cloud over small ones"
	return "Catch them on your cloud"


func bot(want_win: bool) -> Dictionary:
	if not _built or st in [&"twin", &"burst", &"down", &"hover", &"end"] or _zapped > 0.0:
		return {"still": true, "to": Vector3.INF, "watch": true}
	var me := player.global_position
	if turn_kind == &"storm" and want_win and (_charge < WARN - 0.25 or _live > 0.0):
		var away := ((me - at) * Vector3(1, 0, 1)).normalized()
		return {"to": _clear_of(me, away, 2.0) if flat(me, at) < r + 1.5 else Vector3.INF, "eyes": ball.global_position}
	var goal := Vector3.INF
	if st == &"pack":
		var near := INF
		for p in puffs:
			# (One ahead of the ball, not one abeam of it: that it went round and round, half a minute long.)
			var d := flat(p.at, at) + (2.0 * absf(((at - me) * Vector3(1, 0, 1)).signed_angle_to((p.at - at) * Vector3(1, 0, 1), Vector3.UP)) if _held else 0.0)
			if p.t > 0.4 and d < near:
				near = d
				goal = p.at
	elif st == &"fall":
		return {"to": _fall_to if want_win and flat(me, _fall_to) > 0.4 else Vector3.INF, "still": flat(me, _fall_to) <= 0.4, "eyes": _fall_to}
	if goal == Vector3.INF:
		return {"to": Vector3.INF, "still": true, "eyes": ball.global_position}
	if not _held:
		# (Round behind it first, as anyone would: with the puff at its own back it took hold and let go for two minutes.)
		var on := ((goal - at) * Vector3(1, 0, 1)).normalized()
		var mine := ((me - at) * Vector3(1, 0, 1)).normalized()
		if mine.dot(on) > -0.3:
			var by := on.cross(Vector3.UP) * (1.0 if mine.dot(on.cross(Vector3.UP)) >= 0.0 else -1.0)
			return {"to": at + (by if mine.dot(on) > 0.3 else (by - on).normalized()) * (r + 1.3), "eyes": ball.global_position}
		return {"to": at, "eyes": ball.global_position}
	# (It is the ball that has to be there, and that is before you: on the puff yourself, go on, and round.)
	if flat(me, goal) < r + 0.9:
		return {"to": me + ((at - me) * Vector3(1, 0, 1)).normalized() * 3.0, "eyes": goal}
	return {"to": goal, "eyes": goal}
