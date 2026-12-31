extends "res://world/want_play.gd"
## THE MAGIC DUEL (docs/SHOW_MOMENTS.md 16; the show's "Magic Duel"). What you do in it; the day round it is magic_duel.gd.
## Three parts of one film, each a shot with no end of its own (cinematic.gd `until`), your body moved from here (what it
## needs for that is want_play.gd's):
##   SPELLS  Trixie and Twilight, horn against horn, and the two lights meet in a knot between them. She has a spare spell
##           for you: a red one, and it comes down where the ring fills. Be there and buck it back as it does. She bats it
##           back, quicker. And back. Till she misses. Later she throws the town's things too: those you hop, or go round.
##           One that gets you makes you very small for a while.
##   HAUL    She does not trust wheels. The chariot has none, and you are before it. It has weight: run at the glass, turn, and
##           it swings out past you. Where Twilight's light shows through, hit it hard. Three times.
##   TRICKS  No magic at all. Smoke, and while it lasts you run: this one off, behind the screen, that one on. When it is
##           gone Trixie looks. Whatever is done stays done; whatever is not, she raises an eyebrow, and there is more smoke.
## Nothing in it can be lost, and all of it ends by itself in the end.

const BuckPoseScript := preload("res://encounters/buck_pose.gd")
const GalaFolk := preload("res://world/gala_folk.gd")
const SHIELD := preload("res://shaders/shield_dome.gdshader")
const RED := Color(1.0, 0.10, 0.16)
const D_SOUNDS := {"duel": "duel/duel.ogg", "haul": "duel/haul.ogg", "sneak": "duel/sneak.ogg", "zap": "duel/zap.wav", "bat": "duel/bat.wav", "small": "duel/small.wav",
	"dome": "duel/dome.wav", "ring": "duel/ring.wav", "break": "duel/break.wav", "poof": "duel/poof.wav", "hum": "duel/hum.wav", "tickle": "duel/tickle.wav", "drag": "duel/drag.ogg", "hm": "duel/hm.wav",
	"thump": "pinkies/thump.wav", "crash": "pinkies/crash.wav", "bonk": "pinkies/bonk.wav", "boing": "pinkies/boing.wav", "pop": "pinkies/pop.wav", "tada": "cabinet/tada.wav", "low": "pinkies/low.wav"}
const WORN: Array[StringName] = [&"du_cloak", &"du_hood", &"du_hood_back", &"du_amulet", &"du_doorstop", &"du_beard", &"ga_glasses", &"ga_mustache", &"vg_wig", &"flower_pot"]
const BAND: Array[StringName] = [&"sw_drum", &"sw_harmonica", &"sw_banjo", &"sw_accordion", &"sw_tuba"]

enum { OFF, SPELLS, HAUL, TRICKS }
enum { WIND, OUT, BACK, REST }

## The meadow at the west end of town, between her stage and the water tower.
const D_MID := Vector2(-70.3, -20.6)
const HER := Vector2(-76.6, -21.4)
const FOE := Vector2(-64.4, -21.4)
const D_ROOM := Rect2(-75.0, -21.0, 9.4, 4.5)
const TANK := Vector2(-72.5, -26.0)
const TANK_R := 2.7
## How often she has to be answered before she misses, by round.
const ANSWERS: Array[int] = [3, 4, 5]
const FLY: Array[float] = [1.62, 1.42, 1.28]
const QUICKER := 0.10
const EARLY := 0.42
const LATE := 0.13
const AT_IT := 1.9
const LITTLE := 2.6
const SPELLS_LAST := 95.0

## The glass over town: the middle of it, and how far it goes. (Its west side stands at x -79.)
const DOME := Vector2(-36.0, -20.0)
const DOME_R := 43.2
## (The water tower stands before the rest of it.)
const THIN: Array[float] = [-18.4, -21.6, -15.4]
const H_ROOM := Rect2(-80.0, -26.5, 18.0, 12.9)
const ROPE := 4.4
const HARD := 4.6
const WIDE := 3.1
const HAUL_LAST := 80.0

## (Seen from behind the screens: you are nearest, then the three of them, then the smoke, and over it her face.)
const MARK := Vector2(-70.0, -16.4)
const WINGS: Array[Vector2] = [Vector2(-74.6, -16.0), Vector2(-65.4, -16.0)]
const LOOKS := Vector2(-68.0, -20.3)
const T_ROOM := Rect2(-76.4, -16.6, 12.8, 4.0)

## Who is in it: magic_duel.gd puts them here before it begins.
var trixie: StageActor
var snips: StageActor
var snails: StageActor
var part := OFF
var answered := 0
var missed := 0
var round_ := 0
var cracks := 0
var tonks := 0
var seen := 0
var tries := 0
var done_tricks := 0
## Whose magic it is now, red or her own.
var knot := 0.5

var dome: MeshInstance3D
var chariot: Node3D
var screens: Array[Node3D] = []
var _dome_mat: ShaderMaterial
var _flash := 0.0
var _crack: Array[Node3D] = []
var _light: Decal
var _ball_n: Node3D
var _ball_s: Sprite3D
var _beams: Array[MeshInstance3D] = []
var _knot: Node3D
var _lands: Node3D
var _lands_red: Node3D
var _line_n: MeshInstance3D
var _smoke: MultiMeshInstance3D
var _rings: Array[Decal] = []
var _goods: Array[Dictionary] = []
var _d_music: AudioStreamPlayer
var _d_loop: AudioStreamPlayer
var _made := 0
var _st := REST
var _bt := 0.0
var _from := Vector3.ZERO
var _to := Vector2.ZERO
var _fly := 1.6
var _rally := 0
var _whiff := 0.0
var _small := 0.0
var _buck := 0.0
var _thrown := {}
var _throw_in := 0.0
var _hurt := 0.0
var _pause := 0.0
var _pose: SkeletonModifier3D
var _fun := 0
var _dice := RandomNumberGenerator.new()


# --- standing it up ---------------------------------------------------------------------------------------------------

static func d_props() -> Array[String]:
	var out: Array[String] = ["imp_bit_plank", "heap_apple", "confetti", "du_chariot", "du_screen", "du_crack", "du_amulet_off", "du_refill", "apple_cart", "barrel", "crate", "ursa_hay"]
	for id in WORN + BAND:
		out.append(String(id))
	return out


func _hear() -> bool:
	if not _asked:
		_asked = true
		for id: String in D_SOUNDS:
			ReaderScript.ask(SND + D_SOUNDS[id])
		for id in d_props():
			ReaderScript.ask(GameProps.DIR + id + ".glb")
		return false
	for id in d_props():
		if not _take(GameProps.DIR + id + ".glb", GameProps.DIR + id + ".glb"):
			return false
	for id: String in D_SOUNDS:
		if not _take(id, SND + D_SOUNDS[id]):
			return false
	return true


func _take(key_: String, path: String) -> bool:
	if _kept.has(key_):
		return true
	match ReaderScript.status(path):
		ResourceLoader.THREAD_LOAD_LOADED:
			_kept[key_] = ReaderScript.take(path)
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_:
			_kept[key_] = null
	return true


## A thing a call, till it says true.
func ready_up() -> bool:
	waits = false
	if _set == null:
		_set = Node3D.new()
		_set.name = "DuelSet"
		add_child(_set)
		rig = Node3D.new()
		aim = Node3D.new()
		_set.add_child(rig)
		_set.add_child(aim)
		_dice.seed = 11
		_made = 0
	if not _hear():
		waits = true
		return false
	match _made:
		0:
			smash = SmashScript.new()
			_set.add_child(smash)
			smash.setup(func(x: float, z: float) -> float: return g(Vector2(x, z)).y)
		1:
			smash.kind(&"plank", &"imp_bit_plank", Color(0.85, 0.62, 0.38), 40)
		2:
			smash.kind(&"fruit", &"heap_apple", Color(0.95, 0.35, 0.3), 40)
		3:
			smash.kind(&"paper", &"confetti", Color(1.0, 0.55, 0.78), 48)
		4:
			_make_lights()
		5:
			_make_dome()
		6:
			chariot = _own(&"du_chariot")
		7, 8:
			screens.append(_own(&"du_screen"))
			screens[-1].global_position = g(WINGS[_made - 7])
		9, 10, 11:
			var n := _own(&"du_crack")
			var a := _wall(THIN[_made - 9])
			n.global_position = g(a, 1.7)
			n.look_at(g(DOME, 1.7), Vector3.UP, true)
			_crack.append(n)
		12:
			_make_smoke()
		13:
			_line_n = _rod(Color(0.45, 0.30, 0.18), 0.035)
			for i in 8:
				var d := GroundCue.make(Color(1.0, 0.85, 0.35), 0.95, 2.0)
				_set.add_child(d)
				d.visible = false
				_rings.append(d)
		14:
			for i in BAND.size():
				_goods.append({"n": _own(BAND[i])})
		_:
			return true
	_made += 1
	return false


func _own(id: StringName) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.visible = false
	return n


static func light_look(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _rod(c: Color, r_: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r_
	m.bottom_radius = r_
	m.height = 1.0
	m.radial_segments = 8
	m.rings = 1
	n.mesh = m
	n.material_override = light_look(c)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	_set.add_child(n)
	return n


static func _lay_rod(n: MeshInstance3D, a: Vector3, c: Vector3, thick := 1.0) -> void:
	var d := c - a
	if d.length() < 0.02:
		return
	n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(thick, d.length(), thick)), (a + c) * 0.5)


func _glow(c: Color, size: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.glow_texture()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.modulate = c
	s.pixel_size = size / 128.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


func _orb(c: Color, r_: float) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r_
	s.height = r_ * 2.0
	s.radial_segments = 14
	s.rings = 8
	mi.mesh = s
	mi.material_override = light_look(c.lerp(Color.WHITE, 0.18))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var star := Sprite3D.new()
	star.name = "Star"
	star.texture = GroundCue.picture(&"star")
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	star.shaded = false
	star.modulate = c
	star.pixel_size = r_ * 0.034
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(star)
	n.visible = false
	_set.add_child(n)
	return n


func _make_lights() -> void:
	_beams = [_rod(RED, 0.15), _rod(Color(1.0, 0.72, 0.74), 0.06), _rod(Color(0.95, 0.35, 0.95), 0.15), _rod(Color(1.0, 0.80, 1.0), 0.06)]
	_knot = _orb(Color(1.0, 0.45, 0.75), 0.42)
	_ball_n = _orb(RED, 0.34)
	_lands = GroundCue.drop(true, 1.35)
	_lands_red = GroundCue.drop(false, 1.15)
	for n: Node3D in [_lands, _lands_red]:
		_set.add_child(n)
		n.visible = false
	_light = GroundCue.make(Color(0.95, 0.45, 1.0), 2.2, 2.6)
	_set.add_child(_light)
	_light.visible = false
	_under = GroundCue.make(Color(1.0, 0.85, 0.4), 1.0, 1.4)
	_set.add_child(_under)
	_under.visible = false


func _make_dome() -> void:
	dome = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 64
	s.rings = 32
	dome.mesh = s
	_dome_mat = ShaderMaterial.new()
	_dome_mat.shader = SHIELD
	_dome_mat.set_shader_parameter(&"tint", Color(1.0, 0.16, 0.24))
	_dome_mat.set_shader_parameter(&"strength", 0.8)
	dome.material_override = _dome_mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.visible = false
	_set.add_child(dome)
	dome.global_position = g(DOME, -2.0)
	dome.scale = Vector3.ONE * DOME_R
	_make_edge()


static var _smoke_mat: ShaderMaterial

func _make_smoke() -> void:
	if _smoke_mat == null:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_brawl_smoke"
		src.albedo_color = Color("e6dcf6")
		_smoke_mat = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 14
	s.rings = 8
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = s
	m.instance_count = 34
	_smoke = MultiMeshInstance3D.new()
	_smoke.multimesh = m
	_smoke.material_override = _smoke_mat
	_smoke.custom_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0)
	_smoke.visible = false
	_set.add_child(_smoke)
	_smoke.global_position = g(Vector2(MARK.x, -18.6))


static func _wall(z: float) -> Vector2:
	return Vector2(DOME.x - sqrt(DOME_R * DOME_R - (z - DOME.y) * (z - DOME.y)), z)


## The dome comes down over all of it, from the top.
func dome_on(secs := 0.0) -> void:
	dome.visible = true
	if secs > 0.0:
		hall("dome", 0.0)
		var tw := dome.create_tween()
		tw.tween_property(dome, "scale", Vector3.ONE * DOME_R, secs).from(Vector3(DOME_R, 2.0, DOME_R)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## From inside it is hardly there: so it has more of itself while you are to hit it, and a red edge along the grass.
func glass(k: float) -> void:
	_dome_mat.set_shader_parameter(&"strength", k)
	_edge.visible = k > 1.0


func no_cracks() -> void:
	for n in _crack:
		if is_instance_valid(n):
			n.visible = false


var _edge: MeshInstance3D
var _sheet: MeshInstance3D

## (A band that stands on the ground where the glass does: 0.5 high, and a thin one over it.)
func _make_edge() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for band: Array in [[-0.3, 0.2]]:
		for i in n:
			var a := _wall(lerpf(-36.0, -6.0, float(i) / n))
			var c := _wall(lerpf(-36.0, -6.0, float(i + 1) / n))
			var q4 := [g(a, band[0]), g(c, band[0]), g(c, band[1]), g(a, band[0]), g(c, band[1]), g(a, band[1])]
			for v: Vector3 in q4:
				st.add_vertex(v)
	_edge = MeshInstance3D.new()
	_edge.mesh = st.commit()
	var m := light_look(Color(1.0, 0.30, 0.38))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_edge.material_override = m
	_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.top_level = true
	_edge.visible = false
	_set.add_child(_edge)
	_edge.global_transform = Transform3D.IDENTITY
	# And the glass of it, near: a standing sheet with the same look (its normals lie along it, so all of it is "edge").
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := _wall(lerpf(-36.0, -6.0, float(i) / n))
		var c := _wall(lerpf(-36.0, -6.0, float(i + 1) / n))
		var along := Vector3(c.x - a.x, 0, c.y - a.y).normalized()
		for v: Array in [[a, 0.0], [c, 0.0], [c, 13.0], [a, 0.0], [c, 13.0], [a, 13.0]]:
			st.set_normal(along)
			st.set_uv(Vector2(0, v[1] / 13.0))
			st.set_tangent(Plane(0, 1, 0, 1))
			st.add_vertex(g(v[0], v[1]))
	_sheet = MeshInstance3D.new()
	_sheet.mesh = st.commit()
	var gm := ShaderMaterial.new()
	gm.shader = SHIELD
	gm.set_shader_parameter(&"tint", Color(1.0, 0.24, 0.36))
	gm.set_shader_parameter(&"strength", 0.42)
	_sheet.material_override = gm
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.add_child(_sheet)


func dome_off() -> void:
	if is_instance_valid(_edge):
		_edge.visible = false
	if is_instance_valid(dome):
		dome.visible = false
	for n in _crack:
		if is_instance_valid(n):
			n.visible = false


func strike() -> void:
	quit_part()
	if _set != null:
		_set.queue_free()
	_set = null
	smash = null
	rig = null
	aim = null
	dome = null
	chariot = null
	screens.clear()
	_crack.clear()
	_beams.clear()
	_rings.clear()
	_goods.clear()
	_thrown = {}
	_knot = null
	_ball_n = null
	_lands = null
	_lands_red = null
	_light = null
	_under = null
	_line_n = null
	_smoke = null
	trixie = null
	snips = null
	snails = null
	caster = null
	_who.clear()
	_errands.clear()
	_carry.clear()
	_kept.clear()
	_asked = false
	_made = 0


func quit_part() -> void:
	for h: Dictionary in _heap:
		if is_instance_valid(h.n):
			(h.n as Node3D).queue_free()
	_heap.clear()
	part = OFF
	set_process(false)
	if is_instance_valid(player) and _held:
		player.scale = Vector3.ONE
	_hold(false)
	_pot(false)
	for n: Variant in [_d_music, _d_loop]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_d_music = null
	_d_loop = null
	if is_instance_valid(_pose):
		_pose.queue_free()
	_pose = null
	var all: Array = [_under, _light, _ball_n, _knot, _lands, _lands_red, _line_n, _smoke, _thrown.get("n")]
	all.append_array(_beams)
	all.append_array(_rings)
	for d: Variant in all:
		if is_instance_valid(d):
			(d as Node3D).visible = false
	for a: Variant in [trixie, caster]:
		if is_instance_valid(a):
			HornGlow.fade(a)


func _begin_part(which: int, tune: String, db := -7.0) -> void:
	over = false
	part = which
	_t = 0.0
	_v = Vector2.ZERO
	_up = 0.0
	_vup = 0.0
	_tug = 0.0
	_small = 0.0
	_buck = 0.0
	_hurt = 0.0
	_pause = 0.0
	_whiff = 0.0
	_cam = Vector3.ZERO
	_told = ""
	player.visible = true
	player.scale = Vector3.ONE
	_hold(true)
	_d_music = hall(tune, db, true)
	_under.visible = true
	var sk := player.find_children("*", "Skeleton3D", true, false)
	if which == SPELLS and not sk.is_empty() and not is_instance_valid(_pose):
		_pose = BuckPoseScript.attach(sk[0]) as SkeletonModifier3D
		_pose.set("hind_kick", deg_to_rad(95.0))
	set_process(true)


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	var d := minf(delta, 0.05)
	if part != OFF:
		_t += d
		_told_t += d
		if is_instance_valid(_dome_mat) and _flash > 0.0:
			_flash = maxf(0.0, _flash - d * 1.8)
			_dome_mat.set_shader_parameter(&"flash", _flash)
			if is_instance_valid(_sheet):
				(_sheet.material_override as ShaderMaterial).set_shader_parameter(&"flash", _flash)
	match part:
		SPELLS:
			_spells(d)
		HAUL:
			_haul(d)
		TRICKS:
			_tricks(d)
	us = Time.get_ticks_usec() - c


func _finish_part() -> void:
	took = _t
	over = true
	_line("")
	set_process(false)


func _keep(p: Vector2, room: Rect2) -> Vector2:
	p = p.clamp(room.position, room.end)
	var d := p - TANK
	if d.length() < TANK_R:
		p = TANK + (d.normalized() if d.length() > 0.01 else Vector2(0, 1)) * TANK_R
	return p


## You, on your own four hooves.
func _legs(delta: float, fast: float, room: Rect2, hold := false, sharp := 7.0) -> void:
	var want := Vector2(_axis(&"move_left", &"move_right"), -_axis(&"move_back", &"move_forward")).limit_length(1.0)
	_hurt = maxf(0.0, _hurt - delta)
	_buck = maxf(0.0, _buck - delta)
	if hold or _hurt > 0.0 or _buck > 0.12:
		want = Vector2.ZERO
	_v = _v.lerp(want * fast, 1.0 - exp(-delta * (sharp if want != Vector2.ZERO else sharp * 1.3)))
	_p = _keep(_p + _v * delta, room)
	if _hit_key(&"jump") and _up <= 0.0 and _hurt <= 0.0 and not hold and part != TRICKS:
		_vup = HOP
		snd("boing", g(_p, 1.0), -8.0, 1.25)
	if _vup != 0.0 or _up > 0.0:
		_vup -= G * delta
		_up += _vup * delta
		if _up <= 0.0:
			_up = 0.0
			_vup = 0.0
	if _v.length() > 0.8:
		var d := _v.normalized()
		_face = _face.slerp(d, 1.0 - exp(-14.0 * delta)) if _face.dot(d) > -0.98 else d
	if _hurt > 0.2:
		clip(&"lie")
	elif _buck > 0.0:
		clip(&"idle", 0.04)
	else:
		clip(&"jump" if _up > 0.05 else (&"gallop" if _v.length() > 4.0 else (&"trot" if _v.length() > 0.8 else &"idle")))
	# (Hind legs up and back, and down again.)
	var k := sin(PI * clampf(_buck / 0.34, 0.0, 1.0))
	if is_instance_valid(_pose):
		_pose.influence = k
	you(g(_p), _face, _up, Vector3(-0.5 * k, 0, 0))
	_under.global_position = g(_p)


func _eye(from: Vector3, to: Vector3, delta: float) -> void:
	if _cam == Vector3.ZERO:
		_cam = from
	_cam = _cam.lerp(from, 1.0 - exp(-2.6 * delta))
	rig.global_position = _cam
	aim.global_position = to + (_cam - from)


# --- 1. horn against horn ---------------------------------------------------------------------------------------------

func start_spells() -> void:
	answered = 0
	missed = 0
	round_ = 0
	_rally = 0
	_fun = 0
	knot = 0.5
	_p = Vector2(-70.0, -18.4)
	_face = Vector2(-1, 0)
	trixie.visible = true
	trixie.stop()
	trixie.global_position = g(HER)
	trixie.face(g(FOE))
	trixie.clip(&"idle")
	trixie.express(&"cocky", 0.0)
	caster.visible = true
	caster.stop()
	caster.global_position = g(FOE)
	caster.face(g(HER))
	caster.clip(&"idle")
	caster.express(&"determined", 0.0)
	_begin_part(SPELLS, "duel", -8.0)
	_d_loop = hall("hum", -14.0, true)
	for n in _beams:
		if is_instance_valid(n):
			n.visible = true
	_knot.visible = true
	(_beams[2].material_override as StandardMaterial3D).albedo_color = HornGlow.color_of(caster)
	_line("%s  buck it back" % key(&"interact"))
	_rest(1.4)
	_throw_in = 3.0
	_spells(0.0)


func _rest(secs: float) -> void:
	_st = REST
	_bt = secs
	_ball_n.visible = false
	_lands.visible = false


func _spells(delta: float) -> void:
	_small = maxf(0.0, _small - delta)
	_whiff = maxf(0.0, _whiff - delta)
	_legs(delta, SPEED * (0.8 if _small > 0.0 else 1.0), D_ROOM)
	player.scale = player.scale.lerp(Vector3.ONE * (0.5 if _small > 0.0 else 1.0), 1.0 - exp(-12.0 * delta)) if delta > 0.0 else player.scale
	if round_ > 0 and _told_t > 3.2:
		_line("")
	knot = clampf(knot + 0.010 * delta, 0.10, 0.86)
	_two_beams()
	_volley(delta)
	if part != SPELLS or over:
		return
	if round_ > 0:
		_things_fly(delta)
	# (You, and her: Twilight has the edge of it.)
	var mid := lerpf(HER.x + 5.6, _p.x - 1.0, 0.55)
	_eye(g(Vector2(mid + 0.6, -10.4), 3.9), g(Vector2(mid, -20.6), 1.55), delta)
	if _t > SPELLS_LAST:
		_finish_part()


## Tip to tip, and where they meet: it shivers.
func _two_beams() -> void:
	HornGlow.keep(trixie, _set)
	HornGlow.keep(caster, _set)
	var a := HornGlow.tip_of(trixie)
	var c := HornGlow.tip_of(caster)
	var m := a.lerp(c, knot) + Vector3(0, 0.25 * sin(_t * 5.0) + 0.1 * sin(_t * 17.0), 0.12 * sin(_t * 11.0))
	var thick := 1.0 + 0.22 * sin(_t * 31.0)
	_lay_rod(_beams[0], a, m, thick)
	_lay_rod(_beams[1], a, m + Vector3(0, 0.02, 0.12), thick)
	_lay_rod(_beams[2], c, m, 2.0 - thick)
	_lay_rod(_beams[3], c, m + Vector3(0, 0.02, 0.12), 2.0 - thick)
	_knot.global_position = m
	_knot.scale = Vector3.ONE * (1.0 + 0.25 * sin(_t * 23.0))
	(_knot.get_node(^"Star") as Sprite3D).rotation.z = _t * 3.0


func _volley(delta: float) -> void:
	_bt += delta if _st in [OUT, BACK] else -delta
	var pressed := _hit_key(&"interact") or _hit_key(&"beam")
	match _st:
		REST:
			if _bt <= 0.0 and round_ >= ANSWERS.size():
				_finish_part()
			elif _bt <= 0.0:
				_st = WIND
				_bt = 0.62
				trixie.clip(&"rear", 0.1)
				snd("zap", trixie.face_point(), -8.0, 0.7)
				if _fun > 0:
					# (She cuts it off herself.)
					_fun = 0
					for id: StringName in [&"ga_mustache", &"vg_wig"]:
						GalaFolk.take_off(trixie.body, id)
					trixie.express(&"angry", 0.05)
		WIND:
			_ball_n.visible = true
			_ball_n.global_position = HornGlow.tip_of(trixie) + Vector3(0, 0.5, 0)
			_ball_n.scale = Vector3.ONE * clampf(1.0 - _bt / 0.62, 0.05, 1.0) * 1.2
			if _bt <= 0.0:
				_send(_ball_n.global_position)
		OUT:
			var k := _bt / _fly
			var to := g(_to, 1.0)
			_ball_n.global_position = _from.lerp(to, k) + Vector3(0, 5.2 * k * (1.0 - k), 0)
			GroundCue.drop_at(_lands, clampf(k, 0.0, 1.0))
			var left := _fly - _bt
			if pressed and _buck <= 0.0 and _hurt <= 0.0 and _whiff <= 0.0:
				_buck = 0.34
				if left < EARLY and _p.distance_to(_to) < AT_IT:
					_answer()
					return
				_whiff = 0.45
			if left < -LATE:
				_burst()
		BACK:
			var k := clampf(_bt / 0.5, 0.0, 1.0)
			var to := trixie.face_point()
			_ball_n.global_position = _from.lerp(to, k) + Vector3(0, 2.4 * k * (1.0 - k), 0)
			if k >= 1.0:
				if _rally >= ANSWERS[round_]:
					_got_her()
				else:
					trixie.clip(&"rear", 0.04)
					trixie.express(&"cocky" if _rally < 2 else &"angry", 0.05)
					_send(to)


## It comes down there: near you, never on you, and never further than you can run.
func _send(from: Vector3) -> void:
	_st = OUT
	_bt = 0.0
	_from = from
	_fly = maxf(0.88, FLY[round_] - QUICKER * _rally)
	var far := minf(5.6, (_fly - 0.35) * SPEED * 0.72)
	for i in 14:
		_to = _keep(_p + Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(far * 0.55, far), D_ROOM.grow(-0.5))
		if _to.distance_to(_p) > far * 0.45:
			break
	_ball_n.visible = true
	_ball_n.scale = Vector3.ONE * 1.25
	_lands.visible = true
	_lands.global_position = g(_to)
	GroundCue.drop_at(_lands, 0.0)
	HornGlow.flare(trixie)
	snd("zap", from, -2.0, 0.95 + 0.08 * _rally)


func _answer() -> void:
	answered += 1
	_rally += 1
	knot = maxf(0.10, knot - 0.03)
	_from = _ball_n.global_position
	# (You buck with your back to it.)
	_face = -(HER - _p).normalized()
	_st = BACK
	_bt = 0.0
	_lands.visible = false
	_kick(0.05)
	snd("bat", g(_p, 1.0), 2.0, 0.9 + 0.09 * _rally)
	smash.dust(g(_p, 0.3), 0.4)
	if _told.contains("buck"):
		_line("")


## It got you, or the grass where you ought to have been.
func _burst() -> void:
	missed += 1
	_rally = maxi(0, _rally - 1)
	knot = minf(0.86, knot + 0.05)
	_kick(0.06)
	smash.dust(g(_to, 0.4), 0.9, Color(1.0, 0.45, 0.5))
	if _p.distance_to(_to) < 2.1:
		_small = LITTLE
		snd("small", g(_p, 1.0), 2.0)
	else:
		snd("bonk", g(_to, 0.4), 0.0, 0.8)
	trixie.express(&"laugh", 0.05)
	trixie.clip(&"idle")
	_rest(0.9)


const SHE_GETS: Array[StringName] = [&"ga_mustache", &"vg_wig", &"ga_mustache"]
const SHE_SAYS: Array[String] = ["That wasn't FUNNY!", "Who DID that?!", "ENOUGH!"]

func _got_her() -> void:
	round_ += 1
	_rally = 0
	_fun = 1
	knot = maxf(0.10, knot - 0.15)
	_kick(0.12)
	snd("poof", trixie.face_point(), 3.0)
	smash.burst(&"paper", trixie.face_point(), 22, Vector3(0, 4, 0), 4.5, 0.9)
	smash.dust(trixie.face_point() + Vector3(0, -0.4, 0), 1.0, Color(1.0, 0.7, 0.85))
	GalaFolk.put_on(trixie.body, SHE_GETS[round_ - 1])
	trixie.clip(&"startle", 0.05)
	trixie.express(&"oh", 0.0)
	_line(SHE_SAYS[round_ - 1])
	_rest(2.0 if round_ < ANSWERS.size() else 1.7)


const FLUNG: Array[StringName] = [&"barrel", &"apple_cart", &"crate", &"barrel", &"apple_cart"]
var _flung := 0

## What she takes off the street, over your head, and down.
func _things_fly(delta: float) -> void:
	if _thrown.is_empty():
		_throw_in -= delta
		if _throw_in > 0.0 or _st == REST:
			return
		var n := _own(FLUNG[_flung % FLUNG.size()])
		_flung += 1
		n.visible = true
		var at := _keep(_p + _v * 0.5, D_ROOM)
		_thrown = {"n": n, "at": at, "t": 0.0, "from": g(HER + Vector2(-1.0, 3.5), 5.0)}
		_lands_red.visible = true
		_lands_red.global_position = g(at)
		snd("low", _thrown.from, -4.0, 1.4)
		return
	_thrown.t += delta
	var k: float = _thrown.t / 1.35
	var n: Node3D = _thrown.n
	n.global_position = (_thrown.from as Vector3).lerp(g(_thrown.at), k) + Vector3(0, 6.0 * k * (1.0 - k), 0)
	n.rotation = Vector3(_thrown.t * 3.0, _thrown.t * 2.0, 0.0)
	GroundCue.drop_at(_lands_red, clampf(k, 0.0, 1.0))
	if k < 1.0:
		return
	var at: Vector2 = _thrown.at
	_kick(0.08)
	snd("crash", g(at, 0.5), -2.0, _dice.randf_range(0.9, 1.15))
	smash.burst(&"fruit" if _flung % 5 in [0, 2] else &"plank", g(at, 0.7), 10, Vector3(0, 4.0, 0), 3.8, 0.9)
	smash.dust(g(at, 0.3), 0.9)
	n.queue_free()
	_thrown = {}
	_lands_red.visible = false
	_throw_in = 3.6 if round_ == 1 else 2.6
	if _p.distance_to(at) < 1.45 and _up < 0.7:
		_hurt = 0.75
		_v = (_p - at).normalized() * 6.0 if _p.distance_to(at) > 0.05 else Vector2(6, 0)
		snd("bonk", g(_p, 1.0), 0.0)


# --- 2. she does not trust wheels -------------------------------------------------------------------------------------

var q := Vector2.ZERO
var w := Vector2.ZERO
var _hit_wait := 0.0
var _said := 0
var _heap: Array[Dictionary] = []

const HAY: Array[Vector2] = [Vector2(-66.0, -18.0), Vector2(-71.5, -17.0), Vector2(-64.5, -23.0), Vector2(-75.0, -21.0)]

func start_haul() -> void:
	cracks = 0
	tonks = 0
	_said = 0
	_p = Vector2(-70.5, -18.4)
	q = Vector2(-66.3, -18.4)
	w = Vector2.ZERO
	_face = Vector2(-1, 0)
	_hit_wait = 0.0
	chariot.visible = true
	dome_on()
	glass(2.2)
	for a: Variant in [snips, snails]:
		if is_instance_valid(a):
			a.visible = true
			a.stop()
			a.clip(&"idle")
			a.express(&"worried", 0.0)
	trixie.visible = true
	trixie.stop()
	trixie.clip(&"sit")
	trixie.express(&"smug", 0.0)
	caster.visible = true
	caster.stop()
	caster.clip(&"idle")
	caster.express(&"determined", 0.0)
	for h: Dictionary in _heap:
		if is_instance_valid(h.n):
			(h.n as Node3D).queue_free()
	_heap.clear()
	for i in HAY.size():
		var n := _own(&"barrel" if i % 2 else &"ursa_hay")
		n.visible = true
		n.global_position = g(HAY[i])
		_heap.append({"n": n, "p": HAY[i], "hay": i % 2 == 0})
	_begin_part(HAUL, "haul", -8.0)
	_d_loop = hall("drag", -60.0, true)
	_line("Swing it into the glass, where it glows!")
	_line_n.visible = true
	_next_thin()
	_haul(0.0)


func _next_thin() -> void:
	var at := _wall(THIN[mini(cracks, 2)])
	var out := (at - DOME).normalized()
	_light.visible = true
	_light.global_position = g(at - out * 1.5)
	GroundCue.set_radius(_light, 2.9)
	caster.global_position = g(at + out * 1.5)
	caster.face(g(at))
	HornGlow.keep(caster, _set)


func _haul(delta: float) -> void:
	_hit_wait = maxf(0.0, _hit_wait - delta)
	_legs(delta, 8.6, H_ROOM, false, 3.0)
	# (You do not go through it either.)
	var o := _p - DOME
	if o.length() > DOME_R - 1.5:
		_p = DOME + o.normalized() * (DOME_R - 1.5)
	# It has weight, and nothing under it but grass.
	w *= exp(-0.5 * delta)
	q += w * delta
	var d := q - _p
	if d.length() > ROPE:
		var n := d.normalized()
		q = _p + n * ROPE
		var pull := (w - _v).dot(n)
		if pull > 0.0:
			w -= n * pull
			_v += n * pull * 0.10
	elif d.length() < 2.3 and d.length() > 0.01:
		q = _p + d.normalized() * 2.3
	var t := q - TANK
	if t.length() < TANK_R + 0.8:
		q = TANK + t.normalized() * (TANK_R + 0.8)
		w = w.slide(t.normalized()) * 0.9
	_glass()
	for h: Dictionary in _heap:
		if is_instance_valid(h.n) and (h.p as Vector2).distance_to(q) < 1.7 and w.length() > 1.5:
			_through(h)
	_draw_haul(delta)
	if over:
		return
	# With her, and with some of the glass before her.
	var c := q.lerp(_p, 0.45).lerp(_wall(THIN[mini(cracks, 2)]), 0.24)
	_eye(g(c + Vector2(2.2, 9.4), 4.8), g(c, 1.0), delta)
	if is_instance_valid(_d_loop):
		_d_loop.volume_db = linear_to_db(clampf(w.length() / 9.0, 0.001, 1.0)) - 6.0
		_d_loop.pitch_scale = 0.8 + 0.04 * w.length()
	if _told_t > 5.0:
		_line("")
	if _t > HAUL_LAST and _hit_wait <= 0.0:
		_slam(HARD + 1.0, true)


## How hard it has to be: less, when you have been at it a while.
func hard() -> float:
	return lerpf(HARD, 2.6, clampf((_t - 30.0) / 30.0, 0.0, 1.0))


func _glass() -> void:
	var o := q - DOME
	if o.length() < DOME_R - 1.15:
		return
	var n := o.normalized()
	q = DOME + n * (DOME_R - 1.15)
	var hit := w.dot(n)
	if hit <= 0.0:
		return
	w -= n * hit * 1.6
	if hit > 1.6 and _hit_wait <= 0.0:
		_slam(hit, absf(q.y - THIN[mini(cracks, 2)]) < WIDE)


const WHEE: Array[String] = ["AGAIN! ...Trixie means STOP!", "FASTER! Trixie is NOT enjoying it!"]
const MIND: Array[String] = ["Mind the GLASS!", "LEFT! Trixie said LEFT!", "Trixie felt that.", "Her OTHER left!"]

func _slam(hit: float, there: bool) -> void:
	_hit_wait = 0.9
	_flash = clampf(hit / 9.0, 0.25, 1.0)
	_kick(clampf(hit * 0.018, 0.03, 0.16))
	var at := _wall(clampf(q.y, -27.0, -13.0))
	smash.dust(g(at, 0.5), 0.8)
	if there and hit >= hard():
		_crack[cracks].visible = true
		cracks += 1
		snd("break", g(at, 1.5), 3.0, 0.9 + 0.1 * cracks)
		snd("ring", g(at, 4.0), 2.0, 0.8 + 0.12 * cracks)
		smash.burst(&"paper", g(at, 1.6), 18, Vector3(3, 3, 0), 3.6, 0.8)
		trixie.express(&"laugh", 0.05)
		if cracks >= THIN.size():
			_finish_part()
			return
		_line(WHEE[cracks - 1])
		_next_thin()
		return
	tonks += 1
	snd("ring", g(at, 3.0), -3.0, 1.1 if there else 1.3)
	trixie.express(&"wince", 0.05)
	if there:
		_line("Harder! Run at it, and turn.")
	else:
		_line(MIND[_said % MIND.size()])
		_said += 1


func _through(h: Dictionary) -> void:
	var at: Vector2 = h.p
	(h.n as Node3D).queue_free()
	h.n = null
	w *= 0.85
	_kick(0.05)
	snd("crash", g(at, 0.5), -4.0, 1.2)
	if h.hay:
		smash.dust(g(at, 0.6), 1.3, Color(0.95, 0.8, 0.42))
	else:
		smash.burst(&"plank", g(at, 0.6), 9, Vector3(w.x * 0.5, 4.0, w.y * 0.5), 3.0, 0.9)


func _draw_haul(delta: float) -> void:
	var way := (_p - q).normalized()
	var yaw := atan2(-way.x, -way.y)
	var up := 0.05 * absf(sin(_t * 19.0)) * clampf(w.length() / 5.0, 0.0, 1.0)
	chariot.global_position = g(q, up)
	chariot.rotation = Vector3(0.02 * sin(_t * 23.0) * w.length() / 6.0, yaw, clampf(w.dot(Vector2(way.y, -way.x)) * 0.02, -0.18, 0.18))
	trixie.global_transform = chariot.global_transform.translated_local(Vector3(0, 0.36, 0.30))
	if delta > 0.0 and _hit_wait <= 0.0 and _t > 1.0:
		trixie.express(&"grin" if w.length() > 6.0 else &"smug")
	var side := Vector2(way.y, -way.x)
	var i := 0
	for a: Variant in [snips, snails]:
		if is_instance_valid(a):
			var s := -1.0 if i == 0 else 1.0
			var at := q + way * 1.75 + side * 0.42 * s
			a.global_position = g(at)
			a.rotation.y = lerp_angle(a.rotation.y, yaw, 0.4)
			a.clip(&"gallop" if _v.length() > 3.0 else (&"trot" if _v.length() > 0.8 else &"idle"))
		i += 1
	_lay_rod(_line_n, g(q + way * 2.25, 0.78), g(_p - _face * 0.25, _up + 0.95))
	if w.length() > 5.0 and int(_t * 7.0) != int((_t - delta) * 7.0):
		smash.dust(g(q - w.normalized() * 1.2, 0.15), 0.35)
	GroundCue.set_radius(_light, 2.9 * (1.0 + 0.08 * sin(_t * 6.0)))
	caster.clip(&"idle")


# --- 3. no magic at all -----------------------------------------------------------------------------------------------

## [what Twilight calls it, how long the smoke lasts, who goes where: [who, from, to]]. From and to: 0 and 1 the screens, 2, 3 the mark.
var tricks: Array[Dictionary] = []
var _who := {}
var _errands: Array[Dictionary] = []
var _carry: Array[Dictionary] = []
var _trick := 0
var _in_smoke := false
var _left_s := 0.0
var _whole := 1.0
var _try := 0
var _look_t := -1.0
var _all_good := false
var _potted := false


static func place(i: int) -> Vector2:
	match i:
		0, 1:
			return WINGS[i] + Vector2(0, 1.6)
		2:
			return MARK + Vector2(-0.95, 0)
		3:
			return MARK + Vector2(0.95, 0)
		4:
			return MARK
	return [Vector2(-76.2, -13.2), Vector2(-63.9, -14.6), Vector2(-68.0, -12.8), Vector2(-72.2, -13.6), Vector2(-65.6, -12.9)][i - 5]


## Who is there to do it with: {"apple": big, "apple_s": small, ..}, and out of that the tricks.
func cast_tricks(who: Dictionary) -> void:
	_who = who
	tricks.clear()
	var swap: Array = []
	if who.has("apple"):
		swap.append_array([["apple", 2, 0], ["apple_s", 0, 2]])
	if who.has("gem"):
		swap.append_array([["gem", 3, 1], ["gem_s", 1, 3]])
	if not swap.is_empty():
		tricks.append({"say": "An AGE spell.", "secs": 5.2 + 1.7 * (swap.size() / 2), "do": swap, "wow": "Nopony can DO an age spell!"})
	if who.has("dash"):
		tricks.append({"say": "Two Rainbow Dashes. No, three.", "secs": 5.6, "do": [["dash_1", 0, 2], ["dash_2", 1, 3]], "on": ["dash"], "wow": "THREE of her?!"})
	if who.has("band"):
		tricks.append({"say": "One pony. Ten instruments.", "secs": 7.6, "do": [["g0", 5, 4], ["g1", 6, 4], ["g2", 7, 4], ["g3", 8, 4], ["g4", 9, 4]], "on": ["band"], "wow": "...HOW?"})


func start_trick(i: int) -> void:
	_trick = i
	_try = 0
	_carry.clear()
	_errands.clear()
	_all_good = false
	_look_t = -1.0
	for a: Variant in _who.values():
		if is_instance_valid(a):
			a.visible = false
	for gd in _goods:
		(gd.n as Node3D).visible = false
	var tr := tricks[i]
	for row: Array in tr.do:
		var n: Node3D = _goods[int(String(row[0]).right(1))].n if String(row[0]).begins_with("g") and String(row[0]).length() == 2 else _who[row[0]]
		n.visible = true
		if n is StageActor:
			(n as StageActor).stop()
			(n as StageActor).clip(&"idle")
			(n as StageActor).face(n.global_position + Vector3(0, 0, -4))
		n.global_position = g(place(row[1]))
		n.scale = Vector3.ONE * float(n.get_meta(&"size", 1.0))
		_errands.append({"n": n, "from": row[1], "to": row[2], "done": false})
	for id: String in tr.get("on", []):
		var a: StageActor = _who[id]
		a.visible = true
		a.stop()
		a.clip(&"idle")
		a.global_position = g(place(4))
		a.face(g(LOOKS))
	for e in _errands:
		if e.n is StageActor:
			(e.n as StageActor).face(g(LOOKS))
	for s in screens:
		if is_instance_valid(s):
			s.visible = true
	trixie.visible = true
	trixie.stop()
	trixie.global_position = g(LOOKS)
	trixie.face(g(MARK))
	trixie.clip(&"idle")
	trixie.express(&"smug", 0.0)
	caster.visible = true
	caster.stop()
	caster.global_position = g(Vector2(-72.3, -17.0))
	caster.face(g(LOOKS))
	caster.express(&"cocky", 0.0)
	_p = place(0) + Vector2(0.9, -0.1)
	_face = Vector2(1, 0)
	_begin_part(TRICKS, "sneak", -9.0)
	_smoke_up(float(tr.secs))
	_line("%s Before the smoke goes!" % String(tr.say))
	_tricks(0.0)


func _smoke_up(secs: float) -> void:
	_in_smoke = true
	_pot(false)
	_whole = secs
	_left_s = secs
	_look_t = -1.0
	_smoke.visible = true
	hall("poof", 0.0)
	_kick(0.05)
	HornGlow.flare(caster)
	caster.clip(&"rear", 0.08)
	trixie.express(&"oh", 0.05)


func _tricks(delta: float) -> void:
	_legs(delta, SPEED * (0.86 if not _carry.is_empty() and _carry[0].n is StageActor else 1.0), T_ROOM, not _in_smoke)
	_draw_smoke()
	_fetch(delta)
	_mark_them()
	if _in_smoke:
		_left_s -= delta
		if _left_s < _whole - 0.9 and caster.anim != null and caster.anim.current_animation == &"rear":
			caster.clip(&"idle")
		if _left_s <= 0.0 or _done_all() and hidden():
			_clears()
	else:
		_look_t += delta
		if _look_t > (1.3 if _all_good else 1.9) + (1.0 if _potted else 0.0):
			if _all_good:
				done_tricks += 1
				_finish_part()
				return
			_try += 1
			_smoke_up(maxf(4.0, float(tricks[_trick].secs) * (0.75 if _try < 3 else 2.5)))
			if _try > 3:
				# (They have seen you try. They can walk.)
				_carry.clear()
				for e in _errands:
					if not e.done:
						_put_down(e)
			_line("Again!")
	_eye(g(Vector2(-70.0 + 0.45 * (_p.x + 70.0), -7.1), 4.5), g(Vector2(-70.0 + 0.30 * (_p.x + 70.0), -18.0), 1.15), delta)


## Behind a screen: she does not see you there.
func hidden() -> bool:
	return WINGS.any(func(a: Vector2) -> bool: return absf(_p.x - a.x) < 1.75 and _p.y > a.y + 0.5)


func _done_all() -> bool:
	return _errands.all(func(e: Dictionary) -> bool: return e.done)


func _clears() -> void:
	_in_smoke = false
	_smoke.visible = false
	_v = Vector2.ZERO
	_all_good = _done_all()
	_look_t = 0.0
	# (Whoever is on her way stops where she is, and smiles.)
	for e in _carry:
		if e.n is StageActor:
			(e.n as StageActor).clip(&"idle")
	if not hidden():
		seen += 1
		_pot(true)
	if _all_good:
		hall("tada", -4.0)
		trixie.express(&"oh", 0.0)
		trixie.clip(&"startle", 0.05)
		smash.burst(&"paper", g(MARK, 2.2), 26, Vector3(0, 4, 0), 5.0, 0.9)
		_line("")
	else:
		tries += 1
		hall("hm", -2.0)
		trixie.express(&"deadpan", 0.05)
		_line("...Trixie can SEE you.")


## A flower pot. On your head. Nopony is here.
var _pot_n: Node3D

func _pot(on: bool) -> void:
	_potted = on
	if on and _pot_n == null and _set != null:
		_pot_n = _own(&"flower_pot")
	if is_instance_valid(_pot_n):
		_pot_n.visible = on
		if on:
			_pot_n.global_position = g(_p, 1.95)
			_pot_n.scale = Vector3.ONE * 1.3
	else:
		_pot_n = null


func _fetch(delta: float) -> void:
	if not _in_smoke:
		return
	for e in _errands:
		if e.done or _carry.has(e):
			continue
		var thing := not e.n is StageActor
		if not thing and not _carry.is_empty():
			continue
		if Vector2(e.n.global_position.x, e.n.global_position.z).distance_to(_p) < 1.35:
			_carry.append(e)
			snd("pop", g(_p, 1.0), -3.0, 1.1 + 0.1 * _carry.size())
			if not thing:
				(e.n as StageActor).clip(&"trot")
				(e.n as StageActor).express(&"grin", 0.05)
	for i in range(_carry.size() - 1, -1, -1):
		var e := _carry[i]
		var n: Node3D = e.n
		if n is StageActor:
			var a := n as StageActor
			var heel := _p - _face * 1.15
			var at := Vector2(n.global_position.x, n.global_position.z).lerp(heel, 1.0 - exp(-9.0 * delta))
			a.global_position = g(at)
			var to := _p - at
			if to.length() > 0.3:
				a.rotation.y = lerp_angle(a.rotation.y, atan2(-to.x, -to.y), 1.0 - exp(-12.0 * delta))
		else:
			n.global_position = g(_p, 1.45 + 0.42 * i)
			n.scale = Vector3.ONE * 0.7
			n.rotation.y = _t * 1.5 + i
		if _p.distance_to(place(e.to)) < 1.5:
			_put_down(e)


func _put_down(e: Dictionary) -> void:
	e.done = true
	_carry.erase(e)
	var n: Node3D = e.n
	if n is StageActor:
		n.global_position = g(place(e.to))
		(n as StageActor).clip(&"idle")
		(n as StageActor).face(g(LOOKS))
		(n as StageActor).express(&"happy", 0.05)
	else:
		_play_it(n)
	snd("boing", g(_p, 1.0), -6.0, 1.5)


## On her: where it goes on a pony (world/swarm.gd's band).
func _play_it(n: Node3D) -> void:
	var a: StageActor = _who.get("band")
	var i := 0
	for k in _goods.size():
		if _goods[k].n == n:
			i = k
	var at: Vector3 = [Vector3(0, 1.35, 0.42), Vector3(0, 1.28, -0.62), Vector3(-0.42, 0.95, -0.1), Vector3(0, 0.72, -0.62), Vector3(0, 0.85, -0.1)][i]
	n.scale = Vector3.ONE
	n.rotation = Vector3.ZERO
	if a != null:
		n.global_transform = Transform3D(a.global_basis.orthonormalized() * Basis(Vector3.UP, PI) * (Basis.from_euler(Vector3(0, PI * 0.5, 0.5)) if i == 2 else Basis.IDENTITY), a.global_transform * at)


func _mark_them() -> void:
	var i := 0
	for r_ in _rings:
		r_.visible = false
	if not _in_smoke:
		return
	for e in _errands:
		if e.done or i >= _rings.size():
			continue
		var r_ := _rings[i]
		i += 1
		r_.visible = true
		var mine := _carry.has(e)
		r_.global_position = g(place(e.to)) if mine else (e.n as Node3D).global_position
		GroundCue.set_color(r_, Color(0.55, 1.0, 0.6) if mine else Color(1.0, 0.85, 0.35))
		GroundCue.set_radius(r_, (1.25 if mine else 0.95) * (1.0 + 0.08 * sin(_t * 8.0)))
	if i == 0 and i < _rings.size():
		# All of it done: now you.
		var near := 0 if _p.distance_to(place(0)) < _p.distance_to(place(1)) else 1
		_rings[0].visible = true
		_rings[0].global_position = g(place(near))
		GroundCue.set_color(_rings[0], Color(0.55, 1.0, 0.6))
		GroundCue.set_radius(_rings[0], 1.3 * (1.0 + 0.1 * sin(_t * 10.0)))


## A bank of it between her and them. It sinks as it goes: that is the clock.
func _draw_smoke() -> void:
	if not _smoke.visible:
		return
	var k := clampf(_left_s / _whole, 0.0, 1.0)
	var in_ := clampf((_whole - _left_s) / 0.3, 0.05, 1.0)
	var m := _smoke.multimesh
	for i in m.instance_count:
		var row := i % 2
		var x := -8.6 + 17.2 * (i / 2) / 16.0
		var s := (0.75 + 0.18 * sin(_t * 2.6 + i * 1.7)) * lerpf(0.30, 1.0, k) * in_
		m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s * 1.15, s, s)), Vector3(x + 0.3 * sin(_t + i), s * 0.6 + row * 1.0 * k * in_, 0.25 * sin(i * 2.1))))


# --- the shots ------------------------------------------------------------------------------------------------------------

func _until_over(begin: Callable, fov: float, words: String) -> Dictionary:
	return {"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": fov, "dof_amount": 0.0, "sets": false,
		"until": func() -> bool: return over, "caption": words, "call": func() -> void:
			# (The bars are for watching.)
			Cinematic.shared(get_tree()).call("_bars", 0.0)
			begin.call()}


func shot_spells() -> Dictionary:
	return _until_over(start_spells, 46.0, "%s  buck it back" % key(&"interact"))


func shot_haul() -> Dictionary:
	return _until_over(start_haul, 46.0, "")


func shot_trick(i: int) -> Dictionary:
	return _until_over(start_trick.bind(i), 44.0, "")


# --- how she looks at you with it on ----------------------------------------------------------------------------------------

## Red eyes, and her own again.
static func red_eyes(a: StageActor, on := true) -> void:
	if a == null or not is_instance_valid(a) or a.body == null or bool(a.get_meta(&"red_eyes", false)) == on:
		return
	a.set_meta(&"red_eyes", on)
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var key_ := StringName("own_iris_%d" % i)
			if on:
				var m := mi.get_active_material(i) as ShaderMaterial
				if m == null or m.shader != PonyFace.EYE_SHADER:
					continue
				mi.set_meta(key_, mi.get_surface_override_material(i))
				var h := (preload("res://systems/same_paint.gd")).of(m)
				h.set_shader_parameter(&"iris", Color(1.0, 0.04, 0.10))
				h.set_shader_parameter(&"recolor", true)
				h.set_shader_parameter(&"highlight_boost", 0.7)
				mi.set_surface_override_material(i, h)
			elif mi.has_meta(key_):
				mi.set_surface_override_material(i, mi.get_meta(key_))
				mi.remove_meta(key_)
