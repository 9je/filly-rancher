extends SceneTree
## FIVE HUNDRED PONIES NOBODY MADE, AND EVERYPONY WITH A NAME, each put through rule_body.gd (docs/WORK_RULES.md 2, #8). The random
## ones come out of the generator as the spawner and the pens do it: every race, foals, the rare coats, marks, and a part of them with
## the creator's own mix (somepony else's mane, tail, a size and a build). Each stands, walks, runs, jumps, sleeps, sits, grazes and
## lies, on the level, after everything that lies over the clip.
##   godot --headless --path game -s res://scenes/test/body_check.gd -- [--n=500] [--from=1]
##   BODY {json} one thing wrong with one model in one clip    BODY_SUM {json}   BODY_DONE
const Rule := preload("res://systems/watch/rule_body.gd")
const Bodies := preload("res://systems/watch/pony_bodies.gd")
const CLIPS: Array[StringName] = [&"idle", &"walk", &"trot", &"gallop", &"sprint", &"jump", &"sleep", &"lie", &"sit", &"graze", &"cower", &"rear"]
const LOOKS := 5
## So many stand side by side.
const AT_ONCE := 12

var _bad := {}
var _seen := 0
var _done := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 500
	var from := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--from="):
			from = int(a.substr(7))
	var t0 := Time.get_ticks_msec()
	var all: Array = []
	for f in DirAccess.get_files_at("res://data/ponies"):
		if f.trim_suffix(".remap").ends_with(".tres"):
			all.append(["named", f.trim_suffix(".remap").trim_suffix(".tres"), {}])
	for id in ["kerfuffle", "pinkamena"]:
		all.append(["named", "../hidden/" + id, {}])
	var table := DonorTable.load_table()
	for i in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = from + i
		var opts := {"foal": i % 4 == 3, "marked": i % 2 == 0, "race": PonyGenerator.RACES[i % 3]}
		if i % 10 == 9:
			opts["variant"] = PonyGenerator.VARIANTS[i % 3]
		var look := PonyGenerator.generate(from * 7919 + i, opts)
		if i % 5 == 4:
			look.parts[&"mane"] = table.donors[rng.randi() % table.donors.size()].id if rng.randf() < 0.6 else DonorTable.HAIR_ONLY[rng.randi() % 5]
			look.parts[&"tail"] = table.donors[rng.randi() % table.donors.size()].id if rng.randf() < 0.6 else DonorTable.HAIR_ONLY[rng.randi() % 5]
			look.size = rng.randf_range(PonyLook.SIZE_RANGE.x, PonyLook.SIZE_RANGE.y)
			look.build = rng.randf_range(PonyLook.BUILD_RANGE.x, PonyLook.BUILD_RANGE.y)
			look.accessory = rng.randi_range(-1, preload("res://systems/accessories.gd").LIST.size() - 1)
		all.append(["random %d" % (from + i), "", look.to_dict()])
	for i in range(0, all.size(), AT_ONCE):
		await _these(all.slice(i, i + AT_ONCE))
	print("BODY_SUM ", JSON.stringify({"ponies": _done, "looks": _seen, "faults": _bad.size(), "s": (Time.get_ticks_msec() - t0) / 1000}))
	print("BODY_DONE")
	quit(0)


func _these(some: Array) -> void:
	var up: Array = []
	for k in some.size():
		var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
		p.position = Vector3(k * 6.0, 0, 0)
		var look: Dictionary = some[k][2]
		if look.is_empty():
			p.setup(load("res://data/ponies/%s.tres" % some[k][1]))
		else:
			p.set_stock(look)
			p.setup(load(stock_record()))
		root.add_child(p)
		p.set_physics_process(false)
		var bodies := p.find_children("*", "Skeleton3D", true, false)
		if bodies.is_empty() or p.visuals.get_child_count() == 0:
			_fault(some[k][0], "", "no body at all", {}, look)
			p.queue_free()
			continue
		var o := Bodies.one(p.visuals.get_child(0))
		if o == null:
			_fault(some[k][0], "", "no bones", {}, look)
			p.queue_free()
			continue
		up.append([p, o, some[k]])
		_done += 1
	await process_frame
	for clip in CLIPS:
		for u: Array in up:
			var anim: AnimationPlayer = (u[1] as Bodies.One).anim
			if not anim.has_animation(clip):
				_fault(u[2][0], clip, "no such clip", {}, u[2][2])
				continue
			anim.play(clip, 0.0)
		for k in LOOKS:
			for u: Array in up:
				var o: Bodies.One = u[1]
				if o.clip() == clip or o.anim.has_animation(clip):
					o.anim.play(clip, 0.0)
					o.anim.seek(o.anim.get_animation(clip).length * (k + 0.5) / LOOKS, true)
				var c := _look.bind(o, u[2], clip)
				if k == 0:
					# (Her mane and her hooves come from the last clip: a frame to settle.)
					continue
				o.sk.skeleton_updated.connect(c, CONNECT_ONE_SHOT)
			await process_frame
			await process_frame
	for u: Array in up:
		(u[0] as Node).free()


func _look(o: Bodies.One, who: Array, clip: StringName) -> void:
	_seen += 1
	Bodies.name_of(o)
	for f: Array in Rule.faults(o):
		_fault(who[0] if who[0] != "named" else who[1], clip, f[0], f[1], who[2])


func _fault(who: String, clip: StringName, what: String, more: Dictionary, look: Dictionary) -> void:
	var k := "%s|%s|%s" % [who, clip, what]
	if _bad.has(k):
		return
	_bad[k] = true
	print("BODY ", JSON.stringify({"who": who, "clip": clip, "what": what, "more": more, "donor": look.get("donor", ""), "race": look.get("race", ""),
		"parts": look.get("parts", {})}))


## The record a drifter goes by (world/spawner.gd).
static func stock_record() -> String:
	return "res://data/hidden/stock_curious.tres"
