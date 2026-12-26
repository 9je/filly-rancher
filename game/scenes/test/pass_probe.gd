extends SceneTree
## CAN YOU WALK PAST THEM (playtest 2026-12-26: "first pony standing in way still")? W held, straight at each of them from
## 6 m off, dead on and a hoof's width either side: how long till you are 3 m past where she stood. Townsfolk at
## their own spots, and wild ponies waiting for you with their games.
##   PASS <who> off <m>: <s> s, slowed for <s> s, she moved <m>        PASS_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch := await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	var rig: Node3D = ranch.get("_rig")
	var h := func(p: Vector3) -> Vector3: return Vector3(p.x, float(ranch.get("terrain").call("height_at", p.x, p.z)) + 0.1, p.z)
	var field := Vector3(-79, 0, 13)
	var whos: Array = []
	for id: StringName in [&"marigold", &"fennel", &"bramble", &"pip", &"tumble"]:
		var n: Node3D = ranch.get("people").call("npc", id)
		if n != null:
			whos.append(n)
	for p: Node3D in ranch.get("spawner").call("get_spawned"):
		if p.call("get_data") != null and whos.size() < 8:
			p.set(&"trust_engaged", true)
			p.set(&"scene_hold", true)
			p.remove_meta(&"canon_id")
			p.visible = true
			p.process_mode = Node.PROCESS_MODE_INHERIT
			(ranch.get("spawner")).call("forget", p)
			whos.append(p)
	for w: Node3D in whos:
		for off: float in [0.0, 0.35, -0.6]:
			var at: Vector3 = h.call(field)
			w.global_position = at
			if w is Npc:
				(w as Npc).set_mode_stand(at)
			player.global_position = h.call(field + Vector3(6, 0, off))
			player.velocity = Vector3.ZERO
			rig.call("reset_look", PI * 0.5)
			for i in 20:
				await physics_frame
			w.global_position = at
			RI.press(&"move_forward")
			var t := 0.0
			var slow := 0.0
			while t < 6.0 and player.global_position.x > field.x - 3.0:
				await physics_frame
				t += 1.0 / 60.0
				if t > 0.5 and Vector2(player.velocity.x, player.velocity.z).length() < 2.5:
					slow += 1.0 / 60.0
			RI.release(&"move_forward")
			print("PASS %s off %.2f: %.1f s%s, slowed for %.1f s, she moved %.1f m" % [w.name if w is Npc else "wild " + str(w.call("get_data").id), off, t, "" if t < 6.0 else " NOT PAST", slow, Vector2(w.global_position.x - at.x, w.global_position.z - at.z).length()])
		w.global_position = h.call(Vector3(70, 0, 70))
		if w is Npc:
			(w as Npc).set_mode_stand(w.global_position)
	print("PASS_DONE")
	quit()
