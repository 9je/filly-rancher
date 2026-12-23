extends Node3D
## THE ONE JAR. The heist night, in the room of jars: a trolley with those you sent, in their own colors. There is room
## on your back for one. E takes her; the others go dark. Nopony says anything about it.
## Those are only color now: she does not come back. She stands by your door, and at night she hums.

const Factory := preload("res://world/rainbow_factory.gd")
const GameProps := preload("res://world/game_props.gd")
const Recital := preload("res://world/recital.gd")

const MOST := 5
## In the works' own measure, on the far side of the walk from the valve.
const AT := Vector3(12.1, 0.0, 74.4)
const GAP := 0.46
const TOP := 0.86
const REACH := 1.5
const KEPT := "jar_kept"
## So there is one to take in a game that sent nopony it knows of.
const STRANGERS: Array = [["f2b8d0", "8a5fc0"], ["a8d8f0", "f0a050"], ["f5e08a", "4fae8c"]]

var ranch: Node3D
var player: CharacterBody3D
var taken := -1
var jars: Array[Node3D] = []
var looks: Array = []
var _lights: Array[OmniLight3D] = []
var _near := -1
var _back: Node3D
var _t := 0.0


## Those on the trolley: the last ones you sent, the newest first.
static func on_it(sent: Array) -> Array:
	var got := sent.duplicate()
	got.reverse()
	return got.slice(0, MOST) if not got.is_empty() else STRANGERS.duplicate()


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "NightJar"
	ranch = ranch_
	player = player_
	looks = on_it(Recital.sent_colors(ranch.call("get_story"), ranch.call("_delivered_named_ids")))
	var long := GAP * looks.size() + 0.3
	var pour := Factory.Pour.new()
	pour.box("gun_l", Vector3(0.62, 0.06, long), AT + Vector3(0, TOP - 0.03, 0))
	pour.box("gun", Vector3(0.62, 0.05, long), AT + Vector3(0, 0.3, 0))
	for sx: float in [-0.26, 0.26]:
		for sz: float in [-0.5, 0.5]:
			pour.box("gun_l", Vector3(0.06, TOP - 0.1, 0.06), AT + Vector3(sx, TOP * 0.5 + 0.03, sz * (long - 0.1)))
			pour.box("black", Vector3(0.08, 0.14, 0.14), AT + Vector3(sx, 0.07, sz * (long - 0.1)))
	pour.stand(self, "Trolley")
	for i in looks.size():
		var j := jar(looks[i], 1.0)
		add_child(j)
		j.position = AT + Vector3(0, TOP, (i - (looks.size() - 1) * 0.5) * GAP)
		j.rotation.y = -PI * 0.5
		jars.append(j)
		_lights.append(j.get_node(^"Glow") as OmniLight3D)


## A jar of somepony: her coat, and a ribbon of her mane round the neck of it.
static func jar(look: Array, size: float) -> Node3D:
	var j := Node3D.new()
	var glass := GameProps.make(&"color_jar")
	GameProps.tint(glass, Color(String(look[0])), 0.75)
	glass.scale = Vector3.ONE * 1.25 * size
	j.add_child(glass)
	var bow := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.085 * size
	ring.outer_radius = 0.125 * size
	bow.mesh = ring
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(String(look[1]))
	bow.material_override = m
	j.add_child(bow)
	var box := AABB()
	for mi: MeshInstance3D in glass.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mi.transform * mi.get_aabb())
	bow.position.y = box.end.y * 1.25 * size * 0.78
	var o := OmniLight3D.new()
	o.name = "Glow"
	o.light_color = Color(String(look[0]))
	o.omni_range = 1.8
	o.light_energy = 0.5
	o.position = Vector3(0, 0.4, 0.25)
	j.add_child(o)
	return j


func _nearest(p: Vector3) -> int:
	var best := -1
	var near := REACH
	for i in jars.size():
		var d := (jars[i].global_position - p) * Vector3(1, 0, 1)
		if d.length() < near:
			near = d.length()
			best = i
	return best


func offer(p: Vector3) -> String:
	return "take her" if taken < 0 and _nearest(p) >= 0 else ""


func use() -> bool:
	var i := _nearest(player.global_position)
	if taken >= 0 or i < 0:
		return false
	taken = i
	ranch.call("get_story").call("set_var", KEPT, looks[i])
	_note(i, 2.0)
	jars[i].visible = false
	_back = jar(looks[i], 0.8)
	player.add_child(_back)
	_back.position = Vector3(0.0, 1.0, 0.22)
	# The others go dark, one after another.
	var tw := create_tween()
	for k in jars.size():
		if k != i:
			tw.tween_interval(0.35)
			tw.tween_property(_lights[k], "light_energy", 0.0, 0.25)
			tw.parallel().tween_callback(func() -> void: GameProps.tint(jars[k].get_child(0) as Node3D, Color(String(looks[k][0])).darkened(0.55), 0.0))
	return true


func _process(delta: float) -> void:
	_t += delta
	if taken >= 0:
		return
	var k := _nearest(player.global_position)
	if k != _near:
		_near = k
		if k >= 0:
			_note(k, -6.0)
	for i in jars.size():
		var on := i == k
		_lights[i].light_energy = lerpf(_lights[i].light_energy, 2.6 if on else 0.5, clampf(delta * 7.0, 0.0, 1.0))
		# She leans to you.
		jars[i].rotation.z = lerpf(jars[i].rotation.z, 0.05 * sin(_t * 9.0) if on else 0.0, clampf(delta * 8.0, 0.0, 1.0))
		jars[i].position.y = lerpf(jars[i].position.y, TOP + (0.07 if on else 0.0), clampf(delta * 8.0, 0.0, 1.0))


func _note(i: int, db: float) -> void:
	hum(jars[i], i, db)


static func hum(on: Node3D, i: int, db: float) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = load("res://assets/audio/scenes/caves/wake_%d.wav" % (1 + i % 5))
	s.volume_db = db
	s.unit_size = 6.0
	s.max_distance = 30.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		s.bus = &"Effects"
	on.add_child(s)
	s.finished.connect(s.queue_free)
	s.play()


## The night is over for this room.
func end() -> void:
	if is_instance_valid(_back):
		_back.queue_free()


# --- by your door --------------------------------------------------------------------------------------------------------

## Called with the board's tick: she stands there from then on, on a stool, and glows after dark.
static func at_home(r: Node3D, on: Node3D, phase: int) -> void:
	var look: Variant = (r.call("get_story") as Object).call("get_var", KEPT, [])
	var there := on.get_node_or_null(^"KeptJar") as Node3D
	if not (look is Array) or (look as Array).is_empty():
		return
	if there == null:
		var house := r.get_node_or_null(^"Buildings/Farmhouse") as Building
		if house == null:
			return
		there = Node3D.new()
		there.name = "KeptJar"
		on.add_child(there)
		there.global_position = r.call("_ground_point", house.to_global(Vector3(-(house.door_width * 0.5 + 0.55), 0, house.depth * 0.5 + 0.5)))
		there.global_rotation.y = house.global_rotation.y
		var stool := GameProps.make(&"stool")
		stool.scale = Vector3.ONE * 0.9
		there.add_child(stool)
		var j := jar(look, 1.0)
		j.name = "Her"
		there.add_child(j)
		var high := 0.0
		for mi: MeshInstance3D in stool.find_children("*", "MeshInstance3D", true, false):
			high = maxf(high, (mi.transform * mi.get_aabb()).end.y)
		j.position.y = high * 0.9
	var glow := there.get_node(^"Her/Glow") as OmniLight3D
	var dark := phase >= 2
	glow.light_energy = 2.4 if dark else 0.3
	glow.omni_range = 3.4
	var p := r.get("player") as Node3D
	if dark and p != null and p.global_position.distance_to(there.global_position) < 9.0:
		var now := Time.get_ticks_msec()
		if now - int(there.get_meta(&"sang", -99999)) > 5200:
			there.set_meta(&"sang", now)
			var k := int(there.get_meta(&"note", 0))
			there.set_meta(&"note", k + 1)
			hum(there, [0, 2, 4, 2, 1][k % 5], -10.0)
