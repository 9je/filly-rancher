extends "res://char_games/char_game.gd"
## SOARIN: "My pie!" A pie stand off to the side, hot pies on its counter, and birds along its roof
## with their eyes on them. Take a pie (E) and gallop it over to him. The birds come after it: a dark
## patch races ahead of you over the grass and shrinks to where the next one will strike. Swerve,
## pull up, jink back: it hits bare grass and tumbles. Hit you, and it is off with your pie (soft
## fail; there is always another pie). Four pies, one more bird each time. He eats every one whole.
## (Rewritten 2026-12-22: it was the same run with nothing in the way.)
## SHOW: he fetches the first one himself, and dodges a bird for it.

const CrittersScript := preload("res://encounters/critters.gd")
const NEED := 4
## A strike: this long from the mark on the grass to the beak in it, and how near is a hit.
## (Owner 2026-12-24: "a bit hard", then "I don't want to make anything I said was hard too easy, just
## clearer and less jank". The mark shows where the hit is, no wider; as many birds as ever.)
const DIVE := 1.05
const HIT := 0.85
const PATCH := Color(0.12, 0.02, 0.12, 0.85)

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var stand := Vector3.ZERO
const CRUST := Color(0.95, 0.66, 0.28)
var pie: Node3D
var ring: Node3D
## counter, carried (by player), his (in the show), gone
var where: StringName = &"counter"
var heat := 1.0
var cool_time := 9.0
var steam_t := 0.0
var demo_stage := 0
var eaten := 0
## {"node", "perch", "st": sit | dive | away, "t", "from", "mark", "cue", "loot"}
var birds: Array[Dictionary] = []
var next_bird := 0.0
var sent := 0


func begin() -> void:
	timeout = 40.0
	show_seconds = 5.0


func arena_size() -> float:
	return 6.0


## (The birds come from behind.)
func stands_back() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	var o := home
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_face(home + dir)
	# The pie stand: a counter, two posts, a red and white awning.
	stand = _stand_spot()
	var face_d := (home - stand).normalized()
	var side := Vector3(-face_d.z, 0, face_d.x)
	solid(model(&"pie_stand", stand, 1.0, face_d))
	for sgn in [-1.0, 1.0]:
		tint(model(&"pie", stand + side * (0.75 * sgn) + Vector3(0, 1.05, 0)), CRUST)
	# THE pie.
	pie = model(&"pie", Vector3.ZERO, 1.15)
	_new_pie()
	# The gang, along the front of its roof.
	for i in 4:
		var perch := stand + side * (float(i) - 1.5) * 0.62 + face_d * 0.55 + Vector3(0, 2.3, 0)
		var b := CrittersScript.bird([Color(0.35, 0.6, 1.0), Color(1.0, 0.5, 0.35), Color(0.98, 0.8, 0.3), Color(0.5, 0.8, 0.45)][i])
		add_child(b)
		b.scale = Vector3.ONE * 2.0
		b.global_position = perch
		b.rotation.y = atan2(-face_d.x, -face_d.z)
		var cue_n := ground_paint(stand, PATCH, 1.2)
		cue_n.visible = false
		birds.append({"node": b, "perch": perch, "st": &"sit", "t": 0.0, "from": perch, "mark": perch, "cue": cue_n, "loot": null})


# --- the birds ----------------------------------------------------------------------------

## Off the roof, at where `who` will be if they keep on as they are.
func _send(who: Node3D, vel: Vector3) -> void:
	for b in birds:
		if b.st != &"sit":
			continue
		b.st = &"dive"
		b.t = 0.0
		b.from = b.perch
		vel.y = 0.0
		b.mark = on_ground(who.global_position + vel * DIVE)
		(b.cue as Node3D).visible = true
		(b.cue as Node3D).global_position = who.global_position
		scene_cue(&"chirps", -4.0, 1.2)
		CrittersScript.flap(b.node, 1.0, 9.0, 3.0)
		return


func _fly(delta: float, who: Node3D) -> void:
	for b in birds:
		if b.st == &"sit":
			continue
		b.t += delta
		var n: Node3D = b.node
		var was := n.global_position
		if b.st == &"dive":
			var k := clampf(b.t / DIVE, 0.0, 1.0)
			# Up, over, and down on the mark.
			n.global_position = (b.from as Vector3).lerp((b.mark as Vector3) + Vector3(0, 0.5, 0), k) + Vector3(0, 3.6 * sin(k * PI), 0)
			var q: Node3D = b.cue
			q.global_position = q.global_position.lerp(b.mark, 1.0 - exp(-delta * 14.0))
			var s := lerpf(1.5, 0.6, k)
			q.scale = Vector3(s, 1, s)
			if k >= 1.0:
				q.visible = false
				b.st = &"away"
				b.t = 0.0
				b.from = n.global_position
				_strike(b, who)
				if done:
					return
		else:
			var k := clampf(b.t / 1.9, 0.0, 1.0)
			if b.loot == null and b.t < 0.7:
				# A mouthful of grass: over it goes.
				n.global_position = (b.mark as Vector3) + Vector3(0, 0.25 + 0.5 * absf(sin(b.t * 9.0)) * (0.7 - b.t), 0)
				n.rotation.x = b.t * 9.0
				continue
			n.rotation.x = 0.0
			n.global_position = (b.from as Vector3).lerp(b.perch, k) + Vector3(0, 2.6 * sin(k * PI), 0)
			if b.loot != null:
				(b.loot as Node3D).global_position = n.global_position - Vector3(0, 0.3, 0)
			if k >= 1.0:
				b.st = &"sit"
				if b.loot != null:
					(b.loot as Node3D).queue_free()
					b.loot = null
				var fd := home - stand
				n.rotation = Vector3(0, atan2(-fd.x, -fd.z), 0)
				continue
		var v := n.global_position - was
		if v.length() > 0.005:
			n.rotation.y = atan2(-v.x, -v.z)


func _strike(b: Dictionary, who: Node3D) -> void:
	var hit := flat(who.global_position, b.mark) < HIT * (0.75 if eased else 1.0)
	if not hit or (where != &"carried" and where != &"his"):
		puff((b.mark as Vector3) + Vector3(0, 0.2, 0), 1.0, Color(0.75, 0.9, 0.55, 0.8), 0.5, 0.5)
		scene_cue(&"rump_thud", -9.0, 1.7)
		if where == &"carried":
			burst((b.mark as Vector3) + Vector3(0, 0.4, 0), Color(1.0, 0.9, 0.5), 6, 0.04)
		return
	if where == &"his":
		return
	# Off with it, crust and all.
	b.loot = model(&"pie", who.global_position + Vector3(0, 1.3, 0), 1.15)
	tint(b.loot, CRUST, 0.2)
	b.from = who.global_position + Vector3(0, 1.4, 0)
	scene_cue(&"bonk", -4.0, 1.3)
	jolt(0.3)
	if who.has_method("play_once"):
		who.call("play_once", &"startle")
	if misses < 2:
		say("NOT THE PIE!")
	fail()


## The stand ~15 m off to one side, on open ground with a clear run to him (other bearings if not).
func _stand_spot() -> Vector3:
	# In plain sight of you before anything (reel 2026-12-22: it stood behind the mill, and there
	# was nothing to say so), and nearer before nowhere: beside the Lake's fence no bearing had
	# 15 m of it.
	for seen: bool in [true, false]:
		for far: float in [15.0, 12.0, 9.5]:
			for a in [0.0, 0.5, -0.5, 1.0, -1.0, PI, 2.0, -2.0]:
				var d := (right * cos(a) + dir * sin(a)).normalized()
				var s := open_spot(home + d * far + dir * 3.0, 1.6, 4.0)
				if open_line(s, home) and flat(s, home) > 7.0 and (not seen or open_line(player.global_position, s)):
					return s
	return open_spot(home + right * 15.0, 1.6)


func _new_pie() -> void:
	where = &"counter"
	heat = 1.0
	pie.scale = Vector3.ONE * 1.15
	pie.visible = true
	pie.global_position = stand + Vector3(0, 1.05, 0)
	_tint()


func _tint() -> void:
	# Golden and glowing out of the oven, blue-grey and dull once it is cold.
	tint(pie, Color(0.58, 0.62, 0.74).lerp(CRUST, heat), 0.35 * heat)


func _steam(delta: float) -> void:
	if not pie.visible or heat <= 0.05:
		return
	steam_t -= delta
	if steam_t > 0.0:
		return
	steam_t = lerpf(0.5, 0.1, heat)
	puff(pie.global_position + Vector3(randf_range(-0.2, 0.2), 0.25, randf_range(-0.2, 0.2)), 0.42, Color(1, 1, 1, 0.75), 1.0)


func _carry(delta: float) -> void:
	match where:
		&"carried":
			# On your back, where the birds want it.
			pie.global_position = player.global_position + Vector3(0, BACK + 0.04, 0)
			heat = maxf(heat - delta / cool_time, 0.0)
			_tint()
		&"his":
			pie.global_position = pony.global_position + Vector3(0, BACK + 0.04, 0)
	_steam(delta)


func demo(delta: float, s: float) -> void:
	if demo_stage == 0:
		demo_stage = 1
		pony_to(stand + (home - stand).normalized() * 1.2, 9.0)
	elif demo_stage == 1 and flat(pony.global_position, stand) < 1.8:
		demo_stage = 2
		where = &"his"
		pony_to(home, 6.5)
		_send(pony, Vector3.ZERO)
	elif demo_stage == 2 and flat(pony.global_position, home) < 1.0:
		demo_stage = 3
		pony_act(&"hop")
		sound(&"scoop_pop")
		pie.visible = false
		where = &"gone"
	_carry(delta)
	_fly(delta, pony)
	if s > show_seconds - 0.1 and demo_stage < 3:
		pony.global_position = home


func start_play() -> void:
	pony_to(home, 9.0)
	pony_face(stand)
	_new_pie()
	ring = marker(stand + (home - stand).normalized() * 1.3)
	say("My pie!")


func step(delta: float, _dist: float) -> void:
	_carry(delta)
	_fly(delta, player)
	if done:
		return
	if where == &"carried":
		next_bird -= delta
		# One bird the first time, then two, then three; never at the very end of the run.
		if sent < 1 + eaten + int(by_tier(0, 0, 1)) and next_bird <= 0.0 and flat(player.global_position, home) > 4.5:
			sent += 1
			next_bird = by_tier(1.2, 1.05, 0.9)
			_send(player, player.get(&"velocity"))
		ring.global_position = home + Vector3(0, 0.05, 0)
		pony_face(player.global_position)
		if flat(player.global_position, home) < 2.4:
			where = &"gone"
			pie.visible = false
			sound(&"scoop_pop")
			pony_act(&"hop")
			eaten += 1
			burst(pony.global_position + Vector3(0, 1.4, 0), CRUST, 9, 0.08)
			if eaten >= NEED:
				say("Best. Pony. Ever.")
				win()
				return
			_new_pie()
			ring.global_position = stand + (home - stand).normalized() * 1.3 + Vector3(0, 0.05, 0)
		elif heat <= 0.0:
			fail()


func can_act() -> bool:
	return where == &"counter" and flat(player.global_position, stand) < 2.4


func act() -> void:
	where = &"carried"
	sent = 0
	next_bird = 0.35
	sound(&"forage_pick", stand)


func reset_round() -> void:
	# A fresh one is on the counter; a cold one flops to the grass and is gone.
	pony_act(&"shake")
	if heat > 0.0:
		_new_pie()
		ring.global_position = stand + (home - stand).normalized() * 1.3 + Vector3(0, 0.05, 0)
		return
	var flop := model(&"pie", on_ground(player.global_position) + Vector3(0, 0.02, 0), 1.15)
	flop.scale.y = 0.55
	tint(flop, Color(0.58, 0.62, 0.74))
	var tw := flop.create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(flop, "scale", Vector3.ZERO, 0.4)
	tw.tween_callback(flop.queue_free)
	_new_pie()
	ring.global_position = stand + (home - stand).normalized() * 1.3 + Vector3(0, 0.05, 0)


func make_easier() -> void:
	cool_time = 13.0


func bot(want_win: bool) -> Dictionary:
	if stand == Vector3.ZERO:
		return {}
	if where == &"counter":
		var at := stand + (home - stand).normalized() * 1.3
		return {"to": at, "act": flat(player.global_position, stand) < 2.2 and int(t * 4.0) % 2 == 0}
	if where == &"carried":
		if want_win:
			# Out from under the patch, square to the run.
			for b in birds:
				if b.st == &"dive" and flat(player.global_position, b.mark) < 4.6 and float(b.t) > 0.12:
					var on := (home - player.global_position) * Vector3(1, 0, 1)
					var out := (player.global_position - (b.mark as Vector3)) * Vector3(1, 0, 1)
					var side := on.normalized().cross(Vector3.UP)
					return {"to": player.global_position + side * (3.0 if out.dot(side) >= 0.0 else -3.0)}
		return {"to": home}
	return {}
