extends Camera3D
## The camera in the press room at night: from the side, with the near side of the room cut away.
##
## The one that hangs behind you ends up inside the press you just came through, and one over your
## shoulder looks at its legs. From here you, whoever is with you and what is coming down are in one
## picture. Whatever stands nearer than the belt is in front of the lens (`near`) and is not drawn.
## Right on the screen is on along the belt, so right on the stick is too.

const BACK := 6.7
const UP := 2.5
const ON := 1.2
const LENS := 50.0
## Between the press's legs (x -1.9) and a pony on the near edge of the belt (x -0.9).
const CUT := 5.56
const EASE := 5.0
const LAST := 59.0

var ranch: Node3D
var player: Node3D
var _host: Node3D
var _jolt := 0.0
var _t := 0.0


static func on(host: Node3D, ranch_: Node3D, player_: Node3D) -> Camera3D:
	var c := new()
	c.name = "PressCam"
	c.ranch = ranch_
	c.player = player_
	c._host = host
	c.fov = LENS
	c.near = CUT
	c.set_meta(&"forward", Vector3.RIGHT)
	host.add_child(c)
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c._put(1.0)
	return c


func jolt(amount: float) -> void:
	_jolt = minf(_jolt + amount, 1.0)


## Back to the one behind you.
func off() -> void:
	var rig := ranch.get("_rig") as Node
	if current and rig != null and rig.has_method("get_camera"):
		(rig.call("get_camera") as Camera3D).make_current()
	queue_free()


func _put(k: float) -> void:
	var z := player.get_global_transform_interpolated().origin.z + ON
	# Not past the end of the room: there is nothing behind it.
	z = minf(z, _host.global_position.z + LAST)
	global_position = Vector3(_host.global_position.x - BACK, _host.global_position.y + 1.31 + UP, lerpf(global_position.z, z, k))
	look_at(global_position + Vector3(BACK, 0.95 - UP, 0))
	h_offset = sin(_t * 61.0) * 0.12 * _jolt * _jolt
	v_offset = sin(_t * 47.0 + 1.0) * 0.12 * _jolt * _jolt


func _process(delta: float) -> void:
	_t += delta
	_jolt = maxf(_jolt - delta * 1.6, 0.0)
	_put(1.0 - exp(-EASE * delta))
	if not Cinematic.is_playing() and not current:
		make_current()
