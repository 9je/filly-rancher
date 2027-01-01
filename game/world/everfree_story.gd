extends Node3D
## WHERE FLUTTERSHY WENT (docs/AREA_EVERFREE.md). The morning after her house fell down she is gone.
## The roots in the south bank have opened, and Angel sits in front of them with a bell.
##
## He has her list with him: every animal in the valley, drawn very small, each with a tick. Three have
## none, and you go in after those. Two are on the caps in the bog; the third is at her camp, asleep
## between the paws of a wolf. Then the bridge (everfree_turn.gd), where it turns out who the wolves are
## for. In the hall of the old castle the dark has eyes in it, a great many: it is every animal in the
## valley, and she is hiding them. She has counted the tags. Then she counts you.
##
## State is in the story: flags wood_met (he has shown you the list), wood_found. Which of the
## three are with you is not kept: come out without her and it all begins again at the roots.

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const Bunnies := preload("res://encounters/visits/fluttershy_bunnies.gd")
const WolfScript := preload("res://world/timber_wolf.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const PonyNavScript := preload("res://world/pony_nav.gd")
const ListScript := preload("res://world/everfree_list.gd")
const AfterScript := preload("res://world/everfree_after.gd")
const HallScript := preload("res://world/everfree_hall.gd")
const TurnScript := preload("res://world/everfree_turn.gd")
const ZapScript := preload("res://world/everfree_zap.gd")
const HydraScript := preload("res://world/everfree_hydra.gd")
const FacesScript := preload("res://world/everfree_faces.gd")
const MeetsScript := preload("res://world/everfree_meets.gd")
const StandScript := preload("res://world/everfree_stand.gd")
const JokeScript := preload("res://world/everfree_joke.gd")
const OrganScript := preload("res://world/everfree_organ.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const HER := &"fluttershy"
const FOUND := "wood_found"
const MET := "wood_met"
## The heaps: just off the way, so that going round one is going past it. None within hearing of the
## caps in the bog: getting the kits is its own small trouble (owner 2026-12-24: "were hard").
const WOLVES: Array[Vector2] = [Vector2(4.4, 17), Vector2(-8.6, 29), Vector2(-1.4, 39), Vector2(-7.6, 49), Vector2(4.6, 57.5),
	Vector2(14.0, 62.0), Vector2(13.6, 91.4), Vector2(8.6, 93.4)]
## Her camp, off the way after the bog. The last two of them sleep there in one piece: one has a bandage on,
## and the other has somebunny between its paws. They hear as well as the rest.
const CAMP := Vector2(11.4, 89.6)
const DOZERS := {6: -2.4, 7: PI + 0.5}
## The three on the castle's side of the bridge, that do not wait to be woken.
const PACK: Array[Vector2] = [Vector2(-4.4, 137.4), Vector2(0.6, 137.8), Vector2(-2.0, 140.2)]
## Leaves and water, to a wolf (timber_wolf.gd underhoof): a few soft steps in them stir it, no more.
const LOUD := 0.75
## Dry leaves over the middle of the wood: there is a way through them, not a straight one.
const LEAVES: Array[Vector2] = [Vector2(-3.4, 33.6), Vector2(-5.0, 33.9), Vector2(-6.6, 33.5), Vector2(-8.2, 36.8), Vector2(-6.6, 37.2),
	Vector2(-5.0, 37.0), Vector2(-3.6, 40.8), Vector2(-2.2, 40.4), Vector2(-5.2, 41.0), Vector2(-7.8, 44.2), Vector2(-6.2, 44.6), Vector2(-4.6, 44.4),
	Vector2(-2.6, 48.0), Vector2(-1.0, 49.0), Vector2(-4.2, 48.2), Vector2(-3.6, 52.2), Vector2(-2.0, 53.0), Vector2(-0.4, 54.6)]
## Where a wolf puts you down.
const LANTERNS: Array[Vector2] = [Vector2(1.6, 6), Vector2(-6.4, 26), Vector2(-2.6, 44), Vector2(3.6, 60), Vector2(4.4, 86), Vector2(-4.0, 106)]
const KITS: Array[Vector2] = [Vector2(15.2, 75.6), Vector2(5.2, 73.6), Vector2(8.05, 91.75)]
## This many of them are out on the bog.
const ON_CAPS := 2
## Small caps between the big ones (deep_everfree.gd _jars) and out to the kits. Her jump at a sprint is
## 6.7 m and the big caps stand 4 apart, so a jump went clean over the next one: run them instead, but
## they are narrow, and a slow step falls between.
const STEPS: Array[Vector2] = [Vector2(7.4, 70.1), Vector2(10.2, 72.75), Vector2(11.1, 75.75), Vector2(9.0, 79.1), Vector2(6.7, 82.4),
	Vector2(13.5, 74.75), Vector2(6.9, 72.6)]
const STEP_SIZE := 0.6
## The bog's floor, no deeper than this: from it she can always hop back on to a cap.
const WADE := -0.75
const PICK := 2.4
const KIT_FUR: Array[Color] = [Color(0.72, 0.46, 0.26), Color(0.91, 0.69, 0.38), Color(0.95, 0.86, 0.7)]
## How far along the way Angel stops for them: the near shore, and across from the fire.
const BOG_S := 74.5
const CAMP_Z := 90.5
const HALL := Vector2(-2.0, 154.0)

var deep: Node3D
var ranch: Node3D
var player: CharacterBody3D
var wolves: Array[Node3D] = []
var angel: Node3D
var her: StageActor
var _bars: Node3D
var _bars_body: StaticBody3D
var _s := 2.0
var _beat := 0.0
var _bell_t := 0.0
var _busy := false
var _laid := false
var _trail: PackedVector3Array = PackedVector3Array()
var _line: Array[Dictionary] = []
var _kits: Array[Node3D] = []
var _met_wolf := false
var turn: Node3D
var hall: Node3D
var after: Node3D
## Zap apples, on any later day (world/everfree_zap.gd).
var zap: Node3D
## Who the hill in the bog is, on any later day (world/everfree_hydra.gd).
var hydra: Node3D
## What plays under the hall, on any later day (world/everfree_organ.gd).
var organ: Node3D
## Blue flowers (world/everfree_joke.gd).
var joke: Node3D
## The trees that have faces (world/everfree_faces.gd).
var faces: Node3D
## Who is met on the way in (world/everfree_meets.gd).
var meets: Node3D
## What is behind the thrones (world/everfree_stand.gd).
var stand: Node3D
var _scrap: Control
var _camp_s := 0.0
var _len := 0.0
## For the probes: open whatever the story says.
var force_open := false


func setup(deep_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "EverfreeStory"
	deep = deep_
	ranch = ranch_
	player = player_
	var way: Array = deep.get("WAY")
	for i in way.size() - 1:
		_len += Vector2(way[i].x, way[i].y).distance_to(Vector2(way[i + 1].x, way[i + 1].y))
	_camp_s = _s_at(CAMP_Z)
	turn = TurnScript.new()
	add_child(turn)
	turn.call("setup", self)
	hall = HallScript.new()
	hall.set("deep", deep)
	add_child(hall)
	after = AfterScript.new()
	add_child(after)
	after.call("setup", self)
	zap = ZapScript.new()
	add_child(zap)
	zap.call("setup", self)
	hydra = HydraScript.new()
	add_child(hydra)
	hydra.call("setup", self)
	organ = OrganScript.new()
	add_child(organ)
	organ.call("setup", self)
	joke = JokeScript.new()
	add_child(joke)
	joke.call("setup", self)
	faces = FacesScript.new()
	add_child(faces)
	faces.call("setup", self)
	meets = MeetsScript.new()
	add_child(meets)
	meets.call("setup", self)
	stand = StandScript.new()
	add_child(stand)
	stand.call("setup", self)
	_shut()


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func found() -> bool:
	return _flag(FOUND)


## The roots open the day after her house came down, and stay open.
func is_open() -> bool:
	if force_open or found():
		return true
	var st := _story()
	return st != null and _flag("stray_down") and _day > int(st.call("get_var", "stray_day", 0))


var _day := 0
func tick(_phase: int, day: int) -> void:
	_day = day
	if not is_open():
		return
	after.call("tick", _phase, day)
	ranch.call("open_story_zone", &"everfree")
	var p := player.global_position
	if _bars != null and (found() or p.distance_to(_bars.global_position) < 34.0 or bool(deep.get("inside"))):
		_part()
	if bool(deep.get("inside")) or Cinematic.is_playing():
		return
	if found() and String(after.call("calls")) == "":
		if angel != null and _said_so:
			no_angel()
		return
	if found() and not _said_so:
		# (The one still sitting in the hall, from the night you found her.)
		no_angel()
	_said_so = found()
	# He comes for you wherever you are, and comes again if you have wandered off.
	_lost = 0.0 if angel != null and angel.global_position.distance_to(p) < 40.0 else _lost + 0.4
	if angel == null or _lost > 12.0 and _s < -31.0:
		_call_angel()
	if angel != null and not found() and not _flag(MET) and not _busy and p.distance_to(angel.global_position) < 9.0 and player.is_on_floor() \
			and bool(ranch.call("scene_free")) and _dry():
		_want()


## What he is here for. He puts it down in front of you: her list. All of them have a tick, but three.
func _want() -> void:
	_busy = true
	var p := player.global_position
	var d := angel.global_position - p
	d.y = 0.0
	d = d.normalized() if d.length() > 0.3 else Vector3(0, 0, 1)
	var up := Vector3.UP
	var side := d.cross(up)
	# Whichever side of you has nothing in the way; and a little shorter where the ground says so.
	if _blocked(p + up * 1.2, p - d * 1.1 + side * 2.3 + up * 1.7) and not _blocked(p + up * 1.2, p - d * 1.1 - side * 2.3 + up * 1.7):
		side = -side
	var ground := func(q: Vector3) -> Vector3:
		q.y = floor_at(q.x, q.z) if bool(deep.get("inside")) else float(ranch.get("rnl_world").call("surface_at", q.x, q.z))
		return q
	var at: Vector3 = ground.call(p + d * 2.9 + side * 0.42)
	var his: Vector3 = ground.call(p + d * 2.75 - side * 0.52)
	var from: Vector3 = angel.global_position
	var sheet := ListScript.sheet(0)
	add_child(sheet)
	sheet.global_position = at
	sheet.rotation.y = atan2(-d.x, -d.z)
	sheet.visible = false
	var hidden: Array = [] if bool(deep.get("inside")) else StageActor.clear_set(ranch, p, 14.0)
	ranch.call("_place_player", ground.call(p) + up * 0.03, atan2(-d.x, -d.z))
	# (Spike is always just where the picture is.)
	var spike := ranch.get("spike") as Node3D
	var spike_was := spike != null and spike.visible
	if spike != null:
		spike.visible = false
	# (So is his couch of bows and tags: it hid the three who are missing.)
	var hoard := ranch.call("spike_hoard") as Node3D if ranch.has_method("spike_hoard") else null
	var hoard_was := hoard != null and hoard.visible
	if hoard != null:
		hoard.visible = false
	var toward: Vector3 = deep.get("MOUTH") - at if not bool(deep.get("inside")) else Vector3(0, 0, 1)
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, f: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)
	angel.rotation.y = atan2(d.x, d.z)
	Bunnies._lids(angel, &"LidsHalf")
	var hop := func(to: Vector3, high: float, secs: float) -> void:
		var a := angel.global_position
		cues.create_tween().tween_method(func(k: float) -> void:
			angel.global_position = a.lerp(to, k) + up * sin(PI * k) * high, 0.0, 1.0, secs)
	var page := at + up * 0.62
	var shots: Array = [
		# Up to you, and down with it.
		{"from": p - d * 1.1 + side * 2.3 + up * 1.7, "to": p - d * 0.7 + side * 2.0 + up * 1.5, "look": page - side * 0.25, "time": 2.5, "fov": 48.0, "with_you": true,
			"call": func() -> void:
				angel.global_position = from
				for k in 4:
					after.call(0.24 * k, func() -> void:
						hop.call(from.lerp(his, (k + 1) / 4.0), 0.35, 0.22)
						_snd("strays/pat", his, -8.0))
				after.call(1.15, func() -> void:
					sheet.visible = true
					sheet.scale = Vector3(1, 0.05, 1)
					_snd("strays/pat", at, 4.0)
					cues.create_tween().tween_property(sheet, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))},
		# All those ticks. Down the page to the three that have none, and he counts them out with his foot.
		{"from": page - d * 1.75 + up * 0.35, "to": page - d * 1.02 - up * 0.2, "look": page + up * 0.25, "look_to": page - up * 0.2, "time": 5.0, "fov": 40.0,
			"call": func() -> void:
				for k in 3:
					after.call(2.5 + 0.62 * k, func() -> void:
						ListScript.jump(sheet, k)
						Bunnies._tap(angel, 1)
						_snd("strays/pat", his, 2.0)
						_snd("strays/jingle", his, -9.0))},
		# He looks at you. He looks at the trees. He looks at you.
		{"from": his - d * 1.45 - side * 0.35 + up * 0.62, "look": his + up * 0.6, "time": 2.9, "fov": 38.0, "dof": "look",
			"call": func() -> void:
				_clear_more(hidden, p)
				var yaw := angel.rotation.y
				var there := yaw + clampf(angle_difference(yaw, atan2(-toward.x, -toward.z)), -1.3, 1.3)
				var tw := cues.create_tween()
				tw.tween_interval(0.7)
				tw.tween_property(angel, "rotation:y", there, 0.16)
				tw.tween_interval(0.75)
				tw.tween_property(angel, "rotation:y", yaw, 0.16)
				tw.tween_callback(func() -> void: Bunnies._tap(angel, 3))},
		{"from": p + d * 1.95 - side * 0.7 + up * 1.35, "look": p + up * 1.25, "time": 2.5, "fov": 40.0, "dof": "look", "with_you": true,
			"call": func() -> void: _clear_more(hidden, p)},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	if is_instance_valid(spike):
		spike.visible = spike_was
	if is_instance_valid(hoard):
		hoard.visible = hoard_was
	cues.queue_free()
	sheet.queue_free()
	_snd("strays/pat", at, 0.0)
	angel.global_position = his
	_story().call("set_flag", MET)
	_busy = false


## Anypony who has come into the picture since it began.
func _clear_more(hidden: Array, p: Vector3) -> void:
	if bool(deep.get("inside")):
		return
	var known := hidden.map(func(h: Array) -> Object: return h[0])
	for h: Array in StageActor.clear_set(ranch, p, 14.0):
		if h[0] not in known:
			hidden.append(h)


## Not with her list in the pond.
func _dry() -> bool:
	var a := player.global_position
	var b := angel.global_position
	var d := Vector2(b.x - a.x, b.z - a.z).normalized() * 2.9
	return not Wade.wet_at(a.x, a.z) and not Wade.wet_at(a.x + d.x, a.z + d.y)


func _blocked(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, LayersScript.TERRAIN | LayersScript.PROPS)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _shut() -> void:
	_bars = GameProps.make(&"ef_bars")
	add_child(_bars)
	_bars.global_position = deep.get("MOUTH") + Vector3(0, 0.05, -0.2)
	_bars_body = StaticBody3D.new()
	_bars_body.collision_layer = LayersScript.PROPS
	_bars_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(4.4, 4.0, 0.5)
	cs.shape = b
	cs.position.y = 2.0
	_bars_body.add_child(cs)
	_bars.add_child(_bars_body)


## Down into the ground, creaking, if she is there to see it.
func _part() -> void:
	var b := _bars
	_bars = null
	if player.global_position.distance_to(b.global_position) < 50.0:
		_snd("strays/groan", b.global_position, 0.0)
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", b.position.y - 4.6, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(b.queue_free)
	else:
		b.queue_free()


# --- laid out when the wood is ----------------------------------------------------------------

## Put up a piece a frame, with the rest of the wood (deep_everfree.gd _begin).
func pieces() -> Array[Callable]:
	var out: Array[Callable] = []
	for i in WOLVES.size():
		out.append(_lay_wolf.bind(WOLVES[i], i, wolves))
	for i in PACK.size():
		out.append(_lay_wolf.bind(PACK[i], 20 + i, _pack))
	out.append(_lay_leaves)
	out.append(_lay_camp)
	for i in KITS.size():
		out.append(_lay_kit.bind(i))
	for i in STEPS.size():
		out.append(_lay_step.bind(i))
	out.append(_lay_shallows)
	if not bool(after.call("sold")):
		out.append_array(hall.call("pieces", _flag(AfterScript.KEPT)))
	out.append(func() -> void:
		_laid = true
		if found():
			_safe()
		elif bool(after.call("she_is_here")):
			# Put together on other threads by the time you are in the hall (_find_her: 80 to 110 ms on the spot).
			StageActor.at_hand(HER))
	return out


var _pack: Array[Node3D] = []


func _lay_wolf(at: Vector2, seed_: int, into: Array[Node3D]) -> void:
	var w := WolfScript.new()
	add_child(w)
	w.setup(player, floor_at, deep.call("at", at.x, at.y), 100 + seed_)
	w.caught.connect(_caught.bind(w))
	if into == wolves:
		w.stirred.connect(_teach.bind(0, "Shh. It hears you. Hold %s to walk softly, or stand still."))
		w.rose.connect(_teach.bind(1, "Stand still. It can't see you."))
	w.hears = not found() and into == wolves
	if into == _pack:
		w.hears = false
	elif DOZERS.has(into.size()):
		w.doze(DOZERS[into.size()])
	into.append(w)


## Somepony lives here. The kettle is on; and there is a heap of sunny tags, every one of them cut.
func _lay_camp() -> void:
	var c := GameProps.make(&"ef_camp")
	add_child(c)
	c.global_position = _at(CAMP.x, CAMP.y)
	c.rotation.y = -0.6
	deep.call("_solid", c, LayersScript.PROPS)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.3)
	l.omni_range = 8.5
	l.light_energy = 2.6
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 10.0
	c.add_child(l)
	l.position = Vector3(0, 1.2, 0)
	_fire = l
	var h := GameProps.make(&"ef_snips")
	add_child(h)
	h.global_position = _at(CAMP.x - 3.1, CAMP.y - 1.7)
	h.rotation.y = 2.5
	deep.call("_solid", h, LayersScript.PROPS)
	# (Its own way up: the bandage goes round the shin.)
	var b := GameProps.make(&"ef_wrap")
	var leg: Node3D = wolves[6].get("parts")["ShinFR"]
	leg.add_child(b)
	b.scale = Vector3.ONE * 1.1


var _fire: OmniLight3D = null
var _puff := 0.0


## Said once each, the first time it matters.
var _taught := [false, false, false, false, false, false]
func _teach(i: int, words: String) -> void:
	if _taught[i] or found() and i < 4 or not bool(deep.get("inside")):
		return
	_taught[i] = true
	if words.contains("%s"):
		words = words % InputDeviceScript.hint(&"sneak")
	var hud := ranch.get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast_now"):
		hud.call("toast_now", words)


func _lay_leaves() -> void:
	for i in LEAVES.size():
		var n := GameProps.make(&"ef_leaves")
		add_child(n)
		n.global_position = _at(LEAVES[i].x, LEAVES[i].y, 0.0)
		n.rotation.y = i * 1.3
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = 45.0


func _lay_kit(i: int) -> void:
	var b: Node3D
	if i >= ON_CAPS:
		# Fast asleep: nothing of its own to do.
		b = Critters._model(Critters.BUNNY, "Bunny", &"none", {"fur": KIT_FUR[i]})
	else:
		b = Critters.chicken(KIT_FUR[i]) if i == 1 else _bunny(KIT_FUR[i])
	add_child(b)
	b.scale = Vector3.ONE * [1.35, 1.5, 1.1][i]
	_kits.append(b)
	b.visible = not found()
	if i >= ON_CAPS:
		# One ear down.
		(b.get_node(^"EarL") as Node3D).rotation = Vector3(0.3, 0.0, 1.5)
		b.global_position = _at(KITS[i].x, KITS[i].y, 0.02)
		b.rotation.y = DOZERS[7] + PI - 0.5
		Bunnies._lids(b, &"LidsShut")
		return
	var pad := GameProps.make(&"ef_pad")
	add_child(pad)
	var o: Vector3 = deep.get("o")
	pad.global_position = Vector3(o.x + KITS[i].x, o.y + float(deep.get("BOG_WATER")) - 0.1, o.z + KITS[i].y)
	deep.call("_solid", pad, LayersScript.TERRAIN)
	b.global_position = pad.global_position + Vector3(0, 0.5, 0)
	if found():
		return
	# A small warm light on it, to be seen from the shore.
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.5)
	l.omni_range = 4.5
	l.light_energy = 1.8
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 10.0
	add_child(l)
	l.global_position = b.global_position + Vector3(0, 1.3, 0)
	b.set_meta(&"light", l)


func _lay_step(i: int) -> void:
	var pad := GameProps.make(&"ef_pad")
	add_child(pad)
	pad.scale = Vector3(STEP_SIZE, 1.0, STEP_SIZE)
	var o: Vector3 = deep.get("o")
	pad.global_position = Vector3(o.x + STEPS[i].x, o.y + float(deep.get("BOG_WATER")) - 0.13, o.z + STEPS[i].y)
	pad.rotation.y = i * 1.1
	deep.call("_solid", pad, LayersScript.TERRAIN)


## Under the water, out of sight: a floor she can hop out from.
func _lay_shallows() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.TERRAIN
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 9.0
	c.height = 1.0
	cs.shape = c
	b.add_child(cs)
	add_child(b)
	var o: Vector3 = deep.get("o")
	var bog: Vector3 = deep.get("BOG")
	b.global_position = Vector3(o.x + bog.x, o.y + WADE - 0.5, o.z + bog.y)


## The ones still out there look at you, and hop, and their bells go, one after another.
var _hop_t := 0.0
func _call_kits(delta: float, p: Vector3) -> void:
	_hop_t += delta
	for i in mini(ON_CAPS, _kits.size()):
		var b := _kits[i]
		if not is_instance_valid(b) or b.has_meta(&"with"):
			continue
		var y := (deep.get("o") as Vector3).y + float(deep.get("BOG_WATER")) + 0.4
		var d := p - b.global_position
		if Vector2(d.x, d.z).length() > 40.0:
			continue
		b.rotation.y = lerp_angle(b.rotation.y, atan2(-d.x, -d.z), clampf(delta * 5.0, 0.0, 1.0))
		var u := fposmod(_hop_t + 0.9 * i, 2.7)
		if u < delta:
			_snd("strays/jingle", b.global_position, 2.0)
		# Two hops, then a rest.
		b.global_position.y = y + (absf(sin(PI * u / 0.38)) * 0.42 if u < 0.76 else 0.0)


## The floor for anything of ours: the ground, or the boards over the gorge.
func floor_at(x: float, z: float) -> float:
	var o: Vector3 = deep.get("o")
	var y := float(deep.call("board", x - o.x, z - o.z))
	return float(deep.call("ground", x, z)) if is_nan(y) else o.y + y


## Once she is found the heaps are only heaps, and somebunny sleeps on each.
func _safe() -> void:
	if bool(after.call("sold")):
		# Not a wolf, not a bird.
		for w in _pack + wolves:
			w.hears = false
			w.visible = false
			w.set_physics_process(false)
		if _fire != null:
			_fire.visible = false
			_fire = null
		hall.call("swept")
		return
	turn.call("lie_at_the_gate", _pack)
	hall.call("show_them", true)
	hall.call("stand_list", 3, _coat(), _flag(AfterScript.COUNTED))
	_lights()
	after.call("stays")
	if _heaped:
		return
	_heaped = true
	for i in wolves.size():
		wolves[i].hears = false
		if wolves[i].dozes:
			continue
		var b := _bunny(KIT_FUR[i % 3])
		add_child(b)
		b.scale = Vector3.ONE * 1.2
		_heap_bunnies.append(b)
		b.global_position = wolves[i].home + Vector3(0, 0.42, 0)
		b.rotation.y = i * 1.9


var _heaped := false
var _heap_bunnies: Array[Node3D] = []
var _said_so := false


## He has gone in ahead, or home.
func no_angel() -> void:
	if angel != null:
		angel.queue_free()
	angel = null
	_s = 2.0


## The day the Mayor asked: whichever way it went, the wood is different by the time you are back in it.
func lay_the_hall() -> void:
	if not _laid:
		return
	if bool(after.call("sold")):
		_safe()
		for b in _heap_bunnies:
			if is_instance_valid(b):
				b.queue_free()
		_heap_bunnies.clear()
		return
	for c: Callable in hall.call("pieces", true):
		c.call()
		await get_tree().process_frame
	hall.call("show_them", true)


func _coat() -> Color:
	var look: Variant = player.call("current_look") if player.has_method("current_look") else null
	return look.coat if look != null else Color(0.8, 0.8, 0.9)


## A bunny of another color than Angel's.
static func _bunny(c: Color) -> Node3D:
	return Critters._model(Critters.BUNNY, "Bunny", &"bunny", {"fur": c})


## The road from you to the roots, and Angel on it, a little ahead.
var _road := PackedVector3Array()
var _road_len := 0.0
var _lost := 0.0
func _call_angel() -> void:
	var foot: Vector3 = deep.get("MOUTH")
	var end := Vector3(foot.x + 1.6, 0, foot.z - 2.4)
	end.y = float(deep.call("ground", end.x, end.z))
	var from := player.global_position
	if from.y < -20.0 or absf(from.x) > 200.0:
		return
	if from.distance_to(end) > 14.0:
		if not PonyNavScript.is_ready():
			return
		_road = PonyNavScript.route(from, end)
		if _road.size() < 2:
			return
	else:
		_road = PackedVector3Array([from, end])
	_road_len = 0.0
	for i in _road.size() - 1:
		_road_len += _flat(_road[i], _road[i + 1])
	_have_angel()
	_lost = 0.0
	_s = -31.0 - maxf(_road_len - 6.5, 0.0)


## He is there for the scenes even if she found the way in without him.
func _have_angel() -> void:
	if angel != null:
		return
	angel = Bunnies._angel()
	add_child(angel)
	angel.scale = Vector3.ONE * 1.7


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A place along the way by its length from the tunnel's end; before 0 is the tunnel and its mouth.
func along(s: float) -> Vector3:
	if s < 0.0:
		var t: Array = deep.get("TUNNEL")
		var u := s + 31.0
		var foot: Vector3 = deep.get("MOUTH")
		if u < 0.0:
			var left := -u
			for i in range(_road.size() - 1, 0, -1):
				var l := _flat(_road[i], _road[i - 1])
				if left <= l or i == 1:
					var r := _road[i].lerp(_road[i - 1], clampf(left / maxf(l, 0.01), 0.0, 1.0))
					r.y = float(ranch.get("rnl_world").call("surface_at", r.x, r.z))
					return r
				left -= l
			return foot
		for i in t.size() - 1:
			var d: float = (t[i] as Vector2).distance_to(t[i + 1])
			if u <= d:
				var q: Vector2 = (t[i] as Vector2).lerp(t[i + 1], u / d)
				foot += deep.get("AWAY") if bool(deep.get("inside")) else Vector3.ZERO
				return foot + Vector3(q.x, 0.14 + q.y * float(deep.get("CLIMB")), q.y)
			u -= d
		return deep.get("o")
	var way: Array = deep.get("WAY")
	for i in way.size() - 1:
		var a := Vector2(way[i].x, way[i].y)
		var b := Vector2(way[i + 1].x, way[i + 1].y)
		var d := a.distance_to(b)
		if s <= d or i == way.size() - 2:
			var q := a.lerp(b, clampf(s / d, 0.0, 1.0))
			var p: Vector3 = deep.call("at", q.x, q.y)
			# Over the bridge.
			if q.y > 109.0 and q.y < 132.0:
				var k := clampf((q.y - 109.5) / 22.0, 0.0, 1.0)
				p.y = (deep.get("o") as Vector3).y + lerpf(float(deep.call("h", -2.0, 107.0)), float(deep.call("h", -2.0, 133.5)), k) + 0.1 - 1.5 * sin(PI * k)
			p.y = maxf(p.y, (deep.get("o") as Vector3).y + float(deep.get("BOG_WATER")) + 0.05)
			return p
		s -= d
	return deep.get("o")


func _process(delta: float) -> void:
	if player == null or _busy:
		return
	var p := player.global_position
	_show_scrap()
	if angel != null and (not found() or String(after.call("calls")) != ""):
		_lead(delta, p)
		if not found() and bool(deep.get("inside")) and _laid and not _flag(MET) and p.distance_to(angel.global_position) < 9.0 and player.is_on_floor() \
				and not Cinematic.is_playing():
			_want()
			return
	if _fire != null:
		_puff -= delta
		if _puff <= 0.0 and _fire.global_position.distance_to(p) < 30.0:
			_puff = 1.5
			Critters.smoke(self, _fire.global_position + Vector3(0.18, 0.1, 0), 3, 0.045, Color(0.8, 0.8, 0.86), Vector3(0.1, 1, 0), 1.6, randi())
		_fire.light_energy = 2.6 + 0.35 * sin(Time.get_ticks_msec() * 0.011) + 0.2 * sin(Time.get_ticks_msec() * 0.027)
	if not _laid or not bool(deep.get("inside")):
		return
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(p) > 0.35:
		_trail.append(p)
		if _trail.size() > 60:
			_trail.remove_at(0)
	_follow(delta)
	var o: Vector3 = deep.get("o")
	var q := Vector2(p.x - o.x, p.z - o.z)
	_listen(q, p.y - o.y)
	if not found():
		_bridge_run(q)
		_call_kits(delta, p)
		for i in _kits.size():
			if not _kits[i].has_meta(&"with") and Vector2(KITS[i].x - q.x, KITS[i].y - q.y).length() < (PICK if i < ON_CAPS else 1.5):
				_joins(i)
		if q.y > HALL.y and absf(q.x - HALL.x) < 9.0 and player.is_on_floor() and not Cinematic.is_playing():
			_find_her()
	elif q.y > HALL.y - 2.0 and absf(q.x - HALL.x) < 9.0 and player.is_on_floor() and not Cinematic.is_playing():
		if bool(after.call("sold")):
			_nopony()
		elif String(after.call("calls")) != "" and int(after.get("state")) == 0:
			after.call("arrive")


## You walk in, and there is only the sweeping. It is very clean. A tune, from nowhere much.
var _heard := false
func _nopony() -> void:
	if _heard:
		return
	_heard = true
	deep.set("gloom", 0.3)
	_snd("sight/acres_tune", _at(HALL.x, 166.0, 2.0), -9.0)


## One of the three is with you: up, a bell, and the tick on your scrap of the list.
func _joins(i: int) -> void:
	var b := _kits[i]
	b.set_meta(&"with", true)
	var l: Node = b.get_meta(&"light") if b.has_meta(&"light") else null
	if l != null:
		l.queue_free()
		b.remove_meta(&"light")
	if i >= ON_CAPS:
		Bunnies._lids(b, &"")
	_line.append({"n": b, "beat": 0.0, "i": i})
	_snd("strays/jingle", b.global_position, 0.0)
	if _scrap != null:
		_scrap.call("set_got", i, true)


## Those you came to the bridge without.
func missing() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for b in _kits:
		if is_instance_valid(b) and not b.has_meta(&"with"):
			out.append(b)
	return out


## The wolves had them already.
func they_have_them() -> void:
	for i in _kits.size():
		if not _kits[i].has_meta(&"with"):
			_joins(i)


## The three of them, in the corner of the screen, for as long as you are out after them.
func _show_scrap() -> void:
	var on := _flag(MET) and not found() and (bool(deep.get("inside")) or player.global_position.distance_to(deep.get("MOUTH")) < 45.0)
	if on and _scrap == null:
		_scrap = ListScript.scrap(self)
		for e in _line:
			_scrap.call("set_got", int(e.i), true, false)
	elif not on and _scrap != null:
		_scrap.get_parent().queue_free()
		_scrap = null


static func on_leaves(q: Vector2) -> bool:
	for l in LEAVES:
		if l.distance_squared_to(q) < 0.8:
			return true
	return false


var _crunch := 0.0
## What is under her: leaves, water, a pad, or only the ground.
func _listen(q: Vector2, y: float) -> void:
	var under := 0.0
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.3 and player.is_on_floor()
	if q.y > 32.0 and q.y < 57.0:
		under = LOUD if on_leaves(q) else 0.0
	elif q.distance_to(Vector2(10, 77)) < 11.0:
		# On a pad or a cap, dry; in the water, not.
		if y < float(deep.get("BOG_WATER")) - 0.05:
			under = LOUD
		elif q.distance_to(Vector2(10, 77)) < 9.0:
			under = -1.0
	if bool(zap.call("hushed")):
		under = -1.0
	WolfScript.underhoof = under
	# In the bog her own steps splash. (They were a splash every 0.26 s, whatever her hooves did, over a step on dry ground.)
	if under > 0.0 and q.y > 60.0:
		if player.has_method("stand_in"):
			player.call("stand_in", float(deep.get("BOG_WATER")) - y)
		return
	_crunch -= get_process_delta_time()
	if under > 0.0 and moving and _crunch <= 0.0:
		_crunch = 0.26
		_snd("everfree/leaves_%d" % (1 + randi() % 4), player.global_position, 0.0)


# --- the bridge -------------------------------------------------------------------------------

var _run := 0
## The score in here (ranch.gd _update_music): none, but for the bridge.
var tune: StringName = &""
## All of it is everfree_turn.gd.
func _bridge_run(q: Vector2) -> void:
	if _run == 0 and q.y > float(TurnScript.FROM_Z) and absf(q.x - HALL.x) < 9.0 and not Cinematic.is_playing():
		_run = 1
		turn.call("start", _pack)


## (Every half metre of the way's z, once: walked from the mouth each time it was asked, it was 2 to 4 ms.)
var _zs := PackedFloat32Array()
func _s_at(z: float) -> float:
	if _zs.size() != int(ceilf(_len / 0.5)):
		_zs.clear()
		var o: Vector3 = deep.get("o")
		for i in int(ceilf(_len / 0.5)):
			_zs.append(along(0.5 * i).z - o.z)
	for i in _zs.size():
		if _zs[i] >= z:
			return 0.5 * i
	return 0.5 * _zs.size()


## Those who came with you, behind you, not in the lens.
func _stand_line() -> void:
	for i in _line.size():
		(_line[i].n as Node3D).global_position = _at(HALL.x - 0.8 + 0.8 * i, 140.6 + 0.4 * i, 0.05)


var _flat_out := 0.0
var _waits := false


## Angel goes on ahead, waits, and looks round. He does not wait patiently.
func _lead(delta: float, p: Vector3) -> void:
	var here := along(_s)
	var far := Vector2(here.x - p.x, here.z - p.z).length()
	# (Slack between stopping and going on, or he does both at every step of yours.)
	_waits = far > (5.0 if _waits else 7.5)
	var going := not _waits and _s < _len - 24.0
	# You are ahead of him: he makes up the ground.
	if _s > 0.0 and p.z > here.z + 2.0 and _s < _len - 24.0:
		going = true
	# Not over the water without those two, nor past the fire without the last.
	if _s > BOG_S and _s < BOG_S + 2.0 and missing().size() > KITS.size() - ON_CAPS \
			or _s > _camp_s and _s < _camp_s + 2.0 and not missing().is_empty() and _run == 0:
		going = going and found()
	# Not at all, till he has shown you.
	if not found() and not _flag(MET) and far < 9.0:
		going = false
	# A light: flat, ears and all. It is the only warning there is.
	var hush := bool(turn.call("hush"))
	if hush:
		going = false
	_flat_out = move_toward(_flat_out, 1.0 if hush else 0.0, delta * 7.0)
	angel.scale = Vector3(1.0 + 0.16 * _flat_out, 1.0 - 0.52 * _flat_out, 1.0 + 0.16 * _flat_out) * 1.7
	if going:
		# A little quicker than you, whatever you do.
		_s += delta * maxf(4.4, Vector2(player.velocity.x, player.velocity.z).length() * 1.08)
		_beat += delta * 3.4
		if fposmod(_beat, 1.0) < delta * 3.4:
			_snd("strays/pat", angel.global_position, -13.0)
	elif fposmod(_beat, 1.0) > 0.05:
		_beat = move_toward(_beat, ceilf(_beat), delta * 3.4)
	var next := along(_s)
	var ahead := along(_s + 0.6)
	var k := fposmod(_beat, 1.0)
	angel.global_position = next + Vector3(0, sin(PI * k) * 0.45, 0)
	var look := ahead if going else p
	var d := look - next
	if Vector2(d.x, d.z).length() > 0.05:
		angel.rotation.y = lerp_angle(angel.rotation.y, atan2(-d.x, -d.z), clampf(delta * 9.0, 0.0, 1.0))
	_bell_t -= delta
	if _bell_t <= 0.0 and far < 40.0:
		_bell_t = 0.9 if going else 2.6
		_snd("strays/jingle", angel.global_position, -4.0)
	if _laid and not _met_wolf and not wolves.is_empty() and next.distance_to(wolves[0].home) < 5.0 and far < 14.0:
		_met_wolf = true
		wolves[0].call("stir", 0.5)


## The ones who have come with you, nose to tail.
func _follow(delta: float) -> void:
	for i in _line.size():
		var n: Node3D = _line[i].n
		var k := _trail.size() - 1 - 5 * (i + 1)
		if k < 0:
			continue
		var to := _trail[k]
		var d := to - n.global_position
		d.y = 0.0
		if d.length() > 0.25:
			var step := minf(d.length(), delta * clampf(d.length() * 2.4, 2.0, 9.0))
			var at := n.global_position + d.normalized() * step
			_line[i].beat = float(_line[i].beat) + delta * 3.6
			at.y = lerpf(n.global_position.y - sin(PI * fposmod(float(_line[i].beat) - delta * 3.6, 1.0)) * 0.3, to.y, clampf(delta * 8.0, 0.0, 1.0)) \
				+ sin(PI * fposmod(float(_line[i].beat), 1.0)) * 0.3
			n.global_position = at
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), clampf(delta * 10.0, 0.0, 1.0))


## By the scruff, back to the last light you passed. Nothing is lost but the ground.
func _caught(_w: Node3D) -> void:
	if _busy:
		return
	_busy = true
	var o: Vector3 = deep.get("o")
	var z := player.global_position.z - o.z
	var back := LANTERNS[0]
	for l in LANTERNS:
		if l.y < z - 2.0:
			back = l
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	_snd("strays/slam", player.global_position, -2.0)
	zap.call("caught")
	await ranch.call("_palace_fade_to", 1.0, 0.18)
	for w in wolves + _pack:
		w.call("reset")
	WolfScript.underhoof = 0.0
	var at: Vector3 = deep.call("at", back.x, back.y, 0.1)
	var on: Vector3 = deep.call("at", back.x, back.y + 6.0)
	ranch.call("_place_player", at, atan2(-(on.x - at.x), -(on.z - at.z)))
	_trail.clear()
	# He is where you left off: a little ahead of you.
	var s := 0.0
	while s < _len and along(s).z - o.z < back.y + 3.0:
		s += 0.5
	_s = minf(_s, s)
	await get_tree().create_timer(0.35, false).timeout
	player.set_physics_process(true)
	await ranch.call("_palace_fade_to", 0.0, 0.5)
	_busy = false


# --- the hall ---------------------------------------------------------------------------------

func _at(x: float, z: float, up := 0.0) -> Vector3:
	return deep.call("at", x, z, up)


func _find_her() -> void:
	_busy = true
	var cx := HALL.x
	# If she was sent there is nopony at the end of it. They are still here, and somebunny has kept the list.
	var here: bool = after.call("she_is_here")
	her = null
	if here:
		her = StageActor.spawn(self, HER, _at(cx, 166.2, 0.12))
		her.add_to_group(&"can_win")  # actors/player/catch_mark.gd
		her.face(_at(cx, 150.0))
		FluttershyHi._trim_lashes(her)
		her.express(&"worried", 0.0)
		her.visible = false
	else:
		_have_angel()
	deep.set("gloom", 0.72)
	# Eyes, everywhere the dark is.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots: Array[Vector3] = []
	for k in 34:
		var side := -1.0 if k % 2 == 0 else 1.0
		if k < 22:
			spots.append(_at(cx + side * rng.randf_range(6.2, 9.0), rng.randf_range(151.0, 169.0), rng.randf_range(0.5, 1.2) if k % 3 else rng.randf_range(2.2, 4.6)))
		else:
			spots.append(_at(cx + rng.randf_range(-6.0, 6.0), rng.randf_range(166.5, 169.6), rng.randf_range(0.4, 3.0)))
	var eyes: Array[Node3D] = []
	for s in spots:
		var e := GameProps.make(&"ef_eyes")
		add_child(e)
		e.global_position = s
		e.scale = Vector3.ONE * rng.randf_range(0.7, 1.5)
		var to := player.global_position + Vector3(0, 1.4, 0) - s
		e.rotation.y = atan2(to.x, to.z)
		e.visible = false
		eyes.append(e)
	var sheet: Node3D = hall.call("stand_list", 0)
	sheet.visible = false
	var wolf: Node3D = _pack[2]
	wolf.visible = false
	var you := _at(cx, 156.5, 0.12)
	ranch.call("_place_player", you, PI)
	var cues := Node.new()
	add_child(cues)
	var later := func(secs: float, f: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)
	var say := func(take: String, text: String) -> void:
		her.speak("fluttershy/wood_" + take, text, Cinematic.shared(get_tree()))
	var face := func() -> Vector3: return her.face_point()
	var up := Vector3.UP
	var friends: Array[Node3D] = []
	var page := sheet.global_position + up * 0.62
	var shots: Array = [
		# In over your shoulder: a dark hall and nopony in it.
		{"from": you + Vector3(1.5, 2.1, -4.2), "to": you + Vector3(1.2, 1.9, -3.4), "look": _at(cx, 166.0, 1.4), "time": 3.0, "fov": 50.0},
		# Two eyes. Then the rest of them.
		{"from": _at(cx + 0.6, 158.0, 1.5), "to": _at(cx + 0.3, 159.0, 1.6), "look": _at(cx, 168.0, 1.8), "time": 4.2, "fov": 58.0,
			"call": func() -> void:
				for k in eyes.size():
					var e := eyes[eyes.size() - 1 - k]
					later.call(0.7 if k == 0 else 1.5 + 0.055 * k, func() -> void:
						e.visible = true
						if k % 3 == 0:
							_wood_tick(e.global_position))},
		{"hers": true, "from": _at(cx + 1.8, 162.4, 1.3), "look": _at(cx, 166.2, 1.5), "time": 3.4, "fov": 40.0,
			"call": func() -> void:
				her.visible = true
				her.clip(&"lie")
				later.call(0.4, func() -> void: say.call("cart", "Please don't be the cart."))},
		# Then she sees who it is; the jars come up, and so does everypony else.
		{"hers": true, "time": 3.2, "fov": 33.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(0.8, 0.1, -2.6), "look": f + up * 0.08},
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"oh", 0.1)
				later.call(0.5, func() -> void: say.call("you", "Oh! It's only you."))
				later.call(1.6, func() -> void: her.express(&"happy", 0.3))},
		{"from": _at(cx, 152.5, 3.0), "to": _at(cx, 150.8, 4.4), "look": _at(cx, 164.0, 1.6), "time": 5.0, "fov": 60.0,
			"call": func() -> void:
				_lights()
				cues.create_tween().tween_property(deep, "gloom", 0.0, 1.4)
				later.call(0.3, func() -> void:
					hall.call("show_them", true)
					sheet.visible = true
					wolf.visible = true
					for f in friends:
						f.visible = true
					for e in eyes:
						e.visible = false
					_snd("strays/jingle", _at(cx, 160.0, 2.0), 3.0))},
		{"from": _at(cx + 0.4, 157.6, 1.3), "to": _at(cx + 0.9, 160.6, 1.2), "look": _at(cx + 5.6, 161.0, 0.7), "look_to": _at(cx + 5.8, 163.6, 0.7), "time": 3.4, "fov": 44.0,
			"call": func() -> void:
				if here:
					later.call(0.4, func() -> void: say.call("sleep", "They're having a sleepover."))},
		# The three you came with. Then every tick there is.
		{"from": page + Vector3(0.12, 0.2, -1.5), "to": page + Vector3(0.05, -0.12, -1.05), "look": page + up * 0.1, "look_to": page - up * 0.18, "time": 3.7, "fov": 42.0,
			"call": func() -> void:
				for k in 3:
					later.call(0.8 + 0.6 * k, func() -> void:
						ListScript.jump(sheet, k)
						ListScript.tick(sheet, k)
						_snd("strays/jingle", page, 0.0)
						_snd("strays/pat", page, 0.0))},
		{"hers": true, "time": 6.2, "fov": 32.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(-0.9, 0.05, -2.4), "look": f + up * 0.08},
			"call": func() -> void:
				her.express(&"worried", 0.3)
				later.call(0.3, func() -> void: say.call("count", "I counted the tags."))
				later.call(3.2, func() -> void:
					her.express(&"sad", 0.4)
					say.call("houses", "Then I counted the houses."))},
		{"from": you + Vector3(0.9, 1.5, 2.4), "to": you + Vector3(0.8, 1.45, 2.1), "look": you + Vector3(0, 1.4, 0), "time": 2.6, "fov": 36.0, "dof": "look"},
		{"hers": true, "time": 3.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(0.7, 0.05, -2.5), "look": f + up * 0.08},
			"call": func() -> void:
				her.express(&"shy", 0.3)
				later.call(0.3, func() -> void: say.call("tell", "You won't tell anypony?"))},
		# She has one more to put down. It is the color you are.
		{"from": page + Vector3(0.1, 0.0, -1.3), "to": page + Vector3(0.03, -0.3, -0.85), "look": page - up * 0.22, "look_to": page - up * 0.4, "time": 3.6, "fov": 40.0,
			"call": func() -> void:
				later.call(0.5, func() -> void:
					ListScript.draw_in(sheet, "you", _coat(), false)
					ListScript.jump_drawn(sheet, "you")
					_snd("strays/pat", page, 0.0))
				later.call(1.7, func() -> void:
					ListScript.tick_her(sheet, "you")
					_snd("strays/jingle", page, 2.0))},
		# What happens now (owner 2026-12-24: "not immediately clear what to do after").
		{"hers": true, "time": 4.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				return {"from": f + Vector3(-0.6, 0.05, -2.5), "look": f + up * 0.08},
			"call": func() -> void:
				her.express(&"happy", 0.3)
				later.call(0.3, func() -> void: say.call("home", "I'll be at my trees tomorrow. If it's quiet."))},
	]
	if not here:
		shots = _without_her(shots, later)
	if angel != null:
		angel.global_position = _at(cx - 1.5, 165.4, 0.12) if here else _at(cx, 165.9, 0.12)
		angel.rotation.y = 0.0
		friends.append(angel)
	for i in _line.size():
		(_line[i].n as Node3D).global_position = _at(cx - 2.4 - 0.8 * i, 164.6 - 0.5 * i, 0.12)
		(_line[i].n as Node3D).rotation.y = -0.5
		friends.append(_line[i].n)
	for f in friends:
		f.visible = false
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	deep.set("gloom", 0.0)
	for f in friends:
		f.visible = true
	cues.queue_free()
	for e in eyes:
		e.queue_free()
	_lights()
	sheet.visible = true
	wolf.visible = true
	if here:
		her.visible = true
		her.clip(&"idle")
		her.express(&"happy", 0.2)
	_story().call("set_flag", FOUND)
	_story().call("set_var", "wood_day", _day)
	_safe()
	_line.clear()
	await _walk_out("Fluttershy comes home tomorrow" if here else "Angel will come again, one day")
	_busy = false


## The finding of nopony: Angel, by himself, in the place where she would be. Not a word in it.
func _without_her(shots: Array, later: Callable) -> Array:
	var spot := _at(HALL.x, 165.9, 0.12)
	var up := Vector3.UP
	var ears := func(to: float, secs: float) -> void:
		for e: String in ["EarL", "EarR"]:
			var n := angel.get_node_or_null(NodePath(e)) as Node3D
			if n != null:
				n.create_tween().tween_property(n, "rotation:x", to, secs).set_trans(Tween.TRANS_SINE)
	var alone := {"from": spot + Vector3(1.3, 1.0, -3.4), "to": spot + Vector3(1.0, 0.9, -2.9), "look": spot + up * 0.6, "time": 3.2, "fov": 38.0,
		"call": func() -> void:
			angel.visible = true
			later.call(1.2, func() -> void:
				Bunnies._tap(angel, 2)
				_snd("strays/jingle", spot, -2.0))}
	# He looks round, at where there is room for one more. His ears go down.
	var looks := {"from": spot + Vector3(-0.8, 0.75, -2.0), "look": spot + up * 0.62, "time": 4.2, "fov": 38.0, "dof": "look",
		"call": func() -> void:
			var tw := angel.create_tween()
			tw.tween_interval(0.7)
			tw.tween_property(angel, "rotation:y", 1.2, 0.2)
			tw.tween_callback(func() -> void: ears.call(1.1, 0.6))
			tw.tween_interval(1.6)
			tw.tween_property(angel, "rotation:y", 0.0, 0.25)}
	var last := {"from": spot + Vector3(0.7, 0.75, -2.0), "look": spot + up * 0.62, "time": 2.4, "fov": 38.0, "dof": "look",
		"call": func() -> void:
			ears.call(0.0, 0.4)
			later.call(0.8, func() -> void: Bunnies._tap(angel, 1))}
	var out := []
	var gone := 0
	for s: Dictionary in shots:
		if not s.has("hers"):
			out.append(s)
			continue
		gone += 1
		if gone == 1:
			out.append(alone)
		elif gone == 3:
			out.append(looks)
		elif gone == 5:
			out.append(last)
	return out


## Out by the roots again, with the valley in front of you: it is a long way back through a wood with nothing left
## to do in it.
func _walk_out(words := "Fluttershy comes home tomorrow") -> void:
	await ranch.call("_palace_fade_to", 1.0, 0.4)
	if bool(deep.get("inside")):
		deep.call("_cross", -(deep.get("AWAY") as Vector3), false)
	var out: Vector3 = deep.get("MOUTH") + Vector3(0, 0, -7.0)
	out.y = float(deep.call("ground", out.x, out.z)) + 0.1
	ranch.call("_place_player", out, 0.0)
	await get_tree().create_timer(0.35, false).timeout
	await ranch.call("_palace_fade_to", 0.0, 0.6)
	_snd("strays/jingle", out, -2.0)
	ranch.call("_toast", words)


var _lit := false
func _lights() -> void:
	if _lit:
		return
	_lit = true
	for p: Vector2 in [Vector2(-6.5, 153), Vector2(6.5, 157), Vector2(-6.5, 162), Vector2(5.5, 166)]:
		var n := GameProps.make(&"ef_lantern")
		add_child(n)
		n.global_position = _at(HALL.x + p.x, p.y, 0.05)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.45)
		l.omni_range = 11.0
		l.light_energy = 0.0
		n.add_child(l)
		l.position = Vector3(0.4, 2.0, 0)
		l.create_tween().tween_property(l, "light_energy", 1.7, 1.2)


func _wood_tick(at: Vector3) -> void:
	_snd("strays/pop", at, -16.0)


func _snd(id: String, at: Vector3, db := 0.0) -> void:
	# ("world/...": one of the valley's own.)
	var path := "res://assets/audio/%s%s.wav" % ["" if id.begins_with("world/") else "scenes/", id]
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = 70.0
	p.pitch_scale = randf_range(0.95, 1.06)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


## For the prompt, the trail and the goal card (ranch.gd).
func offer(p: Vector3) -> String:
	if int(organ.get("state")) != 0:
		return organ.call("offer", p)
	var word: String = after.call("offer", p)
	if word != "" or int(hydra.get("state")) != 0:
		return word
	word = hydra.call("offer", p)
	if word == "":
		word = zap.call("offer", p)
	if word != "" or int(zap.get("state")) != 0:
		return word
	word = meets.call("offer", p)
	return word if word != "" else String(stand.call("offer", p))


func use() -> bool:
	if int(organ.get("state")) != 0:
		return bool(organ.call("use"))
	return bool(after.call("use")) or bool(hydra.call("use")) or int(hydra.get("state")) == 0 and (bool(zap.call("use")) or int(zap.get("state")) == 0 and (bool(meets.call("use")) or bool(stand.call("use"))))


func lead() -> Node3D:
	return after.call("lead")
