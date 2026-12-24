extends "res://world/press_cam.gd"
## The camera in the pens at night: from up under the roof, down on you, the counters and the lanterns.
## Behind you there are four ponies nose to tail, and from down there they were all there was to see.
## Up on the screen is away from the door. The roof itself is not drawn (night_pens.gd).

const HIGH := 10.2
const BEHIND := 6.2
## (Ahead of you: a lantern has to be on the screen before you are in it.)
const LOOK := Vector3(0, 0.6, 1.5)


static func over(host: Node3D, ranch_: Node3D, player_: Node3D) -> Camera3D:
	var c := new()
	c.name = "PenCam"
	c.ranch = ranch_
	c.player = player_
	c._host = host
	c.fov = 50.0
	c.set_meta(&"forward", Vector3.BACK)
	host.add_child(c)
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c._put(1.0)
	return c


func _put(k: float) -> void:
	var at: Vector3 = player.get_global_transform_interpolated().origin
	at.y = _host.global_position.y
	# Never out through the wall with the door in it.
	var to := at + Vector3(0, HIGH, -BEHIND)
	to.z = maxf(to.z, _host.global_position.z + 0.5)
	to.x = _host.global_position.x + (to.x - _host.global_position.x) * 0.92
	global_position = global_position.lerp(to, k)
	# Always square to the room: only its tilt changes, near the door.
	look_at(Vector3(global_position.x, at.y + LOOK.y, maxf(at.z + LOOK.z, global_position.z + 1.5)))
