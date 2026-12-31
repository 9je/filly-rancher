extends GutTest
## EVERY MOVE THE CODE ASKS YOUR PONY FOR IS ONE SHE HAS, whichever body she wears: a clip on it, or a pose (encounters/smash_pose.gd).
## "buck" was on none of them, and eleven kicks in the game were nothing at all to look at (2026-12-31).

const VisualsScript := preload("res://actors/pony/pony_visuals.gd")
const Pose := preload("res://encounters/smash_pose.gd")


## These play the clip themselves, so a pose is nothing to them. Theirs to mend: play_once (their owners are told, 2026-12-31).
const OWED: Array[String] = ["cloud_ball.gd"]


## name -> [where it is asked for, through what].
static func asked() -> Dictionary:
	var out := {}
	var call := RegEx.create_from_string("(play_once|_?your_clip|play\\.clip)(?:\", |\\()([^\\n]*)")
	var clip := RegEx.create_from_string("&\"(\\w+)\"")
	var dirs: Array[String] = ["res://char_games", "res://world", "res://encounters", "res://actors", "res://systems", "res://ui"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			var n := 0
			for line in FileAccess.get_file_as_string(d.path_join(f)).split("\n"):
				n += 1
				if line.strip_edges().begins_with("#") or line.begins_with("func "):
					continue
				for m in call.search_all(line):
					for c in clip.search_all(m.get_string(2)):
						if not out.has(c.get_string(1)):
							out[c.get_string(1)] = []
						out[c.get_string(1)].append(["%s:%d" % [f, n], m.get_string(1)])
	return out


func test_she_can_do_all_she_is_asked_for() -> void:
	var names := asked()
	assert_gt(names.size(), 12, "the names are found")
	var data := PonyRegistry.new()
	data.load_all("res://data/ponies")
	var you := data.by_id(&"stock_shy")
	var table := DonorTable.load_table()
	var bodies := {}
	for race: StringName in [&"earth", &"pegasus", &"unicorn"]:
		for id in table.for_race(race):
			bodies[DonorTable.whole(id, table.for_race(race))] = true
	assert_gt(bodies.size(), 20)
	var has := {}
	for id: StringName in bodies:
		var body := VisualsScript.build(you, DonorTable.model_path(id))
		var an := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for c: String in names:
			if an.has_animation(c):
				has[c] = int(has.get(c, 0)) + 1
		body.free()
	for c: String in names:
		if int(has.get(c, 0)) == bodies.size():
			continue
		for where: Array in names[c]:
			if where[1] == "play_once" and Pose.has_pose(StringName(c)):
				continue
			if String(where[0]).get_slice(":", 0) in OWED:
				gut.p("OWED: %s at %s goes through %s: nothing moves" % [c, where[0], where[1]])
				continue
			fail_test("%s: on %d of %d bodies, asked for at %s" % [c, int(has.get(c, 0)), bodies.size(), where[0]])


class You extends CharacterBody3D:
	var visuals := Node3D.new()
	var carried := Vector3.INF
	var anim: AnimationPlayer
	func get_animation_player() -> AnimationPlayer: return anim
	func face(yaw: float) -> void: visuals.rotation.y = yaw
	func play_once(c: StringName) -> bool: return Pose.once(self, c)


func _you(donor: StringName) -> You:
	var data := PonyRegistry.new()
	data.load_all("res://data/ponies")
	var y := You.new()
	y.add_child(y.visuals)
	y.visuals.add_child(VisualsScript.build(data.by_id(&"stock_shy"), DonorTable.model_path(donor)))
	add_child_autofree(y)
	y.anim = y.find_child("AnimationPlayer", true, false)
	y.anim.play(&"idle")
	return y


func _hoof(y: You) -> Vector3:
	var sk := y.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return y.to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftFoot")).origin)


## One of each kind: the hooves go out behind her, at HIT and not before, and are hers again after.
func test_the_kick_is_seen_and_given_back() -> void:
	for donor: StringName in [&"applejack", &"pokeypierce", &"soarin"]:
		if DonorTable.load_table().find(donor).is_empty():
			donor = DonorTable.load_table().ids()[0]
		var y := _you(donor)
		await wait_physics_frames(3)
		Pose.kick_at(y, y.global_position + Vector3(1.2, 0, 0), 1.2)
		var pose := Pose.attach(y)
		var sk := pose.get_parent() as Skeleton3D
		var seen := {"early": 0.0, "hit": 0.0}
		sk.skeleton_updated.connect(func() -> void:
			var far := _hoof(y).x
			if pose._what != &"" and pose._t < Pose.HIT - 0.06:
				seen.early = maxf(seen.early, far)
			elif pose._what != &"":
				seen.hit = maxf(seen.hit, far))
		await wait_seconds(0.4)
		assert_gt(float(seen.hit), 0.6, "%s: her hooves are not on it" % donor)
		assert_gt(float(seen.hit), float(seen.early) + 0.2, "%s: there before the blow" % donor)
		await wait_seconds(0.4)
		assert_false(pose.active, "%s: given back" % donor)


func test_it_is_given_back_at_once_when_she_is_carried_or_told_something_else() -> void:
	var y := _you(DonorTable.load_table().ids()[0])
	for how in ["carried", "clip", "stop", "paused"]:
		y.carried = Vector3.INF
		y.anim.play(&"idle")
		assert_true(y.play_once(&"buck"))
		var pose := Pose.attach(y)
		await wait_seconds(0.1)
		assert_true(pose.active, how)
		match how:
			"carried": y.carried = Vector3.ONE
			"clip": y.anim.play(&"sit")
			"stop": Pose.stop(y)
			"paused": get_tree().paused = true
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().paused = false
		assert_false(pose.active, how)
		assert_eq(pose.kick + pose.coil, 0.0, how)
	assert_false(y.play_once(&"nosuchthing"))


func test_a_kick_right_after_a_run_is_still_a_kick() -> void:
	var y := _you(DonorTable.load_table().ids()[0])
	y.anim.play(&"gallop")
	assert_true(y.play_once(&"buck"))
	y.anim.play(&"halt")
	await wait_seconds(0.12)
	assert_true(Pose.attach(y).active, "given up for her own pulling up")
