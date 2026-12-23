extends Node3D
var city: Node3D
func setup(c, _r, _p) -> void:
	city = c
func tick(_a, _b) -> void:
	pass
func flag(_f) -> bool:
	return true
func pieces() -> Array[Callable]:
	return []
func may_step(_c) -> bool:
	return true
func offer(_f) -> String:
	return ""
func use() -> bool:
	return false
func tune() -> StringName:
	return &"town"
