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
	_mend(lib, sk, anim, model_path)
	var donors := {}
	for m: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta(&"grafted_from"):
			donors[String(m.get_meta(&"grafted_from"))] = true
	if donors.is_empty():
		return
	var ids := donors.keys()
	ids.sort()
	var key := "%s|%s" % [model_path, "|".join(ids)]
	if not _mixed.has(key):
		if _mixed.size() >= MIXED_KEPT:
			_mixed.clear()
		var own := AnimationLibrary.new()
		for clip in lib.get_animation_list():
			own.add_animation(clip, lib.get_animation(clip).duplicate())
		for id: String in ids:
			_hair(own, sk, _sk_path(anim, sk), DonorTable.part_path(StringName(id)), "@" + id)
		_mixed[key] = own
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"", _mixed[key])


static func _sk_path(anim: AnimationPlayer, sk: Skeleton3D) -> String:
	# Off the tree while she is built: the way there from a clip that already finds it.
	for clip in anim.get_animation_list():
		var a := anim.get_animation(clip)
		for t in a.get_track_count():
			var p := a.track_get_path(t)
			if p.get_subname_count() == 1 and sk.find_bone(p.get_concatenated_subnames()) >= 0:
				return String(p).get_slice(":", 0)
	return String(anim.get_node(anim.root_node).get_path_to(sk))


static func _mend(lib: AnimationLibrary, sk: Skeleton3D, anim: AnimationPlayer, model_path: String) -> void:
	var legs: Dictionary = baked().get("legs", {}).get(family(sk, model_path), {})
	var todo := false
	for clip in CLIPS:
		if not lib.has_animation(clip) or lib.get_animation(clip).has_meta(&"on_floor"):
			continue
		var a := lib.get_animation(clip)
		a.set_meta(&"on_floor", true)
		if clip == &"sit":
			# As it came, for whoever builds another pose on it (world/pose_kit.gd: a chair).
			a.set_meta(&"as_made", a.duplicate())
		todo = true
		var turns: Dictionary = legs.get(String(clip), {})
		for t in a.get_track_count():
			var bone := String(a.track_get_path(t)).get_slice(":", 1)
			var kind := a.track_get_type(t)
			if kind == Animation.TYPE_ROTATION_3D and turns.has(bone):
				var turn := _q(turns[bone])
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (turn * (a.track_get_key_value(t, k) as Quaternion)).normalized())
		_lift(a, _v(turns.get("lift", [0, 0, 0])))
	if not todo:
		return
	if legs.has("rise"):
		var up := _v(legs["rise"])
		for clip in lib.get_animation_list():
			if not clip in CLIPS:
				_lift(lib.get_animation(clip), up)
	_hair(lib, sk, _sk_path(anim, sk), model_path)


static func _lift(a: Animation, up: Vector3) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and String(a.track_get_path(t)).get_slice(":", 1) == BODY:
			for k in a.track_get_key_count(t):
				a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) + up)


## Her tail and mane in the low clips, and back as they were in every other: a joint that only some
## clips key stays where the last of those left it.
static func _hair(lib: AnimationLibrary, sk: Skeleton3D, sk_path: String, from: String, tag := "") -> void:
	var clips: Dictionary = baked().get("hair", {}).get(from, {})
	var bones := {}
	for clip: String in clips:
		for bone: String in clips[clip]:
			var b := sk.find_bone(bone + tag)
			if b >= 0 and not bones.has(bone):
				bones[bone] = [NodePath("%s:%s" % [sk_path, bone + tag]), sk.get_bone_rest(b).basis.get_rotation_quaternion()]
	for clip in lib.get_animation_list():
		var a := lib.get_animation(clip)
		var low: Dictionary = clips.get(String(clip), {})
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
