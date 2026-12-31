extends Node3D
## THE HAY, at the corner of the corral: a tower of bales a good deal higher than it is wide.
## (mlp.fandom.com, "Appleoosa's Most Wanted", gallery 36 and 69 to 77, looked at 2026-12-30: hay stacked to the sky by the
## rodeo ground, it comes down round the Crusaders, and nopony will say who. "Well, that isn't precarious or anything...")
##
## It sways. Touch it and it comes down, the other way, top first, and one last bale after the rest. Somepony had only just
## finished. Next time you come it stands again, a bale higher. Var apple_hay: how often.

const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const SPOT := Vector2(18.6, 24.4)
const LEAST := 9
const MOST := 15
const TALL := 0.93
const SAYS := ["Every. Single. Time.", "That took me all WEEK.", "Who BREATHED on it?", "It was art. It was ART.", "I'll get the ladder."]

var story: Node3D
var town: Node3D
var player: CharacterBody3D
var bales: Array[Node3D] = []
var down := false
var _on: Node3D
var _t := 0.0
var _body: StaticBody3D


func setup(story_: Node3D) -> void:
	name = "Hay"
	story = story_
	town = story.get("town")
	player = story.get("player")
	set_process(false)


static func how_many(falls: int) -> int:
	return clampi(LEAST + falls, LEAST, MOST)


## Bale `i`'s place in the tower: x and z off its middle, its turn. Three at the foot, two on those, then one on another.
static func slot(i: int) -> Array:
	if i < 3:
		return [Vector3(-1.0 + 1.0 * i, 0, 0), PI * 0.5]
	if i < 5:
		return [Vector3(0, TALL, -0.5 + (i - 3) * 1.0), 0.04 * i]
	var k := i - 3
	return [Vector3(0.24 * sin(k * 2.1) + 0.03 * k, TALL * k, 0.22 * cos(k * 1.7)), 0.5 * sin(k * 1.3) + (PI * 0.5 if k % 2 else 0.0)]


## Every time you come.
func dress() -> void:
	if _on == null:
		_on = Node3D.new()
		(town.get("_root") as Node3D).add_child(_on)
		_on.global_position = town.call("at", SPOT.x, SPOT.y)
	for b in bales:
		if is_instance_valid(b):
			b.queue_free()
	bales.clear()
	if _body != null:
		_body.queue_free()
		_body = null
	down = false
	var falls := int(story.call("_story").call("get_var", "apple_hay", 0)) if story.call("_story") != null else 0
	for i in how_many(falls):
		var b := GameProps.make(&"bf_bale")
		_on.add_child(b)
		var s := slot(i)
		b.position = s[0]
		b.rotation.y = s[1]
		bales.append(b)
		if i % 3 == 2:
			await HeldStill.frame(self)
			if down or bales.is_empty() or not is_instance_valid(bales[-1]):
				return
	_body = _solid(1.35, 6.0)
	_on.add_child(_body)
	set_process(true)


func home() -> void:
	set_process(false)


func _solid(r: float, tall: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = (preload("res://world/collision_layers.gd")).PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = tall
	cs.shape = c
	b.add_child(cs)
	cs.position.y = tall * 0.5
	return b


func _process(delta: float) -> void:
	_t += delta
	if down:
		return
	var off := player.global_position - _on.global_position
	off.y = 0.0
	var near := off.length()
	# It leans the more the nearer you are.
	var lean := 0.010 + 0.045 * smoothstep(7.0, 2.0, near)
	for i in range(3, bales.size()):
		var s := slot(i)
		var up := float((s[0] as Vector3).y)
		bales[i].position = (s[0] as Vector3) + Vector3(sin(_t * 1.5 - up * 0.12), 0, 0.6 * cos(_t * 1.1 - up * 0.12)) * lean * up
	if near < 2.05 and str(story.get("mode")) != "herd" and not Cinematic.is_playing():
		_fall(-off.normalized() if near > 0.01 else Vector3.FORWARD)


func _fall(way: Vector3) -> void:
	down = true
	var at := _on.global_position
	story.call("snd", "creak", at, 2.0, 12.0)
	var side := Vector3(way.z, 0, -way.x)
	var n := bales.size()
	for i in range(3, n):
		var b := bales[i]
		var last := i == n - 1
		var up := b.position.y
		var from := b.position
		var goal := way * (2.2 + up * 0.55 + 0.7 * (i % 3)) + side * (2.6 * sin(i * 2.4))
		if last:
			goal = way * 3.0
		goal.y = (town.call("at", SPOT.x + goal.x, SPOT.y + goal.z) as Vector3).y - at.y
		var turn := Vector3(way.z, 0, -way.x) * (PI * (1 + i % 2))
		var yaw := b.rotation.y
		var secs := 0.55 + 0.055 * up
		var tw := b.create_tween()
		# The top goes first; the last one thinks it over.
		tw.tween_interval(2.9 if last else 0.35 + 0.05 * (n - i))
		tw.tween_method(func(k: float) -> void:
			b.position = from.lerp(goal, k) + Vector3(0, (from.y - goal.y) * (k - k * k), 0)
			b.basis = Basis.from_euler(turn * k) * Basis(Vector3.UP, yaw + 0.8 * k), 0.0, 1.0, secs)
		tw.tween_callback(func() -> void:
			b.basis = Basis(Vector3.UP, yaw + 0.8)
			story.call("snd", "bonk" if last else "ursa/hay", b.global_position, 0.0 if last else -3.0, 14.0)
			_dust(b.global_position))
		tw.tween_property(b, "position:y", goal.y + 0.35, 0.10)
		tw.tween_property(b, "position:y", goal.y, 0.12)
		tw.tween_callback(func() -> void:
			var body := _solid(0.75, 0.9)
			b.add_child(body)
			# (Not on top of you.)
			if b.global_position.distance_to(player.global_position) < 1.7:
				(body.get_child(0) as CollisionShape3D).set_deferred(&"disabled", true))
	if _body != null:
		(((_body.get_child(0) as CollisionShape3D).shape) as CylinderShape3D).height = 1.9
		(_body.get_child(0) as CollisionShape3D).position.y = 0.95
	var falls := int(story.call("_story").call("get_var", "apple_hay", 0)) + 1
	story.call("_story").call("set_var", "apple_hay", falls)
	await HeldStill.secs(self, 3.9)
	if not down or not is_inside_tree():
		return
	var who: Node3D = null
	for f: Dictionary in story.get("_folk"):
		if f.has("off") or not is_instance_valid(f.n) or not (f.n as Node3D).visible:
			continue
		if who == null or (f.n as Node3D).global_position.distance_to(at) < who.global_position.distance_to(at):
			who = f.n
	if who != null and who.global_position.distance_to(at) < 45.0:
		Bark.pop(who, SAYS[(falls - 1) % SAYS.size()], 2.4)


func _dust(p: Vector3) -> void:
	for k in 3:
		story.call("puff", p + Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8)), 0.3, Color("e2b777"), 0.4, 0.9)
