extends Node3D
## CLOUD UNDERHOOF (docs/AREA_CLOUDSDALE.md). What it is to be on one, and all of Cloudsdale's playing:
##
##   Bounce   cloud gives you back most of a fall. Hold jump and it gives you all of it. Press jump just as
##            you land and it gives you more: four steps, to a good seven metres.
##   Push     run into a loose one and it goes.
##   Ride     come down on a loose one and it is yours to lean on; jump off when you like.
##   Buck     hind legs. White ones fly. Rain rains, snow snows, thunder does what thunder does.
##
## Nothing here can be failed. Whoever goes over the edge is met by a cloud coming the other way.
##
## Reads the player after her own tick and hands her back her vertical speed; player.gd's `springy` keeps
## its own jump out of the way meanwhile. The cloud's skin gives where a hoof is: `dents` in cloud.gdshader.

## What she came down on, and from how high above it (metres).
signal landed(on: Node3D, height: float)
signal bucked(l: Loose, way: Vector3)
signal struck(l: Loose)

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")

## How high each bounce goes.
const HEIGHTS: Array[float] = [1.15, 2.0, 3.4, 5.2, 7.2]
## Pressed this long before the landing, or after it, counts as on it.
const EARLY := 0.17
const LATE := 0.13
const PEAR := 9.8
const STAND := 0.62
const WHITE := Color(1, 1, 1, 0)
const KINDS := {&"white": Color(1, 1, 1, 0), &"rain": Color(0.52, 0.70, 0.98, 0.85), &"snow": Color(0.66, 0.93, 1.0, 0.75),
	&"storm": Color(0.40, 0.36, 0.62, 0.95), &"ride": Color(1.0, 0.84, 0.92, 0.75), &"spent": Color(0.80, 0.80, 0.90, 0.5)}


## A cloud that is nopony's yet.
class Loose:
	extends Node3D
	var kind: StringName = &"white"
	var vel := Vector3.ZERO
	## Where it hangs when nothing is happening to it.
	var hang := 0.0
	var size := 1.0
	var press := 0.0
	var press_v := 0.0
	var axis := Vector3.UP
	## Free of the push and the ride (a cloud with somewhere to be).
	var busy := false
	var fly := 0.0
	var skin: MeshInstance3D
	var body: StaticBody3D
	var tag := {}

	func top() -> float:
		return global_position.y + 0.72 * size

	func dress(k: StringName) -> void:
		kind = k
		skin.set_instance_shader_parameter(&"load", KINDS[k])


var ranch: Node3D
var player: CharacterBody3D
## She is on cloud ground.
var on := false:
	set(v):
		on = v
		if player != null:
			player.set("springy", v)
			player.set("hop_blocked", v)
			player.set("air_control", 0.95 if v else _air_was)
			if not v:
				_leave()
var loose: Array[Loose] = []
## Flat floors, [Vector3 middle, radius]: a loose one hangs a little over them.
var floors: Array = []
var level := 0
var riding: Loose
## Hands off (a scene has her).
var held := false
## The last place she stood that will still be there.
var safe := Vector3.ZERO
var best := 0
var wind := Callable()

var _air_was := 0.35
var _air := false
var _air_t := 0.0
var _fall := 0.0
var _press_t := 9.0
var _late := 0.0
var _since := 0.0
var _off := 0.0
var _mount_t := 0.0
var _under: Node3D
var _sink := 0.0
var _sink_v := 0.0
var _rest_y := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _scooping := false


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "CloudFeel"
	ranch = ranch_
	player = player_
	process_physics_priority = 20
	process_priority = -5
	_air_was = float(player.get("air_control"))
	_rest_y = (player.get("_visuals_rest") as Vector3).y
	_make_bits()
	_make_dents()


func _leave() -> void:
	_drop()
	_air = false
	level = 0
	_sink = 0.0
	var r: Vector3 = player.get("_visuals_rest")
	player.set("_visuals_rest", Vector3(r.x, _rest_y, r.z))
	player.set("speed_mult", 1.0)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.scale = Vector3.ONE


static func speed_for(height: float) -> float:
	return sqrt(2.0 * PEAR * height)


# --- her --------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if on and e.is_action_pressed("jump") and not e.is_echo():
		_press_t = 0.0


func _physics_process(delta: float) -> void:
	if not on or player == null:
		return
	# A press held across a scene is not a press.
	if Input.is_action_just_pressed("jump"):
		_press_t = 0.0
	else:
		_press_t += delta
	for l in loose:
		_drift(l, delta)
	_apart(delta)
	if held or _scooping or not player.is_physics_processing():
		return
	if riding != null:
		_ride(delta)
		return
	var floored := player.is_on_floor() and player.velocity.y < 0.5
	if _air:
		_air_t += delta
		if floored and _air_t > 0.05:
			_land()
		else:
			_since += delta
			if _late > 0.0:
				_late -= delta
				if _press_t <= delta * 1.5:
					level = mini(level + 1, HEIGHTS.size() - 1)
					_launch(HEIGHTS[level], true)
					player.velocity.y -= PEAR * _since
			_fall = maxf(_fall, -player.velocity.y) if player.velocity.y < 0.0 else 0.0
	elif not floored:
		_off += delta
		if _off < 0.12 and _press_t < 0.05:
			_launch(HEIGHTS[0], false)
		elif _off > 0.12:
			_air = true
			_air_t = 0.0
			_fall = 0.0
	else:
		_off = 0.0
		_stand(delta)
	_wade(delta)
	if player.global_position.y < safe.y - 13.0 and safe != Vector3.ZERO:
		_scoop()


## What is under her hooves: the thing that said it was cloud, or null for stone.
func _ground() -> Node3D:
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		if c.get_normal().y > 0.5 and c.get_collider() is Node and (c.get_collider() as Node).has_meta(&"cloud"):
			return (c.get_collider() as Node).get_meta(&"cloud")
	return null


func _stand(delta: float) -> void:
	var g := _ground()
	if g != null:
		_under = g
	if not g is Loose:
		safe = player.global_position
	if _press_t < 0.12:
		level = 0
		_launch(HEIGHTS[0] if g == null else HEIGHTS[1] * 0.8, false)
		level = 1 if g != null else 0
		return
	if g is Loose and not (g as Loose).busy and not (g as Loose).tag.has("no_ride"):
		_mount_t += delta
		if _mount_t > 0.10:
			_mount(g as Loose)
	else:
		_mount_t = 0.0


func _land() -> void:
	var g := _ground()
	_under = g
	_air = false
	_off = 0.0
	var soft := g != null
	if not soft:
		level = 0
		landed.emit(null, 0.0)
		return
	var hard := clampf(_fall / 9.0, 0.15, 1.3)
	_dent_at(player.global_position, 0.22 + 0.42 * hard, 1.0 + 0.55 * hard)
	_sink_v -= 2.4 * hard
	_squash_v += 3.2 * hard
	puffs(player.global_position, 3 + int(hard * 6.0), 1.4 + hard * 2.0)
	if g is Loose:
		var l := g as Loose
		l.press_v += 3.0 * hard
		l.axis = Vector3.UP
		l.vel.y -= 1.6 * hard
	if not g is Loose:
		safe = player.global_position
	if g.has_meta(&"give"):
		g.set_meta(&"give_v", float(g.get_meta(&"give_v", 0.0)) - 4.0 * hard)
	var height := _fall * _fall / (2.0 * PEAR)
	if _press_t <= EARLY:
		level = mini(level + 1, HEIGHTS.size() - 1)
		_launch(HEIGHTS[level], true)
	elif Input.is_action_pressed("jump"):
		level = maxi(level, 1)
		_launch(HEIGHTS[level], false)
	elif g is Loose and not (g as Loose).busy and not (g as Loose).tag.has("no_ride"):
		_mount(g as Loose)
	else:
		snd("land", player.global_position, -6.0 + 5.0 * hard)
		var back := _fall * 0.40
		if back > 1.7:
			player.velocity.y = back
			_air = true
			_air_t = 0.0
			_since = 0.0
			_late = LATE
			_fall = 0.0
		else:
			level = 0
	landed.emit(g, height)


## Up, `perfect` when she asked for it on the beat.
func _launch(height: float, perfect: bool) -> void:
	player.velocity.y = speed_for(height)
	_air = true
	_air_t = 0.0
	_late = 0.0
	_since = 0.0
	_fall = 0.0
	_off = 0.0
	_press_t = 9.0
	_squash_v -= 3.4 + 0.5 * level
	if _under == null and not perfect:
		return
	const TUNE: Array[float] = [1.0, 1.122, 1.260, 1.498, 1.682]
	snd("bounce", player.global_position, -7.0 + level, 12.0, TUNE[level])
	if perfect:
		best = maxi(best, level)
		snd("perfect", player.global_position, -12.0 + level * 1.5, 12.0, TUNE[level])
		ring(player.global_position, 0.8 + 0.5 * level)
		puffs(player.global_position, 6 + level * 3, 2.6 + level * 0.8)
		if level >= 3:
			_kick(0.12)
	if player.has_method("play_once") and level >= 3:
		_tumble()


## The high ones turn her over once.
func _tumble() -> void:
	var tw := create_tween()
	var up := speed_for(HEIGHTS[level]) / PEAR
	tw.tween_property(player, "flip", -TAU, up * 1.1).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(up * 0.25)
	tw.tween_callback(func() -> void: player.set("flip", 0.0))


func _kick(amount: float) -> void:
	var rig: Object = ranch.get("_rig") if ranch != null else null
	if rig != null and rig.has_method("add_trauma"):
		rig.call("add_trauma", amount)


# --- falling off ----------------------------------------------------------------------------------

var _net: Loose
func _scoop() -> void:
	_scooping = true
	level = 0
	if _net == null:
		_net = make_loose(&"white", player.global_position, 1.25)
		loose.erase(_net)
		_net.body.collision_layer = 0
	_net.visible = true
	var from := player.global_position
	var to := safe + Vector3(0, 0.9, 0)
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	snd("whoosh", from, 0.0)
	var secs := clampf(0.9 + (to.y - from.y + flat) * 0.03, 1.1, 1.9)
	_net.global_position = from - Vector3(0, 7.0, 0)
	var met := from - Vector3(0, 2.6, 0)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# It comes up to meet her, takes the weight, and goes back up with her on it.
	tw.tween_method(func(k: float) -> void:
		_net.global_position = (from - Vector3(0, 7.0, 0)).lerp(met - Vector3(0, STAND, 0), k)
		player.call("carry_to", from.lerp(met, k), true), 0.0, 1.0, 0.28)
	tw.tween_callback(func() -> void:
		snd("bounce", met, -4.0, 12.0, 0.75)
		_net.press_v = 4.0
		_net.axis = Vector3.UP
		_squash_v += 3.0
		puffs(met, 10, 3.0))
	tw.tween_method(func(k: float) -> void:
		var p := met.lerp(to, k)
		p.y = lerpf(met.y - 1.2 * sin(PI * minf(k * 3.0, 1.0)), to.y + 1.6, smoothstep(0.0, 0.75, k)) - 1.6 * smoothstep(0.75, 1.0, k)
		_net.global_position = p - Vector3(0, STAND, 0)
		_settle(_net, 0.016)
		player.call("carry_to", p, true), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		player.call("let_go")
		player.velocity = Vector3.ZERO
		_scooping = false
		_air = true
		_air_t = 0.0
		_fall = 0.0
		var gone := _net.create_tween()
		gone.tween_property(_net, "global_position", _net.global_position - Vector3(0, 6, 0), 0.9).set_ease(Tween.EASE_IN)
		gone.tween_callback(func() -> void: _net.visible = false))


# --- loose ones ----------------------------------------------------------------------------------------

func make_loose(kind: StringName, at: Vector3, size := 1.0) -> Loose:
	var l := Loose.new()
	add_child(l)
	l.global_position = at
	l.hang = at.y
	l.size = size
	var m := GameProps.make_cloud(&"cl_loose_a" if loose.size() % 2 == 0 else &"cl_loose_b")
	l.add_child(m)
	m.scale = Vector3.ONE * size
	m.rotation.y = loose.size() * 1.3
	l.skin = m.find_children("*", "MeshInstance3D", true, false)[0]
	l.skin.visibility_range_end = 150.0
	l.body = StaticBody3D.new()
	l.body.collision_layer = 0
	l.body.collision_mask = 0
	l.body.set_meta(&"cloud", l)
	l.body.set_meta(&"step_surface", &"hoof_cloud")
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.42 * size
	cy.height = 0.5
	cs.shape = cy
	cs.position.y = 0.72 * size - 0.35
	l.body.add_child(cs)
	l.add_child(l.body)
	l.dress(kind)
	loose.append(l)
	return l


func drop_loose(l: Loose) -> void:
	if riding == l:
		_drop()
	loose.erase(l)
	l.queue_free()


## The floor's height under a place, or -INF.
func floor_at(p: Vector3) -> float:
	var y := -INF
	for f: Array in floors:
		var m: Vector3 = f[0]
		if Vector2(p.x - m.x, p.z - m.z).length() < float(f[1]) and m.y < p.y + 1.0:
			y = maxf(y, m.y)
	return y


func _drift(l: Loose, delta: float) -> void:
	_settle(l, delta)
	if l.busy or l == riding:
		return
	var p := l.global_position
	var fl := floor_at(p)
	var rest := l.hang
	if fl > -INF:
		rest = fl + 0.78 * l.size
	# On top of another.
	for o in loose:
		if o != l and not o.busy and o.global_position.y < p.y - 0.5 and Vector2(o.global_position.x - p.x, o.global_position.z - p.z).length() < 1.35:
			rest = maxf(rest, o.global_position.y + 1.18 * o.size)
	if fl == -INF and l.fly <= 0.0:
		l.hang = lerpf(l.hang, p.y, 0.02)
	if l.fly > 0.0:
		l.fly -= delta
		l.vel.y -= 7.0 * delta
		if p.y < rest and l.vel.y < 0.0:
			l.fly = 0.0
			l.press_v += 2.0
			l.axis = Vector3.UP
	else:
		l.vel.y += ((rest + 0.05 * sin(Time.get_ticks_msec() * 0.0012 + l.get_index())) - p.y) * 16.0 * delta
		l.vel.y *= exp(-3.4 * delta)
		var d := exp(-1.15 * delta)
		l.vel.x *= d
		l.vel.z *= d
	if wind.is_valid():
		l.vel += (wind.call(l) as Vector3) * delta
	l.global_position = p + l.vel * delta
	l.body.constant_linear_velocity = Vector3(l.vel.x, 0, l.vel.z)
	# It is only there from above; from the side she goes in up to the shoulder and it goes.
	l.body.collision_layer = LayersScript.PROPS if player.global_position.y > l.top() - 0.16 and player.velocity.y < 3.0 else 0


## Its own softness: squashed along `axis`, and back, twice.
func _settle(l: Loose, delta: float) -> void:
	l.press_v += (-l.press * 95.0 - l.press_v * 7.0) * delta
	l.press = clampf(l.press + l.press_v * delta, -0.45, 0.55)
	l.skin.set_instance_shader_parameter(&"squash", Vector4(l.axis.x, l.axis.y, l.axis.z, l.press))


func _apart(delta: float) -> void:
	for i in loose.size():
		for j in range(i + 1, loose.size()):
			var a := loose[i]
			var b := loose[j]
			var d := b.global_position - a.global_position
			if absf(d.y) > 0.8 or a.busy or b.busy:
				continue
			d.y = 0.0
			var reach := 1.18 * (a.size + b.size)
			var r := d.length()
			if r < reach and r > 0.01:
				var f := d / r * (reach - r) * 9.0 * delta
				var hit := (a.vel - b.vel).dot(d / r)
				if hit > 1.2 and a.press < 0.1:
					for l: Loose in [a, b]:
						l.axis = d / r
						l.press_v += hit * 0.5
					snd("hoof_cloud_1", a.global_position, 0.0, 10.0, 0.7)
				if a != riding:
					a.vel -= f
				if b != riding:
					b.vel += f + (d / r) * maxf(hit, 0.0) * 6.0 * delta


## Running into them.
var _pushing := 0.0
func _wade(delta: float) -> void:
	var p := player.global_position
	var go := Vector3(player.velocity.x, 0, player.velocity.z)
	var slow := 1.0
	var pushed := false
	for l in loose:
		if l.busy or l == riding or l.fly > 0.6:
			continue
		var d := l.global_position - p
		if absf(d.y - 0.3) > 1.15 or p.y > l.top() - 0.2:
			continue
		d.y = 0.0
		var r := d.length()
		var reach := 1.45 * l.size + 0.25
		if r > reach or r < 0.01:
			continue
		var n := d / r
		var into := go.dot(n)
		# Out of its way sideways, along with her forwards.
		var want := n * maxf(into, 0.0) * 1.12 + n * (reach - r) * 1.6
		var step := (want - Vector3(l.vel.x, 0, l.vel.z)).limit_length(26.0 * delta)
		if want.length() > 0.2:
			l.vel += step
		if into > 1.0:
			pushed = true
			slow = 0.80
			l.axis = n
			l.press_v += (0.26 - l.press) * 60.0 * delta
	_pushing = move_toward(_pushing, 1.0 if pushed else 0.0, delta * 5.0)
	player.set("speed_mult", slow)
	_loop("push_loop", -16.0 + 8.0 * _pushing if _pushing > 0.02 else -80.0)


# --- riding --------------------------------------------------------------------------------------------------

const RIDE_TOP := 8.2
var _lean := Vector3.ZERO

func _mount(l: Loose) -> void:
	riding = l
	_mount_t = 0.0
	level = 0
	l.body.collision_layer = 0
	l.press_v += 1.6
	l.axis = Vector3.UP
	l.vel += Vector3(player.velocity.x, 0, player.velocity.z) * 0.35
	snd("land", l.global_position, -2.0)


func _ride(delta: float) -> void:
	var l := riding
	var want := Vector3.ZERO
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input != Vector2.ZERO:
		var b: Basis = player.call("_movement_basis")
		want = (b.x * input.x + b.z * input.y).normalized() * input.length() * RIDE_TOP
	var flat := Vector3(l.vel.x, 0, l.vel.z)
	flat = flat.move_toward(want, (7.5 if want != Vector3.ZERO else 2.6) * delta)
	if wind.is_valid():
		flat += (wind.call(l) as Vector3) * delta
	l.vel = Vector3(flat.x, l.vel.y, flat.z)
	var fl := floor_at(l.global_position)
	var rest := l.hang if fl == -INF else fl + 0.78 * l.size
	l.vel.y += ((rest + 0.09 * sin(Time.get_ticks_msec() * 0.002)) - l.global_position.y) * 14.0 * delta
	l.vel.y *= exp(-3.0 * delta)
	l.global_position += l.vel * delta
	_lean = _lean.lerp(flat - want if want != Vector3.ZERO else Vector3.ZERO, 1.0 - exp(-5.0 * delta))
	l.rotation = Vector3(clampf(flat.z * 0.022, -0.2, 0.2), l.rotation.y, clampf(-flat.x * 0.022, -0.2, 0.2))
	player.call("carry_to", l.global_position + Vector3(0, STAND * l.size - l.press * 0.6, 0), true)
	if flat.length() > 4.0 and randf() < delta * 9.0:
		bit(l.global_position - flat.normalized() * 1.2 + Vector3(randf_range(-0.5, 0.5), -0.2, randf_range(-0.5, 0.5)), -flat * 0.1, 0.5, 0.9)
	if _press_t < 0.1:
		var v := flat
		_drop()
		level = 1
		_under = l
		player.velocity = Vector3(v.x, 0, v.z)
		_launch(HEIGHTS[1], false)
		player.velocity.x = v.x
		player.velocity.z = v.z
		l.press_v += 3.0
		l.vel.y -= 2.0


func _drop() -> void:
	if riding == null:
		return
	riding.rotation = Vector3(0, riding.rotation.y, 0)
	riding = null
	player.call("let_go")


## Sat on one that goes by itself (the way up, the draught): it only holds her there.
func seat(l: Loose) -> void:
	held = true
	player.call("carry_to", l.global_position + Vector3(0, STAND * l.size - l.press * 0.6, 0), true)


# --- bucking ----------------------------------------------------------------------------------------------------

var _bucking := false
## The one her hind legs would find.
func near() -> Loose:
	if not on or held or _bucking or _scooping:
		return null
	if riding != null:
		return null
	var p := player.global_position
	var bestd := 3.1
	var out: Loose = null
	for l in loose:
		if l.busy and String(l.tag.get("mine", "")) != "load" or l.tag.has("quiet"):
			continue
		var d := l.global_position - p
		if absf(d.y) > 1.9:
			continue
		var r := Vector2(d.x, d.z).length() - 0.4 * (l.size - 1.0) - (1.1 if l.busy else 0.0)
		if r < bestd:
			bestd = r
			out = l
	return out


func buck(l: Loose) -> void:
	if l == null or _bucking:
		return
	_bucking = true
	var way := l.global_position - player.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else -player.global_basis.z
	# Turned round: it is the hind legs that do it.
	# (In an eighth of a second, before the hooves go: about face in one frame her head jumped 0.7 m.)
	var from: float = (player.get("visuals") as Node3D).rotation.y
	var to := atan2(way.x, way.z)
	player.velocity = Vector3(0, player.velocity.y, 0)
	player.call("play_once", &"buck")
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: player.call("face", lerp_angle(from, to, k)), 0.0, 1.0, 0.13)
	tw.tween_interval(0.17)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(l):
			return
		l.axis = way
		l.press_v += 9.0
		snd("buck", l.global_position, 0.0, 16.0)
		_kick(0.22)
		puffs(l.global_position - way * 1.0, 12, 4.0)
		bucked.emit(l, way)
		if not l.busy and not l.tag.has("mine"):
			send(l, way))
	tw.tween_interval(0.34)
	tw.tween_callback(func() -> void: _bucking = false)


## Off it goes, and does what it is full of.
func send(l: Loose, way: Vector3) -> void:
	l.vel = way * 9.5 + Vector3(0, 5.2, 0)
	l.fly = 1.6
	do_it(l)


func do_it(l: Loose) -> void:
	match l.kind:
		&"rain":
			pour(l, false)
		&"snow":
			pour(l, true)
		&"storm":
			strike(l)


var _pour_mats := {}
## Rain or snow out of the bottom of one, for a few seconds.
func pour(l: Node3D, snow: bool, secs := 2.6, wide := 1.0) -> void:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.1 * wide, 0.1, 0.8 * wide)
	pm.direction = Vector3.DOWN
	pm.spread = 25.0 if snow else 2.0
	pm.initial_velocity_min = 0.7 if snow else 7.0
	pm.initial_velocity_max = 1.5 if snow else 9.0
	pm.gravity = Vector3(0, -0.7 if snow else -9.0, 0)
	pm.angle_min = -180.0
	pm.angle_max = 180.0 if snow else -180.0
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	if snow:
		pm.angular_velocity_min = -90.0
		pm.angular_velocity_max = 90.0
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.7
		pm.turbulence_noise_scale = 3.0
	p.process_material = pm
	p.amount = int((70 if snow else 110) * wide * wide)
	p.lifetime = 3.0 if snow else 0.6
	p.draw_pass_1 = _drop_mesh(snow)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = -0.35
	p.visibility_aabb = AABB(Vector3(-6, -14, -6), Vector3(12, 16, 12))
	l.add_child(p)
	snd("snow" if snow else "rain_loop", l.global_position, -4.0, 12.0)
	var tw := p.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(func() -> void: p.emitting = false)
	tw.tween_interval(p.lifetime)
	tw.tween_callback(p.queue_free)


func _drop_mesh(snow: bool) -> Mesh:
	if _pour_mats.has(snow):
		return _pour_mats[snow]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh: Mesh
	if snow:
		m.albedo_texture = flake_dot()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		var q := QuadMesh.new()
		q.size = Vector2(0.20, 0.20)
		mesh = q
	else:
		m.albedo_color = Color(0.55, 0.78, 1.0, 0.75)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		var q := QuadMesh.new()
		q.size = Vector2(0.035, 0.5)
		mesh = q
	mesh.surface_set_material(0, m)
	_pour_mats[snow] = mesh
	return mesh


static var _dot: ImageTexture
## A six-armed flake, painted small.
static func flake_dot(arms := PackedFloat32Array([0.45, 0.72])) -> ImageTexture:
	var plain := arms.size() == 2 and is_equal_approx(arms[0], 0.45)
	if plain and _dot != null:
		return _dot
	const S := 64
	var img := Image.create(S, S, true, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var v := Vector2(x - S * 0.5 + 0.5, y - S * 0.5 + 0.5) / (S * 0.5)
			var a := 0.0
			var ang := fposmod(v.angle() + PI / 6.0, PI / 3.0) - PI / 6.0
			var r := v.length()
			var q := Vector2(cos(ang), absf(sin(ang))) * r
			if q.x < 0.92:
				a = maxf(a, 1.0 - smoothstep(0.045, 0.10, q.y))
			for b in arms:
				# A barb on each side of the arm.
				var d := (q - Vector2(b, 0.0)).rotated(-0.9)
				if d.x > 0.0 and d.x < 0.26:
					a = maxf(a, 1.0 - smoothstep(0.035, 0.09, absf(d.y)))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	if plain:
		_dot = t
	return t


## A bolt out of it, down to whatever is there.
func strike(l: Node3D, to := Vector3.INF, loud := true) -> void:
	var from := l.global_position
	var end := to if to != Vector3.INF else from - Vector3(0, 4.0, 0)
	if to == Vector3.INF:
		var fl := floor_at(from)
		if fl > -INF:
			end.y = fl
	zap(from, end, 0.16, 0.30)
	if l is Loose:
		var skin := (l as Loose).skin
		var tw := skin.create_tween()
		tw.tween_method(func(k: float) -> void: skin.set_instance_shader_parameter(&"glow", k), 1.0, 0.0, 0.45)
		struck.emit(l)
	if loud:
		snd("thunder", from, 0.0, 22.0)
		_kick(0.3)


static var _bolt_mat: StandardMaterial3D
## Lightning, drawn: a crooked yellow line with a white heart, from here to there.
func zap(a: Vector3, b: Vector3, thick: float, life: float, seed_ := -1) -> MeshInstance3D:
	if _bolt_mat == null:
		_bolt_mat = StandardMaterial3D.new()
		_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bolt_mat.vertex_color_use_as_albedo = true
		_bolt_mat.vertex_color_is_srgb = true
		_bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	if seed_ >= 0:
		rng.seed = seed_
	var len := a.distance_to(b)
	var n := clampi(int(len / 0.7), 3, 16)
	var along := (b - a) / maxf(len, 0.01)
	var cam := get_viewport().get_camera_3d()
	var eye := (cam.global_position - (a + b) * 0.5).normalized() if cam != null else Vector3.BACK
	var side := along.cross(eye).normalized()
	var pts: Array[Vector3] = [a]
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * rng.randf_range(0.14, 0.34) * (1.0 if i % 2 else -1.0) * minf(len * 0.25, 1.2))
	pts.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pass_: Array in [[1.0, Color("ffd21f"), 0.0], [0.45, Color("fffbe0"), 0.02]]:
		for i in n:
			var w0 := side * thick * float(pass_[0]) * (1.0 - 0.6 * float(i) / n)
			var w1 := side * thick * float(pass_[0]) * (1.0 - 0.6 * float(i + 1) / n)
			var up := eye * float(pass_[2])
			for v: Vector3 in [pts[i] - w0, pts[i] + w0, pts[i + 1] + w1, pts[i] - w0, pts[i + 1] + w1, pts[i + 1] - w1]:
				st.set_color(pass_[1])
				st.add_vertex(v - a + up)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _bolt_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = a
	if life > 0.0:
		var tw := mi.create_tween()
		tw.tween_interval(life * 0.35)
		tw.tween_property(mi, "visible", false, 0.0)
		tw.tween_interval(life * 0.15)
		tw.tween_property(mi, "visible", true, 0.0)
		tw.tween_interval(life * 0.5)
		tw.tween_callback(mi.queue_free)
	return mi


# --- the skin of it ------------------------------------------------------------------------------------------------

const DENTS := 10
var _dents: Array[Dictionary] = []
var _next := 1
var _trail := Vector3.ZERO

func _make_dents() -> void:
	for i in DENTS:
		_dents.append({"p": Vector3.ZERO, "d": 0.0, "v": 0.0, "w": 1.0, "to": 0.0})


## Pressed in at a place, and let go: it comes back with a wobble.
func _dent_at(p: Vector3, deep: float, wide: float) -> void:
	var e := _dents[_next]
	_next = 1 + (_next % 6)
	e.p = p
	e.d = maxf(e.d if (e.p as Vector3).distance_to(p) < 0.5 else 0.0, deep * 0.4)
	e.v = deep * 9.0
	e.w = wide
	e.to = 0.0


## Somepony standing still (7 to 9).
func rest_dent(i: int, p: Vector3, deep := 0.12) -> void:
	_dents[7 + i % 3].merge({"p": p, "d": deep, "v": 0.0, "w": 0.8, "to": deep}, true)


func _process(delta: float) -> void:
	_move_bits(delta)
	if not on or player == null:
		return
	delta = minf(delta, 0.05)
	var p := player.global_position
	var her := _dents[0]
	var down := player.is_on_floor() and riding == null and _under != null and not _under is Loose and not _scooping
	her.p = p
	her.w = 0.86
	her.to = 0.17 if down else 0.0
	if down and p.distance_to(_trail) > 0.75:
		_trail = p
		_dent_at(p, 0.13, 0.62)
	var arr := PackedVector4Array()
	var wide := PackedFloat32Array()
	for e in _dents:
		e.v += ((float(e.to) - float(e.d)) * 130.0 - float(e.v) * 11.0) * delta
		e.d += float(e.v) * delta
		if absf(e.d) < 0.002 and absf(e.v) < 0.02 and float(e.to) == 0.0:
			e.d = 0.0
		var q: Vector3 = e.p
		arr.append(Vector4(q.x, q.y, q.z, e.d))
		wide.append(e.w)
	var m := GameProps.cloud()
	m.set_shader_parameter(&"dents", arr)
	m.set_shader_parameter(&"wide", wide)
	# She goes down with it.
	var want := -0.13 if down else 0.0
	_sink_v += ((want - _sink) * 130.0 - _sink_v * 11.0) * delta
	_sink = clampf(_sink + _sink_v * delta, -0.42, 0.08)
	if not down and _sink > 0.0:
		_sink = 0.0
	var r: Vector3 = player.get("_visuals_rest")
	player.set("_visuals_rest", Vector3(r.x, _rest_y + _sink, r.z))
	# Squashed flat, drawn out long.
	_squash_v += (-_squash * 170.0 - _squash_v * 12.0) * delta
	_squash = clampf(_squash + _squash_v * delta, -0.20, 0.26)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.scale = Vector3(1.0 + _squash * 0.55, 1.0 - _squash, 1.0 + _squash * 0.55)


# --- bits of it ------------------------------------------------------------------------------------------------------

const BITS := 64
var _bits: MultiMesh
var _bit: Array[Dictionary] = []
var _bit_i := 0

func _make_bits() -> void:
	var src := GameProps.make_cloud(&"cl_small")
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_bits = MultiMesh.new()
	_bits.transform_format = MultiMesh.TRANSFORM_3D
	_bits.mesh = mi.mesh
	_bits.instance_count = BITS
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _bits
	mmi.material_override = GameProps.cloud()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-4000, -4000, -4000), Vector3(8000, 8000, 8000))
	mmi.top_level = true
	add_child(mmi)
	for i in BITS:
		_bit.append({"t": 9.0, "life": 1.0, "p": Vector3.ZERO, "v": Vector3.ZERO, "s": 1.0, "r": randf() * TAU})
		_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	src.free()


func bit(p: Vector3, v: Vector3, size: float, life: float) -> void:
	_bit[_bit_i].merge({"t": 0.0, "life": life, "p": p, "v": v, "s": size}, true)
	_bit_i = (_bit_i + 1) % BITS


## Bits of cloud thrown out in a ring.
func puffs(at: Vector3, n: int, v: float) -> void:
	for i in n:
		var a := TAU * (i + randf() * 0.6) / n
		bit(at + Vector3(sin(a) * 0.4, 0.1, cos(a) * 0.4), Vector3(sin(a) * v, randf_range(0.6, 1.0) * v * 0.6, cos(a) * v), randf_range(0.25, 0.6), randf_range(0.45, 0.85))


func _move_bits(delta: float) -> void:
	for i in BITS:
		var b := _bit[i]
		if float(b.t) > float(b.life):
			continue
		b.t += delta
		b.v = (b.v as Vector3) * exp(-2.6 * delta) + Vector3(0, -0.5 * delta, 0)
		b.p += (b.v as Vector3) * delta
		var k := clampf(float(b.t) / float(b.life), 0.0, 1.0)
		var s := maxf(float(b.s) * sin(PI * pow(k, 0.5)), 0.0001) if k < 1.0 else 0.0001
		_bits.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b.r).scaled(Vector3.ONE * s), b.p))


static var _ring_mat: ShaderMaterial
## The beat she hit: a soft ring going out over the cloud.
func ring(at: Vector3, size: float, c := Color(1.0, 0.86, 0.45)) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.90
	tm.outer_radius = 1.0
	tm.rings = 36
	tm.ring_segments = 8
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3(0, 0.12, 0)
	mi.scale = Vector3(0.4, 0.8, 0.4)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(size, 0.5, size) * 1.3, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.42).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


# --- sound --------------------------------------------------------------------------------------------------------------

static func path_of(id: String) -> String:
	return "res://assets/audio/scenes/%s.wav" % (id if "/" in id else "cloud/" + id)


## Kept once heard: read from the disk again for every hoof and bounce it was a file read in the middle of play.
var _heard := {}
func snd(id: String, at: Vector3, db := 0.0, reach := 9.0, pitch := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	if not _heard.has(id):
		_heard[id] = load(path_of(id))
	p.stream = _heard[id]
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch if pitch > 0.0 else randf_range(0.95, 1.06)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


var _loops := {}
## A sound that goes on; -80 stops it.
func _loop(id: String, db: float) -> void:
	var p: AudioStreamPlayer = _loops.get(id)
	if p == null:
		if db <= -60.0:
			return
		p = AudioStreamPlayer.new()
		var s := (load(path_of(id)) as AudioStreamWAV).duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
		p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
		add_child(p)
		_loops[id] = p
	p.volume_db = db
	if db <= -60.0 and p.playing:
		p.stop()
	elif db > -60.0 and not p.playing:
		p.play()
