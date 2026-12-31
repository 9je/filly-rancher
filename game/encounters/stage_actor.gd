class_name StageActor
extends Node3D
## A SHOW PONY ON A SET, for cutscenes and encounter beats (cinema proof, 2026-12-15): her body
## styled as the game draws her, her face (PonyActing), her wings (PonyFlight), and a few
## verbs a scene needs: place, glide along a path, face something, play a clip, express.
## Not a gameplay Pony: no needs, no AI, no collision. A scene spawns one, uses it, frees it.

## The group of animals that wander about on their own, whoever's they are.
const LOOSE := &"loose_animal"
## Everypony in a scene: the camera work keeps the player's body out of theirs (cinematic.gd).
const CAST := &"scene_cast"
const PlacedScript := preload("res://systems/placed.gd")


const SolidScript := preload("res://encounters/actor_solid.gd")
## Off the ground by this much she takes no room on it.
const UP_THERE := 1.2


func _enter_tree() -> void:
	add_to_group(CAST)
	BodySpace.join(self)
	if _solid == null:
		_solid = SolidScript.new()
		add_child(_solid, false, INTERNAL_MODE_BACK)


func _exit_tree() -> void:
	BodySpace.leave(self)


var _solid: Node3D = null


## The room she takes: the herd goes round her, and she is never slid off her mark (weight 0). None while she is out of
## the picture, up in the air, or with somepony she is meant to touch.
func body_footprint() -> Dictionary:
	if body == null or not is_instance_valid(body) or not body.is_visible_in_tree() or has_meta(&"meant_to_touch"):
		return {}
	var at := global_position
	if Pony.ground_height.is_valid():
		if at.distance_squared_to(_floor_at) > 0.04:
			_floor_at = at
			_floor_y = float(Pony.ground_height.call(at.x, at.z))
		if at.y - _floor_y > UP_THERE:
			return {}
	var s := absf(global_basis.get_scale().x)
	var on := global_basis.z * Vector3(1, 0, 1)
	return {"at": Vector3(at.x, 0.0, at.z), "y": at.y, "heading": on.normalized() if on.length_squared() > 1e-6 else Vector3.FORWARD,
		"half": BodySpace.HALF * s, "radius": BodySpace.RADIUS * s, "weight": 0.0, "id": get_instance_id()}


var _floor_at := Vector3.INF
var _floor_y := 0.0

var id: StringName
var body: Node3D
var acting: PonyActing
var flight: PonyFlight
var anim: AnimationPlayer
## What she does of her own accord (actors/pony/pony_life.gd): weight, breath, whom she looks at.
var life: Node
const PonyLifeScript := preload("res://actors/pony/pony_life.gd")
var _move: Tween


## Can she be stood up without a stop? The first asking has her model read and her body put together on
## other threads (PonyVisuals.order; 50 to 150 ms on the spot): ask again till it is so.
static func at_hand(pony_id: StringName) -> bool:
	var data := load("res://data/ponies/%s.tres" % pony_id) as PonyData
	PonyVisuals.order(data)
	return PonyVisuals.ordered_ready(data) and PonyVisuals.ordered_painted(data)


## The same, for a scene that is called by the clock: with no picture there is no stop to save her from.
static func may_stand(pony_id: StringName) -> bool:
	return preload("res://systems/reader.gd").no_picture or at_hand(pony_id)


## THOSE WHO ARE NOT COMING BACK: sent, taken by the Collectors and not brought out, or lost on the big night (ranch.gd).
## A story asks this before anypony has a part in it. (The Collectors' own were on the shore and in the crowd next day.)
static func gone(ranch: Object) -> Array:
	for m: StringName in [&"_gone_named_ids", &"_delivered_named_ids"]:
		if ranch != null and ranch.has_method(m):
			return ranch.call(m)
	return []


static func is_gone(ranch: Object, pony_id: StringName) -> bool:
	return gone(ranch).any(func(s: Variant) -> bool: return StringName(str(s)) == pony_id)


static func spawn(parent: Node, pony_id: StringName, at: Vector3, yaw_deg: float = 0.0,
		body_path := "") -> StageActor:
	var from := BootClock.now()
	var a := StageActor.new()
	a.name = "Actor_%s" % pony_id
	a.id = pony_id
	parent.add_child(a)
	a.wear(body_path)
	a.global_position = at
	a.set_yaw(yaw_deg)
	BootClock.lap("actor " + pony_id if BootClock.on else "", from)
	return a


## Put a body on her: her own ("") or another model of her (Pinkie with her hair flat). Called
## again, it changes the one she has.
func wear(body_path := "") -> void:
	var a := self
	if a.body != null:
		a.remove_child(a.body)
		a.body.queue_free()
	var pony_id := id
	a.body = PonyVisuals.build(load("res://data/ponies/%s.tres" % pony_id), body_path, {}, true)
	a.add_child(a.body)
	ToonStyler.style(a.body, &"pony", {})
	ToonStyler.cross_eyes(a.body, pony_id)
	var aps := a.body.find_children("*", "AnimationPlayer", true, false)
	a.anim = aps[0] as AnimationPlayer if not aps.is_empty() else null
	if a.anim != null:
		# A walk goes on till it is stopped (owner 2026-12-24, "glitching on her way out"): some rigs' trots came
		# in as a single stride, and she slid the rest of the way in its last pose.
		for gait: StringName in [&"idle", &"walk", &"trot", &"gallop"]:
			if a.anim.has_animation(gait):
				a.anim.get_animation(gait).loop_mode = Animation.LOOP_LINEAR
		a.anim.play(&"idle")
		_own_time(&"idle")
	a.acting = PonyActing.attach(a.body)
	a.flight = PonyFlight.attach(a.body) if PonyWings.can_spread(a.body) else null
	a.life = PonyLifeScript.attach(a.body, a, a.anim)
	# Wings get a soft light band (take 5 review: a flapping wing crossed the hard toon step
	# every beat, so its shading strobed light-dark-light, frame to frame).
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name).to_lower()
		if not ("wing" in nm or nm.begins_with("circle")) or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m != null and m.shader != null and m.shader.code.contains("band_softness"):
				var w := (preload("res://systems/same_paint.gd")).of(m)
				w.set_shader_parameter(&"band_softness", 0.3)
				# (And the one without an ink line that she wears far off.)
				var bare := m.get_meta(ToonStyler.BARE_META, null) as ShaderMaterial
				if bare != null:
					bare = (preload("res://systems/same_paint.gd")).of(bare)
					bare.set_shader_parameter(&"band_softness", 0.3)
					w.set_meta(ToonStyler.BARE_META, bare)
				mi.set_surface_override_material(i, w)


## The rigs face -Z; yaw 0 faces -Z, 90 faces -X.
func set_yaw(deg: float) -> void:
	_come_to(deg_to_rad(deg))


## Turned in one frame in the middle of a shot, she is seen to come round to it (actors/pony/pony_life.gd).
func _come_to(yaw: float) -> void:
	var was := rotation.y
	rotation.y = yaw
	if life == null:
		return
	if Cinematic.on_camera():
		life.call(&"turned", angle_difference(was, yaw))
	else:
		life.call(&"come_round")


## Turn to face a world point (on the ground plane).
func face(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() < 0.001:
		return
	_come_to(atan2(-d.x, -d.z))


func clip(name: StringName, blend: float = 0.15) -> void:
	if anim != null and anim.has_animation(name):
		var on := anim.current_animation == name
		# ASKED FOR THE SAME GAIT AGAIN, and her own legs have taken the one that covers this ground (pony_life.gd): leave them.
		# Asked every frame she went gallop, sprint, gallop, sprint, and never got through a stride (the duel, 2026-12-31).
		if not on and name == _asked_gait and life != null and anim.is_playing() and life.took(anim.current_animation):
			return
		_asked_gait = name if name in GAITS_ASKED else &""
		anim.play(name, blend)
		if not on:
			_own_time(name)


var _asked_gait: StringName = &""
const GAITS_ASKED := preload("res://systems/gait.gd").MOVING


## A clip that goes round begins somewhere of her own in it: no two in step.
const ROUND: Array[StringName] = [&"idle", &"sit", &"lie", &"sleep", &"walk", &"trot", &"gallop"]


func _own_time(name: StringName) -> void:
	if name in ROUND and anim.get_animation(name).loop_mode != Animation.LOOP_NONE:
		anim.seek(randf() * anim.get_animation(name).length)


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
	var env := PonyActing.envelope_of(path)
	if env.is_empty():
		# No recorded take yet (a pony whose voice is still to be picked): the line plays
		# as a caption with her mouth moving to a made-up envelope, silent.
		env = _quiet_envelope(text)
	var seconds := env.size() / PonyActing.ENV_RATE
	# Whoever is talking finishes first (ui/bark.gd talks()).
	var bark := load("res://ui/bark.gd") as GDScript
	var wait := float(bark.call("talk_left")) if cin != null and cin.playing else 0.0
	bark.call("talks", get_tree(), id, wait + seconds)
	if wait > 0.02:
		Cinematic.cue(self).tween_callback(_speak_now.bind(path, env, text, cin)).set_delay(wait)
	else:
		_speak_now(path, env, text, cin)
	return maxf(wait, 0.0) + seconds


func _speak_now(path: String, env: PackedFloat32Array, text: String, cin: Cinematic) -> void:
	var seconds := env.size() / PonyActing.ENV_RATE
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream != null:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"Voice"  # the Voice slider is hers too
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)
		(load("res://ui/bark.gd") as GDScript).call("take_over", id, player)
	acting.say_line(env)
	if cin != null:
		cin.line(text, id)
		cin.speaking = text
		get_tree().create_timer(seconds + 0.35, false).timeout.connect(func() -> void:
			# Only her own line: a later one is not hers to clear.
			if cin.speaking == text:
				cin.speaking = ""
				if cin.playing:
					cin.line(""))


## A mouth envelope for a line with no take: one open-close per syllable-ish chunk, soft.
static func _quiet_envelope(text: String) -> PackedFloat32Array:
	var env := PackedFloat32Array()
	var per := int(PonyActing.ENV_RATE * 0.16)
	for ch in text:
		if ch == " " or ch == "." or ch == "," or ch == "!" or ch == "?":
			for i in int(per * (2.0 if ch == "." else 0.5)):
				env.append(0.0)
		elif "aeiouyAEIOUY".contains(ch):
			for i in per:
				env.append(0.55 * sin(PI * float(i) / per))
	return env


## The same body, out of a set (or an actor) that is being freed this very frame: somepony who can go on from here.
func step_out(into: Node) -> StageActor:
	var b := StageActor.new()
	b.name = name
	b.id = id
	b.twin = twin
	into.add_child(b)
	b.global_transform = global_transform
	stop()
	for c in get_children():
		if not c.is_queued_for_deletion():
			remove_child(c)
			b.add_child(c)
	b.body = body
	b.anim = anim
	b.acting = acting
	b.flight = flight
	b.life = life
	if life != null:
		life.set(&"mover", b)
	return b


func stop() -> void:
	if _move != null and _move.is_valid():
		_move.kill()


## A squash on impact: flattened along `axis` (local), back in `seconds`.
func squash(axis: Vector3 = Vector3(0, 0, 1), amount: float = 0.35, seconds: float = 0.22) -> void:
	var s := Vector3.ONE - axis.abs() * amount + (Vector3.ONE - axis.abs()) * amount * 0.4
	body.scale = s
	# A slow damped bounce, not TRANS_ELASTIC: elastic rang faster than 30 fps can show, so
	# each frame caught her at a different squash and she flickered flat-tall-flat (owner,
	# take 5, Trixie: "the flickering on her character looks terrible"). About 2.5 wobbles a
	# second, gone by `seconds` (at least half a second, so it always reads as a bounce).
	var t := maxf(seconds, 0.5)
	var d := s - Vector3.ONE
	create_tween().tween_method(func(k: float) -> void:
		var x := k * t
		body.scale = Vector3.ONE + d * exp(-5.0 * x / t) * cos(TAU * 2.5 * x), 0.0, 1.0, t)


var _bones: Skeleton3D
var _bones_of := 0


## Where her face is, for cameras (midway between the eyes).
func face_point() -> Vector3:
	if body == null:
		return global_position + Vector3(0, 1.0, 0)
	if _bones_of != body.get_instance_id():
		_bones_of = body.get_instance_id()
		_bones = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sk := _bones
	var sum := Vector3.ZERO
	var n := 0
	# Both rig families: the show-accurate rigs name them LeftEye/RightEye; the ReVAmped rigs
	# have no eye bone on the eye (CON_Eye.L/.R are look-at controls a metre in front of the
	# face), so their eyelid bones stand in, measured on Fluttershy: upper and lower lid of
	# each eye average to the middle of it.
	for pair in [["LeftEye", "RightEye"], ["CON_UpperEyelid.L", "CON_LowerEyelid.L",
			"CON_UpperEyelid.R", "CON_LowerEyelid.R"]]:
		for b: String in pair:
			var i := sk.find_bone(b)
			if i >= 0:
				sum += sk.global_transform * sk.get_bone_global_pose(i).origin
				n += 1
		if n > 0:
			break
	if n == 0:
		return global_position + Vector3(0, 1.0, 0)
	return sum / n


# --- somepony out of the picture ----------------------------------------------------------------------

const AWAY := &"put_away"
## What clear_set() and clear_view() have folded away and nopony has put back yet.
static var _folded: Array = []
static var _idle := 0.0
## No film on for this long, and a set is still folded away: whoever folded it is gone (a scene that ended
## early, its node freed in the middle).
const FORGOTTEN := 6.0


## SHE IS AT HER OWN GAME, AND IT IS HERS YOU SEE (owner, 2026-12-26: "Apple bloom is invisible in her game"). The
## Crusaders were set out in town, or the cider press in the orchard, while you were at it; each stood up an Apple Bloom
## of its own, only_one(), and the one whose game you were playing was put away in the middle of it: bow, crates and
## voice, and nopony there. char_game.gd writes this on her when her show begins and takes it off when it is put away.
const AT_HER_GAME := &"at_her_game"


static func at_her_game(p: Node) -> bool:
	return p != null and is_instance_valid(p) and p.has_meta(AT_HER_GAME)


## OUT OF THE PICTURE, ALL OF HER, by as many as want her there. The first writes down how she was, the last
## to bring_back() her puts that back. (Each story used to write down for itself how it found her. One that
## looked while a film had her folded away wrote "hidden", and put THAT back: a friend gone from her pen
## for good. Owner, 2026-12-24.)
static func put_away(p: Node3D) -> void:
	if p == null or not is_instance_valid(p):
		return
	# (Only a film may, and it gives her back: AT_HER_GAME.)
	if at_her_game(p) and not Cinematic.is_playing():
		return
	# Seen, she is nopony's: whatever is written on her is old.
	if p.has_meta(AWAY) and not p.visible:
		p.get_meta(AWAY)[0] += 1
		return
	p.set_meta(AWAY, [1, p.visible, p.process_mode])
	p.visible = false
	p.process_mode = Node.PROCESS_MODE_DISABLED


static func bring_back(p: Node3D) -> void:
	if p == null or not is_instance_valid(p) or not p.has_meta(AWAY):
		return
	var was: Array = p.get_meta(AWAY)
	was[0] -= 1
	if was[0] > 0 and not p.visible:
		return
	p.remove_meta(AWAY)
	if not p.visible:
		p.visible = was[1]
	p.process_mode = was[2]


## THERE IS ONE OF HER: while this one is up, the one in your pen (or on the road) is away. The heist's jobs
## stood Pinkie at the oven and left her in her pen as well.
const THE_ONE := &"the_one"


## `busy`: what she is at keeps her from her own story (out_there).
func only_one(busy := true) -> StageActor:
	if busy:
		add_to_group(THE_ONE)
	var others: Array[Node3D] = []
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p != null and p.get_data() != null and StringName(p.get_data().id) == id and not p.is_stock():
			if at_her_game(p):
				continue  # (one_each() has this one wait instead.)
			put_away(p)
			others.append(p)
	tree_exiting.connect(func() -> void:
		for p: Variant in others:
			if is_instance_valid(p):
				bring_back(p), CONNECT_ONE_SHOT)
	return self


## Is she busy somewhere (only_one, or at her own game)? Then her own story waits till she is done there.
static func out_there(tree: SceneTree, pony_id: StringName) -> bool:
	if tree == null:
		return false
	return tree.get_nodes_in_group(THE_ONE).any(func(n: Node) -> bool: return (n as StageActor).id == pony_id and not n.is_queued_for_deletion()) \
		or tree.get_nodes_in_group(&"pony_body").any(func(n: Node) -> bool: return at_her_game(n) and n is Pony and (n as Pony).get_data() != null and StringName((n as Pony).get_data().id) == pony_id)


## TWO OF HER IN ONE PLACE (owner 2026-12-24: "some other things"; Trixie stood twice on her own stage). A story
## asks only_one() of the ponies who live here; two stories who each stand her up never knew of each other. Four
## times a second, round the camera, one of the two goes (_goes_first), and is back as soon as the other is gone.
const NEAR_US := 80.0
const BOTH_IN := 60.0
## Farther apart than BOTH_IN and both still to be seen from where you are (Apple Bloom by her wagon and Apple Bloom on the green, 84 m): the
## nearer one is the one, whoever she is, so that nopony goes from in front of you.
const BOTH_SEEN := 2.0 * NEAR_US
const LOOK_EVERY := 0.25
## She is meant to be seen twice: in a mirror (world/caves_story.gd). Or she is somepony else, painted on a body of
## that name (systems/pony_paint.gd says so).
var twin := false
## [the one who is out of the way, who for]
static var _doubles: Array[Array] = []


static func one_each(tree: SceneTree, eye: Vector3, playing: bool) -> void:
	var here := {}  # id: actors that can be seen
	for n: Node in tree.get_nodes_in_group(CAST):
		var a := n as StageActor
		if a == null or a.twin or a.is_queued_for_deletion() or a.body == null or not a.is_visible_in_tree() \
				or a.global_position.distance_squared_to(eye) > NEAR_US * NEAR_US:
			continue
		if not here.has(a.id):
			here[a.id] = []
		here[a.id].append(a)
	# Who was put out of the way, and has no reason to be any more: or you have come up to her instead.
	for i in range(_doubles.size() - 1, -1, -1):
		var gone: Variant = _doubles[i][0]
		var by: Variant = _doubles[i][1]
		if is_instance_valid(gone):
			if is_instance_valid(by) and not (by as Node).is_queued_for_deletion() and ((by as Node3D).is_visible_in_tree() or at_her_game(by)) \
					and (by as Node3D).global_position.distance_to((gone as Node3D).global_position) < BOTH_SEEN * 1.2 \
					and (gone as Node3D).global_position.distance_to(eye) < NEAR_US * 1.2 \
					and not (playing and by is Pony) and not _goes_first(gone, by, eye, CLOSER):
				continue
			if gone is StageActor:
				(gone as StageActor)._show_body(true)
			else:
				bring_back(gone)
		_doubles.remove_at(i)
	if here.is_empty():
		return
	for id_: StringName in here:
		var all: Array = here[id_]
		all.sort_custom(func(a: StageActor, b: StageActor) -> bool: return _goes_first(a, b, eye, 1.0))
		# (Whoever has been put away for another says nothing here: she is not the one.)
		for i in range(1, all.size()):
			if (all[i] as Node3D).global_position.distance_to((all[0] as Node3D).global_position) < BOTH_SEEN and not _is_away(all[0]):
				_out_of_the_way(all[i], all[0])
	for n: Node in tree.get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		# (In her own game she may have hidden herself: Pinkie, Trixie, Fluttershy up in the tree. She is still the one.)
		if p == null or not (p.is_visible_in_tree() or at_her_game(p)) or p.is_stock() or p.get_data() == null:
			continue
		var all: Array = here.get(StringName(p.get_data().id), [])
		for a: StageActor in all:
			if p.global_position.distance_squared_to(eye) > NEAR_US * NEAR_US:
				continue
			if _goes_first(p, a, eye, 1.0):
				if not playing:
					_out_of_the_way(a, p)
			elif not _is_away(a):
				_out_of_the_way(p, a)
				break


## Of two bodies of one pony, is it `a` you should see? One at your heels, in your hold or at her own game, always; one who is busy
## in a story (only_one); a story's before one in a pen; else the nearer, `by` so much.
const CLOSER := 0.8
static func _goes_first(a: Node3D, b: Node3D, eye: Vector3, by: float) -> bool:
	var x := _rank(a)
	var y := _rank(b)
	# (Asked by one who is out of the way, `by` under 1: the line itself is that much farther off for her, or the two would change at every step over it.)
	var line := BOTH_IN * (by if x > y else 1.0 / by)
	if x != y and (maxi(x, y) == 3 or a.global_position.distance_to(b.global_position) < line):
		return x > y
	return a.global_position.distance_to(eye) < b.global_position.distance_to(eye) * by


static func _rank(n: Node3D) -> int:
	if n is Pony:
		return 3 if (n as Pony).at_your_heels() or at_her_game(n) else 1 if (n as Pony).scene_hold else 0
	return 2 if n.is_in_group(THE_ONE) or _in_her_story(n) else 1


## You are at her own story, and it is hers you see. (Dash on her rope at the kite lost her body to the Dash who minds the cloud lift 12 m on,
## as soon as the camera was nearer to that one: the watch, 2026-12-31.) Every story has its `her`, and a `state` past 1, waiting.
static func _in_her_story(a: Node3D) -> bool:
	var n := a.get_parent()
	for i in 3:
		if n == null:
			return false
		if "her" in n and "state" in n:
			# (A set struck may have left its `her` freed.)
			var hers: Variant = n.get("her")
			return is_instance_valid(hers) and is_same(hers, a) and n.get("state") is int and int(n.get("state")) > 1
		n = n.get_parent()
	return false


static func _is_away(who: Node3D) -> bool:
	return _doubles.any(func(d: Array) -> bool: return is_same(d[0], who))


static func _out_of_the_way(who: Node3D, by: Node3D) -> void:
	if _is_away(who):
		if who is StageActor:
			(who as StageActor)._show_body(false)  # (She may have been given another body.)
		return
	print("ONE_OF_HER %s: %s goes, %s stays" % [(by as StageActor).id if by is StageActor else (who as StageActor).id, who.get_path(), by.get_path()])
	_doubles.append([who, by])
	if who is StageActor:
		(who as StageActor)._show_body(false)
	else:
		put_away(who)


func _show_body(on: bool) -> void:
	if body != null and is_instance_valid(body):
		body.visible = on


## Is she about herself, in the flesh, near `at`? Then a picture of her there (a seat in the stands) is one too many.
static func about(tree: SceneTree, pony_id: StringName, at: Vector3, within := BOTH_SEEN) -> bool:
	return tree.get_nodes_in_group(&"pony_body").any(func(n: Node) -> bool:
		var p := n as Pony
		return p != null and p.is_visible_in_tree() and not p.is_stock() and p.get_data() != null and StringName(p.get_data().id) == pony_id \
			and p.global_position.distance_to(at) < within)


## Whose body this is a piece of: the pony (or Spike), or null for a piece of the world.
static func whose(piece: Node) -> Node3D:
	var n := piece
	while n != null:
		if n is StageActor or n is Pony or n is Npc or n is Attendant or n is SpikeActor:
			return n
		n = n.get_parent()
	return null


## The clock's word (ranch.gd): puts back what was forgotten.
static func mind_the_set(playing: bool, delta: float) -> void:
	_idle = 0.0 if playing or _folded.is_empty() else _idle + delta
	if _idle > FORGOTTEN:
		_idle = 0.0
		print("SET_FORGOTTEN %d" % _folded.size())
		restore_set(_folded.duplicate())


## Clear the set: hide the game's own ponies within `radius` of `center` (they wander into
## shot) and stop them. Returns what to hand back to restore_set() when the scene ends.
static func clear_set(world: Node, center: Vector3, radius: float) -> Array:
	var hidden := []
	# (Bodies, and the two kinds that are none, by their groups: every node there is was looked at for this.)
	var tree := world.get_tree()
	var about := PlacedScript.about(world, "CharacterBody3D").filter(func(b: Node) -> bool: return not b.is_in_group(LOOSE))
	if tree != null:
		for kind: StringName in [LOOSE, &"attendant", &"guide_trail"]:
			about.append_array(tree.get_nodes_in_group(kind).filter(func(b: Node) -> bool: return world.is_ancestor_of(b)))
	for n: Node in about:
		var p := n as Node3D
		if p == null:
			continue
		# The guide trail's motes are the player's wayfinding, not part of a scene (take 9:
		# pink sparkles floating round Maud's hooves). Hidden wherever they are.
		if p is GuideTrail and p.visible:
			hidden.append([p, p.process_mode])
			put_away(p)
			continue
		# Loose animals too (owner 2026-12-24: Applejack's pigs stood in the way of Fluttershy's bunnies).
		if (p is Pony or p is Npc or p is Attendant or p.is_in_group(LOOSE)) and p.visible and not p.has_meta(&"in_scene") and p.global_position.distance_to(center) < radius:
			hidden.append([p, p.process_mode])
			put_away(p)
	_folded.append_array(hidden)
	return hidden


## Hide whatever world geometry stands between a camera and the subject: every mesh whose
## box crosses a sight line from one of `cams` to `target` (a ball of `radius` round the
## line, sampled), except the ground and huge pieces (over `max_size` m) and anything under
## a node in `keep`. Prints SIGHT_HIDE per piece. Undo with restore_set().
## A PONY GOES WHOLE OR NOT AT ALL (owner, 2026-12-24: "a Pinkie cutscene where her body was gone": this
## looks at one mesh at a time, and her mane was not in the way). Never one who is acting, nor who the
## camera is looking at.
static func clear_view(world: Node, cams: Array, target: Vector3, keep: Array,
		radius: float = 0.5, max_size: float = 25.0) -> Array:
	var hidden := []
	var all := AABB(target, Vector3.ZERO)
	for c: Vector3 in cams:
		all = all.expand(c)
	for n in PlacedScript.drawn_in(world, all.grow(radius + 0.1)):
		var g := n as GeometryInstance3D
		if not g.visible or not g.is_visible_in_tree():
			continue
		var kept := false
		for k: Node in keep:
			if k == g or k.is_ancestor_of(g):
				kept = true
		if kept:
			continue
		# A batch of world dressing (one node, many copies across the region): test each copy
		# and fold away only the ones in the way (take 8: crates, a post, a bush right under
		# the camera, all inside batches far bigger than max_size).
		var mmi := g as MultiMeshInstance3D
		if mmi != null and mmi.multimesh != null and mmi.multimesh.mesh != null:
			var mm := mmi.multimesh
			# (The whole batch first: all the valley's copies one by one were 100 ms and more of a scene's first frame.)
			if not PlacedScript.none:
				var batch := (mmi.global_transform * mm.get_aabb()).grow(radius)
				if not cams.any(func(c: Vector3) -> bool: return batch.has_point(c) or batch.intersects_segment(c, c.lerp(target, 0.85))):
					continue
			var mesh_box := mm.mesh.get_aabb()
			for i in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				var xf := PlacedScript.at(mm, i)
				var ib := (mmi.global_transform * xf) * mesh_box
				if ib.get_longest_axis_size() > max_size:
					continue
				ib = ib.grow(radius)
				for c: Vector3 in cams:
					if ib.intersects_segment(c, c.lerp(target, 0.85)):
						print("SIGHT_HIDE %s#%d %s" % [mmi.get_path(), i, str(ib.get_center())])
						hidden.append([mmi, i, xf])
						PlacedScript.put(mm, i, Transform3D(Basis().scaled(Vector3.ZERO), xf.origin))
						break
			continue
		var box := g.global_transform * g.get_aabb()
		if box.get_longest_axis_size() > max_size:
			continue
		box = box.grow(radius)
		for c: Vector3 in cams:
			# Stop short of the subject: things behind or beside her are the set, not a block.
			var end := c.lerp(target, 0.85)
			if box.intersects_segment(c, end):
				var her := whose(g)
				if her != null:
					var off := her.global_position - target
					if her is StageActor or her.has_meta(&"in_scene") or Vector2(off.x, off.z).length() < 1.2 or not her.visible:
						break
					hidden.append([her, her.process_mode])
					put_away(her)
					print("SIGHT_HIDE all of %s" % her.get_path())
					break
				print("SIGHT_HIDE %s %s" % [g.get_path(), str(box.get_center())])
				hidden.append([g, g.process_mode])
				g.visible = false
				break
	_folded.append_array(hidden)
	return hidden


## Safe to ask twice: what is back is not in the list any more.
static func restore_set(hidden: Array) -> void:
	for h: Array in hidden:
		_put_back(h)
		h.clear()
	_folded = _folded.filter(func(h: Array) -> bool: return not h.is_empty())


static func _put_back(h: Array) -> void:
	if h.is_empty() or not is_instance_valid(h[0]):
		return
	if h.size() == 3:
		PlacedScript.put((h[0] as MultiMeshInstance3D).multimesh, int(h[1]), h[2])
	elif (h[0] as Node3D).has_meta(AWAY):
		bring_back(h[0])
	else:
		(h[0] as Node3D).visible = true
		(h[0] as Node3D).process_mode = h[1]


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
