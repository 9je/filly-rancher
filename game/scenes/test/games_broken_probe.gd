extends "res://scenes/test/human_games.gd"
## SOMETHING HAPPENS IN THE MIDDLE OF HER GAME, in the real ranch, to somebody at the keys (owner 2026-12-24: "eventually it
## glitched out somehow and we got stuck in the air"). human_games.gd plays; 1.2 s into a ride (or 6 s into a game without one):
##   --break=esc (the menu, and out of it) | mash (E and jump, over and over, from there on) | night (the sun is down) | walk (holds one way for 6 s)
##   save (saved there; the game goes on, and then the ranch is opened again from that file, as by somebody who shut it there)
##   -- --ponies=mane_allgood --break=esc,mash,night,walk [--spots=2] [--skills=good]      and all of human_games.gd's
## BROKEN {json}: seconds in the air with nothing carrying you, seconds held still by a ride, how far you get on the keys after.
const SaveIO := preload("res://systems/save_io.gd")
var _how := ""
var _file := {}
var _did := -1.0
var _rode := 0.0
var _air := 0.0
var _still := 0.0
var _worst := {"air": 0.0, "held": 0.0, "up": 0.0}
var _was := Vector3.INF
var _tap_t := 0.0


func _one(id: StringName, at: Vector3, spot: int, skill: StringName) -> void:
	for how in String(args.get("break", "esc,mash,night,walk")).split(","):
		_how = how
		_did = -1.0
		_rode = 0.0
		_air = 0.0
		_still = 0.0
		_was = Vector3.INF
		_worst = {"air": 0.0, "held": 0.0, "up": 0.0}
		_file = {}
		await super(id, at, spot, skill)
		for a: String in ["interact", "jump", "move_left"]:
			RealInput.release(a)
		if not _file.is_empty():
			await _open_again()
		# (Nobody has her any more: is she down, and do the keys move her?)
		for i in 90:
			await physics_frame
		var from := player.global_position
		var went := 0.0
		for way: String in ["move_forward", "move_right", "move_back", "move_left"]:
			RealInput.press(way)
			for i in 40:
				await physics_frame
			RealInput.release(way)
			went = maxf(went, CharGame.flat(player.global_position, from))
		print("BROKEN ", JSON.stringify({"id": id, "spot": spot, "how": how, "did": snappedf(_did, 0.1), "air": snappedf(_worst.air, 0.1), "held": snappedf(_worst.held, 0.1),
			"up": snappedf(_worst.up, 0.1), "floor": player.is_on_floor(), "carried": player.get("carried") != Vector3.INF, "went": snappedf(went, 0.1),
			"seen": (player.get("visuals") as Node3D).is_visible_in_tree(), "games": (enc.get("_games") as Dictionary).size(),
			"bad": went < 1.5 or float(_worst.air) > 3.0 or float(_worst.held) > 3.0 or player.get("carried") != Vector3.INF}))


func _through(g: Node3D, dt: float) -> void:
	super(g, dt)
	var at := player.global_position
	var up := at.y - float(ranch.get("terrain").call("height_at", at.x, at.z))
	var held: bool = player.get("carried") != Vector3.INF
	_air = _air + dt if not held and not player.is_on_floor() else 0.0
	_still = _still + dt if held and at.distance_to(_was) < 0.001 else 0.0
	_was = at
	_worst = {"air": maxf(_worst.air, _air), "held": maxf(_worst.held, _still), "up": maxf(_worst.up, up)}
	_rode = _rode + dt if g.get("riding") else 0.0
	var now: bool = _rode > 1.2 or _rides(g) == "" and float(g.get("play_t")) > 6.0
	if _did < 0.0 and now and g.get("phase") == &"play":
		_did = float(g.get("play_t"))
		match _how:
			"esc":
				RealInput.key(KEY_ESCAPE, true)
				RealInput.key(KEY_ESCAPE, false)
			"save":
				ranch.call("_sync_game_state")
				_file = (root.get_node("GameState").call("to_dict") as Dictionary).duplicate(true)
			"night":
				ranch.get("_world").call("set_elapsed", 862.0)
	if _did < 0.0:
		return
	if _how == "mash":
		_tap_t += dt
		for a: Array in [["interact", 0.3], ["jump", 0.7]]:
			var k := fmod(_tap_t, a[1])
			if k < dt:
				RealInput.press(a[0])
			elif k >= 0.1 and k < 0.1 + dt:
				RealInput.release(a[0])
	elif _how == "walk" and float(g.get("play_t")) < _did + 6.0:
		RealInput.press("move_left")
	elif _how == "walk" and float(g.get("play_t")) < _did + 6.0 + dt * 1.5:
		RealInput.release("move_left")


func _open_again() -> void:
	var gs := root.get_node("GameState")
	gs.set("autosave_enabled", false)
	gs.set("world_sync", Callable())
	SaveIO.save(0, _file)
	paused = false
	current_scene = ranch
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
	paused = false
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	sp = ranch.get("spawner")
	hunt = ranch.get("hunt")
	enc = hunt.get("encounters")
	rig = enc.get("rig")
	enc.set("day_fn", func() -> int: return 2)
	enc.set("first_fn", func() -> bool: return false)
	ranch.set("_interactive", true)
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)


## Has her game a ride in it at all? Then it is that which is waited for.
func _rides(g: Node3D) -> String:
	return "ride" if (g.get_script() as GDScript).source_code.contains("\tride(") else ""
