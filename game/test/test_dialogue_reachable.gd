extends GutTest
## OVERHAUL M2: every conversation can start in some game. Tumble's first talk waited for a
## flag only Fennel's set, and Fennel's for a flag only Tumble's set, so a new game met
## neither (the treat pouch, the pen tutorial and Tumble's sightings were all lost).
##
## Generous on purpose: every flag set anywhere in code counts as settable, counts and
## chapters are ignored. Only a flags_all that NOTHING reachable can ever set fails.

const DIR := "res://data/dialogue"
const CODE_DIRS := ["res://world", "res://systems", "res://ui", "res://actors"]
## Flags a scene puts in a talk's context rather than in the story (factory_run.gd _talk_context).
## old_reveal: the retired Color Day (docs/REVEAL.md). Its talks stay only for saves that are past it, and go
## when world/factory_run.gd goes.
const CONTEXT_FLAGS := ["in_factory", "old_reveal"]


func _dialogues() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".tres"):
			out.append(load(DIR.path_join(f)))
	return out


func _code_flags() -> Dictionary:
	var flags := {}
	var re := RegEx.create_from_string("set_flag\"?\\s*[(,]\\s*&?\"([a-z_0-9]+)\"")
	var stack: Array = CODE_DIRS.duplicate()
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			stack.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			for m in re.search_all(FileAccess.get_file_as_string(d.path_join(f))):
				flags[m.get_string(1)] = true
	return flags


func test_every_conversation_can_start_in_some_game() -> void:
	var dialogues := _dialogues()
	assert_gt(dialogues.size(), 40)
	var have := _code_flags()
	for f in CONTEXT_FLAGS:
		have[f] = true
	var open := {}
	var changed := true
	while changed:
		changed = false
		for d in dialogues:
			if open.has(d.id):
				continue
			var need: Array = d.when.get("flags_all", [])
			var ok := true
			for f in need:
				if not have.has(str(f)):
					ok = false
			if not ok:
				continue
			open[d.id] = true
			changed = true
			for n: Dictionary in d.nodes:
				if n.has("flag"):
					have[str(n["flag"])] = true
	var never: Array = []
	for d in dialogues:
		if not open.has(d.id):
			never.append("%s (needs %s)" % [d.id, d.when.get("flags_all", [])])
	assert_eq(never, [], "conversations no game can reach")
