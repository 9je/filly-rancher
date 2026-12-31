extends SceneTree
## THE LOG A FRIEND CAN SEND and the watch's rule for slow frames, on the real ranch: it stops a frame on purpose, changes the
## light, goes in and out of the casino and makes an error, then says what the two wrote down. Headless is enough.
##   -- --friend-log [--die] (gone from one moment to the next, as in a crash)     FRIEND .. lines, FRIEND_DONE; "BAD" is a failure
const Boot := preload("res://scenes/test/ps_boot.gd")
const Log := preload("res://systems/friend_log.gd")
const Rule := preload("res://systems/watch/rule_frame.gd")


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print("FRIEND %s%s" % ["" if ok else "BAD ", what])


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	await _wait(12.0)
	var watch := ranch.get_node("Watch")
	var rule: Rule = null
	for r: RefCounted in watch.get("rules"):
		if r is Rule:
			rule = r
	var log := root.get_node_or_null("FriendLog")
	_check(rule != null and rule.notes != null, "the rule runs")
	_check(log != null, "the log runs")
	print("FRIEND before the time: badly=%s" % log.ended_badly)
	var before: int = rule.quiet
	OS.delay_msec(140)
	await _wait(1.0)
	_check(rule.quiet > before and log.long_ones > 0, "a frame of 140 ms is written down (%d, %d)" % [rule.quiet, log.long_ones])
	(ranch.get("_world") as Object).call("set_elapsed", 899.0)
	await _wait(1.0)
	(ranch.get("_world") as Object).call("set_elapsed", 1001.0)
	await _wait(1.0)
	OS.delay_msec(140)
	await _wait(0.5)
	_check(int(rule.slow.get("at the day and night switch", 0)) > 0, "after the light changed: %s" % rule.slow)
	for f: String in ["has_scoop", "palace_open", "permit_lake"]:
		(ranch.call("get_story") as Object).call("set_flag", f)
	(ranch.get("_economy") as Object).call("grant", 3000)
	for i in 100:
		if bool(ranch.call("enter_palace")):
			break
		await _wait(0.1)
	var since := Time.get_ticks_msec()
	while (bool(ranch.get("_palace_moving")) or not bool(ranch.get("_in_palace"))) and Time.get_ticks_msec() - since < 30000:
		await process_frame
	await _wait(1.5)
	_check(rule.notes.in_casino, "in the casino, at '%s'" % rule.notes.at)
	ranch.call("exit_palace")
	await _wait(1.0)
	while bool(ranch.get("_palace_moving")):
		await process_frame
	await _wait(11.0)
	OS.delay_msec(140)
	await _wait(0.5)
	_check(int(rule.slow.get("after the casino", 0)) > 0, "after the casino: %s" % rule.slow)
	push_error("made by the probe")
	await _wait(1.5)
	if OS.get_cmdline_user_args().has("--die"):
		print("FRIEND_DONE")
		OS.kill(OS.get_process_id())
	print("FRIEND watch: ", watch.call("sum"))
	print(log.text())
	print("FRIEND_DONE")
	quit()
