extends Node
## NOPONY IS POSED WHERE NOBODY CAN SEE HER (lag 1A, 2026-12-31; docs/LAG.md). With every place open, forty bodies a frame had
## their hooves planted, their faces moved and their manes swung: seventeen of them stood hidden in a city that was not
## there yet, most of the others behind your back. Now, asked once a frame after the lens has moved:
##   neither she nor her shadow in the picture    her clip goes on five times a second (it ends when it would have, whoever
##                                                waits for it), and nothing laid over it is worked out
##   hidden                                       the same, and a clip that goes round and round waits till she is shown
## THE FRAME SHE IS SEEN AGAIN SHE IS POSED WHOLE BEFORE IT IS DRAWN: her clip where it would be by now, hooves, face, her
## mane hanging. Where she stands and what she does is not ours, and never stops.
## Seen is also: anypony shown while a film is on, and near a lens of its own (`watch`: a painting, a photograph).
## Ponies of the herd have their own say over their clips (pony.gd's detail tiers); only what lies over them is ours.
## No picture (tests): nopony rests, as in pony.gd. The node is the ranch's; without it nothing here does anything.

## She is as wide as this, with a frame of a fast turn.
const ROUND := 3.0
## How high she is, for her shadow, and the longest one that is looked for.
const TALL := 2.0
const LONGEST := 14.0
## Out of the picture this long before she rests.
const AFTER := 0.4
const EVERY := 0.2
const ReaderScript := preload("res://systems/reader.gd")

## Bodies built since the last frame.
static var _new: Array[WeakRef] = []
static var on := false
## For the tests.
static var even_unseen := false
static var _lenses: Array[WeakRef] = []

## The ranch's sun (its shadows).
var sun: DirectionalLight3D


class Body:
	var root: Node3D
	var sk: Skeleton3D
	var anim: AnimationPlayer
	var life: Node
	## Her clips are somepony else's business (pony.gd).
	var herd := false
	## Who has her detail to mind (pony.gd _update_detail), if anypony.
	var minder: Node
	var springs: Array[Node] = []
	var out := 0.0
	var rests := false
	var clip_rests := false
	var owed := 0.0
	## Where she was when she lay down to rest.
	var was := Transform3D()


var _all: Array[Body] = []
## How many rest now (for the probes).
var resting := 0


## Every body made goes through here (PonyVisuals.build).
static func mind(body: Node3D) -> void:
	if on:
		_new.append(weakref(body))


func _init() -> void:
	name = "Unseen"
	# After whoever moves the lens; and in a film that holds the world still.
	process_priority = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	on = even_unseen or not ReaderScript.no_picture


func _exit_tree() -> void:
	on = false
	_new.clear()
	for b in _all:
		if is_instance_valid(b.root):
			_wake(b, 0.0)
	_all.clear()


func _meet() -> void:
	var later: Array[WeakRef] = []
	for w in _new:
		var body := w.get_ref() as Node3D
		if body == null or body.is_queued_for_deletion():
			continue
		if not body.is_inside_tree():
			later.append(w)
			continue
		# (Your own, and those who sit for a portrait, are left alone.)
		if body.get_viewport() != get_viewport():
			continue
		var up := body.get_parent()
		var herd := false
		var minder: Node = null
		var yours := false
		for i in 3:
			if up == null:
				break
			herd = herd or up.has_method(&"show_full")
			if minder == null and (up.has_method(&"_update_detail") or up.has_method(&"_update_far")):
				minder = up
			yours = yours or up.is_in_group(&"player") or up.has_method(&"get_magic_beam")
			up = up.get_parent()
		if yours:
			continue
		var sks := body.find_children("*", "Skeleton3D", true, false)
		if sks.is_empty():
			continue
		var b := Body.new()
		b.root = body
		b.sk = sks[0]
		b.herd = herd
		b.minder = minder
		var aps := body.find_children("*", "AnimationPlayer", true, false)
		b.anim = aps[0] if not aps.is_empty() else null
		_all.append(b)
	_new = later


func _process(delta: float) -> void:
	if not _new.is_empty():
		_meet()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var planes := cam.get_frustum()
	var film := Cinematic.is_playing()
	var shade := _shade()
	var eyes := _others()
	resting = 0
	var gone := false
	for b in _all:
		if not is_instance_valid(b.root) or not is_instance_valid(b.sk):
			gone = true
			continue
		if not b.root.is_inside_tree():
			continue
		var shown := b.root.is_visible_in_tree()
		if shown:
			var at := b.root.global_position + Vector3.UP
			var seen := film or _in_picture(planes, at)
			if not seen and shade != Vector3.ZERO:
				seen = _in_picture(planes, at + shade * 0.5) or _in_picture(planes, at + shade)
			if not seen and not eyes.is_empty():
				seen = eyes.any(func(c: Camera3D) -> bool: return c.global_position.distance_squared_to(at) < 1600.0)
			if seen:
				b.out = 0.0
				if b.rests:
					# (And this frame, which her clip has not had: she came back behind by as much as the frame she lay down in was
					# longer or shorter than this one, 5 cm of a leg on a busy PC, 2026-12-31.)
					b.owed += delta
					_wake(b, delta)
				continue
		if not b.rests:
			b.out += delta
			if b.out < AFTER:
				continue
			_rest(b)
			resting += 1
			# (Her clip has had this frame already.)
			continue
		resting += 1
		if b.clip_rests and is_instance_valid(b.anim) and b.anim.can_process():
			b.owed += delta
			if b.owed >= EVERY and (shown or not _goes_round(b.anim)):
				_go_on(b)
	if gone:
		_all = _all.filter(func(b: Body) -> bool: return is_instance_valid(b.root) and is_instance_valid(b.sk))


## From her to the tip of her shadow, or nothing.
func _shade() -> Vector3:
	if not is_instance_valid(sun) or not sun.shadow_enabled or not sun.is_visible_in_tree():
		return Vector3.ZERO
	var d := -sun.global_basis.z
	if d.y > -0.05:
		return Vector3.ZERO
	return (d * (TALL / -d.y)).limit_length(LONGEST)


## A lens besides the picture's own that looks at the same world (gala_sitting.gd, vegas_coaster.gd).
static func watch(cam: Camera3D) -> void:
	_lenses.append(weakref(cam))


func _others() -> Array[Camera3D]:
	var out: Array[Camera3D] = []
	for i in range(_lenses.size() - 1, -1, -1):
		var c := _lenses[i].get_ref() as Camera3D
		if c == null:
			_lenses.remove_at(i)
		elif c.is_inside_tree() and c.get_viewport() is SubViewport \
				and (c.get_viewport() as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
			out.append(c)
	return out


static func _in_picture(planes: Array[Plane], p: Vector3) -> bool:
	for f in planes:
		if f.distance_to(p) > ROUND:
			return false
	return true


static func _goes_round(anim: AnimationPlayer) -> bool:
	var clip := anim.current_animation
	return clip != "" and anim.has_animation(clip) and anim.get_animation(clip).loop_mode != Animation.LOOP_NONE \
		and anim.get_queue().is_empty()


func _rest(b: Body) -> void:
	b.rests = true
	b.was = b.root.global_transform
	if b.sk.modifier_callback_mode_process == Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE:
		b.sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	if not b.herd and is_instance_valid(b.anim) and b.anim.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE:
		b.clip_rests = true
		b.owed = 0.0
		b.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


## The clip, up to now: it ends when it would have, whoever waits for it.
func _go_on(b: Body) -> void:
	var by := b.owed
	b.owed = 0.0
	if by > 4.0 and _goes_round(b.anim):
		# (Hidden for a day: only where in the round it is matters.)
		by = 2.0 + fmod(by, maxf(0.1, b.anim.current_animation_length / maxf(0.01, absf(b.anim.speed_scale))))
	if by > 0.0 and b.anim.active and b.anim.is_playing():
		b.anim.advance(by)


func _clip_back(b: Body) -> void:
	b.clip_rests = false
	if not is_instance_valid(b.anim):
		return
	_go_on(b)
	if b.anim.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		b.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE


func _wake(b: Body, delta: float) -> void:
	b.rests = false
	b.out = 0.0
	# (Her ink line goes by how far the lens is, looked at a few times a second: after a cut she stood without it for a frame.)
	if is_instance_valid(b.minder) and b.minder.is_physics_processing():
		b.minder.call(&"_update_detail" if b.herd else &"_update_far")
	if b.clip_rests:
		_clip_back(b)
	if b.sk.modifier_callback_mode_process != Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL:
		return
	b.sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	if delta <= 0.0 or not b.sk.can_process():
		return
	# Where she lay down, her mane still hangs as it did; anywhere else it hangs anew.
	var moved := not b.was.is_equal_approx(b.root.global_transform)
	for m in b.sk.get_children():
		if m is SpringBoneSimulator3D:
			if moved:
				(m as SpringBoneSimulator3D).reset()
		elif m.has_method(&"awake"):
			m.call(&"awake")
	# (Worked out at the end of this frame, before it is drawn. The skeletons have had their turn in it already.)
	b.sk.advance(delta)
