extends RefCounted
## WHERE THE COPIES IN A MULTIMESH STAND. With no picture (--headless) the engine keeps no places for them, so a
## checker that asks what is in front of a lens saw no trees at all: there, whoever plants them leaves the list here.
## With a picture nothing is kept twice.

static var none := DisplayServer.get_name() == "headless"
const KEY := &"placed"


static func keep(mm: MultiMesh, xfs: Array) -> void:
	if none:
		mm.set_meta(KEY, xfs)


static func at(mm: MultiMesh, i: int) -> Transform3D:
	if none:
		var l: Array = mm.get_meta(KEY, [])
		return l[i] if i < l.size() else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -900, 0))
	return mm.get_instance_transform(i)


static func put(mm: MultiMesh, i: int, xf: Transform3D) -> void:
	if none:
		var l: Array = mm.get_meta(KEY, [])
		if i < l.size():
			l[i] = xf
	mm.set_instance_transform(i, xf)
