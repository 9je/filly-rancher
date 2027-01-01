extends Node3D
## ODD THINGS (owner 2026-12-24: "Easter eggs and all sorts of stuff that could really give this longevity"). Seventeen
## of them, about the valley. No trail leads there and no card names them; found once, they count.
##   door    a front door on a tree, for somepony no taller than a hoof. Knock. Knock again.
##   muffin  on a boulder at the top of the south hill. Somepony was saving it.
##   sprite  round, large eyes, on the grass by the orchard. It is hungry. Then there are two of it.
##   rock    say hello to it. Rocks take their time.
##   well    drop a bit in and listen. It has a slot at the bottom, like everything they build.
##   scope   behind Sugarcube Corner. It was not looking at you.
##   gnome   Smarty Pants, Twilight's doll (it was a garden gnome): she is a little nearer your door every morning.
##           Throw her away, and she brings a friend.
##   ball    a hollow in a tree, and a pink note. Pinkie keeps balls all over town "in case of ball emergency". Three
##           times you may ask; the third time it is all of them. ("It's About Time", the wiki's gallery: Pinkie beside a
##           trunk with a yellow ball, orange bands on it, on her hoof.)
##   cloud   Discord forgot one: small, pink, and it rains chocolate milk. It tastes as it looks, and it minds. ("The Return
##           of Harmony, Part 1": Rainbow Dash with it all over her face, brown rain, Pinkie in the puddle.)
##   pins    a bowling lane in the grass, and Apple Bloom's red ball. Nine of them fall. ("The Cutie Pox": the pins white
##           with two red bands, the ball red with a white swirl.)
##   couch, bench, band, cannon, hen, stone, letter: world/odd_more.gd.
##
## In the story: odd_seen ([id]), odd_gnomes (how many he is), odd_gnome_day (the day he set out).

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const StageActorScript := preload("res://encounters/stage_actor.gd")
const Ground := preload("res://world/open_ground.gd")

const SEEN := "odd_seen"
const ALL: Array[String] = ["door", "muffin", "sprite", "rock", "well", "scope", "gnome", "ball", "cloud", "pins",
	"couch", "bench", "band", "cannon", "hen", "stone", "letter", "echo"]
const AT := {"door": Vector2(-44.0, 30.0), "muffin": Vector2(-43.0, 89.0), "sprite": Vector2(-31.5, 45.5), "rock": Vector2(28.0, -76.0),
	"well": Vector2(-60.14, 51.41), "scope": Vector2(-7.9, -33.0), "ball": Vector2(38.6, 1.8), "cloud": Vector2(8.0, 57.0), "pins": Vector2(-14.0, 86.0),
	"couch": Vector2(-36.0, -57.0), "bench": Vector2(-3.04, -13.48), "band": Vector2(-32.75, -31.25), "cannon": Vector2(-48.0, -28.0), "hen": Vector2(-85.2, -26.0),
	"stone": Vector2(-30.5, 11.7), "letter": Vector2(-73.0, -17.0), "echo": Vector2(113.0, -42.0)}
const REACH := {"door": 1.9, "muffin": 2.2, "sprite": 2.0, "rock": 2.2, "well": 3.4, "scope": 0.0, "gnome": 1.7, "ball": 2.0, "cloud": 2.6, "pins": 2.0,
	"couch": 2.0, "bench": 1.9, "band": 2.2, "cannon": 2.4, "hen": 1.9, "stone": 1.8, "letter": 1.7, "echo": 2.4}
const WORD := {"door": "knock", "muffin": "eat the muffin", "sprite": "feed it", "rock": "say hello", "well": "drop a bit in", "gnome": "throw it away", "ball": "look inside", "cloud": "take a bite", "pins": "bowl",
	"couch": "faint", "bench": "sit like that", "band": "play something", "cannon": "light the fuse", "hen": "ask her why", "stone": "skip a stone", "letter": "read it", "echo": "shout"}
## The doll's road: from town to your door, a stop a day. After the last she is on the roof.
const ROAD: Array[Vector2] = [Vector2(-39.0, -6.0), Vector2(-50.0, 6.0), Vector2(-58.0, 8.0), Vector2(-66.0, 14.0), Vector2(-71.0, -24.0)]
const PAY := 25
const PAY_ALL := 300
const MOST := 32
const NEAR := 45.0
const DOOR_SAYS: Array[String] = ["We gave at the office.", "He moved.", "There are six of us in here.", "Do you know what TIME it is?", "Is it about the noise?"]
const ROCK_SAYS: Array[String] = ["", "", "", "...", "...hi."]
const COATS: Array[String] = ["8ec6ff", "ffb36b", "c9a6f5", "9be08a", "ff9ecb", "ffe07a"]

const MoreScript := preload("res://world/odd_more.gd")
var more := MoreScript.new()
## Eight scenes of the show, elsewhere on the map (world/show_finds.gd): they have their own table, and are in nopony's count.
const FindsScript := preload("res://world/show_finds.gd")
var finds := FindsScript.new()
var ranch: Node3D
var player: CharacterBody3D
var _day := 0
var _phase := 0
var _nodes := {}
var _busy := {}
var _said := {}
var _gnomes: Array[Node3D] = []
var _gnome_stop := -1
var _swarm: Array[Node3D] = []
var _fed_day := -1
var _t := 0.0
var _scope_up := 0.0
var _scope_gone := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "OddThings"
	ranch = ranch_
	player = player_
	more.odd = self
	more.name = "More"
	add_child(more)
	add_child(finds)
	finds.setup(self)


func _story() -> Object:
	return ranch.call("get_story")


func _g(p: Vector2) -> Vector3:
	return ranch.call("_ground_point", Vector3(p.x, 0, p.y))


func _far(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func seen() -> Array:
	return _story().call("get_var", SEEN, []) if _story() != null else []


## The first time each is met.
func _found(id: String) -> void:
	var got: Array = seen()
	if got.has(id):
		return
	got = got.duplicate()
	got.append(id)
	_story().call("set_var", SEEN, got)
	counted()


## Both tables, one count: a find used to say only "+25 bits", and what for was anypony's guess.
func how_many() -> Vector2i:
	var others: Array = _story().call("get_var", FindsScript.SEEN, []) if _story() != null else []
	return Vector2i(seen().size() + others.size(), ALL.size() + FindsScript.COUNTED.size())


func counted() -> void:
	var n := how_many()
	var all := n.x >= n.y
	(ranch.get("_economy") as Object).call("grant", PAY_ALL if all else PAY)
	ranch.call("_toast", "That is every secret. +%d bits" % PAY_ALL if all else "Secret %d of %d. +%d bits" % [n.x, n.y, PAY])


## A SECRET NOT YET FOUND TWINKLES, GOLD. (Owner 2026-12-26: "Easter egg stuff it's hard to tell if it's pony or meaningless".)
## Nothing else in the valley does: a pony to win has her name by her, scenery has nothing. Found, it stops.
const TWINKLES := 26.0
const TWINKLE := Color(1.0, 0.74, 0.1)
const GroundCueScript := preload("res://world/ground_cue.gd")
var _twinkle_t := 0.0


## Where the nearest one still to be found stands, or INF.
func to_find() -> Vector3:
	var best := Vector3.INF
	var reach := TWINKLES
	for pair: Array in [[_nodes, seen()], [finds.up, finds.found_ids()]]:
		for id: String in (pair[0] as Dictionary):
			var n: Variant = (pair[0] as Dictionary)[id]
			if (pair[1] as Array).has(id) or not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree():
				continue
			var d := _far((n as Node3D).global_position)
			if d < reach:
				reach = d
				best = (n as Node3D).global_position
	return best


func _twinkle(delta: float) -> void:
	_twinkle_t -= delta
	if _twinkle_t > 0.0 or player == null:
		return
	_twinkle_t = 1.1
	if Cinematic.is_playing() or ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
		return
	var at := to_find()
	if at == Vector3.INF:
		return
	for i in 4:
		var s := Sprite3D.new()
		s.texture = GroundCueScript.picture(&"star")
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.modulate = TWINKLE
		# (Its rays are hairlines: at one meter it was lost beside the rainbow trail, on film. So a big one, on a soft gold glow.)
		s.pixel_size = randf_range(1.7, 2.3) / float(GroundCueScript.SIZE)
		s.render_priority = 1
		var glow := Sprite3D.new()
		glow.texture = GroundCueScript.picture(&"puff")
		glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		glow.shaded = false
		glow.modulate = Color(TWINKLE, 0.75)
		glow.pixel_size = 0.55 / float(GroundCueScript.SIZE)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(glow)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		s.global_position = at + Vector3(randf_range(-0.9, 0.9), randf_range(0.8, 2.3), randf_range(-0.9, 0.9))
		s.scale = Vector3.ONE * 0.01
		var tw := s.create_tween()
		tw.tween_interval(i * 0.22)
		tw.tween_property(s, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.3)
		tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(s.queue_free)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null:
		return
	for id: String in AT:
		var at := _spot(id)
		var near := _far(at) < NEAR
		if near and not _nodes.has(id):
			_stand(id, at)
		elif not near and _nodes.has(id) and _far(at) > NEAR + 12.0 and not _busy.has(id):
			if is_instance_valid(_nodes[id]):
				(_nodes[id] as Node3D).queue_free()
			_nodes.erase(id)
			if id == "sprite":
				_swarm.clear()
	_gnome(day)
	finds.tick(phase, day)


## (The door is on the nearest tree to its place.)
func _spot(id: String) -> Vector3:
	return _g(AT[id])


func _stand(id: String, at: Vector3) -> void:
	var hold := Node3D.new()
	add_child(hold)
	hold.global_position = at
	_nodes[id] = hold
	# (hud.gd: the E card keeps off it.)
	if id in ["door", "rock", "sprite", "gnome", "ball", "pins"] or more.has(id):
		hold.add_to_group(&"small_thing")
	if more.has(id):
		more.stand(id, hold)
	match id:
		"door":
			var rnl: Object = ranch.get("rnl_world")
			var tree: Vector3 = rnl.call("tree_near", at, 14.0) if rnl != null else Vector3.INF
			var home := _g(Vector2(-66.0, 14.0))
			if tree != Vector3.INF:
				var way := (home - tree) * Vector3(1, 0, 1)
				hold.global_position = _g(Vector2(tree.x, tree.z) + Vector2(way.x, way.z).normalized() * 0.62)
				# (Against the bark, its back a little in it.)
				var face: Vector3 = rnl.call("bark_face", tree, way, 0.45 + hold.global_position.y - tree.y)
				if face != Vector3.INF:
					hold.global_position = _g(Vector2(face.x, face.z))
			hold.rotation.y = atan2(home.x - hold.global_position.x, home.z - hold.global_position.z)
			hold.add_child(GameProps.make(&"odd_door"))
			_on_its_tree(rnl, tree, hold)
		"ball":
			var rnl2: Object = ranch.get("rnl_world")
			var trunk: Vector3 = rnl2.call("tree_near", at, 14.0) if rnl2 != null else Vector3.INF
			if trunk != Vector3.INF:
				var to_town := _open_side(trunk, (Vector3(-3, 0, -13) - trunk) * Vector3(1, 0, 1))
				hold.rotation.y = atan2(to_town.x, to_town.z)
				hold.global_position = _bark(trunk, to_town.normalized())
			var hole := GameProps.make(&"odd_ball_note")
			hold.add_child(hole)
			hole.position.y = 1.0
			_on_its_tree(rnl2, trunk, hold)
		"cloud":
			_cloud_up(hold)
		"pins":
			hold.rotation.y = PINS_YAW
			var end := _g(Vector2(at.x, at.z) - Vector2(sin(PINS_YAW), cos(PINS_YAW)) * 7.4)
			hold.rotation.x = atan2(end.y - at.y, 7.4)
			hold.position.y += 0.05
			hold.add_child(GameProps.make(&"odd_lane"))
			_set_pins(hold)
		"muffin":
			var stone := GameProps.make(&"boulder")
			hold.add_child(stone)
			var m := GameProps.make(&"muffin")
			m.name = "Muffin"
			m.add_to_group(&"small_thing")
			hold.add_child(m)
			m.position.y = _top(stone)
			m.visible = int(_said.get("muffin", -9)) != _day
		"rock":
			hold.add_child(GameProps.make(&"maud_rock_b"))
		"sprite":
			_one_more(Vector3(0, 0.42, 0))
		"scope":
			var s := GameProps.make(&"odd_scope")
			s.name = "Scope"
			hold.add_child(s)
			(s.find_child("Scope*", true, false) as Node3D).position.y = -1.1


## A door, a hole: with the lens near, the tree they are on is not cut away behind them (RnlWorld.bark_stays).
func _on_its_tree(rnl: Object, tree: Vector3, hold: Node3D) -> void:
	if rnl != null and rnl.has_method("bark_stays"):
		rnl.call("bark_stays", tree, hold)
		GameProps.uncut(hold)


static func _top(n: Node3D) -> float:
	var top := 0.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (mi.transform * mi.get_aabb()).end.y)
	return top


# --- E ---------------------------------------------------------------------------------------------------

## Which of them you are at, "" for none.
func at_hand(p: Vector3) -> String:
	for g in _gnomes:
		if is_instance_valid(g) and not _busy.has("gnome") and g.global_position.distance_to(p) < REACH.gnome:
			return "gnome"
	for id: String in _nodes:
		if _busy.has(id) or not WORD.has(id) or not is_instance_valid(_nodes[id]):
			continue
		if more.has(id) and more.spent(id):
			continue
		var at: Vector3 = more.place(id, _nodes[id]) if more.has(id) else (_nodes[id] as Node3D).global_position
		if Vector2(at.x - p.x, at.z - p.z).length() < float(REACH[id]):
			if id == "muffin" and int(_said.get("muffin", -9)) == _day or id == "sprite" and _fed_day == _day \
					or id == "cloud" and _ate_day == _day or id == "ball" and _balls_day == _day:
				continue
			return id
	return ""


func offer(p: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	var id := at_hand(p)
	return WORD.get(id, "") if id != "" else finds.offer(p)


func use() -> bool:
	var id := at_hand(player.global_position)
	if Cinematic.is_playing():
		return false
	if id == "":
		return finds.use()
	match id:
		"door":
			_knock()
		"muffin":
			_eat()
		"sprite":
			_feed()
		"rock":
			_hello()
		"well":
			_wish()
		"gnome":
			_kick()
		"ball":
			_ball_emergency()
		"cloud":
			_bite()
		"pins":
			_bowl()
		_:
			more.use(id, _nodes[id])
	_found(id)
	return true


func _count(id: String) -> int:
	_said[id] = int(_said.get(id, 0)) + 1
	return int(_said[id]) - 1


func _snd(file: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/%s.wav" % file)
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


## Small things say it low down, not a pony's height above themselves.
func _say(hold: Node3D, text: String, secs: float) -> void:
	var low := Node3D.new()
	hold.add_child(low)
	low.position.y = -1.2
	BarkScript.pop(low, text, secs)
	# (Its own clock: it goes with whatever it hangs on.)
	var tw := low.create_tween()
	tw.tween_interval(secs + 1.0)
	tw.tween_callback(low.queue_free)


func _hold(id: String, secs: float) -> void:
	_busy[id] = true
	get_tree().create_timer(secs, false).timeout.connect(func() -> void: _busy.erase(id))


## Knock: it opens the width of a hoof, says so, and shuts.
func _knock() -> void:
	var hold := _nodes.door as Node3D
	var leaf := hold.find_child("Leaf*", true, false) as Node3D
	_hold("door", 3.4)
	_snd("heist/knock_1", hold.global_position, -4.0, 1.7)
	var says := DOOR_SAYS[_count("door") % DOOR_SAYS.size()]
	var tw := hold.create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(leaf, "rotation:y", -0.5, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func() -> void: _say(hold, says, 1.9))
	tw.tween_interval(1.7)
	tw.tween_property(leaf, "rotation:y", 0.0, 0.09)
	tw.tween_callback(func() -> void: _snd("strays/slam", hold.global_position, -14.0, 2.0))


## You eat it. It was hers. She has been in the air above it the whole time.
func _eat() -> void:
	var hold := _nodes.muffin as Node3D
	_said["muffin"] = _day
	(hold.get_node(^"Muffin") as Node3D).visible = false
	_snd("rainbow/boing", hold.global_position, -10.0, 1.5)
	var gone: Array = _story().call("get_var", "delivered_ids", [])
	if gone.has("derpyhooves") or not StageActorScript.may_stand(&"derpyhooves"):
		# (Nopony comes. There is a note under it.)
		_say(hold, "\"For later. - D.\"", 3.2)
		return
	_hold("muffin", 7.0)
	var side := (player.global_position - hold.global_position) * Vector3(1, 0, 1)
	var down := _g(Vector2(hold.global_position.x, hold.global_position.z) - Vector2(side.x, side.z).normalized() * 1.9)
	var her := StageActorScript.spawn(hold, &"derpyhooves", down + Vector3(0, 9.0, 0))
	her.face(player.global_position)
	her.express(&"oh", 0.0)
	var tw := her.create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(her, "global_position", down, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_snd("derpy/rump_thud", down, -4.0)
		her.clip(&"sit"))
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void: BarkScript.pop(her, "I was saving that.", 2.6, &"derpyhooves"))
	tw.tween_interval(3.0)
	tw.tween_callback(func() -> void: her.clip(&"hop"))
	tw.tween_property(her, "global_position", down + Vector3(0, 12.0, 0), 1.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(her.queue_free)


## One, two, four, eight. Then they have had enough, all at once.
func _feed() -> void:
	var hold := _nodes.sprite as Node3D
	_hold("sprite", 0.9)
	_swarm = _swarm.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for i in _swarm.size():
		var a := _swarm[i]
		_one_more(a.position)
		a.scale = Vector3(1.3, 0.75, 1.3)
		a.create_tween().tween_property(a, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_snd("rainbow/boing", hold.global_position, -6.0, 1.2 + 0.1 * log(_swarm.size()))
	if _swarm.size() < MOST:
		return
	_fed_day = _day
	_hold("sprite", 5.0)
	await get_tree().create_timer(1.2, false).timeout
	if not is_instance_valid(hold):
		return
	_snd("spike/creak", hold.global_position, 0.0, 0.5)
	_say(hold, "*burp*", 1.6)
	for i in _swarm.size():
		if not is_instance_valid(_swarm[i]):
			continue
		var a := _swarm[i]
		var out := Vector3(randf_range(-9, 9), randf_range(9, 15), randf_range(-9, 9))
		var tw := a.create_tween()
		tw.tween_interval(0.9 + 0.03 * i)
		tw.tween_property(a, "position", a.position + out, 1.6).set_ease(Tween.EASE_IN)
		tw.tween_callback(a.queue_free)
	_swarm.clear()


func _one_more(from: Vector3) -> void:
	var s := GameProps.make(&"odd_sprite")
	GameProps.tint(s, Color(COATS[_swarm.size() % COATS.size()]))
	(_nodes.sprite as Node3D).add_child(s)
	s.position = from
	var i := _swarm.size()
	# Round and round, each a little further out and up.
	var a := i * 2.4
	var r := 0.0 if i == 0 else 0.35 + 0.22 * sqrt(i)
	s.set_meta(&"at", Vector3(sin(a) * r, 0.42 + 0.09 * (i % 7), cos(a) * r))
	_swarm.append(s)


func _hello() -> void:
	var hold := _nodes.rock as Node3D
	var n := _count("rock")
	if n < ROCK_SAYS.size():
		_hold("rock", 1.6)
		if ROCK_SAYS[n] != "":
			var tw := hold.create_tween()
			tw.tween_interval(1.0)
			tw.tween_callback(_say.bind(hold, ROCK_SAYS[n], 2.4))
	else:
		_hold("rock", 2.6)
		var says: String = ["You come here often.", "I was a mountain once.", "Tell Maud I said nothing."][(n - ROCK_SAYS.size()) % 3]
		var tw := hold.create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(_say.bind(hold, says, 3.0))


## A bit down the well. A long way down there is a slot.
func _wish() -> void:
	var eco: Object = ranch.get("_economy")
	if not bool(eco.call("spend", 1)):
		return
	var hold: Variant = _nodes.well
	_hold("well", 5.0)
	var n := _count("well")
	var real: bool = ranch.call("homes_real")
	await get_tree().create_timer(2.6, false).timeout
	if not is_instance_valid(hold):
		return
	_snd("heist/jar_down", hold.global_position, -8.0, 1.5)
	await get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(hold):
		return
	if real:
		_say(hold, "Ow!", 2.0)
		return
	SceneSound.play(ranch, &"acres_tune", -12.0, 0.7)
	_say(hold, ["Thank you for your business.", "Your wish is important to us.", "All our wishers are happy now."][n % 3], 3.0)


# --- the show's own leftovers --------------------------------------------------------------------------------------

var _balls_day := -1
var _balls := 0
var _ate_day := -1
var _drops: MultiMeshInstance3D
var _bites := 0
var _cloud_at := Vector3.ZERO
var _rounds := 0


## The side of a trunk with the most room before it, `way`'s if they are much alike. (Toward town was into a rock, and the
## balls came out of it on the other side: 2026-12-26.)
static func _open_side(trunk: Vector3, way: Vector3) -> Vector3:
	var best := way.normalized()
	var most := -INF
	for k in 16:
		var d := Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0))
		var got := 0.2 * d.dot(way.normalized())
		for far: float in [1.8, 2.6, 3.6, 4.6]:
			got += minf(Ground.room(trunk.x + d.x * far, trunk.z + d.z * far), 1.5)
		if got > most:
			most = got
			best = d
	return best


## Where the bark is, on the side toward `way`.
func _bark(trunk: Vector3, way: Vector3) -> Vector3:
	var foot := _g(Vector2(trunk.x, trunk.z))
	var rnl: Object = ranch.get("rnl_world")
	var face: Vector3 = rnl.call("bark_face", trunk, way, 1.34 + foot.y - trunk.y)
	if face != Vector3.INF:
		return Vector3(face.x, foot.y, face.z)
	var ask := PhysicsRayQueryParameters3D.create(foot + way * 3.0 + Vector3(0, 1.3, 0), foot + Vector3(0, 1.3, 0), 0xFFFFFFFF)
	var hit := get_world_3d().direct_space_state.intersect_ray(ask)
	var out := way * 0.5
	if not hit.is_empty():
		out = (hit.position - foot) * Vector3(1, 0, 1)
	return foot + out


## One. Three. All of them.
func _ball_emergency() -> void:
	var hold := _nodes.ball as Node3D
	_balls = _balls % 3 + 1
	var many: int = [1, 3, 14][_balls - 1]
	_hold("ball", 1.2 + 0.12 * many)
	if _balls == 3:
		_balls_day = _day
	for i in many:
		var b := GameProps.make(&"odd_ball")
		add_child(b)
		var from := hold.global_transform * Vector3(0, 1.34, 0.1)
		b.global_position = from
		b.scale = Vector3.ONE * 0.6
		var way := hold.global_basis * Vector3(randf_range(-0.8, 0.8), 0, 1).normalized()
		var here := from
		var tw := b.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_callback(_snd.bind("rainbow/boing", from, -10.0, 1.1 + 0.05 * i))
		# Four hops, each lower than the last.
		for k in 4:
			if k == 1:
				# (Out from the tree, and then wherever there is nothing in the way.)
				way = Ground.way_out(here, way, 3.0, 0.3, get_world_3d().direct_space_state, _g)
			var to := here + way * (1.5 - 0.3 * k)
			to.y = _g(Vector2(to.x, to.z)).y + 0.22
			var a := here
			var high: float = [0.5, 0.75, 0.35, 0.12][k]
			tw.tween_method(func(q: float) -> void:
				b.global_position = a.lerp(to, q) + Vector3(0, high * 4.0 * q * (1.0 - q), 0)
				b.scale = Vector3.ONE * minf(1.0, b.scale.x + 0.05)
				b.rotation.x += 0.12, 0.0, 1.0, [0.5, 0.5, 0.36, 0.3][k])
			here = to
		tw.tween_interval(9.0)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(b.queue_free)
	_say(hold, ["\"In case of ball emergency.\"", "\"One for a friend.\"", "\"Oh no. It's a ball emergency.\""][_balls - 1], 2.8)


func _cloud_up(hold: Node3D) -> void:
	_bites = 0
	_cloud_at = hold.global_position
	if _ate_day == _day:
		return
	var c := GameProps.make(&"odd_cotton")
	c.name = "Cotton"
	hold.add_child(c)
	c.position.y = 2.15
	_drops = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var drop := BoxMesh.new()
	drop.size = Vector3(0.018, 0.16, 0.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("7a4a2c")
	drop.material = mat
	mm.mesh = drop
	mm.instance_count = 46
	_drops.multimesh = mm
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.custom_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 5, 4))
	hold.add_child(_drops)


## A bite, and it backs off. Three, and there is no cloud.
func _bite() -> void:
	var hold := _nodes.cloud as Node3D
	var c := hold.get_node_or_null(^"Cotton") as Node3D
	if c == null:
		return
	_hold("cloud", 1.7)
	var bit := c.find_child("Puff%d*" % _bites, true, false) as Node3D
	_bites += 1
	_snd("improve/gulp", c.global_position, -4.0, 1.4)
	if bit != null:
		bit.create_tween().tween_property(bit, "scale", Vector3.ONE * 0.01, 0.2)
	if _bites >= 3:
		_ate_day = _day
		_drops.visible = false
		_say(hold, "*hic*", 2.2)
		return
	_say(hold, ["Hey!", "That was my GOOD side."][_bites - 1], 1.8)
	var away := (hold.global_position - player.global_position) * Vector3(1, 0, 1)
	var to := _cloud_at + (away.normalized() if away.length() > 0.1 else Vector3.RIGHT) * 3.0
	to = _g(Vector2(to.x, to.z))
	hold.create_tween().tween_property(hold, "global_position", to, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _rain() -> void:
	if not is_instance_valid(_drops) or not _drops.visible:
		return
	for i in _drops.multimesh.instance_count:
		var k := fposmod(_t * 1.3 + i * 0.618, 1.0)
		var a := i * 2.4
		var q := 0.75 * sqrt(fposmod(i * 0.37, 1.0))
		_drops.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sin(a) * q, 1.95 * (1.0 - k), cos(a) * q * 0.55)))


const PINS_YAW := 0.6


## The third of them, from the front, is not like the others.
func _set_pins(hold: Node3D) -> void:
	var old := hold.get_node_or_null(^"Pins")
	if old != null:
		old.name = "Old"
		old.queue_free()
	var pins := Node3D.new()
	pins.name = "Pins"
	hold.add_child(pins)
	for row in 4:
		for i in row + 1:
			var sun := row == 2 and i == 1
			var n := GameProps.make(&"odd_pin_sun" if sun else &"odd_pin")
			n.name = "Sun" if sun else "Pin%d%d" % [row, i]
			pins.add_child(n)
			n.position = Vector3((i - row * 0.5) * 0.34, 0.06, -6.1 - 0.3 * row)
	var ball := GameProps.make(&"odd_bowl")
	ball.name = "Bowl"
	pins.add_child(ball)
	ball.position = Vector3(0.5, 0.27, -0.2)


## Nine. Then, one. Then none, and it is behind you.
func _bowl() -> void:
	var hold := _nodes.pins as Node3D
	var pins := hold.get_node(^"Pins") as Node3D
	var ball := pins.get_node(^"Bowl") as Node3D
	var sun := pins.get_node(^"Sun") as Node3D
	var turn := _rounds % 3
	_rounds += 1
	_hold("pins", 6.2 if turn != 1 else 4.4)
	_snd("improve/roll", ball.global_position, -4.0, 1.3)
	var tw := ball.create_tween()
	tw.tween_property(ball, "position", Vector3(0, 0.27, -0.9), 0.35)
	tw.parallel().tween_property(ball, "rotation:x", -3.0, 0.35)
	tw.tween_property(ball, "position:z", -6.0, 1.15)
	tw.parallel().tween_property(ball, "rotation:x", -26.0, 1.15)
	tw.tween_callback(func() -> void:
		_snd("improve/crash", ball.global_position, -4.0, 1.7)
		if turn == 1:
			# There is only the one left, and the ball has had enough of it.
			_snd("improve/bong", ball.global_position, -4.0, 1.6)
			var back := ball.create_tween()
			back.tween_property(ball, "position:z", 0.6, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			return
		for n: Node3D in pins.get_children():
			if n == ball or n == sun and turn == 0:
				continue
			if n == sun:
				n.visible = false
				continue
			var from := n.position
			var out := Vector3(from.x * 3.0 + randf_range(-0.6, 0.6), 0, randf_range(-1.8, -0.5))
			var spin := Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
			var fly := n.create_tween()
			fly.tween_method(func(q: float) -> void:
				n.position = from + out * q + Vector3(0, 1.5 * 4.0 * q * (1.0 - q) * 0.6 - 0.03 * q, 0)
				n.rotation = Vector3(spin.x * q, 0, spin.z * q) if q < 1.0 else Vector3(PI * 0.5, 0, spin.z), 0.0, 1.0, 0.75)
		var on := ball.create_tween()
		on.tween_property(ball, "position", Vector3(0, -0.4, -8.6), 0.5))
	match turn:
		0:
			tw.tween_interval(0.5)
			tw.tween_callback(func() -> void:
				var wob := sun.create_tween()
				for k in 5:
					wob.tween_property(sun, "rotation:z", (0.3 - 0.06 * k) * (1.0 if k % 2 else -1.0), 0.16)
				wob.tween_property(sun, "rotation:z", 0.0, 0.1))
			tw.tween_interval(1.4)
			tw.tween_callback(func() -> void: _say(hold, "Nine.", 1.8))
			tw.tween_interval(2.0)
			tw.tween_callback(func() -> void: _only_the_sun(hold))
		1:
			tw.tween_interval(1.6)
			tw.tween_callback(func() -> void: _say(hold, "...", 1.6))
		2:
			tw.tween_interval(0.9)
			tw.tween_callback(func() -> void:
				_say(hold, "Strike!", 1.8)
				# It is standing where you were standing.
				var here := GameProps.make(&"odd_pin_sun")
				add_child(here)
				var way := (player.global_position - hold.global_position) * Vector3(1, 0, 1)
				var spot := player.global_position + (way.normalized() if way.length() > 0.2 else hold.global_basis.z) * 1.5
				here.global_position = _g(Vector2(spot.x, spot.z))
				here.scale = Vector3.ONE * 1.3
				var to := player.global_position - here.global_position
				here.rotation.y = atan2(to.x, to.z)
				var bye := here.create_tween()
				bye.tween_interval(40.0)
				bye.tween_callback(here.queue_free))
			tw.tween_interval(3.0)
			tw.tween_callback(func() -> void: _set_pins(hold))


func _only_the_sun(hold: Node3D) -> void:
	_set_pins(hold)
	for n: Node in hold.get_node(^"Pins").get_children():
		if String(n.name).begins_with("Pin"):
			(n as Node3D).visible = false


# --- the doll (the names in here still say gnome) --------------------------------------------------------------------------------------------------

## Which stop he is at `days` after he set out: the road, your doorstep, your roof.
static func stop(days: int) -> int:
	return clampi(days, 0, ROAD.size() + 1)


func _gnome(day: int) -> void:
	if day < 1 or _busy.has("gnome"):
		return
	var set_out := int(_story().call("get_var", "odd_gnome_day", -1))
	if set_out < 0:
		set_out = day
		_story().call("set_var", "odd_gnome_day", day)
	if day < set_out:
		return
	var to := stop(day - set_out)
	if to == _gnome_stop:
		return
	# Never while you look.
	var where := _stop_at(to)
	if where == Vector3.INF or _watched(where):
		return
	for g in _gnomes:
		if is_instance_valid(g) and _watched(g.global_position):
			return
	_clear_gnomes()
	_gnome_stop = to
	var n := clampi(int(_story().call("get_var", "odd_gnomes", 1)), 1, 5)
	for i in n:
		var g := GameProps.make(&"odd_smarty")
		add_child(g)
		_gnomes.append(g)
		var off := Vector3(0.55 * (ceili(i / 2.0) * (1 if i % 2 else -1)), 0, 0.12 * (i % 2))
		g.global_position = where + off if to > ROAD.size() else _g(Vector2(where.x + off.x, where.z + off.z))
		var look := _house_front()
		var way := (player.global_position if to > ROAD.size() else look) - g.global_position
		g.rotation.y = atan2(way.x, way.z)


func _clear_gnomes() -> void:
	for g in _gnomes:
		if is_instance_valid(g):
			g.queue_free()
	_gnomes.clear()


func _house() -> Node3D:
	return ranch.get_node(^"Buildings/Farmhouse") as Node3D


func _house_front() -> Vector3:
	return _house().to_global(Vector3(0, 1.2, 0))


func _stop_at(i: int) -> Vector3:
	if i < ROAD.size():
		return _g(ROAD[i])
	var b := _house() as Building
	if i == ROAD.size():
		var p := b.to_global(Vector3(1.7, 0, b.apron_foot_z() + 0.5))
		return _g(Vector2(p.x, p.z))
	var top := b.global_position + b.global_basis.z * 1.2
	var ask := PhysicsRayQueryParameters3D.create(top + Vector3(0, 30, 0), top, 0xFFFFFFFF)
	# (Not the tree over it: the roof.)
	for k in 6:
		var hit := get_world_3d().direct_space_state.intersect_ray(ask)
		if hit.is_empty():
			break
		if hit.collider == b or b.is_ancestor_of(hit.collider):
			return hit.position
		ask.exclude = ask.exclude + [hit.rid]
	return Vector3.INF


func _watched(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(p) < 70.0 and cam.is_position_in_frustum(p + Vector3(0, 0.4, 0))


## Over the hills. She is back in two days, and there is one more of her.
func _kick() -> void:
	_busy["gnome"] = true
	var n := clampi(int(_story().call("get_var", "odd_gnomes", 1)) + 1, 1, 5)
	_story().call("set_var", "odd_gnomes", n)
	_story().call("set_var", "odd_gnome_day", _day + 2)
	_snd("heist/kick", player.global_position, 0.0)
	var way := -player.global_basis.z
	for i in _gnomes.size():
		if not is_instance_valid(_gnomes[i]):
			continue
		var g := _gnomes[i]
		var from := g.global_position
		var to := ((from - player.global_position) * Vector3(1, 0, 1)).normalized()
		if to == Vector3.ZERO:
			to = way
		var tw := g.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_method(func(k: float) -> void:
			g.global_position = from + to * 60.0 * k + Vector3(0, 40.0 * k - 8.0 * k * k, 0)
			g.rotation = Vector3(11.0 * k, g.rotation.y, 7.0 * k), 0.0, 1.0, 1.7)
		tw.tween_callback(g.queue_free)
	_gnomes.clear()
	_gnome_stop = -1
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void: _busy.erase("gnome"))


# --- every frame --------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	more.tick(delta, _nodes)
	_twinkle(delta)
	if _nodes.has("sprite") and is_instance_valid(_nodes.sprite):
		for i in _swarm.size():
			if not is_instance_valid(_swarm[i]):
				continue
			var s := _swarm[i]
			if _fed_day == _day:
				break
			var at: Vector3 = s.get_meta(&"at")
			s.position = s.position.lerp(at + Vector3(0, 0.07 * sin(_t * 3.0 + i), 0), 1.0 - exp(-delta * 4.0))
			var to := player.global_position - s.global_position
			s.global_rotation.y = lerp_angle(s.global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 6.0))
			for w: Node in s.find_children("Wing*", "Node3D", true, false):
				(w as Node3D).rotation.z = 0.5 * sin(_t * 38.0 + i) * (1.0 if String(w.name).begins_with("WingR") else -1.0)
	if _nodes.has("cloud") and is_instance_valid(_nodes.cloud):
		_rain()
		var c := (_nodes.cloud as Node3D).get_node_or_null(^"Cotton") as Node3D
		if c != null:
			c.position.y = 2.15 + 0.08 * sin(_t * 1.7)
	if _nodes.has("scope") and is_instance_valid(_nodes.scope):
		_look_out(delta)


## It comes up when nopony is near, looks about, sees you, and goes down again.
func _look_out(delta: float) -> void:
	var s := (_nodes.scope as Node3D).get_node(^"Scope") as Node3D
	var pipe := s.find_child("Scope*", true, false) as Node3D
	var lid := s.find_child("Lid*", true, false) as Node3D
	var far := _far(s.global_position)
	_scope_gone = maxf(0.0, _scope_gone - delta)
	var want := 1.0 if far > 5.0 and _scope_gone <= 0.0 else 0.0
	if want == 0.0 and _scope_up > 0.9 and far <= 5.0 and _scope_gone <= 0.0:
		_scope_gone = 14.0
		_say(_nodes.scope, "...", 1.2)
		_snd("strays/slam", s.global_position, -12.0, 1.8)
		_found("scope")
	_scope_up = move_toward(_scope_up, want, delta * (0.5 if want > 0.0 else 3.0))
	pipe.position.y = lerpf(-1.1, 0.0, _scope_up)
	lid.rotation.x = -1.7 * minf(1.0, _scope_up * 4.0)
	if far < 13.0:
		var to := player.global_position - pipe.global_position
		pipe.global_rotation.y = lerp_angle(pipe.global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 5.0))
	else:
		pipe.rotation.y += delta * 0.6 * signf(sin(_t * 0.7))
