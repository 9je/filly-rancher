extends RefCounted
## THE MANE SIX SET'S STATUE ARRIVES (playtest 2026-12-21 N56: "Rainbow dash statue came for free
## what happened did he buy it or did it glitch"). It used to be a line of toast from across the
## valley. Now, as soon as nothing else has the screen, the camera goes to the plaza and the
## statue lands there with a thump and confetti, and the captions say why.

const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")
const CONFETTI: Array[Color] = [Color(1.0, 0.45, 0.6), Color(1.0, 0.8, 0.3), Color(0.45, 0.8, 1.0), Color(0.75, 0.55, 1.0)]
const DROP := 0.5
## The first camera, this far from the statue.
const WIDE := 7.8


## Play it for `statue` (already standing in its spot). Returns when the camera is hers again.
static func play(ranch: Node3D, player: Node3D, statue: Node3D, set_name: String) -> void:
	var at := statue.global_position
	var middle := at + Vector3(0, 1.9, 0)
	var front := -statue.global_basis.z.normalized()
	front.y = 0.0
	var side := front.cross(Vector3.UP)
	# Of a few places in front of it, the one with the clearest view: open air to the camera,
	# and nopony or signpost standing in the frame (the first films had both).
	var space := ranch.get_world_3d().direct_space_state
	var inway: Array[Vector3] = []
	for n: Node3D in ranch.find_children("*", "CharacterBody3D", true, false) + ranch.find_children("Sign*", "Node3D", true, false):
		if n != player and n.is_visible_in_tree() and n.global_position.distance_to(at) < 16.0:
			inway.append(n.global_position)
	var best := front
	var most := -INF
	for turn: float in [15.0, -15.0, 35.0, -35.0, 55.0, -55.0, 75.0, -75.0]:
		var way := front.rotated(Vector3.UP, deg_to_rad(turn))
		var from := middle + way * WIDE + Vector3(0, 0.5, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle + way * 1.8, from, 3))
		var worth := WIDE if hit.is_empty() else (hit["position"] as Vector3).distance_to(middle)
		for p in inway:
			var off := Vector2(p.x - from.x, p.z - from.z)
			var deep := off.dot(Vector2(-way.x, -way.z))
			var wide_of := absf(off.dot(Vector2(-way.z, way.x)))
			if deep > -1.5 and deep < WIDE and wide_of < maxf(deep, 0.0) * 0.85 + 1.5:
				worth -= 2.0
		if worth > most + 0.2:
			most = worth
			best = way
	var wide := middle + best * WIDE + Vector3(0, 0.5, 0)
	var near := middle + best * 5.0 + side * 0.4 + Vector3(0, 0.5, 0)
	var hidden := StageActor.clear_view(ranch, [wide, near], middle, [player, statue])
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
				ranch.get_tree().create_timer(3.0, false).timeout.connect(p.queue_free))
		tw.tween_property(statue, "scale", Vector3(1.08, 0.86, 1.08), 0.07)
		tw.tween_property(statue, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await Cinematic.shared(ranch.get_tree()).play([
		{"from": wide, "to": wide - best * 0.5, "look": middle, "time": 2.8, "fov": 50.0,
			"caption": "%s are home!" % set_name, "call": land},
		{"from": near, "to": near + side * 0.7, "look": middle + Vector3(0, 0.2, 0), "time": 2.8, "fov": 46.0,
			"caption": "A thank you from Ponyville."},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	# Skipped mid-drop: it stands where it belongs all the same.
	if is_instance_valid(statue):
		statue.global_position = at
		statue.scale = Vector3.ONE


static func _sound(ranch: Node, id: StringName, at: Vector3) -> void:
	var s := ranch.get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)
