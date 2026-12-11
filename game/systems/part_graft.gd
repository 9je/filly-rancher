class_name PartGraft
extends RefCounted
## MIX-AND-MATCH PARTS (character customization, 2026-12-11). Every donor model carries its
## mane, tail and head as separate meshes skinned by BONE NAME to one shared rig (CON_Root,
## Pelvis, Head, ...) plus that donor's own hair bones. So a part from donor B fits donor A's
## body: copy B's bones that A lacks into A's skeleton (same parent, same rest), then move B's
## mesh under A's skeleton with B's skin, whose named binds resolve against A's skeleton.

const PonyRigScript := preload("res://scripts/pony_rig.gd")
const CATALOG_PATH := "res://data/part_catalog.json"
static var _catalog: Dictionary = {}


## The donors offering a distinct `kind` part, in gallery order (baked by
## scenes/test/part_icons.gd into CATALOG_PATH, so the creator never loads 43 models to list them).
static func catalog(kind: StringName) -> Array[StringName]:
	if _catalog.is_empty() and FileAccess.file_exists(CATALOG_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
		if parsed is Dictionary:
			_catalog = parsed
	var out: Array[StringName] = []
	for id in _catalog.get(String(kind), []):
		out.append(StringName(str(id)))
	return out


## Part kinds, matched against the mesh node's lower-cased name.
const PREFIX := {&"mane": "manes", &"tail": "tails", &"head": "bodyparts_feral_heads"}


static func _skeleton(root: Node) -> Skeleton3D:
	var found := root.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


static func parts_of(root: Node, kind: StringName) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var prefix: String = PREFIX.get(kind, "")
	if prefix == "":
		return out
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower().begins_with(prefix):
			out.append(m)
	return out


## Swap `body`'s `kind` part for donor `donor_id`'s. Call on a freshly built body, before
## paint and rig setup. Returns false (body untouched) when the donor or its part is missing.
static func graft(body: Node3D, kind: StringName, donor_id: StringName) -> bool:
	var target := _skeleton(body)
	var path := DonorTable.model_path(donor_id)
	if target == null or not ResourceLoader.exists(path):
		return false
	var donor: Node = (load(path) as PackedScene).instantiate()
	var source := _skeleton(donor)
	var incoming := parts_of(donor, kind)
	if source == null or incoming.is_empty():
		donor.free()
		return false
	var rename := func(n: String) -> String: return _own_name(n, donor_id)
	_copy_missing_bones(source, target, rename)
	for old in parts_of(body, kind):
		old.get_parent().remove_child(old)
		old.free()
	for m in incoming:
		m.get_parent().remove_child(m)
		m.owner = null
		if m.skin != null:
			var skin: Skin = m.skin.duplicate()
			for i in skin.get_bind_count():
				var bn := String(skin.get_bind_name(i))
				if bn != "":
					skin.set_bind_name(i, StringName(rename.call(bn)))
			m.skin = skin
		target.add_child(m)
		m.skeleton = NodePath("..")
		m.set_meta(&"grafted_from", donor_id)
	donor.free()
	return true


## A HAIR BONE IS RENAMED for its donor (`jiggle_hair3@pinkiepie`): donors reuse hair-bone
## names with their own rests, so Pinkie's mane on a body with its own jiggle_hair3 bound to
## the wrong bone and came out as shards. The rig bones (Head, Neck, ...) keep their names, so
## the part still follows her. The suffix keeps PonyRig.is_hair_bone (a `contains` match) true.
static func _own_name(bone: String, donor_id: StringName) -> String:
	return bone + "@" + String(donor_id) if PonyRigScript.is_hair_bone(bone) else bone


## Every bone of `source` that `target` lacks (after `rename`), added parent-first with its rest.
static func _copy_missing_bones(source: Skeleton3D, target: Skeleton3D, rename: Callable) -> void:
	for b in source.get_bone_count():
		var name: String = rename.call(source.get_bone_name(b))
		if target.find_bone(name) >= 0:
			continue
		var p := source.get_bone_parent(b)
		var nb := target.get_bone_count()
		target.add_bone(name)
		if p >= 0:
			var tp := target.find_bone(rename.call(source.get_bone_name(p)))
			if tp >= 0:
				target.set_bone_parent(nb, tp)
		target.set_bone_rest(nb, source.get_bone_rest(b))
		target.set_bone_pose(nb, source.get_bone_rest(b))
