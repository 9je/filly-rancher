extends "res://world/press_cam.gd"
## Behind Trixie's stage: the four ropes in front, her back beyond them, and all the faces beyond that.
## Up on the screen is toward the crowd.

const AT := Vector3(0, 4.2, -10.4)
const LOOK_AT := Vector3(0, 1.25, 1.0)

var origin := Vector3.ZERO


static func behind(host: Node3D, ranch_: Node3D, player_: Node3D, origin_: Vector3) -> Camera3D:
	var c := new()
	c.name = "ShowCam"
	c.ranch = ranch_
	c.player = player_
	c._host = host
	c.origin = origin_
	c.fov = 47.0
	c.set_meta(&"forward", Vector3.BACK)
	host.add_child(c)
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c._put(1.0)
	return c


## THE TRAIN TO APPLELOOSA STANDS RIGHT WHERE THIS LENS DOES (playtest 2026-12-24: over its roof there were a hat, going
## up and down, and a row of manes: "doesn't have a torso or legs"). Not drawn while this is what you see by.
func _train_away(away: bool) -> void:
	var apple := ranch.get("_apple") as Node3D if is_instance_valid(ranch) else null
	# (Applejack's rope is watched through this lens too, somewhere else.)
	if apple == null or away and not (absf(global_position.z - float(apple.get("RAIL_Z"))) < 6.0 and global_position.x < -52.0):
		return
	for n: Variant in [apple.get("train"), apple.get_node_or_null(^"Halt/Cactus")]:
		if is_instance_valid(n) and (n as Node3D).visible == away:
			(n as Node3D).visible = not away


func _process(delta: float) -> void:
	super(delta)
	_train_away(current)


func _exit_tree() -> void:
	_train_away(false)


func _put(k: float) -> void:
	# It leans a little the way you go.
	var x := clampf(player.get_global_transform_interpolated().origin.x - origin.x, -5.0, 5.0) * 0.24
	global_position = global_position.lerp(origin + AT + Vector3(x, 0, 0), k)
	look_at(origin + LOOK_AT + Vector3(x * 1.4, 0, 0))
	h_offset = sin(_t * 61.0) * 0.1 * _jolt * _jolt
	v_offset = sin(_t * 47.0 + 1.0) * 0.1 * _jolt * _jolt
