class_name SpikeActor
extends Node3D
## SPIKE (for Damon): the baby dragon minding the mailbox. He is not a pony and has no pony
## rig, so he is his own small actor: a breathing bob, a tail that sways, a look toward the
## player when she is near, and -- the show's own joke -- a burp of green dragonfire every time
## a letter arrives (ranch.gd calls letter_arrived()). Model: game/assets/models/spike.glb,
## built by tools/blender_props/build_props.py.

const MODEL := "res://assets/models/spike.glb"
## THE REAL SPIKE: BeardedDoomGuy's "Spike The Dragon" (PonySFM, 2018), converted by
## tools/convert_mdl.py. Its VTF textures are decoded to PNG beside it (SourceIO could not
## find this pack's material root). The Blender stand-in above is only the fallback for a
## checkout without converted assets.
const REAL_MODEL := "res://assets/converted/spike/spike.glb"
const REAL_TEX := "res://assets/converted/spike/tex/"
## 1.9: 1.31 m, 0.6 PH, up to a pony's neck as in the show (owner playtest 2026-10-25,
## "spike also looks a little small"; at 1.1 he stood 0.76 m, a third of a pony).
const REAL_SCALE := 1.9
## Surface material (without SourceIO's ".001") to texture. The wings are the model's
## optional bodygroup: baby Spike has none, so they are hidden.
const REAL_SKINS := {"body": "body", "acces": "acces", "eyeball_l": "pupil_l",
	"eyeball_r": "pupil_r", "eyebrow": "eyebrow", "tongue": "tongue", "teeth": "tongue"}
## SPIKE, ANIMATED: home-equestria's Spike (assets/models/spike_he/SOURCE.md), the same PonySFM
## family as REAL_MODEL but with 24 keyed clips, so he idles, waves and breathes his fire
## instead of standing frozen in his rig's pose (owner 2026-11-05: "maybe some better models
## if we could use them"). Preferred over both models above when it is there.
const ANIM_MODEL := "res://assets/models/spike_he/spike.glb"
## 1.53: the model stands 0.86 m; this brings him to REAL_SCALE's 1.31 m.
const ANIM_SCALE := 1.53
const SpikeBong := preload("res://world/spike_bong.gd")
const SPIKE_EYE := preload("res://shaders/spike_eye.gdshader")
const IRIS_L := preload("res://assets/models/spike_he/spike_iris_l.png")
const IRIS_R := preload("res://assets/models/spike_he/spike_iris_r.png")
const LOOK_RADIUS := 7.0

var player: Node3D
var _body: Node3D
var _anim: AnimationPlayer
## She is within LOOK_RADIUS (he waves once each time she comes up).
var _near := false
var _t := 0.0
var _base_y := 0.0
var _yaw := 0.0
var _eye_mats: Array[ShaderMaterial] = []
var _bong: Node3D = null
## While a scene has him, he stops turning to watch her (SpikeBong).
var staged := false
var _lips: Vector3 = SpikeBong.LIPS


func _ready() -> void:
	if ResourceLoader.exists(ANIM_MODEL):
		_body = (load(ANIM_MODEL) as PackedScene).instantiate()
		add_child(_body)
		_body.scale = Vector3.ONE * ANIM_SCALE
		_dress_animated(_body)
	elif ResourceLoader.exists(REAL_MODEL):
		_body = (load(REAL_MODEL) as PackedScene).instantiate()
		add_child(_body)
		_body.scale = Vector3.ONE * REAL_SCALE
		_dress_real(_body)
	elif ResourceLoader.exists(MODEL):
		_body = (load(MODEL) as PackedScene).instantiate()
		add_child(_body)
		ToonStyler.style(_body, &"pony", {})
	_base_y = position.y
	_yaw = rotation.y
	# Steps aside in dither when the camera comes up against him (camera_rig, item 67).
	add_to_group(&"lens_fade")


## The animated Spike: the game's toon light, his own iris on his eyes, idling.
## (He is in many places in a day, one at a time: painted once, kept on the tree's root. A second Spike was 20 ms, 2026-12-31.)
const PAINT_KEPT := &"spike_paint"


func _dress_animated(root: Node) -> void:
	var store: Dictionary = {}
	if is_inside_tree():
		store = get_tree().root.get_meta(PAINT_KEPT, {})
		get_tree().root.set_meta(PAINT_KEPT, store)
	ToonStyler.style(root, &"pony", store)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var key := (src.resource_name if src != null else "").get_slice(".", 0)
			if key == "eyeball_l" or key == "eyeball_r":
				var eye := ShaderMaterial.new()
				eye.shader = SPIKE_EYE
				eye.set_shader_parameter(&"iris_texture", IRIS_L if key == "eyeball_l" else IRIS_R)
				mi.set_surface_override_material(i, eye)
				_eye_mats.append(eye)
				continue
			_purple(mi.get_surface_override_material(i))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	_anim = players[0]
	if _anim.has_animation(&"idle"):
		_anim.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(func(_n: StringName) -> void: _play(&"idle"))
	# After the clip has posed him, not before (a _process write lost to the mixer's own).
	_anim.mixer_applied.connect(_clear_wave)
	_play(&"idle")


## HIS SCALES PURPLE (P9 item 71, the owner: "he reads pink rather than purple"). The animated
## model's body texture is a mauve pink (hue ~0.87); the toon shader turns that hue to the show's
## violet (~0.76), a touch richer and a shade deeper. His green spines, fins and cream belly are
## other hues and stay as drawn.
const SPIKE_HUE_FROM := 0.87
const SPIKE_HUE_TO := 0.735
const SPIKE_HUE_RANGE := 0.09


func _purple(m: Material) -> void:
	var bare: Variant = m.get_meta(ToonStyler.BARE_META) if m != null and m.has_meta(ToonStyler.BARE_META) else null
	for mat: Variant in [m, bare]:
		if mat is ShaderMaterial and ToonStyler.is_toon_shader((mat as ShaderMaterial).shader):
			(mat as ShaderMaterial).set_shader_parameter(&"hue_remap",
				Vector4(SPIKE_HUE_FROM, SPIKE_HUE_RANGE, SPIKE_HUE_TO, 0.0))
			(mat as ShaderMaterial).set_shader_parameter(&"hue_remap_sv", Vector2(1.6, 0.86))


## His AnimationPlayer (null on the clip-less models).
func animation_player() -> AnimationPlayer:
	return _anim


func _play(clip: StringName) -> void:
	if _anim != null and _anim.has_animation(clip):
		_anim.play(clip, 0.2)


## The model ships in its rig's reference pose, arms straight out; he stands with them down.
func _rest_arms(root: Node) -> void:
	for sk: Skeleton3D in root.find_children("*", "Skeleton3D", true, false):
		for arm: String in ["LeftArm", "RightArm"]:
			var b := sk.find_bone(arm)
			var fore := sk.find_bone(arm.replace("Arm", "Forearm"))
			if b < 0 or fore < 0:
				continue
			var g := sk.get_bone_global_pose(b)
			var side := signf(sk.get_bone_global_pose(fore).origin.x - g.origin.x)
			var turned := Transform3D(Basis(Vector3(0, 0, 1), -side * deg_to_rad(65.0)) * g.basis, g.origin)
			var parent := sk.get_bone_parent(b)
			var local := (sk.get_bone_global_pose(parent).affine_inverse() * turned) if parent >= 0 else turned
			sk.set_bone_pose_rotation(b, local.basis.get_rotation_quaternion())


func _dress_real(root: Node) -> void:
	_rest_arms(root)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if "wings" in String(mi.name).to_lower():
			mi.visible = false
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var key := (src.resource_name if src != null else "").get_slice(".", 0)
			if key == "wings":
				mi.set_surface_override_material(i, _clear())
				continue
			var tex_path: String = REAL_TEX + String(REAL_SKINS.get(key, key)) + ".png"
			if key.begins_with("eyeball") and ResourceLoader.exists(tex_path):
				mi.set_surface_override_material(i, _eye(mi.mesh, i, load(tex_path)))
				continue
			var mat := StandardMaterial3D.new()
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
			mat.roughness = 0.8
			mat.rim_enabled = true
			mat.rim = 0.25
			if ResourceLoader.exists(tex_path):
				mat.albedo_texture = load(tex_path)
			# The show's toon light, the one every pony wears (ToonStyler): the built-in
			# DIFFUSE_TOON steps the soft shadow term hard and speckled him the way the old
			# toon shader speckled the ponies (docs/playtest_fixes/ponies.md).
			var toon: Material = ToonStyler.to_toon(mat, ToonStyler.PRESETS[&"pony"]) \
				if ToonStyler.shading_enabled else mat
			# A step deeper, so his scales read the show's purple, not lavender (Fable round 7:
			# "Spike is pale lavender-pink, not canon purple").
			if toon is ShaderMaterial:
				ToonStyler._lift(toon as ShaderMaterial, SPIKE_DEEPEN)
			mi.set_surface_override_material(i, toon)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


const SPIKE_DEEPEN := 0.78
const EYE_SHADER := preload("res://shaders/pony_eye.gdshader")


## HIS EYE, PROJECTED THE WAY SOURCE DREW IT (playtest note "weird eyes", 2026-10-24). His
## eyeball's UVs are a sphere unwrap; through them the iris texture (a green slit iris in the
## middle of a white square) came out as a green sliver at the edge of a blank white eye. The
## Source "eyes" shader casts $iris along the eye's axis instead, so this does too
## (shaders/pony_eye.gdshader `planar`, along +Z, the way his face points): centred on the
## eyeball, the texture spanning the eyeball's width and height. Measured from the mesh, so it follows the model rather than a typed-in number.
func _eye(mesh: Mesh, surface: int, tex: Texture2D) -> ShaderMaterial:
	var arrays := mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box := AABB(verts[0], Vector3.ZERO)
	for k in verts.size():
		box = box.expand(verts[k])
	# The middle of the eyeball as seen from in front (his eyes face +Z): the opening his lids
	# leave is centred there, not on the forward-most vertices, which sit by his nose.
	var origin := box.get_center()
	var m := ShaderMaterial.new()
	m.shader = EYE_SHADER
	m.set_shader_parameter(&"eye_texture", tex)
	m.set_shader_parameter(&"recolor", false)
	m.set_shader_parameter(&"planar", true)
	m.set_shader_parameter(&"eye_origin", origin)
	m.set_shader_parameter(&"eye_size", Vector2(box.size.x, box.size.y) * EYE_SPAN)
	return m


## How much of the eyeball the iris texture spans (1.0: edge to edge, as Source's projection
## does it). Looked at on the turntable (game/scenes/test/pony_turntable.gd), not guessed.
const EYE_SPAN := 1.0


func _clear() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0, 0)
	return m


func _process(delta: float) -> void:
	_fin_scale()
	_act(delta)
	_t += delta
	if _body == null:
		return
	if _anim == null:
		# Breathing, and a little sway, so he reads as alive from across the yard.
		_body.position.y = sin(_t * 2.1) * 0.02
		_body.rotation.z = sin(_t * 1.3) * 0.04
	# He turns to watch the player when she is close; otherwise back to the lane.
	if staged:
		return
	var want := _yaw
	var near := false
	if player != null and is_instance_valid(player):
		var to := player.global_position - global_position
		to.y = 0.0
		if to.length() < LOOK_RADIUS and to.length() > 0.3:
			want = atan2(to.x, to.z)
			near = true
	if near and not _near and _anim != null and _anim.current_animation == "idle":
		_play(&"wave")
	_near = near
	rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-3.0 * delta))


## A letter: a burp of green dragonfire and a little hop, the way he sends Twilight's mail.
## Asked for a tip (PT8): a wave, the same one he gives her on arrival.
## HIS EAR FINS AT THE SHOW'S SIZE (Fable round 8, #3: "flat head with no ear fins"): the
## model's fins are little tabs; the show draws them broad. Written after the clip each frame,
## the ear bones scaled about their roots.
const EAR_FIN_SCALE := 1.8
var _ear_bones: Array[int] = []
var _skeleton: Skeleton3D


func _fin_scale() -> void:
	if _skeleton == null:
		if _body == null:
			return
		_skeleton = _body.find_child("Skeleton3D", true, false) as Skeleton3D
		if _skeleton == null:
			return
		for n in ["LeftEar", "RightEar"]:
			var b := _skeleton.find_bone(n)
			if b >= 0:
				_ear_bones.append(b)
	for b in _ear_bones:
		_skeleton.set_bone_pose_scale(b, Vector3.ONE * EAR_FIN_SCALE)


## HIS WAVE CLEARS HIS HEAD (P9 item 71: "Spike's raised hand clips into his head"). The clip's
## raised hand lands on his cheek, and the show-size fins (above) sit in its path; while he waves,
## the raised arm (the one whose hand is above its shoulder) is swung out WAVE_CLEAR from his side.
const WAVE_CLEAR := deg_to_rad(24.0)


func _clear_wave() -> void:
	if _skeleton == null and _body != null:
		_skeleton = _body.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton == null or _anim == null or _anim.current_animation != "wave":
		return
	for arm: String in ["LeftArm", "RightArm"]:
		var b := _skeleton.find_bone(arm)
		var fore := _skeleton.find_bone(arm.replace("Arm", "Forearm"))
		var hand := _skeleton.find_bone("ValveBiped.Bip01_%s_Hand" % arm.left(1))
		if b < 0 or fore < 0:
			continue
		var g := _skeleton.get_bone_global_pose(b)
		var tip := _skeleton.get_bone_global_pose(hand if hand >= 0 else fore).origin
		if tip.y <= g.origin.y:
			continue
		var side := signf(_skeleton.get_bone_global_pose(fore).origin.x - g.origin.x)
		var turned := Transform3D(Basis(Vector3(0, 0, 1), -side * WAVE_CLEAR) * g.basis, g.origin)
		var parent := _skeleton.get_bone_parent(b)
		var local := (_skeleton.get_bone_global_pose(parent).affine_inverse() * turned) if parent >= 0 else turned
		_skeleton.set_bone_pose_rotation(b, local.basis.get_rotation_quaternion())


func asked() -> void:
	_play(&"wave")


func letter_arrived() -> void:
	if _body == null:
		return
	_play(&"fire")
	var t := create_tween()
	t.tween_property(_body, "position:y", 0.12, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var fire := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, -1)
	pm.spread = 25.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 2.8
	pm.gravity = Vector3(0, 1.5, 0)
	pm.scale_min = 1.0
	pm.scale_max = 2.0
	var grad := Gradient.new()
	grad.set_color(0, Color(0.6, 1.0, 0.5, 1.0))
	grad.set_color(1, Color(0.1, 0.7, 0.3, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	fire.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = BloomCeremony.star_texture()
	quad.material = mat
	fire.draw_pass_1 = quad
	fire.amount = 90
	fire.lifetime = 1.3
	fire.one_shot = true
	fire.explosiveness = 0.85
	add_child(fire)
	# At his mouth: the real model faces +Z (the stand-in faced -Z).
	var real := ResourceLoader.exists(REAL_MODEL) or _anim != null
	fire.position = Vector3(0, 0.66, 0.28) if real else Vector3(0, 0.72, -0.35)
	if real:
		pm.direction = Vector3(0, 0.6, 1)
	fire.emitting = true
	get_tree().create_timer(2.2, false).timeout.connect(fire.queue_free)


# --- the bong (world/spike_bong.gd) ------------------------------------------------------------

func play_clip(clip: StringName) -> void:
	_play(clip)


func _skeleton_node() -> Skeleton3D:
	if _body == null:
		return null
	var found := _body.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


## OUT OF NOWHERE (owner: "half his size and he pull it out of nowhere comically"): a poof,
## and a floor piece is standing in front of him, squashing and stretching into shape; he leans
## over it, lips on the mouthpiece, paws round the tube (owner: "hold it to mouth").
func bong_out() -> void:
	if _bong != null:
		return
	# Where it will stand: measured in the bowed pose, then back to standing for the pull.
	_lean(true)
	_lips = _lips_now()
	var at := SpikeBong.standing(_lips + SpikeBong.RIM_NUDGE)
	var k := at.basis.get_scale().x
	_bong = SpikeBong.build()
	_bong.visible = false
	add_child(_bong)
	var b := _bong
	# Ease out of whatever clip he was in (the shrug) before the still pose takes over.
	if _anim != null:
		_anim.play(&"idle", 0.3)
	var t := create_tween()
	t.tween_interval(0.3)
	# 1. His right paw goes round behind his back, rummaging.
	t.tween_method(func(v: float) -> void: _pose(v, 0.0), 0.0, SpikeBong.REACH_BACK, 0.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Rummage: a couple of jiggles back there.
	for j in 2:
		t.tween_method(func(v: float) -> void: _pose(v, 0.0), SpikeBong.REACH_BACK, SpikeBong.REACH_BACK - 15.0, 0.1)
		t.tween_method(func(v: float) -> void: _pose(v, 0.0), SpikeBong.REACH_BACK - 15.0, SpikeBong.REACH_BACK, 0.1)
	# 2. Found it: it comes out in his paw, small, from behind his back...
	var behind := Vector3.ZERO
	t.tween_callback(func() -> void:
		behind = _hand_local()
		b.transform = Transform3D(at.basis.orthonormalized().scaled(Vector3.ONE * k * 0.35), behind)
		b.visible = true
		_sound(&"scoop_pop"))
	# 3. ...swung up over his shoulder, growing as it comes, a spin for show...
	var over := Vector3(-0.32, 0.95, 0.05)
	var above := at.origin + Vector3(0.0, 0.3, 0.0)
	t.tween_method(func(v: float) -> void:
		_pose(lerpf(SpikeBong.REACH_BACK, SpikeBong.SWING_TO, v), 0.0)
		var p := behind.lerp(over, v).lerp(over.lerp(above, v), v)
		var turn := Basis(Vector3.UP, TAU * v) * at.basis.orthonormalized()
		b.transform = Transform3D(turn.scaled(Vector3.ONE * k * lerpf(0.35, 1.0, v)), p), 0.0, 1.0, 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 4. ...and plonked down in front of him: squash, stretch, a puff of dust.
	t.tween_property(b, "position", at.origin, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_dust(at.origin)
		_sound(&"sparkle"))
	t.tween_property(b, "scale", Vector3(1.3, 0.72, 1.3) * k, 0.07)
	t.tween_property(b, "scale", Vector3.ONE * k, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# 5. He bows onto the mouthpiece.
	t.tween_method(func(v: float) -> void: _pose(lerpf(SpikeBong.SWING_TO, 0.0, v), v), 0.0, 1.0, 0.3) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _hand_local() -> Vector3:
	var sk := _skeleton_node()
	var hand := sk.find_bone(SpikeBong.HAND_BONE) if sk != null else -1
	if hand < 0:
		return Vector3(-0.15, 0.4, -0.15)
	return to_local(sk.global_transform * sk.get_bone_global_pose(hand).origin)


func _dust(at: Vector3) -> void:
	var poof := SpikeBong.smoke(14, Vector3(0, 0.25, 0), 0.6)
	var pm := poof.process_material as ParticleProcessMaterial
	pm.spread = 90.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.9
	poof.explosiveness = 1.0
	add_child(poof)
	poof.position = at + Vector3(0, 0.03, 0)
	poof.emitting = true
	get_tree().create_timer(1.0, false).timeout.connect(poof.queue_free)


## His lips in his own space, from the Head bone (falls back to the standing pose's).
func _lips_now() -> Vector3:
	var sk := _skeleton_node()
	var i := sk.find_bone("Head") if sk != null else -1
	if i < 0:
		return SpikeBong.LIPS
	return global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(i) * SpikeBong.LIPS_IN_HEAD


func _sound(id: StringName) -> void:
	var snd := get_tree().root.get_node_or_null(^"Sound")
	if snd != null and snd.has_method("play_at"):
		snd.call("play_at", id, global_position)


## Leaning over the piece: the idle clip paused on a still frame, spine and head bent forward
## (his clips have no such pose). Off: back to idle.
func _lean(on: bool) -> void:
	if _anim == null:
		return
	if not on:
		_anim.play(&"idle", 0.35)
		return
	_pose(0.0, 1.0)


## A still pose built on the idle clip's frame: `reach` swings his right arm back (+) or
## forward (-) in degrees; `bow` (0..1) blends in the bow over the piece and the paws at his
## chest. Re-seeking first means every call starts from the same frame, so tweens can drive it.
func _pose(reach: float, bow: float) -> void:
	var sk := _skeleton_node()
	if _anim == null or sk == null:
		return
	if _anim.current_animation != &"idle" or _anim.is_playing():
		_anim.play(&"idle", 0.0)
		_anim.pause()
	_anim.seek(0.2, true)
	var l: Vector3 = SpikeBong.LEAN * bow
	_turn_bone(sk, "Spine1", global_basis.x, l.x)
	_turn_bone(sk, "Spine2", global_basis.x, l.y)
	_turn_bone(sk, "Head", global_basis.x, l.z)
	var a: Vector3 = SpikeBong.PAWS * bow
	for side: String in ["Left", "Right"]:
		_turn_bone(sk, side + "Arm", global_basis.x, a.x)
		_turn_bone(sk, side + "Forearm", global_basis.x, a.y)
		_turn_bone(sk, side + "Arm", global_basis.y, a.z * (1.0 if side == "Right" else -1.0))
	if reach != 0.0:
		_turn_bone(sk, "RightArm", global_basis.x, reach)
		if reach > 0.0:
			# Round behind his back, the forearm folding in.
			var w := reach / SpikeBong.REACH_BACK
			_turn_bone(sk, "RightArm", global_basis.y, SpikeBong.REACH_IN * w)
			_turn_bone(sk, "RightForearm", global_basis.y, SpikeBong.REACH_IN * w)


static func _aim(sk: Skeleton3D, i: int, hand: int, target: Vector3) -> void:
	if i < 0 or hand < 0:
		return
	var g := sk.get_bone_global_pose(i)
	var from := sk.get_bone_global_pose(hand).origin - g.origin
	var to := target - g.origin
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	var parent := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pg.inverse() * (Basis(q) * g.basis)).get_rotation_quaternion())


static func _turn_bone(sk: Skeleton3D, bone: String, axis_world: Vector3, deg: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var axis := (sk.global_basis.inverse() * axis_world).normalized()
	var g := sk.get_bone_global_pose(i).basis
	var parent := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pg.inverse() * (Basis(axis, deg_to_rad(deg)) * g)).get_rotation_quaternion())


func bong() -> Node3D:
	return _bong


## A long wand lighter in his right paw: the arm reaches toward the bowl, the nozzle covers the
## rest, the flame lands on the bud. Built from where his hand ends up, so it is never adrift.
func bong_light() -> void:
	if _bong == null:
		return
	var bowl := _bong.get_node_or_null(^"Bowl") as Node3D
	var bowl_at := to_local(bowl.global_position) + Vector3(0, 0.035, 0) if bowl != null else _bong.position
	var sk := _skeleton_node()
	var hand_at := bowl_at + Vector3(-0.1, 0.12, -0.15)
	if sk != null:
		var hand := sk.find_bone(SpikeBong.HAND_BONE)
		var target := sk.global_transform.affine_inverse() * (global_transform * bowl_at)
		for r in 10:
			for bone: String in ["RightForearm", "RightArm"]:
				_aim(sk, sk.find_bone(bone), hand, target)
		hand_at = to_local(sk.global_transform * sk.get_bone_global_pose(hand).origin)
	var reach := hand_at.distance_to(bowl_at)
	var l := SpikeBong.lighter(reach)
	add_child(l)
	l.position = hand_at
	var dir := (bowl_at - hand_at).normalized()
	var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT
	l.basis = Basis(side, dir, side.cross(dir).normalized() * -1.0).orthonormalized()
	var flame := l.get_node(^"Flame") as Node3D
	var glow := l.get_node(^"Glow") as OmniLight3D
	_sound_file("res://assets/audio/world/lighter_flick.wav", -6.0)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_callback(func() -> void: flame.visible = true)
	t.tween_property(glow, "light_energy", 0.25, 0.1)
	for k in 8:
		t.tween_property(flame, "scale", Vector3(1.0, 1.25 if k % 2 == 0 else 0.85, 1.0), 0.12)
	t.tween_callback(func() -> void: flame.visible = false)
	t.tween_property(glow, "light_energy", 0.0, 0.1)
	t.tween_property(l, "scale", Vector3.ONE * 0.01, 0.15)
	t.tween_callback(l.queue_free)
	var bud := _bong.find_child("Bud", true, false) as MeshInstance3D
	if bud != null and bud.material_override is StandardMaterial3D:
		var m := (bud.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.emission_enabled = true
		m.emission = Color(1.0, 0.35, 0.05)
		m.emission_energy_multiplier = 0.0
		bud.material_override = m
		var g := create_tween()
		g.tween_interval(0.4)
		g.tween_property(m, "emission_energy_multiplier", 2.5, 0.5)
		g.tween_interval(1.0)
		g.tween_property(m, "emission_energy_multiplier", 0.4, 1.0)


## Smoke out of his mouth, pushed the way he faces.
func exhale(amount: int = 60) -> void:
	_lean(false)
	var p := SpikeBong.smoke(amount, global_transform.basis.z * 0.9 + Vector3(0, 0.25, 0))
	get_tree().current_scene.add_child(p)
	p.global_position = global_transform * SpikeBong.LIPS
	p.emitting = true
	get_tree().create_timer(3.5, false).timeout.connect(p.queue_free)


func red_eyes(on: bool) -> void:
	for m in _eye_mats:
		m.set_shader_parameter(&"sclera", SpikeBong.RED_EYES if on else Color.WHITE)


func bong_away() -> void:
	if _bong == null:
		return
	var b := _bong
	_bong = null
	_lean(false)
	var t := create_tween()
	t.tween_property(b, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(b.queue_free)


## The long bubbling hit through the water (assets/audio/world/bong_bubble.wav).
func bong_hit() -> void:
	_sound_file("res://assets/audio/world/bong_bubble.wav", -4.0)


func _sound_file(path: String, db: float) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = stream
	a.unit_size = 4.0
	a.volume_db = db
	add_child(a)
	a.position = _lips
	a.play()
	a.finished.connect(a.queue_free)


# --- his face (world/spike_hoard.gd) -------------------------------------------------------------
# The animated model's own shape keys, looked at one by one (scenes/test/burp_look.gd).

const FACES := {
	&"calm": {}, &"grin": {"big_grin": 0.8, "l_wide": 0.2, "r_wide": 0.2}, &"glad": {"grin": 0.8, "l_happy": 1.0, "r_happy": 1.0},
	&"oh": {"mouth_O": 0.7, "l_wide": 1.0, "r_wide": 1.0}, &"full": {"mouth_full": 1.0, "lip_bite": 0.7, "l_wide": 1.0, "r_wide": 1.0},
	&"sad": {"l_sad": 0.8, "r_sad": 0.8, "l_frown": 0.5, "r_frown": 0.5}, &"smirk": {"l_smirk": 1.0}, &"burp": {"jaw_open": 1.0, "l_happy": 0.4, "r_happy": 0.4},
}
var _face := {}
var _face_now := {}
var _env := PackedFloat32Array()
var _env_at := -1.0
var _blink_in := 2.0
var _belly := 0.0
var _gaze := Vector2.ZERO
var _gaze_now := Vector2.ZERO
var _mesh: MeshInstance3D


func express(face: StringName) -> void:
	_face = FACES.get(face, {})


## His mouth to a line's loudness (PonyActing.envelope_of).
func talk(env: PackedFloat32Array) -> void:
	_env = env
	_env_at = 0.0


## How full he is, 0 to 1: his belly and then his cheeks.
func swell(k: float) -> void:
	_belly = k


## Where his eyes go: + is his left, and up.
func gaze(at: Vector2) -> void:
	_gaze = at


## Where things come out of him.
func mouth() -> Vector3:
	return global_transform * _lips_now()


func _act(delta: float) -> void:
	if _mesh == null:
		_mesh = _body.find_child("spike_body", true, false) as MeshInstance3D if _body != null else null
		if _mesh == null:
			return
	var want: Dictionary = _face.duplicate()
	if _env_at >= 0.0:
		_env_at += delta
		var i := int(_env_at * PonyActing.ENV_RATE)
		if i >= _env.size():
			_env_at = -1.0
		else:
			want["jaw_open"] = clampf(_env[i] * 1.1, 0.0, 0.75)
	if _belly > 0.0:
		want["mouth_full"] = maxf(float(want.get("mouth_full", 0.0)), _belly)
	if staged:
		_blink_in -= delta
		if _blink_in < 0.0:
			_blink_in = randf_range(2.2, 4.5)
		if _blink_in < 0.12 and not want.has("l_happy"):
			want["eye_closer_left"] = 1.0
			want["eye_closer_right"] = 1.0
	for key: String in want:
		if not _face_now.has(key):
			_face_now[key] = 0.0
	for key: String in _face_now.keys():
		var quick := 40.0 if key.begins_with("eye_closer") or key == "jaw_open" else 14.0
		var v := lerpf(_face_now[key], float(want.get(key, 0.0)), 1.0 - exp(-quick * delta))
		_face_now[key] = v
		var at := _mesh.find_blend_shape_by_name(key)
		if at >= 0:
			_mesh.set_blend_shape_value(at, v)
	_gaze_now = _gaze_now.lerp(_gaze, 1.0 - exp(-12.0 * delta))
	for m in _eye_mats:
		m.set_shader_parameter(&"gaze", _gaze_now)
	if _skeleton != null:
		var a := _skeleton.find_bone("Spine1")
		var b := _skeleton.find_bone("Spine2")
		if a >= 0 and b >= 0:
			var k := 1.0 + 0.42 * _belly
			_skeleton.set_bone_pose_scale(a, Vector3.ONE * k)
			_skeleton.set_bone_pose_scale(b, Vector3.ONE / k)
