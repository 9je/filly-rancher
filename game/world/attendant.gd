class_name Attendant
extends StaticBody3D
## SOMEBODY BEHIND THE COUNTER: the vendor at the Market and the teller at the Palace. A
## dressed pony body standing still, and deliberately NOT a Pony.
##
## WHY NOT A PONY. The project's hardest rule is that no pony ever dies and that only
## Pony._state_leaving may free one, and the whole census the ranch gate asserts on is
## "how many ponies are standing in the world". A shopkeeper who was a Pony would be in
## that count, would be something the magic beam could take out of her own shop, and would
## have a leash, a detection area and a state machine she has no use for. So she is built
## exactly the way game/world/race_runner.gd builds a lane: PonyVisuals.build() for the
## body, StockTint for the colours, the idle clip, and nothing else. MagicBeam._is_grabbable()
## tests `body is Pony`, so there is nothing here for the beam to take.
##
## SHE IS SOLID, THOUGH. A StaticBody3D on CollisionLayers.PROPS with no mask, like a lamp
## post or a building: the player bumps into her instead of walking through her, and she is
## looking for nothing.
##
## NO DIALOGUE. Phase 3 slice 4 brings the talk box and the town NPCs; until then she is a
## place that is staffed, which is the whole of what this task is for.
##
## SHE IS COUNTED SEPARATELY. ranch.gd stands her under an `Attendants` node that is neither
## `Props` nor `Buildings`, so neither of the two numbers the ranch gate prints moves, and
## the report prints its own `RANCH attendants=` line beside them.

const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const StockTintScript := preload("res://systems/stock_tint.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const LayersScript := preload("res://world/collision_layers.gd")

## Her collider: roughly a pony, standing. Not measured off the model, deliberately, because
## a shopkeeper who is exactly her own silhouette is a shopkeeper the player gets wedged
## against; a simple capsule around her barrel is what a prop wants.
const BODY_RADIUS := 0.55
const BODY_HEIGHT := 1.60

var _model: Node3D = null
var _look: PonyLook = null



func _init() -> void:
	add_to_group(&"attendant")  # StageActor.clear_set() finds it by this.


## The look she was dressed in (her donor body and her colours), or null.
func pony_look() -> PonyLook:
	return _look
var _facing := Vector3.FORWARD


func _ready() -> void:
	collision_layer = LayersScript.PROPS
	collision_mask = 0
	_ensure_collider()


## Stand her up: `data` is the hidden record she is built from, `look` her palette indices
## and her base model (StockPalette.MANE_STYLES), and `facing` the direction she looks in.
## Returns whether a body was actually built; false on a checkout with no converted assets,
## which is a reported state and not an error (docs/ci.md section 4).
##
## Safe to call again: the previous body is replaced. Freed outright rather than
## queue_free()'d, for race_runner.gd's reason: a queued node is still among get_children()
## until the end of the frame, and "she has one body" would be false for that frame.
## The model she wears with that look.
static func model_of(look: Dictionary) -> String:
	var pony_look: PonyLook = PonyLook.from_stock(look) if not look.is_empty() else null
	return DonorTable.model_path(pony_look.donor) if pony_look != null \
		and pony_look.donor != &"" else StockPaletteScript.mane_style_path(int(look.get("mane_style", 0)))


func dress(data: PonyData, look: Dictionary, facing: Vector3) -> bool:
	if _model != null and is_instance_valid(_model):
		remove_child(_model)
		_model.free()
		_model = null
	if data == null:
		return false
	# HER OWN BODY AND HER OWN PAINT, the way every wild pony gets hers (P8, playtest
	# 2026-11-08 item 56: "a cloned crowd, same grey-purple coat, dark mane"). The old path
	# tinted the default body by the palette triple, which on the donor bodies came out the
	# same pony every time.
	var pony_look: PonyLook = PonyLook.from_stock(look) if not look.is_empty() else null
	_look = pony_look
	var model_path := model_of(look)
	var built: Node3D = PonyVisualsScript.build(data, model_path)
	if built == null:
		return false
	_model = built
	add_child(_model)
	# INDEX 0, ALWAYS -- matching game/actors/player/player.gd's own convention. _ready()
	# already gave her the "Body" CollisionShape3D before dress() is ever called, so a plain
	# add_child() would leave the model at index 1; every reader of "her body" (this file's
	# own tests included) reads it as get_child(0).
	move_child(_model, 0)
	if pony_look != null:
		PonyPaint.apply(_model, pony_look)
		_model.scale = PonyPaint.body_shape(pony_look)
	else:
		StockTintScript.apply(_model, StockPaletteScript.load_stock(), look)
	if facing.length_squared() > 0.0:
		_facing = facing.normalized()
		# The asset's forward is minus Z (baked in by tools/export_blend.py), the same
		# convention game/actors/pony/pony.gd and race_runner.gd turn by.
		rotation.y = atan2(-_facing.x, -_facing.z)
	var anim := _model.get_node_or_null(PonyVisualsScript.ANIMATION_PLAYER_PATH) \
		as AnimationPlayer
	if anim != null and anim.has_animation(&"idle"):
		anim.play(&"idle")
	return true


## EVERYTHING DRAWN OF HER, flattened to XZ in `frame` (a building's global transform, say):
## x across, y = that frame's z. Her collider is a capsule round her barrel, but a pony is
## longer than she is wide -- muzzle to tail about two metres -- so "her capsule clears the
## wall" is not "her hindquarters do" (playtest 2026-11-05 item 43). Empty when undressed.
func drawn_rect(frame: Transform3D) -> Rect2:
	var to_frame := frame.affine_inverse()
	var out := Rect2()
	var first := true
	if not has_model():
		return out
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null:
			continue
		var box: AABB = (to_frame * m.global_transform) * m.get_aabb()
		var r := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		out = r if first else out.merge(r)
		first = false
	return out


func has_model() -> bool:
	return _model != null and is_instance_valid(_model)


func facing() -> Vector3:
	return _facing


func _ensure_collider() -> void:
	if get_node_or_null(^"Body") != null:
		return
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	var shape := CollisionShape3D.new()
	shape.name = "Body"
	shape.shape = capsule
	shape.position = Vector3(0.0, BODY_HEIGHT * 0.5, 0.0)
	add_child(shape)


# --- a routine, so she is not a statue (PS5, playtest 2026-11-05 item 44: "Casino patrons
# frozen in place" [38]) ------------------------------------------------------------------------

## The clips she runs through between idles, and how long she idles between them (seconds).
const ROUTINE_GAP := Vector2(3.0, 9.0)
## How fast she walks to another machine, metres a second (the walk clip's own pace).
const WALK_SPEED := 1.1

var _routine: Array[StringName] = []
var _rng := RandomNumberGenerator.new()
var _until_next := 0.0
var _acting := 0.0
var _clips_started := 0
var _walk_to := Vector3.ZERO
var _walk_face := Vector3.ZERO
var _walking := false


## Give her a routine: `clips` she plays one at a time, every few seconds, starting at a time
## drawn from `seed_value` so the hall's patrons are never in step.
func start_routine(clips: Array[StringName], seed_value: int) -> void:
	_routine = []
	var anim := _anim()
	for c: StringName in clips:
		if anim == null or anim.has_animation(c):
			_routine.append(c)
	_rng.seed = seed_value
	_until_next = _rng.randf_range(0.5, ROUTINE_GAP.y)


func clips_started() -> int:
	return _clips_started


func is_walking() -> bool:
	return _walking


## Walk to `to` (this node's parent's space), then turn to look at `face`.
func walk_to(to: Vector3, face: Vector3) -> void:
	_walk_to = to
	_walk_face = face
	_walking = true
	_acting = 0.0
	_play(&"walk")


## One step of her routine (driven by whoever stands her: the Palace hall's tick_patrons()): walking, acting out a clip, or idling until the next one.
func tick(delta: float) -> void:
	if _walking:
		var to := _walk_to - position
		to.y = 0.0
		var step := WALK_SPEED * delta
		if to.length() <= step:
			position = Vector3(_walk_to.x, position.y, _walk_to.z)
			_walking = false
			_turn_to(_walk_face - position)
			_play(&"idle")
			_until_next = _rng.randf_range(ROUTINE_GAP.x, ROUTINE_GAP.y)
		else:
			position += to.normalized() * step
			_turn_to(to)
		return
	if _routine.is_empty():
		return
	if _acting > 0.0:
		_acting -= delta
		if _acting <= 0.0:
			_play(&"idle")
			_until_next = _rng.randf_range(ROUTINE_GAP.x, ROUTINE_GAP.y)
		return
	_until_next -= delta
	if _until_next > 0.0:
		return
	var clip: StringName = _routine[_rng.randi_range(0, _routine.size() - 1)]
	_play(clip)
	_clips_started += 1
	var anim := _anim()
	_acting = anim.get_animation(clip).length if anim != null and anim.has_animation(clip) else 2.0
	_acting = clampf(_acting, 1.0, 4.0)


func _turn_to(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length_squared() < 1e-6:
		return
	_facing = dir.normalized()
	rotation.y = atan2(-_facing.x, -_facing.z)


func _anim() -> AnimationPlayer:
	if _model == null or not is_instance_valid(_model):
		return null
	return _model.get_node_or_null(PonyVisualsScript.ANIMATION_PLAYER_PATH) as AnimationPlayer


func _play(clip: StringName) -> void:
	var anim := _anim()
	if anim != null and anim.has_animation(clip):
		anim.play(clip, 0.25)


# --- reacting to the room (plan 2026-12-08 C6) ----------------------------------------------------

## Over her head when she reacts: a gold star for a cheer, a little rain cloud for a groan (the
## icon set's own; no words float over anybody).
const CHEER_ICON := "star"
const GROAN_ICON := "rain"
const POP_HEIGHT := 2.35
## The confetti's colours: the Palace's rainbow.
const CONFETTI: Array[Color] = [Color(0.93, 0.25, 0.28), Color(0.97, 0.58, 0.20),
	Color(0.98, 0.86, 0.30), Color(0.36, 0.78, 0.40), Color(0.30, 0.58, 0.95),
	Color(0.62, 0.38, 0.86)]

var _react_tween: Tween = null
var _reacted := 0
var _last_reaction: StringName = &""


## How many times she has reacted, and to what last (for the suite).
func reactions() -> int:
	return _reacted


func last_reaction() -> StringName:
	return _last_reaction


## REACT to a big moment at the tables: turn to `toward` (her parent's space), wait `delay`
## seconds (so a row of regulars goes off like a wave, not in unison), then cheer (the hop clip,
## two bounces, a star and confetti) or groan (the head shake, a sag, a rain cloud). Plays under
## a paused tree too: the win usually lands while a casino menu has the world stopped, and the
## room around its edges should still go up.
func react(kind: StringName, toward: Vector3, delay: float = 0.0) -> void:
	if _walking:
		return
	_turn_to(toward - position)
	_reacted += 1
	_last_reaction = kind
	if _react_tween != null and _react_tween.is_valid():
		_react_tween.kill()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cheer := kind == &"cheer"
	var anim := _anim()
	var clip: StringName = &"hop" if cheer else &"shake"
	if anim != null and not anim.has_animation(clip):
		clip = &"laugh" if cheer else &"look"
	var hold := 1.8
	_acting = delay + hold + 0.2
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_react_tween = tw
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		_play(clip)
		_pop(cheer))
	if _model != null and is_instance_valid(_model):
		var base_y := 0.0
		if cheer:
			for i in 2:
				tw.tween_property(_model, "position:y", base_y + 0.26 - 0.08 * float(i), 0.17) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(_model, "position:y", base_y, 0.2) \
					.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_interval(hold - 0.74)
		else:
			# Her whole body sinks and tips forward a little: the sigh.
			tw.tween_property(_model, "position:y", base_y - 0.07, 0.35).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(_model, "rotation:x", deg_to_rad(-7.0), 0.35) \
				.set_trans(Tween.TRANS_SINE)
			tw.tween_interval(hold - 0.75)
			tw.tween_property(_model, "position:y", base_y, 0.4).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(_model, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	else:
		tw.tween_interval(hold)
	tw.tween_callback(func() -> void:
		_play(&"idle")
		process_mode = Node.PROCESS_MODE_INHERIT)


## The icon over her head, popping up and fading; confetti too on a cheer.
func _pop(cheer: bool) -> void:
	var icon := Sprite3D.new()
	icon.name = "ReactIcon"
	icon.texture = IconSet.texture(CHEER_ICON if cheer else GROAN_ICON, 128, false)
	icon.pixel_size = 0.0042
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.shaded = false
	icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	icon.position = Vector3(0.0, POP_HEIGHT, 0.0)
	icon.scale = Vector3.ONE * 0.2
	add_child(icon)
	var tw := icon.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(icon, "scale", Vector3.ONE * 1.15, 0.18).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "scale", Vector3.ONE, 0.12)
	tw.parallel().tween_property(icon, "position:y", POP_HEIGHT + 0.35, 1.3)
	tw.tween_property(icon, "modulate:a", 0.0, 0.35)
	tw.tween_callback(icon.queue_free)
	if cheer:
		add_child(_confetti())


func _confetti() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Confetti"
	p.position = Vector3(0.0, 1.9, 0.0)
	p.amount = 36
	p.lifetime = 1.4
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 2.6
	p.initial_velocity_max = 4.2
	p.gravity = Vector3(0, -6.5, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = m
	p.mesh = quad
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array()
	ramp.colors = PackedColorArray()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	for i in CONFETTI.size():
		ramp.add_point(float(i) / float(CONFETTI.size() - 1), CONFETTI[i])
	p.color_initial_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p
