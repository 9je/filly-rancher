extends SceneTree
## A UNICORN YOU AT YOUR OWN MAGIC, IN THE VALLEY, BY DAY AND BY NIGHT: a pony caught in the light of your horn, a win's
## flare; then Trixie's and Rarity's first scenes.   scratchpad/look.sh <tag> magic_ranch MAGICR_DONE 0.5 [--only=you|films]
const HornGlow := preload("res://systems/horn_glow.gd")
var ranch: Node
var player: CharacterBody3D
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	player = ranch.get("player")
	(ranch.get("hunt") as Node).set_physics_process(false)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	# Open meadow, and no rain.
	var at := Vector3(20, 0, -94)
	at.y = float((ranch.get("hunt").get("encounters") as Node).get("world").call("height_at", at.x, at.z)) + 0.2
	player.global_position = at
	await _wait(1.0)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	if only != "films":
		for style in [0, 2]:
			var l := PlayerLook.new()
			l.mane_style = style
			if style > 0:
				l.set_custom(&"coat", Color("5a5f8c"))
				l.set_custom(&"mane", Color("f0f0ff"))
				l.set_custom(&"eyes", Color("e8a030"))
			player.call("apply_look", l)
			await _wait(0.5)
			print("MAGICR horn=%s color=%s" % [HornGlow.horn_of(player), HornGlow.color_of(player)])
			await _you()
	if only != "you":
		for f in ["trixie_hi", "rarity_hi"]:
			var you := player.global_position
			print("MAGICR film ", f)
			await (load("res://encounters/scenes/%s.gd" % f) as Script).call("run", ranch, player, you + Vector3(0, 0, -4), Vector3(0, 0, 1))
			await _wait(0.5)
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.substr(9)
	await (load("res://scenes/test/magic_look.gd") as Script).call("shoot", self, "twilight,rarity,trixie,starlightglimmer,sweetiebelle,lyra,minuette,moondancer,vinylscratch,nightlight,shiningarmor,sunsetshimmer", dir, 900)
	print("MAGICR_DONE")
	quit()


func _you() -> void:
	var beam: Node = player.call("get_magic_beam")
	for night in [false, true]:
		ranch.get("_world").call("set_elapsed", 950.0 if night else 200.0)
		await _wait(1.0)
		var her: Node3D = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/%s.tres" % ["caramel", "cheerilee", "carrottop", "berrypunch"][_n % 4]), {}, player.global_position + Vector3(4, 0.2, 0), 6.0)
		if her == null:
			for p: Node3D in ranch.get("spawner").call("get_spawned"):
				her = p
		_n += 1
		await ranch.call("_stand_player_near", her, 5.0)
		await ranch.call("_aim_rig_at", her.global_position + Vector3(0, 0.65, 0))
		beam.set("follow_mode", false)
		beam.call("grab")
		beam.set("_beaming", true)
		beam.call("_begin_hold", her)
		var eye := Camera3D.new()
		root.add_child(eye)
		eye.fov = 45.0
		eye.make_current()
		for i in 110:
			if not is_instance_valid(her):
				print("MAGICR caught at %d" % i)
				break
			# (She wriggles out inside a second: caught again.)
			if not bool(beam.call("is_holding")):
				beam.set("_beaming", true)
				beam.call("_begin_hold", her)
			var a := HornGlow.tip_of(player)
			var way := ((her.global_position - a) * Vector3(1, 0, 1)).normalized()
			var mid := (a + her.global_position + Vector3(0, 0.9, 0)) * 0.5
			eye.look_at_from_position(mid + way.cross(Vector3.UP) * 5.2 - way * 1.2 + Vector3(0, 0.5, 0), mid)
			await physics_frame
		var tip := HornGlow.tip_of(player)
		var v := player.get_node(^"Visuals") as Node3D
		var f := -v.global_basis.z
		var s := v.global_basis.x
		var g := HornGlow.of(player)
		print("MAGICR lit=%s color=%s" % [g.on, beam.get("beam_color")])
		beam.call("release")
		eye.look_at_from_position(tip + s * 1.3 + f * 2.4, tip - Vector3(0, 0.2, 0))
		HornGlow.cast(player, 1.4)
		HornGlow.flare(player)
		await _wait(2.0)
		eye.queue_free()
		(ranch.get("_rig") as Object).call("get_camera").make_current()
