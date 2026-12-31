extends RefCounted
## ONE THING THAT MUST NEVER BE SO (systems/watch/watch.gd runs them; the owner's list: docs/REPEATS.md). A rule only looks. It
## changes nothing, calls nothing that does, and guards every read: it runs beside the game in every state there is.

## Set by watch.gd before anything is asked: the ranch, the player, and the watch itself.
var watch: Node
var ranch: Node3D
var player: CharacterBody3D


## What its lines are called: "overlap", "tumble_e"...
func called() -> String:
	return "rule"


## Seconds between two looks. 0: every frame.
func every() -> float:
	return 0.0


## `dt`: the seconds since its last look. Say watch.bad(self, what, where, more) for each thing that is wrong NOW, as long as it is.
func look(_dt: float) -> void:
	pass
