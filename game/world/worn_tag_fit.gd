extends Resource
## Where a cord lies round each pony's neck (scenes/test/worn_tag_bake.gd makes it, world/worn_tag.gd wears it).
const PATH := "res://data/worn_tag_fit.res"
## Model file's name -> which of `fits`.
@export var of := {}
@export var fits: Array = []
