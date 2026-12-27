extends Node
## WHAT IS WRONG WITH A SCENE'S STAGING, MEASURED. Every scene goes through systems/cinematic.gd, which wakes this when
## FILLY_STAGE_WATCH names a file: run any probe that starts scenes (headless is enough) with that set, and each scene
## played adds one line of JSON. tools/stage_watch.py runs them all and ranks them.
##   per shot, ten times a second:  is her face, her chest, are her hooves in the picture and nothing drawn in front of
##   them; is the lens in something or grazing it; how far are the hooves off what is drawn under them; do two bodies
##   share a place, or a body and a prop
##   and is all of her there (body, head, hooves, mane, tail, eyes: _missing); is there one of her; is she one you sent away
##   every frame:  does anypony jump or spin in place; does a hoof that is down slide; is somepony frozen; are two in step
##   round the scene:  where everypony stood and looked the frame before it, and the frame after, against its own
##   first and last picture of her; and the same of you
const PlacedScript := preload("res://systems/placed.gd")
## Looked at ten times a second (tools/stage_watch.py plays at 30 frames a second).
const EVERY := 3
const ROWS := 15.0
const NEAR := 26.0

## Two makes of skeleton.
const PARTS := {
	&"head": ["Head", "DEF_Head"], &"chest": ["Chest2", "DEF_Chest1"], &"rump": ["Pelvis", "DEF_Hip"],
	&"fl": ["LeftBall", "DEF_FrontHoof.L"], &"fr": ["RightBall", "DEF_FrontHoof.R"],
	&"hl": ["LeftFoot", "DEF_RearHoof.L"], &"hr": ["RightFoot", "DEF_RearHoof.R"],
	&"eyel": ["LeftEye", "CON_UpperEyelid.L"], &"eyer": ["RightEye", "CON_UpperEyelid.R"]}
const HOOVES: Array[StringName] = [&"fl", &"fr", &"hl", &"hr"]

## The last of her skeleton's modifiers: what is drawn is what they leave, and nothing outside them can see it.
class Tap extends SkeletonModifier3D:
	var want: Array = []
	var got := {}

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk != null:
			for b: int in want:
				got[b] = sk.get_bone_global_pose(b)


var out := ""
var cin: Node
var scene := {}
var shot := {}
var _who := {}
var _geo: Array = []
var _tris := {}
var _n := 0
var _last := {}
var _after := -1
var _hist: Array = []
var _last_seen := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("STAGE_WATCH user folder ", OS.get_user_data_dir())
	get_tree().process_frame.connect(_frame)
	# A chance Rainboom in the middle of what is being measured only costs the run its time.
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(func() -> void:
		for n in get_tree().root.find_children("*", "Node", true, false):
			if n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("sky_events.gd"):
				n.set_process(false)
				t.stop())
	add_child(t)


## FILLY_STAGE_SKIP=early|middle|last: every scene is skipped there, to see what breaks (tools/stage_watch.py skip).
var _skip_at := OS.get_environment("FILLY_STAGE_SKIP")
var _skip_in := -1.0


func _skip_plan(i: int, s: Dictionary, of: int) -> void:
	var half := minf(float(s.get("time", 2.0)) * 0.5, 1.2 if (s.get("until", Callable()) as Callable).is_valid() else 9.0)
	if _skip_at == "early" and i == 0:
		_skip_in = minf(half, 0.3)
	elif _skip_at == "middle" and i == of / 2 or _skip_at == "last" and i == of - 1:
		_skip_in = half


func _process(delta: float) -> void:
	if _skip_in < 0.0:
		return
	_skip_in -= delta
	if _skip_in < 0.0:
		print("STAGE_SKIP %s %s" % [_skip_at, scene.get("scene", "")])
		get_parent().call(&"skip")


func wants_whole() -> bool:
	if _skip_at != "":
		return false
	var names := OS.get_environment("FILLY_STAGE_WHOLE")
	if names == "":
		return true
	for n: String in names.split(","):
		if String(scene.get("scene", "")).begins_with(n):
			return true
	return false


func scene_starts(by: String) -> void:
	print("STAGE_SCENE ", by)
	_close()
	# (One straight after another: this one is not to be shut when the last one's time is up.)
	_after = 0
	scene = {"scene": by, "shots": [], "before": _all(), "snaps_in": {}, "snaps_out": {}}
	_last_seen.clear()
	shot = {}


func shot_starts(i: int, s: Dictionary, of := 1) -> void:
	_skip_plan(i, s, of)
	_shut_shot()
	shot = {"i": i, "time": s.get("time", 2.0), "ends_itself": (s.get("until", Callable()) as Callable).is_valid(), "n": 0, "who": {}, "no_face": 0, "face_hid": 0, "chest_hid": 0,
		"by": {}, "lens_in": 0, "lens_graze": 0, "lens_by": {}, "under": 0, "empty": 0, "subject": {}, "overlap": {}, "prop_through": {},
		"parts": {}, "twice": {}, "sent": {}, "feet_hid": 0, "says": {}, "near": {},
		"snap": {}, "step": {}, "frames": 0, "cam": [], "first": {}}
	_hist.clear()
	_last.clear()
	_who = _find()
	_geo.clear()


func scene_ends(skipped: bool) -> void:
	_skip_in = -1.0
	_shut_shot()
	scene["skipped"] = skipped
	# Once the bars are off and the game is back.
	_after = 16


func _shut_shot() -> void:
	if not shot.is_empty() and not scene.is_empty():
		_still_and_step()
		for n: String in shot.who:
			var l: Array = shot.who[n].slip
			l.sort()
			shot.who[n].slip = snappedf(l[l.size() / 2], 0.01) if l.size() > 20 else 0.0
		shot.erase("first")
		(scene.shots as Array).append(shot)
	shot = {}


func _close() -> void:
	if scene.is_empty():
		return
	scene.erase("before")
	var f := FileAccess.open(out, FileAccess.READ_WRITE) if FileAccess.file_exists(out) else FileAccess.open(out, FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(scene))
	f.close()
	scene = {}


func _exit_tree() -> void:
	_close()


# --- who is here -----------------------------------------------------------------------------------------------------

## Every pony that is drawn anywhere: {instance id: {name, node, sk, bones, drop}}.
func _find() -> Dictionary:
	var all := {}
	for sk: Skeleton3D in get_tree().root.find_children("*", "Skeleton3D", true, false):
		if not sk.is_visible_in_tree():
			continue
		var bones := {}
		for p: StringName in PARTS:
			for b: String in PARTS[p]:
				if sk.find_bone(b) >= 0:
					bones[p] = sk.find_bone(b)
		if bones.size() < PARTS.size():
			continue
		var n: Node = sk
		var name := ""
		var top: Node3D = sk
		while n != null and name == "":
			if n.is_in_group(&"player") or n.has_method(&"swallow_jump"):
				name = "you"
			elif n is StageActor:
				name = String((n as StageActor).id)
			elif n is Pony and (n as Pony).get_data() != null:
				name = String((n as Pony).get_data().id)
			elif n is Npc or n is Attendant:
				name = String(n.name).trim_prefix("Npc_")
			if n is Node3D:
				top = n
			n = n.get_parent()
			if name == "" and (n == null or n == get_tree().current_scene):
				name = "~" + String(sk.get_parent().get_parent().name)
				top = sk
		var tap := sk.get_node_or_null(^"StageTap") as Tap
		if tap == null:
			tap = Tap.new()
			tap.name = "StageTap"
			tap.want = bones.values()
			sk.add_child(tap)
		elif tap.get_index() != sk.get_child_count() - 1:
			sk.move_child(tap, -1)
		all[sk.get_instance_id()] = {"tap": tap, "name": name, "sk": sk, "bones": bones, "top": top, "stage": top is StageActor}
	return all


func _at(w: Dictionary, part: StringName) -> Vector3:
	return (w.sk as Skeleton3D).global_transform * _pose(w, part).origin


func _pose(w: Dictionary, part: StringName) -> Transform3D:
	var b: int = w.bones[part]
	return (w.tap as Tap).got.get(b, (w.sk as Skeleton3D).get_bone_global_pose(b))


func _face(w: Dictionary) -> Vector3:
	return (_at(w, &"eyel") + _at(w, &"eyer")) * 0.5


## The bottom of a hoof: where the ground was under that bone when she was made standing.
func _sole(w: Dictionary, part: StringName) -> Vector3:
	var sk: Skeleton3D = w.sk
	var b: int = w.bones[part]
	var rest := sk.get_bone_global_rest(b)
	var down := rest.affine_inverse() * Vector3(rest.origin.x, 0.0, rest.origin.z)
	return sk.global_transform * (_pose(w, part) * down)


## Which way she stands, from her body and not from a node's turn.
func _yaw(w: Dictionary) -> float:
	var d := _at(w, &"chest") - _at(w, &"rump")
	return rad_to_deg(atan2(d.x, d.z))


func _all() -> Dictionary:
	var o := {}
	var all := _find()
	for id: int in all:
		var w: Dictionary = all[id]
		var mid := (_at(w, &"chest") + _at(w, &"rump")) * 0.5
		if not o.has(w.name):
			o[w.name] = []
		(o[w.name] as Array).append([mid, _yaw(w), w.stage])
	return o


## FILLY_STAGE_PICS=<abs dir>: a picture of every scene played, five a second, whatever probe plays it.
var _pics := OS.get_environment("FILLY_STAGE_PICS")
const PIC_EVERY := 6


func _take() -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
	var d := _pics.path_join(String(scene.scene).replace(":", "_"))
	DirAccess.make_dir_recursive_absolute(d)
	img.save_jpg("%s/s%02d_%04d.jpg" % [d, shot.i, _n / PIC_EVERY], 0.88)
	# (gpu_run.sh waits for a first picture, and not every probe takes any.)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames=") and not FileAccess.file_exists(a.substr(9).path_join("f_0000.jpg")):
			img.save_jpg(a.substr(9).path_join("f_0000.jpg"), 0.88)


# --- every frame -----------------------------------------------------------------------------------------------------

func _frame() -> void:
	if _after > 0:
		_after -= 1
		if _after == 0:
			_after_it()
			_close()
		return
	if shot.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	shot.frames += 1
	_n += 1
	if _pics != "" and _n % PIC_EVERY == 0:
		_take()
	if _geo.is_empty() or _n % 90 == 0:
		_who = _find()
		_gather(cam)
	var snap_of := {}
	for id: int in _who.keys():
		var w: Dictionary = _who[id]
		if not is_instance_valid(w.sk) or not (w.sk as Skeleton3D).is_visible_in_tree():
			_last.erase(id)
			continue
		var mid := (_at(w, &"chest") + _at(w, &"rump")) * 0.5
		if mid.distance_to(cam.global_position) > NEAR:
			_last.erase(id)
			continue
		var yaw := _yaw(w)
		var soles := [_sole(w, &"fl"), _sole(w, &"fr"), _sole(w, &"hl"), _sole(w, &"hr")]
		var root := (w.top as Node3D).global_position
		var seen := _in_picture(cam, mid) or _in_picture(cam, _face(w))
		if seen:
			_last_seen[w.name] = [mid, yaw, shot.i]
			if not (shot.first as Dictionary).has(w.name):
				shot.first[w.name] = true
				_came_from(w, mid, yaw)
		if _last.has(id) and seen:
			var l: Array = _last[id]
			var moved := mid.distance_to(l[0])
			var spun := absf(angle_difference(deg_to_rad(yaw), deg_to_rad(l[1])))
			var rec := _rec(w)
			# (A gallop is as far in a frame as a jump, but every frame.)
			if (moved > maxf(0.3, 2.5 * float(l[3])) or spun > maxf(0.55, 2.5 * float(l[4]))) and shot.frames > 3:
				rec.snaps += 1
				if rec.snaps <= 3:
					(rec.snap_at as Array).append([shot.frames, snappedf(moved, 0.01), snappedf(rad_to_deg(spun), 1.0)])
			# A hoof that is down stays where it is.
			for k in 4:
				var s: Vector3 = soles[k]
				var was: Vector3 = l[2][k]
				if s.y - w.get("ground", root.y) < 0.012 and s.y - w.get("ground", root.y) > -0.1 and was.y - w.get("ground", root.y) < 0.012:
					var d := Vector2(s.x - was.x, s.z - was.z).length() / maxf(get_process_delta_time(), 0.001)
					rec.down += 1
					if (rec.slip as Array).size() < 1500 and moved > 0.25 * get_process_delta_time() and spun < 0.7 * get_process_delta_time():
						(rec.slip as Array).append(d)
		var went: Array = _last.get(id, [mid, yaw])
		_last[id] = [mid, yaw, soles, mid.distance_to(went[0]), absf(angle_difference(deg_to_rad(yaw), deg_to_rad(went[1])))]
	if _n % EVERY == 0:
		_look(cam)
	if _n % 2 == 0:
		_remember(cam)


func _rec(w: Dictionary) -> Dictionary:
	if not (shot.who as Dictionary).has(w.name):
		shot.who[w.name] = {"seen": 0, "snaps": 0, "snap_at": [], "down": 0, "slip": [], "gap": [], "still": 0.0, "clips": {}}
	return shot.who[w.name]


func _in_picture(cam: Camera3D, p: Vector3, edge := 0.0) -> bool:
	if cam.is_position_behind(p):
		return false
	var size := get_viewport().get_visible_rect().size
	var s := cam.unproject_position(p)
	# The bars take a tenth off the top and the bottom.
	return s.x > size.x * edge and s.x < size.x * (1.0 - edge) and s.y > size.y * (0.10 + edge) and s.y < size.y * (0.90 - edge)


# --- what is drawn ---------------------------------------------------------------------------------------------------

func _gather(cam: Camera3D) -> void:
	_geo.clear()
	var c := cam.global_position
	var ponies := {}
	for id: int in _who:
		if is_instance_valid(_who[id].sk):
			ponies[(_who[id].sk as Node).get_parent()] = true
	var fwd := -cam.global_basis.z
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D or not _solid_look(g, mm.mesh):
				continue
			var box := mm.mesh.get_aabb()
			var many := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
			for i in many:
				var xf := g.global_transform * PlacedScript.at(mm, i)
				var b := xf * box
				if b.size.length() > 0.02 and _dist(b, c) < NEAR:
					_geo.append([b, xf, mm.mesh, g, true])
			continue
		if not g is MeshInstance3D or (g as MeshInstance3D).mesh == null:
			continue
		var m := g as MeshInstance3D
		if m.skin != null:
			continue
		var b := m.global_transform * m.get_aabb()
		if _dist(b, c) > NEAR or not _solid_look(m, m.mesh):
			continue
		if m.visibility_range_begin > 0.0 and m.global_position.distance_to(c) < m.visibility_range_begin:
			continue
		if m.visibility_range_end > 0.0 and m.global_position.distance_to(c) > m.visibility_range_end:
			continue
		var on: Node = null
		var up: Node = m
		while up != null:
			if ponies.has(up):
				on = up
				break
			up = up.get_parent()
		if on == null:
			_geo.append([b, m.global_transform, m.mesh, m, false])


static func _dist(b: AABB, p: Vector3) -> float:
	return p.clamp(b.position, b.end).distance_to(p)


## Glows, light shafts, shades and water are looked through.
func _solid_look(g: GeometryInstance3D, mesh: Mesh) -> bool:
	if g.transparency > 0.5 or g.layers == 0:
		return false
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D and mesh.get_surface_count() > 0:
		m = (g as MeshInstance3D).get_active_material(0)
	elif m == null and mesh.get_surface_count() > 0:
		m = mesh.surface_get_material(0)
	if m is BaseMaterial3D:
		var t := (m as BaseMaterial3D).transparency
		return t != BaseMaterial3D.TRANSPARENCY_ALPHA or (m as BaseMaterial3D).albedo_color.a > 0.9 and (m as BaseMaterial3D).albedo_texture == null
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var code := (m as ShaderMaterial).shader.code
		return not code.contains("blend_add") and not (code.contains("ALPHA =") and not code.contains("ALPHA_SCISSOR"))
	return true


## [how far along (0..1), what] of the first thing drawn between two points; [] for nothing.
func _hit(a: Vector3, b: Vector3, not_in: Array = []) -> Array:
	var best := []
	for g: Array in _geo:
		if (g[0] as AABB).intersects_segment(a, b) == null and not (g[0] as AABB).has_point(a):
			continue
		if not is_instance_valid(g[3]) or not (g[3] as Node3D).is_visible_in_tree() or not_in.has(g[3]):
			continue
		var xf: Transform3D = (g[3] as Node3D).global_transform if not g[4] else g[1]
		if absf(xf.basis.determinant()) < 0.0000001:
			continue
		var mesh: Mesh = g[2]
		if not _tris.has(mesh):
			_tris[mesh] = mesh.generate_triangle_mesh()
		var t: TriangleMesh = _tris[mesh]
		if t == null:
			continue
		var inv := xf.affine_inverse()
		var h := t.intersect_segment(inv * a, inv * b)
		if h.is_empty():
			continue
		var at: Vector3 = xf * (h["position"] as Vector3)
		var k := a.distance_to(at) / maxf(a.distance_to(b), 0.0001)
		if best.is_empty() or k < best[0]:
			best = [k, _named(g[3]), at]
	return best


func _named(n: Node) -> String:
	var s := String(n.name)
	var up := n.get_parent()
	var k := 0
	while up != null and up != get_tree().current_scene and k < 3:
		s = String(up.name) + "/" + s
		up = up.get_parent()
		k += 1
	return s


# --- ten times a second ----------------------------------------------------------------------------------------------

func _look(cam: Camera3D) -> void:
	shot.n += 1
	var lens := cam.global_position
	var here := []
	for id: int in _who:
		var w: Dictionary = _who[id]
		if is_instance_valid(w.sk) and (w.sk as Skeleton3D).is_visible_in_tree() and _at(w, &"chest").distance_to(lens) < NEAR:
			here.append(w)
	# HER: whoever the lens is turned on.
	var fwd := -cam.global_basis.z
	var subject := {}
	var least := 0.34
	for w: Dictionary in here:
		for p: Vector3 in [_face(w), (_at(w, &"chest") + _at(w, &"rump")) * 0.5]:
			var off := fwd.angle_to(p - lens) + (0.0 if w.stage or w.name == "you" else 0.12) + p.distance_to(lens) * 0.002
			if off < least:
				least = off
				subject = w
	if subject.is_empty():
		shot.empty += 1
	else:
		shot.subject[subject.name] = int(shot.subject.get(subject.name, 0)) + 1
		var face := _face(subject)
		# From just in front of her eyes, so her own muzzle is not asked.
		var f_in := _in_picture(cam, face)
		if not f_in:
			shot.no_face += 1
		for q: Array in [["face_hid", face, f_in], ["chest_hid", _at(subject, &"chest"), _in_picture(cam, _at(subject, &"chest"))]]:
			if not q[2]:
				continue
			var h := _hit(lens, lens.lerp(q[1], 1.0 - 0.22 / maxf(lens.distance_to(q[1]), 0.3)))
			var by := String(h[1]) if not h.is_empty() else _pony_between(lens, q[1], subject, here)
			if by != "":
				shot[q[0]] += 1
				shot.by[by] = int(shot.by.get(by, 0)) + 1
		var feet := 0
		var feet_in := 0
		for k: StringName in HOOVES:
			var s := _sole(subject, k) + Vector3(0, 0.12, 0)
			if _in_picture(cam, s):
				feet_in += 1
				feet += 1 if not _hit(lens, lens.lerp(s, 0.97)).is_empty() else 0
		if feet_in > 0 and feet == feet_in:
			shot.feet_hid += 1
	# WHO IS SPEAKING: [for how long, how much of it her face was in the picture and seen].
	for w: Dictionary in here:
		var a := w.top as StageActor
		if a == null or a.acting == null or not a.acting.is_talking() or a.global_position.distance_to(lens) > 16.0:
			continue
		var r: Array = shot.says.get(w.name, [0, 0])
		r[0] += 1
		var f := _face(w)
		if _in_picture(cam, f) and _hit(lens, lens.lerp(f, 1.0 - 0.22 / maxf(lens.distance_to(f), 0.3))).is_empty() and _pony_between(lens, f, w, here) == "":
			r[1] += 1
		shot.says[w.name] = r
	# WHAT IS WRITTEN OVER A HEAD, and runs out of the picture.
	for n: Node in get_tree().get_nodes_in_group(&"barks"):
		var l := n as Label3D
		if l == null or not l.is_visible_in_tree() or l.global_position.distance_to(lens) > 14.0 or shot.ends_itself:
			continue
		if not _in_picture(cam, l.global_position + Vector3(0, 0.1, 0), 0.04):
			var k := l.text.left(24)
			(shot.get_or_add("cut_off", {}) as Dictionary)[k] = int((shot.cut_off as Dictionary).get(k, 0)) + 1
	# THE LENS: in something, or so near that it fills the corner.
	var graze := ""
	for d: Vector3 in [fwd, fwd + cam.global_basis.x * 0.6, fwd - cam.global_basis.x * 0.6, fwd + cam.global_basis.y * 0.4, fwd - cam.global_basis.y * 0.4]:
		var h := _hit(lens, lens + d.normalized() * 0.55)
		if not h.is_empty():
			graze = h[1]
			break
	if graze != "":
		shot.lens_graze += 1
		shot.lens_by[graze] = int(shot.lens_by.get(graze, 0)) + 1
	var above := _hit(lens + Vector3(0, 0.02, 0), lens - Vector3(0, 0.3, 0))
	var roof := _hit(lens, lens + Vector3(0, 3.0, 0))
	if above.is_empty() and not roof.is_empty() and String(roof[1]).to_lower().contains("ground"):
		shot.under += 1
	for w: Dictionary in here:
		# (The one the shot is of as well: Octavia's own head had the lens in it for 2.6 s and she was passed over here.)
		if _off_body(w, lens) < 0.02:
			shot.lens_in += 1
			shot.lens_by[w.name] = int(shot.lens_by.get(w.name, 0)) + 1
	# THEIR HOOVES, and who stands in whom.
	var names := {}
	for i in here.size():
		var w: Dictionary = here[i]
		if not _in_picture(cam, _at(w, &"chest")) and not _in_picture(cam, _face(w)):
			continue
		for m: String in _missing(w, cam):
			var k := "%s: %s" % [w.name, m]
			if not (shot.parts as Dictionary).has(k):
				print("STAGE_PART ", scene.scene, " shot ", shot.i, " ", k)
			shot.parts[k] = int(shot.parts.get(k, 0)) + 1
		# (All that is nearer the lens than a meter screen-doors away, shaders/dither.gdshaderinc: whichever of her that is.)
		for part: Array in [[&"chest", 0.24], [&"rump", 0.24], [&"face", 0.2]]:
			var at_: Vector3 = _face(w) if part[0] == &"face" else _at(w, part[0])
			var deep := -(cam.global_transform.affine_inverse() * at_).z - float(part[1])
			if deep > -0.3 and deep < 0.62 and _in_picture(cam, cam.global_position + (at_ - cam.global_position).normalized() * 2.0, -0.12):
				var k := "%s's %s dissolves at the lens" % [w.name, part[0]]
				shot.near[k] = int(shot.near.get(k, 0)) + 1
		var a := w.top as StageActor
		if not String(w.name).begins_with("~") and not (a != null and a.twin):
			if names.has(w.name):
				shot.twice[w.name] = int(shot.twice.get(w.name, 0)) + 1
			names[w.name] = true
			if w.name in _sent_away():
				shot.sent[w.name] = int(shot.sent.get(w.name, 0)) + 1
		var r := _rec(w)
		r.seen += 1
		var low := INF
		var at := Vector3.ZERO
		for k: StringName in HOOVES:
			var s := _sole(w, k)
			if s.y < low:
				low = s.y
				at = s
		var h := _hit(at + Vector3(0, 0.55, 0), at - Vector3(0, 1.6, 0))
		var fly := (w.sk as Node).get_node_or_null(^"Flight")
		if fly != null and float(fly.get("amount")) > 0.05:
			w["ground"] = -INF
		elif not h.is_empty():
			w["ground"] = (h[2] as Vector3).y
			(r.gap as Array).append(snappedf(low - (h[2] as Vector3).y, 0.001))
		else:
			w["ground"] = -INF
		for j in range(i + 1, here.size()):
			var o: Dictionary = here[j]
			var d := _apart(w, o)
			if d < 0.24:
				var k := "%s+%s" % [w.name, o.name]
				shot.overlap[k] = int(shot.overlap.get(k, 0)) + 1
		var thr := _hit(_at(w, &"rump"), _at(w, &"chest"))
		if thr.is_empty():
			thr = _hit(_at(w, &"chest"), _face(w).lerp(_at(w, &"chest"), 0.25))
		if not thr.is_empty():
			var k := "%s in %s" % [w.name, thr[1]]
			shot.prop_through[k] = int(shot.prop_through.get(k, 0)) + 1


# --- all of her ------------------------------------------------------------------------------------------------------

## What each of her meshes is, by its name; "" for what may come and go (teeth, wings, a hat, lashes, the light in an eye).
static func _part(mi: Node) -> String:
	var n := String(mi.name).to_lower()
	for skip: String in ["lash", "brow", "teeth", "tongue", "highlight", "wing", "horn", "cape", "hat", "outline"]:
		if n.contains(skip):
			return ""
	for k: String in ["mane", "tail", "hooves", "ears", "heads"]:
		if n.contains(k + "_") or n.contains("_" + k):
			return k
	if n.contains("hair"):
		return "mane"
	if n.contains("iris") or n.contains("eye"):
		return "eyes"
	return "body" if n.contains("bodies") or n.contains("base_body") else ""


## Which of her is not drawn, and why.
func _missing(w: Dictionary, cam: Camera3D) -> Array[String]:
	var out_: Array[String] = []
	var sk: Skeleton3D = w.sk
	if not w.has("parts"):
		w["parts"] = sk.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return _part(m) != "").map(func(m: Node) -> Array: return [m, _part(m)])
		# (A mesh taken off her leaves no mesh to ask.)
		w["had"] = {}
		for e: Array in w.parts:
			w.had[e[1]] = true
		if not (w.parts as Array).is_empty() and not w.had.has("body"):
			w["bare"] = true
	if w.has("bare"):
		out_.append("body: there is none")
	for e: Array in w.parts:
		var why := why_unseen(e[0], sk, cam)
		if why != "":
			out_.append("%s: %s" % [e[1], why])
	return out_


static func why_unseen(m: Variant, sk: Skeleton3D, cam: Camera3D) -> String:
	if not is_instance_valid(m):
		return "freed"
	var g := m as MeshInstance3D
	if not g.is_visible_in_tree():
		# (Body, ears and hooves drawn as one: world/gala_folk.gd _lean. Then that one is asked.)
		var one := sk.get_node_or_null(^"Coat") as MeshInstance3D
		if one != null and one != g and not g.visible and _part(g) in ["body", "ears", "hooves"]:
			return why_unseen(one, sk, cam)
		return "not visible"
	if cam != null and (g.layers & cam.cull_mask) == 0:
		return "on no layer the lens sees"
	if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return "only its shadow"
	if g.transparency > 0.3:
		return "see-through"
	var fade: Variant = g.get_instance_shader_parameter(&"dither_fade")
	if fade != null and float(fade) < 0.95:
		return "dithered to %.2f" % float(fade)
	if g.mesh == null or g.mesh.get_surface_count() == 0:
		return "no mesh"
	if cam != null and g.visibility_range_end > 0.0 and cam.global_position.distance_to(g.global_transform * g.get_aabb().get_center()) > g.visibility_range_end:
		return "past its reach"
	if absf(g.global_basis.determinant()) < absf(sk.global_basis.determinant()) * 0.05:
		return "scaled to nothing"
	if g.skin != null and not g.get_node_or_null(g.skeleton) is Skeleton3D:
		return "off its bones"
	for i in g.mesh.get_surface_count():
		var mat := g.get_active_material(i)
		if mat == null:
			return "no material"
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and (mat as BaseMaterial3D).albedo_color.a < 0.5 and not String(mat.resource_name).contains("Transparent"):
			return "a clear material"
	return ""


var _sent: Array = []
var _sent_at := -1000


func _sent_away() -> Array:
	if _n - _sent_at > 200:
		_sent_at = _n
		var r := get_tree().current_scene
		_sent = (r.call(&"_delivered_named_ids") as Array).map(func(i: Variant) -> String: return str(i)) if r != null and r.has_method(&"_delivered_named_ids") else []
	return _sent


func _spine(w: Dictionary) -> Array:
	return [_at(w, &"rump"), _at(w, &"chest"), _at(w, &"head")]


func _off_body(w: Dictionary, p: Vector3) -> float:
	var s := _spine(w)
	return min(Geometry3D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) - 0.3, _face(w).distance_to(p) - 0.32,
		# (And her whole head, which is as deep as it is wide: the lens was in Octavia's cheek, half a meter from between her eyes.)
		Geometry3D.get_closest_point_to_segment(p, s[2], _face(w)).distance_to(p) - 0.4)


func _apart(a: Dictionary, b: Dictionary) -> float:
	var s := _spine(a)
	var o := _spine(b)
	var least := INF
	for i in 2:
		for j in 2:
			var p := Geometry3D.get_closest_points_between_segments(s[i], s[i + 1], o[j], o[j + 1])
			least = minf(least, p[0].distance_to(p[1]))
	return least


func _pony_between(lens: Vector3, to: Vector3, her: Dictionary, here: Array) -> String:
	for w: Dictionary in here:
		if w.sk == her.sk:
			continue
		var s := _spine(w)
		for i in 2:
			var p := Geometry3D.get_closest_points_between_segments(lens, lens.lerp(to, 0.9), s[i], s[i + 1])
			if p[0].distance_to(p[1]) < (0.22 if i == 0 else 0.2):
				return "pony " + String(w.name)
	return ""


# --- alive -----------------------------------------------------------------------------------------------------------

## Twenty times a second: how everypony in the picture is bent, and what clip she is in.
func _remember(cam: Camera3D) -> void:
	var row := {}
	for id: int in _who:
		var w: Dictionary = _who[id]
		if not is_instance_valid(w.sk) or not (w.sk as Skeleton3D).is_visible_in_tree():
			continue
		if not _in_picture(cam, _at(w, &"head")) or _at(w, &"head").distance_to(cam.global_position) > 14.0:
			continue
		var sk: Skeleton3D = w.sk
		var ap: AnimationPlayer = w.get("ap")
		if ap == null:
			for a: AnimationPlayer in sk.get_parent().find_children("*", "AnimationPlayer", true, false):
				ap = a
				w["ap"] = a
				break
		row[w.name] = [_pose(w, &"head").basis.get_rotation_quaternion(), null,
			String(ap.current_animation) if ap != null else "", ap.current_animation_position / maxf(0.01, ap.current_animation_length) if ap != null and ap.current_animation != &"" else -1.0,
			_pose(w, &"head").origin]
	_hist.append(row)


func _still_and_step() -> void:
	# Frozen: for how long at a stretch her head and chest did not stir at all (a held breath is not a dead one).
	var run := {}
	var worst := {}
	var step := {}
	for k in range(1, _hist.size()):
		var a: Dictionary = _hist[k - 1]
		var b: Dictionary = _hist[k]
		for n: String in b:
			if not a.has(n):
				run[n] = 0.0
				continue
			var turn := rad_to_deg((a[n][0] as Quaternion).angle_to(b[n][0])) * ROWS
			var gone := (a[n][4] as Vector3).distance_to(b[n][4]) * ROWS
			run[n] = float(run.get(n, 0.0)) + 1.0 / ROWS if turn < 0.25 and gone < 0.002 else 0.0
			worst[n] = maxf(float(worst.get(n, 0.0)), run[n])
			var r: Dictionary = shot.who.get(n, {})
			if not r.is_empty() and b[n][2] != "":
				r.clips[b[n][2]] = int(r.clips.get(b[n][2], 0)) + 1
		var names := b.keys()
		for i in names.size():
			for j in range(i + 1, names.size()):
				var p: Array = b[names[i]]
				var q: Array = b[names[j]]
				if p[2] != "" and p[2] == q[2] and p[3] >= 0.0 and minf(absf(p[3] - q[3]), 1.0 - absf(p[3] - q[3])) < 0.04:
					var key := "%s+%s" % [names[i], names[j]]
					step[key] = int(step.get(key, 0)) + 1
	for n: String in worst:
		if (shot.who as Dictionary).has(n):
			shot.who[n].still = snappedf(worst[n], 0.05)
	for k: String in step:
		if step[k] > 10:
			shot.step[k] = snappedf(step[k] / ROWS, 0.1)


# --- in and out ------------------------------------------------------------------------------------------------------

func _came_from(w: Dictionary, mid: Vector3, yaw: float) -> void:
	if (scene.snaps_in as Dictionary).has(w.name) or String(w.name).begins_with("~"):
		return
	var was: Array = (scene.before as Dictionary).get(w.name, [])
	var best := []
	for b: Array in was:
		if best.is_empty() or mid.distance_to(b[0]) < best[0]:
			best = [snappedf(mid.distance_to(b[0]), 0.01), snappedf(absf(rad_to_deg(angle_difference(deg_to_rad(yaw), deg_to_rad(b[1])))), 1.0)]
	scene.snaps_in[w.name] = [shot.i] + (best if not best.is_empty() else [-1.0, 0.0])


func _after_it() -> void:
	var now := _all()
	for n: String in _last_seen:
		if n.begins_with("~"):
			continue
		var l: Array = _last_seen[n]
		var best := []
		for b: Array in now.get(n, []):
			if best.is_empty() or (l[0] as Vector3).distance_to(b[0]) < best[0]:
				best = [snappedf((l[0] as Vector3).distance_to(b[0]), 0.01), snappedf(absf(rad_to_deg(angle_difference(deg_to_rad(l[1]), deg_to_rad(b[1])))), 1.0)]
		scene.snaps_out[n] = [l[2]] + (best if not best.is_empty() else [-1.0, 0.0])
	var you_was: Array = (scene.before as Dictionary).get("you", [])
	var you_now: Array = now.get("you", [])
	if not you_was.is_empty() and not you_now.is_empty():
		scene["you_moved"] = [snappedf((you_was[0][0] as Vector3).distance_to(you_now[0][0]), 0.01), snappedf(absf(rad_to_deg(angle_difference(deg_to_rad(you_was[0][1]), deg_to_rad(you_now[0][1])))), 1.0)]
	# You see again through your own lens: is it looking where the film left off?
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		for g: String in ["lens_in", "lens_by"]:
			pass
		_who = _find()
		_gather(cam)
		var fwd := -cam.global_basis.z
		var h := _hit(cam.global_position, cam.global_position + fwd * 1.2)
		scene["back"] = [snappedf(cam.global_position.y, 0.01), h[1] if not h.is_empty() else ""]
