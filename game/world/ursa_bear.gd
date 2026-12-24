extends Node3D
## THE URSA MINOR'S BODY (docs/SHOW_MOMENTS.md 1; the model: tools/blender_props/build_ursa.py). She faces +z.
##
## NO CLIPS: a clip would put a paw through a house. Whoever runs her moves this node and calls act() every frame:
## her feet stay where they were put till the rest of her has gone too far, then the farthest is lifted, carried
## over and put down where there is room (world/open_ground.gd). Everything else is a POSE, a handful of angles
## she goes over to at her own weight: stand, rear, sit, sleep, hang, and the head, jaw and lids on top of it.
##
## landed(paw, at, force): a paw came down. The one who runs her makes the noise, the dust and the shake.

signal landed(paw: int, at: Vector3, force: float)

const OpenGround := preload("res://world/open_ground.gd")
const MODEL := "res://assets/models/ursa/ursa_minor.glb"
## Her mother: the same bones.
const MAJOR := "res://assets/models/ursa/ursa_major.glb"
const SHADER := preload("res://shaders/ursa.gdshader")
enum { FL, FR, BL, BR }
const LIMBS: Array = [["ArmAL", "ArmBL", "HandL", "Chest"], ["ArmAR", "ArmBR", "HandR", "Chest"],
	["LegAL", "LegBL", "FootL", "Hips"], ["LegAR", "LegBR", "FootR", "Hips"]]
## Where each joint is as she stands (build_ursa.py's BONES).
const AT := {"Hips": Vector3(0, 5.0, -1.6), "Chest": Vector3(0, 5.4, 0.2), "Neck": Vector3(0, 6.6, 3.1), "Head": Vector3(0, 7.5, 4.5),
	"Jaw": Vector3(0, 6.75, 6.0), "Tail": Vector3(0, 5.9, -4.1), "EarL": Vector3(1.65, 9.35, 5.4), "EarR": Vector3(-1.65, 9.35, 5.4),
	"LidL": Vector3(1.0, 8.3, 7.15), "LidR": Vector3(-1.0, 8.3, 7.15)}
const JOINTS: Array = [[Vector3(1.95, 5.0, 2.5), Vector3(2.15, 2.9, 2.2), Vector3(2.15, 0.95, 2.75)],
	[Vector3(-1.95, 5.0, 2.5), Vector3(-2.15, 2.9, 2.2), Vector3(-2.15, 0.95, 2.75)],
	[Vector3(1.95, 4.6, -2.6), Vector3(2.15, 2.7, -2.0), Vector3(2.15, 0.95, -2.75)],
	[Vector3(-1.95, 4.6, -2.6), Vector3(-2.15, 2.7, -2.0), Vector3(-2.15, 0.95, -2.75)]]
const PIVOT := Vector3(0, 5.3, 0)
## The wrist, over the ground she stands on.
const SOLE := 0.95
const BROW := Vector3(0, 9.4, 7.6)
const MOUTH := Vector3(0, 7.0, 8.3)
const STRETCH := 1.32
## As near as this to a wall she will not put a paw, if there is anywhere else.
const ROOM := 1.5

## off: how far her middle is moved; body: how it is turned (x tips her back for less than 0), then chest, neck
## and head on top. arms/legs: where her wrists are in her own measure, or absent: on the ground, walking.
const POSES := {
	&"stand": {},
	&"low": {"off": Vector3(0, -1.0, 0.3), "body": Vector3(0.10, 0, 0), "neck": Vector3(-0.12, 0, 0)},
	&"sniff": {"off": Vector3(0, -1.5, 0.6), "body": Vector3(0.24, 0, 0), "chest": Vector3(0.12, 0, 0), "neck": Vector3(0.42, 0, 0), "head": Vector3(-0.30, 0, 0)},
	# Down to somepony small, and her nose clear of the stones.
	&"nose": {"off": Vector3(0, -1.1, 0.5), "body": Vector3(0.18, 0, 0), "chest": Vector3(0.08, 0, 0), "neck": Vector3(0.30, 0, 0), "head": Vector3(-0.30, 0, 0)},
	&"rear": {"off": Vector3(0, 1.0, -1.2), "body": Vector3(-0.92, 0, 0), "neck": Vector3(0.45, 0, 0), "head": Vector3(0.36, 0, 0),
		"arms": [Vector3(3.2, 9.6, 2.6), Vector3(-3.2, 9.6, 2.6)], "hand": Vector3(-1.1, 0, 0)},
	&"sit": {"off": Vector3(0, -0.55, 0), "body": Vector3(-0.98, 0, 0), "chest": Vector3(0.10, 0, 0), "neck": Vector3(0.50, 0, 0), "head": Vector3(0.42, 0, 0),
		"arms": [Vector3(2.5, 4.6, 4.2), Vector3(-2.5, 4.6, 4.2)], "hand": Vector3(-0.5, 0, 0),
		"legs": [Vector3(2.9, 1.25, 1.9), Vector3(-2.9, 1.25, 1.9)], "foot": Vector3(-1.25, 0, 0)},
	&"bottle": {"off": Vector3(0, -0.55, 0), "body": Vector3(-1.08, 0, 0), "chest": Vector3(0.05, 0, 0), "neck": Vector3(0.36, 0, 0), "head": Vector3(0.26, 0, 0),
		"arms": [Vector3(1.75, 7.0, 5.4), Vector3(-1.75, 7.0, 5.4)], "hand": Vector3(-1.35, 0, 0),
		"legs": [Vector3(2.9, 1.25, 1.9), Vector3(-2.9, 1.25, 1.9)], "foot": Vector3(-1.25, 0, 0)},
	&"sleep": {"off": Vector3(0, -2.85, 0), "body": Vector3(0.03, 0, 0.06), "chest": Vector3(0.10, 0, 0), "neck": Vector3(0.50, 0, 0.12), "head": Vector3(0.12, 0.25, 0.16),
		"arms": [Vector3(2.3, 0.85, 5.0), Vector3(-2.0, 0.85, 5.3)], "hand": Vector3(0, 0, 0),
		"legs": [Vector3(3.5, 0.9, -1.4), Vector3(-3.5, 0.9, -1.4)], "foot": Vector3(0, 0, 0)},
	# Somepony has just gone between her legs.
	&"under": {"off": Vector3(0, 0.55, -0.5), "body": Vector3(0.42, 0, 0), "chest": Vector3(0.5, 0, 0), "neck": Vector3(1.15, 0, 0), "head": Vector3(0.95, 0, 0)},
	&"hang": {"off": Vector3.ZERO, "body": Vector3(-0.75, 0, 0), "chest": Vector3(0.35, 0, 0), "neck": Vector3(0.75, 0, 0), "head": Vector3(0.55, 0, 0.1),
		"arms": [Vector3(1.6, 3.6, 4.6), Vector3(-1.6, 3.4, 4.4)], "hand": Vector3(0.9, 0, 0),
		"legs": [Vector3(1.9, 0.4, -0.4), Vector3(-1.9, 0.2, -0.6)], "foot": Vector3(0.9, 0, 0)},
}

## The ground under a point (world/rnl_world.gd height_at), or level.
var ground := Callable()
## Steps no wall stands in the way of; false out where the town's map does not go.
var picky := true
var pose := &"stand"
## How quickly she goes over to a pose, per second.
var haste := 3.0
## On top of the pose: where she looks (yaw, pitch), her roll (rocked), jaw, lids, ears back, a breath.
var look := Vector2.ZERO
var roll := 0.0
var jaw := 0.0
var lids := 0.0
var ears := 0.0
var breath := 0.0
## Chewed by her: the jaw goes by itself.
var drinking := false
var velocity := Vector3.ZERO
var mat: ShaderMaterial
var glow: OmniLight3D

var _sk: Skeleton3D
var _rest: Array[Transform3D] = []
var _bone := {}
var _now := {}
var _feet: Array[Dictionary] = []
var _d := {}
var _t := 0.0
var _last := Vector3.INF
var _jaw := 0.0
var _lid := 0.0
var _look := Vector2.ZERO
var _hold := 0.0
static var _flat: Dictionary = {}


static func make(stars := 62.0, major := false) -> Node3D:
	var b: Node3D = (load("res://world/ursa_bear.gd") as GDScript).new()
	b.call("_build", stars, major)
	return b


static func _flat_of(id: String, c: Color, glows: float) -> StandardMaterial3D:
	var key := id + c.to_html()
	if not _flat.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		if glows > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glows
		_flat[key] = m
	return _flat[key]


func _build(stars: float, major := false) -> void:
	name = "Ursa"
	var n := (load(MAJOR if major else MODEL) as PackedScene).instantiate() as Node3D
	add_child(n)
	_sk = n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"grain", stars)
	if major:
		for c: Array in [[&"low", "2a1238"], [&"mid", "42205a"], [&"high", "553072"], [&"rim_color", "b45ad6"], [&"star_color", "f3c8ff"]]:
			mat.set_shader_parameter(c[0], Color(String(c[1])))
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 8.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			var id := String(src.resource_name) if src != null else "m_ursa"
			if id.begins_with("m_ursa"):
				mi.set_surface_override_material(i, mat)
			else:
				mi.set_surface_override_material(i, _flat_of(id, src.albedo_color, 1.6 if id == "m_star" or id == "m_burst" else 0.0))
	for i in _sk.get_bone_count():
		_rest.append(_sk.get_bone_global_rest(i))
		_bone[_sk.get_bone_name(i)] = i
	for i in 4:
		_feet.append({"at": (JOINTS[i][2] as Vector3), "from": Vector3.ZERO, "to": Vector3.ZERO, "t": -1.0, "len": 1.0, "high": 1.0, "slam": false, "k": 0.0, "was": JOINTS[i][2], "force": 1.0})
	_now = _full(&"stand")


## A night light of her own, on the grass round her.
func light_up(energy := 1.6, reach := 17.0) -> void:
	glow = OmniLight3D.new()
	glow.light_color = Color(0.42, 0.66, 1.0)
	glow.light_energy = energy
	glow.omni_range = reach
	glow.omni_attenuation = 1.1
	glow.shadow_enabled = false
	add_child(glow)
	glow.position = Vector3(0, 7.0, 4.0)


static func _full(id: StringName) -> Dictionary:
	var p: Dictionary = POSES[id]
	return {"off": p.get("off", Vector3.ZERO), "body": p.get("body", Vector3.ZERO), "chest": p.get("chest", Vector3.ZERO), "neck": p.get("neck", Vector3.ZERO),
		"head": p.get("head", Vector3.ZERO), "hand": p.get("hand", Vector3.ZERO), "foot": p.get("foot", Vector3.ZERO)}


func _g(x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else global_position.y


## All four under her, now, in this pose: a cut.
func stand_at(at: Vector3, yaw: float, p := &"stand") -> void:
	global_position = at
	rotation = Vector3(0, yaw, 0)
	pose = p
	_now = _full(p)
	velocity = Vector3.ZERO
	_last = at
	_look = look
	_jaw = jaw
	_lid = lids
	for i in 4:
		var w := _home(i, Vector3.ZERO)
		_feet[i].t = -1.0
		_feet[i].at = w
		_feet[i].k = 1.0 if _own(i) != null else 0.0
	act(0.0)


func _own(i: int) -> Variant:
	var p: Dictionary = POSES[pose]
	return p["arms"][i] if i < 2 and p.has("arms") else p["legs"][i - 2] if i >= 2 and p.has("legs") else null


## Where the i-th foot belongs under her, `ahead` of that, and beside whatever stands there.
func _home(i: int, ahead: Vector3) -> Vector3:
	var s := scale.x
	var p := global_position + global_basis.orthonormalized() * ((JOINTS[i][2] as Vector3) * Vector3(1, 0, 1) * s) + ahead
	return _firm(p)


func _firm(p: Vector3) -> Vector3:
	if picky and OpenGround.room(p.x, p.z) < ROOM:
		var best := p
		var score := OpenGround.room(p.x, p.z)
		for r: float in [1.0, 2.0, 3.0]:
			for k in 8:
				var q := p + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * r
				var v := minf(OpenGround.room(q.x, q.z), ROOM) - r * 0.18
				if v > score:
					score = v
					best = q
		p = best
	p.y = _g(p.x, p.z) + SOLE * scale.x
	return p


func lifted(i: int) -> bool:
	return float(_feet[i].t) >= 0.0


func paw_at(i: int) -> Vector3:
	return _feet[i].at


## Paw `i` up, held over `at`, and down on it `secs` from now.
func slam(i: int, at: Vector3, secs: float, force := 1.6) -> void:
	var f := _feet[i]
	f.from = f.at
	f.to = Vector3(at.x, _g(at.x, at.z) + SOLE * scale.x, at.z)
	f.t = 0.0
	f.len = maxf(secs, 0.05)
	f.slam = true
	f.force = force


## The slam that is under way comes down there instead.
func slam_to(i: int, at: Vector3) -> void:
	if _feet[i].slam:
		_feet[i].to = Vector3(at.x, _g(at.x, at.z) + SOLE * scale.x, at.z)


func slamming() -> bool:
	return _feet.any(func(f: Dictionary) -> bool: return bool(f.slam))


func _step(i: int, speed: float) -> void:
	var f := _feet[i]
	f.from = f.at
	f.len = clampf(0.86 - speed * 0.075, 0.36, 0.86)
	f.to = _home(i, velocity * (float(f.len) * 1.45))
	f.t = 0.0
	f.slam = false
	f.high = 1.15 + minf(speed * 0.12, 0.8)
	f.force = 0.55 + minf(speed * 0.07, 0.5)


func _walk(delta: float) -> void:
	var speed := velocity.length()
	var s := scale.x
	for i in 4:
		var f := _feet[i]
		if float(f.t) < 0.0:
			continue
		f.t = float(f.t) + delta
		var u := clampf(float(f.t) / float(f.len), 0.0, 1.0)
		var from: Vector3 = f.from
		var to: Vector3 = f.to
		if bool(f.slam):
			# Up and over it, held there, and down like a dropped piano.
			var over := smoothstep(0.0, 0.62, u)
			var y := lerpf(from.y, to.y + 4.6 * s, smoothstep(0.0, 0.5, u))
			if u > 0.84:
				y = lerpf(to.y + 4.6 * s, to.y, pow((u - 0.84) / 0.16, 1.7))
			f.at = Vector3(lerpf(from.x, to.x, over), y, lerpf(from.z, to.z, over))
		else:
			var k := u * u * (3.0 - 2.0 * u)
			f.at = from.lerp(to, k) + Vector3(0, sin(PI * pow(u, 0.8)) * float(f.high) * s, 0)
		if u >= 1.0:
			f.at = to
			f.t = -1.0
			f.slam = false
			if _own(i) == null:
				landed.emit(i, to - Vector3(0, SOLE * s, 0), float(f.force))
	# The one most left behind goes next: never both arms, never both legs, never three.
	var up := 0
	for i in 4:
		up += int(lifted(i))
	if up >= 2:
		return
	var worst := -1
	var far := (0.55 + speed * 0.16) * s
	for i in 4:
		if lifted(i) or lifted(i ^ 1) or _own(i) != null:
			continue
		var want := global_position + global_basis.orthonormalized() * ((JOINTS[i][2] as Vector3) * Vector3(1, 0, 1) * s) + velocity * 0.1
		var d := Vector2(want.x - _feet[i].at.x, want.z - _feet[i].at.z).length()
		if d > far:
			far = d
			worst = i
	if worst >= 0:
		_step(worst, speed / maxf(s, 0.01))


## Once a frame, after she has been moved.
func act(delta: float) -> void:
	_t += delta
	if _last == Vector3.INF:
		_last = global_position
	if delta > 0.0:
		var v := (global_position - _last) / delta
		v.y = 0.0
		velocity = velocity.lerp(v.limit_length(14.0 * scale.x), 1.0 - exp(-delta * 8.0))
	_last = global_position
	_walk(delta)
	var k := 1.0 - exp(-delta * haste)
	var goal := _full(pose)
	for id: String in goal:
		_now[id] = (_now[id] as Vector3).lerp(goal[id], k)
	_look = _look.lerp(look, 1.0 - exp(-delta * 4.0))
	_jaw = lerpf(_jaw, (0.32 + 0.22 * sin(_t * 7.0)) if drinking else jaw, 1.0 - exp(-delta * 9.0))
	_lid = lerpf(_lid, lids, 1.0 - exp(-delta * 5.0))
	_pose_bones(delta)


func _turn(at: Vector3, r: Vector3) -> Transform3D:
	var b := Basis.from_euler(r)
	return Transform3D(b, at - b * at)


## A bone's own move from how she stands: `to` in her measure.
func _seg(a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, hint: Basis) -> Transform3D:
	var was := (hint * (b0 - a0)).normalized()
	var now := (b - a).normalized()
	var r := Basis(Quaternion(was, now)) * hint if was.dot(now) > -0.999 else hint
	return Transform3D(r, a - r * a0)


func _pose_bones(delta: float) -> void:
	var speed := velocity.length() / maxf(scale.x, 0.01)
	var inv := global_transform.affine_inverse()
	# Her weight: she sinks as she goes, sways to the side that is down, and heaves with each breath.
	var sway := 0.0
	var heave := 0.0
	for i in 4:
		if lifted(i) and _own(i) == null:
			var u := clampf(float(_feet[i].t) / float(_feet[i].len), 0.0, 1.0)
			sway += sin(PI * u) * (1.0 if i % 2 == 0 else -1.0)
			heave += sin(PI * u)
	var br := sin(_t * 1.5) * breath
	var off: Vector3 = _now.off + Vector3(-sway * 0.22, -0.065 * minf(speed, 7.0) + 0.16 * heave + 0.10 * br, 0)
	var turn: Vector3 = _now.body
	var lift := 0.0
	for i in 2:
		if bool(_feet[i].slam):
			var u := clampf(float(_feet[i].t) / float(_feet[i].len), 0.0, 1.0)
			lift = smoothstep(0.0, 0.6, u) * (1.0 - smoothstep(0.86, 1.0, u))
	_hold = lerpf(_hold, lift, 1.0 - exp(-delta * 12.0)) if delta > 0.0 else lift
	turn += Vector3(-0.30 * _hold, 0, 0)
	off.y += 0.5 * _hold
	var about := Vector3(0, 1.2, -1.0)
	var rocked := _turn(about, Vector3(0, 0, roll))
	var body := rocked * Transform3D(Basis.IDENTITY, off) * _turn(PIVOT, turn + Vector3(0, 0, sway * 0.045))
	_d["Root"] = Transform3D.IDENTITY
	_d["Hips"] = body * _turn(AT.Hips, Vector3(0, 0, -sway * 0.04))
	_d["Chest"] = body * _turn(AT.Chest, _now.chest + Vector3(0, 0, sway * 0.03))
	_d["Neck"] = _d.Chest * _turn(AT.Neck, _now.neck + Vector3(_look.y * 0.45, _look.x * 0.5, 0))
	_d["Head"] = _d.Neck * _turn(AT.Head, _now.head + Vector3(_look.y * 0.55 + 0.03 * br, _look.x * 0.5, -roll * 0.5))
	_d["Jaw"] = _d.Head * _turn(AT.Jaw, Vector3(_jaw * 0.62, 0, 0))
	_d["Tail"] = _d.Hips * _turn(AT.Tail, Vector3(0, 0.35 * sin(_t * 3.1) * minf(1.0, 0.25 + speed * 0.2), 0))
	for s: String in ["L", "R"]:
		_d["Ear" + s] = _d.Head * _turn(AT["Ear" + s], Vector3(-0.55 * ears, 0, (0.10 * sin(_t * 1.9 + (0.0 if s == "L" else 2.0))) * (1.0 - ears)))
		_d["Lid" + s] = _d.Head * _turn(AT["Lid" + s], Vector3(1.98 * _lid, 0, 0))
	for i in 4:
		_limb(i, inv, delta)
	for b: String in _d:
		var id: int = _bone[b]
		var par := _sk.get_bone_parent(id)
		var me: Transform3D = (_d[b] as Transform3D) * _rest[id]
		_sk.set_bone_pose(id, me if par < 0 else ((_d[_sk.get_bone_name(par)] as Transform3D) * _rest[par]).affine_inverse() * me)


## Shoulder to wrist: two bones and a bend, stretched a little where she has to.
func _limb(i: int, inv: Transform3D, delta: float) -> void:
	var f := _feet[i]
	var own: Variant = _own(i)
	f.k = lerpf(float(f.k), 1.0 if own != null else 0.0, 1.0 - exp(-delta * haste * 1.6)) if delta > 0.0 else (1.0 if own != null else 0.0)
	if own != null:
		f.was = own if delta <= 0.0 else (f.was as Vector3).lerp(own, 1.0 - exp(-delta * haste * 1.6))
		if float(f.t) < 0.0:
			# Whatever she does with it, it is under her when she puts it down.
			f.at = _home(i, Vector3.ZERO)
	var by: Transform3D = _d[LIMBS[i][3]]
	var a := by * (JOINTS[i][0] as Vector3)
	var rocked := _turn(Vector3(0, 1.2, -1.0), Vector3(0, 0, roll))
	var w := (inv * (f.at as Vector3)).lerp(rocked * (f.was as Vector3), float(f.k))
	var l1 := (JOINTS[i][0] as Vector3).distance_to(JOINTS[i][1])
	var l2 := (JOINTS[i][1] as Vector3).distance_to(JOINTS[i][2])
	var line := w - a
	var far := line.length()
	var most := (l1 + l2) * (1.6 if bool(f.slam) else STRETCH)
	if far > most:
		w = a + line / far * most
		line = w - a
		far = most
	var pull := maxf(1.0, far / ((l1 + l2) * 0.985))
	l1 *= pull
	l2 *= pull
	far = maxf(far, absf(l1 - l2) + 0.05)
	var dir := line / maxf(line.length(), 0.001)
	var c := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	# Reaching up or out, her elbow hangs; on the ground it is behind her.
	var hung := clampf(dir.y * 1.2 + 1.0, 0.0, 1.0)
	var pole := by.basis * (Vector3((0.12 + 0.5 * hung) * signf((JOINTS[i][0] as Vector3).x), -1.4 * hung, -1.0 + 0.8 * hung) if i < 2 else Vector3(0.35 * signf((JOINTS[i][0] as Vector3).x), 0.2, 1))
	pole = (pole - dir * pole.dot(dir)).normalized()
	var e := a + dir * l1 * c + pole * l1 * sqrt(maxf(0.0, 1.0 - c * c))
	var names: Array = LIMBS[i]
	var hint := by.basis.orthonormalized()
	_d[names[0]] = _seg(JOINTS[i][0], JOINTS[i][1], a, e, hint)
	_d[names[1]] = _seg(JOINTS[i][1], JOINTS[i][2], e, w, hint)
	var r: Vector3 = _now.hand if i < 2 else _now.foot
	var tip := 0.0
	if lifted(i) and own == null:
		var u := clampf(float(f.t) / float(f.len), 0.0, 1.0)
		# The toes hang as she lifts it, and come up before it lands.
		tip = 0.6 * sin(PI * u) * (1.0 - u) * 1.6 - (0.45 * smoothstep(0.55, 0.8, u) * (1.0 - smoothstep(0.88, 1.0, u)) if bool(f.slam) else 0.0)
	var hb := Basis.from_euler(Vector3(r.x * float(f.k) + tip, 0, roll * float(f.k)))
	_d[names[2]] = Transform3D(hb, w - hb * (JOINTS[i][2] as Vector3))


# --- where things on her are, in the world -----------------------------------------------------------

func on_head(at: Vector3) -> Vector3:
	return global_transform * ((_d.get("Head", Transform3D.IDENTITY) as Transform3D) * at)


func brow() -> Vector3:
	return on_head(BROW)


func mouth() -> Vector3:
	return on_head(MOUTH)


## Where her mother picks her up.
func scruff() -> Vector3:
	return global_transform * ((_d.get("Chest", Transform3D.IDENTITY) as Transform3D) * Vector3(0, 7.9, 2.0))


## Between her two front paws.
func grip() -> Vector3:
	return global_transform * (((_d.get("HandL", Transform3D.IDENTITY) as Transform3D) * (JOINTS[0][2] as Vector3)
		+ (_d.get("HandR", Transform3D.IDENTITY) as Transform3D) * (JOINTS[1][2] as Vector3)) * 0.5)


func head_xf() -> Transform3D:
	return global_transform * (_d.get("Head", Transform3D.IDENTITY) as Transform3D)


## Turn her head to a point (as far as it goes).
func look_to(p: Vector3) -> void:
	var l := global_transform.affine_inverse() * p - Vector3(0, 7.8, 4.5)
	look = Vector2(clampf(atan2(l.x, maxf(l.z, 0.01)), -1.1, 1.1), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -0.7, 0.95))


func dims(k: float) -> void:
	mat.set_shader_parameter(&"dim", k)


## For a look at her without a picture (scenes/test/ursa_dump.gd).
func moves() -> Dictionary:
	return _d
