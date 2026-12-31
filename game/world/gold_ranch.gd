extends Node3D
## WHAT THE BITS BUY (docs/REVEAL.md, the Steward's route): gold paint.
##
## The morning after the first pony you send for the Mayor there is a present on your lawn: a bucket, a
## brush, a bow. Take it (E) and whatever you stand by can be gold, for a price, and each thing costs more
## than the last. It is laid on over the gray and never fades (shaders/gild.gdshader). Nothing says that
## the valley was prettier before.
## The last two are not on any ranch: a statue of you, five times your size, and, since it has got so dark
## out, a sun.
##
## In the story: var gold_has (what is gilded, in order), flag gold_seen.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const HAS := "gold_has"
const SEEN := "gold_seen"
const RISE := 2.6
## In no order but the price: whatever is next costs the next of these.
const PRICES: Array[int] = [250, 500, 900, 1400, 2000, 2800, 4000, 6000]
const THINGS := {
	"mailbox": "the mailbox", "farmhouse": "the house", "market": "the Market", "barn": "the barn", "depot": "Sunny Acres",
	"fences": "the pens", "statue": "a statue of me", "sun": "a sun",
}
## What Spike has to say of it. He says it once.
const SPIKE := {
	"mailbox": "It's... shiny.", "farmhouse": "My room tastes funny now.", "market": "They can't get the door open.",
	"barn": "The hay's gold. The HAY.", "depot": "She sent a thank-you card.", "fences": "They can see themselves in it.",
	"statue": "It's looking at me.", "sun": "It doesn't go down, does it.",
}
## The statue and the sun only once the rest shines.
const GOLD := Color(1.0, 0.70, 0.16)
const LAST: Array[String] = ["statue", "sun"]
const BUCKET := Vector3(-80.0, 0.0, -20.0)
const STATUE := Vector3(-72.0, 0.0, -14.0)
const SUN := Vector3(-84.0, 34.0, -36.0)

var ranch: Node3D
var player: CharacterBody3D
var held := false
var _bucket: Node3D
var _mats: Array[ShaderMaterial] = []
var _done: Array = []
var _statue: Node3D
var _sun: Node3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "GoldRanch"
	ranch = ranch_
	player = player_


func _story() -> Object:
	return ranch.call("get_story")


func on() -> bool:
	return _story() != null and str(_story().call("get_var", "reveal_route", "")) == "steward" and int(_story().call("get_var", "gray_sent", 0)) > 0


func has() -> Array:
	return _story().call("get_var", HAS, [])


static func price_after(n: int) -> int:
	return PRICES[mini(n, PRICES.size() - 1)]


## Can `id` be had when `got` are?
static func open_now(id: String, got: Array) -> bool:
	if got.has(id):
		return false
	if not LAST.has(id):
		return true
	var rest := THINGS.keys().filter(func(k: String) -> bool: return not LAST.has(k) and not got.has(k))
	return rest.is_empty() and (id != "sun" or got.has("statue"))


func tick(phase: int) -> void:
	if not on():
		return
	for id: String in has():
		if not _done.has(id):
			_gild(id, false)
	# It comes in the morning, like everything of hers.
	if _bucket == null and has().size() < THINGS.size() and (phase < 2 or bool(_story().call("has_flag", SEEN))) and bool(ranch.call("scene_free")):
		_bucket = GameProps.make(&"gold_bucket")
		add_child(_bucket)
		_bucket.global_position = ranch.call("_ground_point", BUCKET)
		_bucket.rotation.y = 0.5
		_paint(_bucket, 1000.0)


## Where the trail goes until you have found it.
func lead() -> Node3D:
	return _bucket if _bucket != null and not held and not bool(_story().call("has_flag", SEEN)) else null


func _where(id: String) -> Vector3:
	match id:
		"fences":
			var best := Vector3.INF
			for s: Node3D in ranch.call("_plot_slots"):
				if s.call("get_built") != null and (best == Vector3.INF or _flat(s.global_position) < _flat(best)):
					best = s.global_position
			return best
		"statue":
			return STATUE
		"sun":
			return SUN * Vector3(1, 0, 1)
	var n := ranch.get_node_or_null("Buildings/" + id.capitalize()) as Node3D
	return n.global_position if n != null else Vector3.INF


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


## What you stand by that is not gold yet.
func _near() -> String:
	var got := has()
	var best := ""
	var d := 9.0
	for id: String in THINGS:
		if not open_now(id, got):
			continue
		var p := _where(id)
		if p != Vector3.INF and _flat(p) < d - (3.5 if id == "mailbox" else 0.0):
			d = _flat(p)
			best = id
	return best


func offer(_p: Vector3) -> String:
	if not on() or Cinematic.is_playing():
		return ""
	if not held:
		return "take the paint" if _bucket != null and _flat(_bucket.global_position) < 2.2 else ""
	var id := _near()
	if id == "":
		return "put the paint down"
	var cost := price_after(has().size())
	return ("gild %s: %d bits" if int(ranch.call("_current_bits")) >= cost else "%s in gold: %d bits") % [THINGS[id], cost]


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if not held:
		held = true
		_story().call("set_flag", SEEN)
		_bucket.reparent(player)
		_bucket.position = Vector3(0.62, 0.55, 0.1)
		_bucket.scale = Vector3.ONE * 0.8
		SceneSound.play(ranch, &"pop_up", -8.0)
		return true
	var id := _near()
	if id == "":
		_down()
		return true
	var cost := price_after(has().size())
	if not bool((ranch.get("_economy") as Object).call("spend", cost)):
		ranch.call("_toast", "%d bits. Somepony could go up." % cost)
		return true
	var got := has().duplicate()
	got.append(id)
	_story().call("set_var", HAS, got)
	_gild(id, true)
	SceneSound.play(ranch, &"fanfare", -4.0)
	get_tree().create_timer(RISE + 0.6, false).timeout.connect(_spike_says.bind(id))
	if got.size() >= THINGS.size():
		_bucket.queue_free()
		_bucket = null
		held = false
	return true


func _down() -> void:
	held = false
	_bucket.reparent(self)
	_bucket.scale = Vector3.ONE
	_bucket.rotation = Vector3(0, player.rotation.y, 0)
	_bucket.global_position = ranch.call("_ground_point", player.global_position + Vector3(0.9, 0, 0.3))


func _spike_says(id: String) -> void:
	var s := Alive.or_null(ranch.get("spike")) as Node3D
	if s != null and is_instance_valid(s) and s.is_visible_in_tree() and _flat(s.global_position) < 40.0:
		BarkScript.pop(s, SPIKE[id], 3.0, &"spike")
	else:
		Cinematic.shared(get_tree()).line(SPIKE[id], &"spike")
		BarkScript.narrate(ranch, &"spike", SPIKE[id])


# --- the gold itself ------------------------------------------------------------------------------------

func _paint(root: Node3D, up_to: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/gild.gdshader")
	m.set_shader_parameter(&"up_to", up_to)
	# After every part of what it lies on: they are drawn in the same pass (gild.gdshader).
	m.render_priority = 1
	var all: Array[Node] = root.find_children("*", "GeometryInstance3D", true, false)
	# (find_children leaves out the one it starts from: a pen's rails are its own children.)
	if root is GeometryInstance3D:
		all.append(root)
	for g: GeometryInstance3D in all:
		if g is MeshInstance3D or g is MultiMeshInstance3D:
			g.material_overlay = m
	return m


func _gild(id: String, slowly: bool) -> void:
	_done.append(id)
	var roots: Array[Node3D] = []
	match id:
		"fences":
			for s: Node3D in ranch.call("_plot_slots"):
				var pen := s.call("get_built") as Node3D
				if pen != null:
					# Not the ponies in it.
					for g in pen.get_children():
						if g is Node3D and not g is CharacterBody3D:
							roots.append(g)
		"statue":
			_statue = _make_statue()
			roots.append(_statue.get_child(0))
		"sun":
			_sun = GameProps.make(&"gold_sun")
			add_child(_sun)
			_sun.global_position = SUN
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.82, 0.4)
			l.light_energy = 2.4
			l.omni_range = 60.0
			_sun.add_child(l)
			roots.append(_sun)
		_:
			var n := ranch.get_node_or_null("Buildings/" + id.capitalize()) as Node3D
			if n != null:
				roots.append(n)
	for r in roots:
		var foot := r.global_position.y - 1.0
		var m := _paint(r, foot if slowly else 1000.0)
		if slowly:
			var tw := create_tween()
			tw.tween_method(func(y: float) -> void: m.set_shader_parameter(&"up_to", y), foot, foot + 16.0, RISE)
			tw.tween_callback(func() -> void: m.set_shader_parameter(&"up_to", 1000.0))


## You, as you stand now, five times over, on a plinth.
func _make_statue() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var foot := GameProps.make(&"statue_plinth")
	foot.scale = Vector3.ONE * 2.2
	root.add_child(foot)
	var you := (player.get_node(^"Visuals") as Node3D).duplicate(0) as Node3D
	root.add_child(you)
	you.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 4.0), Vector3(0, 1.6, 0))
	for a: AnimationPlayer in you.find_children("*", "AnimationPlayer", true, false):
		a.pause()
	# HER FACE IN GOLD: paint laid over all of her ran her eyes, lashes and mouth into one yellow smear. She is cut
	# out of it instead, as the marble ones are (decor_layer.gd), her mane and her eyes a tone down.
	for mi: MeshInstance3D in you.find_children("*", "MeshInstance3D", true, false):
		DecorLayer.carve(mi, GOLD)
	root.global_position = ranch.call("_ground_point", STATUE)
	root.rotation.y = PI * 0.75
	return root
