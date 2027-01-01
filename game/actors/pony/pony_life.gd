extends HoofPlanter
## WHAT EVERYPONY IN A SCENE DOES WITHOUT BEING TOLD (owner 2026-12-24: "another step up across everything ... every
## cutscene or animation needs work"). A scene says where she stands, which clip she plays and what she says; between those she
## was a statue: a clip started on the same frame as her neighbor's, a body that started and stopped like a chess
## piece, a turn done in one frame, eyes on nothing while somepony spoke to her. This lies over any clip, first in
## the line of her skeleton's modifiers, so her hooves, her face and her hair all follow from it:
##   weight    her body hangs back as she sets off, runs on as she stops, sinks as she lands, and shifts from
##             leg to leg as she stands; her hooves stay where the clip put them (HoofPlanter's own legs)
##   breath    her own pace, never her neighbor's
##   turning   a turn a scene makes in one frame is seen as steps round, her head first
##   heeding   her eyes go to whoever speaks, then her head, an ear with it; speaking, she looks at whom she
##             speaks to, and away now and then
##   gait      her stride goes at the speed she is moved at, and she stands when she has stopped
## Quiet where a scene acts for itself: a head it turns (head_turn.gd, face_dials.gd) or eyes it sets are left alone.
## `calm` 0..1 is how much of it she shows (a statue: 0).
const GaitScript := preload("res://systems/gait.gd")
const HeadTurnScript := preload("res://encounters/head_turn.gd")
const DialsScript := preload("res://encounters/visits/face_dials.gd")
const GROUP := &"pony_life"
const LOW: Array[StringName] = [&"sit", &"lie", &"sleep", &"cower"]
const GAITS := GaitScript.MOVING
const EARSHOT := 11.0
const SEEN := 22.0
## How far she turns her head of her own accord, and the widest she would bother to.
const HEAD_YAW := 0.42
const HEAD_PITCH := 0.2
const CONE := 1.25

@export var calm := 1.0
## Whom her eyes are on now, for a scene that asks (null: nopony).
var heeds: Node3D
## A scene's own word on whom she looks at (a Node3D), or that she looks at nopony (false).
var attention: Variant = null
## The thing a scene moves: its place and turn are what she answers to.
var mover: Node3D
## Who walks, where that is not what turns (a townspony: her body walks, her Visuals turn).
var walker: Node3D
var anim: AnimationPlayer
## Her own stride and stops (off for the player, who has hers from player.gd).
var gaits := true

var _rng := RandomNumberGenerator.new()
var _face: PonyFace
var _acting: PonyActing
var _flight: PonyFlight
var _neck := -1
var _head := -1
var _t := 0.0
var _rate := 1.0
var _was := Vector3.INF
var _v := Vector3.ZERO
var _cut := -1
## The body's own spring: off where the clip has it (x side, y up, z ahead, in her frame), and its speed.
var _off := Vector3.ZERO
var _off_v := Vector3.ZERO
var _tip := 0.0
var _tip_v := 0.0
var _stand := Vector2.ZERO
var _stand_to := Vector2.ZERO
var _shift_in := 1.0
var _lag := 0.0
var _look := Vector2.ZERO
var _look_v := Vector2.ZERO
var _want := Vector2.ZERO
var _want_t := 0.0
var _glance := 0.0
var _glance_in := 3.0
var _aside := Vector2.ZERO
var _heed_in := 0.0
var _eyes_mine := false
var _nod := 0.0
var _nod_v := 0.0
var _went := false
var _drift := 0.0
var _hearing := false
var _slow := 0.0
var _set_rate := false
var _stepping := false
var _clip_was: StringName = &""
## Each hoof on the ground stays on its spot: [down, where (in the space she is moved in), how far off the clip it is
## held, where it was under her, the lowest it goes].
var _hold: Array = []
const HOLD_REACH := 0.17
var _soles: Array = []


## `on` is the built body; `mover_` what the scene moves (the actor, or the player's Visuals).
static func attach(on: Node3D, mover_: Node3D, her_anim: AnimationPlayer) -> Node:
	var sks := on.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk := sks[0] as Skeleton3D
	var l: Node = sk.get_node_or_null(^"Life")
	if l == null:
		l = (load("res://actors/pony/pony_life.gd") as GDScript).new()
		l.name = "Life"
		sk.add_child(l)
		# Before her hooves, her face and her hair: they answer to it.
		sk.move_child(l, 0)
	l.set(&"mover", mover_)
	l.set(&"anim", her_anim)
	return l


func _ready() -> void:
	add_to_group(GROUP)
	_rng.randomize()
	_rate = _rng.randf_range(0.85, 1.18)
	_t = _rng.randf() * 20.0
	_shift_in = _rng.randf_range(0.6, 4.0)
	_glance_in = _rng.randf_range(2.0, 6.0)


## Seen again (systems/unseen.gd): nothing carries over from where she was, and if she has stopped she stands.
func awake() -> void:
	_was = Vector3.INF
	_slow = 1.0


## Hers for one scene (Cinematic): a held pony's skeleton goes on being posed.
func lend(held: bool) -> void:
	calm = 0.0
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_IDLE).tween_property(self, "calm", 1.0, 0.5)
	var sk := get_skeleton()
	if held and sk != null:
		_was_mode = sk.process_mode
		sk.process_mode = Node.PROCESS_MODE_ALWAYS


func leave() -> void:
	_round(-_lag)
	if _eyes_mine and is_instance_valid(_face):
		_face.gaze_at = Vector3.INF
	if _was_mode >= 0 and get_skeleton() != null:
		get_skeleton().process_mode = _was_mode as Node.ProcessMode
	name = &"LifeLeft"
	queue_free()


var _was_mode := -1


## Something hit the ground, or a door, near them all (Cinematic.kick): they all feel it.
func jolt(amount: float) -> void:
	if calm <= 0.0:
		return
	var k := clampf(amount * 6.0, 0.25, 1.0) * _rng.randf_range(0.8, 1.15) * calm
	_off_v.y -= 0.75 * k
	_nod_v += 2.2 * k
	if _acting != null:
		_acting.blink()


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or mover == null or not is_instance_valid(mover) or calm <= 0.0:
		return
	if sk != _bound_to:
		_bind(sk)
		_neck = maxi(sk.find_bone("Neck"), sk.find_bone("DEF_Neck1"))
		_head = maxi(sk.find_bone("Head"), sk.find_bone("DEF_Head"))
		_face = sk.get_node_or_null(^"Face") as PonyFace
		_flight = sk.get_node_or_null(^"Flight") as PonyFlight
		_acting = sk.get_parent().get_node_or_null(^"Acting") as PonyActing
	var dt := clampf(delta, 0.0, 0.05)
	if dt <= 0.0:
		return
	_t += dt * _rate
	# In play, about the valley: only near enough to be seen (a tenth of a millisecond each, and there are twenty).
	if not Cinematic.is_playing():
		var eye := get_viewport().get_camera_3d()
		if eye != null and eye.global_position.distance_squared_to(mover.global_position) > SEEN * SEEN or not mover.is_visible_in_tree():
			_was = Vector3.INF
			if _lag != 0.0:
				_round(-_lag)
			return
	_feel(dt)
	_find_floor(dt)
	_heed(sk, dt)
	var clip := StringName(anim.current_animation) if anim != null else &""
	var up := _flight != null and _flight.amount > 0.01 or absf(_v.y) > 0.7
	if not up and not clip in LOW and _legs.size() == 4 and _pelvis >= 0:
		_weigh(sk, clip)
	elif not up and clip in LOW and _pelvis >= 0 and absf(_drop) > 0.004:
		var gp := sk.get_bone_global_pose(_pelvis)
		gp.origin += sk.global_basis.inverse() * Vector3(0, _drop, 0)
		sk.set_bone_global_pose(_pelvis, gp)
	_breathe(sk, clip in LOW)


## On boards a scene has stood her on, a hand's breadth over them as often as not, she stands ON them. (On the grass
## that is HoofPlanter's.)
func _find_floor(dt: float) -> void:
	_floor_in -= dt
	if _floor_in <= 0.0:
		_floor_in = 0.2
		_drop_to = 0.0
		var at := mover.global_position
		var on_grass := default_ground.is_valid() and absf(float(default_ground.call(at.x, at.z)) - at.y) < OFF_TERRAIN
		if not on_grass and absf(_v.y) < 0.2:
			var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at - Vector3(0, 0.3, 0))
			var out: Array[RID] = []
			for i in 3:
				q.exclude = out
				var hit := mover.get_world_3d().direct_space_state.intersect_ray(q)
				if hit.is_empty():
					break
				if hit.collider is CharacterBody3D or (hit.normal as Vector3).y < 0.9:
					out.append(hit.rid)
					continue
				var gap: float = (hit.position as Vector3).y - at.y
				_drop_to = gap if absf(gap) > 0.012 and absf(gap) < 0.14 else 0.0
				break
		if _floor_new:
			_floor_new = false
			_drop = _drop_to
	_drop = lerpf(_drop, _drop_to, 1.0 - exp(-dt * 10.0))


var _drop := 0.0
var _drop_to := 0.0
var _floor_in := 0.0
var _floor_new := true


## Where she is being moved, and what that does to a body.
func _feel(dt: float) -> void:
	# Within what carries her: riding a cart she stands still.
	var at := (walker if is_instance_valid(walker) else mover).position
	var cut := Cinematic.cuts
	if _was == Vector3.INF or cut != _cut or at.distance_to(_was) > 1.2:
		# A cut, or she was put somewhere: nothing carries over.
		_cut = cut
		_was = at
		_v = Vector3.ZERO
		_round(-_lag)
		_hold.clear()
		_floor_new = true
		_floor_in = 0.0
		_off_v = Vector3.ZERO
		_off = Vector3(_off.x, 0, 0)
		_tip = 0.0
		_tip_v = 0.0
		return
	var v := (at - _was) / dt
	_was = at
	var a := (v - _v) / dt
	_v = _v.lerp(v, 1.0 - exp(-dt * 18.0))
	# (A body moved in the physics step stands still in every other picture of a 144 Hz screen. That is no stop.)
	_still = 0.0 if Vector2(v.x, v.z).length() > 0.35 else _still + dt
	_since += dt
	var here := mover.global_basis.orthonormalized().inverse() * a.limit_length(26.0)
	# Hung back by what sets her off, thrown on by what stops her, over a spring that goes a little past.
	var pull := -here * Vector3(0.9, 0.35, 0.9)
	if absf(_v.y) > 0.7 or absf(v.y) > 0.7:
		pull = Vector3(0, clampf(-here.y * 0.5, -12.0, 0.0), 0)
	_off_v += (pull - _off * 190.0 - _off_v * 15.0) * dt
	_off += _off_v * dt
	_off = Vector3(clampf(_off.x, -0.05, 0.05), clampf(_off.y, -0.09, 0.025), clampf(_off.z, -0.07, 0.07))
	_tip_v += (here.z * 1.6 - _tip * 170.0 - _tip_v * 13.0) * dt
	_tip = clampf(_tip + _tip_v * dt, -0.10, 0.10)
	_nod_v += (-_nod * 120.0 - _nod_v * 12.0) * dt
	_nod = clampf(_nod + _nod_v * dt, -0.2, 0.25)
	if absf(_lag) > 0.0:
		var quick := clampf(absf(_lag) * 3.4 + 1.1, 1.4, 6.5)
		_round(move_toward(_lag, 0.0, quick * dt) - _lag)
	# She shifts from leg to leg.
	_shift_in -= dt
	if _shift_in <= 0.0:
		_shift_in = _rng.randf_range(2.6, 6.5)
		_stand_to = Vector2(_rng.randf_range(0.007, 0.018) * (-1.0 if _stand_to.x > 0.0 else 1.0), _rng.randf_range(-0.008, 0.008))
	_stand = _stand.lerp(_stand_to, 1.0 - exp(-dt * 2.6))
	_stride(dt)


## How long another gait would have suited her better, and how long before she takes it.
var _other := 0.0
const STAYS := 0.16
## Having just changed of herself, she waits this long before she does again.
const STAYS_ON := 0.45
## Not moved for this long, she has stopped.
const STOOD := 0.025
var _since := 9.0
## Over the ground in this frame alone (_v comes after it: stopped from a gallop, she was off again at a walk on what was left of it).
var _still := 0.0


## The gait her legs took of themselves, in place of the one she was told.
var _took: StringName = &""


func took(clip: StringName) -> bool:
	return clip != &"" and clip == _took


## Her stride is the one that covers this ground; stopped, she stands.
func _stride(dt: float) -> void:
	if not gaits or anim == null:
		return
	var clip := StringName(anim.current_animation)
	var flat := Vector2(_v.x, _v.z).length()
	if clip != _clip_was:
		# Down before up, and back before off.
		if clip in [&"jump", &"hop", &"gallop", &"sprint", &"rear"]:
			_off_v += Vector3(0, -1.0, 0.45)
		_clip_was = clip
		_slow = 0.0
		if not clip in GAITS:
			_went = false
		if _set_rate and not clip in GAITS:
			anim.speed_scale = 1.0
			_set_rate = false
	if _flight != null and _flight.amount > 0.01:
		return
	if clip in GAITS and not _stepping:
		var size := maxf(0.2, mover.global_basis.get_scale().y * get_skeleton().scale.y)
		if flat > 0.25:
			_went = true
			_slow = 0.0
			# The gait that covers this ground: walked at a gallop's pace, her legs could not keep up with her.
			var pace := flat / size / maxf(0.1, GaitScript.clip_speed(clip))
			if pace > 1.7 or pace < 0.4:
				var better := GaitScript.clip_for_speed(flat / size, clip == &"gallop")
				# (Getting up to speed or slowing down she passes through all of them: only one she stays in for a moment. Pokey Pierce
				# went through eight in three seconds, 2026-12-31. Far too fast for her legs, she does not wait.)
				_other = _other + dt if better != clip and pace < 3.0 else (1.0 if better != clip else 0.0)
				if better != clip and _other >= (STAYS if _since > STAYS_ON else STAYS_ON) and better in GAITS and anim.has_animation(better):
					_other = 0.0
					_since = 0.0
					GaitBlend.step_into(anim, better)
					_took = better
					clip = better
					_clip_was = better
			else:
				_other = 0.0
			anim.speed_scale = GaitScript.playback_scale_for_clip(clip, flat / size)
			_set_rate = true
		elif _went:
			_slow += dt
			if _slow > 0.07 and anim.has_animation(&"idle"):
				anim.speed_scale = 1.0
				_set_rate = false
				anim.play(&"idle", 0.22)
				_went = false
	# Moved along while she only stands there: she walks it. (The Mayor came at the last press like a chess piece.)
	# (Nothing playing at all is the same: Lyra came home up the road stiff as a board, her trot asked for before she had one.)
	var idle := clip == &"idle" or clip == &"talk" or clip == &"" and (anim.assigned_animation == "" or StringName(anim.assigned_animation) in GAITS)
	if clip == &"" and idle and flat < 0.1 and anim.has_animation(&"idle"):
		anim.play(&"idle", 0.2)
	if idle and flat > 0.35 and _still < STOOD and flat < 4.5 and absf(_v.y) < 0.4 and not _stepping:
		_drift += dt
		if _drift > 0.07:
			var go := GaitScript.clip_for_speed(flat / maxf(0.2, mover.global_basis.get_scale().y * get_skeleton().scale.y))
			if go in GAITS and anim.has_animation(go):
				GaitBlend.step_into(anim, go)
				_went = true
				_clip_was = go
				_drift = 0.0
	else:
		_drift = 0.0
	# Coming round takes steps.
	if absf(_lag) > 0.45 and clip == &"idle" and flat < 0.1 and anim.has_animation(&"walk"):
		_stepping = true
		anim.play(&"amble" if anim.has_animation(&"amble") else &"walk", 0.08)
		anim.speed_scale = 1.7
	elif _stepping and (absf(_lag) < 0.12 or not clip in [&"amble", &"walk"]):
		_stepping = false
		anim.speed_scale = 1.0
		if clip in [&"amble", &"walk"]:
			anim.play(&"idle", 0.2)


# --- her body ---------------------------------------------------------------------------------------------------------

## The scene turned her by `by` in one frame, on camera: her body stays as it was and comes round to it.
func turned(by: float) -> void:
	if calm > 0.0 and absf(by) > 0.1:
		_round(by)


## Behind a cut: all the way round, now.
func come_round() -> void:
	_round(-_lag)


func _round(by: float) -> void:
	var body := get_skeleton().get_parent() as Node3D if get_skeleton() != null else null
	if body == null or by == 0.0:
		return
	var to := wrapf(_lag + by, -PI, PI)
	body.rotation.y -= to - _lag
	_lag = to


func _weigh(sk: Skeleton3D, clip: StringName) -> void:
	var inv := sk.global_basis.orthonormalized().inverse()
	var standing := 1.0 if clip == &"idle" or clip == &"talk" or clip == &"look" else 0.35
	var breath := sin(_t * TAU * 0.27)
	var o := mover.global_basis.orthonormalized() * Vector3(_off.x + _stand.x * standing, _off.y + breath * 0.0035 * standing, _off.z + _stand.y * standing)
	o = inv * o * calm / maxf(0.2, sk.global_basis.get_scale().y)
	var feet: Array[Vector3] = []
	var soles: Array[Vector3] = []
	var fall := sk.global_basis.inverse() * Vector3(0, _drop, 0)
	o += fall
	var held := false
	for i in _legs.size():
		var foot := sk.get_bone_global_pose(_legs[i][2]).origin
		var sole := _sole(sk, i)
		var off := _held(sk, i, sole, clip in GAITS)
		soles.append(sole + off + fall)
		held = held or off.length_squared() > 1e-7
		feet.append(foot + off + fall)
	if not held and o.length() < 0.0004 and absf(_tip) < 0.002:
		return
	var gp := sk.get_bone_global_pose(_pelvis)
	# (Skeleton space: she faces +Z, her right is -X.) Tipped about her middle.
	var side := inv * mover.global_basis.x.normalized()
	var turn := Basis(side, _tip * calm) * Basis(inv * mover.global_basis.z.normalized(), -_stand.x * 0.9 * standing * calm)
	var mid := gp.origin
	for f in feet:
		mid = mid if feet.is_empty() else mid + (f - gp.origin) * Vector3(0.25, 0, 0.25)
	sk.set_bone_global_pose(_pelvis, Transform3D(turn, mid - turn * mid + o) * gp)
	for i in _legs.size():
		_place(sk, _legs[i], feet[i])
		if held:
			# Bending the leg tips the hoof: once more, for what stands on the ground.
			_place(sk, _legs[i], sk.get_bone_global_pose(_legs[i][2]).origin + soles[i] - _sole(sk, i))


## The bottom of hoof `i` (the cast's fore hoof hangs from a bone past its wrist).
func _sole(sk: Skeleton3D, i: int) -> Vector3:
	if _soles.is_empty():
		for k in _legs.size():
			var b := int(_legs[k][2])
			for tip: String in [["LeftBall"], ["RightBall"], [], []][k]:
				b = maxi(sk.find_bone(tip), b) if sk.find_bone(tip) >= 0 else b
			var rest := sk.get_bone_global_rest(b)
			_soles.append([b, rest.affine_inverse() * Vector3(rest.origin.x, 0, rest.origin.z)])
	return sk.get_bone_global_pose(_soles[i][0]) * (_soles[i][1] as Vector3)


## How far from where the clip has it a hoof is kept, so that it does not slide while it carries her (skeleton space).
func _held(sk: Skeleton3D, i: int, foot: Vector3, striding: bool) -> Vector3:
	while _hold.size() <= i:
		_hold.append([false, Vector3.ZERO, Vector3.ZERO, foot, foot.y])
	var h: Array = _hold[i]
	var dt := clampf(get_process_delta_time(), 0.001, 0.05)
	var back := foot.z < (h[3] as Vector3).z - 0.0005
	h[3] = foot
	h[4] = minf(lerpf(h[4], foot.y, dt * 0.5), foot.y)
	var carrier := (walker if is_instance_valid(walker) else mover).get_parent() as Node3D
	var to := (carrier.global_transform.affine_inverse() if carrier != null else Transform3D()) * sk.global_transform
	var p := to * foot
	var off: Vector3 = h[2]
	if striding and back and foot.y < float(h[4]) + 0.03 / maxf(0.2, sk.global_basis.get_scale().y):
		if not h[0]:
			h[0] = true
			h[1] = p + off
		off = (h[1] as Vector3) - p
		off.y = 0.0
		if off.length() > HOLD_REACH:
			h[0] = false
			off = off.limit_length(HOLD_REACH)
	else:
		h[0] = false
		off *= exp(-dt * 15.0)
	h[2] = off
	return to.basis.inverse() * off


func _breathe(sk: Skeleton3D, low: bool) -> void:
	var k := (1.0 if not low else 0.8) * calm
	var talk := 0.0
	if _acting != null and _acting.is_talking():
		# Words move her head: up a little on the loud ones, never on a beat.
		talk = sin(_t * 7.3) * 0.035 + sin(_t * 4.1 + 1.0) * 0.03
	var up := (sin(_t * TAU * 0.27 - 0.7) * 0.014 + sin(_t * TAU * 0.11) * 0.010) * k + _nod + talk * k
	var side := sin(_t * TAU * 0.087 + 1.3) * 0.018 * k
	var cock := sin(_t * TAU * 0.061) * 0.016 * k
	for b: int in [_neck, _head]:
		if b < 0:
			continue
		var gp := sk.get_bone_global_pose(b)
		gp.basis = Basis(Vector3.UP, side + _look.x * 0.5) * Basis(Vector3.RIGHT, up * 0.5 + _look.y * 0.5) * Basis(Vector3.BACK, cock) * gp.basis
		sk.set_bone_global_pose(b, gp)


# --- whom she heeds ---------------------------------------------------------------------------------------------------

## A head or eyes the scene is turning itself.
func _acted(sk: Skeleton3D) -> bool:
	for m in sk.get_children():
		if m.get_script() == HeadTurnScript and (absf(float(m.get("yaw"))) > 0.01 or absf(float(m.get("pitch"))) > 0.01 or absf(float(m.get("roll"))) > 0.01):
			return true
		if m.get_script() == DialsScript and float(m.get("weight")) > 0.01:
			return true
	return _face != null and (_face.look_target != Vector3.INF and _face.look_weight > 0.0 or _face.eyes_closed or _face.gaze_offset.length() > 0.004)


func _heed(sk: Skeleton3D, dt: float) -> void:
	var clip := StringName(anim.current_animation) if anim != null else &""
	var told := is_instance_valid(attention) and attention is Node3D
	var free := told or not _acted(sk) and not (attention is bool) and not clip in [&"sleep", &"cower", &"gallop", &"sprint", &"graze", &"struggle", &"rear"]
	_heed_in -= dt
	if _heed_in <= 0.0:
		_heed_in = 0.12 + _rng.randf() * 0.12
		var was: Variant = heeds if is_instance_valid(heeds) else null
		var now: Variant = (attention if told else _whom(sk)) if free else null
		heeds = now
		if now != was and now != null and _face != null and _rng.randf() < 0.6:
			# An ear goes round to it first.
			_face.set(&"_ear_next", 0.0)
	# When they have said it, a nod, as often as not.
	var said := false
	if is_instance_valid(heeds) and Cinematic.is_playing():
		for l: Node in get_tree().get_nodes_in_group(GROUP):
			if is_same(l.get(&"mover"), heeds):
				var a: Variant = l.get(&"_acting")
				said = is_instance_valid(a) and (a as PonyActing).is_talking()
				break
	if _hearing and not said and heeds != null and _rng.randf() < 0.45:
		_nod_v += _rng.randf_range(1.2, 1.9)
	_hearing = said
	var to := Vector2.ZERO
	if is_instance_valid(heeds):
		var p := _eyes_of(heeds)
		var d := sk.global_transform.affine_inverse() * p - sk.get_bone_global_pose(_head).origin
		var yaw := atan2(d.x, d.z)
		var pitch := -atan2(d.y, Vector2(d.x, d.z).length())
		var fade := 1.0 - smoothstep(CONE * 0.75, CONE, absf(yaw))
		to = Vector2(clampf(yaw * 0.62, -HEAD_YAW, HEAD_YAW), clampf(pitch * 0.6, -HEAD_PITCH, HEAD_PITCH)) * fade
		# Nopony stares: a look aside now and then, longer when she is the one talking.
		_glance_in -= dt
		if _glance_in <= 0.0:
			_glance = _rng.randf_range(0.5, 1.1)
			_glance_in = _rng.randf_range(3.2, 7.5)
			_aside = Vector2(_rng.randf_range(0.14, 0.26) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(-0.03, 0.08))
		_glance = maxf(0.0, _glance - dt)
		if _glance > 0.0:
			to += _aside
		if _face != null and fade > 0.05:
			_face.gaze_at = p if _glance <= 0.0 else p + sk.global_basis.orthonormalized() * Vector3(_aside.x * 5.0, -_aside.y * 4.0, 0)
			_eyes_mine = true
	elif _eyes_mine and _face != null:
		_face.gaze_at = Vector3.INF
		_eyes_mine = false
	# Her eyes went at once; her head comes after them.
	if to.distance_to(_want) > 0.05:
		_want_t += dt
		if _want_t > 0.13:
			_want = to
			_want_t = 0.0
	else:
		_want = to
	_look_v += ((_want - _look) * 62.0 - _look_v * 13.5) * dt
	_look += _look_v * dt


static func _eyes_of(n: Node3D) -> Vector3:
	return n.call(&"face_point") if n.has_method(&"face_point") and n.is_inside_tree() else n.global_position + Vector3(0, 1.15, 0)


## Whoever is speaking; speaking herself, or with nopony speaking, the one she is turned to.
func _whom(sk: Skeleton3D) -> Node3D:
	if not Cinematic.is_playing():
		return null
	var from := mover.global_position
	var ahead := sk.global_basis.z.normalized()
	var best: Node3D = null
	var least := INF
	for l: Node in get_tree().get_nodes_in_group(GROUP):
		if l == self:
			continue
		var o: Variant = l.get(&"mover")
		if not is_instance_valid(o) or not (o as Node3D).is_visible_in_tree():
			continue
		var m := o as Node3D
		var d := m.global_position - from
		var far := d.length()
		if far > EARSHOT or far < 0.3 or absf(d.y) > 3.0:
			continue
		var off := absf(ahead.signed_angle_to(Vector3(d.x, 0, d.z).normalized(), Vector3.UP))
		if off > CONE:
			continue
		var a := Alive.or_null(l.get(&"_acting")) as PonyActing
		var score := far + off * 3.0 - (20.0 if a != null and is_instance_valid(a) and a.is_talking() else 0.0)
		if score < least and (far < 6.0 or score < 0.0):
			least = score
			best = m
	return best
