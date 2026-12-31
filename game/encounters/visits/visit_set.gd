class_name VisitSet
extends Node3D
## A VISIT'S SET, IN HER OWN PEN (owner 2026-12-22: "I also don't like the scene starts from her
## out of the pen when she's in the pen"). It is put up while you are not looking (visit_scenes.gd),
## before the scene: her props are in the pen, and she herself is at her mark there, doing what the
## scene is about, so you see from across the yard that something is going on. Walking up to look
## starts it. The scene's actor takes over from her exactly where she stands and hands back to her
## exactly where it leaves her. The set comes down once you look away again.
##
## Places are said in the pen's own frame: `a` meters from the middle toward the gate, `b` toward
## the camera side (the side the gate leaf does not hang on), `h` up.

const HeadTurn := preload("res://encounters/head_turn.gd")

var id: StringName
var ranch: Node3D
var pen: Pen
## Her body in the pen (the game's own Pony), and whose it is.
var pony: Node3D
var uid: StringName
## Toward the gate; toward the camera side.
var out := Vector3(0, 0, 1)
var side := Vector3(1, 0, 0)
## Her head as the set holds it (the actor starts from the same).
var head: SkeletonModifier3D
var played := false
## The scene's own stand-in for her.
var actor: StageActor
var actor_head: SkeletonModifier3D
var cin: Cinematic
## Anything a scene wants to keep with its set.
var things := {}
var _hidden: Array = []
var _others: Array = []
## Which way each body held here faces.
var _ways := {}
var _check := 0.0


static func put_up(v: Dictionary, r: Node3D, p: Pen, body: Node3D, a_uid: StringName) -> VisitSet:
	var s := VisitSet.new()
	s.id = v["id"]
	s.name = "VisitSet_%s" % String(v["id"])
	s.ranch = r
	s.pen = p
	s.pony = body
	s.uid = a_uid
	s.set_meta(CanonScenes.STAYS, true)
	r.add_child(s)
	s.global_position = p.global_position
	s.out = way_out(p)
	s.side = Vector3(-s.out.z, 0.0, s.out.x)
	var hinge := p.get("_gate_hinge") as Node3D
	if hinge != null and s.side.dot(hinge.global_position - p.gate_point()) > 0.0:
		s.side = -s.side
	(load("res://actors/player/visit_scenes.gd") as GDScript).call("_script_of", v).call("dress", s)
	return s


static func way_out(p: Pen) -> Vector3:
	var o := p.gate_point() - p.global_position
	o.y = 0.0
	return o.normalized() if o.length() > 0.1 else Vector3(0, 0, 1)


## A point in the pen's frame, `h` over the pen's floor.
func at(a: float, b: float, h := 0.0) -> Vector3:
	return pen.global_position + out * a + side * b + Vector3(0, h, 0)


## The ground under a spot, on what a ray down hits (outside the gate the yard may slope).
func floor_at(a: float, b: float) -> Vector3:
	var p := at(a, b)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p - Vector3(0, 1.5, 0), 1)
	var hit := ranch.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else p


## She stands at (a, b) facing `way`, in `pose`, and stays there until the scene.
func hold(a: float, b: float, way: Vector3, pose: StringName = &"", pitch := 0.0) -> void:
	var y := pony.global_position.y
	pony.global_position = Vector3(at(a, b).x, y, at(a, b).z)
	pony.set(&"scene_hold", true)
	pony.set_meta(&"at_mark", true)
	pony.set(&"scene_pose", pose)
	if pony.has_method("_transition_to"):
		pony.call("_transition_to", Pony.State.IDLE)
	(pony as CharacterBody3D).velocity = Vector3.ZERO
	pony.call("face", way)
	_ways[pony] = way
	if pony.has_method("reset_tick_blend"):
		pony.call("reset_tick_blend")
	head = HeadTurn.attach(pony.get(&"visuals"))
	if head != null:
		head.set("pitch", pitch)


## Somepony else who lives in this pen waits at (a, b) too, out of the first shot's way.
func hold_too(body: Node3D, a: float, b: float, way: Vector3) -> void:
	body.global_position = Vector3(at(a, b).x, body.global_position.y, at(a, b).z)
	body.set(&"scene_hold", true)
	body.set_meta(&"at_mark", true)
	if body.has_method("_transition_to"):
		body.call("_transition_to", Pony.State.IDLE)
	(body as CharacterBody3D).velocity = Vector3.ZERO
	body.call("face", way)
	_ways[body] = way
	if body.has_method("reset_tick_blend"):
		body.call("reset_tick_blend")
	_others.append(body)


## They stay turned as they were put: you coming up to the gate turned her round, and the scene began from there
## (owner 2026-12-24: Applejack "eating apples facing the wrong way").
func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or actor != null:
		return
	_check = 0.25
	for body: Variant in _ways:
		if is_instance_valid(body) and bool((body as Node).get(&"scene_hold")):
			(body as Node).call("face", _ways[body])


func let_go() -> void:
	_ways.clear()
	for body: Variant in _others:
		if is_instance_valid(body):
			(body as Node).set(&"scene_hold", false)
			(body as Node).remove_meta(&"at_mark")
	_others = []
	if is_instance_valid(pony):
		pony.set(&"scene_hold", false)
		pony.remove_meta(&"at_mark")
		pony.set(&"scene_pose", &"")
	if head != null and is_instance_valid(head):
		head.queue_free()
	head = null


## A prop on the set, `h` over the floor, facing `way`.
func prop(what: StringName, a: float, b: float, h := 0.0, size := 1.0, way := Vector3.ZERO) -> Node3D:
	var n := GameProps.make(what)
	n.name = String(what).to_pascal_case()
	add_child(n)
	n.global_position = at(a, b, h)
	n.scale = Vector3.ONE * size
	if way != Vector3.ZERO:
		n.rotation.y = atan2(way.x, way.z)
	return n


const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")


## Something nopony walks through.
func block(a: float, b: float, radius: float, height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	cs.shape = cyl
	body.add_child(cs)
	add_child(body)
	body.global_position = at(a, b, height * 0.5)
	return body


# --- the scene ------------------------------------------------------------------------------

## The actor steps in for her: same place, same way round, same size, same clip at the same
## moment, same head. `body` is another body for her (Pinkie, flat-haired).
func step_in(body := "") -> StageActor:
	take_over(StageActor.spawn(ranch, pony.call("get_data").id, pony.global_position, 0.0, body))
	return actor


## `a` stands in for her from now on, starting as she is.
func take_over(a: StageActor) -> void:
	cin = Cinematic.shared(ranch.get_tree())
	actor = a
	var vis := pony.get(&"visuals") as Node3D
	actor.global_position = vis.global_position
	actor.global_rotation = Vector3(0, vis.global_rotation.y, 0)
	actor.scale = vis.global_basis.get_scale()
	var ap := pony.call("get_animation_player") as AnimationPlayer
	# (Not a hop or a nod she happens to be in the middle of: those end.)
	if ap != null and actor.anim != null and actor.anim.has_animation(ap.current_animation) \
			and (ap.current_animation == pony.get(&"scene_pose") \
			or ap.get_animation(ap.current_animation).loop_mode != Animation.LOOP_NONE):
		actor.anim.play(ap.current_animation, 0.0)
		actor.anim.seek(ap.current_animation_position, true)
	actor_head = HeadTurn.attach(actor.body)
	if head != null and actor_head != null:
		for k: String in ["pitch", "yaw", "roll"]:
			actor_head.set(k, head.get(k))
	pony.visible = false
	pony.process_mode = Node.PROCESS_MODE_DISABLED


## Another body on the actor, in place (the hair comes back).
func change_body(path := "") -> void:
	var clip: StringName = actor.anim.current_animation
	actor.wear(path)
	actor.clip(clip if clip != &"" else &"idle", 0.0)
	actor_head = HeadTurn.attach(actor.body)


## She is back in her own body, where and how the actor left her.
func step_out() -> void:
	if is_instance_valid(pony):
		var vis := pony.get(&"visuals") as Node3D
		if is_instance_valid(actor):
			pony.global_position = Vector3(actor.global_position.x, pony.global_position.y, actor.global_position.z)
			pony.call("face", -actor.global_basis.z)
			vis.rotation.x = 0.0
		if pony.has_method("reset_tick_blend"):
			pony.call("reset_tick_blend")
		# No "Howdy" on top of the scene she just had with you.
		pony.set(&"_home_gone", false)
		pony.visible = true
		pony.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(actor):
		actor.queue_free()
	actor = null
	let_go()


## THE FIRST SHOT: from the game's own camera, as it is, over to `to` looking at `look`: no cut,
## so what you were looking at is what the scene is about.
func glide_in(to: Vector3, look: Vector3, time: float, fov := 42.0) -> Dictionary:
	var cam := ranch.get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(look)
	# OVER the gate frame, never through it (owner's coordinator, 2026-12-22): enough of a bow that
	# the camera is well over the header as it crosses the fence line, and comes down inside.
	var a0 := (cam.global_position - pen.global_position).dot(out)
	var a1 := (to - pen.global_position).dot(out)
	var k := clampf((a0 - Pen.HALF_EXTENT) / maxf(a0 - a1, 0.1), 0.1, 0.9)
	var h := lerpf(cam.global_position.y, to.y, k) - pen.global_position.y
	var up := clampf((Pen.FENCE_HEIGHT + 1.7 - h) / sin(PI * k), 0.6, 4.0)
	return {"from": cam.global_position, "to": to, "look": cam.global_position - cam.global_basis.z * far,
		"look_to": look, "time": time, "fov": cam.fov, "fov_to": fov,
		"arc": side * 1.2 + Vector3(0, up, 0)}


## Plays the shots. The other ponies about are folded away at the first CUT, not at the first
## frame, when you would see them go. `keep`: actors of the scene's own.
func play(shots: Array, player: Node3D, keep: Array = []) -> void:
	var second: Dictionary = shots[1]
	var was: Callable = second.get("call", Callable())
	second["call"] = func() -> void:
		_clear(player, keep, shots)
		if was.is_valid():
			was.call()
	await cin.play(shots, {"freeze": [player], "skippable": Staging.skippable, "host": ranch})
	StageActor.restore_set(_hidden)
	_hidden = []


func _clear(player: Node3D, keep: Array, shots: Array) -> void:
	_hidden = StageActor.clear_set(ranch, pen.global_position, 30.0)
	# Her own body was hidden by step_in and comes back by step_out.
	_hidden = _hidden.filter(func(h: Array) -> bool: return h[0] != pony)
	# You are the one watching: not in these pictures (visit_scenes.gd shows you again after).
	player.visible = false
	# And if you came right in, just outside the gate, so nopony ends up standing in you.
	var d := player.global_position - pen.global_position
	if d.dot(out) < 4.6 and absf(d.dot(side)) < 4.6:
		player.global_position = floor_at(7.4, -2.2)
		if player.has_method("reset_tick_blend"):
			player.call("reset_tick_blend")
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		if s.get("from") is Vector3 and s != shots[0]:
			cams.append(s["from"])
	var k: Array = [actor, player, pen, self]
	k.append_array(keep)
	_hidden.append_array(StageActor.clear_view(ranch, cams, pen.global_position + Vector3(0, 0.9, 0), k, 0.3))
