extends Node3D
## ONE OF THE MAYOR'S IMPROVEMENTS (docs/IMPROVEMENTS.md): what all six have in common. The easel
## (world/improvements.gd) calls begin() and finish(); it is one long shot of systems/cinematic.gd that you play in, as the jobs
## on Spike's board are, with a hello before it and a look at what you did after. Hold Esc and you have changed
## your mind: everything is as it was, and nopony says a word.
##   _lay()     set the stage          _strike()  clear it
##   _hello()   shots before           _bye()     shots after
##   _step(dt)  the game itself; done_ = true ends it
##   left(on)   what is there for the rest of the game (static: called at every start)

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const RecitalScript := preload("res://world/recital.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const SmashScript := preload("res://world/smash.gd")
const SND := "res://assets/audio/scenes/improve/"

enum { OFF, BUSY, PLAY }

var imp: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var done_ := false
## 0 to 1: how well you did it. Only money.
var well := 0.0
## Seconds you have been at it.
var t := 0.0
var fov := 46.0
var smash: Node3D
var mayor: Npc
var _rig: Node3D
var _aim: Node3D
var _set: Node3D
var _tune: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer3D] = []
var _next := 0
var _at := Transform3D.IDENTITY


func setup(imp_: Node3D) -> void:
	imp = imp_
	ranch = imp.get("ranch")
	player = imp.get("player")


func id() -> StringName:
	return &""


## The keys, for the bottom bar.
func keys() -> String:
	return ""


func _lay() -> void:
	pass


func _strike() -> void:
	pass


func _step(_dt: float) -> void:
	pass


## On the easel, while may() says no.
func why() -> String:
	return "Wet paint"


func _hello() -> Array:
	return []


func _bye() -> Array:
	return []


static func key(action: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


## Sets the stage and puts its shots on the end of `shots`, which are already running: one scene, from the easel
## to the last look at it.
func begin(shots: Array) -> void:
	state = BUSY
	done_ = false
	well = 0.0
	t = 0.0
	_at = Transform3D(Basis(Vector3.UP, float(imp.get("YAW"))), player.global_position)
	_set = Node3D.new()
	add_child(_set)
	_rig = Node3D.new()
	_aim = Node3D.new()
	_set.add_child(_rig)
	_set.add_child(_aim)
	smash = SmashScript.new()
	_set.add_child(smash)
	smash.call("setup", func(x: float, z: float) -> float: return ground(x, z))
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 16.0
		p.max_distance = 120.0
		if AudioServer.get_bus_index(&"Effects") >= 0:
			p.bus = &"Effects"
		_set.add_child(p)
		_pool.append(p)
	for f in ResourceLoader.list_directory(SND):
		if f.ends_with(".wav"):
			_wav(f.get_basename())
	_lay()
	shots.append_array(_hello())
	shots.append({"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": fov,
		"dof_amount": 0.0, "caption": keys(),
		"until": func() -> bool:
			if done_ and state == PLAY:
				state = BUSY
				_tune_down()
				Cinematic.shared(get_tree()).line("")
				shots.append_array(_bye())
			return done_,
		"call": func() -> void:
			state = PLAY
			_tune_on()})


## The scene is over. True if you did it.
func finish() -> bool:
	state = OFF
	player.visible = true
	_strike()
	mayor = null
	_pool.clear()
	_tune = null
	smash = null
	_set.queue_free()
	_set = null
	var b := _back()
	ranch.call("_place_player", b.origin, b.basis.get_euler().y)
	return done_


## Where you are afterwards.
func _back() -> Transform3D:
	return _at


func _process(delta: float) -> void:
	if state != PLAY or done_:
		return
	var dt := minf(delta, 0.05)
	t += dt
	_step(dt)


# --- for all of them ---------------------------------------------------------------------------------------

func ground(x: float, z: float) -> float:
	return (ranch.call("_ground_point", Vector3(x, 0, z)) as Vector3).y


func g(p: Vector3) -> Vector3:
	return Vector3(p.x, ground(p.x, p.z) + p.y, p.z)


## What the Mayor has brought keeps its color, however gray it gets round it (shaders/gray.gdshaderinc). What you
## break does not.
const BRIGHT: Array[StringName] = [&"imp_ball", &"imp_link", &"imp_crane", &"imp_easel", &"imp_flap", &"imp_nibbler", &"imp_price", &"imp_bow_big", &"imp_ring", &"imp_ring_top", &"imp_base", &"imp_hook", &"imp_bottle", &"imp_pump", &"imp_line", &"imp_shelf", &"imp_cart", &"color_jar"]
static var _bright := {}


static func bright(n: Node3D) -> Node3D:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as ShaderMaterial
			if was == null:
				continue
			if not _bright.has(was):
				var own := was.duplicate() as ShaderMaterial
				own.set_shader_parameter(&"keeps_color", true)
				if was.next_pass is ShaderMaterial:
					own.next_pass = was.next_pass.duplicate()
					(own.next_pass as ShaderMaterial).set_shader_parameter(&"keeps_color", true)
				_bright[was] = own
			m.set_surface_override_material(i, _bright[was])
	return n


func prop(which: StringName, at: Vector3, yaw := 0.0, size := 1.0, on: Node3D = null) -> Node3D:
	var n := GameProps.make(which)
	if which in BRIGHT:
		bright(n)
	(on if on != null else _set).add_child(n)
	n.global_position = at
	n.global_rotation = Vector3(0, yaw, 0)
	n.scale = Vector3.ONE * size
	return n


## tools/synth/improve_sfx.py
func snd(file: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if _pool.is_empty():
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _wav(file)
	p.volume_db = db
	p.pitch_scale = pitch
	p.global_position = at
	p.play()


static var _wavs := {}


static func _wav(file: String) -> AudioStream:
	if not _wavs.has(file):
		_wavs[file] = load(file if file.begins_with("res://") else SND + file + ".wav")
	return _wavs[file]


## One that goes on until it is freed.
func hum(file: String, on: Node3D, db := -6.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s := (_wav(file) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(round(s.get_length() * s.mix_rate))
	p.stream = s
	p.volume_db = db
	p.unit_size = 14.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	on.add_child(p)
	p.play()
	return p


func _tune_on() -> void:
	_tune = AudioStreamPlayer.new()
	var s := load(SND + "tune.ogg") as AudioStreamOggVorbis
	s.loop = true
	_tune.stream = s
	_tune.volume_db = -9.0
	if AudioServer.get_bus_index(&"Music") >= 0:
		_tune.bus = &"Music"
	_set.add_child(_tune)
	_tune.play()


func _tune_down(secs := 0.6) -> void:
	if _tune != null and is_instance_valid(_tune):
		_tune.create_tween().tween_property(_tune, "volume_db", -60.0, secs)


func kick(amount: float) -> void:
	Cinematic.shared(get_tree()).kick(amount)


func pressed(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)


## -1 to 1: left and right.
func side() -> float:
	return Input.get_axis(&"move_left", &"move_right")


func after(secs: float, f: Callable) -> void:
	_set.create_tween().tween_callback(f).set_delay(secs)


## The Mayor, looking at `to`.
func she(at: Vector3, to: Vector3) -> void:
	mayor = MayorIntroScript.make_mayor(_set, at, null)
	mayor.set_physics_process(false)
	mayor.global_position = at
	turn_her(to)
	MayorIntroScript.wear(mayor, &"happy")


func turn_her(to: Vector3) -> void:
	turn_npc(mayor, to)


static func turn_npc(n: Npc, to: Vector3) -> void:
	var d := to - n.global_position
	var v := n.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		n.rotation.y = 0.0
		v.rotation.y = atan2(-d.x, -d.z)
	n.set("_yaw", atan2(-d.x, -d.z))


## Tumble, gladly. Null if she is not here any more.
func tumble(at: Vector3, to: Vector3) -> Npc:
	if bool(imp.call("has", "tumble_gone")):
		return null
	var n: Npc = MayorIntroScript.NpcScript.new()
	n.name = "Npc_tumble"
	_set.add_child(n)
	n.remove_from_group(MayorIntroScript.NpcScript.GROUP)
	n.setup(load("res://data/characters/tumble.tres") as CharacterDef)
	n.character_id = &"tumble"
	n.set_physics_process(false)
	n.global_position = at
	turn_npc(n, to)
	MayorIntroScript.wear(n, &"happy")
	return n

func her_face() -> Vector3:
	return mayor.global_position + Vector3(0, 1.45, 0)


## In the bottom bar, in a scene.
func says(text: String, secs := 0.0) -> void:
	var f := func() -> void:
		var cin := Cinematic.shared(get_tree())
		cin.line(text, &"mayor")
		BarkScript.narrate(cin, &"mayor", text)
	if secs > 0.0:
		after(secs, f)
	else:
		f.call()


## Over her head, while you work.
func calls(text: String, secs := 2.0) -> void:
	if mayor != null and is_instance_valid(mayor):
		BarkScript.pop(mayor, text, secs, &"mayor")
		mayor.act(&"happy", &"nod")


## One clip of the player's own.
func you(clip: StringName) -> void:
	var a := player.get_node_or_null(^"Visuals")
	for p: AnimationPlayer in a.find_children("*", "AnimationPlayer", true, false):
		if p.has_animation(clip):
			p.play(clip, 0.15)


## You, put somewhere, facing `yaw` (0 looks to -z).
func put_you(at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	var v := player.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		v.global_rotation = Vector3(0, yaw, 0)
	player.reset_physics_interpolation()


## Two colors of somepony: coat and mane.
static func colors_of(who: String) -> Array[Color]:
	var c: Array = RecitalScript.COLORS.get(who, ["ffb13d", "ffffff"])
	return [Color(str(c[0])), Color(str(c[1]))]


## Other stories' things that would stand in the picture, away while it is on. false brings back what was there.
func clear(ids: Array[StringName], on: bool) -> void:
	for id_ in ids:
		var it: Variant = ranch.get(id_)
		if not is_instance_valid(it):
			continue
		var n := it as Node3D
		if on and n.visible:
			n.visible = false
			_away.append(n)
	if not on:
		for n in _away:
			if is_instance_valid(n):
				n.visible = true
		_away.clear()


var _away: Array[Node3D] = []


## A solid box in the world, for what stays.
static func solid(on: Node3D, at: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	on.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = yaw
	return b
