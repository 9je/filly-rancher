extends SceneTree
## THE GAITS ARE DRAWN HERE (2026-12-24, "make sure the walking and running animation stays show style accurate").
## Every hoof is given a path and every leg is bent to follow it, so a hoof on the ground goes back under her at
## exactly the speed Gait.CLIPS says. One set per kind of legs, and one each for those who move like nopony else
## (GaitClips.STYLES). Written to data/gaits/, worn by systems/gait_clips.gd. Run it again after changing anything here or in
## Gait.CLIPS:  tools/bin/godot --headless --audio-driver Dummy --path game -s res://scenes/test/bake_gaits.gd
##
## Skeleton space: she faces +Z, up is +Y. t runs 0..1 over a stride; the left fore lands at 0 in every gait, so
## that one gait can take over from another mid stride.
const GaitScript := preload("res://systems/gait.gd")
const GaitClips := preload("res://systems/gait_clips.gd")
const Retarget := preload("res://systems/retarget.gd")
const FRAMES := 24
const LEGS := [
	["LeftShoulder", "LeftForearm", "LeftHand", "LeftBall", "IK_FrontHoof.L"],
	["RightShoulder", "RightForearm", "RightHand", "RightBall", "IK_FrontHoof.R"],
	["LeftLeg1", "LeftLeg2", "LeftFoot", "", "IK_RearHoof.L"],
	["RightLeg1", "RightLeg2", "RightFoot", "", "IK_RearHoof.R"],
]
const LEGS_SIX := [
	["DEF_FrontUpperLeg.L", "DEF_LowerFrontLeg.L", "DEF_FrontHoof.L", "", "IK_FrontHoof.L"],
	["DEF_FrontUpperLeg.R", "DEF_LowerFrontLeg.R", "DEF_FrontHoof.R", "", "IK_FrontHoof.R"],
	["DEF_RearUpperLeg.L", "DEF_RearLowerLeg.L", "DEF_RearHoof.L", "", "IK_RearHoof.L"],
	["DEF_RearUpperLeg.R", "DEF_RearLowerLeg.R", "DEF_RearHoof.R", "", "IK_RearHoof.R"],
]
## When each hoof lands: left fore, right fore, left hind, right hind.
## `fore` and `hind`: the hoof in the air, [share of the swing, how far past the end of its step, height, how far the hoof
## is folded back (degrees)]: left behind, folded under, reaching ahead. `bob` twice a stride, `once` once (peak at `top`),
## `pitch` the rocking (nose highest at `up`), `rock` the small one twice a stride, `roll` her weight from side to side,
## `nod` her head's own, twice a stride (once in a gallop).
const GAITS := {
	&"amble": {"land": [0.0, 0.5, 0.75, 0.25], "down": 0.035, "bob": 0.013, "peak": 0.32, "rock": 1.3, "roll": 2.0, "nod": 4.0, "twice": true,
		"fore": [[0.20, 0.03, 0.06, 44.0], [0.50, 0.0, 0.14, 70.0], [0.80, 0.05, 0.08, 18.0]],
		"hind": [[0.20, 0.03, 0.05, 36.0], [0.52, 0.0, 0.10, 42.0], [0.82, 0.03, 0.04, 8.0]]},
	&"walk": {"land": [0.0, 0.5, 0.75, 0.25], "down": 0.045, "bob": 0.017, "peak": 0.30, "rock": 1.6, "roll": 2.2, "nod": 5.0, "twice": true,
		"fore": [[0.20, 0.05, 0.07, 48.0], [0.50, 0.0, 0.17, 78.0], [0.80, 0.07, 0.09, 18.0]],
		"hind": [[0.20, 0.04, 0.06, 40.0], [0.52, 0.0, 0.12, 46.0], [0.82, 0.04, 0.05, 8.0]]},
	&"trot": {"land": [0.0, 0.5, 0.5, 0.0], "down": 0.055, "bob": 0.030, "peak": -1.0, "rock": 2.0, "roll": 1.2, "nod": 4.5, "twice": true,
		"fore": [[0.16, 0.09, 0.09, 50.0], [0.46, 0.0, 0.24, 88.0], [0.78, 0.09, 0.14, 22.0]],
		"hind": [[0.16, 0.09, 0.09, 48.0], [0.48, 0.0, 0.17, 55.0], [0.80, 0.05, 0.07, 8.0]]},
	&"fast_trot": {"land": [0.0, 0.5, 0.5, 0.0], "down": 0.065, "bob": 0.040, "peak": -1.0, "rock": 2.4, "roll": 1.0, "nod": 5.0, "twice": true,
		"fore": [[0.15, 0.16, 0.12, 55.0], [0.45, 0.0, 0.28, 92.0], [0.76, 0.15, 0.19, 20.0]],
		"hind": [[0.15, 0.17, 0.13, 58.0], [0.47, 0.0, 0.19, 58.0], [0.79, 0.08, 0.09, 6.0]]},
	&"gallop": {"land": [0.0, 0.89, 0.53, 0.44], "down": 0.065, "bob": 0.020, "peak": 0.30, "once": 0.022, "top": 0.80, "pitch": 6.5, "up": 0.72, "rock": 0.0, "nod": 4.0,
		"fore": [[0.16, 0.14, 0.13, 62.0], [0.44, 0.02, 0.24, 96.0], [0.78, 0.16, 0.20, 14.0]],
		"hind": [[0.16, 0.18, 0.16, 62.0], [0.50, 0.0, 0.18, 56.0], [0.82, 0.08, 0.07, 4.0]]},
	&"sprint": {"land": [0.0, 0.92, 0.50, 0.42], "down": 0.075, "bob": 0.030, "peak": 0.30, "once": 0.032, "top": 0.80, "pitch": 8.5, "up": 0.72, "rock": 0.0, "nod": 5.0,
		"fore": [[0.15, 0.24, 0.17, 66.0], [0.44, 0.0, 0.26, 100.0], [0.76, 0.31, 0.29, 2.0]],
		"hind": [[0.17, 0.38, 0.27, 74.0], [0.50, 0.0, 0.20, 58.0], [0.82, 0.11, 0.08, 0.0]]},
}
## Where under her each pair steps, from the shoulder or the hip.
const UNDER := [-0.075, -0.095]
## The hoof on the ground: the leg leans ahead as it lands and folds as it leaves (degrees).
const LEAN := [[-12.0, 26.0], [-5.0, 34.0]]

var sk: Skeleton3D
var rest: Array[Transform3D] = []
var legs: Array = []
var belly := -1
var heads: Array = []
var neck := -1
var floor_y := 0.0
var missed := 0.0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GaitClips.DIR))
	for style: String in GaitClips.sets():
		_bake(style)
	print("GAITS_OK")
	quit()


func _bake(style: String) -> void:
	var how: Dictionary = GaitClips.SETS[style]
	var body: Node3D = (load("res://assets/converted/ponies/%s.glb" % how.model) as PackedScene).instantiate()
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	_learn()
	var lib := AnimationLibrary.new()
	missed = 0.0
	for gait: StringName in GAITS:
		var g: Dictionary = (GAITS[gait] as Dictionary).duplicate(true)
		_flavor(g, how.get("move", {}))
		lib.add_animation(gait, _stride(gait, g))
	lib.add_animation(&"halt", _halt())
	var err := ResourceSaver.save(lib, GaitClips.DIR + style + ".res", ResourceSaver.FLAG_COMPRESS)
	print("GAIT set %s from %s: a hoof on the ground is off its mark by %.1f cm at worst%s" % [style, how.model, missed * 100.0, "" if err == OK else "  NOT SAVED"])
	body.free()


## Her own way of going: the same steps, drawn bigger, smaller, higher.
static func _flavor(g: Dictionary, by: Dictionary) -> void:
	for pair: String in ["fore", "hind"]:
		for k: Array in g[pair]:
			k[1] *= float(by.get("reach", 1.0))
			k[2] *= float(by.get("lift", 1.0))
			k[3] *= float(by.get("fold", 1.0))
	for k: String in ["bob", "once", "pitch", "rock", "roll", "nod"]:
		if g.has(k):
			g[k] *= float(by.get(k if k != "once" and k != "rock" else {"once": "bob", "rock": "pitch"}[k], 1.0))
	g["head"] = float(by.get("head", 0.0))
	g["down"] += float(by.get("low", 0.0))


func _learn() -> void:
	rest.clear()
	for b in sk.get_bone_count():
		rest.append(sk.get_bone_global_rest(b))
	legs.clear()
	floor_y = INF
	for names: Array in (LEGS_SIX if sk.find_bone("DEF_Hip") >= 0 else LEGS):
		var ids := [sk.find_bone(names[0]), sk.find_bone(names[1]), sk.find_bone(names[2]), sk.find_bone(names[4])]
		var tip: int = sk.find_bone(names[3]) if names[3] != "" else ids[2]
		ids.append(rest[tip].origin)
		legs.append(ids)
	belly = sk.find_bone("CON_Belly")
	heads = []
	for n: String in ["Head", "DEF_Head"]:
		if sk.find_bone(n) >= 0:
			heads.append(sk.find_bone(n))
	neck = sk.find_bone("DEF_Neck1")
	# Mane Allgood stands lower down than the rest of the cast: her body is raised to it when she is dressed (LowClips).
	floor_y = -0.245 if rest[legs[0][2]].origin.y < 0.2 and sk.find_bone("DEF_Hip") < 0 else 0.0


# --- one stride ---------------------------------------------------------------------------------------------------

func _stride(gait: StringName, g: Dictionary) -> Animation:
	var c: Dictionary = GaitScript.CLIPS[gait]
	var a := Animation.new()
	a.length = c.seconds
	a.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for i in FRAMES + 1:
		var t := float(i % FRAMES) / FRAMES
		var peak: float = g.peak if float(g.peak) >= 0.0 else fposmod(float(c.stance) * 0.5 + 0.25, 1.0)
		var two := cos(TAU * 2.0 * (t - peak))
		var up: float = g.bob * two - g.down
		var pitch: float = g.rock * sin(TAU * 2.0 * (t - peak + 0.06))
		if g.has("once"):
			up += g.once * cos(TAU * (t - g.top))
			pitch += g.pitch * cos(TAU * (t - g.up))
		var roll: float = float(g.get("roll", 0.0)) * sin(TAU * (t - float(c.stance) * 0.25 + 0.02))
		# Her head keeps nearly level over her rocking body, and has a nod of its own, a beat late.
		var nod: float = g.head
		if g.get("twice", false):
			nod += g.nod * sin(TAU * 2.0 * (t - peak - 0.07))
		else:
			nod += -pitch * 0.45 + g.nod * cos(TAU * (t - g.up - 0.14))
		var soles := []
		var folds := []
		for l in 4:
			var at := _hoof(g["fore" if l < 2 else "hind"], c, fposmod(t - float(g.land[l]), 1.0), l < 2)
			var joint := rest[legs[l][0]].origin
			soles.append(Vector3((legs[l][4] as Vector3).x, floor_y + at.y, joint.z + UNDER[0 if l < 2 else 1] + at.x))
			folds.append(at.z)
		_key(a, tracks, a.length * i / FRAMES, Vector3(0, up, 0), pitch, roll, nod, soles, folds)
	return a


## [x how far ahead of the middle of its step, y how high, z fold in degrees] a hoof is, `u` of a stride after it landed.
static func _hoof(keys: Array, c: Dictionary, u: float, fore: bool) -> Vector3:
	var step: float = c.step
	var lean: Array = LEAN[0 if fore else 1]
	if u < float(c.stance):
		var s := u / float(c.stance)
		var fold := lerpf(lean[0], 0.0, s * 2.0) if s < 0.5 else lerpf(0.0, lean[1], pow(s * 2.0 - 1.0, 1.6))
		return Vector3(step * (0.5 - s), 0.035 * absf(sin(deg_to_rad(fold))), fold)
	var w := (u - float(c.stance)) / (1.0 - float(c.stance))
	var back := -step * (1.0 - float(c.stance)) / float(c.stance)
	var at := [Vector4(0.0, -step * 0.5, 0.035 * sin(deg_to_rad(lean[1])), lean[1])]
	for k: Array in keys:
		var x: float = 0.0
		if k[0] < 0.4:
			x = -step * 0.5 - k[1]
		elif k[0] > 0.6:
			x = step * 0.5 + k[1]
		at.append(Vector4(k[0], x, k[2], k[3]))
	at.append(Vector4(1.0, step * 0.5, 0.035 * absf(sin(deg_to_rad(lean[0]))), lean[0]))
	var n := 0
	while n < at.size() - 2 and w > at[n + 1].x:
		n += 1
	var p: Vector4 = at[n]
	var q: Vector4 = at[n + 1]
	var dt := q.x - p.x
	var s := (w - p.x) / dt
	var m0 := Vector3(maxf(back, -2.2), 0.25, 40.0) if n == 0 else _slope(at, n)
	var m1 := Vector3(maxf(back, -2.2), -0.35, -30.0) if n == at.size() - 2 else _slope(at, n + 1)
	var s2 := s * s
	var s3 := s2 * s
	var out := Vector3(p.y, p.z, p.w) * (2 * s3 - 3 * s2 + 1) + m0 * dt * (s3 - 2 * s2 + s) \
		+ Vector3(q.y, q.z, q.w) * (3 * s2 - 2 * s3) + m1 * dt * (s3 - s2)
	out.y = maxf(out.y, 0.0)
	return out


static func _slope(at: Array, n: int) -> Vector3:
	var a: Vector4 = at[n - 1]
	var b: Vector4 = at[n + 1]
	return Vector3(b.y - a.y, b.z - a.z, b.w - a.w) / (b.x - a.x)


## PULLED UP SHORT: forelegs braced, haunches down, her head thrown on; then up and square again, a hoof at a time.
func _halt() -> Animation:
	var a := Animation.new()
	a.length = GaitScript.HALT_SECONDS
	var tracks := {}
	# [when, body (ahead, up), pitch, nod, fore hooves ahead, hind hooves ahead, lifted (left fore/right hind, the others)]
	var keys := [
		[0.0, Vector2(-0.07, -0.10), 8.0, -12.0, 0.27, 0.17, 0.0, 0.0],
		[0.24, Vector2(-0.08, -0.12), 9.0, 2.0, 0.27, 0.17, 0.0, 0.0],
		[0.48, Vector2(0.02, -0.035), -1.5, 10.0, 0.14, 0.06, 0.07, 0.0],
		[0.72, Vector2(0.02, -0.03), -2.0, 3.0, 0.02, 0.0, 0.0, 0.05],
		[1.0, Vector2(0.0, -0.015), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	]
	for i in FRAMES + 1:
		var t := float(i) / FRAMES
		var n := 0
		while n < keys.size() - 2 and t > keys[n + 1][0]:
			n += 1
		var s := smoothstep(0.0, 1.0, (t - keys[n][0]) / (keys[n + 1][0] - keys[n][0]))
		var v := func(k: int) -> Variant: return lerp(keys[n][k], keys[n + 1][k], s)
		var soles := []
		var folds := []
		for l in 4:
			var first := l == 0 or l == 3
			var ahead: float = v.call(4 if l < 2 else 5)
			var lift: float = v.call(6 if first else 7)
			var r: Vector3 = legs[l][4]
			soles.append(Vector3(r.x, floor_y + lift, r.z + ahead))
			folds.append(-ahead * 60.0 + lift * 500.0)
		var b: Vector2 = v.call(1)
		_key(a, tracks, a.length * t, Vector3(0, b.y, b.x), v.call(2), 0.0, v.call(3), soles, folds)
	return a


# --- the pose -----------------------------------------------------------------------------------------------------

## `pitch` nose up, `nod` nose down, degrees.
func _key(a: Animation, tracks: Dictionary, time: float, off: Vector3, pitch: float, roll: float, nod: float, soles: Array, folds: Array) -> void:
	var turn := Basis(Vector3.BACK, deg_to_rad(roll)) * Basis(Vector3.RIGHT, deg_to_rad(-pitch))
	var home := rest[belly]
	var body := Transform3D(turn * home.basis, home.origin + off)
	var by := body * home.affine_inverse()
	var root := rest[sk.get_bone_parent(belly)]
	_put(a, tracks, belly, true, time, root.affine_inverse() * body.origin)
	_put(a, tracks, belly, false, time, (root.basis.inverse() * body.basis).get_rotation_quaternion())
	for l in 4:
		var ids: Array = legs[l]
		var up := by * rest[sk.get_bone_parent(ids[0])]
		var fold := Basis(Vector3.RIGHT, deg_to_rad(folds[l]))
		var ankle: Vector3 = soles[l] + fold * (rest[ids[2]].origin - Vector3((ids[4] as Vector3).x, floor_y, (ids[4] as Vector3).z))
		var asked := ankle
		var r := by * rest[ids[0]].origin
		var m := by * rest[ids[1]].origin
		var e := by * rest[ids[2]].origin
		ankle = r + (ankle - r).normalized() * _within(r.distance_to(ankle), r.distance_to(m), m.distance_to(e), (soles[l] as Vector3).y - floor_y < 0.02)
		var bent := _bend(r, m, e, ankle)
		if (soles[l] as Vector3).y - floor_y < 0.02:
			missed = maxf(missed, (bent[1] as Vector3).distance_to(asked))
		var upper := Basis(Quaternion((m - r).normalized(), ((bent[0] as Vector3) - r).normalized())) * (by.basis * rest[ids[0]].basis)
		var lower0 := Basis(Quaternion((m - r).normalized(), ((bent[0] as Vector3) - r).normalized())) * (by.basis * rest[ids[1]].basis)
		var line0 := Basis(Quaternion((m - r).normalized(), ((bent[0] as Vector3) - r).normalized())) * (e - m)
		var lower := Basis(Quaternion(line0.normalized(), ((bent[1] as Vector3) - (bent[0] as Vector3)).normalized())) * lower0
		var hoof := fold * rest[ids[2]].basis
		_put(a, tracks, ids[0], false, time, (up.basis.inverse() * upper).orthonormalized().get_rotation_quaternion())
		_put(a, tracks, ids[1], false, time, (upper.inverse() * lower).orthonormalized().get_rotation_quaternion())
		_put(a, tracks, ids[2], false, time, (lower.inverse() * hoof).orthonormalized().get_rotation_quaternion())
		# The mark the footfalls are read from (player.gd).
		var mark := rest[sk.get_bone_parent(ids[3])]
		var high: float = maxf(0.0, (soles[l] as Vector3).y - floor_y - 0.022)
		_put(a, tracks, ids[3], true, time, mark.affine_inverse() * Vector3(rest[ids[3]].origin.x, rest[ids[3]].origin.y + high, (soles[l] as Vector3).z))
	# Her neck, where the clips have always turned it, and her head.
	var held := by
	if neck >= 0:
		var up := by * rest[sk.get_bone_parent(neck)]
		var want := Basis(Vector3.RIGHT, deg_to_rad(nod * 0.4)) * (by.basis * rest[neck].basis)
		_put(a, tracks, neck, false, time, (up.basis.inverse() * want).orthonormalized().get_rotation_quaternion())
		held = Transform3D(want, Vector3.ZERO) * Transform3D(rest[neck].basis, Vector3.ZERO).affine_inverse()
		nod *= 0.6
	for h: int in heads:
		var up := held.basis * rest[sk.get_bone_parent(h)].basis
		var want := Basis(Vector3.RIGHT, deg_to_rad(nod)) * (held.basis * rest[h].basis)
		_put(a, tracks, h, false, time, (up.inverse() * want).orthonormalized().get_rotation_quaternion())


## [knee, ankle]: her elbows and hocks point behind her whatever way the leg swings, as far out to the side as at rest.
static func _bend(r: Vector3, m: Vector3, e: Vector3, target: Vector3) -> Array:
	var a := r.distance_to(m)
	var b := m.distance_to(e)
	var to := target - r
	var line := (e - r).normalized()
	var off := (m - r) - line * (m - r).dot(line)
	var side := clampf(off.x / maxf(0.02, absf(off.z)), -0.35, 0.35)
	var dir := to.normalized()
	var bend := (Vector3.RIGHT.cross(dir).normalized() + Vector3.RIGHT * side)
	bend = (bend - dir * bend.dot(dir)).normalized()
	var reach := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.0005)
	var along := (a * a - b * b + reach * reach) / (2.0 * reach)
	return [r + dir * along + bend * sqrt(maxf(0.0, a * a - along * along)), r + dir * reach]


## A leg eases up to its longest, and never folds so far that its knee swings round.
static func _within(d: float, upper: float, lower: float, down: bool) -> float:
	var small := minf(upper, lower)
	var least := absf(upper - lower) + small * 0.42
	var easy := least + small * 0.5
	if d < easy:
		return easy - (easy - least) * (1.0 - exp((d - easy) / (easy - least)))
	var most := (upper + lower) * 0.997
	var full := (upper + lower) * (0.985 if down else 0.93)
	if d > full:
		return full + (most - full) * (1.0 - exp((full - d) / (most - full)))
	return d


func _put(a: Animation, tracks: Dictionary, bone: int, place: bool, time: float, value: Variant) -> void:
	var key := "%d%s" % [bone, place]
	if not tracks.has(key):
		tracks[key] = a.add_track(Animation.TYPE_POSITION_3D if place else Animation.TYPE_ROTATION_3D)
		a.track_set_path(tracks[key], NodePath("S:" + sk.get_bone_name(bone)))
	if place:
		a.position_track_insert_key(tracks[key], time, value)
	else:
		var n := a.track_get_key_count(tracks[key])
		var q := (value as Quaternion).normalized()
		if n > 0 and (a.track_get_key_value(tracks[key], n - 1) as Quaternion).dot(q) < 0.0:
			q = -q
		a.rotation_track_insert_key(tracks[key], time, q)
