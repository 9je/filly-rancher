extends Node3D
## THE NIGHT, THE PENS (docs/HEIST.md): the room whose shadows you saw on the long window.
##
## Twelve stalls, all sun and white paint, a mattress and a tag in each. Open one and she falls in behind
## you. Take them down the aisles, round the counters, past the guards, to the yellow slide: they wait
## for you there. Four at a time, as many trips as you like.
##   A guard sees what is before his lantern. The counters are higher than a pony. If he sees one of
##   yours, she runs home. If he sees you, you are walked back to the door, and all who were with you
##   go home. It costs you time, and only that.
##   TIME IS THE THING. Every little while a stall's lamp goes red: she is next. A quarter of a minute,
##   and the floor of it opens. Get to her first and nopony is taken that turn.
##
## What the jobs were for: the key opens a stall at once (without: three kicks, and they are heard).
## The cello covers a kick. The better the cake, the fewer guards. With the
## lantern done they have mail to read: they walk slower and take longer to be sure of anypony.
##
## Only this room. night_heist.gd calls begin() and hears done().

const Steps := preload("res://systems/steps.gd")
signal done(ready: Array[StringName], taken: Array[StringName])

const Worn := preload("res://world/worn_tag.gd")
const LineScript := preload("res://world/night_line.gd")
const Factory := preload("res://world/rainbow_factory.gd")
const Lantern := preload("res://world/job_lantern.gd")
const CabinetScript := preload("res://world/vanishing_cabinet.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const CamScript := preload("res://world/pen_cam.gd")
const LayersScript := preload("res://world/collision_layers.gd")

## Beside the hall of presses, behind its long window. In here x is across, z from the door to the slide.
const OFFSET := Vector3(-27.0, 0.0, 26.0)
const HALF := 11.0
const LONG := 30.0
const HIGH := 5.2
const START := Vector3(0, 0.05, 1.5)
const SLIDE := Vector3(0, 0, 28.2)
## Stall fronts, how wide one is, and where each row begins.
const FRONT := 7.5
const STALL := 3.0
const ROWS: Array[float] = [7.5, 10.5, 13.5, 18.5, 21.5, 24.5]
## The two counters you hide behind, and the screen by the door (x, z, wide, long).
const COUNTERS: Array[Rect2] = [Rect2(-2.7, 7.0, 5.4, 7.2), Rect2(-2.7, 18.0, 5.4, 6.4), Rect2(-2.3, 2.9, 4.6, 0.5)]
const COUNTER_H := 1.5
## Round the lot, round the first, round the second, across the middle, up and down the left. In this order they are let off.
const ROUNDS: Array = [
	{"way": [Vector2(-5, 4.6), Vector2(5, 4.6), Vector2(5, 16.1), Vector2(5, 26.2), Vector2(-5, 26.2), Vector2(-5, 16.1)], "ring": true, "speed": 1.9},
	{"way": [Vector2(4.6, 15.9), Vector2(4.6, 5.2), Vector2(-4.6, 5.2), Vector2(-4.6, 15.9)], "ring": true, "speed": 1.6},
	{"way": [Vector2(-4.6, 16.4), Vector2(-4.6, 26.0), Vector2(4.6, 26.0), Vector2(4.6, 16.4)], "ring": true, "speed": 1.6},
	{"way": [Vector2(-6, 16.1), Vector2(6, 16.1)], "speed": 1.3},
	{"way": [Vector2(-5.2, 4.8), Vector2(-5.2, 26.0)], "speed": 2.1},
]
const SEES := 5.6
const HALF_ANGLE := 0.5
## In his light this long and he is sure of you. Close by it is quicker.
const SURE := 0.6
## You he looks at twice.
const SURE_YOU := 0.85
## Reading his mail (the lantern job): how much slower he is to be sure, and to walk.
const MAIL_SURE := 1.5
const MAIL_PACE := 0.85
const GRACE := 2.0
const REACH := 2.1
## As many as can keep quiet behind you.
const LEAD := 4
const KICKS := 3
const HEARD := 9.0
const HEARD_CELLO := 3.0
const PACE := 0.65
## They count the beds: with this many gone, there is one guard more.
const COUNTED: Array[int] = [4, 8]
const FIRST_RED := 32.0
const RED := 16.0
const BETWEEN := 22.0

enum { OFF, ON, BUSY, DONE }
## Where she is.
enum { HOME, WITH, READY, TAKEN, RUNS }

var state := OFF
var ranch: Node3D
var player: CharacterBody3D
var works: Node3D
var line: Node3D
var have := {}
## Each: id, node, stall (index), where, kicks, gate (Node3D), lamp (material).
var ponies: Array[Dictionary] = []
var stalls: Array[Dictionary] = []
var guards: Array[Dictionary] = []
var caught := 0
var _more := 0
var _grace := 0.0
var clock := 0.0
## Whose lamp is red (index in ponies), or -1, and since when.
var red := -1
var red_for := 0.0
var _next := FIRST_RED
var _order: Array[int] = []
var _body: StaticBody3D
var _loud := 0.0
var _veil: ColorRect
var cam: Camera3D


func setup(ranch_: Node3D, player_: CharacterBody3D, works_: Node3D) -> void:
	name = "NightPens"
	ranch = ranch_
	player = player_
	works = works_
	global_position = works.global_position + OFFSET


func _p(x: float, y: float, z: float) -> Vector3:
	return global_position + Vector3(x, y, z)


## `have_`: which jobs were done (key, cello, lantern: bool; party: 0 to 3; hole: bool).
func begin(ids: Array[StringName], have_: Dictionary) -> void:
	have = have_
	state = ON
	works.set("aside", true)
	_build()
	line = LineScript.new()
	line.gap = 1.15
	line.far = 9.0
	add_child(line)
	line.pressed.connect(func(_n: Node3D) -> void: pass)
	line.lost.connect(func(n: Node3D) -> void: (n as StageActor).express(&"oh", 0.1))
	line.found.connect(func(n: Node3D) -> void: (n as StageActor).express(&"happy", 0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var at: Array = range(stalls.size())
	for i in range(at.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = at[i]
		at[i] = at[j]
		at[j] = t
	ponies = []
	for i in mini(ids.size(), at.size()):
		var a := StageActor.spawn(self, ids[i], Vector3.ZERO)
		Worn.put_on(a)
		var p := {"id": ids[i], "node": a, "stall": at[i], "where": HOME, "kicks": 0}
		ponies.append(p)
		_bed(p)
	_order = []
	for i in ponies.size():
		_order.append(i)
	for i in guard_count(have):
		guards.append(_guard(i))
	if bool(have.get("pack", false)):
		_hat_where_he_was()
	player.set("sprint_on", false)
	player.set("speed_mult", PACE)
	ranch.call("_place_player", global_position + START, PI)
	line.start(global_position + Vector3(START.x, 0, START.z))
	cam = CamScript.over(self, ranch, player)


func end() -> void:
	if state == OFF:
		return
	state = OFF
	if cam != null:
		cam.call("off")
		cam = null
	works.set("aside", false)
	player.set("speed_mult", 1.0)
	player.set("sprint_on", true)
	for c in get_children():
		c.queue_free()
	ponies = []
	stalls = []
	guards = []
	_more = 0
	line = null
	_body = null


## Somepony from the woods has been in before you, and gone out again with one of them by the scruff.
func _hat_where_he_was() -> void:
	var way: Array = ROUNDS[mini(guards.size(), ROUNDS.size() - 1)].way
	var hat := GameProps.make(&"ef_yhat")
	add_child(hat)
	hat.scale = Vector3.ONE * 1.1
	hat.position = Vector3(way[0].x, 0.03, way[0].y)
	hat.rotation.y = 0.6
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/scenes/everfree/howl.wav")
	p.volume_db = -14.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Three parties' worth of guards are out on the lawn after Pinkie's cake. Two never leave, and more
## come when beds are empty. Up through the floor you are not expected; by the front door there is one more of them.
static func guard_count(with: Dictionary) -> int:
	var n := clampi(5 - int(with.get("party", 0)) - int(bool(with.get("hole", true))), 2, 4)
	return maxi(2, n - int(bool(with.get("pack", false))))


## Does a pony at `from`, looking along `look`, see `to`? On the ground: x, z in the room.
static func sees(from: Vector2, look: Vector2, to: Vector2) -> bool:
	var d := to - from
	if d.length() > SEES:
		return false
	if d.length() > 0.8 and absf(look.angle_to(d)) > HALF_ANGLE:
		return false
	return clear(from, to)


## Nothing higher than a pony between the two.
static func clear(a: Vector2, b: Vector2) -> bool:
	for c in COUNTERS:
		if c.has_point(a) or c.has_point(b):
			return false
		var q := [c.position, Vector2(c.end.x, c.position.y), c.end, Vector2(c.position.x, c.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(a, b, q[i], q[(i + 1) % 4]) != null:
				return false
	return true


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x - global_position.x, p.z - global_position.z)


func count(where: int) -> int:
	return ponies.filter(func(p: Dictionary) -> bool: return p.where == where).size()


func _ids(where: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for p in ponies:
		if p.where == where:
			out.append(p.id)
	return out


# --- the clockwork -------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state != ON:
		return
	clock += delta
	_grace -= delta
	var here := _flat(player.global_position)
	var fast := bool(player.call("is_sprinting")) and Vector2(player.velocity.x, player.velocity.z).length() > 3.9
	_loud -= delta
	if fast and _loud <= 0.0:
		_loud = 0.6
		_noise(here, 6.0)
	var was := {}
	for p in ponies:
		was[p.node] = (p.node as Node3D).global_position
	line.tick(delta, Vector3(player.global_position.x, global_position.y, player.global_position.z), fast)
	for p in ponies:
		if p.where == WITH:
			_dress(p, (p.node as Node3D).global_position.distance_to(was[p.node]) / maxf(delta, 0.001), fast)
			if _flat(p.node.global_position).distance_to(Vector2(SLIDE.x, SLIDE.z)) < 2.4:
				_to_the_slide(p)
	_red(delta)
	if _more < COUNTED.size() and count(READY) >= COUNTED[_more]:
		_more += 1
		_one_more()
	for g in guards:
		_pace(g, delta)
		_watch(g, delta, here)
		if state != ON:
			return


func _red(delta: float) -> void:
	if red >= 0:
		red_for += delta
		var p := ponies[red]
		if p.where != HOME:
			# You got there first. They will want another, but not at once.
			_lamp(p.stall, false)
			red = -1
			_next = clock + BETWEEN
		elif red_for >= RED:
			_lamp(p.stall, false)
			red = -1
			_next = clock + BETWEEN
			_take(p)
		return
	if clock < _next:
		return
	for i in _order:
		if ponies[i].where == HOME:
			red = i
			red_for = 0.0
			_order.erase(i)
			_order.append(i)
			_lamp(ponies[i].stall, true)
			_snd("res://assets/audio/scenes/strays/jingle.wav", _stall_at(ponies[i].stall), 4.0)
			(ponies[i].node as StageActor).express(&"happy", 0.2)
			return


## The floor of it opens. She thought it was her turn, and it was.
func _take(p: Dictionary) -> void:
	p.where = TAKEN
	var a := p.node as StageActor
	a.express(&"oh", 0.05)
	_snd("res://assets/audio/scenes/strays/creak.wav", a.global_position, 6.0)
	var hole := _slab("black", Vector3(1.9, 0.04, 1.9))
	hole.position = _stall_at(p.stall) - global_position + Vector3(0, 0.03, 0)
	var tw := a.create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(a, "global_position:y", a.global_position.y - 3.5, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: a.visible = false)
	tw.tween_callback(hole.queue_free).set_delay(0.7)


func _to_the_slide(p: Dictionary) -> void:
	p.where = READY
	_unline(p)
	var a := p.node as StageActor
	a.express(&"happy", 0.1)
	a.clip(&"trot")
	var k := count(READY)
	a.face(_p(SLIDE.x, 0, SLIDE.z + 2.0))
	var tw := a.glide([_p(SLIDE.x, 0, SLIDE.z), _p(SLIDE.x, 0.1, SLIDE.z + 1.5)], 0.9)
	tw.tween_callback(func() -> void: a.visible = false)
	_snd("res://assets/audio/scenes/strays/pop.wav", a.global_position, 0.0, 0.9 + 0.05 * k)


func _unline(p: Dictionary) -> void:
	for q: Dictionary in (line.get("line") as Array).duplicate():
		if q.node == p.node:
			(line.get("line") as Array).erase(q)


func _dress(p: Dictionary, speed: float, fast: bool) -> void:
	var a := p.node as StageActor
	var clip: StringName = Steps.of(a).pick(speed, get_physics_process_delta_time(), Steps.WALKS)
	if a.anim != null and a.anim.current_animation != clip:
		a.clip(clip, 0.2)
	var face := &"oh" if fast else &"worried"
	if p.get("face", &"") != face:
		p.face = face
		a.express(face, 0.15)


# --- the guards ------------------------------------------------------------------------------------

func _guard(i: int) -> Dictionary:
	var n := Lantern.guard_body(self, i)
	var r: Dictionary = ROUNDS[i]
	var c := Curve3D.new()
	c.bake_interval = 0.3
	var pts: Array = r.way
	var ring: bool = r.get("ring", false)
	var k := pts.size()
	for j in k:
		var q: Vector2 = pts[j]
		if not ring:
			c.add_point(Vector3(q.x, 0, q.y))
			continue
		# Straight along, and round the corners.
		var a: Vector2 = pts[(j - 1 + k) % k]
		var b: Vector2 = pts[(j + 1) % k]
		var from := q + (a - q).normalized() * 1.2
		var to := q + (b - q).normalized() * 1.2
		c.add_point(Vector3(from.x, 0, from.y), Vector3.ZERO, Vector3(q.x - from.x, 0, q.y - from.y) * 0.6)
		c.add_point(Vector3(to.x, 0, to.y), Vector3(q.x - to.x, 0, q.y - to.y) * 0.6, Vector3.ZERO)
	if ring:
		c.add_point(c.get_point_position(0))
	var cone := GroundCue.make(Color(1.0, 0.8, 0.35), SEES, 1.3)
	cone.texture_albedo = GroundCue.beam(HALF_ANGLE)
	cone.texture_emission = GroundCue.beam(HALF_ANGLE, true)
	n.add_child(cone)
	var g := {"node": n, "way": c, "ring": ring, "speed": r.speed, "at": c.get_baked_length() * (0.55 + 0.17 * i), "back": false,
		"look": 0.0, "to": Vector2.ZERO, "sure": 0.0, "eye": 0.0, "cone": cone}
	g.at = fposmod(g.at, c.get_baked_length())
	CabinetScript._act(n, &"walk")
	_pace(g, 0.0)
	n.rotation.y = _ahead_yaw(g)
	if bool(have.get("lantern", false)):
		g.speed = float(g.speed) * MAIL_PACE
	return g


## How long his light must rest on you, or on one of yours.
func _slow() -> float:
	return MAIL_SURE if bool(have.get("lantern", false)) else 1.0


## In by the door, with his own round to walk.
func _one_more() -> void:
	if guards.size() >= ROUNDS.size():
		return
	var g := _guard(guards.size())
	var c := g.way as Curve3D
	# Where his round comes nearest to the door you came by, and never on top of you.
	g.at = c.get_closest_offset(Vector3(0, 0, 0 if _flat(player.global_position).y > 14.0 else LONG))
	_pace(g, 0.0)
	guards.append(g)
	BarkScript.pop(g.node, ["Seven... eight...", "I had more than this."][_more - 1], 2.6)
	_snd("res://assets/audio/scenes/strays/knock.wav", (g.node as Node3D).global_position, 4.0)


func _ahead_yaw(g: Dictionary) -> float:
	var c := g.way as Curve3D
	var a := c.sample_baked(g.at, true)
	var b := c.sample_baked(fposmod(float(g.at) + (-0.4 if g.back else 0.4), c.get_baked_length()), true)
	return atan2(-(b.x - a.x), -(b.z - a.z))


func _pace(g: Dictionary, delta: float) -> void:
	var n := g.node as Node3D
	var want: float
	if float(g.look) > 0.0:
		g.look = float(g.look) - delta
		var d: Vector2 = (g.to as Vector2) - _flat(n.global_position)
		want = atan2(-d.x, -d.y)
		if g.look <= 0.0:
			CabinetScript._act(n, &"walk")
	else:
		var c := g.way as Curve3D
		var len_ := c.get_baked_length()
		g.at = float(g.at) + (-1.0 if g.back else 1.0) * float(g.speed) * delta
		if g.ring:
			g.at = fposmod(g.at, len_)
		elif g.at >= len_ or g.at <= 0.0:
			g.back = g.at >= len_
			g.at = clampf(g.at, 0.0, len_)
		n.global_position = global_position + c.sample_baked(g.at, true)
		want = _ahead_yaw(g)
	n.rotation.y = lerp_angle(n.rotation.y, want, 1.0 - exp(-delta * 6.0))


## What was that? He stops and holds his lantern to it. Nopony is ever caught by the ear alone.
func _noise(at: Vector2, reach: float) -> void:
	for g in guards:
		var n := g.node as Node3D
		if _flat(n.global_position).distance_to(at) < reach:
			if g.look <= 0.0:
				CabinetScript._act(n, &"idle")
				BarkScript.pop(n, "Hm?", 1.0)
			g.look = 2.4
			g.to = at


## With Luna's word (night_heist.gd have().moon) a lantern goes out by itself, one after another, and he
## stands there feeling for a match. Every so many seconds, this long.
const MOON_EVERY := 21.0
const MOON_OUT := 4.0
var _moon_t := 0.0


## Whose lamp is out at `t`, of so many; -1 nopony's.
static func moon_out(t: float, many: int) -> int:
	return int(t / MOON_EVERY) % many if many > 0 and t > 0.0 and fposmod(t, MOON_EVERY) > MOON_EVERY - MOON_OUT else -1


func _watch(g: Dictionary, delta: float, here: Vector2) -> void:
	var n := g.node as Node3D
	if bool(have.get("moon", false)):
		if is_same(g, guards[0]):
			_moon_t += delta
		var out := moon_out(_moon_t, guards.size()) == guards.find(g)
		var cone := g.cone as Node3D
		if cone.visible == out:
			cone.visible = not out
			for l: Light3D in n.find_children("*", "Light3D", true, false):
				l.visible = not out
			if out:
				BarkScript.pop(n, ["Who did that?", "Not again.", "Hello?"][int(_moon_t / MOON_EVERY) % 3], 1.8)
				_snd("res://assets/audio/scenes/gala/moon.wav", n.global_position, -6.0)
		if out:
			g.look = maxf(g.look, 0.1)
			g.sure = 0.0
			g.eye = 0.0
			return
	var at := _flat(n.global_position)
	var look := Vector2(-sin(n.rotation.y), -cos(n.rotation.y))
	var near := 1.6 if at.distance_to(here) < 3.0 else 1.0
	if _grace <= 0.0 and sees(at, look, here):
		g.sure = float(g.sure) + delta * near
		if g.sure >= SURE_YOU * _slow():
			_caught(g)
			return
	else:
		g.sure = maxf(0.0, float(g.sure) - delta)
	var one: Dictionary = {}
	for p in ponies:
		if p.where == WITH and sees(at, look, _flat(p.node.global_position)):
			one = p
			break
	g.eye = float(g.eye) + delta if not one.is_empty() else maxf(0.0, float(g.eye) - delta)
	if g.eye >= SURE * _slow():
		g.eye = 0.0
		BarkScript.pop(n, "Back to bed, sweetheart.", 1.8)
		g.look = 1.6
		g.to = _flat(one.node.global_position)
		CabinetScript._act(n, &"idle")
		_home(one)
	GroundCue.set_color(g.cone, Color(1.0, 0.8, 0.35).lerp(Color(1.0, 0.2, 0.15), clampf(maxf(float(g.sure) / (SURE_YOU * _slow()), float(g.eye) / (SURE * _slow())), 0.0, 1.0)))


## She runs back to the bed she knows, and her gate is shut after her.
func _home(p: Dictionary) -> void:
	_unline(p)
	p.where = RUNS
	var a := p.node as StageActor
	a.express(&"oh", 0.1)
	a.clip(&"gallop")
	var s: Dictionary = stalls[p.stall]
	var side: float = signf(s.x)
	var way := [_p(side * 5.4, 0, _flat(a.global_position).y), _p(side * 5.4, 0, s.z), _stall_at(p.stall)]
	if signf(_flat(a.global_position).x) != side and absf(_flat(a.global_position).x) > 2.7:
		var z := _cross(_flat(a.global_position).y)
		way = [_p(_flat(a.global_position).x, 0, z), _p(side * 5.4, 0, z), _p(side * 5.4, 0, s.z), _stall_at(p.stall)]
	var len_ := a.global_position.distance_to(way[0])
	for i in range(1, way.size()):
		len_ += (way[i] as Vector3).distance_to(way[i - 1])
	a.glide(way, maxf(len_ / 6.4, 0.3)).tween_callback(func() -> void:
		if p.where == RUNS:
			_bed(p))


## The nearest way across between the counters.
static func _cross(z: float) -> float:
	var best := 5.0
	for c: float in [5.0, 16.1, 26.0]:
		if absf(c - z) < absf(best - z):
			best = c
	return best


## In her stall, gate shut, looking out.
func _bed(p: Dictionary) -> void:
	p.where = HOME
	p.kicks = 0
	var a := p.node as StageActor
	a.stop()
	a.global_position = _stall_at(p.stall)
	a.face(_p(0, 0, stalls[p.stall].z))
	a.clip(&"idle")
	a.express(&"worried", 0.0)
	p.face = &"worried"
	_gate(p.stall, false)


func _caught(g: Dictionary) -> void:
	state = BUSY
	caught += 1
	var n := g.node as Node3D
	CabinetScript._act(n, &"idle")
	BarkScript.pop(n, "Visiting hours are over.", 2.0)
	player.set("speed_mult", 0.0)
	await get_tree().create_timer(1.1, false).timeout
	if state != BUSY:
		return
	await _dark(true, 0.3)
	for p in ponies:
		if p.where in [WITH, RUNS]:
			_unline(p)
			_bed(p)
	for q in guards:
		q.sure = 0.0
		q.eye = 0.0
		q.look = 0.0
		CabinetScript._act(q.node, &"walk")
	ranch.call("_place_player", global_position + START, PI)
	line.start(global_position + Vector3(START.x, 0, START.z))
	player.set("speed_mult", PACE)
	_grace = GRACE
	state = ON
	_dark(false, 0.4)


func _dark(on: bool, secs: float) -> void:
	if _veil == null or not is_instance_valid(_veil):
		var layer := CanvasLayer.new()
		layer.layer = 89
		add_child(layer)
		_veil = ColorRect.new()
		_veil.color = Color(0, 0, 0, 0)
		_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_veil)
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0 if on else 0.0, secs)
	await tw.finished


# --- E ---------------------------------------------------------------------------------------------

## The one whose gate you are at, or -1.
func _at_gate(p: Vector3) -> int:
	var q := _flat(p)
	var best := -1
	var d := REACH
	for i in ponies.size():
		if ponies[i].where != HOME:
			continue
		var s: Dictionary = stalls[ponies[i].stall]
		var far := q.distance_to(Vector2(signf(s.x) * (FRONT - 0.9), s.z))
		if far < d:
			d = far
			best = i
	return best


func offer(p: Vector3) -> String:
	if state != ON:
		return ""
	if _at_gate(p) >= 0:
		return "let her out" if bool(have.get("key", false)) else "kick it"
	if _flat(p).distance_to(Vector2(SLIDE.x, SLIDE.z)) < 2.8 and count(WITH) == 0 and count(RUNS) == 0 \
			and (count(READY) > 0 or count(HOME) == 0):
		return "go down"
	return ""


func use() -> bool:
	var said := offer(player.global_position)
	if said == "":
		return false
	if said == "go down":
		state = DONE
		done.emit(_ids(READY), _ids(TAKEN))
		return true
	var p := ponies[_at_gate(player.global_position)]
	if count(WITH) >= LEAD:
		BarkScript.pop(p.node, "I'll wait. Go!", 1.6)
		return true
	if said == "kick it":
		p.kicks += 1
		var at := _stall_at(p.stall)
		_snd("res://assets/audio/scenes/heist/kick.wav", at, 2.0)
		_noise(_flat(player.global_position), HEARD_CELLO if bool(have.get("cello", false)) else HEARD)
		if p.kicks < KICKS:
			return true
	else:
		_snd("res://assets/audio/scenes/heist/keys.wav", _stall_at(p.stall), 0.0)
	_out(p)
	return true


func _out(p: Dictionary) -> void:
	p.where = WITH
	_gate(p.stall, true)
	var a := p.node as StageActor
	a.global_position = _p(signf(stalls[p.stall].x) * (FRONT - 0.2), 0, stalls[p.stall].z)
	a.express(&"happy", 0.1)
	p.face = &"happy"
	line.add(a)


# --- the room ----------------------------------------------------------------------------------------

func _stall_at(i: int) -> Vector3:
	return _p(stalls[i].x, 0, stalls[i].z)


func _slab(swatch: String, size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Factory._swatched(Factory._unit_box(), 0, swatch)
	mi.material_override = GameProps.palette()
	mi.scale = size
	add_child(mi)
	return mi


func _gate(i: int, open: bool) -> void:
	var g := stalls[i].gate as Node3D
	var tw := g.create_tween()
	tw.tween_property(g, "rotation:y", stalls[i].swing if open else 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	(stalls[i].shut as CollisionShape3D).set_deferred("disabled", open)


func _lamp(i: int, on: bool) -> void:
	(stalls[i].bulb as StandardMaterial3D).albedo_color = Color(1.0, 0.16, 0.12) if on else Color(1.0, 0.93, 0.72)
	(stalls[i].light as OmniLight3D).visible = on


func _build() -> void:
	works.call("build")
	_body = StaticBody3D.new()
	_body.collision_layer = LayersScript.TERRAIN
	_body.collision_mask = 0
	add_child(_body)
	var pour := Factory.Pour.new()
	# The shell.
	pour.box("gun_d", Vector3(HALF * 2.0, 0.1, LONG), Vector3(0, -0.12, LONG * 0.5))
	# (No roof: the camera is up there. pen_cam.gd)
	_box(Vector3(HALF * 2.0 + 2.0, 1, LONG + 2.0), Vector3(0, -0.5, LONG * 0.5))
	_box(Vector3(HALF * 2.0 + 2.0, 1, LONG + 2.0), Vector3(0, HIGH + 0.5, LONG * 0.5))
	for s: float in [-1.0, 1.0]:
		pour.box("sky", Vector3(0.3, HIGH, LONG), Vector3(s * (HALF + 0.15), HIGH * 0.5, LONG * 0.5))
		_box(Vector3(1.0, HIGH, LONG), Vector3(s * (HALF + 0.5), HIGH * 0.5, LONG * 0.5))
	for z: float in [-0.15, LONG + 0.15]:
		pour.box("sky", Vector3(HALF * 2.0, HIGH, 0.3), Vector3(0, HIGH * 0.5, z))
		_box(Vector3(HALF * 2.0, HIGH, 1.0), Vector3(0, HIGH * 0.5, z + signf(z) * 0.35))
	# A checkered floor, washed often.
	var tiles := [[], []]
	for i in 22:
		for j in 30:
			(tiles[(i + j) % 2] as Array).append(Transform3D(Basis.from_scale(Vector3(0.985, 0.1, 0.985)), Vector3(-HALF + 0.5 + i, -0.05, 0.5 + j)))
	for k in 2:
		works.call("_scatter", self, Factory._swatched(Factory._unit_box(), 0, ["tile", "tile_l"][k]), tiles[k], GameProps.palette())
	stalls = []
	for z in ROWS:
		for s: float in [-1.0, 1.0]:
			_stall(pour, s, z)
	# Solid between and beside the rows.
	for s: float in [-1.0, 1.0]:
		for q: Array in [[0.0, 6.0], [15.0, 17.0], [26.0, LONG]]:
			var mid: float = (q[0] + q[1]) * 0.5
			var w: float = q[1] - q[0]
			pour.box("sky", Vector3(HALF - FRONT, HIGH, w), Vector3(s * (HALF + FRONT) * 0.5, HIGH * 0.5, mid))
			pour.box("white", Vector3(0.12, 0.3, w), Vector3(s * (FRONT - 0.05), 0.15, mid))
			_box(Vector3(HALF - FRONT, HIGH, w), Vector3(s * (HALF + FRONT) * 0.5, HIGH * 0.5, mid))
	# Lost property: what they had on when they came, sorted by nopony.
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for c in COUNTERS:
		var m := c.get_center()
		pour.box("sun", Vector3(c.size.x - 0.2, COUNTER_H - 0.14, c.size.y - 0.2), Vector3(m.x, (COUNTER_H - 0.14) * 0.5, m.y))
		pour.box("white", Vector3(c.size.x, 0.14, c.size.y), Vector3(m.x, COUNTER_H - 0.07, m.y))
		pour.box("sun_d", Vector3(c.size.x - 0.1, 0.2, c.size.y - 0.1), Vector3(m.x, 0.1, m.y))
		_box(Vector3(c.size.x, COUNTER_H, c.size.y), Vector3(m.x, COUNTER_H * 0.5, m.y))
		for i in (9 if c.size.y > 2.0 else 0):
			var id: String = ["fac_hat", "fac_doll", "fac_bags"][i % 3]
			pour.put(id, Factory._xf(m.x + rng.randf_range(-2.0, 2.0), COUNTER_H + 0.35 * float(id != "fac_hat"), c.position.y + 0.6 + i * (c.size.y - 1.2) / 8.0, rng.randf_range(0, TAU)), ["pink", "teal", "violet_l", "red", "orange"][rng.randi() % 5])
	# The way out, for those who do not walk.
	var mouth := Factory._xf(0, 0, LONG - 0.1, PI)
	pour.put("fac_portal", mouth)
	pour.box("black", Vector3(2.9, 3.0, 0.1), Vector3(0, 1.5, LONG - 0.05))
	pour.box("sun", Vector3(2.8, 0.16, 2.0), Vector3(0, 0.08, LONG - 1.0))
	pour.stand(self, "Pens")
	for z: float in [5.0, 16.0, 26.5]:
		for x: float in [-5.0, 5.0]:
			works.call("_lamp", self, Vector3(x, 4.2, z), Color(1.0, 0.86, 0.62), 9.5, 0.75)
	works.call("_lamp", self, Vector3(0, 2.6, 27.6), Color(1.0, 0.85, 0.3), 5.0, 1.3)


## One of them: three walls, a mattress, a gate of white bars, and a lamp over it.
func _stall(pour: Factory.Pour, side: float, z: float) -> void:
	var mid := side * (HALF + FRONT) * 0.5
	var deep := HALF - FRONT
	for s: float in [-0.5, 0.5]:
		pour.box("sun", Vector3(deep, 2.5, 0.16), Vector3(mid, 1.25, z + s * STALL))
		pour.box("white", Vector3(deep + 0.1, 0.14, 0.26), Vector3(mid, 2.55, z + s * STALL))
		_box(Vector3(deep, 3.0, 0.2), Vector3(mid, 1.5, z + s * STALL))
	pour.box("tile_l", Vector3(0.1, 2.5, STALL), Vector3(side * (HALF - 0.05), 1.25, z))
	pour.box("pink_l", Vector3(1.1, 0.24, 2.1), Vector3(side * (HALF - 0.8), 0.14, z))
	pour.box("white", Vector3(0.8, 0.16, 0.5), Vector3(side * (HALF - 0.8), 0.32, z + 0.72))
	pour.box("white", Vector3(0.18, 0.3, STALL), Vector3(side * FRONT, 2.85, z))
	pour.put("sun_tag", Factory._xf(side * (FRONT - 0.12), 2.62, z + 0.95, -side * PI * 0.5))
	var hinge := Node3D.new()
	add_child(hinge)
	hinge.position = Vector3(side * FRONT, 0, z - STALL * 0.5 + 0.12)
	var bars := Factory.Pour.new()
	for i in 6:
		bars.box("white", Vector3(0.1, 1.7, 0.12), Vector3(0, 0.95, 0.2 + i * 0.47))
	for y: float in [0.3, 1.55]:
		bars.box("cream", Vector3(0.14, 0.14, STALL - 0.3), Vector3(0, y, (STALL - 0.24) * 0.5))
	bars.stand(hinge, "Gate")
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.34
	bulb.mesh = ball
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.93, 0.72)
	bulb.material_override = m
	add_child(bulb)
	bulb.position = Vector3(side * (FRONT - 0.15), 3.2, z)
	var l: OmniLight3D = works.call("_lamp", self, Vector3(side * (FRONT - 0.7), 2.6, z), Color(1.0, 0.16, 0.12), 4.5, 2.4)
	l.visible = false
	var shut := _box(Vector3(0.3, 2.4, STALL), Vector3(side * FRONT, 1.2, z))
	# Out into the aisle and flat against the next stall's front.
	stalls.append({"x": side * 9.0, "z": z, "gate": hinge, "swing": -side * 1.45, "bulb": m, "light": l, "shut": shut})


func _box(size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	_body.add_child(cs)
	return cs



func _snd(path: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = load(path)
	s.volume_db = db
	s.pitch_scale = pitch
	s.unit_size = 10.0
	s.max_distance = 60.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		s.bus = &"Effects"
	add_child(s)
	s.global_position = at
	s.finished.connect(s.queue_free)
	s.play()
