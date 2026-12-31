extends SceneTree
## THE LATER VISITS, IN THE GAME, FROM REAL INPUT (friends build 2026-12-18). Boots a new game
## (creator confirmed, the arrival and Derpy's opening skipped), builds a pen, pens each visit's
## ponies as if they moved in days ago, then walks the player up to the pen gate by holding the
## forward key (RealInput) until the visit triggers (actors/player/visit_scenes.gd), and checks
## the hand-back after it:
##   CHECK <visit> control=<player processing> hud=<HUD visible> cine=<still playing>
##       flag=<played flag> leftovers=<new world children> again=<fired a second time>
## With --frames, every frame from the walk-up to 3 s after is saved as <out>/<visit>/f<frame>.png
## (1280x720) for tools/encode_clip.sh. Run on the GPU with --fixed-fps 30:
##   gpu_run.sh visit "<out>/done.txt" --fixed-fps 30 -s res://scenes/test/visit_ingame.gd -- \
##       --out=<out> [--only=fluttershy_bunnies] [--frames] [--skip=applemov]
## --skip holds Escape 1.2 s, 3 s into that visit (the skip path).

const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const RealInputScript := preload("res://test_input/real_input.gd")
const VisitScenesScript := preload("res://actors/player/visit_scenes.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const Kit := preload("res://encounters/visits/visit_kit.gd")

var out := "/tmp/visit_ingame"
var only: Array = []
var frames := false
var every := 1
var apart := false
var skip_ids: Array = []
var ranch: Node
var player: Node3D
var saving := ""
## Seconds before the watchdog gives up on the run (--deadline=, wall seconds): it still writes done.txt and
## prints VISIT_TIMEOUT and VISIT_DONE_ALL, so a stuck run frees the shared GPU instead of
## holding it until the runner's own timeout.
var deadline := 600.0
var stage := "start"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a == "--frames":
			frames = true
		elif a == "--apart":
			apart = true
		elif a.begins_with("--every="):
			frames = true
			every = int(a.trim_prefix("--every="))
		elif a.begins_with("--skip="):
			skip_ids = Array(a.substr(7).split(","))
		elif a.begins_with("--deadline="):
			deadline = float(a.substr(11))
	if out.is_relative_path():
		out = ProjectSettings.globalize_path("res://").path_join("..").path_join(out).simplify_path()
	DirAccess.make_dir_recursive_absolute(out)
	print("VISIT_OUT %s" % out)
	_watchdog.call_deferred()
	# Every sound a visit plays, logged with its frame (scratchpad mux lays them back in).
	Kit.log_sounds = true
	Cinematic.log_shots = true
	process_frame.connect(_grab)
	_run.call_deferred()


## Wall clock, not game time: under --fixed-fps with frames saved a game second is far longer.
func _watchdog() -> void:
	var start := Time.get_ticks_msec()
	while not _finished:
		await process_frame
		if Time.get_ticks_msec() - start > deadline * 1000.0:
			print("VISIT_TIMEOUT stage=%s after %.0f s" % [stage, deadline])
			_finish()
			return


func _grab() -> void:
	if saving == "" or not frames:
		return
	if every > 1:
		# --every=N: a small JPG of each Nth frame, to look a visit over quickly.
		if Engine.get_process_frames() % every == 0:
			var img := preload("res://scenes/test/shot_image.gd").of(root)
			img.resize(640, 360)
			img.save_jpg(saving.path_join("f%08d.jpg" % Engine.get_process_frames()), 0.85)
		return
	preload("res://scenes/test/shot_image.gd").of(root).save_png(
		saving.path_join("f%08d.png" % Engine.get_process_frames()))


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += 1.0 / 30.0


func _boot() -> void:
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	# (--as-seen --hitches=16, without a screen: as in ps_boot.gd.)
	var drawn := func() -> void: RenderingServer.frame_post_draw.emit()
	var unseen: bool = DisplayServer.get_name() == "headless" and not preload("res://systems/reader.gd").no_picture
	if unseen:
		process_frame.connect(drawn)
	change_scene_to_file("res://world/ranch.tscn")
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	for i in 3000:
		await process_frame
		# No Mayor's welcome (it plays before anything else in a new game, then the tour).
		var gs: Object = ranch.get("_game_state")
		if gs != null and gs.get("story") != null:
			(gs.get("story") as Object).call("set_flag", "intro_mayor")
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			lp.call("close")
		if bool(ranch.get("boot_done")) and i > 120:
			break
	if unseen:
		process_frame.disconnect(drawn)
	preload("res://scenes/test/frame_book.gd").begin(self)
	var w: Object = ranch.get("_world")
	if w != null:
		w.call("pin", WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	player = ranch.get("player") as Node3D
	# The arrival flyover and Derpy's opening, skipped (as a player may).
	var cin := Cinematic.shared(self)
	for i in 1200:
		await process_frame
		if i % 60 == 0:
			print("VISIT_BOOT %d playing=%s derpy=%s met=%s" % [i, cin.playing, ranch.get("_derpy_opening_on"),
				_story().call("has_flag", "cine_derpyhooves")])
		if cin.playing:
			cin.skip()
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			lp.call("close")
		if i > 300 and not cin.playing and not bool(ranch.get("_derpy_opening_on")):
			break
	_story().call("set_flag", "has_scoop")
	# The creator is confirmed above while the shader tour still runs behind the loading screen,
	# and the tour then puts back the pause it found (the creator's).
	print("VISIT_BOOTED %d paused %s" % [Engine.get_process_frames(), paused])
	paused = false


func _story() -> Object:
	return (ranch.get("_game_state") as Object).get("story")


func _visits() -> VisitScenesScript:
	return (ranch.get("hunt") as Node).get("canon").get("visits")


func _pen(not_this: Pen = null) -> Pen:
	var slots: Array = ranch.call("_plot_slots")
	for s: Node in slots:
		var b := s.call("get_built") as Pen
		if b != null and b != not_this:
			return b
	var free_plot: PlotData = null
	for plot: PlotData in ranch.call("plots_catalogue").all():
		if plot.cost == 0:
			free_plot = plot
			break
	for s: Node in slots:
		if bool(s.call("is_empty")) and not bool(s.call("is_overgrown")) and bool(s.call("build", free_plot)):
			return s.call("get_built") as Pen
	return null


func _run() -> void:
	stage = "boot"
	await _boot()
	stage = "pen"
	var pen := _pen()
	await _wait(0.5)
	if pen == null:
		print("VISIT_NO_PEN")
		_finish()
		return
	for v: Dictionary in VisitScenesScript.VISITS:
		if not only.is_empty() and not only.has(String(v["id"])):
			continue
		await _visit(v, pen)
	_finish()


func _visit(v: Dictionary, pen: Pen) -> void:
	var id: StringName = v["id"]
	var uids: Array = []
	for who: StringName in v["who"]:
		var inst := PonyInstanceScript.create(who)
		# --apart: everypony but the host lives in another pen.
		var home := pen if who == v["host"] or not apart else _pen(pen)
		if home != null and home.add_pony(inst):
			uids.append([home, inst.uid])
	await _wait(0.5)
	# They moved in days ago, and have settled in (the session's settle clock run out).
	var story := _story()
	var today := int((ranch.get("_world") as Object).call("cycle_index"))
	var seen := {}
	for who: StringName in v["who"]:
		seen[String(who)] = today - 2
	story.call("set_var", VisitScenesScript.SEEN_VAR, seen)
	story.call("set_flag", VisitScenesScript.flag(id), false)
	var vs := _visits()
	stage = "clear_screen %s" % id
	await _clear_screen()
	stage = "walk %s" % id
	# Walk up from 14 m out of the gate, facing it.
	var way := VisitSet.way_out(pen)
	var gate := pen.gate_point()
	var from: Vector3 = gate + way * 14.0
	var terrain: Object = ranch.get("terrain")
	from.y = float(terrain.call("height_at", from.x, from.z)) + 0.6
	player.global_position = from
	(player as CharacterBody3D).velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	# Your back to it, till its set is up (it goes up only unseen); then you turn round and see.
	_aim(from + way * 10.0)
	vs.get("_together")[id] = 999.0
	for i in 1800:
		await process_frame
		vs.get("_together")[id] = 999.0
		if (vs.get("_sets") as Dictionary).has(id):
			break
	if not (vs.get("_sets") as Dictionary).has(id):
		print("VISIT_SET_MISSING %s" % id)
	_aim(gate)
	await _wait(0.6)
	saving = out.path_join(String(id))
	DirAccess.make_dir_recursive_absolute(saving)
	var before := _children()
	print("VISIT_WALK %s from %s %d" % [id, str(from), Engine.get_process_frames()])
	if id == &"applemov":
		# Twilight is yours too: she does the asking. And you came up to the pen from its other side before this.
		story.call("set_var", ranch.get("ESCAPED_VAR"), [{"data_id": "twilight"}])
		(vs.get("_sets")[id] as VisitSet).pony.call("face", -way)
	RealInputScript.press(&"move_forward")
	var t := 0.0
	while not vs.busy and t < 14.0:
		await process_frame
		t += 1.0 / 30.0
		vs.get("_together")[id] = 999.0
		if int(t * 30.0) % 15 == 0:
			_aim(gate)
	RealInputScript.release(&"move_forward")
	if not vs.busy:
		print("VISIT_NO_TRIGGER %s dist=%.2f" % [id, Vector2(gate.x - player.global_position.x, gate.z - player.global_position.z).length()])
		var w: Object = ranch.get("_world")
		print("VISIT_WHY penned=%s quiet=%s interactive=%s phase=%d day=%d seen=%s flag=%s together=%s busy_canon=%s hop=%s" % [
			str(VisitScenesScript._penned_now(ranch).keys()), vs.call("_quiet", ranch, player), ranch.get("_interactive"),
			int(w.call("phase")), int(w.call("cycle_index")), str(story.call("get_var", VisitScenesScript.SEEN_VAR, {})),
			story.call("has_flag", VisitScenesScript.flag(id)), str(vs.get("_together")),
			(ranch.get("hunt") as Node).get("canon").get("busy"), player.get(&"hop_blocked")])
		print("VISIT_PEN ponies=%s bodies=%s" % [str(pen.ponies().map(func(i: PonyInstance) -> String: return String(i.data_id))),
			str(pen.ponies().map(func(i: PonyInstance) -> bool: return pen.body_for(i.uid) != null))])
		saving = ""
		return
	var t0 := Engine.get_process_frames()
	if skip_ids.has(String(id)):
		await _wait(3.0)
		RealInputScript.press(&"ui_cancel")
		await _wait(1.2)
		RealInputScript.release(&"ui_cancel")
	stage = "scene %s" % id
	while vs.busy:
		await process_frame
	print("VISIT_SCENE %s frames=%d" % [id, Engine.get_process_frames() - t0])
	# Control back: turn a quarter and trot off for a second, on the keys.
	await _wait(0.6)
	RealInputScript.press(&"move_right")
	await _wait(1.2)
	RealInputScript.release(&"move_right")
	await _wait(0.8)
	saving = ""
	# Walk back to the gate: it must not play again.
	player.global_position = from
	vs.get("_together")[id] = 999.0
	var again := false
	RealInputScript.press(&"move_forward")
	for i in 150:
		await process_frame
		again = again or vs.busy
	RealInputScript.release(&"move_forward")
	while vs.busy:
		await process_frame
	_check(id, before, again)
	for u: Array in uids:
		(u[0] as Pen).remove_pony(u[1])
	await _wait(0.5)


## Whatever has the screen after the skipped arrival (Marigold's talk, a letter, the morning
## card) is closed the way a player would, so the visit's quiet check can pass.
func _clear_screen() -> void:
	var people: Object = ranch.get("people")
	for i in 900:
		if not bool(player.get(&"hop_blocked")):
			break
		if people != null and bool(people.call("is_talking")):
			people.call("_on_advanced")
			people.call("_on_chose", 0)
		for m: String in ["letter_panel", "morning_card", "build_menu", "market_menu", "depot_menu"]:
			var n: Object = ranch.get(m)
			if n != null and n.has_method("is_open") and bool(n.call("is_open")) and n.has_method("close"):
				print("VISIT_CLOSE %s" % m)
				n.call("close")
		await process_frame
	print("VISIT_CLEAR hop_blocked=%s talking=%s" % [player.get(&"hop_blocked"), people.call("is_talking") if people != null else false])


func _aim(at: Vector3) -> void:
	var d := at - player.global_position
	d.y = 0.0
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null:
		rig.call("reset_look", atan2(-d.x, -d.z))


func _children() -> Dictionary:
	var d := {}
	for c in ranch.get_children():
		d[c.get_instance_id()] = true
	return d


func _check(id: StringName, before: Dictionary, again: bool) -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	var left := []
	for c in ranch.get_children():
		if not before.has(c.get_instance_id()) and not (c is CharacterBody3D):
			left.append(String(c.name))
	print("CHECK %s control=%s hud=%s cine=%s flag=%s leftovers=%s again=%s" % [id,
		player.process_mode != Node.PROCESS_MODE_DISABLED, hud != null and hud.visible,
		Cinematic.is_playing(), _story().call("has_flag", VisitScenesScript.flag(id)), str(left), again])


var _finished := false


func _finish() -> void:
	if _finished:
		return
	_finished = true
	FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("done")
	print("VISIT_DONE_ALL")
	quit(0)
