extends "res://char_games/char_game.gd"
## MILKY WAY: strawberry milk (her mark is a milk bottle with wings). There is a milk bottle as
## big as she is lying in the grass. Up you get, and run: it rolls under you, and it does not
## stop when you do. Roll it over the strawberries: each one squashes, the milk goes a little
## pinker and leaves its splat, and the splats draw a heart on the grass. The last few berries get
## up and hop for it. All pink, all shaken up: the cap blows and takes you with it.
## NO ROCKS (owner 2026-12-26: "Rocks in the way of crushing strawberry game"): two to four boulders stood among the berries
## and threw you off. Now it is only the berries that are hard to get: more of them run, and faster.
## SHOW: she rolls it over the first two. No button: get on, and lean.

const LookHere := preload("res://world/look_here.gd")
const PicturesScript := preload("res://systems/pictures.gd")
const FIELD := 6.9
const BR := 0.95
const SIZE := 1.27
const TOP := 5.9
const MILK := Color(1.0, 0.985, 0.94)
const BERRY := Color(1.0, 0.36, 0.55)
const SPLAT := Color(1.0, 0.24, 0.42, 1.0)

## THE SECOND TURN (2026-12-31, asked for again only): the berries lie in the two arms of what she is called after, and it turns.
static var _last_turn := -1
var turn_kind: StringName = &"heart"
const TURNS := 0.20
## How large they are drawn (what squashes them is as it was).
const BIG := 1.6

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var bottle: Node3D
var at := Vector3.ZERO
var vel := Vector3.ZERO
var home := Vector3.ZERO
var axle := Vector3(1, 0, 0)
var turn := 0.0
var cue: Decal
## {"node", "at", "up", "hops", "way", "ph"}
var berries: Array[Dictionary] = []
## Pulling up is quicker than setting off. (2026-12-24: at TOP it took 2.8 m to stop.)
const BRAKE := 1.8
var hoppers := 4
var hop_speed := 1.5
var wave := 0
var got := 0
var total := 0
var push := 6.2
var squash := 0.95
var seat := Vector3.ZERO
var _pink := 0.0
var _on := 0.0
var _cool := 0.0
var _from := Vector3.ZERO
var _built := false
var _demo := 0
var _burst := -1.0
var _dust := 0.0
var _slosh := 0.0


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"heart", &"swirl"][_last_turn]
	PicturesScript.ahead({"milk splat": _draw_splat})
	timeout = 38.0
	show_seconds = 5.6
	hoppers = by_tier(6, 7, 8)
	hop_speed = by_tier(1.7, 2.2, 2.7)


func arena_size() -> float:
	return FIELD


## (Up on the bottle, the rock before it was hidden by the bottle.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))


func _at(r: float, f: float) -> Vector3:
	return on_ground(c + right * r + dir * f)


## A point on the heart, 0 to 1 round from its notch; its point is toward you.
func _heart(u: float) -> Vector3:
	var a := TAU * u
	var x := 16.0 * pow(sin(a), 3.0)
	var y := 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)
	return _at(x * 0.3, -(y + 2.0) * 0.3)


## A point on one of the two arms: from near the middle out to the rim, half a turn on the way.
func _arm(k: int, n: int) -> Vector3:
	var u := (k / 2 + 0.5) / ceilf(n * 0.5)
	var a := PI * (k % 2) + u * PI * 0.95
	return _at(cos(a) * lerpf(1.7, 5.3, u), sin(a) * lerpf(1.7, 5.3, u))


## Round it goes, all of it, no faster than you can roll.
func _swirl(delta: float) -> void:
	for b in berries:
		if not b["up"] or b["hops"]:
			continue
		var off := ((b["at"] as Vector3) - c) * Vector3(1, 0, 1)
		var next := c + off.rotated(Vector3.UP, TURNS * delta)
		if not is_open(next, 0.6):
			continue
		b["at"] = on_ground(next)
		var n: Node3D = b["node"]
		n.global_position = b["at"]
		n.rotation.y += TURNS * delta


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	var to_p := player.global_position - c
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	axle = right
	home = open_spot(_at(0.0, 5.9), 1.1, 2.0)
	bottle = model(&"milk_bottle", home, SIZE)
	# (Wide enough to be seen round the bottle from any side: at 1.6 m it lay under it.)
	cue = ground_cue(home, Color(1.0, 0.8, 0.35), 2.5, 2.2)
	_put(home)
	_stain()
	var n: int = by_tier(10, 11, 12)
	for k in n:
		_berry(open_spot(_heart((k + 0.5) / n) if turn_kind == &"heart" else _arm(k, n), 1.15, 3.0), 0.05 * k, false)
	total = n + hoppers
	seat = open_spot(_at(-FIELD - 1.0, 1.5), 0.8, 3.0)
	pony_to(home + dir * 1.4, 5.0)


func _berry(p: Vector3, wait: float, hops: bool) -> void:
	var n := model(&"strawberry", p, 0.05)
	n.rotation.y = randf() * TAU
	n.create_tween().tween_property(n, "scale", Vector3.ONE * BIG, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	berries.append({"node": n, "at": p, "up": true, "hops": hops, "way": Vector3(cos(berries.size() * 2.4), 0, sin(berries.size() * 2.4)), "ph": randf()})


func _stain() -> void:
	tint(bottle, MILK.lerp(BERRY, _pink), 0.12)


# --- the bottle -----------------------------------------------------------------------

func _put(p: Vector3) -> void:
	at = on_ground(p)
	vel = Vector3.ZERO
	_place(0.0)


## Laid across the way it rolls; turned under you as far as it has gone.
func _place(delta: float) -> void:
	if vel.length() > 0.4:
		var want := Vector3.UP.cross(vel.normalized())
		if want.dot(axle) < 0.0:
			want = -want
		axle = axle.slerp(want, 1.0 - exp(-5.0 * delta)).normalized() if axle.dot(want) > -0.99 else want
	turn += vel.dot(axle.cross(Vector3.UP)) * delta / BR
	var b := Basis(axle, Vector3.UP, axle.cross(Vector3.UP))
	bottle.global_transform = Transform3D((b * Basis(Vector3.RIGHT, turn)).scaled(Vector3.ONE * SIZE), at + Vector3(0, BR - 0.03, 0))


## Rolls it on a frame.
func _roll(delta: float) -> void:
	var rim := at - c
	rim.y = 0.0
	# The field dips: near its edge it leans back in, and past it, it comes back.
	if rim.length() > FIELD - 1.2:
		vel -= rim.normalized() * (rim.length() - FIELD + 1.2) * 9.0 * delta
	var sp := vel.length()
	if sp > 0.02:
		var go := vel * delta
		if sp > 0.6 and not is_open(at + go + vel.normalized() * 0.5, 0.6) and is_open(at, 0.6):
			var back := (c - at)
			back.y = 0.0
			vel = back.normalized() * clampf(sp * 0.6, 1.5, TOP)
			sound(&"delivery_thud", at)
			go = vel * delta
		at = on_ground(at + go)
		_dust -= delta * sp
		if _dust <= 0.0 and sp > 2.0:
			_dust = 1.1
			puff(at + Vector3(0, 0.12, 0), 0.9, Color(0.93, 0.95, 0.85, 0.6), 0.3, 0.45)
	_place(delta)
	for b in berries:
		if b["up"] and flat(b["at"], at) < squash:
			_squash(b)


func _squash(b: Dictionary) -> void:
	b["up"] = false
	got += 1
	var n: Node3D = b["node"]
	var p: Vector3 = b["at"]
	n.global_position = p
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.9, 0.12, 1.9), 0.07)
	tw.tween_property(n, "scale", Vector3(0.05, 0.05, 0.05), 0.25)
	tw.tween_callback(n.hide)
	var s := ground_paint(p, SPLAT, 0.4)
	s.texture_albedo = _splat()
	s.rotation.y = randf() * TAU
	b["splat"] = s
	s.create_tween().tween_property(s, "size", Vector3(3.0, s.size.y, 3.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 7:
		var d := model(&"drop", p + Vector3(0, 0.3, 0), randf_range(0.5, 0.9))
		tint(d, BERRY, 0.2)
		var out := Vector3(cos(k * 0.9), 0, sin(k * 0.9)) * randf_range(0.9, 1.7)
		var t2 := d.create_tween()
		t2.tween_property(d, "global_position", p + out * 0.6 + Vector3(0, randf_range(0.9, 1.7), 0), 0.2).set_ease(Tween.EASE_OUT)
		t2.tween_property(d, "global_position", p + out, 0.26).set_ease(Tween.EASE_IN)
		t2.tween_callback(d.queue_free)
	puff(p + Vector3(0, 0.4, 0), 1.3, Color(1.0, 0.7, 0.8, 0.85), 0.4, 0.4)
	sound(&"scoop_pop", p)
	sound(StringName("dig_gem_%d" % clampi(1 + got * 8 / maxi(1, total), 1, 9)), p)
	_slosh = 1.0
	# (She is all for it.)
	if phase == &"play" and got % 4 == 0 and pony != null and not pony.call("is_dashing"):
		pony_act(&"hop" if got % 8 else &"laugh")


static var _splat_tex: ImageTexture = null


## A burst of squashed berry: a wet middle, long uneven fingers, a few drops flung clear.
static func _splat() -> ImageTexture:
	if _splat_tex == null:
		_splat_tex = ImageTexture.create_from_image(PicturesScript.take("milk splat", _draw_splat)[0])
	return _splat_tex


## (Point by point, 40 ms: on a worker from begin() on.)
static func _draw_splat() -> Array:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var drops: Array[Vector3] = []
	for k in 9:
		var a := k * 2.4
		var d := 0.66 + 0.2 * absf(sin(k * 5.1))
		drops.append(Vector3(cos(a) * d, sin(a) * d, 0.035 + 0.03 * absf(cos(k * 3.7))))
	for y in n:
		for x in n:
			var p := Vector2(x - n * 0.5, y - n * 0.5) / (n * 0.5)
			var a := p.angle()
			var edge := 0.44 + 0.1 * sin(a * 5.0 + 0.6) + 0.09 * sin(a * 8.0 + 2.0) + 0.05 * sin(a * 13.0)
			var v := 1.0 - smoothstep(edge - 0.03, edge + 0.03, p.length())
			for d in drops:
				v = maxf(v, 1.0 - smoothstep(d.z - 0.02, d.z + 0.02, p.distance_to(Vector2(d.x, d.y))))
			img.set_pixel(x, y, Color(1, 1, 1, v * 0.9))
	return [img]


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return _at(0.0, 3.0) + Vector3(0, 1.2, 0) if _built else Vector3.INF


var _aim: Array[Vector3] = []


func demo(delta: float, st: float) -> void:
	_colour(delta)
	var hers: Node3D = pony.get(&"visuals")
	if _demo == 0:
		_demo = 1
		say("Who wants strawberry milk?")
		# The two berries nearest the bottle.
		var by := berries.duplicate()
		by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return flat(a["at"], home) < flat(b["at"], home))
		_aim = [by[0]["at"], by[1]["at"], _at(0.0, 4.6)]
	elif _demo == 1 and st > 0.9:
		_demo = 2
		pony_act(&"jump")
		pony.global_position = home + Vector3(0, 0.05, 0)
		if hers != null:
			hers.create_tween().tween_property(hers, "position:y", BR * 2.0 - 0.05, 0.25).set_ease(Tween.EASE_OUT)
		sound(&"scoop_pop", home)
	elif _demo == 2 and st > 1.3:
		# She steers it with her hooves: it goes, and she is on it.
		if not _aim.is_empty() and st < 4.4:
			var to := _aim[0] - at
			to.y = 0.0
			vel = vel.move_toward(to.normalized() * 4.4, 13.0 * delta)
			pony_face(pony.global_position + vel)
			if to.length() < 0.6:
				_aim.remove_at(0)
			_roll(delta)
			pony.global_position = at + Vector3(0, 0.05, 0)
		else:
			_demo = 3
			vel = Vector3.ZERO
			if hers != null:
				hers.create_tween().tween_property(hers, "position:y", 0.0, 0.3).set_ease(Tween.EASE_IN)
			pony_to(seat, 5.0)
			say("Hop on! Lean into it!")


func start_play() -> void:
	var hers: Node3D = pony.get(&"visuals")
	if hers != null:
		hers.position.y = 0.0
	pony_to(seat, 5.0)
	# (Those she rolled over to show you are hers: you have as many left to do, and none done.)
	total -= got
	got = 0
	LookHere.at(self, home)


# --- play -----------------------------------------------------------------------------

func _colour(delta: float) -> void:
	var want := clampf(float(got) / maxf(1.0, total), 0.0, 1.0)
	if absf(_pink - want) > 0.002:
		_pink = move_toward(_pink, want, delta * 0.35)
		_stain()


func step(delta: float, _dist: float) -> void:
	_colour(delta)
	if _burst >= 0.0:
		_blow(delta)
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(at)
	_cool = maxf(0.0, _cool - delta)
	_hoppers(delta)
	if turn_kind == &"swirl":
		_swirl(delta)
	cue.visible = not riding
	if not riding:
		vel = vel.move_toward(Vector3.ZERO, 2.6 * delta)
		_roll(delta)
		cue.global_position = at
		if _cool <= 0.0 and flat(player.global_position, at) < BR + 0.75 and up_by() < BR * 2.0 + 0.6:
			_mount()
		return
	if _on > 0.25 and hopped_off():
		ride_end()
		_cool = 0.7
		return
	_on += delta
	var wish := ride_wish()
	if wish.length() > 0.15 and _on > 0.2:
		var back := vel.length() > 1.0 and wish.normalized().dot(vel.normalized()) < 0.2
		vel = vel.move_toward(wish * TOP, push * (BRAKE if back else 1.0) * delta)
	else:
		vel = vel.move_toward(Vector3.ZERO, 1.7 * delta)
	_roll(delta)
	var top := at + Vector3(0, BR * 2.0 - 0.06, 0)
	# Up onto it in one bound.
	var k := clampf(_on / 0.25, 0.0, 1.0)
	ride(_from.lerp(top, k) + Vector3(0, sin(k * PI) * 0.7, 0))
	for b in berries:
		if b["up"]:
			return
	if wave == 0:
		_second()
	else:
		_pop()


func _mount() -> void:
	_from = player.global_position
	_on = 0.0
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"scoop_pop", at)
	puff(at + Vector3(0, BR, 0), 1.6, Color(1, 1, 1, 0.6), 0.4, 0.35)
	ride(_from)


## The last few are not going quietly.
func _second() -> void:
	wave = 1
	say("Hey! No hopping off!")
	pony_act(&"laugh")
	for k in hoppers:
		var a := TAU * k / hoppers + 0.4
		_berry(open_spot(c + Vector3(cos(a), 0, sin(a)) * 3.4, 1.15, 3.0), 0.06 * k, true)


func _hoppers(delta: float) -> void:
	for b in berries:
		if not b["up"] or not b["hops"]:
			continue
		var p: Vector3 = b["at"]
		var way: Vector3 = b["way"]
		var off := p - at
		off.y = 0.0
		if off.length() < 3.4:
			way = way.slerp(off.normalized(), minf(1.0, 2.5 * delta)).normalized() if way.dot(off.normalized()) > -0.98 else way.rotated(Vector3.UP, 0.1)
		var rim := p - c
		rim.y = 0.0
		if rim.length() > FIELD - 1.7:
			way = (way - rim.normalized() * 4.0 * delta).normalized()
		var next := p + way * hop_speed * delta
		b["way"] = way
		b["ph"] = float(b["ph"]) + delta * 2.4
		if is_open(next, 1.0):
			p = on_ground(next)
		else:
			b["way"] = -way
		b["at"] = p
		var h := absf(sin(float(b["ph"]) * PI))
		var n: Node3D = b["node"]
		n.global_position = p + Vector3(0, h * 0.6, 0)
		n.rotation.x = sin(float(b["ph"]) * PI) * 0.25
		if n.scale.x > 1.0:
			n.scale = Vector3(1.05 + 0.2 * (1.0 - h), 1.0 + 0.25 * h, 1.05 + 0.2 * (1.0 - h)) * (BIG / 1.15)


func reset_round() -> void:
	pony_act(&"startle")
	if wave == 1:
		return
	# One squashed berry is back (the first two times; after that the walk back to the bottle is enough).
	if misses > 2 and tier < 2:
		return
	for b in berries:
		if not b["up"]:
			b["up"] = true
			got -= 1
			if b.get("splat") != null:
				(b["splat"] as Node3D).queue_free()
				b["splat"] = null
			var n: Node3D = b["node"]
			n.show()
			n.scale = Vector3.ONE * 0.05
			var tw := n.create_tween()
			tw.tween_interval(0.4)
			tw.tween_property(n, "scale", Vector3.ONE * BIG, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			break


func make_easier() -> void:
	squash = 1.25
	hop_speed *= 0.5


# --- the cap --------------------------------------------------------------------------

func _pop() -> void:
	_burst = 0.0
	vel = Vector3.ZERO
	cue.visible = false
	say("Uh oh. It's all shaken up!")


## It shudders, stands on its end, and goes off like a cork.
func _blow(delta: float) -> void:
	var was := _burst
	_burst += delta
	if _burst < 0.8:
		var k := _burst / 0.8
		var j := Vector3(sin(t * 61.0), absf(sin(t * 47.0)), sin(t * 53.0)) * 0.07 * k
		bottle.position = at + Vector3(0, BR - 0.03, 0) + j
		bottle.scale = Vector3.ONE * SIZE * (1.0 + 0.1 * k)
		ride(at + Vector3(0, BR * 2.0 - 0.06, 0) + j)
		return
	if was < 0.8:
		ride_end()
		var body := player as CharacterBody3D
		if body != null:
			body.velocity = (c - at).limit_length(1.0) * 2.0 + Vector3(0, 12.5, 0)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
		sound(&"boom_launch", at)
		var up := Basis(Vector3(0, 1, 0), -right, dir).scaled(Vector3.ONE * SIZE)
		bottle.global_transform = Transform3D(up, at + Vector3(0, 1.35, 0))
		for k in 5:
			puff(at + Vector3(0, 3.0 + 0.4 * k, 0), 2.6, Color(1.0, 0.75, 0.84, 0.95), 2.0, 0.8)
		pony_act(&"hop")
	if _burst < 2.0 and fmod(_burst, 0.05) < delta:
		# A fountain of it, and hearts in the fountain.
		var neck := at + Vector3(0, 3.1, 0)
		var a := randf() * TAU
		var d: Node3D = model(&"drop", neck, randf_range(1.4, 2.6))
		tint(d, BERRY, 0.3)
		var out := Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 3.8)
		# It goes up as high as you do, round you.
		var lift := maxf(0.0, player.global_position.y - neck.y) * randf_range(0.6, 1.15) + randf_range(1.2, 2.4)
		puff(neck + Vector3(0, lift * randf_range(0.3, 0.8), 0), 1.5, Color(1.0, 0.68, 0.8, 0.8), 0.5, 0.5)
		var tw := d.create_tween()
		tw.tween_property(d, "global_position", neck + out * 0.5 + Vector3(0, lift, 0), 0.4).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "global_position", on_ground(at + out), 0.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(d.queue_free)
		if randf() < 0.4:
			var h := glow_sprite(&"heart", neck, 0.6, Color(1.0, 0.45, 0.65))
			var t2 := h.create_tween()
			t2.tween_property(h, "global_position", neck + out * 0.5 + Vector3(0, lift + 1.0, 0), 1.0).set_ease(Tween.EASE_OUT)
			t2.parallel().tween_property(h, "scale", Vector3.ONE * 0.05, 1.1)
			t2.tween_callback(h.queue_free)
	# One slow somersault on the way.
	set_flip(-TAU * smoothstep(0.9, 2.1, _burst))
	if _burst > 1.6 and landed() or _burst > 6.0:
		set_flip(0.0)
		win()


func count() -> String:
	return "%d/%d" % [mini(got, total), total] if phase == &"play" else ""


func task() -> String:
	# (What for, from the first: "Run onto the bottle" said nothing of the berries, 2026-12-31.)
	return "Roll over the strawberries" if riding else "Get on, roll over the strawberries"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or _burst >= 0.0:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if not riding:
		return {"to": at if landed() else Vector3.INF}
	var to := Vector3.INF
	if not want_win:
		return {"to": seat}
	else:
		var near := INF
		for b in berries:
			if not b["up"]:
				continue
			var d: float = flat(b["at"], at) - 0.35 * ((b["at"] as Vector3) - at).normalized().dot(vel)
			if d < near:
				near = d
				to = b["at"]
	if to == Vector3.INF:
		return {"to": Vector3.INF}
	var way := to - at
	way.y = 0.0
	# Lean where the roll is off the line, not only at the berry.
	var lean := way.normalized() * minf(TOP, way.length() * 1.6 + 1.6) - vel
	return {"to": p + lean.normalized() * 3.0 if lean.length() > 0.3 else p + way.normalized() * 3.0}


func play_shot() -> Array:
	return LookHere.opening(self, home + Vector3(0, 0.8, 0)) if got == 0 and not riding else []
