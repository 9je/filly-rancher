extends Node3D
## THE TWINKLING BALLOON (owner's plan 2026-12-26: "i really wanna get new areas and map improvements so it feels bigger").
## The one out of the show's opening titles, tied up in the emptiest stretch between your door and the town. E gets you in,
## the stick steers it, E sets it down wherever there is room; it waits there until morning.
## Looked at on mlp.fandom.com, 2026-12-27:
##   Twinkling Balloon/Gallery   purple bag with curls, pink basket with swirls, a gold rim with an eight-pointed star on it, four
##                               pink ropes; ponies stand in it with their heads and chests over the rim.
##   Cherry Berry                "handles the balloon" in Magical Mystery Cure, walks off with it annoyed in Spike at Your Service, fell
##                               out of the sky in it, popped, in The Mysterious Mare Do Well; pilot's goggles each time. Hot pink coat,
##                               Naples yellow mane, purple eyes, a pair of cherries. She shares Berryshine's model. In the same
##                               episode a flower pot falls out of her window.
##   Rainbow Dash                clears the sky of clouds, and minds when somepony else does. (Friendship is Magic, part 1.)
## The model is the valley's own (props_lib rnl_ponyville_airballoon), which only hung over the town as scenery.

const GameProps := preload("res://world/game_props.gd")
const Ground := preload("res://world/open_ground.gd")
const BarkScript := preload("res://ui/bark.gd")
const Play := preload("res://world/rainboom_play.gd")
const Layout := preload("res://systems/mark_layout.gd")
const InputDevice := preload("res://systems/input_device.gd")
const Trail := preload("res://encounters/rainbow_trail.gd")
const Flight := preload("res://encounters/flight_path.gd")

const KEY := "rnl_ponyville_airballoon"
const HOME := Vector2(-44.0, 0.0)
const SIZE := 0.026
## Her hooves over the basket's bottom: heads and chests over the rim.
const FLOOR := 0.42
const YOU_AT := Vector3(-0.5, FLOOR, 0.1)
const HER_AT := Vector3(0.55, FLOOR, 0.0)
const GOLDEN: Array[int] = [1, 4]
const GOLD := Color(0.95, 0.80, 0.26)
const REACH := 4.2
const SPEED := 13.0
const CLIMB := 6.0
const CRUISE := 15.0
const OVER := 2.4
const TOP := 42.0
## The bag is this wide, and it must not brush a roof.
const WIDE := 3.6
const EDGE := Rect2(-118, -118, 238, 224)
const NEED := 2.6
const LENS := 13.0
const LOOK_UP := 4.0
const LOOK := {"v": 2, "donor": "berrypunch", "race": "earth", "coat": "ee7fb0", "mane": "f6dc78", "mane2": "f9e89e", "tail": "f6dc78", "eyes": "8a4fb0"}
const CLOUDS: Array[Vector3] = [Vector3(-70, 21, 22), Vector3(-28, 24, -34), Vector3(18, 22, -14), Vector3(6, 27, 48),
	Vector3(62, 23, 24), Vector3(74, 26, -52), Vector3(26, 22, -88), Vector3(-66, 25, 66)]
const A_CLOUD := 4
const ALL_OF_THEM := 60

enum { TIED, UP, DOWN, OUT }
var state := TIED
var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var her: StageActor
var bag: Node3D
var popped := 0
var _her_ordered := false
var _vel := Vector3.ZERO
var _yaw := 0.0
var _day := -1
var _t := 0.0
## Over the ground, as you have asked for it.
var _high := CRUISE
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _spot := Vector3.INF
var _spot_t := 0.0
var _ring: MeshInstance3D
var _clouds: Array[Node3D] = []
var _gone: Array[int] = []
var _said := {}
var _say_at := 0.0
var _solid: CollisionShape3D
var _body: StaticBody3D
var _step := Vector3.ZERO
var _dash: StageActor


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable, world: Node3D = null) -> void:
	name = "BalloonRide"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	bag = Node3D.new()
	bag.name = "Bag"
	add_child(bag)
	if world != null:
		var mesh: Mesh = (world.get("lib_meshes") as Dictionary).get(KEY)
		if mesh != null:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.scale = Vector3.ONE * SIZE
			# The rim and the skirt came in pure yellow; in the show they are gold.
			for i: int in GOLDEN:
				var gold := mesh.surface_get_material(i) as ShaderMaterial if i < mesh.get_surface_count() else null
				if gold != null:
					gold = gold.duplicate() as ShaderMaterial
					gold.set_shader_parameter(&"use_texture", false)
					gold.set_shader_parameter(&"albedo", GOLD)
					mi.set_surface_override_material(i, gold)
			bag.add_child(mi)
		# It is the same one: it no longer hangs over the town as well.
		var still := world.get_node_or_null("Props/" + KEY) as Node3D
		if still != null:
			still.hide()
	var body := StaticBody3D.new()
	_body = body
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	_solid = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.6
	cyl.height = 1.6
	_solid.shape = cyl
	_solid.position.y = 0.8
	body.add_child(_solid)
	bag.add_child(body)
	_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.75
	tor.outer_radius = 2.0
	tor.rings = 40
	tor.ring_segments = 6
	_ring.mesh = tor
	_ring.scale.y = 0.3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.86, 0.3)
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.hide()
	add_child(_ring)
	home()


func g(p: Vector3, up := 0.0) -> Vector3:
	return Vector3(p.x, float(ground_fn.call(p.x, p.z)) + up, p.z)


func home() -> void:
	bag.global_position = g(Vector3(HOME.x, 0, HOME.y))
	_yaw = 0.0
	bag.rotation = Vector3.ZERO


## In the air, or on the way up or down: nothing else begins, and E is the balloon's.
func riding() -> bool:
	return state != TIED


func tick(_phase: int, day: int) -> void:
	if day != _day:
		if state == TIED and (_day < 0 or not _near(30.0)):
			home()
		elif state == TIED:
			return
		_day = day
		_gone.clear()
		popped = 0
		for c in _clouds.filter(is_instance_valid):
			c.show()
			c.scale = Vector3.ONE
	if her == null and is_inside_tree() and not _her_ordered and StageActor.may_stand(&"berrypunch"):
		_her_ordered = true
		_put_her()

func _near(far: float) -> bool:
	return Vector2(player.global_position.x - bag.global_position.x, player.global_position.z - bag.global_position.z).length() < far


func _put_her() -> void:
	her = StageActor.spawn(bag, &"berrypunch", bag.global_position)
	PonyPaint.apply(her.body, PonyLook.from_dict(LOOK))
	her.id = &"cherryberry"
	her.position = HER_AT
	her.rotation = Vector3.ZERO
	var stamps: Array = [Layout.new_stamp(&"shape:cherries", Color(0.88, 0.18, 0.28), Color(0.42, 0.74, 0.32))]
	stamps[0].scale = 0.95
	CutieMark.apply(her.body, Layout.compose(stamps))
	Play.pin(her, GameProps.make(&"rb_goggles"), Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.80, -0.52)) * Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3.ZERO), ["Head", "DEF_Head"])
	her.express(&"happy", 0.0)


# --- E ----------------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if state == UP:
		return "land here" if _spot != Vector3.INF else "land"
	if state != TIED or _day < 0 or Cinematic.is_playing():
		return ""
	var d := Vector2(p.x - bag.global_position.x, p.z - bag.global_position.z).length()
	return "balloon ride" if d < REACH and absf(p.y - bag.global_position.y) < 3.0 else ""


func use() -> bool:
	if state == UP:
		return _land()
	if offer(player.global_position) == "":
		return false
	state = OUT
	_t = 0.0
	_from = player.global_position
	_step = Vector3.ZERO
	_solid.set_deferred("disabled", true)
	_make_clouds()
	_said.clear()
	_say_at = 1.6
	_cue(&"whoosh_by", -9.0, 1.3)
	return true


# --- flying -----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == TIED:
		if _clouds.size() < CLOUDS.size() and player != null and _day >= 0 and _near(35.0):
			_make_clouds(1)
		return
	_t += delta
	match state:
		OUT:
			_hop(delta)
		UP:
			_fly(delta)
		DOWN:
			_sink(delta)


func _seat() -> Vector3:
	return bag.global_transform * YOU_AT


## Over the rim: in when the balloon is still down and she is on her way up, out when it is down again (_step says where).
func _hop(_delta: float) -> void:
	var k := clampf(_t / 0.55, 0.0, 1.0)
	var out := _step != Vector3.ZERO
	var to := _step if out else _seat()
	var at := _from.lerp(to, k)
	at.y += sin(k * PI) * 1.5
	player.call("carry_to", at)
	var way := to - _from
	if way.length() > 0.2:
		player.call("carried_facing", atan2(-way.x, -way.z))
	if k < 1.0:
		return
	if out:
		player.call("let_go")
		state = TIED
		_solid.set_deferred("disabled", false)
		_lens(0.0)
		_see_through(true)
		return
	state = UP
	_see_through(false)
	_t = 0.0
	_high = CRUISE
	_vel = Vector3.ZERO
	_lens(LENS)
	_cue(&"whoosh_by", -6.0, 0.7)
	if DisplayServer.get_name() != "headless":
		ranch.call("_toast", "%s: higher   %s: lower" % [InputDevice.hint(&"jump"), InputDevice.hint(&"sneak")])
	_say("All aboard! It's hardly ever popped.", 3.0)


## In the air the basket is a basket: heads and chests over the rim, as in the show, and no hole in its side to see you by.
func _see_through(on: bool) -> void:
	for m: GeometryInstance3D in bag.find_children("*", "GeometryInstance3D", true, false):
		m.set_instance_shader_parameter(&"see_exempt", 0.0 if on else 1.0)


func _stick() -> Vector3:
	var s := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if Cinematic.is_playing() or String(ranch.call("blocking_menu")) != "" or not player.has_method("_movement_basis"):
		return Vector3.ZERO
	# (The same way round as on her own hooves.)
	return (player.call("_movement_basis") as Basis) * Vector3(s.x, 0, s.y)


func _fly(delta: float) -> void:
	var p := bag.global_position
	var free := _stick()
	var want := free * SPEED
	# The valley's edge gives, like a hoof on a cushion.
	for axis: int in [0, 2]:
		var lo := EDGE.position.x if axis == 0 else EDGE.position.y
		var hi := EDGE.end.x if axis == 0 else EDGE.end.y
		if p[axis] < lo:
			want[axis] = maxf(want[axis], (lo - p[axis]) * 1.5)
		elif p[axis] > hi:
			want[axis] = minf(want[axis], (hi - p[axis]) * 1.5)
	var ease_by := 1.0 - exp(-1.5 * delta)
	_vel.x = lerpf(_vel.x, want.x, ease_by)
	_vel.z = lerpf(_vel.z, want.z, ease_by)
	# As high over the ground as you have asked for; over a roof as much more as it takes, and down again after it.
	if Input.is_action_pressed(&"jump"):
		_high = minf(maxf(_high, p.y - g(p).y) + CLIMB * delta, TOP)
	elif Input.is_action_pressed(&"sneak"):
		_high = maxf(_high - CLIMB * delta, OVER)
	var to := maxf(clear_height(p) + OVER, g(p).y + _high)
	_vel.y = lerpf(_vel.y, clampf((to - p.y) * 1.6, -CLIMB, 16.0 if to - p.y > 6.0 else CLIMB), 1.0 - exp(-3.0 * delta))
	p += _vel * delta
	bag.global_position = p
	var flat := Vector3(_vel.x, 0, _vel.z)
	if flat.length() > 1.5:
		_yaw = lerp_angle(_yaw, atan2(-flat.x, -flat.z), 1.0 - exp(-1.2 * delta))
	_sway(want - flat, delta)
	_ride()
	if _t < 1.8:
		_look_out(delta)
	_burst_clouds()
	_look_down(p)
	_spot_t -= delta
	if _spot_t <= 0.0:
		_spot_t = 0.25
		_spot = spot_near(p)
		_ring.visible = _spot != Vector3.INF
		if _ring.visible:
			_ring.global_position = _spot + Vector3(0, 0.1, 0)


## It hangs from its bag: the basket trails when it sets off, and rocks a little all the time.
func _sway(pull: Vector3, delta: float) -> void:
	var l := Basis(Vector3.UP, -_yaw) * pull
	var pitch := clampf(l.z * 0.008, -0.1, 0.1) + sin(_t * 0.9) * 0.012
	var roll := clampf(-l.x * 0.008, -0.1, 0.1) + sin(_t * 0.7 + 1.0) * 0.012
	var k := 1.0 - exp(-2.0 * delta)
	bag.rotation = Vector3(lerpf(bag.rotation.x, pitch, k), _yaw, lerpf(bag.rotation.z, roll, k))


func _ride() -> void:
	player.call("carry_to", _seat(), true)
	player.call("carried_facing", _yaw)


## The top of the highest thing under the bag, and under where it will be in a moment.
func clear_height(p: Vector3, ahead := true) -> float:
	var high := g(p).y
	var space := get_world_3d().direct_space_state
	if space == null:
		return high
	var fwd := Vector3(_vel.x, 0, _vel.z)
	var spots: Array[Vector3] = [p]
	for i in 6:
		spots.append(p + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0) * WIDE)
	for t: float in [0.7, 1.4, 2.1] if ahead else []:
		spots.append(p + fwd * t)
	for s in spots:
		var q := PhysicsRayQueryParameters3D.create(Vector3(s.x, high + 70.0, s.z), Vector3(s.x, high - 5.0, s.z),
				CollisionLayers.WORLD | CollisionLayers.CANOPY)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			high = maxf(high, (hit.position as Vector3).y)
	return minf(high, g(p).y + TOP - 6.0)


# --- landing ----------------------------------------------------------------------------------------------------------

## The nearest ground with room for it that is not behind a gate you have not opened.
func spot_near(p: Vector3) -> Vector3:
	var others := _others(p)
	for ring in 13:
		var r := ring * 4.0
		var n := maxi(1, ring * 6)
		for i in n:
			var q := Vector3(p.x, 0, p.z) + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n) * r
			var room := Ground.room(q.x, q.z)
			if room == INF or room < NEED or Ground.kept(q.x, q.z) and Vector2(q.x, q.z).distance_to(HOME) > 3.0:
				continue
			if ranch.has_method("_behind_shut_gate") and bool(ranch.call("_behind_shut_gate", q)):
				continue
			if others.any(func(o: Vector3) -> bool: return Vector2(o.x - q.x, o.z - q.z).length() < o.y) or _something_on(q):
				continue
			return g(q)
	return Vector3.INF


## Whoever and whatever stands about down there: (x, how much room it wants, z). The Crusaders were landed on, trough, pigs and all.
func _others(p: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for id: StringName in [&"scene_cast", &"small_thing"]:
		for n: Node in get_tree().get_nodes_in_group(id):
			var n3 := n as Node3D
			if n3 != null and n3 != her and not is_ancestor_of(n3) and n3.is_visible_in_tree() and _in_reach(n3.global_position, p):
				out.append(Vector3(n3.global_position.x, 6.0, n3.global_position.z))
	var flock: Variant = ranch.get("spawner")
	if flock != null:
		for n: Node3D in flock.call("get_spawned"):
			if is_instance_valid(n) and _in_reach(n.global_position, p):
				out.append(Vector3(n.global_position.x, 4.5, n.global_position.z))
	return out


static func _in_reach(a: Vector3, p: Vector3) -> bool:
	return Vector2(a.x - p.x, a.z - p.z).length() < 60.0


## What you have built yourself, and anything put up since the ground was measured.
func _something_on(q: Vector3) -> bool:
	var shape := PhysicsShapeQueryParameters3D.new()
	var ball := CylinderShape3D.new()
	ball.radius = 2.2
	ball.height = 2.0
	shape.shape = ball
	shape.transform.origin = g(q, 1.9)
	shape.collision_mask = CollisionLayers.PROPS
	shape.exclude = [_body.get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(shape, 1).is_empty()


func _land() -> bool:
	var to := spot_near(bag.global_position)
	if to == Vector3.INF:
		to = g(Vector3(HOME.x, 0, HOME.y))
	_to = to
	_from = bag.global_position
	_t = 0.0
	state = DOWN
	_ring.global_position = to + Vector3(0, 0.1, 0)
	_ring.show()
	return true


func _sink(delta: float) -> void:
	# Over the place first, then down on it.
	var p := bag.global_position
	var flat := Vector3(_to.x - p.x, 0, _to.z - p.z)
	var want := flat.limit_length(SPEED * 1.2) * (1.0 if flat.length() > 12.0 else 1.4)
	want = want.limit_length(SPEED * 1.2)
	var k := 1.0 - exp(-3.0 * delta)
	_vel.x = lerpf(_vel.x, want.x, k)
	_vel.z = lerpf(_vel.z, want.z, k)
	var down := 0.0
	if flat.length() < 0.8:
		down = -clampf((p.y - _to.y) * 1.3, 0.7, 9.0)
	else:
		var least := clear_height(p) + OVER
		down = clampf((least - p.y) * 2.5, 0.0, 16.0) if p.y < least else 0.0
	_vel.y = lerpf(_vel.y, down, 1.0 - exp(-4.0 * delta))
	p += _vel * delta
	p.y = maxf(p.y, _to.y)
	bag.global_position = p
	_sway(want - Vector3(_vel.x, 0, _vel.z), delta)
	_ride()
	if p.y - _to.y > 0.05 or flat.length() > 0.8:
		return
	bag.global_position = _to
	bag.rotation = Vector3(0, _yaw, 0)
	_vel = Vector3.ZERO
	_ring.hide()
	_snd(&"delivery_thud")
	_say(["Down in one piece! That's new.", "And nothing popped!", "Mind the step. There isn't one."][popped % 3], 2.6)
	_step = _way_out()
	_from = player.global_position
	_t = 0.0
	state = OUT


func _way_out() -> Vector3:
	var best := _to + Vector3(-2.6, 0, 0)
	var most := -1.0
	for i in 12:
		var q := _to + Vector3.LEFT.rotated(Vector3.UP, _yaw + i * TAU / 12.0) * 2.7
		var r := Ground.room(q.x, q.z)
		if r != INF and r > most + 0.4:
			most = r
			best = q
	return g(best, 0.05)


# --- up there ---------------------------------------------------------------------------------------------------------

## (One a frame while you walk up to it, what is left when it goes up: all eight at once held the takeoff up.)
func _make_clouds(most := 99) -> void:
	for i in range(_clouds.size(), mini(CLOUDS.size(), _clouds.size() + most)):
		var c := GameProps.make_cloud(&"cl_loose_a" if i % 2 == 0 else &"cl_loose_b")
		var hold := Node3D.new()
		add_child(hold)
		hold.add_child(c)
		var box := AABB()
		var first := true
		for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			var b := hold.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var k := 6.0 / maxf(maxf(box.size.x, box.size.z), 0.01)
		c.scale *= k
		c.position = -box.get_center() * k
		hold.global_position = g(CLOUDS[i], CLOUDS[i].y)
		hold.rotation.y = i * 1.7
		hold.visible = not _gone.has(i)
		_clouds.append(hold)


func _burst_clouds() -> void:
	var middle := bag.global_position + Vector3(0, 4.0, 0)
	for i in _clouds.size():
		if _gone.has(i):
			continue
		var c := _clouds[i]
		var d := c.global_position - middle
		if Vector2(d.x, d.z).length() > 5.2 or absf(d.y) > 7.0:
			continue
		_gone.append(i)
		popped += 1
		_cue_file("cloud/poof", 0.0, 0.9 + 0.05 * popped)
		var tw := c.create_tween()
		tw.tween_property(c, "scale", Vector3(1.35, 0.7, 1.35), 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.22).set_ease(Tween.EASE_IN)
		tw.tween_callback(c.hide)
		_bits_of(c.global_position)
		ranch.call("_pay_winnings", A_CLOUD)
		if popped == CLOUDS.size():
			ranch.call("_pay_winnings", ALL_OF_THEM)
			ranch.call("_toast", "Clear skies! +%d bits" % (ALL_OF_THEM + A_CLOUD))
			_dash_minds()
		else:
			ranch.call("_toast", "%d of %d clouds" % [popped, CLOUDS.size()])


func _bits_of(at: Vector3) -> void:
	for i in 9:
		var b := GameProps.make_cloud(&"cl_small")
		add_child(b)
		b.global_position = at
		b.scale *= 0.6
		var a := TAU * i / 9.0
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "global_position", at + Vector3(cos(a) * 4.0, 1.5 * sin(i * 2.0), sin(a) * 4.0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.7).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(b.queue_free)


## The weather is hers.
func _dash_minds() -> void:
	if (ranch.call("_not_in_the_wild") as Array).has(&"rainbowdash") or (ranch.call("_owned_named_ids") as Array).has(&"rainbowdash") \
			or not StageActor.may_stand(&"rainbowdash"):
		_say("That's the whole sky! Somepony's out of a job.", 3.0)
		return
	var fwd := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	var side := fwd.cross(Vector3.UP)
	var p := bag.global_position + Vector3(_vel.x, 0, _vel.z)
	_dash = StageActor.spawn(self, &"rainbowdash", p + side * 34.0 + fwd * 10.0 + Vector3(0, 6, 0))
	_dash.only_one()
	if _dash.flight != null:
		_dash.flight.take_off(0.0)
	_dash.express(&"angry", 0.0)
	var t := Trail.new()
	t.target = _dash
	add_child(t)
	var tw := Flight.fly(_dash, [_dash.global_position, p + fwd * 9.0 + Vector3(0, 2.4, 0), p - side * 14.0 + fwd * 4.0 + Vector3(0, 5, 0),
		p - side * 60.0 - fwd * 20.0 + Vector3(0, 16, 0)], 4.2)
	BarkScript.pop(_dash, "Hey! That's MY sky!", 2.6)
	tw.tween_callback(func() -> void:
		t.on = false
		_dash.queue_free()
		_dash = null
		get_tree().create_timer(2.0, false).timeout.connect(t.queue_free))


## What she has to say about what goes by below, once a ride each.
func _look_down(p: Vector3) -> void:
	if _t < _say_at + 4.0:
		return
	var places := {"acres": [Ground.PUMP.x, Ground.PUMP.y, 22.0], "wild": [-74.0, -49.0, 18.0], "lake": [60.0, -62.0, 20.0], "town": [0.0, 25.0, 16.0]}
	for id: String in places:
		var a: Array = places[id]
		if _said.has(id) or Vector2(p.x - a[0], p.z - a[1]).length() > a[2]:
			continue
		_said[id] = true
		match id:
			# (Sunny Acres. She has seen it from above, and not thought about it.)
			"acres":
				_say("Smoke's a new color every day. Pretty!", 3.2)
			"wild":
				_say("Never land there. I landed there.", 3.0)
			"lake":
				_say("Good swimming. Found that out.", 3.0)
			"town":
				_say("That's my window! Mind the flower pot.", 3.0)
		_say_at = _t
		return


func _say(line: String, secs: float) -> void:
	if her != null and is_instance_valid(her):
		BarkScript.pop(her, line, secs)


func _lens(far: float) -> void:
	var hunt: Variant = ranch.get("hunt")
	if hunt == null or hunt.encounters == null:
		return
	var rig: Object = hunt.encounters.get("rig")
	if rig != null and rig.has_method("stand_back"):
		rig.call("stand_back", far)


## Up here you look out, not down: the lens comes up to where the hills are, once, and then it is yours.
func _look_out(delta: float) -> void:
	var hunt: Variant = ranch.get("hunt")
	var rig: Object = hunt.encounters.get("rig") if hunt != null and hunt.encounters != null else null
	if rig == null or not rig.has_method("add_look_delta"):
		return
	var up := (LOOK_UP - float(rig.call("get_look_pitch_degrees"))) * (1.0 - exp(-2.5 * delta))
	rig.call("add_look_delta", 0.0, deg_to_rad(up) * (1.0 if bool(rig.get("invert_look")) else -1.0))


func _snd(id: StringName) -> void:
	var so := get_node_or_null(^"/root/Sound")
	if so != null and so.has_method("play_at"):
		so.call("play_at", id, bag.global_position)


func _cue(id: StringName, db := 0.0, pitch := 1.0) -> void:
	if SceneSound.has(id):
		SceneSound.play(ranch, id, db, pitch)


func _cue_file(path: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/scenes/%s.wav" % path)
	p.volume_db = db
	p.pitch_scale = pitch
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
