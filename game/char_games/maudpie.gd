extends "res://char_games/char_game.gd"
## MAUD PIE: rocks.
##   1. SKIP A STONE: it bobs up and down a tall post; the green band is the sweet spot. Stand in the
##      ring, E to stop it: in the green it skips four times across the pond; anywhere else it plops
##      in after one or two (soft fail, the stone starts bobbing again).
##   2. SHE SKIPS IT BACK: she is on the boulder in the middle of the pond. Nopony saw her go. The
##      stone comes skipping at the ring; be in it, and E as it gets to you. Quicker each time, and
##      never the same ring twice running.
##   3. The last one she lets go by. She waits. So do you. It comes back from behind.
## (2026-12-22: it was three stones at the post and no more.)

const BAR_H := 2.2
const PERIOD := 1.7

var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var spot := Vector3.ZERO
var ring: Node3D
var bar_base := Vector3.ZERO
var band: Node3D
var slider: Node3D
var stone: Node3D
var band_lo := 0.62
var band_hi := 0.82
var v := 0.0
var bob_t := 0.0
var bobbing := true
## The flying stone: < 0 when none.
var throw_t := -1.0
var throw_from := Vector3.ZERO
var throw_skips := 0
var throw_hops: Array[float] = []
var demo_thrown := false


var _built := false
var good := 0
var pile: Array[Node3D] = []
var period := PERIOD


## The rally: "" not yet, over (she is there), wait, in (at you), out (at her), gone, back (from
## behind you), end.
var rally: StringName = &""
var rally_t := 0.0
var volley := 0
var volleys := 5
var fly_len := 1.9
var hit_window := 0.24
var isle := Vector3.ZERO
var catch_at := Vector3.ZERO
var places: Array[Vector3] = []
var catch_ring: Node3D
var from_at := Vector3.ZERO
var swung := false


func begin() -> void:
	timeout = 45.0
	volleys = by_tier(5, 6, 7)
	fly_len = by_tier(1.9, 1.7, 1.5)
	hit_window = by_tier(0.24, 0.2, 0.17)
	show_seconds = 4.2
	period = by_tier(PERIOD, 1.4, 1.15)
	var half: float = by_tier(0.1, 0.08, 0.06)
	band_lo = 0.72 - half
	band_hi = 0.72 + half


func arena_size() -> float:
	return 9.0


## Built on the first frame, not in begin(): the harness calls begin() before the world is in
## the tree, where global positions do not stick.
func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	# The whole layout centred on open ground (pond behind, post to her side).
	var o := arena(arena_size())
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - o
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	# The pond: away from the player, behind her.
	var pond_c := on_ground(o - dir * 7.5)
	model(&"pond", pond_c, 1.0, dir)
	isle = pond_c + right * -0.4 + Vector3(0, 0.02, 0)
	model(&"boulder", isle, 0.62, dir)
	spot = open_spot(o + right * 2.4, 1.0, 3.0)
	# Your three stones, in a row beside the ring: one goes per good skip.
	for i in 3:
		var ps := model(&"skip_stone", on_ground(spot - right * 1.3 + dir * (0.45 * (i - 1))) + Vector3(0, 0.07, 0), 1.25)
		ps.rotation.y = float(i) * 1.3
		pile.append(ps)
	bar_base = open_spot(spot + right * 1.3, 0.5, 2.0)
	model(&"gauge", bar_base)
	band = model(&"gauge_band", bar_base)
	tint(band, Color(0.35, 0.92, 0.42), 0.35)
	_place_band()
	slider = model(&"gauge_stone", bar_base)
	stone = model(&"skip_stone", o)
	stone.visible = false
	# Where she can send it: along your side of the water.
	places = [spot]
	for x: float in [0.4, -1.8, 4.6, -3.6]:
		var p := on_ground(o + right * x)
		if is_open(p, 0.9) and flat(p, bar_base) > 1.2 and open_line(spot, p):
			places.append(p)
	pony_face(o - dir)
	say("Rock.")


func _place_band() -> void:
	band.scale = Vector3(1, (band_hi - band_lo) * BAR_H, 1)
	band.global_position = bar_base + Vector3(0, (band_lo + band_hi) * 0.5 * BAR_H, 0)


func _bob(delta: float) -> void:
	if not bobbing:
		return
	bob_t += delta
	var ph := fmod(bob_t, period) / period
	v = 1.0 - absf(ph * 2.0 - 1.0)
	slider.global_position = bar_base + Vector3(0, 0.1 + v * (BAR_H - 0.2), 0)


func demo(delta: float, st: float) -> void:
	if st < 1.4:
		_bob(delta)
	elif not demo_thrown:
		demo_thrown = true
		bobbing = false
		v = (band_lo + band_hi) * 0.5
		slider.global_position = bar_base + Vector3(0, 0.1 + v * (BAR_H - 0.2), 0)
		pony_act(&"rear")
		_throw(pony.global_position, 4)
	_fly(delta)


func start_play() -> void:
	ring = marker(spot)
	bobbing = throw_t < 0.0
	bob_t = 0.0


func step(delta: float, _dist: float) -> void:
	if rally != &"":
		_rally(delta)
		return
	_bob(delta)
	_fly(delta)


func can_act() -> bool:
	if rally != &"":
		return (rally == &"in" or rally == &"back") and not swung and flat(player.global_position, catch_at) < 1.5
	return throw_t < 0.0 and flat(player.global_position, spot) < 1.3


func act() -> void:
	if rally != &"":
		_swing()
		return
	bobbing = false
	var mid := (band_lo + band_hi) * 0.5
	var skips := 4
	if v < band_lo or v > band_hi:
		skips = 1 if absf(v - mid) > 0.35 else 2
	_throw(player.global_position, skips)


func _throw(from: Vector3, skips: int) -> void:
	throw_from = on_ground(from) + Vector3(0, 1.0, 0)
	throw_skips = skips
	throw_t = 0.0
	throw_hops.clear()
	var len := 2.6
	for i in skips + 1:
		throw_hops.append(len)
		len *= 0.8
	stone.visible = true
	stone.global_position = throw_from
	sound(&"ui_move", from)


## The stone in the air: a long first arc onto the water, then one hop per skip, a ripple each.
func _fly(delta: float) -> void:
	if throw_t < 0.0:
		return
	var hop := 0.32
	var first := 0.4
	throw_t += delta
	var dist := 0.0
	var y := 0.0
	var water := ground(throw_from.x, throw_from.z) + 0.08
	if throw_t < first:
		var k := throw_t / first
		dist = 2.0 * k
		y = lerpf(throw_from.y, water, k * k)
	else:
		var tt := throw_t - first
		var i := int(tt / hop)
		if i >= throw_skips:
			_land()
			return
		var k := fmod(tt, hop) / hop
		dist = 2.0
		for j in i:
			dist += throw_hops[j]
		dist += throw_hops[i] * k
		y = water + sin(k * PI) * 0.6 * pow(0.8, i)
		if int((tt - delta) / hop) != i or (tt - delta) < 0.0:
			_ripple(on_ground(throw_from - dir * dist))
	stone.global_position = Vector3(throw_from.x, y, throw_from.z) - dir * dist


func _ripple(at: Vector3) -> void:
	var r := marker(at + Vector3(0, 0.06, 0), Color(0.85, 0.95, 1.0))
	r.scale = Vector3(0.25, 1, 0.25)
	sound(&"scoop_pop", at)
	var tw := r.create_tween()
	tw.tween_property(r, "scale", Vector3(0.9, 1, 0.9), 0.7)
	tw.tween_callback(r.queue_free)


func _land() -> void:
	var skips := throw_skips
	throw_t = -1.0
	stone.visible = false
	_ripple(stone.global_position)
	if phase != &"play":
		return
	if skips >= 3:
		good += 1
		if good <= pile.size():
			pile[good - 1].visible = false
		if good >= 2:
			_go_over()
			return
		period *= 0.85
		bobbing = true
		bob_t = 0.0
	else:
		fail()


func reset_round() -> void:
	if rally != &"":
		return
	bobbing = true
	bob_t = 0.0


func make_easier() -> void:
	band_lo = 0.52
	band_hi = 0.9
	_place_band()
	hit_window = 0.4
	fly_len = maxf(fly_len, 2.1)


func hint_point() -> Vector3:
	return catch_at if rally == &"in" or rally == &"back" else Vector3.INF


func bot(want_win: bool) -> Dictionary:
	if rally != &"":
		if rally != &"in" and rally != &"back":
			return {"to": Vector3.INF, "eyes": isle}
		var near := flat(player.global_position, catch_at) < 0.4
		var left := fly_len - rally_t
		return {"to": Vector3.INF if near else catch_at, "act": left < 0.06 if want_win else left < fly_len * 0.5, "eyes": isle}
	var go := spot
	if spot == Vector3.ZERO or flat(player.global_position, spot) > 0.5:
		return {"to": go}
	var mid := (band_lo + band_hi) * 0.5
	if want_win:
		return {"to": go, "act": bobbing and absf(v - mid) < 0.05}
	return {"to": go, "act": bobbing and v < 0.15}


# --- she skips it back ---------------------------------------------------------------------

## A look at the water, and she is on the boulder. She was beside you.
func _go_over() -> void:
	rally = &"over"
	rally_t = 0.0
	ring.visible = false
	slider.visible = false
	band.visible = false
	catch_ring = marker(spot, Color(0.75, 0.85, 1.0))
	catch_ring.visible = false
	# (Big enough to see coming.)
	stone.scale = Vector3.ONE * 2.0
	tint(stone, Color(0.75, 0.8, 0.95), 0.35)


func _on_isle() -> void:
	pony.global_position = isle + Vector3(0, 1.12, 0)
	if "velocity" in pony:
		pony.set(&"velocity", Vector3.ZERO)


func _rally(delta: float) -> void:
	rally_t += delta
	if rally != &"over" or rally_t > 0.5:
		_on_isle()
	match rally:
		&"over":
			if rally_t > 0.5 and rally_t - delta <= 0.5:
				pony_to(isle, 1.0)
				pony_face(player.global_position)
				say("Rock.")
			if rally_t > 1.6:
				_send()
		&"wait":
			if rally_t > 0.55:
				_send()
		&"in", &"back":
			var k := rally_t / fly_len
			_skim(from_at, catch_at + Vector3(0, 0.5, 0), k, 3 if rally == &"in" else 4, delta)
			var s := lerpf(3.0, 0.9, clampf(k, 0.0, 1.0))
			catch_ring.scale = Vector3(s, 1.0, s)
			if rally_t > fly_len + hit_window:
				_missed()
		&"out":
			var k := rally_t / (fly_len * 0.55)
			_skim(from_at, isle + Vector3(0, 1.6, 0), k, 2, delta)
			if k >= 1.0:
				_back_at_her()
		&"gone":
			# Over her head, over the hill. A good long wait.
			var k := clampf(rally_t / 1.1, 0.0, 1.0)
			stone.global_position = from_at.lerp(isle - dir * 22.0 + Vector3(0, 7.0, 0), k)
			stone.visible = k < 1.0
			if rally_t > 1.0 and rally_t - delta <= 1.0:
				say("It will come back.")
			if rally_t > 3.6:
				_from_behind()
		&"end":
			if rally_t > 0.9:
				win()


## A stone from `a` to `b`, skipping: `hops` bounces on the way, a ripple each.
func _skim(a: Vector3, b: Vector3, k: float, hops: int, delta: float) -> void:
	var at := a.lerp(b, k)
	var bounce := absf(cos(k * PI * (hops + 0.5) + PI * 0.5)) if k < 1.0 else 0.0
	at.y = lerpf(a.y, b.y, k) if k > 1.0 else lerpf(lerpf(a.y, ground(at.x, at.z) + 0.1, minf(k * 4.0, 1.0)), b.y, clampf(k * 4.0 - 3.0, 0.0, 1.0)) + 0.6 * bounce * (1.0 - k * 0.5)
	stone.visible = true
	stone.global_position = at
	stone.rotation.y += delta * 16.0
	var n := int(k * (hops + 0.5))
	if n > _skips and k < 1.0:
		_ripple(on_ground(at))
	_skips = n


var _skips := 0


func _send() -> void:
	rally = &"in"
	rally_t = 0.0
	swung = false
	_skips = 0
	from_at = isle + Vector3(0, 1.7, 0)
	pony_act(&"rear")
	sound(&"ui_move", isle)
	# Another ring than the last, if there is one, and no farther than you can run in the time.
	var pick: Array[Vector3] = []
	for p in places:
		if flat(p, catch_at) > 0.5 and flat(p, player.global_position) < (fly_len - 0.55) * 5.2:
			pick.append(p)
	catch_at = pick[randi() % pick.size()] if not pick.is_empty() else (catch_at if catch_at != Vector3.ZERO else spot)
	_show_ring(Color(0.75, 0.85, 1.0))


func _show_ring(c: Color) -> void:
	catch_ring.global_position = catch_at + Vector3(0, 0.05, 0)
	catch_ring.visible = true
	if catch_ring is Decal:
		(catch_ring as Decal).modulate = c


func _swing() -> void:
	swung = true
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	if absf(rally_t - fly_len) > hit_window:
		# Too soon: a fine kick at nothing.
		sound(&"ui_denied", player.global_position)
		return
	from_at = stone.global_position
	catch_ring.visible = false
	scene_cue(&"rock_plonk", 0.0, 1.0 + 0.06 * volley)
	burst(from_at, Color(1.0, 0.95, 0.7), 8, 0.08)
	_skips = 0
	if rally == &"back":
		rally = &"out"
		rally_t = 0.0
		volley = volleys + 1
		return
	volley += 1
	fly_len = maxf(fly_len * 0.9, 1.1)
	rally = &"gone" if volley >= volleys else &"out"
	rally_t = 0.0


func _back_at_her() -> void:
	if volley > volleys:
		# On her nose. She does not blink.
		stone.global_position = isle + Vector3(0, 1.12, 0) + dir * 0.5
		scene_cue(&"rock_plonk", 0.0, 0.8)
		say("Boulder approves.")
		rally = &"end"
		rally_t = 0.0
		return
	scene_cue(&"rock_plonk", -2.0, 0.85)
	rally = &"wait"
	rally_t = 0.0
	stone.global_position = isle + Vector3(0, 1.4, 0)


func _from_behind() -> void:
	rally = &"back"
	rally_t = 0.0
	swung = false
	_skips = 0
	fly_len = 1.9
	# Right where you are standing, as near as there is a place for it.
	catch_at = places[0]
	for p in places:
		if flat(p, player.global_position) < flat(catch_at, player.global_position):
			catch_at = p
	from_at = catch_at + dir * 13.0 + Vector3(0, 3.5, 0)
	scene_cue(&"fall_whistle", -4.0)
	_show_ring(Color(1.0, 0.85, 0.3))


func _missed() -> void:
	catch_ring.visible = false
	stone.visible = false
	if flat(player.global_position, catch_at) < 1.2:
		scene_cue(&"bonk", -2.0)
		if player.has_method("stumble"):
			player.call("stumble", 0.7)
	else:
		scene_cue(&"rock_plonk", -6.0)
	# (It always comes back.)
	rally = &"gone" if rally == &"back" else &"wait"
	rally_t = 1.6 if rally == &"gone" else 0.0
	fail()
