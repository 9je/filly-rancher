extends Node
## Probe helper (phase_lag.gd): calls `hit` with its own name when its turn comes, first or last
## of all scripts, in the frame's process pass and in every physics tick.
var tag := ""
var hit: Callable


func _process(_d: float) -> void:
	hit.call(tag + "proc")


func _physics_process(_d: float) -> void:
	hit.call(tag + "phys")
