extends GutTest
## A body put together ahead on a worker (PonyVisuals.order, lag 1A) is the body build() makes:
## the same parts, the same clips, the same longer gallop. And an order nobody takes is thrown away.

const Visuals := preload("res://actors/pony/pony_visuals.gd")
const IDS: Array[String] = ["twilight", "rainbowdash", "trixie", "octavia", "flitter", "derpyhooves", "moondancer"]


func _parts(n: Node) -> Array[String]:
	var out: Array[String] = []
	for c in n.find_children("*", "", true, false):
		var script: Script = c.get_script()
		out.append("%s %s %s %s" % [n.get_path_to(c), c.get_class(),
			script.resource_path if script != null else "", str((c as Node3D).transform) if c is Node3D else ""])
	return out


func _clips(body: Node3D) -> Dictionary:
	var out := {}
	var anim := body.get_node(Visuals.ANIMATION_PLAYER_PATH) as AnimationPlayer
	for clip: StringName in anim.get_animation_list():
		var a := anim.get_animation(clip)
		var sum := 0.0
		for t in a.get_track_count():
			for k in a.track_get_key_count(t):
				var v: Variant = a.track_get_key_value(t, k)
				sum += (v as Quaternion).x + (v as Quaternion).w if v is Quaternion else ((v as Vector3).y if v is Vector3 else 0.0)
		out[clip] = [a.get_track_count(), snappedf(sum, 0.001)]
	return out


func test_an_ordered_body_is_the_one_build_makes() -> void:
	for id in IDS:
		var data := load("res://data/ponies/%s.tres" % id) as PonyData
		if data == null or not ResourceLoader.exists(data.model_path):
			continue
		Visuals.order(data)
		for i in 600:
			if Visuals.ordered_ready(data):
				break
			await get_tree().process_frame
		assert_true(Visuals.ordered_ready(data), id + " is put together")
		var ahead := Visuals.build(data)
		assert_eq(Visuals._orders.size(), 0, "the order is taken")
		var parts := _parts(ahead)
		var clips := _clips(ahead)
		assert_true((ahead.get_node(Visuals.ANIMATION_PLAYER_PATH) as AnimationPlayer).has_animation(&"sprint"), "with the drawn gaits")
		ahead.free()
		# Her model leaves memory with her, so this one starts from the file again.
		var here := Visuals.build(data)
		assert_eq(parts, _parts(here), id + ": the same parts")
		assert_eq(clips, _clips(here), id + ": the same clips")
		here.free()


func test_orders_nobody_takes_are_thrown_away() -> void:
	var data := load("res://data/ponies/flitter.tres") as PonyData
	if not ResourceLoader.exists(data.model_path):
		pass_test("no models here")
		return
	Visuals.order(data)
	Visuals.cancel_order(data)
	Visuals.cancel_order(data)
	assert_eq(Visuals._orders.size(), 0)
	Visuals.order(data)
	Visuals.order_plain(data.model_path)
	Visuals.drain()
	assert_eq(Visuals._orders.size(), 0)
	assert_no_new_orphans()


## Asked for before she is ready (at any step), build() still gives her, at once.
func test_a_body_taken_early_is_finished_on_the_spot() -> void:
	var data := load("res://data/ponies/flitter.tres") as PonyData
	if not ResourceLoader.exists(data.model_path):
		pass_test("no models here")
		return
	for frames in [0, 1, 3, 8, 30]:
		Visuals.order(data)
		Visuals.order_plain(data.model_path)
		for i in frames:
			await get_tree().process_frame
		for body: Node3D in [Visuals.build(data), Visuals.plain(data.model_path)]:
			assert_not_null(body, "after %d frames" % frames)
			if body != null:
				body.free()
		assert_eq(Visuals._orders.size(), 0)


## A worker that never comes back holds nopony up: the frozen test of 2026-12-24.
func test_a_stuck_worker_is_left_behind() -> void:
	var data := load("res://data/ponies/flitter.tres") as PonyData
	if not ResourceLoader.exists(data.model_path):
		pass_test("no models here")
		return
	var key: String = Visuals._order_key(data, "")
	var gate := {"open": false}
	var out := {}
	var task := WorkerThreadPool.add_task(func() -> void:
		while not gate.open:
			OS.delay_msec(5)
		out["body"] = Node3D.new())
	Visuals._orders[key] = {"step": &"body", "path": data.model_path, "data": data, "body": null, "held": [], "asked": [], "out": out, "task": task}
	var t := Time.get_ticks_msec()
	var body := Visuals.build(data)
	assert_not_null(body, "she is here all the same")
	assert_between(Time.get_ticks_msec() - t, Visuals.PATIENCE - 100, Visuals.PATIENCE + 4000)
	body.free()
	assert_eq(Visuals._left.size(), 1)
	gate.open = true
	await wait_seconds(0.1)
	Visuals._clear_left()
	assert_eq(Visuals._left.size(), 0, "and what it made late is thrown away")


## Moon Dancer is grafted, painted and dressed: taken half dressed, she has everything on once.
func test_taken_half_dressed_she_wears_it_all_once() -> void:
	var data := load("res://data/ponies/moondancer.tres") as PonyData
	Visuals.order(data)
	var job: Dictionary = Visuals._orders.values()[0]
	for i in 900:
		if job["step"] == &"look" and (job["look"] as Array).size() == 1:
			break
		await get_tree().process_frame
	assert_eq((job["look"] as Array).size(), 1, "painted, and one thing on")
	var her := Visuals.build(data)
	for id in data.wears:
		assert_eq(her.find_children("Wear_" + id + "*", "BoneAttachment3D", true, false).size(), 1, id)
	her.free()
