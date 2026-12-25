extends "res://char_games/char_game.gd"
## NIGHT LIGHT: the moon swing. He is Twilight's and Shining Armor's dad, the moon is his mark,
## and he has hung it on two threads from a star for you, and he pushes. Climb on, lean with the
## swing to go higher, and jump at the top of it: you sail off through the stars he hung out and
## gather them in. They fly up and hang round the big star like the mobile over a cradle. One
## star, then two in one leap, then three, each string higher than the last. Come down without
## one and he is ready to push again (soft fail).
## SHOW: he goes first, dad that he is. No button: lean, and hop.

const L := 5.04
const SEAT := 0.78
## The swing's own pull (rad/s2 for each radian): three seconds there and back.
const W2 := 4.6
const MAX_A := 1.12
const MOON := Color(1.0, 0.93, 0.55)
const GOLD := Color(1.0, 0.84, 0.35)

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var side := Vector3(1, 0, 0)
var hook := Vector3.ZERO
var moon: Node3D
var big: Node3D
var lamp: OmniLight3D
var cue: Decal
var th := 0.0
var om := 0.0
## Strings of stars, as (along, up) metres from under the hook.
var strings: Array = []
var string_i := 0
## {"node", "at", "up"}
var stars: Array[Dictionary] = []
var hung: Array[Node3D] = []
var pump := 0.85
var reach := 1.35
var kick := 0.16
var spot := Vector3.ZERO
var flying := false
var _air := 0.0
var _caught := 0
var _run := Vector3.ZERO
var _spin := false
var _on := 0.0
var _cool := 0.0
var _from := Vector3.ZERO
var _was_om := 0.0
var _built := false
var _demo := 0
var _dv := Vector2.ZERO
var _dp := Vector2.ZERO
var _end := -1.0
var _bright := 0.0
var _wait := 0.0


func begin() -> void:
	timeout = 40.0
	show_seconds = 6.0
	show_lens = true
	pump = by_tier(0.95, 0.85, 0.78)
	reach = by_tier(1.45, 1.3, 1.2)
	strings = [[Vector2(4.6, 3.7)], [Vector2(4.3, 3.9), Vector2(6.0, 4.6)], [Vector2(4.4, 4.3), Vector2(5.8, 5.5), Vector2(7.5, 5.2)]]


func arena_size() -> float:
	return 8.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	_sway(delta)
	var d := show_dist(dist)
	# Round a corner from it you would miss his turn: he waits till you can see the swing.
	if phase == &"show" and not _show_live and _wait < 15.0 and not open_line(player.global_position, c):
		_wait += delta
		d = INF
	super(delta, d)
	_hang()


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var away := pony.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.BACK
	var lane := clear_lane(away, 5.5, 9.5)
	dir = lane[1]
	c = lane[0]
	_arena_c = c
	side = dir.cross(Vector3.UP).normalized()
	# Over the highest ground it swings across.
	var y := c.y
	for k in 7:
		var p := c + dir * (k - 3) * 0.6
		y = maxf(y, ground(p.x, p.z))
	c.y = y
	hook = c + Vector3(0, L + SEAT, 0)
	moon = model(&"moon_swing", hook)
	tint(moon, MOON, 0.55)
	big = model(&"star", hook + Vector3(0, 0.45, 0), 3.0, -dir)
	tint(big, GOLD, 0.9)
	for s: float in [-1.0, 1.0]:
		var cl := model(&"cloud", hook + side * s * 1.0 + dir * s * 0.35 + Vector3(0, 0.1, 0), 1.7, -dir)
		tint(cl, Color(0.8, 0.84, 1.0), 0.18)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.7)
	lamp.light_energy = 1.1
	lamp.omni_range = 8.0
	lamp.shadow_enabled = false
	add_child(lamp)
	cue = ground_cue(c, MOON, 1.4, 2.0)
	spot = open_spot(c - dir * 5.4 + side * 1.3, 0.8, 2.5)
	pony_to(open_spot(c + side * 1.6, 0.7, 2.0), 4.0)
	_string(0)


func _seat_at(a: float) -> Vector3:
	return hook + dir * L * sin(a) - Vector3(0, L * cos(a), 0)


## Out along the way it swings.
func _way(a: float) -> Vector3:
	return dir * cos(a) + Vector3(0, sin(a), 0)


## Its horns stand to your left and right, so from behind you ride in a great bright smile.
func _swing_basis(a: float) -> Basis:
	return Basis(side, Vector3.UP, -dir) * Basis(Vector3.RIGHT, a)


## How high it is swinging: the angle it will get to.
func _amp() -> float:
	return acos(clampf(cos(th) - om * om / (2.0 * W2), -1.0, 1.0))


func _sway(delta: float) -> void:
	om -= W2 * sin(th) * delta
	om *= exp(-(0.05 if riding or phase == &"show" else 1.1) * delta)
	th += om * delta
	_bright = lerpf(_bright, clampf(_amp() / 0.9, 0.0, 1.0) if riding else 0.0, 1.0 - exp(-3.0 * delta))


func _hang() -> void:
	if moon == null:
		return
	moon.global_transform = Transform3D(_swing_basis(th), hook)
	tint(moon, MOON, 0.45 + 0.5 * _bright)
	lamp.global_position = _seat_at(th) + Vector3(0, 1.6, 0) - dir * 1.0
	big.rotation.z = sin(t * 0.9) * 0.1
	for s in stars:
		if s["up"]:
			var n: Node3D = s["node"]
			n.global_position = (s["at"] as Vector3) + Vector3(0, sin(t * 2.0 + (s["at"] as Vector3).x) * 0.08, 0)
			n.rotation.z = sin(t * 1.6 + (s["at"] as Vector3).z) * 0.2
	# The mobile: the ones you have, going slowly round the big star.
	for i in hung.size():
		var a := TAU * i / 6.0 + t * (0.5 if _end < 0.0 else 2.6)
		var to := hook + Vector3(cos(a) * 1.9, 0.5 - 0.35 * (i % 2), sin(a) * 1.9)
		hung[i].global_position = hung[i].global_position.lerp(to, 0.09)


## Hang out a string of stars on threads of light.
func _string(i: int) -> void:
	string_i = i
	stars.clear()
	for k in (strings[i] as Array).size():
		var v: Vector2 = strings[i][k]
		var at := c + dir * v.x + Vector3(0, v.y, 0)
		var n := model(&"star", at, 0.05, -dir)
		tint(n, GOLD, 0.9)
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.9, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.12 * k)
		stars.append({"node": n, "at": at, "up": true})
	sound(&"sparkle", c + dir * 5.0)


func _take(s: Dictionary) -> void:
	s["up"] = false
	_caught += 1
	var n: Node3D = s["node"]
	hung.append(n)
	tint(n, GOLD, 1.3)
	var at: Vector3 = s["at"]
	for k in 7:
		var g := glow_sprite(&"star", at, 0.42, GOLD.lightened(0.3))
		var a := TAU * k / 7.0
		var tw := g.create_tween()
		tw.tween_property(g, "global_position", at + side * cos(a) * 1.3 + Vector3(0, sin(a) * 1.3, 0), 0.45).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(g, "scale", Vector3.ONE * 0.05, 0.55)
		tw.tween_callback(g.queue_free)
	sound(StringName("dig_gem_%d" % clampi(hung.size() + _caught, 1, 9)), at)


## How the leap goes: (along, up) speed for a jump off now. A big swing, let go on the way up,
## goes far; let go on the way back it only drops you.
func _leap() -> Vector2:
	var p := clampf(_amp() / MAX_A, 0.0, 1.0)
	var when := 1.0 if om > 0.0 and th > 0.12 else (0.6 if om > 0.0 or th > 0.5 else 0.25)
	return Vector2(lerpf(1.4, 4.3, p), lerpf(2.4, 7.9, p)) * Vector2(when, lerpf(0.5, 1.0, when))


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return c + dir * 1.6 + Vector3(0, 2.3, 0) if _built else Vector3.INF


func demo(delta: float, st: float) -> void:
	var hers: Node3D = pony.get(&"visuals")
	if hers == null:
		return
	if _demo == 0:
		_demo = 1
		say("Best seat in the sky, kiddo!")
	elif _demo == 1 and st > 0.9:
		_demo = 2
		pony.global_position = on_ground(c) + Vector3(0, 0.05, 0)
		pony_face(c + dir * 9.0)
		pony_act(&"jump")
		om = -1.95
		sound(&"scoop_pop", c)
	elif _demo == 2:
		pony_face(pony.global_position + dir * 9.0)
		var to := _seat_at(th) - pony.global_position
		hers.position = hers.position.lerp(to, clampf((st - 0.9) / 0.25, 0.0, 1.0))
		if st > 1.8 and om > 0.0 and th > 0.42:
			_demo = 3
			_dp = Vector2(L * sin(th), hers.position.y)
			_dv = Vector2(4.0, 5.9)
			pony_act(&"jump")
			sound(&"boom_launch", _seat_at(th))
	elif _demo == 3:
		_dv.y = maxf(_dv.y - 9.8 * delta, -5.5)
		_dp += _dv * delta
		hers.position = dir * _dp.x + Vector3(0, _dp.y, 0)
		if stars[0]["up"] and (pony.global_position + hers.position + Vector3(0, 1, 0)).distance_to(stars[0]["at"]) < 1.6:
			_take(stars[0])
		if _dp.y <= 0.05 or st > 5.4:
			_demo = 4
			hers.position = Vector3.ZERO
			pony.global_position = on_ground(c + dir * _dp.x) + Vector3(0, 0.05, 0)
			pony_to(spot, 6.0)
			say("Your turn! I'll push!")


func start_play() -> void:
	var hers: Node3D = pony.get(&"visuals")
	if hers != null:
		hers.position = Vector3.ZERO
	if _demo < 4:
		pony.global_position = on_ground(pony.global_position) + Vector3(0, 0.05, 0)
	pony_to(spot, 6.0)
	# His star goes back up for you.
	for n in hung:
		n.queue_free()
	hung.clear()
	_caught = 0
	if not stars[0]["up"]:
		_string(0)
	th *= 0.3
	om = 0.0


# --- play -----------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	if _end >= 0.0:
		_finale(delta)
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(_seat_at(th))
	_cool = maxf(0.0, _cool - delta)
	cue.visible = not riding and not flying
	if flying:
		_fly(delta)
	elif riding:
		_ride(delta)
	elif _cool <= 0.0 and up_by() < 1.2 and flat(player.global_position, _seat_at(th)) < 1.35:
		_from = player.global_position
		_on = 0.0
		_was_om = 0.0
		ride(_from, true)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
		sound(&"scoop_pop", _from)


func _ride(delta: float) -> void:
	if _on > 0.35 and hopped_off():
		_jump_off()
		return
	var fresh := _on < 0.35
	_on += delta
	if fresh and _on >= 0.35:
		# Up you go: his first push.
		om = 0.85
		_push()
	var lean := ride_wish().dot(dir)
	if not fresh and _amp() < MAX_A:
		# With the swing it goes higher. Against it nothing is lost.
		if lean * om > 0.0:
			om += lean * pump * delta
	# He pushes at the back of every swing.
	if _was_om < 0.0 and om >= 0.0 and th < -0.1 and _amp() < MAX_A:
		om += kick
		_push()
	_was_om = om
	var k := clampf(_on / 0.3, 0.0, 1.0)
	ride(_from.lerp(_seat_at(th), k) + Vector3(0, sin(k * PI) * 0.6, 0), true)
	set_flip(-th * 0.75 * way_of(player).dot(dir))


func _push() -> void:
	magic(0.9, [moon])
	pony_act(&"nod")
	sound(&"cloud_soft", _seat_at(th))
	for k in 4:
		var s := glow_sprite(&"star", HornGlow.tip_of(pony), 0.34, HornGlow.color_of(pony).lightened(0.3))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", _seat_at(th) + Vector3(randf_range(-0.5, 0.5), 0.3 + 0.2 * k, 0), 0.25 + 0.05 * k)
		tw.tween_property(s, "scale", Vector3.ONE * 0.05, 0.2)
		tw.tween_callback(s.queue_free)


func _jump_off() -> void:
	var v := _leap()
	ride_end()
	flying = true
	_air = 0.0
	_caught = 0
	_run = dir * v.x
	_spin = v.y > 5.0
	(player as CharacterBody3D).velocity = _run + Vector3(0, v.y, 0)
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"boom_launch" if _spin else &"scoop_pop", player.global_position)
	puff(player.global_position, 1.6, Color(1.0, 0.95, 0.7, 0.8), -0.4, 0.5)


func _fly(delta: float) -> void:
	_air += delta
	var body := player as CharacterBody3D
	var mid := player.global_position + Vector3(0, 1.0, 0)
	var v := body.velocity
	# Your own lean still tells a little; the sky is soft on the way down.
	v.x = _run.x
	v.z = _run.z
	v.y = maxf(v.y, -5.5)
	for s in stars:
		if not s["up"]:
			continue
		var to: Vector3 = (s["at"] as Vector3) - mid
		if to.length() < reach:
			_take(s)
		elif to.length() < 2.6 and to.dot(dir) > 0.0:
			# Near one, you are drawn to it.
			var want := to.normalized() * maxf(v.length(), 4.0)
			v.y = lerpf(v.y, want.y, 1.0 - exp(-4.0 * delta))
	body.velocity = v
	if fmod(_air, 0.07) < delta:
		var g := glow_sprite(&"star", mid - Vector3(0, 0.5, 0), 0.3, GOLD)
		var tw := g.create_tween()
		tw.tween_property(g, "scale", Vector3.ONE * 0.05, 0.7)
		tw.tween_callback(g.queue_free)
	if _spin:
		set_flip(-TAU * smoothstep(0.1, 1.15, _air))
	if _air > 0.25 and landed() or _air > 5.0:
		_down()


func _down() -> void:
	flying = false
	_cool = 0.2
	set_flip(0.0)
	var left := 0
	for s in stars:
		left += 1 if s["up"] else 0
	if left == 0:
		pony_act(&"hop")
		if string_i + 1 >= strings.size():
			_end = 0.0
			say("That's my little star!")
			sound(&"bloom_fanfare", hook)
		else:
			say(["Look at you go!", "Higher! Don't tell your mom!"][mini(string_i, 1)])
			_string(string_i + 1)
	elif _caught == 0:
		say(["Bend your knees, champ!", "Almost! Hop back on!"].pick_random())
		fail()


func reset_round() -> void:
	pony_act(&"nod")


func make_easier() -> void:
	pump *= 1.35
	reach = 1.8


## All six turning over the swing, and the sky joins in.
func _finale(delta: float) -> void:
	var was := _end
	_end += delta
	pony_face(player.global_position)
	for k in 6:
		if was < 0.18 * k and _end >= 0.18 * k:
			var from := hook + side * (k - 2.5) * 3.0 + Vector3(0, 5.0, 0) - dir * 3.0
			var s := glow_sprite(&"star", from, 0.9, GOLD.lightened(0.35))
			var tw := s.create_tween()
			tw.tween_property(s, "global_position", from + dir * 11.0 - Vector3(0, 4.0, 0), 0.8)
			tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 0.8).set_ease(Tween.EASE_IN)
			tw.tween_callback(s.queue_free)
			sound(&"sparkle", from)
	if _end > 1.4:
		win()


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or _end >= 0.0:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if flying:
		return {"to": p + dir * 3.0, "speed": _run.length()}
	if not riding:
		return {"to": c if landed() else Vector3.INF}
	if not want_win:
		return {"to": Vector3.INF, "jump": _on > 0.6}
	var need: float = [0.72, 0.9, 1.08][string_i]
	# She only ever leans forward, as somepony who holds W would.
	return {"to": p + dir * 4.0, "jump": om > 0.0 and th > 0.5 and _amp() >= need}
