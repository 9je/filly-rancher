class_name RainboomFlyer
extends Node
## RAINBOW DASH HERSELF, for the Rainboom sky (playtest 2026-12-21 N64: "Rainbowdahs animation
## in crash looks like shit"). She was a dozen drawn ellipses that only turned to follow the
## curve. This is her real body on a small stage of its own, seen from the side, flown by
## FlyPose (forelegs out, hind legs trailing, the wind in her mane) and the wing beat, rolling into her turns and
## tumbling when she booms. The menu draws texture() wherever she is.
##
## IT COSTS NOTHING WHEN THE GAME IS SHUT: the stage renders only between start() and stop().

const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")

const WingScript := preload("res://encounters/wing_open.gd")

const SIZE := Vector2i(512, 512)
const PONY: StringName = &"rainbowdash"
## The stage's height in metres, so the menu knows how big a pixel of her is.
const VIEW_METRES := 3.0

enum Mode { STAND, FLY, TUMBLE }

var _viewport: SubViewport
var _hinge: Node3D
var _body: Node3D
var _anim: AnimationPlayer
var _pose: FlyPose
var _wings: SkeletonModifier3D
var _ease: Tween
var _acting: PonyActing
var _mode := -1
var _wanted := -1
var _came := false
var _t := 0.0
var _roll := 0.0
var _speed := 0.0


func start() -> void:
	if _viewport == null:
		_build()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)
	_mode = -1
	set_mode(Mode.STAND)
	_look_for_her()


## She is read and put together by a worker, the first time (110 ms of the frame the board opened in); a moment later she
## stands there.
func _look_for_her() -> void:
	if _body != null or _came:
		return
	var data: PonyData = PonyInstanceScript.resolve_data(PONY)
	if not PonyVisualsScript.at_hand(data):
		return
	_came = true
	_stand_her_up(data)
	if _body != null:
		var mode := maxi(_wanted, Mode.STAND)
		_mode = -1
		set_mode(mode)


func stop() -> void:
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)


## Null on a checkout with no converted ponies.
func texture() -> Texture2D:
	return _viewport.get_texture() if _viewport != null and _body != null else null


func set_mode(mode: int) -> void:
	_wanted = mode
	if mode == _mode or _body == null:
		return
	_mode = mode
	_t = 0.0
	if _acting != null:
		_acting.express(&"happy" if mode == Mode.STAND else (&"determined" if mode == Mode.FLY else &"dazed"), 0.1)
	match mode:
		Mode.STAND:
			_play(&"idle")
			_air(0.0, 0.2)
		Mode.FLY:
			_play(&"idle")
			_air(1.0, 0.25)
		Mode.TUMBLE:
			_play(&"struggle")
			_air(1.0, 0.05, 0.25)


## How hard she is going, 0 to 1: faster beats, a deeper lean, a wilder roll.
func set_speed(k: float) -> void:
	_speed = clampf(k, 0.0, 1.0)


## Ease into the air (1) or out of it (0): the wings, and the flying pose (`legs`, or the same).
func _air(wings: float, seconds: float, legs: float = -1.0) -> void:
	if _pose == null:
		return
	PonyWings.set_spread(_body, wings > 0.0)
	if _ease != null:
		_ease.kill()
	_ease = create_tween().set_parallel()
	_ease.tween_property(_wings, "influence", wings, seconds)
	_ease.tween_property(_pose, "amount", wings if legs < 0.0 else legs, seconds)


func _play(clip: StringName) -> void:
	if _anim != null and _anim.has_animation(clip):
		_anim.play(clip, 0.15)


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_hinge = Node3D.new()
	_viewport.add_child(_hinge)
	# She faces -Z; the camera stands on her right and a little ahead, so she flies to the right
	# of the frame with her face turned to us.
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = VIEW_METRES
	cam.current = true
	_viewport.add_child(cam)
	cam.look_at_from_position(Vector3(5.0, 0.9, -2.1), Vector3(0.0, 0.05, 0.0), Vector3.UP)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42.0, 118.0, 0.0)
	key.light_energy = 0.95
	_viewport.add_child(key)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.90, 0.88, 1.0)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	env.environment = e
	_viewport.add_child(env)


func _stand_her_up(data: PonyData) -> void:
	_body = PonyVisualsScript.build(data) if data != null else null
	if _body == null:
		return
	_hinge.add_child(_body)
	ToonStylerScript.style(_body, &"pony", {})
	# Turned about her middle, not her hooves.
	_body.position = Vector3(0.0, -0.75, 0.0)
	_anim = _body.get_node_or_null(PonyVisualsScript.ANIMATION_PLAYER_PATH) as AnimationPlayer
	var rigs := _body.find_children("*", "Skeleton3D", true, false)
	if not rigs.is_empty():
		_wings = WingScript.attach(rigs[0] as Skeleton3D)
		_wings.set("lift", deg_to_rad(34.0))
		_wings.set("swing", deg_to_rad(40.0))
		_pose = FlyPose.new()
		rigs[0].add_child(_pose)
	_acting = PonyActing.attach(_body)


func _process(delta: float) -> void:
	if _hinge == null:
		return
	_look_for_her()
	_t += delta
	var want := 0.0
	match _mode:
		Mode.FLY:
			# She rocks from wing to wing on the climb, wider the faster she goes.
			want = sin(_t * 2.1) * (0.16 + 0.26 * _speed) + sin(_t * 5.3) * 0.05
			if _wings != null:
				_wings.set("rate", lerpf(2.6, 4.2, _speed))
			if _pose != null:
				_pose.wind = lerpf(5.0, 11.0, _speed)
		Mode.TUMBLE:
			want = _roll + delta * 9.0
	_roll = want if _mode == Mode.TUMBLE else lerpf(_roll, want, 1.0 - exp(-delta * 8.0))
	_hinge.rotation = Vector3(0.0, 0.0, _roll)


## THE SHOW'S FLYING SHAPE on her own rig (it faces +Z and its bones are its own, so
## pony_flight.gd's names do not fit it): forelegs reaching ahead, one a little behind the
## other, hind legs streaming back, mane and tail in the wind.
class FlyPose extends SkeletonModifier3D:
	var amount := 0.0
	var wind := 5.0
	var _t := 0.0

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		_t += clampf(get_process_delta_time(), 0.0, 0.1)
		var spring := sk.get_node_or_null(^"HairSpring") as SpringBoneSimulator3D
		if spring != null:
			var gust := 1.0 + 0.3 * sin(_t * 9.0) + 0.2 * sin(_t * 23.0 + 1.3)
			spring.external_force = (Vector3(0, 0, wind * gust) + Vector3.UP * 2.0) * amount
		if amount <= 0.001:
			return
		var swing := sin(_t * 7.0) * 5.0
		# Neck stretched out along the climb, chin kept up so her face stays with us.
		_turn(sk, "DEF_Neck1", 34.0)
		_turn(sk, "DEF_Head", -30.0)
		_turn(sk, "DEF_FrontUpperLeg.L", -78.0 - swing)
		_turn(sk, "DEF_LowerFrontLeg.L", 14.0)
		_turn(sk, "DEF_FrontUpperLeg.R", -58.0 + swing)
		_turn(sk, "DEF_LowerFrontLeg.R", 34.0)
		_turn(sk, "DEF_RearUpperLeg.L", 62.0 + swing)
		_turn(sk, "DEF_RearUpperLeg.R", 74.0 - swing)

	func _turn(sk: Skeleton3D, bone: String, degrees: float) -> void:
		var b := sk.find_bone(bone)
		if b < 0:
			return
		var gp := sk.get_bone_global_pose(b)
		gp.basis = Basis(Vector3.RIGHT, deg_to_rad(degrees * amount)) * gp.basis
		sk.set_bone_global_pose(b, gp)
