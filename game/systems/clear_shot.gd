extends RefCounted
## NOTHING BETWEEN THE LENS AND THE SCENE (owner 2026-12-24: "make sure the environment isn't annoying and in the way
## of cutscenes"). For each shot Cinematic plays: a tree, post, wall or bush that hides a face the shot is of, or that the lens
## is inside of, is left out of that shot and is back for the next, the way a film takes a wall off its set. It goes at the
## cut, so nopony sees it go; when a moving lens meets it, it dithers away. What it is of stays: whatever holds the
## point looked at, what the cast stand at, the ground and anything the size of a building they are inside.
const PlacedScript := preload("res://systems/placed.gd")
const CAST := &"scene_cast"
## A longer thing than this is the place, not something in it.
const PLACE_SIZE := 16.0
## What is this near a face is what she is standing at.
const HER_OWN := 0.9
const LENS := 0.42
const HULL_RAYS: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1),
	Vector3(0.7, 0, 0.7), Vector3(-0.7, 0, 0.7), Vector3(0.7, 0, -0.7), Vector3(-0.7, 0, -0.7)]

static var _tris := {}
var tree: SceneTree
## [box, node, -1] or [box, node, copy]: everything drawn that could be in a way, where the scene is.
var _set: Array = []
var _around := Vector3.INF
var _gone: Array = []
var log_it := false


func _init(t: SceneTree) -> void:
	tree = t
	log_it = OS.has_environment("FILLY_STAGE_WATCH") or OS.has_environment("FILLY_SHOT_LOG")


const REACH := 26.0
## Longer than this is ground, sky or a whole town in one mesh.
const GROUND_SIZE := 60.0
## A story's own set, which stays in the picture: the lens goes round it (other_place).
var _rest: Array = []
## How far round, up and in the lens may go for a face, the least first.
const TURNS: Array[float] = [12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 50.0, -50.0]
const LIFTS: Array[float] = [0.0, 0.45, 0.9]
## What of the ranch is scenery. Everything else under it is some story's own set, put where it is on purpose (the mail slot
## a shot looks out through).
const SCENERY: Array[String] = ["Buildings", "Regions", "Strip", "Plots", "Rnl", "SunnyBack", "Pump", "ShowStand", "ValleyFrame", "Forage", "DeepEverfree",
	"CrystalCaves", "TideBeach", "GhastlyGorge", "NoFlySign", "NightLights", "GuideTrail", "Cloudsdale", "Appleloosa", "Canterlot", "LasPegasus", "NightCarts"]


## (Of one gather: what hangs on the same node is of the same kind, and one node of the valley has hundreds.)
var _kinds := {}


func _is_scenery(n: Node) -> bool:
	var on := n.get_parent()
	if on == null or on == tree.current_scene or String(n.name) in ["Door", "CloudShift", "cl_winch"] or String(n.name).ends_with("Story"):
		return _scenery_of(n)
	var key := on.get_instance_id()
	if not _kinds.has(key):
		_kinds[key] = _scenery_of(on)
	return _kinds[key]


func _scenery_of(n: Node) -> bool:
	var place := tree.current_scene
	var up := n
	while up != null and up.get_parent() != place:
		# (A story's own set, wherever it stands: Scootaloo's car door was taken out of the shot of it opening. So was the vat they pour.)
		if String(up.name).ends_with("Story") or String(up.name) in ["Door", "CloudShift", "cl_winch"]:
			return false
		up = up.get_parent()
	if up == null:
		return false
	var name := String(up.name)
	return name in SCENERY or name.begins_with("Sign")


func _gather(at: Vector3) -> void:
	var g := _begin_gather(at)
	_go_on(g, INF)
	_take(g)


## THE NEXT PLACE, A LITTLE EACH FRAME (lag 1A, 2026-12-25). All of it at once was 20 to 30 ms, in the first frame of a shot
## and again every eight metres a lens went: with it on a train, a dropped frame every second and a half. Now what is round
## the next shot is gathered while this one runs, and what is round a moving lens before it has left the last ground.
## &"cut": round the next shot. &"way": round where a moving lens has got to.
var _jobs := {}
const GATHER_MS := 1.2


func ahead(at: Vector3, what := &"cut") -> void:
	if not _jobs.has(what) or (_jobs[what].at as Vector3).distance_to(at) > 8.0:
		_jobs[what] = _begin_gather(at)


func _begin_gather(at: Vector3) -> Dictionary:
	return {"at": at, "all": PlacedScript.drawn_in(tree.root, AABB(at, Vector3.ZERO).grow(REACH + 0.5)).map(func(n: Node) -> int: return n.get_instance_id()),
		"i": 0, "copy": 0, "kinds": {}, "set": [], "rest": [], "when": Engine.get_process_frames()}


func _take(g: Dictionary) -> void:
	_around = g.at
	_set = g.set
	_rest = g.rest
	_when = g.when


## True when it is all there.
func _go_on(job: Dictionary, ms: float) -> bool:
	var till := Time.get_ticks_usec() + ms * 1000.0
	var at: Vector3 = job.at
	var all: Array = job.all
	_kinds = job.kinds
	# (Where it is before what it is: nearly all of the valley is too far away.)
	while int(job.i) < all.size():
		if Time.get_ticks_usec() > till:
			return false
		var g := instance_from_id(all[job.i]) as GeometryInstance3D
		job.i += 1
		if g == null or not g.is_inside_tree():
			continue
		var mmi := g as MultiMeshInstance3D
		if mmi != null:
			var mm := mmi.multimesh
			if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D \
					or not PlacedScript.none and _near(g.global_transform * mm.get_aabb(), at) >= REACH \
					or not _drawn(g) or not _is_scenery(g) or not _solid(g, mm.mesh):
				continue
			var box := mm.mesh.get_aabb()
			var many := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
			for i in range(int(job.copy), many):
				if i % 64 == 63 and Time.get_ticks_usec() > till and i > int(job.copy):
					job.copy = i
					job.i -= 1
					return false
				var b := (g.global_transform * PlacedScript.at(mm, i)) * box
				if b.size.length() > 0.12 and _near(b, at) < REACH:
					(job.set as Array).append([b, g, i])
			job.copy = 0
			continue
		var m := g as MeshInstance3D
		if m == null or m.mesh == null or m.skin != null:
			continue
		var mb := m.global_transform * m.get_aabb()
		if mb.get_longest_axis_size() > GROUND_SIZE or mb.size.length() < 0.12 or _near(mb, at) > REACH or not _drawn(g):
			continue
		var stays := not _is_scenery(g)
		if not stays and mb.get_longest_axis_size() > PLACE_SIZE or not _solid(m, m.mesh):
			continue
		var far := m.global_position.distance_to(at)
		if m.visibility_range_begin > REACH and far < m.visibility_range_begin - REACH:
			continue
		if _of_somepony(m):
			continue
		((job.rest if stays else job.set) as Array).append([mb, g, -1])
	return true


static func _drawn(g: GeometryInstance3D) -> bool:
	return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and g.is_visible_in_tree()


static func _near(b: AABB, p: Vector3) -> float:
	return p.clamp(b.position, b.end).distance_to(p)


## What a pony wears or holds goes where she goes.
static func _of_somepony(n: Node) -> bool:
	var up := n.get_parent()
	while up != null:
		if up is Skeleton3D or up is CharacterBody3D or up.is_in_group(CAST) or up.is_in_group(&"player"):
			return true
		up = up.get_parent()
	return false


## Shader -> is it looked through (its text is long, and every batch near a cut asks).
static var _see_through := {}


## Glows, light shafts and water are looked through.
static func _solid(g: GeometryInstance3D, mesh: Mesh) -> bool:
	if g.transparency > 0.5:
		return false
	var m: Material = g.material_override
	if m == null and mesh.get_surface_count() > 0:
		m = (g as MeshInstance3D).get_active_material(0) if g is MeshInstance3D else mesh.surface_get_material(0)
	if m is BaseMaterial3D:
		var t := (m as BaseMaterial3D).transparency
		return t == BaseMaterial3D.TRANSPARENCY_DISABLED or t == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var shader := (m as ShaderMaterial).shader
		if not _see_through.has(shader):
			var code := shader.code
			_see_through[shader] = code.contains("blend_add") or code.contains("ALPHA =")
		return not _see_through[shader]
	return true


## THE LENS GOES ROUND WHAT STAYS. A shot of a face (somepony of the cast's is what it looks at) with a piece of the story's
## own set before it for most of its time, or with the lens in one, is taken from a little to the side, or from higher,
## or from nearer. A shot with her in plain sight is exactly where it was put.
## `cams` and `looks` as begin() has them. Returns {} or {turn (radians about what it looks at), lift, near (of the way)}.
func other_place(cams: Array, looks: Array) -> Dictionary:
	var face := Vector3.INF
	var least := OF_HER
	for n: Node in tree.get_nodes_in_group(CAST):
		var who := n as Node3D
		if who != null and who.is_visible_in_tree() and who.has_method(&"face_point"):
			var f: Vector3 = who.call(&"face_point")
			if f.distance_to(looks[0]) < least:
				least = f.distance_to(looks[0])
				face = f
	if face == Vector3.INF or face.distance_to(cams[0]) > 14.0:
		return {}
	# (What is gathered here begin() has no need to gather again.)
	_be_there(cams[0], true)
	if _spoiled(cams, face) * 2 <= cams.size():
		return {}
	for near: float in [0.0, 0.3]:
		for lift in LIFTS:
			for turn: float in ([0.0] + TURNS):
				var way := {"turn": deg_to_rad(turn), "lift": lift, "near": near}
				var moved := cams.map(func(c: Vector3) -> Vector3: return placed(c, looks[0], way))
				if _spoiled(moved, face) == 0 and not _pony_in(moved, face):
					return way
	return {}


const OF_HER := 0.7


static func placed(cam: Vector3, look: Vector3, way: Dictionary) -> Vector3:
	var off := (cam - look).rotated(Vector3.UP, way.turn)
	return look + off * (1.0 - float(way.near)) + Vector3(0, way.lift, 0)


## IN PLAY, NOT A CUT (crusaders.gd): nothing is taken away; is there a clear line from here to there? `learn` first, once.
func learn(at: Vector3) -> void:
	_gather(at)


func sees(cam: Vector3, look: Vector3) -> bool:
	var end := look - (look - cam).normalized() * minf(HER_OWN, cam.distance_to(look) * 0.4)
	for e: Array in _set:
		var b: AABB = e[0]
		if not is_instance_valid(e[1]) or b.has_point(look) or not b.intersects_segment(cam, end) or not (e[1] as Node3D).is_visible_in_tree():
			continue
		if _hit(_mesh_of(e), _place_of(e).affine_inverse(), cam, end):
			return false
	return true


## From how many of these places she is behind something, or the lens is in something.
func _spoiled(cams: Array, face: Vector3) -> int:
	var n := 0
	# What is of the place and has her inside of it (a cave) cannot step out either: see _blocks().
	var stay := _rest + _set.filter(func(e: Array) -> bool: return (e[0] as AABB).get_longest_axis_size() > 3.0 and (e[0] as AABB).has_point(face))
	for cam: Vector3 in cams:
		var end := face - (face - cam).normalized() * minf(HER_OWN, cam.distance_to(face) * 0.4)
		for e: Array in stay:
			if not is_instance_valid(e[1]) or not (e[1] as Node3D).is_visible_in_tree():
				continue
			var b: AABB = e[0] if int(e[2]) >= 0 else (e[1] as MeshInstance3D).global_transform * (e[1] as MeshInstance3D).get_aabb()
			var inside := b.grow(LENS).has_point(cam)
			if not inside and not b.intersects_segment(cam, end):
				continue
			var to := _place_of(e).affine_inverse()
			var mesh := _mesh_of(e)
			var bad := _hit(mesh, to, cam, end)
			if inside and not bad:
				for r in HULL_RAYS:
					bad = bad or _hit(mesh, to, cam, cam + r * (LENS if r.y >= 0.0 else 0.15))
			if bad:
				n += 1
				if log_it:
					_why = String((e[1] as Node).get_path())
				break
	return n


var _why := ""


## Nor from behind somepony else.
func _pony_in(cams: Array, face: Vector3) -> bool:
	for n: Node in tree.get_nodes_in_group(CAST) + tree.get_nodes_in_group(&"player"):
		var who := n as Node3D
		if who == null or not who.is_visible_in_tree() or who.has_method(&"face_point") and face.distance_to(who.call(&"face_point")) < 0.05:
			continue
		var low := who.global_position + Vector3(0, 0.3, 0)
		var high := who.global_position + Vector3(0, 1.4, 0)
		for cam: Vector3 in cams:
			var p := Geometry3D.get_closest_points_between_segments(cam, cam.lerp(face, 0.85), low, high)
			if p[0].distance_to(p[1]) < 0.5:
				return true
	return false


## A shot begins: `cams` where the lens will be and `looks` what it looks at from each. `fresh` when it is a cut.
func begin(cams: Array, looks: Array, fresh: bool) -> void:
	restore()
	_check(cams, looks, fresh)


## The lens is on its way.
func step(cam: Vector3, look: Vector3) -> void:
	_check([cam], [look], false)


## What was gathered is of here. (REACH is far more than a shot looks through: there is time on the way.)
func _be_there(at: Vector3, at_cut: bool) -> void:
	var off := _around.distance_to(at) if _around != Vector3.INF else INF
	for k: StringName in _jobs.keys():
		if (_jobs[k].at as Vector3).distance_to(at) < minf(8.0, off) and _go_on(_jobs[k], INF if at_cut else GATHER_MS):
			_take(_jobs[k])
			_jobs.erase(k)
			off = _around.distance_to(at)
	if off > (8.0 if at_cut else 12.0) or at_cut and Engine.get_process_frames() - _when > 600:
		_gather(at)
	elif off > 5.0:
		ahead(at, &"way")


## Every frame of a shot: on with what comes next.
func idle() -> void:
	for k: StringName in _jobs:
		if not _go_on(_jobs[k], GATHER_MS):
			return


func _check(cams: Array, looks: Array, at_cut: bool) -> void:
	if cams.is_empty():
		return
	_be_there(cams[0], at_cut)
	var faces: Array[Vector3] = []
	for n: Node in tree.get_nodes_in_group(CAST):
		var who := n as Node3D
		if who != null and who.is_visible_in_tree() and who.has_method(&"face_point"):
			faces.append(who.call(&"face_point"))
	var lines: Array = []
	var all := AABB(cams[0], Vector3.ZERO)
	for i in cams.size():
		var cam: Vector3 = cams[i]
		var look: Vector3 = looks[i]
		all = all.expand(cam)
		var ahead := (look - cam).normalized()
		var far := cam.distance_to(look)
		if far < 14.0:
			lines.append([cam, look, false])
			all = all.expand(look)
		for f in faces:
			var d := f - cam
			if d.length() < 12.0 and ahead.angle_to(d) < 0.36 and d.length() < far + 3.5:
				lines.append([cam, f, true])
				all = all.expand(f)
	if at_cut:
		_step_out(lines, cams, looks)
	all = all.grow(LENS)
	for e: Array in _set:
		var b: AABB = e[0]
		if not b.intersects(all) or not is_instance_valid(e[1]):
			continue
		if _blocks(e, lines, cams, looks):
			_leave_out(e, at_cut)


var _when := 0
var _ponies_out: Array[Node3D] = []


## A pony of the herd, or a townspony, between the lens and them is out of this shot too.
func _step_out(lines: Array, cams: Array, looks: Array) -> void:
	for n: Node in PlacedScript.about(tree.root, "CharacterBody3D"):
		var who := n as Node3D
		if not who.is_visible_in_tree() or not who.has_method(&"get_animation_player") or who.is_in_group(&"player") or who.has_method(&"swallow_jump"):
			continue
		# (One a scene stood there itself: the Mayor at her window was gone from the picture of it.)
		if who is Npc and not who.is_in_group(Npc.GROUP):
			continue
		var p := who.global_position + Vector3(0, 0.8, 0)
		if p.distance_to(cams[0]) > 14.0:
			continue
		var wanted := false
		for look: Vector3 in looks:
			wanted = wanted or look.distance_to(p) < 1.6
		if wanted:
			continue
		var low := p - Vector3(0, 0.4, 0)
		var high := p + Vector3(0, 0.6, 0)
		for l: Array in lines:
			var near := Geometry3D.get_closest_points_between_segments(l[0], (l[0] as Vector3).lerp(l[1], 0.85), low, high)
			if near[0].distance_to(near[1]) < 0.38 or Geometry3D.get_closest_point_to_segment(l[0], low, high).distance_to(l[0]) < 0.9:
				who.visible = false
				_ponies_out.append(who)
				if log_it:
					print("SHOT_CLEARED pony ", who.name)
				break


func _blocks(e: Array, lines: Array, cams: Array, looks: Array) -> bool:
	var b: AABB = e[0]
	for look: Vector3 in looks:
		if b.grow(0.05).has_point(look):
			return false
	var g := e[1] as GeometryInstance3D
	if not g.is_visible_in_tree():
		return false
	var mesh: Mesh = null
	var to: Transform3D
	for l: Array in lines:
		var a: Vector3 = l[0]
		var z: Vector3 = l[1]
		if b.has_point(z) and b.get_longest_axis_size() > 3.0 and l[2]:
			# She is inside of it.
			return false
		# (A shot of a place, nopony in it: only what is right in front of the lens is in the way of it.)
		var end := z - (z - a).normalized() * minf(HER_OWN, a.distance_to(z) * 0.4) if l[2] else a.lerp(z, 0.5)
		if not b.intersects_segment(a, end):
			continue
		if mesh == null:
			mesh = _mesh_of(e)
			to = _place_of(e).affine_inverse()
		if _hit(mesh, to, a, end):
			return true
	for cam: Vector3 in cams:
		if not b.grow(LENS).has_point(cam):
			continue
		if mesh == null:
			mesh = _mesh_of(e)
			to = _place_of(e).affine_inverse()
		for r in HULL_RAYS:
			# (What is under the lens is the ground it stands over.)
			if _hit(mesh, to, cam, cam + r * (LENS if r.y >= 0.0 else 0.15)):
				return true
	return false


static func _mesh_of(e: Array) -> Mesh:
	return (e[1] as MultiMeshInstance3D).multimesh.mesh if int(e[2]) >= 0 else (e[1] as MeshInstance3D).mesh


static func _place_of(e: Array) -> Transform3D:
	var g := e[1] as GeometryInstance3D
	return g.global_transform * PlacedScript.at((g as MultiMeshInstance3D).multimesh, e[2]) if int(e[2]) >= 0 else g.global_transform


static func _hit(mesh: Mesh, to: Transform3D, a: Vector3, b: Vector3) -> bool:
	var id := mesh.get_rid()
	if not _tris.has(id):
		_tris[id] = mesh.generate_triangle_mesh()
	var t: TriangleMesh = _tris[id]
	return t != null and not t.intersect_segment(to * a, to * b).is_empty()


## The whole of the thing `g` is a part of: a sign goes with its post and its words.
func _whole(g: GeometryInstance3D) -> Array:
	var place := tree.current_scene
	var top: Node = g
	while top.get_parent() != null and top.get_parent() != place:
		var up := top.get_parent()
		if String(up.name) in SCENERY or up.get_parent() == place and not String(up.name).begins_with("Sign"):
			break
		var parts := up.find_children("*", "GeometryInstance3D", true, false)
		if parts.size() > 60:
			break
		var box := g.global_transform * g.get_aabb()
		for p: GeometryInstance3D in parts:
			box = box.merge(p.global_transform * p.get_aabb())
		if box.get_longest_axis_size() > WHOLE_SIZE:
			break
		top = up
	return [g] if top == g else top.find_children("*", "GeometryInstance3D", true, false)


const WHOLE_SIZE := 5.0


func _leave_out(e: Array, at_cut: bool) -> void:
	if int(e[2]) < 0:
		for g: GeometryInstance3D in _whole(e[1]):
			if not g is MultiMeshInstance3D and g.is_visible_in_tree():
				_leave_part([e[0], g, -1], at_cut)
	else:
		_leave_part(e, at_cut)


func _leave_part(e: Array, at_cut: bool) -> void:
	var g := e[1] as GeometryInstance3D
	for was: Array in _gone:
		if was[0] == g and was[1] == e[2]:
			return
	if log_it:
		print("SHOT_CLEARED %s %d %s" % [g.get_path(), e[2], "" if at_cut else "as it moves"])
	if int(e[2]) >= 0:
		var mm := (g as MultiMeshInstance3D).multimesh
		var xf := PlacedScript.at(mm, e[2])
		_gone.append([g, e[2], xf, 0])
		if at_cut:
			PlacedScript.put(mm, e[2], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin))
		else:
			var i: int = e[2]
			var tw := g.create_tween()
			tw.tween_method(func(k: float) -> void: PlacedScript.put(mm, i, Transform3D(xf.basis.scaled(Vector3.ONE * maxf(k, 0.0001)), xf.origin)), 1.0, 0.0, 0.22)
			(_gone[-1] as Array).append(tw)
		return
	var shade := g.cast_shadow
	_gone.append([g, -1, shade, g.layers])
	if at_cut:
		_only_shade(g)
	else:
		var tw := g.create_tween()
		tw.tween_method(func(k: float) -> void: g.set_instance_shader_parameter(&"dither_fade", k), 1.0, 0.0, 0.2)
		tw.tween_callback(_only_shade.bind(g))
		(_gone[-1] as Array).append(tw)


## Out of the picture, its shadow still on the grass.
static func _only_shade(g: GeometryInstance3D) -> void:
	if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		g.layers = 0
	else:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func restore() -> void:
	for was: Array in _gone:
		if was.size() > 4 and (was[4] as Tween).is_valid():
			(was[4] as Tween).kill()
		if not is_instance_valid(was[0]):
			continue
		var g := was[0] as GeometryInstance3D
		if int(was[1]) >= 0:
			PlacedScript.put((g as MultiMeshInstance3D).multimesh, was[1], was[2])
			continue
		g.layers = was[3]
		g.cast_shadow = was[2]
		if was.size() > 4:
			g.set_instance_shader_parameter(&"dither_fade", 1.0)
	_gone.clear()
	for who: Variant in _ponies_out:
		if is_instance_valid(who):
			(who as Node3D).visible = true
	_ponies_out.clear()
