extends Node3D
## AT HOME THEY ARE THEMSELVES (owner's plan 2026-12-26: "caught ponies do more at the ranch"). A pony in your pen walked about,
## ate, and at best said a line. Now, while you are near by day, one or two in a pen go to their own spot and do the thing you know
## them for, with their own thing, for a quarter of a minute; then it is put away and it is somepony else's turn. Friends in one pen
## do theirs together. Nothing to press, nothing to win, and a pony who is wanted (lifted, led out, talked to) just stops.
## What each does is out of the show: Lyra sits on a bench like nopony else ("Dragonshy"), beside Bon Bon; Dash naps on a cloud;
## Berry Punch stomps grapes ("On Your Marks"); Soarin has his pie ("The Best Night Ever"); Maud has
## Boulder; Pokey Pierce pops balloons with his horn ("Call of the Cutie"); Night Light has his bingo ("Once Upon a Zeppelin"); Mane Allgood
## watches wild things ("The Last Crusade"); Caramel has lost something again ("Winter Wrap Up": the grass seed); Limestone guards her boulder ("Hearthbreakers").
## (Each looked up on mlp.fandom.com, 2026-12-27.)

const GameProps := preload("res://world/game_props.gd")
const ReaderScript := preload("res://systems/reader.gd")
const Critters := preload("res://encounters/critters.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const Cello := preload("res://world/cello_play.gd")
const ChairSit := preload("res://world/chair_sit.gd")

## Seen from this far off, and gone when you are.
const NEAR := 24.0
const FAR := 34.0
const LASTS := 17.0
const REST := 9.0
## So many at a time: in one pen, and in all of them.
const IN_ONE := 2
const IN_ALL := 4
## The walk to her spot, before she gives it up for now.
const PATIENCE := 7.0

## id -> what: [prop, where it is from her (she looks along -Z), its scale, how she stands, what goes on, how far she is lifted, its turn]
const OF := {
	&"twilight": [&"open_book", Vector3(0, 0.5, -1.12), 0.95, &"lie", "held", 0.0, 0.0],
	&"moondancer": [&"open_book", Vector3(0, 0.5, -1.12), 0.95, &"lie", "held", 0.0, 0.0],
	&"rainbowdash": [&"nap_cloud", Vector3(0, 0.72, 0.0), 0.72, &"sleep", "drift", 1.05, 90.0],
	&"scootaloo": [&"scooter", Vector3(0.75, 0, -0.2), 1.0, &"look", "none", 0.0, 0.0],
	&"applejack": [&"apple", Vector3(0, 1.35, -1.15), 0.9, &"idle", "juggle", 0.0, 0.0],
	&"applebloom": [&"cmc_hammer", Vector3(0, 0.7, -0.74), 1.0, &"idle", "knock", 0.0, 0.0],
	&"pinkiepie": [&"balloon", Vector3(0, 1.4, -0.95), 0.9, &"idle", "blow", 0.0, 0.0],
	&"pokeypierce": [&"balloon", Vector3(0, 2.0, -1.15), 0.75, &"idle", "pop", 0.0, 0.0],
	&"rarity": [&"chaise", Vector3(0, 0, 0.0), 0.85, &"lie", "sigh", 0.36, 0.0],
	&"cocopommel": [&"rr_spool", Vector3(0.1, 0, -0.95), 0.6, &"lie", "spin", 0.0, 0.0],
	&"fluttershy": [&"", Vector3(0, 0, -1.0), 1.0, &"lie", "bunny", 0.0, 0.0],
	&"maudpie": [&"maud_boulder", Vector3(0, 0, -0.95), 0.75, &"lie", "none", 0.0, 20.0],
	&"limestonepie": [&"holders_boulder", Vector3(-1.25, 0, 0.25), 0.5, &"idle", "guard", 0.0, 0.0],
	&"marblepie": [&"rock_a", Vector3(0, 0, -0.9), 0.7, &"lie", "none", 0.0, 0.0],
	&"octavia": [&"", Vector3.ZERO, 1.0, &"idle", "cello", 0.0, 0.0],
	&"vinylscratch": [&"dj_desk", Vector3(0, 0, -0.95), 0.62, &"idle", "beat", 0.0, 180.0],
	&"lyra": [&"spa_bench", Vector3(0, 0, 0.0), 0.95, &"idle", "bench", 0.0, 0.0],
	&"bonbon": [&"sprinkle_jar", Vector3(0, 0, -0.75), 1.1, &"lie", "none", 0.0, 0.0],
	&"derpyhooves": [&"muffin", Vector3(0, 0, -0.85), 1.7, &"lie", "eat", 0.0, 0.0],
	&"soarin": [&"pie", Vector3(0, 0, -0.95), 1.0, &"lie", "eat", 0.0, 0.0],
	&"trixie": [&"smoke_pot", Vector3(0.55, 0, -0.75), 0.6, &"idle", "show", 0.0, 0.0],
	&"starlightglimmer": [&"sg_kite", Vector3(0.3, 2.7, -0.7), 0.55, &"look", "drift", 0.0, 0.0],
	&"sunsetshimmer": [&"open_book", Vector3(0, 0.95, -1.2), 0.9, &"idle", "held", 0.0, 0.0],
	&"shiningarmor": [&"ga_helm", Vector3(0.75, 0.16, -0.55), 0.95, &"idle", "guard", 0.0, 0.0],
	&"nightlight": [&"score_page", Vector3(0, 1.4, -0.95), 0.8, &"idle", "bingo", 0.0, 180.0],
	&"drwhooves": [&"hourglass", Vector3(0, 0.75, -0.95), 0.75, &"look", "flip", 0.0, 0.0],
	&"minuette": [&"hourglass", Vector3(0, 0.95, -0.95), 0.55, &"idle", "held", 0.0, 0.0],
	&"berrypunch": [&"grape_tub", Vector3(0, 0, 0.0), 1.0, &"trot", "stomp", 0.28, 0.0],
	&"cheerilee": [&"chalkboard", Vector3(-1.15, 0, -0.35), 0.5, &"idle", "nod", 0.0, -60.0],
	&"carrottop": [&"carrot", Vector3(0.62, 0.08, -0.95), 0.8, &"idle", "tug", 0.0, 0.0],
	&"caramel": [&"basket", Vector3(0.5, 0, -0.75), 0.6, &"look", "lost", 0.0, 0.0],
	&"braeburn": [&"pie", Vector3(0, 0, -0.9), 1.0, &"idle", "rear", 0.0, 0.0],
	&"milkyway": [&"milk_bottle", Vector3(1.05, 0.33, -0.6), 0.42, &"lie", "none", 0.0, 0.0],
	&"redheart": [&"nurse_cart", Vector3(0, 0, -1.05), 0.55, &"idle", "nod", 0.0, 90.0],
	&"aloeblossom": [&"suds", Vector3(0, 0.12, -0.9), 0.7, &"lie", "suds", 0.0, 0.0],
	&"lotusblossom": [&"suds", Vector3(0, 0.12, -0.9), 0.7, &"lie", "suds", 0.0, 0.0],
	&"mane_allgood": [&"dragonfly", Vector3(0.75, 1.75, -1.75), 0.85, &"look", "flit", 0.0, 0.0],
	&"sweetiebelle": [&"md_mic", Vector3(0, 0, -0.7), 0.85, &"idle", "notes", 0.0, 180.0],
	&"spitfire": [&"hf_whistle", Vector3(0, 1.12, -1.08), 0.42, &"idle", "whistle", 0.0, 0.0],
	&"flitter": [&"ribbon_bow", Vector3(0, 0.75, -1.2), 0.75, &"look", "drift", 0.0, 0.0],
	&"cloudchaser": [&"raincloud", Vector3(0, 0.5, -1.2), 0.5, &"idle", "knock", 0.0, 0.0],
}
## Things that come out of the workshop white, for whoever uses them to color.
const COLORS := {&"twilight": Color("7a4fc4"), &"moondancer": Color("a8354f"), &"sunsetshimmer": Color("d8792c"), &"applejack": Color("e0342c"),
	&"carrottop": Color("ff8a24"), &"flitter": Color("f07ab4"), &"cocopommel": Color("8fd8e0"), &"starlightglimmer": Color("a66fd6")}
## Who does hers when the other does.
const PAIRS: Array[Array] = [[&"lyra", &"bonbon"], [&"vinylscratch", &"octavia"], [&"aloeblossom", &"lotusblossom"], [&"pinkiepie", &"maudpie"],
	[&"twilight", &"moondancer"], [&"rainbowdash", &"scootaloo"], [&"limestonepie", &"marblepie"], [&"spitfire", &"soarin"], [&"trixie", &"starlightglimmer"]]

var ranch: Node3D
var player: Node3D
## Those at it: {pony, pen, id, t, on, root, prop, ...}
var at_it: Array[Dictionary] = []
## Pony (instance id) -> when she may again.
var _again := {}
var _clock := 0.0
var _look := 0.0
var _phase := 0
## Pens where nothing of this begins just now: somepony there has something with another, or with you (world/pen_moments.gd).
var quiet: Array[Node3D] = []


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "PenHabits"
	ranch = ranch_
	player = player_
	if not is_in_group(&"pen_moments"):
		add_to_group(&"pen_moments")


## Is she at hers, or on her way to it?
func busy(p: Node3D) -> bool:
	return at_it.any(func(h: Dictionary) -> bool: return is_instance_valid(h.pony) and h.pony == p)


## Somepony is wanted (you said hi to her, or she is sent): she stops.
func let_go(p: Node3D) -> void:
	for h: Dictionary in at_it.duplicate():
		if is_instance_valid(h.pony) and h.pony == p:
			_end(h)


static func has(id: StringName) -> bool:
	return OF.has(id)


static func friend_of(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Array in PAIRS:
		if p.has(id):
			out.append(p[1] if p[0] == id else p[0])
	return out


func tick(phase: int, _day: int) -> void:
	_phase = phase


func _process(delta: float) -> void:
	_clock += delta
	for h: Dictionary in at_it.duplicate():
		_go(h, delta)
	_look -= delta
	if _look > 0.0 or player == null or not is_instance_valid(player):
		return
	_look = 0.7
	if _phase >= 3 or at_it.size() >= IN_ALL or Cinematic.is_playing():
		return
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen != null and pen.has_method("body_for") and _flat(pen.global_position, player.global_position) < NEAR:
			_somepony_in(pen)
			if at_it.size() >= IN_ALL:
				return


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _busy_in(pen: Node3D) -> int:
	return at_it.filter(func(h: Dictionary) -> bool: return h.pen == pen).size()


## Is she about, with nothing else to do?
func _idle(p: Node3D) -> bool:
	if p == null or not is_instance_valid(p) or not p.is_inside_tree() or not p.is_visible_in_tree():
		return false
	if bool(p.get(&"scene_hold")) or bool(p.get(&"posed")) or bool(p.call("is_held")) or bool(p.call("is_following")) or bool(p.call("is_leaving")):
		return false
	return not at_it.any(func(h: Dictionary) -> bool: return h.pony == p)


func _somepony_in(pen: Node3D) -> void:
	if _busy_in(pen) >= IN_ONE or quiet.has(pen):
		return
	var may: Array[Node3D] = []
	for inst: Variant in pen.call("ponies"):
		var p := pen.call("body_for", inst.uid) as Node3D
		if _idle(p) and p.call("get_data") != null and OF.has(StringName(p.call("get_data").id)) and float(_again.get(p.get_instance_id(), 0.0)) <= _clock:
			may.append(p)
	if may.is_empty():
		return
	# Whoever has waited longest.
	may.sort_custom(func(a: Node3D, b: Node3D) -> bool: return float(_again.get(a.get_instance_id(), 0.0)) < float(_again.get(b.get_instance_id(), 0.0)))
	var her := may[0]
	begin(her, pen)
	var friends := friend_of(StringName(her.call("get_data").id))
	for p in may.slice(1):
		if _busy_in(pen) < IN_ONE and friends.has(StringName(p.call("get_data").id)):
			begin(p, pen)


func begin(p: Node3D, pen: Node3D) -> void:
	var id := StringName(p.call("get_data").id)
	var spot: Vector3 = p.get(&"pen_patch")
	if spot == Vector3.INF:
		spot = p.global_position
	var h := {"pony": p, "pen": pen, "id": id, "t": 0.0, "on": false, "spot": spot, "tw": 0.0}
	at_it.append(h)
	if ResourceLoader.exists("res://assets/models/games/%s.glb" % OF[id][0]):
		ReaderScript.ask("res://assets/models/games/%s.glb" % OF[id][0])
	p.call("wander_to", spot)


func _go(h: Dictionary, delta: float) -> void:
	h.t += delta
	var p: Variant = h.pony
	if not is_instance_valid(p) or not is_instance_valid(h.pen) or not (p as Node).is_inside_tree():
		_end(h)
		return
	if bool(p.call("is_held")) or bool(p.call("is_following")) or bool(p.call("is_leaving")) or _phase >= 3 \
			or _flat(p.global_position, player.global_position) > FAR or not p.is_visible_in_tree():
		_end(h)
		return
	if not h.on:
		if _flat(p.global_position, h.spot) < 0.55 or h.t > PATIENCE and _flat(p.global_position, h.spot) < 1.1:
			var path := "res://assets/models/games/%s.glb" % OF[h.id][0]
			if OF[h.id][0] == &"" or ReaderScript.status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_settle(h)
		elif h.t > PATIENCE:
			# (Little ones take their time, or think of something else on the way: where she is will do, if it is not by the rails.)
			if _flat(p.global_position, (h.pen as Node3D).global_position) < 2.6:
				h.spot = p.global_position
			else:
				_end(h)
		return
	if h.t > LASTS:
		_end(h)
		return
	_act(h, delta)


## On her spot: she looks out over the rails, and out it comes.
func _settle(h: Dictionary) -> void:
	var p: Node3D = h.pony
	var row: Array = OF[h.id]
	h.on = true
	h.t = 0.0
	p.set(&"scene_hold", true)
	p.set(&"scene_pose", row[3] if row[3] != &"idle" else &"")
	var out: Vector3 = (p.global_position - (h.pen as Node3D).global_position) * Vector3(1, 0, 1)
	if out.length() < 0.6:
		out = (player.global_position - p.global_position) * Vector3(1, 0, 1)
	p.call("face", out)
	var root := Node3D.new()
	root.name = "Habit_%s" % h.id
	add_child(root)
	root.global_position = p.global_position
	root.rotation.y = atan2(-out.x, -out.z)
	h.root = root
	var vis := p.get(&"visuals") as Node3D
	h.vis = vis
	if vis != null:
		h.rest = vis.position.y
		if float(row[5]) > 0.0:
			vis.create_tween().tween_property(vis, "position:y", float(h.rest) + float(row[5]), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if row[0] != &"":
		var prop := GameProps.make(row[0])
		root.add_child(prop)
		prop.position = row[1]
		prop.rotation_degrees.y = row[6]
		h.size = float(row[2])
		if COLORS.has(h.id):
			GameProps.tint(prop, COLORS[h.id])
		prop.scale = Vector3.ONE * 0.01
		prop.create_tween().tween_property(prop, "scale", Vector3.ONE * h.size, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		h.prop = prop
	match String(row[4]):
		"held", "bingo":
			HornGlow.keep(p, root, [h.prop])
		"bunny":
			var b := Critters.bunny()
			root.add_child(b)
			b.position = row[1]
			b.rotation.y = PI
			h.prop = b
			h.size = 1.0
		"cello":
			var pair := Cello.props(root)
			var body := vis if vis != null else p
			h.cello = Cello.attach(body, root, pair[0], pair[1])
			if h.cello != null:
				h.cello.call("frame")
		"bench":
			if vis != null:
				h.sit = ChairSit.sit(vis, 0.58 * float(row[2]))
		"blow", "pop":
			GameProps.tint(h.prop, Color(0.98, 0.42, 0.66))


func _act(h: Dictionary, delta: float) -> void:
	var p: Node3D = h.pony
	var prop := h.get("prop") as Node3D
	var row: Array = OF[h.id]
	var at: Vector3 = row[1]
	var t: float = h.t
	h.tw = float(h.tw) - delta
	match String(row[4]):
		"held", "bingo":
			if row[4] == "bingo" and h.tw <= 0.0:
				h.tw = 5.5
				if t > 1.0:
					_do(p, row, &"hop")
					Critters.sparks(h.root, prop.global_position, 7, 0.7, int(t) + 2)
			prop.position = at + Vector3(0, sin(t * 1.7) * 0.05, 0)
			if row[0] == &"open_book":
				# Tipped up to her.
				prop.rotation.x = 0.95
				prop.rotation.y = 0.0
				if h.tw <= 0.0:
					h.tw = 4.5
					if t > 1.0:
						_do(p, row, &"nod")
				return
			prop.rotation.y = deg_to_rad(row[6]) + sin(t * 0.8) * 0.12
		"drift":
			prop.position = at + Vector3(sin(t * 0.7) * 0.05, sin(t * 1.1) * 0.05, 0)
			if row[5] > 0.0 and h.vis != null and t > 0.5:
				(h.vis as Node3D).position.y = float(h.rest) + float(row[5]) + sin(t * 1.1) * 0.05
		"juggle":
			var k := fmod(t, 0.9) / 0.9
			prop.position = at + Vector3(0, sin(k * PI) * 0.75, 0)
			prop.rotation.x = t * 4.0
		"knock":
			if h.tw <= 0.0:
				h.tw = 1.7
				_do(p, row, &"nod")
				var tw := prop.create_tween()
				tw.tween_property(prop, "rotation:x", -0.9, 0.18).set_ease(Tween.EASE_OUT)
				tw.tween_property(prop, "rotation:x", 0.0, 0.12).set_ease(Tween.EASE_IN)
		"blow":
			# Bigger, and bigger, and then she looks at what is left of it.
			var k := fmod(t, 5.6)
			if k < 4.2:
				prop.visible = true
				prop.scale = Vector3.ONE * float(h.size) * (0.25 + 0.42 * k + 0.03 * sin(k * 14.0))
				h.popped = false
			elif not bool(h.get("popped", false)):
				h.popped = true
				prop.hide()
				Critters.smoke(h.root, prop.global_position, 5, 0.1, Color(1.0, 0.7, 0.85))
				_do(p, row, &"startle")
				_sound(&"scoop_pop", p.global_position)
		"pop":
			# It comes down to him, and he puts his horn in it.
			var k := fmod(t, 3.2)
			if k < 1.9:
				h.popped = false
				prop.visible = true
				prop.scale = Vector3.ONE * float(h.size) * minf(1.0, k * 3.0)
				prop.position = at + Vector3(sin(t * 2.0) * 0.08, 0.55 * (1.0 - k / 1.9), 0)
				if k > 1.55 and not bool(h.get("nodded", false)):
					h.nodded = true
					_do(p, row, &"nod")
			elif not bool(h.get("popped", false)):
				h.popped = true
				h.nodded = false
				prop.hide()
				GameProps.tint(prop, [Color(0.98, 0.42, 0.66), Color(0.4, 0.68, 0.96), Color(1.0, 0.78, 0.28)][int(t) % 3])
				Critters.sparks(h.root, prop.global_position, 8, 0.8, int(t) + 4)
				_sound(&"scoop_pop", p.global_position)
		"flit":
			prop.position = at + Vector3(sin(t * 1.3) * 0.6, sin(t * 2.1) * 0.25, cos(t * 0.9) * 0.25)
			prop.rotation.y = t * 1.3
		"spin":
			prop.rotation.y = t * 3.0
		"flip":
			if h.tw <= 0.0:
				h.tw = 5.0
				prop.create_tween().tween_property(prop, "rotation:z", prop.rotation.z + PI, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		"bunny":
			var k := fmod(t, 1.1) / 0.45
			var a := floorf(t / 1.1) * 0.75
			var b := a + 0.75 * clampf(k, 0.0, 1.0)
			prop.position = Vector3(sin(b) * 1.05, absf(sin(clampf(k, 0.0, 1.0) * PI)) * 0.3, -cos(b) * 1.05)
			prop.rotation.y = -b - PI * 0.5
		"eat":
			if h.tw <= 0.0:
				h.tw = 2.4
				h.bites = int(h.get("bites", 0)) + 1
				if h.bites > 1:
					_do(p, row, &"nod")
					var left := 1.0 - 0.3 * float((h.bites - 1) % 4)
					prop.create_tween().tween_property(prop, "scale", Vector3.ONE * float(h.size) * maxf(left, 0.05), 0.2).set_delay(0.35)
		"stomp":
			if h.vis != null and t > 0.4:
				(h.vis as Node3D).position.y = float(h.rest) + float(row[5]) + absf(sin(t * 6.0)) * 0.12
				(h.vis as Node3D).scale.y = absf((h.vis as Node3D).scale.y)
			if h.tw <= 0.0:
				h.tw = 0.52
				_drop(h.root, Vector3(0, 0.75, 0), Color(0.55, 0.2, 0.62))
		"beat", "notes":
			if h.tw <= 0.0:
				h.tw = 0.9
				_do(p, row, &"nod")
				_note(h.root, at + Vector3(randf_range(-0.5, 0.5), 1.0, 0))
		"cello":
			if h.get("cello") != null and is_instance_valid(h.cello):
				h.cello.set("k", smoothstep(0.0, 1.0, t / 0.9) * smoothstep(0.0, 0.8, LASTS - t))
				h.cello.set("stroke", sin(t * 2.6))
				h.cello.set("sway", sin(t * 1.3))
				h.cello.set("shift", 0.5 + 0.4 * sin(t * 0.7))
				h.cello.call("frame")
			if h.tw <= 0.0 and t > 1.0:
				h.tw = 1.5
				_note(h.root, Vector3(randf_range(-0.4, 0.4), 2.0, -0.6))
		"show":
			if h.tw <= 0.0:
				h.tw = 3.4
				_do(p, row, &"rear")
				HornGlow.cast(p, 1.0)
				Critters.sparks(h.root, (h.root as Node3D).to_global(at + Vector3(0, 0.9, 0)), 9, 1.1, int(t * 10.0) + 3)
		"guard":
			if h.tw <= 0.0:
				h.tw = 4.5
				_do(p, row, &"shake")
		"nod":
			if h.tw <= 0.0:
				h.tw = 3.0
				_do(p, row, &"nod")
		"whistle":
			if h.tw <= 0.0:
				h.tw = 4.0
				_do(p, row, &"nod")
				_note(h.root, at + Vector3(0, 0.3, -0.1))
		"rear":
			if h.tw <= 0.0:
				h.tw = 5.0
				_do(p, row, &"rear")
		"tug":
			prop.rotation.z = sin(t * 9.0) * 0.14 * float(fmod(t, 2.4) < 1.5)
			prop.position.y = at.y + 0.05 * float(fmod(t, 2.4) < 1.5)
		"lost":
			if h.tw <= 0.0:
				h.tw = 3.4
				_do(p, row, &"shake")
				prop.create_tween().tween_property(prop, "rotation:x", -1.7 if prop.rotation.x > -0.5 else 0.0, 0.35).set_trans(Tween.TRANS_BACK)
		"suds":
			if h.tw <= 0.0:
				h.tw = 0.8
				_bubble(h.root, at + Vector3(randf_range(-0.4, 0.4), 0.4, randf_range(-0.2, 0.2)))
		"sigh":
			if h.tw <= 0.0:
				h.tw = 6.0
				if t > 1.0:
					_do(p, row, &"shake")


## (Lying down she stays lying: every one of these clips is done standing.)
func _do(p: Node3D, row: Array, clip: StringName) -> void:
	if not row[3] in [&"lie", &"sleep", &"sit", &"graze"]:
		p.call("play_action", clip)


func _end(h: Dictionary) -> void:
	at_it.erase(h)
	var p: Variant = h.pony
	if is_instance_valid(p):
		_again[(p as Node).get_instance_id()] = _clock + REST * (1.0 if h.on else 0.6)
		if h.on:
			p.set(&"scene_hold", false)
			p.set(&"scene_pose", &"")
			HornGlow.fade(p)
	if h.get("sit") != null and is_instance_valid(h.sit):
		h.sit.call("rise")
	if h.get("cello") != null and is_instance_valid(h.cello):
		h.cello.queue_free()
	if h.get("vis") != null and is_instance_valid(h.vis) and float(OF[h.id][5]) > 0.0:
		(h.vis as Node3D).create_tween().tween_property(h.vis, "position:y", float(h.rest), 0.25).set_trans(Tween.TRANS_QUAD)
	if h.get("root") != null and is_instance_valid(h.root):
		var root: Node3D = h.root
		var tw := root.create_tween()
		tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(root.queue_free)


func end_all() -> void:
	for h: Dictionary in at_it.duplicate():
		_end(h)


# --- small things in the air ------------------------------------------------------------------------------------------

func _float(n: Node3D, from: Vector3, up: float, secs: float, size: float) -> void:
	n.position = from
	n.scale = Vector3.ONE * 0.01
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3.ONE * size, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position", from + Vector3(randf_range(-0.3, 0.3), up, randf_range(-0.2, 0.2)), secs).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25).set_delay(secs - 0.25)
	tw.chain().tween_callback(n.queue_free)


func _note(root: Node3D, from: Vector3) -> void:
	var n := GameProps.make(&"note")
	GameProps.tint(n, [Color(0.72, 0.5, 0.92), Color(0.36, 0.72, 0.96), Color(1.0, 0.72, 0.3)][randi() % 3])
	root.add_child(n)
	_float(n, from, 0.9, 1.5, 0.35)


func _bubble(root: Node3D, from: Vector3) -> void:
	var n := GameProps.make(&"bubble")
	root.add_child(n)
	_float(n, from, 1.1, 1.8, randf_range(0.12, 0.24))


func _drop(root: Node3D, from: Vector3, c: Color) -> void:
	for i in 3:
		var n := GameProps.make(&"drop")
		GameProps.tint(n, c)
		root.add_child(n)
		var a := randf() * TAU
		n.position = from
		n.scale = Vector3.ONE * 0.3
		var to := from + Vector3(cos(a), 0, sin(a)) * 0.95
		var tw := n.create_tween()
		tw.tween_property(n, "position", from.lerp(to, 0.5) + Vector3(0, 0.45, 0), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n, "position", to - Vector3(0, 0.6, 0), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(n.queue_free)


func _sound(id: StringName, at: Vector3) -> void:
	var so := get_node_or_null(^"/root/Sound")
	if so != null and so.has_method("play_at"):
		so.call("play_at", id, at)
