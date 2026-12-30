extends "res://world/valley_place.gd"
## DARING DO'S TEMPLE. "Read It and Weep" (mlp.fandom.com gallery, looked at 2026-12-27): steps of tan stone in the jungle, a red stone
## face for a door with its teeth down, teal totems, torches, a floor of orange and brown tiles, and on a round stone the Sapphire
## Statue: two blue hounds back to back. She takes it, and the whole place comes down. Here the sign says it is not a trap.
## You have five seconds to be out of its mouth. Under the statue there is a price.

const AT := Vector2(-115.0, 109.5)
const YAW := PI * 0.5
const SHUTS := 5.0
const PAY := 40
const SHUT_UP := 2.35

var _all: Node3D
var _jaw: Node3D
var _fire: Node3D
var _idol: Node3D
var _t := -1.0
var _took := -1
var _out := false
var _bar: CollisionShape3D
var _shut_t := -1.0
var _light: OmniLight3D
var _f := 0.0


func mid() -> Vector2:
	return AT


func pieces() -> Array[Callable]:
	return [_stone, _statue, _signs, _path]


## In the temple's own measure: x across, z out of the door.
func here(p: Vector3) -> Vector3:
	return _all.global_transform.affine_inverse() * p


func _stone() -> void:
	# (The hill rises behind it: its floor is over the highest grass in it, and there are steps up to the door.)
	var y := g(AT.x - 2.8, AT.y).y + 0.22
	_all = put(&"vp_temple", Vector3(AT.x, y, AT.y), YAW)
	_jaw = _all.find_child("Jaw", true, false)
	_fire = _all.find_child("Fire", true, false)
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	_bar = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 3.0, 0.8)
	_bar.shape = box
	_bar.disabled = true
	body.add_child(_bar)
	_all.add_child(body)
	body.position = Vector3(0, 1.4, 5.0)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.62, 0.28)
	_light.omni_range = 6.5
	_light.light_energy = 1.6
	_light.shadow_enabled = false
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 30.0
	_all.add_child(_light)
	_light.position = Vector3(0, 2.3, -0.4)


func _statue() -> void:
	_idol = GameProps.make(&"vp_idol")
	_all.add_child(_idol)
	_idol.position = Vector3(0, 0.72, -1.7)


func _signs() -> void:
	var s := put(&"vp_nottrap", g(AT.x + 9.4, AT.y + 3.1), YAW - 0.35)
	letters(s, "DEFINITELY", Vector3(0, 1.30, 0.13), 0.20, Color(0.55, 0.1, 0.1), 0.044)
	letters(s, "NOT A TRAP", Vector3(0.03, 0.88, 0.13), 0.19, Color(0.55, 0.1, 0.1), -0.052)
	small(s)


func _path() -> void:
	put(&"vp_to_face", g(-101.0, 103.0), PI - 0.6)
	stones([Vector2(-101.0, 105.0), Vector2(-104.0, 108.0), Vector2(-108.0, 109.5)], 1.5)


func offer(p: Vector3) -> String:
	if _t >= 0.0 or _took == day or int(story("temple_day", -1)) == day or _idol == null:
		return ""
	var h := here(p)
	return "take it" if Vector2(h.x, h.z + 1.7).length() < 1.7 and absf(h.y) < 1.5 else ""


func use() -> bool:
	_took = day
	_t = 0.0
	_out = false
	_idol.hide()
	burst(&"star", _idol.global_position + Vector3(0, 0.5, 0), Color(0.6, 0.85, 1.0), 8, 0.9, 1.0, 0.9, 0.5)
	snd("caves/clack", _idol.global_position)
	snd("gorge/rumble", _all.global_position, 2.0)
	say(player, "It clicked. Why did it click?", 2.0)
	return true


## Had today already, and the save loaded since: its stand is empty.
func hours() -> void:
	if _idol != null and int(story("temple_day", -1)) == day:
		_idol.hide()


func new_day() -> void:
	if _t < 0.0 and _idol != null:
		_idol.show()


func _jaw_at(k: float) -> void:
	_jaw.position.y = 0.30 + SHUT_UP * k


func _process(delta: float) -> void:
	_f += delta
	if _fire != null:
		_fire.scale.y = 1.0 + 0.16 * sin(_f * 11.0) + 0.08 * sin(_f * 23.0)
		_light.light_energy = 1.5 + 0.2 * sin(_f * 11.0)
	if _t < 0.0:
		return
	var was := _t
	_t += delta
	var h := here(player.global_position)
	_out = h.z > 5.7 or absf(h.x) > 4.0 or h.z < -4.2
	if _t < SHUTS:
		# The mouth closes slowly, then all at once; grit from the ceiling, and it gets worse.
		var k := _t / SHUTS
		_jaw_at(0.22 * k)
		if int(was * 5.0) != int(_t * 5.0):
			var at := _all.global_transform * Vector3(randf_range(-1.8, 1.8), 3.0, randf_range(-3.0, 4.5))
			burst(&"puff", at, Color(0.80, 0.68, 0.46, 0.9), 2 + int(k * 3.0), 0.8, -2.4, 0.9, 0.6)
			_shake(0.03 + 0.05 * k)
		if int(was / 1.4) != int(_t / 1.4):
			snd("gorge/crack_%d" % (1 + int(_t) % 2), _all.global_position, -2.0, 0.8)
	elif was < SHUTS:
		_bar.set_deferred("disabled", false)
		if not _out and h.z > 4.2:
			# In its teeth: put out, not bitten.
			player.global_position = _all.global_transform * Vector3(0, 0.1, 6.3)
			_out = true
		create_tween().tween_method(_jaw_at, 0.22, 1.0, 0.13).set_ease(Tween.EASE_IN)
		snd("strays/slam", _all.global_transform * Vector3(0, 1, 5), 3.0, 0.7)
		burst(&"puff", _all.global_transform * Vector3(0, 0.6, 5.9), Color(0.86, 0.76, 0.55, 0.95), 16, 3.0, 1.4, 1.3, 1.2)
		_shake(0.12)
		if _out:
			_got_it()
		else:
			say(player, "It said it was NOT a trap.", 2.6)
	elif _t > SHUTS + 5.0 and was <= SHUTS + 5.0:
		if not _out:
			_idol.show()
			ranch.call("_toast", "It wants its statue back.")
		_bar.set_deferred("disabled", true)
		snd("caves/stone", _all.global_position, 0.0, 0.8)
		create_tween().tween_method(_jaw_at, 1.0, 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	elif _t > SHUTS + 6.6:
		_t = -1.0


func _got_it() -> void:
	keep("temple_day", day)
	ranch.call("_pay_winnings", PAY)
	ranch.call("_toast", "The Sapphire Statue! +%d bits" % PAY)
	get_tree().create_timer(1.4, false).timeout.connect(func() -> void:
		say(player, "\"Made for Sunny Acres Gifts.\"", 3.4))


## The floor goes from under you, a little, and comes back.
var _was_shook := Vector2.ZERO
func _shake(k: float) -> void:
	var r := rig()
	if r == null or not r.has_method("add_look_delta"):
		return
	var to := Vector2(randf_range(-k, k), randf_range(-k, k)) * 0.4 if _was_shook == Vector2.ZERO else Vector2.ZERO
	r.call("add_look_delta", to.x - _was_shook.x, to.y - _was_shook.y)
	_was_shook = to


func stop() -> void:
	if _t < 0.0:
		return
	_t = -1.0
	_bar.set_deferred("disabled", true)
	_jaw_at(0.0)
