extends RefCounted
## A LEAF OF OCTAVIA'S SCORE, for a music stand's desk (world/recital.gd): "Octavia's Overture", in four
## leaves. The pages that blow about are the wind-bent score_page; those went through the desk (owner
## 2026-12-24). These lie flat on it, their feet on the ledge.

const SIZE := Vector2(0.25, 0.352)
## The stand's desk (tools/blender_props/build_game_props.py music_stand): its middle, how far it leans
## back, the front of its trim, and the top of its ledge.
const DESK := Vector3(0, 1.15, 0)
const DESK_LEAN := deg_to_rad(-20.0)
const FACE := 0.0155
const LEDGE := -0.174
## One leaf over the next: the first, with the title, on top.
const APART := 0.004


static func make(i: int) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = SIZE
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/models/games/overture_%d.png" % (i + 1))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	return n


## Where leaf `i` of four goes, in the stand's own frame.
static func on_desk(i: int) -> Transform3D:
	var desk := Transform3D(Basis(Vector3.RIGHT, DESK_LEAN), DESK)
	return desk * Transform3D(Basis.IDENTITY, Vector3(-0.135 + 0.09 * i, LEDGE + SIZE.y * 0.5, FACE + 0.002 + APART * (3 - i)))
