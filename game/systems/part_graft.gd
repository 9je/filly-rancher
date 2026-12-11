class_name PartGraft
extends RefCounted
## MIX-AND-MATCH PARTS (character customization, 2026-12-11). Every donor model carries its
## mane, tail and head as separate meshes skinned by BONE NAME to one shared rig (CON_Root,
## Pelvis, Head, ...) plus that donor's own hair bones. So a part from donor B fits donor A's
## body: copy B's bones that A lacks into A's skeleton (same parent, same rest), then move B's
## mesh under A's skeleton with B's skin, whose named binds resolve against A's skeleton.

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
	_copy_missing_bones(source, target)
	for old in parts_of(body, kind):
		old.get_parent().remove_child(old)
		old.free()
	for m in incoming:
		m.get_parent().remove_child(m)
		m.owner = null
		target.add_child(m)
		m.skeleton = NodePath("..")
		m.set_meta(&"grafted_from", donor_id)
	donor.free()
	return true


## Every bone of `source` that `target` lacks, added in parent-first order with its rest.
static func _copy_missing_bones(source: Skeleton3D, target: Skeleton3D) -> void:
	for b in source.get_bone_count():
		var name := source.get_bone_name(b)
		if target.find_bone(name) >= 0:
			continue
		var p := source.get_bone_parent(b)
		var nb := target.get_bone_count()
		target.add_bone(name)
		if p >= 0:
			var tp := target.find_bone(source.get_bone_name(p))
			if tp >= 0:
				target.set_bone_parent(nb, tp)
		target.set_bone_rest(nb, source.get_bone_rest(b))
		target.set_bone_pose(nb, source.get_bone_rest(b))
