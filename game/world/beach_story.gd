extends Node3D
var beach: Node3D
func setup(b: Node3D, _r: Node3D, _p: CharacterBody3D) -> void:
	beach = b
func may_build() -> bool:
	return true
func pieces() -> Array[Callable]:
	return []
func arrived(_on: bool) -> void:
	pass
func offer(_p: Vector3) -> String:
	return ""
func use() -> bool:
	return false
func tick(_a: int, _b: int) -> void:
	pass
func tune() -> StringName:
	return &"hush"
