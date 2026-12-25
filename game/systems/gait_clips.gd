extends RefCounted
## THE STEPS SHE GOES BY (2026-12-24, owner: "make sure the walking and running animation stays show style accurate they
## were moving kinda funny"). The clips her model came with took 27 cm steps at any speed, so at her run her legs went
## round nearly five times a second, and a walk was a stiff little trot. These are drawn anew (scenes/test/bake_gaits.gd,
## saved in data/gaits/): a four beat walk that nods, a trot with some air in it, a long one for getting about, a gallop
## and a sprint that gather and stretch, and a halt. They go in under the names every scene already plays, and beside
## them `amble`, `fast_trot`, `sprint` and `halt`. Put into a model's clips once, when the first of her is built: nothing here runs
## per frame.
const DIR := "res://data/gaits/"
const NAMES: Array[StringName] = [&"amble", &"walk", &"trot", &"fast_trot", &"gallop", &"sprint", &"halt"]
## Which legs, and who moves like nopony else: the same steps drawn higher, lower, longer (bake_gaits.gd _flavor).
const SETS := {
	"cast": {"model": "pokeypierce"},
	"mane_six": {"model": "twilight"},
	"tall": {"model": "mane_allgood", "move": {"fold": 0.7, "reach": 0.8}},
	# She bounces.
	"pinkiepie": {"model": "pinkiepie", "move": {"bob": 1.75, "lift": 1.25, "nod": 1.35, "roll": 1.5, "pitch": 1.1, "low": 0.02}},
	# Small soft steps, her head down.
	"fluttershy": {"model": "fluttershy", "move": {"bob": 0.7, "lift": 0.72, "fold": 0.85, "nod": 0.75, "reach": 0.7, "pitch": 0.75, "head": 5.0}},
	# Low, long and forward.
	"rainbowdash": {"model": "rainbowdash", "move": {"bob": 0.9, "lift": 0.95, "reach": 1.25, "pitch": 1.2, "nod": 0.8, "head": 2.0, "low": 0.015}},
	# A show pony's: high, neat, her nose up.
	"rarity": {"model": "rarity", "move": {"lift": 1.25, "fold": 1.12, "bob": 0.85, "reach": 0.85, "nod": 0.8, "head": -3.0}},
}

static var enabled := true
static var _sets := {}


static func sets() -> Array:
	return SETS.keys()


static func set_for(model_path: String) -> String:
	var who := model_path.get_file().get_basename()
	if SETS.has(who):
		return who
	return {"mane_allgood": "tall", "twilight": "mane_six", "applejack": "mane_six"}.get(who, "cast")


static func file_for(model_path: String) -> String:
	return DIR + set_for(model_path) + ".res"


## Main thread: a model's clips are worn by every copy of her. Before LowClips, which goes over all of them.
static func apply(pony: Node3D, model_path: String) -> void:
	while not step(pony, model_path):
		pass


## One clip of it, a millisecond or so, and whether that was all (PonyVisuals does a clip a frame for a body it was
## asked for ahead: lag 1A, 2026-12-25). How far a model has come is kept with her clips.
static func step(pony: Node3D, model_path: String) -> bool:
	var anim := pony.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if not enabled or anim == null or not anim.has_animation(&"idle"):
		return true
	var lib := anim.get_animation_library(&"")
	if lib == null:
		return true
	var done := int(lib.get_meta(&"gaits", 0))
	if done >= NAMES.size():
		return true
	var file := file_for(model_path)
	if not _sets.has(file):
		_sets[file] = load(file)
	var drawn: AnimationLibrary = _sets[file]
	if drawn == null:
		return true
	lib.set_meta(&"gaits", done + 1)
	var clip := NAMES[done]
	var idle := lib.get_animation(&"idle")
	var where := String(idle.track_get_path(0)).get_slice(":", 0) + ":"
	var a: Animation = drawn.get_animation(clip).duplicate()
	var keyed := {}
	for t in a.get_track_count():
		var path := NodePath(where + String(a.track_get_path(t)).get_slice(":", 1))
		a.track_set_path(t, path)
		keyed["%s%d" % [path, a.track_get_type(t)]] = true
	# What every other clip of hers holds, these hold as she stands: a joint only some clips key stays where the last
	# of those left it.
	for t in idle.get_track_count():
		var kind := idle.track_get_type(t)
		if idle.track_get_key_count(t) == 0 or keyed.has("%s%d" % [idle.track_get_path(t), kind]):
			continue
		var hold := a.add_track(kind)
		a.track_set_path(hold, idle.track_get_path(t))
		a.track_insert_key(hold, 0.0, idle.track_get_key_value(t, 0))
	if lib.has_animation(clip):
		lib.remove_animation(clip)
	lib.add_animation(clip, a)
	return done + 1 >= NAMES.size()
