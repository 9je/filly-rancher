extends "res://char_games/char_game.gd"
## MAUD PIE: rocks. Skip a stone. A stone bobs up and down a tall post; the green band is the
## sweet spot. She stops it in the green and her stone skips four times across the pond.
## You stand in the ring, press E to stop the stone: in the green it skips 3+ times (win);
## anywhere else it plops in after one or two (soft fail, the stone starts bobbing again).

const BAR_H := 2.2
const PERIOD := 1.7

var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var spot := Vector3.ZERO
var ring: Node3D
var bar_base := Vector3.ZERO
var band: MeshInstance3D
var slider: MeshInstance3D
var stone: MeshInstance3D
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
var pile: Array[MeshInstance3D] = []
var period := PERIOD


func begin() -> void:
	timeout = 30.0
	show_seconds = 4.2
	period = by_tier(PERIOD, 1.4, 1.15)
	var half: float = by_tier(0.1, 0.08, 0.06)
	band_lo = 0.72 - half
	band_hi = 0.72 + half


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
	var o := arena(9.0)
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - o
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	# The pond: away from the player, behind her.
	var pond_c := on_ground(o - dir * 7.5)
	var pond := prop(&"box", Vector3(7.0, 0.06, 10.0), Color(0.25, 0.55, 0.85), pond_c + Vector3(0, 0.03, 0))
	pond.look_at(pond.global_position + dir, Vector3.UP)
	var shore := prop(&"box", Vector3(7.6, 0.04, 10.6), Color(0.55, 0.5, 0.42), pond_c + Vector3(0, 0.01, 0))
	shore.look_at(shore.global_position + dir, Vector3.UP)
	spot = open_spot(o + right * 2.4, 1.0, 3.0)
	# Your three stones, in a row beside the ring: one goes per good skip.
	for i in 3:
		pile.append(prop(&"sphere", Vector3(0.3, 0.18, 0.3), Color(0.55, 0.53, 0.5),
			on_ground(spot - right * 1.3 + dir * (0.45 * (i - 1))) + Vector3(0, 0.09, 0)))
	bar_base = open_spot(spot + right * 1.3, 0.5, 2.0)
	prop(&"box", Vector3(0.22, BAR_H, 0.22), Color(0.3, 0.24, 0.2), bar_base + Vector3(0, BAR_H * 0.5, 0))
	band = prop(&"box", Vector3(0.3, 1.0, 0.3), Color(0.35, 0.95, 0.4), bar_base, 1.6)
	_place_band()
	slider = prop(&"sphere", Vector3(0.42, 0.34, 0.42), Color(0.62, 0.6, 0.58), bar_base, 0.0)
	stone = prop(&"sphere", Vector3(0.26, 0.16, 0.26), Color(0.55, 0.53, 0.5), o)
	stone.visible = false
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
	_bob(delta)
	_fly(delta)


func can_act() -> bool:
	return throw_t < 0.0 and flat(player.global_position, spot) < 1.3


func act() -> void:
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
		if good >= 3:
			say("Boulder approves.")
			win()
			return
		period *= 0.85
		bobbing = true
		bob_t = 0.0
	else:
		fail()


func reset_round() -> void:
	bobbing = true
	bob_t = 0.0


func make_easier() -> void:
	band_lo = 0.52
	band_hi = 0.9
	_place_band()


func bot(want_win: bool) -> Dictionary:
	var go := spot
	if spot == Vector3.ZERO or flat(player.global_position, spot) > 0.5:
		return {"to": go}
	var mid := (band_lo + band_hi) * 0.5
	if want_win:
		return {"to": go, "act": bobbing and absf(v - mid) < 0.05}
	return {"to": go, "act": bobbing and v < 0.15}
