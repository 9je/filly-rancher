class_name RaceCinematic
extends RefCounted
## WATCH THE RACE YOU BACKED (P8 S8; owner playtest 2026-11-08 items 63 and 64: "wants to see
## the race, maybe a cinematic", "i also idk who i bet on"; reference GTA Online's Inside Track).
## When a bet goes down the camera leaves the hall for the track on the Strip: the field at the
## gate, then alongside her the length of the straight, then the wire. Her own runner wears the
## beam's gold ring (outline.gdshader `highlight`) and her name stays on screen as the caption,
## so there is no doubt who is yours. The result itself is ui/race_result_card.gd's, raised as
## the winner crosses the line.

const RaceCardScript := preload("res://systems/race_card.gd")
## A quiet line (outline.gdshader: the alpha is how loud). At full strength it was a thick
## yellow wire round every lock of her hair (playtest 2026-12-21 N31, "gross and annoying");
## her silks, the pointer over her and the caption already say who is yours.
const PICK_RING := Color(1.0, 0.93, 0.7, 0.2)


## `lane` is the runner she BACKED (plan 2026-12-08 C1: any runner in the field), and the one
## the camera rides and rings.
static func play(ranch: Node, track: Node3D, result: Dictionary, pick_name: String,
		lane: int = RaceCardScript.PLAYER_LANE) -> void:
	if ranch == null or track == null or not ranch.is_inside_tree():
		return
	var times: Array = result.get("times", [])
	var total := 0.0
	for t in times:
		total = maxf(total, float(t))
	if total <= 0.0:
		total = 12.0
	# THE WIRE IS WATCHED FROM BEFORE THE WINNER REACHES IT (N59: the cut used to come off the
	# slowest runner's clock, so the winner could be home before the camera was).
	var order: Array = result.get("order", [])
	var first: int = int(order[0]) if not order.is_empty() else lane
	var home: float = float(times[first]) if first < times.size() else total * 0.85
	var own: float = float(times[lane]) if lane < times.size() else total
	var ride: float = maxf(1.0, home * 0.84 - 1.8)
	var runner: Node3D = track.call("runner", lane)
	var winner: Node3D = track.call("runner", first)
	var winner_name: String = String(winner.call("runner_name")) if winner != null else ""
	_ring(runner, PICK_RING)
	var sky: Node = ranch.get("sky_rig")
	var was_indoors: bool = sky != null and bool(sky.call("is_indoors"))
	if was_indoors:
		sky.call("set_indoors", false)
	# ALREADY WORLD SPACE. This ran lane_point() through to_global(), which moved every shot by
	# the Strip's own offset a second time, so the race was filmed from out among the trees
	# with nopony in frame (the real "who wins is confusing", N59).
	var p := func(l: int, t: float) -> Vector3:
		return track.call("lane_point", l, t)
	var mid_lane := 2
	var stands := Vector3(0.0, 0.0, -1.0)
	var caption := "Your pick: %s" % pick_name
	var shots := [
		{"from": p.call(mid_lane, 0.0) + Vector3(9.5, 2.6, -4.5),
			"to": p.call(mid_lane, 0.0) + Vector3(11.5, 2.2, -4.0),
			"look": p.call(mid_lane, 0.04) + Vector3.UP, "time": 1.8,
			"caption": "And they're off!  %s" % caption},
		# Ahead of the field and over it, looking back: every face is toward you and nopony
		# in a nearer lane fills the frame (alongside, two rivals hid the one you backed).
		{"from": p.call(lane, 1.8 / own) + Vector3(7.5, 3.6, 0.0) + stands * 4.5,
			"to": p.call(lane, (1.8 + ride) / own) + Vector3(7.5, 3.2, 0.0) + stands * 4.5, "ease": "linear",
			"look_node": runner, "look_height": 0.9, "time": ride, "fov": 46.0,
			"caption": caption},
		{"from": p.call(mid_lane, 1.0) + Vector3(6.4, 4.4, -4.6),
			"to": p.call(mid_lane, 1.0) + Vector3(5.8, 3.9, -4.2),
			"look": p.call(mid_lane, 0.96) + Vector3.UP * 0.8, "time": maxf(0.6, home * 0.16 + 0.35),
			"caption": "Down to the wire!"},
		# And on to the winner by name while the others come in (the finish card says the rest).
		{"from": p.call(first, 1.0) + Vector3(11.0, 1.9, -1.6),
			"to": p.call(first, 1.0) + Vector3(10.2, 1.6, -1.2), "look_node": winner,
			"look_height": 1.0, "time": maxf(2.6, total - home + 2.0), "fov": 48.0,
			"caption": "%s wins!" % winner_name},
	]
	var player: Node = ranch.get("player")
	# NOTHING STANDS BETWEEN THE CAMERA AND THE RACE (N30, raised twice: "it goes behind a tree
	# and you can't see shit"): any tree, lamp or bush on a shot's sight line is folded away
	# while the film runs.
	var hidden := []
	var keep: Array = [track]
	if player != null:
		keep.append(player)
	for sight: Array in sight_lines(shots, p, first):
		hidden.append_array(StageActor.clear_view(ranch, sight[0], sight[1], keep, 1.1))
	await Cinematic.shared(ranch.get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	if was_indoors and sky != null and bool(ranch.call("is_in_palace")):
		sky.call("set_indoors", true)
	_ring(runner, Color(0, 0, 0, 0))


## Each shot's cameras and what they must see: [[camera, ...], target]. The tracking shot is
## walked along its length; the others look across the whole field.
static func sight_lines(shots: Array, p: Callable, first: int) -> Array:
	var out := []
	for k in shots.size():
		var from: Vector3 = shots[k]["from"]
		var to: Vector3 = shots[k]["to"]
		if k == 1:
			for i in 7:
				var cam := from.lerp(to, i / 6.0)
				out.append([[cam], cam + Vector3(-7.5, -2.5, 4.5)])
			continue
		var along: float = [0.04, 0.0, 0.96, 1.0][k]
		for l: int in ([0, 2, 5] if k != 3 else [first]):
			out.append([[from, from.lerp(to, 0.5), to], p.call(l, along) + Vector3.UP * 0.9])
	return out


static func _ring(runner: Node3D, colour: Color) -> void:
	if runner == null or not is_instance_valid(runner):
		return
	for mi: MeshInstance3D in runner.find_children("*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter(&"highlight", colour)
