extends Node3D
## WHAT YOU DO ON THE DAY OF THE SONIC RAINBOOM (docs/SHOW_MOMENTS.md 5; the day round it is rainboom_day.gd). You are on
## Rainbow Dash's back, going down. Parts of one film, each a shot with no end of its own (cinematic.gd `until`), the lens
## held from here:
##   CHASE  after Rarity, down the line of glitter that comes off her wings, between the clouds. A cloud costs you speed.
##   CONE   the air closes round Dash and pushes back. Hold her on the light, and push as each ring closes.
##   (it breaks: three shots of film)
##   CATCH  three Wonderbolts and Rarity, one after another.
##   PULL   out of the white, the ground of the valley, and up.
## Nothing in it can be lost: clouds only slow you, the cone gives in at last, whoever is missed comes round again, and she
## pulls up by herself if you do not. All of it stands under _set, which goes with the film.
##
## The dive goes a real way down (from the stands to the clouds under the city), slowly; what goes fast is the air
## (shaders/dive_air.gdshader), which costs the main thread one number.

const BOOM_T := 3.2
## How fast it all goes in the second before.
const HUSH := 1.2
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const WingScript := preload("res://encounters/wing_open.gd")
const FlyPoseScript := preload("res://encounters/fly_pose.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

enum { NONE, CHASE, CONE, FILM, CATCH, PULL }

const BOW: Array[Color] = [Color("f24650"), Color("ff9438"), Color("ffe64d"), Color("5cd666"), Color("4d9efa"), Color("a05ae0")]
## In the city's own measure: where the dive begins, which way it goes over the ground, how steep. (Clear of every cloud
## and house by 20 m and more: scenes/test/rainboom_probe.gd asks.)
const START := Vector3(-207.9, 120.0, -135.7)
const HEAD := Vector3(0.9397, 0.0, 0.3420)
const STEEP := 1.0821
const DEEPEST := 280.0
## How far she may go to either side, and up and down, of the middle of the lane.
const WIDE := Vector2(6.4, 4.0)
const STEER := 34.0
const DRAG := 4.6
const ON_LINE := 1.7
const CLOUD_R := 2.1
const RING_T := 1.25
const WINDOW := 0.23
const TRAIL := 34

## The grass she pulls up over: by the west field, past the pump. Eight metres clear of everything on either side.
const DOWN := Vector2(-112.0, -40.0)
const UP := Vector2(-103.0, 0.0)
const FROM_UP := 128.0
const BEND := 60.0
const PULL_STEEP := 1.05

var day: Node3D
var ranch: Node3D
var player: CharacterBody3D
var ground := Callable()
var mode := NONE
var over := false
## For the probe and the tests.
var bumps := 0
var pushes := 0
var late := 0
var missed := 0
var caught := 0
var clean := false
var us := 0
var press := 0.0
var gap := 1.0

var fall: Node3D
var mount: Node3D
var rig: Node3D
var aim: Node3D
var dash: StageActor
var faller: StageActor
var bolts: Array[StageActor] = []
var wings: Node3D
var ring: MeshInstance3D

var _set: Node3D
var _air: MeshInstance3D
var _air_mat: ShaderMaterial
var _cone: MeshInstance3D
var _cone_mat: ShaderMaterial
var _hoop: MeshInstance3D
var _light: Sprite3D
var _trail: MeshInstance3D
var _trail_on := false
var _was_at: PackedVector3Array = []
var _laid := 0.0
var _glitter: MultiMeshInstance3D
var _clouds: Array[Dictionary] = []
var _feathers: Array[Node3D] = []
var _wing_mats: Array[ShaderMaterial] = []
var _spin: Array[float] = []
var _t := 0.0
var _s := 0.0
var _real := 4.0
var _speed := 60.0
var _off := Vector2.ZERO
var _v := Vector2.ZERO
var _slow := 0.0
var _next_cloud := 0.0
var _odd := 0
var _cam := Vector3.ZERO
var _fov := 78.0
var _roll := 0.0
var _jolt := 0.0
var _rt := RING_T
var _wait := 1.0
var _used := false
var _lit := 0.0
var _cracks := 0
var _who := 0
var _far := 0.0
var _tries := 0
var _held: Array[Node3D] = []
var _spots: Array[Vector2] = []
var _halo: Sprite3D
var _along := 0.0
var _pull := 0.0
var _pulled := false
var _asked := 0.0
var _boomed := false
var _was := Transform3D.IDENTITY
var _posed := false
var _wind: AudioStreamPlayer
var _whine: AudioStreamPlayer
var music: AudioStreamPlayer


func setup(day_: Node3D, ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "RainboomPlay"
	day = day_
	ranch = ranch_
	player = player_
	ground = ground_
	set_process(false)


# --- the way down ---------------------------------------------------------------------------------------------

## Which way is down the dive, and its frame: -z along it, y out of its back.
static func frame_of(steep := STEEP, head := HEAD) -> Basis:
	var d := (head * cos(steep) + Vector3.DOWN * sin(steep)).normalized()
	return Basis.looking_at(d, Vector3.UP)


## One metre back up it.
var FRAME_Z := frame_of().z


func origin() -> Vector3:
	return day.call("up_there", START)


func _lane(p: Vector3) -> Vector3:
	return fall.global_transform * p


# --- standing it up --------------------------------------------------------------------------------------------

## Everything it needs, made ahead: call till it is true, a thing a call.
func ready_up() -> bool:
	if _set == null:
		_set = Node3D.new()
		_set.name = "RainboomSet"
		add_child(_set)
		_set.visible = false
		fall = Node3D.new()
		mount = Node3D.new()
		rig = Node3D.new()
		aim = Node3D.new()
		_set.add_child(fall)
		fall.add_child(mount)
		_set.add_child(rig)
		_set.add_child(aim)
		fall.global_transform = Transform3D(frame_of(), origin())
		_clouds.clear()
		_feathers.clear()
		_spots.clear()
		return false
	if _air == null:
		_air = _mesh(_air_mesh(), "dive_air")
		_air_mat = _air.material_override
		_air.custom_aabb = AABB(Vector3(-80, -80, -240), Vector3(160, 160, 280))
		return false
	if _cone == null:
		_cone = _mesh(_cone_mesh(), "air_cone")
		_cone_mat = _cone.material_override
		_cone.reparent(mount, false)
		_cone.visible = false
		return false
	if _hoop == null:
		var m := TorusMesh.new()
		m.inner_radius = 0.965
		m.outer_radius = 1.0
		m.rings = 48
		m.ring_segments = 6
		_hoop = MeshInstance3D.new()
		_hoop.mesh = m
		_hoop.material_override = _glow(Color(1, 1, 1, 0.9))
		_hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fall.add_child(_hoop)
		_hoop.visible = false
		_light = _star(Color(1.0, 0.97, 0.82), 9.0, &"puff")
		fall.add_child(_light)
		_light.visible = false
		_halo = _star(Color(1.0, 0.95, 0.6, 0.75), 4.6, &"puff")
		fall.add_child(_halo)
		_halo.visible = false
		return false
	if _trail == null:
		_trail = MeshInstance3D.new()
		_trail.mesh = ArrayMesh.new()
		_trail.top_level = true
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rainbow.gdshader")
		m.set_shader_parameter(&"brightness", 1.1)
		m.set_shader_parameter(&"deep", 0.8)
		m.set_shader_parameter(&"alpha", 0.92)
		_trail.material_override = m
		_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set.add_child(_trail)
		_trail.global_transform = Transform3D.IDENTITY
		return false
	if ring == null:
		ring = MeshInstance3D.new()
		ring.mesh = _ring_mesh()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rainbow.gdshader")
		m.set_shader_parameter(&"ring", true)
		m.set_shader_parameter(&"deep", 1.0)
		m.set_shader_parameter(&"brightness", 1.25)
		m.set_shader_parameter(&"alpha", 0.95)
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set.add_child(ring)
		ring.visible = false
		return false
	if _glitter == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var q := QuadMesh.new()
		q.size = Vector2(0.5, 0.5)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.billboard_keep_scale = true
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.vertex_color_use_as_albedo = true
		sm.albedo_texture = GroundCue.picture(&"star")
		sm.disable_fog = true
		q.material = sm
		mm.mesh = q
		mm.instance_count = 44
		for i in 44:
			mm.set_instance_color(i, (BOW[i % 6] as Color).lerp(Color.WHITE, 0.45))
		_glitter = MultiMeshInstance3D.new()
		_glitter.multimesh = mm
		_glitter.custom_aabb = AABB(Vector3(-20, -20, -80), Vector3(40, 40, 100))
		_glitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fall.add_child(_glitter)
		return false
	if _clouds.size() < 9:
		var n := GameProps.make_cloud(&"cl_fluff")
		fall.add_child(n)
		var big := 0.1
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "Hit":
				mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			big = maxf(big, maxf(mi.get_aabb().size.x, mi.get_aabb().size.z) * 0.5)
		n.scale = Vector3.ONE * (CLOUD_R * 1.25 / big)
		n.visible = false
		_clouds.append({"n": n, "p": Vector2.ZERO, "z": 99.0, "hit": false})
		return false
	if _feathers.size() < 7:
		var f := GameProps.make(&"rb_feather")
		GameProps.tint(f, [Color("f6c56a"), Color("bfe0f2"), Color("fdfdfd")][_feathers.size() % 3])
		fall.add_child(f)
		f.scale = Vector3.ONE * 1.5
		f.position = Vector3(0, 0, 60)
		_feathers.append(f)
		return false
	return bool(_cast())


## Who is in it. rainboom_day.gd says who (cast()); one of them a call.
func _cast() -> bool:
	var who: Dictionary = day.call("cast")
	if dash == null and who.dash != &"":
		if not StageActor.may_stand(who.dash):
			return false
		dash = StageActor.spawn(_set, who.dash, origin())
		if who.dash == &"rainbowdash":
			dash.acting.coat_override = Color(0.47, 0.76, 0.95)
			dash.acting.painted_lid = false
		wing_it(dash)
		dash.visible = false
		return false
	if faller == null and who.faller != &"":
		if not StageActor.may_stand(who.faller):
			return false
		faller = StageActor.spawn(_set, who.faller, origin())
		faller.visible = false
		return false
	if wings == null:
		wings = _gossamer()
		_set.add_child(wings)
		if faller != null:
			pin(faller, wings, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 1.12, 0.06)), ["DEF_Chest2", "Chest2"])
		return false
	if bolts.size() < (who.bolts as Array).size():
		var id: StringName = who.bolts[bolts.size()]
		if not StageActor.may_stand(id):
			return false
		var b := StageActor.spawn(_set, id, origin())
		_suit(b)
		b.visible = false
		bolts.append(b)
		return false
	return true


func _mesh(m: Mesh, shader: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/%s.gdshader" % shader)
	n.material_override = sm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.add_child(n)
	return n


static func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = c
	return m


static func _star(c: Color, size: float, kind: StringName) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


## Streaks close by, shreds of cloud farther out: 300 of them, one draw.
static func _air_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in 300:
		var puff := i % 5 == 0
		var a := rng.randf() * TAU
		var r := rng.randf_range(13.0, 46.0) if puff else rng.randf_range(4.5, 26.0)
		var at := Vector3(cos(a) * r, sin(a) * r, rng.randf() * 220.0)
		var w := rng.randf_range(4.0, 9.0) if puff else rng.randf_range(0.02, 0.055)
		var size := Vector2(w, w * rng.randf_range(0.6, 0.9)) if puff else Vector2(w, rng.randf_range(2.0, 5.0))
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at)
			uv.append(c)
			uv2.append(size)
		var b := i * 4
		ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## A shell round her: its point 2.4 m ahead of her, open 5 m behind.
static func _cone_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const AROUND := 48
	const ROWS := 14
	for j in ROWS + 1:
		var t := float(j) / ROWS
		for i in AROUND + 1:
			var a := TAU * i / AROUND
			var r := 3.1 * pow(t, 0.62)
			st.set_uv(Vector2(float(i) / AROUND, t))
			st.set_normal(Vector3(cos(a), sin(a), -0.55).normalized())
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r + 0.75, -2.4 + 7.4 * t))
	for j in ROWS:
		for i in AROUND:
			var p := j * (AROUND + 1) + i
			for k: int in [p, p + 1, p + AROUND + 1, p + 1, p + AROUND + 2, p + AROUND + 1]:
				st.add_index(k)
	return st.commit()


## Flat round its own z, r 1; UV.y goes over the bands, red outermost.
static func _ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const AROUND := 128
	for i in AROUND + 1:
		var a := TAU * i / AROUND
		for k in 2:
			st.set_uv(Vector2(float(i) / AROUND, k))
			st.add_vertex(Vector3(cos(a), sin(a), 0) * (1.0 if k == 0 else 0.72))
	for i in AROUND:
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	return st.commit()


## A wing either side of (0, 0, 0), standing up out of her back.
func _gossamer() -> Node3D:
	var n := Node3D.new()
	n.name = "Gossamer"
	_wing_mats.clear()
	for s: float in [-1.0, 1.0]:
		var q := QuadMesh.new()
		q.size = Vector2(1.75, 1.75)
		q.subdivide_width = 7
		q.subdivide_depth = 1
		q.center_offset = Vector3(0.875, -0.115 * 1.75, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/gossamer.gdshader")
		m.set_shader_parameter(&"wing", load("res://assets/textures/gossamer.png"))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0
		mi.position.x = s * 0.05
		mi.scale.x = s
		n.add_child(mi)
		_wing_mats.append(m)
	return n


func burn(k: float) -> void:
	for m in _wing_mats:
		m.set_shader_parameter(&"burn", k)


## `n` on her, `at` in her own frame (she faces -z), and then it goes where the bone goes.
static func pin(on: StageActor, n: Node3D, at: Transform3D, bones: Array) -> void:
	var sks := on.body.find_children("*", "Skeleton3D", true, false)
	if n.get_parent() == null:
		on.add_child(n)
	n.global_transform = on.global_transform * at
	if sks.is_empty():
		n.reparent(on)
		return
	var sk := sks[0] as Skeleton3D
	for b: String in bones:
		if sk.find_bone(b) >= 0:
			var p := BoneAttachment3D.new()
			p.bone_name = b
			sk.add_child(p)
			n.reparent(p)
			return
	n.reparent(on)


## The Wonderbolts' blue, and their goggles; the head and the wings are her own.
func _suit(b: StageActor) -> void:
	for mi: MeshInstance3D in b.body.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).to_lower()
		if mi.mesh == null or not ("bodies" in nm or "hooves" in nm):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null:
				continue
			var own := (preload("res://systems/same_paint.gd")).of(m)
			own.set_shader_parameter(&"use_texture", false)
			own.set_shader_parameter(&"albedo", Color("2f62c4"))
			mi.set_surface_override_material(i, own)
	var g := GameProps.make(&"rb_goggles")
	pin(b, g, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.525, -0.665)), ["Head", "DEF_Head"])


## Wings out and legs trailing, whichever family of rig she is.
static func wing_it(a: StageActor) -> void:
	PonyWings.set_spread(a.body, true)
	if a.id == &"rainbowdash" or a.id == &"fluttershy":
		var sk := a.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		(WingScript.attach(sk) as SkeletonModifier3D).influence = 1.0
		var pose: SkeletonModifier3D = FlyPoseScript.attach(sk)
		pose.influence = 1.0
	elif a.flight != null:
		a.flight.take_off(0.0)
	a.clip(&"idle", 0.0)


# --- you, on her back ----------------------------------------------------------------------------------------------

func _vis() -> Node3D:
	return player.get_node_or_null(^"Visuals") as Node3D


func hold_you(on: bool) -> void:
	if _posed == on:
		return
	_posed = on
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = not on
	var v := _vis()
	if v == null:
		return
	if on:
		_was = v.transform
	else:
		v.transform = _was


func clip(id: StringName, blend := 0.15) -> void:
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(id) and an.current_animation != id:
		an.play(id, blend)


## Flat along her back, forelegs round her neck. With nopony under you, you fly it yourself.
func seat(on: Transform3D) -> void:
	var lies := dash != null
	var x := on * (Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.98, 0.42)) if lies else Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)))
	player.global_position = x.origin
	player.velocity = Vector3.ZERO
	var v := _vis()
	if v != null:
		v.global_transform = Transform3D(x.basis.scaled_local(_was.basis.get_scale()), x.origin)
	clip(&"lie" if lies else &"gallop")


static func _axis(a: StringName, b: StringName) -> float:
	return Input.get_axis(a, b) if InputMap.has_action(a) and InputMap.has_action(b) else 0.0


static func _hit_key(a: StringName) -> bool:
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func key(a: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)


## You both, there: for the films before and after.
func fly(x: Transform3D) -> void:
	# (Skipped: the mount's own tween takes one more step after strike() has let the set go.)
	if _set == null or not is_instance_valid(mount):
		return
	_set.visible = true
	mount.global_transform = x
	_place()


# --- the parts ---------------------------------------------------------------------------------------------------------

func _begin(part: int) -> void:
	mode = part
	over = false
	_t = 0.0
	_set.visible = true
	set_process(true)
	hold_you(true)


## The lens is ours while it is on: Cinematic only says how long.
func _shot(call: Callable, caption: String) -> Dictionary:
	return {"from": Vector3.ZERO, "follow": rig, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": 80.0, "dof_amount": 0.0,
		"until": func() -> bool: return over, "call": call, "caption": caption}


## All of the dive, as shots.
func shots() -> Array:
	return [
		_shot(chase, "Down the glitter! Mind the clouds"),
		_shot(cone, "Hold her on the light.  %s  as each ring closes" % key(&"jump")),
		{"time": 1.0, "fov": 34.0, "dof_amount": 0.0, "with_you": true, "setup": func() -> Dictionary:
			var x := mount.global_transform
			var f := x * Vector3(0, 1.45, -0.6)
			return {"from": x.basis * Vector3(0.9, 0.35, -3.0) + Vector3(0, 1.0, 0), "to": x.basis * Vector3(0.7, 0.3, -2.6) + Vector3(0, 1.0, 0), "follow": mount, "look": f, "look_to": f - x.basis.z * HUSH},
			"call": hush},
		# Before her and a little over her way: she comes down at you, and behind her it opens over all of the sky.
		{"time": BOOM_T, "fov": 60.0, "fov_to": 72.0, "ease": "out", "dof_amount": 0.0, "with_you": true, "flash": 0.55, "shake": 1.4, "setup": func() -> Dictionary:
			var x := fall.global_basis
			return {"from": x * Vector3(2.6, 3.2, -7.5), "to": x * Vector3(4.4, 4.6, -12.0), "follow": mount, "look_node": mount, "look_height": 1.6},
			"call": boom},
		_shot(catch_them, "Catch them!"),
		_shot(pull_up, ""),
	]


func chase() -> void:
	_begin(CHASE)
	_s = 0.0
	gap = 1.0
	_off = Vector2(0, 0.6)
	_v = Vector2.ZERO
	_slow = 0.0
	_real = 4.4
	_speed = 40.0
	_next_cloud = 0.6
	_fov = 70.0
	_cam = Vector3.INF
	if dash != null:
		dash.visible = true
		dash.express(&"determined", 0.0)
	if faller != null:
		faller.visible = true
		faller.clip(&"struggle", 0.0)
		faller.express(&"gasp", 0.0)
	burn(0.62)
	_spin.clear()
	for i in bolts.size():
		bolts[i].visible = true
		bolts[i].clip(&"sleep", 0.0)
		_spin.append(1.1 + 0.5 * i)
	_wind = day.call("hall", "wind", -7.0, true)
	music = day.call("hall", "dive", -8.0, true, &"Music")
	day.call("hall", "whoosh", -4.0)
	day.call("hall", "falling", -14.0)


## Where the glitter lies, by the time it was shed.
static func line_at(t: float) -> Vector2:
	var k := clampf(t * 0.22, 0.25, 1.0)
	return Vector2(4.3 * sin(0.62 * t) + 1.0 * sin(1.45 * t + 0.4), 0.5 + 2.4 * sin(0.47 * t + 0.8)) * k


## How far ahead of you she is.
func lead() -> float:
	return 9.5 + 15.0 * gap


## Where you should be now.
func line_here() -> Vector2:
	return line_at(_t - lead() / 58.0)


func cone() -> void:
	mode = CONE
	over = false
	_t = 0.0
	press = 0.0
	_cracks = 0
	_rt = RING_T
	_wait = 1.4
	_used = false
	for c in _clouds:
		c.z = 99.0
		(c.n as Node3D).visible = false
	_glitter.visible = false
	_cone.visible = true
	_light.visible = true
	_whine = day.call("hall", "cone", -14.0, true)
	if faller != null:
		day.call("say", dash, "rarity_hold", "Come on... come ON!")


func hush() -> void:
	mode = FILM
	over = false
	_t = 0.0
	_real = HUSH
	_hoop.visible = false
	_light.visible = false
	press = 1.0
	if dash != null:
		dash.express(&"wince", 0.1)
	for p: AudioStreamPlayer in [_whine, _wind, music]:
		if p != null and is_instance_valid(p):
			p.create_tween().tween_property(p, "volume_db", -60.0, 0.8)
	day.call("hall", "hush", -3.0)


func boom() -> void:
	_boomed = true
	_t = 0.0
	_real = 26.0
	_cone.visible = false
	_trail_on = true
	_was_at.clear()
	ring.visible = true
	ring.global_transform = fall.global_transform.translated_local(Vector3(0, 0.8, 0))
	# It hangs where it broke while she falls away from it: as wide as the picture from the first tick, and then past it.
	ring.create_tween().tween_method(func(t: float) -> void:
		var off := 11.0 + 1.5 * t + _real * t
		ring.scale = Vector3.ONE * maxf(1.0, off * lerpf(0.2, 0.62, 1.0 - exp(-5.0 * t)) * (1.0 + 0.1 * t + 0.9 * maxf(0.0, t - 2.3)))
		(ring.material_override as ShaderMaterial).set_shader_parameter(&"alpha", 1.0 - 0.6 * smoothstep(BOOM_T - 0.8, BOOM_T, t)), 0.0, BOOM_T, BOOM_T)
	if dash != null:
		dash.express(&"grin", 0.1)
	day.call("hall", "boom", 2.0)
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and _set != null and mode != NONE:
			music = day.call("hall", "upward", -5.0, false, &"Music"))


func catch_them() -> void:
	mode = CATCH
	over = false
	_t = 0.0
	_real = minf(12.0, maxf(1.0, (DEEPEST - _s) / 14.0))
	_speed = 150.0
	_who = 0
	_tries = 0
	_far = 58.0
	_fov = 100.0
	_cam = Vector3.INF
	_held.clear()
	_spots.assign([Vector2(3.6, 1.6), Vector2(-3.9, -0.6), Vector2(2.2, -2.3), Vector2(-0.6, 1.0)])
	_wind = day.call("hall", "wind", -5.0, true)
	if faller == null:
		wings.visible = false


## Who comes when: the Wonderbolts, then her.
func _to_catch() -> Array[StageActor]:
	var l: Array[StageActor] = []
	l.append_array(bolts)
	if faller != null:
		l.append(faller)
	return l


func pull_up() -> void:
	day.call("back_down")
	mode = PULL
	over = false
	_t = 0.0
	_along = 0.0
	_pull = 0.0
	_pulled = false
	clean = false
	_asked = 0.0
	_cam = Vector3.INF
	_fov = 98.0
	_halo.visible = false
	_air.visible = false
	ring.visible = false
	_was_at.clear()
	day.call("hall", "boom_far", -3.0)


# --- every frame ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _set == null or mode == NONE:
		return
	var t0 := Time.get_ticks_usec()
	var dt := minf(delta, 0.05)
	_t += dt
	_jolt = maxf(0.0, _jolt - dt * 2.2)
	_lit = maxf(0.0, _lit - dt * 2.6)
	match mode:
		CHASE:
			_step_chase(dt)
		CONE:
			_step_cone(dt)
		CATCH:
			_step_catch(dt)
	if mode == PULL:
		_step_pull(dt)
	else:
		_go_down(dt)
	_ribbon()
	us = Time.get_ticks_usec() - t0


## The part all of the dive has: down the way, the air by, her and you, the lens.
func _go_down(dt: float) -> void:
	# (However long you are about it, there is room left under you for what comes after.)
	_s = minf(DEEPEST, _s + _real * dt * (clampf((190.0 - _s) / 40.0, 0.0, 1.0) if mode == CHASE or mode == CONE else 1.0))
	fall.global_transform = Transform3D(frame_of(), origin() - frame_of().z * _s)
	_air_mat.set_shader_parameter(&"run", fmod(float(_air_mat.get_shader_parameter(&"run") if _air_mat.get_shader_parameter(&"run") != null else 0.0) + _speed * dt, 220.0))
	_air_mat.set_shader_parameter(&"stretch", clampf(_speed / 60.0, 0.6, 2.6))
	mount.position = Vector3(_off.x, _off.y, 0)
	mount.rotation = Vector3(_v.y * 0.045, -_v.x * 0.03, -_v.x * 0.07)
	_place()
	for i in bolts.size():
		if not _held.has(bolts[i]) and mode != CATCH:
			_tumble(bolts[i], Vector3([-7.5, 8.5, 1.0][i % 3], [3.4, 4.6, 7.0][i % 3], -36.0 - 6.0 * i), i)
	if _wind != null and is_instance_valid(_wind) and mode != FILM:
		_wind.pitch_scale = clampf(0.7 + _speed / 160.0, 0.7, 1.7)
	if mode != FILM:
		_lens(dt, Vector3(_off.x * 0.62, _off.y * 0.62 + 3.2, 6.3 - 0.9 * press), Vector3(_off.x * 0.5, _off.y * 0.5 + 0.6, -26.0))


func _place() -> void:
	if dash != null:
		dash.global_transform = mount.global_transform
	seat(mount.global_transform)
	var k := 1.0 - exp(-8.0 * minf(get_process_delta_time(), 0.05))
	for i in _held.size():
		var n := _held[i]
		if is_instance_valid(n):
			var spot: Vector3 = _hold_at(n)
			n.global_transform = n.global_transform.interpolate_with(mount.global_transform * Transform3D(Basis(Vector3.UP, 0.5 * signf(spot.x)) * Basis(Vector3.FORWARD, 0.3 * spot.x), spot), k)


## Rarity before her, in her forelegs; the Wonderbolts on the rainbow behind.
func _hold_at(n: Node3D) -> Vector3:
	if n == faller:
		return Vector3(0, -0.55, -1.0)
	return [Vector3(-1.7, 0.2, 2.0), Vector3(1.7, 0.2, 2.0), Vector3(0, -0.9, 2.6)][bolts.find(n) % 3]


func _tumble(a: StageActor, at: Vector3, i: int) -> void:
	var r: float = _t * (_spin[i] if i < _spin.size() else 1.3)
	a.global_transform = fall.global_transform * Transform3D(Basis.from_euler(Vector3(r, r * 0.6 + i, 0.4 * sin(r))), at + Vector3(0, 0.5 * sin(r), 0))


## The game's lens, held from here, after Cinematic has had its say: it leans with her, and it is shaken.
func _lens(dt: float, eye: Vector3, at: Vector3) -> void:
	if _cam == Vector3.INF:
		_cam = eye
	_cam = _cam.lerp(eye, 1.0 - exp(-7.0 * dt))
	var sh := _jolt * _jolt * 0.5 + (0.05 * press if mode == CONE else 0.0) + 0.012
	var e := _cam + Vector3(sin(_t * 41.0), sin(_t * 47.0 + 1.0), 0) * sh
	_roll = lerpf(_roll, -_v.x * 0.022, 1.0 - exp(-5.0 * dt))
	_look(_lane(e), _lane(at), fall.global_basis.y)


func _look(eye: Vector3, at: Vector3, up: Vector3) -> void:
	rig.global_position = eye
	aim.global_position = at
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or not Cinematic.is_playing():
		return
	cam.global_position = eye
	cam.look_at(at, up)
	cam.rotate_object_local(Vector3.FORWARD, _roll)
	cam.fov = _fov


func _steer(dt: float, pull := Vector2.ZERO, most := WIDE, k := 1.0) -> void:
	var want := Vector2(_axis(&"move_left", &"move_right"), _axis(&"move_back", &"move_forward")).limit_length(1.0)
	_v += (want * STEER * k + pull) * dt
	_v *= exp(-DRAG * dt)
	_off += _v * dt
	var c := Vector2(clampf(_off.x, -most.x, most.x), clampf(_off.y, -most.y, most.y))
	if c.x != _off.x:
		_v.x = 0.0
	if c.y != _off.y:
		_v.y = 0.0
	_off = c


func _step_chase(dt: float) -> void:
	_slow = maxf(0.0, _slow - dt)
	_steer(dt)
	var near := _off.distance_to(line_here()) < ON_LINE
	if _t > 1.5 and _slow <= 0.0:
		gap = maxf(0.0, gap - dt * (0.066 if near else 0.026))
	_speed = lerpf(_speed, 26.0 if _slow > 0.0 else (66.0 if near else 50.0), 1.0 - exp(-3.0 * dt))
	_fov = lerpf(_fov, (72.0 if _slow > 0.0 else 80.0) + 8.0 * (1.0 - gap), 1.0 - exp(-2.5 * dt))
	# Her, and what comes off her wings: it hangs in the air where she shed it, and you go down it.
	var ahead := lead()
	var at := line_at(_t)
	var her := faller if faller != null else wings
	her.global_transform = fall.global_transform * Transform3D(Basis.from_euler(Vector3(0.9 + 0.5 * sin(_t * 2.3), _t * 1.3, 0.5 * sin(_t * 3.1))), Vector3(at.x, at.y, -ahead))
	var mm := _glitter.multimesh
	_glitter.visible = true
	for i in mm.instance_count:
		var z := ahead * (1.0 - (i + fposmod(_t * 9.0, 1.0)) / mm.instance_count)
		var p := line_at(_t - (ahead - z) / 58.0)
		var w := 0.35 + 0.5 * absf(sin(i * 2.4 + _t * 5.0))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * w), Vector3(p.x + 0.3 * sin(i * 5.1), p.y + 0.3 * cos(i * 3.7), -z)))
	_next_cloud -= dt
	if _next_cloud <= 0.0 and gap > 0.12:
		_next_cloud = 0.62
		_odd += 1
		for c in _clouds:
			if c.z > 12.0:
				var a := _odd * 2.4
				c.z = -140.0
				c.hit = false
				c.p = line_at(_t + 140.0 / 58.0 - ahead / 58.0) + Vector2(cos(a), sin(a) * 0.8) * (3.5 + 1.1 * (_odd % 3))
				(c.n as Node3D).visible = true
				(c.n as Node3D).rotation = Vector3(0.9, _odd * 1.3, 0.2)
				break
	for c in _clouds:
		if c.z > 12.0:
			continue
		var was: float = c.z
		c.z += _speed * dt
		(c.n as Node3D).position = Vector3(c.p.x, c.p.y, c.z)
		if was < 0.4 and c.z >= -0.6 and not c.hit and _off.distance_to(c.p) < CLOUD_R:
			c.hit = true
			bumps += 1
			_slow = 0.85
			_jolt = 1.0
			(c.n as Node3D).visible = false
			_burst(_lane(Vector3(c.p.x, c.p.y, -0.5)))
			day.call("hall", "puff", 0.0)
		if c.z > 12.0:
			(c.n as Node3D).visible = false
	for i in _feathers.size():
		var z := fposmod(_t * _speed * 0.75 + i * 21.0, 150.0) - 140.0
		_feathers[i].transform = Transform3D(Basis.from_euler(Vector3(_t * 2.0 + i, _t * 1.4, i)).scaled(Vector3.ONE * 1.5), Vector3(5.0 * sin(i * 2.6), 0.6 + 3.2 * cos(i * 1.9), z))
	if gap <= 0.0:
		over = true


## The light she is to be held on: it wanders, more as it goes.
func light_at() -> Vector2:
	return Vector2(1.9 * sin(0.9 * _t), 0.4 + 1.1 * sin(1.17 * _t + 0.6)) * (0.5 + 0.5 * press)


## Seconds till the ring closes on her (below 0: it has).
func ring_in() -> float:
	return _rt if _wait <= 0.0 else INF


func _step_cone(dt: float) -> void:
	var gust := Vector2(sin(_t * 1.7) + 0.6 * sin(_t * 3.1 + 1.0), 0.8 * cos(_t * 1.3 + 0.5)) * (6.0 + 9.0 * press)
	_steer(dt, gust, Vector2(4.4, 3.2), 0.9)
	var held := _off.distance_to(light_at()) < 1.35
	press += dt * (0.020 if held else -0.022)
	# It has cracked so far, and it does not close again; and it gives in at last.
	press = maxf(press, _cracks / 3.0)
	if _t > 22.0:
		press += dt * 0.06
	_speed = 66.0 + 64.0 * press
	_fov = lerpf(_fov, 88.0 - 14.0 * press + 6.0 * _lit, 1.0 - exp(-4.0 * dt))
	_real = 3.4
	if _wait > 0.0:
		_wait -= dt
		_hoop.visible = false
		if _wait <= 0.0:
			_rt = RING_T
			_used = false
	else:
		_rt -= dt
		var k := maxf(_rt, 0.0) / RING_T
		_hoop.visible = _rt > -0.05
		_hoop.transform = Transform3D((Basis(Vector3.RIGHT, PI * 0.5)).scaled(Vector3.ONE * lerpf(1.7, 7.5, k)), Vector3(_off.x, _off.y + 0.8, lerpf(-2.2, -26.0, k)))
		var hot := clampf(1.0 - absf(_rt) / WINDOW, 0.0, 1.0)
		(_hoop.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.75).lerp(Color(1.0, 0.86, 0.25, 1.0), 1.0 if hot > 0.0 else 0.0)
		if _rt < -WINDOW:
			if not _used:
				late += 1
				_v += Vector2(sin(_t * 7.0), cos(_t * 5.0)) * 5.0
				_jolt = maxf(_jolt, 0.6)
				day.call("hall", "back", -5.0)
			_wait = lerpf(0.42, 0.14, press)
	if _hit_key(&"jump") and _wait <= 0.0 and not _used:
		_used = true
		if absf(_rt) <= WINDOW:
			pushes += 1
			press += 0.09
			_wait = lerpf(0.5, 0.22, press)
			_lit = 1.0
			_jolt = maxf(_jolt, 0.75)
			_hoop.visible = false
			day.call("hall", "push", -1.0, false, &"", 0.9 + 0.35 * press)
		else:
			late += 1
			day.call("hall", "back", -8.0)
	press = clampf(press, 0.0, 1.0)
	if int(press * 3.0) > _cracks and press < 1.0:
		_cracks = int(press * 3.0)
		_lit = 1.0
		_jolt = 1.0
		day.call("hall", "crack_%d" % _cracks, 0.0)
	_cone_mat.set_shader_parameter(&"shown", clampf(_t * 0.6, 0.0, 1.0))
	_cone_mat.set_shader_parameter(&"press", press)
	_cone_mat.set_shader_parameter(&"cracks", clampf((press - 0.3) / 0.7, 0.0, 1.0))
	_cone_mat.set_shader_parameter(&"lit", _lit)
	var l := light_at()
	_light.position = Vector3(l.x * 1.9, l.y * 1.9 + 0.6, -30.0)
	_light.modulate = Color(1.0, 0.97, 0.82, 0.9) if held else Color(1.0, 0.75, 0.55, 0.55)
	if _whine != null and is_instance_valid(_whine):
		_whine.volume_db = lerpf(-14.0, -1.0, press)
		_whine.pitch_scale = 0.8 + 1.2 * press
	if music != null and is_instance_valid(music):
		music.pitch_scale = 1.0 + 0.06 * press
	if faller != null:
		_tumble(faller, Vector3(l.x * 1.7, l.y * 1.7 - 0.3, -21.0), 0)
	if press >= 1.0:
		over = true


## Who is next, where she comes by, and how near you must be.
func next_at() -> Vector2:
	return _spots[_who % 4] + Vector2(0.9 * sin(_t * 1.3 + _who), 0.5 * cos(_t * 1.1 + _who))


func _step_catch(dt: float) -> void:
	_steer(dt, Vector2.ZERO, WIDE, 1.25)
	_fov = lerpf(_fov, 94.0, 1.0 - exp(-2.0 * dt))
	var all := _to_catch()
	if _who >= all.size():
		_halo.visible = false
		if not over and _far >= 0.0:
			_far = -1.0
			var tw := create_tween()
			tw.tween_method(func(k: float) -> void: day.call("whiten", k), 0.0, 1.0, 0.7).set_delay(0.5)
			tw.tween_callback(func() -> void: over = true)
		return
	for i in range(_who + 1, all.size()):
		_tumble(all[i], Vector3(_spots[i % 4].x * 1.5, _spots[i % 4].y * 1.5 + 2.0, -58.0 - 9.0 * (i - _who)), i)
	var a := all[_who]
	var p := next_at()
	_far -= dt * (24.0 if _who < 3 else 20.0)
	_tumble(a, Vector3(p.x, p.y, -maxf(_far, -8.0)), _who)
	_halo.visible = _far > 2.0
	_halo.position = Vector3(p.x, p.y + 0.9, -_far - 1.0)
	_halo.modulate.a = 0.4 + 0.3 * sin(_t * 9.0)
	var wide := 2.0 + 1.1 * _tries
	if _tries >= 2:
		_v += (p - _off) * 14.0 * dt
	if _far <= 1.2 and _far > -2.5 and _off.distance_to(p) < wide:
		caught += 1
		_held.append(a)
		a.clip(&"lie", 0.1)
		a.express(&"dazed" if a != faller else &"happy", 0.1)
		_jolt = 0.5
		_burst(_lane(Vector3(p.x, p.y + 0.8, 0)), true)
		day.call("hall", "catch_%d" % clampi(caught + 4 - all.size(), 1, 4), -1.0)
		_who += 1
		_tries = 0
		_far = 40.0
	elif _far <= -7.0:
		# She comes round again, and nearer.
		missed += 1
		_tries += 1
		_far = 44.0


# --- the turn upward -------------------------------------------------------------------------------------------------------------

func _over_the_grass() -> Vector3:
	var d := UP - DOWN
	return Vector3(d.x, 0, d.y).normalized()


## `m` metres along it: [place, way]. Down at a slant, round a bend 60 across, level over the grass, and up a little.
func path(m: float) -> Array:
	var h := _over_the_grass()
	var arc := BEND * PULL_STEEP
	var line := (FROM_UP - BEND * (1.0 - cos(PULL_STEEP))) / sin(PULL_STEEP)
	var base := Vector3(DOWN.x, 0, DOWN.y)
	var low := float(ground.call(DOWN.x, DOWN.y))
	if m < line:
		var d := h * cos(PULL_STEEP) + Vector3.DOWN * sin(PULL_STEEP)
		var top := base - h * (line * cos(PULL_STEEP) + BEND * sin(PULL_STEEP)) + Vector3(0, low + FROM_UP, 0)
		return [top + d * m, d]
	if m < line + arc:
		var a := PULL_STEEP - (m - line) / BEND
		return [base - h * BEND * sin(a) + Vector3(0, low + BEND * (1.0 - cos(a)), 0), h * cos(a) + Vector3.DOWN * sin(a)]
	var p := base + h * (m - line - arc)
	p.y = lerpf(low, float(ground.call(p.x, p.z)), clampf((m - line - arc) / 6.0, 0.0, 1.0))
	return [p, h]


func path_long() -> float:
	return (FROM_UP - BEND * (1.0 - cos(PULL_STEEP))) / sin(PULL_STEEP) + BEND * PULL_STEEP + DOWN.distance_to(UP)


func _step_pull(dt: float) -> void:
	day.call("whiten", 1.0 - smoothstep(0.05, 0.7, _t))
	var level := path_long() - DOWN.distance_to(UP)
	var left := path_long() - _along
	var bend := level - BEND * PULL_STEEP
	# She waits for you at the top of the bend: the world goes slow, and if nothing comes she does it herself.
	var speed := 46.0 if _along < level else maxf(5.0, 34.0 * minf(1.0, left / 34.0))
	if not _pulled and _along > bend - 26.0:
		if _asked == 0.0:
			Cinematic.shared(get_tree()).line("%s  UP!" % key(&"jump"))
			day.call("hall", "pull_up", -1.0)
		_asked += dt
		speed *= 0.24
		if _hit_key(&"jump") or _hit_key(&"move_forward") or _hit_key(&"move_back"):
			_pulled = true
			clean = true
		elif _asked > 1.5:
			_pulled = true
		if _pulled:
			Cinematic.shared(get_tree()).line("")
			_jolt = 0.8
	var was := _along
	_along = minf(path_long(), _along + speed * dt)
	var at := path(_along)
	_pull = move_toward(_pull, 1.0 if _pulled else 0.0, dt * 1.6)
	var clear := 1.5 if clean else 0.75
	var b := Basis.looking_at(at[1], Vector3.UP)
	mount.global_transform = Transform3D(b * Basis(Vector3.RIGHT, 0.10 * _pull), (at[0] as Vector3) + Vector3(0, clear, 0))
	_place()
	if was < level and _along >= level:
		_jolt = 1.0
		day.call("hall", "skim", -2.0)
		day.call("ring_out", Vector2(DOWN.x, DOWN.y))
		if not clean:
			for i in 5:
				_burst(path(level + 2.0 + 2.0 * i)[0] + Vector3(0, 0.4, 0))
	_fov = lerpf(_fov, 98.0 if _along < level else 66.0, 1.0 - exp(-1.6 * dt))
	var back := mount.global_transform * Vector3(0.6 * smoothstep(level, level + 20.0, _along) * 3.0, 2.7, 6.4)
	if _cam == Vector3.INF:
		_cam = back
	_cam = _cam.lerp(back, 1.0 - exp(-11.0 * dt))
	_cam.y = maxf(_cam.y, float(ground.call(_cam.x, _cam.z)) + 0.8)
	_roll = 0.0
	var sh := _jolt * _jolt * 0.35
	_look(_cam + Vector3(sin(_t * 41.0), sin(_t * 47.0), 0) * sh, mount.global_transform * Vector3(0, 1.0, -9.0), Vector3.UP)
	if _along >= path_long() - 0.4:
		over = true


# --- small things ------------------------------------------------------------------------------------------------------------------

## Her rainbow, along the way she came: in the lane it goes back past you, over the grass it lies where she flew.
func _ribbon() -> void:
	if not _trail_on or _trail == null:
		return
	var here := mount.global_transform * Vector3(0, 0.75, 1.0)
	var side := mount.global_basis.x * 0.62
	var long := TRAIL
	if mode == FILM and ring != null and ring.visible:
		# Behind the boom it is as wide as a road, turned to the lens, all the way back to where the ring opened.
		long = 120
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var s := fall.global_basis.z.cross(cam.global_position - here)
			if s.length() > 0.1:
				side = -s.normalized() * 1.1
	if mode != PULL:
		# Everything she has left goes back up the lane.
		var by := fall.global_basis.z * minf(_speed, 90.0) * minf(get_process_delta_time(), 0.05) if mode != FILM else Vector3.ZERO
		for i in range(0, _was_at.size()):
			_was_at[i] += by
	# (A place every thirtieth of a second, whatever the picture runs at; the last one is always hers.)
	_laid += minf(get_process_delta_time(), 0.05)
	if _laid < 0.033 and _was_at.size() >= 4:
		_was_at[-2] = here - side
		_was_at[-1] = here + side
	else:
		_laid = 0.0
		_was_at.append(here - side)
		_was_at.append(here + side)
	if _was_at.size() > long * 2:
		_was_at = _was_at.slice(_was_at.size() - long * 2)
	var m := _trail.mesh as ArrayMesh
	m.clear_surfaces()
	var n := _was_at.size() / 2
	if n < 3:
		return
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in n:
		uv.append(Vector2(float(i) / (n - 1), 0))
		uv.append(Vector2(float(i) / (n - 1), 1))
		if i > 0:
			var a := i * 2 - 2
			ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _was_at
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _burst(at: Vector3, stars := false) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		var s := _star(BOW[i % 6].lerp(Color.WHITE, 0.3) if stars else Color(1, 1, 1, 0.85), 1.0 if stars else 2.6, &"star" if stars else &"puff")
		_set.add_child(s)
		s.global_position = at
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", at + mount.global_basis * Vector3(cos(a) * 2.4, sin(a) * 2.4, 3.0), 0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.25)
		tw.tween_callback(s.queue_free)


func rest() -> void:
	mode = NONE
	set_process(false)
	_trail_on = false
	if _trail != null:
		(_trail.mesh as ArrayMesh).clear_surfaces()
	for p: Variant in [_wind, _whine]:
		if is_instance_valid(p):
			(p as Node).queue_free()


## All of it away, and your own body as it was.
func strike() -> void:
	rest()
	hold_you(false)
	if is_instance_valid(music):
		var m := music
		m.create_tween().tween_property(m, "volume_db", -50.0, 1.5)
		m.create_tween().tween_callback(m.queue_free).set_delay(1.6)
	music = null
	if _set != null:
		_set.queue_free()
	_set = null
	fall = null
	mount = null
	rig = null
	aim = null
	dash = null
	faller = null
	wings = null
	ring = null
	bolts.clear()
	_held.clear()
	_air = null
	_cone = null
	_hoop = null
	_light = null
	_halo = null
	_trail = null
	_glitter = null
	_clouds.clear()
	_feathers.clear()
	_wing_mats.clear()
	_boomed = false
