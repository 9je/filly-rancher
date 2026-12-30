extends Node3D
## THE VAT IS YOURS TONIGHT (docs/AREA_DEPTH.md, Cloudsdale). From the second shift on, Dash is worn out and leaves
## the pouring to you. The vat stands by the hatch, full to the top, and there are two ways round it:
##   from the front you lift the lid, she pours it, the valley has its rainbow and you have 200 bits;
##   from the back you put your shoulder to it. It rocks. E as it leans away from you, and over it goes.
## Then there is no rainbow. All of it goes down through the cloud and rains on the valley, and where it fell
## flowers come up in two colors each: a pony's. Sunny Acres sends you the bill. Dash gets some on her hoof,
## and it is warm. From then on she makes her own rainbow, out of rain and sun, whole.
##
## world/cloud_shift.gd owns it. In the story: flag cloud_tipped, vars cloud_tip_day, cloud_poured.

const GameProps := preload("res://world/game_props.gd")
const RecitalScript := preload("res://world/recital.gd")
const OpenGround := preload("res://world/open_ground.gd")

const TIPPED := "cloud_tipped"
const LETTER := &"sunny_spill"
const PAY_POUR := 200
const BILL := 100
const REACH := 3.3
## Rocking: how fast, how much a good push gives, a bad one takes; over at OVER.
const PACE := 2.6
const PUSH := 0.1
const OVER := 0.46
## Where it fell, near enough (each to the best open ground by it).
const PATCHES: Array[Vector2] = [Vector2(-60.0, 8.0), Vector2(-38.0, 42.0), Vector2(-96.0, -18.0), Vector2(26.0, 54.0)]

enum { OFF, READY, BUSY, ROCK }

var shift: Node3D
var state := OFF
var lean := 0.0
var amp := 0.06
var pushes := 0
var _t := 0.0
var _went := false
var _thump := 0.0
var _beds: Array[Node3D] = []


func setup(shift_: Node3D) -> void:
	name = "CloudVat"
	shift = shift_


## Is there one tonight? (After the big night the vat comes up empty; once tipped, none is sent.)
func wants() -> bool:
	return shift.get("guide") != null and not bool(shift.call("flag", "heist_end")) and not bool(shift.call("flag", TIPPED))


func _hatch() -> Vector3:
	return shift.get("city").call("at", shift.get("city").get("HATCH"))


func _vat_at() -> Vector3:
	return _hatch() + (shift.get("OUT") as Vector3)


## 1 as it goes away from you, -1 as it comes back.
static func going(t: float) -> float:
	return signf(cos(t * PACE))


## A push now: is it any good? (While it goes away from you, and is past the middle or near it.)
static func good_push(t: float) -> bool:
	return cos(t * PACE) > 0.15


# --- your turn ------------------------------------------------------------------------------------------------

func begin() -> void:
	state = BUSY
	var guide := shift.get("guide") as StageActor
	var at := _vat_at()
	shift.call("fill_vat")
	shift.set("vat_off", shift.get("OUT"))
	shift.call("set_vat", 0.08)
	shift.call("_lid_to", 0.0)
	guide.global_position = at + Vector3(-3.0, 0.9, 1.8)
	guide.face(at + Vector3(0.4, 0, 5.2))
	shift.get("ranch").call("_place_player", at + Vector3(0.4, 0.3, 5.2), 0.0)
	await shift.call("film", [
		shift.call("face_shot", guide, 0.4, 2.0, 3.2, func() -> void:
			guide.express(&"dazed", 0.1)
			shift.call("say", guide, "beat", shift.call("_or", "I'm beat. You get the lid!", "You get the lid tonight."))),
		{"from": at + Vector3(4.8, 3.2, 6.2), "to": at + Vector3(4.2, 2.9, 5.6), "look": at + Vector3(0, 1.4, 0), "time": 2.2, "fov": 48.0},
		# Round the back of it.
		{"from": at + Vector3(5.6, 3.0, -4.2), "to": at + Vector3(5.0, 2.8, -4.6), "look": at + Vector3(0, 1.3, -0.4), "time": 3.4, "fov": 46.0, "call": func() -> void:
			shift.call("after", 0.3, func() -> void: shift.call("say", guide, "lean", shift.call("_or", "And don't lean on the back! It tips.", "Don't lean on the back. It tips.")))},
	])
	_thump = 3.0
	state = READY


func offer(from: Vector3) -> String:
	if state != READY:
		return ""
	var d := from - _vat_at()
	if Vector2(d.x, d.z).length() > REACH or absf(d.y) > 3.0:
		return ""
	return "tip it over" if d.z < 0.0 else "lift the lid"


func use() -> bool:
	match offer(shift.get("player").global_position):
		"lift the lid":
			_pour()
			return true
		"tip it over":
			_rock()
			return true
	return false


# --- the front ----------------------------------------------------------------------------------------------------

func _pour() -> void:
	state = BUSY
	var shots: Array = shift.call("_pour_shots", _hatch(), null, true)
	# The lid, her, off she goes, the valley, and her face.
	await shift.call("film", [shots[1], shots[2], shots[3], shots[4], shots[5], shots[6]])
	shift.call("_lid_to", 0.0)
	shift.call("set_val", "cloud_poured", int(shift.call("val", "cloud_poured", 0)) + 1)
	(shift.get("ranch").get("_economy") as Object).call("grant", PAY_POUR)
	shift.call("_hint", "+%d bits, from the Mayor" % PAY_POUR)
	_over_with()


func _over_with() -> void:
	state = OFF
	shift.call("vat_done")


# --- the back -------------------------------------------------------------------------------------------------------

## The vat leaned by `a` (away from you: toward +z), on the edge it leans over.
func _lean(a: float) -> void:
	lean = a
	var vat := shift.get("vat") as Node3D
	var foot := Vector3(0, 0, 1.45 * signf(a))
	var b := Basis(Vector3.RIGHT, a)
	vat.global_transform = Transform3D(b, _vat_at() + Vector3(0, 0.08, 0) + foot - b * foot)


func _rock() -> void:
	state = BUSY
	var guide := shift.get("guide") as StageActor
	var at := _vat_at()
	var ranch: Node = shift.get("ranch")
	ranch.call("_place_player", at + Vector3(0, 0.1, -2.15), PI)
	# (Before it, where you both see her.)
	guide.global_position = at + Vector3(0.9, 0.9, 5.4)
	guide.face(at + Vector3(6.0, 0, 5.0))
	amp = 0.06
	pushes = 0
	_t = 0.0
	_went = false
	await shift.call("film", [
		{"from": at + Vector3(8.4, 3.0, 1.4), "to": at + Vector3(8.4, 3.0, 1.4), "look": at + Vector3(0, 1.5, 1.2), "ease": "hold", "time": 600.0, "fov": 46.0,
			"until": func() -> bool: return _went,
			"caption": "%s  push as it leans away" % shift.call("key", &"interact"),
			"call": func() -> void:
				_t = 0.0
				state = ROCK},
	])
	if not _went:
		# (Skipped: it goes over all the same. That is what you came round here for.)
		_went = true
	state = BUSY
	await _spill(guide)
	_over_with()


func _process(delta: float) -> void:
	if state == READY:
		# Something in it is not paint.
		_thump -= delta
		if _thump <= 0.0:
			_thump = 6.0
			shift.call("snd", "heist/knock_1", _vat_at(), -12.0, 6.0, 0.7)
	if state != ROCK:
		return
	_t += delta
	amp = maxf(0.05, amp - 0.012 * delta)
	_lean(amp * sin(_t * PACE))
	if InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact") and _t > 0.3:
		push()


func push() -> void:
	pushes += 1
	var player := shift.get("player") as Node3D
	if good_push(_t):
		amp += PUSH
		shift.call("snd", "beach/pull", _vat_at(), -4.0, 9.0, 0.7 + amp)
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if vis != null:
			var tw := vis.create_tween()
			tw.tween_property(vis, "position:z", -0.22, 0.09)
			tw.tween_property(vis, "position:z", 0.0, 0.25)
		if pushes == 3:
			var guide := shift.get("guide") as StageActor
			guide.face(_vat_at())
			guide.express(&"gasp", 0.1)
			shift.call("bark", "hey", shift.call("_or", "Hey. HEY!", "What are you doing?"))
	else:
		amp = maxf(0.05, amp - PUSH * 0.5)
		shift.call("snd", "heist/kick", _vat_at(), -12.0, 9.0, 1.5)
	if amp >= OVER:
		state = BUSY
		_went = true


func _spill(guide: StageActor) -> void:
	var at := _vat_at()
	var cs: Array[Color] = shift.call("vat_colors")
	var soup := shift.get("_soup") as Node3D
	var lid := shift.get("_lid") as Node3D
	var city: Node3D = shift.get("city")
	var below := city.call("at", Vector3(0, -284, -84)) as Vector3
	var from := lean
	shift.call("set_flag", TIPPED)
	shift.call("set_val", "cloud_tip_day", int(shift.get("_day")))
	await shift.call("film", [
		{"from": at + Vector3(8.0, 3.6, 2.6), "to": at + Vector3(7.6, 3.3, 3.0), "look": at + Vector3(0, 1.4, 1.4), "look_to": at + Vector3(0, 0.6, 3.4), "time": 4.0, "fov": 50.0, "call": func() -> void:
			guide.global_position = at + Vector3(-2.6, 2.4, 6.4)
			guide.face(at)
			var tw := Cinematic.cue(self)
			tw.tween_method(_lean, from, PI * 0.5, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(func() -> void:
				shift.call("snd", "vat_down", at, 2.0, 30.0)
				shift.call("snd", "pour", at, 0.0, 40.0)
				soup.visible = false
				_puddle(at, cs))
			var off := lid.create_tween()
			off.tween_interval(0.7)
			off.tween_property(lid, "position", lid.position + Vector3(0.6, 3.6, 0.8), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			off.parallel().tween_property(lid, "rotation:x", 5.0, 0.9)},
		# Down through the cloud.
		{"from": city.call("at", Vector3(-34, -128, 118)), "to": city.call("at", Vector3(-14, -146, 92)), "look": below, "time": 4.6, "fov": 58.0, "call": func() -> void:
			shift.call("snd", "pour", city.call("at", Vector3(-20, -84, 100)), 0.0, 60.0)
			_rain(below, cs)},
		shift.call("face_shot", guide, 0.4, 2.0, 3.0, func() -> void:
			guide.global_position = at + Vector3(-3.2, 0.9, 5.0)
			guide.face(at + Vector3(0, 0, 9.0))
			guide.express(&"gasp", 0.0)
			shift.call("say", guide, "whole_sky", shift.call("_or", "That was the WHOLE SKY!", "That was the whole evening."))),
		shift.call("face_shot", guide, -0.3, 1.9, 4.4, func() -> void:
			guide.express(&"oh", 0.3)
			shift.call("after", 1.0, func() -> void:
				guide.express(&"worried", 0.5)
				shift.call("say", guide, "warm_paint", "...It's warm. Paint isn't warm."))),
	])
	shift.call("set_vat", -60.0)
	(shift.get("vat") as Node3D).rotation = Vector3.ZERO
	soup.visible = true
	shift.call("_lid_to", 0.0)


## What was in it, over the floor and away into it.
func _puddle(at: Vector3, cs: Array[Color]) -> void:
	for i in 14:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 16
		s.rings = 8
		mi.mesh = s
		var m := StandardMaterial3D.new()
		m.albedo_color = cs[i % cs.size()]
		m.emission_enabled = true
		m.emission = cs[i % cs.size()]
		m.emission_energy_multiplier = 0.25
		m.roughness = 0.3
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var a := (i * 2.4)
		var r := 0.5 + 2.6 * sqrt(i / 14.0)
		mi.global_position = at + Vector3(0, 0.5, 2.6)
		mi.scale = Vector3(0.3, 0.3, 0.3)
		var to := at + Vector3(sin(a) * r, 0.06 + 0.012 * i, 4.6 + cos(a) * r)
		var wide := 1.5 - 0.05 * i
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "global_position", to, 0.8 + 0.03 * i).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(mi, "scale", Vector3(wide, 0.07, wide), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.chain().tween_property(mi, "scale", Vector3(wide * 0.4, 0.001, wide * 0.4), 1.8).set_delay(0.8)
		tw.chain().tween_callback(mi.queue_free)


## All of it, on the valley: a stripe of rain to a color, and a blot where it lands.
func _rain(below: Vector3, cs: Array[Color]) -> void:
	for i in 16:
		var land := below + Vector3(-90.0 + 12.0 * i, 0, 30.0 * sin(i * 2.1))
		var one: Array[Color] = [cs[i % cs.size()]]
		var pts: Array[Vector3] = []
		for k in 13:
			pts.append(land + Vector3(0.8 * sin(k * 0.8 + i), 190.0 * (1.0 - k / 12.0), 0))
		var secs := 1.6 + 0.12 * (i % 5)
		shift.call("_ribbon", pts, 6.0, one, secs, 7.0, 1.0)
		shift.call("after", secs * 0.92, _blot.bind(land, one[0], 15.0 + 5.0 * (i % 4)))


func _blot(at: Vector3, c: Color, wide: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 6
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	# (The land is not flat there: over it, not under it.)
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	mi.scale = Vector3(0.1, 0.1, 0.1)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(wide, 1.0, wide * 0.8), 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(5.0)
	tw.tween_callback(mi.queue_free)


# --- the valley, after ----------------------------------------------------------------------------------------------------

## Is tonight's bow whole? She made it herself.
func hers() -> bool:
	return bool(shift.call("flag", TIPPED))


func tick(day: int) -> void:
	if not hers():
		return
	var since := day - int(shift.call("val", "cloud_tip_day", day))
	if since < 1:
		return
	if not bool(shift.call("flag", "cloud_billed")):
		shift.call("set_flag", "cloud_billed")
		var eco := shift.get("ranch").get("_economy") as Object
		var owed := mini(BILL, int(eco.get("bits")))
		if owed > 0:
			eco.call("spend", owed)
		shift.get("ranch").call("post_letter", LETTER)
	if _beds.is_empty():
		_plant()


## Where it fell: a ring of flowers to a pony, in her coat and her mane.
func _plant() -> void:
	var cs: Array[Color] = shift.call("vat_colors")
	var ranch: Node = shift.get("ranch")
	for i in mini(PATCHES.size(), cs.size() / 2):
		var hold := Node3D.new()
		add_child(hold)
		_beds.append(hold)
		var near := OpenGround.middles(Vector3(PATCHES[i].x, 0, PATCHES[i].y), 2.4, 6.0, 1)
		var at: Vector3 = near[0] if not near.is_empty() else Vector3(PATCHES[i].x, 0, PATCHES[i].y)
		hold.global_position = ranch.call("_ground_point", at)
		for k in 16:
			var f := GameProps.make(&"flower")
			GameProps.tint(f, cs[i * 2 + (1 if k % 3 == 0 else 0)])
			hold.add_child(f)
			var a := k * 2.4
			var r := 0.25 + 1.5 * sqrt(k / 16.0)
			f.global_position = ranch.call("_ground_point", hold.global_position + Vector3(sin(a) * r, 0, cos(a) * r))
			f.rotation.y = a
			f.scale = Vector3.ONE * (1.0 + 0.35 * ((k * 7) % 5) / 5.0)
