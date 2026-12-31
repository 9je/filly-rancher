extends Node3D
## What a story in Las Pegasus is told with (world/vegas_story.gd): what is remembered, the lens, a film, a word, a sound.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")

const SOUNDS := "res://assets/audio/scenes/vegas/"

var place: Node3D
var ranch: Node3D
var player: CharacterBody3D
var _cam: Camera3D
var _music: AudioStreamPlayer
var _timers: Array[Tween] = []
var _worn: Array[StringName] = []
var _doubles: Array = []


# --- what is remembered ---------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state") if ranch != null else null
	return gs.get("story") if gs != null else null


func flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func set_flag(id: String) -> void:
	if _story() != null:
		_story().call("set_flag", id)


func val(id: String, other: Variant = 0) -> Variant:
	return _story().call("get_var", id, other) if _story() != null else other


func set_val(id: String, v: Variant) -> void:
	if _story() != null:
		_story().call("set_var", id, v)


## (Or lost on the big night: she stood by her balloon the next day.)
func is_sent(id: StringName) -> bool:
	return preload("res://encounters/stage_actor.gd").is_gone(ranch, id)


func is_yours(id: StringName) -> bool:
	return (ranch.call("_owned_named_ids") as Array).any(func(s: Variant) -> bool: return StringName(str(s)) == id)


func bits() -> int:
	return int((ranch.get("_economy") as Object).get("bits"))


func pay(n: int) -> bool:
	return bool((ranch.get("_economy") as Object).call("spend", n))


func grant(n: int) -> void:
	(ranch.get("_economy") as Object).call("grant", n)
	hint("+%d bits" % n)


# --- who is where ---------------------------------------------------------------------------------

func at(x: float, z: float, up := 0.0) -> Vector3:
	return place.call("at", x, z, up)


func here() -> Vector2:
	return place.call("here")


func near(x: float, z: float) -> float:
	return here().distance_to(Vector2(x, z))


func put(a: StageActor, x: float, z: float, tx: float, tz: float, clip := &"idle") -> void:
	if a == null:
		return
	a.stop()
	a.visible = true
	a.global_position = at(x, z)
	a.face(at(tx, tz))
	a.clip(clip, 0.0)


func you(x: float, z: float, tx: float, tz: float) -> void:
	var p := at(x, z, 0.04)
	ranch.call("_place_player", p, yaw_to(p, at(tx, tz)))


## The one in the pen, while she is out here.
func away(id: StringName) -> void:
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != id or p.is_stock():
			continue
		_doubles.append([p])
		StageActor.put_away(p)


func back() -> void:
	for e: Array in _doubles:
		if is_instance_valid(e[0]):
			StageActor.bring_back(e[0])
	_doubles.clear()


static func turn(n: Node3D, to: Vector3, k: float) -> void:
	var d := to - n.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), k)


static func yaw_to(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))


# --- you ------------------------------------------------------------------------------------------

func visuals() -> Node3D:
	return player.get_node(^"Visuals")


func your_body() -> Node3D:
	for c in visuals().get_children():
		if c is Node3D and c.get_node_or_null(^"AnimationPlayer") != null:
			return c
	return null


func your_clip(clip: StringName, speed := 1.0) -> void:
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.has_animation(clip):
		an.speed_scale = speed
		if an.current_animation != clip:
			an.play(clip, 0.1)


func your_face(id: StringName, secs := 2.6) -> void:
	var b := your_body()
	if b != null:
		PonyActing.attach(b).express(id)
		if secs > 0.0:
			after(secs, func() -> void: PonyActing.attach(b).express(&"neutral"))


func eyes() -> Vector3:
	return visuals().global_transform * Folk.point(your_body(), "eyes")


func _own_things(on: bool) -> void:
	for mine: String in ["Accessory", "HerSaddlebags"]:
		var own := Folk.skeleton(your_body()).get_node_or_null(mine) as Node3D
		if own != null:
			own.visible = on


func wear(id: StringName, color := Color.WHITE) -> Node3D:
	if your_body() == null or id in _worn:
		return null
	_own_things(false)
	_worn.append(id)
	return Folk.put_on(your_body(), id, color)


func undress() -> void:
	if your_body() == null:
		return
	for id in _worn:
		Folk.take_off(your_body(), id)
	_worn.clear()
	_own_things(true)


## You are held: a game moves you itself.
func hold_you(on: bool) -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = not on
	player.set_physics_process(not on)
	player.velocity = Vector3.ZERO
	if on:
		your_clip(&"idle")
		return
	your_clip(&"idle")
	var b := your_body()
	if b != null:
		b.transform = Transform3D(Basis.from_scale(b.scale), Vector3.ZERO)
	visuals().position = Vector3.ZERO
	visuals().rotation = Vector3(0, visuals().rotation.y, 0)
	player.call("reset_tick_blend")
	player.call("swallow_jump")


## Set down somewhere in the middle of a game, whichever way up.
func carry(x: Transform3D) -> void:
	player.global_position = x.origin
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	visuals().global_basis = x.basis


func pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action) and not Cinematic.is_playing()


# --- the picture ----------------------------------------------------------------------------------

func lens(from: Vector3, look: Vector3, fov: float, up := Vector3.UP) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_cam.near = 0.1
		_cam.far = 900.0
		add_child(_cam)
	_cam.global_position = from
	_cam.look_at(look, up)
	_cam.fov = fov
	if not _cam.current and not Cinematic.is_playing():
		_cam.make_current()


func no_lens() -> void:
	if _cam == null:
		return
	var rig := ranch.get("_rig") as Node
	if _cam.current and rig != null:
		(rig.call("get_camera") as Camera3D).make_current()
	_cam.queue_free()
	_cam = null


var _last := Transform3D()
var _last_fov := 50.0
func _process(_delta: float) -> void:
	if player != null and Cinematic.is_playing():
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_last = cam.global_transform
			_last_fov = cam.fov


## hold: another film or a game comes straight after, so the picture stays where it is till then.
func film(shots: Array, hold := false) -> void:
	for s: Dictionary in shots:
		s["dof_amount"] = s.get("dof_amount", 0.0)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if hold:
		lens(_last.origin, _last.origin - _last.basis.z, _last_fov)
	else:
		no_lens()
	for t in _timers:
		if t.is_valid():
			t.kill()
	_timers.clear()
	if hold:
		await get_tree().process_frame


func face_shot(who: StageActor, side: float, back_: float, time: float, call: Callable, fov := 36.0, up := 0.06) -> Dictionary:
	var first := [false]
	return {"time": time, "fov": fov, "dof": "look", "ease": "hold", "setup": func() -> Dictionary:
		if not first[0]:
			first[0] = true
			call.call()
		var f := who.face_point()
		var b := Basis(Vector3.UP, who.global_rotation.y + PI)
		return {"from": f + b * Vector3(side, up, back_), "look": f + b * Vector3(side * -0.06, 0.05, 0)}}


func your_shot(side: float, back_: float, time: float, call: Callable, fov := 38.0) -> Dictionary:
	return {"with_you": true, "time": time, "fov": fov, "ease": "hold", "setup": func() -> Dictionary:
		call.call()
		var p := eyes()
		var b := Basis(Vector3.UP, visuals().global_rotation.y + PI)
		return {"from": p + b * Vector3(side, 0.1, back_), "look": p + Vector3(0, 0.05, 0)}}


# --- a word, a sound --------------------------------------------------------------------------------

## assets/audio/voice/proof/<id>/vegas_<take>.wav; a caption until there is one.
func say(who: StageActor, take: String, text: String) -> void:
	who.speak("%s/vegas_%s" % [who.id, take], text, Cinematic.shared(get_tree()))


func bark(who: Node3D, text: String, secs := 3.0) -> void:
	if who == null or not who.visible:
		return
	if who is StageActor:
		Bark.pop(who, text, secs, (who as StageActor).id)
		(who as StageActor).acting.say_line(StageActor._quiet_envelope(text))
	else:
		Bark.pop(who, text, secs)


func hint(text: String) -> void:
	ranch.call("_toast", text)


func after(s: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(s)
	tw.tween_callback(f)
	_timers.append(tw)


func secs(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


var _dipped := false
func quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func play(id: String, db := -6.0) -> void:
	if _music == null:
		_music = AudioStreamPlayer.new()
		_music.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
		add_child(_music)
	# (What is going quiet for the last one would take this one down with it.)
	if _hushing != null:
		_hushing.kill()
		_hushing = null
	if _music.playing and _music.has_meta(&"id") and _music.get_meta(&"id") == id:
		_music.volume_db = db
		return
	_music.set_meta(&"id", id)
	var s := load(SOUNDS + id + ".ogg") as AudioStreamOggVorbis
	s.loop = true
	_music.stream = s
	_music.pitch_scale = 1.0
	_music.volume_db = db
	_music.play()


var _hushing: Tween
func hush(secs_ := 1.2) -> void:
	if _music != null and _music.playing:
		if _hushing != null:
			_hushing.kill()
		_hushing = _music.create_tween()
		_hushing.tween_property(_music, "volume_db", -40.0, secs_)
		_hushing.tween_callback(_music.stop)


func snd(id: String, at_: Vector3, db := 0.0, reach := 9.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = load(SOUNDS + id + ".wav")
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at_
	p.finished.connect(p.queue_free)
	p.play()
	return p


## One that goes on until it is freed.
func loop(id: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(SOUNDS + id + ".wav")
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.play)
	p.play()
	return p
