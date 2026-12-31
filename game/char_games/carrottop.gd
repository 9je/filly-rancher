extends "res://char_games/char_game.gd"
## CARROT TOP (Golden Harvest): pulling carrots.
##   1. THE ROW: E grabs a carrot top and starts the tug: the carrot creeps up out of the soil, then
##      flashes GOLDEN for a moment; E again right then and it pops out whole into her basket. Too
##      soon and the leaves tear off; too late and it slips back down (soft misses).
##   2. THE BIG ONE: the ground heaves and a carrot the size of a cow shoulders up out of it. E takes
##      the vine. Something has hold of the other end: bunnies. While their heads are down, back away
##      and it comes; when they pop up all round it and glare, they are pulling, and the vine is as
##      tight as it goes: stand still, or it snaps and you sit down.
##      It comes out with the bunnies still on it. They leave with the basket.
##      Or, the next time (turn_kind, never the same one twice running), DOWN THEY GO: the bunnies have dug along under the row.
##      A carrot shivers, and sinks. Get there and hold on to it (E), and up it comes with whoever was on the other end. One
##      that goes under is gone. Then the ground takes the whole basket, and what comes up with that is all of them.
## THE WIKI ("Golden Harvest", looked at 2026-12-30): carrot orange mane, three carrots with their greens for a mark; in "Applebuck
## Season" she runs from the bunny stampede, and takes her mat in first; her toy's card says she loves sharing treats.
## SHOW: she tugs the first one, waits for the gold flash, pop, into the basket.
## (2026-12-22: it was the row and no more. 2026-12-30: and the same four bunnies on the same vine every time.)

const LookHere := preload("res://world/look_here.gd")
const Critters := preload("res://encounters/critters.gd")
const NEED := 2
const ORANGE := Color(1.0, 0.5, 0.1)
const GOLD := Color(1.0, 0.85, 0.2)
const LEAF := Color(0.38, 0.72, 0.26)

var spots: Array[Vector3] = []
var carrots: Array[Node3D] = []
var pulled: Array[bool] = []
var basket := Vector3.ZERO
var toward := Vector3.BACK
var ring: Node3D
var cur := -1
var pull_t := 0.0
var sweet_from := 1.1
var sweet_len := 0.55
## The press that took hold of it, twice: not yet a pull. (2026-12-25: a quick second E tore the leaves off.)
const HOLD := 0.45
var closing: Decal
var got := 0
var cool := 0.0
var _shown := 0


## The big one: "" not yet, rise, free (take the vine), tug, out.
var big: StringName = &""
var big_t := 0.0
var big_at := Vector3.ZERO
var big_way := Vector3.ZERO
var giant: Node3D
var vine: Node3D
var bunnies: Array[Node3D] = []
var basket_node: Node3D
var out := 0.0
## Their turn: over 0 they are pulling (heads up), counted down; under 0 they are resting.
var yank := false
var turn_t := 0.0
var slack_len := 1.25
var yank_len := 1.0
## Before they pull, ears come up out of the hole and the vine hums: that is when to stop (2026-12-24: they were up and
## pulling in the one frame, and the time to let go was shorter than anybody takes to see it).
const EARS := 0.45
var ears := false
var haul := 0.34
var grace := 0.4
const BIG := 4.6
const NEAR := 2.3
const FAR := 5.2

var _set_up := false
var _mid := Vector3.ZERO


static var _last_turn := -1
var turn_kind: StringName = &"vine"
var part_now: StringName:
	get: return &"row" if big == &"" else turn_kind


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"vine", &"under"][_last_turn]


func arena_size() -> float:
	return 5.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	elif big_way == Vector3.ZERO:
		# (Its own frame: a hundred looks along the ground.)
		_find_big(_mid)
	super(delta, dist)


func _setup() -> void:
	show_seconds = 7.0
	timeout = 40.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	var mid := arena(arena_size())
	model(&"veg_bed", on_ground(mid), 1.0, toward)
	for i in 4:
		var at := on_ground(mid + across * (float(i) - 1.5) * 1.5)
		spots.append(at)
		_make_carrot(at)
		pulled.append(false)
	basket = open_spot(mid + across * 3.9, 0.6)
	basket_node = model(&"basket", basket, 1.1, toward)
	sweet_len = by_tier(0.75, 0.65, 0.5)
	slack_len = by_tier(1.25, 1.1, 0.95)
	yank_len = by_tier(0.95, 1.1, 1.25)
	grace = by_tier(0.45, 0.36, 0.3)
	_mid = mid
	ring = marker(spots[0], GOLD)
	ring.visible = false
	# (White: gold is for when it is time.)
	closing = ground_cue(spots[0], Color(0.9, 0.95, 1.0), 1.0, 0.9)
	closing.visible = false
	# AT THE END OF HER ROW, NOT BEHIND IT (playtest 2026-12-26, "first pony standing in way still"; filmed): the bed is laid
	# out while you are still far off, you came to it from the other side, and she stood square in front of the very
	# carrot she was pulling to show you how. From its end she hides it from nopony, whichever way you come.
	pony_to(on_ground(spots[0] - across * 1.25), 3.5)


func demo(delta: float, st: float) -> void:
	if _shown == 0 and st >= 2.0:
		_shown = 1
		pony_face(spots[0])
		_grab(0)
	elif _shown == 1:
		if not pony.call("is_dashing"):
			pony_face(spots[0])
		_tug(delta)
		if pull_t >= sweet_from + 0.2:
			_shown = 2
			_pop()
			pony_act(&"hop")
			say("Ooh, a big one!")
	elif _shown == 2 and st >= 5.5:
		_shown = 3
		pony_to(on_ground(basket + toward.cross(Vector3.UP) * 1.1), 3.0)


## Square to the row, on your side of it: the carrot in the middle, she at the end of it.
func demo_focus() -> Vector3:
	return super() if spots.is_empty() else spots[0] + Vector3(0, 0.8, 0)


func show_from() -> Vector3:
	if spots.is_empty() or _lens_spot != Vector3.INF:
		return _lens_spot
	var out := toward if toward.dot(player.global_position - spots[0]) >= 0.0 else -toward
	for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, PI, PI + 0.4, PI - 0.4]:
		for up: float in [1.7, 3.2]:
			var at := on_ground(spots[0] + out.rotated(Vector3.UP, turn) * 5.6) + Vector3(0, up, 0)
			if not _in_wall(at) and flat(at, player.global_position) > 1.6 and _sees(at, demo_focus()):
				_lens_spot = at
				return at
	return Vector3.INF


var _lens_spot := Vector3.INF


func start_play() -> void:
	_this_one = marker(spots[_first_one()])
	LookHere.at(self, spots[_first_one()])


## One of them is lit till you have had hold of one.
var _this_one: Node3D
func _first_one() -> int:
	return mini(1, spots.size() - 1)


func play_shot() -> Array:
	return LookHere.opening(self, spots[_first_one()]) if got == 0 and cur < 0 and big == &"" and not spots.is_empty() else []


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if big != &"":
		_big(delta)
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	if cur < 0:
		return
	if flat(player.global_position, spots[cur]) > 1.8:
		# Walked off mid-tug: it just settles back, no harm done.
		_settle(cur)
		cur = -1
		return
	_tug(delta)
	if pull_t > sweet_from + sweet_len:
		_slip()


func can_act() -> bool:
	if not _set_up:
		return false
	if cool > 0.0:
		return false
	if big == &"under":
		return _sinking_by_you() >= 0
	if big != &"":
		return big == &"free" and flat(player.global_position, big_at) < NEAR + 1.0
	if cur >= 0:
		return pull_t > HOLD
	return _near() >= 0


func act() -> void:
	if big == &"free":
		_take_vine()
		return
	if big == &"under":
		_hold_on(_sinking_by_you())
		return
	if cur < 0:
		_grab(_near())
		if player.has_method("play_once"):
			player.call("play_once", &"struggle")
		return
	if _sweet():
		_pop()
		if got >= NEED:
			big = &"rise" if turn_kind == &"vine" else &"under"
			big_t = -0.8
		else:
			pony_act(&"hop")
	else:
		# Too soon: the leaves tear off in your teeth.
		sound(&"ui_denied", spots[cur])
		for k in 3:
			var l := model(&"leaf", spots[cur] + Vector3(0, 0.45, 0), 1.2)
			tint(l, LEAF)
			l.rotation = Vector3(randf() * 2.0, randf() * TAU, 0)
			var tw := l.create_tween()
			tw.tween_property(l, "global_position", l.global_position + Vector3(randf_range(-0.6, 0.6), 0.6, randf_range(-0.6, 0.6)), 0.4)
			tw.tween_property(l, "scale", Vector3.ZERO, 0.3)
			tw.tween_callback(l.queue_free)
		pony_act(&"sad")
		fail()


func reset_round() -> void:
	# (Each that got away holds a hair longer the next time, four times: on the hard days nine went the same way in a row.)
	sweet_len = maxf(sweet_len, by_tier(0.75, 0.65, 0.5) + 0.05 * mini(misses, 4))
	if big != &"":
		return
	if cur >= 0:
		_settle(cur)
	cur = -1
	cool = 0.4


func make_easier() -> void:
	sweet_from = 0.8
	sweet_len = 1.2
	haul = 0.45
	grace = 0.7


func act_word() -> String:
	return "Pull" if cur >= 0 and big == &"" else "Grab"


func count() -> String:
	if big == &"under":
		return "%d/%d" % [saved, save_need]
	return "%d/%d" % [got, NEED] if big == &"" else ""


func task() -> String:
	if big == &"":
		# (One line for both: they change hands quicker than it can be read.)
		return "E: grab carrot, pull when gold"
	if turn_kind == &"under":
		return "Grab shivering carrots with E"
	return "Grab the giant carrot with E" if big in [&"rise", &"free"] else "Back up, stop when bunnies look"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if big == &"under":
		return _bot_under(want_win)
	if big != &"":
		if big == &"tug":
			# Back while they rest; planted while they pull (the wrong one never lets up).
			var pull := not yank and not ears and turn_t > 0.12 if want_win else true
			return {"to": player.global_position + big_way * 3.0 if pull else Vector3.INF, "eyes": big_at, "still": not pull}
		var by := big_at + big_way * NEAR
		return {"to": by if flat(player.global_position, by) > 0.4 else Vector3.INF, "act": big == &"free" and can_act(), "eyes": big_at}
	var i := cur
	if i < 0:
		for k in spots.size():
			if not pulled[k]:
				i = k
				break
	if i < 0:
		return {}
	var at := spots[i] + toward * 0.8
	var there := flat(player.global_position, at) < 0.7
	var press := false
	if there and phase == &"play" and can_act():
		if cur < 0:
			press = Engine.get_process_frames() % 2 == 0
		elif want_win:
			press = _sweet() and pull_t > sweet_from + 0.15
		else:
			press = pull_t > 0.3
	return {"to": at, "act": press, "look": spots[i] if there else Vector3.INF}


# --- the big one ------------------------------------------------------------------------

## Ground for it, and a straight clear way to back off along.
func _find_big(mid: Vector3) -> void:
	var best := -INF
	for r: float in [3.4, 4.6]:
		for k in 8:
			var p := mid + toward.rotated(Vector3.UP, TAU * k / 8.0) * r
			if not is_open(p, 1.5) or flat(p, basket) < 2.4:
				continue
			for j in 8:
				var d := toward.rotated(Vector3.UP, TAU * j / 8.0)
				if not open_line(p + d * 1.4, p + d * (FAR + 0.6)) or not is_open(p + d * FAR, 0.7):
					continue
				# Not back over the bed, and near the way you came.
				var clear := INF
				for s: Vector3 in spots:
					var along := clampf((s - p).dot(d), 0.0, FAR)
					clear = minf(clear, flat(p + d * along, s))
				var score := minf(clear, 1.6) * 3.0 + d.dot(toward) - 0.2 * r
				if score > best:
					best = score
					big_at = on_ground(p)
					big_way = d
	if best == -INF:
		big_at = open_spot(mid + toward * 3.4, 1.5)
		big_way = toward


func _big(delta: float) -> void:
	big_t += delta
	match big:
		&"rise":
			if big_t < 0.0:
				return
			if giant == null:
				_make_big()
			var k := clampf(big_t / 1.3, 0.0, 1.0)
			_place_big(lerpf(-2.2, 0.0, k), 0.06)
			if int(big_t / 0.16) != int((big_t - delta) / 0.16):
				var a := randf() * TAU
				puff(big_at + Vector3(cos(a), 0.15, sin(a)) * 1.0, 1.3, Color(0.6, 0.45, 0.3, 0.85), 0.5, 0.7)
				jolt(0.08)
			if k >= 1.0:
				big = &"free"
				say("It's stuck! Grab the leaves!")
				show_mood(&"oh", 2.5)
		&"free":
			_place_big(out, 0.02)
			_heads(delta, false)
		&"tug":
			_tug_big(delta)
		&"out":
			_out_flight(delta)
		&"under":
			_under(delta)


func _make_big() -> void:
	giant = Node3D.new()
	add_child(giant)
	part(&"carrot", giant, Vector3.ZERO, BIG)
	tint(giant, ORANGE)
	vine = part(&"tug_vine", self, Vector3.ZERO, 1.0)
	vine.visible = false
	for i in 4:
		var b := Critters.bunny()
		add_child(b)
		b.scale = Vector3.ONE * 1.9
		bunnies.append(b)
	pony_to(on_ground(big_at - big_way * 1.2 + big_way.cross(Vector3.UP) * 3.2), 4.0)
	scene_cue(&"boulder_plonk", -4.0, 0.7)
	_heads(1.0, false)


## How far out it is, 0 to 1 (under 0 it is on its way up), and how hard it shakes.
func _place_big(k: float, shake: float) -> void:
	# Its shoulders at the ground at 0; its middle at 1.
	giant.global_position = big_at + Vector3(sin(t * 37.0) * shake, -0.75 + k * 1.5, cos(t * 31.0) * shake)
	giant.rotation.z = 0.05 * sin(t * 3.0)


## The bunnies round the hole: down it, or up to their chests in it and glaring at you.
func _heads(delta: float, up: bool, peek := false) -> void:
	for i in bunnies.size():
		var a := TAU * (i + 0.5) / bunnies.size()
		var w := big_way.rotated(Vector3.UP, a)
		var b := bunnies[i]
		var y := move_toward(b.global_position.y - big_at.y, 0.05 if up else (-0.55 if peek else -1.1), delta * 9.0) if b.has_meta(&"in") else -1.1
		b.set_meta(&"in", true)
		b.global_position = big_at + w * 1.6 + Vector3(0, y + (0.05 * absf(sin(t * 16.0 + i)) if up else 0.0), 0)
		var to := (player.global_position - b.global_position) * Vector3(1, 0, 1)
		if to.length() > 0.1:
			b.look_at(b.global_position + to, Vector3.UP)


## SHE CALLS THE TUG (owner, 2026-12-24: "that mini game wasn't explained"): when to back up and when to stand
## still, for the first turns, and again after the vine snaps.
const COACHED := 5
var _coached := 0


func _coach(words: String) -> void:
	if _coached < COACHED:
		_coached += 1
		say(words)


func _take_vine() -> void:
	big = &"tug"
	big_t = 0.0
	yank = false
	ears = false
	turn_t = 0.0
	vine.visible = true
	sound(&"forage_pick", big_at)
	_coach("Back up! Pull!")


func _tug_big(delta: float) -> void:
	turn_t += delta
	var pull := ride_wish().dot(big_way)
	if yank:
		out = maxf(0.0, out - 0.03 * delta)
		if turn_t > grace and pull > 0.35:
			_snap()
			return
		if turn_t > yank_len:
			yank = false
			turn_t = 0.0
			_coach("Now! Back up!")
	else:
		if pull > 0.25:
			out += haul * pull * delta
			if int(t / 0.22) != int((t - delta) / 0.22):
				puff(player.global_position + Vector3(0, 0.1, 0), 0.6, Color(0.7, 0.55, 0.35, 0.7), 0.3, 0.4)
		if out >= 1.0:
			_big_out()
			return
		if turn_t > slack_len and out > 0.08 and not ears:
			ears = true
			turn_t = slack_len
			scene_cue(&"pop_up", -5.0, 1.4)
			_coach("Ears! Stand still!")
		if ears and turn_t > slack_len + EARS:
			ears = false
			yank = true
			turn_t = 0.0
			slack_len = clampf(slack_len * randf_range(0.8, 1.2), 0.8, 1.6)
			sound(&"scoop_pop", big_at)
			jolt(0.08)
	_heads(delta, yank, ears)
	_place_big(out, 0.05 if yank else (0.03 if ears else 0.015))
	ride(on_ground(big_at + big_way * lerpf(NEAR, FAR, out)))
	var r := _find_rig()
	if r != null and r.has_method("frame_point"):
		r.call("frame_point", big_at + big_way.cross(Vector3.UP) * 1.7 + Vector3(0, 1.0, 0), 0.1)
	if pony != null and not pony.call("is_dashing"):
		pony_face(big_at)
	_draw_vine()
	if hopped_off() and big_t > 0.4:
		_let_go()


## From the greens to you: slack and green, or a bar of red as tight as a string.
func _draw_vine() -> void:
	var a := big_at + Vector3(0, 0.9 + out * 1.5, 0) + big_way * 0.5
	var b := player.global_position + Vector3(0, 0.75, 0)
	var w := b - a
	if w.length() < 0.2:
		return
	var thick := 1.0 if yank else (1.3 if ears else 1.6)
	a += Vector3(0, 0.05 * sin(t * 60.0), 0) if yank else Vector3.ZERO
	vine.global_position = a
	vine.global_basis = Basis.looking_at(-w.normalized(), Vector3.UP) * Basis.from_scale(Vector3(thick, thick, w.length()))
	tint(vine, Color(1.0, 0.3, 0.2) if yank else (Color(1.0, 0.72, 0.2) if ears else LEAF), 0.5 if yank else (0.35 if ears else 0.0))


func _let_go() -> void:
	ride_end()
	vine.visible = false
	big = &"free"
	big_t = 0.0
	cool = 0.5


func _snap() -> void:
	# (0.3 of it, till 2026-12-31: whoever never once let go had it out in 22 s, with two misses.)
	out = maxf(0.0, out - 0.45)
	_let_go()
	_coached = 0
	say("Grab it again!")
	scene_cue(&"rump_thud", -4.0)
	burst(player.global_position + Vector3(0, 0.8, 0), LEAF, 8, 0.1)
	if player.has_method("stumble"):
		player.call("stumble", 1.0)
	pony_act(&"startle")
	fail()


var _fly_from := Vector3.ZERO
var _fly_to := Vector3.ZERO


func _big_out() -> void:
	big = &"out"
	big_t = 0.0
	ride_end()
	vine.visible = false
	_fly_from = giant.global_position
	_fly_to = on_ground(big_at - big_way * 0.6) + Vector3(0, 1.0, 0)
	jolt(0.35)
	scene_cue(&"party_pop", 0.0, 0.6)
	sound(&"bloom_fanfare", big_at)
	if player.has_method("stumble"):
		player.call("stumble", 0.6)
	for i in 8:
		var a := TAU * i / 8.0
		puff(big_at + Vector3(cos(a), 0.3, sin(a)) * 0.9, 2.0, Color(0.6, 0.45, 0.3, 0.9), 1.0, 0.9)


## Up it goes, turning over, the bunnies hanging on to the end of it, and flat on the grass.
func _out_flight(delta: float) -> void:
	var k := clampf(big_t / 1.0, 0.0, 1.0)
	giant.global_position = _fly_from.lerp(_fly_to, k) + Vector3(0, sin(k * PI) * 3.6, 0)
	var lie := big_way.cross(Vector3.UP)
	giant.basis = Basis(big_way, (TAU + PI * 0.5) * k)
	var tip := giant.global_position - giant.basis.y * 1.2
	for i in bunnies.size():
		if k < 1.0:
			bunnies[i].global_position = tip - giant.basis.y * 0.45 * i + Vector3(0, -0.4, 0)
	if k >= 1.0 and big_t - delta < 1.0:
		jolt(0.4)
		scene_cue(&"boulder_plonk", 0.0)
		for i in 6:
			puff(_fly_to + lie * (i - 2.5) * 0.6 - Vector3(0, 0.5, 0), 1.4, Color(0.75, 0.6, 0.4, 0.8))
		pony_act(&"hop")
		_thieves()
	if big_t > 1.7:
		win()


## They were not here for the big one.
func _thieves() -> void:
	var away := ((basket - big_at) * Vector3(1, 0, 1)).normalized()
	for i in bunnies.size():
		var b := bunnies[i]
		var side := away.cross(Vector3.UP) * (i - 1.5) * 0.4
		b.look_at(b.global_position + away, Vector3.UP)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", on_ground(b.global_position), 0.15)
		_hops(tw, b, b.global_position, basket + side, 4, 0.12)
		_hops(tw, b, basket + side, basket + away * 8.0 + side, 9, 0.16)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.15)
		tw.tween_callback(b.hide)
	var haul_off: Array[Node3D] = [basket_node]
	for i in carrots.size():
		if pulled[i]:
			haul_off.append(carrots[i])
	for n in haul_off:
		var lift := n.global_position - basket
		var tw := n.create_tween()
		tw.tween_interval(1.15)
		_hops(tw, n, basket + lift + Vector3(0, 0.45, 0), basket + away * 8.0 + lift + Vector3(0, 0.45, 0), 9, 0.16, 0.12)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.15)
		tw.tween_callback(n.hide)


func _hops(tw: Tween, n: Node3D, a: Vector3, b: Vector3, count: int, secs: float, high := 0.35) -> void:
	var lift := a.y - ground(a.x, a.z)
	for i in count:
		var mid := on_ground(a.lerp(b, (i + 0.5) / count)) + Vector3(0, high + maxf(0.0, lift), 0)
		tw.tween_property(n, "global_position", mid, secs * 0.5)
		tw.tween_property(n, "global_position", on_ground(a.lerp(b, float(i + 1) / count)) + Vector3(0, maxf(0.0, lift), 0), secs * 0.5)


func hint_point() -> Vector3:
	return big_at if big == &"free" else Vector3.INF


# --- pieces ---------------------------------------------------------------------------

func _make_carrot(at: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	# Its crown just out of the raised bed, a third of a metre of it under the soil.
	part(&"carrot", root, Vector3(0, -0.16, 0), 1.15).rotation.y = randf() * TAU
	tint(root, ORANGE)
	carrots.append(root)


func _near() -> int:
	var best := -1
	var bd := 1.2
	for i in spots.size():
		if pulled[i]:
			continue
		var d := flat(player.global_position, spots[i])
		if d < bd:
			bd = d
			best = i
	return best


func _grab(i: int) -> void:
	if i < 0:
		return
	cur = i
	pull_t = 0.0
	if is_instance_valid(_this_one):
		_this_one.queue_free()
	ring.global_position = spots[i] + Vector3(0, 0.05, 0)
	sound(&"forage_pick", spots[i])


func _sweet() -> bool:
	return pull_t >= sweet_from and pull_t <= sweet_from + sweet_len


## The tug: it creeps up and shivers, then flashes gold in the sweet moment.
func _tug(delta: float) -> void:
	pull_t += delta
	var rise := clampf(pull_t / sweet_from, 0.0, 1.0) * 0.32
	var c := carrots[cur]
	c.global_position = spots[cur] + Vector3(sin(pull_t * 40.0) * 0.03, rise, 0)
	var gold := _sweet()
	ring.visible = gold
	# A ring that closes on it: when it is in, that is the moment. You see it coming.
	closing.visible = not gold and pull_t < sweet_from
	closing.global_position = spots[cur]
	var wide := lerpf(2.1, 0.95, clampf(pull_t / sweet_from, 0.0, 1.0))
	closing.scale = Vector3(wide, 1.0, wide)
	tint(c, GOLD if gold else ORANGE, 0.7 if gold else 0.0)
	if gold and pull_t - delta < sweet_from:
		sound(&"sparkle", spots[cur])


func _pop() -> void:
	var i := cur
	cur = -1
	cool = 0.5
	ring.visible = false
	closing.visible = false
	pulled[i] = true
	got += 1 if phase == &"play" else 0
	var c := carrots[i]
	var top := basket + toward.cross(Vector3.UP) * (0.12 * (i - 1.5)) + Vector3(0, 0.6, 0)
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", spots[i] + Vector3(0, 1.4, 0), 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "global_position", top, 0.45)
	tw.parallel().tween_property(c, "rotation", Vector3(0.0, 0.0, 0.5 - 0.35 * i), 0.45)
	tw.tween_property(c, "scale", Vector3(0.7, 0.7, 0.7), 0.1)
	sound(&"scoop_pop", spots[i])


func _settle(i: int) -> void:
	carrots[i].global_position = spots[i]
	tint(carrots[i], ORANGE)
	ring.visible = false
	closing.visible = false


## Too late: it slides back into the soil.
func _slip() -> void:
	sound(&"ui_back", spots[cur])
	pony_act(&"shake")
	fail()


# --- down they go ------------------------------------------------------------------------------

const HOLES := 6
## {"at", "n" (carrot), "st" (up, shiver, sink, gone, flung), "t", "cue"}
var rows: Array[Dictionary] = []
var saved := 0
var save_need := 6
var lost := 0
var _next_pull := 1.0
var _told := 0
var _last_row := -1
var _basket_y := 0.0


func stands_back() -> float:
	return 5.5 if big == &"under" else 0.0


func _under(delta: float) -> void:
	if big_t < 0.0:
		return
	if rows.is_empty():
		_plant()
	match _told:
		0:
			if big_t > 1.3:
				_told = 1
				say("Something's pulling them DOWN!")
				pony_act(&"startle")
		1:
			_rows(delta)
		_:
			_basket_goes(delta)


## The row full again, and two more in front of it.
func _plant() -> void:
	save_need = by_tier(5, 6, 7)
	var across := toward.cross(Vector3.UP)
	for i in HOLES:
		var at: Vector3 = spots[i] if i < 4 else open_spot(_mid + toward * 2.7 + across * (1.7 if i == 4 else -1.7), 0.7, 1.5)
		var n := carrots[i] if i < 4 and not pulled[i] else _fresh(at)
		n.global_position = at
		rows.append({"at": at, "n": n, "st": &"up", "t": 0.0, "cue": ground_cue(at, GOLD, 0.95, 1.4)})
		(rows[i].cue as Node3D).visible = false
	# (She keeps out of it, by the basket. It is hers.)
	pony_to(on_ground(basket + (basket - _mid).normalized() * 0.9), 4.0)


func _fresh(at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	part(&"carrot", root, Vector3(0, -0.16, 0), 1.15).rotation.y = randf() * TAU
	tint(root, ORANGE)
	root.scale = Vector3.ONE * 0.1
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return root


func _going() -> int:
	return rows.filter(func(q: Dictionary) -> bool: return q.st in [&"shiver", &"sink"]).size()


func _rows(delta: float) -> void:
	_next_pull -= delta
	var most := 1 if saved < 2 else 2
	if _next_pull <= 0.0 and _going() < most and saved + _going() < save_need:
		var may := range(rows.size()).filter(func(i: int) -> bool: return rows[i].st == &"up" and i != _last_row)
		if not may.is_empty():
			_last_row = may.pick_random()
			rows[_last_row].st = &"shiver"
			rows[_last_row].t = 0.0
			_next_pull = by_tier(2.1, 1.7, 1.4)
			sound(&"hoof_dirt", rows[_last_row].at)
	for q in rows:
		q.t = float(q.t) + delta
		var n: Node3D = q.n
		var at: Vector3 = q.at
		var cue := q.cue as Decal
		match q.st:
			&"shiver", &"sink":
				# Long enough to get there from anywhere on the bed, and no longer.
				var secs: float = by_tier(2.7, 2.3, 2.0) * (1.4 if eased else 1.0)
				var k := clampf(float(q.t) / secs, 0.0, 1.0)
				q.st = &"shiver" if k < 0.25 else &"sink"
				n.global_position = at + Vector3(0.05 * sin(t * 45.0), -0.75 * smoothstep(0.25, 1.0, k), 0.03 * sin(t * 38.0))
				cue.visible = true
				GroundCueScript.set_color(cue, GOLD if k < 0.6 else Color(1.0, 0.3, 0.2))
				cue.emission_energy = 1.4 + (1.6 * absf(sin(t * 10.0)) if k >= 0.6 else 0.0)
				if int(t / 0.2) != int((t - delta) / 0.2):
					puff(at + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3)), 0.7, Color(0.6, 0.45, 0.3, 0.85), 0.3, 0.4)
				if k >= 1.0:
					_gone_under(q)
			&"gone":
				if float(q.t) > 1.4:
					n.visible = true
					n.global_position = at
					n.scale = Vector3.ONE * 0.1
					n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
					q.st = &"up"
			&"flung":
				if float(q.t) > 1.6:
					q.n = _fresh(at)
					q.st = &"up"
	if saved >= save_need and _going() == 0 and big_t > 2.0:
		_told = 2
		big_t = 0.0


func _gone_under(q: Dictionary) -> void:
	q.st = &"gone"
	q.t = 0.0
	(q.n as Node3D).visible = false
	(q.cue as Node3D).visible = false
	lost += 1
	sound(&"scoop_pop", q.at)
	scene_cue(&"lb_gulp", -4.0, 1.2)
	puff((q.at as Vector3) + Vector3(0, 0.2, 0), 1.4, Color(0.6, 0.45, 0.3, 0.9), 0.5, 0.5)
	pony_act(&"sad")
	if misses < 2:
		say("They're eating UNDER us!")
	fail()


func _sinking_by_you() -> int:
	var best := -1
	var near := 1.35
	for i in rows.size():
		var d := flat(player.global_position, rows[i].at)
		if rows[i].st in [&"shiver", &"sink"] and d < near:
			near = d
			best = i
	return best


## Got it; and got him as well.
func _hold_on(i: int) -> void:
	if _told >= 2:
		_heave()
		return
	if i < 0:
		return
	var q := rows[i]
	var at: Vector3 = q.at
	saved += 1
	q.st = &"flung"
	q.t = 0.0
	(q.cue as Node3D).visible = false
	if player.has_method("play_once"):
		player.call("play_once", &"struggle")
	sound(&"scoop_pop", at)
	sound(StringName("dig_gem_%d" % clampi(saved + 1, 1, 9)), at)
	scene_cue(&"pinkie_boing", -8.0, 1.3)
	puff(at + Vector3(0, 0.2, 0), 1.5, Color(0.6, 0.45, 0.3, 0.9), 0.6, 0.6)
	var c: Node3D = q.n
	var top := basket + Vector3(randf_range(-0.25, 0.25), 0.55 + 0.04 * saved, randf_range(-0.25, 0.25))
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", at + Vector3(0, 2.0, 0), 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "global_position", top, 0.45)
	tw.parallel().tween_property(c, "rotation", Vector3(0.3, 0.0, randf_range(-0.6, 0.6)), 0.45)
	tw.tween_property(c, "scale", Vector3.ONE * 0.7, 0.1)
	c.set_meta(&"kept", true)
	# Him: up with it, a look at you, and off.
	var b := Critters.bunny()
	add_child(b)
	b.scale = Vector3.ONE * 1.3
	b.global_position = at
	var away := ((at - _mid) * Vector3(1, 0, 1)).normalized() if flat(at, _mid) > 0.3 else -toward
	b.look_at(at + (player.global_position - at) * Vector3(1, 0, 1) + away * 0.01, Vector3.UP)
	bunnies.append(b)
	var bt := b.create_tween()
	bt.tween_property(b, "global_position", at + Vector3(0, 1.7, 0), 0.26).set_ease(Tween.EASE_OUT)
	bt.tween_property(b, "global_position", on_ground(at + away * 0.9), 0.24).set_ease(Tween.EASE_IN)
	bt.tween_interval(0.35)
	bt.tween_callback(func() -> void: b.look_at(b.global_position + away, Vector3.UP))
	_hops(bt, b, at + away * 0.9, at + away * 4.6, 5, 0.16)
	bt.tween_property(b, "scale", Vector3.ONE * 0.01, 0.12)
	bt.tween_callback(b.hide)


## All of it at once. Hold on.
func _basket_goes(delta: float) -> void:
	match _told:
		2:
			if big_t > 0.7:
				_told = 3
				big_t = 0.0
				say("My BASKET! Hold on to it!")
				show_mood(&"oh", 2.0)
				scene_cue(&"boulder_plonk", -4.0, 0.7)
				rows.append({"at": basket, "n": basket_node, "st": &"shiver", "t": 0.0, "cue": ground_cue(basket, GOLD, 1.5, 2.0)})
				_basket_y = basket_node.global_position.y
		3:
			var k := clampf(big_t / (by_tier(4.2, 3.7, 3.3) * (1.4 if eased else 1.0)), 0.0, 1.0)
			var y := -1.0 * smoothstep(0.1, 1.0, k)
			_sink_basket(y, 0.05)
			(rows[-1].cue as Decal).emission_energy = 1.5 + 1.5 * absf(sin(t * 9.0))
			if int(t / 0.16) != int((t - delta) / 0.16):
				puff(basket + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), 1.1, Color(0.6, 0.45, 0.3, 0.9), 0.4, 0.5)
				jolt(0.03)
			if k >= 1.0:
				# (Half of it is in the ground: they stop for breath.)
				big_t = 0.0
				if misses < 3:
					say("Pull! PULL!")
				fail()
		4:
			var k := clampf(big_t / 0.9, 0.0, 1.0)
			_sink_basket(sin(k * PI) * 2.4, 0.0)
			basket_node.rotation.y += delta * 7.0 * (1.0 - k)
			if k >= 1.0:
				_told = 5
				big_t = 0.0
				jolt(0.3)
				scene_cue(&"cc_poomf", -2.0)
				_all_of_them()
		5:
			if big_t > 1.1 and big_t - delta <= 1.1:
				# They are very small, and there are a lot of them.
				show_mood(&"deadpan" if lost < 2 else &"sad", 1.6)
				pony_face(basket)
			if big_t > 2.4 and big_t - delta <= 2.4:
				say("...One each. ONE." if lost < 2 else "...They left us one. Halves?")
				show_mood(&"happy", 3.0)
				for b in bunnies:
					if is_instance_valid(b) and b.visible:
						var by := b.global_position
						var tw := b.create_tween()
						tw.tween_property(b, "global_position:y", by.y + 0.5, 0.13)
						tw.tween_property(b, "global_position:y", by.y, 0.13)
			if big_t > 4.0:
				win()


func _sink_basket(y: float, shake: float) -> void:
	var lift := y - (basket_node.global_position.y - _basket_y)
	basket_node.global_position = Vector3(basket.x + shake * sin(t * 40.0), _basket_y + y, basket.z)
	for n in get_children():
		if n is Node3D and (n.has_meta(&"kept") or n in carrots and flat((n as Node3D).global_position, basket) < 0.6):
			(n as Node3D).global_position.y += lift


func _heave() -> void:
	cool = 0.0
	_told = 4
	big_t = 0.0
	(rows[-1].cue as Node3D).visible = false
	rows[-1].st = &"flung"
	if player.has_method("play_once"):
		player.call("play_once", &"struggle")
	scene_cue(&"party_pop", 0.0, 0.7)
	sound(&"bloom_fanfare", basket)
	for i in 6:
		var a := TAU * i / 6.0
		puff(basket + Vector3(cos(a), 0.3, sin(a)) * 0.7, 1.7, Color(0.6, 0.45, 0.3, 0.9), 0.9, 0.8)


## Round the basket in a ring, looking up at her.
func _all_of_them() -> void:
	for i in bunnies.size():
		var b := bunnies[i]
		var a := TAU * i / bunnies.size()
		var at := on_ground(basket + Vector3(cos(a), 0, sin(a)) * 1.25)
		b.visible = true
		b.scale = Vector3.ONE * 1.3
		b.global_position = basket + Vector3(0, 0.9, 0)
		b.look_at(b.global_position + (pony.global_position - at) * Vector3(1, 0, 1) + Vector3(0.01, 0, 0), Vector3.UP)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", basket.lerp(at, 0.5) + Vector3(0, 1.7, 0), 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "global_position", at, 0.2).set_ease(Tween.EASE_IN)


func _bot_under(want_win: bool) -> Dictionary:
	if rows.is_empty():
		return {"to": Vector3.INF}
	if not want_win:
		return {"to": _mid + toward * 5.0}
	var best := {}
	for q in rows:
		if q.st in [&"shiver", &"sink"] and (best.is_empty() or float(q.t) > float(best.t)):
			best = q
	if best.is_empty():
		return {"to": Vector3.INF}
	var at: Vector3 = best.at
	var by := at + ((player.global_position - at) * Vector3(1, 0, 1)).normalized() * 0.95
	return {"to": by, "act": _sinking_by_you() >= 0 and Engine.get_process_frames() % 2 == 0, "eyes": at}
