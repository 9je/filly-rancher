extends RefCounted
## DOWN ON THE FLOOR, NOT THROUGH IT (owner 2026-12-24, "Fluttershy is clipping through ground").
## The clips that take a pony down (cower, sit, lie, sleep) drop her body and leave the legs to an
## IK that was never exported, and no clip keys a tail or a mane: her hooves went 8 to 22 cm under
## the floor and her tail up to a metre. Each of those clips is one held pose with a breath in it, so
## one turn a joint mends it: the legs fold until the hooves lie on the floor, and the tail (and
## a mane long enough) comes down to it and trails along it.
##
## The turns are worked out ahead against the skinned mesh by scenes/test/bake_low_clips.gd (run it
## again after changing a pony model, its low clips or the hair donors) and written into the clips
## here when a body is built, once a model: nothing runs per frame, and blends stay the mixer's.

const PATH := "res://data/low_clips.json"
const CLIPS: Array[StringName] = [&"cower", &"sit", &"lie", &"sleep"]
const BODY := "CON_Belly"

static var enabled := true
static var _baked := {}
## Clips of bodies wearing other ponies' hair, by model and hair: the model's own are shared.
static var _mixed := {}
const MIXED_KEPT := 12


static func baked() -> Dictionary:
	if _baked.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_baked = read if read is Dictionary else {"missing": true}
	return _baked


## Which legs she has. Mane Allgood's are longer than the clips the cast shares.
static func family(sk: Skeleton3D, model_path: String) -> String:
	if model_path.ends_with("/mane_allgood.glb"):
		return "tall"
	return "mane_six" if sk.find_bone("DEF_Hip") >= 0 else "cast"


## Main thread: the clips are worn by every copy of the model.
static func apply(pony: Node3D, model_path: String) -> void:
	var anim := pony.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	var found := pony.find_children("*", "Skeleton3D", true, false)
	if not enabled or anim == null or found.is_empty() or not anim.has_animation_library(&""):
		return
	var sk := found[0] as Skeleton3D
	var lib := anim.get_animation_library(&"")
	while not _mend_step(lib, sk, anim, model_path):
		pass
	while not _mix_step(pony, lib, sk, anim, model_path):
		pass
	var key := _mix_key(pony, model_path)
	if key == "":
		return
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"", _mixed[key])


## Whose hair she wears, if not her own.
static func _donors(pony: Node3D) -> Array:
	var donors := {}
	for m: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta(&"grafted_from"):
			donors[String(m.get_meta(&"grafted_from"))] = true
	var ids := donors.keys()
	ids.sort()
	return ids


static func _mix_key(pony: Node3D, model_path: String) -> String:
	var ids := _donors(pony)
	return "" if ids.is_empty() else "%s|%s" % [model_path, "|".join(ids)]


## Clips for another pony's hair, half made: key -> [her own clips' library, hers, [id, its joints] for each].
static var _mixing := {}


## One clip of them, and whether that was all. (Moon Dancer's, all at once, were 22 ms of the frame she came in.)
static func _mix_step(pony: Node3D, lib: AnimationLibrary, sk: Skeleton3D, anim: AnimationPlayer, model_path: String) -> bool:
	var key := _mix_key(pony, model_path)
	if key == "" or _mixed.has(key):
		_mixing.erase(key)
		return true
	if not _mixing.has(key) or not is_same(_mixing[key][0], lib):
		var hair := []
		for id: String in _donors(pony):
			var from := DonorTable.part_path(StringName(id))
			hair.append([from, "@" + id, _hair_bones(sk, _sk_path(anim, sk), from, "@" + id)])
		_mixing[key] = [lib, AnimationLibrary.new(), hair]
	var own: AnimationLibrary = _mixing[key][1]
	for clip in lib.get_animation_list():
		if own.has_animation(clip):
			continue
		var a: Animation = lib.get_animation(clip).duplicate()
		for h: Array in _mixing[key][2]:
			_hair_clip(a, clip, h[2], h[0], h[1])
		own.add_animation(clip, a)
		return false
	if _mixed.size() >= MIXED_KEPT:
		_mixed.clear()
	_mixed[key] = own
	_mixing.erase(key)
	return true


static func _sk_path(anim: AnimationPlayer, sk: Skeleton3D) -> String:
	# Off the tree while she is built: the way there from a clip that already finds it.
	for clip in anim.get_animation_list():
		var a := anim.get_animation(clip)
		for t in a.get_track_count():
			var p := a.track_get_path(t)
			if p.get_subname_count() == 1 and sk.find_bone(p.get_concatenated_subnames()) >= 0:
				return String(p).get_slice(":", 0)
	return String(anim.get_node(anim.root_node).get_path_to(sk))


## One clip of a model's mending, a millisecond or so, and whether that was all: the low ones first, then all of
## them for her hair. (PonyVisuals does one a frame for a body it was asked for ahead: lag 1A, 2026-12-25.) How far
## a model has come is kept with her clips.
static func step(pony: Node3D, model_path: String) -> bool:
	var anim := pony.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	var found := pony.find_children("*", "Skeleton3D", true, false)
	if not enabled or anim == null or found.is_empty() or not anim.has_animation_library(&""):
		return true
	return _mend_step(anim.get_animation_library(&""), found[0] as Skeleton3D, anim, model_path) \
		and _mix_step(pony, anim.get_animation_library(&""), found[0] as Skeleton3D, anim, model_path)


static func _mend_step(lib: AnimationLibrary, sk: Skeleton3D, anim: AnimationPlayer, model_path: String) -> bool:
	var at := int(lib.get_meta(&"low", 0))
	if at < 0:
		return true
	if at == 0 and not Array(CLIPS).any(func(c: StringName) -> bool: return lib.has_animation(c) and not lib.get_animation(c).has_meta(&"on_floor")):
		lib.set_meta(&"low", -1)
		return true
	var legs: Dictionary = baked().get("legs", {}).get(family(sk, model_path), {})
	if at < CLIPS.size():
		if lib.has_animation(CLIPS[at]) and not lib.get_animation(CLIPS[at]).has_meta(&"on_floor"):
			_lower(lib.get_animation(CLIPS[at]), CLIPS[at], legs)
		lib.set_meta(&"low", at + 1)
		return false
	var all := lib.get_animation_list()
	var i := at - CLIPS.size()
	if i < all.size():
		if legs.has("rise") and not all[i] in CLIPS:
			_lift(lib.get_animation(all[i]), _v(legs["rise"]))
		if not _bones.has(lib):
			_bones[lib] = _hair_bones(sk, _sk_path(anim, sk), model_path, "")
		_hair_clip(lib.get_animation(all[i]), all[i], _bones[lib], model_path, "")
		lib.set_meta(&"low", at + 1)
		return false
	_bones.erase(lib)
	lib.set_meta(&"low", -1)
	return true


## Half mended models' hair joints.
static var _bones := {}


static func _lower(a: Animation, clip: StringName, legs: Dictionary) -> void:
	a.set_meta(&"on_floor", true)
	if clip == &"sit":
		# As it came, for whoever builds another pose on it (world/pose_kit.gd: a chair).
		a.set_meta(&"as_made", a.duplicate())
	var turns: Dictionary = legs.get(String(clip), {})
	for t in a.get_track_count():
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		var kind := a.track_get_type(t)
		if kind == Animation.TYPE_ROTATION_3D and turns.has(bone):
			var turn := _q(turns[bone])
			for k in a.track_get_key_count(t):
				a.track_set_key_value(t, k, (turn * (a.track_get_key_value(t, k) as Quaternion)).normalized())
	_lift(a, _v(turns.get("lift", [0, 0, 0])))


static func _lift(a: Animation, up: Vector3) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and String(a.track_get_path(t)).get_slice(":", 1) == BODY:
			for k in a.track_get_key_count(t):
				a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) + up)


## bone -> [the way to it, how it rests], for every joint of hers the low clips turn.
static func _hair_bones(sk: Skeleton3D, sk_path: String, from: String, tag: String) -> Dictionary:
	var clips: Dictionary = baked().get("hair", {}).get(from, {})
	var bones := {}
	for clip: String in clips:
		for bone: String in clips[clip]:
			if bones.has(bone):
				continue
			var b := sk.find_bone(bone + tag)
			if b >= 0:
				bones[bone] = [NodePath("%s:%s" % [sk_path, bone + tag]), sk.get_bone_rest(b).basis.get_rotation_quaternion()]
	return bones


## Her tail and mane in a low clip, and back as they were in any other: a joint that only some
## clips key stays where the last of those left it.
static func _hair_clip(a: Animation, clip: StringName, bones: Dictionary, from: String, tag: String) -> void:
	var low: Dictionary = (baked().get("hair", {}).get(from, {}) as Dictionary).get(String(clip), {})
	var there := {}
	# Whatever turned one of these before (the retargeted sleep) gives way; from the last, as
	# taking one out moves those after it.
	for t in range(a.get_track_count() - 1, -1, -1):
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		if not bone.ends_with(tag):
			continue
		bone = bone.trim_suffix(tag)
		if low.has(bone):
			a.remove_track(t)
		elif bones.has(bone):
			there[bone] = true
	for bone: String in bones:
		if there.has(bone):
			continue
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, bones[bone][0])
		a.rotation_track_insert_key(t, 0.0, _q(low[bone]) if low.has(bone) else bones[bone][1])


static func _q(v: Array) -> Quaternion:
	return Quaternion(v[0], v[1], v[2], v[3]).normalized()


static func _v(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])
