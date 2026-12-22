extends RefCounted
## THE MANE SIX SET'S STATUE ARRIVES (playtest 2026-12-21 N56: "Rainbow dash statue came for free
## what happened did he buy it or did it glitch"). It used to be a line of toast from across the
## valley. Now, as soon as nothing else has the screen, the camera goes to the plaza and the
## statue lands there with a thump and confetti, and the captions say why.

const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")
const CONFETTI: Array[Color] = [Color(1.0, 0.45, 0.6), Color(1.0, 0.8, 0.3), Color(0.45, 0.8, 1.0), Color(0.75, 0.55, 1.0)]
const DROP := 0.5


## Play it for `statue` (already standing in its spot). Returns when the camera is hers again.
static func play(ranch: Node3D, player: Node3D, statue: Node3D, set_name: String) -> void:
	var at := statue.global_position
	var middle := at + Vector3(0, 1.9, 0)
	var front := -statue.global_basis.z.normalized()
	front.y = 0.0
	var side := front.cross(Vector3.UP)
	# Of a few places in front of it, the one with the clearest view.
	var space := ranch.get_world_3d().direct_space_state
	var best := front
	var most := -1.0
	for turn: float in [25.0, -25.0, 50.0, -50.0, 80.0, -80.0]:
		var way := front.rotated(Vector3.UP, deg_to_rad(turn))
		var from := middle + way * 7.0 + Vector3(0, 0.4, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle + way * 1.8, from, 3))
		var room := 7.0 if hit.is_empty() else (hit["position"] as Vector3).distance_to(middle)
		if room > most + 0.3:
			most = room
			best = way
	var wide := middle + best * 7.8 + Vector3(0, 0.5, 0)
	var near := middle + best * 5.0 + side * 0.4 + Vector3(0, 0.5, 0)
	var hidden := StageActor.clear_view(ranch, [wide, near], middle, [player, statue])
	# Nopony's ear in the corner of the shot (the first film had one).
	var folk: Array[Node3D] = []
	for who: Node3D in ranch.find_children("*", "CharacterBody3D", true, false):
		if not who.visible or who == player:
			continue
		for cam: Vector3 in [wide, near]:
			var on := Geometry3D.get_closest_point_to_segment(who.global_position, cam + (cam - middle).normalized(), middle)
			if Vector2(on.x - who.global_position.x, on.z - who.global_position.z).length() < 3.0:
				who.visible = false
				folk.append(who)
				break
	statue.visible = true
	statue.global_position = at + Vector3(0, 11.0, 0)
	var land := func() -> void:
		var tw := statue.create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(statue, "global_position", at, DROP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			_sound(ranch, &"delivery_thud", at)
			_sound(ranch, &"bloom_fanfare", at)
			for i in 8:
				var c := CONFETTI[i % CONFETTI.size()]
				var p := BloomCeremonyScript.sparkles([c, c] as Array[Color])
				p.amount = 16
				ranch.add_child(p)
				p.global_position = at + Vector3(0, 0.4 if i < 4 else 2.4, 0)
				p.emitting = true
				ranch.get_tree().create_timer(3.0).timeout.connect(p.queue_free))
		tw.tween_property(statue, "scale", Vector3(1.08, 0.86, 1.08), 0.07)
		tw.tween_property(statue, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await Cinematic.shared(ranch.get_tree()).play([
		{"from": wide, "to": wide - best * 0.5, "look": middle, "time": 2.8, "fov": 50.0,
			"caption": "%s are home!" % set_name, "call": land},
		{"from": near, "to": near + side * 0.7, "look": middle + Vector3(0, 0.2, 0), "time": 2.8, "fov": 46.0,
			"caption": "A thank you from Ponyville."},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	for who in folk:
		if is_instance_valid(who):
			who.visible = true
	# Skipped mid-drop: it stands where it belongs all the same.
	if is_instance_valid(statue):
		statue.global_position = at
		statue.scale = Vector3.ONE


static func _sound(ranch: Node, id: StringName, at: Vector3) -> void:
	var s := ranch.get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)
