extends Node3D
## THE CAKE (world/gala_story.gd): five tiers of it on your back, through the hedges, with everypony out
## for a stroll. It leans the other way when you start, stop or turn, and a guest's elbow does not help.
## A tier gone is a tier gone; with none left there is a door for that. When the fanfare sounds they all
## stop and bow, and so had you better.

const GameProps := preload("res://world/game_props.gd")
const Crowd := preload("res://world/gala_crowd.gd")

const TIERS := 5
const TALL := 0.34
## How she carries it: on her back, behind the hat.
const BACK := Vector3(0, 1.12, 0.34)
const SIZE := 0.8
const TINTS := [Color("ffb3d9"), Color("fff0b8"), Color("a9e6ff"), Color("cdb7ff"), Color("ffc9a3")]
const GRAYS := [Color("cfcbd6"), Color("e4e1e8"), Color("bdb9c6"), Color("d8d5de"), Color("c6c2ce")]
## The walks the fanfare comes in, counted by hedges behind you.
const CALLS := [1, 3]

var story: Node3D
var crowd: Node3D
var player: CharacterBody3D
## Hedges behind you: where you start again from.
var row := 0
var left := 0
var on := false
var lean := Vector2.ZERO
var _speed := Vector2.ZERO
var _was := Vector3.ZERO
var _root: Node3D
var _tiers: Array[Node3D] = []
var _grace := 0.0
var _called := {}
## The fanfare: seconds until they are all still, then how long they are.
var _hush := -1.0
var _time := 0.0
## How long she has been running with it, 0 to 1.
var _haste := 0.0
var _creak := 0.0


func setup(story_: Node3D, crowd_: Node3D, player_: CharacterBody3D) -> void:
	name = "Cake"
	story = story_
	crowd = crowd_
	player = player_


func load() -> void:
	stop()
	_root = Node3D.new()
	add_child(_root)
	_root.add_child(GameProps.make(&"ga_tray"))
	var colors: Array = GRAYS if story.call("gray") else TINTS
	for i in TIERS:
		var t := GameProps.make(&"ga_tier")
		_root.add_child(t)
		GameProps.tint(t, colors[i])
		_tiers.append(t)
	left = TIERS
	lean = Vector2.ZERO
	_speed = Vector2.ZERO
	_stand()
	story.call("snd", "plop", player.global_position, 0.0)


func begin(from: int) -> void:
	row = from
	on = true
	_was = player.velocity
	_grace = 1.6
	_hush = -1.0
	_haste = 0.0
	_called.clear()
	crowd.set("frozen", false)
	player.set("speed_mult", 0.82)
	_back_off(true)


## The camera a little further away: a cake is a lot to see round.
var _off := false
var _zoom := 0.0
func _back_off(yes: bool) -> void:
	if yes != _off:
		_off = yes
		var rig := (story.get("ranch") as Node).get("_rig") as Node
		var now := float(rig.call("get_zoom_distance"))
		if yes:
			_zoom = now
		rig.call("add_zoom_delta", 1.7 if yes else _zoom - now)


func stop() -> void:
	on = false
	if story != null:
		_back_off(false)
	if player != null:
		player.set("speed_mult", 1.0)
	if crowd != null:
		crowd.set("frozen", false)
	if _root != null:
		_root.queue_free()
		_root = null
	_tiers.clear()


## Down in front of her, what there is of it.
func set_down(at: Vector3) -> void:
	on = false
	_back_off(false)
	player.set("speed_mult", 1.0)
	if _root == null:
		return
	lean = Vector2.ZERO
	_stand()
	_root.global_position = at + Vector3(0, 0.55 * SIZE, 0)
	var stand := GameProps.make(&"ga_step")
	_root.add_child(stand)
	stand.position.y = -0.55


func _process(_delta: float) -> void:
	if _root != null and (on or left > 0 and _root.global_position.distance_to(player.global_position) < 2.0):
		_stand()


static func size_of(i: int) -> float:
	return 0.86 - 0.13 * i


## The tower on her back, each tier further over than the one under it.
func _stand() -> void:
	if _root == null:
		return
	if on or _tiers.size() > 0 and story.get("mode") == "garden" or _root.position == Vector3.ZERO:
		var v := player.get_node(^"Visuals") as Node3D
		var b := v.global_basis.orthonormalized()
		_root.global_transform = Transform3D(b.scaled(Vector3.ONE * SIZE), v.global_position + b * BACK)
	var inv := _root.global_basis.orthonormalized().inverse()
	var over: Vector3 = inv * Vector3(lean.x, 0, lean.y)
	var y := 0.10
	for i in _tiers.size():
		var t := _tiers[i]
		var k := (i + 1.0) / TIERS
		t.position = Vector3(over.x * k * k * 0.62, y - lean.length() * k * 0.05, over.z * k * k * 0.62)
		t.rotation = Vector3(over.z * k * 0.34, 0, -over.x * k * 0.34)
		t.scale = Vector3(size_of(i), 1.0, size_of(i))
		y += TALL


## Every frame of the walk.
func run(delta: float) -> void:
	if not on or delta <= 0.0:
		return
	var dt := minf(delta, 0.05)
	_grace = maxf(0.0, _grace - dt)
	var v := player.velocity
	v.y = 0.0
	var push := (v - _was) / dt
	_was = v
	push = push.limit_length(16.0)
	# Hung on a spring, and pushed by everything you do.
	_speed += (Vector2(-push.x, -push.z) * 0.30 - lean * 15.0 - _speed * 2.6) * dt
	# A few steps hardly trouble it; a long run gets it going, and it goes on until you wait for it.
	_time += dt
	_haste = clampf(_haste + (dt / 4.0 if v.length() > 2.6 else -dt / 0.7), 0.0, 1.0)
	if v.length() > 0.5:
		_speed += Vector2(-v.z, v.x).normalized() * sin(_time * 4.0) * _haste * _haste * 11.0 * dt
	lean += _speed * dt
	_creak = maxf(0.0, _creak - dt)
	if lean.length() > 0.62 and _creak <= 0.0:
		_creak = 0.8
		story.call("snd", "wobble", player.global_position, -5.0)
	_elbows()
	_fanfare(dt)
	var most := 1.0 + 0.2 * int(story.get("falls"))
	if lean.length() > most and _grace <= 0.0:
		_drop()
		if not on:
			return
	_hedges()


func _elbows() -> void:
	if _grace > 0.0:
		return
	for r: Array in crowd.get("lanes"):
		var n: Node3D = (crowd.get("who") as Array)[r[0]]
		var d := player.global_position - n.global_position
		d.y = 0.0
		if d.length() < 1.15:
			_grace = 0.9
			var out := d.normalized() if d.length() > 0.05 else Vector3.RIGHT
			_speed += Vector2(out.x, out.z) * 3.4
			player.velocity += out * 3.0
			crowd.call("bark", r[0], ["Oh! Is it moving?", "Mind the lamp!", "Is that for us?", "I felt frosting."][randi() % 4])
			story.call("snd", "wobble", player.global_position, 0.0)
			return


func _fanfare(dt: float) -> void:
	if row in CALLS and not _called.has(row):
		var gap: Vector2 = Vector2((story.get("place") as Node3D).call("here"))
		var line: float = ((story.get("place") as Node3D).get("ROWS") as Array)[row - 1][0]
		if gap.y < line - 2.4:
			_called[row] = true
			_hush = 0.0
			story.call("snd", "fanfare", player.global_position + Vector3(0, 4, -8), 0.0, 30.0)
			if not (story.get("_said") as Dictionary).has("bow"):
				(story.get("_said") as Dictionary)["bow"] = true
				story.call("hint", "The fanfare! Stand still")
	if _hush < 0.0:
		return
	var before := _hush
	_hush += dt
	if before < 1.1 and _hush >= 1.1:
		crowd.set("frozen", true)
		crowd.call("all", "down", 2.4)
	elif _hush > 1.5 and _hush < 3.1:
		if player.velocity.length() > 1.4 and not bool(story.call("steward")):
			# The only one moving in the whole garden.
			_hush = 3.1
			crowd.call("stare", player, 6)
			story.call("snd", "scratch", player.global_position, -3.0, 14.0)
			_speed += Vector2(player.velocity.x, player.velocity.z).normalized() * 3.6
	elif _hush >= 4.4:
		_hush = -1.0
		crowd.set("frozen", false)
		crowd.call("stare", null)


func _drop() -> void:
	_grace = 1.1
	left -= 1
	var t: Node3D = _tiers.pop_back()
	var way := Vector3(lean.x, 0, lean.y).normalized()
	lean *= 0.25
	_speed = Vector2.ZERO
	t.reparent(self)
	var to := t.global_position + way * 1.5
	to.y = player.global_position.y + 0.02
	var from := t.global_position
	var tw := t.create_tween()
	tw.tween_method(func(k: float) -> void:
		t.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 0.35 - 0.0, 0)
		t.rotation = Vector3(way.z, 0, -way.x) * k * 0.5, 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		story.call("snd", "plop", to, 2.0)
		t.rotation = Vector3.ZERO)
	tw.tween_property(t, "scale", t.scale * Vector3(1.4, 0.3, 1.4), 0.10)
	tw.tween_interval(6.0)
	tw.tween_property(t, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(t.queue_free)
	crowd.call("stare", player, 3)
	story.call("after", 1.6, func() -> void: crowd.call("stare", null))
	if left <= 0:
		on = false
		story.call("dropped")


func _hedges() -> void:
	var place: Node3D = story.get("place")
	var q: Vector2 = place.call("here")
	var rows: Array = place.get("ROWS")
	while row < rows.size() and q.y < float(rows[row][0]) - 0.9:
		row += 1
	if q.y < float(place.get("BOX_Z")) + 9.6 and absf(q.x) < 5.0:
		on = false
		crowd.set("frozen", false)
		player.set("speed_mult", 1.0)
		story.call("delivered", left)
