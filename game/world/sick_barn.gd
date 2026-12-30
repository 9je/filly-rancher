extends Node3D
## THE SICK BARN (docs/FIVE_HOURS.md 3): what Fluttershy does once she lives with you.
##
## You found her in the deep Everfree and won her over, and she is in your pen. The next morning there is
## a sign by the barn. She has moved in every small thing that is not feeling well. One a morning:
##   the hopper    she holds one end of the bandage, you walk round; when the ears go back, stand still,
##                 or she kicks and it slips
##   the faller    a bird that will not fly: up on your head, jump, let go at the top. Three times.
##   the cougher   a hen with something in her: she swells, the beak opens, in goes the spoon. Up come a
##                 feather, a carrot, and a house tag.
##   the gray one  "It isn't hurt." Nothing on the cart is for it. Sit with it.
## After the fourth, two of them stay, ponies out there are a little less afraid of you (pony.gd
## kindness), and every dawn she is in there. The gray one gets its color back a day at a time.
## If you send her: Angel, by an empty cart.
##
## In the story: var sick_n (seen to), sick_day (the last of them), sick_gray_day (it was "gray_day", which is gray_pony.gd's: seeing to it sent her away for the day); flags sick_open, sick_done.

const Turns := preload("res://world/kept_turns.gd")
const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const WoodScript := preload("res://world/everfree_story.gd")
const BarkScript := preload("res://ui/bark.gd")
const PonyScript := preload("res://actors/pony/pony.gd")

const HER := &"fluttershy"
const COUNT := 4
## In the barn's own frame: its floor is .91, the door is at z 5 between x 1 and 3. The hall is x -1.2 to
## 3.2; a low wall with the stalls behind it stands at 3.6, and something heavy at (2.6, -1).
const FLOOR := 0.91
const MIDDLE := Vector3(0.9, FLOOR, 0.4)
const BEDS: Array[Vector3] = [Vector3(2.95, FLOOR, 2.2), Vector3(2.95, FLOOR, 3.4), Vector3(-1.05, FLOOR, 2.3)]
const CART := Vector3(1.0, FLOOR, -4.0)
## The hopper is out of the door as soon as you have said hello: there is room to walk round her there.
const LAWN := Vector3(1.8, 0.0, 11.0)
const HER_LAWN := Vector3(4.4, 0.0, 9.6)
const HER_AT := Vector3(1.6, FLOOR, -1.9)
const SIGN_AT := Vector3(4.2, 0.0, 7.2)
const BLANKETS: Array[Color] = [Color("8fd3c4"), Color("f3a9c4"), Color("f5d57a")]
const FUR := Color(0.62, 0.42, 0.26)
const ASH := Color(0.55, 0.55, 0.57)
const KIND := 0.85

# The bandage.
const TURNS := 3.0
const SLIP := 1.7
const EVERY := 2.7
const EARS := 0.6
const WALK_R := 3.0
# The jump: let go while you are hardly moving up or down.
const TOP := 2.2
const FLIGHTS := 3
# The cough.
const COUGHS := 3
const OPEN := 0.42
# The gray one.
const SIT := 9.0

enum { OFF, WAITS, WRAP, FLY, COUGH, STAY, BUSY }

const ASKS: Array[String] = ["hold the bandage", "up you get", "hold the spoon", "sit with it"]
const SAYS: Array[Array] = [
	["hop", "She won't hold still.", "worried"], ["fall", "He's scared of the falling part.", "worried"],
	["cough", "She ate something.", "worried"], ["gray", "It isn't hurt.", "sad"]]
const DONE_SAYS: Array[Array] = [
	["wrapped", "That's... a lot of bandage.", "happy"], ["flew", "You fell so nicely!", "happy"],
	["tag", "That's somepony's door.", "worried"], ["start", "Oh. It's a start.", "happy"]]

var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var her: StageActor
var pet: Node3D
var n := 0
## How far along (turns, flights, coughs, seconds); the probe reads them.
var did := 0.0
var slips := 0
var ears_back := false
var beak_open := false
var _set: Node3D
var _kin: Array[Node3D] = []
var _body: Node3D
var _lead: Marker3D
var _t := 0.0
var _ang := 0.0
var _rings: Array[Node3D] = []
var _strip: MeshInstance3D
var _still_at := Vector3.ZERO
var _aloft := false
var _phase := 0
var _day := 0
var _swell := 1.4
var _fed := false
## She stays in there till then, whatever the hour.
var _stays := 0.0
var _clock := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "SickBarn"
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


func _story() -> Object:
	return ranch.call("get_story")


func _var(k: String, d: Variant) -> Variant:
	return _story().call("get_var", k, d)


func _has(f: String) -> bool:
	return bool(_story().call("has_flag", f))


func _b(p: Vector3) -> Vector3:
	return (ranch.get_node(^"Buildings/Barn") as Node3D).global_transform * p


func _in(p: Vector3) -> Vector3:
	return (ranch.get_node(^"Buildings/Barn") as Node3D).global_transform.affine_inverse() * p


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


## Her, in one of your pens; null if she is not.
func _penned() -> Node3D:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for i: PonyInstance in pen.ponies():
			if StringName(i.data_id) == HER:
				return pen.body_for(i.uid)
	return null


## A patient this morning?
static func due(done_n: int, last_day: int, day: int, phase: int) -> bool:
	return done_n < COUNT and phase < 2 and day > last_day


## How much of its color the gray one has, `days` after you sat with it.
static func healed(days: int) -> float:
	return clampf(0.12 + 0.16 * days, 0.12, 1.0)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or not _has("wood_found"):
		return
	n = int(_var("sick_n", 0))
	PonyScript.kindness = KIND if _has("sick_done") else 1.0
	var body := _penned()
	if body == null and not _has("sick_open"):
		return
	if body != null and not _has("sick_open"):
		# She has to have slept here once.
		if int(_var("sick_day", -1)) < 0:
			_story().call("set_var", "sick_day", day)
		elif due(0, int(_var("sick_day", 0)), day, phase) and Turns.may(_story(), "sick", day):
			_story().call("set_flag", "sick_open")
	if not _has("sick_open") or state > WAITS:
		return
	var far := player.global_position.distance_to(_b(MIDDLE))
	if far < 60.0 and _set == null:
		_lay()
	elif far > 75.0 and _set != null:
		_clear()
	if _set == null:
		return
	var here := body != null and (due(n, int(_var("sick_day", 0)), day, phase) or n >= COUNT and phase == 0)
	if here and her != null and pet == null and n < COUNT:
		# Still there from yesterday.
		_she_goes()
	if here and her == null:
		if not StageActor.may_stand(HER):
			return
		_beds_full()
		_she_comes(body)
	elif not here and her != null and _clock > _stays:
		_she_goes()


# --- the place --------------------------------------------------------------------------------------------

func _put(id: StringName, at: Vector3, yaw := 0.0, tint := Color.WHITE) -> Node3D:
	var m := GameProps.make(id)
	if tint != Color.WHITE:
		GameProps.tint(m, tint, 0.0)
	_set.add_child(m)
	m.global_transform = Transform3D(Basis(Vector3.UP, (ranch.get_node(^"Buildings/Barn") as Node3D).global_rotation.y + yaw), _b(at))
	return m


func _lay() -> void:
	_set = Node3D.new()
	add_child(_set)
	for i in BEDS.size():
		_put(&"sick_bed", BEDS[i], -PI * 0.5 if BEDS[i].x < MIDDLE.x else PI * 0.5, BLANKETS[i])
	_put(&"nurse_cart", CART, 0.35)
	var post := _put(&"sick_sign", SIGN_AT, -0.2)
	post.global_position = ranch.call("_ground_point", post.global_position)
	if _penned() == null:
		# She is not coming in today.
		var angel := Critters.bunny()
		_set.add_child(angel)
		angel.scale = Vector3.ONE * 1.35
		angel.global_position = _b(CART + Vector3(1.3, 0, 0.5))
		_look(angel, _b(Vector3(1.8, FLOOR, 8.0)))
		_kin.append(angel)
		return
	_beds_full()


## Those who have been seen to, in their beds: the first two stay till it is over, the gray one for good.
func _beds_full() -> void:
	for k in _kin:
		k.queue_free()
	_kin = []
	if n >= 1:
		_to_bed(_animal(0), 0)
	if n >= 3:
		_to_bed(_animal(2), 1)
	if n >= 4:
		_to_bed(_animal(3), 2)


func _to_bed(a: Node3D, i: int) -> void:
	_set.add_child(a)
	a.global_position = _b(BEDS[i] + Vector3(0, 0.32, 0))
	_look(a, _b(MIDDLE))
	_kin.append(a)


func _animal(i: int) -> Node3D:
	var a: Node3D
	match i:
		0:
			a = WoodScript._bunny(Color(0.95, 0.86, 0.7))
			a.scale = Vector3.ONE * 1.3
		1:
			a = Critters.bird(Color(0.35, 0.62, 1.0))
			a.scale = Vector3.ONE * 2.0
		2:
			a = Critters.chicken()
		_:
			var k := healed(_day - int(_var("sick_gray_day", _var("sick_day", _day)))) if n >= COUNT else 0.0
			a = WoodScript._bunny(ASH.lerp(FUR, k if k > 0.2 else 0.0))
			a.scale = Vector3.ONE * 1.2
			if n >= COUNT:
				_ear(a, FUR)
	GameProps.no_cues(a)
	return a


## One ear of it in color.
static func _ear(a: Node3D, c: Color) -> void:
	var donor := WoodScript._bunny(c)
	var from := donor.get_node(^"EarL")
	var to := a.get_node(^"EarL")
	var src: Array[Node] = from.find_children("*", "MeshInstance3D", true, false)
	var dst: Array[Node] = to.find_children("*", "MeshInstance3D", true, false)
	if from is MeshInstance3D:
		src.append(from)
		dst.append(to)
	for i in src.size():
		var m := src[i] as MeshInstance3D
		for s in m.mesh.get_surface_count():
			(dst[i] as MeshInstance3D).set_surface_override_material(s, m.get_surface_override_material(s))
	donor.free()


static func _look(a: Node3D, to: Vector3) -> void:
	var v := to - a.global_position
	a.rotation.y = atan2(-v.x, -v.z)


func _clear() -> void:
	if her != null:
		_she_goes()
	_set.queue_free()
	_set = null
	_kin = []
	pet = null


func _she_comes(body: Node3D) -> void:
	_body = body
	StageActor.put_away(body)
	her = StageActor.spawn(_set, HER, _b(HER_AT))
	her.face(_b(Vector3(1.8, FLOOR, 5.0)))
	her.clip(&"idle")
	her.express(&"happy", 0.0)
	if n < COUNT:
		if pet != null:
			pet.queue_free()
		pet = _animal(n)
		_set.add_child(pet)
		pet.global_position = _spot() if _has("sick_met") else _b(MIDDLE)
		if n == 0 and _has("sick_met"):
			her.global_position = _lawn(HER_LAWN)
		_look(pet, _b(Vector3(1.8, FLOOR, 8.0)))
		state = WAITS
		_t = 0.0


func _she_goes() -> void:
	her.queue_free()
	her = null
	if pet != null:
		pet.queue_free()
		pet = null
	if _body != null and is_instance_valid(_body):
		StageActor.bring_back(_body)
	_body = null
	if state == WAITS:
		state = OFF


func lead() -> Node3D:
	if _story() == null or not _has("sick_open") or not due(n, int(_var("sick_day", 0)), _day, _phase) or _penned() == null:
		return null
	if state > WAITS:
		return null
	_lead.global_position = _b(Vector3(1.8, FLOOR, 5.4))
	return _lead


func offer(_p: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	match state:
		WAITS:
			return ASKS[n] if _has("sick_met") and _flat(pet.global_position) < 2.4 else ""
		FLY:
			return "let go!" if not player.is_on_floor() and not _aloft else ""
		COUGH:
			return "in it goes" if _flat(pet.global_position) < 2.6 and not _fed else ""
	return ""


func use() -> bool:
	match offer(player.global_position):
		"":
			return false
		"let go!":
			_let_go()
		"in it goes":
			_spoon()
		_:
			_begin()
	return true


func _say(row: Array) -> void:
	her.express(StringName(row[2]), 0.2)
	her.speak("%s/sick_%s" % [HER, row[0]], row[1], Cinematic.shared(get_tree()))
	BarkScript.pop(her, row[1], 3.2, HER)


func _process(delta: float) -> void:
	_clock += delta
	if state == OFF or her == null:
		return
	_t += delta
	if state in [WRAP, FLY, COUGH, STAY] and _flat(_spot()) > 9.0:
		_left_it()
		return
	match state:
		WAITS:
			if not _has("sick_met") and _in(player.global_position).z < 6.4 and absf(_in(player.global_position).x - 1.8) < 3.0 and bool(ranch.call("scene_free")):
				_meet()
		WRAP:
			_wrap(delta)
		FLY:
			if not _aloft:
				pet.global_position = player.global_position + Vector3(0, 1.68, 0)
				pet.rotation.y = (player.get("visuals") as Node3D).global_rotation.y
		COUGH:
			_cough(delta)
		STAY:
			_stay(delta)


func _lawn(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", _b(p))


## Where this morning's patient is.
func _spot() -> Vector3:
	return _lawn(LAWN) if n == 0 else _b(MIDDLE)


## The first time you walk in.
func _meet() -> void:
	state = BUSY
	_story().call("set_flag", "sick_met")
	var cin := Cinematic.shared(get_tree())
	var p := player.global_position
	await cin.play([
		{"from": _b(Vector3(1.0, 2.4, 4.5)), "to": _b(Vector3(0.7, 2.2, 3.6)), "look": _b(Vector3(1.4, 1.3, -1.2)), "time": 4.4, "fov": 54.0,
			"call": func() -> void: _later(1.6, func() -> void: her.speak("%s/sick_mind" % HER, "I hope you don't mind.", cin))},
		{"time": 3.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f := her.face_point()
				return {"from": f + (_b(Vector3(1.8, FLOOR, 5.0)) - her.global_position).normalized() * 2.3, "look": f},
			"call": func() -> void:
				her.express(&"shy", 0.3)
				_later(0.5, func() -> void: her.speak("%s/sick_followed" % HER, "They followed me home.", cin))},
	], {"freeze": [player], "host": ranch})
	player.global_position = p
	her.express(&"happy", 0.2)
	if n == 0:
		# Out she goes, past your legs, and Fluttershy after her.
		var way: Array[Vector3] = [_b(Vector3(0.9, FLOOR, 3.2)), _b(Vector3(1.4, FLOOR, 5.4)), _b(Vector3(1.6, 0.62, 8.0)), _spot()]
		_look(pet, _spot())
		var tw := pet.create_tween()
		var from := pet.global_position
		for to in way:
			tw.tween_property(pet, "global_position", from.lerp(to, 0.5) + Vector3(0, 0.8, 0), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(pet, "global_position", to, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			from = to
		SceneSound.play(ranch, &"pinkie_boing", -10.0, 1.3)
		her.clip(&"trot")
		her.face(_lawn(HER_LAWN))
		her.glide([_b(Vector3(2.2, FLOOR, 4.6)), _b(Vector3(2.4, 0.62, 7.6)), _lawn(HER_LAWN)], 3.2).tween_callback(func() -> void:
			her.clip(&"idle")
			her.face(_spot()))
		await tw.finished
		_look(pet, player.global_position)
	state = WAITS


func _later(secs: float, f: Callable) -> void:
	Cinematic.cue(self).tween_callback(f).set_delay(secs)


## You walked out on it: it is as it was.
func _left_it() -> void:
	if _strip != null and is_instance_valid(_strip):
		_strip.queue_free()
	_rings = []
	_aloft = false
	ears_back = false
	pet.queue_free()
	pet = _animal(n)
	_set.add_child(pet)
	pet.global_position = _spot()
	state = WAITS


func _begin() -> void:
	_say(SAYS[n])
	did = 0.0
	slips = 0
	_t = 0.0
	match n:
		0:
			state = WRAP
			_ang = _angle()
			_strip = MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.012, 0.11, 1.0)
			_strip.mesh = box
			_strip.material_override = _cloth()
			_set.add_child(_strip)
		1:
			state = FLY
			_aloft = false
			SceneSound.play(ranch, &"chirps", -8.0)
		2:
			state = COUGH
			_fed = false
			_swell = 1.4
		3:
			state = STAY
			_still_at = player.global_position
			her.face(pet.global_position)


static var _cloth_mat: Material
static func _cloth() -> Material:
	if _cloth_mat == null:
		var m := StandardMaterial3D.new()
		m.resource_name = "bandage"
		m.albedo_color = Color(0.97, 0.94, 0.88)
		_cloth_mat = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	return _cloth_mat


# --- one: the bandage ----------------------------------------------------------------------------------------

func _angle() -> float:
	var v := player.global_position - pet.global_position
	return atan2(v.x, v.z)


func _wrap(delta: float) -> void:
	var a := _angle()
	var d := angle_difference(_ang, a)
	_ang = a
	var into := fposmod(_t, EVERY)
	var back := into > EVERY - EARS
	if back != ears_back:
		ears_back = back
		if back:
			SceneSound.play(ranch, &"pinkie_squeak", -14.0, 1.4)
	for e: String in ["EarL", "EarR"]:
		var ear := pet.get_node(e) as Node3D
		ear.rotation.x = lerpf(ear.rotation.x, -1.2 if back else 0.0, 1.0 - exp(-14.0 * delta))
	if _flat(pet.global_position) < WALK_R:
		did += d
	var fast := Vector2(player.velocity.x, player.velocity.z).length()
	if back and into > EVERY - EARS * 0.45 and fast > 0.6 and _slip_t <= 0.0:
		_slip()
	_slip_t -= delta
	var want := int(absf(did) / PI)
	while _rings.size() < want:
		_ring(_rings.size())
	while _rings.size() > want:
		(_rings.pop_back() as Node3D).queue_free()
	# The end you are holding.
	var from := pet.global_position + Vector3(0, 0.22 + 0.05 * _rings.size(), 0)
	var to := player.global_position + Vector3(0, 1.1, 0)
	if from.distance_to(to) > 0.2:
		_strip.global_transform = Transform3D(Basis.looking_at(to - from), (from + to) * 0.5).scaled_local(Vector3(1, 1, from.distance_to(to)))
	if absf(did) >= TURNS * TAU:
		_wrapped()


var _slip_t := 0.0
func _slip() -> void:
	_slip_t = 1.2
	slips += 1
	did = move_toward(did, 0.0, SLIP)
	SceneSound.play(ranch, &"pinkie_boing", -8.0, 1.3)
	_hop(0.7)


func _hop(high: float) -> void:
	var at := _spot()
	var tw := pet.create_tween()
	tw.tween_property(pet, "global_position", at + Vector3(0, high, 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pet, "global_position", at, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _ring(i: int) -> void:
	var r := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.13
	t.outer_radius = 0.27 - 0.012 * i
	t.rings = 20
	t.ring_segments = 8
	r.mesh = t
	r.material_override = _cloth()
	pet.add_child(r)
	_rings.append(r)
	r.position = Vector3(0, 0.06 + 0.055 * i, 0)
	r.rotation = Vector3(0.14 * sin(i * 2.1), 0, 0.14 * cos(i * 1.7))
	r.scale = Vector3.ONE * 0.6
	r.create_tween().tween_property(r, "scale", Vector3(1, 1.2, 1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SceneSound.play(ranch, &"spin_swish", -16.0, 1.2 + 0.06 * i)


func _wrapped() -> void:
	state = BUSY
	ears_back = false
	_strip.queue_free()
	# Nothing of her but ears. She tips over, slowly, and rolls to bed.
	var tw := pet.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(pet, "rotation:z", PI * 0.5, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: SceneSound.play(ranch, &"rump_thud", -14.0, 1.6))
	_later(1.6, func() -> void:
		_say(DONE_SAYS[0])
		var roll := pet.create_tween().set_parallel()
		roll.tween_property(pet, "global_position", _b(Vector3(1.8, 0.8, 6.2)), 2.2)
		roll.tween_property(pet, "rotation:x", -TAU * 3.0, 2.2))
	_later(4.2, _seen_to)


# --- two: the falling part --------------------------------------------------------------------------------------

func _let_go() -> void:
	_aloft = true
	var good := absf(player.velocity.y) < TOP
	var from := pet.global_position
	SceneSound.play(ranch, &"chirps", -8.0, 1.2)
	if not good:
		slips += 1
		var down := Vector3(from.x, _b(MIDDLE).y, from.z)
		var tw := pet.create_tween()
		tw.tween_property(pet, "global_position", down, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			SceneSound.play(ranch, &"bonk", -14.0, 1.7)
			BarkScript.pop(her, "Higher up. At the very top.", 2.4, HER))
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void: _aloft = false)
		return
	did += 1.0
	var last := did >= FLIGHTS
	Critters.flap(pet, 0.9, 14.0, 5.0 if last else 1.0 + did)
	var tw := pet.create_tween()
	if last:
		state = BUSY
		for i in 13:
			var a := TAU * 1.5 * i / 12.0
			tw.tween_property(pet, "global_position", _b(MIDDLE + Vector3(sin(a) * 2.2, 1.4 + 0.1 * i, cos(a) * 2.6)), 0.26)
		tw.tween_callback(func() -> void: her.express(&"happy", 0.1))
		tw.tween_property(pet, "global_position", her.face_point() + Vector3(0, 0.42, 0), 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void: _say(DONE_SAYS[1]))
		tw.tween_interval(3.0)
		tw.tween_callback(_seen_to)
		return
	# A little farther than the last time, and down in the straw.
	var bed := _b(BEDS[int(did)] + Vector3(-0.2, 0.36, 0))
	tw.tween_property(pet, "global_position", from.lerp(bed, 0.5) + Vector3(0, 0.3, 0), 0.5 * did)
	tw.tween_property(pet, "global_position", bed, 0.45 * did).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.8)
	tw.tween_property(pet, "global_position", player.global_position + Vector3(0, 1.9, 0), 0.4)
	tw.tween_callback(func() -> void: _aloft = false)


# --- three: the cough --------------------------------------------------------------------------------------------

func _cough(delta: float) -> void:
	var was := beak_open
	beak_open = _t > _swell and _t < _swell + OPEN and not _fed
	var k := clampf(_t / _swell, 0.0, 1.0)
	var fat := 1.0 + 0.45 * k * k if _t < _swell + OPEN else 1.0
	pet.scale = Vector3(fat, lerpf(1.0, 0.94, k), fat)
	var head := pet.get_node(^"Head") as Node3D
	head.rotation.x = lerpf(head.rotation.x, 0.7 if beak_open else -0.25 * k, 1.0 - exp(-20.0 * delta))
	if beak_open and not was:
		SceneSound.play(ranch, &"cluck", -6.0, 0.7)
	if _t > _swell + OPEN + (1.1 if _fed else 0.5):
		_t = 0.0
		_fed = false
		_swell = [1.4, 0.8, 1.9, 1.1][(int(did) * 2 + slips) % 4]
		if did >= COUGHS:
			_coughed()


func _spoon() -> void:
	_fed = true
	if not beak_open:
		# On the outside of her.
		slips += 1
		SceneSound.play(ranch, &"bonk", -12.0, 1.6)
		_t = _swell + OPEN
		return
	beak_open = false
	_t = _swell + OPEN
	did += 1.0
	SceneSound.play(ranch, &"party_pop", -8.0, 0.8)
	var out := GameProps.make([&"lone_feather", &"carrot", &"sun_tag"][int(did) - 1])
	_set.add_child(out)
	out.global_position = pet.global_position + Vector3(0, 0.6, 0)
	var way := (player.global_position - pet.global_position) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP)
	var land := pet.global_position + side * (0.7 * (did - 2.0)) + way.normalized() * 1.0 + Vector3(0, 0.06, 0)
	var tw := out.create_tween()
	tw.tween_property(out, "global_position", pet.global_position.lerp(land, 0.5) + Vector3(0, 1.5, 0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(out, "global_position", land, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	out.create_tween().tween_property(out, "rotation:y", 7.0, 0.5)


## It has a number on it, and a family. She turns it over and says nothing for a while.
func _coughed() -> void:
	state = BUSY
	pet.scale = Vector3.ONE
	var tag: Node3D = _set.get_child(_set.get_child_count() - 1)
	var at := tag.global_position
	var cin := Cinematic.shared(get_tree())
	her.global_position = at + (her.global_position - at).normalized() * 1.0 * Vector3(1, 0, 1)
	her.global_position.y = _b(MIDDLE).y
	her.face(at)
	await cin.play([
		{"from": at + Vector3(0.5, 0.9, 0.8), "to": at + Vector3(0.35, 0.6, 0.55), "look": at, "time": 3.0, "fov": 30.0,
			"call": func() -> void:
				var score := get_tree().root.get_node_or_null(^"Music")
				if score != null and score.has_method("scene_dip"):
					score.call("scene_dip", true)},
		{"time": 4.0, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f := her.face_point()
				return {"from": f - her.global_basis.z * 2.1 + Vector3(0.3, 0.05, 0), "look": f},
			"call": func() -> void:
				her.express(&"worried", 0.3)
				_later(1.0, func() -> void: her.speak("%s/sick_tag" % HER, DONE_SAYS[2][1], cin))},
	], {"freeze": [player], "host": ranch})
	var score := get_tree().root.get_node_or_null(^"Music")
	if score != null and score.has_method("scene_dip"):
		score.call("scene_dip", false)
	_seen_to()


# --- four: the gray one --------------------------------------------------------------------------------------------

func _stay(delta: float) -> void:
	if _flat(_still_at) > 0.35:
		# You got up. It looks at you, and it starts again.
		_still_at = player.global_position
		if did > 1.0:
			slips += 1
			_look(pet, player.global_position)
		did = 0.0
		return
	if _flat(pet.global_position) > 2.6:
		return
	did += delta
	if did > 3.0 and did - delta <= 3.0:
		BarkScript.pop(her, "Angel found it by the hill.", 3.4, HER)
	elif did > 6.0 and did - delta <= 6.0:
		her.glide([_b(MIDDLE + Vector3(0.7, 0, -1.0))], 1.0).tween_callback(func() -> void:
			her.clip(&"sit")
			her.face(pet.global_position))
	if did >= SIT:
		_a_start()


func _a_start() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	var at := pet.global_position
	var toward := (_b(Vector3(1.8, FLOOR, 5.0)) - at).normalized()
	await cin.play([
		# The three of you, and nothing happens, for as long as it takes.
		{"from": _b(Vector3(1.6, 2.1, 4.5)), "to": _b(Vector3(1.5, 1.8, 3.8)), "look": at + Vector3(0, 0.5, 0), "time": 5.0, "fov": 42.0},
		{"from": at + toward * 1.7 + Vector3(0.3, 0.7, 0), "to": at + toward * 1.4 + Vector3(0.25, 0.66, 0), "look": at + Vector3(0, 0.5, 0), "time": 4.6, "fov": 30.0,
			"call": func() -> void:
				_look(pet, at + toward)
				_later(2.0, func() -> void:
					_ear(pet, FUR)
					SceneSound.play(ranch, &"okay_sparkle", -12.0, 0.7))},
		{"time": 3.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f := her.face_point()
				return {"from": f - her.global_basis.z * 2.2 + Vector3(0, 0.05, 0), "look": f},
			"call": func() -> void:
				her.express(&"happy", 0.4)
				_later(0.6, func() -> void: her.speak("%s/sick_start" % HER, DONE_SAYS[3][1], cin))},
	], {"freeze": [player], "host": ranch})
	_seen_to()


# --- after ------------------------------------------------------------------------------------------------------

func _seen_to() -> void:
	n += 1
	_story().call("set_var", "sick_n", n)
	_story().call("set_var", "sick_day", _day)
	if n >= COUNT:
		_story().call("set_flag", "sick_done")
		_story().call("set_var", "sick_gray_day", _day)
		PonyScript.kindness = KIND
		ranch.call("_toast", "Kind hooves: wild ponies are less afraid of you.")
	if pet != null:
		pet.queue_free()
		pet = null
	_rings = []
	state = OFF
	_beds_full()
	# She stays a while; then she is back in her pen (tick()).
	_stays = _clock + 12.0
