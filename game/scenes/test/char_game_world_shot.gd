extends SceneTree
## ONE CHARACTER GAME IN THE REAL VALLEY, RENDERED THROUGH THE GAME'S OWN CAMERA RIG (playtest
## 2026-12-20 G1, G6, M10, M11). The harness (char_game_harness.gd) plays a game on a flat
## meadow with a stand-in lens; this boots the ranch, puts her and the player somewhere real
## and lets Hunt/Encounters start her game the way play does, so the "watch me" framing, the
## sky-look limit and the ground cues are seen as the player sees them.
##   gpu run: -s res://scenes/test/char_game_world_shot.gd -- --pony=twilight --out=/abs/dir
##     [--phase=0..3] [--at=x,z | --slope] [--dist=10] [--ts=0.5,1.5,3,6,10] [--bot] [--day=2]
## --slope: stand her at the foot of the steepest rise found near --at (the mountainside the
## owner played Twilight's game on). --bot: from the play phase on, the player is moved and
## the lens aimed by the game's own bot (a teleport walk, no physics), for mid-play stills.
## Writes <pony>_t<sec>.png per --ts (seconds since her game began). Prints WORLDSHOT_OK.
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const LayersScript := preload("res://world/collision_layers.gd")

var out := ""
var pid := &"twilight"
var phase := 3
var at := Vector2.INF
var slope := false
var dist := 10.0
var bot := false
## A film instead (scratchpad/look.sh): a picture every so many seconds of the game's own time till she is won.
var frames := ""
var every := 0.5
var day := 2
var ts: Array[float] = [0.5, 1.5, 3.0, 6.0, 10.0]
var ranch: Node
const FLAGS := []
var player: Node3D


var _born := 0


func _process(_d: float) -> bool:
	# A watchdog: a stuck run (an error mid-coroutine) ends itself instead of holding the GPU.
	if _born == 0:
		_born = Time.get_ticks_msec()
	if Time.get_ticks_msec() - _born > 300000:
		print("WORLDSHOT watchdog")
		quit(1)
	return false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		var v := kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"out": out = v
			"pony": pid = StringName(v)
			"phase": phase = int(v)
			"at": at = Vector2(float(v.split(",")[0]), float(v.split(",")[1]))
			"slope": slope = true
			"dist": dist = float(v)
			"bot": bot = true
			"frames": frames = v
			"every": every = float(v)
			"day": day = int(v)
			"ts":
				ts.clear()
				for x in v.split(","):
					ts.append(float(x))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _h(x: float, z: float) -> float:
	var terrain: Object = ranch.get("terrain")
	return float(terrain.call("height_at", x, z)) if terrain != null else 0.0


func _ground(p: Vector3) -> Vector3:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 60, 0), p + Vector3(0, -80, 0),
		LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else Vector3(p.x, _h(p.x, p.z), p.z)


## Near `c`: a spot whose own ground is gentle but with the steepest rise within 40 m.
func _find_slope(c: Vector2) -> Vector2:
	var best := c
	var best_rise := -INF
	for gx in range(-10, 11):
		for gz in range(-10, 11):
			var p := c + Vector2(gx, gz) * 8.0
			var h0 := _h(p.x, p.y)
			if absf(_h(p.x + 2.0, p.y) - h0) > 1.0 or absf(_h(p.x, p.y + 2.0) - h0) > 1.0:
				continue
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				var rise := _h(p.x + d.x * 40.0, p.y + d.y * 40.0) - h0
				if rise > best_rise:
					best_rise = rise
					best = p
	print("WORLDSHOT slope at ", best, " rise ", best_rise)
	return best


## Story scenes, letters and cards out of the way: this probe is about one game.
func _skip_scenes() -> void:
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	for c in ranch.find_children("*", "", true, false):
		if c.has_method("skip") and c.has_method("play") and c.has_method("is_playing") and bool(c.call("is_playing")):
			c.call("skip")
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 1200:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")) and i > 30:
			break
	for i in 60:
		await process_frame
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	var story: Object = ranch.call("get_story")
	if story != null:
		story.call("set_flag", "arrival_flyover")
		# Not the first pony: the ring tutorial and the easy first game are past.
		story.call("set_var", "catches", 1)
		if frames != "":
			# (Well into the story: nopony's own scene in the way.)
			for f: String in FLAGS:
				story.call("set_flag", f)
	for i in 10:
		await process_frame
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	player = ranch.get("player")
	var world: Object = ranch.call("get_world_state")
	if world != null:
		var into := 30.0
		for k in phase:
			into += float(WorldStateScript.PHASE_SECONDS[k])
		world.call("set_elapsed", (day - 1) * WorldStateScript.CYCLE_SECONDS + into)
		for i in 30:
			await process_frame
		world.call("pin", phase, WorldStateScript.Weather.CLEAR)
		# The sky eases into the hour (and any story scene the new day starts is skipped).
		for i in 240:
			await process_frame
			if i % 20 == 0:
				_skip_scenes()
	PonyTraitsScript.night = phase == WorldStateScript.Phase.NIGHT
	PonyTraitsScript.dusk = phase == WorldStateScript.Phase.DUSK
	var nl: Node = ranch.get_node_or_null(^"NightLights")
	if nl != null and nl.has_method("set_level"):
		nl.call("set_level", 1.0 if phase == 3 else (0.5 if phase == 2 else 0.0))
	if at == Vector2.INF:
		at = Vector2(player.global_position.x, player.global_position.z) + Vector2(14, 0)
	if slope:
		at = _find_slope(at)
	var spawner: Node = ranch.get("spawner")
	var pony: Node3D = null
	for p: Node in ranch.find_children("*", "CharacterBody3D", true, false):
		if p.has_method("get_data") and p.call("get_data") != null and (p.call("get_data") as PonyData).id == pid:
			pony = p
	# Every other pony steps off the map: one game, nopony else's in the shot.
	for p: Node3D in spawner.call("get_spawned"):
		if p != pony:
			spawner.call("forget", p)
			p.queue_free()
	if pony == null:
		pony = spawner.call("spawn_guest", load("res://data/ponies/%s.tres" % pid), GeneratorScript.generate(7).to_dict(),
			_ground(Vector3(at.x, 0, at.y)) + Vector3(0, 0.2, 0), 4.0)
	if pony == null:
		# She is "standing" somewhere already (owned, queued, the player's own look): stand a
		# fresh copy the way the spawner does, on its list so Hunt sees her.
		var markers: Array = spawner.call("get_markers")
		if not markers.is_empty():
			pony = spawner.call("_spawn_one", load("res://data/ponies/%s.tres" % pid), markers[0], 99)
			if pony != null:
				(spawner.get("_spawned") as Array).append(pony)
	if pony == null:
		print("WORLDSHOT could not stand ", pid)
		quit(1)
		return
	if not (pony in spawner.call("get_spawned")):
		print("WORLDSHOT note: ", pid, " is not one of the spawner's (Hunt may not see her)")
	if pony.has_meta(&"canon_id"):
		pony.remove_meta(&"canon_id")
	pony.global_position = _ground(Vector3(at.x, 0, at.y)) + Vector3(0, 0.2, 0)
	var me := _ground(Vector3(at.x + dist, 0, at.y)) + Vector3(0, 0.3, 0)
	player.global_position = me
	var rig := ranch.get("_rig") as Node3D
	if rig != null:
		var to := pony.global_position - me
		# Looking away from her: the framing has to turn the lens round to her show.
		rig.call("reset_look", atan2(to.x, to.z))
	var hunt: Node = ranch.get("hunt")
	var enc: Node = hunt.get("encounters")
	var game: Node3D = null
	for i in 600:
		await physics_frame
		if i % 20 == 0:
			_skip_scenes()
		var games: Dictionary = enc.get("_games")
		if games.has(pony.get_instance_id()):
			game = games[pony.get_instance_id()]
			break
	if game == null:
		print("WORLDSHOT no game started for ", pid)
		quit(1)
		return
	_skip_scenes()
	var t0 := Time.get_ticks_msec()
	var left := ts.duplicate()
	var last := t0
	var filmed := 0
	var ticks := 0
	var since_won := 0
	if frames != "":
		left = [INF]
		for i in 240:
			await process_frame
			_skip_scenes()
	while not left.is_empty():
		await process_frame
		var now := Time.get_ticks_msec()
		if frames != "":
			ticks += 1
			now = t0 + int(ticks * 1000.0 / 60.0)
			if ticks % maxi(int(every * 60.0), 1) == 0:
				root.get_texture().get_image().save_jpg(frames.path_join("f_%04d.jpg" % filmed), 0.9)
				filmed += 1
			# (A scene of the story's may have sent it away: it is waited for again.)
			if not is_instance_valid(game) and since_won == 0:
				var again: Dictionary = enc.get("_games")
				if is_instance_valid(pony) and again.has(pony.get_instance_id()):
					game = again[pony.get_instance_id()]
			since_won += int(since_won > 0 or (is_instance_valid(game) and bool(game.get(&"won"))))
			if since_won > 150 or ticks > 60 * 70:
				print("WORLDSHOT_DONE lost ", game.get(&"_lost_t") if is_instance_valid(game) else -1.0, " misses=", game.get(&"misses") if is_instance_valid(game) else -1)
				break
		var dt := (now - last) / 1000.0
		last = now
		var el := (now - t0) / 1000.0
		if Engine.get_process_frames() % 15 == 0:
			_skip_scenes()
		if frames != "" and is_instance_valid(game) and bool(game.call("waiting")) and is_instance_valid(pony):
			# (Over to her, as you would.)
			var over: Vector3 = (pony.global_position - player.global_position) * Vector3(1, 0, 1)
			if over.length() > 3.5:
				player.global_position = _ground(player.global_position + over.limit_length(5.0 * dt)) + Vector3(0, 0.05, 0)
		if bot and is_instance_valid(game) and StringName(game.get(&"phase")) == &"play":
			var b: Dictionary = game.call("bot", true)
			var go: Vector3 = b.get("to", Vector3.INF)
			if go != Vector3.INF:
				var step: Vector3 = go - player.global_position
				step.y = 0.0
				if step.length() > 0.2:
					player.global_position = _ground(player.global_position + step.limit_length(4.0 * dt)) + Vector3(0, 0.05, 0)
			var look: Vector3 = b.get("look", Vector3.INF)
			if look != Vector3.INF and rig != null:
				rig.call("frame_point", look, 0.3)
			if bool(b.get("act", false)) and bool(game.call("can_act")):
				game.call("act")
		if el >= float(left[0]):
			var tag := "%s_t%04.1f" % [pid, float(left.pop_front())]
			root.get_texture().get_image().save_png(out.path_join(tag + ".png"))
			print("WORLDSHOT ", tag, " phase=", game.get(&"phase") if is_instance_valid(game) else "gone",
				" pitch=", rig.call("get_look_pitch_degrees") if rig != null else 0.0)
	print("WORLDSHOT_OK")
	quit(0)
