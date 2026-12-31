class_name PlaceSign
extends Node3D
## A PAINTED SHOP SIGN: a wooden board with an icon and the place's name, hung over a door or
## nailed to a signpost (owner playtest 2026-10-25: "i cant find the market", "i dont like how
## hard it is to find the build area"). Signs, not floating words: a board with a frame, a
## painted icon and lettering, lit by the same sun as the wall it hangs on.
##
## The icons are drawn here from shapes, once each, so a fresh checkout without the converted
## assets still has its signs.

const MenuStyleScript := preload("res://ui/menu_style.gd")

enum Icon { COIN, CRATE, HOUSE, SCROLL, FENCE, STAR, ARROW, SUN, TRAIN }

const WOOD := Color(0.55, 0.36, 0.22)
const WOOD_DARK := Color(0.33, 0.21, 0.13)
const PAPER := Color(0.97, 0.92, 0.8)
const INK := Color(0.24, 0.15, 0.3)
const ICON_COLOURS := {
	Icon.COIN: Color(0.98, 0.78, 0.2), Icon.CRATE: Color(0.78, 0.54, 0.3),
	Icon.HOUSE: Color(0.93, 0.45, 0.5), Icon.SCROLL: Color(0.55, 0.7, 0.95),
	Icon.FENCE: Color(0.5, 0.75, 0.38), Icon.STAR: Color(0.92, 0.5, 0.95),
	Icon.ARROW: Color(0.96, 0.7, 0.3), Icon.SUN: Color(1.0, 0.82, 0.3),
	Icon.TRAIN: Color(0.94, 0.5, 0.71),
}

## Each Icon's picture in the icon set (tools/make_icons.py).
const ICON_NAMES := {
	Icon.COIN: "coin", Icon.CRATE: "crate", Icon.HOUSE: "house", Icon.SCROLL: "letter",
	Icon.FENCE: "fence", Icon.STAR: "star", Icon.ARROW: "arrow", Icon.SUN: "sun", Icon.TRAIN: "train",
}

## A SIGN STEPS ASIDE FOR THE LENS (overnight bot review, 2026-10-26: the board beside the
## Depot's door filled the screen whenever the third-person camera came up behind it). Solid
## past FAR_M from the camera, MAX_FADE see-through at NEAR_M and closer, measured to the
## nearest point of the board rather than its middle, so a wide board fades at its end too.
const NEAR_M := 1.2
const FAR_M := 3.0
const MAX_FADE := 0.92
## A board on the line from the lens to `subject` (the player; ranch.gd sets it) fades this
## far at any distance: half faded it was a grey sheet across the screen (feel pass
## 2026-10-26, the Pens board at the pen's gate).
const BLOCKING_FADE := 0.96
## At or past this fade the board is not drawn at all.
const HIDE_AT := 0.85
## SOLID OR GONE, WITH ROOM BETWEEN (PT7; playtest 2026-11-05: "basically all signs flicker").
## A half faded board showed its dark frame through its paper (the fingerpost's dark Home and
## Pens), and one on the edge of the fade flipped as the camera breathed. Now a board goes
## when the lens is within HIDE_M of it or it stands between the lens and her, and comes back
## only once the lens is past SHOW_M and it is out of the way.
## P8 (playtest 2026-11-08 item 43: "signs disappear at a right angle", "all signs do that"):
## the line test padded the board 15 cm all round, so a board seen side-on, covering a sliver
## of the screen, counted as in the way and vanished. Now only a board whose FACE the line
## crosses, seen at least FACE_ON off edge-on, gets out of her way; side-on it always stays.
## P9 item 67: a board at the very edge of the screen still filled a quarter of it at 1 m;
## it now steps aside within 1.3 m and comes back past 2.0.
const HIDE_M := 1.3
const SHOW_M := 2.0
## Half the width past which a board counts as wide and steps aside by its size (round 3).
const WIDE_HALF := 1.6
## The sine of how far off edge-on the lens must look through a board before it counts as
## in the way (0.5: thirty degrees).
const FACE_ON := 0.5
const LayersScript := preload("res://world/collision_layers.gd")
static var subject: Node3D = null
## Boards near here are gone while this is a place: a party is on (world/home_slumber.gd). INF for none.
static var under := Vector3.INF
const UNDER_M := 28.0

var text := ""
var icon := Icon.COIN
var _half := Vector3(0.6, 0.3, 0.1)
var _fade := 0.0


## A board `width` by `height` m facing local +Z, its icon on the left and `label` beside it.
## `point` > 0 cuts the right end into an arrow head (a signpost finger).
func build(label: String, icon_kind: int, width: float, height: float, point: float = 0.0,
		two_sided: bool = false) -> void:
	text = label
	icon = icon_kind
	_half = Vector3((width + 0.16) * 0.5 + point, (height + 0.16) * 0.5, 0.1)
	# ONE CARVED BOARD, NOT A PLATE ON A BOX (owner 2026-12-15: "the text on directions still
	# feels a little cheap"). The outline is the board's own shape -- a finger's arrow point and
	# swallowtail are cut into it, not a triangle stuck on the end -- in dark wood, with a
	# whitewashed plank face inset on it (seams, grain, worn edges; light, so the lettering keeps
	# the readable pale ground the 2026-11-05 playtest asked for).
	var shape_pts := _outline(width, height, point)
	var rim := MeshInstance3D.new()
	rim.mesh = _extrude(_grow(shape_pts, 0.08), 0.09)
	rim.material_override = _mat(WOOD_DARK)
	add_child(rim)
	# SOLID (item 43: "you walk through them"): the board stops her and the herd like any prop.
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width + 0.16 + point, height + 0.16, 0.14)
	shape.shape = box
	shape.position = Vector3(point * 0.5, 0.0, 0.0)
	body.add_child(shape)
	add_child(body)
	var face := MeshInstance3D.new()
	face.mesh = _extrude(shape_pts, 0.13)
	# THE PAPER IS ALWAYS READABLE (PT7): painted, unlit, a little under white so it does not
	# glow at night; the plank texture carries the wood.
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = plank_texture()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.95, 0.95, 0.95)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	face.material_override = paint
	add_child(face)
	_thin = [rim.material_override, paint]
	for m: StandardMaterial3D in _thin:
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		_thin_to(m, 1.0)
	_paint_face(label, icon_kind, width, height, false)
	if two_sided:
		_paint_face(label, icon_kind, width, height, true)


## The icon and the lettering on one face; `back` paints the -Z face, turned to read.
func _paint_face(label: String, icon_kind: int, width: float, height: float, back: bool) -> void:
	var holder := Node3D.new()
	add_child(holder)
	if back:
		holder.rotation_degrees = Vector3(0, 180, 0)
	var s := height * 0.78
	var ic := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	ic.mesh = q
	var im := StandardMaterial3D.new()
	im.albedo_texture = icon_texture(icon_kind)
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	im.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	im.alpha_antialiasing_edge = 0.3
	im.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ic.material_override = im
	ic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# CLEAR OF THE PAPER (PT7): 6 mm off a 60 mm face z-fought at a distance, the white
	# flickering through the letters; the icon and the letters now stand 18 and 20 mm off it.
	ic.position = Vector3(-width * 0.5 + height * 0.55, 0, 0.078)
	holder.add_child(ic)
	var l := Label3D.new()
	l.text = label
	l.font = MenuStyleScript.sign_font()
	l.font_size = 128
	l.outline_size = 10
	l.outline_modulate = Color(INK, 0.35)
	l.modulate = INK
	l.shaded = false
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sized to fill the board's height, then narrowed if the name is long.
	var px := height * 0.95 / 128.0
	var room := width - height * 1.25
	var est := float(label.length()) * 128.0 * 0.58 * px
	if est > room and est > 0.0:
		px *= room / est
	l.pixel_size = px
	# Centred in the room right of the icon.
	l.position = Vector3(height * 0.55, 0, 0.08)
	holder.add_child(l)


## 0.0 while the board is drawn, 1.0 while it is stood aside for the lens.
func fade() -> float:
	return _fade


## IT THINS OUT IN DOTS, IT IS NOT SWITCHED (2026-12-25, as the pens' timber): solid or gone is still all it ever rests at, but
## the way there takes a moment, and a board no longer blinks out of the picture whole.
const THINS_S := 0.22
## The lens this much further on than a frame ago has not flown there.
const CUT_M := 2.0
var _cam: Camera3D
var _cam_at := Vector3.INF
var _drawn := 1.0
var _thin: Array[Material] = []


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# A CUT HAS NO WAY THERE: out of the way of the picture before, the board came back in dots in front of the new one
	# ("covered in black speckle", the first film's Sunny Acres; 2026-12-31).
	var cut := cam != _cam or cam.global_position.distance_to(_cam_at) > CUT_M
	_cam = cam
	_cam_at = cam.global_position
	update_fade(cam, cut)
	if _drawn != 1.0 - _fade:
		_draw_at(move_toward(_drawn, 1.0 - _fade, delta / THINS_S))


## The arm, which thins out with it: told so at the start. (Another way to draw is another shader: told as it first thinned
## out, a third of a second went by.)
func _hangs_from() -> GeometryInstance3D:
	var arm := get_parent().get_node_or_null(^"SignArm") as GeometryInstance3D if get_parent() != null else null
	if arm != null and not _thin.has(arm.material_override) and arm.material_override is StandardMaterial3D:
		(arm.material_override as StandardMaterial3D).distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		_thin_to(arm.material_override as StandardMaterial3D, _drawn)
		_thin.append(arm.material_override)
	return arm


func _ready() -> void:
	_hangs_from.call_deferred()


func _draw_at(k: float) -> void:
	_drawn = k
	var parts := find_children("*", "GeometryInstance3D", true, false)
	# The arm it hangs from goes with it: alone it was a black bar across the sky.
	var arm := _hangs_from()
	if arm != null:
		parts.append(arm)
	for g: GeometryInstance3D in parts:
		g.transparency = 0.0
		g.visible = k > 0.0
		if g is Label3D:
			(g as Label3D).modulate.a = k
			(g as Label3D).outline_modulate.a = 0.35 * k
	for m: StandardMaterial3D in _thin:
		_thin_to(m, k)


## `k` of it there, whatever its distance: the engine's own dots go by distance, from so far this side to so far that. SAID FROM THE
## START TOO: left at the engine's own 0 to 10 m, every board you had not yet walked past was peppered from ten metres in
## (the first film's Sunny Acres, "covered in black speckle", 2026-12-31).
static func _thin_to(m: StandardMaterial3D, k: float) -> void:
	m.distance_fade_min_distance = -2000.0 if k >= 1.0 else -1000.0 * k
	m.distance_fade_max_distance = -1000.0 if k >= 1.0 else 1000.0 * (1.0 - k)


func update_fade(cam: Camera3D, at_once := true) -> void:
	var local := to_local(cam.global_position)
	var nearest := local.clamp(-_half, _half)
	var d := local.distance_to(nearest)
	var blocking := false
	if subject != null and is_instance_valid(subject) and subject.is_inside_tree():
		var aim := to_local(subject.global_position + Vector3(0, 1.0, 0))
		var through := (aim - local).normalized()
		blocking = absf(through.z) >= FACE_ON and _segment_hits_box(local, aim,
			Vector3(_half.x + 0.05, _half.y + 0.05, _half.z))
	# A wide board (the Depot's 4.4 m Sunny Acres Homes) filled a third of the screen from 2 m
	# (docs/MAP_AUDIT.md round 3, the spawn view): it steps aside sooner, by its size.
	var hide_m := HIDE_M if _half.x < WIDE_HALF else maxf(HIDE_M, _half.x * 1.2)
	var gone := _fade >= 1.0
	var party := under != Vector3.INF and is_inside_tree() and global_position.distance_to(under) < UNDER_M
	if blocking or party or d < hide_m:
		gone = true
	elif d > hide_m + (SHOW_M - HIDE_M) - 0.001:
		gone = false
	_fade = 1.0 if gone else 0.0
	if at_once and _drawn != 1.0 - _fade:
		_draw_at(1.0 - _fade)


## Does the segment a..b pass through the box of half extents `h` at the origin? (Slabs.)
static func _segment_hits_box(a: Vector3, b: Vector3, h: Vector3) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for i in 3:
		if absf(d[i]) < 0.00001:
			if a[i] < -h[i] or a[i] > h[i]:
				return false
			continue
		var u := (-h[i] - a[i]) / d[i]
		var v := (h[i] - a[i]) / d[i]
		if u > v:
			var w := u
			u = v
			v = w
		t0 = maxf(t0, u)
		t1 = minf(t1, v)
		if t0 > t1:
			return false
	return true


## The board's outline in its plane: a rectangle, or with `point` > 0 a signpost finger (an
## arrow point on +X and a swallowtail notch on -X).
static func _outline(width: float, height: float, point: float) -> PackedVector2Array:
	var w := width * 0.5
	var h := height * 0.5
	if point <= 0.0:
		var c := minf(0.06, h * 0.3)
		return PackedVector2Array([Vector2(-w + c, -h), Vector2(w - c, -h), Vector2(w, -h + c),
			Vector2(w, h - c), Vector2(w - c, h), Vector2(-w + c, h), Vector2(-w, h - c),
			Vector2(-w, -h + c)])
	var notch := minf(0.16, h * 0.6)
	return PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w + point, 0.0),
		Vector2(w, h), Vector2(-w, h), Vector2(-w + notch, 0.0)])


## `pts` pushed out by `by` along the corners' bisectors (a convex-enough board outline).
static func _grow(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var a := pts[(i - 1 + n) % n]
		var b := pts[i]
		var c := pts[(i + 1) % n]
		var n1 := Vector2(b.y - a.y, a.x - b.x).normalized()
		var n2 := Vector2(c.y - b.y, b.x - c.x).normalized()
		var bis := (n1 + n2).normalized()
		var k := by / maxf(0.35, bis.dot(n1))
		# The outline runs counter-clockwise, so (dy, -dx) is each edge's outward normal.
		out.append(b + bis * k)
	return out


## The outline as a slab `depth` thick, centred on z = 0, UVs across its bounds.
static func _extrude(pts: PackedVector2Array, depth: float) -> ArrayMesh:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var size := hi - lo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(pts)
	var z := depth * 0.5
	for side: float in [1.0, -1.0]:
		st.set_normal(Vector3(0, 0, side))
		for t in range(0, tris.size(), 3):
			var order := [0, 1, 2] if side > 0.0 else [0, 2, 1]
			for o: int in order:
				var p := pts[tris[t + o]]
				var uv := Vector2((p.x - lo.x) / size.x, 1.0 - (p.y - lo.y) / size.y)
				if side < 0.0:
					uv.x = 1.0 - uv.x
				st.set_uv(uv)
				st.add_vertex(Vector3(p.x, p.y, z * side))
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var nm := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		for v: Vector3 in [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, -z),
				Vector3(a.x, a.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z)]:
			st.set_normal(nm)
			st.set_uv(Vector2(0.02, 0.5))
			st.add_vertex(v)
	return st.commit()


static var _planks: ImageTexture = null


## Whitewashed planks: three boards with dark seams, a little grain, the wood showing through
## at the worn edges. Drawn once.
static func plank_texture() -> ImageTexture:
	if _planks != null:
		return _planks
	var w := 512
	var h := 128
	var img := Image.create(w, h, true, Image.FORMAT_RGBA8)
	var grain := FastNoiseLite.new()
	grain.seed = 7
	grain.frequency = 0.02
	var wear := FastNoiseLite.new()
	wear.seed = 3
	wear.frequency = 0.035
	var cream := Color(0.97, 0.93, 0.83)
	var wood := Color(0.66, 0.45, 0.28)
	var planks := 3
	for y in h:
		var py := float(y) / h * planks
		var row := int(py)
		var in_row := py - row
		for x in w:
			# Grain streaks run along the plank: stretched noise.
			var g := grain.get_noise_2d(x * 0.18, y * 3.0 + row * 50.0)
			var c := cream.darkened(0.035 + 0.035 * g)
			# Worn paint near each plank's edges lets the wood through in patches.
			var edge := minf(in_row, 1.0 - in_row)
			var worn := wear.get_noise_2d(x, y + row * 90.0) * 0.5 + 0.5
			if edge < 0.16 and worn > 0.62 + edge * 2.0:
				c = c.lerp(wood, 0.55)
			# The seams between planks.
			if edge < 0.025 and row > 0 and in_row < 0.5:
				c = wood.darkened(0.35)
			if edge < 0.025 and row < planks - 1 and in_row > 0.5:
				c = wood.darkened(0.35)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_planks = ImageTexture.create_from_image(img)
	return _planks


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## The icon for `kind`, from the icon set.
static func icon_texture(kind: int) -> ImageTexture:
	# The one icon set (P8 S5, game/ui/icon_set.gd) replaces the per-pixel drawing that was here.
	return IconSet.texture(ICON_NAMES.get(kind, "star"), 128)
