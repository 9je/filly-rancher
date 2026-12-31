extends Node3D
## THEY LIVE TOGETHER (2026-12-29; owner 2026-12-26: "a bit boring with the spread out ponies", "clear references to iconic scenes are the
## best"). pen_habits.gd gives each pony at home something of her own to do. This is what happens BETWEEN them, and between them and you:
## a quarter of a minute at most, one at a time in all your pens, nothing to press, no camera, one line over a head or none.
##
## PAIRS, out of the show (each page and its pictures looked at on mlp.fandom.com, 2026-12-29):
##   hop_round  Pinkie and Maud, "The Maud Couple" (S8E3): Maud walks on, eyes half shut, and Pinkie goes round and over her in hops,
##              eyes shut with joy. Maud does not look up.
##   copycat    Rainbow Dash and Scootaloo, "Sleepless in Ponyville" (S3E6): she says and does whatever Dash does ("Nice moves, kid!"). In the
##              end Dash holds her, chin on her head, both with their eyes shut.
##   sulk       Rarity and Sweetie Belle, "Sisterhooves Social" (S2E5): Rarity sat with her back half turned, Sweetie Belle with her head
##              down; and at the end the two of them laughing in the rain.
##   muffin     Derpy and Doctor Hooves, "Slice of Life" (S5E9): he tells her of science, his whole life of it, up and down his laboratory, and she
##              looks after him; and Derpy over her basket, with a smile: "Muffin?"
##   found_me   Bon Bon and Lyra, "Slice of Life" (S5E9): side by side, Bon Bon hears something. A bugbear? She is up against the curtain, eyes
##              wide: "IT FOUND ME!" Here it is a dragonfly.
##   triskie    Trixie and Starlight, "No Second Prances" (S6E6): alone in the light, worn out: "the Peat and Growerful Triskie!" and *plop*, flat
##              on the boards. Starlight picks her up, a wink, and they bow together.
## ANY TWO: chase (round, and then the other way round), side (lying side by side), trough (one trough, two noses).
## YOU: hello (you were away, or it is a new day), meet (one you brought in is looked over), race (you gallop by the rails), heads (the
## same, and they only look), sit_by, lie_by, two_look (you stand about for a while).
## AFTER ONE IS SENT, that evening: nothing of the above, and nopony at her own things. They look at you, and then at the road she went
## (look_road). One of them begins a game with where she used to stand, and waits (half). Nothing is said about it.
##
## How: whoever is in one is held (Pony.scene_hold, posed) and moved from here, hooves by her own gaits; let_go() gives her back that frame.

const GameProps := preload("res://world/game_props.gd")
const ReaderScript := preload("res://systems/reader.gd")
const Critters := preload("res://encounters/critters.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const BodySpaceScript := preload("res://systems/body_space.gd")
const Bark := preload("res://ui/bark.gd")

const GROUP := &"pen_moments"
const NEAR := 24.0
const FAR := 34.0
## How long you have to have been gone to be greeted, on the same day.
const GONE := 200.0
const HELLO_AT := 13.0
## Between two moments, and before the first.
const REST := Vector2(22.0, 34.0)
const FIRST := 9.0
## The pen is kept for a pair this long while they finish what they are at.
const WAITS := 20.0
const PATIENCE := 6.0
## Nopony is taken nearer to the rails than this (her middle, from the pen's).
const INSIDE := 2.75
const STILL := 7.0
const GALLOP := 6.0

## kind -> [who (nopony: any two), the room it wants round its middle, how long, where they begin (x to the side, y toward you), what it needs]
const PAIRS := {
	&"hop_round": [[&"pinkiepie", &"maudpie"], 1.7, 11.5, [Vector2(-1.0, 0.9), Vector2(-0.9, 0.0)], []],
	&"copycat": [[&"rainbowdash", &"scootaloo"], 1.2, 15.0, [Vector2(0.55, 0.3), Vector2(-0.55, -0.1)], []],
	&"sulk": [[&"rarity", &"sweetiebelle"], 1.2, 15.0, [Vector2(0.6, 0.0), Vector2(-0.6, 0.0)], []],
	&"muffin": [[&"derpyhooves", &"drwhooves"], 1.4, 15.0, [Vector2(-0.1, 0.95), Vector2(-1.0, -0.65)], [&"muffin"]],
	&"found_me": [[&"bonbon", &"lyra"], 1.2, 15.0, [Vector2(0.5, 0.0), Vector2(-0.5, 0.0)], [&"dragonfly"]],
	&"triskie": [[&"trixie", &"starlightglimmer"], 1.3, 13.5, [Vector2(0.3, 0.45), Vector2(-1.0, -0.35)], []],
}
const ANY := {
	&"chase": [[], 1.6, 11.0, [Vector2(1.2, 0.0), Vector2(-0.6, 1.05)], []],
	&"side": [[], 1.1, 17.0, [Vector2(0.46, 0.0), Vector2(-0.46, 0.0)], []],
	&"trough": [[], 1.5, 13.0, [Vector2(0.0, 1.12), Vector2(0.0, -1.12)], [&"ap_trough"]],
}
const YOU := {&"hello": 4.6, &"meet": 5.5, &"race": 5.0, &"sit_by": 9.0, &"lie_by": 12.0, &"two_look": 7.0, &"look_road": 7.5, &"half": 45.0, &"knot": 9.0, &"pass": 600.0, &"party": 900.0}
const PASSING: Array[StringName] = [&"race", &"heads"]
const STANDING: Array[StringName] = [&"sit_by", &"two_look", &"lie_by"]
const VAR := "pen_sent"

var ranch: Node3D
var player: Node3D
## The one that is on: {kind, pen, cast, t, on, secs, mid, out, side, acts, did, root, props, ...}; {} for none.
var now := {}
## How often each has been seen, for whose turn it is.
var seen := {}
var last: StringName = &""
var _last_you := {}
## A pair whose turn it is, while they finish what they are at: {pen, kind, cast, t}
var _due := {}
var _clock := 0.0
var _look := 0.0
var _next := FIRST
var _phase := 0
var _day := 0
## Pen (instance id) -> {uids, gone_at, day}
var _pens := {}
var _still := 0.0
var _stood_for := false
var _pass_again := 0.0
var _you_were := Vector3.INF


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "PenMoments"
	ranch = ranch_
	player = player_
	if not is_in_group(GROUP):
		add_to_group(GROUP)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day


static func row_of(kind: StringName) -> Array:
	return PAIRS.get(kind, ANY.get(kind, []))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _all_pens() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen != null and pen.has_method("body_for"):
			out.append(pen)
	return out


func _habits() -> Node3D:
	return ranch.call("pen_habits") if ranch.has_method("pen_habits") else null


## Nothing else is on: no scene, no game, no talk, no counter.
func _quiet() -> bool:
	return not Cinematic.is_playing() and (not ranch.has_method("_nothing_on") or bool(ranch.call("_nothing_on")))


func _physics_process(delta: float) -> void:
	_clock += delta
	if not now.is_empty():
		_go(delta)
	if player == null or not is_instance_valid(player):
		return
	var you := player.global_position
	_still = _still + delta if _you_were != Vector3.INF and _flat(you, _you_were) < 0.3 * delta else 0.0
	if _still <= 0.0:
		_stood_for = false
	var gone := (you - _you_were) / maxf(delta, 0.001) if _you_were != Vector3.INF else Vector3.ZERO
	_you_were = you
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	_mind(gone * Vector3(1, 0, 1))


## Two or three times a second: who is home, where you are, and what comes of it.
func _mind(your_speed: Vector3) -> void:
	var you := player.global_position
	if not now.is_empty() and now.kind != &"party" and not _quiet():
		stop()
	var pens := _all_pens()
	var hush: Array[Node3D] = []
	var near: Array[Node3D] = []
	# (After dark too, till their lamp is turned down: world/home_lamps.gd. Nothing at all went on in a pen for the 420 s of a night.)
	var ready := now.is_empty() and _quiet()
	var lamps: Node = ranch.call("home_lamps") if ranch.has_method("home_lamps") else null
	if _phase >= 3 and lamps == null:
		ready = false
	for pen in pens:
		var far := _flat(pen.global_position, you)
		var id := pen.get_instance_id()
		var uids: Array = (pen.call("ponies") as Array).map(func(i: Variant) -> StringName: return i.uid)
		if not _pens.has(id):
			_pens[id] = {"uids": uids, "gone_at": -GONE, "day": -1, "new": &"", "near_at": INF}
		var row: Dictionary = _pens[id]
		for u: StringName in uids:
			if not (row.uids as Array).has(u) and far < NEAR and uids.size() > 1:
				row["new"] = u
				row["new_at"] = _clock
		row.uids = uids
		if far > FAR:
			if row.gone_at == INF:
				row.gone_at = _clock
			row.near_at = INF
			continue
		if far > NEAR or uids.is_empty() or lamps != null and bool(lamps.call("dark", pen)):
			continue
		near.append(pen)
		row.near_at = minf(row.near_at, _clock)
		var sad := not grief(pen).is_empty()
		# Away: they keep still for you to come up to, for a little.
		var away: bool = row.day != _day or row.gone_at != INF and _clock - float(row.gone_at) >= GONE
		if sad or away and _clock - float(row.near_at) < 10.0:
			hush.append(pen)
		if not away and row.gone_at != INF:
			row.gone_at = INF
		if not ready or not now.is_empty():
			continue
		if row["new"] != &"":
			var her := pen.call("body_for", row["new"]) as Node3D
			if _clock - float(row.new_at) > 14.0 or not uids.has(row["new"]) or sad:
				row["new"] = &""
			elif _idle(her):
				if _meet(pen, her):
					row["new"] = &""
		elif sad:
			if far < HELLO_AT:
				_mind_grief(pen)
		elif away and far < HELLO_AT:
			row.gone_at = INF
			row.day = _day
			_hello(pen)
	var h := _habits()
	if not _due.is_empty() and is_instance_valid(_due.pen):
		hush.append(_due.pen)
	if h != null:
		h.set("quiet", hush)
	near = near.filter(func(p: Node3D) -> bool: return not hush.has(p))
	if not ready or not now.is_empty():
		return
	for pen in near:
		if _passing(pen, your_speed) or _standing(pen):
			return
	if not _due.is_empty():
		_try_due()
		return
	if near.is_empty():
		return
	_next -= 0.4
	if _next <= 0.0:
		_next = 3.0
		_choose(near)


## Is she about, with nothing else to do?
func _idle(p: Variant) -> bool:
	if not is_instance_valid(p) or not p.is_inside_tree() or p.is_queued_for_deletion() or not p.is_visible_in_tree():
		return false
	return not (bool(p.get(&"scene_hold")) or bool(p.get(&"posed")) or bool(p.call("is_held")) or bool(p.call("is_following")) or bool(p.call("is_leaving"))) \
		and not _at_her_own(p)


func _at_her_own(p: Node3D) -> bool:
	var h := _habits()
	return h != null and bool(h.call("busy", p))


func _bodies(pen: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for inst: Variant in pen.call("ponies"):
		var p: Variant = pen.call("body_for", inst.uid)
		if is_instance_valid(p) and p.is_inside_tree() and p.is_visible_in_tree():
			out.append(p)
	return out


static func id_of(p: Node3D) -> StringName:
	var d: Variant = p.call("get_data")
	return StringName(d.id) if d != null else &""


## Those of `who` in this pen, in that order; [] if one is not.
func _cast_of(pen: Node3D, who: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var all := _bodies(pen)
	for id: StringName in who:
		for p in all:
			if id_of(p) == id:
				out.append(p)
				break
	return out if out.size() == who.size() else ([] as Array[Node3D])


# --- whose turn it is ---------------------------------------------------------------------------------------------------

func _choose(pens: Array[Node3D]) -> void:
	var may: Array[Dictionary] = []
	for pen in pens:
		for kind: StringName in PAIRS:
			var cast := _cast_of(pen, PAIRS[kind][0])
			if not cast.is_empty():
				may.append({"pen": pen, "kind": kind, "cast": cast, "n": int(seen.get(kind, 0)) * 2})
		var all := _bodies(pen)
		if all.size() < 2:
			continue
		for kind: StringName in ANY:
			all.shuffle()
			may.append({"pen": pen, "kind": kind, "cast": [all[0], all[1]] as Array[Node3D], "n": int(seen.get(kind, 0)) * 3 + 1})
	# Never the same twice running. What was seen least comes first, and what only these two do before what anypony does.
	may = may.filter(func(d: Dictionary) -> bool: return d.kind != last)
	if may.is_empty():
		return
	may.shuffle()
	may.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n < b.n)
	_due = may[0]
	_due["t"] = _clock
	for prop: StringName in row_of(_due.kind)[4]:
		_ask(prop)
	_try_due()


func _ask(prop: StringName) -> void:
	var path := "res://assets/models/games/%s.glb" % prop
	if not ResourceLoader.has_cached(path):
		ReaderScript.ask(path)


func _there(prop: StringName) -> bool:
	return ReaderScript.status("res://assets/models/games/%s.glb" % prop) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


func _try_due() -> void:
	var d := _due
	if not is_instance_valid(d.pen) or _clock - float(d.t) > WAITS or _flat((d.pen as Node3D).global_position, player.global_position) > NEAR:
		_due = {}
		return
	for p: Variant in d.cast:
		if not is_instance_valid(p):
			_due = {}
			return
		if not _idle(p):
			return
	_due = {}
	if not begin(d.kind, d.pen, d.cast):
		# No room for it here just now: another one soon.
		seen[d.kind] = int(seen.get(d.kind, 0)) + 1


## The middle of a free place `r` wide in the pen, the nearer to those two the better; INF if there is none.
func room_for(pen: Node3D, cast: Array, r: float) -> Vector3:
	var mid := pen.global_position
	var others: Array[Vector3] = []
	var theirs := Vector3.ZERO
	for p: Variant in cast:
		theirs += (p as Node3D).global_position / float(cast.size())
	for p in _bodies(pen):
		if not cast.has(p):
			others.append(p.global_position)
	var best := Vector3.INF
	var least := INF
	for ring: float in [0.0, 0.7, 1.4]:
		if ring + r > INSIDE + 0.35:
			continue
		for k in (1 if ring == 0.0 else 8):
			var a := TAU * float(k) / 8.0
			var at := mid + Vector3(cos(a), 0, sin(a)) * ring
			if others.any(func(o: Vector3) -> bool: return _flat(o, at) < r + 0.55):
				continue
			var d := _flat(at, theirs)
			if d < least:
				least = d
				best = at
	return best


# --- one of them, from beginning to end ---------------------------------------------------------------------------------

func begin(kind: StringName, pen: Node3D, cast: Array, more := {}) -> bool:
	stop()
	var row := row_of(kind)
	var mid: Vector3 = more.get("mid", Vector3.INF)
	var aside: Array = []
	if not row.is_empty():
		mid = room_for(pen, cast, row[1])
		if mid == Vector3.INF:
			aside = _make_room(pen, cast, row[1])
			if aside.is_empty():
				return false
			mid = aside[0]
		for prop: StringName in row[4]:
			_ask(prop)
	elif mid == Vector3.INF:
		mid = pen.global_position
	var out := (player.global_position - mid) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.5 else Vector3.BACK
	var root := Node3D.new()
	root.name = "Moment_%s" % kind
	add_child(root)
	root.global_position = mid
	now = {"kind": kind, "pen": pen, "cast": cast.duplicate(), "t": 0.0, "on": row.is_empty(), "secs": row[2] if not row.is_empty() else YOU[kind],
		"mid": mid, "out": out, "side": Vector3(out.z, 0, -out.x), "acts": [], "did": {}, "root": root, "props": {}}
	now.merge(more)
	for i in cast.size():
		_hold(cast[i])
		var a := _act_of(cast[i], Vector3.INF)
		if not row.is_empty():
			a.goal = _spot(row[3][i].x, row[3][i].y)
		now.acts.append(a)
	if not aside.is_empty():
		_hold(aside[1])
		now.cast.append(aside[1])
		now.acts.append(_act_of(aside[1], aside[2]))
		now.acts[-1].look = mid
	if not row.is_empty():
		seen[kind] = int(seen.get(kind, 0)) + 1
		last = kind
	return true


func _hold(p: Node3D) -> void:
	p.set(&"scene_hold", true)
	p.set(&"posed", true)
	p.set(&"scene_pose", &"")


func _act_of(p: Node3D, goal: Vector3) -> Dictionary:
	return {"p": p, "goal": goal, "speed": 1.5, "look": Vector3.INF, "head": Vector3.INF, "v": 0.0, "steady": false, "pose": &""}


## Somepony stands in the middle of it: she steps aside and looks on. [the middle, she, where she goes], or [].
func _make_room(pen: Node3D, cast: Array, r: float) -> Array:
	for p in _bodies(pen):
		if cast.has(p) or not _idle(p):
			continue
		var mid := room_for(pen, cast + [p], r)
		if mid == Vector3.INF:
			continue
		var best := Vector3.INF
		for k in 12:
			var a := TAU * float(k) / 12.0
			var at := pen.global_position + Vector3(cos(a), 0, sin(a)) * 2.5
			if _flat(at, mid) > r + 0.55 and _open(pen, at, cast + [p]) \
					and (best == Vector3.INF or _flat(at, p.global_position) < _flat(best, p.global_position)):
				best = at
		if best != Vector3.INF:
			return [mid, p, best]
	return []


## A place in it: so far to the side, and so far toward you.
func _spot(x: float, z: float) -> Vector3:
	return (now.mid as Vector3) + (now.side as Vector3) * x + (now.out as Vector3) * z


## Somepony is wanted (said hi to, led out, sent): whatever she is in is over.
func let_go(p: Node3D) -> void:
	if not now.is_empty() and (now.cast as Array).any(func(q: Variant) -> bool: return is_instance_valid(q) and q == p):
		stop()
	if not _due.is_empty() and (_due.cast as Array).any(func(q: Variant) -> bool: return is_instance_valid(q) and q == p):
		_due = {}


func _broken() -> bool:
	if not is_instance_valid(now.pen) or not (now.pen as Node).is_inside_tree() or player == null or not is_instance_valid(player):
		return true
	# (A slumber party goes on into the night: that is what it is.)
	if _phase >= 3 and now.kind != &"party" or Cinematic.is_playing() or _flat((now.pen as Node3D).global_position, player.global_position) > FAR:
		return true
	for p: Variant in now.cast:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or not p.is_inside_tree() or not p.is_visible_in_tree():
			return true
		if bool(p.call("is_held")) or bool(p.call("is_following")) or bool(p.call("is_leaving")):
			return true
	return false


func _go(delta: float) -> void:
	if _broken():
		stop()
		return
	now.t += delta
	if not now.on:
		var here := true
		for a: Dictionary in now.acts:
			here = here and a.goal == Vector3.INF
			if a.goal == Vector3.INF and a.look == Vector3.INF:
				a.look = player.global_position
		for prop: StringName in row_of(now.kind)[4]:
			here = here and _there(prop)
		if here or now.t > PATIENCE:
			if not here and (now.acts as Array).any(func(a: Dictionary) -> bool: return a.goal != Vector3.INF and _flat((a.p as Node3D).global_position, a.goal) > 0.8):
				stop()
				return
			now.on = true
			now.t = 0.0
			# Made while they stand and look, out of sight, and shown when it is wanted.
			for prop: StringName in row_of(now.kind)[4]:
				var n := GameProps.make(prop)
				(now.root as Node3D).add_child(n)
				n.hide()
				now.props[prop] = n
	else:
		if now.t > float(now.secs):
			stop()
			return
		call(StringName("_do_" + String(now.kind)), float(now.t), delta)
	if now.is_empty():
		return
	for a: Dictionary in now.acts:
		_drive(a, delta)


## Give them all back, now.
func stop() -> void:
	if now.is_empty():
		return
	var m := now
	now = {}
	_next = randf_range(REST.x, REST.y)
	for a: Dictionary in m.acts:
		var p: Variant = a.p
		if not is_instance_valid(p):
			continue
		p.set(&"scene_hold", false)
		p.set(&"posed", false)
		p.set(&"scene_pose", &"")
		p.remove_meta(&"meant_to_touch")
		if a.get("wings", false):
			PonyWings.set_spread(p.get(&"visuals"), false)
		if a.get("said", false):
			Bark.hush(p)
		if a.get("lit", false):
			HornGlow.fade(p)
		_turn_head(p, Vector3.INF, 1.0)
		if not bool(p.call("is_held")):
			# (Mid-hop or flat on the ground: what she was acting is over, and her legs are her own.)
			p.set(&"_action", &"")
			p.set(&"_stood_still", false)
	if is_instance_valid(m.root):
		var root: Node3D = m.root
		if not root.is_inside_tree() or root.get_child_count() == 0:
			root.queue_free()
			return
		var tw := root.create_tween()
		tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(root.queue_free)


func end_all() -> void:
	stop()
	_due = {}


## Her walk, her turn and how she stands, for this tick.
func _drive(a: Dictionary, delta: float) -> void:
	var p: Node3D = a.p
	var vis := p.get(&"visuals") as Node3D
	var at := p.global_position
	var face := Vector3.ZERO
	if a.goal != Vector3.INF:
		var to := ((a.goal as Vector3) - at) * Vector3(1, 0, 1)
		var left := to.length()
		if left < 0.1 and not a.steady:
			a.goal = Vector3.INF
		else:
			var top: float = a.speed if a.steady else minf(a.speed, maxf(0.45, left * 3.0))
			a.v = move_toward(a.v, top, 9.0 * delta)
			face = to
			at += to.normalized() * minf(left, float(a.v) * delta)
			if p is CharacterBody3D:
				at += (BodySpaceScript.push_on(p) * Vector3(1, 0, 1)).limit_length(1.0) * delta
	else:
		a.v = move_toward(a.v, 0.0, 14.0 * delta)
		if a.look != Vector3.INF:
			face = ((a.look as Vector3) - at) * Vector3(1, 0, 1)
	var pen := now.pen as Node3D
	var off := at - pen.global_position
	at = pen.global_position + Vector3(clampf(off.x, -INSIDE, INSIDE), off.y, clampf(off.z, -INSIDE, INSIDE))
	if pen.has_method("_ground") and pen.get("ground_sampler") is Callable and (pen.get("ground_sampler") as Callable).is_valid():
		at.y = lerpf(p.global_position.y, float(pen.call("_ground", at.x, at.z)), minf(1.0, delta * 14.0))
	p.global_position = at
	if vis != null and face.length() > 0.05:
		vis.rotation.y = lerp_angle(vis.rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-8.0 * delta))
		p.set(&"_visual_yaw", vis.rotation.y)
	p.set(&"velocity", Vector3.ZERO)
	p.set(&"scene_pose", a.pose)
	if p.has_method("_update_animation"):
		p.call("_update_animation", float(a.v), delta, 0.0 if a.goal == Vector3.INF else -1.0)
	_turn_head(p, a.head, delta * 5.0)


## Her eyes, and then her head, to `at` (INF: back to nothing).
func _turn_head(p: Node3D, at: Vector3, step: float) -> void:
	if not p.has_method("_face_ref"):
		return
	var f := p.call("_face_ref") as Node
	if f == null:
		return
	f.set(&"gaze_at", at)
	if at != Vector3.INF:
		f.set(&"look_target", at)
	f.set(&"look_weight", move_toward(float(f.get(&"look_weight")), 0.0 if at == Vector3.INF else 0.85, step))


# --- small words for the scenes below ---------------------------------------------------------------------------------

## True once, the first time it is later than `t`.
func _once(t: float) -> bool:
	if now.t < t or now.did.has(t):
		return false
	now.did[t] = true
	return true


func _clip(i: int, clip: StringName) -> void:
	now.acts[i].p.call("play_action", clip)


func _face(i: int, face: StringName, secs: float) -> void:
	if now.acts[i].p.has_method("show_face"):
		now.acts[i].p.call("show_face", face, secs)


func _walk(i: int, to: Vector3, speed: float) -> void:
	now.acts[i].goal = to
	now.acts[i].speed = speed
	now.acts[i].steady = false
	now.acts[i].pose = &""


func _stay(i: int, pose: StringName = &"") -> void:
	now.acts[i].goal = Vector3.INF
	now.acts[i].steady = false
	now.acts[i].pose = pose


func _at(i: int) -> Vector3:
	return (now.acts[i].p as Node3D).global_position


func _eyes(i: int) -> Vector3:
	return _at(i) + Vector3(0, 1.15, 0)


func _yours() -> Vector3:
	return player.global_position + Vector3(0, 1.2, 0)


func _say(i: int, words: String, secs := 2.2) -> void:
	now.acts[i]["said"] = true
	Bark.pop(now.acts[i].p, words, secs)


func _still_acting(i: int) -> bool:
	var a: Variant = now.acts[i].p.get(&"_action")
	return a != null and StringName(a) != &""


func _sound(id: StringName, at: Vector3, db := 0.0) -> void:
	var so := get_node_or_null(^"/root/Sound")
	if so != null and so.has_method("play_at"):
		so.call("play_at", id, at, db)


## A thing of theirs comes out: `at` in the world.
func _show(prop: StringName, at: Vector3, size: float, yaw := 0.0) -> Node3D:
	var n: Node3D = now.props[prop]
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * 0.01
	n.show()
	n.create_tween().tween_property(n, "scale", Vector3.ONE * size, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


# --- PAIRS -----------------------------------------------------------------------------------------------------------------

## Maud goes for a walk. Pinkie goes with her, all the way round.
func _do_hop_round(t: float, _delta: float) -> void:
	if _once(0.0):
		_walk(1, _spot(0.95, 0.0), 0.42)
		_face(1, &"deadpan", 7.0)
		_face(0, &"laugh", 6.5)
	if t < 6.6:
		var ang := PI * 0.5 + 1.9 * t
		var r := 1.1
		now.acts[0].steady = true
		now.acts[0].speed = 2.7
		now.acts[0].goal = _at(1) + (now.side as Vector3) * cos(ang) * r + (now.out as Vector3) * sin(ang) * r
		if not _still_acting(0):
			_clip(0, &"hop")
	elif _once(6.6):
		_stay(1)
		_walk(0, _at(1) + (now.side as Vector3) * 1.35, 2.2)
	if t > 6.6:
		now.acts[0].look = _at(1)
		now.acts[1].look = _at(0)
	if _once(8.0):
		_face(1, &"deadpan_warm", 3.4)
		_say(1, "I'm having so much fun.", 2.4)
	if _once(9.7):
		_face(0, &"grin", 1.8)
		_clip(0, &"hop")


## Whatever Dash does, she does. Till Dash looks.
func _do_copycat(t: float, _delta: float) -> void:
	var you := player.global_position
	if t < 5.2:
		now.acts[0].look = you
		now.acts[1].look = you
		now.acts[1].head = _eyes(0)
	if _once(0.4):
		_clip(0, &"shake")
	if _once(1.3):
		_clip(1, &"shake")
	if _once(2.6):
		_clip(0, &"rear")
		_face(0, &"cocky", 2.0)
	if _once(3.6):
		_clip(1, &"rear")
		_face(1, &"cocky", 1.6)
	# Is somepony...? No. She is looking at the sky.
	if _once(5.2):
		now.acts[0].head = _eyes(1)
		_face(0, &"neutral", 1.4)
		now.acts[1].head = _eyes(1) - (now.side as Vector3) * 2.0 + Vector3(0, 1.6, 0)
		_face(1, &"shy", 1.6)
	if _once(6.7):
		now.acts[0].head = Vector3.INF
		now.acts[1].head = _eyes(0)
	if _once(7.2):
		_clip(0, &"hop")
	if _once(7.55):
		_clip(1, &"hop")
	if _once(8.1):
		now.acts[0].look = _at(1)
		now.acts[1].look = _at(0)
		_face(0, &"smug", 1.6)
		_face(1, &"oh", 1.4)
	if _once(9.6):
		# Come here, kid.
		_walk(0, _at(1) + (now.side as Vector3) * 0.62, 1.2)
		# (Chin on her head: they are to touch, and systems/watch/rule_overlap.gd is told so.)
		(now.acts[0].p as Node3D).set_meta(&"meant_to_touch", now.acts[1].p)
		now.acts[1].look = you
	if t > 9.7 and now.acts[0].goal == Vector3.INF and _once(9.7):
		now.acts[0].look = _at(0) + (you - _at(1)) * Vector3(1, 0, 1)
		_stay(0, &"sit")
		_stay(1, &"sit")
		now.acts[1].head = Vector3.INF
		_face(0, &"happy", 5.0)
		_face(1, &"happy", 5.0)
		var vis: Variant = now.acts[0].p.get(&"visuals")
		if vis is Node3D and PonyWings.can_spread(vis):
			PonyWings.set_spread(vis, true)
			now.acts[0]["wings"] = true


## Not speaking. Each looks round when the other does not; then both do.
func _do_sulk(t: float, _delta: float) -> void:
	if _once(0.0):
		for i in 2:
			_stay(i, &"sit")
			now.acts[i].look = _at(i) + (now.side as Vector3) * (2.4 if i == 0 else -2.4) + (now.out as Vector3) * 1.7
			_face(i, [&"angry", &"sad"][i], 5.4)
	if _once(2.0):
		now.acts[0].head = _eyes(1)
	if _once(3.1):
		now.acts[0].head = Vector3.INF
	if _once(3.7):
		now.acts[1].head = _eyes(0)
	if _once(4.8):
		now.acts[1].head = Vector3.INF
	if _once(5.6):
		for i in 2:
			now.acts[i].head = _eyes(1 - i)
			_face(i, &"oh", 0.9)
	if _once(6.4):
		for i in 2:
			now.acts[i].head = Vector3.INF
			_face(i, &"angry", 1.2)
	if _once(7.8):
		for i in 2:
			_stay(i)
			now.acts[i].look = _at(1 - i)
			now.acts[i].head = _eyes(1 - i)
			_face(i, &"laugh", 2.6)
	if _once(8.8):
		_clip(1, &"hop")
	if _once(10.6):
		for i in 2:
			now.acts[i].look = _at(i) + (now.out as Vector3) * 3.0
			now.acts[i].head = Vector3.INF
			_stay(i, &"lie")
			_face(i, &"happy", 4.0)


## He explains it to her. All of it.
func _do_muffin(t: float, _delta: float) -> void:
	if _once(0.0):
		_stay(0, &"sit")
	if t < 5.4:
		now.acts[0].look = _spot(0.0, -0.65)
		now.acts[0].head = _eyes(1)
		if now.acts[1].goal == Vector3.INF:
			var way: int = now.get("way", 0)
			now["way"] = way + 1
			_walk(1, _spot(0.95 if way % 2 == 0 else -0.95, -0.65), 0.95)
		if _once(0.2):
			_face(1, &"determined", 5.0)
		if _once(2.4):
			_face(0, &"dazed", 2.4)
	if _once(5.4):
		_stay(0)
		_show(&"muffin", _spot(0.0, 0.0), 1.6)
	if _once(6.0):
		_face(0, &"grin", 2.6)
		_say(0, "Muffin?", 1.8)
	if _once(6.6):
		_stay(1)
		now.acts[1].look = _spot(0.0, 0.0)
		now.acts[1].head = _spot(0.0, 0.0)
		_face(1, &"oh", 1.2)
	if _once(7.8):
		_walk(1, _spot(0.0, -0.95), 1.0)
		now.acts[1].head = Vector3.INF
		now.acts[0].head = Vector3.INF
	if t > 7.9:
		for i in 2:
			if now.acts[i].goal == Vector3.INF:
				now.acts[i].look = _spot(0.0, 0.0)
				if t > 9.2 and t < 13.2:
					now.acts[i].pose = &"graze"
	for k in 3:
		if _once(10.2 + float(k)):
			var n: Node3D = now.props[&"muffin"]
			n.create_tween().tween_property(n, "scale", Vector3.ONE * maxf(0.01, 1.6 * (0.66 - 0.33 * float(k))), 0.18)
	if _once(13.2):
		for i in 2:
			_stay(i)
			now.acts[i].head = _eyes(1 - i)
			_face(i, &"happy", 2.0)


## They have tracked her down at last.
func _do_found_me(t: float, delta: float) -> void:
	var fly: Node3D = now.props[&"dragonfly"]
	if _once(0.0):
		for i in 2:
			_stay(i, &"sit")
			now.acts[i].look = _at(i) + (now.out as Vector3) * 3.0
			_face(i, &"happy", 2.2)
	if _once(1.6):
		_show(&"dragonfly", _spot(2.4, 1.5) + Vector3(0, 1.9, 0), 1.0)
	if t > 1.6 and t < 10.4:
		# In from the side, up to her nose; then it sits in the air before Lyra.
		var to := _spot(0.5, 1.15) + Vector3(0, 1.05, 0) if t < 4.6 else _spot(-0.5, 1.2) + Vector3(0, 1.15, 0)
		to += Vector3(sin(t * 2.3) * 0.12, sin(t * 3.7) * 0.07, cos(t * 1.9) * 0.1)
		fly.global_position = fly.global_position.lerp(to, 1.0 - exp(-2.2 * delta))
		fly.rotation.y = atan2(-(now.out as Vector3).x, -(now.out as Vector3).z) + PI + sin(t * 1.3) * 0.3
	if _once(2.6):
		now.acts[0].head = fly.global_position
		_face(0, &"worried", 1.2)
	if _once(3.9):
		_stay(0)
		_clip(0, &"startle")
		_face(0, &"oh", 2.4)
		_say(0, "IT FOUND ME!", 1.8)
	if _once(4.7):
		_walk(0, _spot(0.45, -1.05), 3.2)
	if t > 4.8 and t < 5.6 and now.acts[0].goal == Vector3.INF and _once(4.8):
		_walk(0, _spot(-0.5, -1.05), 3.2)
	if t > 5.6 and t < 10.4 and now.acts[0].goal == Vector3.INF:
		now.acts[0].look = _at(1)
		now.acts[0].pose = &"cower"
		now.acts[0].head = Vector3.INF
	if _once(5.4):
		now.acts[1].head = fly.global_position
		_face(1, &"neutral", 2.0)
	# She looks at it, and she looks at you.
	if _once(7.4):
		now.acts[1].head = _yours()
		_face(1, &"deadpan", 2.6)
	if _once(10.4):
		var tw := fly.create_tween().set_parallel()
		tw.tween_property(fly, "global_position", fly.global_position + (now.side as Vector3) * -3.0 + Vector3(0, 3.2, 0), 1.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(fly, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.9)
		now.acts[1].head = Vector3.INF
	if _once(11.4):
		_walk(0, _spot(0.55, -0.6), 0.9)
		_face(0, &"shy", 3.4)
		_face(1, &"laugh", 2.4)
	if t > 11.5 and now.acts[0].goal == Vector3.INF:
		if _once(11.5):
			_walk(0, _spot(0.5, 0.0), 0.9)
		else:
			now.acts[0].look = _at(0) + (now.out as Vector3) * 3.0
			now.acts[0].pose = &"sit"


## The Peat and Growerful Triskie.
func _do_triskie(t: float, _delta: float) -> void:
	if t < 4.4:
		now.acts[0].look = player.global_position
		now.acts[1].look = _at(0)
	if _once(0.3):
		_clip(0, &"rear")
		_face(0, &"cocky", 1.8)
		HornGlow.cast(now.acts[0].p, 1.0)
		now.acts[0]["lit"] = true
		Critters.sparks(now.root, _at(0) + Vector3(0, 1.7, 0), 9, 1.1, 11)
	if _once(2.2):
		_face(0, &"dazed", 1.8)
		_say(0, "Peat and Growerful Triskie!", 2.0)
	if _once(4.1):
		_stay(0, &"sleep")
		_face(0, &"asleep", 3.4)
	if _once(4.4):
		_sound(&"hoof_dirt", _at(0), 5.0)
		_clip(1, &"startle")
	# A wink for you: all of this is in the act.
	if _once(5.3):
		now.acts[1].head = _yours()
		_face(1, &"smug", 1.2)
	if _once(6.3):
		now.acts[1].head = Vector3.INF
		_walk(1, _at(0) - (now.side as Vector3) * 0.85, 1.3)
	if t > 6.4 and t < 9.0 and now.acts[1].goal == Vector3.INF:
		now.acts[1].look = _at(0)
	if _once(7.3):
		_clip(1, &"nod")
	if _once(8.0):
		_stay(0)
		_face(0, &"worried", 1.2)
		now.acts[0].look = _at(1)
	if _once(9.4):
		for i in 2:
			now.acts[i].look = _at(i) + (now.out as Vector3) * 3.0
			_face(i, &"grin", 3.6)
	if _once(10.4):
		for i in 2:
			_clip(i, &"nod")
		Critters.sparks(now.root, (_at(0) + _at(1)) * 0.5 + Vector3(0, 1.8, 0), 12, 1.3, 23)
	if _once(12.0):
		_clip(0, &"hop")


# --- ANY TWO ---------------------------------------------------------------------------------------------------------------

## Round and round, till the one behind goes the other way.
func _do_chase(t: float, delta: float) -> void:
	var r := 1.35
	if _once(0.0):
		now["ang"] = [0.0, -1.25]
		now["way"] = [1.0, 1.0]
		_face(0, &"grin", 5.0)
		_face(1, &"determined", 4.4)
	var run := t < 5.6 or t > 7.0 and t < 9.4
	if _once(4.2):
		now["way"] = [1.0, -1.0]
	# Oh.
	if t > 4.4 and t < 7.0 and (t >= 5.6 or _flat(_at(0), _at(1)) < 1.55) and not now.get("met", false):
		now["met"] = true
		for i in 2:
			_stay(i)
			_clip(i, &"startle")
	if now.get("met", false) and t < 7.0:
		run = false
		for i in 2:
			now.acts[i].look = _at(1 - i)
	if _once(7.0):
		now["way"] = [-1.0, -1.0]
		_face(0, &"determined", 2.4)
		_face(1, &"laugh", 2.4)
	if run:
		for i in 2:
			var here := _at(i) - (now.mid as Vector3)
			var ang := atan2(here.dot(now.out), here.dot(now.side))
			ang += float(now.way[i]) * 0.75
			now.acts[i].steady = true
			now.acts[i].speed = 3.1 if i == 0 else 3.3 if t < 4.2 else 2.7
			now.acts[i].goal = _spot(cos(ang) * r, sin(ang) * r)
		now["dust"] = float(now.get("dust", 0.0)) - delta
		if now.dust <= 0.0:
			now["dust"] = 0.24
			_sound(&"hoof_dirt", _at(int(t * 4.0) % 2), -4.0)
	if t >= 9.4:
		if _once(9.4):
			for i in 2:
				_stay(i)
				_face(i, &"laugh", 1.8)
		for i in 2:
			now.acts[i].look = _at(1 - i)


func _do_side(_t: float, _delta: float) -> void:
	if _once(0.0):
		for i in 2:
			now.acts[i].look = _at(i) + (now.out as Vector3) * 3.0
			_face(i, &"happy", 15.0)
	if _once(0.5):
		_stay(0, &"lie")
	if _once(1.5):
		_stay(1, &"lie")
	if _once(5.0):
		now.acts[1].head = _eyes(0) - Vector3(0, 0.45, 0)
	if _once(6.2):
		now.acts[0].head = _eyes(1) - Vector3(0, 0.45, 0)
	if _once(8.6):
		now.acts[0].head = Vector3.INF
		now.acts[1].head = Vector3.INF
	if _once(9.6):
		now.acts[0].pose = &"sleep"
		_face(0, &"asleep", 8.0)
	# (She looks whether you saw.)
	if _once(12.0):
		now.acts[1].head = _yours()


## One trough. It is nearer to her. Now it is nearer to HER.
func _do_trough(t: float, _delta: float) -> void:
	var tub: Node3D = now.props[&"ap_trough"]
	if _once(0.0):
		_show(&"ap_trough", now.mid, 0.6, atan2(-(now.side as Vector3).z, (now.side as Vector3).x))
	for i in 2:
		now.acts[i].look = now.mid
	if _once(0.8):
		now.acts[0].pose = &"graze"
		now.acts[1].pose = &"graze"
	for k in 4:
		if _once(3.4 + 1.3 * float(k)):
			var who := (k + 1) % 2
			var z: float = [-0.16, 0.16, -0.2, 0.0][k]
			tub.create_tween().tween_property(tub, "global_position", (now.mid as Vector3) + (now.out as Vector3) * z, 0.3).set_trans(Tween.TRANS_QUAD)
			_sound(&"hoof_wood", now.mid, -5.0)
			if k < 3:
				now.acts[1 - who].pose = &""
				now.acts[1 - who].head = _eyes(who)
				now.acts[who].pose = &"graze"
				now.acts[who].head = Vector3.INF
	if _once(8.4):
		for i in 2:
			now.acts[i].pose = &""
			now.acts[i].head = _eyes(1 - i)
			_face(i, &"laugh", 1.7)
	if t > 10.0 and _once(10.0):
		for i in 2:
			now.acts[i].pose = &"graze"
			now.acts[i].head = Vector3.INF


# --- YOU ---------------------------------------------------------------------------------------------------------------------

## Those free in this pen, the nearest to you first.
func _free_ones(pen: Node3D, most: int) -> Array[Node3D]:
	var out := _bodies(pen).filter(func(p: Node3D) -> bool: return _idle(p))
	var you := player.global_position
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _flat(a.global_position, you) < _flat(b.global_position, you))
	return out.slice(0, most)


## At the rails, as near to you as she can come.
func _rail(pen: Node3D, x := 0.0) -> Vector3:
	var off := (player.global_position - pen.global_position) * Vector3(1, 0, 1)
	var side := Vector3(off.z, 0, -off.x).normalized() * x
	return pen.global_position + Vector3(clampf(off.x, -2.45, 2.45), 0, clampf(off.z, -2.45, 2.45)) + side


## Is the way to there clear of the others?
func _open(pen: Node3D, at: Vector3, but: Array) -> bool:
	return not _bodies(pen).any(func(p: Node3D) -> bool: return not but.has(p) and _flat(p.global_position, at) < 0.95)


func _hello(pen: Node3D) -> void:
	var cast := _free_ones(pen, 3)
	if not cast.is_empty():
		begin(&"hello", pen, cast)


func _do_hello(_t: float, _delta: float) -> void:
	for i in now.acts.size():
		now.acts[i].look = player.global_position
		if _once(0.15 + 0.32 * float(i)):
			now.acts[i].head = _yours()
			_face(i, &"grin", 3.6)
			_clip(i, &"hop")
	if _once(1.5) and _open(now.pen, _rail(now.pen), now.cast):
		_walk(0, _rail(now.pen), 2.0)
	if _once(3.4):
		_clip(0, &"nod")


## A new one: whoever knows her (or whoever is nearest) goes up to her, and the rest look round.
func _meet(pen: Node3D, her: Node3D) -> bool:
	var rest := _free_ones(pen, 8).filter(func(p: Node3D) -> bool: return p != her)
	if rest.is_empty():
		return false
	var first: Node3D = rest[0]
	var friends := false
	for p: Node3D in rest:
		if knows(id_of(p), id_of(her)):
			first = p
			friends = true
			break
		if _flat(p.global_position, her.global_position) < _flat(first.global_position, her.global_position):
			first = p
	for p: Node3D in rest:
		if p != first and p.has_method("heed"):
			p.call("heed", her.global_position, 3.5)
	return begin(&"meet", pen, [her, first], {"friends": friends})


## Do these two have something together, here or at their own things?
func knows(a: StringName, b: StringName) -> bool:
	for kind: StringName in PAIRS:
		if (PAIRS[kind][0] as Array).has(a) and (PAIRS[kind][0] as Array).has(b) and a != b:
			return true
	var h := _habits()
	return h != null and (h.call("friend_of", a) as Array).has(b)


func _do_meet(_t: float, _delta: float) -> void:
	if _once(0.0):
		var way := (_at(1) - _at(0)) * Vector3(1, 0, 1)
		way = way.normalized() if way.length() > 0.3 else now.out
		_walk(1, _at(0) + way * 1.45, 2.6 if now.friends else 1.3)
		_face(0, &"grin" if now.friends else &"shy", 2.4)
	now.acts[0].look = _at(1)
	now.acts[1].look = _at(0)
	if _once(1.7):
		if now.friends:
			_clip(0, &"hop")
			_clip(1, &"hop")
		else:
			_clip(1, &"nod")
		_face(1, &"happy", 3.0)
	if _once(3.0):
		_clip(0, &"hop" if now.friends else &"nod")
		_face(0, &"happy", 2.4)


## Which of these comes now: not the one that came last.
func _turn_of(all: Array[StringName], what: StringName) -> StringName:
	var may := all.filter(func(k: StringName) -> bool: return k != _last_you.get(what, &""))
	var k: StringName = may[randi() % may.size()]
	_last_you[what] = k
	return k


## You go by the rails at a gallop.
func _passing(pen: Node3D, v: Vector3) -> bool:
	if v.length() < GALLOP or _clock < _pass_again:
		return false
	var off := player.global_position - pen.global_position
	var along_x := absf(off.z) > absf(off.x)
	var gap := maxf(absf(off.x), absf(off.z)) - 3.9
	if gap < 0.2 or gap > 4.5 or minf(absf(off.x), absf(off.z)) > 5.5 or absf(v.x if along_x else v.z) < v.length() * 0.75:
		return false
	var cast := _free_ones(pen, 8)
	if cast.is_empty():
		return false
	_pass_again = _clock + 20.0
	if _turn_of(PASSING, &"pass") == &"heads":
		for p in cast:
			if p.has_method("heed"):
				p.call("heed", player.global_position + v * 0.7, 1.6)
		return true
	# Whoever cannot let anypony go by, before whoever is nearest.
	for p in cast:
		if id_of(p) in [&"rainbowdash", &"scootaloo", &"applejack", &"spitfire", &"lightningdust"]:
			cast[0] = p
			break
	var to := v.normalized()
	return begin(&"race", pen, [cast[0]], {"way": Vector3(signf(to.x), 0, 0) if along_x else Vector3(0, 0, signf(to.z)),
		"rail": Vector3(0, 0, signf(off.z) * 2.5) if along_x else Vector3(signf(off.x) * 2.5, 0, 0)})


func _do_race(t: float, _delta: float) -> void:
	var pen := now.pen as Node3D
	var off := player.global_position - pen.global_position
	var way: Vector3 = now.way
	if not now.get("over", false):
		var on := clampf(off.dot(way) + 0.9, -2.5, 2.5)
		now.acts[0].steady = true
		now.acts[0].speed = 5.4
		now.acts[0].goal = pen.global_position + (now.rail as Vector3) + way * on
		if _once(0.0):
			_face(0, &"determined", 2.0)
		if on >= 2.45 and _flat(_at(0), now.acts[0].goal) < 0.35 or t > 2.6:
			now["over"] = true
			now.secs = t + 2.4
			now["t0"] = t
			_stay(0)
	else:
		now.acts[0].look = player.global_position
		if t > float(now.t0) + 0.5 and _once(0.001):
			_clip(0, &"hop")
			_face(0, &"grin", 2.0)



## A strip of cloth on the rail (world/home_knots.gd): she ties it; or it slips, and she does it over. Another comes to look.
func _do_knot(_t: float, _delta: float) -> void:
	var spot: Vector3 = now.spot
	var off := (spot - (now.pen as Node3D).global_position) * Vector3(1, 0, 1)
	if _once(0.0):
		_walk(0, (now.pen as Node3D).global_position + Vector3(clampf(off.x, -2.6, 2.6), 0, clampf(off.z, -2.6, 2.6)), 1.5)
	if now.acts[0].goal != Vector3.INF:
		if now.t > 4.5:
			stop()
		return
	now.acts[0].look = spot
	now.acts[0].head = spot
	if not now.did.has("there"):
		now.did["there"] = now.t
	var t: float = now.t - float(now.did.there)
	var tied := 2.6 if now.slips else 1.1
	if _later(0.1, t, "one"):
		_clip(0, &"nod")
	if now.slips and _later(1.2, t, "slip"):
		_face(0, &"oh", 0.9)
	if now.slips and _later(1.7, t, "two"):
		_clip(0, &"nod")
	if _later(tied, t, "tied"):
		(now.tie as Callable).call()
		SceneSound.play(self, &"rope_strain", -16.0)
		_face(0, &"happy", 2.4)
		if now.acts.size() > 1:
			now.acts[1].look = spot
			now.acts[1].head = spot
			_face(1, &"grin", 2.0)
	if _later(tied + 0.7, t, "glad"):
		now.acts[0].look = player.global_position
		now.acts[0].head = _yours()
		_clip(0, &"hop")
	if t > tied + 2.2:
		stop()



## PASS IT ON (world/home_pass.gd says what they do; here they are only held).
func _do_pass(_t: float, _delta: float) -> void:
	pass


## Twilight's slumber party (world/home_slumber.gd): the same.
func _do_party(_t: float, _delta: float) -> void:
	pass


## You stand about.
func _standing(pen: Node3D) -> bool:
	if _still < STILL or _stood_for or _flat(pen.global_position, player.global_position) > 8.0 or Bark.talk_left() > 0.0:
		return false
	var cast := _free_ones(pen, 2)
	if cast.is_empty():
		return false
	var kind := _turn_of(STANDING, &"stand")
	if kind == &"two_look" and cast.size() < 2:
		kind = &"sit_by"
	if not _open(pen, _rail(pen), cast):
		return false
	_stood_for = true
	return begin(kind, pen, cast if kind == &"two_look" else [cast[0]])


func _come_up(i: int, x: float) -> bool:
	if _once(float(i) * 0.5):
		_walk(i, _rail(now.pen, x), 1.0)
	if now.acts[i].goal != Vector3.INF:
		return false
	now.acts[i].look = player.global_position
	now.acts[i].head = _yours()
	return now.t > float(i) * 0.5 + 0.1


func _off_you_go() -> bool:
	# (You walk on: so do they.)
	if _flat(player.global_position, (now.pen as Node3D).global_position) > 9.5:
		stop()
		return true
	return false


func _do_sit_by(_t: float, _delta: float) -> void:
	if _off_you_go():
		return
	if _come_up(0, 0.0):
		now.acts[0].pose = &"sit"
		_face(0, &"happy", 0.6)


func _do_lie_by(t: float, _delta: float) -> void:
	if _off_you_go():
		return
	if _come_up(0, 0.0):
		now.acts[0].pose = &"lie"
		if t > 7.0:
			now.acts[0].pose = &"sleep"
			now.acts[0].head = Vector3.INF
			_face(0, &"asleep", 0.6)


## Two of them, and they look at you, and at each other. You are not doing anything.
func _do_two_look(t: float, _delta: float) -> void:
	if _off_you_go():
		return
	for i in 2:
		_come_up(i, 0.5 if i == 0 else -0.5)
	if t > 4.0 and t < 5.4:
		for i in 2:
			now.acts[i].head = _eyes(1 - i)
		if _once(4.0):
			_face(0, &"oh", 1.2)
			_face(1, &"deadpan", 1.4)


# --- AFTER ONE IS SENT ---------------------------------------------------------------------------------------------------------

func _story() -> Object:
	return ranch.call("get_story") if ranch.has_method("get_story") else null


func _slot(pen: Node3D) -> String:
	return String(pen.get(&"slot_id"))


## She is on her way (ranch.gd deliver_pony), and was standing in this pen a moment ago.
func note_sent(pen: Node3D, uid: StringName) -> void:
	var her := pen.call("body_for", uid) as Node3D
	var story := _story()
	if her == null or story == null:
		return
	let_go(her)
	var patch: Vector3 = her.get(&"pen_patch")
	var at := (patch if patch != Vector3.INF else her.global_position) - pen.global_position
	var all: Dictionary = (story.call("get_var", VAR, {}) as Dictionary).duplicate(true)
	all[_slot(pen)] = {"day": _day, "id": String(id_of(her)), "x": at.x, "z": at.z, "road": false, "half": false}
	story.call("set_var", VAR, all)


## What there is to miss in this pen today, or {}. The day she went, and the dawn after.
func grief(pen: Node3D) -> Dictionary:
	var story := _story()
	if story == null:
		return {}
	var all: Variant = story.call("get_var", VAR, {})
	var row: Variant = (all as Dictionary).get(_slot(pen)) if all is Dictionary else null
	if not row is Dictionary:
		return {}
	var since := _day - int(row.day)
	return row if since == 0 or since == 1 and _phase == 0 else {}


func _grieved(pen: Node3D, what: String) -> void:
	var story := _story()
	var all: Dictionary = (story.call("get_var", VAR, {}) as Dictionary).duplicate(true)
	if all.has(_slot(pen)):
		all[_slot(pen)][what] = true
		story.call("set_var", VAR, all)


var _road_at := -INF


func _mind_grief(pen: Node3D) -> void:
	var row := grief(pen)
	var cast := _free_ones(pen, 3)
	if cast.is_empty():
		return
	if not bool(row.road):
		if begin(&"look_road", pen, cast):
			_grieved(pen, "road")
			_road_at = _clock
		return
	if bool(row.half) or _clock - _road_at < 14.0:
		return
	# Whoever had something with her; else whoever stood next to her.
	var gone := StringName(row.id)
	var spot := pen.global_position + Vector3(float(row.x), 0, float(row.z)).limit_length(2.0)
	cast.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		var ka := knows(id_of(a), gone)
		var kb := knows(id_of(b), gone)
		return ka if ka != kb else _flat(a.global_position, spot) < _flat(b.global_position, spot))
	var hers := id_of(cast[0]) == &"derpyhooves"
	if hers:
		_ask(&"muffin")
	if begin(&"half", pen, [cast[0]], {"mid": spot, "muffin": hers}):
		_grieved(pen, "half")


## Up come their heads. It is you. Is she behind you?
func _do_look_road(_t: float, _delta: float) -> void:
	var road: Vector3 = ranch.call("crate_position") if ranch.has_method("crate_position") else player.global_position + (now.out as Vector3) * 20.0
	for i in now.acts.size():
		if _once(0.2 + 0.4 * float(i)):
			now.acts[i].look = player.global_position
			now.acts[i].head = _yours()
			_face(i, &"happy", 1.6)
		if _once(2.21 + 0.3 * float(i)):
			now.acts[i].look = road
			now.acts[i].head = road + Vector3(0, 1.0, 0)
			_face(i, &"neutral", 4.0)
		if _once(5.63 + 0.5 * float(i)):
			now.acts[i].look = player.global_position
			now.acts[i].head = Vector3.INF
			now.acts[i].pose = &"lie"


## She begins it, the way it always begins. It takes two.
func _do_half(t: float, _delta: float) -> void:
	var spot: Vector3 = now.mid
	if _once(0.0):
		var from := (_at(0) - spot) * Vector3(1, 0, 1)
		from = from.normalized() if from.length() > 0.2 else now.side
		# On whichever side of it there is room.
		var best: Vector3 = from
		for k in 8:
			var d := from.rotated(Vector3.UP, TAU * float(k) / 8.0)
			var at := spot + d * 1.0
			if _flat(at, (now.pen as Node3D).global_position) < 2.7 and _open(now.pen, at, now.cast):
				best = d
				break
		now["by"] = spot + best * 1.0
		_walk(0, now.by, 1.0)
		now.acts[0].look = spot
	if now.acts[0].goal != Vector3.INF and not now.has("came"):
		if t > 7.0:
			stop()
		return
	if not now.has("came"):
		now["came"] = t
	var s := t - float(now.came)
	if _later(s, 0.6, "nod"):
		if now.muffin and _there(&"muffin"):
			var n := GameProps.make(&"muffin")
			(now.root as Node3D).add_child(n)
			now.props[&"muffin"] = n
			_show(&"muffin", spot, 1.6)
			_face(0, &"grin", 1.8)
		else:
			_clip(0, &"hop")
			_face(0, &"grin", 1.6)
	if s > 2.6 and not now.muffin:
		# Off she goes; and she looks round for who is behind her.
		if _later(s, 2.6, "off"):
			var pen := now.pen as Node3D
			var away := ((now.by as Vector3) - spot).rotated(Vector3.UP, 1.1).normalized() * 1.5
			var to: Vector3 = (now.by as Vector3) + away
			if _flat(to, pen.global_position) > 2.6 or not _open(pen, to, now.cast):
				to = pen.global_position.lerp(now.by, 0.35)
			_walk(0, to, 2.6)
		if _later(s, 4.6, "round"):
			now.acts[0].look = spot
			_face(0, &"neutral", 5.0)
		if _later(s, 8.4, "back"):
			_walk(0, now.by, 0.5)
	# And then she lies down next to it, and leaves the room.
	if s > (6.5 if now.muffin else 9.0) and now.acts[0].goal == Vector3.INF:
		if _later(s, 0.0, "down"):
			now.acts[0].look = _at(0) + (now.out as Vector3) * 3.0
			_face(0, &"neutral", 30.0)
		now.acts[0].pose = &"lie"
		if s > 17.0:
			now.acts[0].head = spot + Vector3(0, 0.4, 0)


func _later(s: float, at: float, what: String) -> bool:
	if s < at or now.did.has(what):
		return false
	now.did[what] = true
	return true
