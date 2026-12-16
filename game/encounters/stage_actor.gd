class_name StageActor
extends Node3D
## A SHOW PONY ON A SET, for cutscenes and encounter beats (cinema proof, 2026-12-15): her body
## styled as the game draws her, her face (PonyActing), her wings (PonyFlight), and a few
## verbs a scene needs: place, glide along a path, face something, play a clip, express.
## Not a gameplay Pony: no needs, no AI, no collision. A scene spawns one, uses it, frees it.

var id: StringName
var body: Node3D
var acting: PonyActing
var flight: PonyFlight
var anim: AnimationPlayer
var _move: Tween


static func spawn(parent: Node, pony_id: StringName, at: Vector3, yaw_deg: float = 0.0) -> StageActor:
	var a := StageActor.new()
	a.name = "Actor_%s" % pony_id
	a.id = pony_id
	parent.add_child(a)
	a.body = PonyVisuals.build(load("res://data/ponies/%s.tres" % pony_id))
	a.add_child(a.body)
	ToonStyler.style(a.body, &"pony", {})
	ToonStyler.cross_eyes(a.body, pony_id)
	var aps := a.body.find_children("*", "AnimationPlayer", true, false)
	a.anim = aps[0] as AnimationPlayer if not aps.is_empty() else null
	if a.anim != null:
		a.anim.play(&"idle")
	a.acting = PonyActing.attach(a.body)
	a.flight = PonyFlight.attach(a.body) if PonyWings.can_spread(a.body) else null
	a.global_position = at
	a.set_yaw(yaw_deg)
	return a


## The rigs face -Z; yaw 0 faces -Z, 90 faces -X.
func set_yaw(deg: float) -> void:
	rotation_degrees.y = deg


## Turn to face a world point (on the ground plane).
func face(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() < 0.001:
		return
	rotation.y = atan2(-d.x, -d.z)


func clip(name: StringName, blend: float = 0.15) -> void:
	if anim != null and anim.has_animation(name):
		anim.play(name, blend)


func express(face_name: StringName, snap: float = PonyActing.SNAP) -> void:
	acting.express(face_name, snap)


## Glide through world points over `seconds` (a straight run between each, linear in time).
func glide(points: Array, seconds: float, trans: Tween.TransitionType = Tween.TRANS_LINEAR,
		ease_type: Tween.EaseType = Tween.EASE_IN_OUT) -> Tween:
	if _move != null and _move.is_valid():
		_move.kill()
	_move = create_tween()
	var total := 0.0
	var prev := global_position
	var lens: Array[float] = []
	for p: Vector3 in points:
		lens.append(prev.distance_to(p))
		total += lens[-1]
		prev = p
	for i in points.size():
		var dt := seconds * (lens[i] / maxf(total, 0.0001))
		_move.tween_property(self, "global_position", points[i], dt).set_trans(trans).set_ease(ease_type)
	return _move


## Say a voice line: the take plays, her mouth follows its syllables, and the subtitle shows
## for as long as it lasts. Returns the take's length in seconds (0 if it is missing).
func speak(take: String, text: String, cin: Cinematic = null) -> float:
	var path := "res://assets/audio/voice/proof/%s.wav" % take
	var env := PonyActing.envelope_of(ProjectSettings.globalize_path(path))
	if env.is_empty():
		push_warning("StageActor.speak: no take at " + path)
		return 0.0
	var seconds := env.size() / PonyActing.ENV_RATE
	var stream := load(path) as AudioStream
	if stream != null:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"Master"
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)
	acting.say_line(env)
	if cin != null:
		cin.line(text)
		get_tree().create_timer(seconds + 0.35).timeout.connect(func() -> void:
			if cin.playing:
				cin.line(""))
	return seconds


func stop() -> void:
	if _move != null and _move.is_valid():
		_move.kill()


## A squash on impact: flattened along `axis` (local), back in `seconds`.
func squash(axis: Vector3 = Vector3(0, 0, 1), amount: float = 0.35, seconds: float = 0.22) -> void:
	var s := Vector3.ONE - axis.abs() * amount + (Vector3.ONE - axis.abs()) * amount * 0.4
	body.scale = s
	create_tween().tween_property(body, "scale", Vector3.ONE, seconds) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Where her face is, for cameras (midway between the eyes).
func face_point() -> Vector3:
	var sk := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sum := Vector3.ZERO
	var n := 0
	for b in ["LeftEye", "RightEye"]:
		var i := sk.find_bone(b)
		if i >= 0:
			sum += sk.global_transform * sk.get_bone_global_pose(i).origin
			n += 1
	if n == 0:
		return global_position + Vector3(0, 1.0, 0)
	return sum / n


## Clear the set: hide the game's own ponies within `radius` of `center` (they wander into
## shot) and stop them. Returns what to hand back to restore_set() when the scene ends.
static func clear_set(world: Node, center: Vector3, radius: float) -> Array:
	var hidden := []
	for n in world.find_children("*", "Node3D", true, false):
		var p := n as Node3D
		if (p is Pony or p is Npc or p is Attendant) and p.visible and p.global_position.distance_to(center) < radius:
			hidden.append([p, p.process_mode])
			p.visible = false
			p.process_mode = Node.PROCESS_MODE_DISABLED
	return hidden


static func restore_set(hidden: Array) -> void:
	for h in hidden:
		var p: Node3D = h[0]
		if is_instance_valid(p):
			p.visible = true
			p.process_mode = h[1]


## Check a flight or walk path against the world's collision: sweeps a ball the size of a
## pony's body along it and prints PATH_CLEAR or PATH_HIT (where and what), ignoring the last
## `skip_end` metres (a scene's own target, a wall she is meant to hit).
static func report_path(world: Node3D, from: Vector3, points: Array, skip_end: float = 0.0,
		radius: float = 0.45, lift: float = 0.6) -> bool:
	var space := world.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	var total := 0.0
	var prev := from
	for p: Vector3 in points:
		total += prev.distance_to(p)
		prev = p
	var clear := true
	var walked := 0.0
	prev = from
	for p: Vector3 in points:
		var seg := prev.distance_to(p)
		var n := maxi(1, int(seg / 0.25))
		for i in n + 1:
			var at := prev.lerp(p, float(i) / n)
			if walked + seg * float(i) / n > total - skip_end:
				break
			q.transform = Transform3D(Basis(), at + Vector3(0, lift, 0))
			var hits := space.intersect_shape(q, 4)
			for h in hits:
				var c: Object = h.collider
				if c is Pony or c is Npc or c is Attendant:
					continue
				print("PATH_HIT ", at, " ", c, " ", (c as Node).get_parent().name if c is Node else "")
				clear = false
				break
		walked += seg
		prev = p
	if clear:
		print("PATH_CLEAR")
	return clear
