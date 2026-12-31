extends SkeletonModifier3D
## HEAD UP. The clip she sits in bows her head, and with Twilight's fringe that is a helmet with a nose. This lifts it (never lowers it much)
## until her face is at the height `at` wants, after her clip and her own face have had their say. Also where her face is, as drawn:
## the skeleton gives the clip's pose back as soon as it is drawn, so nopony outside can read it.
const Mask := preload("res://world/mud_mask.gd")
const MOST := 0.95

## What she looks at, INF for nothing.
var at := Vector3.INF
## x to her left, y up, z out of her face; the middle between her eyes. As last drawn.
var face_now := Transform3D.IDENTITY
var seen := false
var _eyes: Array = []
var _head := -1
var _tilt := 0.0
var _turn := 0.0
var _last := 0


static func on(p: Node3D) -> Node:
	var found: Array = Mask.seek(p)
	if found.is_empty():
		return null
	var m: SkeletonModifier3D = (load("res://world/chin_up.gd") as GDScript).new()
	m.set("_eyes", found[1])
	m.set("_head", found[2])
	m.set("_tilt", found[3])
	(found[0] as Skeleton3D).add_child(m)
	return m


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _head < 0:
		return
	var now := Time.get_ticks_usec()
	var delta := clampf((now - _last) / 1000000.0, 0.0, 0.1) if _last > 0 else 0.016
	_last = now
	var f := Mask.frame(sk, _eyes, _head, _tilt)
	var want := 0.0
	if at != Vector3.INF:
		var to := at - f.origin
		var up := atan2(to.y, Vector2(to.x, to.z).length())
		var is_up := atan2(f.basis.z.y, Vector2(f.basis.z.x, f.basis.z.z).length())
		want = clampf(up - is_up, -0.25, MOST)
	_turn = lerpf(_turn, want, 1.0 - exp(-9.0 * delta)) if seen else want
	if absf(_turn) > 0.002:
		# (About the line from eye to eye, through the poll.)
		var axis := (sk.global_basis.inverse() * f.basis.x).normalized()
		var pose := sk.get_bone_global_pose(_head)
		sk.set_bone_global_pose(_head, Transform3D(Basis(axis, -_turn) * pose.basis, pose.origin))
		f = Mask.frame(sk, _eyes, _head, _tilt)
	face_now = f
	seen = true
