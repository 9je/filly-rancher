extends Node3D
## WHO CAN COME HOME WITH YOU (owner 2026-12-24: "it's not clear which ponies you catch and can't in the other
## areas"). A small heart over every pony you can win, wild or in a story, and never over anypony who only lives
## there. hunt.gd feeds it the ones it would let you win; a story's own pony joins the group GROUP.
## The hearts are few, small far off, and gone within arm's reach (ui/world_marker.gd), where her ring takes over.

const WorldMarkerScript := preload("res://ui/world_marker.gd")
const GROUP := &"can_win"
const REACH := 38.0
const MOST := 8
const EVERY := 0.2
const SIZE := 0.75
const FLAG := "told_hearts"

var _marks: Array[MeshInstance3D] = []
var _on: Array[Node3D] = []
var _t := 0.0
static var _mat: ShaderMaterial


## `who`: every pony you may win now. Call it each frame; it only sorts them now and then.
func follow(player: Node3D, who: Callable, delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = EVERY
		_pick(player, who.call() as Array)
	for i in _marks.size():
		var n: Node3D = null
		if i < _on.size() and is_instance_valid(_on[i]):
			n = _on[i]
		_marks[i].visible = n != null and n.is_visible_in_tree()
		if _marks[i].visible:
			# A little bigger far away, so it is still a heart at thirty metres.
			var k := clampf(player.global_position.distance_to(n.global_position) / 11.0, 1.0, 3.0)
			_marks[i].scale = Vector3.ONE * k
			_marks[i].global_position = _foot(n) + Vector3(0, 2.4 * absf(n.global_basis.get_scale().y) + 0.3 * k + 0.05 * sin(Time.get_ticks_msec() * 0.003 + i), 0)


## Where she is drawn: one in a fountain's top bowl stands well over her own spot.
static func _foot(n: Node3D) -> Vector3:
	var v := n.get_node_or_null(^"Visuals") as Node3D
	return v.global_position if v != null else n.global_position


func hide_all() -> void:
	_t = 0.0
	for m in _marks:
		if not is_instance_valid(m):
			continue
		m.visible = false


func shown() -> Array[Node3D]:
	return _on


func _pick(player: Node3D, who: Array) -> void:
	var near: Array[Node3D] = []
	for p: Variant in who:
		if is_instance_valid(p) and p is Node3D and (p as Node3D).is_visible_in_tree() and not near.has(p) \
				and player.global_position.distance_to((p as Node3D).global_position) < REACH:
			near.append(p)
	var at := player.global_position
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return at.distance_squared_to(a.global_position) < at.distance_squared_to(b.global_position))
	_on = near.slice(0, MOST)
	while _marks.size() < _on.size():
		_marks.append(_make())


func _make() -> MeshInstance3D:
	if _mat == null:
		_mat = WorldMarkerScript.material(IconSet.texture("win_heart", 128, false))
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(SIZE, SIZE)
	q.mesh = quad
	q.material_override = _mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.top_level = true
	# (Seen by your own lens and in no picture: char_games/minuette.gd HIDDEN.)
	q.layers = 1 << 19
	add_child(q)
	return q
