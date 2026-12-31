extends Node3D
## THE SUPER SPEEDY CIDER SQUEEZY 6000 (docs/SHOW_MOMENTS.md; the show's season 2). A story you act in, from Day 15: the
## open field by Sunny Acres.
##
## Flim and Flam have a machine, and the Apple family has a press and you. Your row of trees and theirs, the fence between.
## E   by a tree: you buck it, and down they come. Run over the good ones; a brown one costs you two.
## Run by the press, and in they go. Five are a barrel.
## Then: DOUBLE THE POWER. The hose comes over the fence for your apples, for your trees, and for you.
## Then it does not stop. It drops the brothers and it is HUNGRY. It stands still to breathe in: that is when a barrel goes
## down it. Three, and it has had enough. There is no losing: down the hose, and out of the chimney.
## AFTER  The Mayor buys what is left. The sun was already painted on the back of it.
## Your barrels stand by the press, and one of theirs. Sell yours; or top them up with theirs, for twice as much.
## If you sent Applejack: Apple Bloom at the press, on a box. If you sent both, the screw turns by itself.
##
## How they look is from the show's own pictures (gala_folk.gd LOOKS, tools/blender_props/props_cider.py).
## State is in the story: flags cider_met, cider_done, cider_bad (you topped them up).

const GameProps := preload("res://world/game_props.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const SmashScript := preload("res://world/smash.gd")
const BuckPoseScript := preload("res://encounters/buck_pose.gd")
const GalaFolk := preload("res://world/gala_folk.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const SND := "res://assets/audio/scenes/"

const HER := &"applejack"
const FIRST_DAY := 14
const PAY := 170
const BAD_PAY := 340
const CAST_FROM := 75.0
const CAST_TILL := 95.0
const REACH := 2.5

## The field: u along it (from the press), v across (minus is yours, and the town's).
const MID := Vector2(-105.0, -8.0)
const PRESS := Vector2(-10.0, -2.8)
const MINE: Array[Vector2] = [Vector2(-4.0, -6.6), Vector2(1.0, -4.4), Vector2(5.0, -7.6), Vector2(9.0, -4.0), Vector2(12.5, -7.2)]
const THEIRS: Array[Vector2] = [Vector2(-3.0, 6.6), Vector2(1.5, 5.4), Vector2(5.5, 7.0), Vector2(9.0, 5.4), Vector2(12.5, 6.8)]
const FENCE: Array[float] = [-5.0, -1.8, 7.8, 11.0]
const HALF := Vector2(15.0, 9.5)

const FRUIT := 6
const FALL := 0.55
const HOLD := 12
const PER_BARREL := 5
const REGROW := 9.0
## The race is won here, or when the machine has nothing left on its own side and has been at yours long enough.
const ENOUGH := 9
const PULL_AT := 26.0
const TILL := 78.0
const GULPS := 3
const MOUTH := 2.0
const BREATH := 9.5

enum { CLOSED, WAIT, RACE, PULL, WILD, CHOOSE, BUSY, HOME }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var pay := Callable()
var state := CLOSED
var her: StageActor
var flim: StageActor
var flam: StageActor
var smash: Node3D
## {"n", "at" (Vector3), "full", "t" (till it has grown again), "up", "tug", "shake", "body"}
var trees: Array[Dictionary] = []
var theirs: Array[Dictionary] = []
## {"p", "v", "bad", "s" (0 falling, 1 lying, 2 gone), "floor", "t"}
var loose: Array[Dictionary] = []
var have := 0
var barrels := 0
var gulps := 0
var eaten_you := 0
var bucks := 0
var carrying: Node3D

var _day := -1
var _phase := -1
var _alone := false
var _met_now := false
var _root: Node3D
var _steps: Array[Callable] = []
var _stepped := -1
var _press: Node3D
var _screw: Node3D
var _machine: Node3D
var _hose: Node3D
var _fly: Node3D
var _wheels: Array[Node3D] = []
var _reds: MultiMesh
var _browns: MultiMesh
var _wind: MultiMesh
var _basket: Node3D
var _fences: Array[Node3D] = []
var _casks: Array[Node3D] = []
var _their_casks := 0
var _ammo: Array[Node3D] = []
var _cue: Decal
var _cue2: Decal
var _mayor: Node3D
var _pool: Array[AudioStreamPlayer3D] = []
var _next := 0
var _hum: AudioStreamPlayer3D
var _music: AudioStreamPlayer
var _dipped := false
var _buck: SkeletonModifier3D
var _t := 0.0
var _kick := 0.0
var _kick_yaw := 0.0
var _kick_at := Vector3.ZERO
var _in_press := 0
var _pour := 0.0
var _debt := 0
var _screw_w := 0.0
# The machine.
var _at := Vector2.ZERO
var _yaw := 0.0
var _v := 0.0
var _breath := -1.0
var _halt := 0.0
var _wait := 0.0
var _bulge := -1.0
var _goal := 0
var _chew := 0.0
var _puff := 0.0
var _down := -1.0
var _out_from := Vector3.ZERO
var _out_to := Vector3.ZERO
var _flying_cask := {}
var _refill := 0.0
var _rng := RandomNumberGenerator.new()


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "CiderRace"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	_rng.seed = 6000
	set_physics_process(false)


# --- what is remembered -------------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func done() -> bool:
	return _flag("cider_done")


func _is_sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


## Who turns the press: "" is nopony.
func partner() -> StringName:
	for id: StringName in [HER, &"applebloom"]:
		if not _is_sent(id):
			return id
	return &""


# --- places -----------------------------------------------------------------------------------------------------

static func flat_of(p: Vector2) -> Vector2:
	return MID + Vector2(-p.y, p.x)


static func field_of(w: Vector3) -> Vector2:
	return Vector2(w.z - MID.y, MID.x - w.x)


func at(p: Vector2, up := 0.0) -> Vector3:
	var w := flat_of(p)
	return Vector3(w.x, float(ground_fn.call(w.x, w.y)) + up, w.y)


func here() -> Vector3:
	return at(PRESS + Vector2(1.6, -1.6))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func playing() -> bool:
	return state == RACE or state == PULL or state == WILD


func _open() -> bool:
	if _day < FIRST_DAY:
		return false
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK and (playing() or state == CHOOSE)


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


# --- the clock's word --------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	var far := _flat(player.global_position, at(Vector2.ZERO))
	if done():
		if state == CLOSED and bool(_story().call("is_unseen", "cider_word")) and _open() and far < 17.0 and _free():
			_her_word()
		elif state == CLOSED and _flag("cider_bad") and _phase == WorldStateScript.Phase.DAY and far < CAST_FROM:
			_morning_after()
		elif state == HOME and far > CAST_TILL:
			_send_home()
		return
	if state == CLOSED:
		if _open() and far < CAST_FROM:
			var who := partner()
			_alone = who == &""
			if _alone or not StageActor.out_there(get_tree(), who) and StageActor.at_hand(who) and StageActor.may_stand(who):
				_lay()
	elif not _open() or far > CAST_TILL:
		_send_home()
	elif state == WAIT and _steps.is_empty() and not _met_now and far < 17.0 and _free():
		_meet()


func _lay() -> void:
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	trees.clear()
	theirs.clear()
	_steps.assign([_lay_press, _lay_smash, _lay_machine, _lay_fence, _lay_apples])
	for p in MINE:
		_steps.append(_lay_tree.bind(p, trees))
	for p in THEIRS:
		_steps.append(_lay_tree.bind(p, theirs))
	_steps.append_array([_lay_her, _lay_brother.bind("flim"), _lay_brother.bind("flam"), _lay_sound])
	state = WAIT
	set_physics_process(true)


func _add(prop: StringName, where: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := GameProps.make(prop)
	_root.add_child(n)
	n.global_position = where
	n.global_rotation = Vector3(0, yaw, 0)
	n.scale = Vector3.ONE * size
	return n


## Something you can not walk through.
func _wall(on: Node3D, r: float, high := 2.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = high
	s.shape = c
	s.position.y = high * 0.5
	b.add_child(s)
	on.add_child(b)
	return b


func _block(on: Node3D, size: Vector3, mid: Vector3) -> StaticBody3D:
	var b: StaticBody3D = AnimatableBody3D.new() if on == _machine else StaticBody3D.new()
	if b is AnimatableBody3D:
		(b as AnimatableBody3D).sync_to_physics = false
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = size
	s.shape = c
	s.position = mid
	b.add_child(s)
	on.add_child(b)
	return b


## Which way u runs, as a turn about y: a thing's +z that way.
const ALONG := 0.0
## And toward your side.
const YOURS := PI * 0.5

func _lay_press() -> void:
	_press = _add(&"cr_press", at(PRESS), 0.0, 1.0)
	_wall(_press, 0.85, 2.2)
	_screw = _press.find_child("Screw", true, false) as Node3D


func _lay_smash() -> void:
	smash = SmashScript.new()
	_root.add_child(smash)
	smash.call("setup", ground_fn)
	for k: Array in [[&"wood", &"imp_bit_plank", Color("c9965c")], [&"leaf", &"imp_bit_chunk", Color("3fae6a")], [&"juice", &"imp_bit_chunk", Color("f0a02c")], [&"mush", &"imp_bit_chunk", Color("6a4a2c")]]:
		smash.call("kind", k[0], k[1], k[2], 60)


func _lay_machine() -> void:
	_at = Vector2(-8.0, 5.2)
	_yaw = PI
	_machine = _add(&"imp_squeezy", at(_at), _yaw)
	# (All but the mouth of it: that is where you go in.)
	_block(_machine, Vector3(1.9, 2.4, 3.7), Vector3(0, 1.2, 0.35))
	_hose = _machine.find_child("Hose", true, false) as Node3D
	_fly = _machine.find_child("Fly", true, false) as Node3D
	_wheels.assign([_machine.find_child("WheelF", true, false), _machine.find_child("WheelB", true, false)])
	# What it breathes in: streaks, all of them in one.
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 1.1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
	q.material = m
	_wind = _many(q, 30)
	_wind.visible_instance_count = 0


func _many(mesh: Mesh, n: int, look: Material = null) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 40, 80))
	_root.add_child(node)
	node.global_transform = Transform3D(Basis(), at(Vector2.ZERO))
	return mm


func _lay_fence() -> void:
	_fences.clear()
	for u in FENCE:
		var f := _add(&"sw_fence", at(Vector2(u, 0.8)), YOURS)
		_block(f, Vector3(2.6, 1.0, 0.24), Vector3(0, 0.5, 0))
		_fences.append(f)


func _lay_apples() -> void:
	for k: Array in [[&"apple", 110], [&"rotten_apple", 24]]:
		var n := GameProps.make(k[0])
		if k[0] == &"apple":
			GameProps.tint(n, Color(0.86, 0.14, 0.16), 0.05)
		var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		# (Three colors, each its own material.)
		var mesh := mi.mesh.duplicate() as Mesh
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, mi.get_active_material(i))
		var mm := _many(mesh, k[1])
		mm.visible_instance_count = 0
		if k[0] == &"apple":
			_reds = mm
		else:
			_browns = mm
		n.free()
	_basket = _add(&"back_basket", at(PRESS))
	_basket.visible = false


func _lay_tree(p: Vector2, into: Array) -> void:
	var n := _add(&"buck_tree", at(p), _rng.randf() * TAU, _rng.randf_range(0.84, 0.92))
	into.append({"n": n, "at": at(p), "p": p, "full": true, "t": 0.0, "up": true, "tug": 0.0, "shake": 0.0, "body": _wall(n, 0.28)})


func _lay_her() -> void:
	if _alone:
		return
	var who := partner()
	her = StageActor.spawn(_root, who, at(PRESS + Vector2(1.9, 0.9)))
	her.only_one()
	her.face(_press.global_position)
	her.clip(&"idle")
	her.express(&"determined", 0.0)


func _lay_brother(who: String) -> void:
	# (The two have the same body; each is put together by a worker: 61 ms for both on the spot.)
	if not GalaFolk.at_hand(who):
		_steps.push_front(_lay_brother.bind(who))
		return
	var a := GalaFolk.actor(_root, who, at(Vector2(-10.0 if who == "flim" else -12.6, 2.6 if who == "flim" else 1.6)))
	a.clip(&"idle")
	a.express(&"cocky", 0.0)
	a.face(here())
	set(who, a)


func _lay_sound() -> void:
	_pool.clear()
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0
		p.max_distance = 110.0
		if AudioServer.get_bus_index(&"Effects") >= 0:
			p.bus = &"Effects"
		_root.add_child(p)
		_pool.append(p)


func snd(file: String, where: Vector3, db := 0.0, pitch := 1.0) -> void:
	if _pool.is_empty():
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = load(SND + file + ".wav") as AudioStream
	p.volume_db = db
	p.pitch_scale = pitch
	p.global_position = where
	p.play()


func _tune(file: String) -> void:
	if _music != null and is_instance_valid(_music):
		_music.queue_free()
	_music = null
	_quiet(file != "")
	if file == "":
		return
	var o := load(SND + file + ".ogg") as AudioStreamOggVorbis
	if o == null:
		return
	o.loop = true
	_music = AudioStreamPlayer.new()
	_music.stream = o
	_music.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	add_child(_music)
	_music.play()


func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func hint(text: String) -> void:
	if ranch.has_method("_toast"):
		ranch.call("_toast", text)


func _send_home() -> void:
	if player != null and _down >= 0.0:
		_let_you_go()
	state = CLOSED
	set_physics_process(false)
	_met_now = false
	_tune("")
	_stand_back(false)
	_unbuck()
	_steps.clear()
	_pool.clear()
	loose.clear()
	trees.clear()
	theirs.clear()
	_fences.clear()
	_casks.clear()
	_ammo.clear()
	_flying_cask = {}
	her = null
	flim = null
	flam = null
	smash = null
	carrying = null
	_machine = null
	_hum = null
	_cue = null
	_cue2 = null
	_mayor = null
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null


func _exit_tree() -> void:
	_unbuck()
	_quiet(false)


func say(who: StageActor, take: String, text: String) -> void:
	if who != null and is_instance_valid(who):
		who.speak("%s/cider_%s" % [who.id, take], text, Cinematic.shared(get_tree()))


# --- how it starts ----------------------------------------------------------------------------------------------

func _meet() -> void:
	_met_now = true
	state = BUSY
	var m := at(Vector2(-8.0, 5.2))
	var shots: Array = [
		# The two of them, and what they came on.
		{"from": at(Vector2(-13.5, -1.6), 1.0), "to": at(Vector2(-13.0, -0.6), 1.2), "look": at(Vector2(-9.6, 4.0), 1.5), "time": 3.6, "fov": 50.0, "with_you": true, "call": func() -> void:
			snd("improve/horn", m, 2.0)
			flim.clip(&"rear")
			say(flim, "speedy", "The Super Speedy Cider Squeezy 6000!")},
		{"time": 3.0, "fov": 38.0, "setup": func() -> Dictionary:
			var f := flam.face_point()
			var b := Basis(Vector3.UP, flam.rotation.y + PI)
			return {"from": f + b * Vector3(0.5, 0.1, 2.3), "to": f + b * Vector3(0.4, 0.1, 2.0), "look": f + Vector3(0, 0.12, 0)}, "call": func() -> void:
				flim.clip(&"idle")
				say(flam, "town", "By noon, brother, this town drinks OURS.")},
	]
	if her != null:
		shots.append({"time": 4.2, "fov": 40.0, "setup": func() -> Dictionary:
			her.face(player.global_position)
			var f := her.face_point()
			var b := Basis(Vector3.UP, her.rotation.y + PI)
			return {"from": f + b * Vector3(-0.6, 0.0, 2.0), "to": f + b * Vector3(-0.5, 0.0, 1.7), "look": f}, "call": func() -> void:
				her.express(&"angry", 0.1)
				if her.id == HER:
					say(her, "race", "Like hay it does! You BUCK, I'll press!")
				else:
					say(her, "race", "My sister ain't here. So it's US! You buck!")})
	shots.append({"from": at(Vector2(-14.5, 0.0), 5.2), "to": at(Vector2(-12.5, 0.2), 6.2), "look": at(Vector2(1.0, -1.0), 0.8), "time": 2.8, "fov": 60.0, "call": func() -> void:
		snd("apple/station_bell", _press.global_position, 0.0)})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_set_flag("cider_met")
	if _root == null or not is_instance_valid(_root):
		return
	_begin()


func _begin() -> void:
	state = RACE
	_t = 0.0
	have = 0
	barrels = 0
	_debt = 0
	_in_press = 0
	_their_casks = 0
	gulps = 0
	_goal = 0
	_wait = 1.2
	for a: StageActor in [flim, flam]:
		a.clip(&"idle")
		a.express(&"smug" if a == flim else &"cocky", 0.2)
	if her != null:
		her.face(_press.global_position)
		her.express(&"determined", 0.2)
	_basket.visible = true
	var sk := player.find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty() and _buck == null:
		_buck = BuckPoseScript.attach(sk[0]) as SkeletonModifier3D
		_buck.set("hind_kick", deg_to_rad(95.0))
	_hum = AudioStreamPlayer3D.new()
	var s := (load(SND + "improve/engine.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(round(s.get_length() * s.mix_rate))
	_hum.stream = s
	_hum.volume_db = -10.0
	_hum.unit_size = 12.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		_hum.bus = &"Effects"
	_machine.add_child(_hum)
	_hum.play()
	_cue = GroundCue.make(Color(1.0, 0.8, 0.35), 1.3, 1.6)
	_root.add_child(_cue)
	_tune("cider/hoedown")
	_stand_back(true)
	_point()
	hint("Buck the trees, catch the apples, run them to the press")


func _unbuck() -> void:
	if _buck != null and is_instance_valid(_buck):
		_buck.queue_free()
	_buck = null
	if _kick > 0.0 and player != null and player.has_method("let_go"):
		player.call("let_go")
	_kick = 0.0


# --- what E does ------------------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if Cinematic.is_playing() or _down >= 0.0 or _kick > 0.0:
		return ""
	match state:
		RACE, PULL:
			return "buck it" if _tree_by(from) >= 0 else ""
		WILD:
			if carrying != null:
				return "throw it in" if _breath >= 0.0 and _before_mouth(from) else ""
			return "take the barrel" if _cask_by(from) != null else ""
		CHOOSE:
			if _flat(from, _sell_at()) < 1.7:
				return "sell it as it is"
			if _flat(from, _spoil_at()) < 1.7:
				return "top it up with theirs"
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	match state:
		RACE, PULL:
			_kick_it(_tree_by(player.global_position))
		WILD:
			if carrying != null:
				_throw()
			else:
				_take(_cask_by(player.global_position))
		CHOOSE:
			_choose(_flat(player.global_position, _spoil_at()) < 1.7)
	return true


func _tree_by(from: Vector3) -> int:
	var best := -1
	var near := REACH
	for i in trees.size():
		var d := _flat(from, trees[i].at)
		if trees[i].up and trees[i].full and d < near:
			near = d
			best = i
	return best


## Hind hooves, and everything on it comes down: five or six good ones, and now and then a brown one.
func _kick_it(i: int) -> void:
	var tr := trees[i]
	bucks += 1
	var way := (player.global_position - (tr.at as Vector3)) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else Vector3.BACK
	_kick = 0.42
	_kick_yaw = atan2(-way.x, -way.z)
	_kick_at = tr.at + way * 1.15
	_kick_at.y = float(ground_fn.call(_kick_at.x, _kick_at.z))
	if _buck != null and is_instance_valid(_buck):
		var tw := _buck.create_tween()
		tw.tween_property(_buck, "influence", 1.0, 0.08).set_ease(Tween.EASE_OUT)
		tw.tween_property(_buck, "influence", 0.0, 0.26).set_trans(Tween.TRANS_SINE).set_delay(0.06)
	create_tween().tween_callback(_struck.bind(i)).set_delay(0.09)


func _struck(i: int) -> void:
	if i >= trees.size() or not trees[i].up:
		return
	var tr := trees[i]
	tr.full = false
	tr.t = REGROW
	tr.shake = 1.0
	snd("improve/crack_%d" % (1 + bucks % 4), tr.at, 0.0, 1.15)
	snd("ursa/hay", tr.at, -2.0)
	smash.call("burst", &"leaf", (tr.at as Vector3) + Vector3(0, 2.6, 0), 10, Vector3(0, 1.0, 0), 2.2, 0.6, 1.2)
	Cinematic.shared(get_tree()).kick(0.12)
	var bad := 1 if bucks % 2 == 0 or state == PULL else 0
	for k in FRUIT + bad:
		var a := TAU * (k + _rng.randf_range(-0.25, 0.25)) / (FRUIT + bad)
		var far := _rng.randf_range(1.0, 2.7)
		_drop((tr.at as Vector3) + Vector3(sin(a) * 0.9, 2.5 + _rng.randf() * 0.5, cos(a) * 0.9), Vector3(sin(a), 0, cos(a)) * far * 1.1 + Vector3(0, 1.4, 0), k >= FRUIT, 0.05 * k)


func _drop(from: Vector3, v: Vector3, bad: bool, late := 0.0) -> void:
	if loose.size() > 90:
		loose.pop_front()
	loose.append({"p": from, "v": v, "bad": bad, "s": 0, "t": -late, "hops": 0})


# --- all of it, sixty times a second ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == WAIT and not _steps.is_empty():
		# (One a frame, and not one a tick: a slow frame has three of those and was three steps slower.)
		if _stepped != Engine.get_process_frames() or DisplayServer.get_name() == "headless":
			_stepped = Engine.get_process_frames()
			(_steps.pop_front() as Callable).call()
		return
	if _root == null or _machine == null or Cinematic.is_playing() and state != BUSY:
		return
	if not playing():
		if state != BUSY:
			_draw_apples(delta)
		return
	_t += delta
	_you(delta)
	_grow(delta)
	_apples(delta)
	_pressing(delta)
	match state:
		RACE:
			_eat_theirs(delta)
			if _t > PULL_AT and _wait <= 0.0 or barrels >= 5 or theirs.all(func(e: Dictionary) -> bool: return not e.up):
				_double()
		PULL:
			_come_over(delta)
			if barrels >= ENOUGH or _t > TILL or trees.all(func(e: Dictionary) -> bool: return not e.up):
				_loose_it()
		WILD:
			_hunt(delta)
	_place(delta)
	_point()


## The kick, the basket, and how it sits on you.
func _you(delta: float) -> void:
	if _kick > 0.0:
		_kick -= delta
		var k := clampf(_kick / 0.42, 0.0, 1.0)
		if player.has_method("carry_to"):
			player.call("carry_to", player.global_position.lerp(_kick_at, 0.35), true)
			player.call("carried_facing", _kick_yaw, 0.42 * sin(PI * minf(1.0, (1.0 - k) * 1.3)) if k > 0.2 else 0.0, &"idle")
		if _kick <= 0.0 and player.has_method("let_go"):
			player.call("let_go")
	if _down >= 0.0:
		_through(delta)
	var v := player.get_node_or_null(^"Visuals") as Node3D
	var f := -v.global_basis.z if v != null else Vector3.FORWARD
	f = (f * Vector3(1, 0, 1)).normalized()
	var on: Vector3 = v.global_position if v != null else player.global_position
	if _basket.visible:
		_basket.global_position = on - f * 0.16 + Vector3(0, 1.66, 0)
		_basket.rotation.y = atan2(f.x, f.z)
	if carrying != null and is_instance_valid(carrying):
		carrying.global_position = carrying.global_position.lerp(on - f * 0.12 + Vector3(0, 1.62, 0) - Basis(Vector3.UP, atan2(f.x, f.z)).x * -0.36, minf(1.0, delta * 18.0))
		carrying.global_basis = Basis(Vector3.UP, atan2(f.x, f.z)) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.6)


func _grow(delta: float) -> void:
	for tr: Dictionary in trees:
		if not tr.up:
			continue
		if not tr.full:
			tr.t -= delta
			if tr.t <= 0.0:
				tr.full = true
				snd("gala/pop", tr.at, -8.0)
		if tr.shake > 0.0:
			tr.shake = maxf(0.0, float(tr.shake) - delta * 1.8)
		var c := (tr.n as Node3D).get_node_or_null(^"Crown") as Node3D
		_see_past(tr, c, delta)
		var w: float = float(tr.shake) * 0.10 + float(tr.tug) * 0.05
		if c != null:
			c.rotation = Vector3(sin(_t * 31.0) * w, 0, cos(_t * 27.0) * w)


## A crown between you and the lens is a screen of leaves: it thins out while it is.
func _see_past(tr: Dictionary, crown: Node3D, delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if crown == null or cam == null or DisplayServer.get_name() == "headless":
		return
	var mid: Vector3 = (tr.at as Vector3) + Vector3(0, 2.15, 0)
	var near := Geometry3D.get_closest_point_to_segment(mid, cam.global_position, player.global_position + Vector3(0, 1.0, 0))
	var was: float = tr.get("seen", 1.0)
	var now := move_toward(was, 0.18 if near.distance_to(mid) < 1.5 else 1.0, delta * 5.0)
	if now != was:
		tr["seen"] = now
		for g: Node in [crown] + crown.find_children("*", "GeometryInstance3D", true, false):
			if g is GeometryInstance3D:
				(g as GeometryInstance3D).set_instance_shader_parameter(&"dither_fade", now)


## Farther back for as long as it lasts, so that it and you are both in the picture.
const BACK_BY := 2.2
var _backed := false

func _stand_back(on: bool) -> void:
	var rig: Object = ranch.get("_rig") if ranch != null else null
	if _backed == on or rig == null or not rig.has_method("add_zoom_delta"):
		return
	_backed = on
	rig.call("add_zoom_delta", BACK_BY if on else -BACK_BY)


func _look_at_it(secs: float) -> void:
	var rig: Object = ranch.get("_rig")
	if rig != null and rig.has_method("frame_point"):
		rig.call("frame_point", _machine.global_position + Vector3(0, 1.2, 0), secs)


func _apples(delta: float) -> void:
	var you := player.global_position
	var tug := _tug()
	for a in loose:
		a.t += delta
		if a.t < 0.0 or a.s == 2:
			continue
		var p: Vector3 = a.p
		var v: Vector3 = a.v
		var low := float(ground_fn.call(p.x, p.z)) + 0.16
		if a.s == 0:
			v.y -= 15.0 * delta
			p += v * delta
			if p.y <= low:
				p.y = low
				a.hops += 1
				v = Vector3(v.x * 0.45, absf(v.y) * 0.32, v.z * 0.45)
				if a.hops >= 3:
					a.s = 1
					v = Vector3.ZERO
		# Down the hose with it.
		if not tug.is_empty():
			var to: Vector3 = tug.at - p
			var flat := Vector3(to.x, 0, to.z)
			var d := flat.length()
			if d < float(tug.far) and flat.normalized().dot(tug.way) < -0.55:
				p += flat.normalized() * delta * lerpf(7.5, 2.4, d / float(tug.far))
				if d < 1.8:
					p.y = move_toward(p.y, tug.at.y, delta * 5.0)
				else:
					p.y = maxf(p.y, float(ground_fn.call(p.x, p.z)) + 0.16)
				if d < 0.7:
					a.s = 2
					_chew = 0.3
					snd("improve/chomp_%d" % (1 + randi() % 3), p, -6.0, 1.5)
		a.p = p
		a.v = v
		if a.s != 2 and a.t > 0.25 and _down < 0.0 and _flat(p, you) < 1.05 and absf(p.y - you.y - 0.7) < 1.4:
			if a.bad:
				a.s = 2
				_splat(p)
			elif have < HOLD:
				a.s = 2
				have += 1
				snd("gala/pop", p, -4.0, 0.9 + 0.05 * have)
	loose = loose.filter(func(a: Dictionary) -> bool: return a.s != 2 and a.t < 26.0)
	_draw_apples(delta)


## A brown one: two good ones jump out.
func _splat(p: Vector3) -> void:
	snd("apple/splat", p, 0.0)
	smash.call("burst", &"mush", p, 10, Vector3(0, 2.0, 0), 2.2, 0.5, 0.2)
	if player.has_method("stumble"):
		player.call("stumble", 0.6)
	for k in mini(2, have):
		have -= 1
		_drop(player.global_position + Vector3(0, 1.9, 0), Vector3(_rng.randf_range(-2.5, 2.5), 3.0, _rng.randf_range(-2.5, 2.5)), false)


func _draw_apples(_delta: float) -> void:
	if _reds == null or not is_instance_valid(_reds):
		return
	var o := at(Vector2.ZERO)
	var n := 0
	var b := 0
	for a in loose:
		if a.t < 0.0:
			continue
		var x := Transform3D(Basis.from_euler(Vector3(a.t * 5.0 if a.s == 0 else 0.4, a.hops * 1.3, 0.3)), (a.p as Vector3) - o)
		if a.bad and b < _browns.instance_count:
			_browns.set_instance_transform(b, x)
			b += 1
		elif not a.bad and n < _reds.instance_count:
			_reds.set_instance_transform(n, x)
			n += 1
	# On the trees, and in the basket.
	for tr: Dictionary in trees + theirs:
		if not tr.up:
			continue
		var grown := 1.0 if tr.full else clampf(1.0 - float(tr.t) / REGROW, 0.0, 1.0) * 0.55
		if grown < 0.2:
			continue
		var c := (tr.n as Node3D).global_transform
		for k in FRUIT:
			if n >= _reds.instance_count:
				break
			var w := TAU * k / FRUIT + 0.4
			_reds.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * grown * 1.15), c * Vector3(sin(w) * 1.2, 2.05 + 0.5 * (k % 3), cos(w) * 1.2) - o))
			n += 1
	if _basket != null and _basket.visible:
		for k in have:
			if n >= _reds.instance_count:
				break
			var w := k * 2.4
			var r := 0.0 if k == 0 else 0.20
			_reds.set_instance_transform(n, Transform3D(Basis(Vector3.UP, w).scaled(Vector3.ONE * 0.72), _basket.global_position + Vector3(sin(w) * r, 0.16 + 0.05 * k / 2.0, cos(w) * r) - o))
			n += 1
	_reds.visible_instance_count = n
	_browns.visible_instance_count = b


## Go by the press and they jump in, one after another; every five are a barrel.
func _pressing(delta: float) -> void:
	_screw_w = move_toward(_screw_w, 7.0 if _in_press > 0 or _pour > 0.0 else 0.6, delta * 9.0)
	_screw.rotation.y += _screw_w * delta
	_pour -= delta
	if state == WILD:
		return
	if have > 0 and _pour <= 0.0 and _down < 0.0 and _flat(player.global_position, _press.global_position) < 3.4:
		have -= 1
		_in_press += 1
		_pour = 0.09
		snd("improve/clunk_%d" % (1 + have % 2), _press.global_position, -5.0, 1.2 + 0.03 * _in_press)
		if her != null and her.anim != null:
			her.clip(&"nod")
		if _in_press >= PER_BARREL:
			_in_press = 0
			barrels += 1
			_casks.append(_cask(barrels - 1, true))
			snd("ursa/valve", _press.global_position, -3.0)
			if barrels == 3 or barrels == 7:
				_calls(her, ["Keep 'em comin'!", "That's how WE do it!"][int(barrels == 7)])


## Yours in a row by the press, theirs by the fence; three high.
func _cask(i: int, mine: bool) -> Node3D:
	var side := -1.0 if mine else 1.0
	var row := i / 3
	var p := Vector2(-13.2, (4.4 if mine else 5.2) * side - side * 1.15 * (i % 3))
	var n := _add(&"barrel", at(p, 1.2 * row), _rng.randf() * TAU)
	if not mine:
		GameProps.tint(n, Color("b7bf2c"))
	if row == 0:
		_wall(n, 0.55, 1.2)
	n.scale = Vector3.ONE * 0.05
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


func _calls(who: Node3D, text: String, secs := 2.2) -> void:
	if who != null and is_instance_valid(who):
		BarkScript.pop(who, text, secs, (who as StageActor).id if who is StageActor else &"")


# --- the machine --------------------------------------------------------------------------------------------------

func _drive(to: Vector2, fast: float, turn: float, delta: float) -> float:
	var d := to - _at
	# u is z and v is -x: its nose is at -z of its own.
	var want := atan2(d.y, -d.x)
	_yaw = rotate_toward(_yaw, want, turn * delta)
	var ahead := cos(angle_difference(_yaw, want))
	_v = move_toward(_v, fast * clampf(ahead, 0.15, 1.0), delta * 7.0)
	_at += nose() * _v * delta
	_at = _at.clamp(-HALF, HALF)
	if state == WILD:
		# Never into the press, nor to where the barrels are sold after.
		_at.x = move_toward(_at.x, maxf(_at.x, -3.5), delta * 6.0)
	return d.length()


## The way it looks, in the field's measure.
func nose() -> Vector2:
	return Vector2(-cos(_yaw), sin(_yaw))


func mouth(up := 0.9) -> Vector3:
	return at(_at + nose() * 2.9, up)


## What the hose has hold of: {"at", "way", "far"}, or nothing.
func _tug() -> Dictionary:
	if state == PULL and _wait <= 0.0 or state == WILD and _breath >= 0.35:
		var n := nose()
		return {"at": mouth(), "way": Vector3(-n.y, 0, n.x), "far": BREATH}
	return {}


## Its own row, a tree every four seconds or so. It is very good at it.
func _eat_theirs(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_v = move_toward(_v, 0.0, delta * 8.0)
		return
	if _goal >= theirs.size():
		_v = move_toward(_v, 0.0, delta * 8.0)
		return
	var tr := theirs[_goal]
	if _drive(tr.p, 3.6, 2.4, delta) < 3.2:
		_yank(tr)
		_goal += 1
		_wait = 3.4
		for k in 2:
			_cask(_their_casks, false)
			_their_casks += 1
		if _goal == 2:
			_calls(flim, "Two more, brother!")


## Roots and all.
func _yank(tr: Dictionary) -> void:
	tr.up = false
	_chew = 0.9
	(tr.body as Node).queue_free()
	var n: Node3D = tr.n
	var from := n.global_transform
	var where: Vector3 = tr.at
	snd("improve/lean", where, 0.0)
	snd("improve/chomp_1", where, 2.0)
	smash.call("dust", where, 0.8)
	smash.call("burst", &"leaf", where + Vector3(0, 2.2, 0), 14, Vector3(0, 2, 0), 3.0, 0.8, 0.9)
	Cinematic.shared(get_tree()).kick(0.2)
	n.create_tween().tween_method(func(k: float) -> void:
		var to := mouth(1.1)
		var way := (to - from.origin).normalized()
		n.global_transform = Transform3D(Basis(Vector3.UP.cross(way).normalized(), -1.2 * minf(1.0, k * 2.0)) * from.basis * Basis.from_scale(Vector3.ONE * maxf(0.04, 1.0 - k * k)), from.origin.lerp(to, k * k) + Vector3(0, sin(k * PI) * 1.2, 0)), 0.0, 1.0, 0.75)
	var tw := n.create_tween()
	tw.tween_interval(0.78)
	tw.tween_callback(func() -> void:
		if smash != null and _machine != null:
			smash.call("burst", &"wood", _machine.global_transform * Vector3(-0.32, 3.4, 1.75), 14, Vector3(0, 5, 0), 2.0, 0.8, 0.2)
			snd("improve/gulp", mouth(), 1.0))
	tw.tween_callback(n.queue_free)


func _double() -> void:
	state = BUSY
	_wait = 1.0
	var c := _machine.global_position
	var n := nose()
	var side := Vector3(-n.y, 0, n.x).cross(Vector3.UP)
	flim.face(c)
	flam.face(c)
	var shots := [
		{"time": 2.4, "fov": 40.0, "setup": func() -> Dictionary:
			var f := flim.face_point()
			var b := Basis(Vector3.UP, flim.rotation.y + PI)
			return {"from": f + b * Vector3(0.7, 0.1, 2.1), "to": f + b * Vector3(0.5, 0.1, 1.8), "look": f}, "call": func() -> void:
				flim.express(&"angry", 0.1)
				HornGlow.cast(flim, 4.2)
				HornGlow.cast(flam, 4.2)
				HornGlow.flare(flim)
				say(flim, "double", "Brother! DOUBLE THE POWER!")},
		{"from": c + side * 6.0 + Vector3(0, 1.0, 0), "to": c + side * 5.0 + Vector3(0, 1.3, 0), "look": c + Vector3(0, 1.8, 0), "time": 2.0, "fov": 50.0, "shake": 0.03, "call": func() -> void:
			_chew = 2.4
			HornGlow.flare(flim)
			HornGlow.flare(flam)
			snd("improve/engine", c, 3.0, 1.5)
			snd("improve/horn", c, 2.0, 1.2)
			smash.call("dust", _machine.global_transform * Vector3(-0.6, 3.85, 1.25), 1.0, Color(0.34, 0.34, 0.38))},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if _root == null or not is_instance_valid(_root):
		return
	state = PULL
	_t = maxf(_t, PULL_AT)
	_goal = -1
	_calls(her, "It's after OURS! Quick!", 2.6)


## Along the fence, breathing in over it: apples, trees, you.
func _come_over(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
	var best := -1
	var near := INF
	for i in trees.size():
		if trees[i].up:
			var d := _at.distance_to(trees[i].p)
			if i == _goal:
				d -= 4.0
			if d < near:
				near = d
				best = i
	_goal = best
	if best < 0:
		return
	var tr := trees[best]
	var p: Vector2 = tr.p
	# It stands off and pulls; a tree holds out for a while.
	var from := Vector2(p.x + clampf(_at.x - p.x, -2.5, 2.5), p.y + 5.6)
	if _at.distance_to(from) > 0.7 and _at.distance_to(p) > 5.8:
		_drive(from if _at.distance_to(from) > 1.6 else p, 3.4, 2.6, delta)
		tr.tug = 0.0
	else:
		_drive(p, 0.0, 2.6, delta)
		tr.tug = minf(1.0, float(tr.tug) + delta / 4.4)
		if tr.tug >= 1.0 and trees.filter(func(e: Dictionary) -> bool: return e.up).size() > 2:
			if tr.full:
				_struck(best)
			_yank(tr)
			_wait = 0.9
	_break_fence()
	_pull_you(delta, 2.8)


func _break_fence() -> void:
	for i in range(_fences.size() - 1, -1, -1):
		var f := _fences[i]
		if _flat(f.global_position, mouth()) < 2.2 or _flat(f.global_position, _machine.global_position) < 2.2:
			_fences.remove_at(i)
			snd("improve/crash", f.global_position, 0.0, 1.1)
			smash.call("burst", &"wood", f.global_position + Vector3(0, 0.6, 0), 16, Vector3(0, 3, 0), 4.0, 1.1, 0.8)
			smash.call("dust", f.global_position, 0.8)
			Cinematic.shared(get_tree()).kick(0.25)
			f.queue_free()


## Toward the mouth with you. You can run out of it, not stand in it.
func _pull_you(delta: float, hard: float) -> void:
	var tug := _tug()
	if tug.is_empty() or _down >= 0.0 or _kick > 0.0:
		return
	var to := ((tug.at as Vector3) - player.global_position) * Vector3(1, 0, 1)
	var d := to.length()
	if d < 1.25:
		_swallow()
	elif d < float(tug.far) and to.normalized().dot(tug.way) < -0.62:
		player.move_and_collide(to.normalized() * lerpf(hard * 1.5, hard * 0.5, d / float(tug.far)) * delta)


## In at the front, out at the top. It does not hurt, but the apples are gone.
func _swallow() -> void:
	_down = 0.0
	eaten_you += 1
	# It has to get its breath back.
	_breath = -1.0
	_wait = 4.5
	_chew = 1.0
	if carrying != null:
		carrying.queue_free()
		carrying = null
	have = 0
	snd("improve/gulp", mouth(), 4.0, 0.85)
	_out_from = _machine.global_transform * Vector3(-0.32, 3.7, 1.75)
	var back := _at - nose() * 7.5
	back = back.clamp(-HALF + Vector2(1, 1), HALF - Vector2(1, 1))
	if back.distance_to(_at) < 4.5:
		back = _at + Vector2(-nose().y, nose().x) * (7.0 if _at.y < 0.0 else -7.0) * signf(nose().x + 0.01)
		back = back.clamp(-HALF + Vector2(1, 1), HALF - Vector2(1, 1))
	_out_to = at(back, 0.05)


const INSIDE := 0.7
const FLIGHT := 0.95

func _through(delta: float) -> void:
	_down += delta
	var v := player.get_node_or_null(^"Visuals") as Node3D
	if _down < INSIDE:
		if v != null:
			v.visible = false
		_basket.visible = false
		player.call("carry_to", _machine.global_position + Vector3(0, 1.6, 0), true)
		_out_from = _machine.global_transform * Vector3(-0.32, 3.7, 1.75)
		return
	var k := clampf((_down - INSIDE) / FLIGHT, 0.0, 1.0)
	if v != null and not v.visible:
		v.visible = true
		snd("improve/cork", _out_from, 4.0)
		smash.call("burst", &"juice", _out_from, 20, Vector3(0, 6, 0), 2.5, 0.7, 0.2)
		_calls(flam, "Ooh. A tough one.", 1.8)
	player.call("carry_to", _out_from.lerp(_out_to, k) + Vector3(0, sin(PI * k) * 3.2, 0), true)
	player.set("flip", TAU * k)
	if k >= 1.0:
		_let_you_go()
		snd("ursa/hay", _out_to, 0.0)
		smash.call("dust", _out_to, 0.7)
		if player.has_method("stumble"):
			player.call("stumble", 0.5)


func _let_you_go() -> void:
	_down = -1.0
	var v := player.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		v.visible = true
	player.set("flip", 0.0)
	player.call("let_go")
	if _basket != null and is_instance_valid(_basket):
		_basket.visible = state != WILD and playing()


# --- it does not stop ---------------------------------------------------------------------------------------------

func _loose_it() -> void:
	state = BUSY
	_tune("")
	if _down >= 0.0:
		_let_you_go()
	var c := _machine.global_position
	var n := nose()
	var ahead := Vector3(-n.y, 0, n.x)
	var side := ahead.cross(Vector3.UP)
	# (You were in the picture, between it and the lens.)
	if _flat(player.global_position, mouth()) < 7.0:
		var out := (player.global_position - c) * Vector3(1, 0, 1)
		var to := field_of(c + (side if side.dot(out) > 0.0 else -side) * 7.5).clamp(-HALF, HALF)
		if to.distance_to(_at) > 4.5:
			player.global_position = at(to, 0.05)
	flim.global_position = at(_at + nose() * 1.0 + Vector2(-nose().y, nose().x) * 2.6)
	flim.face(c)
	# (She was between him and it, in both of them.)
	if her != null and is_instance_valid(her) and _flat(her.global_position, c) < 7.0:
		var by := field_of(c - side * 4.5 - ahead * 1.0).clamp(-HALF, HALF)
		if by.distance_to(_at) > 3.0:
			her.global_position = at(by)
			her.face(c)
	_clear_view([c + ahead * 5.5 + side * 2.4, mouth(0.7) + ahead * 3.4 + side * 0.6], true)
	var shots := [
		{"from": c + ahead * 5.5 + side * 2.4 + Vector3(0, 1.2, 0), "to": c + ahead * 4.6 + side * 2.2 + Vector3(0, 1.0, 0), "look": c + Vector3(0, 1.5, 0), "time": 2.8, "fov": 50.0, "shake": 0.02, "call": func() -> void:
			_chew = 3.0
			flim.express(&"worried", 0.1)
			snd("improve/groan", c, 4.0)
			say(flim, "off", "It's full. Turn it off, brother.")},
		{"time": 2.4, "fov": 38.0, "setup": func() -> Dictionary:
			flam.face(c)
			var f := flam.face_point()
			var b := Basis(Vector3.UP, flam.rotation.y + PI)
			return {"from": f + b * Vector3(0.5, 0.05, 1.8), "to": f + b * Vector3(0.45, 0.05, 1.6), "look": f}, "call": func() -> void:
				flam.express(&"gasp", 0.3)
				say(flam, "is", "It IS off.")},
		{"from": mouth(0.7) + ahead * 3.4 + side * 0.6, "to": mouth(0.8) + ahead * 1.7, "look": mouth(1.05), "time": 1.9, "ease": "out", "fov": 62.0, "shake": 0.05, "as_framed": true, "call": func() -> void:
			_chew = 3.0
			snd("ursa/roar", c, 2.0, 1.25)
			snd("improve/horn", c, 2.0, 0.6)
			# There goes his hat.
			_hat_off(flim)},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if _root == null or not is_instance_valid(_root):
		return
	_clear_view([], false)
	state = WILD
	_basket.visible = false
	have = 0
	_breath = -1.0
	_halt = 0.0
	_wait = 4.0
	for a: StageActor in [flim, flam]:
		a.express(&"gasp", 0.0)
		a.clip(&"cower")
	flim.global_position = at(Vector2(-14.5, 1.8))
	flam.global_position = at(Vector2(-14.6, 0.4))
	flim.face(at(Vector2.ZERO))
	flam.face(at(Vector2.ZERO))
	for k in 3:
		_roll_out(k)
	_tune("ursa/chase")
	_look_at_it(1.2)
	if her != null:
		_calls(her, "Feed it a BARREL! When it breathes in!", 3.4)
	hint("Wait till it stops to breathe in, then throw a barrel down it")


## Nothing of ours stands between a lens and the machine: trees, crowns and the press step out for the shot.
func _clear_view(points: Array, on: bool) -> void:
	var c := _machine.global_position
	var things: Array[Node3D] = [_press]
	for tr: Dictionary in trees + theirs:
		# (It has eaten some of them.)
		if is_instance_valid(tr.n):
			things.append(tr.n)
	for n in things:
		if n == null or not is_instance_valid(n):
			continue
		var hide := false
		for p: Vector3 in points:
			var a := Vector3(p.x, 0, p.z)
			var here_ := Vector3(n.global_position.x, 0, n.global_position.z)
			if on and Geometry3D.get_closest_point_to_segment(here_, a, Vector3(c.x, 0, c.z)).distance_to(here_) < 1.9:
				hide = true
		n.visible = not hide


func _hat_off(who: StageActor) -> void:
	for h: Node3D in who.find_children("Wear_cr_boater*", "Node3D", true, false):
		var from := h.global_position
		h.visible = false
		var n := _add(&"cr_boater", from)
		n.create_tween().tween_method(func(k: float) -> void:
			n.global_position = from.lerp(mouth(1.0), k) + Vector3(0, sin(PI * k) * 0.6, 0)
			n.rotation = Vector3(k * 7.0, k * 9.0, 0)
			n.scale = Vector3.ONE * maxf(0.05, 1.0 - k * 0.8), 0.0, 1.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		n.create_tween().tween_callback(n.queue_free).set_delay(0.82)
		return


const AMMO: Array[Vector2] = [Vector2(-6.0, -6.0), Vector2(1.5, -8.6), Vector2(9.0, -8.6), Vector2(-3.0, 3.5), Vector2(6.0, 8.4)]

## A barrel comes rolling over the grass to where you can get at it.
func _roll_out(k: int) -> void:
	var p := AMMO[k % AMMO.size()]
	if at(p).distance_to(_machine.global_position) < 4.0:
		p = AMMO[(k + 1) % AMMO.size()]
	var n := _add(&"barrel", at(PRESS + Vector2(1.0, 0)))
	_ammo.append(n)
	n.set_meta(&"rolls", true)
	var from := n.global_position
	var to := at(p)
	var way := (to - from) * Vector3(1, 0, 1)
	var long := way.length()
	way = way.normalized()
	snd("ursa/roll", from, -4.0)
	var tw := n.create_tween()
	tw.tween_method(func(q: float) -> void:
		var w := from.lerp(to, q)
		w.y = float(ground_fn.call(w.x, w.z)) + 0.55
		n.global_transform = Transform3D(Basis(way.cross(Vector3.UP), -q * long / 0.55) * Basis(way.cross(Vector3.UP), Vector3.UP, way).orthonormalized() * Basis(Vector3.BACK, PI * 0.5), w), 0.0, 1.0, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		n.global_transform = Transform3D(Basis(), to)
		n.remove_meta(&"rolls"))


func _cask_by(from: Vector3) -> Node3D:
	for n in _ammo:
		if is_instance_valid(n) and not n.has_meta(&"rolls") and _flat(from, n.global_position) < 2.1:
			return n
	return null


func _take(n: Node3D) -> void:
	_ammo.erase(n)
	carrying = n
	HornGlow.keep(player, n, [n])
	snd("improve/clunk_1", n.global_position, 0.0)


## In front of it, near enough, and it is looking your way.
func _before_mouth(from: Vector3) -> bool:
	var m := mouth()
	var to := (from - m) * Vector3(1, 0, 1)
	var n := nose()
	return _breath > 0.35 and to.length() < 8.0 and to.normalized().dot(Vector3(-n.y, 0, n.x)) > 0.55


func _throw() -> void:
	var n := carrying
	carrying = null
	HornGlow.flare(player)
	HornGlow.cast(player, 0.35)
	var from := n.global_position
	_flying_cask = {"n": n, "from": from, "t": 0.0}
	snd("improve/swing", from, 0.0)


## It comes at you; it stops, it breathes in, it goes on. Each time it has less patience.
func _hunt(delta: float) -> void:
	_fly_cask(delta)
	_bulging(delta)
	if state != WILD:
		return
	_refill -= delta
	if _refill <= 0.0 and _ammo.size() + int(carrying != null) < 2:
		_refill = 2.5
		_roll_out(_rng.randi() % AMMO.size())
	var you := field_of(player.global_position)
	if _breath >= 0.0:
		_breath += delta
		# It turns after you while it does, but slowly: go round.
		_drive(you, 0.0, 0.5 + 0.15 * gulps, delta)
		_v = 0.0
		_pull_you(delta, 4.0 + 0.4 * gulps)
		if _breath > 3.1 - 0.35 * gulps and _flying_cask.is_empty():
			_breath = -1.0
			_wait = 2.6 - 0.4 * gulps
			_puff_out()
		return
	_wait -= delta
	# Out of breath: it stops where it is and turns to you, and that is your warning. (It used to wait till you were
	# clear of it, and pushed you along before it for ever.)
	var halts := _wait <= 0.0 and _down < 0.0 and (_halt > 0.0 or _at.distance_to(you) < 10.0)
	var d := _drive(you, 0.0 if halts else 5.6 + 0.4 * gulps, 2.0 if halts else 1.5 + 0.15 * gulps, delta)
	_smash_by()
	if d < 2.4 and _down < 0.0 and not halts:
		_bump()
	if not halts:
		_halt = 0.0
		return
	if _halt == 0.0:
		snd("improve/puff", mouth(), 0.0, 0.7)
	_halt += delta
	var to := you - _at
	if _halt > 0.9 and absf(angle_difference(_yaw, atan2(to.y, -to.x))) < 0.5 or _halt > 2.2:
		_halt = 0.0
		_breath = 0.0
		_look_at_it(0.7)
		snd("ursa/yawn", mouth(), 4.0, 0.8)
		snd("rainboom/whoosh", mouth(), 0.0, 0.7)


func _puff_out() -> void:
	snd("improve/puff", mouth(), 3.0)
	smash.call("dust", mouth(0.6), 1.1)


## Into the side of it: you go one way and your barrel another.
func _bump() -> void:
	var away := (player.global_position - _machine.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	player.move_and_collide(away * 0.5)
	if player.has_method("stumble") and _chew <= 0.0:
		_chew = 0.8
		player.call("stumble", 0.9)
		snd("improve/oops", player.global_position, 0.0)
		Cinematic.shared(get_tree()).kick(0.25)


## Trees, fence, their barrels and yours: whatever it goes over.
func _smash_by() -> void:
	_break_fence()
	for tr: Dictionary in trees + theirs:
		if tr.up and _at.distance_to(tr.p) < 2.4:
			_yank(tr)
			return
	for i in range(_ammo.size() - 1, -1, -1):
		var n := _ammo[i]
		if _flat(n.global_position, _machine.global_position) < 1.9 and not n.has_meta(&"rolls"):
			_ammo.remove_at(i)
			_burst_cask(n)


func _burst_cask(n: Node3D) -> void:
	var p := n.global_position + Vector3(0, 0.6, 0)
	snd("improve/crash", p, 0.0, 1.2)
	snd("improve/splash", p, 0.0)
	smash.call("burst", &"wood", p, 12, Vector3(0, 3, 0), 3.4, 0.8, 0.3)
	smash.call("burst", &"juice", p, 20, Vector3(0, 3, 0), 3.4, 0.6, 0.3)
	n.queue_free()


func _fly_cask(delta: float) -> void:
	if _flying_cask.is_empty():
		return
	_flying_cask.t += delta
	var k := clampf(float(_flying_cask.t) / 0.5, 0.0, 1.0)
	var n: Node3D = _flying_cask.n
	n.global_position = (_flying_cask.from as Vector3).lerp(mouth(1.0), k) + Vector3(0, sin(PI * k) * 1.1, 0)
	n.rotation = Vector3(k * 8.0, k * 3.0, PI * 0.5)
	n.scale = Vector3.ONE * lerpf(0.6, 0.5, k * k)
	if k < 1.0:
		return
	_flying_cask = {}
	n.queue_free()
	gulps += 1
	_breath = -1.0
	_wait = 5.5
	_chew = 2.0
	_bulge = 0.0
	snd("improve/gulp", mouth(), 6.0, 0.7)
	snd("improve/groan", mouth(), 2.0, 1.0 + 0.15 * gulps)
	Cinematic.shared(get_tree()).kick(0.35)
	_calls(her, ["It don't like that!", "One more!", ""][mini(gulps - 1, 2)], 2.0) if gulps < 3 else null


## You see it go down.
func _bulging(delta: float) -> void:
	if _bulge < 0.0:
		return
	_bulge += delta
	if _bulge < 0.9:
		return
	_bulge = -1.0
	var p := _machine.global_transform * Vector3(-0.32, 3.4, 1.75)
	smash.call("burst", &"juice", p, 26, Vector3(0, 7, 0), 3.0, 0.8, 0.2)
	smash.call("burst", &"wood", p, 10, Vector3(0, 6, 0), 3.0, 0.8, 0.2)
	snd("swarm/hic", p, 4.0, 0.6)
	if gulps >= GULPS:
		_blow()


func _place(delta: float) -> void:
	if _machine == null:
		return
	var n := nose()
	var y := float(at(_at).y)
	var front := at(_at + n * 1.4).y
	var tail := at(_at - n * 1.4).y
	_chew = maxf(0.0, _chew - delta)
	var mad := 1.0 if state == WILD else 0.0
	var shake := 0.03 * sin(_t * 34.0) * (0.3 + minf(1.0, _chew * 3.0) + mad * 0.6)
	var c := at(_at)
	_machine.global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, atan2(front - tail, 2.8) + shake * 0.5) * Basis(Vector3.BACK, 0.05 * mad * sin(_t * 9.0)), Vector3(c.x, maxf(y, (front + tail) * 0.5) + shake, c.z))
	var suck := 1.0 if not _tug().is_empty() else 0.0
	_hose.rotation.x = lerpf(0.04 * sin(_t * 2.3), 0.12 + 0.1 * sin(_t * 17.0), maxf(suck, float(_chew > 0.0)))
	var fat := 1.0 + 0.08 * maxf(suck, float(_chew > 0.0)) * sin(_t * 26.0) + (0.5 * sin(PI * clampf(_bulge / 0.9, 0.0, 1.0)) if _bulge >= 0.0 else 0.0)
	_hose.scale = Vector3(fat, fat, 1.0)
	_fly.rotation.x -= delta * (5.0 + 12.0 * suck)
	for w in _wheels:
		if w != null:
			w.rotation.x -= _v * delta / 0.5
	if _hum != null and is_instance_valid(_hum):
		_hum.pitch_scale = 0.8 + 0.08 * _v + 0.35 * suck + 0.2 * mad
	_puff -= delta * (1.0 + 2.0 * mad)
	if _puff <= 0.0 and smash != null:
		_puff = 0.8
		smash.call("dust", _machine.global_transform * Vector3(-0.6, 3.85, 1.25), 0.26, Color(0.34, 0.34, 0.38))
	_streaks(suck)


## The breath of it, so that you see where not to be.
func _streaks(suck: float) -> void:
	if _wind == null:
		return
	_wind.visible_instance_count = _wind.instance_count if suck > 0.0 else 0
	if suck <= 0.0:
		return
	var m := mouth()
	var o := at(Vector2.ZERO)
	var n := nose()
	var way := Vector3(-n.y, 0, n.x)
	var side := way.cross(Vector3.UP)
	for i in _wind.instance_count:
		var a := (i * 0.618) * TAU
		var k := fposmod(_t * (1.1 + 0.05 * (i % 5)) + i * 0.137, 1.0)
		var far := (1.0 - k) * BREATH
		var r := 0.25 + far * 0.42 * (0.4 + 0.6 * float(i % 7) / 6.0)
		var p := m + way * far + side * cos(a) * r + Vector3.UP * maxf(-0.5, sin(a) * r * 0.6)
		p.y = maxf(p.y, float(ground_fn.call(p.x, p.z)) + 0.15)
		var dir := (m - p).normalized()
		var x := dir.cross(Vector3.UP).normalized()
		_wind.set_instance_transform(i, Transform3D(Basis(x, dir, x.cross(dir)) * Basis.from_scale(Vector3(1, 0.5 + far * 0.12, 1) * sin(PI * clampf(k, 0.02, 0.98))), p - o))


## The light on the grass: the fullest use of your legs just now.
func _point() -> void:
	if _cue == null or not is_instance_valid(_cue):
		return
	var to := Vector3.INF
	match state:
		RACE, PULL:
			if have >= HOLD - 3 or have > 0 and _nearest_full() < 0:
				to = _press.global_position
			else:
				var i := _nearest_full()
				if i >= 0:
					to = trees[i].at
		WILD:
			if carrying == null:
				var near := INF
				for n in _ammo:
					if is_instance_valid(n) and _flat(n.global_position, player.global_position) < near:
						near = _flat(n.global_position, player.global_position)
						to = n.global_position
			elif _breath >= 0.0:
				to = mouth(0.0)
	_cue.visible = to != Vector3.INF
	if _cue.visible:
		_cue.global_position = Vector3(to.x, float(ground_fn.call(to.x, to.z)), to.z)


func _nearest_full() -> int:
	var best := -1
	var near := INF
	for i in trees.size():
		var d := _flat(player.global_position, trees[i].at)
		if trees[i].up and trees[i].full and d < near:
			near = d
			best = i
	return best


# --- enough ---------------------------------------------------------------------------------------------------------

func _blow() -> void:
	state = BUSY
	_tune("")
	if _down >= 0.0:
		_let_you_go()
	if carrying != null:
		carrying.queue_free()
		carrying = null
	_unbuck()
	_stand_back(false)
	_cue.visible = false
	_breath = -1.0
	_wind.visible_instance_count = 0
	# Not on top of it, nor in the picture.
	var spot := _at - nose() * 1.0 + Vector2(-nose().y, nose().x) * 8.0
	spot = spot.clamp(-HALF, HALF)
	if spot.distance_to(_at) < 5.0:
		spot = (_at + Vector2(nose().y, -nose().x) * 8.0).clamp(-HALF, HALF)
	if spot.distance_to(PRESS) < 4.0 or spot.x < -8.0:
		spot = Vector2(-5.0, 4.0 if _at.y < 0.0 else -8.0)
	var c := _machine.global_position
	var n := nose()
	var ahead := Vector3(-n.y, 0, n.x)
	var side := ahead.cross(Vector3.UP)
	var swell := func(k: float) -> void:
		if _machine != null and is_instance_valid(_machine):
			var w := 1.0 + 0.16 * k + 0.03 * k * sin(k * 60.0)
			_machine.global_basis = Basis(Vector3.UP, _yaw).scaled(Vector3(w, 1.0 + 0.10 * k, w))
	_say_goodbye_place()
	# (She may have had her first one of them by now: world/improve_saw.gd.)
	var mayors := "Another one! I'll take it." if _flag("imp_saw") else "It clears a lot of ground. I'll take it."
	var shots: Array = [
		{"from": c + ahead * 5.0 + side * 3.0 + Vector3(0, 1.0, 0), "to": c + ahead * 5.8 + side * 3.6 + Vector3(0, 1.4, 0), "look": c + Vector3(0, 1.8, 0), "time": 2.2, "fov": 52.0, "shake": 0.04, "call": func() -> void:
			player.global_position = at(spot, 0.05)
			_clear_view([c + ahead * 5.8 + side * 3.6, c + ahead * 9.5 + side * 4.8], true)
			Cinematic.cue(self).tween_method(swell, 0.0, 1.0, 2.1)
			snd("improve/groan", c, 6.0, 1.3)
			snd("improve/whistle", c, 0.0)},
		{"from": c + ahead * 7.0 + side * 3.6 + Vector3(0, 1.2, 0), "to": c + ahead * 9.5 + side * 4.8 + Vector3(0, 2.0, 0), "look": c + Vector3(0, 2.4, 0), "look_to": c + Vector3(0, 3.2, 0), "time": 3.4, "ease": "out", "fov": 62.0, "shake": 0.05, "call": _boom.bind(c)},
		{"time": 3.0, "fov": 42.0, "setup": func() -> Dictionary:
			var f := (flim.face_point() + flam.face_point()) * 0.5
			var b := Basis(Vector3.UP, flam.rotation.y + PI)
			_clear_view([], false)
			return {"from": f + b * Vector3(-0.9, 0.3, 4.0), "to": f + b * Vector3(-0.8, 0.2, 3.4), "look": f + Vector3(0, 0.05, 0)}, "call": func() -> void:
				flim.clip(&"idle")
				flam.clip(&"idle")
				flim.express(&"worried", 0.0)
				flam.express(&"happy", 0.2)
				_rain(flim.global_position)
				say(flam, "next", "Next town, brother?")},
		# And who has been watching.
		{"time": 3.2, "fov": 40.0, "setup": func() -> Dictionary:
			var f := _mayor.global_position + Vector3(0, 1.45, 0)
			var b := Basis(Vector3.UP, _mayor_yaw() + PI)
			return {"from": f + b * Vector3(-0.8, 0.0, 3.0), "to": f + b * Vector3(-0.6, 0.0, 2.6), "look": f}, "caption": mayors, "speaker": &"mayor", "call": func() -> void:
				BarkScript.narrate(Cinematic.shared(get_tree()), &"mayor", mayors)},
		# The back of it, wet: a sun, and it is smiling.
		{"from": c - ahead * 5.2 + side * 0.9 + Vector3(0, 2.0, 0), "to": c - ahead * 3.9 + side * 0.3 + Vector3(0, 1.8, 0), "look": c - ahead * 1.6 + Vector3(0, 1.7, 0), "time": 3.4, "fov": 40.0, "dof_amount": 0.0, "call": func() -> void:
			snd("improve/clunk_2", c, -4.0, 0.7)
			hall("improve/bong", -10.0)},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if _root == null or not is_instance_valid(_root):
		return
	_after()


func hall(file: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SND + file + ".wav") as AudioStream
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _mayor_yaw() -> float:
	var d := (_machine.global_position - _mayor.global_position) * Vector3(1, 0, 1)
	return atan2(-d.x, -d.z)


## The Mayor by the end of the field, and the brothers where they can be rained on.
func _say_goodbye_place() -> void:
	if _mayor == null:
		_mayor = MayorIntroScript.make_mayor(_root, at(Vector2(-13.8, -7.4)), null)
		_mayor.set_physics_process(false)
		_mayor.global_position = at(Vector2(-13.8, -7.4))
		MayorIntroScript.wear(_mayor, &"happy")
	var y := _mayor_yaw()
	_mayor.global_rotation.y = 0.0
	var v := _mayor.get(&"visuals") as Node3D
	if v != null:
		v.global_rotation.y = y
	else:
		_mayor.global_rotation.y = y


func _boom(c: Vector3) -> void:
	snd("ursa/slam", c, 6.0)
	snd("improve/crash", c, 6.0, 0.8)
	snd("improve/splash", c, 6.0, 0.7)
	Cinematic.shared(get_tree()).kick(0.9)
	smash.call("dust", c + Vector3(0, 1, 0), 3.0)
	for k in 3:
		smash.call("burst", &"juice", c + Vector3(0, 2.4, 0), 20, Vector3(0, 9.0 + 2.0 * k, 0), 6.0 + k, 2.4, 1.0)
	smash.call("burst", &"wood", c + Vector3(0, 2.0, 0), 40, Vector3(0, 7, 0), 7.0, 1.7, 1.0)
	smash.call("burst", &"leaf", c + Vector3(0, 2.0, 0), 30, Vector3(0, 8, 0), 6.0, 1.8, 1.0)
	# Every apple it ever had.
	for k in 46:
		var a := _rng.randf() * TAU
		_drop(c + Vector3(0, 2.6, 0), Vector3(sin(a), 0, cos(a)) * _rng.randf_range(1.5, 8.0) + Vector3(0, _rng.randf_range(8.0, 13.0), 0), k % 9 == 0, 0.012 * k)
	if _hum != null and is_instance_valid(_hum):
		_hum.queue_free()
	_hum = null
	for w in _wheels:
		if w != null and is_instance_valid(w):
			var g := w.global_transform
			w.reparent(smash)
			w.global_transform = g
			smash.call("chuck", w, Vector3(_rng.randf_range(-4, 4), 8.0, _rng.randf_range(-4, 4)), Vector3(3, 2, 5), true)
	_wheels.clear()
	_hose.rotation.x = 0.5
	_machine.global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, 0.12), c - Vector3(0, 0.22, 0))
	for tr: Dictionary in trees:
		tr.shake = 1.0


func _rain(c: Vector3) -> void:
	for k in 5:
		create_tween().tween_callback(func() -> void:
			if smash != null and is_instance_valid(smash):
				smash.call("burst", &"juice", c + Vector3(0, 4.0, 0), 10, Vector3(0, -2, 0), 1.2, 0.35, 1.6)).set_delay(0.25 * k)


func _sell_at() -> Vector3:
	return at(PRESS + Vector2(2.8, -1.4))


func _spoil_at() -> Vector3:
	return at(PRESS + Vector2(-0.6, 4.6))


## Yours in the middle, one of theirs off to the side.
func _after() -> void:
	_clear_view([], false)
	for a: StageActor in [flim, flam]:
		a.queue_free()
	flim = null
	flam = null
	for d in _ammo:
		if is_instance_valid(d):
			d.queue_free()
	_ammo.clear()
	for tr: Dictionary in trees:
		tr.tug = 0.0
		tr.full = true
	set_physics_process(true)
	state = CHOOSE
	_add(&"barrel", _sell_at() + Vector3(0, 0, -1.0))
	var bad := _add(&"barrel", _spoil_at() + Vector3(-1.0, 0, 0))
	GameProps.tint(bad, Color("b7bf2c"))
	for k in 5:
		var r := GameProps.make(&"rotten_apple")
		_root.add_child(r)
		r.global_position = bad.global_position + Vector3(sin(k * 1.3) * 0.3, 1.2 + 0.05 * (k % 2), cos(k * 1.3) * 0.3)
	_cue.visible = true
	GroundCue.set_color(_cue, Color(1.0, 0.8, 0.35))
	_cue.global_position = _sell_at()
	_cue2 = GroundCue.make(Color(0.62, 0.78, 0.25), 1.3, 1.4)
	_root.add_child(_cue2)
	_cue2.global_position = _spoil_at()
	if her != null:
		her.face(player.global_position)
		her.express(&"happy", 0.2)
		_calls(her, "Town's thirsty. Sell it for us?", 3.4)


func _choose(bad: bool) -> void:
	state = BUSY
	if bad:
		_set_flag("cider_bad")
	_set_flag("cider_done")
	_story().call("owe", "cider", BAD_PAY if bad else PAY)
	snd("improve/glug" if bad else "ursa/cups", player.global_position, 2.0)
	if her != null:
		await _she_says(bad)
	if pay.is_valid():
		pay.call(BAD_PAY if bad else PAY)
	_story().call("owe", "cider", 0)
	if _root == null or not is_instance_valid(_root):
		state = CLOSED
		return
	for d: Variant in [_cue, _cue2]:
		if is_instance_valid(d):
			(d as Node).queue_free()
	_cue = null
	_cue2 = null
	state = HOME


func _she_says(bad: bool) -> void:
	_story().call("scene_begins", "cider_word")
	await Cinematic.shared(get_tree()).play([{"time": 3.2, "fov": 40.0, "setup": func() -> Dictionary:
			her.face(player.global_position)
			var f := her.face_point()
			var b := Basis(Vector3.UP, her.rotation.y + PI)
			return {"from": f + b * Vector3(0.6, 0.0, 2.0), "to": f + b * Vector3(0.5, 0.0, 1.7), "look": f}, "call": func() -> void:
				her.express(&"worried" if bad else &"happy", 0.2)
				if bad:
					say(her, "bad", "That's a mighty odd color. ...You sure?")
				else:
					say(her, "good", "Honest cider. Folks can taste it.")}], {"freeze": [player], "host": ranch})
	_story().call("scene_seen", "cider_word")


## The game was closed as she said it: she is by the press, and says it. (Whoever is not to be had today says it another day.)
func _her_word() -> void:
	var who := partner()
	if who == &"":
		_story().call("scene_seen", "cider_word")
		return
	if StageActor.out_there(get_tree(), who) or not StageActor.at_hand(who) or not StageActor.may_stand(who):
		return
	state = BUSY
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_lay_press()
	_alone = false
	_lay_her()
	await _she_says(_flag("cider_bad"))
	state = HOME


## If you topped it up: two of the town in the grass by what is left of it, and neither will be at work.
func _morning_after() -> void:
	state = HOME
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	var b := _add(&"barrel", at(PRESS + Vector2(3.0, 0.4), 0.5))
	b.rotation = Vector3(0, 0.6, PI * 0.5)
	GameProps.tint(b, Color("b7bf2c"))
	var k := 0
	for id: StringName in [&"berrypunch", &"caramel"]:
		if _is_sent(id) or not StageActor.may_stand(id):
			continue
		var a := StageActor.spawn(_root, id, at(PRESS + Vector2(4.6 + 1.9 * k, -0.8 + 1.5 * k)), 60.0 + 100.0 * k)
		a.clip(&"lie")
		a.express(&"dazed", 0.0)
		k += 1
