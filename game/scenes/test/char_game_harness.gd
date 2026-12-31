extends SceneTree
## ONE CHARACTER GAME, ALONE (owner test loop 2026-12-18). A flat meadow, a tree, her real body,
## a simple stand-in player driven by the game's own bot(). No ranch, no story, no cinematics.
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/char_game_harness.gd \
##     -- --pony=fluttershy --mode=win|fail [--limit=130] [--shot=/abs/out.png --shot-t=6]
##        [--tier=0|1|2] (how hard: G5) [--turn=N] (which of its turns of events) [--ask-at=S] (E at her S seconds into play: she shows
##        it again, G1; the win bot must still win after it)
## Prints CHARGAME_PASS or CHARGAME_FAIL <why> and quits with 0 / 1.
## --tick=1: what the game's own tick costs, and every one over 4 ms. --trace=1: each event as it begins.
## --double=1: another of her is stood up by a story while her game is on, and a second story asks for her to be put
##   away; the run fails if she is hidden by anything but her own game (owner 2026-12-26: "Apple bloom is invisible in
##   her game"). HER prints the longest she was out of sight, and whose doing.
## win: the bot plays it right; PASS = won before the limit.
## recover: wrong until the first miss is counted, then right; PASS = still won before the limit
##   (playtest 2026-12-21 N32: one mistake must never make a game unwinnable).
## idle: the player never moves or presses anything; PASS = not won (N34, N54, N55).
## camp: walks to where she is when play starts, then stands there tapping E; PASS = not won.
## fail: the bot plays it wrong for the whole limit; PASS = not won, misses >= 1, no errors.
## --fixed-fps makes each frame 1/60 s however fast the machine runs it: a 60 s game takes a
## few seconds. --shot (rendered runs only) saves one PNG at --shot-t game seconds.

const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")
const CharGame := preload("res://char_games/char_game.gd")

class HarnessWorld extends Node3D:
	var tree_at := Vector3(7.0, 0.0, 5.0)
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func tree_near(p: Vector3, r: float) -> Vector3:
		return tree_at if Vector2(p.x - tree_at.x, p.z - tree_at.z).length() <= r else Vector3.INF


class BotPlayer extends CharacterBody3D:
	func play_once(_c: StringName) -> void:
		pass


var _args := {}
var _world: HarnessWorld
var _player: BotPlayer
var _cam: Camera3D
var _pony: Node3D
var _game: CharGame
var _t := 0.0
var _limit := 90.0
var _mode := "win"
var _shot := ""
var _shot_t := 6.0
var _shot_done := false
var _shots_dir := ""
var _shot_ts: Array[float] = []
var _no_text := false
var _last_interact := false
var _since_press := 0.0
var _ended := false
var _ask_at := -1.0
var _asked := false
var _outro := 0.0
var _part := ""
var _us: Array[int] = []


func _initialize() -> void:
	# (Drawn behind the load screen in the real game: not a cost of any one pony's.)
	var cues: GDScript = load("res://world/ground_cue.gd")
	for kind: StringName in [&"puff", &"heart", &"star", &"ring"]:
		cues.call("picture", kind)
	for id: StringName in (load("res://world/game_props.gd") as GDScript).call("all_ids"):
		(load("res://world/game_props.gd") as GDScript).call("keep", id)
	for good: bool in [true, false]:
		(cues.call("drop", good, 1.0) as Node).free()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	CharGames.keep_all()
	var pid := StringName(_args.get("pony", ""))
	_mode = String(_args.get("mode", "win"))
	_limit = float(_args.get("limit", "130"))
	_shot = String(_args.get("shot", ""))
	_shot_t = float(_args.get("shot-t", "6"))
	# --shots-dir=/abs --shot-ts=1.5,4,8 : a strip of frames (plus one at the win), for the
	# read-nothing review; --no-text hides every word first.
	_shots_dir = String(_args.get("shots-dir", ""))
	for v in String(_args.get("shot-ts", "1.5,4,8,12")).split(","):
		_shot_ts.append(float(v))
	_no_text = _args.has("no-text")
	if not CharGames.has_game(pid):
		_end(false, "no game file for %s" % pid)
		return
	_world = HarnessWorld.new()
	root.add_child(_world)
	_build_meadow()
	_player = BotPlayer.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.4
	cs.shape = cap
	cs.position.y = 0.7
	_player.add_child(cs)
	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.35
	bm.height = 1.3
	body.mesh = bm
	body.position.y = 0.65
	_player.add_child(body)
	_world.add_child(_player)
	_player.global_position = Vector3(0, 0.05, 8.0)
	_cam = Camera3D.new()
	_world.add_child(_cam)
	_cam.current = true
	var data: PonyData = load("res://data/ponies/%s.tres" % pid)
	_pony = PonyScene.instantiate()
	_pony.position = Vector3(0, 0.0, -4.0)
	_world.add_child(_pony)
	_pony.call("setup", data)
	# As Encounters does in the game: her scene holds her (no wandering off mid-game).
	_pony.set(&"trust_engaged", true)
	_pony.set(&"scene_hold", true)
	_game = CharGames.make(pid)
	_game.pony = _pony
	_game.player = _player
	_game.world = _world
	_game.say_fn = func(s: String) -> void: print("SAY ", s)
	_game.tier = int(_args.get("tier", "0"))
	# (Which of its turns of events, for the games that have several.)
	if _args.has("turn") and "ask_seed" in _game:
		_game.set(&"ask_seed", int(_args.turn))
	_ask_at = float(_args.get("ask-at", "-1"))
	_world.add_child(_game)
	if _args.has("turn"):
		(_game.get_script() as GDScript).set("_last_turn", 1 - int(_args.turn))
	_game.begin()
	print("CHARGAME_START %s mode=%s" % [pid, _mode])


func _build_meadow() -> void:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	gs.shape = box
	gs.position.y = -0.5
	ground.add_child(gs)
	var gm := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	gm.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.62, 0.3)
	gm.material_override = mat
	ground.add_child(gm)
	_world.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	_world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.6, 0.8, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment = e
	_world.add_child(env)
	# The tree tree_near() reports.
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.3
	cyl.bottom_radius = 0.4
	cyl.height = 3.0
	trunk.mesh = cyl
	_world.add_child(trunk)
	trunk.global_position = _world.tree_at + Vector3(0, 1.5, 0)
	# Solid, on the props layer like the valley's trees: open_spot() must route round it.
	var tb := StaticBody3D.new()
	tb.collision_layer = 1 << 1
	var tcs := CollisionShape3D.new()
	var tcyl := CylinderShape3D.new()
	tcyl.radius = 0.5
	tcyl.height = 3.0
	tcs.shape = tcyl
	tb.add_child(tcs)
	_world.add_child(tb)
	tb.global_position = _world.tree_at + Vector3(0, 1.5, 0)
	var crown := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.0
	sm.height = 3.2
	crown.mesh = sm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.25, 0.55, 0.2)
	crown.material_override = cm
	_world.add_child(crown)
	crown.global_position = _world.tree_at + Vector3(0, 3.8, 0)


## What the game itself costs: its mean tick, and the five dearest and when they were.
var _ticks := 0
var _tick_sum := 0
var _tick_top: Array = []


func _process(delta: float) -> bool:
	if _ended:
		return true
	_t += delta
	if not _game.won:
		_drive(delta)
	var d: float = CharGame.flat(_player.global_position, _pony.global_position)
	var began := Time.get_ticks_usec()
	_game._process_game(delta, d)
	var spent := Time.get_ticks_usec() - began
	_ticks += 1
	_tick_sum += spent
	_tick_top.append([spent, _game.phase, snappedf(_game.play_t if _game.phase == &"play" else _t, 0.1)])
	if _tick_top.size() > 40:
		_tick_top.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		_tick_top.resize(5)
	if _args.has("tick"):
		var us := Time.get_ticks_usec() - began
		_us.append(us)
		if us > 4000:
			print("TICK %.2f s: %.1f ms %s %s %s %s" % [_t, us / 1000.0, _game.get("_mode"), _game.get("sub"), _game.get("part_now"), _game.get("st")])
	if _args.has("trace"):
		var now := "%s %s misses %d" % [_game.get("_mode"), _game.get("sub"), _game.misses]
		if now != _part:
			_part = now
			print("PART %.1f %s" % [_t, now])
	if _ask_at >= 0.0 and _game.phase == &"play" and _game.play_t >= _ask_at and not _game.done:
		_ask_at = -1.0
		_asked = true
		print("CHARGAME_ASK at play %.1f s" % _game.play_t)
		_game.ask()
	_follow_cam()
	if _args.has("double"):
		_mind_her(delta)
	if _no_text and Engine.get_physics_frames() % 10 == 0:
		NoText.hide_all(root)
	if _shots_dir != "" and not _shot_ts.is_empty() and _t >= _shot_ts[0]:
		_strip_shot("t%04.1f" % _shot_ts.pop_front())
	if _shots_dir != "" and _game.won and not _shot_done:
		_shot_done = true
		_strip_shot("win")
	if _shot != "" and not _shot_done and _t >= _shot_t:
		_shot_done = true
		var img := root.get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shot)
			print("CHARGAME_SHOT ", _shot)
	if _game.won and _mode == "win" and _outro < _game.outro_seconds():
		# Her ending, played out as the host does (encounters.gd).
		_outro += delta
		_t -= delta
		_game.outro_step(delta)
		return false
	if _game.won:
		if _mode == "win" and _t > 110.0 + _game.show_seconds * (2.0 if _asked else 1.0) + (8.0 if _asked else 0.0):
			_end(false, "won, but took %.0f s (target 20-40)" % _t)
		elif _mode == "win":
			_end(true, "won at %.1f s, misses %d" % [_t, _game.misses])
		elif _mode == "recover":
			_end(_game.misses > 0, "won at %.1f s after misses %d" % [_t, _game.misses])
		else:
			_end(false, "won while playing it wrong (at %.1f s)" % _t)
		return _ended
	if _t >= _limit:
		if (_mode == "idle" or _mode == "camp") and not _game.done:
			_end(true, "standing still did not win it")
		elif _mode == "win" or _mode == "recover":
			print("CHARGAME_STATE held %s call %s player %s pony %s bot %s" % [_game.get("held"), _game.get("call_i"), _player.global_position.snapped(Vector3.ONE * 0.1),
				_pony.global_position.snapped(Vector3.ONE * 0.1), _game.bot(true)])
			_end(false, "not won in %.0f s (misses %d)" % [_limit, _game.misses])
		elif _game.done:
			_end(false, "the game ended without a win (a hard fail is not allowed)")
		elif _game.misses < 1:
			_end(false, "played wrong but no miss was counted")
		else:
			_end(true, "not won, misses %d, eased %s" % [_game.misses, _game.eased])
	return _ended


var _other: StageActor
var _asked_away := false
var _unseen := 0.0
var _unseen_most := 0.0
var _double_t := 0.0


func _mind_her(delta: float) -> void:
	if _game.phase == &"play" and _other == null and _game.play_t > 3.0:
		_other = StageActor.spawn(_world, StringName(_args.pony), Vector3(9, 0, -9))
		_other.only_one()
	if _game.phase == &"play" and not _asked_away and _game.play_t > 8.0:
		_asked_away = true
		StageActor.put_away(_pony)
	_double_t -= delta
	if _double_t <= 0.0:
		_double_t = StageActor.LOOK_EVERY
		StageActor.one_each(self, _cam.global_position, false)
	if _pony.process_mode == Node.PROCESS_MODE_DISABLED:
		_end(false, "she was put away in the middle of her game, %.1f s into play" % _game.play_t)
		return
	if _other != null and _other.body.visible and _game.play_t > 3.5:
		_end(false, "two of her")
		return
	# Drawn: the body itself, not only her mane or her hat.
	var drawn := _pony.is_visible_in_tree() and _pony.find_children("*", "MeshInstance3D", true, false).any(func(m: Node) -> bool:
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null or mi.mesh.get_surface_count() == 0 or mi.transparency > 0.95 or mi.skin == null:
			return false
		var k: Variant = mi.get_instance_shader_parameter(&"dither_fade")
		return k == null or float(k) > 0.05)
	_unseen = 0.0 if drawn else _unseen + delta
	_unseen_most = maxf(_unseen_most, _unseen)


var _look_target := Vector3.INF
var _yaw := 0.0
var _camp := Vector3.INF


func _drive(delta: float) -> void:
	var b: Dictionary = {}
	match _mode:
		"idle":
			pass
		"camp":
			# To where she first is, then planted there, tapping E (N55).
			if _game.phase == &"play" and _camp == Vector3.INF:
				_camp = _pony.global_position
			b = {"to": _camp, "act": _game.phase == &"play" and _game.can_act()}
		"recover":
			b = _game.bot(_game.misses > 0)
		_:
			b = _game.bot(_mode == "win")
	var to: Vector3 = b.get("to", Vector3.INF)
	if _game.waiting() and _mode != "idle":
		to = _pony.global_position
	var v := Vector3.ZERO
	if to != Vector3.INF:
		var d := to - _player.global_position
		d.y = 0.0
		if d.length() > 0.25:
			var speed := clampf(float(b.get("speed", 5.2)), 0.0, 5.2)
			v = d.normalized() * minf(speed, d.length() / maxf(delta, 0.001))
			_yaw = atan2(-d.x, -d.z)
	var vy := _player.velocity.y - 9.8 * delta
	if bool(b.get("jump", false)) and _player.is_on_floor():
		vy = sqrt(2.0 * 9.8 * 0.9)
	_player.velocity = Vector3(v.x, vy, v.z)
	_player.move_and_slide()
	var inter := bool(b.get("act", false)) and _game.phase == &"play"
	# Held down, the button is pressed again every 0.3 s (a player taps it again when nothing
	# happened), so a press spent a frame early never strands the bot.
	_since_press += delta
	if inter and (not _last_interact or _since_press >= 0.3) and _game.phase == &"play" and _game.can_act():
		_since_press = 0.0
		_game.act()
	_last_interact = inter
	_look_target = b.get("look", Vector3.INF)


func _follow_cam() -> void:
	var p := _player.global_position
	if _look_target != Vector3.INF:
		var d := _look_target - p
		_cam.global_position = p + Vector3(0, 1.6, 0) - Vector3(d.x, 0, d.z).normalized() * 3.0
		_cam.look_at(_look_target, Vector3.UP)
	else:
		var back := Vector3(sin(_yaw), 0, cos(_yaw))
		_cam.global_position = p + back * 5.0 + Vector3(0, 2.6, 0)
		_cam.look_at(p + Vector3(0, 1.0, 0) - back * 3.0, Vector3.UP)


func _end(ok: bool, why: String) -> void:
	_tick_top.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("CHARGAME_TICK mean %.3f ms, dearest %s" % [_tick_sum / 1000.0 / maxi(_ticks, 1), _tick_top.slice(0, 5).map(func(q: Array) -> String: return "%.1f ms %s %s" % [q[0] / 1000.0, q[1], q[2]])])
	_ended = true
	if not _us.is_empty():
		_us.sort()
		print("TICKS median %.3f ms, 99th %.3f ms, worst %.1f ms" % [_us[_us.size() / 2] / 1000.0, _us[_us.size() * 99 / 100] / 1000.0, _us[-1] / 1000.0])
	if _args.has("double"):
		print("HER %s out of sight %.1f s at most" % [_args.pony, _unseen_most])
	print("CHARGAME_%s %s" % ["PASS" if ok else "FAIL", why])
	quit(0 if ok else 1)


func _strip_shot(tag: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(_shots_dir)
		var path := "%s/%s_%s.png" % [_shots_dir, String(_args.get("pony", "")), tag]
		img.save_png(path)
		print("CHARGAME_SHOT ", path)
