extends "res://char_games/char_game.gd"
## FLITTER: dragonflies (three of them are her mark). Run through the cattails and the three
## sitting there fall in behind you, nose to tail, so you tow a ribbon of them that gets longer
## and longer, and winds everywhere you have been. Run into your own ribbon and the end of it
## breaks off (soft fail); hop over it and it is fine. When it is long enough its last three turn
## gold: loop round, catch your own tail, and the ring of them picks you up off the grass.
## SHOW: she does it. No button: run, and hop.

const R := 5.4
const GAP := 0.5
const HIGH := 0.55
const NECK := 7
const GOLD := Color(1.0, 0.82, 0.3)
const TEAL := Color(0.45, 0.95, 0.85)
## Hop here. (Teal is "run through it", gold is "catch it".)
const HOP := Color(1.0, 0.24, 0.12)

var c := Vector3.ZERO
var goal := 21
var bite := 0.42
var lose := 3
## One per clump of cattails: {"at", "node", "flies", "cue"}
var perches: Array[Dictionary] = []
## The ribbon, first behind the leader first: {"node", "wl", "wr", "p"}
var train: Array[Dictionary] = []
## Broken off or sent home: {"fly", "to", "t", "perch"}
var loose: Array[Dictionary] = []
## Where the leader has been, newest first, a point every STEP metres.
const STEP := 0.12
var trail: Array[Vector3] = []
var leader: Node3D
var closing := false
var seat := Vector3.ZERO
var _built := false
var _demo := 0
var _safe := 0.0
var _lift := -1.0
var _ring := 0.0
var _hop_cue: Decal


func begin() -> void:
	timeout = 32.0
	show_seconds = 6.2
	goal = by_tier(27, 30, 33)
	bite = by_tier(0.38, 0.44, 0.48)


func arena_size() -> float:
	return R + 0.8


## (Your own ribbon is behind you as often as before you.)
func stands_back() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))
	_fly(delta)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	leader = pony
	c = arena(arena_size())
	var a0 := atan2(player.global_position.z - c.z, player.global_position.x - c.x)
	var taken: Array[Vector3] = []
	for k in 8:
		var out := (R - 0.3) if k < 6 else 1.7
		var a := a0 + 0.5 + TAU * k / 6.0 if k < 6 else a0 + PI * (k - 6)
		var at := open_spot(c + Vector3(cos(a), 0, sin(a)) * out, 0.7, 3.0, taken, 2.2)
		taken.append(at)
		var n := model(&"cattail", at, 0.9)
		n.rotation.y = k * 1.7
		perches.append({"at": at, "node": n, "flies": [], "cue": null})
	seat = open_spot(c - Vector3(cos(a0), 0, sin(a0)) * (R + 2.0), 0.8, 3.0)
	_settle(perches[2])
	_settle(perches[4])
	_hop_cue = ground_cue(c, HOP, 1.15, 2.4)
	_hop_cue.visible = false


## Three dragonflies come down on a clump, and the grass under it lights.
func _settle(p: Dictionary) -> void:
	var at: Vector3 = p["at"]
	for k in 3:
		var f := _new_fly(at + Vector3(randf_range(-2, 2), 4.0 + k * 0.5, randf_range(-2, 2)))
		(p["flies"] as Array).append(f)
	if p["cue"] == null:
		p["cue"] = ground_cue(at, TEAL, 1.05, 1.8)
	(p["cue"] as Node3D).visible = true


func _new_fly(at: Vector3) -> Dictionary:
	var n := model(&"dragonfly", at, 1.0)
	return {"node": n, "wl": n.find_child("WingL", true, false), "wr": n.find_child("WingR", true, false),
		"beat": randf() * TAU}


## Off its clump, onto the end of the ribbon.
func _join(p: Dictionary) -> void:
	for f in p["flies"]:
		train.append(f)
	p["flies"] = []
	(p["cue"] as Node3D).visible = false
	var at: Vector3 = p["at"]
	var n: Node3D = p["node"]
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:z", 0.35, 0.08)
	tw.tween_property(n, "rotation:z", -0.2, 0.14)
	tw.tween_property(n, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	puff(at + Vector3(0, 0.9, 0), 1.3, Color(TEAL, 0.7), 0.6, 0.45)
	sound(StringName("dig_gem_%d" % clampi(train.size() / 3, 1, 9)), at)


## The next clump: not the one you stand at, and best across your own ribbon.
func _next_perch() -> void:
	var from := leader.global_position
	var best: Dictionary = {}
	var score := -INF
	for p in perches:
		if not (p["flies"] as Array).is_empty():
			continue
		var at: Vector3 = p["at"]
		var d := flat(at, from)
		var v := randf() * 1.5 + minf(d, 6.0) * 0.6 - (6.0 if d < 3.0 else 0.0)
		for i in range(NECK, train.size(), 2):
			var q: Vector3 = (train[i]["node"] as Node3D).global_position
			var s := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(from.x, from.z), Vector2(at.x, at.z))
			if s.distance_to(Vector2(q.x, q.z)) < 0.6:
				v += 1.6
				break
		if v > score:
			score = v
			best = p
	if not best.is_empty():
		_settle(best)


# --- wings ----------------------------------------------------------------------------

func _track() -> void:
	var p := leader.global_position
	if trail.is_empty():
		trail.push_front(p)
	var far := trail[0].distance_to(p)
	if far > 3.0:
		trail.clear()
		trail.push_front(p)
	while far >= STEP:
		trail.push_front(trail[0].move_toward(p, STEP))
		far -= STEP
	var keep := int((train.size() + 4) * GAP / STEP) + 12
	if trail.size() > keep:
		trail.resize(keep)


func _fly(delta: float) -> void:
	_track()
	for i in train.size():
		var to: Vector3
		if _lift >= 0.0:
			# A ring of them under and round you, holding you up.
			var a := TAU * i / train.size() + _ring
			to = player.global_position + Vector3(cos(a), 0.0, sin(a)) * (1.15 + 0.12 * sin(i * 2.0)) + Vector3(0, 0.25 + 0.2 * sin(a * 3.0 + t * 4.0), 0)
		else:
			var k := _spot(i)
			to = trail[k] + Vector3(0, HIGH + 0.07 * sin(t * 5.0 + i * 0.9), 0)
			# Run back along your own ribbon and it parts for you.
			if i >= NECK and not closing and flat(leader.global_position, to) < 1.1 and _along(i):
				to += _heading(i).cross(Vector3.UP) * (0.85 if i % 2 == 0 else -0.85)
		_wing(train[i], to, delta, _keen(i))
	for p in perches:
		var fl: Array = p["flies"]
		for k in fl.size():
			var a := t * 1.1 + TAU * k / 3.0
			_wing(fl[k], (p["at"] as Vector3) + Vector3(cos(a) * 0.42, 1.12 + 0.1 * sin(t * 2.3 + k * 2.0), sin(a) * 0.42), delta, 4.5)
	for i in range(loose.size() - 1, -1, -1):
		var l := loose[i]
		l["t"] = float(l["t"]) - delta
		_wing(l["fly"], l["to"], delta, 2.2)
		if float(l["t"]) <= 0.0:
			var n: Node3D = l["fly"]["node"]
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.2)
			tw.tween_callback(n.queue_free)
			loose.remove_at(i)


## Where in the trail number `i` flies.
func _spot(i: int) -> int:
	return mini(trail.size() - 1, int((0.75 + i * GAP) / STEP))


func _heading(i: int) -> Vector3:
	var k := maxi(1, _spot(i))
	var d := trail[maxi(0, k - 3)] - trail[mini(trail.size() - 1, k + 2)]
	d.y = 0.0
	return d.normalized()


## Is the leader running along the ribbon there (either way), rather than across it?
func _along(i: int) -> bool:
	var v: Vector3 = leader.get(&"velocity") if leader is CharacterBody3D else Vector3.ZERO
	v.y = 0.0
	return v.length() < 0.5 or absf(v.normalized().dot(_heading(i))) > 0.72


## One dragonfly on its way to `to`: nose along its flight, wings a blur.
func _wing(f: Dictionary, to: Vector3, delta: float, keen: float) -> void:
	var n: Node3D = f["node"]
	var was := n.global_position
	n.global_position = was.lerp(to, 1.0 - exp(-keen * delta))
	var way := n.global_position - was
	way.y *= 0.5
	if way.length() > 0.004:
		var b := Basis.looking_at(way.normalized(), Vector3.UP)
		n.basis = n.basis.orthonormalized().slerp(b, minf(1.0, delta * 12.0)).scaled(n.scale)
	f["beat"] = float(f["beat"]) + delta * 46.0
	var s := sin(float(f["beat"])) * 0.55
	(f["wl"] as Node3D).rotation.z = 0.15 + s
	(f["wr"] as Node3D).rotation.z = -0.15 - s


## From number `i` back they let go, whirl up and are gone.
func _snap(i: int) -> void:
	var first := maxi(i, train.size() - lose)
	for k in range(first, train.size()):
		var at: Vector3 = (train[k]["node"] as Node3D).global_position
		loose.append({"fly": train[k], "to": at + Vector3(randf_range(-3, 3), 4.5, randf_range(-3, 3)), "t": 0.9})
	train.resize(first)


func _gold(on: bool) -> void:
	closing = on
	for i in train.size():
		var n: Node3D = train[i]["node"]
		var last := on and i >= train.size() - 3
		n.scale = Vector3.ONE * (1.7 if last else 1.0)
		if last:
			_gild(train[i], true)
	if on:
		for p in perches:
			for f in p["flies"]:
				loose.append({"fly": f, "to": (p["at"] as Vector3) + Vector3(0, 6, 0), "t": 1.0})
			p["flies"] = []
			if p["cue"] != null:
				(p["cue"] as Node3D).visible = false


static var _gold_mat: ShaderMaterial = null


## Gold wings (one shared material), or her own again.
func _gild(f: Dictionary, on: bool) -> void:
	if on and _gold_mat == null and ToonStyler.shading_enabled:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_tint"
		src.albedo_color = GOLD
		_gold_mat = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
		_gold_mat.set_shader_parameter(&"emission", GOLD)
		_gold_mat.set_shader_parameter(&"emission_energy", 0.8)
	for w: Node3D in [f["wl"], f["wr"]]:
		if w is MeshInstance3D:
			(w as MeshInstance3D).material_override = _gold_mat if on else null


var _tail_cue: Decal
## How long you have been after it: it is seen before it can be caught.
var _after := 0.0
var _spark := 0.0


## The light that rides under the end of the ribbon while you are after it.
func _tail_light(delta: float) -> void:
	if _tail_cue == null:
		_tail_cue = ground_cue(c, GOLD, 1.0, 2.4)
	_tail_cue.visible = closing and _lift < 0.0
	if not _tail_cue.visible or train.is_empty():
		return
	var at: Vector3 = (train[-2]["node"] as Node3D).global_position
	_tail_cue.global_position = on_ground(at)
	_spark -= delta
	if _spark <= 0.0:
		_spark = 0.09
		var s := glow_sprite(&"star", at + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3)), 0.38, GOLD)
		var tw := s.create_tween()
		tw.tween_property(s, "global_position:y", at.y + 1.1, 0.6)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 0.6)
		tw.tween_callback(s.queue_free)


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return c + Vector3(0, 0.9, 0) if _built else Vector3.INF


func demo(delta: float, st: float) -> void:
	var a: Vector3 = perches[2]["at"]
	var b: Vector3 = perches[4]["at"]
	if _demo == 0 and st > 0.2:
		_demo = 1
		say("Dragonflies! Fall in!")
		pony_to(a, 8.0)
	elif _demo == 1 and (flat(pony.global_position, a) < 1.2 or st > 2.2):
		_demo = 2
		_join(perches[2])
		pony_to(b, 8.0)
	elif _demo == 2 and (flat(pony.global_position, b) < 1.2 or st > 3.8):
		_demo = 3
		_join(perches[4])
		_ring = atan2(pony.global_position.z - c.z, pony.global_position.x - c.x)
	elif _demo == 3 and st < 5.4:
		# Round the middle, her ribbon winding after her.
		var now := atan2(pony.global_position.z - c.z, pony.global_position.x - c.x)
		pony_to(on_ground(c + Vector3(cos(now + 0.8), 0, sin(now + 0.8)) * 2.6), 8.0)
	elif _demo == 3:
		_demo = 4
		pony_face(player.global_position)
		pony_act(&"hop")
		say("Longer! Mind your own tail!")
		for f in train:
			loose.append({"fly": f, "to": pony.global_position + Vector3(randf_range(-4, 4), 5.0, randf_range(-4, 4)), "t": 1.0})
		train.clear()


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	leader = player
	trail.clear()
	pony_to(seat, 5.0)
	_next_perch()
	_next_perch()


func step(delta: float, _dist: float) -> void:
	_tail_light(delta)
	if _lift >= 0.0:
		_carry(delta)
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	_safe = maxf(0.0, _safe - delta)
	if closing:
		_after += delta
	var p := player.global_position
	for q in perches:
		if not (q["flies"] as Array).is_empty() and flat(p, q["at"]) < 1.25 and up_by() < 1.6:
			_join(q)
			if train.size() >= goal:
				_gold(true)
				say("Now catch your own tail!")
				pony_act(&"hop")
			else:
				if train.size() == 12:
					say("Ooh, that's a long one!")
				_next_perch()
			break
	_ahead(delta)
	if up_by() > 0.4 and _touch_t < 0.0:
		caught_by(false, delta)
		return
	var touched := -1
	for i in range(NECK, train.size()):
		var at: Vector3 = (train[i]["node"] as Node3D).global_position
		if closing:
			if _after > 1.0 and i >= train.size() - 5 and flat(p, at) < 0.95:
				_close()
				return
		elif touched < 0 and _safe <= 0.0 and flat(p, at) < bite and not _along(i):
			touched = i
	if touched >= 0:
		_bit = touched
	if not closing and caught_by(touched >= 0, delta) and _bit < train.size():
		_safe = 2.0
		puff((train[_bit]["node"] as Node3D).global_position, 1.2, Color(1, 1, 1, 0.8), 0.5, 0.4)
		_snap(_bit)
		say(["Eep! Hop OVER them!", "Tangled! Hop it!"].pick_random())
		fail()


## Which of them you ran into.
var _bit := 0


## THE PIECE OF IT YOU ARE ABOUT TO RUN INTO swells and bobs up, from the better part of a second off: that is what
## to hop, and when. (It all looked alike, and the ribbon that crosses your way is behind you till you turn.)
## And the grass under it lights orange: the size of a dragonfly alone was hardly to be seen (filmed 2026-12-25).
func _ahead(delta: float) -> void:
	var p := player.global_position
	var v := ((player as CharacterBody3D).velocity if player is CharacterBody3D else Vector3.ZERO) * Vector3(1, 0, 1)
	var on := v.length() > 2.0 and not closing
	var next := Vector3.INF
	var next_far := INF
	for i in train.size():
		var n: Node3D = train[i]["node"]
		var hot := false
		if on and i >= NECK:
			var off := (n.global_position - p) * Vector3(1, 0, 1)
			var far := off.dot(v.normalized())
			hot = far > 0.0 and far < v.length() * 0.75 and (off - v.normalized() * far).length() < 0.9 and not _along(i)
			if hot and far < next_far:
				next_far = far
				next = n.global_position
		var was := n.scale.x
		var to := 1.9 if hot else (1.7 if closing and i >= train.size() - 3 else 1.0)
		if absf(was - to) > 0.01:
			n.scale = Vector3.ONE * lerpf(was, to, 1.0 - exp(-14.0 * delta))
	if _hop_cue != null:
		_hop_cue.visible = next != Vector3.INF
		if _hop_cue.visible:
			_hop_cue.global_position = on_ground(next)


## The gold end of it tires: it flies just as fast as you run, so straight after it you went round
## and round for good (reel 2026-12-22). After a few seconds it hangs back, and there it is.
func _keen(i: int) -> float:
	if not closing or _lift >= 0.0 or i < train.size() - 5:
		return 11.0
	return lerpf(11.0, 0.2, smoothstep(4.0, 8.0, _after))


func reset_round() -> void:
	pony_act(&"startle")


func make_easier() -> void:
	bite = 0.28
	goal = maxi(15, goal - 6)


## Head to tail: the ring closes, spins, and up you go.
func _close() -> void:
	_lift = 0.0
	closing = false
	if _hop_cue != null:
		_hop_cue.visible = false
	for f in train:
		(f["node"] as Node3D).scale = Vector3.ONE
	sound(&"bloom_fanfare", player.global_position)
	say("They've got you! Wheee!")
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	pony_act(&"jump")
	for k in 10:
		var a := TAU * k / 10.0
		var s := glow_sprite(&"star", player.global_position + Vector3(0, 0.6, 0), 0.5, GOLD)
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", player.global_position + Vector3(cos(a) * 2.6, 1.2 + (k % 3) * 0.5, sin(a) * 2.6), 0.6).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 0.8)
		tw.tween_callback(s.queue_free)


const UP_SECS := 1.5


## Up on the ring of them, over the grass, and down again; she flies along beside you.
func _carry(delta: float) -> void:
	_lift += delta
	_ring += delta * 5.0
	var body := player as CharacterBody3D
	var want := 3.4 if _lift < UP_SECS else (0.0 if _lift < UP_SECS + 0.5 else -3.0)
	if body != null:
		body.velocity.y = lerpf(body.velocity.y, want, 1.0 - exp(-8.0 * delta)) if _lift > 0.1 else 3.4
	var hers: Node3D = pony.get(&"visuals") if pony != null else null
	if hers != null:
		hers.position.y = maxf(0.0, lerpf(hers.position.y, up_by(), 1.0 - exp(-5.0 * delta)))
		pony_face(player.global_position)
	if _lift > UP_SECS + 0.6 and landed() or _lift > 6.0:
		if hers != null:
			hers.create_tween().tween_property(hers, "position:y", 0.0, 0.2)
		win()


var _bot_wrong := 0.0


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or _lift >= 0.0:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if not want_win and train.size() >= 9:
		return {"to": (train[NECK + 1]["node"] as Node3D).global_position}
	if closing:
		# Straight back at its end.
		return {"to": (train[-2]["node"] as Node3D).global_position}
	var to := Vector3.INF
	var near := INF
	for q in perches:
		if not (q["flies"] as Array).is_empty() and flat(p, q["at"]) < near:
			near = flat(p, q["at"])
			to = q["at"]
	if to == Vector3.INF:
		return {"to": c}
	var way := to - p
	way.y = 0.0
	way = way.normalized()
	for i in range(NECK, train.size()):
		var off: Vector3 = (train[i]["node"] as Node3D).global_position - p
		off.y = 0.0
		var ahead := off.dot(way)
		if ahead > 0.2 and ahead < 1.7 and not _along(i) and (off - way * ahead).length() < 0.8:
			return {"to": to, "jump": up_by() < 0.1}
	return {"to": to}
