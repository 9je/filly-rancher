extends SceneTree
## THE OWNER'S PENS WITH THE WATCH ON (playtests 2026-11-05 to 12-29: "lie sideways or face-down against the fence", "pile into one corner
## through each other", "Rarity pitched nose-down in a crowded pen in the rain"). Two Grand pens full, a small one with two; rain by day, then
## rain by night; and you go round them along the rails, stop at each corner, jump there, and stand. What is wrong the watch says.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/pens_full.gd -- [--secs=240]
const Boot := preload("res://scenes/test/ps_boot.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const CASTS: Array[Array] = [
	[&"twilight", &"fluttershy", &"rarity", &"applejack", &"rainbowdash", &"pinkiepie", &"derpyhooves", &"scootaloo"],
	[&"octavia", &"lyra", &"bonbon", &"trixie", &"sweetiebelle", &"drwhooves", &"maudpie", &"starlightglimmer"],
	[&"berrypunch", &"carrottop"]]

var secs := 240.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = float(a.substr(7))
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	ranch.call("get_story").call("set_flag", "has_scoop")
	var gs: Object = ranch.get("_game_state")
	var w: Object = ranch.get("_world")
	var pens: Array[Pen] = []
	# (A pony of these who stands about wild is hers no more: the herd would have let her go when you won her.)
	var ids: Array = CASTS[0] + CASTS[1] + CASTS[2]
	for n: Node in get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p != null and p.get_data() != null and ids.has(p.get_data().id):
			(ranch.get("spawner") as Node).call("forget", p)
			p.queue_free()
	var slots: Array = (ranch.call("_plot_slots") as Array).filter(func(s: PlotSlot) -> bool: return s.get_built() == null)
	for i in CASTS.size():
		var slot: PlotSlot = slots[i]
		slot.set_overgrown(false)
		if slot.get_built() == null:
			slot.build(load("res://data/plots/%s.tres" % ("pen_grand" if i < 2 else "pen_small")))
		var pen := slot.get_built() as Pen
		for id: StringName in CASTS[i]:
			if not pen.is_full():
				var inst := PonyInstance.create(id)
				gs.call("add_pony", inst)
				pen.add_pony(inst)
		pens.append(pen)
		print("PENS ", i, " ", pen.count(), " of ", pen.capacity, " at ", pen.global_position)
	var player: CharacterBody3D = ranch.get("player")
	var terrain: Node = ranch.get("terrain")
	var t := 0.0
	var phase := -1
	while t < secs:
		var ph := int(t / secs * 2.0)
		if ph != phase:
			phase = ph
			w.call("pin", WorldStateScript.Phase.NIGHT if ph == 1 else WorldStateScript.Phase.DAY, WorldStateScript.Weather.RAIN)
			print("PENS_PHASE ", ph, " ", t)
		# Round one pen in forty seconds: walk a side in five, stand at its corner for five.
		var pen := pens[int(t / 40.0) % pens.size()]
		var u := fmod(t, 40.0) / 10.0
		var k := int(u)
		var c := Pen.HALF_EXTENT + 1.0
		var corner := [Vector3(c, 0, c), Vector3(-c, 0, c), Vector3(-c, 0, -c), Vector3(c, 0, -c)]
		var at: Vector3 = (corner[k] as Vector3).lerp(corner[(k + 1) % 4], clampf((u - k) * 2.0, 0.0, 1.0)) + pen.global_position
		if u - k < 0.5:
			at.y = float(terrain.call("height_at", at.x, at.z)) + 0.05
			player.global_position = at
			player.velocity = Vector3.ZERO
		elif player.is_on_floor() and fmod(t, 1.2) < 0.04:
			player.velocity.y = 5.0
		await process_frame
		t += root.get_process_delta_time()
	print("PENS_DONE")
	quit(0)
