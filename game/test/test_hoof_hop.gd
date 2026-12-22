extends GutTest
## HOOF HOP (owner 2026-12-08: "csgo style shipping and strafing ... source movement type shit";
## docs/plan-2026-12-08-updates.md section B). Source air strafing gains speed, holding W does
## not, the cap holds, a hop landing does not stumble, and it stands down while she sneaks,
## carries a pony or the ranch blocks it (Palace hall, menus, talks).

const PlayerScene := preload("res://actors/player/player.tscn")
const PlayerScript := preload("res://actors/player/player.gd")

const DT := 1.0 / 60.0
## A hop's air time at JUMP_HEIGHT under 9.8 m/s^2, in ticks.
const AIR_TICKS := int(2.0 * 4.2 / 9.8 / DT)
## How fast the scripted mouse turns the camera while strafing, radians a second.
const TURN_RATE := 2.5
const SPRINT := PlayerScript.RUN_SPEED * PlayerScript.SPRINT_MULT

var _world: Node3D
var _player_node: CharacterBody3D
var _camera: Camera3D


func after_each() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "sneak"]:
		Input.action_release(action)


## Basis vectors of a camera at world yaw `yaw` (Godot: -Z forward, yaw turns left).
static func _forward(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


static func _right(yaw: float) -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


## `hops` hops at the maths level from `start` speed along -Z. Strafing: D held while the mouse
## turns right for one hop, then A while it turns left, and so on (the CS:GO pattern).
## Otherwise W alone with the camera fixed. Each landing re-jumps on the same tick, which
## skips the ground (the take-off tick is air too). Returns the speed after each hop.
static func _simulate(strafe: bool, hops: int, start: float, wishspeed: float) -> Array[float]:
	var vel := Vector3(0.0, 0.0, -start)
	var yaw := 0.0
	var out: Array[float] = []
	for h in hops:
		var side := 1.0 if h % 2 == 0 else -1.0
		for t in AIR_TICKS + 1:
			var wish := _forward(yaw)
			if strafe:
				yaw -= side * TURN_RATE * DT  # mouse right turns the view right
				wish = _right(yaw) * side
			vel = PlayerScript.air_accelerate(vel, wish, wishspeed, DT)
		out.append(vel.length())
	return out


func test_scripted_strafe_gains_speed_over_ten_hops() -> void:
	var speeds := _simulate(true, 10, SPRINT, SPRINT)
	gut.p("strafe speeds per hop: %s" % [speeds.map(func(s: float) -> String: return "%.2f" % s)])
	assert_gt(speeds[9], SPRINT + 2.0, "ten strafed hops go well past her sprint")
	assert_gt(speeds[9], PlayerScript.RUN_SPEED * 1.6, "and well past RUN_SPEED")
	for i in range(1, speeds.size()):
		assert_gte(speeds[i], speeds[i - 1] - 0.01, "every hop keeps or adds speed (hop %d)" % i)


func test_holding_forward_while_hopping_gains_nothing() -> void:
	var plain := _simulate(false, 10, PlayerScript.RUN_SPEED, PlayerScript.RUN_SPEED)
	assert_lte(plain.max(), PlayerScript.RUN_SPEED + 0.001, "W alone never passes RUN_SPEED")
	var run := _simulate(false, 10, SPRINT, SPRINT)
	assert_lte(run.max(), SPRINT + 0.001, "nor her sprint")
	var from_rest := _simulate(false, 10, 0.0, SPRINT)
	assert_lte(from_rest.max(), PlayerScript.AIR_WISH_CAP + 0.001,
		"in the air W alone adds only the cap (the take-off below gives the ground's speed)")


func test_the_cap_holds() -> void:
	var speeds := _simulate(true, 60, SPRINT, SPRINT)
	assert_lte(speeds.max(), PlayerScript.HOP_MAX + 0.001, "never past HOP_MAX")
	assert_gt(speeds.max(), PlayerScript.HOP_MAX - 0.5, "and a long chain does reach it")
	var at_cap := Vector3(0.0, 0.0, -PlayerScript.HOP_MAX)
	var next := PlayerScript.air_accelerate(at_cap, Vector3.RIGHT, SPRINT, DT)
	assert_almost_eq(next.length(), PlayerScript.HOP_MAX, 0.001, "a perfect strafe at the cap adds nothing")
	var over := Vector3(0.0, 0.0, -20.0)
	assert_almost_eq(PlayerScript.air_accelerate(over, Vector3.RIGHT, SPRINT, DT).length(), 20.0, 0.001,
		"a speed already past the cap (a boost) is kept, not cut")


func test_the_air_never_brakes() -> void:
	var v := Vector3(3.0, 0.0, -9.0)
	assert_eq(PlayerScript.air_accelerate(v, Vector3.ZERO, SPRINT, DT), v, "no input keeps her velocity")
	var back := PlayerScript.air_accelerate(v, -v.normalized(), SPRINT, DT)
	assert_lt(back.length(), v.length(), "S pressed against the motion does slow her")


func test_the_lens_widens_only_past_her_sprint() -> void:
	assert_eq(CameraRig.speed_fov_extra(PlayerScript.RUN_SPEED), 0.0, "not at a run")
	assert_eq(CameraRig.speed_fov_extra(SPRINT), 0.0, "not at her sprint")
	assert_almost_eq(CameraRig.speed_fov_extra(PlayerScript.HOP_MAX), CameraRig.SPEED_FOV_DEG, 0.001,
		"all of it at the cap")
	assert_eq(CameraRig.speed_fov_extra(40.0), CameraRig.SPEED_FOV_DEG, "and no more")


# --- the real Player ----------------------------------------------------------------------

func _stand_up(floor_size := 400.0) -> void:
	_world = Node3D.new()
	add_child_autofree(_world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(floor_size, 1.0, floor_size)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(shape)
	_world.add_child(floor_body)
	_camera = Camera3D.new()
	_world.add_child(_camera)
	_aim(0.0)
	_player_node = PlayerScene.instantiate()
	_world.add_child(_player_node)
	# The player's own rig made its camera current in its _ready; the test's camera steers.
	_camera.current = true
	# Held jump hops for these (the setting); a timed tap has its own test.
	_player_node.set("autohop", true)


func _aim(yaw: float) -> void:
	_camera.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(0.0, 3.0, 0.0))


func _h_speed() -> float:
	return Vector2(_player_node.velocity.x, _player_node.velocity.z).length()


func test_a_hop_landing_does_not_stumble_her() -> void:
	_stand_up()
	await wait_physics_frames(10)
	# A 3 m drop lands at ~7.7 m/s: a plain landing that hard stumbles her (the control).
	_player_node.global_position = Vector3(0.0, 3.0, 0.0)
	await wait_physics_frames(60)
	assert_lt(float(_player_node.call("stumble_slow")), 1.0, "control: a plain hard landing stumbles")
	await wait_seconds(PlayerScript.STUMBLE_SECONDS + 0.2)
	# The same drop with jump held is a hop: she is off again, with no stumble or bounce.
	_player_node.global_position = Vector3(5.0, 3.0, 0.0)
	await wait_physics_frames(2)
	Input.action_press("jump")
	var left_again := false
	var stumbled := false
	var landed := false
	for i in 90:
		await wait_physics_frames(1)
		if _player_node.is_on_floor():
			landed = true
		if landed and _player_node.velocity.y > 1.0:
			left_again = true
		stumbled = stumbled or float(_player_node.call("stumble_slow")) < 1.0
	assert_true(left_again, "holding jump hops her off the landing (autohop)")
	assert_false(stumbled, "and the hop landing does not stumble her")
	assert_gt(int(_player_node.get("hop_count")), 0, "it counted as a hop landing")


func test_hopping_with_forward_carries_her_run_and_adds_nothing() -> void:
	_stand_up()
	_player_node.set("sprint_on", false)
	await wait_physics_frames(5)
	Input.action_press("move_forward")
	await wait_physics_frames(45)
	Input.action_press("jump")
	var most := 0.0
	var least := INF
	for i in 300:
		await wait_physics_frames(1)
		if i > 30:
			most = maxf(most, _h_speed())
			least = minf(least, _h_speed())
	assert_gt(int(_player_node.get("hop_count")), 3, "she hopped a chain")
	assert_lte(most, PlayerScript.RUN_SPEED + 0.01, "W-hopping never passes RUN_SPEED")
	assert_gt(least, PlayerScript.RUN_SPEED - 0.25, "and the landings do not bleed her speed")


## Owner 2026-12-10: "standing jump doesnt make sense". From a standstill, W and jump at once
## launch her forward at her run, like any jump.
func test_a_standing_jump_with_forward_goes_forward_at_her_run() -> void:
	_stand_up()
	_player_node.set("sprint_on", false)
	await wait_physics_frames(10)
	assert_lt(_h_speed(), 0.1, "sanity: she is standing still")
	Input.action_press("move_forward")
	Input.action_press("jump")
	await wait_physics_frames(3)
	Input.action_release("jump")
	await wait_physics_frames(10)
	assert_gt(_h_speed(), PlayerScript.RUN_SPEED * 0.9, "she leaves the ground at her run")
	assert_lte(_h_speed(), PlayerScript.RUN_SPEED + 0.01, "and no faster")
	assert_eq(PlayerScript.take_off(Vector3(0, 0, -9.0), Vector3(0, 0, -1), 5.0), Vector3(0, 0, -9.0),
		"a faster hop chain is kept at take-off")


func test_a_strafed_chain_on_the_real_player_gains_speed() -> void:
	_stand_up(800.0)
	await wait_physics_frames(5)
	Input.action_press("move_forward")
	await wait_physics_frames(45)
	var start := _h_speed()
	Input.action_press("jump")
	await wait_physics_frames(3)
	Input.action_release("move_forward")
	var yaw := 0.0
	var side := 1.0
	var hops := int(_player_node.get("hop_count"))
	var per_hop: Array[String] = []
	Input.action_press("move_right")
	while int(_player_node.get("hop_count")) < hops + 10:
		yaw -= side * TURN_RATE * DT
		_aim(yaw)
		await wait_physics_frames(1)
		if int(_player_node.get("hop_count")) != hops:
			hops = int(_player_node.get("hop_count"))
			per_hop.append("%.2f" % _h_speed())
			Input.action_release("move_right" if side > 0.0 else "move_left")
			side = -side
			Input.action_press("move_right" if side > 0.0 else "move_left")
		if per_hop.size() > 12 or _player_node.global_position.y < -5.0:
			break
	gut.p("real player: start %.2f, per hop %s" % [start, per_hop])
	assert_gt(_h_speed(), start + 2.0, "ten strafed hops on the real body gain well past her run")
	assert_lte(_h_speed(), PlayerScript.HOP_MAX + 0.01, "under the cap")


class FakeBeam:
	extends Node3D
	func is_holding() -> bool:
		return true


func test_it_stands_down_while_sneaking_carrying_or_blocked() -> void:
	_stand_up()
	await wait_physics_frames(5)
	var p := _player_node
	assert_true(bool(p.call("hop_active")), "on by default")
	Input.action_press("sneak")
	assert_false(bool(p.call("hop_active")), "off while sneaking")
	Input.action_release("sneak")
	p.set("hop_blocked", true)
	assert_false(bool(p.call("hop_active")), "off when the ranch blocks it (Palace hall, menus, talk)")
	p.set("hop_blocked", false)
	var real_beam: Node3D = p.get("magic_beam")
	var fake := FakeBeam.new()
	add_child_autofree(fake)
	p.set("magic_beam", fake)
	assert_false(bool(p.call("hop_active")), "off while a pony is in the beam")
	assert_true(bool(p.call("is_carrying")))
	p.set("magic_beam", real_beam)

	# Old behaviour when off: the air brakes toward the input target, and holding jump does
	# not re-hop.
	p.set("hop_blocked", true)
	p.global_position = Vector3(0.0, 4.0, 0.0)
	p.velocity = Vector3(0.0, 0.0, -11.0)
	await wait_physics_frames(10)
	assert_lt(_h_speed(), 10.0, "blocked: the old air control pulls her speed down")
	await wait_physics_frames(60)
	Input.action_press("jump")
	await wait_physics_frames(50)
	var before := int(p.get("hop_count"))
	var rejumps := 0
	var was_floor := p.is_on_floor()
	for i in 90:
		await wait_physics_frames(1)
		if was_floor and not p.is_on_floor() and p.velocity.y > 1.0:
			rejumps += 1
		was_floor = p.is_on_floor()
	assert_eq(rejumps, 0, "blocked: a held jump does not autohop")
	assert_eq(int(p.get("hop_count")), before, "and nothing counts as a hop")
	p.set("hop_blocked", false)
	await wait_physics_frames(1)
	var hopped := false
	for i in 40:
		await wait_physics_frames(1)
		hopped = hopped or p.velocity.y > 1.0
	assert_true(hopped, "unblocked, the held jump hops again")


## U3 (owner playtest 2026-12-20): "a bit too fast", "Tarkov inertia". Tuned, not killed.
func test_the_cap_is_twice_her_run_and_still_past_her_sprint() -> void:
	assert_almost_eq(PlayerScript.HOP_MAX, 2.0 * PlayerScript.RUN_SPEED, 0.001)
	assert_gt(PlayerScript.HOP_MAX, SPRINT + 2.0, "a strafed chain still beats her sprint")
	assert_almost_eq(PlayerScript.hop_max(), PlayerScript.HOP_MAX, 0.001, "the F9 default is the constant")


func test_a_key_ahead_steers_the_flight_and_a_strafe_key_does_not() -> void:
	var v := Vector3(0.0, 0.0, -10.0)
	var turned := v
	var wish := Vector3(-1.0, 0.0, -1.0).normalized()  # W after the camera turned 45 degrees
	for i in 30:  # half a second
		turned = PlayerScript.air_steer(turned, wish, deg_to_rad(PlayerScript.AIR_STEER_DEG) * DT)
	assert_almost_eq(turned.length(), 10.0, 0.001, "steering never changes her speed")
	assert_gt(turned.normalized().dot(wish), 0.999, "within half a second she flies where she looks")
	var strafe := PlayerScript.air_steer(v, Vector3.RIGHT, deg_to_rad(PlayerScript.AIR_STEER_DEG) * DT)
	assert_eq(strafe, v, "a strafe key is not a steer")
	assert_eq(PlayerScript.air_steer(v, -v.normalized(), 1.0), v, "nor is S")


func test_the_strafe_chain_gains_as_before_with_steer_on() -> void:
	var vel := Vector3(0.0, 0.0, -SPRINT)
	var yaw := 0.0
	for h in 4:
		var side := 1.0 if h % 2 == 0 else -1.0
		for t in AIR_TICKS + 1:
			yaw -= side * TURN_RATE * DT
			var wish := _right(yaw) * side
			vel = PlayerScript.air_accelerate(vel, wish, SPRINT, DT)
			vel = PlayerScript.air_steer(vel, wish, deg_to_rad(PlayerScript.AIR_STEER_DEG) * DT)
	assert_gt(vel.length(), SPRINT + 2.0, "four strafed hops still gain over two m/s")


## N19: a tap close to the landing keeps every bit of speed, an early one loses some of what she
## had over her run, never the run itself.
func test_a_clean_tap_keeps_the_speed_and_a_sloppy_one_does_not() -> void:
	var fast := Vector3(0.0, 0.0, -12.0)
	assert_eq(PlayerScript.hop_landing(fast, 6.0, 0.0, 0.12), fast, "on the landing")
	assert_eq(PlayerScript.hop_landing(fast, 6.0, PlayerScript.HOP_CLEAN, 0.12), fast, "just before it")
	assert_almost_eq(PlayerScript.hop_landing(fast, 6.0, 0.12, 0.12).length(),
		6.0 + 6.0 * PlayerScript.HOP_SLOPPY, 0.01, "as early as a press can be")
	var slow := Vector3(0.0, 0.0, -5.0)
	assert_eq(PlayerScript.hop_landing(slow, 6.0, 0.12, 0.12), slow, "a plain run's jump is untouched")


func test_with_no_key_held_a_hop_sheds_speed() -> void:
	var v := Vector3(0.0, 0.0, -10.0)
	var after := v
	for i in 60:
		after = PlayerScript.air_drag(after, Vector3.ZERO, 1.5, DT)
	assert_almost_eq(after.length(), 10.0 - 1.5, 0.01, "the drag slider's m/s a second")
	assert_eq(PlayerScript.AIR_DRAG, 0.0, "and none as shipped (N11: never made to hold W)")
	assert_eq(PlayerScript.air_drag(v, Vector3.RIGHT, PlayerScript.AIR_DRAG, DT), v,
		"a key held is not drag (strafing keeps every bit)")


# --- low lips (N45) -----------------------------------------------------------------------

func _lip(height: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, height, 6.0)
	shape.shape = box
	body.collision_layer = 1
	body.add_child(shape)
	_world.add_child(body)
	body.global_position = Vector3(0.0, height * 0.5, -8.0)


func _run_at_lip(height: float, hop: bool) -> Array:
	_stand_up()
	_lip(height)
	await wait_physics_frames(5)
	Input.action_press("move_forward")
	if hop:
		Input.action_press("jump")
	var least := INF
	for i in 150:
		await wait_physics_frames(1)
		if i > 40 and _player_node.global_position.z > -9.0:
			least = minf(least, _h_speed())
	return [_player_node.global_position.z, least]


func test_a_low_lip_does_not_stop_her_running() -> void:
	var got: Array = await _run_at_lip(0.32, false)
	assert_lt(float(got[0]), -9.0, "over the plinth")
	assert_gt(float(got[1]), PlayerScript.RUN_SPEED * 0.8, "at her run")


func test_a_low_lip_does_not_stop_her_hopping() -> void:
	var got: Array = await _run_at_lip(0.32, true)
	assert_lt(float(got[0]), -9.0, "over the plinth")
	assert_gt(float(got[1]), PlayerScript.RUN_SPEED * 0.8, "with her speed")


func test_a_real_wall_still_stops_her() -> void:
	var got: Array = await _run_at_lip(0.6, false)
	assert_gt(float(got[0]), -5.0, "past knee height is a wall")


func test_a_hop_does_not_step_up_a_fence() -> void:
	var got: Array = await _run_at_lip(1.15, true)
	assert_gt(float(got[0]), -5.0, "a jump and a step together do not clear a fence")
