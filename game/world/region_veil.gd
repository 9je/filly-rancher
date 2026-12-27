extends MeshInstance3D
## THE EDGE OF AN AREA NOT BOUGHT YET (owner, 2026-12-24: "places we can get into early before buying").
## The rail rings came out on 2026-12-22 ("so many fences") and left the areas wide open. This is a shield
## of magic, seen only when you are close to it, that turns the player round. Nothing else feels it:
## ponies, cameras and stories go through. Not for story areas (the Everfree): the gray prints lead in there
## before it opens (world/gray_pony.gd).

const ShaderFile := preload("res://shaders/region_veil.gdshader")
## Inside the region's own radius: the Orchard's edge clips the Market lawn and Derpy's sign.
const INSET := 1.0
const HEIGHT := 4.5
const SIDES := 72
const SEEN := 9.0
## Deeper in than this, she did not walk in (a save made in there, a game that ended there): out by the gate.
const DEEP := 2.5

var fence: RegionFence
var _mat: ShaderMaterial


func setup(f: RegionFence, ground: Callable) -> void:
	fence = f
	name = "Veil_" + String(f.region().id)
	var c := f.region().centre
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in SIDES + 1:
		var a := TAU * i / SIDES
		var p := Vector3(c.x + cos(a) * radius(), 0, c.y + sin(a) * radius())
		p.y = float(ground.call(p.x, p.z)) - 0.3
		for up: float in [0.0, 1.0]:
			st.set_uv(Vector2(a * radius(), up))
			st.add_vertex(p + Vector3(0, up * HEIGHT, 0))
	mesh = st.commit()
	_mat = ShaderMaterial.new()
	_mat.shader = ShaderFile
	_mat.set_shader_parameter(&"reach", SEEN)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func radius() -> float:
	return fence.region().radius - INSET


## Is `p` behind it? (She stops with her hooves a hair inside its line.)
func around(p: Vector3) -> bool:
	return Vector2(p.x - fence.region().centre.x, p.z - fence.region().centre.y).length() < radius() - 0.4


## Every physics tick. True when it has just turned her round. `free`: a scene or a game has her.
func hold(player: CharacterBody3D, free: bool) -> bool:
	if fence.is_open():
		visible = false
		return false
	var c := fence.region().centre
	var off := Vector2(player.global_position.x - c.x, player.global_position.z - c.y)
	var gap := off.length() - radius()
	visible = absf(gap) < SEEN
	if visible:
		_mat.set_shader_parameter(&"you", player.global_position + Vector3(0, 1.0, 0))
	if gap >= 0.0 or free:
		return false
	if gap < -DEEP:
		player.global_position = fence.gate_point(3.0) + Vector3(0, 0.3, 0)
		player.velocity = Vector3.ZERO
		return true
	var out := off.normalized()
	player.global_position += Vector3(out.x, 0, out.y) * -gap
	var into := player.velocity.x * out.x + player.velocity.z * out.y
	if into < 0.0:
		player.velocity -= Vector3(out.x, 0, out.y) * into
	return true
