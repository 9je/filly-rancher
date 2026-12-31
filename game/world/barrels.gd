extends Node3D
## BARRELS AND CRATES THAT SMASH (owner 2026-12-31: wanted, and "we might have to force you to be a unicorn": nopony is). They stand
## about the ranch and the town; E, held by nothing else there, does it, and how depends on what you are, as in the show:
##   unicorn     it goes up in her horn's glow. A tap throws it where she looks; held, she carries it and throws when E is let go.
##   earth pony  she turns round and bucks it.
##   pegasus     one beat of her wings, and it goes over and rolls.
## It bursts on whatever it meets, another barrel too. What is in it is settled by the day and not by who breaks it (inside()), so all
## three find the same and are paid the same: about two bits apiece (docs/ECONOMY.md). A broken one is back two dawns later.
##
## The show (mlp.fandom.com, pages and galleries looked at 2026-12-31):
##   "The Super Speedy Cider Squeezy 6000", the wall of barrels behind Big Mac: mustard staves, three dark bands, a fat belly. "Applebuck
##   Season", the box her cart runs into: the same yellow, two teal bands. That yellow, a split and straw looking out is what breaks.
##   "Fall Weather Friends", the bell: forelegs planted, both hind legs straight out, head round to look; thin white rays from where
##   they land for a blink, and the target is gone in wedges. (Applejack's page: apples "projectiles with a single kick".)
##   "Hurricane Fluttershy": a can held up in Twilight's glow, a wavy band of it close round the thing (systems/horn_glow.gd draws that).
##   No picture has a gust along the ground; its wind is the curl other games here draw (wind_curl).
##   "Green Isn't Your Color": Pinkie Pie comes up out of a bowl of sponges, cross, one of them still on her head. So do these.
## Nopony who was sent is ever in one, nor one of yours, nor one who is about (_may_hide).

const GameProps := preload("res://world/game_props.gd")
const Ground := preload("res://world/open_ground.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const Critters := preload("res://encounters/critters.gd")
const Pace := preload("res://world/piece_pace.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCueScript := preload("res://world/ground_cue.gd")
const KitScript := preload("res://systems/game_kit.gd")

const BARREL := &"sm_barrel"
const CRATE := &"sm_crate"
## x, z, which way its front looks, what.
const SPOTS: Array[Array] = [
	# The ranch: the barn's long side, the farmhouse, the Market's ends. (None by a door, in the Depot's reach, or in a gap: a look
	# at each and scenes/test/smash_play.gd --part=paths, 2026-12-31.)
	[-89.6, -30.0, 1.4, CRATE], [-66.7, -32.4, 1.7, BARREL], [-66.8, -31.0, 1.3, BARREL], [-64.0, -15.8, 3.1, CRATE], [-59.0, 14.1, 0.1, BARREL],
	[-57.6, 14.3, -0.2, CRATE],
	# The town.
	[-31.0, -28.6, -0.23, BARREL], [-29.9, -9.0, 0.5, CRATE], [-11.8, -10.7, 1.7, CRATE], [2.2, -10.6, -2.46, BARREL],
	[-4.6, 0.4, 2.27, CRATE], [-17.0, 1.0, 0.66, BARREL], [-21.0, 6.0, -0.73, BARREL], [-26.7, 9.4, -2.64, CRATE], [-7.0, -37.4, 0.44, BARREL],
	[-1.7, -33.4, -0.73, CRATE],
]
const BACK_AFTER := 2
const REACH := 2.35
## Not in sight of you: neither stood up again nor cleared away under your eyes.
const UNSEEN := 32.0
## Seconds from E to the blow; the blow holds still for this long; and what it does to the lens.
const WIND_UP := {&"earth": 0.27, &"pegasus": 0.28, &"unicorn": 0.30}
const HIT_STOP := 0.05
const TRAUMA := 0.34
const G := 19.0
## A tap and a hold: from here on she is carrying it.
const HELD := 0.34
const FAR := 11.0

const LINES := {
	&"berrypunch": "Occupied!", &"pinkiepie": "I was hiding!", &"derpyhooves": "This side up.", &"rainbowdash": "I was napping!",
	&"octavia": "It was quiet in there.", &"trixie": "Trixie was vanishing!", &"applebloom": "I was winnin'!", &"cheerilee": "I'm on my break.",
	&"minuette": "Do you mind?", &"lyra": "You didn't see me.", &"caramel": "I lived there."}
const SILLY: Array[StringName] = [&"frog", &"hen", &"anvil", &"doll", &"again", &"piano", &"chicken"]
const FOODS: Array[StringName] = [&"apple", &"apple", &"apple", &"hay", &"carrot", &"daisy"]
const FOOD_MODEL := {&"apple": &"apple", &"hay": &"ursa_hay", &"carrot": &"carrot", &"daisy": &"daisy"}
const VAR := "smash_broken"

enum { FREE, WINDS, HOLDS }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var phase := 1
var day := -1
var state := FREE
## E is hers till the blow has landed. Her leg coming down after it is nothing to wait for.
var busy: bool:
	get: return state != FREE and not _struck
## For the probes: every burst, [spot, what was in it, where].
var had: Array[Array] = []
## What it would be with nopony there to say (a test, a probe): &"" asks the player's own look.
var race_of: StringName = &""
## The probes' own lens stands to one side; this is hers.
var eye: Camera3D = null

## A standing one: {i, kind, n (Node3D, foot at y 0), body, at, big (its scale), way (its front), t}
var _up: Array[Dictionary] = []
var _todo: Array[int] = []
var _t := 0.0
var _it: Dictionary = {}
var _race: StringName = &"earth"
var _way := Vector3.FORWARD
var _from := Vector3.ZERO
var _stand := Vector3.ZERO
var _yaw_from := 0.0
var _yaw_to := 0.0
var _struck := false
var _stop := 0.0
var _pose: SkeletonModifier3D
var _ring: MeshInstance3D
## Under way: {n, kind, i, big, v, spin (axis * rate), how (&"air" / &"roll"), t, gone}
var _loose: Array[Dictionary] = []
## In pieces: {n, v, w, flat, t, hoop, heading, quiet}
var _bits: Array[Dictionary] = []
## On its way to you: {n, v, t, kind, how_many, y}
var _finds: Array[Dictionary] = []
var _meshes := {}
var _cleared_to := -1
var _hider: Dictionary = {}
var _rattle := 2.0
## Who sits there and has her say: till she is up, no other barrel is offered (its card lay over her face).
var _telling: StageActor = null
var _bill := {}
var _bill_t := 0.0
var _rng := RandomNumberGenerator.new()


func setup(ranch_: Node3D, player_: CharacterBody3D, ground: Callable) -> void:
	name = "Barrels"
	ranch = ranch_
	player = player_
	ground_fn = ground
	_rng.seed = 7
	for i in SPOTS.size():
		_todo.append(i)


const PIECES: Array[StringName] = [&"sm_lid", &"sm_lid_half", &"sm_hoop", &"sm_stave_a", &"sm_stave_b", &"sm_board_a", &"sm_board_b", &"sm_band"]
const MODELS: Array[StringName] = [BARREL, CRATE, &"sm_bit", &"apple", &"ursa_hay", &"carrot", &"daisy", &"hy_frog", &"tw_anvil", &"odd_smarty", &"tw_piano",
	&"dr_chicken", &"wind_curl"]
var _ready_n := 0
var _is_ready := false
var _hulls: Array[Mesh] = []


## All that the first blow needs, one thing at a time as you play: read and made at the blow itself it was a hitch. True when it is all there.
func _make_ready() -> bool:
	var n := _ready_n
	_ready_n += 1
	if n < MODELS.size():
		GameProps.keep(MODELS[n])
		return false
	n -= MODELS.size()
	if n < PIECES.size():
		_mesh(PIECES[n])
		return false
	n -= PIECES.size()
	if n < SOUNDS.size():
		_sounds[SOUNDS[n]] = load("res://assets/audio/scenes/%s.wav" % SOUNDS[n])
		return false
	n -= SOUNDS.size()
	if n < 2:
		_hulls.append(load(HornGlow.HULLS % [BARREL, CRATE][n]))
		return false
	n -= 2
	if n == 0:
		_make_star()
		GroundCueScript.picture(&"puff")
		return false
	return true


func g(p: Vector3, up := 0.0) -> Vector3:
	return Vector3(p.x, float(ground_fn.call(p.x, p.z)) + up, p.z)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- standing about ---------------------------------------------------------------------------------------------------

func _story() -> Object:
	return ranch.call("get_story") if ranch != null and ranch.has_method("get_story") else null


func broken() -> Dictionary:
	var s := _story()
	return s.call("get_var", VAR, {}) if s != null else {}


func _is_whole(i: int) -> bool:
	var b := broken()
	return not b.has(str(i)) or day - int(b[str(i)]) >= BACK_AFTER


## The ranch's turn (ranch.gd _story_turn).
func tick(phase_: int, day_: int) -> void:
	phase = phase_
	if day_ == day:
		return
	var first := day < 0
	day = day_
	_nopony_hides()
	_hider = {}
	# (Yesterday's small ones, left lying: gone when you are not there to see it.)
	for u: Dictionary in _up.duplicate():
		if u.big < 1.0 and player != null and _flat(player.global_position, u.at) > UNSEEN:
			_up.erase(u)
			(u.n as Node).queue_free()
	for i in SPOTS.size():
		# (One that is held up or in the air has its place still, or is broken in a moment. A small one out of another does not count.)
		var same := func(u: Dictionary) -> bool: return u.i == i and u.big == 1.0
		if _is_whole(i) and not _todo.has(i) and not _up.any(same) and not _loose.any(same) and not (not _it.is_empty() and same.call(_it)):
			_todo.append(i)
	if first:
		set_process(true)


## Whoever waits in one is let go. Every way out of _hider comes through here, but for the one where she comes out of it.
func _nopony_hides() -> void:
	var her: Variant = _hider.get("her")
	if is_instance_valid(her):
		(her as Node).queue_free()
	_hider = {"i": -1, "id": &"", "her": null}


func _stand_up(i: int) -> void:
	var s: Array = SPOTS[i]
	var u := _stand_one(s[3], g(Vector3(s[0], 0, s[1])), s[2], i, 1.0)
	u.way = s[2]


## What falls out of another one is not solid: it lies where you walk.
func _stand_one(kind: StringName, at: Vector3, yaw: float, i: int, big: float) -> Dictionary:
	var n := GameProps.make(kind)
	add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * big
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = 75.0
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS if big >= 1.0 else 0
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	if kind == BARREL:
		var c := CylinderShape3D.new()
		c.radius = 0.54
		c.height = 1.2
		cs.shape = c
		cs.position.y = 0.6
	else:
		var b := BoxShape3D.new()
		b.size = Vector3(1.18, 0.92, 0.88)
		cs.shape = b
		cs.position.y = 0.46
	body.set_meta(Player.SURFACE_META, &"hoof_wood")
	body.add_child(cs)
	n.add_child(body)
	var u := {"i": i, "kind": kind, "n": n, "body": body, "at": at, "big": big, "way": yaw, "t": 0.0}
	_up.append(u)
	return u


static func middle(kind: StringName, big := 1.0) -> float:
	return (0.6 if kind == BARREL else 0.46) * big


static func round_of(kind: StringName) -> float:
	return 0.56 if kind == BARREL else 0.58


# --- what E does ------------------------------------------------------------------------------------------------------

func _may() -> bool:
	if player == null or busy or is_instance_valid(_telling) or Cinematic.is_playing() or not player.is_on_floor() or bool(player.call("is_carrying")) \
			or player.process_mode == Node.PROCESS_MODE_DISABLED or state == FREE and player.get("carried") != Vector3.INF:
		return false
	return ranch == null or not ranch.has_method("_nothing_on") or bool(ranch.call("_nothing_on")) and String(ranch.call("blocking_menu")) == ""


func _nearest(p: Vector3) -> Dictionary:
	var best := {}
	var far := REACH
	for u in _up:
		var d := _flat(u.at, p)
		if d < far and absf(u.at.y - p.y) < 1.2:
			far = d
			best = u
	return best


func offer(p: Vector3) -> String:
	if state == HOLDS:
		return "let go: throw"
	return "smash" if not _nearest(p).is_empty() and _may() else ""


func use() -> bool:
	if not _may():
		return false
	var u := _nearest(player.global_position)
	if u.is_empty():
		return false
	_begin(u)
	return true


func race() -> StringName:
	if race_of != &"":
		return race_of
	var look: Variant = player.call("current_look") if player.has_method("current_look") else null
	if look is PonyLook:
		return (look as PonyLook).race
	return &"unicorn" if HornGlow.horn_of(player) != null else &"earth"


func _begin(u: Dictionary) -> void:
	if state != FREE:
		# (The next one, before her leg is down from the last.)
		_let_go()
	if _nodding != null:
		_nodding.kill()
	_it = u
	_race = race()
	if _race == &"unicorn" and HornGlow.horn_of(player) == null:
		_race = &"earth"
	state = WINDS
	_t = 0.0
	_struck = false
	_pose = Pose.attach(player)
	var v := player.get("visuals") as Node3D
	_from = player.global_position
	_yaw_from = v.rotation.y
	_way = (u.at - _from) * Vector3(1, 0, 1)
	_way = _way.normalized() if _way.length() > 0.05 else -v.global_basis.z
	if _pose != null:
		_pose.set("toss", 0.0)
		_pose.call("begin")
	match _race:
		&"earth":
			# Her tail to it, as far off as her legs are long.
			_open_way(u, _way, 0.9, round_of(u.kind) * u.big + 0.92 * v.scale.x * _tall())
			_yaw_to = atan2(_way.x, _way.z)
			_pose.set("look", 1.0 if _rng.randf() < 0.5 else -1.0)
			_snd("derpy/spin_swish", player.global_position, -8.0, 1.25)
		&"pegasus":
			_open_way(u, _way, 0.5, maxf(_flat(_from, u.at), round_of(u.kind) * u.big + 0.95))
			_yaw_to = atan2(-_way.x, -_way.z)
			PonyWings.set_spread(_body(), true)
		&"unicorn":
			_yaw_to = _yaw_from
			_lift(u)


func _body() -> Node:
	var sk := KitScript.skeleton_of(player)
	return sk.get_parent() if sk != null else player


## A filly's legs are shorter.
func _tall() -> float:
	var sk := KitScript.skeleton_of(player)
	return sk.global_basis.get_scale().y if sk != null else 1.0


## Sets _way and _stand. As near as may be to the way you came at it, one with room behind it (a wall at its back would be all it ever
## met) and with room for her where she does it, `off` from it. With no such place she does it as near that as she can get.
func _open_way(u: Dictionary, way: Vector3, most: float, off: float) -> void:
	var at: Vector3 = u.at
	var far := -INF
	for a: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.7, -0.7, 0.9, -0.9]:
		if absf(a) > most:
			continue
		var w := way.rotated(Vector3.UP, a)
		var stand := g(at - w * off)
		if not _gets_to(stand, u):
			continue
		var room := minf(_wall(at + Vector3(0, 0.7, 0), w, 5.0), minf(_wall(at + Vector3(0, 0.3, 0), w, 5.0), _wall(at + Vector3(0, 1.4, 0), w, 5.0)))
		if room > far + 0.7:
			far = room
			_way = w
			_stand = stand
		if far >= 4.4:
			break
	if far > -INF:
		return
	_way = way
	_stand = _from
	for k: float in [0.8, 0.6, 0.4, 0.2]:
		var p := g(_from.lerp(at - way * off, k))
		if _gets_to(p, u):
			_stand = p
			return


static var _her_shape: CapsuleShape3D


## Is there room for a pony there? `but`: what does not count.
func _fits(p: Vector3, but: Array) -> bool:
	if _her_shape == null:
		# (player.tscn's, a finger slimmer and off the ground: leaning on a wall is not being in it.)
		_her_shape = CapsuleShape3D.new()
		_her_shape.radius = 0.38
		_her_shape.height = 1.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _her_shape
	q.collision_mask = CollisionLayers.WORLD | CollisionLayers.PROPS
	q.exclude = Array(but, TYPE_RID, &"", null)
	q.transform = Transform3D(Basis.IDENTITY, g(p, 0.87))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## She is carried there, and what is carried goes through walls: so it is looked at first, all the way.
func _gets_to(to: Vector3, u: Dictionary) -> bool:
	var but: Array[RID] = [player.get_rid(), (u.body as StaticBody3D).get_rid()]
	var n := maxi(1, ceili(_flat(_from, to) / 0.2))
	for k in range(1, n + 1):
		if not _fits(_from.lerp(to, float(k) / n), but):
			return false
	return true


## How far till something hard, that way.
func _wall(from: Vector3, way: Vector3, reach: float) -> float:
	var hit := _ray(from, from + way * reach)
	return from.distance_to(hit.position) if not hit.is_empty() else reach


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, CollisionLayers.WORLD | CollisionLayers.PROPS)
	var past: Array[RID] = [player.get_rid()]
	for u in _up:
		if is_instance_valid(u.body):
			past.append((u.body as StaticBody3D).get_rid())
	q.exclude = past
	return get_world_3d().direct_space_state.intersect_ray(q)


## A film, a menu, a game: whatever she was at is dropped, and the barrel stands where it stood.
func stop() -> void:
	if state == FREE:
		return
	if state == HOLDS or _race == &"unicorn" and not _struck:
		HornGlow.fade(player)
		if not _it.is_empty() and is_instance_valid(_it.n):
			_put_back(_it)
	_let_go()


func _put_back(u: Dictionary) -> void:
	var n: Node3D = u.n
	n.global_transform = Transform3D(Basis(Vector3.UP, u.way).scaled(Vector3.ONE * u.big), u.at)
	(u.body as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT
	if not _up.has(u):
		_up.append(u)


func _let_go() -> void:
	state = FREE
	_it = {}
	if _ring != null:
		_ring.visible = false
	if _race != &"unicorn" and player.has_method("let_go"):
		player.call("let_go")
	if _race == &"pegasus":
		PonyWings.set_spread(_body(), false)
	if is_instance_valid(_pose):
		_pose.call("done")
	_pose = null


## She stands where she is put, and turns: the keys are hers again in half a second.
func _place(k: float) -> void:
	player.call("carry_to", _from.lerp(_stand, k), true)
	var yaw := lerp_angle(_yaw_from, _yaw_to, k)
	(player.get("visuals") as Node3D).rotation.y = yaw
	player.set("_visual_yaw", yaw)
	player.call("carried_facing", yaw)


func _physics_process(_delta: float) -> void:
	if state == WINDS and _struck and _flat(player.global_position, _stand) > 0.5:
		# (Somewhere else in the meantime: a door, the bed.)
		_let_go()
	if state == WINDS and _race != &"unicorn":
		_place(smoothstep(0.0, 1.0, clampf(_t / (0.15 if _race == &"earth" else 0.12), 0.0, 1.0)))


func _process(delta: float) -> void:
	if not _is_ready and Pace.may():
		var t1 := Time.get_ticks_usec()
		_is_ready = _make_ready()
		Pace.took(t1)
	elif not _todo.is_empty() and day >= 0 and Pace.may():
		var t0 := Time.get_ticks_usec()
		for k in _todo.size():
			var s: Array = SPOTS[_todo[k]]
			if not _is_whole(_todo[k]):
				_todo.remove_at(k)
				break
			# (The first morning they go up behind the loading screen.)
			if day <= _cleared_to or _cleared_to < 0 or player == null or _flat(player.global_position, Vector3(s[0], 0, s[1])) > UNSEEN:
				_stand_up(_todo[k])
				_todo.remove_at(k)
				if _todo.is_empty():
					_cleared_to = day
				break
		Pace.took(t0)
	if state != FREE and (Cinematic.is_playing() or not is_instance_valid(player) or ranch.has_method("_nothing_on") and not bool(ranch.call("_nothing_on"))):
		stop()
	if _stop > 0.0:
		_stop -= delta
		return
	match state:
		WINDS:
			_t += delta
			call(&"_do_" + _race, delta)
		HOLDS:
			_t += delta
			_hold(delta)
	_move_loose(delta)
	_move_bits(delta)
	_move_finds(delta)
	_mind_the_hider(delta)
	if not _bill.is_empty():
		_bill_t -= delta
		if _bill_t <= 0.0:
			_settle()


# --- an earth pony ----------------------------------------------------------------------------------------------------

func _do_earth(_delta: float) -> void:
	var hit: float = WIND_UP.earth
	if not _struck:
		_pose.set("coil", smoothstep(0.02, 0.15, _t) * (1.0 - smoothstep(0.18, hit, _t)))
		_pose.set("kick", pow(clampf((_t - 0.18) / (hit - 0.18), 0.0, 1.0), 1.6))
		if _t >= hit:
			_struck = true
			_pose.set("coil", 0.0)
			_pose.set("kick", 1.0)
			var at: Vector3 = _it.at + Vector3(0, middle(_it.kind, _it.big), 0)
			_blow(at - _way * round_of(_it.kind) * _it.big)
			_snd("heist/kick", at, 0.0, 1.05)
			_send(_it, _way * 11.5 + Vector3(0, 3.6, 0), _way.cross(Vector3.UP) * -9.0, &"air")
		return
	var t := _t - hit
	_pose.set("kick", 1.0 - smoothstep(0.10, 0.30, t))
	if t >= 0.30:
		_let_go()


# --- a pegasus --------------------------------------------------------------------------------------------------------

func _do_pegasus(_delta: float) -> void:
	var hit: float = WIND_UP.pegasus
	if not _struck:
		_pose.set("spread", 1.0)
		_pose.set("wings", -smoothstep(0.0, 0.16, _t) if _t < 0.19 else lerpf(-1.0, 1.0, pow((_t - 0.19) / (hit - 0.19), 0.8)))
		if _t >= hit:
			_struck = true
			_pose.set("wings", 1.0)
			_wind()
			_shake(TRAUMA * 0.6)
			# Whatever else stands in the way of it goes too.
			for u: Dictionary in _up.duplicate():
				var to: Vector3 = (u.at - player.global_position) * Vector3(1, 0, 1)
				if u == _it or to.length() < 3.4 and to.normalized().dot(_way) > 0.86:
					_send(u, _way * (7.6 if u == _it else 6.6) + Vector3(0, 1.5, 0), Vector3.ZERO, &"roll")
			_stop = HIT_STOP * 0.6
		return
	var t := _t - hit
	_pose.set("wings", 1.0 - smoothstep(0.08, 0.30, t))
	if t >= 0.32:
		_let_go()


func _wind() -> void:
	var from := player.global_position + Vector3(0, 0.75, 0) + _way * 0.7
	_snd("cloud/gust", from, -1.0, 1.15)
	var side := _way.cross(Vector3.UP)
	for k in 7:
		var c := GameProps.make(&"wind_curl")
		add_child(c)
		GameProps.tint_alike(c, Color(0.95, 0.99, 1.0), 0.6)
		for m: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var off := side * (-1.0 + 0.33 * k) * 0.85 + Vector3(0, 0.55 * sin(k * 2.4) + 0.1, 0)
		c.global_position = from + off * 0.6
		c.look_at(c.global_position + _way + side * (-1.0 + 0.33 * k) * 0.22, Vector3.UP)
		c.rotate_object_local(Vector3.FORWARD, k * 1.9)
		c.scale = Vector3(1.5, 1.5, 0.15)
		var to := from + off * 1.5 + _way * (3.4 + 0.5 * (k % 3))
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "global_position", to, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(0.012 * k)
		tw.tween_property(c, "scale", Vector3(1.7, 1.7, 1.2), 0.14).set_delay(0.012 * k)
		tw.tween_property(c, "scale", Vector3(0.02, 0.02, 0.9), 0.2).set_delay(0.26 + 0.012 * k)
		tw.chain().tween_callback(c.queue_free)
	for k in 7:
		_puff(g(from + _way * (0.4 + 0.4 * k) + side * _rng.randf_range(-0.7, 0.7), 0.2), _way * 2.4, 0.42)


# --- a unicorn --------------------------------------------------------------------------------------------------------

func _lift(u: Dictionary) -> void:
	_up.erase(u)
	(u.body as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED
	HornGlow.keep(player, self, [u.n])
	_snd("wind/lift", u.at, -6.0)
	for k in 4:
		_puff(g(u.at + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 4) * 0.4, 0.1), Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 4), 0.3)


## Beside her head, on the right, where it hides neither her nor the way.
func _hand() -> Vector3:
	var w := _look()
	return player.global_position + w * 0.75 + w.cross(Vector3.UP) * 1.15 + Vector3(0, 1.45 + 0.05 * sin(_t * 5.0), 0)


func _look() -> Vector3:
	var cam := _eye()
	var v := -cam.global_basis.z * Vector3(1, 0, 1) if cam != null else _way
	return v.normalized() if v.length() > 0.05 else _way


func _eye() -> Camera3D:
	return eye if eye != null else get_viewport().get_camera_3d()


func _do_unicorn(_delta: float) -> void:
	var k := clampf(_t / float(WIND_UP.unicorn), 0.0, 1.0)
	_carry(ease(k, 0.45), 0.3 * sin(k * PI))
	_pose.set("toss", sin(k * PI * 0.5))
	if k >= 1.0:
		if Input.is_action_pressed(&"interact"):
			if _t >= HELD:
				state = HOLDS
		else:
			_throw()


func _hold(_delta: float) -> void:
	_carry(1.0, 0.0)
	_pose.set("toss", 1.0)
	_show_ring(_aim())
	if not Input.is_action_pressed(&"interact"):
		_throw()


func _carry(k: float, over: float) -> void:
	if not is_instance_valid(_it.n):
		HornGlow.fade(player)
		_let_go()
		return
	var n: Node3D = _it.n
	var tilt := Basis(Vector3.UP, _it.way + _t * 0.9) * Basis(Vector3.RIGHT, 0.16 * sin(_t * 3.1) * k)
	var low := Vector3(0, middle(_it.kind, _it.big), 0)
	var at: Vector3 = (_it.at + low).lerp(_hand(), k) + Vector3(0, over, 0)
	n.global_transform = Transform3D(tilt.scaled(Vector3.ONE * _it.big), at - tilt * low)


## Where she looks: whatever the middle of the picture is on, not nearer than a step or two and not over the hill.
func _aim() -> Vector3:
	var cam := _eye()
	var you := player.global_position
	if cam == null:
		return g(you + _look() * 7.0)
	var way := -cam.global_basis.z
	var a := cam.global_position + way * maxf(0.1, way.dot(you - cam.global_position))
	var hit := _ray(a, a + way * 30.0)
	var to: Vector3 = hit.position if not hit.is_empty() else a + way * 30.0
	var d := (to - you) * Vector3(1, 0, 1)
	if d.length() < 0.5 or d.normalized().dot(_look()) < 0.3:
		d = _look() * 3.5
	var far := clampf(d.length(), 3.5, FAR)
	# (Another barrel near where she looks: that one.)
	var at := you + d.normalized() * far
	for u in _up:
		if _flat(u.at, at) < 1.5 and _flat(u.at, you) > 2.5:
			at = u.at
	if hit.is_empty() or far != d.length() or to.y - g(at).y < 0.5:
		return g(at, 0.4)
	return Vector3(at.x, to.y, at.z)


func _show_ring(at: Vector3) -> void:
	if _ring == null:
		_ring = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.62
		t.outer_radius = 0.74
		t.rings = 28
		t.ring_segments = 6
		_ring.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring.material_override = m
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	var c: Color = HornGlow.color_of(player)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, 0.8)
	_ring.visible = true
	_ring.global_position = g(at, 0.09)
	_ring.scale = Vector3(1, 0.25, 1) * (1.0 + 0.06 * sin(_t * 9.0))


func _throw() -> void:
	_struck = true
	var n: Node3D = _it.n
	var from := n.global_transform * Vector3(0, middle(_it.kind), 0)
	var to := _aim()
	var secs := clampf(from.distance_to(to) / 15.0, 0.26, 0.7)
	var v := (to - from) / secs + Vector3(0, G * secs * 0.5, 0)
	HornGlow.drop(player, n)
	HornGlow.flare(player, 0.35)
	var flat := (to - from) * Vector3(1, 0, 1)
	# (She looks after it.)
	var yaw := atan2(-flat.x, -flat.z)
	player.set("_visual_yaw", yaw)
	_snd("derpy/whoosh_by", from, -7.0, 1.3)
	_shake(0.12)
	_send(_it, v, flat.normalized().cross(Vector3.UP) * -8.0, &"air")
	_nod()
	HornGlow.fade(player)
	_let_go_after_nod()


var _nodding: Tween


func _nod() -> void:
	_nodding = create_tween()
	var p := _pose
	_nodding.tween_method(func(k: float) -> void:
		if is_instance_valid(p):
			p.set("toss", k), 1.0, -1.1, 0.09)
	_nodding.tween_method(func(k: float) -> void:
		if is_instance_valid(p):
			p.set("toss", k), -1.1, 0.0, 0.24)


## She has the keys at once; her head comes down after it by itself.
func _let_go_after_nod() -> void:
	var p := _pose
	_pose = null
	_nodding.tween_callback(func() -> void:
		if is_instance_valid(p) and p != _pose:
			p.call("done"))
	_let_go()


# --- under way --------------------------------------------------------------------------------------------------------

func _send(u: Dictionary, v: Vector3, spin: Vector3, how: StringName) -> void:
	_up.erase(u)
	if is_instance_valid(u.body):
		(u.body as Node).queue_free()
	var n: Node3D = u.n
	var low := middle(u.kind, u.big)
	# Turned about its middle from here on.
	_loose.append({"n": n, "kind": u.kind, "i": u.i, "big": u.big, "v": v, "spin": spin, "how": how, "t": 0.0, "low": low,
		"at": n.global_position + n.global_basis.orthonormalized() * Vector3(0, low, 0), "turn": n.global_basis.orthonormalized(), "over": 0.0, "bumps": 0})
	if how == &"roll":
		_snd("smash/roll", n.global_position, -3.0)


func _move_loose(delta: float) -> void:
	for l: Dictionary in _loose.duplicate():
		if not is_instance_valid(l.n):
			_loose.erase(l)
			continue
		l.t += delta
		var was: Vector3 = l.at
		var v: Vector3 = l.v
		v.y -= G * delta
		var to: Vector3 = was + v * delta
		var fat: float = round_of(l.kind) * l.big
		var flat := v * Vector3(1, 0, 1)
		var ends := false
		var off := Vector3.ZERO
		if l.how == &"roll":
			# Over on its side first (it tips about its foot), then along.
			var low: float = lerpf(l.low, fat * (0.95 if l.kind == BARREL else 0.86), minf(1.0, l.t / 0.16))
			var floor_y := g(to).y + low
			if l.kind == CRATE:
				floor_y += 0.10 * absf(sin(l.over * 2.0))
			if to.y < floor_y:
				if v.y < -1.6 and l.bumps < 3:
					_snd("smash/plank_%d" % (1 + l.bumps), to, -4.0, 0.85)
					_puff(to - Vector3(0, fat * 0.8, 0), -flat.normalized(), 0.3)
					l.bumps += 1
				to.y = floor_y
				v.y = maxf(0.0, -v.y * 0.32)
			v -= flat.normalized() * minf(flat.length(), 2.6 * delta)
			l.over += flat.length() * delta / fat
			var way := flat.normalized()
			var axis := Vector3.UP.cross(way)
			# Its long side across the way it goes; it starts out standing.
			var down := smoothstep(0.0, 0.2, l.t)
			var lying := Basis(axis, l.over + PI * 0.5) if l.kind == CRATE else Basis(axis.cross(Vector3.UP).normalized(), PI * 0.5) * Basis(Vector3.UP, 0.0)
			if l.kind == BARREL:
				lying = Basis(axis, l.over) * Basis(way, PI * 0.5)
			(l.n as Node3D).global_basis = Basis((l.turn as Basis).get_rotation_quaternion().slerp(lying.get_rotation_quaternion(), down)).scaled(Vector3.ONE * l.big)
			ends = l.t > 1.15 or l.t > 0.3 and flat.length() < 2.0
		else:
			l.turn = Basis((l.spin as Vector3).normalized(), (l.spin as Vector3).length() * delta) * (l.turn as Basis)
			(l.n as Node3D).global_basis = (l.turn as Basis).scaled(Vector3.ONE * l.big)
			ends = to.y < g(to).y + fat * 0.7 and v.y < 0.0 or l.t > 2.5
		if not ends and flat.length() > 0.3:
			var ahead := flat.normalized()
			var hit := _ray(was, to + ahead * fat * 0.9)
			if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.7:
				ends = true
				off = hit.normal
				to = (hit.position as Vector3) - ahead * fat * 0.75
			for u: Dictionary in _up.duplicate():
				if _flat(u.at, to) < fat + round_of(u.kind) * u.big * 0.85 and to.y < u.at.y + 1.7 * u.big:
					# One more.
					ends = true
					_up.erase(u)
					_burst(u.n, u.kind, u.i, u.big, u.at + Vector3(0, middle(u.kind, u.big), 0), flat * 0.5, Vector3.ZERO)
			var who := _pony_at(to, fat + 0.45)
			if who != null:
				ends = true
				RumpBounce.kick_on(who, 0.9)
		if not ends:
			l.at = to
			l.v = v
			(l.n as Node3D).global_position = to - (l.n as Node3D).global_basis * Vector3(0, middle(l.kind), 0)
			continue
		_loose.erase(l)
		_burst(l.n, l.kind, l.i, l.big, to, flat, off)


func _pony_at(p: Vector3, near: float) -> Node3D:
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var b := n as Node3D
		if b != null and b != player and b.is_visible_in_tree() and _flat(b.global_position, p) < near and absf(b.global_position.y - p.y) < 1.8:
			return b
	return null


# --- it bursts --------------------------------------------------------------------------------------------------------

func _shake(k: float) -> void:
	var r: Variant = ranch.get("_rig") if ranch != null else null
	if r is Object and (r as Object).has_method("add_trauma"):
		(r as Object).call("add_trauma", k)


## White rays, for a blink, and everything holds still.
func _blow(at: Vector3) -> void:
	_stop = HIT_STOP
	_shake(TRAUMA)
	_rays(at, 1.0)


static var _star: ArrayMesh
static var _white: StandardMaterial3D


func _make_star() -> void:
	if _star == null:
		_star = ArrayMesh.new()
		var pts := PackedVector3Array()
		var ns := PackedVector3Array()
		for k in 11:
			var a := TAU * k / 11 + 0.2 * sin(k * 5.0)
			var far := 0.75 + 0.45 * absf(sin(k * 2.7))
			var way := Vector3(cos(a), sin(a), 0)
			var side := Vector3(-way.y, way.x, 0) * 0.05
			pts.append_array([way * 0.34 - side, way * 0.34 + side, way * far])
			ns.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_NORMAL] = ns
		_star.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_white = StandardMaterial3D.new()
		_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_white.cull_mode = BaseMaterial3D.CULL_DISABLED
		_white.albedo_color = Color(1.7, 1.68, 1.55)


func _rays(at: Vector3, big: float) -> void:
	_make_star()
	var m := MeshInstance3D.new()
	m.mesh = _star
	m.material_override = _white
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		m.global_basis = cam.global_basis
		m.global_position += cam.global_basis.z * 0.6
	m.rotate_object_local(Vector3.BACK, _rng.randf() * TAU)
	var tw := m.create_tween()
	m.scale = Vector3.ONE * 0.7 * big
	tw.tween_property(m, "scale", Vector3.ONE * 1.35 * big, 0.07)
	tw.tween_property(m, "scale", Vector3(1.6, 1.6, 1.0) * big * 0.01, 0.06)
	tw.tween_callback(m.queue_free)


func _mesh(id: StringName) -> Mesh:
	if not _meshes.has(id):
		var n := (load(GameProps.DIR + id + ".glb") as PackedScene).instantiate()
		_meshes[id] = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		n.free()
	return _meshes[id]


func _bit(id: StringName, at: Vector3, turn: Basis, v: Vector3, w: Vector3, big: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _mesh(id)
	m.material_override = GameProps.palette()
	add_child(m)
	m.global_transform = Transform3D(turn.scaled(Vector3.ONE * big), at)
	_bits.append({"n": m, "at": at, "v": v, "w": w, "turn": turn, "t": 0.0, "rest": 0.0, "hoop": id == &"sm_hoop", "flat_up": id in [&"sm_hoop", &"sm_lid", &"sm_lid_half"],
		"big": big, "stay": _rng.randf_range(2.6, 3.8), "loud": id in [&"sm_stave_a", &"sm_board_a", &"sm_hoop"], "heading": v * Vector3(1, 0, 1)})


## `on`: the way it was going. `off`: the wall it met looks this way.
func _burst(n: Node3D, kind: StringName, i: int, big: float, at: Vector3, on: Vector3, off: Vector3) -> void:
	var c := BootClock.now()
	var turn := n.global_basis.orthonormalized()
	n.queue_free()
	_snd("smash/crash_%d" % _rng.randi_range(1, 3), at, 0.0, _rng.randf_range(0.94, 1.06) / sqrt(big))
	var near := player != null and _flat(player.global_position, at) < 16.0
	if near:
		_shake(TRAUMA * (0.55 if big > 0.8 else 0.3))
	_rays(at, 1.25 * big)
	var push := on * 0.30
	if off != Vector3.ZERO:
		push = push.bounce(off) * 0.8 + off * 1.6
	var out := func(d: Vector3) -> Vector3:
		var v: Vector3 = d * _rng.randf_range(2.2, 4.2) + push + Vector3(0, _rng.randf_range(2.6, 5.4), 0)
		if off != Vector3.ZERO and v.dot(off) < 0.4:
			v += off * (0.6 - v.dot(off))
		return v
	var spin := func() -> Vector3: return Vector3(_rng.randf_range(-11, 11), _rng.randf_range(-7, 7), _rng.randf_range(-11, 11))
	if kind == BARREL:
		for k in 9:
			var d := turn * Vector3.BACK.rotated(Vector3.UP, TAU * k / 9 + 0.35)
			var b := turn * Basis(Vector3.UP, TAU * k / 9 + 0.35)
			if k % 3 == 1:
				for h: float in [-0.28, 0.28]:
					_bit(&"sm_stave_b", at + (d * 0.46 + turn * Vector3(0, h, 0)) * big, b * Basis(Vector3.RIGHT, 0.0 if h < 0.0 else PI), out.call(d), spin.call(), big)
			else:
				_bit(&"sm_stave_a", at + d * 0.44 * big, b, out.call(d), spin.call(), big)
		_bit(&"sm_hoop", at + turn * Vector3(0, 0.2, 0) * big, turn, push * 1.1 + Vector3(0, 5.6, 0), spin.call() * 0.4, big)
		_bit(&"sm_hoop", at + turn * Vector3(0, -0.4, 0) * big, turn, (push * 0.6).rotated(Vector3.UP, 1.1) + Vector3(0.4, 3.4, -0.3), spin.call() * 0.3, big * 0.92)
		_bit(&"sm_lid", at + turn * Vector3(0, 0.6, 0) * big, turn, push * 0.5 + turn.y * 2.0 + Vector3(0, 5.2, 0), spin.call() * 0.6, big)
		_bit(&"sm_lid_half", at + turn * Vector3(0, -0.5, 0) * big, turn, out.call(-turn.y * 0.6), spin.call() * 0.6, big)
	else:
		for k in 10:
			var a := TAU * k / 10
			var d := turn * Vector3.BACK.rotated(Vector3.UP, a)
			var b := turn * Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5)
			_bit(&"sm_board_a" if k % 3 != 1 else &"sm_board_b", at + (d * 0.44 + turn * Vector3(0, -0.28 + 0.2 * (k % 4), 0)) * big, b, out.call(d), spin.call(), big)
		for k in 4:
			var d := turn * Vector3.BACK.rotated(Vector3.UP, TAU * k / 4 + 0.6)
			_bit(&"sm_band", at + d * 0.5 * big, turn * Basis(Vector3.UP, TAU * k / 4 + 0.6), out.call(d) * 1.1, spin.call(), big)
	for k in 9:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 9 + _rng.randf() * 0.4)
		if off != Vector3.ZERO and d.dot(off) < -0.2:
			d = d.bounce(off)
		_puff(at + d * 0.3 + Vector3(0, _rng.randf_range(-0.35, 0.35), 0), d * 1.5 + push * 0.3, 0.62 * big)
	BootClock.lap("sm burst", c)
	_open(i, kind, big, at, push, off)


func _move_bits(delta: float) -> void:
	for b: Dictionary in _bits.duplicate():
		var n: Node3D = b.n
		b.t += delta
		var at: Vector3 = b.at
		var v: Vector3 = b.v
		var under: float = g(at).y + 0.035 * b.big
		if b.rest <= 0.0:
			v.y -= G * delta
			at += v * delta
			# (A hoop stands on its edge.)
			var low: float = under + (0.0 if not b.hoop else 0.5 * b.big * sqrt(maxf(0.0, 1.0 - pow((b.turn as Basis).y.y, 2.0))))
			if at.y < low:
				at.y = low
				if v.y < -1.5:
					if b.loud and v.y < -2.4 and _t_plank <= 0.0:
						_snd("smash/plank_%d" % _rng.randi_range(1, 3), at, -5.0, _rng.randf_range(0.9, 1.15))
						_t_plank = 0.07
					v = Vector3(v.x * 0.6, -v.y * (0.42 if b.hoop else 0.3), v.z * 0.6)
					b.w = (b.w as Vector3) * 0.62
				else:
					b.rest = 0.0001
					b.lie = _lying(b)
					b.up = b.turn
			var w: Vector3 = b.w
			if w.length() > 0.01:
				b.turn = Basis(w.normalized(), w.length() * delta) * (b.turn as Basis)
		else:
			# It slides out and lies down; a hoop goes round and round on its edge first.
			b.rest += delta
			v = Vector3(v.x, 0, v.z).move_toward(Vector3.ZERO, delta * 9.0)
			at += v * delta
			at.y = g(at).y + 0.035 * b.big
			var k := smoothstep(0.0, 0.16, b.rest)
			b.turn = Basis((b.up as Basis).get_rotation_quaternion().slerp((b.lie as Basis).get_rotation_quaternion(), k))
			if b.hoop:
				var lean := 0.42 * pow(maxf(0.0, 1.0 - b.rest / 0.95), 1.3) * k
				var round_: float = b.rest * (9.0 + 16.0 * b.rest)
				b.turn = Basis(Vector3(cos(round_), 0, sin(round_)), lean) * (b.turn as Basis)
				at.y += 0.53 * sin(lean) * b.big
		b.at = at
		b.v = v
		var s: float = b.big
		if b.t > b.stay:
			s *= 1.0 - smoothstep(0.0, 0.7, b.t - b.stay)
			at.y -= 0.05 * smoothstep(0.0, 0.7, b.t - b.stay)
			if b.t > b.stay + 0.7:
				n.queue_free()
				_bits.erase(b)
				continue
		n.global_transform = Transform3D((b.turn as Basis).scaled(Vector3.ONE * maxf(s, 0.01)), at)
	_t_plank = maxf(0.0, _t_plank - delta)


var _t_plank := 0.0


## Flat on the ground as it lies there, the way it pointed.
func _lying(b: Dictionary) -> Basis:
	var at: Vector3 = b.at
	var up := Vector3(g(at - Vector3(0.3, 0, 0)).y - g(at + Vector3(0.3, 0, 0)).y, 0.6, g(at - Vector3(0, 0, 0.3)).y - g(at + Vector3(0, 0, 0.3)).y).normalized()
	var turn: Basis = b.turn
	if b.flat_up:
		var y := up if turn.y.dot(up) >= 0.0 else -up
		var x := (turn.x - y * turn.x.dot(y)).normalized()
		if x.length() < 0.5:
			x = Vector3.RIGHT
		return Basis(x, y, x.cross(y))
	var z := up if turn.z.dot(up) >= 0.0 else -up
	var y2 := (turn.y - z * turn.y.dot(z)).normalized()
	if y2.length() < 0.5:
		y2 = Vector3.FORWARD
	return Basis(y2.cross(z), y2, z)


# --- what was in it ---------------------------------------------------------------------------------------------------

## The same for everypony, and after a load: [kind, how many].
static func inside(i: int, on_day: int, deep := 0) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("smash %d %d %d" % [i, on_day, deep])
	r.randf()
	var k := r.randf()
	if k < 0.5:
		return [&"bits", r.randi_range(2, 5)]
	if k < 0.72:
		return [FOODS[r.randi() % FOODS.size()], 1]
	if k < 0.92 and deep == 0:
		return [SILLY[r.randi() % SILLY.size()], 1]
	return [&"bits", 1] if k < 0.97 else [&"bits", 8]


## Which one somepony is in today, or -1: two days out of three.
static func hides_in(on_day: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = hash("smash hider %d" % on_day)
	r.randf()
	return -1 if on_day % 3 == 0 else r.randi() % SPOTS.size()


## Not sent, not yours, not about, and nowhere near.
func _may_hide(id: StringName) -> bool:
	var gone: Array = StageActor.gone(ranch) + (ranch.call("_not_in_the_wild") if ranch.has_method("_not_in_the_wild") else []) \
			+ (ranch.call("_owned_named_ids") if ranch.has_method("_owned_named_ids") else [])
	if gone.any(func(x: Variant) -> bool: return StringName(str(x)) == id) or StageActor.out_there(get_tree(), id):
		return false
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		if n.has_method("get_data") and n.call("get_data") != null and StringName(n.call("get_data").id) == id:
			return false
	for n: Node in get_tree().get_nodes_in_group(StageActor.CAST):
		if n is StageActor and (n as StageActor).id == id and not is_ancestor_of(n) and not n.is_queued_for_deletion():
			return false
	return true


## She is put together while you walk up, and stands ready, unseen. It knocks: she is not comfortable.
func _mind_the_hider(delta: float) -> void:
	if day < 0 or player == null or state != FREE:
		return
	if _hider.is_empty():
		var i := hides_in(day)
		_hider = {"i": i, "id": &"", "her": null}
		if i >= 0:
			var ids := LINES.keys()
			for k in ids.size():
				var id: StringName = ids[(day * 5 + k) % ids.size()]
				if _may_hide(id):
					_hider.id = id
					break
	if _hider.id == &"":
		return
	var u := {}
	for x in _up:
		if x.i == _hider.i and x.big == 1.0:
			u = x
	if u.is_empty():
		return
	var far := _flat(player.global_position, u.at)
	if _hider.her == null:
		if far < 26.0 and StageActor.may_stand(_hider.id):
			if not _may_hide(_hider.id):
				_hider.id = &""
				return
			var her := StageActor.spawn(self, _hider.id, u.at)
			her.visible = false
			her.process_mode = Node.PROCESS_MODE_DISABLED
			her.remove_from_group(StageActor.CAST)
			_hider.her = her
		return
	if far > 40.0:
		(_hider.her as Node).queue_free()
		_hider.her = null
		return
	_rattle -= delta
	if _rattle <= 0.0 and far < 11.0:
		_rattle = _rng.randf_range(2.6, 4.6)
		_snd("smash/rattle", u.at, -5.0)
		var n: Node3D = u.n
		var tw := n.create_tween()
		for k in 5:
			tw.tween_property(n, "rotation:z", [0.05, -0.045, 0.03, -0.02, 0.0][k], 0.06)


func _open(i: int, kind: StringName, big: float, at: Vector3, push: Vector3, off: Vector3) -> void:
	var c := BootClock.now()
	var deep := 0 if big > 0.8 else 1 if big > 0.5 else 2
	if deep == 0 and _story() != null:
		var b := broken().duplicate()
		for k: String in b.keys():
			if day - int(b[k]) >= BACK_AFTER:
				b.erase(k)
		b[str(i)] = day
		_story().call("set_var", VAR, b)
	var what := inside(i, day, deep)
	if deep == 0 and _hider.get("i", -1) == i and is_instance_valid(_hider.get("her")):
		if _may_hide(_hider.id):
			what = [&"pony", _hider.id]
		else:
			_nopony_hides()
	had.append([i, what[0], at])
	BootClock.lap("sm open", c)
	match what[0]:
		&"bits":
			_pay(&"bits", what[1])
			for k in int(what[1]):
				_find(&"sm_bit", at, push, &"bits", 1, 1.25)
		&"pony":
			_somepony(at, off)
		&"frog", &"hen":
			_runs_off(what[0], at, off)
		&"anvil", &"doll", &"piano", &"chicken":
			_drops(what[0], at, push)
		&"again":
			_smaller(i, kind, big, at)
		_:
			_pay(what[0], what[1])
			_find(FOOD_MODEL[what[0]], at, push, what[0], 1, 0.5 if what[0] == &"hay" else 1.5)


func _find(id: StringName, at: Vector3, push: Vector3, kind: StringName, many: int, big: float) -> void:
	var n := GameProps.make(id)
	add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * big
	var a := _rng.randf() * TAU
	_finds.append({"n": n, "v": Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.5, 1.5) + push * 0.35 + Vector3(0, _rng.randf_range(5.4, 7.2), 0), "t": -_rng.randf_range(0.0, 0.12),
		"kind": kind, "many": many, "from": Vector3.INF, "up": 0.15 * big})


## Up, down, once more, and then to you.
func _move_finds(delta: float) -> void:
	for f: Dictionary in _finds.duplicate():
		var n: Node3D = f.n
		f.t += delta
		n.rotation.y += delta * 6.0
		if f.t < 0.85 or player == null:
			f.v.y -= G * delta
			var p: Vector3 = n.global_position + f.v * delta
			var low := g(p).y + float(f.up)
			if p.y < low:
				p.y = low
				f.v = Vector3(f.v.x * 0.5, -f.v.y * 0.42 if f.v.y < -1.0 else 0.0, f.v.z * 0.5)
			n.global_position = p
			continue
		if f.from == Vector3.INF:
			f.from = n.global_position
			f.t = 0.85
		var k := clampf((f.t - 0.85) / 0.34, 0.0, 1.0)
		var to := player.global_position + Vector3(0, 1.0, 0)
		n.global_position = (f.from as Vector3).lerp(to, k * k) + Vector3(0, sin(PI * k) * 0.7, 0)
		n.scale = n.scale.lerp(Vector3.ONE * 0.3, k * 0.12)
		if k >= 1.0:
			n.queue_free()
			_finds.erase(f)
			_snd("strays/pop", to, -9.0, 1.15 + 0.1 * float(int(_bill.get(f.kind, 0)) % 6))
			_bill[f.kind] = int(_bill.get(f.kind, 0)) + int(f.many)
			_bill_t = 0.45


## Yours from the moment it bursts: what flies to you after is only to look at.
func _pay(kind: StringName, n: int) -> void:
	if kind == &"bits":
		if ranch.has_method("_pay_winnings"):
			ranch.call("_pay_winnings", n)
		return
	var inv: Variant = ranch.call("_current_inventory") if ranch.has_method("_current_inventory") else null
	if inv != null:
		(inv as Object).call("add", kind, n)


## One line for all of it.
func _settle() -> void:
	var said: PackedStringArray = []
	for k: StringName in _bill:
		var n: int = _bill[k]
		said.append("+%d bit%s" % [n, "" if n == 1 else "s"] if k == &"bits" else "+%d %s" % [n, k])
	_bill = {}
	if ranch.has_method("_toast"):
		ranch.call("_toast", ", ".join(said))


## It lies there for a while and says nothing.
func _drops(what: StringName, at: Vector3, push: Vector3) -> void:
	var id: StringName = {&"anvil": &"tw_anvil", &"doll": &"odd_smarty", &"piano": &"tw_piano", &"chicken": &"dr_chicken"}[what]
	var n := GameProps.make(id)
	add_child(n)
	var yaw := atan2((player.global_position - at).x, (player.global_position - at).z) if player != null else 0.0
	var to := g(at + push * 0.15)
	var lies := 0.0
	if what == &"chicken":
		# (It hangs by its neck: on its side.)
		lies = PI * 0.5
		to.y += 0.12
	n.rotation = Vector3(lies, yaw, 0)
	var high: float = {&"anvil": 0.7, &"piano": 1.1}.get(what, 1.7)
	var big := 1.35 if what in [&"doll", &"chicken"] else 1.0
	var thud := what in [&"anvil", &"piano"]
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.scale = Vector3.ONE * big * minf(1.0, 0.35 + k * 3.0)
		n.global_position = at.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
		n.rotation.z = (0.0 if thud else sin(k * TAU)) * 0.6, 0.0, 1.0, 0.5 if thud else 0.62)
	tw.tween_callback(func() -> void:
		if thud:
			_snd("pinkie/tw_anvil" if what == &"anvil" else "strays/slam", to, -1.0)
			_shake(TRAUMA)
			for k in 7:
				_puff(to + Vector3(0, 0.1, 0), Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 7) * 2.0, 0.5)
		else:
			_snd("wild/squeak", to, -6.0))
	tw.tween_property(n, "scale", Vector3(1.16, 0.8, 1.16) * big, 0.05)
	tw.tween_property(n, "scale", Vector3.ONE * big, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(6.0)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


## Another one, whole, inside it. And in that one another.
func _smaller(i: int, kind: StringName, big: float, at: Vector3) -> void:
	var to := g(at)
	if Ground.room(to.x, to.z) < 0.35 and player != null:
		to = g(at.move_toward(player.global_position, 0.8))
	var small := big * 0.62
	var u := _stand_one(CRATE if kind == BARREL else BARREL, to, _rng.randf() * TAU, i, small)
	var n: Node3D = u.n
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(n) and _up.has(u):
			n.global_position = to + Vector3(0, 1.5 * 4.0 * k * (1.0 - k) + (at.y - to.y) * (1.0 - k), 0), 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void: _snd("smash/plank_1", to, -3.0, 1.2))


## Off across the grass and round the corner.
func _runs_off(what: StringName, at: Vector3, off: Vector3) -> void:
	var n: Node3D = GameProps.make(&"hy_frog") if what == &"frog" else Critters.chicken()
	add_child(n)
	if what == &"frog":
		n.scale = Vector3.ONE * 0.9
	var way := _way_off(at, off)
	var hops := 9 if what == &"frog" else 16
	var pace := 1.05 if what == &"frog" else 0.7
	n.global_position = g(at)
	# (The frog looks to +z, the hen to -z.)
	n.rotation.y = atan2(way.x, way.z) + (0.0 if what == &"frog" else PI)
	var sound: String = "wild/croak_%d" % _rng.randi_range(1, 3) if what == &"frog" else "apple/flutter"
	_snd(sound, at, -4.0)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", n.scale, 0.35)
	tw.tween_method(func(k: float) -> void:
		var u := k * hops
		var p := at + way * pace * u
		n.global_position = g(p, absf(sin(u * PI)) * (0.55 if what == &"frog" else 0.14)), 0.0, 1.0, hops * (0.42 if what == &"frog" else 0.17))
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


## The clearest way from here that is not toward you.
func _way_off(at: Vector3, off: Vector3) -> Vector3:
	var from := g(at, 0.6)
	var you := (player.global_position - at) * Vector3(1, 0, 1) if player != null else Vector3.BACK
	var best := -you.normalized()
	var most := -INF
	for k in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16)
		var clear := _wall(from, d, 14.0)
		if Ground.ready() and not Ground.clear(at + d * 1.4, at + d * minf(clear, 9.0), 0.3):
			clear *= 0.5
		var s := clear - 5.0 * maxf(0.0, d.dot(you.normalized())) + (3.0 * d.dot(off) if off != Vector3.ZERO else 0.0)
		if s > most:
			most = s
			best = d
	return best


## Somepony was in there. The lid is still on her head.
func _somepony(at: Vector3, off: Vector3) -> void:
	var c := BootClock.now()
	var her: StageActor = _hider.her
	var id: StringName = _hider.id
	_hider = {"i": -1, "id": &"", "her": null}
	_telling = her
	var here := _sits_at(at + off * 0.3)
	c = BootClock.lap("sm sits", c)
	her.global_position = g(at)
	her.process_mode = Node.PROCESS_MODE_INHERIT
	her.add_to_group(StageActor.CAST)
	c = BootClock.lap("sm wake", c)
	her.only_one()
	c = BootClock.lap("sm only_one", c)
	if player != null:
		her.face(player.global_position)
	her.visible = true
	her.clip(&"sit", 0.0)
	her.express(&"angry", 0.0)
	RumpBounce.kick_on(her, 1.0)
	c = BootClock.lap("sm pose", c)
	if _flat(at, here) > 0.1:
		# (Thrown out of it, not set down.)
		var from := g(at)
		her.create_tween().tween_method(func(k: float) -> void:
			her.global_position = g(from.lerp(here, k), 0.7 * 4.0 * k * (1.0 - k)), 0.0, 1.0, 0.3)
	var lid := MeshInstance3D.new()
	lid.mesh = _mesh(&"sm_lid")
	lid.material_override = GameProps.palette()
	her.add_child(lid)
	lid.position = Vector3(0.05, _crown(her), -0.2)
	lid.rotation = Vector3(0.12, 0.7, 0.2)
	lid.scale = Vector3.ONE * 0.8
	BootClock.lap("sm lid", c)
	var tw := her.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(func() -> void: BarkScript.pop(her, LINES[id], 2.0))
	tw.tween_interval(2.5)
	tw.tween_callback(func() -> void:
		# Up she gets, and the lid comes off.
		_telling = null
		her.clip(&"idle", 0.2)
		if is_instance_valid(lid):
			var from := lid.global_transform
			her.remove_child(lid)
			lid.queue_free()
			_bit(&"sm_lid", from.origin, from.basis.orthonormalized(), her.global_basis.x * 1.5 + Vector3(0, 2.4, 0), Vector3(2, 1, 5), 0.8))
	tw.tween_interval(0.45)
	tw.tween_callback(func() -> void: _she_goes(her))


## How far over the bone of her head the lid lies: on the tip of a hat, not in it.
const LID_UP := {&"trixie": 1.08}


## Over her head as she sits.
func _crown(her: StageActor) -> float:
	var sk := KitScript.skeleton_of(her)
	var b := sk.find_bone("DEF_Head") if sk != null else -1
	if b < 0:
		return 1.75
	sk.force_update_all_bone_transforms()
	return (sk.global_transform * sk.get_bone_global_pose(b)).origin.y - her.global_position.y + float(LID_UP.get(her.id, 0.58)) * sk.global_basis.get_scale().y


const OFF_YOU := 1.9


## Where she lands: not in your face, nor with her tail in a wall. As near to where it broke as that lets her.
func _sits_at(at: Vector3) -> Vector3:
	if player == null:
		return g(at)
	var you := player.global_position
	var d := (at - you) * Vector3(1, 0, 1)
	var way := d.normalized() if d.length() > 0.05 else _way
	# First where the picture has her clear of you: she has something to say.
	for seen: bool in [true, false]:
		for far: float in [maxf(OFF_YOU, d.length()), maxf(OFF_YOU, d.length() - 0.7), OFF_YOU, OFF_YOU + 0.6]:
			for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.5, -1.5, 2.0, -2.0]:
				var w := way.rotated(Vector3.UP, a)
				var p := you + w * far
				if seen and not _clear_of_you(p):
					continue
				if _fits(p, [player.get_rid()]) and _fits(p + w * 0.45, [player.get_rid()]) and _ray(g(you, 0.8), g(p, 0.8)).is_empty():
					return g(p)
	return g(at)


## Does the lens have her beside you, and not behind you or a wall?
func _clear_of_you(p: Vector3) -> bool:
	var lens := _eye()
	if lens == null:
		return true
	var from := lens.global_position
	var to := g(p, 1.1)
	var a := Vector2(from.x, from.z)
	var you := Vector2(player.global_position.x, player.global_position.z)
	return lens.is_position_in_frustum(to) and Geometry2D.get_closest_point_to_segment(you, a, Vector2(to.x, to.z)).distance_to(you) > 0.8 \
		and _ray(from, to).is_empty()


## And where she goes from there: the longest way a pony has, that keeps off you; of two as long, the one away from you.
func _leaves_to(from: Vector3) -> Vector3:
	var you := player.global_position if player != null else from + Vector3.BACK
	var away := ((from - you) * Vector3(1, 0, 1)).normalized()
	var best := from
	var most := -INF
	for k in 16:
		var w := away.rotated(Vector3.UP, TAU * k / 16)
		var far := 0.0
		while far < 15.0:
			var p := from + w * (far + 0.6)
			if _flat(p, you) < 1.35 or not _fits(p, [player.get_rid()] if player != null else []):
				break
			far += 0.6
		if far + 2.0 * w.dot(away) > most:
			most = far + 2.0 * w.dot(away)
			best = from + w * far
	return g(best)


func _she_goes(her: StageActor) -> void:
	var from := her.global_position
	var to := _leaves_to(from)
	var far := maxf(0.5, _flat(from, to))
	var way := ((to - from) * Vector3(1, 0, 1)).normalized()
	var pts: Array = []
	for k in range(1, 9):
		pts.append(g(from + way * far * k / 8.0))
	her.face(from + way * 4.0)
	her.express(&"deadpan")
	her.clip(&"trot", 0.15)
	her.glide(pts, far / 3.6)
	var tw := her.create_tween()
	tw.tween_interval(far / 3.6)
	# Gone when nopony looks, or in a while.
	tw.tween_callback(func() -> void:
		her.clip(&"idle", 0.2)
		_fade_out(her))


func _fade_out(her: StageActor) -> void:
	for k in 200:
		var cam := get_viewport().get_camera_3d()
		if not is_instance_valid(her) or cam == null or not cam.is_position_in_frustum(her.global_position + Vector3.UP) \
				or cam.global_position.distance_to(her.global_position) > 34.0:
			break
		if k > 40:
			her.global_position = g(her.global_position)
		await get_tree().create_timer(0.25).timeout
		if not is_inside_tree():
			return
	if is_instance_valid(her):
		her.queue_free()


# --- dust and noise ---------------------------------------------------------------------------------------------------

## As light as the hour is: they are drawn without the sun.
const BY_HOUR: Array[float] = [0.88, 1.0, 0.8, 0.46]


func _puff(at: Vector3, way: Vector3, size: float) -> void:
	var s := Sprite3D.new()
	s.texture = GroundCueScript.picture(&"puff")
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	var l: float = BY_HOUR[clampi(phase, 0, 3)]
	s.modulate = Color(0.93 * l, 0.87 * l, 0.74 * minf(1.0, l * 1.08), 0.92)
	s.pixel_size = size * _rng.randf_range(0.75, 1.2) / float(GroundCueScript.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	s.scale = Vector3.ONE * 0.5
	var secs := _rng.randf_range(0.45, 0.75)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "global_position", at + way * 0.55 + Vector3(0, _rng.randf_range(0.15, 0.5), 0), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector3.ONE * 1.35, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, secs * 0.55).set_delay(secs * 0.45)
	tw.chain().tween_callback(s.queue_free)


## Read behind the loading screen, not at the first blow.
const SOUNDS: Array[String] = ["smash/crash_1", "smash/crash_2", "smash/crash_3", "smash/plank_1", "smash/plank_2", "smash/plank_3", "smash/rattle", "smash/roll",
	"heist/kick", "cloud/gust", "derpy/whoosh_by", "derpy/spin_swish", "strays/pop", "strays/slam", "pinkie/tw_anvil", "wind/lift", "wild/squeak", "wild/croak_1", "wild/croak_2", "wild/croak_3", "apple/flutter"]
var _sounds := {}


func _snd(file: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not _sounds.has(file):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _sounds[file]
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 9.0
	p.max_distance = 60.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _exit_tree() -> void:
	if is_instance_valid(player):
		HornGlow.fade(player)
