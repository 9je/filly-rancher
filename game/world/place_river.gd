extends "res://world/valley_place.gd"
## STEVEN MAGNET. "Friendship is Magic, part 2" (mlp.fandom.com gallery, looked at 2026-12-27): a violet river serpent with a lavender
## belly in plates, a great wave of orange and gold hair, thin arms with hooks for hands, fins for ears. Half his mustache is
## gone, and the river is all over the place with it. Rarity cut off her own tail and gave it to him, and he let them cross on his
## back. Here it is yours he wears, in your color, from then on; and the river has one more crossing.
## He sees everything that goes over the bridge at night.

## (Past the end of the house that had its wall at his back, and three trees of the bank were moved for him: rnl_world.gd REPLANTED.)
const AT := Vector2(1.5, 53.5)
const CROSS := 56.4
const SIZE := 0.82
## How deep he stands: his face is in the picture of whoever stands at the bank.
const DEEP := 1.1
const BONES := 8
const APART := 6.6 / 7.0
const HEAD_Y := 6.6
const WAIL := 4.4
const CRIES: Array[String] = ["Half my beloved mustache! GONE!", "I simply CANNOT be seen like this!"]
const PROUD: Array[String] = ["Well? How do I look?", "It brings out my eyes.", "Cross as often as you like, darling."]
const NIGHT: Array[String] = ["The carts go over so quietly at night.", "Everypony in them is asleep.", "I always wave. They never do."]

enum { SAD, WAILING, GIVING, PROUD_OF_IT }
var state := SAD
var _all: Node3D
var _sk: Skeleton3D
var _head: Node3D
var _jaw: Node3D
var _lids: Node3D
var _arms: Array[Node3D] = []
var _new: Node3D
var _stub: Node3D
var _humps: Array[Node3D] = []
var _t := 0.0
var _st := 0.0
var _asked := false
var _blink := 2.0
var _yaw := 0.0
var _said := -1
var _hello := 0.0
var _water := 0.0
var _bend := Vector2.ZERO
var _nod := 0.0
var _splashed := false
var _south := 1.0
static var _mesh: ArrayMesh
static var _skin: Skin
static var _molded: Array = []


func mid() -> Vector2:
	return AT


func pieces() -> Array[Callable]:
	return [_mold, _press, _body, _coils, _rest]


## His neck is one straight mesh: its bones are made here, by how high each corner is (as world/gorge_eel.gd does it).
func _mold() -> void:
	if _mesh != null or not _molded.is_empty():
		return
	var src := GameProps.make(&"vp_steven")
	var mi := src.find_child("Body", true, false) as MeshInstance3D
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(vs.size() * 4)
		weights.resize(vs.size() * 4)
		for i in vs.size():
			var k := clampf(vs[i].y / APART, 0.0, BONES - 1.0)
			var a := int(k)
			bones[i * 4] = a
			bones[i * 4 + 1] = mini(a + 1, BONES - 1)
			weights[i * 4] = 1.0 - (k - a)
			weights[i * 4 + 1] = k - a
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		_molded.append(arr)
	src.free()


func _press() -> void:
	if _mesh != null:
		return
	var made := ArrayMesh.new()
	for arr: Array in _molded:
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_molded = []
	_skin = Skin.new()
	for i in BONES:
		_skin.add_bind(i, Transform3D(Basis.IDENTITY, Vector3(0, -APART * i, 0)))
	_mesh = made


func _body() -> void:
	_water = float(world.call("surface_at", AT.x, AT.y)) if world != null else g(AT.x, AT.y).y
	_all = Node3D.new()
	add_child(_all)
	_all.position = Vector3(AT.x, _water - DEEP, AT.y)
	_all.scale = Vector3.ONE * SIZE
	_sk = Skeleton3D.new()
	_all.add_child(_sk)
	for i in BONES:
		_sk.add_bone("b%d" % i)
		if i > 0:
			_sk.set_bone_parent(i, i - 1)
		_sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0, APART if i > 0 else 0.0, 0)))
		_sk.set_bone_pose_position(i, _sk.get_bone_rest(i).origin)
	var src := GameProps.make(&"vp_steven")
	var was := src.find_child("Body", true, false) as MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.skin = _skin
	mi.extra_cull_margin = 5.0
	for s in _mesh.get_surface_count():
		mi.set_surface_override_material(s, was.get_active_material(s))
	_sk.add_child(mi)
	mi.skeleton = NodePath("..")
	_head = _on_bone(BONES - 1)
	for id: String in ["Head", "Jaw", "Lids", "MustR", "Stub", "New"]:
		var p := src.find_child(id, true, false) as Node3D
		p.owner = null
		p.get_parent().remove_child(p)
		_head.add_child(p)
		p.position.y -= HEAD_Y
	_jaw = _head.get_node(^"Jaw")
	_lids = _head.get_node(^"Lids")
	_stub = _head.get_node(^"Stub")
	_new = _head.get_node(^"New")
	for id: String in ["ArmR", "ArmL"]:
		var p := src.find_child(id, true, false) as Node3D
		p.owner = null
		p.get_parent().remove_child(p)
		var b := _on_bone(5)
		b.add_child(p)
		p.position.y -= APART * 5.0
		_arms.append(p)
	src.free()
	GameProps.uncut(_all)
	# What you would bump into, if you waded to him.
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.75
	cyl.height = 4.0
	cs.shape = cyl
	body.add_child(cs)
	add_child(body)
	body.position = Vector3(AT.x, _water + 1.0, AT.y)
	# (To the bridge, when nopony is by him.)
	_yaw = PI


func _on_bone(i: int) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = "b%d" % i
	_sk.add_child(at)
	return at


## Behind him, more of him; and where he lets you cross, when he lets you.
func _coils() -> void:
	for d: Array in [[Vector2(1.2, 50.4), 0.25, 0.62], [Vector2(1.3, 47.6), -0.2, 0.42]]:
		var h := put(&"vp_hump", Vector3(d[0].x, _water - 0.45, d[0].y), PI * 0.5 + float(d[1]), false, d[2])
		_humps.append(h)
	for i in 2:
		var h := put(&"vp_hump", Vector3(0.7, _water - 0.12, CROSS + i * 1.05))
		h.scale = Vector3(1.32, 0.5, 0.95)
		GameProps.uncut(h)
		_humps.append(h)


func _rest() -> void:
	_dress(int(story("steven", 0)) >= 2)


## With it, or without.
func _dress(has_it: bool) -> void:
	_new.visible = has_it
	_stub.visible = not has_it
	state = PROUD_OF_IT if has_it else SAD
	if has_it:
		GameProps.tint(_new, _your_tail())
	for i in [2, 3]:
		var h := _humps[i]
		h.visible = has_it
		for b: CollisionShape3D in h.find_children("*", "CollisionShape3D", true, false):
			b.disabled = not has_it


func _your_tail() -> Color:
	var gs: Variant = ranch.get("_game_state")
	var made: Variant = gs.get("player") if gs != null else null
	if made == null or not (made as Object).has_method("to_pony_look"):
		return Color(0.45, 0.2, 0.65)
	var look: Object = made.call("to_pony_look", load("res://systems/stock_palette.gd").call("load_player"))
	return look.get("tail")


func offer(p: Vector3) -> String:
	if _all == null or state == WAILING or state == GIVING or Vector2(p.x - AT.x, p.z - AT.y).length() > 9.5:
		return ""
	if state == PROUD_OF_IT:
		return "say hello"
	return "give him some of your tail" if _asked else "ask what's wrong"


func use() -> bool:
	_st = 0.0
	_splashed = false
	_south = -1.0 if sin(_yaw) > 0.0 else 1.0
	if state == PROUD_OF_IT:
		_said += 1
		var lines := NIGHT if phase == 3 else PROUD
		_speak(lines[_said % lines.size()], 3.0)
		_hello = 3.0
		return true
	# (His cry from her own bank, so that you see him go over from the side; the gift from down the river, his face and hers.)
	var from := -0.3 if _asked else 1.15 * signf(player.global_position.x - AT.x)
	var mid_of_it := (_all.position + Vector3(0, 3.0, 0)).lerp(player.global_position + Vector3(0, 0.9, 0), 0.25)
	show_from(mid_of_it, [_all.position + Vector3(0, 5.0, 0), _all.position + Vector3(0, 2.0, 0)], 4.6, 9.0, 0.6, from)
	if not _asked:
		_asked = true
		state = WAILING
		_speak(CRIES[0], 2.8)
	else:
		state = GIVING
		snd("beach/snip", player.global_position)
		burst(&"star", player.global_position + Vector3(0, 1.0, 0), _your_tail(), 8, 1.0, 1.0, 0.9, 0.5)
	return true


func _speak(line: String, secs: float) -> void:
	# (Under his chin: over his head it was over the top of the picture.)
	say(_head, line, secs, -2.7)


func stop() -> void:
	if state == GIVING:
		_gave()
	elif state == WAILING:
		state = SAD


func _gave() -> void:
	keep("steven", 2)
	_dress(true)


func _splash(at: Vector3, big: float) -> void:
	burst(&"puff", at, Color(0.80, 0.94, 1.0, 0.95), int(12 * big), 2.6 * big, 2.0 * big, 1.0, 0.6 * big)
	snd("beach/splash", at, 1.0)


func _process(delta: float) -> void:
	if _all == null:
		return
	_t += delta
	_st += delta
	_hello = maxf(0.0, _hello - delta)
	var to := player.global_position - _all.position
	_yaw = lerp_angle(_yaw, atan2(to.x, to.z) if Vector2(to.x, to.z).length() < 26.0 else PI, 1.0 - exp(-1.6 * delta))
	_all.rotation.y = _yaw
	# (x: over toward you or back from you; y: to the side; nod: his head alone.)
	var bend := Vector2(0.02 + 0.02 * sin(_t * 0.7), 0.05 * sin(_t * 0.55))
	var nod := 0.0
	var turn := 0.0
	var arm := Vector3.ZERO
	var jaw := 0.0
	var shut := 0.0
	match state:
		SAD:
			# He weeps: down, and a sob now and then.
			bend.x = 0.10 + 0.012 * sin(_t * 5.0) * maxf(0.0, sin(_t * 0.9))
			nod = 0.35
			shut = 0.55
			jaw = 0.08
		WAILING:
			if _st < 1.9:
				# Back, a hand to his brow.
				bend = Vector2(-0.09, 0.05 * sin(_st * 5.0))
				nod = -0.5
				arm = Vector3(-1.5, 0, 0)
				jaw = 0.5 + 0.12 * sin(_st * 17.0)
				shut = 1.0
			elif _st < 3.3:
				# And over he goes, down the river (that is where the lens is), whichever bank you are on.
				bend = Vector2(0.0, -0.235 * _south)
				nod = -0.3
				arm = Vector3(-1.0, 0, 0)
				jaw = 0.3
				shut = 1.0
				if _st > 2.4 and not _splashed:
					_splashed = true
					_splash(_all.global_transform * Vector3(4.6 * _south, 0.3 + DEEP / SIZE, 0), 1.6)
			elif _st > WAIL:
				state = SAD
				_speak(CRIES[1], 2.8)
		GIVING:
			nod = 0.15
			bend.x = 0.07
			if _st > 1.0 and not _splashed:
				_splashed = true
				_new.show()
				_stub.hide()
				GameProps.tint(_new, _your_tail())
				_new.scale = Vector3.ONE * 0.05
				create_tween().tween_property(_new, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				burst(&"star", _new.global_position, Color(1, 0.95, 0.7), 12, 1.6, 1.0, 1.2, 0.7)
				snd("gala/grace", _new.global_position)
				_speak("My mustache! How WONDERFUL!", 3.0)
			if _st > 3.4:
				_gave()
				_splash(Vector3(0.7, _water + 0.3, CROSS + 0.5), 1.3)
				for i in [2, 3]:
					var h := _humps[i]
					var y := h.position.y
					h.position.y = y - 1.2
					h.create_tween().tween_property(h, "position:y", y, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		PROUD_OF_IT:
			# Chin up, this side, that side.
			nod = -0.14
			turn = 0.42 * sin(_t * 0.8)
			if Vector2(to.x, to.z).length() < 12.0:
				# (Down to whoever stands at the bank, or they see his chin.)
				bend.x = 0.13
				nod = 0.05
			if _hello > 0.0:
				jaw = 0.25 * absf(sin(_t * 9.0))
				arm = Vector3(-0.5, 0, 0.25 * sin(_t * 6.0))
				nod = 0.05
	var ease_in := 1.0 - exp(-(6.0 if state == WAILING else 3.0) * delta)
	_bend = _bend.lerp(bend, ease_in)
	_nod = lerpf(_nod, nod, ease_in)
	for i in BONES:
		var w := sin(_t * 1.1 - i * 0.6) * 0.022
		_sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(_bend.x, 0, _bend.y + w)))
	_turn_head(_nod - _bend.x * 4.0, turn)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, jaw, 1.0 - exp(-14.0 * delta))
	_arms[0].rotation = _arms[0].rotation.lerp(arm, ease_in)
	_arms[1].rotation = _arms[1].rotation.lerp(Vector3(arm.x * 0.25, 0, -arm.z), ease_in)
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.0, 5.0)
	_lids.visible = shut > 0.9 or _blink < 0.13 or shut > 0.5 and fmod(_t, 3.4) < 1.5


## (The head is a part of the last bone's: it turns on the top of the neck.)
func _turn_head(nod: float, turn: float) -> void:
	_sk.set_bone_pose_rotation(BONES - 1, Quaternion.from_euler(Vector3(nod, turn, 0)))
