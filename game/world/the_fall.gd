extends Node3D
## SUNNY ACRES COMES DOWN (docs/ENDING.md): the end of the saving route, once you are out of the door (last_night.gd).
##
## The machine does not stop swallowing at its own walls. The house goes in after it, chimney and roof and all, till
## there is the front with the door in it and the sun over the door: the picture that was on every tag, and nothing
## behind it. Then it all comes up again at once: the color, over the whole valley; the tags, hundreds, far more than
## you ever sent; and last the ones who are only color now. They run out past you in the rainbow Rainbow Dash
## showed you, stop, look, and go up. The sun falls off the wall and lies at your hooves the wrong way up.
## In the morning there are those you still have. The names go by.
##
## WHAT STAYS (stay()): the front on its props, the sun in the grass, a few tags. Open House (open_house.gd) is held at
## that very door from then on.

const Chop := preload("res://world/chop.gd")
const GameProps := preload("res://world/game_props.gd")
const Smash := preload("res://world/smash.gd")
const Herd := preload("res://world/herd.gd")
const Shift := preload("res://world/last_shift.gd")
const Works := preload("res://world/rainbow_factory.gd")
const RecitalScript := preload("res://world/recital.gd")
const Credits := preload("res://ui/end_credits.gd")

## How much of the house, from the door back, is only a front (metres, in its own measure).
const FRONT := 1.05
const TAGS := 170
const TAGS_STAY := 26
## Where the sun ends up, by the door: x, z.
const SUN_LIES := Vector2(3.3, 7.6)
const SUN_R := 1.3
const YOU := Vector2(1.5, 10.2)
const MOST_PALS := 9

var night: Node3D
var ranch: Node3D
var player: CharacterBody3D
var _house: Node3D
var _d := Transform3D.IDENTITY
var _bits := {}
var _front: Node3D
var _sun: Node3D
var _tags: MultiMesh
var _tag_way: Array = []
var _dust: Node3D
var _band: MeshInstance3D
var _band_len := 1.0
var _runners: Array = []
var _set: Node3D
var _pals: Array[StageActor] = []


func setup(night_: Node3D) -> void:
	name = "TheFall"
	# (Its parent hangs on a wall in the barn.)
	top_level = true
	global_transform = Transform3D.IDENTITY
	night = night_
	ranch = night.get("ranch")
	player = night.get("player")
	_house = ranch.get_node(^"Buildings/Depot") as Node3D
	_d = (ranch.call("first_sight") as Node3D).call("_door")


## By the door: x to its right as it looks at you, z out of it, y over the lawn there.
func _at(x: float, y: float, z: float) -> Vector3:
	var p := _d * Vector3(x, 0, z)
	return Vector3(p.x, float(ranch.call("_ground_point", p).y) + y, p.z)


## The same, by the step's own height: the house does not follow the lawn.
func _by(x: float, y: float, z: float) -> Vector3:
	return _d * Vector3(x, y, z)


func _later(secs: float, f: Callable) -> void:
	Cinematic.cue(self).tween_callback(f).set_delay(secs)


func _snd(path: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/scenes/%s" % path)
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


# --- what stays ---------------------------------------------------------------------------------------------

## The front, and what is not there any more. Safe to ask twice.
func stay() -> void:
	_take_apart()
	for k: Variant in _bits:
		if k is not String:
			(_bits[k] as Node3D).visible = false
	_back_gone()
	_sun_lies()
	_lay_tags(TAGS_STAY)


## Its walls and the back of it: you can walk round and see what it was.
func _back_gone() -> void:
	for c: Node in _house.get_children():
		if c is CollisionShape3D and String(c.name) in ["WallBackCol", "WallLeftCol", "WallRightCol", "RoofLeftCol", "RoofRightCol"]:
			(c as CollisionShape3D).set_deferred(&"disabled", true)
	# (building.gd throws out whoever stands in a house. There is no house.)
	_house.set("_walls_rect", Rect2(-9000, -9000, 0.1, 0.1))
	var back := ranch.get("_sunny_back") as Node3D
	if back == null:
		return
	for n: Node in back.get_children():
		if n is StaticBody3D:
			for c: Node in n.get_children():
				(c as CollisionShape3D).set_deferred(&"disabled", true)
		elif n is Node3D:
			(n as Node3D).visible = false
	# What held the front up holds it up.
	var props := GameProps.make(&"sunny_back")
	add_child(props)
	for m: Node in props.get_children():
		if m is Node3D:
			(m as Node3D).visible = String(m.name).begins_with("Timber")
	# (Against the wall that is left, and not where the back wall was.)
	props.global_transform = back.global_transform.translated_local(Vector3(0, 0, -(2.62 + FRONT) + 0.35))


## The model in pieces: "front", and the rest by where they are.
func _take_apart() -> void:
	if not _bits.is_empty():
		return
	_front = Node3D.new()
	add_child(_front)
	var model: Node3D = null
	for m: Node in _house.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).ends_with("_smd"):
			model = m as Node3D
	if model == null:
		# (No models on this machine.)
		_bits = {"none": Node3D.new()}
		add_child(_bits["none"])
		return
	var holder := model.get_parent() as Node3D
	if holder == _house:
		holder = model
	_bits = Chop.cut(holder, _house, _front, func(p: Vector3) -> Variant:
		if p.z > FRONT:
			return "front"
		return Vector3i(floori(p.x / 2.6), floori(p.y / 2.9), 0))
	holder.visible = false


func _sun_node() -> Node3D:
	if _sun == null:
		var was := _house.get_node_or_null(^"AcresSun") as Node3D
		_sun = GameProps.make(&"acres_sun")
		add_child(_sun)
		_sun.scale = Vector3.ONE * 1.35
		if was != null:
			_sun.global_transform = was.global_transform
			was.name = "AcresSunDown"
			was.queue_free()
		else:
			_sun.global_position = _by(0, 6.45, 0.22)
	return _sun


## On its back in the grass, and the wrong way up for whoever comes to the door.
func _sun_lies() -> void:
	var s := _sun_node()
	s.global_transform = Transform3D(_lying(), _at(SUN_LIES.x, 0.1, SUN_LIES.y)).scaled_local(Vector3.ONE * 1.35)


func _lying() -> Basis:
	# Its face up, the top of its head toward you.
	var up := (_d.basis.z + _d.basis.x * 0.25).normalized()
	return Basis(up.cross(Vector3.UP).normalized(), up, Vector3.UP)


func _make_tags(many: int) -> void:
	var n := GameProps.make(&"sun_tag")
	var src := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_tags = MultiMesh.new()
	_tags.transform_format = MultiMesh.TRANSFORM_3D
	_tags.mesh = src.mesh
	_tags.instance_count = many
	var node := MultiMeshInstance3D.new()
	node.name = "Tags"
	node.multimesh = _tags
	node.material_override = src.get_active_material(0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 120, 400))
	# (Its own reach, or render_budget.gd gives it one from the middle of the world.)
	node.visibility_range_end = 900.0
	add_child(node)
	n.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_tag_way = []
	for i in many:
		# Thick by the door, thin toward the road; not on the sun, nor under you.
		var a := rng.randf_range(-1.25, 1.25)
		var r := 3.0 + 15.0 * pow(rng.randf(), 1.4)
		var x := sin(a) * r
		var z := cos(a) * r + 1.0
		if Vector2(x, z).distance_to(SUN_LIES) < 1.9 or Vector2(x, z).distance_to(YOU) < 1.0:
			x -= 3.4
		var flat := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5 + rng.randf_range(-0.1, 0.1))
		_tag_way.append([_at(x, 0.07 + 0.012 * (i % 5), z), flat, rng.randf_range(0.0, 1.7), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0.4).normalized(), rng.randf_range(4.0, 9.0), rng.randf_range(9.0, 15.0)])


func _lay_tags(many: int) -> void:
	if _tags == null:
		_make_tags(many)
	_tags.visible_instance_count = mini(many, _tags.instance_count)
	_tags_at(99.0)


const FALLS := 2.6
func _tags_at(t: float) -> void:
	var from := _by(0, 7.0, -2.0)
	for i in _tags.instance_count:
		var w: Array = _tag_way[i]
		var k := clampf((t - float(w[2])) / FALLS, 0.0, 1.0)
		var to: Vector3 = w[0]
		var p := from.lerp(to, k) + Vector3(0, float(w[5]) * 4.0 * k * (1.0 - k), 0)
		var left := (1.0 - k) * FALLS
		var b := (w[1] as Basis) * Basis(w[3], left * float(w[4]))
		_tags.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * (1.25 if k > 0.0 else 0.001)), p))


# --- the film ------------------------------------------------------------------------------------------------

## Who is out there with you: those who went in with you, then those you brought out, then who is still in your pens.
func pals() -> Array[StringName]:
	var out: Array[StringName] = []
	var board: Node3D = night.get("board")
	for c: Dictionary in Shift.CREW:
		if not bool(board.call("sent", c.pony)):
			out.append(c.pony)
	for v: Variant in _var("heist_out", []):
		if not out.has(StringName(String(v))):
			out.append(StringName(String(v)))
	for v: Variant in ranch.call("_owned_named_ids"):
		if not out.has(StringName(String(v))):
			out.append(StringName(String(v)))
	return out.filter(func(i: StringName) -> bool: return not bool(board.call("sent", i)) and Shift.coat_of(i) != Color.BLACK).slice(0, MOST_PALS)


func _var(k: String, d: Variant) -> Variant:
	return (ranch.call("get_story") as Object).call("get_var", k, d)


## Round you, on the lawn: your own side of it, and not in front of the door.
static func place(i: int) -> Vector2:
	return [Vector2(3.0, 11.0), Vector2(-0.4, 11.6), Vector2(4.4, 12.6), Vector2(1.4, 12.9), Vector2(-1.9, 13.0), Vector2(5.9, 11.2),
		Vector2(2.9, 14.4), Vector2(-0.4, 14.6), Vector2(5.6, 14.3)][i]


func _stand_pals() -> void:
	var ids := pals()
	for i in ids.size():
		var p := place(i)
		while not StageActor.may_stand(ids[i]):
			await get_tree().process_frame
		var a := StageActor.spawn(_set, ids[i], _at(p.x, 0, p.y))
		a.face(_at(0, 0, 0))
		a.clip(&"idle")
		a.express(&"oh", 0.0)
		_pals.append(a)
		await get_tree().process_frame


func _here() -> Array:
	return _pals.filter(func(a: Variant) -> bool: return is_instance_valid(a))


func _you(clip: StringName, to: Vector3) -> void:
	var y := player.global_position
	(ranch as Node).call("_place_player", player.global_position, atan2(-(to.x - y.x), -(to.z - y.z)))
	var an := player.call("get_animation_player") as AnimationPlayer
	if an != null and an.has_animation(clip):
		an.process_mode = Node.PROCESS_MODE_ALWAYS
		an.speed_scale = 1.0
		an.play(clip, 0.1)


## All of it. `lost`: [coat, mane] of everypony the machine had because of you; strangers if it had none.
func run(lost: Array) -> void:
	_set = Node3D.new()
	add_child(_set)
	_take_apart()
	_sun_node()
	_make_tags(TAGS)
	_tags_at(0.0)
	_dust = Smash.new()
	_set.add_child(_dust)
	_dust.call("setup", func(x: float, z: float) -> float: return ranch.call("_ground_point", Vector3(x, 0, z)).y)
	_dust.call("kind", &"straw", &"imp_bit_straw", Color("e8c95a"))
	_dust.call("kind", &"board", &"imp_bit_plank", Color("7b5a52"))
	_make_band(lost)
	var you := _at(YOU.x, 0.05, YOU.y)
	player.visible = true
	ranch.call("_place_player", you, 0.0)
	_you(&"idle", _at(0, 0, 0))
	await _stand_pals()
	var aside := StageActor.clear_set(ranch, _at(0, 0, 8.0), 34.0)
	var spike := _spike()
	var spike_was: Array = []
	if spike != null:
		spike_was = [spike.global_transform, spike.get("staged")]
		spike.set("staged", true)
	var signs := _signs_down(0.0)
	_guards_off()
	var cin := Cinematic.shared(get_tree())
	ranch.call("_music_dip", true)
	night.call("_dark", false, 0.4)
	await cin.play([_shot_out(), _shot_sun(), _shot_goes_in(), _shot_front(), _shot_all_of_it(), _shot_valley(), _shot_tags(), _shot_run(), _shot_stop(), _shot_up(), _shot_sun_falls()],
		{"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	_signs_up(signs)
	if spike != null:
		spike.global_transform = spike_was[0]
		spike.set("staged", spike_was[1])
		spike.visible = true
	await night.call("_dark", true, 0.05)
	_settle()


## Nopony guards what is not there any more (job_lantern.gd walks them round the house at night).
func _guards_off() -> void:
	var board: Variant = night.get("board")
	if is_instance_valid(board) and is_instance_valid(board.get("lantern_job")):
		board.get("lantern_job").call("strike")
	if ranch.get("_late_cart") != null:
		(ranch.get("_late_cart") as Node).call("off_tonight", int((ranch.get("_world") as Object).call("cycle_index")))


## The signposts on the lawn stand in front of every lens there is.
func _signs_down(from: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in ranch.get_children():
		if n is Node3D and String(n.name).begins_with("Sign") and (n as Node3D).visible:
			var far := (n as Node3D).global_position.distance_to(_d.origin)
			if far >= from and far < 40.0:
				out.append(n)
				n.visible = false
	return out


func _signs_up(signs: Array[Node3D]) -> void:
	for n: Variant in signs:
		if is_instance_valid(n):
			n.visible = true


## Skipped or not: how it is from now on.
func _settle() -> void:
	(_dust as Node).queue_free()
	_dust = null
	_band.queue_free()
	_band = null
	stay()
	(ranch.call("gray_valley") as Node).call("color_ring", Vector4.ZERO)
	ranch.call("_music_dip", false)


## Out of the door, all of you.
func _shot_out() -> Dictionary:
	# (From behind where they stop. The lens stood on Derpy's own place, and she ran into it.)
	return {"from": _at(2.4, 1.1, 17.2), "to": _at(2.2, 1.4, 18.8), "look": _at(0.5, 1.7, 1.0), "look_to": _at(0.8, 1.7, 4.0), "time": 3.4, "fov": 52.0, "as_framed": true, "sets": false, "with_you": true,
		"call": func() -> void:
			var fs := ranch.call("first_sight") as Node3D
			fs.call("_shine", true)
			_snd("improve/crash.wav", -4.0, 1.3)
			Cinematic.shared(get_tree()).kick(0.2)
			_dust.call("dust", _by(0, 0.8, 0.6), 1.2)
			var all: Array = _here()
			for i in all.size():
				var a: StageActor = all[i]
				var p := place(i)
				a.global_position = _by(0.35 * (1 if i % 2 == 0 else -1), 0.05, -0.8)
				a.visible = false
				_later(0.16 * i, func() -> void:
					a.visible = true
					a.clip(&"gallop")
					a.face(_at(p.x, 0, p.y)))
				Cinematic.cue(self).tween_property(a, "global_position", _at(p.x, 0, p.y), 1.5).set_delay(0.16 * i)
				_later(1.5 + 0.16 * i, func() -> void:
					a.clip(&"idle")
					a.face(_at(0, 0, 0)))
			var you := _at(YOU.x, 0.05, YOU.y)
			player.visible = false
			var late := 0.16 * all.size() + 0.25
			_later(late, func() -> void:
				player.visible = true
				_you(&"gallop", _at(YOU.x, 0, YOU.y)))
			var from := _by(0, 0.05, -0.8)
			Cinematic.cue(self).tween_method(func(k: float) -> void:
				if k > 0.0:
					player.global_position = from.lerp(you, k), 0.0, 1.0, 1.5).set_delay(late)}


## Where everypony is, whatever became of the shot before.
func _all_there(seen: bool) -> void:
	var all: Array = _here()
	for i in all.size():
		var p := place(i)
		all[i].global_position = _at(p.x, 0, p.y)
		all[i].clip(&"idle")
		all[i].face(_at(0, 0, 0))
		all[i].visible = seen
	ranch.call("_place_player", _at(YOU.x, 0.05, YOU.y), 0.0)
	_you(&"idle", _at(0, 0, 0))
	player.visible = seen
	if _spike() != null:
		_spike().global_position = _at(-1.9, 0, 9.9)
		_spike().rotation.y = atan2(_d.origin.x - _spike().global_position.x, _d.origin.z - _spike().global_position.z)
		_spike().visible = seen


## His plan.
func _spike() -> Node3D:
	var s: Variant = ranch.get("spike")
	return s if s is Node3D and is_instance_valid(s) else null


## The first picture of this place there was (encounters/scenes/mayor_intro.gd, its third shot): the same lens, the same
## way in, the same five notes. Only it is night, and somepony is still chewing.
func _shot_sun() -> Dictionary:
	return {"from": _at(-4.0, 3.4, 13.0), "to": _at(-1.4, 3.6, 8.6), "look": _at(0, 2.2, 0), "look_to": _by(0, 5.6, 0), "time": 5.0, "fov": 46.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			(ranch.call("first_sight") as Node3D).call("_shine", false)
			_all_there(false)
			_later(0.5, func() -> void: SceneSound.play(ranch, &"acres_low", 2.0))
			_later(3.3, func() -> void:
				_snd("improve/groan.wav", 2.0, 0.7)
				Cinematic.shared(get_tree()).kick(0.12)
				var tw := _sun.create_tween()
				for i in 8:
					tw.tween_property(_sun, "rotation:z", 0.09 * (1.0 if i % 2 == 0 else -1.0), 0.09)
				tw.tween_property(_sun, "rotation:z", 0.0, 0.08))}


## From its corner, where you can see that it has a back. Then it has none.
func _shot_goes_in() -> Dictionary:
	return {"from": _at(-14.5, 2.4, 8.0), "to": _at(-17.0, 2.9, 5.0), "look": _by(0.4, 6.2, -1.6), "look_to": _by(0.4, 5.2, -1.4), "time": 6.4, "fov": 50.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			var hole := _by(0.0, 0.2, -3.6)
			var back := ranch.get("_sunny_back") as Node3D
			_snd("rainboom/burn.wav", -6.0, 0.6)
			SceneSound.play(ranch, &"fall_whistle", -8.0, 0.6)
			# The back of it first, and the chimney over it like a straw.
			if back != null:
				for n: Node in back.get_children():
					if n is GPUParticles3D or n is OmniLight3D:
						(n as Node3D).visible = false
					elif n is Node3D and n is not StaticBody3D and (n as Node3D).global_position.distance_to(_house.global_position) < 14.0:
						_swallow(n, hole, 0.5 if String(n.name).contains("tack") else 0.2, 1.5)
			var keys := _bits.keys().filter(func(k: Variant) -> bool: return k is Vector3i)
			# From the ends in, and from the top down.
			keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y * 2 + absi(a.x) > b.y * 2 + absi(b.x))
			for i in keys.size():
				var wait := 1.2 + 3.2 * float(i) / maxf(1.0, keys.size())
				_swallow(_bits[keys[i]], hole, wait, 0.8)
				_later(wait + 0.1, func() -> void:
					if i % 2 == 0:
						_snd("improve/crack_%d.wav" % (1 + i / 2 % 4), -2.0, 0.85)
						Cinematic.shared(get_tree()).kick(0.08)
					_dust.call("dust", _bits[keys[i]].global_position, 1.2)
					_dust.call("burst", &"straw", _bits[keys[i]].global_position, 5, (hole - _bits[keys[i]].global_position) * 0.9, 2.0, 1.3))
			_later(5.0, func() -> void:
				_snd("improve/gulp.wav", 4.0, 0.7)
				Cinematic.shared(get_tree()).kick(0.2))}


func _swallow(n: Node3D, into: Vector3, wait: float, secs: float) -> void:
	var tw := Cinematic.cue(self)
	var was := n.global_transform
	tw.tween_interval(wait)
	# It holds on a moment.
	tw.tween_method(func(k: float) -> void: n.global_transform = Transform3D(Basis(_d.basis.x, 0.05 * sin(k * 40.0) * k) * was.basis, was.origin + Vector3(0, 0.12 * k, 0)), 0.0, 1.0, 0.28)
	tw.tween_method(func(k: float) -> void:
		var p := was.origin.lerp(into, k * k)
		var b := Basis((_d.basis.x + _d.basis.z * 0.4).normalized(), -2.6 * k * k) * was.basis
		n.global_transform = Transform3D(b.scaled(Vector3.ONE * maxf(0.02, 1.0 - k * k * 0.94)), p), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void: n.visible = false)


## The front, and through its windows the stars. It is still smiling.
func _shot_front() -> Dictionary:
	return {"from": _at(-6.5, 1.5, 11.5), "to": _at(-6.2, 1.5, 11.0), "look": _by(0.2, 4.2, 0), "time": 3.4, "fov": 54.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			for k: Variant in _bits:
				if k is not String:
					(_bits[k] as Node3D).visible = false
			_later(1.3, func() -> void: _snd("improve/ding.wav", -8.0, 0.8))
			_later(2.5, func() -> void: _snd("improve/groan.wav", 0.0, 1.5))}


## Everything it ever had.
func _shot_all_of_it() -> Dictionary:
	return {"from": _at(5.0, 1.3, 17.0), "to": _at(5.6, 1.5, 19.6), "look": _by(-0.4, 7.0, 0), "look_to": _by(-0.4, 11.0, 0), "time": 5.4, "fov": 72.0, "as_framed": true, "sets": false, "flash": 0.5,
		"call": func() -> void:
			_all_there(true)
			_snd("rainboom/boom.ogg", 0.0)
			Cinematic.shared(get_tree()).kick(0.6)
			var bow := night.get("_bow") as MeshInstance3D
			_column()
			_later(0.9, func() -> void:
				bow.visible = true
				night.call("_unroll", bow, 2.6))
			night.call("_fountain", _by(0, 3.0, -2.5))
			for i in 3:
				_dust.call("dust", _by(-4.0 + 4.0 * i, 1.0, -2.5), 2.2, Works.COLORS[i * 2])
			(ranch.call("pump") as Node).call("free_it")
			_later(0.7, func() -> void: SceneSound.play(ranch, &"fanfare", 0.0))}


## Six ribbons straight up out of the floor of it.
func _column() -> void:
	for i in 6:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 40
		var a := TAU * i / 6.0
		var pts: Array = []
		for k in n + 1:
			var u := float(k) / n
			var turn := a + u * 3.6
			var r := 0.5 + 3.4 * u * u
			var mid := Vector3(cos(turn) * r, 42.0 * u, sin(turn) * r)
			var side := Vector3(-sin(turn), 0, cos(turn)) * (0.7 + 1.5 * u)
			pts.append([mid - side, mid + side])
		for k in n:
			for v: Array in [[k, 0], [k, 1], [k + 1, 0], [k + 1, 0], [k, 1], [k + 1, 1]]:
				var u := float(v[0]) / n
				st.set_color(Color((Works.COLORS[i] as Color).srgb_to_linear(), 0.85 * (1.0 - smoothstep(0.55, 1.0, u))))
				st.set_uv(Vector2(u, 0))
				st.add_vertex(pts[v[0]][v[1]])
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/sky_bow.gdshader")
		mat.set_shader_parameter(&"drawn", 0.0)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set.add_child(m)
		m.global_position = _by(0, 0, -2.6)
		var tw := m.create_tween()
		tw.tween_method(func(k: float) -> void: mat.set_shader_parameter(&"drawn", k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "rotation:y", 2.4, 6.0)
		tw.parallel().tween_property(m, "scale", Vector3(0.05, 1.0, 0.05), 2.4).set_delay(3.0).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(m.queue_free)


## Over the hills with it.
func _shot_valley() -> Dictionary:
	return {"from": _at(-32.0, 20.0, 18.0), "to": _at(-40.0, 32.0, 16.0), "look": _by(-10.0, 3.0, -16.0), "time": 5.0, "fov": 62.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_snd("rainboom/color_out.wav", -2.0)
			var g := ranch.call("gray_valley") as Node
			var o := _d.origin
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void: g.call("color_ring", Vector4(o.x, o.z, k, 1.0)), 2.0, 330.0, 4.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)}


## So that is where they went.
func _shot_tags() -> Dictionary:
	return {"from": _at(-2.6, 0.65, 13.4), "to": _at(-2.2, 0.6, 12.6), "look": _by(0.6, 3.4, 0), "look_to": _at(0.4, 0.9, 4.0), "time": 5.6, "fov": 50.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_all_there(false)
			var tw := Cinematic.cue(self)
			tw.tween_method(_tags_at, 0.0, 4.6, 4.6)
			for i in 16:
				_later(1.7 + 0.16 * i + 0.05 * (i * 7 % 3), func() -> void: _snd("tune/clink.wav", -10.0 - 0.4 * i, 0.9 + 0.07 * (i * 5 % 7)))}


# --- the ones who are not coming home -------------------------------------------------------------------------------------

const WHO_MOST := 6
const GAP := 2.5
const RUN_PACE := 7.5

func _make_band(lost: Array) -> void:
	var who := lost.slice(0, WHO_MOST)
	if who.is_empty():
		who = preload("res://world/rainbow_run.gd").STRANGERS.duplicate()
	_runners = who.map(func(c: Array) -> Array: return Herd.look(c))
	_band = MeshInstance3D.new()
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_band.mesh = ArrayMesh.new()
	_band.top_level = true
	_set.add_child(_band)
	_band.global_transform = Transform3D.IDENTITY
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rainbow_run.gdshader")
	m.set_shader_parameter(&"herd", Herd.SHEET)
	m.set_shader_parameter(&"tall", 2.4)
	m.set_shader_parameter(&"eighth", 0.0)
	m.set_shader_parameter(&"ends", 1.0)
	_band.material_override = m
	_band.visible = false
	# Out of the door, over the lawn beside you, round, and back up over the roof that is not there.
	var c := Curve3D.new()
	for p: Array in [[Vector3(-0.4, 0.3, 0.4), Vector3(-0.6, 0, 2.5)], [Vector3(-2.0, 0.3, 9.0), Vector3(-0.8, 0, 4.0)], [Vector3(-7.0, 2.2, 17.0), Vector3(-4.0, 2.0, 1.0)],
			[Vector3(-14.0, 9.0, 10.0), Vector3(-1.0, 4.0, -4.0)], [Vector3(-13.0, 16.5, -8.0), Vector3(4.0, 3.0, -4.0)]]:
		c.add_point(p[0], -(p[1] as Vector3), p[1])
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var long := c.get_baked_length()
	for i in 121:
		var s := c.sample_baked(long * i / 120.0, true)
		var ground := smoothstep(3.0, 0.6, s.y)
		var w := _by(s.x, s.y, s.z).lerp(_at(s.x, s.y, s.z), ground)
		a.append(w)
		b.append(w + Vector3(0, 2.4, 0))
	_band_len = preload("res://world/rainbow_run.gd")._strip(_band, a, b)


## The first of them so far along; running, or standing (0 looks ahead, to 3 looks at you).
func _herd_at(m: float, running: bool, head := 0.0, there := 1.0) -> void:
	var r := PackedVector4Array()
	var coats := PackedVector4Array()
	var manes := PackedVector4Array()
	for i in _runners.size():
		var at := m - GAP * i
		var frame := float(int(at / 2.6 * Herd.RUN + i * 3) % Herd.RUN) if running else float(Herd.RUN) + clampf(floorf(head * 3.99 - 0.5 * i), 0.0, 3.0)
		if frame < 0.0:
			frame += Herd.RUN
		var l: Array = _runners[i]
		r.append(Vector4(at, frame, l[2], there * smoothstep(1.2, 3.0, at) * (1.0 - smoothstep(_band_len - 6.0, _band_len - 1.0, at))))
		coats.append(Vector4(l[0].r, l[0].g, l[0].b, 1.0))
		manes.append(Vector4(l[1].r, l[1].g, l[1].b, 1.0))
	while r.size() < 6:
		r.append(Vector4(-90.0, 0, 0, 0))
		coats.append(Vector4.ZERO)
		manes.append(Vector4.ZERO)
	var mat := _band.material_override as ShaderMaterial
	mat.set_shader_parameter(&"runner", r)
	mat.set_shader_parameter(&"coat", coats)
	mat.set_shader_parameter(&"mane", manes)
	mat.set_shader_parameter(&"runners", _runners.size())


func _stops_at() -> float:
	return 5.5 + GAP * (_runners.size() - 1) * 0.55


func _shot_run() -> Dictionary:
	return {"from": _at(4.6, 1.5, 15.5), "to": _at(4.2, 1.5, 14.8), "look": _at(-0.9, 1.35, 5.4), "time": 3.8, "fov": 50.0, "as_framed": true, "sets": false, "with_you": true,
		"call": func() -> void:
			player.visible = true
			_tags_at(99.0)
			_you(&"idle", _at(-1.8, 0, 8.0))
			_band.visible = true
			_herd_at(0.0, true)
			_snd("rainbow/hush.wav", -2.0)
			var mat := _band.material_override as ShaderMaterial
			mat.set_shader_parameter(&"alpha", 0.0)
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void: mat.set_shader_parameter(&"alpha", k), 0.0, 1.0, 0.8)
			var to := _stops_at()
			Cinematic.cue(self).tween_method(func(k: float) -> void: _herd_at(k, true), -1.0, to, 2.9).set_delay(0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)}


## Nopony says anything.
func _shot_stop() -> Dictionary:
	return {"from": _at(2.6, 1.45, 9.6), "to": _at(1.7, 1.4, 8.6), "look": _at(-1.7, 1.25, 6.4), "time": 5.0, "fov": 44.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_band.visible = true
			(_band.material_override as ShaderMaterial).set_shader_parameter(&"alpha", 1.0)
			_herd_at(_stops_at(), false)
			player.visible = false
			Cinematic.cue(self).tween_method(func(k: float) -> void: _herd_at(_stops_at(), false, k), 0.0, 1.0 + 0.12 * _runners.size(), 1.4).set_delay(0.9)
			for i in _runners.size():
				_later(1.3 + 0.35 * i, func() -> void: _snd("caves/wake_%d.wav" % (1 + i % 5), -9.0))}


func _shot_up() -> Dictionary:
	return {"from": _at(5.0, 1.0, 17.6), "to": _at(5.4, 1.1, 18.8), "look": _at(-1.5, 2.0, 6.0), "look_to": _by(-5.0, 12.5, 0.0), "time": 6.0, "fov": 66.0, "as_framed": true, "sets": false, "with_you": true,
		"call": func() -> void:
			_all_there(true)
			for a in _here():
				a.face(_at(-8.0, 0, 6.0))
				a.express(&"happy", 0.4)
			_band.visible = true
			var from := _stops_at()
			_later(0.3, func() -> void: _snd("rainboom/upward.ogg", -6.0))
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void: _herd_at(k, true), from, _band_len + GAP * 6.0, 5.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)}


## It comes off its nail.
func _shot_sun_falls() -> Dictionary:
	return {"from": _at(0.4, 2.7, 14.4), "to": _at(1.4, 2.5, 13.2), "look": _by(0.4, 3.8, 0), "look_to": _at(SUN_LIES.x - 0.6, 0.4, SUN_LIES.y), "time": 7.4, "fov": 50.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_band.visible = false
			_all_there(false)
			var was := _sun.global_transform
			var foot := _at(0.6, SUN_R, 1.6)
			var end := _at(SUN_LIES.x, SUN_R, SUN_LIES.y)
			var tw := Cinematic.cue(self)
			tw.tween_interval(0.5)
			tw.tween_callback(func() -> void: _snd("improve/clunk_1.wav", 0.0))
			tw.tween_property(_sun, "rotation:z", 0.5, 0.45).as_relative().set_trans(Tween.TRANS_BACK)
			tw.tween_interval(0.35)
			var hung := func() -> Basis: return Basis(_d.basis.z, 0.5) * _d.basis
			tw.tween_method(func(k: float) -> void: _sun.global_transform = Transform3D((hung.call() as Basis).scaled(Vector3.ONE * 1.35), was.origin.lerp(foot, k * k)), 0.0, 1.0, 0.7)
			tw.tween_callback(func() -> void:
				_snd("improve/bong.wav", 0.0)
				_dust.call("dust", foot - Vector3(0, SUN_R, 0), 0.7)
				Cinematic.shared(get_tree()).kick(0.15))
			# On its rays over the lawn, edge on, and down like a coin.
			var way := (end - foot) * Vector3(1, 0, 1)
			var axle := way.normalized().cross(Vector3.UP).normalized()
			tw.tween_method(func(k: float) -> void:
				var turned := (hung.call() as Basis).orthonormalized()
				var side := turned.slerp(Basis(way.normalized(), Vector3.UP, axle).orthonormalized(), smoothstep(0.0, 0.25, k))
				var p := foot.lerp(end, k)
				p.y = ranch.call("_ground_point", p).y + SUN_R
				_sun.global_transform = Transform3D((Basis(axle, -way.length() / SUN_R * k) * side).scaled(Vector3.ONE * 1.35), p), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(k: float) -> void:
				var stood := (Basis(axle, -way.length() / SUN_R) * Basis(way.normalized(), Vector3.UP, axle)).orthonormalized()
				var flat := _lying().orthonormalized()
				var wob := Basis(Vector3.UP, sin(k * 18.0) * 0.35 * (1.0 - k))
				_sun.global_transform = Transform3D((wob * stood.slerp(flat, k * k)).scaled(Vector3.ONE * 1.35), _at(SUN_LIES.x, lerpf(SUN_R, 0.1, k * k), SUN_LIES.y)), 0.0, 1.0, 0.8)
			tw.tween_callback(func() -> void:
				_snd("improve/clunk_2.wav", 0.0, 0.8)
				_dust.call("dust", _at(SUN_LIES.x + 0.6, 0.1, SUN_LIES.y - 1.6), 0.5))
			_later(6.9, func() -> void: night.call("_dark", true, 0.4))}


# --- in the morning --------------------------------------------------------------------------------------------------

## Its morning, come back to: everypony who stood there, and the house as it is by then.
func again() -> void:
	_set = Node3D.new()
	add_child(_set)
	stay()
	await _stand_pals()


## Those you still have, in front of a door with the sky in its windows. Then who made it.
func morning(home: Array, gone: Array) -> void:
	var you := _at(0.4, 0.05, 9.4)
	player.visible = true
	ranch.call("_place_player", you, 0.0)
	_you(&"idle", _at(0.2, 0, 20.0))
	for i in _pals.size():
		if not is_instance_valid(_pals[i]):
			continue
		var p := [Vector2(-1.5, 9.0), Vector2(2.2, 9.1), Vector2(-3.4, 9.8), Vector2(-0.7, 7.5), Vector2(1.6, 7.3), Vector2(4.6, 10.0),
			Vector2(-2.7, 7.4), Vector2(3.6, 5.6), Vector2(-5.1, 9.0)][i] as Vector2
		_pals[i].visible = true
		_pals[i].global_position = _at(p.x, 0, p.y)
		_pals[i].face(_at(p.x * 0.4, 0, 22.0))
		_pals[i].express(&"happy" if i % 3 != 1 else &"grin", 0.0)
		_pals[i].clip(&"sit" if i % 4 == 2 else &"idle")
	var aside := StageActor.clear_set(ranch, _at(0, 0, 9.0), 26.0)
	var signs := _signs_down(7.0)
	var spike := _spike()
	var spike_was: Array = []
	if spike != null:
		spike_was = [spike.global_transform, spike.get("staged")]
		spike.set("staged", true)
		spike.visible = true
		spike.global_position = _at(0.2, 0, 11.0)
		spike.rotation.y = atan2(_d.basis.z.x, _d.basis.z.z)
	var names := Credits.make([["Home", home], ["In the rainbow", gone]])
	add_child(names)
	var music := get_node_or_null(^"/root/Music")
	if music != null:
		music.call("hold", &"ending_hope")
	var secs: float = names.call("seconds")
	night.call("_dark", false, 1.2)
	await Cinematic.shared(get_tree()).play([
		{"from": _at(-1.2, 1.7, 15.8), "to": _at(-0.6, 1.9, 17.4), "look": _at(0.3, 1.5, 8.0), "look_to": _by(0.3, 3.0, 4.0), "time": 7.0, "fov": 46.0, "as_framed": true, "sets": false, "with_you": true,
			"call": func() -> void:
				_later(2.6, func() -> void:
					if not _pals.is_empty():
						_pals[0].clip(&"rear"))},
		# (No farther round or out: there the market's red roof is the biggest thing in it, or the rainbow is seen edge on.)
		{"from": _at(-15.0, 5.5, 17.0), "to": _at(-34.0, 18.0, 18.0), "look": _by(0.3, 2.6, 4.0), "look_to": _by(-10.0, 7.0, -14.0), "time": maxf(8.0, secs - 7.0), "fov": 50.0, "ease": "out", "as_framed": true, "sets": false, "with_you": true,
			"call": func() -> void: _later(maxf(8.0, secs - 7.0) - 1.0, func() -> void: night.call("_dark", true, 0.9))},
	], {"freeze": [player], "host": ranch})
	await night.call("_dark", true, 0.05)
	names.queue_free()
	StageActor.restore_set(aside)
	_signs_up(signs)
	if spike != null:
		spike.global_transform = spike_was[0]
		spike.set("staged", spike_was[1])
	if music != null:
		music.call("hold", &"")
	_done()


func _done() -> void:
	var an := player.call("get_animation_player") as AnimationPlayer
	if an != null:
		an.process_mode = Node.PROCESS_MODE_INHERIT
	for a in _here():
		a.queue_free()
	_pals = []
	if _set != null:
		_set.queue_free()
		_set = null
	player.visible = true
	_lay_tags(TAGS_STAY)
