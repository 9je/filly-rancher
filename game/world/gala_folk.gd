extends RefCounted
## WHO IS AT THE GALA (docs/AREA_CANTERLOT.md), and what they have on. Nopony here has a model of her
## own: each is a body the valley has, in other colors (systems/pony_look.gd), with clothes from
## tools/blender_props/props_gala.py. The two sisters are a pegasus with a unicorn's horn, half again
## as tall, and hair that is modelled and moves by itself (Flow).

const GameProps := preload("res://world/game_props.gd")
const Accessories := preload("res://systems/accessories.gd")
const DIR := "res://assets/models/games/"

const LOOKS := {
	"celestia": {"v": 2, "donor": "derpyhooves", "race": "pegasus", "coat": "fdf3f6", "mane": "9fe0dc", "eyes": "b565c4"},
	"luna": {"v": 2, "donor": "derpyhooves", "race": "pegasus", "coat": "4a4f9c", "mane": "565ab4", "eyes": "3fb5c4"},
	"blueblood": {"v": 2, "donor": "shiningarmor", "race": "unicorn", "coat": "f6f1f4", "mane": "ecc65c", "mane2": "f6df96", "eyes": "4a9fd0"},
	"moondancer": {"v": 2, "donor": "minuette", "race": "unicorn", "coat": "f4ecc4", "mane": "c4424e", "mane2": "8a4a96", "tail": "c4424e", "eyes": "9a4fb4", "parts": {"mane": "twilight", "tail": "twilight"}},
	"guard": {"v": 2, "donor": "caramel", "race": "earth", "coat": "ece8f2", "mane": "4a78c8", "eyes": "3a6ab8"},
	"dame": {"v": 2, "donor": "lyra", "race": "unicorn", "coat": "ff8ec4", "mane": "ffd6ec", "mane2": "ffb4da", "tail": "ffd6ec", "eyes": "6a8fd8", "parts": {"mane": "fluttershy", "tail": "fluttershy"}},
	"coco": {"v": 2, "donor": "cocopommel", "race": "earth", "coat": "f3e6d2", "mane": "8ac8d6", "mane2": "d86a8a", "eyes": "5ab0c8"},
}
## The guests: a look, her gown (or a gentlecolt's nothing), and what is in her mane.
const GUESTS: Array = [
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "ff6fb0", "mane": "ffe06a", "eyes": "3a9fd0"}, "4fc4f0", &"ga_tiara"],
	[{"v": 2, "donor": "shiningarmor", "race": "unicorn", "coat": "5ac8f5", "mane": "2f5fd0", "eyes": "e8a030"}, "", &"ga_monocle"],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "b06af0", "mane": "ff9ad0", "eyes": "58c46a"}, "ffd23c", &"ga_feather"],
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "ffb03a", "mane": "f04a5a", "eyes": "5a6ad0"}, "4fd0a0", &"ga_tiara"],
	[{"v": 2, "donor": "caramel", "race": "earth", "coat": "7ae08a", "mane": "2a8a6a", "eyes": "b05ac8"}, "", &"top_hat"],
	[{"v": 2, "donor": "minuette", "race": "unicorn", "coat": "ff8a7a", "mane": "fff0c0", "eyes": "4a90d8"}, "9a5ae8", &"ga_feather"],
	[{"v": 2, "donor": "nightlight", "race": "unicorn", "coat": "f0d24a", "mane": "8a4ad8", "eyes": "3ab0a0"}, "", &"top_hat"],
	[{"v": 2, "donor": "lyra", "race": "unicorn", "coat": "6ae0d8", "mane": "ff7ac0", "eyes": "f0a030"}, "ff8a4a", &"ga_tiara"],
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "fff08a", "mane": "5ab4f0", "eyes": "d85a90"}, "f05a8a", &"ga_feather"],
	[{"v": 2, "donor": "pokeypierce", "race": "unicorn", "coat": "e86ae0", "mane": "4a3ab0", "eyes": "50c878"}, "", &"ga_monocle"],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "8ac4ff", "mane": "fff0f8", "eyes": "c85a9a"}, "ff9ad0", &"ga_tiara"],
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "c8f06a", "mane": "e85aa0", "eyes": "4a6ad0"}, "6a7af0", &"ga_feather"],
]

## [bone, at (her own space; "eyes" and "crown" are measured on her), turn, scale]
const WEAR := {
	&"ga_gown": ["Pelvis", Vector3.ZERO, Vector3.ZERO, 1.0], &"ga_bodice": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"ga_boa": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0], &"ga_sweater": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"ga_armor": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"ga_cel_mane": ["Head", Vector3.ZERO, Vector3.ZERO, 1.0], &"ga_luna_mane": ["Head", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"ga_cel_tail": ["Pelvis", Vector3.ZERO, Vector3.ZERO, 1.0], &"ga_luna_tail": ["Pelvis", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"ga_cel_collar": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0], &"ga_luna_collar": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"ga_cel_crown": ["Head", "crown", Vector3(0, 0.02, -0.02), 1.0], &"ga_luna_crown": ["Head", "crown", Vector3(0, 0.02, -0.02), 0.9],
	&"ga_tiara": ["Head", "crown", Vector3(0, 0.06, -0.02), 1.0], &"ga_feather": ["Head", "crown", Vector3(0.10, 0.06, 0.12), 1.0],
	&"ga_helm": ["Head", "crown", Vector3(0, 0.05, 0.04), 1.05], &"ga_shade": ["Head", "crown", Vector3(0, 0.02, 0.04), 1.25],
	&"ga_glasses": ["Head", "eyes", Vector3(0, 0.0, -0.20), 1.0], &"ga_monocle": ["Head", "eyes", Vector3(0.17, 0.0, -0.20), 1.0],
	&"ga_mustache": ["Head", "eyes", Vector3(0, -0.20, -0.30), 1.0],
}


## Rarity's rig is the other one: its names for the same bones.
const OTHER := {"Pelvis": "DEF_Hip", "Chest1": "DEF_Chest1", "Neck": "DEF_Neck1", "Head": "DEF_Head"}
static func bone_of(sk: Skeleton3D, bone: String) -> String:
	return bone if sk.find_bone(bone) >= 0 or not OTHER.has(bone) else OTHER[bone]


static func skeleton(body: Node3D) -> Skeleton3D:
	var all := body.find_children("*", "Skeleton3D", true, false)
	return all[0] if not all.is_empty() else null


## A point on her at rest, in her own space.
static func point(body: Node3D, what: String) -> Vector3:
	var sk := skeleton(body)
	var to_body := Accessories._relative(body, sk)
	var sum := Vector3.ZERO
	var n := 0
	# (Rarity's eye bones hang in front of her face; her lids are on it.)
	for b: String in ["LeftEye", "RightEye"] if sk.find_bone("LeftEye") >= 0 else ["CON_UpperEyelid.L", "CON_LowerEyelid.L", "CON_UpperEyelid.R", "CON_LowerEyelid.R"]:
		var i := sk.find_bone(b)
		if i >= 0:
			sum += to_body * sk.get_bone_global_rest(i).origin
			n += 1
	var eyes := sum / n if n > 0 else Vector3(0, 1.62, -0.9)
	return eyes if what == "eyes" else eyes + Vector3(0, 0.42, 0.30)


static func put_on(body: Node3D, id: StringName, color := Color.WHITE) -> Node3D:
	if id == &"top_hat":
		var h: Node3D = Accessories.put_on(body, Accessories.LIST[Accessories.index_of(id)], &"Wear_top_hat")
		if h != null:
			PonyPaint.paint_piece(h)
		return h
	var row: Array = WEAR[id]
	var at: Vector3 = row[1] if row[1] is Vector3 else point(body, row[1]) + row[2]
	var n: Node3D = Accessories.put_on(body, {"id": id, "model": DIR + id + ".glb", "bone": bone_of(skeleton(body), row[0]), "at": at, "rot": Vector3.ZERO, "scale": row[3]}, StringName("Wear_" + id))
	if n == null:
		push_warning("gala_folk: %s has no bone %s" % [body.name, row[0]])
		return null
	GameProps.dress(n)
	GameProps.tint(n, color)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not (id in [&"ga_gown", &"ga_shade", &"ga_cel_mane", &"ga_cel_tail", &"ga_luna_mane", &"ga_luna_tail"]):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The trim has no line of its own: the cloth it is on has.
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if m != null and m.resource_name in ["m_tint_l", "m_tint_d"]:
				m.next_pass = null
	return n


static func take_off(body: Node3D, id: StringName) -> void:
	Accessories.take_off(body, StringName("Wear_" + id))


## A body under `on`, painted, dressed and standing.
static func make(who: String, on: Node3D) -> Node3D:
	var look := PonyLook.from_stock(LOOKS[who] if LOOKS.has(who) else GUESTS[int(who.trim_prefix("guest"))][0])
	var body := build(look)
	on.add_child(body)
	match who:
		"celestia", "luna":
			_sister(body, who)
		"moondancer":
			put_on(body, &"ga_sweater")
			put_on(body, &"ga_glasses")
		"guard":
			put_on(body, &"ga_armor")
			put_on(body, &"ga_helm")
		"dame":
			put_on(body, &"ga_gown", Color("ffc4e4"))
			put_on(body, &"ga_bodice", Color("ffc4e4"))
			put_on(body, &"ga_tiara")
		_:
			if who.begins_with("guest"):
				var row: Array = GUESTS[int(who.trim_prefix("guest"))]
				if row[1] != "":
					put_on(body, &"ga_gown", Color(row[1]))
					put_on(body, &"ga_bodice", Color(row[1]))
				put_on(body, row[2], Color(row[1]) if row[1] != "" else Color.WHITE)
	var a := body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if a != null:
		a.play(&"idle")
	return body


static func build(look: PonyLook) -> Node3D:
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var body := PonyVisuals.build(data, "", look.parts.duplicate())
	PonyPaint.apply(body, look)
	return body


## One for a scene: she speaks, looks and turns like any other (encounters/stage_actor.gd).
static func actor(parent: Node, who: String, at: Vector3, yaw := 0.0) -> StageActor:
	var a := StageActor.new()
	a.name = "Actor_" + who
	a.id = StringName(who)
	parent.add_child(a)
	a.body = make(who, a)
	a.anim = a.body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	a.acting = PonyActing.attach(a.body)
	if who == "celestia":
		a.scale = Vector3.ONE * 1.6
	elif who == "luna":
		a.scale = Vector3.ONE * 1.28
	a.global_position = at
	a.rotation.y = deg_to_rad(yaw)
	return a


# --- the color going -------------------------------------------------------------------------------

static var _dull: ShaderMaterial = null
## Every painted thing's one material, with the color out of the picture it reads.
static func gray_palette() -> ShaderMaterial:
	if _dull == null:
		_dull = GameProps.palette().duplicate() as ShaderMaterial
		var img := (load(GameProps.DIR + "palette.png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, dull(img.get_pixel(x, y)))
		for p in _dull.shader.get_shader_uniform_list():
			if _dull.get_shader_parameter(p.name) is Texture2D and (_dull.get_shader_parameter(p.name) as Texture2D).resource_path.ends_with("palette.png"):
				_dull.set_shader_parameter(p.name, ImageTexture.create_from_image(img))
	return _dull


static func dull(c: Color) -> Color:
	var g := c.get_luminance()
	return Color(g * 0.98, g * 0.965, g * 1.02, c.a).lerp(Color(c, c.a), 0.08)


## Everything painted under n, or only under what is called `only`.
static func wash(n: Node, m: Material, only := "") -> void:
	var from := n if only == "" else n.find_child(only, true, false)
	if from == null:
		return
	for mi: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(i) == GameProps.palette():
				mi.set_surface_override_material(i, m)


## A pony with the color gone out of her: painted again, and all she has on.
static func gone(body: Node3D, look: Dictionary) -> void:
	var l := look.duplicate(true)
	for k: String in ["coat", "mane", "mane2", "tail", "eyes"]:
		if l.has(k):
			l[k] = dull(Color(l[k])).to_html(false)
	PonyPaint.apply(body, PonyLook.from_stock(l))
	wash(body, gray_palette())
	for n in body.find_children("Wear_*", "Node3D", true, false):
		if n.has_meta(&"tints"):
			GameProps.tint(n, Color("c9c6d0"))


## Gray at the edges, k of it: it begins at the hooves and the tips, and the dab puts it right.
const EDGE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float k = 0.0;
varying float up;
void vertex() { up = VERTEX.y; }
void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = vec3(0.60, 0.59, 0.64);
	ALPHA = clamp(smoothstep(0.25, 0.85, rim) + 0.35, 0.0, 1.0) * k;
}"""
static func edges(body: Node3D, k: float) -> void:
	var m: ShaderMaterial = body.get_meta(&"edge") if body.has_meta(&"edge") else null
	if m == null:
		m = ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = EDGE
		body.set_meta(&"edge", m)
	m.set_shader_parameter(&"k", k)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("Eye") or String(mi.name).contains("Iris") or String(mi.name).contains("Teeth"):
			continue
		mi.material_overlay = m if k > 0.01 else null


# --- the sisters -----------------------------------------------------------------------------------

static func _sister(body: Node3D, who: String) -> void:
	for kind: StringName in [&"mane", &"tail"]:
		for m in PartGraft.parts_of(body, kind):
			m.get_parent().remove_child(m)
			m.free()
	_horn(body, Color("fdf3f6") if who == "celestia" else Color("4a4f9c"))
	var pre := "ga_cel" if who == "celestia" else "ga_luna"
	for part: String in ["_mane", "_tail", "_collar", "_crown"]:
		var n := put_on(body, StringName(pre + part))
		if n != null and part in ["_mane", "_tail"]:
			var f := Flow.new()
			f.hair = n
			f.slow = 0.8 if who == "luna" else 1.0
			body.add_child(f)


## Lyra's horn on a pegasus: skinned to bones by name, as a grafted mane is.
static func _horn(body: Node3D, coat: Color) -> void:
	var donor: Node = (load(DonorTable.model_path(&"lyra")) as PackedScene).instantiate()
	var sk := skeleton(body)
	for m: MeshInstance3D in donor.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.mesh.surface_get_material(0).resource_name == "horn":
			m.get_parent().remove_child(m)
			m.owner = null
			sk.add_child(m)
			m.skeleton = NodePath("..")
			var src := StandardMaterial3D.new()
			src.albedo_color = coat
			m.mesh = PonyPaint.long_horn(PonyPaint.long_horn(m.mesh as ArrayMesh))
			m.set_surface_override_material(0, ToonStyler.to_toon(src, ToonStyler.PRESETS[&"pony"]))
	donor.free()


## Their hair, always in some wind that is not here.
class Flow extends Node:
	var hair: Node3D
	var slow := 1.0
	var _parts: Array[Node3D] = []
	var _t := 0.0

	func _ready() -> void:
		for n in hair.find_children("*", "MeshInstance3D", true, false):
			_parts.append(n)

	func _process(delta: float) -> void:
		if not hair.is_visible_in_tree():
			return
		_t += delta * slow
		for i in _parts.size():
			var k := 0.35 if _parts[i].name == "Lock" else 1.0
			_parts[i].rotation = Vector3(sin(_t * 0.9 - i * 0.55) * 0.055, sin(_t * 0.7 - i * 0.7) * 0.075, sin(_t * 1.1 - i * 0.4) * 0.03) * k
			_parts[i].scale = Vector3.ONE * (1.0 + 0.02 * sin(_t * 1.3 - i))
