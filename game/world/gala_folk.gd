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
	# The brothers Flim and Flam (world/cider_race.gd), from the show's pictures.
	"flim": {"v": 2, "donor": "shiningarmor", "race": "unicorn", "coat": "f8ec9c", "mane": "d8343e", "mane2": "fff0f0", "tail": "d8343e", "eyes": "4f9e5c"},
	"flam": {"v": 2, "donor": "shiningarmor", "race": "unicorn", "coat": "f8ec9c", "mane": "d8343e", "mane2": "fff0f0", "tail": "d8343e", "eyes": "4f9e5c"},
	# Gladmane (world/vegas_story.gd): his mane is under the pompadour.
	"gladmane": {"v": 2, "donor": "shiningarmor", "race": "earth", "coat": "6f6cc8", "mane": "f3f0fc", "mane2": "e2dcf6", "tail": "f3f0fc", "eyes": "4fae62"},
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

## The ponies who lose their bits in Las Pegasus (world/vegas_story.gd): a look, and all she has on. (The third and the
## eighth go bareheaded: they have a pompadour coming, vegas_contest.gd.)
const TOURISTS: Array = [
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "f4b6c8", "mane": "eceaf4", "mane2": "d4d0e6", "eyes": "4a90c8"}, {&"vg_visor": "3fbf6a", &"vg_shirt": "f6f4ee", &"ga_glasses": ""}],
	[{"v": 2, "donor": "shiningarmor", "race": "unicorn", "coat": "7ac0e8", "mane": "3a5a9a", "eyes": "e8a030"}, {&"vg_cap": "3f86e8", &"vg_shirt": "ff8f3a", &"vg_camera": ""}],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "c89af0", "mane": "ff9ad0", "eyes": "58c46a"}, {&"vg_specs": "ea4a9c", &"vg_lei": ""}],
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "f8d878", "mane": "e4e2ee", "mane2": "c8c4dc", "eyes": "5a6ad0"}, {&"vg_visor": "4cc6bd", &"vg_shirt": "f6f4ee"}],
	[{"v": 2, "donor": "caramel", "race": "earth", "coat": "9ad08a", "mane": "7a4a2a", "eyes": "b05ac8"}, {&"vg_bellhat": "", &"vg_belljacket": ""}],
	[{"v": 2, "donor": "minuette", "race": "unicorn", "coat": "ff9a8a", "mane": "fff0c0", "eyes": "4a90d8"}, {&"vg_specs": "f8f4ff", &"vg_shirt": "4cc6bd", &"vg_lei": ""}],
	[{"v": 2, "donor": "nightlight", "race": "unicorn", "coat": "e8cf9a", "mane": "8a5a3a", "eyes": "3ab0a0"}, {&"vg_cap": "e23b3b", &"vg_shirt": "7d4cc4", &"vg_camera": ""}],
	[{"v": 2, "donor": "lyra", "race": "unicorn", "coat": "8ae6dc", "mane": "ff7ac0", "eyes": "f0a030"}, {&"vg_shirt": "ff5fae", &"vg_camera": ""}],
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "c8e0f4", "mane": "f4f2fa", "mane2": "dcd8ec", "eyes": "d85a90"}, {&"vg_visor": "ea4a9c", &"vg_shirt": "f6f4ee", &"vg_lei": ""}],
	[{"v": 2, "donor": "pokeypierce", "race": "unicorn", "coat": "e87a6a", "mane": "4a3ab0", "eyes": "50c878"}, {&"vg_specs": "22222e", &"vg_shirt": "3f86e8"}],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "ffd0a0", "mane": "e8604a", "eyes": "c85a9a"}, {&"vg_cap": "ffe04e", &"vg_lei": "", &"vg_camera": ""}],
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "b8e07a", "mane": "e85aa0", "eyes": "4a6ad0"}, {&"vg_cap": "4cc6bd", &"vg_shirt": "ffe04e"}],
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
	&"ss_crown": ["Head", "crown", Vector3(0, 0.03, -0.02), 1.0],
	&"ga_tiara": ["Head", "crown", Vector3(0, 0.06, -0.02), 1.0], &"ga_feather": ["Head", "crown", Vector3(0.10, 0.06, 0.12), 1.0],
	&"ga_helm": ["Head", "crown", Vector3(0, 0.05, 0.04), 1.05], &"ga_shade": ["Head", "crown", Vector3(0, 0.02, 0.04), 1.25],
	&"ga_glasses": ["Head", "eyes", Vector3(0, 0.0, -0.20), 1.0], &"ga_monocle": ["Head", "eyes", Vector3(0.17, 0.0, -0.20), 1.0],
	&"ga_mustache": ["Head", "eyes", Vector3(0, -0.20, -0.30), 1.0],
	&"cr_boater": ["Head", "crown", Vector3(0, 0.08, 0.02), 1.0], &"cr_vest": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"cr_mustache": ["Head", "eyes", Vector3(0, -0.20, -0.30), 1.0],
	&"vg_pomp": ["Head", "crown", Vector3(0, -0.15, -0.05), 1.0], &"vg_suit": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"vg_wig": ["Head", "crown", Vector3.ZERO, 1.0], &"vg_shades": ["Head", "eyes", Vector3(0, 0.0, -0.20), 1.0],
	&"vg_visor": ["Head", "crown", Vector3(0, 0.03, -0.05), 1.16], &"vg_cap": ["Head", "crown", Vector3(0, 0.0, 0.0), 1.0],
	&"vg_bellhat": ["Head", "crown", Vector3(0, 0.05, 0.02), 1.0], &"vg_specs": ["Head", "eyes", Vector3(0, 0.0, -0.21), 1.0],
	&"vg_camera": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0], &"vg_shirt": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"vg_lei": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0], &"vg_belljacket": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"vs_glasses": ["Head", "eyes", Vector3(0, 0.0, -0.21), 1.0],
	&"sf_shades": ["Head", "eyes", Vector3.ZERO, 1.0], &"sf_whistle": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"cmc_helmet": ["Head", "crown", Vector3(0, 0.02, -0.02), 1.0],
	&"du_cloak": ["Chest1", Vector3.ZERO, Vector3.ZERO, 1.0], &"du_hood": ["Head", "crown", Vector3.ZERO, 1.0], &"du_hood_back": ["Head", "crown", Vector3.ZERO, 1.0],
	&"du_amulet": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0], &"du_doorstop": ["Neck", Vector3.ZERO, Vector3.ZERO, 1.0],
	&"du_beard": ["Head", "eyes", Vector3.ZERO, 1.0], &"du_hush": ["Head", "eyes", Vector3.ZERO, 1.0], &"aj_hat": ["Head", "crown", Vector3(0, 0.0, 0.02), 1.0],
	&"lz_frazzle": ["Head", "crown", Vector3(0, 0.05, 0.02), 1.6], &"lz_nest": ["Head", "crown", Vector3(0, 0.02, 0.06), 0.9],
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
	var body := bare(who, on)
	clothe(body, who)
	return body


## The two halves of make(), for whoever has a frame for each.
static func bare(who: String, on: Node3D) -> Node3D:
	var body := PonyVisuals.build(_record(who))
	on.add_child(body)
	return body


static func look_of(who: String) -> Dictionary:
	return LOOKS[who] if LOOKS.has(who) else TOURISTS[int(who.trim_prefix("tourist"))][0] if who.begins_with("tourist") \
		else GUESTS[int(who.trim_prefix("guest"))][0]


## Her donor's record with her own look in it: so she can be ordered like anypony (PonyVisuals.order), her mane grafted
## on a worker and her paint in a frame of its own.
static var _records := {}


static func _record(who: String) -> PonyData:
	if not _records.has(who):
		var r := (load("res://data/ponies/%s.tres" % look_of(who).donor) as PonyData).duplicate() as PonyData
		r.look = look_of(who)
		r.wears = []
		r.set_meta(PonyVisuals.AS, who)
		_records[who] = r
	return _records[who]


## Ordered, and is she ready? (Yes at once where there is no picture.)
static func at_hand(who: String) -> bool:
	return PonyVisuals.at_hand(_record(who))


static func clothe(body: Node3D, who: String) -> void:
	for k in CLOTHE_IN:
		clothe_step(body, who, k)


## Her things on her; all of them one piece; her shadow and her coat one piece each. For whoever has a frame for each:
## all three in one were 20 to 26 ms.
const CLOTHE_IN := 3
static func clothe_step(body: Node3D, who: String, k: int) -> void:
	match k:
		0:
			_put_all_on(body, who)
		1:
			# Celestia's crown and mane, and Moondancer's things, come off or change by themselves.
			if who.begins_with("tourist") or who.begins_with("guest") or who in ["guard", "dame", "blueblood"]:
				one_cloth(body)
			_spare(body)
			_sums_ahead(body)
		2:
			if ToonStyler.shading_enabled:
				_lean(body)
			var a := body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
			if a != null:
				for gait: StringName in [&"idle", &"walk", &"trot"]:
					if a.has_animation(gait):
						a.get_animation(gait).loop_mode = Animation.LOOP_LINEAR
				a.play(&"idle")


static func _put_all_on(body: Node3D, who: String) -> void:
	var tourist := who.begins_with("tourist")
	match who:
		"celestia", "luna":
			_sister(body, who)
		"moondancer":
			put_on(body, &"ga_sweater")
			put_on(body, &"ga_glasses")
		"flim", "flam":
			put_on(body, &"cr_vest")
			put_on(body, &"cr_boater")
			if who == "flam":
				put_on(body, &"cr_mustache")
		"gladmane":
			put_on(body, &"vg_suit")
			put_on(body, &"vg_pomp")
		"guard":
			put_on(body, &"ga_armor")
			put_on(body, &"ga_helm")
		"dame":
			put_on(body, &"ga_gown", Color("ffc4e4"))
			put_on(body, &"ga_bodice", Color("ffc4e4"))
			put_on(body, &"ga_tiara")
		_:
			if tourist:
				var on_: Dictionary = TOURISTS[int(who.trim_prefix("tourist"))][1]
				for id: StringName in on_:
					put_on(body, id, Color(on_[id]) if on_[id] != "" else Color.WHITE)
			if who.begins_with("guest"):
				var row: Array = GUESTS[int(who.trim_prefix("guest"))]
				if row[1] != "":
					put_on(body, &"ga_gown", Color(row[1]))
					put_on(body, &"ga_bodice", Color(row[1]))
				put_on(body, row[2], Color(row[1]) if row[1] != "" else Color.WHITE)


## His great wave of hair, moved from how it sits on him: its own rotation is the head bone's, and written over it lay on his face.
static func hair_at(body: Node, turn := Vector3.ZERO, size := 1.0) -> void:
	var h := body.find_child("Wear_vg_pomp", true, false) as Node3D
	if h == null or h.get_child_count() == 0:
		return
	var c := h.get_child(0) as Node3D
	if not c.has_meta(&"rest"):
		c.set_meta(&"rest", c.basis)
	c.basis = (c.get_meta(&"rest") as Basis) * Basis.from_euler(turn) * Basis.from_scale(Vector3.ONE * size)


# --- cheap to draw ----------------------------------------------------------------------------------
# Twelve guests, and each had on eleven pieces of cloth in as many colors: thirteen draws of gown to eight of pony, all
# again in the shadows. ALL SHE HAS ON IS ONE PIECE now: one mesh hung on the bones it hangs from, its colors swatches
# of one picture that everypony here shares.

const SWATCHES := Vector2i(16, 16)
const PX := 4
static var _cloth: Array[ShaderMaterial] = [null, null]
static var _swatch := {}
static var _read := {}


## The game's palette, and under it room for a hundred and twenty-eight colors of our own; and the same, gray.
static func cloth(is_gray := false) -> ShaderMaterial:
	var k := int(is_gray)
	if _cloth[k] == null:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_galacloth"
		src.albedo_texture = _picture(is_gray)
		_cloth[k] = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	return _cloth[k]


static func _picture(is_gray: bool) -> ImageTexture:
	var pal := (load(GameProps.DIR + "palette.png") as Texture2D).get_image()
	if pal.is_compressed():
		pal.decompress()
	pal.convert(Image.FORMAT_RGBA8)
	pal.clear_mipmaps()
	var img := Image.create(SWATCHES.x * PX, SWATCHES.y * PX, false, Image.FORMAT_RGBA8)
	img.blit_rect(pal, Rect2i(Vector2i.ZERO, pal.get_size()), Vector2i.ZERO)
	for c: Color in _swatch:
		var i: int = _swatch[c]
		img.fill_rect(Rect2i(i % SWATCHES.x * PX, (SWATCHES.y / 2 + i / SWATCHES.x) * PX, PX, PX), c)
	if is_gray:
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, dull(img.get_pixel(x, y)))
	return ImageTexture.create_from_image(img)


static var _wet := false
## The new colors go on the picture: once when all she wears has been looked at, not once a color.
static func _paint() -> void:
	if not _wet:
		return
	_wet = false
	for k in 2:
		if _cloth[k] != null:
			var t := _picture(k == 1)
			# (And on what she wears far off, without lines: every color but the first few was black there.)
			for m: Variant in [_cloth[k], _cloth[k].next_pass, _cloth[k].get_meta(ToonStyler.BARE_META, null)]:
				if m != null:
					(m as ShaderMaterial).set_shader_parameter(&"albedo_texture", t)


## Where that color is on the picture; a new one is painted on (_paint).
static func _uv(c: Color) -> Vector2:
	if not _swatch.has(c):
		_swatch[c] = mini(_swatch.size(), SWATCHES.x * SWATCHES.y / 2 - 1)
		_wet = true
	var i: int = _swatch[c]
	return Vector2(i % SWATCHES.x + 0.5, SWATCHES.y / 2.0 + i / SWATCHES.x + 0.5) / Vector2(SWATCHES)


static func _arrays(mesh: Mesh, i: int) -> Array:
	var key := "%s %d" % [mesh.resource_path, i]
	if mesh.resource_path == "":
		return mesh.surface_get_arrays(i)
	if not _read.has(key):
		_read[key] = mesh.surface_get_arrays(i)
	return _read[key]


## Everything she wears, taken off and put on again as one.
static func one_cloth(body: Node3D) -> MeshInstance3D:
	var sk := skeleton(body)
	if sk == null:
		return null
	var at := PackedVector3Array()
	var way := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tris := PackedInt32Array()
	var skin := Skin.new()
	var shade := false
	for n in sk.get_children():
		var hung := n as BoneAttachment3D
		if hung == null or not String(hung.name).begins_with("Wear_"):
			continue
		var bone := hung.bone_idx
		var bind := skin.get_bind_count()
		skin.add_named_bind(sk.get_bone_name(bone), sk.get_bone_global_rest(bone).affine_inverse())
		for mi: MeshInstance3D in hung.find_children("*", "MeshInstance3D", true, false):
			var xf := sk.get_bone_global_rest(bone) * Accessories._relative(hung, mi)
			var turn := xf.basis.inverse().transposed()
			shade = shade or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for i in mi.mesh.get_surface_count():
				var a := _arrays(mi.mesh, i)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var m := mi.get_active_material(i)
				var pal: bool = m != null and m.resource_name == "m_pal"
				var tone := Vector2.ZERO
				if not pal:
					var c: Variant = (m as ShaderMaterial).get_shader_parameter(&"albedo") if m is ShaderMaterial else (m as BaseMaterial3D).albedo_color if m is BaseMaterial3D else Color.WHITE
					tone = _uv(c if c is Color else Color.WHITE)
				var from := at.size()
				for k in v.size():
					at.append(xf * v[k])
					way.append((turn * nn[k]).normalized())
					uv.append((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[k] * Vector2(1.0, 0.5) if pal else tone)
					bones.append_array([bind, 0, 0, 0])
					weights.append_array([1.0, 0.0, 0.0, 0.0])
				var idx: Variant = a[Mesh.ARRAY_INDEX]
				if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
					for j: int in idx:
						tris.append(from + j)
				else:
					for j in v.size():
						tris.append(from + j)
		sk.remove_child(hung)
		hung.queue_free()
	if at.is_empty():
		return null
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_NORMAL] = way
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	var out := MeshInstance3D.new()
	out.name = "Cloth"
	out.mesh = mesh
	out.skin = skin
	sk.add_child(out)
	out.skeleton = NodePath("..")
	_paint()
	out.set_surface_override_material(0, cloth())
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## A pony comes in ten pieces and her face in five more, and every one of them was drawn again for each of the sun's
## maps. HER SHADOW IS ONE PIECE (her body, head, mane, tail and what she has on; no teeth), and so is her coat from
## the neck down. The pieces keep the bones they had. The same donor's are made once,
## and kept only as long as somepony wears them.
static var _merged := {}
const NO_SHADOW := ["teeth", "eyeball_r", "eyeball_l", "eyelashes", "tongue", "eyebrow"]


## What goes into the one shadow and the one coat: [dark rows, coat rows, the shadow she has already].
static func _rows(sk: Skeleton3D) -> Array:
	var dark: Array = []
	var coat: Array = []
	# (Her own one shadow, actors/pony/pony_parts.gd, goes into the one with her clothes in it.)
	var bare := sk.get_node_or_null(^"Shade") as MeshInstance3D
	if bare != null:
		dark.append([bare, 0])
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() != sk or not mi.visible or mi.skin == null or mi.mesh == null:
			continue
		var what := String(mi.name).to_lower()
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and not (src != null and src.resource_name in NO_SHADOW):
				dark.append([mi, i])
		if mi.mesh.get_surface_count() == 1 and mi.mesh.get_blend_shape_count() == 0 and ["_bodies_", "_ears_", "_hooves_"].any(func(k: String) -> bool: return what.contains(k)):
			if coat.is_empty() or _same(coat[0][0].get_active_material(0), mi.get_active_material(0)):
				coat.append([mi, 0])
	return [dark, coat, bare]


static func _lean(body: Node3D) -> void:
	var sk := skeleton(body)
	if sk == null:
		return
	var rows := _rows(sk)
	var dark: Array = rows[0]
	var coat: Array = rows[1]
	var bare: MeshInstance3D = rows[2]
	if dark.is_empty() or (bare != null and dark.size() == 1):
		return
	var shade := _as_one(dark, false)
	shade.name = "Shade"
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.set_surface_override_material(0, (dark[0][0] as MeshInstance3D).get_active_material(dark[0][1]))
	if coat.size() > 1:
		var one := _as_one(coat, true)
		one.name = "Coat"
		one.set_meta(&"of", coat[0][0])
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.set_surface_override_material(0, (coat[0][0] as MeshInstance3D).get_active_material(0))
		sk.add_child(one)
		one.skeleton = NodePath("..")
	for r: Array in dark:
		(r[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bare != null:
		sk.remove_child(bare)
		bare.free()
	if coat.size() > 1:
		for r: Array in coat:
			(r[0] as MeshInstance3D).visible = false
	sk.add_child(shade)
	shade.skeleton = NodePath("..")


## Painted alike, with no picture: one can stand for the other.
static func _same(a: Material, b: Material) -> bool:
	var x := a as ShaderMaterial
	var y := b as ShaderMaterial
	return x != null and y != null and x.shader == y.shader and x.get_shader_parameter(&"use_texture") != true and y.get_shader_parameter(&"use_texture") != true \
		and x.get_shader_parameter(&"albedo") == y.get_shader_parameter(&"albedo") and x.get_shader_parameter(&"ahead") == y.get_shader_parameter(&"ahead")


## [[mesh instance, surface], ...] as one skinned mesh of one surface. All of them hang from the same skeleton.
static func _as_one(rows: Array, lit: bool) -> MeshInstance3D:
	var key := _key(rows, lit)
	var kept: Array = _merged.get(key, [])
	var mesh: ArrayMesh = kept[0].get_ref() if not kept.is_empty() else null
	var skin: Skin = kept[1].get_ref() if not kept.is_empty() else null
	if mesh == null or skin == null:
		var job: Dictionary = _sums.get(key, {})
		if job.is_empty():
			job = _plan(rows)
			_sum(job.parts, job.out)
		else:
			_sums.erase(key)
			Reader.done(job.task)
			WorkerThreadPool.wait_for_task_completion(job.task)
		skin = job.skin
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, job.out.all)
		_merged[key] = [weakref(mesh), weakref(skin)]
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.skin = skin
	return out


static func _key(rows: Array, lit: bool) -> String:
	var key := "lit" if lit else "dark"
	for r: Array in rows:
		var m: Mesh = (r[0] as MeshInstance3D).mesh
		key += " %s:%d" % [m.resource_path if m.resource_path != "" else str(m.get_instance_id()), r[1]]
	return key


## THE SUM OF THEM ON A WORKER (lag map, 2026-12-31): thirty thousand points gone through here were 20 to 65 ms of one
## frame of the ride up. The points are read here and only counted together there: no node, no mesh, no file.
const Reader := preload("res://systems/reader.gd")
## key -> {task, skin, parts, out}
static var _sums := {}


static func _sums_ahead(body: Node3D) -> void:
	var sk := skeleton(body)
	if sk == null or Reader.no_picture or not ToonStyler.shading_enabled:
		return
	var rows := _rows(sk)
	if (rows[0] as Array).is_empty() or (rows[2] != null and (rows[0] as Array).size() == 1):
		return
	for lit: bool in [false, true]:
		var of: Array = rows[1] if lit else rows[0]
		if lit and of.size() < 2 or not Reader.has_room():
			continue
		var key := _key(of, lit)
		var kept: Array = _merged.get(key, [])
		if _sums.has(key) or not kept.is_empty() and kept[0].get_ref() != null and kept[1].get_ref() != null:
			continue
		var job := _plan(of)
		job.task = WorkerThreadPool.add_task(_sum.bind(job.parts, job.out), false, "Pony in one piece")
		Reader.task(job.task)
		_sums[key] = job


static func sums_done() -> bool:
	return _sums.values().all(func(job: Dictionary) -> bool: return WorkerThreadPool.is_task_completed(job.task))


## On the way out (game_state.gd).
static func drain() -> void:
	for job: Dictionary in _sums.values():
		Reader.done(job.task)
		WorkerThreadPool.wait_for_task_completion(job.task)
	_sums.clear()


static func _plan(rows: Array) -> Dictionary:
	var skin := Skin.new()
	var had: Array[Skin] = []
	var first: Array[int] = []
	var parts := []
	for r: Array in rows:
		var mi: MeshInstance3D = r[0]
		var k := had.find(mi.skin)
		if k < 0:
			k = had.size()
			had.append(mi.skin)
			first.append(skin.get_bind_count())
			for b in mi.skin.get_bind_count():
				skin.add_bind(mi.skin.get_bind_bone(b), mi.skin.get_bind_pose(b))
				skin.set_bind_name(first[k] + b, mi.skin.get_bind_name(b))
		parts.append([mi.mesh.surface_get_arrays(r[1]), first[k]])
	return {"skin": skin, "parts": parts, "out": {}}


## ON A WORKER, or here.
static func _sum(parts: Array, out: Dictionary) -> void:
	var at := PackedVector3Array()
	var way := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tris := PackedInt32Array()
	for part: Array in parts:
		var a: Array = part[0]
		var first: int = part[1]
		var from := at.size()
		var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		at.append_array(a[Mesh.ARRAY_VERTEX])
		# (A shadow by itself has no normals.)
		if a[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			way.append_array(a[Mesh.ARRAY_NORMAL])
		else:
			way.resize(from + n)
		var u: Variant = a[Mesh.ARRAY_TEX_UV]
		if u is PackedVector2Array and (u as PackedVector2Array).size() == n:
			uv.append_array(u)
		else:
			uv.resize(from + n)
		var bb: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ww: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bb.size() / n
		if per == 4 and first == 0:
			bones.append_array(bb)
			weights.append_array(ww)
		else:
			for v in n:
				# (Eight bones to a point: the four that pull hardest come first.)
				for j in 4:
					bones.append(bb[v * per + j] + first)
					weights.append(ww[v * per + j])
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		for j: int in idx if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty() else range(n):
			tris.append(from + j)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_NORMAL] = way
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = tris
	out["all"] = all


## Nopony sees a tongue across a ballroom, nor an eyebrow's shadow.
static func _spare(body: Node3D) -> void:
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var what := String(mi.name).to_lower()
		if what.contains("tongue"):
			mi.visibility_range_end = 9.0
		elif what.contains("eyebrow"):
			mi.visibility_range_end = 20.0
		if what.contains("tongue") or what.contains("eyebrow") or what.contains("ears"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func build(look: PonyLook) -> Node3D:
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var body := PonyVisuals.build(data, "", look.parts.duplicate())
	PonyPaint.apply(body, look)
	return body


## One for a scene: she speaks, looks and turns like any other (encounters/stage_actor.gd).
static func actor(parent: Node, who: String, at: Vector3, yaw := 0.0, dressed := true) -> StageActor:
	var a := StageActor.new()
	a.name = "Actor_" + who
	a.id = StringName(who)
	parent.add_child(a)
	a.body = make(who, a) if dressed else bare(who, a)
	a.anim = a.body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	a.acting = PonyActing.attach(a.body)
	a.life = StageActor.PonyLifeScript.attach(a.body, a, a.anim)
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
	var sk := skeleton(body)
	var one := sk.get_node_or_null(^"Cloth") as MeshInstance3D if sk != null else null
	if one != null:
		one.set_surface_override_material(0, cloth(true))
	var coat := sk.get_node_or_null(^"Coat") as MeshInstance3D if sk != null else null
	if coat != null:
		coat.set_surface_override_material(0, (coat.get_meta(&"of") as MeshInstance3D).get_active_material(0))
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
		if String(mi.name).contains("Eye") or String(mi.name).contains("Iris") or String(mi.name).contains("Teeth") or mi.name == &"Shade":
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
			PartGraft.fit_skin(m, m.get_node(m.skeleton) as Skeleton3D, sk)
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
