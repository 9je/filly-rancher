extends Node3D
## THE REGULARS IN THE STANDS (2026-12-22; the race was run past two empty grandstands). Every
## seat belongs to one pony. She sits, watches the leader go by, bounces as they come to the
## wire and cheers the winner in. A pony the player has caught, or sent off, is simply not in her
## seat, and nopony ever takes it: the longer she plays, the more bench there is to see. Nothing
## in the game says so.
##
## Built a pony at a time while the form guide is open, so the race itself builds nothing, and
## let go once she has been away from the track a while.

const Visuals := preload("res://actors/pony/pony_visuals.gd")
const Toon := preload("res://systems/toon_styler.gd")

## [character id, stand, row (0 the front bench), metres along the bench]
const SEATS := [
	[&"derpyhooves", 0, 0, -1.9], [&"lyra", 0, 0, 0.1], [&"bonbon", 0, 0, 1.3],
	[&"berrypunch", 0, 1, -0.9], [&"carrottop", 0, 1, 2.0],
	[&"octavia", 1, 0, -1.6], [&"vinylscratch", 1, 0, -0.3], [&"cheerilee", 1, 0, 1.9],
	[&"minuette", 1, 1, 0.7], [&"caramel", 1, 1, -2.1],
]
## Ordinary townsponies, always there: without them an empty seat is only an empty stand.
## [look, stand, row, metres along]
const TOWN := [
	[{"v": 2, "donor": "caramel", "race": "earth", "coat": "9fc9b8", "mane": "3f5f58"}, 0, 0, -0.9],
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "f3d9a4", "mane": "c65b4a"}, 0, 1, 0.6],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "b9b4e6", "mane": "f0e2a0"}, 0, 1, -2.2],
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "f2b7a0", "mane": "7a4a8c"}, 1, 0, 0.8],
	[{"v": 2, "donor": "minuette", "race": "unicorn", "coat": "a9d6ee", "mane": "f58fa8"}, 1, 1, -0.8],
	[{"v": 2, "donor": "lyra", "race": "unicorn", "coat": "e9e3d2", "mane": "5f86c9"}, 1, 1, 2.1],
]
const ROW_Y := [0.52, 1.02]
const ROW_Z := [0.92, -0.02]
## Seconds after a race before the stands empty.
const LINGER := 90.0

var _stands: Array[Node3D] = []
var _wanted: Array = []
var _seated := {}
var _left := 0.0
var _lead := 0.0
var _racing := false


func add_stand(stand: Node3D) -> void:
	_stands.append(stand)


func _ready() -> void:
	set_process(false)


func seated_ids() -> Array:
	return _seated.keys()


## Everypony who is still about takes her own seat.
func seat(away: Array) -> void:
	var gone := {}
	for id in away:
		gone[StringName(id)] = true
	for id: StringName in _seated.keys():
		if gone.has(id):
			(_seated[id] as Node3D).queue_free()
			_seated.erase(id)
	_wanted = SEATS.filter(func(s: Array) -> bool: return not gone.has(s[0]) and not _seated.has(s[0]))
	for k in TOWN.size():
		if not _seated.has(StringName("town%d" % k)):
			_wanted.append([StringName("town%d" % k), TOWN[k][1], TOWN[k][2], TOWN[k][3], TOWN[k][0]])
	_left = LINGER
	set_process(true)


## The leader's place down the track, 0 to 1, and in the world.
func watch(leader_x: float, lead: float) -> void:
	_racing = true
	_lead = lead
	_left = LINGER
	for id: StringName in _seated:
		var n := _seated[id] as Node3D
		var d := Vector2(leader_x - n.global_position.x, -5.0)
		# Her head and shoulders follow the race; she does not spin on the bench.
		var want := clampf(atan2(-d.x, -d.y), -0.75, 0.75)
		n.global_rotation.y = lerp_angle(n.global_rotation.y, want, 0.08)
		if lead > float(n.get_meta(&"excited")):
			_play(n, &"hop")


func race_over() -> void:
	_racing = false
	for id: StringName in _seated:
		_play(_seated[id], &"hop")
	await get_tree().create_timer(5.0, false).timeout
	if not _racing:
		for id: StringName in _seated:
			_play(_seated[id], &"sit")


## Whoever walks about in sight of the stands is not in her seat as well.
var _look_t := 0.0
func _who_is_about(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = 0.5
	for id: StringName in _seated:
		if not String(id).begins_with("town"):
			var n := _seated[id] as Node3D
			n.visible = not StageActor.about(get_tree(), id, n.global_position)


func _process(delta: float) -> void:
	_who_is_about(delta)
	if not _wanted.is_empty():
		# (Their bodies are put together on workers: made as they sat down they were fourteen frames of 40 to 180 ms.)
		var ready := Visuals.at_hand(_body_of(_wanted[0]))
		if _wanted.size() > 1:
			Visuals.at_hand(_body_of(_wanted[1]))
		if ready:
			_sit_down(_wanted.pop_front())
		return
	if _racing:
		return
	_left -= delta
	if _left <= 0.0:
		for id: StringName in _seated:
			(_seated[id] as Node3D).queue_free()
		_seated.clear()
		set_process(false)


static func _body_of(s: Array) -> PonyData:
	return load("res://data/ponies/%s.tres" % (s[0] if s.size() <= 4 else PonyLook.from_stock(s[4]).donor)) as PonyData


func _sit_down(s: Array) -> void:
	var id: StringName = s[0]
	var look: PonyLook = PonyLook.from_stock(s[4]) if s.size() > 4 else null
	var data := _body_of(s)
	if data == null or int(s[1]) >= _stands.size():
		return
	var n := Node3D.new()
	n.name = String(id)
	add_child(n)
	var body := Visuals.build(data)
	if body == null:
		n.queue_free()
		return
	n.add_child(body)
	# (On a bench: systems/watch/.)
	n.set_meta(&"no_floor", true)
	body.set_meta(&"no_floor", true)
	if look != null:
		PonyPaint.apply(body, look)
	else:
		Toon.style(body, &"pony", {})
		Toon.cross_eyes(body, id)
	var stand := _stands[int(s[1])]
	n.global_position = stand.to_global(Vector3(s[3], ROW_Y[s[2]], ROW_Z[s[2]]))
	n.global_rotation.y = 0.0
	# Some are on their hooves from the last bend, some only at the wire.
	n.set_meta(&"excited", 0.55 + 0.4 * absf(sin(float(hash(id)))))
	_seated[id] = n
	_look_t = 0.0
	_play(n, &"sit")


func _play(n: Node3D, clip: StringName) -> void:
	var a := n.get_child(0).get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if a == null or a.current_animation == clip:
		return
	if a.has_animation(clip):
		a.play(clip, 0.2)
		# Not all to one beat.
		a.seek(a.current_animation_length * absf(sin(float(hash(n.name)) * 1.7)), true)
		a.speed_scale = 0.9 + 0.2 * absf(sin(float(hash(n.name))))
