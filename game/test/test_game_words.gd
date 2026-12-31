extends GutTest
## What a pony says in her game can be read from where you stand, her heart keeps off it, and nothing else is offered while
## her game runs (film of Aloe's, 2026-12-31: "Read it" over her face; "The plug! Sit on it! Hard!" too small, through the heart).

const Bark := preload("res://ui/bark.gd")
const Mark := preload("res://actors/player/catch_mark.gd")
const WorldMarkerScript := preload("res://ui/world_marker.gd")
const EncountersScript := preload("res://actors/player/encounters.gd")


class Her:
	extends Node3D
	var character_id: StringName = &""


class Game:
	extends Node3D
	var pony: Node3D = null
	var phase := &"play"
	var play_t := 0.0
	var done := false
	var won := false
	var _arena_c := Vector3(4, 0, 0)
	var _look_r := 6.0


func test_her_line_is_never_small() -> void:
	var cam: Camera3D = add_child_autofree(Camera3D.new())
	cam.current = true
	for fov: float in [35.0, 60.0, 75.0, 95.0]:
		cam.fov = fov
		for far: float in [3.0, 6.0, 14.0, 30.0]:
			var her: Node3D = add_child_autofree(Her.new())
			her.global_position = Vector3(0, -2.3, -far)
			var l := Bark.game_line(her, "The plug! Sit on it! Hard!")
			# (fixed_size: as big at any distance as it would be a metre off.)
			assert_true(l.fixed_size)
			var share := l.font_size * l.pixel_size / (2.0 * tan(deg_to_rad(fov) * 0.5))
			assert_gt(share, Bark.LEAST * 0.999, "%d degrees, %d m" % [fov, far])
			assert_lt(share, 0.08, "and no poster")


func test_a_lens_that_opens_wider_mid_line_does_not_shrink_it() -> void:
	var cam: Camera3D = add_child_autofree(Camera3D.new())
	cam.current = true
	cam.fov = 40.0
	var her: Node3D = add_child_autofree(Her.new())
	her.global_position = Vector3(0, -2, -6)
	var l := Bark.game_line(her, "Time for a bubble bath!")
	var was := l.pixel_size
	cam.fov = 90.0
	await wait_seconds(0.1)
	assert_gt(l.pixel_size, was * 1.5)


func test_her_heart_stands_clear_of_her_words() -> void:
	var cam: Camera3D = add_child_autofree(Camera3D.new())
	cam.current = true
	cam.fov = 70.0
	for far: float in [4.0, 6.0, 12.0, 25.0]:
		var her: Node3D = add_child_autofree(Her.new())
		her.global_position = Vector3(0, -2.0, -far)
		var you: Node3D = add_child_autofree(Node3D.new())
		var m: Node3D = add_child_autofree(Mark.new())
		var l := Bark.game_line(her, "The plug! Sit on it! Hard!")
		l.position.y = 2.55
		for i in 40:
			m.call("follow", you, func() -> Array: return [her], 0.05)
		var heart: Node3D = m.get_child(0)
		var at := cam.global_position.distance_to(l.global_position)
		var top := l.global_position.y + l.font_size * l.pixel_size * at * 0.5
		var low := heart.global_position.y - Mark.SIZE * heart.scale.y * 0.5 * WorldMarkerScript.scale_at(at)
		assert_gt(low, top, "%d m off" % far)
		# (Or the next one, far down the road, gives way to her: bark.gd _give_way.)
		her.free()


func test_every_game_says_it_so() -> void:
	for f in DirAccess.get_files_at("res://char_games"):
		if f.ends_with(".gd"):
			var src := FileAccess.get_file_as_string("res://char_games/" + f)
			assert_false(src.contains("BarkScript.pop(") or src.contains("bark.gd\").pop(") or src.contains("bark.gd\")).pop("), f + ": game_line()")


func test_nothing_else_is_offered_in_her_game() -> void:
	var enc: Node = add_child_autofree(EncountersScript.new())
	var you: Node3D = add_child_autofree(Node3D.new())
	enc.set("player", you)
	assert_false(enc.call("only_hers"))
	var g: Game = add_child_autofree(Game.new())
	g.pony = add_child_autofree(Node3D.new())
	(enc.get("_games") as Dictionary)[1] = g
	assert_true(enc.call("only_hers"))
	assert_false(enc.call("her_moment"), "her own button may show")
	g.play_t = 500.0
	assert_true(enc.call("only_hers"), "a long game is a game")
	assert_false(enc.call("in_a_game"), "(but the barn's door is there again)")
	g.done = true
	g.won = true
	assert_true(enc.call("her_moment"), "her close-up: not even that")
	(enc.get("_games") as Dictionary).clear()
	assert_false(enc.call("only_hers"))
	enc.set("_caught_at", Engine.get_physics_frames())
	assert_true(enc.call("her_moment"), "nor over her catch")


func test_the_ranch_asks_it_before_any_offer() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("func _update_interaction")
	var her := src.find("encounters.her_moment()", at)
	var only := src.find("encounters.only_hers()", at)
	assert_gt(her, at)
	assert_lt(her, src.find("hunt.encounters.offer(", at))
	assert_gt(only, at)
	assert_lt(only, src.find("tools.offer(", at))
	assert_lt(only, src.find("act3.offer(", at))


## Coco's tower of hats: you bow your head to her when she is won, and it goes with it (film, 2026-12-31).
func test_the_hats_go_where_your_head_goes() -> void:
	var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(you)
	you.set_physics_process(false)
	await wait_physics_frames(2)
	var g: Node3D = (load("res://char_games/cocopommel.gd") as GDScript).new()
	add_child_autofree(g)
	g.set(&"player", you)
	var hats: Array = g.get(&"hats")
	for k in 3:
		var n := Node3D.new()
		g.add_child(n)
		hats.append({"n": n, "k": k})
	g.set(&"_on_you", 3)
	g.call("outro_step", 0.016)
	var stood: Vector3 = hats[0].n.global_position
	assert_almost_eq(stood.y - you.global_position.y, 1.62, 0.25)
	var sk: Skeleton3D = g.get(&"_your_sk")
	assert_not_null(sk)
	var head: int = g.get(&"_your_head")
	var was := sk.get_bone_global_pose(head)
	# Down and forward.
	var fwd := (you.get(&"visuals") as Node3D).global_basis.z if you.get(&"visuals") != null else Vector3.BACK
	var down := was.translated(sk.global_basis.inverse() * (fwd.normalized() * 0.3 + Vector3.DOWN * 0.5))
	sk.set_bone_global_pose(head, down)
	g.call("outro_step", 0.016)
	assert_lt(hats[0].n.global_position.y, stood.y - 0.35)
	assert_almost_eq((hats[0].n.global_position as Vector3).distance_to(stood), 0.58, 0.1)
	assert_gt(hats[2].n.global_position.y, hats[0].n.global_position.y + 0.3, "still a tower")


func test_her_scarf_goes_with_her_when_she_is_won() -> void:
	var src := FileAccess.get_file_as_string("res://char_games/cocopommel.gd")
	var at := src.find("func outro_step")
	assert_gt(src.find("_wrap_neck()", at), at)
	assert_gt(src.find("_tower()", at), at)


func test_no_line_runs_out_of_the_picture() -> void:
	var view := Vector2(1920, 1080)
	var size := Vector2(500, 60)
	var mid := HORIZONTAL_ALIGNMENT_CENTER
	assert_eq(Bark.push_in(Vector2(900, 500), size, mid, view), Vector2.ZERO, "in the middle it stays over her head")
	for at: Vector2 in [Vector2(1850, 500), Vector2(20, 500), Vector2(900, -40), Vector2(1900, 1070)]:
		for side: int in [mid, HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT]:
			var by := Bark.push_in(at, size, side, view)
			var left := at.x + by.x - (size.x * 0.5 if side == mid else (size.x if side == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
			assert_between(left, 0.0, view.x - size.x)
			assert_between(at.y - by.y - size.y * 0.5, 0.0, view.y - size.y)
	assert_eq(Bark.push_in(Vector2(3000, 500), size, mid, view), Vector2.ZERO, "she is nowhere near the picture")


func test_no_line_lies_under_the_hud() -> void:
	var view := Vector2(1920, 1080)
	var size := Vector2(620, 60)
	var hud: Array[Rect2] = [Rect2(28, 850, 330, 200), Rect2(30, 34, 300, 130), Rect2(1790, 996, 86, 40), Rect2(28, 760, 480, 64)]
	var sides: Array[int] = [HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT]
	assert_eq(Bark.push_in(Vector2(900, 500), size, sides[0], view, hud), Vector2.ZERO, "in the middle it stays over her head")
	for at: Vector2 in [Vector2(120, 960), Vector2(300, 900), Vector2(200, 790), Vector2(60, 90), Vector2(380, 150), Vector2(1850, 1010), Vector2(1700, 1060)]:
		for side in sides:
			var by := Bark.push_in(at, size, side, view, hud)
			var left := at.x + by.x - (size.x * 0.5 if side == sides[0] else (size.x if side == sides[2] else 0.0))
			var words := Rect2(Vector2(left, at.y - by.y - size.y * 0.5), size)
			assert_true(Rect2(Vector2.ZERO, view).encloses(words), "%s, side %d: in the picture" % [at, side])
			for r in hud:
				assert_false(r.intersects(words), "%s, side %d: clear of %s" % [at, side, r])


## The real one: its pouch pushes a bark away while it shows, and no longer when it is put away.
func test_the_hud_says_where_it_is() -> void:
	var hud: CanvasLayer = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	add_child_autofree(hud)
	hud.call("set_tasks", [{"id": "a", "text": "t", "done": false, "paid": false, "reward_bits": 5}])
	await wait_process_frames(4)
	var rects: Array[Rect2] = hud.call("corner_rects")
	var view := hud.get_viewport().get_visible_rect().size
	assert_true(rects.any(func(r: Rect2) -> bool: return r.position.x < view.x * 0.1 and r.end.y > view.y * 0.85), "the pouch")
	assert_true(rects.any(func(r: Rect2) -> bool: return r.end.x > view.x * 0.9 and r.end.y > view.y * 0.85), "the help key")
	assert_true(rects.any(func(r: Rect2) -> bool: return r.position.x < view.x * 0.1 and r.position.y < view.y * 0.1), "the list")
	for r in rects:
		assert_lt(r.size.x, view.x * 0.5, "a corner, not half the picture: %s" % r)
	var pouch := rects[0]
	var cam: Camera3D = add_child_autofree(Camera3D.new())
	cam.current = true
	var her: Node3D = add_child_autofree(Her.new())
	her.global_position = cam.project_position(pouch.get_center(), 8.0) - Vector3(0, 2.55, 0)
	var l := Bark.game_line(her, "Uh oh. It's all shaken up!", 12.0)
	await wait_seconds(0.6)
	assert_ne(l.offset, Vector2.ZERO, "off the pouch")
	hud.visible = false
	assert_eq((hud.call("corner_rects") as Array).size(), 0)
	await wait_seconds(0.5)
	hud.visible = true
	await wait_seconds(0.5)
	var words := func() -> Rect2:
		var size: Vector2 = l.get_meta(&"size")  # (this lens draws a letter's pixel as one)
		return Rect2(cam.unproject_position(l.global_position) + Vector2(l.offset.x, -l.offset.y) - Vector2(size.x * [0.0, 0.5, 1.0][l.horizontal_alignment], size.y * 0.5), size)
	assert_false((words.call() as Rect2).intersects(pouch), "off the pouch")
	# Nothing moves: nor do the words. The HUD's own mover for the prompt card undid this one each frame, and they shook.
	var still := l.offset
	for n in 30:
		await wait_process_frames(1)
		assert_eq(l.offset, still)
	# The prompt card comes up right where they are: they go off it, and stay off.
	her.global_position = cam.project_position(view * Vector2(0.5, 0.5), 8.0) - Vector3(0, 2.55, 0)
	hud.call("set_prompt", "[E] Talk to Old Fennel")
	await wait_process_frames(3)
	var card: Control = hud.get("_prompt_card")
	her.global_position = cam.project_position(card.get_global_rect().get_center(), 8.0) - Vector3(0, 2.55, 0)
	await wait_seconds(0.8)
	assert_true(card.visible)
	assert_false((words.call() as Rect2).intersects(card.get_global_rect()), "off the prompt: %s %s" % [words.call(), card.get_global_rect()])
