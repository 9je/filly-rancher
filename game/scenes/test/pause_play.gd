extends "res://scenes/test/apple_human.gd"
## THE MENU IN THE MIDDLE OF EACH OF APPLELOOSA'S GAMES: the same act, the same clock, the same place after it.
##   -- --out=<abs> --every=0 --from=duel [--duel | --rest] (only that: rest is the hay, the herd, the train)     PAUSE .., "BAD" is a failure; HUMAN_DONE
const Keys := preload("res://scenes/test/pause_keys.gd")


## `state`: what has to be the same after as before; numbers may go on by `slack`.
func _through(what: String, state: Callable, slack := 0.12, film := false) -> void:
	var was: Array = state.call()
	var lens := root.get_viewport().get_camera_3d()
	var ok := await Keys.menu(self, 3.0, film)
	var now: Array = state.call()
	var same := ok and lens == root.get_viewport().get_camera_3d()
	for i in was.size():
		if was[i] is float:
			same = same and absf(was[i] - now[i]) <= slack
		elif was[i] is Vector3:
			same = same and (was[i] as Vector3).distance_to(now[i]) <= slack * 3.0
		else:
			same = same and was[i] == now[i]
	print("%s %s: held %s, before %s, after %s" % ["PAUSE ok " if same else "BAD", what, ok, was, now])


func _duel() -> void:
	var fun := tale.get("fun") as Node3D
	var salt := tale.get("salt") as Node3D
	var station := tale.get("days") as Node3D
	await create_timer(1.0).timeout
	if "--rest" in OS.get_cmdline_user_args():
		await _rest()
	if "--duel" in OS.get_cmdline_user_args():
		await _showdown()
	fun.call("_pitch")
	await create_timer(1.0).timeout
	await _through("hats, aiming", func() -> Array: return [fun.get("act"), (fun.get("bare") as Array).size(), fun.get("aim"), player.global_position])
	hold(&"interact", true)
	await create_timer(0.7).timeout
	await _through("hats, drawn back", func() -> Array: return [fun.get("act"), (fun.get("bare") as Array).size(), fun.get("aim"), player.global_position])
	hold(&"interact", false)
	await tap(&"move_back")
	await until(func() -> bool: return fun.get("act") == "", 5.0)

	ranch.call("_place_player", town.call("at", 0.0, 12.0, 0.1), 0.0)
	fun.call("_round_up")
	await create_timer(1.0).timeout
	await _through("tumbleweeds", func() -> Array: return [fun.get("act"), fun.call("loose"), player.global_position])
	ranch.call("_place_player", town.call("at", 0.0, -27.0, 0.1), 0.0)
	await until(func() -> bool: return fun.get("act") == "", 8.0)

	fun.call("_picture")
	await create_timer(1.0).timeout
	await _through("photo, they come", func() -> Array: return [fun.get("act"), fun.get("ready_for_it")])
	await until(func() -> bool: return bool(fun.get("ready_for_it")), 20.0)
	await create_timer(0.5).timeout
	await _through("photo", func() -> Array: return [fun.get("act"), fun.get("ready_for_it"), fun.call("done", &"photo")])
	await tap(&"move_back")
	await until(func() -> bool: return fun.get("act") == "", 8.0)

	salt.call("_contest")
	await until(func() -> bool: return bool(salt.get("standing")), 12.0)
	await create_timer(0.3).timeout
	await _through("salt bar", func() -> Array: return [salt.get("act"), salt.get("round_"), salt.get("_t"), salt.get("lean")])
	await until(func() -> bool: return salt.get("act") == "", 60.0)

	var mode: String = tale.get("mode")
	station.set("act", "lever")
	station.set("left", 99.0)
	tale.set("mode", "lever")
	station.call("_haul")
	await create_timer(0.5).timeout
	hold(&"interact", true)
	await create_timer(0.3).timeout
	hold(&"interact", false)
	await _through("lever", func() -> Array: return [station.get("act"), station.get("pull"), station.get("left"), player.global_position])
	await tap(&"move_back")
	await until(func() -> bool: return not bool(tale.get("_busy")), 5.0)
	station.set("act", "")
	tale.set("mode", mode)

	await _showdown()


## The hay on its way down, the herd at the wall, the train home.
func _rest() -> void:
	var hay := tale.get("hay") as Node3D
	var herd := tale.get("herd") as Node3D
	var bales: Array = hay.get("bales")
	print("PAUSE bales %d" % bales.size())
	hay.call("_fall", Vector3.FORWARD)
	await create_timer(0.7).timeout
	var i := bales.size() - 3
	await _through("the hay, falling", func() -> Array: return [hay.get("down"), (bales[i] as Node3D).position, (bales[-1] as Node3D).position], 0.8)
	await create_timer(6.0).timeout
	print("%s it lies there after: %.1f m up" % ["PAUSE ok " if (bales[-1] as Node3D).position.y < 1.5 else "BAD", (bales[-1] as Node3D).position.y])

	herd.call("_begin")
	var end := Engine.get_physics_frames() + 60 * 60
	while int(herd.get("state")) != 2 and Engine.get_physics_frames() < end:
		await process_frame
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
	await create_timer(1.5).timeout
	await _through("the herd", func() -> Array: return [herd.get("state"), herd.get("t"), player.global_position], 0.2)
	herd.call("leave")
	await create_timer(1.0).timeout

	var train := town.get("train") as Node3D
	town.call("_ride_home")
	await create_timer(6.0).timeout
	await _through("the train home (a film)", func() -> Array: return [town.get("_riding"), train.global_position, Cinematic.is_playing()], 1.0, true)
	await until(func() -> bool: return not bool(town.get("_riding")), 60.0)
	print("%s the ride ends: riding %s" % ["PAUSE ok " if not bool(town.get("_riding")) else "BAD", town.get("_riding")])
	print("HUMAN_DONE")
	quit()
	await create_timer(5.0).timeout


func _showdown() -> void:
	tale.call("_duel")
	await until(func() -> bool: return bool(tale.get("_can_throw")), 40.0)
	await create_timer(0.5).timeout
	var score := func() -> Array: return [tale.get("mode"), tale.get("you_won"), tale.get("he_won"), tale.get("bell_on")]
	await _through("duel, waiting", score)
	await until(func() -> bool: return bool(tale.get("bell_on")), 20.0)
	await _through("duel, the bell", score)
	await tap(&"interact")
	await create_timer(1.5).timeout
	print("%s the throw after it: %d to %d" % ["PAUSE ok " if tale.get("you_won") == 1 else "BAD", tale.get("you_won"), tale.get("he_won")])
	print("HUMAN_DONE")
	quit()
	await create_timer(5.0).timeout
