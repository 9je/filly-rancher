extends SceneTree
## Plan 2026-12-08 C2 and C6 evidence: the Prize Counter screen, the Palace decorations standing
## on the ranch, the prizes worn, and the regulars cheering and groaning in the hall.
##   -s res://scenes/test/prize_shot.gd -- --out=<dir> [--save=<abs slot json>] [--only=a,b]
const Boot := preload("res://scenes/test/laneb_boot.gd")
const AccessoriesScript := preload("res://systems/accessories.gd")
var out := ""
var save := Boot.FIXTURE
var only: PackedStringArray = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--save="):
			save = a.substr(7)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _want(n: String) -> bool:
	return only.is_empty() or n in only


func _run() -> void:
	var ranch: Node = await Boot.boot(self, save, Vector2i(1600, 900))
	var gs: Node = ranch.get("_game_state")
	gs.story.set_flag("palace_open")
	gs.story.set_flag("cage_visited")
	(ranch.call("get_economy") as Economy).bits = 42000
	var cam := Camera3D.new()
	cam.fov = 40.0
	ranch.add_child(cam)
	if _want("counter"):
		await _counter(ranch)
	if _want("decor"):
		await _decor(ranch, cam)
	if _want("wear"):
		await _wear(ranch, cam)
	if _want("hall"):
		await _hall(ranch, cam)
	if _want("hallwear"):
		await _hall_wear(ranch, cam)
	print("SHOT_OK")
	quit()


func _counter(ranch: Node) -> void:
	ranch.call("enter_palace", true)
	await process_frame
	var interior: Node3D = ranch.get("palace_interior")
	Boot.stand(ranch, interior.call("station_point", &"cage"), interior.to_global(Vector3(12, 1, 9.4)))
	await process_frame
	ranch.call("_open_palace_station", "cage")
	var menu: CanvasLayer = ranch.get("prize_menu")
	await Boot.shot(self, out.path_join("counter_fresh.png"), 40)
	# Some prizes owned: the visor worn, a charm waiting, the wheel bought.
	ranch.call("buy_prize", &"dealer_visor")
	ranch.call("buy_prize", &"lucky_charm")
	ranch.call("buy_prize", &"prize_wheel")
	menu.call("focus_on", &"prize:top_hat")
	menu.call("press_prize", &"top_hat")
	await Boot.shot(self, out.path_join("counter_owned_lifted.png"), 30)
	menu.call("press_prize", &"top_hat")
	for i in 8:
		await process_frame
	await Boot.shot(self, out.path_join("counter_burst.png"), 2)
	ranch.call("buy_prize", &"neon_star")
	ranch.call("buy_prize", &"slot_machine")
	menu.call("focus_on", &"prize:trixie")
	await Boot.shot(self, out.path_join("counter_plinth_focus.png"), 50)
	menu.call("close")
	ranch.call("exit_palace", true)
	await process_frame


func _decor(ranch: Node, cam: Camera3D) -> void:
	for id: StringName in [&"neon_star", &"slot_machine", &"prize_wheel"]:
		ranch.call("buy_prize", id)
	var terrain: Node = ranch.get("terrain")
	var c := Vector3(5.6, 0.0, 12.4)
	c.y = float(terrain.call("height_at", c.x, c.z))
	Boot.stand(ranch, Vector3(-2.0, c.y + 0.2, 6.0), c)
	cam.global_position = c + Vector3(-7.5, 3.2, -2.5)
	cam.look_at(c + Vector3(0, 1.1, 0))
	for i in 5:
		cam.make_current()
		await process_frame
	await Boot.shot(self, out.path_join("decor_prizes.png"), 40)
	cam.global_position = c + Vector3(-6.0, 2.0, 4.5)
	cam.look_at(c + Vector3(0, 1.2, 0))
	await Boot.shot(self, out.path_join("decor_prizes_b.png"), 20)
	cam.current = false


func _wear(ranch: Node, cam: Camera3D) -> void:
	ranch.call("buy_prize", &"top_hat")
	var player: Node3D = ranch.get("player")
	var terrain: Node = ranch.get("terrain")
	var at := Vector3(0.0, 0.0, 2.0)
	at.y = float(terrain.call("height_at", at.x, at.z)) + 0.1
	Boot.stand(ranch, at, at + Vector3(0, 0, -5))
	await process_frame
	var gs: Node = ranch.get("_game_state")
	for id: StringName in [&"straw_hat", &"top_hat", &"dealer_visor"]:
		ranch.call("buy_prize", id)
		gs.player.accessory = AccessoriesScript.index_of(id)
		ranch.call("_apply_player_look")
		for view: Array in [["front", Vector3(-1.2, 2.5, -4.4)], ["side", Vector3(-4.0, 2.3, -0.6)], ["back", Vector3(1.4, 3.2, 4.6)]]:
			var pos: Vector3 = player.global_position
			cam.global_position = pos + (view[1] as Vector3)
			cam.look_at(pos + Vector3(0, 1.7, -0.5))
			for i in 4:
				cam.make_current()
				await process_frame
			await Boot.shot(self, out.path_join("wear_%s_%s.png" % [id, view[0]]), 30)
	cam.current = false


func _hall(ranch: Node, cam: Camera3D) -> void:
	ranch.call("enter_palace", true)
	await process_frame
	var interior: Node3D = ranch.get("palace_interior")
	var now := [100.0]
	interior.set("clock", func() -> float: return now[0])
	var regs: Array = interior.call("regulars")
	# She plays the island's Rainbow Rush machines, between the wall row and the island.
	var spot: Vector3 = interior.to_global(Vector3(-8.2, 0.05, -0.4))
	Boot.stand(ranch, spot, interior.to_global(Vector3(-10.0, 1.0, -5.0)))
	cam.global_position = interior.to_global(Vector3(-7.4, 2.9, 3.4))
	cam.look_at(interior.to_global(Vector3(-10.0, 1.0, -4.8)))
	for i in 5:
		cam.make_current()
		await process_frame
	await Boot.shot(self, out.path_join("hall_before.png"), 30)
	var n: int = interior.call("react", &"cheer", 12.0, spot)
	print("HALL_CHEER reacted=", n, " of ", regs.size())
	for i in 12:
		await process_frame
	await Boot.shot(self, out.path_join("hall_cheer_a.png"), 2)
	for i in 10:
		await process_frame
	await Boot.shot(self, out.path_join("hall_cheer_b.png"), 2)
	now[0] += 9.0
	await Boot.shot(self, out.path_join("hall_settled.png"), 120)
	n = interior.call("react", &"groan", 4.0, spot)
	print("HALL_GROAN reacted=", n)
	await Boot.shot(self, out.path_join("hall_groan.png"), 30)


## The headwear in the casino hall, from behind her the way the game's camera sees it.
func _hall_wear(ranch: Node, cam: Camera3D) -> void:
	var pi: Variant = ranch.get("palace_interior")
	if pi == null or not (pi as Node3D).is_visible_in_tree():
		ranch.call("enter_palace", true)
		await process_frame
	var interior: Node3D = ranch.get("palace_interior")
	var gs: Node = ranch.get("_game_state")
	var spot: Vector3 = interior.to_global(Vector3(-8.2, 0.05, -0.4))
	Boot.stand(ranch, spot, interior.to_global(Vector3(-10.0, 1.0, -5.0)))
	var player: Node3D = ranch.get("player")
	for id: StringName in [&"top_hat", &"dealer_visor"]:
		ranch.call("buy_prize", id)
		gs.player.accessory = AccessoriesScript.index_of(id)
		ranch.call("_apply_player_look")
		var pos: Vector3 = player.global_position
		var back: Vector3 = player.global_transform.basis.z.normalized()
		cam.global_position = pos + back * 3.6 + Vector3(0.0, 2.6, 0.0)
		cam.look_at(pos + Vector3(0, 1.6, 0) - back * 1.5)
		for i in 4:
			cam.make_current()
			await process_frame
		await Boot.shot(self, out.path_join("hallwear_%s.png" % id), 30)
	cam.current = false
