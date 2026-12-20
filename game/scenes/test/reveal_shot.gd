extends SceneTree
## The bought-region reveal (playtest 2026-12-20 M7): stills every 0.5 s. --out=DIR
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/home/admin/Documents/filly-rancher/playtest/2026-12-20/reveal"
	var ranch: Node = await Boot.boot(self)
	await Boot.frames(self, 60)
	var fences: Array = ranch.call("get_region_fences")
	var fence: Node = null
	for f in fences:
		if f.region() != null and not f.is_open():
			fence = f
			break
	print("REVEAL region=%s interactive=%s" % [fence.region().id, ranch.get("_interactive")])
	var player: Node3D = ranch.get("player")
	player.global_position = ranch.call("_ground_point", fence.gate_position() + (fence.gate_position() - Vector3(fence.region().centre.x, 0, fence.region().centre.y)).normalized() * 8.0) + Vector3.UP * 0.2
	await Boot.frames(self, 60)
	await Boot.shot(self, out, "r00_before")
	ranch.get("_game_state").unlocks.append(String(fence.region().permit_id()))
	ranch.set("_interactive", true)
	ranch.call("_apply_permits")
	for i in 12:
		await create_timer(0.5).timeout
		await Boot.shot(self, out, "r%02d" % (i + 1))
	print("REVEAL fence visible=%s" % fence.visible)
	print("REVEAL_OK")
	quit(0)
