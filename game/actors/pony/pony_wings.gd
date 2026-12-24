class_name PonyWings
extends RefCounted
## A PEGASUS'S TWO PAIRS OF WINGS (cinema proof, 2026-12-15): the ReVAmped donors ship folded
## ("_closed") and spread ("_spread") wing meshes as bodygroups; tools/sfm_rig.py keeps both
## (export_blend --spread-wings). Folded is the default everywhere; flight shows the spread pair.


## True when this body has a spread pair to show.
static func can_spread(body: Node) -> bool:
	return not _wings(body, "spread").is_empty()


## Show the spread wings (and hide the folded ones), or the other way round.
static func set_spread(body: Node, spread: bool) -> void:
	var open := _wings(body, "spread")
	if open.is_empty():
		return
	for mi in open:
		mi.visible = spread
	for mi in _wings(body, "closed"):
		mi.visible = not spread


## Is either pair showing?
static func any_shown(body: Node) -> bool:
	return (_wings(body, "spread") + _wings(body, "closed")).any(func(mi: MeshInstance3D) -> bool: return mi.visible)


static func _wings(body: Node, kind: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if body == null:
		return out
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name).to_lower()
		if not n.contains("wing"):
			continue
		# The tier-a packs (Rainbow Dash's) name them Base_Wings_Folded and Base_Wings (the
		# spread pair, kept by export_blend --unhide).
		var folded := n.contains("closed") or n.contains("folded")
		var spread := n.contains("spread") or (n.begins_with("base_wings") and not folded)
		if (kind == "spread" and spread) or (kind == "closed" and folded):
			out.append(mi)
	return out
