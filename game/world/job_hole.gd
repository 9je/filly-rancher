extends Node3D
## THE HOLE (docs/HEIST.md): Maud's job. Night, on the lawn behind Sunny Acres.
##
## Five lengths of tunnel, each stopped by three stones. KNOCK on one and it answers: one ring is rock all
## the way through, three is thin with the dark behind it. KICK the one that rings most.
## Overhead the works go on: every few seconds the press comes down, and the lantern jumps. Kick on that
## and nopony up there hears you. Kick between, and somepony shines a light down the crack: keep out of
## it until it goes. Caught, the stone you were at is as good as new. Nothing else is lost.
## Past the second wall you are in a tunnel that is not yours. Somepony dug it from the other end.
##
## If you sent Maud there is nopony to say which, and every stone takes one kick more. Her rock is there.
##
## It is its own place under the map, like the works (rainbow_factory.gd). heist_board.gd owns it.

const GameProps := preload("res://world/game_props.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

const MAUD := &"maudpie"
const ORIGIN := Vector3(120, -160, 0)
## tools/blender_props/props_heist.py
const LONG := 5.2
const WALLS := 5
const HOLES: Array[float] = [-1.95, 0.0, 1.95]
## How each stone rings, wall by wall, and how many kicks the thin one takes.
const RINGS: Array = [[1, 3, 1], [2, 1, 3], [1, 3, 2], [3, 2, 2], [2, 2, 3]]
const KICKS: Array[int] = [1, 1, 2, 2, 3]
## The press: how often, and how long after it lands the noise still covers you.
const BEAT := 2.8
const COVER := 0.7
const EARLY := 0.16
const REACH := 1.75
## A stone you knocked on stays the one you mean for this long.
const REMEMBER := 9.0
const LIGHT_R := 1.15
const LIGHT_FOR := 4.6
const AIR := {"fill": Color(0.74, 0.7, 0.72), "fill_energy": 0.42, "fog": Color(0.07, 0.045, 0.04), "fog_begin": 7.0, "fog_end": 24.0, "fog_density": 0.55}
const COLORS: Array[Color] = [Color(0.96, 0.16, 0.22), Color(1.0, 0.48, 0.1), Color(1.0, 0.85, 0.18), Color(0.3, 0.85, 0.35), Color(0.25, 0.55, 1.0), Color(0.62, 0.3, 0.9)]

enum { OFF, WAIT, BUSY, DIG, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var alone := false
## How many walls you are through.
var through := 0
var falls := 0
## The stone knocked on last, or -1, and the kicks it has had.
var picked := -1
var dents := 0

var _mouth: Node3D
var _spot := Vector3.INF
var _place: Node3D
var _plugs: Array = []
var _stops: Array = []
var _lamps: Array[OmniLight3D] = []
var _her: StageActor
var _veil: ColorRect
var _walk: Tween
var _t := 0.0
var _beat := 0
var _known := 0.0
var _wrong := 0
var _kicking := false
var _beam: Node3D
var _beam_t := 0.0
var _in_it := 0.0
var _met := false


func setup(board_: Node3D) -> void:
	name = "JobHole"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func due(phase: int) -> bool:
	return not bool(board.call("done", &"hole")) and phase == WorldStateScript.Phase.NIGHT


func tick(phase: int) -> void:
	if state == DIG or state == BUSY or state == DONE:
		return
	if state == OFF and due(phase):
		if not bool(board.call("sent", MAUD)) and not StageActor.may_stand(MAUD):
			return
		alone = board.call("sent", MAUD)
		_open_up()
	elif state == WAIT and not due(phase):
		_close()


func spot() -> Vector3:
	if _spot == Vector3.INF:
		# On the grass behind the house, where no window looks.
		var b := ranch.get_node_or_null(^"Buildings/Depot") as Node3D
		if b == null:
			return Vector3.INF
		var out := b.global_basis.z.normalized()
		_spot = ranch.call("_ground_point", b.global_position - out * (float(b.get("depth")) * 0.5 + 4.2))
	return _spot


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- on the lawn -----------------------------------------------------------------------------------

func _open_up() -> void:
	if spot() == Vector3.INF:
		return
	state = WAIT
	_mouth = Node3D.new()
	add_child(_mouth)
	_mouth.global_position = spot()
	_mouth.add_child(GameProps.make(&"dig_mouth"))
	var lamp := GameProps.make(&"ef_lantern")
	_mouth.add_child(lamp)
	lamp.position = Vector3(1.75, 0, 0.5)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.88, 0.7)
	l.light_energy = 0.9
	l.omni_range = 5.0
	l.position = Vector3(1.6, 1.1, 0.7)
	_mouth.add_child(l)
	if alone:
		_boulder(_mouth, Vector3(-0.2, 0, 1.9))
	else:
		_her = StageActor.spawn(_mouth, MAUD, _mouth.to_global(Vector3(-1.5, 0, 1.6)))
		_her.only_one()
		_her.express(&"deadpan", 0.0)
		_her.face(spot())


## Boulder, who is a rock, where she would have stood.
func _boulder(on: Node3D, at: Vector3) -> void:
	var r := GameProps.make(&"pet_rock")
	on.add_child(r)
	r.position = at


func _close() -> void:
	state = OFF
	if _mouth != null:
		_mouth.queue_free()
	_mouth = null
	_her = null


# --- the place -------------------------------------------------------------------------------------

func _p(x: float, y: float, z: float) -> Vector3:
	return ORIGIN + Vector3(x, y, z)


func _build() -> void:
	_place = Node3D.new()
	_place.name = "Tunnel"
	add_child(_place)
	_place.global_position = ORIGIN
	_plugs.clear()
	_stops.clear()
	_lamps.clear()
	for i in WALLS:
		var cell := GameProps.make(&"dig_cell")
		_place.add_child(cell)
		cell.position.z = LONG * i
		# Every other one the other way round, so they are not all the one tunnel.
		if i % 2:
			cell.scale.x = -1.0
		var wall := GameProps.make(&"dig_wall")
		_place.add_child(wall)
		wall.position.z = LONG * (i + 1)
		var row: Array = []
		var stops: Array = []
		for k in HOLES.size():
			var plug := GameProps.make([&"dig_plug_a", &"dig_plug_b", &"dig_plug_c"][(i + k) % 3])
			_place.add_child(plug)
			plug.position = Vector3(HOLES[k], 0, LONG * (i + 1) - 0.12)
			GameProps.tint(plug, [Color(0.62, 0.6, 0.66), Color(0.56, 0.52, 0.55), Color(0.66, 0.6, 0.56)][(i * 2 + k) % 3])
			row.append(plug)
			stops.append(_block(Vector3(1.5, 3.6, 0.9), Vector3(HOLES[k], 1.8, LONG * (i + 1))))
		_plugs.append(row)
		_stops.append(stops)
		for s: Array in [[-3.1, 0.9], [-0.975, 0.45], [0.975, 0.45], [3.1, 0.9]]:
			_block(Vector3(s[1], 3.6, 0.7), Vector3(s[0], 1.8, LONG * (i + 1)))
		var lamp := GameProps.make(&"ef_lantern")
		_place.add_child(lamp)
		var side := -1.0 if i % 2 else 1.0
		lamp.position = Vector3(2.35 * side, 0, LONG * i + 3.5)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.87, 0.68)
		l.omni_range = 6.4
		l.omni_attenuation = 0.8
		l.light_energy = 0.0
		l.position = Vector3(1.7 * side, 1.7, LONG * i + 1.7)
		_place.add_child(l)
		_lamps.append(l)
	var whole := LONG * WALLS
	_block(Vector3(8, 1, whole + 4), Vector3(0, -0.5, whole * 0.5))
	_block(Vector3(8, 1, whole + 4), Vector3(0, 4.1, whole * 0.5))
	for x: float in [-3.1, 3.1]:
		_block(Vector3(0.8, 4, whole + 4), Vector3(x, 2, whole * 0.5))
	_block(Vector3(8, 4, 0.6), Vector3(0, 2, -0.2))
	# The way up, and the night at the top of it.
	var ladder := GameProps.make(&"dig_ladder")
	_place.add_child(ladder)
	ladder.position = Vector3(0, 0, 0.35)
	var back := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(7, 4.4, 0.2)
	back.mesh = q
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.09, 0.055, 0.045)
	back.material_override = dark
	_place.add_child(back)
	back.position = Vector3(0, 2, -0.1)
	# Earth, wherever a camera in a corner sees past the cells.
	var earth := MeshInstance3D.new()
	var e := BoxMesh.new()
	e.size = Vector3(8.4, 7.0, whole + 6.0)
	earth.mesh = e
	var soil := dark.duplicate() as StandardMaterial3D
	soil.cull_mode = BaseMaterial3D.CULL_FRONT
	soil.albedo_color = Color(0.13, 0.065, 0.04)
	earth.material_override = soil
	_place.add_child(earth)
	earth.position = Vector3(0, 2, whole * 0.5)
	var moon := SpotLight3D.new()
	moon.light_color = Color(0.6, 0.72, 1.0)
	moon.light_energy = 2.0
	moon.spot_range = 7.0
	moon.spot_angle = 26.0
	_place.add_child(moon)
	moon.position = Vector3(0, 4.6, 0.5)
	moon.rotation.x = -PI / 2
	_before_you()
	_end_light()


func _block(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.TERRAIN
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	_place.add_child(b)
	b.position = at
	return b


## What is left of whoever dug the rest of it. She was a foot from the wall you came in by.
func _before_you() -> void:
	var z := LONG * 2
	var tally := GameProps.make(&"dig_tally")
	_place.add_child(tally)
	tally.position = Vector3(-0.975, 1.35, z + 0.42)
	tally.rotation.y = PI
	tally.scale = Vector3.ONE * 0.62
	var tag := GameProps.make(&"sun_tag")
	_place.add_child(tag)
	tag.position = Vector3(-0.95, 0.12, z + 0.85)
	tag.rotation = Vector3(-PI / 2 + 0.1, 0.5, 0)
	var bow := GameProps.make(&"collar_bow")
	_place.add_child(bow)
	bow.position = Vector3(-0.45, 0.1, z + 1.05)
	bow.rotation = Vector3(-1.2, 0.8, 0)


## Color, coming in round the last stones.
var _seep: Array[OmniLight3D] = []


func _end_light() -> void:
	_seep.clear()
	for k in COLORS.size():
		var l := OmniLight3D.new()
		l.light_color = COLORS[k]
		l.omni_range = 2.4
		l.light_energy = 0.0
		_place.add_child(l)
		l.position = Vector3(-2.6 + 1.04 * k, 0.35 + 0.9 * (k % 2), LONG * WALLS - 0.95)
		_seep.append(l)


# --- down and up --------------------------------------------------------------------------------------

func _dark(on: bool, secs: float) -> void:
	if _veil == null:
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		_veil = ColorRect.new()
		_veil.color = Color(0, 0, 0, 0)
		_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_veil)
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0 if on else 0.0, secs)
	await tw.finished


func _down() -> void:
	state = BUSY
	if not _met and not alone:
		_met = true
		await _hello()
	await _dark(true, 0.4)
	if _her != null:
		_her.queue_free()
		_her = null
	enter()
	await _dark(false, 0.6)
	state = DIG
	if not alone and through == 0:
		_say("Knock first.")


func _hello() -> void:
	var cin := Cinematic.shared(get_tree())
	player.visible = false
	var at := _her.global_position
	var shots := [
		{"from": spot() + _out() * 5.4 + Vector3(0, 2.4, 0), "to": spot() + _out() * 4.4 + Vector3(0, 2.1, 0), "look": spot() + Vector3(0, 0.8, 0), "time": 3.0, "fov": 44.0,
			"call": func() -> void: board.call("_after", 0.8, func() -> void: _snd("knock_3", spot(), -4.0))},
		{"time": 5.2, "fov": 32.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				_her.face(at + _out() * 5.0)
				var f := _her.face_point()
				return {"from": f + _out() * 2.9 + Vector3(0.4, 0.1, 0), "look": f},
			"call": func() -> void:
				board.call("_after", 0.4, func() -> void: _her.speak("maudpie/hole_hollow", "The ground is hollow.", cin))
				board.call("_after", 2.9, func() -> void: _her.speak("maudpie/hole_shouldnt", "It should not be.", cin))},
	]
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true


## Away from the house.
func _out() -> Vector3:
	return -(ranch.get_node(^"Buildings/Depot") as Node3D).global_basis.z.normalized()


## Into the tunnel, at the wall you had got to.
func enter() -> void:
	if _place == null:
		_build()
	_place.visible = true
	for i in through:
		for n: Node in [_plugs[i][best(i)], _stops[i][best(i)]]:
			if is_instance_valid(n):
				n.queue_free()
	ranch.call("_place_player", _p(0, 0.05, LONG * through + 1.7), PI)
	ranch.call("_palace_indoors", true)
	(ranch.get("rnl_world") as Node3D).visible = false
	(ranch.get("sky_rig") as Node).call("set_room_air", AIR)
	if not alone:
		_her = StageActor.spawn(_place, MAUD, _her_place(through))
		_her.only_one()
		_her.express(&"deadpan", 0.0)
		_her.face(_p(0, 0, LONG * (through + 1)))
	elif through == 0:
		_boulder(_place, Vector3(-1.9, 0, 1.6))
	_t = 0.0
	_beat = 0
	_known = 0.0
	picked = -1
	dents = 0
	_light_up()


func _up() -> void:
	state = BUSY
	await _dark(true, 0.4)
	leave()
	await _dark(false, 0.6)


func leave() -> void:
	_douse()
	if _place != null:
		_place.queue_free()
	_place = null
	_her = null
	(ranch.get("rnl_world") as Node3D).visible = true
	(ranch.get("sky_rig") as Node).call("set_room_air", {})
	ranch.call("_palace_indoors", false)
	ranch.call("_place_player", ranch.call("_ground_point", spot() + _out() * 2.4) + Vector3(0, 0.1, 0), atan2(_out().x, _out().z))
	if _mouth != null:
		_mouth.queue_free()
	_mouth = null
	state = DONE if bool(board.call("done", &"hole")) else OFF


func _her_place(i: int) -> Vector3:
	return _p(-2.05 if i % 2 == 0 else 2.05, 0.02, LONG * i + 2.6)


func _light_up() -> void:
	for i in _lamps.size():
		var want := 1.25 if i == through else (0.5 if i == through - 1 else 0.0)
		_lamps[i].create_tween().tween_property(_lamps[i], "light_energy", want, 0.8)
	for l in _seep:
		l.create_tween().tween_property(l, "light_energy", 0.9 if through == WALLS - 1 else 0.0, 2.0)


# --- the press -----------------------------------------------------------------------------------------

## The stone that rings the most.
static func best(wall: int) -> int:
	var row: Array = RINGS[wall]
	return row.find(row.max())


func kicks_for(wall: int) -> int:
	return KICKS[wall] + (1 if alone else 0)


## Would the press cover a kick now?
func covered() -> bool:
	var into := fposmod(_t, BEAT)
	return into < COVER or into > BEAT - EARLY


func _process(delta: float) -> void:
	if state != DIG and state != BUSY or _place == null or player == null:
		return
	_t += delta
	if int(_t / BEAT) != _beat:
		_beat = int(_t / BEAT)
		_thump()
	if state != DIG or Cinematic.is_playing():
		return
	_known -= delta
	if _known <= 0.0 and picked >= 0 and not _kicking:
		picked = -1
	if _beam != null:
		_sweep(delta)
	if through < WALLS and player.global_position.z - ORIGIN.z > LONG * through + 0.75 and _her != null and not _kicking:
		var to := _her_place(through)
		if _far(_her.global_position, to) > 0.6 and not _her.has_meta(&"going"):
			_follow(to)


## She is put somewhere for a film: whatever walk she was on is over.
func _stand_her(at: Vector3, toward: Vector3) -> void:
	if _walk != null and _walk.is_valid():
		_walk.kill()
	_her.remove_meta(&"going")
	_her.global_position = at
	_her.clip(&"idle")
	_her.face(toward)


func _follow(to: Vector3) -> void:
	var gap := _p(HOLES[best(through - 1)], 0.02, LONG * through) if through > 0 else to
	_her.set_meta(&"going", true)
	_her.clip(&"walk")
	_her.face(gap)
	_walk = _her.glide([gap, to], 2.4)
	_walk.tween_callback(func() -> void:
		_her.remove_meta(&"going")
		_her.clip(&"idle")
		_her.face(_p(0, 0, LONG * (through + 1))))


## Nearer the works at every wall.
func _thump() -> void:
	var k := float(through) / WALLS
	var at := _p(0, 3.4, LONG * (through + 1.5))
	_play("res://assets/audio/scenes/strays/slam.wav", at, lerpf(-9.0, 1.0, k), 0.55)
	_snd("trickle", _p(randf_range(-1.5, 1.5), 3.0, LONG * through + randf_range(1.5, 4.0)), lerpf(-14.0, -5.0, k))
	_dust(_p(randf_range(-1.8, 1.8), 3.2, LONG * through + randf_range(1.4, 4.2)), 10 + 5 * through)
	var rig: Node = ranch.get("_rig")
	if rig != null and rig.has_method("add_trauma"):
		rig.call("add_trauma", 0.12 + 0.12 * k)
	if through < _lamps.size():
		var l := _lamps[through]
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", 1.9, 0.05)
		tw.tween_property(l, "light_energy", 0.85, 0.12)
		tw.tween_property(l, "light_energy", 1.25, COVER - 0.17)
	for n in _seep:
		if through == WALLS - 1:
			n.light_energy = 2.4
			n.create_tween().tween_property(n, "light_energy", 0.9, 0.9)


func _dust(at: Vector3, n: int, c := Color(0.62, 0.42, 0.28)) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.75
	p.amount = n
	p.lifetime = 1.1
	p.direction = Vector3.DOWN
	p.spread = 40.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, -4.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var m := SphereMesh.new()
	m.radius = 0.035
	m.height = 0.07
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 1.0
	m.material = mat
	p.mesh = m
	_place.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


# --- E ----------------------------------------------------------------------------------------------------

## The stone in front of her at the wall she has got to, or -1.
func _near(p: Vector3) -> int:
	var q := p - ORIGIN
	var got := -1
	var d := REACH
	for k in HOLES.size():
		var far := Vector2(q.x - HOLES[k], q.z - LONG * (through + 1)).length()
		if far < d:
			d = far
			got = k
	return got


func offer(p: Vector3) -> String:
	if state == WAIT:
		return "climb down" if _far(p, spot()) < 2.3 and absf(p.y - spot().y) < 3.0 else ""
	if state != DIG or _kicking or _beam != null:
		return ""
	if through < WALLS:
		var k := _near(p)
		if k >= 0:
			return "kick" if k == picked else "knock"
	return "climb out" if p.z - ORIGIN.z < 1.3 else ""


func use() -> bool:
	match offer(player.global_position):
		"climb down":
			_down()
		"climb out":
			_up()
		"knock":
			_knock(_near(player.global_position))
		"kick":
			_kick(_near(player.global_position))
		_:
			return false
	return true


func _knock(k: int) -> void:
	if k != picked:
		dents = 0
	picked = k
	_known = REMEMBER
	var n: int = RINGS[through][k]
	_snd("knock_%d" % n, _p(HOLES[k], 1.1, LONG * (through + 1)), 0.0)
	_nudge(k, 0.03)
	for i in n:
		_ring(k, i)


## How it rings, for the eye: circles running out over the stone.
func _ring(k: int, i: int) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 32
	t.ring_segments = 6
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.9, 0.62, 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place.add_child(mi)
	mi.position = Vector3(HOLES[k], 1.1, LONG * (through + 1) - 0.85)
	mi.rotation.x = PI / 2
	mi.scale = Vector3.ONE * 0.1
	var tw := mi.create_tween()
	tw.tween_interval(0.24 * i)
	tw.tween_callback(func() -> void: m.albedo_color.a = 0.9 - 0.18 * i)
	tw.tween_property(mi, "scale", Vector3.ONE * (0.55 + 0.17 * i), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


func _nudge(k: int, by: float) -> void:
	var n: Node3D = _plugs[through][k]
	var z := LONG * (through + 1) - 0.12
	var tw := n.create_tween()
	tw.tween_property(n, "position:z", z + by, 0.05)
	tw.tween_property(n, "position:z", z, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _kick(k: int) -> void:
	var quiet := covered()
	var right := k == best(through)
	_kicking = true
	_known = REMEMBER
	var at := _p(HOLES[k], 1.0, LONG * (through + 1) - 0.5)
	Pose.kick_at(player, _p(HOLES[k], 0.0, LONG * (through + 1)), 0.8)
	await get_tree().create_timer(Pose.HIT, false).timeout
	if state != DIG or _place == null:
		_kicking = false
		return
	_nudge(k, 0.12)
	_dust(at, 14, Color(0.6, 0.57, 0.6))
	if right and quiet:
		dents += 1
	if right and quiet and dents >= kicks_for(through):
		_break(k)
	else:
		_snd("kick", at, -3.0 if quiet else 3.0)
		_chips(k, 2 if right and quiet else 0)
	await get_tree().create_timer(0.35, false).timeout
	_kicking = false
	if state != DIG or _place == null:
		return
	if not right:
		_wrong += 1
		_say("Not that one." if _wrong % 3 else "That one is just shy.")
		if _wrong >= 3 and _her != null:
			_her.face(_p(HOLES[best(through)], 0, LONG * (through + 1)))
	elif not quiet:
		# (The right stone, and nothing came of it: nothing said why.)
		if _her != null:
			_say("With the thump.")
		else:
			BarkScript.pop(player, "With the thump.", 2.4)
	# Nopony is over the first wall.
	if not quiet and through > 0:
		_heard()


func _chips(k: int, n: int) -> void:
	for i in n:
		var c := GameProps.make(&"dig_chip")
		_place.add_child(c)
		GameProps.tint(c, Color(0.6, 0.57, 0.6))
		var s := randf_range(0.35, 0.8)
		c.scale = Vector3.ONE * s
		var from := Vector3(HOLES[k] + randf_range(-0.4, 0.4), randf_range(0.5, 1.6), LONG * (through + 1) - 0.6)
		c.position = from
		var to := Vector3(from.x + randf_range(-0.5, 0.5), 0.1 * s, from.z - randf_range(0.2, 0.9))
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "position:x", to.x, 0.5)
		tw.tween_property(c, "position:z", to.z, 0.5)
		tw.tween_property(c, "position:y", to.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "rotation", Vector3(randf() * TAU, randf() * TAU, 0), 0.5)


func _break(k: int) -> void:
	_snd("giving", _p(HOLES[k], 1.0, LONG * (through + 1)), 1.0)
	_chips(k, 7)
	_dust(_p(HOLES[k], 1.6, LONG * (through + 1)), 40, Color(0.6, 0.55, 0.55))
	(_plugs[through][k] as Node3D).queue_free()
	(_stops[through][k] as Node).queue_free()
	through += 1
	picked = -1
	dents = 0
	_wrong = 0
	_light_up()
	if through == WALLS:
		_at_the_end()
	elif through == 2:
		_not_ours()


# --- a light down the crack ----------------------------------------------------------------------------------

func _heard() -> void:
	_snd("overhead", _p(0, 4.0, LONG * through + 2.0), 2.0)
	picked = -1
	_beam = Node3D.new()
	_place.add_child(_beam)
	_beam_t = -0.9
	_in_it = 0.0
	var s := SpotLight3D.new()
	s.name = "Spot"
	s.light_color = Color(1.0, 0.95, 0.7)
	s.light_energy = 0.0
	s.spot_range = 7.0
	s.spot_angle = rad_to_deg(atan(LIGHT_R / 3.6))
	s.spot_angle_attenuation = 0.3
	s.rotation.x = -PI / 2
	s.position.y = 3.6
	_beam.add_child(s)
	# The light itself, hanging in the dust.
	var cone := MeshInstance3D.new()
	cone.name = "Cone"
	var c := CylinderMesh.new()
	c.top_radius = 0.12
	c.bottom_radius = LIGHT_R
	c.height = 3.6
	c.cap_top = false
	c.cap_bottom = false
	cone.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.93, 0.6, 0.16)
	cone.material_override = m
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.position.y = 1.8
	cone.visible = false
	_beam.add_child(cone)
	_beam.position = _beam_at(0.0)


## Where it is looking: down one side of the length you are in, across, and back up the other.
func _beam_at(t: float) -> Vector3:
	var u := clampf(t / LIGHT_FOR, 0.0, 1.0) * TAU
	return Vector3(1.55 * cos(u * 1.5), 0.02, LONG * through + 2.75 - 1.45 * cos(u))


func _sweep(delta: float) -> void:
	_beam_t += delta
	if _beam_t < 0.0:
		return
	var on := _beam_t < LIGHT_FOR
	(_beam.get_node(^"Cone") as Node3D).visible = on
	(_beam.get_node(^"Spot") as SpotLight3D).light_energy = 5.0 if on else 0.0
	_beam.position = _beam_at(_beam_t)
	if on:
		# A little grace at the edge, and a moment to get out of it.
		var inside := _far(player.global_position, _beam.global_position) < LIGHT_R - 0.1
		_in_it = _in_it + delta if inside and _beam_t > 0.5 else maxf(0.0, _in_it - delta)
		if _in_it > 0.4:
			_caught()
	elif _beam_t > LIGHT_FOR + 0.3:
		_guard("Moles.")
		_douse()


func _douse() -> void:
	if _beam != null and is_instance_valid(_beam):
		_beam.queue_free()
	_beam = null


func _caught() -> void:
	state = BUSY
	falls += 1
	_guard("BIG moles.")
	await get_tree().create_timer(0.8, false).timeout
	if _place == null:
		return
	# They put a shovelful back. You come to where you started, and so has the stone.
	_dust(player.global_position + Vector3(0, 2.6, 0), 60)
	_snd("giving", player.global_position + Vector3(0, 2, 0), 0.0)
	await _dark(true, 0.35)
	_douse()
	dents = 0
	ranch.call("_place_player", _p(0, 0.05, LONG * through + 1.2), PI)
	await _dark(false, 0.5)
	state = DIG


func _guard(text: String) -> void:
	var up := Marker3D.new()
	_place.add_child(up)
	up.position = Vector3(0, 1.9, LONG * through + 2.8)
	BarkScript.pop(up, text, 2.0)
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
		if is_instance_valid(up):
			up.queue_free())


func _say(text: String) -> void:
	if _her != null:
		BarkScript.pop(_her, text, 2.4, MAUD)


# --- the two things in there ------------------------------------------------------------------------------------

## The other tunnel. She was so close that you came through it in two kicks.
func _not_ours() -> void:
	await get_tree().create_timer(1.3, false).timeout
	if _place == null or through != 2:
		return
	state = BUSY
	var z := LONG * 2
	var cin := Cinematic.shared(get_tree())
	player.visible = false
	if _her != null:
		_stand_her(_p(0.9, 0.02, z + 2.9), _p(-0.95, 0, z + 0.4))
	var shots: Array = [
		# In through the hole, and it goes on. It should not.
		{"from": _p(HOLES[best(1)], 1.5, z - 0.9), "to": _p(HOLES[best(1)] - 0.3, 1.5, z + 1.4), "look": _p(0, 1.2, z + 5.0), "time": 3.4, "fov": 56.0},
		{"from": _p(-0.6, 1.5, z + 2.3), "to": _p(-0.8, 1.45, z + 1.75), "look": _p(-0.975, 1.35, z + 0.4), "time": 3.4, "fov": 40.0},
		{"from": _p(-0.4, 1.15, z + 2.3), "look": _p(-0.975, 1.35, z + 0.4), "look_to": _p(-0.75, 0.12, z + 0.9), "time": 3.2, "fov": 40.0,
			"call": func() -> void: _snd("trickle", _p(-0.9, 0.5, z + 0.6), -8.0)}]
	if not alone:
		shots.append({"time": 4.0, "fov": 32.0, "ease": "hold",
			"setup": func() -> Dictionary:
				var f := _her.face_point()
				return {"from": f + Vector3(-1.2, 0.0, -1.9), "look": f},
			"call": func() -> void: board.call("_after", 1.1, func() -> void: _her.speak("maudpie/hole_almost", "She was almost out.", cin))})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	ranch.call("_place_player", _p(HOLES[best(1)] * 0.6, 0.05, z + 1.7), PI)
	state = DIG


## Through. All there is to see from in here is the light, and what it does to her face.
func _at_the_end() -> void:
	state = BUSY
	await get_tree().create_timer(1.2, false).timeout
	if _place == null:
		return
	var z := LONG * WALLS
	var x: float = HOLES[best(WALLS - 1)]
	var cin := Cinematic.shared(get_tree())
	var glow := OmniLight3D.new()
	glow.omni_range = 5.0
	glow.light_energy = 2.6
	glow.light_color = COLORS[0]
	_place.add_child(glow)
	glow.position = Vector3(x, 1.4, z + 0.3)
	var tw := glow.create_tween().set_loops()
	for c in COLORS:
		tw.tween_property(glow, "light_color", c, 0.45)
	ranch.call("_place_player", _p(x - 0.7, 0.05, z - 1.7), PI)
	if _her != null:
		_stand_her(_p(x + 0.35, 0.02, z - 1.8), _p(x, 0, z))
	var shots: Array = [
		{"from": _p(-1.7, 1.9, z - 4.5), "to": _p(-1.2, 1.7, z - 3.9), "look": _p(x, 1.2, z), "time": 3.6, "fov": 50.0}]
	if not alone:
		shots.append({"time": 5.0, "fov": 34.0, "ease": "hold",
			"setup": func() -> Dictionary:
				player.visible = false
				var f := _her.face_point()
				return {"from": f + Vector3(-1.3, 0.1, 2.2), "look": f},
			"call": func() -> void: board.call("_after", 2.2, func() -> void: _her.speak("maudpie/hole_good", "It is a good hole.", cin))})
	# A stone back in it, for now.
	var lid := GameProps.make(&"dig_plug_b")
	_place.add_child(lid)
	GameProps.tint(lid, Color(0.6, 0.57, 0.62))
	lid.visible = false
	shots.append({"from": _p(x * 0.35, 1.5, z - 3.4), "look": _p(x, 1.0, z), "time": 2.6, "fov": 42.0,
		"call": func() -> void:
			player.visible = false
			if _her != null:
				_her.visible = false
			lid.visible = true
			lid.position = Vector3(x, 0, z - 1.1)
			var push := lid.create_tween()
			push.tween_property(lid, "position:z", z - 0.12, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			push.tween_callback(func() -> void:
				glow.light_energy = 0.0
				_snd("knock_1", _p(x, 1, z), 2.0))})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	board.call("finish", &"hole")
	await _dark(true, 0.4)
	leave()
	await _dark(false, 0.6)


# --- sound ---------------------------------------------------------------------------------------------------

func _snd(file: String, at: Vector3, db := 0.0) -> void:
	board.call("_snd", file, at, db)


func _play(path: String, at: Vector3, db: float, pitch: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.pitch_scale = pitch
	p.volume_db = db
	p.unit_size = 14.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	_place.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
