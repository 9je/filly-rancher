extends Node3D
## THE GLOW ROUND A UNICORN'S HORN, and round what it holds up (owner, 2026-12-25: "I want that horn effect show style
## colored properly when unicorn magic gets used"). Drawn as the show draws it: shaders/magic_aura.gdshader has what the
## wiki's pictures show. No light and no blur; one draw a horn, one for each thing held.
##
##   HornGlow.cast(who, 1.5)             lights, burns that long, goes out
##   HornGlow.cast(who, 2.0, [doll])     and the doll is in it
##   HornGlow.flare(who)                 a big spell: it leaps
##   HornGlow.keep(who, self)            burns till fade(who), or till `self` is gone
##
## `who` is a StageActor, a Pony, the player or a body. A pony without a horn: nothing happens, so nobody need ask.
## What lights in a film goes out with it, skipped or not.
const Me := preload("res://systems/horn_glow.gd")
const AURA := preload("res://shaders/magic_aura.gdshader")
const WRAP := preload("res://shaders/magic_wrap.gdshader")
## Outlines of the things that get held (scenes/test/bake_magic_hulls.gd). What has none wears the band on its own meshes.
const HULLS := "res://data/magic_hulls/%s.res"
const RISE := 6.5
const FALL := 4.0
const META := &"horn_glow"
## On an actor or a body: a color of its own (gala_folk.gd's guests get theirs from their eyes).
const COLOR_META := &"magic_color"

## WHOSE IS WHAT COLOR. (P): seen in the named picture on mlp.fandom.com, 2026-12-25; (W): said on its page "Magic".
const COLORS := {
	&"twilight": Color("ee3d9c"),         # W magenta, the star of her mark; P Twilight_uses_magic_S4E13
	&"rarity": Color("62bdf0"),           # W light blue; P Rarity_levitating_a_camera_S6E3
	&"trixie": Color("f28fcb"),           # W pink; P Trixie_levitating_an_apple_core_S7E2, ..._silverware_S6E6
	&"starlightglimmer": Color("3fd9b4"), # W light turquoise; P Starlight_Glimmer_using_her_magic_S7E14
	&"sweetiebelle": Color("9ee87e"),     # P Sweetie_Belle_concentrating_her_magic_S5E6: pale green
	&"lyra": Color("f3bd45"),             # P Unicorns_being_drained_of_magic_S4E25: amber, as her eyes
	&"minuette": Color("efd07a"),         # P Minuette_uses_magic_S5E12: pale gold (S4E25 has it blue)
	&"moondancer": Color("f2909f"),       # P Moon_Dancer_levitating_the_tower_key_S5E12: rose
	&"vinylscratch": Color("d94fd0"),     # P DJ_Pon-3_levitating_Pinkie's_vinyl_record_S6E9 (S1E14 has it pale blue)
	&"nightlight": Color("efe06a"),       # P Night_Light_levitating_a_model_sun_S7E22: pale yellow
	&"shiningarmor": Color("e0429c"),     # W magenta; P Shining_Armor_levitates_crown_off_his_head_S9E4
	&"sunsetshimmer": Color("3fe3a0"),    # W it varies; P Sunset_levitating_Twilight's_crown_EG: greenish blue
	&"flim": Color("5fe04a"),             # W green; P Flim_and_Flam_levitating_bottles_of_tonic_S4E20
	&"flam": Color("5fe04a"),
	&"celestia": Color("f9e84e"),         # W yellow; P Princess_Celestia_blasting_her_magic_S9E2
	&"luna": Color("86a8f5"),             # P Princess_Luna_levitating_the_crown_S9E4: pale blue
	&"pokeypierce": Color("f2c648"),      # no picture of him at it: his eyes (Royal_Pin_firing_ice_arrows_S4E24)
	&"blueblood": Color("6ab4ec"),        # no picture of him at it: his eyes
}
## Trixie with the Alicorn Amulet on (W red; P Trixie_about_to_use_magic_on_Rainbow_S3E05). Nothing here has it yet.
const AMULET := Color("e8283a")
const PLAIN := Color("f07ad0")

var color := PLAIN
var tip := Vector3.ZERO
var on := false
var level := 0.0
var power := 1.0
var _left := 0.0
var _leap := 0.0
var _by: WeakRef
var _in_film := false
var _who: WeakRef
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _horn: MeshInstance3D
## [the thing (weak), its hull or the meshes that wear the band, material, how much of it, letting go]
var _held: Array[Dictionary] = []


# --- to be called ----------------------------------------------------------------------------------------------------

static func cast(who: Node, secs := 1.4, things: Array = [], much := 1.0) -> Node3D:
	var g := of(who)
	if g != null:
		g.call(&"light", secs, null, things, much)
	return g


static func keep(who: Node, by: Node, things: Array = [], much := 1.0) -> Node3D:
	var g := of(who)
	if g != null:
		g.call(&"light", INF, by, things, much)
	return g


## A big spell: it leaps to twice its size for a moment. Lit first if it was not.
static func flare(who: Node, secs := 0.9) -> Node3D:
	var g := of(who)
	if g != null:
		if not g.on:
			g.call(&"light", secs, null, [], 1.0)
		g._leap = 1.0
		g.set_process(true)
	return g


static func fade(who: Variant) -> void:
	if is_instance_valid(who) and (who as Node).has_meta(META):
		var g: Variant = (who as Node).get_meta(META)
		if is_instance_valid(g):
			g.call(&"out")


## Gone this very frame.
static func stop(who: Variant) -> void:
	if is_instance_valid(who) and (who as Node).has_meta(META):
		var g: Variant = (who as Node).get_meta(META)
		if is_instance_valid(g):
			g.call(&"out", true)


## Where her horn ends, in the world; above her if she has none.
static func tip_of(who: Node3D) -> Vector3:
	var g := of(who)
	return g.global_transform * (g.tip as Vector3) if g != null else who.global_position + Vector3(0, 1.9, 0)


## Hers, made the first time it is asked for. Null: no horn.
static func of(who: Node) -> Node3D:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return null
	if who.has_meta(META):
		var had: Variant = who.get_meta(META)
		if is_instance_valid(had) and (had as Node).is_inside_tree() and is_instance_valid(had._horn) and had._horn.visible:
			return had
	var horn := horn_of(who)
	if horn == null:
		return null
	var g := Me.new()
	g.name = "HornGlow"
	if not g._put_on(horn):
		g.free()
		return null
	g._who = weakref(who)
	who.set_meta(META, g)
	return g


static func horn_of(who: Node) -> MeshInstance3D:
	# (The player's old body and her new one are never both in the tree.)
	for m: MeshInstance3D in who.find_children("*orn*", "MeshInstance3D", true, false):
		if m.visible and m.mesh != null and (m.name.begins_with("Base_Horn") or "feral_horns" in m.name):
			return m
	return null


static func color_of(who: Node) -> Color:
	if who.has_meta(COLOR_META):
		return who.get_meta(COLOR_META)
	if who.has_method(&"current_look"):
		var worn := who.call(&"current_look") as PonyLook
		if worn != null:
			return color_for(worn)
	if who is StageActor:
		var a := who as StageActor
		if a.body != null and a.body.has_meta(COLOR_META):
			return a.body.get_meta(COLOR_META)
		return COLORS.get(a.id, PLAIN)
	if who.has_method(&"get_data") and who.call(&"get_data") != null:
		if who.has_method(&"is_stock") and bool(who.call(&"is_stock")):
			return color_for(who.call(&"look"))
		return COLORS.get(StringName(who.call(&"get_data").id), PLAIN)
	return PLAIN


## Anypony's: "usually matching the color of their eyes or a prominent color of their cutie mark" (W). The first of those
## that can be told from her coat; as light and as bright as magic is.
static func color_for(look: PonyLook) -> Color:
	var from: Array[Color] = []
	if look.mark_png.is_empty() and not look.mark.is_empty():
		from.append(look.mark.get("a", Color.WHITE))
		from.append(look.mark.get("b", Color.WHITE))
	from.append(look.eyes)
	from.append(look.mane)
	var best := look.eyes
	var most := -1.0
	for c in from:
		var shine := lit(c)
		var far := Vector3(shine.r - look.coat.r, shine.g - look.coat.g, shine.b - look.coat.b).length()
		if c.s > 0.25 and far > 0.42:
			return shine
		if c.s > 0.12 and far > most:
			most = far
			best = c
	return lit(best)


static func lit(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s, 0.5, 0.78) if c.s > 0.06 else 0.12, maxf(c.v, 0.92))


# --- hers ------------------------------------------------------------------------------------------------------------

func light(secs: float, by: Node, things: Array, much: float) -> void:
	on = true
	power = much
	_left = secs
	_by = weakref(by) if by != null else null
	_in_film = Cinematic.is_playing()
	color = color_of(_who.get_ref())
	_mat.set_shader_parameter(&"tint", color)
	for t: Variant in things:
		hold(t)
	set_process(true)


func out(now := false) -> void:
	on = false
	_leap = 0.0
	for h in _held:
		h.go = true
	if now:
		level = 0.0
		for h in _held:
			h.k = 0.0
		_process(0.0)


## `thing` in her light, as long as it burns or till drop().
func hold(thing: Variant, wide := 0.06) -> void:
	if not is_instance_valid(thing):
		return
	for h in _held:
		if h.of.get_ref() == thing:
			h.go = false
			return
	var m := ShaderMaterial.new()
	m.shader = WRAP
	m.set_shader_parameter(&"tint", color)
	m.set_shader_parameter(&"wide", wide)
	m.set_shader_parameter(&"power", 0.0)
	m.set_shader_parameter(&"seed", randf() * 6.0)
	_held.append({"of": weakref(thing), "in": band(thing, m), "mat": m, "k": 0.0, "go": false})
	set_process(true)


## Out of her light, and she keeps hers on.
static func drop(who: Variant, thing: Variant) -> void:
	if not is_instance_valid(who) or not (who as Node).has_meta(META):
		return
	var g: Variant = (who as Node).get_meta(META)
	if not is_instance_valid(g):
		return
	for h: Dictionary in g._held:
		if h.of.get_ref() == thing:
			h.go = true


func holds(thing: Variant) -> bool:
	return _held.any(func(h: Dictionary) -> bool: return h.of.get_ref() == thing and not h.go)


## The band round `thing`: [its hull], or its own meshes with it over them.
static func band(thing: Node3D, m: ShaderMaterial) -> Array:
	var id := thing.scene_file_path.get_file().get_basename()
	if id != "" and ResourceLoader.exists(HULLS % id):
		var n := MeshInstance3D.new()
		n.name = "MagicBand"
		n.mesh = load(HULLS % id)
		m.set_shader_parameter(&"shells", 1.0)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 0.2
		thing.add_child(n)
		return [weakref(n), true]
	var worn: Array = [null, false]
	var all := thing.find_children("*", "MeshInstance3D", true, false)
	if thing is MeshInstance3D:
		all.append(thing)
	for mi: MeshInstance3D in all:
		if mi.visible and mi.material_overlay == null and mi.name != &"Shade":
			mi.material_overlay = m
			worn.append(weakref(mi))
	return worn


static func unwrap(worn: Array, m: ShaderMaterial) -> void:
	for w: Variant in worn:
		var mi: MeshInstance3D = w.get_ref() if w is WeakRef else null
		if mi == null:
			continue
		if worn[1]:
			mi.queue_free()
		elif mi.material_overlay == m:
			mi.material_overlay = null


func _process(delta: float) -> void:
	if on:
		_left -= delta
		if _left <= 0.0 or _in_film and not Cinematic.is_playing() \
				or _by != null and (_by.get_ref() == null or not (_by.get_ref() as Node).is_inside_tree()):
			on = false
	level = minf(1.0, level + delta * RISE) if on else maxf(0.0, level - delta * FALL)
	_leap = maxf(0.0, _leap - delta * 1.8)
	# In it goes with a little too much, and settles.
	var burn := ease(level, 0.6) * power + (0.22 * sin(level * PI) if on else 0.0) + 0.9 * smoothstep(0.0, 1.0, _leap) * level
	_mesh.visible = level > 0.0
	_mat.set_shader_parameter(&"power", burn)
	var seen := 1.0
	if is_instance_valid(_horn):
		# (The lens has you thinned out, char_game.gd and camera_rig.gd: your magic goes with you.)
		var d: Variant = _horn.get_instance_shader_parameter(&"dither_fade")
		seen = d if d is float else 1.0
	_mat.set_shader_parameter(&"shown", seen)
	for i in range(_held.size() - 1, -1, -1):
		var h := _held[i]
		# (Let go once is let go: lit again for something else, it is not still up there.)
		h.go = h.go or not on
		var is_on: bool = on and not h.go and h.of.get_ref() != null
		h.k = minf(1.0, float(h.k) + delta * RISE) if is_on else maxf(0.0, float(h.k) - delta * FALL)
		(h.mat as ShaderMaterial).set_shader_parameter(&"power", ease(h.k, 0.6) + (0.3 * sin(float(h.k) * PI) if is_on else 0.0))
		if h.k <= 0.0 and not is_on:
			unwrap(h.in, h.mat)
			_held.remove_at(i)
	if not on and level <= 0.0 and _held.is_empty():
		set_process(false)


func _exit_tree() -> void:
	for h in _held:
		unwrap(h.in, h.mat)
	_held.clear()
	on = false
	level = 0.0
	if _mesh != null:
		_mesh.visible = false


# --- its shape, off the horn -----------------------------------------------------------------------------------------

func _put_on(horn: MeshInstance3D) -> bool:
	var s := shape_of(horn)
	if s.is_empty():
		return false
	_horn = horn
	tip = s.tip
	_mat = ShaderMaterial.new()
	_mat.shader = AURA
	for k: StringName in [&"foot", &"way", &"long"]:
		_mat.set_shader_parameter(k, s[k])
	_mat.set_shader_parameter(&"seed", randf() * 6.0)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Aura"
	_mesh.mesh = s.mesh
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.extra_cull_margin = 0.4
	_mesh.visibility_range_end = 70.0
	_mesh.visible = false
	add_child(_mesh)
	set_process(false)
	if horn.skin == null:
		# Bone-parented already (the Mane Six's rigs).
		transform = horn.transform
		horn.get_parent().add_child(self)
		return true
	var sk := horn.get_node_or_null(horn.skeleton) as Skeleton3D
	if sk == null:
		return false
	var bind: int = s.bind
	var bone := sk.find_bone(horn.skin.get_bind_name(bind)) if horn.skin.get_bind_name(bind) != &"" else horn.skin.get_bind_bone(bind)
	if bone < 0:
		return false
	var at := sk.get_node_or_null(^"MagicHorn") as BoneAttachment3D
	if at == null:
		at = BoneAttachment3D.new()
		at.name = "MagicHorn"
		sk.add_child(at)
		at.bone_name = sk.get_bone_name(bone)
	for c in at.get_children():
		c.queue_free()
	transform = horn.skin.get_bind_pose(bind)
	at.add_child(self)
	return true


## Horns come in a few sizes and hundreds of bodies: one shape for each size, kept.
static var _shapes := {}
## Measured ahead by the same script as the hulls: reading a mesh back off the card in the middle of a game is a hitch.
const HORNS := "res://data/magic_hulls/horns.res"


static func shape_of(horn: MeshInstance3D) -> Dictionary:
	if _shapes.is_empty() and ResourceLoader.exists(HORNS):
		_shapes = (load(HORNS).get_meta(&"horns") as Dictionary).duplicate()
	var box := horn.mesh.get_aabb()
	var key := "%s %s" % [box.position.snappedf(0.001), box.size.snappedf(0.001)]
	if _shapes.has(key):
		return _shapes[key]
	var all := PackedVector3Array()
	var bind := 0
	for i in horn.mesh.get_surface_count():
		var arrays := horn.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for k in range(0, v.size(), 5):
			all.append(v[k])
		if i == 0 and arrays[Mesh.ARRAY_BONES] != null:
			bind = arrays[Mesh.ARRAY_BONES][0]
	if all.is_empty():
		return {}
	var mid := Vector3.ZERO
	var top := all[0]
	for v in all:
		mid += v
		if v.y > top.y:
			top = v
	mid /= all.size()
	var way := (top - mid).normalized()
	var low := INF
	var high := -INF
	var thick := 0.0
	for v in all:
		var h := (v - mid).dot(way)
		low = minf(low, h)
		high = maxf(high, h)
		thick = maxf(thick, (v - mid - way * h).length())
	var long := high - low
	var foot := mid + way * low
	var out := {"foot": foot, "way": way, "long": long, "tip": foot + way * long, "bind": bind, "mesh": _build(foot, way, long, thick)}
	_shapes[key] = out
	return out


const ROUND := 22
const RINGS := 18


static func _build(foot: Vector3, way: Vector3, long: float, thick: float) -> ArrayMesh:
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
	var other := way.cross(side)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	# How far out it stands at `s` (0 under her forelock, 1 the end of the lick).
	var from := -0.1
	var to := 1.34
	var wide := func(s: float) -> float:
		var u := lerpf(from, to, s)
		var r := thick * (1.0 - 0.72 * clampf(u, 0.0, 1.0)) + thick * 0.78
		var low := clampf((u - from) / 0.22, 0.0, 1.0)
		var high := clampf((to - u) / 0.62, 0.0, 1.0)
		return r * sqrt(1.0 - pow(1.0 - low, 2.0)) * pow(high, 0.7)
	for j in RINGS + 1:
		var s := float(j) / RINGS
		var r: float = wide.call(s)
		var slope: float = ((wide.call(minf(s + 0.02, 1.0)) as float) - (wide.call(maxf(s - 0.02, 0.0)) as float)) / ((minf(s + 0.02, 1.0) - maxf(s - 0.02, 0.0)) * (to - from) * long)
		for i in ROUND + 1:
			var a := TAU * i / ROUND
			var d := side * cos(a) + other * sin(a)
			verts.append(foot + way * lerpf(from, to, s) * long + d * r)
			norms.append((d - way * slope).normalized())
			uvs.append(Vector2(float(i) / ROUND, s))
			uv2.append(Vector2.ZERO)
			cols.append(Color.BLACK)
	for j in RINGS:
		for i in ROUND:
			var a := j * (ROUND + 1) + i
			var b := a + ROUND + 1
			index.append_array([a, a + 1, b, a + 1, b + 1, b])
	# The little stars.
	for k in 7:
		var a := k * 2.4
		var u := 0.12 + 0.86 * fmod(k * 0.381, 1.0)
		var at := foot + way * u * long + (side * cos(a) + other * sin(a)) * thick * (1.9 - 0.6 * u)
		var first := verts.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			verts.append(at)
			norms.append(way)
			uvs.append(c)
			uv2.append(Vector2(float(k) / 7.0 + 0.03, long * (0.09 if k % 3 else 0.15)))
			cols.append(Color.RED)
		index.append_array([first, first + 1, first + 2, first, first + 2, first + 3, first, first + 2, first + 1, first, first + 3, first + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## While the game loads (shader_warmup.gd tour): the shapes read, hers measured, and both looks drawn on the kind of mesh
## they are worn on. The first spell anypony cast read a file and built its glow in that frame.
static func warm(on: Node3D, who: Node) -> void:
	var horn := horn_of(who) if who != null else null
	if horn != null:
		shape_of(horn)
	elif _shapes.is_empty() and ResourceLoader.exists(HORNS):
		_shapes = (load(HORNS).get_meta(&"horns") as Dictionary).duplicate()
	var mats := materials()
	var meshes: Array = [_shapes.values()[0].mesh if not _shapes.is_empty() else null, null]
	for f in ResourceLoader.list_directory(HULLS.get_base_dir()):
		if f.ends_with(".res") and f != HORNS.get_file():
			meshes[1] = load(HULLS.get_base_dir().path_join(f))
			break
	for i in 2:
		if meshes[i] is Mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = meshes[i]
			mi.material_override = mats[i]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			on.add_child(mi)
			mi.position = Vector3(0.4 * i, 1.0, -3.0)


## For the warm-up (systems/shader_warmup.gd): both looks, once.
static func materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for s: Shader in [AURA, WRAP]:
		var m := ShaderMaterial.new()
		m.shader = s
		out.append(m)
	return out
