extends GutTest
## THE HANDCAR (world/apple_chase.gd). Owner 2026-12-24: "Space bar part of railcart game plays weird".

const Chase := preload("res://world/apple_chase.gd")
const DT := 1.0 / 60.0


## Ten seconds of a key pressed `rate` times a second (0: held down). {late: longest wait from press to stroke, u: how fast at the end}
func _pump(rate: float) -> Dictionary:
	var up := 1.0
	var falling := false
	var wants := false
	var since := -1.0
	var late := 0.0
	var u := 0.35
	var next := 0.0
	var t := 0.0
	while t < 10.0:
		t += DT
		if falling:
			up = maxf(0.0, up - DT / Chase.BEAM_DOWN)
			falling = up > 0.0
		else:
			up = minf(1.0, up + DT / Chase.BEAM_BACK)
		if rate > 0.0 and t >= next:
			next += 1.0 / rate
			wants = true
			if since < 0.0:
				since = t
		if not falling and Chase.strokes(up, wants, rate == 0.0):
			u = minf(1.0, u + Chase.worth(up, wants))
			if since >= 0.0:
				late = maxf(late, t - since)
			since = -1.0
			wants = false
			falling = true
		u = maxf(0.0, u - 0.20 * DT)
	return {"late": late, "u": u}


func test_every_press_is_answered_at_once() -> void:
	for rate: float in [1.5, 2.5, 4.0, 6.0, 9.0]:
		assert_lt(float(_pump(rate).late), 0.23, "%.1f presses a second" % rate)


func test_however_you_pump_you_catch_it() -> void:
	for rate: float in [0.0, 1.8, 2.5, 4.0, 6.0, 9.0]:
		assert_gt(float(_pump(rate).u), 0.7, "%.1f presses a second" % rate)


func test_from_rail_to_rail_at_a_pace_you_can_see() -> void:
	for to: int in [0, 1]:
		var was: float = Chase.across(0.0, to)
		assert_almost_eq(was, Chase.SECOND_Z if to == 0 else 0.0, 0.001)
		var hop := 0.0
		while hop < 1.0:
			hop = minf(1.0, hop + DT / Chase.HOP_SECS)
			var now: float = Chase.across(hop, to)
			assert_lt(absf(now - was), 0.32, "in one frame")
			was = now
		assert_almost_eq(was, 0.0 if to == 0 else Chase.SECOND_Z, 0.001)
