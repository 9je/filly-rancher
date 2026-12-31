extends "res://char_games/char_game.gd"
## LYRA HEARTSTRINGS: her lyre, laid out over the grass, five strings a gallop apart, and you are what plucks it. A string that
## glows with a note over it: run THROUGH it. A dead gray one: hop it. She and Bon Bon listen from the bench.
## 1. All five, in one go. 2. Some are dead. 3. She gets carried away, her magic flares, and there are HANDS. One runs over the
## strings on its fingertips, plays this one, leaps that one: after it, and do as it does. Then it would like a high five.
## (The other visit: Bon Bon left something at the far end. Red strings ring the alarm; hop them, get the silver case,
## bring it back, playing as you go so that nopony hears. It is not candy.)
## (Made over 2026-12-27. It was four reeds and say it after me.)
##
## THE WIKI ("Lyra Heartstrings", "Bon Bon", "Slice of Life" and its gallery; looked at 2026-12-27): she SITS LIKE A PERSON, bolt upright against the
## back of a bench with her hind legs dangling, since the seventh episode (a layout artist's joke that stayed). Mint coat, a gold
## lyre on her flank, gold magic. "Slice of Life": Bon Bon behind the magenta drapes, a silver case with a gold emblem, a grappling line out of the
## window: Special Agent Sweetie Drops. "Our whole friendship was based on a lie?!" At the wedding the two of them sit on a white
## iron bench with hearts in its back, hooves folded, not speaking; "You know those expensive imported oats you were saving?" "I cooked them up and I ate them!"
## And that ponies have no hands, which she is not over.

const LookHere := preload("res://world/look_here.gd")
const BON := &"bonbon"
const BarkScript := preload("res://ui/bark.gd")
const HandScript := preload("res://world/lyra_hand.gd")
const GAP := 2.35
const HALF := 2.7
const HIGH := 0.5
const CLEAR := 0.3
const END := 6.0
const NOTES: Array[Color] = [Color(1.0, 0.42, 0.5), Color(1.0, 0.72, 0.25), Color(0.45, 0.95, 0.5), Color(0.35, 0.75, 1.0), Color(0.8, 0.5, 1.0)]
const DEAD := Color(0.3, 0.3, 0.36)
const ALARM := Color(1.0, 0.12, 0.1)
const REST := Color(0.95, 0.88, 0.6)
const LIGHT := Color(1.0, 0.86, 0.35)

const PROPS: Array = [&"ly_bench", &"ly_case", &"ly_horn", &"ly_oats", &"ly_peg", &"ly_string", &"note"]
var _built := false
var _step := 0
var _wait := 0.0
var _corner := 0.0
var _undone := false
var _lost := 0.0
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
## {"z", "l", "r", "s1", "s2", "x", "amp", "ph", "k": &"lit" | &"dead" | &"alarm" | &"rest", "note", "cool", "until"}
var strings: Array[Dictionary] = []
var bench: Node3D
var bon: StageActor
var case_: Node3D
var hands: Array[Node3D] = []
var fill: Node3D
## play (a phrase is out), gap, follow, five, there, back, end
var st: StringName = &"gap"
var st_t := 0.0
var stage := 0
var phrase := 0
var phrases: Array = []
var _said := 0
var _shown := 0
var _was_z := INF
var _wrong := 0
var _right := 0
var _pass := 0
var _need := 2
var _way := -1.0
var _hand_z := 0.0
var _hand_run := false
var _hand_did := 0
var _plan: Array = []
var _runner_z := INF
var _kept: Array[AudioStream] = []
## &"hands" or &"secret": never the same visit twice running.
static var _last_turn := -1
var turn_kind: StringName = &"hands"


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.8
	shot_fades = false
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"hands", &"secret"][_last_turn] if not is_gone(BON) else &"hands"
	# (1 glows, 0 is dead.)
	phrases = by_tier([[1, 1, 1, 1, 1], [1, 1, 0, 1, 1], [1, 0, 1, 1, 0]], [[1, 1, 1, 1, 1], [1, 0, 1, 1, 0], [1, 0, 1, 0, 1]],
		[[1, 1, 1, 1, 1], [1, 0, 1, 0, 1], [0, 1, 0, 1, 1]])
	_need = by_tier(1, 2, 2)
	StageActor.may_stand(BON)


func arena_size() -> float:
	return 7.0


func stands_back() -> float:
	return 5.4


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		if _step == 2 and not is_gone(BON) and not StageActor.may_stand(BON) and _wait < 3.0:
			# (She is being read.)
			_wait += delta
			super(delta, INF)
			return
		if _step == 1 and not _find_lane():
			super(delta, INF)
			return
		_step += 1
		if _step == 2:
			_lane_found()
		match _step:
			1:
				_lay()
			2:
				_bench()
			3:
				_bons()
			4, 5, 6, 7, 8:
				_string(_step - 4)
			9:
				_horns()
			10:
				for s: float in [-1.0, 1.0]:
					var h := HandScript.new() as Node3D
					add_child(h)
					h.call("build", s)
					hands.append(h)
			_:
				_kept.append(SceneSound.stream(StringName("ly_%d" % (_step - 11))))
				_built = _step >= 17
		if _step < 11:
			super(delta, INF)
			return
	_always(delta)
	if phase == &"show" and not _show_live and not _seated:
		# (Behind a rock, and not getting anywhere: she is a unicorn.)
		_lost += delta
		if _lost > 4.5 and flat(pony.global_position, _at(4.0, -0.9)) > 2.0:
			_lost = -INF
			puff(pony.global_position + Vector3(0, 0.8, 0), 1.4, Color(1.0, 0.92, 0.6, 0.8))
			pony.global_position = _at(4.0, -0.9)
			puff(pony.global_position + Vector3(0, 0.8, 0), 1.4, Color(1.0, 0.92, 0.6, 0.8))
			scene_cue(&"pop_up", -4.0)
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
	_first = dir
	_least = INF
	_middle = home


var _first := Vector3.ZERO
var _least := INF
var _middle := Vector3.ZERO
var _try := 0


## It is long, and not wide: whichever way there is no tree in it, a little to one side if need be. One way a frame.
func _find_lane() -> bool:
	var d := _first.rotated(Vector3.UP, PI / 6.0 * ((_try + 1) / 2) * (1.0 if _try % 2 == 0 else -1.0))
	_try += 1
	var s := Vector3(-d.z, 0, d.x)
	for x: float in [0.0, 1.8, -1.8, 3.4, -3.4]:
		var m := _middle + s * x
		var n := _in_the_way(m, d, END - 0.3, END - 0.3, _least - absf(x) * 0.02) + absf(x) * 0.02
		if n < _least and (x == 0.0 or open_line(pony.global_position, m)):
			_least = n
			home = on_ground(m)
			dir = d
	return _least < 0.9 or _try >= 6


func _lane_found() -> void:
	_arena_c = home
	right = Vector3(-dir.z, 0, dir.x)
	# (The bench on the side with more room.)
	if not is_open(_at(4.7, -0.4), 1.2) and is_open(_at(-4.7, -0.4), 1.2):
		right = -right


## z along the way you run, x across it (the bench stands at +x).
func _at(x: float, z: float) -> Vector3:
	return on_ground(home + right * x + dir * z)


func _z(p: Vector3) -> float:
	return (p - home).dot(dir)


func _x(p: Vector3) -> float:
	return (p - home).dot(right)


func _bench() -> void:
	bench = solid(model(&"ly_bench", _at(4.7, -0.4), 1.25, -right), 0.9)
	pony_to(_at(4.0, -0.9), 7.0)


func _seat_at(who: float) -> Vector3:
	return bench.global_transform * Vector3(0.42 * who, 0.52, -0.02)


## On it as a person sits: rump on the seat, back against its back, hind legs over the edge.
func _sit(who: Node3D, s: float) -> void:
	who.global_position = _seat_at(s)
	if who is StageActor:
		who.clip(&"sit")
		who.set_yaw(rad_to_deg(atan2(right.x, right.z)))
		who.body.rotation.x = 0.42
	else:
		who.set(&"scene_pose", &"sit")
		who.set(&"velocity", Vector3.ZERO)
		var v := who.get(&"visuals") as Node3D
		if v != null:
			v.global_rotation = Vector3(0.42, atan2(right.x, right.z), 0.0)


var _seated := false
var _bon_seated := false


func _bons() -> void:
	if is_gone(BON) or not StageActor.may_stand(BON):
		return
	bon = StageActor.spawn(self, BON, _at(3.6, 0.6), rad_to_deg(atan2(right.x, right.z)))
	if StageActor.out_there(get_tree(), BON):
		bon.twin = true
	else:
		bon.only_one()
	bon.express(&"happy", 0.0)


func _string(i: int) -> void:
	var z := (2 - i) * GAP
	var s := {"z": z, "x": 0.0, "amp": 0.0, "ph": 0.0, "k": &"rest", "cool": 0.0, "until": INF, "i": i}
	for side: float in [-1.0, 1.0]:
		var p := model(&"ly_peg", _at(HALF * side, z), 1.0)
		s["l" if side < 0.0 else "r"] = p.global_position + Vector3(0, HIGH, 0)
	s["s1"] = model(&"ly_string", s.l)
	s["s2"] = model(&"ly_string", s.r)
	var n := model(&"note", _at(0, z) + Vector3(0, 1.25, 0), 0.62, dir)
	n.visible = false
	s["note"] = n
	strings.append(s)
	_set_string(s, &"rest")
	_draw_string(s)


func _horns() -> void:
	for s: float in [-1.0, 1.0]:
		var h := model(&"ly_horn", _at(-HALF - 0.7, 5.6 * s), 1.15)
		h.global_basis = Basis(right, Vector3.UP, right.cross(Vector3.UP)).scaled(Vector3.ONE * 1.15)
		solid(h, 0.35)
	fill = ground_cue(_at(0, -END), LIGHT, 0.9)
	fill.visible = false


func _set_string(s: Dictionary, k: StringName) -> void:
	s.k = k
	var c: Color = {&"lit": NOTES[s.i], &"dead": DEAD, &"alarm": ALARM, &"rest": REST.lerp(NOTES[s.i], 0.45)}[k]
	var glow: float = {&"lit": 1.3, &"dead": 0.0, &"alarm": 1.2, &"rest": 0.12}[k]
	for q: String in ["s1", "s2"]:
		tint(s[q], c, glow)
	var n: Node3D = s.note
	_draw_string(s)
	n.visible = k == &"lit"
	if n.visible:
		tint(n, c, 0.5)


## From peg to peg by way of the place it was plucked at.
func _draw_string(s: Dictionary) -> void:
	var l: Vector3 = s.l
	var r: Vector3 = s.r
	var f := clampf((float(s.x) + HALF) / (2.0 * HALF), 0.08, 0.92)
	# (One that is out of the tune hangs slack.)
	var mid := l.lerp(r, f) - Vector3(0, HIGH - 0.1 if s.k == &"rest" else 0.0, 0) + (dir * 0.8 + Vector3.UP * 0.6) * float(s.amp) * cos(float(s.ph))
	var thick := 2.3 if s.k == &"alarm" else (1.6 if s.k == &"lit" else 1.1)
	for q: Array in [["s1", l], ["s2", r]]:
		var n: Node3D = s[q[0]]
		var to: Vector3 = mid - (q[1] as Vector3)
		n.global_transform = Transform3D(Basis.looking_at(-to.normalized(), Vector3.UP) * Basis.from_scale(Vector3(thick, thick, to.length())), q[1])


func _pluck(s: Dictionary, x: float, hard := 0.42, db := 0.0) -> void:
	s.x = clampf(x, -HALF, HALF)
	s.amp = hard
	s.ph = 0.0
	if s.k == &"dead":
		scene_cue(&"ly_thunk", db)
	elif s.k == &"alarm":
		scene_cue(&"ly_alarm", db)
	else:
		scene_cue(StringName("ly_%d" % (4 - int(s.i))), db)


# --- all the time ------------------------------------------------------------------------

func _always(delta: float) -> void:
	if _seated and pony != null:
		_sit(pony, -1.0)
	if _bon_seated and bon != null:
		_sit(bon, 1.0)
	for s in strings:
		s.cool = maxf(s.cool - delta, 0.0)
		if float(s.amp) > 0.004:
			s.ph += delta * 46.0
			s.amp *= exp(-3.4 * delta)
			_draw_string(s)
			if float(s.amp) <= 0.004:
				s.amp = 0.0
				_draw_string(s)
		if s.k == &"alarm":
			var n: float = 0.02 * absf(sin(t * 9.0))
			s.amp = maxf(s.amp, n)
		var note: Node3D = s.note
		if note.visible:
			note.global_position = _at(-1.7, s.z) + Vector3(0, 1.35 + 0.1 * sin(t * 4.0 + s.z), 0)


# --- her show ----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return _at(1.4, 0.0) + Vector3(0, 0.6, 0)


## She sits. Bon Bon gallops down the strings: through the lit ones, and over the gray one.
func demo(delta: float, s: float) -> void:
	if not _built:
		return
	match _shown:
		0:
			_shown = 1
			_seated = true
			show_mood(&"grin", 6.0)
			for i in 5:
				_set_string(strings[i], &"dead" if i == 2 else &"lit")
				_pluck(strings[i], 0.0, 0.2, -10.0)
			if bon != null:
				bon.global_position = _at(0.3, END)
				bon.set_yaw(rad_to_deg(atan2(dir.x, dir.z)))
				bon.clip(&"idle")
			magic(4.0, [])
		1:
			if s > 0.9:
				_shown = 2
				_runner_z = END
				if bon != null:
					bon.clip(&"gallop")
		2:
			var was := _runner_z
			_runner_z -= delta * 6.0
			var up := 1.0 - pow((_runner_z - strings[2].z) / 1.7, 2.0)
			if bon != null:
				bon.global_position = _at(0.3, _runner_z) + Vector3(0, maxf(0.0, up), 0)
			for q in strings:
				if was > q.z and _runner_z <= q.z:
					if q.k == &"lit":
						_pluck(q, 0.3)
						burst(_at(0.3, q.z) + Vector3(0, 0.6, 0), NOTES[q.i], 6, 0.02)
						_set_string(q, &"rest")
					else:
						scene_cue(&"pinkie_boing", -10.0, 1.3)
			if _runner_z < -END:
				_shown = 3
				if bon != null:
					bon.clip(&"idle")
					bon.express(&"grin")
		3:
			if s > 3.6:
				_shown = 4
				say("Now YOU play it!")
				pony.call("show_face", &"grin", 2.0)


## Which one first: a light on the grass before it, gone with the first note.
var _first_cue: Node3D


func start_play() -> void:
	_seated = true
	if bon != null:
		bon.stop()
		_bon_seated = true
		puff(_seat_at(1.0) + Vector3(0, 0.6, 0), 1.2, Color(1.0, 0.9, 0.75, 0.7))
	# (Not from between the two of them, through the bench: from one end of it, all five before you. 2026-12-31)
	var near := absf(_z(player.global_position)) < END - 1.5
	if near:
		var end := -1.0 if _z(player.global_position) < 0.0 else 1.0
		LookHere.stand(self, _at(0.0, END * end), home)
	_way = -1.0 if _z(LookHere.stands(self, player)) > 0.0 else 1.0
	_deal()
	var z: float = strings[0 if _way < 0.0 else 4].z
	for s in strings:
		if absf(float(s.z) - _z(LookHere.stands(self, player))) < absf(z - _z(LookHere.stands(self, player))):
			z = s.z
	_first_cue = marker(_at(0.0, z))
	LookHere.at(self, _at(0.0, z))


# --- the round ---------------------------------------------------------------------------

func _to(s: StringName) -> void:
	st = s
	st_t = 0.0
	_said = 0


func _deal() -> void:
	_undone = false
	var p: Array = phrases[phrase]
	# (Read from where you stand.)
	_way = -1.0 if _z(LookHere.stands(self, player)) > 0.0 else 1.0
	for i in 5:
		var s := strings[i if _way < 0.0 else 4 - i]
		_set_string(s, &"lit" if p[i] == 1 else &"dead")
		_pluck(s, 0.0, 0.12, -14.0)
	_to(&"play")


func _side() -> float:
	return 1.0 if _z(player.global_position) > 0.0 else -1.0


func _count(k: StringName) -> int:
	var n := 0
	for s in strings:
		if s.k == k:
			n += 1
	return n


## You and the strings: which of them did you run into this very moment?
func _cross(delta: float) -> void:
	var z := _z(player.global_position)
	var x := _x(player.global_position)
	var was := _was_z
	_was_z = z
	if was == INF or absf(x) > HALF + 0.2 or absf(z - was) > 1.5:
		return
	var low := up_by() < CLEAR
	var bad: Dictionary = {}
	for s in strings:
		if s.cool > 0.0:
			continue
		if s.k == &"dead" or s.k == &"alarm":
			if absf(z - s.z) < 0.22:
				bad = s
		elif low and (was - s.z) * (z - s.z) <= 0.0 and was != z:
			_through(s, x)
	if caught_by(not bad.is_empty() and low, delta):
		if bad.is_empty():
			for s in strings:
				if absf(z - s.z) < 1.2 and (s.k == &"dead" or s.k == &"alarm"):
					bad = s
		if not bad.is_empty():
			_tripped(bad, x)


func _through(s: Dictionary, x: float) -> void:
	s.cool = 0.45
	var lit: bool = s.k == &"lit"
	_pluck(s, x, 0.5 if lit else 0.25, 0.0 if lit else -9.0)
	if not lit:
		return
	burst(player.global_position + Vector3(0, 0.7, 0), NOTES[s.i], 7, 0.05)
	_rise(s)
	_set_string(s, &"rest")
	_right += 1


func _rise(s: Dictionary) -> void:
	var n := model(&"note", (s.note as Node3D).global_position, 0.62, dir)
	tint(n, NOTES[s.i], 0.6)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position", bench.global_position + Vector3(0, 3.0, 0), 0.8).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.6)
	tw.chain().tween_callback(n.queue_free)


func _tripped(s: Dictionary, x: float) -> void:
	s.cool = 1.0
	_pluck(s, x, 0.6)
	_wrong += 1
	burst(player.global_position + Vector3(0, 0.5, 0), ALARM if s.k == &"alarm" else Color(0.6, 0.6, 0.7), 6, 0.16)
	if bon != null:
		bon.express(&"wince")
	fail()


## (A dead string takes a good one with it; you play that one over. Once a tune: to and fro over the same two is no fun.)
func reset_round() -> void:
	if st != &"play" or eased or _undone:
		return
	_undone = true
	var p: Array = phrases[phrase]
	for i in 5:
		var s := strings[i if _way < 0.0 else 4 - i]
		if p[i] == 1 and s.k == &"rest":
			_set_string(s, &"lit")
			return


func step(delta: float, _dist: float) -> void:
	st_t += delta
	if not riding:
		_cross(delta)
	if is_instance_valid(_first_cue) and (st != &"play" or _count(&"lit") < 5):
		_first_cue.queue_free()
	match st:
		&"play":
			if _count(&"lit") == 0:
				_played()
		&"gap":
			# (Never under your hooves: from one end of it or the other, and then the next.)
			var off := absf(_z(player.global_position)) > END - 1.2
			fill.visible = not off and st_t > 0.4
			fill.global_position = _at(0.0, _side() * END)
			if st_t > (0.6 if stage < 2 else 1.3) and (off or st_t > 6.0):
				fill.visible = false
				if stage < 2:
					_deal()
				elif turn_kind == &"hands":
					_come_hands()
				else:
					_come_case()
		&"follow":
			_follow(delta)
		&"five":
			_five(delta)
		&"there":
			_there()
		&"back":
			_back()
		&"end":
			if turn_kind == &"hands":
				_what_hands()
			else:
				_no_candy()


func _played() -> void:
	# The whole chord of it.
	for s in strings:
		_pluck(s, 0.0, 0.22, -8.0 - 2.0 * s.i)
	sound(&"sparkle", player.global_position)
	pony.call("show_face", &"grin", 1.6)
	if bon != null:
		bon.express([&"happy", &"grin", &"oh", &"happy"][phrase % 4])
	phrase += 1
	stage = 1 if phrase < phrases.size() else 2
	if phrase == 1:
		say("Ooh! Do that AGAIN!")
	if stage == 2:
		for s in strings:
			_set_string(s, &"rest")
	_to(&"gap")


# --- hands -------------------------------------------------------------------------------

func _come_hands() -> void:
	_to(&"follow")
	_pass = 0
	magic(3.0, [bench], true)
	scene_cue(&"ly_hands", 0.0)
	jolt(0.12)
	pony.call("show_face", &"gasp", 1.8)
	for i in 2:
		var h := hands[i]
		h.visible = true
		h.global_position = _seat_at(-1.0) + Vector3(0, 1.6, 0) + dir * (0.7 if i == 0 else -0.7)
		h.call("pose", &"spread")
		h.call("turn_to", -right, Vector3.UP, 1.0)
		h.scale = Vector3.ONE * 0.05
		h.create_tween().tween_property(h, "scale", Vector3.ONE * 1.25, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst(_seat_at(-1.0) + Vector3(0, 1.8, 0), LIGHT, 16, 0.1)
	if bon != null:
		bon.express(&"oh")
	say("HANDS! I've got HANDS!")
	_hand_run = false
	_hand_did = 0


func _hand_start() -> void:
	_way = -1.0 if _z(player.global_position) > 0.0 else 1.0
	_hand_z = -_way * 5.6
	_hand_run = false
	_hand_did = 0
	_right = 0
	_wrong = 0
	_plan = [[1, 0, 1, 1, 1], [1, 1, 0, 1, 0], [0, 1, 0, 1, 1]][_pass % 3]


## On its fingertips, ahead of you: what it touches glows, what it leaps goes dead, and neither for long.
func _follow(delta: float) -> void:
	var h := hands[0]
	hands[1].call("float_by", _seat_at(-1.0) + Vector3(0, 1.75, 0) - dir * 0.75, -right, t, delta)
	if st_t < 1.5:
		h.call("float_by", _seat_at(-1.0) + Vector3(0, 1.75, 0) + dir * 0.75, -right, t, delta)
		return
	if _said == 0:
		_said = 1
		_hand_start()
	var near := absf(_z(player.global_position) - _hand_z)
	if not _hand_run:
		# Drumming its fingers till you come.
		h.call("stand_on", _at(0.0, _hand_z), dir * _way, 0.0, t, delta)
		fill.visible = true
		fill.global_position = _at(0.0, _hand_z - _way * 1.1)
		if near < 2.7 and absf(_x(player.global_position)) < HALF and st_t > 2.1 or st_t > 14.0:
			_hand_run = true
			fill.visible = false
			scene_cue(&"ly_snap", 0.0)
		return
	var was := _hand_z
	_hand_z += _way * delta * (4.3 if eased else by_tier(4.5, 4.8, 5.1))
	var up := 0.0
	for i in 5:
		var s := strings[i if _way < 0.0 else 4 - i]
		if _plan[i] == 0:
			up = maxf(up, 1.0 - pow((_hand_z - s.z) / 1.25, 2.0))
		if (was - s.z) * (_hand_z - s.z) <= 0.0:
			_hand_did += 1
			_set_string(s, &"lit" if _plan[i] == 1 else &"dead")
			s.until = t + (2.6 if eased else by_tier(2.1, 1.9, 1.7))
			if _plan[i] == 1:
				_pluck(s, 0.0, 0.35, -4.0)
				glint(h.global_position, LIGHT)
	h.call("stand_on", _at(0.0, clampf(_hand_z, -6.1, 6.1)) + Vector3(0, maxf(up, 0.0) * 0.95, 0), dir * _way, 1.0 if absf(_hand_z) < 6.0 else 0.0, t, delta)
	var over := _hand_did >= 5
	for s in strings:
		if s.k != &"rest" and t > s.until:
			_set_string(s, &"rest")
		if s.k != &"rest":
			over = false
	if not over or absf(_hand_z) < 5.7:
		return
	var want: int = _plan.count(1)
	if _right >= want - (2 if tier == 0 or eased else 1) and _wrong <= (2 if eased else 1):
		_pass += 1
		scene_cue(&"ly_snap", 0.0)
		h.call("pose", &"thumb")
		burst(h.global_position + Vector3(0, 0.8, 0), LIGHT, 10, 0.04)
		if _pass >= _need:
			_ask_five()
			return
	else:
		# No, no, no.
		h.call("pose", &"wag")
		if _wrong == 0:
			fail()
	_hand_start()
	st_t = 1.5


func _ask_five() -> void:
	_to(&"five")
	for s in strings:
		_set_string(s, &"rest")
	hands[0].call("pose", &"spread")
	say("Up high!")


func _five_at() -> Vector3:
	return _at(0.0, 0.6 * _way)


## Up it stands, as tall as you, its palm to you. There is only one thing to do.
func _five(delta: float) -> void:
	var h := hands[0]
	var at := _five_at()
	var to := ((player.global_position - at) * Vector3(1, 0, 1)).normalized()
	h.call("stand_up", at + Vector3(0, 0.75 + 0.05 * sin(t * 6.0), 0), to, 1.7, delta)
	hands[1].call("float_by", _seat_at(-1.0) + Vector3(0, 1.75, 0) - dir * 0.75, -right, t, delta)
	fill.visible = true
	fill.global_position = at + to * 1.0
	if st_t < 0.7:
		return
	var near := flat(player.global_position, at)
	if near < 1.25 and (up_by() > 0.3 or st_t > 7.0):
		fill.visible = false
		scene_cue(&"ly_five", 1.0)
		jolt(0.4)
		var hit := at + Vector3(0, 1.6, 0) + to * 0.4
		var star := glow_sprite(&"star", hit, 3.4, Color(1.0, 0.95, 0.7))
		var tw := star.create_tween()
		tw.tween_property(star, "scale", Vector3.ZERO, 0.35)
		tw.tween_callback(star.queue_free)
		burst(hit, LIGHT, 18, 0.2)
		for s in strings:
			_pluck(s, 0.0, 0.6, -3.0)
		h.call("smack", -to)
		if bon != null:
			bon.express(&"gasp")
		_to(&"end")


## Bon Bon has seen them.
func _what_hands() -> void:
	var d := get_physics_process_delta_time()
	if st_t > 0.7:
		# Behind her back, both of them. They will not keep still.
		for i in 2:
			var h := hands[i]
			var s := 1.0 if i == 0 else -1.0
			h.call("float_by", _seat_at(-1.0) + right * 0.75 + dir * 0.45 * s + Vector3(0, 0.95 + (0.55 if st_t > 2.7 else 0.0), 0), -right, t * (2.0 if st_t > 2.7 else 1.0), d)
	if _said == 0 and st_t > 0.75:
		_said = 1
		# (One line at a time: they sit side by side, and the words lay over each other.)
		BarkScript.hush(pony)
		if bon != null:
			BarkScript.game_line(bon, "Lyra. What are THOSE?")
	if _said == 1 and st_t > 2.0:
		_said = 2
		pony.call("show_face", &"coy", 2.6)
		if bon != null:
			BarkScript.hush(bon)
		say("What are what?" if bon != null else "You saw nothing.")
	if _said == 2 and st_t > 2.9:
		_said = 3
		scene_cue(&"ly_snap", 0.0, 1.2)
	if st_t > 3.7:
		_leave_bench()
		win()


## She gets down before she comes to you.
func _leave_bench() -> void:
	_seated = false
	pony.set(&"scene_pose", &"")
	pony.global_position = _at(3.3, -0.9)
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.rotation.x = 0.0


# --- the case ----------------------------------------------------------------------------

func _come_case() -> void:
	_way = -1.0 if _z(player.global_position) > 0.0 else 1.0
	case_ = model(&"ly_case", _at(0.0, _way * END), 1.0, -dir * _way)
	burst(case_.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.9, 1.0), 12, 0.06)
	scene_cue(&"pop_up", -4.0)
	fill.visible = true
	fill.global_position = case_.global_position
	_alarms([1, 2, 1, 2, 1])
	_wrong = 0
	if bon != null:
		bon.express(&"oh")
		BarkScript.game_line(bon, "My CANDY! Quietly!")
	_to(&"there")


## 1 red, 2 asleep, 0 one to play.
func _alarms(p: Array) -> void:
	for i in 5:
		_set_string(strings[i if _way < 0.0 else 4 - i], [&"lit", &"alarm", &"rest"][p[i]])


func _there() -> void:
	if flat(player.global_position, case_.global_position) > 1.25:
		return
	sound(&"forage_pick", case_.global_position)
	_way = -_way
	_alarms([1, 0, 1, 0, 1])
	_wrong = 0
	fill.global_position = _at(1.2, _way * END)
	say("I'll cover for you! La la la!")
	pony_act(&"nod")
	_to(&"back")


func _back() -> void:
	# On your back, it goes with you.
	var v := player.get(&"visuals") as Node3D
	var f := way_of(player)
	case_.global_transform = Transform3D(Basis.looking_at(-f.cross(Vector3.UP), Vector3.UP), player.global_position + Vector3(0, BACK, 0) - f * 0.1)
	if v == null and not is_instance_valid(case_):
		return
	if _z(player.global_position) * _way < 5.1:
		return
	if _count(&"lit") > 0:
		# (Somepony will hear: the ones you left out are still to play.)
		if _said == 0:
			_said = 1
			say("You missed a bit!")
		return
	fill.visible = false
	for s in strings:
		_set_string(s, &"rest")
	_to(&"end")


func _no_candy() -> void:
	if _said == 0:
		_said = 1
		# (On the bench, between the two of them.)
		case_.global_basis = Basis.looking_at(right, Vector3.UP).scaled(Vector3.ONE * 0.72)
		case_.create_tween().tween_property(case_, "global_position", bench.global_transform * Vector3(0.0, 0.56, 0.12), 0.35)
		pony_face(player.global_position)
	if _said == 1 and st_t > 0.6:
		_said = 2
		var lid := case_.find_child("Lid*", true, false) as Node3D
		if lid != null:
			lid.create_tween().tween_property(lid, "rotation:x", 1.9, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		scene_cue(&"ly_snap", 0.0, 0.8)
		sound(&"gate_latch", case_.global_position)
	if _said == 2 and st_t > 1.2:
		_said = 3
		BarkScript.game_line(bon if bon != null else pony, "I'm a secret agent.")
		if bon != null:
			bon.express(&"worried")
		pony.call("show_face", &"gasp", 1.6)
	if _said == 3 and st_t > 3.0:
		_said = 4
		var tin := model(&"ly_oats", bench.global_transform * Vector3(-0.86, 0.56, 0.16), 0.8, -right)
		burst(tin.global_position + Vector3(0, 0.3, 0), LIGHT, 6, 0.0)
		pony.call("show_face", &"coy", 2.5)
		if bon != null:
			BarkScript.hush(bon)
		say("I ate your fancy oats.")
	if _said == 4 and st_t > 4.1:
		_said = 5
		scene_cue(&"ly_thunk", 0.0, 0.7)
		if bon != null:
			bon.express(&"gasp")
	if st_t > 4.7:
		_leave_bench()
		win()


## The two of them, for the last of it.
func play_shot() -> Array:
	if st == &"end" and st_t > 0.55:
		var look := bench.global_position + Vector3(0, 1.95, 0)
		return [on_ground(bench.global_position - right * 5.3 + dir * 0.9) + Vector3(0, 1.8, 0), look]
	if st == &"follow" and st_t < 1.35:
		var look2 := bench.global_position + Vector3(0, 1.75, 0)
		return [on_ground(bench.global_position - right * 5.2 - dir * 0.8) + Vector3(0, 1.9, 0), look2]
	return LookHere.opening(self, home) if st == &"play" and phrase == 0 else []


func outro_step(delta: float) -> void:
	t += delta
	for i in hands.size():
		if is_instance_valid(hands[i]) and hands[i].visible:
			hands[i].call("float_by", _seat_at(-1.0) + dir * (0.6 if i == 0 else -0.6) + Vector3(0, 1.7, 0), -right, t * 2.0, delta)
	super(delta)


func _exit_tree() -> void:
	super()
	if is_instance_valid(pony):
		pony.set(&"scene_pose", &"")
		var v := pony.get(&"visuals") as Node3D
		if v != null:
			v.rotation.x = 0.0


# --- the bot -----------------------------------------------------------------------------

func count() -> String:
	if st != &"play" or phase != &"play" or phrase >= phrases.size():
		return ""
	var all := (phrases[phrase] as Array).count(1)
	return "%d/%d" % [clampi(all - _count(&"lit"), 0, all), all]


func task() -> String:
	match st:
		&"gap":
			return "Run to the glowing ring" if fill != null and fill.visible else _strings_task()
		&"follow":
			return "Do what the big hand does"
		&"five":
			return "Jump and slap the hand"
		&"there":
			return "Jump red strings, get the case"
		&"back", &"end":
			return "Carry it back over the strings" if turn_kind == &"secret" else "Watch her"
	return _strings_task()


func _strings_task() -> String:
	return "Run through all five strings" if phrase == 0 and phase == &"play" else "Run glowing ones, jump gray ones"


func bot(want_win: bool) -> Dictionary:
	if not _built or strings.size() < 5:
		return {}
	var z := _z(player.global_position)
	var goal := INF
	match st:
		&"play", &"back":
			var best := INF
			for s in strings:
				if s.k == &"lit" and absf(z - s.z) < absf(best):
					best = z - s.z
			if best != INF:
				goal = (z - best) - signf(best) * 1.4
				# (All of one side in one run.)
				for s in strings:
					if s.k == &"lit" and signf(z - s.z) == signf(best):
						goal = minf(goal, s.z - 1.4) if best > 0.0 else maxf(goal, s.z + 1.4)
			elif st == &"back":
				goal = _way * 5.8
		&"there":
			goal = _way * END
		&"gap":
			goal = _side() * END
		&"follow":
			if st_t < 1.5:
				return {"still": true, "to": Vector3.INF, "watch": true}
			goal = _hand_z - _way * (1.2 if not _hand_run else 2.0)
			if _hand_run and absf(_hand_z) > 4.6:
				goal = _way * 5.7
		&"five":
			var at := _five_at()
			return {"to": at, "jump": want_win and st_t > 0.7 and flat(player.global_position, at) < 2.0, "eyes": at + Vector3(0, 1.2, 0)}
	if goal == INF:
		return {"still": true, "to": Vector3.INF, "watch": st == &"end"}
	var jump := false
	var way := signf(goal - z)
	if want_win and up_by() < 0.1:
		for s in strings:
			var d: float = (s.z - z) * way
			var bad: bool = s.k == &"dead" or s.k == &"alarm"
			if st == &"follow" and _hand_run:
				bad = _plan[int(s.i) if _way < 0.0 else 4 - int(s.i)] == 0
			if bad and d > 0.3 and d < 1.9 and player_speed() > 2.0:
				jump = true
	return {"to": _at(clampf(_x(player.global_position), -0.8, 0.8), goal), "jump": jump, "eyes": _at(0.0, z + way * 4.0) + Vector3(0, 0.6, 0)}
