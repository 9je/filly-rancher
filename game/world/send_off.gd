extends RefCounted
## THE SEND-OFF (Act One, Sunny Acres Homes; docs/CORE_LOOP.md "The Depot arc"). When she is
## placed with a family she does not pop into coins: in front of Sunny Acres Homes she turns
## to the camera, Sunny Acres' tag comes down to her and goes over her ears, she looks at it, and waves (her rear) in
## confetti and sparkles of her own colours, and she trots off down the road.
## THE SUN OVER THE DOOR IS THE SUN ON HER TAG (owner 2026-12-24: "the whole tag thing I never even understood";
## "the smiley face ... he didn't remember that"): it begins on the one and comes down to the other, with its five
## notes, and the tag is the card every later one of them still wears (world/worn_tag.gd). It comes out from behind the
## sun, its cord opens over her head and is drawn tight round her neck: until 2026-12-25 it grew on her chest out of nothing.
## She stops once on the way, looks back at you, and goes (2026-12-22). The shot stays a moment on
## the road she took.
## Short and visual: about 7 s with the letterbox, always skippable (Cinematic), no words.
## Several placed at once stand in a row, each with a tag.
## Static and fire-and-forget: everything it makes frees itself when the scene ends.

const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")
const Worn := preload("res://world/worn_tag.gd")

## Beats of the ceremony, in seconds from the first shot.
const TURN_IN := 0.4
const WAVE_AT := 0.45
const TROT_AT := 1.6
## The tag sets out from the sun, is so long on the way, and she looks at it so long: then she waves.
const TAG_AT := 0.45
const TAG_TIME := 1.45
const LOOKS := 0.75
const DRESSED := TAG_AT + TAG_TIME + LOOKS
const TROT_TIME := 0.85
## Where she stops to look back, for how long, and where she is gone.
const STOP_DISTANCE := 2.3
const LOOK_BACK := 1.15
const GONE_DISTANCE := 8.5
const GONE_TIME := 1.5
## The camera: in to her while she waves; along with her; then it stays while she goes.
const SHOT_SUN := 1.5
const SHOT_IN := DRESSED + 0.15 - SHOT_SUN
const SHOT_WAVE := 0.9
const SHOT_ALONG := 0.95
const SHOT_BACK := 2.3
## At most this many stand in the row; the rest simply go home off camera.
const ROW_MAX := 3
const ROW_GAP := 1.7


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
		var body := Alive.or_null(row[i].get("body", null)) as Node3D
		if body == null or not is_instance_valid(body):
			continue
		var spot: Vector3 = at + side * (float(i) - float(n - 1) * 0.5) * ROW_GAP
		spot = ground.call(spot) if ground.is_valid() else spot
		body.set_physics_process(false)
		body.visible = false
		body.global_position = spot
		stage.append({"body": body, "spot": spot, "family": String(row[i].get("family", "")),
			"colors": row[i].get("colors", [])})
	if stage.is_empty():
		return
	var mid: Vector3 = at
	mid = ground.call(mid) if ground.is_valid() else mid
	# A cut, not a fly-in (the fly-in went through the plaza's well). She trots off along
	# -side: across the frame to the right, away from the Depot's board (which stands +side).
	var cam_a := mid + out_dir * (4.6 + 0.7 * (n - 1)) + side * 0.2 + Vector3.UP * 1.45
	var cam_b := mid + out_dir * (3.9 + 0.7 * (n - 1)) + side * 0.1 + Vector3.UP * 1.3
	var look := mid + Vector3.UP * 0.95
	# On her, when she stops: the first of the row, so a full row looks back together.
	var back := mid - side * STOP_DISTANCE
	var back_cam := back + out_dir * (3.3 + 0.7 * (n - 1)) + side * 0.5 + Vector3.UP * 1.2
	var back_look := back - side * 0.35 + Vector3.UP * 1.0
	var fx: Array[Node] = []
	var tweens: Array[Tween] = []
	var you := {"seen": true}
	# Nopony else's back in front of her goodbye: the townsponies near the shot step out of it.
	var aside: Array[Node3D] = []
	var sun := host.get_node_or_null(^"Buildings/Depot/AcresSun") as Node3D
	var alone := func() -> void:
		if player != null and is_instance_valid(player):
			you.seen = player.visible
			player.visible = false
		# For the whole scene: Marigold comes out of her own door in the middle of it.
		var clear := host.create_tween().set_loops()
		clear.tween_callback(func() -> void:
			for npc: Node3D in host.get_tree().get_nodes_in_group(Npc.GROUP):
				if npc.visible and npc.global_position.distance_to(mid) < 16.0:
					npc.visible = false
					aside.append(npc))
		clear.tween_interval(0.05)
		tweens.append(clear)
	var begin := func() -> void:
		alone.call()
		for i in stage.size():
			var s := stage[i]
			var at_sun := sun.global_position if sun != null else (s.spot as Vector3) + Vector3.UP * 3.6
			var t := _act(host, s, out_dir, side, fx, at_sun, 0.12 * i)
			if t != null:
				tweens.append(t)
	var cine := Cinematic.shared(host.get_tree())
	var shots: Array = []
	if sun != null:
		var over := sun.global_position
		var low := cam_a + out_dir * 1.6
		shots.append({"from": low, "to": low.lerp(cam_a, 0.7), "look": over, "look_to": over.lerp(look, 0.75), "time": SHOT_SUN, "fov": 50.0,
			"call": func() -> void:
				SceneSound.play(host, &"acres_tune", -6.0)
				begin.call()})
	shots.append_array([
		{"from": cam_a, "to": cam_a.lerp(cam_b, 0.6), "look": look, "time": SHOT_IN if sun != null else DRESSED, "call": func() -> void:
			if sun == null:
				begin.call()},
		{"from": cam_a.lerp(cam_b, 0.6), "to": cam_b, "look": look, "time": SHOT_WAVE},
		{"from": cam_b, "to": back_cam, "look": look, "look_to": back_look, "time": SHOT_ALONG},
		{"from": back_cam, "to": back_cam + out_dir * 0.25, "look": back_look, "time": SHOT_BACK},
	])
	# AFTER ITS OWN FILM, not after whichever ends next: queued behind another one, she was struck before her goodbye
	# began (an empty lawn), and then nothing put you back: you were not drawn again until you reloaded.
	var began := {"it": false}
	var first: Callable = shots[0]["call"]
	shots[0]["call"] = func() -> void:
		began.it = true
		first.call()
	await cine.play(shots, {"freeze": [player], "host": host,
		"can_start": func() -> bool: return not _menu_open(host)})
	for t: Tween in tweens:
		if t != null and t.is_valid():
			t.kill()
	for s: Dictionary in stage:
		_free(s["body"])
	for npc in aside:
		if is_instance_valid(npc):
			npc.visible = true
	for f: Node in fx:
		if is_instance_valid(f):
			f.queue_free()
	if began.it and player != null and is_instance_valid(player):
		player.visible = you.seen


static func _menu_open(host: Node) -> bool:
	if host != null and host.has_method("_no_other_menu_open"):
		return not bool(host.call("_no_other_menu_open"))
	return false


## One pony's part: turn to the camera, wave with confetti and her tag, trot off.
static func _act(host: Node3D, s: Dictionary, out_dir: Vector3, side: Vector3,
		fx: Array[Node], sun: Vector3, later: float) -> Tween:
	var body := Alive.or_null(s["body"]) as Node3D
	if body == null or not is_instance_valid(body):
		return null
	body.visible = true
	var anim := _anim(body)
	if anim != null:
		# She comes from a pen the camera was not looking at: her clips were on hand crank there
		# (pony.gd past FULL detail) and she stood through her goodbye with her nose in the grass.
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if body.has_method("show_full"):
		body.call("show_full")
	# No marks over her head (a star, a hunger bubble): it is her goodbye.
	for c: Node in body.get_children():
		if c is Node3D and c.name != &"Visuals" and (c as Node3D).get_child_count() + int(c is GeometryInstance3D) > 0:
			for g: Node in [c] + c.find_children("*", "GeometryInstance3D", true, false):
				if g is GeometryInstance3D and (g as Node3D).global_position.y > body.global_position.y + 1.5:
					(c as Node3D).visible = false
	var face := PonyActing.attach(body)
	if not face.has_face():
		face.drop()
		face = null
	else:
		face.express(&"happy", 0.0)
	_play(anim, [&"idle"])
	_face(body, (-side).slerp(out_dir, 0.35))
	var colors := _colors(body, s.get("colors", []))
	var tag := Worn.put_on(body)
	tag.visible = false
	var t := body.create_tween()
	# Turn to the camera.
	t.tween_method(func(k: float) -> void:
		_face(body, (-side).slerp(out_dir, 0.35 + 0.65 * k)), 0.0, 1.0, TURN_IN) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(maxf(0.0, TAG_AT - TURN_IN) + later)
	# Out from behind the sun comes the tag, down to her and over her ears. She looks at it. It is hers.
	t.tween_callback(func() -> void:
		tag.visible = true
		if face != null:
			face.gaze(Vector2(0.0, -0.09))
			face.express(&"oh", 0.2)
		tag.call("fly_on", sun - out_dir * 0.35, TAG_TIME, func() -> void:
			if face != null:
				face.gaze(Vector2(0.0, 0.1))  # (Down is +y.)
				face.express(&"happy", 0.15)
			tag.call("look_down", LOOKS)
			var snd := host.get_node_or_null(^"/root/Sound")
			if snd != null and snd.has_method("play_at"):
				snd.call("play_at", &"card_flip", body.global_position)))
	t.tween_interval(TAG_TIME + LOOKS)
	# The wave: she rears, and the confetti and sparkles go up.
	t.tween_callback(func() -> void:
		if face != null:
			face.gaze(Vector2.ZERO)
		_play(anim, [&"rear", &"hop"])
		if face != null:
			face.express(&"grin")
		_bounce(body)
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
	t.tween_interval(TROT_AT - WAVE_AT - 0.1)
	# Off she trots, down the road.
	var spot: Vector3 = s["spot"]
	t.tween_callback(func() -> void:
		_play(anim, [&"trot", &"walk"]))
	t.tween_method(func(k: float) -> void:
		_face(body, out_dir.slerp(-side, k)), 0.0, 1.0, 0.25)
	t.tween_property(body, ^"global_position", spot - side * STOP_DISTANCE, TROT_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# She looks back at you.
	t.tween_callback(func() -> void:
		_play(anim, [&"idle"])
		if face != null:
			face.express(&"happy", 0.3))
	t.tween_method(func(k: float) -> void:
		_face(body, (-side).slerp(out_dir, k * 0.85)), 0.0, 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	t.tween_interval(LOOK_BACK - 0.45)
	t.tween_method(func(k: float) -> void:
		_face(body, (-side).slerp(out_dir, (1.0 - k) * 0.85)), 0.0, 1.0, 0.2)
	t.tween_callback(func() -> void:
		_play(anim, [&"trot", &"walk"]))
	t.tween_property(body, ^"global_position", spot - side * GONE_DISTANCE, GONE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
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
static func _colors(body: Node, given: Array = []) -> Array[Color]:
	if given.size() >= 2:
		# A named pony has no stock look to read: gray confetti and a black tag, until 2026-12-22.
		var mane := Color.html(str(given[1]))
		return [Color.html(str(given[0])), mane, mane.lightened(0.25)]
	if body.has_method("look"):
		var look: PonyLook = body.call("look")
		if look != null:
			return [look.coat, look.mane, look.mane2]
	return [Color(1, 0.85, 0.5), Color(1, 0.6, 0.75), Color(0.6, 0.85, 1)]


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
	# A shade stronger than she is: small paper against a bright wall.
	var strong := func(c: Color) -> Color: return Color.from_hsv(c.h, minf(1.0, c.s * 1.5 + 0.05), c.v)
	var set: Array[Color] = [strong.call(colors[0]), strong.call(colors[1]), Color(1.0, 0.8, 0.25),
		strong.call(colors[2]), strong.call(colors[1])]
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
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	p.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12))
	return p


static func _free(body: Variant) -> void:
	if body is Node and is_instance_valid(body):
		(body as Node).queue_free()
