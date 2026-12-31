extends "res://scenes/test/cloud_human.gd"
## THE MENU IN THE MIDDLE OF CLOUDSDALE'S CHAIN OF THUNDER, and in the middle of one of the shift's own waits.
##   -- --out=<abs> --every=0 --from=storm     PAUSE .., "BAD" is a failure; CLOUD_DONE
const Keys := preload("res://scenes/test/pause_keys.gd")


func _storm() -> void:
	place(Vector3(22, 9, 8), 0.0)
	await create_timer(1.5).timeout
	var them: Array = work.get("_storm")
	work.call("_chain", them[0])
	await create_timer(0.05).timeout
	var was: Array = [work.get("_striking"), work.get("_goal"), player.global_position]
	var ok := await Keys.menu(self)
	var now: Array = [work.get("_striking"), work.get("_goal"), player.global_position]
	print("%s thunder: held %s, before %s, after %s" % ["PAUSE ok " if ok and was[0] and now[0] and was[1] == now[1] and (was[2] as Vector3).distance_to(now[2]) < 0.6 else "BAD", ok, was, now])
	var over := [false]
	var wait := func() -> void:
		await tale.call("secs", 1.0)
		over[0] = true
	wait.call()
	ok = await Keys.menu(self)
	print("%s a wait of the shift: held %s, over under the menu %s" % ["PAUSE ok " if ok and not over[0] else "BAD", ok, over[0]])
	await create_timer(1.2).timeout
	print("%s and it goes on after: %s" % ["PAUSE ok " if over[0] else "BAD", over[0]])
	var ball := tale.get("ball") as Node3D
	ball.call("_begin", false)
	var end := Engine.get_physics_frames() + 60 * 40
	while int(ball.get("state")) != 2 and Engine.get_physics_frames() < end:
		await process_frame
	await create_timer(1.0).timeout
	var a: Array = [ball.get("state"), ball.get("left"), ball.get("at")]
	ok = await Keys.menu(self)
	var b: Array = [ball.get("state"), ball.get("left"), ball.get("at")]
	print("%s the ball: held %s, before %s, after %s" % ["PAUSE ok " if ok and a[0] == 2 and b[0] == 2 and absf(a[1] - b[1]) < 0.3 and (a[2] as Vector3).distance_to(b[2]) < 1.5 else "BAD", ok, a, b])
	print("CLOUD_DONE")
	quit()
	await create_timer(5.0).timeout
