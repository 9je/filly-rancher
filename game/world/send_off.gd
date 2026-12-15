extends RefCounted
## THE SEND-OFF (Act One, Sunny Acres Homes; docs/CORE_LOOP.md "The Depot arc"). When she is
## placed with a family she does not pop into coins: in front of Sunny Acres Homes she turns
## to the camera and waves (her rear), confetti and sparkles go up in her own colours, a
## luggage tag with her family's name pops onto her chest, and she trots off down the road.
## Short and visual: about 3.7 s with the letterbox, always skippable (Cinematic), no words
## but the family name on the tag. Several placed at once stand in a row, each with a tag.
## Static and fire-and-forget: everything it makes frees itself when the scene ends.

const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

## Beats of the ceremony, in seconds from the first shot.
const TURN_IN := 0.4
const WAVE_AT := 0.45
const TROT_AT := 1.45
const TROT_TIME := 1.25
const TROT_DISTANCE := 4.2
## The two camera moves: in to her, then a slow push while she waves and goes.
const SHOT_IN := 0.6
const SHOT_HOLD := 2.1
## At most this many stand in the row; the rest simply go home off camera.
const ROW_MAX := 3
const ROW_GAP := 1.7

const TAG_CARD := Color(1.0, 0.97, 0.88)
const TAG_INK := Color(0.42, 0.24, 0.12)


## `ponies`: [{body: Node3D, family: String}] (bodies already out of their pens, physics off).
## `at`: where she stands (the counter's step), `out_dir`: the way out from the building's door.
## `ground`: Callable(Vector3) -> Vector3 onto the terrain. `player`: hidden for the scene.
## Not interactive (tests, gates): the bodies are simply freed.
static func play(host: Node3D, ponies: Array, at: Vector3, out_dir: Vector3, ground: Callable,
		player: Node3D, interactive: bool) -> void:
	if ponies.is_empty():
		return
	var row: Array = ponies.slice(0, ROW_MAX)
	for extra: Dictionary in ponies.slice(ROW_MAX):
		_free(extra.get("body", null))
	if not interactive or host == null or not host.is_inside_tree():
		for p: Dictionary in row:
			_free(p.get("body", null))
		return
	out_dir.y = 0.0
	out_dir = out_dir.normalized() if out_dir.length_squared() > 1e-6 else Vector3.BACK
	var side := out_dir.cross(Vector3.UP).normalized()
	var n := row.size()
	var stage: Array[Dictionary] = []
	for i in n:
		var body := row[i].get("body", null) as Node3D
		if body == null or not is_instance_valid(body):
			continue
		var spot: Vector3 = at + side * (float(i) - float(n - 1) * 0.5) * ROW_GAP
		spot = ground.call(spot) if ground.is_valid() else spot
		body.set_physics_process(false)
		body.visible = false
		body.global_position = spot
		stage.append({"body": body, "spot": spot, "family": String(row[i].get("family", ""))})
	if stage.is_empty():
		return
	var mid: Vector3 = at
	mid = ground.call(mid) if ground.is_valid() else mid
	# A cut, not a fly-in (the fly-in went through the plaza's well). She trots off along
	# -side: across the frame to the right, away from the Depot's board (which stands +side).
	var cam_a := mid + out_dir * (4.6 + 0.7 * (n - 1)) + side * 0.2 + Vector3.UP * 1.45
	var cam_b := mid + out_dir * (3.9 + 0.7 * (n - 1)) + side * 0.1 + Vector3.UP * 1.3
	var look := mid + Vector3.UP * 0.95
	var fx: Array[Node] = []
	var tweens: Array[Tween] = []
	var player_was := player.visible if player != null else true
	var begin := func() -> void:
		if player != null and is_instance_valid(player):
			player.visible = false
		for s: Dictionary in stage:
			var t := _act(host, s, out_dir, side, fx)
			if t != null:
				tweens.append(t)
	var cine := Cinematic.shared(host.get_tree())
	cine.finished.connect(func(_skipped: bool) -> void:
		for t: Tween in tweens:
			if t != null and t.is_valid():
				t.kill()
		for s: Dictionary in stage:
			_free(s["body"])
		for f: Node in fx:
			if is_instance_valid(f):
				f.queue_free()
		if player != null and is_instance_valid(player):
			player.visible = player_was, CONNECT_ONE_SHOT)
	cine.play([
		{"from": cam_a, "to": cam_a.lerp(cam_b, 0.25), "look": look, "time": SHOT_IN, "call": begin},
		{"from": cam_a.lerp(cam_b, 0.25), "to": cam_b, "look": look,
			"look_to": look - side * 1.8 - Vector3.UP * 0.1, "time": SHOT_HOLD},
	], {"freeze": [player], "host": host,
		"can_start": func() -> bool: return not _menu_open(host)})


static func _menu_open(host: Node) -> bool:
	if host != null and host.has_method("_no_other_menu_open"):
		return not bool(host.call("_no_other_menu_open"))
	return false


## One pony's part: turn to the camera, wave with confetti and her tag, trot off.
static func _act(host: Node3D, s: Dictionary, out_dir: Vector3, side: Vector3,
		fx: Array[Node]) -> Tween:
	var body := s["body"] as Node3D
	if body == null or not is_instance_valid(body):
		return null
	body.visible = true
	var anim := _anim(body)
	_play(anim, [&"idle"])
	_face(body, -side)
	var colors := _colors(body)
	var tag := _tag(String(s["family"]), colors[1])
	var visuals := body.get_node_or_null(^"Visuals") as Node3D
	(visuals if visuals != null else body).add_child(tag)
	tag.scale = Vector3.ONE * 0.01
	tag.visible = false
	var t := body.create_tween()
	# Turn to the camera.
	t.tween_method(func(k: float) -> void:
		_face(body, (-side).slerp(out_dir, k)), 0.0, 1.0, TURN_IN) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(maxf(0.0, WAVE_AT - TURN_IN))
	# The wave: she rears, the confetti and sparkles go up, and her tag pops on.
	t.tween_callback(func() -> void:
		_play(anim, [&"rear", &"hop"])
		_bounce(body)
		tag.visible = true
		var at: Vector3 = body.global_position + Vector3.UP * 1.3
		var c := confetti(colors)
		host.add_child(c)
		c.global_position = at
		c.emitting = true
		fx.append(c)
		var sp := BloomCeremonyScript.sparkles([colors[1].lightened(0.25), colors[2].lightened(0.3),
			Color(1, 0.96, 0.7)])
		host.add_child(sp)
		sp.global_position = at
		sp.emitting = true
		fx.append(sp)
		var sound := host.get_node_or_null(^"/root/Sound")
		if sound != null and sound.has_method("play_at"):
			sound.call("play_at", &"capture_success", body.global_position))
	t.tween_property(tag, ^"scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	t.tween_interval(maxf(0.0, TROT_AT - WAVE_AT - 0.3))
	# Off she trots, down the road.
	t.tween_callback(func() -> void:
		_play(anim, [&"trot", &"walk"]))
	t.tween_method(func(k: float) -> void:
		_face(body, out_dir.slerp(-side, k)), 0.0, 1.0, 0.3)
	t.tween_property(body, ^"global_position", Vector3(s["spot"]) - side * TROT_DISTANCE,
		TROT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return t


## A happy squash and stretch, so the wave reads even on a body with no rear clip.
static func _bounce(body: Node3D) -> void:
	var visuals := body.get_node_or_null(^"Visuals") as Node3D
	if visuals == null:
		return
	var base := visuals.scale
	var base_y := visuals.position.y
	var t := body.create_tween()
	t.tween_property(visuals, ^"scale", base * Vector3(1.1, 0.86, 1.1), 0.09)
	t.parallel().tween_property(visuals, ^"position:y", base_y, 0.09)
	t.tween_property(visuals, ^"scale", base * Vector3(0.93, 1.12, 0.93), 0.12)
	t.parallel().tween_property(visuals, ^"position:y", base_y + 0.32, 0.16) \
		.set_ease(Tween.EASE_OUT)
	t.tween_property(visuals, ^"scale", base, 0.24).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(visuals, ^"position:y", base_y, 0.2).set_ease(Tween.EASE_IN)


static func _anim(body: Node) -> AnimationPlayer:
	if body.has_method("get_animation_player"):
		return body.call("get_animation_player") as AnimationPlayer
	return body.find_child("AnimationPlayer", true, false) as AnimationPlayer


## The first of `clips` her body has.
static func _play(anim: AnimationPlayer, clips: Array) -> void:
	if anim == null:
		return
	for c: StringName in clips:
		if anim.has_animation(c):
			anim.play(c, 0.15)
			return


static func _face(body: Node3D, dir: Vector3) -> void:
	if body.has_method("face"):
		body.call("face", dir)
	else:
		body.rotation.y = atan2(-dir.x, -dir.z)


## [coat, mane, mane2] off her look, or a sunny set.
static func _colors(body: Node) -> Array[Color]:
	if body.has_method("look"):
		var look: PonyLook = body.call("look")
		if look != null:
			return [look.coat, look.mane, look.mane2]
	return [Color(1, 0.85, 0.5), Color(1, 0.6, 0.75), Color(0.6, 0.85, 1)]


## HER TAG: a cream luggage card on a ribbon in her mane colour, hanging on her chest, with
## her family's name. Built facing her front (-Z), so it reads from in front of her.
static func _tag(family: String, ribbon: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "FamilyTag"
	root.position = Vector3(0.0, 0.78, -0.62)
	var rib := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.05, 0.22, 0.02)
	rib.mesh = rm
	rib.position = Vector3(0, 0.12, 0)
	rib.material_override = _flat(ribbon)
	root.add_child(rib)
	var card := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.7, 0.25, 0.025)
	card.mesh = cm
	card.material_override = _flat(TAG_CARD)
	root.add_child(card)
	var edge := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.75, 0.3, 0.018)
	edge.mesh = em
	edge.position = Vector3(0, 0, 0.006)
	edge.material_override = _flat(ribbon.darkened(0.25))
	root.add_child(edge)
	var label := Label3D.new()
	label.text = family.trim_prefix("the ").trim_prefix("The ")
	label.font_size = 80
	label.pixel_size = 0.0012
	label.modulate = TAG_INK
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.position = Vector3(0, 0, -0.015)
	label.rotation.y = PI
	label.font = MenuStyleScript.title_font()
	root.add_child(label)
	return root


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## CONFETTI in her colours: little paper squares that tumble and fall.
static func confetti(colors: Array[Color]) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = 120
	p.lifetime = 2.2
	p.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = 2.8
	pm.initial_velocity_max = 4.6
	pm.gravity = Vector3(0, -3.2, 0)
	pm.damping_min = 1.4
	pm.damping_max = 2.4
	pm.angular_velocity_min = -360.0
	pm.angular_velocity_max = 360.0
	pm.scale_min = 0.7
	pm.scale_max = 1.2
	# One of her colours per piece, picked at random (a stepped ramp sampled per particle).
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var set: Array[Color] = [colors[0].lightened(0.1), colors[1], colors[2], Color(1, 1, 1),
		colors[1].lightened(0.3)]
	grad.set_color(0, set[0])
	grad.set_offset(1, 1.0)
	grad.set_color(1, set[set.size() - 1])
	for i in range(1, set.size()):
		grad.add_point(float(i) / float(set.size()), set[i])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_initial_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.085)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	p.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12))
	return p


static func _free(body: Variant) -> void:
	if body is Node and is_instance_valid(body):
		(body as Node).queue_free()
