extends RefCounted
## FLUTTERBAT ("Bats!", mlp.fandom.com/wiki/Bats!/Gallery, looked at 2026-12-26). She hangs from a bare branch by her tail, which is
## wound round it, in her own wings like a cocoon: tight, the same on both sides, only her head out of it below, her mane
## straight down in a point. The wings are her own pale yellow, a shade darker, with thin darker ribs and a scalloped edge. Bat's
## ears, striped inside, with tufts. Red irises that go to pink further down, two small teeth at her upper lip.
## Her body is the one she always has (actors/pony/bat_hang.gd turns its bones); what is made here is worn on it.
const HangScript := preload("res://actors/pony/bat_hang.gd")
## (Her coat is ffef6b in her own picture.)
const COAT := Color("ffef6b")
const SKIN := Color("e0cf63")
const RIB := Color("8f7c36")
const STRIPE := Color("64541f")
const TOOTH := Color("f7f4ea")

## The parts of a wing, for s = +1 (her right), measured on her at rest, facing -z (meters). It grows from here:
const ROOT := Vector3(0.1, 1.08, -0.06)
## Dressed, and hung up: asleep.
static func dress(her: StageActor) -> void:
	her.clip(&"idle", 0.0)
	her.express(&"asleep", 0.0)
	for w: MeshInstance3D in her.body.find_children("Base_Wings*", "MeshInstance3D", true, false):
		w.visible = false
	if her.flight != null:
		her.flight.active = false
	var sk := her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var how := HangScript.new()
	how.name = "BatHang"
	sk.add_child(how)
	her.set_meta(&"bat", how)
	for s: float in [-1.0, 1.0]:
		var w := wing(s)
		_on(sk, "DEF_Chest1", w, Vector3(ROOT.x * s, ROOT.y, ROOT.z))
		her.set_meta(w.name, w)
		_ear(her, sk, s)
		var tooth := MeshInstance3D.new()
		tooth.name = "Tooth"
		tooth.mesh = _spike(0.013, 0.05, TOOTH)
		tooth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_on(sk, "DEF_Head", tooth, Vector3(0.036 * s, 1.274, -0.755), Basis(Vector3.RIGHT, PI))
	_red(her)
	wings(her, 0.0, 0.0)


static func wing(s: float) -> MeshInstance3D:
	var w := MeshInstance3D.new()
	w.name = "BatL" if s < 0.0 else "BatR"
	w.mesh = _made("wing", s)
	for i in 2:
		w.set_surface_override_material(i, _mat([SKIN, RIB][i]))
	return w


## Round her (0) to wide open (1); `beat` up and down.
static func wings(her: StageActor, open: float, beat: float) -> void:
	for s: String in ["BatL", "BatR"]:
		var w := her.get_meta(s) as MeshInstance3D if her.has_meta(s) else null
		if w == null:
			continue
		w.set_blend_shape_value(0, 1.0 - open)
		var a := (-1.0 if s == "BatL" else 1.0) * beat
		w.transform = (w.get_meta(&"rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO)


## Her mouth open, and what is in it.
static func hiss(her: StageActor, on := true) -> void:
	if her.acting != null and on:
		her.acting.set_weights({&"Angry": 1.0, &"AngryBrows": 1.0, &"JawOpen": 0.42, &"MouthFrown": 0.5, &"MouthO": 0.25}, 0.1)
	elif not on:
		her.express(&"angry", 0.2)


## 1 hung up, 0 on her wings.
static func hang(her: StageActor, k: float) -> void:
	(her.get_meta(&"bat") as Object).set("hang", k)


## Where the branch is, as she has it: `along` is the way it runs, `thick` its own half.
static func round_what(her: StageActor, along: Vector3, thick: float) -> void:
	var how := her.get_meta(&"bat") as Object
	how.set("along", along.normalized())
	how.set("round_it", thick + 0.085)


static func branch(her: StageActor) -> Vector3:
	return (her.get_meta(&"bat") as Object).get("branch")


## Put on a bone, at a place given as she stands at rest.
static func _on(sk: Skeleton3D, bone: String, n: Node3D, at: Vector3, turn := Basis()) -> void:
	var hook := BoneAttachment3D.new()
	hook.name = "Bat_%s_%s" % [bone.replace(".", ""), n.name]
	sk.add_child(hook)
	hook.bone_name = bone
	hook.add_child(n)
	# (She faces -z, her rig +z.)
	var up := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	n.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * up * Transform3D(turn, at)
	n.set_meta(&"rest", n.transform)


# --- made beforehand (scenes/test/bake_flutterbat.gd: a quarter of a second of sums, which no walk past an apple tree has to spare) -----

const DIR := "res://assets/models/finds/flutterbat_"


static func _made(what: String, s: float) -> Mesh:
	var path := "%s%s_%s.res" % [DIR, what, "l" if s < 0.0 else "r"]
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path] as Mesh


static var _kept := {}


# --- the wings ---------------------------------------------------------------------------------------------------------------------------

static var _mats := {}


static func _mat(c: Color) -> Material:
	if not _mats.has([c, ToonStyler.shading_enabled]):
		var m := StandardMaterial3D.new()
		m.resource_name = "bat_" + c.to_html(false)
		m.albedo_color = c
		m.roughness = 1.0
		_mats[[c, ToonStyler.shading_enabled]] = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"pony"]) if ToonStyler.shading_enabled else m
	return _mats[[c, ToonStyler.shading_enabled]]


# --- her ears, teeth and eyes ----------------------------------------------------------------------------------------------------------------

## A point standing on the origin, along y.
static func _spike(thick: float, high: float, c: Color, flat := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 8
	var rows := [[1.0, 0.0], [0.92, 0.3], [0.6, 0.65], [0.05, 1.0]]
	for r: Array in rows:
		for k in SIDES:
			var a := TAU * k / SIDES
			st.set_normal(Vector3(cos(a) * flat, 0.25, sin(a)).normalized())
			st.add_vertex(Vector3(cos(a) * thick * r[0], high * r[1], sin(a) * thick * r[0] * flat))
	for i in rows.size() - 1:
		for k in SIDES:
			var a := i * SIDES + k
			var b := i * SIDES + (k + 1) % SIDES
			for q: int in [a, b + SIDES, a + SIDES, a, b, b + SIDES]:
				st.add_index(q)
	var m := st.commit()
	m.surface_set_material(0, _mat(c))
	return m


## Tufts on its tip, and stripes laid on the inside of it.
static func _ear(her: StageActor, sk: Skeleton3D, s: float) -> void:
	var side := ".L" if s < 0.0 else ".R"
	for t: Array in [[Vector3(0.3, 1.985, -0.17), 8.0, 0.15], [Vector3(0.345, 1.945, -0.165), 34.0, 0.13], [Vector3(0.375, 1.885, -0.16), 58.0, 0.1]]:
		var tuft := MeshInstance3D.new()
		tuft.name = "Tuft"
		tuft.mesh = _spike(0.04, t[2], COAT, 0.45)
		_on(sk, "DEF_Ear2" + side, tuft, (t[0] as Vector3) * Vector3(s, 1, 1), Basis(Vector3.BACK, -deg_to_rad(t[1]) * s))
	var inside := MeshInstance3D.new()
	inside.name = "Stripes"
	inside.mesh = _made("ear", s)
	inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_on(sk, "DEF_Ear1" + side, inside, Vector3.ZERO)
	inside.set_surface_override_material(0, _mat(STRIPE))


## Where an eye keeps its picture: the toon shader's, the eye shader's, or a plain material's
## (which is all there is with no screen).
static func iris_slot(m: Material) -> StringName:
	for slot: StringName in [&"shader_parameter/albedo_texture", &"shader_parameter/eye_texture", &"albedo_texture"]:
		if m != null and m.get(slot) is Texture2D:
			return slot
	return &""


## Red at the top to pink at the bottom (baked); the pupil and the white are as they were.
static func _red(her: StageActor) -> void:
	for mi: MeshInstance3D in her.body.find_children("Base_Iris*", "MeshInstance3D", true, false):
		var src := mi.get_active_material(0)
		var slot := iris_slot(src)
		if slot == &"":
			continue
		var m := src.duplicate() as Material
		m.set(slot, load(DIR + "iris.res"))
		mi.set_surface_override_material(0, m)
