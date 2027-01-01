extends Node
## THE DRAW BUDGET (owner playtest 2026-12-21 N5/N9/N14: "maybe 15 fps", "worse than
## yesterday", "depending on where he is in the map"). perf_census.gd counted 1700 objects in
## the worst view: 370 prop batches, every wild bush (19 parts since the modelled bush), pens,
## buildings, all drawn at any distance (no visibility range) and mostly casting shadows; 6000+
## draws with the toon outlines. This gives every object a view distance by its size, and
## takes small things out of the shadow pass:
##   longest side < 0.5 m: 32 m, no shadow
##   < 1.5 m: 58 m, no shadow
##   < 4 m:  105 m
##   < 12 m: 180 m
##   bigger: 230 m for map prop batches (trees), else no limit (buildings, terrain)
## Objects that already have a range keep it. The distant backdrop, the valley frame, the
## ground, the sky, ponies, people, the player and anything in a SubViewport are left alone.
## It runs over the scene at start and on every object added later (bushes, pens, games).

const SKIP_NAMES := [&"Backdrop", &"ValleyFrame", &"Ground", &"Terrain", &"SkyDome", &"SkyRig",
	&"Player", &"People", &"Spawner", &"Attendants", &"NightLights", &"SkyEvents"]
## A MultiMesh (the map's props: one per prop per 32 m square) is judged by one instance's
## size, and its reach grows by half its spread, so its far edge is not cut short.

var _skip: Array[Node] = []
var budgeted := 0


## Low draws things a little over half as far and drops shadows under 4 m; Medium three
## quarters (playtest 2026-12-21: Low drew about as much as High). settings.gd's
## apply_graphics() calls set_quality() on every change, the auto-quality's included.
## Lowest: half of what it drew were batches of far trees (scenes/test/quality_split.gd), so those come in nearest of all;
## the hills, the houses and the backdrop have no reach and carry the valley's shape.
## WHAT YOU MAY PLAY WITH DOES NOT VANISH BEFORE YOUR HOOVES (2026-12-31: a ball went at 12.8 m). Only what is known to be the
## map's furniture (_furniture) comes in like that. Anything else, a ball, a letter, fruit on a bush, may be what you are after:
## under 1.5 m it is seen as far off as on High, whatever the preset, and what is bigger as on Low at least.
const REACH_SCALE := [0.4, 0.55, 0.75, 1.0]
const FAR_SCALE := [0.36, 0.55, 0.75, 1.0]
const SMALL := 1.5
const FAR_FROM := 180.0
const GROUP := &"render_budgeted"
## Ponies (wild, penned) stop drawing past PONY_REACH (a pony far off is still one draw per
## body part per pass); scaled gentler than props so the herd stays spottable for catching.
const PONY_REACH := 110.0
const PONY_SCALE := [0.6, 0.7, 0.85, 1.0]
var quality := 2


func set_quality(q: int) -> void:
	quality = clampi(q, FullDetail.Quality.LOWEST, FullDetail.Quality.HIGH)
	for g in get_tree().get_nodes_in_group(GROUP):
		_apply(g as GeometryInstance3D)
	_ink(quality > FullDetail.Quality.LOWEST)


## ON LOWEST ONLY PONIES HAVE THEIR INK LINE, as in the show, where the painted places have none. The line is every thing drawn
## a second time: a fifth of all triangles. NOTHING IS WRITTEN INTO A MATERIAL FOR IT: they are shared, kept from one ranch to the
## next and copied (game_props.gd, same_paint.gd), and a line taken out of one was gone for good (2026-12-31). Only the renderer
## is told to leave the second pass out; `next_pass` says what it always said, to a copy too, and _ink(true) tells the renderer
## that again. The record is for the whole run, not of one ranch. Material's id -> the material, weakly.
static var lineless := {}


func _ink(on: bool) -> void:
	if on:
		give_lines_back()
		return
	var scene := get_tree().current_scene
	if scene != null:
		for g in scene.find_children("*", "GeometryInstance3D", true, false):
			_no_line(g as GeometryInstance3D)


static func give_lines_back() -> void:
	for w: WeakRef in lineless.values():
		var m := w.get_ref() as Material
		if m != null and m.next_pass != null:
			RenderingServer.material_set_next_pass(m.get_rid(), m.next_pass.get_rid())
	lineless.clear()


## (The next ranch may stand on another preset, and the title has things of its own.)
func _exit_tree() -> void:
	give_lines_back()


func _no_line(g: GeometryInstance3D) -> void:
	if g.get_viewport() != get_viewport() or _somepony(g):
		return
	var mi := g as MeshInstance3D
	var mesh: Mesh = mi.mesh if mi != null else null
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	var worn: Array[Material] = [g.material_override]
	if mesh != null:
		for i in mesh.get_surface_count():
			worn.append(mesh.surface_get_material(i))
			if mi != null:
				worn.append(mi.get_surface_override_material(i))
	for m in worn:
		if m != null and m.next_pass is ShaderMaterial and not lineless.has(m.get_instance_id()):
			lineless[m.get_instance_id()] = weakref(m)
			RenderingServer.material_set_next_pass(m.get_rid(), RID())


## Hers, whoever she is: a pony of the herd, of a scene, of the town, you, or Spike.
func _somepony(g: Node) -> bool:
	var p := g.get_parent()
	while p != null and p != get_tree().current_scene:
		if p is StageActor or p is Npc or p is Pony or p.name == &"Player" or p.name == &"Spike":
			return true
		p = p.get_parent()
	return false


func _apply(g: GeometryInstance3D) -> void:
	if g == null or not is_instance_valid(g):
		return
	var reach: float = g.get_meta(&"rb_reach", 0.0)
	if g.has_meta(&"rb_pony"):
		g.visibility_range_end = PONY_REACH * float(FullDetail.of_quality(quality, PONY_SCALE))
		return
	if reach > 0.0:
		g.visibility_range_end = reach * _scale_of(g, reach) + float(g.get_meta(&"rb_spread", 0.0)) * 0.5
	var size: float = g.get_meta(&"rb_size", 0.0)
	var cast: int = g.get_meta(&"rb_cast", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	if size < 1.5 or (quality <= 0 and size < 4.0):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		g.cast_shadow = cast as GeometryInstance3D.ShadowCastingSetting


func _scale_of(g: GeometryInstance3D, reach: float) -> float:
	var q := quality
	if q >= FullDetail.Quality.HIGH:
		return 1.0
	if not g.has_meta(&"rb_furniture"):
		g.set_meta(&"rb_furniture", _furniture(g))
	if not bool(g.get_meta(&"rb_furniture")):
		if float(g.get_meta(&"rb_size", 0.0)) < SMALL:
			return 1.0
		q = maxi(q, FullDetail.Quality.LOW)
	return float(FullDetail.of_quality(q, FAR_SCALE if reach >= FAR_FROM else REACH_SCALE))


## The map's trees and fences (rnl_world.gd), the houses and what is nailed to them, the pens, the signs. A thing in there that
## says it is there to be found (its group) is not.
const FURNITURE: Array[StringName] = [&"Rnl", &"Buildings", &"Plots", &"Regions", &"Signpost"]
const FOUND: Array[StringName] = [&"small_thing", &"pen_gems"]


## (It climbs the tree: _budget asks once and keeps it in a meta. Asked at every change of the preset it was 50 ms.)
static func _furniture(g: Node) -> bool:
	var n := g
	while n != null:
		if FOUND.any(n.is_in_group):
			return false
		if n.name in FURNITURE or String(n.name).begins_with("Sign"):
			return true
		n = n.get_parent()
	return false


func _ready() -> void:
	# (After whoever moves the lens: _process.)
	process_priority = 990
	var scene := get_tree().current_scene
	if scene == null:
		return
	for n in SKIP_NAMES:
		for found in scene.find_children(String(n), "", true, false):
			_skip.append(found)
	for v in scene.find_children("*", "GeometryInstance3D", true, false):
		_budget(v as GeometryInstance3D)
	get_tree().node_added.connect(_on_node_added)
	print("RENDER_BUDGET applied to %d objects" % budgeted)


func _on_node_added(n: Node) -> void:
	if n is GeometryInstance3D:
		# Deferred: the node is placed and scaled after add_child.
		_budget_later.call_deferred(n.get_instance_id())


func _skipped(g: Node) -> bool:
	if g.get_viewport() != get_viewport() or g.has_meta(&"budget_skip"):
		return true
	# Ponies and people are found by what they are, wherever they stand (the herd is under
	# the skipped Spawner, so this comes first).
	var p := g.get_parent()
	while p != null and p != get_tree().current_scene:
		if p is StageActor or p is Npc:
			return true
		if p is Pony:
			_pony(g)
			return true
		p = p.get_parent()
	for s in _skip:
		if is_instance_valid(s) and (s == g or s.is_ancestor_of(g)):
			return true
	return false


func _pony(g: GeometryInstance3D) -> void:
	if g.is_in_group(GROUP) or g.visibility_range_end > 0.0:
		return
	g.set_meta(&"rb_pony", true)
	g.visibility_range_end_margin = 6.0
	g.add_to_group(GROUP)
	_apply(g)


## WHAT NEVER THREW A SHADOW STILL DOES NOT (lag 1A, 2026-12-25). While the toon shader wrote alpha, the engine took
## it for glass, and only things with an ink line cast anything (the line did it for them). Now that it is solid,
## grass, flowers and paving would all join the shadow map; the picture was made without, so they are told not to.
func _no_new_shadow(g: GeometryInstance3D) -> void:
	if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		return
	var mi := g as MeshInstance3D
	var mesh: Mesh = mi.mesh if mi != null else null
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return
	if _face_bit(g):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	for i in mesh.get_surface_count():
		var m: Material = g.material_override
		if m == null and mi != null:
			m = mi.get_surface_override_material(i)
		if m == null:
			m = mesh.surface_get_material(i)
		if not (m is ShaderMaterial) or m.next_pass != null or not _is_toon((m as ShaderMaterial).shader):
			return
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var _toon_family := {}


## The toon shader or a copy of it (two-sided, cut out, rolled flat).
func _is_toon(s: Shader) -> bool:
	if s == null:
		return false
	if not _toon_family.has(s):
		_toon_family[s] = s == ToonStyler.TOON or s.code.contains("uniform float band_softness")
	return _toon_family[s]


## SCENE PONIES FAR OFF ARE DRAWN AS THE OTHERS ARE (lag 1A, 2026-12-25). A pony of the valley sheds her ink line and her
## shadow past the preset's full detail (pony.gd, npc.gd); Dash by her cloud or Derpy at her letters kept both from sixty
## metres away, some fifty draws each. In a film everypony is whole, wherever the lens is.
const FOLK_EVERY := 0.25
const FullDetail := preload("res://systems/settings.gd")
var _folk_in := 0.0
var _was_film := false
var _line_ends := 0.0
## Where the lens was a frame ago. Past CUT in one frame it is a cut, and everypony is looked at now: Dash and Derpy stood
## without their ink line in the first picture after one.
const CUT := 6.0
var _lens_at := Vector3.INF
## A StageActor's id -> what she wore: [surfaces for ToonStyler.wear_outline, {mesh: its cast_shadow}].
var _plain_folk := {}


func _process(delta: float) -> void:
	_grown()
	_folk_in -= delta
	var film: bool = Cinematic.is_playing()
	var lens := get_viewport().get_camera_3d()
	if lens != null:
		if not _lens_at.is_finite() or _lens_at.distance_squared_to(lens.global_position) > CUT * CUT:
			_folk_in = 0.0
		_lens_at = lens.global_position
	if preload("res://systems/reader.gd").no_picture or (_folk_in > 0.0 and film == _was_film):
		return
	_folk_in = FOLK_EVERY
	_was_film = film
	var ends := 4000.0 if film else FullDetail.full_detail_at - 2.0
	if ends != _line_ends:
		_line_ends = ends
		RenderingServer.global_shader_parameter_set(&"line_ends", ends)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for id: int in _plain_folk.keys():
		if not is_instance_id_valid(id):
			_plain_folk.erase(id)
	for n in get_tree().get_nodes_in_group(StageActor.CAST):
		var a := n as StageActor
		if a == null or a.body == null:
			continue
		var plain := _plain_folk.has(a.get_instance_id())
		var far := not film and a.global_position.distance_to(cam.global_position) \
			> FullDetail.full_detail_at + (-2.0 if plain else 2.0)
		if far != plain:
			_plain(a, far)


func _plain(a: StageActor, on: bool) -> void:
	if on:
		var worn := {}
		var casts := {}
		var meshes := a.body.find_children("*", "MeshInstance3D", true, false)
		ToonStyler.wear_outline(meshes, false, worn)
		for m: MeshInstance3D in meshes:
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				casts[m] = true
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_plain_folk[a.get_instance_id()] = [worn, casts]
		return
	var was: Array = _plain_folk[a.get_instance_id()]
	ToonStyler.wear_outline(a.body.find_children("*", "MeshInstance3D", true, false), true, was[0])
	for m: Variant in was[1]:
		if is_instance_valid(m):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_plain_folk.erase(a.get_instance_id())


## The little parts of a pony's face: inside her head's own shadow, and each was drawn into every square of the map.
const FACE_BITS: Array[String] = ["Base_Eye", "Base_Iris", "Base_Teeth", "Base_Tongue", "bodyparts_feral_eyebrows",
	"bodyparts_feral_tongues", "bodyparts_feral_teeth"]


func _face_bit(g: GeometryInstance3D) -> bool:
	return FACE_BITS.any(func(k: String) -> bool: return g.name.begins_with(k))


## (By number: some are gone again within the frame.)
func _budget_later(id: int) -> void:
	var g := instance_from_id(id) as GeometryInstance3D
	if g != null:
		_budget(g)


## Dust, snow, sparks: the engine gives no size for them (get_aabb() is empty), so each was "small" and gone past 32 m.
const SPECKS_REACH := 105.0


static func _is_specks(g: GeometryInstance3D) -> bool:
	return g is GPUParticles3D or g is CPUParticles3D


## How large one piece of it is, and how wide all of it lies: x, y. The engine counts a thing's distance from the middle of its
## box, so whatever may be anywhere in a wide box (custom_aabb, a particle system's own) needs half of that box on top of its reach.
## WITHOUT THAT IT IS NEVER SEEN AT ALL (2026-12-31: the dragon had no smoke; its box lay round the middle of the world).
static func measure(g: GeometryInstance3D) -> Vector2:
	var b := g.global_transform.basis
	var scl := maxf(b.x.length(), maxf(b.y.length(), b.z.length()))
	var own := g.get_aabb().size.length() * scl
	var wide := g.custom_aabb.size.length() * scl
	var mmi := g as MultiMeshInstance3D
	if mmi != null and mmi.multimesh != null and mmi.multimesh.mesh != null:
		return Vector2(mmi.multimesh.mesh.get_aabb().size.length() * scl, maxf(own, wide))
	if _is_specks(g):
		return Vector2(0.0, maxf((g.get(&"visibility_aabb") as AABB).size.length() * scl, wide))
	return Vector2(own, wide)


## What was empty when it came, and what may lie wider than it did (a MultiMesh whose pieces are set out later, a ribbon that is
## drawn on). A few a frame, all of them in turn.
var _later := {}
var _grows: Array[int] = []
var _turn := 0
const A_FRAME := 6


func _grown() -> void:
	for id: int in _later.keys():
		var g := instance_from_id(id) as GeometryInstance3D if is_instance_id_valid(id) else null
		if g == null:
			_later.erase(id)
		elif g.is_inside_tree() and measure(g).x > 0.0:
			_later.erase(id)
			_budget(g)
	for k in mini(A_FRAME, _grows.size()):
		_turn = (_turn + 1) % _grows.size()
		var id := _grows[_turn]
		var g := instance_from_id(id) as GeometryInstance3D if is_instance_id_valid(id) else null
		if g == null:
			_grows[_turn] = _grows[-1]
			_grows.pop_back()
			continue
		if not g.is_inside_tree() or not g.has_meta(&"rb_reach"):
			continue
		var m := measure(g)
		# (A ribbon is one piece: as long as it is now, half of that on top.)
		var wide := maxf(m.y, m.x) if g is MeshInstance3D else m.y
		if wide > float(g.get_meta(&"rb_spread", 0.0)) + 1.0:
			g.set_meta(&"rb_spread", wide)
			_apply(g)


func _budget(g: GeometryInstance3D) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	# NOTHING BLINKS AT THE END OF ITS REACH (2026-12-24): with no margin a tree came and went on the same
	# step, over and over, as she walked along that distance. It goes a little farther out than it comes back.
	if g.visibility_range_end > 0.0 and g.visibility_range_end_margin <= 0.0:
		g.visibility_range_end_margin = clampf(g.visibility_range_end * 0.03, 2.0, 12.0)
	_no_new_shadow(g)
	if quality <= FullDetail.Quality.LOWEST:
		_no_line(g)
	if _skipped(g):
		return
	if g.is_in_group(GROUP):
		# (Put somewhere else, or a copy of one that was.)
		var is_so := _furniture(g)
		if bool(g.get_meta(&"rb_furniture", is_so)) != is_so:
			g.set_meta(&"rb_furniture", is_so)
			_apply(g)
		return
	var mmi := g as MultiMeshInstance3D
	if mmi != null and (mmi.multimesh == null or mmi.multimesh.mesh == null):
		return
	var m := measure(g)
	var size := m.x
	var spread := m.y
	var specks := _is_specks(g)
	# (Nothing in it yet: a ribbon, a trail, a mesh that is made later. It has no size to go by, and it is drawn till it has.)
	if size <= 0.0 and not specks:
		_later[g.get_instance_id()] = true
		return
	if mmi != null and g.visibility_range_end <= 0.0 or g is MeshInstance3D and (g as MeshInstance3D).mesh is ImmediateMesh:
		_grows.append(g.get_instance_id())
	g.set_meta(&"rb_size", size)
	g.set_meta(&"rb_cast", g.cast_shadow)
	g.add_to_group(GROUP)
	if g.visibility_range_end > 0.0:
		_apply(g)
		return
	var reach := 0.0
	if specks:
		reach = SPECKS_REACH
	elif size < 0.5:
		reach = 32.0
	elif size < 1.5:
		reach = 58.0
	elif size < 4.0:
		reach = 105.0
	elif size < 12.0:
		reach = 180.0
	elif mmi != null:
		# Big props (trees) in a 32 m batch: the far ones go too; the backdrop and the valley
		# frame carry the skyline past this.
		reach = 230.0
	if reach > 0.0:
		g.set_meta(&"rb_reach", reach)
		g.set_meta(&"rb_spread", spread)
		g.set_meta(&"rb_furniture", _furniture(g))
		g.visibility_range_end_margin = 4.0
		budgeted += 1
	_apply(g)
