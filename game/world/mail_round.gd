extends Node3D
## DERPY'S ROUND (N62 "MORE GAMEPLAY, MORE STORY"; docs/STORY_SPINE.md). A story you act in, from
## Day 5: the road into town, the sky over it, and the north wall of Sunny Acres.
##
## Letters on the road, and Derpy, who lands it perfectly, and then her sack lands on her. She has
## letters TO the ponies you sent away: a picture of each on the front, and nothing where the
## address goes. So she tries every letter box in town, and you go with her, hanging from her
## hooves: steer (left, right) and drop (E). Every box she posts spits the letter back in her face.
## Twice round, because they may be home by now. Then she cannot see at all, and knows the way by
## heart, and it is the wall of Sunny Acres, next to a slot.
## The slot answers. Post one (E) and a thank-you comes out, with that pony's picture on it,
## smiling. The next answer is quicker. The last comes out before the letter has gone in. Then,
## with nothing left to post, one more: it has Derpy's picture on it. She never gets mail.
## AFTER  Her dent stays in the wall, and the boxes in town stay shut on what they would not take.
##        She is at the slot every day with more letters, wearing hers. It is the same letter every
##        day, and she pins every one of them up.
## If you sent Derpy, her sack leans at the slot with nopony to carry it; the answers come out
## upside down, each after a bonk from the inside of the wall, and the plaster comes out toward you
## in the shape of her. Nopony says a word about any of it.
##
## State is in the story: flags mail_met, mail_flown (she has found the slot), mail_dent, mail_done;
## mail_posted (0 to 3), mail_pins (how many of her own are up) and mail_pin_day. The letters are to
## the colors in sent_looks (world/recital.gd). Everything here is laid out again from those.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Paper := preload("res://world/mail_paper.gd")
const RecitalScript := preload("res://world/recital.gd")
const BarkScript := preload("res://ui/bark.gd")
const SplatScript := preload("res://encounters/splat_pose.gd")
const MailbagScript := preload("res://encounters/mailbag.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const HER := &"derpyhooves"
const FIRST_DAY := 4
const SPOT := Vector2(-46.0, -20.0)
## The middle of the blank panel in Sunny Acres' north end, on the ground.
const WALL := Vector2(-88.8, -6.46)
const CAST_FROM := 60.0
const CAST_TILL := 80.0
const SEE_FROM := 9.0
const PAY := 90

## In the wall's frame: x right as you look at it, y up, z out toward you.
const SLOT := Vector3(-0.8, 1.08, 0.0)
const DENT := Vector3(0.72, 1.0, 0.0)
const HER_MARK := Vector3(1.75, 0, 1.75)
const YOUR_MARK := Vector3(-1.5, 0, 3.2)
const SACK_MARK := Vector3(-2.15, 0, 0.85)
const PIN_AT := Vector3(-0.27, 2.2, 0.03)
const MOST_PINS := 8

## Her way over town, round and round, and the boxes under it. OVER THE ROOFS, IN ONE WIDE LOOP (owner 2026-12-24:
## "a bit awkward and hard and you fly through buildings"). She used to thread the streets at 7.8 m between roofs up
## to 11, with a hairpin at each end, and leaning took you into the houses. Your hooves hang 1.7 under her: HIGH
## clears every roof within WIDE of this line (scratchpad/roofs.py measured them from what is drawn). Its west end turns
## short of the general store, whose gable stands at 17 (2026-12-25: it went through it).
const LOOP: Array[Vector2] = [Vector2(-42, -27), Vector2(-34, -25.8), Vector2(-26, -26), Vector2(-15, -29.2), Vector2(-5, -32.2), Vector2(3, -32.5), Vector2(7.4, -30.7),
	Vector2(9.2, -26.3), Vector2(7.4, -21.9), Vector2(3, -20.1), Vector2(-6, -20.4), Vector2(-14, -21.2), Vector2(-21, -21.6), Vector2(-29, -20.2),
	Vector2(-37.5, -18), Vector2(-45, -17.8), Vector2(-50.6, -19.6), Vector2(-52.6, -23), Vector2(-49.6, -26.6)]
const BOXES: Array[Vector2] = [Vector2(-26, -25), Vector2(-3.5, -33.2), Vector2(-14.5, -29.6), Vector2(-20.9, -22.7)]
const HIGH := 15.2
const SPEED := 7.6
const FALL := 1.15
const HIT := 3.1
const WIDE := 4.6
const ROUNDS := 2
## A press this long before you are over a box still counts.
const EARLY := 0.5
## After so long she aims for you.
const HELP_AFTER := 50.0
## Letters lying on the way to her.
const LITTER: Array[Vector2] = [Vector2(-70, -21.6), Vector2(-66.5, -20.4), Vector2(-62.5, -21.9), Vector2(-58.5, -20.6), Vector2(-54.5, -21.4), Vector2(-50.5, -20.0)]
## Who her letters are to when you have sent nopony: somepony did.
const STRANGERS: Array = [["f2b8a0", "7a4a8c"], ["a8d8c0", "e8823c"], ["f4e6b0", "4a7ab8"], ["c8a8e0", "f0d060"]]
## Seconds from a letter in to an answer out.
const ANSWERS: Array[float] = [2.3, 1.15, 0.3]
const PLASTER := Color(0.76, 0.75, 0.77)

enum { CLOSED, WAIT, GRAB, BUSY, SLOT_OPEN, POSTING, HOME }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var her: StageActor
var flying := false
## Letters the boxes have taken (and spat back) on this flight.
var drops := 0

var _day := -1
var _phase := -1
var _laid := ""
var _root: Node3D
var _flap: Node3D
var _cast: Node3D
var _cues: Node
var _sack: Node3D
var _bump: Node3D
var _held: Node3D
var _splat: SkeletonModifier3D
var _bag: Node3D
var _head_pin: BoneAttachment3D
var _chest_pin: BoneAttachment3D
var _ring: Decal
var _alone := false
var _doubles: Array = []
var _boxes: Array[Dictionary] = []
var _toward := Vector3(-1, 0, 0)
var _t := 0.0
var _call := 0.0
var _greeted := false
var _dipped := false
var _mail_n := 0

var _curve: Curve3D
var _rig: Node3D
var _aim: Node3D
var _mark: Decal
var _s := 0.0
var _off := 0.0
var _off_v := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _roll := 0.0
var _swing := 0.0
var _lean := 0.0
var _fly_t := 0.0
var _cool := 0.0
var _faces := 0
var _over := false
var _fly_y := 0.0
var _vis_was := Transform3D.IDENTITY
var _flaps_snd: AudioStreamPlayer
var _mask: Node3D
var _pictured: Array = []


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "MailRound"
	ranch = ranch_
	player = player_
	ground_fn = ground_


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func _var(id: String) -> int:
	return int(_story().call("get_var", id, 0))


func done() -> bool:
	return _flag("mail_done")


func posted() -> int:
	return clampi(_var("mail_posted"), 0, 3)


func pins() -> int:
	return clampi(_var("mail_pins"), 0, MOST_PINS)


func _sent() -> Array:
	return ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []


func sent_off() -> bool:
	return _sent().any(func(id: Variant) -> bool: return StringName(str(id)) == HER)


## Whose letters she has: the first pony you sent and the last three, or strangers.
func letters_to() -> Array:
	var all := RecitalScript.sent_colors(_story(), _sent()).filter(func(c: Variant) -> bool: return c is Array and (c as Array).size() == 2 and str(c[0]) != str(Paper.DERPY[0]))
	var out: Array = all if all.size() <= 4 else [all[0]] + all.slice(-3)
	for s: Array in STRANGERS:
		if out.size() < 4:
			out.append(s)
	return out


## Is it at the wall now, or still out on the road?
func _at_wall() -> bool:
	return _alone or done() or _flag("mail_flown")


func _open() -> bool:
	if _day < FIRST_DAY:
		return false
	# She has a sack of her own today (dead_letters.gd).
	if done() and not sent_off() and ranch.get("_dead") != null and bool(ranch.get("_dead").call("has_her")):
		return false
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK and not done()


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	if ranch.has_method("_free_for_the_end") and not bool(ranch.call("_free_for_the_end")):
		return false
	return true


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY or state == POSTING:
		return
	_alone = sent_off()
	if done() and not _alone and _var("mail_pin_day") < day:
		_story().call("set_var", "mail_pin_day", day)
		_story().call("set_var", "mail_pins", mini(pins() + 1, MOST_PINS))
	var want := _key()
	if _day >= FIRST_DAY - 1:
		_take_pictures()
	if want != _laid or _root == null:
		_send_home()
		_lay()
		_laid = want
	var far := _flat(player.global_position, here())
	# On your way here, or the night before: her body is put together ahead (she took 100 to 150 ms on the spot).
	if state == CLOSED and not _alone and far < CAST_FROM + 30.0:
		StageActor.at_hand(HER)
	if _open() and far < CAST_FROM:
		# Never before her body is ready (the first morning, if you wake up beside it: 65 ms).
		if state == CLOSED and (_alone or StageActor.may_stand(HER)):
			_call_cast()
	elif state != CLOSED and (far > CAST_TILL or not _open() and (far > 30.0 or _phase == WorldStateScript.Phase.NIGHT and far > 16.0)):
		_send_home()
	_double(state != CLOSED and far < 34.0 and not _alone)
	if state == WAIT and _free() and _open() and far < SEE_FROM:
		if _alone:
			_find_sack()
		else:
			_intro()


## The pictures on her letters, long before you see one (world/stamp_baker.gd): those to them, then
## what comes back.
func _take_pictures() -> void:
	var to := letters_to()
	if to == _pictured:
		return
	_pictured = to
	Paper.know(_story())
	Paper.ahead(to, false)
	Paper.ahead(to, true)
	Paper.ahead([Paper.DERPY], true)


func _key() -> String:
	return "%s %s %s %d %d %s" % [_day >= FIRST_DAY, done(), _at_wall(), int(_alone), pins(), _flag("fs_hole") and not _boarded()]


func _boarded() -> bool:
	return _flag("first_sight") or _phase != WorldStateScript.Phase.NIGHT


# --- places ---------------------------------------------------------------------------------

func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func spot_at() -> Vector3:
	return _g(SPOT.x, SPOT.y)


func wall_at() -> Vector3:
	return _g(WALL.x, WALL.y - 1.0) * Vector3(1, 1, 0) + Vector3(0, 0, WALL.y)


func here() -> Vector3:
	return _w(Vector3(0, 0, 1.5)) if _at_wall() else spot_at()


## A point in the wall's frame.
func _w(at: Vector3) -> Vector3:
	return wall_at() + Vector3(-at.x, at.y, -at.z)


## A point round her spot on the road: z toward where you came from, x to your right.
func _r(at: Vector3) -> Vector3:
	var b := Basis(Vector3.UP, atan2(_toward.x, _toward.z))
	var p := spot_at() + b * Vector3(at.x, 0, at.z)
	return _g(p.x, p.z, at.y)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


# --- the set --------------------------------------------------------------------------------

func _put(on: Node3D, id: StringName, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	on.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _solid(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	_root.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)


func _lay() -> void:
	if _root != null:
		_root.queue_free()
	_boxes.clear()
	_bump = null
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	# The slot has always been there.
	_flap = _put(_root, &"mail_slot", _w(SLOT), 1.0, PI).get_node(^"Flap") as Node3D
	if _day < FIRST_DAY:
		return
	for i in BOXES.size():
		var at := _g(BOXES[i].x, BOXES[i].y)
		var b := _put(_root, &"street_box", at, 1.5, _yaw_to(_g(-20, -24), at) + 0.5 * sin(i * 2.0))
		b.name = "Box%d" % i
		_put(b, &"sun_tag", b.to_global(Vector3(0, 0.66, 0.13)), 0.9, b.rotation.y)
		_solid(at, Vector3(0.5, 2.0, 0.5))
		(b.get_node(^"Flag") as Node3D).rotation.x = 0.0 if _flag("mail_flown") else 1.5
		if _flag("mail_flown"):
			_leave_one(b, i)
		_boxes.append({"node": b, "at": at, "n": 0, "wait": 0.0, "ring": null, "star": null})
	if not _flag("mail_met") and not _at_wall():
		for i in LITTER.size():
			_lie(_root, letters_to()[i % 4], false, _g(LITTER[i].x, LITTER[i].y), i * 1.9)
	# If she is in there now, it comes out the other way (below).
	# Or she has been all the way through it (world/sight_broke_in.gd): open by night, boarded up by day.
	if _flag("fs_hole"):
		_put(_root, &"sight_hole", _w(DENT), 1.0, PI)
		if _boarded():
			_put(_root, &"sight_boards", _w(DENT), 1.0, PI)
	elif _flag("mail_dent") and not _alone:
		_put(_root, &"derpy_dent", _w(DENT), 1.0, PI)
	if not _flag("fs_hole") and _alone and (posted() > 0 or _flag("mail_met") or done()):
		_bulge(1.0 if done() else 0.35 + 0.22 * posted())
	for i in (4 if done() else posted()):
		_lie(_root, letters_to()[i], true, _pile(i), 0.5 * sin(i * 2.6) + PI)
	for i in pins():
		var p := Paper.envelope(Paper.DERPY, true)
		_root.add_child(p)
		p.global_position = _w(PIN_AT + Vector3(0.54 * (i % 2), 0.38 * (i / 2), 0.0))
		p.rotation = Vector3(0, PI, 0.05 * sin(i * 2.3))


## One letter, hanging out of a box that is shut on it.
func _leave_one(b: Node3D, i: int) -> void:
	var p := Paper.envelope(letters_to()[i], false)
	b.add_child(p)
	p.position = Vector3(0.02, 1.02, 0.36)
	p.rotation = Vector3(0.25, 0, 0.12 * (1 if i % 2 else -1))
	p.scale = Vector3.ONE * 0.62


## An envelope on the grass, picture up.
func _lie(on: Node3D, colors: Array, thanks: bool, at: Vector3, yaw: float) -> Node3D:
	var p := Paper.envelope(colors, thanks)
	on.add_child(p)
	p.global_position = at + Vector3(0, 0.05, 0)
	p.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	return p


func _pile(i: int) -> Vector3:
	return _w(SLOT * Vector3(1, 0, 1) + Vector3(0.5 * sin(i * 2.4), 0.02 * i, 0.75 + 0.22 * cos(i * 1.9)))


## The plaster, out toward you, so far.
func _bulge(k: float) -> void:
	if _bump == null:
		_bump = _put(_root, &"derpy_bump", _w(DENT), 1.0, PI)
		GameProps.tint(_bump, PLASTER)
	_bump.scale = Vector3(1, 1, k)


# --- the cast -------------------------------------------------------------------------------

func _call_cast() -> void:
	_t = 0.0
	_call = 3.0
	_greeted = false
	_new_cues()
	_cast = Node3D.new()
	_cast.name = "Cast"
	add_child(_cast)
	if _alone:
		_sack = _put(_cast, &"mail_sack", _w(SACK_MARK), 1.0, PI + 0.3)
		_sack.rotation.z = 0.2
		_put(_cast, &"muffin", _w(Vector3(-1.45, 0, 1.2)), 1.3, PI)
		if done():
			state = HOME
		elif _flag("mail_met"):
			_open_slot()
		else:
			state = WAIT
			for i in 4:
				_lie(_cast, letters_to()[i], false, _fan(i), PI + 0.25 * (i - 1.5))
		return
	_spawn_her()
	if done():
		state = HOME
		_wear()
		_stand_her(_w(HER_MARK), _w(SLOT))
		_sack = _put(_cast, &"mail_sack", _w(SACK_MARK), 1.0, PI + 0.3)
	elif _flag("mail_flown"):
		_sack = _put(_cast, &"mail_sack", _w(SACK_MARK), 1.0, PI + 0.3)
		_stand_her(_w(HER_MARK), _w(YOUR_MARK))
		_open_slot()
	elif _flag("mail_met"):
		_ready_to_go()
	else:
		state = WAIT
		her.flight.take_off(0.01)
		her.express(&"happy", 0.0)


func _spawn_her() -> void:
	her = StageActor.spawn(_cast, HER, spot_at())
	var sk := _skeleton()
	_bag = MailbagScript.attach(sk)
	_splat = SplatScript.attach(sk)
	_head_pin = BoneAttachment3D.new()
	_head_pin.bone_name = "Head"
	sk.add_child(_head_pin)
	_chest_pin = BoneAttachment3D.new()
	_chest_pin.bone_name = "Chest2"
	sk.add_child(_chest_pin)


func _skeleton() -> Skeleton3D:
	return her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _stand_her(at: Vector3, toward: Vector3) -> void:
	her.stop()
	her.body.position = Vector3.ZERO
	her.body.rotation = Vector3.ZERO
	her.body.scale = Vector3.ONE
	_splat.influence = 0.0
	her.rotation = Vector3.ZERO
	her.global_position = at
	her.face(toward)
	if her.flight != null and her.flight.amount > 0.0:
		her.flight.land(0.01)
	her.clip(&"idle", 0.1)


## Off the ground over her spot, hooves down to you.
func _ready_to_go() -> void:
	_stand_her(spot_at() + Vector3(0, 1.75, 0), _g(LOOP[1].x, LOOP[1].y))
	her.flight.take_off(0.3)
	her.express(&"happy")
	_sack = _put(_cast, &"mail_sack", _r(Vector3(-1.9, 0, -0.6)), 1.0, atan2(_toward.x, _toward.z))
	_ring = GroundCue.make(Color(1.0, 0.8, 0.35), 0.9, 1.1)
	_cast.add_child(_ring)
	_ring.global_position = spot_at()
	state = GRAB


func _open_slot() -> void:
	state = SLOT_OPEN
	_hold_next()


## The next letter, in her mouth; or, with nopony to hold it, on top of the sack.
func _hold_next() -> void:
	_drop_held()
	_held = Paper.envelope(letters_to()[posted()], false)
	if _alone:
		_cast.add_child(_held)
		_held.global_position = _w(SACK_MARK + Vector3(0.05, 1.25, 0.15))
		_held.rotation = Vector3(-0.35, PI + 0.3, 0.1)
		return
	_cast.add_child(_held)
	_held.global_transform = _muzzle()
	_held.reparent(_head_pin)


func _drop_held() -> void:
	if _held != null and is_instance_valid(_held):
		_held.queue_free()
	_held = null


## In front of her mouth, picture out.
func _muzzle() -> Transform3D:
	var fwd := -her.global_basis.z
	return Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)) * Basis(Vector3.RIGHT, -0.15), her.face_point() + fwd * 0.42 + Vector3(0, -0.3, 0))


## Hers, on her chest, where everypony can see it.
func _wear() -> void:
	for c in _chest_pin.get_children():
		c.queue_free()
	var p := Paper.envelope(Paper.DERPY, true)
	_cast.add_child(p)
	var fwd := -her.global_basis.z
	p.global_transform = Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)) * Basis(Vector3.RIGHT, -0.2), her.global_position + fwd * 0.62 + Vector3(0, 0.78, 0))
	p.scale = Vector3.ONE * 0.66
	p.reparent(_chest_pin)


func _send_home() -> void:
	state = CLOSED
	flying = false
	_drop_held()
	_ring = null
	_mark = null
	her = null
	_sack = null
	_head_pin = null
	_chest_pin = null
	if _cast != null:
		_cast.queue_free()
		_cast = null
	_new_cues()
	_quiet(false)
	_double(false)


## One of her: while she is at her letters, the one in your pen, on your line or about is away.
func _double(on: bool) -> void:
	if not on:
		for e: Array in _doubles:
			if is_instance_valid(e[0]):
				StageActor.bring_back(e[0])
		_doubles.clear()
		return
	if _doubles.is_empty() and not _free():
		return
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


# --- every frame ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _root == null or player == null or _story() == null:
		return
	if flying:
		_fly(delta)
		return
	if _cast != null and state != BUSY:
		_cast.visible = not Cinematic.is_playing()
	if Cinematic.is_playing() or state == CLOSED or state == BUSY:
		return
	_t += delta
	if state == WAIT and her != null:
		# Round and round over the road, and a letter now and then.
		var a := _t * 0.8
		var at := spot_at() + Vector3(cos(a) * 4.5, 7.5 + 0.8 * sin(a * 1.7), sin(a) * 4.5)
		her.global_position = at
		her.rotation = Vector3(0, atan2(sin(a), -cos(a)), 0.25)
		_call -= delta
		if _call <= 0.0:
			_call = 2.6
			_flutter_down(at)
	elif state == GRAB and her != null:
		her.global_position = spot_at() + Vector3(0, 1.75 + 0.08 * sin(_t * 3.0), 0)
	elif state == HOME:
		_every_day(delta)


func _flutter_down(from: Vector3) -> void:
	var l := FlyingLetters.burst(_cues, from, Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)), 1, ground_fn, randi())
	_snd("flutter", from, -4.0, 12.0)
	var tw := l.create_tween()
	tw.tween_interval(14.0)
	tw.tween_callback(l.queue_free)


## What E does here, or "".
func offer(from: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	if state == GRAB:
		return "hold on tight" if _flat(from, spot_at()) < 2.6 else ""
	if state == SLOT_OPEN:
		return "post a letter" if _flat(from, _w(SLOT + Vector3(0, 0, 1.0))) < 3.4 else ""
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == GRAB:
		_round()
	elif posted() < 3:
		_post()
	else:
		_last_letter()
	return true


# --- cameras --------------------------------------------------------------------------------

func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## Play `shots` with the set clear; true if it was skipped. `with_you`: you are in it.
func _film(shots: Array, at: Vector3, with_you := false) -> bool:
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.get(k) is Vector3 and not s.has("follow"):
				cams.append(s[k])
	var hidden := StageActor.clear_set(ranch, at, 24.0)
	hidden.append_array(StageActor.clear_view(ranch, cams, at + Vector3(0, 0.8, 0), [self, player, ranch.get_node_or_null(^"Buildings/Depot")].filter(func(k: Variant) -> bool: return k != null)))
	_quiet(true)
	var first: Callable = shots[0].get("call", Callable())
	shots[0]["call"] = func() -> void:
		player.visible = with_you
		if first.is_valid():
			first.call()
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_new_cues()
	player.visible = true
	StageActor.restore_set(hidden)
	_quiet(false)
	return skipped


func _stand_player(at: Vector3, toward: Vector3) -> void:
	at.y = float(ground_fn.call(at.x, at.z)) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	var yaw := _yaw_to(at, toward)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, yaw, 0)
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _new_cues() -> void:
	if _cues != null and is_instance_valid(_cues):
		_cues.free()
	_cues = Node3D.new()
	_cues.name = "Cues"
	add_child(_cues)
	_mask = null


## Her voice for it: assets/audio/voice/proof/derpyhooves/mail_<take>.wav.
func _line(take: String, text: String) -> void:
	if her != null:
		her.speak("derpyhooves/mail_" + take, text, Cinematic.shared(get_tree()))


## Her face: `side` to the right of her as you look at her, `back` away. `place` puts her where she
## is for it: the camera is worked out from her face before `call` runs.
func _face_shot(side: float, back: float, secs: float, call: Callable, up := 0.06, place := Callable()) -> Dictionary:
	return {"time": secs, "fov": 34.0, "dof": "look", "ease": "hold",
		"setup": func() -> Dictionary:
			if place.is_valid():
				place.call()
			var f := her.face_point()
			var b := Basis(Vector3.UP, her.rotation.y + PI)
			return {"from": f + b * Vector3(side, up, back), "look": f + b * Vector3(side * -0.06, 0.02, 0)},
		"call": call}


## From in there, out through the slot. The dark round it is the inside of the wall.
func _peep(look: Vector3, secs: float, call: Callable, fov := 46.0) -> Dictionary:
	return {"from": _w(SLOT + Vector3(0, 0, 0.1)), "ease": "hold", "look": look, "time": secs, "fov": fov, "dof": "look", "dof_amount": 0.02, "stay": true,
		"call": func() -> void:
			_mask_on()
			call.call()}


func _mask_on() -> void:
	_mask_off()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_mask = Node3D.new()
	cam.add_child(_mask)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.012, 0.01, 0.018)
	m.disable_fog = true
	var h := 0.3 * tan(deg_to_rad(cam.fov * 0.5))
	# Above, below, either side: a slot across the middle of the picture.
	for e: Array in [["Top", Vector2(4.0 * h, 2.0 * h), Vector2(0, 1.44 * h)], ["Low", Vector2(4.0 * h, 2.0 * h), Vector2(0, -1.44 * h)],
			["L", Vector2(2.0 * h, 2.0 * h), Vector2(-2.42 * h, 0)], ["R", Vector2(2.0 * h, 2.0 * h), Vector2(2.42 * h, 0)]]:
		var q := MeshInstance3D.new()
		q.name = e[0]
		var mesh := QuadMesh.new()
		mesh.size = e[1]
		mesh.material = m
		q.mesh = mesh
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mask.add_child(q)
		q.position = Vector3(e[2].x, e[2].y, -0.3)


## The flap comes down on it.
func _mask_shut(secs: float) -> void:
	if _mask == null or not is_instance_valid(_mask):
		return
	var top := _mask.get_node(^"Top") as Node3D
	top.create_tween().tween_property(top, "position:y", top.position.y * 0.3, secs)


func _mask_off() -> void:
	if _mask != null and is_instance_valid(_mask):
		_mask.queue_free()
	_mask = null


# --- hello ----------------------------------------------------------------------------------

func _fan(i: int) -> Vector3:
	var p := Vector3(-0.84 + 0.56 * i, 0.01 * i, 1.75 + 0.1 * absf(i - 1.5))
	return _w(p + Vector3(-0.4, 0, 0.3)) if _alone else _r(p)


func _intro() -> void:
	state = BUSY
	_set_flag("mail_met")
	_new_cues()
	var d := (player.global_position - spot_at()) * Vector3(1, 0, 1)
	_toward = d.normalized() if d.length() > 0.5 else Vector3(-1, 0, 0)
	var shots: Array = [
		# A perfect landing.
		{"from": _r(Vector3(1.9, 0.7, 5.4)), "to": _r(Vector3(1.6, 0.8, 4.8)), "look_node": her, "look_height": 0.75, "time": 2.9, "fov": 44.0,
			"call": func() -> void:
				her.global_position = _r(Vector3(-2.5, 6.5, -7.0))
				her.rotation = Vector3.ZERO
				her.face(_r(Vector3(0, 0, 4)))
				her.glide([_r(Vector3(-0.6, 2.2, -2.0)), _r(Vector3.ZERO)], 1.9, Tween.TRANS_SINE, Tween.EASE_OUT)
				SceneSound.bed(_cues, &"wing_flaps", 0.0, 0.0)
				_after(1.75, func() -> void: her.flight.land(0.3))
				_after(1.95, func() -> void:
					_new_beds()
					SceneSound.play(_cues, &"okay_sparkle")
					her.squash(Vector3(0, 1, 0), 0.08, 0.3))},
		_face_shot(0.45, 2.3, 2.6, func() -> void:
			her.express(&"grin", 0.1)
			_after(0.25, func() -> void: _line("landing", "I stuck the landing!"))),
		# The rest of it.
		{"from": _r(Vector3(2.6, 1.1, 4.4)), "look": _r(Vector3(0, 1.0, 0)), "ease": "hold", "time": 3.3, "fov": 44.0,
			"call": func() -> void:
				SceneSound.play(_cues, &"fall_whistle")
				_after(1.0, _sack_lands)},
		# Who they are to.
		{"from": _r(Vector3(0.1, 1.75, 2.75)), "to": _r(Vector3(0.0, 1.62, 2.68)), "look": _r(Vector3(0.0, 0.0, 1.78)), "time": 2.8, "fov": 42.0,
			"call": func() -> void:
				for i in 4:
					_lie(_cast, letters_to()[i], false, _fan(i), atan2(_toward.x, _toward.z) + 0.16 * (1.5 - i))
				her.global_position = _r(Vector3(0, 0, 0.1))
				_splat.influence = 0.0
				# (Off her back, and where it stands all day: she said the rest of it standing in it.)
				if _sack != null and is_instance_valid(_sack):
					_sack.global_position = _r(Vector3(-1.9, 0, -0.6))
				her.body.position.y = 0.0
				her.face(_r(Vector3(0, 0, 4)))
				_after(0.25, func() -> void: _line("moved", "These ponies all moved away."))},
		_face_shot(-0.5, 2.3, 2.8, func() -> void:
			her.express(&"worried", 0.1)
			_after(0.2, func() -> void: _line("where", "Nopony wrote down where."))),
		_face_shot(0.5, 2.3, 2.6, func() -> void:
			her.express(&"grin", 0.08)
			_after(0.25, func() -> void: _line("light", "You look nice and light!")))]
	await _film(shots, spot_at())
	# As if you had come back to her.
	_send_home()
	_lay()
	_laid = _key()
	_call_cast()


func _new_beds() -> void:
	for c in _cues.get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).playing and String(c.name).contains("wing_flaps"):
			SceneSound.stop(c as AudioStreamPlayer, 0.2)


func _sack_lands() -> void:
	var top := _r(Vector3(0, 9.0, 0))
	_sack = _put(_cast, &"mail_sack", top, 1.0, atan2(_toward.x, _toward.z))
	var tw := _sack.create_tween()
	tw.tween_property(_sack, "global_position", _r(Vector3(0, 0.75, 0)), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		SceneSound.play(_cues, &"rump_thud")
		SceneSound.play(_cues, &"letters_burst")
		SceneSound.play(_cues, &"letters_flutter")
		Cinematic.shared(get_tree()).kick(0.1)
		_splat.influence = 1.0
		her.body.position.y = DerpyOpening.SPLAT_DROP
		her.squash(Vector3(0, 1, 0), 0.4, 0.5)
		her.express(&"dazed_goofy", 0.0)
		FlyingLetters.burst(_cast, _r(Vector3(0, 1.2, 0)), Vector3(0.1, 1, 0.1), 26, ground_fn, 5))
	tw.tween_property(_sack, "global_position", _r(Vector3(0, 0.5, -0.05)), 0.07)
	tw.parallel().tween_property(_sack, "scale", Vector3(1.25, 0.7, 1.25), 0.07)
	tw.tween_property(_sack, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Nopony is carrying it.
func _find_sack() -> void:
	state = BUSY
	_set_flag("mail_met")
	_new_cues()
	var shots: Array = [
		{"from": _w(Vector3(-3.6, 1.5, 5.6)), "to": _w(Vector3(-3.1, 1.2, 4.4)), "look": _w(SACK_MARK + Vector3(0.3, 0.5, 0)), "time": 3.6, "fov": 42.0,
			"call": func() -> void: SceneSound.play(_cues, &"letters_flutter")},
		{"from": _w(Vector3(-0.4, 1.7, 3.5)), "to": _w(Vector3(-0.4, 1.5, 3.3)), "look": _w(Vector3(-0.4, 0, 2.05)), "time": 3.2, "fov": 42.0},
		# Bonk.
		{"from": _w(Vector3(-0.9, 1.2, 4.0)), "to": _w(Vector3(-0.7, 1.15, 3.6)), "look": _w(Vector3(0.1, 1.0, 0)), "time": 4.6, "fov": 42.0,
			"call": func() -> void:
				_after(1.2, func() -> void: _bonk(0.35))
				_after(2.7, func() -> void: _clack(0.5))}]
	await _film(shots, _w(Vector3(0, 0, 1.5)))
	_send_home()
	_lay()
	_laid = _key()
	_call_cast()


## Somepony has walked into the other side of the wall.
func _bonk(k: float) -> void:
	_snd("inside", _w(DENT), 2.0, 14.0)
	if Cinematic.is_playing():
		Cinematic.shared(get_tree()).kick(0.05)
	_bulge(k * 1.25)
	_bump.create_tween().tween_property(_bump, "scale:z", k, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		_puff(_w(DENT + Vector3(0.55 * cos(i * 1.05), 0.6 * sin(i * 1.05), 0.1)), 0.35)


# --- the round ------------------------------------------------------------------------------

func _way() -> Curve3D:
	if _curve == null:
		_curve = Curve3D.new()
		_curve.bake_interval = 0.4
		var n := LOOP.size()
		for i in n + 1:
			var a := LOOP[(i - 1 + n) % n]
			var b := LOOP[(i + 1) % n]
			var t := Vector3(b.x - a.x, 0, b.y - a.y) / 6.0
			var p := LOOP[i % n]
			_curve.add_point(Vector3(p.x, 0, p.y), -t, t)
	return _curve


## [place, way] so far along, `off` to the right of it, on the ground.
func _along(s: float, off := 0.0) -> Array:
	var c := _way()
	var len_ := c.get_baked_length()
	var a := c.sample_baked(fposmod(s, len_), true)
	var b := c.sample_baked(fposmod(s + 0.6, len_), true)
	var f := (b - a).normalized()
	var p := a + f.cross(Vector3.UP) * off
	return [_g(p.x, p.z), f]


func _round() -> void:
	state = BUSY
	_new_cues()
	if _ring != null:
		_ring.queue_free()
		_ring = null
	_s = 0.0
	_off = 0.0
	_off_v = 0.0
	_dip = 0.0
	_dip_v = 0.0
	_roll = 0.0
	_fly_t = 0.0
	_cool = 0.6
	_drop_t = 0.0
	_faces = 0
	drops = 0
	_over = false
	_fly_y = spot_at().y
	_rig = Node3D.new()
	_aim = Node3D.new()
	_cues.add_child(_rig)
	_cues.add_child(_aim)
	_mark = GroundCue.make(Color(1.0, 1.0, 1.0), 1.5, 2.8)
	_cues.add_child(_mark)
	for b in _boxes:
		b.n = 0
		b.wait = 0.0
		b.ring = GroundCue.make(Color(0.78, 0.12, 1.0), HIT * 1.15, 2.6)
		_cues.add_child(b.ring)
		(b.ring as Node3D).global_position = b.at
		b.star = GameProps.make(&"star")
		_cues.add_child(b.star)
		GameProps.tint(b.star, Color(0.8, 0.25, 1.0), 0.6)
		(b.star as Node3D).scale = Vector3.ONE * 4.6
		(b.star as Node3D).global_position = (b.at as Vector3) + Vector3(0, 4.2, 0)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		_vis_was = vis.transform
	_plant_you(false)
	_catapult_rests(true)
	var shots: Array = [
		{"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 58.0, "dof_amount": 0.0,
			"until": func() -> bool: return _over,
			"caption": "%s  %s  steer      %s  drop" % [_key_of(&"move_left"), _key_of(&"move_right"), _key_of(&"interact")],
			"call": func() -> void:
				flying = true
				_fly(0.0)
				her.express(&"grin")
				_flaps_snd = SceneSound.bed(_cues, &"wing_flaps", 0.0, 0.3)
				SceneSound.music(_cues, &"derpy_theme", -2.0)}]
	shots.append_array(_crash())
	await _film(shots, _w(Vector3(0, 0, 3.0)), true)
	flying = false
	_catapult_rests(false)
	_set_flag("mail_flown")
	_set_flag("mail_dent")
	if vis != null:
		vis.transform = _vis_was
	_plant_you(true)
	_send_home()
	_lay()
	_laid = _key()
	_stand_player(_w(YOUR_MARK), _w(SLOT))
	_call_cast()


## Its bullseye is laid wherever you go by: here it would be one more place to drop a letter.
func _catapult_rests(on: bool) -> void:
	var town: Variant = ranch.get("rnl_world")
	var c: Variant = (town as Object).get("catapult") if town is Object and is_instance_valid(town) else null
	if c is Object and is_instance_valid(c):
		(c as Object).call("rest", on)


static func _key_of(action: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


func _plant_you(on: bool) -> void:
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = on


var _drop_t := 0.0


## A frame of it: along her way, where you lean, down when a letter hits her.
func _fly(delta: float) -> void:
	_fly_t += delta
	var steer := 0.0
	if InputMap.has_action(&"move_left"):
		steer = Input.get_axis(&"move_left", &"move_right")
	var speed := SPEED * (1.0 + 0.16 * float(drops >= BOXES.size()))
	_s += speed * delta * smoothstep(0.0, 1.6, _fly_t)
	# She drifts, more and more the less she can see.
	var gust := 0.15 * _faces * sin(_fly_t * 1.3)
	_off_v = lerpf(_off_v, steer * 6.2 + gust, clampf(delta * 5.0, 0.0, 1.0))
	_off = clampf(_off + _off_v * delta, -WIDE, WIDE)
	_dip_v += (-_dip * 26.0 - _dip_v * 5.0) * delta
	_dip += _dip_v * delta
	_roll = lerpf(_roll, -_off_v * 0.07, clampf(delta * 5.0, 0.0, 1.0))
	var a := _along(_s, _off)
	var f: Vector3 = a[1]
	var f2: Vector3 = _along(_s + 3.5)[1]
	_fly_y = lerpf(_fly_y, (a[0] as Vector3).y, clampf(delta * 1.5, 0.0, 1.0)) if delta > 0.0 else (a[0] as Vector3).y
	var up := smoothstep(0.0, 2.8, _fly_t)
	var p := a[0] as Vector3
	p.y = _fly_y + lerpf(1.75, HIGH, up) + _dip
	p = (spot_at() + Vector3(0, 1.75, 0)).lerp(p, smoothstep(0.0, 1.4, _fly_t))
	var bank := clampf(_roll + 0.6 * f.cross(f2).y, -0.45, 0.45)
	_hang(p, f, bank, _fly_t)
	# (Close behind her till you are out of the trees: from its full way back the lens began in the leaves.)
	var far := smoothstep(0.2, 1.7, _fly_t)
	_rig.global_position = p - f * lerpf(3.0, 7.4, far) + Vector3(0, lerpf(1.3, 3.4, far), 0) - f.cross(Vector3.UP) * _off * 0.25
	_aim.global_position = p + f * 7.0 - Vector3(0, 5.0, 0)
	# Where one would come down.
	var m := _along(_s + speed * FALL, _off)
	_mark.global_position = m[0]
	_cool -= delta
	var over: Dictionary = {}
	for b in _boxes:
		b.wait = maxf(0.0, float(b.wait) - delta)
		var on: bool = b.wait <= 0.0 and int(b.n) < _lap()
		(b.ring as Decal).visible = on
		(b.star as Node3D).visible = on
		(b.star as Node3D).rotation.y = _fly_t * 2.2
		if on and _flat(b.at, m[0]) < HIT:
			over = b
	GroundCue.set_color(_mark, Color(0.5, 1.0, 0.45) if not over.is_empty() else Color(1, 1, 1))
	# She leans to the next box a little by herself, unless you lean the other way; later on, a lot.
	for b in _boxes:
		var to := (b.at as Vector3) - (m[0] as Vector3)
		var aside := clampf(to.dot(f.cross(Vector3.UP)), -1.0, 1.0)
		if (b.ring as Decal).visible and to.length() < 12.0 and aside * steer >= 0.0:
			_off_v += aside * delta * (30.0 if _fly_t > HELP_AFTER else 9.0)
	# A press just short of a box waits for it.
	_drop_t = maxf(0.0, _drop_t - delta)
	var let_go := false
	if InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact") and _drop_t <= 0.0:
		_drop_t = EARLY
		let_go = not _box_ahead(f, m[0])
	if up > 0.6 and _cool <= 0.0 and drops < BOXES.size() * ROUNDS and (let_go or not over.is_empty() and (_drop_t > 0.0 or _fly_t > HELP_AFTER)):
		_drop_t = 0.0
		_cool = 0.45
		_let_fall(p, m[0], over)


## Is the next moment's letter still going to reach one?
func _box_ahead(f: Vector3, mark: Vector3) -> bool:
	for b in _boxes:
		if not (b.ring as Decal).visible:
			continue
		var to := ((b.at as Vector3) - mark) * Vector3(1, 0, 1)
		if to.length() < HIT or to.dot(f) > 0.0 and to.dot(f) < SPEED * EARLY + HIT * 0.5 and absf(to.dot(f.cross(Vector3.UP))) < HIT:
			return true
	return false


## Which time round it is: a box is tried again only once all of them have been tried.
func _lap() -> int:
	var least := ROUNDS
	for b in _boxes:
		least = mini(least, int(b.n))
	return mini(least + 1, ROUNDS)


## You, by your hooves, from hers.
func _hang(p: Vector3, f: Vector3, bank: float, t: float) -> void:
	her.global_position = p
	her.rotation = Vector3(0, atan2(-f.x, -f.z), bank)
	_swing = 0.16 * sin(t * 2.7)
	player.global_position = p + Vector3(0, -1.72, 0) - f * 0.12
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		# From where your hooves are, not from where they would stand.
		_lean = lerpf(_lean, clampf(bank * 1.3, -0.5, 0.5), 0.12)
		vis.rotation = Vector3(0.1 + _swing, atan2(-f.x, -f.z), _lean + 0.1 * sin(t * 1.9))
		vis.position = Vector3(0, 1.75, 0) - vis.basis.orthonormalized() * Vector3(0, 1.75, 0)
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(&"rear"):
		if an.current_animation != &"rear":
			an.play(&"rear", 0.0, 0.0)
		an.seek(0.6 + 0.05 * sin(t * 5.0), true)


func _let_fall(from: Vector3, to: Vector3, box: Dictionary) -> void:
	if Cinematic.shared(get_tree()).speaking == "":
		Cinematic.shared(get_tree()).line("")
	var e := Paper.envelope(letters_to()[drops % 4], false)
	_cues.add_child(e)
	e.scale = Vector3.ONE * 1.5
	var hit := not box.is_empty()
	var end := (box.at as Vector3) + Vector3(0, 1.75, 0) if hit else to + Vector3(0, 0.05, 0)
	var a := from + Vector3(0, -1.2, 0)
	SceneSound.play(_cues, &"letters_flutter", -6.0)
	var spin := randf_range(-2.0, 2.0)
	var tw := e.create_tween()
	tw.tween_method(func(k: float) -> void:
		e.global_position = a.lerp(end, k) * Vector3(1, 0, 1) + Vector3(0, lerpf(a.y, end.y, k * k), 0)
		e.rotation = Vector3(-PI * 0.5 * k + 0.4 * sin(k * 9.0) * (1.0 - k), spin * k, 0.3 * sin(k * 7.0) * (1.0 - k)), 0.0, 1.0, FALL)
	if not hit:
		return
	box.n = int(box.n) + 1
	box.wait = 5.0
	drops += 1
	var n := drops
	tw.tween_callback(func() -> void:
		e.queue_free()
		_snd("flap", box.at, 0.0, 14.0)
		_twinkle((box.at as Vector3) + Vector3(0, 2.2, 0), 8, 1.0, Color(1.0, 0.85, 0.3))
		var b := box.node as Node3D
		b.create_tween().tween_property(b.get_node(^"Flag"), "rotation:x", 0.0, 0.2))
	_after(FALL + 0.55, func() -> void: _spit(box, n))


## It would rather not.
func _spit(box: Dictionary, n: int) -> void:
	if not flying:
		return
	var b := box.node as Node3D
	var door := b.get_node(^"Door") as Node3D
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3(1.75, 1.2, 1.75), 0.12)
	tw.tween_property(b, "scale", Vector3(1.35, 1.8, 1.35), 0.08)
	tw.tween_property(b, "scale", Vector3.ONE * 1.5, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var dt := door.create_tween()
	dt.tween_property(door, "rotation:x", 1.9, 0.1).set_delay(0.12)
	dt.tween_property(door, "rotation:x", 0.0, 0.25).set_delay(0.7)
	_snd("spit", box.at, 4.0, 20.0)
	var many := 1 if n <= BOXES.size() else 3
	for i in many:
		var e := Paper.envelope(letters_to()[(n - 1 + i) % 4], false)
		_cues.add_child(e)
		e.scale = Vector3.ONE * 1.2
		var a := (box.at as Vector3) + Vector3(0, 1.8, 0)
		e.global_position = a
		var fly := e.create_tween()
		fly.tween_interval(0.12 + 0.13 * i)
		fly.tween_method(func(k: float) -> void:
			if her == null:
				return
			e.global_position = a.lerp(her.face_point(), k * k * 0.5 + k * 0.5) + Vector3(0, sin(PI * k) * 1.6, 0)
			e.rotation = Vector3(k * 9.0, k * 5.0, 0), 0.0, 1.0, 0.6)
		fly.tween_callback(func() -> void:
			e.queue_free()
			_slap(i == 0, n))


## In the face.
func _slap(first: bool, n: int) -> void:
	if not flying or her == null:
		return
	_faces += 1
	# The first few in her face, and every other one after.
	_stick(_faces - 1)
	_hall("slap", 0.0)
	_dip_v -= 4.2
	_off_v += 1.6 * (1.0 if _faces % 2 else -1.0)
	Cinematic.shared(get_tree()).kick(0.07)
	her.express(&"wince", 0.0)
	_after(0.35, func() -> void:
		if her != null:
			her.express(&"grin", 0.1))
	if not first:
		return
	var said: Array = [["home", "Nopony home there!"], ["either", "Not here either!"], ["ours", "Wrong house! Nice house!"], ["again", "Maybe they are home now!"],
		["still", "Still not home!"], ["see", "I can't see a thing!"], [], ["heart", "I know the way by heart."]][n - 1]
	if not said.is_empty():
		_after(0.15, func() -> void: _line(said[0], said[1]))
	if n >= BOXES.size() * ROUNDS:
		_after(1.5, func() -> void: _over = true)


## One more of them on her: her face first, then wherever there is room.
func _stick(i: int) -> void:
	var fwd := -her.global_basis.z
	var side := her.global_basis.x
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + i
	var face: Array[Vector3] = [Vector3(0.12, 0.05, 0.36), Vector3(-0.17, -0.06, 0.37), Vector3(0.02, 0.3, 0.2), Vector3(0.22, -0.18, 0.3), Vector3(-0.24, 0.2, 0.24)]
	var e := Paper.envelope(letters_to()[i % 4], false)
	_cues.add_child(e)
	var out := fwd
	var at := her.face_point()
	if i < face.size():
		at += side * face[i].x + Vector3(0, face[i].y, 0) + fwd * face[i].z
		out = (fwd + side * face[i].x * 1.6).normalized()
	else:
		# On her back, where you can see them from behind.
		var s := 1.0 if i % 2 else -1.0
		out = (side * s * rng.randf_range(0.2, 1.0) - fwd * rng.randf_range(0.5, 1.0)).normalized()
		at = her.global_position + Vector3(0, rng.randf_range(0.95, 1.4), 0) + side * s * rng.randf_range(0.05, 0.3) - fwd * rng.randf_range(0.1, 0.45)
	e.global_transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.BACK, rng.randf_range(-0.7, 0.7)), at)
	e.reparent(_head_pin if i < face.size() else _chest_pin)
	e.set_meta(&"stuck", true)


func _unstick() -> void:
	if her == null:
		return
	for pin: Node in [_head_pin, _chest_pin]:
		for c in pin.get_children():
			if c.has_meta(&"stuck"):
				c.queue_free()


# --- the wall -------------------------------------------------------------------------------

func _crash() -> Array:
	var in_from := _w(Vector3(-0.6, 19.0, 46.0))
	var at_wall := _w(DENT * Vector3(1, 0, 1) + Vector3(0, 0.12, 0.8))
	var path := func(k: float) -> void:
		if her == null:
			return
		# Between the barn and the house, and down.
		var p := in_from.lerp(at_wall, k)
		p.y = lerpf(in_from.y, at_wall.y + 1.6 * (1.0 - smoothstep(0.93, 1.0, k)), 1.0 - pow(1.0 - k, 1.7))
		_hang(p, (at_wall - in_from).slide(Vector3.UP).normalized(), 0.35 * sin(k * 16.0), k * 7.0)
	return [
		{"from": _w(Vector3(-1.6, 1.3, 6.5)), "to": _w(Vector3(-1.4, 1.3, 5.5)), "look_node": her, "look_height": 0.0, "time": 2.3, "fov": 44.0, "fov_to": 20.0, "ease": "linear",
			"call": func() -> void:
				flying = false
				for b in _boxes:
					(b.ring as Node3D).visible = false
					(b.star as Node3D).visible = false
				_mark.visible = false
				SceneSound.play(_cues, &"fall_whistle", -3.0)
				_cues.create_tween().tween_method(path, 0.0, 0.62, 2.3)},
		# From in there: something is coming.
		_peep(_w(Vector3(-0.5, 1.6, 20.0)), 1.95, func() -> void:
			_room(true)
			var tw := _cues.create_tween()
			tw.tween_method(path, 0.62, 1.0, 1.3)
			tw.tween_callback(func() -> void:
				_mask_shut(0.03)
				_room(false)
				SceneSound.stop(_flaps_snd, 0.0)
				_hall("inside", 4.0)
				SceneSound.play(_cues, &"bonk")
				Cinematic.shared(get_tree()).kick(0.1))),
		# From out here.
		{"from": _w(Vector3(3.4, 1.4, 4.6)), "look": _w(Vector3(-0.1, 0.75, 0.7)), "ease": "hold", "time": 4.0, "fov": 44.0,
			"call": func() -> void:
				_mask_off()
				_peel_off(at_wall)},
		# Oh.
		_peep(_w(SLOT + Vector3(0, 0.02, 2.0)), 4.2, func() -> void:
			_room(true)
			player.visible = false
			_look_in(), 28.0)]


func _peel_off(at: Vector3) -> void:
	if her == null:
		return
	her.global_position = at
	her.rotation = Vector3(0, _yaw_to(at, _w(DENT)), 0)
	her.express(&"wince", 0.0)
	her.squash(Vector3(0, 0, 1), 0.3, 0.4)
	_put(_root, &"derpy_dent", _w(DENT), 1.0, PI)
	SceneSound.play(_cues, &"wall_slide")
	SceneSound.play(_cues, &"letters_burst")
	FlyingLetters.burst(_cues, at + Vector3(0, 0.9, 0), _w(Vector3(0, 0.6, 1)) - _w(Vector3.ZERO), 24, ground_fn, 9)
	for i in 8:
		_puff(_w(DENT + Vector3(0.7 * cos(i * 0.8), 0.7 * sin(i * 0.8), 0.15)), 0.5)
	# You were let go a little before.
	# (Clear of where she comes down: her head was in your knees.)
	player.global_position = _w(Vector3(-2.9, 0.0, 0.9))
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, _yaw_to(player.global_position, _w(Vector3(0.6, 0, 0))), 0)
	_plant_you(true)
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(&"sit"):
		an.speed_scale = 1.0
		an.play(&"sit", 0.0)
	var back := _w(DENT * Vector3(1, 0, 1) + Vector3(0, 0, 1.7))
	var tw := _cues.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void:
		her.flight.land(0.25, false)
		SceneSound.play(_cues, &"spin_swish"))
	tw.tween_property(her, "global_position", back, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(her, "rotation:y", her.rotation.y + PI * 0.75, 0.35)
	tw.parallel().tween_property(_splat, "influence", 1.0, 0.3)
	tw.parallel().tween_property(her.body, "position:y", DerpyOpening.SPLAT_DROP, 0.35)
	tw.tween_callback(func() -> void:
		SceneSound.play(_cues, &"rump_thud")
		her.squash(Vector3(0, 1, 0), 0.3, 0.4)
		_unstick()
		her.express(&"dazed_goofy", 0.0)
		FlyingLetters.burst(_cues, her.face_point(), Vector3(0, 1, 0), 8, ground_fn, 12))
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void:
		SceneSound.play(_cues, &"head_shake")
		her.clip(&"shake", 0.1))


## Her eye, at the slot.
func _look_in() -> void:
	if her == null:
		return
	_unstick()
	_stand_her(_w(SLOT * Vector3(1, 0, 1) + Vector3(-1.7, 0, 1.6)), _w(SLOT * Vector3(1, 0, 1)))
	her.express(&"oh", 0.0)
	# Where she stands for her eye to be at it: worked out from where her eyes are now.
	var fp := her.face_point() - her.global_position
	# (Over a meter off: nearer than that and the lens sees her through a screen door, shaders/dither.gdshaderinc.)
	var want := _w(SLOT + Vector3(-0.14, -0.02, 1.36))
	var yaw := _yaw_to(want, _w(SLOT))
	var stand := want - Basis(Vector3.UP, yaw - her.rotation.y) * fp
	var tw := _cues.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(her, "global_position", stand, 0.5).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(her, "rotation:y", yaw, 0.5)
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void: her.acting.blink())
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		her.express(&"happy", 0.1)
		_line("slot", "Oh! This one has a slot!"))


# --- the slot -------------------------------------------------------------------------------

## The flap in, and back.
func _clack(secs := 0.3) -> void:
	_snd("flap", _w(SLOT), -2.0, 9.0)
	if _flap == null or not is_instance_valid(_flap):
		return
	var tw := _flap.create_tween()
	tw.tween_property(_flap, "rotation:x", 1.25, 0.09)
	tw.tween_interval(secs)
	tw.tween_property(_flap, "rotation:x", 0.0, 0.12)


## Lying flat in the mouth of it, `out` metres through, picture up (or down).
func _through(e: Node3D, out: float, down := false) -> void:
	e.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5 if down else -PI * 0.5), _w(SLOT + Vector3(0, -0.01, out)))


func _post() -> void:
	state = POSTING
	_new_cues()
	var i := posted()
	_story().call("set_var", "mail_posted", i + 1)
	var e := _held
	_held = null
	if e == null or not is_instance_valid(e):
		e = Paper.envelope(letters_to()[i], false)
		_cast.add_child(e)
	else:
		e.reparent(_cues)
	var a := e.global_transform
	var tw := e.create_tween()
	tw.tween_method(func(k: float) -> void:
		var b := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5), _w(SLOT + Vector3(0, -0.01, 0.4)))
		e.global_transform = a.interpolate_with(b, k)
		e.global_position.y += sin(PI * k) * 0.35, 0.0, 1.0, 0.4)
	tw.tween_callback(func() -> void:
		_snd("slide", _w(SLOT), 0.0, 8.0)
		_clack(0.2))
	tw.tween_method(func(k: float) -> void: _through(e, lerpf(0.4, -0.35, k)), 0.0, 1.0, 0.18)
	tw.tween_callback(e.queue_free)
	var at := 0.6 + ANSWERS[i]
	if _alone:
		_after(at - 0.4, func() -> void: _bonk(0.35 + 0.22 * (i + 1)))
	elif i < 2:
		_after(at - 0.55, func() -> void: _snd("machine", _w(SLOT + Vector3(0, 0, -1.0)), 2.0, 10.0))
	_after(at, func() -> void: _answer(i))
	_after(at + 0.75, func() -> void:
		if her == null:
			return
		if i == 0:
			her.express(&"gasp", 0.06)
			BarkScript.pop(her, "They wrote back!")
		elif i == 1:
			her.express(&"grin", 0.08)
			BarkScript.pop(her, "They write so fast!")
		else:
			her.express(&"oh", 0.1)
			her.acting.blink())
	_after(at + 1.5, func() -> void:
		if state == POSTING:
			_open_slot())


## Out it comes, and onto the pile.
func _answer(i: int) -> void:
	_snd("slide", _w(SLOT), 0.0, 9.0)
	_clack(0.25)
	var e := Paper.envelope(letters_to()[i], true)
	_root.add_child(e)
	_through(e, -0.3)
	var end := _pile(i) + Vector3(0, 0.05, 0)
	var turn := PI if _alone else 0.0
	var tw := e.create_tween()
	tw.tween_method(func(k: float) -> void: _through(e, lerpf(-0.3, 0.36, k)), 0.0, 1.0, 0.16)
	var from := _w(SLOT + Vector3(0, -0.01, 0.36))
	tw.tween_method(func(k: float) -> void:
		e.global_position = from.lerp(end, k) * Vector3(1, 0, 1) + Vector3(0, lerpf(from.y, end.y, k * k), 0)
		e.global_basis = Basis(Vector3.UP, PI + (0.5 * sin(i * 2.6) + turn) * k) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.5 * sin(PI * k)), 0.0, 1.0, 0.4)
	if her != null:
		her.acting.blink()


# --- the last letter ------------------------------------------------------------------------

func _last_letter() -> void:
	state = BUSY
	_set_flag("mail_done")
	_story().call("owe", "mail", PAY)
	_story().call("set_var", "mail_pin_day", _day)
	if not _alone:
		_story().call("set_var", "mail_pins", 0)
	_new_cues()
	_drop_held()
	var last: Array = letters_to()[3]
	var fx := {}
	var slot_side := _w(SLOT + Vector3(-1.75, 0.22, 1.35))
	var shots: Array = [
		# Hers is still in her mouth.
		{"from": slot_side, "to": _w(SLOT + Vector3(-1.6, 0.2, 1.25)), "look": _w(SLOT + Vector3(0.18, 0.0, 0.42)), "time": 5.4, "fov": 42.0, "dof": "look", "dof_amount": 0.05,
			"call": func() -> void:
				if _sack != null:
					_sack.visible = false
				if her != null:
					_stand_her(_w(SLOT * Vector3(1, 0, 1) + Vector3(0.35, 0, 1.75)), _w(SLOT * Vector3(1, 0, 1)))
					her.express(&"happy", 0.0)
					player.visible = false
				else:
					_stand_player(_w(SLOT * Vector3(1, 0, 1) + Vector3(0.3, 0, 1.9)), _w(SLOT * Vector3(1, 0, 1)))
				var e := Paper.envelope(last, false)
				_cues.add_child(e)
				fx["mine"] = e
				# In her mouth, and it stays there. (It hung in the air beside her chin.)
				if her != null:
					e.create_tween().tween_method(func(_k: float) -> void:
						if her != null and is_instance_valid(her):
							e.global_transform = _muzzle(), 0.0, 1.0, 5.3)
				else:
					e.global_position = _w(SLOT + Vector3(0.12, 0.0, 0.72))
					e.rotation = Vector3(-0.5, PI, 0)
				var warm := OmniLight3D.new()
				warm.light_color = Color(1.0, 0.86, 0.62)
				warm.light_energy = 0.9
				warm.omni_range = 3.2
				_cues.add_child(warm)
				warm.global_position = _w(SLOT + Vector3(-0.7, 0.9, 1.3))
				# And here is the answer.
				if _alone:
					_after(1.3, func() -> void: _bonk(1.0))
				_after(1.9, func() -> void:
					_snd("flap", _w(SLOT), -4.0, 9.0)
					_flap.create_tween().tween_property(_flap, "rotation:x", 1.25, 0.35)
					_snd("slide", _w(SLOT), -2.0, 9.0)
					var r := Paper.envelope(last, true)
					_root.add_child(r)
					_through(r, -0.3)
					var tw := r.create_tween()
					tw.tween_method(func(k: float) -> void: _through(r, lerpf(-0.3, 0.2, k)), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
					tw.tween_interval(0.9)
					var end := _pile(3) + Vector3(0, 0.05, 0)
					tw.tween_property(r, "global_position", end, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
				if her != null:
					_after(2.9, func() -> void: her.acting.blink())}]
	if not _alone:
		shots.append(_face_shot(-0.75, 2.2, 3.2, func() -> void:
			(fx["mine"] as Node3D).visible = false
			her.express(&"happy", 0.2)
			_after(0.6, func() -> void: _line("organized", "They are so organized!")), 0.1,
			func() -> void: _stand_her(_w(Vector3(-0.2, 0, 2.2)), _w(Vector3(-1.6, 0, 9.0)))))
	shots.append_array([
		# It takes the letter all the same.
		{"from": _w(SLOT + Vector3(-0.5, 0.25, 1.9)), "to": _w(SLOT + Vector3(-0.4, 0.2, 1.7)), "look": _w(SLOT + Vector3(0, 0.0, 0.1)), "time": 2.9, "fov": 36.0,
			"call": func() -> void:
				var e := fx["mine"] as Node3D
				e.visible = true
				player.visible = false
				if her != null:
					her.visible = false
				_through(e, 0.42)
				_flap.rotation.x = 1.25
				_after(1.0, func() -> void:
					_snd("take", _w(SLOT), 2.0, 9.0)
					var tw := e.create_tween()
					tw.tween_method(func(k: float) -> void: _through(e, lerpf(0.42, -0.4, k * k)), 0.0, 1.0, 0.16)
					tw.tween_callback(e.queue_free)
					_flap.create_tween().tween_property(_flap, "rotation:x", 0.0, 0.1).set_delay(0.16))},
		# That is all of them.
		{"from": _w(Vector3(-0.5, 1.45, 8.4)), "to": _w(Vector3(-0.45, 1.4, 7.9)), "look": _w(Vector3(-0.2, 0.95, 1.0)), "time": 3.9, "fov": 40.0,
			"call": func() -> void:
				_stand_player(_w(Vector3(-2.1, 0, 3.3)), _w(Vector3(-2.6, 0, 9.0)))
				player.visible = true
				if _sack != null:
					_sack.visible = true
				if her != null:
					her.visible = true
					_stand_her(_w(Vector3(1.75, 0, 3.1)), _w(Vector3(2.3, 0, 9.0)))
					her.express(&"happy", 0.0)
				# No, one more.
				_after(2.2, func() -> void:
					_clack(0.1)
					if her != null:
						her.create_tween().tween_property(her, "rotation:y", _near_yaw(her.rotation.y, _yaw_to(her.global_position, _w(SLOT))), 0.4).set_delay(0.35)
					var vis := player.get_node_or_null(^"Visuals") as Node3D
					if vis != null:
						vis.create_tween().tween_property(vis, "rotation:y", _near_yaw(vis.rotation.y, _yaw_to(player.global_position, _w(SLOT))), 0.4).set_delay(0.45))},
		{"from": _w(SLOT + Vector3(-0.55, 0.42, 1.5)), "to": _w(SLOT + Vector3(-0.45, 0.4, 1.3)), "look": _w(SLOT + Vector3(0, -0.04, 0.12)), "time": 5.0, "fov": 38.0, "ease": "linear",
			"call": func() -> void:
				player.visible = false
				var e := Paper.envelope(Paper.DERPY, true)
				_cues.add_child(e)
				fx["hers"] = e
				_through(e, -0.3, true)
				if _alone:
					_hall("inside", -8.0)
				_flap.create_tween().tween_property(_flap, "rotation:x", 1.25, 0.7)
				_after(0.7, func() -> void: _hall("slide", -8.0))
				var tw := e.create_tween()
				tw.tween_interval(0.7)
				tw.tween_method(func(k: float) -> void: _through(e, lerpf(-0.3, 0.02, k), true), 0.0, 1.0, 1.1)
				tw.tween_interval(0.8)
				tw.tween_method(func(k: float) -> void: _through(e, lerpf(0.02, 0.24, k), true), 0.0, 1.0, 1.0)
				tw.tween_property(e, "global_position", _w(SLOT * Vector3(1, 0, 1) + Vector3(0, 0.07, 1.6)), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(func() -> void: _flap.rotation.x = 0.0)},
		# Whose is it?
		{"from": _w(SLOT * Vector3(1, 0, 1) + Vector3(0.0, 1.5, 2.75)), "to": _w(SLOT * Vector3(1, 0, 1) + Vector3(0.0, 1.05, 2.3)), "look": _w(SLOT * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.58)), "time": 4.4, "fov": 36.0,
			"call": func() -> void:
				var e := fx["hers"] as Node3D
				var at := _w(SLOT * Vector3(1, 0, 1) + Vector3(0, 0.07, 1.6))
				e.global_position = at
				var tw := e.create_tween()
				tw.tween_interval(1.1)
				tw.tween_callback(func() -> void: _hall("slide", -6.0))
				tw.tween_method(func(k: float) -> void:
					e.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI * (1.0 - k)) * Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.3 * sin(PI * k), 0)), 0.0, 1.0, 0.45)}])
	if not _alone:
		shots.append(_face_shot(0.55, 2.4, 6.2, func() -> void:
			(fx["hers"] as Node3D).visible = false
			_wear()
			her.express(&"gasp", 0.0)
			_after(0.5, func() -> void: _line("me", "This one is for me!"))
			_after(2.6, func() -> void:
				her.express(&"shy", 0.3)
				_line("never", "I never get mail.")), 0.06,
			func() -> void: _stand_her(_w(SLOT * Vector3(1, 0, 1) + Vector3(0, 0, 4.2)), _w(SLOT * Vector3(1, 0, 1)))))
	shots.append(_ending())
	await _film(shots, _w(Vector3(0, 0, 2.0)), true)
	_flap.rotation.x = 0.0
	_send_home()
	_lay()
	_laid = _key()
	_stand_player(_w(YOUR_MARK), _w(SLOT))
	if pay.is_valid():
		pay.call(PAY)
	_story().call("owe", "mail", 0)
	_call_cast()


## From in there, the two of you on the grass in the sun. Then the flap.
func _ending() -> Dictionary:
	var secs := 5.0 if _alone else 8.6
	return _peep(_w(SLOT * Vector3(1, 0, 1) + Vector3(0.1, 1.08, 4.0)), secs, func() -> void:
		_room(true)
		player.visible = true
		if her != null:
			_stand_player(_w(SLOT * Vector3(1, 0, 1) + Vector3(-1.5, 0, 5.2)), _w(SLOT * Vector3(1, 0, 1) + Vector3(0.7, 0, 4.4)))
			_stand_her(_w(SLOT * Vector3(1, 0, 1) + Vector3(0.45, 0, 4.4)), _w(SLOT * Vector3(1, 0, 1)))
			her.express(&"happy", 0.0)
			_after(0.8, func() -> void: _line("says", "It says I'm very happy."))
			_after(4.3, func() -> void:
				her.express(&"grin", 0.15)
				_line("am", "And I am!"))
		else:
			_stand_player(_w(SLOT * Vector3(1, 0, 1) + Vector3(0.1, 0, 4.4)), _w(SLOT * Vector3(1, 0, 1)))
			_after(2.4, func() -> void:
				_hall("inside", -4.0)
				Cinematic.shared(get_tree()).kick(0.03))
		_after(secs - 1.7, func() -> void:
			_mask_shut(0.09)
			_hall("flap", 2.0)), 56.0)


## The nearest way round to `to`.
static func _near_yaw(from: float, to: float) -> float:
	return from + wrapf(to - from, -PI, PI)


# --- every day after ------------------------------------------------------------------------

## She posts one; it answers. If she is in there herself, it only answers.
func _every_day(delta: float) -> void:
	var near := _flat(player.global_position, _w(SLOT))
	_call -= delta
	if _call <= 0.0 and near < 30.0:
		_call = 11.0
		var c: Array = letters_to()[_mail_n % 4]
		_mail_n += 1
		if _alone:
			_bonk(1.0)
			_after(0.5, func() -> void: _come_and_go(c))
			return
		her.face(_w(SLOT))
		var e := Paper.envelope(c, false)
		_cues.add_child(e)
		var a := _muzzle()
		e.global_transform = a
		var tw := e.create_tween()
		tw.tween_interval(1.0)
		tw.tween_method(func(k: float) -> void:
			e.global_transform = a.interpolate_with(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5), _w(SLOT + Vector3(0, -0.01, 0.4))), k)
			e.global_position.y += sin(PI * k) * 0.3, 0.0, 1.0, 0.45)
		tw.tween_callback(func() -> void: _clack(0.2))
		tw.tween_method(func(k: float) -> void: _through(e, lerpf(0.4, -0.35, k)), 0.0, 1.0, 0.18)
		tw.tween_callback(e.queue_free)
		_after(1.75, func() -> void: _come_and_go(c))
	if not _greeted and not _alone and near < 7.0 and _call < 6.5 and _call > 3.0:
		_greeted = true
		her.face(player.global_position)
		her.express(&"grin")
		BarkScript.pop(her, "I get mail every day now." if _day % 2 == 0 else "It says the same thing!", 3.2)


func _come_and_go(c: Array) -> void:
	_snd("slide", _w(SLOT), 0.0, 9.0)
	_clack(0.25)
	var e := Paper.envelope(c, true)
	_cues.add_child(e)
	_through(e, -0.3)
	var end := _w(SLOT * Vector3(1, 0, 1) + Vector3(randf_range(-0.5, 0.5), 0.12, randf_range(0.6, 1.0)))
	var tw := e.create_tween()
	tw.tween_method(func(k: float) -> void: _through(e, lerpf(-0.3, 0.36, k)), 0.0, 1.0, 0.16)
	tw.tween_property(e, "global_position", end, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(6.0)
	tw.tween_property(e, "scale", Vector3.ONE * 0.02, 0.3)
	tw.tween_callback(e.queue_free)


# --- sounds, sparkle ------------------------------------------------------------------------

static func _stream(id: String) -> AudioStream:
	for dir: String in ["mail", "recital"]:
		var path := "res://assets/audio/scenes/%s/%s.wav" % [dir, id]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _snd(id: String, at: Vector3, db := 0.0, reach := 8.0) -> void:
	var s := _stream(id)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 90.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


## The same wherever the camera is.
func _hall(id: String, db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _stream(id)
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.play()
	return p


## What it sounds like in there.
func _room(on: bool) -> void:
	var was := _cues.get_node_or_null(^"Room") as AudioStreamPlayer
	if was != null:
		was.name = "RoomOld"
		was.queue_free()
	if on:
		var p := _hall("room", -4.0)
		p.name = "Room"
		p.finished.connect(p.play)


func _star(at: Vector3, size: float, c: Color, kind: StringName, secs: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cues.add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_interval(secs * 0.6)
	tw.tween_property(s, "scale", Vector3.ONE * 0.05, secs * 0.4)
	tw.tween_callback(s.queue_free)
	return s


func _twinkle(at: Vector3, n: int, reach: float, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, 0.4, c.lightened(0.35 if i % 2 else 0.0), &"star", 0.6)
		s.create_tween().tween_property(s, "global_position", at + Vector3(cos(a), sin(a) * 0.8 + 0.25, sin(a * 2.0) * 0.4) * reach, 0.5) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


## Plaster dust.
func _puff(at: Vector3, size: float) -> void:
	var s := _star(at, size, Color(0.93, 0.92, 0.95, 0.85), &"puff", 0.8)
	s.create_tween().tween_property(s, "global_position", at + _w(Vector3(0, 0.15, 0.45)) - _w(Vector3.ZERO), 0.8).set_ease(Tween.EASE_OUT)
