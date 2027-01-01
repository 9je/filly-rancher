extends Node3D
## WANT IT, NEED IT (docs/SHOW_MOMENTS.md; the show's "Lesson Zero"). What you do about it; the day round it is
## want_it.gd. One shot of a film with no end of its own (cinematic.gd `until`), your body moved from here.
##
## Twilight's old doll is on your back, and everypony who has seen her WANTS her. They come one after another, and they
## leap. Whoever misses you ends up in the fight, and the fight is a cloud of dust that rolls after you: the bigger it is
## the more it takes along, carts, barrels, a market stall, till it is as high as a house.
##   you      run, jump; E holds her up, and whoever is near leaps there and then.
##   the ring where Twilight's magic comes down. Lead the cloud through it. The first spell is the wrong one, and so is the second: it hops.
## Nothing can be lost. Whom it rolls over runs on top of it a while, and is thrown off ahead. If you do nothing at all,
## the ring comes to it.

const Steps := preload("res://systems/steps.gd")
const GameProps := preload("res://world/game_props.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const SmashScript := preload("res://world/smash.gd")
const OpenGround := preload("res://world/open_ground.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SND := "res://assets/audio/scenes/"
## id -> its file.
const SOUNDS := {"run": "zero/run.ogg", "spell": "zero/spell.wav", "zap": "zero/zap.wav", "wrong": "zero/wrong.wav", "brawl": "zero/brawl.ogg", "want": "zero/want.wav",
	"pop": "pinkies/pop.wav", "thump": "pinkies/thump.wav", "crash": "pinkies/crash.wav", "bonk": "pinkies/bonk.wav", "boing": "pinkies/boing.wav",
	"heads": "zero/heads.wav", "whee": "pinkies/whee.wav", "tick": "zero/tick.ogg", "dizzy": "zero/dizzy.wav"}

enum { NONE, RUN }
enum { WAIT, CHASE, CROUCH, LEAP, DOWN, IN }

## The field behind Sunny Acres.
const FIELD := Rect2(-113.4, -23.0, 17.0, 25.5)
const MID := Vector2(-105.5, -10.0)
## Round the corner of the house: that is where they come from.
const GATE: Array[Vector2] = [Vector2(-94.5, -21.5), Vector2(-97.5, -20.0), Vector2(-94.0, -18.6)]
## Where Twilight stands, and her ring.
const STANDS: Array[Vector2] = [Vector2(-108.5, -25.6), Vector2(-114.8, 3.6), Vector2(-98.0, -24.6)]
const RINGS: Array[Vector2] = [Vector2(-106.5, -17.0), Vector2(-108.5, -3.6), Vector2(-102.4, -14.4)]
const RING_R := 2.8
## What stands about in the field, for it to take along: prop, where, how it is turned, how big it is.
const THINGS: Array = [[&"apple_cart", Vector2(-110.6, -4.2), 0.5, 1.0], [&"barrel", Vector2(-101.6, -13.6), 0.0, 1.0], [&"barrel", Vector2(-100.6, -12.6), 1.0, 1.0],
	[&"crate", Vector2(-103.0, -1.2), 0.4, 1.3], [&"pk_stall", Vector2(-112.8, -15.0), 1.1, 0.9], [&"sw_fence", Vector2(-100.0, -5.4), 1.4, 1.0],
	[&"sw_fence", Vector2(-108.6, 0.4), 0.1, 1.0], [&"picnic_blanket", Vector2(-107.2, -10.4), 0.3, 1.0], [&"pie", Vector2(-107.6, -10.2), 0.0, 1.0]]

const SPEED := 7.9
const HOP := 5.4
const G := 15.0
const THEIRS := 6.5
const NEAR := 3.7
const REACH := 1.05
const EVERY := 1.55
## Seconds: her first ring, the next one after the first spell, when it comes to the cloud by itself, and the end of it.
const FIRST_RING := 18.0
const NEXT_RING := 12.0
const NEED := 3
const COMES := 13.0
const LAST := 125.0
const SMALL := 1.25
const BIG := 3.4
const LUMPS := 40
## (systems/watch/pony_bodies.gd)
const NO_FLOOR := &"no_floor"

var ranch: Node3D
var player: CharacterBody3D
var ground := Callable()
var mode := NONE
var over := false
var waits := false
## Who is in it (want_it.gd says before it begins), and the three who began it.
var cast: Array[StringName] = []
var small: Array[StringName] = []
var caster: StageActor
## The three, if they stand there already.
var kids: Array[StageActor] = []
## For the probe and the tests.
var held := 0
var rolled := 0
var misses := 0
var showed := 0
var spells := 0
var us := 0
var took := 0.0

var fans: Array[Fan] = []
var rig: Node3D
var aim: Node3D
var doll: Node3D
var smash: SmashScript
var _set: Node3D
var _things: Array[Dictionary] = []
var _ball: Node3D
var _lumps: Array[MultiMesh] = []
var _dirs: PackedVector3Array
var _hearts: Array[Sprite3D] = []
var _next_heart := 0
var _heart_t := 0.0
var _over_you: Sprite3D
var _under: Decal
var _ring: Decal
## Where it is coming down.
var _shade: Decal
var _ring_star: Sprite3D
var _beam: MeshInstance3D
var _music: AudioStreamPlayer
var _roar: AudioStreamPlayer3D
var _kept := {}
var _asked := false
var _voices := 0

var _t := 0.0
var _p := Vector2.ZERO
var _v := Vector2.ZERO
var _up := 0.0
var _vup := 0.0
var _face := Vector2(0, 1)
var _tug := 0.0
var _safe := 0.0
var _on_top := -1.0
var _show := 0.0
var b := Vector2.ZERO
var bv := Vector2.ZERO
var r := SMALL
var r_to := SMALL
var _rot := Basis.IDENTITY
var _spin := 0.0
var _still := 0.0
## How high it is, once it hops, and how far into the hop.
var lift := 0.0
var _hop := 0.0
var _ring_p := Vector2.ZERO
var _ring_t := -1.0
var _ring_in := FIRST_RING
var _cam := Vector3.ZERO
var _was := Transform3D.IDENTITY
var _held := false
var _told := ""


class Fan:
	var a: StageActor
	var id := &""
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var h := 0.0
	var vh := 0.0
	var is_ := WAIT
	var t := 0.0
	var tries := 0
	var dir := Vector3.UP
	var turn := Basis.IDENTITY
	var little := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "WantPlay"
	ranch = ranch_
	player = player_
	ground = ground_
	set_process(false)


func g(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, (float(ground.call(p.x, p.y)) if ground.is_valid() else 0.0) + up, p.y)


# --- standing it up, a thing a call, till it says true ---------------------------------------------------------

func ready_up() -> bool:
	waits = false
	if _set == null:
		_set = Node3D.new()
		_set.name = "WantSet"
		add_child(_set)
		rig = Node3D.new()
		aim = Node3D.new()
		_set.add_child(rig)
		_set.add_child(aim)
	if not _hear():
		waits = true
		return false
	if smash == null:
		smash = SmashScript.new()
		_set.add_child(smash)
		smash.setup(func(x: float, z: float) -> float: return g(Vector2(x, z)).y)
		return false
	for k: Array in [[&"plank", &"imp_bit_plank", Color(0.85, 0.62, 0.38), 40], [&"fruit", &"heap_apple", Color(0.95, 0.35, 0.3), 40], [&"paper", &"confetti", Color(1.0, 0.55, 0.78), 48]]:
		if not smash.has_meta(k[0]):
			smash.set_meta(k[0], true)
			smash.kind(k[0], k[1], k[2], k[3])
			return false
	if _things.size() < THINGS.size():
		var row: Array = THINGS[_things.size()]
		var n := GameProps.make(row[0])
		_set.add_child(n)
		n.global_position = g(row[1])
		n.rotation.y = row[2]
		n.scale = Vector3.ONE * float(row[3])
		_things.append({"n": n, "p": row[1], "id": row[0], "in": false, "dir": Vector3.UP, "turn": Basis.IDENTITY})
		return false
	if _ball == null:
		_make_ball()
		return false
	if _hearts.is_empty():
		_make_signs()
		return false
	if doll == null:
		doll = GameProps.make(&"odd_smarty")
		_set.add_child(doll)
		doll.visible = false
		return false
	return true


## The ponies, once the film is on: one a call. true: all of them are there.
func ready_cast() -> bool:
	var all: Array[StringName] = small + cast
	if fans.size() < all.size():
		var id := all[fans.size()]
		if not StageActor.may_stand(id):
			waits = true
			return false
		var f := Fan.new()
		f.id = id
		f.little = fans.size() < small.size()
		if f.little and fans.size() < kids.size():
			f.a = kids[fans.size()]
		else:
			f.a = StageActor.spawn(_set, id, g(GATE[0]))
			f.a.only_one()
			f.a.visible = false
		f.dir = _dirs[(fans.size() * 7 + 3) % LUMPS]
		f.turn = Basis(Vector3(sin(fans.size() * 2.3), cos(fans.size() * 1.7), sin(fans.size() * 0.9 + 1.0)).normalized(), fans.size() * 1.9)
		fans.append(f)
		return false
	return true


## All it is made of, read on another thread first.
static func props() -> Array[String]:
	var out: Array[String] = ["imp_bit_plank", "heap_apple", "confetti", "odd_smarty", "wild_bush", "lz_ball", "lz_nest", "lz_frazzle"]
	for row: Array in THINGS:
		if not out.has(String(row[0])):
			out.append(String(row[0]))
	return out


func _hear() -> bool:
	if not _asked:
		_asked = true
		for id: String in SOUNDS:
			ReaderScript.ask(SND + SOUNDS[id])
		for id in props():
			ReaderScript.ask(GameProps.DIR + id + ".glb")
		return false
	for id in props():
		var path := GameProps.DIR + id + ".glb"
		if _kept.has(path):
			continue
		match ReaderScript.status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[path] = ReaderScript.take(path)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_:
				_kept[path] = null
	for id: String in SOUNDS:
		if _kept.has(id):
			continue
		match ReaderScript.status(SND + SOUNDS[id]):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[id] = ReaderScript.take(SND + SOUNDS[id])
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_:
				_kept[id] = null
	return true


static var _dust_mats: Array[ShaderMaterial] = []

## The fight, as the show draws one: a ball of dust, all lumps.
static func dust_look(i := 0) -> ShaderMaterial:
	if _dust_mats.is_empty():
		for c in ["cdb88f", "b69d74"]:
			var src := StandardMaterial3D.new()
			src.resource_name = "m_brawl_" + c
			src.albedo_color = Color(c)
			_dust_mats.append(ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"]))
	return _dust_mats[i]


func _make_ball() -> void:
	_ball = Node3D.new()
	_set.add_child(_ball)
	_ball.visible = false
	_dirs.clear()
	for i in LUMPS:
		var y := 1.0 - 2.0 * (i + 0.5) / LUMPS
		var a := i * 2.39996
		_dirs.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 14
	s.rings = 8
	_lumps.clear()
	for k in 2:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = s
		m.instance_count = LUMPS / 2 + (1 if k == 0 else 0)
		_lumps.append(m)
		var n := MultiMeshInstance3D.new()
		n.multimesh = m
		n.material_override = dust_look(k)
		n.custom_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0)
		_ball.add_child(n)


func _make_signs() -> void:
	for i in 14:
		var h := Sprite3D.new()
		h.texture = GroundCue.picture(&"heart")
		h.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		h.shaded = false
		h.pixel_size = 0.0062
		h.modulate = Color(1.0, 0.36, 0.62)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.visible = false
		_set.add_child(h)
		_hearts.append(h)
	_over_you = _hearts[0].duplicate() as Sprite3D
	_over_you.no_depth_test = true
	_over_you.render_priority = 4
	_set.add_child(_over_you)
	_under = GroundCue.make(Color(1.0, 0.6, 0.8), 1.25, 1.6)
	_shade = GroundCue.make(Color(0.25, 0.2, 0.12), 1.0, 0.0)
	_ring = GroundCue.make(Color(0.95, 0.45, 1.0), RING_R, 2.4)
	for d in [_under, _ring, _shade]:
		_set.add_child(d)
		d.visible = false
	_ring_star = Sprite3D.new()
	_ring_star.texture = GroundCue.picture(&"star")
	_ring_star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ring_star.shaded = false
	_ring_star.no_depth_test = true
	_ring_star.pixel_size = 0.018
	_ring_star.modulate = Color(1.0, 0.62, 1.0)
	_ring_star.visible = false
	_set.add_child(_ring_star)
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.12
	c.height = 1.0
	c.radial_segments = 10
	_beam.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.62, 0.95)
	_beam.material_override = m
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_set.add_child(_beam)


## It is fair weather for this: the pegasi see to it. (Not over a sky YOU made in Cloudsdale.)
static func fair(ranch_: Node, day: int) -> void:
	var w: Object = ranch_.get("_world")
	if w != null and int(w.get("_ordered_cycle")) != day:
		w.call("order", [day, 0, false])


func strike() -> void:
	quit_part()
	if is_instance_valid(doll) and doll.get_parent() != _set:
		doll.queue_free()
	if _set != null:
		_set.queue_free()
	_set = null
	doll = null
	smash = null
	_ball = null
	_ring = null
	_under = null
	_shade = null
	_over_you = null
	_ring_star = null
	_beam = null
	caster = null
	rig = null
	aim = null
	_hearts.clear()
	_lit = null
	_things.clear()
	fans.clear()
	kids = []
	_kept.clear()
	_asked = false


func quit_part() -> void:
	mode = NONE
	if is_instance_valid(player):
		player.remove_meta(NO_FLOOR)
	HornGlow.fade(caster)
	set_process(false)
	_hold(false)
	for n: Variant in [_music, _roar]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_music = null
	_roar = null
	for d: Variant in [_under, _shade, _ring, _ring_star, _over_you, _beam]:
		if is_instance_valid(d):
			(d as Node3D).visible = false


# --- hearts in their eyes ---------------------------------------------------------------------------------------

static var _heart_eye: ImageTexture

## A white eye with a pink heart in it, where her iris was.
static func heart_eye() -> ImageTexture:
	if _heart_eye == null:
		var n := 96
		var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := ((x + 0.5) / n - 0.554) / 0.33
				var v := (0.52 - (y + 0.5) / n) / 0.36
				var f := func(k: float) -> float:
					var hx := u * 1.2 * k
					var hy := v * 1.25 * k + 0.22
					return pow(hx * hx + hy * hy - 1.0, 3.0) - hx * hx * hy * hy * hy
				var c := Color(1, 1, 1).lerp(Color(0.80, 0.10, 0.36), 1.0 - smoothstep(-0.03, 0.03, f.call(1.0)))
				img.set_pixel(x, y, c.lerp(Color(1.0, 0.33, 0.60), 1.0 - smoothstep(-0.03, 0.03, f.call(1.22))))
		img.generate_mipmaps()
		_heart_eye = ImageTexture.create_from_image(img)
	return _heart_eye


## `on`: she wants it.
static func smitten(a: StageActor, on := true) -> void:
	if a == null or not is_instance_valid(a) or a.body == null or bool(a.get_meta(&"smitten", false)) == on:
		return
	a.set_meta(&"smitten", on)
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var key := StringName("own_eye_%d" % i)
			if on:
				var m := mi.get_active_material(i) as ShaderMaterial
				if m == null or m.shader != PonyFace.EYE_SHADER:
					continue
				mi.set_meta(key, mi.get_surface_override_material(i))
				var h := (preload("res://systems/same_paint.gd")).of(m)
				h.set_shader_parameter(&"eye_texture", heart_eye())
				h.set_shader_parameter(&"recolor", false)
				h.set_shader_parameter(&"gaze", Vector2.ZERO)
				h.set_shader_parameter(&"lid", 0.0)
				h.set_shader_parameter(&"rest_lid", 0.0)
				h.set_shader_parameter(&"lower_lid", 0.0)
				mi.set_surface_override_material(i, h)
			elif mi.has_meta(key):
				mi.set_surface_override_material(i, mi.get_meta(key))
				mi.remove_meta(key)


## Pinpricks: she has not slept.
static func wild(a: StageActor, times := 3.6) -> void:
	for side: String in ["L", "R"]:
		_pinprick(a, side)
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m != null and m.shader == PonyFace.EYE_SHADER:
				var is_: Variant = m.get_shader_parameter(&"iris_scale")
				var w := (preload("res://systems/same_paint.gd")).of(m)
				w.set_shader_parameter(&"iris_scale", (float(is_) if is_ != null else 1.0) * times)
				w.set_shader_parameter(&"lid", 0.0)
				w.set_shader_parameter(&"rest_lid", 0.0)
				mi.set_surface_override_material(i, w)


## Twilight's irises are meshes of their own, laid on the eye: a smaller one, on this one of her only.
static func _pinprick(a: StageActor, side: String, to := 0.56) -> void:
	var at := Vector3.ZERO
	var out := Vector3.ZERO
	for part: String in ["Base_Iris_", "Base_EyeHighlight1_", "Base_EyeHighlight2_"]:
		var mi := a.body.find_child(part + side, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			return
		var ar := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		if at == Vector3.ZERO:
			var mid := Vector3.ZERO
			for v in vs:
				mid += v / vs.size()
			for n: Vector3 in ar[Mesh.ARRAY_NORMAL]:
				out += n
			out = out.normalized()
			at = vs[0]
			for v in vs:
				if v.distance_squared_to(mid) < at.distance_squared_to(mid):
					at = v
		# (A smaller cap is a rounder one: a little further out, or its rim is inside the eye.)
		for i in vs.size():
			vs[i] = at + (vs[i] - at) * to + out * 0.012
		ar[Mesh.ARRAY_VERTEX] = vs
		var small_ := ArrayMesh.new()
		small_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, mi.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		small_.surface_set_material(0, mi.get_active_material(0))
		mi.mesh = small_


# --- you ----------------------------------------------------------------------------------------------------------

func _vis() -> Node3D:
	return player.get_node_or_null(^"Visuals") as Node3D


func _hold(on: bool) -> void:
	if _held == on:
		return
	_held = on
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = not on
	var v := _vis()
	if on:
		if v != null:
			_was = v.transform
	else:
		if v != null:
			v.transform = _was
		if is_instance_valid(doll) and _set != null and doll.get_parent() != _set:
			doll.reparent(_set, false)
			doll.visible = false


## She rides on your back, looking where you go.
func seat_doll() -> void:
	var on: Node3D = _vis() if _vis() != null else player
	if doll.get_parent() != on:
		doll.reparent(on, false)
	doll.visible = true
	doll.position = Vector3(0, 1.0, 0.16)
	doll.rotation = Vector3(0, PI, 0)
	doll.scale = Vector3.ONE * 1.25


func clip(id: StringName, blend := 0.12) -> void:
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(id) and an.current_animation != id:
		an.play(id, blend)


func you(at: Vector3, way: Vector2, up := 0.0, turn := Vector3.ZERO) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	var v := _vis()
	if v != null:
		v.position = Vector3(0, up, 0)
		v.rotation = Vector3(turn.x, atan2(-way.x, -way.y) + turn.y, turn.z)


static func _axis(a: StringName, c: StringName) -> float:
	return Input.get_axis(a, c) if InputMap.has_action(a) and InputMap.has_action(c) else 0.0


static func _hit_key(a: StringName) -> bool:
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func key(a: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)


var _told_t := 0.0

func _line(text: String) -> void:
	if _told != text:
		_told = text
		_told_t = 0.0
		Cinematic.shared(get_tree()).line(text)


func _kick(k: float) -> void:
	Cinematic.shared(get_tree()).kick(k)


func snd(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := _kept.get(id) as AudioStream
	if s == null or _voices > 12:
		return
	_voices += 1
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 14.0
	p.max_distance = 160.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.tree_exited.connect(func() -> void: _voices -= 1)
	p.play()


func hall(id: String, db := 0.0, loops := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _kept.get(id) as AudioStream
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.play if loops else p.queue_free)
	p.play()
	return p


## A heart goes up from there.
func heart(at: Vector3, size := 1.0) -> void:
	if _hearts.is_empty():
		return
	var h := _hearts[_next_heart]
	_next_heart = (_next_heart + 1) % _hearts.size()
	h.visible = true
	h.global_position = at
	h.scale = Vector3.ONE * size
	h.modulate.a = 1.0
	var tw := h.create_tween()
	tw.tween_property(h, "global_position", at + Vector3(randf_range(-0.5, 0.5), 1.6, 0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(h, "modulate:a", 0.0, 0.3).set_delay(0.6)
	tw.tween_callback(func() -> void: h.visible = false)


# --- in the film -----------------------------------------------------------------------------------------------------

var _lit: StageActor

## The light round what a horn holds up, and round the horn: in the color of whose magic it is.
func halo(who: StageActor) -> void:
	_lit = who
	HornGlow.keep(who, _set, [doll])


func halo_off() -> void:
	if is_instance_valid(_lit):
		HornGlow.stop(_lit)
	_lit = null


var _film_tw: Tween

## The fight as it begins, in one place, for a picture of it.
func brawl_here(at: Vector2) -> void:
	b = at
	bv = Vector2.ZERO
	r = 0.5
	_ball.visible = true
	hall("brawl", -4.0)
	for f in fans:
		if f.little:
			f.is_ = IN
			f.a.visible = true
			smitten(f.a)
			f.a.clip(&"struggle", 0.05)
	if _film_tw != null:
		_film_tw.kill()
	_film_tw = _ball.create_tween()
	_film_tw.tween_method(func(k: float) -> void:
		var d := get_process_delta_time()
		r = lerpf(0.5, SMALL, minf(1.0, k * 8.0))
		_spin += d
		_rot = (Basis(Vector3(0.3, 1, 0.2).normalized(), d * 5.0) * _rot).orthonormalized()
		if int(k * 4.0 * 3.0) != int((k * 4.0 - d) * 3.0):
			heart(g(b, r * 1.8), 1.2)
		draw_ball(), 0.0, 1.0, 4.0)


func ball_off() -> void:
	if _film_tw != null:
		_film_tw.kill()
	_ball.visible = false
	for f in fans:
		if f.little:
			f.a.visible = false


## Out of the dust, over, and on your back.
func toss_doll(secs: float) -> void:
	var on: Node3D = _vis() if _vis() != null else player
	var from := g(b, 1.6)
	var to := on.to_global(Vector3(0, 1.0, 0.16))
	doll.visible = false
	var tw := doll.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(func() -> void:
		doll.visible = true
		snd("whee" if _kept.has("whee") else "want", from, 0.0, 1.3))
	tw.tween_method(func(k: float) -> void:
		doll.global_position = from.lerp(to, k) + Vector3(0, 9.0 * k * (1.0 - k), 0)
		doll.rotation = Vector3(k * TAU * 1.5, 0, k * 3.0), 0.0, 1.0, 0.8)
	tw.tween_callback(func() -> void:
		seat_doll()
		snd("boing", to, 0.0, 1.2)
		heart(to + Vector3(0, 1.2, 0), 1.6))


## All of them, round the corner of the house and by the lens.
func town_comes(secs: float) -> void:
	if _film_tw != null:
		_film_tw.kill()
	var n := 0
	for f in fans:
		if f.little:
			continue
		var from := Vector2(-92.0, -23.5) + Vector2(1.7 * (n % 3) + 1.5 * (n / 3), 1.2 * (n % 3) - 0.9 * (n / 3))
		var to := from + Vector2(-10.5, 4.6)
		n += 1
		f.a.visible = true
		smitten(f.a)
		f.a.global_position = g(from)
		f.a.face(g(to))
		f.a.express(&"grin", 0.0)
		f.a.clip(&"gallop")
		f.a.glide([g(to)], secs)
	hall("brawl", -8.0)


## Where it stopped: all of them, one on another.
func heap_up(at: Vector2) -> void:
	_ball.visible = false
	halo_off()
	for th in _things:
		(th.n as Node3D).visible = not th["in"]
	var c := g(at)
	for i in fans.size():
		var f := fans[i]
		var ring_ := 0 if i < 7 else (1 if i < 12 else 2)
		var k := i if ring_ == 0 else (i - 7 if ring_ == 1 else i - 12)
		var n: int = [7, 5, 3][ring_]
		var a := TAU * k / n + 0.4 * ring_
		f.is_ = DOWN
		f.a.stop()
		f.a.visible = true
		smitten(f.a, false)
		f.a.clip(&"lie", 0.0)
		f.a.express([&"dazed", &"dazed_goofy", &"dazed"][i % 3], 0.0)
		var out: float = [1.75, 0.95, 0.3][ring_]
		f.a.global_transform = Transform3D(Basis(Vector3.UP, a + PI * 0.5 + 0.5 * sin(i * 2.0)) * Basis(Vector3.FORWARD, 0.22 * sin(i * 1.7)), c + Vector3(cos(a) * out, 0.72 * ring_, sin(a) * out))
	if smash != null:
		smash.dust(c + Vector3(0, 0.3, 0), 1.6)


func doll_down(at: Vector3) -> void:
	if doll.get_parent() != _set:
		doll.reparent(_set, false)
	doll.visible = true
	doll.scale = Vector3.ONE * 1.4
	doll.global_position = at
	doll.rotation = Vector3(0, 0.15, 0)


## `wide` of them to a row, the next row behind, in the gaps; all of them to `way`. The first row, left to right.
func in_rows(at: Vector3, way: Vector3, wide: int, gap: float) -> Array:
	var side := way.cross(Vector3.UP).normalized()
	var out := []
	for i in fans.size():
		var f := fans[i]
		var row := i / wide
		var in_row := mini(wide, fans.size() - row * wide)
		var p := at + side * ((i % wide) - (in_row - 1) * 0.5) * gap - way * (1.75 * row) + side * (0.25 if row % 2 else 0.0)
		f.a.stop()
		f.a.visible = true
		f.a.rotation = Vector3.ZERO
		f.a.global_position = g(Vector2(p.x, p.z))
		f.a.face(f.a.global_position + way)
		f.a.clip(&"idle", 0.0)
		if row == 0:
			out.append(f.a)
	return out


## Its eyes. For a second and a bit.
func sun_hearts(sun: Vector3, on: bool) -> void:
	for k in 2:
		var h := _hearts[k]
		h.visible = on
		h.scale = Vector3.ONE * 0.42
		h.modulate.a = 1.0
		h.global_position = sun + Vector3(0.24, 0.14, 0.22 * (1 if k else -1))


# --- the chase ------------------------------------------------------------------------------------------------------

func start() -> void:
	over = false
	mode = RUN
	_t = 0.0
	held = 0
	rolled = 0
	misses = 0
	showed = 0
	spells = 0
	_told = ""
	_back = 0
	_ending = -1.0
	if is_instance_valid(caster):
		caster.visible = true
		caster.stop()
		caster.global_position = g(STANDS[0])
		caster.face(g(MID))
		caster.express(&"grin", 0.0)
		caster.clip(&"idle")
	player.visible = true
	_hold(true)
	seat_doll()
	_p = Vector2(-106.5, -6.0)
	_v = Vector2.ZERO
	_face = Vector2(0, 1)
	_up = 0.0
	_vup = 0.0
	_tug = 0.0
	_safe = 1.0
	_on_top = -1.0
	b = Vector2(-106.5, -13.5)
	bv = Vector2.ZERO
	r = SMALL
	r_to = SMALL
	lift = 0.0
	_hop = 0.0
	_still = 0.9
	_ring_t = -1.0
	_ring_in = FIRST_RING
	var n := 0
	for f in fans:
		f.a.visible = true
		smitten(f.a)
		f.tries = 0
		f.h = 0.0
		f.vh = 0.0
		if f.little:
			_into(f)
		else:
			f.is_ = WAIT
			f.p = GATE[n % GATE.size()]
			f.t = 1.2 + EVERY * n
			f.a.visible = false
			n += 1
	for th in _things:
		(th.n as Node3D).visible = true
	_ball.visible = true
	_under.visible = true
	_cam = Vector3.ZERO
	if _film_tw != null:
		_film_tw.kill()
	halo_off()
	_music = hall("run", -7.0, true)
	_roar = AudioStreamPlayer3D.new()
	_roar.stream = _kept.get("brawl") as AudioStream
	_roar.unit_size = 10.0
	_roar.volume_db = -5.0
	_roar.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_roar)
	_roar.finished.connect(_roar.play)
	_roar.play()
	set_process(true)
	_tick(0.0)


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	if mode == RUN:
		_tick(minf(delta, 0.05))
	us = Time.get_ticks_usec() - c


func _tick(delta: float) -> void:
	_t += delta
	if _ending >= 0.0:
		_ending += delta
		bv = Vector2.ZERO
		r = lerpf(r, r_to, 1.0 - exp(-9.0 * delta))
		_spin += delta * 3.0
		draw_ball()
		_look(delta)
		if _ending > 0.8:
			if smash != null:
				for i in 3:
					smash.dust(g(b + Vector2(i - 1, 0) * 2.0, r * 0.6), 2.2)
			_done()
		return
	# (What she said about it is read by now.)
	_told_t += delta
	if _told_t > 3.4 and _ring_t < 0.0 and _t > 9.5:
		_line("")
	_you_run(delta)
	for f in fans:
		_fan(f, delta)
	_roll(delta)
	_magic(delta)
	draw_ball()
	_over_you.visible = true
	_over_you.global_position = g(_p, _up + 2.75 + 0.08 * sin(_t * 6.0))
	_over_you.scale = Vector3.ONE * (0.62 + 0.10 * absf(sin(_t * 6.0)))
	_look(delta)
	if _t > LAST and not over:
		_done()


func _done() -> void:
	took = _t
	over = true
	_line("")
	set_process(false)


func _bounds(p: Vector2, wide := 0.0) -> Vector2:
	p = p.clamp(FIELD.position + Vector2.ONE * wide, FIELD.end - Vector2.ONE * wide)
	return p


func _you_run(delta: float) -> void:
	_safe = maxf(0.0, _safe - delta)
	_show = maxf(0.0, _show - delta)
	if _on_top >= 0.0:
		_ride(delta)
		return
	var want := Vector2(_axis(&"move_left", &"move_right"), -_axis(&"move_back", &"move_forward")).limit_length(1.0)
	_tug = maxf(0.0, _tug - delta)
	if _tug > 0.0:
		want = Vector2.ZERO
	_v = _v.lerp(want * SPEED, 1.0 - exp(-delta * (7.0 if want != Vector2.ZERO else 9.0)))
	_p = _bounds(_p + _v * delta)
	if _hit_key(&"jump") and _up <= 0.0 and _tug <= 0.0:
		_vup = HOP
		snd("boing", g(_p, 1.0), -8.0, 1.25)
	if _vup != 0.0 or _up > 0.0:
		_vup -= G * delta
		_up += _vup * delta
		if _up <= 0.0:
			_up = 0.0
			_vup = 0.0
	if (_hit_key(&"interact") or _hit_key(&"beam")) and _show <= 0.0:
		show_her()
	if _v.length() > 0.8:
		var d := _v.normalized()
		_face = _face.slerp(d, 1.0 - exp(-14.0 * delta)) if _face.dot(d) > -0.98 else d
	clip(&"struggle" if _tug > 0.2 else (&"jump" if _up > 0.05 else Steps.of(self).pick(_v.length(), delta, Steps.RUNS)))
	you(g(_p), _face, _up, Vector3(0, 0, 0.12 * sin(_t * 30.0) if _tug > 0.0 else 0.0))
	_under.global_position = g(_p)


## You hold her up. Whoever is near has no patience.
func show_her() -> void:
	_show = 1.6
	showed += 1
	snd("want", g(_p, 1.2), 0.0, randf_range(0.95, 1.1))
	for i in 3:
		heart(g(_p + Vector2(i - 1, 0) * 0.6, 2.2), 1.0)
	for f in fans:
		if f.is_ == CHASE and f.p.distance_to(_p) < 9.0:
			_crouch(f)


func _crouch(f: Fan) -> void:
	f.is_ = CROUCH
	f.t = 0.42
	f.a.clip(&"cower", 0.08)
	heart(g(f.p, 2.0), 0.8)


func _fan(f: Fan, delta: float) -> void:
	f.t -= delta
	match f.is_:
		WAIT:
			if f.t <= 0.0:
				f.is_ = CHASE
				f.t = 0.9
				f.a.visible = true
				f.a.clip(&"gallop")
				snd("want", g(f.p, 1.2), -3.0, randf_range(0.8, 1.35))
		CHASE:
			var to := _p + _v * 0.25 - f.p
			# Twice is enough: she must be in THERE.
			if f.tries >= 2 or _t > LAST - 30.0:
				to = b - f.p
			var d := to.normalized()
			# (Not all in one place.)
			for o in fans:
				if o != f and o.is_ == CHASE and o.p.distance_squared_to(f.p) < 2.6:
					d += (f.p - o.p).normalized() * 0.55
			f.v = f.v.lerp(d.limit_length(1.0) * THEIRS, 1.0 - exp(-3.4 * delta))
			f.p += f.v * delta
			_turn(f, f.v, delta)
			if f.t <= 0.0 and f.tries < 2 and f.p.distance_to(_p) < NEAR and _tug <= 0.0 and _on_top < 0.0:
				_crouch(f)
		CROUCH:
			f.v = f.v.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
			f.p += f.v * delta
			_turn(f, _p - f.p, delta)
			if f.t <= 0.0:
				var d := _p + _v * 0.22 - f.p
				f.is_ = LEAP
				f.v = d.normalized() * clampf(d.length() / 0.46, 7.0, 11.5)
				f.vh = 3.5
				f.h = 0.05
				f.t = 0.75
				f.tries += 1
				f.a.clip(&"jump", 0.06)
		LEAP:
			f.vh -= G * delta
			f.h = maxf(0.0, f.h + f.vh * delta)
			f.p += f.v * delta
			_turn(f, f.v, delta)
			if _safe <= 0.0 and _on_top < 0.0 and f.p.distance_to(_p) < REACH and absf(f.h - _up) < 1.0:
				_grab(f)
			elif f.h <= 0.0 and f.vh < 0.0:
				misses += 1
				_drop(f, f.v * 0.5)
		DOWN:
			f.v = f.v.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
			f.p += f.v * delta
			if f.t <= 0.0:
				f.is_ = CHASE
				f.t = 0.7
				f.a.clip(&"gallop")
		IN:
			return
	f.p = _bounds(f.p, -3.0)
	f.a.global_position = g(f.p, f.h)
	if f.is_ != WAIT and f.p.distance_to(b) < r * 0.8 + 0.5 and f.h < r * 2.0:
		_into(f)


func _turn(f: Fan, way: Vector2, delta: float) -> void:
	if way.length() > 0.2:
		f.a.rotation.y = lerp_angle(f.a.rotation.y, atan2(-way.x, -way.y), 1.0 - exp(-11.0 * delta))


func _drop(f: Fan, v: Vector2) -> void:
	f.is_ = DOWN
	f.v = v
	f.h = 0.0
	f.vh = 0.0
	f.t = 1.15
	f.a.clip(&"lie", 0.06)
	snd("thump", g(f.p, 0.4), -3.0, randf_range(1.0, 1.2))
	if smash != null:
		smash.dust(g(f.p, 0.2), 0.45)


## She has the doll by a leg, and you have her by the rest.
func _grab(f: Fan) -> void:
	held += 1
	_tug = 0.6
	_safe = 1.7
	_v = f.v * 0.3
	_kick(0.05)
	snd("bonk", g(_p, 1.0), 0.0, 1.1)
	_drop(f, (f.p - _p).normalized() * 5.0)


## One more in it. The dust takes her, all but what sticks out.
func _into(f: Fan) -> void:
	f.is_ = IN
	f.a.visible = true
	f.a.clip(&"struggle", 0.05)
	r_to = minf(BIG, r_to + (0.0 if f.little else 0.14))
	if not f.little:
		snd("bonk", g(b, r), -1.0, randf_range(0.85, 1.2))
		_kick(0.025)
		heart(g(b, r * 2.0 + 0.4), 1.1)


## Under it, and up the other side: a few steps on top, and off.
func _ride(delta: float) -> void:
	_on_top += delta
	player.set_meta(NO_FLOOR, true)
	var k := clampf(_on_top / 0.3, 0.0, 1.0)
	_p = _bounds(_p.lerp(b, 1.0 - exp(-12.0 * delta)))
	_up = lerpf(_up, r * 2.0 - 0.15 + 0.1 * sin(_t * 22.0), k)
	var way := -bv if bv.length() > 0.3 else _face
	_face = way.normalized()
	clip(&"gallop")
	you(g(_p), _face, _up, Vector3(0, 0, 0.16 * sin(_t * 12.0)))
	_under.global_position = g(_p)
	if _on_top > 1.25:
		_on_top = -1.0
		player.remove_meta(NO_FLOOR)
		var out := (MID - b).normalized() if b.distance_to(MID) > 4.0 else (bv.normalized() if bv.length() > 0.5 else Vector2(0, 1))
		_v = out * 10.0
		_p = _bounds(b + out * (r * 0.5))
		_vup = 3.0
		_safe = 2.6
		_still = 1.3
		snd("boing", g(_p, 2.0), 0.0, 0.9)


func _roll(delta: float) -> void:
	r = lerpf(r, r_to, 1.0 - exp(-3.0 * delta))
	_still = maxf(0.0, _still - delta)
	var to := _p - b
	var fast := 5.2 + 0.5 * (r - SMALL)
	if _still > 0.0:
		bv = bv.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
	else:
		# It has weight: it goes on the way it was going, and comes round late.
		bv = bv.lerp(to.normalized() * fast, 1.0 - exp(-delta * lerpf(1.9, 1.05, clampf((r - SMALL) / (BIG - SMALL), 0.0, 1.0))))
	b += bv * delta
	var in_ := _bounds(b, r * 0.45)
	if in_ != b:
		if absf(in_.x - b.x) > 0.001:
			bv.x *= -0.5
		if absf(in_.y - b.y) > 0.001:
			bv.y *= -0.5
		b = in_
	if spells == 2 and _still <= 0.0 or lift > 0.0:
		_hop += delta / 1.15
		if _hop >= 1.0:
			_hop = 0.0
			lift = 0.0
			_kick(0.09)
			snd("thump", g(b, 0.5), 2.0, 0.7)
			if smash != null:
				smash.dust(g(b, 0.3), 1.1)
		else:
			lift = 4.0 * 2.7 * _hop * (1.0 - _hop)
	_shade.visible = lift > 0.0
	if _shade.visible:
		_shade.global_position = g(b)
		GroundCue.set_radius(_shade, r * 0.95)
	var v3 := Vector3(bv.x, 0, bv.y)
	if v3.length() > 0.2:
		_rot = (Basis(Vector3.UP.cross(v3).normalized(), v3.length() * delta / maxf(r, 0.5)) * _rot).orthonormalized()
	_spin += delta
	if is_instance_valid(_roar):
		_roar.global_position = g(b, r)
		_roar.pitch_scale = lerpf(1.15, 0.8, clampf((r - SMALL) / (BIG - SMALL), 0.0, 1.0))
	for th in _things:
		if not th["in"] and (th.p as Vector2).distance_to(b) < r * 0.75 + 0.5:
			_eat(th)
	_heart_t -= delta
	if _heart_t <= 0.0:
		_heart_t = 0.34
		heart(g(b + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * r * 0.6, r * 1.7), randf_range(0.8, 1.4))
		if smash != null and bv.length() > 2.0:
			smash.dust(g(b - bv.normalized() * r * 0.5, 0.3), 0.35 + 0.16 * r)
	if _on_top < 0.0 and _safe <= 0.0 and _p.distance_to(b) < r * 0.66 + 0.45 and _up < r * 1.2 and lift < 1.0:
		rolled += 1
		_on_top = 0.0
		_tug = 0.0
		_vup = 0.0
		_kick(0.10)
		snd("crash", g(b, r), -4.0, 1.2)


func _eat(th: Dictionary) -> void:
	th["in"] = true
	var n: Node3D = th.n
	th.dir = _rot.inverse() * (Vector3((th.p as Vector2).x - b.x, 0.3, (th.p as Vector2).y - b.y).normalized())
	th.turn = _rot.inverse() * n.global_basis.orthonormalized()
	r_to = minf(BIG, r_to + 0.09)
	_kick(0.06)
	snd("crash", g(b, r), -3.0, randf_range(0.95, 1.2))
	if smash != null:
		smash.burst(&"fruit" if th.id in [&"apple_cart", &"pie"] else &"plank", g(th.p, 0.8), 9, Vector3(bv.x * 0.5, 4.0, bv.y * 0.5), 3.5, 0.9)


func draw_ball() -> void:
	if _ball == null:
		return
	var c := g(b, lift + r * 0.92 + 0.10 * r * absf(sin(_spin * 5.0)))
	_ball.global_position = c
	for i in LUMPS:
		var d := _rot * _dirs[i]
		var puff := 0.40 + 0.09 * sin(_spin * 7.0 + i * 1.9)
		_lumps[i % 2].set_instance_transform(i / 2, Transform3D(Basis.from_scale(Vector3.ONE * r * puff * (1.0 if i % 2 else 0.88)), d * r * (0.68 + 0.06 * sin(_spin * 5.0 + i * 2.7))))
	_lumps[0].set_instance_transform(LUMPS / 2, Transform3D(Basis.from_scale(Vector3.ONE * r * 0.80), Vector3.ZERO))
	for f in fans:
		if f.is_ != IN or not is_instance_valid(f.a):
			continue
		var d := _rot * f.dir
		# (A pony is two meters long: what is over the dust is half of her.)
		f.a.global_transform = Transform3D(_rot * f.turn, c + d * (r * 1.06) - (_rot * f.turn) * Vector3(0, 0.85, 0))
	for th in _things:
		if th["in"] and is_instance_valid(th.n):
			var n: Node3D = th.n
			var s := n.scale
			n.global_transform = Transform3D((_rot * (th.turn as Basis)).scaled_local(s), c + _rot * (th.dir as Vector3) * r * 0.95)


# --- Twilight ----------------------------------------------------------------------------------------------------------

func _magic(delta: float) -> void:
	if _ring_t < 0.0:
		_ring_in -= delta
		if _ring_in <= 0.0 and _on_top < 0.0:
			_ring_t = 0.0
			_ring_p = RINGS[mini(spells, 2)]
			_ring.visible = true
			_ring_star.visible = true
			var c := HornGlow.color_of(caster) if is_instance_valid(caster) else Color(0.95, 0.45, 1.0)
			_ring_star.modulate = c.lightened(0.25)
			(_beam.material_override as StandardMaterial3D).albedo_color = c.lightened(0.3)
			_line("Lead it through her ring!")
			snd("spell", g(_ring_p, 1.0), 0.0, 1.0 + 0.1 * spells)
			if is_instance_valid(caster):
				caster.clip(&"rear", 0.1)
		elif _t > 4.0 and _t < 9.0:
			_line("%s  hold her up" % key(&"interact"))
		elif _t >= 9.0 and _t < 9.5:
			_line("")
		return
	_ring_t += delta
	if _ring_t > COMES:
		_ring_p = _ring_p.move_toward(b, delta * 2.6)
	GroundCue.set_radius(_ring, RING_R * (1.0 + 0.07 * sin(_t * 7.0)))
	_ring.global_position = g(_ring_p)
	_ring_star.global_position = g(_ring_p, 1.1 + 0.2 * sin(_t * 3.0))
	_ring_star.rotation.z = _t
	if is_instance_valid(caster):
		caster.face(g(b))
		HornGlow.keep(caster, _set)
	if _on_top < 0.0 and b.distance_to(_ring_p) < 1.9 and lift < 1.6:
		_zap()


## [her take, what is on the screen]: the spell has been, and it did not help.
const ZAPPED := [["bigger", "...It got BIGGER."], ["hop", "Why does it HOP?"]]

func _zap() -> void:
	spells += 1
	_ring.visible = false
	_ring_star.visible = false
	_ring_t = -1.0
	_ring_in = NEXT_RING
	_line("")
	_still = 1.3
	bv *= 0.2
	_kick(0.16)
	beam()
	if spells >= NEED:
		# That one. It swells, and it is gone.
		snd("zap", g(b, r), 3.0, 1.1)
		_ending = 0.0
		r_to = r * 1.35
		for i in 10:
			heart(g(b + Vector2(cos(i * 0.63), sin(i * 0.63)) * r, r * 1.4), 2.0)
		return
	# Not that one.
	snd("wrong", g(b, r), 3.0)
	for i in 6:
		heart(g(b + Vector2(cos(i * 1.05), sin(i * 1.05)) * r, r), 1.6)
	if smash != null:
		smash.burst(&"paper", g(b, r), 24, Vector3(0, 6, 0), 6.0, 1.0)
	if spells == 1:
		r_to = maxf(r_to + 1.0, 3.3)
	# Whoever was still on her way has no way now.
	for f in fans:
		if f.is_ == WAIT:
			f.t = minf(f.t, 0.4 + randf() * 2.0)
		if spells == 1 and f.is_ == IN and not f.little and _back < 4:
			# (But some of them fall out of it, and begin again.)
			_back += 1
			f.is_ = DOWN
			f.t = 1.3 + 0.8 * _back
			f.tries = 0
			f.p = b + Vector2(cos(_back * 1.7), sin(_back * 1.7)) * (r_to + 1.6)
			f.v = (f.p - b).normalized() * 6.0
			f.a.rotation = Vector3.ZERO
			f.a.clip(&"lie", 0.05)
	if is_instance_valid(caster):
		var row: Array = ZAPPED[mini(spells, 2) - 1]
		_told = row[1]
		caster.speak("%s/zero_%s" % [caster.id, row[0]], row[1], Cinematic.shared(get_tree()))
		caster.express(&"gasp", 0.05)
		_walk_to(STANDS[mini(spells, 2)])


var _back := 0
var _ending := -1.0

## Round the field, not through it.
func _walk_to(to: Vector2) -> void:
	caster.clip(&"gallop")
	var from := Vector2(caster.global_position.x, caster.global_position.z)
	var ways: Array = [g(Vector2(-113.6, -21.0)), g(Vector2(-113.6, 0.0)), g(to)] if to.y > 0.0 else [g(Vector2(-113.6, 0.0)), g(Vector2(-113.6, -24.0)), g(Vector2(-108.0, -26.0)), g(to)]
	var long := 0.0
	for w: Vector3 in ways:
		long += from.distance_to(Vector2(w.x, w.z))
		from = Vector2(w.x, w.z)
	caster.face(ways[0])
	var go := caster.glide(ways, long / 7.0)
	go.step_finished.connect(func(i: int) -> void:
		if is_instance_valid(caster) and i + 1 < ways.size():
			caster.face(ways[i + 1]))
	go.finished.connect(func() -> void:
		if is_instance_valid(caster):
			caster.clip(&"idle"))


## From her horn to the middle of it, for a third of a second.
func beam() -> void:
	if not is_instance_valid(caster) or _beam == null:
		return
	HornGlow.cast(caster, 0.8)
	HornGlow.flare(caster)
	var from := HornGlow.tip_of(caster)
	var to := g(b, r)
	var d := to - from
	_beam.visible = true
	_beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (from + to) * 0.5)
	_beam.create_tween().tween_callback(func() -> void: _beam.visible = false).set_delay(0.34)


# --- the eye --------------------------------------------------------------------------------------------------------------

func _look(delta: float) -> void:
	# From over the pens, the house on the right: high enough to see over the dust.
	var on := _p.lerp(b, 0.22)
	var lift := clampf((r - SMALL) / (BIG - SMALL), 0.0, 1.0)
	var at := g(_p)
	var want := Vector3(clampf(on.x, -110.0, -102.5), at.y + 11.0 + 3.6 * lift, clampf(on.y, -18.0, -1.0) + 11.0 + 1.6 * lift)
	if _cam == Vector3.ZERO:
		_cam = want
	_cam = _cam.lerp(want, 1.0 - exp(-2.8 * delta))
	rig.global_position = _cam
	aim.global_position = Vector3(_cam.x, at.y + 0.6, _cam.z - 13.4 - 1.0 * lift)


func shot() -> Dictionary:
	return {"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": 54.0, "dof_amount": 0.0,
		"until": func() -> bool: return over, "caption": "RUN!    %s  jump" % key(&"jump"), "call": start}
