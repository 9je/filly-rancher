class_name PonyVisuals
extends RefCounted
## The ONE canonical way any game code turns a PonyData record
## (game/systems/pony_data.gd) into a live, ready-to-use pony instance. A thin
## adapter over PonyRig (game/scripts/pony_rig.gd) -- it resolves `data.model_path`
## to a filename PonyRig can load, and delegates the actual instantiate-and-attach-
## hair work to PonyRig.spawn()/attach_hair_simulation() rather than reimplementing
## any part of it. See docs/notes-hair-sim.md for why the mane/tail spring
## simulation has to be built in code at spawn time (the .glb it would otherwise
## live inside is gitignored and regenerated per machine).
##
## Static-only helper, like PonyRig -- never instantiated. Preload by path, not by
## the global `class_name`: the global class cache lives in the gitignored
## game/.godot/ and a fresh clone hasn't built it yet (same convention documented
## at the top of pony_rig.gd and followed by test_pony_registry.gd).
##
## WHERE THIS SITS IN THE PIPELINE. PonyRegistry.load_all() deliberately keeps a
## malformed entry (bad/missing model_path) in its returned dictionary and only
## push_errors -- reviewed and endorsed in Task 3A so that one broken model_path
## can't take a pony's otherwise-good stats/zones/foods data down with it. That
## means the dictionary PonyRegistry hands back is NOT guaranteed spawnable.
## build() is the agreed choke point that actually enforces spawnability: it is the
## last place in the pipeline that still has both the PonyData and the freedom to
## refuse, so a bad model_path is caught here, loudly, before a half-built node
## could ever reach the scene tree.
##
## ANIMATIONPLAYER NODE PATH. build() returns the same root PonyRig.spawn() would
## return for that model, and on all three shipped characters the imported .glb's
## AnimationPlayer sits one level down as a DIRECT CHILD OF THE RETURNED ROOT,
## named exactly "AnimationPlayer":
##
##   twilight.glb    : Node3D "twilight"    -> TS_Rig, AnimationPlayer
##   rainbowdash.glb  : Node3D "rainbowdash" -> RD_Rig, AnimationPlayer
##   fluttershy.glb   : Node3D "fluttershy"  -> FS_Rig, AnimationPlayer
##
## (verified by dumping each imported scene's node tree; see
## game/scenes/test/registry_gallery.gd, the scene that asserts this holds).
## The character rig (TS_Rig/RD_Rig/FS_Rig) is a SIBLING of the AnimationPlayer,
## not an ancestor, and its own name differs per character -- so
## `build(data).get_node(ANIMATION_PLAYER_PATH)`, i.e. NodePath("AnimationPlayer"),
## is the stable, documented way to reach it. Later tasks that play idle/walk
## should use this path rather than a tree-wide find_child() scan.
##
## VOICE BANK. build() never touches `data.voice_bank` at all -- a character with
## no voice bank (every current pony but Twilight) spawns exactly the same way as
## one that has one; there is nothing here that could block on it.

const ReaderScript := preload("res://systems/reader.gd")
const HoofPlanterScript := preload("res://actors/pony/hoof_planter.gd")
const PonyFaceScript := preload("res://actors/pony/pony_face.gd")
const PonyWingsScript := preload("res://actors/pony/pony_wings.gd")
const RumpBounceScript := preload("res://actors/pony/rump_bounce.gd")
const PonyRigScript := preload("res://scripts/pony_rig.gd")
const PartGraftScript := preload("res://systems/part_graft.gd")
const GaitClips := preload("res://systems/gait_clips.gd")
const LowClipsScript := preload("res://systems/low_clips.gd")
const PonyParts := preload("res://actors/pony/pony_parts.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")

## Documented, stable path to the AnimationPlayer on any instance build() returns.
## See the class doc comment above for the per-character verification.
const ANIMATION_PLAYER_PATH := ^"AnimationPlayer"


## Build a ready-to-use instance of `data`: resolve and load its model, attach the
## mane/tail spring simulation via PonyRig, and hand back a Node3D whose AnimationPlayer is
## reachable at ANIMATION_PLAYER_PATH.
##
## `model_path_override` REPLACES data.model_path AND NOTHING ELSE. It exists because a
## stock pony's mane is a property of the INDIVIDUAL, not of the hidden record three
## thousand of them share (game/systems/stock_palette.gd MANE_STYLES); everything else about
## her, her personality, her stats, her name, still comes off the PonyData. Empty means "use
## the record's own model", which is what all 43 named characters pass and what every
## shipped call site did before this argument existed.
##
## Fails loudly via push_error and returns null -- never a half-built node -- for:
##   - a null `data`
##   - an empty resolved model path
##   - a model path that does not resolve to an existing resource
##   - a model path that resolves but does not load as a PackedScene
##   - a model that loads but has no AnimationPlayer at ANIMATION_PLAYER_PATH
##     (later tasks depend on that path to play idle/walk; a model without one
##     is not something anything downstream can use)
##
## A body ordered ahead (order()) is handed over as it is, already put together.
## `on_stage`: her paint may be on already (ordered_painted()).
static func build(data: PonyData, model_path_override: String = "", parts: Dictionary = {}, on_stage := false) -> Node3D:
	var job: Dictionary = _collect(_order_key(data, model_path_override)) \
		if parts.values().all(func(k: Variant) -> bool: return k == &"") and data != null and not _orders.is_empty() else {}
	var pony: Node3D = job.get("body")
	if pony != null and job.has("plain") and (not on_stage or not job.get("painted", false)):
		for was: Array in job["plain"]:
			(was[0] as MeshInstance3D).set_surface_override_material(was[1], was[2])
		pony.remove_meta(ToonStyler.MARK_BODY)
	if pony == null:
		pony = _put_together(data, model_path_override, parts)
	if pony != null:
		var c := BootClock.now()
		Retarget.dress(pony, _model_of(data, model_path_override))
		c = BootClock.lap("pony retarget", c)
		GaitClips.apply(pony, _model_of(data, model_path_override))
		c = BootClock.lap("pony gaits", c)
		LowClipsScript.apply(pony, _model_of(data, model_path_override))
		c = BootClock.lap("pony low clips", c)
		_own_clothes(pony, data.id)
		if job.has("look") and job.get("body") != null:
			# (Taken early: what is left of it, now.)
			while not (job["look"] as Array).is_empty():
				_look_on(job)
		elif not data.look.is_empty() and model_path_override.is_empty():
			_own_look(pony, data)
		BootClock.lap("pony clothes", c)
		UnseenScript.mind(pony)
		_known(pony, StringName(data.get_meta(AS, data.id)))
	return pony


## EVERY PONY BODY THERE IS, whoever stands it anywhere (systems/watch/pony_bodies.gd looks at them all), and whose it is.
const DRAWN := &"drawn_pony"
const WHOSE := &"whose_body"


static func _known(body: Node3D, whose: StringName) -> void:
	body.add_to_group(DRAWN)
	body.set_meta(WHOSE, whose)


## BODIES PUT TOGETHER AHEAD, ON WORKERS (lag 1A, 2026-12-22). One body is 8 to 30 ms of
## instancing, hair springs and clip work, and a change of day stands five to seven of them, each
## a dropped frame. None of it needs the scene tree, so whoever knows a pony is coming orders her
## body here, waits until ordered_ready(), and the build() that follows takes it.
##
## FOUR STEPS, looked at once a frame: her files are read (the loader's threads), her body is put together (one
## worker task), her model's clips are set right, and the distance chains it will ask for are read one by one.
## - The task never reads a file: a read on a worker needs the main thread's help to finish, and a
##   main thread that waited for the task would wait for ever (test_body_ordered_ahead.gd).
## - It only LOOKS at what is shared. A model's clips are worn by every copy of it, townsfolk in
##   the scene too, so it works out the clip changes and build() makes them.
## Taken before it is ready, an order is finished on the spot, or dropped if she is not begun.
const UnseenScript := preload("res://systems/unseen.gd")
const WEARS := "res://assets/models/games/%s.glb"
static var _orders := {}
static var _polling := false


static func _model_of(data: PonyData, model_path_override: String) -> String:
	return model_path_override if not model_path_override.is_empty() else data.model_path


static func _order_key(data: PonyData, model_path_override: String) -> String:
	# (AS: a guest in a townspony's body, world/gala_folk.gd. Two of them may wait in the same one.)
	return "%s|%s%s" % [data.id, _model_of(data, model_path_override), data.get_meta(AS, "")]


const AS := &"stands_for"


static func order(data: PonyData, model_path_override: String = "") -> void:
	if data != null:
		_order(_order_key(data, model_path_override), _model_of(data, model_path_override), data)


## Is her ordered body finished? True as well if none was ordered: nothing to wait for.
static func ordered_ready(data: PonyData, model_path_override: String = "") -> bool:
	var job: Variant = _orders.get(_order_key(data, model_path_override))
	return job == null or job["step"] == &"done"


## order(), and says when she is ready. (With no picture, at once, as plain_at_hand().)
static func at_hand(data: PonyData, model_path_override: String = "") -> bool:
	if ReaderScript.no_picture or data == null:
		return true
	order(data, model_path_override)
	return ordered_ready(data, model_path_override)


## A TOWNSPONY'S BODY (npc.gd): her model and its hair springs, nothing else. order_plain() has it
## put together ahead; plain() hands it over, or makes it.
static func order_plain(model_path: String) -> void:
	_order("plain|" + model_path, model_path, null)


## Has it put together, and says when it is. (With no picture there is no stop to save anybody from: at once.)
static func plain_at_hand(model_path: String) -> bool:
	if ReaderScript.no_picture:
		return true
	order_plain(model_path)
	var job: Variant = _orders.get("plain|" + model_path)
	return job == null or job["step"] == &"done"


static func plain(model_path: String) -> Node3D:
	var body: Node3D = _collect("plain|" + model_path).get("body")
	if body == null:
		body = _plain(model_path)
	GaitClips.apply(body, model_path)
	LowClipsScript.apply(body, model_path)
	_known(body, &"")
	return body


static func _plain(model_path: String) -> Node3D:
	var body: Node3D = (load(model_path) as PackedScene).instantiate()
	PonyParts.wear(body, model_path, true)
	PonyRigScript.attach_hair_simulation(body)
	# The donors come with both pairs of wings out: one of them is for flying (build() does the same). Pip wore both, day in, day out.
	PonyWingsScript.set_spread(body, false)
	return body


## AN ORDERED BODY PAINTED TOO, for whoever stands her on a stage (StageActor.at_hand; lag 1A, 2026-12-31: ToonStyler.style()
## was 10 to 33 ms of the frame a guest came in, the first time for each): a bit a call, true when there is no more to do. A
## pony of the ranch paints herself her own way (pony.gd), so if it is she who takes this body, it comes off again.
const PAINT_USEC := 1500


static func ordered_painted(data: PonyData, model_path_override: String = "") -> bool:
	var job: Variant = _orders.get(_order_key(data, model_path_override))
	if job == null or job["body"] == null or job.get("painted", false):
		return true
	if not job.has("paints"):
		job["paints"] = {}
		job["plain"] = []
		for mi: MeshInstance3D in (job["body"] as Node).find_children("*", "MeshInstance3D", true, false):
			for i in mi.get_surface_override_material_count():
				job["plain"].append([mi, i, mi.get_surface_override_material(i)])
	job["painted"] = ToonStyler.style(job["body"], &"pony", job["paints"], -1.0, Time.get_ticks_usec() + PAINT_USEC) >= 0
	return job["painted"]


## `data` null: a plain body.
static func _order(key: String, model_path: String, data: PonyData) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or _orders.has(key) or model_path.is_empty() or not ResourceLoader.exists(model_path):
		return
	var job := {"step": &"files", "path": model_path, "data": data, "body": null, "held": [], "asked": []}
	var files: Array[String] = [model_path]
	if data != null and ResourceLoader.exists(Retarget.baked_path(model_path)):
		files.append(Retarget.baked_path(model_path))
	# SOMEPONY IN ANOTHER'S BODY (Moon Dancer; made on the spot she was 41 to 65 ms of one frame, 2026-12-27): whose mane and
	# tail she has is read first too, and what she wears; the worker puts them on her, and she is painted and dressed
	# afterwards, a thing a frame (&"look").
	if data != null and not data.look.is_empty() and model_path == data.model_path:
		job["look"] = [&""] + data.wears
		var parts: Dictionary = PonyLook.from_stock(data.look).parts
		for kind in parts:
			var from := DonorTable.part_path(parts[kind]) if parts[kind] != &"" else ""
			if from != "" and not from in files and ResourceLoader.exists(from):
				files.append(from)
		for id in data.wears:
			if ResourceLoader.exists(WEARS % id) and not WEARS % id in files:
				files.append(WEARS % id)
	for f in files:
		if ReaderScript.ask(f) == OK:
			job["asked"].append(f)
	_orders[key] = job
	if not _polling:
		tree.process_frame.connect(_poll)
		_polling = true


static func _poll() -> void:
	var busy := false
	for job: Dictionary in _orders.values():
		if job["step"] != &"done":
			_advance(job)
			busy = busy or job["step"] != &"done"
	if not busy:
		_stop_polling()


static func _stop_polling() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if _polling and tree != null and tree.process_frame.is_connected(_poll):
		tree.process_frame.disconnect(_poll)
	_polling = false


static func _advance(job: Dictionary) -> void:
	match job["step"]:
		&"files":
			for f: String in job["asked"]:
				if ReaderScript.status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					return
			if not ReaderScript.has_room():
				return
			_receive(job)
			job["step"] = &"body"
			# (What it makes goes in a note of its own: a job may be given up while the worker is at it.)
			job["out"] = {}
			job["task"] = WorkerThreadPool.add_task(_make.bind(job["path"], job["data"], job["out"]), false, "Pony body")
			ReaderScript.task(job["task"])
		&"body":
			if WorkerThreadPool.is_task_completed(job["task"]):
				_finish_body(job)
		&"clips":
			# Her clips, worn by every copy of her model, so here and not on a worker: one of them a frame, the
			# first time she is built. (All at once they were 8 to 16 ms of the frame a newcomer stood up in.)
			var body: Node3D = job["body"]
			if job["data"] != null and not job.has("dressed"):
				job["dressed"] = true
				Retarget.dress(body, job["path"])
			elif GaitClips.step(body, job["path"]) and LowClipsScript.step(body, job["path"]):
				job["step"] = &"look" if job.has("look") else &"chains"
		&"look":
			if (job["look"] as Array).is_empty():
				job["step"] = &"chains"
			else:
				_look_on(job)
		&"chains":
			var asked: Array = job["asked"]
			if not asked.is_empty():
				if ReaderScript.status(asked[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					return
				_receive(job)
			var left: Array = job["chains"]
			if left.is_empty():
				# Hers till PonyLod.apply() has asked for them.
				(job["body"] as Node).set_meta(PonyLodScript.HELD, job["held"])
				job["step"] = &"done"
				return
			var next: String = left.pop_back()
			if ReaderScript.ask(next) == OK:
				asked.append(next)


## The next thing of how she looks: her paint (&""), then what she wears.
static func _look_on(job: Dictionary) -> void:
	var next: StringName = (job["look"] as Array).pop_front()
	if next == &"":
		PonyPaint.apply(job["body"], PonyLook.from_stock((job["data"] as PonyData).look))
	else:
		(load("res://world/gala_folk.gd") as Script).call("put_on", job["body"], next)


static func _receive(job: Dictionary) -> void:
	for f: String in job["asked"]:
		job["held"].append(ReaderScript.take(f))
	job["asked"].clear()


## WORKER THREAD.
static func _make(path: String, data: PonyData, out: Dictionary) -> void:
	if data == null:
		out["body"] = _plain(path)
		return
	var body := _put_together(data, path, {})
	if body != null and Retarget.is_baked(path):
		Retarget.warm(body, path)
	out["body"] = body


## NEVER A WAIT WITHOUT AN END (2026-12-24: a test froze here once, main thread and workers all waiting for each
## other). A worker that wants something of the drawing server gets it only when the main thread hands it over, and a
## plain wait hands over nothing. So it looks, and serves, and after PATIENCE leaves that body to itself: build()
## makes another on the spot.
const PATIENCE := 1500
static var _left: Array[Dictionary] = []


static func _finish_body(job: Dictionary) -> void:
	var till := Time.get_ticks_msec() + PATIENCE
	while not WorkerThreadPool.is_task_completed(job["task"]):
		if Time.get_ticks_msec() > till:
			print("PONY BODY left on its worker, made again: ", job["path"])
			# (Her files stay held till it is through with them.)
			_left.append({"task": job["task"], "out": job["out"], "held": job["held"].duplicate()})
			job["step"] = &"done"
			job["chains"] = []
			return
		RenderingServer.force_sync()
		OS.delay_usec(200)
	_clear_left()
	ReaderScript.done(job["task"])
	WorkerThreadPool.wait_for_task_completion(job["task"])
	job.merge(job["out"], true)
	job["chains"] = PonyLodScript.chains_for(job["body"]) if job["body"] != null else []
	job["step"] = &"clips" if job["body"] != null else &"done"


## Bodies left behind that came out after all: nobody wants them now.
static func _clear_left() -> void:
	for i in range(_left.size() - 1, -1, -1):
		var l := _left[i]
		if not WorkerThreadPool.is_task_completed(l["task"]):
			continue
		ReaderScript.done(l["task"])
		WorkerThreadPool.wait_for_task_completion(l["task"])
		_left.remove_at(i)
		var body: Node3D = (l["out"] as Dictionary).get("body")
		if body != null:
			body.free()


## The job under `key`, off the list, its body made or not ({} if there is no such order).
static func _collect(key: String) -> Dictionary:
	if not _orders.has(key):
		return {}
	var job: Dictionary = _orders[key]
	_orders.erase(key)
	if job["step"] == &"body":
		_finish_body(job)
	_receive(job)
	return job


## She is not coming after all.
static func cancel_order(data: PonyData, model_path_override: String = "") -> void:
	if data != null:
		_throw_away(_order_key(data, model_path_override))


static func _throw_away(key: String) -> void:
	var body: Node3D = _collect(key).get("body")
	if body != null:
		body.free()


## On the way out: every order finished and thrown away (GameState, beside PonyLod.drain()).
static func drain() -> void:
	for key: String in _orders.keys():
		_throw_away(key)
	_stop_polling()


## build() without her clips and her own clothes, off the scene tree: may run on a worker.
static func _put_together(data: PonyData, model_path_override: String, parts: Dictionary) -> Node3D:
	if data == null:
		push_error("PonyVisuals.build: data is null")
		return null

	var model_path: String = model_path_override if not model_path_override.is_empty() \
		else data.model_path
	if model_path.is_empty():
		push_error("PonyVisuals.build: pony '%s' has an empty model_path" % data.id)
		return null

	if not ResourceLoader.exists(model_path):
		push_error("PonyVisuals.build: pony '%s' model_path '%s' does not resolve to an existing resource" % [
			data.id, model_path
		])
		return null

	var c := BootClock.now()
	var scene: Resource = load(model_path)
	BootClock.big("pony model " + model_path, c)
	c = BootClock.lap("pony load", c)
	if scene == null or not (scene is PackedScene):
		push_error("PonyVisuals.build: pony '%s' model_path '%s' did not load as a PackedScene" % [
			data.id, model_path
		])
		return null

	var pony: Node3D = (scene as PackedScene).instantiate()
	if pony == null:
		push_error("PonyVisuals.build: pony '%s' model_path '%s' failed to instantiate" % [
			data.id, model_path
		])
		return null

	# Attach the mane/tail spring bones via PonyRig -- never duplicated here. This
	# must happen before the caller adds `pony` to the scene tree (PonyRig's own
	# contract; see attach_hair_simulation()'s doc comment), which build() already
	# satisfies since it never adds the instance anywhere itself.
	# Mix and match (systems/part_graft.gd): before the hair simulation, so it finds the
	# grafted hair's bones.
	# (Ordered ahead, her own model comes in by name.)
	if parts.is_empty() and not data.look.is_empty() and model_path == data.model_path:
		parts = PonyLook.from_stock(data.look).parts
	for kind in parts:
		if parts[kind] != &"":
			PartGraftScript.graft(pony, kind, parts[kind])
	PonyParts.wear(pony, model_path, parts.is_empty())
	c = BootClock.lap("pony instantiate", c)
	PonyRigScript.attach_hair_simulation(pony)
	c = BootClock.lap("pony hair", c)
	# Hooves on the ground under them, not on the flat floor the clips were authored on.
	for sk: Skeleton3D in pony.find_children("*", "Skeleton3D", true, false):
		var planter := HoofPlanterScript.new()
		planter.name = "HoofPlanter"
		sk.add_child(planter)
		# Every pony blinks, flicks an ear and shows her mood (FS3.1; only townsfolk did).
		var face := PonyFaceScript.new()
		face.name = "Face"
		sk.add_child(face)
		break
	c = BootClock.lap("pony planter+face", c)
	_fold_wings(pony)
	# Pegasi carry a spread pair for flight too (PonyWings); on the ground it stays hidden.
	PonyWingsScript.set_spread(pony, false)
	# (The Mane Six's rig ships three clips; build() carries the PonySFM cast's across, FS4.1.)
	c = BootClock.lap("pony wings", c)
	# The owner's slapstick bounce (actors/pony/rump_bounce.gd).
	var bounce := RumpBounceScript.new()
	bounce.name = "RumpBounce"
	pony.add_child(bounce)
	bounce.bind(pony)

	var anim := pony.get_node_or_null(ANIMATION_PLAYER_PATH)
	if anim == null or not (anim is AnimationPlayer):
		push_error("PonyVisuals.build: pony '%s' (%s) has no AnimationPlayer at documented path %s" % [
			data.id, model_path, ANIMATION_PLAYER_PATH
		])
		pony.free()
		return null

	if data.id in FILLIES and model_path == data.model_path:
		_small(pony, bounce)
	c = BootClock.lap("pony bounce", c)
	_hide_teeth(pony)
	return pony


## THE CRUSADERS ARE FILLIES (owner, "wrong sizes"): their models come as tall as any mare's. Scaled on
## the skeleton, under the body's root: scenes squash and reset the root's own scale.
const FILLIES: Array[StringName] = [&"applebloom", &"scootaloo", &"sweetiebelle"]


static func _small(pony: Node3D, bounce: Node) -> void:
	var by: float = PonyPaint.FOAL_SCALE
	for c in pony.get_children():
		if c is Node3D and not (c as Node3D).find_children("*", "MeshInstance3D", true, false).is_empty():
			(c as Node3D).scale *= by
	bounce.call("scale_to", by)
	# (And a filly's head on them: 2026-12-26, "their faces look dumb".)
	(load("res://actors/pony/filly_build.gd") as Script).call("fit", pony, true)


## TRIXIE'S HAT AND CAPE (2026-12-22): never seen without them. The cape is part of her model
## (tools/pony_cape.py), and her body is a donor too, so on anypony else it goes.
## Octavia and the Doctor have their bow ties. [piece in Accessories.KIT, its color or white].
const OWN_CLOTHES := {
	&"trixie": [&"wizard_hat", Color.WHITE],
	&"octavia": [&"collar_bow", Color(0.96, 0.55, 0.72)],
	&"drwhooves": [&"collar_bow", Color(0.3, 0.55, 0.42)],
}


## A donor's body painted as her, and what she has on (PonyData.look, wears).
static func _own_look(pony: Node3D, data: PonyData) -> void:
	PonyPaint.apply(pony, PonyLook.from_stock(data.look))
	var folk := load("res://world/gala_folk.gd") as Script
	for id in data.wears:
		folk.call("put_on", pony, id)


static func _own_clothes(pony: Node3D, id: StringName) -> void:
	if OWN_CLOTHES.has(id):
		const Props := preload("res://world/game_props.gd")
		var own: Array = OWN_CLOTHES[id]
		var piece: Node3D = preload("res://systems/accessories.gd").wear_kit(pony, own[0])
		if piece != null:
			Props.dress(piece)
			if own[1] != Color.WHITE:
				Props.tint(piece, own[1])
	if id == &"trixie":
		return
	for mi: MeshInstance3D in pony.find_children("Cape*", "MeshInstance3D", true, false):
		mi.get_parent().remove_child(mi)
		mi.free()


## NO TEETH ON A RESTING SMILE (Fable round 7: "the mouth is a toothy grimace"): the donors'
## teeth showed as a white sliver along the closed mouth line, which the show never draws.
## A talking mouth still opens to its dark inside and tongue.
static func _hide_teeth(pony: Node3D) -> void:
	for mi: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).to_lower().contains("teeth"):
			mi.visible = false


## THE MANE SIX'S FOLDED WINGS, AS THE SHOW FOLDS THEM. As exported they reached back over the
## whole flank, so Rainbow Dash, Fluttershy and Twilight wore their marks hidden but for
## slivers around the wing (owner 2026-11-05: "Make sure this cutie mark bug doesn't happen
## anywhere"). Each is drawn smaller about its root, the front top edge where it meets her
## shoulder, so it rests on her barrel and the mark shows whole behind it.
const FOLDED_WING_SCALE := 0.75


static func _fold_wings(pony: Node3D) -> void:
	for mi: MeshInstance3D in pony.find_children("Base_Wings_Folded*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var box := mi.mesh.get_aabb()
		var root := Vector3(0.0, box.end.y, box.end.z)
		var k := FOLDED_WING_SCALE
		mi.transform = Transform3D(Basis().scaled(Vector3.ONE * k), root - root * k)
