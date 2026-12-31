extends Node3D
## A PONY BODY THAT IS PART OF THE SET TAKES ROOM: the house at Trixie's cabinet, folk on a bench. They have no collider and no mind of
## their own (at best a small one, shorter than a pony), and everypony walked through them (2026-12-31). One line where she is set down, `TakesRoom.on(seat)`, and whoever keeps out
## of other ponies (systems/body_space.gd) keeps out of her; she herself is never moved. It goes when she does, and while she is hidden
## she takes none.

const BodySpaceScript := preload("res://systems/body_space.gd")


static func on(who: Node3D) -> void:
	if who.has_node(^"TakesRoom"):
		return
	var r: Node3D = (load("res://actors/pony/takes_room.gd") as GDScript).new()
	r.name = "TakesRoom"
	who.add_child(r)


func _enter_tree() -> void:
	BodySpaceScript.join(self)


func _exit_tree() -> void:
	BodySpaceScript.leave(self)


func body_footprint() -> Dictionary:
	var fp := BodySpaceScript.default_footprint(self, 0.0)
	if not fp.is_empty():
		var way := global_basis.z * Vector3(1, 0, 1)
		fp.heading = way.normalized() if way.length_squared() > 1e-6 else Vector3.FORWARD
	return fp
