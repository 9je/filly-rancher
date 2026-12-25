extends Resource
## A piece of a pony made ahead by scenes/test/bake_pony_parts.gd (actors/pony/pony_parts.gd wears them).
## The surface as the drawing server keeps it (RenderingServer.mesh_get_surface, no material), detail steps and all.
@export var surface: Dictionary = {}
## The bones it hangs from, by name; empty: it is worn with the model's own Skin.
@export var bones: PackedStringArray = []
@export var poses: Array[Transform3D] = []
## What it was made from (PonyParts.sign_of each mesh): a model exported anew does not get the old piece.
@export var made_of: Dictionary = {}
## The coat only: models with the same three meshes on a rig of their own, by file name. They keep theirs.
@export var not_on: PackedStringArray = []
