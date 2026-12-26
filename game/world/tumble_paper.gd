extends Node3D
## TUMBLE WANTS ONE TOO (playtest 2026-12-25: "Tumble said that she was going up, but nothing happened there" and "the
## whole tag thing I never even understood"). From Day 3 she wears a tag she made herself: paper, a blue thread, and
## Sunny Acres' sun in crayon. The first time she is with you at that door she looks up at the real one, and asks. So
## when there is a real one on her (tumble_tag.gd) you know since when she has wanted it, and her paper one is on the jar
## that comes out at the side (pump.gd). With Spike's plan on the wall she does not wear it any more.
## (Tumble is ours, not the show's.)
##
## In the story: flag tumble_wish.

const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const TagScript := preload("res://world/tumble_tag.gd")

const WHO := &"tumble"
const ASKED := "tumble_wish"
const ASKS := "Do I get a family too?"
## Days counted from 0: she has it on from Day 3, and from Day 5 she asks wherever you are.
const FROM := 2
const ANYWHERE := 4
const AT_THE_DOOR := 20.0
const WITH_YOU := 9.0
const SEEN := 25.0

var ranch: Node3D
var player: CharacterBody3D
var paper: Node3D
var _busy := false


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "TumblePaper"
	ranch = ranch_
	player = player_


func _story() -> Object:
	return ranch.call("get_story")


func _flat(t: Node3D) -> float:
	return Vector2(t.global_position.x - player.global_position.x, t.global_position.z - player.global_position.z).length()


## Is it round her neck?
static func wears(day: int, gone: bool, plan_seen: bool, real_one: bool) -> bool:
	return day >= FROM and not gone and not plan_seen and not real_one


## Does she ask now?
static func asks(day: int, phase: int, asked: bool, to_door: float) -> bool:
	return not asked and day >= FROM and phase <= 1 and (to_door < AT_THE_DOOR or day >= ANYWHERE)


func tick(phase: int, day: int) -> void:
	var s := _story()
	if s == null or _busy:
		return
	var t: Npc = (ranch.get("people") as Node).call("npc", WHO)
	var gone := t == null or bool(s.call("has_flag", TagScript.GONE))
	var on := wears(day, gone, bool(s.call("has_flag", "heist_seen")), not gone and t.has_meta(TagScript.OWN_WAY))
	if on and not is_instance_valid(paper):
		paper = Worn.put_on(t, true)
		if _flat(t) < SEEN and not Cinematic.is_playing():
			# In front of you she puts it on herself: up off the ground by her, and over her ears.
			t.act(&"happy", &"hop")
			paper.call("fly_on", t.global_position + t.get_node(^"Visuals").global_basis.x.normalized() * 0.5 + Vector3(0, 0.45, 0), 1.0)
	elif not on and is_instance_valid(paper):
		paper.queue_free()
		paper = null
	if not on or not bool(ranch.call("tumble_with_you")) or bool(ranch.call("mid_story")) or not bool(ranch.call("scene_free")) or Cinematic.is_playing():
		return
	if t.global_position.distance_to(player.global_position) > WITH_YOU:
		return
	var d := _door()
	if asks(day, phase, bool(s.call("has_flag", ASKED)), player.global_position.distance_to(d.origin)):
		_ask(t, d)


func _door() -> Transform3D:
	return (ranch.call("first_sight") as Node3D).call("_door")


func _ask(t: Npc, d: Transform3D) -> void:
	_busy = true
	_story().call("set_flag", ASKED)
	var there := player.global_position.distance_to(d.origin) < AT_THE_DOOR
	var g := func(p: Vector3, up: float) -> Vector3: return ranch.call("_ground_point", p) + Vector3(0, up, 0)
	var at: Vector3 = g.call(d * Vector3(0.0, 0, 4.4), 0.05) if there else t.global_position
	var to := d.basis.z.normalized() if there else ((player.global_position - at) * Vector3(1, 0, 1)).normalized()
	if to.length() < 0.5:
		to = Vector3.BACK
	var side := to.cross(Vector3.UP)
	t.set_meta(&"in_scene", true)
	t.set_mode_stand(at)
	t.global_position = at
	t.set_physics_process(false)
	var vis := t.get_node(^"Visuals") as Node3D
	var turn := func(way: Vector3, secs: float) -> void:
		var yaw := atan2(-way.x, -way.z) - t.rotation.y
		if secs <= 0.0:
			vis.rotation.y = yaw
		else:
			vis.create_tween().tween_property(vis, "rotation:y", lerp_angle(vis.rotation.y, yaw, 1.0), secs).set_trans(Tween.TRANS_SINE)
	var aside := StageActor.clear_set(ranch, at + to * 2.0, 9.0)
	var cin := Cinematic.shared(get_tree())
	var shots: Array = []
	if there:
		# The real one, over the door, and how small she is under it.
		var sun: Vector3 = ranch.get_node(^"Buildings/Depot/AcresSun").global_position if ranch.has_node(^"Buildings/Depot/AcresSun") else d.origin + Vector3(0, 3.4, 0)
		turn.call(-to, 0.0)
		shots.append({"from": g.call(at + to * 5.4 + side * 1.0, 0.75), "to": g.call(at + to * 4.7 + side * 0.9, 0.75), "look": sun.lerp(at + Vector3(0, 0.7, 0), 0.6), "time": 3.4, "fov": 54.0,
			"call": func() -> void: SceneSound.play(ranch, &"acres_tune", -8.0)})
	# And hers.
	shots.append({"from": at + to * 2.5 + side * 0.5 + Vector3(0, 0.95, 0), "to": at + to * 2.2 + side * 0.4 + Vector3(0, 0.92, 0), "look": at + Vector3(0, 0.84, 0), "look_to": at + to * 0.3 + Vector3(0, 0.76, 0), "time": 4.2, "fov": 38.0,
		"call": func() -> void:
			turn.call(to, 0.45 if there else 0.0)
			var tw := Cinematic.cue(self)
			tw.tween_interval(1.0)
			tw.tween_callback(func() -> void:
				t.act(&"happy", &"hop")
				cin.line(ASKS, WHO)
				BarkScript.narrate(cin, WHO, ASKS))})
	player.visible = false
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	StageActor.restore_set(aside)
	if is_instance_valid(t):
		vis.rotation.y = 0.0
		t.remove_meta(&"in_scene")
		t.set_physics_process(true)
		t.set_mode_follow(player)
	_busy = false
