extends Node3D
## THE GUESTS (world/gala_story.gd): twelve of them, and the same twelve in every room; nopony notices.
## They stand where they are put, turn their heads when something is not done, bow when somepony does,
## and go round the ballroom two by two.

const Folk := preload("res://world/gala_folk.gd")
const BarkScript := preload("res://ui/bark.gd")
const GaitScript := preload("res://systems/gait.gd")
const BEAT := 0.6

const MANY := 12

## Whose guests: gala_folk.gd's "guest"s, or its "tourist"s.
var cast := "guest"
var place: Node3D
## Holders; a guest's body is her holder's first child.
var who: Array[Node3D] = []
var rest: Array[float] = []
## Whom they are all looking at, if they are, and since when.
var _at: Node3D
var _since := 0.0
## The nearest so many of them; the rest have not noticed.
var _many := MANY
var _lookers: Array[Node3D] = []
## Round the floor two by two: how many couples, and the music's time.
var couples := 0
var music_at: Callable
var round_r := 9.6
## To and fro across the garden walk: [guest, from, to, seconds, phase]
var lanes: Array = []
var frozen := false


func setup(place_: Node3D) -> void:
	name = "Guests"
	place = place_


func pieces() -> Array[Callable]:
	var out: Array[Callable] = []
	for i in MANY:
		out.append(_make.bind(i))
		for k in Folk.CLOTHE_IN:
			out.append(_clothe.bind(i, k))
	return out


static func donor(i: int) -> String:
	return Folk.GUESTS[i][0].donor


func _make(i: int) -> void:
	var n := Node3D.new()
	n.name = "Guest%d" % i
	add_child(n)
	Folk.bare("%s%d" % [cast, i], n)
	n.visible = false
	who.append(n)
	rest.append(0.0)


## In frames of their own: a body and its clothes in one were 38 ms.
func _clothe(i: int, k: int) -> void:
	Folk.clothe_step(who[i].get_child(0), "%s%d" % [cast, i], k)


static func anim(n: Node3D) -> AnimationPlayer:
	if n is StageActor:
		return (n as StageActor).anim
	for c in n.get_children():
		var a := c.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
		if a != null:
			return a
	return null


static func clip(n: Node3D, id: StringName, blend := 0.2) -> void:
	var a := anim(n)
	if a != null and a.has_animation(id):
		a.speed_scale = 1.0
	if a != null and a.has_animation(id) and a.current_animation != id:
		a.play(id, blend)
		a.seek(fposmod(float(n.get_index()) * 0.37, 1.0) * a.current_animation_length, true)


func clear() -> void:
	lanes.clear()
	couples = 0
	frozen = false
	_at = null
	for n in who:
		n.visible = false


func stand(i: int, x: float, z: float, toward: Vector2, id := &"idle") -> void:
	var n := who[i % MANY]
	n.visible = true
	n.global_position = place.call("at", x, z)
	n.rotation = Vector3(0, atan2(-(toward.x - x), -(toward.y - z)), 0)
	rest[i % MANY] = n.rotation.y
	clip(n, id, 0.0)
	face(n, &"happy")


## Her face, if her body has one.
static func face(n: Node3D, id: StringName) -> void:
	var body := _body(n)
	if body != null:
		PonyActing.attach(body).express(id)


## Heads turn; null, and they turn away again.
func stare(at: Node3D, many := MANY) -> void:
	_at = at
	_since = 0.0
	_lookers.clear()
	if at != null:
		_lookers.assign(who.filter(func(n: Node3D) -> bool: return n.visible))
		_lookers.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(at.global_position) < b.global_position.distance_to(at.global_position))
		_lookers.resize(mini(many, _lookers.size()))


func nearest(p: Vector3) -> Node3D:
	var best: Node3D
	for n in who:
		if n.visible and (best == null or n.global_position.distance_to(p) < best.global_position.distance_to(p)):
			best = n
	return best


## Past here a guest goes without her drawn line, as the valley's ponies do: it is a draw for every piece of her.
const LINE_FAR := 21.0
var _bare: Array[Dictionary] = []
var _line_t := 0.0
func _lines() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	while _bare.size() < who.size():
		_bare.append({})
	for i in who.size():
		if not who[i].visible:
			continue
		var d := who[i].global_position.distance_to(cam.global_position) * cam.fov / 60.0
		var near := d < LINE_FAR if _bare[i].is_empty() else d < LINE_FAR - 2.0
		if near == not _bare[i].is_empty():
			ToonStyler.wear_outline(who[i].find_children("*", "MeshInstance3D", true, false), near, _bare[i])


func _process(delta: float) -> void:
	if who.size() < MANY or not who[0].is_inside_tree():
		return
	_since += delta
	_line_t -= delta
	if _line_t < 0.0:
		_line_t = 0.3
		_lines()
	if couples > 0:
		_waltz()
	for r: Array in lanes:
		_stroll(r, delta)
	for i in who.size():
		var n := who[i]
		if not n.visible or i < couples * 2:
			continue
		var want := rest[i]
		if _at != null and is_instance_valid(_at) and n in _lookers:
			var d := _at.global_position - n.global_position
			# The near ones first, and it goes on through the room.
			if _since > d.length() * 0.05:
				want = atan2(-d.x, -d.z)
		elif lanes.any(func(r: Array) -> bool: return r[0] == i):
			continue
		n.rotation.y = lerp_angle(n.rotation.y, want, 1.0 - exp(-7.0 * delta))


func _waltz() -> void:
	var t: float = music_at.call() if music_at.is_valid() else Time.get_ticks_msec() / 1000.0
	var beat := t / BEAT
	# A step on every beat, the first the longest.
	var bar := floorf(beat / 3.0)
	var in_bar := beat - bar * 3.0
	var gone := bar + smoothstep(0.0, 1.0, in_bar) * 0.55 + smoothstep(1.0, 2.0, in_bar) * 0.25 + smoothstep(2.0, 3.0, in_bar) * 0.2
	for c in couples:
		var a := TAU * c / couples - gone * 0.17
		var spin := gone * PI * 0.5 + c
		var mid: Vector3 = place.call("at", cos(a) * round_r, place.get("BZ") + sin(a) * round_r * 1.12)
		for k in 2:
			var n := who[c * 2 + k]
			var side := Vector3(cos(spin + PI * k), 0, sin(spin + PI * k)) * 0.85
			n.global_position = mid + side + Vector3(0, 0.05 * absf(sin(PI * in_bar)), 0)
			n.rotation.y = atan2(side.x, side.z)
			clip(n, &"walk" if in_bar < 3.0 else &"idle")


func _stroll(r: Array, delta: float) -> void:
	var n := who[r[0]]
	n.visible = true
	if frozen:
		clip(n, &"idle")
		return
	r[4] = float(r[4]) + delta / float(r[3])
	var k := fposmod(float(r[4]), 2.0)
	var a: Vector2 = r[1]
	var b: Vector2 = r[2]
	var p := a.lerp(b, k if k < 1.0 else 2.0 - k)
	var way := (b - a) * (1.0 if k < 1.0 else -1.0)
	n.global_position = place.call("at", p.x, p.y)
	if delta <= 0.0:
		n.rotation.y = atan2(-way.x, -way.y)
	if _at == null:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-way.x, -way.y), 1.0 - exp(-6.0 * delta))
	# In a hurry, and her hooves go as fast as she does.
	var speed := way.length() / float(r[3])
	var a_ := anim(n)
	var gait := &"trot" if speed > 1.4 and a_ != null and a_.has_animation(&"trot") else &"walk"
	clip(n, gait)
	if a_ != null:
		a_.speed_scale = GaitScript.playback_scale_for_clip(gait, speed)


## Off they go, from where they would be by now (else a scene's first frame shows them somewhere else).
func stroll(lanes_: Array) -> void:
	lanes = lanes_
	for r: Array in lanes:
		_stroll(r, 0.0)


# --- manners --------------------------------------------------------------------------------------

## One of the five, on anypony: the body, not where she stands, is what moves.
static func manner(n: Node3D, id: String, secs := 0.5) -> void:
	var body := _body(n)
	if body == null:
		return
	if body.has_meta(&"manner") and (body.get_meta(&"manner") as Tween).is_valid():
		(body.get_meta(&"manner") as Tween).kill()
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	var tw := body.create_tween()
	body.set_meta(&"manner", tw)
	var up := secs * 0.30
	var hold := secs * 0.30
	var rot := Vector3.ZERO
	var pos := Vector3.ZERO
	match id:
		"down":
			rot = Vector3(-0.36, 0, 0)
			pos = Vector3(0, -0.02, 0.10)
		"up":
			rot = Vector3(0.42, 0, 0)
			pos = Vector3(0, 0.10, 0.05)
		"left":
			rot = Vector3(0, 0.62, 0.20)
			pos = Vector3(-0.16, 0, 0)
		"right":
			rot = Vector3(0, -0.62, -0.20)
			pos = Vector3(0.16, 0, 0)
		"laugh":
			var a := anim(n)
			if a != null and a.has_animation(&"laugh"):
				a.play(&"laugh", 0.08)
				a.seek(0.0, true)
			tw.tween_interval(maxf(secs, 0.7))
			tw.tween_callback(func() -> void: clip(n, &"idle"))
			return
	tw.set_parallel(true)
	tw.tween_property(body, "rotation", rot, up).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position", pos, up).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(hold)
	tw.set_parallel(true)
	tw.tween_property(body, "rotation", Vector3.ZERO, secs * 0.36).set_trans(Tween.TRANS_SINE)
	tw.tween_property(body, "position", Vector3.ZERO, secs * 0.36).set_trans(Tween.TRANS_SINE)


## The part of her that leans: under a player's Visuals, the model.
static func _body(n: Node3D) -> Node3D:
	if n is StageActor:
		return (n as StageActor).body
	for c in n.get_children():
		if c is Node3D and c.get_node_or_null(^"AnimationPlayer") != null:
			return c
	return null


func all(id: String, secs := 0.9, spread := 0.0, from := Vector3.INF) -> void:
	for n in who:
		if n.visible:
			var wait := 0.0 if from == Vector3.INF else n.global_position.distance_to(from) * spread
			var tw := create_tween()
			tw.tween_interval(wait + randf() * 0.08)
			tw.tween_callback(func() -> void: manner(n, id, secs))


func bark(i: int, text: String, secs := 2.4) -> void:
	if who[i % MANY].visible:
		BarkScript.pop(who[i % MANY], text, secs)
